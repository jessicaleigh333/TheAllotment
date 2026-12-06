"""The actual inventory/witness composition, using independent local files."""
import multiprocessing
import os
from pathlib import Path
import shutil
import sqlite3
import tempfile
import unittest

from .coordinator import FencedAuthority, Witness
from .inventory import FixtureInventoryAuthority, InventoryMixin
from .service import Rejected


class WitnessedInventory(InventoryMixin, FencedAuthority):
    pass


def crash_fenced_sale(path, witness_path, lease, token, sale, host):
    witness = Witness(witness_path)
    authority = WitnessedInventory(path, witness=witness, lease=lease, inventory_clock=lambda: 1000)
    witness.fault = lambda at: os._exit(77) if at == 'coordinator_committed' else None
    authority.accept_sale(token, sale, 'recover-buy', host_credential=host, epoch=1)


class FencedInventoryTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.path = self.root / 'authority.sqlite3'
        fixture = FixtureInventoryAuthority(self.path, inventory_clock=lambda: 1000)
        self.host = fixture.register_host()
        self.seller = fixture.bootstrap_owner(self.host['host_credential'])
        self.buyer = fixture.create_recipient()
        invitation = fixture.invite(self.seller['credential'], self.buyer['principal_id'], self.host['host_id'])
        self.buyer.update(fixture.accept(self.buyer['credential'], invitation['invitation'], self.host['host_credential']))
        self.report = fixture.provision_report_owner()
        self.asset = fixture.issue_fixture_asset(self.seller['garden_id'], 'basil@seed', 'source')
        self.witness_path = self.root / 'independent-witness.sqlite3'
        self.witness = Witness.bootstrap(self.witness_path, self.path)
        self.lease = self.witness.activate(self.path)
        self.authority = WitnessedInventory(self.path, witness=self.witness, lease=self.lease,
                                           inventory_clock=lambda: 1000)

    def args(self):
        return {'host_credential': self.host['host_credential'], 'epoch': 1}

    def sale(self):
        return self.authority.reserve_sale(self.seller['credential'], self.asset, self.buyer['garden_id'],
                                           200, 'offer', **self.args())['sale_id']

    def test_inventory_and_currency_commit_under_same_witness_guard(self):
        sale = self.sale()
        result = self.authority.accept_sale(self.buyer['credential'], sale, 'buy', **self.args())
        self.assertEqual(result, self.authority.accept_sale(self.buyer['credential'], sale, 'buy', **self.args()))
        self.assertEqual(800, self.authority.wallet(self.buyer['credential'])['balance'])
        self.assertEqual(1200, self.authority.wallet(self.seller['credential'])['balance'])
        self.assertEqual(self.asset, self.authority.inventory(self.buyer['credential'])[0]['asset_id'])
        self.assertTrue(self.authority.inventory_report(self.report)['reconciled'])
        self.assertTrue(self.authority.report(self.report)['reconciled'])

    def test_copied_old_inventory_cannot_restore_sale_or_spend_again(self):
        sale = self.sale()
        clone = self.root / 'old-authority.sqlite3'
        shutil.copyfile(self.path, clone)
        self.authority.accept_sale(self.buyer['credential'], sale, 'buy', **self.args())
        with self.assertRaises(Rejected):
            WitnessedInventory(clone, witness=self.witness, lease=self.lease)
        with self.assertRaises(Rejected):
            self.witness.activate(clone)
        self.assertEqual(800, self.authority.wallet(self.buyer['credential'])['balance'])

    def test_new_incarnation_revokes_old_instance_even_for_receipt_replay(self):
        sale = self.sale()
        self.authority.accept_sale(self.buyer['credential'], sale, 'buy', **self.args())
        new_lease = self.witness.activate(self.path)
        with self.assertRaises(Rejected):
            self.authority.accept_sale(self.buyer['credential'], sale, 'buy', **self.args())
        fresh = WitnessedInventory(self.path, witness=self.witness, lease=new_lease, inventory_clock=lambda: 1000)
        self.assertEqual(800, fresh.wallet(self.buyer['credential'])['balance'])

    def test_process_death_after_inventory_commit_needs_exact_witness_recovery(self):
        sale = self.sale()
        before = self.root / 'pre-sale.sqlite3'
        shutil.copyfile(self.path, before)
        process = multiprocessing.get_context('spawn').Process(
            target=crash_fenced_sale,
            args=(str(self.path), str(self.witness_path), self.lease, self.buyer['credential'],
                  sale, self.host['host_credential']))
        process.start()
        process.join(15)
        self.assertFalse(process.is_alive())
        self.assertEqual(77, process.exitcode)
        with self.assertRaises(Rejected):
            self.authority.wallet(self.buyer['credential'])
        with self.assertRaises(Rejected):
            self.witness.recover_committed(before)
        new_lease = self.witness.recover_committed(self.path)
        fresh = WitnessedInventory(self.path, witness=self.witness, lease=new_lease, inventory_clock=lambda: 1000)
        result = fresh.accept_sale(self.buyer['credential'], sale, 'recover-buy', **self.args())
        self.assertEqual(self.asset, result['asset_id'])
        self.assertEqual(800, fresh.wallet(self.buyer['credential'])['balance'])
        self.assertEqual(1, fresh.inventory_report(self.report)['sold_count'])
        self.assertTrue(fresh.inventory_report(self.report)['reconciled'])

    def test_missing_witness_fails_closed_without_recreating_inventory_authority(self):
        sale = self.sale()
        saved = self.path.read_bytes()
        self.witness_path.unlink()
        with self.assertRaises(sqlite3.OperationalError):
            self.authority.accept_sale(self.buyer['credential'], sale, 'missing-witness', **self.args())
        self.assertFalse(self.witness_path.exists())
        self.assertEqual(saved, self.path.read_bytes())


if __name__ == '__main__':
    unittest.main()
