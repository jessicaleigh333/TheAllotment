# Existing creator/care work integrated with the current game

This is the integration of `codex/68-playtest` at `ac9b0c8` with main after the full development audit (`4edb426`). The original creator and care implementation is reused. See the live PR linked by [the latest handoff](ai-handoff/LATEST.md) for merge state; this document is not a claim that the broader winter-growing, studio or botanical backlog is finished.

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

Current verification uses Linux Godot 4.6.3, matching the pinned CI/toolchain. The project's existing 4.7 marker is retained. No fresh graphical/native Windows approval or full performance certification is claimed. The earlier Windows CI evidence predates this combined source.

## Next work

The [dated whole-project audit](DEVELOPMENT_STATUS_2026-12-13.md) remains the complete snapshot of other branches. Its finding that main lacked the creator is historical once this integration merges. Winter propagation #74 and the conserved water/soil model #60 are next; the current starter moisture estimate is not that model. Larger studios, custom materials, builder extension, botanical visuals, onboarding/Dino/pets and production/native gates remain open. The older #66 candidate still needs deliberate estate/atrium/harvest reconciliation; it was not pulled over this implementation.
