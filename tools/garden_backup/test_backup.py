import io
from concurrent.futures import ThreadPoolExecutor
import json
import os
from pathlib import Path
import struct
import tempfile
import unittest
from unittest.mock import patch
from zipfile import ZipFile

from . import backup


class BackupTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.root = Path(self.directory.name)
        self.source = self.root / "snapshot.zip"
        self.encrypted = self.root / "snapshot.garden-backup"
        self.restored = self.root / "restored.zip"
        self.garden = "a1" * 16
        self.password = "fictional fixture passphrase"
        data = io.BytesIO()
        with ZipFile(data, "w") as snapshot:
            snapshot.writestr("market.json", '{"version":1,"runes":1250,"placed":[]}')
            snapshot.writestr("session.json", '{"version":1,"fixture":true}')
        self.original = data.getvalue()
        self.source.write_bytes(self.original)

    def encrypt(self):
        backup.encrypt_snapshot(self.source, self.encrypted, self.garden, self.password)

    def decrypt(self, password=None, garden=None):
        backup.decrypt_snapshot(self.encrypted, self.restored, garden or self.garden, password or self.password)

    def change_header(self, mutate):
        value = self.encrypted.read_bytes()
        offset = len(backup.MAGIC) + 4
        length = struct.unpack(">I", value[len(backup.MAGIC):offset])[0]
        header = json.loads(value[offset:offset + length])
        mutate(header)
        encoded = backup._canonical(header)
        self.encrypted.write_bytes(backup.MAGIC + struct.pack(">I", len(encoded)) + encoded + value[offset + length:])

    def test_byte_exact_roundtrip_preserves_input(self):
        self.encrypt()
        encrypted = self.encrypted.read_bytes()
        self.assertNotIn(b'"runes":1250', encrypted)
        self.decrypt()
        self.assertEqual(self.original, self.restored.read_bytes())
        self.assertEqual(self.original, self.source.read_bytes())
        self.assertEqual(encrypted, self.encrypted.read_bytes())
        if os.name == "posix":
            self.assertEqual(0o600, self.restored.stat().st_mode & 0o777)

    def test_fresh_encryption_uses_independent_randomness(self):
        self.encrypt()
        other = self.root / "second.garden-backup"
        backup.encrypt_snapshot(self.source, other, self.garden, self.password)
        self.assertNotEqual(self.encrypted.read_bytes(), other.read_bytes())

    def test_wrong_passphrase_never_creates_plaintext(self):
        self.encrypt()
        with self.assertRaisesRegex(ValueError, "Unable to unlock"):
            self.decrypt(password="wrong fictional passphrase")
        self.assertFalse(self.restored.exists())
        self.assertEqual(self.original, self.source.read_bytes())

    def test_wrapped_key_and_payload_tamper_fail(self):
        self.encrypt()
        original = self.encrypted.read_bytes()
        offset = len(backup.MAGIC) + 4
        length = struct.unpack(">I", original[len(backup.MAGIC):offset])[0]
        for index in (offset + length, len(original) - 1):
            modified = bytearray(original)
            modified[index] ^= 1
            self.encrypted.write_bytes(modified)
            with self.assertRaisesRegex(ValueError, "Unable to unlock"):
                self.decrypt()
            self.assertFalse(self.restored.exists())

    def test_garden_metadata_is_authenticated(self):
        self.encrypt()
        other = "b2" * 16
        with self.assertRaisesRegex(ValueError, "different Garden"):
            self.decrypt(garden=other)
        self.change_header(lambda header: header.update(garden_id=other))
        with self.assertRaisesRegex(ValueError, "Unable to unlock"):
            self.decrypt(garden=other)
        self.assertFalse(self.restored.exists())

    def test_truncation_and_trailing_data_rejected_before_kdf(self):
        self.encrypt()
        original = self.encrypted.read_bytes()
        for modified in (original[:3], original[:-1], original + b"extra"):
            self.encrypted.write_bytes(modified)
            with patch.object(backup, "_kek", side_effect=AssertionError("must not derive")):
                with self.assertRaises(ValueError):
                    self.decrypt()
            self.assertFalse(self.restored.exists())

    def test_version_and_untrusted_kdf_rejected_before_derivation(self):
        self.encrypt()
        original = self.encrypted.read_bytes()
        for mutation in (lambda h: h.update(version=2),
                         lambda h: h.update(kdf={"name": "scrypt", "n": 2**40, "r": 8, "p": 1}),
                         lambda h: h.update(size=backup.MAX_SNAPSHOT + 1)):
            self.encrypted.write_bytes(original)
            self.change_header(mutation)
            with patch.object(backup, "_kek", side_effect=AssertionError("must not derive")):
                with self.assertRaises(ValueError):
                    self.decrypt()
            self.assertFalse(self.restored.exists())

    def test_oversized_files_are_bounded_before_read_or_kdf(self):
        with self.source.open("wb") as source:
            source.truncate(backup.MAX_SNAPSHOT + 1)
        with patch.object(backup, "_kek", side_effect=AssertionError("must not derive")):
            with self.assertRaisesRegex(ValueError, "size limit"):
                self.encrypt()
        self.assertFalse(self.encrypted.exists())
        with self.encrypted.open("wb") as source:
            source.truncate(backup.MAX_ENVELOPE + 1)
        with self.assertRaisesRegex(ValueError, "size limit"):
            self.decrypt()
        self.assertFalse(self.restored.exists())

    def test_existing_destination_or_input_is_never_overwritten(self):
        self.encrypt()
        encrypted = self.encrypted.read_bytes()
        with self.assertRaises(FileExistsError):
            self.encrypt()
        with self.assertRaises(FileExistsError):
            backup.decrypt_snapshot(self.encrypted, self.source, self.garden, self.password)
        with self.assertRaises(FileExistsError):
            backup.encrypt_snapshot(self.source, self.source, self.garden, self.password)
        self.assertEqual(self.original, self.source.read_bytes())
        self.assertEqual(encrypted, self.encrypted.read_bytes())
        self.assertFalse(list(self.root.glob(".allotment-export-*")))

    def test_failed_publication_cleans_temporary_and_keeps_source(self):
        with patch.object(backup.os, "link", side_effect=OSError("fixture interrupted publish")):
            with self.assertRaisesRegex(OSError, "interrupted publish"):
                self.encrypt()
        self.assertFalse(self.encrypted.exists())
        self.assertFalse(list(self.root.glob(".allotment-export-*")))
        self.assertEqual(self.original, self.source.read_bytes())

    def test_concurrent_export_has_one_winner_without_overwrite(self):
        def attempt(_):
            try:
                self.encrypt()
                return "created"
            except FileExistsError:
                return "exists"
        with ThreadPoolExecutor(max_workers=2) as workers:
            self.assertCountEqual(["created", "exists"], list(workers.map(attempt, range(2))))
        self.decrypt()
        self.assertEqual(self.original, self.restored.read_bytes())
        self.assertFalse(list(self.root.glob(".allotment-export-*")))

    def test_paths_are_not_extracted_even_if_zip_is_hostile(self):
        # Opaque restore must not interpret even authenticated traversal members.
        data = io.BytesIO()
        with ZipFile(data, "w") as snapshot:
            snapshot.writestr("../escape.json", "fictional")
        self.source.write_bytes(data.getvalue())
        self.encrypt()
        self.decrypt()
        self.assertEqual(data.getvalue(), self.restored.read_bytes())
        self.assertFalse((self.root.parent / "escape.json").exists())


if __name__ == "__main__":
    unittest.main()
