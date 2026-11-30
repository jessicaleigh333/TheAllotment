# Implementation and compatibility plan

Workstream #47, parent economy #46; existing #30 P0 remains first priority. Phases describe dependencies, not promises that all are implemented.

## Existing implementation crosswalk

Paths below are relative to `the-allotment-garden-world-v-02/` except `distribution/` and `tools/`.

| Existing system / observed behavior at main e9cb3f1 | Founding Nine integration; preserve |
| --- | --- |
| `features/profiles/local_profiles.gd`: random 128-bit local IDs, `save_root()`, first-profile legacy copy, 24 device profiles | Explicit authenticated Garden binding sidecar later; profiles remain local, not nine-account limit or credentials. Preserve IDs, names, active selection and originals. |
| `features/vault/local_vault.gd`: session/camera, market/landscaping checkpoint, verified latest/previous ZIP rotation | Reuse completed snapshot bytes for encrypted export; later coherent generation adapter. Existing ZIP is plaintext; no restore UI or full encryption yet. Never roll back authoritative finances. |
| `features/market/market_store.gd`: v1 snapshot, 1,250 local starting Runes, free `buy`, atomic file replacement; water/harvest/stock/sale | Existing private economy remains private. #46's 1,000 starter grant is a future once-per-authoritative-player event, not a retroactive local balance reduction. Do not reset saves or silently credit either number online. |
| `features/market/catalog.gd`, `tools/item_catalog/`: stable catalog IDs, source extraction, runtime master catalog | PR #45 correction sets `greenhouse_atrium_multilevel_01` target to 40,000. Explicit test-only discount is not a production price or shared item provenance. Extend same pipeline for sourced price metadata; no second catalog. |
| `features/market/plant_growth.gd`, `plant_harvest.gd`, `garden_placement.gd`: elapsed UTC, bag ages, local geometry and restore | Preserve real days/metres, existing placement UIDs and age. No local geometry check is a server ACL; economic inventory and shared edits require authority checks. No unverified local harvest import. |
| `features/garden_editor/`, `features/avatar/`: separate profile files | Inventory every persistence path before portable adapter; do not encrypt only market and leave other personal files unnoticed. |
| `features/weather/weather_system.gd`: deterministic seed/day forecasts; no actual soil moisture | Extend existing weather and vetted botanical provenance for later soil/health models. Forecast rain probability is not measured watering/rain. |
| `features/journal/`, `features/help/` and Louise | Extend existing guide/Diary for care/observations and later receipt views; no parallel accounting UI. PR #44 remains researched guidance; no diagnoses inferred from damage alone. |
| `distribution/launcher/protocol.gd` and `launcher.gd`: pinned signatures, bounded archives, atomic version pointers, code rollback outside saves | Keep installed mode/application identity. Add explicit portable data-root contract separately; do not bypass updater or copy saves into version folders. PR #43 aligns project with official 4.6.3 runtime pin. |
| `tools/botanical/` + existing reference data | Research/approved runtime distinction preserved. New ecology advice needs provenance; no bulk publication of research records or duplicate biology engine. |
| #46 marketplace/profile/payment plans | No existing online account, central wallet, payment order service or network marketplace found in inspected main; Shop is local inventory. Build missing service seam once; do not call title's Login remote authentication. |

## Phases and exit criteria

