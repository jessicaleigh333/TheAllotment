# Beta preparation

The current target is a reviewable **private/offline gardening beta**. A public online economy/community beta is a separate release scope. This document is a working checklist, not a certification or permission to merge/release.

| Increment | Current work and next gate |
| --- | --- |
| Terrain & Water #92 | First sculpting increment on `feat/92-terrain-sculpt`: raise/lower/smooth/level, undo, picking/physics, protected content and saved elevations. Test/visual evidence: [terrain handoff](TERRAIN_SCULPT_92.md). Follow-up `feat/92-contained-ponds` adds confirmed fill/drain, clipped shorelines and stable pond saves; [pond handoff](PONDS_92.md). Review the stack; channels/waterfalls remain later. |
| Plant care #68 | Implemented on `feat/68-compact-plant-care`: existing actions, selection, keyboard/focus and restart tests; [care handoff](COMPACT_PLANT_CARE_68.md). Current estimated water remains neutral until verified bands exist. Owner/native acceptance remains open. |
| Soil/winter growing #60/#74 | Review existing [PR #80](https://github.com/jessicaleigh333/TheAllotment/pull/80), then bind real pots/substrate/root conditions and affordable heating/germination/move/repot/save flow. Do not rebuild the merged creator/care foundation. |
| Current playable integration | Review weather [#83](https://github.com/jessicaleigh333/TheAllotment/pull/83) before its seed-to-sale follow-up [#84](https://github.com/jessicaleigh333/TheAllotment/pull/84). Keep active avatar and screenshot branches intact; test one deliberately combined candidate before distributing it. |
| Local beta acceptance | Fresh profile and returning save; owner garden playthrough; actual Windows install, two-build update/interruption/rollback, retained saves and offline launch; target-hardware performance; accessible exit/cancel paths; backup/recovery; no SCRIPT ERRORs. Reuse #30 evidence and record what was actually rerun on the final candidate. |
| Community features #96 | Local/mock prototype first: map, optional registration, one actual/local own-garden node, no invented population; optional quiet chat and correspondence. Real services need their documented auth/privacy/moderation and deployment review. |
| Exchange #95 | Reuse botanical IDs and authoritative ledger boundaries; truthful empty/low-liquidity states. Do not mistake private prototype Runes or mock trades for a live market. |

Each increment uses its own branch/PR and existing milestone process. No automatic merges, live payments, service activation or beta publication. Art and actual beta builds need owner review after a concrete candidate exists. All unrelated working terrain, paths, plant growth clocks, stable IDs and saves are preserved through focused changes and regression tests.
