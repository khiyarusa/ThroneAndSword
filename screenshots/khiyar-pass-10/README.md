# Khiyar Pass 10 — art + systems iteration evidence pack (stages 00-09 frozen)

Real running Godot 4.8 client, 1280x720, weak preset, software llvmpipe. Every image is
rendered by the client from the Khiyar graphics pack (`assets/khiyar/`, 318 files incl.
MANIFEST.md, copied as-is). No stage 10+ work and no replacement art painted by the agent:
missing assets stay listed under **KHIYAR ASSET REQUESTS** in `PROGRESS.md`.

## Khiyar pass 10 pack integrated (AGENT-SIGNAL v10, commit `a33f63a`)

New delivered pieces wired this pass (all as-is, no repaint):

- battle / panel: `hp_bar_green`, `hp_bar_red`, `skill_pip_large`, `equipment_row_large`,
  `commander_list_card`, `portrait_frame_gold`
- march commanders: `commander_march_full_5..8` (two mounted commander rows per sheet,
  split by `prepare_khiyar.py` into `commander_march_full_archer/engineer/naval/sword`)
- city life (outside the walls): `citizen_walk`, `guard_patrol`, `worker_cart`,
  `camel_caravan`, `horse_cart`, `woman_water_jar`, `child_dog`, `fishing_boat`
- map: `border_dotted_gold` (loop + sword-card split), `city_name_plate_small` (crown
  plate split `city_plate_khiyar`), 8 `seamless_*` tileable ground variants (blended into
  `world_ground.png` at tile scale)
- extra: derived `road_segment_flip` (mirrored side-gate road), `border_dotted_gold_loop`,
  `commander_list_card_single`

## What changed in this pass (AGENT-SIGNAL v10, Pass 10)

1. **Battle — dense facing armies, attached HP bars, large pips** (`world_map_view.gd`):
   two dense facing armies (front melee rank + cavalry + archers + siege), mounted
   commander large at the front of his own line, delivered `hp_bar_green/hp_bar_red`
   frames attached above each army with numeric totals, large `skill_pip_large` round pips
   and the round caption/skill pill sitting in the gap between the bars, soft scorched
   earth field with warm glow pools (no pale washed page, no hard-edged patches), selection
   ring suppressed under the battle cover (`_under_cover`), patrols kept off the field.
2. **March — ordered rows, large mounted commander, dust** (`world_map_view.gd`):
   `_draw_khiyar_marches` builds a packed column along the march axis: cavalry 76u,
   archers next, then infantry, spearmen and siege last (file step 0.92 x unit width, arm
   gap 0.38, slight two-squad lateral stagger 0.34), each arm tinted (cavalry warm, archers
   cool, siege bronze); the mounted `commander_march_full_*` rider (112*mu wide, ~215 px
   tall — large but proportional to the 0.72 squad blocks) rides at the head of the column,
   carrying his own banner; rolling `fx_march_dust` behind the last rank; cover rect keeps
   city name plates off the column.
3. **Map / territory — dotted gold border, small crown plates, seamless ground, bright
   minimap** (`gen_territory_overlay.py`, `gen_world_ground.py`, `world_map_view.gd`,
   `minimap.gd`): the pass-08 ribbon is gone; every frontier run is baked as an anti-aliased
   dotted-gold bead line (spacing 6.4 px, bead r 0.92/0.60/0.25, larger gem every 7th) on
   transparent atlas pixels, capital `border_dotted_gold_loop` drawn on the ground under the
   city, flags thinned to >=5 tiles apart (36); `world_ground.png` blends the delivered
   `seamless_*` diamonds (mirrored repeat + 4.5% inset, colour-matched to the mean) into
   water/grass/beach/dry/mountain so the ground is continuous with no tile seams; map cities
   use the delivered `city_plate_khiyar` crown plate (smaller, non-overlapping, name + tag +
   level) with a raised crown collision box; minimap drawn 1.15x brighter inside the same
   frame with a warm glow behind it.
