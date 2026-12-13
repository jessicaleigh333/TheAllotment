# Item Creator audit and owner handoff — 2026-12-12

**Follow-up:** [Official catalog implementation and verification](ITEM_CREATOR_OFFICIAL_CATALOG.md) supersedes the save-destination gap below on the PR #70 branch. The following audit remains evidence of the earlier implementation, not the current completion status.

Read this before further item/generator development. Issues [#68](https://github.com/jessicaleigh333/TheAllotment/issues/68) (including fountain and greenhouse comments) and [#69](https://github.com/jessicaleigh333/TheAllotment/issues/69) remain open. This is an audit, not a new implementation or completion claim.

## Revision and local-state evidence

- Implementation inspected and tested: `origin/codex/68-playtest` at `0e24a4a` (implementation through `9abf229`). Its creator commit is `bb46868`; workshop is `06d28eb`.
- Current fetched main is `44d3102` (PR #67 merged). The #68 creator/workshop changes are not on main. GitHub search found no PR for `codex/68-playtest` at audit time.
- Fetched development branch refs and searched commit history for existing creator/candle work. Also inspected the existing master-catalog foundation, `eden-playable` (`9c75136`) and unified tonight branch (`d82ccbb`); do not replace or duplicate these foundations. The tonight branch is a separate playtest integration, not evidence of #69 completion.
- The provided Cloud checkout initially had clean `work` at `a204d93`, with no uncommitted files and no other worktrees. It was an old snapshot. Audit used a separate worktree based on #68; the original checkout was preserved. Local edits on the owner's computer or in other sessions were unavailable and cannot be ruled out. Recheck those before implementation.

## How to access the existing tool

Use **`codex/68-playtest`**, open `the-allotment-garden-world-v-02/project.godot`, and run the project. Enter the garden with a local profile. Click the left-side **Inventory/backpack icon** to open **Backpack** (Shop also exposes the Backpack tab).

- **+ Create New Item** opens the creator, defaulting to a pillar candle.
- Select an item and choose **Edit Item**. This control is also present in item details outside Backpack.
- **Save Changes** retains the edited ID; **Save as New Item** creates a fresh `design_` ID and an owned copy. It serves as duplicate when editing an existing item.
- **Workshop & shop** opens the optional local hive, supply, candle-crafting and stall controls. It is separate from the authoring form.

This entry point is absent from main at the audited revision. No mastery or profession gate restricts the current authoring UI.

## Existing implementation and verified functionality

`features/market/item_editor.gd`, `designs.gd`, `market_store.gd`, `catalog.gd` and `item_model.gd` already provide template selection, names, descriptions, flavor text, category, Rune price, independent metre dimensions, color, finishes, ingredient quantities, lamp strength and fountain volume where applicable. A live 3D preview uses the existing art and model code. Saves refresh the visible catalog and placed models immediately. Editing an original item is a profile override; it does not rewrite its source definition. New IDs use 12 random bytes, persist with the design, and resolve through a shipped template.

The candle is an existing procedural pillar mesh with wax body, wick and flame, dimension fitting, scaled collision and height-relative light anchor. Lantern/candle use a real warm OmniLight3D, night control and irregular flicker under the existing light budget. Light range is fixed in the shared controller; full size-dependent photometry is unfinished. Finishes are broad material overrides, not independently authored wax/holder components. This is not the complete seeded, modular, curated SKU generator requested in #68.

There is also a tested local prototype of bee forage → honey/wax collection → wax + wick candle → local stall sale and receipt. Bees use a small shared-mesh visual group and simplified growing-season/weather/flower checks; this is not a complete species/ecology or offline colony simulation. Fountain movement/audio and elevated-bed/container/greenhouse care code already exist on this branch. Broader botanical parity must not be inferred from the starter implementation.

The existing master catalog is `data/items/catalog.v1.json`, with `features/item_catalog/master_catalog.gd` and `tools/item_catalog/` validation/export/overlay tooling. Legacy source catalogs still own live listings and appearance. Reuse and reconcile these systems rather than introducing a parallel official catalog.

## Critical gap: current save destination

`MarketStore._init()` uses `Profiles.save_root() + "market.json"`; for an active profile that is **`user://profiles/<profile-id>/market.json`**. `save_design()` writes its `designs` dictionary through the atomic profile snapshot writer. It never writes the official repository catalog. The master catalog loader is a metadata reader, not an Item Creator write adapter.

Consequently, create/edit/duplicate and profile reload work, but **#69 is not implemented**. Current “Saved” means saved to the local profile, not published into official catalog data. No changed tracked catalog file can be offered as evidence of the current editor's save operation. Do not describe this as an official save.

## Owner decisions governing the next implementation

1. Extend the existing inventory-integrated Item Creator. It must create, edit, duplicate and save directly into official version-controlled catalog data files in the Godot development checkout, visible to GitHub Desktop.
2. Preserve stable unique IDs on edits; allocate a new ID on duplication. Persist procedural parameters, text, prices, recipes and functional properties. Refresh immediately without restarting. Preserve unrelated records and reject accidental overwrites/stale updates.
3. Keep access unrestricted during development. Defer mastery gates and personal merchandise/design stores. The earlier profile-local design architecture is implementation history, not the approved final destination. Preserve existing saves while deciding migration; do not discard designs.
4. Keep authoring extensible across merchandise categories. Lighting may be the first slice; do not hard-code the official authoring framework to lighting. Future clothing, honey products, flowers, herbs, nursery goods, furniture, tools and structures should reuse it, with botanical science kept in its existing domain.
5. In exported builds without a writable development checkout, explicitly report that official saving is unavailable. A profile save must never be presented as an official catalog save. Writing files does not itself commit, merge or publish Git changes.
6. Reuse the current meshes, preview, validation, inventory, persistence and catalog foundations. Inspect active local work and branches before implementing. Do not rebuild what already exists.

## Unfinished acceptance and broader #68 scope

- Official catalog read/write integration, schema/recipe persistence, safe update conflicts, cross-profile availability, immediate official-index refresh, old-design migration policy and exported-build limitation messaging.
- Demonstrate create candle → edit description → duplicate → actual process restart; verify all records, appearance and behavior, actual tracked catalog diffs, and no unrelated record loss. Existing profile tests do not satisfy this official-catalog acceptance.
- Seeded/versioned generator recipes, stable curated SKUs/provenance/approval, sensible size presets, independent modular holders/materials/drips and the 30 lighting families. Current template supports dimensions/color/finish, not that whole generator.
- Full species-aware indoor/outdoor greenhouse parity, environmental modifiers, broader plant health/pruning/propagation, native solitary bees and substantive colony/pollination behavior remain incomplete. Existing simplified local production is a prototype.
- Configurable rotating storefronts/world directory, profession-specific player tools and authoritative network commerce remain later work. Preserve the three-ring courtyard and offline-first play. Development access remains unrestricted regardless of future player permissions.
- Native Windows/Godot 4.7 playtest, visual acceptance, many-light performance and representative backed-up save checks remain open. Fountain animation/audio and greenhouse parity require runtime acceptance; screenshots alone do not prove motion or parity.

## Verification in this audit

Linux Godot **4.6.3**, source `0e24a4a`; each suite used its own temporary HOME so player data was untouched:

```sh
godot --headless --editor --path the-allotment-garden-world-v-02 --import
godot --headless --path the-allotment-garden-world-v-02 --script tests/verify_item_editor.gd
godot --headless --path the-allotment-garden-world-v-02 --script tests/verify_workshop.gd
godot --headless --path the-allotment-garden-world-v-02 --script tests/verify_water_light.gd
```

All exited 0. Suites printed PASS for creator/edit/recipe/Market/growth/placement/reload/retrieval; apiary/weather/inputs/manufacture/stock/sale/receipt/restart; and lamp/flicker/ripples/audio/daylight. These are headless assertions, not a fresh visual or native Windows playtest. The creator suite recreates the world in one process; it does not verify #69's process-restart official-catalog scenario. No gameplay code was changed during this audit.
