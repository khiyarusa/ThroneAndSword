# Stage 09 slice — weak-tier performance summary

Profile: 1280x720, GL Compatibility, `--quality=weak`, software llvmpipe on Moz3 (no GPU).
60 fps device gate still must be measured on 2 GB Android hardware (llvmpipe CPU floor is not representative).

| Screen | Draw calls (<=150) | RAM MB (<=600) | Texture MB (<=256) | p50 ms | p95 ms |
|---|---:|---:|---:|---:|---:|
| Shell (fa) | 80 | 77.0 | 139.3 | 42.9 | 50.0 |
| Chronicle (fa) | 72 | 77.3 | 139.8 | 16.7 | 18.1 |
| Gate / session (fa) | 80 | 77.0 | 139.3 | 42.4 | 44.2 |
| World map (fa) | 124 | 77.6 | 139.9 | 30.6 | 33.3 |
| City (fa) | 130 | 77.2 | 143.5 | 27.4 | 44.4 |
| City live economy (fa) | 130 | 77.2 | 143.5 | 26.6 | 30.0 |
| Commanders (fa) | 110 | 77.3 | 139.9 | 24.9 | 25.7 |
| Map march HUD (fa) | 122 | 77.6 | 139.9 | 30.6 | 31.5 |
| Map battle active (fa) | 102 | 77.8 | 140.0 | 31.6 | 33.3 |
| Alliance & chat (fa) | 72 | 77.1 | 139.7 | 21.4 | 21.7 |

Client art/audio/font asset footprint: **107.26 MB** (raw files; initial download target <=150 MB, hard cap 250 MB).
APK/AAB export size is measured in the release pipeline (stage 30, outside the first slice).

Gate checked in CI: draw calls <=150, RAM <=600 MB, texture memory <=256 MB on every slice screen.
