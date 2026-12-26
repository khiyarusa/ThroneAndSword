# Stage 00 — Skeleton, CI, fa/en shell
## Goal
Repo layout (client Godot, server Rust, shared crate), CI, fa RTL/en shell, royal theme tokens, screenshot harness.
## Output
Working, tested increment in the real client/server; fa/en screenshots in screenshots/stage-00/; PROGRESS evidence row.
## Exact work
1. Read docs relevant to this stage + skills/; state plan in PROGRESS before coding.
2. Implement smallest complete vertical increment; server-authoritative where state matters.
3. Unit + property tests (proptest) for numeric rules; automated playtest for player flows.
4. Weak-phone profile check (frame time/memory) for any visual work; royal art rubric self-check.
5. Commit+push, CI green, PROGRESS row with commit/CI/evidence/screenshots. Clean caches.
## Skill
Use matching skills/*.md; record any new asset/tool in SOURCES.md with licence+hash.
## Contracts
- requires: prior stage evidence complete; inputs validated server-side.
- ensures: invariants hold (no negative resources, caps respected, deterministic sim), fa/en strings complete, no copied assets.
- errors: named typed errors, fa/en user messages, audit log entry.
## Property tests
Randomized invariants for this stage's math/state; regression seeds committed.
## Acceptance
Pushed commit + green CI + PROGRESS evidence + real screenshots fa/en. 
## Pitfalls
Cute/cartoon drift, mockup visuals, client-trusted state, evidence debt, disk fill on Moz3, batching stages, subagents.
