# Personal estate preview

Run the normal title/profile flow (F5), or run `res://estate.tscn` directly in Godot 4.6.3. `main.tscn` and its original neighborhood world script are retained for regression/staging. The standalone welcome-flow prototype also retains its original neighborhood route.

Choose **Your estate · Land & boundaries**. Explore any wedge without claiming it, then deliberately choose one free garden. The other eight remain available. **Add 100 local test Runes** supplies exactly one test purchase at the current 100-Rune price. This balance is separate from the existing local Market balance; neither balance is verified or redeemable. Shop/Backpack has an owned-garden destination selector. Landscape each acquired wedge through the estate panel, or explore a wedge and use the trowel.

An acquired parcel stays in the same persistent, profile-scoped estate. All nine wedge meshes, acreage, courtyard, grass, pathways, environment, renderer, furnishings and avatar are inherited from the existing scene. Opening a shared hedge requires both adjacent parcels; it removes its mesh, physics and reserved hedge margin on both sides. Restoring it requires clearing nearby placed objects and landscaping first. Placement reserves full mature footprints inside each parcel; an individual object or paint cell cannot span the seam in this first version. Walking can cross an opened seam.

## Save compatibility and recovery

`estate.json` adds versioned estate/player identities, a parcel registry with stable geometry IDs, acquired grants, a separate local-test balance and boundary overrides. Available live parcels are exactly the original nine. The registry accepts future parcel definitions, but this preview generates no additional terrain. Future geometry, area mapping, offer and adjacency definitions must be registered before such parcels become playable.

On first entry, existing profile-scoped Market/session/landscaping progress receives Garden 01, retaining `garden`, `local_demo_neighborhood_garden_01`, `local-demo` and seed `20261013`. Nothing is reseeded, renumbered or transferred from another player's profile. Original plants, biological clocks, object/support IDs, inventory, appearances, camera/session and ground-cover files stay in their original stores. A new empty profile chooses freely. Appearance alone does not consume that choice.

Before migration, exact original files (including existing vault archives) are copied under `estate-migration-original/` and read back, with SHA-256 entries in `manifest.json`. Migration stops if copies differ or fail. Corrupt/unknown save formats remain untouched; the UI reports the failure and permits exploration. Deeper Market/surface validators still refuse damaged contents. A later source file update is not silently treated as the same migration.

Land changes use validated temporary writes and retain `estate.previous.json`. Unknown/newer estate formats cannot be overwritten. An unexpected existing-file change rejects a stale writer. Autosave, focus loss, manual Save and title return checkpoint all loaded owned landscaping sessions. Verified latest/previous vault ZIPs now include estate state, its previous checkpoint and migration originals, alongside Market, session, avatar and all ground-cover files. The first named profile also copies these estate recovery files from an unprofiled game.

Recovery is deliberately manual in this preview; there is no automatic rollback or recovery UI:

1. Close the game and copy the entire affected profile folder to a separate recovery folder first. Do not delete damaged files.
2. For a consistent full-profile rollback, inspect `vault/latest.zip` and `vault/previous.zip` and choose a readable archive containing `estate.json` and its matching Market/session/ground-cover files. Start with an empty working copy of that profile's contents and extract the archive's entire file set **as one checkpoint**, preserving relative paths. Keep the full newer profile separately, including files for parcels absent from the older checkpoint; do not leave those newer files in the restored working copy. Keep the device's profile index outside that individual profile folder unchanged. Do not mix land metadata from one checkpoint with contents from another. These archives contain local progress, never verified economic rights.
3. For migration rollback, use `estate-migration-original/manifest.json` to verify the retained original bytes. Restore that original file set into a working copy and use the retained neighborhood scene. Keep the estate files separately rather than loading new multi-wedge data in an older game build.
4. The developer-only `Estate.recover_previous()` restores **land metadata alone**, preserving rejected primary bytes. It does not restore Market or landscaping. It is useful for damaged-land diagnostics but can leave newer parcel contents read-only or conflict with closed boundary reservations; prefer the matching full vault for player recovery.

The migration integration test verifies actual legacy world saves and exact backup bytes. Store tests cover damage, newer versions, interrupted writes, failed backup/write, stale writers and explicit previous-land recovery. The estate integration test also creates a newer three-wedge checkpoint, preserves every newer file with byte readback, restores the full earlier two-wedge archive into a clean working file set and reopens it to verify land, boundaries, exact landscaping, placed objects and biological timestamps together. Native Windows filesystem/desktop acceptance remains a separate review step.

## Authority and independent work

Private garden simulation is entirely offline/device-local. No listener, peer-to-peer connection, exposed home port or account/server service is added. Local clocks and saves are untrusted. A future central service must independently authorize verified Rune debits, land grants, replay protection and tradable asset provenance; it must never import either local balance or local grants as verified holdings. `authority: device-local-test` is a namespace distinction, not an anti-tamper guarantee.

Weather retains its existing UTC/seed provider. Plants retain their existing real elapsed/offline growth implementation and biological profiles. Rare-feature discovery is a design requirement with no implemented ledger in this baseline; this change neither reveals metadata nor invents a discovery system. Botanical research ingestion and procedural plant generation remain independent and unchanged.

See [dependency audit](../../../docs/PERSONAL_ESTATE_AUDIT.md) and [test evidence](../../../docs/PERSONAL_ESTATE_TEST_EVIDENCE.md).
