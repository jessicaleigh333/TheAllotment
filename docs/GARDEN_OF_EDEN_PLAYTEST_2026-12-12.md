# The Allotment — Garden of Eden playtest master assignment

December 11–12, 2026 | Garden World v0.2 | Godot 4.7.2 | tested branch main | profile Garden of Eden

## 1. Codex instructions
Review current repository, open PRs, backlog, botanical database and procedural plant engine. Implement, not merely plan. Preserve working systems and saves, coordinate with ongoing botanical and procedural plant contributions, commit small tested batches, maintain persistent checklist and distinguish automated validation from actual Godot gameplay. Do not claim unverified work complete. Priorities below are proposed sequencing, not a reason to defer all implementation.

# Phase 1 — Immediate gameplay
## 2. Avatar lateral movement
- [ ] Reproduce static-like flickering/jitter on A/D and diagonal movement; W/S smooth, scenery smooth. Inspect overlapping meshes/clothing, z-fighting, rotation, animation blending/timing, interpolation, camera synchronization, anti-aliasing. Cause unconfirmed. Fix and verify smooth walk/run/turn/stop.
## 3. Placement
- [ ] Sunflowers cannot be placed close enough; reduce collision footprint to stem/base where appropriate, allow overlapping foliage, free placement with optional snapping, fine rotation, move existing objects, undo/redo. Keep solid structure and route protections. Botanical spacing informs health rather than blocking planting. Support dense cottage gardens.
## 4. Mouse-only gameplay
- [ ] Retain keyboard; provide click-to-walk with pathfinding, mouse running, camera rotation/zoom, placement/rotation/movement, water/harvest/prune, maps, menus, wildlife and Dino interaction. No mandatory keyboard shortcuts.
## 5. Direct interaction
- [ ] Seed planted but watering not discoverable. Click plant/seed spot for contextual Water, Inspect, Information, Prune, Harvest, Transplant, History, Remove. Show stage, planting date, soil moisture, needs, health and readiness. Stage-appropriate actions; visible seed spot; water animation/droplets/audio; confirmation before removal. Reusable framework for lights, water features, furniture, wildlife habitats and Dino. Inspect enables close zoom.

# Phase 2 — UI
## 6. Shared visual theme
- [ ] Replace generic gray bars/popups with reusable Godot theme/components: forest green, antique gold, parchment, botanical decoration, legible serif fonts, carved wood/brass, Victorian/cottage garden style, subtle animation, strong contrast. Match ornate winter title screen.
## 7. Login/profile
- [ ] Restyle, consider Create Garden Profile label; verify saved profile appears after restart, multiple profiles independent and original gardens reopen.
## 8. In-game toolbars
- [ ] Compact ornate controls, illustrated icons, hover states, close buttons, collapsible controls, mouse alternatives, minimal world obstruction; restyle decorating and save controls.
## 9. Louise and Growing Guide
- [ ] Antique two-page book like Botanical Guide: parchment, bindings, tabs, bookmarks, illustrations, portrait, optional page turns. Separate Ask Louise, How to Play, Growing Guide, advice. Connect to botanical/wildlife data; preserve sources, distinguish science, folklore and game rules. Refer to selected garden rather than hardcoded Garden 01.
## 10. Garden Diary
- [ ] Leather-bound journal with calendar, editable personal entries, automatic planting/watering/harvest/purchases/activity, weather, wildlife, financial ledger, photographs, milestones, search, prior months/years, bookmarks and persistence.
## 11. Settings
- [ ] Restyle and retain local vault; graphics/resolution/fullscreen/shadows/performance, audio, controls, camera sensitivity, accessibility/text size/reduced motion, backups/save management, garden and lighting preferences. Keep future USB key separate until tested.
## 12. Weather
- [ ] Existing layout acceptable; preserve current conditions, five-day forecast, temperature toggle and simulation. Add subtle animated drifting clouds, rain droplets, sunshine, snow, windblown leaves, seasonal decoration, forecast illustrations and readable type. No rebuild needed.
## 13. Garden Whispers
- [ ] Bottom-left semi-transparent ornate chat-like event feed. Actual wildlife sounds/sightings, water levels, soil moisture, germination, blooms, harvest, weather/frost, migration, Louise, Dino, transactions, future social messages; occasional sourced botanical facts. Resize/minimize/hide/scroll/filter, clickable details, fade, avoid spam or spoiling hidden discoveries. Example: A barred owl is calling from the woodland; your rain barrel is running low.

