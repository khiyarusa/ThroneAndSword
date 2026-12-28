extends RefCounted
## Original procedural 3D royal figures: real-geometry soldiers (MultiMesh
## bodies + swingable legs) and heroic commanders / busts (Art Pass 4).
## Local forward axis = +X. Palette consistent with docs/16-art-pipeline.md.

const STONE := Color(0.84, 0.74, 0.55)
const GOLD := Color(1.0, 0.80, 0.28)
const GOLD_DEEP := Color(0.88, 0.58, 0.14)
const CRIMSON := Color(0.74, 0.07, 0.12)
const NAVY := Color(0.10, 0.20, 0.52)
const TURQ := Color(0.04, 0.62, 0.64)
const TURQ_LIGHT := Color(0.22, 0.84, 0.80)
const COBALT := Color(0.10, 0.34, 0.82)
const COBALT_LIGHT := Color(0.24, 0.52, 0.94)
const SAFFRON := Color(0.98, 0.62, 0.14)
const ROSE := Color(0.92, 0.24, 0.36)
const STEEL := Color(0.62, 0.66, 0.70)
const STEEL_DARK := Color(0.34, 0.37, 0.42)
const WOOD := Color(0.42, 0.27, 0.16)
const WOOD_DARK := Color(0.27, 0.17, 0.10)
const SKIN := Color(0.74, 0.53, 0.39)
const SKIN_DARK := Color(0.53, 0.36, 0.26)
const BEARD := Color(0.16, 0.11, 0.08)
const BEARD_GREY := Color(0.36, 0.33, 0.30)
const LEATHER := Color(0.38, 0.25, 0.15)
const FUR := Color(0.40, 0.29, 0.19)
const IRON := Color(0.47, 0.47, 0.49)


static func add_soldier_body(mb, kind: String = "infantry", accent: Color = CRIMSON) -> void:
	var barbarian := kind == "barbarian"
	var archer := kind == "archer"
	var armor := Color(0.36, 0.33, 0.31) if barbarian else Color(0.74, 0.80, 0.88)
	var tunic := Color(0.42, 0.30, 0.20) if barbarian else accent
	if barbarian:
		# Fur mantle, bare arms, horned iron helm, war paint, axe & hide shield.
		mb.add_lathe("figure", Vector3(0, 0.66, 0), [Vector2(0.23, 0.0), Vector2(0.19, 0.16), Vector2(0.22, 0.30)], 8, LEATHER, true)
		mb.add_box("figure", Vector3(0, 0.96, 0), Vector3(0.25, 0.42, 0.42), LEATHER)
		mb.add_dome("figure", Vector3(0, 1.12, 0), 0.28, 0.15, FUR, 8, false)
		mb.add_box("figure", Vector3(0, 0.74, 0), Vector3(0.25, 0.24, 0.42), FUR)
		mb.add_dome("figure", Vector3(0, 1.10, 0.27), 0.12, 0.10, SKIN_DARK, 7, false)
		mb.add_dome("figure", Vector3(0, 1.10, -0.27), 0.12, 0.10, SKIN_DARK, 7, false)
		mb.add_box("figure", Vector3(0.02, 0.94, 0.31), Vector3(0.14, 0.34, 0.12), SKIN_DARK)
		mb.add_box("figure", Vector3(0.02, 0.94, -0.31), Vector3(0.14, 0.34, 0.12), SKIN_DARK)
	else:
		# Cuirass, lamellar skirt, gold trim, pauldrons, cape, sash.
		mb.add_lathe("figure", Vector3(0, 0.62, 0), [Vector2(0.23, 0.0), Vector2(0.20, 0.14), Vector2(0.21, 0.30)], 8, tunic, true)
		mb.add_box("figure", Vector3(0, 0.98, 0), Vector3(0.26, 0.42, 0.42), armor)
		mb.add_box("gold", Vector3(0, 0.86, 0), Vector3(0.285, 0.05, 0.44), GOLD)
		mb.add_box("gold", Vector3(0, 1.12, 0), Vector3(0.265, 0.04, 0.44), GOLD_DEEP)
		mb.add_dome("figure", Vector3(0, 1.14, 0.25), 0.13, 0.11, armor, 7, false)
		mb.add_dome("figure", Vector3(0, 1.14, -0.25), 0.13, 0.11, armor, 7, false)
		mb.add_dome("gold", Vector3(0, 1.24, 0.25), 0.06, 0.05, GOLD, 6, false)
		mb.add_dome("gold", Vector3(0, 1.24, -0.25), 0.06, 0.05, GOLD, 6, false)
		mb.add_box("fabric", Vector3(-0.17, 0.92, 0), Vector3(0.05, 0.62, 0.42), tunic)
		mb.add_box("gold", Vector3(-0.195, 0.70, 0), Vector3(0.03, 0.06, 0.44), GOLD_DEEP)
		mb.add_box("figure", Vector3(0.02, 0.98, 0.30), Vector3(0.16, 0.38, 0.14), armor)
		mb.add_box("figure", Vector3(0.02, 0.98, -0.30), Vector3(0.16, 0.38, 0.14), armor)
		mb.add_box("gold", Vector3(0.02, 0.79, 0.30), Vector3(0.17, 0.05, 0.15), GOLD_DEEP)
		mb.add_box("gold", Vector3(0.02, 0.79, -0.30), Vector3(0.17, 0.05, 0.15), GOLD_DEEP)
	# Neck + head (slender, realistic-ish proportions)
	mb.add_cyl("figure", Vector3(0, 1.17, 0), 0.07, 0.065, 0.10, 7, SKIN_DARK, false)
	mb.add_lathe("figure", Vector3(0, 1.21, 0), [Vector2(0.055, 0.0), Vector2(0.10, 0.05), Vector2(0.115, 0.13), Vector2(0.10, 0.23), Vector2(0.05, 0.30)], 9, SKIN, true)
	# face: nose + beard
	mb.add_box("figure", Vector3(0.10, 1.33, 0), Vector3(0.045, 0.065, 0.045), SKIN_DARK)
	if barbarian:
		mb.add_box("figure", Vector3(0.085, 1.27, 0), Vector3(0.055, 0.11, 0.15), BEARD)
		mb.add_dome("figure", Vector3(0, 1.46, 0), 0.135, 0.15, STEEL_DARK, 9, false)
		mb.add_box("surface", Vector3(0, 1.52, 0.15), Vector3(0.055, 0.055, 0.20), Color(0.88, 0.82, 0.68), 0.5)
		mb.add_box("surface", Vector3(0, 1.52, -0.15), Vector3(0.055, 0.055, 0.20), Color(0.88, 0.82, 0.68), -0.5)
	else:
		# Royal turban / helmet with gold band, jewel and tall plume
		var hats_col: Color = accent if not archer else NAVY
		mb.add_lathe("figure", Vector3(0, 1.42, 0), [Vector2(0.125, 0.0), Vector2(0.155, 0.06), Vector2(0.14, 0.14), Vector2(0.08, 0.20), Vector2(0.025, 0.22)], 10, hats_col, true)
		mb.add_cyl("fabric", Vector3(0, 1.50, 0), 0.115, 0.135, 0.055, 10, Color(0.96, 0.90, 0.78), false)
		mb.add_cyl("gold", Vector3(0, 1.43, 0), 0.135, 0.15, 0.042, 10, GOLD, false)
		mb.add_dome("gold", Vector3(0, 1.62, 0), 0.045, 0.10, GOLD, 6, false)
		mb.add_dome("emissive", Vector3(0.12, 1.45, 0), 0.032, 0.04, Color(0.12, 0.80, 0.78), 6, false)
		mb.add_lathe("figure", Vector3(0, 1.70, 0), [Vector2(0.022, 0.0), Vector2(0.05, 0.10), Vector2(0.015, 0.26)], 6, accent if archer else Color(0.25, 0.70, 0.70), false)
		mb.add_box("figure", Vector3(0.085, 1.27, 0), Vector3(0.05, 0.11, 0.15), BEARD)
	# Shield / weapon
	if barbarian:
		mb.add_box("figure", Vector3(0.04, 0.96, 0.36), Vector3(0.08, 0.42, 0.40), WOOD)
		mb.add_dome("gold", Vector3(0.09, 0.96, 0.36), 0.07, 0.05, GOLD_DEEP, 6, false)
		mb.add_cyl("wood", Vector3(0.16, 0.34, -0.28), 0.022, 0.022, 1.05, 5, WOOD, true)
		mb.add_box("surface", Vector3(0.22, 1.34, -0.28), Vector3(0.20, 0.17, 0.04), Color(0.82, 0.84, 0.86))
	elif archer:
		mb.add_cyl("wood", Vector3(0.20, 0.42, 0.24), 0.018, 0.014, 0.95, 5, WOOD_DARK, true)
		mb.add_box("wood", Vector3(0.22, 0.90, 0.20), Vector3(0.03, 0.62, 0.03), WOOD, 0.22)
		mb.add_box("surface", Vector3(0.22, 0.90, 0.30), Vector3(0.02, 0.60, 0.02), Color(0.86, 0.88, 0.90))
		mb.add_cyl("leather", Vector3(-0.14, 0.84, -0.22), 0.045, 0.04, 0.40, 6, LEATHER, true)
		for q in 3:
			mb.add_box("figure", Vector3(-0.14, 1.26, -0.26 + float(q) * 0.04), Vector3(0.03, 0.12, 0.025), Color(0.92, 0.84, 0.60))
		mb.add_cyl("steel", Vector3(0.16, 0.50, -0.30), 0.025, 0.015, 0.42, 5, Color(0.82, 0.88, 0.94), true)
	else:
		# Kite shield crimson/gold with boss + tall spear with pennant
		mb.add_box("figure", Vector3(0.10, 0.94, 0.36), Vector3(0.07, 0.56, 0.38), accent)
		mb.add_box("gold", Vector3(0.13, 1.19, 0.36), Vector3(0.04, 0.055, 0.42), GOLD)
		mb.add_box("gold", Vector3(0.13, 0.69, 0.36), Vector3(0.04, 0.055, 0.42), GOLD)
		mb.add_box("gold", Vector3(0.13, 0.94, 0.545), Vector3(0.05, 0.50, 0.04), GOLD)
		mb.add_box("gold", Vector3(0.13, 0.94, 0.175), Vector3(0.05, 0.50, 0.04), GOLD)
		mb.add_dome("gold", Vector3(0.155, 0.96, 0.36), 0.09, 0.08, GOLD, 8, false)
		mb.add_dome("glaze", Vector3(0.18, 0.96, 0.36), 0.045, 0.045, TURQ_LIGHT, 6, false)
		mb.add_cyl("wood", Vector3(0.20, 0.20, -0.30), 0.022, 0.018, 1.55, 5, WOOD_DARK, true)
		mb.add_lathe("steel", Vector3(0.20, 1.74, -0.30), [Vector2(0.02, 0.0), Vector2(0.045, 0.07), Vector2(0.004, 0.20)], 5, Color(0.86, 0.90, 0.94), false)
		mb.add_box("fabric", Vector3(0.20, 1.70, -0.22), Vector3(0.02, 0.16, 0.16), accent)


