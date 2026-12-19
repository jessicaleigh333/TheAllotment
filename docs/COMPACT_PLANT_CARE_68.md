# Compact plant care — #68

**Merged into main:** [PR #99](https://github.com/jessicaleigh333/TheAllotment/pull/99), following explicit owner authorization. Earlier draft/development wording below is historical; native beta acceptance remains separate.

Selecting a living plant now opens three or four small, circular olive/gold icons around its screen position: **Water**, **Inspect**, **Move**, and **Harvest** when the existing harvest handler is ready and has room in stock. The original vector pictograms have one-word hover/focus labels, accessible names/descriptions, soft focus rings and companion status marks. The selected plant's small name/marker remains visible. Icons retain their screen-space size as the garden camera zooms.

Inspect opens the existing care readout with stage, planted/last-watered dates, estimated moisture and outdoor/greenhouse context. Botanical details/portrait, transplant and confirmed Return to Backpack remain available. The larger card is an explicit choice rather than the default. Outside click or Escape closes the menu. Tab/Shift+Tab and directional focus cycle through the icons; menu input does not toggle the walking camera, pan it via keyboard or move the gardener. Native button input consumes clicks before ground-walking selection. Mouse orbit/zoom can still adjust the view and the menu follows/clamps to the selected plant's projection.

## Honest status and unchanged actions

This is a presentation change over the existing stable selected UID and fresh-store watering/harvest/return/transplant handlers. It adds no growth clock, plant dimensions, scientific thresholds, currency, inventory schema or gameplay acceleration. Current water/harvest timestamps, stock and unrelated favorites survive a separate process restart.

Harvest uses the existing real-time readiness function plus stock capacity; green/check appears on focus only when actionable. Immature/unsupported/cooling-down/full-stock harvest is hidden, and readiness refreshes after changes. No new arbitrary approaching-harvest prediction is invented.

**Water stays neutral/question-mark in the current game.** `Growth.conditions` supplies only an approximate moisture estimate; it does not supply verified species/stage suitability or waterlogging bands. Inspect labels that estimate and uncertainty explicitly. We do not treat 100% prototype moisture as proven waterlogging or invent red/green thresholds. The pure presentation mapper supports dry/red/!, approaching/amber/~, adequate/green/check, too-wet/amber/cross with Water disabled, and unknown/neutral/question-mark only when a future reviewed provider explicitly supplies a verified classification. Tests use labelled synthetic classification fixtures; no such verification is claimed for current runtime data. Integrating vetted #60 soil bands remains separate work.

Icons are static with no forced fan animation. Reduced motion also suppresses the existing watering-drop cosmetic effect. Night contrast comes from olive backing, gold edges and text shadows; world lighting and bloom are unchanged.

## Verification

- `tests/verify_compact_care.gd`: actual ground/raised-bed/pot/greenhouse selection, stable UID, three/four contextual actions, focus names and one-word labels, native GUI harvest clicks, no ground-walk command, Tab not changing the camera, movement blocking, estimate-neutral status, synthetic status/overwet fixtures, full-stock readiness, Inspect/return cancellation, outside/Escape, reduced motion and preservation of unrelated saved changes.
- Its `-- --care-restart-read` phase verifies water/harvest timestamps, inventory deltas and favorites in a second process.
- Updated the existing Eden test to use the new visible Water icon instead of the removed default panel row. The same substantive watering/favorite/transplant assertions remain. Existing living-site, HUD, vault and official creator checks remain applicable.
- Actual captures: [ready harvest](ai-handoff/evidence/compact-care-68/care-harvest.png), [water estimate](ai-handoff/evidence/compact-care-68/care-water-estimate.png), [Inspect](ai-handoff/evidence/compact-care-68/care-inspect.png), [night](ai-handoff/evidence/compact-care-68/care-night.png), [960×540 viewport](ai-handoff/evidence/compact-care-68/care-compact.png). Original Godot Compatibility PNGs from a fictional fixture; injected age is test-only, never production acceleration. The full views are 1920×1080.
- Native Windows, physical touch/gamepad and screen-reader acceptance, crowded-canopy selection/occlusion polish, representative hardware performance and owner visual approval remain open. The existing stem-projection picker is reused; this is not a new occlusion-aware 3D picking engine.

Terrain #97, ponds #98, care #99 and palette #100 are now merged through explicit owner authorization. No public beta distribution or online deployment has occurred.