| Phase / assignment | Deliverables and dependencies | Required evidence |
| --- | --- | --- |
| P0: #30 / PR #43 | Reconcile engine marker; run existing updater protocol/download fixtures, exports and isolated save/reopen. No publication. | Actual command/results; native Windows install, signed two-build upgrade/rollback, interrupted update, unchanged copied save and public manifest/artifact checks. Record unavailable platform/key separately. |
| F0: #47 architecture | ADR, threat model, crosswalk, agent/dispatch records; architecture precedes software spike. | Review traceability to #46 and current source, economic/offline trust decision, unresolved production dependencies. |
| F1: local software-only contracts | One fictional nine-slot neighborhood and stable Garden IDs; replace/revoke software credentials; local authoritative ledger command/idempotency prototype; aggregate read-only dashboard/Steward contract. No live game adapter/payment endpoints. | Wrong-principal/cross-garden denial, nine-slot capacity, key replacement identity/grant continuity, duplicate/different payload replay, parallel overspend and transaction rollback/reopen. Loopback-only listener. |
| F1b: encrypted export spike | Encrypt existing completed vault bytes with vetted library to separate output; free decrypt/verify into separate empty target, no overwrite of active saves. | Wrong key/tamper/truncation/oversize and byte-exact restore; format version/key-loss documentation; no plaintext leaks in artifacts. |
| F2: portable Windows persistence | Explicit portable root, unified save adapter/coherent snapshot generations and encrypted at-rest operation. Depends on #30 and F1b. | Legacy copy/readback unchanged; profile isolation; drive-letter/multi-PC/read-only disk/space limits/safe-eject/power-loss tests on supported filesystems; code rollback/new schema compatibility; restore and recovery drills. |
| F3: connected isolated lab | PostgreSQL migrations, authenticated HTTPS API, garden ACLs/invites, authority epoch migration, Linux sandboxing/VLAN; optional hardware auth experiment. | Real authentication/PKCE/challenge/replay/revocation tests; final-slot races; root-host threat review; network segmentation tests; observability, rate limits, restore/rotation drills. No public deployment. |
| F4: verified shared economy | Inventory conservation/reservations, unique source event IDs, receipts and scoped grants; migrate only approved trusted events. | Concurrent trade/duplicate-asset/clock-tampering/offline reconnect/refund/reversal/crash tests; ledger reconciliation. Keep unverifiable offline produce private. |
| F5: Steward, optional backup and simulated commerce | Reuse authority reporting projection; secure owner connector with fictional data first, protected separate Steward's Office; optional cloud ciphertext backup. | Owner authorization/audience/range/cohort tests, USD vs Rune reconciliation, no write tool; restore/export/cancel/delete tests; connector requirements verified. |
| F6: product pilot/release | Physical key and display compatibility, security verification and explicit approval. Marketplace/business/royalty features remain incremental #46 descendants. | Native Windows and appliance acceptance, independent security review, real recovery/migration exercise, approved operational support and release sign-off. No live payments without separate terms/platform/legal/security approval. |

## Migration and rollback rules

No bulk save rewrite now. Tests use fresh isolated XDG roots and fixture data. Later importer copies existing profile files into a staging generation; validates known schemas, checksums, IDs, support graphs, plant age and landscaping scope; encrypts; decrypts/readbacks; only then offers explicit adoption. Preserve original byte hashes and legacy backups outside new rotations. User chooses Garden binding after authentication. Local Rune/item history cannot prove shared provenance and cannot trigger starter grants. New schema readers must retain a tested compatible rollback path or stop offering older executable versions before migration; existing launcher rollback does not roll back data.

Recovery is separate from ownership transfer. Credentials rotate; Garden ID and one-time grant receipt persist. Neighborhood migration preserves Garden ID, local biological age and authoritative receipts, changes membership/epoch atomically and prevents two active writers. Stale backup restoration cannot revive revoked credentials, release reservations or undo a sale.

## Parallel gardening work

Continue #34/#44 independently of server work. Extend source-reviewed observations in the same Growing Guide, Louise and Backpack. Next implement optional soil observations and bounded moisture calibration only after a coherent persistent plant record is specified; test identical elapsed weather/watering history online/offline. Forecast probabilities cannot be treated as realized rain. Health causes remain uncertain without observations. Pollinator/wildlife advice precedes any modeled abundance/visitation; later model seasonal/species-specific habitat, pesticide uncertainty and biodiversity recognition without paid acceleration or incentives for plant death. Botanical field provenance and runtime approval remain distinct. Screenshot visible changes; art is not final until owner review.

## Coordination and current limits

Use #47 and #46 with the existing handoff event generator and agent registry; route P0 release, gardening and greenhouse PRs as existing work rather than duplicate claims. Separate worktrees/branches; preserve all histories. Source commits, actual tests, reviewed screenshots and precise blockers belong in milestone events. The prototype is not an online deployment or a replacement game. Linux-only evidence cannot close native Windows tests. Missing hardware, real authentication, verified offline value and release approval do not block software-only fixtures or independent gardening improvements.
