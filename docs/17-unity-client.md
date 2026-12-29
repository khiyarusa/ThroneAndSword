# 17 — Unity client (real 3D), AGENT-SIGNAL v20 / Unity Pass 1

Engine change: Godot/sprite method ended. The client now lives in
`unity/ThroneAndSword` on **Unity 6000.0.64f1** with a real 3D scene. The Godot
project under `client/` and the Rust workspace are kept (existing working
systems are not thrown away: the Rust server stays authoritative and the Unity
client talks to it).

## 1. Rendering approach

- Built-in Render Pipeline + `Standard` PBR shader (albedo from Khiyar textures,
  smoothness/metallic per material) — no URP/HDRP package dependency, so the
  project opens on a stock editor install and the player build stays small.
- Project shaders in `Assets/Khiyar/Resources/shaders/`:
  - `KhiyarTerrain.shader` — 4-way splat surface shader (lawn/earth/rock/sand by
    vertex weights, world-space tiling) used for the city ground and the world
    terrain.
  - `KhiyarWater.shader` — animated river/sea: two scrolling Khiyar water
    textures, deep tint, glints, transparent.
  - `KhiyarTerritory.shader` — alliance territory ground wash with frontier
    brightening and a slow pulse (vertex alpha = frontier factor).
  - `KhiyarBorder.shader` — additive glowing border ribbon + selection ring
    (uv.x travel + uv.y cross falloff).
  - `KhiyarBanner.shader` — vertex-displaced waving cloth for flags/banners.
  - `KhiyarVertex.shader` — PBR surface shader tinted per vertex, so people,
    horses, trees, stalls, catapults and siege gear are single-draw-call meshes.
- Lighting: directional sun (soft shadows, 2048 shadow map, strength 0.80/0.74) +
  cool sky-fill directional light + trilight ambient + procedural skybox +
  exponential-squared haze fog. Sky-driven ambient makes the shadowed stone read
  warm/cool instead of flat.

## 2. City (real 3D isometric) — `KhiyarCityStage`

- Heightfield terrain (132×132) with rolling hills, river valley carved along
  the east side, 4-way splat weights; wheel-statue-free plateau inside the walls.
- Walled royal city: wall runs with base plinth, parapet and merlons; 4 corner
  towers + 8 wall towers (shaft, machicolation corbels, turquoise conical roof,
  gold finial); main south gate (flanking towers, stepped pointed arch, gold
  frame, ajar wooden doors) and a west side gate.
- Palace complex on a raised platform: 28×13×14 main hall, 24-sided drum, gold
  band, great turquoise dome (28 segments, 10 rings, 12 gold ribs), finial,
  tall iwan portal with recessed dark arch + gold frame + doors, four minarets
  (balcony ring, turquoise cap, gold finial), two wing halls with turquoise
  domes, arched windows, reflecting pools.
- 28+ houses (plaster/brick, parapets, door, windows with live glow, cloth
  awnings, corner turret / two-storey / small dome variants), two grand halls
  with domes facing the plaza.
- Plaza: ringed paving, octagonal fountain with water disc/upper bowl/finial,
  eight cloth-canopy market stalls with counters and crates, street lamps,
  avenues and cross street as separate paving ribbons.
- Living scene: 40+ animated agents (`KhiyarCitizens`) — plaza strollers, gate
  avenue walkers, cross-street walkers, market browsers, practising archers,
  six rampart guards, two gate sentries, two mounted riders (commander + rider)
  looping through the gate over the bridge, nine birds circling the dome; fountain
  spray, two fountain ring jets, forge + kitchen smoke particle systems; waving
  banners on gate, wall towers, corner towers and the iwan.
- Trees: procedural cypress and palm meshes scattered outside the walls, farm
  plots, village houses, stone bridge over the river.

## 3. World map (real 3D) — `KhiyarWorldMapStage`

- Heightfield terrain (96×96 over 300×300 world units) from
  `KhiyarWorld.NaturalHeight`: hills, mountain ring rising to 60+ units, river
  valley carved along the bundled river spline; 4-way splat weights from height
  and slope (rock/snow peaks, earth banks, grass plains).
- River: smoothed ribbon mesh at water level with the animated water shader.
- Roads: smoothed ribbon meshes hugging the terrain along the three bundled road
  splines.
