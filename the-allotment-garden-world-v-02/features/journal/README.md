# Garden Diary

The HUD's Journal button opens `screen.tscn` and reads the active profile's existing Market store. It lists the last 200 recorded watering/harvest actions, newest first, with UTC dates. History survives retrieving a plant and reopening its profile through the vault.

Soil condition, pest identification, pollinator sightings and wildlife records are not yet saved. Extend the existing bounded observation schema and profile/vault migration tests when those become modeled; do not create a second diary or imply that a forecast proves soil moisture.
