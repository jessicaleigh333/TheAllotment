"""Expiring, revocable read-only aggregate grants for fictional local reports.

The owner issues grants through this trusted library, never an HTTP mutation.
This is not OAuth or a published connector. No payment approval or private save
paths are accepted. Use the same Authority instance so transaction guards compose.
"""
import json
import html
import secrets
import time
from urllib.parse import parse_qs, urlsplit

from .service import Rejected, digest, make_server

SCOPES = frozenset({'neighborhood.read', 'ledger.read'})
DAY = 86400


class Steward:
    def __init__(self, authority, *, clock=time.time):
        self.authority = authority
        self.clock = clock
        with authority.connection(write=True) as db:
            db.execute('''CREATE TABLE IF NOT EXISTS report_grants (
                hash TEXT PRIMARY KEY, issuer TEXT NOT NULL REFERENCES principals(id),
                scopes TEXT NOT NULL, expires INTEGER NOT NULL,
                revoked INTEGER NOT NULL DEFAULT 0 CHECK(revoked IN (0,1)))''')

    def issue(self, owner, scopes=SCOPES, *, ttl=900):
        if not isinstance(scopes, (set, frozenset)) or not scopes or not scopes <= SCOPES:
            raise Rejected('Unsupported reporting scope')
        if type(ttl) is not int or not 1 <= ttl <= 3600:
            raise Rejected('Reporting grant lifetime must be 1–3600 seconds')
        token = secrets.token_hex(32)
        with self.authority.connection(write=True) as db:
            issuer = self.authority._authenticate(db, owner, 'owner_reports')
            db.execute('INSERT INTO report_grants(hash,issuer,scopes,expires) VALUES (?,?,?,?)',
                       (digest(token), issuer, json.dumps(sorted(scopes)), int(self.clock()) + ttl))
        return token

    def revoke(self, owner, grant):
        with self.authority.connection(write=True) as db:
            issuer = self.authority._authenticate(db, owner, 'owner_reports')
            db.execute('UPDATE report_grants SET revoked=1 WHERE hash=? AND issuer=?',
                       (digest(grant), issuer))

    def report(self, grant, *, start=None, end=None):
        if (not isinstance(grant, str) or len(grant) != 64 or
                any(c not in '0123456789abcdef' for c in grant)):
            raise Rejected('Reporting grant denied')
        with self.authority.connection() as db:
            db.execute('BEGIN')
            row = db.execute('''SELECT g.scopes,g.expires FROM report_grants g WHERE g.hash=? AND g.revoked=0
                AND EXISTS (SELECT 1 FROM credentials c
                    WHERE c.principal=g.issuer AND c.revoked=0)''', (digest(grant),)).fetchone()
            # Sample after witness admission AND the first database read, which
            # may itself wait for an existing writer before acquiring a snapshot.
            now = int(self.clock())
            if row is None or row['expires'] <= now:
                raise Rejected('Reporting grant denied')
            end = now + 1 if end is None else end
            start = end - DAY if start is None else start
            if (type(start) is not int or type(end) is not int or
                    not 0 <= start < end <= now + 1 or end - start > 31 * DAY):
                raise Rejected('Use a UTC window of at most 31 days, without future dates')
            scopes = set(json.loads(row['scopes']))
            current = self.authority._report(db)
            result = {'environment': 'fictional-local', 'as_of_utc_seconds': now,
                      'window': {'start_inclusive': start, 'end_exclusive': end},
                      'scopes': sorted(scopes),
                      'usd_records': 'unavailable; no payments implemented',
                      'definitions': 'Current totals are cumulative. Window flow counts committed transfers only; UTC [start,end). No player identifiers.'}
            if 'neighborhood.read' in scopes:
                result.update(occupied_slots=current['occupied_slots'], capacity=9)
                has_invites = db.execute("SELECT 1 FROM sqlite_master WHERE type='table' AND name='invitations'").fetchone()
                result['pending_invitations'] = (db.execute('''SELECT count(*) FROM invitations
                    WHERE consumed=0 AND revoked=0 AND expires>?''', (now,)).fetchone()[0]
                    if has_invites else None)
                result['frozen_or_pending_routes'] = db.execute(
                    "SELECT count(*) FROM garden_routes WHERE state!='active'").fetchone()[0]
            if 'ledger.read' in scopes:
                flow = db.execute('''SELECT count(DISTINCT r.id),coalesce(sum(-p.delta),0)
                    FROM receipts r JOIN postings p ON p.receipt=r.id
                    WHERE r.kind='transfer' AND p.delta<0 AND r.at>=? AND r.at<?''', (start, end)).fetchone()
                result.update(rune_circulation=current['rune_circulation'],
                              runes_issued=current['runes_issued'], transfer_count=current['transfer_count'],
                              reconciled=current['reconciled'],
                              window_transfer_count=flow[0], window_rune_volume=flow[1])
            return result


