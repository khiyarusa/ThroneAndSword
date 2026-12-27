extends RefCounted
## Builders for the live 3D royal scenes (city, world map, commander bust,
## battle) rendered by royal3d_stage.gd (Art Pass 4). Real meshes, real sun
## + shadows, real 3D particles, MultiMesh animated people/armies.

const Models = preload("res://scripts/royal3d_models.gd")
const Figures = preload("res://scripts/royal3d_figures.gd")
const MeshBatch = preload("res://scripts/mesh_batch.gd")
const Units = preload("res://scripts/royal3d_units.gd")

const CRIMSON := Color(0.55, 0.09, 0.11)
const NAVY := Color(0.08, 0.13, 0.22)
const TURQ := Color(0.14, 0.50, 0.52)


static func _json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var raw := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(raw)
	return parsed if parsed is Dictionary else {}


static func _commit(stage, mb, mat_extra: Dictionary = {}) -> Array:
	var mats: Dictionary = stage.materials.duplicate()
	for k in mat_extra.keys():
		mats[k] = mat_extra[k]
	var out: Array = mb.commit(stage.scene_root, mats, true, "royal")
	for mi in out:
		var m: MeshInstance3D = mi
		if m.name.ends_with("_ground") or m.name.ends_with("_apron") or m.name.ends_with("_water") or m.name.ends_with("_flag_crimson") or m.name.ends_with("_flag_navy") or m.name.ends_with("_flag_turq") or m.name.ends_with("_emissive"):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


static func _define_unit_types(stage, kinds: Array) -> void:
	var u = Units.new()
	u.setup(stage)
	stage.units = u
	for k in kinds:
		match str(k):
			"soldier":
				var mb := MeshBatch.new()
				Figures.add_soldier_body(mb, "infantry", CRIMSON)
				var leg := MeshBatch.new()
				Figures.add_soldier_leg(leg)
				u.define_type("soldier", mb.to_mesh("figure"), leg.to_mesh("figure"), 0.58, [Vector2(0, 0.13), Vector2(0, -0.13)], "figure")
			"archer":
				var mb2 := MeshBatch.new()
				Figures.add_soldier_body(mb2, "archer", NAVY)
				var leg2 := MeshBatch.new()
				Figures.add_soldier_leg(leg2)
				u.define_type("archer", mb2.to_mesh("figure"), leg2.to_mesh("figure"), 0.58, [Vector2(0, 0.13), Vector2(0, -0.13)], "figure")
			"barbarian":
				var mb3 := MeshBatch.new()
				Figures.add_soldier_body(mb3, "barbarian", Color(0.36, 0.27, 0.19))
				var leg3 := MeshBatch.new()
				Figures.add_soldier_leg(leg3)
				u.define_type("barbarian", mb3.to_mesh("figure"), leg3.to_mesh("figure"), 0.58, [Vector2(0, 0.13), Vector2(0, -0.13)], "figure")
			"cavalry":
				var mb4 := MeshBatch.new()
				var leg4 := MeshBatch.new()
				Figures.add_cavalry_body(mb4, CRIMSON)
				Figures.add_soldier_leg(leg4)
				u.define_type("cavalry", mb4.to_mesh("figure"), null, 0.0, [], "figure")
			"citizen":
				var mb5 := MeshBatch.new()
				Figures.add_citizen_body(mb5, Color(0.70, 0.59, 0.41))
				var leg5 := MeshBatch.new()
				Figures.add_soldier_leg(leg5)
				u.define_type("citizen", mb5.to_mesh("figure"), leg5.to_mesh("figure"), 0.58, [Vector2(0, 0.11), Vector2(0, -0.11)], "figure")
			"camel":
				var mb6 := MeshBatch.new()
				Figures.add_camel_body(mb6, CRIMSON)
				u.define_type("camel", mb6.to_mesh("figure"), null, 0.0, [], "figure")


