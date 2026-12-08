"""Fictional authoritative custody and peer sales; no client-save imports.

InventoryMixin reuses the host authority's transaction boundary. Production
activation requires the separately reviewed coordinator/witness fence.
"""
from __future__ import annotations

import hashlib
import json
import time

from .enrollment import EnrollmentAuthority
from .service import MAX_RUNES, Rejected, opaque


def canonical(value):
    return json.dumps(value, sort_keys=True, separators=(',', ':'))


class InventoryMixin:
    def __init__(self, *args, inventory_clock=time.time, inventory_fault=None, **kwargs):
        super().__init__(*args, **kwargs)
        self.inventory_clock = inventory_clock
        self.inventory_fault = inventory_fault or (lambda stage: None)
        # Individual statements preserve the enclosing transaction (executescript
        # would implicitly commit and bypass a coordinator's commit guard).
        statements = [
            """CREATE TABLE IF NOT EXISTS asset_issuance (
                id TEXT PRIMARY KEY, source_event TEXT NOT NULL UNIQUE,
                original_garden TEXT NOT NULL REFERENCES gardens(id),
                catalog_id TEXT NOT NULL, request_hash TEXT NOT NULL)""",
            """CREATE TABLE IF NOT EXISTS shared_assets (
                id TEXT PRIMARY KEY REFERENCES asset_issuance(id),
                garden TEXT NOT NULL REFERENCES gardens(id),
                sequence INTEGER NOT NULL CHECK(sequence>=0))""",
            """CREATE TABLE IF NOT EXISTS asset_custody (
                asset TEXT NOT NULL REFERENCES shared_assets(id),
                sequence INTEGER NOT NULL CHECK(sequence>=0),
                previous_garden TEXT REFERENCES gardens(id),
                garden TEXT NOT NULL REFERENCES gardens(id),
                operation TEXT NOT NULL, PRIMARY KEY(asset,sequence))""",
            """CREATE TABLE IF NOT EXISTS asset_operations (
                id TEXT PRIMARY KEY, principal TEXT NOT NULL REFERENCES principals(id),
                operation_key TEXT NOT NULL, request_hash TEXT NOT NULL,
                result TEXT NOT NULL, UNIQUE(principal,operation_key))""",
            """CREATE TABLE IF NOT EXISTS asset_sales (
                id TEXT PRIMARY KEY, asset TEXT NOT NULL REFERENCES shared_assets(id),
                seller TEXT NOT NULL REFERENCES gardens(id), buyer TEXT NOT NULL REFERENCES gardens(id),
                amount INTEGER NOT NULL CHECK(typeof(amount)='integer' AND amount BETWEEN 1 AND 10000000),
                expires INTEGER NOT NULL, seller_route TEXT NOT NULL,
                state TEXT NOT NULL CHECK(state IN ('reserved','sold','cancelled')),
                ledger_receipt TEXT UNIQUE REFERENCES receipts(id))""",
            """CREATE UNIQUE INDEX IF NOT EXISTS one_asset_reservation ON asset_sales(asset) WHERE state='reserved'""",
        ]
        for table in ('asset_issuance', 'asset_custody', 'asset_operations'):
            for verb in ('UPDATE', 'DELETE'):
                statements.append(f"CREATE TRIGGER IF NOT EXISTS {table}_no_{verb.lower()} BEFORE {verb} ON {table} BEGIN SELECT RAISE(ABORT,'Asset history is append only'); END")
        with self.connection(write=True) as db:
            for statement in statements:
                db.execute(statement)

    @staticmethod
    def _id(value):
        if not isinstance(value, str) or len(value) != 32 or any(c not in '0123456789abcdef' for c in value):
            raise Rejected('Identifier denied')
        return value

    @staticmethod
    def _key(value):
        if not isinstance(value, str) or not 1 <= len(value) <= 100:
            raise Rejected('Operation key required')
        return value

    @staticmethod
    def _hash(value):
        return hashlib.sha256(canonical(value).encode()).hexdigest()

    def _actor(self, db, token, host_credential, epoch):
        principal = self._authenticate(db, token, 'gardener')
        row = db.execute('SELECT id FROM gardens WHERE owner=?', (principal,)).fetchone()
        if row is None:
            raise Rejected('Enrolled garden required')
        self._fence(db, row['id'], host_credential, epoch)
        return principal, row['id']

    def _prior(self, db, principal, key, request):
        row = db.execute('SELECT request_hash,result FROM asset_operations WHERE principal=? AND operation_key=?',
                         (principal, self._key(key))).fetchone()
        if row:
            if row['request_hash'] != self._hash(request):
                raise Rejected('Operation key already used with another command')
            return json.loads(row['result'])

    def _record(self, db, principal, key, request, result):
        db.execute('INSERT INTO asset_operations VALUES (?,?,?,?,?)',
                   (opaque(), principal, key, self._hash(request), canonical(result)))
        self.inventory_fault('before-commit')
        return result

    @staticmethod
    def _route(db, garden):
        # Consent belongs to a specific active authority route and credential
        # set. Rotation/revocation requires the seller to reserve again, rather
        # than resurrecting an old offer during later account recovery.
        owner = db.execute('SELECT owner FROM gardens WHERE id=?', (garden,)).fetchone()
        if owner is None:
            raise Rejected('Seller garden denied')
        credentials = [row[0] for row in db.execute(
            'SELECT hash FROM credentials WHERE principal=? AND revoked=0 ORDER BY hash', (owner['owner'],))]
        if not credentials:
            raise Rejected('Seller authorization revoked')
        row = db.execute('''SELECT r.host,r.epoch,r.state,h.revoked FROM garden_routes r
            JOIN authority_hosts h ON h.id=r.host WHERE r.garden=?''', (garden,)).fetchone()
        if row is not None and (row['state'] != 'active' or row['revoked']):
            raise Rejected('Inactive seller authority route')
        return canonical({'route': dict(row) if row is not None else 'fixture-unrouted',
                          'seller_credentials': credentials})

    def issue_fixture_asset(self, garden, catalog_id, source_event):
        """Trusted lab fixture only; deliberately no gardener credential API.

        No growth/harvest/save proof is accepted. These are seed assets, not
        verified offline harvests. Production issuance needs a vetted source.
        """
        garden = self._id(garden)
        if catalog_id not in ('basil@seed', 'cosmos@seed'):
            raise Rejected('Unsupported fictional fixture catalog ID')
        self._key(source_event)
        request = {'garden': garden, 'catalog_id': catalog_id}
        with self.connection(write=True) as db:
            previous = db.execute('SELECT id,request_hash FROM asset_issuance WHERE source_event=?', (source_event,)).fetchone()
            if previous:
                if previous['request_hash'] != self._hash(request):
                    raise Rejected('Source event reused with a different issuance')
                return previous['id']
            if db.execute('SELECT 1 FROM gardens WHERE id=?', (garden,)).fetchone() is None:
                raise Rejected('Garden denied')
            asset = opaque()
            db.execute('INSERT INTO asset_issuance VALUES (?,?,?,?,?)', (asset, source_event, garden, catalog_id, self._hash(request)))
            db.execute('INSERT INTO shared_assets VALUES (?,?,0)', (asset, garden))
            db.execute('INSERT INTO asset_custody VALUES (?,0,NULL,?,?)', (asset, garden, 'trusted-fixture-issuance'))
            self.inventory_fault('issued')
            return asset

    @staticmethod
    def _owned(db, asset, garden):
        row = db.execute('SELECT * FROM shared_assets WHERE id=? AND garden=?', (asset, garden)).fetchone()
        if row is None:
            raise Rejected('Asset not owned by this garden')
        return row

    @staticmethod
    def _available(db, asset):
        if db.execute("SELECT 1 FROM asset_sales WHERE asset=? AND state='reserved'", (asset,)).fetchone():
            raise Rejected('Asset is reserved; seller must cancel first')

    @staticmethod
    def _move(db, row, destination, operation):
        sequence = row['sequence'] + 1
        db.execute('UPDATE shared_assets SET garden=?,sequence=? WHERE id=?', (destination, sequence, row['id']))
        db.execute('INSERT INTO asset_custody VALUES (?,?,?,?,?)', (row['id'], sequence, row['garden'], destination, operation))

    def transfer_asset(self, token, asset, destination, operation_key, *, host_credential=None, epoch=None):
        asset, destination = self._id(asset), self._id(destination)
        request = {'kind': 'gift', 'asset': asset, 'destination': destination}
        with self.connection(write=True) as db:
            principal, garden = self._actor(db, token, host_credential, epoch)
            prior = self._prior(db, principal, operation_key, request)
            if prior is not None:
                return prior
            row = self._owned(db, asset, garden)
            self._available(db, asset)
            if destination == garden or db.execute('SELECT 1 FROM gardens WHERE id=?', (destination,)).fetchone() is None:
                raise Rejected('Destination denied')
            self._move(db, row, destination, 'gift')
            self.inventory_fault('asset-moved')
            return self._record(db, principal, operation_key, request, {'asset_id': asset, 'garden_id': destination, 'sequence': row['sequence'] + 1})

    def reserve_sale(self, token, asset, buyer, amount, operation_key, *, ttl=3600, host_credential=None, epoch=None):
        asset, buyer = self._id(asset), self._id(buyer)
        if type(amount) is not int or not 1 <= amount <= MAX_RUNES or type(ttl) is not int or not 1 <= ttl <= 86400:
            raise Rejected('Sale price/lifetime denied')
        request = {'kind': 'reserve', 'asset': asset, 'buyer': buyer, 'amount': amount, 'ttl': ttl}
        with self.connection(write=True) as db:
            principal, seller = self._actor(db, token, host_credential, epoch)
            prior = self._prior(db, principal, operation_key, request)
            if prior is not None:
                return prior
            self._owned(db, asset, seller)
            self._available(db, asset)
            if buyer == seller or db.execute('SELECT 1 FROM gardens WHERE id=?', (buyer,)).fetchone() is None:
                raise Rejected('Buyer denied')
            sale, expires = opaque(), int(self.inventory_clock()) + ttl
            db.execute("INSERT INTO asset_sales VALUES (?,?,?,?,?,?,?,'reserved',NULL)",
                       (sale, asset, seller, buyer, amount, expires, self._route(db, seller)))
            return self._record(db, principal, operation_key, request, {'sale_id': sale, 'asset_id': asset, 'buyer': buyer, 'amount': amount, 'expires': expires})

    def cancel_sale(self, token, sale, operation_key, *, host_credential=None, epoch=None):
        sale = self._id(sale)
        request = {'kind': 'cancel', 'sale': sale}
        with self.connection(write=True) as db:
            principal, seller = self._actor(db, token, host_credential, epoch)
            prior = self._prior(db, principal, operation_key, request)
            if prior is not None:
                return prior
            if db.execute("UPDATE asset_sales SET state='cancelled' WHERE id=? AND seller=? AND state='reserved'", (sale, seller)).rowcount != 1:
                raise Rejected('Sale cannot be cancelled')
            return self._record(db, principal, operation_key, request, {'sale_id': sale, 'state': 'cancelled'})

    def accept_sale(self, token, sale, operation_key, *, host_credential=None, epoch=None):
        sale = self._id(sale)
        request = {'kind': 'buy', 'sale': sale}
        with self.connection(write=True) as db:
            principal, buyer = self._actor(db, token, host_credential, epoch)
            prior = self._prior(db, principal, operation_key, request)
            if prior is not None:
                return prior
            row = db.execute("SELECT * FROM asset_sales WHERE id=? AND buyer=? AND state='reserved'", (sale, buyer)).fetchone()
            if row is None or int(self.inventory_clock()) >= row['expires']:
                raise Rejected('Sale expired or unavailable')
            if self._route(db, row['seller']) != row['seller_route']:
                raise Rejected('Seller route changed; reserve again')
            asset = self._owned(db, row['asset'], row['seller'])
            balance = db.execute('SELECT balance FROM accounts WHERE garden=?', (row['seller'],)).fetchone()[0]
            if balance + row['amount'] > MAX_RUNES:
                raise Rejected('Seller balance limit')
            if db.execute('UPDATE accounts SET balance=balance-? WHERE garden=? AND balance>=?', (row['amount'], buyer, row['amount'])).rowcount != 1:
                raise Rejected('Insufficient Runes')
            self.inventory_fault('buyer-debited')
            db.execute('UPDATE accounts SET balance=balance+? WHERE garden=?', (row['amount'], row['seller']))
            receipt = opaque()
            db.execute("INSERT INTO receipts VALUES (?,?,?,?, 'transfer',?)", (receipt, principal, 'inventory:' + receipt, self._hash(request), int(self.inventory_clock())))
            db.executemany('INSERT INTO postings VALUES (?,?,?)', [(receipt, buyer, -row['amount']), (receipt, row['seller'], row['amount'])])
            self._move(db, asset, buyer, 'sale:' + row['id'])
            db.execute("UPDATE asset_sales SET state='sold',ledger_receipt=? WHERE id=?", (receipt, sale))
            self.inventory_fault('sale-settled')
            return self._record(db, principal, operation_key, request, {'sale_id': sale, 'asset_id': row['asset'], 'garden_id': buyer, 'ledger_receipt': receipt})

    def inventory(self, token):
        with self.connection() as db:
            db.execute('BEGIN')
            principal = self._authenticate(db, token, 'gardener')
            return [dict(row) for row in db.execute('SELECT a.id asset_id,i.catalog_id,a.sequence FROM shared_assets a JOIN gardens g ON g.id=a.garden JOIN asset_issuance i ON i.id=a.id WHERE g.owner=? ORDER BY a.id', (principal,))]

    @staticmethod
    def _inventory_health(db):
        """Reconcile custody and settlement against the existing Rune journal.

        Detects inconsistent stored projections; not proof against a host that
        can replace the journal, witness and this code together.
        """
        invalid = db.execute('''SELECT count(*) FROM shared_assets a JOIN asset_issuance i ON i.id=a.id
            WHERE a.sequence != (SELECT max(sequence) FROM asset_custody c WHERE c.asset=a.id)
            OR a.garden != (SELECT garden FROM asset_custody c WHERE c.asset=a.id AND c.sequence=a.sequence)
            OR i.original_garden != (SELECT garden FROM asset_custody c WHERE c.asset=a.id AND c.sequence=0)
            OR a.sequence+1 != (SELECT count(*) FROM asset_custody c WHERE c.asset=a.id)''').fetchone()[0]
        broken_chain = db.execute('''SELECT count(*) FROM asset_custody c WHERE
            (c.sequence=0 AND (c.previous_garden IS NOT NULL OR c.operation!='trusted-fixture-issuance'))
            OR (c.sequence>0 AND (c.previous_garden IS NULL OR NOT EXISTS
                (SELECT 1 FROM asset_custody p WHERE p.asset=c.asset AND p.sequence=c.sequence-1
                 AND p.garden=c.previous_garden)))''').fetchone()[0]
        missing = db.execute('''SELECT count(*) FROM asset_issuance i LEFT JOIN shared_assets a ON a.id=i.id
            WHERE a.id IS NULL''').fetchone()[0]
        sales = db.execute('''SELECT count(*) FROM asset_sales s WHERE
            (s.state!='sold' AND s.ledger_receipt IS NOT NULL)
            OR (s.state='reserved' AND s.seller != (SELECT garden FROM shared_assets WHERE id=s.asset))
            OR (s.state='sold' AND (
                NOT EXISTS (SELECT 1 FROM receipts r JOIN gardens g ON g.owner=r.principal
                    WHERE r.id=s.ledger_receipt AND r.kind='transfer' AND g.id=s.buyer)
                OR (SELECT count(*) FROM postings p WHERE p.receipt=s.ledger_receipt)!=2
                OR NOT EXISTS (SELECT 1 FROM postings p WHERE p.receipt=s.ledger_receipt
                               AND p.account=s.buyer AND p.delta=-s.amount)
                OR NOT EXISTS (SELECT 1 FROM postings p WHERE p.receipt=s.ledger_receipt
                               AND p.account=s.seller AND p.delta=s.amount)
                OR NOT EXISTS (SELECT 1 FROM asset_custody c WHERE c.asset=s.asset
                    AND c.previous_garden=s.seller AND c.garden=s.buyer AND c.operation='sale:'||s.id)))''').fetchone()[0]
        ledger = db.execute('''SELECT count(*) FROM accounts a WHERE a.balance !=
            coalesce((SELECT sum(delta) FROM postings p WHERE p.account=a.id),0)''').fetchone()[0]
        receipts = db.execute('''SELECT count(*) FROM (SELECT r.id FROM receipts r
            LEFT JOIN postings p ON p.receipt=r.id GROUP BY r.id
            HAVING count(p.account)!=2 OR sum(p.delta)!=0)''').fetchone()[0]
        foreign_keys = len(db.execute('PRAGMA foreign_key_check').fetchall())
        total = db.execute('SELECT coalesce(sum(balance),0) FROM accounts').fetchone()[0]
        return invalid == broken_chain == missing == sales == ledger == receipts == foreign_keys == 0 and total == 0

    def inventory_report(self, token):
        with self.connection() as db:
            db.execute('BEGIN')
            self._authenticate(db, token, 'owner_reports')
            assets = db.execute('SELECT count(*) FROM shared_assets').fetchone()[0]
            return {'environment': 'fictional-local', 'asset_count': assets, 'reconciled': self._inventory_health(db),
                    'reserved_count': db.execute("SELECT count(*) FROM asset_sales WHERE state='reserved'").fetchone()[0],
                    'sold_count': db.execute("SELECT count(*) FROM asset_sales WHERE state='sold'").fetchone()[0]}


class FixtureInventoryAuthority(InventoryMixin, EnrollmentAuthority):
    """Unfenced disposable fixture; never activate as a connected authority."""
