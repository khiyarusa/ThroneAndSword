# SOURCES

Every tool/asset: name, version, URL, licence, date verified, SHA-256. Assets CC0/original only; record per-asset rows here before use. No Lilith assets ever.

## Tools (pinned at stage 00, verified 2026-12-26)

| Tool | Version | Licence | Source / URL | SHA-256 | Notes |
|---|---|---|---|---|---|
| Godot Engine (Linux x86_64 editor) | 4.8-stable (official.6b1d9928d) | MIT | https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip | `df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893` (zip) | Downloaded and hash verified on Moz3; digest matches GitHub release asset digest. |
| Godot export templates | 4.8-stable | MIT | https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_export_templates.tpz | `b8469c093e25fab3b78c8e3e12474cd962550116ba363eac7bb83adc9c730c78` | Downloaded (1.3 GB) and hash verified; matches GitHub release asset digest. Stored outside repo (`/root/tools/godot/templates.tpz`). |
| Rust toolchain | 1.101.0 | MIT / Apache-2.0 | https://static.rust-lang.org/ | n/a (rustup component manifest) | Preinstalled on Moz3 (`rustc 1.101.0 4fe83d837 2026-12-22`); pinned in CI via `dtolnay/rust-toolchain`. |
| Cargo crates | pinned in `Cargo.lock` | MIT / Apache-2.0 (per crate) | https://crates.io/ | checksums in `Cargo.lock` | `serde`, `serde_json`, `thiserror`, dev `proptest`; stage 02 added `argon2` (MIT/Apache-2.0), `sha2` (MIT/Apache-2.0), `getrandom` (MIT/Apache-2.0), `rusqlite` (MIT, bundled SQLite public domain), optional `postgres` (MIT/Apache-2.0), dev `tempfile`. Exact versions and checksums locked in committed `Cargo.lock`. |

## Fonts (OFL 1.1, verified 2026-12-26)

| Asset | Version | Licence | Source / URL | SHA-256 | Path |
|---|---|---|---|---|---|
| Vazirmatn Regular | v33.003 | SIL Open Font License 1.1 (`client/licenses/Vazirmatn-OFL.txt`, sha256 `17e355067c8284f47743a1ee3b1ef7ff684ff0601eda357f9353b10b3016ab31`) | https://github.com/rastikerdar/vazirmatn/releases/download/v33.003/vazirmatn-v33.003.zip | `b69fd4c680b8f3f225feabcc655a2c585d97627b8f5f5c0f9985e894069f3a56` | `client/assets/fonts/Vazirmatn-Regular.ttf` |
| Vazirmatn SemiBold | v33.003 | SIL OFL 1.1 | same archive | `3f239d8364c14ee32c46b6839fa197c28958358b82a9673d2c6acc8506d78bc5` | `client/assets/fonts/Vazirmatn-SemiBold.ttf` |
| Vazirmatn Bold | v33.003 | SIL OFL 1.1 | same archive | `f635fdbea28f265de395ba83b4b1570dcf2f58d13c65469e61903b1c2d2ae723` | `client/assets/fonts/Vazirmatn-Bold.ttf` |
| Cinzel variable | main branch (Google Fonts, downloaded 2026-12-26) | SIL OFL 1.1 (`client/licenses/Cinzel-OFL.txt`, sha256 `f2b3029aba64c378bf0963b62945eee15e564fe4330b934c8f2eb058282b5e83`) | https://raw.githubusercontent.com/google/fonts/main/ofl/cinzel/Cinzel%5Bwght%5D.ttf | `f4d83d34d1f6c741193e4acf4b3dff9531e5a67b6aa65228d00a7db72a4e0f34` | `client/assets/fonts/Cinzel.ttf` |

## Original procedural assets (generated in-repo, no third-party art)