- Cities: every city in `world.json` becomes real geometry — player cities get a
  walled ring with corner towers and alliance pennants, a keep with turquoise
  dome, houses and crest banners; the royal city gets a larger ring, a grand
  gold banded dome, four minarets and halls; barbarian camps become tents +
  fire glow; merchant villages become houses + a market canopy.
- Alliance territory as real ground area:
  - ownership grid (5-unit cells) from `KhiyarWorld.TerritoryOwner` (nearest
    alliance city within the territory radius, 26×26 central royal domain);
  - translucent ground fill mesh per owner conforming to the terrain
    (`Khiyar/Territory`), frontier cells highlighted;
  - glowing frontier ribbon mesh per owner (`Khiyar/Border`) emitted along every
    cell edge facing a different owner;
  - territory rules: `KhiyarWorld.CanEnter(alliance, x, z)` — a march may enter
    neutral ground, the royal domain and its own alliance's ground, and is turned
    back at a foreign border (`KhiyarMarchColumn` reverses at hostile cells).
    Borders use the owning alliance's colour (the player's Sun Shield is
    turquoise, rivals crimson/gold/purple/teal).
- City nameplates: world-space billboard canvas (`KhiyarCityTags`) with a dark
  plate, alliance-coloured pip and border, city name, alliance tag and level.
- Ordered marches (`KhiyarMarchColumn`), bundled in `world.json`:
  commander on horseback with cape, lance and banner at the front, selection ring
  under him, then 3×4 infantry in ranks, 2×3 archers, 2×2 cavalry and the
  catapult at the tail; the column walks the road spline with a horse-bob and
  turns at the ends of its route.
- Resource fields from `world.json` (farms, lumber camps, stone outcrops, gold
  veins, oases) and 96 scattered cypress/palm trees away from cities, roads and
  the river.

## 4. HUD and screens (LAYOUT-SPEC, 1920×1080)

- HUD (`KhiyarHud`): portrait 96 px + two-line name/power + XP bar + VIP badge
  (top-left); five 180×44 resource cells in the order food, wood, stone, gold,
  gem with icons and a `+` button each (top-centre); 220×160 minimap with
  coordinates and a search button (top-right); right column of 72 px round
  buttons with 16 px spacing (events, missions, alliance, email, bag) and left
  column (commanders, items, research); 640×56 chat bar (bottom-left); 120×120
  city/map switch button with army buttons, a march chip and a live timer chip
  (bottom-right; countdown of the active build or training queue); the
  centre bottom stays open for the scene.
- Commander screen (`KhiyarPanels.BuildCommander`): big hero portrait on the left
  third with name/title plate and five stars, top-centre name + level + XP bar,
  four equal skill cards with icon/name/description/pips, a star ascension
  button (`star_upgrade_commander`), talent tree panel on
  the right with four nodes and connectors, six equipment slots in a row with
  levels, big upgrade / talent / equipment buttons, and the commander roster
  strip along the bottom edge.
- Alliance screen (`KhiyarPanels.BuildAlliance`): six equal top tabs (members,
  tech, territory, treasury, flags, settings), left panel with emblem, name,
  power, leader, members and leave button, centre member list (seven rows with
  rank badge, portrait, name, role and power), right territory map (drawn from
  the real world model) and treasury chest with donation button, bottom alliance
  chat and three big buttons.
- Royal Court (`KhiyarCourtPanel`): six tabs (quests, events, rankings,
  notifications, VIP, city) — quests and events claim through `claim_quest` /
  `claim_event`; event timers tick every frame from `remaining_ticks`; governor
  and alliance rankings; notifications; VIP level/points/next-threshold bar and
  privileges; city build/training queues with `start_upgrade` and `train_troops`.
  Opened from the HUD right-column buttons or key 5.
- Chat (`KhiyarChatPanel`): 1040x720 panel with kingdom / alliance tabs, ten
  message lines, a real `TMP_InputField` (free-text, 200 char limit, Enter sends)
  plus locale phrase buttons and Send emitting `send_chat`; the 640x56 HUD chat
  bar is a button (key 6) and snapshot `chats` fill the thread. The draft keeps
  the logical text (typed or preset) so shaped Persian never leaks into send.
- March troop picker (`KhiyarMarchPanel`): clicking a hostile camp or rival city
  on the 3D map opens a 640x520 dialog with the four arms (infantry, archers,
  cavalry, siege), +/- steppers clamped to the live garrison, running total and
  Send -> `start_march` with the chosen counts (`KhiyarBoot.SendMarch`).