# Phase 3 — Market
## 14. Catalog audit
- [ ] Audit every listing including trees with inadequate thumbnails. Accurate names, descriptions, categories, dimensions, thumbnails, functional 3D assets, previews, prices when economy enabled, correct use/placement. Keep unfinished placeholders in development catalog only. Category filtering appeared to work; not a confirmed bug.
## 15. Thumbnail generator
- [ ] Automatically render actual models with consistent framing, lighting, backgrounds and life stages; rotatable 3D previews where practical. Integrate procedural plants.
## 16. Departments
- [ ] Nursery, seeds/bulbs, flowers, trees/shrubs, tools, structures, furniture, wildlife habitats, water, lighting, clothing, books, Dino's Corner. Preserve floral market backdrop; improve cards and visual consistency.

# Phase 4 — Avatar and Dino
## 17. Avatar quality
- [ ] Refine face/eyes/expression, hair, hands/proportions, hat fit, rectangular shoe soles, bead-like arm/cuff details, jagged trim, clothing geometry and motion artifacts. Maintain storybook cottage style.
## 18. Close-up dress
- [ ] Linen/cotton textures, embroidery, botanical patterns, lace, seams/stitches/buttons, folds, subtle cloth movement, detailed leather belts/satchels, woven straw hat. LOD for performance.
## 19. Customization
- [ ] Complete existing framework: skin tones, face shapes/features, eyes, hair styles/colors, body options, clothes, hats, shoes, accessories, fabric colors/patterns/embroidery. Persist per profile; avoid clipping.
## 20. Dino
- [ ] Persistent real pet companion waiting for player: run to greet, wag tail, follow, explore/sniff, rest/sleep, fetch, pet, sit/stay/come, natural sounds, shelter with weather. Favorite spots and belongings, lie near player reading or sitting. No starvation/death or stress due to absence.
## 21. Dino's Corner
- [ ] Actual 3D doghouses, beds/baskets, food/water bowls, balls, frisbees, rope/chew toys, collars, bandanas, tags, treat jars, agility gear, paw decorations. Dino actually uses objects; basic necessities free, persistent ownership/placement.

# Phase 5 — Environmental lighting
## 22. Real-time cycle
- [ ] Default continuous dawn/morning/midday/afternoon/sunset/twilight/night based on garden location, season and local time. Preserve existing manual day/night previews and return to real-time. Overrides only visual, never advance plant growth/calendar.
## 23. Genuine darkness
- [ ] Near pitch-black moonless nights; full moon gives faint light; clouds and canopy affect visibility; stars, brief lightning, large artistically exaggerated moon with actual Earth lunar phases. Players need lights to see at night. Only 3D world darkens; UI/keys/books/text/icons remain normal and readable. Free basic handheld light; accessibility brightness option.
## 24. Night atmosphere
- [ ] Fireflies, crickets, frogs, owls, moths, night blooms, nocturnal pollinators, wind, seasonal/habitat-dependent behavior.
## 25. Lighting collection
- [ ] Functional 3D festoon/Edison/fairy lights, lanterns, lampposts, solar path lights, candles, torches, spotlights, uplights, seasonal lights, illuminated arches, handheld lanterns, flashlights/headlamps. Attach strings between trees/posts/structures; adjust height/length/sag; tree wraps; color/brightness/grouping and dusk-to-dawn controls. Illuminate surrounding world.
## 26. Neon/glow
- [ ] Glowing gravel, cobblestones, stepping stones, edging, mushrooms, crystals, statues, orbs, signs, arches, fences, color-changing strips, luminous lilies, underwater lights/fountains. Steady/pulse/twinkle/transitions, optional daylight recharge for phosphorescent materials. Distinguish emissive vs actual lighting; optimize large installations.

