# Garden Events — rotating garden vistas

Jessica's design direction: let the Garden Events screen feel like a window into the most beautiful gardens of The Allotment. Use a rotating collection of quiet, high-detail, seasonal garden vistas rather than a single plain menu background.

## Collection
- spring-wisteria-garden.jpg — spring bulbs, wisteria and stone pergola
- summer-rose-garden.jpg — mature roses, lavender, fountains and garden pavilion
- autumn-kitchen-garden.jpg — abundant raised beds and harvest-season colors
- winter-glasshouse.jpg — snowy grounds and welcoming illuminated conservatory
- moonlit-water-garden.jpg — softly illuminated pond, stone paths and waterfalls
- wildflower-meadow.jpg — meandering path, flowering meadow and pollinator habitat

These are original game-inspired concept backgrounds, not screenshots of the current live 3D game. Use them directly as 2D background assets and as visual targets for achievable in-game gardens. Each is supplied separately, with no text or controls baked in.

## Integration for Codex
1. Import the JPEGs into the game art directory as Texture2D resources. Create a full-rect Control with event_background_rotator.gd attached, behind the existing Garden Events content. Configure its exported backgrounds array with all six textures. Keep it mouse-transparent and non-focusable; size it to the screen.
2. Use 25 seconds of viewing time per image and a gentle 1.2-second crossfade as initial settings. Shuffle all six without immediately repeating one. Respect user motion preferences: wire a static-background option to set_rotation_enabled(false) and reduced-motion to set_reduced_motion(true); for a fully still view turn off rotation as well. Pause when the screen is closed/hidden. Keep an empty collection transparent over an existing fallback background.
3. Layer a subtle localized deep-green/charcoal scrim under event text and cream/dark high-contrast content cards only where needed. Keep the surrounding view as visible as possible. Use the shared menu theme, not a new unrelated style. Do not fill all unused screen space with oversized opaque panels.
4. Preserve the existing Garden Events data, calendar, notices, buttons, navigation, scroll position, selected event, keyboard focus, and simulation clock across fades. Image selection is decorative only; optionally prefer images matching the season while still rotating through the wider collection. Do not imply that an illustrated event is actually scheduled.
5. Validate all six assets in the real scene at 1280×720 and 1920×1080, plus smaller/wider aspect ratios. Confirm no clipping of controls, unreadable labels, or event interaction regressions. Verify the first image loads immediately, a complete shuffle cycle has no consecutive duplicates, hiding pauses rotation, user settings work, and the screen works offline. Consider later replacing or augmenting the collection with gorgeous screenshots from actual playable garden builds.

## Starter component
event_background_rotator.gd is a reusable Godot 4 Control implementation (no dependencies beyond Godot). The isolated test_project includes a copy of the component for a runnable headless smoke test:
`godot --headless --path test_project --script test_rotator.gd`
The component was tested separately from the game for shuffle cycle, duplicate/null/empty/single-image handling, visibility pause, rotation toggle and reduced motion. Actual Garden Events scene integration and visual QA remain for Codex.
