# Living opening screen — owner-approved direction (2026-12-16)

![Victorian Garden Morning concept](victorian-garden-morning.jpg)

Jessica approved this opening-screen concept and requested multiple backgrounds that rotate or change seasonally. The reference is art direction, not a screenshot of completed gameplay. Original full-resolution PNG is in her ChatGPT Library: https://chatgpt.com/library?file_id=libfile_94b0c8831934819187c8c806fa3469e7&account_id=personal . The repository JPEG is a compressed copy for review.

## Implementation
- Keep the antique gold serif title, muted translucent olive menu, understated ornament, and highly detailed garden. Use real interactive Godot controls; do not bake title/buttons into production background art. Preserve existing save/account/key flows and accessible focus states.
- First approved scene: Victorian garden morning, open iron gate, cottage and glass greenhouse, lush flower/vegetable beds, central fountain, Dino waiting near the gate, garden journal, steaming cup and warm lantern on a bench.
- Support a data-driven collection of menu scenes, with seasonal tags and optional day/night tags; choose a matching scene using the game's configured calendar/time convention, not an assumed northern hemisphere if the garden is elsewhere. Rotate matching scenes between launches or gently cross-fade when idle. Fall back to available art if a matching scene is missing. Do not block opening the game.
- Future scenes: spring blossoms, summer abundance, autumn foliage, winter frost/snow where appropriate, evening lantern-lit garden. Multiple variants per season may be added without code changes. This list is proposed art direction; don't claim all backgrounds already exist.
- Eventually animate garden breeze, butterfly/bird motion, fountain, Dino idle behavior, lantern flicker, cup steam. Prefer efficient effects; keep the menu usable on lower-end hardware, with reduced-motion/static mode.
- Independent optional classical music and nature audio, with controls to mute either. Use licensed/public-domain recordings appropriately. No compulsory loading cinematics.
- Menu actions shown in mockup are Continue, New Garden, Settings, Quit; map to existing menu functionality without deleting other necessary account/save/help controls. Avoid redundant copy; a rotating horticultural quote is optional where it fits.

## Acceptance
1. Approved art is visible as a reference; production menu uses separate background and functional controls.
2. Seasonal selection, rotation and fallback can be tested with mocked dates and a one-scene installation.
3. Continue/new game/settings/quit and existing key/save features remain functional offline; keyboard/gamepad navigation and menu legibility checked.
4. Reduced motion and independent audio controls work; report actual Godot smoke-test results and seasonal screenshots.
