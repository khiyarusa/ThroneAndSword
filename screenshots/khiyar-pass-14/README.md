# Khiyar Pass 14 — exact Rise of Kingdoms rebuild, slice 00-09 (AGENT-SIGNAL v17/v18)

Real running Godot 4.8 client, 1280x720, weak preset, software llvmpipe. Every image is
rendered by the client from the Khiyar graphics pack (`assets/khiyar/`, 406 PNGs incl.
`MANIFEST.md` and `MUSIC-DIRECTION.md`, copied as-is). No stage 10+ work and no replacement
art painted by the agent: missing assets stay listed under **KHIYAR ASSET REQUESTS** in
`PROGRESS.md`. HUD chrome that has no pack sprite yet (gold-ring round buttons, resource /
coords chips, stat boxes) is drawn in code around the delivered Khiyar icons.

## What changed in this pass (AGENT-SIGNAL v18 re-issuing v17, Pass 14 — engine-decision pass)

The four target screens were rebuilt to the exact composition of Khiyar's reference images
and `assets/khiyar/LAYOUT-SPEC.md` (1920x1080 positions/sizes scaled to 1280x720):

1. **City HUD exactly like `screen_city_hud_exact`** (`main_menu.gd`): top-left circular
   governor portrait (`avatar_frame` crown ring + face + red gem) with name 15 / power 17
   (`skill_sword`) / VIP 13 (`crown_glowing`); top-centre five equal 112x30 resource cells
   (food/wood/stone/gold/gem, atlas icon + live value + green plus); top-right framed
   painted minimap (138x96 `minimap_painted` + roaming ping) with live coords chip and round
   expand button (`world_map_icon`); left column five 48 px round buttons (settings,
   rankings+dot, commanders, skill book, events) and right column five (events+dot, reports,
   alliance+dot, mail+dot, trade); bottom-left 428x36 chat bar with live preview;
   bottom-right 84 px big City toggle (`city_medium` + caption + dot) + 62 px map + 46 px
   army; bottom-centre stays clear scene — the building panel appears only after a building
   is picked. `fa_city.png`, `en_city.png`, `fa_city_live.png`, `en_city_live.png`.
2. **World map HUD exactly like `screen_world_map_exact`**: same portrait block and five
   cells (gold/food/wood/stone/gem); top-right live minimap inside the paint frame + coords
   chip (`X: … Y: …` from the hovered tile) + compass-centre / ± zoom round buttons; left
   column five 48 px round buttons (quests+dot, commanders, trade, reports, alliance) and
   right column six (events+dot, rankings+dot, alliance, mail, lute, settings); bottom-left
   336x128 chat panel with four live rows + input row; bottom-right 84 px big City toggle +
   army + orders + round close; selection/march panel only while a target is picked. Living
   iso terrain, thin red/blue ground borders with rules, cities + alliance tags, ordered
   march (commander front, troops by type) and battle HP bars carry over from pass 13.
   `fa_map.png`, `en_map.png`, `fa_map_overview.png`, `en_map_overview.png`,
   `fa_battle_map.png`, `en_battle_map.png`, `fa_march_city.png`, `en_march_city.png`,
   `fa_march_mid.png`, `en_march_mid.png`.
3. **Commander exactly like `screen_commander_exact`**: left hero card 296x556 — single
   `portrait_frame_clean` 280x352 over a dark mat, painted `star_row` (170 px) over the
   portrait foot, title 11 / talent points 12 / XP line 12; top-centre round level badge
   (number 26), 430x42 name plate (22), `HudBarArt` XP bar 420x20 + `commander_star` gem;
   centre four equal 236 px skill cards (60 px icon, name 12, level 13, pips, tight button)
   over big 58 px action buttons (red Train / blue Star ascension / green Active) + cost
   lines; right 420 px 2x2 talent panel over the 420x196 equipment panel (six 54 px square
   slots in a row: 3 live forgeable slots lit + 3 veiled presentation slots; three forge
   rows); bottom 912x138 roster strip (8 bright cards, `Lv N`, <=3 stars); help `?` and
   close `✕` round buttons top-right. `fa_commanders.png`, `en_commanders.png`.