| Asset | Licence | Generator / source | Date | SHA-256 |
|---|---|---|---|---|
| `client/assets/theme/emblem.svg` (royal star/sword/crown emblem) | Original, project-owned | `scripts/gen_ornaments.py` (procedural geometry, sha256 `a46e51ae6d38870033d4c3572a49b283da02c51c8fa019e92c4ac50178e0b58c`) | 2026-12-26 | `0b915857ab77ffea976d59715c974b22164cacc32b4ac911472b9211eceeed3d` |
| `client/assets/theme/divider.svg` (gold divider) | Original, project-owned | `scripts/gen_ornaments.py` | 2026-12-26 | `749cf66a815646106b67964f6d9cefcd5ba4687ea5df25503710dd559a5c6b0c` |
| `client/assets/theme/backdrop.svg` (navy depth, warm glow, vignette 1280x720) | Original, project-owned | `scripts/gen_ornaments.py` | 2026-12-26 | `1cc54f67b9f72a174269037050609b34ca21e1f8364d24fe44215c74d0eda5eb` |
| `client/assets/theme/pattern.svg` (girih 144x144 tile) | Original, project-owned | `scripts/gen_ornaments.py` | 2026-12-26 | `a7e8494206c9414274d65942b7415f33cf9de748cd8ced5ee84e7bf18b34d9f9` |
| `client/assets/theme/ember.svg` (gold dust particle sprite) | Original, project-owned | `scripts/gen_ornaments.py` | 2026-12-26 | `2b465d6b14bb994cf2d5abfbf1a159f04be0291e5a66df669eb3738416fddc16` |
| `client/assets/theme/banner.svg` (crimson royal banner, 140x240) | Original, project-owned | `scripts/gen_ornaments.py` (procedural geometry; script sha256 `6b2f5211203c95d579501d0fc554e44feb6bb8fd6134ca5ebf0cc92f0ba88b9e`) | 2026-12-26 | `75cc074e031f3a18475c7ad489f75326faa60b3d58d070125716e37d8e6928a2` |
| `client/assets/theme/torch.svg` (wall sconce fire, 120x210) | Original, project-owned | `scripts/gen_ornaments.py` | 2026-12-26 | `c7868f1d743fd218f6ec8aea23e7e27e46afd73dd3548ed8cbdb6814f3255038` |
| `client/assets/theme/caravan.svg` (marching column silhouette, 320x96) | Original, project-owned | `scripts/gen_ornaments.py` | 2026-12-26 | `60194964b45699b9f0639ba445529b6a5675ce126fc8a22eab895a38e5a6dd28` |
| `client/assets/theme/royal_living.gdshader` (living backdrop: clouds, river, torch glow, gold dust) | Original, project-owned | Hand-written GLSL in repo; weak tier uses 2 noise octaves | 2026-12-26 | `d6a285f17ff77472a3298dd45604c810bc298985277ffb6420cfad9be8972d2c` |
| `scripts/gif_from_pngs.py` (stdlib PNG-frame to GIF encoder for motion evidence) | Original, project-owned | Pure Python stdlib (LZW GIF89a); no third-party tools | 2026-12-26 | `5f7ee75c0b7ce69e07ebc8b49b2c17147d6d01966320a5f9834a41fd5eb5f63c` |
| `client/assets/map/terrain_atlas.png` (procedural terrain tile atlas, 16 tiles 1024x512) | Original, project-owned | `scripts/gen_terrain_atlas.py` (layered value noise + hand-tuned royal palettes; approved procedural terrain pipeline) | 2026-12-26 | `75d41a4c6e09d898b270a18f52604813ae98d01826eb623de436e425462d9418` |
| `client/assets/map/terrain_atlas.json` (terrain atlas metadata) | Original, project-owned | `scripts/gen_terrain_atlas.py` | 2026-12-26 | `795478e8a03d6fe231f04f1779c4b0308364e7c9e6aa9f6b6953d9770db4d0ef` |
| `client/assets/map/sprites_atlas.png` (procedural royal map sprite atlas, 13 sprites 1280x1280) | Original, project-owned | `client/tools/render_map_sprites.gd` (Godot 3D procedural models, locked sun angle, orthographic isometric render) | 2026-12-26 | `bdb15a56e99d390a2c08f77167ef97ebdca2dfc3a0df285bc530c4ae542865dd` |
| `client/assets/map/sprites_atlas.json` (map sprite atlas metadata) | Original, project-owned | `scripts/pack_map_sprites.py` | 2026-12-26 | `7da45a0907440f26b8d480afdb6c10875bb4f969fc8ef0789ec1bd6dcd3a9299` |
| `client/assets/map/sprites/detail_noise.png` (procedural material detail noise 64x64) | Original, project-owned | generated in-repo via stdlib script during stage 03 (procedural value noise) | 2026-12-26 | `ba84dbbe1f4eb9cff65c834c09eb6931140c7bf021c48787fc6aa391b356290b` |
| `client/assets/map/map_clouds.gdshader` (living map cloud-shadow shader) | Original, project-owned | hand-written GLSL in repo; weak tier 2 noise octaves | 2026-12-26 | `277eae5c0d1bb3ed82d0d83e34941b33020d74589f420aef9122b472804602b1` |
| `scripts/png_io.py` (PNG stdlib I/O helper) | Original, project-owned | hand-written stdlib Python | 2026-12-26 | `2571eedb59331c20114a23d5c33506617a26b48c7a672671fdc7cb86944d3ecd` |
| `scripts/gen_terrain_atlas.py` (terrain atlas generator) | Original, project-owned | hand-written stdlib Python | 2026-12-26 | `455a0312f4b6e5332c035aec3561e321922325484d319fd5c95d920ac9612080` |
| `client/tools/render_map_sprites.gd` (map sprite 3D renderer) | Original, project-owned | hand-written GDScript for Godot 4.8 (original geometry only) | 2026-12-26 | `1bf150fa5bdbbf2c0774b1bade586f10b3b151d37122dc052f83afb749c2ae4a` |
| `scripts/pack_map_sprites.py` (map sprite packer) | Original, project-owned | hand-written stdlib Python | 2026-12-26 | `3b8ca177703e98b7bbcc46f77f9aec19d9b627c1a2856c096bb51744b93d9a69` |
| `client/assets/city/city_ground_atlas.png` (procedural city ground tile atlas 16 tiles 1024x512) | Original, project-owned | `scripts/gen_city_ground.py` (procedural noise + royal paving/garden palettes) | 2026-12-26 | `6ddab73bab357ed86046775fea3d66dab757f1abbbe8783b81d697f37d31f9fa` |
| `client/assets/city/city_ground_atlas.json` (city ground atlas metadata) | Original, project-owned | `scripts/gen_city_ground.py` | 2026-12-26 | `100f2f84b6d4c6b2c377b76dbaef9282a57383b53238f0d4f04cc8a76943da5f` |
| `client/assets/city/city_sprites_atlas.png` (procedural royal city sprite atlas 18 sprites 1280x1600) | Original, project-owned | `client/tools/render_city_sprites.gd` + `scripts/pack_city_sprites.py` (Godot 3D procedural models, locked sun angle) | 2026-12-26 | `cb542645b3822009a23803af451fb4504a76554a972568b0546278ce815c151f` |
| `client/assets/city/city_sprites_atlas.json` (city sprite atlas metadata) | Original, project-owned | `scripts/pack_city_sprites.py` | 2026-12-26 | `122287cdd8103c7ac4082a3ae5d07a098e0967db632c9e4818beb724844f13dc` |
| `scripts/gen_city_ground.py` (city ground atlas generator) | Original, project-owned | hand-written stdlib Python | 2026-12-26 | `a26fc9c5fd0e99b1b7ddbe3232170bfc9a589ebdb9df7cefaf31539a7d8acf67` |
| `client/tools/render_city_sprites.gd` (city sprite 3D renderer) | Original, project-owned | hand-written GDScript for Godot 4.8 (original geometry only) | 2026-12-26 | `2a249f97db1d6daa3a6270b026663b6ba8480d4d4db3c3b39beecd5d6b218e8c` |
| `scripts/pack_city_sprites.py` (city sprite packer) | Original, project-owned | hand-written stdlib Python | 2026-12-26 | `5ce5e822e92d34afe994a1184974ab87c40808b3471d91be85c7aef45674666d` |
| `client/assets/commanders/ardeshir.png` (original commander portrait Ardeshir 512x512) | Original, project-owned | `scripts/paint_commanders.py` (procedural 2D painted illustration pipeline: layered vector shapes, skin/cloth shading, facial features, rim light, painted citadel backdrop, canvas grain; 3x supersampled; original character, no third-party likeness) | 2026-12-27 | `51b624977f3a132b3d5d77d72808721543e06a739e434c7c26ec7a268144b485` |
| `client/assets/commanders/shapur.png` (original commander portrait Shapur 512x512) | Original, project-owned | `scripts/paint_commanders.py` (procedural 2D painted illustration pipeline: layered vector shapes, skin/cloth shading, facial features, rim light, painted citadel backdrop, canvas grain; 3x supersampled; original character, no third-party likeness) | 2026-12-27 | `11d72910502cb66692c14343a0c6da55463397688d48f0ed90e7de2a1446fce2` |
| `client/assets/commanders/farrokh.png` (original commander portrait Farrokh 512x512) | Original, project-owned | `scripts/paint_commanders.py` (procedural 2D painted illustration pipeline: layered vector shapes, skin/cloth shading, facial features, rim light, painted citadel backdrop, canvas grain; 3x supersampled; original character, no third-party likeness) | 2026-12-27 | `3c4d75e364cf3fb30ed37f870a74a5654c929adb15789acd3a00fa3fa2e99b4e` |
| `client/assets/commanders/kianoush.png` (original commander portrait Kianoush 512x512) | Original, project-owned | `scripts/paint_commanders.py` (procedural 2D painted illustration pipeline: layered vector shapes, skin/cloth shading, facial features, rim light, painted citadel backdrop, canvas grain; 3x supersampled; original character, no third-party likeness) | 2026-12-27 | `ffe9c9291e514b425a7d69972cfbcb43fbbb73292ae2d5e94f3769cc13047818` |
| `client/tools/render_commanders.gd` (commander portrait 3D renderer) | Original, project-owned | hand-written GDScript for Godot 4.8 (original geometry only) | 2026-12-27 | `451acb4d0df3a983321525cf97daafc1ede40ae86aa51d97fde9d81951a33c25` |
| `scripts/postprocess_commanders.py` (commander portrait post-process) | Original, project-owned | hand-written stdlib Python (color grade, brush texture, vignette) | 2026-12-27 | `3856654d0f923ef4cbec3addc4fc7cf5fbb217e414ec716cff762ee0094721ca` |
| `client/assets/theme/star.svg` (royal star icon 64x64) | Original, project-owned | `scripts/gen_ornaments.py` (procedural geometry; updated script) | 2026-12-27 | `70e66817d1e57197e9d32504bcd2da57936f6d4d0c3d362d28833e5d56570234` |
| `client/assets/theme/alliance_crest.svg` (original sun-shield alliance crest, 192x224) | Original, project-owned | `scripts/gen_ornaments.py` (procedural geometry) | 2026-12-27 | `af444c3107b3f42a2b799462398a6e878ac4dd9d80087451e797c5d2bc0438db` |


| `scripts/paint_commanders.py` (painted commander portrait generator) | Original, project-owned | hand-written Python + Pillow/numpy layered 2D painting pipeline (original geometry only) | 2026-12-27 | `83bf7da5b91b6da4a03c6a6f14f0721eecdb4f74fd4bc4a46b16b09a40e7e906` |
