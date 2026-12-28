extends RefCounted
## Original procedural 3D royal Persian model library (Art Pass 4).
## Every model is original geometry emitted into MeshBatch material buckets
## (merged meshes -> few draw calls). Coordinates: 1.0 = 1 iso tile, +Y up.
## No third-party or Lilith assets; palette matches docs/16-art-pipeline.md.

const STONE := Color(0.80, 0.66, 0.48)
const STONE_WARM := Color(0.86, 0.74, 0.56)
const STONE_DARK := Color(0.48, 0.35, 0.23)
const MARBLE := Color(0.86, 0.82, 0.72)
const GOLD := Color(0.82, 0.64, 0.30)
const GOLD_DEEP := Color(0.64, 0.46, 0.19)
const CRIMSON := Color(0.52, 0.10, 0.13)
const NAVY := Color(0.10, 0.17, 0.34)
const TURQ := Color(0.12, 0.47, 0.47)
const TURQ_LIGHT := Color(0.28, 0.62, 0.59)
const COBALT := Color(0.16, 0.31, 0.60)
const COBALT_LIGHT := Color(0.30, 0.44, 0.68)
const SAFFRON := Color(0.82, 0.54, 0.22)
const ROSE := Color(0.72, 0.26, 0.30)
const WOOD := Color(0.48, 0.31, 0.17)
const WOOD_DARK := Color(0.27, 0.17, 0.10)
const LEAF := Color(0.19, 0.36, 0.17)
const LEAF_DARK := Color(0.10, 0.22, 0.12)
const LEAF_LIGHT := Color(0.35, 0.47, 0.24)
const PALM := Color(0.20, 0.39, 0.19)
const ROCK := Color(0.56, 0.45, 0.36)
const ROCK_DARK := Color(0.38, 0.29, 0.25)
const SAND := Color(0.82, 0.68, 0.43)
const WINDOW := Color(0.96, 0.78, 0.44)
const SKIN := Color(0.78, 0.57, 0.41)
const STEEL := Color(0.72, 0.78, 0.84)


static func _v(base: Vector3, x: float, z: float) -> Vector3:
	return Vector3(base.x + x, base.y, base.z + z)


static func add_window(mb, base: Vector3, x: float, y: float, z: float, w: float = 0.09, h: float = 0.14, along_x: bool = true) -> void:
	# Emissive arched window: dark frame + warm pane.
	var c := Vector3(base.x + x, base.y + y, base.z + z)
	if along_x:
		mb.add_box("surface", c, Vector3(w * 1.7, h * 1.25, 0.03), STONE_DARK)
		mb.add_box("emissive", c + Vector3(0, 0, 0.012), Vector3(w, h, 0.03), WINDOW)
	else:
		mb.add_box("surface", c, Vector3(0.03, h * 1.25, w * 1.7), STONE_DARK)
		mb.add_box("emissive", c + Vector3(0.012, 0, 0), Vector3(0.03, h, w), WINDOW)


static func add_tower(mb, base: Vector3, r: float, h: float, cap: String = "dome", cap_col: Color = COBALT) -> void:
	mb.add_cyl("surface", base, r * 1.16, r * 0.94, h, 12, STONE_WARM, true)
	# Glazed turquoise tile band + gold ring + arched slit windows.
	mb.add_cyl("glaze", base + Vector3(0, h * 0.34, 0), r * 1.08, r * 1.02, h * 0.26, 12, TURQ_LIGHT, false)
	mb.add_cyl("gold", base + Vector3(0, h * 0.62, 0), r * 1.02, r * 1.02, 0.09, 12, GOLD, false)
	mb.add_cyl("gold", base + Vector3(0, h - 0.08, 0), r * 1.02, r * 1.0, 0.09, 12, GOLD, false)
	_add_win_x(mb, base + Vector3(r * 0.98, h * 0.62, 0.0), r * 0.30, h * 0.20)
	# Crenellation ring.
	var n := 8
	for i in n:
		var a := TAU * float(i) / float(n)
		var p := base + Vector3(cos(a) * r * 0.86, h + 0.06, sin(a) * r * 0.86)
		mb.add_box("surface", p, Vector3(r * 0.34, 0.14, r * 0.34), STONE_WARM)
	if cap == "dome":
		mb.add_cyl("surface", base + Vector3(0, h + 0.04, 0), r * 0.96, r * 0.90, r * 0.34, 12, MARBLE, true)
		mb.add_dome("enamel", base + Vector3(0, h + 0.04 + r * 0.34, 0), r * 0.94, r * 1.40, cap_col, 12, true)
		mb.add_cyl("gold", base + Vector3(0, h + 0.34 + r * 1.62, 0), r * 0.12, r * 0.04, r * 0.55, 6, GOLD, true)
	elif cap == "cone":
		mb.add_lathe("glaze", base + Vector3(0, h + 0.05, 0), [Vector2(r * 1.04, 0.0), Vector2(r * 0.58, r * 0.7), Vector2(0.01, r * 1.8)], 10, cap_col, false)
		mb.add_cyl("gold", base + Vector3(0, h + r * 1.80, 0), r * 0.10, r * 0.03, r * 0.42, 6, GOLD, true)
	else:
		mb.add_box("surface", base + Vector3(0, h + 0.08, 0), Vector3(r * 1.92, 0.10, r * 1.92), STONE_DARK)
		mb.add_box("gold", base + Vector3(0, h + 0.15, 0), Vector3(r * 1.5, 0.06, r * 1.5), GOLD_DEEP)


static func add_minaret(mb, base: Vector3, r: float, h: float) -> void:
	mb.add_cyl("surface", base, r * 1.35, r * 1.0, h * 0.28, 10, STONE_WARM, true)
	mb.add_cyl("glaze", base + Vector3(0, h * 0.28, 0), r * 0.90, r * 0.74, h * 0.52, 10, COBALT_LIGHT if r * 100.0 > 9.0 else TURQ, true)
	mb.add_cyl("gold", base + Vector3(0, h * 0.44, 0), r * 1.0, r * 0.94, 0.07, 10, GOLD, false)
	mb.add_cyl("gold", base + Vector3(0, h * 0.80, 0), r * 1.42, r * 1.42, 0.07, 10, GOLD, true)
	mb.add_cyl("surface", base + Vector3(0, h * 0.86, 0), r * 0.76, r * 0.64, h * 0.09, 10, STONE_WARM, true)
	mb.add_dome("enamel", base + Vector3(0, h * 0.95, 0), r * 0.90, h * 0.18, COBALT if r * 100.0 > 7.8 else TURQ, 10, true)
	mb.add_cyl("gold", base + Vector3(0, h * 1.10, 0), r * 0.16, r * 0.04, h * 0.14, 5, GOLD, true)


