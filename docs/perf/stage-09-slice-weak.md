# Stage 09 slice — weak-tier performance summary

Profile: 1280x720, GL Compatibility, `--quality=weak`, software llvmpipe on Moz3 (no GPU).
60 fps device gate still must be measured on 2 GB Android hardware (llvmpipe CPU floor is not representative).

| Screen | Draw calls (<=150) | RAM MB (<=600) | Texture MB (<=256) | p50 ms | p95 ms |
|---|---:|---:|---:|---:|---:|
| Shell (fa) | 80 | 77.9 | 175.3 | 43.8 | 47.2 |
| Chronicle (fa) | 72 | 78.2 | 175.7 | 16.7 | 18.2 |
| Gate / session (fa) | 80 | 77.9 | 175.3 | 43.2 | 48.5 |
| World map (fa) | 127 | 78.5 | 175.8 | 33.3 | 36.7 |
| City (fa) | 139 | 78.1 | 187.2 | 33.3 | 39.7 |
| City live economy (fa) | 139 | 78.1 | 187.2 | 31.8 | 36.7 |
| Commanders (fa) | 133 | 78.4 | 175.9 | 26.7 | 27.8 |
| Map march HUD (fa) | 127 | 78.5 | 175.8 | 31.5 | 31.9 |
| Map battle active (fa) | 107 | 78.7 | 175.9 | 34.2 | 37.7 |
| Alliance & chat (fa) | 75 | 77.9 | 175.6 | 23.6 | 25.9 |

Client art/audio/font asset footprint: **126.59 MB** (raw files; initial download target <=150 MB, hard cap 250 MB).
APK/AAB export size is measured in the release pipeline (stage 30, outside the first slice).

Gate checked in CI: draw calls <=150, RAM <=600 MB, texture memory <=256 MB on every slice screen.
