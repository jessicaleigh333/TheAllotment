import base64
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path
import sqlite3
import tempfile
import unittest
from unittest.mock import patch

from distribution.tools.publish_release import init_key, sign
from .updates import KnowledgeCache, package, verify


class UpdateTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.private, self.public = self.root / 'private.pem', self.root / 'public.pem'
        init_key(self.private, self.public)
        self.cache = KnowledgeCache(self.root / 'cache.sqlite', self.public.read_bytes())

    def projection(self, version, *ids):
        return {'schema_version': 1, 'version': version,
                'assertions': [{'assertion_id': i, 'plant_id': 'apple', 'classification': 'community_observed',
                                'field': 'observation', 'value': '<script>inert</script>'} for i in ids]}

    def pack(self, version, *ids, base=None):
        return package(self.projection(version, *ids), self.private, base_version=base)

    def test_snapshot_delta_offline_rollback_and_save_sentinel(self):
        sentinel = self.root / 'garden-save.json'
        sentinel.write_bytes(b'unchanged plant IDs, ages and procedural parameters')
        self.cache.install(self.pack(1, 'a'))
        self.cache.install(self.pack(2, 'b', base=1))
        self.assertEqual({r['assertion_id'] for r in self.cache.read()['assertions']}, {'a', 'b'})
        # Reopen with no server/network; knowledge remains available.
        reopened = KnowledgeCache(self.root / 'cache.sqlite', self.public.read_bytes())
        self.assertEqual(reopened.read()['version'], 2)
        reopened.rollback(expected_version=2)
        self.assertEqual(reopened.read()['version'], 1)
        with self.assertRaises(ValueError):
            reopened.install(self.pack(2, 'b', base=1))
        reopened.install(self.pack(3, 'a', 'b', 'c'))
        self.assertEqual({r['assertion_id'] for r in reopened.read()['assertions']}, {'a', 'b', 'c'})
        self.assertEqual(sentinel.read_bytes(), b'unchanged plant IDs, ages and procedural parameters')

    def test_bad_signatures_hashes_schema_purpose_and_wrong_key(self):
        raw = self.pack(1, 'a')
        envelope = json.loads(raw)
        payload = json.loads(base64.b64decode(envelope['payload']))
        envelope['payload'] = base64.b64encode(b'{}').decode()
        with self.assertRaises(ValueError):
            self.cache.install(json.dumps(envelope).encode())
        for field, bad in [('purpose', 'financial-ledger'), ('schema_version', 2),
                           ('content_sha256', 'bad'), ('base_version', 5), ('version', True)]:
            with self.subTest(field=field), self.assertRaises(ValueError):
                self.cache.install(sign({**payload, field: bad}, self.private))
        other_private, other_public = self.root / 'other.pem', self.root / 'other.pub'
        init_key(other_private, other_public)
        with self.assertRaises(ValueError):
            verify(raw, other_public.read_bytes())
        self.assertIsNone(self.cache.read()['version'])

    def test_base_replay_changed_assertion_and_failed_activation(self):
        raw = self.pack(1, 'a')
        self.cache.install(raw)
        self.assertEqual(self.cache.install(raw), 1)
        for bad in (self.pack(1, 'b'), self.pack(3, 'b', base=2)):
            with self.assertRaises(ValueError):
                self.cache.install(bad)
        projection = self.projection(2, 'a')
        projection['assertions'][0]['value'] = 'changed'
        with self.assertRaises(ValueError):
            self.cache.install(package(projection, self.private, base_version=1))
        def fail():
            raise OSError('fault before activation')
        with self.assertRaises(OSError):
            self.cache.install(self.pack(2, 'b', base=1), before_activate=fail)
        self.assertEqual(self.cache.read()['version'], 1)
        self.cache.install(self.pack(2, 'b', base=1))

    def test_concurrent_install_and_stale_rollback(self):
        self.cache.install(self.pack(1, 'a'))
        raw = self.pack(2, 'b', base=1)
        with ThreadPoolExecutor(max_workers=2) as pool:
            self.assertEqual(list(pool.map(lambda _: self.cache.install(raw), range(2))), [2, 2])
        self.cache.rollback(expected_version=2)
        with self.assertRaises(ValueError):
            self.cache.rollback(expected_version=2)

    def test_unrelated_database_and_malformed_input(self):
        path = self.root / 'ledger.sqlite'
        with sqlite3.connect(path) as db:
            db.execute('CREATE TABLE ledger(id TEXT)')
        with self.assertRaises(ValueError):
            KnowledgeCache(path, self.public.read_bytes())
        for raw in (b'{"payload":1,"payload":2}', b'{"payload":"?","signature":"!"}', b'[]'):
            with self.assertRaises((ValueError, TypeError)):
                self.cache.install(raw)
        with self.assertRaises(ValueError):
            self.cache.install(self.pack(1, 'duplicate', 'duplicate'))

    def test_corrupt_offline_cache_wrong_pin_and_snapshot_mutation(self):
        self.cache.install(self.pack(1, 'a'))
        mutated = self.projection(2, 'a')
        mutated['assertions'][0]['value'] = 'forged previous value'
        with self.assertRaises(ValueError):
            self.cache.install(package(mutated, self.private))
        with self.assertRaises(ValueError):
            self.cache.install(self.pack(2, 'b'))
        self.cache.install(self.pack(2, 'a', 'b'))
        with sqlite3.connect(self.cache.path) as db:
            db.execute("UPDATE botanical_cache_generation SET records_json='[]' WHERE version=1")
        with self.assertRaises(ValueError):
            self.cache.rollback(expected_version=2)
        with sqlite3.connect(self.cache.path) as db:
            db.execute("UPDATE botanical_cache_generation SET records_json='[]' WHERE version=2")
        with self.assertRaises(ValueError):
            self.cache.read()
        init_key(self.root / 'wrong.pem', self.root / 'wrong.pub')
        wrong = KnowledgeCache(self.cache.path, (self.root / 'wrong.pub').read_bytes())
        with self.assertRaises(ValueError):
            wrong.read()
        with sqlite3.connect(self.cache.path) as db:
            db.execute('CREATE TABLE ledger(id TEXT)')
        with self.assertRaises(ValueError):
            KnowledgeCache(self.cache.path, self.public.read_bytes())

    def test_delta_chain_bound_preserves_read_and_snapshot_recovery(self):
        with patch('tools.botanical.updates.MAX_CHAIN', 3):
            self.cache.install(self.pack(1, 'a'))
            self.cache.install(self.pack(2, 'b', base=1))
            self.cache.install(self.pack(3, 'c', base=2))
            with self.assertRaises(ValueError):
                self.cache.install(self.pack(4, 'd', base=3))
            self.assertEqual(self.cache.read()['version'], 3)
            self.cache.install(self.pack(4, 'a', 'b', 'c', 'd'))
            self.assertEqual(self.cache.read()['version'], 4)


if __name__ == '__main__':
    unittest.main()
