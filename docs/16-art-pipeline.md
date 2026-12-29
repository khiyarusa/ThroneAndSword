# 16 — Art pipeline: royal graphics at genre quality (Amin's top priority)

Amin verbatim concern: AI usually does graphics badly; find a real solution so graphics match Rise of Kingdoms quality/feel; time does not matter. This document is that solution. Graphics quality is a hard gate, not a polish pass.

## Principle: never hand-drawn-by-agent shapes
The agent must NOT invent bare shapes, flat mockups, emoji icons or programmer art. Every visual surface is built from, in priority order:
1. Licensed ready isometric assets (CC0 first: Kenney isometric/hexagon packs, OpenGameArt CC0-only, itch.io CC0 packs with licence proof) — recorded in SOURCES.md with URL, licence, date, SHA-256 before use.
2. Procedurally generated original art via scripts (Blender headless renders of original low-poly royal buildings -> isometric sprite atlases with consistent light angle; terrain tiles from noise + hand-tuned palettes).
3. Shader-driven life: animated water, drifting cloud shadows, fog of war, day cycle tint, banner/flag cloth wave, torch/fire particles, dust on marches — Godot shaders with weak-phone fallbacks.
4. Painted-style commander portraits: original characters, consistent royal style guide, generated/commissioned pipeline documented per portrait; no Lilith likenesses.

## Art-direction bible (locked)
- Palette: deep navy/charcoal UI, antique gold trim, crimson banners, sandstone/desert + emerald oasis terrain, parchment panels.
- Architecture: Persian royal — domes, iwans, minaret-like towers, arched gates, glazed turquoise tile accents; cities read instantly at map zoom.
- Lighting: one consistent sun angle for all sprites; baked ambient occlusion; soft drop shadows under buildings/armies; cloud shadows drifting over world map.
- Typography: serious Persian display font (licensed, recorded) + clean UI font; gold-on-dark headings.
- Forbidden: cute/chibi, bright candy colors, emoji icons, flat vector mockups, inconsistent light angles, stretched textures.

## Technical pipeline
- Sprite atlases per category (buildings, troops, terrain, UI), texture compression, mipmaps, anisotropy; atlas budget per scene.
- Isometric tile/chunk renderer with depth sorting, autotile terrain transitions (sand/grass/rock/water edges), river/mountain/pass sets.
- Animation: march cycles per troop type, idle city life (smoke, flags, birds), battle hit flashes/particles, commander skill effects; animation frame budgets for weak phones.
- Quality tiers weak/balanced/ultra: shadows, particles, cloud layer, water shader, resolution scale — weak tier still royal, never ugly.
- Budgets (hard, CI-checked): frame time, draw calls, texture memory, APK size; report per visual stage on weakest profile.

## Screenshot-parity gate (hard)
- Reference: Amin's Persian-version screenshots (commander screen, world map, alliance territory, chat) — used ONLY as quality/feel bar, never copied art/layout trade dress.
- Every visual stage ships side-by-side comparison notes vs the reference bar: density, lighting, palette, readability, life/motion.
- Stage 09 slice: HARD STOP. Amin judges screenshots; if graphics feel cheap/cute/mockup, iterate art stages before any stage 10+ — time does not matter, quality does.
- Golden screenshots fa/en in CI; visual regression fails CI.

## Provenance
Every asset row in SOURCES.md: source, URL, licence + proof, date, SHA-256, modifications. Unlicensed or unclear = blocked, hard error. No Lilith assets/names/art/music ever.

## Amin graphics directive (2026-12-26, verbatim)
«حله فقط خیلی حرفه ای و تمیز و مرتب و با کیفیت بنویس ابزار های مورد نیاز برای ساخت تکستچر سه بعدی و خلاصه گرافیک بالا و نور پردازی و جزعیات گرافیکی فراوان و پویا و خلاصه حرکت و ... رو توجه کن اسکیل و ایناهم فکر کن به همچی خلاصه»

## Named ready tools (pin exact version + licence + SHA-256 in SOURCES.md at stage 00; never fabricate)
- Godot 4 (MIT): client, PBR materials, DirectionalLight3D + shadows, WorldEnvironment (fog, ambient, tonemap, glow), GPUParticles3D/CPUParticles3D, AnimationPlayer/AnimationTree, MultiMesh instancing, LOD (visibility ranges / mesh LOD), Mobile/Compatibility renderer tiers.
- Blender (GPL, headless): original royal buildings/props, UV unwrap, Cycles/EEVEE baking (AO, normal, curvature), isometric sprite renders at locked sun angle, Geometry Nodes scatter (trees/rocks/grass).
- Material Maker (MIT, Godot-based): procedural tileable PBR (stone, sand, glazed turquoise tile, parchment, roof), exports Godot-ready maps.
- ArmorPaint (zlib source; build from source free): 3D PBR painting of hero assets, ORM channel packing for Godot/glTF.
- Krita (GPL): hand-painted texture/portrait cleanup, normal-map touch-up.
- glTF Transform + meshoptimizer + Draco (MIT/Apache): mesh/texture optimization, KTX2/Basis texture compression, validation in CI.
- Texture sources CC0 only: ambientCG, Poly Haven, Kenney; per-asset source/URL/licence proof/date/SHA-256. No Lilith art ever.
- Rejected: Quixel Mixer (discontinued), Substance (paid subscription; only if Amin approves purchase).

## Texture pipeline (hard rules)
- Every surface PBR set: BaseColor + Normal (OpenGL +Y) + ORM (AO/Roughness/Metallic packed) + optional Height/Emissive (torches, windows).
- Texel-density standard per category; no stretched textures (CI screenshot rubric + UV checker pass).
- Atlases per category (buildings/troops/terrain/UI), mipmaps, anisotropy, KTX2 compression, atlas memory budget per scene, CI-checked.
- Trim sheets for architecture (arches, tile bands, gold trim) reused across buildings for density without memory blow-up.
- Terrain: splat/autotile transitions sand/grass/rock/water, detail normal, macro variation noise to kill tiling repetition.

## Lighting (hard rules)
- One locked sun angle everywhere (sprites + 3D), directional light with soft shadows, baked AO under buildings, contact shadows under armies.
- WorldEnvironment: ambient/hemisphere, fog (distance + height), tonemapping, subtle glow for torches/gold; day-cycle tint keyframes (dawn/noon/dusk/night) with torch/window emissive at night.
- Cloud shadows drifting over world map (shader), water shader (normal scroll, fresnel, shore foam), banner cloth-wave shader.
- Quality tiers weak/balanced/ultra: shadow resolution, particles, cloud layer, water, resolution scale; weak tier still royal, never ugly; 60fps / 2GB-RAM gate.

## Dynamic detail & movement
- Particles: torch/fire, dust on marches, battle hit sparks, healing/skill effects, smoke from chimneys, birds, falling leaves/petals in city.
- Animation: march cycles per troop type, idle city life, flag/banner wave, commander skill effects, building upgrade/construction animation, UI panel transitions; AnimationTree state machines, frame budgets for weak phones.
- World life: caravans on roads, boats on rivers, scout movement, alliance territory borders pulsing, resource-node sparkle.
- Instancing (MultiMesh) for trees/rocks/troops; LOD + distance culling + object pooling; no per-frame allocations.

## Stage acceptance additions (visual stages 03-09 and later)
- Screenshot parity vs Amin reference bar: density, lighting, palette, readability, life/motion — side-by-side notes every visual stage.
- Golden screenshots fa/en + visual regression in CI; frame time/memory/draw calls/texture memory reported on weakest profile.
- Stage 09 HARD STOP unchanged: Amin judges; cheap/cute/mockup = iterate art, time does not matter.


## گیت سخت گرافیک امین (2026-12-26)

دستور عیناً: «به تو میسپرم تا به اون عکسایی که نزدیک نشده گرافیکش و زنده بودن و پویا بودنش نباید تایید کنیشا»

موز نباید برش را تأیید کند تا گرافیک، زنده بودن و پویایی بازی به اسکرین‌شات‌های مرجع امین (نسخه فارسی Rise of Kingdoms که فرستاد) نزدیک نشده باشد. تا آن نقطه فقط روی آرت تکرار شود؛ زمان مهم نیست. وقتی نزدیک شد، توقف سخت اسکرین‌شات برای تأیید خود امین.


## معیار برابری گرافیک و سیستم‌ها (دستور سخت امین 2026-12-26)

عیناً: «باید دقیقا مثل اون عکسی بشه که بهت گفتم گرافیکش و سیستماشم دقیقا مثل همون گیمی که فرستادم از گوگل پلی»

گرافیک و سیستم‌ها باید دقیقاً در سطح Rise of Kingdoms (اسکرین‌شات‌های مرجع امین و نسخه گوگل‌پلی) باشد: شهر، منابع، فرمانده با ستاره/مهارت/استعداد، ارتش در حرکت روی نقشه، نبرد real-time روی نقشه، اتحاد، چت، VIP نمایشی، مأموریت‌ها؛ و گرافیک/زنده بودن/پویایی در سطح همان اسکرین‌شات‌ها. آرت و نام‌ها اوریجینال، هیچ دارایی Lilith کپی نمی‌شود. موز تا نزدیک شدن به مرجع‌ها برش را تأیید نمی‌کند.


## سبک + گرافیک و انیمیشن خفن (دستور سخت امین 2026-12-26)

عیناً: «فقط باید خیلی سبک و با گرافیک و انیمشن های خیلی خفن بسازیمش»

این دو با هم‌اند، نه به جای هم: بازی باید روی گوشی ضعیف خیلی سبک و سریع باشد و هم‌زمان گرافیک و انیمیشن در سطح اسکرین‌شات‌های مرجع امین داشته باشد. سبک‌سازی هرگز بهانه‌ی گرافیک ارزان، موکاپ یا گوگولی نیست؛ و گرافیک خفن هرگز بهانه‌ی سنگینی، لگ یا دانلود بزرگ نیست. اگر هر دو با هم نرسیدند، برش تأیید نمی‌شود و فقط روی بهینه‌سازی + آرت تکرار می‌شود؛ زمان مهم نیست.

### بودجه‌های عملکرد (سخت، CI-checked، روی پروفایل ضعیف)
- گوشی ضعیف مرجع: اندروید 2GB RAM. تیر weak روی آن 60fps هدف، بدترین صحنه‌ی شلوغ نقشه/نبرد حداقل 30fps پایدار بدون افت ناگهانی؛ frame time p95 ≤ 16.6ms در صحنه‌ی معمولی.
- حافظه: RAM کلاینت در تیر weak ≤ 600MB؛ texture memory ≤ 256MB؛ هیچ نشت حافظه در جلسه‌ی 30 دقیقه‌ای (تست خودکار).
- دانلود/نصب: دانلود اولیه APK/AAB هدف ≤ 150MB، سقف سخت 250MB؛ دارایی‌های اضافی فقط دانلود تدریجی اختیاری داخل بازی با نمایش حجم؛ نصب نهایی و حجم کش گزارش شود.
- شروع سرد تا نقشه‌ی قابل بازی ≤ 3 ثانیه روی پروفایل ضعیف (بعد از اولین اجرا)؛ لودینگ بدون فریز UI.
- رندر صحنه‌ی شلوغ weak: draw call ≤ 150، ذرات هم‌زمان سقف‌دار per-tier، سایه/ابر/آب با fallback سبک؛ MultiMesh/instancing، LOD، culling، atlas و KTX2 اجباری؛ هیچ allocation در hot loop.
- شبکه/باتری: تیک و پهنای باند کم‌مصرف، بدون polling پرتکرار؛ گرمای گوشی در جلسه‌ی طولانی گزارش شود.
- هر مرحله‌ی بصری گزارش عددی می‌دهد: fps و frame time p50/p95، RAM، texture memory، draw call، حجم APK/AAB — روی پروفایل ضعیف، در PROGRESS. عدد نیست = مرحله تمام نیست.

### پذیرش انیمیشن (سخت، هر مرحله‌ی بصری)
- حرکت ارتش: چرخه‌ی مارش نرم per troop type، جهت‌گیری درست روی نقشه، گردوخاک، بدون سر خوردن/پرش فریم؛ سرعت مارش با انیمیشن هم‌خوان.
- زندگی شهر/نقشه: پرچم و بنر موج‌دار، دود دودکش، آتش/مشعل، پرنده، کاروان و قایق، برق منابع؛ هیچ صحنه‌ی مرده و ثابت.
- نبرد: ضربه و فلش برخورد، ذرات مهارت فرمانده، مرگ/عقب‌نشینی خوانا، بدون گم شدن واحدها در شلوغی.
- UI: گذار پنل‌ها و دکمه‌ها نرم و 60fps با easing؛ هیچ پرش ناگهانی، هیچ متن عمودی حرف‌به‌حرف.
- کیفیت حرکت: anticipation و follow-through در مهارت‌ها و ساخت/ارتقای ساختمان؛ انیمیشن‌ها loop تمیز بدون برش محسوس.
- شواهد: علاوه بر اسکرین‌شات fa/en، ضبط کوتاه حرکت (ویدیو/GIF) از مارش، زندگی شهر و نبرد در هر مرحله‌ی بصری؛ موز حرکت را می‌بیند، فقط عکس ثابت کافی نیست.
- بودجه‌ی انیمیشن per-tier: تعداد فریم/استخوان/ذره سقف‌دار؛ تیر weak همان حس سلطنتی و زنده را با ذره و سایه‌ی کمتر نگه می‌دارد، نه با حذف زندگی صحنه.


