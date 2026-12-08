import errno
import json
import multiprocessing
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

from .working import WorkingStore, pack

GARDEN = 'ab' * 16
PASSWORD = 'fictional working password'
RECOVERY = 'independent fictional recovery key'
NEW_PASSWORD = 'replacement fictional password'
NEW_RECOVERY = 'replacement fictional recovery key'
INDEX = 'profiles/index.json'
MARKET = 'profiles/' + 'cd' * 16 + '/market.json'


def crash(root, stage):
    store = WorkingStore(root, GARDEN, PASSWORD, fault=lambda at: os._exit(76) if at == stage else None)
    store.write_many({MARKET: '{"version":1,"runes":1299}'})


def contend(root, barrier, queue):
    store = WorkingStore(root, GARDEN, PASSWORD)
    barrier.wait()
    try:
        store.write_many({MARKET: '{"version":1,"runes":1300}'})
        queue.put('committed')
    except ValueError:
        queue.put('stale')


class WorkingTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name) / 'working'
        self.store = WorkingStore(self.root, GARDEN, PASSWORD, recovery=RECOVERY, create=True)
        self.store.write_many({INDEX: '{"version":1,"active":"fixture","profiles":[]}', MARKET: '{"version":1,"runes":1250}'})

    def test_active_write_reopen_has_no_plaintext_json_or_secret_on_disk(self):
        again = WorkingStore(self.root, GARDEN, PASSWORD)
        self.assertEqual(json.loads(again.read(MARKET))['runes'], 1250)
        self.assertFalse(list(self.root.rglob('*.json')))
        for file in self.root.rglob('*'):
            if file.is_file():
                data = file.read_bytes()
                for secret in (b'"runes"', PASSWORD.encode(), RECOVERY.encode()):
                    self.assertNotIn(secret, data)

    def test_wrong_key_wrong_garden_and_failed_create_preserve_source(self):
        before = (self.root / 'WORKING').read_bytes()
        for garden, password in [(GARDEN, 'wrong fictional password'), ('ef' * 16, PASSWORD)]:
            with self.assertRaises(ValueError): WorkingStore(self.root, garden, password)
        with self.assertRaises(ValueError): WorkingStore(self.root, GARDEN, PASSWORD, recovery=RECOVERY, create=True)
        self.assertEqual(before, (self.root / 'WORKING').read_bytes())

    def test_batch_is_atomic_and_unsafe_paths_or_json_are_rejected(self):
        before = (self.root / 'WORKING').read_bytes()
        for update in ({'../outside.json': '{}'}, {MARKET: 'not json'}, {MARKET: '{}', 'settings.cfg': '{}'}):
            with self.assertRaises(ValueError): self.store.write_many(update)
            self.assertEqual(before, (self.root / 'WORKING').read_bytes())
        self.store.write_many({INDEX: '{"version":2}', MARKET: '{"version":2}'})
        again = WorkingStore(self.root, GARDEN, PASSWORD)
        self.assertEqual(json.loads(again.read(INDEX))['version'], json.loads(again.read(MARKET))['version'])

    def test_full_disk_and_prepublication_faults_keep_previous_container(self):
        before = (self.root / 'WORKING').read_bytes()
        for stage in ('working:write', 'working:replace'):
            def fail(at):
                if at == stage: raise OSError(errno.ENOSPC, 'fictional disk full')
            self.store.io.fault = fail
            with self.assertRaises(OSError): self.store.write_many({MARKET: '{"version":2}'})
            self.assertEqual(before, (self.root / 'WORKING').read_bytes())
        self.assertEqual(json.loads(WorkingStore(self.root, GARDEN, PASSWORD).read(MARKET))['runes'], 1250)

    def test_actual_process_death_and_lock_release(self):
        for stage in ('working:write', 'working:replace', 'working:published'):
            process = multiprocessing.Process(target=crash, args=(self.root, stage))
            process.start(); process.join(15)
            self.assertFalse(process.is_alive())
            self.assertEqual(process.exitcode, 76)
            again = WorkingStore(self.root, GARDEN, PASSWORD)
            self.assertIn(json.loads(again.read(MARKET))['runes'], (1250, 1299))

    def test_concurrent_writers_have_one_cas_winner(self):
        barrier, queue = multiprocessing.Barrier(2), multiprocessing.Queue()
        processes = [multiprocessing.Process(target=contend, args=(self.root, barrier, queue)) for _ in range(2)]
        for p in processes: p.start()
        for p in processes: p.join(20); self.assertFalse(p.is_alive()); self.assertEqual(p.exitcode, 0)
        self.assertCountEqual([queue.get(timeout=1), queue.get(timeout=1)], ['committed', 'stale'])

    def test_current_tamper_requires_explicit_previous_recovery(self):
        self.store.write_many({MARKET: '{"version":1,"runes":1260}'})
        path = self.root / 'WORKING'
        container = json.loads(path.read_bytes()); container['current'] = 'damaged'
        path.write_text(json.dumps(container))
        fallback = WorkingStore(self.root, GARDEN, PASSWORD)
        self.assertTrue(fallback.recovered)
        self.assertEqual(json.loads(fallback.read(MARKET))['runes'], 1250)
        with self.assertRaises(ValueError): fallback.write_many({MARKET: '{}'})
        fallback.restore_previous()
        self.assertFalse(fallback.recovered)
        fallback.write_many({MARKET: '{"version":1,"runes":1251}'})

    def test_recovery_rotates_password_master_and_recovery_but_not_garden(self):
        before = (self.root / 'WORKING').read_bytes()
        with self.assertRaises(ValueError): WorkingStore.recover_password(self.root, GARDEN, 'wrong fictional recovery', NEW_PASSWORD, NEW_RECOVERY)
        self.assertEqual(before, (self.root / 'WORKING').read_bytes())
        result = WorkingStore.recover_password(self.root, GARDEN, RECOVERY, NEW_PASSWORD, NEW_RECOVERY)
        self.assertEqual(result.garden, GARDEN)
        self.assertEqual(result.read(MARKET), self.store.read(MARKET))
        with self.assertRaises(ValueError): WorkingStore(self.root, GARDEN, PASSWORD)
        with self.assertRaises(ValueError): WorkingStore.recover_password(self.root, GARDEN, RECOVERY, PASSWORD, NEW_RECOVERY)

    def test_recovery_can_unlock_previous_good_content_without_old_password(self):
        self.store.write_many({MARKET: '{"version":1,"runes":1260}'})
        path = self.root / 'WORKING'
        container = json.loads(path.read_bytes()); container['current'] = 'damaged'
        path.write_text(json.dumps(container))
        result = WorkingStore.recover_password(self.root,GARDEN,RECOVERY,NEW_PASSWORD,NEW_RECOVERY)
        self.assertEqual(json.loads(result.read(MARKET))['runes'],1250)
        self.assertFalse(result.recovered)

    def test_independent_recovery_secret_required(self):
        with self.assertRaises(ValueError): WorkingStore(self.root.parent/'bad',GARDEN,PASSWORD,recovery=PASSWORD,create=True)
        with self.assertRaises(ValueError): WorkingStore.recover_password(self.root,GARDEN,RECOVERY,NEW_PASSWORD,NEW_PASSWORD)

    def test_restoring_previous_reused_revision_does_not_admit_old_live_writer(self):
        self.store.write_many({MARKET:'{"version":1,"runes":1260}'})
        stale = WorkingStore(self.root,GARDEN,PASSWORD)
        path = self.root/'WORKING'
        container = json.loads(path.read_bytes())
        container['current'] = 'damaged'
        path.write_text(json.dumps(container))
        restorer = WorkingStore(self.root,GARDEN,PASSWORD)
        restorer.restore_previous()
        self.assertEqual(restorer.revision,stale.revision)
        before = path.read_bytes()
        with self.assertRaises(ValueError): stale.write_many({MARKET:'{"runes":"stale"}'})
        self.assertEqual(before,path.read_bytes())
        self.assertEqual(json.loads(WorkingStore(self.root,GARDEN,PASSWORD).read(MARKET))['runes'],1250)

    def test_stale_restorer_cannot_roll_back_a_concurrent_write(self):
        stale = WorkingStore(self.root,GARDEN,PASSWORD)
        self.store.write_many({MARKET:'{"version":1,"runes":1260}'})
        before = (self.root/'WORKING').read_bytes()
        with self.assertRaises(ValueError): stale.restore_previous()
        self.assertEqual(before,(self.root/'WORKING').read_bytes())

    def test_exhausted_revision_recovery_and_restore_never_overwrite_source(self):
        maximum = {'revision':2**53-1,'files':self.store.state['files']}
        c = dict(self.store.container)
        c['current'] = pack(maximum,GARDEN,self.store.master)
        c['previous'] = pack(maximum,GARDEN,self.store.master)
        path = self.root / 'WORKING'
        path.write_text(json.dumps(c))
        before = path.read_bytes()
        store = WorkingStore(self.root,GARDEN,PASSWORD)
        with self.assertRaises(ValueError): store.restore_previous()
        self.assertEqual(path.read_bytes(),before)
        c['current'] = 'damaged'
        path.write_text(json.dumps(c)); before = path.read_bytes()
        with self.assertRaises(ValueError): WorkingStore.recover_password(self.root,GARDEN,RECOVERY,NEW_PASSWORD,NEW_RECOVERY)
        self.assertEqual(path.read_bytes(),before)

    def test_encrypted_export_import_and_destination_no_overwrite(self):
        out = Path(self.temp.name) / 'free-local-backup'
        self.store.export_new(out)
        with self.assertRaises(FileExistsError): self.store.export_new(out)
        copied = WorkingStore.import_new(out, Path(self.temp.name) / 'restored', GARDEN, PASSWORD)
        self.assertEqual(copied.state, self.store.state)
        with self.assertRaises(FileExistsError): WorkingStore.import_new(out, copied.root, GARDEN, PASSWORD)
        with self.assertRaises(ValueError): WorkingStore.import_new(out, Path(self.temp.name) / 'wrong', GARDEN, 'wrong fictional password')
        self.assertFalse((Path(self.temp.name) / 'wrong').exists())

    def test_bridge_inherited_pipes_no_arguments_or_error_secret_leak(self):
        helper = Path(__file__).with_name('working_bridge.py')
        process = subprocess.Popen([sys.executable, str(helper)], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        request = {'action':'open','root':str(self.root),'garden':GARDEN,'password':PASSWORD,'create':False}
        process.stdin.write(json.dumps(request)+'\n'); process.stdin.flush()
        reply = json.loads(process.stdout.readline())
        self.assertTrue(reply['ok'])
        process.stdin.write(json.dumps({'action':'write','revision':reply['revision'],'updates':{MARKET:'{}'}})+'\n');process.stdin.flush()
        self.assertTrue(json.loads(process.stdout.readline())['ok'])
        process.stdin.write('{"action":"close"}\n');process.stdin.flush()
        out, err = process.communicate(timeout=10)
        self.assertEqual(process.returncode, 0)
        for value in (out, err, ' '.join(process.args)):
            self.assertNotIn(PASSWORD, value)
            self.assertNotIn(RECOVERY, value)


if __name__ == '__main__': unittest.main()
