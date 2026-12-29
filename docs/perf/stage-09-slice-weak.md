# Stage 09 slice — weak-tier performance summary

Profile: 1280x720, GL Compatibility, `--quality=weak`, software llvmpipe on Moz3 (no GPU).
60 fps device gate still must be measured on 2 GB Android hardware (llvmpipe CPU floor is not representative).

| Screen | Draw calls (<=150) | RAM MB (<=600) | Texture MB (<=256) | p50 ms | p95 ms |
|---|---:|---:|---:|---:|---:|
| Shell (fa) | 80 | 77.3 | 215.9 | 44.6 | 54.2 |
| Chronicle (fa) | 72 | 77.5 | 216.4 | 18.5 | 21.8 |
| Gate / session (fa) | 80 | 77.3 | 215.9 | 46.7 | 56.3 |
| World map (fa) | 138 | 77.9 | 216.5 | 43.8 | 53.7 |
| City (fa) | 140 | 77.7 | 216.7 | 34.7 | 45.2 |
| City live economy (fa) | 140 | 77.7 | 216.7 | 35.0 | 38.0 |
| Commanders (fa) | 142 | 78.1 | 216.4 | 29.0 | 33.3 |
| Map march HUD (fa) | 138 | 77.9 | 216.5 | 44.4 | 50.0 |
| Map battle active (fa) | 121 | 78.2 | 216.6 | 50.0 | 50.8 |
| Alliance & chat (fa) | 75 | 77.3 | 216.3 | 24.1 | 26.2 |

Client art/audio/font asset footprint: **78.06 MB** (raw files; initial download target <=150 MB, hard cap 250 MB).
APK/AAB export size is measured in the release pipeline (stage 30, outside the first slice).

Gate checked in CI: draw calls <=150, RAM <=600 MB, texture memory <=256 MB on every slice screen.
