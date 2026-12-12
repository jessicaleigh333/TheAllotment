"""Additive, research-only botanical intake. No network fetches or gameplay writes.

Principal instances are trusted server authentication results, never request data.
The service preserves source research, observations and every publication revision.
"""
from __future__ import annotations

from contextlib import contextmanager
from dataclasses import dataclass
from datetime import datetime, timezone
import ipaddress
import math
from pathlib import Path
import re
import secrets
import sqlite3
import time
from urllib.parse import urlsplit

from .foundation import canonical, digest, open_database, strict_json


class Rejected(ValueError):
    """Request denied; transaction has not changed published state."""


CONTRIBUTOR_TYPES = frozenset(('human_gardener','botanist','university','research_organization',
    'independent_researcher','authorized_ai','automated_research'))
PARTICIPATION_TYPES = frozenset(('human','collaborative','autonomous_ai'))
CLASSIFICATIONS = frozenset(('scientifically_verified','expert_reviewed','practitioner_guidance',
    'community_observed','ai_estimated','simulation_derived','disputed','unknown'))
SUBMISSION_TYPES = frozenset(('new_species','new_cultivar','correction','missing_data','reference',
    'practitioner_guidance','observation','photograph','experiment','procedural_parameters','simulation_improvement'))
FIELDS = frozenset(('observed_height_m','observation','practitioner_guidance','reference','growth_height_m',
    'toxicity','edibility','procedural_parameters','simulation_improvement','missing_field','photograph',
    'experiment','observed_duration_days','scientific_name','synonym'))
INSTRUCTION = re.compile(r'ignore\s+(all\s+)?(previous|prior)|system\s*prompt|execute\s+(code|command)|<script|javascript:|reveal\s+(secret|credential)', re.I)
SAFETY = re.compile(r'\b(edib(?:le|ility)|toxic(?:ity)?|poison|safe\s+to\s+(eat|consume)|medicinal|dosage)\b',re.I)


@dataclass(frozen=True)
class Principal:
    id: str
    contributor_type: str
    participation_type: str
    scopes: frozenset[str]
    human_review: bool = False

    def __post_init__(self):
        if not isinstance(self.id,str) or not 1 <= len(self.id) <= 160:
            raise Rejected('Trusted identity required')
        if self.contributor_type not in CONTRIBUTOR_TYPES or self.participation_type not in PARTICIPATION_TYPES:
            raise Rejected('Unknown identity type')
        object.__setattr__(self,'scopes',frozenset(self.scopes))
        if type(self.human_review) is not bool:
            raise Rejected('Human-review authorization must be a trusted boolean')
        if self.human_review and (self.contributor_type in ('authorized_ai','automated_research') or self.participation_type == 'autonomous_ai'):
            raise Rejected('AI cannot be a human reviewer')


def require(principal,scope):
    if not isinstance(principal,Principal) or scope not in principal.scopes:
        raise Rejected('Permission denied')


def text(value,limit=2000,*,empty=False):
    if not isinstance(value,str) or len(value)>limit or (not empty and not value.strip()) or '\x00' in value:
        raise Rejected('Invalid bounded text')
    return value


def reference(ref):
    if not isinstance(ref,dict) or set(ref)-{'url','title','excerpt'} or set(ref)!={'url','title','excerpt'}:
        raise Rejected('References require url, title and claim-specific excerpt')
    url=text(ref['url'],2000)
    try:
        parsed=urlsplit(url)
        if parsed.scheme!='https' or not parsed.hostname or parsed.username or parsed.password or parsed.fragment or parsed.port not in (None,443):
            raise Rejected('Reference must be a public HTTPS URL')
        host=parsed.hostname.lower()
        if '.' not in host or host.endswith(('.localhost','.local','.internal')) or host=='localhost':
            raise Rejected('Local references denied')
        try:
            address=ipaddress.ip_address(host)
        except ValueError:
            address=None
        if address is not None and not address.is_global:
            raise Rejected('Private references denied')
    except (ValueError,TypeError) as exc:
        raise Rejected('Invalid reference URL') from exc
    return {'url':url,'title':text(ref['title'],500),'excerpt':text(ref['excerpt'],4000),
            'credibility':'unverified','claim_support':'not_independently_checked'}


