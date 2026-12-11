# Personal estate verification

Baseline: current `main` at `e9cb3f1410dcb2265ff0e2ad734ad5288e418baf`, fetched before creating `codex/personal-expandable-estate`. Tested on Linux with Godot **4.6.3.stable.official.7d41c59c4**, using the existing Compatibility renderer. The project's pre-existing 4.7 feature metadata was not changed. No Windows desktop acceptance or server-economy verification is claimed.

## Runtime checks

All runs use separate temporary `XDG_DATA_HOME`, `XDG_CONFIG_HOME` and `XDG_CACHE_HOME` folders. No existing player profile was used. Both successful exit and PASS output are checked; Godot assertion failures can leave a script running, so exit alone is insufficient.

| Check | Observed result |
| --- | --- |
| `tests/verify_estate_store.gd` | PASS: one free selection, identity persistence/profile isolation, local test Rune accounting, duplicate/insufficient purchase rejection, all-nine ownership, circular boundary adjacency, exact migration copies, idempotency, corrupt/newer formats, stale writer, interrupted backup, write failure, rejected-primary preservation and previous-land recovery. |
| `tests/verify_estate_migration.gd` | PASS: creates a real legacy `main.tscn` garden with living basil, Roman construction, watering/growth/support IDs, ground cover and favorites, avatar, walking position and both ZIP generations. Estate entry retains original bytes and verified recovery copies, Garden01 scope/seed/weather, then reopens without duplicate migration. |
| `tests/verify_estate_placement.gd` | PASS: actual estate scene, free Garden02 and acquired Garden03, unowned direct command refusals, plants/construction/courtyard, water/harvest/cooldown/retrieval, biological age, save/reopen and owned-destination UI. |
| `tests/verify_personal_estate.gd` | PASS: free Garden05 and acquired Garden06; planting, Roman building, harvesting and landscaping in both; unowned commands refused; physical avatar blocked by closed hedge and crosses opened hedge; mesh and collision restoration; seam-paint restoration guard; vault state and per-wedge landscaping reload; unchanged original mesh geometry/acreage and deterministic weather. Full manual vault recovery is exercised with a separately preserved newer profile. |
| `features/garden_editor/tests/verify_estate_landscaping.gd` | PASS: live parcel authorization, revoked permission rollback, boundary margin callbacks and legacy save scope compatibility. |
| Existing layout/avatar | `verify_layouts.gd`, `verify_avatar.gd`: PASS, including actual nine entrances, mesh acreage, courtyard and hedge collision. |
| Existing landscaping/editor | `verify_ground_cover.gd`, `verify_editor_interaction.gd`: PASS across 83 materials, painting tools, undo/redo, guards, save roundtrip and controls. |
| Existing growth | `verify_plant_growth.gd`, `verify_woody_growth.gd`, `verify_climbing_vines.gd`: PASS, including all 16 profiles, real/offline/rollback clocks, scale, age-preserving inventory and vine supports. No botanical profiles or plant generation algorithms changed. |
| Existing Market/harvest | `verify_market.gd`, `verify_plant_harvest.gd`: PASS. |
| Existing weather/vault/profiles | `verify_weather.gd`, `verify_local_vault.gd`, `verify_local_profiles.gd`: PASS. |
| Entry/help/HUD | `verify_profile_entry.gd`, `verify_garden_guides.gd`, `ui/verify_hud.gd`: PASS. Profile-entry fixture now explicitly chooses a starting wedge before opening its editor; its original pre-selection expectation failed and was updated to the approved behavior. |
| Independent botanical research | `python -m unittest tools.botanical.test_foundation`: 28 tests passed. |

Repeat a focused check from the repository root with a **fresh** data directory for each invocation:

```sh
XDG_DATA_HOME=/tmp/estate-test-example-data \
XDG_CONFIG_HOME=/tmp/estate-test-example-config \
XDG_CACHE_HOME=/tmp/estate-test-example-cache \
godot --headless --path the-allotment-garden-world-v-02 \
  --script res://tests/verify_personal_estate.gd
```

Run each script listed above in the same manner. The code and fixture corrections were rerun after failures; final PASS results refer to the corrected scripts, not the first attempts. The original neighborhood scene/script, render settings, terrain generation, grass/path art, growth/harvest formulas and weather provider remain unchanged.

## Rendered evidence

The actual `estate.tscn` was rendered at 1280×720 with the existing Compatibility materials and a software OpenGL display. This was a capture environment, not a change to game quality settings. The capture fixture uses synthetic local progress, Garden05/06 and the UI's day preview; it does not advance the plant clock.

- [Preserved nine-wedge world](screenshots/personal-estate/estate-preserved-world.png)
- [Owned land, local test Runes and shared-boundary controls](screenshots/personal-estate/estate-land-and-boundaries.png)
- [Two owned gardens with shared hedge opened](screenshots/personal-estate/estate-two-owned-gardens.png)

Reproduce with `tests/capture_personal_estate.gd` on a graphical display and fresh isolated data. Images were opened and inspected before handoff. No new world art is being submitted for final approval.

## Review limits

Recovery is manual using migration originals or a matching complete vault archive; there is no recovery UI. The `recover_previous()` API rolls back land/test-wallet metadata alone and is not a full-profile restore. Individual placements and terrain cells stay within one parcel even when its hedge is open. Future parcels require registered geometry and area/adjacency definitions; unlimited terrain expansion is not implemented. Rare-feature discovery has no implemented baseline ledger to migrate. Verified currency, global land purchases and tradable assets remain future central-server responsibilities.
