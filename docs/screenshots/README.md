# Actual game screenshots and visual playtesting

[Latest published gallery](latest/README.md) · [Full gallery](latest/GALLERY.md) · [Metadata](latest/manifest.json) · [Dated archive](archive/README.md)

These are actual Godot viewport exports, not illustrations, mockups or generated game art. Default capture resolution is **1920×1080**, without upscaling or retouching. Date, game label/version, full game commit, game branch, capture-tool commit, renderer, resolution, file hashes, fixture state and review findings accompany each set. The project currently has a v0.2 application-name label rather than a formal release-version field; Godot's runtime version is recorded separately.

The initial gallery deliberately captures the newest tested **development build**, `feat/seed-harvest-rune-loop` at `305b0c1`, including weather PR #83 and seed-loop PR #84. It is not labelled as merged main. The capture tooling lives on an independent main-based branch. Automatic post-merge runs capture accepted **main**, so always read the gallery's source branch/commit before comparing features. A staging scene or standalone workshop is explicitly labelled; its image does not prove in-game navigation or acquisition exists.

## Confirmed Cloud rendering

Before implementing this workflow, the Cloud computer successfully rendered and exported an inspected 1920×1080 garden image using Godot 4.6.3, Compatibility/OpenGL, X11 and Mesa llvmpipe. Shared-desktop click/type tools were unavailable in this chat. Native graphics were verified through a private graphical display and actual game viewports, not a headless rendering assertion. Interactive shared-viewer control is not claimed. Software rendering establishes visual compatibility, not production GPU performance or native Windows acceptance.

The command below uses an existing `DISPLAY`, or starts and cleans up its own Xvfb/Xorg dummy display. It never changes a shared desktop's resolution or stops an existing display server. This Cloud image has Xorg/dummy but lacks Xvfb, sudo and the package helper, so its existing graphical stack is used. GitHub Actions installs Xvfb/Mesa explicitly. Python needs Pillow and the tested Godot executable must be on PATH. The project's 4.7 feature marker is preserved; no engine upgrade is implied.

## Capture after significant changes

After a substantial visual or functional update, commit the relevant game/tool code, then run from the repository root:

```sh
python -m tools.visual_playtest capture --out /tmp/allotment-capture-NEW
```

To inspect a separate existing game checkout instead of the workflow checkout:

```sh
python -m tools.visual_playtest capture \
  --game-repo /workspace/allotment-seed-loop \
  --out /tmp/allotment-development-NEW
```

Choose a new output directory for each run. Optional `--width 2560 --height 1440` or up to 3840×2160 captures native larger viewports when the renderer supports them. A complete run covers gardens, courtyard, greenhouse, avatar, title/profiles, shop/seeds, botanical catalog, Backpack/harvest, Item Creator, workshop, weather/rain/night, Louise, Diary, Settings, surface editor and explicitly separate avatar/atrium preview scenes. Missing implementations are listed rather than fabricated. The fixed fixture weather clock, camera/lighting overrides and fictional mature-plant setup are labelled. Automated menu/movement/harvest observations do not imply comprehensive manual playtesting.

Inspect the actual PNGs. Record only observed issues and honest access limitations in a small JSON review file:

```json
{
  "status": "reviewed",
  "reviewer": "Codex",
  "findings": ["Name the screenshot and the visible finding, or record no observed issue."]
}
```

Then publish and validate:

```sh
python -m tools.visual_playtest publish /tmp/allotment-capture-NEW --review /tmp/visual-review.json
python -m tools.visual_playtest check docs/screenshots/latest
```

Omitting `--review` preserves **review pending** status; automation must not claim human/AI visual inspection. Publishing copies the complete set to both `latest/` and an immutable `archive/YYYY-MM-DD/HHMMSS-<game-sha>/`. Each run has its own manifest and access instructions. A failed/incomplete/dirty render never replaces the previous latest set. Old archives are never overwritten or automatically pruned. Git deduplicates identical image blobs shared by latest/archive. Review corrections should be new notes/events, not rewrites of old captures.

Commit `docs/screenshots/` and any new handoff event with the task's PR. Link the affected images and observed problems in its description. Keep generated engine caches/import sidecars and temporary outputs out of the commit. `python -m unittest tools.visual_playtest.test_workflow -v` checks archive preservation, duplicate refusal, invalid-source/image rejection and pending-review semantics.

## Automatic GitHub workflow

`.github/workflows/visual-playtest.yml` renders actual Full HD screenshots for game-changing PRs, accepted game/tool changes on main, and manual dispatches. PR capture runs use read-only repository access and upload a 30-day artifact named **actual-game-screenshots**. Artifact expiry does not remove the committed gallery/archive.

After accepted main updates, a separate trusted-main job publishes PNGs/metadata to **`docs/visual-playtest-latest`** and opens or updates a screenshot-only PR. It preserves prior archives, merges newer accepted source without force-pushing and checks that no unrelated changes enter that branch. It never merges itself. If repository settings prevent GitHub Actions from creating PRs, the committed screenshots remain directly readable on that branch and the job summary links them; a reviewer can open the PR. No settings are widened automatically. A manual dispatch can publish only when run on main with the publish option enabled. Fork/ordinary PR jobs receive no publishing token.

