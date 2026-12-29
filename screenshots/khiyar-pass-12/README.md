# Khiyar Pass 12 — fix dryness, slice 00-09 (AGENT-SIGNAL v13)

Real running Godot 4.8 client, 1280x720, weak preset, software llvmpipe. Every image is
rendered by the client from the Khiyar graphics pack (`assets/khiyar/`, 374 PNGs incl.
`MANIFEST.md` and `MUSIC-DIRECTION.md`, copied as-is). No stage 10+ work and no replacement
art painted by the agent: missing assets stay listed under **KHIYAR ASSET REQUESTS** in
`PROGRESS.md`.

## Khiyar pass 12 pack integrated (AGENT-SIGNAL v13, pack commit `bd11cce`, 32 assets, all as-is)

- `border_continuous`: `border_red_continuous`, `border_blue_continuous`, `border_red_corner`,
  `border_blue_corner`, `border_gate_flag`, `border_watchtower`, `border_stone_emblem`,
  `border_torches`
- `march_battle_readable`: `commander_solid_crimson`, `commander_solid_turquoise`,
  `column_cavalry_ordered`, `column_archers_ordered`, `column_infantry_ordered`,
  `fx_smoke_light`, `fx_march_dust_light`, `fx_sword_clash`
- `alliance_panel`: `alliance_hall_large`, `alliance_flag_emblem`, `alliance_member_frame`,
  `alliance_rank_badge`, `alliance_chest`, `alliance_territory_map`, `diplomacy_shield`,
  `alliance_festival_banner`
- `city_map_alive2`: `city_name_plate_tiny`, `city_street_crowd`, `city_garden_trees`,
  `farm_outside_wall`, `road_caravan_outside`, `commander_card_full`, `menu_bg_calm`,
  `menu_corner_gold`

## What changed in this pass (AGENT-SIGNAL v13, Pass 12)

1. **Battle** (`world_map_view.gd`): the dark burnt-earth slab is gone; the battle stands on
   the living terrain with light transparent `fx_smoke_light`, `fx_march_dust_light` and
   `fx_sword_clash` only; dense facing armies, large commander at the front, HP bars attached
   to both lines (`159 / 165`, `71 / 85` in `fa/en_battle_map.png`).
2. **March** (`world_map_view.gd`): solid opaque mounted commander (`commander_solid_crimson` /
   `commander_solid_turquoise`) large at the head, ordered columns behind by type
   (`column_cavalry_ordered`, `column_archers_ordered`, `column_infantry_ordered`), banner and
   light dust (`fx_march_dust_light`). New `march` motion mode + `fa/en_march_city.png` /
   `fa/en_march_mid.png` captures in this folder.
3. **Alliance territory** (`scripts/gen_territory_overlay.py`, `world_map_view.gd`): the
   pass-10 dotted bead line is retired. Every real frontier run is lined with the delivered
   continuous walls — `border_red_continuous` (Lions) and `border_blue_continuous` (Eagles) at
   1.45-tile spacing, smaller realms a sparse dimmer picket — plus `border_red_corner` /
   `border_blue_corner` turn caps, `border_gate_flag` where a road crosses the frontier,
   `border_watchtower` / `border_torches` / `border_stone_emblem` along the line, the thinned
   `border_flags_row`, the capital `border_alliance_plaque` and the `alliance_border_red` /
   `alliance_border_blue` ground seals. Ground fill stays the subtle heraldic tint (~0.10
   alpha), nameplates stay small, minimap stays bright. Territory law (bonus inside, no outside
   attacks, no outsider flags) is the live rule shown in the map header.
4. **City** (`city_view.gd`): `city_name_plate_tiny` dwarf nameplates so labels never overlap;
   the life list gains `city_street_crowd`, `city_garden_trees` (living streets and gardens
   inside the wall) and `farm_outside_wall`, `road_caravan_outside` (life outside the wall —
   no empty grass).
5. **Commander screen** (`main_menu.gd`): `CmdHeroArt` paints the delivered
   `commander_card_full` (card body cropped to its 74.1% panel, aspect-fit, breathing tint)
   behind the hero column; name 28 px, points/level/power 17-19 px; `CmdRosterCard` brighter;
   complete equipment row kept.
6. **Alliance panel** (`main_menu.gd`): `AllyCrestArt` composes `alliance_member_frame` +
   `alliance_flag_emblem`; `alliance_hall_large` paints the chat stage; member rows carry
   role-tinted `alliance_rank_badge`; treasury `alliance_chest`, territory
   `alliance_territory_map` with short law line, new diplomacy block with `diplomacy_shield`
   (lists the other realms from the snapshot), `alliance_festival_banner` on the tab row. The
   members list sits in a bounded scroll stage so the whole panel fits 1280x720 — no dark empty
   bottom.
7. **Calm royal menu + settings** (`main_menu.gd`): `MenuCalmArt` draws `menu_bg_calm` (rows
   cropped 0.217..0.758, centered, breathing alpha) under the menu column and `menu_corner_gold`
   frame corners; settings gets the same gold corner ornaments on the screen corners plus the
   `royal_living.gdshader` background, so every screen has continuous background motion.
   Original music/sound (15 WAVs, `scripts/gen_music.py`, `audio_director.gd`, Music/Sound
   toggle + live state line in settings) is unchanged from pass 11:
   `docs/audio-evidence-pass-11.md`.
8. **Honest partials**: the diplomacy panel is display-only (the server has no treaty/pact
   system yet); `alliance_territory_map` / `alliance_chest` / `alliance_festival_banner` are UI
   art over real snapshot data; territory law enforcement itself is pass-11's existing rule.

## Verification (local, this pass)

- `SHELL_TEST_PASS`; locale parity 558 keys; Rust 45 shared + 20 server tests green, clippy
  `-D warnings` + `cargo fmt --check`; golden verify 22/22 `mean_diff 0.000`.
- Weak perf (`docs/perf/stage-09-slice-weak.md`): draws shell 93, chronicle 75, gate 93,
  map 133, city 134, city live 134, commanders 150, map march 135, battle 125, alliance 85
  (all <= 150); RAM 79.2-81.1 MB (<= 800); texture 233.9-234.8 MB (<= 256); client assets
  111.47 MB (raw files; size budget <= 500 MB).
- Motion GIFs (10): shell, chronicle, gate, map, march, city, economy, commanders, battle,
  alliance — in `motion/` and `screenshots/stage-02..08/motion/`.
