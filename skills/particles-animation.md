# Skill — Particles & animation

## Rules
- GPUParticles3D with CPUParticles3D fallback: torch/fire, march dust, battle sparks, skill/healing effects, chimney smoke, birds, leaves/petals.
- AnimationPlayer/AnimationTree state machines: march cycles per troop type, idle city life, flag/banner wave, commander skills, construction/upgrade, UI transitions.
- World life: caravans, river boats, scouts, pulsing alliance borders, resource sparkle.
- Frame budgets per tier; object pooling; no per-frame allocations in hot loops.

## Acceptance
- Motion visible in stage screenshots/video evidence, weakest-profile frame time reported, reduced-motion/accessibility setting respected where applicable.
