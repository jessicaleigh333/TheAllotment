"""Permanent-ID visual inventory. Uses actual graphics and a disposable project copy."""
from __future__ import annotations
import argparse
from datetime import datetime, timezone
import json
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import time
import os
from . import __main__ as base

REGISTRY=Path(__file__).with_name('inventory_registry.json')
ID=re.compile(r'^AL-(0[1-7])-([0-9]{3})$')
NO_IMAGE={'missing','partial','not in game','outside game'}

def registry():
    entries=json.loads(REGISTRY.read_text())['entries']
    seen=set()
    for row in entries:
        if not ID.fullmatch(row['id']) or row['id'] in seen or not row['category'].startswith(row['id'][3:5]+'-'):
            raise ValueError('Invalid permanent inventory ID/category')
        seen.add(row['id'])
    return entries

def capture(args):
    rows=[r for r in registry() if r['source']==args.source and r['status'] not in NO_IMAGE]
    # New revision-specific groups are explicit so older playable sources still audit.
    if not args.ids and not args.groups:rows=[r for r in rows if not r.get('opt_in',False)]
    if args.ids:
        requested=set(args.ids.split(','))
        if requested-set(r['id'] for r in rows): raise ValueError('Unknown/non-capturable ID for chosen source: '+str(requested-set(r['id'] for r in rows)))
        rows=[r for r in rows if r['id'] in requested]
    if args.groups: rows=[r for r in rows if r['group'] in args.groups.split(',')]
    if not rows: raise ValueError('No capture scenarios selected.')
    repo=args.game_repo.resolve(); project_path='distribution/launcher' if args.source=='launcher' else base.PROJECT; original=repo/project_path; out=args.out.resolve()
    if out.exists() and any(out.iterdir()): raise ValueError('Use a new/empty run directory.')
    out.mkdir(parents=True,exist_ok=True)
    before=base.source(repo,[project_path]); workflow=base.source(base.ROOT,['tools/visual_playtest','.github/workflows/visual-playtest.yml'])
    if args.branch_label:
        ref='refs/remotes/origin/'+args.branch_label
        if base.git(repo,'rev-parse','--verify',ref)!=before['commit']:raise ValueError('Branch label does not match the checked-out commit.')
        before['branch']=args.branch_label
    started=datetime.now(timezone.utc).isoformat().replace('+00:00','Z')
    with tempfile.TemporaryDirectory(prefix='inventory-',dir=out.parent) as tmp:
        temp=Path(tmp); project=temp/'project'
        driver=temp/'driver'
        shutil.copytree(Path(__file__).parent,driver,ignore=shutil.ignore_patterns('__pycache__'))
        if base.source(base.ROOT,['tools/visual_playtest','.github/workflows/visual-playtest.yml'])!=workflow:raise RuntimeError('Capture tooling changed while freezing driver snapshot.')
        # Creator saves exercise the real res:// writer, but only inside this copy.
        shutil.copytree(original,project,ignore=shutil.ignore_patterns('.godot','.git','*.tmp','core.*'))
        git_env={k:v for k,v in os.environ.items() if not k.startswith('GIT_')}
        subprocess.run(['git','-C',str(temp),'init','--quiet'],env=git_env,check=True)
        catalog=project/'data/items/catalog.authored.v1.json'
        if catalog.exists():subprocess.run(['git','-C',str(temp),'add','--','project/data/items/catalog.authored.v1.json'],env=git_env,check=True)
        env=dict(os.environ,ALLOTMENT_VISUAL_ISOLATED='1',LIBGL_ALWAYS_SOFTWARE='1',LP_NUM_THREADS='2')
        for name in ('DATA','CONFIG','CACHE'):
            folder=temp/name.lower();folder.mkdir();env[f'XDG_{name}_HOME']=str(folder)
        job=out/'job.json';base.dump(job,{'entries':rows,'source':args.source})
        imported=subprocess.run(['godot','--headless','--path',str(project),'--editor','--import','--quit'],env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=240)
        if imported.returncode or 'SCRIPT ERROR' in imported.stdout: raise RuntimeError('Import failed: '+imported.stdout[-5000:])
        with base.graphics(env,max(r.get('resolution',[1920,1080])[0] for r in rows),max(r.get('resolution',[1920,1080])[1] for r in rows)) as (display_env,display_kind):
            with (out/'render.log').open('w') as log:
                proc=subprocess.Popen(['godot','--path',str(project),'--rendering-method','gl_compatibility','--audio-driver','Dummy','--resolution','1920x1080','--script',str(driver/('launcher_inventory.gd' if args.source=='launcher' else 'inventory.gd')),'--',str(out),str(job)],env=display_env,stdout=log,stderr=subprocess.STDOUT)
                deadline=time.monotonic()+args.timeout
                try:
                    while proc.poll() is None:
                        output=(out/'render.log').read_text()
                        if any(t in output for t in ('SCRIPT ERROR','SHADER ERROR','Shader compilation failed')) or time.monotonic()>deadline:
                            proc.terminate();break
                        time.sleep(.25)
                    proc.wait(timeout=10)
                finally:
                    if proc.poll() is None: proc.kill();proc.wait()
        output=(out/'render.log').read_text()
        if any(r['id']=='AL-06-007' for r in rows) and not subprocess.check_output(['git','-C',str(temp),'diff','--name-only'],env=git_env,text=True).strip():raise RuntimeError('Creator did not change the isolated tracked catalog.')
        if proc.returncode or 'PASS actual visual inventory' not in output or 'SCRIPT ERROR' in output:
            raise RuntimeError('Inventory render failed; no publication.\n'+output[-6000:])
    after=base.source(repo,[project_path]); after['branch']=before['branch']
    if after!=before: raise RuntimeError('Original game source changed during audit.')
    runtime=json.loads((out/'runtime.json').read_text())
    expected={r['id'] for r in rows}; actual={s['id'] for s in runtime['captures']}
    if actual!=expected: raise ValueError('Incomplete capture: '+str(expected-actual))
    for shot in runtime['captures']:
        row=next(r for r in rows if r['id']==shot['id'])
        file=f'{row["category"]}/{row["id"]}.png'; (out/file).parent.mkdir(exist_ok=True)
        (out/shot['file']).rename(out/file)
        dimensions=base.png(out/file)
        if dimensions!=tuple(row.get('resolution',[1920,1080])):raise ValueError('Capture resolution differs from permanent scenario.')
        shot.update(row,file=file,width=dimensions[0],height=dimensions[1],sha256=base.digest(out/file),game=before,workflow=workflow,captured_at=shot.get('captured_at',started),game_version='1.0.0' if args.source=='launcher' else '0.2 (application name label)',review={'status':'pending'})
    manifest=dict(schema=2,captured_at=started,game=before,workflow=workflow,game_version='1.0.0' if args.source=='launcher' else '0.2 (application label)',isolated_saves=True,project_copy=True,display_kind=display_kind,**runtime)
    manifest['diagnostics']=[line.strip() for line in output.splitlines() if line.startswith(('ERROR:','WARNING:'))]
    manifest['finished_at']=datetime.now(timezone.utc).isoformat().replace('+00:00','Z')
    base.dump(out/'manifest.json',manifest)
    validate(out,allow_dirty=True)
    print(f'PASS inventory: {len(actual)} original Full HD PNGs; source unchanged; {out}',flush=True)

