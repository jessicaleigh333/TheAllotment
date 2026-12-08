# Round three combined-source verification

This is an isolated integration of development PRs, not a main merge, deployment,
release or authorization for production use. It preserves the existing private
save/economy boundary, catalog and plant IDs, real elapsed growth and 40,000-Rune
greenhouse target. The published application and existing user saves are not
modified by this verification.

## Source composition

The completed-source integration `75e3cd2` was the starting point. It already
composed #43–45, #48–52 and earlier consolidated handoff history. This checkout
adds Windows verification #53 (`97230a3`), WebAuthn #54 (`d2a1492`), witness and
inventory #55/#58 (`ef5733c`, including `2c1f4b1`), plant varieties #56 (`77b0691`),
Steward #57 (`2854ce4`) and active encrypted-save runtime `b9c9bd4` (on `7136d65`).
The exact runtime tree tested is commit `0327dbf` on
`codex/47-round3-combined`.

Only generated handoff and maintained registry conflicts occurred during this
composition. Every unique milestone event was preserved byte-for-byte, and
reports were regenerated with `python -m tools.ai_handoff render`. The initial
registry conflict union was replaced by the canonical companion registry after
checking source history. The encrypted-save `market_store.gd` merge was automatic;
its per-store test clock and real-UTC production default both remain intact.

## Cross-module security boundary

`test_round3_composition.py` exercises the actual modules together, with separate
fictional coordinator and witness files and the maintained FIDO2 verifier:

- WebAuthn schema creation, registration and assertion stay inside the witness
  write guard; successful authentication retains Garden ID, wallet and asset.
- Scoped Steward grant issuance/report/revocation use the guarded authority;
  revoked grants and a stale coordinator copy are denied.
- WebAuthn credential rotation invalidates an older inventory sale consent;
  rejection preserves both wallets and the seller's asset.

These three tests passed, and are included in the combined authority suite. They
supplement the existing actual process-death, cloned/restored coordinator, stale
incarnation, inventory custody, double-sale and rollback tests. They do not turn a
rollbackable local witness into production consensus or prove physical key storage.

## Actual Godot verification

Official Godot4.6.3 imported the composed project. Eleven suites each ran in a
fresh disposable XDG data/config/cache root, exited0, emitted PASS and contained
no SCRIPT ERROR:

| Suite | Result |
| --- | --- |
| `verify_active_encryption.gd` | PASS — actual encrypted runtime writers, lock/unlock, profile isolation, recovery and preserved legacy sentinel |
| `verify_harvest_varieties.gd` | PASS — four-variety seed/maturity/harvest/sale/reopen/Diary |
| `verify_seed_to_sale.gd` | PASS — existing deterministic seed-to-sale loop |
| `verify_local_vault.gd` | PASS — unchanged inactive legacy vault |
| `verify_local_profiles.gd` | PASS — existing profiles |
| `verify_market.gd` | PASS — existing market behavior |
| `verify_greenhouse_market.gd` | PASS — production40,000 price, acquisition/placement and save behavior |
| `verify_garden_guides.gd` | PASS — existing guidance/navigation |
| `verify_portable_vault.gd` | PASS — actual coherent Godot ZIP snapshot |
| `verify_plant_growth.gd` | PASS — existing16 growth profiles |
| `verify_ground_cover.gd` | PASS — existing landscaping persistence |

The portable ZIP from this same run was explicitly supplied to the Python
snapshot round-trip test; that optional test was not represented as native
Windows or physical media evidence. Logs and fictional runtime state stayed
outside the repository. No real save directory was used.

## Actual Python verification

The exact runtime tree `0327dbf` passed one combined128-case run in99.894seconds:
82 authority/enrollment/witness/inventory/WebAuthn/Steward/composition cases,
27 encrypted export/generation cases,15 active working-save cases and4 handoff
cases. There were no skips, failures or errors. The duplicate-ZIP-member warning
came from the intentional hostile archive test. Approved loopback execution was
used for HTTP cases; no public listener or external service was started.

Reproduction uses the pinned `fido2==2.2.1` requirement and existing cryptography
requirement in a temporary virtual environment, then explicit `unittest` modules
under `tools.founding_nine`, `tools.garden_backup` and `tools.ai_handoff`. Set
`ALLOTMENT_NATIVE_SNAPSHOT` to the fresh `verify_portable_vault` capture. Separately,
all5 distribution transcript/evidence collector tests passed with
`python -m unittest discover -s distribution/tests -p 'test*.py' -q`.

These are combined-source results, rather than summing independent agent runs.
The11 Godot suites and128 Python cases were rerun after the bounded legacy-read
fix; later commits add only report/event/registry documentation. Earlier lane
setup errors and fixes remain recorded in their original append-only events.

## Review and integration plan

Review in dependency order: #48 -> #49 -> #51 -> #52. Review #53 on #43 and #56 on
#44 separately, preserving #45's approved economics. #54 and #57 extend #52;
#55's witness contract extends #52, and #58 extends #55. Review active encrypted
working saves on #51 and retain the #51 export compatibility checks. The witness
must guard the actual identity/inventory/report service before connected use;
standalone fixture adapters are not an alternative production authority.

Before any eventual main integration, fetch current PR heads, preserve all event
files and registry contributions, regenerate reports, run required exact-head CI,
then repeat the composed regressions if runtime sources changed. This branch is
verification evidence only and does not automatically approve or merge its PRs.

Remaining gates include native Windows helper/pipe packaging and unlock UI,
interactive two-source-build install/update/rollback, physical removable-media
power-loss/eject, physical Garden Key compatibility/trusted attestation, a real
independent nonrollbackable witness/quorum and raw-database access enforcement,
authoritative harvest provenance, secure remote OAuth/TLS, independent production
security review, and Steward connector publication. Local encrypted generations
cannot revoke already copied backups or mint tradable shared assets.