static func add_soldier_leg(mb) -> void:
	# Single leg pivoting at origin (hip), extending down -Y.
	mb.add_box("figure", Vector3(0, -0.22, 0), Vector3(0.12, 0.42, 0.13), Color(0.30, 0.22, 0.15))
	mb.add_box("figure", Vector3(0.03, -0.44, 0), Vector3(0.18, 0.10, 0.14), WOOD_DARK)


static func add_cavalry_body(mb, accent: Color = CRIMSON) -> void:
	# Horse + rider combined body mesh (facing +X); animated as MultiMesh body.
	var horse := Color(0.44, 0.29, 0.18)
	mb.add_box("figure", Vector3(0, 0.92, 0), Vector3(0.86, 0.36, 0.34), horse)
	mb.add_box("figure", Vector3(0.42, 1.06, 0), Vector3(0.24, 0.42, 0.22), horse, 0.0, 1.06, 0.94)
	mb.add_box("figure", Vector3(0.60, 1.26, 0), Vector3(0.30, 0.20, 0.18), horse)
	mb.add_box("figure", Vector3(0.74, 1.20, 0), Vector3(0.10, 0.12, 0.14), SKIN_DARK)
	mb.add_box("gold", Vector3(0.56, 1.36, 0), Vector3(0.05, 0.10, 0.22), GOLD)
	mb.add_box("figure", Vector3(-0.38, 1.02, 0), Vector3(0.16, 0.14, 0.12), BEARD)
	# Saddle cloth
	mb.add_box("figure", Vector3(0.02, 1.12, 0), Vector3(0.52, 0.08, 0.42), accent)
	mb.add_box("gold", Vector3(0.02, 1.10, 0), Vector3(0.54, 0.03, 0.44), GOLD)
	# Rider
	mb.add_box("figure", Vector3(0.0, 1.38, 0), Vector3(0.28, 0.40, 0.42), STEEL)
	mb.add_box("figure", Vector3(0.0, 1.16, 0), Vector3(0.28, 0.22, 0.44), accent)
	mb.add_dome("figure", Vector3(0, 1.54, 0.26), 0.12, 0.10, STEEL, 6, false)
	mb.add_dome("figure", Vector3(0, 1.54, -0.26), 0.12, 0.10, STEEL, 6, false)
	mb.add_box("figure", Vector3(-0.18, 1.32, 0), Vector3(0.05, 0.62, 0.38), accent)
	mb.add_cyl("figure", Vector3(0, 1.56, 0), 0.08, 0.075, 0.08, 6, SKIN_DARK, false)
	mb.add_lathe("figure", Vector3(0, 1.60, 0), [Vector2(0.06, 0.0), Vector2(0.125, 0.06), Vector2(0.13, 0.14), Vector2(0.10, 0.25), Vector2(0.04, 0.32)], 8, SKIN, true)
	mb.add_box("figure", Vector3(0.12, 1.74, 0), Vector3(0.05, 0.08, 0.05), SKIN_DARK)
	mb.add_box("figure", Vector3(0.09, 1.66, 0), Vector3(0.06, 0.12, 0.16), BEARD)
	mb.add_lathe("figure", Vector3(0, 1.83, 0), [Vector2(0.145, 0.0), Vector2(0.17, 0.07), Vector2(0.15, 0.16), Vector2(0.08, 0.22), Vector2(0.02, 0.24)], 8, NAVY, true)
	mb.add_cyl("gold", Vector3(0, 1.84, 0), 0.155, 0.16, 0.045, 8, GOLD, false)
	mb.add_dome("gold", Vector3(0, 2.03, 0), 0.05, 0.10, GOLD, 6, false)
	# Lance with pennant + round shield
	mb.add_cyl("wood", Vector3(0.20, 1.10, -0.30), 0.022, 0.016, 1.70, 5, WOOD_DARK, true)
	mb.add_lathe("steel", Vector3(0.20, 1.78, -0.30), [Vector2(0.02, 0.0), Vector2(0.045, 0.07), Vector2(0.004, 0.20)], 5, STEEL, false)
	mb.add_flag_mesh("flag_crimson", Vector3(0.20, 2.72, -0.30), 0.24, CRIMSON, 0.22, 0.16, 0.3, 3)
	mb.add_dome("figure", Vector3(0.08, 1.42, 0.34), 0.19, 0.07, accent, 8, false)
	mb.add_dome("gold", Vector3(0.13, 1.42, 0.36), 0.07, 0.04, GOLD, 6, false)
	# Horse legs (static merged; motion via bob/sway)
	for lx in [-0.32, 0.32]:
		for lz in [-0.13, 0.13]:
			mb.add_box("figure", Vector3(lx, 0.54, lz), Vector3(0.10, 0.76, 0.09), horse)
			mb.add_box("figure", Vector3(lx, 0.14, lz), Vector3(0.12, 0.08, 0.10), WOOD_DARK)


