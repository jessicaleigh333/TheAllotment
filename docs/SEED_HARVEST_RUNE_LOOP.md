# Seed → mature plant → harvest → Runes → seed

The owner requested verification of three playable steps: seeds grow to mature harvestable plants; harvested produce sells for Runes; those earnings buy seeds that can be planted again. This follow-up is based on the weather branch in PR #83, so its combined build includes the owner's approximate offline seasonal rainfall. Follow the live PR for review/merge state; do not assume this code is on main.

## Play the loop

1. Open **Backpack → Plants and harvest**. Choose basil, cosmos, Shasta daisy or lavender seeds. The shortcut opens **Market → Seeds** and clears search/owned-only filters.
2. Press **Buy · 5 Runes**. A packet represents one planting. Choose **Place in Garden 01** (or **Decorate inner circle**) and click a clear allowed soil location. Placing consumes one owned packet; another planting requires another packet. Cancelling or an invalid location does not consume it.
3. Growth follows real elapsed days, including time offline. Return to **Backpack → Plants and harvest** for stage, watering and harvest controls. Harvest appears at the existing full-size boundary and respects its repeat interval.
4. Press **Harvest**, then **Sell one for … Runes** for the harvested stock. The purse and top balance update immediately. Sell the whole first harvest for 6 Runes, choose seeds again, buy a new 5-Rune packet and plant it. One Rune remains from that harvest.

| Existing crop | Seed to full size | Harvest | Units per harvest | Runes per unit | Repeat interval |
| --- | --- | --- | --- | --- | --- |
| Sweet basil | 56 real days | Basil sprig | 3 | 2 | 14 real days |
| Cosmos | 90 real days | Cut stem | 2 | 3 | 14 real days |
| Shasta daisy | 365 real days | Cut stem | 2 | 3 | 21 real days |
| Lavender | 730 real days | Flower spike | 3 | 2 | 365 real days |

These four existing species form the supported harvest loop. Other ornamental/tree seeds still grow using their existing profiles; this change does not invent harvest recipes for every plant. Existing age/size curves are representative ideal-condition growth estimates, not a completed weather/health/flowering model. Cut stems/spikes are decorative harvests. Yields, Rune prices and repeat intervals are local game tuning, not sourced biological yields or approved shared-market prices.

Ordinary seed packets, including legacy aliases, now cost **5 Runes**, replacing the former free seed acquisition rule in response to the owner's request. One shared catalog helper supplies the purchase price used by store and UI. Existing free decorations and nursery plants, the 1,250-Rune starting purse, authored item pricing and unrestricted developer Item Creator access remain intact. Existing saved seed inventory remains usable. Harvest sales affect only the current local profile's purse; no payments or shared authoritative economy are introduced.

## Existing work reused

This selectively adapts [PR #44](https://github.com/jessicaleigh333/TheAllotment/pull/44) (`d114a01`, seed shortcuts and per-store test-clock seam) and [PR #56](https://github.com/jessicaleigh333/TheAllotment/pull/56) (`77b0691`, daisy/lavender recipes and four-variety acceptance). It extends current code rather than replacing store/screen files with those older versions. The newer official Item Creator/catalog writer, container/care system, model helpers, saves and scene layout are retained. Do not blindly reapply the old overlapping implementations.

The earlier #56 work cites [University of Maryland Extension — Lavender](https://extension.umd.edu/resource/lavender), [RHS — Leucanthemum × superbum](https://www.rhs.org.uk/plants/98781/leucanthemum-%C3%97-superbum/details), and [NC State Extension — Shasta daisy](https://plants.ces.ncsu.edu/plants/leucanthemum-x-superbum/common-name/shasta-daisy/) for flower-spike/cut-flower uses. These references were inherited from that reviewed development branch, not re-fetched in this task. None establishes our unit counts, Rune values, exact growth knots or repeat timers.

## Verification

`tests/verify_seed_harvest_loop.gd` adapts the existing four-variety test. It creates an isolated fictional profile with exactly 20 test Runes, buys and plants all four initial packets, and reaches zero. It then checks each species one second before and exactly at its existing real-day maturity, actual mature model stage, UI harvest/sale conservation, a fresh packet bought entirely from earned Runes, and actual terrain placement of that new seed. It also checks repeat intervals, rollback/replay rejection, seed-stock depletion, an empty purse, unknown crops, failed-save preservation, stable placement IDs, vault/reopen and twelve Diary observations. Test clocks are injected only into test-created store instances; gameplay uses real device UTC and exposes no growth speed-up.

The runner additionally starts **three separate Godot processes** using the same isolated test directory: buy/plant basil → reopen at its real elapsed boundary and harvest/sell → reopen with the earned 6 Runes and buy/replant, retaining 1 Rune. No test rewrites planted timestamps to manufacture age.

The complete catalog runner now runs 21 Godot suite types plus those three restart phases. Existing official-writer/restart/export/scale/workshop/living-site checks pass. Extra Eden traversal/transplant and separate-process planted-seed restart checks preserve old care state and identity. See the generated milestone and live CI for exact results/source SHA. The project version marker is unchanged; Linux Godot 4.6.3 is the tested runtime. Native Windows acceptance remains separate.

Reviewed [actual Compatibility screenshots and logs](ai-handoff/evidence/seed-harvest-rune-loop/) use an anonymous isolated fixture and explicitly show injected test dates. They demonstrate rendered controls and balances, not waiting real years in this session or final owner art approval.

From the repository root:

```sh
python -m tools.item_catalog.check_godot --out /tmp/seed-loop-checks
python -m tools.item_catalog.check_creator --out /tmp/seed-loop-creator
```

For actual screenshots on an existing display, run the same `verify_seed_harvest_loop.gd` script without `--headless`, with Compatibility/Dummy audio and `-- --screenshot-dir /tmp/seed-loop-renders`. Always provide disposable `XDG_DATA_HOME`, `XDG_CONFIG_HOME` and `XDG_CACHE_HOME`; never run fixture scripts against player saves.

The separate #60 soil foundation in PR #80 and #74 winter root-temperature/soil/propagation work remain independent. Rain still uses explicitly estimated seasonal tuning, and precise live-weather verification is optional for now. This change does not close broad #61/#68/#74 scopes or authorize an automatic main merge.