static func add_house(mb, base: Vector3, s: float, roof: String = "dome", wall: Color = STONE_WARM) -> void:
	# Small domed / gabled Persian house with trim, door, windows, awning.
	var w := 0.46 * s
	var d := 0.40 * s
	var h := 0.36 * s
	var hidx := int(abs(base.x * 17.0 + base.z * 29.0)) % 5
	if wall == STONE_WARM:
		wall = [STONE_WARM, Color(0.95, 0.70, 0.46), Color(0.98, 0.80, 0.42), Color(0.88, 0.88, 0.74), Color(0.92, 0.66, 0.58)][hidx]
	mb.add_box("surface", base + Vector3(0, 0.025, 0), Vector3(w * 1.16, 0.06, d * 1.16), STONE_DARK, 0.0, 1.0, 1.0)
	mb.add_box("surface", base + Vector3(0, h * 0.5 + 0.05, 0), Vector3(w, h, d), wall)
	mb.add_box("gold", base + Vector3(0, h + 0.04, 0), Vector3(w * 1.04, 0.035, d * 1.04), GOLD_DEEP, 0.0, 1.0, 1.0)
	# Glazed tile band around the lower wall: kills flat beige look.
	mb.add_box("glaze", base + Vector3(0, h * 0.30 + 0.05, 0), Vector3(w * 1.03, h * 0.22, d * 1.03), TURQ if (int(abs(base.x * 13.0 + base.z * 7.0)) % 2 == 0) else COBALT_LIGHT, 0.0, 1.0, 1.0)
	if roof == "dome":
		var dcol := COBALT if (int(abs(base.x * 13.0 + base.z * 7.0)) % 3 == 0) else (TURQ if (int(abs(base.x * 13.0 + base.z * 7.0)) % 2 == 0) else TURQ_LIGHT)
		mb.add_cyl("surface", base + Vector3(0, h + 0.04, 0), w * 0.44, w * 0.40, 0.07 * s, 10, MARBLE, true)
		mb.add_dome("enamel", base + Vector3(0, h + 0.11 * s, 0), w * 0.45, h * 0.72, dcol, 11, true)
		mb.add_cyl("gold", base + Vector3(0, h + 0.11 * s + h * 0.72, 0), 0.028 * s, 0.010 * s, 0.22 * s, 5, GOLD, true)
	elif roof == "gable":
		mb.add_prism("surface", base + Vector3(0, h + 0.05, 0), w * 1.10, d * 1.10, h * 0.56, Color(0.78, 0.22, 0.16), true)
		mb.add_box("gold", base + Vector3(0, h * 1.52 + 0.05, 0), Vector3(w * 1.10, 0.035, 0.05), GOLD)
		mb.add_box("gold", base + Vector3(0, h * 0.49 + 0.04, 0), Vector3(w * 1.05, 0.04, d * 1.05), GOLD_DEEP)
	else:
		mb.add_dome("enamel", base + Vector3(0, h + 0.05, 0), w * 0.30, h * 0.40, TURQ_LIGHT, 8, false)
	# Door on +Z face
	mb.add_box("surface", base + Vector3(0.0, 0.20 * s, d * 0.5 + 0.01), Vector3(0.13 * s, 0.30 * s, 0.035), WOOD_DARK)
	mb.add_box("gold", base + Vector3(0.0, 0.35 * s, d * 0.5 + 0.02), Vector3(0.15 * s, 0.03, 0.03), GOLD)
	# Windows on +Z and +X faces
	_add_win_z(mb, base + Vector3(-w * 0.27, 0.27 * s, d * 0.5), 0.075 * s, 0.11 * s)
	_add_win_z(mb, base + Vector3(w * 0.27, 0.27 * s, d * 0.5), 0.075 * s, 0.11 * s)
	_add_win_x(mb, base + Vector3(w * 0.5, 0.27 * s, -d * 0.18), 0.085 * s, 0.11 * s)
	_add_win_x(mb, base + Vector3(w * 0.5, 0.27 * s, d * 0.18), 0.085 * s, 0.11 * s)
	# Striped colorful awning over the door on every house.
	var awn_cols := [CRIMSON, TURQ, SAFFRON, COBALT_LIGHT]
	var awn_c: Color = awn_cols[int(abs(base.x * 31.0 + base.z * 17.0)) % 4]
	mb.add_prism("fabric", base + Vector3(-0.08 * s, 0.31 * s, d * 0.5 + 0.10 * s), 0.18 * s, 0.20 * s, 0.11 * s, awn_c, true)
	mb.add_prism("fabric", base + Vector3(0.10 * s, 0.31 * s, d * 0.5 + 0.10 * s), 0.18 * s, 0.20 * s, 0.11 * s, MARBLE, true)
	# Flower box under the front window
	mb.add_box("fabric", base + Vector3(-w * 0.27, 0.20 * s, d * 0.5 + 0.05 * s), Vector3(0.16 * s, 0.05 * s, 0.07 * s), ROSE)
	mb.add_dome("foliage", base + Vector3(-w * 0.27, 0.24 * s, d * 0.5 + 0.05 * s), 0.07 * s, 0.06 * s, LEAF_LIGHT, 6, false)


static func _add_win_z(mb, p: Vector3, w: float, h: float) -> void:
	mb.add_box("surface", p, Vector3(w * 1.7, h * 1.3, 0.03), STONE_DARK, 0.0, 1.0, 1.0)
	mb.add_box("emissive", p + Vector3(0, 0, 0.018), Vector3(w, h, 0.028), WINDOW)


static func _add_win_x(mb, p: Vector3, w: float, h: float) -> void:
	mb.add_box("surface", p, Vector3(0.03, h * 1.3, w * 1.7), STONE_DARK, 0.0, 1.0, 1.0)
	mb.add_box("emissive", p + Vector3(0.018, 0, 0), Vector3(0.028, h, w), WINDOW)


static func add_keep(mb, base: Vector3, s: float) -> void:
	# Hero royal keep: stepped plinth, grand iwan, turquoise onion dome,
	# fluted drum, corner towers, twin minarets, gold bands, banners.
	mb.add_box("surface", base + Vector3(0, 0.07 * s, 0), Vector3(1.85 * s, 0.14 * s, 1.85 * s), STONE)
	mb.add_box("surface", base + Vector3(0, 0.17 * s, 0), Vector3(1.55 * s, 0.10 * s, 1.55 * s), MARBLE, 0.0, 1.04, 0.96)
	# Main hall
	var hall_h := 0.92 * s
	mb.add_box("surface", base + Vector3(0, 0.22 * s + hall_h * 0.5, 0), Vector3(1.20 * s, hall_h, 1.04 * s), STONE_WARM)
	# Gold cornice bands
	mb.add_box("gold", base + Vector3(0, 0.22 * s + hall_h - 0.03 * s, 0), Vector3(1.26 * s, 0.07 * s, 1.10 * s), GOLD, 0.0, 1.06, 0.95)
	mb.add_box("gold", base + Vector3(0, 0.34 * s, 0), Vector3(1.24 * s, 0.045 * s, 1.08 * s), GOLD_DEEP)
	# Glazed tile dado around the hall
	mb.add_box("glaze", base + Vector3(0, 0.48 * s, 0), Vector3(1.23 * s, 0.20 * s, 1.07 * s), TURQ, 0.0, 1.0, 1.0)
	# Grand iwan portal on +Z and +X faces (taller framed arch)
	for side in [0, 1]:
		var pz := Vector3(0, 0.22 * s + 0.42 * s, 0.53 * s) if side == 0 else Vector3(0.61 * s, 0.22 * s + 0.42 * s, 0.0)
		if side == 0:
			mb.add_box("surface", base + pz, Vector3(0.50 * s, 0.86 * s, 0.10 * s), STONE_WARM)
			mb.add_box("glaze", base + pz + Vector3(0, 0.10 * s, 0.055 * s), Vector3(0.34 * s, 0.56 * s, 0.04 * s), TURQ_LIGHT)
			mb.add_box("surface", base + pz + Vector3(0, -0.24 * s, 0.075 * s), Vector3(0.22 * s, 0.36 * s, 0.05 * s), WOOD_DARK)
			mb.add_box("gold", base + pz + Vector3(0, 0.40 * s, 0.08 * s), Vector3(0.42 * s, 0.05 * s, 0.04 * s), GOLD)
			mb.add_dome("enamel", base + pz + Vector3(0, 0.44 * s, 0.02 * s), 0.19 * s, 0.16 * s, TURQ_LIGHT, 8, false)
			_add_win_z(mb, base + Vector3(-0.42 * s, 0.78 * s, 0.53 * s), 0.08 * s, 0.13 * s)
			_add_win_z(mb, base + Vector3(0.42 * s, 0.78 * s, 0.53 * s), 0.08 * s, 0.13 * s)
		else:
			mb.add_box("surface", base + pz, Vector3(0.10 * s, 0.86 * s, 0.50 * s), STONE_WARM)
			mb.add_box("glaze", base + pz + Vector3(0.055 * s, 0.10 * s, 0), Vector3(0.04 * s, 0.56 * s, 0.34 * s), TURQ_LIGHT)
			mb.add_box("surface", base + pz + Vector3(0.075 * s, -0.24 * s, 0), Vector3(0.05 * s, 0.36 * s, 0.22 * s), WOOD_DARK)
			mb.add_box("gold", base + pz + Vector3(0.08 * s, 0.40 * s, 0), Vector3(0.04 * s, 0.05 * s, 0.42 * s), GOLD)
			_add_win_x(mb, base + Vector3(0.61 * s, 0.78 * s, -0.40 * s), 0.08 * s, 0.13 * s)
			_add_win_x(mb, base + Vector3(0.61 * s, 0.78 * s, 0.40 * s), 0.08 * s, 0.13 * s)
	# Drum + grand royal-blue onion dome with gold ribs
	var dome_y := 0.22 * s + hall_h
	mb.add_cyl("surface", base + Vector3(0, dome_y, 0), 0.44 * s, 0.42 * s, 0.28 * s, 16, MARBLE, true)
	mb.add_cyl("glaze", base + Vector3(0, dome_y + 0.04 * s, 0), 0.445 * s, 0.43 * s, 0.18 * s, 16, TURQ_LIGHT, false)
	mb.add_cyl("gold", base + Vector3(0, dome_y + 0.21 * s, 0), 0.45 * s, 0.45 * s, 0.06 * s, 16, GOLD, false)
	mb.add_dome("enamel", base + Vector3(0, dome_y + 0.27 * s, 0), 0.50 * s, 0.74 * s, COBALT, 16, true)
	# Secondary turquoise side domes
	for sd in [Vector3(-0.72, 0, 0.0), Vector3(0.72, 0, 0.0)]:
		mb.add_cyl("surface", base + sd * s + Vector3(0, 0.22 * s + hall_h - 0.05 * s, 0), 0.22 * s, 0.20 * s, 0.12 * s, 12, MARBLE, true)
		mb.add_dome("enamel", base + sd * s + Vector3(0, 0.22 * s + hall_h + 0.05 * s, 0), 0.24 * s, 0.34 * s, TURQ, 12, true)
	# Gold crescent finial
	mb.add_cyl("gold", base + Vector3(0, dome_y + 1.00 * s, 0), 0.04 * s, 0.012 * s, 0.30 * s, 6, GOLD, true)
	mb.add_dome("gold", base + Vector3(0, dome_y + 1.18 * s, 0), 0.10 * s, 0.13 * s, GOLD, 8, false)
	# Corner towers
	for cx in [-0.78, 0.78]:
		for cz in [-0.78, 0.78]:
			var h := (1.12 if cz > 0.0 else 1.0) * s
			add_tower(mb, base + Vector3(cx * s, 0.0, cz * s), 0.16 * s, h, "dome" if cz < 0.0 else "crenel", TURQ_LIGHT)
	# Twin minarets flanking the front
	add_minaret(mb, base + Vector3(-0.90 * s, 0.0, 0.55 * s), 0.085 * s, 1.85 * s)
	add_minaret(mb, base + Vector3(0.55 * s, 0.0, 0.90 * s), 0.085 * s, 1.85 * s)
	# Royal banners on the front corners
	mb.add_flag_mesh("flag_crimson", base + Vector3(-0.42 * s, 0.22 * s + hall_h, 0.62 * s), 0.55 * s, CRIMSON, 0.34 * s, 0.24 * s, 0.45, 4)
	mb.add_flag_mesh("flag_crimson", base + Vector3(0.62 * s, 0.22 * s + hall_h, 0.42 * s), 0.55 * s, CRIMSON, 0.34 * s, 0.24 * s, -0.35, 4)
	# Small steps / stairs at front
	for i in 3:
		mb.add_box("surface", base + Vector3(0, 0.045 * s + float(i) * 0.045 * s, (0.98 - float(i) * 0.09) * s), Vector3((0.62 - float(i) * 0.08) * s, 0.05 * s, 0.16 * s), MARBLE)