static func add_commander_figure(mb, accent: Color = CRIMSON, hat: String = "turban", mounted: bool = false) -> void:
	# Heroic 3D commander (standing or mounted), ~2.3 units tall. Real
	# geometry: armor, cloak, turban/helmet, face, beard, sword, banner.
	var base_y := 0.0
	if mounted:
		add_cavalry_body(mb, accent)
		base_y = 1.15
	# Boots / legs
	mb.add_box("figure", Vector3(0, 0.26 + base_y, 0.14), Vector3(0.24, 0.52, 0.24), LEATHER if not mounted else STEEL_DARK)
	mb.add_box("figure", Vector3(0, 0.26 + base_y, -0.14), Vector3(0.24, 0.52, 0.24), LEATHER if not mounted else STEEL_DARK)
	mb.add_box("figure", Vector3(0.04, 0.06 + base_y, 0.14), Vector3(0.34, 0.14, 0.26), WOOD_DARK)
	mb.add_box("figure", Vector3(0.04, 0.06 + base_y, -0.14), Vector3(0.34, 0.14, 0.26), WOOD_DARK)
	# Robe / skirt with gold hem
	mb.add_lathe("fabric", Vector3(0, 0.48 + base_y, 0), [Vector2(0.46, 0.0), Vector2(0.38, 0.34), Vector2(0.30, 0.62)], 9, accent, true)
	mb.add_cyl("gold", Vector3(0, 0.50 + base_y, 0), 0.42, 0.42, 0.05, 9, GOLD, false)
	# Cuirass + lamellar plates + belt
	mb.add_box("figure", Vector3(0, 1.34 + base_y, 0), Vector3(0.42, 0.56, 0.66), STEEL)
	mb.add_box("gold", Vector3(0, 1.60 + base_y, 0), Vector3(0.45, 0.07, 0.70), GOLD)
	for i in 3:
		mb.add_box("figure", Vector3(0.22, (1.18 + float(i) * 0.13) + base_y, 0), Vector3(0.04, 0.08, 0.62), GOLD_DEEP if i % 2 == 0 else STEEL_DARK)
	mb.add_box("gold", Vector3(0.22, 1.38 + base_y, 0), Vector3(0.06, 0.30, 0.14), GOLD)
	# Pauldrons
	for sz in [-0.42, 0.42]:
		mb.add_dome("figure", Vector3(0, 1.62 + base_y, sz), 0.24, 0.20, STEEL, 8, false)
		mb.add_dome("gold", Vector3(0, 1.76 + base_y, sz), 0.10, 0.09, GOLD, 6, false)
		mb.add_box("figure", Vector3(0.04, 1.30 + base_y, sz * 1.05), Vector3(0.22, 0.52, 0.20), STEEL_DARK)
		mb.add_box("figure", Vector3(0.10, 1.04 + base_y, sz * 1.05), Vector3(0.20, 0.20, 0.18), LEATHER)
	# Cloak with folds behind (-X)
	mb.add_box("fabric", Vector3(-0.30, 1.20 + base_y, 0), Vector3(0.08, 0.95, 0.78), accent)
	mb.add_box("fabric", Vector3(-0.34, 0.74 + base_y, 0.20), Vector3(0.07, 0.36, 0.42), Color(0.42, 0.06, 0.08) if accent == CRIMSON else accent)
	mb.add_box("fabric", Vector3(-0.34, 0.74 + base_y, -0.20), Vector3(0.07, 0.36, 0.42), Color(0.42, 0.06, 0.08) if accent == CRIMSON else accent)
	mb.add_box("gold", Vector3(-0.31, 1.66 + base_y, 0), Vector3(0.10, 0.06, 0.74), GOLD)
	# Neck + head
	mb.add_cyl("figure", Vector3(0, 1.62 + base_y, 0), 0.12, 0.11, 0.12, 8, SKIN_DARK, false)
	mb.add_lathe("figure", Vector3(0, 1.68 + base_y, 0), [Vector2(0.09, 0.0), Vector2(0.17, 0.08), Vector2(0.19, 0.22), Vector2(0.17, 0.36), Vector2(0.10, 0.44), Vector2(0.04, 0.48)], 10, SKIN, true)
	# Face details on +X
	mb.add_box("figure", Vector3(0.185, 1.98 + base_y, 0), Vector3(0.06, 0.13, 0.07), SKIN_DARK)
	mb.add_box("figure", Vector3(0.175, 2.04 + base_y, 0.09), Vector3(0.04, 0.035, 0.07), BEARD)
	mb.add_box("figure", Vector3(0.175, 2.04 + base_y, -0.09), Vector3(0.04, 0.035, 0.07), BEARD)
	mb.add_box("figure", Vector3(0.175, 2.00 + base_y, 0.09), Vector3(0.025, 0.04, 0.06), Color(0.95, 0.93, 0.88))
	mb.add_box("figure", Vector3(0.175, 2.00 + base_y, -0.09), Vector3(0.025, 0.04, 0.06), Color(0.95, 0.93, 0.88))
	mb.add_box("figure", Vector3(0.19, 2.00 + base_y, 0.09), Vector3(0.02, 0.03, 0.03), Color(0.08, 0.06, 0.05))
	mb.add_box("figure", Vector3(0.19, 2.00 + base_y, -0.09), Vector3(0.02, 0.03, 0.03), Color(0.08, 0.06, 0.05))
	# Beard layers
	mb.add_box("figure", Vector3(0.14, 1.82 + base_y, 0), Vector3(0.14, 0.24, 0.32), BEARD)
	mb.add_lathe("figure", Vector3(0.11, 1.60 + base_y, 0), [Vector2(0.02, 0.0), Vector2(0.10, 0.10), Vector2(0.14, 0.24)], 8, BEARD, false)
	mb.add_box("figure", Vector3(0.175, 1.92 + base_y, 0.07), Vector3(0.06, 0.06, 0.10), BEARD)
	mb.add_box("figure", Vector3(0.175, 1.92 + base_y, -0.07), Vector3(0.06, 0.06, 0.10), BEARD)
	if hat == "helmet":
		mb.add_lathe("figure", Vector3(0, 2.12 + base_y, 0), [Vector2(0.21, 0.0), Vector2(0.24, 0.10), Vector2(0.22, 0.24), Vector2(0.12, 0.40), Vector2(0.03, 0.52)], 10, STEEL, true)
		mb.add_cyl("gold", Vector3(0, 2.14 + base_y, 0), 0.225, 0.24, 0.06, 10, GOLD, false)
		mb.add_box("gold", Vector3(0, 2.50 + base_y, 0), Vector3(0.06, 0.34, 0.06), GOLD)
		mb.add_flag_mesh("flag_crimson", Vector3(0, 2.80 + base_y, 0), 0.30, CRIMSON, 0.28, 0.18, 0.5, 3)
		mb.add_box("figure", Vector3(-0.06, 1.94 + base_y, 0.19), Vector3(0.20, 0.40, 0.10), STEEL_DARK)
		mb.add_box("figure", Vector3(-0.06, 1.94 + base_y, -0.19), Vector3(0.20, 0.40, 0.10), STEEL_DARK)
	else:
		# Layered royal turban with gold band, jewel and tall plume
		mb.add_lathe("figure", Vector3(0, 2.12 + base_y, 0), [Vector2(0.23, 0.0), Vector2(0.30, 0.12), Vector2(0.34, 0.26), Vector2(0.27, 0.40), Vector2(0.14, 0.50), Vector2(0.04, 0.53)], 10, accent, true)
		mb.add_lathe("figure", Vector3(0, 2.22 + base_y, 0), [Vector2(0.32, 0.0), Vector2(0.35, 0.08), Vector2(0.30, 0.16)], 10, Color(0.92, 0.86, 0.74), true)
		mb.add_cyl("gold", Vector3(0, 2.13 + base_y, 0), 0.245, 0.26, 0.055, 10, GOLD, false)
		mb.add_box("gold", Vector3(0.24, 2.22 + base_y, 0), Vector3(0.08, 0.13, 0.13), GOLD)
		mb.add_box("emissive", Vector3(0.29, 2.22 + base_y, 0), Vector3(0.04, 0.08, 0.08), Color(0.25, 0.82, 0.80))
		mb.add_dome("gold", Vector3(0, 2.66 + base_y, 0), 0.06, 0.10, GOLD, 6, false)
		mb.add_box("figure", Vector3(0, 2.84 + base_y, 0), Vector3(0.16, 0.05, 0.05), Color(0.94, 0.92, 0.86))
	# Sword at hip (+Z side) with gold guard and scabbard
	mb.add_box("gold", Vector3(0.16, 1.04 + base_y, 0.38), Vector3(0.14, 0.08, 0.26), GOLD)
	mb.add_box("steel", Vector3(0.10, 0.66 + base_y, 0.40), Vector3(0.08, 0.70, 0.12), STEEL)
	mb.add_cyl("leather", Vector3(0.22, 1.06 + base_y, 0.42), 0.045, 0.04, 0.22, 6, WOOD_DARK, true)
	# War banner in off hand (-Z): tall pole + royal standard
	mb.add_cyl("wood", Vector3(0.10, 0.10 + base_y, -0.54), 0.035, 0.028, 2.05, 6, WOOD_DARK, true)
	mb.add_flag_mesh("flag_crimson", Vector3(0.10, 2.12 + base_y, -0.54), 0.36, CRIMSON, 0.52, 0.34, 0.35, 5)
	mb.add_dome("gold", Vector3(0.10, 2.50 + base_y, -0.54), 0.07, 0.10, GOLD, 6, false)


