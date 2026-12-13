# The Allotment — consolidated development status, 13 December 2026

**Subsequent integration:** [PR #78](https://github.com/jessicaleigh333/TheAllotment/pull/78) merged the existing creator/care branch into main at `3a55bb2`, with living-size corrections and green combined CI. See [the current integration handoff](CREATOR_CARE_INTEGRATION.md). The main/development split below describes the earlier audit snapshot, not current main after #78.

This audit answers what exists, where it exists and what remains. It is a repository/issue audit, not new gameplay development or a release certification. Snapshot main: `73cab7688fd61ca9ed2f3767c4d9a3c22a6fcfc8`. Live PR state supersedes this dated report.

## What was pulled and checked

- Fetched all **79 live remote heads**, then verified the set against `git ls-remote --heads`. No tracking-only leftovers were counted.
- Reviewed all **11 open issues**, their comments, all **43 open PRs**, historical merged PRs, branch ancestry and changed paths. Read the active gameplay, research, estate, Windows and security handoffs and inspected corresponding code paths.
- All **five pre-existing Cloud checkouts were clean**, including untracked files. The initial checkout remains an old `a204d93` snapshot; newer work is in separate checkouts. Preserved all of them and created a fresh audit checkout from current main. Owner-machine edits, unpublished branches and unrelated external sessions are unavailable.
- **38 branch heads are contained in main; 41 are not.** Of the 43 open PRs, **16 have their exact heads already contained in main**. These are #1–#16: reconcile their open metadata, do not reimplement or reapply their code.
- Full lists and commit IDs: [every branch and open PR](DEVELOPMENT_INVENTORY_2026-12-13.md). [Machine-readable snapshot](development-status/2026-12-13.json) includes check summaries, issue-comment links and non-checkout text merge previews. Counts precede publication of this audit PR.

## The most important finding: development is split

The game on **main** and the game on **`codex/68-playtest`** contain different completed increments. #70 merged the official Item Creator into that development branch, not main. The later growth/organ/mesh helpers were integrated separately into main through #72/#75. Selecting main therefore does not expose the existing Item Creator.

The older **`dev/tonight-unified-2026-12-12`** / #66 combines estate selection, four-variety harvests, the atrium and research tooling. It predates the #68 workshop/creator work and the latest main helpers. Its name is not evidence that it includes the latest work. It also uses an isolated Tonight Test save directory and test profile; do not confuse those with normal player saves.

Do not start replacements for any of these systems. Integration, current-owner requirement reconciliation and combined acceptance are the immediate gaps.

To access the existing Item Creator, run the game project from **`codex/68-playtest`** in the development checkout, open **Inventory/Backpack**, and choose **+ Create New Item**. Select an existing item and choose **Edit Item** to revise it; **Save Changes** updates that record and **Save as New Item** duplicates it with a new identity. Development access is unrestricted. These controls write the official tracked `data/items/catalog.authored.v1.json`; they are not present in main, and exported builds explicitly refuse official-catalog writes rather than silently saving a private substitute.

## Feature state

| Area | In main now | Existing elsewhere | Still needed |
| --- | --- | --- | --- |
| Playable foundation | Nine-wedge courtyard, local profiles/title, avatar, free shop/backpack and placement, surface painting, weather, elapsed-age growth, vines, vault, starter care/harvest/Diary | Additional progression and estate integrations | Preserve terrain, IDs and saves; native/visual acceptance and remaining gameplay below |
| Growth/rendering framework | Existing 16 runtime profile IDs; original procedural meshes, materials, three LODs/cache; growth appearance resolver; explicit grouped-organ API; mesh validation gate | #61 audit and scientific research profiles | Full canonical species adapter, tree/flower/fern slice, persisted variation, appropriate seasonal/pruning/harvest visuals and rendered performance. Organ API does not split legacy batched plants |
| Official Item Creator, #69 | **Absent from main** | Functional on `codex/68-playtest` (`ac9b0c8`, #70): create/edit/duplicate, live preview, tracked `catalog.authored.v1.json`, cross-profile records and restart/export-limit tests | Integrate with main, preserve both event histories and test the combined result; reconcile newer studio/scale/texture requirements |
| Bed/pot/greenhouse starter care | Main's existing ground-plant care, planting and placement foundation | #68 branch has elevated-bed/container/greenhouse starter care, actual moisture writes and click targeting | Full freely arranged containers, multi-seed instances, substrate/roots/volume, fill/repot/transplant conservation and genuine climate parity |
| Lantern/fountain | Existing decor and main's earlier lighting controls | #68 real warm budgeted light/flicker and animated fountain streams/ripples/audio | Integrate; native performance/animation review; larger correctly scaled fountain variants and owner-requested size panel |
| Candle/production | General asset/catalog foundations | #68 pillar candle editor plus simplified hive → honey/wax → candle → local stall sale/receipt | Modular holders/drips/material parts, versioned seeded curated SKUs, 30 lighting families and full production chain/ecology. Current prototype is not complete manufacturing |
| Shared studios/material library | Avatar and catalog/preview primitives | Generic creator on #68 | Physical cottage routes, common themed studio UI, tailor/chandler first, per-component materials, custom PNG/mask library, universal finishes/glow, safe Blender round-trip and functional manufacture |
| Winter greenhouse, #74 | No complete working winter pot/climate loop found | Starter indoor plants and pot support on #68; physical atrium in #45/#66 | Affordable freely placed pots, soil fill, actual root-zone conditions, heater/mat, species-evidence germination, move/repot/reopen/harvest; independent structures and bounded offline climate |
| Water/soil, #60 | Existing real-time/weather/care foundations and estimates | Scientific reference on research branch; no complete evidence-aware P0 water-balance implementation found | Typed deterministic conserved water model, shared soil storage, sourced/fallback inputs, offline equivalence and container/greenhouse integration |
| Garden Builder | Existing shovel ground-pattern/surface editor and placement | Existing support/stacking and #68 container work | Expand **that shovel menu** with containers/beds, terrain shape and water features. Height brushes, undo/redo, terrain/collision/nav persistence and stream spline/flow remain unfinished |
| Greenhouse atrium, #42 | Structural staging study | #45 playable acquisition/placement/traversal/save, 40,000-Rune target and explicit 450 editor test flag; also #66 | Review/integrate existing implementation, final materials/entry/camera/visual acceptance. Luxury atrium must not block affordable #74 winter growing |
| Personal estates | Current main retains legacy Garden 01 editing model | #64/#66 choose starter wedge, acquire additional original parcels, open owned boundaries, landscaping and migration/backup work | Review and combine safely; private estate versus shared neighborhood modes/entitlements must remain explicit. Unlimited expansion and rare-feature discovery are not implemented |
| Harvest progression | Starter basil/cosmos care/harvest/sales/Diary | #44 more discoverable seed-to-sale UI; #56 adds existing lavender/daisy harvest loops | Review/integrate these increments and reconcile market/store overlaps. Prototype yields/prices are not approved scientific or production economy data |
| Botanical catalog | 833 research registry IDs and merged foundation; runtime profiles remain a separate layer | #59 has **1,000 unique IDs**, current `e5f4add`, integrity CI green | Review source/confidence/identity changes and import through existing pipeline. Registry still marks 3D models not started/gameplay not integrated; 1,000 records are not 1,000 models or approved simulation profiles |
| Botanical Exchange | Existing research foundation | #65 evidence/review portal, signed packages and offline cache, reported tested | Review/integrate; scientific verification, canonical identity resolution, authenticated production adapters, Field Guide integration and later rewards remain gated |
| First arrival/Louise/Dino/pets | Existing Louise Help, title and local-profile flow; dog title art is a reference | Owner instructions in #68 comments; no corresponding in-world Dino/onboarding/pet-studio implementation found in fetched code | First-run state machine/tour/wedge choice, giant gentle adult shepherd, positive bond/rest/greeting/bowls, voluntary non-destructive fetch, persistent toy custody/storage and pet studio |
| Economy/online/Garden Keys | Private local prototype wallet remains **1,250**, free acquisition remains prototype behavior; installer/vault foundations | #48–#63 architecture, ledger, portable/encrypted saves, enrollment, WebAuthn, witness fencing, custody and Steward prototypes | Reviewed dependency integration, production authority/authentication/witness/security/native acceptance, trusted economic issuance. No automatic conversion of local assets, no real payments/deployment |
| Windows release, #30 | Existing signed-updater/launcher code and merged earlier fixtures | #43 pin/verification mode; #53 actual native disposable-key Windows CI; #62 combined evidence | Reconcile main's 4.7 project marker with 4.6.3 tooling; current-source native install/two-build update/interruption/rollback, physical media, secure helper packaging and approved public channel |

### A concrete creator reconciliation issue

The #68 editor currently exposes width/height/depth across its templates, and its model path applies saved design scaling. The newer owner instruction explicitly forbids arbitrary resizing of living plants and wildlife; wearables require fit controls. Preserve unrestricted **access** while restricting inappropriate size parameters by asset domain. Reuse existing species dimensions and scale containers independently. This needs correction/retest during integration, not a duplicate creator.

## Latest owner requests that were missing from the old generated backlog

The complete source links are in the snapshot's comment index. These were reviewed as current requirements, not treated as implemented features.

1. **Winter propagation, #74:** prioritize an actual affordable pot/soil/heater-or-mat sowing loop over advanced equipment/art. Unheated greenhouse can remain cold; air and root temperature are distinct. Preserve plant/container instance IDs across moving/repotting, actual moisture/substrate, no double stock, real elapsed time and deterministic offline replay. Soil mixing conserves volume/materials, preserves uncertainty and does not treat pH as a simple linear average.
2. **Cottage manufacturing studios:** reuse one framework in compact walk-up cottages in the middle ring. Tailor, chandler, potter, carpenter, glassmaker, smithy, florist, Honey House, herbalist, nursery, wildlife and pet studio; optional architecture/textiles within capacity. Measure space and preserve center flowers, walking ring and access. Initial complete vertical slices are tailor/chandler; enabled controls must work. Existing generic creator is a foundation, not these completed studios.
3. **Shared textures/finishes:** original Procreate PNG import, stable official texture IDs/provenance, safe paths/formats, component slots, tiling/rotation/offset/tint, optional maps and emission masks; whimsical/neon/ornate/cottagecore/rustic choices remain independently mixable. Persist and reuse across studios. Distinguish emissive surfaces/bloom from budgeted real lights; respect reduced motion. Blender is optional offline authoring, never a player dependency.
4. **Size/fountain:** proportion-locked continuous scale plus actual dimensions/presets where appropriate, explicit variants versus existing-entry edits, scale references and auto-framing, correct water/collision/anchors. The proposed 0.3/1.5/3/6/10 m fountain diameters and 25–400% ordinary-object slider are illustrative/configurable, not approved universal sizes or a reason to reshape the plaza.
5. **Builder:** expand the existing **shovel** entry, preserve current Surface/Paths painting, and add containers/beds, terrain, water, structures and decor/inventory. Owner testing is free with future configurable costs. Containers precede terrain/stream slice. No redundant toolbar button, silent plant loss, forced slots, unsupported irrigation claims or automatic plaza changes.
6. **First-run onboarding:** New Game per profile/save only: skippable Louise letter, optional real-UI tour, starting garden selection, resumable/idempotent progress, later actual in-engine arrival camera/cloud polish. Returning saves bypass; replay never resets gardens or grants resources twice. Reduced-motion, readable text and offline flow matter. Point only to functional controls.
7. **Dino:** canonical title-art German Shepherd, giant but gentle adult, owner-reviewed scale, recognizable rig/animations and navigable gates. Bounded positive bond/stamina, short excited greeting followed by calm behavior/rest/shade during building; no starvation/death/guilt, compulsory care, plant damage or blocking. Existing local/private dog assets outside fetched code were unavailable.
8. **Fetch and persistent pet products:** voluntary context-weighted return/keep-away/chew/search/alternate-existing-toy outcomes; stable ownership and atomic inventory/ground/mouth/basket transitions, no conjured or stolen objects. Pet studio working name **The Hound & Home**, using shared catalog/editor/material systems: bed/house/bowl/stick/treat first, then broader families, with actual rest/drink/fetch/storage behavior. Safe fictional approved treat recipes, no real nutrition claims or unsafe decorative materials passed off as edible food.

Development/owner access stays unrestricted and free where the owner specified it. Future profession/player restrictions remain separate. Preserve scientific facts, realistic living-plant scale, existing terrain, IDs/saves, original artwork/provenance and the offline/private versus authoritative/shared economy boundary.

## Every open issue: remaining disposition

| Issue | Current assessment |
| --- | --- |
| [#74](https://github.com/jessicaleigh333/TheAllotment/issues/74) | New immediate playable priority; full winter/container/climate loop remains unfinished. Existing components must be reused |
| [#69](https://github.com/jessicaleigh333/TheAllotment/issues/69) | Core official authoring acceptance implemented/tested in #70, on development only. Integration, newer-domain controls and native review remain; do not rebuild |
| [#68](https://github.com/jessicaleigh333/TheAllotment/issues/68) | Some P0/local production work exists on #68 branch. Expanded comments add substantial studios/builder/onboarding/Dino scope; umbrella remains open |
| [#61](https://github.com/jessicaleigh333/TheAllotment/issues/61) | Main helpers merged/tested. Complete scientific visual adapter and tree/flower/fern acceptance remain open |
| [#60](https://github.com/jessicaleigh333/TheAllotment/issues/60) | P0 numerical water/soil implementation and evidence-aware fixtures remain needed; coordinate directly with #74 |
| [#47](https://github.com/jessicaleigh333/TheAllotment/issues/47) | Extensive software-only prototypes, not deployed/approved production neighborhood security. Hardware/physical/recovery/witness/authority gates remain |
| [#46](https://github.com/jessicaleigh333/TheAllotment/issues/46) | Decisions/specification and fictional authority prototypes exist. Production economy, realistic price migration, businesses/royalties/employment and live services remain phased. Keep local 1,250 and future one-time authoritative 1,000 distinct; no reset/retroactive charges |
| [#42](https://github.com/jessicaleigh333/TheAllotment/issues/42) | Existing #45/#66 asset/acquisition/traversal work needs integration and art/native acceptance, not a new greenhouse model |
| [#34](https://github.com/jessicaleigh333/TheAllotment/issues/34) | Much original HUD/growth/care/Diary/courtyard work merged in #35–#41. Queue/checklists need current reconciliation; native and progression/integration work remain |
| [#30](https://github.com/jessicaleigh333/TheAllotment/issues/30) | Native disposable-key CI exists; interactive, physical, final-current-source and production-channel acceptance remain. Do not say Windows was never tested |
| [#29](https://github.com/jessicaleigh333/TheAllotment/issues/29) | Original audit #32 already merged. This report refreshes the old snapshot. Remaining historical acceptance/issue bookkeeping should not trigger another foundation rebuild |

## Existing PR work to review rather than replace

- **#1–#16:** exact heads are already ancestors of main; 16 stale-open review records. Closing/reconciling metadata is housekeeping, not 16 missing implementations. No PRs were closed in this audit.
- **#43/#53:** editor pin and Windows evidence/gate work. Native run [47601149543](https://github.com/jessicaleigh333/TheAllotment/actions/runs/47601149543) was independently confirmed successful at source `14e0167` (6 December). It predates current rendering changes and is not interactive/physical acceptance.
- **#44/#56:** seed-to-sale guidance and additional existing-variety harvests. **#45:** playable atrium and pricing. **#64:** private estate/migration. **#66:** older combined playable test candidate. These overlap market/placement/profile/vault code and need deliberate combined testing.
- **#59:** currently 1,000-ID research branch `e5f4add`; integrity CI green, no generator or automatic biological approval. **#65:** Exchange provenance/review/signed-update code `f8a6911`; Field Guide and production scientific/authentication integration remain incomplete.
- **#48 → #49 → #51 → #52:** architecture → fictional authority/export → portable encrypted generations → enrollment. Then **#54** WebAuthn, **#55 → #58** independent-witness/custody-sales, **#57** Steward and **#63** active-save encryption. **#50/#62** consolidate evidence, not an alternative production release. Use their own detailed dependency/recovery contracts. Green `validate` can mean handoff checks only; it is not a security certification.
- **#22–#27:** separate design/concept work, not six completed live greenhouse structures. **#18:** older research intake with data partially represented by the merged foundation; compare exact current data before integrating or closing.

## Merge/integration findings

Non-checkout `git merge-tree` previews against snapshot main found:

- #68 branch: conflicts in AGENTS/registry/generated handoff documents only; no source-file text conflict in that preview. Preserve event unions and regenerate reports, then run combined creator/care/helper/scale/save tests. A text-clean source merge is not acceptance, and newer owner domain/size requirements still need reconciliation.
- #66 and #64 individually versus main: reporting-document conflicts. #59 versus main: text-clean. #65 versus main: reporting-document conflicts. These results are not permission or proof to merge research/security work.
- **#68 plus #66 together:** real code conflicts in catalog, placement, model, Market screen/store, stacking and item-catalog test, plus report history. This is why blindly pulling the older combined branch is not a safe substitute for current integration.

All 79 heads and 43 open PRs were compared. Focused source inspection covered the active owner-priority and prototype work; this is not a line-by-line security review of every unmerged commit. Original paths/ref histories and working trees were preserved.

## Recommended execution order

1. **Recover one current playable integration:** review/reconcile #68 + current main, lock living-plant/wildlife scale controls to data, union reports and run combined regression/old-save checks. This recovers existing Item Creator and care work without rebuilding. Keep #66's estate/harvest/atrium changes as a deliberate follow-on integration, not a force overwrite.
2. **P0 scientific foundation + owner winter slice:** implement #60's bounded conserved water/soil path and #74's affordable pot/mix/root-temperature/heater-or-mat sow/water/move/repot/reopen loop with explicit species evidence/fallback. No luxury-atrium dependency or production time acceleration. Preserve free owner testing.
3. **Shared creator/builder foundations:** official texture/material library, non-living size/variant policy and scaled fountain; expand the existing shovel with functional containers. Then common cottage routing and complete tailor/chandler slices, rather than many fake finished screens. Terrain height/undo and stream slice follow working containers.
4. **Botanical visual slice:** reviewed canonical adapter and existing tree/flower plus a reviewed fern, with stage/season/scale/determinism/save/fallback evidence and rendered measurements. The helpers already merged into main are reused.
5. **First-run onboarding and Dino/pet slice:** state machine/letter/tour first; add only functional tutorials. Dino recognition/rig/navigation/positive care/rest, then stable bowl/toy custody/fetch and pet studio families. Preserve no-damage/no-punishment rules.
6. **Continue native release verification in parallel where available:** #43/#53 and current-source Windows/native/physical acceptance, two builds/update/rollback and approved channel. Release blockers stay visible even when unavailable here.
7. **Review independent data/prototype integrations in dependency order:** #59/#65 research, #44/#56 progression, #45/#64 modes, and #48–#63 security/economy. Production auth, nonrollbackable independent witness/quorum, secure unlock/recovery packaging, physical Garden Keys, trusted shared issuance and security review remain gates. No live payments, automatic private-wealth import, deployment or purchase is part of this audit.

The automatic dispatch map currently routes only #29/#30. Its routing metadata does not cover the newer #60/#61/#68/#69/#74 priorities; update it only after defining concrete reviewable tasks/claims. Source issue comments and this current reconciliation take precedence over old generated "next" lines.

## Verification and limits

No gameplay code changed and no feature branch was merged by this audit. Current main's game/tool/workflow tree was compared with tested #75 head `897b6d9` and found identical. Its prior 16-suite Godot/48-test Python/CI evidence is reused, not claimed as a fresh all-branch run. Confirmed live GitHub states, exact ancestry, registry counts, native run metadata and six text merge previews. This documentation update uses handoff validation and whitespace checks.

No fresh screenshots, real-world frame-rate/memory benchmark, owner-machine Windows test, physical-device acceptance or external scheduled-process inventory was performed. The repository was fetched completely; unpublished local work elsewhere cannot be inferred from it.
