# Garden of Eden · playable preview


Based on main ad7bf19 and the [December playtest](GARDEN_OF_EDEN_PLAYTEST_2026-12-12.md). Game revision ae1854f0 on eden-playable. All changes are local. No PR or merge.

## Play on Windows x64

Extract the entire Eden-ae1854f0.zip into a fresh folder. Start Eden.exe alongside Eden.pck. This unsigned playtest bypasses the updater. It uses its own directory under %APPDATA% named The Allotment Preview ae1854f0. Create a new test profile. Existing gardens should be absent. Close the preview and launch the regular game to return. Keep both folders separate. The source checkout still uses the standard save identity.

1. Click open ground to walk, double-click to run, right-drag to orbit and use the wheel to zoom. Try A/D, diagonal turns and stopping, then compare Settings → Smooth edges on and off.
2. In the Market choose sunflower seeds and Decorate inner circle. Use open ground clear of the main paths. Try placing two seeds two grid steps apart. Grid steps are 10 cm. Use ±5° or Rotate. Select Done.
3. Click the seed mound or the centre of a stem. Water it, inspect the model, then transplant it. Try Undo and Redo before Done. Moves save immediately. Use Transplant to preserve records. Returning to Backpack pauses growth and replanting starts a new care record.
4. Cycle Garden lighting through day, night and clock. Toggle Lantern. Save garden and restart. Reopen the test profile to check placement and last watering.

## Checklist and commits

Checked entries are specific increments within the numbered playtest sections. Each section still has open work.

- [x] §3, §6, §8 · 7f6088c. Shared green and brass theme for exploration, save and placement. Optional grid, fine rotation, reduced pair spacing for sunflower, cosmos, daisy and basil. Sunflower centres may be 18 cm apart. These gameplay clearances do not represent horticultural advice. Route, structure and woody plant clearance retained.
- [x] §5 · 07efa5d. Direct plant actions, recorded watering, planting date, stage and harvest readiness for eligible basil and cosmos. The picker targets a projected stem or seed base. Occlusion and dense overlapping stems can complicate selection.
- [x] §2, §4 · 6ac5eef. Physics interpolation, synchronized camera, click walking and double-click running. Movement stops at obstacles. Keyboard movement overrides the target.
- [x] §14–15, §23 · 6846ced. Mature oak, cypress, shrub and hedge cards use the stage model renderer. Darker direct, ambient and background lighting, outlined temperature and a free player-following light.
- [x] §3, §5, §7 · 7347657. Transplant within one area, undo and redo during the move session for plants with stable IDs. Legacy records without IDs can still load. Closest walking zoom respects the vault's two-metre limit.
- [x] §5 · 94a898b. Age-specific portrait, visible water drops, and confirmation before returning a plant to inventory.
- [x] §2, §11, §17 · ae1854f0. Mipmaps for avatar materials, 2× MSAA, session-only Settings toggle. [Matched lateral captures](ai-handoff/evidence/eden/edges.png) show the same motion before filtering above and after both changes below.
- [ ] §2 · Confirm flicker in live Windows play. Software-rendered samples show less edge breakup but cannot establish the cause of the original report.
- [ ] §3–5 · General object moves and undo, obstacle routing, mouse-only pan and all activities, pruning, moisture and health simulation, watering audio and richer history. Water records an observation without changing growth. No new botanical facts or simulated readings.
- [ ] §6–16, §22–26 · Complete the UI, Market audit and lighting collection. The lantern is a light source without a carried mesh. Lunar and weather effects remain open.
- [ ] Remaining second batch and later phases · Avatar artwork, macro discoveries, living grass, Whispers, Dino, new water features, books, ecology, sound and updater work remain open. No private estate or external botanical branch was merged.
- [ ] §43 · Standalone preview only. Native Windows acceptance, signed updates and rollback integration remain open.

## Reproduce

Use Godot 4.7.2 stable. Run the tests only in disposable user data directories. On Linux, from the game directory, run the following with a fresh HOME per test. The restart pair shares its own fresh HOME.

```sh
HOME=$(mktemp -d) godot --headless --import
HOME=$(mktemp -d) godot --headless -s tests/verify_eden.gd
fixture=$(mktemp -d)
HOME="$fixture" godot --headless -s tests/verify_eden_restart.gd -- write
HOME="$fixture" godot --headless -s tests/verify_eden_restart.gd -- read
```

From the repository root, build a separate unsigned preview from committed HEAD with the matching official Windows x64 release template. The tool archives the game into a temporary workspace, gives that copy a revision-specific save directory and refuses to replace an existing ZIP.

```sh
python3 distribution/tools/build_preview.py --godot godot --template /path/to/windows_release_x86_64.exe --out /path/to/previews
```

## Validation

All 31 Godot verification scripts passed across the batches using 4.7.2 on Linux. The ground-cover rendering test used Mesa OpenGL, and the other 30 scripts ran headless. Reruns included the editor slider after fixing its dawn-sensitive test, avatar material filtering and the vault settings toggle. Earlier tests were not all repeated at the final revision. No existing garden data was used.

The final ZIP extracted successfully. The packaged title and world booted and the two-process restart check passed against Eden.pck on Linux with fresh user data. The empty-folder guard also refused a previously used fixture. Windows execution remains untested. The editor reported sandbox socket and HDR metadata warnings during export. The profile entry and short title runs reported four objects left on shutdown.

[Lantern and plant actions](ai-handoff/evidence/eden/lantern.png) were captured in the running game with a test seed selected by script. Automated images are not a creator playtest.

ZIP SHA-256 `c18dcfc8ffba0fc85e960686d22d0d142e08445e39efecfa5edfea83d66fa918`.
