# Stage 09 slice — weak-tier performance summary

Profile: 1280x720, GL Compatibility, `--quality=weak`, software llvmpipe on Moz3 (no GPU).
60 fps device gate still must be measured on 2 GB Android hardware (llvmpipe CPU floor is not representative).

| Screen | Draw calls (<=150) | RAM MB (<=600) | Texture MB (<=256) | p50 ms | p95 ms |
|---|---:|---:|---:|---:|---:|
| Shell (fa) | 80 | 77.1 | 147.0 | 47.2 | 51.8 |
| Chronicle (fa) | 72 | 77.4 | 147.4 | 18.1 | 20.0 |
| Gate / session (fa) | 80 | 77.1 | 147.0 | 45.8 | 50.0 |
| World map (fa) | 121 | 77.7 | 147.5 | 33.3 | 38.9 |
| City (fa) | 129 | 77.3 | 151.2 | 30.6 | 33.3 |
| City live economy (fa) | 129 | 77.3 | 151.2 | 26.3 | 30.0 |
| Commanders (fa) | 114 | 77.4 | 147.6 | 25.8 | 27.3 |
| Map march HUD (fa) | 123 | 77.7 | 147.5 | 33.3 | 34.5 |
| Map battle active (fa) | 100 | 77.9 | 147.6 | 33.3 | 35.2 |
| Alliance & chat (fa) | 74 | 77.2 | 147.3 | 23.6 | 25.3 |

Client art/audio/font asset footprint: **109.70 MB** (raw files; initial download target <=150 MB, hard cap 250 MB).
APK/AAB export size is measured in the release pipeline (stage 30, outside the first slice).

Gate checked in CI: draw calls <=150, RAM <=600 MB, texture memory <=256 MB on every slice screen.
