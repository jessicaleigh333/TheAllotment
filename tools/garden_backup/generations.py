"""Opt-in coherent encrypted generations for native local-vault snapshots.

Explicit paths only. No implicit user:// discovery, live save writes, network or
shared-ledger imports. The caller must checkpoint on the Godot thread first.
"""

from contextlib import contextmanager
import hashlib
import io
import json
import os
from pathlib import Path
import re
import shutil
import stat
import tempfile
import uuid
from zipfile import ZipFile, ZIP_STORED, BadZipFile

from . import backup

MAX_MEMBERS = 128
MAX_MANIFEST = 128 * 1024
PROFILE = "portable-profile.json"
PATH = re.compile(r"(?:market\.json|session\.json|avatar/appearance\.json|ground_cover/[A-Za-z0-9_-]{1,128}\.json|portable-profile\.json)")
TOKEN = re.compile(r"[0-9a-f]{32}")


def _json(value):
    return json.dumps(value, sort_keys=True, separators=(",", ":"), ensure_ascii=True).encode("ascii")


def _hash(value):
    return hashlib.sha256(value).hexdigest()


def snapshot_files(value, garden_id, *, legacy=False):
    """Bounded allowlist; never trust ZIP paths, compressed sizes or symlinks."""
    backup._garden_id(garden_id)
    if len(value) > backup.MAX_SNAPSHOT:
        raise ValueError("Snapshot too large.")
    files = {}
    try:
        with ZipFile(io.BytesIO(value)) as archive:
            entries = archive.infolist()
            if not 1 <= len(entries) <= MAX_MEMBERS or sum(i.file_size for i in entries) > backup.MAX_SNAPSHOT:
                raise ValueError("Snapshot member/size limit exceeded.")
            for info in entries:
                if not PATH.fullmatch(info.filename) or info.filename in files or info.is_dir():
                    raise ValueError("Unsafe or duplicate snapshot member.")
                kind = stat.S_IFMT(info.external_attr >> 16)
                if kind not in (0, stat.S_IFREG) or info.flag_bits & 1:
                    raise ValueError("Unsupported snapshot member.")
                content = archive.read(info)
                if len(content) != info.file_size or not content:
                    raise ValueError("Empty or incomplete snapshot member.")
                files[info.filename] = content
    except (BadZipFile, RuntimeError) as error:
        raise ValueError("Invalid vault ZIP snapshot.") from error
    if not {"market.json", "session.json"} <= files.keys():
        raise ValueError("Snapshot needs market and session state.")
    if PROFILE not in files:
        if not legacy:
            raise ValueError("Snapshot needs explicit portable profile identity.")
    else:
        profile = json.loads(files[PROFILE])
        if (not isinstance(profile, dict) or set(profile) != {"version", "garden_id", "local_profile_id", "display_name"}
                or type(profile["version"]) is not int or profile["version"] != 1
                or profile["garden_id"] != garden_id
                or not isinstance(profile["local_profile_id"], str)
                or not TOKEN.fullmatch(profile["local_profile_id"])
                or not isinstance(profile["display_name"], str) or not 1 <= len(profile["display_name"].strip()) <= 24):
            raise ValueError("Portable profile identity mismatch.")
    return files


def migrate_legacy_snapshot(value, garden_id, local_profile_id, display_name):
    """Add explicit identity to an existing vault ZIP copy; never touch its source."""
    files = snapshot_files(value, garden_id, legacy=True)
    if PROFILE in files:
        raise ValueError("Snapshot already has portable identity.")
    files[PROFILE] = _json({"version": 1, "garden_id": garden_id,
                          "local_profile_id": local_profile_id, "display_name": display_name})
    output = io.BytesIO()
    with ZipFile(output, "w", compression=ZIP_STORED) as archive:
        for name, content in sorted(files.items()):
            archive.writestr(name, content)
    result = output.getvalue()
    snapshot_files(result, garden_id)
    return result


