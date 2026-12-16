# Avatar dressing-room environments — owner-approved art direction (2026-12-16)

Jessica approved BOTH complete moodboards, the French dressing-room concepts, and requested an additional outdoor waterfall stone terrace. Include every concept in the expandable dressing-room selection; related issue #82. These are original concept-art references, not finished runtime scenes.

![Approved moodboard A](moodboard-previous.jpg)
![Approved moodboard B](moodboard-latest.jpg)
![Outdoor waterfall stone terrace](outdoor-waterfall-stone-terrace.jpg)

## Scene collection
- Garden Pavilion; French Salon; Parisian Boudoir; Cottage Farmhouse; Whimsy Witchy; Earthly Glow; Waterfall Terrace; Botanical Conservatory; Midnight Garden.
- French Château; Orangery Conservatory; Parisian Atelier; Cottage Retreat; Whimsy Witchy; Earthy Bohemian; Moonlit Glow; Waterfall Terrace; Stone Garden Court.
- Outdoor Waterfall Stone Terrace: broad natural dry limestone standing area, quiet neutral stone backdrop directly behind avatar, cascading water at edge, French château garden arch, ferns, roses, restrained magical glimmers.
- Treat obvious repeated theme names as distinct selectable visual variants if the compositions differ, not duplicates in code.

## Individual reference art
- [candlelit-enchanted-witch-s-boudoir.jpg](candlelit-enchanted-witch-s-boudoir.jpg)
- [enchanted-french-cottage-dressing-room.jpg](enchanted-french-cottage-dressing-room.jpg)
- [enchanted-garden-couture-dressing-room.jpg](enchanted-garden-couture-dressing-room.jpg)
- [french-cottage-witch-dressing-room.jpg](french-cottage-witch-dressing-room.jpg)
- [moonlit-enchanted-french-dressing-room.jpg](moonlit-enchanted-french-dressing-room.jpg)
- [parisian-rose-garden-dressing-room.jpg](parisian-rose-garden-dressing-room.jpg)
- [romantic-chateau-dressing-room-waterfall-view.jpg](romantic-chateau-dressing-room-waterfall-view.jpg)
- [sunlit-french-cottage-dressing-room.jpg](sunlit-french-cottage-dressing-room.jpg)
- [victorian-dressing-room-in-golden-light.jpg](victorian-dressing-room-in-golden-light.jpg)

## Implementation requirements
- Add a data-driven background picker to the existing Avatar Creator / Clothing Shop preview, independent of clothing, with stable IDs, preview thumbnail, readable name, and remembered choice. Keep all dress and accessory functionality in #82 intact.
- Do not use entire moodboard sheets literally as runtime backgrounds or bake interface/text into art. Produce separate clean single-scene assets or lightweight 3D scenes. Preserve wide neutral central avatar silhouette area and enough visible floor for full-body preview. Keep decorative objects, architecture, flowers, water and lighting around the periphery; subtle depth blur if helpful. Do not visually crowd clothing and accessories.
- Ensure neutral, adjustable avatar key/fill lighting across dark and bright scenes so color/material previews remain legible; grounded feet/contact shadow, consistent camera framing across body sizes, rotation and zoom. No visual interference with menus; avoid clipping and keep controls readable at common aspect ratios.
- Prioritize an offline-friendly beta slice with one approved French interior and the outdoor waterfall terrace visible and selectable, then populate the remainder. All approved concepts remain in the queue. Prefer optimized textures, static or subtle motion, optional ambience, no mandatory costly effects; preserve existing save compatibility.
- Verify selection, persistence, full-body/zoom preview, clothing readability in dark/light scenes, UI layout, memory/performance and actual Godot runtime evidence. Mark incomplete scenes distinctly; do not claim that these design JPEGs are finished gameplay.

These JPEGs are compressed review copies of original generated concept artwork.

## Avatar editor UI and hidden details — owner direction (2026-12-16)

![Appearance editor concept](avatar-editor-appearance.jpg)
![Optional Dino visit and subtle hidden rune inscription concept](avatar-editor-dino-runes.jpg)

