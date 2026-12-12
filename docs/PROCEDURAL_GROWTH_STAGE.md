# Procedural growth appearance resolver

The owner's proposed `ProceduralGrowthStage` helper is integrated into the existing woody renderer as a pure appearance resolver. It is a small #61 increment; it does not complete the tree/flower/fern generator acceptance.

## Contract

`assets/garden_art/procedural_growth_stage.gd` takes normalized architectural maturity, **already-resolved current height/spread in metres**, a mature branch budget, deciduous/dormant flags and optional visual settings. It returns `height_m`, `spread_m`, `branch_count`, `foliage_fraction` and `dormant`.

Compared with the proposed snippet, it intentionally does not multiply dimensions by universal maturity exponents. Existing species age/size knots remain authoritative for the current game. The resolver has no clock, save access, research promotion or random-number state.

Settings `branch_exponent`, `foliage_start`, `foliage_full` and `leaf_retention` are configurable artistic parameters. They are not measured biological coefficients. `leaf_retention` can be supplied gradually from 0 to 1; dormant deciduous plants have no foliage, while dormancy alone leaves evergreen foliage intact. Negative dimensions/branch counts clamp to zero. Nonfinite inputs, invalid curve ranges/types and branch budgets above the explicit 1,024-branch rendering safety limit return an empty result. Callers must treat that as invalid input, not as a valid zero-sized plant.

## Integration

- `woody_art.gd` keeps separate visual settings for oak, cypress, box and dwarf-box hedge. Its artistic layout maps the existing simulation stage/age to architectural maturity and retains the old 3/6/10 branches at seedling/young/mature knots. Inter-stage branch counts follow supplied real age. Seeds and cotyledons retain their own construction; the main stem is independent of branch count.
- Crown geometry and leaf counts respond to resolved foliage, including removing the complete green canopy for dormant deciduous specimens. All three existing LODs remain in use.
- `garden_library.gd` includes resolver version, resolved branch count and foliage fraction in the mesh cache key. Identical effective inputs reuse meshes; leafless and leafy geometry cannot collide. Appearance values unused by seed/sprout construction are normalized so an unchanged seed is not regenerated merely because elapsed age changed. This does not implement the broader #61 bounded-cache or large-garden performance work.
- `item_model.gd` accepts transient `foliage_context` with `dormant` and `leaf_retention`. These are copied into the rendering request, never into `current_growth_state` or player saves. Age, stage, scientific dimensions and collision state retain their existing paths. An upstream environment adapter can supply these inputs later; no calendar, automatic seasonal simulation, new species or new growth clock was added here.

## Preview

In Godot, open the existing `staging/woody_growth_showcase.tscn` and run it with **F6**. Choose a woody profile and named life stage. Use **Preview dormancy** and **Preview leaf retention** to compare leafless, partial and full foliage; compare oak with evergreen cypress/box. The existing camera, metre-scale statistics and reference post remain available. These preview settings do not alter live time or saves. This is the art-review entry point; fresh graphical/native Windows approval is still pending.

## Verification

`python -m tools.item_catalog.check_godot --out /tmp/growth-resolver-final-tests` runs the existing regression set plus `verify_procedural_growth_stage.gd` (15 suites). The new test verifies finite/clamped inputs, configurable curves, unchanged dimensions, all four woody profiles/five stages/three LODs, deterministic cache reuse, dormant/evergreen/partial geometry, unchanged seed-cache reuse, transient model inputs, preview controls and unchanged simulation/save state. Existing woody-growth, real-scale and placement/save tests remain the integration checks.

Python catalog/botanical tests remain applicable: `python -m unittest tools.item_catalog.test_catalog tools.botanical.test_foundation -q`. The actual commands/results are recorded in the handoff milestone. Evidence here is Godot 4.6.3 headless execution, not native Windows/Godot 4.7 rendering, visual approval or a measured large-garden frame-rate claim.
