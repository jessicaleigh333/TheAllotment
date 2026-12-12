"""Signed knowledge-only packages and transactional offline cache (not gameplay)."""
from __future__ import annotations

import argparse
import base64
import hashlib
import json
from pathlib import Path
import sqlite3

from cryptography.exceptions import InvalidSignature
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import padding, rsa

from distribution.tools.publish_release import sign
from .foundation import canonical, strict_json

PURPOSE = "the-allotment-botanical-knowledge"
MAX_PACKAGE = 128 * 1024 * 1024
MAX_CHAIN = 100


def _integer(value):
    return type(value) is int and 0 <= value <= 2**53 - 1


def package(projection, private_key: Path, *, base_version=None):
    """Use the existing release signer, with a separate botanical purpose/key."""
    version = projection["version"]
    if not _integer(version) or (base_version is not None and
            (not _integer(base_version) or base_version >= version)):
        raise ValueError("Invalid botanical version/base")
    if projection.get("schema_version") != 1:
        raise ValueError("Unsupported Exchange projection")
    records = projection["assertions"]
    payload = {"purpose": PURPOSE, "schema_version": 1, "version": version,
               "base_version": base_version, "kind": "snapshot" if base_version is None else "incremental",
               "compatibility": "knowledge-only-v1", "assertions": records,
               "content_sha256": hashlib.sha256(canonical(records).encode()).hexdigest()}
    raw = sign(payload, Path(private_key))
    if len(raw) > MAX_PACKAGE:
        raise ValueError("Package exceeds size limit")
    return raw


def verify(raw: bytes, trusted_public_key: bytes):
    """Verify exact signed bytes against an out-of-band pinned key, before parsing."""
    if len(raw) > MAX_PACKAGE:
        raise ValueError("Package exceeds size limit")
    try:
        envelope = strict_json(raw.decode("utf-8"))
        if set(envelope) != {"payload", "signature"}:
            raise ValueError("Invalid envelope")
        payload = base64.b64decode(envelope["payload"], validate=True)
        signature = base64.b64decode(envelope["signature"], validate=True)
        key = serialization.load_pem_public_key(trusted_public_key)
        if not isinstance(key, rsa.RSAPublicKey) or key.key_size != 2048:
            raise ValueError("Expected pinned RSA-2048 key")
        key.verify(signature, payload, padding.PKCS1v15(), hashes.SHA256())
        value = strict_json(payload.decode("utf-8"))
    except (InvalidSignature, TypeError, KeyError, UnicodeError) as error:
        raise ValueError("Invalid botanical signature/envelope") from error
    required = {"purpose", "schema_version", "version", "base_version", "kind", "compatibility", "assertions", "content_sha256"}
    if (set(value) != required or value["purpose"] != PURPOSE or type(value["schema_version"]) is not int or
            value["schema_version"] != 1 or value["compatibility"] != "knowledge-only-v1" or
            not _integer(value["version"]) or value["kind"] not in ("snapshot", "incremental")):
        raise ValueError("Unsupported botanical package")
    base = value["base_version"]
    if ((value["kind"] == "snapshot" and base is not None) or
            (value["kind"] == "incremental" and (not _integer(base) or base >= value["version"]))):
        raise ValueError("Invalid package base")
    records = value["assertions"]
    if not isinstance(records, list) or len(records) > 100000:
        raise ValueError("Invalid assertion collection")
    ids = set()
    for record in records:
        if not isinstance(record, dict):
            raise ValueError("Invalid assertion")
        identity = record.get("assertion_id")
        if (not isinstance(identity, str) or not 1 <= len(identity) <= 256 or identity in ids or
                not isinstance(record.get("plant_id"), str) or not record["plant_id"]):
            raise ValueError("Missing/duplicate assertion identity")
        ids.add(identity)
    if hashlib.sha256(canonical(records).encode()).hexdigest() != value["content_sha256"]:
        raise ValueError("Assertion hash mismatch")
    return value


