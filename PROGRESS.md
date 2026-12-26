# PROGRESS — evidence ledger
Stage done only: pushed commit + green CI + evidence below.

| Stage | Commit | CI | Evidence | Screenshots |
|---|---|---|---|---|
| 00 Skeleton, CI, fa/en shell | `1b81c4d` | [green](https://github.com/khiyarusa/ThroneAndSword/actions/runs/52003186764) | Plan: workspace (`shared` + `server` Rust, `client` Godot 4.8), CI, royal theme tokens, fa/en shell, screenshot harness. Delivered: `cargo fmt/clippy -D warnings/test` 12 tests incl. proptest (resource stock non-negative/capped, idempotency keys, protocol version); `tns-server` health report; Godot headless `SHELL_TEST_PASS` (fa RTL, en, settings, creator corner, locale parity 28 keys); real-client capture + golden regression + weak-tier perf report. Perf on Moz3 weak preset 1280x720 (`docs/perf/stage-00-weak.json`): 19 draw calls, static RAM 56.7 MB, texture 15.7 MB, p50 46.9 ms / p95 71.1 ms — **software llvmpipe CPU floor (no GPU on Moz3), not representative of 2 GB Android GPU; 60 fps device gate still to be measured on Android hardware**. | `screenshots/stage-00/{fa,en,fa_settings,en_settings}.png` (golden copy in `screenshots/golden/`) |
| 01 Shared simulation core (Rust) | | | | |
| 02 Authoritative server skeleton | | | | |
| 03 Isometric world map renderer | | | | |
| 04 City scene | | | | |
| 05 Resources & economy loop | | | | |
| 06 Commander system | | | | |
| 07 March & real-time battle | | | | |
| 08 Alliance & chat | | | | |
| 09 Slice integration & screenshot stop | | | | |
| 10 Account, governor profile, civilization choice | | | | |
| 11 Tutorial & quest chain | | | | |
| 12 Research tree | | | | |
| 13 Troop tiers & training | | | | |
| 14 Equipment & materials | | | | |
| 15 Scouting & fog exploration | | | | |
| 16 Passes & zone progression | | | | |
| 17 Alliance structures | | | | |
| 18 Rally system | | | | |
| 19 City defense & siege | | | | |
| 20 KvK season framework | | | | |
| 21 Events engine | | | | |
| 22 VIP & daily systems | | | | |
| 23 Mail & reports | | | | |
| 24 Ranking & kingdom titles | | | | |
| 25 Anti-cheat hardening | | | | |
| 26 Load & scale test | | | | |
| 27 Graphics polish pass 1 | | | | |
| 28 Audio design | | | | |
| 29 Accessibility & settings | | | | |
| 30 Android release pipeline | | | | |
| 31 PC release pipeline | | | | |
| 32 Season 2 content | | | | |
| 33 Diplomacy tools | | | | |
| 34 Trade & resource transfer | | | | |
| 35 Hero expeditions | | | | |
| 36 Arena / duel mode | | | | |
| 37 World bosses | | | | |
| 38 City skins & themes | | | | |
| 39 Localization expansion | | | | |
| 40 Moderation & safety | | | | |
| 41 Backup, restore, disaster recovery | | | | |
| 42 Observability | | | | |
| 43 Balance simulation harness | | | | |
| 44 Closed beta | | | | |
| 45 Open beta & kingdom launch | | | | |
| 46 Live-ops calendar | | | | |
| 47 Performance pass 2 | | | | |
| 48 Security audit | | | | |
| 49 Final content pack | | | | |
| 50 Release candidate | | | | |
| 51 1.0 release | | | | |
| 52 Post-launch hotfix lane | | | | |
| 53 Season 3 design | | | | |
| 54 Guild wars mode | | | | |
| 55 Naval / river warfare | | | | |
| 56 Wonder endgame | | | | |
| 57 Creator & community tools | | | | |
| 58 Long-term roadmap & handover | | | | |
