# Starter botanical evidence review

The first review batch covers the existing `basil` and `cosmos` research records. These field notes support the Growing Guide. Both registry records remain research-only, and the existing legacy profile bindings still require identity review before publication.

| Record and source location | Directly supported observations | Open review |
| --- | --- | --- |
| `basil` · `botanical_library.json#/entries/6` · `/evidence/references/0` | UMD identifies sweet basil as *Ocimum basilicum*, recommends full sun and moist, well-drained soil, describes pinching to encourage bushy growth, and reports leaf picking at around six weeks under its guidance. [University of Maryland Extension](https://extension.umd.edu/resource/growing-basil-home-garden) | The source gives general advice. Cultivar identity, game age knots and quantities need separate evidence or explicit calibration. |
| `cosmos` · `botanical_library.json#/entries/4` · `/evidence/references/0` | RHS identifies *Cosmos bipinnatus*, recommends full sun and moist, well-drained soil, and lists possible susceptibility to aphids and slugs. It recommends deadheading to extend flowering. [Royal Horticultural Society](https://www.rhs.org.uk/plants/30717/cosmos-bipinnatus/details) | The species page gives no cultivar-specific thresholds or elapsed-day curves. The presence of leaf damage alone cannot identify a pest. |

Watering after rain depends on the soil observation. The Growing Guide presents this as practical advice. The game's Diary still records watering and harvest events. Weather effects, soil moisture and pest damage need a simulation model before the game can report them as observations.

The fresh foundation build contained 851 source rows, 833 stable IDs and 805 evidence occurrences. The approved Godot export contained zero records. This batch leaves the original registry and runtime export intact. Review cultivar, growth-stage and asset evidence separately before preparing any publication overlay.

## Second batch

| Record and source location | Directly supported observations | Open review |
| --- | --- | --- |
| `lavender` · `botanical_library.json#/entries/2` · `/evidence/references/0` | RHS recommends sun and fast drainage. It distinguishes a newly planted lavender's watering needs from those of an established in-ground plant. The separate 'Munstead' page confirms that this name identifies a specific English lavender cultivar. [RHS lavender guide](https://www.rhs.org.uk/plants/lavender/growing-guide) · [RHS 'Munstead' profile](https://www.rhs.org.uk/plants/99904/lavandula-angustifolia-munstead/details) | The existing legacy binding does not establish a cultivar. Do not apply the cultivar's size to all lavender records. |
| `daisy` · `botanical_library.json#/entries/5` · `/evidence/references/0` | RHS uses the hybrid name *Leucanthemum × superbum*. Its profile lists sun or partial shade and moist, well-drained soil. [RHS Shasta daisy profile](https://www.rhs.org.uk/plants/98781/leucanthemum-%C3%97-superbum/details) | The entry does not establish a specific cultivar or verify the game's real-day stage knots. |

Both records remain research-only. Review field provenance and identity at the record revision before preparing a structured overlay.

## Soil, pollinator and wildlife observation guidance — 2026-11-30

PR #44 was reconciled against `e9cb3f1` and its existing source notes retained. The new Soil & wildlife tab extends the current Help scene; Louise links to it, and Backpack distinguishes the neighborhood forecast from a soil-moisture reading. Source pages were checked on 2026-11-30. The observations below support real-garden guidance, not numerical simulation coefficients or botanical publication approval.

| Guidance source | Narrowly supported observations | Boundary |
| --- | --- | --- |
| [RHS watering](https://www.rhs.org.uk/garden-jobs/watering) | Check moisture below the surface; watering needs depend on soil, weather and establishment. Rain shadows can stay dry after rainfall. | A rain probability or last-watered date does not establish actual moisture. No rainfall-to-moisture conversion or stress threshold has been validated. |
| [RHS native and non-native plants for pollinators](https://www.rhs.org.uk/wildlife/native-and-non-native-plants-for-pollinators) | Flowers across seasons can provide food over more of the year; observe plants visited by local pollinators. | Findings concern UK gardens. Do not generalize exact visit rates or species preferences across future climate regions. A flower visit is not pest evidence. |
| [RHS encouraging garden wildlife](https://www.rhs.org.uk/wildlife/in-the-garden/encourage-wildlife-to-your-garden) | Trees/shrubs can provide food and shelter; leaves, hollow stems and decaying wood can provide habitat. | Suitability depends on place and management. No in-game wildlife population or health effect is implemented here. |

The existing botanical foundation and runtime export remain unchanged. The Diary still reads the existing bounded `water`/`harvest` observations. No new save fields, economy rewards, profile IDs, plant profiles or growth clocks were added.

### Next implementation sequence

1. Follow the existing #29/#34 environment assignment: opt-in single-profile soil-moisture prototype using the existing weather seed/day and UTC clock. Define soil units, rain inputs, drainage and evaporation assumptions before persisting them. Test continuous versus elapsed-offline integration, clock rollback, repeated watering, rainfall accounting and save/reopen. Do not substitute a forecast chance for actual rainfall.
2. Add stress/health responses only after species-specific thresholds and provenance are reviewed. Separate measurements, observations and hypotheses; damaged leaves alone must never produce a verified pest diagnosis. Keep production growth on real elapsed time.
3. Extend the existing Market/Diary observation schema through an explicit versioned migration with fixtures for legacy saves and rollback behavior. Its current validator accepts only `water` and `harvest`; adding new event kinds without migration would break older readers. Reuse the existing profile/vault stores and preserve unreadable originals.
4. Add pollinator/wildlife sightings after flowering/habitat state exists. Separate observed visits from inferred causes, use region-specific provenance and verify determinism/offline replay before introducing biodiversity rewards. Route Louise advice from these same observations, rather than a second health model.

The Founding Nine's shared economy must treat these local observations and all locally earned value as unverified unless independently validated by the authoritative service. This guidance does not add online rewards or turn offline saves into shared ledger authority.

### Verification — 2026-11-30

Godot 4.6.3 headless import completed with exit 0 and no parse errors. The sandbox prevented the editor's auxiliary TCP listener (`ERR_CANT_CREATE`); scripted gameplay checks did not report that error. Each check below ran with a separate disposable XDG data/config/cache directory and exited 0 with its PASS marker:

- `tests/verify_garden_guides.gd`: Louise/plant/ecology tab navigation, source links, Diary save/reopen, Escape focus return.
- `tests/verify_plant_care.gd`: actual planting/watering, decorative exclusion, unchanged growth/balance and vault reopen.
- `tests/verify_market.gd`: inventory, free prototype acquisition, profile isolation, corrupt-save preservation and HUD integration.
- `tests/verify_weather.gd`: deterministic forecast, units, shared weather provider and Escape.
- `ui/verify_hud.gd`: all 12 destinations, Settings save, camera blocking and Escape.
- `tests/verify_plant_growth.gd`: all 16 profiles, real/offline age, legacy saves and age-preserving retrieval/replant.
- `tests/verify_local_vault.gd`: checkpoints, validated rotating ZIP backups, restoration and profile isolation.

`git diff --check` passed. No live source-link opening was automated in the game. Visual capture is pending: this session currently exposes no desktop control tool or display server. The new page needs a rendered layout review before visual sign-off; no art is marked final.
