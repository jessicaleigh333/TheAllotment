# Four playable private harvest varieties

Continues issues #34/#47 and PR #44. This focused change reuses existing catalog IDs, species geometry, real-day growth curves, market inventory, profile saves, vault and Garden Diary. It introduces no species profile, new currency or shared-inventory import.

The Plants and harvest panel now offers seed shortcuts for sweet basil, cosmos, Shasta daisy and lavender. The existing Place in Garden 01 flow plants each seed. At its existing full-size boundary, the player can harvest from the panel, sell individual units from the same backpack and reopen the saved garden with stable placement IDs and care observations.

| Catalog ID | Existing seed-to-full-size target | Harvest | Units | Local Runes per unit | Repeat interval |
| --- | --- | --- | --- | --- | --- |
| `basil` | 56 real days | Sprig | 3 | 2 | 14 real days |
| `cosmos` | 90 real days | Stem | 2 | 3 | 14 real days |
| `daisy` | 365 real days | Shasta daisy stem | 2 | 3 | 21 real days |
| `lavender` | 730 real days | Flower spike | 3 | 2 | 365 real days |

Basil and cosmos amounts, values and intervals are unchanged. Daisy and lavender amounts, local prices and repeat intervals are explicit prototype tuning, not sourced biological yields, approved shared wholesale prices or a new owner economic decision. Existing prices and the 40,000 Rune production greenhouse decision are untouched. All sale proceeds remain in the private offline profile; no asset or Rune provenance is asserted to the shared authority.

The existing full-size ages are calibrated size-growth targets. Flowering, seasons, health, pruning and regrowth are not simulated, so reaching an age does not establish that a real plant would have harvestable blooms. The visible panel states that decorative flower harvests and waiting intervals are prototype tuning and flowering seasons are not simulated. No new edible use is claimed.

## Reference facts and assumptions

- [University of Maryland Extension — Lavender](https://extension.umd.edu/resource/lavender): lavender can be harvested as whole flower spikes near the start of opening, then dried. This supports the type of decorative harvest, not our unit count or yearly cooldown.
- [RHS — Leucanthemum × superbum](https://www.rhs.org.uk/plants/98781/leucanthemum-%C3%97-superbum/details): identifies Shasta daisy and describes perennial growth/deadheading. [NC State Extension — Shasta daisy](https://plants.ces.ncsu.edu/plants/leucanthemum-x-superbum/common-name/shasta-daisy/) describes its cut-flower use. Neither source establishes our quantity, Rune value or exact 21-day repeat interval.

Sources checked 2026-12-06. Existing `plant_growth.gd`, `REAL_LIFE_GROWTH.md` and botanical profile provenance remain authoritative for growth/scale. No new geometry, cultivar or scientific record was added.

## Preview and verification

Import with official Godot 4.6.3 before running tests:

```sh
godot --headless --path the-allotment-garden-world-v-02 --editor --import --quit
```

Use fresh disposable `XDG_DATA_HOME`, `XDG_CONFIG_HOME` and `XDG_CACHE_HOME` for every suite. Never point the tests at an existing player profile. Run `res://tests/verify_harvest_varieties.gd` using `--headless --script`, or omit headless and add `-- --screenshot-dir /tmp/new-capture` to capture the actual renderer. Production clocks remain real UTC; only test-created Store instances receive an injected clock.

The new suite presses every seed shortcut and actual terrain placement control, advances the per-store fixture clock to one second before and exactly at each existing full-size boundary, harvests and sells via the UI, tests every species' exact cooldown, immediate replay and clock rollback denial, stock and Rune conservation, unknown species denial, stable UIDs, vault/reopen and twelve Diary records. It never rewrites saved growth timestamps. All four real-day growth targets are exercised, without accelerating the production game.

Initial resumed checks found two mistakes in the unfinished test fixture: the profile label exceeded the existing 24-character limit, and the Diary assertion used a scientific display alias rather than the canonical catalog label. The fixture was corrected; production profile/name behavior was preserved.

Graphical captures use fictional data and injected future timestamps; they are development evidence, not a live player garden or owner art approval. Owner visual review remains open. Native Windows verification and the new shared-inventory authority are separate workstreams.

Observed results on official Godot 4.6.3: new `verify_harvest_varieties` PASS headless and with the actual Compatibility/llvmpipe renderer; existing `verify_seed_to_sale`, `verify_plant_care`, `verify_plant_harvest`, `verify_garden_guides`, `verify_market`, `verify_plant_growth`, `verify_local_vault`, `verify_local_profiles` and `verify_real_scale` all PASS. Import completed exit 0 with sandbox auxiliary TCP diagnostics; the initial graphical run fell back to dummy audio, and the final capture used explicit Dummy audio. No native Windows execution is claimed.

Reviewed actual 1364×767 captures: [four seed routes](ai-handoff/evidence/harvest-varieties-47/variety-seeds.png), [lavender sale result and repeat timer](ai-handoff/evidence/harvest-varieties-47/lavender-sale.png), [persisted Diary](ai-handoff/evidence/harvest-varieties-47/varieties-diary.png). The scrollable panel contains all four species; the Diary is also scrollable. These show the existing artwork and fictional fixture state; no new art is marked approved.
