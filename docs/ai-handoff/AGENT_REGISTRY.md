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

## 2026-11-30 Founding Nine parallel assignments

Project-local aliases below represent actual delegated agents in this session; root verifies deliverables before final reporting. Separate worktrees prevent overlapping game edits. Earlier history above is retained.

| Agent alias | Delegator | Assignment | Observed status | Deliverable / verification | Next |
| --- | --- | --- | --- | --- | --- |
| primary | Owner | #47 architecture, #46 crosswalk, coordination and encrypted export spike | Active | `docs/founding-nine/`; architecture reviewed by security-review | Publish architecture before prototype handoff |
| windows | primary | #30 / #43 release reconciliation and isolated tests | Active | Existing updater/PCK/save suites reported passing on Linux; native Windows pending | Review verification-only workflow and publish on #43 |
| gardening | primary | #34 / #44 sourced soil, health, weather, Louise, pollinator/wildlife guidance | Tested locally | Seven Godot suites reported passing at abf2c9f; no save schema change | Publish on #44; visual evidence pending |
| ecology-sources | gardening | Read-only source review for gardening guidance | Completed by agent report | Three RHS source URLs checked; no implementation edits | Field provenance remains research-only |
| atrium | primary | #42 / #45 canonical 40,000 Rune target and explicit test acquisition | Active | Existing market/catalog/save paths reused | Complete tests and publish #45 |
| security-review | primary | #47 read-only seam/threat review, then local F1 service prototype | Active | Reviewed save/profile/updater/market code and ADR; clear private/shared value boundary | Fictional loopback-only ledger/identity prototype and invariant tests |

These are manual owner-authorized resumptions of #43–45, not automated takeover of an active remote worker. No prior worker is running in this session. No automatic deployment/merge was performed. Each branch publishes its own event; primary integration will preserve all branch histories.

## 2026-11-30 prototype delivery and primary verification

