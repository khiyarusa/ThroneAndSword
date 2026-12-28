# Art Pass 6 — de-toy material pass + heroic 3D commander rebuild + shell/crest (pre-approval)

Addresses Moz NOTE 22 review of Art Pass 5 / Parity Pass 1:
(a) commanders failed hardest (cute toy bust, cake turban, tiny face),
(b) city/map were oversaturated neon-green diorama with tiny cluttered buildings and crowding labels,
(c) shell overlay hid the live city and the crest was cartoonish.

All art remains original and procedural (real 3D geometry for buildings/commanders/units,
2D only for UI chrome/icons/frames). No Lilith/Rise of Kingdoms assets, names or trade dress.

## What changed

- **Commanders (priority rebuild)**
  - New `mesh_batch.gd` primitives: elliptical lathe cross-sections, tilted boxes, smooth
    ellipsoids, swept tube/torus rolls.
  - Chest-up heroic 3D bust: large stern sculpted face (hooded deep-set eyes, low heavy angled
    brows, aquiline nose, cheek/brow planes, stern mouth, thick moustache), full layered beard,
    broad lamellar cuirass with connected plates + gold row edges + sun medallion, embroidered
    baldric, layered steel/gold pauldrons with tassels, fur-trimmed crimson cloak.
  - Turban is now tilted wrapped cloth rolls in deep crimson / antique gold brocade with
    gold-thread band, jewelled gold cartouche, pearl studs and a modelled swept feather
    aigrette (no white stacked cake discs). Helmet variant: pointed Mamluk steel helmet with
    gold inlay, nasal bar, mail aventail, turban wrap and crimson plume.
  - Portrait scene: dark iwan arch with engraved antique-gold halo rings, crimson drapery on
    both sides, gold braziers with fire particles; warm key + cool rim + warm kicker + hair
    light; 640x640 hero viewport and 320x320 roster thumbnails from the same busts; camera
    reframed chest-up (`center y=2.16, ortho 3.24`).
- **City / world map (de-toy, natural royal palette)**
  - Ground painters repainted: natural sage/olive gardens, warm sand/terracotta paths, muted
    teal water, wheat/olive fields, calmer flecks + mild painterly blur; world map natural
    savanna/olive/muted teal; softer territory overlay and toned-down glow rings.
  - Models: warm sandstone, antique gold, deep crimson, muted turquoise/cobalt glazes; lighter
    `royal_enamel` lattice (less zebra), lower glare/emission on water/surface; warm sun,
    saturation 0.86, softer shadows, subtle depth fog, lifted ambient.
  - City heroes enlarged (keep 1.58, farm 1.32, lumber 1.26, quarry 1.18, gold mine 1.26,
    barracks 1.30); houses 17 -> 10 enlarged, markets 4 -> 2, fountains 3 -> 2, trimmed clutter,
    taller walls (0.64), compact 13px name plates with declutter candidates.
  - Map governor cities enlarged (`royal 1.34`, `player 0.90 + level*0.046`), tree cap 205.
- **Shell**
  - Light vignette (base alpha 0.02 vs 0.16; localized title seat only) and pattern 0.07 so
    the live 3D royal city is clearly visible behind the menu; shell camera zoomed in (0.88).
  - New painted 512x512 original crest `emblem_royal.png` via `scripts/gen_emblem_royal.py`:
    double antique-gold bead rim, deep navy enamel, engraved girih star lattice, crimson
    banner ribbon, upright curved shamshir with turquoise jewel guard/pommel.

## Evidence

- Refreshed stage-00..09 fa/en golden pack: `screenshots/stage-00..08/*.png` + `stage-09/`.
- `screenshots/art-pass-06/` — fa/en shell, map, city, commanders, battle.
- `screenshots/art-pass-06/turntable_city.gif` — real 3D city orbit (24 frames,
  `TURNTABLE_STATS mode=city meshes=28 triangles=117920 materials=14`).
- `screenshots/art-pass-06/turntable_commanders.gif` — real 3D commander bust orbit (20 frames,
  `TURNTABLE_STATS mode=commander meshes=8 triangles=29024 materials=14`).
- Refreshed 9 motion GIFs in `screenshots/stage-02..08/motion/` + `stage-09/motion/`.
- Weak perf: `docs/perf/art-pass-06-weak.md` + `art-pass-06-*.json`: shell 127 draws,
  chronicle 72, map 124, city 99, commanders 137, alliance 72, battle 100 (all <=150 draws),
  RAM <=84.4 MB, texture <=126.4 MB, raw client assets 15.82 MB.
- Shell test: `SHELL_TEST_PASS`; golden regression verified locally (`verify_screenshots.py`).
- Provenance/SHA-256 appended in `SOURCES.md`; pipeline in `docs/16-art-pipeline.md`.

## Side-by-side notes vs Amin reference bar (quality gate)

- **Commanders**: face is now large and readable, stern bearded Mamluk/Persian commander with
  layered armour, halo/arch/drapery portrait staging and dramatic light — no longer a tiny cute
  toy. Still original stylised procedural 3D; painted-portrait brushwork of the reference bar
  is not yet matched (honest gap).
- **City**: warm natural palette, larger hero palace/quarters, readable labels, real 3D water,
  fountains, gardens, people/camels/flags/smoke; neon-green diorama look removed. Still reads
  as a clean stylised 3D diorama rather than a dense painted city illustration (honest gap).
- **Map**: larger 3D cities with alliance tags, muted painted terrain, subtle territory borders;
  less neon, fewer clutter rings. Still stylised low-poly vs painted reference map (honest gap).
- **Shell**: live 3D city clearly visible behind the menu with readable title; crest is a serious
  antique-gold/navy shamshir medallion instead of cartoon crown.

## Honest status

Major visual improvement, NOT self-approved. Amin's screenshots remain the bar; Moz must judge
the refreshed screenshots + motion GIFs. No stage 10+ work has been started.
