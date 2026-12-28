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
	# Royal 3D commander bust (Art Pass 5): heroic realistic proportions with a
	# large stern sculpted face, broad lamellar-armoured shoulders, draped cloak
	# with gold trim, tall jewelled turban / pointed helmet, curved shamshir
	# hilt and marble pedestal with turquoise glazed inlay.
	var s := scale
	var skin_sh := Color(skin.r * 0.74, skin.g * 0.68, skin.b * 0.64)
	var skin_hi := Color(minf(1.0, skin.r * 1.10), minf(1.0, skin.g * 1.08), minf(1.0, skin.b * 1.06))
	var accent_dark := Color(accent.r * 0.60, accent.g * 0.60, accent.b * 0.60)
	var cream := Color(0.97, 0.91, 0.79)
	var teal_jewel := Color(0.10, 0.86, 0.80)
	var wrap2 := Color(accent.r * 0.55 + cream.r * 0.45, accent.g * 0.55 + cream.g * 0.45, accent.b * 0.55 + cream.b * 0.45)
	# --- Pedestal ---
	mb.add_lathe("surface", Vector3(0, 0, 0), [Vector2(1.02 * s, 0.0), Vector2(0.98 * s, 0.10 * s), Vector2(0.88 * s, 0.18 * s), Vector2(0.82 * s, 0.30 * s), Vector2(0.76 * s, 0.38 * s)], 16, Color(0.80, 0.72, 0.58), true, true)
	mb.add_cyl("glaze", Vector3(0, 0.14 * s, 0), 0.91 * s, 0.88 * s, 0.09 * s, 16, TURQ_LIGHT, false)
	mb.add_cyl("gold", Vector3(0, 0.32 * s, 0), 0.78 * s, 0.78 * s, 0.055 * s, 16, GOLD, false)
	mb.add_cyl("gold", Vector3(0, 0.38 * s, 0), 0.77 * s, 0.73 * s, 0.065 * s, 16, GOLD_DEEP, false)
	# --- Draped royal cloak (behind -X) + gold edging ---
	mb.add_lathe("fabric", Vector3(-0.06 * s, 0.46 * s, 0), [Vector2(0.76 * s, 0.0), Vector2(0.74 * s, 0.18 * s), Vector2(0.62 * s, 0.44 * s), Vector2(0.44 * s, 0.64 * s)], 16, accent_dark, true, true)
	mb.add_box("fabric", Vector3(-0.40 * s, 1.02 * s, 0), Vector3(0.12 * s, 1.12 * s, 1.00 * s), accent, 0.0, 1.0, 1.0)
	mb.add_box("fabric", Vector3(-0.47 * s, 0.84 * s, 0.34 * s), Vector3(0.08 * s, 0.84 * s, 0.34 * s), accent_dark, 0.0, 1.0, 1.0)
	mb.add_box("fabric", Vector3(-0.47 * s, 0.84 * s, -0.34 * s), Vector3(0.08 * s, 0.84 * s, 0.34 * s), accent_dark, 0.0, 1.0, 1.0)
	mb.add_box("gold", Vector3(-0.475 * s, 1.50 * s, 0), Vector3(0.04 * s, 0.08 * s, 1.02 * s), GOLD)
	# --- Ornate lamellar cuirass ---
	mb.add_lathe("figure", Vector3(0, 0.48 * s, 0), [Vector2(0.58 * s, 0.0), Vector2(0.66 * s, 0.18 * s), Vector2(0.70 * s, 0.46 * s), Vector2(0.66 * s, 0.74 * s), Vector2(0.52 * s, 0.90 * s), Vector2(0.36 * s, 0.98 * s)], 18, STEEL_DARK, true)
	for row in 5:
		var ry := (0.62 + float(row) * 0.10) * s
		var row_r := (0.64 + 0.065 * sin(float(row) / 4.0 * PI)) * s
		for col in 9:
			var ang := -1.22 + (float(col) / 8.0) * 2.44
			var px := cos(ang) * row_r
			var pz := sin(ang) * row_r
			var pcol := Color(0.76, 0.82, 0.88) if (row + col) % 2 == 0 else STEEL
			mb.add_box("figure", Vector3(px, ry, pz), Vector3(0.08 * s, 0.105 * s, 0.17 * s), pcol, -ang + PI * 0.5, 1.0, 1.0)
			mb.add_box("gold", Vector3(px * 1.04, ry + 0.05 * s, pz * 1.04), Vector3(0.03 * s, 0.025 * s, 0.09 * s), GOLD_DEEP, -ang + PI * 0.5, 1.0, 1.0)
	mb.add_cyl("gold", Vector3(0, 1.14 * s, 0), 0.66 * s, 0.60 * s, 0.075 * s, 18, GOLD, false)
	mb.add_cyl("gold", Vector3(0, 0.50 * s, 0), 0.63 * s, 0.65 * s, 0.065 * s, 18, GOLD_DEEP, false)
	# central sun medallion
	mb.add_dome("gold", Vector3(0.585 * s, 1.24 * s, 0), 0.18 * s, 0.08 * s, GOLD, 10, false)
	mb.add_dome("glaze", Vector3(0.64 * s, 1.24 * s, 0), 0.105 * s, 0.055 * s, TURQ_LIGHT, 8, false)
	mb.add_cyl("gold", Vector3(0.67 * s, 1.24 * s, 0), 0.05 * s, 0.02 * s, 0.04 * s, 6, GOLD, false)
	# --- Layered pauldrons + armoured sleeves with tassels ---
	for sz in [-0.60, 0.60]:
		mb.add_dome("figure", Vector3(0.0, 1.42 * s, sz * s), 0.35 * s, 0.32 * s, STEEL, 12, false)
		mb.add_dome("gold", Vector3(0.0, 1.62 * s, sz * s), 0.155 * s, 0.13 * s, GOLD, 9, false)
		mb.add_cyl("gold", Vector3(0.0, 1.41 * s, sz * s), 0.365 * s, 0.365 * s, 0.045 * s, 12, GOLD, false)
		mb.add_dome("figure", Vector3(0.02 * s, 1.26 * s, sz * 1.12 * s), 0.27 * s, 0.23 * s, STEEL_DARK, 10, false)
		mb.add_box("figure", Vector3(0.02 * s, 1.00 * s, sz * 1.08 * s), Vector3(0.32 * s, 0.44 * s, 0.27 * s), STEEL_DARK, 0.0, 1.0, 1.0)
		mb.add_box("gold", Vector3(0.04 * s, 0.80 * s, sz * 1.08 * s), Vector3(0.34 * s, 0.05 * s, 0.29 * s), GOLD)
		mb.add_box("figure", Vector3(0.04 * s, 0.68 * s, sz * 1.08 * s), Vector3(0.29 * s, 0.20 * s, 0.25 * s), LEATHER)
		mb.add_cyl("gold", Vector3(0.19 * s, 0.64 * s, sz * 1.08 * s), 0.025 * s, 0.045 * s, 0.18 * s, 6, GOLD, true)
	# --- Embroidered high collar / gorget with jewel ---
	mb.add_cyl("fabric", Vector3(0, 1.48 * s, 0), 0.36 * s, 0.30 * s, 0.18 * s, 16, cream, true)
	mb.add_cyl("glaze", Vector3(0, 1.54 * s, 0), 0.34 * s, 0.33 * s, 0.065 * s, 16, TURQ_LIGHT, false)
	mb.add_cyl("gold", Vector3(0, 1.63 * s, 0), 0.31 * s, 0.275 * s, 0.065 * s, 16, GOLD, false)
	mb.add_cyl("gold", Vector3(0.33 * s, 1.58 * s, 0), 0.085 * s, 0.085 * s, 0.035 * s, 8, GOLD, false)
	mb.add_dome("emissive", Vector3(0.325 * s, 1.58 * s, 0), 0.075 * s, 0.05 * s, teal_jewel, 8, false)
	# --- Neck + LARGE sculpted head (y 1.82 .. 2.82, width 0.68) ---
	mb.add_cyl("figure", Vector3(0, 1.58 * s, 0), 0.185 * s, 0.17 * s, 0.30 * s, 16, skin_sh, false)
	mb.add_lathe("figure", Vector3(0, 1.82 * s, 0), [Vector2(0.16 * s, 0.0), Vector2(0.28 * s, 0.08 * s), Vector2(0.35 * s, 0.24 * s), Vector2(0.37 * s, 0.45 * s), Vector2(0.36 * s, 0.65 * s), Vector2(0.29 * s, 0.85 * s), Vector2(0.16 * s, 0.97 * s), Vector2(0.03 * s, 1.01 * s)], 22, skin, true)
	# ears
	for sz in [-0.335, 0.335]:
		mb.add_dome("figure", Vector3(0.0, 2.28 * s, sz * s), 0.085 * s, 0.15 * s, skin_sh, 8, false)
	# cheekbones & temples
	for sz in [-0.185, 0.185]:
		mb.add_dome("figure", Vector3(0.255 * s, 2.26 * s, sz * s), 0.125 * s, 0.10 * s, skin, 10, false)
		mb.add_box("figure", Vector3(0.245 * s, 2.47 * s, sz * 1.02 * s), Vector3(0.08 * s, 0.075 * s, 0.17 * s), skin_sh, (-0.16 if sz > 0.0 else 0.16))
	# eyes: socket, eyeball, iris, pupil, upper lid, heavy angled eyebrow
	for ez in [0.145, -0.145]:
		mb.add_box("figure", Vector3(0.305 * s, 2.375 * s, ez * s), Vector3(0.05 * s, 0.085 * s, 0.165 * s), Color(0.42, 0.29, 0.21))
		# almond eye: off-white sclera, dark brown iris, black pupil, heavy lid
		mb.add_box("figure", Vector3(0.322 * s, 2.372 * s, ez * s), Vector3(0.022 * s, 0.042 * s, 0.115 * s), Color(0.82, 0.79, 0.72))
		mb.add_box("figure", Vector3(0.336 * s, 2.372 * s, (ez - 0.006) * s), Vector3(0.018 * s, 0.038 * s, 0.042 * s), Color(0.20, 0.12, 0.07))
		mb.add_box("figure", Vector3(0.346 * s, 2.372 * s, (ez - 0.006) * s), Vector3(0.012 * s, 0.026 * s, 0.020 * s), Color(0.02, 0.02, 0.02))
		# upper eyelid covering the top of the eye + lash line
		mb.add_box("figure", Vector3(0.332 * s, 2.398 * s, ez * s), Vector3(0.036 * s, 0.026 * s, 0.17 * s), skin_sh, (0.12 if ez > 0.0 else -0.12))
		mb.add_box("figure", Vector3(0.342 * s, 2.386 * s, ez * s), Vector3(0.024 * s, 0.010 * s, 0.145 * s), Color(0.10, 0.06, 0.04))
		# heavy stern eyebrow angled down toward the nose bridge
		mb.add_box("figure", Vector3(0.332 * s, 2.468 * s, ez * 1.03 * s), Vector3(0.075 * s, 0.055 * s, 0.24 * s), beard_col, (-0.20 if ez > 0.0 else 0.20))
		mb.add_box("figure", Vector3(0.330 * s, 2.505 * s, ez * 1.08 * s), Vector3(0.06 * s, 0.04 * s, 0.14 * s), Color(0.20, 0.14, 0.10), (-0.22 if ez > 0.0 else 0.22))
	# nose bridge, tip, nostrils
	mb.add_box("figure", Vector3(0.352 * s, 2.42 * s, 0), Vector3(0.08 * s, 0.20 * s, 0.07 * s), skin)
	mb.add_dome("figure", Vector3(0.398 * s, 2.31 * s, 0), 0.07 * s, 0.07 * s, skin, 10, false)
	for sz in [-0.072, 0.072]:
		mb.add_dome("figure", Vector3(0.385 * s, 2.27 * s, sz * s), 0.042 * s, 0.052 * s, skin_sh, 8, false)
	# mouth + lower lip
	mb.add_box("figure", Vector3(0.335 * s, 2.135 * s, 0), Vector3(0.055 * s, 0.045 * s, 0.22 * s), Color(0.42, 0.20, 0.17))
	mb.add_box("figure", Vector3(0.345 * s, 2.095 * s, 0), Vector3(0.06 * s, 0.042 * s, 0.18 * s), Color(0.60, 0.34, 0.28))
	# sweeping moustache
	for sz in [-0.115, 0.115]:
		mb.add_box("figure", Vector3(0.35 * s, 2.21 * s, sz * s), Vector3(0.07 * s, 0.06 * s, 0.23 * s), beard_col, (0.30 if sz > 0.0 else -0.30))
		mb.add_box("figure", Vector3(0.325 * s, 2.24 * s, sz * 1.28 * s), Vector3(0.055 * s, 0.045 * s, 0.13 * s), beard_col, (0.48 if sz > 0.0 else -0.48))
	# --- Full royal beard: jaw mass + 9 hanging strands + sideburns ---
	mb.add_lathe("figure", Vector3(0.05 * s, 1.26 * s, 0), [Vector2(0.04 * s, 0.0), Vector2(0.19 * s, 0.14 * s), Vector2(0.33 * s, 0.36 * s), Vector2(0.37 * s, 0.58 * s), Vector2(0.34 * s, 0.74 * s)], 18, beard_col, true)
	mb.add_box("figure", Vector3(0.21 * s, 1.92 * s, 0), Vector3(0.22 * s, 0.30 * s, 0.42 * s), beard_col)
	for bi in 9:
		var t := float(bi) / 8.0
		var bz := (-0.28 + t * 0.56) * s
		var bh := (0.44 - absf(t - 0.5) * 0.34) * s
		var bstrand: Color = Color(beard_col.r * 1.35, beard_col.g * 1.35, beard_col.b * 1.35) if bi % 2 == 0 else beard_col
		mb.add_dome("figure", Vector3(0.23 * s, (1.42 - bh * 0.28) * s, bz), 0.085 * s, bh, bstrand, 7, false)
		mb.add_box("figure", Vector3(0.26 * s, (1.72 - bh * 0.26) * s, bz * 0.95), Vector3(0.08 * s, bh * 0.88, 0.09 * s), bstrand, 0.0, 1.10, 0.90)
	if beard_col.r > 0.30:
		for gi in 3:
			mb.add_box("figure", Vector3(0.29 * s, (1.56 + float(gi) * 0.12) * s, (-0.10 + float(gi) * 0.10) * s), Vector3(0.035 * s, 0.24 * s, 0.04 * s), GOLD_DEEP)
	for sz in [-0.285, 0.285]:
		mb.add_box("figure", Vector3(-0.02 * s, 2.20 * s, sz * s), Vector3(0.17 * s, 0.44 * s, 0.09 * s), beard_col)
	# --- Headgear ---
	if hat == "helmet":
		# Pointed royal Mamluk/Persian helmet: steel dome, gold band, turban
		# wrap, nasal bar, chainmail aventail, teal jewel + tall crimson plume.
		mb.add_cyl("figure", Vector3(0, 2.80 * s, 0), 0.36 * s, 0.38 * s, 0.15 * s, 18, STEEL, false)
		mb.add_cyl("gold", Vector3(0, 2.87 * s, 0), 0.40 * s, 0.40 * s, 0.075 * s, 18, GOLD, false)
		mb.add_lathe("figure", Vector3(0, 2.94 * s, 0), [Vector2(0.385 * s, 0.0), Vector2(0.36 * s, 0.17 * s), Vector2(0.27 * s, 0.40 * s), Vector2(0.13 * s, 0.64 * s), Vector2(0.03 * s, 0.84 * s)], 18, STEEL, true)
		mb.add_cyl("glaze", Vector3(0, 2.94 * s, 0), 0.392 * s, 0.388 * s, 0.07 * s, 18, TURQ_LIGHT, false)
		mb.add_box("gold", Vector3(0.36 * s, 3.10 * s, 0), Vector3(0.055 * s, 0.44 * s, 0.075 * s), GOLD)
		mb.add_box("figure", Vector3(0.325 * s, 2.55 * s, 0), Vector3(0.07 * s, 0.28 * s, 0.065 * s), STEEL)
		mb.add_box("gold", Vector3(0.355 * s, 2.42 * s, 0), Vector3(0.04 * s, 0.06 * s, 0.09 * s), GOLD)
		mb.add_dome("emissive", Vector3(0.39 * s, 2.93 * s, 0), 0.075 * s, 0.055 * s, teal_jewel, 8, false)
		for sz in [-0.34, 0.34]:
			mb.add_lathe("figure", Vector3(-0.04 * s, 2.30 * s, sz * s), [Vector2(0.09 * s, 0.0), Vector2(0.12 * s, 0.26 * s), Vector2(0.07 * s, 0.50 * s)], 8, STEEL_DARK, true)
			mb.add_cyl("gold", Vector3(-0.04 * s, 2.32 * s, sz * s), 0.105 * s, 0.11 * s, 0.04 * s, 8, GOLD_DEEP, false)
		mb.add_cyl("gold", Vector3(0, 3.78 * s, 0), 0.07 * s, 0.04 * s, 0.16 * s, 8, GOLD, true)
		mb.add_dome("emissive", Vector3(0, 3.94 * s, 0), 0.075 * s, 0.09 * s, teal_jewel, 8, false)
		mb.add_lathe("figure", Vector3(-0.03 * s, 3.98 * s, 0), [Vector2(0.05 * s, 0.0), Vector2(0.17 * s, 0.24 * s), Vector2(0.12 * s, 0.58 * s), Vector2(0.02 * s, 0.90 * s)], 8, accent, false)
	else:
		# Tall layered royal turban: bulging wrapped rolls in crimson, cream,
		# gold-thread and teal stripes, gold band, teal jewel, feather aigrette.
		mb.add_lathe("figure", Vector3(0, 2.76 * s, 0), [Vector2(0.36 * s, 0.0), Vector2(0.46 * s, 0.05 * s), Vector2(0.50 * s, 0.13 * s), Vector2(0.47 * s, 0.21 * s)], 20, accent, true)
		mb.add_cyl("gold", Vector3(0, 2.80 * s, 0), 0.385 * s, 0.46 * s, 0.055 * s, 20, GOLD, false)
		mb.add_cyl("glaze", Vector3(0, 2.845 * s, 0), 0.455 * s, 0.46 * s, 0.04 * s, 20, TURQ_LIGHT, false)
		mb.add_lathe("figure", Vector3(0, 2.94 * s, 0), [Vector2(0.46 * s, 0.0), Vector2(0.48 * s, 0.06 * s), Vector2(0.44 * s, 0.15 * s), Vector2(0.40 * s, 0.21 * s)], 20, cream, true)
		mb.add_cyl("gold", Vector3(0, 3.03 * s, 0), 0.455 * s, 0.445 * s, 0.035 * s, 20, GOLD_DEEP, false)
		mb.add_lathe("figure", Vector3(0, 3.14 * s, 0), [Vector2(0.42 * s, 0.0), Vector2(0.43 * s, 0.07 * s), Vector2(0.37 * s, 0.15 * s), Vector2(0.30 * s, 0.19 * s)], 20, wrap2, true)
		mb.add_lathe("figure", Vector3(0, 3.32 * s, 0), [Vector2(0.32 * s, 0.0), Vector2(0.31 * s, 0.06 * s), Vector2(0.22 * s, 0.12 * s), Vector2(0.08 * s, 0.14 * s)], 18, accent, true)
		# forward-tilted front roll (badge base) + gold brooch + teal jewel
		mb.add_box("figure", Vector3(0.36 * s, 2.99 * s, 0), Vector3(0.16 * s, 0.30 * s, 0.42 * s), cream, 0.0, 1.04, 1.0)
		mb.add_box("gold", Vector3(0.445 * s, 2.98 * s, 0), Vector3(0.10 * s, 0.24 * s, 0.24 * s), GOLD)
		mb.add_box("emissive", Vector3(0.50 * s, 2.98 * s, 0), Vector3(0.055 * s, 0.13 * s, 0.13 * s), teal_jewel)
		mb.add_cyl("gold", Vector3(0.52 * s, 2.98 * s, 0), 0.05 * s, 0.025 * s, 0.035 * s, 6, GOLD, false)
		mb.add_cyl("gold", Vector3(0.02 * s, 3.42 * s, 0), 0.07 * s, 0.045 * s, 0.15 * s, 8, GOLD, true)
		mb.add_dome("gold", Vector3(0.02 * s, 3.57 * s, 0), 0.10 * s, 0.12 * s, GOLD, 8, false)
		mb.add_dome("emissive", Vector3(0.02 * s, 3.67 * s, 0), 0.045 * s, 0.055 * s, teal_jewel, 6, false)
		mb.add_lathe("figure", Vector3(0.03 * s, 3.71 * s, 0), [Vector2(0.03 * s, 0.0), Vector2(0.12 * s, 0.24 * s), Vector2(0.09 * s, 0.54 * s), Vector2(0.014 * s, 0.86 * s)], 8, Color(0.24, 0.66, 0.64), false)
	# --- Curved shamshir hilt at lower right + chain of office ---
	mb.add_box("gold", Vector3(0.22 * s, 0.62 * s, 0.56 * s), Vector3(0.20 * s, 0.08 * s, 0.48 * s), GOLD, 0.18)
	mb.add_box("gold", Vector3(0.24 * s, 0.70 * s, 0.44 * s), Vector3(0.16 * s, 0.22 * s, 0.11 * s), GOLD, 0.35)
	mb.add_cyl("leather", Vector3(0.22 * s, 0.66 * s, 0.62 * s), 0.06 * s, 0.05 * s, 0.32 * s, 10, WOOD_DARK, true)
	mb.add_dome("gold", Vector3(0.22 * s, 0.98 * s, 0.62 * s), 0.095 * s, 0.11 * s, GOLD, 10, false)
	mb.add_dome("emissive", Vector3(0.22 * s, 1.07 * s, 0.62 * s), 0.05 * s, 0.055 * s, teal_jewel, 8, false)
	for ci in 9:
		var ca := -0.36 + float(ci) * 0.09
		mb.add_dome("gold", Vector3(0.54 * s, (1.32 - cos(ca * 2.2) * 0.09) * s, sin(ca) * 0.52 * s), 0.04 * s, 0.045 * s, GOLD, 6, false)


