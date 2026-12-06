"""Separate-witness contract prototype; not a distributed consensus service.

The witness must be outside coordinator backups. Tokens stay in process memory.
SQLite exercises fail-closed ordering, NOT resistance to witness rollback/root.
"""
from contextlib import contextmanager
from dataclasses import dataclass
import hashlib
import json
import os
from pathlib import Path
import secrets
import sqlite3

from .service import Authority, Rejected


def fingerprint(db):
    """Canonical logical state including new inventory tables, schemas and blobs."""
    schema = db.execute("SELECT type,name,sql FROM sqlite_master WHERE name NOT LIKE 'sqlite_%' ORDER BY type,name").fetchall()
    state = []
    def typed(value):
        if isinstance(value, bytes):
            return ['blob', value.hex()]
        return [type(value).__name__, value]
    for kind, name, sql in schema:
        rows = []
        if kind == 'table':
            escaped = name.replace('"', '""')
            rows = sorted(json.dumps([typed(v) for v in row], separators=(',', ':'), allow_nan=False)
                          for row in db.execute(f'SELECT * FROM "{escaped}"'))
        state.append([kind, name, sql, rows])
    return hashlib.sha256(json.dumps(state, separators=(',', ':'), allow_nan=False).encode()).hexdigest()


def reconcile(db):
    """Existing double-entry invariants must hold before and after every write."""
    total = db.execute('SELECT sum(balance) FROM accounts').fetchone()[0]
    malformed = db.execute('''SELECT count(*) FROM (SELECT r.id FROM receipts r
        LEFT JOIN postings p ON p.receipt=r.id GROUP BY r.id
        HAVING count(p.account)!=2 OR sum(p.delta)!=0)''').fetchone()[0]
    drift = db.execute('''SELECT count(*) FROM accounts a WHERE a.balance !=
        coalesce((SELECT sum(delta) FROM postings p WHERE p.account=a.id),0)''').fetchone()[0]
    if total != 0 or malformed or drift:
        raise Rejected('Ledger reconciliation failed')


@dataclass(frozen=True)
class Lease:
    epoch: int
    token: str


def token_hash(token):
    return hashlib.sha256(token.encode()).hexdigest()