static func add_barracks(mb, base: Vector3, s: float) -> void:
	# Long soldier hall with vaulted colonnade, weapon yard and crimson banners.
	mb.add_box("surface", base + Vector3(0, 0.06 * s, 0), Vector3(1.42 * s, 0.12 * s, 1.10 * s), STONE_DARK)
	mb.add_box("surface", base + Vector3(0, 0.40 * s, 0), Vector3(1.22 * s, 0.62 * s, 0.76 * s), STONE_WARM)
	mb.add_prism("surface", base + Vector3(0, 0.71 * s, 0), 1.30 * s, 0.86 * s, 0.34 * s, Color(0.56, 0.28, 0.22), true)
	mb.add_box("gold", base + Vector3(0, 1.04 * s, 0), Vector3(1.30 * s, 0.035 * s, 0.06 * s), GOLD)
	# Front colonnade arches (repeat) on +Z
	for i in 6:
		var x := (-0.50 + float(i) * 0.20) * s
		mb.add_box("surface", base + Vector3(x, 0.34 * s, 0.44 * s), Vector3(0.07 * s, 0.48 * s, 0.10 * s), MARBLE)
		if i < 5:
			mb.add_dome("enamel", base + Vector3(x + 0.10 * s, 0.54 * s, 0.43 * s), 0.075 * s, 0.10 * s, TURQ if i % 2 == 0 else TURQ_LIGHT, 6, false)
	# Side wing + doors/windows
	mb.add_box("surface", base + Vector3(-0.56 * s, 0.30 * s, -0.42 * s), Vector3(0.34 * s, 0.44 * s, 0.40 * s), STONE)
	mb.add_dome("enamel", base + Vector3(-0.56 * s, 0.52 * s, -0.42 * s), 0.17 * s, 0.20 * s, TURQ, 8, true)
	_add_win_x(mb, base + Vector3(0.61 * s, 0.46 * s, -0.12 * s), 0.09 * s, 0.14 * s)
	_add_win_x(mb, base + Vector3(0.61 * s, 0.46 * s, 0.14 * s), 0.09 * s, 0.14 * s)
	mb.add_box("surface", base + Vector3(0.0, 0.28 * s, 0.385 * s), Vector3(0.34 * s, 0.36 * s, 0.04 * s), WOOD_DARK)
	# Weapon rack + training dummies in yard
	for i in 3:
		var px := (-0.34 + float(i) * 0.34) * s
		mb.add_cyl("wood", base + Vector3(px, 0.02 * s, 0.34 * s), 0.035 * s, 0.03 * s, 0.34 * s, 6, WOOD, true)
		mb.add_box("fabric", base + Vector3(px, 0.27 * s, 0.34 * s), Vector3(0.18 * s, 0.20 * s, 0.07 * s), Color(0.72, 0.60, 0.42))
		mb.add_cyl("gold", base + Vector3(px, 0.02 * s, 0.34 * s), 0.02 * s, 0.01 * s, 0.56 * s, 5, GOLD, true)
	mb.add_flag_mesh("flag_crimson", base + Vector3(-0.68 * s, 0.10 * s, 0.50 * s), 0.95 * s, CRIMSON, 0.34 * s, 0.24 * s, 0.4, 4)
	mb.add_flag_mesh("flag_crimson", base + Vector3(0.68 * s, 0.10 * s, 0.50 * s), 0.95 * s, CRIMSON, 0.34 * s, 0.24 * s, -0.5, 4)


static func add_farm(mb, base: Vector3, s: float) -> void:
	# Terraced irrigated farm plots, barn, silo, scarecrow, crop rows.
	for px in [-0.34, 0.34]:
		for pz in [-0.30, 0.30]:
			var c := base + Vector3(px * s, 0.035 * s, pz * s)
			mb.add_box("foliage", c, Vector3(0.60 * s, 0.07 * s, 0.50 * s), Color(0.40, 0.30, 0.18))
			for row in 4:
				var rz := (-0.17 + float(row) * 0.113) * s
				var crop_col := Color(0.72, 0.62, 0.24) if (row + int(px * 10.0)) % 2 == 0 else Color(0.34, 0.52, 0.22)
				mb.add_box("foliage", c + Vector3((0.10 if row % 2 == 0 else -0.08) * s, 0.075 * s, rz), Vector3(0.42 * s, 0.10 * s, 0.07 * s), crop_col)
	# Barn with gable roof
	mb.add_box("surface", base + Vector3(0.0, 0.22 * s, 0.0), Vector3(0.46 * s, 0.36 * s, 0.38 * s), STONE_WARM)
	mb.add_prism("wood", base + Vector3(0.0, 0.40 * s, 0.0), 0.52 * s, 0.44 * s, 0.24 * s, Color(0.55, 0.33, 0.20), true)
	mb.add_box("surface", base + Vector3(0.0, 0.20 * s, 0.195 * s), Vector3(0.16 * s, 0.24 * s, 0.03 * s), WOOD_DARK)
	# Silo
	mb.add_cyl("surface", base + Vector3(0.44 * s, 0.0, -0.34 * s), 0.11 * s, 0.09 * s, 0.52 * s, 8, MARBLE, true)
	mb.add_dome("enamel", base + Vector3(0.44 * s, 0.50 * s, -0.34 * s), 0.11 * s, 0.14 * s, Color(0.70, 0.52, 0.22), 8, true)
	# Haystacks
	for hp in [Vector3(-0.46, 0.0, -0.42), Vector3(-0.34, 0.0, -0.48)]:
		mb.add_dome("foliage", base + hp * s, 0.09 * s, 0.13 * s, Color(0.78, 0.64, 0.28), 7, false)
	# Scarecrow
	mb.add_cyl("wood", base + Vector3(0.34 * s, 0.09 * s, -0.02 * s), 0.022 * s, 0.018 * s, 0.42 * s, 5, WOOD)
	mb.add_box("fabric", base + Vector3(0.34 * s, 0.42 * s, -0.02 * s), Vector3(0.22 * s, 0.16 * s, 0.06 * s), CRIMSON)
	mb.add_dome("foliage", base + Vector3(0.34 * s, 0.50 * s, -0.02 * s), 0.06 * s, 0.07 * s, Color(0.76, 0.64, 0.36), 6, false)


