extends Node
## Live 3D royal stage for Art Pass 4: SubViewport + Node3D world + locked
## isometric orthographic camera + real directional sun/shadows + PBR-ish
## original shader materials + 3D particles. Used by city, world map, battle
## and orbit/turntable evidence. Weak-phone light: few materials, merged
## geometry, MultiMesh units, low particle counts.

const SURFACE_SHADER := "res://assets/3d/royal_surface.gdshader"
const GLAZE_SHADER := "res://assets/3d/royal_glaze.gdshader"
const FLAG_SHADER := "res://assets/3d/royal_flag.gdshader"
const WATER_SHADER := "res://assets/3d/royal_water.gdshader"
const GROUND_SHADER := "res://assets/3d/royal_ground.gdshader"
const TEX_SOFT := "res://assets/3d/soft_circle.png"
const TEX_SMOKE := "res://assets/3d/smoke_puff.png"
const TEX_FLAME := "res://assets/3d/flame_puff.png"
const TEX_SPARK := "res://assets/3d/spark_glint.png"

const CAM_PITCH := 30.0
const CAM_DIST := 42.0

var viewport: SubViewport
var world: Node3D
var camera: Camera3D
var sun: DirectionalLight3D
var fill_light: DirectionalLight3D
var env: WorldEnvironment
var materials: Dictionary = {}
var particle_materials: Dictionary = {}
var flag_materials: Dictionary = {}
var vp_size: Vector2i = Vector2i(1280, 720)
var quality: String = "weak"
var stats_triangles: int = 0
var stats_meshes: int = 0
var scene_root: Node3D = null
var units = null
var _built: bool = false
var _particles: Array = []
var frozen_time: float = -1.0


func begin_scene() -> Node3D:
	# Fresh content root under the persistent camera/lights/environment.
	var live_p: Array = []
	for pv in _particles:
		if is_instance_valid(pv):
			live_p.append(pv)
	_particles = live_p
	if scene_root != null:
		world.remove_child(scene_root)
		scene_root.queue_free()
	scene_root = Node3D.new()
	scene_root.name = "SceneContent"
	world.add_child(scene_root)
	units = null
	return scene_root


func set_active(active: bool) -> void:
	if viewport == null:
		return
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED


func _process(delta: float) -> void:
	if frozen_time >= 0.0:
		if units != null:
			units.set_time(frozen_time)
		return
	if units != null:
		units.update(delta)


func setup(size_px: Vector2i, tier: String = "weak") -> void:
	vp_size = size_px
	quality = tier
	process_priority = -10
	viewport = SubViewport.new()
	viewport.name = "Royal3DViewport"
	viewport.size = vp_size
	viewport.own_world_3d = true
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	viewport.use_hdr_2d = false
	add_child(viewport)
	world = Node3D.new()
	world.name = "Royal3DWorld"
	viewport.add_child(world)
	camera = Camera3D.new()
	camera.name = "IsoCamera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 0.1
	camera.far = 120.0
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.current = true
	world.add_child(camera)
	sun = DirectionalLight3D.new()
	sun.name = "RoyalSun"
	sun.rotation_degrees = Vector3(-50.0, -38.0, 0.0)
	sun.light_color = Color(1.0, 0.84, 0.64)
	sun.light_energy = 1.02
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 26.0
	sun.shadow_bias = 0.05
	sun.set("shadow_opacity", 0.66)
	sun.shadow_normal_bias = 1.6
	sun.light_specular = 0.55
	world.add_child(sun)
	fill_light = DirectionalLight3D.new()
	fill_light.name = "RoyalFill"
	fill_light.rotation_degrees = Vector3(-26.0, 140.0, 0.0)
	fill_light.light_color = Color(0.46, 0.64, 0.90)
	fill_light.light_energy = 0.18
	fill_light.shadow_enabled = false
	world.add_child(fill_light)
	env = WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.045, 0.125, 0.180, 1.0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.54, 0.58, 0.64)
	e.ambient_light_energy = 0.30
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 0.92
	e.adjustment_enabled = true
	e.adjustment_brightness = 1.0
	e.adjustment_contrast = 1.04
	e.adjustment_saturation = 0.86
	e.fog_enabled = true
	e.fog_light_color = Color(0.62, 0.66, 0.62)
	e.fog_light_energy = 0.55
	e.fog_density = 0.0035
	e.fog_sky_affect = 0.0
	env.environment = e
	world.add_child(env)
	# Weak-tier shadow atlas cap (light memory + fill cost).
	RenderingServer.directional_shadow_atlas_set_size(1024, true)
	_build_materials()
	_built = true


