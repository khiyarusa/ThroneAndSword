# Stage 09 slice — weak-tier performance summary

Profile: 1280x720, GL Compatibility, `--quality=weak`, software llvmpipe on Moz3 (no GPU).
60 fps device gate still must be measured on 2 GB Android hardware (llvmpipe CPU floor is not representative).

| Screen | Draw calls (<=150) | RAM MB (<=600) | Texture MB (<=256) | p50 ms | p95 ms |
|---|---:|---:|---:|---:|---:|
| Shell (fa) | 80 | 77.4 | 215.0 | 45.2 | 46.7 |
| Chronicle (fa) | 72 | 77.7 | 215.5 | 18.1 | 19.7 |
| Gate / session (fa) | 80 | 77.4 | 215.0 | 45.5 | 50.0 |
| World map (fa) | 130 | 78.0 | 215.6 | 39.4 | 42.3 |
| City (fa) | 140 | 77.9 | 215.7 | 35.7 | 38.8 |
| City live economy (fa) | 140 | 77.9 | 215.7 | 35.2 | 37.0 |
| Commanders (fa) | 145 | 78.3 | 215.5 | 28.3 | 28.9 |
| Map march HUD (fa) | 130 | 78.0 | 215.6 | 38.6 | 41.6 |
| Map battle active (fa) | 111 | 78.6 | 215.8 | 47.3 | 49.8 |
| Alliance & chat (fa) | 75 | 77.5 | 215.3 | 24.1 | 25.5 |

Client art/audio/font asset footprint: **83.42 MB** (raw files; initial download target <=150 MB, hard cap 250 MB).
APK/AAB export size is measured in the release pipeline (stage 30, outside the first slice).

Gate checked in CI: draw calls <=150, RAM <=600 MB, texture memory <=256 MB on every slice screen.