- Royal Academy (`KhiyarResearchPanel`): ten original research topics split
  into Economy (agriculture, logging, masonry, coinage, quartermaster,
  gathering) and Military (logistics, fortification, weapon_mastery, medicine);
  each card shows level pips text, next-level cost, keep requirement, live
  countdown and a Research button (`start_research`) or gem Finish now
  (`speed_up {target:"research"}`); opened from the HUD
  left-column research button or key 7.
- Hospital (`KhiyarHospitalPanel`): wounded per arm from snapshot.hospital,
  capacity (keep + VIP + medicine research), timed heal order (`heal_troops`)
  with countdown and gem Finish healing (`speed_up {target:"heal"}`); key 8.
- Alliance diplomacy: the alliance left panel carries a Diplomacy block listing
  snapshot pacts (Trade Pact = market fee -3%, Military Pact = battle support
  +10%) with Trade / Military offer buttons (`propose_pact`) and Break
  (`break_pact`); pending pacts auto-accept server-side after 2 s.
- Court additions: a seventh tab Battle Reports (six newest snapshot
  `battle_reports`: victory/defeat, target, rounds, losses, loot) and gem
  speed-up buttons on the city build/training queues (`speed_up`).
- Living title menu (`KhiyarMenuPanel`, key-less start screen): dark royal veil
  over a slow cinematic orbit of the real 3D city (citizens, banners, smoke),
  pulsing gold title (`game.title`) + tagline, gold enter button, a one-click row
  for city / map / commanders / alliance / court / chat, and a settings panel with
  quality profile (`shell.quality_balanced` <-> `shell.quality_weak`), interface
  language reload (fa <-> en), music on/off and the about copy. Sits on its own
  canvas (sortingOrder 200) above the HUD; skipped for evidence captures, which
  shoot the menu explicitly.
- fa/en: `KhiyarLocale.Rtl` mirrors anchors and pivots (`KhiyarUi.A/P/Pos`) and
  `KhiyarUi.Label` flips Left/Right alignment; text comes from the shared 635-key
  locale (converted to TSV at prep time) so the Persian copy matches the Godot
  client and the Rust server. Fonts: Vazirmatn Regular/Bold (fa), Cinzel for
  display titles (en), TMP's LiberationSans SDF as the English body fallback.
- Persian shaping: TMP's `isRightToLeftText` only reverses lines and does not join
  Arabic letters, so `KhiyarPersianShaper` maps every Persian letter to its
  Unicode Arabic Presentation Forms-B glyph (isolated/final/initial/medial by the
  joining rules, Vazirmatn ships 141 such glyphs) and reorders the line for an
  RTL paragraph while keeping Latin/digit runs intact. Labels are shaped at
  creation and every dynamic update goes through `KhiyarUi.SetText` (gate-checked).

## 5. Systems and reuse of the Rust server

- `KhiyarApi` implements the server's existing wire protocol
  (`server/src/net.rs`): newline-delimited JSON over TCP — `register`/`login` →
  `auth_ok` token, `intent` with `request_id`/`protocol_version` 1, `sync` →
  `SimSnapshot`. `KhiyarBoot` connects when `-khiyarServer host:port` is passed,
  registers or logs in, requests a sync and feeds the HUD from the snapshot
  (resources by kind, VIP level, player city coordinates, last chat line, alliance
  name) — the simulation stays authoritative on the Rust server.
- Combat, economy, commanders, alliances, quests/events/VIP, rankings,
  notifications, marches, battles, camps, trade and rallies all remain implemented
  server-side (`shared/src/sim.rs`, 4.5k lines + 10.5k lines of Rust).
- Read path: `KhiyarBoot.ApplySnapshot` binds resources by kind, VIP level,
  player city coordinates, last chat line, the active commander (id, level, stars,
  talent points, skill levels, unlocked talents — also used to pick which talent
  the talent button requests), the whole roster strip (commander template names
  mapped through `cmd.<template>.name` + levels) and the player's alliance (name,
  total power, leader, member count, treasury, top contribution, latest help
  request, plus the member rows: name, localized role, power) into the HUD and
  both panels (`KhiyarPanels.RefreshCommander/RefreshAlliance/RefreshRoster/
  RefreshAllianceMembers`).