| Agent alias | Delegator | Assignment | Observed outcome | Evidence / review | Next |
| --- | --- | --- | --- | --- | --- |
| security-review | primary | F1 fictional nine-garden identity/ledger/reports | Completed local spike | Original10ef518, integratedebf33a9; primary reviewed source and reran9 tests incl crash/concurrency/HTTP | Real auth/recovery, invitations and fenced migration remain later phases |
| encrypted-export | primary | F1b authenticated vault-byte export | Completed local spike | Originalb5200ce, integratedd709d32; primary reviewed source and reran12 tests; agent round-tripped actual isolated Godot ZIP | Portable encrypted working-save adapter and native filesystem tests |
| primary | Owner | Integration review and public handoff | All21 prototype tests and4 handoff/dispatch tests passed | [Draft #49](https://github.com/jessicaleigh333/TheAllotment/pull/49), reviewed800×480 dashboard screenshot | Preserve production approval gates; no main merge |

The primary's first combined test run in the default sandbox passed20 checks but HTTP socket creation was denied; the same21-test suite passed with approved loopback execution. No live service was exposed. Source credentials/DB fixtures and decrypted snapshots stayed in temporary directories outside Git.

## 2026-11-30 primary reconciliation checkpoint

| Agent alias | Outcome verified by primary | Review/source | Remaining assignment |
| --- | --- | --- | --- |
| windows | Source reviewed; fixture/PCK/save evidence and verification-only workflow gates inspected | #43 code22ab104, handoff414a163 | Native Windows two-build acceptance; no workflow dispatched |
| gardening | Source reviewed; primary independently reran guide/Diary after resource import | #44 codeabf2c9f, handoff790da74 | Graphical UI preview and optional soil/health model |
| gardening-ecology-sources | Actual read-only delegated review reported by gardening | #44 sourced RHS guidance | Research-only status preserved |
| atrium | Source reviewed; primary independently reran default40,000 gameplay suite | #45 code7794ca9, handoffb4cf162 | Manual art/camera review; no retroactive save charges |
| security-review | Primary reviewed service; independently reran9 invariant/HTTP tests and inspected screenshot | #49 serviceebf33a9 | Real auth/recovery/migration and shared inventory |
| encrypted-export | Primary reviewed crypto format and reran12 tests | #49 encrypted exportd709d32 | Coherent working-save adapter and native filesystem tests |
| windows (second assignment) | Combined architecture/#43/#44/#45 source composed without gameplay edits;8 targeted Godot tests passed (agent report) | Local review9373ad3, `/tmp/allotment-integration-checks/`; no push/main merge | Preserve every event and regenerate reports when merging reviewed PRs |

All delegated deliverables above are complete for this session's bounded scopes. Security review was internal development review, not production certification. The Founding Nine prototype and screenshot are in dependent draft #49. No GitHub Actions success is asserted: workflow-run queries returned no runs. Native Windows and game graphical screenshots remain pending; the dashboard image is actual headless Chromium evidence.

## 2026-11-30 portable encrypted generation assignment

| Agent alias | Delegator | Assignment | Deliverable/status | Verification and next gate |
| --- | --- | --- | --- | --- |
| portable_saves | primary | Issue #47 assignment3: portable coherent encrypted generations | [Draft #51](https://github.com/jessicaleigh333/TheAllotment/pull/51), source e243aaa, stacked on #49 | 27/27 backup/generation tests; actual isolated Godot capture+existing vault regression; native Windows/media and encrypted active-save adoption pending |
| architecture_review | primary | Independently review save boundary before fictional enrollment | Exact e243aaa source review and independent27/27 test run PASS; extra-file/restore/recovery findings corrected before freeze | Gate supports fictional scoped-enrollment contract tests only; production/F2 acceptance remains open |

Aliases identify actual delegated agents in this session. Portable source snapshot stays in disposable test data and is not committed. A first push auto-review rejection was resolved by verifying the exact public canonical remote, authenticated push permission, reviewed source-only payload and the owner's explicit reviewable-PR instruction; the same push then succeeded. No release, deployment, automatic merge or game save upload occurred.

## 2026-12-05 resumed scoped enrollment

| Agent alias | Parent | Assignment | Observed outcome | Verification / next |
| --- | --- | --- | --- | --- |
| resume_enrollment | primary | Resume preserved #47 scoped enrollment after reviewed save boundary | Runtime source095c4da; local20/20 tests PASS; history preservation697a655 | Independent resume_review reviewing; GitHub publication blocked by automatic approval review citing no-cloud-upload instruction |

No live credentials or saves used. A canonical public-remote/explicit reviewable-PR evidence check preceded the same rejected push retry. No workaround upload, release, deployment or main merge was performed. Explicit source/handoff publication approval remains necessary.

## 2026-12-06 coordinator witness continuation

| Project-local agent alias | Delegator | Assignment | Observed outcome | Evidence | Next |
| --- | --- | --- | --- | --- | --- |
| finish-fencing | primary | Resume interrupted coordinator-safety lane; cloned/restored coordinator and financial consistency | Implemented and locally tested; independent combined review pending | Runtime a675cca, draft #55; 35 combined authority/enrollment/witness tests pass, including 15 new adversarial cases | Integrate inventory and WebAuthn; independently verify real witness trust/restore boundary before production |

The interrupted lane's untracked witness draft was preserved and completed. The alias identifies an actual resumed delegated agent; no unavailable prior activity is inferred. Tests use fictional disposable databases only. The expected cloned-witness fork is an explicit production blocker, not a successful distributed-safety claim.

## 2026-12-06 shared inventory continuation

| Agent alias | Delegator | Assignment | Observed outcome | Evidence / review | Next |
| --- | --- | --- | --- | --- | --- |
| finish-inventory | primary | Resume interrupted shared-inventory prototype, preserve partial source and add atomic peer sales/security tests | Source tested; draft published | Runtime2646f47, compositiona0ff89e, draft#58;19 inventory+5 actual witness-composition cases PASS; combined59/59 authority/enrollment/coordinator/inventory PASS with approved loopback | Primary independent review, production witness and shared growth/harvest source validation remain gated |

This alias represents the actual resumed delegated agent; it does not claim earlier interrupted implementation or physical/native verification. All new fixtures are temporary fictional databases. No main merge, release, payment or public deployment.