## Art Pass 1 — painted 2D illustration pipeline (2026-12-27)
- Commander portraits: `scripts/paint_commanders.py` builds each original royal Persian commander from layered vector shapes + clipped numpy light/mask shading (skin planes, eye sockets, cheek/forehead highlights, nose planes, stern lips, layered beard strands, lamellar armour, pauldrons, turban/helmet, jewel, rim light), painted citadel/banner/dust backdrop, Kuwahara oil-paint pass, brush grain and filmic grade at 3x supersample -> 512x512. Build-time only (Pillow+numpy); client ships PNGs. Four original characters, no Lilith likeness/name/trade dress. Provenance + SHA-256 in SOURCES.md.
- World/city ground: `scripts/gen_world_ground.py` (world, from authoritative map_demo.json) and `scripts/gen_city_ground_world.py` (city layout) paint one continuous pre-blended isometric ground image per scene (domain-warped biome blending, road edges, river banks/foam, cobble/plaza/garden detail, no checkerboard tile grid); the renderer draws it as one texture rect for weak phones.
- Map/city props: `scripts/gen_map_props.py` and `scripts/gen_city_props.py` generate original painted prop sprites (trees/cypress/flowers/rocks/reeds/ruins/wildlife; banners/lanterns/crates/rugs/market stalls/citizens/soldiers/horse/camel/statue) packed into local atlases with SHA-256 rows in SOURCES.md.
- Battle/march presentation (`client/scripts/world_map_view.gd`): large multi-figure columns and two-rank battles with detailed painted soldiers (helm/cuirass/shield/spear/cape), cavalry, barbarians, banners, commander portrait medallions, dust, arrows, clash sparks, rotating golden skill rings, health bars with counts and round counter.
- HUD/UI: `scripts/gen_ui_assets.py` generates 9-slice gold-trimmed navy/crimson panels/buttons, round action buttons, painted resource/power/VIP/gem/quest/chat/mail icons packed into `icons_atlas.png` (AtlasTexture batching), avatar medallion frame, HUD bar; applied through the Godot theme plus display-only royal resource bar, profile/power/VIP strip, missions card, live chat ticker and painted-texture map minimap (`client/scripts/minimap.gd`, `scripts/gen_minimap.py`).
- Weak-phone batching: `scripts/pack_scene_atlases.py` merges map/city rendered sprites with painted props into one `scene_atlas.png` per scene; main-menu shell nodes and HUD are hidden while opaque overlays are open so per-screen draw calls stay <=150 (art pass 1: shell 71, chronicle 108, map 100, city 141, commanders 146, alliance 81).
- UI ornaments: `scripts/gen_ui_assets.py` generates 9-slice gold-trimmed navy/crimson panels and buttons, painted resource/power/VIP/quest/chat icons and medallion frames, applied through the Godot theme so every existing slice screen shares the rich royal frame language.

## Art Pass 1 addendum — battle/march sprite atlas
- `scripts/gen_battle_sprites.py` paints all live-map military units and FX into one 2048x768
  `client/assets/map/battle_atlas.png` (22 original sprites: royal infantry/archer/cavalry facing both
  directions, barbarian raiders, royal/barbarian banners, gold command ring, skill burst, glow, spark, dust,
  arrow, slash, portrait medallion frame, scorched ground, solid UI fill). 3x supersample painted shapes,
  layered armour/cloth/fur, face/beard/helm detail, baked contact shadows, canvas grain.
- `world_map_view.gd` draws every march/battle element as batched atlas regions (`_bsp`, `_bsolid`) instead of
  per-shape vector primitives: the live battle screen dropped from ~480 draw calls to ~91 on the weak tier
  while keeping full animated motion (marching soldiers, cavalry, clash sparks, arrows, skill burst, healing/
  health bars, commander medallion, dust, banners).
- Battle/march portrait medallions use the single `medallion_frame` sprite from the battle atlas; commander
  textures are drawn only inside the medallion aperture.

## Art Pass 2 — densified kingdom map, minimap, city plates, commander fit (2026-12-27)
- Authoritative kingdom (`shared/src/world.rs` -> `client/data/map_demo.json`): 11 named governor cities with alliance tags, 22 extra resource nodes/villages/watchtowers/oases, expanded explored frontier (23 tiles), roads and trade-caravan routes to cities; deterministic snapshot CI-diffed.
- World rendering (`world_map_view.gd`): governor cities as full city sprites with smoke/pulse/name plates, city label plates with gold bevel, denser tile props (forests/flowers/rocks/ruins/wells/deer), continuous painted ground regenerated from the new snapshot (`gen_world_ground.py`).
- Minimap (`gen_minimap.py` -> 340x348 `minimap.png`): hand-painted parchment/chart look with elevation-shaded terrain, water glints, forest clumps, roads, royal crest, governor-city crests + flags, barbarian tents, node icons, soft fog dimming (no empty black box).
- City (`city_view.gd` + `gen_city_ground_world.py`): added houses/market/palm groves/towers and 25+ painted props; name plates laid out with collision-free candidate slots and drawn above all sprites/life layers (no clipped or overlapping labels).
- Commanders UI (`main_menu.gd`): roster/hero/detail columns resized and clipped text/overflow rules added so attributes, actions, skills and talents fit 1280x720 with no right-edge clipping; skill/talent buttons keep readable minimum widths.
- Battle capture determinism: `capture_screenshots.sh` uses slower battle tick + short wait, and the screenshot CLI picks the next open camp when a previous language already cleared camp 1 (`main_menu.gd`), so fa/en both capture an active battle.
- Weak perf report: `docs/perf/art-pass-02-weak.md` (<=150 draw calls on all changed screens, RAM ~78 MB, textures ~81 MB, assets 16.23 MB).


## Art Pass 5 — royal lush 3D overhaul + deterministic captures (2026-12-28)
- **Verdict addressed**: Amin acknowledged real 3D but flagged the slice as dry / crusader-like; style overhaul targets saturated royal/lush/lively scenes (crimson, teal, royal blue, antique gold, emerald gardens, turquoise water, warm golden light + soft shadows).
- **Shaders**: new `client/assets/3d/royal_enamel.gdshader` (glossy cobalt/turquoise dome with soft gold girih lattice); tuned `royal_surface`, `royal_glaze`, `royal_water`, `royal_flag`, `royal_ground` (all accept `anim_time` override for deterministic captures; live gameplay uses `TIME`).
- **City**: `scripts/gen_city_ground_world.py` repainted to 2304x1152 over tile −6..18 (canal ring at 10.86..12.18, lush outer gardens/flowers/fields, mosaic plaza medallion); `royal3d_scenes.gd` build_city uses authoritative grid positions from snapshot, adds canal water quads, marble bridges, 3 fountains, bazaar awnings, flower beds, lanterns, pavilions, outer palms/gardens and 3D life (varied-robe citizens, guards, archers, camels).
- **World map**: `scripts/gen_world_ground.py` repainted 3072x1574 (savanna/emerald fields/flowers, mossy rock, vivid water); 3D water quads, larger more ornate cities, 260 trees placed clear of city footprints, restyled plates, dynamic resource-node rings + alliance flags + player-city name/alliance plate overlay.
- **Commanders**: `royal3d_figures.gd` add_commander_bust rebuilt (heroic proportions, stern sculpted face, layered beard, wrapped turban rolls / pointed helmet, lamellar plates, pauldrons, cloak, gold chain, shamshir hilt, pedestal); portrait key+rim OmniLights; roster thumbnails rendered at runtime from the same 3D busts (`_render_roster_3d`).
- **Battle figures**: refined 3D infantry/archer/cavalry/barbarian + 3D mounted royal commander and barbarian chieftain in melee.
- **Shell**: live 3D royal city backdrop (`_setup_shell_bg`) behind the main menu with active citizens/guards/camels, plus `shell_vignette.gdshader` for copy legibility.
- **Deterministic golden captures**: `client/scripts/capture_freeze.gd` pins 2D view clocks, 3D unit clocks, shader time and fixed-seed particles to `fixed_time=1.35` whenever `--shot=` capture mode is active; gameplay, motion GIFs and perf runs are untouched.
- **Evidence**: refreshed stage-00..09 fa/en screenshots + goldens, `screenshots/art-pass-05/` (turntable_city.gif + README), refreshed motion GIFs, weak perf `docs/perf/parity-01-*.json` / `docs/perf/parity-01-weak.md`. Honest status: much closer, but not self-approved; Amin's visual judgment is the gate.

## Art Pass 6 — de-toy material pass + heroic 3D commander rebuild + shell/crest (2026-12-28)
- **Verdict addressed (Moz NOTE 22)**: Art Pass 5 was still too toy/neon; commanders failed hardest (small cartoon bust, cake turban), city/map read as oversaturated neon-green diorama with tiny cluttered buildings, shell overlay hid the live city and crest was cartoonish.
- **Commanders (`royal3d_figures.gd`, `royal3d_scenes.gd`, `mesh_batch.gd`, `main_menu.gd`)**:
  - New procedural mesh primitives in `mesh_batch.gd`: elliptical lathe cross-sections (`xz_scale`), tilted box (`add_box_rot`), smooth ellipsoid (`add_ellipsoid`) and swept tube/torus (`add_torus`) for wrapped cloth rolls, halo rings, beaded rims and curved geometry.
  - `add_commander_bust` rebuilt for chest-up heroic realism: sculpted stern face (deep-set hooded eyes, low heavy angled brows, aquiline nose, cheek/brow planes, stern mouth, thick moustache), full sculpted beard with layered strands, wrapped **tilted cloth-roll turban** in deep crimson/brocade (no stacked white cake discs) with gold-thread band, jewelled cartouche, pearl studs and a modelled swept feather aigrette; pointed Mamluk steel helmet variant with gold inlay, nasal bar, mail aventail and turban wrap; connected thin lamellar cuirass plates with gold row edges, sun medallion, embroidered baldric, layered steel/gold pauldrons with tassels, fur-trimmed crimson cloak.
  - Portrait scene rebuilt: dark iwan arch with engraved antique-gold halo rings, crimson drapery folds on both sides, gold braziers with fire particles, warm key + cool rim + warm kicker + hair light, low sun / cool ambient, matte cloth/stone and reduced-spec metal/antique-gold materials. Camera reframed chest-up (`center y=2.16, ortho 3.24`, 640x640 viewport; roster thumbnails 320x320 from the same busts).
- **City / world map (`royal3d_models.gd`, `royal3d_scenes.gd`, `royal3d_stage.gd`, shaders, ground painters)**:
  - Palette de-neon: ground painters repainted to natural olive/sage gardens, warm sand/terracotta paths, muted teal water, wheat/olive fields, calmer flecks and a mild painterly blur; world map ground repainted to warm savanna/olive/muted teal with softer roads and farmland; territory overlay alpha cut roughly in half with muted alliance borders; map node/city glow rings toned down.
  - Models palette shifted to warm sandstone, antique gold, deep crimson, muted turquoise/cobalt glazes; `royal_enamel` lighter/less zebra lattice; `royal_water`/`royal_surface` lower glare/emission; stage lighting warmed with ACES exposure 0.92, saturation 0.86, softer shadows (0.66), subtle depth fog and lifted ambient.
  - City: hero buildings enlarged (keep 1.58, farm 1.32, lumber 1.26, quarry 1.18, gold mine 1.26, barracks 1.30), house count cut 17 -> 10 and enlarged, markets 4 -> 2, fountains 3 -> 2, flower beds/bushes/crates/poles trimmed, walls raised to 0.64; compact 13px city name plates with smaller candidates so plates no longer swamp the keep.
  - Map: governor cities enlarged (`royal 1.34`, `player 0.90 + level*0.046`), tree cap 205, cleaner plates over larger readable cities.
- **Shell (`shell_vignette.gdshader`, `main_menu.gd`, `scripts/gen_emblem_royal.py`)**:
  - Vignette alpha cut to a light edge/top/bottom frame plus localized title seat (base 0.02 vs 0.16) and pattern overlay 0.07 so the live 3D royal city stays visible; shell camera zoomed in (0.88 vs 0.72).
  - New painted 512x512 original crest `client/assets/theme/emblem_royal.png` (double antique-gold bead rim, deep navy enamel, engraved girih star lattice, crimson banner ribbon, upright curved shamshir with turquoise jewel guard/pommel, soft metal bevel + grain), replacing the flat cartoon crown SVG.
- **Evidence**: refreshed `screenshots/stage-00..09` fa/en pack + goldens, `screenshots/art-pass-06/` (fa/en shell/map/city/commanders/battle + `turntable_city.gif` + README), refreshed motion GIFs, weak perf `docs/perf/art-pass-06-*.json` / `art-pass-06-weak.md`, provenance/SHA-256 in `SOURCES.md`. Honest status: real visual progress (commanders now read as stern armoured commanders; city/map natural and readable; shell opens onto the live city), but still procedural stylised 3D and NOT self-approved — Amin's visual judgment remains the gate; no stage 10+.

