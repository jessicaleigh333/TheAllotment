"""Fictional local independent-witness contract tests, not quorum acceptance."""
import concurrent.futures
import multiprocessing
import os
from pathlib import Path
import shutil
import sqlite3
import tempfile
import unittest

from .coordinator import FencedAuthority, Lease, Witness, fingerprint
from .service import Authority, Rejected


def die_during_command(path, witness_path, lease, actor, target, stage):
    witness = Witness(witness_path, fault=lambda at: os._exit(73) if at == stage else None)
    service = FencedAuthority(path, witness=witness, lease=lease,
                             after_debit=(lambda: os._exit(74)) if stage == 'debit' else None)
    service.transfer(actor, target, 100, 'process-death')


class CoordinatorTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.path = self.root / 'coordinator.sqlite3'
        original = Authority(self.path)
        self.alice, self.bob = original.provision_garden(), original.provision_garden()
        self.owner = original.provision_report_owner()
        self.witness = Witness.bootstrap(self.root / 'separate-witness.sqlite3', self.path)
        self.lease = self.witness.activate(self.path)
        self.service = FencedAuthority(self.path, witness=self.witness, lease=self.lease)

    def transfer(self, service=None, key='transfer', amount=100):
        return (service or self.service).transfer(self.alice['credential'], self.bob['garden_id'], amount, key)

    def hash(self, path=None):
        with sqlite3.connect(path or self.path) as db:
            return fingerprint(db)

    def clone(self, name='clone.sqlite3'):
        target = self.root / name
        shutil.copyfile(self.path, target)
        return target

    def crash(self, stage):
        child = multiprocessing.Process(target=die_during_command, args=(
            self.path, self.witness.path, self.lease, self.alice['credential'], self.bob['garden_id'], stage))
        child.start()
        child.join(10)
        if child.is_alive():
            child.terminate(); child.join()
            self.fail('Crash child hung')
        self.assertEqual(child.exitcode, 74 if stage == 'debit' else 73)

    def test_transfer_retry_reopen_and_ledger_reconcile(self):
        receipt = self.transfer()
        self.assertEqual(receipt, self.transfer())
        reopened = FencedAuthority(self.path, witness=self.witness, lease=self.lease)
        self.assertEqual(reopened.wallet(self.alice['credential'])['balance'], 900)
        report = reopened.report(self.owner)
        self.assertEqual(report['transfer_count'], 1)
        self.assertTrue(report['reconciled'])
        self.assertNotIn(self.lease.token.encode(), self.path.read_bytes())
        self.assertNotIn(self.lease.token.encode(), self.witness.path.read_bytes())

    def test_stale_coordinator_clone_cannot_read_write_activate_or_replay(self):
        clone = self.clone()
        stale = FencedAuthority(clone, witness=self.witness, lease=self.lease)
        self.transfer()
        for command in [lambda: self.transfer(stale), lambda: stale.wallet(self.alice['credential']),
                        lambda: self.witness.activate(clone)]:
            with self.assertRaises(Rejected): command()
        self.assertEqual(Authority(clone).wallet(self.alice['credential'])['balance'], 1000)

    def test_operator_takeover_fences_surviving_old_runtime(self):
        self.transfer()
        lease2 = self.witness.activate(self.path)
        self.assertGreater(lease2.epoch, self.lease.epoch)
        with self.assertRaises(Rejected): self.transfer(key='old-runtime')
        replacement = FencedAuthority(self.path, witness=self.witness, lease=lease2)
        self.transfer(replacement, key='replacement')
        self.assertEqual(replacement.wallet(self.alice['credential'])['balance'], 800)
        for invalid in [Lease(True, lease2.token), Lease(lease2.epoch, 'x'), None]:
            with self.assertRaises(Rejected):
                FencedAuthority(self.path, witness=self.witness, lease=invalid)

    def test_missing_witness_fails_closed_without_recreation(self):
        before = self.hash()
        self.witness.path.unlink()
        with self.assertRaises(sqlite3.OperationalError): self.transfer()
        self.assertFalse(self.witness.path.exists())
        self.assertEqual(before, self.hash())

    def test_stale_restore_and_balanced_history_tamper_rejected(self):
        backup = self.clone('backup.sqlite3')
        self.transfer()
        shutil.copyfile(backup, self.path)
        with self.assertRaises(Rejected): self.transfer(key='from-backup')
        with self.assertRaises(Rejected): self.witness.activate(self.path)

    def test_raw_ledger_corruption_and_untracked_schema_fail_closed(self):
        with sqlite3.connect(self.path) as db:
            db.execute('UPDATE accounts SET balance=balance+1 WHERE garden=?', (self.alice['garden_id'],))
        with self.assertRaises(Rejected): self.transfer()
        with self.assertRaises(Rejected): self.witness.activate(self.path)
        # Even a change outside the financial tables cannot silently join the
        # acknowledged snapshot. Extensions must initialize before activation.
        fresh = self.root / 'fresh.sqlite3'
        Authority(fresh)
        witness = Witness.bootstrap(self.root / 'fresh-witness.sqlite3', fresh)
        lease = witness.activate(fresh)
        with sqlite3.connect(fresh) as db: db.execute('CREATE TABLE illicit(note TEXT)')
        with self.assertRaises(Rejected): FencedAuthority(fresh, witness=witness, lease=lease)

    def test_rejected_and_failed_commands_do_not_reserve_or_commit(self):
        before = self.hash()
        with self.assertRaises(Rejected): self.transfer(amount=2000)
        self.assertEqual(before, self.hash())
        def failure(): raise RuntimeError('injected after debit')
        failed = FencedAuthority(self.path, witness=self.witness, lease=self.lease, after_debit=failure)
        with self.assertRaises(RuntimeError): self.transfer(failed)
        self.assertEqual(before, self.hash())
        self.transfer()
        self.assertTrue(self.service.report(self.owner)['reconciled'])

    def test_process_death_before_reservation_rolls_back_and_unlocks(self):
        before = self.hash()
        self.crash('debit')
        self.assertEqual(before, self.hash())
        self.transfer(key='after-death')
        self.assertTrue(self.service.report(self.owner)['reconciled'])

    def test_process_death_after_reservation_denies_unsafe_old_state_recovery(self):
        before = self.hash()
        self.crash('reserved')
        self.assertEqual(before, self.hash())
        for action in [lambda: self.transfer(), lambda: self.witness.activate(self.path),
                       lambda: self.witness.recover_committed(self.path)]:
            with self.assertRaises(Rejected): action()
        self.assertEqual(before, self.hash())
        # Deliberate availability loss: no clear-pending or automatic failover.

    def test_process_death_after_commit_recovers_only_exact_post_state(self):
        backup = self.clone('backup.sqlite3')
        self.crash('coordinator_committed')
        with self.assertRaises(Rejected): self.transfer()
        with self.assertRaises(Rejected): self.witness.recover_committed(backup)
        recovered_lease = self.witness.recover_committed(self.path)
        recovered = FencedAuthority(self.path, witness=self.witness, lease=recovered_lease)
        receipt = self.transfer(recovered, key='process-death')
        self.assertEqual(receipt['kind'], 'transfer')
        self.assertEqual(recovered.wallet(self.alice['credential'])['balance'], 900)
        self.assertEqual(recovered.report(self.owner)['transfer_count'], 1)
        with self.assertRaises(Rejected): self.transfer()

    def test_acknowledged_process_death_returns_original_receipt(self):
        self.crash('acknowledged')
        receipt = self.transfer(key='process-death')
        self.assertEqual(receipt['kind'], 'transfer')
        self.assertEqual(self.service.report(self.owner)['transfer_count'], 1)

    def test_parallel_commands_same_database_serialize_without_overspend(self):
        def attempt(key):
            try: return self.transfer(key=key, amount=700)
            except Rejected: return None
        with concurrent.futures.ThreadPoolExecutor(2) as pool:
            results = list(pool.map(attempt, ['parallel-a', 'parallel-b']))
        self.assertEqual(sum(value is not None for value in results), 1)
        self.assertEqual(self.service.wallet(self.alice['credential'])['balance'], 300)
        self.assertTrue(self.service.report(self.owner)['reconciled'])

    def test_parallel_clones_one_changed_head_wins_even_same_runtime_token(self):
        clone = self.clone()
        other = FencedAuthority(clone, witness=self.witness, lease=self.lease)
        def attempt(service):
            try: return self.transfer(service, amount=100)
            except Rejected: return None
        with concurrent.futures.ThreadPoolExecutor(2) as pool:
            results = list(pool.map(attempt, [self.service, other]))
        self.assertEqual(sum(value is not None for value in results), 1)
        self.assertNotEqual(self.hash(), self.hash(clone))

    def test_read_connection_cannot_write_and_bootstrap_never_replaces(self):
        before = self.hash()
        with self.assertRaises(sqlite3.OperationalError):
            with self.service.connection() as db:
                db.execute('DELETE FROM credentials')
        self.assertEqual(before, self.hash())
        with self.assertRaises(FileExistsError): Witness.bootstrap(self.witness.path, self.path)

    def test_cloned_witness_is_known_unsolved_root_restore_limit(self):
        clone = self.clone()
        copied_witness_path = self.root / 'copied-witness.sqlite3'
        shutil.copyfile(self.witness.path, copied_witness_path)
        fork = FencedAuthority(clone, witness=Witness(copied_witness_path), lease=self.lease)
        self.transfer(key='first', amount=100)
        self.transfer(fork, key='second', amount=200)
        self.assertNotEqual(self.hash(), self.hash(clone))
        # Expected limitation, not proof of consensus: independently restored
        # witness+coordinator copies can diverge. Production remains blocked.


if __name__ == '__main__': unittest.main()