static func build_city(stage, sim_data: Dictionary) -> Dictionary:
	print("DBG_BUILD_CITY begin")
	stage.begin_scene()
	var mb := MeshBatch.new()
	var meta := _json_dict("res://assets/city/city_ground_world.json")
	var iso_min := Vector2(-768, 0)
	var iso_size := Vector2(1536, 768)
	if meta.has("iso_min"):
		iso_min = Vector2(float(meta["iso_min"][0]), float(meta["iso_min"][1]))
	if meta.has("iso_size"):
		iso_size = Vector2(float(meta["iso_size"][0]), float(meta["iso_size"][1]))
	mb.add_ground_plane("ground", iso_min, iso_size, 0.02, 2, Vector2(0, 12), Vector2(0, 12))
	# Surrounding living terrain apron (so the frame has no empty dark void).
	mb.add_box("apron", Vector3(5.5, -0.08, 5.5), Vector3(50.0, 0.12, 50.0), Color(0.60, 0.53, 0.40), 0.0, 1.0, 1.0)
	# Authoritative building levels (visual height/detail only).
	var levels: Dictionary = {}
	for b in sim_data.get("buildings", []):
		levels[str(b.get("kind", ""))] = int(b.get("level", 1))
	# Main royal buildings at the locked city quarters.
	Models.add_keep(mb, Vector3(5.55, 0.0, 4.65), 1.02)
	Models.add_farm(mb, Vector3(2.65, 0.0, 3.05), 1.15)
	Models.add_lumber_mill(mb, Vector3(8.30, 0.0, 2.95), 1.12)
	Models.add_quarry(mb, Vector3(8.15, 0.0, 7.65), 1.08)
	Models.add_gold_mine(mb, Vector3(2.85, 0.0, 7.35), 1.12)
	Models.add_barracks(mb, Vector3(5.45, 0.0, 8.15), 1.15)
	# Dense quarters: domed houses, markets, villas, towers inside the walls.
	var houses := [
		[7.35, 4.30, 1.75, "dome"], [3.85, 2.70, 1.70, "gable"], [6.75, 2.35, 1.55, "dome"],
		[9.00, 5.10, 1.45, "gable"], [2.15, 5.15, 1.50, "dome"], [7.45, 7.25, 1.50, "dome"],
		[2.30, 8.55, 1.50, "gable"], [9.35, 8.65, 1.45, "dome"], [4.80, 1.75, 1.40, "dome"],
		[7.60, 1.70, 1.35, "gable"], [1.85, 6.85, 1.35, "dome"], [9.55, 3.55, 1.30, "dome"],
		[6.15, 6.05, 1.25, "gable"], [4.35, 8.65, 1.30, "dome"],
	]
	for h in houses:
		Models.add_house(mb, Vector3(float(h[0]), 0.0, float(h[1])), float(h[2]) * 0.74, str(h[3]))
	Models.add_market(mb, Vector3(4.10, 0.0, 6.55), 0.95)
	Models.add_market(mb, Vector3(2.35, 0.0, 2.20), 0.85)
	Models.add_market(mb, Vector3(8.60, 0.0, 5.95), 0.80)
	# Fountain court (stone basin + animated water)
	mb.add_lathe("surface", Vector3(6.95, 0.0, 5.85), [Vector2(0.62, 0.0), Vector2(0.58, 0.14), Vector2(0.50, 0.20), Vector2(0.42, 0.20), Vector2(0.38, 0.10)], 12, Color(0.86, 0.80, 0.68), true, true)
	mb.add_cyl("gold", Vector3(6.95, 0.20, 5.85), 0.14, 0.10, 0.34, 8, Color(0.91, 0.71, 0.30), true)
	mb.add_water_quad("water", 6.95 - 0.40, 5.85 - 0.40, 6.95 + 0.40, 5.85 + 0.40, 0.16)
	# Statue at the plaza
	mb.add_box("surface", Vector3(5.35, 0.18, 6.45), Vector3(0.42, 0.36, 0.42), Color(0.74, 0.68, 0.56))
	mb.add_lathe("gold", Vector3(5.35, 0.36, 6.45), [Vector2(0.18, 0.0), Vector2(0.14, 0.40), Vector2(0.10, 0.78), Vector2(0.03, 0.92)], 8, Color(0.88, 0.68, 0.28), true)
	mb.add_dome("gold", Vector3(5.35, 1.26, 6.45), 0.11, 0.14, Color(0.92, 0.74, 0.34), 7, false)
	# City walls (perimeter x/y = 1..10) with twin gates + corner towers.
	var wall_h := 0.52
	Models.add_wall_segment(mb, Vector3(1.0, 0, 10.0), Vector3(5.10, 0, 10.0), wall_h, 0.18)
	Models.add_wall_segment(mb, Vector3(5.90, 0, 10.0), Vector3(10.0, 0, 10.0), wall_h, 0.18)
	Models.add_wall_segment(mb, Vector3(1.0, 0, 1.0), Vector3(10.0, 0, 1.0), wall_h, 0.18)
	Models.add_wall_segment(mb, Vector3(1.0, 0, 1.0), Vector3(1.0, 0, 10.0), wall_h, 0.18)
	Models.add_wall_segment(mb, Vector3(10.0, 0, 1.0), Vector3(10.0, 0, 5.10), wall_h, 0.18)
	Models.add_wall_segment(mb, Vector3(10.0, 0, 5.90), Vector3(10.0, 0, 10.0), wall_h, 0.18)
	Models.add_gatehouse(mb, Vector3(5.5, 0, 10.0), 0.86, 0.0)
	Models.add_gatehouse(mb, Vector3(10.0, 0, 5.5), 0.78, PI * 0.5)
	for corner in [Vector3(1.0, 0, 1.0), Vector3(10.0, 0, 1.0), Vector3(1.0, 0, 10.0), Vector3(10.0, 0, 10.0)]:
		Models.add_tower(mb, corner, 0.44, 1.06, "dome", TURQ)
	# Dense gardens, trees, bushes, lanterns, banners, carts, wells.
	for cp in [[2.35, 2.05], [8.85, 2.10], [2.20, 8.75], [9.05, 8.85], [3.55, 7.55], [7.65, 8.80], [6.35, 1.85], [9.20, 4.90], [1.65, 4.0], [3.2, 9.3], [6.6, 9.25], [9.5, 7.6]]:
		Models.add_tree(mb, Vector3(float(cp[0]), 0, float(cp[1])), 0.95, "cypress")
	for tp in [[3.25, 2.05], [7.95, 3.45], [6.45, 6.15], [2.55, 5.15], [8.55, 5.75], [4.55, 8.85], [7.4, 2.2], [5.8, 3.1]]:
		Models.add_tree(mb, Vector3(float(tp[0]), 0, float(tp[1])), 0.85, "oak")
	for pp in [[9.65, 2.15], [1.75, 8.35], [9.15, 3.25], [2.15, 4.10], [3.45, 1.55], [8.4, 9.35]]:
		Models.add_tree(mb, Vector3(float(pp[0]), 0, float(pp[1])), 0.92, "palm")
	for bp in [[2.95, 4.45], [6.85, 2.45], [4.30, 5.85], [8.35, 6.15], [3.05, 8.05], [7.25, 7.35], [6.05, 3.20], [4.75, 4.25], [3.55, 2.65], [7.20, 2.75], [8.65, 3.90], [5.05, 9.10], [6.75, 8.55], [4.6, 4.0], [5.9, 6.6]]:
		Models.add_bush(mb, Vector3(float(bp[0]), 0, float(bp[1])), 1.0, true)
	for rp in [[4.85, 5.35], [6.35, 5.35], [5.15, 6.35], [6.15, 6.25], [8.05, 4.95], [3.30, 5.55]]:
		Models.add_bush(mb, Vector3(float(rp[0]), 0, float(rp[1])), 0.72, false)
	# Living outer environs: approach roads, palm groves, dunes and caravanserai.
	for op in [[-0.6, 12.2], [0.9, 13.0], [11.4, 12.6], [12.3, 11.0], [12.6, -0.4], [-1.2, -0.8], [-2.3, 4.5], [12.8, 4.0], [4.0, 12.4], [7.2, 12.6], [11.6, 8.2], [-1.0, 8.6]]:
		Models.add_tree(mb, Vector3(float(op[0]), -0.03, float(op[1])), 1.05, "palm")
	for op2 in [[1.8, 12.0], [8.8, 12.2], [12.0, 2.0], [-1.8, 2.2], [-2.0, 6.5], [12.4, 6.4]]:
		Models.add_bush(mb, Vector3(float(op2[0]), -0.03, float(op2[1])), 1.1, true)
		Models.add_rock(mb, Vector3(float(op2[0]) + 0.9, -0.03, float(op2[1]) + 0.6), 1.2)
	Models.add_house(mb, Vector3(3.6, -0.03, 13.0), 0.95, "dome")
	Models.add_house(mb, Vector3(7.7, -0.03, 13.2), 0.90, "gable")
	Models.add_house(mb, Vector3(13.0, -0.03, 3.6), 0.90, "dome")
	Models.add_flag_pole(mb, Vector3(4.4, -0.03, 12.2), 1.4, "flag_crimson", 0.4)
	Models.add_flag_pole(mb, Vector3(12.2, -0.03, 5.9), 1.4, "flag_navy", -0.3)
	# road banners flanking the gates
	for gb in [[4.6, 11.4], [6.4, 11.4], [11.4, 4.7], [11.4, 6.2]]:
		Models.add_flag_pole(mb, Vector3(float(gb[0]), 0.0, float(gb[1])), 1.5, "flag_crimson", 0.35)
	# Lantern posts (emissive lantern + warm spark particles near gates).
	for lp in [[4.65, 6.65], [6.45, 6.90], [4.35, 9.35], [6.65, 9.35], [9.35, 4.20], [9.35, 6.75], [5.0, 1.35], [7.2, 1.35]]:
		var lp3 := Vector3(float(lp[0]), 0, float(lp[1]))
		mb.add_cyl("wood", lp3, 0.045, 0.035, 0.95, 6, Color(0.27, 0.17, 0.10), true)
		mb.add_box("emissive", lp3 + Vector3(0, 1.02, 0), Vector3(0.16, 0.20, 0.16), Color(1.0, 0.80, 0.42))
		mb.add_dome("gold", lp3 + Vector3(0, 1.13, 0), 0.12, 0.10, Color(0.91, 0.71, 0.30), 6, false)
	# Banners and a few well/cart props.
	for fp in [[2.75, 9.35], [7.75, 9.35], [2.55, 3.25], [8.55, 1.45], [3.45, 1.45], [1.45, 6.55]]:
		Models.add_flag_pole(mb, Vector3(float(fp[0]), 0, float(fp[1])), 1.55, "flag_crimson" if int(float(fp[0]) * 10.0) % 2 == 0 else "flag_navy", 0.4)
	for fp2 in [[7.35, 4.30], [3.85, 2.70], [5.45, 8.15]]:
		Models.add_flag_pole(mb, Vector3(float(fp2[0]) + 0.55, 0, float(fp2[1]) + 0.1), 1.30, "flag_turq", -0.3)
	# well
	mb.add_lathe("surface", Vector3(6.05, 0, 2.55), [Vector2(0.30, 0.0), Vector2(0.28, 0.30), Vector2(0.24, 0.34)], 9, Color(0.72, 0.66, 0.54), true)
	mb.add_box("wood", Vector3(6.05, 0.55, 2.55), Vector3(0.62, 0.06, 0.06), Color(0.42, 0.27, 0.16))
	for wx in [-0.26, 0.26]:
		mb.add_box("wood", Vector3(6.05 + wx, 0.40, 2.55), Vector3(0.06, 0.62, 0.06), Color(0.27, 0.17, 0.10))
	# Stalls and cargo near markets
	for cr in [[4.75, 7.05], [3.35, 5.80], [2.80, 7.35], [8.15, 6.35], [8.60, 7.80], [5.30, 7.25]]:
		mb.add_box("wood", Vector3(float(cr[0]), 0.16, float(cr[1])), Vector3(0.30, 0.28, 0.28), Color(0.55, 0.37, 0.22), 0.3)
	# Commit merged geometry.
	var ground_mat: ShaderMaterial = stage.make_ground_material("res://assets/city/city_ground_world.png", 0.13)
	var out := _commit(stage, mb, {"ground": ground_mat, "apron": stage.materials["surface"]})
	# Real 3D particles: chimney smoke, gate torches, fountain glints, gold dust.
	stage.make_particles("smoke", Vector3(7.35, 1.30, 4.30), 7, 2.4, 0.34, 0.38, 16.0)
	stage.make_particles("smoke", Vector3(3.85, 1.05, 2.70), 6, 2.2, 0.30, 0.34, 16.0)
	stage.make_particles("fire", Vector3(5.20, 0.55, 10.35), 8, 0.7, 0.20, 0.30, 22.0)
	stage.make_particles("fire", Vector3(5.80, 0.55, 10.35), 8, 0.7, 0.20, 0.30, 22.0)
	stage.make_particles("spark", Vector3(6.95, 0.62, 5.85), 7, 1.1, 0.14, 0.55, 34.0)
	stage.make_particles("dust", Vector3(6.95, 0.35, 5.85), 4, 1.8, 0.22, 0.22, 60.0)
	# Animated 3D citizens/guards/camels (MultiMesh, 2 draw calls per type).
	_define_unit_types(stage, ["soldier", "citizen", "camel"])
	return {"meshes": out.size(), "levels": levels}


