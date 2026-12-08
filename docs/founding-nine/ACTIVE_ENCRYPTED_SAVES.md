# Opt-in encrypted working saves

Development follow-up to #47/#46 and #51. This is a working runtime adapter,
not just encrypted export: the existing Godot profile index, market, session,
avatar, landscaping and favorites writers read/write encrypted state through
`features/vault/save_io.gd` after explicit unlock. It retains existing JSON
schemas, profile/plant IDs, balances and plant age. Inactive sessions use the
existing local persistence code. No existing save is automatically adopted or
rewritten. All tests use fictional data in new disposable roots.

## Boundary and cryptography

The helper uses the existing `cryptography` AES-GCM/scrypt envelope. A random
256-bit master secret encrypts current and previous generations. Independent
unlock and recovery secrets wrap the master separately. Profile names and JSON
contents are encrypted; the explicit permanent Garden ID and format version
remain public container metadata. This ID is distinct from local profile IDs,
service bearer credentials and FIDO2 credentials. Unlocking private saves never
issues a server starter grant or imports private Runes/plants into shared value.

`SaveIO.unlock` takes an explicit workspace, Garden ID, trusted Python executable,
trusted helper path and in-memory secrets. The game starts the helper through
Godot's `OS.execute_with_pipe`; secrets and plaintext JSON travel only through
inherited stdin/stdout. No network listener, password environment variable,
secret command-line argument, plaintext temporary file or decrypted working
directory is used. The helper returns only state/commit results, never master,
unlock or recovery secrets. The host/user controlling either process can inspect
memory and replace code: this is not confidentiality against a malicious host.
Python/Godot strings cannot promise reliable secret zeroization.

Once unlock is attempted, encrypted intent remains latched for that game process.
Invalid parameters, failed unlock, helper failure and explicit lock never resume
plaintext `user://` JSON I/O. Lock before unloading a scene makes its saves fail
closed. Restart to run a separate legacy session. A caller must stop gameplay on
unlock or save failure and reopen before retrying an uncertain commit.

The adapter covers the enumerated profile JSON files only. Global
`user://title_settings.cfg` contains title/day theme preferences and remains an
unencrypted global setting; engine logs/caches are not a private save archive.
No assertion is made that all future persistence paths are automatically covered.
New personal persistence paths must use this seam and extend its allowlist.

## Commit, crash recovery and concurrency

One `WORKING` container holds the entire workspace's current and previous
authenticated state. Existing JSON operations outside a checkpoint publish one
atomic whole-state generation. The vault uses `begin_checkpoint/end_checkpoint`
to stage market/session/landscaping updates and publish them once; failure aborts
the batch. Encrypted current/previous state replaces plaintext ZIP rotation.
Plaintext portable ZIP export is disabled for encrypted-intent sessions.

Writers take the existing cross-process OS lock, compare revisions and the exact
encrypted container digest they opened, then fsync a
same-directory encrypted temporary file, replace `WORKING`, then sync its
directory on Linux. A stale writer is rejected and must reopen; it does not
overwrite another process. Actual child-process death before replacement leaves
the old complete state; death after replacement leaves the new complete state.
An error after activation is an uncertain commit: the runtime latches further
writes and checkpoints closed until an explicit unlock/reopen. Read back before
another write.

Current-state tampering falls back only to an authenticated previous generation,
with a visible recovery-required state that denies normal writes. Explicit
`restore_previous` creates a new increasing local revision and clears the damaged
pointer. The outer container is not a rollback-resistant manifest: someone able
to replace it can replay old valid private generations. Neither this local
counter nor restore is an authoritative economic fence. Digest CAS also rejects
a stale live writer when fallback/restore necessarily reuses a revision number;
this protects concurrent sessions, not an attacker replaying an old container. Native Windows directory
flush, supported removable filesystems, safe eject and power-loss acceptance are
still open; Linux fault injection is not evidence of physical media behavior.

## Independent credential recovery and free backup

The recovery secret must be generated/stored separately (for example in a
password manager or separate offline recovery record). It is not a neighborhood
owner/admin credential and is never bundled in the workspace. Keeping the
recovery secret on the same lost drive defeats its purpose. If both independent
secrets are lost, decryption fails closed; there is no owner backdoor.

Recovery authenticates the current or previous good private state, generates a
new master, wraps it with a new unlock secret and a **new** independent recovery
secret, and atomically rewrites the encrypted state. Garden/profile/plant IDs and
content persist. Old secrets cannot unlock the new file; already copied old
backups remain decryptable with their old secrets and cannot be remotely revoked.
Revocation of a shared-service/FIDO2 credential is a separate server-side action.

Free local `WorkingStore.export_new` publishes an authenticated encrypted copy to
a new file. `import_new` copies to a new root and authenticates it before use;
neither operation overwrites an existing destination or changes the source.
This intentionally has no cloud/network code and never restores server ledger
or inventory records. Keep original backups until recovery is independently
verified. CLI operations prompt with `getpass`, not secret arguments:

```sh
python -m tools.garden_backup.working_cli create /new/private-root GARDEN_ID
python -m tools.garden_backup.working_cli check /existing/private-root GARDEN_ID
python -m tools.garden_backup.working_cli export /existing/private-root GARDEN_ID --file /new/encrypted-backup
python -m tools.garden_backup.working_cli import /new/restored-root GARDEN_ID --file /existing/encrypted-backup
python -m tools.garden_backup.working_cli previous /existing/private-root GARDEN_ID
python -m tools.garden_backup.working_cli recover /existing/private-root GARDEN_ID
```

## Actual verification and integration limits

`python -m unittest tools.garden_backup.test_working -v` exercises disk ciphertext,
wrong key/Garden ID, malformed paths/state, batch atomicity, ENOSPC and publication
faults, actual process death and OS lock release, a two-process stale-writer race,
tamper/previous recovery, recovery-key rotation, encrypted export/import and
inherited-pipe behavior, exhausted revisions, stale writers after fallback restore
and concurrent restorer denial. The old export/generation tests remain applicable.

The real Godot `tests/verify_active_encryption.gd` uses the actual game writers and
scene. Set fresh temporary `XDG_DATA_HOME`, `XDG_CONFIG_HOME`, `XDG_CACHE_HOME`,
`ALLOTMENT_ACTIVE_ROOT`, `ALLOTMENT_TEST_PYTHON` (absolute executable) and
`ALLOTMENT_TEST_HELPER` (absolute `working_bridge.py`) paths. No environment value
is a secret. Import resources first, then run:

```sh
godot --headless --path the-allotment-garden-world-v-02 --editor --import --quit
godot --headless --path the-allotment-garden-world-v-02 --script res://tests/verify_active_encryption.gd
```

The fixture checks actual profiles, placements, avatar, terrain/favorites,
one-generation vault checkpoint, absence of plaintext JSON/ZIP outputs, preserved
legacy sentinel bytes, lock/reopen, invalid/wrong unlock with no fallback, aborted
checkpoint, recovery and profile isolation. Legacy market/profile/vault/care and
ground-cover suites also run unchanged with encryption inactive.

Remaining delivery gates: packaged trusted helper/interpreter/dependencies,
reviewed secure unlock/recovery UI and process lifecycle, game responsiveness
under synchronous cryptography, native Windows pipe/locking/filesystem tests,
removable-media power-loss/eject, explicit reviewed legacy adoption and rolling
schema/update compatibility. No automatic unlock startup or executable release
is added. Passing the development runtime fixture does not close those product
gates. Invisible persistence behavior has no new art/UI screenshot.
