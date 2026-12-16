# Visual audit — 2026-12-16

[Permanent-ID inventory](latest/VISUAL_REVIEW_INDEX.md) · [Workflow](README.md)

This audit records **247 actual Full HD screenshots** in seven numbered categories, plus **22 explicit gap/limitation rows**. It records existing game behavior. No gameplay scene, catalog, art, growth rule, price or normal save was changed. The approved Victorian opening-screen concept newly added to main is design material, not a newly implemented game screen.

The primary source is `feat/seed-harvest-rune-loop` at `305b0c12b6a89e32acd00cb4bc8cdd0f4d597ff5`. Estate/land and purchasable atrium screens come separately from `dev/tonight-unified-2026-12-12` at `d82ccbbd03ddbfca1f6222f02968597848089bb8`. The standalone distribution launcher is captured separately from the primary checkout. Read each image's exact commit/date; these development features are not all merged into main.

## Observed rendering and interface findings

| Screenshot IDs | Finding | Scope |
| --- | --- | --- |
| AL-01-019, AL-01-031, AL-01-032 | Some checked/focused checkbox captions have very low contrast on the light panel. The welcome terms caption becomes difficult to read. | Existing title/onboarding styling; not repaired during audit. |
| AL-01-040–AL-01-053 | Appearance workshop works as a standalone scene and saves the fictional appearance, but has no title/HUD entry. | Access limitation; F6 `features/avatar/screen.tscn`. |
| AL-02-007, AL-02-016 | Night scenery is very dark. A lantern provides local illumination, but most distant geometry remains difficult to distinguish. | Actual manual night preview; no exposure adjustment to PNGs. |
| AL-02-008, AL-02-009 | Sunrise and sunset use the same existing day/night blend in this audit. | No distinct authored sunrise/sunset sky is claimed. |
| AL-02-011, AL-02-039–AL-02-042 | Greenhouse framing and shadows can obstruct views. The tested atrium site has scenery intersecting the structure and grass/floor striping consistent with overlapping surfaces. | Existing placement/rendering result at the fixture site; stairs/mezzanine traversal passed separately. |
| AL-03-008–AL-03-012 | A mature plant grown from a seed packet still retains the “Seed” suffix in its care label. | Mesh maturity and harvest readiness are actual; naming is confusing. |
| AL-03-040–AL-03-047 | Ground-editor tool buttons change, but the bottom hint can retain the previous tool's instruction until another operation updates status. | Existing status-refresh behavior; all eight tool-selection states captured. |
| AL-03-040–AL-03-057 | Weather text can remain visible behind/alongside the editor UI. | Existing overlay layering. |
| AL-04-006 | Watering-can merchandise description says watering is not connected, although plant-care watering exists. | Stale item description, not absence of watering. |
| AL-04-025–AL-04-028 | Some supply illustrations are generic/reused item art. | Art review remains open. |
| AL-04-018, AL-04-034, AL-04-035 | Produce sale and workshop controls extend below the first details-pane view. | Additional lower-pane captures document them; scroll is necessary in normal use. |
| AL-05-010–AL-05-025 | Runtime botanical catalog has 16 plant profiles. | Research intake entries are not additional playable record pages/models. |
| AL-06-059, AL-06-060 | Non-emissive props are almost invisible in their night preview. | Existing staging lighting; original PNG exposure preserved. |
| AL-07-009, AL-07-095 | Empty/short city searches are silently ignored; live result/forecast views were not exercised against the service. | No live response is fabricated; offline weather remains usable. |
| AL-07-010–AL-07-014 | World Map, Friends, Messages, Events and Challenges display placeholder content. | Accessible panels, incomplete services. |

## Explicit missing or separate features

Reserved index rows identify the absent dedicated loading screen, online authentication, connected tutorial progression, in-world Dino, general wildlife records, dedicated pet/clothing storefronts, calendar planner, soil-mixture selection, height sculpting, full scientific plant-profile editor, role-administration panel, pause menu, save-slot/load-game menu and notifications center. Partial alternatives are linked: local profiles, Louise/help, forecast, Avatar merchandise, actual plant care, local-vault save, editor save/load and workshop achievement badges. No missing screen is illustrated with a mockup.

