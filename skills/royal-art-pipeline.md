# 16 — Art pipeline: royal graphics at genre quality (Amin's top priority)

Amin verbatim concern: AI usually does graphics badly; find a real solution so graphics match Rise of Kingdoms quality/feel; time does not matter. This document is that solution. Graphics quality is a hard gate, not a polish pass.

## Principle: never hand-drawn-by-agent shapes
The agent must NOT invent bare shapes, flat mockups, emoji icons or programmer art. Every visual surface is built from, in priority order:
1. Licensed ready isometric assets (CC0 first: Kenney isometric/hexagon packs, OpenGameArt CC0-only, itch.io CC0 packs with licence proof) — recorded in SOURCES.md with URL, licence, date, SHA-256 before use.
2. Procedurally generated original art via scripts (Blender headless renders of original low-poly royal buildings -> isometric sprite atlases with consistent light angle; terrain tiles from noise + hand-tuned palettes).
3. Shader-driven life: animated water, drifting cloud shadows, fog of war, day cycle tint, banner/flag cloth wave, torch/fire particles, dust on marches — Godot shaders with weak-phone fallbacks.
4. Painted-style commander portraits: original characters, consistent royal style guide, generated/commissioned pipeline documented per portrait; no Lilith likenesses.

## Art-direction bible (locked)
- Palette: deep navy/charcoal UI, antique gold trim, crimson banners, sandstone/desert + emerald oasis terrain, parchment panels.
- Architecture: Persian royal — domes, iwans, minaret-like towers, arched gates, glazed turquoise tile accents; cities read instantly at map zoom.
- Lighting: one consistent sun angle for all sprites; baked ambient occlusion; soft drop shadows under buildings/armies; cloud shadows drifting over world map.
- Typography: serious Persian display font (licensed, recorded) + clean UI font; gold-on-dark headings.
- Forbidden: cute/chibi, bright candy colors, emoji icons, flat vector mockups, inconsistent light angles, stretched textures.

## Technical pipeline
- Sprite atlases per category (buildings, troops, terrain, UI), texture compression, mipmaps, anisotropy; atlas budget per scene.
- Isometric tile/chunk renderer with depth sorting, autotile terrain transitions (sand/grass/rock/water edges), river/mountain/pass sets.
- Animation: march cycles per troop type, idle city life (smoke, flags, birds), battle hit flashes/particles, commander skill effects; animation frame budgets for weak phones.
- Quality tiers weak/balanced/ultra: shadows, particles, cloud layer, water shader, resolution scale — weak tier still royal, never ugly.
- Budgets (hard, CI-checked): frame time, draw calls, texture memory, APK size; report per visual stage on weakest profile.

## Screenshot-parity gate (hard)
- Reference: Amin's Persian-version screenshots (commander screen, world map, alliance territory, chat) — used ONLY as quality/feel bar, never copied art/layout trade dress.
- Every visual stage ships side-by-side comparison notes vs the reference bar: density, lighting, palette, readability, life/motion.
- Stage 09 slice: HARD STOP. Amin judges screenshots; if graphics feel cheap/cute/mockup, iterate art stages before any stage 10+ — time does not matter, quality does.
- Golden screenshots fa/en in CI; visual regression fails CI.

## Provenance
Every asset row in SOURCES.md: source, URL, licence + proof, date, SHA-256, modifications. Unlicensed or unclear = blocked, hard error. No Lilith assets/names/art/music ever.
