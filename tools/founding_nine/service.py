"""Local SQLite authority spike. Not production identity or a deployable service."""
from __future__ import annotations

import hashlib
from datetime import datetime, timezone
import html
import json
import secrets
import sqlite3
import time
from contextlib import contextmanager
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
from typing import Callable

MAX_RUNES = 10_000_000
STARTER_RUNES = 1_000


class Rejected(ValueError):
    """Command denied without changing authoritative state."""


def opaque() -> str:
    return secrets.token_hex(16)


def digest(token: str) -> str:
    return hashlib.sha256(token.encode("ascii")).hexdigest()


class Authority:
    def __init__(self, path: str | Path, *, after_debit: Callable | None = None):
        self.path = str(path)
        self.after_debit = after_debit  # Fault injection for local transaction tests only.
        with self.connection() as db:
            db.executescript("""
                CREATE TABLE IF NOT EXISTS principals (
                    id TEXT PRIMARY KEY, role TEXT NOT NULL CHECK(role IN ('gardener','owner_reports')));
                CREATE TABLE IF NOT EXISTS gardens (
                    id TEXT PRIMARY KEY, owner TEXT NOT NULL UNIQUE REFERENCES principals(id),
                    slot INTEGER NOT NULL UNIQUE CHECK(slot BETWEEN 1 AND 9));
                CREATE TABLE IF NOT EXISTS credentials (
                    hash TEXT PRIMARY KEY, principal TEXT NOT NULL REFERENCES principals(id),
                    revoked INTEGER NOT NULL DEFAULT 0 CHECK(revoked IN (0,1)));
                CREATE TABLE IF NOT EXISTS authority_hosts (
                    id TEXT PRIMARY KEY, hash TEXT NOT NULL UNIQUE,
                    revoked INTEGER NOT NULL DEFAULT 0 CHECK(revoked IN (0,1)));
                CREATE TABLE IF NOT EXISTS garden_routes (
                    garden TEXT PRIMARY KEY REFERENCES gardens(id),
                    host TEXT NOT NULL REFERENCES authority_hosts(id),
                    epoch INTEGER NOT NULL CHECK(epoch BETWEEN 1 AND 9007199254740991),
                    state TEXT NOT NULL CHECK(state IN ('active','frozen','pending')));
                CREATE TABLE IF NOT EXISTS accounts (
                    id TEXT PRIMARY KEY, garden TEXT UNIQUE REFERENCES gardens(id),
                    balance INTEGER NOT NULL CHECK(typeof(balance)='integer'),
                    CHECK((id='starter-issuance' AND garden IS NULL AND balance<=0)
                       OR (id!='starter-issuance' AND garden IS NOT NULL AND balance BETWEEN 0 AND 10000000)));
                CREATE TABLE IF NOT EXISTS receipts (
                    id TEXT PRIMARY KEY, principal TEXT NOT NULL REFERENCES principals(id),
                    operation_key TEXT NOT NULL, request_hash TEXT NOT NULL,
                    kind TEXT NOT NULL CHECK(kind IN ('starter','transfer')), at INTEGER NOT NULL,
                    UNIQUE(principal,operation_key));
                CREATE TABLE IF NOT EXISTS postings (
                    receipt TEXT NOT NULL REFERENCES receipts(id),
                    account TEXT NOT NULL REFERENCES accounts(id),
                    delta INTEGER NOT NULL CHECK(typeof(delta)='integer' AND delta!=0),
                    PRIMARY KEY(receipt,account));
                CREATE TABLE IF NOT EXISTS starter_grants (
                    principal TEXT PRIMARY KEY REFERENCES principals(id),
                    garden TEXT NOT NULL UNIQUE REFERENCES gardens(id),
                    receipt TEXT NOT NULL UNIQUE REFERENCES receipts(id));
                CREATE TRIGGER IF NOT EXISTS receipt_no_update BEFORE UPDATE ON receipts
                    BEGIN SELECT RAISE(ABORT,'Receipts are append only'); END;
                CREATE TRIGGER IF NOT EXISTS receipt_no_delete BEFORE DELETE ON receipts
                    BEGIN SELECT RAISE(ABORT,'Receipts are append only'); END;
                CREATE TRIGGER IF NOT EXISTS posting_no_update BEFORE UPDATE ON postings
                    BEGIN SELECT RAISE(ABORT,'Postings are append only'); END;
                CREATE TRIGGER IF NOT EXISTS posting_no_delete BEFORE DELETE ON postings
                    BEGIN SELECT RAISE(ABORT,'Postings are append only'); END;
                INSERT OR IGNORE INTO accounts VALUES ('starter-issuance',NULL,0);
            """)

    @contextmanager
    def connection(self, *, write=False):
        db = sqlite3.connect(self.path, timeout=10, isolation_level=None)
        db.row_factory = sqlite3.Row
        db.execute("PRAGMA foreign_keys=ON")
        db.execute("PRAGMA synchronous=FULL")
        try:
            if write:
                db.execute("BEGIN IMMEDIATE")
            yield db
            if write:
                db.commit()
        except BaseException:
            if write:
                db.rollback()
            raise
        finally:
            db.close()

    @staticmethod
    def _authenticate(db, token, role):
        if not isinstance(token, str) or len(token) != 64 or any(c not in '0123456789abcdef' for c in token):
            raise Rejected("Credential denied")
        row = db.execute("""SELECT p.id,p.role FROM credentials c JOIN principals p ON p.id=c.principal
                            WHERE c.hash=? AND c.revoked=0""", (digest(token),)).fetchone()
        if row is None or row['role'] != role:
            raise Rejected("Credential denied")
        return row['id']

    @staticmethod
    def _credential(db, principal):
        token = secrets.token_hex(32)
        db.execute("INSERT INTO credentials(hash,principal) VALUES (?,?)", (digest(token), principal))
        return token

    def provision_garden(self):
        """Trusted fictional fixture provisioning, deliberately absent from HTTP."""
        with self.connection(write=True) as db:
            return self._provision_garden(db)

    def _provision_garden(self, db, principal=None):
        """Shared atomic fixture/enrollment grant; caller owns transaction."""
        occupied = {row[0] for row in db.execute("SELECT slot FROM gardens")}
        available = set(range(1, 10)) - occupied
        if not available:
            raise Rejected("Neighborhood has nine gardens")
        create_credential = principal is None
        if create_credential:
            principal = opaque()
            db.execute("INSERT INTO principals VALUES (?,'gardener')", (principal,))
        garden, receipt = opaque(), opaque()
        db.execute("INSERT INTO gardens VALUES (?,?,?)", (garden, principal, min(available)))
        db.execute("INSERT INTO accounts VALUES (?,?,?)", (garden, garden, STARTER_RUNES))
        db.execute("UPDATE accounts SET balance=balance-? WHERE id='starter-issuance'", (STARTER_RUNES,))
        db.execute("INSERT INTO receipts VALUES (?,?,?,'fixture-starter','starter',?)",
                   (receipt, principal, 'starter', int(time.time())))
        db.executemany("INSERT INTO postings VALUES (?,?,?)", [
            (receipt, garden, STARTER_RUNES), (receipt, 'starter-issuance', -STARTER_RUNES)])
        db.execute("INSERT INTO starter_grants VALUES (?,?,?)", (principal, garden, receipt))
        result = {'principal_id': principal, 'garden_id': garden}
        if create_credential:
            result['credential'] = self._credential(db, principal)
        return result

    def provision_report_owner(self):
        """Report role has no garden, transfer or mint privileges."""
        with self.connection(write=True) as db:
            principal = opaque()
            db.execute("INSERT INTO principals VALUES (?,'owner_reports')", (principal,))
            return self._credential(db, principal)

    def rotate(self, token):
        """Existing credential authorizes replacement; no lost-key recovery claim."""
        with self.connection(write=True) as db:
            principal = self._authenticate(db, token, 'gardener')
            db.execute("UPDATE credentials SET revoked=1 WHERE principal=?", (principal,))
            return self._credential(db, principal)

    @staticmethod
    def _receipt(db, receipt):
        row = db.execute("SELECT id,kind,at FROM receipts WHERE id=?", (receipt,)).fetchone()
        postings = [{'garden_id': r['account'], 'delta': r['delta']} for r in
                    db.execute("SELECT account,delta FROM postings WHERE receipt=? ORDER BY account", (receipt,))]
        return {**dict(row), 'postings': postings, 'environment': 'fictional-local'}

    @staticmethod
    def _host(db, token):
        if not isinstance(token, str) or len(token) != 64 or any(c not in '0123456789abcdef' for c in token):
            raise Rejected("Host credential denied")
        host = db.execute("SELECT id FROM authority_hosts WHERE hash=? AND revoked=0", (digest(token),)).fetchone()
        if host is None:
            raise Rejected("Host credential denied")
        return host['id']

    @classmethod
    def _fence(cls, db, garden, host_credential, epoch):
        route = db.execute("SELECT host,epoch,state FROM garden_routes WHERE garden=?", (garden,)).fetchone()
        if route is not None:
            host = cls._host(db, host_credential)
            if type(epoch) is not int or route['state'] != 'active' or route['host'] != host or route['epoch'] != epoch:
                raise Rejected("Stale or inactive authority route")
        elif host_credential is not None or epoch is not None:
            raise Rejected("No enrolled authority route")

    def transfer(self, token, destination, amount, operation_key, *, host_credential=None, epoch=None):
        # JSON booleans and floats must never be treated as Rune integers.
        if type(amount) is not int or not 1 <= amount <= MAX_RUNES:
            raise Rejected("Amount must be a positive bounded integer")
        if not isinstance(operation_key, str) or not 1 <= len(operation_key) <= 100:
            raise Rejected("Operation key required")
        if not isinstance(destination, str) or len(destination) != 32:
            raise Rejected("Destination denied")
        request_hash = hashlib.sha256(json.dumps(
            {'destination': destination, 'amount': amount}, sort_keys=True, separators=(',', ':')).encode()).hexdigest()
        with self.connection(write=True) as db:
            principal = self._authenticate(db, token, 'gardener')
            garden = db.execute("SELECT id FROM gardens WHERE owner=?", (principal,)).fetchone()
            if garden is None:
                raise Rejected("Garden enrollment required")
            source = garden['id']
            self._fence(db, source, host_credential, epoch)
            prior = db.execute("SELECT id,request_hash FROM receipts WHERE principal=? AND operation_key=?",
                               (principal, operation_key)).fetchone()
            if prior is not None:
                if prior['request_hash'] != request_hash:
                    raise Rejected("Operation key was used with a different command")
                return self._receipt(db, prior['id'])
            if source == destination:
                raise Rejected("Self transfer denied")
            target = db.execute("SELECT balance FROM accounts WHERE garden=?", (destination,)).fetchone()
            if target is None or target['balance'] + amount > MAX_RUNES:
                raise Rejected("Destination denied")
            changed = db.execute("UPDATE accounts SET balance=balance-? WHERE garden=? AND balance>=?",
                                 (amount, source, amount)).rowcount
            if changed != 1:
                raise Rejected("Insufficient Runes")
            if self.after_debit:
                self.after_debit()
            db.execute("UPDATE accounts SET balance=balance+? WHERE garden=?", (amount, destination))
            receipt = opaque()
            db.execute("INSERT INTO receipts VALUES (?,?,?,?, 'transfer',?)",
                       (receipt, principal, operation_key, request_hash, int(time.time())))
            db.executemany("INSERT INTO postings VALUES (?,?,?)", [
                (receipt, source, -amount), (receipt, destination, amount)])
            return self._receipt(db, receipt)

    def wallet(self, token):
        with self.connection() as db:
            db.execute("BEGIN")
            principal = self._authenticate(db, token, 'gardener')
            row = db.execute("""SELECT g.id garden_id,a.balance FROM gardens g
                               JOIN accounts a ON a.garden=g.id WHERE g.owner=?""", (principal,)).fetchone()
            if row is None:
                raise Rejected("Garden enrollment required")
            return dict(row)

    def report(self, token):
        with self.connection() as db:
            # One read transaction gives a coherent projection while transfers run.
            db.execute("BEGIN")
            self._authenticate(db, token, 'owner_reports')
            return self._report(db)

    @staticmethod
    def _report(db):
        occupied = db.execute("SELECT count(*) FROM gardens").fetchone()[0]
        circulation = db.execute("SELECT coalesce(sum(balance),0) FROM accounts WHERE garden IS NOT NULL").fetchone()[0]
        issued = -db.execute("SELECT balance FROM accounts WHERE id='starter-issuance'").fetchone()[0]
        transfers = db.execute("SELECT count(*) FROM receipts WHERE kind='transfer'").fetchone()[0]
        total = db.execute("SELECT sum(balance) FROM accounts").fetchone()[0]
        mismatch = db.execute("""SELECT count(*) FROM
            (SELECT r.id FROM receipts r LEFT JOIN postings p ON p.receipt=r.id
             GROUP BY r.id HAVING count(p.account)!=2 OR sum(p.delta)!=0)""").fetchone()[0]
        drift = db.execute("""SELECT count(*) FROM accounts a WHERE a.balance !=
            coalesce((SELECT sum(delta) FROM postings p WHERE p.account=a.id),0)""").fetchone()[0]
        return {'environment': 'fictional-local', 'as_of_utc_seconds': int(time.time()),
                'occupied_slots': occupied, 'capacity': 9, 'rune_circulation': circulation,
                'runes_issued': issued, 'transfer_count': transfers,
                'reconciled': total == 0 and mismatch == 0 and drift == 0,
                'usd_records': 'unavailable; no payments implemented',
                'definitions': 'Current fictional fixture state, cumulative since database creation; no player PII.'}


