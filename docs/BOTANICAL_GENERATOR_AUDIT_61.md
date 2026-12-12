# Issue #61 — botanical 3D generator audit

Audit date: 2026-12-12. This document records existing implementation and a bounded next step; no new plant generator, geometry or research promotion was implemented in this audit.

Follow-up: the [procedural growth appearance resolver](PROCEDURAL_GROWTH_STAGE.md) adds the owner's proposed helper to the existing woody renderer while preserving species dimensions and the shared age clock. The audit below remains historical context; #61's complete vertical slice is still open.

## Item Creator integration completed

[PR #70](https://github.com/jessicaleigh333/TheAllotment/pull/70) is merged into its target **`codex/68-playtest`** at `ac9b0c82251d30dad5d6e82df8c2e8a3e7d3a890`. GitHub reported both AI handoff and Master item catalog checks successful on reviewed head `71cacbe`. The fetched development merge has the same file tree as that tested head. This is a development integration, not a main-branch merge or release. Native Windows/Godot 4.7 graphical acceptance remains unverified.

Use the development branch's `the-allotment-garden-world-v-02/project.godot` → enter a garden → Inventory/Backpack → Create New Item or select an item → Edit Item. Official authoring, unrestricted developer access, legacy preservation and non-lighting extensibility are described in [the implementation guide](ITEM_CREATOR_OFFICIAL_CATALOG.md). Do not rebuild the creator. Issue #69 remains open for acceptance tracking; the implementation is integrated into development.

## Scope and dependencies inspected

- [#61](https://github.com/jessicaleigh333/TheAllotment/issues/61): first deliver one tree, one flower and one fern with seedling/established/mature states, seasonal state where applicable, reference/scale validation, determinism, fallbacks, saves and measured performance. Expand to ten morphology templates only after visual review.
- [#60](https://github.com/jessicaleigh333/TheAllotment/issues/60): P0 evidence-aware water/soil balance is separate work and must not be displaced. Render the existing simulation's age/stage/environment state; do not add another growth clock or invent verified coefficients.
- [PR #59](https://github.com/jessicaleigh333/TheAllotment/pull/59): open draft, head `2666d06b95d1051cc0bbe8531722e13d79d92c2f`, botanical integrity CI green at inspection. Its merge-base diff adds research records, registry/review outputs, field dictionary, scientific simulation reference and tests; it does not add a plant renderer. Do not merge it without review.
- PR #59's registry contains 1,000 unique botanical IDs. The inspected visual linkage records remain model work placeholders, not evidence of 1,000 models. Canonical botanical identities, legacy shop IDs and visual recipe IDs are different layers and need an explicit adapter.
- [PR #65](https://github.com/jessicaleigh333/TheAllotment/pull/65), branch `codex/botanical-exchange` at `f8a6911`, adds research provenance/review and signed-update infrastructure. It is not the #61 morphology renderer. Reuse its evidence boundaries where relevant without importing unreviewed runtime content.

## Existing code to reuse

| Existing component | What it supplies | Limit for #61 |
| --- | --- | --- |
| `assets/garden_art/garden_library.gd` | Procedural ArrayMesh generation, mesh cache and three LODs, selected at 18 m and 45 m | Mostly explicit legacy plant recipes; no general reviewed-species visual-profile adapter |
| `assets/garden_art/mesh_builder.gd` | Shared cached materials, UV/vertex-colored surfaces, tubes, beams, leaves, petals and lathes | Useful geometry primitives, not a botanical trait-to-model pipeline |
| `assets/garden_art/woody_art.gd` and `features/market/woody_growth.gd` | Stage-specific oak/cypress/box architecture, realistic metre dimensions, named age knots and reference/calibration notes | Four woody profile IDs cover three species plus a dwarf-box group/cultivar presentation; not four morphology families or four new species |
| `features/market/plant_growth.gd` | Sixteen runtime profile IDs: four woody, seven starter plants and five climbing vines; UTC/offline age and stage calculations | These legacy profiles are not 1,000 approved research-derived render profiles; scientific support and intermediate trajectory detail vary |
| `assets/garden_art/vine_art.gd`, `features/market/climbing_vines.gd` | Existing vine geometry and support-aware growth | Reuse instead of making a second climbing system |
| `features/market/item_model.gd`, `garden_placement.gd` | Model fitting, real-age rebuilds, placement and save identity integration | Reuse the same age/state; do not introduce a rendering growth timer |
| `tools/botanical/profile.schema.json`, `profiles.py` | Versioned future biological profile contract, known-ID/evidence checks and ordered age/size knots | Schema/validation does not constitute approved runtime data or complete visual morphology parameters |
| `data/botanical/02_construction_specs/PLANT_VISUAL_ASSET_SCHEMA_V1.json` | Existing life-stage visual linkage specification, explicitly marked spec-only | Extend/map this contract rather than inventing an unrelated profile format; empty asset slots are not generated models |

Current generation is deterministic for the same explicit inputs and cached recipe; the mesh API takes ID/stage/tint/growth state, not a persisted per-instance variation seed. Growth-state cache keys quantize dimensions; there is no demonstrated bounded eviction strategy for many species/ages. Existing LODs share mesh resources between instances, but that is not proof of a new MultiMesh/batched botanical population pipeline.

A fern-named ground-cover material exists. It is not a living species-specific fern with morphology, age stages, growth and care. No corresponding fern renderer was found in the inspected runtime/art code. The Blender character source demonstrates an existing asset toolchain, not an evaluated Blender botanical generator. No tree/flower/fern vertical slice with #61's complete acceptance evidence was found.

## Remaining work and recommended next slice

1. Use the existing oak and a starter flower as the initial rendering baselines; choose a fern only after checking its existing canonical ID, reviewed sources and morphological data. Preserve research-only status and unknown fields. Track artistic defaults separately from referenced traits.
2. Define the narrow adapter between canonical botanical ID, existing approved growth profile/state and versioned visual recipe. Include branch/stem architecture, leaf shape/arrangement and flower/fruit traits needed by these three plants. Persist a visual recipe version and seed without changing botanical or save identities.
3. Extend the current renderer with the missing fern architecture, species traits and seasonal appearance. Preserve leaf-scale detail and stage-specific construction. Missing or unapproved traits must use a clearly labelled fallback or manual override, never silently produce an allegedly verified species model. Connect pruning/harvest visuals only to supported simulation state.
4. Measure the existing Godot path before choosing an offline Blender alternative. Compare representative mesh generation time, cache use, mesh bytes and actual rendered frame time/memory on stated hardware. Reuse the three LODs, materials and cache foundations; add bounded caching/instancing only where measurements justify them. Do not claim headless generation timings represent rendered frame rate.
5. Demonstrate seedlings, established and mature specimens for the three selected identities, with applicable seasonal changes. Verify metre scale, repeatable seeds, save/reload, missing-data fallbacks, imports and model overrides. Capture actual Godot evidence and obtain visual review before expanding to deciduous/evergreen trees, flowering shrubs, vines, rosettes, upright flowers, ferns, grasses, bulbs and succulents.

Treat biological research approval separately from unrestricted developer access to merchandise authoring. Reuse the creator's preview/catalog patterns where useful, while preserving botanical provenance and the existing biological domain. No external asset purchase or license assumption is needed for this audit or recommended first slice.

## Verification boundary

This was a read-only code/branch/issue audit plus documentation. No new Godot runtime or performance claim is made for #61. Existing successful #70 tests remain historical evidence for the unchanged development merge; they do not prove #61 acceptance. Source reads, live PR states, branch diffs and registry structure were inspected. Keep #61 open. Owner-machine uncommitted work and unrelated sessions were unavailable; recheck them before implementation.