## Khiyar graphics pack integration — pipeline and rules (2026-12-28, pre-approval)
- **Source of truth**: `assets/khiyar/` (84 Khiyar-authored files + `MANIFEST.md`), tracked and
  copied as-is. The agent does not paint replacement art: every missing image/menu/UI is logged in
  the **KHIYAR ASSET REQUESTS** section of `PROGRESS.md` (name, size, transparency, use, reference)
  and only the closest delivered asset is used meanwhile.
- **Build step (`scripts/prepare_khiyar.py`, run locally and in CI before `--import`)**:
  - `client/assets/khiyar/<name>` — originals copied byte-for-byte (gitignored, regenerated).
  - `client/assets/khiyar/weak/<name>` — weak-tier variants: sprites scaled to max 256 px,
    commander portraits 512x640; originals untouched (balanced/ultra tiers read the originals).
  - `client/assets/khiyar/atlas/khiyar_atlas.png` (4096²) and `khiyar_atlas_weak.png` (2048²) —
    shelf-packed regions for map features, unit frames, march columns and FX so live scenes stay
    one batched draw per sprite region; `khiyar_assets.json` records size, weak size, atlas rect,
    SHA-256 per file; `client/assets/khiyar/SHA256SUMS` + `SOURCES.md` row per file (idempotent).
- **Runtime API (`client/scripts/khiyar_assets.gd`)**: `available()` (pack present),
  `weak_for_tier(tier)` (weak unless `balanced`/`ultra`), `natural_size(name, weak)`,
  `region_exact(name, weak)`, `atlas_tex(weak)`, `has_atlas_sprite(name)`, `texture(name, weak)`,
  `style()`, `draw_sprite(canvas, sprite, pos, width_px, weak, flip, tint, anchor=(0.5,1.0))`
  (single texture or batched atlas region; flip via local draw transform, reset to identity),
  `commander_portrait_name(template)` → `commander_1..4`,
  `commander_march_name(template)` → `commander_march_1..4`, `building_sprite(kind)`.
- **Integration points (Khiyar mode, all gated on `available()`)**:
  - `shell_plate.gd` — shell/chronicle/gate backdrop from `city_large`, far `mountain`/`watchtower`/
    `oasis`/`trees`, `fx_fire` at gate + brazier, embers; `shell_vignette.gdshader` river/sconce
    terms zeroed so the painted plate is not double-lit.
  - `city_view.gd` — `use_3d=false` (2D iso), delivered building set (keep, farm, lumber, quarry,
    gold mine, barracks, market, hospital, temple, warehouse, gate, 7 wall towers) depth-sorted on
    a warm-graded ground; Khiyar banners, `fx_fire` torches, sparkles, smoke.
  - `world_map_view.gd` — `use_3d=false`: `KHIYAR_FEATURES` map (royal city `city_large`, governor
    cities by level, `barbarian_camp`, `node_food/wood/stone/gold`, `oasis`, `watchtower`,
    `merchant_village`, `scout_camp`), `mountain` peaks, `trees` groves, city `banner`, Khiyar
    commander portrait badges, mounted patrol columns, **march formation** (mounted commander big
    at the FRONT from `commander_march_1..4`, rows behind ordered cavalry → archers → infantry →
    siege, 600 ms two-frame march loop, banner + `fx_march_dust`), **battle** (royal left facing
    right, warband right facing left, mounted commanders in front, 500 ms strike frames
    `infantry_attack`/`cavalry_attack`/`archers_shoot`, `spearmen_defend` static, `fx_battle_impact`,
    `fx_arrow_rain`, `fx_golden_lightning`, `fx_victory`).
  - `main_menu.gd` — roster/hero portraits from the pack (`_portrait_tex` prefers Khiyar when
    available), Khiyar HUD icons (`icon_food/wood/stone/gold`, `crown`, `banner`, `trophy`,
    `alliance_emblem`, `commander_star`, `fx_fire`).
- **Quality tiers**: `set_quality(tier)` propagates to `shell_plate.setup`, `city_view.set_quality_tier`
  and `map_view.set_quality_tier` so weak tier reads `weak/` assets + weak atlas everywhere.
- **Capture/determinism**: golden screenshots and motion GIFs are produced by the normal capture
  scripts with the pack present; `--map-focus=city|mid` is a capture-only CLI aid framing the
  departing march column. `scripts/verify_screenshots.py` goldens were refreshed after the
  integration (commit `55c50a4`).
- **Known pack gaps** (logged as KHIYAR ASSET REQUESTS in `PROGRESS.md`, not painted by the agent):
  barbarian/enemy unit frames (warband currently uses darkened royal frames), 2:1-grid terrain tiles
  (delivered `tile_*.png` are 432x627 3D blocks that do not fit the 128x64 iso grid), city life
  sprites, extra commander portraits + mounted counterparts, extra buildings, skill/equipment icons,
  9-slice UI frame/button pieces (delivered `panel_frame.png` / `button.png` are single large images),
  FX/map extras, title lockup.
  *(Pass 02 delivered tile2_* terrain diamonds, city-life sprites, ui9_* 9-slice pieces and barbarian
  unit frames — see below; remaining open asks are listed in PROGRESS.md.)*

## Khiyar pass 02 — tiles, city life, UI 9-slice, barbarian frames (2026-12-28, pre-approval)
Pack: `assets/khiyar/` now 117 PNG sprites (pass-01 84 + pass-02 40 additions, a few names overlap,
plus `MANIFEST.md`, `models/`): 8 `tile2_*` diamonds 512x256, 12 city-life sprites, 12 `ui9_*`
9-slice sheets, 8 `barbarian_*` frames, updated `MANIFEST.md`.
`SOURCES.md` + `assets/khiyar/SHA256SUMS` refreshed for every added file; `prepare_khiyar.py` prints
`KHIYAR_PREPARE_OK files=117 atlas_full=(4096, 4096) atlas_weak=(2048, 2048) ui9=12 ground=...`.

- **Build step additions (`scripts/prepare_khiyar.py`)**:
  - `client/assets/khiyar/ui9/<name>.png` — each delivered `ui9_*` sheet is cropped to its largest
    connected opaque piece (`crop_main_piece`) so stray sheet fragments do not stretch into widgets;
    interior-filled panels (`panel_large`, `panel_small`, `commander_card`, `emblem_frame`,
    `name_plate`, `title_bar`) get `fill_panel_interior` (navy `#090F1A` @ 240 alpha) so the
    translucent centre reads as a solid royal panel; also emits `label_plate` from the delivered
    name_plate piece for navy-on-gold city labels. Weak-tier variants keep the same crops.
  - `client/assets/khiyar/city_ground_khiyar.png` + `.json` — one continuous city ground sheet
    composed from the delivered `tile2_paving/plaza/road/dirt/grass/sand` diamonds on the city's
    isometric grid (paving/plaza inside the walls, roads along the avenues, dirt ring outside,
    grass/sand fringe), stored as meta (`image`, size, grid) for the city composer.
  - `tile2_*`, `citylife` and `barbarian_*` sprites join the shelf atlas (full 4096² / weak 2048²)
    so map/city frames stay batched.
- **Runtime API (`khiyar_assets.gd`)** — `ui9_texture(name)`, `ui9_style(name, ml, mr, mt, mb,
  pad_h, pad_v)` (StyleBoxTexture with texture margins + content margins so text never sits on the
  baked gold frame), `ui9_available(name)`, `city_ground_texture()`, `city_ground_meta()`.
  **9-slice margin rule learned from the delivered sheets:** caps carry ~16-17 px transparent
  padding *inside* the cap plus a ~10-14 px baked gold frame, so content margins must be larger
  than pad+frame (e.g. `panel_large` pads 30/14, `panel_card` pads 24/16, title bar 46/6, resource
  bar 34/12). PanelContainer does not clip overflowing children — squeeze shows as text over the
  border, so margins (not clipping) are the fix.
- **City (`city_view.gd`)**: ground drawn from `city_ground_khiyar.png` (replaces the painted
  ground in Khiyar mode); 32 placed city-life props from the delivered 12 sprites (fountain, 2 lion
  statues, 5 street lamps, 5 palms, 4 cypresses, 2 bazaar stalls, well, 2 crate piles, 2 carts,
  2 bunting lines, 2 braziers, 4 citizen groups) with contact shadows, palm/cypress/bunting sway;
  building labels use the navy Khiyar label plate (no black boxes).
- **World map (`world_map_view.gd`)**: barbarian camps use `barbarian_campfire` + `barbarian_idle`
  sentry (full detail) and hide barbarian sprites while a battle is active; battles use delivered
  barbarian frames (`barbarian_chief` mounted leader, `barbarian_spearmen`, `barbarian_archers`,
  `barbarian_ram`, `barbarian_run`/`barbarian_idle` march loop, `barbarian_attack` strike) instead
  of darkened royal frames. Cities slightly smaller with more spacing so name plates don't collide.
  **March formation** draw order rewritten: scorch shadow → troop rows rear-to-front (cavalry →
  archers → infantry → siege) → dust puffs → banner → mounted commander drawn last, big at the
  front (`commander_march_*` at 190 px × zoom, gold ring + glow, portrait medallion raised above
  the head). March progress snaps to the latest authoritative server value under `CaptureFreeze`
  (`f = 1.0` when frozen) so determinism does not stall the column mid-route.
- **Main menu (`main_menu.gd`)**: bottom/upper panels rebuilt with the delivered 9-slice pieces
  (`panel_large` for major panels, `panel_card` for cards/rows, `button_crimson`/`button_gold` for
  primary/secondary buttons, `title_bar`, `progress_bar`, `avatar_frame`, `commander_card`,
  `divider`, `emblem_frame`, `name_plate`) via `KhiyarAssets.ui9_style`; panels made smaller and
  filled (city stores resource strip, alliance columns, chronicle cards, commander detail column).
  Text-clipping fixes: HUD/map/city title bars get dedicated content margins; commander detail
  column re-laid out (active toggle in the header row, Train + Star ascension side by side) so
  equipment rows and both skill cards sit above the fold at 720p unclipped.
- **Capture determinism**: `scripts/capture_screenshots.sh` `march` mode now starts a fresh
  authoritative server + SQLite DB per (lang, focus) shot (city 0.55 s, mid 1.05 s after send) so
  each march screenshot shows a live outbound column; `main_menu.gd` capture camera follows the
  outbound march for both focuses (`--map-focus=city|mid`).
- **Still open** (KHIYAR ASSET REQUESTS in PROGRESS.md): mounted/barbarian cavalry rider frame,
  `commander_5..8` + `commander_march_5..8`, extra buildings, skill/equipment icons, extra battle
  FX, map extras (bridge/ford/ruins/alliance flag), title lockup; `corner_ornament` arrives as a
  vertical strip whose cropped main piece is a different ornament than the corner — logged, not
  used as a corner yet.

## Pass 03 — art iteration (continuous city ground, natural territory border, readable march rows, royal panel fill)

Art iteration only (stage 10+ still frozen). All visuals still come from Khiyar's delivered pack;
remaining gaps are logged in PROGRESS.md → KHIYAR ASSET REQUESTS (new items 11-13).

- **Continuous city ground (`scripts/prepare_khiyar.py` → `client/assets/khiyar/city_ground_khiyar.png` + `.json`)**:
  `compose_city_ground()` no longer pastes the delivered 512x256 diamond tiles (their bevelled rims showed as a
  checkerboard). Each delivered `tile2_*` tile is cropped to its opaque interior and **patch-quilted on a torus**
  (64x32 patches, cosine-feathered edges, random flips/offsets, wrap-around sampling via `_quilt_material` /
  `_sample_material`) into seamless 512x512 materials: grass (two variants), sand, dirt, paving, plaza, road.
  A 2304x1152 ground is then blended with vectorised numpy value noise: grass base + soft sand blobs + dirt
  patches outside, packed-earth outer ring, gate road through the gate, tan paving inside the walls, cobbled
  cross roads + diagonal gate road, muted mosaic plaza medallion, gentle sun/shade noise. numpy is installed in
  the CI Godot job alongside Pillow. `city_view.gd` draws the whole ground as **one** quad.
- **City labels + bottom panel (`city_view.gd`, `main_menu.gd`)**: compact 11 px Khiyar label chips kept clear of
  each other and of building silhouettes; bottom panel centered (~1080 px wide), lower height, four filled
  columns. `city.live_connected` shortened in both locales.
- **Map cities + territory border (`world_map_view.gd`, `scripts/gen_territory_overlay.py`)**: city sprites
  smaller with wider spacing; the alliance territory overlay (`SCALE 0.44`, 2253x1155) is a soft warm royal wash
  with a gold beaded cord + ink halo boundary (sin/cos bead, alpha 0.40-0.68) instead of a raw transparent
  polygon. Painted ribbon/fill assets requested from Khiyar (item 11).
- **Camps (`world_map_view.gd`)**: no campfire overlay on the camp's own painted fire; one 96 px three-raider
  sentry squad with a slow bob beside the palisade (hidden while the camp is in battle).
- **March + battle (`world_map_view.gd`)**: march rows enlarged and spaced (unit scale 0.82, row step 88 px,
  lateral 80 px) behind the 190 px mounted commander; battle warband rows spaced wider (step 82 px, y 18 px,
  scale 0.64, ram 112 px, chief 118 px). The floating commander portrait medallion is removed from both the march
  and the battle clash (the commander rides at the front); the battle plate in the legacy path is untouched.
