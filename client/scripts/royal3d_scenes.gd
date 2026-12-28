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
const TURQ := Color(0.04, 0.62, 0.64)
const TURQ_LIGHT := Color(0.22, 0.84, 0.80)
const COBALT := Color(0.10, 0.34, 0.82)
const COBALT_LIGHT := Color(0.24, 0.52, 0.94)
const GOLD := Color(1.0, 0.80, 0.28)
const GOLD_DEEP := Color(0.88, 0.58, 0.14)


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
				Figures.add_citizen_body(mb5, Color(0.80, 0.64, 0.34))
				var leg5 := MeshBatch.new()
				Figures.add_soldier_leg(leg5)
				u.define_type("citizen", mb5.to_mesh("figure"), leg5.to_mesh("figure"), 0.58, [Vector2(0, 0.11), Vector2(0, -0.11)], "figure")
			"citizen_teal":
				var mb5t := MeshBatch.new()
				Figures.add_citizen_body(mb5t, Color(0.08, 0.56, 0.58))
				var leg5t := MeshBatch.new()
				Figures.add_soldier_leg(leg5t)
				u.define_type("citizen_teal", mb5t.to_mesh("figure"), leg5t.to_mesh("figure"), 0.58, [Vector2(0, 0.11), Vector2(0, -0.11)], "figure")
			"citizen_red":
				var mb5r := MeshBatch.new()
				Figures.add_citizen_body(mb5r, Color(0.68, 0.10, 0.14))
				var leg5r := MeshBatch.new()
				Figures.add_soldier_leg(leg5r)
				u.define_type("citizen_red", mb5r.to_mesh("figure"), leg5r.to_mesh("figure"), 0.58, [Vector2(0, 0.11), Vector2(0, -0.11)], "figure")
			"citizen_blue":
				var mb5b := MeshBatch.new()
				Figures.add_citizen_body(mb5b, Color(0.10, 0.26, 0.66))
				var leg5b := MeshBatch.new()
				Figures.add_soldier_leg(leg5b)
				u.define_type("citizen_blue", mb5b.to_mesh("figure"), leg5b.to_mesh("figure"), 0.58, [Vector2(0, 0.11), Vector2(0, -0.11)], "figure")
			"camel":
				var mb6 := MeshBatch.new()
				Figures.add_camel_body(mb6, CRIMSON)
				u.define_type("camel", mb6.to_mesh("figure"), null, 0.0, [], "figure")
			"commander":
				var mb7 := MeshBatch.new()
				Figures.add_commander_figure(mb7, CRIMSON, "turban", true)
				u.define_type("commander", mb7.to_mesh("figure"), null, 0.0, [], "figure")


