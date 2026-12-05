"""Disposable fictional coordinator acceptance; no real identity or saves."""
import concurrent.futures
import shutil
import tempfile
import unittest
from pathlib import Path
from .enrollment import EnrollmentAuthority
from .service import Rejected

class EnrollmentTests(unittest.TestCase):
 def setUp(self):
  self.temp=tempfile.TemporaryDirectory();self.addCleanup(self.temp.cleanup)
  self.path=Path(self.temp.name)/'authority.sqlite3';self.now=1000
  self.a=EnrollmentAuthority(self.path,clock=lambda:self.now)
  self.h=self.a.register_host();self.target=self.a.register_host()
  self.owner=self.a.bootstrap_owner(self.h['host_credential'])
 def participant(self):
  recipient=self.a.create_recipient()
  invite=self.a.invite(self.owner['credential'],recipient['principal_id'],self.h['host_id'],ttl=10)
  return recipient,invite
 def accept(self,r,i):return self.a.accept(r['credential'],i['invitation'],self.h['host_credential'])
 def transfer(self,token=None,host=None,epoch=1,key='operation'):
  return self.a.transfer(token or self.owner['credential'],self.other['garden_id'],1,key,host_credential=host or self.h['host_credential'],epoch=epoch)
 def test_owner_plus_eight_and_capacity_rollback(self):
  gardens=[self.owner]
  for _ in range(8):r,i=self.participant();gardens.append(self.accept(r,i))
  r,i=self.participant()
  with self.assertRaises(Rejected):self.accept(r,i)
  self.assertEqual(9,len({g['garden_id'] for g in gardens}))
  with self.a.connection() as db:
   self.assertEqual(9,db.execute('SELECT count(*) FROM starter_grants').fetchone()[0])
   self.assertEqual(0,db.execute('SELECT consumed FROM invitations WHERE id=?',(i['invitation_id'],)).fetchone()[0])
 def test_expiry_binding_replay_and_revocation(self):
  r,i=self.participant();wrong=self.a.create_recipient()
  with self.assertRaises(Rejected):self.a.accept(wrong['credential'],i['invitation'],self.h['host_credential'])
  with self.assertRaises(Rejected):self.a.accept(r['credential'],'0'*64,self.h['host_credential'])
  with self.assertRaises(Rejected):self.a.accept(r['credential'],i['invitation'],self.target['host_credential'])
  self.now=i['expires']
  with self.assertRaises(Rejected):self.accept(r,i)
  self.now=1000;i=self.a.invite(self.owner['credential'],r['principal_id'],self.h['host_id'])
  self.a.revoke_invitation(self.owner['credential'],i['invitation_id'])
  with self.assertRaises(Rejected):self.accept(r,i)
  i=self.a.invite(self.owner['credential'],r['principal_id'],self.h['host_id']);self.accept(r,i)
  with self.assertRaises(Rejected):self.accept(r,i)
 def test_concurrent_invite_and_final_slot(self):
  r,i=self.participant()
  def attempt(pair):
   try:return self.accept(*pair)['garden_id']
   except Rejected:return None
  with concurrent.futures.ThreadPoolExecutor(2) as pool:results=list(pool.map(attempt,[(r,i)]*2))
  self.assertEqual(1,sum(x is not None for x in results))
  for _ in range(6):r,i=self.participant();self.accept(r,i)
  pairs=[self.participant(),self.participant()]
  with concurrent.futures.ThreadPoolExecutor(2) as pool:results=list(pool.map(attempt,pairs))
  self.assertEqual(1,sum(x is not None for x in results))
 def test_rotation_revocation_identity_and_admin_scope(self):
  r,i=self.participant();g=self.accept(r,i);before=self.a.wallet(r['credential'])
  token=self.a.rotate(r['credential']);self.assertEqual(before,self.a.wallet(token))
  with self.assertRaises(Rejected):self.a.wallet(r['credential'])
  with self.assertRaises(Rejected):self.a.invite(token,self.a.create_recipient()['principal_id'],self.h['host_id'])
  self.a.revoke(token)
  with self.assertRaises(Rejected):self.a.wallet(token)
  self.assertEqual(self.owner['garden_id'],self.a.wallet(self.owner['credential'])['garden_id'])
 def test_migration_fences_reopen_and_forward_only(self):
  r,i=self.participant();self.other=self.accept(r,i);self.transfer()
  m=self.a.freeze(self.owner['credential'],self.h['host_credential'],1,self.target['host_id'])
  for host in [self.h,self.target]:
   with self.assertRaises(Rejected):self.transfer(host=host['host_credential'],epoch=m['epoch'])
  self.a=EnrollmentAuthority(self.path)
  self.a.commit_migration(self.owner['credential'],m['migration_id'])
  with self.assertRaises(Rejected):self.transfer(host=self.target['host_credential'],epoch=2)
  with self.assertRaises(Rejected):self.a.cancel_freeze(self.owner['credential'],m['migration_id'],self.h['host_credential'])
  with self.assertRaises(Rejected):self.a.acknowledge(self.owner['credential'],m['migration_id'],self.h['host_credential'],2)
  self.a.acknowledge(self.owner['credential'],m['migration_id'],self.target['host_credential'],2)
  self.transfer(host=self.target['host_credential'],epoch=2,key='after')
  with self.assertRaises(Rejected):self.transfer(key='operation')
  with self.assertRaises(Rejected):self.transfer(host=self.target['host_id'],epoch=2)
  self.a.revoke_host(self.target['host_credential'])
  with self.assertRaises(Rejected):self.transfer(host=self.target['host_credential'],epoch=2)
 def test_cancel_keeps_new_epoch_and_cross_garden_denial(self):
  r,i=self.participant();g=self.accept(r,i)
  m=self.a.freeze(self.owner['credential'],self.h['host_credential'],1,self.target['host_id'])
  with self.assertRaises(Rejected):self.a.commit_migration(r['credential'],m['migration_id'])
  self.a.cancel_freeze(self.owner['credential'],m['migration_id'],self.h['host_credential'])
  self.assertEqual(('active',2),(self.a.route(self.owner['credential'])['state'],self.a.route(self.owner['credential'])['epoch']))
 def test_fault_rolls_back_accept_and_migration(self):
  r,i=self.participant()
  def fail(stage):raise RuntimeError('simulated interruption')
  self.a.fault=fail
  with self.assertRaises(RuntimeError):self.accept(r,i)
  self.a.fault=lambda stage:None;self.accept(r,i)
  self.a.fault=fail
  with self.assertRaises(RuntimeError):self.a.freeze(self.owner['credential'],self.h['host_credential'],1,self.target['host_id'])
  self.assertEqual(1,self.a.route(self.owner['credential'])['epoch'])
 def test_migration_transition_faults_roll_back(self):
  m=self.a.freeze(self.owner['credential'],self.h['host_credential'],1,self.target['host_id'])
  def fail(stage):raise RuntimeError('simulated interruption')
  self.a.fault=fail
  with self.assertRaises(RuntimeError):self.a.commit_migration(self.owner['credential'],m['migration_id'])
  self.assertEqual('frozen',self.a.route(self.owner['credential'])['state'])
  self.a.fault=lambda stage:None;self.a.commit_migration(self.owner['credential'],m['migration_id'])
  self.a.fault=fail
  with self.assertRaises(RuntimeError):self.a.acknowledge(self.owner['credential'],m['migration_id'],self.target['host_credential'],2)
  self.assertEqual('pending',self.a.route(self.owner['credential'])['state'])
 def test_freeze_races_transfer_and_report_cannot_mutate(self):
  r,i=self.participant();self.other=self.accept(r,i)
  report=self.a.provision_report_owner()
  with self.assertRaises(Rejected):self.a.rotate(report)
  with self.assertRaises(Rejected):self.a.wallet(report)
  def spend():
   try:self.transfer();return True
   except Rejected:return False
  def freeze():return self.a.freeze(self.owner['credential'],self.h['host_credential'],1,self.target['host_id'])
  with concurrent.futures.ThreadPoolExecutor(2) as pool:
   spend_future=pool.submit(spend);freeze_future=pool.submit(freeze)
   accepted=spend_future.result();freeze_future.result()
  self.assertEqual(999 if accepted else 1000,self.a.wallet(self.owner['credential'])['balance'])
  self.assertEqual('frozen',self.a.route(self.owner['credential'])['state'])
  self.assertTrue(self.a.report(report)['reconciled'])
 def test_private_save_keys_never_enter_authority(self):
  from tools.garden_backup import backup
  garden='ab'*16;encrypted=backup.seal_bytes(b'fictional private save',garden,'private gardener passphrase')
  with self.assertRaises(ValueError):backup.open_bytes(encrypted,garden,self.owner['credential'])
  with self.a.connection() as db:
   columns=[r['name'] for row in db.execute("SELECT name FROM sqlite_master WHERE type='table'") for r in db.execute('PRAGMA table_info('+row['name']+')')]
  self.assertFalse(any('save' in c or 'password' in c or 'plaintext' in c for c in columns))
 def test_cloned_central_database_can_fork_expected_limit(self):
  r,i=self.participant();self.other=self.accept(r,i)
  clone=Path(self.temp.name)/'clone.sqlite3';shutil.copy2(self.path,clone)
  self.transfer(key='same-command')
  copied=EnrollmentAuthority(clone)
  copied.transfer(self.owner['credential'],self.other['garden_id'],1,'same-command',host_credential=self.h['host_credential'],epoch=1)
  self.assertEqual(self.a.wallet(self.owner['credential']),copied.wallet(self.owner['credential']))

if __name__=='__main__':unittest.main()
