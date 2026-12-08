"""Actual cross-module transaction composition; fictional local fixtures only."""
from pathlib import Path
import shutil
import tempfile
import unittest

from .coordinator import FencedAuthority, Witness
from .inventory import FixtureInventoryAuthority, InventoryMixin
from .service import Authority, Rejected
from .steward import Steward
from .test_webauthn_keys import VirtualKey
from .webauthn_keys import GardenKeys


class GuardedInventory(InventoryMixin, FencedAuthority):
    pass


class RoundThreeCompositionTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.path = self.root / 'fictional.sqlite3'
        fixture = FixtureInventoryAuthority(self.path)
        self.alice = fixture.provision_garden()
        self.bob = fixture.provision_garden()
        self.owner = fixture.provision_report_owner()
        self.asset = fixture.issue_fixture_asset(self.alice['garden_id'], 'basil@seed', 'trusted-source')
        self.witness = Witness.bootstrap(self.root / 'separate-witness.sqlite3', self.path)
        self.lease = self.witness.activate(self.path)
        self.authority = GuardedInventory(self.path, witness=self.witness, lease=self.lease)

    def key_login(self):
        keys = GardenKeys(self.authority)
        key = VirtualKey()
        request = keys.begin_registration(self.alice['credential'])
        keys.finish_registration(request['challenge_id'], key.registration(request['options']))
        request = keys.begin_authentication(self.alice['principal_id'])
        return keys.finish_authentication(request['challenge_id'], key.assertion(request['options']))

    def test_webauthn_schema_and_assertion_preserve_witness_and_garden(self):
        previous = self.alice['credential']
        result = self.key_login()
        self.assertEqual(self.alice['garden_id'], result['garden_id'])
        self.assertEqual(1000, self.authority.wallet(result['credential'])['balance'])
        self.assertEqual(self.asset, self.authority.inventory(result['credential'])[0]['asset_id'])
        with self.assertRaises(Rejected):
            self.authority.wallet(previous)
        self.assertTrue(self.authority.report(self.owner)['reconciled'])

    def test_scoped_steward_grants_revoke_and_reject_stale_copy(self):
        steward = Steward(self.authority)
        grant = steward.issue(self.owner, {'neighborhood.read'})
        self.assertEqual(2, steward.report(grant)['occupied_slots'])
        self.assertNotIn('rune_circulation', steward.report(grant))
        clone = self.root / 'stale-coordinator.sqlite3'
        shutil.copyfile(self.path, clone)
        stale = Steward(GuardedInventory(clone, witness=self.witness, lease=self.lease))
        steward.revoke(self.owner, grant)
        with self.assertRaises(Rejected):
            steward.report(grant)
        with self.assertRaises(Rejected):
            stale.report(grant)
        self.assertTrue(self.authority.report(self.owner)['reconciled'])

    def test_webauthn_rotation_invalidates_prior_inventory_sale_consent(self):
        # Fixture-unrouted inventory is a trusted lab entry point, not a claim
        # that hardware assertions establish production issuance provenance.
        offer = self.authority.reserve_sale(self.alice['credential'], self.asset,
            self.bob['garden_id'], 100, 'offer')['sale_id']
        replacement = self.key_login()['credential']
        with self.assertRaises(Rejected):
            self.authority.accept_sale(self.bob['credential'], offer, 'buy')
        self.assertEqual(1000, self.authority.wallet(replacement)['balance'])
        self.assertEqual(1000, self.authority.wallet(self.bob['credential'])['balance'])
        self.assertEqual(self.asset, self.authority.inventory(replacement)[0]['asset_id'])
        self.assertTrue(self.authority.inventory_report(self.owner)['reconciled'])
