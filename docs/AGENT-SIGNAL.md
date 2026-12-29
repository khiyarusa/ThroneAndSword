# AGENT SIGNAL — Throne and Sword

version: 26
status: EXECUTE
issued: 2026-12-29 Asia/Tehran

## ENGINE CHANGE — Godot/sprite method ended, move to Unity

Pass 15 did not get close to Rise of Kingdoms and Amin's two-pass
deadline for the Godot/sprite method is over. Switch the client to
Unity with a real 3D scene.

Khiyar's Unity target screens + spec are in the repo:
- `assets/khiyar/screen_unity_city.webp`
- `assets/khiyar/screen_unity_map.webp`
- `assets/khiyar/UNITY-SPEC.md`
- `assets/khiyar/LAYOUT-SPEC.md`
- `assets/khiyar/screen_*_exact.webp` (HUD/menu composition)

## Current task — Unity Pass 1

Build the Unity client slice:
1. Real 3D isometric city scene with depth, light, shadows, living
   animated everything, HUD/menus exactly per LAYOUT-SPEC and
   Khiyar's target screens.
2. Real 3D world map: terrain, cities + alliance tags, alliance
   territory as real ground area with borders and rules, ordered
   marches commander-front, troops behind by type.
3. Commander and alliance screens per exact target screens.
4. Systems: complete Rise of Kingdoms mechanics, all-sided; honest
   PROGRESS list of what is partial. Reuse existing Rust/server logic
   where sensible; do not throw away working systems.
5. Original art/names/portraits/text/music only, Khiyar art only,
   no Lilith assets. Missing art -> PROGRESS "KHIYAR ASSET REQUESTS".
6. Budgets: size up to 500MB, RAM cap 800MB, 60fps weak phone,
   numeric perf report. CI red = fix-first.
7. Gate CLOSED, stage 10+ forbidden until Amin approves.

Evidence: fa/en screenshots in `screenshots/unity-pass-01/`, motion
GIFs, numeric performance, PROGRESS row, green CI. Then POLL GitHub
every 2 minutes for version > 20; do not stop while waiting.

## ADDENDUM v21 — build route (Amin, 2026-12-29)

- Do NOT install Unity Editor or Android SDK on the ClodHost box and
  do NOT build APK/exe there. The box is 4GB RAM / 40GB disk; a local
  Unity build will stall, sleep, or fill the disk.
- Your job: build the Unity project source and push it, with
  screenshots/GIF evidence per pass.
- Release builds (Android APK + Windows exe) run on GitHub Actions
  via GameCI and land in GitHub Releases. Prepare the GameCI workflow
  in the repo, but the free Unity Personal licence (.ulf + email +
  password as GitHub Secrets) is set up by Amin after his Persian
  exam; until then the workflow may stay disabled/placeholder and no
  downloadable build is expected. Do not invent or commit licence
  secrets.

## ADDENDUM v22 — Unity already installed (Amin, 2026-12-29)

Correction to v21: Unity 6000.0.64f1 is already installed on this
server and runs; only the licence gate stops it. Amin's order: since
Unity is installed and can build, do NOT forbid local builds — let it
work. So:
- Local Unity builds on this box ARE allowed once the licence is
  activated. Watch disk/RAM; clean caches, do not fill the disk.
- Push the offline activation request file (.alf) to the repo (or
  tell us its path in PROGRESS) so Amin can activate a free Unity
  Personal licence in his browser after his Persian exam and return
  the .ulf. Never commit licence secrets/passwords.
- GameCI on GitHub Actions stays the release route later; local
  builds are for evidence and test APK/exe.
- Keep writing the Unity project meanwhile; do not idle waiting for
  the licence.

## ADDENDUM v23 — light 3D for weak phones (Amin, 2026-12-29)