static func build_city(stage, sim_data: Dictionary) -> Dictionary:
	stage.set_lighting_profile("world")
	stage.begin_scene()
	var mb := MeshBatch.new()
	var meta := _json_dict("res://assets/city/city_ground_world.json")
	var iso_min := Vector2(-1536, -352)
	var iso_size := Vector2(3072, 1536)
	if meta.has("iso_min"):
		iso_min = Vector2(float(meta["iso_min"][0]), float(meta["iso_min"][1]))
	if meta.has("iso_size"):
		iso_size = Vector2(float(meta["iso_size"][0]), float(meta["iso_size"][1]))
	# Full lush painted ground covering outer gardens + canal ring.
	mb.add_ground_plane("ground", iso_min, iso_size, 0.02, 3, Vector2(-6, 18), Vector2(-6, 18))
	# Deep emerald base far beyond the painted ground so no void ever shows.
	mb.add_box("foliage", Vector3(6.0, -0.14, 6.0), Vector3(90.0, 0.12, 90.0), Color(0.05, 0.27, 0.11), 0.0, 1.0, 1.0)
	# Authoritative building levels (visual height/detail only).
	var levels: Dictionary = {}
	for b in sim_data.get("buildings", []):
		levels[str(b.get("kind", ""))] = int(b.get("level", 1))
	# --- Hero royal buildings at authoritative city-grid positions ---
	var bpos := {
		"keep": Vector2(6.0, 5.0), "farm": Vector2(3.0, 3.0), "lumber_mill": Vector2(8.0, 3.0),
		"quarry": Vector2(8.0, 8.0), "gold_mine": Vector2(3.0, 7.0), "barracks": Vector2(5.0, 8.0),
	}
	for b in sim_data.get("buildings", []):
		if b is Dictionary:
			var bk := str(b.get("kind", ""))
			if bpos.has(bk):
				bpos[bk] = Vector2(float(b.get("pos_x", bpos[bk].x)), float(b.get("pos_y", bpos[bk].y)))
	Models.add_keep(mb, Vector3(bpos["keep"].x, 0.0, bpos["keep"].y), 1.58)
	Models.add_farm(mb, Vector3(bpos["farm"].x, 0.0, bpos["farm"].y), 1.32)
	Models.add_lumber_mill(mb, Vector3(bpos["lumber_mill"].x, 0.0, bpos["lumber_mill"].y), 1.26)
	Models.add_quarry(mb, Vector3(bpos["quarry"].x, 0.0, bpos["quarry"].y), 1.18)
	Models.add_gold_mine(mb, Vector3(bpos["gold_mine"].x, 0.0, bpos["gold_mine"].y), 1.26)
	Models.add_barracks(mb, Vector3(bpos["barracks"].x, 0.0, bpos["barracks"].y), 1.30)
	# --- Dense royal quarters: domed houses, villas, bazaars inside the walls ---
	var houses := [
		[7.45, 4.30, 2.05, "dome"], [3.85, 2.70, 1.95, "gable"], [9.05, 5.15, 1.75, "gable"],
		[2.10, 5.15, 1.80, "dome"], [7.50, 7.35, 1.75, "dome"], [2.25, 8.60, 1.75, "gable"],
		[9.35, 8.65, 1.65, "dome"], [4.75, 1.72, 1.65, "dome"], [1.85, 6.85, 1.60, "dome"],
		[6.70, 9.25, 1.50, "gable"],
	]
	for h in houses:
		Models.add_house(mb, Vector3(float(h[0]), 0.0, float(h[1])), float(h[2]) * 0.86, str(h[3]))
	# --- Grand fountains & plaza gardens ---
	Models.add_fountain(mb, Vector3(7.75, 0.0, 6.55), 0.88)
	Models.add_fountain(mb, Vector3(3.85, 0.0, 5.75), 0.58)
	# Bazaars / markets with striped awnings
	Models.add_market(mb, Vector3(4.10, 0.0, 6.55), 0.98)
	Models.add_market(mb, Vector3(8.60, 0.0, 5.95), 0.86)
	# Ceremonial carpets in royal plaza
	for cpt in [[5.25, 6.35, 0.80, 0.44, 0.52, 0.44], [4.55, 5.20, 0.50, 0.30, 0.50, 0.12], [6.25, 6.95, 0.62, 0.34, 0.12, 0.42]]:
		var rp := Vector3(float(cpt[0]), 0.05, float(cpt[1]))
		mb.add_box("fabric", rp, Vector3(float(cpt[2]), 0.025, float(cpt[3])), Color(0.62, 0.06, 0.10), 0.12)
		mb.add_box("gold", rp + Vector3(0, 0.014, 0), Vector3(float(cpt[2]) * 0.72, 0.015, float(cpt[3]) * 0.56), Color(0.95, 0.74, 0.26), 0.12)
		mb.add_box("glaze", rp + Vector3(0, 0.022, 0), Vector3(float(cpt[2]) * 0.38, 0.012, float(cpt[3]) * 0.30), Color(0.08, 0.55, 0.58), 0.12)
	# --- City walls (perimeter x/y = 1..10) with twin gates, corner + mid towers ---
	var wall_h := 0.64
	Models.add_wall_segment(mb, Vector3(1.0, 0, 10.0), Vector3(5.10, 0, 10.0), wall_h, 0.20)
	Models.add_wall_segment(mb, Vector3(5.90, 0, 10.0), Vector3(10.0, 0, 10.0), wall_h, 0.20)
	Models.add_wall_segment(mb, Vector3(1.0, 0, 1.0), Vector3(10.0, 0, 1.0), wall_h, 0.20)
	Models.add_wall_segment(mb, Vector3(1.0, 0, 1.0), Vector3(1.0, 0, 10.0), wall_h, 0.20)
	Models.add_wall_segment(mb, Vector3(10.0, 0, 1.0), Vector3(10.0, 0, 5.10), wall_h, 0.20)
	Models.add_wall_segment(mb, Vector3(10.0, 0, 5.90), Vector3(10.0, 0, 10.0), wall_h, 0.20)
	Models.add_gatehouse(mb, Vector3(5.5, 0, 10.0), 0.92, 0.0)
	Models.add_gatehouse(mb, Vector3(10.0, 0, 5.5), 0.84, PI * 0.5)
	for corner in [Vector3(1.0, 0, 1.0), Vector3(10.0, 0, 1.0), Vector3(1.0, 0, 10.0), Vector3(10.0, 0, 10.0)]:
		Models.add_tower(mb, corner, 0.48, 1.12, "dome", Models.COBALT if corner.x + corner.z > 15.0 else Models.TURQ)
	# Mid-wall towers with royal-blue domes & minarets
	for mt in [Vector3(3.2, 0, 10.0), Vector3(7.8, 0, 10.0), Vector3(10.0, 0, 3.2), Vector3(10.0, 0, 7.8)]:
		Models.add_tower(mb, mt, 0.27, 0.78, "dome", Models.COBALT_LIGHT)
	for mn in [Vector3(1.35, 0, 1.35), Vector3(9.65, 0, 9.65), Vector3(1.35, 0, 9.65), Vector3(9.65, 0, 1.35)]:
		Models.add_minaret(mb, mn, 0.085, 1.55)
	# --- Lush gardens inside walls: flowers, cypress, palms, fruit trees ---
	for fb in [[3.05, 4.45], [6.95, 2.55], [8.45, 3.20], [3.45, 8.15], [7.70, 8.95]]:
		Models.add_flower_bed(mb, Vector3(float(fb[0]), 0, float(fb[1])), 1.0)
	for cp in [[2.35, 2.05], [8.85, 2.10], [2.20, 8.75], [9.05, 8.85], [9.5, 7.6]]:
		Models.add_tree(mb, Vector3(float(cp[0]), 0, float(cp[1])), 1.15, "cypress")
	for tp in [[2.55, 5.15], [4.55, 8.85], [7.4, 2.2], [8.65, 8.55]]:
		Models.add_tree(mb, Vector3(float(tp[0]), 0, float(tp[1])), 1.02, "flower" if int(abs(float(tp[0]) * 7.0)) % 2 == 0 else "oak")
	for pp in [[9.65, 2.15], [1.75, 8.35], [9.35, 3.85], [3.45, 1.55]]:
		Models.add_tree(mb, Vector3(float(pp[0]), 0, float(pp[1])), 1.16, "palm")
	for bp in [[2.95, 4.45], [6.85, 2.45], [4.30, 5.85], [8.35, 6.15], [3.05, 8.05], [6.05, 3.20], [3.55, 2.65], [8.65, 3.90], [5.05, 9.10], [4.6, 4.0]]:
		Models.add_bush(mb, Vector3(float(bp[0]), 0, float(bp[1])), 1.20, true)
	# --- Royal canal ring (real animated 3D water) + marble bridges ---
	mb.add_water_quad("water", 10.86, 0.0, 12.18, 12.18, 0.075)
	mb.add_water_quad("water", 0.0, 10.86, 10.86, 12.18, 0.075)
	# Canal stone embankment kerbs
	for kb in [[11.0, 0.0, 12.04, 0.16], [11.0, 10.5, 12.04, 10.66], [0.0, 11.0, 0.16, 12.04], [10.5, 11.0, 10.66, 12.04]]:
		var kcx := (float(kb[0]) + float(kb[2])) * 0.5
		var kcz := (float(kb[1]) + float(kb[3])) * 0.5
		mb.add_box("surface", Vector3(kcx, 0.16, kcz), Vector3(maxf(0.16, float(kb[2]) - float(kb[0])), 0.24, maxf(0.16, float(kb[3]) - float(kb[1]))), Models.MARBLE)
	Models.add_bridge(mb, Vector3(11.52, 0.0, 5.5), 0.92, true)
	Models.add_bridge(mb, Vector3(5.5, 0.0, 11.52), 0.92, false)
	# --- Living outer environs: lush palms, gardens, pavilion, caravanserai, fields ---
	var palm_outer := [
		[-0.9, 12.9], [0.9, 13.6], [1.8, 14.3], [6.8, 13.6], [8.4, 13.2], [11.4, 12.9],
		[12.7, 11.4], [13.5, 9.8], [13.7, 7.6], [13.4, 3.4], [13.2, 1.4], [12.9, -0.6],
		[-1.1, 10.6], [-1.3, 7.8], [-1.2, 5.0], [-1.4, 2.0], [-0.6, -0.8], [2.2, -1.1],
		[9.6, -1.2], [12.2, -1.0], [4.2, 13.9], [5.2, 14.1], [10.2, 13.9], [14.0, 5.6],
		[14.1, 2.6], [-1.7, 12.4], [2.9, 12.6], [7.9, 12.4], [-1.6, 0.2], [0.4, 14.4],
		[-3.4, 14.6], [15.4, 14.4], [15.8, 11.2], [15.8, 6.6], [15.6, 2.2], [15.2, -1.6],
		[-3.8, 10.4], [-4.2, 6.8], [-4.0, 3.4], [-3.6, -0.6], [-1.8, -3.4], [2.4, -3.8],
		[6.8, -3.6], [11.2, -3.8], [15.0, -3.0], [-4.6, 15.6], [4.0, 16.4], [10.4, 16.2],
		[16.6, 8.6], [16.4, 4.4], [-4.8, 12.4], [0.2, -4.2], [13.4, 15.8], [16.8, 12.8],
	]
	for op in palm_outer:
		Models.add_tree(mb, Vector3(float(op[0]), -0.02, float(op[1])), 1.12, "palm")
	for op2 in [[1.8, 13.8], [8.8, 14.0], [13.8, 4.6], [-1.5, 3.2], [-1.6, 8.6], [12.6, 12.0], [14.0, 8.4], [3.4, 14.6], [11.6, 14.4]]:
		Models.add_tree(mb, Vector3(float(op2[0]), -0.02, float(op2[1])), 1.0, "flower" if int(abs(float(op2[0]) * 5.0)) % 2 == 0 else "cypress")
		Models.add_bush(mb, Vector3(float(op2[0]) + 0.7, -0.02, float(op2[1]) + 0.4), 1.15, true)
		Models.add_bush(mb, Vector3(float(op2[0]) - 0.6, -0.02, float(op2[1]) - 0.3), 1.0, true)
	# Small garden pavilions outside gates (domed chhatri)
	for pav in [Vector3(14.2, -0.02, 10.4), Vector3(14.6, -0.02, 0.8), Vector3(-1.8, -0.02, 6.4)]:
		mb.add_box("surface", pav + Vector3(0, 0.10, 0), Vector3(1.25, 0.20, 1.25), Models.MARBLE)
		for cx in [-0.42, 0.42]:
			for cz in [-0.42, 0.42]:
				mb.add_cyl("glaze", pav + Vector3(cx, 0.20, cz), 0.075, 0.065, 0.62, 8, Models.TURQ_LIGHT, true)
				mb.add_dome("gold", pav + Vector3(cx, 0.84, cz), 0.075, 0.09, Models.GOLD, 6, false)
		mb.add_dome("glaze", pav + Vector3(0, 0.82, 0), 0.52, 0.62, Models.COBALT, 12, true)
		mb.add_cyl("gold", pav + Vector3(0, 1.42, 0), 0.045, 0.02, 0.26, 6, Models.GOLD, true)
	# Caravanserai / outer houses moved beyond the canal
	Models.add_house(mb, Vector3(3.6, -0.02, 14.1), 1.12, "dome")
	Models.add_house(mb, Vector3(8.2, -0.02, 14.2), 1.06, "gable")
	Models.add_house(mb, Vector3(14.35, -0.02, 3.9), 1.06, "dome")
	# Colorful flags over the walls, gates, towers, bridges and pavilions
	for fp in [[2.75, 9.35, "flag_crimson"], [7.75, 9.35, "flag_turq"], [2.55, 3.25, "flag_navy"], [8.55, 1.45, "flag_crimson"], [3.45, 1.45, "flag_turq"], [1.45, 6.55, "flag_navy"]]:
		Models.add_flag_pole(mb, Vector3(float(fp[0]), 0.0, float(fp[1])), 1.65, str(fp[2]))
	for fp2 in [[7.35, 4.30], [3.85, 2.70], [5.45, 8.15], [6.75, 2.35], [2.15, 5.15]]:
		Models.add_flag_pole_color(mb, Vector3(float(fp2[0]) + 0.50, 0.0, float(fp2[1]) + 0.10), 1.35, "flag_turq" if int(float(fp2[0]) * 10.0) % 2 == 0 else "flag_navy")
	for gb in [[4.45, 11.65], [6.55, 11.65], [10.15, 4.55], [10.15, 6.45], [4.6, 10.35], [6.4, 10.35], [9.65, 4.7], [9.65, 6.3]]:
		Models.add_flag_pole_color(mb, Vector3(float(gb[0]), 0.34, float(gb[1])), 1.42, "flag_crimson" if int(float(gb[0]) * 3.0) % 2 == 0 else "flag_navy")
	# Lantern posts with warm emissive lanterns across plazas, gates and bridges
	for lp in [[4.35, 9.35], [6.65, 9.35], [9.35, 4.20], [9.35, 6.75], [5.0, 1.35], [7.2, 1.35], [3.15, 5.15], [8.05, 4.95], [11.1, 4.7], [11.1, 6.3], [4.7, 11.1], [6.3, 11.1], [11.95, 4.7], [11.95, 6.3], [4.7, 11.95], [6.3, 11.95]]:
		var lp3 := Vector3(float(lp[0]), 0, float(lp[1]))
		mb.add_cyl("wood", lp3, 0.05, 0.04, 1.05, 6, Models.WOOD_DARK, true)
		mb.add_cyl("gold", lp3 + Vector3(0, 1.0, 0), 0.10, 0.06, 0.06, 6, Models.GOLD, false)
		mb.add_box("emissive", lp3 + Vector3(0, 1.12, 0), Vector3(0.17, 0.22, 0.17), Color(1.0, 0.82, 0.42))
		mb.add_dome("gold", lp3 + Vector3(0, 1.25, 0), 0.12, 0.10, Models.GOLD, 6, false)
	# Stalls, cargo, well, statue
	for cr in [[4.75, 7.05], [3.35, 5.80], [8.15, 6.35], [5.30, 7.25]]:
		mb.add_box("wood", Vector3(float(cr[0]), 0.16, float(cr[1])), Vector3(0.32, 0.30, 0.30), Models.WOOD, 0.3)
	mb.add_lathe("surface", Vector3(5.35, 0.18, 6.45), [Vector2(0.36, 0.0), Vector2(0.32, 0.28), Vector2(0.15, 0.44)], 10, Models.MARBLE, true)
	mb.add_lathe("gold", Vector3(5.35, 0.62, 6.45), [Vector2(0.15, 0.0), Vector2(0.11, 0.42), Vector2(0.07, 0.78), Vector2(0.03, 0.92)], 8, Models.GOLD, true)
	mb.add_dome("glaze", Vector3(5.35, 1.10, 6.45), 0.14, 0.20, Models.COBALT, 8, false)
	# Commit merged geometry.
	var ground_mat: ShaderMaterial = stage.make_ground_material("res://assets/city/city_ground_world.png", 0.10)
	var out := _commit(stage, mb, {"ground": ground_mat})
	# Real 3D particles: chimney smoke, torch fire, fountain glints, gold dust, petals.
	stage.make_particles("smoke", Vector3(7.35, 1.30, 4.30), 7, 2.4, 0.34, 0.38, 16.0)
	stage.make_particles("smoke", Vector3(3.85, 1.05, 2.70), 6, 2.2, 0.30, 0.34, 16.0)
	stage.make_particles("fire", Vector3(4.95, 0.60, 10.5), 8, 0.7, 0.20, 0.30, 22.0)
	stage.make_particles("fire", Vector3(6.05, 0.60, 10.5), 8, 0.7, 0.20, 0.30, 22.0)
	stage.make_particles("spark", Vector3(6.95, 0.95, 5.85), 8, 1.2, 0.15, 0.55, 34.0)
	stage.make_particles("dust", Vector3(6.95, 0.35, 5.85), 4, 1.8, 0.22, 0.22, 60.0)
	stage.make_particles("spark", Vector3(3.85, 0.55, 5.75), 5, 1.1, 0.13, 0.45, 30.0)
	stage.make_particles("fire", Vector3(11.52, 0.55, 5.0), 5, 0.8, 0.18, 0.26, 18.0)
	# Animated 3D citizens / guards / camels / horses (MultiMesh).
	_define_unit_types(stage, ["soldier", "citizen", "citizen_teal", "citizen_red", "citizen_blue", "camel", "archer", "cavalry"])
	return {"meshes": out.size(), "levels": levels}


