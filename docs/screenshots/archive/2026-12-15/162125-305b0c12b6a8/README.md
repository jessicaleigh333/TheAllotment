# Actual game screenshots

Captured **2026-12-15T16:21:25.887899Z** · game **0.2** (application name label; not a release version)
Game branch: `feat/seed-harvest-rune-loop` · commit [`305b0c12b6a89e32acd00cb4bc8cdd0f4d597ff5`](https://github.com/jessicaleigh333/TheAllotment/commit/305b0c12b6a89e32acd00cb4bc8cdd0f4d597ff5)
Godot **4.6.3-stable (official)** · gl_compatibility · llvmpipe (LLVM 19.1.7, 256 bits) · private Xorg/dummy

Actual rendered viewports, with disposable fictional saves. Fixture weather is fixed at 2026-06-15T12:00:00Z; lighting/cameras and fixture ages are explicit per image. These are not owner saves or evidence that every preview is reachable from normal navigation.

[Machine-readable metadata](manifest.json) · [Full gallery](GALLERY.md) · [Workflow and retrieval instructions](https://github.com/jessicaleigh333/TheAllotment/blob/67bb97fe19f9ebec44ac0fb09e13de86cbb9f0ea/docs/screenshots/README.md)

| Screen | Access / scope | Resolution |
| --- | --- | --- |
| [Title and seasonal menu](title-screen.png) | F5 → title screen · **playable** | 1920×1080 |
| [Local profile selection](profile-menu.png) | Title → Login · **playable** | 1920×1080 |
| [Courtyard and walking avatar](garden-courtyard.png) | Enter garden · **playable** | 1920×1080 |
| [Nine-garden overview](gardens-overview.png) | Garden → camera pan/zoom · **inspection** | 1920×1080 |
| [Garden 01 and raised beds](garden-01.png) | Garden 01 · **inspection** | 1920×1080 |
| [Existing garden greenhouse](greenhouse-exterior.png) | Garden 01 → outer utility area · **playable** | 1920×1080 |
| [Greenhouse interior inspection](greenhouse-interior.png) | Existing greenhouse · **inspection** | 1920×1080 |
| [Avatar in the game world](avatar-garden.png) | Garden → walking mode · **inspection** | 1920×1080 |
| [Shop and plant model preview](shop-plants.png) | Shop → Plants · **playable** | 1920×1080 |
| [Seed shop](shop-seeds.png) | Shop → Seeds · **playable** | 1920×1080 |
| [Playable botanical catalog](botanical-catalog.png) | Shop/Backpack → Botanical catalog · **playable** | 1920×1080 |
| [Backpack and harvest stock](backpack-harvest.png) | Backpack → Plants and harvest · **fixture** | 1920×1080 |
| [Developer Item Creator](item-creator.png) | Backpack → + Create New Item · **playable** | 1920×1080 |
| [Apiary, workshop and local shop controls](workshop.png) | Backpack → Workshop & shop · **playable** | 1920×1080 |
| [Weather and forecast](weather-panel.png) | Weather icon · **fixture** | 1920×1080 |
| [Rain and wind effects](rain-wind.png) | Weather → development preview · **fixture** | 1920×1080 |
| [Night lighting](night-garden.png) | Garden lighting → night preview · **fixture** | 1920×1080 |
| [Louise and Growing Guide](help-guide.png) | Garden → Louise and Growing Guide · **playable** | 1920×1080 |
| [Garden Diary](garden-diary.png) | Garden → Garden Diary · **playable** | 1920×1080 |
| [Settings and local vault](settings.png) | Garden → Settings and local vault · **playable** | 1920×1080 |
| [World Map placeholder](world-map.png) | Garden → World Map placeholder · **placeholder** | 1920×1080 |
| [Surface and paths editor](garden-editor.png) | Shovel/trowel → Garden Editor · **playable** | 1920×1080 |
| [Standalone avatar appearance workshop](avatar-workshop.png) | F6 on features/avatar/screen.tscn · **standalone** | 1920×1080 |
| [Multilevel greenhouse study](atrium-study.png) | F6 on staging/greenhouse_atrium_study.tscn · **staging** | 1920×1080 |

## Rendering and access findings

**Visual review: reviewed**. Final owner art approval is separate.

- Renderer diagnostic: WARNING: Could not set V-Sync mode, as changing V-Sync mode is not supported by the graphics driver.
- **friends**: Placeholder panel: Friends is coming soon.  Your garden is waiting while we prepare this feature.
- **messages**: Placeholder panel: Messages is coming soon.  Your garden is waiting while we prepare this feature.
- **events**: Placeholder panel: Events is coming soon.  Your garden is waiting while we prepare this feature.
- **challenges**: Placeholder panel: Challenges is coming soon.  Your garden is waiting while we prepare this feature.
- All 24 final PNGs were inspected at native 1920×1080. No missing-texture checkerboards or shader compilation failures were observed; the renderer reported only its unsupported VSync-setting warning.
- backpack-harvest.png / workshop.png: Beeswax and Cotton wick cards visibly reuse the garden-lantern illustration. Ingredient-specific artwork would prevent misleading identification.
- night-garden.png: In this default unlit night preview, the avatar and paving are difficult to distinguish while HUD controls remain bright. No placed lamp or player lantern was enabled in this fixture; assess default navigation visibility separately from illuminated scenes.
- garden-editor.png: The weather preview/source overlay remains visible behind the left editor panel, leaving partially covered text. Hide or reposition the weather overlay when the editor replaces the normal HUD.
- gardens-overview.png / greenhouse-interior.png: The persistent lower-right control block obscures part of the scene. An optional compact/hidden inspection HUD would improve overview and interior review.
- shop-seeds.png: Different seed species share very similar soil-patch thumbnails; the species names carry most of the distinction. This is an artwork/discoverability observation, not a claim that planting is broken.
- backpack-harvest.png / weather-panel.png / item-creator.png: Long guidance/forms require vertical scrolling; lower harvest/sale, city and material controls are below the initial view. Scrollbars are present and no screen-bound overflow was observed in these captures.
- greenhouse-exterior.png / greenhouse-interior.png: Greenhouse glazing is very faint against the lawn and sky; structural frames remain visible. Interior inspection is a posed camera, not evidence of tested player traversal or climate behavior.
- avatar-workshop.png: The actual appearance editor explicitly says main-menu access is coming later. It is captured through its standalone scene; normal avatar navigation is not claimed.
- atrium-study.png: The multilevel greenhouse is a dimension/collision study with plain staging materials. Purchase/estate integration belongs to separate unmerged #45/#66 work and is not exposed by the selected development build.
- title-screen.png / profile-menu.png: The illustration is pillarboxed at 16:9, preserving its original proportions. The visible profile is the fictional Visual Playtest fixture.
- Full-HD software rendering and automated menu/movement/fixture-harvest checks passed. This review is not native Windows acceptance, a production performance benchmark or final owner art approval.

## Automated observations

- Actual avatar click-to-walk command moved the player more than 0.2 m.
- Fixture mature basil harvested through the actual store; no official catalog write.