var _tracked_materials: Array = []


func _track_material(mat: Material) -> void:
	if mat != null and not _tracked_materials.has(mat):
		_tracked_materials.append(mat)


func freeze_at(t: float) -> void:
	# Pin every time-driven visual to a canonical timestamp for golden captures.
	frozen_time = t
	for mat in _tracked_materials:
		if mat is ShaderMaterial:
			var sm: ShaderMaterial = mat
			sm.set_shader_parameter("anim_time", t)
		elif mat is StandardMaterial3D:
			pass
	for i in _particles.size():
		var pv = _particles[i]
		if not is_instance_valid(pv):
			continue
		var p: CPUParticles3D = pv
		p.speed_scale = 0.0
		p.use_fixed_seed = true
		p.seed = 4242 + i
		p.preprocess = 0.85
	if units != null:
		units.set_time(t)


func set_lighting_profile(profile: String) -> void:
	if env == null:
		return
	var e: Environment = env.environment
	if profile == "portrait":
		sun.light_energy = 0.34
		sun.light_color = Color(1.0, 0.86, 0.70)
		fill_light.light_energy = 0.10
		e.background_color = Color(0.012, 0.030, 0.044, 1.0)
		e.ambient_light_color = Color(0.42, 0.48, 0.60)
		e.ambient_light_energy = 0.24
		e.adjustment_saturation = 0.94
		e.adjustment_contrast = 1.08
		e.adjustment_brightness = 0.98
		e.tonemap_exposure = 0.98
		e.fog_enabled = false
	else:
		sun.light_energy = 1.02
		sun.light_color = Color(1.0, 0.84, 0.64)
		fill_light.light_energy = 0.18
		e.background_color = Color(0.045, 0.125, 0.180, 1.0)
		e.ambient_light_color = Color(0.54, 0.58, 0.64)
		e.ambient_light_energy = 0.30
		e.adjustment_saturation = 0.86
		e.adjustment_contrast = 1.04
		e.adjustment_brightness = 1.0
		e.tonemap_exposure = 0.92
		e.fog_enabled = true


func _build_materials() -> void:
	var surf := ShaderMaterial.new()
	surf.shader = load(SURFACE_SHADER)
	surf.set_shader_parameter("roughness_base", 0.90)
	surf.set_shader_parameter("grain_strength", 0.14)
	surf.set_shader_parameter("course_scale", 4.0)
	surf.set_shader_parameter("masonry_amount", 0.72)
	materials["surface"] = surf
	var glaze := ShaderMaterial.new()
	glaze.shader = load(GLAZE_SHADER)
	glaze.set_shader_parameter("tile_scale", 7.0)
	glaze.set_shader_parameter("gold_amount", 0.30)
	materials["glaze"] = glaze
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1, 1, 1)
	gold.vertex_color_use_as_albedo = true
	gold.vertex_color_is_srgb = true
	gold.metallic = 0.48
	gold.roughness = 0.40
	gold.metallic_specular = 0.78
	gold.emission_enabled = true
	gold.emission = Color(0.40, 0.27, 0.08)
	gold.emission_energy_multiplier = 0.12
	materials["gold"] = gold
	var emissive := StandardMaterial3D.new()
	emissive.albedo_color = Color(1.0, 0.86, 0.55)
	emissive.vertex_color_use_as_albedo = true
	emissive.vertex_color_is_srgb = true
	emissive.emission_enabled = true
	emissive.emission = Color(1.0, 0.62, 0.22)
	emissive.emission_energy_multiplier = 2.0
	emissive.roughness = 0.5
	materials["emissive"] = emissive
	var water := ShaderMaterial.new()
	water.shader = load(WATER_SHADER)
	materials["water"] = water
	var enamel := ShaderMaterial.new()
	enamel.shader = load("res://assets/3d/royal_enamel.gdshader")
	materials["enamel"] = enamel
	for k in materials.keys():
		_track_material(materials[k])
	# Painted matte / satin buckets (foliage, fabric, figures) keep vertex paint
	# while still receiving real 3D sun + shadows.
	for pair in [["foliage", 0.95, 0.04, 0.0], ["fabric", 0.92, 0.05, 0.0], ["figure", 0.72, 0.16, 0.0], ["wood", 0.90, 0.04, 0.0], ["steel", 0.36, 0.55, 0.55]]:
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(1, 1, 1)
		sm.vertex_color_use_as_albedo = true
		sm.vertex_color_is_srgb = true
		sm.roughness = float(pair[1])
		sm.metallic = float(pair[3])
		sm.metallic_specular = float(pair[2])
		materials[str(pair[0])] = sm
		_track_material(sm)
	# Wind-animated royal flag buckets (one shared cloth shader per faction colour).
	for fp in [
		["flag_crimson", Color(0.78, 0.06, 0.10), Color(1.0, 0.78, 0.26), 0.0],
		["flag_navy", Color(0.08, 0.20, 0.62), Color(1.0, 0.78, 0.26), 1.7],
		["flag_turq", Color(0.04, 0.60, 0.64), Color(1.0, 0.78, 0.26), 3.1],
	]:
		var fm := ShaderMaterial.new()
		fm.shader = load(FLAG_SHADER)
		fm.set_shader_parameter("cloth_color", fp[1])
		fm.set_shader_parameter("trim_color", fp[2])
		fm.set_shader_parameter("phase", fp[3])
		fm.set_shader_parameter("wave_amp", 0.16)
		materials[str(fp[0])] = fm
		_track_material(fm)
	scene_root = null
	units = null


