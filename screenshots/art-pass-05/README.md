# Art Pass 5 — royal lush 3D overhaul (pre-approval)

Addresses Amin's Verdict on Art Pass 4: real 3D acknowledged, but the style was
dry/crusader-like and the main systems were not RoK-real.

## Style overhaul (real 3D stays; 2D only UI chrome/icons/portrait frames)

- **Palette & light**: replaced dry beige with saturated royal palette (cobalt and
  turquoise glazed domes, warm ivory/saffron/terracotta walls, crimson banners and
  awnings, bright emerald foliage, turquoise water, popping antique gold). Warm
  golden sun + cool fill + stronger shadows + ACES grading.
- **New enamel dome shader** (`client/assets/3d/royal_enamel.gdshader`): glossy
  cobalt/turquoise domes with soft gold girih lattice instead of zebra stripes.
- **City**: lush painted ground (2304×1152, tile −6..18) with turquoise canal ring,
  marble bridges, formal gardens, flower parades, orchards, crop fields, meadows;
  real 3D canal water + 3 fountains; denser domed palace/quarters, bazaars with
  striped awnings and hanging lanterns, flower beds, palms/cypress/fruit trees,
  pavilions, lanterns, animated 3D citizens in varied robes, guards, archers,
  camels, fountain sparks, gate fires, smoke.
- **World map**: repainted lush 3072×1574 ground (savanna/grass/flowers, mossy
  highlands, turquoise lakes/rivers with animated 3D water quads), larger more
  ornate 3D governor cities with glazed bands/flags/fountains, 260 3D trees,
  painted minimap, restyled larger gold-trimmed plates, dynamic resource nodes
  and alliance flags, dynamic player city plate (name + alliance tag).
- **Commanders**: completely rebuilt 3D bust (realistic proportions, sculpted
  stern face/beard/eyes, layered turban rolls or pointed royal helmet, lamellar
  cuirass, gold pauldrons, cloak, twin banners, jewel, shamshir hilt, pedestal)
  with warm key + cool rim portrait lights; roster thumbnails are rendered at
  runtime from the same 3D busts (no 2D painted commander sprites remain).
- **Battle**: refined 3D infantry/archer/cavalry/barbarian figures with plumed
  turbans, shields, spears, capes; 3D mounted royal commander and barbarian
  chieftain in melee; real-time battle preserved.
- **Shell**: live 3D royal city backdrop with drifting camera, active citizens,
  guards/camels behind the menu, plus royal vignette shader for readable copy.
- **Determinism**: `--shot` capture freezes all time-driven visuals (2D clocks, 3D
  unit clocks, shader TIME via `anim_time`, fixed-seed particles) to a canonical
  timestamp so goldens are identical on fast local runs and slow CI llvmpipe.

## Evidence

- `screenshots/stage-00..08` + `screenshots/stage-09` refreshed fa/en golden pack.
- `screenshots/art-pass-05/turntable_city.gif` — orbit/turntable frames around the
  real 3D city (proves geometry/depth/shadows from multiple angles).
- Turntable stats from the real run: `TURNTABLE_STATS mode=city meshes=28
  triangles=139184 materials=14` (real 3D meshes, MultiMesh units, merged buckets).
- Motion GIFs refreshed for every screen in `screenshots/stage-0*/motion/`.
- Weak perf JSONs: `docs/perf/parity-01-*.json` + summary `docs/perf/parity-01-weak.md`.
- Provenance/SHA-256 appended in `SOURCES.md`.

## Honest status

This is the strongest art iteration so far (lush saturated royal 3D, living
scenes, ornate 3D commanders), but reference parity with Amin's screenshots is
Amin's call alone. No stage 10+ work has been started.
