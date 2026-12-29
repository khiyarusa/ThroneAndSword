# Stage 09 slice — weak-tier performance summary

Profile: 1280x720, GL Compatibility, `--quality=weak`, software llvmpipe on Moz3 (no GPU).
60 fps device gate still must be measured on 2 GB Android hardware (llvmpipe CPU floor is not representative).

| Screen | Draw calls (<=150) | RAM MB (<=800) | Texture MB (<=256) | p50 ms | p95 ms |
|---|---:|---:|---:|---:|---:|
| Shell (fa) | 93 | 79.2 | 233.9 | 46.8 | 58.5 |
| Chronicle (fa) | 75 | 79.5 | 234.4 | 28.6 | 37.0 |
| Gate / session (fa) | 93 | 79.2 | 233.9 | 72.2 | 89.6 |
| World map (fa) | 133 | 80.2 | 234.5 | 66.7 | 82.7 |
| City (fa) | 134 | 80.4 | 234.6 | 35.4 | 41.7 |
| City live economy (fa) | 134 | 80.4 | 234.6 | 34.7 | 38.0 |
| Commanders (fa) | 150 | 79.6 | 234.5 | 27.8 | 28.3 |
| Map march HUD (fa) | 135 | 80.2 | 234.5 | 45.4 | 52.4 |
| Map battle active (fa) | 125 | 81.1 | 234.8 | 56.1 | 58.4 |
| Alliance & chat (fa) | 85 | 79.2 | 234.2 | 25.6 | 25.8 |

Client art/audio/font asset footprint: **111.47 MB** (raw files; initial download/size budget <=500 MB, RAM cap 800 MB per Amin 2026-12-29).
APK/AAB export size is measured in the release pipeline (stage 30, outside the first slice).

Gate checked in CI: draw calls <=150, RAM <=800 MB, texture memory <=256 MB on every slice screen.
