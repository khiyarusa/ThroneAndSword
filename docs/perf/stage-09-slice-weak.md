# Stage 09 slice — weak-tier performance summary

Profile: 1280x720, GL Compatibility, `--quality=weak`, software llvmpipe on Moz3 (no GPU).
60 fps device gate still must be measured on 2 GB Android hardware (llvmpipe CPU floor is not representative).

| Screen | Draw calls (<=150) | RAM MB (<=800) | Texture MB (<=256) | p50 ms | p95 ms |
|---|---:|---:|---:|---:|---:|
| Shell (fa) | 92 | 78.4 | 223.9 | 47.9 | 50.6 |
| Chronicle (fa) | 75 | 78.7 | 224.4 | 19.4 | 20.4 |
| Gate / session (fa) | 92 | 78.4 | 223.9 | 48.6 | 51.0 |
| World map (fa) | 133 | 79.4 | 224.5 | 44.4 | 49.9 |
| City (fa) | 134 | 79.6 | 224.6 | 40.6 | 50.0 |
| City live economy (fa) | 134 | 79.6 | 224.6 | 42.4 | 48.0 |
| Commanders (fa) | 150 | 78.8 | 224.5 | 33.3 | 35.6 |
| Map march HUD (fa) | 136 | 79.4 | 224.5 | 46.7 | 56.8 |
| Map battle active (fa) | 127 | 80.1 | 224.8 | 62.5 | 65.1 |
| Alliance & chat (fa) | 79 | 78.3 | 224.2 | 25.5 | 27.1 |

Client art/audio/font asset footprint: **105.91 MB** (raw files; initial download/size budget <=500 MB, RAM cap 800 MB per Amin 2026-12-29).
APK/AAB export size is measured in the release pipeline (stage 30, outside the first slice).

Gate checked in CI: draw calls <=150, RAM <=800 MB, texture memory <=256 MB on every slice screen.
