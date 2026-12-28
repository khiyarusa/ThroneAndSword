# Stage 09 slice — weak-tier performance summary

Profile: 1280x720, GL Compatibility, `--quality=weak`, software llvmpipe on Moz3 (no GPU).
60 fps device gate still must be measured on 2 GB Android hardware (llvmpipe CPU floor is not representative).

| Screen | Draw calls (<=150) | RAM MB (<=600) | Texture MB (<=256) | p50 ms | p95 ms |
|---|---:|---:|---:|---:|---:|
| Shell (fa) | 80 | 76.8 | 124.9 | 43.9 | 49.9 |
| Chronicle (fa) | 72 | 77.0 | 125.4 | 16.7 | 18.1 |
| Gate / session (fa) | 80 | 76.8 | 124.9 | 44.4 | 53.6 |
| World map (fa) | 120 | 77.3 | 125.4 | 33.4 | 38.8 |
| City (fa) | 111 | 77.0 | 129.1 | 24.2 | 27.1 |
| City live economy (fa) | 112 | 77.0 | 129.1 | 25.0 | 27.8 |
| Commanders (fa) | 121 | 77.1 | 125.4 | 26.4 | 28.6 |
| Map march HUD (fa) | 120 | 77.3 | 125.4 | 34.7 | 38.4 |
| Map battle active (fa) | 100 | 84.4 | 126.4 | 131.8 | 143.4 |
| Alliance & chat (fa) | 72 | 76.8 | 125.3 | 23.0 | 25.2 |

Client art/audio/font asset footprint: **82.68 MB** (raw files; initial download target <=150 MB, hard cap 250 MB).
APK/AAB export size is measured in the release pipeline (stage 30, outside the first slice).

Gate checked in CI: draw calls <=150, RAM <=600 MB, texture memory <=256 MB on every slice screen.