static func add_lumber_mill(mb, base: Vector3, s: float) -> void:
	# Timber sawmill with water wheel, log stacks, plank piles and pine saplings.
	mb.add_box("surface", base + Vector3(-0.10, 0.06 * s, 0.0), Vector3(1.0 * s, 0.10 * s, 0.86 * s), STONE_DARK)
	mb.add_box("wood", base + Vector3(-0.10, 0.34 * s, 0.0), Vector3(0.72 * s, 0.46 * s, 0.56 * s), WOOD)
	mb.add_prism("wood", base + Vector3(-0.10, 0.57 * s, 0.0), 0.80 * s, 0.66 * s, 0.28 * s, Color(0.34, 0.22, 0.13), true)
	mb.add_box("surface", base + Vector3(-0.10, 0.26 * s, 0.29 * s), Vector3(0.24 * s, 0.32 * s, 0.04 * s), WOOD_DARK)
	_add_win_x(mb, base + Vector3(0.27 * s, 0.40 * s, 0.06 * s), 0.09 * s, 0.12 * s)
	# Log piles (horizontal cylinders along X)
	for row in 3:
		for col in 2:
			var ly := (0.10 + float(row) * 0.13) * s
			var lz := (0.20 + float(col) * 0.16) * s
			mb.add_cyl("wood", base + Vector3(0.18 * s, ly, lz), 0.06 * s, 0.06 * s, 0.46 * s, 7, Color(0.52, 0.34, 0.19))
			mb.add_dome("wood", base + Vector3(0.64 * s, ly, lz), 0.06 * s, 0.03 * s, Color(0.74, 0.58, 0.36), 7, false)
	# Saw frame + plank stack
	mb.add_box("wood", base + Vector3(-0.48 * s, 0.26 * s, 0.36 * s), Vector3(0.05 * s, 0.52 * s, 0.05 * s), WOOD_DARK)
	mb.add_box("wood", base + Vector3(-0.30 * s, 0.26 * s, 0.36 * s), Vector3(0.05 * s, 0.52 * s, 0.05 * s), WOOD_DARK)
	mb.add_box("steel", base + Vector3(-0.39 * s, 0.44 * s, 0.36 * s), Vector3(0.24 * s, 0.03 * s, 0.04 * s), STEEL)
	for i in 3:
		mb.add_box("wood", base + Vector3(-0.38 * s, (0.06 + float(i) * 0.055) * s, 0.46 * s), Vector3(0.36 * s, 0.045 * s, 0.14 * s), Color(0.60, 0.42, 0.24))
	# Tree stumps
	for sp in [Vector3(0.42, 0.0, -0.40), Vector3(0.54, 0.0, -0.30)]:
		mb.add_cyl("wood", base + sp * s, 0.055 * s, 0.045 * s, 0.10 * s, 6, Color(0.48, 0.32, 0.18), true)
	# Small pines behind
	add_tree(mb, base + Vector3(-0.46 * s, 0, -0.42 * s), 0.62 * s, "pine")
	add_tree(mb, base + Vector3(-0.58 * s, 0, -0.28 * s), 0.48 * s, "pine")


static func add_quarry(mb, base: Vector3, s: float) -> void:
	# Cut-stone quarry: stepped rock terraces, marble blocks, wooden crane, rubble.
	for i in 4:
		var w := (1.10 - float(i) * 0.24) * s
		mb.add_box("surface", base + Vector3(0, (0.05 + float(i) * 0.11) * s, 0), Vector3(w, 0.12 * s, w * 0.86), Color(0.66, 0.60, 0.50), 0.0, 1.05, 0.94)
	# Quarried block faces
	mb.add_box("surface", base + Vector3(-0.30 * s, 0.20 * s, 0.10 * s), Vector3(0.34 * s, 0.26 * s, 0.30 * s), MARBLE, 0.15)
	mb.add_box("surface", base + Vector3(0.28 * s, 0.15 * s, 0.22 * s), Vector3(0.28 * s, 0.20 * s, 0.26 * s), MARBLE, -0.12)
	mb.add_box("surface", base + Vector3(0.10 * s, 0.38 * s, -0.18 * s), Vector3(0.26 * s, 0.16 * s, 0.22 * s), Color(0.80, 0.74, 0.62), 0.3)
	# Wooden crane
	mb.add_box("wood", base + Vector3(0.34 * s, 0.42 * s, -0.28 * s), Vector3(0.07 * s, 0.84 * s, 0.07 * s), WOOD_DARK)
	mb.add_box("wood", base + Vector3(0.46 * s, 0.78 * s, -0.28 * s), Vector3(0.50 * s, 0.05 * s, 0.05 * s), WOOD, 0.0, 1.0, 1.0)
	mb.add_box("gold", base + Vector3(0.68 * s, 0.66 * s, -0.28 * s), Vector3(0.018 * s, 0.24 * s, 0.018 * s), GOLD)
	mb.add_box("surface", base + Vector3(0.68 * s, 0.52 * s, -0.28 * s), Vector3(0.16 * s, 0.14 * s, 0.16 * s), MARBLE)
	# Rubble rocks
	for rp in [Vector3(-0.48, 0.0, 0.32), Vector3(0.46, 0.0, 0.40), Vector3(-0.40, 0.0, -0.40)]:
		add_rock(mb, base + rp * s, 0.42 * s)
	# Worker cart
	mb.add_box("wood", base + Vector3(-0.10 * s, 0.14 * s, 0.48 * s), Vector3(0.26 * s, 0.10 * s, 0.16 * s), WOOD)
	mb.add_cyl("wood", base + Vector3(-0.21 * s, 0.10 * s, 0.48 * s), 0.07 * s, 0.07 * s, 0.04 * s, 8, WOOD_DARK)
	mb.add_cyl("wood", base + Vector3(0.01 * s, 0.10 * s, 0.48 * s), 0.07 * s, 0.07 * s, 0.04 * s, 8, WOOD_DARK)


static func add_gold_mine(mb, base: Vector3, s: float) -> void:
	# Rock mound with timber mine entrance, gold ore glints, ore cart and rails.
	mb.add_dome("surface", base, 0.60 * s, 0.42 * s, ROCK, 9, false)
	mb.add_dome("surface", base + Vector3(0.22 * s, 0.0, 0.12 * s), 0.40 * s, 0.30 * s, ROCK_DARK, 8, false)
	add_rock(mb, base + Vector3(-0.42 * s, 0.0, 0.20 * s), 0.5 * s)
	# Entrance frame on +Z
	mb.add_box("wood", base + Vector3(-0.14 * s, 0.20 * s, 0.44 * s), Vector3(0.06 * s, 0.40 * s, 0.07 * s), WOOD_DARK)
	mb.add_box("wood", base + Vector3(0.14 * s, 0.20 * s, 0.44 * s), Vector3(0.06 * s, 0.40 * s, 0.07 * s), WOOD_DARK)
	mb.add_box("wood", base + Vector3(0.0, 0.38 * s, 0.44 * s), Vector3(0.42 * s, 0.07 * s, 0.08 * s), WOOD)
	mb.add_box("surface", base + Vector3(0.0, 0.17 * s, 0.43 * s), Vector3(0.22 * s, 0.34 * s, 0.04 * s), Color(0.06, 0.05, 0.05))
	# Gold veins/nuggets
	for gp in [Vector3(-0.20, 0.28, 0.30), Vector3(0.24, 0.40, 0.20), Vector3(0.06, 0.50, 0.02), Vector3(-0.32, 0.18, 0.34), Vector3(0.34, 0.16, -0.06)]:
		mb.add_box("gold", base + gp * s, Vector3(0.10 * s, 0.09 * s, 0.10 * s), GOLD, 0.4, 1.2, 0.9)
	# Mine cart + rails
	mb.add_box("wood", base + Vector3(0.30 * s, 0.12 * s, 0.50 * s), Vector3(0.24 * s, 0.14 * s, 0.16 * s), WOOD_DARK)
	mb.add_box("gold", base + Vector3(0.30 * s, 0.20 * s, 0.50 * s), Vector3(0.18 * s, 0.06 * s, 0.12 * s), GOLD)
	for rx in [-0.02, 0.02]:
		mb.add_box("steel", base + Vector3(0.30 * s + rx * s, 0.03 * s, 0.54 * s), Vector3(0.022 * s, 0.03 * s, 0.50 * s), STEEL)
	mb.add_flag_mesh("flag_crimson", base + Vector3(-0.46 * s, 0.0, 0.42 * s), 0.85 * s, CRIMSON, 0.30 * s, 0.22 * s, 0.3, 4)


