# Stage 09 slice — weak-tier performance summary

Profile: 1280x720, GL Compatibility, `--quality=weak`, software llvmpipe on Moz3 (no GPU).
60 fps device gate still must be measured on 2 GB Android hardware (llvmpipe CPU floor is not representative).

| Screen | Draw calls (<=150) | RAM MB (<=600) | Texture MB (<=256) | p50 ms | p95 ms |
|---|---:|---:|---:|---:|---:|
| Shell (fa) | 80 | 76.9 | 174.1 | 45.8 | 50.0 |
| Chronicle (fa) | 72 | 77.1 | 174.5 | 18.5 | 20.9 |
| Gate / session (fa) | 80 | 76.9 | 174.1 | 44.4 | 48.6 |
| World map (fa) | 123 | 77.5 | 174.6 | 38.9 | 46.7 |
| City (fa) | 139 | 77.1 | 194.9 | 33.3 | 41.7 |
| City live economy (fa) | 139 | 77.1 | 194.9 | 33.8 | 39.7 |
| Commanders (fa) | 146 | 76.9 | 174.7 | 27.5 | 29.2 |
| Map march HUD (fa) | 124 | 77.5 | 174.6 | 37.0 | 40.1 |
| Map battle active (fa) | 99 | 77.8 | 174.7 | 48.5 | 50.0 |
| Alliance & chat (fa) | 75 | 77.0 | 174.4 | 26.4 | 28.3 |

Client art/audio/font asset footprint: **139.27 MB** (raw files; initial download target <=150 MB, hard cap 250 MB).
APK/AAB export size is measured in the release pipeline (stage 30, outside the first slice).

Gate checked in CI: draw calls <=150, RAM <=600 MB, texture memory <=256 MB on every slice screen.
