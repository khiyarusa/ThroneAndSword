# Art Pass 2 — evidence pack (art/presentation iteration, slice NOT approved)

Real running Godot client, 1280x720, weak preset, Moz3. No stage 10+ work.
Continues the Art Pass 2 WIP preserved from the interrupted session.

## What changed (fa RTL + en screenshots)
- **World map** (`fa_map.png`, `en_map.png`, `fa_map_overview.png`, `en_map_overview.png`):
  authoritative kingdom expanded with 11 named governor cities + alliance tags, 22 extra resource
  nodes / villages / watchtowers / oases, connecting roads and caravans, denser forests/flowers/
  rocks/wildlife, city name plates, and a real painted minimap (340x348: terrain relief, forests,
  water glints, roads, governor cities, camps, resource icons, fog dimming instead of black box).
- **City** (`fa_city.png`, `en_city.png`, `fa_city_live.png`, `en_city_live.png`): fuller quarters
  (houses, market, palm groves, gate towers), 25+ extra props (citizens, soldiers, market stalls,
  rugs, cargo, cart, well, lanterns, banners), and de-overlapped gold-trimmed name plates drawn
  above every sprite/life layer so no label is clipped or covered.
- **Commanders** (`fa_commanders.png`, `en_commanders.png`): painted portrait column/detail layout
  fixed so the attributes, training/ascension actions, skills and talents fit inside the screen
  with no clipping or horizontal overflow (panel width 1280, all buttons readable).
- **Live battle** (`fa_battle_map.png`, `en_battle_map.png`): large painted two-rank formations
  with commander medallion and clean framed battle plate (round header + dual health bars/counts);
  capture path made deterministic and language-safe (fa clears camp 1, en falls back to next open
  camp; server tick/capture wait tuned).
- **Living motion**: refreshed motion GIFs in `motion/` (map life, city life/economy, commanders,
  live battle; full 9-GIF slice set copied from stage pack).
- **Weak perf** (`docs/perf/art-pass-02-weak.md`): shell 71, map 91, city 135, commanders 118,
  battle 68 draw calls; RAM ~78 MB; textures ~81 MB; raw assets 16.23 MB — all within hard gates.

## Status
Still NOT close enough to Amin's reference screenshots per Moz review; slice NOT approved.
Next passes continue closing graphic density/liveliness and the systemic parity checklist in PROGRESS.
