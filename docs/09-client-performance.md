# 09-client-performance

Weak-phone budgets: fps, frame time, memory, APK size, texture atlas, pooling, presets weak/balanced/ultra, profiling gates in CI.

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

## Requirements
- requires: inputs/state preconditions named per system; ensures: postconditions + invariants; errors: named, typed, user-visible fa/en.
- Property tests for every numeric/economic/combat rule; screenshot evidence fa/en for every visual surface.
- Acceptance: real artifact demo + CI green + PROGRESS row; no mockups, no invented assets.


## دستور امین: خیلی سبک + گرافیک و انیمیشن خفن (2026-12-26)

عیناً: «فقط باید خیلی سبک و با گرافیک و انیمشن های خیلی خفن بسازیمش»

بودجه‌های عددی سخت و معیار پذیرش انیمیشن در `docs/16-art-pipeline.md` (بخش «سبک + گرافیک و انیمیشن خفن») قفل شده‌اند: 60fps هدف روی اندروید 2GB RAM، RAM کلاینت weak ≤ 600MB، دانلود اولیه هدف ≤ 150MB و سقف 250MB، شروع سرد ≤ 3 ثانیه، draw call صحنه‌ی شلوغ weak ≤ 150، گزارش عددی هر مرحله‌ی بصری در PROGRESS، و شواهد حرکت (ویدیو/GIF مارش، زندگی شهر، نبرد) علاوه بر اسکرین‌شات. سبکی و گرافیک/انیمیشن خفن هر دو شرط تأییدند؛ یکی فدای دیگری نمی‌شود.