static func add_market(mb, base: Vector3, s: float) -> void:
	# Market cluster: 3 striped stalls, carpet, crates, barrels, jars, lantern.
	var stalls := [Vector3(-0.32, 0, 0.10), Vector3(0.16, 0, -0.22), Vector3(0.22, 0, 0.28)]
	for i in stalls.size():
		var p: Vector3 = base + stalls[i] * s
		mb.add_box("wood", p + Vector3(0, 0.12 * s, 0), Vector3(0.40 * s, 0.24 * s, 0.28 * s), WOOD)
		mb.add_box("wood", p + Vector3(-0.18 * s, 0.30 * s, -0.12 * s), Vector3(0.04 * s, 0.44 * s, 0.04 * s), WOOD_DARK)
		mb.add_box("wood", p + Vector3(0.18 * s, 0.30 * s, -0.12 * s), Vector3(0.04 * s, 0.44 * s, 0.04 * s), WOOD_DARK)
		var awn := [CRIMSON, TURQ, SAFFRON, COBALT_LIGHT, ROSE, Color(0.92, 0.86, 0.70)]
		var aw: Color = awn[i % awn.size()]
		var aw2: Color = awn[(i + 2) % awn.size()]
		# Striped awning: two alternating cloth bands + gold valance.
		mb.add_prism("fabric", p + Vector3(-0.11 * s, 0.46 * s, 0.02 * s), 0.25 * s, 0.40 * s, 0.14 * s, aw, true)
		mb.add_prism("fabric", p + Vector3(0.12 * s, 0.46 * s, 0.02 * s), 0.25 * s, 0.40 * s, 0.14 * s, aw2, true)
		mb.add_box("gold", p + Vector3(0, 0.40 * s, 0.22 * s), Vector3(0.50 * s, 0.04 * s, 0.04 * s), GOLD)
		# Hanging lantern
		mb.add_cyl("gold", p + Vector3(0.0, 0.32 * s, 0.18 * s), 0.018 * s, 0.018 * s, 0.10 * s, 5, GOLD, true)
		mb.add_dome("emissive", p + Vector3(0.0, 0.30 * s, 0.18 * s), 0.05 * s, 0.08 * s, WINDOW, 6, false)
		# Goods on counter
		for g in 3:
			var pal: Array = [Color(0.82, 0.62, 0.22), Color(0.62, 0.20, 0.16), Color(0.34, 0.52, 0.24)]
			var gc: Color = pal[(g + i) % 3]
			mb.add_box("foliage", p + Vector3((-0.10 + float(g) * 0.10) * s, 0.27 * s, 0.04 * s), Vector3(0.08 * s, 0.07 * s, 0.08 * s), gc)
	# Carpet
	mb.add_box("fabric", base + Vector3(0.0, 0.02 * s, 0.40 * s), Vector3(0.66 * s, 0.025 * s, 0.30 * s), Color(0.50, 0.12, 0.14), 0.1, 1.0, 1.0)
	mb.add_box("fabric", base + Vector3(0.0, 0.034 * s, 0.40 * s), Vector3(0.44 * s, 0.02 * s, 0.16 * s), Color(0.78, 0.62, 0.30), 0.1, 1.0, 1.0)
	# Crates / barrels / jars
	mb.add_box("wood", base + Vector3(-0.48 * s, 0.13 * s, -0.30 * s), Vector3(0.18 * s, 0.22 * s, 0.18 * s), Color(0.55, 0.37, 0.22), 0.3)
	mb.add_cyl("wood", base + Vector3(-0.44 * s, 0.0, 0.42 * s), 0.09 * s, 0.085 * s, 0.22 * s, 8, Color(0.48, 0.30, 0.18), true)
	mb.add_cyl("glaze", base + Vector3(0.46 * s, 0.0, -0.10 * s), 0.08 * s, 0.05 * s, 0.24 * s, 8, TURQ_LIGHT, true)
	mb.add_cyl("glaze", base + Vector3(-0.10 * s, 0.0, -0.42 * s), 0.07 * s, 0.04 * s, 0.20 * s, 8, TURQ, true)


static func add_flag_pole_color(mb, base: Vector3, h: float, bucket: String = "flag_crimson") -> void:
	mb.add_cyl("gold", base, 0.022 * h, 0.012 * h, h, 5, GOLD, true)
	var col := CRIMSON if bucket == "flag_crimson" else (TURQ if bucket == "flag_turq" else COBALT)
	mb.add_flag_mesh(bucket, base + Vector3(0, h - 0.04, 0), 0.04, col, 0.42 * h, 0.26 * h, 0.35, 5)


static func add_flag_pole(mb, base: Vector3, h: float, bucket: String = "flag_crimson", dir_angle: float = 0.4) -> void:
	mb.add_cyl("gold", base, 0.030, 0.020, h, 6, GOLD, true)
	mb.add_dome("gold", base + Vector3(0, h, 0), 0.055, 0.10, GOLD, 6, false)
	var fcol := CRIMSON if bucket == "flag_crimson" else (TURQ if bucket == "flag_turq" else COBALT)
	mb.add_flag_mesh(bucket, base + Vector3(0, h - 0.04, 0), 0.04, fcol, 0.44 * h, 0.27 * h, dir_angle, 5)


static func add_frond(mb, top: Vector3, ang: float, length: float, width: float, droop: float, col: Color, col_tip: Color) -> void:
	# Curved double-sided palm frond built from two tapered quads.
	var dir := Vector3(cos(ang), 0, sin(ang))
	var side := Vector3(-sin(ang), 0, cos(ang))
	var p_mid := top + dir * (length * 0.52) + Vector3(0, length * 0.16, 0)
	var p_tip := top + dir * length + Vector3(0, -droop, 0)
	var w0 := width
	var w1 := width * 0.78
	var w2 := width * 0.18
	mb.add_quad("foliage", top + side * w0, top - side * w0, p_mid - side * w1, p_mid + side * w1, col, col, true)
	mb.add_quad("foliage", p_mid + side * w1, p_mid - side * w1, p_tip - side * w2, p_tip + side * w2, col, col_tip, true)
	# central rib
	mb.add_box("foliage", (top + p_mid) * 0.5 + Vector3(0, 0.01, 0), Vector3(length * 0.34, 0.018 * width * 10.0, 0.03 * width * 4.0), LEAF_DARK, -ang, 1.0, 1.0)


static func add_tree(mb, base: Vector3, s: float, kind: String = "oak") -> void:
	match kind:
		"cypress":
			mb.add_cyl("wood", base, 0.055 * s, 0.038 * s, 0.26 * s, 6, WOOD_DARK, false)
			mb.add_lathe("foliage", base + Vector3(0, 0.16 * s, 0), [Vector2(0.15 * s, 0.0), Vector2(0.22 * s, 0.30 * s), Vector2(0.17 * s, 0.74 * s), Vector2(0.07 * s, 1.10 * s), Vector2(0.01 * s, 1.34 * s)], 8, LEAF_DARK, false)
			mb.add_lathe("foliage", base + Vector3(0.035 * s, 0.20 * s, 0.03 * s), [Vector2(0.10 * s, 0.0), Vector2(0.15 * s, 0.30 * s), Vector2(0.10 * s, 0.66 * s), Vector2(0.01 * s, 0.96 * s)], 7, LEAF, false)
		"pine":
			mb.add_cyl("wood", base, 0.055 * s, 0.038 * s, 0.28 * s, 6, WOOD_DARK, false)
			mb.add_lathe("foliage", base + Vector3(0, 0.20 * s, 0), [Vector2(0.30 * s, 0.0), Vector2(0.23 * s, 0.30 * s), Vector2(0.12 * s, 0.66 * s), Vector2(0.01 * s, 0.98 * s)], 8, LEAF, false)
			mb.add_lathe("foliage", base + Vector3(0, 0.48 * s, 0), [Vector2(0.20 * s, 0.0), Vector2(0.13 * s, 0.28 * s), Vector2(0.01 * s, 0.66 * s)], 7, LEAF_LIGHT, false)
		"palm":
			# Curved trunk with gold-brown rings, crown of lush drooping fronds + dates.
			var lean := Vector3(sin(base.x * 2.3) * 0.14, 0, cos(base.z * 1.7) * 0.12) * s
			var prev := base
			for ti in 4:
				var t := float(ti + 1) / 4.0
				var np := base + Vector3(lean.x * t * t, 0.78 * s * t, lean.z * t * t)
				var rad := (0.065 - 0.018 * t) * s
				mb.add_cyl("wood", prev, rad, rad * 0.92, (np - prev).length() + 0.02, 6, Color(0.56, 0.40, 0.20) if ti % 2 == 0 else Color(0.48, 0.33, 0.16), false)
				prev = np
			var top := prev
			for i in 9:
				var a := TAU * float(i) / 9.0 + base.x * 0.7 + base.z * 0.3
				var droop := (0.34 + 0.10 * float(i % 2)) * s
				add_frond(mb, top + Vector3(0, 0.04 * s, 0), a, (0.56 + 0.06 * float(i % 3)) * s, 0.085 * s, droop, PALM if i % 2 == 0 else LEAF, LEAF_LIGHT)
			# date clusters under the crown
			for di in 3:
				var da := TAU * float(di) / 3.0 + 0.5
				mb.add_dome("foliage", top + Vector3(cos(da) * 0.10 * s, -0.06 * s, sin(da) * 0.10 * s), 0.07 * s, 0.09 * s, Color(0.86, 0.46, 0.12), 6, false)
		"flower":
			mb.add_cyl("wood", base, 0.065 * s, 0.042 * s, 0.36 * s, 6, WOOD_DARK, false)
			mb.add_dome("foliage", base + Vector3(0, 0.30 * s, 0), 0.30 * s, 0.42 * s, LEAF, 8, false)
			mb.add_dome("foliage", base + Vector3(0.14 * s, 0.34 * s, 0.08 * s), 0.20 * s, 0.28 * s, LEAF_LIGHT, 7, false)
			for fi in 5:
				var fa := TAU * float(fi) / 5.0 + base.x
				mb.add_dome("fabric", base + Vector3(cos(fa) * 0.24 * s, 0.44 * s + 0.05 * float(fi % 2), sin(fa) * 0.24 * s), 0.07 * s, 0.07 * s, ROSE if fi % 2 == 0 else SAFFRON, 5, false)
		_:
			mb.add_cyl("wood", base, 0.08 * s, 0.05 * s, 0.42 * s, 6, WOOD_DARK, false)
			mb.add_dome("foliage", base + Vector3(0, 0.28 * s, 0), 0.34 * s, 0.52 * s, LEAF, 9, false)
			mb.add_dome("foliage", base + Vector3(0.18 * s, 0.33 * s, 0.12 * s), 0.25 * s, 0.38 * s, LEAF_LIGHT, 8, false)
			mb.add_dome("foliage", base + Vector3(-0.16 * s, 0.38 * s, -0.10 * s), 0.23 * s, 0.34 * s, LEAF_DARK, 8, false)
			mb.add_dome("foliage", base + Vector3(0.02 * s, 0.52 * s, -0.04 * s), 0.18 * s, 0.26 * s, LEAF_LIGHT, 7, false)


