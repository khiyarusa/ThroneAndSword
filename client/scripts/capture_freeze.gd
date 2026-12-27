extends RefCounted
## Deterministic screenshot freeze (CI golden stability).
## When `--shot=` capture mode is active we pin every time-driven visual
## (2D view clocks, 3D unit clocks, shader TIME uniforms, particles) to one
## canonical timestamp so the same screen renders identically on fast local
## runs and slow CI llvmpipe runs. Live gameplay, motion capture and perf
## measurement are untouched (enabled stays false).

static var enabled: bool = false
static var fixed_time: float = 1.35
