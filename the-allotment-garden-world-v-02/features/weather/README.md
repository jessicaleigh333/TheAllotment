# Neighborhood weather

Click the upper-right weather icon/temperature in the garden to see current conditions, a five-day forecast, units, source status and city controls. Scroll down to **Find city**, choose a result and enable live regional weather. Without a usable live connection, the game explicitly labels its deterministic simulated fallback. Location and cache stay in device-local `user://` files.

Moving rain/impacts, foliage wind, overcast lighting and original rain/wind audio follow the shared provider. **Weather preview** offers unrestricted development presets without changing provider data, saves or growth. **Settings → Weather visuals / Weather sounds**, global mute/volume and reduced motion apply. Escape or **Return to garden** restores camera input.

Read [the weather implementation/handoff guide](../../../docs/WEATHER_RAIN_WIND.md) for contracts, screenshots, budgets, privacy, checks and unfinished work. The real external feed has **not** been verified in this environment: owner approval was received, but its published Internet configuration rejected the Open-Meteo hosts. Fixture checks and actual game rendering pass.

- `weather_system.gd`: shared provider, preserved temperature/wind draws and a versioned approximate monthly rainfall profile, bounded history.
- `live_weather_client.gd` / `live_weather_data.gd`: optional HTTPS city/model feed, strict normalization, provenance, cache and explicit fallback.
- `weather_panel.gd` / `screen.tscn`: forecast, source labels, city selection, live refresh and development previews.
- `weather_effects.gd` / `weather_audio.gd` / `overcast.gdshader`: bounded rain, authored shelter masks, wind, lighting and sound. Wired by `scripts/courtyard_world.gd`.
- `tests/verify_weather.gd`, `verify_live_weather.gd`, `verify_weather_effects.gd`: existing forecast regression, offline live-client fixtures and actual effects state.
- `tests/capture_weather.gd` and `tools/item_catalog/capture_weather.py`: isolated real renderer captures on an existing display.

The garden retains UTC time and real elapsed plant growth. Regional model weather is not an on-site measurement or a completed scientific soil/health model. Preview with F5 through the welcome flow, or F6 on the main scene. The verified runtime is Godot 4.6.3.

The owner selected **approximate seasonal rain for now**. `seasonal_rain.gd` provides reproducible estimated wet days and amounts without any network requirement. Monthly targets are provisional humid-temperate tuning, not imported historical records. Source labels say approximate seasonal weather; live mode remains optional.
