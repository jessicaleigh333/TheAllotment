"""Integrity, source isolation and permanent-ID publication regression tests."""
import argparse
import copy
import json
from pathlib import Path
import tempfile
import unittest
from PIL import Image
from . import inventory as inv
from . import __main__ as base

class InventoryTests(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory();self.root=Path(self.tmp.name)
        self.source=dict(commit='a'*40,branch='test',fingerprint='b'*64,dirty=False)
    def tearDown(self):self.tmp.cleanup()
    def run_fixture(self,name,key='AL-01-001',stamp='2026-12-16T10:00:00Z'):
        run=self.root/name;run.mkdir();row=next(r for r in inv.registry() if r['id']==key)
        file=row['category']+'/'+key+'.png';(run/file).parent.mkdir()
        image=Image.new('RGB',(1920,1080),'#bbaa88');image.putpixel((0,0),(0,0,0));image.save(run/file)
        shot=dict(row,file=file,width=1920,height=1080,sha256=base.digest(run/file),game=self.source,workflow=self.source,captured_at=stamp,review={'status':'pending'},notes='')
        m=dict(schema=2,isolated_saves=True,project_copy=True,display='X11',renderer='gl_compatibility',engine='test fixture',adapter='test fixture',display_kind='test fixture',game=self.source,workflow=self.source,captured_at=stamp,captures=[shot])
        base.dump(run/'manifest.json',m);return run
    def publish(self,run,merge=False):
        inv.publish(argparse.Namespace(runs=[run],destination=self.root/'docs',review=None,merge=merge))
    def test_registry_stable_ids_and_missing_rows_have_no_capture_scenario(self):
        rows=inv.registry();self.assertGreater(len(rows),200)
        self.assertEqual(len({r['id'] for r in rows}),len(rows))
        self.assertEqual(next(r for r in rows if r['id']=='AL-02-090')['status'],'missing')
    def test_partial_refresh_retains_original_provenance_and_archive(self):
        first=self.run_fixture('first');self.publish(first)
        second=self.run_fixture('second','AL-01-002','2026-12-17T11:00:00Z');self.publish(second,True)
        data=inv.validate(self.root/'docs/latest')
        self.assertEqual(len(data['captures']),2)
        self.assertLessEqual(data['captured_at'],data['finished_at'])
        self.assertEqual(len(data['sources']),1)
        self.assertEqual(data['captures'][0]['captured_at'],'2026-12-16T10:00:00Z')
        self.assertEqual(len(list((self.root/'docs/archive').glob('*/*/manifest.json'))),2)
        with self.assertRaisesRegex(ValueError,'Immutable'):self.publish(second,True)
    def test_invalid_input_cannot_replace_latest(self):
        first=self.run_fixture('first');self.publish(first)
        prior=(self.root/'docs/latest/manifest.json').read_bytes()
        bad=self.run_fixture('bad',stamp='2026-12-18T11:00:00Z')
        data=json.loads((bad/'manifest.json').read_text());data['captures'][0]['game']['dirty']=True;base.dump(bad/'manifest.json',data)
        with self.assertRaisesRegex(ValueError,'Source'):self.publish(bad,True)
        self.assertEqual((self.root/'docs/latest/manifest.json').read_bytes(),prior)
    def test_path_traversal_duplicate_and_pixel_tampering_rejected(self):
        run=self.run_fixture('first');original=json.loads((run/'manifest.json').read_text())
        for mutate in [lambda m:m['captures'][0].update(file='../secret.png'),lambda m:m['captures'].append(copy.deepcopy(m['captures'][0])),lambda m:m['captures'][0].update(sha256='0'*64)]:
            data=copy.deepcopy(original);mutate(data);base.dump(run/'manifest.json',data)
            with self.assertRaises(ValueError):inv.validate(run)
    def test_native_larger_image_and_dimension_mismatch(self):
        run=self.run_fixture('larger','AL-01-066')
        data=json.loads((run/'manifest.json').read_text());shot=data['captures'][0]
        picture=Image.new('RGB',(1920,1440),'#bbaa88');picture.putpixel((0,0),(0,0,0));picture.save(run/shot['file'])
        shot.update(width=1920,height=1440,sha256=base.digest(run/shot['file']))
        base.dump(run/'manifest.json',data);self.assertEqual(inv.validate(run)['captures'][0]['height'],1440)
        shot['height']=1080;base.dump(run/'manifest.json',data)
        with self.assertRaisesRegex(ValueError,'dimensions'):inv.validate(run)
    def test_index_discloses_missing_and_image_specific_source(self):
        run=self.run_fixture('first');self.publish(run)
        index=(self.root/'docs/latest/VISUAL_REVIEW_INDEX.md').read_text()
        self.assertIn('AL-02-090',index);self.assertIn('No screenshot',index)
        self.assertIn('a'*40,index);self.assertIn('2026-12-16T10:00:00Z',index)
        self.assertFalse((self.root/'docs/latest/02-environment/AL-02-090.png').exists())
        self.assertEqual(base.validate(self.root/'docs/latest')['schema'],2)
if __name__=='__main__':unittest.main()