- Write path (intent messages sent through `KhiyarApi.IntentMessage`):
  commander screen — `upgrade_skill` (skill card click), `forge_equipment`
  (equipment slot / equipment button), `train_commander` (upgrade button),
  `unlock_talent` (first locked talent), `set_active_commander` (roster strip);
  alliance screen — `donate_alliance` (gold 1000), `upgrade_alliance_tech`
  (tech 0), `plant_alliance_flag` (at the player's city, +1 x), `help_alliance`
  (latest help request, else `ally.help_empty`), `leave_alliance`. `response`
  replies set the status line to `gate.order_accepted` / `gate.order_replayed` or
  show the server's localized error text, then request a fresh sync.
- World map interaction: clicking a city on the 3D map (screen-space pick against
  the real city positions, 70 px radius) shows a glowing selection ring and
  status line; clicking a barbarian camp sends `start_march` (from the player's
  city tile in the snapshot to the camp tile, with half the snapshot garrison —
  `map.troop_low` when the garrison is empty, `gate.login_first` when offline).
- Quality profiles: `-khiyarQuality weak|high` (weak: hard shadows, medium
  shadow map, 1024 custom shadow resolution, no MSAA, 2 pixel lights, no
  anisotropy, lod bias 0.75 — the weak-phone budget profile used for perf capture).
- Live marches: `KhiyarBoot.SyncServerMarches` renders every `snapshot.marches`
  entry as a server-driven column (`KhiyarMarchColumn.CreateServerMarch`) on the
  3D map — tile `from`/`to` converted with `TileToWorld`, position driven by
  `progress_milli`, troop blocks sized from the snapshot counts, stale columns
  removed when a march ends; the HUD march chip shows the first march's army.
- Live battles: `KhiyarBoot.SyncServerBattles` places a `KhiyarBattleMarker` on
  the map for every `snapshot.battles` entry — two facing formations (royal
  guards facing east in turquoise rings, warband facing west in crimson rings),
  a spinning crossed-swords sigil, clash sparks and strength bars scaled from
  `attacker_total`/`defender_total`; markers update in place and are removed
  when the battle ends.
- Not yet wired on the Unity side: chat input, rally/trade, quest/event/ranking
  panels — server logic exists and stays in the Godot client until Unity Pass 2.
- Audio: `KhiyarAudio` plays the project's generated WAVs (`music_city`,
  `music_map`, `music_menu`, click/panel/skill/coin/bell/trumpet/victory).

## 6. Original art and provenance

- All textures, portraits, icons and WAVs are copied from this repo's own
  material by `scripts/prepare_unity_project.py`: `assets/khiyar/` (Khiyar's
  original pack), `client/assets/audio/` (generated WAVs), `client/assets/fonts/`
  (Vazirmatn OFL, Cinzel) and `client/data/locales`. `verify_unity_project.py`
  checks that every file in the prepared resource folders is one of those
  originals and fails on any "Lilith" reference.
- No imported 3D models or textures: every mesh is generated in code. Khiyar's
  delivered `wall_tower.obj` / `gate.obj` are used only as proportion references.
- Missing art (PBR tileable stone/plaster/wood/dome/gold textures, gem icon, HUD
  side-column icons, optional low-poly kits) is logged as items 18-21 in
  `PROGRESS.md` → KHIYAR ASSET REQUESTS; the client does not paint replacements.

## 8. Weak-phone lightness (AGENT-SIGNAL v23)

Targets: 60 fps on a weak 2 GB phone, RAM ≤ 800 MB, low draw calls, small
compressed textures, no heavy post-processing, LOD + culling, size budget 500 MB.

