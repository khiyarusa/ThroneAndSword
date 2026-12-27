extends RefCounted
## Low-poly 3D crowd/march/battle unit manager (Art Pass 4).
## Each unit type = one body MultiMesh + one legs MultiMesh (2 draw calls
## total for any number of units); transforms update each frame with march
## bob and leg swing (real 3D skeletal-style articulation without rigs).

const MeshBatch = preload("res://scripts/mesh_batch.gd")

var stage = null
var types: Dictionary = {}
var time: float = 0.0


func setup(stage_ref) -> void:
	stage = stage_ref


func define_type(name: String, body_mesh: ArrayMesh, leg_mesh: ArrayMesh, hip_y: float, leg_offsets: Array, material_key: String = "surface") -> void:
	if types.has(name):
		return
	var body_mmi := MultiMeshInstance3D.new()
	body_mmi.name = "UnitBody_%s" % name
	var body_mm := MultiMesh.new()
	body_mm.transform_format = MultiMesh.TRANSFORM_3D
	body_mm.mesh = body_mesh
	body_mm.instance_count = 0
	body_mm.visible_instance_count = 0
	body_mmi.multimesh = body_mm
	body_mmi.material_override = stage.materials.get(material_key, stage.materials["surface"])
	body_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	stage.world.add_child(body_mmi)
	var leg_mmi: MultiMeshInstance3D = null
	var leg_mm: MultiMesh = null
	if leg_mesh != null:
		leg_mmi = MultiMeshInstance3D.new()
		leg_mmi.name = "UnitLegs_%s" % name
		leg_mm = MultiMesh.new()
		leg_mm.transform_format = MultiMesh.TRANSFORM_3D
		leg_mm.mesh = leg_mesh
		leg_mm.instance_count = 0
		leg_mm.visible_instance_count = 0
		leg_mmi.multimesh = leg_mm
		leg_mmi.material_override = stage.materials.get(material_key, stage.materials["surface"])
		leg_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		stage.world.add_child(leg_mmi)
	types[name] = {
		"body_mmi": body_mmi,
		"body_mm": body_mm,
		"leg_mmi": leg_mmi,
		"leg_mm": leg_mm,
		"hip_y": hip_y,
		"leg_offsets": leg_offsets,
		"instances": [],
		"capacity": 0,
		"leg_capacity": 0,
	}


func _ensure_capacity(t: Dictionary, need: int, legs_per: int) -> void:
	if need > int(t["capacity"]):
		var cap := maxi(need + 8, 16)
		t["body_mm"].instance_count = cap
		t["capacity"] = cap
	var need_legs := need * legs_per
	if t["leg_mm"] != null and need_legs > int(t["leg_capacity"]):
		var lcap := maxi(need_legs + 16, 32)
		t["leg_mm"].instance_count = lcap
		t["leg_capacity"] = lcap


func set_instances(name: String, list: Array) -> void:
	if not types.has(name):
		return
	var t: Dictionary = types[name]
	t["instances"] = list
	var leg_offsets: Array = t["leg_offsets"]
	var legs_per := leg_offsets.size() if t["leg_mm"] != null else 0
	_ensure_capacity(t, list.size(), legs_per)
	t["body_mm"].visible_instance_count = list.size()
	if t["leg_mm"] != null:
		t["leg_mm"].visible_instance_count = list.size() * legs_per
	_apply_transforms(t)


func _apply_transforms(t: Dictionary) -> void:
	var list: Array = t["instances"]
	var n := list.size()
	if n == 0:
		return
	var body_mm: MultiMesh = t["body_mm"]
	var leg_mm: MultiMesh = t["leg_mm"]
	var hip_y: float = t["hip_y"]
	var leg_offsets: Array = t["leg_offsets"]
	var legs_per := leg_offsets.size() if leg_mm != null else 0
	var scale_arr := PackedFloat32Array()
	scale_arr.resize(n)
	for i in n:
		var u: Dictionary = list[i]
		var pos: Vector3 = u.get("pos", Vector3.ZERO)
		var heading: float = float(u.get("heading", 0.0))
		var phase: float = float(u.get("phase", 0.0))
		var sc: float = float(u.get("scale", 1.0))
		var moving: float = float(u.get("moving", 1.0))
		var strike: float = float(u.get("strike", 0.0))
		var bob := absf(sin(time * 6.5 + phase)) * 0.022 * moving
		var sway := sin(time * 6.5 + phase) * 0.03 * moving
		var fwd := Vector3(cos(heading), 0, sin(heading))
		# attack lunge along facing axis
		var lunge := strike * 0.16
		var root_pos := pos + fwd * lunge + Vector3(0, bob, 0)
		var root_basis := Basis(Vector3.UP, -heading).rotated(Vector3.FORWARD, sway * 0.3)
		root_basis = root_basis.scaled_local(Vector3.ONE * sc)
		body_mm.set_instance_transform(i, Transform3D(root_basis, root_pos))
		if leg_mm != null and legs_per > 0:
			for li in legs_per:
				var off: Vector2 = leg_offsets[li]
				var swing_phase := phase + (0.0 if li % 2 == 0 else PI)
				var swing := sin(time * 6.5 + swing_phase) * 0.55 * moving
				var hip_local := Transform3D(Basis(Vector3.RIGHT, swing), Vector3(off.x, hip_y, off.y))
				var world_t := Transform3D(root_basis, pos + fwd * lunge) * hip_local
				leg_mm.set_instance_transform(i * legs_per + li, world_t)


func set_time(t: float) -> void:
	time = t
	for name in types.keys():
		_apply_transforms(types[name])


func update(delta: float) -> void:
	time += delta
	for name in types.keys():
		_apply_transforms(types[name])


func instance_count(name: String) -> int:
	if not types.has(name):
		return 0
	return types[name]["instances"].size()


func clear_all() -> void:
	for name in types.keys():
		set_instances(name, [])
