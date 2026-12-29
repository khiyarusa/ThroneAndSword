# Stage 09 slice — weak-tier performance summary

Profile: 1280x720, GL Compatibility, `--quality=weak`, software llvmpipe on Moz3 (no GPU).
60 fps device gate still must be measured on 2 GB Android hardware (llvmpipe CPU floor is not representative).

| Screen | Draw calls (<=150) | RAM MB (<=800) | Texture MB (<=256) | p50 ms | p95 ms |
|---|---:|---:|---:|---:|---:|
| Shell (fa) | 93 | 79.5 | 240.8 | 44.4 | 45.0 |
| Chronicle (fa) | 75 | 79.8 | 241.3 | 15.8 | 16.7 |
| Gate / session (fa) | 93 | 79.5 | 240.8 | 44.4 | 46.5 |
| World map (fa) | 128 | 80.6 | 241.3 | 37.0 | 38.9 |
| City (fa) | 134 | 80.8 | 241.5 | 36.1 | 37.9 |
| City live economy (fa) | 134 | 80.8 | 241.5 | 35.7 | 36.6 |
| Commanders (fa) | 150 | 79.9 | 241.4 | 25.0 | 25.8 |
| Map march HUD (fa) | 128 | 80.6 | 241.3 | 37.5 | 37.6 |
| Map battle active (fa) | 129 | 81.4 | 241.7 | 51.3 | 51.4 |
| Alliance & chat (fa) | 84 | 79.6 | 241.1 | 28.8 | 30.8 |

Client art/audio/font asset footprint: **116.58 MB** (raw files; initial download/size budget <=500 MB, RAM cap 800 MB per Amin 2026-12-29).
APK/AAB export size is measured in the release pipeline (stage 30, outside the first slice).

Gate checked in CI: draw calls <=150, RAM <=800 MB, texture memory <=256 MB on every slice screen.
