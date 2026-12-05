"""Fictional local enrollment and one-central-coordinator route fences.

Library only: no HTTP mutations, private save access or real authentication.
Software credentials are copyable. A cloned central DB can fork authority.
"""
from __future__ import annotations

import secrets
import time

from .service import Authority, Rejected, digest, opaque


class EnrollmentAuthority(Authority):
    def __init__(self, path, *, clock=time.time, fault=None, **kwargs):
        super().__init__(path, **kwargs)
        self.clock = clock
        self.fault = fault or (lambda stage: None)
        with self.connection() as db:
            db.executescript("""
                CREATE TABLE IF NOT EXISTS invitation_admins (
                    principal TEXT PRIMARY KEY REFERENCES principals(id));
                CREATE TABLE IF NOT EXISTS invitations (
                    id TEXT PRIMARY KEY, hash TEXT NOT NULL UNIQUE,
                    recipient TEXT NOT NULL REFERENCES principals(id),
                    issuer TEXT NOT NULL REFERENCES invitation_admins(principal),
                    host TEXT NOT NULL REFERENCES authority_hosts(id),
                    action TEXT NOT NULL CHECK(action='enroll'), expires INTEGER NOT NULL,
                    consumed INTEGER NOT NULL DEFAULT 0 CHECK(consumed IN (0,1)),
                    revoked INTEGER NOT NULL DEFAULT 0 CHECK(revoked IN (0,1)));
                CREATE TABLE IF NOT EXISTS route_migrations (
                    id TEXT PRIMARY KEY, garden TEXT NOT NULL REFERENCES gardens(id),
                    source TEXT NOT NULL REFERENCES authority_hosts(id),
                    target TEXT NOT NULL REFERENCES authority_hosts(id), epoch INTEGER NOT NULL,
                    state TEXT NOT NULL CHECK(state IN ('frozen','pending','active','cancelled')));
            """)

    @staticmethod
    def _identifier(value):
        if not isinstance(value, str) or len(value) != 32 or any(c not in '0123456789abcdef' for c in value):
            raise Rejected("Identifier denied")
        return value

    def register_host(self):
        """Trusted local fixture setup, never available over HTTP."""
        with self.connection(write=True) as db:
            host, token = opaque(), secrets.token_hex(32)
            db.execute("INSERT INTO authority_hosts(id,hash) VALUES (?,?)", (host, digest(token)))
        return {'host_id': host, 'host_credential': token}

    def bootstrap_owner(self, host_credential):
        """One initial owner garden, with invite rights only over membership."""
        with self.connection(write=True) as db:
            host = self._host(db, host_credential)
            if db.execute("SELECT count(*) FROM gardens").fetchone()[0]:
                raise Rejected("Owner bootstrap requires an empty neighborhood")
            owner = self._provision_garden(db)
            db.execute("INSERT INTO invitation_admins VALUES (?)", (owner['principal_id'],))
            db.execute("INSERT INTO garden_routes VALUES (?,?,1,'active')", (owner['garden_id'], host))
            self.fault('bootstrap')
        return {**owner, 'epoch': 1}

    def create_recipient(self):
        """Independent fictional software identity; does not claim a slot/grant."""
        with self.connection(write=True) as db:
            principal = opaque()
            db.execute("INSERT INTO principals VALUES (?,'gardener')", (principal,))
            token = self._credential(db, principal)
        return {'principal_id': principal, 'credential': token}

    @classmethod
    def _admin(cls, db, token):
        principal = cls._authenticate(db, token, 'gardener')
        if db.execute("SELECT 1 FROM invitation_admins WHERE principal=?", (principal,)).fetchone() is None:
            raise Rejected("Invitation administrator required")
        return principal

    def invite(self, owner_token, recipient, host_id, *, ttl=3600):
        recipient, host_id = self._identifier(recipient), self._identifier(host_id)
        if type(ttl) is not int or not 1 <= ttl <= 86400:
            raise Rejected("Invitation lifetime denied")
        with self.connection(write=True) as db:
            issuer = self._admin(db, owner_token)
            if db.execute("SELECT 1 FROM principals WHERE id=? AND role='gardener'", (recipient,)).fetchone() is None:
                raise Rejected("Recipient denied")
            if db.execute("SELECT 1 FROM gardens WHERE owner=?", (recipient,)).fetchone():
                raise Rejected("Recipient already owns a garden")
            if db.execute("SELECT 1 FROM authority_hosts WHERE id=? AND revoked=0", (host_id,)).fetchone() is None:
                raise Rejected("Host denied")
            identifier, token = opaque(), secrets.token_hex(32)
            expires = int(self.clock()) + ttl
            db.execute("INSERT INTO invitations(id,hash,recipient,issuer,host,action,expires) VALUES (?,?,?,?,?,'enroll',?)",
                       (identifier, digest(token), recipient, issuer, host_id, expires))
        return {'invitation_id': identifier, 'invitation': token, 'expires': expires}

    def revoke_invitation(self, owner_token, invitation_id):
        with self.connection(write=True) as db:
            issuer = self._admin(db, owner_token)
            if db.execute("UPDATE invitations SET revoked=1 WHERE id=? AND issuer=? AND consumed=0 AND revoked=0",
                          (self._identifier(invitation_id), issuer)).rowcount != 1:
                raise Rejected("Invitation denied")

    def accept(self, recipient_token, invitation, host_credential):
        if not isinstance(invitation, str) or len(invitation) != 64 or any(c not in '0123456789abcdef' for c in invitation):
            raise Rejected("Invitation denied")
        with self.connection(write=True) as db:
            recipient = self._authenticate(db, recipient_token, 'gardener')
            host = self._host(db, host_credential)
            row = db.execute("SELECT * FROM invitations WHERE hash=?", (digest(invitation),)).fetchone()
            if (row is None or row['recipient'] != recipient or row['action'] != 'enroll'
                    or row['host'] != host or row['consumed'] or row['revoked']
                    or int(self.clock()) >= row['expires']):
                raise Rejected("Invitation denied")
            if db.execute("SELECT 1 FROM gardens WHERE owner=?", (recipient,)).fetchone():
                raise Rejected("Recipient already owns a garden")
            garden = self._provision_garden(db, recipient)
            db.execute("INSERT INTO garden_routes VALUES (?,?,1,'active')", (garden['garden_id'], host))
            db.execute("UPDATE invitations SET consumed=1 WHERE id=?", (row['id'],))
            self.fault('accept')
            return {**garden, 'epoch': 1}

    def revoke(self, token):
        """Self-revocation only; lost-all-keys recovery remains unimplemented."""
        with self.connection(write=True) as db:
            principal = self._authenticate(db, token, 'gardener')
            db.execute("UPDATE credentials SET revoked=1 WHERE principal=?", (principal,))

    def revoke_host(self, token):
        with self.connection(write=True) as db:
            host = self._host(db, token)
            db.execute("UPDATE authority_hosts SET revoked=1 WHERE id=?", (host,))

    def route(self, token):
        with self.connection() as db:
            db.execute("BEGIN")
            principal = self._authenticate(db, token, 'gardener')
            row = db.execute("SELECT r.* FROM garden_routes r JOIN gardens g ON g.id=r.garden WHERE g.owner=?",
                             (principal,)).fetchone()
            if row is None:
                raise Rejected("Enrolled garden required")
            return dict(row)

    def freeze(self, token, host_credential, epoch, target_host):
        target_host = self._identifier(target_host)
        with self.connection(write=True) as db:
            principal = self._authenticate(db, token, 'gardener')
            row = db.execute("SELECT r.* FROM garden_routes r JOIN gardens g ON g.id=r.garden WHERE g.owner=?",
                             (principal,)).fetchone()
            if row is None:
                raise Rejected("Enrolled garden required")
            self._fence(db, row['garden'], host_credential, epoch)
            if row['host'] == target_host or row['epoch'] >= 9007199254740991:
                raise Rejected("Migration denied")
            if db.execute("SELECT 1 FROM authority_hosts WHERE id=? AND revoked=0", (target_host,)).fetchone() is None:
                raise Rejected("Target host denied")
            migration, next_epoch = opaque(), row['epoch'] + 1
            db.execute("UPDATE garden_routes SET epoch=?,state='frozen' WHERE garden=?", (next_epoch, row['garden']))
            db.execute("INSERT INTO route_migrations VALUES (?,?,?,?,?,'frozen')",
                       (migration, row['garden'], row['host'], target_host, next_epoch))
            self.fault('freeze')
            return {'migration_id': migration, 'epoch': next_epoch}

    def _migration(self, db, token, identifier):
        principal = self._authenticate(db, token, 'gardener')
        row = db.execute("SELECT m.* FROM route_migrations m JOIN gardens g ON g.id=m.garden WHERE m.id=? AND g.owner=?",
                         (self._identifier(identifier), principal)).fetchone()
        if row is None:
            raise Rejected("Migration denied")
        return row

    def commit_migration(self, token, migration_id):
        with self.connection(write=True) as db:
            row = self._migration(db, token, migration_id)
            if row['state'] != 'frozen':
                raise Rejected("Migration is not frozen")
            db.execute("UPDATE garden_routes SET host=?,state='pending' WHERE garden=? AND epoch=?",
                       (row['target'], row['garden'], row['epoch']))
            db.execute("UPDATE route_migrations SET state='pending' WHERE id=?", (row['id'],))
            self.fault('commit-migration')

    def acknowledge(self, token, migration_id, target_credential, epoch):
        with self.connection(write=True) as db:
            row = self._migration(db, token, migration_id)
            host = self._host(db, target_credential)
            if row['state'] != 'pending' or host != row['target'] or type(epoch) is not int or epoch != row['epoch']:
                raise Rejected("Migration acknowledgment denied")
            db.execute("UPDATE garden_routes SET state='active' WHERE garden=? AND epoch=?", (row['garden'], epoch))
            db.execute("UPDATE route_migrations SET state='active' WHERE id=?", (row['id'],))
            self.fault('acknowledge')

    def cancel_freeze(self, token, migration_id, source_credential):
        with self.connection(write=True) as db:
            row = self._migration(db, token, migration_id)
            host = self._host(db, source_credential)
            if row['state'] != 'frozen' or host != row['source']:
                raise Rejected("Source may resume only before migration commit")
            db.execute("UPDATE garden_routes SET state='active' WHERE garden=? AND epoch=?", (row['garden'], row['epoch']))
            db.execute("UPDATE route_migrations SET state='cancelled' WHERE id=?", (row['id'],))
            self.fault('cancel')
