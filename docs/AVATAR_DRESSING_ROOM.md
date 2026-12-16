# Hybrid dressing-room foundation — issue #82

This is the first playable two-room beta, on `feat/82-hybrid-dressing-room` in [PR #90](https://github.com/jessicaleigh333/TheAllotment/pull/90). It extends the existing avatar rather than implementing the full wardrobe collection in #82. Main integration and owner art approval are separate from tested behavior.

## Access and working behavior

- **Login / Create Account → Your garden self · Dressing room** selects or creates the local profile, then opens the room. Ordinary Enter garden remains available.
- **Garden → lower-right exploration controls → Your garden self · Dressing room** saves through the existing local vault before leaving. A failed save keeps the garden open with its existing vault error feedback.
- F6 on `features/avatar/screen.tscn` also opens the same room.
- Appearance, Hair, Clothing, Accessories and Dressing room categories expose the existing four hairstyles, two outfit shapes, accessory toggles, freckles, eleven dye colors and body/face sliders. Eight skin presets plus inline RGB/hex controls keep the avatar visible. These are the existing appearance options, not newly completed cultural garments.
- Drag horizontally over the preview to rotate; wheel or pinch zooms with clamped distances. Explicit rotate/zoom/reset buttons and a focused preview support keyboard use. Fields, sliders and panel scrolling do not orbit or zoom the avatar. Touch gesture logic is implemented; physical-device acceptance is still open.
- **Save look** uses the existing validated, atomic appearance save. **Save & enter** saves, then opens the existing garden. Back to title leaves unsaved changes as a preview. Reset view preserves appearance and room choice.
- French cottage and Waterfall terrace are available offline. Switching rooms preserves appearance. Room choice is remembered separately for each local profile and included in existing vault backups and first-profile migration.

## Architecture and retained owner decisions

The approved architecture is **illustrated 2D stage + independently rendered live 3D avatar**, not a walkable modeled room. `dressing_rooms.gd` supplies stable scene IDs, image paths, titles, floor anchors and lighting. `dressing_room_ui.gd` composes the fixed background, transparent independent SubViewport and real olive/gold controls. The preview has its own world/lighting, full-body grounding, camera framing and contact-shadow patch. A compact layout replaces the left category stack with a header selector; it keeps the contextual editor beside the avatar.

`gardener_visual.tscn`, appearance validation/schema and the existing garden player remain shared. There is **one saved avatar identity**, not a separate dressing-room inventory or duplicate purchase/save system. This increment reuses the current rig/materials in both places. The future higher-detail preview / optimized in-game quality split still needs production LOD and performance work; it is not completed merely by using an isolated viewport.

All approved scenes and distinct variants remain in [the design queue](design/avatar-dressing-rooms/README.md). The first French stage is a clean-plate derivative of the approved cottage reference; the waterfall stage reuses the approved empty-stage image. Source resolutions and provenance are recorded in the [asset notes](../the-allotment-garden-world-v-02/assets/dressing_rooms/README.md). These environment images are art assets; only the captured native viewport PNGs are gameplay evidence. Neither derivative art nor the existing procedural avatar is declared final approved production art.

Future wardrobes must add real, appropriately sourced garment silhouettes, not represent cultural collections as recolors. Retain stable SKU/template/version/rig/fit/layer/material/source/approval metadata and inclusive eligibility. Extend the existing Clothing/Avatar Shop and official catalog; do not create a parallel store. The developer Item Creator remains unrestricted during development and must continue create/edit/duplicate/save directly into the official version-controlled authored catalog. Its framework is intended for merchandise beyond lighting.

Optional Dino visits, restrained rune messages, ambient layers and decorative plant watering remain future work. Dino should be occasional and peripheral. Decorative plant interactions must stay cosmetic: no growth, inventory, Runes, ownership, rewards or other gameplay-state changes; offline and accessibility preferences must be respected. See #82's latest architecture/optional-layer comments rather than superseded fully modeled room suggestions.

## Verification and visual evidence

Godot 4.6.3 Compatibility rendered the actual game on native X11/Mesa llvmpipe with isolated test saves. The project's existing 4.7 feature marker was retained. The native `verify_dressing_room.gd` acceptance suite passed real GUI drag/wheel/focus isolation, Tab exit from the preview, RGB/hex updates, zoom bounds, two height extremes, compact layout, injected two-touch gesture logic, profile isolation, save/reopen, exact garden appearance loading and a real vault-backed garden/room round trip. The existing avatar, local-profile, profile-entry, title, layout, HUD and vault regressions also passed. The native vault regression emitted two GL texture-cleanup leak diagnostics on shutdown; the dedicated room acceptance/capture did not reproduce them.

The dedicated Avatar dressing room CI job passed its gameplay assertions initially but failed its final log check because ripgrep was missing. The workflow now installs that dependency explicitly. Check the final PR head for the current CI result rather than treating that superseded runner dependency failure as a gameplay assertion failure.

Permanent screenshots **AL-01-054–067** cover both rooms, rotation, face zoom, inline skin colors, hair, current wardrobe, accessories, body/face controls, save feedback, title/garden entry, compact layout and the saved look back in the garden. Thirteen are native 1920 × 1080; AL-01-066 is native 1920 × 1440 with an explicit isolated 960 × 720 logical UI size and uniform 2× scaling. Actual date, version label, source/tool commit, dimensions, hashes and observations are retained individually in the [visual workflow PR #85](https://github.com/jessicaleigh333/TheAllotment/pull/85), under `docs/screenshots/latest/` and dated archives. Earlier standalone avatar screenshots AL-01-040–053 keep their original source/date/meaning.

The first run captured source `1825fd084f47aab122f40926f73b4ded4e2ed7bd` on 2026-12-16. It revealed cramped RGB labels and a capture driver that scrolled before the face-controls page settled. The focused fix and targeted refresh preserve that first reviewed archive; incoming screenshots replace only affected IDs with new provenance. The source application's label is v0.2, not a formal release number. The capture workflow belongs to its own PR; this feature does not silently merge the entire earlier screenshot gallery into gameplay.

A 60-frame steady preview sample took 8.96 seconds on the cloud's software renderer at Full HD. This establishes rendered behavior and a reproducible observation, not hardware performance acceptance. Shared-desktop click/type controls were unavailable; native GUI event dispatch and original viewport exports were used. No real player save was opened or copied.

## Explicitly unfinished

- Expanded garment shapes, sourced cultural collections, wardrobe SKU purchases/try-on/equip and developer clothing templates/catalog integration.
- Production sculpt/topology, expressions, material/animation/fit polish and measured hardware LOD. The imported base remains a procedural prototype; the follow-up fitted corrections below address its neck/hair junctions and existing accessory/trouser shapes.
- Remaining approved room art, picker thumbnails, scene-specific foreground layers and presentation polish. The right panel covers much of the waterfall; composition and presentation still need owner art review. The follow-up camera/headwear pass gives the crown more room. These observations remain visible for art review.
- Optional Dino, meaningful rune-language integration, animated atmosphere and cosmetic plant hotspots.
- Production touch/gamepad UX, small portrait layouts, native Windows/Godot 4.7 and physical-device acceptance. The tested compact landscape layout is not blanket mobile certification.

## Other existing work — inspect before rebuilding

The live PRs remain the source of truth. #80 contains the water/soil foundation; #83 contains visible rain/wind and approximate weather work; #84 contains the tested seed → growth/harvest → sale for Runes → buy/plant loop; #85 contains the visual inventory/workflow. They are separate unmerged work, not missing implementations to rebuild. The owner's current weather instruction accepts past-trend approximation around Conover rather than exact live weather. #87 already contains draft GardenScript work. #88's living opening menu/first-run Louise flow, and the newer approved seed-market/plant-care concepts on main, remain separately tracked work. This avatar PR retains those design documents without claiming their screens are implemented.

A final keyboard check reproduced a Tab focus trap in the preview. The input handler now consumes its assigned preview commands and leaves Tab/default GUI navigation to Godot. A native regression confirms focus leaves the portrait; the complete acceptance suite passed again. This keyboard-only correction retains the existing screenshot source/date metadata.


## Owner-requested soft appearance and fit follow-up

The owner requested better lighting, a slightly more distant camera and corrected accessories/details, clarifying: **soft and put together**. The room now uses a neutral ambient fill, a gentle warm key, a cooler fill reaching beneath the brim and a restrained rim. The reset distance changes from 3.5 to 3.95 m (about 13% farther); closest zoom changes from 1.65 to 1.95 m. These are camera changes; saved body dimensions and appearance are retained.

The existing rig receives cached fitted geometry in `assets/characters/gardener/fitted_details.gd`: a continuous neck/head join, a hair-parting underlay, hat/flower placement lowered together by 2.5 cm, outward-facing flower detail, a closer pendant, subtle cloth collar scallops, thinner rounded wrist wraps, a full curved shoulder/back strap, a stitched fabric apron/pocket fitted separately to skirt and trousers, and continuous tapered trouser legs with thigh/shin blending. The existing 44 mesh parts, named material roles, skin binds, face/headwear morphs, animations and independent dyes remain shared with the garden. Imported glTF/buffers remain untouched. New generated correctives pass the existing mesh-health validator before caching; failures report diagnostics and retain the source part.

The supplied Lavender and Woodland presets now include coordinated lip colors. Existing saved/custom colors are not automatically changed. No new garment collection, catalog/purchase system, save schema or item-authoring restriction was added. The developer Item Creator continues to write the official version-controlled catalog with unrestricted development access.

Native geometry/rig tests and the existing avatar/profile/title/layout/HUD regressions verify actual surfaces, bone-weight normalization with GPU quantization tolerance, outward winding, retained morphs/dyes, separate apron drapes and existing motion/options. The complete isolated native room suite still verifies profile and garden/vault round trips. Actual refreshed screenshots use the existing workflow and preserve older images in dated archives. AL-01-068–071 add bare-head, profile, rear-strap and walking inspection views alongside the refreshed AL-01-054–067.

The available source asset in this checkout is glTF with two buffers; historical Blender/texture-authoring sources described by older README text are missing here. The asset README now states that accurately. Fitted corrections are explicit Godot source, ready for owner visual review; production sculpt/topology/cloth physics/LOD and broader cultural clothing remain separate. When replacing the imported base, recalibrate or bake/remove its correctives rather than applying them twice.

Final contact review fits the upper strap to actual corrected bodice/blouse triangles. Below the tapered torso, a smooth free span connects each fitted endpoint to the bag; projecting that span across the side silhouette caused a visible kink and was rejected during the side-view audit. A continuity regression now covers that transition as well as front/back garment contact. The hair underlay explicitly supplies render indices when appended to an indexed imported surface; retained morph arrays remain compatible. Screenshot provenance identifies the final corrected source rather than relabelling earlier diagnostic images.

## Face and body follow-up: reduce the blocky/plastic appearance

The owner asked for smoother face/body forms after the first lighting/accessory pass. `soft_forms.gd` now applies cached correctives to the same imported rig: rounder jaw/chin and cheek transitions, softened lip relief and shared normal treatment across the skin/lip boundary. The front neck fit stops at the actual neck join rather than pulling the chin toward a cylinder; back/side fitting still closes the original open boundary. All five existing face morphs retain their original deltas and names.

The skin shader blends a feathered, UV-stable lip tint across both imported surfaces rather than exposing a jagged colored triangle border. Player skin and lip colors remain independently editable and saved as before. Higher matte roughness, lower specular intensity, restrained complexion variation and warm off-white eyes reduce the plastic finish. There is no new baked face identity or save schema.

Separate oval arm sections are replaced with continuous tapered contours and identical normal/bone-weight rings at the elbow. Gathered cloth sleeves replace the oval sleeve/bead forms, cuffs fit the narrower wrists, and relaxed palms/fingers replace oval hands. The existing skeleton has forearm binds but no finger joints: hands follow the forearm; new finger animation is not claimed. Existing outfits, skin colors, body scale and Idle/Walk remain shared by the room and garden.

`verify_avatar_fit.gd` covers actual arm seam positions/normals/weights, sleeve clearance, surface health, lip/skin recoloring isolation and retained morph arrays. Native room/profile/garden/vault and existing avatar movement/entrance tests remain acceptance gates. Full HD AL-01-072 adds an explicitly labelled torso/hand camera fixture; affected AL-01-054–071 are refreshed and older archives retained in #85. This is a further visual prototype for owner review; production sculpt/expressions/topology/LOD/cloth and physical-device approval remain separate.