static func build_map(stage, map_data: Dictionary) -> Dictionary:
	stage.set_lighting_profile("world")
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
				Models.add_player_city(mb, base, 1.34, 10, fi, true)
				Models.add_fountain(mb, base + Vector3(1.18, 0, 1.02), 0.48)
				city_count += 1
			"player_city":
				var sz := 0.90 + minf(float(lvl), 7.0) * 0.046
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
	var tree_cap := 205
	var placed := 0
	var feat_points: Array = []
	for f3 in features:
		if f3 is Dictionary:
			feat_points.append(Vector2(float(f3.get("x", 0)) + 0.5, float(f3.get("y", 0)) + 0.5))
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
		var cell_p := Vector2(float(px) + 0.5, float(py) + 0.5)
		var near_feat := false
		for fp0 in feat_points:
			if cell_p.distance_squared_to(fp0) < 1.9 * 1.9:
				near_feat = true
				break
		if near_feat:
			continue
		var hv := (px * 37 + py * 53 + px * py * 7) % 100
		var pos := Vector3(float(px) + 0.15 + float((px * 13) % 7) * 0.10, 0.0, float(py) + 0.15 + float((py * 11) % 7) * 0.10)
		if t4 == 4 or t4 == 3:
			if hv < 46:
				var kind_t := "cypress" if hv % 4 == 0 else ("oak" if hv % 4 == 1 else ("palm" if hv % 4 == 2 else "flower"))
				Models.add_tree(mb, pos, 0.52 + float(hv % 4) * 0.06, kind_t)
				placed += 1
			elif hv < 72:
				Models.add_bush(mb, pos, 0.72, hv % 3 == 0)
		elif t4 == 5:
			if hv < 18:
				Models.add_tree(mb, pos, 0.56, "palm")
				placed += 1
			elif hv < 28:
				Models.add_bush(mb, pos, 0.66, hv % 6 == 0)
			elif hv < 34:
				Models.add_rock(mb, pos, 0.55)
		elif t4 == 6:
			if hv < 22:
				Models.add_tree(mb, pos, 0.54, "cypress")
				placed += 1
	# Extra oasis palms/convoys near roads are covered by features.
	var ground_mat: ShaderMaterial = stage.make_ground_material("res://assets/map/world_ground.png", 0.12)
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
	_define_unit_types(stage, ["soldier", "archer", "cavalry", "barbarian", "camel", "commander"])
	return {"meshes": out.size(), "cities": city_count}


