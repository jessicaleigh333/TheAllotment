"""Disposable authority tests; no local game save or network access."""
import concurrent.futures
import json
import multiprocessing
import os
from pathlib import Path
import sqlite3
import tempfile
import threading
import unittest

from .inventory import FixtureInventoryAuthority
from .service import MAX_RUNES, Rejected


def crash_sale(path, buyer, sale, host, stage):
    authority = FixtureInventoryAuthority(
        path, inventory_clock=lambda: 1000,
        inventory_fault=lambda at: os._exit(76) if at == stage else None)
    authority.accept_sale(buyer, sale, 'crashing-buy', host_credential=host, epoch=1)


class InventoryTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.path = Path(self.temp.name) / 'fictional.sqlite3'
        self.now = 1000
        self.authority = FixtureInventoryAuthority(self.path, inventory_clock=lambda: self.now)
        self.host = self.authority.register_host()
        self.a = self.authority.bootstrap_owner(self.host['host_credential'])
        self.b = self.enroll()
        self.c = self.enroll()
        self.owner_report = self.authority.provision_report_owner()
        self.asset = self.authority.issue_fixture_asset(self.a['garden_id'], 'basil@seed', 'seed-event')

    def enroll(self):
        recipient = self.authority.create_recipient()
        invitation = self.authority.invite(self.a['credential'], recipient['principal_id'], self.host['host_id'])
        return {**recipient, **self.authority.accept(recipient['credential'], invitation['invitation'], self.host['host_credential'])}

    def args(self):
        return {'host_credential': self.host['host_credential'], 'epoch': 1}

    def sale(self, amount=200, **kwargs):
        return self.authority.reserve_sale(self.a['credential'], self.asset, self.b['garden_id'],
                                           amount, 'offer', **self.args(), **kwargs)['sale_id']

    def state(self):
        with self.authority.connection() as db:
            return {table: [tuple(row) for row in db.execute('SELECT * FROM ' + table + ' ORDER BY 1')]
                    for table in ['shared_assets', 'asset_custody', 'asset_operations', 'asset_sales',
                                  'accounts', 'receipts', 'postings', 'starter_grants']}

    def clean(self):
        self.assertTrue(self.authority.inventory_report(self.owner_report)['reconciled'])
        self.assertTrue(self.authority.report(self.owner_report)['reconciled'])

    def test_source_event_one_asset_retry_payload_mismatch_and_stable_identity(self):
        self.assertEqual(self.asset, self.authority.issue_fixture_asset(self.a['garden_id'], 'basil@seed', 'seed-event'))
        for garden, catalog in [(self.b['garden_id'], 'basil@seed'), (self.a['garden_id'], 'cosmos@seed')]:
            with self.assertRaises(Rejected):
                self.authority.issue_fixture_asset(garden, catalog, 'seed-event')
        self.authority.transfer_asset(self.a['credential'], self.asset, self.b['garden_id'], 'gift', **self.args())
        self.assertEqual(self.asset, self.authority.inventory(self.b['credential'])[0]['asset_id'])
        self.assertEqual([], self.authority.inventory(self.a['credential']))
        self.clean()

    def test_private_offline_claims_unknown_assets_and_report_roles_denied(self):
        before = self.state()
        with self.assertRaises(Rejected):
            self.authority.issue_fixture_asset(self.a['credential'], 'basil@seed', 'fake-client-harvest')
        with self.assertRaises(Rejected):
            self.authority.issue_fixture_asset(self.a['garden_id'], 'offline-harvest', 'fake-client-harvest')
        with self.assertRaises(Rejected):
            self.authority.transfer_asset(self.b['credential'], self.asset, self.c['garden_id'], 'steal', **self.args())
        with self.assertRaises(Rejected):
            self.authority.transfer_asset(self.owner_report, self.asset, self.b['garden_id'], 'owner-steal', **self.args())
        with self.assertRaises(Rejected):
            self.authority.inventory_report(self.a['credential'])
        self.assertEqual(before, self.state())

    def test_gift_and_sale_retry_is_actor_scoped_and_payload_bound(self):
        first = self.authority.transfer_asset(self.a['credential'], self.asset, self.b['garden_id'], 'gift', **self.args())
        self.assertEqual(first, self.authority.transfer_asset(self.a['credential'], self.asset, self.b['garden_id'], 'gift', **self.args()))
        with self.assertRaises(Rejected):
            self.authority.transfer_asset(self.a['credential'], self.asset, self.c['garden_id'], 'gift', **self.args())
        self.authority.transfer_asset(self.b['credential'], self.asset, self.a['garden_id'], 'gift', **self.args())
        sale = self.sale()
        bought = self.authority.accept_sale(self.b['credential'], sale, 'buy', **self.args())
        self.assertEqual(bought, self.authority.accept_sale(self.b['credential'], sale, 'buy', **self.args()))
        with self.assertRaises(Rejected):
            self.authority.accept_sale(self.c['credential'], sale, 'buy', **self.args())
        self.assertEqual(1200, self.authority.wallet(self.a['credential'])['balance'])
        self.assertEqual(800, self.authority.wallet(self.b['credential'])['balance'])
        self.clean()

    def test_reservation_preserves_custody_and_blocks_double_gift_sale(self):
        sale = self.sale()
        self.assertEqual(self.asset, self.authority.inventory(self.a['credential'])[0]['asset_id'])
        with self.assertRaises(Rejected):
            self.authority.transfer_asset(self.a['credential'], self.asset, self.c['garden_id'], 'gift', **self.args())
        with self.assertRaises(Rejected):
            self.authority.reserve_sale(self.a['credential'], self.asset, self.c['garden_id'], 1, 'offer-2', **self.args())
        self.assertEqual(1000, self.authority.wallet(self.b['credential'])['balance'])
        self.authority.cancel_sale(self.a['credential'], sale, 'cancel', **self.args())
        with self.assertRaises(Rejected):
            self.authority.accept_sale(self.b['credential'], sale, 'late-buy', **self.args())
        self.authority.transfer_asset(self.a['credential'], self.asset, self.c['garden_id'], 'gift', **self.args())
        self.clean()

    def test_expiry_is_exact_and_requires_explicit_cancellation(self):
        sale = self.sale(ttl=10)
        self.now = 1010
        before = self.state()
        with self.assertRaises(Rejected):
            self.authority.accept_sale(self.b['credential'], sale, 'expired', **self.args())
        self.assertEqual(before, self.state())
        self.authority.cancel_sale(self.a['credential'], sale, 'cancel', **self.args())
        self.clean()

    def test_invalid_prices_lifetimes_self_transfer_missing_target_preserve_state(self):
        before = self.state()
        for amount in [True, False, 0, -1, 1.5, '200', MAX_RUNES + 1]:
            with self.assertRaises(Rejected):
                self.authority.reserve_sale(self.a['credential'], self.asset, self.b['garden_id'], amount, 'bad', **self.args())
        for ttl in [True, 0, -1, 86401, 1.5]:
            with self.assertRaises(Rejected):
                self.authority.reserve_sale(self.a['credential'], self.asset, self.b['garden_id'], 200, 'bad', ttl=ttl, **self.args())
        for target in [self.a['garden_id'], '0' * 32]:
            with self.assertRaises(Rejected):
                self.authority.transfer_asset(self.a['credential'], self.asset, target, 'bad', **self.args())
        self.assertEqual(before, self.state())

    def test_insufficient_funds_and_seller_balance_limit_no_asset_or_rune_change(self):
        sale = self.sale(1001)
        before = self.state()
        with self.assertRaises(Rejected):
            self.authority.accept_sale(self.b['credential'], sale, 'poor', **self.args())
        self.assertEqual(before, self.state())
        self.authority.cancel_sale(self.a['credential'], sale, 'cancel', **self.args())
        sale = self.authority.reserve_sale(self.a['credential'], self.asset, self.b['garden_id'], 1, 'new-offer', **self.args())['sale_id']
        with self.authority.connection(write=True) as db:
            db.execute('UPDATE accounts SET balance=? WHERE garden=?', (MAX_RUNES, self.a['garden_id']))
        before = self.state()
        with self.assertRaises(Rejected):
            self.authority.accept_sale(self.b['credential'], sale, 'over-limit', **self.args())
        self.assertEqual(before, self.state())
        self.assertFalse(self.authority.inventory_report(self.owner_report)['reconciled'])

    def test_faults_roll_back_every_sale_stage_including_receipts_and_custody(self):
        sale = self.sale()
        for stage in ['buyer-debited', 'sale-settled', 'before-commit']:
            def fail(at):
                if at == stage:
                    raise OSError('injected full disk')
            faulty = FixtureInventoryAuthority(self.path, inventory_clock=lambda: self.now, inventory_fault=fail)
            before = self.state()
            with self.assertRaises(OSError):
                faulty.accept_sale(self.b['credential'], sale, 'faulted', **self.args())
            self.assertEqual(before, self.state())
        self.authority.accept_sale(self.b['credential'], sale, 'faulted', **self.args())
        self.clean()

    def test_actual_process_death_rolls_back_sale_and_reopen_is_safe(self):
        sale = self.sale()
        for stage in ['buyer-debited', 'sale-settled', 'before-commit']:
            before = self.state()
            process = multiprocessing.get_context('spawn').Process(
                target=crash_sale, args=(str(self.path), self.b['credential'], sale,
                                         self.host['host_credential'], stage))
            process.start()
            process.join(15)
            self.assertFalse(process.is_alive())
            self.assertEqual(76, process.exitcode)
            self.assertEqual(before, self.state())
        reopened = FixtureInventoryAuthority(self.path, inventory_clock=lambda: self.now)
        reopened.accept_sale(self.b['credential'], sale, 'after-crash', **self.args())
        self.clean()

    def test_competing_reservations_have_one_winner(self):
        barrier = threading.Barrier(2)
        def reserve(buyer):
            barrier.wait()
            try:
                return self.authority.reserve_sale(self.a['credential'], self.asset, buyer, 200, buyer, **self.args())
            except Rejected:
                return None
        with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
            results = list(pool.map(reserve, [self.b['garden_id'], self.c['garden_id']]))
        self.assertEqual(1, sum(item is not None for item in results))
        self.clean()

    def test_simultaneous_duplicate_accept_has_one_receipt_and_single_payment(self):
        sale = self.sale()
        barrier = threading.Barrier(2)
        def buy(_):
            barrier.wait()
            return self.authority.accept_sale(self.b['credential'], sale, 'same', **self.args())
        with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
            results = list(pool.map(buy, range(2)))
        self.assertEqual(results[0], results[1])
        with self.authority.connection() as db:
            self.assertEqual(1, db.execute("SELECT count(*) FROM receipts WHERE kind='transfer'").fetchone()[0])
            self.assertEqual(1, db.execute("SELECT count(*) FROM asset_custody WHERE sequence>0").fetchone()[0])
        self.clean()

    def test_competing_accept_and_cancel_cannot_both_settle(self):
        sale = self.sale()
        barrier = threading.Barrier(2)
        def run(kind):
            barrier.wait()
            try:
                if kind == 'buy':
                    self.authority.accept_sale(self.b['credential'], sale, 'buy', **self.args())
                else:
                    self.authority.cancel_sale(self.a['credential'], sale, 'cancel', **self.args())
                return kind
            except Rejected:
                return None
        with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
            results = list(pool.map(run, ['buy', 'cancel']))
        self.assertEqual(1, sum(item is not None for item in results))
        self.clean()

    def test_two_distinct_sales_cannot_overspend_one_buyer_balance(self):
        other = self.authority.issue_fixture_asset(self.c['garden_id'], 'cosmos@seed', 'other-source')
        first = self.sale(700)
        second = self.authority.reserve_sale(self.c['credential'], other, self.b['garden_id'], 700, 'offer', **self.args())['sale_id']
        barrier = threading.Barrier(2)
        def buy(sale):
            barrier.wait()
            try:
                return self.authority.accept_sale(self.b['credential'], sale, sale, **self.args())
            except Rejected:
                return None
        with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
            results = list(pool.map(buy, [first, second]))
        self.assertEqual(1, sum(item is not None for item in results))
        self.assertEqual(300, self.authority.wallet(self.b['credential'])['balance'])
        self.assertEqual(1, len(self.authority.inventory(self.b['credential'])))
        self.clean()

    def test_seller_host_revocation_invalidates_standing_offer(self):
        sale = self.sale()
        other_host = self.authority.register_host()
        migration = self.authority.freeze(self.b['credential'], self.host['host_credential'], 1, other_host['host_id'])
        self.authority.commit_migration(self.b['credential'], migration['migration_id'])
        self.authority.acknowledge(self.b['credential'], migration['migration_id'], other_host['host_credential'], migration['epoch'])
        self.authority.revoke_host(self.host['host_credential'])
        before = self.state()
        with self.assertRaises(Rejected):
            self.authority.accept_sale(self.b['credential'], sale, 'revoked-seller-host', host_credential=other_host['host_credential'], epoch=migration['epoch'])
        self.assertEqual(before, self.state())

    def test_seller_credential_rotation_or_revoke_requires_new_consent(self):
        sale = self.sale()
        replacement = self.authority.rotate(self.a['credential'])
        with self.assertRaises(Rejected):
            self.authority.accept_sale(self.b['credential'], sale, 'rotated-seller', **self.args())
        self.authority.cancel_sale(replacement, sale, 'cancel', **self.args())
        sale = self.authority.reserve_sale(replacement, self.asset, self.b['garden_id'], 200, 'offer-again', **self.args())['sale_id']
        self.authority.revoke(replacement)
        before = self.state()
        with self.assertRaises(Rejected):
            self.authority.accept_sale(self.b['credential'], sale, 'revoked-seller', **self.args())
        self.assertEqual(before, self.state())

    def test_custody_chain_corruption_is_detected(self):
        self.authority.transfer_asset(self.a['credential'], self.asset, self.b['garden_id'], 'gift', **self.args())
        with self.authority.connection(write=True) as db:
            db.execute('DROP TRIGGER asset_custody_no_update')
            db.execute('UPDATE asset_custody SET previous_garden=? WHERE sequence=1', (self.c['garden_id'],))
        self.assertFalse(self.authority.inventory_report(self.owner_report)['reconciled'])

    def test_migration_or_revocation_denies_stale_host_and_cached_retry(self):
        sale = self.sale()
        new_host = self.authority.register_host()
        migration = self.authority.freeze(self.a['credential'], self.host['host_credential'], 1, new_host['host_id'])
        with self.assertRaises(Rejected):
            self.authority.accept_sale(self.b['credential'], sale, 'frozen-seller', **self.args())
        self.authority.commit_migration(self.a['credential'], migration['migration_id'])
        self.authority.acknowledge(self.a['credential'], migration['migration_id'], new_host['host_credential'], migration['epoch'])
        with self.assertRaises(Rejected):
            self.authority.accept_sale(self.b['credential'], sale, 'moved-seller', **self.args())
        with self.assertRaises(Rejected):
            self.authority.reserve_sale(self.a['credential'], self.asset, self.b['garden_id'], 200, 'offer', **self.args())
        self.authority.cancel_sale(self.a['credential'], sale, 'cancel', host_credential=new_host['host_credential'], epoch=migration['epoch'])
        replacement = self.authority.rotate(self.a['credential'])
        with self.assertRaises(Rejected):
            self.authority.cancel_sale(self.a['credential'], sale, 'cancel', host_credential=new_host['host_credential'], epoch=migration['epoch'])
        self.assertEqual({'sale_id': sale, 'state': 'cancelled'}, self.authority.cancel_sale(
            replacement, sale, 'cancel', host_credential=new_host['host_credential'], epoch=migration['epoch']))
        self.clean()

    def test_append_only_history_and_reconciliation_detect_balanced_financial_tamper(self):
        sale = self.sale()
        self.authority.accept_sale(self.b['credential'], sale, 'buy', **self.args())
        for table in ['asset_issuance', 'asset_operations', 'asset_custody']:
            with self.assertRaises(sqlite3.IntegrityError), self.authority.connection(write=True) as db:
                db.execute('DELETE FROM ' + table)
        # An administrator can bypass triggers. Even a balanced forged price is
        # detected against the sale's independently stored consent amount.
        with self.authority.connection(write=True) as db:
            db.execute('DROP TRIGGER posting_no_update')
            db.execute("UPDATE postings SET delta=CASE WHEN delta<0 THEN -201 ELSE 201 END WHERE receipt IN (SELECT ledger_receipt FROM asset_sales)")
            db.execute('UPDATE accounts SET balance=balance+1 WHERE garden=?', (self.a['garden_id'],))
            db.execute('UPDATE accounts SET balance=balance-1 WHERE garden=?', (self.b['garden_id'],))
        self.assertTrue(self.authority.report(self.owner_report)['reconciled'])
        self.assertFalse(self.authority.inventory_report(self.owner_report)['reconciled'])

    def test_report_omits_private_inventory_and_credentials(self):
        self.sale()
        report = self.authority.inventory_report(self.owner_report)
        self.assertEqual({'environment': 'fictional-local', 'asset_count': 1,
                          'reconciled': True, 'reserved_count': 1, 'sold_count': 0}, report)
        encoded = json.dumps(report)
        for secret in [self.asset, self.a['garden_id'], self.b['garden_id'], self.a['credential'], 'basil@seed']:
            self.assertNotIn(secret, encoded)


if __name__ == '__main__':
    unittest.main()
