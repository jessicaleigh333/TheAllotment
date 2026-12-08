"""Opt-in encrypted active JSON workspace; no implicit legacy discovery or network."""
import base64
import hashlib
import json
import os
from pathlib import Path
import re
import secrets

from . import backup
from .generations import GenerationStore

MAX_STATE = 32 * 1024 * 1024
PATH = re.compile(r"(?:profiles/index\.json|profiles/[0-9a-f]{32}/(?:market\.json|session\.json|avatar/appearance\.json|ground_cover/[A-Za-z0-9_-]{1,128}\.json))")

def encode(value):
    return json.dumps(value, sort_keys=True, separators=(',', ':')).encode()

def pack(value, garden, password):
    return base64.b64encode(backup.seal_bytes(encode(value), garden, password)).decode()

def unpack(value, garden, password):
    return json.loads(backup.open_bytes(base64.b64decode(value, validate=True), garden, password))

class WorkingStore:
    """All current state commits atomically in one authenticated ciphertext.

    Password and recovery secret wrap the same independently random master key.
    Recovery rotates that master key and rewrites current/previous ciphertext in
    one atomic container. This cannot revoke access to already copied backups.
    """
    def __init__(self, root, garden, password, *, recovery=None, create=False, fault=None):
        self.root = Path(root)
        self.garden = backup._garden_id(garden)
        backup._passphrase(password)
        self.password = password
        self.io = GenerationStore(root, garden, password, fault=fault)
        with self.io._lock():
            path = self.root / 'WORKING'
            if create:
                backup._passphrase(recovery)
                if password == recovery:
                    raise ValueError('Use independent unlock and recovery secrets')
                if path.exists() or any(p.name not in ('.lock','generations') for p in self.root.iterdir()):
                    raise ValueError('Creation requires an empty explicit working root')
                self.master = secrets.token_hex(32)
                self.container = self._container({}, 0, None, password, recovery)
                self.io._atomic(path, encode(self.container), 'working')
            self._open(password)

    def _open(self, password):
        raw = self.io._read(self.root / 'WORKING', MAX_STATE)
        c = json.loads(raw)
        if not isinstance(c, dict) or set(c) != {'version','garden_id','password','recovery','current','previous'} or type(c['version']) is not int or c['version'] != 1 or c['garden_id'] != self.garden:
            raise ValueError('Invalid encrypted workspace')
        key = unpack(c['password'], self.garden, password)
        if not isinstance(key, str) or not re.fullmatch('[0-9a-f]{64}',key):
            raise ValueError('Invalid wrapped master key')
        self.master = key
        self.recovered = False
        try:
            state = unpack(c['current'], self.garden, key)
            self._validate(state)
        except (ValueError, TypeError, KeyError):
            if c['previous'] is None:
                raise ValueError('No authenticated working generation')
            state = unpack(c['previous'], self.garden, key)
            self._validate(state)
            self.recovered = True
        self.container, self.state = c, state
        self.revision = state['revision']
        # Revision alone can repeat after recovering a corrupted current value
        # from previous. Fence stale live writers against the exact ciphertext
        # they opened, without claiming disk rollback resistance.
        self.container_digest = hashlib.sha256(raw).digest()

    @staticmethod
    def _validate(state):
        if not isinstance(state, dict) or set(state) != {'revision','files'} or type(state['revision']) is not int or not 0 <= state['revision'] < 2**53 or not isinstance(state['files'], dict) or len(state['files']) > 256:
            raise ValueError('Invalid working state')
        for path,value in state['files'].items():
            if not PATH.fullmatch(path) or not isinstance(value,str) or len(value.encode()) > 32_000_000:
                raise ValueError('Invalid working member')
            json.loads(value)

    def _container(self, files, revision, previous, password, recovery):
        return {'version':1,'garden_id':self.garden,'password':pack(self.master,self.garden,password),
                'recovery':pack(self.master,self.garden,recovery),
                'current':pack({'revision':revision,'files':files},self.garden,self.master),'previous':previous}

    def read(self, path):
        if not PATH.fullmatch(path): raise ValueError('Path outside encrypted workspace')
        return self.state['files'].get(path)

    def write_many(self, updates):
        if self.recovered:
            raise ValueError('Explicit previous-generation recovery required before writing')
        files = dict(self.state['files'])
        files.update(updates)
        next_state = {'revision':self.revision+1,'files':files}
        self._validate(next_state)
        with self.io._lock():
            original_revision = self.revision
            original_digest = self.container_digest
            self._open(self.password)
            if self.recovered or self.revision != original_revision or self.container_digest != original_digest:
                raise ValueError('Stale working writer; reopen before retry')
            c = dict(self.container)
            c['previous'] = c['current']
            c['current'] = pack(next_state,self.garden,self.master)
            raw = encode(c)
            if len(raw) > MAX_STATE: raise ValueError('Working state limit exceeded')
            self.io._atomic(self.root/'WORKING',raw,'working')
            self.container,self.state,self.revision = c,next_state,next_state['revision']
            self.container_digest = hashlib.sha256(raw).digest()
        return self.revision

    def restore_previous(self):
        """Explicit rollback of private gameplay only; never authoritative value."""
        with self.io._lock():
            original_digest = self.container_digest
            self._open(self.password)
            if self.container_digest != original_digest:
                raise ValueError('Stale working restorer; reopen before retry')
            if self.container['previous'] is None: raise ValueError('No previous generation')
            state = unpack(self.container['previous'],self.garden,self.master)
            self._validate(state)
            # Preserve increasing workspace revision even when restoring content.
            state['revision'] = self.revision+1
            self._validate(state)
            c = dict(self.container)
            c['current'] = pack(state,self.garden,self.master)
            c['previous'] = None
            self.io._atomic(self.root/'WORKING',encode(c),'working')
            self._open(self.password)

    @classmethod
    def recover_password(cls, root, garden, recovery, new_password, new_recovery):
        """Explicit offline recovery; no authority token/host-admin recovery backdoor."""
        backup._passphrase(new_password)
        backup._passphrase(new_recovery)
        if recovery == new_recovery:
            raise ValueError('Recovery requires a new independent recovery secret')
        if new_password == new_recovery:
            raise ValueError('Use independent unlock and recovery secrets')
        io = GenerationStore(root,garden,new_password)
        with io._lock():
            c = json.loads(io._read(Path(root)/'WORKING',MAX_STATE))
            if not isinstance(c, dict) or set(c) != {'version','garden_id','password','recovery','current','previous'} or c.get('garden_id') != garden or type(c.get('version')) is not int or c['version'] != 1:
                raise ValueError('Wrong workspace')
            oldmaster = unpack(c['recovery'],garden,recovery)
            try:
                current = unpack(c['current'],garden,oldmaster)
                cls._validate(current)
            except (ValueError, KeyError, TypeError):
                if c['previous'] is None: raise ValueError('No authenticated recovery generation')
                current = unpack(c['previous'],garden,oldmaster)
                cls._validate(current)
                current['revision'] += 1
                cls._validate(current)
                c['previous'] = None
            try:
                previous = unpack(c['previous'],garden,oldmaster) if c['previous'] else None
                if previous is not None: cls._validate(previous)
            except (ValueError, KeyError, TypeError):
                previous = None
            master = secrets.token_hex(32)
            c.update(password=pack(master,garden,new_password),recovery=pack(master,garden,new_recovery),
                     current=pack(current,garden,master),previous=pack(previous,garden,master) if previous else None)
            io._atomic(Path(root)/'WORKING',encode(c),'recovery')
        return cls(root,garden,new_password)

    def export_new(self, destination):
        """Free authenticated encrypted copy, never a plaintext extraction."""
        with self.io._lock():
            self._open(self.password)
            raw = self.io._read(self.root / 'WORKING', MAX_STATE)
            backup._publish_new(destination, raw)

    @classmethod
    def import_new(cls, source, new_root, garden, password):
        """Copy to a new root and authenticate before use; source is preserved."""
        import shutil
        target = Path(new_root)
        raw = backup._read_bounded(source, MAX_STATE)
        target.mkdir(mode=0o700, parents=False, exist_ok=False)
        try:
            helper = GenerationStore(target, garden, password)
            helper._atomic(target / 'WORKING', raw, 'import')
            return cls(target, garden, password)
        except BaseException:
            shutil.rmtree(target)
            raise