- **Royal panel fill (`main_menu.gd`)**: faded Khiyar `banner` watermark behind the alliance chat scroll
  (`chat_stage`), faded `crown` watermark in the alliance members column, faded `lion_statue` watermark in the
  commanders roster, Khiyar `divider` flourish under the hero column.

## Pass 04 — art iteration (Khiyar pass-03 pack: border ribbons, outer-ring scenery, solid mounted commanders, commanders 5-8)

Art iteration only (stage 10+ still frozen). Every graphic is Khiyar's delivered pack (pass-03 commit
`0571dfb`: 24 new PNGs → 141 in `assets/khiyar/`); remaining gaps stay in PROGRESS.md → KHIYAR ASSET
REQUESTS (item 13 fulfilled, item 11 and 4 partial, items 12/14/15 updated).

- **New Khiyar pack integrated (`scripts/prepare_khiyar.py`)**: atlas lists now carry
  `commander_march_solid_1..4` instead of the translucent `commander_march_1..4`; the 8 new scout/map
  scenery PNGs, the 8 border/ribbon PNGs and `commander_5..8` are copied + weak-scaled as delivered
  (`KHIYAR_PREPARE_OK files=141 atlas_full=(4096,4096) atlas_weak=(2048,4096) ui9=12`). The 16 new
  static sprites (8 scenery vignettes + 8 border/ribbon markers) are packed into the **weak atlas only**
  (`ATLAS_WEAK_ONLY` — the full atlas stays 4096x4096 so strong devices keep the originals without a
  8192 page); this keeps the weak-tier draw-call budget after the scenery first pushed city to 154.
  `SOURCES.md` and `assets/khiyar/SHA256SUMS` refreshed by the script.
- **Commanders 5-8 wired end to end (`shared/src/commander.rs`, `main_menu.gd`, `khiyar_assets.gd`,
  locales)**: `Mahin` (woman commander, `commander_5`), `Arash` (archer, `commander_6`), `Daryush`
  (naval, `commander_7`), `Kaveh` (siege engineer, `commander_8`) join `ALL` and `starter_roster`
  (now 8 entries), with Persian royal names/titles and 4 skill names/descriptions each in `fa.json` and
  `en.json` (504 keys, parity OK). The roster column is a `ScrollContainer` so all 8 cards scroll
  under the `lion_statue` watermark. March/battle riders use the delivered solid sprites:
  `commander_march_solid_1..4` for the 8 templates (mahin→solid_1, arash→solid_2, daryush→solid_3,
  kaveh→solid_4 until dedicated `commander_march_5..8` arrive — item 14).
- **World map (`world_map_view.gd`, `scripts/gen_territory_overlay.py`, `scripts/gen_world_ground.py`)**:
  - terrain: `gen_world_ground.py` roads no longer pave across water (tracks fade to a faint ford) and
    the final grade is richer (contrast 1.10, saturation 1.14, warm gold lift).
  - territory overlay: soft warm parchment wash only, all crisp border/bead lines removed; the JSON now
    also exports 35 frontier `borders` anchors per alliance (up to 6 frontier tiles spaced ≥ 3.4 tiles,
    cycled `border_post` / `ribbon_*` / `border_corner`, plus one `border_emblem` crest by the strongest
    city). `world_map_view.gd` draws them from Khiyar's delivered sprites (`_draw_khiyar_territory_borders`):
    watch post / corner stone / heraldic crest with honour glow and slow float, waving ribbons with a
    small rotation sway. Anchors live in `territory_overlay.json`, so no per-frame geometry.
  - selection: the raw yellow diamond outline is gone; hover shows no diamond, the selected tile shows
    the royal gold `ring_gold` pulse only. City name plates now also avoid the minimap column
    (`obstacles` adds top-right rect in Khiyar mode).
- **March (`world_map_view.gd` `_draw_khiyar_marches`)**: commander 172 px x zoom riding
  `commander_march_solid_*` (opaque body), rows behind spaced wider along the travel direction
  (62 + 116 px per row) and laterally (104 px), unit scale 0.86, so cavalry / archers / infantry / siege
  read as separate ranks; dust trail, banner and bob kept.
- **Battle (`world_map_view.gd` `_khiyar_battle_items`, `_draw_khiyar_battles`)**: battle scale capped at
  `bu = min(zoom, 1.42) * 1.02`, two echeloned formations (royal ranks step west = up-left, warband
  ranks step east = down-right in iso), row step 94/102 px, each row draws 1-2 squad sprites (troop count
  ≥ 60 adds the second squad 54 px deeper), royal solid mounted commander at the front, barbarian chief
  at the front of the warband, warm backlight behind the warband, scorch + clash slashes + arrow rain +
  skill burst kept.
- **City (`city_view.gd`)**: 8 delivered outer-ring scenery vignettes (terraced_farms, palm_grove,
  watch_hill, village, caravanserai, city_road, stone_bridge, watermill) placed around the walls
  outside the 12x12 city square at 0.52-0.56 scale, sorted by depth as one backdrop pass (see below); outer ring
  trees (palms, cypresses, green trees) repositioned around them; drifting cloud-shadow blobs
  (`_draw_cloud_shadows`, 3 stretched `fx_smoke` atlas quads over the ground); village, watermill and
  caravanserai smoke columns added to the motion pools. Scenery is drawn as one depth-sorted backdrop
  pass behind the atlas-batched city (one draw call per scene, no contact shadow) so the atlas batch is
  never split.
- **Panels (`main_menu.gd`)**: the alliance chat column adds a centred faded `border_emblem` heraldic
  crest behind the existing `banner` watermark; the commanders roster is a `ScrollContainer` (8 cards).

## Pass 05 — art iteration (AGENT-SIGNAL v2: grounded city ring, tileable territory border, battle scale, commander text, living motion)

Art iteration only (stage 10+ still frozen). Every graphic is Khiyar's delivered pack (pass-04
commit `8416b4a`: 13 new PNGs → 154 in `assets/khiyar/`); missing pieces stay in PROGRESS.md →
KHIYAR ASSET REQUESTS (items 14/10 closed, 11 tileable part delivered, 4 closed, 15 partially
delivered with `forest_edge` / `rocky_ridge` / `oasis_large` / `barbarian_camp_ruins`).

- **New pack integrated (`scripts/prepare_khiyar.py`)**: `title_lockup`, `border_ribbon_tile`,
  `border_stone_tile`, `territory_fill_crimson`, `territory_fill_turquoise`,
  `barbarian_camp_ruins`, `forest_edge`, `rocky_ridge`, `oasis_large`, `commander_march_5..8`
  copied + weak-scaled; the new static sprites join `ATLAS_WEAK_ONLY` (full atlas stays 4096^2);
  `CITY_RING_SCENERY` is now a 12-piece ring (8 vignettes + 4 pass-04 pieces) painted onto the
  city ground sheet in `compose_city_ground()` with contact shadows.
- **World map territory (`scripts/gen_territory_overlay.py`)**: per-alliance realms painted with
  the delivered tileable fills (`FILL_CROP=4`, `FILL_SIZE=248`, `FILL_PERIOD=144`, per-alliance
  tint, warped Euclidean outline, edge fade, highlight ×1.12); the frontier is one continuous
  band built from `border_ribbon_tile` (rows 25-38, iso-x edges) and `border_stone_tile` (rows
  20-38, iso-y edges) at native-scale width 113 px with a +1.4 px contact shadow — no flat
  polygon lines, no grid lines. `border_corner` (turns), `border_post` (endpoints) and
  `border_gate` (frontier runs ≥3 crossing a road tile, max 2 per alliance) anchors are exported
  in `territory_overlay.json` (`borders`: 41 props) and drawn with gentle sway/bob in
  `world_map_view.gd`; `border_emblem` crest stays by each capital. Map cloud shadows drift in
  the Khiyar 2D path; cities shrink (`_khiyar_feature_spec`), cleared camps switch to
  `barbarian_camp_ruins`; `forest_edge` / `rocky_ridge` / `oasis_large` ring scenery on the map.
- **Battle (`world_map_view.gd` `_khiyar_battle_items`, `_draw_khiyar_battles`)**: battle unit
  `bu = clampf(zoom, 0.9, 1.30)`; battle centred on the tile + (20, 52)·zoom; royal side left
  (x from 150), warband right; rows stacked by troop type (cavalry / archers / infantry /
  catapult / siege tower), row step 66·bu, up to 2 squads per row (`_khiyar_battle_squad_w`
  56-72 royal, 50-60 barb); royal commander at -60·bu (w 82·bu) with its own
  `commander_march_*`, barbarian chief at +66·bu (w 62·bu, tint 1.10/1.04/0.96) — leaders now
  scale like squad leaders, not giants; extents clamped (half 284·bu, top/bottom extents,
  margins 8/112/136) so nothing clips on the top bar or bottom panel; warm scorch + backlight
  ellipses, dust, small `ring_gold` selection pulse, banners ±262·bu, clash FX and arrow rain
  scaled by `bu`. No raw yellow diamond anywhere — selection is the royal `ring_gold` only.
- **Commanders overlay (`main_menu.gd`)**: detail panel is two columns (left: attributes,
  training/ascension, equipment, divider fill; right: skills, talents). Attribute rows live in
  one royal card with two label columns; equipment 3 rows share one card; skill cards show
  title + Lv inline, full description, `PipsBar` (single canvas item) + slim `btn_crimson`
  (`_compact_button_style`) on the bottom row; talent cards are 2×2 with short desc (`fa/en`
  `cmd.talent.3.desc` shortened) so both rows fit with no scrollbar. Roster cards 220×59 with
  stars + level + rarity on one line; all 8 commanders map to matching march sprites
  (`commander_march_solid_1..4` / `commander_march_5..8` in `khiyar_assets.gd`).
- **Title screen**: `title_lockup` drawn in `_build_ui` when present, with the game title set
  inside the plaque (`_fit_lockup_title` auto-fits font size to the plaque width, fa 30 / en 25
  max).
- **Weak-tier draw-call fix (no gate weakened)**: the fully visible commanders layout first
  measured 168 draws (> 150). Fixed on the render side (heading merges, shared cards, PipsBar,
  slim buttons) → 146; map 123, battle 99 after the atlas/formation changes. See
  `docs/perf/khiyar-pass-05-weak.md`.

## Pass 06 — art iteration (AGENT-SIGNAL v3: large readable battle, natural territory + map extras, dense city districts, filled commander panel, living motion)

Pack: `assets/khiyar/` pass-05 commit `876447d` — 40 new PNGs (12 extra buildings, 12 skill/
equipment icons, 8 battle assets, 8 map extras) + updated `MANIFEST.md`; pack now 194 PNG
sprites. `prepare_khiyar.py` lists the 40 new sprites in `ATLAS_WEAK_ONLY` (full atlas stays
4096x4096; weak atlas 2048x4096); `KHIYAR_PREPARE_OK files=194 ... weak_bytes=24225447
atlas_full_bytes=22800926 atlas_weak_bytes=13527301`.

- **Battle (`world_map_view.gd` `_khiyar_battle_items`, `_draw_khiyar_battles`)**:
  `_khiyar_battle_squad_w` widened (royal 74/86/68/70/78, barb 64-70); `_khiyar_troop_rows`
  second squads use `infantry_column` (royal infantry), `archers_release` (royal archers),
  `spearmen_charge` (barb infantry); `_khiyar_barb_frame` cavalry → `barbarian_cavalry`;
  `_khiyar_unit_frame` archer strike → `archers_release`; row step 86 → 52 units, squad
  column start 150 → 112, second-squad step w+12; royal commander at side·62·bu (w 88·bu),
  barbarian chief at side·68·bu (w 66·bu); `bu = clampf(zoom, 1.08, 1.50)` then clamped to
  screen box (`top_unit = (rows-1)*26+100`, `bot_unit = (rows-1)*26+14`, `half_unit = 238`,
  margins 8/112/136); battle centre offset `+(84, 54)·zoom`; a warm trampled-earth field
  (4×2 blended `dust` + `scorch` blobs) under both armies; warm backlights, dust trail,
  `ring_gold` pulse in the gap, `fx_smoke_fire` at the warband, banners ±252·bu,
  `fx_banner_break` on odd rounds, `fx_shield_wall` at the royal front, `fx_arrow_volley`
  arcing onto the defender, `fx_battle_impact` clash bursts, `fx_golden_lightning` + ring on
  skill rounds. Only the royal `ring_gold` selection pulse on the selected tile.
- **World map (`scripts/gen_territory_overlay.py`, `world_map_view.gd`)**: fill alpha lowered
  to `0.19 + 0.05 * grain` (terrain reads through the royal wash; the tileable frontier band
  carries the border); overlay regenerated (2253x1155, 477 owned tiles, 41 border props).
  `_draw_khiyar_ring_scenery` places the 8 new map extras (`walled_pass`, `great_bridge`,
  `ford`, `road_segment` only on road tiles, `alliance_banner_structure`, `lighthouse`,
  `abandoned_mine`, `caravan_camp`) on the explored land with contact shadows.
- **City (`city_view.gd`)**: `districts` array places the 12 new buildings around the keep on
  the quilted ground with contact shadows — academy, stable, forge, archer tower, treasury,
  alliance hall, bathhouse, library, mint, harbor, horse farm, moat wall — joining the 6 core
  buildings, 32 city-life props and the 12-piece outer ring.
