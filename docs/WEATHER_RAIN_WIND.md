# Rain, wind and optional regional weather

This feature extends the existing neighborhood weather provider. It adds moving rain, ground/roof impacts, foliage wind, overcast lighting and original rain/wind ambience to the working garden. Optional Open-Meteo regional model data supplies temperature, rainfall, wind and forecast values for an explicitly selected city. The owner requested both visible effects and real-world weather; the city preference is device-local and is excluded from this public handoff.

## Access and preview

Run the project in Godot and enter the main garden. Click the upper-right **weather icon/temperature**. Scroll through the panel to **Find city**, select the matching result, and enable live regional weather. The last choice persists on that device. **Refresh** retries the feed; switching live weather off restores deterministic simulated neighborhood weather. Source labels distinguish a live regional model, a cached forecast and simulated fallback. The panel supports Fahrenheit/Celsius and shows the next five days. Escape or **Return to garden** closes it.

The same panel has an unrestricted development **Weather preview**: Follow weather, Clear, Showers, Rain & wind, or Windy. A visible badge identifies previews. Preview changes effects only; it does not change provider data, rainfall history, garden saves, the UTC clock or biological age. **Settings → Weather visuals / Weather sounds** control effects independently. Existing global volume/mute and reduced cosmetic motion apply; reduced motion hides moving rain/impacts and freezes foliage. Day/night previews remain separate.

![Actual game rain preview](ai-handoff/evidence/weather-rain-wind/weather-rain.png)

This is an actual Compatibility-renderer capture with an isolated, anonymous profile and an explicitly labelled development preview. It is not evidence of a successful external weather request. New weather art remains subject to owner visual acceptance.

## Approximate seasonal rain (current default)

The owner subsequently requested approximate past-trend rain for now. Live weather is optional, not a prerequisite. `seasonal_rain.gd` uses a versioned humid-temperate monthly estimate: approximately 1,230 mm and 111 wet days per average year, with somewhat wetter summers and a drier autumn. Monthly targets are explicitly provisional tuning, not retrieved station normals. A saved neighborhood seed and UTC day reproduce the same wet/dry day, 3–10-hour rain episode and amount across restart, forecast and bounded history. Leap-month lengths are handled explicitly. The 40-year deterministic statistical check verifies monthly totals/wet-day averages within 25% of the configured targets. No claim is made that a particular real-world date rained. Replace these estimates with cited regional normals when available.

The local owner preference now uses this offline simulation while retaining the previously selected city for a future optional live feed. Simulated source labels say approximate seasonal weather. The blocked network smoke test below now applies only to that optional adapter.

## Data and persistence contracts