class KnowledgeCache:
    """A dedicated SQLite file; never pass a save, source or authority database."""
    def __init__(self, path, trusted_public_key):
        self.path = str(path)
        self.key = trusted_public_key
        with sqlite3.connect(self.path) as db:
            # Refuse to add tables to an unrelated database.
            tables = {r[0] for r in db.execute("SELECT name FROM sqlite_master WHERE type='table'")}
            expected = {"botanical_cache_state", "botanical_cache_generation", "botanical_cache_audit"}
            if tables and tables != expected:
                raise ValueError("Not a botanical cache")
            db.executescript("""
                CREATE TABLE IF NOT EXISTS botanical_cache_state(
                    id INTEGER PRIMARY KEY CHECK(id=1), active INTEGER, previous INTEGER, highest INTEGER NOT NULL);
                INSERT OR IGNORE INTO botanical_cache_state VALUES(1,NULL,NULL,-1);
                CREATE TABLE IF NOT EXISTS botanical_cache_generation(
                    version INTEGER PRIMARY KEY, package_hash TEXT NOT NULL, records_json TEXT NOT NULL,
                    signed_package BLOB NOT NULL);
                CREATE TABLE IF NOT EXISTS botanical_cache_audit(
                    sequence INTEGER PRIMARY KEY, action TEXT NOT NULL, version INTEGER NOT NULL);
            """)

    def _records(self, db, version, seen=None):
        if version is None:
            return []
        seen = set() if seen is None else seen
        if version in seen or len(seen) >= MAX_CHAIN:
            raise ValueError("Invalid/excessive cache chain; install a full snapshot")
        seen.add(version)
        row = db.execute("SELECT package_hash,records_json,signed_package FROM botanical_cache_generation WHERE version=?", (version,)).fetchone()
        if row is None:
            raise ValueError("Missing cached generation")
        value = verify(row[2], self.key)
        if value["version"] != version or hashlib.sha256(row[2]).hexdigest() != row[0]:
            raise ValueError("Corrupt cached generation")
        prior = self._records(db, value["base_version"], seen) if value["kind"] == "incremental" else []
        records = {r["assertion_id"]: r for r in prior}
        for record in value["assertions"]:
            identity = record["assertion_id"]
            if identity in records and records[identity] != record:
                raise ValueError("An immutable assertion changed")
            records[identity] = record
        if strict_json(row[1]) != list(records.values()):
            raise ValueError("Corrupt cached knowledge")
        return list(records.values())

    def install(self, raw, *, before_activate=None):
        value = verify(raw, self.key)
        version = value["version"]
        with sqlite3.connect(self.path, timeout=10) as db:
            db.execute("BEGIN IMMEDIATE")
            active, previous, highest = db.execute("SELECT active,previous,highest FROM botanical_cache_state").fetchone()
            package_hash = hashlib.sha256(raw).hexdigest()
            prior = db.execute("SELECT package_hash FROM botanical_cache_generation WHERE version=?", (version,)).fetchone()
            if prior and prior[0] == package_hash and active == version:
                self._records(db, active)
                return version
            if version <= highest:
                raise ValueError("Replay/downgrade or changed version refused")
            if value["kind"] == "incremental":
                if active != value["base_version"]:
                    raise ValueError("Incremental base does not match active cache")
                old = self._records(db, active)
                records = {r["assertion_id"]: r for r in old}
                for record in value["assertions"]:
                    identity = record["assertion_id"]
                    if identity in records and records[identity] != record:
                        raise ValueError("An immutable assertion changed")
                    records[identity] = record
                records = list(records.values())
            else:
                records = value["assertions"]
            if highest >= 0:
                known = {r["assertion_id"]: r for r in self._records(db, highest)}
                current = {r["assertion_id"]: r for r in records}
                if any(identity not in current or current[identity] != record for identity, record in known.items()):
                    raise ValueError("Snapshot changed an immutable assertion")
            db.execute("INSERT INTO botanical_cache_generation VALUES(?,?,?,?)", (version, package_hash, canonical(records), raw))
            # Validate the prospective chain before activation, so an excessive
            # delta cannot strand the cache and prevent snapshot recovery.
            self._records(db, version)
            if before_activate:
                before_activate()
            db.execute("UPDATE botanical_cache_state SET active=?,previous=?,highest=? WHERE id=1", (version, active, version))
            db.execute("INSERT INTO botanical_cache_audit(action,version) VALUES('install',?)", (version,))
        return version

    def rollback(self, *, expected_version):
        with sqlite3.connect(self.path, timeout=10) as db:
            db.execute("BEGIN IMMEDIATE")
            active, previous = db.execute("SELECT active,previous FROM botanical_cache_state").fetchone()
            if active != expected_version or previous is None:
                raise ValueError("Stale rollback/no previous cache")
            self._records(db, previous)
            db.execute("UPDATE botanical_cache_state SET active=?,previous=? WHERE id=1", (previous, active))
            db.execute("INSERT INTO botanical_cache_audit(action,version) VALUES('rollback',?)", (previous,))
        return previous

    def read(self):
        with sqlite3.connect(self.path) as db:
            db.execute("BEGIN")
            active = db.execute("SELECT active FROM botanical_cache_state").fetchone()[0]
            records = self._records(db, active)
        return {"version": active, "assertions": records}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    command = sub.add_parser("package")
    command.add_argument("--projection", type=Path, required=True)
    command.add_argument("--key", type=Path, required=True)
    command.add_argument("--out", type=Path, required=True)
    command.add_argument("--base-version", type=int)
    for name in ("install", "read", "rollback"):
        command = sub.add_parser(name)
        command.add_argument("--cache", type=Path, required=True)
        command.add_argument("--public-key", type=Path, required=True)
        if name == "install":
            command.add_argument("--package", type=Path, required=True)
        if name == "rollback":
            command.add_argument("--expected-version", type=int, required=True)
    args = parser.parse_args()
    if args.command == "package":
        raw = package(strict_json(args.projection.read_text()), args.key, base_version=args.base_version)
        with args.out.open("xb") as stream:
            stream.write(raw)
    else:
        cache = KnowledgeCache(args.cache, args.public_key.read_bytes())
        if args.command == "install":
            print(cache.install(args.package.read_bytes()))
        elif args.command == "rollback":
            print(cache.rollback(expected_version=args.expected_version))
        else:
            print(canonical(cache.read()))


if __name__ == "__main__":
    main()