static func add_bush(mb, base: Vector3, s: float = 1.0, flower: bool = false) -> void:
	mb.add_dome("foliage", base, 0.18 * s, 0.15 * s, LEAF_DARK, 7, false)
	mb.add_dome("foliage", base + Vector3(0.09 * s, 0.03 * s, 0.05 * s), 0.13 * s, 0.11 * s, LEAF, 7, false)
	mb.add_dome("foliage", base + Vector3(-0.08 * s, 0.04 * s, -0.03 * s), 0.11 * s, 0.10 * s, LEAF_LIGHT, 6, false)
	if flower:
		for i in 5:
			var a := TAU * float(i) / 5.0 + base.x * 2.0
			var fc := ROSE if i % 2 == 0 else (SAFFRON if i % 3 == 0 else Color(0.96, 0.86, 0.94))
			mb.add_dome("fabric", base + Vector3(cos(a) * 0.10 * s, 0.12 * s, sin(a) * 0.10 * s), 0.045 * s, 0.045 * s, fc, 5, false)


static func add_fountain(mb, base: Vector3, s: float = 1.0) -> void:
	# Tiered royal fountain: marble octagon basin, turquoise water, gold finial.
	mb.add_lathe("surface", base, [Vector2(0.78 * s, 0.0), Vector2(0.74 * s, 0.10 * s), Vector2(0.66 * s, 0.18 * s), Vector2(0.60 * s, 0.18 * s), Vector2(0.56 * s, 0.08 * s)], 12, MARBLE, true, true)
	mb.add_cyl("gold", base + Vector3(0, 0.17 * s, 0), 0.68 * s, 0.68 * s, 0.05 * s, 12, GOLD, false)
	mb.add_water_quad("water", base.x - 0.54 * s, base.z - 0.54 * s, base.x + 0.54 * s, base.z + 0.54 * s, 0.14 * s)
	mb.add_cyl("glaze", base + Vector3(0, 0.10 * s, 0), 0.16 * s, 0.12 * s, 0.34 * s, 10, TURQ_LIGHT, true)
	mb.add_lathe("glaze", base + Vector3(0, 0.44 * s, 0), [Vector2(0.34 * s, 0.0), Vector2(0.30 * s, 0.08 * s), Vector2(0.20 * s, 0.14 * s)], 10, TURQ, true, true)
	mb.add_cyl("gold", base + Vector3(0, 0.56 * s, 0), 0.05 * s, 0.03 * s, 0.32 * s, 6, GOLD, true)
	mb.add_dome("gold", base + Vector3(0, 0.88 * s, 0), 0.10 * s, 0.14 * s, GOLD, 7, false)
	for i in 4:
		var a := TAU * float(i) / 4.0 + PI * 0.25
		mb.add_box("gold", base + Vector3(cos(a) * 0.64 * s, 0.22 * s, sin(a) * 0.64 * s), Vector3(0.10 * s, 0.18 * s, 0.10 * s), GOLD, -a)


static func add_flower_bed(mb, base: Vector3, s: float = 1.0) -> void:
	# Formal parterre: clipped hedge border, lawn, bright flowers.
	mb.add_box("foliage", base + Vector3(0, 0.035 * s, 0), Vector3(0.86 * s, 0.07 * s, 0.62 * s), LEAF_DARK)
	mb.add_box("foliage", base + Vector3(0, 0.06 * s, 0), Vector3(0.74 * s, 0.05 * s, 0.50 * s), LEAF)
	var cols := [ROSE, SAFFRON, TURQ_LIGHT, Color(0.96, 0.88, 0.95), COBALT_LIGHT]
	for i in 12:
		var fx := (-0.30 + float(i % 4) * 0.20) * s
		var fz := (-0.18 + float(i / 4) * 0.18) * s
		mb.add_dome("fabric", base + Vector3(fx, 0.11 * s, fz), 0.055 * s, 0.06 * s, cols[i % cols.size()], 5, false)


static func add_bridge(mb, base: Vector3, s: float, along_x: bool = true) -> void:
	# Arched marble footbridge over the canal ring (gold rail, glazed posts).
	if along_x:
		mb.add_box("surface", base + Vector3(0, 0.30 * s, 0), Vector3(1.7 * s, 0.12 * s, 0.62 * s), MARBLE)
		for i in 5:
			var bx := (-0.70 + float(i) * 0.35) * s
			mb.add_box("surface", base + Vector3(bx, 0.20 * s, 0.30 * s), Vector3(0.26 * s, 0.24 * s, 0.10 * s), STONE_WARM)
			mb.add_box("surface", base + Vector3(bx, 0.20 * s, -0.30 * s), Vector3(0.26 * s, 0.24 * s, 0.10 * s), STONE_WARM)
		for rz in [-0.30, 0.30]:
			mb.add_box("gold", base + Vector3(0, 0.42 * s, rz * s), Vector3(1.7 * s, 0.05 * s, 0.05 * s), GOLD)
			for px in [-0.78, 0.78]:
				mb.add_cyl("glaze", base + Vector3(px * s, 0.30 * s, rz * s), 0.07 * s, 0.06 * s, 0.34 * s, 8, TURQ_LIGHT, true)
				mb.add_dome("gold", base + Vector3(px * s, 0.64 * s, rz * s), 0.07 * s, 0.08 * s, GOLD, 6, false)
	else:
		mb.add_box("surface", base + Vector3(0, 0.30 * s, 0), Vector3(0.62 * s, 0.12 * s, 1.7 * s), MARBLE)
		for i in 5:
			var bz := (-0.70 + float(i) * 0.35) * s
			mb.add_box("surface", base + Vector3(0.30 * s, 0.20 * s, bz), Vector3(0.10 * s, 0.24 * s, 0.26 * s), STONE_WARM)
			mb.add_box("surface", base + Vector3(-0.30 * s, 0.20 * s, bz), Vector3(0.10 * s, 0.24 * s, 0.26 * s), STONE_WARM)
		for rz in [-0.30, 0.30]:
			mb.add_box("gold", base + Vector3(rz * s, 0.42 * s, 0), Vector3(0.05 * s, 0.05 * s, 1.7 * s), GOLD)
			for pz in [-0.78, 0.78]:
				mb.add_cyl("glaze", base + Vector3(rz * s, 0.30 * s, pz * s), 0.07 * s, 0.06 * s, 0.34 * s, 8, TURQ_LIGHT, true)
				mb.add_dome("gold", base + Vector3(rz * s, 0.64 * s, pz * s), 0.07 * s, 0.08 * s, GOLD, 6, false)