4. **Alliance exactly like `screen_alliance_exact`**: top row of six equal 46 px section
   tabs (Members / Technology / Help / Territory / Diplomacy / Chat, delivered icons,
   active tab gold) + round close `✕`; left 304 px panel (`AllyCrestArt` 268x194, name 21,
   tag 13, leader 12, three live stat boxes members/power/flags, hint, create row or
   join/leave); centre expand panel with page title + active page (member rows 52 px with
   rank badge 30 / name 15 / role 14 / power 14; tech 4 rows + Donate; help rows + Help;
   territory & flags + Plant flag; diplomacy; chat log with bright backdrop); right 398 px
   panel: painted `alliance_territory_map` over the treasury chest panel (`alliance_chest`,
   live treasury/contribution, 4 item slots + `reward_chest`, `HudBarArt` treasury bar,
   Donate); bottom: status line + chat bar (44 px portrait, two live preview lines,
   Kingdom/Alliance chips, input, Send) + four 118x64 big action buttons (Help / Donate /
   Tech / Plant flag). `fa_alliance.png`, `en_alliance.png`.
5. **Shared HUD kit + draw-budget pass**: `HudPaint` paints a whole HUD in ONE canvas item
   (rect fills -> disc/ring masks -> face -> Khiyar atlas sprites -> overlays -> text); the
   painted HUD costs ~9 draw calls instead of ~90 styled nodes, so city is 114 draws and
   map/march 103 (both below pass 13) while adding the full RoK HUD.
6. **Animation + original music**: every HUD round button, big toggle, portrait ring and
   minimap ping pulses in `_animate_motion`; `CropSprite` bright panels breathe; buttons use
   `_wire_button_motion`; 10 motion GIFs regenerated in `motion/`. Original soundtrack/sound
   (15 WAVs synthesised by `scripts/gen_music.py`, played by `audio_director.gd`) is
   unchanged from pass 11 — evidence in `docs/audio-evidence-pass-11.md`.
7. **Honest partials**: systems unchanged this pass — diplomacy is display-only (no server
   treaty/pact intents), no rally window or wall-breaking siege, equipment server model has
   3 forgeable slots (6-slot row shows 3 live + 3 veiled), talent depth shallower than RoK,
   VIP 10 tiers without paid packs, one interactive home city, world 40x40 with 19 governor
   cities. Missing pack chrome (round-button art, hero-slot gear icons, per-member portraits)
   is listed in KHIYAR ASSET REQUESTS.

## Verification (local, this pass)
- `SHELL_TEST_PASS`; locale parity 568 keys (10 new `ally.tab.*` / `ally.act.*` keys in en + fa).
- Playtests 02 / 05 / 06 / 07 / 08 / 09 + parity: PASS.
- Golden verify: 22/22 `mean_diff 0.000` after refreshing `screenshots/golden/`.
- Weak perf (`docs/perf/stage-09-slice-weak.md`): draws 75–148 (<=150) — shell 93,
  chronicle 75, gate 93, map 103, city 113-114, commanders 148, march 102, battle 126,
  alliance 91; RAM 81.3–83.5 MB (<=800), texture 245.6–246.7 MB (<=256),
  assets 118.39 MB (<=500); llvmpipe CPU floor honest, Android 60 fps device gate pending.
- Evidence: `screenshots/stage-00..09/`, `screenshots/golden/`, `screenshots/khiyar-pass-14/`
  (26 PNGs + 10 GIFs), `docs/perf/`, `docs/16-art-pipeline.md` pass-14 section, `PROGRESS.md`
  Checkpoint 17 + Pass 14 parity checklist.
