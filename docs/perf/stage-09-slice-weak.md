# Stage 09 slice — weak-tier performance summary

Profile: 1280x720, GL Compatibility, `--quality=weak`, software llvmpipe on Moz3 (no GPU).
60 fps device gate still must be measured on 2 GB Android hardware (llvmpipe CPU floor is not representative).

| Screen | Draw calls (<=150) | RAM MB (<=600) | Texture MB (<=256) | p50 ms | p95 ms |
|---|---:|---:|---:|---:|---:|
| Shell (fa) | 80 | 77.1 | 215.0 | 45.8 | 50.0 |
| Chronicle (fa) | 72 | 77.4 | 215.5 | 18.3 | 20.2 |
| Gate / session (fa) | 80 | 77.1 | 215.0 | 45.2 | 48.7 |
| World map (fa) | 129 | 77.7 | 215.6 | 41.7 | 42.9 |
| City (fa) | 131 | 77.6 | 215.7 | 37.0 | 39.7 |
| City live economy (fa) | 130 | 77.6 | 215.7 | 38.9 | 42.3 |
| Commanders (fa) | 147 | 77.7 | 215.6 | 26.2 | 28.1 |
| Map march HUD (fa) | 127 | 77.7 | 215.6 | 40.0 | 44.1 |
| Map battle active (fa) | 128 | 78.3 | 215.9 | 58.3 | 58.6 |
| Alliance & chat (fa) | 75 | 77.2 | 215.3 | 25.0 | 27.8 |

Client art/audio/font asset footprint: **90.47 MB** (raw files; initial download target <=150 MB, hard cap 250 MB).
APK/AAB export size is measured in the release pipeline (stage 30, outside the first slice).

Gate checked in CI: draw calls <=150, RAM <=600 MB, texture memory <=256 MB on every slice screen.
