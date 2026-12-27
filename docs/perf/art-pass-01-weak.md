# Art Pass 1 — weak-tier performance summary

Profile: 1280x720, GL Compatibility, `--quality=weak`, software llvmpipe on Moz3 (no GPU on server).
Draw-call / RAM / texture gates are hard CI conditions; the 60 fps on 2 GB Android device gate still
needs Android hardware measurement (llvmpipe CPU floor is not representative of mobile GPU).

| Screen (fa) | Draw calls (<=150) | RAM MB (<=600) | Texture MB (<=256) | p50 ms | p95 ms | Evidence file |
|---|---:|---:|---:|---:|---:|---|
| Royal shell + HUD | 71 | 72.4 | 80.0 | 66.7 | 97.8 | `art-pass-01-shell.json` |
| Chronicle | 108 | 72.6 | 80.5 | 91.7 | 113.1 | `art-pass-01-sim.json` |
| World map (painted ground + props + minimap) | 100 | 72.5 | 80.2 | 75.4 | 106.8 | `art-pass-01-map.json` |
| City (painted ground + 60+ props) | 142 | 72.5 | 80.3 | 102.8 | 140.4 | `art-pass-01-city.json` |
| Commanders (painted portraits) | 110 | 72.6 | 80.5 | 69.6 | 106.5 | `art-pass-01-cmd.json` |
| Alliance & chat | 45 | 72.3 | 80.3 | 50.0 | 71.7 | `art-pass-01-ally.json` |
| Live map battle (marching + battle) | 91 | 72.8 | 80.4 | 92.3 | 101.2 | `art-pass-01-battle.json` |

Client raw asset footprint: **16.18 MB** (initial download target <=150 MB, hard cap 250 MB).
APK/AAB export size is measured in the release pipeline (stage 30, outside the first slice).

Batching / lightness measures in Art Pass 1:
- Map/city: one continuous painted ground texture replaces per-tile terrain draws; rendered sprites + painted
  props are merged into one `scene_atlas.png` per scene (`scripts/pack_scene_atlases.py`); minimap is one baked
  texture + vector overlays instead of hundreds of primitive draws.
- Battle/march: `scripts/gen_battle_sprites.py` paints all soldiers, banners and FX into one `battle_atlas.png`;
  `world_map_view.gd` draws every battle/march element as batched atlas regions (was ~480 raw primitive draws
  before batching, now ~91 total draw calls with an active battle and full motion).
- UI: all painted HUD icons share one `icons_atlas.png` via AtlasTexture regions; gold-trimmed panels/buttons
  are 9-slice textures; main-menu shell nodes and HUD are hidden while an opaque overlay is open.
- Weak tier keeps full living motion (shader sky/clouds, flames, banners, caravans, walkers, soldiers, dust,
  sparks, skill rings, HUD pulses); particle pools remain capped (28 shell dust, 18 commander embers).
