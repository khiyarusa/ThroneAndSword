# Art Pass 3 — weak-tier performance report (2026-12-27)

Profile: 1280x720, GL Compatibility, `--quality=weak`, software llvmpipe on Moz3 (no GPU).
60 fps device gate still must be measured on 2 GB Android hardware (llvmpipe CPU floor is not representative).

| Screen | Draw calls (<=150) | RAM MB (<=600) | Texture MB (<=256) | p50 ms | p95 ms | Evidence file |
|---|---:|---:|---:|---:|---:|---|
| Shell (fa) | 71 | 79.8 | 92.2 | 133.3 | 148.5 | `docs/perf/art-pass-03-shell.json` |
| World map (fa) | 129 | 79.8 | 92.6 | 132.8 | 149.2 | `docs/perf/art-pass-03-map.json` |
| City (fa) | 135 | 79.8 | 92.5 | 133.3 | 146.2 | `docs/perf/art-pass-03-city.json` |
| Commanders (fa) | 118 | 79.8 | 92.7 | 133.3 | 146.5 | `docs/perf/art-pass-03-commanders.json` |
| Map battle active (fa) | 130 | 79.8 | 92.6 | 127.3 | 148.3 | `docs/perf/art-pass-03-battle.json` |
| Alliance & chat (fa) | 45 | 79.8 | 92.6 | 133.3 | 149.7 | `docs/perf/art-pass-03-alliance.json` |

- Map draw calls were cut from 186 (WIP checkpoint) to 129 by deferring feature auras into one batched pass, replacing per-city primitive rings with one atlas ring sprite, and painting city plates in rect/text phases.
- Client art/audio/font asset footprint: **20.49 MB** raw files (initial download target <=150 MB, cap 250 MB).
- APK/AAB export size is measured in the release pipeline (stage 30, outside the first slice).
- Local llvmpipe p50/p95 is higher than CI's shared runner figures because of host CPU load; all draw-call/RAM/texture gates pass locally and are re-checked in CI.
