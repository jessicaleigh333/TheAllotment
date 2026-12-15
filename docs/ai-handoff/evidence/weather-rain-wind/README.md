# Weather verification evidence

Actual Linux Godot 4.6.3 checks and Compatibility renders from the weather branch. Screenshots use an isolated anonymous profile, day-light preview and explicit Clear / Rain & wind visual overrides. No owner location or actual fetched weather is shown. The second animated rain frame is reproduced by the capture tool; its changed pixels are checked during capture.

`verify_live_weather.log` is fixture-based and deliberately submits malformed JSON to confirm previous cache preservation. Its parse-error diagnostic and shutdown leak warning do not represent an external request. All assertions passed. `verify_weather_effects.log` verifies moving positions, budgets, shelter, wind/lighting/audio preferences, rainfall and preserved clock/save state; `verify_weather.log` checks the existing forecast/HUD behavior. Official-write/read logs verify the existing creator remains functional; Python output contains 48 passing catalog/botanical tests.

The real external geocoder/current-weather connection remains blocked by the environment's published Internet configuration despite owner consent. This evidence does not claim otherwise. Native Windows checks, final visual acceptance and scientific soil/plant integration remain open. See the generated weather milestone for source SHA and PR checks.
