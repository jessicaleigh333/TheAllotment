# Soil/water P0 — deterministic development foundation (#60)

This implements the first numerical/persistence increment of [#60](https://github.com/jessicaleigh333/TheAllotment/issues/60), supporting the later winter-growing loop in [#74](https://github.com/jessicaleigh333/TheAllotment/issues/74). It is **off by default** and runs as a development shadow ledger. Existing Water, growth clocks, species dimensions, harvest and greenhouse behavior continue through their existing paths. No new scientific profile is approved or automatically assigned to a plant.

The owner-requested order in #60 is explicit: “P1 thermal time/light and P2 stress/yield follow only after P0 review.” Heating, germination and pot workflows are not complete in this increment. No feature/research branch is merged by this work.

## Existing systems reused

- Same MarketStore atomic snapshot, size limits, profiles and vault; optional `soil_water` section, with no automatic migration or extra player save file. Existing catalog/creator work is retained.
- Existing stable plant UIDs can be referenced by supplied demand records. They are references for this diagnostic ledger, not a replacement botanical identity database or an automatic live root-zone binding.
- Existing plant care UI displays explicit fallback/ledger diagnostics only when the preview flag is enabled. No additional toolbar or fictitious climate controls.
- Existing weather remains the simulated neighborhood provider. It supplies rain probability, temperatures and wind, **not rainfall depth, quantitative ET0 or measured soil properties**. The adapter preserves those missing quantities as null and explains the legacy fallback. No rain icon/probability is converted into litres.

## Input and evidence contract

`features/soil/water_inputs.gd` validates versioned dictionaries into typed Soil, Layer, Demand and Forcing objects. Field names carry SI units; values must be finite and within documented computational limits. Unknown/null/qualitative inputs are rejected with a reason rather than converted to zero. A valid explicit zero remains meaningful.

Soil fields: profile ID, managed area in m², infiltration limit in mm/day, explicit dryland regime, uncovered-soil Ke and mulch evaporation factor, then layer thickness in metres, volumetric wilting/field-capacity/saturation fractions and drainage limit in mm/day. Absolute water storage is in litres. Require WP < FC <= saturation. Bog/aquatic/unknown regimes report that a specialized water-level model is needed.

Each crop demand references a stable instance UID, versioned simulation profile, named stage, root depth, depletion fraction `0 < p < 1`, managed-area fraction and explicit single Kc or dual Kcb/Ke. Area fractions across a cell cannot exceed one. Root depth cannot reach below the stored layers; expanding roots expose water already present in deeper layers, without adding volume.

Each weather/plant interval specifies UTC start/end, ET0, rainfall and capillary supply rates in mm/day, an explicit frozen-state input and crop demands. It may represent a shorter interval at those rate units. Intervals must be ordered and non-overlapping; gaps pause replay. Stage, root-depth, daylight or weather changes must be supplied as explicit interval boundaries. There is no inferred universal dormant Kc, freezing temperature or species response.

Soil, weather and each crop profile have their own evidence: classification, rationale, method, context, uncertainty, calibration status, review label, version, source URLs and access date where applicable. Development-only fixtures/estimates may retain an unknown access date rather than invent one. Runtime-labelled inputs require a validated calibration label and are never inferred from the research registry. Labels are supplied attestations, not cryptographic or scientific verification. **No runtime-approved coefficient set ships here.**

All values in `tests/fixtures/water_balance.v1.json` are explicitly synthetic/illustrative, including infiltration/drainage. They are not measurements for a game species, greenhouse or commercial mix. The fixture is accepted only with development inputs explicitly enabled. Scientific review and calibrated parameter approval remain separate work.

## Water accounting and model limits

One cell owns one shared array of layer volumes. Plant demands draw from it simultaneously; they do not receive separate reservoirs. `1 mm × 1 m² = 1 L`. The conservation ledger is:

`initial water + rain + capillary supply + gross irrigation = current water + delivery losses + runoff + bottom drainage + actual ET`

Validation checks the residual against `max(10⁻⁶ L, cumulative input × 4×10⁻¹⁴)`, allowing floating-point accumulation. This is numerical tolerance, not asserted measurement precision or an authoritative economic ledger.

The kernel computes FAO-56-inspired TAW, RAW, depletion and Ks. The example FC=.30, WP=.15, root depth=.4 m gives TAW=60 mm and RAW=30 mm for p=.5. At depletion=45 mm, Ks=.5; ET0=5 and Kc=.8 give potential ET=4 and initial actual ET=2 mm/day. The isolated one-day finite-step fixture loses 4 L over 2 m². Canonical replay uses hourly steps, recalculating stress as water changes; it is not an assertion that Euler integration is independent of step size.

The supplied-input FAO daily Penman–Monteith helper checks all named atmospheric units/inputs. Missing quantities return null. Negative net daily ET is clipped to zero; condensation is excluded. No alternative climate approximation is invented when its inputs are missing.

Order within each finite step: bounded rainfall infiltration, capillary input at the bottom, simultaneous demand allocation, then rate-limited downward drainage. Saturation overflow is recorded. Above-FC storage remains in the layer until it drains; WP is an absolute retained volume, not zero water. ET cannot extract below WP in this initial bucket model. Drainage is counted as external loss only when it exits the column; internal transfers do not create water.

Layers are treated as well mixed. Partial root access uses the reached fraction; overlapping shallow roots cannot each claim a separate copy of that accessible fraction. Allocation is conservative and proportionally capped per layer; unmet demand is not iteratively reassigned. Dual-coefficient soil evaporation draws from the surface layer; mulch reduces Ke only. Single-Kc mulch scaling is rejected because it would also reduce transpiration. Hydraulic gradients, redistribution below WP, soil-film detail, ice/snow phase change and oxygen/damage responses are not implemented.

An explicit frozen input holds storage/ET/drainage and sends supplied liquid to runoff. This is a documented fixture behavior, not a completed freezing model. Instantaneous hand-watering impulses apply explicit gross litres and efficiency, with saturation runoff and delivery losses accounted for. Application-duration/infiltration-intensity modeling remains separate. Refill advice computes current FC deficit divided by supplied efficiency; it does not irrigate automatically or prescribe a universal schedule.

## Deterministic real-time replay

`water_replay.gd` advances a copied snapshot to UTC-hour, supplied-input or irrigation-event boundaries. Partial-hour inspections return a separate projection and retain the canonical checkpoint. The APIs persist the checkpoint, never the projection. Therefore many online inspections and one offline catch-up produce the same state for identical recorded inputs/events.

Irrigation is timestamped, ordered and recorded once per cell/time. Duplicate or rollback events fail; no historical water is replayed twice. Event boundaries preserve the same result whether events were queued before offline catch-up or appended online. Clock rollback retains the later checkpoint. Missing history pauses at the last supported time without substituting today's weather or skipping elapsed biological time.

Each call handles at most 256 integration/event steps. Long absences return a resumable checkpoint and incomplete status. History lookup is binary; validation/parsing is bounded by 4,096 supplied intervals, 16 layers and 64 demands. The preview supports at most 64 independent cells, also subject to the existing 2 MB Market save limit. This is a diagnostic capacity limit, not approved final many-pot performance. No per-frame simulation or unbounded catch-up loop was added.

## Development access

On this task branch, open the game project in Godot to import resources, then run:

```sh
godot --path the-allotment-garden-world-v-02 -- --soil-water-preview
```

Alternatively enable the advanced project setting `development/soil_water_preview`. The setting ships false; exported builds cannot enable the development write APIs. Click an existing living plant to see the fallback reason or supplied ledger checkpoint. Normal Water still records legacy care; it does not silently translate 100% into litres or alter this shadow balance.

The reviewed development API is `MarketStore.add_soil_cell(cell)`, `advance_soil_cell(id, until_utc, budget)` and `irrigate_soil_cell(id, at_utc, gross_l, efficiency)`. Cells originate from `Replay.create(...)` with explicit parameters, initial water and supplied history. Existing cell IDs cannot be overwritten/reinitialized. Canonical checkpoints, cumulative totals and pending events are stored atomically under `market.json` → `soil_water.cells`; unknown additional data is preserved. Valid optional records remain readable when the flag is disabled, and unrelated inventory writes retain them. A malformed replacement preserves the previous file.

The new APIs compare the loaded snapshot revision before writing and reject stale diagnostic instances after another completed inventory/care write. They reuse the existing local single-writer store; atomic replacement and revision checks do not establish cross-process transactions or shared-economy authority.

Use the isolated tests to exercise quantified cells. No normal game plant is silently bound to synthetic fixture coefficients. Actual live container/ground membership, move/repot transactions, profile changes and weather-history recording are follow-on integration tasks; this ledger does not claim those #74 workflows work yet.

## Verification and continuation

```sh
python -m tools.item_catalog.check_godot --out /tmp/water-soil-regressions
python -m tools.item_catalog.check_creator --out /tmp/water-soil-creator
python -m unittest tools.item_catalog.test_catalog tools.botanical.test_foundation -q
python -m tools.ai_handoff check
```

The catalog runner now includes the numerical suite, actual MarketStore/care-UI integration and a separate-process write/read restart. Checks cover the reference example and PM calculation, 400 deterministic varied balances, saturation/dry/rain/frozen/capillary cases, soil differences, mulch, shared/shallow roots, explicit stage/daylight boundaries, unchanged inputs, unknown/unreviewed data, duplicate events, rollback, online/offline equality, partial reads, gaps, ten-year bounded catch-up and resumed work. Existing game/creator regressions remain required.

A retained measurement covers 64 one-day numerical replays / 1,536 steps; the exact timing is in the test log. It is a headless kernel measurement, not a rendered many-pot benchmark. Exact source, command results and review state belong in the persistent milestone and live PR. No fresh native Windows/Godot 4.7, graphical screenshot or physical-device acceptance is claimed.

P0 review must assess these explicit approximations and input contracts. Remaining #60 acceptance includes approved site/species/soil parameters, quantitative historical weather recording, live care/binding transactions and broader in-game calibration/performance. After P0 review, continue #74's affordable pot/mix/root-temperature/heater-or-mat sowing slice, multiple seedling identities, move/repot/save behavior and species-evidenced germination. pH/soil mixing, root thermal lag, independent greenhouse climates and equipment are still open. Preserve terrain, saves, official catalog authoring and real elapsed growth.

References: owner-designated [proposed simulation contract on #59](https://github.com/jessicaleigh333/TheAllotment/blob/chatgpt/botanical-1000-intake/docs/SCIENTIFIC_SIMULATION_REFERENCE.md), read without merging research; [FAO-56 reference ET](https://www.fao.org/4/X0490E/x0490e0a.htm), [FAO-56 crop water stress](https://www.fao.org/4/x0490e/x0490e0e.htm). These references establish the stated formulas/contract, not approval of fixture values for arbitrary trees, aquatic plants or cultivars.