static func add_citizen_body(mb, accent: Color = Color(0.72, 0.61, 0.43)) -> void:
	# Civilian body: tunic, sash, turban, satchel (no weapon).
	mb.add_lathe("fabric", Vector3(0, 0.56, 0), [Vector2(0.30, 0.0), Vector2(0.24, 0.34), Vector2(0.22, 0.62)], 8, accent, true)
	mb.add_box("fabric", Vector3(0, 0.94, 0), Vector3(0.24, 0.38, 0.40), accent)
	mb.add_box("gold", Vector3(0, 0.78, 0), Vector3(0.27, 0.06, 0.42), GOLD_DEEP)
	mb.add_box("figure", Vector3(0.02, 0.92, 0.27), Vector3(0.14, 0.34, 0.12), accent)
	mb.add_box("figure", Vector3(0.02, 0.92, -0.27), Vector3(0.14, 0.34, 0.12), accent)
	mb.add_cyl("figure", Vector3(0, 1.14, 0), 0.08, 0.075, 0.08, 7, SKIN_DARK, false)
	mb.add_lathe("figure", Vector3(0, 1.19, 0), [Vector2(0.06, 0.0), Vector2(0.12, 0.06), Vector2(0.125, 0.14), Vector2(0.10, 0.25), Vector2(0.04, 0.32)], 8, SKIN, true)
	mb.add_box("figure", Vector3(0.11, 1.31, 0), Vector3(0.05, 0.07, 0.05), SKIN_DARK)
	mb.add_box("figure", Vector3(0.09, 1.23, 0), Vector3(0.06, 0.11, 0.15), BEARD)
	mb.add_lathe("figure", Vector3(0, 1.40, 0), [Vector2(0.13, 0.0), Vector2(0.16, 0.06), Vector2(0.14, 0.14), Vector2(0.06, 0.18), Vector2(0.02, 0.20)], 8, NAVY if accent != NAVY else CRIMSON, true)
	mb.add_cyl("gold", Vector3(0, 1.41, 0), 0.14, 0.145, 0.035, 8, GOLD, false)
	mb.add_box("leather", Vector3(-0.14, 0.86, 0.10), Vector3(0.12, 0.20, 0.26), LEATHER)


static func add_camel_body(mb, accent: Color = CRIMSON) -> void:
	# Pack camel with saddle blanket and bundles (facing +X).
	var fur := Color(0.66, 0.52, 0.34)
	mb.add_box("figure", Vector3(0, 0.86, 0), Vector3(0.82, 0.28, 0.28), fur)
	mb.add_dome("figure", Vector3(-0.04, 0.98, 0), 0.22, 0.26, fur, 7, false)
	mb.add_box("figure", Vector3(0.46, 1.08, 0), Vector3(0.16, 0.44, 0.16), fur, 0.0, 1.05, 0.95)
	mb.add_box("figure", Vector3(0.60, 1.28, 0), Vector3(0.28, 0.16, 0.14), fur)
	mb.add_box("figure", Vector3(0.73, 1.25, 0), Vector3(0.10, 0.09, 0.12), SKIN_DARK)
	for lx in [-0.30, 0.30]:
		for lz in [-0.11, 0.11]:
			mb.add_box("figure", Vector3(lx, 0.42, lz), Vector3(0.08, 0.84, 0.08), fur)
			mb.add_box("figure", Vector3(lx, 0.04, lz), Vector3(0.11, 0.08, 0.10), WOOD_DARK)
	mb.add_box("fabric", Vector3(0, 1.02, 0), Vector3(0.42, 0.06, 0.36), accent)
	mb.add_box("gold", Vector3(0, 1.00, 0), Vector3(0.44, 0.03, 0.38), GOLD)
	mb.add_box("leather", Vector3(0.06, 1.14, 0.18), Vector3(0.22, 0.18, 0.16), LEATHER)
	mb.add_box("leather", Vector3(0.06, 1.14, -0.18), Vector3(0.22, 0.18, 0.16), CRIMSON if accent != CRIMSON else TURQ)


