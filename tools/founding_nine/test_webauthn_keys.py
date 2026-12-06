"""Virtual ES256 fixtures test the real verifier, not physical hardware storage."""
from contextlib import contextmanager
import hashlib
import os
from pathlib import Path
import tempfile
import unittest
from concurrent.futures import ThreadPoolExecutor

from cryptography.hazmat.primitives.asymmetric import ec
from cryptography.hazmat.primitives import hashes
from fido2.cose import ES256
from fido2.webauthn import (AttestedCredentialData, AttestationObject, AuthenticatorData,
    CollectedClientData, RegistrationResponse, AuthenticationResponse,
    AuthenticatorAttestationResponse, AuthenticatorAssertionResponse)

from .service import Authority, Rejected
from .webauthn_keys import GardenKeys


class VirtualKey:
    def __init__(self):
        self.secret = ec.generate_private_key(ec.SECP256R1())
        self.id = os.urandom(32)

    def registration(self, options, *, origin='http://localhost', rp='localhost', uv=True, cross=False):
        client = CollectedClientData.create('webauthn.create', options['publicKey']['challenge'], origin, cross)
        credential = AttestedCredentialData.create(bytes(16), self.id, ES256.from_cryptography_key(self.secret.public_key()))
        flags = AuthenticatorData.FLAG.UP | AuthenticatorData.FLAG.AT
        if uv: flags |= AuthenticatorData.FLAG.UV
        auth = AuthenticatorData.create(hashlib.sha256(rp.encode()).digest(), flags, 0, credential)
        return dict(RegistrationResponse(raw_id=self.id, response=AuthenticatorAttestationResponse(
            client_data=client, attestation_object=AttestationObject.create('none', auth, {}))))

    def assertion(self, options, *, count=1, origin='http://localhost', rp='localhost', uv=True, up=True, cross=False):
        client = CollectedClientData.create('webauthn.get', options['publicKey']['challenge'], origin, cross)
        flags = AuthenticatorData.FLAG(0)
        if up: flags |= AuthenticatorData.FLAG.UP
        if uv: flags |= AuthenticatorData.FLAG.UV
        auth = AuthenticatorData.create(hashlib.sha256(rp.encode()).digest(), flags, count)
        signature = self.secret.sign(bytes(auth) + client.hash, ec.ECDSA(hashes.SHA256()))
        return dict(AuthenticationResponse(raw_id=self.id, response=AuthenticatorAssertionResponse(
            client_data=client, authenticator_data=auth, signature=signature)))


class GardenKeyTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(); self.addCleanup(self.temp.cleanup)
        self.authority = Authority(Path(self.temp.name) / 'authority.db')
        self.player = self.authority.provision_garden()
        self.other = self.authority.provision_garden()
        self.now = 2000000000
        self.keys = GardenKeys(self.authority, clock=lambda: self.now)
        self.key = VirtualKey()
        self.register(self.key)

    def register(self, key, grant=None):
        request = self.keys.begin_registration(self.player['credential'], management_grant=grant)
        return self.keys.finish_registration(request['challenge_id'], key.registration(request['options']))

    def authenticate(self, key=None, *, purpose='login', count=1):
        request = self.keys.begin_authentication(self.player['principal_id'], purpose=purpose)
        result = self.keys.finish_authentication(request['challenge_id'], (key or self.key).assertion(request['options'], count=count), purpose=purpose)
        if purpose == 'login': self.player['credential'] = result['credential']
        return result

    def test_login_rotates_software_credential_preserves_garden_balance_and_single_grant(self):
        old = self.player['credential']
        result = self.authenticate()
        self.assertEqual(result['garden_id'], self.player['garden_id'])
        self.assertEqual(self.authority.wallet(result['credential'])['balance'], 1000)
        with self.assertRaises(Rejected): self.authority.wallet(old)
        with self.authority.connection() as db:
            self.assertEqual(db.execute('SELECT count(*) FROM starter_grants WHERE principal=?', (self.player['principal_id'],)).fetchone()[0], 1)
            self.assertNotIn(old.encode(), Path(self.authority.path).read_bytes())

    def test_replayed_assertion_and_parallel_completion_have_one_winner(self):
        req = self.keys.begin_authentication(self.player['principal_id'])
        response = self.key.assertion(req['options'])
        def finish(_):
            try: return self.keys.finish_authentication(req['challenge_id'], response)
            except Rejected: return None
        with ThreadPoolExecutor(2) as pool: results = list(pool.map(finish, range(2)))
        self.assertEqual(sum(r is not None for r in results), 1)

    def test_wrong_origin_rp_cross_origin_uv_and_presence_fail_closed_and_consume(self):
        for parameters in [dict(origin='https://evil.example'), dict(rp='evil.example'), dict(cross=True), dict(uv=False), dict(up=False)]:
            with self.subTest(parameters=parameters):
                req = self.keys.begin_authentication(self.player['principal_id'])
                with self.assertRaises((Rejected, ValueError)):
                    self.keys.finish_authentication(req['challenge_id'], self.key.assertion(req['options'], **parameters))
                with self.assertRaises(Rejected):
                    self.keys.finish_authentication(req['challenge_id'], self.key.assertion(req['options']))

    def test_wrong_key_bad_signature_and_modified_challenge_denied(self):
        for kind in ['other', 'signature', 'challenge']:
            req = self.keys.begin_authentication(self.player['principal_id'])
            key = VirtualKey() if kind == 'other' else self.key
            response = key.assertion(req['options'])
            if kind == 'signature': response['response']['signature'] = 'AA'
            if kind == 'challenge':
                alt = self.keys.begin_authentication(self.player['principal_id'])
                response = self.key.assertion(alt['options'])
            with self.assertRaises((Rejected, ValueError)):
                self.keys.finish_authentication(req['challenge_id'], response)

    def test_expiry_purpose_and_zero_counter_semantics(self):
        req = self.keys.begin_authentication(self.player['principal_id'])
        self.now += 120
        with self.assertRaises(Rejected): self.keys.finish_authentication(req['challenge_id'], self.key.assertion(req['options']))
        self.authenticate(count=0)
        self.authenticate(count=0)  # WebAuthn permits unsupported counters, no clone-proof claim.
        with self.assertRaises(Rejected): self.keys.begin_authentication(self.player['principal_id'], purpose='recovery-bypass')
        with self.assertRaises(Rejected): self.keys.finish_authentication('unused', {}, purpose='register')

    def test_non_increasing_counter_denied(self):
        self.authenticate(count=3)
        for count in [3, 2, 0]:
            with self.assertRaises(Rejected): self.authenticate(count=count)
        self.authenticate(count=4)

    def test_replacement_requires_live_key_assertion_and_revoke_invalidates_pending_challenge(self):
        with self.assertRaises(Rejected): self.keys.begin_registration(self.player['credential'])
        grant = self.authenticate(purpose='manage')['management_grant']
        second = VirtualKey(); self.register(second, grant)
        with self.assertRaises(Rejected): self.keys.begin_registration(self.player['credential'], management_grant=grant)
        pending = self.keys.begin_authentication(self.player['principal_id'])
        grant = self.authenticate(second, purpose='manage')['management_grant']
        self.keys.revoke_key(self.player['credential'], self.key.id, grant)
        with self.assertRaises(Rejected): self.keys.finish_authentication(pending['challenge_id'], self.key.assertion(pending['options']))
        with self.assertRaises((Rejected, ValueError)): self.authenticate(self.key, count=2)
        self.authenticate(second, count=2)
        grant = self.authenticate(second, purpose='manage', count=3)['management_grant']
        with self.assertRaises(Rejected): self.keys.revoke_key(self.player['credential'], second.id, grant)

    def test_management_grant_is_scoped_expiring_and_set_revision_bound(self):
        grant = self.authenticate(purpose='manage')['management_grant']
        other_key = VirtualKey()
        request = self.keys.begin_registration(self.other['credential'])
        self.keys.finish_registration(request['challenge_id'], other_key.registration(request['options']))
        with self.assertRaises(Rejected): self.keys.begin_registration(self.other['credential'], management_grant=grant)
        self.now += 120
        with self.assertRaises(Rejected): self.keys.begin_registration(self.player['credential'], management_grant=grant)

    def test_registration_rejects_bad_origin_rp_uv_cross_and_duplicate_identity(self):
        for params in [dict(origin='https://evil.example'),dict(rp='evil.example'),dict(uv=False),dict(cross=True)]:
            grant = self.authenticate(purpose='manage', count=self.now)['management_grant']; self.now += 1
            req = self.keys.begin_registration(self.player['credential'], management_grant=grant)
            with self.assertRaises((Rejected, ValueError)):
                self.keys.finish_registration(req['challenge_id'], VirtualKey().registration(req['options'], **params))
        # Credential IDs are global, not re-bound to another Garden ID.
        req = self.keys.begin_registration(self.other['credential'])
        with self.assertRaises((Rejected, ValueError)):
            self.keys.finish_registration(req['challenge_id'], self.key.registration(req['options']))

    def test_revoked_bootstrap_authorizer_cannot_finish_pending_registration(self):
        req = self.keys.begin_registration(self.other['credential'])
        self.authority.rotate(self.other['credential'])
        with self.assertRaises(Rejected):
            self.keys.finish_registration(req['challenge_id'], VirtualKey().registration(req['options']))

    def test_parallel_bootstrap_and_pending_key_management_are_revision_fenced(self):
        a = self.keys.begin_registration(self.other['credential'])
        b = self.keys.begin_registration(self.other['credential'])
        self.keys.finish_registration(a['challenge_id'], VirtualKey().registration(a['options']))
        with self.assertRaises(Rejected):
            self.keys.finish_registration(b['challenge_id'], VirtualKey().registration(b['options']))
        first = self.authenticate(purpose='manage', count=1)['management_grant']
        second = self.authenticate(purpose='manage', count=2)['management_grant']
        pending = self.keys.begin_registration(self.player['credential'], management_grant=first)
        self.register(VirtualKey(), second)
        with self.assertRaises(Rejected):
            self.keys.finish_registration(pending['challenge_id'], VirtualKey().registration(pending['options']))

    def test_schema_creation_preserves_enclosing_write_transaction(self):
        authority = self.authority
        class GuardedAuthority:
            @contextmanager
            def connection(self, *, write=False):
                if not write:
                    raise AssertionError("Schema mutation requires witness write admission")
                with authority.connection(write=write) as db:
                    assert db.in_transaction
                    yield db
                    assert db.in_transaction, "DDL escaped enclosing witness transaction"
        GardenKeys(GuardedAuthority(), clock=lambda: self.now)

    def test_no_physical_device_attestation_or_private_save_keys_claimed(self):
        with self.assertRaises(ValueError): GardenKeys(self.authority, rp_id='production.example', origin='https://production.example')
        with self.authority.connection() as db:
            stored = db.execute('SELECT data FROM webauthn_keys').fetchall()
            self.assertEqual(len(stored), 1)
        # Successful UV assertions authenticate the key holder, not a USB serial number.
        self.assertNotIn(self.key.secret.private_numbers().private_value.to_bytes(32,'big'), Path(self.authority.path).read_bytes())


if __name__ == '__main__': unittest.main()
