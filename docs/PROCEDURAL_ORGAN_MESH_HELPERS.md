# Procedural organ visibility and mesh validation

These are adapted versions of the owner's scheduled-work snippets, added to the existing procedural asset framework. They do not add a biological clock, promote research records or complete issue #61's tree/flower/fern slice.

## Explicit organ groups

`ProceduralOrganVisibility.apply(plant, phase, deciduous, dormant, options)` controls existing Node3D groups named `Stems`, `Leaves`, `Flowers` and `Fruit`. The function returns diagnostics as a PackedStringArray. Invalid input leaves all nodes unchanged. Missing default groups are a safe no-op, matching the supplied helper's optional-node behavior.

The phase is an **explicit visual/organ phase**: `seed`, `vegetative`, `flowering` or `fruiting`. Existing chronological labels such as `Mature plant` do not establish flowering or fruiting and are rejected without changing visibility. The caller supplies the phase from appropriate species state; this helper does not infer biology from age or date.

- Seed hides the groups. Non-seed phases show stems/leaves; deciduous dormancy hides leaves while evergreen dormancy alone retains them.
- Flowering/fruiting supply default reproductive visibility. Dormancy suppresses flowers by default, but does not universally imply fruit loss.
- `options.visibility` provides explicit per-organ booleans. It supports simultaneous flowers/fruit, retained winter fruit or a species-specific override. These are caller-supplied rendering facts, not scientific conclusions made by the helper.
- `options.bindings` supplies relative NodePaths for nested groups, for example `Leaves: NodePath("Geometry/Leaves")`. Paths outside the plant, subproperty paths, missing explicit targets and duplicate targets are rejected before any group is changed. A single batched node cannot be treated as two independently visible organs.

Example for a model with both flowers and fruit:

```gdscript
var errors := ProceduralOrganVisibility.apply(model, "flowering", false, false, {
    "bindings": {"Leaves": NodePath("Geometry/Leaves")},
    "visibility": {"Fruit": true}
})
```

**Current legacy plants are batched meshes, without these named organ groups.** Their foliage continues to use `ProceduralGrowthStage` and the existing species geometry. The new node helper is a callable API for explicitly grouped/generated/imported assets; applying it to a legacy model does not magically separate a mesh or hide the whole plant. No renderer-wide regrouping or speculative phenology was introduced.

## Mesh health and extent validation

`ProceduralMeshValidator.validate(mesh, maximum_extent_m)` checks inspectable ArrayMesh and built-in PrimitiveMesh geometry. `validate_surface(arrays, maximum_extent_m, primitive)` checks raw surface arrays before upload. `validate_bounds(bounds, maximum_extent_m)` checks AABBs. Each returns a PackedStringArray of errors rather than raising on ordinary invalid data.

Checks include missing/empty meshes, finite positive limits, correctly sized surface-array containers, nonempty finite vertices, optional normal/UV/color types and matching lengths, finite attributes, valid index types/ranges, primitive element counts, finite/nonnegative bounds, all-point collapse and maximum axis extent. Actual combined vertex bounds are checked as well as reported mesh bounds, so a custom AABB cannot conceal oversized geometry. Unsupported mesh types return a clear diagnostic.

The extent limit is **the largest local-space AABB axis in metres**, not the diagonal: a 1 × 1 × 1 m cube fits a 1 m limit. Flat meshes can be valid. This is a geometry health check, not a guarantee of botanical accuracy, manifold topology, correct UV artwork or final world-space scale; existing growth/real-scale tests still apply.

`mesh_builder.gd` now checks raw surfaces before upload and the assembled bounds before returning geometry. Invalid generation yields an empty ArrayMesh and `builder.validation_errors`, rather than partially uploading malformed surfaces. The existing library refuses to cache any LOD set with builder errors and exposes `garden_library.last_generation_errors`. Successful cache hits and new requests reset those diagnostics. Existing valid cached meshes do not undergo vertex rescans each frame.

The 4,096 m raw-axis ceiling is an explicit technical generation guard before existing model fitting, not a species dimension or new gameplay balance rule. Neither helper reads/writes player saves or changes scientific traits.

## Verification

`tests/verify_procedural_validation.gd` exercises actual grouped Node3D/MeshInstance3D assets, nested bindings, atomic rejection, deciduous/evergreen behavior, reproductive overrides, shared mesh preservation and legacy no-op behavior. Mesh fixtures cover incomplete arrays, nonfinite vertices/attributes, invalid indices/topology, finite extent limits, cube-axis semantics, collapsed geometry, hidden actual extents under custom bounds, builder rejection/recovery and valid existing art.

The existing catalog runner includes this suite (16 Godot suites total); CI also runs it when the test itself changes. All existing scale/growth/save and collection regressions remain in use. Test evidence is headless Godot 4.6.3 execution, not fresh graphical/native Windows approval or a large-garden performance benchmark.