static func add_commander_bust(mb, accent: Color = CRIMSON, hat: String = "turban", beard_col: Color = BEARD, skin: Color = SKIN, scale: float = 1.0) -> void:
	# Original royal Mamluk/Persian commander half-body portrait (Art Pass 7):
	# heroic adult proportions (broad shoulders, realistic head-to-shoulder
	# ratio), stern weathered face with deep-set hooded eyes and full groomed
	# beard, layered wrapped turban or pointed steel helmet with gold/jewel
	# detail, lamellar cuirass with real overlapping plate rows, layered steel
	# pauldrons, heavy draped cloak with fur collar. Faces +X; framed chest-up
	# by the portrait camera (body continues below frame, no pedestal).
	var s := scale
	var accent_dark := Color(accent.r * 0.46, accent.g * 0.42, accent.b * 0.46)
	var accent_hi := Color(minf(1.0, accent.r * 1.20 + 0.025), minf(1.0, accent.g * 1.14 + 0.020), minf(1.0, accent.b * 1.12 + 0.020))
	var indigo := Color(0.075, 0.105, 0.185)
	var indigo_hi := Color(0.14, 0.19, 0.31)
	var brocade := Color(0.40, 0.31, 0.17)
	var brocade_hi := Color(0.60, 0.48, 0.26)
	var cream := Color(0.52, 0.47, 0.38)
	var gold := Color(0.72, 0.55, 0.26)
	var gold_d := Color(0.40, 0.285, 0.115)
	var gold_l := Color(0.88, 0.72, 0.38)
	var steel_d := Color(0.185, 0.205, 0.235)
	var steel_m := Color(0.315, 0.335, 0.375)
	var steel_l := Color(0.50, 0.52, 0.56)
	var mail_d := Color(0.155, 0.165, 0.185)
	var mail_m := Color(0.235, 0.245, 0.275)
	var teal := Color(0.065, 0.36, 0.36)
	var teal_hi := Color(0.16, 0.56, 0.53)
	var fur_a := Color(0.26, 0.20, 0.145)
	var fur_b := Color(0.36, 0.28, 0.20)
	var leather := Color(0.23, 0.155, 0.095)
	var leather_hi := Color(0.34, 0.235, 0.145)
	var skin_sh := Color(skin.r * 0.58, skin.g * 0.52, skin.b * 0.47)
	var skin_mid := Color(skin.r * 0.80, skin.g * 0.74, skin.b * 0.68)
	var skin_hi := Color(minf(1.0, skin.r * 1.12), minf(1.0, skin.g * 1.09), minf(1.0, skin.b * 1.05))
	var beard_hi := Color(minf(1.0, beard_col.r * 1.65 + 0.045), minf(1.0, beard_col.g * 1.55 + 0.035), minf(1.0, beard_col.b * 1.45 + 0.030))
	var beard_dk := Color(beard_col.r * 0.62, beard_col.g * 0.58, beard_col.b * 0.56)
	var grey_hair := Color(0.56, 0.54, 0.51)
	var hair := beard_col if beard_col.r < 0.30 else grey_hair.darkened(0.28)
	var lip_u := Color(0.36, 0.20, 0.17)
	var lip_l := Color(0.48, 0.28, 0.23)
	var eye_white := Color(0.57, 0.53, 0.45)
	var iris := Color(0.20, 0.115, 0.065)
	var dark_ink := Color(0.035, 0.028, 0.024)

	# ================= TORSO / CLOAK / LAMELLAR CUIRASS =================
	# Deep draped cloak behind the torso (broad shoulders, continues off-frame).
	mb.add_lathe("fabric", Vector3(0, 0, 0) * s, [Vector2(0.90, -0.30), Vector2(0.97, 0.20), Vector2(1.01, 0.75), Vector2(1.00, 1.25), Vector2(0.94, 1.62), Vector2(0.78, 1.87), Vector2(0.55, 2.02)], 26, accent_dark, true, false, Vector2(0.62, 1.16))
	# Dark mail/cloth underlayer for the torso.
	mb.add_lathe("steel", Vector3(0, 0, 0) * s, [Vector2(0.76, 0.10), Vector2(0.84, 0.55), Vector2(0.88, 1.05), Vector2(0.90, 1.45), Vector2(0.86, 1.74), Vector2(0.70, 1.94), Vector2(0.43, 2.05)], 26, mail_d, true, false, Vector2(0.63, 1.02))
	# Overlapping lamellar plate rows over the front arc of the cuirass.
	var rx := 0.655
	var rz := 1.035
	for row in 6:
		var ry := (1.00 + float(row) * 0.138) * s
		var bulge := 1.0 + 0.015 * sin(float(row) / 5.0 * PI)
		for col in 9:
			var ang := -1.02 + (float(col) / 8.0) * 2.04
			var px := cos(ang) * rx * bulge * s
			var pz := sin(ang) * rz * bulge * s
			var tone: int = (row * 2 + col * 3) % 7
			var pcol: Color = steel_m if tone < 3 else (steel_d if tone < 5 else steel_l)
			if tone == 1:
				pcol = pcol.darkened(0.08)
			mb.add_box_rot("steel", Vector3(px, ry, pz), Vector3(0.052, 0.118, 0.175) * s, pcol, Vector3(0.06, -ang, 0.0), 1.06, 0.92)
			if (row * 3 + col) % 4 == 0:
				mb.add_ellipsoid("gold", Vector3(px * 1.07, ry + 0.050 * s, pz * 1.04), Vector3(0.016, 0.016, 0.020) * s, gold_d, gold, 6, 4)
		# thin antique-gold row separator across the front arc
		for col2 in 7:
			var ea := -0.82 + (float(col2) / 6.0) * 1.64
			var ex := cos(ea) * (rx + 0.042) * s
			var ez := sin(ea) * (rz + 0.020) * s
			mb.add_box_rot("gold", Vector3(ex, (ry + 0.066) * s, ez), Vector3(0.016, 0.018, 0.170) * s, gold_d, Vector3(0.0, -ea, 0.0), 1.04, 0.9)
	# Gold belt band at the bottom of the frame.
	mb.add_lathe("gold", Vector3(0, 0, 0) * s, [Vector2(0.80, 0.76), Vector2(0.86, 0.82), Vector2(0.865, 0.90), Vector2(0.81, 0.945)], 24, gold_d, true, false, Vector2(0.635, 1.035))
	# Leather baldric with gold buckles crossing the cuirass.
	for bi in 8:
		var bt := float(bi) / 7.0
		var by := (1.93 - bt * 0.90) * s
		var bz := (0.56 - bt * 1.06) * s
		var bx := (sqrt(maxf(0.02, 1.0 - pow(bz / 1.0, 2.0))) * 0.61 + 0.060) * s
		mb.add_ellipsoid("fabric", Vector3(bx, by, bz), Vector3(0.045, 0.078, 0.098) * s, leather, leather_hi, 10, 5)
		if bi in [1, 4, 6]:
			mb.add_ellipsoid("gold", Vector3(bx + 0.036, by, bz), Vector3(0.024, 0.035, 0.040) * s, gold_d, gold_l, 8, 4)
	# Royal sun medallion on the chest (embossed gold ring, teal enamel, gold boss).
	mb.add_ellipsoid("gold", Vector3(0.628, 1.67, 0) * s, Vector3(0.045, 0.148, 0.148) * s, gold_d, gold, 20, 8)
	mb.add_torus("gold", Vector3(0.662, 1.67, 0) * s, 0.132 * s, 0.020 * s, gold, 28, 7, Vector3(0.0, 0.0, -PI * 0.5), 0.0, TAU, 1.0, gold_l)
	for sp in 8:
		var sa := TAU * float(sp) / 8.0
		mb.add_ellipsoid("gold", Vector3(0.668, 1.67 + sin(sa) * 0.108, cos(sa) * 0.108) * s, Vector3(0.018, 0.020, 0.020) * s, gold, gold_l, 7, 4)
	mb.add_ellipsoid("glaze", Vector3(0.676, 1.67, 0) * s, Vector3(0.028, 0.082, 0.082) * s, teal, teal_hi, 16, 7)
	mb.add_ellipsoid("gold", Vector3(0.696, 1.67, 0) * s, Vector3(0.020, 0.032, 0.032) * s, gold_l, gold_l, 10, 5)

	# ================= PAULDRONS / ARMS / CLOAK FOLDS =================
	for sz: float in [-1.06, 1.06]:
		var side_sign: float = signf(sz)
		# Heavy cloak fold hanging outside each arm.
		mb.add_ellipsoid("fabric", Vector3(-0.12, 1.22, sz * 1.13) * s, Vector3(0.30, 0.56, 0.20) * s, accent_dark, accent, 14, 8)
		# Mail sleeve below the pauldron.
		mb.add_ellipsoid("steel", Vector3(0.01, 1.24, sz * 1.13) * s, Vector3(0.235, 0.40, 0.195) * s, mail_d, mail_m, 16, 9)
		# Layered overlapping steel shoulder lames (no balloon spheres).
		mb.add_ellipsoid("steel", Vector3(0.00, 1.84, sz) * s, Vector3(0.335, 0.155, 0.300) * s, steel_m, steel_l, 20, 9)
		mb.add_torus("gold", Vector3(0.00, 1.77, sz) * s, 0.285 * s, 0.022 * s, gold_d, 24, 6, Vector3(0.0, 0.0, 0.0), 0.0, TAU, 1.0, gold_l)
		mb.add_ellipsoid("steel", Vector3(0.005, 1.695, sz * 1.035) * s, Vector3(0.310, 0.125, 0.272) * s, steel_d, steel_m, 18, 8)
		mb.add_torus("steel", Vector3(0.005, 1.635, sz * 1.04) * s, 0.258 * s, 0.018 * s, steel_m, 22, 5, Vector3(0.0, 0.0, 0.0), 0.0, TAU, 1.0, steel_l)
		mb.add_ellipsoid("steel", Vector3(0.010, 1.575, sz * 1.06) * s, Vector3(0.280, 0.108, 0.243) * s, steel_d, steel_m, 16, 8)
		# Gold boss + small turquoise jewel on the shoulder cap.
		mb.add_ellipsoid("gold", Vector3(0.035, 1.955, sz) * s, Vector3(0.070, 0.050, 0.080) * s, gold, gold_l, 12, 6)
		mb.add_ellipsoid("glaze", Vector3(0.055, 1.995, sz) * s, Vector3(0.032, 0.028, 0.035) * s, teal, teal_hi, 10, 5)
		# Engraved gold bands on the upper arm mail.
		mb.add_torus("gold", Vector3(0.01, 1.24, sz * 1.13) * s, 0.205 * s, 0.017 * s, gold_d, 20, 5, Vector3(0.0, 0.0, 0.0), 0.0, TAU, 1.0, gold)
		mb.add_ellipsoid("fabric", Vector3(0.01, 0.92, sz * 1.14) * s, Vector3(0.21, 0.24, 0.18) * s, leather, leather_hi, 14, 7)
	# Fur-trimmed mantle over the back of the shoulders + gold clasp.
	for fi in 7:
		var ft := float(fi) / 6.0
		var fz := (-0.68 + ft * 1.36) * s
		var fx := (-0.20 - 0.10 * sin(ft * PI)) * s
		var fy := (1.925 + 0.045 * sin(ft * PI)) * s
		mb.add_ellipsoid("fabric", Vector3(fx, fy, fz), Vector3(0.205, 0.145, 0.185) * s, fur_a if fi % 2 == 0 else fur_b, fur_b if fi % 2 == 0 else fur_a, 12, 7)
	# Scarlet cloak draped over the outer shoulders with gold trim.
	for sz2: float in [-1.0, 1.0]:
		mb.add_ellipsoid("fabric", Vector3(-0.10, 1.68, sz2 * 0.82) * s, Vector3(0.33, 0.30, 0.24) * s, accent, accent_hi, 16, 8)
		mb.add_torus("gold", Vector3(-0.05, 1.45, sz2 * 0.92) * s, 0.24 * s, 0.020 * s, gold_d, 20, 5, Vector3(0.0, 0.0, 0.0), 0.0, TAU, 1.0, gold_l)

	# ================= GORGET / MAIL COLLAR =================
	mb.add_lathe("fabric", Vector3(0, 0, 0) * s, [Vector2(0.36, 1.86), Vector2(0.43, 1.95), Vector2(0.39, 2.06), Vector2(0.30, 2.13)], 22, accent_dark, true, false, Vector2(0.94, 1.0))
	mb.add_torus("gold", Vector3(0, 1.93, 0) * s, 0.395 * s, 0.024 * s, gold_d, 26, 6, Vector3(0.04, 0.0, 0.03), 0.0, TAU, 1.0, gold_l)
	mb.add_lathe("steel", Vector3(0, 0, 0) * s, [Vector2(0.285, 2.00), Vector2(0.265, 2.16), Vector2(0.250, 2.34), Vector2(0.255, 2.46)], 20, mail_d, true, false, Vector2(0.98, 1.0))
	# chainmail texture rings at the collar
	for ci in 3:
		mb.add_torus("steel", Vector3(0, (2.02 + float(ci) * 0.11) * s, 0) * s, 0.278 * s, 0.014 * s, mail_m, 22, 5, Vector3(0.0, 0.0, 0.0), 0.0, TAU, 1.0, mail_m.lightened(0.12))

	# ================= NECK + SCULPTED HEAD =================
	mb.add_lathe("figure", Vector3(0, 0, 0) * s, [Vector2(0.245, 1.95), Vector2(0.235, 2.12), Vector2(0.220, 2.30), Vector2(0.235, 2.44)], 20, skin_sh, true, false, Vector2(0.96, 0.98))
	# Skull / jaw lathe: adult proportions, face front ~x0.35, width ~0.61.
	mb.add_lathe("figure", Vector3(0, 0, 0) * s, [Vector2(0.055, 2.33), Vector2(0.155, 2.36), Vector2(0.238, 2.44), Vector2(0.290, 2.55), Vector2(0.318, 2.68), Vector2(0.336, 2.82), Vector2(0.345, 2.96), Vector2(0.338, 3.08), Vector2(0.312, 3.19), Vector2(0.252, 3.27), Vector2(0.148, 3.32), Vector2(0.020, 3.34)], 30, skin, true, false, Vector2(1.04, 0.88))
	# Squared jaw corners + chin.
	for szj in [-0.205, 0.205]:
		mb.add_ellipsoid("figure", Vector3(0.155, 2.47, szj) * s, Vector3(0.090, 0.100, 0.082) * s, skin_mid, skin, 12, 7)
	mb.add_ellipsoid("figure", Vector3(0.285, 2.405, 0) * s, Vector3(0.072, 0.075, 0.098) * s, skin_mid, skin, 14, 8)
	# Cheek planes + hollows under them (weathered, not smooth-toy).
	for szc in [-0.170, 0.170]:
		mb.add_ellipsoid("figure", Vector3(0.270, 2.725, szc) * s, Vector3(0.052, 0.078, 0.098) * s, skin, skin_hi, 14, 8)
		mb.add_ellipsoid("figure", Vector3(0.245, 2.585, szc * 1.08) * s, Vector3(0.040, 0.082, 0.070) * s, skin_sh, skin_mid, 12, 6)
	# Ears (mostly hidden under turban / mail).
	for sze in [-0.292, 0.292]:
		mb.add_ellipsoid("figure", Vector3(0.025, 2.80, sze) * s, Vector3(0.078, 0.140, 0.046) * s, skin_mid, skin, 10, 6)
	# Forehead / brow ridge.
	mb.add_ellipsoid("figure", Vector3(0.305, 2.895, 0) * s, Vector3(0.044, 0.052, 0.225) * s, skin_mid, skin, 16, 8)
	# Hooded deep-set eyes, muted sclera, dark irises, catchlights.
	for ezz in [-0.120, 0.120]:
		var esgn := signf(ezz)
		mb.add_ellipsoid("figure", Vector3(0.328, 2.840, ezz) * s, Vector3(0.030, 0.050, 0.090) * s, skin_sh, skin_mid, 14, 7)
		mb.add_ellipsoid("figure", Vector3(0.344, 2.838, ezz) * s, Vector3(0.018, 0.021, 0.050) * s, eye_white.darkened(0.18), eye_white.darkened(0.06), 12, 6)
		mb.add_ellipsoid("figure", Vector3(0.356, 2.836, ezz - esgn * 0.004) * s, Vector3(0.011, 0.018, 0.021) * s, iris, iris.lightened(0.10), 10, 6)
		mb.add_ellipsoid("figure", Vector3(0.364, 2.836, ezz - esgn * 0.004) * s, Vector3(0.007, 0.013, 0.011) * s, dark_ink, dark_ink, 8, 5)
		mb.add_ellipsoid("figure", Vector3(0.369, 2.845, ezz + 0.006) * s, Vector3(0.004, 0.005, 0.005) * s, Color(0.68, 0.64, 0.55), Color(0.72, 0.68, 0.58), 6, 4)
		# heavy hooded upper lid + lower lid
		mb.add_box_rot("figure", Vector3(0.349, 2.857, ezz) * s, Vector3(0.028, 0.020, 0.112) * s, skin_sh, Vector3(-esgn * 0.05, 0.0, 0.0), 1.04, 0.96)
		mb.add_box_rot("figure", Vector3(0.348, 2.815, ezz) * s, Vector3(0.022, 0.014, 0.100) * s, skin_mid, Vector3(-esgn * 0.03, 0.0, 0.0), 1.02, 0.96)
		# thick stern brows, inner ends slightly lowered (not cartoon V)
		mb.add_box_rot("figure", Vector3(0.353, 2.912, ezz * 1.06) * s, Vector3(0.030, 0.030, 0.152) * s, hair, Vector3(-esgn * 0.10, esgn * 0.04, 0.0), 1.05, 0.92)
		mb.add_box_rot("figure", Vector3(0.350, 2.895, ezz * 1.07) * s, Vector3(0.022, 0.014, 0.146) * s, hair.darkened(0.30), Vector3(-esgn * 0.10, esgn * 0.04, 0.0), 1.0, 0.94)
	# Strong straight/aquiline nose.
	mb.add_ellipsoid("figure", Vector3(0.348, 2.825, 0) * s, Vector3(0.042, 0.150, 0.042) * s, skin, skin_hi, 16, 8)
	mb.add_ellipsoid("figure", Vector3(0.380, 2.835, 0) * s, Vector3(0.019, 0.120, 0.021) * s, skin_hi, skin_hi.lightened(0.05), 10, 6)
	mb.add_ellipsoid("figure", Vector3(0.402, 2.700, 0) * s, Vector3(0.049, 0.040, 0.049) * s, skin, skin_hi, 14, 8)
	for szn in [-0.046, 0.046]:
		mb.add_ellipsoid("figure", Vector3(0.380, 2.682, szn) * s, Vector3(0.030, 0.027, 0.030) * s, skin_mid, skin, 10, 6)
		mb.add_ellipsoid("figure", Vector3(0.409, 2.668, szn * 0.62) * s, Vector3(0.015, 0.011, 0.019) * s, Color(0.13, 0.075, 0.05), Color(0.16, 0.09, 0.06), 8, 5)
	# Nasolabial creases.
	for szl in [-0.096, 0.096]:
		mb.add_box_rot("figure", Vector3(0.329, 2.628, szl) * s, Vector3(0.016, 0.105, 0.016) * s, skin_sh, Vector3(signf(szl) * 0.30, 0.0, 0.0), 1.0, 0.94)
	# Stern mouth (thin lips, straight mouth line, shadowed corners).
	mb.add_box_rot("figure", Vector3(0.326, 2.588, 0) * s, Vector3(0.023, 0.019, 0.130) * s, lip_u, Vector3.ZERO, 1.05, 0.95)
	mb.add_box_rot("figure", Vector3(0.320, 2.561, 0) * s, Vector3(0.027, 0.021, 0.116) * s, lip_l, Vector3.ZERO, 1.06, 0.96)
	mb.add_box_rot("figure", Vector3(0.334, 2.574, 0) * s, Vector3(0.011, 0.009, 0.142) * s, Color(0.14, 0.075, 0.065), Vector3.ZERO, 1.0, 0.96)
	for szm in [-0.072, 0.072]:
		mb.add_ellipsoid("figure", Vector3(0.323, 2.570, szm) * s, Vector3(0.020, 0.016, 0.022) * s, skin_sh, skin_sh, 8, 5)
	# Thick moustache sweeping around the mouth.
	for szq in [-0.070, 0.070]:
		var msq := signf(szq)
		mb.add_box_rot("figure", Vector3(0.331, 2.626, szq) * s, Vector3(0.036, 0.036, 0.125) * s, beard_col, Vector3(msq * 0.22, 0.0, msq * 0.08), 1.06, 0.94)
		mb.add_box_rot("figure", Vector3(0.306, 2.588, szq * 2.04) * s, Vector3(0.030, 0.032, 0.068) * s, beard_col.darkened(0.10), Vector3(msq * 0.42, 0.0, msq * 0.10), 1.03, 0.92)
	# Full groomed beard: jaw/chin mass, sideburns, long layered front strands.
	mb.add_ellipsoid("figure", Vector3(0.238, 2.300, 0) * s, Vector3(0.122, 0.190, 0.205) * s, beard_col, beard_col.lightened(0.06), 20, 10)
	for szb in [-0.232, 0.232]:
		mb.add_ellipsoid("figure", Vector3(0.125, 2.405, szb) * s, Vector3(0.118, 0.175, 0.075) * s, beard_col, beard_hi.darkened(0.20), 14, 8)
		mb.add_ellipsoid("figure", Vector3(0.085, 2.70, szb * 1.18) * s, Vector3(0.085, 0.165, 0.042) * s, beard_col, beard_col.lightened(0.08), 12, 7)
	mb.add_ellipsoid("figure", Vector3(0.302, 2.508, 0) * s, Vector3(0.026, 0.052, 0.062) * s, beard_col, beard_hi.darkened(0.15), 10, 6)
	mb.add_ellipsoid("figure", Vector3(0.212, 2.045, 0) * s, Vector3(0.098, 0.225, 0.150) * s, beard_col, beard_hi.darkened(0.35), 18, 9)
	mb.add_ellipsoid("figure", Vector3(0.198, 1.870, 0) * s, Vector3(0.062, 0.150, 0.092) * s, beard_dk, beard_col, 12, 7)
	for bi2 in 7:
		var bt2 := float(bi2) / 6.0
		var bz2 := -0.150 + bt2 * 0.300
		var blen := (0.185 + 0.075 * sin(bt2 * PI)) * s
		var bcol: Color = beard_col if bi2 % 2 == 0 else beard_hi.darkened(0.30)
		mb.add_ellipsoid("figure", Vector3(0.292 - absf(bt2 - 0.5) * 0.055, 2.185 + 0.020 * sin(bt2 * PI), bz2) * s, Vector3(0.034, blen, 0.040) * s, bcol, bcol.lightened(0.07), 12, 7)
		mb.add_ellipsoid("figure", Vector3(0.300 - absf(bt2 - 0.5) * 0.060, 2.315, bz2) * s, Vector3(0.026, blen * 0.62, 0.030) * s, bcol.lightened(0.04), bcol.lightened(0.10), 10, 6)
	if beard_col.r > 0.30:
		for gi in 4:
			mb.add_ellipsoid("figure", Vector3(0.312, (2.30 - float(gi % 2) * 0.10) * s, (-0.115 + float(gi) * 0.076) * s), Vector3(0.018, 0.115, 0.020) * s, grey_hair, grey_hair.lightened(0.08), 9, 5)

	# ================= HEADGEAR =================
	if hat == "helmet":
		# Pointed Mamluk steel helmet (khud) with gold inlay band, nasal bar,
		# mail aventail, wrapped cloth at the base and crimson plume.
		mb.add_lathe("figure", Vector3(0, 0, 0) * s, [Vector2(0.345, 2.98), Vector2(0.360, 3.10), Vector2(0.355, 3.24), Vector2(0.330, 3.38)], 24, mail_d, true, false, Vector2(1.02, 0.93))
		mb.add_lathe("steel", Vector3(0, 0, 0) * s, [Vector2(0.365, 3.04), Vector2(0.378, 3.18), Vector2(0.362, 3.34), Vector2(0.322, 3.50), Vector2(0.252, 3.65), Vector2(0.155, 3.78), Vector2(0.060, 3.88), Vector2(0.016, 3.945)], 28, steel_m, true, false, Vector2(1.03, 0.93))
		# engraved gold brow band, seam ridge and top boss
		mb.add_torus("gold", Vector3(0.0, 3.095, 0.0) * s, 0.362 * s, 0.024 * s, gold_d, 28, 7, Vector3(0.03, 0.0, 0.03), 0.0, TAU, 1.0, gold_l)
		mb.add_box_rot("gold", Vector3(0.02, 3.56, 0.0) * s, Vector3(0.028, 0.42, 0.040) * s, gold_d, Vector3(0.0, 0.0, -0.10), 1.06, 0.92)
		mb.add_ellipsoid("gold", Vector3(0.335, 3.095, 0.0) * s, Vector3(0.050, 0.082, 0.120) * s, gold, gold_l, 16, 8)
		mb.add_ellipsoid("glaze", Vector3(0.375, 3.095, 0.0) * s, Vector3(0.034, 0.055, 0.068) * s, teal, teal_hi, 14, 7)
		# sliding nasal bar
		mb.add_box_rot("steel", Vector3(0.395, 2.905, 0.0) * s, Vector3(0.026, 0.330, 0.042) * s, steel_l, Vector3(0.0, 0.0, -0.045), 1.08, 0.95)
		mb.add_ellipsoid("gold", Vector3(0.410, 2.750, 0.0) * s, Vector3(0.030, 0.036, 0.038) * s, gold, gold_l, 10, 5)
		# mail aventail wrapping the sides and back of the neck
		for sza in [-0.300, 0.300]:
			mb.add_ellipsoid("steel", Vector3(-0.025, 2.56, sza) * s, Vector3(0.185, 0.390, 0.060) * s, mail_d, mail_m, 14, 8)
			for mr in 4:
				mb.add_torus("steel", Vector3(-0.02, (2.32 + float(mr) * 0.15) * s, sza) * s, 0.150 * s, 0.015 * s, mail_m, 16, 5, Vector3(0.0, 0.0, 0.0), 0.0, TAU, 1.0, mail_m.lightened(0.10))
		# wrapped cloth bands around the helmet base
		mb.add_torus("fabric", Vector3(0.0, 3.04, 0.0) * s, 0.382 * s, 0.078 * s, accent_dark, 30, 9, Vector3(0.10, 0.0, 0.16), 0.0, TAU, 1.0, accent)
		mb.add_torus("fabric", Vector3(0.01, 3.155, 0.0) * s, 0.360 * s, 0.070 * s, brocade, 28, 8, Vector3(-0.10, 0.04, -0.10), 0.0, TAU, 1.0, brocade_hi)
		mb.add_torus("gold", Vector3(0.0, 3.055, 0.0) * s, 0.390 * s, 0.017 * s, gold_d, 30, 6, Vector3(0.10, 0.0, 0.16), 0.0, TAU, 1.0, gold_l)
		# top socket + smooth tapered crimson plume
		mb.add_cyl("gold", Vector3(0.0, 3.90, 0.0) * s, 0.052 * s, 0.030 * s, 0.13 * s, 12, gold, true)
		mb.add_ellipsoid("gold", Vector3(0.0, 4.04, 0.0) * s, Vector3(0.058, 0.050, 0.058) * s, gold_l, gold_l, 12, 6)
		mb.add_ellipsoid("glaze", Vector3(0.0, 4.10, 0.0) * s, Vector3(0.034, 0.038, 0.034) * s, teal, teal_hi, 10, 5)
		mb.add_ellipsoid("fabric", Vector3(-0.03, 4.27, 0.0) * s, Vector3(0.050, 0.160, 0.108) * s, accent, accent_hi, 14, 8)
		mb.add_ellipsoid("fabric", Vector3(-0.07, 4.44, 0.0) * s, Vector3(0.028, 0.115, 0.062) * s, accent_dark, accent, 12, 7)
	else:
		# Layered wrapped royal turban hugging the head (dark indigo / accent
		# cloth rolls, brocade top fold, gold-thread band with jewelled
		# cartouche, pearl studs and a slim aigrette).
		mb.add_lathe("fabric", Vector3(0, 0, 0) * s, [Vector2(0.325, 3.00), Vector2(0.400, 3.12), Vector2(0.425, 3.28), Vector2(0.408, 3.44), Vector2(0.345, 3.58), Vector2(0.230, 3.68), Vector2(0.085, 3.74), Vector2(0.020, 3.76)], 28, indigo, true, false, Vector2(1.0, 0.95))
		# overlapping wrapped rolls (tilted, layered, no cake discs)
		mb.add_torus("fabric", Vector3(0.005, 3.10, 0.0) * s, 0.378 * s, 0.092 * s, accent_dark, 34, 10, Vector3(0.14, 0.02, 0.18), 0.0, TAU, 1.0, accent)
		mb.add_torus("fabric", Vector3(0.012, 3.255, 0.0) * s, 0.360 * s, 0.084 * s, accent, 32, 9, Vector3(-0.16, -0.03, -0.12), 0.0, TAU, 1.0, accent_hi)
		mb.add_torus("fabric", Vector3(-0.006, 3.405, 0.0) * s, 0.305 * s, 0.078 * s, indigo_hi, 30, 9, Vector3(0.15, 0.04, 0.20), 0.0, TAU, 1.0, Color(0.20, 0.26, 0.40))
		mb.add_torus("fabric", Vector3(-0.010, 3.525, 0.0) * s, 0.235 * s, 0.070 * s, brocade, 28, 8, Vector3(-0.14, -0.05, -0.16), 0.0, TAU, 1.0, brocade_hi)
		mb.add_ellipsoid("fabric", Vector3(-0.020, 3.605, 0.0) * s, Vector3(0.150, 0.075, 0.135) * s, accent_dark, accent, 16, 8)
		# thin gold thread lines on the cloth rolls
		mb.add_torus("gold", Vector3(0.006, 3.245, 0.0) * s, 0.365 * s, 0.014 * s, gold_d, 32, 5, Vector3(-0.16, -0.03, -0.12), 0.0, TAU, 1.0, gold)
		mb.add_torus("gold", Vector3(0.0, 3.055, 0.0) * s, 0.398 * s, 0.023 * s, gold_d, 34, 7, Vector3(0.10, 0.0, 0.12), 0.0, TAU, 1.0, gold_l)
		# jewelled front cartouche + pearl studs
		mb.add_ellipsoid("gold", Vector3(0.385, 3.095, 0.0) * s, Vector3(0.050, 0.105, 0.130) * s, gold, gold_l, 18, 9)
		mb.add_ellipsoid("glaze", Vector3(0.425, 3.095, 0.0) * s, Vector3(0.034, 0.062, 0.078) * s, teal, teal_hi, 14, 7)
		mb.add_ellipsoid("gold", Vector3(0.452, 3.095, 0.0) * s, Vector3(0.020, 0.028, 0.030) * s, gold_l, gold_l, 10, 5)
		for pz in [-0.165, 0.165]:
			mb.add_ellipsoid("fabric", Vector3(0.355, 3.075, pz) * s, Vector3(0.028, 0.030, 0.030) * s, cream, cream.lightened(0.10), 9, 5)
		# slim aigrette: gold holder + dark teal/indigo feathers
		mb.add_cyl("gold", Vector3(0.085, 3.64, 0.185) * s, 0.042 * s, 0.028 * s, 0.13 * s, 10, gold, true)
		mb.add_ellipsoid("gold", Vector3(0.085, 3.77, 0.185) * s, Vector3(0.048, 0.040, 0.048) * s, gold_l, gold_l, 10, 5)
		mb.add_ellipsoid("fabric", Vector3(0.045, 3.95, 0.185) * s, Vector3(0.040, 0.190, 0.075) * s, Color(0.06, 0.13, 0.14), Color(0.16, 0.32, 0.30), 12, 8)
		mb.add_ellipsoid("fabric", Vector3(-0.015, 4.00, 0.115) * s, Vector3(0.030, 0.155, 0.050) * s, Color(0.09, 0.17, 0.17), Color(0.24, 0.42, 0.39), 10, 6)
		mb.add_ellipsoid("fabric", Vector3(-0.015, 3.98, 0.255) * s, Vector3(0.030, 0.145, 0.048) * s, Color(0.09, 0.17, 0.17), Color(0.24, 0.42, 0.39), 10, 6)
		mb.add_ellipsoid("glaze", Vector3(0.085, 3.80, 0.185) * s, Vector3(0.026, 0.030, 0.026) * s, teal, teal_hi, 8, 5)