def validate(folder,allow_dirty=False):
    folder=Path(folder);m=json.loads((folder/'manifest.json').read_text())
    if m.get('schema')!=2 or not m.get('isolated_saves') or (not m.get('project_copy') and m.get('source_protection')!='read-only smoke; original before/after fingerprint verified') or m.get('display')=='headless' or m.get('renderer')!='gl_compatibility': raise ValueError('Expected isolated actual-rendered inventory.')
    rows={r['id']:r for r in registry()};seen=set()
    for s in m['captures']:
        key=s['id'];r=rows.get(key)
        if not r or key in seen or s['file']!=r['category']+'/'+key+'.png': raise ValueError('Invalid inventory identity/path.')
        seen.add(key)
        for kind in ('game','workflow'):
            if not base.SHA.fullmatch(s[kind]['commit']) or (s[kind]['dirty'] and not allow_dirty): raise ValueError('Source not committed/clean.')
        datetime.fromisoformat(s['captured_at'].replace('Z','+00:00'))
        dimensions=base.png(folder/s['file'])
        if dimensions!=(s['width'],s['height']) or dimensions[0]<1920 or dimensions[1]<1080:raise ValueError('Invalid Full HD-or-higher capture dimensions.')
        if base.digest(folder/s['file'])!=s['sha256']:raise ValueError('Inventory PNG hash mismatch.')
    return m

