import json
import tempfile
import unittest
from pathlib import Path

from windows_acceptance_evidence import IDENTITY, compare, prepare, snapshot


class EvidenceSafetyTests(unittest.TestCase):
    def test_existing_root_and_empty_saves_are_not_accepted(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary) / "disposable"
            prepare(root, "a" * 40)
            with self.assertRaises(FileExistsError):
                prepare(root, "a" * 40)
            with self.assertRaises(ValueError):
                snapshot(root, "before")
            data = json.loads((root / "acceptance.json").read_text())
            self.assertEqual(data["native_execution"], "NOT_RUN")
            self.assertTrue(all(case["status"] == "NOT_RUN" for case in data["cases"].values()))

    def test_snapshots_detect_save_changes_without_marking_native_acceptance(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary) / "disposable"
            prepare(root, "a" * 40)
            saves = root / "appdata" / "Godot" / "app_userdata" / IDENTITY
            saves.mkdir(parents=True)
            (saves / "session.json").write_text("fixture A")
            snapshot(root, "before-update")
            snapshot(root, "after-update")
            self.assertTrue(compare(root, "before-update", "after-update"))
            (saves / "session.json").write_text("fixture B")
            snapshot(root, "changed")
            self.assertFalse(compare(root, "before-update", "changed"))
            with self.assertRaises(FileExistsError):
                snapshot(root, "before-update")
            self.assertEqual(json.loads((root / "acceptance.json").read_text())["native_execution"], "NOT_RUN")

    def test_links_cannot_redirect_collector_to_existing_saves(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary) / "disposable"
            prepare(root, "a" * 40)
            external = Path(temporary) / "existing"
            external.mkdir()
            sentinel = external / "do-not-read.json"
            sentinel.write_text("existing save")
            (root / "appdata").rmdir()
            try:
                (root / "appdata").symlink_to(external, target_is_directory=True)
            except OSError:
                self.skipTest("Symlink creation unavailable")
            with self.assertRaises(ValueError):
                snapshot(root, "before-update")
            self.assertEqual(sentinel.read_text(), "existing save")
            self.assertEqual(list((root / "snapshots").iterdir()), [])


if __name__ == "__main__":
    unittest.main()