func flag_bucket(cloth: Color, trim: Color, phase: float = 0.0, amp: float = 0.13) -> String:
	# Each distinct cloth colour pair gets one shared shader material + one
	# merged cloth mesh bucket -> living wind-animated flags at 1 draw call.
	var key := "flag_%s_%s" % [cloth.to_html(false), trim.to_html(false)]
	if not materials.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = load(FLAG_SHADER)
		mat.set_shader_parameter("cloth_color", cloth)
		mat.set_shader_parameter("trim_color", trim)
		mat.set_shader_parameter("phase", phase)
		mat.set_shader_parameter("wave_amp", amp)
		materials[key] = mat
	return key


func make_ground_material(tex_path: String, cloud_strength: float = 0.16, tint: Color = Color(1, 1, 1)) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load(GROUND_SHADER)
	var tex: Texture2D = load(tex_path)
	mat.set_shader_parameter("albedo_tex", tex)
	mat.set_shader_parameter("cloud_strength", cloud_strength)
	mat.set_shader_parameter("tint", tint)
	_track_material(mat)
	return mat


func make_flag_material(cloth: Color, trim: Color, phase: float = 0.0, amp: float = 0.13) -> ShaderMaterial:
	var key := "%s_%s_%.1f_%.2f" % [cloth.to_html(), trim.to_html(), phase, amp]
	if flag_materials.has(key):
		return flag_materials[key]
	var mat := ShaderMaterial.new()
	mat.shader = load(FLAG_SHADER)
	mat.set_shader_parameter("cloth_color", cloth)
	mat.set_shader_parameter("trim_color", trim)
	mat.set_shader_parameter("phase", phase)
	mat.set_shader_parameter("wave_amp", amp)
	flag_materials[key] = mat
	_track_material(mat)
	return mat


func make_flag_node(mat: ShaderMaterial, mesh: ArrayMesh, pos: Vector3, shadow: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)
	return mi


func _particle_material(kind: String) -> StandardMaterial3D:
	if particle_materials.has(kind):
		return particle_materials[kind]
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.disable_receive_shadows = true
	match kind:
		"smoke":
			mat.albedo_texture = load(TEX_SMOKE)
			mat.albedo_color = Color(0.84, 0.82, 0.80, 0.58)
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		"fire":
			mat.albedo_texture = load(TEX_FLAME)
			mat.albedo_color = Color(1.0, 0.86, 0.62, 1.0)
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		"spark":
			mat.albedo_texture = load(TEX_SPARK)
			mat.albedo_color = Color(1.0, 0.88, 0.55, 1.0)
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		"dust":
			mat.albedo_texture = load(TEX_SOFT)
			mat.albedo_color = Color(0.86, 0.74, 0.54, 0.42)
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		_:
			mat.albedo_texture = load(TEX_SOFT)
			mat.albedo_color = Color(1, 1, 1, 0.7)
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	particle_materials[kind] = mat
	return mat


