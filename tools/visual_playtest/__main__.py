"""Capture actual Godot screens with isolated saves; publish immutable dated galleries."""
from __future__ import annotations
import argparse
from contextlib import contextmanager
from datetime import datetime, timezone
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import time
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
PROJECT = 'the-allotment-garden-world-v-02'
SLUG = re.compile(r'^[a-z0-9]+(?:-[a-z0-9]+)*$')
SHA = re.compile(r'^[a-f0-9]{40}$')
SCHEMA = 1


def git(repo, *args):
    return subprocess.check_output(['git', '-C', str(repo), *args], text=True).strip()


def digest(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def source(repo, paths):
    files = git(repo, 'ls-files', '-z', '--', *paths).split('\0')
    hasher = hashlib.sha256()
    for name in sorted(filter(None, files)):
        path = repo / name
        if path.is_file():
            hasher.update(name.encode() + b'\0' + bytes.fromhex(digest(path)))
    dirty = bool(git(repo, 'status', '--porcelain', '--untracked-files=no', '--', *paths))
    # Include untracked source, but exclude engine-generated sidecars for tracked files.
    tracked = set(files)
    for name in filter(None, git(repo, 'ls-files', '--others', '--exclude-standard', '-z', '--', *paths).split('\0')):
        if any(name.endswith(suffix) and name[:-len(suffix)] in tracked for suffix in ('.import', '.uid')):
            continue
        dirty = True
        path = repo / name
        if path.is_file(): hasher.update(name.encode() + b'\0' + bytes.fromhex(digest(path)))
    return {'commit': git(repo, 'rev-parse', 'HEAD'),
            'branch': git(repo, 'branch', '--show-current') or os.environ.get('GITHUB_HEAD_REF') or os.environ.get('GITHUB_REF_NAME') or '(detached)',
            'fingerprint': hasher.hexdigest(), 'dirty': dirty}


def dump(path, value):
    Path(path).write_text(json.dumps(value, ensure_ascii=False, indent=2) + '\n')


@contextmanager
def graphics(env, width, height):
    if env.get('DISPLAY'):
        yield env, 'existing X11 display'
        return
    # Prefer an ephemeral Xvfb. Existing Cloud images may instead ship Xorg/dummy.
    binary = shutil.which('Xvfb')
    xorg = shutil.which('Xorg') or ('/usr/lib/xorg/Xorg' if Path('/usr/lib/xorg/Xorg').is_file() else None)
    if not binary and not xorg:
        raise RuntimeError('Need an existing DISPLAY, Xvfb, or Xorg with the dummy video driver. No headless screenshot substitution is allowed.')
    with tempfile.TemporaryDirectory(prefix='allotment-display-') as temporary:
        base = Path(temporary)
        # Avoid common managed-desktop display numbers. Never stop an existing server.
        number = next((n for n in range(171, 220) if not Path(f'/tmp/.X11-unix/X{n}').exists() and not Path(f'/tmp/.X{n}-lock').exists()), None)
        if number is None: raise RuntimeError('No free private X11 display.')
        command = [binary, f':{number}', '-screen', '0', f'{width}x{height}x24', '-nolisten', 'tcp'] if binary else [xorg, f':{number}', '-config', str(base/'display.conf'), '-logfile', str(base/'xorg.log'), '-noreset', '-nolisten', 'tcp']
        if not binary:
            (base/'display.conf').write_text('''Section "ServerFlags"
 Option "AutoAddDevices" "false"
 Option "AutoEnableDevices" "false"
EndSection
Section "Device"
 Identifier "CaptureDummy"
 Driver "dummy"
 VideoRam 256000
EndSection
Section "Monitor"
 Identifier "CaptureMonitor"
 HorizSync 20.0-200.0
 VertRefresh 30.0-120.0
EndSection
Section "Screen"
 Identifier "CaptureScreen"
 Device "CaptureDummy"
 Monitor "CaptureMonitor"
 DefaultDepth 24
 SubSection "Display"
  Depth 24
  Virtual %d %d
 EndSubSection
EndSection
''' % (width, height))
        with (base/'server.log').open('w') as log:
            server = subprocess.Popen(command, stdout=log, stderr=subprocess.STDOUT)
            try:
                for _ in range(100):
                    if server.poll() is not None: raise RuntimeError('Private X11 server failed: '+(base/'server.log').read_text()[-1500:])
                    if Path(f'/tmp/.X11-unix/X{number}').exists(): break
                    time.sleep(.1)
                else: raise RuntimeError('Private X11 server did not become ready.')
                yield dict(env, DISPLAY=f':{number}'), 'private Xvfb' if binary else 'private Xorg/dummy'
            finally:
                server.terminate()
                try: server.wait(timeout=10)
                except subprocess.TimeoutExpired:
                    server.kill(); server.wait()


def png(path, width=None, height=None):
    with Image.open(path) as picture:
        if picture.format != 'PNG': raise ValueError(f'Not a PNG: {path}')
        picture.verify()
    with Image.open(path) as picture:
        if width is not None and picture.size != (width, height): raise ValueError(f'Wrong dimensions: {path}')
        if all(low == high for low, high in picture.convert('RGB').getextrema()): raise ValueError(f'Blank capture: {path}')
        return picture.size


def capture(args):
    repo = args.game_repo.resolve()
    project = repo/PROJECT
    out = args.out.resolve()
    if out.exists() and any(out.iterdir()): raise ValueError('Capture output must be new/empty; older runs are never overwritten.')
    out.mkdir(parents=True, exist_ok=True)
    before = source(repo, [PROJECT])
    workflow = source(ROOT, ['tools/visual_playtest', '.github/workflows/visual-playtest.yml'])
    started = datetime.now(timezone.utc)
    game_text = (project/'project.godot').read_text()
    label = re.search(r'config/name="([^"]+)"', game_text).group(1)
    version = re.search(r'config/version="([^"]+)"', game_text)
    label_version = re.search(r'\bv(\d+(?:\.\d+)+)', label)
    version_value = version.group(1) if version else (label_version.group(1) if label_version else 'unspecified')
    with tempfile.TemporaryDirectory(prefix='allotment-visual-user-') as temporary:
        base = Path(temporary)
        env = dict(os.environ, ALLOTMENT_VISUAL_ISOLATED='1')
        env.setdefault('LIBGL_ALWAYS_SOFTWARE', '1')
        for name in ('DATA', 'CONFIG', 'CACHE'):
            folder = base/name.lower(); folder.mkdir(); env[f'XDG_{name}_HOME'] = str(folder)
        imported = subprocess.run(['godot','--headless','--path',str(project),'--editor','--import','--quit'],env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=180)
        if imported.returncode or 'SCRIPT ERROR' in imported.stdout: raise RuntimeError('Godot import failed:\n'+imported.stdout[-3000:])
        with graphics(env, args.width, args.height) as (display_env, display_kind):
            print(f'RENDER {before["commit"][:12]} at {args.width}×{args.height} using {display_kind}', flush=True)
            with (out/'render.log').open('w') as log:
                process = subprocess.Popen(['godot','--path',str(project),'--rendering-method','gl_compatibility','--audio-driver','Dummy','--resolution',f'{args.width}x{args.height}','--script',str(ROOT/'tools/visual_playtest/scenes.gd'),'--',str(out)],env=display_env,stdout=log,stderr=subprocess.STDOUT)
                try:
                    deadline=time.monotonic()+300
                    while process.poll() is None:
                        output=(out/'render.log').read_text()
                        if any(token in output for token in ('SCRIPT ERROR','SHADER ERROR','Shader compilation failed')) or time.monotonic()>deadline:
                            process.terminate()
                            break
                        time.sleep(.25)
                    process.wait(timeout=10)
                finally:
                    if process.poll() is None: process.kill(); process.wait()
        output=(out/'render.log').read_text()
        if process.returncode or any(token in output for token in ('SCRIPT ERROR','SHADER ERROR','Shader compilation failed')) or 'PASS actual visual playtest' not in output:
            raise RuntimeError('Actual rendering failed; no gallery published.\n'+output[-4000:])
    after = source(repo, [PROJECT])
    if before != after: raise RuntimeError('Game source changed during capture; no gallery published.')
    runtime = json.loads((out/'runtime.json').read_text())
    if runtime['display']=='headless' or runtime['renderer']!='gl_compatibility': raise ValueError('Expected an actual Compatibility render.')
    for shot in runtime['captures']:
        png(out/shot['file'], args.width, args.height)
        shot['sha256'] = digest(out/shot['file'])
    # Keep public diagnostics free of machine-specific absolute paths and startup banners.
    diagnostics = [line.strip() for line in output.splitlines() if line.startswith(('WARNING:','ERROR:'))]
    manifest = dict(schema=SCHEMA,captured_at=started.isoformat().replace('+00:00','Z'),finished_at=datetime.now(timezone.utc).isoformat().replace('+00:00','Z'),game=before,workflow=workflow,game_name=label,game_version=version_value,version_origin='application/config/version' if version else 'application name label; not a release version',display_kind=display_kind,isolated_saves=True,diagnostics=diagnostics,review={'status':'pending'},**runtime)
    dump(out/'manifest.json',manifest)
    print(f'PASS {len(runtime["captures"])} real screenshots staged in {out}; review before publishing',flush=True)


def validate(folder, reviewed=False):
    manifest = json.loads((folder/'manifest.json').read_text())
    if manifest.get('schema') == 2:
        from .inventory import validate as validate_inventory
        return validate_inventory(folder)
    if manifest.get('schema') != SCHEMA or not manifest.get('isolated_saves'): raise ValueError('Unsupported or non-isolated capture.')
    for kind in ('game','workflow'):
        if not SHA.fullmatch(manifest[kind]['commit']): raise ValueError('Invalid commit provenance.')
        if manifest[kind]['dirty']: raise ValueError('Commit capture/game source first; dirty captures cannot be published.')
    if manifest.get('display')=='headless' or manifest.get('renderer')!='gl_compatibility': raise ValueError('Not an actual Compatibility capture.')
    datetime.fromisoformat(manifest['captured_at'].replace('Z','+00:00'))
    if reviewed and manifest.get('review',{}).get('status')!='reviewed': raise ValueError('Visual review is required before durable publication.')
    seen = set()
    for shot in manifest['captures']:
        if not SLUG.fullmatch(shot['id']) or shot['file']!=shot['id']+'.png' or shot['id'] in seen: raise ValueError('Invalid/duplicate screenshot path.')
        seen.add(shot['id'])
        if not (1280<=shot['width']<=3840 and 720<=shot['height']<=2160): raise ValueError('Invalid native screenshot resolution.')
        png(folder/shot['file'],shot['width'],shot['height'])
        if digest(folder/shot['file'])!=shot['sha256']: raise ValueError('Screenshot hash mismatch.')
    if not {'title-screen','garden-courtyard','shop-plants','botanical-catalog','avatar-garden'}.issubset(seen): raise ValueError('Incomplete core capture set.')
    return manifest


def markdown(manifest):
    game = manifest['game']; commit = game['commit']
    lines = ['# Actual game screenshots','',f'Captured **{manifest["captured_at"]}** · game **{manifest["game_version"]}** ({manifest["version_origin"]})',f'Game branch: `{game["branch"]}` · commit [`{commit}`](https://github.com/jessicaleigh333/TheAllotment/commit/{commit})',f'Godot **{manifest["engine"]}** · {manifest["renderer"]} · {manifest["adapter"]} · {manifest["display_kind"]}', '', 'Actual rendered viewports, with disposable fictional saves. Fixture weather is fixed at '+manifest['fixture_weather_utc']+'; lighting/cameras and fixture ages are explicit per image. These are not owner saves or evidence that every preview is reachable from normal navigation.', '', '[Machine-readable metadata](manifest.json) · [Full gallery](GALLERY.md) · [Workflow and retrieval instructions](https://github.com/jessicaleigh333/TheAllotment/blob/'+manifest['workflow']['commit']+'/docs/screenshots/README.md)', '', '| Screen | Access / scope | Resolution |', '| --- | --- | --- |']
    gallery = ['# Actual game gallery','',f'Capture: {manifest["captured_at"]} · game commit `{commit}`','']
    for shot in manifest['captures']:
        lines.append(f'| [{shot["title"]}]({shot["file"]}) | {shot["access"]} · **{shot["kind"]}** | {shot["width"]}×{shot["height"]} |')
        gallery += [f'## {shot["title"]}', '', shot['access']+' · **'+shot['kind']+'**', shot['notes'], '', f'![{shot["title"]}]({shot["file"]})','']
    lines += ['', '## Rendering and access findings','', '**Visual review: '+manifest['review']['status']+'**. Final owner art approval is separate.', '']
    for item in manifest['diagnostics']: lines.append('- Renderer diagnostic: '+item)
    for item in manifest['unavailable']: lines.append('- **'+item['id']+'**: '+item['reason'])
    for item in manifest['review'].get('findings',[]): lines.append('- '+item)
    lines += ['', '## Automated observations','']+[('- '+item) for item in manifest['checks']]
    return '\n'.join(lines)+'\n','\n'.join(gallery)+'\n'


def publish(args):
    run = args.run.resolve()
    manifest = validate(run)
    review = json.loads(args.review.read_text()) if args.review else {'status':'pending','reviewer':None,'findings':[]}
    if review.get('status') not in ['reviewed','pending'] or (review.get('status')=='reviewed' and not review.get('reviewer')) or not isinstance(review.get('findings'),list): raise ValueError('Invalid visual review metadata.')
    manifest['review'] = review
    # Archive IDs contain only validated UTC date/time and commit characters.
    stamp = datetime.fromisoformat(manifest['captured_at'].replace('Z','+00:00')).astimezone(timezone.utc)
    archive_id = stamp.strftime('%Y-%m-%d/%H%M%S')+'-'+manifest['game']['commit'][:12]
    destination = args.destination.resolve()
    destination.mkdir(parents=True,exist_ok=True)
    archive = destination/'archive'/archive_id
    if (destination/'.latest-previous').exists(): raise ValueError('Prior interrupted publish requires inspection; .latest-previous exists.')
    if archive.exists(): raise ValueError('Immutable archive already exists; choose a new capture run.')
    # Build and verify the complete bundle before touching latest or creating archive.
    with tempfile.TemporaryDirectory(prefix='.visual-publish-',dir=destination.parent) as temporary:
        bundle = Path(temporary)/'bundle'; bundle.mkdir()
        for shot in manifest['captures']: shutil.copyfile(run/shot['file'],bundle/shot['file'])
        dump(bundle/'manifest.json',manifest)
        readme,gallery = markdown(manifest)
        (bundle/'README.md').write_text(readme)
        (bundle/'GALLERY.md').write_text(gallery)
        validate(bundle)
        archive.parent.mkdir(parents=True,exist_ok=True)
        shutil.copytree(bundle,archive)
        latest = destination/'latest'
        backup = destination/'.latest-previous'
        if backup.exists(): raise ValueError('A prior interrupted publish needs inspection: .latest-previous exists.')
        if latest.exists(): latest.rename(backup)
        try: shutil.copytree(bundle,latest)
        except BaseException:
            if latest.exists(): shutil.rmtree(latest)
            if backup.exists(): backup.rename(latest)
            raise
        if backup.exists(): shutil.rmtree(backup)
    archives = sorted((destination/'archive').glob('*/*/manifest.json'),reverse=True)
    index = ['# Screenshot archive','','Every capture is retained; latest is a copy of the newest published run.','']
    for path in archives:
        value=json.loads(path.read_text());relative=path.parent.relative_to(destination/'archive')
        index.append(f'- [{value["captured_at"]} · {value["game"]["branch"]} · {value["game"]["commit"][:12]}]({relative}/README.md)')
    (destination/'archive'/'README.md').write_text('\n'.join(index)+'\n')
    print(f'PASS published {len(manifest["captures"])} actual screenshots; archive={archive_id}')


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    commands=parser.add_subparsers(dest='command',required=True)
    command=commands.add_parser('capture')
    command.add_argument('--game-repo',type=Path,default=ROOT)
    command.add_argument('--out',type=Path,required=True)
    command.add_argument('--width',type=int,default=1920)
    command.add_argument('--height',type=int,default=1080)
    command.set_defaults(func=capture)
    command=commands.add_parser('publish')
    command.add_argument('run',type=Path)
    command.add_argument('--review',type=Path)
    command.add_argument('--destination',type=Path,default=ROOT/'docs/screenshots')
    command.set_defaults(func=publish)
    command=commands.add_parser('check')
    command.add_argument('folder',type=Path)
    command.set_defaults(func=lambda args: print('PASS gallery integrity:',len(validate(args.folder)['captures']),'screenshots'))
    args=parser.parse_args()
    if args.command=='capture' and not (1280<=args.width<=3840 and 720<=args.height<=2160): parser.error('Use a native capture size between 1280×720 and 3840×2160.')
    args.func(args)


if __name__=='__main__': main()
