# Terrain sculpting: first playable increment for #92

**Merged into main:** [PR #97](https://github.com/jessicaleigh333/TheAllotment/pull/97), following explicit owner authorization. Earlier draft/development wording below is historical; native beta acceptance remains separate.

Garden Editor → **Terrain & Water** opens Raise, Lower, Smooth and Level in the current local Garden 01 scope. Choose a radius (1–12 m), strength (0.05–2 m/s), and absolute Level elevation. Hold/drag left mouse to sculpt, release to commit one undo step. Ctrl+Z / Ctrl+Y undo/redo, Escape cancels the pending stroke then returns to surfaces, and Save checkpoints landscaping. Collapse the panel to see more garden. The existing surface/path tools remain available.

This is terrain geometry, picking, collision and persistence, not a water simulation. Fill/drain, ponds, streams and waterfalls remain the next #92 increment; no placeholder controls pretend to perform them. Art requires owner review. No changes are merged or released by this branch.

## Representation and safety

The original `WedgeGround` is subdivided along its existing 64 polygonal arc segments, with radial intervals no longer than one metre. Its exact XZ outline/acreage, material and original elevations are retained. Heights are metre values on that lattice, not a second growth clock or replacement terrain world. Other garden meshes, courtyard paths and existing plants retain their geometry and coordinates. A shared node supplies height samples to adapters created before or after editing; ray picking checks both triangle orientations.

The first accepted edit updates the existing lawn mesh and its collision shape. The overlapping flat `NeighborhoodGround` backdrop is changed to a central disc and outer skirt matching all nine exact garden outlines, so its old flat floor/visible top cannot seal a lowered basin. Other wedges retain their own original floors. The scene on disk and flat gardens without terrain edits keep their original meshes. Lowered-ground physics, actual avatar settling, shared picking and separate-process collision restoration are exercised by the test.

Gameplay limits are −1.5 to +8 metres absolute elevation; these are safety choices for this increment, not scientific terrain limits. A fixed collar preserves the original garden boundary and entrance. Adjacent lattice-edge grades are capped at 0.60 by two monotone constraint passes; this is an edge-grade bound, not a general path planner or a proof about arbitrary terrain. Existing physics handles walking; rigid placement already rejects uneven foundations. Heightfield resolutions, bounds and future basin designs need review before expansion.

Fixed structures use the existing footprint masks with a lattice-neighbor halo. Current placed items/plants, the apiary, painted surfaces and the player have additional clearance. Regrade requires retrieval/moving contents and erasing affected paths first. The tool never silently shifts a plant, resets its age, removes inventory or floats a structure. Dynamic placed-item protection clears after retrieval; undo/redo also checks current contents, so a later path/object cannot be undermined by old history. Foundations that automatically regrade or relocate contents are future work. Existing static neighborhood furnishings remain protected.

Dabs run at most ten times per second, with bounded interpolated drag samples; mesh and physics updates batch after those dabs, not every frame. One edited wedge is currently one bounded mesh (7,735 lattice vertices / 15,104 triangles on this geometry), rather than region chunks. Representative beta-device frame-time/memory work and chunk-local optimization remain open. The numerical fixture's timing is not a rendered performance certification.

## Saves and recovery

The existing owner/context/seed-scoped landscaping JSON gains an additive `terrain` record: version, original-geometry fingerprint and finite bounded heights. The entire snapshot is validated before either elevations or surface cells change. Missing terrain records restore the original flat baseline; invalid heights/grade/boundary/geometry leave the prior state and file intact. The schema-1 surface format remains readable. Existing historical clients are not certified to round-trip this new field: use the task branch for testing and retain a vault backup before switching builds.

No separate terrain save path is introduced. Existing profile migration and verified latest/previous vault ZIP backups include the landscaping file. Pending sculpt strokes cannot be serialized directly; vault autosave commits them before its checkpoint. Editor cancellation restores the previous committed mesh. Terrain undo history is session-local and bounded to 32 strokes.

## Evidence and verification

- Godot **4.6.3** Linux, matching the installed/pinned toolchain; the existing 4.7 project marker is unchanged.
- `tests/verify_terrain_sculpt.gd`: real world, raise/lower/smooth/level, grade validation, normals, ray picking, rigid slope rejection, actual collision/capsule settling below the former flat floor, owner/edge/content/path guards, dynamic retrieval, protected undo, cancellation, invalid snapshots, old flat saves, UI transitions, focus-loss checkpoint and vault contents.
- The same script with `-- --terrain-restart-read` verifies exact elevations, visual mesh and physics in a second process using the first process's disposable profile.
- `python -m tools.item_catalog.check_godot --out <directory>` includes both terrain phases and the existing ground-cover/game/catalog/growth/profile/vault/weather/layout suites. `check_creator` covers official authoring, restart/export, living scale, workshop, lighting/water and living-site behavior. Actual results are in the milestone and selected logs.
- [Before](ai-handoff/evidence/terrain-sculpt-92/before.png), [after](ai-handoff/evidence/terrain-sculpt-92/after.png), [night](ai-handoff/evidence/terrain-sculpt-92/night.png): actual 1920×1080 Compatibility/llvmpipe render captures, isolated fictional profile, `tests/capture_terrain_sculpt.gd`. Original PNGs, not concept art. They show a configured hill/basin fixture; no live player data.
- Native Windows install/update/rollback, owner visual acceptance, touch/controller sculpting, online authority and representative hardware performance remain unverified. Water rendering/hydrology, enlarged or multi-parcel estates and production rollout are not implemented here.