# Phase 6 — Water
## 27. Water collection
- [ ] Finished 3D fountains, birdbaths, koi/wildlife ponds, streams, waterfalls, bridges, rain barrels/wells, container ponds, bog gardens, natural swimming ponds and aquatic planters. Flow, reflections, ripples, spatial audio, aquatic plants/wildlife, rain collection/irrigation where appropriate.
## 28. Custom construction
- [ ] Draw ponds/streams, adjust size/depth, connect features, waterfalls, rocks/edging, aquatic vegetation, underwater lighting. Start with functional placeable assets.

# Phase 7 — Botanical detail and terrain
## 29. Plant detail
- [ ] Species-specific leaf veins, textures, variation, shapes/angles, stems, flowers, bark, blemishes/insect damage, dew and wind. Coordinate botanical/procedural plant work; close-up LOD.
## 30. Super zoom
- [ ] Smooth cursor-centered zoom from whole property to walking, close-up and extreme macro. No magnifier or purchase required. Reveal location-specific hidden creatures/detail only at appropriate zoom: snail at hosta base in soil, aphids, resting bees, eggs, seedlings, fungi, webs, worms, beetles. Persistent habitat-appropriate discoveries, not rerolled with zoom. Click for education. No compulsory glowing markers.
## 31. Living grass
- [ ] Replace flat green carpet with blades, varied height/color/density, wind, dew, bending near avatar/Dino, seasonal dormancy, seed heads, wildflowers and ground cover. Real elapsed/offline growth. Mowers, scythes, shears, edging, grass/meadow seed and clippings for compost/mulch. Efficient close/distant rendering.
## 32. Ecological succession
- [ ] Unmanaged suitable ground grows from grass through meadow, shrubs/brambles, young trees, woodland/forest. Climate, soil, seed dispersal and conditions matter. Continued reproduction, death, decomposition, regeneration; not every biome becomes forest.
## 33. Locked wedges
- [ ] Preserve circular nine-wedge layout; all locked/available land evolves from world creation even offline. No resetting upon unlock; inherit vegetation/habitat. Cut trees/shrubs, preserve woodland, create paths/reserves, timber, axes/saws/brush cutters. Lightweight simulation. No arbitrary inactivity punishment or uncontrolled damage to built structures.

# Phase 8 — Wildlife
## 34. Wildlife engine
- [ ] Reusable behavior engine and database: regionally appropriate songbirds, crows, hawks, owls, migratory birds, rabbits, squirrels, chipmunks, moles, deer, foxes, snakes, lizards, frogs/toads, turtles, fish, butterflies, bees, moths, dragonflies, fireflies, snails/slugs, spiders, beetles, worms and more. Fly, forage, rest, hunt, reproduce, migrate, hide, nest, explore independently. Detailed nearby individuals, distant population simulation.
## 35. Habitat-driven abundance
- [ ] Water, food, native plant diversity, nesting/shelter, soil, vegetation, connectivity, lighting, season, disturbance, predator/prey determine wildlife. Ponds attract frogs/dragonflies; flowers pollinators; berry shrubs birds; mature trees nesters; fallen logs decomposers; tall grass insects/small mammals. Gradual colonization, no universal biodiversity score.
## 36. Historical abundance
- [ ] Creator priority: portray extraordinary historical abundance by default; exact numerical reconstruction not required, communicate scale. Vast bird flocks darkening sky, crowded roosts, thousands of butterflies/pollinators/fireflies, rich amphibians/fish and sounds. Consider historically present extinct species. Historical inspiration: USGS North American Bird Phenology Program, Audubon, Alexander Wilson, Mark Catesby, historical population studies. Distinguish observations/estimates/artistic simulation. GPU instancing, procedural flocking, silhouettes and layered audio rather than individual simulation for millions.
## 37. Migration/birdwatching
- [ ] Real seasonal migration windows, huge flyovers, species flight/calls/nesting, identification, life lists, observation hides/benches/towers, migration calendar and rare visitors. Investigate BirdCast, Movebank, eBird; actual migration activity or individual tracks where licensed/permitted. Clearly distinguish observed versus simulated events, protect sensitive locations, cache and work offline. Birdwatching alone should be a valid way to play.
## 38. Sound discoveries
- [ ] Detect identifiable calls from simulated creatures; optional Garden Whispers message e.g. barred owl calling. Search by sound, no mandatory arrows. Approaching may scare owl to another tree or keep it flying nearby, not simply despawn. Click for educational entry.
## 39. Familiar wildlife
- [ ] Secret Garden robin inspiration: persistent individuals, recognition/familiarity/trust, recurring visits, distinctive markings, favorite places, temperament, territories, nesting history, optional names. Wild birds may follow gardener but remain independent, migrate and reproduce. No mandatory feeding. Dino is pet; wildlife are neighbors.
## 40. Wildlife Diary
- [ ] Illustrated antique guide with common/scientific names, ID, habitat, diet, behavior, season, migration, reproduction, ecological role, historical abundance, sources, personal discoveries and observation history.

