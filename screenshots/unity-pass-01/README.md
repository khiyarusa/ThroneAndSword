# Unity Pass 1 — evidence status

This folder is the destination of the Unity evidence pack (fa/en screenshots,
motion GIFs, numeric performance report). **It is intentionally empty of images
for now**: the Unity editor installed on this server (`/opt/unity/Editor`,
6000.0.64f1) stops with `No valid Unity Editor license found. Please activate
your license.` until a Unity licence is activated, so no Unity frame has been
rendered yet and none is faked.

What will appear here after activation (`bash scripts/unity_capture.sh`):

| File | Content |
|---|---|
| `en_menu.png`, `fa_menu.png` | living title menu (palace orbit behind pulsing title, screen entry row, settings panel) |
| `en_city.png`, `fa_city.png` | real 3D isometric city (palace, walls, houses, plaza, life) with the HUD |
| `en_map.png`, `fa_map.png` | real 3D world map (terrain, river, cities, tags, territory, marches) with the HUD |
| `en_commander.png`, `fa_commander.png` | commander screen (portrait, stars, XP, 4 skills, talent tree, 6 equipment slots, roster strip) |
| `en_alliance.png`, `fa_alliance.png` | alliance screen (6 tabs, emblem, member rows, territory map, chest, chat, big buttons) |
| `en_court.png`, `fa_court.png` | royal court (quests, events + timers, rankings, notifications, VIP, city queues) |
| `en_chat.png`, `fa_chat.png` | kingdom/alliance chat panel with free-text input, phrase buttons and send |
| `en_research.png`, `fa_research.png` | Royal Academy (economy + military tech cards, costs, timers, gem speed-up) |
| `en_hospital.png`, `fa_hospital.png` | hospital (wounded by arm, capacity, heal queue + speed-up) |
| `motion/en_menu_orbit.gif`, `motion/fa_menu_orbit.gif` | 12-frame living menu orbit (slow camera sweep + title pulse) |
| `motion/en_city_life.gif`, `motion/fa_city_life.gif` | 16-frame city life motion (strollers, riders, guards, birds, fountain, banners) |
| `motion/en_map_march.gif`, `motion/fa_map_march.gif` | 16-frame map motion (ordered march columns, territory border pulse, water) |
| `perf_en.json`, `perf_fa.json`, `perf_weak.json` | numeric perf: quality profile, draw calls (ProfilerRecorder), renderer/texture-memory estimates, RAM, fps avg, frame ms avg/worst |

Perf JSON is also merged into `docs/perf/unity-pass-01-perf.json`.

## How to unblock (free Unity Personal licence, Amin's own Unity account)

Per AGENT-SIGNAL v24 the offline `.alf`/`.ulf` route is closed by Unity: the free
Personal licence activates **online via Unity Hub** only. Unity Hub 4.0.4 is
installed on the server and `bash scripts/unity_hub_session.sh start` opens a
one-session browser desktop with Unity Hub (URL and one-time login are sent in
chat, not committed). Amin signs in with his Unity ID, Hub activates the Personal
licence, then `bash scripts/unity_hub_session.sh stop` + `bash scripts/unity_capture.sh`
build `Build/Linux/ThroneAndSword.x86_64`, run it under Xvfb in en + fa (+ a
weak-profile perf run at 1280x720) and fill this folder.

Until then the last rendered evidence in the repo is the Godot pass-15 pack
(`screenshots/khiyar-pass-15/`, `screenshots/stage-00..09/`); the Unity project
itself is verified by `scripts/unity_compile_check.sh` (`UNITY_COMPILE_OK`,
28 runtime + 1 editor scripts, 0 warnings) and
`scripts/verify_unity_project.py` (`UNITY_VERIFY_OK`, 250 checks).