class Exchange:
    def __init__(self,path,foundation_database,*,before_publish=None,clock=None):
        self.path=str(Path(path).resolve())
        self.foundation_database=str(Path(foundation_database).resolve())
        if self.path==self.foundation_database or (Path(self.path).exists() and Path(self.path).samefile(self.foundation_database)):
            raise Rejected('Exchange must not write the botanical foundation database')
        self.before_publish=before_publish
        self.clock=clock or time.time
        with self.connection(write=True) as db:
            tables={r[0] for r in db.execute("SELECT name FROM sqlite_master WHERE type='table'")}
            expected={'exchange_meta','exchange_plant','exchange_record','exchange_name','submission','field_assertion','review_event'}
            if tables:
                marker=db.execute("SELECT value FROM exchange_meta WHERE key='service'").fetchone() if 'exchange_meta' in tables else None
                if tables!=expected or marker is None or marker[0]!='botanical_exchange_v1':
                    raise Rejected('Refusing an unrelated database')
            # Execute complete SQL statements without executescript's implicit COMMIT,
            # so schema, identity snapshot and field provenance publish together.
            statement=''
            for line in Path(__file__).with_name('exchange_schema.sql').read_text().splitlines(keepends=True):
                statement+=line
                if sqlite3.complete_statement(statement):
                    db.execute(statement)
                    statement=''
            if statement.strip(): raise Rejected('Incomplete Exchange schema')
            with open_database(self.foundation_database) as source:
                source_hash=digest(canonical({'input_hash':source.execute("SELECT value FROM metadata WHERE key='input_hash'").fetchone()[0], 'record_revisions':[list(r) for r in source.execute('SELECT record_key,revision FROM source_record ORDER BY record_key')]}))
                existing=db.execute("SELECT value FROM exchange_meta WHERE key='foundation_hash'").fetchone()
                if existing:
                    if existing[0]!=source_hash:
                        raise Rejected('Foundation changed: reviewed rebase adapter required')
                    return
                db.execute("INSERT INTO exchange_meta VALUES('service','botanical_exchange_v1')")
                db.execute("INSERT INTO exchange_meta VALUES('version','0')")
                db.execute("INSERT INTO exchange_meta VALUES('foundation_hash',?)",(source_hash,))
                db.executemany('INSERT INTO exchange_plant VALUES(?,?)',source.execute('SELECT plant_id,registry_json FROM plant'))
                db.executemany('INSERT INTO exchange_record VALUES(?,?,?,?)',source.execute('SELECT record_key,plant_id,revision,source_path FROM source_record'))
                for pid,registry in source.execute('SELECT plant_id,registry_json FROM plant'):
                    obj=strict_json(registry)
                    name=obj.get('scientific_name')
                    if isinstance(name,str) and name.strip():
                        db.execute('INSERT OR IGNORE INTO exchange_name VALUES(?,?)',(pid,name.strip().casefold()))
                for pid,label in source.execute("SELECT plant_id,label FROM identity_assertion WHERE pointer IN ('/scientific_name','/identity/scientific_name','/scientific_name_or_cultivar','/identity/scientific_name_or_cultivar')"):
                    db.execute('INSERT OR IGNORE INTO exchange_name VALUES(?,?)',(pid,label.strip().casefold()))
                for key,pid,revision,path,pointer,value in source.execute('''SELECT r.record_key,r.plant_id,r.revision,r.source_path,f.pointer,f.value_json
                        FROM field_value f JOIN source_record r USING(record_key) ORDER BY r.record_key,f.pointer'''):
                    aid='legacy-'+digest(key+'#'+pointer)
                    source_data={'source_path':path,'pointer':pointer,'source_revision':revision,'foundation_hash':source_hash}
                    db.execute('''INSERT INTO field_assertion VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)''',
                        (aid,pid,key,pointer,value,None,'{}','[]',None,None,None,None,None,'unknown','legacy_unverified',None,None,0,'[]',canonical(source_data),'record_lead_not_field_verified'))

    @contextmanager
    def connection(self,*,write=False):
        db=sqlite3.connect(self.path,timeout=10,isolation_level=None)
        db.row_factory=sqlite3.Row
        db.execute('PRAGMA foreign_keys=ON')
        db.execute('PRAGMA synchronous=FULL')
        try:
            if write: db.execute('BEGIN IMMEDIATE')
            yield db
            if write: db.commit()
        except BaseException:
            if write: db.rollback()
            raise
        finally:
            db.close()

    def now(self):
        return datetime.fromtimestamp(self.clock(),timezone.utc).isoformat().replace('+00:00','Z')

    @staticmethod
    def version(db):
        return int(db.execute("SELECT value FROM exchange_meta WHERE key='version'").fetchone()[0])

    def normalize(self,db,raw):
        try:
            if not isinstance(raw,str) or len(raw.encode('utf-8'))>131072:
                raise Rejected('Submission must be UTF-8 JSON at most 128 KiB')
            obj=strict_json(raw)
            canonical(obj).encode('utf-8')
        except (ValueError,TypeError,RecursionError,UnicodeError) as exc:
            raise Rejected('Invalid strict JSON') from exc
        if not isinstance(obj,dict) or set(obj)-{'schema_version','submission_type','plant_id','scientific_name','record_key','claims'}:
            raise Rejected('Unsupported submission fields')
        if type(obj.get('schema_version')) is not int or obj['schema_version']!=1 or not isinstance(obj.get('submission_type'),str) or obj['submission_type'] not in SUBMISSION_TYPES:
            raise Rejected('Unsupported submission schema or type')
        pid=text(obj.get('plant_id'),160)
        if not re.fullmatch(r'[a-zA-Z0-9][a-zA-Z0-9_.:-]*',pid): raise Rejected('Invalid stable plant ID')
        known=db.execute('SELECT 1 FROM exchange_plant WHERE plant_id=?',(pid,)).fetchone() is not None
        reasons=[]
        if not known: reasons.append('unresolved_identity')
        key=obj.get('record_key')
        if key is not None:
            row=db.execute('SELECT plant_id FROM exchange_record WHERE record_key=?',(text(key,2000),)).fetchone()
            if row is None or row[0]!=pid: raise Rejected('Record does not belong to the plant')
        scientific=obj.get('scientific_name')
        if scientific is not None:
            text(scientific,300)
            if not db.execute('SELECT 1 FROM exchange_name WHERE plant_id=? AND label=?',(pid,scientific.strip().casefold())).fetchone():
                reasons.append('name_or_synonym_requires_identity_review')
        claims=obj.get('claims')
        if not isinstance(claims,list) or not 1<=len(claims)<=20: raise Rejected('One to twenty claims required')
        normalized=[]
        for claim in claims:
            if not isinstance(claim,dict) or set(claim)-{'field','value','units','context','references'} or not {'field','value'}<=set(claim):
                raise Rejected('Unsupported claim shape')
            field=claim['field']
            if not isinstance(field,str) or field not in FIELDS: raise Rejected('Unknown or unrelated botanical field')
            value=claim['value']; units=claim.get('units'); context=claim.get('context',{}); refs=claim.get('references',[])
            if not isinstance(context,dict) or set(context)-{'geography','environment','observed_at','cultivar','methodology','simulation_version','botanical_version','domain'}:
                raise Rejected('Unsupported environmental context')
            context={k:text(v,2000) for k,v in context.items()}
            if context.get('domain') not in (None,'real_world','simulation'):
                raise Rejected('Context domain must be real_world or simulation')
            if field in ('observed_height_m','observed_duration_days','observation') and context.get('domain')!='real_world': reasons.append('real_world_observation_not_established')
            if context.get('domain')=='simulation' and not {'simulation_version','botanical_version'}<=set(context):
                raise Rejected('Simulation and botanical versions required for virtual results')
            if 'observed_at' in context:
                try:
                    observed=datetime.fromisoformat(context['observed_at'].replace('Z','+00:00'))
                    if observed.tzinfo is None: observed=observed.replace(tzinfo=timezone.utc)
                    if observed.timestamp()>self.clock(): reasons.append('future_observation_requires_review')
                except ValueError as exc: raise Rejected('Invalid observation date') from exc
            if not isinstance(refs,list) or len(refs)>20: raise Rejected('Invalid references')
            refs=[reference(r) for r in refs]
            if units is not None and not isinstance(units,str): raise Rejected('Invalid measurement unit')
            if field in ('observed_height_m','growth_height_m','observed_duration_days'):
                if type(value) not in (int,float) or abs(value)>1_000_000_000 or (isinstance(value,float) and not math.isfinite(value)): raise Rejected('Finite numeric measurement required')
                units=units or ('days' if field=='observed_duration_days' else 'm')
                conversions={'days':1,'hours':1/24} if field=='observed_duration_days' else {'m':1,'cm':.01,'mm':.001}
                if units not in conversions: raise Rejected('Incompatible units')
                value=round(value*conversions[units],10)
                units='days' if field=='observed_duration_days' else 'm'
                if not 0<=value<=(365000 if units=='days' else 150): raise Rejected('Implausible measurement; specialized review adapter required')
            else:
                if units is not None: raise Rejected('Units not defined for this field')
                if field in ('procedural_parameters','simulation_improvement','experiment','missing_field'):
                    if not isinstance(value,(str,dict,list)): raise Rejected('Structured proposal required')
                    if len(canonical(value))>16000: raise Rejected('Proposal too large')
                else: text(value,8000)
            if INSTRUCTION.search(canonical(claim)): reasons.append('untrusted_instruction_content')
            if SAFETY.search(canonical(claim)) or field in ('toxicity','edibility','growth_height_m','procedural_parameters','simulation_improvement','scientific_name','synonym'):
                reasons.append('consequential_change_requires_human_review')
            if not refs: reasons.append('missing_claim_evidence')
            if field in ('observation','observed_height_m','observed_duration_days') and not {'geography','environment','observed_at'}<=set(context):
                reasons.append('incomplete_observation_context')
            if field not in ('reference','observed_height_m') or obj['submission_type'] not in ('reference','observation'):
                reasons.append('additional_review_required')
            if obj['submission_type']=='experiment' or context.get('domain')=='simulation':
                reasons.append('simulation_results_not_real_world_verification')
            # Each contextual measurement is an observation. Conflicting values in an
            # identical context are retained and must be reviewed, never overwritten.
            for prior in db.execute('SELECT value_json,context_json FROM field_assertion WHERE plant_id=? AND field=?',(pid,field)):
                if strict_json(prior['context_json'])==context and strict_json(prior['value_json'])!=value:
                    reasons.append('conflicting_evidence')
            normalized.append({'field':field,'value':value,'units':units,'context':context,'references':refs})
        if len({canonical(c) for c in normalized})!=len(normalized): raise Rejected('Repeated claim')
        result={'schema_version':1,'submission_type':obj['submission_type'],'plant_id':pid,'record_key':key,
                'scientific_name':scientific,'claims':normalized}
        return result,sorted(set(reasons))

    def summary(self,db,row):
        return {'submission_id':row['submission_id'],'status':row['status'],'version':self.version(db),
                'reasons':strict_json(row['reasons_json']),'duplicate_of':row['duplicate_of']}

    def submit(self,principal,raw_json,operation_key):
        require(principal,'botanical:submit');text(operation_key,160)
        with self.connection(write=True) as db:
            try:
                request_hash=digest(raw_json) if isinstance(raw_json,str) else None
            except UnicodeError as exc:
                raise Rejected('Submission must be valid UTF-8') from exc
            prior=db.execute('SELECT * FROM submission WHERE principal_id=? AND operation_key=?',(principal.id,operation_key)).fetchone()
            if prior:
                if prior['request_hash']!=request_hash: raise Rejected('Operation key already used with different content')
                return self.summary(db,prior)
            normalized,reasons=self.normalize(db,raw_json)
            if db.execute('SELECT count(*) FROM submission WHERE principal_id=? AND created_seconds>?',(principal.id,self.clock()-3600)).fetchone()[0]>=30:
                raise Rejected('Submission rate limit reached')
            fingerprint=digest(canonical({'plant_id':normalized['plant_id'],'record_key':normalized['record_key'],
                'submission_type':normalized['submission_type'],
                'scientific_name':normalized['scientific_name'].strip().casefold() if normalized['scientific_name'] else None,
                'claims':sorted(normalized['claims'],key=canonical)}))
            duplicate=db.execute('SELECT submission_id FROM submission WHERE fingerprint=? AND status!=\'duplicate\' ORDER BY created_seconds LIMIT 1',(fingerprint,)).fetchone()
            sid=secrets.token_hex(16);status='duplicate' if duplicate else 'queued'
            if duplicate: reasons=sorted(set(reasons+['duplicate_submission']))
            db.execute('INSERT INTO submission VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?)',
                (sid,principal.id,principal.contributor_type,principal.participation_type,operation_key,request_hash,fingerprint,
                 raw_json,canonical(normalized),self.now(),self.clock(),status,canonical(reasons),duplicate[0] if duplicate else None))
            if not reasons:
                # Auto approval is publication of an attributed observation or lead,
                # never scientific verification or a new numerical simulation rule.
                classification='ai_estimated' if principal.contributor_type in ('authorized_ai','automated_research') or principal.participation_type=='autonomous_ai' else 'community_observed'
                self._publish(db,sid,'automatic-policy-v1',classification,'Low-risk attributed addition; sources unverified',automatic=True)
            return self.summary(db,db.execute('SELECT * FROM submission WHERE submission_id=?',(sid,)).fetchone())

    def _publish(self,db,sid,reviewer,classification,reason,*,automatic=False):
        row=db.execute('SELECT * FROM submission WHERE submission_id=?',(sid,)).fetchone()
        obj=strict_json(row['normalized_json'])
        if not db.execute('SELECT 1 FROM exchange_plant WHERE plant_id=?',(obj['plant_id'],)).fetchone():
            raise Rejected('Identity migration requires a separately reviewed adapter')
        if 'name_or_synonym_requires_identity_review' in strict_json(row['reasons_json']):
            raise Rejected('Name or synonym needs a reviewed identity adapter')
        version=self.version(db)+1
        for index,claim in enumerate(obj['claims']):
            previous=[r[0] for r in db.execute('SELECT assertion_id FROM field_assertion WHERE plant_id=? AND field=? AND context_json=? ORDER BY version,assertion_id',
                (obj['plant_id'],claim['field'],canonical(claim['context'])))]
            aid=digest(sid+':'+str(index))
            db.execute('INSERT INTO field_assertion VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)',
                (aid,obj['plant_id'],obj['record_key'],claim['field'],canonical(claim['value']),claim['units'],canonical(claim['context']),canonical(claim['references']),
                 row['principal_id'],row['contributor_type'],row['participation_type'],row['created_at'],None if automatic else self.now(),classification,
                 'published_observation' if automatic else 'human_reviewed',reviewer,sid,version,canonical(previous),'{}',
                 'unverified_reference_lead' if automatic else 'reviewer_attested_claim_support'))
        db.execute("UPDATE submission SET status='published' WHERE submission_id=?",(sid,))
        db.execute("UPDATE exchange_meta SET value=? WHERE key='version'",(str(version),))
        db.execute('INSERT INTO review_event VALUES(?,?,?,?,?,?,?,?)',(secrets.token_hex(16),sid,reviewer,'published',reason,classification,self.now(),version))
        if self.before_publish: self.before_publish()

    def queue(self,principal):
        require(principal,'botanical:review')
        with self.connection() as db:
            return [{**self.summary(db,row),'normalized':strict_json(row['normalized_json']),
                     'contributor_id':row['principal_id'],'contributor_type':row['contributor_type'],'participation_type':row['participation_type']}
                    for row in db.execute("SELECT * FROM submission WHERE status='queued' ORDER BY created_seconds,submission_id")]

    def review(self,principal,submission_id,decision,reason,expected_version,classification='expert_reviewed'):
        require(principal,'botanical:review');text(reason,4000);text(submission_id,160)
        if not principal.human_review: raise Rejected('Authorized human review required')
        if not isinstance(classification,str) or classification not in CLASSIFICATIONS: raise Rejected('Unknown confidence classification')
        if decision=='approved' and classification in ('expert_reviewed','scientifically_verified') and principal.contributor_type!='botanist':
            raise Rejected('Expert classification requires an authorized expert')
        if decision=='approved' and classification=='scientifically_verified':
            raise Rejected('Scientific verification awaits an independently verified evidence registry adapter')
        if decision not in ('approved','rejected'): raise Rejected('Unsupported review decision')
        with self.connection(write=True) as db:
            if type(expected_version) is not int or expected_version!=self.version(db): raise Rejected('Publication version changed; review current evidence again')
            row=db.execute('SELECT * FROM submission WHERE submission_id=?',(submission_id,)).fetchone()
            if row is None or row['status']!='queued': raise Rejected('Submission is not pending review')
            if row['principal_id']==principal.id: raise Rejected('Contributors cannot review themselves')
            if decision=='approved':
                require(principal,'botanical:publish')
                obj=strict_json(row['normalized_json'])
                if classification in ('scientifically_verified','expert_reviewed') and any(not c['references'] for c in obj['claims']):
                    raise Rejected('Claim-specific supporting evidence required')
                if any(c['context'].get('domain')=='simulation' for c in obj['claims']) and classification!='simulation_derived':
                    raise Rejected('Virtual results must retain simulation-derived classification')
                self._publish(db,submission_id,principal.id,classification,reason)
            else:
                db.execute("UPDATE submission SET status='rejected' WHERE submission_id=?",(submission_id,))
                db.execute('INSERT INTO review_event VALUES(?,?,?,?,?,?,?,?)',(secrets.token_hex(16),submission_id,principal.id,decision,reason,None,self.now(),self.version(db)))
            return self.summary(db,db.execute('SELECT * FROM submission WHERE submission_id=?',(submission_id,)).fetchone())

    def get_submission(self,principal,submission_id):
        if not isinstance(principal,Principal): raise Rejected('Permission denied')
        with self.connection() as db:
            row=db.execute('SELECT * FROM submission WHERE submission_id=?',(submission_id,)).fetchone()
            if row is None or (row['principal_id']!=principal.id and 'botanical:review' not in principal.scopes): raise Rejected('Submission unavailable')
            return {**self.summary(db,row),'raw_json':row['raw_json'],'normalized':strict_json(row['normalized_json']),
                    'history':[dict(r) for r in db.execute('SELECT * FROM review_event WHERE submission_id=? ORDER BY at,event_id',(submission_id,))]}

    @staticmethod
    def _assertion(row):
        obj=dict(row)
        for key in ('value','context','references','previous','source'):
            obj[key]=strict_json(obj.pop(key+'_json'))
        return obj

    def published(self,since=0,*,include_legacy=True):
        if type(since) is not int or since<0: raise Rejected('Invalid version cursor')
        with self.connection() as db:
            db.execute('BEGIN')
            version=self.version(db)
            if since>version: raise Rejected('Unknown future version')
            condition=('version>=0' if include_legacy else 'version>0') if since==0 else 'version>?'
            args=() if since==0 else (since,)
            return {'schema_version':1,'version':version,
                'assertions':[self._assertion(r) for r in db.execute('SELECT * FROM field_assertion WHERE '+condition+' ORDER BY version,assertion_id',args)],
                'history':[dict(r) for r in db.execute("SELECT * FROM review_event WHERE decision='published' AND ("+condition+') ORDER BY version,event_id',args)]}
