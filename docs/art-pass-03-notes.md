# Art Pass 3 working notes (resume point)
- HEAD before WIP: bb90b43 (Art Pass 2 evidence, CI 52103264454 green).
- Preserved WIP: dense kingdom map (19 governor cities, 8 extra nodes, patrols, alliance-colored plates),
  regenerated painted world ground at SCALE 0.60 (3072x1574), repainted city ground with outer gardens,
  locale keys map.city.12-19 + map.level_short (330/330 parity), shared world.rs snapshot matches map_demo.json.
- Fixed WIP crash in scripts/gen_city_ground_world.py (slabs broadcast) and regenerated city_ground_world.png.
- Local Godot requires `--headless --import` after .godot cleanup or screenshots come out blank.
- Observed in /tmp/opencode/ap3: map much denser, but center city plates overlap/clip; city outer garden ground
  repeats small diamond plant motifs (reads tiled) -> fix next; commanders/battle still need painted upgrades.
