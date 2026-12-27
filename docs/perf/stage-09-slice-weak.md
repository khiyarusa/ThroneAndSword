# Stage 09 slice — weak-tier performance summary

Profile: 1280x720, GL Compatibility, `--quality=weak`, software llvmpipe on Moz3 (no GPU).
60 fps device gate still must be measured on 2 GB Android hardware (llvmpipe CPU floor is not representative).

| Screen | Draw calls (<=150) | RAM MB (<=600) | Texture MB (<=256) | p50 ms | p95 ms |
|---|---:|---:|---:|---:|---:|
| Shell (fa) | 71 | 73.9 | 92.2 | 85.6 | 133.8 |
| Chronicle (fa) | 108 | 74.2 | 92.7 | 100.0 | 137.1 |
| Gate / session (fa) | 71 | 73.9 | 92.2 | 76.9 | 105.3 |
| World map (fa) | 91 | 78.5 | 100.0 | 133.3 | 148.9 |
| City (fa) | 91 | 78.2 | 99.9 | 130.5 | 149.6 |
| City live economy (fa) | 91 | 78.2 | 99.9 | 133.3 | 146.0 |
| Commanders (fa) | 118 | 74.2 | 92.7 | 80.6 | 104.2 |
| Map march HUD (fa) | 91 | 78.5 | 100.0 | 133.3 | 150.0 |
| Map battle active (fa) | 85 | 79.0 | 100.3 | 126.6 | 143.6 |
| Alliance & chat (fa) | 45 | 73.9 | 92.6 | 70.1 | 108.9 |

Client art/audio/font asset footprint: **20.52 MB** (raw files; initial download target <=150 MB, hard cap 250 MB).
APK/AAB export size is measured in the release pipeline (stage 30, outside the first slice).

Gate checked in CI: draw calls <=150, RAM <=600 MB, texture memory <=256 MB on every slice screen.