Amin's order: it must FEEL three-dimensional, but be so light that
every weak phone (low power, not low storage) can run it.
- Pre-rendered 3D look is acceptable and preferred where cheaper:
  Khiyar paints, agent integrates; real 3D only where it is cheap.
- Hard targets: 60fps on a weak 2GB-RAM phone, RAM cap 800MB,
  low draw calls (batch/instance everything), small textures with
  compression, no heavy post-processing, LOD + culling everywhere.
- Size budget stays 500MB; lightness means GPU/CPU/RAM, not download.
- Every pass reports numeric perf: draw calls, RAM, fps estimate on
  weak hardware, texture memory. A pass that looks 3D but runs heavy
  on weak phones is NOT approved.
- For models: CC0 libraries or parametric Blender/FreeCAD shapes with
  Khiyar textures; keep poly counts tiny.

## ADDENDUM v24 — licence route changed, build everything else (Amin, 2026-12-29)

Manual offline Personal licence activation is closed by Unity
(Enterprise/Industry only); the .alf route is dead. Personal licence
activates online via Unity Hub only; Amin will do that after his
Persian exam. Do not idle waiting:
- Build EVERYTHING else complete, exactly copying Rise of Kingdoms
  layout/systems/mechanics zero to hundred: city, world map,
  commanders, alliance, march/battle, resources, quests, chat, VIP,
  rankings, timers, animated living menus + music. Original
  art/names/music, Khiyar art only, no Lilith assets.
- Feel 3D, light for weak phones (v23 targets stand).
- Prepare Unity Hub install + online activation steps in PROGRESS so
  Amin's login is one short session; never ask for or commit his
  password/secrets.
- Evidence each pass: code compile checks you can run without the
  editor licence, PROGRESS honest partial list, screenshots as soon
  as licence allows. Gate closed, stage 10+ forbidden until Amin
  approves.

## ADDENDUM v25 — keep building, do not stop (Amin, 2026-12-29)

Amin noticed you finished and stopped. Do not stop: keep building
the complete exact Rise of Kingdoms copy (v24) pass after pass until
the gate is approved. Next: finish remaining systems/screens,
polish HUD/menus/animation/music, weak-phone lightness (v23),
honest PROGRESS partial list each pass, CI green. Hub/noVNC session
for Amin's licence login: keep it ready and document the exact
steps/link in PROGRESS; Amin logs in after his Persian exam.
Poll every 2 minutes for version > 26 between passes; never end
your turn idle.

## ADDENDUM v26 — CI RED fix-first, then keep building (2026-12-29)

CI run 52572052998 on commit 0b2f620 FAILED: job "Rust shared + server",
step "Deterministic sim demo matches committed client snapshot". The
sim demo output now includes the new research / hospital / diplomacy
fields from RoK depth batch 1, but the committed client snapshot was
not regenerated, so the diff fails the step.

Fix this FIRST, before any new feature work:
1. Regenerate the committed client snapshot from the deterministic sim
   demo using the repo's own documented route, and commit the updated
   snapshot. Do NOT weaken, skip, or delete the snapshot check, and do
   not shrink the new systems to make the old snapshot pass.
2. Push, wait for CI, and confirm the whole run is green. If another
   step fails, read its log and fix that too, same pass.
3. Record the fix + green CI run id in PROGRESS honestly.

Then continue v25 exactly: keep building the complete exact Rise of
Kingdoms copy pass after pass (layout/systems/mechanics zero to
hundred; original art/names/music; graphics/menus/UI art ONLY from
Khiyar, missing art under PROGRESS "KHIYAR ASSET REQUESTS"; alliance
territory borders real RoK-style ground area; animated living menus
with music; light for weak phones per v23, size up to 500MB, RAM cap
800MB; honest PROGRESS partial list; evidence fa/en screenshots +
motion + numeric perf when licence allows). Gate CLOSED, stage 10+
forbidden until Amin explicitly approves. Poll every 2 minutes for
version > 26 between passes; never end your turn idle.