Use the approved main menu's shared gold serif typography, thin antique-gold borders, olive translucent surfaces, high-contrast readable labels, botanical flourishes, and focused state. Keep every earlier titled moodboard scene and approved individual French reference in the selectable dressing-room collection; the new editor mockups are not replacement backgrounds.

- Left: appearance, hair, clothing, accessories, dressing room; clear selected state, icons paired with text. Center: full body on neutral clear standable space with rotation/zoom controls below. Right: contextual section, inclusive skin-tone presets, optional custom color picker constrained to side panel, face/eye options, freckles toggle, reset and save/continue. Never use a default popup that obscures avatar. Preserve current rig, customization options, save behavior and clothing catalog. On narrow screens use a responsive drawer/tab while maintaining avatar visibility. Use real Godot controls, not image-baked menu buttons.
- Dino occasionally wanders in, lies near the side or waits near a window/arch; other visits have no dog. Keep him clear of preview silhouette, camera/controls and clothes; reuse his existing character and idle behavior. A simple dismiss or hide option is recommended. Respect performance and reduced motion, do not require pet ownership to use editor.
- Hide small garden rune inscriptions in architecture, stone edges, pottery, books or other decorative details. Use a consistent original game script or the existing game-language scheme if applicable; actual text and translation should be data-driven and localizable. Proposed messages: "Grow kindly", "Good things take time", "Dino was here". The glyphs in the art mockup serve as placement and style cues, not a verified cipher; do not copy meaningless AI-generated letters as functioning messages. Make messages optional Easter eggs, not prerequisites or currency UI. Provide a discoverable translation route for curious players later without blocking core actions.
- Validate using screenshots of every category and selected backdrop, plus dog present/absent and neutral silhouette; verify input, reset, preview, saved customization, contrast and runtime performance on lower-end hardware. The added artwork is a design reference, not a working implementation.


## Final owner-approved dressing-room architecture — hybrid 2D / 3D (Dec 16)

This supersedes earlier suggestions to build fully modeled dressing rooms. Use **2D UI and high-quality 2D scene artwork with a live, independently rendered 3D avatar**; this is a dress-up experience, not a walkable 3D room. Preserve the actual 3D garden gameplay and existing avatar customization/rig.

- Production backgrounds: prepare individual clean, high-resolution images for every approved named scene, with no baked menu, avatar, moodboard title, or clothing. Store a data-driven scene ID/title, image asset, avatar ground anchor, framing/scaling, lighting profile and optional foreground mask/depth layer for each. Existing individual clean images can be reused where suitable; composite concept sheets and UI mockups are references, not runtime backgrounds. Maintain a neutral open silhouette area in each composition, including when viewed at different aspect ratios.
- Layering: back to front — 2D room artwork; live 3D avatar and equipped meshes, with transparent viewport compositing or the project's existing equivalent; a subtle grounded contact shadow aligned to room floor; optional lightweight foreground mask; actual 2D UI controls over safe side areas. The 3D figure rotates independently of the fixed 2D backdrop, scroll wheel zooms in preview, and buttons/keyboard/touch remain available. The preview can zoom into cloth/jewelry without camera motion changing the room image.
- Dino may occasionally appear as a live 3D idle character if existing assets/performance support it, or a separate lightweight animated 2D layer where appropriate. Never permanently bake him into all backdrops. Keep him away from avatar silhouettes and controls. Rune messages can be subtly embedded in imagery or overlaid as separate discoverable, data-driven inscriptions. No full room simulation required.
- Reuse same avatar selections, item SKUs, materials and outfit save state between detailed isolated editor and optimized 3D garden avatar. Room art, interface and presentation layers are independently replaceable. Prefer static imagery initially and optional subtle effects (waterfall motion, lantern flicker, fireflies) only where useful; no costly fully modeled background and no mandatory animations.
- Acceptance: first demonstrate a French interior and outdoor waterfall screen, live full-body 3D model over both 2D artwork backgrounds, changing room without resetting avatar, smooth mouse rotate/zoom, working skin/clothing/accessory changes, centered grounded feet at multiple screen sizes, correct save/reload and transition to garden, measured performance, then wire all approved individual scenes into the data-driven selector. Preserve every approved concept in the implementation queue. Capture actual screenshots and distinguish concept imagery from runtime evidence.