static func build_map(stage, map_data: Dictionary) -> Dictionary:
	stage.begin_scene()
	var mb := MeshBatch.new()
	var meta := _json_dict("res://assets/map/world_ground.json")
	var iso_min := Vector2(-2560, -32)
	var iso_size := Vector2(5120, 2624)
	if meta.has("iso_min"):
		iso_min = Vector2(float(meta["iso_min"][0]), float(meta["iso_min"][1]))
	if meta.has("iso_size"):
		iso_size = Vector2(float(meta["iso_size"][0]), float(meta["iso_size"][1]))
	var w := int(map_data.get("width", 40))
	var h := int(map_data.get("height", 40))
	mb.add_ground_plane("ground", iso_min, iso_size, 0.0, 1, Vector2(0, w), Vector2(0, h))
	var terrain: Array = map_data.get("terrain", [])
	var elevation: Array = map_data.get("elevation", [])
	var explored: Array = map_data.get("explored", [])
	# Living water: merged animated 3D water quads over water tiles (1 draw call).
	for idx in terrain.size():
		if int(terrain[idx]) <= 2:
			var tx := idx % w
			var ty := idx / w
			mb.add_water_quad("water", float(tx) - 0.02, float(ty) - 0.02, float(tx) + 1.02, float(ty) + 1.02, 0.04 + 0.01 * float(int(terrain[idx]) == 1))
	# Mountains: stepped rock peaks with snow caps on mountain tiles.
	for idx2 in terrain.size():
		if int(terrain[idx2]) == 6 and int(explored[idx2]) != 0:
			var mx := float(idx2 % w) + 0.5
			var my := float(idx2 / w) + 0.5
			var eh := 0.55 + float(int(elevation[idx2]) % 5) * 0.09
			var base := Vector3(mx - 0.1, 0.0, my + 0.1)
			mb.add_lathe("surface", base, [Vector2(0.42, 0.0), Vector2(0.32, eh * 0.42), Vector2(0.19, eh * 0.78), Vector2(0.05, eh * 0.96), Vector2(0.008, eh * 1.10)], 7, Color(0.66, 0.60, 0.50), true)
			mb.add_lathe("surface", base + Vector3(0, eh * 0.80, 0), [Vector2(0.19, 0.0), Vector2(0.115, eh * 0.16), Vector2(0.008, eh * 0.36)], 7, Color(0.95, 0.93, 0.88), true)
			mb.add_lathe("surface", base + Vector3(0.24, 0.0, -0.16), [Vector2(0.24, 0.0), Vector2(0.15, eh * 0.34), Vector2(0.02, eh * 0.56)], 6, Color(0.56, 0.51, 0.43), true)
	# Terraced hills / dunes near water and grass (low rock outcrops).
	for idx3 in terrain.size():
		var t3 := int(terrain[idx3])
		if int(explored[idx3]) == 0:
			continue
		var hx := idx3 % w
		var hy := idx3 / w
		if t3 == 5 and (hx * 7 + hy * 11) % 9 == 0:
			mb.add_dome("surface", Vector3(float(hx) + 0.5, 0.0, float(hy) + 0.5), 0.42, 0.14, Color(0.80, 0.68, 0.46), 7, false)
	# Features: cities and sites as real 3D models.
	var features: Array = map_data.get("features", [])
	var city_count := 0
	for fi in features.size():
		var f: Dictionary = features[fi]
		if int(f.get("x", 0)) < 0 or int(f.get("x", 0)) >= w or int(f.get("y", 0)) < 0 or int(f.get("y", 0)) >= h:
			continue
		var fx := float(f.get("x", 0)) + 0.5
		var fz := float(f.get("y", 0)) + 0.5
		var kind := str(f.get("kind", ""))
		var lvl := int(f.get("level", 2))
		var base := Vector3(fx, 0.0, fz)
		match kind:
			"royal_city":
				Models.add_player_city(mb, base, 0.86, 10, fi, true)
				city_count += 1
			"player_city":
				var sz := 0.50 + minf(float(lvl), 7.0) * 0.042
				Models.add_player_city(mb, base, sz, lvl, fi, lvl >= 6)
				city_count += 1
			"oasis":
				Models.add_resource_node(mb, base, 0.86, "oasis")
			"farm_estate":
				Models.add_resource_node(mb, base, 0.86, "farm_estate")
			"lumber_camp":
				Models.add_resource_node(mb, base, 0.86, "lumber_camp")
			"stone_outcrop":
				Models.add_resource_node(mb, base, 0.86, "quarry_outcrop")
			"gold_vein":
				Models.add_resource_node(mb, base, 0.86, "gold_vein")
			"merchant_village":
				Models.add_resource_node(mb, base, 0.86, "merchant_village")
			"barbarian_camp":
				Models.add_resource_node(mb, base, 0.95, "barbarian_camp")
			"scout_camp":
				Models.add_tent(mb, base + Vector3(-0.14, 0, 0.08), 0.68, Color(0.36, 0.29, 0.22))
				Models.add_tent(mb, base + Vector3(0.20, 0, -0.10), 0.58, Color(0.32, 0.26, 0.20))
				Models.add_campfire_pit(mb, base + Vector3(0.04, 0, 0.04), 0.70)
			"pass_watchtower":
				Models.add_watchtower(mb, base, 0.95)
			_:
				Models.add_house(mb, base, 1.0, "dome")
	# Dense natural life: forests, palms, bushes, rocks, ruins across explored land.
	var tree_cap := 150
	var placed := 0
	for idx4 in terrain.size():
		if placed >= tree_cap:
			break
		var t4 := int(terrain[idx4])
		if int(explored[idx4]) == 0:
			continue
		var px := idx4 % w
		var py := idx4 / w
		if px < 1 or py < 1 or px >= w - 1 or py >= h - 1:
			continue
		var hv := (px * 37 + py * 53 + px * py * 7) % 100
		var pos := Vector3(float(px) + 0.15 + float((px * 13) % 7) * 0.10, 0.0, float(py) + 0.15 + float((py * 11) % 7) * 0.10)
		if t4 == 4 or t4 == 3:
			if hv < 40:
				var kind_t := "cypress" if hv % 3 == 0 else ("oak" if hv % 3 == 1 else "palm")
				Models.add_tree(mb, pos, 0.72 + float(hv % 4) * 0.08, kind_t)
				placed += 1
			elif hv < 60:
				Models.add_bush(mb, pos, 0.95, hv % 5 == 0)
		elif t4 == 5:
			if hv < 18:
				Models.add_tree(mb, pos, 0.74, "palm")
				placed += 1
			elif hv < 28:
				Models.add_bush(mb, pos, 0.88, hv % 6 == 0)
			elif hv < 34:
				Models.add_rock(mb, pos, 0.80)
		elif t4 == 6:
			if hv < 22:
				Models.add_tree(mb, pos, 0.68, "cypress")
				placed += 1
	# Extra oasis palms/convoys near roads are covered by features.
	var ground_mat: ShaderMaterial = stage.make_ground_material("res://assets/map/world_ground.png", 0.16)
	var out := _commit(stage, mb, {"ground": ground_mat})
	# Ambient particles over key sites: city smoke, camp fires, oasis mist.
	var emitters := 0
	for f2 in features:
		if emitters >= 5:
			break
		var k2 := str(f2.get("kind", ""))
		if k2 == "royal_city":
			stage.make_particles("smoke", Vector3(float(f2["x"]) + 0.5, 1.5, float(f2["y"]) + 0.5), 6, 2.6, 0.42, 0.32, 14.0)
			emitters += 1
		elif k2 == "barbarian_camp":
			stage.make_particles("fire", Vector3(float(f2["x"]) + 0.55, 0.35, float(f2["y"]) + 0.55), 6, 0.9, 0.24, 0.30, 20.0)
			emitters += 1
		elif k2 == "oasis":
			stage.make_particles("spark", Vector3(float(f2["x"]) + 0.5, 0.35, float(f2["y"]) + 0.5), 5, 1.8, 0.20, 0.25, 40.0)
			emitters += 1
	# Animated 3D units on the world map (patrols, caravans, battles).
	_define_unit_types(stage, ["soldier", "archer", "cavalry", "barbarian", "camel"])
	return {"meshes": out.size(), "cities": city_count}


