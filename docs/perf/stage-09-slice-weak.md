# Stage 09 slice — weak-tier performance summary

Profile: 1280x720, GL Compatibility, `--quality=weak`, software llvmpipe on Moz3 (no GPU).
60 fps device gate still must be measured on 2 GB Android hardware (llvmpipe CPU floor is not representative).

| Screen | Draw calls (<=150) | RAM MB (<=600) | Texture MB (<=256) | p50 ms | p95 ms |
|---|---:|---:|---:|---:|---:|
| Shell (fa) | 80 | 76.7 | 177.9 | 43.3 | 45.8 |
| Chronicle (fa) | 72 | 76.9 | 178.4 | 17.3 | 18.1 |
| Gate / session (fa) | 80 | 76.7 | 177.9 | 42.4 | 43.3 |
| World map (fa) | 130 | 77.3 | 178.5 | 37.5 | 38.9 |
| City (fa) | 139 | 76.9 | 210.3 | 31.8 | 33.3 |
| City live economy (fa) | 139 | 76.9 | 210.3 | 31.2 | 33.3 |
| Commanders (fa) | 146 | 77.0 | 178.6 | 25.0 | 25.8 |
| Map march HUD (fa) | 130 | 77.3 | 178.5 | 36.4 | 40.1 |
| Map battle active (fa) | 111 | 77.6 | 178.6 | 51.4 | 55.0 |
| Alliance & chat (fa) | 75 | 76.7 | 178.3 | 22.2 | 23.8 |

Client art/audio/font asset footprint: **161.38 MB** (raw files; initial download target <=150 MB, hard cap 250 MB).
APK/AAB export size is measured in the release pipeline (stage 30, outside the first slice).

Gate checked in CI: draw calls <=150, RAM <=600 MB, texture memory <=256 MB on every slice screen.
