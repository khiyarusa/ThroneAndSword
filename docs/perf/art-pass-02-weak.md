# Art Pass 2 — weak-tier performance report (Moz3, llvmpipe, 1280x720, presets weak)

| Screen | Draw calls (<=150) | Static RAM peak (<=600 MB) | Texture mem (<=256 MB) | p50 frame ms | p95 frame ms | JSON |
|---|---|---|---|---|---|---|
| Shell | 71 | 77.9 MB | 80.5 MB | 69.4 | 92.0 | `art-pass-02-shell.json` |
| World map (dense kingdom) | 91 | 77.9 MB | 80.7 MB | 93.5 | 133.3 | `art-pass-02-map.json` |
| City (dense quarters, 25+ props) | 135 | 77.9 MB | 80.7 MB | 130.2 | 144.9 | `art-pass-02-city.json` |
| Commanders (fixed layout) | 118 | 77.9 MB | 80.9 MB | 82.9 | 125.9 | `art-pass-02-cmd.json` |
| Live battle (readable formations) | 68 | 77.9 MB | 81.0 MB | 103.3 | 133.4 | `art-pass-02-battle.json` |

Raw client asset footprint: 16.23 MB (download target <=150 MB, cap 250 MB).
Honest note: frame times are software llvmpipe CPU rendering on Moz3 (no GPU); the 60 fps
Android 2 GB device gate is still pending hardware measurement. All draw calls, RAM and
texture budgets are within the hard gates.
