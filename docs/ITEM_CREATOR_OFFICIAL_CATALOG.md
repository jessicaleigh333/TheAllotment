# Official Item Creator — issue #69 implementation

The existing Backpack creator now saves directly into the official version-controlled catalog. This supersedes the profile-local save limitation described in the [earlier audit](ITEM_CREATOR_AUDIT.md). The existing candle mesh, editor, live preview, inventory, models, lighting and base catalog are reused. The broader #68 generator/ecology/storefront backlog is not declared complete.

## Access and saving

Use **current main**: [PR #78](https://github.com/jessicaleigh333/TheAllotment/pull/78) integrated the original [#70](https://github.com/jessicaleigh333/TheAllotment/pull/70) implementation from `codex/68-playtest` with the latest growth/organ/mesh helpers. See [the combined-game handoff](CREATOR_CARE_INTEGRATION.md) for merge and verification evidence. Open `the-allotment-garden-world-v-02/project.godot`, run the game, enter a local profile and open the left-side Inventory/backpack icon.

- **+ Create New Item** opens the existing creator, initially showing a pillar candle.
- Select an item → **Edit Item** → **Save Changes** to retain its stable ID.
- **Save as New Item** duplicates the current draft under a new stable ID, preserving its procedural and functional parameters. Change its name or appearance as desired.
- Successful saves say **Saved to official catalog**. Every profile can find the item in Market immediately; the creating profile receives one inventory copy. Normal gameplay acquisition and crafting still use the existing inventory/economy systems.
- Access remains unrestricted during development. No mastery, profession or personal-design-store gate was added.

The actual tracked file is:

`the-allotment-garden-world-v-02/data/items/catalog.authored.v1.json`

It is the official authoring layer of the existing `data/items` catalog. The audited `catalog.v1.json` base snapshot remains byte-for-byte intact. `master_catalog.gd` merges authored records into the same metadata index, and the existing Market catalog resolves their names, categories, recipes, prices, dimensions, materials, models and functional controls. This avoids rewriting a generated audit bundle and its hashes on every editor save. Both files ship with the project. The Python audit/workbook builder continues to describe the base snapshot; it is not the authoring writer.

The JSON retains versioned template parameters, names/descriptions/flavor text, category, Rune price, metre dimensions, color/finish, ingredient quantities, light strength and fountain volume where supported. Nonliving objects expose dimension controls. Living plants keep their species' dimensions and real-time stages; the existing hat fits the avatar and does not expose object resizing. Existing allowlisted template behavior supplies the item's actual functionality; arbitrary scripts cannot be loaded from the data. The format and save path work for merchandise beyond lighting; the acceptance test edits an existing bench through the same UI.

GitHub Desktop should show the authored JSON as changed after a save in the development checkout. Review and commit it normally. The game does not automatically commit, push, merge or publish catalog changes. Two useful candle examples (honey and rose) created through the real editor flow are included with stable IDs; the test-only bench override is not shipped.

## Preservation and failure behavior

- Edits retain IDs. Duplication allocates a fresh 96-bit random ID and checks for collisions while holding the write lock.
- The editor retains the item's revision from when it was opened. A stale same-item edit is rejected and keeps the draft open. Reopen Edit Item to inspect the current record before retrying.
- Before editing an existing definition, the current garden is checked with the proposed dimensions. An edit that would make its placed-item support graph unreadable is rejected before writing the official file.
- An exclusive directory lock serializes participating writers. The writer rereads and validates the full authored catalog, preserves unrelated items and unknown top-level fields, writes a temporary file, checks for outside edits and atomically replaces the catalog. Invalid dimensions/templates/ingredients, recipe cycles, malformed data and write failures preserve the prior file.
- A crash can leave `catalog.authored.v1.json.lock`. Confirm no other game/editor process is saving before removing that empty lock directory. Never remove an active writer's lock. A leftover `.tmp` is not considered a successful save.
- A successful catalog write is independent of granting the optional inventory copy. If inventory persistence subsequently fails, the message explicitly says the official catalog was saved and explains that the item can be acquired from Market. This avoids falsely claiming a two-file transaction or asking the user to duplicate an already-saved item.
- Old profile-local `designs` dictionaries remain readable and are not deleted. Official definitions take precedence for a matching ID. Open an old design and save it to promote it into the official catalog under the same ID, or use Save as New Item for a new official copy. Unrelated legacy designs are not silently published.
- Old living recipes keep their stored parameters for preservation, but their arbitrary scale no longer changes the living mesh, mature placement footprint or effective physical dimensions. Reopening the editor restores species dimensions in the draft; direct attempts to save unsupported plant/wearable sizes fail without replacing the catalog. This preserves authoring access while protecting biological size data.
- Exported/packed games read the authored catalog, but report that official saving is unavailable and require the Godot development checkout. A missing repository marker, unwritable directory or busy writer likewise produces a visible failure. There is no fallback that presents a personal save as an official save.

## Verification and evidence

Godot 4.6.3 on Linux:

```sh
python -m tools.item_catalog.check_creator --out /tmp/official-creator-acceptance
python -m tools.item_catalog.check_godot --out /tmp/official-godot-acceptance
python -m unittest tools.item_catalog.test_catalog tools.botanical.test_foundation -q
python -m tools.ai_handoff check
```

`check_creator` copies the project into a disposable Git checkout with isolated profile directories. It records the authored file in Git before invoking the real editor through the actual game HUD, captures its tracked diff, and verifies the base catalog and unrelated authored records were preserved. It then starts a **second Godot process** to verify both candle IDs, descriptions, dimensions, recipes, brightness, actual model/light nodes, placement and inventory; another profile sees and buys the official items. It also checks stale edits, recipe cycles, lock contention, corrupt catalog preservation, missing-checkout failure and legacy migration. A real exported PCK is loaded separately to verify official reads and the explicit save limitation. Existing creator, workshop, light/water and living-site suites run in separate profiles and disposable catalog fixtures.

The catalog CI now runs this isolated authoring check, including all-profile creator scale checks, retaining the tracked diff and logs as artifacts. It never modifies a user's checkout or saves. The existing 16-suite Godot catalog regression runner and 48 Python catalog/botanical tests remain part of verification. The old Godot catalog test now accounts for authored records and normalizes JSON number types before comparing dictionaries.

Retained evidence is under [ai-handoff/evidence/item-creator](ai-handoff/evidence/item-creator). These are actual Godot runtime assertions; they do not claim a fresh graphical or native Windows/Godot 4.7 playtest. Such platform/visual acceptance remains open. No new artwork, courtyard terrain or broader #68 production features were introduced here.
