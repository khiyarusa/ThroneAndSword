# Skill — PBR texture pipeline

Tools: Material Maker (MIT), ArmorPaint (zlib), Blender (GPL) baking, Krita (GPL), glTF Transform/meshoptimizer/Draco, KTX2. Pin versions+licences+hashes in SOURCES.md at stage 00.

## Rules
- Every surface: BaseColor + Normal (OpenGL +Y) + ORM (AO/Roughness/Metallic packed); Height/Emissive optional (torches, windows).
- Procedural tileable sets first (stone, sand, glazed turquoise tile, parchment, roof); CC0 sources only (ambientCG, Poly Haven, Kenney) with provenance rows.
- Texel-density standard per category; UV checker pass; no stretched textures.
- Trim sheets for architecture (arches, tile bands, gold trim); atlases per category; mipmaps + anisotropy; KTX2 compression; CI texture-memory budget.
- Terrain splat/autotile transitions + detail normal + macro variation noise against tiling repetition.

## Acceptance
- Screenshot rubric pass fa/en, budget numbers in PROGRESS.md, provenance complete; unlicensed = blocked.
