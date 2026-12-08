# Independent active encrypted-save review

Issues #47/#46, dependent on #51. Reviewed runtime `b9c9bd4`, including the
encrypted-store source from `7136d65`. This is an internal independent development
review of the opt-in local prototype, not production security certification.

## Result

No remaining blocking defect was identified within the documented opt-in local
runtime scope. The adapter uses the existing AES-GCM/scrypt envelope and inherited
process pipes, preserving the existing JSON schemas and identifiers. Existing
profile, market, session, avatar, landscaping and favorites writes go through the
encrypted working store after explicit unlock. No implicit adoption of legacy
saves, shared inventory, server balances or credentials occurs.

The reviewer independently inspected the native persistence call sites, SaveIO
state machine, bounded helper protocol, working-store generation ordering,
cross-process lock/CAS, private backup/import and independent-secret recovery.
Plaintext remains in process memory; this does not protect against a malicious
host or code replacement. The global title preference configuration is explicitly
outside the profile JSON archive.

## Findings resolved before acceptance

| Finding | Resolution and evidence |
| --- | --- |
| Invalid unlock and explicit locking could permit plaintext fallback in earlier partial code. | Encrypted intent is latched for the game process before validation; default profile writes, avatar saves and vault backups deny writes while locked. Actual Godot fixture uses valid profile labels so failure reaches the persistence boundary. |
| Recovery/restore at the maximum valid revision could publish an unreadable next revision. | Next state is validated before atomic publication. Exhaustion tests confirm byte-identical source preservation on rejection. |
| Restoring authenticated previous content could reuse a revision and admit a live stale writer. | Raw encrypted-container SHA-256 digest is compared alongside revision under the OS lock; stale writes and stale restore operations are rejected. This is live-writer CAS, not rollback resistance against replay of an entire private container. |
| An unconfirmed helper write response did not stop later commits/checkpoints. | Failed-commit state prevents subsequent commits, checkpoints and restore until unlock. The caller must stop gameplay on an unconfirmed operation and reopen. |
| Legacy readers allocated the whole file before applying their former size limits. | `read_text(path, max_bytes)` checks descriptor length before a bounded read, rejects growth/truncation and preserves per-file limits. Exact-size and over-limit legacy sentinel cases run in the actual Godot fixture. |

## Independent verification

- `python -m unittest tools.garden_backup.test_working -v`: **15/15 passed** at
  `7136d65`, including actual child-process death, lock release, concurrent writers,
  current tamper/previous recovery, wrong credentials/Garden ID, ENOSPC injection,
  recovery key/master rotation, encrypted export/import, exhausted revision,
  same-revision stale writer, stale restorer and inherited-pipe secret handling.
- Verified that the `b9c9bd4` follow-up has **no Python module or test changes**;
  it changes only the Godot bounded-reader call sites and runtime fixture.
- Official Godot **4.6.3** import at `b9c9bd4`: **exit 0**.
- Actual `verify_active_encryption.gd` at `b9c9bd4`, with fresh disposable XDG and
  encrypted roots: **exit 0**, with no script error. It exercises real game
  writers, profile/market/avatar/ground/favorites/session state, one-generation
  checkpoint, encrypted reopen, absence of plaintext JSON/ZIP, invalid/wrong
  unlock and lock failures, aborted checkpoint, recovery and profile isolation.
  Existing legacy sentinel bytes remain unchanged.

The reviewer used a separate worktree of the frozen source. No source fixes were
made in the author's files. No real player saves, production credentials, payment
records or hardware were used. Persistence behavior adds no visible art to approve.

## Remaining delivery gates

Packaged trusted interpreter/helper/dependencies, reviewed credential-entry and
recovery UI, process lifecycle and responsiveness under synchronous cryptography,
native Windows pipe/filesystem behavior, removable-media power loss/safe eject,
explicit legacy adoption and executable/schema rollback compatibility remain
open. Python/Godot strings do not promise reliable secret zeroization. Physical
hardware-backed authentication is a separate boundary. Recovery cannot revoke
already copied backups; replacing an entire valid private container is not
prevented by the local digest/revision CAS. No private restore may mint or restore
authoritative shared Runes or assets.

These limits do not invalidate the tested opt-in runtime adapter, but they keep
product release, native portable acceptance and production activation gated.
