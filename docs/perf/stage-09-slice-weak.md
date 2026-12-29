# Stage 09 slice — weak-tier performance summary

Profile: 1280x720, GL Compatibility, `--quality=weak`, software llvmpipe on Moz3 (no GPU).
60 fps device gate still must be measured on 2 GB Android hardware (llvmpipe CPU floor is not representative).

| Screen | Draw calls (<=150) | RAM MB (<=800) | Texture MB (<=256) | p50 ms | p95 ms |
|---|---:|---:|---:|---:|---:|
| Shell (fa) | 93 | 81.3 | 245.6 | 45.8 | 50.0 |
| Chronicle (fa) | 75 | 81.6 | 246.1 | 16.7 | 17.1 |
| Gate / session (fa) | 93 | 81.3 | 245.6 | 43.9 | 47.8 |
| World map (fa) | 103 | 82.6 | 246.3 | 38.9 | 41.7 |
| City (fa) | 113 | 82.8 | 246.2 | 38.3 | 39.8 |
| City live economy (fa) | 114 | 82.8 | 246.2 | 37.5 | 39.4 |
| Commanders (fa) | 148 | 81.7 | 246.4 | 23.3 | 24.3 |
| Map march HUD (fa) | 102 | 82.6 | 246.3 | 36.7 | 37.0 |
| Map battle active (fa) | 126 | 83.5 | 246.7 | 50.0 | 51.4 |
| Alliance & chat (fa) | 91 | 81.5 | 246.1 | 28.3 | 28.8 |

Client art/audio/font asset footprint: **118.39 MB** (raw files; initial download/size budget <=500 MB, RAM cap 800 MB per Amin 2026-12-29).
APK/AAB export size is measured in the release pipeline (stage 30, outside the first slice).

Gate checked in CI: draw calls <=150, RAM <=800 MB, texture memory <=256 MB on every slice screen.
