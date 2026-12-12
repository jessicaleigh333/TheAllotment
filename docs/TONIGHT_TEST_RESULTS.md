# Tonight verification — 2026-12-12

Runtime source: `6b8a60b` on `dev/tonight-unified-2026-12-12` (PR #66). Godot 4.6.3 stable, GL Compatibility. Every suite uses a separate disposable HOME/XDG data root. Personal saves were not present or accessed.

## Results

- Final editor import/parse passed with no script/import errors. Initial sandbox socket errors disappeared when rerun with editor sockets available.
- 38 existing Godot suites exercised: 35 passed in the initial sweep; three received the focused corrections/rechecks described below. All have passing functional assertions after recheck. New `verify_tonight_startup.gd` also passed, including persistent profile creation and idempotent F5 reopening.
- Botanical: `python -m unittest tools.botanical.test_foundation tools.botanical.test_exchange tools.botanical.test_exchange_http tools.botanical.test_updates` — 74 tests passed, including actual loopback HTTP. Build completed: 1,000 IDs, 43,229 fields. Original sandbox HTTP denials were environmental and resolved in the authorized loopback run.
- Item tooling: `python -m unittest tools.item_catalog.test_catalog` — 20 tests passed with declared dependencies in an isolated virtual environment. One initial deterministic-build test overlapped changing screenshot/source files; rerun against stable files passed.
- Godot master item catalog recheck passed legacy records, live test price consistency, malformed input and 10,000-record handling.
- Rendered ground-cover day/night/luminous-detail/color-wheel assertions passed on Mesa llvmpipe OpenGL Compatibility. This suite requires a graphical display; its initial headless run was invalid.
- Greenhouse estate recheck passed with starting Garden 02 rather than Garden 01: local purchase, unowned/courtyard and footprint rejection, real avatar stair traversal, mezzanine rail collision, vault save, reopen and retrieval. Passed headless and with the actual Compatibility renderer at the 450 test price.
- New F5/F6 launcher check passed after final configuration: isolated TheAllotment-Tonight-Test directory, Tonight Test profile, title entry, same profile on reopen.
- Handoff generator and whitespace checks passed locally. GitHub Actions results are separate from local evidence.

## Corrections during integration

1. Retained estate authorization and newer injected test-clock support together in care/harvest commands.
2. Retained owned-wedge destination UI and purchase consumption together; greenhouse now accepts all owned parcels.
3. Fixed greenhouse beams/rail collision using local orientation on rotated garden roots. The initial physical stair failure in Garden 02 is covered by the updated regression.
4. Updated static catalog description to match live catalog and made its effective listing price follow the same editor-only test policy.
5. Updated two count fixtures from 833 to 1,000 after incorporating research expansion.

## Remaining verification limits

- No native Windows or Godot 4.7 execution was available here. This is a source development branch, not an installer or release.
- Software-rendered runs report unsupported VSync. Greenhouse assertions pass and the process exits successfully, but Godot 4.6.3 reports two 87,380-byte GL texture allocations at renderer shutdown after the two-world reopen fixture. Extra frame cleanup did not remove this exit-only diagnostic; no script, import or gameplay assertion remains failing. Treat renderer resource cleanup as a remaining limitation, not a clean GPU diagnostic result.
- Art remains subject to owner visual review. No claim of final art approval or device-wide performance certification.

## Godot suite inventory

- `features/garden_editor/tests/verify_estate_landscaping.gd` — PASS
- `tests/verify_avatar.gd` — PASS
- `tests/verify_climbing_vines.gd` — PASS
- `tests/verify_courtyard_decor.gd` — PASS
- `tests/verify_editor_interaction.gd` — PASS
- `tests/verify_enchanted_collection.gd` — PASS
- `tests/verify_estate_migration.gd` — PASS
- `tests/verify_estate_placement.gd` — PASS
- `tests/verify_estate_store.gd` — PASS
- `tests/verify_french_collection.gd` — PASS
- `tests/verify_garden_art.gd` — PASS
- `tests/verify_garden_boundaries.gd` — PASS
- `tests/verify_garden_guides.gd` — PASS
- `tests/verify_greenhouse_market.gd` — PASS after rotated-parcel fix; see renderer shutdown note
- `tests/verify_greenhouse_study.gd` — PASS
- `tests/verify_ground_cover.gd` — PASS
- `tests/verify_ground_cover_rendering.gd` — PASS on graphical display; headless run inapplicable
- `tests/verify_harvest_varieties.gd` — PASS
- `tests/verify_item_catalog.gd` — PASS after catalog integration correction
- `tests/verify_layouts.gd` — PASS
- `tests/verify_local_profiles.gd` — PASS
- `tests/verify_local_vault.gd` — PASS
- `tests/verify_market.gd` — PASS
- `tests/verify_personal_estate.gd` — PASS
- `tests/verify_plant_care.gd` — PASS
- `tests/verify_plant_growth.gd` — PASS
- `tests/verify_plant_harvest.gd` — PASS
- `tests/verify_profile_entry.gd` — PASS
- `tests/verify_real_scale.gd` — PASS
- `tests/verify_rustic_collection.gd` — PASS
- `tests/verify_seed_to_sale.gd` — PASS
- `tests/verify_sidewalk.gd` — PASS
- `tests/verify_title.gd` — PASS
- `tests/verify_vertical_building.gd` — PASS
- `tests/verify_weather.gd` — PASS
- `tests/verify_woodland_collection.gd` — PASS
- `tests/verify_woody_growth.gd` — PASS
- `ui/verify_hud.gd` — PASS
- `tests/verify_tonight_startup.gd` — PASS

## Rendered evidence

Current unified branch captures (Compatibility renderer):

- [Estate and opened boundary](screenshots/tonight/estate-two-owned-gardens.png)
- [Land and boundary controls](screenshots/tonight/estate-land-and-boundaries.png)
- [Preserved world](screenshots/tonight/estate-preserved-world.png)

Reproduce a headless check from the project directory with `godot --headless --path . --script res://tests/verify_estate_placement.gd`. Set a fresh HOME/XDG_DATA_HOME per suite; assertion failures can leave SceneTree scripts running, so enforce a timeout and inspect SCRIPT ERROR as well as exit status. Use a graphical display for `verify_ground_cover_rendering.gd`.
