# Issue 47: playable private seed-to-sale slice

Continuation of existing draft [#44](https://github.com/jessicaleigh333/TheAllotment/pull/44), starting from `790da7432506a521cfa4fc521f35e993df3254c4`. No new market, growth, inventory, journal or Rune ledger was created.

Open **Backpack → Plants and harvest → Choose basil seeds → Place in Garden 01**, then choose a clear spot. The existing basil profile reaches full size after **56 real days**, including offline elapsed time. Return to Plants and harvest to record watering, harvest three sprigs and sell one for two local Runes. The Garden Diary retains watering/harvest observations; the local purse and remaining harvest stock survive vault save/reopen. Selling does not create a new Diary event or change the observation schema. Forecasts remain distinct from measured soil conditions.

The new route explains that these Runes remain in this offline profile; they confer no shared neighborhood balance or trusted provenance. Growth still defaults to device UTC. A per-store optional clock is used only by deterministic tests, with no player-facing speed switch, global clock override or save timestamp rewriting.

## Verification

Godot **4.6.3.stable.official.7d41c59c4** on Linux. Each test used a separate empty temporary `XDG_DATA_HOME`, `XDG_CONFIG_HOME` and `XDG_CACHE_HOME`; no real saves were used.

- PASS `verify_seed_to_sale.gd`: actual seed-selection control, Garden 01 terrain placement, no harvest before day 56, exact full-size threshold, offline store reopen, watering/harvest Diary, three sprigs → one sale → two sprigs and +2 Runes, unsupported sale and repeat/rolled-back harvest rejection, unchanged planting timestamp, vault retention and world reopen.
- PASS existing `verify_plant_care`, `verify_plant_harvest`, `verify_garden_guides`, `verify_market`, `verify_plant_growth` (all 16 existing growing profiles), `verify_local_vault`, `verify_local_profiles`.
- PASS editor import; the sandboxed import printed auxiliary TCP listener diagnostics, without script/import failures.
- PASS actual Compatibility/OpenGL render of the new test on an isolated Xorg dummy display with Mesa llvmpipe. Audio disabled for capture. Screenshot review caught overflowing care notes; wrapping and the shrinkable heading were corrected before final capture. These screenshots use a fictional profile and injected January–March 2027 dates. They demonstrate elapsed-time behavior, not an actual 56-day wait.

Run from repository root, with the environment variables pointing to a newly created disposable directory:

```sh
godot --headless --path the-allotment-garden-world-v-02 --editor --import --quit
godot --headless --path the-allotment-garden-world-v-02 --script res://tests/verify_seed_to_sale.gd
```

For screenshots on a rendering display, omit `--headless` and add `--rendering-method gl_compatibility --audio-driver Dummy -- --screenshot-dir /tmp/seed-evidence`. The script rejects screenshot requests under the headless display driver.

Reviewed captures: [growing steps](ai-handoff/evidence/seed-to-sale-47/growing-steps.png), [harvest control](ai-handoff/evidence/seed-to-sale-47/ready-to-harvest.png), [sale and remaining stock](ai-handoff/evidence/seed-to-sale-47/harvest-sale.png), [Diary after reopening](ai-handoff/evidence/seed-to-sale-47/garden-diary.png). Art remains subject to owner visual approval.

## Separate price review of PR 45

Source reviewed at exact head `b4cf162326e065c3cb55c513f18106c9358b0ea8`. The canonical/runtime atrium price is **40,000 Runes**; the separate test price is **450** only when `OS.has_feature("editor")` and the explicit `--allotment-test-prices` user argument are both present. Exported game templates do not have the editor feature. `Store.buy` checks funds and deducts the resolved cost; paid placement requires owned inventory. Loading does not reprice an owned atrium or reset balances.

Its existing `verify_greenhouse_market.gd` checks canonical values, exact normal/test charge, insufficient funds, no rewrite on load, placement/traversal and reopen/retrieval. Those #45 tests were inspected, not newly rerun by this contribution; native exported-template flag rejection remains an acceptance check for the appropriate export environment. This change introduces no pricing override. #44 and #45 both edit Market screen/store; retain both focused changes during eventual review integration and rerun the combined regression suites. Do not merge automatically.

## Remaining boundaries

Weather/soil effects, plant health and wildlife simulation remain planned. Local files and device time are not fraud-resistant shared currency authority. No live service, save upload, release, payment or automatic main merge occurred. Review #44 and #45 separately; source-owned save-generation/enrollment work remains independent of this gameplay slice.
