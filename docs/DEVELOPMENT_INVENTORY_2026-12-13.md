# Development branch and PR inventory — 2026-12-13

Main snapshot: `73cab7688fd61ca9ed2f3767c4d9a3c22a6fcfc8`. See [audit findings](DEVELOPMENT_STATUS_2026-12-13.md) and [machine-readable snapshot](development-status/2026-12-13.json). Counts precede publication of this audit.

## All open PRs

"Contained" means the exact head is an ancestor of main; an open UI state does not mean its code is missing. Ahead/behind values count commits, not unfinished features. CI names may represent only handoff validation.

| PR | Title | Head → base | Head | In main? |
| --- | --- | --- | --- | --- |
| [#66](https://github.com/jessicaleigh333/TheAllotment/pull/66) | Unified playable development branch for tonight: private estate, harvests and atrium | `dev/tonight-unified-2026-12-12` → `main` | `d82ccbb` | No: inspect reviewed scope/dependencies |
| [#65](https://github.com/jessicaleigh333/TheAllotment/pull/65) | Add Botanical Exchange provenance, local review portal and signed knowledge updates | `codex/botanical-exchange` → `main` | `f8a6911` | No: inspect reviewed scope/dependencies |
| [#64](https://github.com/jessicaleigh333/TheAllotment/pull/64) | Add private expandable estates while preserving the nine-wedge world | `codex/personal-expandable-estate` → `main` | `5731445` | No: inspect reviewed scope/dependencies |
| [#63](https://github.com/jessicaleigh333/TheAllotment/pull/63) | Add opt-in encrypted active working saves and independent credential recovery | `codex/47-active-encryption` → `codex/portable-encrypted-generations` | `9de70a1` | No: inspect reviewed scope/dependencies |
| [#62](https://github.com/jessicaleigh333/TheAllotment/pull/62) | Consolidate round three tested prototypes, integration evidence and gates | `codex/47-round3-handoff` → `codex/issue47-execution-handoff` | `7e796a3` | No: inspect reviewed scope/dependencies |
| [#59](https://github.com/jessicaleigh333/TheAllotment/pull/59) | Expand botanical research intake to 1,000 plant IDs | `chatgpt/botanical-1000-intake` → `main` | `e5f4add` | No: inspect reviewed scope/dependencies |
| [#58](https://github.com/jessicaleigh333/TheAllotment/pull/58) | Prototype conserved shared assets and atomic peer sales | `codex/47-shared-inventory` → `codex/47-coordinator-fencing` | `ef5733c` | No: inspect reviewed scope/dependencies |
| [#57](https://github.com/jessicaleigh333/TheAllotment/pull/57) | Add scoped private Steward reports and neighborhood dashboard | `codex/47-steward-scopes` → `codex/47-scoped-enrollment` | `2854ce4` | No: inspect reviewed scope/dependencies |
| [#56](https://github.com/jessicaleigh333/TheAllotment/pull/56) | Extend private seed-to-sale play to Shasta daisy and lavender | `codex/47-plant-varieties` → `codex/34-starter-observations` | `77b0691` | No: inspect reviewed scope/dependencies |
| [#55](https://github.com/jessicaleigh333/TheAllotment/pull/55) | Prototype independent witness fencing for restored coordinators | `codex/47-coordinator-fencing` → `codex/47-scoped-enrollment` | `2c1f4b1` | No: inspect reviewed scope/dependencies |
| [#54](https://github.com/jessicaleigh333/TheAllotment/pull/54) | Prototype standards-based Garden Key WebAuthn verification | `codex/47-garden-key-webauthn` → `codex/47-scoped-enrollment` | `d2a1492` | No: inspect reviewed scope/dependencies |
| [#53](https://github.com/jessicaleigh333/TheAllotment/pull/53) | Fix Windows verification transcript gate and record native acceptance | `codex/30-native-round3` → `codex/30-godot-pin` | `97230a3` | No: inspect reviewed scope/dependencies |
| [#52](https://github.com/jessicaleigh333/TheAllotment/pull/52) | Prototype scoped garden enrollment and central migration fencing | `codex/47-scoped-enrollment` → `codex/portable-encrypted-generations` | `acd39cd` | No: inspect reviewed scope/dependencies |
| [#51](https://github.com/jessicaleigh333/TheAllotment/pull/51) | Add authenticated portable vault generations and native snapshot boundary (#47) | `codex/portable-encrypted-generations` → `codex/founding-nine-software` | `4492725` | No: inspect reviewed scope/dependencies |
| [#50](https://github.com/jessicaleigh333/TheAllotment/pull/50) | Consolidate issue 47 execution, review and publication evidence | `codex/issue47-execution-handoff` → `codex/founding-nine-software` | `eb4ab0b` | No: inspect reviewed scope/dependencies |
| [#49](https://github.com/jessicaleigh333/TheAllotment/pull/49) | Prototype Founding Nine identity, Rune invariants, reports and encrypted export (#47) | `codex/founding-nine-software` → `codex/founding-nine-architecture` | `7d883a9` | No: inspect reviewed scope/dependencies |
| [#48](https://github.com/jessicaleigh333/TheAllotment/pull/48) | The Founding Nine: architecture, threat model and integration plan (#47) | `codex/founding-nine-architecture` → `main` | `7d8a885` | No: inspect reviewed scope/dependencies |
| [#45](https://github.com/jessicaleigh333/TheAllotment/pull/45) | Add the playable atrium with a 40,000 Rune target and explicit test pricing (#42) | `codex/42-atrium-market` → `main` | `b4cf162` | No: inspect reviewed scope/dependencies |
| [#44](https://github.com/jessicaleigh333/TheAllotment/pull/44) | Make the private seed-to-sale gardening loop discoverable and verifiable (#47) | `codex/34-starter-observations` → `main` | `d114a01` | No: inspect reviewed scope/dependencies |
| [#43](https://github.com/jessicaleigh333/TheAllotment/pull/43) | Reconcile Godot pin and prepare disposable Windows acceptance evidence (#30) | `codex/30-godot-pin` → `main` | `18accbd` | No: inspect reviewed scope/dependencies |
| [#27](https://github.com/jessicaleigh333/TheAllotment/pull/27) | Design: Vintage A-frame brick greenhouse | `feature/vintage-aframe-brick-greenhouse-design` → `main` | `a548203` | No: inspect reviewed scope/dependencies |
| [#26](https://github.com/jessicaleigh333/TheAllotment/pull/26) | Design: Victorian glass rotunda conservatory | `feature/victorian-glass-rotunda-design` → `main` | `d486c58` | No: inspect reviewed scope/dependencies |
| [#25](https://github.com/jessicaleigh333/TheAllotment/pull/25) | Design: Victorian lantern conservatory (two art references) | `feature/victorian-lantern-conservatory-design` → `main` | `5b39d69` | No: inspect reviewed scope/dependencies |
| [#24](https://github.com/jessicaleigh333/TheAllotment/pull/24) | Design: Curved glass library conservatory | `feature/curved-library-conservatory-design` → `main` | `3f5061f` | No: inspect reviewed scope/dependencies |
| [#23](https://github.com/jessicaleigh333/TheAllotment/pull/23) | Design handoff: Glass-roof lookout fire tower | `feature/lookout-fire-tower-design` → `main` | `b2912cf` | No: inspect reviewed scope/dependencies |
| [#22](https://github.com/jessicaleigh333/TheAllotment/pull/22) | Document approved multi-level greenhouse atrium for 3D modeling | `feature/greenhouse-atrium-concept` → `main` | `16356ff` | No: inspect reviewed scope/dependencies |
| [#18](https://github.com/jessicaleigh333/TheAllotment/pull/18) | Build foundational botanical knowledge library for all existing plants | `feature/botanical-knowledge-library-v1` → `main` | `e871372` | No: inspect reviewed scope/dependencies |
| [#16](https://github.com/jessicaleigh333/TheAllotment/pull/16) | Add signed Windows launcher, offline USB package and game updates | `codex/windows-launcher-updater` → `codex/real-time-vines-local-vault` | `473e2ab` | Yes: metadata cleanup only |
| [#15](https://github.com/jessicaleigh333/TheAllotment/pull/15) | Add real-time climbing plants and a local progress vault | `codex/real-time-vines-local-vault` → `codex/woodland-gathering-play-scenery` | `5fd6128` | Yes: metadata cleanup only |
| [#14](https://github.com/jessicaleigh333/TheAllotment/pull/14) | Add woodland gathering furniture, lantern picnic setting and walkable structures | `codex/woodland-gathering-play-scenery` → `codex/rustic-board-inspired-gardens` | `52cb1ca` | Yes: metadata cleanup only |
| [#13](https://github.com/jessicaleigh333/TheAllotment/pull/13) | Add rustic garden structures inspired by the owner's board screenshots | `codex/rustic-board-inspired-gardens` → `codex/witchy-fairy-night-garden` | `6494256` | Yes: metadata cleanup only |
| [#12](https://github.com/jessicaleigh333/TheAllotment/pull/12) | Add 18 witchy fairy decorations with automatic neon night glow | `codex/witchy-fairy-night-garden` → `codex/roman-columns-vertical-building` | `f0bfe64` | Yes: metadata cleanup only |
| [#11](https://github.com/jessicaleigh333/TheAllotment/pull/11) | Add Roman columns and supported vertical garden building | `codex/roman-columns-vertical-building` → `codex/french-garden-structures-collection` | `f18afb4` | Yes: metadata cleanup only |
| [#10](https://github.com/jessicaleigh333/TheAllotment/pull/10) | Expand the free shop with 22 French garden designs | `codex/french-garden-structures-collection` → `codex/garden-gates-rock-walls` | `c8ab5d2` | Yes: metadata cleanup only |
| [#9](https://github.com/jessicaleigh333/TheAllotment/pull/9) | Add working garden gates and modular rock walls to the free shop | `codex/garden-gates-rock-walls` → `codex/detailed-garden-assets` | `bb64cd1` | Yes: metadata cleanup only |
| [#8](https://github.com/jessicaleigh333/TheAllotment/pull/8) | Replace primitive garden assets with a shared detailed 3D collection | `codex/detailed-garden-assets` → `codex/real-time-plant-growth-scale` | `4188beb` | Yes: metadata cleanup only |
| [#7](https://github.com/jessicaleigh333/TheAllotment/pull/7) | Add real-time plant growth, shop stages and a measured scale audit | `codex/real-time-plant-growth-scale` → `codex/free-inner-circle-decorating` | `6b92fb5` | Yes: metadata cleanup only |
| [#6](https://github.com/jessicaleigh333/TheAllotment/pull/6) | Enable free decorating on the inner circle, paths and grass | `codex/free-inner-circle-decorating` → `codex/garden-market-backpack` | `921df05` | Yes: metadata cleanup only |
| [#5](https://github.com/jessicaleigh333/TheAllotment/pull/5) | Build a playable garden market, backpack and starter botanical catalog | `codex/garden-market-backpack` → `codex/title-night-glow` | `e689c57` | Yes: metadata cleanup only |
| [#4](https://github.com/jessicaleigh333/TheAllotment/pull/4) | Add glowing nighttime elements to the seasonal title screen | `codex/title-night-glow` → `codex/seasonal-title-local-profiles` | `d259460` | Yes: metadata cleanup only |
| [#3](https://github.com/jessicaleigh333/TheAllotment/pull/3) | Match the title to local season and time, and use saved local profiles | `codex/seasonal-title-local-profiles` → `codex/animated-garden-title` | `204b269` | Yes: metadata cleanup only |
| [#2](https://github.com/jessicaleigh333/TheAllotment/pull/2) | Add illustrated garden title screen with gentle motion and ambient sound | `codex/animated-garden-title` → `codex/sidewalk-ramps-plant-catalog` | `881b79b` | Yes: metadata cleanup only |
| [#1](https://github.com/jessicaleigh333/TheAllotment/pull/1) | Allow walking onto sidewalks and add a 3D flower and shrub catalog | `codex/sidewalk-ramps-plant-catalog` → `download/updated-garden-preview` | `3e25092` | Yes: metadata cleanup only |

## All fetched remote heads

Verified against live `git ls-remote --heads`: 79 heads and no tracking-only leftovers. This list excludes the audit branch created afterward. Every ref was compared with main, including branches without an open PR.

| Branch | SHA | Ahead | Behind | Contained in main | Open PRs |
| --- | --- | --- | --- | --- | --- |
| `chatgpt/botanical-1000-intake` | `e5f4add` | 52 | 22 | No | [#59](https://github.com/jessicaleigh333/TheAllotment/pull/59) |
| `codex/29-architecture-audit` | `fadef49` | 0 | 60 | Yes | — |
| `codex/30-godot-pin` | `18accbd` | 8 | 22 | No | [#43](https://github.com/jessicaleigh333/TheAllotment/pull/43) |
| `codex/30-native-round3` | `97230a3` | 11 | 22 | No | [#53](https://github.com/jessicaleigh333/TheAllotment/pull/53) |
| `codex/30-windows-verification` | `a6dc05a` | 0 | 64 | Yes | — |
| `codex/34-courtyard-surfaces` | `f5766ba` | 0 | 23 | Yes | — |
| `codex/34-garden-guides` | `f0afc03` | 0 | 32 | Yes | — |
| `codex/34-greenhouse-atrium` | `2052eed` | 0 | 28 | Yes | — |
| `codex/34-handoff-reconciliation` | `0996c46` | 0 | 51 | Yes | — |
| `codex/34-hud` | `3bfb05a` | 0 | 47 | Yes | — |
| `codex/34-integration-check` | `7626bcb` | 10 | 35 | No | — |
| `codex/34-plant-care` | `af74b29` | 0 | 37 | Yes | — |
| `codex/34-plant-verification` | `ed61171` | 0 | 43 | Yes | — |
| `codex/34-starter-observations` | `d114a01` | 14 | 22 | No | [#44](https://github.com/jessicaleigh333/TheAllotment/pull/44) |
| `codex/34-tested-candidate` | `0c32235` | 6 | 38 | No | — |
| `codex/42-atrium-market` | `b4cf162` | 6 | 22 | No | [#45](https://github.com/jessicaleigh333/TheAllotment/pull/45) |
| `codex/47-active-encryption` | `9de70a1` | 14 | 22 | No | [#63](https://github.com/jessicaleigh333/TheAllotment/pull/63) |
| `codex/47-active-encryption-review` | `6a6b160` | 15 | 22 | No | — |
| `codex/47-coordinator-fencing` | `2c1f4b1` | 20 | 22 | No | [#55](https://github.com/jessicaleigh333/TheAllotment/pull/55) |
| `codex/47-garden-key-webauthn` | `d2a1492` | 21 | 22 | No | [#54](https://github.com/jessicaleigh333/TheAllotment/pull/54) |
| `codex/47-integration-verification` | `fc323f1` | 41 | 22 | No | — |
| `codex/47-inventory-security-review` | `b00e974` | 20 | 22 | No | — |
| `codex/47-plant-varieties` | `77b0691` | 16 | 22 | No | [#56](https://github.com/jessicaleigh333/TheAllotment/pull/56) |
| `codex/47-round3-combined` | `1df6717` | 107 | 22 | No | — |
| `codex/47-round3-handoff` | `7e796a3` | 43 | 22 | No | [#62](https://github.com/jessicaleigh333/TheAllotment/pull/62) |
| `codex/47-round3-integration` | `75e3cd2` | 72 | 22 | No | — |
| `codex/47-scoped-enrollment` | `acd39cd` | 18 | 22 | No | [#52](https://github.com/jessicaleigh333/TheAllotment/pull/52) |
| `codex/47-shared-inventory` | `ef5733c` | 24 | 22 | No | [#58](https://github.com/jessicaleigh333/TheAllotment/pull/58) |
| `codex/47-steward-scopes` | `2854ce4` | 22 | 22 | No | [#57](https://github.com/jessicaleigh333/TheAllotment/pull/57) |
| `codex/61-growth-resolver-main` | `7202708` | 0 | 9 | Yes | — |
| `codex/61-organ-mesh-helpers` | `897b6d9` | 0 | 3 | Yes | — |
| `codex/68-playtest` | `ac9b0c8` | 15 | 11 | No | — |
| `codex/ai-handoff` | `2b052db` | 0 | 68 | Yes | — |
| `codex/animated-garden-title` | `881b79b` | 0 | 95 | Yes | [#2](https://github.com/jessicaleigh333/TheAllotment/pull/2) |
| `codex/botanical-database-foundation` | `dff9542` | 0 | 76 | Yes | — |
| `codex/botanical-exchange` | `f8a6911` | 2 | 22 | No | [#65](https://github.com/jessicaleigh333/TheAllotment/pull/65) |
| `codex/cobblestone-garden-paths` | `d5e3ea8` | 3 | 100 | No | — |
| `codex/detailed-garden-assets` | `4188beb` | 0 | 89 | Yes | [#8](https://github.com/jessicaleigh333/TheAllotment/pull/8) |
| `codex/founding-nine-architecture` | `7d8a885` | 5 | 22 | No | [#48](https://github.com/jessicaleigh333/TheAllotment/pull/48) |
| `codex/founding-nine-review-round2` | `30de8ad` | 16 | 22 | No | — |
| `codex/founding-nine-software` | `7d883a9` | 9 | 22 | No | [#49](https://github.com/jessicaleigh333/TheAllotment/pull/49) |
| `codex/free-inner-circle-decorating` | `921df05` | 0 | 91 | Yes | [#6](https://github.com/jessicaleigh333/TheAllotment/pull/6) |
| `codex/french-garden-structures-collection` | `c8ab5d2` | 0 | 87 | Yes | [#10](https://github.com/jessicaleigh333/TheAllotment/pull/10) |
| `codex/garden-gates-rock-walls` | `bb64cd1` | 0 | 88 | Yes | [#9](https://github.com/jessicaleigh333/TheAllotment/pull/9) |
| `codex/garden-market-backpack` | `e689c57` | 0 | 92 | Yes | [#5](https://github.com/jessicaleigh333/TheAllotment/pull/5) |
| `codex/issue47-execution-handoff` | `eb4ab0b` | 30 | 22 | No | [#50](https://github.com/jessicaleigh333/TheAllotment/pull/50) |
| `codex/master-item-catalog` | `e5138bc` | 0 | 74 | Yes | — |
| `codex/personal-expandable-estate` | `5731445` | 2 | 22 | No | [#64](https://github.com/jessicaleigh333/TheAllotment/pull/64) |
| `codex/portable-encrypted-generations` | `4492725` | 11 | 22 | No | [#51](https://github.com/jessicaleigh333/TheAllotment/pull/51) |
| `codex/real-time-plant-growth-scale` | `6b92fb5` | 0 | 90 | Yes | [#7](https://github.com/jessicaleigh333/TheAllotment/pull/7) |
| `codex/real-time-vines-local-vault` | `5fd6128` | 0 | 82 | Yes | [#15](https://github.com/jessicaleigh333/TheAllotment/pull/15) |
| `codex/roman-columns-vertical-building` | `f18afb4` | 0 | 86 | Yes | [#11](https://github.com/jessicaleigh333/TheAllotment/pull/11) |
| `codex/rustic-board-inspired-gardens` | `6494256` | 0 | 84 | Yes | [#13](https://github.com/jessicaleigh333/TheAllotment/pull/13) |
| `codex/seasonal-title-local-profiles` | `204b269` | 0 | 94 | Yes | [#3](https://github.com/jessicaleigh333/TheAllotment/pull/3) |
| `codex/sidewalk-ramps-plant-catalog` | `3e25092` | 0 | 96 | Yes | [#1](https://github.com/jessicaleigh333/TheAllotment/pull/1) |
| `codex/soft-grass-ground` | `1eebec6` | 1 | 100 | No | — |
| `codex/title-night-glow` | `d259460` | 0 | 93 | Yes | [#4](https://github.com/jessicaleigh333/TheAllotment/pull/4) |
| `codex/windows-launcher-updater` | `473e2ab` | 0 | 81 | Yes | [#16](https://github.com/jessicaleigh333/TheAllotment/pull/16) |
| `codex/witchy-fairy-night-garden` | `f0bfe64` | 0 | 85 | Yes | [#12](https://github.com/jessicaleigh333/TheAllotment/pull/12) |
| `codex/woodland-gathering-play-scenery` | `52cb1ca` | 0 | 83 | Yes | [#14](https://github.com/jessicaleigh333/TheAllotment/pull/14) |
| `codex/woody-real-life-growth` | `a1dff5d` | 0 | 78 | Yes | — |
| `dev/tonight-unified-2026-12-12` | `d82ccbb` | 82 | 22 | No | [#66](https://github.com/jessicaleigh333/TheAllotment/pull/66) |
| `docs/61-botanical-generator-audit` | `f7bab05` | 19 | 11 | No | — |
| `docs/61-growth-main-merged` | `3326483` | 0 | 7 | Yes | — |
| `docs/61-organ-mesh-merged` | `1d06d17` | 0 | 1 | Yes | — |
| `docs/backlog-dispatch` | `741e6f5` | 0 | 66 | Yes | — |
| `docs/codex-backlog-nov-2026` | `2d05b7d` | 2 | 98 | No | — |
| `docs/item-creator-audit` | `71cacbe` | 14 | 11 | No | — |
| `download/updated-garden-preview` | `22411ec` | 0 | 97 | Yes | — |
| `eden-playable` | `9c75136` | 0 | 12 | Yes | — |
| `feature/botanical-knowledge-library-v1` | `e871372` | 33 | 79 | No | [#18](https://github.com/jessicaleigh333/TheAllotment/pull/18) |
| `feature/curved-library-conservatory-design` | `3f5061f` | 1 | 73 | No | [#24](https://github.com/jessicaleigh333/TheAllotment/pull/24) |
| `feature/greenhouse-atrium-concept` | `16356ff` | 3 | 73 | No | [#22](https://github.com/jessicaleigh333/TheAllotment/pull/22) |
| `feature/lookout-fire-tower-design` | `b2912cf` | 1 | 73 | No | [#23](https://github.com/jessicaleigh333/TheAllotment/pull/23) |
| `feature/victorian-glass-rotunda-design` | `d486c58` | 1 | 73 | No | [#26](https://github.com/jessicaleigh333/TheAllotment/pull/26) |
| `feature/victorian-lantern-conservatory-design` | `5b39d69` | 1 | 73 | No | [#25](https://github.com/jessicaleigh333/TheAllotment/pull/25) |
| `feature/vintage-aframe-brick-greenhouse-design` | `a548203` | 1 | 73 | No | [#27](https://github.com/jessicaleigh333/TheAllotment/pull/27) |
| `integration/nov-2026-game-review` | `7e3e6c4` | 0 | 80 | Yes | — |
| `main` | `73cab76` | 0 | 0 | Yes | — |

## Non-checkout text merge previews

`git merge-tree --write-tree --name-only` created only temporary Git objects. No ref, index or working tree was merged. A text-clean merge does not establish runtime or scientific approval.

| Candidate | Text result | Conflicting paths |
| --- | --- | --- |
| `codex/68-playtest` | Conflicts | `AGENTS.md`<br>`docs/ai-handoff/AGENT_REGISTRY.md`<br>`docs/ai-handoff/BACKLOG.md`<br>`docs/ai-handoff/CHANGELOG.md`<br>`docs/ai-handoff/CONVERSATION_LOG.md`<br>`docs/ai-handoff/DECISIONS.md`<br>`docs/ai-handoff/ISSUES.md`<br>`docs/ai-handoff/LATEST.md`<br>`docs/ai-handoff/TEST_RESULTS.md` |
| `dev/tonight-unified-2026-12-12` | Conflicts | `docs/ai-handoff/AGENT_REGISTRY.md`<br>`docs/ai-handoff/BACKLOG.md`<br>`docs/ai-handoff/CHANGELOG.md`<br>`docs/ai-handoff/CONVERSATION_LOG.md`<br>`docs/ai-handoff/DECISIONS.md`<br>`docs/ai-handoff/ISSUES.md`<br>`docs/ai-handoff/LATEST.md`<br>`docs/ai-handoff/SCREENSHOTS.md`<br>`docs/ai-handoff/TEST_RESULTS.md` |
| `chatgpt/botanical-1000-intake` | Clean | — |
| `codex/botanical-exchange` | Conflicts | `docs/ai-handoff/AGENT_REGISTRY.md`<br>`docs/ai-handoff/CHANGELOG.md`<br>`docs/ai-handoff/CONVERSATION_LOG.md`<br>`docs/ai-handoff/DECISIONS.md`<br>`docs/ai-handoff/ISSUES.md`<br>`docs/ai-handoff/LATEST.md`<br>`docs/ai-handoff/SCREENSHOTS.md`<br>`docs/ai-handoff/TEST_RESULTS.md` |
| `codex/personal-expandable-estate` | Conflicts | `docs/ai-handoff/AGENT_REGISTRY.md`<br>`docs/ai-handoff/BACKLOG.md`<br>`docs/ai-handoff/CHANGELOG.md`<br>`docs/ai-handoff/CONVERSATION_LOG.md`<br>`docs/ai-handoff/DECISIONS.md`<br>`docs/ai-handoff/ISSUES.md`<br>`docs/ai-handoff/LATEST.md`<br>`docs/ai-handoff/SCREENSHOTS.md`<br>`docs/ai-handoff/TEST_RESULTS.md` |
| `codex/68-playtest + dev/tonight-unified-2026-12-12` | Conflicts | `docs/ai-handoff/AGENT_REGISTRY.md`<br>`docs/ai-handoff/BACKLOG.md`<br>`docs/ai-handoff/CHANGELOG.md`<br>`docs/ai-handoff/CONVERSATION_LOG.md`<br>`docs/ai-handoff/DECISIONS.md`<br>`docs/ai-handoff/ISSUES.md`<br>`docs/ai-handoff/LATEST.md`<br>`docs/ai-handoff/SCREENSHOTS.md`<br>`docs/ai-handoff/TEST_RESULTS.md`<br>`the-allotment-garden-world-v-02/features/market/catalog.gd`<br>`the-allotment-garden-world-v-02/features/market/garden_placement.gd`<br>`the-allotment-garden-world-v-02/features/market/item_model.gd`<br>`the-allotment-garden-world-v-02/features/market/market_screen.gd`<br>`the-allotment-garden-world-v-02/features/market/market_store.gd`<br>`the-allotment-garden-world-v-02/features/market/stack_rules.gd`<br>`the-allotment-garden-world-v-02/tests/verify_item_catalog.gd` |