static func add_rock(mb, base: Vector3, s: float = 1.0) -> void:
	mb.add_dome("surface", base, 0.22 * s, 0.20 * s, ROCK, 6, false)
	mb.add_dome("surface", base + Vector3(0.12 * s, 0.0, 0.05 * s), 0.15 * s, 0.13 * s, ROCK_DARK, 6, false)


static func add_wall_segment(mb, a: Vector3, b: Vector3, h: float, thick: float = 0.22) -> void:
	# Crenellated sandstone wall between two points (axis aligned or diagonal).
	var mid := (a + b) * 0.5
	var d := b - a
	var length := d.length()
	var ang := atan2(d.z, d.x)
	mb.add_box("surface", Vector3(mid.x, h * 0.5, mid.z), Vector3(length + thick * 0.5, h, thick), STONE_WARM, -ang, 1.04, 0.92)
	mb.add_box("glaze", Vector3(mid.x, h * 0.46, mid.z), Vector3(length + thick * 0.56, h * 0.26, thick * 1.06), TURQ, -ang, 1.0, 1.0)
	mb.add_box("gold", Vector3(mid.x, h * 0.68, mid.z), Vector3(length + thick * 0.58, 0.05, thick * 1.08), GOLD, -ang)
	mb.add_box("surface", Vector3(mid.x, 0.10, mid.z), Vector3(length + thick * 0.8, 0.20, thick * 1.25), Color(0.86, 0.62, 0.38), -ang)
	mb.add_box("gold", Vector3(mid.x, h - 0.02, mid.z), Vector3(length + thick * 0.3, 0.06, thick * 1.05), GOLD, -ang)
	var n := int(max(2.0, length / 0.26))
	for i in n:
		var t := (float(i) + 0.5) / float(n)
		var p := a.lerp(b, t)
		mb.add_box("surface", Vector3(p.x, h + 0.09, p.z), Vector3(0.13, 0.16, thick * 1.04), STONE_WARM, -ang)


static func add_gatehouse(mb, base: Vector3, s: float, ang: float = 0.0) -> void:
	# Twin-towered gate with arch, dome caps, gold trim, banners.
	var off := Vector3(cos(ang), 0, sin(ang)) * 0.44 * s
	var p1 := base - off
	var p2 := base + off
	add_tower(mb, p1, 0.20 * s, 0.95 * s, "dome", TURQ)
	add_tower(mb, p2, 0.20 * s, 0.95 * s, "dome", TURQ_LIGHT)
	mb.add_box("surface", base + Vector3(0, 0.48 * s, 0), Vector3(0.92 * s, 0.72 * s, 0.34 * s), STONE_WARM, -ang)
	mb.add_box("glaze", base + Vector3(0, 0.50 * s, 0), Vector3(0.46 * s, 0.46 * s, 0.36 * s), TURQ, -ang)
	mb.add_box("surface", base + Vector3(0, 0.26 * s, 0), Vector3(0.26 * s, 0.52 * s, 0.38 * s), WOOD_DARK, -ang)
	mb.add_box("gold", base + Vector3(0, 0.86 * s, 0), Vector3(0.96 * s, 0.06 * s, 0.40 * s), GOLD, -ang)
	mb.add_dome("enamel", base + Vector3(0, 0.88 * s, 0), 0.20 * s, 0.24 * s, TURQ_LIGHT, 8, true)
	mb.add_flag_mesh("flag_crimson", p1 + Vector3(0, 0.95 * s, 0), 0.55 * s, CRIMSON, 0.32 * s, 0.22 * s, ang + 0.5, 4)


static func add_tent(mb, base: Vector3, s: float, col: Color = Color(0.42, 0.30, 0.22), flag: bool = true) -> void:
	mb.add_lathe("fabric", base, [Vector2(0.34 * s, 0.0), Vector2(0.30 * s, 0.24 * s), Vector2(0.02 * s, 0.62 * s)], 7, col, false)
	mb.add_cyl("wood", base + Vector3(0, 0.0, 0), 0.035 * s, 0.025 * s, 0.70 * s, 5, WOOD_DARK, true)
	mb.add_box("fabric", base + Vector3(0, 0.16 * s, 0.28 * s), Vector3(0.16 * s, 0.30 * s, 0.04 * s), Color(0.10, 0.08, 0.07))
	if flag:
		mb.add_flag_mesh("flag_navy", base + Vector3(0, 0.68 * s, 0), 0.42 * s, NAVY, 0.28 * s, 0.18 * s, base.x, 3)


static func add_campfire_pit(mb, base: Vector3, s: float = 1.0) -> void:
	for i in 5:
		var a := TAU * float(i) / 5.0
		mb.add_box("surface", base + Vector3(cos(a) * 0.14 * s, 0.04 * s, sin(a) * 0.14 * s), Vector3(0.10 * s, 0.08 * s, 0.08 * s), ROCK_DARK, a)
	mb.add_cyl("wood", base + Vector3(0, 0.04 * s, 0), 0.035 * s, 0.025 * s, 0.26 * s, 5, WOOD_DARK, true)


static func add_watchtower(mb, base: Vector3, s: float) -> void:
	mb.add_box("surface", base + Vector3(0, 0.05 * s, 0), Vector3(0.46 * s, 0.10 * s, 0.46 * s), STONE_DARK)
	for cx in [-0.16, 0.16]:
		for cz in [-0.16, 0.16]:
			mb.add_box("wood", base + Vector3(cx * s, 0.46 * s, cz * s), Vector3(0.07 * s, 0.78 * s, 0.07 * s), WOOD)
	mb.add_box("wood", base + Vector3(0, 0.82 * s, 0), Vector3(0.50 * s, 0.07 * s, 0.50 * s), WOOD_DARK)
	mb.add_box("surface", base + Vector3(0, 0.95 * s, 0), Vector3(0.40 * s, 0.18 * s, 0.40 * s), STONE_WARM)
	mb.add_prism("surface", base + Vector3(0, 1.04 * s, 0), 0.50 * s, 0.50 * s, 0.22 * s, Color(0.56, 0.28, 0.22), true)
	mb.add_flag_mesh("flag_crimson", base + Vector3(0, 1.22 * s, 0), 0.5 * s, CRIMSON, 0.32 * s, 0.20 * s, 0.4, 4)


static func add_resource_node(mb, base: Vector3, s: float, kind: String) -> void:
	# Resource sites woven through the world map: farm estate, gold vein,
	# merchant village, oasis, lumber camp, stone outcrop.
	match kind:
		"farm_estate":
			add_farm(mb, base, 0.78 * s)
		"gold_vein":
			add_gold_mine(mb, base, 0.78 * s)
		"merchant_village":
			add_house(mb, base + Vector3(-0.26 * s, 0, -0.12 * s), 0.85 * s, "gable")
			add_house(mb, base + Vector3(0.24 * s, 0, -0.22 * s), 0.78 * s, "dome")
			add_house(mb, base + Vector3(0.02 * s, 0, 0.26 * s), 0.70 * s, "gable")
			add_market(mb, base + Vector3(-0.30 * s, 0, 0.32 * s), 0.62 * s)
		"oasis":
			add_water_quad_local(mb, base + Vector3(0, 0.03 * s, 0), 0.62 * s)
			for p in [Vector3(-0.42, 0, -0.2), Vector3(0.44, 0, -0.28), Vector3(-0.36, 0, 0.34)]:
				add_tree(mb, base + p * s, 0.85 * s, "palm")
			add_bush(mb, base + Vector3(0.42 * s, 0, 0.30 * s), 1.1 * s, true)
		"lumber_camp":
			add_lumber_mill(mb, base, 0.72 * s)
		"quarry_outcrop", "stone_outcrop":
			add_quarry(mb, base, 0.70 * s)
		"watchtower":
			add_watchtower(mb, base, 0.9 * s)
		"barbarian_camp":
			add_tent(mb, base + Vector3(-0.26 * s, 0, 0.06 * s), 0.85 * s, Color(0.36, 0.25, 0.19))
			add_tent(mb, base + Vector3(0.22 * s, 0, -0.10 * s), 0.72 * s, Color(0.30, 0.22, 0.18))
			add_tent(mb, base + Vector3(0.02 * s, 0, 0.30 * s), 0.60 * s, Color(0.40, 0.28, 0.20))
			add_campfire_pit(mb, base + Vector3(0.02 * s, 0, 0.02 * s), 1.1 * s)
			add_bush(mb, base + Vector3(-0.40 * s, 0, 0.34 * s), 0.9 * s)
		"ruins":
			mb.add_box("surface", base + Vector3(0, 0.14 * s, 0), Vector3(0.9 * s, 0.28 * s, 0.8 * s), STONE_DARK, 0.1)
			for p in [Vector3(-0.32, 0, 0.28), Vector3(0.30, 0, 0.26)]:
				mb.add_cyl("surface", base + p * s, 0.09 * s, 0.08 * s, 0.56 * s, 8, MARBLE, true)
				mb.add_box("surface", base + p * s + Vector3(0, 0.56 * s, 0), Vector3(0.24 * s, 0.07 * s, 0.24 * s), MARBLE)
			mb.add_box("surface", base + Vector3(0.0, 0.38 * s, -0.16 * s), Vector3(0.72 * s, 0.08 * s, 0.22 * s), MARBLE)
			add_bush(mb, base + Vector3(0.32 * s, 0, -0.26 * s), 0.9 * s)
		_:
			add_house(mb, base, 0.85 * s, "dome")


