# Stage 09 — First slice screenshot stop (HARD STOP)

The first slice (stages 00–09) is frozen here for Amin's visual approval.
Stage 10+ is forbidden until Amin's explicit approval is relayed by Moz.

## Screenshot pack (real running Godot client, 1280x720, weak preset, fa RTL + en)
| Surface | fa | en |
|---|---|---|
| Royal shell | `fa.png` | `en.png` |
| Settings + creator corner | `fa_settings.png` | `en_settings.png` |
| Kingdom chronicle (Rust deterministic snapshot) | `fa_chronicle.png` | `en_chronicle.png` |
| Kingdom gate / authoritative session | `fa_gate.png` | `en_gate.png` |
| World map (full + fog overview) | `fa_map.png`, `fa_map_overview.png` | `en_map.png`, `en_map_overview.png` |
| Living royal city (snapshot) | `fa_city.png` | `en_city.png` |
| Live economy session (upgrade + production) | `fa_city_live.png` | `en_city_live.png` |
| Commanders (stars / skills / talents) | `fa_commanders.png` | `en_commanders.png` |
| Live map battle (march, clash, health bars, skill ring) | `fa_battle_map.png` | `en_battle_map.png` |
| Alliance & chat (live session) | `fa_alliance.png` | `en_alliance.png` |

## Motion evidence (animated GIFs from real client frames)
`motion/living_shell.gif`, `living_chronicle.gif`, `live_gate.gif`, `living_map.gif`,
`living_city.gif`, `living_economy.gif`, `living_commanders.gif`, `living_battle.gif`,
`living_alliance.gif`.

## Performance
Weak-tier numbers per screen and budget gates: `docs/perf/stage-09-slice-weak.md`.
Draw calls ≤ 150, RAM ≤ 600 MB, texture memory ≤ 256 MB on every screen (llvmpipe CPU floor on Moz3;
60 fps on 2 GB Android hardware remains a device gate).

## Royal art rubric self-check
- Palette: deep navy/charcoal, antique gold, crimson, stone/parchment — consistent across all surfaces.
- Original assets only: procedural SVGs, original 3D-rendered sprites/portraits, stable fonts (OFL);
  no Lilith/Rise of Kingdoms assets, names, likenesses or UI trade dress; provenance in `SOURCES.md`.
- Persian RTL and English copy first-class, human copy, no vertical letter bug; creator corner discreet.
- Motion is present on every screen (shader skies/river/torch glow, banners, smoke, guards, caravans,
  marching columns, battle rounds, embers, animated counters, hover/press easing, panel transitions).
- Known gap honestly recorded for the art pass: the graphics are stylised procedural 3D-render sprites
  (city, map, commander portraits) and still sit below the painted RoK reference fidelity; Amin's gate
  requires iterating on art only until the feel is close, then stopping again for approval.


## Art Pass 1 (2026-12-27) — painted art iteration, no new systems
Per Moz supervision (stages 00-09 frozen, art-only passes) this pack now reflects Art Pass 1:
- **Portraits**: original human Persian royal commanders painted with the in-repo 2D illustration pipeline
  (`scripts/paint_commanders.py`: layered shapes, clipped skin/light shading, eyes/brows/nose/lips/beard,
  lamellar armour, pauldrons, turban/helmet, rim light, painted citadel backdrop, Kuwahara oil filter + grain).
- **World map**: one continuous painted ground image (`world_ground.png`, domain-warped biome blending,
  soft road edges, river/foam banks, meadow flowers, mountain snow), dense painted props (`scene_atlas.png`:
  groves, palms, cypress, bushes, flowers, rocks, reeds, ruins, tents, wells, deer), larger feature sprites,
  more birds/caravans, painted-texture minimap.
- **City**: continuous painted ground (`city_ground_world.png`: cobbled plaza, glazed medallion, gardens,
  canal banks/foam, paths), 60+ painted props (flowerbeds, trees, market stalls, rugs, cargo, citizens,
  soldiers, horse, camel, lanterns, banners), walking life, floating motes and lantern glows.
- **Battle/march**: large multi-figure columns and two-rank battles (lamellar soldiers, cavalry, archers,
  barbarians, shields, spears, banners, dust, arrows, clash sparks, rotating skill rings, commander portrait
  medallions, framed dual health bars with counts and round counter).
- **HUD/UI**: gold-trimmed 9-slice royal panels/buttons, round action buttons, painted icon atlas, avatar
  medallion, top resource bar with animated/pulsing profile power/VIP, missions card, chat ticker, city
  resource icons, map minimap, FA RTL + EN parity.
- Weak-tier perf on Moz3 (llvmpipe CPU floor): every screen <=150 draw calls (shell 71, chronicle 108,
  map 102, city 141, commanders 108, alliance 45, battle 88 — see `docs/perf/art-pass-01-weak.md`),
  RAM ~72 MB, texture memory ~72 MB. Device 60 fps gate remains a 2 GB Android hardware check.
