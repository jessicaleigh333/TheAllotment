# Unified development playtest — 12 December 2026

Branch: `dev/tonight-unified-2026-12-12`. Development testing only; no main merge or release.

## Open and play

1. In GitHub Desktop, Fetch origin and select this exact branch, then Pull if offered.
2. Import/open `the-allotment-garden-world-v-02/project.godot` in Godot. Wait for imports. Verified with Godot **4.6.3** Compatibility; the existing project advertises 4.7. Native Windows and 4.7 acceptance have not been run in this session.
3. Press **F5**, choose **Login**, select **Tonight Test**, and enter. F5 automatically creates this persistent test profile on first launch. To use F6, open `features/development/tonight.tscn` first. F6 on `estate.tscn` directly previews the world; F6 on `main.tscn` is the retained older neighborhood route.
4. Open **Your estate · Land & boundaries**. Explore the wedges; choose any one free starting garden. Add 100 local test Runes to acquire a neighboring wedge, then open their shared hedge. Select owned destinations in Shop/Backpack; use the estate panel to landscape each garden.
5. Shop has seeds and nursery/mature stages. Try the greenhouse atrium (450 test Runes; canonical target remains 40,000), walk through its door and climb both stair flights. Your initial market wallet has 1,250 local Runes; land test funds are separate.
6. Open Louise/Growing Guide, Backpack and Garden Diary. Basil, cosmos, Shasta daisy and lavender support the private harvest/sale loop. Plants grow in real days, including offline time; seeds will not mature tonight. Use mature plants to try harvesting; cooldowns remain real elapsed time.
7. Save and return to title, then reopen the same test profile to check continuity.

## Save protection

This branch sets `application/config/use_custom_user_dir=true` with custom directory **TheAllotment-Tonight-Test**. Existing normal game saves and profile indexes are never opened or automatically imported by its default launch. On Windows, test data is under `%APPDATA%/TheAllotment-Tonight-Test/`; on Linux, `$XDG_DATA_HOME/TheAllotment-Tonight-Test/` (normally `~/.local/share/`). Each profile has a separate `profiles/<id>/` folder. Switching back to the previous branch returns to its normal save location. Do not copy test files over your normal saves.

Existing-save compatibility is verified using disposable legacy fixtures. The estate's additive migration preserves Garden 01 IDs, coordinates, scope, seed, ages, inventory and landscaping, with byte-checked originals and vault checkpoints. For later manual migration/recovery, read `the-allotment-garden-world-v-02/features/estate/README.md` and work on a copy. Automatic migration of your personal files is deliberately unnecessary for tonight.

## Integration inventory

- Current main `e9cb3f1` supplies existing plants, real-time growth, detailed art, market/inventory, care, Louise, Growing Guide, Garden Diary, weather, landscaping and greenhouse staging.
- **#64** supplies the private expandable estate, nine owned destinations, boundary physics, ownership guards and save/vault migration.
- **#56**, including **#44**, supplies discoverable seed-to-sale UI, clock-testable care/harvest commands, daisy and lavender harvests, and Diary observations. Combined commands retain estate authorization.
- **#45** supplies the obtainable multilevel atrium. Combined placement accepts any owned wedge and rejects the courtyard, elevated supports, missing purchases and invalid terrain. Fixed local/world orientation of greenhouse beams and rail collision for rotated wedges. The master catalog exposes the same current test price as Shop while retaining canonical prices.
- **#59** adds the 1,000-ID botanical research intake; **#65** adds the independent Exchange/provenance and signed-update tooling. These run outside Godot and do not turn unreviewed research into playable species. The 16 existing living growth profiles remain intact. Updated one Exchange fixture's expected count from 833 to 1,000.
- Account authority, shared inventory/trading, witness fencing, launcher/update distribution, active encryption and WebAuthn prototypes (#48–55, #57–58, #62–63 and #16) remain outside the required gameplay path. No server, Python helper, credentials, payments or encrypted workspace is required to play. Architectural greenhouse/art concepts remain references/staging rather than promised gameplay.

## Verification

Results and limitations are recorded in `TONIGHT_TEST_RESULTS.md`. Art remains available for owner review; this integration does not grant final art approval.