class Witness:
    """Explicitly provisioned independent local witness, never auto-recreated.

    No network/HTTP or caller-accessible activation endpoint. The operator is a
    trusted fixture role, not a gardener or neighborhood report administrator.
    """
    def __init__(self, path, *, fault=None):
        self.path = Path(path)
        self.fault = fault or (lambda _stage: None)

    @contextmanager
    def _transaction(self):
        # mode=rw prevents silently minting a fresh witness after loss/restore.
        db = sqlite3.connect(self.path.resolve().as_uri() + '?mode=rw', uri=True, isolation_level=None, timeout=5)
        db.row_factory = sqlite3.Row
        try:
            db.execute('PRAGMA synchronous=FULL')
            db.execute('BEGIN IMMEDIATE')
            yield db
            db.commit()
        except BaseException:
            db.rollback()
            raise
        finally:
            db.close()

    @classmethod
    def bootstrap(cls, path, coordinator_path):
        """Trusted one-time ceremony against a reconciled fictional fixture."""
        path = Path(path)
        descriptor = os.open(path, os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o600)
        os.close(descriptor)
        try:
            source = sqlite3.connect(Path(coordinator_path).resolve().as_uri()+'?mode=rw', uri=True)
            try:
                source.execute('BEGIN IMMEDIATE')
                reconcile(source)
                head = fingerprint(source)
            finally:
                source.close()
            with sqlite3.connect(path) as db:
                db.execute('PRAGMA synchronous=FULL')
                db.execute('CREATE TABLE witness (id INTEGER PRIMARY KEY CHECK(id=1), epoch INTEGER NOT NULL, token_hash TEXT, head TEXT NOT NULL, pending TEXT)')
                db.execute('INSERT INTO witness VALUES (1,0,NULL,?,NULL)', (head,))
        except BaseException:
            path.unlink()
            raise
        return cls(path)

    @staticmethod
    def _row(db):
        row = db.execute('SELECT * FROM witness WHERE id=1').fetchone()
        if row is None:
            raise Rejected('Witness unavailable')
        return row

    @staticmethod
    def _lease(row, lease):
        if (not isinstance(lease, Lease) or type(lease.epoch) is not int
                or not isinstance(lease.token, str) or len(lease.token) != 64
                or any(c not in '0123456789abcdef' for c in lease.token)
                or row['epoch'] != lease.epoch or row['token_hash'] is None
                or not secrets.compare_digest(row['token_hash'], token_hash(lease.token))):
            raise Rejected('Coordinator incarnation fenced')

    def activate(self, coordinator_path):
        """Trusted operator takeover rotates epoch/token; stale incarnations die.

        Exact matching witness head required. Tokens are returned, never saved
        in the coordinator. There is intentionally no time-based self-promotion.
        """
        with self._transaction() as witness:
            row = self._row(witness)
            if row['pending'] is not None:
                raise Rejected('Unresolved commit; activation denied')
            db = sqlite3.connect(Path(coordinator_path).resolve().as_uri()+'?mode=rw', uri=True)
            try:
                db.execute('BEGIN IMMEDIATE')
                reconcile(db)
                if fingerprint(db) != row['head']:
                    raise Rejected('Coordinator snapshot is stale or changed')
            finally:
                db.close()
            if row['epoch'] >= 2**53-1:
                raise Rejected('Epoch exhausted')
            lease = Lease(row['epoch']+1, secrets.token_hex(32))
            witness.execute('UPDATE witness SET epoch=?,token_hash=? WHERE id=1', (lease.epoch, token_hash(lease.token)))
            return lease

    @contextmanager
    def read(self, db, lease):
        with self._transaction() as witness:
            row = self._row(witness)
            self._lease(row, lease)
            if row['pending'] is not None or fingerprint(db) != row['head']:
                raise Rejected('Coordinator not at acknowledged witness head')
            reconcile(db)
            yield

    @contextmanager
    def mutation(self, db, lease):
        # Lock ordering is witness then coordinator for every fenced operation.
        expected = None
        with self._transaction() as witness:
            row = self._row(witness)
            self._lease(row, lease)
            if row['pending'] is not None:
                raise Rejected('Unresolved commit; writes denied')
            db.execute('BEGIN IMMEDIATE')
            reconcile(db)
            if fingerprint(db) != row['head']:
                raise Rejected('Coordinator snapshot is stale or changed')
            yield
            if not db.in_transaction:
                raise Rejected('Command unexpectedly ended transaction')
            reconcile(db)
            expected = fingerprint(db)
            # Reserve durably BEFORE publishing a changed coordinator database.
            witness.execute('UPDATE witness SET pending=? WHERE id=1', (expected,))
        self.fault('reserved')
        db.commit()
        self.fault('coordinator_committed')
        self.acknowledge(db, lease)
        self.fault('acknowledged')

    def acknowledge(self, db, lease):
        """Recover commit gap only with EXACT post-state, never old backup state.

        Crash before coordinator commit can strand the witness permanently.
        Sacrificing availability is intentional; no unsafe clear-pending button.
        """
        with self._transaction() as witness:
            row = self._row(witness)
            self._lease(row, lease)
            if row['pending'] is None:
                raise Rejected('No pending commit')
            db.execute('BEGIN IMMEDIATE')
            try:
                reconcile(db)
                if fingerprint(db) != row['pending']:
                    raise Rejected('Pending commit post-state is unavailable')
                witness.execute('UPDATE witness SET head=pending,pending=NULL WHERE id=1')
            finally:
                db.rollback()

    def recover_committed(self, coordinator_path):
        """Trusted offline operator recovery after runtime token loss.

        Only an exact pending POST-state can complete recovery. This neither
        clears a pre-commit reservation nor accepts a restored earlier state.
        A new incarnation fences any surviving old process. There is no API
        route for this operator ceremony and no automatic election.
        """
        with self._transaction() as witness:
            row = self._row(witness)
            if row['pending'] is None:
                raise Rejected('No pending commit')
            db = sqlite3.connect(Path(coordinator_path).resolve().as_uri()+'?mode=rw', uri=True)
            try:
                db.execute('BEGIN IMMEDIATE')
                reconcile(db)
                if fingerprint(db) != row['pending']:
                    raise Rejected('Pending commit post-state is unavailable')
                if row['epoch'] >= 2**53-1:
                    raise Rejected('Epoch exhausted')
                lease = Lease(row['epoch']+1, secrets.token_hex(32))
                witness.execute('UPDATE witness SET head=pending,pending=NULL,epoch=?,token_hash=? WHERE id=1',
                                (lease.epoch, token_hash(lease.token)))
                return lease
            finally:
                db.close()


class FencedAuthority(Authority):
    """Opt-in authority requiring witness+runtime incarnation on every command."""
    def __init__(self, path, *, witness, lease, after_debit=None):
        self.path = str(path)
        self.witness = witness
        self.lease = lease
        self.after_debit = after_debit
        # Do not call Authority's schema-creating constructor after activation.
        with self.connection():
            pass

    @contextmanager
    def connection(self, *, write=False):
        db = sqlite3.connect(Path(self.path).resolve().as_uri()+'?mode=rw', uri=True, timeout=5, isolation_level=None)
        db.row_factory = sqlite3.Row
        db.execute('PRAGMA foreign_keys=ON')
        db.execute('PRAGMA synchronous=FULL')
        if not write:
            db.execute('PRAGMA query_only=ON')
        try:
            guard = self.witness.mutation(db, self.lease) if write else self.witness.read(db, self.lease)
            with guard:
                yield db
        except BaseException:
            db.rollback()
            raise
        finally:
            db.close()

    def recover_committed(self):
        db = sqlite3.connect(Path(self.path).resolve().as_uri()+'?mode=rw', uri=True, isolation_level=None)
        try:
            self.witness.acknowledge(db, self.lease)
        finally:
            db.close()
