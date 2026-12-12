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

## 2026-12-12 · Issue #68

Codex primary session implemented the [garden, Backpack and workshop playtest](events/issue-68-garden-workshop.json). No subagents were delegated. Linux Godot tests passed. Native Windows and Godot 4.7 review remain open.

## 2026-12-12 · Item Creator audit and #69 owner decisions

Codex primary session audited existing branches and the available clean checkout, reran three focused Godot suites, and recorded the [Item Creator audit](../ITEM_CREATOR_AUDIT.md). No subagents were delegated. Owner-machine uncommitted work was unavailable. Official catalog saving remains unfinished; this session changed documentation only.

## 2026-12-12 · Issue #69 implementation follow-up

The primary Codex session extended the existing creator to write the [official authored catalog](../ITEM_CREATOR_OFFICIAL_CATALOG.md), preserving legacy designs and the existing base catalog. Verification uses isolated Godot processes and a disposable Git checkout. No subagents were delegated. Native Windows/Godot 4.7 visual acceptance remains open.

## 2026-12-12 · Development integration and issue #61 audit

The primary session verified green checks and integrated PR #70 into its development target `codex/68-playtest` at `ac9b0c8`, then inspected live #61/#60, PR #59 and existing rendering/profile foundations. Findings and boundaries are in the [#61 audit](../BOTANICAL_GENERATOR_AUDIT_61.md). No agents were delegated, no botanical generator was implemented, and no new runtime/performance evidence is claimed.

## 2026-12-12 · Owner growth-helper implementation

The primary session adapted the supplied helper into [ProceduralGrowthStage](../PROCEDURAL_GROWTH_STAGE.md), wired it into existing woody art/cache/model paths, and added dormancy/foliage controls to the existing showcase. No subagents were delegated. Tests exercise resolver inputs, geometry/cache behavior, scale, shared simulation/save state and preview controls. Visual/native Windows acceptance remains open.