The estate build deliberately defaults to `development/test_prices=true`: its atrium UI displays **450 Runes · TEST PRICES**, while the canonical catalog field is **40,000 Runes**. The screenshots preserve that build setting. Land acquisition uses a separate explicitly local test balance. Neither is presented as production pricing or verified global ownership.

## Capture and review limits

Godot 4.6.3 rendered native 1920×1080 viewports through private X11/OpenGL Compatibility and Mesa llvmpipe. The driver orchestrates existing UI signals, scene mounts and gameplay methods. Shared-desktop mouse/keyboard control was unavailable; no manual end-to-end control or native Windows acceptance is claimed. The unsupported V-Sync warning is recorded. Original PNGs are neither upscaled nor retouched.

The review uses source/access inspection, automated resolution/hash/state assertions, contact sheets and selected Full HD images. It is not an exhaustive manual interaction/performance test or final owner art approval. Isolated synthetic funds, plant age/readiness, weather and camera/lighting states are labelled. Live weather was not fetched.

The initial expanded Creator fixture lacked the `.git` development-checkout guard and did not save successfully; that set is excluded from publication. The corrected fixture initializes a separate temporary Git repository and tracks its own catalog copy. Actual create/edit/duplicate/save assertions verify IDs, persisted recipe data, status text and a tracked-file diff. Outside-checkout and stale-edit errors are captured separately. A first estate stair fixture had walking disabled by its inspection camera; it was corrected and the final traversal passed. These are audit-driver corrections, not gameplay fixes.


## Soft avatar follow-up — AL-01-054–071

The owner subsequently authorized actual avatar lighting/framing/fit improvements in separate PR #90. The targeted 18-state refresh is evidence of those changes, rather than a gameplay redesign in this screenshot branch. The exact final source revision is recorded per PNG. It retains the original shared rig and save/profile routes.

The first soft-avatar capture is preserved in `archive/2026-12-16/171519-inventory/` with its actual pending/selected-review metadata. It still shows the hair-parting opening and excess strap clearance discovered during review. A later diagnostic exposed a kink where projection began hitting the tapered waist; the source now uses a smooth free span from the bag to the fitted torso, covered by a continuity regression. Rejected intermediate diagnostics are not substituted for final corrected evidence.

Remaining visual limitations: the base face/mouth, hair and puffed-sleeve forms remain the existing procedural prototype, and the room artwork is more detailed than the character. These captures do not establish production sculpt/topology/cloth physics/LOD or owner art approval. The right panel still covers much of the waterfall. The walking view freezes an existing animation frame; it is not cloth simulation or physical-device acceptance. Native software-renderer timings are observations, not hardware performance targets.


## Face/body form follow-up — AL-01-054–072

After reviewing the previous pass, the owner requested less blocky, less plastic face/body forms. Separate PR #90 now corrects the neck fit pulling into the chin, rounds jaw/cheek/lip relief, feathers the colored lip boundary and reduces skin/eye contrast. Joined arm contours, gathered sleeves, fitted cuffs and relaxed palms/fingers replace the previous oval forms. Existing skin/lip colors, morphs, rig/animations and saved identity are retained.

AL-01-072 adds an actual closer torso/hand camera fixture; the screen/index labels that explicitly. The hands follow the forearm because the existing skeleton has no individual finger joints. It is not a new finger animation, cloth simulation or gameplay camera mode. Production expressions, detailed hair, full production anatomy/topology/LOD and owner art approval remain separate. Earlier images retain their original date, source and observed lip/sleeve issues; they are historical comparison evidence, not descriptions of the new source.


The face/body publication exhausted temporary cloud storage while copying the new latest gallery. Its rollback preserved the previous latest; the complete new archive validated before recovery. Identical archived PNGs were consolidated locally by content hash without changing bytes or deleting captures, freeing space. The gallery was restored from the validated archive, then AL-01-072 was regenerated with the satchel off to expose both hands. Existing immutable archives and their Git blob contents remain unchanged.
