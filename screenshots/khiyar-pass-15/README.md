# Khiyar Pass 15 — last Godot/sprite pass, slice 00-09 (AGENT-SIGNAL v19)

Real running Godot 4.8 client, 1280x720, weak preset, software llvmpipe. Every image is
rendered by the client from the Khiyar graphics pack (`assets/khiyar/`, 406 PNGs incl.
`MANIFEST.md` and `MUSIC-DIRECTION.md`, copied as-is). No stage 10+ work and no replacement
art painted by the agent: missing assets stay listed under **KHIYAR ASSET REQUESTS** in
`PROGRESS.md`. HUD chrome that has no pack sprite yet (gold-ring round buttons, resource /
coords chips, stat boxes, caption pills) is drawn in code around the delivered Khiyar icons.

## What changed in this pass (AGENT-SIGNAL v19, Pass 15 — fixes in Moz's priority order)

1. **Text clipping everywhere (defect 1)** — `main_menu.gd`:
   - Combat/action buttons use `BigActionBtn` (one canvas item draws the delivered icon +
     caption, shrinking the label to fit `size.x - 14`): commander Train / Star / Active and
     the four alliance big actions can no longer clip; `_compact_button_style` pads 5 px
     vertically so labels sit inside the 9-slice red field; `_tight_button` (4,4,10,10).
   - `_compact_panel_style(border, pad_h)` gained a horizontal pad: alliance member / tech /
     help rows pass 18-20 px so text and power digits clear the 24 px 9-slice frame (the
     10 px pass-14 pad cut the first/last digit of the power number in BOTH fa and en).
   - `HudPaint._fit_text` (cached) ellipsizes any painted HUD string wider than its plate
     (map chat rows now end with "..." instead of hard-cut glyphs); the map march /
     selection panel moved up to y 484-576 so it no longer covers the 128 px chat panel,
     the bottom-right round buttons or the close X.
   - Commander talent descriptions are a `RichTextLabel` (11 px fa / 12 px en, real RTL
     direction, word-smart wrap, height 34) and fit inside the card frame; roster names /
     level chips shrink to fit; alliance treasury line / chest panel margins 16-18 px;
     equipment slot boxes 44 px (icon 30), forge buttons 200x24, `ally_send` 86x34.
2. **Commander (defect 2)** — XP bar (420x20 `HudBarArt`) sits visibly under the name
   plate; level badge is a round gold-ring medallion (`Lv 8` / `سطح ۸`), not a square;
   equipment slots carry bright delivered icons; roster stars are bright gold star
   medallions for earned stars and dark silhouettes for unearned; 5 hero lines (title,
   role, talent points, power, XP) are drawn centred by `CmdHeroInfoArt` + `HudBarArt`
   XP; the screen measures 148 draw calls (<=150 gate, down from 154) by dropping the xp
   gem, talent header icon and 3 redundant equip-row icons and hiding `cmd_particles` in
   Khiyar mode (`BigActionBtn` keeps the captions legible).
3. **Alliance (defect 3)** — member rows rebuilt RoK-style: 46 px framed portrait chip
   (`_portrait_tex` over `_hud_circle_style`), name 15 + role 13 + power 13 line, and a
   second gold `HudBarArt` power bar (10 px) under the name; self row gold. The raw
   "ally_fa" literal (the pass-14 capture registered the governor as `ally_fa` / `bat_fa`)
   is gone: `capture_screenshots.sh` now uses real governor names Darian (en) / Ardeshir (fa)
   with a fresh authoritative server per language, so the FA chat preview and map HUD read
   "Ardeshir: ..." and the FA roster holds no cross-language names. Chat bar is 44 px
   portrait + two live preview lines (12 px, ellipsized) + Kingdom/Alliance chips + input +
   86x34 Send, clear of the four 118x64 big action buttons; treasury/chest line and bar
   spacing fixed.
