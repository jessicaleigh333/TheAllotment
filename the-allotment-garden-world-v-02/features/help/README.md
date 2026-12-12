# Help / Louise

The HUD's Help button opens `screen.tscn`. Louise introduces the existing Market, Backpack care and Garden Diary. Growing Guide contains sourced sweet basil and cosmos advice; Soil & wildlife adds real-garden observation prompts for soil, pollinators and habitat, with RHS links. Advice is readable offline; following a source link needs a browser and connection.

These notes do not identify pests, measure soil moisture or simulate wildlife. In-game water and harvest actions use the existing Market store and Diary, with real-time growth unchanged. Botanical registry entries remain research-only until reviewed through the existing publication pipeline.

Run `godot --headless --path the-allotment-garden-world-v-02 --script res://tests/verify_garden_guides.gd` with isolated XDG data to check tabs, source links, Diary save/reopen and Escape navigation.
