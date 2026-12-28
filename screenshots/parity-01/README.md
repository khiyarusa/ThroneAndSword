# Parity Pass 01 — main systems evidence (fa/en, real server + real client)

All captures are real 1280x720 frames from the running Godot 4.8 client talking to
the authoritative Rust server (`tns-server serve --tick-ms=8`) with a persisted
SQLite database. One governor (`parity_demo`) completed the full automated parity
playtest once, then the same persisted state was captured in Persian (RTL) and
English (LTR).

## Automated proof

`scripts/playtest_parity.sh` prints `PARITY_LIVE_PLAYTEST_PASS` (real TCP intents +
authoritative snapshots):

```
PARITY_LIVE_PLAYTEST_DETAIL tick=... vip_lv=1 vip_pts=450 flags=3 reports=1 notifications=20 treasury=260->210
PARITY_LIVE_PLAYTEST_PASS
```

It exercises, end-to-end through the real protocol:
- city building placement (valid + rejected invalid/overlap) and single build
  queue with timers (keep upgrade running, farm queued, busy error, both complete);
- troop training queue (order paid, timed, completed into garrison);
- gathering march to resource node 1 (travel -> gather -> depletion -> return ->
  capped delivery + notification);
- commander equipment forge (tier + real attack stat increase) and commander XP;
- real-time battle vs barbarian camp 1 (march -> rounds -> victory -> loot ->
  battle report);
- 7 authoritative quests (claim, double-claim rejected, rewards + VIP points),
  3 timed world events (claim after end, double-claim rejected);
- VIP progression (honor points from quests/battle/event -> tier 1 with real
  production/build/march/gather bonuses);
- alliance join, donation to merit treasury, alliance tech upgrade, helping an
  NPC request, NPC auto-help on the player's own request, territory flag planting
  (valid, too-far rejected), kingdom chat;
- rankings (governors + alliances) and notification feed in the snapshot.

## Screenshots (20 × fa/en)

| File | Surface |
|---|---|
| `fa_court_quests.png`, `en_court_quests.png` | Royal Court: 7 authoritative quests, progress, claimed state |
| `fa_court_events.png`, `en_court_events.png` | Timed world events with effects + rewards |
| `fa_court_rankings.png`, `en_court_rankings.png` | Governor + alliance rankings from snapshot |
| `fa_court_reports.png`, `en_court_reports.png` | Battle report history (victory, rounds, losses, loot) |
| `fa_court_notifications.png`, `en_court_notifications.png` | Notification center |
| `fa_court_vip.png`, `en_court_vip.png` | VIP tier, points, next threshold, real privileges |
| `fa_city_barracks.png`, `en_city_barracks.png` | City with build queue + Barracks training controls/queue |
| `fa_map_node.png`, `en_map_node.png` | Map with gather resource node selected, depletion ring, gather march button, dynamic player city plate with alliance tag, alliance flags |
| `fa_alliance_mgmt.png`, `en_alliance_mgmt.png` | Alliance management: merit treasury, 4 techs, help requests, territory flags |
| `fa_commanders_equip.png`, `en_commanders_equip.png` | Commanders with 3 equipment slots, tiers and forge costs |

## Known honest gaps (see PROGRESS parity table)

- Other real players' cities are not yet drawn live on the shared map (own city
  plate + alliance flags + 19 NPC governor cities with tags/territory overlay are).
- Alliance territory borders still use the authored region overlay plus live
  flags; there is no tile-level conquest border recomputation or diplomacy.
- Commander roster/talent tree is compact (4 commanders, 4 talents, 3 equipment
  slots) though all systems have real authoritative effects.
- Art style overhaul (Art Pass 5) is a major step to royal/lush/saturated 3D, but
  final approval is Amin's alone; this pack is evidence, not an approval claim.
