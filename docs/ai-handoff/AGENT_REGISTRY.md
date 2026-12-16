# Agent registry

Track actual agents and their delegated assignments, not hypothetical roles or branches mistaken for agents. This is a maintained companion to the generated milestone reports; do not edit generated reports manually.

## Current roster

No individual subagent identities or assignments have been verified in the published handoff as of 2026-11-23. Populate from actual session evidence only. Use a stable project-local ID if a platform ID is unavailable; label it as locally assigned. Do not invent identities, activity, or test results.

| Agent ID | Display name | Specialty | Parent/delegator | Assignment ID | Status | Evidence |
| --- | --- | --- | --- | --- | --- | --- | --- |

## Issue #29 contribution

| UTC date | Agent | Assignment and contribution | Status | Evidence | Verification |
| --- | --- | --- | --- | --- | --- |
| 2026-11-24 | Codex (primary session) | Started the architecture audit, regression inventory and PR triage. No subagents were delegated. | Active | [Issue #29](https://github.com/jessicaleigh333/TheAllotment/issues/29), [draft PR #32](https://github.com/jessicaleigh333/TheAllotment/pull/32) | Reviewed source pinned to main. GitHub verified Windows and terrain ancestry. Runtime baseline remains pending. |

## Assignment and contribution history

Append one entry per material assignment or status transition. Preserve prior entries; correct errors with a linked follow-up.

| UTC date/time | Agent ID | Assignment ID | Task and outcome | Status | Deliverables / PR / commit | Verification / reviewer | Next action |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |

## Operating rules

- At delegation, record the actual agent, parent, specialty, scope and assignment ID. At milestones record observed status (assigned, active, blocked, completed, or cancelled), deliverables, checks, reviewer and remaining work. Distinguish reported completion from independently verified completion.
- Record multiple assignments for the same agent without replacing history. If a session cannot observe agent identities or historical activity, record that limitation; do not infer agents from branches or task titles.
- Update this registry alongside the existing milestone event and task PR; include a registry reference in the milestone changes or decisions. Preserve concurrent entries when integrating branches.
- Public repository: exclude private transcripts, credentials, personal data, internal sensitive identifiers and private links. Use reviewed project-local aliases where appropriate.
- The parent session is responsible for checking delegated work and reporting failures or unverified claims. The registry does not replace existing code review, test evidence, or owner approval.

## 2026-11-27 audit handoff

| UTC date | Agent | Assignment and contribution | Status | Evidence |
| --- | --- | --- | --- | --- |
| 2026-11-27 | Codex (primary session) | Finished all remote branch comparisons, ran isolated Godot/Python regressions, captured graphical evidence and reviewed #31 claim behavior. No subagents were delegated. | Completed audit, awaiting owner review | [Audit and evidence](../ARCHITECTURE_AUDIT_29.md), [#32](https://github.com/jessicaleigh333/TheAllotment/pull/32), [#31 review](https://github.com/jessicaleigh333/TheAllotment/pull/31#issuecomment-7227173966) |
## 2026-11-27 Windows verification handoff

| UTC date | Agent | Assignment and contribution | Status | Evidence |
| --- | --- | --- | --- | --- |
| 2026-11-27 | Codex (primary session) | Ran production-code launcher fixture suites, Windows-preset pack exports and isolated exported-game save/play checks. Recorded native acceptance steps. No subagents were delegated. | Linux checks complete, native and live release verification blocked | [Report](../WINDOWS_VERIFICATION_30.md), [#30](https://github.com/jessicaleigh333/TheAllotment/issues/30), [#33](https://github.com/jessicaleigh333/TheAllotment/pull/33) |

## Issue #34 execution

| UTC date | Agent | Assignment and contribution | Status | Evidence |
| --- | --- | --- | --- | --- |
| 2026-11-27 | Codex (primary session) | Rechecked Windows release gates, fixed and tested the HUD Settings regression, reconciled the three reporting branches and exercised the dispatch claim race. This session had no delegated assignments. | Locally tested and awaiting review. Native Windows evidence remains open. | [#34](https://github.com/jessicaleigh333/TheAllotment/issues/34), [HUD PR #35](https://github.com/jessicaleigh333/TheAllotment/pull/35) |

## 2026-12-12 Garden of Eden preview

Codex primary session completed the [playable increments and verification](../EDEN_PLAYABLE.md) from ad7bf19 through ae1854f0. No subagents were delegated. Native Windows playtesting remains open.

## 2026-12-12 · Owner-authorized growth resolver integration into main

The primary session reviewed the existing #71 implementation, prepared a focused main-based integration and verified the growth/scale/preview regressions. The helper, visual settings and preview are described in [the resolver guide](../PROCEDURAL_GROWTH_STAGE.md). No subagents were delegated. The broader Item Creator/workshop development history is outside this integration; native Windows/Godot 4.7 graphical acceptance remains open.

## 2026-12-13 · Owner organ-visibility and mesh-validation helpers

The primary session adapted the supplied helpers, added explicit grouped-model visibility with species-state overrides, and wired mesh checks into existing generation before caching. Tests cover actual nodes, malformed raw surfaces, real meshes and existing renderer regressions. See [the helper contracts](../PROCEDURAL_ORGAN_MESH_HELPERS.md). No subagents were delegated; no native graphical acceptance is claimed.

## 2026-12-13 · Whole-repository development audit

The primary session fetched and verified all 79 remote heads, inspected all 11 open issues/comments and 43 open PRs, compared branch ancestry/source paths, checked five clean pre-existing Cloud checkouts and recorded non-checkout merge previews. The [consolidated status](../DEVELOPMENT_STATUS_2026-12-13.md) distinguishes main, existing development work, prototypes and unfinished owner requirements. No subagents were delegated. No gameplay work or feature merge was performed; historical test evidence is distinguished from this audit's read-only checks.
## 2026-12-12 · Issue #68

Codex primary session implemented the [garden, Backpack and workshop playtest](events/issue-68-garden-workshop.json). No subagents were delegated. Linux Godot tests passed. Native Windows and Godot 4.7 review remain open.

## 2026-12-12 · Item Creator audit and #69 owner decisions

Codex primary session audited existing branches and the available clean checkout, reran three focused Godot suites, and recorded the [Item Creator audit](../ITEM_CREATOR_AUDIT.md). No subagents were delegated. Owner-machine uncommitted work was unavailable. Official catalog saving remains unfinished; this session changed documentation only.

## 2026-12-12 · Issue #69 implementation follow-up

The primary Codex session extended the existing creator to write the [official authored catalog](../ITEM_CREATOR_OFFICIAL_CATALOG.md), preserving legacy designs and the existing base catalog. Verification uses isolated Godot processes and a disposable Git checkout. No subagents were delegated. Native Windows/Godot 4.7 visual acceptance remains open.

## 2026-12-13 · Current-main creator/care integration

The primary session combined existing #68/#70 code with current main and its growth/organ/mesh helpers, retained both event histories, and corrected living-size controls across editor, save, model and metadata/placement paths. See [the integration handoff](../CREATOR_CARE_INTEGRATION.md) and its live PR for verification/merge state. No subagents were delegated; native graphical acceptance and the larger #60/#74/studio backlog remain separate.

The primary session subsequently verified PR #78 merged at `3a55bb2` after both final-head CI workflows passed, confirmed exact merge-tree equality and ancestry of both development/helper sources, and retained selected real acceptance logs. Main now includes the creator/care increment; future sessions should not rebuild or reintegrate it. No additional gameplay changes or delegated agents were introduced by this merge record.


## 2026-12-15 · Reusable actual-game visual playtesting

The primary Codex session confirmed native 1920×1080 Godot rendering before implementing the independent capture workflow, reused the existing playable build, and added isolated screenshot/metadata/archive tooling plus GitHub capture/publication jobs. No subagents were delegated. Shared-desktop click/type controls were unavailable; actual X11/OpenGL viewport rendering was verified on private graphical displays instead. See [the screenshot workflow](../screenshots/README.md), its reviewed latest gallery and the milestone for exact commits/checks/access limitations.

## 2026-12-16 · Comprehensive visual gameplay inventory

The primary Codex session expanded the existing workflow into 247 actual Full HD screenshots with permanent IDs, seven numbered categories, per-image source/version/date metadata and 22 explicit gap/limitation rows. It preserved the earlier archive, verified isolated official catalog writes in a separate temporary Git checkout, tested targeted regeneration and retrieved the published index/manifest/PNG through GitHub. No subagents were delegated. See [the visual index](../screenshots/latest/VISUAL_REVIEW_INDEX.md), [dated findings](../screenshots/AUDIT_NOTES_2026-12-16.md) and [PR #85](https://github.com/jessicaleigh333/TheAllotment/pull/85). Gameplay, original catalog and normal saves are unchanged; main integration, native Windows and owner art acceptance remain separate.

## 2026-12-16 · Hybrid dressing-room visual refresh

The primary Codex session reused this capture workflow against the separate #82 implementation in [PR #90](https://github.com/jessicaleigh333/TheAllotment/pull/90), reviewed 14 new native views, fixed RGB label spacing on that feature branch and regenerated four affected IDs. The latest mixed-source inventory now has 261 screenshots with immutable first/refresh archives; the older 24/247-view archives remain unchanged. No subagents were delegated. The supported targeted group is `dressing_room`; historical avatar scenarios remain identified by their original revision. The [milestone](events/visual-dressing-room-261-tested.json) records sources, review findings and remaining art/platform scope.

## 2026-12-16 · Soft avatar screenshot refresh

The primary Codex session extended the existing targeted workflow with AL-01-068–071 and refreshed the full 18-state dressing-room group after the owner-authorized lighting/framing/fit work in #90. No subagents were delegated. The mixed-source gallery contains 265 actual Full HD-or-higher images with per-image provenance; older images/archives retain their own dates and review status. Original saves and catalog data remain protected by disposable test copies. See [the workflow](../screenshots/README.md), [dated findings](../screenshots/AUDIT_NOTES_2026-12-16.md) and [PR #85](https://github.com/jessicaleigh333/TheAllotment/pull/85).

## 2026-12-16 · Face/body screenshot refresh

The primary Codex session continued the reusable #85 workflow after the owner-requested face/body improvements in #90. No subagents were delegated. AL-01-072 adds a labelled native torso/hand inspection fixture and the 19-state group refresh retains previous archives/provenance. The assembled inventory now has 266 actual Full HD-or-higher PNGs. Normal saves/catalog files remain protected by disposable copies; production character and owner art approval remain separate.
