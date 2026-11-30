import concurrent.futures
import json
import multiprocessing
import os
import sqlite3
import tempfile
import threading
import unittest
import urllib.error
import urllib.request
from pathlib import Path

from .service import Authority, Rejected, make_server


def crash_after_debit(path, token, target):
    def crash():
        os._exit(71)
    Authority(path, after_debit=crash).transfer(token, target, 600, 'crash')


class AuthorityTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.path = Path(self.tmp.name) / 'fixture.sqlite3'
        self.service = Authority(self.path)
        self.alice = self.service.provision_garden()
        self.bob = self.service.provision_garden()
        self.owner = self.service.provision_report_owner()

    def tearDown(self):
        self.tmp.cleanup()

    def test_ninth_slot_race_has_one_winner(self):
        for _ in range(6):
            self.service.provision_garden()
        barrier = threading.Barrier(2)
        def claim(_):
            barrier.wait()
            try:
                return Authority(self.path).provision_garden()['garden_id']
            except Rejected:
                return None
        with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
            outcomes = list(pool.map(claim, range(2)))
        self.assertEqual(sum(value is not None for value in outcomes), 1)
        report = self.service.report(self.owner)
        self.assertEqual(report['occupied_slots'], 9)
        self.assertEqual(report['runes_issued'], 9000)
        self.assertTrue(report['reconciled'])

    def test_rotation_preserves_identity_balance_and_grant(self):
        old = self.alice['credential']
        receipt = self.service.transfer(old, self.bob['garden_id'], 100, 'before-rotation')
        replacement = self.service.rotate(old)
        with self.assertRaises(Rejected):
            self.service.wallet(old)
        reopened = Authority(self.path)
        self.assertEqual(reopened.wallet(replacement), {'garden_id': self.alice['garden_id'], 'balance': 900})
        self.assertEqual(reopened.transfer(replacement, self.bob['garden_id'], 100, 'before-rotation'), receipt)
        self.assertEqual(reopened.report(self.owner)['runes_issued'], 2000)
        with sqlite3.connect(self.path) as db:
            self.assertEqual(db.execute('SELECT count(*) FROM starter_grants').fetchone()[0], 2)
            self.assertNotIn(old, self.path.read_bytes().decode('latin1'))
            self.assertNotIn(replacement, self.path.read_bytes().decode('latin1'))

    def test_actor_scoped_retries_and_payload_mismatch(self):
        first = self.service.transfer(self.alice['credential'], self.bob['garden_id'], 100, 'same')
        self.assertEqual(self.service.transfer(self.alice['credential'], self.bob['garden_id'], 100, 'same'), first)
        with self.assertRaises(Rejected):
            self.service.transfer(self.alice['credential'], self.bob['garden_id'], 101, 'same')
        # Another principal may use the same key, without replaying Alice's command.
        second = self.service.transfer(self.bob['credential'], self.alice['garden_id'], 40, 'same')
        self.assertNotEqual(first['id'], second['id'])
        self.assertEqual(self.service.wallet(self.alice['credential'])['balance'], 940)
        self.assertEqual(self.service.report(self.owner)['transfer_count'], 2)

    def test_parallel_overspend_and_duplicate_retry(self):
        barrier = threading.Barrier(2)
        def transfer(key):
            barrier.wait()
            try:
                return Authority(self.path).transfer(self.alice['credential'], self.bob['garden_id'], 700, key)
            except Rejected:
                return None
        with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
            outcomes = list(pool.map(transfer, ['a', 'b']))
        self.assertEqual(sum(x is not None for x in outcomes), 1)
        self.assertEqual(self.service.wallet(self.alice['credential'])['balance'], 300)
        self.assertEqual(self.service.wallet(self.bob['credential'])['balance'], 1700)
        self.assertTrue(self.service.report(self.owner)['reconciled'])
        barrier = threading.Barrier(2)
        def retry(_):
            barrier.wait()
            return Authority(self.path).transfer(self.alice['credential'], self.bob['garden_id'], 200, 'retry')
        with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
            retried = list(pool.map(retry, range(2)))
        self.assertEqual(retried[0], retried[1])
        self.assertEqual(self.service.wallet(self.alice['credential'])['balance'], 100)
        self.assertEqual(self.service.report(self.owner)['transfer_count'], 2)

    def test_invalid_commands_roles_and_cross_garden_source(self):
        for amount in [True, False, 1.0, '1', 0, -1, 10_000_001]:
            with self.subTest(amount=amount), self.assertRaises(Rejected):
                self.service.transfer(self.alice['credential'], self.bob['garden_id'], amount, 'bad')
        for target in [self.alice['garden_id'], 'f' * 32, 'starter-issuance']:
            with self.subTest(target=target), self.assertRaises(Rejected):
                self.service.transfer(self.alice['credential'], target, 1, 'bad')
        with self.assertRaises(Rejected):
            self.service.transfer(self.owner, self.bob['garden_id'], 1, 'bad')
        with self.assertRaises(Rejected):
            self.service.report(self.alice['credential'])
        with self.assertRaises(Rejected):
            self.service.rotate(self.owner)
        with self.assertRaises(Rejected):
            self.service.wallet(self.alice['garden_id'])
        # Source derives solely from the credential, never a supplied Garden ID.
        self.service.transfer(self.bob['credential'], self.alice['garden_id'], 25, 'own-source')
        self.assertEqual(self.service.wallet(self.alice['credential'])['balance'], 1025)
        self.assertEqual(self.service.wallet(self.bob['credential'])['balance'], 975)

    def test_process_crash_rolls_back_debit_receipt_and_reopens(self):
        child = multiprocessing.Process(target=crash_after_debit,
            args=(str(self.path), self.alice['credential'], self.bob['garden_id']))
        child.start()
        child.join(timeout=10)
        self.assertFalse(child.is_alive())
        self.assertEqual(child.exitcode, 71)
        reopened = Authority(self.path)
        self.assertEqual(reopened.wallet(self.alice['credential'])['balance'], 1000)
        self.assertEqual(reopened.wallet(self.bob['credential'])['balance'], 1000)
        self.assertEqual(reopened.report(self.owner)['transfer_count'], 0)
        reopened.transfer(self.alice['credential'], self.bob['garden_id'], 600, 'crash')
        self.assertEqual(reopened.wallet(self.alice['credential'])['balance'], 400)
        self.assertTrue(reopened.report(self.owner)['reconciled'])

    def test_postings_reconstruct_every_account_and_total(self):
        self.service.transfer(self.alice['credential'], self.bob['garden_id'], 400, '1')
        self.service.transfer(self.bob['credential'], self.alice['garden_id'], 170, '2')
        with sqlite3.connect(self.path) as db:
            self.assertEqual(db.execute('SELECT count(*) FROM accounts a WHERE a.balance != '
                '(SELECT sum(delta) FROM postings p WHERE p.account=a.id)').fetchone()[0], 0)
            self.assertEqual(db.execute('SELECT sum(delta) FROM postings').fetchone()[0], 0)
            with self.assertRaises(sqlite3.IntegrityError):
                db.execute('UPDATE postings SET delta=delta+1')
            with self.assertRaises(sqlite3.IntegrityError):
                db.execute('UPDATE accounts SET balance=-1 WHERE garden=?', (self.alice['garden_id'],))

    def test_reconciliation_detects_balanced_account_tampering(self):
        with sqlite3.connect(self.path) as db:
            db.execute('UPDATE accounts SET balance=balance+10 WHERE garden=?', (self.alice['garden_id'],))
            db.execute('UPDATE accounts SET balance=balance-10 WHERE garden=?', (self.bob['garden_id'],))
        self.assertFalse(self.service.report(self.owner)['reconciled'])

    def test_http_is_loopback_read_only_and_owner_only(self):
        server = make_server(self.service)
        self.assertEqual(server.server_address[0], '127.0.0.1')
        worker = threading.Thread(target=server.serve_forever, daemon=True)
        worker.start()
        url = f'http://127.0.0.1:{server.server_address[1]}'
        def request(path, credential=None, method='GET'):
            headers = {'Authorization': 'Bearer ' + credential} if credential else {}
            return urllib.request.urlopen(urllib.request.Request(url + path, headers=headers, method=method), timeout=3)
        try:
            for token in [None, self.alice['credential'], 'f' * 64]:
                with self.subTest(token_present=token is not None), self.assertRaises(urllib.error.HTTPError) as error:
                    request('/v1/steward/report', token)
                self.assertEqual(error.exception.code, 403)
            with request('/v1/steward/report', self.owner) as response:
                report = json.load(response)
                self.assertEqual(report['rune_circulation'], 2000)
                self.assertEqual(response.headers['Cache-Control'], 'no-store')
                self.assertNotIn(self.alice['garden_id'], json.dumps(report))
                self.assertNotIn(self.alice['principal_id'], json.dumps(report))
                self.assertNotIn(self.owner, json.dumps(report))
            with request('/', self.owner) as response:
                self.assertIn(b'Fictional local prototype', response.read())
            for method, path, expected in [('POST', '/v1/steward/report', 501),
                                            ('GET', '/transfer', 404), ('GET', '/v1/steward/report?sql=select', 404)]:
                with self.assertRaises(urllib.error.HTTPError) as error:
                    request(path, self.owner, method)
                self.assertEqual(error.exception.code, expected)
        finally:
            server.shutdown()
            worker.join(timeout=5)
            server.server_close()


if __name__ == '__main__':
    unittest.main()
