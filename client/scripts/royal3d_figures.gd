extends RefCounted
## Original procedural 3D royal figures: real-geometry soldiers (MultiMesh
## bodies + swingable legs) and heroic commanders / busts (Art Pass 4).
## Local forward axis = +X. Palette consistent with docs/16-art-pipeline.md.

const STONE := Color(0.84, 0.74, 0.55)
const GOLD := Color(0.91, 0.71, 0.30)
const GOLD_DEEP := Color(0.72, 0.52, 0.20)
const CRIMSON := Color(0.55, 0.09, 0.11)
const NAVY := Color(0.08, 0.13, 0.22)
const TURQ := Color(0.14, 0.50, 0.52)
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
	var armor := IRON if barbarian else STEEL
	var tunic := Color(0.36, 0.27, 0.19) if barbarian else accent
	if barbarian:
		# Fur mantle and bare arms
		mb.add_box("figure", Vector3(0, 0.96, 0), Vector3(0.26, 0.42, 0.44), LEATHER)
		mb.add_dome("figure", Vector3(0, 1.12, 0), 0.27, 0.14, FUR, 7, false)
		mb.add_box("figure", Vector3(0, 0.72, 0), Vector3(0.25, 0.24, 0.42), FUR)
		mb.add_box("figure", Vector3(0.0, 0.98, 0.27), Vector3(0.16, 0.30, 0.14), SKIN_DARK)
		mb.add_box("figure", Vector3(0.0, 0.98, -0.27), Vector3(0.16, 0.30, 0.14), SKIN_DARK)
	else:
		# Cuirass + tunic skirt + pauldrons + cape
		mb.add_box("figure", Vector3(0, 0.96, 0), Vector3(0.27, 0.40, 0.44), armor)
		mb.add_box("figure", Vector3(0, 0.72, 0), Vector3(0.26, 0.26, 0.42), tunic)
		mb.add_box("gold", Vector3(0, 0.84, 0), Vector3(0.29, 0.05, 0.45), GOLD)
		mb.add_box("gold", Vector3(0, 1.10, 0), Vector3(0.27, 0.04, 0.46), GOLD_DEEP)
		mb.add_dome("figure", Vector3(0, 1.09, 0.26), 0.12, 0.10, armor, 6, false)
		mb.add_dome("figure", Vector3(0, 1.09, -0.26), 0.12, 0.10, armor, 6, false)
		mb.add_box("figure", Vector3(-0.16, 0.92, 0), Vector3(0.05, 0.58, 0.40), tunic)
		# Arms
		mb.add_box("figure", Vector3(0.02, 0.95, 0.30), Vector3(0.15, 0.36, 0.13), armor)
		mb.add_box("figure", Vector3(0.02, 0.95, -0.30), Vector3(0.15, 0.36, 0.13), armor)
	# Head
	mb.add_cyl("figure", Vector3(0, 1.16, 0), 0.085, 0.08, 0.08, 7, SKIN_DARK, false)
	mb.add_lathe("figure", Vector3(0, 1.21, 0), [Vector2(0.06, 0.0), Vector2(0.125, 0.06), Vector2(0.13, 0.14), Vector2(0.10, 0.25), Vector2(0.04, 0.32)], 8, SKIN, true)
	# Face hint (nose + beard)
	mb.add_box("figure", Vector3(0.12, 1.34, 0), Vector3(0.05, 0.08, 0.05), SKIN_DARK)
	if barbarian:
		mb.add_box("figure", Vector3(0.10, 1.26, 0), Vector3(0.06, 0.14, 0.17), BEARD)
		# Iron helm with horns
		mb.add_dome("figure", Vector3(0, 1.47, 0), 0.14, 0.16, STEEL_DARK, 8, false)
		mb.add_box("surface", Vector3(0, 1.52, 0.16), Vector3(0.06, 0.06, 0.20), Color(0.82, 0.78, 0.68), 0.5)
		mb.add_box("surface", Vector3(0, 1.52, -0.16), Vector3(0.06, 0.06, 0.20), Color(0.82, 0.78, 0.68), -0.5)
	else:
		# Royal turban/helmet with gold band and crimson plume
		mb.add_lathe("figure", Vector3(0, 1.43, 0), [Vector2(0.145, 0.0), Vector2(0.17, 0.07), Vector2(0.15, 0.16), Vector2(0.08, 0.22), Vector2(0.02, 0.24)], 8, accent if not archer else NAVY, true)
		mb.add_cyl("gold", Vector3(0, 1.44, 0), 0.155, 0.16, 0.045, 8, GOLD, false)
		mb.add_dome("gold", Vector3(0, 1.63, 0), 0.05, 0.10, GOLD, 6, false)
		mb.add_box("figure", Vector3(0, 1.58, 0), Vector3(0.20, 0.04, 0.05), accent)
		mb.add_box("figure", Vector3(0.09, 1.26, 0), Vector3(0.06, 0.12, 0.16), BEARD)
	# Shield / weapon
	if barbarian:
		# Round hide shield on left (+Z) and bearded axe
		mb.add_box("figure", Vector3(0.04, 0.96, 0.36), Vector3(0.08, 0.42, 0.40), WOOD)
		mb.add_dome("gold", Vector3(0.09, 0.96, 0.36), 0.07, 0.05, GOLD_DEEP, 6, false)
		mb.add_cyl("wood", Vector3(0.16, 0.34, -0.28), 0.022, 0.022, 1.05, 5, WOOD, true)
		mb.add_box("surface", Vector3(0.22, 1.34, -0.28), Vector3(0.20, 0.16, 0.04), STEEL)
	elif archer:
		# Longbow + quiver
		mb.add_cyl("wood", Vector3(0.20, 0.42, 0.24), 0.018, 0.014, 0.95, 5, WOOD_DARK, true)
		mb.add_box("wood", Vector3(0.22, 0.90, 0.20), Vector3(0.03, 0.62, 0.03), WOOD, 0.22)
		mb.add_box("surface", Vector3(0.22, 0.90, 0.30), Vector3(0.02, 0.60, 0.02), STEEL)
		mb.add_cyl("leather", Vector3(-0.14, 0.84, -0.22), 0.045, 0.04, 0.40, 6, LEATHER, true)
		for q in 3:
			mb.add_box("figure", Vector3(-0.14, 1.26, -0.26 + float(q) * 0.04), Vector3(0.03, 0.12, 0.025), Color(0.80, 0.74, 0.56))
		# Short blade
		mb.add_cyl("steel", Vector3(0.16, 0.50, -0.30), 0.025, 0.015, 0.42, 5, STEEL, true)
	else:
		# Heater shield with gold rim + boss, and tall spear with pennant
		mb.add_box("figure", Vector3(0.10, 0.94, 0.36), Vector3(0.07, 0.56, 0.40), accent)
		mb.add_box("gold", Vector3(0.13, 1.17, 0.36), Vector3(0.04, 0.05, 0.42), GOLD)
		mb.add_box("gold", Vector3(0.13, 0.72, 0.36), Vector3(0.04, 0.05, 0.42), GOLD)
		mb.add_box("gold", Vector3(0.13, 0.94, 0.56), Vector3(0.05, 0.50, 0.04), GOLD)
		mb.add_box("gold", Vector3(0.13, 0.94, 0.16), Vector3(0.05, 0.50, 0.04), GOLD)
		mb.add_dome("gold", Vector3(0.16, 0.96, 0.36), 0.08, 0.08, GOLD, 7, false)
		mb.add_cyl("wood", Vector3(0.20, 0.20, -0.30), 0.022, 0.018, 1.55, 5, WOOD_DARK, true)
		mb.add_lathe("steel", Vector3(0.20, 1.74, -0.30), [Vector2(0.02, 0.0), Vector2(0.045, 0.07), Vector2(0.004, 0.20)], 5, STEEL, false)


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
	# Museum-grade 3D commander bust for the commanders screen / turntable:
	# pedestal, draped cloak, ornate lamellar breastplate, head with carved
	# face planes, layered beard strands, turban/helmet, jewel, sword hilt.
	var s := scale
	# Pedestal (marble + gold trim)
	mb.add_lathe("surface", Vector3(0, 0, 0), [Vector2(0.84 * s, 0.0), Vector2(0.80 * s, 0.10 * s), Vector2(0.66 * s, 0.16 * s), Vector2(0.60 * s, 0.26 * s)], 12, Color(0.72, 0.66, 0.56), true, true)
	mb.add_cyl("gold", Vector3(0, 0.25 * s, 0), 0.605 * s, 0.62 * s, 0.055 * s, 12, GOLD, false)
	mb.add_cyl("surface", Vector3(0, 0.30 * s, 0), 0.58 * s, 0.55 * s, 0.18 * s, 12, Color(0.80, 0.73, 0.60), true)
	# Draped cloak / shoulders
	mb.add_lathe("fabric", Vector3(0, 0.46 * s, 0), [Vector2(0.66 * s, 0.0), Vector2(0.62 * s, 0.22 * s), Vector2(0.44 * s, 0.42 * s), Vector2(0.30 * s, 0.56 * s)], 12, accent, true)
	mb.add_box("fabric", Vector3(-0.22 * s, 0.92 * s, 0), Vector3(0.10 * s, 1.05 * s, 0.74 * s), Color(0.42, 0.06, 0.08) if accent == CRIMSON else accent, 0.0, 1.0, 1.0)
	# Lamellar cuirass
	mb.add_box("figure", Vector3(0, 0.94 * s, 0), Vector3(0.44 * s, 0.66 * s, 0.78 * s), STEEL)
	mb.add_box("gold", Vector3(0, 1.26 * s, 0), Vector3(0.48 * s, 0.075 * s, 0.84 * s), GOLD)
	mb.add_box("gold", Vector3(0, 0.64 * s, 0), Vector3(0.46 * s, 0.06 * s, 0.82 * s), GOLD_DEEP)
	for row in 4:
		for col in 5:
			var zc := (-0.30 + float(col) * 0.15) * s
			var yc := (0.74 + float(row) * 0.125) * s
			mb.add_box("figure", Vector3(0.235 * s, yc, zc), Vector3(0.045 * s, 0.10 * s, 0.125 * s), STEEL_DARK if (row + col) % 2 == 0 else Color(0.72, 0.75, 0.78), 0.0, 1.0, 1.0)
			mb.add_box("gold", Vector3(0.265 * s, yc + 0.045 * s, zc), Vector3(0.03 * s, 0.02 * s, 0.10 * s), GOLD_DEEP)
	# Pauldrons
	for sz in [-0.50, 0.50]:
		mb.add_dome("figure", Vector3(0, 1.30 * s, sz * s), 0.30 * s, 0.24 * s, STEEL, 9, false)
		mb.add_dome("gold", Vector3(0, 1.46 * s, sz * s), 0.13 * s, 0.12 * s, GOLD, 7, false)
		mb.add_cyl("gold", Vector3(0, 1.29 * s, sz * s), 0.31 * s, 0.31 * s, 0.035 * s, 9, GOLD, false)
		# hanging armoured sleeve segment
		mb.add_box("figure", Vector3(0.02 * s, 1.02 * s, sz * 1.10 * s), Vector3(0.26 * s, 0.40 * s, 0.24 * s), STEEL_DARK)
	# Royal collar / gorget
	mb.add_cyl("gold", Vector3(0, 1.38 * s, 0), 0.30 * s, 0.27 * s, 0.10 * s, 12, GOLD, true)
	mb.add_cyl("fabric", Vector3(0, 1.44 * s, 0), 0.24 * s, 0.22 * s, 0.12 * s, 12, Color(0.92, 0.86, 0.74), true)
	# Neck and head
	mb.add_cyl("figure", Vector3(0, 1.48 * s, 0), 0.15 * s, 0.14 * s, 0.18 * s, 10, SKIN_DARK, false)
	mb.add_lathe("figure", Vector3(0, 1.60 * s, 0), [Vector2(0.11 * s, 0.0), Vector2(0.20 * s, 0.10 * s), Vector2(0.235 * s, 0.26 * s), Vector2(0.235 * s, 0.42 * s), Vector2(0.20 * s, 0.58 * s), Vector2(0.12 * s, 0.68 * s), Vector2(0.04 * s, 0.72 * s)], 12, skin, true)
	# Face planes on +X: brow, nose, cheekbones, jaw, lips
	mb.add_box("figure", Vector3(0.215 * s, 2.12 * s, 0), Vector3(0.08 * s, 0.10 * s, 0.075 * s), skin)
	mb.add_box("figure", Vector3(0.255 * s, 2.02 * s, 0), Vector3(0.10 * s, 0.20 * s, 0.09 * s), Color(0.66, 0.46, 0.33))
	mb.add_box("figure", Vector3(0.30 * s, 2.00 * s, 0), Vector3(0.06 * s, 0.07 * s, 0.11 * s), skin)
	mb.add_box("figure", Vector3(0.22 * s, 2.22 * s, 0.11 * s), Vector3(0.08 * s, 0.06 * s, 0.16 * s), Color(0.58, 0.40, 0.28))
	mb.add_box("figure", Vector3(0.22 * s, 2.22 * s, -0.11 * s), Vector3(0.08 * s, 0.06 * s, 0.16 * s), Color(0.58, 0.40, 0.28))
	# Eyebrows, eyes, lids
	for ez in [0.105, -0.105]:
		mb.add_box("figure", Vector3(0.245 * s, 2.24 * s, ez * s), Vector3(0.05 * s, 0.042 * s, 0.15 * s), beard_col)
		mb.add_box("figure", Vector3(0.238 * s, 2.18 * s, ez * s), Vector3(0.04 * s, 0.062 * s, 0.13 * s), Color(0.93, 0.90, 0.84))
		mb.add_box("figure", Vector3(0.262 * s, 2.18 * s, ez * s), Vector3(0.025 * s, 0.05 * s, 0.055 * s), Color(0.20, 0.13, 0.08))
		mb.add_box("figure", Vector3(0.275 * s, 2.18 * s, ez * s), Vector3(0.015 * s, 0.035 * s, 0.028 * s), Color(0.04, 0.03, 0.02))
		mb.add_box("figure", Vector3(0.24 * s, 2.27 * s, ez * s), Vector3(0.04 * s, 0.025 * s, 0.16 * s), Color(0.58, 0.40, 0.28))
	# Mouth + moustache
	mb.add_box("figure", Vector3(0.245 * s, 1.88 * s, 0), Vector3(0.05 * s, 0.035 * s, 0.17 * s), Color(0.44, 0.22, 0.18))
	mb.add_box("figure", Vector3(0.255 * s, 1.94 * s, 0.09 * s), Vector3(0.05 * s, 0.055 * s, 0.19 * s), beard_col)
	mb.add_box("figure", Vector3(0.255 * s, 1.94 * s, -0.09 * s), Vector3(0.05 * s, 0.055 * s, 0.19 * s), beard_col)
	# Layered beard: jaw mass + 7 tapering strands + sideburns
	mb.add_lathe("figure", Vector3(0.06 * s, 1.42 * s, 0), [Vector2(0.02 * s, 0.0), Vector2(0.14 * s, 0.12 * s), Vector2(0.26 * s, 0.34 * s), Vector2(0.27 * s, 0.52 * s)], 10, beard_col, true)
	mb.add_box("figure", Vector3(0.14 * s, 1.82 * s, 0), Vector3(0.20 * s, 0.34 * s, 0.36 * s), beard_col)
	for bi in 7:
		var bz := (-0.20 + float(bi) * 0.066) * s
		var bh := (0.42 - absf(float(bi) - 3.0) * 0.055) * s
		mb.add_box("figure", Vector3((0.18 - absf(float(bi) - 3.0) * 0.015) * s, (1.60 - bh * 0.28) * s, bz), Vector3(0.10 * s, bh, 0.075 * s), beard_col, 0.0, 1.10, 0.92)
	for sz in [-0.235, 0.235]:
		mb.add_box("figure", Vector3(0.03 * s, 2.08 * s, sz * s), Vector3(0.16 * s, 0.32 * s, 0.09 * s), beard_col)
	# Headgear
	if hat == "helmet":
		mb.add_lathe("figure", Vector3(0, 2.28 * s, 0), [Vector2(0.26 * s, 0.0), Vector2(0.305 * s, 0.12 * s), Vector2(0.30 * s, 0.30 * s), Vector2(0.22 * s, 0.50 * s), Vector2(0.10 * s, 0.66 * s), Vector2(0.02 * s, 0.74 * s)], 12, STEEL, true)
		mb.add_cyl("gold", Vector3(0, 2.29 * s, 0), 0.27 * s, 0.30 * s, 0.075 * s, 12, GOLD, false)
		mb.add_box("gold", Vector3(0.29 * s, 2.44 * s, 0), Vector3(0.07 * s, 0.46 * s, 0.09 * s), GOLD)
		mb.add_box("gold", Vector3(0, 2.98 * s, 0), Vector3(0.08 * s, 0.26 * s, 0.08 * s), GOLD)
		mb.add_flag_mesh("flag_crimson", Vector3(0, 3.22 * s, 0), 0.38, CRIMSON, 0.42, 0.24, 0.5, 4)
		for sz in [-0.25, 0.25]:
			mb.add_box("figure", Vector3(-0.02 * s, 2.04 * s, sz * s), Vector3(0.30 * s, 0.44 * s, 0.14 * s), STEEL_DARK)
			mb.add_box("gold", Vector3(-0.02 * s, 2.26 * s, sz * s), Vector3(0.32 * s, 0.04 * s, 0.15 * s), GOLD)
	else:
		# Large layered turban: wrap rings, gold band, jewel, plume
		mb.add_lathe("figure", Vector3(0, 2.28 * s, 0), [Vector2(0.28 * s, 0.0), Vector2(0.36 * s, 0.12 * s), Vector2(0.42 * s, 0.30 * s), Vector2(0.36 * s, 0.48 * s), Vector2(0.22 * s, 0.62 * s), Vector2(0.06 * s, 0.68 * s)], 12, accent, true)
		mb.add_lathe("figure", Vector3(0.02 * s, 2.42 * s, 0.04 * s), [Vector2(0.36 * s, 0.0), Vector2(0.41 * s, 0.10 * s), Vector2(0.35 * s, 0.20 * s)], 12, Color(0.92, 0.87, 0.76), true)
		mb.add_lathe("figure", Vector3(-0.02 * s, 2.54 * s, -0.02 * s), [Vector2(0.30 * s, 0.0), Vector2(0.34 * s, 0.10 * s), Vector2(0.26 * s, 0.22 * s)], 12, accent, true)
		mb.add_cyl("gold", Vector3(0, 2.29 * s, 0), 0.29 * s, 0.31 * s, 0.07 * s, 12, GOLD, false)
		mb.add_box("gold", Vector3(0.30 * s, 2.43 * s, 0), Vector3(0.10 * s, 0.17 * s, 0.17 * s), GOLD)
		mb.add_box("emissive", Vector3(0.36 * s, 2.43 * s, 0), Vector3(0.05 * s, 0.11 * s, 0.11 * s), Color(0.20, 0.85, 0.80))
		mb.add_cyl("gold", Vector3(0.02 * s, 2.96 * s, 0), 0.05 * s, 0.035 * s, 0.12 * s, 8, GOLD, true)
		mb.add_dome("gold", Vector3(0.02 * s, 3.08 * s, 0), 0.09 * s, 0.12 * s, GOLD, 8, false)
		mb.add_box("figure", Vector3(0.02 * s, 3.24 * s, 0), Vector3(0.22 * s, 0.06 * s, 0.06 * s), Color(0.93, 0.91, 0.86))
		mb.add_lathe("figure", Vector3(0.02 * s, 3.26 * s, 0), [Vector2(0.03 * s, 0.0), Vector2(0.10 * s, 0.16 * s), Vector2(0.03 * s, 0.44 * s), Vector2(0.008 * s, 0.62 * s)], 7, Color(0.20, 0.48, 0.50), false)
	# Sword hilt projecting from lower right
	mb.add_box("gold", Vector3(0.18 * s, 0.62 * s, 0.44 * s), Vector3(0.16 * s, 0.07 * s, 0.34 * s), GOLD)
	mb.add_cyl("leather", Vector3(0.18 * s, 0.66 * s, 0.50 * s), 0.05 * s, 0.045 * s, 0.26 * s, 8, WOOD_DARK, true)
	mb.add_dome("gold", Vector3(0.18 * s, 0.92 * s, 0.50 * s), 0.07 * s, 0.09 * s, GOLD, 8, false)
