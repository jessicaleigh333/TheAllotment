# Existing creator/care work integrated with the current game

**Merged into main:** [PR #78](https://github.com/jessicaleigh333/TheAllotment/pull/78), commit `3a55bb24ce5e0cba9cd9a98679261c0f855af62f`, after both CI workflows passed on head `ddc9c95`. The fetched merge tree exactly matches that checked head. Main now contains both the existing creator/care code and the latest growth/organ/mesh helpers.

This integrates `codex/68-playtest` at `ac9b0c8` with main after the full development audit (`4edb426`). The original creator and care implementation is reused. The broader winter-growing, studio and botanical backlog is not finished by this integration.

## What the combined game contains

- Official catalog create/edit/duplicate/save, reusable merchandise templates, live preview, safe writes, preserved legacy designs and explicit exported-build write refusal from #70.
- Existing #68 living-site targeting, elevated-bed/container/greenhouse starter care, simplified apiary/candle/stall loop, warm lantern lighting and animated fountain effects.
- Main's growth appearance resolver, grouped-organ API and generated-mesh validation gate from #72/#75. Scientific dimensions and clocks remain authoritative.
- Both development histories and all handoff events. Generated handoff documents were rebuilt from the event union; no event was discarded to resolve merge conflicts.

Open the game project's `project.godot`, run it and enter a local profile. **Inventory/Backpack → + Create New Item** opens the creator. Select a listing → **Edit Item → Save Changes** updates that identity. **Save as New Item** duplicates it. The developer tool remains unrestricted and writes `data/items/catalog.authored.v1.json`; review/commit that tracked file normally. **Workshop & shop** opens the existing local production controls.

## Size reconciliation

Living plants still support metadata editing and duplication, but have no arbitrary dimension controls. A shared rule protects their rendered dimensions, collision scale and mature placement footprints, including aliases and previously saved recipes. Official writes reject unsupported plant sizes, and reopening a legacy plant design uses canonical dimensions in its draft without silently rewriting the old save. The existing fitted hat also has no object-size controls. Nonliving objects retain their dimension controls.

This does not add wildlife templates, garment fit editing, proportion-lock controls, the new fountain-size presets, or the full studio/material framework. Those remain separate owner requirements.

## Verification

The commands below isolate profile data; official-writer tests additionally copy the project into a disposable Git checkout:

```sh
python -m tools.item_catalog.check_creator --out /tmp/creator-care-acceptance
python -m tools.item_catalog.check_godot --out /tmp/creator-care-regressions
python -m unittest tools.item_catalog.test_catalog tools.botanical.test_foundation -q
python -m tools.ai_handoff check
```

The creator runner verifies real HUD create/edit/duplicate, two-process catalog restart, second-profile availability, tracked writes with unchanged unrelated records/base catalog, stale/corrupt/locked write guards, exported-PCK behavior, all 16 growth profiles at five ages, legacy preservation, living-site care, workshop and water/light behavior. Additional existing regression suites cover vertical building, vines, care/harvest, guides, layouts and avatar behavior. Exact results and source revision belong in the milestone event and CI artifacts.

Both CI workflows passed on the final head: [catalog and official-writer acceptance](https://github.com/jessicaleigh333/TheAllotment/actions/runs/49107329388) and [handoff validation](https://github.com/jessicaleigh333/TheAllotment/actions/runs/49107329156). All 48 Python tests and the complete 16-suite Godot catalog runner passed in CI. Local extra regressions and a separate-process planted-seed/watering/profile/session restore also passed. Selected actual logs are retained in [the integration evidence](ai-handoff/evidence/creator-care-integration).

Current verification uses Linux Godot 4.6.3, matching the pinned CI/toolchain. The project's existing 4.7 marker is retained. No fresh graphical/native Windows approval or full performance certification is claimed. The earlier Windows CI evidence predates this combined source.

## Next work

The [dated whole-project audit](DEVELOPMENT_STATUS_2026-12-13.md) remains the complete snapshot of other branches. Its finding that main lacked the creator is now historical. Winter propagation #74 and the conserved water/soil model #60 are next; the current starter moisture estimate is not that model. Larger studios, custom materials, builder extension, botanical visuals, onboarding/Dino/pets and production/native gates remain open. The older #66 candidate still needs deliberate estate/atrium/harvest reconciliation; it was not pulled over this implementation.