static func build_commander_bust(stage, variant: int) -> Array:
	# Original royal portrait scene: chest-up 3D commander bust framed against
	# a dark iwan arch with crimson drapery, gold arcature, braziers and
	# dramatic warm key + cool rim lighting. Matte cloth/stone, metallic steel
	# and antique gold keep the presentation serious and sculptural.
	stage.set_lighting_profile("portrait")
	stage.begin_scene()
	var mb := MeshBatch.new()
	var accent: Color = [Color(0.46, 0.08, 0.10), Color(0.10, 0.16, 0.30), Color(0.10, 0.30, 0.27), Color(0.34, 0.20, 0.12)][variant % 4]
	var hat: String = "turban" if variant % 2 == 0 else "helmet"
	var beard: Color = [Color(0.15, 0.10, 0.075), Color(0.19, 0.14, 0.10), Color(0.42, 0.40, 0.37), Color(0.11, 0.08, 0.06)][variant % 4]
	var skin: Color = [Color(0.66, 0.47, 0.34), Color(0.60, 0.42, 0.31), Color(0.70, 0.50, 0.36), Color(0.55, 0.38, 0.27)][variant % 4]
	Figures.add_commander_bust(mb, accent, hat, beard, skin, 1.0)
	var d_gold := Color(0.44, 0.34, 0.17)
	var d_gold_hi := Color(0.66, 0.52, 0.26)
	var d_crimson := Color(0.26, 0.045, 0.055)
	var d_crimson_hi := Color(0.37, 0.075, 0.085)
	# --- Deep iwan back wall + recessed dark arch niche ---
	mb.add_quad("surface", Vector3(-2.35, -0.6, -3.6), Vector3(-2.35, 5.2, -3.6), Vector3(-2.35, 5.2, 3.6), Vector3(-2.35, -0.6, 3.6), Color(0.060, 0.062, 0.068), Color(0.092, 0.086, 0.082), true)
	mb.add_quad("surface", Vector3(-2.27, 0.20, -0.98), Vector3(-2.27, 3.35, -0.98), Vector3(-2.27, 3.35, 0.98), Vector3(-2.27, 0.20, 0.98), Color(0.055, 0.068, 0.085), Color(0.082, 0.088, 0.100), true)
	# Engraved royal halo rings behind the head (muted antique gold).
	mb.add_torus("surface", Vector3(-2.21, 2.62, 0.0), 1.00, 0.030, Color(0.42, 0.33, 0.15), 40, 6, Vector3(0.0, 0.0, PI * 0.5))
	mb.add_torus("surface", Vector3(-2.21, 2.62, 0.0), 0.84, 0.018, Color(0.32, 0.25, 0.12), 36, 5, Vector3(0.0, 0.0, PI * 0.5))
	for ri in 16:
		var ra: float = TAU * float(ri) / 16.0
		var rr0: float = 0.87
		var rr1: float = 0.96 if ri % 2 == 0 else 0.92
		mb.add_box_rot("surface", Vector3(-2.215, 2.62 + sin(ra) * (rr0 + rr1) * 0.5, cos(ra) * (rr0 + rr1) * 0.5), Vector3(0.04, 0.026, rr1 - rr0), Color(0.38, 0.30, 0.14), Vector3(-ra, 0.0, 0.0), 1.0, 0.92)
	# Gold arch frame: verticals + pointed diagonals + floor plinth line.
	for az in [-1.02, 1.02]:
		mb.add_box("gold", Vector3(-2.22, 1.95, az), Vector3(0.09, 3.25, 0.070), d_gold, 0.0, 1.10, 0.92)
		mb.add_box("gold", Vector3(-2.23, 1.95, az), Vector3(0.05, 3.25, 0.022), d_gold_hi, 0.0, 1.0, 1.0)
	for side: float in [-1.0, 1.0]:
		mb.add_box_rot("gold", Vector3(-2.22, 3.78, side * 0.50), Vector3(0.09, 0.080, 1.52), d_gold, Vector3(side * 0.86, 0.0, 0.0), 1.08, 0.92)
		mb.add_box_rot("gold", Vector3(-2.23, 3.77, side * 0.50), Vector3(0.05, 0.028, 1.48), d_gold_hi, Vector3(side * 0.86, 0.0, 0.0), 1.0, 1.0)
	mb.add_box("gold", Vector3(-2.22, 4.38, 0), Vector3(0.10, 0.11, 0.24), d_gold_hi, 0.0, 1.05, 1.0)
	# --- Heavy crimson drapery: deep vertical folds framing the figure ---
	for side: float in [-1.0, 1.0]:
		for fi in 4:
			var dz: float = side * (1.22 + float(fi) * 0.21)
			var dx: float = -2.06 + 0.05 * sin(float(fi) * 1.9 + side)
			var fcol: Color = d_crimson if fi % 2 == 0 else d_crimson_hi
			mb.add_cyl("fabric", Vector3(dx, -0.4, dz), 0.135, 0.118, 5.35, 10, fcol, false)
			if fi < 3:
				mb.add_cyl("fabric", Vector3(dx - 0.12, -0.4, dz + side * 0.105), 0.105, 0.092, 5.35, 9, d_crimson, false)
		# Gold curtain valance + tie-back braid.
		mb.add_box("gold", Vector3(-2.02, 4.60, side * 1.52), Vector3(0.18, 0.14, 1.05), d_gold, 0.0, 1.05, 0.94)
		mb.add_torus("gold", Vector3(-2.00, 1.50, side * 1.48), 0.24, 0.05, d_gold, 18, 7, Vector3(0.0, PI * 0.5, 0.0), 0.0, TAU, 1.0, d_gold_hi)
	# Asymmetric crimson drape panel on the far left wall for balance.
	for fi in 3:
		mb.add_cyl("fabric", Vector3(-2.04, -0.4, -1.02 - float(fi) * 0.13), 0.12, 0.105, 5.35, 10, d_crimson if fi % 2 == 0 else d_crimson_hi, false)
	mb.add_torus("gold", Vector3(-2.00, 1.55, -1.10), 0.22, 0.045, d_gold, 18, 6, Vector3(0.0, PI * 0.5, 0.0), 0.0, TAU, 1.0, d_gold_hi)
	# --- Low stone dais edge (mostly below frame) ---
	mb.add_box("surface", Vector3(-0.3, 0.02, 0), Vector3(2.6, 0.12, 4.4), Color(0.18, 0.17, 0.15), 0.0, 1.0, 0.9)
	# --- Braziers with warm bowls at the frame edges ---
	for bz in [-1.12, 1.12]:
		mb.add_lathe("gold", Vector3(0.72, 0.62, bz), [Vector2(0.09, 0.0), Vector2(0.18, 0.09), Vector2(0.21, 0.22), Vector2(0.18, 0.27)], 12, d_gold, true, false)
		mb.add_torus("gold", Vector3(0.72, 0.88, bz), 0.18, 0.030, d_gold_hi, 16, 6, Vector3(0.0, 0.0, 0.0), 0.0, TAU, 1.0, d_gold_hi)
		mb.add_box("emissive", Vector3(0.72, 0.90, bz), Vector3(0.18, 0.05, 0.18), Color(1.0, 0.66, 0.28))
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
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if mat_name in ["figure", "gold", "fabric", "glaze", "steel"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stage.scene_root.add_child(mi)
		out.append(mi)
	# Cinematic portrait lighting: warm key, cool rim, warm low kicker, hair light.
	var key := OmniLight3D.new()
	key.name = "PortraitKey"
	key.position = Vector3(3.3, 3.15, 1.55)
	key.light_color = Color(1.0, 0.86, 0.68)
	key.light_energy = 2.7
	key.omni_range = 16.0
	key.omni_attenuation = 0.85
	stage.scene_root.add_child(key)
	var rim := OmniLight3D.new()
	rim.name = "PortraitRim"
	rim.position = Vector3(-1.55, 3.55, -1.95)
	rim.light_color = Color(0.36, 0.64, 0.96)
	rim.light_energy = 2.6
	rim.omni_range = 14.0
	rim.omni_attenuation = 0.85
	stage.scene_root.add_child(rim)
	var kick := OmniLight3D.new()
	kick.name = "PortraitKick"
	kick.position = Vector3(2.0, 1.65, -1.85)
	kick.light_color = Color(1.0, 0.68, 0.40)
	kick.light_energy = 1.1
	kick.omni_range = 11.0
	stage.scene_root.add_child(kick)
	var hair := OmniLight3D.new()
	hair.name = "PortraitHair"
	hair.position = Vector3(0.2, 4.6, 0.5)
	hair.light_color = Color(1.0, 0.84, 0.66)
	hair.light_energy = 1.0
	hair.omni_range = 10.0
	stage.scene_root.add_child(hair)
	# Warm braziers + floating dust motes.
	stage.make_particles("fire", Vector3(0.72, 0.96, -1.12), 8, 0.9, 0.22, 0.34, 18.0)
	stage.make_particles("fire", Vector3(0.72, 0.96, 1.12), 8, 0.9, 0.22, 0.34, 18.0)
	stage.make_particles("spark", Vector3(0.2, 2.4, 0.4), 8, 2.2, 0.10, 0.16, 60.0)
	return out