| Lever | What the client does |
|---|---|
| Static batching | City trees/village (110 scenery spots) merge into one vertex-colour tree mesh + one village bank; all banners merge per colour (2 cloth meshes, the wave shader keys on world position) with poles merged into the vertex bank; world-map cities share ONE mesh bank (a few merged meshes for all 27 cities); the map forest (96 trees) merges into one vertex-colour mesh; roads/river/territory/borders are already single meshes per owner. |
| Instancing | `Khiyar/Vertex` materials set `enableInstancing = true`; all people share 6 cached figure meshes and riders 3 cached horse meshes, so walkers/guards/troops draw as instanced batches. |
| Texture budget | `prepare_unity_project.py` downscales every Khiyar texture to ≤ 256 px (icons 96, portraits 256/200, UI chrome 128); Unity imports them with platform compression (ETC2/ASTC on phones, DXT on desktop). Gate: no PNG over 256 px. |
| No post-processing | Built-in forward pipeline + Standard PBR + light surface shaders only; no `OnRenderImage`, bloom, depth-of-field or motion blur (gate-checked). Single shadow-casting directional light + one shadowless fill. |
| Quality profiles | `-khiyarQuality weak` → hard shadows, medium shadow resolution, 1024 custom sun shadow map, MSAA off, 2 pixel lights, anisotropy off, LOD bias 0.75; `high` → soft 2048 shadows, MSAA 2, 4 lights, full anisotropy. |
| Update throttle | Weak profile advances half the city-life walkers per frame with doubled dt (same motion speed, half the per-frame CPU). |
| Lighter crowd & effects | Weak profile spawns 34 agents instead of 62 (strollers 6/12, avenue walkers 6/12, cross-street 4/8, browsers 4/6, archers 2/4, guards 4/6, birds 5/9), halves particle emission and thins the map forest from 96 to 54 merged trees. |
| Distance culling | City life (40+ agents) is deactivated beyond 138 camera units, particles beyond 165; world-map nameplates switch off beyond 305. Renderers also rely on Unity's per-renderer frustum culling. |
| Numeric perf report | `KhiyarCapture.WritePerf` writes per run: quality profile, `draw_calls_profiler` (ProfilerRecorder "Draw Calls Count" when the player exposes it), `draw_call_proxy_mesh_renderers`, `texture_memory_mb_estimate`, `memory_total_allocated_mb` / reserved / mono, `fps_avg`, `frame_ms_avg`, `frame_ms_worst`, particle/UI counts, walkers, marches. `scripts/unity_capture.sh` captures en + fa at 1920×1080 (high) and an extra en weak run at 1280×720 into `docs/perf/unity-pass-01-perf.json`. |

Height functions (city plateau blend, river carve, mountain ring, city plateaus on the map) use `KhiyarWorld.Smooth(edge0, edge1, x)` — an HLSL-style smoothstep — because Unity's `Mathf.SmoothStep(from, to, t)` interpolates between two values and is not an edge function (every call was converted and the gate now rejects `Mathf.SmoothStep` in the runtime).

## 7. Verification in this pass (no Unity licence on this host)

| Check | Result |
|---|---|
| Unity 6000.0.64f1 installed at `/opt/unity/Editor` (4.47 GB, 8.0 GB extracted), launches with the server's `libxml2`/`libicu` shims | done |
| Editor batch build (`KhiyarBuild.BuildLinuxBatch`) | **blocked**: `No valid Unity Editor license found. Please activate your license.` (rc 198). v24: offline `.alf` activation is closed by Unity; Unity Hub 4.0.4 is installed and `scripts/unity_hub_session.sh` provides a one-session browser desktop for Amin's online Personal activation (screenshot `docs/unity-hub-session.png`) |
| C# compile of all 22 runtime + 1 editor scripts against Unity 6000.0.64f1 `UnityEngine.*`/`UnityEditor.*` + built-in uGUI/TMP package sources with the editor's Roslyn | `UNITY_COMPILE_OK`, 0 errors, 0 warnings |
| Static project gate (`scripts/verify_unity_project.py`) | `UNITY_VERIFY_OK`, 250 checks, assets 14.9 MB ≤ 500 MB (includes the 10 intent names emitted by the screens) |
| `scripts/unity_capture.sh` end-to-end | stops at the licence gate with `UNITY_CAPTURE_BLOCKED` and the activation steps |
| fa/en screenshots, GIFs, numeric perf | **not produced yet** — requires the licensed build; the capture code (`KhiyarCapture`) writes `en/fa_{menu,city,map,commander,alliance,court,chat,research,hospital}.png`, motion sequences (menu orbit, city life, map marches) and `perf_<lang>.json` (fps, frame ms avg/worst, allocated/reserved memory, mesh renderers, particle systems, UI graphics, walkers, marches) |

Honest note: Pass 1 delivers the complete Unity project, verified to compile
and pass its static gate, but **no rendered Unity evidence exists until Amin
activates the free Unity Personal licence online in Unity Hub** (v24: the offline
`.alf` route is closed by Unity). `scripts/unity_hub_session.sh start` opens the
Hub on a throwaway virtual desktop in his browser; after sign-in the licence is
active and `scripts/unity_capture.sh` runs the capture in one step.
