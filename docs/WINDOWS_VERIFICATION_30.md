# Windows release verification

[Issue #30](https://github.com/jessicaleigh333/TheAllotment/issues/30) uses [PR #16](https://github.com/jessicaleigh333/TheAllotment/pull/16)'s existing launcher, installer and updater. The PR tip `473e2ab` is an ancestor of the tested main `861f686`. Both existing projects were exercised in a detached checkout with Godot 4.6.3 official on Linux. All saves, install roots, keys and archives generated for testing were disposable. Production release files were not produced or published.

## Observed results

| Check | Result |
| --- | --- |
| Launcher protocol suite | PASS, exit 0. Disposable signed fixtures cover archive validation, initial offline media, upgrade, rollback, downgrade refusal, installation locks, interruption/tamper recovery, save sentinel preservation and the running-game guard. A malformed-input fixture emitted a Unicode warning. |
| Launcher HTTP suite | PASS, exit 0. Local server covered first install, upgrade, 404, truncated download, cancellation, installed-game preservation and running-game protection. |
| Game and launcher Windows-preset resource packs | PASS, both exported and booted with Linux Godot. The game printed its existing ObjectDB warning on shutdown. Local SHA-256 values below identify these test packs. |
| Exported game saves and gameplay | PASS on the PCK. External regression scripts verified profile creation and re-entry, profile separation, vault ZIP rotation and corrupt-file preservation, placement/reload, and climbing growth and reconstruction. |
| Live distribution | The configured public `releases/latest/download/update.json` returned HTTP 404. No current release manifest, matching archive, or production artifact checksum could be read back. |
| Full Windows build and install | **Open.** The Linux runner lacks a native Windows runtime. The official Windows template range request redirected to a host that returned HTTP 501 through this environment. The official download service returned 403. Release credentials and publisher material were not used. |
| Windows Actions execution | **Unverified.** GitHub's API endpoint for workflow history was inaccessible from this shell. The existing workflow is manual, and its build step uses the owner's private repository secret. |

Test pack SHA-256:

- Game `20024a3ac11bb81cb0942001f541b79c343d576d2ac2fa381410e0319b0d8ac1`
- Launcher `b1a9c902bc72b5c0fdf50c650ad2b0fe7fc9920c211889f632621cb20df502b1`

## Reproduce fixture and export checks

Run from a clean copy of main. Requires Godot 4.6.3 and the Python dependencies in `distribution/requirements-publisher.txt`. Use a free local port and independent XDG directories for each process run that writes saves.

```sh
work="$(mktemp -d)"
isolated() {
    run="$work/$1"
    shift
    mkdir -p "$run/data" "$run/config" "$run/cache"
    XDG_DATA_HOME="$run/data" XDG_CONFIG_HOME="$run/config" XDG_CACHE_HOME="$run/cache" "$@"
}
game="$PWD/the-allotment-garden-world-v-02"
launcher="$PWD/distribution/launcher"
python distribution/tests/create_fixtures.py "$work/fixtures"
isolated protocol godot --headless --path "$launcher" --script res://tests/test_protocol.gd -- "$work/fixtures"
python distribution/tests/http_fixture_server.py "$work/fixtures" 18763 &
fixture_server=$!
trap 'kill "$fixture_server" 2>/dev/null || true' EXIT
for attempt in {1..30}; do
    if curl -fsS http://127.0.0.1:18763/ >/dev/null 2>&1; then break; fi
    sleep 0.2
done
curl -fsS http://127.0.0.1:18763/ >/dev/null || exit 1
isolated http godot --headless --path "$launcher" --script res://tests/test_download.gd -- "$work/fixtures" http://127.0.0.1:18763
isolated import godot --headless --path "$game" --editor --import --quit
isolated packs godot --headless --path "$game" --export-pack 'Windows Desktop' "$work/TheAllotment.pck"
isolated packs godot --headless --path "$launcher" --export-pack 'Windows Desktop' "$work/TheAllotmentLauncher.pck"
(
    cd "$work"
    isolated game-smoke godot --headless --main-pack "$work/TheAllotment.pck" --quit-after 60
    isolated launcher-smoke godot --headless --main-pack "$work/TheAllotmentLauncher.pck" --quit-after 60
    for test in verify_profile_entry verify_local_vault verify_climbing_vines; do
        isolated "$test" godot --headless --main-pack "$work/TheAllotment.pck" --script "$game/tests/$test.gd"
    done
)
```

Confirm both exit status and PASS output for scripted checks. Game pack exports exclude the test scripts, which are loaded from the separate source checkout. No installer screenshots were captured because the native launcher flow remains unverified.

## Native release acceptance for #30

1. Use the existing **Windows garden beta** workflow on the agreed source revision, or run the existing `build_distribution.py` with official 4.6.3 templates in a disposable checkout. The build rewrites export presets in its working copy. Leave `draft_release` off for verification. Use the owner-configured key only in the approved release environment. A production build needs the key matching the pinned public key.
2. Record workflow run, source SHA, artifact filenames and ZIP hashes. Read the USB ZIP back, confirm its launcher executable and sidecar, verify the starter manifest with the pinned public key and verify the signed ZIP and file hashes. Record the version and build numbers of two signed packages before testing.
3. In a clean Windows user account or VM, disconnect network, extract the starter ZIP and launch from a directory containing spaces. Verify Play garden, create a disposable named profile, place an item and climbing plant, edit ground cover, save, close and reopen. Record profile ID, visible placement, growth stage and vault inventory.
4. Apply a higher signed build while the game is closed. Exercise online download, cancellation/interruption, blocked activation with a running game, and an offline media upgrade from a separately restored VM fixture. Confirm the same copied save opens after update and after selecting **Use previous version**. Check that rollback restores game code while the save and elapsed time retain player progress. Preserve an untouched backup of the test profile for byte comparison before game launch.
5. Verify the public channel only after owner-approved publication. Fetch the public manifest and its named archive, match the signed hashes against the tested package and verify updater behavior from an older build. Until then the public-channel gate stays open.

Keep the game identity `The Allotment - Garden World v0.2`, the Windows game data root `%APPDATA%\Godot\app_userdata\The Allotment - Garden World v0.2\` and the separate launcher data root stable. Fixture success does not establish compatibility of future save schema changes with rollback.

## November 27 queue follow-up

Rechecked the public manifest at main `861f686` for [issue #34](https://github.com/jessicaleigh333/TheAllotment/issues/34). It still returned HTTP 404. The project descriptor declares 4.7 while the Windows workflow and distribution instructions pin official Godot 4.6.3. Linux import and the #33 fixture and pack evidence establish compatibility for those tested paths on 4.6.3. Native exports and two-build Windows save continuity still require an approved Windows workflow or owner-operated Windows machine and signed packages. Use an agreed editor and matching templates before accepting a release. No project version change was made during verification.


## November 30 PR #43 reconciliation and verification

The PR #43 marker correction is reconciled with main `e9cb3f1` at `7e87b6d` in an isolated worktree. The descriptor now declares 4.6, matching the installed official Godot 4.6.3 and existing Windows workflow/template pin. No save root, schema, application identity or updater storage path changed.

Actual checks on Linux Godot 4.6.3, using disposable XDG data/config/cache directories:

| Check | November 30 result |
| --- | --- |
| Existing signed updater protocol suite | PASS, exit 0; signature, integrity, unsafe ZIP, locks, rollback/recovery, save sentinel and running-game assertions. The malformed-input Unicode warning remains. |
| Existing real HTTP updater suite | PASS, exit 0; first install, upgrade, 404, truncated response, cancellation, preservation and running-game guard, against a local-only fixture server. |
| Game import and both Windows Desktop PCK exports | PASS, exit 0. Import emitted sandbox TCP-listen diagnostics; no script parse failure. This is resource-pack evidence, not native Windows executable evidence. |
| Both exported packs booted with Linux runtime | PASS, exit 0; game retains its ObjectDB shutdown warning. |
| Exported game profile entry, local vault and climbing-vine suites | All three PASS, exit 0; named profile separation, save/reopen, landscaping, validated latest/previous ZIPs, corrupt-file preservation and real/offline vine clocks. Existing saves were untouched. |
| Public update manifest | HTTP 404. GitHub latest-release API also returned 404. No public signed artifact exists to read back in this check. |
| Revised workflow validation | YAML parsed; disposable key-generation command ran successfully in a copied distribution; production public key unchanged. PowerShell and native Windows execution are unverified. |

Pack SHA-256 values for these disposable test exports:

- Game: `03bfa1d9f49e18f2198e40bca6aae86b549b92ca5eb6bb9c3db6b012e6c4e49a`
- Launcher: `5ddbd022826c294340c9afb235464d26739eca0d8aedb57df24ff20f52875874`

The existing Windows beta workflow now defaults to `verification_only: true`, using a new disposable test signing key and public pin only inside the CI checkout. It reuses the current packaging/signature tools, forces version `0.0.0-verification-only` and TEST ONLY notes, marks the USB wrapper contents and artifact names TEST ONLY, renames the wrapper `The_Allotment_Windows_TEST_ONLY.zip`,, checks exported save regression scripts in independent APPDATA directories and uploads checksums and those logs. Combining verification with draft-release creation fails before checkout; the production-key read and release steps are disabled in verification mode. The production public pin in Git remains unchanged. This prepares a safer native evidence path; no workflow was dispatched and these workflow changes are not evidence of a passing native build.

Remaining release gates: reviewed Windows workflow execution; actual Windows USB/install UI; two signed native builds with update/cancel/interruption/rollback and save continuity; production signature/hash readback; Authenticode policy; and an owner-approved public channel. This Linux environment has neither Wine nor PowerShell/native Windows. No native installer screenshots were possible. No production private signing key was requested, used or committed, and no release was created or published.

Next assignment: review PR #43's reconciled pin/workflow changes, then run verification mode on the agreed revision, retain the native logs/artifact hashes, and complete the manual acceptance sequence above on a clean Windows account. Keep #30 open. The proposed Garden Key portable storage/encryption work must remain additive to this installer and must not redirect or migrate existing saves before its own recovery tests pass.