- **Commanders (`main_menu.gd`)**: `_khiyar_icon(name, px)` helper for the new icons — skill
  cards (`skill_sword/shield/bow/spear` 26 px), skills header (`skill_book` 22 px), talent
  cards (`equip_helmet/armor/boots` + `potion` 18 px with 11 px name), equipment rows
  (`equip_gloves/necklace/ring` 22 px, button height 28); `StarRow` draws the 5 hero stars as
  one canvas item (was 5 TextureRects); roster cards drop the title label (btn 220×50,
  portrait 42×46, one meta line); left column spacers distribute sections to the panel foot,
  divider removed, portrait glow hidden in Khiyar mode; compact panel pad 14 → 9.
- **Tests/perf**: `client/tests/shell_test.gd` star check now asserts `cmd_star_row != null
  and total == 5 and tex != null and stars >= 1` (same behaviour via StarRow). Final weak
  draws: shell 80, chronicle 72, gate 80, map 130, city 139, city live 139, commanders 146,
  march 130, battle 111, alliance 75 (all <= 150). Asset footprint 161.38 MB (above the
  150 MB target, under the 250 MB cap; per-tier download split queued). See
  `docs/perf/khiyar-pass-06-weak.md`.

## Art iteration pass 07 (AGENT-SIGNAL v4, art/animation only — stage 10+ frozen)

- **Battle camera (`world_map_view.gd`)**: one shared `_khiyar_battle_frame(b, vp)` computes the
  battle framing — centre = tile centre `+(84, 54)·zoom`, `bu = clampf(zoom, 1.12, 2.15)` reduced
  to fit `av_h = vp.y-112-146` and `av_w = vp.x-24`, centre clamped inside the HUD margins; it
  returns centre/bu/half_w/top_ext/bot_ext/body_h. `_khiyar_battle_cover(b, vp)` returns the
  expanded cover rect (margins 34/58) used to dim nearby features (`_dim_feature`: royal city
  0.62, player city 0.55, others 0.40), hide patrols (`_under_cover`) and relocate/hide city
  name plates (`_cover_rects`). Battle capture sets `map_view.zoom = 1.7`, cam on the battle tile.
- **Battle ranks**: `BTL_ROW_STEP = 74`, `BTL_FRONT = 98`; squads (royal catapult 74, siege
  tower 82, cavalry 68, archer 62, infantry 64; barb 58-72) start at `BTL_FRONT + wu*0.5` step
  `wu+14`; rows at `(r_i-(n-1)/2)*74`; commander at `side*58*bu, -14*bu` (width 86·bu), barbarian
  chief at opposite `+14*bu` (70·bu). Ground: two warm `glow` pools (`pool_w = half_w*2 + 190*bu`).
  Back FX: `fx_smoke_fire` (alpha 0.24), banners ±half_w*0.88, `fx_banner_break` odd rounds,
  `ring_gold` clash (alpha 0.20); per-unit: commanders `glow` + `ring_gold` 78·bu, foot dust puffs
  alpha ≤0.13. Front FX: `slash` + `spark` in the gap, `fx_arrow_volley` above the ranks
  (112·bu), `fx_golden_lightning` skill burst. Bars: width `clampf(half_w*0.92, 132, 196)`, height
  13, 20 px above the top row, numeric `"%d / %d"` totals, "Skill ready" pill (112 wide) or 3 pips.
- **March**: `mu = clampf(zoom, 0.86, 1.18)`, commander 104·mu (solid frame), rows by type
  behind, cover rect `300·mu × 180·mu` around the column keeps the city name plate clear.
- **Territory/minimap (`scripts/gen_territory_overlay.py`, `scripts/gen_minimap.py`)**: organic
  curved royal frontier band along the territory path, subtle fill `0.23 + 0.06*grain` (no
  straight diagonal red lines); minimap repainted with compass, relief, rivers, roads and
  territory wash.
- **City (`city_view.gd`)**: ring streets/plazas/canal ground connecting the core + 12 district
  buildings inside walls, contact shadows, 21 extra city-life props, grouped small labels.
- **Commanders (`main_menu.gd`)**: hero column frame 272×224, portrait 260×212; 34 px `StarRow`;
  Level / Power row (font 18 gold); one multi-line summary label (skills/talents/equipment,
  font 13) paired with 3 rows of 30 px Khiyar icons (`_khiyar_icon` uses `icon_texture` over
  the tier atlas); fonts enlarged across stats/actions/equipment/skills/talents; 2 stat-card
  PanelContainers + lion-statue watermark removed → 147 draw calls.
- **Asset tier split (`scripts/prepare_khiyar.py`, `khiyar_assets.gd`)**: `--tier weak|full|all`
  (default weak via `TNS_KHIYAR_TIER`); weak ships weak derivatives + weak atlas (2048x8192) +
  ui9 + city ground; `full_tier_available()`, `weak_for_tier()`, `icon_texture(name, weak)`.
  Client asset footprint 161.38 → **65.43 MB** (<=150 MB target). Balanced/ultra fall back to
  weak art until the full-tier pack ships (honest).
- **Tests/perf**: `SHELL_TEST_PASS`, locale parity 522 keys, goldens 22/22 `mean_diff 0.000`;
  weak draws shell 80, chronicle 72, gate 80, map 134, city 128, city live 128, commanders 147,
  map march 134, battle 126, alliance 75 (all <= 150); RAM ~76.9-77.9 MB; texture ~216.2-216.8 MB.
  See `docs/perf/khiyar-pass-07-weak.md`.

### Pass 07 v5 amendment — Khiyar pass-07 pack (commit `ad7dc67`, 32 PNGs) folded in before evidence

- **Loader (`scripts/prepare_khiyar.py`)**: the 32 new sprites are added to `ATLAS_WEAK_ONLY`
  (8 `unit_*`, 8 `border_*`, 8 `ground_*`, 8 commander-panel pieces). The weak atlas stays
  2048x8192 (164 packed / 192 atlas sprites); total pack now 226 PNGs; client asset
  footprint 70.66 MB.
- **Battle (`world_map_view.gd`)**: `_khiyar_battle_unit(kind, second)` maps rows to
  `unit_cavalry/unit_archers/unit_infantry` (+`unit_spearmen` as the second squad),
  `unit_catapult`, `unit_ram`; `unit_commander` leads the royal line, `unit_barbarian_chief`
  the warband; `_khiyar_battle_extent` top margin raised to `half_span + 96` for the taller
  sprites; `_khiyar_battle_frame` play area starts at y=150 so bars and the skill pill stay
  clear of the top HUD; march rows use the same `unit_*` set.
- **Territory (`scripts/gen_territory_overlay.py`, `world_map_view.gd`)**: the baked border
  band was removed; fill stays subtle (`0.30 + 0.06*grain`); the generator emits 121 live
  border pieces along the real frontier runs — `border_flags_row`, `border_curve_crimson`,
  `border_torches_row`, `border_curve_gold`, `border_fence_curve` cycling per ~3-tile chunk
  (flipped on iso-y runs), `border_stone_marker` at 10 turns, `border_alliance_plaque` at
  the 5 capitals, road `border_gate`; `_draw_khiyar_territory_borders` draws them from the
  weak atlas with atlas-only `fx_march_dust` glow halos (no battle-atlas switch, no
  transform resets) so the whole border batches.
- **City (`city_view.gd`)**: `_draw_khiyar_ground_tiles()` lays 14 iso-diamond decals from
  the delivered `ground_*` set (mosaic plaza, sun plaza, 3 avenue segments, 4 ring street
  arcs, market yard, lawn, dirt yard, 3 alleys) straight after the continuous ground,
  warm-graded `Color(1.0, 0.95, 0.87, 0.94)`; all atlas-batched (city draws stay 128).
- **Commanders (`main_menu.gd`)**: `StarRow.configure_painted()` draws the delivered
  `star_row` (unearned slots veiled by one dark rect); new `CmdHeroArt` control behind the
  hero column paints `panel_bg_pattern`, the `xp_bar` (groove src 212..350, gold bricks
  68..204 clipped by progress, end ornaments), the `skill_card_frame` (icon in the round
  frame, two caption slots), `talent_tree_frame` (4 talent icons on the node rings),
  `equipment_grid` (3 equipment icons in the top slots), `honor_medal`, `rank_insignia`;
  the ProgressBar is hidden (value kept for tests) behind a painted spacer.
- **Perf after v5**: draws shell 80, chronicle 72, gate 80, map 134, city 128, city live 128,
  commanders 149, map march 138, battle 126, alliance 75; RAM 77.0-77.8 MB; texture
  216.2-216.8 MB; assets 70.66 MB.

## Art iteration pass 08 (AGENT-SIGNAL v7, art/animation only — stage 10+ frozen)

Khiyar's pass-08 pack (commit `8122ce1`, 28 PNGs; 254 pack PNGs total) was integrated
as-is before evidence.

- **Loader (`scripts/prepare_khiyar.py`)**: the 28 new sprites join `ATLAS_WEAK_ONLY`
  (`squad_*` x8, `wall_*` x8, `border_strip_crimson/turquoise`, `compass_royal`,
  `minimap_army_marker`, `minimap_city_marker`, `minimap_frame`, `minimap_painted`,
  `world_map_frame`, `commander_full_1..4`); `commander_full_1..4` (400x1600 half columns)
  are joined into square 800x800 `commander_full_hero_1..4` (weak 360x360) and recorded as
  derived files in `khiyar_assets.json`. Weak atlas stays 2048x8192 (192 sprites), 31.07 MB
  weak derivative bytes; client asset footprint 78.06 MB. `CITY_DISTRICTS` re-packed inside
  the wall (`CITY_WALL_Q = 4.0`, `CITY_CENTER = (5.6, 5.6)`), `CITY_RING_SCENERY`
  repositioned, `compose_city_ground` roads/plaza/ring updated.
- **Battle (`world_map_view.gd`)**: `_khiyar_squad_sprite()`/`_khiyar_battle_squad_w()`
  turn every rank into dense `squad_*` blocks (two squads abreast per depth row, 68-unit row
  step) — two solid armies filling the centre with a visible gap, commanders in front, FX
  behind/above ranks, health bars + skill pips, royal ring only; `_draw_feature_auras`
  replaced every giant `ring_gold` feature ring with soft `glow`s so no empty gold rings
  remain anywhere on the map.
- **City (`city_view.gd`)**: continuous wall ring from the eight `wall_*` pieces (moat
  segments, crenellated segments, corner towers, main gate, side gates, curves, platform)
  around the re-packed districts, streets/plazas/canals connecting them, small name-only
  labels beside/below buildings with a small level badge, life props, banners/torches,
  smoke/walkers, filled bottom panel.
- **Map + minimap (`scripts/gen_territory_overlay.py`, `client/scripts/minimap.gd`,
  `world_map_view.gd`)**: home city shrunk to the governor-city scale; frontier drawn along
  the real path from `border_strip_crimson`/`border_strip_turquoise` strips + curved
  pieces + flags/torches/plaques over the subtle fill; minimap rewritten around
  `minimap_painted` inside `minimap_frame` with `minimap_city_marker` /
  `minimap_army_marker` medallions and `compass_royal` (painted kingdom, not a sparse
  diamond).
- **Commanders (`main_menu.gd`)**: square 296 double-gold portrait frame showing the joined
  full-frame `commander_full_hero_*` at 272x272 (no cropped head); hero column under it
  filled with `panel_bg_pattern`, `star_row`, `xp_bar`, level/power/talent line and the
  skill-card / talent-tree / equipment-grid tiles; font sizes consolidated and draw calls
  cut 160 -> 142 by batched captions, RichTextLabel stat cells and roster rows, removing the
  duplicate skill pips bar and hiding the active button when the commander is active.
- **March (`world_map_view.gd`, `main_menu.gd` capture aid, `scripts/capture_screenshots.sh`)**:
  `mu = clampf(zoom, 0.95, 1.32)`, mounted commander 116*mu at the head with rows ordered
  cavalry/archers/infantry/siege directly behind, banner + dust + bob, cover rect keeps
  name plates off the column, soft glow instead of the gold aura ring; march server ticks
  350 ms; the mid-route capture polls authoritative progress and frames the column while on
  open ground (30-80% of the route) instead of at the gate/camp.
- **Perf (fresh, weak)**: draws shell 80, chronicle 72, gate 80, map 138, city 140, city
  live 140, commanders 142, map march 138, battle 121, alliance 75 (all <= 150); RAM
  77.3-78.2 MB (<= 600); texture 215.9-216.7 MB (<= 256); assets 78.06 MB (<= 150 target,
  cap 250). No budget or test weakened.

## Pass 09 — readable battle, dense city, subtle territory, filled commanders, visible march (AGENT-SIGNAL v9)

