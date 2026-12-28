# Stage 09 slice — weak-tier performance summary

Profile: 1280x720, GL Compatibility, `--quality=weak`, software llvmpipe on Moz3 (no GPU).
60 fps device gate still must be measured on 2 GB Android hardware (llvmpipe CPU floor is not representative).

| Screen | Draw calls (<=150) | RAM MB (<=600) | Texture MB (<=256) | p50 ms | p95 ms |
|---|---:|---:|---:|---:|---:|
| Shell (fa) | 127 | 82.0 | 116.3 | 132.8 | 150.0 |
| Chronicle (fa) | 72 | 81.5 | 109.6 | 32.3 | 77.7 |
| Gate / session (fa) | 127 | 82.0 | 116.3 | 133.3 | 149.0 |
| World map (fa) | 124 | 83.7 | 125.9 | 133.3 | 144.5 |
| City (fa) | 99 | 83.1 | 123.8 | 133.3 | 145.2 |
| City live economy (fa) | 99 | 83.1 | 123.8 | 133.3 | 146.3 |
| Commanders (fa) | 137 | 82.6 | 115.0 | 125.9 | 146.4 |
| Map march HUD (fa) | 124 | 83.7 | 125.9 | 133.3 | 147.7 |
| Map battle active (fa) | 100 | 84.4 | 126.4 | 131.8 | 143.4 |
| Alliance & chat (fa) | 72 | 81.4 | 109.5 | 42.8 | 85.2 |

Client art/audio/font asset footprint: **15.82 MB** (raw files; initial download target <=150 MB, hard cap 250 MB).
APK/AAB export size is measured in the release pipeline (stage 30, outside the first slice).

Gate checked in CI: draw calls <=150, RAM <=600 MB, texture memory <=256 MB on every slice screen.
