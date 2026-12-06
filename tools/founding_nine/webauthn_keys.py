"""Opt-in WebAuthn verifier for fictional enrolled gardens; no HTTP endpoints.

python-fido2 verifies the WebAuthn protocol. Attestation NONE deliberately makes
no physical-device or hardware key-storage claim. No save encryption keys here.
"""
from __future__ import annotations

import json
import secrets
import time

from fido2.server import Fido2Server
from fido2.webauthn import (
    AttestedCredentialData, AuthenticationResponse, RegistrationResponse,
    PublicKeyCredentialRpEntity, PublicKeyCredentialUserEntity,
    UserVerificationRequirement,
)

from .service import Rejected, digest, opaque


class GardenKeys:
    """Separate credential registry in the existing Authority transaction store."""

    def __init__(self, authority, *, rp_id="localhost", origin="http://localhost", clock=time.time):
        # Fixed local lab RP. Changing deployment origin/RP needs a separate review.
        if (rp_id, origin) != ("localhost", "http://localhost"):
            raise ValueError("Only the reviewed localhost lab RP is supported")
        self.authority, self.clock = authority, clock
        self.server = Fido2Server(PublicKeyCredentialRpEntity(id=rp_id, name="Allotment fictional lab"),
                                 verify_origin=lambda value: value == origin)
        with authority.connection(write=True) as db:
            # Individual DDL statements preserve the transaction/witness guard.
            # sqlite3.executescript would implicitly commit outside that guard.
            for statement in """
                CREATE TABLE IF NOT EXISTS key_generations (
                    principal TEXT PRIMARY KEY REFERENCES principals(id), revision INTEGER NOT NULL);
                CREATE TABLE IF NOT EXISTS webauthn_keys (
                    id BLOB PRIMARY KEY, principal TEXT NOT NULL REFERENCES principals(id),
                    data BLOB NOT NULL, counter INTEGER NOT NULL, revoked INTEGER NOT NULL DEFAULT 0);
                CREATE TABLE IF NOT EXISTS webauthn_challenges (
                    id TEXT PRIMARY KEY, principal TEXT NOT NULL REFERENCES principals(id),
                    kind TEXT NOT NULL, state TEXT NOT NULL, revision INTEGER NOT NULL,
                    expires INTEGER NOT NULL, used INTEGER NOT NULL DEFAULT 0, authorizer TEXT);
                CREATE TABLE IF NOT EXISTS key_management_grants (
                    hash TEXT PRIMARY KEY, principal TEXT NOT NULL REFERENCES principals(id),
                    revision INTEGER NOT NULL, expires INTEGER NOT NULL, used INTEGER NOT NULL DEFAULT 0);
            """.split(";"):
                if statement.strip():
                    db.execute(statement)

    @staticmethod
    def _revision(db, principal):
        db.execute("INSERT OR IGNORE INTO key_generations VALUES (?,0)", (principal,))
        return db.execute("SELECT revision FROM key_generations WHERE principal=?", (principal,)).fetchone()[0]

    @staticmethod
    def _keys(db, principal):
        return [AttestedCredentialData(row[0]) for row in db.execute(
            "SELECT data FROM webauthn_keys WHERE principal=? AND revoked=0", (principal,))]

    def _challenge(self, db, principal, kind, state, authorizer=None):
        identifier = opaque()
        db.execute("INSERT INTO webauthn_challenges(id,principal,kind,state,revision,expires,authorizer) VALUES (?,?,?,?,?,?,?)",
                   (identifier, principal, kind, json.dumps(state), self._revision(db, principal), int(self.clock()) + 120, authorizer))
        return identifier

    def _consume(self, identifier, kind):
        # Consumption commits even if verification later fails. No response retry.
        with self.authority.connection(write=True) as db:
            row = db.execute("SELECT * FROM webauthn_challenges WHERE id=?", (identifier,)).fetchone()
            if row is None or row['kind'] != kind or row['used'] or int(self.clock()) >= row['expires']:
                raise Rejected("Challenge denied")
            db.execute("UPDATE webauthn_challenges SET used=1 WHERE id=?", (identifier,))
            return dict(row)

    def _current(self, db, challenge):
        if int(self.clock()) >= challenge['expires']:
            raise Rejected("Challenge expired")
        if self._revision(db, challenge['principal']) != challenge['revision']:
            raise Rejected("Credential set changed; start again")

    def _grant(self, db, principal, token):
        if not isinstance(token, str) or len(token) != 64:
            raise Rejected("Key management requires a fresh verified key assertion")
        row = db.execute("SELECT * FROM key_management_grants WHERE hash=?", (digest(token),)).fetchone()
        if (row is None or row['principal'] != principal or row['used'] or int(self.clock()) >= row['expires']
                or row['revision'] != self._revision(db, principal)):
            raise Rejected("Key management grant denied")
        db.execute("UPDATE key_management_grants SET used=1 WHERE hash=?", (row['hash'],))

    def begin_registration(self, bearer, *, management_grant=None):
        with self.authority.connection(write=True) as db:
            principal = self.authority._authenticate(db, bearer, 'gardener')
            garden = db.execute("SELECT id FROM gardens WHERE owner=?", (principal,)).fetchone()
            if garden is None:
                raise Rejected("Enrolled garden required")
            keys = self._keys(db, principal)
            # Initial trusted bootstrap inherits the software enrollment boundary.
            # After that, a stolen bearer alone cannot add a replacement key.
            if db.execute("SELECT 1 FROM webauthn_keys WHERE principal=?", (principal,)).fetchone():
                self._grant(db, principal, management_grant)
            options, state = self.server.register_begin(
                PublicKeyCredentialUserEntity(id=bytes.fromhex(principal), name=principal, display_name="Fictional gardener"),
                keys, user_verification=UserVerificationRequirement.REQUIRED)
            return {'challenge_id': self._challenge(db, principal, 'register', state, digest(bearer)), 'options': dict(options)}

    def finish_registration(self, identifier, response):
        challenge = self._consume(identifier, 'register')
        with self.authority.connection(write=True) as db:
            self._current(db, challenge)
            if db.execute("SELECT 1 FROM credentials WHERE hash=? AND principal=? AND revoked=0",
                          (challenge['authorizer'], challenge['principal'])).fetchone() is None:
                raise Rejected("Registration authorizer revoked")
            parsed = RegistrationResponse.from_dict(response)
            if parsed.response.client_data.cross_origin:
                raise Rejected("Cross-origin context denied")
            data = self.server.register_complete(json.loads(challenge['state']), parsed)
            credential = data.credential_data
            if credential is None or not 1 <= len(credential.credential_id) <= 1024:
                raise Rejected("Credential denied")
            if db.execute("SELECT 1 FROM webauthn_keys WHERE id=?", (credential.credential_id,)).fetchone():
                raise Rejected("Credential already registered")
            db.execute("INSERT INTO webauthn_keys(id,principal,data,counter) VALUES (?,?,?,?)",
                       (credential.credential_id, challenge['principal'], bytes(credential), data.counter))
            db.execute("UPDATE key_generations SET revision=revision+1 WHERE principal=?", (challenge['principal'],))
            return credential.credential_id

    def begin_authentication(self, principal, *, purpose="login"):
        if purpose not in ('login', 'manage'):
            raise Rejected("Purpose denied")
        with self.authority.connection(write=True) as db:
            keys = self._keys(db, principal)
            if not keys:
                raise Rejected("No active key")
            options, state = self.server.authenticate_begin(keys, user_verification=UserVerificationRequirement.REQUIRED)
            return {'challenge_id': self._challenge(db, principal, purpose, state), 'options': dict(options)}

    def finish_authentication(self, identifier, response, *, purpose="login"):
        if purpose not in ('login', 'manage'):
            raise Rejected("Purpose denied")
        challenge = self._consume(identifier, purpose)
        with self.authority.connection(write=True) as db:
            self._current(db, challenge)
            parsed = AuthenticationResponse.from_dict(response)
            if parsed.response.client_data.cross_origin:
                raise Rejected("Cross-origin context denied")
            credential = self.server.authenticate_complete(json.loads(challenge['state']), self._keys(db, challenge['principal']), parsed)
            old = db.execute("SELECT counter FROM webauthn_keys WHERE id=? AND revoked=0", (credential.credential_id,)).fetchone()[0]
            count = parsed.response.authenticator_data.counter
            # Zero counters are allowed by WebAuthn; counter checks cannot prove
            # that a synced/passkey credential or authenticator was not cloned.
            if (old != 0 or count != 0) and count <= old:
                raise Rejected("Non-increasing signature counter")
            db.execute("UPDATE webauthn_keys SET counter=? WHERE id=?", (count, credential.credential_id))
            principal = challenge['principal']
            if purpose == 'manage':
                token = secrets.token_hex(32)
                db.execute("INSERT INTO key_management_grants VALUES (?,?,?,?,0)",
                           (digest(token), principal, challenge['revision'], int(self.clock()) + 120))
                return {'management_grant': token}
            db.execute("UPDATE credentials SET revoked=1 WHERE principal=?", (principal,))
            token = self.authority._credential(db, principal)
            garden = db.execute("SELECT id FROM gardens WHERE owner=?", (principal,)).fetchone()[0]
            return {'principal_id': principal, 'garden_id': garden, 'credential': token}

    def revoke_key(self, bearer, credential_id, management_grant):
        with self.authority.connection(write=True) as db:
            principal = self.authority._authenticate(db, bearer, 'gardener')
            self._grant(db, principal, management_grant)
            if len(self._keys(db, principal)) < 2:
                raise Rejected("Register a replacement before revoking the last key")
            if db.execute("UPDATE webauthn_keys SET revoked=1 WHERE id=? AND principal=? AND revoked=0",
                          (credential_id, principal)).rowcount != 1:
                raise Rejected("Key denied")
            db.execute("UPDATE key_generations SET revision=revision+1 WHERE principal=?", (principal,))
