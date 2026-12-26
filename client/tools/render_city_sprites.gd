extends SceneTree
## Procedural original royal city sprites rendered offline with Godot 3D.
## Same locked sun angle + orthographic isometric camera as the world map.
## Outputs 320x320 PNGs in res://assets/city/sprites/ (recorded in SOURCES.md).

const OUT_DIR := "res://assets/city/sprites/"
const SIZE := 320
const SHADOW_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
void fragment() {
    vec2 d = UV * 2.0 - 1.0;
    float a = smoothstep(1.0, 0.15, length(d));
    ALBEDO = vec3(0.0);
    ALPHA = a * 0.30;
}
"""

var viewport: SubViewport
var world_root: Node3D
var camera: Camera3D
var shadow_mat: ShaderMaterial
var _detail_tex: Texture2D


func _initialize() -> void:
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
    _setup_stage()
    await process_frame
    var builders := {
        "barracks": Callable(self, "_build_barracks"),
        "house_a": Callable(self, "_build_house_a"),
        "house_b": Callable(self, "_build_house_b"),
        "tower": Callable(self, "_build_tower"),
        "gate": Callable(self, "_build_gate"),
        "fountain": Callable(self, "_build_fountain"),
        "market": Callable(self, "_build_market"),
        "palm_grove": Callable(self, "_build_palm_grove"),
        "wall_x": Callable(self, "_build_wall_x"),
        "wall_y": Callable(self, "_build_wall_y"),
        "guard": Callable(self, "_build_guard"),
        "worker": Callable(self, "_build_worker"),
        "camel": Callable(self, "_build_camel"),
    }
    for name in builders.keys():
        await _render_sprite(name, builders[name])
    print("CITY_SPRITES_RENDERED count=%d" % builders.size())
    quit(0)


func _setup_stage() -> void:
    viewport = SubViewport.new()
    viewport.size = Vector2i(SIZE, SIZE)
    viewport.transparent_bg = true
    viewport.own_world_3d = true
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    viewport.msaa_3d = Viewport.MSAA_2X
    root.add_child(viewport)
    world_root = Node3D.new()
    viewport.add_child(world_root)
    camera = Camera3D.new()
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = 3.45
    camera.look_at_from_position(Vector3(6.0, 5.6, 6.0), Vector3(0.0, 0.95, 0.0), Vector3.UP)
    camera.current = true
    world_root.add_child(camera)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48.0, -38.0, 0.0)
    sun.light_color = Color(1.0, 0.91, 0.76)
    sun.light_energy = 1.02
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 24.0
    sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
    world_root.add_child(sun)
    var fill := DirectionalLight3D.new()
    fill.rotation_degrees = Vector3(-24.0, 140.0, 0.0)
    fill.light_color = Color(0.46, 0.60, 0.92)
    fill.light_energy = 0.22
    fill.shadow_enabled = false
    world_root.add_child(fill)
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0, 0, 0, 0)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.55, 0.63, 0.82)
    env.ambient_light_energy = 0.40
    env.tonemap_mode = Environment.TONE_MAPPER_ACES
    env.tonemap_exposure = 0.98
    var env_node := WorldEnvironment.new()
    env_node.environment = env
    world_root.add_child(env_node)
    if ResourceLoader.exists("res://assets/map/sprites/detail_noise.png"):
        _detail_tex = load("res://assets/map/sprites/detail_noise.png")
    shadow_mat = ShaderMaterial.new()
    var sh := Shader.new()
    sh.code = SHADOW_SHADER
    shadow_mat.shader = sh


func _mat(color: Color, rough: float = 0.85, metal: float = 0.0, emission: Color = Color(0, 0, 0), emission_energy: float = 0.0, detail: bool = true) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = rough
    m.metallic = metal
    if detail and emission_energy <= 0.0:
        if _detail_tex != null:
            m.albedo_texture = _detail_tex
        m.uv1_triplanar = true
        m.uv1_scale = Vector3(2.6, 2.6, 2.6)
    if emission_energy > 0.0:
        m.emission_enabled = true
        m.emission = emission
        m.emission_energy_multiplier = emission_energy
    return m


func _node(parent: Node3D, mesh: Mesh, pos: Vector3, material: Material, scale_v: Vector3 = Vector3.ONE, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    mi.mesh = mesh
    mi.position = pos
    mi.rotation_degrees = rot_deg
    mi.scale = scale_v
    mi.material_override = material
    parent.add_child(mi)
    return mi


func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var m := BoxMesh.new()
    m.size = size
    return _node(parent, m, pos, material, Vector3.ONE, rot_deg)


func _cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, material: Material, seg: int = 24, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var m := CylinderMesh.new()
    m.top_radius = r_top
    m.bottom_radius = r_bot
    m.height = h
    m.radial_segments = seg
    m.rings = 2
    return _node(parent, m, pos, material, Vector3.ONE, rot_deg)


func _sphere(parent: Node3D, radius: float, pos: Vector3, material: Material, scale_v: Vector3 = Vector3.ONE, seg: int = 22) -> MeshInstance3D:
    var m := SphereMesh.new()
    m.radius = radius
    m.height = radius * 2.0
    m.radial_segments = seg
    m.rings = 10
    return _node(parent, m, pos, material, scale_v)


func _torus(parent: Node3D, inner: float, outer: float, pos: Vector3, material: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var m := TorusMesh.new()
    m.inner_radius = inner
    m.outer_radius = outer
    m.rings = 24
    m.ring_segments = 8
    return _node(parent, m, pos, material, Vector3.ONE, rot_deg)


func _prism(parent: Node3D, size: Vector3, pos: Vector3, material: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var m := PrismMesh.new()
    m.size = size
    return _node(parent, m, pos, material, Vector3.ONE, rot_deg)


func _contact_shadow(parent: Node3D, w: float, d: float) -> void:
    var m := QuadMesh.new()
    m.size = Vector2(w, d)
    var mi := _node(parent, m, Vector3(0.0, 0.012, 0.0), shadow_mat, Vector3.ONE, Vector3(-90, 0, 0))
    mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _palm(parent: Node3D, pos: Vector3, h: float, lean: Vector3, leaf_mat: Material, trunk_mat: Material) -> void:
    var base := pos
    var segs := 4
    for i in segs:
        var t0 := float(i) / float(segs)
        var t1 := float(i + 1) / float(segs)
        var p0 := base + Vector3(lean.x * t0 * t0, h * t0, lean.z * t0 * t0)
        var p1 := base + Vector3(lean.x * t1 * t1, h * t1, lean.z * t1 * t1)
        var mid := (p0 + p1) * 0.5
        var dir := p1 - p0
        var r := 0.07 * (1.0 - t0 * 0.45)
        var mi := _cyl(parent, r * 0.85, r, dir.length() + 0.02, mid, trunk_mat, 9)
        var up := Vector3.UP
        var axis := up.cross(dir.normalized())
        var angle := up.angle_to(dir.normalized())
        if axis.length() > 0.001:
            mi.basis = Basis(axis.normalized(), angle)
    var top := base + Vector3(lean.x, h, lean.z)
    _sphere(parent, 0.11, top, trunk_mat, Vector3(1.1, 0.6, 1.1), 9)
    for i in 7:
        var a := float(i) * TAU / 7.0
        var flen := 0.58 + 0.12 * sin(float(i) * 2.1)
        _box(parent, Vector3(flen, 0.035, 0.14), top + Vector3(cos(a) * flen * 0.42, -0.05 - 0.035 * (i % 2), sin(a) * flen * 0.42), leaf_mat, Vector3(0, -rad_to_deg(a), -17.0 - 6.0 * (i % 3)))
    _sphere(parent, 0.085, top + Vector3(0, -0.02, 0), leaf_mat, Vector3(1, 0.7, 1), 8)


func _banner_pole(parent: Node3D, pos: Vector3, h: float, wood: Material, crimson: Material, gold: Material) -> void:
    _cyl(parent, 0.026, 0.034, h, pos + Vector3(0, h * 0.5, 0), wood, 8)
    _box(parent, Vector3(0.34, 0.46, 0.025), pos + Vector3(0.17, h - 0.26, 0), crimson)
    _box(parent, Vector3(0.36, 0.04, 0.03), pos + Vector3(0.17, h - 0.03, 0), gold)
    _sphere(parent, 0.045, pos + Vector3(0, h + 0.03, 0), gold, Vector3.ONE, 8)


func _build_barracks() -> Node3D:
    var n := Node3D.new()
    _contact_shadow(n, 2.6, 2.6)
    var stone := _mat(Color(0.55, 0.44, 0.30), 0.92)
    var stone_dark := _mat(Color(0.38, 0.30, 0.21), 0.94)
    var stone_light := _mat(Color(0.70, 0.58, 0.40), 0.9)
    var gold := _mat(Color(0.84, 0.65, 0.22), 0.35, 0.7)
    var turquoise := _mat(Color(0.06, 0.38, 0.42), 0.3, 0.4)
    var crimson := _mat(Color(0.50, 0.08, 0.12), 0.75)
    var dark := _mat(Color(0.04, 0.06, 0.08), 0.9)
    var wood := _mat(Color(0.34, 0.24, 0.14), 0.9)
    var iron := _mat(Color(0.33, 0.35, 0.39), 0.45, 0.55)
    var ember := _mat(Color(1.0, 0.55, 0.18), 0.6, 0.0, Color(1.0, 0.38, 0.08), 1.5)
    _box(n, Vector3(2.1, 0.16, 2.0), Vector3(0, 0.08, 0), stone_dark)
    _box(n, Vector3(1.72, 0.12, 1.62), Vector3(0, 0.22, -0.08), stone)
    _box(n, Vector3(1.28, 0.66, 1.14), Vector3(-0.24, 0.61, -0.16), stone_light)
    _box(n, Vector3(1.32, 0.09, 1.18), Vector3(-0.24, 0.92, -0.16), gold)
    _box(n, Vector3(1.34, 0.12, 1.20), Vector3(-0.24, 0.98, -0.16), stone_dark)
    # gate arch on +z face
    _box(n, Vector3(0.38, 0.50, 0.08), Vector3(-0.24, 0.52, 0.42), dark)
    _cyl(n, 0.19, 0.19, 0.08, Vector3(-0.24, 0.76, 0.42), dark, 18, Vector3(90, 0, 0))
    _box(n, Vector3(0.05, 0.56, 0.06), Vector3(-0.46, 0.55, 0.44), gold)
    _box(n, Vector3(0.05, 0.56, 0.06), Vector3(-0.02, 0.55, 0.44), gold)
    # crenellations
    for i in 5:
        var off := -0.75 + float(i) * 0.36
        _box(n, Vector3(0.18, 0.16, 0.16), Vector3(off, 1.12, 0.38), stone_light)
        _box(n, Vector3(0.16, 0.15, 0.16), Vector3(off, 1.11, -0.70), stone)
    # corner turrets
    for sx in [-1.0, 1.0]:
        _cyl(n, 0.16, 0.19, 0.92, Vector3(sx * 0.86, 0.62, -0.68), stone_light, 14)
        _cyl(n, 0.20, 0.17, 0.08, Vector3(sx * 0.86, 1.10, -0.68), gold, 14)
        _cyl(n, 0.0, 0.15, 0.32, Vector3(sx * 0.86, 1.30, -0.68), turquoise, 14)
        _sphere(n, 0.04, Vector3(sx * 0.86, 1.49, -0.68), gold, Vector3.ONE, 8)
        _box(n, Vector3(0.10, 0.34, 0.025), Vector3(sx * 0.68, 1.08, -0.30), crimson)
    # training yard: spear rack, target, tent
    for i in 3:
        _cyl(n, 0.022, 0.026, 0.78, Vector3(0.72 + float(i) * 0.06, 0.43, 0.52 - float(i) * 0.03), wood, 8)
        _sphere(n, 0.035, Vector3(0.72 + float(i) * 0.06, 0.84, 0.52 - float(i) * 0.03), iron, Vector3.ONE, 8)
    _box(n, Vector3(0.10, 0.62, 0.10), Vector3(0.62, 0.36, 0.92), wood)
    _box(n, Vector3(0.10, 0.62, 0.10), Vector3(0.92, 0.36, 0.92), wood)
    _box(n, Vector3(0.40, 0.08, 0.08), Vector3(0.77, 0.62, 0.92), wood)
    _cyl(n, 0.0, 0.38, 0.62, Vector3(-0.82, 0.42, 0.58), _mat(Color(0.52, 0.44, 0.31), 0.9), 12)
    _box(n, Vector3(0.14, 0.26, 0.04), Vector3(-0.82, 0.14, 0.93), dark)
    _sphere(n, 0.045, Vector3(0.16, 0.58, 0.48), ember, Vector3.ONE, 8)
    _sphere(n, 0.045, Vector3(-0.66, 0.58, 0.48), ember, Vector3.ONE, 8)
    _banner_pole(n, Vector3(1.05, 0.16, 0.56), 1.05, wood, crimson, gold)
    return n


func _build_house_a() -> Node3D:
    var n := Node3D.new()
    _contact_shadow(n, 2.2, 2.2)
    var wall := _mat(Color(0.70, 0.58, 0.41), 0.92)
    var wall_dark := _mat(Color(0.54, 0.43, 0.30), 0.93)
    var roof := _mat(Color(0.46, 0.20, 0.14), 0.85)
    var gold := _mat(Color(0.84, 0.65, 0.22), 0.35, 0.7)
    var turquoise := _mat(Color(0.06, 0.38, 0.42), 0.3, 0.4)
    var dark := _mat(Color(0.04, 0.06, 0.08), 0.9)
    var wood := _mat(Color(0.34, 0.24, 0.14), 0.9)
    var crimson := _mat(Color(0.52, 0.08, 0.12), 0.75)
    var ember := _mat(Color(1.0, 0.62, 0.22), 0.5, 0.0, Color(1.0, 0.42, 0.10), 1.3)
    _box(n, Vector3(1.18, 0.10, 1.05), Vector3(0, 0.05, 0), wall_dark)
    _box(n, Vector3(0.98, 0.62, 0.88), Vector3(-0.06, 0.41, -0.04), wall)
    _box(n, Vector3(1.03, 0.07, 0.93), Vector3(-0.06, 0.74, -0.04), wall_dark)
    _box(n, Vector3(0.66, 0.46, 0.60), Vector3(0.10, 1.01, -0.14), wall)
    _box(n, Vector3(0.72, 0.06, 0.66), Vector3(0.10, 1.27, -0.14), gold)
    _sphere(n, 0.27, Vector3(0.10, 1.44, -0.14), turquoise, Vector3(1, 0.9, 1), 16)
    _cyl(n, 0.0, 0.09, 0.22, Vector3(0.10, 1.72, -0.14), turquoise, 12)
    _sphere(n, 0.035, Vector3(0.10, 1.86, -0.14), gold, Vector3.ONE, 8)
    # door + windows + awning
    _box(n, Vector3(0.18, 0.32, 0.04), Vector3(-0.22, 0.25, 0.41), dark)
    _box(n, Vector3(0.16, 0.18, 0.035), Vector3(0.24, 0.38, 0.41), dark)
    _box(n, Vector3(0.16, 0.18, 0.035), Vector3(0.24, 0.90, 0.16), dark)
    _box(n, Vector3(0.52, 0.045, 0.30), Vector3(-0.16, 0.60, 0.48), crimson, Vector3(12, 0, 0))
    _box(n, Vector3(0.52, 0.04, 0.08), Vector3(-0.16, 0.62, 0.34), gold, Vector3(12, 0, 0))
    _cyl(n, 0.022, 0.026, 0.58, Vector3(-0.40, 0.40, 0.52), wood, 8)
    _cyl(n, 0.022, 0.026, 0.58, Vector3(0.08, 0.40, 0.52), wood, 8)
    # chimney
    _box(n, Vector3(0.14, 0.34, 0.14), Vector3(-0.34, 0.98, -0.36), wall_dark)
    _sphere(n, 0.04, Vector3(-0.34, 1.18, -0.36), ember, Vector3.ONE, 8)
    # small bushes
    var leaf := _mat(Color(0.20, 0.38, 0.18), 0.85)
    _sphere(n, 0.14, Vector3(0.58, 0.12, 0.36), leaf, Vector3(1.3, 0.8, 1.1), 10)
    _sphere(n, 0.11, Vector3(-0.58, 0.10, 0.34), leaf, Vector3(1.2, 0.8, 1.0), 10)
    return n


func _build_house_b() -> Node3D:
    var n := Node3D.new()
    _contact_shadow(n, 2.1, 2.1)
    var wall := _mat(Color(0.63, 0.52, 0.36), 0.92)
    var wall_light := _mat(Color(0.75, 0.63, 0.45), 0.9)
    var wall_dark := _mat(Color(0.46, 0.37, 0.26), 0.94)
    var roof := _mat(Color(0.45, 0.17, 0.13), 0.85)
    var gold := _mat(Color(0.84, 0.65, 0.22), 0.35, 0.7)
    var turquoise := _mat(Color(0.06, 0.38, 0.42), 0.3, 0.4)
    var dark := _mat(Color(0.04, 0.06, 0.08), 0.9)
    var wood := _mat(Color(0.34, 0.24, 0.14), 0.9)
    var crimson := _mat(Color(0.52, 0.08, 0.12), 0.75)
    _box(n, Vector3(1.35, 0.09, 1.0), Vector3(0, 0.045, 0), wall_dark)
    _box(n, Vector3(1.10, 0.56, 0.78), Vector3(-0.06, 0.37, -0.02), wall)
    _box(n, Vector3(1.14, 0.07, 0.82), Vector3(-0.06, 0.67, -0.02), wall_light)
    _prism(n, Vector3(1.06, 0.30, 0.76), Vector3(-0.06, 0.84, -0.02), roof)
    _box(n, Vector3(0.54, 0.44, 0.56), Vector3(0.24, 0.72, 0.26), wall_light)
    _box(n, Vector3(0.58, 0.05, 0.60), Vector3(0.24, 0.95, 0.26), gold)
    _sphere(n, 0.21, Vector3(0.24, 1.08, 0.26), turquoise, Vector3(1, 0.9, 1), 14)
    _sphere(n, 0.03, Vector3(0.24, 1.28, 0.26), gold, Vector3.ONE, 8)
    _box(n, Vector3(0.18, 0.30, 0.04), Vector3(-0.26, 0.24, 0.38), dark)
    _box(n, Vector3(0.16, 0.16, 0.035), Vector3(-0.56, 0.42, 0.39), dark)
    _box(n, Vector3(0.20, 0.05, 0.34), Vector3(-0.46, 0.52, 0.44), crimson, Vector3(0, 0, 8))
    for i in 4:
        _cyl(n, 0.02, 0.024, 0.34, Vector3(-0.72 + float(i) * 0.14, 0.18, -0.42), wood, 8)
    _box(n, Vector3(0.56, 0.04, 0.04), Vector3(-0.51, 0.34, -0.42), wood)
    var leaf := _mat(Color(0.20, 0.38, 0.18), 0.85)
    _sphere(n, 0.14, Vector3(-0.66, 0.12, 0.36), leaf, Vector3(1.4, 0.8, 1.1), 10)
    _palm(n, Vector3(0.68, 0.0, -0.36), 0.62, Vector3(0.10, 0, -0.04), leaf, wood)
    return n


func _build_tower() -> Node3D:
    var n := Node3D.new()
    _contact_shadow(n, 2.0, 2.0)
    var stone := _mat(Color(0.58, 0.47, 0.32), 0.92)
    var stone_light := _mat(Color(0.72, 0.60, 0.42), 0.9)
    var stone_dark := _mat(Color(0.40, 0.32, 0.22), 0.94)
    var gold := _mat(Color(0.84, 0.65, 0.22), 0.35, 0.7)
    var turquoise := _mat(Color(0.06, 0.38, 0.42), 0.3, 0.4)
    var crimson := _mat(Color(0.52, 0.08, 0.12), 0.75)
    var wood := _mat(Color(0.34, 0.24, 0.14), 0.9)
    var dark := _mat(Color(0.04, 0.06, 0.08), 0.9)
    _cyl(n, 0.36, 0.42, 0.22, Vector3(0, 0.11, 0), stone_dark, 18)
    _cyl(n, 0.27, 0.33, 0.96, Vector3(0, 0.68, 0), stone, 18)
    _cyl(n, 0.30, 0.30, 0.08, Vector3(0, 0.56, 0), turquoise, 18)
    _cyl(n, 0.32, 0.30, 0.09, Vector3(0, 1.15, 0), stone_light, 18)
    _cyl(n, 0.33, 0.33, 0.06, Vector3(0, 1.10, 0), gold, 18)
    for i in 6:
        var a := float(i) * TAU / 6.0
        _box(n, Vector3(0.13, 0.15, 0.12), Vector3(cos(a) * 0.25, 1.27, sin(a) * 0.25), stone_light, Vector3(0, rad_to_deg(a), 0))
    _cyl(n, 0.0, 0.24, 0.36, Vector3(0, 1.48, 0), turquoise, 16)
    _sphere(n, 0.045, Vector3(0, 1.69, 0), gold, Vector3.ONE, 8)
    _box(n, Vector3(0.14, 0.28, 0.04), Vector3(0, 0.44, 0.33), dark)
    _box(n, Vector3(0.09, 0.14, 0.04), Vector3(0, 0.86, 0.31), dark)
    _banner_pole(n, Vector3(0.38, 1.16, -0.12), 0.78, wood, crimson, gold)
    return n


func _build_gate() -> Node3D:
    var n := Node3D.new()
    _contact_shadow(n, 2.8, 2.8)
    var stone := _mat(Color(0.58, 0.47, 0.32), 0.92)
    var stone_light := _mat(Color(0.72, 0.60, 0.42), 0.9)
    var stone_dark := _mat(Color(0.40, 0.32, 0.22), 0.94)
    var gold := _mat(Color(0.84, 0.65, 0.22), 0.35, 0.7)
    var turquoise := _mat(Color(0.06, 0.38, 0.42), 0.3, 0.4)
    var crimson := _mat(Color(0.52, 0.08, 0.12), 0.75)
    var dark := _mat(Color(0.03, 0.05, 0.07), 0.92)
    var wood := _mat(Color(0.34, 0.24, 0.14), 0.9)
    var ember := _mat(Color(1.0, 0.55, 0.18), 0.6, 0.0, Color(1.0, 0.38, 0.08), 1.5)
    for sx in [-1.0, 1.0]:
        _cyl(n, 0.20, 0.26, 1.34, Vector3(sx * 0.74, 0.67, 0), stone, 16)
        _cyl(n, 0.24, 0.22, 0.09, Vector3(sx * 0.74, 1.34, 0), gold, 16)
        _cyl(n, 0.0, 0.21, 0.38, Vector3(sx * 0.74, 1.58, 0), turquoise, 16)
        _sphere(n, 0.05, Vector3(sx * 0.74, 1.80, 0), gold, Vector3.ONE, 8)
        for i in 4:
            _box(n, Vector3(0.11, 0.15, 0.11), Vector3(sx * 0.74 + cos(i * PI / 2.0) * 0.19, 1.44, sin(i * PI / 2.0) * 0.19), stone_light, Vector3(0, i * 90.0, 0))
    _box(n, Vector3(1.10, 0.92, 0.30), Vector3(0, 0.50, 0), stone_light)
    _box(n, Vector3(1.16, 0.12, 0.34), Vector3(0, 0.72, 0), turquoise)
    _box(n, Vector3(1.18, 0.06, 0.36), Vector3(0, 0.80, 0), gold)
    _box(n, Vector3(1.18, 0.16, 0.40), Vector3(0, 1.02, 0), stone_dark)
    for i in 4:
        _box(n, Vector3(0.16, 0.15, 0.14), Vector3(-0.42 + float(i) * 0.28, 1.16, 0), stone_light)
    _box(n, Vector3(0.56, 0.64, 0.10), Vector3(0, 0.42, 0.17), dark)
    _cyl(n, 0.28, 0.28, 0.10, Vector3(0, 0.74, 0.17), dark, 20, Vector3(90, 0, 0))
    _box(n, Vector3(0.05, 0.70, 0.08), Vector3(-0.31, 0.44, 0.19), gold)
    _box(n, Vector3(0.05, 0.70, 0.08), Vector3(0.31, 0.44, 0.19), gold)
    _box(n, Vector3(0.66, 0.06, 0.08), Vector3(0, 0.78, 0.19), gold)
    for sx in [-0.56, 0.56]:
        _box(n, Vector3(0.14, 0.50, 0.03), Vector3(sx, 0.80, 0.19), crimson)
        _box(n, Vector3(0.15, 0.05, 0.035), Vector3(sx, 1.06, 0.19), gold)
        _sphere(n, 0.055, Vector3(sx * 0.72, 0.62, 0.24), ember, Vector3.ONE, 8)
    _banner_pole(n, Vector3(0.98, 0.0, 0.34), 1.15, wood, crimson, gold)
    _banner_pole(n, Vector3(-0.98, 0.0, 0.34), 1.15, wood, crimson, gold)
    return n


func _build_fountain() -> Node3D:
    var n := Node3D.new()
    _contact_shadow(n, 2.0, 2.0)
    var stone := _mat(Color(0.64, 0.55, 0.42), 0.9)
    var stone_light := _mat(Color(0.78, 0.68, 0.52), 0.86)
    var gold := _mat(Color(0.85, 0.66, 0.22), 0.32, 0.72)
    var turquoise := _mat(Color(0.06, 0.38, 0.42), 0.3, 0.4)
    var water := _mat(Color(0.08, 0.46, 0.50), 0.1, 0.25, Color(0.05, 0.35, 0.38), 0.35)
    _cyl(n, 0.72, 0.78, 0.14, Vector3(0, 0.07, 0), stone, 8, Vector3(0, 22.5, 0))
    _cyl(n, 0.60, 0.62, 0.16, Vector3(0, 0.14, 0), stone_light, 8, Vector3(0, 22.5, 0))
    _cyl(n, 0.52, 0.54, 0.05, Vector3(0, 0.22, 0), water, 20)
    _cyl(n, 0.12, 0.16, 0.48, Vector3(0, 0.46, 0), stone_light, 12)
    _cyl(n, 0.22, 0.26, 0.06, Vector3(0, 0.72, 0), gold, 12)
    _cyl(n, 0.19, 0.20, 0.04, Vector3(0, 0.76, 0), water, 14)
    _cyl(n, 0.06, 0.09, 0.28, Vector3(0, 0.92, 0), stone, 10)
    _cyl(n, 0.10, 0.14, 0.05, Vector3(0, 1.07, 0), gold, 10)
    _sphere(n, 0.09, Vector3(0, 1.17, 0), gold, Vector3(1, 1.1, 1), 12)
    for i in 4:
        var a := float(i) * PI / 2.0 + 0.5
        _box(n, Vector3(0.05, 0.05, 0.22), Vector3(cos(a) * 0.45, 0.32, sin(a) * 0.45), stone_light, Vector3(0, rad_to_deg(a), 0))
        _box(n, Vector3(0.09, 0.07, 0.09), Vector3(cos(a) * 0.60, 0.24, sin(a) * 0.60), gold)
    return n


func _build_market() -> Node3D:
    var n := Node3D.new()
    _contact_shadow(n, 2.4, 2.4)
    var wood := _mat(Color(0.36, 0.26, 0.15), 0.9)
    var crimson := _mat(Color(0.55, 0.09, 0.13), 0.78)
    var gold := _mat(Color(0.84, 0.65, 0.22), 0.38, 0.55)
    var turquoise := _mat(Color(0.08, 0.42, 0.45), 0.35, 0.3)
    var canvas := _mat(Color(0.72, 0.64, 0.48), 0.9)
    var crate := _mat(Color(0.50, 0.38, 0.23), 0.88)
    var produce := _mat(Color(0.76, 0.42, 0.16), 0.8)
    var green := _mat(Color(0.26, 0.45, 0.20), 0.85)
    var leaf := _mat(Color(0.20, 0.38, 0.18), 0.85)
    var stalls := [
        [Vector3(-0.55, 0, 0.18), crimson, 18.0],
        [Vector3(0.42, 0, -0.20), gold, -22.0],
        [Vector3(0.02, 0, 0.62), turquoise, 8.0],
    ]
    for st in stalls:
        var p: Vector3 = st[0]
        var col: Material = st[1]
        var yaw: float = st[2]
        for sx in [-0.34, 0.34]:
            _cyl(n, 0.026, 0.032, 0.76, p + Vector3(sx, 0.38, 0), wood, 8)
        _box(n, Vector3(0.88, 0.07, 0.62), p + Vector3(0, 0.78, 0), col, Vector3(0, yaw, 0))
        _box(n, Vector3(0.90, 0.035, 0.14), p + Vector3(0, 0.80, 0), canvas if col != canvas else gold, Vector3(0, yaw, 0))
        _box(n, Vector3(0.62, 0.26, 0.36), p + Vector3(0, 0.15, 0), wood, Vector3(0, yaw, 0))
        _sphere(n, 0.10, p + Vector3(-0.12, 0.32, 0.06), produce, Vector3(1.2, 0.8, 1.0), 8)
        _sphere(n, 0.09, p + Vector3(0.12, 0.31, -0.04), green, Vector3(1.2, 0.8, 1.0), 8)
    _box(n, Vector3(0.34, 0.28, 0.34), Vector3(-0.94, 0.14, -0.42), crate, Vector3(0, 18, 0))
    _box(n, Vector3(0.28, 0.22, 0.28), Vector3(-0.78, 0.11, -0.64), crate, Vector3(0, -12, 0))
    _cyl(n, 0.12, 0.14, 0.30, Vector3(0.92, 0.15, 0.34), wood, 12)
    _palm(n, Vector3(-0.94, 0.0, 0.62), 0.72, Vector3(-0.10, 0, 0.05), leaf, wood)
    return n


func _build_palm_grove() -> Node3D:
    var n := Node3D.new()
    _contact_shadow(n, 2.4, 2.4)
    var leaf := _mat(Color(0.20, 0.42, 0.19), 0.8)
    var leaf_dark := _mat(Color(0.14, 0.31, 0.16), 0.84)
    var trunk := _mat(Color(0.36, 0.26, 0.16), 0.9)
    var rock := _mat(Color(0.46, 0.43, 0.38), 0.93)
    _palm(n, Vector3(-0.36, 0.0, 0.14), 0.98, Vector3(-0.12, 0, 0.05), leaf, trunk)
    _palm(n, Vector3(0.32, 0.0, -0.18), 1.15, Vector3(0.14, 0, -0.06), leaf_dark, trunk)
    _palm(n, Vector3(0.20, 0.0, 0.44), 0.78, Vector3(0.06, 0, 0.10), leaf, trunk)
    _palm(n, Vector3(-0.46, 0.0, -0.44), 0.68, Vector3(-0.08, 0, -0.08), leaf_dark, trunk)
    _sphere(n, 0.16, Vector3(0.0, 0.08, -0.50), rock, Vector3(1.4, 0.55, 1.0), 10)
    _sphere(n, 0.10, Vector3(0.56, 0.06, 0.26), rock, Vector3(1.2, 0.5, 1.1), 10)
    return n


func _build_wall_x() -> Node3D:
    var n := Node3D.new()
    var stone := _mat(Color(0.56, 0.46, 0.32), 0.93)
    var stone_light := _mat(Color(0.70, 0.58, 0.41), 0.9)
    var stone_dark := _mat(Color(0.39, 0.31, 0.21), 0.95)
    var gold := _mat(Color(0.82, 0.64, 0.22), 0.4, 0.6)
    _box(n, Vector3(1.12, 0.18, 0.28), Vector3(0, 0.09, 0), stone_dark)
    _box(n, Vector3(1.06, 0.46, 0.20), Vector3(0, 0.40, 0), stone)
    _box(n, Vector3(1.08, 0.07, 0.24), Vector3(0, 0.68, 0), stone_light)
    _box(n, Vector3(1.06, 0.05, 0.22), Vector3(0, 0.58, 0), gold)
    for i in 4:
        var off := -0.38 + float(i) * 0.25
        _box(n, Vector3(0.15, 0.15, 0.17), Vector3(off, 0.79, 0), stone_light)
    return n


func _build_wall_y() -> Node3D:
    var n: Node3D = _build_wall_x()
    n.rotation_degrees.y = 90.0
    return n


func _build_guard() -> Node3D:
    var n := Node3D.new()
    _contact_shadow(n, 0.9, 0.9)
    var armor := _mat(Color(0.34, 0.36, 0.40), 0.52, 0.5)
    var cloth := _mat(Color(0.48, 0.08, 0.12), 0.8)
    var skin := _mat(Color(0.66, 0.48, 0.34), 0.85)
    var gold := _mat(Color(0.84, 0.65, 0.22), 0.35, 0.7)
    var wood := _mat(Color(0.34, 0.24, 0.14), 0.9)
    var iron := _mat(Color(0.45, 0.47, 0.50), 0.4, 0.65)
    # body/legs/cloak/head/helmet/spear/shield
    _box(n, Vector3(0.24, 0.34, 0.20), Vector3(0, 0.62, 0), armor)
    _box(n, Vector3(0.26, 0.16, 0.22), Vector3(0, 0.90, 0), cloth)
    _box(n, Vector3(0.10, 0.32, 0.10), Vector3(-0.10, 0.30, 0), armor)
    _box(n, Vector3(0.10, 0.32, 0.10), Vector3(0.10, 0.30, 0), armor)
    _box(n, Vector3(0.22, 0.07, 0.26), Vector3(0, 0.14, 0.02), wood)
    _sphere(n, 0.15, Vector3(0, 1.14, 0), skin, Vector3(1, 1.05, 1), 12)
    _sphere(n, 0.17, Vector3(0, 1.20, 0), armor, Vector3(1, 0.85, 1), 12)
    _cyl(n, 0.0, 0.06, 0.16, Vector3(0, 1.38, 0), gold, 10)
    _box(n, Vector3(0.30, 0.46, 0.05), Vector3(0, 0.80, -0.16), cloth)
    _cyl(n, 0.022, 0.026, 1.35, Vector3(0.26, 0.78, 0.10), wood, 8)
    _sphere(n, 0.05, Vector3(0.26, 1.48, 0.10), iron, Vector3(1, 1.5, 0.5), 8)
    _cyl(n, 0.22, 0.22, 0.045, Vector3(-0.24, 0.68, 0.14), cloth, 16, Vector3(90, 0, 0))
    _sphere(n, 0.06, Vector3(-0.24, 0.68, 0.17), gold, Vector3(1, 1, 0.4), 8)
    return n


func _build_worker() -> Node3D:
    var n := Node3D.new()
    _contact_shadow(n, 0.9, 0.9)
    var tunic := _mat(Color(0.48, 0.38, 0.24), 0.9)
    var trousers := _mat(Color(0.28, 0.23, 0.17), 0.92)
    var skin := _mat(Color(0.64, 0.46, 0.32), 0.85)
    var turban := _mat(Color(0.74, 0.68, 0.55), 0.88)
    var wood := _mat(Color(0.36, 0.26, 0.15), 0.9)
    _box(n, Vector3(0.24, 0.34, 0.20), Vector3(0, 0.62, 0), tunic)
    _box(n, Vector3(0.11, 0.32, 0.11), Vector3(-0.10, 0.30, 0), trousers)
    _box(n, Vector3(0.11, 0.32, 0.11), Vector3(0.10, 0.30, 0), trousers)
    _sphere(n, 0.15, Vector3(0, 1.10, 0), skin, Vector3(1, 1.05, 1), 12)
    _sphere(n, 0.18, Vector3(0, 1.19, 0), turban, Vector3(1.05, 0.72, 1.0), 12)
    _box(n, Vector3(0.34, 0.24, 0.30), Vector3(0.34, 0.68, 0.10), wood, Vector3(0, 0, 12))
    _box(n, Vector3(0.28, 0.20, 0.24), Vector3(-0.36, 0.58, 0.04), wood, Vector3(0, 0, -8))
    return n


func _build_camel() -> Node3D:
    var n := Node3D.new()
    _contact_shadow(n, 1.4, 1.4)
    var hide := _mat(Color(0.52, 0.38, 0.22), 0.92)
    var hide_dark := _mat(Color(0.38, 0.27, 0.16), 0.94)
    var crimson := _mat(Color(0.52, 0.08, 0.12), 0.78)
    var gold := _mat(Color(0.84, 0.65, 0.22), 0.38, 0.6)
    _sphere(n, 0.30, Vector3(0, 0.66, 0), hide, Vector3(1.5, 0.8, 0.8), 12)
    _sphere(n, 0.18, Vector3(0.38, 0.78, 0), hide, Vector3(1.0, 1.0, 0.8), 10)
    _cyl(n, 0.08, 0.10, 0.40, Vector3(0.52, 0.98, 0), hide_dark, 10)
    _sphere(n, 0.12, Vector3(0.60, 1.20, 0), hide, Vector3(1.2, 0.9, 0.85), 10)
    for lx in [-0.24, -0.10, 0.14, 0.28]:
        _cyl(n, 0.045, 0.05, 0.50, Vector3(lx, 0.25, 0.06 if lx < 0.0 else -0.06), hide_dark, 8)
    _box(n, Vector3(0.44, 0.10, 0.40), Vector3(0.0, 0.88, 0), crimson)
    _box(n, Vector3(0.46, 0.04, 0.42), Vector3(0.0, 0.94, 0), gold)
    _box(n, Vector3(0.30, 0.26, 0.26), Vector3(0.0, 1.04, 0), hide_dark)
    return n


func _render_sprite(name: String, builder: Callable) -> void:
    var model: Node3D = builder.call()
    if model == null:
        push_error("builder returned null for " + name)
        quit(1)
        return
    world_root.add_child(model)
    for i in 3:
        await process_frame
    await RenderingServer.frame_post_draw
    var image := viewport.get_texture().get_image()
    var target := OUT_DIR + name + ".png"
    var err := image.save_png(ProjectSettings.globalize_path(target))
    if err != OK:
        push_error("sprite save failed: %s (%d)" % [target, err])
        quit(1)
        return
    print("CITY_SPRITE_SAVED %s %dx%d" % [name, image.get_width(), image.get_height()])
    world_root.remove_child(model)
    model.queue_free()
    await process_frame
