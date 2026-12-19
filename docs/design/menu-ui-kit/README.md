# The Allotment – 2D interface kit, round 1
Owner direction: all menus must feel logical and unified. This is reference art plus a working standalone Godot 4 theme starter, not a replacement game or an integrated runtime feature.

## Canonical navigation
Garden, Build & Landscape, Market, Backpack, Botanical Field Guide, Garden Diary, Wardrobe, Community, Settings; separate Save Garden treasure chest. Help/Growing Guide remains readily accessible. One consistent compact collapsible sidebar, one back/close grammar, Escape unwinds topmost modal. Actual available functions and settings must be preserved. Developer tools stay outside player navigation. The Field Guide only opens directly from the sidebar and an optional Garden Diary record link; not from the Market or inventory.
The sample art may differ from this canonical route list; use this written specification for navigation and actual game data. All figures, prices, plant facts, icons, inventory counts and extra currencies in mockups are illustrative; never introduce other currency or fictional data. Keep Runes and the actual game registry, verify facts independently. Generated art is a direction for live layouts, not text or controls to bake into a background.

## Use of the kit
- Each PNG depicts a different screen. Use as layout references only; recreate interface as Godot Control nodes. Pair actual shop interiors and exterior concepts from #112. Do not flatten the entire UI into an image.
- theme/allotment_shared_theme.tres: import into the existing project and assign to a common Control root or shared scene after checking existing theme. It supplies an initial forest/ivory/gold palette, button states, focus treatment, panel styles, text input, popups and scrollbars.
- theme/generate_theme.gd: source that reproducibly generates the resource. This uses plain built-in StyleBoxFlat, not the final ornate artwork, custom fonts or all game-specific widgets; add approved botanical accents and legally usable font resources in the production project.
- theme/project.godot, preview.tscn, preview.gd make a small standalone theme sandbox. Do not copy project.godot over the game project. Preview only simulates menu navigation and selection; no game data or actions.

## Layout rules at 1280x720 baseline
- Use Containers, anchors, minimum sizes, scroll areas and theme variations. Use consistent gaps (8/12/16 px), 16 px general margins, accessible 42 px minimum interaction height where practical, body text at least 16 px baseline; scale up and support keyboard/gamepad focus.
- Keep World HUD compact; sidebar collapses to icons, tool hotbar can hide when irrelevant, always show essential current status. Avoid covering the world with fixed empty panels.
- Market: categories specific to current shop, search, thumbnail cards, optional selected-item detail, real Rune price and quantity/basket/checkout actions. Zero botanical catalog links. Use each shop's art as backdrop, never as a clickable picture of controls. Seed merchant has macro seed/propagule and mature plant thumbnail; nursery supports seedlings/mature plants where available. Garden Treasures and Lantern Shop show rotatable actual model previews and relevant dimensions/materials; Tool Shed shows real tool stats and purchase ownership; wardrobe shop allows appropriate try-on.
- Backpack: organized actual owned-item grid, quantity, use/equip/place/pin and contextual detail only on selection; no prices.
- Build & Landscape: mode tabs, contextual tool/action toolbar, live preview on garden terrain, no editing modes unrelated to selection; keep terrain/paths/blueprints actual operation, undo/redo and save compatibility. Hide side panels when irrelevant.
- Field Guide: standalone leather book, A–Z index/search, accurate species illustrations and sourced text, zoom, sources, diary link; all 26 letters accessible with scrolling or tabs. No commerce.
- Wardrobe: centered real avatar, no hat required, category/thumbnail palettes, live layering/preview, save look and return; controls on preview only, no extra currency. Background picker can collapse. Empty categories hide detail.
- Garden Diary: standalone scrapbook with calendar landing view, page for chosen date, personal tabs, photos, notes, stickers, drawing, plant/wildlife observation links. Only actual editable notes; no mandatory prompts.
- Community: separate Hall of Gardeners/Friends wing, Garden Post and real world map when implemented; do not invent online users or expose unsupported actions.
- Settings/help: compact grouped settings (controls, graphics, sound, access, saves), actual existing options, save status and confirmation for irreversible actions. No giant plain empty panes.
- Pause: resume, save, settings, help, return to title, confirm unsaved exit. Use existing rules.
- Share style but preserve content-specific UI: book pages are not item cards; shopping is not inventory; construction is not shopping.

## Standalone verification
Godot 4.8 headless:
  godot --headless --path theme --script res://generate_theme.gd
  godot --headless --path theme -- --test-ui-kit
Both exited successfully. Theme saved/reloaded and button/parchment styles were checked. Sandbox verified navigation state, scoped search visibility, and selection panel hiding. The game itself was not available in this standalone test; Codex must integrate and test all actual routes, inventory, commerce, saves, accessibility and inputs on existing project. Do not claim mockups or sandbox functionality as game integration.