Khiyar's pass-09 pack (commit `8814c99`, 28 PNGs: `commander_full_5..8`, `squad_barbarian_archers`,
`squad_barbarian_spearmen`, `march_column_full`, `march_column_infantry`,
`army_banner_crimson`, `army_banner_turquoise`, `selection_ring_gold`, `commander_marker`,
`dense_houses_row`, `busy_market`, `city_square_crowd`, `plowed_field`, `rocky_ground`,
`forest_strip`, `canal_tile`, `coast_edge`, `seamless_grass/desert/paving`,
`frame_corner_gold`, `commander_panel_bg`, `button_state_normal/pressed/disabled`) is packed
into the weak bundle (282 pack PNGs total; `atlas_weak` 2048x8192, 216 sprites;
`prepare_khiyar.py` also fixes the portrait rule so `commander_full_*` resolves as a full
frame and extends `CITY_DISTRICTS` anchors + fill pads).

- **Battle readable, not a dark blob (`world_map_view.gd`)**: `_khiyar_battle_ranks()` emits
  one depth row per arm (royal: spearmen/royal guard/infantry front, cavalry, archers,
  catapult; warband: infantry, archers, cavalry) with `BTL_ROW_STEP = 112`, `BTL_GAP = 140`
  and side shift 14 so every arm reads instantly on the warm sand plate; `_khiyar_battle_frame`
  now returns per-side widths (`w_l`/`w_r`) so the plate, `_khiyar_battle_cover`, banners,
  smoke, rim dust and HP bars hug each army instead of leaving an empty slab; royal commander
  and barbarian chief sit clearly in front of their ranks (bottom extent `half_span + 58`
  keeps the horse feet above the HUD); FX behind/above ranks never cover them; the round
  caption + pips moved into the gap between the two HP bars (`bar_w` 150-230, numeric totals)
  and the skill pill shrinks to `min(148, gap_w - 10)`; patrols are skipped near the plate
  (`_under_cover_near`); the cover keeps river/territory paint/city plates out of the frame.
- **City filled, one dense royal city (`city_view.gd`)**: building anchors re-spread
  (keep 5.60,4.55,0.74; barracks/market/temple/warehouse/farm and 12 districts re-seated
  inside the wall ring) plus 5 delivered fill pieces (`dense_houses_row` x3, `busy_market`,
  `city_square_crowd`), ~24 extra city-life entries, 12 delivered outer scene islets +
  outer trees/palms at `_city_pt(..., 0.95)` and ~28 ground decal pads so no dirt gap is
  left; labels are measured with `semi_font` (`w = tw + 28`, district `+12`) and drawn
  without a width clamp so `Farm`, `Gold Mine`, `Lumber Mill`, `Quarry`, `Royal Keep` render
  complete in fa RTL and en with the label layout blocks keeping them off each other and
  off the buildings.
- **Territory subtle, map scale (`scripts/gen_territory_overlay.py`, `world_map_view.gd`,
  `minimap.gd`)**: fill alpha `(0.10 + 0.03*grain) * (0.55 + 0.45*edge_t)` (faint wash with
  living terrain visible through it), ribbon strip thickness 14 -> 9, rgb x0.70,
  `alpha_scale` 0.36, shadow 0.16, `CHUNK = 10.5` so the frontier reads as a thin royal
  band; live border props scaled to 40/40/38 (flags/torches/fence); map features shrunk
  toward reference scale (royal city 94, camps 100, nodes 82, player city 74-92 * growth),
  label fonts 11.5/10.5 (crest 10, paddings 8/12, auras reduced), banner 68*zoom; minimap
  adds painted realm washes (`fx_march_dust` patches tinted per governor city).
- **Commander panel filled (`main_menu.gd`)**: hero column redone — 272x272 portrait,
  name 24 / title 14, painted `star_row` 132 wide with a 0.76 veil over unearned slots,
  `xp_bar` + `cmd_xp_spacer` (label 13px), Level/Power/talent line 17/15px, stat cards min
  height 24, `cmd_art_row` min height 96; `CmdHeroArt` uses `commander_panel_bg` as the
  backdrop from frame bottom to column foot and draws large skill-card / talent-tree /
  equipment-grid tiles (`th` 56-…, captions 11/13px on dark strips) so the panel fills to
  its foot; roster cards 234x54 with 44x50 portraits, RichText name 15px/meta 11px;
  `_cmd_hero_full_name` maps mahin→`commander_full_5`, arash→6, daryush→7, kaveh→8.
- **March column visible (`world_map_view.gd`, `main_menu.gd` capture aid)**:
  `mu = clampf(zoom, 1.0, 1.40)`, ordered rows by arm at `row_step 64`, squad blocks
  `0.86 * width` with `0.68` lateral spacing, all column parts screen-sorted so nearer ranks
  draw on top, mounted commander 134*mu with glow + royal ring at the head, crimson army
  banner 62*mu, rolling dust behind the last rank, cover rect `rear + 96`; the march-capture
  poll snapshots the march dictionary (`duplicate(true)`) because `live_marches` entries are
  mutated in place by every sync (a stored reference drifted to the arrival state and the
  column vanished from the frame), breaks at ground score >= 28 or when the march ends,
  waits 0.2 s after framing so the shot is not one frame stale, and the city capture follows
  the departing column at zoom 1.12 / mid at 1.02.
- **Perf (fresh, weak)**: draws shell 80, chronicle 72, gate 80, map 130, city 140, city
  live 140, commanders 145, map march 130, battle 111, alliance 75 (all <= 150); RAM
  77.4-78.6 MB (<= 600); texture 215.0-215.8 MB (<= 256); client assets 83.42 MB (<= 150
  target, cap 250). No budget or test weakened.


## Pass 10 — dense battle/march, dotted-gold frontier, city life, filled commander panel, systems deeper (AGENT-SIGNAL v10)

Khiyar's pass-10 pack (`a33f63a`, 28 PNGs + manifest; 310 PNGs total) folded before
evidence:

- **Pack sources**: `assets/khiyar/` (310 PNGs; `commander_march_full_5..8` = 8 sheets split
  into `commander_march_full_archer/engineer/naval/sword` by `prepare_khiyar.py`; `citizen_walk`,
  `guard_patrol`, `worker_cart`, `camel_caravan`, `horse_cart`, `woman_water_jar`, `child_dog`,
  `fishing_boat`; `seamless_*` 8 tileable ground variants blended into `world_ground.png` at
  tile scale; `border_dotted_gold` loop + sword-card split; `city_name_plate_small` crown plate
  split `city_plate_khiyar`; derived `road_segment_flip`).
- **Battle (`world_map_view.gd`)**: `_draw_khiyar_battles` draws a burnt-earth plate in 3
  softened layers (`cov.grow(36/10/-24)`) with 3 warm radial glow pools, 11 scorch/dust sprites
  and 8 ember flecks; two facing armies (front melee rank infantry+spearmen, cavalry, archers,
  siege) sorted back to front; mounted `commander_march_full_*` (168*bu) large in front of his
  own line; `hp_bar_green/red` bars 120-168 px with numeric totals attached over each army;
  `skill_pip_large` in the gap plus caption pill, selection ring suppressed under
  `_under_cover`.
- **March ordered rows**: `_draw_khiyar_marches`: packed column along the march axis, arms in
  order cavalry 76u -> archers -> infantry -> spearmen -> siege (file step 0.92 x unit width,
  arm gap 0.38, lateral stagger 0.34, per-arm tint).
- **Territory subtle, small crown plates, bright minimap**: `scripts/gen_territory_overlay.py`,
  `gen_world_ground.py`, `world_map_view.gd`, `minimap.gd`: dotted-gold bead frontier
  (spacing 6.4 px, bead r 0.92/0.60/0.25, gem every 7th), capital `border_dotted_gold_loop`
  on the ground, flags thinned to >=5 tiles (36); `world_ground.png` (3072x1574) blends the
  delivered `seamless_*` diamonds (mirrored repeat + 4.5% inset, colour-matched) into
  water/grass/beach/dry/mountain.
- **City (`prepare_khiyar.py`, `city_view.gd`)**: 6 painted crop-row field plots + both gate
  roads (`road_segment`/`road_segment_flip`) replace the empty apron and the 12 detached
  islets; 14 outside-wall walkers (citizens, guards, carts, camel caravan, water carrier,
  child+dog, fishing boat) on polyline routes with shadow + flip; outer tree/palm belt
  extended.
- **Commander panel (`main_menu.gd`)**: hero portrait in `portrait_frame_gold` (264x290
  frame node, 159x186 holder), 2-column `CmdRosterCard` roster (`commander_list_card_single`,
  portrait cover-crop, 11-17 px name, level/rarity, earned stars lit), 13 px stat cells,
  Train/Star ascension, skills 2x2 with inline `CmdPipsRow` (`skill_pip_large` orbs), 4 talent
  cards 13/12 px, `equipment_row_large` strip + three unclipped equipment rows (26 px icon /
  14 px label / 206x24 button); `_cmd_detail_style()` pads the detail panel to fit 720p with no
  scroll (543x614 content vs 576x614 viewport).
- **Systems deeper** — `shared/src/sim.rs`, `sim_tests.rs`, `main_menu.gd`, locales:
  **Royal Market** `TradeResource` (worth table 1/1/2/4, 15% fee - 1%/VIP min 5%, 12 orders
  per 300-tick window, cap check, `TradeView` snapshot) with Court 7th tab `Trade` (live
  sell/buy rows, 200-unit orders); **alliance rally** `StartRally`/`JoinRally`/`LaunchRally`
  (one open rally per alliance vs a live camp, 90-tick window, escrowed pledges, pooled Attack
  march, proportional survivor return, auto-launch on expiry); `RallyView` in snapshot.
- **UI perf fix-first in the same pass**: Commanders measured **190** draw calls (>150) after
  the roster cards landed; fixed without weakening by drawing `CmdPipsRow` from
  `skill_pip_large` (one atlas quad per pip instead of 3 primitive circles) and by drawing
  only earned stars as sprites over the delivered card's painted gems -> **147** draws
  (<=150).
- **Tests/perf honesty:** `SHELL_TEST_PASS` (7 court tabs + trade rows), locale parity 533
  keys, playtests 02/05/06/07/08/09 + parity PASS (`PARITY_LIVE_PLAYTEST_PASS`), golden verify
  22/22 `mean_diff 0.000`, capture_parity 22 fa/en screenshots.
- **Evidence (local, this pass):** screenshots stage-00..09 recaptured (fa/en 22 + 4 march),
  9 motion GIFs regenerated, weak perf re-measured (`docs/perf/stage-09-slice-weak.md`,
  `docs/perf/stage-0*-weak.json`); review pack `screenshots/khiyar-pass-10/` (README + 26 PNGs
  + 9 GIFs + 2 court_trade); web gallery `/review/khiyar-pass-10/`.


## Pass 11 — liveliness pack, original music, city attack, alliance territory law (AGENT-SIGNAL v12)

Khiyar's liveliness pack (`d686165`) folded before evidence: 32 new PNGs (342 PNGs total in
`assets/khiyar/`) + `MUSIC-DIRECTION.md` + updated `MANIFEST.md`. Everything is packed into the
same weak shelf atlas (2048x8768, 354 sprites) — no separate texture for the liveliness pieces.

- **Pack sources**: `assets/khiyar/` — `menu_alive` (`menu_button_glow`, `notification_badge`,
  `reward_chest`, `wheel_fortune`, `event_banner`, `mail_icon`, `alliance_icon`,
  `world_map_icon`), `city_alive` (`fountain_spray`, `windmill_turning`, `forge_smoke`,
  `city_flags_wind`, `market_crowd_lights`, `clock_tower`, `city_gate_open`,
  `street_lamps_lit`), `map_alive` (`alliance_border_red`, `alliance_border_blue`,
  `cloud_moving`, `birds_flying`, `river_boat_waves`, `mountain_mist`, `forest_dense`,
  `volcano_distant`), `music_celebration` (`war_drum`, `command_trumpet`, `court_lute`,
  `fireworks_gold`, `coin_rain`, `victory_light_ring`, `crown_glowing`, `music_note_gold`);
  the `alliance_border_*` pair is also baked as per-alliance dotted palettes in
  `gen_territory_overlay.py` (see item 4).
- **Shell / menu (`main_menu.gd`)**: `menu_button_glow` sits behind the "Open the Kingdom Gate"
  button and breathes (scale + alpha sine 2.3); the royal bar gains a 5-icon quick row
  (`mail_icon` with `notification_badge` pulsing on its corner, `alliance_icon`, `world_map_icon`,
  `reward_chest`, `wheel_fortune`) with a per-icon shimmer, `crown_glowing` beside the player
  name and `music_note_gold` bobbing at the end of the row; `event_banner` hangs under the
  missions card and shows the active world event name.
- **City (`city_view.gd`)**: main gate is the delivered `city_gate_open`; inside the wall
  `clock_tower`, `fountain_spray`, `windmill_turning`, `forge_smoke`, `city_flags_wind`,
  `market_crowd_lights` and two `street_lamps_lit` are added to `life_list` with a per-kind
  animation branch in `_draw_khiyar_obj` (windmill/flags sway about the base, forge and water/
  lantern flicker).
- **Map (`world_map_view.gd`)**: `_draw_khiyar_map_alive` adds two drifting `cloud_moving`
  layers, up to 16 `forest_dense` groves on forest tiles, 14 `mountain_mist` veils on mountain
  tiles and one `volcano_distant` on the farthest mountain with its own rising `fx_smoke` plume;
  `birds_flying` flocks replace the line-bird flock; the river boat carries `river_boat_waves`;
  battles are flanked by `war_drum` (left, pulsing on the beat) and `command_trumpet` (right,
  lifting); victory report flashes add `victory_light_ring`, `fireworks_gold` and `coin_rain`
  layered over the flash.