def documents(m):
    shots={s['id']:s for s in m['captures']}
    lines=['# The Allotment — visual review inventory','',f'Published capture assembly: **{m["captured_at"]}**. {len(shots)} actual **1920 × 1080 or higher** PNGs. Each row retains its own source branch, full commit, capture date and review status; partial refreshes do not relabel old images.','', 'Use permanent IDs in revision requests. Numbered categories and IDs never change; missing features have reserved IDs and no fabricated PNG. Screens are actual game viewports exported without resizing/retouching. Test saves and the project copy are disposable. Mature plants, money, camera, lighting and weather are explicit fixtures; a screenshot alone does not establish end-to-end acceptance.','',f'Godot {m["engine"]} · {m["renderer"]} · {m["adapter"]} · {m["display_kind"]}. Garden label: v0.2, not a formal release version; standalone launcher: v1.0.0.','', f'[Manifest / per-image hashes](manifest.json) · [Workflow](https://github.com/jessicaleigh333/TheAllotment/blob/{m["workflow"]["commit"]}/docs/screenshots/README.md) · Archives are preserved alongside latest in docs/screenshots/archive','']
    for category in dict.fromkeys(r['category'] for r in registry()):
        lines += ['## '+category,'','| ID | Filename | Screen / purpose | Access | Implementation | Known issues / fixture scope | Source / version / captured UTC |','| --- | --- | --- | --- | --- | --- | --- |']
        for r in registry():
            if r['category']!=category: continue
            s=shots.get(r['id']); label=f'[{r["id"]}]({s["file"]})' if s else r['id']
            state=r['status'] if s or r['status'] in NO_IMAGE else 'not captured on this revision'
            notes=r['known_issues']
            if s:
                notes += (' '+s.get('notes','')).rstrip()
                provenance=f'`{s["game"]["branch"]}`<br>[`{s["game"]["commit"]}`](https://github.com/jessicaleigh333/TheAllotment/commit/{s["game"]["commit"]})<br>{s["captured_at"]}<br>Version: {s.get("game_version","unspecified")}<br>Resolution: {s["width"]} × {s["height"]}<br>Review: {s["review"]["status"]}'
            else: provenance='No screenshot'
            def cell(v):return str(v).replace('|','/').replace('\n',' ')
            lines.append('| '+' | '.join(map(cell,[label,'`'+s['file']+'`' if s else '—',r['title']+' — '+r['purpose'],r['access'],state,notes,provenance]))+' |')
    lines += ['','## Observed audit findings','']+[('- '+v) for v in m.get('findings',[])]
    return '\n'.join(lines)+'\n'

