# Portable encrypted local-vault generations (lab boundary)

This opt-in companion adapter consumes the game's coherent **explicit portable snapshot**. It stores encrypted generations, an authenticated current/previous manifest, and restores only to new directories. It does not replace active game files, auto-discover `user://`, launch Python from Godot, import shared Runes, or upload anything.

The active Godot working files and ordinary latest/previous ZIPs remain plaintext. Portable at-rest gameplay still needs reviewed secure key IPC/native implementation, a profile-root activation adapter, whole-session locking and native media acceptance. Neither a software login token nor USB serial is a save decryption key. All examples below use fictional IDs and disposable paths. A passphrase is entered privately using `getpass`; never put it in shell arguments or environment variables.

## Native capture and scope

`local_vault.export_portable_snapshot(new_directory, permanent_garden_id)` checkpoints the existing stores and exports `snapshot.zip` into an exclusively acquired new directory outside the active save root. It reads back the ZIP before publishing. It does not alter market/session/avatar/landscaping schemas. A `portable-profile.json` sidecar preserves the selected local profile's ID/name and **separately supplied permanent Garden ID**. A Garden ID is metadata, not proof of ownership. Enrollment credentials can rotate without changing either the Garden ID or encryption passphrase.

Scope is one active named profile: market (including local inventory/private Runes, growth and journal), session, saved avatar and ground-cover JSON. The full device profile index, other profiles, global `title_settings.cfg`, and historical ZIP backups are intentionally excluded. Capturing one profile must not disclose other gardeners' local data. Device-global preferences can be recreated separately.

Capture is synchronous on the Godot main thread and rechecks active identity after the save signal. **Close every other game process using this legacy profile first.** Existing stores do not share a cross-process lock, so this is not a transaction against a second game process or a hostile local writer. Keep the immutable captured ZIP until encryption is confirmed; it is plaintext and must remain in disposable/private work storage.

## Companion commands

From repository root with Python 3.11+ and the existing `cryptography` dependency:

```sh
python -m tools.garden_backup.generations_cli commit /tmp/fictional-vault --garden-id abababababababababababababababab --snapshot /tmp/fictional-capture/snapshot.zip --expected-revision 0
python -m tools.garden_backup.generations_cli check /tmp/fictional-vault --garden-id abababababababababababababababab
# A second captured checkpoint uses --expected-revision 1, then 2, etc.
python -m tools.garden_backup.generations_cli restore /tmp/fictional-vault --garden-id abababababababababababababababab --destination /tmp/fictional-restore
python -m tools.garden_backup.generations_cli verify-restore /tmp/fictional-vault --garden-id abababababababababababababababab --destination /tmp/fictional-restore
python -m tools.garden_backup.generations_cli recover /tmp/fictional-vault --garden-id abababababababababababababababab --destination /tmp/fictional-recovered-vault
```

`restore` intentionally creates plaintext under `destination/data/`, for a future reviewed activation boundary. It never writes the game's active root. Consumers must first call `verify_restore`: `COMPLETE` is an authenticated receipt covering the **exact** file inventory, sizes and SHA-256 values. Partial restores retain `INCOMPLETE` after abrupt process death and cannot verify; retry to a new destination. Unknown extra files, symlinks and altered files fail verification. Do not manually activate incomplete output or bypass receipt verification.

An older ordinary vault ZIP can be migrated using `migrate` instead of `commit`, plus `--identity-json /tmp/fictional-identity.json`. That small JSON must contain `local_profile_id` and `display_name`; the supplied permanent Garden ID is added to a new in-memory copy. Original ZIP and save schemas remain unchanged. No automatic legacy discovery or destructive migration exists. Passphrase replacement is not credential rotation: this version does not change passphrases in place. Copy or recover encrypted generations with the original secret; loss of that secret is unrecoverable here.

The Python API is `GenerationStore(explicit_root, garden_id, passphrase)`, `commit(snapshot_bytes, expected_revision=n)`, `load()`, `restore_new(new_root)`, `verify_restore(root)` and `recover_into(new_root)`. Reads return revision and an explicit `recovered` flag. A recoverable damaged store is read-only; `recover_into` creates a **new** encrypted store from an authenticated good generation and preserves all old bytes. An initial commit interrupted before HEAD has no committed state to recover: retain that incomplete root, use the original captured ZIP to commit into a new store, and inspect the old ciphertext separately. Never auto-adopt an orphan file.

## Commit/recovery contract

- AES-GCM envelopes reuse #49's bounded scrypt and authenticated Garden-ID format; extraction of the envelope functions preserves original export compatibility. No plaintext staging occurs when committing or recovering encrypted stores.
- An encrypted HEAD manifest binds Garden ID, store-local revision, immutable generation ciphertext hash, and every ZIP member's size/hash. Unknown/duplicate/traversal/symlink ZIP entries, missing market/session/identity and decompressed size/count excess are rejected. Manifest and ciphertext authentication complete before plaintext output.
- A kernel-released exclusive file lock serializes readers/writers. POSIX uses `flock`; Windows code uses `msvcrt` byte-range locking. Expected revision is a CAS fence: concurrent writers with the same revision have one winner. These local counters **are not** shared economic authority or neighborhood migration fences.
- Write unique ciphertext, flush/fsync, publish it, publish previous HEAD, then atomically replace HEAD with a flushed same-directory temporary. POSIX directory fsync is included. Orphan ciphertext/pending encrypted files after power failure are ignored, retained and never automatically promoted. There is no destructive GC in this prototype.
- Load tries authenticated current, then authenticated previous, then previous HEAD. Fallback is explicit; corrupt state never replaces good state. An error after HEAD publication may mean commit succeeded. Re-read state and compare revision/content before retrying; a stale retry fails CAS.
- Local replay of an entire old root cannot be detected offline. Copied ciphertext works with the original Garden ID and secret. Neither encryption nor snapshots prove plant age, inventory, ownership or shared Rune earnings; authority must refetch shared state independently. Never import local balances, revoked credentials or traded inventory into the shared ledger.

## Actual verification and limits

Run `python -m unittest tools.garden_backup.test_backup tools.garden_backup.test_generations -v`. Tests cover wrong secret/Garden ID, both manifest/ciphertext tamper, previous recovery into a new store, full-disk ENOSPC and unplug ENODEV **injection**, publication boundaries, actual child process death, lock release, cross-process CAS, incomplete restore, extra-file/symlink rejection, copy/restore and additive legacy migration. Injection is not an actual full disk or pulled USB.

To verify the native capture path, set fresh `XDG_DATA_HOME`, `XDG_CONFIG_HOME`, `XDG_CACHE_HOME`, and `ALLOTMENT_PORTABLE_EXPORT` to a new directory beneath a disposable temporary parent; run Godot `--headless --path the-allotment-garden-world-v-02 --script tests/verify_portable_vault.gd`. Supply its `snapshot.zip` as `ALLOTMENT_NATIVE_SNAPSHOT` to the Python suite. The native script captures real market/session/avatar/ground files plus profile identity; the Python test authenticates, encrypts and restores that actual ZIP byte-exact.

Native Windows execution, NTFS/exFAT rename/locking/permissions, actual full disk, physical unplug, safe eject and power-loss durability remain **NOT RUN** here. Python cannot portably fsync Windows directories; native platform ACLs and key handling require review. Same-user/machine compromise, malicious simultaneous filesystem writers, snapshot plaintext captures and Python memory zeroization are outside this lab guarantee. Store directories must be private to the gardener; an appliance owner with filesystem access must never receive the gardener's save secret. No hardware-backed authentication, secure element, lost-key recovery, remote connection, paid backup or release acceptance is claimed.
