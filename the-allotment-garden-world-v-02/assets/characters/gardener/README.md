# Original storybook gardener

Modular Blender character for The Allotment. Its continuous head/neck anatomy is adapted from the CC0 MakeHuman hm08 mesh; clothing, hair, hat and garden accessories are authored for the game. See the root CREDITS.md. Layered sage garden dress over an ivory underskirt, lace-edged puff sleeves, corset lacing, floral straw hat, leather satchel, wrist cuffs and garden belt/pouch, pendant, embroidered hem, tall laced boots, four hair variants, alternate trousers and apron. Softly stylized proportions; artwork pending owner review.

- `gardener.gltf` plus its two `.bin` buffers: the current engine-ready rig, modular meshes, face morphs and Idle/Walk clips.
- `gardener_visual.tscn` / `.gd`: Godot appearance/animation wrapper.
- `fabric.gdshader`: recolorable linen dye variation, raised botanical embroidery and two-sided cloth.
- `hair.gdshader`: filtered painted strand and normal maps on UV-mapped waves.
- `leather.gdshader` / `straw.gdshader`: worn grain and woven straw maps, including a solid two-sided brim.
- `skin.gdshader` / `iris.gdshader`: soft complexion masks, painterly skin variation and iris fibres.
- `textures/`: shared original PNG detail, normal, roughness and embroidery maps.
- `fitted_details.gd`: reproducible runtime mesh corrections, cached once over the existing imported rig. It retains named material roles, UVs, skin binds, morphs and per-character recoloring.
- Historical Blender/texture-authoring sources mentioned in earlier documentation are **not present in this checkout**. This pass preserves the available glTF/buffers and applies explicit Godot correctives; it does not claim to have recovered or regenerated those missing sources.

The current asset has 44 modular mesh parts and approximately 124,000 polygons, including hidden options. Only selected variants are shown at runtime. One skeleton and reusable material/shader roles support expansion; production topology, LOD, more varied hair/body/wardrobe and animation refinements remain future work. No disconnected static preview substitutes are used for gameplay.

The supplied romantic gardener sheet guides the latest refinement: softer almond eyes, shaped jaw/continuous nose, layered clothing, fitted corset, wavy hair and practical leather details. This is an original editable prototype, not an exact reconstruction of the reference. The first texture polish pass is now integrated in Godot: dyed linen, botanical thread relief, hair strands, matte worn leather, straw weave, soft complexion and iris detail. Upper arms and gathered sleeves are slimmer; fuller cheeks, a shorter chin and a gentle closed smile provide a softer storybook face. Final sculpt refinements, facial expression blend shapes, production LOD and the full outfit variants remain future work. Tall boots retain calf/foot weights when modular meshes are joined.

The available glTF retains the rig, UVs, mesh parts and named material roles; the historical Blender authoring file is absent from this checkout. The Godot wrapper supplies the runtime texture maps/shaders so all player colors remain independent. Portrait UVs explicitly account for Blender-to-glTF V flipping. Small facial parts use normal shading without separate cast shadows, avoiding harsh marks on the face while the main character still casts a world shadow.

The revised sunhat has an oval, solid thin brim with a rolled edge, a rounded crown with a fitted lower wall, a narrow ribbon and varied flowers attached at the band. A small unified tilt moves brim, crown, ribbon and flowers together. Straw texture contrast is restrained, and redundant raised concentric rings were removed.

The latest reference pass uses a continuous anatomical head with fitted socket eyes, sculpted lips/nose/ears and corrective face/eye morphs. Hair now has a fitted scalp, asymmetrical flattened waves, tapered ends and corrected wrap UVs. CC0 Microsoft woven normal/ORM detail supplements the original linen/embroidery. The Poly Haven sunrise HDRI supplies portrait and neighborhood ambient/reflection lighting. Primary licenses and exact original-file hashes are in CREDITS.md and assets/third_party/manifest.json.


## Soft appearance and accessory-fit pass

The shared runtime wrapper now fits the open lower-head boundary into a continuous weighted neck, adds an underlay beneath the hair parting, lowers hat/flowers together by 2.5 cm, turns the flower cluster outward, seats the pendant closer to the blouse, flattens bulky collar beads into subtle cloth scallops, and uses thin rounded wrist wraps. The bag retains its existing body/buckle with a continuous curved shoulder/back strap. A stitched fabric apron with a pocket has separate skirt/trouser drapes. Continuous tapered trouser legs replace the old ellipsoid segments and blend across thigh/shin joints.

These correctives operate in the original metre-scale bind space and are shared by the room and garden. Existing saved colors, options, identity and animation clips are unchanged. The imported base still has 44 mesh parts; cached detail geometry is added within them. Production sculpt/topology/LOD and additional wardrobe assets remain separate. Recalibrate or bake/remove the corresponding correctives when replacing the imported base; do not apply them twice to an already corrected export.

`tests/verify_avatar_fit.gd` checks actual finite/outward surfaces, quantization-aware normalized bone weights, retained morph surfaces, shared immutable geometry with independent appearances, apron refitting and the animation/options contract. See the avatar testing guide for the isolated native suite.

## Softer face and body forms

`soft_forms.gd` adds a rounded jaw/chin and softer lip relief, shared face normals, continuous tapered arms, gathered sleeves and relaxed palms/fingers. It retains original morph deltas, material roles, UVs, skin binds and shared immutable caching. Skin/lip surfaces share a matte complexion shader with an antialiased analytic lip boundary in the existing portrait UVs; saved skin/lip dyes remain independent. Eye whites use a restrained warm off-white. The front neck fit no longer narrows the chin; back/side boundaries still fit the neck. Cuffs fit the revised wrist contour.

This is explicit Godot source over the existing glTF, not a second exported character. No finger-joint rig or new expression animation is claimed. Production retopology/LOD/performance and owner art approval remain open. If replacement art changes facial UVs, topology or proportions, recalibrate or remove the matching corrective/lip-mask assumptions.
