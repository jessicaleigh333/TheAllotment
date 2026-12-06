import json
from contextlib import contextmanager
from pathlib import Path
import tempfile
import threading
import unittest
import urllib.request
import urllib.error

from .service import Authority, Rejected
from .steward import Steward, make_steward_server, render_dashboard, DAY


class StewardTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.authority = Authority(Path(self.tmp.name) / 'fictional.db')
        self.alice = self.authority.provision_garden()
        self.bob = self.authority.provision_garden()
        self.owner = self.authority.provision_report_owner()
        self.at = 2_000_000_000
        self.steward = Steward(self.authority, clock=lambda: self.at)

    def test_expiry_revocation_and_issuer_revocation(self):
        token = self.steward.issue(self.owner, ttl=10)
        self.assertEqual(2, self.steward.report(token)['occupied_slots'])
        self.at += 10
        with self.assertRaises(Rejected): self.steward.report(token)
        token = self.steward.issue(self.owner)
        self.steward.revoke(self.owner, token)
        with self.assertRaises(Rejected): self.steward.report(token)
        token = self.steward.issue(self.owner)
        with self.authority.connection(write=True) as db:
            db.execute("UPDATE credentials SET revoked=1 WHERE principal IN (SELECT id FROM principals WHERE role='owner_reports')")
        with self.assertRaises(Rejected): self.steward.report(token)

    def test_scope_minimization_and_role_denial(self):
        token = self.steward.issue(self.owner, {'neighborhood.read'})
        report = self.steward.report(token)
        self.assertNotIn('rune_circulation', report)
        self.assertNotIn('reconciled', report)
        self.assertIsNone(report['pending_invitations'])
        ledger = self.steward.report(self.steward.issue(self.owner, {'ledger.read'}))
        self.assertNotIn('occupied_slots', ledger)
        self.assertEqual(2000, ledger['rune_circulation'])
        with self.assertRaises(Rejected): self.steward.issue(self.alice['credential'])
        with self.assertRaises(Rejected): self.steward.report(self.owner)
        with self.assertRaises(Rejected): self.steward.issue(self.owner, {'payments.approve'})
        with self.assertRaises(Rejected): self.authority.wallet(token)
        with self.assertRaises(Rejected): self.authority.transfer(token, self.bob['garden_id'], 1, 'denied')

    def test_half_open_utc_flow_and_cumulative_reconciliation(self):
        first = self.authority.transfer(self.alice['credential'], self.bob['garden_id'], 40, 'first')
        second = self.authority.transfer(self.bob['credential'], self.alice['garden_id'], 12, 'second')
        with self.authority.connection(write=True) as db:
            # Fixture timestamps only; production receipt append-only stays in place.
            db.execute('DROP TRIGGER receipt_no_update')
            db.execute('UPDATE receipts SET at=? WHERE id=?', (self.at - 10, first['id']))
            db.execute('UPDATE receipts SET at=? WHERE id=?', (self.at, second['id']))
        token = self.steward.issue(self.owner)
        r = self.steward.report(token, start=self.at - 10, end=self.at)
        self.assertEqual((1, 40, 2), (r['window_transfer_count'], r['window_rune_volume'], r['transfer_count']))
        self.assertTrue(r['reconciled'])
        r = self.steward.report(token, start=self.at, end=self.at + 1)
        self.assertEqual((1, 12), (r['window_transfer_count'], r['window_rune_volume']))

    def test_bounded_inputs_no_private_fields_and_tamper_surface(self):
        token = self.steward.issue(self.owner)
        for start, end in [(True, self.at), (0, self.at), (self.at, self.at), (self.at, self.at+2)]:
            with self.assertRaises(Rejected): self.steward.report(token, start=start, end=end)
        for ttl in [True, 0, 3601]:
            with self.assertRaises(Rejected): self.steward.issue(self.owner, ttl=ttl)
        r = self.steward.report(token)
        serialized = json.dumps(r)
        for secret in [token, self.owner, self.alice['garden_id'], self.alice['principal_id']]:
            self.assertNotIn(secret, serialized)
        with self.authority.connection(write=True) as db:
            db.execute('UPDATE accounts SET balance=balance+1 WHERE garden=?', (self.alice['garden_id'],))
        self.assertFalse(self.steward.report(token)['reconciled'])
        page = render_dashboard(r)
        self.assertIn(b'private, read only', page)
        self.assertNotIn(token.encode(), page)

    def test_other_owner_cannot_revoke_another_owners_grant(self):
        token = self.steward.issue(self.owner)
        other = self.authority.provision_report_owner()
        self.steward.revoke(other, token)
        self.assertEqual(2, self.steward.report(token)['occupied_slots'])

    def test_expiry_is_checked_after_waiting_for_authority_admission(self):
        token = self.steward.issue(self.owner, ttl=5)
        original = self.authority.connection
        @contextmanager
        def delayed(*, write=False):
            with original(write=write) as db:
                if not write:
                    self.at += 5
                yield db
        self.authority.connection = delayed
        with self.assertRaises(Rejected):
            self.steward.report(token)

    def test_loopback_scoped_http_is_read_only_and_does_not_cache(self):
        token = self.steward.issue(self.owner)
        server = make_steward_server(self.steward)
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()
        self.addCleanup(server.server_close)
        self.addCleanup(server.shutdown)
        self.assertEqual('127.0.0.1', server.server_address[0])
        root = f'http://127.0.0.1:{server.server_address[1]}'
        def read(path, method='GET', auth=token):
            return urllib.request.urlopen(urllib.request.Request(root+path,
                headers={'Authorization': 'Bearer '+auth}, method=method), timeout=3)
        for path in ['/', '/v1/steward/report']:
            with read(path) as response:
                self.assertEqual('no-store', response.headers['Cache-Control'])
                self.assertLess(len(response.read()), 8192)
        for path, method, auth in [('/v1/steward/report?start=1&start=2','GET',token),
                ('/v1/steward/report?private=1','GET',token), ('/','POST',token), ('/','GET',self.owner)]:
            with self.assertRaises(urllib.error.HTTPError): read(path, method, auth)
        with self.assertRaises(urllib.error.HTTPError): read('/v1/steward/report?private=')
        self.steward.revoke(self.owner, token)
        with self.assertRaises(urllib.error.HTTPError): read('/')
