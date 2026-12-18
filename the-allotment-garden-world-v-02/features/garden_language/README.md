# GardenScript — Grove language, edition 0.2

Original fictional vocabulary and a botanical writing system for The Allotment (issue #86). This first edition is a deliberately small controlled language, not a general-purpose natural-language translator or an AI gameplay connection.

## Try it
In the Godot editor open `features/garden_language/translator.tscn` and press F6. It can translate English words to GardenScript, GardenScript back to English, and numeric rune codes back to English. It draws original leaf-script glyphs from five binary positions on a stem, avoiding external font dependencies. The 105-entry vocabulary covers garden objects, weather, actions, greetings and expressions. For example, “hello friend. our garden is beautiful!” becomes “vela mirel. ivarem sylva essa belora!” The original working vocabulary is provisional. No external script/font/audio assets were imported.

This edition uses word order matching English, lowercases text, preserves spaces and basic punctuation, and rejects unknown words rather than pretending to understand arbitrary English. Numeric codes 01–26 map to a–z, 00 to space, 27–31 to . , ! ? '. The visual runes encode the invented words, not the English original. Glyphs are deterministic; the code text can be copied, typed back and translated. Newline/tab are normalized to spaces when encoded. Visual handwriting recognition is not included.

## Integration and safety
Translation is offline, read-only, does not execute actions, does not access saves, and performs no networking. A future player-facing inscription system could expose the glyph renderer for signs, garden diaries or discovered artifacts, with a translator accessible in the Field Guide. The symbolic writing is for immersion, not encryption. Future AI commands must use a separate validated typed protocol and the same permissions as human players; never execute translated free text. Keep this scene standalone until reviewed. No modification to main scene, title, save, or market.

## Verification
From project root:
```sh
godot --headless --path . -s features/garden_language/verify_language.gd
godot --headless --path . -s features/garden_language/verify_translator.gd
```
The previous 0.1 edition passed in a disposable minimal project using these exact files with Godot 4.7.2 stable: all 72 vocabulary mappings, unique translations, every individual rune code including punctuation, phrase roundtrip, malformed/unknown/oversize input, actual scene translation in all three modes and stale-output clearing. Headless scene startup also passed. No full game checkout or graphical display was available in this session, so only the isolated scene is tested; native Windows, actual in-game integration, rendering review and AI interaction remain future work.

## Edition 0.2: botanical research
Owner approved the original ten research words plus a small supporting vocabulary (33 new entries, 105 total). Existing translations and leaf codes stay identical. The default demonstration is:

> nature is complex. many causes are possible. we observe, learn and share evidence. we welcome correction.

GardenScript: `natur essa intrava. multa causan essan potera. ivae liven, discela en miren evida. ivae aveli emenda.`

Each new entry uses the same reversible script. The vocabulary is fictional, not evidence itself. Distinguish simulation observations from external academic evidence, retain uncertainty and competing causes, welcome corrections. Free text still cannot execute any actions. This is a concise motto, not a full legal/scientific disclaimer. The full English disclaimer can remain visible alongside any short inscription.

![Research inscription — programmatically rendered preview, not a gameplay screenshot](research-inscription.png)

Edition 0.2 verified in a disposable Godot 4.8 project on 2026-12-16: vocabulary/roundtrip/invalid input and actual translator scene tests both PASS. Full game integration and native GUI review remain pending.

## Refined leaf-script artwork (0.2)
Owner requested that every stem, leaf attachment/location, numeric code and vocabulary mapping remain intact while giving the leaf marks curved organic silhouettes and delicately engraved veins. `rune_canvas.gd` now draws a mirrored four-segment Bézier outline, curved midrib and two tiny veins for every active leaf bit. Existing inscriptions decode identically. The earlier research preview depicts the original style. The new comparison is a magnified programmatic preview using the revised geometry, not a native GUI screenshot.

![Original and refined leaf glyphs](leaf-script-refinement.png)

Godot 4.8 isolated vocabulary and translator scene tests PASS; translator verification additionally checks mirrored geometry, exact attachment/tip coordinates and leaf boundary. Native in-game visual review remains pending.