def render_dashboard(report):
    """Fixed-schema aggregate cards only; never embed a token or arbitrary JSON."""
    fields = [('occupied_slots', 'Occupied gardens'), ('capacity', 'Garden capacity'),
              ('pending_invitations', 'Pending invitations'), ('frozen_or_pending_routes', 'Paused routes'),
              ('rune_circulation', 'Runes circulating'), ('window_rune_volume', 'Runes transferred in window'),
              ('window_transfer_count', 'Transfers in window'), ('reconciled', 'Ledger reconciled')]
    cards = ''.join('<div class="card">'+label+'<strong>'+html.escape(
        'Unavailable' if report[key] is None else str(report[key]))+'</strong></div>'
        for key, label in fields if key in report)
    return ('<!doctype html><html lang="en"><meta charset="utf-8">'
            '<meta name="viewport" content="width=device-width,initial-scale=1">'
            '<title>Neighborhood Steward</title><style>body{margin:16px;background:#f5f3e9;'
            'color:#253c2f;font:16px system-ui}h1{margin:0 0 8px}.cards{display:grid;'
            'grid-template-columns:repeat(auto-fit,minmax(155px,1fr));gap:8px}.card{background:white;'
            'padding:10px;border:1px solid #bdc9b7;border-radius:8px}strong{display:block;font-size:24px}'
            'small{display:block;margin-top:10px}</style><h1>Neighborhood Steward</h1>'
            '<p>Fictional local aggregates · private, read only</p><div class="cards">'+cards+
            '</div><small>UTC window ['+str(report['window']['start_inclusive'])+', '+
            str(report['window']['end_exclusive'])+'). Current balances are cumulative.<br>'
            'USD, backup health, physical hardware and distributed coordinator freshness: unavailable.</small></html>').encode()


def make_steward_server(steward, port=0):
    """Reuse fixed loopback transport, adding bounded date queries and JSON root.

    Inherited handler denies mutation methods, logs nothing, disables caching,
    and requires explicit bearer authorization. No browser token storage.
    """
    server = make_server(steward, port)
    original = server.RequestHandlerClass

    class Handler(original):
        def do_GET(self):
            if len(self.path) > 512:
                self.send_error(414)
                return
            try:
                route = urlsplit(self.path)
                if route.path not in ('/', '/v1/steward/report'):
                    self.send_error(404)
                    return
                query = parse_qs(route.query, strict_parsing=True, max_num_fields=2, keep_blank_values=True)
                if set(query) - {'start', 'end'} or any(len(v) != 1 for v in query.values()):
                    raise ValueError('Unsupported report query')
                dates = {k: int(v[0]) for k, v in query.items()}
                auth = self.headers.get('Authorization', '')
                if not auth.startswith('Bearer '):
                    raise Rejected('Reporting grant denied')
                result = steward.report(auth[7:], **dates)
            except (Rejected, ValueError):
                self.send_error(403)
                return
            is_page = route.path == '/'
            body = render_dashboard(result) if is_page else json.dumps(result).encode()
            self.send_response(200)
            self.send_header('Content-Type', 'text/html; charset=utf-8' if is_page else 'application/json')
            self.send_header('Content-Length', str(len(body)))
            self.send_header('Cache-Control', 'no-store')
            self.send_header('Content-Security-Policy', "default-src 'none'; style-src 'unsafe-inline'; frame-ancestors 'none'")
            self.send_header('X-Content-Type-Options', 'nosniff')
            self.end_headers()
            self.wfile.write(body)
    server.RequestHandlerClass = Handler
    return server
