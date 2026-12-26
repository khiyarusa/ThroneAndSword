# Throne and Sword (تخت و شمشیر)
Royal, serious MMO strategy game inspired by the genre of Rise of Kingdoms — original world, art, names and code. Persian-first, weak-phone friendly, authoritative Rust server, Godot 4 client.
## Locked rules (verbatim in every prompt)
- Name: **Throne and Sword** (تخت و شمشیر), no suffix, provisional until Amin confirms.
- Genre inspiration only: NO copied Lilith/Rise of Kingdoms assets, names, art, text, music, commander likenesses or UI trade dress. Original art/names/world only; genre mechanics (city, march, alliance) are fine.
- Royal, serious, masculine art direction: deep navy/charcoal, antique gold, crimson, stone, parchment; NEVER cute/chibi/cartoon-goofy, never emoji icons, never mockup shapes.
- Persian (fa, RTL) first-class + English (en) in client and all player-facing text; human copy, no AI-sounding filler, no vertical letter-under-letter text bug.
- Weak-phone budget is a hard gate: 60fps target on 2GB-RAM Android, APK/AAB size budget, texture atlas, LOD, object pooling, no per-frame allocations in hot loops; every visual stage reports frame time + memory on the weakest profile.
- Authoritative server: server owns resources, timers, marches, battles, inventory; client only sends intents. Anti-cheat, rate limits, replay/idempotency keys, audit log from day one.
- Heavy/core logic in Rust (server + shared simulation crate); client Godot 4 (MIT) for Android/Windows/Linux/macOS export; GDScript only for UI glue, performance-critical client systems in Rust via GDExtension where justified and benchmarked.
- First slice stages 00-09 only, then HARD screenshot stop for Amin visual approval. Stage 10+ forbidden without his explicit approval.
- Stage done ONLY with pushed commit + green CI + PROGRESS evidence from the real artifact (running client/server screenshots fa/en, automated playtest, load test where relevant). Never the agent's claim.
- Building agent: DeepSeek V4.1 Flash 1214 free, High thinking, main agent only, NO subagents. Moz supervises, never codes.
- Creator corner about Amin, discreet, in client settings/about.
- No pay-to-win design in v1; no real-money store, no gambling mechanics. Monetization decisions are Amin's alone, later.
- Every asset records source, URL, licence, date, SHA-256; unlicensed assets blocked. Prefer CC0 (Kenney, OpenGameArt CC0-only, Poly Haven, ambientCG) + procedurally generated original art.

## Layout
- `MASTER-PROMPT.md` — the one prompt for the building agent (docs live in this repo root: docs/, docs/stages/, skills/)
- `docs/` main design docs, `docs/stages/stage-00.md`..`stage-59.md`, `skills/` agent skills, `PROGRESS.md` evidence ledger, `SOURCES.md` asset/tool provenance.