- **Original music and sound (`scripts/gen_music.py`, `client/scripts/audio_director.gd`)**:
  every stream is synthesised from scratch, 22050 Hz mono 16-bit WAV, no samples:
  `strings()`, `brass()`, `pluck()` (oud), `ney()`, `drum()`, `daf()`, `bell()`, `wind()`,
  `bird()`, `coin()`, `firework()`. Compositions: `music_city.wav` 90 s loop at 72 bpm (oud /
  ney / daf / strings), `music_map.wav` 48 s (soft drums, epic strings, wind + birds),
  `music_battle.wav` 32 s at 120 bpm (war drums, trumpet, fast strings, commander skill peak),
  `music_menu.wav` 24 s (lute, strings, bell), `victory.wav` 7 s (trumpet fanfare + fireworks +
  coin rain), `defeat.wav` 5 s (low drum + falling strings + trail-off); 9 SFX
  (`sfx_click`, `sfx_panel_open`, `sfx_panel_close`, `sfx_coin`, `sfx_drum`, `sfx_trumpet`,
  `sfx_lute`, `sfx_bell`, `sfx_skill`). `Loop(seconds, tail)` wraps the tails so the loops are
  seamless; `_load_stream` sets `LOOP_FORWARD` with `loop_begin = 0` and
  `loop_end = round(length * mix_rate)`.
  `AudioDirector.TRACK_FILES` maps menu/city/map/battle, `STINGER_FILES` victory/defeat,
  `SFX_FILES` the 9 sfx; `main_menu._process` picks the track from the visible overlay
  (menu default, city, map, battle when `sim_data.battles` is non-empty) and fires `skill` on a
  new skill round; `_check_map_reports` fires `victory`/`defeat` (+ `coin` on victory);
  settings shows the `Music` / `Sound` buttons and the live state line.
- **City attack (`shared/src/sim.rs`, `lib.rs`, `world.rs`, `sim_tests.rs`)**: `RivalCity`
  (id, name key, pos, level, garrison, initial garrison, loot food/gold, `raided_tick`;
  `CITY_RAID_COOLDOWN_TICKS = 600`) seeded from the shared `GOVERNOR_CITY_SITES` in `world.rs`;
  `MarchKind::CityAttack` with `March.city_id` → `Battle.city_id` → `BattleReport.city_id` and
  `RivalCityView` in `SimSnapshot.rival_cities`; raid validation returns
  `E_CITY_RAIDED` / `E_CITY_UNDER_ATTACK`; victory loots the city's food/gold (x1.5 during the
  Royal Fair event), sets the garrison to the battle survivors and starts the cooldown, a
  timeout restores the surviving garrison; `sim_tests.rs` adds
  `city_attack_raids_a_rival_governor_city`.
- **Alliance territory law**: `gen_territory_overlay.py` `ALLIANCE_BORDER` palettes are sampled
  from the delivered `alliance_border_red`/`_blue` glow and used both for the dotted frontier
  beads and the capital seal (Lions → red, Eagles → blue, others → `border_dotted_gold_loop`);
  the rule text is shown live in the map header (`map.territory_law`) and on the alliance
  management column (`ally.territory_law`) in both locales.
- **Map UI**: selecting a rival governor city sets `map_target_kind = "city"` /
  `map_city_id`, shows the rival city line (`map.rival_city`, troops, loot) with the
  `map.raid_button` label, disables while the city is raided or under an active city battle,
  and sends the march at that tile.

## Pass 12 — fix dryness, Khiyar pass-12 pack (AGENT-SIGNAL v13, 32 assets)

All 32 delivered pass-12 PNGs are integrated as-is (`prepare_khiyar.py` batches them into the
weak atlas; no repaint, no agent-made art).

- **Battle (`world_map_view.gd`)**: the dark burnt-earth slab under battles is gone; the
  fighting now stands on the living terrain. `fx_smoke_light`, `fx_march_dust_light` and
  `fx_sword_clash` are the only effects (light, transparent); both armies are dense facing
  ranks with the large commander at the front, `hp_bar_green`/`hp_bar_red` attached to the
  lines, and the `war_drum`/`command_trumpet` flanks.
- **March (`world_map_view.gd`)**: solid opaque mounted commander (`commander_solid_crimson`
  for Lions, `commander_solid_turquoise` for Eagles) large at the head; behind it ordered
  squads by type (`column_cavalry_ordered`, `column_archers_ordered`,
  `column_infantry_ordered`), the army banner, and light dust (`fx_march_dust_light`).
- **Alliance territory (`gen_territory_overlay.py`, `world_map_view.gd`)**: the pass-10 dotted
  bead frontier is retired; every real frontier run is lined with Khiyar's continuous walls
  (`border_red_continuous` Lions / `border_blue_continuous` Eagles; smaller realms keep a
  sparse, dimmer picket), turn caps `border_red_corner`/`border_blue_corner`, road crossings
  `border_gate_flag`, frontier `border_watchtower` / `border_torches` / `border_stone_emblem`,
  the thinned `border_flags_row`, the capital `border_alliance_plaque` and the
  `alliance_border_red`/`_blue` ground seals. Ground fill stays the subtle heraldic tint
  (alpha ~0.10), nameplates stay small, minimap stays bright.
- **City (`city_view.gd`)**: `city_name_plate_tiny` dwarf nameplates (no overlaps), and the
  life list gains the delivered street/garden/outside-wall pieces: `city_street_crowd`,
  `city_garden_trees`, `farm_outside_wall`, `road_caravan_outside`.
- **Commander screen (`main_menu.gd`)**: `CmdHeroArt` paints the delivered `commander_card_full`
  (card body cropped to its 74.1% panel, aspect-fit, breathing tint) behind the hero column;
  name 28 px, points/level/power 17-19 px, roster cards brightened (`CmdRosterCard` tint),
  complete equipment row kept.
- **Alliance panel (`main_menu.gd`)**: `AllyCrestArt` composes `alliance_member_frame` +
  `alliance_flag_emblem`; `alliance_hall_large` paints the chat stage; member rows carry
  role-tinted `alliance_rank_badge`; treasury `alliance_chest`, territory
  `alliance_territory_map` with the short law line (`ally.territory_law_short`), a new
  diplomacy block with `diplomacy_shield` (lists the other realms from the snapshot;
  `ally.diplomacy_*` keys), `alliance_festival_banner` on the tab row; the members list sits
  in a bounded scroll stage so the whole panel fits 1280x720 (no dark empty bottom).
- **Menu/settings (`main_menu.gd`)**: `MenuCalmArt` draws the delivered calm royal plate
  (`menu_bg_calm`, rows cropped 0.217..0.758, centered, breathing alpha) under the menu column
  and `menu_corner_gold` frame corners; settings gets the same gold corner ornaments on the
  screen corners plus the `royal_living.gdshader` background, so every screen has continuous
  motion.
- **Honest partials**: the diplomacy panel is display-only (the server has no treaty/pact
  system yet); `alliance_territory_map` / `alliance_chest` / `alliance_festival_banner` are UI
  art over real snapshot data; territory law enforcement itself is pass-11's existing rule
  (bonus inside, no outside attacks, no outsider flags).

## Pass 13 — thin ground borders, readable battle/march, larger city + living outside, clean commander/alliance/menu (AGENT-SIGNAL v14, 32 assets)

All 32 delivered pass-13 PNGs (pack commits `c64f25c`, `efa9cac`, `79c5293`, `01c728c`,
`8704bcf`; working tree now holds 406 pack PNGs, the 32 `.b64` transfer files removed) are
integrated as-is through `prepare_khiyar.py` (§ weak atlas 2048x10432 / 344 sprites; no
repaint, no agent-made art).

- **Alliance border — thin flat ground lines (`gen_territory_overlay.py`, `world_map_view.gd`)**:
  the pass-12 continuous walls/fence and giant plaque are retired. Every real frontier run is
  baked from the delivered thin strips `border_red_thin` (Lions) / `border_blue_thin` (Eagles) /
  `border_gold_dotted_thin` (other realms) in 2.4-tile chunks lying on the ground, with
  `border_red_thin_corner` / `border_blue_thin_corner` turn caps, `alliance_plaque_small`
  capital seals, and small `border_stone_tiny` (26) / `border_torch_tiny` (25) props along the
  line; **nothing reads as a wall, the city beside the border stays visible**.
- **Battle (`world_map_view.gd`)**: `hp_bar_small_green` / `hp_bar_small_red` (cropped pill
  fill + dark mask, 88-116 px wide) sit attached right above each army's own drawn top rank
  (`atk_top_y` / `def_top_y` tracked from the real sprite bounds, never a detached bar at the
  frame top; numeric `159 / 165`, `71 / 85` above each bar). Royal vanguard leads with the
  delivered `commander_marker_bright` (156·bu, mirrored) + `selection_ring_small`, the warband
  with its chief; dense facing ranks read by type (`column_cavalry/archers/infantry_ordered`,
  `squad_siege`, squads), tall `army_flag_crimson` / `army_flag_turquoise` flank the lines,
  round caption/skill pips sit in the gap between the two bars.
- **March (`world_map_view.gd`)**: `_khiyar_march_blocks` / `khiyar_march_rear` /
  `_draw_khiyar_march_ordered` build an ordered column: `commander_front_column` leads (large
  commander in front, guards behind), 1-3 `march_column_ordered` bodies form the dense column,
  then one ordered block per arm (`column_cavalry/archers/infantry_ordered`) trails by type,
  with the army flag beside the head (`army_flag_crimson` / `army_flag_turquoise`), light dust
  (`fx_march_dust_light`) and a ground cover rect so the column is fully visible on open ground
  (camera framing uses `khiyar_march_rear`).
- **City (`city_view.gd`)**: bigger, denser buildings (keep 0.74→0.86, farm 0.58→0.68,
  lumber/quarry/gold_mine/barracks 0.56→0.66, market/hospital/temple/warehouse 0.46-0.50 →
  0.54-0.58, districts 0.42-0.46 → 0.50-0.54, fill pieces 0.38-0.54 → 0.45-0.58); clean labels
  from `city_plate_tiny2` (left 65% plaque, rows 0.309..0.578) instead of the old plate;
  countryside ringed with the delivered living-outside vignettes: `wheat_farm_farmer` ×2,
  `dirt_road_caravan` ×2, `village_outside` ×2, `watermill_river` ×2, `orchard_trees` ×2,
  `market_outside_gate` ×2, `stone_bridge_river`, `watch_hill_flag` ×3 (16 placements).
- **Commander screen (`main_menu.gd`)**: `CmdHeroArt` prefers `commander_card_clean` (clean
  gold card, body 81.6%, warm tint) behind the hero column, `portrait_frame_clean` (body
  `Rect2(0.125, 0.195, 0.741, 0.639)`, frame 236x302) frames the portrait, and
  `progress_bar_thin` (aspect-fit 440:69, dark mask over the fill) draws the XP bar full width
  of its spacer; detail panel compressed (pad_v 2, title 16, talent paddings 2/1, buttons 22,
  icons 22, equip rows sep 2) so all three equipment rows and the whole card fit 1280x720 with
  large readable text.
- **Alliance panel (`main_menu.gd`)**: `_make_ally_panel` + new `BrightPanel` draw the
  delivered bright plates (`alliance_chat_frame` left 0..0.715 / mid 0.755..1.0,
  `alliance_panel_bright` right 0..0.795); the chat stage backs its messages with the bright
  `alliance_panel_bright` crop (`CropSprite`, breathing alpha) instead of the dark hall. Fonts
  raised across title/subtitle/member/role/power/tech/help/diplomacy/chat rows, management
  column compressed to fit 720p, every section (members, ranks, help, tech, territory,
  diplomacy, chat) present on one screen.
- **Menu (`main_menu.gd`)**: `MenuCalmArt` prefers `menu_bg_no_fire` (band rows 0.252..0.982,
  plate `min(w*0.54, 690)` x up to `h-150` centred, dark backing + warm breathing plate) and
  hides the pass-11 corner torches; the entry button is the delivered `menu_button_simple`
  9-slice (`_khiyar_region_style` crop 0.095..0.810 / 0.276..0.688, 400x78, hover/pressed
  tint, bold outline) on a 470x94 holder. Settings keeps the gold corners + `royal_living`
  shader. Continuous motion on every screen incl. the new `CropSprite` pulse; original
  music/sound unchanged from pass 11 (`docs/audio-evidence-pass-11.md`).
- **Honest partials**: systems parity is unchanged this pass — see the Pass 13 parity
  checklist in `PROGRESS.md` for what stays partial (diplomacy server treaties, equipment
  sets/talent depth, rally window, one interactive home city, etc.).

## Pass 14 — exact Rise of Kingdoms rebuild: city HUD, world map HUD, commander, alliance (AGENT-SIGNAL v17/v18)