def make_server(authority: Authority, port=0):
    """Fixed loopback binding, no deployment host option, no CORS or mutation routes."""
    class Handler(BaseHTTPRequestHandler):
        def setup(self):
            super().setup()
            self.connection.settimeout(3)

        def log_message(self, *_args):
            pass  # Never log Authorization headers or garden/private identifiers.

        def do_GET(self):
            if self.path not in ('/', '/v1/steward/report'):
                self.send_error(404)
                return
            # Local browser pages must supply explicit auth; no ambient cookies.
            auth = self.headers.get('Authorization', '')
            try:
                if not auth.startswith('Bearer '):
                    raise Rejected('Credential denied')
                report = authority.report(auth[7:])
            except Rejected:
                self.send_error(403)
                return
            if self.path == '/v1/steward/report':
                body = json.dumps(report).encode()
                content_type = 'application/json'
            else:
                slots = ''.join(f'<span class="slot">{n}</span>' for n in range(1, 10))
                refreshed = datetime.fromtimestamp(report['as_of_utc_seconds'], timezone.utc).isoformat()
                checks = 'Reconciled' if report['reconciled'] else 'CHECK FAILED'
                body = (f'<!doctype html><html lang="en"><meta charset="utf-8">'
                        '<meta name="viewport" content="width=device-width,initial-scale=1">'
                        '<title>Founding Nine fictional status</title>'
                        '<style>body{margin:0;padding:20px;background:#f5f3e9;color:#253c2f;'
                        'font:17px system-ui}h1{margin:0;font-size:32px}p{margin:6px 0 12px}.grid{display:grid;'
                        'grid-template-columns:1fr 1fr;gap:12px}.card{padding:10px;background:#fff;'
                        'border:1px solid #bdc9b7;border-radius:10px}.card strong{display:block;'
                        'font-size:24px}.slots{display:flex;gap:10px;margin:12px 0}.slot{padding:8px;'
                        'border:1px solid #61775a;border-radius:50%}small{font-size:14px}</style>'
                        '<h1>The Founding Nine</h1><p>Fictional local prototype · read only</p>'
                        f'<div class="grid"><div class="card">Garden occupancy<strong>{report["occupied_slots"]} / 9</strong></div>'
                        f'<div class="card">Rune circulation<strong>{report["rune_circulation"]:,}</strong></div>'
                        f'<div class="card">Ledger check<strong>{checks}</strong></div>'
                        f'<div class="card">Committed transfers<strong>{report["transfer_count"]}</strong></div></div>'
                        f'<div class="slots" aria-label="Nine neighborhood slots">{slots}</div>'
                        f'<small>Projection refreshed: {html.escape(refreshed)}<br>'
                        'Local lab only · no payments or remote connectivity<br>'
                        'Plant weather, disk health and backup monitoring: not connected</small></html>').encode()
                content_type = 'text/html; charset=utf-8'
            self.send_response(200)
            self.send_header('Content-Type', content_type)
            self.send_header('Content-Length', str(len(body)))
            self.send_header('Cache-Control', 'no-store')
            self.send_header('Content-Security-Policy', "default-src 'none'; style-src 'unsafe-inline'; frame-ancestors 'none'")
            self.send_header('X-Content-Type-Options', 'nosniff')
            self.end_headers()
            self.wfile.write(body)

    return HTTPServer(('127.0.0.1', port), Handler)