class GenerationStore:
    """Serialized CAS writes, authenticated manifest and immutable ciphertext.

    `fault` is a deterministic testing seam called at publication boundaries.
    Native safe-eject/power-loss guarantees must be tested on the target media.
    """

    def __init__(self, root, garden_id, passphrase, *, fault=None):
        self.root = Path(root)
        self.garden_id = backup._garden_id(garden_id)
        backup._passphrase(passphrase)
        self.password = passphrase
        self.fault = fault or (lambda stage: None)

    def _prepare(self):
        self.root.mkdir(mode=0o700, parents=True, exist_ok=True)
        if self.root.is_symlink() or not self.root.is_dir():
            raise ValueError("Generation root must be a private directory.")
        for name in ("generations",):
            path = self.root / name
            path.mkdir(mode=0o700, exist_ok=True)
            if path.is_symlink() or not path.is_dir():
                raise ValueError("Unsafe generation directory.")

    @contextmanager
    def _lock(self):
        self._prepare()
        descriptor = os.open(self.root / ".lock", os.O_CREAT | os.O_RDWR | getattr(os, "O_NOFOLLOW", 0), 0o600)
        with os.fdopen(descriptor, "r+b", buffering=0) as lock:
            if not stat.S_ISREG(os.fstat(lock.fileno()).st_mode):
                raise ValueError("Invalid lock file.")
            if os.name == "nt":
                import msvcrt
                # Byte-range lock released by the OS even after process death.
                if os.fstat(lock.fileno()).st_size == 0:
                    lock.write(b"\0")
                lock.seek(0)
                msvcrt.locking(lock.fileno(), msvcrt.LK_LOCK, 1)
                try:
                    yield
                finally:
                    lock.seek(0)
                    msvcrt.locking(lock.fileno(), msvcrt.LK_UNLCK, 1)
            else:
                import fcntl
                fcntl.flock(lock, fcntl.LOCK_EX)
                try:
                    yield
                finally:
                    fcntl.flock(lock, fcntl.LOCK_UN)

    def _sync_dir(self, path):
        # Python has no portable Windows directory flush. This is a native gate.
        if os.name != "nt":
            descriptor = os.open(path, os.O_RDONLY | getattr(os, "O_DIRECTORY", 0))
            try:
                os.fsync(descriptor)
            finally:
                os.close(descriptor)

    def _atomic(self, path, value, stage):
        fd, temporary = tempfile.mkstemp(prefix=".pending-", dir=path.parent)
        try:
            with os.fdopen(fd, "wb") as output:
                self.fault(stage + ":write")
                output.write(value)
                output.flush()
                os.fsync(output.fileno())
            self.fault(stage + ":replace")
            os.replace(temporary, path)
            self._sync_dir(path.parent)
            self.fault(stage + ":published")
        finally:
            if os.path.exists(temporary):
                os.unlink(temporary)

    def _read(self, path, limit):
        if path.is_symlink():
            raise ValueError("Symlink state is not accepted.")
        return backup._read_bounded(path, limit)

    def _head(self, name="HEAD"):
        raw = self._read(self.root / name, MAX_MANIFEST)
        value = json.loads(backup.open_bytes(raw, self.garden_id, self.password))
        if (not isinstance(value, dict) or set(value) != {"version", "garden_id", "revision", "current", "previous"}
                or type(value["version"]) is not int or value["version"] != 1
                or value["garden_id"] != self.garden_id
                or type(value["revision"]) is not int or not 1 <= value["revision"] <= 2**53 - 1):
            raise ValueError("Invalid generation manifest.")
        for ref in [value["current"]] + ([value["previous"]] if value["previous"] is not None else []):
            if (not isinstance(ref, dict) or set(ref) != {"id", "sha256", "revision", "members"}
                    or not isinstance(ref["id"], str) or not TOKEN.fullmatch(ref["id"])
                    or not isinstance(ref["sha256"], str) or not re.fullmatch(r"[0-9a-f]{64}", ref["sha256"])
                    or type(ref["revision"]) is not int or not 1 <= ref["revision"] <= value["revision"]
                    or not isinstance(ref["members"], dict) or not 1 <= len(ref["members"]) <= MAX_MEMBERS):
                raise ValueError("Invalid generation reference.")
        if value["current"]["revision"] != value["revision"]:
            raise ValueError("Invalid current revision.")
        return value, raw

    def _snapshot(self, ref):
        encrypted = self._read(self.root / "generations" / (ref["id"] + ".save"), backup.MAX_ENVELOPE)
        if _hash(encrypted) != ref["sha256"]:
            raise ValueError("Generation ciphertext hash mismatch.")
        value = backup.open_bytes(encrypted, self.garden_id, self.password)
        members = {name: {"size": len(content), "sha256": _hash(content)}
                   for name, content in snapshot_files(value, self.garden_id).items()}
        if members != ref["members"]:
            raise ValueError("Authenticated member manifest mismatch.")
        return value

    def commit(self, snapshot, *, expected_revision):
        """Commit bytes from an immutable native vault snapshot, with CAS fence."""
        members = {name: {"size": len(content), "sha256": _hash(content)}
                   for name, content in snapshot_files(snapshot, self.garden_id).items()}
        if type(expected_revision) is not int or not 0 <= expected_revision < 2**53 - 1:
            raise ValueError("Expected revision must be a bounded integer.")
        with self._lock():
            old, raw = self._head() if (self.root / "HEAD").exists() else (None, None)
            if old is None and ((self.root / "HEAD.previous").exists() or any((self.root / "generations").iterdir())):
                raise ValueError("Interrupted store requires explicit recovery; cannot initialize over it.")
            if (old["revision"] if old else 0) != expected_revision:
                raise ValueError("Stale generation revision.")
            if old:
                self._snapshot(old["current"])  # Never silently rotate away a damaged current generation.
            encrypted = backup.seal_bytes(snapshot, self.garden_id, self.password)
            token = uuid.uuid4().hex
            ref = {"id": token, "sha256": _hash(encrypted), "revision": expected_revision + 1, "members": members}
            # A UUID file is immutable after publication; orphan ciphertext is ignored.
            self._atomic(self.root / "generations" / (token + ".save"), encrypted, "generation")
            head = {"version": 1, "garden_id": self.garden_id, "revision": expected_revision + 1,
                    "current": ref, "previous": old["current"] if old else None}
            sealed = backup.seal_bytes(_json(head), self.garden_id, self.password)
            if len(sealed) > MAX_MANIFEST:
                raise ValueError("Manifest limit exceeded.")
            if raw is not None:
                self._atomic(self.root / "HEAD.previous", raw, "previous")
            self._atomic(self.root / "HEAD", sealed, "head")
            return head["revision"]

    def load(self):
        """Authenticate before exposing bytes; return explicit fallback metadata."""
        with self._lock():
            for name in ("HEAD", "HEAD.previous"):
                try:
                    head, _ = self._head(name)
                    for ref in [head["current"], head["previous"]]:
                        if ref is None:
                            continue
                        try:
                            return {"snapshot": self._snapshot(ref), "revision": ref["revision"],
                                    "manifest_revision": head["revision"],
                                    "recovered": name != "HEAD" or ref != head["current"]}
                        except (ValueError, OSError, KeyError, TypeError):
                            pass
                except (ValueError, OSError, KeyError, TypeError):
                    pass
            raise ValueError("No authenticated complete generation is available.")

    def recover_into(self, new_root):
        """Start a NEW store from authenticated recovery; damaged source retained.

        Revisions are store-local CAS counters, never authoritative migration
        fences. The caller explicitly chooses a new root and keeps Garden ID.
        """
        loaded = self.load()
        target = Path(new_root)
        target.mkdir(mode=0o700, parents=False, exist_ok=False)
        fresh = GenerationStore(target, self.garden_id, self.password)
        fresh.commit(loaded["snapshot"], expected_revision=0)
        return fresh

    def restore_new(self, destination):
        """Explicit plaintext export to a NEW root; never writes a live save root.

        Restores stay INCOMPLETE until the authenticated COMPLETE receipt is
        durable. Consumers must call verify_restore before adopting `data/`.
        A process death leaves this explicit incomplete root for inspection.
        """
        loaded = self.load()
        files = snapshot_files(loaded["snapshot"], self.garden_id)
        target = Path(destination)
        target.mkdir(mode=0o700, parents=False, exist_ok=False)
        try:
            (target / "INCOMPLETE").write_bytes(b"Uncommitted restore; never load data/ directly.\n")
            for name, content in files.items():
                path = target / "data" / name
                path.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
                descriptor = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
                with os.fdopen(descriptor, "wb") as output:
                    output.write(content)
                    output.flush()
                    os.fsync(output.fileno())
                self._sync_dir(path.parent)
                self.fault("restore:file")
            receipt = {"version": 1, "garden_id": self.garden_id,
                       "members": {name: {"size": len(content), "sha256": _hash(content)}
                                   for name, content in files.items()}}
            self._atomic(target / "COMPLETE", backup.seal_bytes(_json(receipt), self.garden_id, self.password), "restore")
            (target / "INCOMPLETE").unlink()
            self._sync_dir(target)
        except BaseException:
            shutil.rmtree(target)
            raise
        return {key: value for key, value in loaded.items() if key != "snapshot"}

    def verify_restore(self, destination):
        """Authenticate a completed restore and all files before any adoption."""
        target = Path(destination)
        if (target / "INCOMPLETE").exists():
            raise ValueError("Restore did not complete.")
        receipt = json.loads(backup.open_bytes(self._read(target / "COMPLETE", MAX_MANIFEST), self.garden_id, self.password))
        if (not isinstance(receipt, dict) or set(receipt) != {"version", "garden_id", "members"}
                or receipt["version"] != 1 or receipt["garden_id"] != self.garden_id
                or not isinstance(receipt["members"], dict) or not 1 <= len(receipt["members"]) <= MAX_MEMBERS):
            raise ValueError("Invalid restore receipt.")
        data_root = target / "data"
        if target.is_symlink() or data_root.is_symlink() or not data_root.is_dir():
            raise ValueError("Unsafe restored directory.")
        actual = set()
        for path in data_root.rglob("*"):
            if path.is_symlink() or not (path.is_file() or path.is_dir()):
                raise ValueError("Unsafe restored member.")
            if path.is_file():
                actual.add(path.relative_to(data_root).as_posix())
        if actual != set(receipt["members"]):
            raise ValueError("Restored inventory does not match receipt.")
        for name, expected in receipt["members"].items():
            if not PATH.fullmatch(name):
                raise ValueError("Invalid restored member.")
            content = self._read(target / "data" / name, backup.MAX_SNAPSHOT)
            if {"size": len(content), "sha256": _hash(content)} != expected:
                raise ValueError("Restored file does not match receipt.")
        return target / "data"
