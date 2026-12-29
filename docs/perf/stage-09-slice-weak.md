# Stage 09 slice — weak-tier performance summary

Profile: 1280x720, GL Compatibility, `--quality=weak`, software llvmpipe on Moz3 (no GPU).
60 fps device gate still must be measured on 2 GB Android hardware (llvmpipe CPU floor is not representative).

| Screen | Draw calls (<=150) | RAM MB (<=800) | Texture MB (<=256) | p50 ms | p95 ms |
|---|---:|---:|---:|---:|---:|
| Shell (fa) | 93 | 81.3 | 245.6 | 47.9 | 50.1 |
| Chronicle (fa) | 75 | 81.6 | 246.1 | 18.8 | 20.4 |
| Gate / session (fa) | 93 | 81.3 | 245.6 | 48.5 | 50.0 |
| World map (fa) | 117 | 82.6 | 246.3 | 43.1 | 48.3 |
| City (fa) | 96 | 82.6 | 246.0 | 43.1 | 50.0 |
| City live economy (fa) | 96 | 82.6 | 246.0 | 40.5 | 43.7 |
| Commanders (fa) | 148 | 82.0 | 246.4 | 26.4 | 31.2 |
| Map march HUD (fa) | 117 | 82.6 | 246.3 | 43.1 | 50.0 |
| Map battle active (fa) | 126 | 83.7 | 246.7 | 53.3 | 54.2 |
| Alliance & chat (fa) | 93 | 81.6 | 246.0 | 31.9 | 33.9 |

Client art/audio/font asset footprint: **118.60 MB** (raw files; initial download/size budget <=500 MB, RAM cap 800 MB per Amin 2026-12-29).
APK/AAB export size is measured in the release pipeline (stage 30, outside the first slice).

Gate checked in CI: draw calls <=150, RAM <=800 MB, texture memory <=256 MB on every slice screen.
