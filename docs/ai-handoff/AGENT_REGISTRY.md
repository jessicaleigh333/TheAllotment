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

## 2026-12-12 Botanical Exchange implementation

Project-local aliases below identify actual delegated agents observed in this session.
They do not identify external scheduled research agents, whose state was unavailable.

| Agent | Parent | Assignment | Status and observed evidence |
| --- | --- | --- | --- |
| exchange-primary | Owner session | Integrate Phase 1/2; signed packages/cache; review and PR handoff | Implemented updates, documentation and CI; independently ran the combined suite and 833/1,000-ID snapshot round-trips. |
| exchange-core | exchange-primary | Additive provenance/submissions/review service | Completed core/schema; reported 31 passing core tests, independently covered by combined suite. |
| exchange-core-tests | exchange-core | Adversarial core tests | Completed tests for invalid/hostile inputs, auth, conflicts, concurrency, failed publication and immutable history; reported 31 passing tests. |
| exchange-portal | exchange-primary | Local portal, scoped HTTP adapter, fixture credentials and transport tests | Completed portal/API and eight real HTTP tests; browser evidence recorded in the milestone. |
| exchange-audit | exchange-primary | Architecture/PR audit and independent adversarial review | Completed audit; independently reproduced and confirmed closure of identity, unrelated-database, deduplication and update-cache findings; seven updates tests passed. |

Original inputs, game files and external research schedules were not edited. The
primary session reviewed delegated changes; production integration and owner review
remain acceptance gates. See the generated milestone for exact final checks/PR.

## 2026-12-12 Botanical Exchange audit

| UTC date | Agent | Parent and assignment | Status | Evidence and verification |
| --- | --- | --- | --- | --- |
| 2026-12-12 | Exchange audit (project-local alias for the actual delegated audit agent) | Primary Exchange session; inspect main, #64/#62/#59, #60/#61 and botanical/central-service architecture without mutations to existing work | Audit completed; implementation review remains with the primary session | [Architecture audit](../BOTANICAL_EXCHANGE_AUDIT.md); connected GitHub source/revision reads. Prior runtime test claims are explicitly identified as reported evidence, not independently rerun by this agent. |
