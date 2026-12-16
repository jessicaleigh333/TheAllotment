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