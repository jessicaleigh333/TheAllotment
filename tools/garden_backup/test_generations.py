import errno
import io
import json
import multiprocessing
import os
from pathlib import Path
import shutil
import tempfile
import unittest
from zipfile import ZipFile

from . import backup
from .generations import GenerationStore, migrate_legacy_snapshot, snapshot_files

GARDEN = "ab" * 16
PASSWORD = "fictional independent save key"


def snapshot(label="first"):
    output = io.BytesIO()
    with ZipFile(output, "w") as archive:
        archive.writestr("market.json", json.dumps({"version": 1, "runes": 1250, "label": label}))
        archive.writestr("session.json", '{"version":1,"position":[0,0,0]}')
        archive.writestr("avatar/appearance.json", '{"version":1}')
        archive.writestr("ground_cover/garden_01.json", '{"version":1,"cells":[]}')
    return migrate_legacy_snapshot(output.getvalue(), GARDEN, "cd" * 16, "Fixture gardener")


def die_commit(root, value, stage):
    store = GenerationStore(root, GARDEN, PASSWORD,
                            fault=lambda at: os._exit(73) if at == stage else None)
    store.commit(value, expected_revision=1)


def die_restore(root, destination):
    GenerationStore(root, GARDEN, PASSWORD,
                    fault=lambda at: os._exit(74) if at == "restore:file" else None).restore_new(destination)


def attempt_commit(root, value, queue):
    try:
        queue.put(GenerationStore(root, GARDEN, PASSWORD).commit(value, expected_revision=1))
    except ValueError:
        queue.put("stale")


class GenerationTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.store = GenerationStore(self.root / "vault", GARDEN, PASSWORD)
        self.first = snapshot()
        self.second = snapshot("second")

    def commit_first(self):
        self.assertEqual(1, self.store.commit(self.first, expected_revision=0))

    def test_complete_generation_has_authenticated_identity_and_every_member(self):
        self.commit_first()
        self.assertEqual(2, self.store.commit(self.second, expected_revision=1))
        loaded = self.store.load()
        self.assertEqual(self.second, loaded["snapshot"])
        self.assertEqual((2, False), (loaded["revision"], loaded["recovered"]))
        head, _ = self.store._head()
        self.assertEqual(5, len(head["current"]["members"]))
        self.assertEqual(1, head["previous"]["revision"])
        for path in (self.root / "vault").rglob("*"):
            if path.is_file():
                self.assertNotIn(b'"runes": 1250', path.read_bytes())
                self.assertNotIn(b'Fixture gardener', path.read_bytes())

    def test_wrong_key_and_wrong_garden_fail_without_output(self):
        self.commit_first()
        before = {p: p.read_bytes() for p in self.store.root.rglob("*") if p.is_file()}
        for garden, secret in [(GARDEN, "wrong fictional private key"), ("ef" * 16, PASSWORD)]:
            wrong = GenerationStore(self.store.root, garden, secret)
            with self.assertRaises(ValueError):
                wrong.load()
            with self.assertRaises(ValueError):
                wrong.restore_new(self.root / "wrong")
            self.assertFalse((self.root / "wrong").exists())
        self.assertEqual(before, {p: p.read_bytes() for p in self.store.root.rglob("*") if p.is_file()})

    def test_tampered_current_uses_previous_and_recovers_to_new_store(self):
        self.commit_first()
        self.store.commit(self.second, expected_revision=1)
        head, _ = self.store._head()
        damaged = self.store.root / "generations" / (head["current"]["id"] + ".save")
        damaged.write_bytes(b"damaged ciphertext")
        loaded = self.store.load()
        self.assertEqual((self.first, 1, True), (loaded["snapshot"], loaded["revision"], loaded["recovered"]))
        with self.assertRaises(ValueError):
            self.store.commit(self.second, expected_revision=2)
        fresh = self.store.recover_into(self.root / "recovered-store")
        self.assertEqual(self.first, fresh.load()["snapshot"])
        self.assertEqual(2, fresh.commit(self.second, expected_revision=1))
        self.assertEqual(b"damaged ciphertext", damaged.read_bytes())

    def test_manifest_tamper_recovers_previous_manifest_only(self):
        self.commit_first()
        self.store.commit(self.second, expected_revision=1)
        path = self.store.root / "HEAD"
        modified = bytearray(path.read_bytes())
        modified[-1] ^= 1
        path.write_bytes(modified)
        loaded = self.store.load()
        self.assertEqual((self.first, True), (loaded["snapshot"], loaded["recovered"]))
        (self.store.root / "HEAD.previous").write_bytes(b"also corrupt")
        with self.assertRaises(ValueError):
            self.store.load()

    def test_full_disk_and_unplug_faults_preserve_latest_complete_generation(self):
        self.commit_first()
        for stage in ("generation:write", "generation:replace", "generation:published", "previous:write",
                      "previous:replace", "previous:published", "head:write", "head:replace"):
            with self.subTest(stage=stage):
                def fail(at):
                    if at == stage:
                        raise OSError(errno.ENOSPC if at.endswith("write") else errno.ENODEV, "fixture media failure")
                self.store.fault = fail
                with self.assertRaises(OSError):
                    self.store.commit(self.second, expected_revision=1)
                self.assertEqual(self.first, self.store.load()["snapshot"])
                self.assertFalse(list(self.store.root.rglob(".pending-*")))
        self.store.fault = lambda _: None
        self.assertEqual(2, self.store.commit(self.second, expected_revision=1))

    def test_post_activation_error_is_resolved_by_read_then_cas(self):
        self.commit_first()
        def fail(stage):
            if stage == "head:published":
                raise OSError("acknowledgement interrupted after durable activation")
        self.store.fault = fail
        with self.assertRaises(OSError):
            self.store.commit(self.second, expected_revision=1)
        self.assertEqual((2, self.second), (self.store.load()["revision"], self.store.load()["snapshot"]))
        with self.assertRaisesRegex(ValueError, "Stale"):
            self.store.commit(self.second, expected_revision=1)

    def test_actual_process_death_at_publication_boundaries_releases_lock(self):
        self.commit_first()
        context = multiprocessing.get_context("spawn")
        for stage in ("generation:published", "previous:published", "head:replace", "head:published"):
            with self.subTest(stage=stage):
                replica = self.root / ("replica-" + stage.replace(":", "-"))
                shutil.copytree(self.store.root, replica)
                process = context.Process(target=die_commit, args=(str(replica), self.second, stage))
                process.start()
                process.join(30)
                self.assertEqual(73, process.exitcode)
                loaded = GenerationStore(replica, GARDEN, PASSWORD).load()
                self.assertEqual(self.second if stage == "head:published" else self.first, loaded["snapshot"])

    def test_two_process_writers_have_one_cas_winner(self):
        self.commit_first()
        context = multiprocessing.get_context("spawn")
        queue = context.Queue()
        processes = [context.Process(target=attempt_commit, args=(str(self.store.root), snapshot(str(i)), queue)) for i in range(2)]
        for process in processes:
            process.start()
        for process in processes:
            process.join(30)
            self.assertEqual(0, process.exitcode)
        self.assertCountEqual([2, "stale"], [queue.get(timeout=5), queue.get(timeout=5)])
        self.assertEqual(2, self.store.load()["revision"])

    def test_interrupted_initial_commit_is_not_auto_adopted(self):
        self.store.fault = lambda at: (_ for _ in ()).throw(OSError("unplug")) if at == "generation:published" else None
        with self.assertRaises(OSError):
            self.store.commit(self.first, expected_revision=0)
        with self.assertRaises(ValueError):
            self.store.load()
        with self.assertRaisesRegex(ValueError, "explicit recovery"):
            self.store.commit(self.first, expected_revision=0)
        fresh = GenerationStore(self.root / "fresh-store", GARDEN, PASSWORD)
        self.assertEqual(1, fresh.commit(self.first, expected_revision=0))
        self.assertTrue(list(self.store.root.glob("generations/*.save")))

    def test_copy_restore_and_complete_receipt_keep_existing_destination(self):
        self.commit_first()
        replica = self.root / "copied"
        shutil.copytree(self.store.root, replica)
        copy = GenerationStore(replica, GARDEN, PASSWORD)
        destination = self.root / "restore"
        self.assertEqual(1, copy.restore_new(destination)["revision"])
        data = copy.verify_restore(destination)
        files = snapshot_files(self.first, GARDEN)
        for name, content in files.items():
            self.assertEqual(content, (data / name).read_bytes())
        with self.assertRaises(FileExistsError):
            copy.restore_new(destination)
        (data / "market.json").write_bytes(b"tampered after restore")
        with self.assertRaises(ValueError):
            copy.verify_restore(destination)
        self.assertEqual(self.first, self.store.load()["snapshot"])

    def test_restore_rejects_extra_files_and_symlink_directories(self):
        self.commit_first()
        destination = self.root / "restore"
        self.store.restore_new(destination)
        injected = destination / "data/ground_cover/injected.json"
        injected.write_text('{"version":1}')
        with self.assertRaisesRegex(ValueError, "inventory"):
            self.store.verify_restore(destination)
        injected.unlink()
        if os.name == "posix":
            ground = destination / "data/ground_cover"
            ground.rename(destination / "relocated-ground")
            ground.symlink_to(destination / "relocated-ground", target_is_directory=True)
            with self.assertRaisesRegex(ValueError, "Unsafe"):
                self.store.verify_restore(destination)

    def test_actual_restore_process_death_marks_output_incomplete(self):
        self.commit_first()
        destination = self.root / "partial"
        context = multiprocessing.get_context("spawn")
        process = context.Process(target=die_restore, args=(str(self.store.root), str(destination)))
        process.start()
        process.join(30)
        self.assertEqual(74, process.exitcode)
        self.assertTrue((destination / "INCOMPLETE").exists())
        self.assertFalse((destination / "COMPLETE").exists())
        with self.assertRaisesRegex(ValueError, "did not complete"):
            self.store.verify_restore(destination)
        self.store.restore_new(self.root / "new-restore")
        self.assertEqual(self.first, self.store.load()["snapshot"])

    def test_legacy_migration_preserves_schema_and_input(self):
        files = snapshot_files(self.first, GARDEN)
        original = io.BytesIO()
        with ZipFile(original, "w") as archive:
            for name, content in files.items():
                if name != "portable-profile.json":
                    archive.writestr(name, content)
        value = original.getvalue()
        migrated = migrate_legacy_snapshot(value, GARDEN, "de" * 16, "Migrated fixture")
        self.assertEqual(files["market.json"], snapshot_files(migrated, GARDEN)["market.json"])
        self.assertEqual(value, original.getvalue())
        with self.assertRaises(ValueError):
            self.store.commit(value, expected_revision=0)
        self.store.commit(migrated, expected_revision=0)

    def test_zip_traversal_duplicate_missing_members_and_garden_substitution_rejected(self):
        for names in [["../escape"], ["market.json", "market.json"], ["session.json"], ["avatar/../../escape"]]:
            value = io.BytesIO()
            with ZipFile(value, "w") as archive:
                for name in names:
                    archive.writestr(name, "{}")
            with self.assertRaises(ValueError):
                self.store.commit(value.getvalue(), expected_revision=0)
        with self.assertRaises(ValueError):
            GenerationStore(self.root / "other", "ef" * 16, PASSWORD).commit(self.first, expected_revision=0)
        self.assertFalse((self.root / "escape").exists())

    def test_native_godot_snapshot_if_explicit_fixture_supplied(self):
        path = os.environ.get("ALLOTMENT_NATIVE_SNAPSHOT")
        if not path:
            self.skipTest("Run native Godot fixture and supply ALLOTMENT_NATIVE_SNAPSHOT.")
        value = Path(path).read_bytes()
        files = snapshot_files(value, GARDEN)
        self.assertTrue({"market.json", "session.json", "portable-profile.json", "avatar/appearance.json"} <= files.keys())
        self.store.commit(value, expected_revision=0)
        self.store.restore_new(self.root / "native-restore")
        data = self.store.verify_restore(self.root / "native-restore")
        self.assertEqual(files["market.json"], (data / "market.json").read_bytes())


if __name__ == "__main__":
    unittest.main()
