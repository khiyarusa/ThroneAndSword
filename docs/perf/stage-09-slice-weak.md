# Stage 09 slice — weak-tier performance summary

Profile: 1280x720, GL Compatibility, `--quality=weak`, software llvmpipe on Moz3 (no GPU).
60 fps device gate still must be measured on 2 GB Android hardware (llvmpipe CPU floor is not representative).

| Screen | Draw calls (<=150) | RAM MB (<=600) | Texture MB (<=256) | p50 ms | p95 ms |
|---|---:|---:|---:|---:|---:|
| Shell (fa) | 80 | 77.0 | 216.2 | 47.2 | 52.2 |
| Chronicle (fa) | 72 | 77.3 | 216.6 | 18.1 | 22.2 |
| Gate / session (fa) | 80 | 77.0 | 216.2 | 45.8 | 50.0 |
| World map (fa) | 134 | 77.6 | 216.7 | 42.4 | 45.0 |
| City (fa) | 128 | 77.4 | 216.8 | 31.8 | 36.4 |
| City live economy (fa) | 128 | 77.4 | 216.8 | 34.7 | 40.0 |
| Commanders (fa) | 149 | 77.5 | 216.8 | 30.0 | 33.3 |
| Map march HUD (fa) | 138 | 77.6 | 216.7 | 46.8 | 55.6 |
| Map battle active (fa) | 126 | 77.8 | 216.8 | 51.9 | 55.8 |
| Alliance & chat (fa) | 75 | 77.1 | 216.5 | 24.2 | 26.2 |

Client art/audio/font asset footprint: **70.66 MB** (raw files; initial download target <=150 MB, hard cap 250 MB).
APK/AAB export size is measured in the release pipeline (stage 30, outside the first slice).

Gate checked in CI: draw calls <=150, RAM <=600 MB, texture memory <=256 MB on every slice screen.
