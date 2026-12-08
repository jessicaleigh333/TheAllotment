# Round three review and integration plan

Issues #47/#46/#34/#30. This is a review plan and evidence index, not a main-merge
or release instruction. Current PR state supersedes a historical milestone.

## Dependency order

| Review unit | Current dependency | Evidence and scope |
| --- | --- | --- |
| #48 architecture | main | Proposed dedicated neighborhood architecture/threat boundaries |
| #49 fictional service/export baseline | #48 | Existing authority ledger and loopback reports |
| #51 coherent encrypted generations | #49 | Authenticated snapshot generations; not active gameplay encryption by itself |
| #52 scoped enrollment | #51 | Owner plus eight, replaceable credentials, central host/epoch routes |
| #53 Windows verification fix | #43 | Source14e0167; native verification-only run47601149543 succeeded |
| #54 Garden Key WebAuthn | #52 | Source4fff92a; virtual standards verification, not physical key acceptance |
| #55 coordinator witness contract | #52 | Sourcea675cca; external-witness contract, not production quorum |
| #56 additional harvest varieties | #44 | Source9a9ae23; existing species/IDs and real elapsed-day growth retained |
| #57 scoped Steward | #52 | Corrected runtimebeadce9; expiry after read admission, aggregate-only scopes |
| #58 authoritative shared inventory | #55 | Runtime2646f47/compositiona0ff89e; custody and Rune settlement in one guarded transaction |
| #63 active encrypted runtime saves | #51 | Runtimeb9c9bd4; actual opt-in Godot writers and recovery independently reviewed; native helper/UI delivery remains gated |
| #62 consolidated handoff | #50 | Event/registry union and cross-review evidence only |

#43/#44/#45 remain separate focused reviews. #45 retains 40,000 production Runes
for the atrium and the explicit editor-only450 test acquisition; no old save is
repriced or charged. Existing private offline inventory/Rune history does not
become verified shared assets through a local restore or harvest import.

## Original assignment coverage

| Assignment | Reviewable development evidence | Acceptance still open |
| --- | --- | --- |
| 1. Reconcile completed branches | Dependency order above; completed-source75e3cd2 and final new-round integration evidence recorded in the final milestone | Owner review before any main merge; repeat native job on selected candidate |
| 2. Native Windows/updater/media | #53: native signed protocol, disposable export, actual game smoke and exported save continuity passed at14e0167 | Interactive two-distinct-source-build installation/update/rollback, real media/drive-letter/safe-eject drill |
| 3. Cloned coordinator/ledger | #55: stale logical snapshot and old incarnation fail closed against the separately held witness; financial reconciliation checked before/after mutations | Real nonrollbackable witness/quorum, restricted raw DB access and operational recovery |
| 4. Active encrypted saves/recovery | #63: actual Godot writers, encrypted current/previous generations, independent recovery secret, no plaintext fallback or implicit adoption | Secure unlock UI/helper delivery, native Windows pipes/media, responsiveness, zeroization and whole-container rollback |
| 5. Garden Key authentication | #54: maintained python-fido2 WebAuthn verification, challenge/RP/origin/UV, credential replacement and revocation; Garden IDs retained | Physical authenticator/browser interoperability, attestation trust and lost-all-keys policy |
| 6. Shared inventory conservation | #58 on #55: stable custody, atomic dual-party sales/Rune postings, source uniqueness, replay/revoked-consent/crash tests | Vetted real issuance/harvest provenance; no offline-save minting; production witness acceptance |
| 7. More plant varieties | #56: existing basil/cosmos plus Shasta daisy/lavender harvest cycles and seed shortcuts; real elapsed growth, three actual screenshots | Flowering/season model, approved production price/yield calibration, owner visual approval |
| 8. Dashboard/Steward | #57: short-lived scoped aggregate grants, revocation, bounded UTC windows, read-only dashboard and actual800×480 capture | Remote owner authentication/OAuth, device-health inputs, real USD data, connector publication/security review |

These are tested development prototypes with explicit delivery/security gates,
not a claim that all eight product acceptance areas are complete.

## Reconciliation procedure

1. Fetch current main and all reviewed PR heads. Record exact revisions, current
   dependency bases and check state. Preserve user edits and run in a distinct
   integration worktree, never the user's existing gameplay/save root.
