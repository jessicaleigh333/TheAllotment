# Encrypted local snapshot export spike

F1b of [The Founding Nine](../../docs/founding-nine/ADR-001.md), #47/#46. This free local CLI encrypts the **existing vault ZIP bytes** as an opaque snapshot; it does not create a second game save format, extract ZIP members, import balances or modify the game. Run on an explicitly copied, completed vault snapshot in a separate work directory. Tests use fictional fixtures and fresh temporary directories.

From the repository root, with Python 3.11+ and the dependency installed:

```sh
python -m pip install -r tools/garden_backup/requirements.txt
python -m tools.garden_backup encrypt /path/to/copied-latest.zip /path/to/new-backup.allotment --garden-id 00112233445566778899aabbccddeeff
python -m tools.garden_backup decrypt /path/to/new-backup.allotment /path/to/empty-work-directory/restored.zip --garden-id 00112233445566778899aabbccddeeff
python -m unittest tools.garden_backup.test_backup
```

Replace the example ID with the intended opaque 32-character Garden ID. A local profile ID is not automatically an authenticated Garden binding. Source and destination are explicit paths, and destination must not exist. The CLI prompts for a 12–256 character passphrase (twice on export); use a long unique passphrase. It never accepts a passphrase as a command argument, logs it or embeds it in a file. Store recovery information separately from the backup. The parent destination directory must exist.

## Envelope and limits

Format v1: magic bytes, a bounded canonical JSON header, 48-byte wrapped data key, then authenticated ciphertext. Each export generates a random 256-bit AES-GCM data key, 128-bit salt and independent 96-bit wrapping/payload nonces. A scrypt-derived 256-bit key wraps the data key with AES-GCM. Both layers authenticate the full versioned header; payload also binds the wrapped key. Header fields include Garden ID and byte length, which are **visible metadata**, not encrypted personal data. Garden ID must match the caller's expected ID. No raw decryption key is stored beside the snapshot.

The fixed scrypt parameters are `N=65536, r=8, p=1` (approximately 64 MiB KDF memory). An untrusted file cannot request stronger/arbitrary parameters. These are bounded prototype parameters, not a claim of adequate resistance on every future device; production requires benchmarked KDF policy, recovery design and security review. Snapshot size is capped at 64 MiB; header at 2 KiB. Files must be regular files; unsupported versions, malformed length/parameters, wrong passphrase, tampering or Garden substitution fail before any output is published. Decryption authenticates the entire snapshot before writing plaintext. Python does not guarantee zeroization of passphrase/key/plaintext memory.

Publication writes a private temporary file in the destination directory, flushes it, then links the complete file under the new name. Existing files, including symlinks, cannot be overwritten even by a race. Link support is required; unsupported filesystems fail closed. Normal exceptions clean temporary files. An abrupt process/machine failure may leave an owner-readable `.allotment-export-*` temporary file, especially a plaintext restore temporary, and power-loss durability/directory sync is not claimed. Review/delete such temporary files manually in the explicit work directory. Native Windows, removable NTFS/exFAT support, safe-eject, full-disk and power-loss behavior are **unverified**; F2 will need a reviewed portable atomic publication strategy.

## Integration boundary

The current game's `features/vault/local_vault.gd` produces verified but plaintext `latest.zip`/`previous.zip` snapshots. Export operates only on a supplied snapshot copy. Current `market.json`, session, avatar, landscaping, profile index and existing vault files remain plaintext and unchanged. There is no automatic backup, encrypted working-save adapter, recovery service or restore UI. This is not yet portable Windows gameplay or a production-ready encrypted-save feature.

Unlock authentication and save decryption are separate: neither a software login token nor USB serial derives this encryption key. Losing the passphrase loses access; no recovery wrapping key or cloud escrow exists in this spike. Copying ciphertext is permitted for free personal backup; optional paid cloud backup is not implemented. A compromised machine can read unlocked memory. Encryption does not establish truthful plant growth, identity, inventory or Rune earnings. Restoring these local bytes must never overwrite the authoritative shared ledger or revive revoked credentials/traded assets. Production restore must authenticate the player and refetch authoritative online state separately.