# Phase 9 — Sound
## 41. Environmental audio
- [ ] Core system, not afterthought. Layered spatial sound: species-specific birds, frogs, crickets/cicadas, bees, owls, wind, leaves, rain on various surfaces, thunder, flowing water, waterfalls, animal/Dino sounds, footsteps on different materials, tools. Properly licensed/original audio; no obvious repetitive loops, gradual day/night transitions, separate music/wildlife/weather/water/effects controls, music off option.
## 42. Habitat-dependent chorus
- [ ] Sound intensity reflects habitat and population. Small new pond few frogs; healthy wetland during breeding conditions intensely loud layered mating calls, species-specific timing, rainfall, temperature, depth/quality, tadpoles and adults. Spatial falloff; multiple ponds distinct; efficient layered representation and adjustable volume. Hear ecological success without looking.

# Phase 10 — Rapid demo
## 43. Safe rapid preview workflow
- [ ] Stable main and experimental playable preview, automated validation, update manifest/version history, safe update detection, rollback, save compatibility. Reloadable botanical/wildlife data, Market, themes, placement/lighting/procedural parameters where feasible. Distinguish live reload from restart; do not overwrite running files or Garden of Eden saves. Investigate broken prior ZIP updater. Document shortest reliable way for creator to play latest tested changes; feedback-to-demo workflow should minimize friction, not promise instant complex features.

# Implementation sequence
First playable batch: avatar lateral flicker; close placement; direct watering/plant interactions; shared theme and toolbar; actual night darkness with readable UI; initial mouse navigation; representative missing thumbnails; save verification.
Second batch: avatar appearance, super zoom, nearby grass/foliage, Garden Whispers, Dino greeting, initial lighting/water collections, Louise/diary book UI.
Parallel longer-term systems: procedural plants and botanical completion, wildlife database/engine, succession, habitat populations, historical abundance/migration, spatial sound, water construction, Market assets, customization, rapid updates.
For every batch report commit/PR, files changed, tests actually run, known limitations, and exact steps for creator to play. Maintain checklist; avoid duplicate work with existing branches.

# Playtest evidence
Observed: startup, winter title, login/profile creation and entry, avatar rendering, W/S smooth, Help/Growing Guide/Settings/Market/Diary/weather open, category filtering appears functional, placement works within restrictions, lighting preview controls exist, save timestamp displayed.
Confirmed user observations: lateral/diagonal avatar static-like flicker with smooth scenery; placement too restrictive; watering hard to discover; UI style mismatch; inadequate tree/other thumbnails; avatar hat/shoes/arm details/face/dress need refinement; flat grass and foliage; night insufficiently dark.
Not verified: restart save persistence, planting-to-harvest cycle, watering, full wildlife/customization/offline ecology, all Market interactions. No claim of implementation or completion based on this document.

# Design principles
A living garden and sanctuary, botanical reference, wildlife observation and ecological simulation. World independent of player; real elapsed growth; habitats attract abundant wildlife; close inspection reveals more; actual dark nights; sound communicates abundance. Players may garden, design, observe or simply exist. No mandatory dailies or inactivity punishment. Preserve title-screen charm. Begin delivering tested playable changes, not another planning-only report.