func make_particles(kind: String, pos: Vector3, amount: int = 8, lifetime: float = 1.6, size: float = 0.28, vel: float = 0.45, spread_deg: float = 18.0, color: Color = Color(-1, 0, 0), scale_max: float = 1.6) -> CPUParticles3D:
	if quality == "weak":
		amount = maxi(3, int(round(float(amount) * 0.7)))
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = amount
	p.lifetime = lifetime
	p.randomness = 0.45
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.05
	p.direction = Vector3(0, 1, 0)
	p.spread = spread_deg
	p.initial_velocity_min = vel * 0.55
	p.initial_velocity_max = vel * 1.20
	p.gravity = Vector3(0.03, 0.10, 0.0) if kind == "smoke" or kind == "dust" else Vector3(0, 0.15, 0)
	p.scale_amount_min = size * 0.75
	p.scale_amount_max = size * scale_max
	p.angular_velocity_min = -20.0
	p.angular_velocity_max = 20.0
	p.damping_min = 0.12
	p.damping_max = 0.4
	var mesh := QuadMesh.new()
	mesh.size = Vector2(1.0, 1.0)
	var mat := _particle_material(kind).duplicate() as StandardMaterial3D
	if color.r >= 0.0:
		mat.albedo_color = color
	mesh.material = mat
	p.mesh = mesh
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	if kind == "fire" or kind == "spark":
		ramp.set_color(0, Color(1.0, 0.95, 0.75, 1))
		ramp.set_color(1, Color(1.0, 0.35, 0.08, 0))
	elif kind == "smoke":
		ramp.set_color(0, Color(1.0, 0.96, 0.92, 0.85))
		ramp.set_color(1, Color(0.7, 0.72, 0.76, 0.0))
	p.color_ramp = ramp
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if p.get("visibility_aabb") != null:
		p.set("visibility_aabb", AABB(Vector3(-3, -2, -3), Vector3(6, 6, 6)))
	if scene_root != null:
		scene_root.add_child(p)
	else:
		world.add_child(p)
	_particles.append(p)
	return p


func set_iso_camera(cam_iso: Vector2, zoom: float, target_height_offset: float = 0.0) -> void:
	# Matches the 2D iso projection: screen = size/2 + (iso - cam_iso) * zoom,
	# with iso = ((x - z) * 64, (x + z + 1) * 32). Works for city (12x12) and
	# world map (40x40) alike.
	var tx0 := 0.5 * (cam_iso.x / 64.0 + cam_iso.y / 32.0 - 1.0)
	var tz0 := 0.5 * (-cam_iso.x / 64.0 + cam_iso.y / 32.0 - 1.0)
	var target := Vector3(tx0, target_height_offset, tz0)
	var phi := deg_to_rad(CAM_PITCH)
	var cphi := cos(phi)
	var sphi := sin(phi)
	var dir := Vector3(cphi / sqrt(2.0), sphi, cphi / sqrt(2.0))
	camera.position = target + dir * CAM_DIST
	camera.look_at(target, Vector3.UP)
	camera.size = float(vp_size.y) / (64.0 * sqrt(2.0) * maxf(zoom, 0.05))


func orbit_camera(center: Vector3, azimuth_deg: float, pitch_deg: float = 28.0, dist: float = 34.0, ortho_size: float = 8.5) -> void:
	var az := deg_to_rad(azimuth_deg)
	var ph := deg_to_rad(pitch_deg)
	var dir := Vector3(cos(ph) * cos(az), sin(ph), cos(ph) * sin(az))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position = center + dir * dist
	camera.look_at(center, Vector3.UP)
	camera.size = ortho_size


func get_texture() -> Texture2D:
	return viewport.get_texture() if viewport != null else null


func count_stats() -> Dictionary:
	var tris := 0
	var meshes := 0
	var nodes: Array = world.find_children("*", "MeshInstance3D", true, false)
	for n in nodes:
		var mi: MeshInstance3D = n
		meshes += 1
		if mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(s)
				if arr.size() > Mesh.ARRAY_INDEX and arr[Mesh.ARRAY_INDEX] != null:
					tris += int(arr[Mesh.ARRAY_INDEX].size() / 3)
	stats_meshes = meshes
	stats_triangles = tris
	var mm_nodes: Array = world.find_children("*", "MultiMeshInstance3D", true, false)
	for n in mm_nodes:
		var mmi: MultiMeshInstance3D = n
		meshes += 1
		if mmi.multimesh != null and mmi.multimesh.mesh != null:
			var m: Mesh = mmi.multimesh.mesh
			var per := 0
			for s in m.get_surface_count():
				var arr2 := m.surface_get_arrays(s)
				if arr2.size() > Mesh.ARRAY_INDEX and arr2[Mesh.ARRAY_INDEX] != null:
					per += int(arr2[Mesh.ARRAY_INDEX].size() / 3)
			tris += per * mmi.multimesh.instance_count
	stats_meshes = meshes
	stats_triangles = tris
	return {"meshes": meshes, "triangles": tris}