4. **City — full walled interior + life outside the walls** (`prepare_khiyar.py`,
   `city_view.gd`): 6 painted crop-row field plots replace the empty outer apron (bright
   green/gold furrow rows, superellipse mask), both gate roads extended (`road_segment` +
   `road_segment_flip`), the 12 detached islet vignettes removed, 14 outside-wall walkers
   drawn from the delivered set (citizens, guards, carts, camel caravan, water carrier,
   child+dog, fishing boat) along road/field/canal polyline routes with shadow + flip, outer
   tree/palm belt extended to fill the ring.
5. **Commander panel — delivered card roster, gold-framed portrait, equipment strip, no
   clipping** (`main_menu.gd`): hero portrait seated in `portrait_frame_gold` (264x290 frame
   node, holder 159x186 at the opening, opaque matte behind), roster rewritten as a 2-column
   grid of `Button` + `CmdRosterCard` (delivered `commander_list_card_single` art, portrait
   cover-cropped into the slot, name 11-17 px, level/rarity, earned stars lit over the
   card's gems); detail column: attributes (13 px stat cells), Training/Train + Star
   ascension buttons, skills 2x2 with inline `CmdPipsRow` (`skill_pip_large` orbs), talents
   4 across with 13/12 px text, equipment band = `equipment_row_large` strip beside three
   unclipped rows (26 px icon + 14 px label + 206x24 button); detail panel uses a tighter
   `_cmd_detail_style()` content padding so all bands fit 720p without scrolling
   (confirmed by measurement: detail min 543x614 vs viewport 576x614).
6. **Systems deeper** (`shared/src/sim.rs`, `sim_tests.rs`, `main_menu.gd`, locales):
   - **Royal Market (`TradeResource`)**: server-authoritative resource exchange with
     worth table (food/wood 1, stone 2, gold 4), fee 15% discounted 1%/VIP tier down to 5%
     min, quota 12 orders per 300-tick rollover window, cap check before spend, VIP
     snapshot `trade` view; Court gains a 7th tab (`Trade`) with live sell/buy rows.
   - **Alliance rally (`StartRally`/`JoinRally`/`LaunchRally`)**: one open rally per
     alliance against a live camp, 90-tick join window; members pledge troops (escrowed
     from their garrison at join), the leader launches (or the tick auto-launches at
     expiry), the pooled march carries `rally_shares`, and battle survivors return to each
     pledger proportionally (per-arm `share * survivors / start`, rounding to the leader).
   - **VIP effects**: the market fee discount above; `VipView` already carried
     production/build/march/gather bonuses, now the trade view exposes the discounted fee.
   - **Placement**: `PlaceBuilding` grid/overlap validation unchanged (server-side done).
7. **UI perf fix-first in the same pass**: the new roster cards pushed Commanders to 190
   draw calls (>150). Fixed without weakening: `CmdPipsRow` draws the delivered
   `skill_pip_large` orb (1 atlas quad per pip instead of 3 primitive circles) and
   `CmdRosterCard` draws only the earned stars as sprites (unearned gems stay as painted on
   the delivered card art); Commanders measured 147 (<=150) after the fix.

## Verification (local, this pass)

- `SHELL_TEST_PASS` (7 court tabs + trade rows), locale parity 533 keys, Rust 44 shared +
  20 server tests green, clippy `-D warnings` + `cargo fmt --check`, playtests
  02/05/06/07/08/09 + parity PASS (`PARITY_LIVE_PLAYTEST_PASS`), golden verify 22/22
  `mean_diff 0.000`, capture_parity 22 fa/en screenshots.
- Weak perf (`docs/perf/stage-09-slice-weak.md`): draws shell 80, chronicle 72, gate 80,
  map 129, city 131, city live 130, commanders 147, map march 127, battle 128, alliance 75
  (all <= 150); RAM 77.1-78.3 MB (<= 600); texture 215.0-215.9 MB (<= 256); client assets
  90.47 MB (<= 150 target, cap 250).