Default-branch `docs/screenshots/latest/` represents the last merged gallery. The automatic branch can hold a newer **unreviewed** capture. Screenshot-only merges do not trigger an endless capture loop. Agent-driven development should also refresh the affected gallery before requesting review; CI artifacts do not silently update committed files on feature branches.

## How ChatGPT retrieves the actual game

1. Read `docs/screenshots/latest/README.md` and `manifest.json` from the intended branch. Check the full game commit and whether the set is development, accepted main, fixture, standalone or staging.
2. Fetch the linked PNG/raw file for the feature being reviewed. `GALLERY.md` provides a browsable image list. Every PNG has a SHA-256 hash in the manifest and remains the original viewport export.
3. For the newest automated snapshots before their PR merges, use branch `docs/visual-playtest-latest`, path `docs/screenshots/latest/`. For historical comparisons, use `docs/screenshots/archive/` and each set's own manifest. The archive index gives dates and commits.
A verified GitHub-connector retrieval uses `fetch_file` with repository `jessicaleigh333/TheAllotment`, the PNG path, the known branch/ref and `encoding="base64"`. Remove whitespace from the returned base64 transport before forwarding it as PNG image content. Both the full-HD garden and atrium PNGs were retrieved and viewed from GitHub successfully; returned blob SHAs matched the committed files. Fetching metadata as UTF-8 first avoids guessing image paths or source versions.

4. Describe visible evidence separately from inferred causes or untested functionality. Link a dated image when suggesting a fix, then recapture after the change. Final owner art approval is separate from a successful render or Codex review.

## Save and gameplay protection

Every import and game process launched by the tool receives disposable `XDG_DATA_HOME`, `XDG_CONFIG_HOME` and `XDG_CACHE_HOME`. Fixtures create an anonymous local profile there. No real profile, location, vault, avatar or title preferences are opened or copied. The legacy smoke driver only opens the Item Creator. The comprehensive inventory exercises its actual Save buttons inside a disposable project copy, as described below. Tracked game-source fingerprints are checked before and after capture, including the official catalog. No gameplay scripts, scenes, terrain or growth clocks are patched for screenshots.

Only the launcher sets the required isolation marker; invoking `scenes.gd` against normal saves is unsupported. The automated publisher is limited to screenshot documents and never publishes a release or changes main gameplay. Unexpected script/shader failures stop capture; renderer warnings and unavailable features are recorded. The task's reviewed gallery documents observed visual issues without quietly fixing them or claiming unrelated systems complete.

Earlier evidence under `docs/ai-handoff/evidence/` remains untouched. The [historical screenshot index](../ai-handoff/SCREENSHOTS.md) links those original source revisions; they are not relabelled as new captures.

## Comprehensive permanent-ID inventory

The expanded audit uses [VISUAL_REVIEW_INDEX.md](latest/VISUAL_REVIEW_INDEX.md), numbered categories `01` through `07`, and permanent identifiers such as **AL-06-001** (Item Creator). The registry is `tools/visual_playtest/inventory_registry.json`. Never renumber or reuse an ID, even after a feature is removed. Add a new ID for a distinct new screen/state. Requested features that do not exist retain reserved rows and have no PNG. Repeated item/color combinations do not each require a new screen ID; distinct record pages, categories, control families, popups and meaningful error/empty/populated states do.

Run the existing primary game build with the full audit driver:

```sh
python -m tools.visual_playtest.inventory capture \
  --game-repo /workspace/allotment-seed-loop \
  --out /workspace/capture-primary-NEW
```

Use an explicit source checkout; this branch contains capture tooling, not an integration of every development branch. The initial expanded audit contains **247 actual Full HD PNGs**, with **22 explicit gap/limitation rows**. A subsequent targeted dressing-room refresh adds 14 distinct states, bringing that assembly to **261** screenshots. The soft appearance/fit follow-up adds four inspection views and refreshes the 18-state dressing-room group, bringing the mixed-source assembly to **265** screenshots. The next face/body pass adds AL-01-072 and refreshes the 19-state group, bringing latest to **266** screenshots; each retains its own source and date. The initial expanded audit uses primary `feat/seed-harvest-rune-loop` at `305b0c12b6a89e32acd00cb4bc8cdd0f4d597ff5`, plus **separately labelled** estate `dev/tonight-unified-2026-12-12` at `d82ccbbd03ddbfca1f6222f02968597848089bb8`. Fetch/recheck live revisions for later audits. Never imply the estate UI is in the primary build. The source provenance of each PNG is retained in schema-2 metadata, including when latest contains multiple sources/dates.