2. Compose architecture/baseline/generations/enrollment before their dependent
   security modules. Review the ordinary fixture API separately from an opted-in
   guarded authority. New issuance and financial paths must use the same guarded
   transaction, not a second bare database connection.
3. Preserve every `docs/ai-handoff/events/*.json` byte-for-byte. If the same event
   name has different bytes, stop and investigate rather than picking one side.
   Append actual registry histories. Union dispatch entries, regenerate Markdown
   with `python -m tools.ai_handoff render`, then run `check`; generated conflicts
   are not resolved by discarding an event side.
4. Include the completed active-save source only after its independent fail-closed
   and recovery findings are addressed. Recheck the game persistence files where
   save-I/O changes intersect new plant logic. No implicit import/adoption or
   destructive migration of real profiles is permitted.
5. Run the final combined authority/security tests and fresh-profile Godot suites
   on the composed source. Test real process death, stale coordinator copies,
   witness-unavailable behavior, custody and Rune rollback, revoked seller
   consent, expired/replayed credentials and locked save writes. Record setup
   errors and targeted reruns separately from a clean complete run.
6. Repeat verification-only native Windows CI on the selected reviewed candidate
   before claiming the new runtime adapter works there. Physical consumer-Windows
   two-build update/rollback, drive-letter changes and safe-eject/unplug remain
   separate operator acceptance. Nothing in this plan authorizes a main merge.

## Final combined development verification

Exact runtime source0327dbf passed all128 Python cases in one run with no skips
or errors:82 authority/security cases (including three actual cross-module
witness checks),27 backup/generation cases using an actual Godot snapshot,
15 encrypted working-store cases and four handoff cases. The run completed in
99.894seconds. Five distribution Python checks passed separately. All11 actual
Godot suites passed on fresh disposable XDG roots: active encryption, four
harvest varieties, previous seed-to-sale, vault, profiles, market, production
40,000 atrium, guides, portable snapshot, all16 growth profiles and ground cover.
Godot import exited0. Later report/registry merges changed no runtime code.

This combined Linux development run does not replace native Windows or physical
hardware acceptance of the new modules. Exact source and durable integration
branch are indexed in the final generated milestone.

## Evidence and limits

The previous completed-source integration75e3cd2 passed eight Godot suites and
covered47 Python cases across initial and targeted reruns. It predates this
round's new security/runtime modules, so it is not final new-round acceptance.
Source-level primary reruns and independent reviews likewise do not imply one
single complete combined suite. The final milestone must identify the new
composed commit and actual full run, including optional fixture/skips.

Native run47601149543 used disposable signing and `verification_only=true`;
production release key reads and release creation were skipped. A strict
transcript-gate correction recognizes actual `PASS:` output without ignoring
Godot errors. That CI success does not establish physical USB durability,
interactive installation, a two-distinct-source-build manual rollback lifecycle,
or a production distribution channel.

The coordinator witness tests intentionally demonstrate the remaining copied-
witness fork limit. Production requires an independently held, nonrollbackable
authority/quorum boundary and restricted raw database access. WebAuthn virtual
ES256 fixtures do not prove hardware storage or attestation trust. Shared seed
issuance is a trusted fictional fixture; no client save/harvest claim can mint a
tradable plant or Rune. Steward has no payment approval tool or published
connector. Physical device health and real USD records remain unavailable.

## Next assignments after review

- Select a reviewed integration candidate and perform the native consumer-Windows
  and removable-media drill with disposable profiles and two test builds.
- Package and review the active-save helper/unlock interface on Windows; retain
  free local encrypted export/recovery and a tested compatible rollback policy.
- Specify the real witness/quorum operational boundary and disaster-recovery
  ceremony; cloned coordinator plus cloned witness remains a production blocker.
- Test actual FIDO2 devices and the supported browser/RP interface, including
  spare-key enrollment, revocation and lost-all-keys policy.
- Define trusted species-specific shared issuance/harvest evidence before enabling
  a shared market; keep unverified offline play private.
- Complete owner-scoped remote reporting authentication and production security
  review before any Steward connector publication or deployment.

No production payments, public deployment, hardware purchase, destructive
migration, automatic main merge or production release occurred in this work.
