# Skill — Godot lighting & shaders

## Rules
- One locked sun angle everywhere (sprites + 3D); DirectionalLight3D soft shadows; baked AO under buildings; contact shadows under armies.
- WorldEnvironment: ambient/hemisphere, distance+height fog, tonemapping, subtle glow (torches/gold); day-cycle keyframes dawn/noon/dusk/night, torch/window emissive at night.
- Shaders: drifting cloud shadows, water (normal scroll, fresnel, shore foam), banner cloth wave; every shader has weak-phone fallback.
- Tiers weak/balanced/ultra scale shadow resolution, particles, cloud layer, water, resolution scale; weak tier still royal; 60fps/2GB-RAM gate.

## Acceptance
- Golden screenshots fa/en per tier, frame time on weakest profile in PROGRESS.md, parity notes vs reference bar.
