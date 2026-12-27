# Art Pass 1 — weak-tier performance summary

Profile: 1280x720, GL Compatibility, `--quality=weak`, software llvmpipe on Moz3 (no GPU on server).
Draw-call / RAM / texture gates are hard CI conditions; the 60 fps on 2 GB Android device gate still
needs Android hardware measurement (llvmpipe CPU floor is not representative of mobile GPU).

| Screen (fa) | Draw calls (<=150) | RAM MB (<=600) | Texture MB (<=256) | p50 ms | p95 ms | Evidence file |
|---|---:|---:|---:|---:|---:|---|
| Royal shell + HUD | 71 | 72.4 | 72.0 | 66.9 | 98.8 | `art-pass-01-shell.json` |
| Chronicle | 108 | 72.6 | 72.5 | 98.4 | 132.2 | `art-pass-01-sim.json` |
| World map (painted ground + props + minimap) | 102 | 72.5 | 72.2 | 92.8 | 133.5 | `art-pass-01-map.json` |
| City (painted ground + 60+ props) | 141 | 72.5 | 72.3 | 122.8 | 142.5 | `art-pass-01-city.json` |
| Commanders (painted portraits) | 108 | 72.6 | 72.5 | 79.1 | 115.7 | `art-pass-01-cmd.json` |
| Alliance & chat | 45 | 72.3 | 72.3 | 70.3 | 102.9 | `art-pass-01-ally.json` |
| Live map battle (marching + battle) | 88 | 73.0 | 72.4 | 92.6 | 143.2 | `art-pass-01-battle.json` |

Client raw asset footprint: **15.42 MB** (was 5.22 MB before Art Pass 1; initial download target <=150 MB, hard cap 250 MB).
APK/AAB export size is measured in the release pipeline (outside first-slice scope; still well within the 150 MB target).

Batching / lightness measures in Art Pass 1:
- Map/city: one continuous painted ground texture replaces per-tile terrain draws; rendered sprites + painted
  props are merged into one `scene_atlas.png` per scene (`scripts/pack_scene_atlases.py`); minimap is one baked
  texture + vector overlays instead of hundreds of primitive draws.
- UI: all painted HUD icons share one `icons_atlas.png` via AtlasTexture regions; gold-trimmed panels/buttons
  are 9-slice textures; main-menu shell nodes and HUD are hidden while an opaque overlay is open.
- Weak tier keeps full living motion (shader sky/clouds, flames, banners, caravans, walkers, soldiers, dust,
  sparks, skill rings, HUD pulses); particle pools remain capped (28 shell dust, 18 commander embers).