Scope (AGENT-SIGNAL v18 re-issuing v17, two-pass deadline): rebuild the four target
screens to the exact composition of Khiyar's reference images
(`assets/khiyar/screen_city_hud_exact.webp`, `screen_world_map_exact.webp`,
`screen_commander_exact.webp`, `screen_alliance_exact.webp`) and
`assets/khiyar/LAYOUT-SPEC.md` (1920x1080 positions/sizes), scaled to 1280x720.
No server/model changes; no new art invented — only Khiyar pack sprites (406 PNGs) and
`_hud_*` procedural chrome drawn in code (gold-ring discs, chips, bars) around them.
Engine decision pass: composition, HUD density and continuous motion are pushed close to the
reference so Godot/sprite method can be judged on these stills + GIFs.

1. **Shared HUD kit (`main_menu.gd`)** — `HudRoundArt` (dark disc + gold ring + atlas icon +
   pulse), `HudBigButton` (84 px round city/map toggle with caption + dot + pulse),
   `HudPortraitArt` (right 76.6% crown ring of `avatar_frame` over a shader-cropped face),
   `HudMiniArt` (gold-framed `minimap_painted` + ping), `HudBarArt` (`progress_bar_thin`
   with an authoritative fraction; one dim draw at 0), `_hud_circle_shader_get`,
   `_hud_round_button`, `_hud_round_text_button`, `_hud_res_chip`, `_hud_player_block`,
   `_hud_minimap`, `_hud_nav_pressed`. All new animated art is registered in `hud_anim_art`
   and advanced in `_animate_motion` (frozen by `CaptureFreeze` for stills, never for GIFs).
2. **City HUD (`_build_city_hud`, `_build_city_bottom_panel`)** — top-left circular governor
   portrait with name (15) / power (17, `skill_sword`) / VIP (13, `crown_glowing`) + red gem;
   top-centre five equal resource cells (food/wood/stone/gold/gem, 112 px, `panel_small` chip
   + atlas icon + live value + green circular `+`); top-right framed minimap (138x96,
   `minimap_painted`) with coords chip and round expand button (`world_map_icon`); left
   column five 48 px round buttons (settings, rankings, commanders, skill book, events) and
   right column five 48 px round buttons (events, reports, alliance, mail, chest/trade) with
   notification dots; bottom-left chat bar 428x36 with live preview; bottom-right big 84 px
   City toggle (`HudBigButton`) + map 62 px + army 46 px round buttons; the scene stays
   clear in the centre — the building panel (`city_bottom_panel`) only appears after the
   player selects a building (`city_panel_user`), anchored bottom-centre with selection,
   production, queue, upgrade/train/move controls all live from the snapshot.
3. **World map HUD (`_build_map_hud`)** — same portrait block and five resource cells
   (gold/food/wood/stone/gem); top-right framed live minimap (`map_minimap` script) + coords
   chip (`X: … Y: …` from the hovered/selected tile) + compass-centre, zoom in/out round
   buttons; left column five 48 px round buttons (quests, commanders, trade, reports,
   alliance) and right column six (events, rankings, alliance, mail, lute, settings); bottom
   left 336x128 chat panel with four live rows (`_refresh_map_chat` from `sim_data.chats`)
   plus input row; bottom-right big 84 px City button + army 46 px + orders 46 px + round
   close; the march/selection panel (`map_bottom_panel`) appears only when a node, camp or
   city target is selected (troop ±, march label, send). Territory borders stay the thin
   red/blue ground strips from pass 13, recipients/HP bars/ordered march from pass 13.
4. **Commander screen (`_build_commanders_overlay`, `_refresh_commanders_ui`)** — left hero
   card 296x556: single `portrait_frame_clean` 280x352 (no double card) with the held
   portrait over a dark mat, the painted `star_row` (170 px, veiled unearned stars at 0.32
   alpha on a 148 px band) over the portrait foot, title (11, ellipsis), talent points
   (12) and XP line (12) centred below; top-centre round level badge (number 26), 430x42
   name plate (22), `HudBarArt` XP bar 420x20 + `commander_star` gem; centre four equal
   skill cards (236 px tall, 60 px icon, name 12, level 13, pips, tight upgrade/level
   button) over two/three big 58 px action buttons (`_style_cmd_big_action`, red Train /
   blue Star ascension / green Active) + cost lines; right 420 px talent panel (2x2 cards,
   icon 22, name 15, desc 12, Unlocked/Unlock/need-stars button) over 420x196 equipment
   panel: six 54 px square gear slots in a row (3 live forgeable slots `skill_sword`/
   `equip_armor`/`equip_ring` lit, 3 remaining `equip_helmet`/`equip_boots`/`equip_necklace`
   veiled) + three forge rows (icon, name/tier 12, forge button 172 px with tight margins);
   bottom 912x138 roster strip (8 bright `commander_list_card_single` cards, at most 3
   stars, `Lv N` line, name 9-10 px); help `?` and close `✕` round buttons top-right;
   hidden legacy titles + stat cells stay in the tree so snapshots/tests keep working.
5. **Alliance screen (`_build_alliance_overlay`, new pages)** — top row of six equal section
   tabs (Members / Technology / Help / Territory / Diplomacy / Chat; each a 46 px crimson
   banner button with the delivered icon, active tab gold) + round close `✕`; body three
   columns — left 304 px panel: `AllyCrestArt` (268x194, `alliance_member_frame` +
   `alliance_flag_emblem`), name 21, tag 13, leader 12, three stat boxes (members / power /
   flags, live ints), hint, create row (name/tag/create) or join/leave buttons; centre
   expand panel: page title + icon and the active page — member rows (52 px, rank badge 30,
   name 15, role 14, power 14; live from snapshot) / alliance tech (4 rows, Upgrade
   buttons + Donate) / help requests (live rows + Help) / territory & flags (map icon 78,
   flag count, law text, Plant flag) / diplomacy (shield 46 + other realms neutral) / chat
   log page (`CropSprite` bright backdrop + message rows); right 398 px panel: painted
   `alliance_territory_map` map (cover-cropped, 276 px) over the treasury chest panel
   (`alliance_chest` + live treasury/contribution line, 4 item slots + `reward_chest`,
   `HudBarArt` treasury-toward-next-tech bar, Donate button); bottom: status line + chat
   bar (44 px governor portrait, two live preview lines of the latest messages, channel
   chips Kingdom/Alliance, input, Send) + four 118x64 big action buttons (Help / Donate /
   Tech / Plant flag). Every existing binding (`ally_members_box`, `ally_tech_*`,
   `ally_help_box`, `ally_flag_*`, `ally_diplo_*`, `ally_create_*`, `ally_tab_*`,
   `ally_input`, `ally_send_button`, `ally_status_label`) is preserved.
6. **Locale + tests** — 10 new locale keys (`ally.tab.members|tech|help|territory|diplomacy|chat`,
   `ally.act.help|donate|tech|flag`) in both `en.json` and `fa.json`; parity 568 keys.
   `_tight_button` gives dense card buttons slim content margins so 10-12 px labels are
   never clipped; `align_center` meta keeps HUD/commander/alliance centred labels centred
   under `_apply_direction` in fa RTL. `shell_test.gd` still passes; playtests unchanged.
7. **Animation + music** — every new HUD overlay piece is animated (`hud_anim_art` pulses,
   `HudBigButton` dot pulse, `CropSprite` breathing bright panels, `_wire_button_motion`
   hover/press easing); 10 motion GIFs regenerated (shell, chronicle, gate, map, march,
   city, economy, commanders, battle, alliance). Original music unchanged from pass 11
   (15 WAVs via `scripts/gen_music.py`, `audio_director.gd`, `docs/audio-evidence-pass-11.md`).
8. **Honest partials** — no server systems changed this pass: diplomacy remains
   display-only (no treaty/pact intents), no rally window, equipment server model still has
   3 forgeable slots (the 6-slot row shows 3 live + 3 veiled presentation slots), talent
   depth shallow, one interactive home city, world 40x40. See the Pass 14 checklist in
   `PROGRESS.md`.

### Pass 14 addendum — HudPaint draw-budget consolidation

The first cut of the city/map HUDs used one styled node per chip/button and measured 227
draw calls on the city screen (gate is <=150). `HudPaint` (one canvas item per HUD) now
paints the whole HUD in batched runs — rect fills -> disc mask -> ring mask -> face
textures -> Khiyar atlas sprites -> overlay rects -> dots -> text grouped by font size —
using two runtime white masks for the procedural disc/ring chrome. Every clickable control
is a zero-draw hit `Button` (StyleBoxEmpty) and every text/icon is still driven by hidden
`Label`s that the existing snapshot code updates, so nothing in the refresh logic changed.
Measured weak perf after the consolidation: shell 93, chronicle 75, gate 93, map 103, city
113-114, commanders 148, march 102, battle 126, alliance 91 draw calls; RAM 81.3-83.5 MB;
texture memory 245.6-246.7 MB; 10 motion GIFs + 22 goldens (`mean_diff 0.000`) refreshed.

## Pass 15 — last Godot/sprite pass (AGENT-SIGNAL v19: Mozaffar's defect list)

Scope: fix the six visual defects from the Pass 14 review (text clipping, commander,
alliance, world map, city, fa/en HUD mirroring) using only the delivered 406-PNG Khiyar
pack and code-drawn chrome; no server/Rust changes, no new art, gate stays CLOSED, stage
10+ frozen.

1. **Text clipping** — `BigActionBtn` (one canvas item: delivered icon + caption shrunk to
   `size.x - 14`) replaces the plain Button on commander Train/Star/Active and the four
   alliance big actions; `_compact_button_style` pads 5 px so labels sit inside the red
   field; `_compact_panel_style(border, pad_h)` takes a horizontal pad (alliance member /
   tech / help rows pass 18-20 px, clearing the 24 px 9-slice frame that clipped the power
   digits in fa and en); `HudPaint._fit_text` (cached per string/width/size) ellipsizes
   painted HUD text wider than its plate (map chat rows); the map march/selection panel
   moved from y 618-710 to y 484-576 so it no longer covers the chat panel, the bottom-right
   round buttons or the close X; commander talent descriptions are a `RichTextLabel`
   (11 px fa / 12 px en, RTL direction, word-smart wrap, height 34) that fits inside the
   card; roster names / level chips shrink to fit; alliance treasury panel margins 16-18 px;
   equip slot boxes 44 px (icon 30), forge buttons 200x24, `ally_send` 86x34.
2. **Commander** — XP bar (420x20 `HudBarArt`) visible under the name plate; level badge is
   the round gold-ring medallion (`Lv 8` / `سطح ۸`); equipment slots show bright delivered
   icons; roster earned stars are bright gold star medallions and unearned ones dark
   silhouettes; `CmdHeroInfoArt` draws the five centred hero lines (title, role, talent
   points, power, XP). Draw budget: dropping the xp gem, talent header icon and 3 redundant
   equip-row icons and hiding `cmd_particles` in Khiyar mode brings commanders from 154 to
   148 draws (<=150 gate).
3. **Alliance** — member rows: 46 px framed portrait chip (`_portrait_tex` over
   `_hud_circle_style`), name 15 / role 13 / power 13 line and a second gold `HudBarArt`
   power bar (10 px); self row gold. The raw `ally_fa` literal seen in pass 14 was the
   capture harness's governor name (`--gate-user=ally_fa`); `capture_screenshots.sh` now
   uses Darian (en) / Ardeshir (fa) and a fresh authoritative server per language. Chat bar
   preview lines 12 px, ellipsized, clear of the four big action buttons.
4. **World map** — `scripts/gen_territory_overlay.py` rewritten: frontier runs stamp the
   hi-res `border_red_thin.png` / `border_blue_thin.png` sheared along the iso edge, upright
   `alliance_plaque_small` flags (x5), thin corners (6), stone/torch posts (51) and three
   gold-bead loops (`border_gold_dotted_thin`); owned 477 tiles; fills `sample*tint*0.78 +
   alliance colour*0.22` at alpha 0.16 + 0.05 grain. `world_map_view.gd` city nameplates are
   compact RoK tags (0.90 dark body, alliance-colour frame + left pip, gold for royal, name
   11-15 px + `tag · level`); `road_segment` slab stamping removed; `_draw_water_life` adds
   living `river_boat_waves` shimmer (<=8 lod0 / 4 otherwise) with pulse, drift and fade.
   `scripts/gen_world_ground.py` regenerates the 3072x1574 ground: calmer tile variation
   (no patchwork quilt), organic meandering thin roads, depth-graded water.
5. **City** — `city_view.gd`: compact 16 px label plates at 12 px text, gold level badge
   circle r 7.8, anti-overlap stacking (dy 0/18/36/54/72), district captions retired;
   `main_menu.gd` city HUD right column moved to y 176 (below the minimap expand button at
   y 132-164) and big-button captions placed at 0.56 radius on a caption pill.
6. **Mirroring** — one RTL rule (`_is_rtl()`): portrait/minimap/cells right, chat right,
   round columns and big buttons left in fa; checked at 1280x720 in both languages.

Measured weak perf after pass 15 (`docs/perf/stage-09-slice-weak.md`): draws 75-148
(shell 93, chronicle 75, gate 93, map 117, city 96, live 96, commanders 148, march 117,
battle 126, alliance 93; gate <=150), RAM 81.3-83.7 MB (<=800), texture 245.6-246.7 MB
(<=256), assets 118.60 MB (<=500); 568 locale keys; 22/22 goldens `mean_diff 0.000`;
10 motion GIFs regenerated; review pack `screenshots/khiyar-pass-15/` (26 PNGs + 10 GIFs).
