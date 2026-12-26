# Skill — LOD & performance

## Rules
- MultiMesh instancing for trees/rocks/troops; mesh LOD + visibility ranges; distance culling; chunk streaming on world map.
- Object pooling for particles/projectiles/units; no per-frame allocations; atlas + KTX2 texture budgets CI-checked.
- Profile on weakest target (2GB-RAM Android): frame time, draw calls, texture memory, APK size reported every visual stage.
- Quality tiers weak/balanced/ultra degrade effects, never readability or royal feel.

## Acceptance
- Budgets green in CI, numbers in PROGRESS.md, golden screenshots fa/en per tier.
