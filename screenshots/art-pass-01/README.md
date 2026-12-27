# Art Pass 1 — evidence pack (stages 00-09 frozen, art-only iteration)

Real running Godot client, 1280x720, weak preset, software llvmpipe on Moz3.
No stage 10+ work, no new gameplay systems; art/presentation iteration only per Moz supervision.

## Screens changed (fa RTL + en)
- `fa.png`, `en.png`: royal shell with painted HUD resource bar, animated profile/power/VIP strip,
  missions card, live chat ticker, ornate gold-trimmed buttons/panels, living backdrop motion.
- `fa_settings.png`, `en_settings.png`: settings + discreet creator corner with rich royal framing.
- `fa_chronicle.png`, `en_chronicle.png`: Rust snapshot chronicle with gold-framed panels.
- `fa_gate.png`, `en_gate.png`: authoritative session gate with rich frames/motion.
- `fa_map.png`, `en_map.png`, `fa_map_overview.png`, `en_map_overview.png`: continuous painted terrain
  (blended biomes, roads, river banks/foam, flowers, mountain snow — no checkerboard grid), dense painted
  props (groves, palms, cypress, rocks, ruins, wildlife), larger feature sprites, painted minimap, round
  action buttons, birds/caravans/water glints/cloud shadows.
- `fa_city.png`, `en_city.png`, `fa_city_live.png`, `en_city_live.png`: continuous painted city ground
  (cobbled plaza, glazed medallion, garden beds, canal banks/foam, paths), 60+ painted props (flowerbeds,
  trees, market stalls, rugs, cargo, citizens, soldiers, horse, camel, lanterns, banners), walking life,
  lantern glows, floating motes, fountain/banners/smoke/birds and live economy counters.
- `fa_commanders.png`, `en_commanders.png`: original human Persian royal commander portraits painted via
  the in-repo 2D illustration pipeline (`scripts/paint_commanders.py`), ornate portrait frame, gold stars,
  skill/talent cards, living backdrop + embers, authoritative progression copy fa/en.
- `fa_battle_map.png`, `en_battle_map.png`: large readable marching columns and two-rank real-time battle
  drawn from the painted batched `battle_atlas.png` (lamellar soldiers, cavalry, archers, barbarians, shields,
  spears, banners, dust, arrows, clash sparks, golden skill burst/ring, commander portrait medallions and
  framed dual health bars with counts). Live battle weak-tier draw calls: 91 (<=150 gate).
- `fa_alliance.png`, `en_alliance.png`: ornate gold-trimmed alliance/chat panels, crest, roster, chat feed,
  live session motion and FA/EN parity.

## Motion evidence (animated GIFs from real client frames)
`motion/living_shell.gif`, `motion/living_chronicle.gif`, `motion/live_gate.gif`, `motion/living_map.gif`,
`motion/living_city.gif`, `motion/living_economy.gif`, `motion/living_commanders.gif`,
`motion/living_battle.gif`, `motion/living_alliance.gif`.

## Numeric weak-tier performance
See `docs/perf/art-pass-01-weak.md` and `docs/perf/art-pass-01-*.json`.
Every screen is within the hard gates: draw calls <= 150, RAM <= 600 MB, texture memory <= 256 MB;
client asset footprint 16.18 MB (target <= 150 MB). Software llvmpipe frame times on Moz3 are reported
honestly; the 60 fps / 2 GB Android device gate still requires Android hardware measurement.

## Provenance
Every new asset/script/generator is recorded in `SOURCES.md` with source, licence (original project-owned),
generator, date and SHA-256; pipeline documented in `docs/16-art-pipeline.md`. No Lilith/Rise of Kingdoms
assets, names, likenesses or UI trade dress; original art and characters only.