```sh
python -m tools.visual_playtest.inventory capture \
  --game-repo /workspace/allotment-visual-estate --source estate \
  --branch-label dev/tonight-unified-2026-12-12 \
  --out /workspace/capture-estate-NEW
python -m tools.visual_playtest.inventory capture \
  --game-repo /workspace/allotment-seed-loop --source launcher \
  --out /workspace/capture-launcher-NEW
```

`--branch-label` is only for identifying the known remote branch of a detached checkout; the actual commit and content fingerprint are always read from Git. The standalone launcher is a separate component, shown at an audit window size of 1920×1080. Linux screenshots do not establish Windows installation/update acceptance. Automatic update checks and installation stay off.

For a requested revision, regenerate just its stable IDs or categories:

```sh
python -m tools.visual_playtest.inventory capture \
  --game-repo /workspace/allotment-seed-loop \
  --ids AL-06-001,AL-06-008 --out /workspace/capture-creator-NEW
# Or --groups 03,07; standalone staging scenes use --groups staging.
python -m tools.visual_playtest.inventory publish \
  /workspace/capture-creator-NEW --merge --review /workspace/visual-review.json
python -m tools.visual_playtest.inventory check docs/screenshots/latest
```

A category's fixture interactions replay even when only one output ID is requested. They use a **disposable project copy** and fresh isolated data/config/cache folders. This lets the actual official catalog writer exercise create, edit, duplicate and save without changing the real version-controlled catalog. The copy has its own temporary Git repository with its catalog tracked, so the existing development-checkout guard is exercised normally. No original project files or personal save files are copied back. Plant age, wallet funds, readiness, camera and lighting fixtures are explicit. They do not accelerate normal gameplay or constitute evidence of real-world biological/weather accuracy. Original source fingerprints are checked before and after rendering. Failed scripts or missing required captures prevent publication.

To assemble a full audit, pass all disjoint run directories to one `inventory publish` invocation. `--merge` replaces only incoming IDs, retains other PNGs with their **original** dates/commits, and writes a complete immutable dated assembly archive before updating latest. Duplicate IDs among incoming runs are rejected. Omitting `--merge` deliberately creates a fresh inventory from the supplied runs; missing capture rows remain visible. Never relabel an older image as captured on a newer commit. The legacy schema-1 gallery/archive remains readable.

Review JSON accepts `status` (`pending` or `reviewed`), `reviewer`, `findings` and optional `issues_by_id`. State the actual review method (for example, all-image contact sheets plus named Full HD inspections); do not claim detailed manual playtesting based on automated capture alone. Only publish original PNGs as game evidence; contact sheets may assist review but do not replace full-resolution files. Native dropdown/color/confirmation popups are embedded into the capture viewport so they are included.

CI continues to render the existing tested smoke scenario against its own checkout. `inventory refresh-smoke` converts those same actual PNGs to permanent IDs without changing pixels. Trusted-main publication **merges that subset**, preserving the full audit and its per-image provenance. Automated images stay `pending` review. This is smoke coverage, not an automatic comprehensive audit of every new feature. After significant changes, the developer must capture/review the affected IDs and add new registry entries for new screens. CI validates both historical and expanded gallery schemas and tests archive, path, hash, source and partial-refresh safeguards.


## Hybrid dressing-room refresh (#82)

The existing historical avatar screenshots AL-01-040–053 retain their original standalone source and date. Distinct new hybrid-room states use **AL-01-054–067**; no ID was repurposed. Capture only the new beta using `inventory capture --game-repo PATH --groups dressing_room --out NEW_DIRECTORY`. The group is opt-in (`--groups dressing_room` or its explicit IDs), so adding it does not make an older playable build fail its default audit. It requires a game revision with the hybrid foundation, uses the actual garden/vault entry and Save & enter route, and exercises the existing avatar options. It does not require the unmerged weather/seed branches.

AL-01-066 uses a native **1920 × 1440** window and an isolated 960 × 720 logical UI size, with uniform 2× scaling, to exercise the compact category selector. Every other new view is 1920 × 1080. The PNGs are never resized. Per-image dimensions are checked against the actual files and recorded in the index. The complete older audit remains available; a fresh comprehensive run on a changed UI needs its older avatar scenarios updated deliberately. The beta group is the supported targeted refresh for this increment.


The subsequent soft appearance/fit pass adds **AL-01-068–071** for bare-head, profile, rear strap and walking inspection. These four views require the fitted-avatar revision; the earlier workflow commits retain support for their historical source. The updated targeted group captures 18 states and keeps all old IDs stable. It uses the existing Woodland palette for coordinated dark skin/lip colors after the inline palette inspection, and actual control/animation paths for every view. New geometry corrections are in the separate avatar PR, not this screenshot branch.


The face/body follow-up adds **AL-01-072** for an actual closer torso/hand inspection with the same rig, existing colors and forearm-driven hand geometry. This uses an explicitly labelled temporary camera fixture; it does not add a player camera control or finger animation. The opt-in `dressing_room` group now captures **19 states**. It requires the soft-form source revision; use the earlier recorded workflow/source pair when regenerating historical views. Source commits and old PNGs are not relabelled after the refresh.