static func add_water_quad_local(mb, center: Vector3, radius: float) -> void:
	mb.add_water_quad("water", center.x - radius, center.z - radius * 0.8, center.x + radius, center.z + radius * 0.8, center.y)


static func add_player_city(mb, base: Vector3, s: float, level: int, gen: int, full: bool = true) -> void:
	# Dense walled governor city for the world map: walls + towers + gate,
	# central domed keep (or compact hall for regular cities), ring of houses,
	# minaret, market, trees, banners.
	var w := 0.92 * s
	var h := 0.30 * s
	# Plinth / ground apron
	mb.add_box("glaze", base + Vector3(0, 0.025 * s, 0), Vector3(2.27 * s, 0.05 * s, 2.27 * s), TURQ_LIGHT)
	mb.add_box("surface", base + Vector3(0, 0.045 * s, 0), Vector3(2.13 * s, 0.06 * s, 2.13 * s), Color(0.94, 0.82, 0.58))
	mb.add_box("gold", base + Vector3(0, 0.078 * s, 0), Vector3(2.16 * s, 0.03 * s, 0.06 * s), GOLD)
	mb.add_box("glaze", base + Vector3(0, 0.075 * s, 0), Vector3(0.64 * s, 0.035 * s, 0.64 * s), TURQ_LIGHT)
	add_flag_pole_color(mb, base + Vector3(-0.86 * s, 0.0, 0.86 * s), 0.7 * s, "flag_turq")
	add_flag_pole_color(mb, base + Vector3(0.86 * s, 0.0, -0.86 * s), 0.7 * s, "flag_crimson")
	add_wall_segment(mb, base + Vector3(-w, 0, -w), base + Vector3(w, 0, -w), h)
	add_wall_segment(mb, base + Vector3(-w, 0, w), base + Vector3(w, 0, w), h)
	add_wall_segment(mb, base + Vector3(-w, 0, -w), base + Vector3(-w, 0, w), h)
	add_wall_segment(mb, base + Vector3(w, 0, -w), base + Vector3(w, 0, w), h)
	for cx in [-w, w]:
		for cz in [-w, w]:
			add_tower(mb, base + Vector3(cx, 0, cz), 0.13 * s, h + 0.30 * s, "dome" if (cx + cz) < 0.0 else "crenel", TURQ_LIGHT)
	add_gatehouse(mb, base + Vector3(0, 0, w), 0.62 * s, 0.0)
	# Central keep (scaled by city level)
	if full:
		var ks := (0.46 + minf(float(level), 10.0) * 0.024) * s
		add_keep(mb, base + Vector3(0.0, 0.02 * s, -0.04 * s), ks)
	else:
		var cs := (0.40 + minf(float(level), 10.0) * 0.022) * s
		mb.add_box("surface", base + Vector3(0, 0.34 * cs, -0.04 * s), Vector3(1.10 * cs, 0.66 * cs, 0.92 * cs), STONE_WARM)
		mb.add_box("glaze", base + Vector3(0, 0.40 * cs, -0.04 * s), Vector3(1.13 * cs, 0.22 * cs, 0.95 * cs), TURQ, 0.0, 1.0, 1.0)
		mb.add_box("gold", base + Vector3(0, 0.66 * cs, -0.04 * s), Vector3(1.14 * cs, 0.06 * cs, 0.96 * cs), GOLD)
		mb.add_cyl("surface", base + Vector3(0, 0.66 * cs, -0.04 * s), 0.42 * cs, 0.40 * cs, 0.20 * cs, 12, MARBLE, true)
		mb.add_dome("enamel", base + Vector3(0, 0.86 * cs, -0.04 * s), 0.46 * cs, 0.60 * cs, TURQ, 12, true)
		mb.add_cyl("gold", base + Vector3(0, 1.42 * cs, -0.04 * s), 0.032 * cs, 0.012 * cs, 0.24 * cs, 5, GOLD, true)
		for side in 2:
			var fz := 0.42 * cs if side == 0 else 0.0
			if side == 0:
				mb.add_box("surface", base + Vector3(0, 0.30 * cs, fz - 0.02 * s), Vector3(0.34 * cs, 0.56 * cs, 0.10 * cs), STONE_WARM)
				mb.add_box("glaze", base + Vector3(0, 0.34 * cs, fz + 0.03 * cs - 0.02 * s), Vector3(0.22 * cs, 0.34 * cs, 0.04 * cs), TURQ_LIGHT)
				_add_win_z(mb, base + Vector3(-0.36 * cs, 0.44 * cs, fz - 0.02 * s), 0.08 * cs, 0.13 * cs)
				_add_win_z(mb, base + Vector3(0.36 * cs, 0.44 * cs, fz - 0.02 * s), 0.08 * cs, 0.13 * cs)
			else:
				mb.add_box("surface", base + Vector3(0.52 * cs, 0.30 * cs, -0.04 * s), Vector3(0.10 * cs, 0.56 * cs, 0.34 * cs), STONE_WARM)
				mb.add_box("glaze", base + Vector3(0.57 * cs, 0.34 * cs, -0.04 * s), Vector3(0.04 * cs, 0.34 * cs, 0.22 * cs), TURQ_LIGHT)
				_add_win_x(mb, base + Vector3(0.52 * cs, 0.44 * cs, -0.36 * cs), 0.08 * cs, 0.13 * cs)
				_add_win_x(mb, base + Vector3(0.52 * cs, 0.44 * cs, 0.28 * cs), 0.08 * cs, 0.13 * cs)
		mb.add_flag_mesh("flag_crimson", base + Vector3(0.0, 0.64 * cs, 0.06 * s), 0.5 * cs, CRIMSON, 0.32 * cs, 0.20 * cs, 0.45, 4)
	# Inner quarters: houses arranged around the keep (skip overlap).
	var slots := [
		Vector3(-0.56, 0, 0.50), Vector3(0.52, 0, 0.50), Vector3(-0.58, 0, -0.14),
		Vector3(0.58, 0, -0.20), Vector3(-0.42, 0, -0.60), Vector3(0.40, 0, -0.62),
		Vector3(0.0, 0, 0.60), Vector3(-0.62, 0, 0.26), Vector3(0.62, 0, 0.22),
	]
	var count := 3 + (level % 2) + (gen % 2)
	for i in mini(count, slots.size()):
		var p: Vector3 = base + slots[i] * s
		var roof: String = ["dome", "gable", "dome"][(i + gen) % 3]
		add_house(mb, p, (0.82 + float((i + gen) % 2) * 0.10) * s, roof)
	# Market corner or garden
	add_market(mb, base + Vector3(0.46 * s, 0, 0.36 * s), 0.55 * s)
	# Minaret
	add_minaret(mb, base + Vector3(-0.66 * s, 0, -0.66 * s), 0.075 * s, 1.42 * s)
	# Trees inside/outside walls
	add_tree(mb, base + Vector3(-0.84 * s, 0, 0.78 * s), 0.8 * s, "palm")
	add_tree(mb, base + Vector3(0.84 * s, 0, 0.74 * s), 0.72 * s, "cypress")
	add_tree(mb, base + Vector3(0.88 * s, 0, -0.74 * s), 0.7 * s, "palm")
	# Banners
	if full:
		mb.add_flag_mesh("flag_crimson", base + Vector3(0.0, 0.26 * s, 0.10 * s), 1.05 * s, CRIMSON, 0.42 * s, 0.26 * s, 0.42, 5)
	mb.add_flag_mesh("flag_navy", base + Vector3(-0.34 * s, 0.24 * s, 0.54 * s), 0.72 * s, NAVY, 0.34 * s, 0.22 * s, -0.35, 4)
	mb.add_flag_mesh("flag_crimson", base + Vector3(0.52 * s, 0.24 * s, 0.56 * s), 0.72 * s, CRIMSON, 0.34 * s, 0.22 * s, 0.55, 4)