- `features/weather/weather_system.gd` remains the shared provider. Existing v1 temperature and wind RNG draws are preserved. After the owner chose approximate past-trend rain instead of an exact live feed, versioned monthly estimates now determine wet days and daily amounts; conditions/rain-chance labels follow those wet days. These synthetic numbers are estimates, not downloaded historical records or calibrated horticultural facts.
- `live_weather_client.gd` uses HTTPS requests only to `api.open-meteo.com` and `geocoding-api.open-meteo.com`. No API key or automatic location detection is used. Requests have time/body limits and no redirects; configured HTTPS proxy and certificate trust are honored. City results require explicit selection. Request serials and requested-location snapshots reject obsolete responses.
- `live_weather_data.gd` validates response shape, primary units, finite/ranged values, UTC timestamps and a nearby model grid. Unknown optional values remain unknown. Provider credit links to [Open-Meteo](https://open-meteo.com/). Regional model output is not an on-site garden sensor or station measurement; 10 m wind is not a measured 2 m garden wind.
- Current interval rain is converted from mm per interval to an average mm/hour. Hourly rain represents the **preceding hour**; daily amounts are daily forecasts. Partial history intervals are prorated estimates, with source/grid/fetch-time provenance. Missing history returns incomplete coverage rather than manufactured zero rain or synthetic substitutions. ET0 remains unknown.
- The cache has a six-hour maximum usable age. Older current observations use covered hourly model values and are labelled cached. Expired, malformed or uncovered data falls back visibly to simulation. Weather time and fetch time are shown separately. Errors preserve previous valid cache data; saves use temporary-file readback before replacement.
- Location, live-mode preference and weather cache live in `user://`, outside Git. Title and Settings writes preserve existing weather preferences. The owner's requested city area was installed only in that device-local preference; it was not verified by a successful geocoder response here. Other installations start with simulation and select their own city.
- The established UTC garden clock, real elapsed plant growth, save identities, official Item Creator/catalog, terrain and paths remain intact. Shared-neighborhood location authority and city-local solar timing remain future work.

## Effects and budgets

`weather_effects.gd` uses up to 512 MultiMesh rain streaks, 64 impacts and 16 ground rays per frame in a camera-local volume. Existing shed, greenhouse and market-stall meshes opt into roof shelter masks; custom future roofs need an explicit adapter. Roof profiles and sampled ground suppress rain below those surfaces and place impacts at their tops. This is a bounded visual approximation, not fluid physics or a universal watertight-building model.

The existing garden surface shader receives direction/speed-dependent foliage flex with an artistic displacement cap. Overcast affects the existing sun/ambient/backdrop without changing layout or manual day/night choices. `weather_audio.gd` synthesizes original bounded rain and wind loops and attenuates them under shelter. Weather does not apply structural damage, move props, accumulate snow, render lightning or add wet-surface materials in this increment.

## Verification and the live-connection blocker

Verified with Linux Godot 4.6.3, the project's tested runtime; the project version marker remains unchanged. Retained evidence is in [weather-rain-wind](ai-handoff/evidence/weather-rain-wind/): fixture-based live-client/parser checks, deterministic weather/effects checks, and actual Compatibility screenshots. The weather source was checked with 18 Godot suites; its seed/harvest follow-up extends the runner to 21 suite types plus three restart phases (see `SEED_HARVEST_RUNE_LOOP.md`). Existing official-writer/restart/export checks and the 48 Python catalog/botanical tests also pass. See the generated milestone for the checked source SHA and final CI result.

The owner approved network access. The environment then rejected adding the two hosts with **“The published configuration does not allow this network access.”** Its existing proxy also rejected a direct HTTPS attempt. No successful external geocoder or current-weather response was obtained. The local preference exists and the adapter/cache/fallback paths are tested with fixtures; a real live connection is still unverified. The environment owner must add both hosts to the **published Internet configuration**, then run the city lookup/current-weather smoke test. Chat approval alone cannot change that published restriction. No bypass was attempted.

To reproduce offline verification from the repository root:

```sh
python -m tools.item_catalog.check_godot --out /tmp/weather-checks
python -m tools.item_catalog.check_creator --out /tmp/weather-creator
python -m unittest tools.item_catalog.test_catalog tools.botanical.test_foundation -v
```

For actual screenshots on an existing graphical display, run `python -m tools.item_catalog.capture_weather --out /tmp/weather-renders`. It isolates all user data and captures clear weather, two animated rain frames and the panel. It does not open a desktop viewer or claim an external request succeeded.

## Unfinished integration

The #60 water/soil foundation already exists separately in [PR #80](https://github.com/jessicaleigh333/TheAllotment/pull/80), in default-off shadow mode. Do not rebuild or silently merge it. This weather branch exposes bounded rainfall/provenance for a later reviewed adapter; it does not activate a scientific water balance, ET0, soil calibration or new mortality rules. Existing starter-care condition-based moisture estimates remain estimates. The #74 pots/root temperature/heaters/germination loop, #61 broader botanical visuals/performance acceptance, native Windows checks and production/shared authority remain open. This increment does not close those umbrella issues.
