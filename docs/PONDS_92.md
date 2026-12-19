# Contained ponds — #92 follow-up

**Merged into main:** [PR #98](https://github.com/jessicaleigh333/TheAllotment/pull/98), following explicit owner authorization. Earlier draft/development wording below is historical; native beta acceptance remains separate.

This branch builds on terrain PR #97. Garden Editor → Terrain & Water now provides **Dig pond**, **Fill** and **Drain**. Dig follows the existing protected brush toward water level minus dig depth; it only lowers ground. Fill selects the connected basin under the cursor at the chosen absolute metre level. A translucent preview appears before **Apply water preview** commits anything. Drain highlights the selected pond for the same confirmation. Cancel/Escape abandons the preview; undo/redo covers dig, fill, level changes and drain.

Water is clipped against the actual terrain triangles, giving a shoreline and depth-dependent color. Gentle shader ripples and restrained highlights are cosmetic; reduced motion freezes them. There is no water collision floor: ordinary avatar physics still follows the dug ground. Ordinary plants/objects and ground covers cannot be placed on submerged ground. Aquatic placement, swimming, rainfall volume, evaporation, water consumption, streams and waterfalls remain future work.

## Containment and persistence

A deterministic triangle flood-fill follows only edges below the water level. A proposed level that reaches protected structures, the garden collar/boundary or the 4,096-triangle basin budget is rejected with an explanation, rather than silently clipping away spill. The bound is an editor safety/performance limit, not hydrology. Each garden currently supports up to 16 independent basins. Joining existing ponds is intentionally refused; drain and reshape first. These are bounded level surfaces, not a physical volume/mass-conservation solver.

Current content and player clearance are checked before filling. Filled triangles and a neighbor halo cannot be sculpted until drained; this prevents accidental overflow during editing. Apply recomputes a preview against the current terrain, protecting against stale previews. Changing a pond level retains its stable ID. Undo/redo revalidates candidate containment and checks current content when restoring water.

Records (stable random ID, seed point and level) are additive within the existing `terrain` landscaping record. No new player save store is introduced. Region triangles and rendered surfaces are reconstructed from saved elevations; old saves without ponds restore with no water. Entire snapshots reject invalid/nonfinite/out-of-scope/duplicate/overlapping pond records before mutating terrain or surfaces. Vault/profile backups include the same file. Historical builds are not certified to preserve the added field, so retain backups when switching branches.

## Verification and review

- `tests/verify_ponds.gd` tests actual world/UI preview, fill, level changes, drain, undo/redo, exact shoreline, submerged placement, stale preview and malformed saves.
- A second process (`-- --pond-restart-read`) restores the same ID, mesh, containment, placement exclusion and vault contents.
- The catalog runner includes the pond suite/restart and all existing terrain/ground/growth/profile/vault/game suites. Godot 4.6.3 Linux is the tested runtime; no Windows or target-device certification is claimed.
- Actual 1920×1080 Compatibility captures: [dug basin](ai-handoff/evidence/ponds-92/dry-basin.png), [fill preview](ai-handoff/evidence/ponds-92/fill-preview.png), [filled pond](ai-handoff/evidence/ponds-92/filled-pond.png), [night](ai-handoff/evidence/ponds-92/pond-night.png). `tests/capture_ponds.gd` uses an isolated fictional profile. These are original in-engine captures; visual approval remains pending.
- Water is a separate mesh per pond, rebuilt on confirmed edits/restores, with a cached preview. No per-frame mesh generation. Region chunk optimization, rendered frame-time/memory benchmarks on representative beta hardware, touch/controller pond creation and more extensive multi-basin acceptance remain open.

## Softer water palette — owner refinement

The owner requested more peaceful water with less dark blue/green. `feat/92-peaceful-water` uses lighter desaturated blue-grey shallow/deep colors, a gentler depth gradient, smaller/slower surface ripples and softer highlights. This changes the pond material only. [Day preview](ai-handoff/evidence/peaceful-water-92/day.png) and [night preview](ai-handoff/evidence/peaceful-water-92/night.png) are fresh 1920×1080 Godot Compatibility renders. Editor import and the actual pond capture fixture passed. The owner approved this palette preview and GitHub publication; the palette is merged through PR #100.
