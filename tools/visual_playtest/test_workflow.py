"""Gallery invariants; all generated image data here is fixture-only, never published."""
import argparse
import contextlib
import io
import json
from pathlib import Path
import tempfile
import unittest
from PIL import Image
from .__main__ import digest, dump, publish, validate


class GalleryTests(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root=Path(self.temp.name)
        self.destination=self.root/'gallery'

    def run_fixture(self,second=0):
        folder=self.root/f'run-{second}';folder.mkdir()
        shots=[]
        for index,name in enumerate(['title-screen','garden-courtyard','shop-plants','botanical-catalog','avatar-garden']):
            picture=Image.new('RGB',(1280,720),(index*30,90,120))
            picture.putpixel((0,0),(255,0,0))
            path=folder/(name+'.png');picture.save(path)
            shots.append(dict(id=name,file=path.name,title=name,access='test fixture',kind='fixture',notes='',width=1280,height=720,sha256=digest(path)))
        source=dict(commit='a'*40,branch='fixture',fingerprint='b'*64,dirty=False)
        value=dict(schema=1,isolated_saves=True,captured_at=f'2026-12-15T16:00:{second:02d}Z',game=source.copy(),workflow=source.copy(),game_version='0.2',version_origin='fixture label',engine='fixture',renderer='gl_compatibility',display='X11',adapter='fixture',display_kind='fixture',fixture_weather_utc='fixture',captures=shots,review=dict(status='pending'),unavailable=[],checks=[],diagnostics=[])
        dump(folder/'manifest.json',value)
        return folder

    def publish(self,folder):
        with contextlib.redirect_stdout(io.StringIO()):
            publish(argparse.Namespace(run=folder,review=None,destination=self.destination))

    def tree(self,folder):
        return {str(p.relative_to(folder)):digest(p) for p in folder.rglob('*') if p.is_file()}

    def test_second_publish_preserves_first_archive_and_replaces_complete_latest(self):
        first=self.run_fixture();self.publish(first)
        old=next((self.destination/'archive').glob('*/*/manifest.json')).parent
        before=self.tree(old)
        second=self.run_fixture(1);self.publish(second)
        self.assertEqual(self.tree(old),before)
        self.assertEqual(len(list((self.destination/'archive').glob('*/*/manifest.json'))),2)
        self.assertEqual(validate(self.destination/'latest')['captured_at'],'2026-12-15T16:00:01Z')

    def test_archive_cannot_be_overwritten(self):
        run=self.run_fixture();self.publish(run)
        before=self.tree(self.destination)
        with self.assertRaises(ValueError):self.publish(run)
        self.assertEqual(self.tree(self.destination),before)

    def test_invalid_capture_never_replaces_latest(self):
        self.publish(self.run_fixture())
        before=self.tree(self.destination)
        broken=self.run_fixture(1)
        (broken/'garden-courtyard.png').write_bytes(b'invalid')
        with self.assertRaises(Exception):self.publish(broken)
        self.assertEqual(self.tree(self.destination),before)

    def test_rejects_dirty_source_headless_missing_core_and_path_traversal(self):
        run=self.run_fixture();path=run/'manifest.json';original=json.loads(path.read_text())
        for alter in [lambda x:x['game'].update(dirty=True),lambda x:x.update(display='headless'),lambda x:x['captures'].pop(),lambda x:x['captures'][0].update(file='../private.png')]:
            value=json.loads(json.dumps(original));alter(value);dump(path,value)
            with self.assertRaises(ValueError):validate(run)

    def test_automatic_capture_does_not_claim_visual_review(self):
        run=self.run_fixture();self.publish(run)
        value=validate(self.destination/'latest')
        self.assertEqual(value['review']['status'],'pending')
        with self.assertRaises(ValueError):validate(self.destination/'latest',reviewed=True)

    def test_interrupted_publish_requires_inspection(self):
        run=self.run_fixture();self.destination.mkdir()
        (self.destination/'.latest-previous').mkdir()
        with self.assertRaises(ValueError):self.publish(run)
        self.assertFalse((self.destination/'archive').exists())

if __name__=='__main__':unittest.main()
