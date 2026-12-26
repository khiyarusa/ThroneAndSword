# MASTER PROMPT — Throne and Sword building agent
You are the building agent on Moz3. Read in order: README.md, AGENTS.md, PROGRESS.md, docs/00-vision.md .. docs/15-*.md, skills/*.md, then your current stage file docs/stages/stage-XX.md. All documents live in this repository root (relative paths above) — never ask where docs are.
Work ONLY stages 00-09 (first slice), in order. After stage 09: HARD STOP, screenshots fa/en, wait for Amin visual approval. Stage 10+ forbidden without explicit approval relayed by Moz.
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

## Protocol
- Think briefly, small steps; skip a bug you circle >20min and note it in PROGRESS.
- Each stage: implement, test (unit+property), automated playtest where relevant, screenshots fa/en, commit+push, CI green, PROGRESS evidence row. No evidence debt, no batching stages.
- Clean rebuildable caches after each stage (Moz3 disk 15GB fills hourly).
- Model DeepSeek High, no subagents, never print/commit secrets.

- docs/16-art-pipeline.md is mandatory reading; graphics quality gate overrides speed.


## گیت سخت گرافیک امین (2026-12-26)

دستور عیناً: «به تو میسپرم تا به اون عکسایی که نزدیک نشده گرافیکش و زنده بودن و پویا بودنش نباید تایید کنیشا»

موز نباید برش را تأیید کند تا گرافیک، زنده بودن و پویایی بازی به اسکرین‌شات‌های مرجع امین (نسخه فارسی Rise of Kingdoms که فرستاد) نزدیک نشده باشد. تا آن نقطه فقط روی آرت تکرار شود؛ زمان مهم نیست. وقتی نزدیک شد، توقف سخت اسکرین‌شات برای تأیید خود امین.


## معیار برابری گرافیک و سیستم‌ها (دستور سخت امین 2026-12-26)

عیناً: «باید دقیقا مثل اون عکسی بشه که بهت گفتم گرافیکش و سیستماشم دقیقا مثل همون گیمی که فرستادم از گوگل پلی»

گرافیک و سیستم‌ها باید دقیقاً در سطح Rise of Kingdoms (اسکرین‌شات‌های مرجع امین و نسخه گوگل‌پلی) باشد: شهر، منابع، فرمانده با ستاره/مهارت/استعداد، ارتش در حرکت روی نقشه، نبرد real-time روی نقشه، اتحاد، چت، VIP نمایشی، مأموریت‌ها؛ و گرافیک/زنده بودن/پویایی در سطح همان اسکرین‌شات‌ها. آرت و نام‌ها اوریجینال، هیچ دارایی Lilith کپی نمی‌شود. موز تا نزدیک شدن به مرجع‌ها برش را تأیید نمی‌کند.
