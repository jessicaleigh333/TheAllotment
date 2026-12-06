# Native Windows verification — 2026-12-06

Issues #30, #34 and #47; follow-up to draft #43. This report records native CI evidence, not a production release or physical USB acceptance.

## Observed failure and correction

The interrupted round already dispatched verification-only [run 47508531808](https://github.com/jessicaleigh333/TheAllotment/actions/runs/47508531808), source `18accbdec535ee96533e787a63293def56a92805`. On Windows Server 2025 it passed signed-updater protocol tests, disposable signing-key generation, Windows game/launcher/USB export and actual exported-game smoke. The first exported profile test printed `PASS: create local profile...`, but the workflow required `PASS `, so its success gate rejected the colon. Later save tests and artifact upload did not run. No production key or release was used.

Source `14e0167f8959dc5d6154e11df4c1b397aceb79ff` replaces that brittle gate with `distribution/tests/check_godot_log.py`. It accepts anchored `PASS:` and `PASS ` lines and rejects nonzero exit codes, explicit Godot errors and missing success. Two Python tests exercise real transcript prefixes and failure cases. It does not suppress game errors or weaken assertions.

## Native rerun

[Run 47601149543](https://github.com/jessicaleigh333/TheAllotment/actions/runs/47601149543), source `14e0167`, completed **SUCCESS** on a Windows Server 2025 runner with official Godot 4.6.3. Dispatch inputs were version `0.0.0-verification-only`, build `4`, `verification_only=true`, `draft_release=false`.

- PASS: native signed-updater protocol including first install, newer fixture release, rollback/downgrade checks, concurrent lock, interrupted pointer/tamper recovery, unchanged saves, offline launcher and live-game guard.
- PASS: disposable signing key, Windows game and launcher export, signed update assets and TEST ONLY package.
- PASS: actual Windows exported-game headless launch/exit.
- PASS: exported `verify_profile_entry`, `verify_local_vault`, `verify_climbing_vines` using separate disposable APPDATA roots.
- PASS: TEST ONLY labeling, checksums, both artifact uploads and transient private-key cleanup.
- SKIPPED as required: owner release-key read and draft-release creation.

Artifacts have GitHub retention limits and are disposable test packages, never distribution/release candidates. The signing key is intentionally transient. No release was published, no production payment occurred, and no main branch was merged.

## Still not verified

This Cloud host is Linux; no native Windows desktop, Wine, PowerShell or QEMU command was available, and no removable block device was exposed for acceptance. CI covers a native headless server runner. It does not establish interactive consumer-Windows installation, actual two-distinct-source-build manual update/rollback, Windows SmartScreen/Authenticode acceptance, moving a physical key between PCs/drive letters, safe eject/unplug, FAT/exFAT/NTFS controller durability, or a live production channel. Keep those #30 criteria open for an approved physical Windows/operator drill with disposable profiles and signed test build pair.

## Safe integration order

1. Review #48 architecture, then #49 baseline, #51 generations and #52 enrollment. Review #43 and this #53 verification fix together; #44 gameplay and #45 production40,000/editor450 pricing remain independent focused reviews.
2. Preserve the union of immutable `docs/ai-handoff/events/*.json` files and append actual registry histories. Resolve dispatch task lists by union; regenerate Markdown with `python -m tools.ai_handoff render`, then run `check`. Never pick one generated report side and discard source events.
3. The isolated integration branch `codex/47-round3-integration` source `75e3cd29c055008b179abb1cd4d753d75d55cdab` composes the completed #43–45/#48–52 runtime source and #50 reports. Runtime source merged cleanly; only reporting Markdown/dispatch needed reconciliation. It does not include this round's new security/persistence/inventory/plant changes.
4. That completed-source integration passed eight Godot suites on separate disposable roots: seed-to-sale, portable vault, production40,000 greenhouse, local vault, guides, all16 growth profiles, profiles and climbing vines. One first attempt ran before resource import finished and logged missing imported gardener resources; after import completed, the full eight-case rerun passed without script errors.
5. Combined authority/enrollment/backup/generation discovery ran47 cases:45 passed, one loopback test was sandbox-denied and one optional native snapshot test skipped. The two outstanding cases then passed with approved loopback execution and the actual Godot-created portable ZIP. This is complete47-case coverage across runs, not a clean single-run claim. Native media acceptance remains separate.
6. Recompose this round's new branches only after their focused reviews. Include cross-module witness/inventory/auth/save regressions and repeat the native job on the selected reviewed candidate. Require explicit owner review for any later main merge or release; no automatic merge is proposed.