4. **World map (defect 4)** — `world_map_view.gd`, `scripts/gen_territory_overlay.py`,
   `scripts/gen_world_ground.py`:
   - Alliance borders are now continuous red/blue bands: `gen_territory_overlay.py` stamps
     the hi-res `border_red_thin.png` / `border_blue_thin.png` sheared along the iso edge
     of every frontier run, with upright flags (`alliance_plaque_small` x5), thin corner
     pieces (6), stone/torch posts (51), and three gold-bead loops
     (`border_gold_dotted_thin`) around the minor realms; owned = 477 tiles; fills
     strengthened (`sample*tint*0.78 + alliance colour*0.22`, alpha 0.16 + 0.05 grain).
   - City nameplates are compact RoK tags: 0.90 dark body, alliance-colour frame + left
     pip (gold frame for the Royal city), name 11-15 px + `tag · level` sub-line, no
     ornate plate (`kplate=false`).
   - Terrain: regenerated 3072x1574 `world_ground.png` with calmer tile variation (no
     patchwork quilt), organic meandering thin roads, depth-graded water; the
     `road_segment` slab stamping in `_draw_khiyar_ring_scenery` is removed.
   - Water: depth-gradient water plus living `river_boat_waves` shimmer sprites (up to 8
     at lod 0 / 4 otherwise) that pulse, drift and fade over the glint positions.
5. **City (defect 5)** — `city_view.gd` + `main_menu.gd`: core building labels are compact
   16 px plates at 12 px text with a gold `r = 7.8` level badge circle and anti-overlap
   stacking (dy 0/18/36/54/72); district name captions are retired so the map reads RoK
   clean; HUD right column starts at y 176 under the minimap expand button (y 132-164, was
   overlapping the minimap/coords chip); big-button captions sit at 0.56 radius with a
   caption pill so they clear the gold ring.
6. **HUD mirror consistency (defect 6)** — one RTL rule (`_is_rtl()`): portrait + minimap
   + resource cells mirror to the right, chat panel to the bottom-right, round button
   columns and bottom big buttons mirror to the left in fa; verified at 1280x720 in both
   languages with nothing clipped or overlapping (fa_map, fa_city, fa_commanders,
   fa_alliance, fa_battle_map).
7. **Systems honesty (defect 7)** — unchanged and not claimed done: diplomacy display-only
   (no server treaty/pact intents), no rally window, no siege/wall-breaking, equipment
   model 3 forgeable slots (6-slot row shows 3 live + 3 veiled), talent/VIP depth below
   RoK, one interactive home city, world 40x40. Parity checklist in `PROGRESS.md`.
8. **Animation + original music** — map shimmer, HUD pulses, big-button captions, roster
   cards and alliance rows animate as before; 10 motion GIFs regenerated in `motion/`.
   Original soundtrack unchanged from pass 11 (15 WAVs via `scripts/gen_music.py`,
   `audio_director.gd`, evidence `docs/audio-evidence-pass-11.md`).

## Verification (local, this pass)
- `SHELL_TEST_PASS`; locale parity 568 keys (no locale keys added this pass).
- Playtests 02 / 05 / 06 / 07 / 08 / 09 + parity: PASS.
- Golden verify: 22/22 `mean_diff 0.000` after refreshing `screenshots/golden/`.
- Weak perf (`docs/perf/stage-09-slice-weak.md`): draws 75-148 (<=150) — shell 93,
  chronicle 75, gate 93, map 117, city 96, live 96, commanders 148, march 117, battle 126,
  alliance 93; RAM 81.3-83.7 MB (<=800), texture 245.6-246.7 MB (<=256),
  assets 118.60 MB (<=500); llvmpipe CPU floor honest, Android 60 fps device gate pending.
- Evidence: `screenshots/stage-00..09/`, `screenshots/golden/`, `screenshots/khiyar-pass-15/`
  (26 PNGs + 10 GIFs), `docs/perf/`, `docs/16-art-pipeline.md` pass-15 section, `PROGRESS.md`
  Checkpoint 18 + Pass 15 parity checklist.
