# Stage 09 slice — weak-tier performance summary

Profile: 1280x720, GL Compatibility, `--quality=weak`, software llvmpipe on Moz3 (no GPU).
60 fps device gate still must be measured on 2 GB Android hardware (llvmpipe CPU floor is not representative).

| Screen | Draw calls (<=150) | RAM MB (<=600) | Texture MB (<=256) | p50 ms | p95 ms |
|---|---:|---:|---:|---:|---:|
| Shell (fa) | 19 | 56.7 | 15.7 | 46.9 | 71.1 |
| Chronicle (fa) | 93 | 59.8 | 16.8 | 66.2 | 101.6 |
| Gate / session (fa) | 28 | 60.9 | 16.2 | 72.1 | 102.3 |
| World map (fa) | 106 | 62.3 | 27.9 | 122.2 | 145.8 |
| City (fa) | 129 | 63.4 | 40.9 | 133.3 | 149.9 |
| City live economy (fa) | 133 | 63.7 | 40.9 | 131.4 | 148.5 |
| Commanders (fa) | 145 | 69.0 | 47.1 | 118.8 | 146.9 |
| Map march HUD (fa) | 144 | 69.4 | 46.3 | 133.3 | 147.5 |
| Map battle active (fa) | 101 | 69.5 | 46.3 | 130.5 | 145.5 |
| Alliance & chat (fa) | 81 | 70.7 | 46.8 | 127.8 | 143.6 |

Client art/audio/font asset footprint: **5.22 MB** (raw files; initial download target <=150 MB, hard cap 250 MB).
APK/AAB export size is measured in the release pipeline (stage 30, outside the first slice).

Gate checked in CI: draw calls <=150, RAM <=600 MB, texture memory <=256 MB on every slice screen.
