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
	# Original royal Mamluk/Persian commander bust (Art Pass 6): chest-up
	# heroic sculpture with realistic proportions, sculpted stern face, full
	# beard, wrapped turban or pointed helmet with metal/jewel detail,
	# lamellar cuirass, layered pauldrons, fur-trimmed cloak and ornate sword
	# hilt. Faces +X; framed tight by the portrait camera (chest .. plume).
	var s := scale
	var crimson_dk := Color(0.30, 0.055, 0.065)
	var accent_dark := Color(accent.r * 0.50, accent.g * 0.46, accent.b * 0.48)
	var accent_hi := Color(minf(1.0, accent.r * 1.28 + 0.05), minf(1.0, accent.g * 1.22 + 0.04), minf(1.0, accent.b * 1.20 + 0.04))
	var cream := Color(0.55, 0.49, 0.39)
	var cream_hi := Color(0.66, 0.59, 0.46)
	var brocade := Color(0.50, 0.41, 0.23)
	var brocade_hi := Color(0.66, 0.54, 0.30)
	var linen := Color(0.58, 0.53, 0.45)
	var gold := Color(0.72, 0.55, 0.26)
	var gold_d := Color(0.46, 0.33, 0.15)
	var gold_l := Color(0.86, 0.73, 0.42)
	var steel_d := Color(0.34, 0.36, 0.39)
	var steel_m := Color(0.47, 0.50, 0.53)
	var steel_l := Color(0.61, 0.63, 0.66)
	var teal := Color(0.10, 0.50, 0.50)
	var teal_hi := Color(0.24, 0.72, 0.68)
	var fur_a := Color(0.34, 0.27, 0.20)
	var fur_b := Color(0.45, 0.36, 0.27)
	var skin_sh := Color(skin.r * 0.66, skin.g * 0.60, skin.b * 0.55)
	var skin_mid := Color(skin.r * 0.84, skin.g * 0.79, skin.b * 0.74)
	var skin_hi := Color(minf(1.0, skin.r * 1.10), minf(1.0, skin.g * 1.07), minf(1.0, skin.b * 1.03))
	var beard_hi := Color(minf(1.0, beard_col.r * 1.65 + 0.06), minf(1.0, beard_col.g * 1.60 + 0.05), minf(1.0, beard_col.b * 1.55 + 0.04))
	var beard_dk := Color(beard_col.r * 0.66, beard_col.g * 0.62, beard_col.b * 0.60)
	var grey_hair := Color(0.62, 0.60, 0.57)
	var lip_u := Color(0.34, 0.17, 0.14)
	var lip_l := Color(0.47, 0.26, 0.21)
	var eye_white := Color(0.60, 0.56, 0.48)
	var iris := Color(0.15, 0.09, 0.055)
	var dark_ink := Color(0.045, 0.035, 0.03)

	# ================= TORSO / CLOAK =================
	# Deep draped cloak wrapping around the bust (elliptical, wider at sides).
	mb.add_lathe("fabric", Vector3(0, 0, 0) * s, [Vector2(1.02, 0.0), Vector2(1.01, 0.14), Vector2(0.95, 0.38), Vector2(0.84, 0.70), Vector2(0.72, 1.02), Vector2(0.63, 1.28), Vector2(0.54, 1.44), Vector2(0.42, 1.50)], 26, accent_dark, true, false, Vector2(0.60, 1.0))
	# Cloak shoulder mantle + gold embroidery trim.
	mb.add_lathe("fabric", Vector3(0, 0, 0) * s, [Vector2(0.60, 1.16), Vector2(0.69, 1.27), Vector2(0.66, 1.40), Vector2(0.52, 1.49), Vector2(0.40, 1.53)], 26, accent, true, false, Vector2(0.64, 1.02))
	mb.add_lathe("gold", Vector3(0, 0, 0) * s, [Vector2(0.665, 1.235), Vector2(0.705, 1.265), Vector2(0.685, 1.295), Vector2(0.645, 1.275)], 26, gold_d, true, false, Vector2(0.645, 1.03))
	# Cloak side folds behind the arms for volume.
	for sz in [-0.66, 0.66]:
		mb.add_ellipsoid("fabric", Vector3(-0.16, 0.82, sz) * s, Vector3(0.24, 0.62, 0.20) * s, accent_dark, accent, 12, 8)
		mb.add_ellipsoid("fabric", Vector3(-0.26, 0.38, sz * 1.04) * s, Vector3(0.24, 0.34, 0.24) * s, accent_dark, accent_dark, 12, 7)
	# Fur-trimmed mantle across the back shoulders.
	for fi in 7:
		var ft := float(fi) / 6.0
		var fz := (-0.66 + ft * 1.32) * s
		var fx := (-0.20 - 0.10 * sin(ft * PI)) * s
		var fy := (1.50 + 0.04 * sin(ft * PI)) * s
		mb.add_ellipsoid("fabric", Vector3(fx, fy, fz), Vector3(0.22, 0.17, 0.19) * s, fur_a if fi % 2 == 0 else fur_b, fur_b if fi % 2 == 0 else fur_a, 12, 7)

	# Lamellar cuirass (elliptical, sits proud of the cloak at the front).
	mb.add_lathe("steel", Vector3(0, 0, 0) * s, [Vector2(0.76, 0.28), Vector2(0.82, 0.48), Vector2(0.87, 0.76), Vector2(0.88, 1.04), Vector2(0.83, 1.24), Vector2(0.70, 1.40), Vector2(0.54, 1.48), Vector2(0.38, 1.52)], 26, steel_d, true, false, Vector2(0.68, 0.88))
	# Gold belt/hem bands on cuirass.
	mb.add_lathe("gold", Vector3(0, 0, 0) * s, [Vector2(0.845, 0.32), Vector2(0.875, 0.37), Vector2(0.885, 0.43), Vector2(0.855, 0.45)], 24, gold_d, true, false, Vector2(0.685, 0.888))
	mb.add_lathe("gold", Vector3(0, 0, 0) * s, [Vector2(0.855, 1.10), Vector2(0.845, 1.16), Vector2(0.80, 1.22)], 24, gold_d, true, false, Vector2(0.67, 0.875))
	# Overlapping lamellar plate rows across the front.
	var row_rr := [0.86, 0.885, 0.895, 0.885, 0.855, 0.80]
	for row in 6:
		var ry := (0.45 + float(row) * 0.142) * s
		var rr: float = float(row_rr[row])
		for col in 10:
			var ang := -1.10 + (float(col) / 9.0) * 2.20
			var px := cos(ang) * rr * 0.68 * s
			var pz := sin(ang) * rr * 0.88 * s
			var tone: int = (row * 3 + col) % 5
			var pcol: Color = steel_m if tone < 3 else (steel_d if tone == 3 else steel_l)
			mb.add_box("steel", Vector3(px, ry, pz), Vector3(0.060, 0.145, 0.200) * s, pcol, -ang, 1.06, 0.94)
			if (row * 2 + col) % 5 == 0:
				mb.add_ellipsoid("gold", Vector3(px * 1.075, ry + 0.058 * s, pz * 1.075), Vector3(0.016, 0.016, 0.020) * s, gold_d, gold, 6, 4)
		# thin gold lamellar row edge across the front
		for col2 in 7:
			var ea := -0.80 + (float(col2) / 6.0) * 1.60
			var ex := cos(ea) * (rr * 0.68 + 0.036) * s
			var ez := sin(ea) * (rr * 0.88 + 0.030) * s
			mb.add_box("gold", Vector3(ex, (ry + 0.075 * s), ez), Vector3(0.018, 0.022, 0.185) * s, gold_d, -ea, 1.04, 0.9)
	# Sun medallion at the chest with turquoise enamel heart.
	mb.add_ellipsoid("steel", Vector3(0.565, 1.24, 0) * s, Vector3(0.075, 0.20, 0.20) * s, steel_d, steel_l, 16, 8)
	mb.add_ellipsoid("gold", Vector3(0.600, 1.24, 0) * s, Vector3(0.055, 0.165, 0.165) * s, gold_d, gold_l, 16, 8)
	for sp in 8:
		var sa := TAU * float(sp) / 8.0 + PI / 8.0
		mb.add_ellipsoid("gold", Vector3(0.615, (1.24 + sin(sa) * 0.170) * s, cos(sa) * 0.170 * s), Vector3(0.024, 0.036, 0.036) * s, gold, gold_l, 8, 5)
	mb.add_ellipsoid("glaze", Vector3(0.650, 1.24, 0) * s, Vector3(0.045, 0.095, 0.095) * s, teal, teal_hi, 14, 7)
	mb.add_ellipsoid("gold", Vector3(0.685, 1.24, 0) * s, Vector3(0.028, 0.038, 0.038) * s, gold_l, gold_l, 8, 5)
	# Embroidered leather baldric from shoulder to waist with gold studs.
	for bi in 8:
		var bt := float(bi) / 7.0
		var bz := (-0.48 + bt * 0.96) * s
		var by := (1.36 - bt * 0.62) * s
		var bx := (sqrt(maxf(0.0, 1.0 - pow(bz / 0.82, 2.0))) * 0.60 + 0.03) * s
		mb.add_ellipsoid("fabric", Vector3(bx, by, bz), Vector3(0.055, 0.085, 0.090) * s, Color(0.26, 0.18, 0.11), Color(0.34, 0.24, 0.14), 10, 5)
		mb.add_ellipsoid("gold", Vector3(bx + 0.045, by, bz), Vector3(0.030, 0.034, 0.034) * s, gold_d, gold_l, 7, 4)

	# ================= PAULDRONS / ARMS =================
	for sz: float in [-0.78, 0.78]:
		var side_sign: float = signf(sz)
		# Layered steel pauldron with gold rim and crest.
		mb.add_ellipsoid("steel", Vector3(0.02, 1.43, sz) * s, Vector3(0.38, 0.19, 0.32) * s, steel_m, steel_l, 18, 9)
		mb.add_ellipsoid("steel", Vector3(0.04, 1.31, sz * 1.04) * s, Vector3(0.33, 0.13, 0.29) * s, steel_d, steel_m, 16, 8)
		mb.add_torus("gold", Vector3(0.02, 1.36, sz) * s, 0.27 * s, 0.036 * s, gold_d, 22, 7, Vector3(0.0, 0.0, 0.0), 0.0, TAU, 1.0, gold_l)
		mb.add_torus("steel", Vector3(0.02, 1.50, sz) * s, 0.19 * s, 0.032 * s, steel_m, 20, 6, Vector3(0.0, 0.0, 0.0), 0.0, TAU, 1.0, steel_l)
		mb.add_ellipsoid("gold", Vector3(0.02, 1.66, sz) * s, Vector3(0.10, 0.085, 0.10) * s, gold, gold_l, 12, 6)
		mb.add_ellipsoid("glaze", Vector3(0.02, 1.735, sz) * s, Vector3(0.045, 0.04, 0.045) * s, teal, teal_hi, 10, 5)
		# Mail / lamellar sleeve below the pauldron with gold bands and tassels.
		mb.add_ellipsoid("steel", Vector3(0.03, 1.08, sz * 1.05) * s, Vector3(0.27, 0.36, 0.225) * s, steel_d, steel_m, 16, 9)
		mb.add_torus("gold", Vector3(0.03, 0.98, sz * 1.05) * s, 0.195 * s, 0.030 * s, gold_d, 18, 6, Vector3(0.0, 0.0, 0.0), 0.0, TAU, 1.0, gold_l)
		mb.add_ellipsoid("fabric", Vector3(0.03, 0.72, sz * 1.05) * s, Vector3(0.22, 0.26, 0.19) * s, Color(0.24, 0.17, 0.11), Color(0.32, 0.23, 0.15), 14, 7)
		for ti in 3:
			var tz: float = (sz * 1.05 + (-0.10 + float(ti) * 0.10)) * s
			mb.add_ellipsoid("gold", Vector3(0.19, 0.56, tz), Vector3(0.035, 0.13, 0.035) * s, gold_d, gold_l, 7, 4)

	# ================= GORGET / COLLAR =================
	mb.add_lathe("fabric", Vector3(0, 0, 0) * s, [Vector2(0.36, 1.42), Vector2(0.32, 1.56), Vector2(0.27, 1.64), Vector2(0.24, 1.68)], 22, linen, true, false, Vector2(0.94, 1.0))
	mb.add_lathe("steel", Vector3(0, 0, 0) * s, [Vector2(0.325, 1.50), Vector2(0.305, 1.60), Vector2(0.275, 1.67)], 22, steel_d, true, false, Vector2(0.98, 1.0))
	mb.add_torus("gold", Vector3(0, 0, 0) * s, 0.285 * s, 0.032 * s, gold_d, 24, 7, Vector3(0.0, 0.0, 0.0), 0.0, TAU, 1.0, gold_l)
	mb.add_ellipsoid("gold", Vector3(0.30, 1.60, 0) * s, Vector3(0.05, 0.095, 0.085) * s, gold, gold_l, 12, 6)
	mb.add_ellipsoid("glaze", Vector3(0.335, 1.60, 0) * s, Vector3(0.045, 0.060, 0.055) * s, teal, teal_hi, 10, 5)

	# ================= NECK + SCULPTED HEAD =================
	mb.add_lathe("figure", Vector3(0, 0, 0) * s, [Vector2(0.225, 1.40), Vector2(0.215, 1.58), Vector2(0.205, 1.76), Vector2(0.215, 1.90)], 18, skin_sh, true, false, Vector2(0.92, 0.95))
	# Skull / jaw mass (smooth high-segment lathe profile).
	mb.add_lathe("figure", Vector3(0, 0, 0) * s, [Vector2(0.10, 1.78), Vector2(0.22, 1.82), Vector2(0.30, 1.90), Vector2(0.345, 2.00), Vector2(0.375, 2.12), Vector2(0.395, 2.26), Vector2(0.40, 2.42), Vector2(0.385, 2.56), Vector2(0.34, 2.68), Vector2(0.25, 2.78), Vector2(0.12, 2.84), Vector2(0.03, 2.86)], 28, skin, true, false, Vector2(0.93, 0.84))
	# Forehead / brow ridge.
	mb.add_ellipsoid("figure", Vector3(0.315, 2.46, 0) * s, Vector3(0.075, 0.135, 0.365) * s, skin, skin_hi, 16, 8)
	# Ears (mostly tucked under headgear / beard).
	for sz in [-0.355, 0.355]:
		mb.add_ellipsoid("figure", Vector3(0.03, 2.26, sz) * s, Vector3(0.09, 0.15, 0.055) * s, skin_mid, skin, 10, 6)
	# Eye sockets, eyes, hooded lids, stern angled brows.
	for ez in [-0.150, 0.150]:
		var esgn := signf(ez)
		mb.add_ellipsoid("figure", Vector3(0.335, 2.358, ez) * s, Vector3(0.050, 0.072, 0.130) * s, skin_sh, skin_mid, 12, 7)
		mb.add_ellipsoid("figure", Vector3(0.366, 2.356, ez) * s, Vector3(0.026, 0.036, 0.096) * s, eye_white.darkened(0.16), eye_white.darkened(0.06), 12, 6)
		mb.add_ellipsoid("figure", Vector3(0.386, 2.353, ez - esgn * 0.006) * s, Vector3(0.018, 0.033, 0.046) * s, iris, iris.lightened(0.08), 10, 6)
		mb.add_ellipsoid("figure", Vector3(0.399, 2.353, ez - esgn * 0.006) * s, Vector3(0.011, 0.022, 0.024) * s, dark_ink, dark_ink, 8, 5)
		mb.add_ellipsoid("figure", Vector3(0.404, 2.366, ez + 0.006) * s, Vector3(0.006, 0.006, 0.007) * s, Color(0.74, 0.70, 0.60), Color(0.80, 0.76, 0.66), 6, 4)
		# Heavy upper eyelid hood + lower lid (stern, slightly hooded).
		mb.add_box_rot("figure", Vector3(0.376, 2.381, ez) * s, Vector3(0.050, 0.036, 0.160) * s, skin_sh, Vector3(-esgn * 0.16, 0.0, 0.0), 1.04, 0.96)
		mb.add_box_rot("figure", Vector3(0.378, 2.330, ez) * s, Vector3(0.040, 0.022, 0.140) * s, skin_mid, Vector3(-esgn * 0.08, 0.0, 0.0), 1.02, 0.96)
		# Thick low stern eyebrow, inner end lowered (frown), dark hair.
		var brow_c: Color = beard_col if beard_col.r < 0.30 else grey_hair.darkened(0.30)
		mb.add_box_rot("figure", Vector3(0.388, 2.418, ez * 1.04) * s, Vector3(0.070, 0.052, 0.270) * s, brow_c, Vector3(-esgn * 0.20, esgn * 0.10, 0.0), 1.06, 0.92)
		mb.add_box_rot("figure", Vector3(0.384, 2.392, ez * 1.00) * s, Vector3(0.050, 0.020, 0.20) * s, brow_c.darkened(0.30), Vector3(-esgn * 0.18, esgn * 0.10, 0.0), 1.0, 0.94)
	# Cheekbones + under-cheek planes (flatter, sculpted into the face).
	for sz in [-0.20, 0.20]:
		mb.add_ellipsoid("figure", Vector3(0.268, 2.205, sz) * s, Vector3(0.060, 0.115, 0.160) * s, skin, skin, 14, 8)
		mb.add_ellipsoid("figure", Vector3(0.262, 2.075, sz * 1.02) * s, Vector3(0.050, 0.110, 0.110) * s, skin_mid, skin_mid, 12, 7)
	# Strong aquiline nose: bridge, ridge highlight, tip, alar wings, nostrils.
	mb.add_ellipsoid("figure", Vector3(0.378, 2.320, 0) * s, Vector3(0.052, 0.160, 0.056) * s, skin, skin_hi, 14, 8)
	mb.add_ellipsoid("figure", Vector3(0.412, 2.335, 0) * s, Vector3(0.024, 0.130, 0.028) * s, skin_hi, skin_hi.lightened(0.04), 10, 6)
	mb.add_ellipsoid("figure", Vector3(0.420, 2.205, 0) * s, Vector3(0.062, 0.060, 0.068) * s, skin, skin_hi, 14, 8)
	for sz in [-0.066, 0.066]:
		mb.add_ellipsoid("figure", Vector3(0.392, 2.172, sz) * s, Vector3(0.040, 0.042, 0.044) * s, skin_mid, skin, 10, 6)
		mb.add_ellipsoid("figure", Vector3(0.424, 2.152, sz * 0.56) * s, Vector3(0.022, 0.017, 0.028) * s, Color(0.15, 0.09, 0.07), Color(0.18, 0.11, 0.08), 8, 5)
	# Nasolabial creases (age / sternness).
	for sz in [-0.105, 0.105]:
		mb.add_box_rot("figure", Vector3(0.362, 2.090, sz) * s, Vector3(0.030, 0.185, 0.024) * s, skin_sh, Vector3(signf(sz) * -0.34, 0.0, 0.0), 1.0, 0.94)
	# Stern mouth, lips, corners, dark mouth line.
	mb.add_box_rot("figure", Vector3(0.356, 2.030, 0) * s, Vector3(0.050, 0.032, 0.215) * s, lip_u, Vector3(0.0, 0.0, 0.0), 1.06, 0.95)
	mb.add_box_rot("figure", Vector3(0.368, 1.996, 0) * s, Vector3(0.055, 0.038, 0.180) * s, lip_l, Vector3(0.0, 0.0, 0.0), 1.08, 0.96)
	mb.add_box_rot("figure", Vector3(0.381, 2.014, 0) * s, Vector3(0.024, 0.014, 0.225) * s, Color(0.13, 0.065, 0.055), Vector3(0.0, 0.0, 0.0), 1.0, 0.95)
	for sz in [-0.100, 0.100]:
		mb.add_ellipsoid("figure", Vector3(0.362, 2.006, sz) * s, Vector3(0.030, 0.026, 0.032) * s, skin_sh, skin_sh, 8, 5)
	# Thick moustache sweeping down around the mouth.
	for sz in [-0.112, 0.112]:
		var ms := signf(sz)
		var mcol := beard_col if beard_col.r < 0.30 else grey_hair.darkened(0.22)
		mb.add_box_rot("figure", Vector3(0.380, 2.078, sz) * s, Vector3(0.062, 0.064, 0.245) * s, mcol, Vector3(ms * 0.20, ms * 0.08, 0.0), 1.08, 0.94)
		mb.add_box_rot("figure", Vector3(0.362, 2.052, sz * 2.02) * s, Vector3(0.050, 0.046, 0.090) * s, mcol.darkened(0.12), Vector3(ms * 0.42, ms * 0.12, 0.0), 1.04, 0.92)
	# Full sculpted beard: jaw mass, chin, layered strands, sideburns.
	mb.add_lathe("figure", Vector3(0, 0, 0) * s, [Vector2(0.16, 1.48), Vector2(0.27, 1.58), Vector2(0.35, 1.70), Vector2(0.39, 1.83), Vector2(0.41, 1.93), Vector2(0.415, 2.00)], 24, beard_col, true, false, Vector2(0.96, 0.88))
	mb.add_ellipsoid("figure", Vector3(0.315, 1.81, 0) * s, Vector3(0.125, 0.235, 0.285) * s, beard_col, beard_hi, 16, 9)
	for sz in [-0.31, 0.31]:
		mb.add_ellipsoid("figure", Vector3(0.13, 1.92, sz) * s, Vector3(0.215, 0.275, 0.165) * s, beard_col, beard_col.lightened(0.12), 14, 8)
		mb.add_box_rot("figure", Vector3(0.08, 2.16, sz * 1.08) * s, Vector3(0.170, 0.37, 0.080) * s, beard_col, Vector3(0.0, 0.0, 0.0), 1.08, 0.94)
	for bi in 8:
		var bt := float(bi) / 7.0
		var bz := (-0.255 + bt * 0.510) * s
		var blen := (0.42 - absf(bt - 0.5) * 0.16) * s
		var bcol: Color = beard_col if bi % 2 == 0 else beard_hi.darkened(0.22)
		mb.add_ellipsoid("figure", Vector3((0.315 - absf(bt - 0.5) * 0.05) * s, (1.79 - blen * 0.34) * s, bz), Vector3(0.095, blen * 0.58, 0.072) * s, bcol, bcol.lightened(0.08), 10, 7)
		mb.add_ellipsoid("figure", Vector3(0.355 * s, (1.86 - blen * 0.18) * s, bz * 0.90), Vector3(0.048, blen * 0.34, 0.040) * s, bcol.lightened(0.06), bcol.lightened(0.14), 8, 5)
	if beard_col.r > 0.30:
		for gi in 3:
			mb.add_ellipsoid("figure", Vector3((0.36 + float(gi) * 0.006) * s, (1.62 - float(gi % 2) * 0.08) * s, (-0.11 + float(gi) * 0.11) * s), Vector3(0.040, 0.24, 0.034) * s, grey_hair, grey_hair.lightened(0.10), 8, 5)

	# ================= HEADGEAR =================
	if hat == "helmet":
		# Pointed Mamluk steel helmet with gold inlay, turban wrap, nasal bar,
		# mail aventail, teal jewel, gold finial and tall crimson plume.
		mb.add_lathe("figure", Vector3(0, 0, 0) * s, [Vector2(0.36, 1.94), Vector2(0.38, 2.20), Vector2(0.37, 2.46), Vector2(0.34, 2.58)], 20, steel_d, true, false, Vector2(0.86, 0.92))
		mb.add_lathe("steel", Vector3(0, 0, 0) * s, [Vector2(0.415, 2.54), Vector2(0.445, 2.62), Vector2(0.430, 2.74), Vector2(0.380, 2.90), Vector2(0.290, 3.06), Vector2(0.170, 3.20), Vector2(0.060, 3.28), Vector2(0.022, 3.31)], 26, steel_m, true, false, Vector2(0.96, 0.92))
		# Gold ridge / brow band / jewel.
		mb.add_torus("gold", Vector3(0, 2.60, 0) * s, 0.405 * s, 0.040 * s, gold_d, 26, 7, Vector3(0.02, 0.0, 0.03), 0.0, TAU, 1.0, gold_l)
		mb.add_ellipsoid("gold", Vector3(0.400, 2.605, 0) * s, Vector3(0.065, 0.115, 0.200) * s, gold, gold_l, 14, 7)
		mb.add_ellipsoid("glaze", Vector3(0.455, 2.605, 0) * s, Vector3(0.045, 0.072, 0.085) * s, teal, teal_hi, 12, 6)
		mb.add_ellipsoid("gold", Vector3(0.490, 2.605, 0) * s, Vector3(0.022, 0.030, 0.030) * s, gold_l, gold_l, 8, 5)
		# Gold crown seam ridge over the dome.
		mb.add_box_rot("steel", Vector3(0.02, 2.92, 0) * s, Vector3(0.040, 0.50, 0.060) * s, steel_l, Vector3(0.0, 0.0, -0.18), 1.08, 0.94)
		# Nasal bar in front of the nose bridge.
		mb.add_box_rot("steel", Vector3(0.452, 2.40, 0) * s, Vector3(0.042, 0.30, 0.070) * s, steel_l, Vector3(0.0, 0.0, -0.05), 1.10, 0.96)
		mb.add_ellipsoid("gold", Vector3(0.468, 2.245, 0) * s, Vector3(0.036, 0.052, 0.056) * s, gold, gold_l, 10, 5)
		# Side mail aventail flaps.
		for sz in [-0.355, 0.355]:
			mb.add_ellipsoid("figure", Vector3(0.0, 2.08, sz) * s, Vector3(0.245, 0.42, 0.095) * s, steel_d, steel_m, 14, 8)
			for mr in 4:
				mb.add_torus("steel", Vector3(0.0, (1.82 + float(mr) * 0.15) * s, sz) * s, 0.19 * s, 0.030 * s, steel_m, 14, 5, Vector3(0.0, 0.0, 0.0), 0.0, TAU, 1.0, steel_l)
		# Turban cloth wrapped round the helmet base.
		mb.add_torus("fabric", Vector3(0.0, 2.68, 0.0) * s, 0.445 * s, 0.110 * s, accent, 30, 10, Vector3(0.08, 0.0, 0.10), 0.0, TAU, 1.0, accent_hi)
		mb.add_torus("fabric", Vector3(0.01, 2.80, 0.0) * s, 0.385 * s, 0.090 * s, cream, 28, 9, Vector3(-0.10, 0.04, -0.06), 0.0, TAU, 1.0, cream_hi)
		mb.add_torus("fabric", Vector3(-0.01, 2.90, 0.0) * s, 0.300 * s, 0.085 * s, accent_dark, 26, 8, Vector3(0.12, -0.04, 0.10), 0.0, TAU, 1.0, accent)
		# Finial + crimson plume.
		mb.add_cyl("gold", Vector3(0, 3.24, 0) * s, 0.060 * s, 0.022 * s, 0.16 * s, 12, gold, true)
		mb.add_ellipsoid("gold", Vector3(0, 3.42, 0) * s, Vector3(0.072, 0.080, 0.072) * s, gold, gold_l, 12, 6)
		mb.add_ellipsoid("glaze", Vector3(0, 3.50, 0) * s, Vector3(0.042, 0.046, 0.042) * s, teal, teal_hi, 10, 5)
		mb.add_ellipsoid("fabric", Vector3(-0.04, 3.60, 0.0) * s, Vector3(0.062, 0.21, 0.15) * s, accent, accent_hi, 12, 8)
		mb.add_ellipsoid("fabric", Vector3(-0.10, 3.54, 0.10) * s, Vector3(0.042, 0.16, 0.070) * s, accent_dark, accent, 10, 6)
		mb.add_ellipsoid("fabric", Vector3(-0.10, 3.54, -0.10) * s, Vector3(0.042, 0.16, 0.070) * s, accent_dark, accent, 10, 6)
	else:
		# Layered wrapped royal turban: tilted cloth rolls (not stacked discs),
		# gold band, jewelled front cartouche, pearl studs and tall aigrette.
		mb.add_lathe("fabric", Vector3(0, 0, 0) * s, [Vector2(0.40, 2.56), Vector2(0.40, 2.66), Vector2(0.34, 2.74), Vector2(0.24, 2.80)], 24, brocade, true, false, Vector2(0.95, 0.90))
		mb.add_torus("fabric", Vector3(0.01, 2.655, 0.0) * s, 0.405 * s, 0.108 * s, accent_dark, 32, 10, Vector3(0.30, 0.08, 0.20), 0.0, TAU, 1.0, accent)
		mb.add_torus("fabric", Vector3(0.02, 2.785, 0.0) * s, 0.345 * s, 0.098 * s, brocade, 30, 9, Vector3(-0.28, -0.10, -0.18), 0.0, TAU, 1.0, brocade_hi)
		mb.add_torus("fabric", Vector3(-0.02, 2.895, 0.0) * s, 0.265 * s, 0.086 * s, accent, 28, 8, Vector3(0.28, 0.12, 0.24), 0.0, TAU, 1.0, accent_hi)
		mb.add_torus("gold", Vector3(0.02, 2.79, 0.0) * s, 0.352 * s, 0.020 * s, gold_d, 30, 6, Vector3(-0.28, -0.10, -0.18), 0.0, TAU, 1.0, gold)
		mb.add_ellipsoid("fabric", Vector3(-0.01, 2.975, 0.0) * s, Vector3(0.140, 0.072, 0.125) * s, accent_dark, accent, 16, 8)
		mb.add_torus("gold", Vector3(0.0, 2.60, 0.0) * s, 0.405 * s, 0.034 * s, gold, 32, 8, Vector3(0.03, 0.0, 0.04), 0.0, TAU, 1.0, gold_l)
		# Front jewelled cartouche.
		mb.add_ellipsoid("gold", Vector3(0.415, 2.655, 0.0) * s, Vector3(0.060, 0.125, 0.155) * s, gold, gold_l, 16, 8)
		mb.add_ellipsoid("glaze", Vector3(0.462, 2.655, 0.0) * s, Vector3(0.045, 0.082, 0.098) * s, teal, teal_hi, 14, 7)
		mb.add_ellipsoid("gold", Vector3(0.500, 2.655, 0.0) * s, Vector3(0.028, 0.038, 0.038) * s, gold_l, gold_l, 10, 5)
		for pz in [-0.155, 0.155]:
			mb.add_ellipsoid("fabric", Vector3(0.365, 2.64, pz) * s, Vector3(0.036, 0.040, 0.040) * s, cream_hi, cream_hi, 8, 5)
		# Aigrette: gold holder + swept dark teal feathers with pale tips.
		mb.add_cyl("gold", Vector3(0.14, 2.96, 0.17) * s, 0.052 * s, 0.036 * s, 0.16 * s, 10, gold, true)
		mb.add_ellipsoid("gold", Vector3(0.14, 3.11, 0.17) * s, Vector3(0.058, 0.048, 0.058) * s, gold_l, gold_l, 10, 5)
		mb.add_ellipsoid("fabric", Vector3(0.03, 3.31, 0.17) * s, Vector3(0.052, 0.32, 0.110) * s, Color(0.08, 0.14, 0.15), Color(0.22, 0.44, 0.42), 12, 9)
		mb.add_ellipsoid("fabric", Vector3(-0.06, 3.38, 0.07) * s, Vector3(0.038, 0.25, 0.068) * s, Color(0.12, 0.21, 0.21), Color(0.34, 0.58, 0.54), 10, 7)
		mb.add_ellipsoid("fabric", Vector3(-0.06, 3.36, 0.27) * s, Vector3(0.038, 0.23, 0.062) * s, Color(0.12, 0.21, 0.21), Color(0.34, 0.58, 0.54), 10, 7)
		for fb in 5:
			var fy2: float = (3.10 + float(fb) * 0.085) * s
			for fside in [-1.0, 1.0]:
				var fz2: float = (0.17 + fside * (0.055 + float(fb) * 0.011)) * s
				mb.add_ellipsoid("fabric", Vector3((0.04 - float(fb) * 0.016) * s, fy2, fz2), Vector3(0.021, 0.075, 0.028) * s, Color(0.18, 0.30, 0.30), Color(0.36, 0.58, 0.55), 8, 5)
		mb.add_ellipsoid("glaze", Vector3(0.14, 3.15, 0.17) * s, Vector3(0.040, 0.044, 0.040) * s, teal, teal_hi, 10, 5)

	# ================= SWORD HILT + CHAIN OF OFFICE =================
	mb.add_ellipsoid("gold", Vector3(0.28, 0.74, 0.60) * s, Vector3(0.15, 0.085, 0.28) * s, gold, gold_l, 14, 7)
	mb.add_box_rot("leather", Vector3(0.31, 0.90, 0.66) * s, Vector3(0.10, 0.32, 0.10) * s, Color(0.24, 0.15, 0.09), Vector3(0.30, 0.0, 0.24), 1.10, 0.95)
	mb.add_ellipsoid("gold", Vector3(0.24, 1.06, 0.74) * s, Vector3(0.095, 0.105, 0.095) * s, gold, gold_l, 12, 7)
	mb.add_ellipsoid("glaze", Vector3(0.275, 1.06, 0.76) * s, Vector3(0.045, 0.055, 0.045) * s, teal, teal_hi, 10, 5)
	for ci in 9:
		var ca := -0.40 + float(ci) * 0.10
		mb.add_ellipsoid("gold", Vector3((0.555 - absf(ca) * 0.05) * s, (1.10 - cos(ca * 2.0) * 0.08) * s, sin(ca) * 0.44 * s), Vector3(0.034, 0.038, 0.034) * s, gold_d, gold_l, 8, 5)