static func build_commander_bust(stage, variant: int) -> Array:
	stage.begin_scene()
	var mb := MeshBatch.new()
	var accent: Color = [CRIMSON, NAVY, Color(0.16, 0.38, 0.34), Color(0.42, 0.22, 0.16)][variant % 4]
	var hat: String = "turban" if variant % 2 == 0 else "helmet"
	var beard: Color = [Color(0.16, 0.11, 0.08), Color(0.20, 0.15, 0.11), Color(0.34, 0.31, 0.28), Color(0.12, 0.09, 0.07)][variant % 4]
	var skin: Color = [Color(0.74, 0.53, 0.39), Color(0.70, 0.48, 0.34), Color(0.78, 0.58, 0.44), Color(0.66, 0.46, 0.33)][variant % 4]
	Figures.add_commander_bust(mb, accent, hat, beard, skin, 1.0)
	# Painted backdrop pedestal props: two banners + spear rack + brazier.
	mb.add_cyl("wood", Vector3(-1.15, 0, -0.55), 0.05, 0.04, 3.4, 6, Color(0.27, 0.17, 0.10), true)
	mb.add_flag_mesh("flag_crimson" if variant % 2 == 0 else "flag_navy", Vector3(-1.15, 0, -0.55), 3.6, accent, 0.75, 0.55, 0.5, 5)
	mb.add_cyl("wood", Vector3(1.10, 0, -0.75), 0.05, 0.04, 3.2, 6, Color(0.27, 0.17, 0.10), true)
	mb.add_flag_mesh("flag_navy" if variant % 2 == 0 else "flag_crimson", Vector3(1.10, 0, -0.75), 3.4, NAVY, 0.65, 0.48, -0.4, 5)
	mb.add_lathe("gold", Vector3(0.95, 0, 0.55), [Vector2(0.22, 0.0), Vector2(0.16, 0.16), Vector2(0.26, 0.42), Vector2(0.20, 0.50)], 8, Color(0.74, 0.56, 0.24), true)
	var mats := {"ground": null}
	var out: Array = []
	var buckets: Dictionary = mb.buckets
	var dmat: Dictionary = stage.materials.duplicate()
	for mat_name in buckets.keys():
		var b: Dictionary = buckets[mat_name]
		if b["v"].size() == 0:
			continue
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = b["v"]
		arrays[Mesh.ARRAY_NORMAL] = b["n"]
		arrays[Mesh.ARRAY_COLOR] = b["c"]
		arrays[Mesh.ARRAY_TEX_UV] = b["uv"]
		arrays[Mesh.ARRAY_INDEX] = b["idx"]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mi := MeshInstance3D.new()
		mi.name = "bust_%s" % mat_name
		mi.mesh = mesh
		mi.material_override = dmat.get(mat_name, dmat.get("surface"))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if mat_name in ["surface", "figure", "gold", "fabric", "glaze"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stage.scene_root.add_child(mi)
		out.append(mi)
	# Warm brazier fire + floating dust motes.
	stage.make_particles("fire", Vector3(0.95, 0.60, 0.55), 8, 0.9, 0.22, 0.34, 18.0)
	stage.make_particles("spark", Vector3(0.0, 2.2, 0.4), 8, 2.2, 0.12, 0.20, 60.0)
	# Simple turntable plinth disc (stone cylinder) under the bust.
	return out