def publish(args):
    runs=[p.resolve() for p in args.runs]; incoming=[validate(p) for p in runs]
    dest=args.destination.resolve(); dest.mkdir(parents=True,exist_ok=True)
    review=json.loads(args.review.read_text()) if args.review else {'status':'pending','findings':[]}
    if review.get('status') not in ('pending','reviewed') or (review.get('status')=='reviewed' and not review.get('reviewer')):raise ValueError('Invalid review metadata.')
    shots={};origins={};m={};incoming_ids=set()
    latest=dest/'latest'
    if args.merge and (latest/'manifest.json').exists():
        old=json.loads((latest/'manifest.json').read_text())
        if old.get('schema')==2:
            validate(latest);m=old
            for s in old['captures']:shots[s['id']]=s;origins[s['id']]=latest
    observations=list(m.get('observations',[]))
    finished_times=[m['finished_at']] if m.get('finished_at') else []
    for run,data in zip(runs,incoming):
        observations.append({'game':data['game'],'captured_at':data['captured_at'],'checks':data.get('checks',[]),'diagnostics':data.get('diagnostics',[])})
        finished_times.append(data.get('finished_at',data['captured_at']))
        m=dict(data)
        for s in data['captures']:
            if s['id'] in incoming_ids:raise ValueError('Duplicate incoming screenshot ID; select one capture run per ID.')
            incoming_ids.add(s['id'])
            s['review']={key:review[key] for key in ('status','reviewer','method') if key in review}
            if review.get('issues_by_id',{}).get(s['id']):s['notes']=s.get('notes','')+' '+review['issues_by_id'][s['id']]
            shots[s['id']]=s;origins[s['id']]=run
    # Assembly timestamp is the newest actual capture, not time of publication.
    m['captured_at']=max(s['captured_at'] for s in shots.values())
    m['finished_at']=max(finished_times+[m['captured_at']],key=lambda v:datetime.fromisoformat(v.replace('Z','+00:00')))
    m['assembled_at']=datetime.now(timezone.utc).isoformat().replace('+00:00','Z')
    m['metadata_scope']='Per-image game/workflow/date fields are authoritative; top-level game/workflow identify the final input run in this mixed-source assembly.'
    unique_sources={}
    for shot in shots.values():
        key=(shot['source'],shot['game']['commit'],shot['game']['fingerprint'])
        unique_sources[key]={'component':shot['source'],'game_version':shot.get('game_version','unspecified'),**shot['game']}
    m['sources']=list(unique_sources.values())
    m['observations']=observations
    m['captures']=sorted(shots.values(),key=lambda s:s['id']);m['findings']=review.get('findings',[])
    m['review']=review
    stamp=datetime.fromisoformat(m['captured_at'].replace('Z','+00:00')).astimezone(timezone.utc)
    archive=dest/'archive'/stamp.strftime('%Y-%m-%d/%H%M%S-inventory')
    if archive.exists():raise ValueError('Immutable inventory archive exists.')
    backup=dest/'.latest-previous'
    if backup.exists():raise ValueError('Inspect interrupted prior publication.')
    with tempfile.TemporaryDirectory(prefix='.inventory-publish-',dir=dest.parent) as tmp:
        bundle=Path(tmp)/'bundle';bundle.mkdir()
        for key,s in shots.items():
            target=bundle/s['file'];target.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(origins[key]/s['file'],target)
        base.dump(bundle/'manifest.json',m)
        index=documents(m);(bundle/'VISUAL_REVIEW_INDEX.md').write_text(index)
        (bundle/'README.md').write_text('# Actual visual gameplay inventory\n\n[Open permanent-ID visual review index](VISUAL_REVIEW_INDEX.md) · [Metadata](manifest.json)\n\n'+str(len(shots))+' actual Full HD screenshots. Source branch, commit, capture time, implementation status and access are recorded individually. Some screenshots are from a separately identified estate development branch.\n')
        (bundle/'GALLERY.md').write_text('# Visual gallery\n\n'+''.join(f'## {s["id"]} — {s["title"]}\n\n{s["access"]}\n\n![{s["id"]}]({s["file"]})\n\n' for s in m['captures']))
        validate(bundle)
        archive.parent.mkdir(parents=True,exist_ok=True);shutil.copytree(bundle,archive)
        if latest.exists():latest.rename(backup)
        try:shutil.copytree(bundle,latest)
        except BaseException:
            if latest.exists():shutil.rmtree(latest)
            if backup.exists():backup.rename(latest)
            raise
        if backup.exists():shutil.rmtree(backup)
    paths=sorted((dest/'archive').glob('*/*/manifest.json'),reverse=True)
    (dest/'archive/README.md').write_text('# Immutable screenshot archives\n\n'+''.join(f'- [{p.parent.relative_to(dest/"archive")}]({p.parent.relative_to(dest/"archive")}/README.md)\n' for p in paths))
    print(f'PASS published inventory: {len(shots)} screenshots; {archive}')

