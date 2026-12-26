# Skill — Royal art pipeline

Use for every visual asset/stage. Full rules: `docs/16-art-pipeline.md`.

## Inputs
- Asset brief (category, size on screen, civilization, quality tier), reference-bar notes from Amin screenshots (feel only, never copied art), palette/lighting bible in docs/01 + docs/16.
- Licensed source candidate with URL + licence proof, or procedural-generation script.

## Steps
1. Record provenance first (SOURCES.md: source, URL, licence, date, SHA-256); unclear licence = stop, hard error.
2. Build original art: Blender headless model/render or Material Maker/ArmorPaint PBR; locked sun angle; texel-density standard; no stretched textures (UV checker pass).
3. Pack into category atlas, KTX2, mipmaps; check atlas/texture-memory budget in CI.
4. Integrate in Godot scene with lighting/particles/animation per docs/16; weak/balanced/ultra tiers.
5. Screenshot fa/en from running client; side-by-side parity notes (density, lighting, palette, readability, life/motion); frame time + memory on weakest profile.

## Outputs
- Asset + atlas entry, SOURCES.md row, screenshots/stage-XX/ fa+en, parity notes, budget numbers in PROGRESS.md.

## Acceptance
- Royal/serious, never cute/mockup/emoji; consistent light; readable at map zoom; budgets green; stage 09 hard stop for Amin unchanged.