SMOKE_IDS={
    'title-screen':'AL-01-001','profile-menu':'AL-01-006','garden-courtyard':'AL-02-004',
    'gardens-overview':'AL-02-001','garden-01':'AL-02-005','greenhouse-exterior':'AL-02-010',
    'greenhouse-interior':'AL-02-011','avatar-garden':'AL-02-012','shop-plants':'AL-04-003',
    'shop-seeds':'AL-04-007','botanical-catalog':'AL-05-005','backpack-harvest':'AL-04-018',
    'item-creator':'AL-06-001','workshop':'AL-04-021','weather-panel':'AL-07-005',
    'rain-wind':'AL-02-013','night-garden':'AL-02-007','help-guide':'AL-05-001',
    'garden-diary':'AL-05-004','settings':'AL-07-001','world-map':'AL-07-010',
    'garden-editor':'AL-03-040','avatar-workshop':'AL-01-040','atrium-study':'AL-06-042'}

def refresh_smoke(args):
    # Reuse the existing tested smoke renderer; preserve its narrower fixture notes.
    m=base.validate(args.run);out=args.out
    if out.exists() and any(out.iterdir()):raise ValueError('Use empty conversion output.')
    out.mkdir(parents=True,exist_ok=True);rows={r['id']:r for r in registry()};shots=[]
    for old in m['captures']:
        key='AL-01-054' if old['id']=='avatar-workshop' and old.get('kind')=='beta' else SMOKE_IDS[old['id']]
        row=rows[key];file=row['category']+'/'+key+'.png'
        (out/file).parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(args.run/old['file'],out/file)
        shot=dict(old);shot.update(row,id=key,file=file,game=m['game'],workflow=m['workflow'],captured_at=old.get('captured_at',m['captured_at']),game_version=m['game_version'],review={'status':'pending'});shots.append(shot)
    # The legacy smoke driver never presses official Save; it runs original source
    # with isolated XDG directories. Distinguish that from copied-project full audits.
    m.update(schema=2,project_copy=False,source_protection='read-only smoke; original before/after fingerprint verified',captures=shots,scope='automated smoke subset')
    base.dump(out/'manifest.json',m);validate(out)

def main():
    parser=argparse.ArgumentParser(description=__doc__);sub=parser.add_subparsers(dest='command',required=True)
    p=sub.add_parser('capture');p.add_argument('--game-repo',type=Path,required=True);p.add_argument('--source',choices=['primary','estate','launcher'],default='primary');p.add_argument('--branch-label');p.add_argument('--out',type=Path,required=True);p.add_argument('--ids');p.add_argument('--groups');p.add_argument('--timeout',type=int,default=1800);p.set_defaults(func=capture)
    p=sub.add_parser('publish');p.add_argument('runs',type=Path,nargs='+');p.add_argument('--merge',action='store_true');p.add_argument('--review',type=Path);p.add_argument('--destination',type=Path,default=base.ROOT/'docs/screenshots');p.set_defaults(func=publish)
    p=sub.add_parser('refresh-smoke');p.add_argument('run',type=Path);p.add_argument('--out',type=Path,required=True);p.set_defaults(func=refresh_smoke)
    p=sub.add_parser('check');p.add_argument('folder',type=Path);p.set_defaults(func=lambda a: print('PASS inventory integrity:',len(validate(a.folder)['captures'])))
    args=parser.parse_args();args.func(args)
if __name__=='__main__':main()
