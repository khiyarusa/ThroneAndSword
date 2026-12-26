extends SceneTree
## Procedural original royal map sprites rendered offline with Godot 3D.
## One locked sun angle, orthographic isometric camera, soft painted materials.
## Outputs 320x320 PNGs in res://assets/map/sprites/ (recorded in SOURCES.md).

const OUT_DIR := "res://assets/map/sprites/"
const SIZE := 320
const SHADOW_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
void fragment() {
    vec2 d = UV * 2.0 - 1.0;
    float a = smoothstep(1.0, 0.15, length(d));
    ALBEDO = vec3(0.0);
    ALPHA = a * 0.34;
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
        "royal_city": Callable(self, "_build_royal_city"),
        "oasis": Callable(self, "_build_oasis"),
        "farm_estate": Callable(self, "_build_farm_estate"),
        "lumber_camp": Callable(self, "_build_lumber_camp"),
        "stone_outcrop": Callable(self, "_build_stone_outcrop"),
        "gold_vein": Callable(self, "_build_gold_vein"),
        "barbarian_camp": Callable(self, "_build_barbarian_camp"),
        "pass_watchtower": Callable(self, "_build_pass_watchtower"),
        "merchant_village": Callable(self, "_build_merchant_village"),
        "scout_camp": Callable(self, "_build_scout_camp"),
        "mountain_crag": Callable(self, "_build_mountain_crag"),
        "mountain_crag_b": Callable(self, "_build_mountain_crag_b"),
        "palm_cluster": Callable(self, "_build_palm_cluster"),
    }
    for name in builders.keys():
        await _render_sprite(name, builders[name])
    print("MAP_SPRITES_RENDERED count=%d" % builders.size())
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
    camera.position = Vector3(6.0, 5.6, 6.0)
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


func _mat(color: Color, rough: float = 0.82, metal: float = 0.0, emission: Color = Color(0, 0, 0), emission_energy: float = 0.0, detail: bool = true) -> StandardMaterial3D:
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


func _sphere(parent: Node3D, radius: float, pos: Vector3, material: Material, scale_v: Vector3 = Vector3.ONE, seg: int = 24) -> MeshInstance3D:
    var m := SphereMesh.new()
    m.radius = radius
    m.height = radius * 2.0
    m.radial_segments = seg
    m.rings = 12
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
        var r := 0.075 * (1.0 - t0 * 0.45)
        var mi := _cyl(parent, r * 0.85, r, dir.length() + 0.02, mid, trunk_mat, 10)
        mi.look_at_from_position(mid, mid + dir, Vector3.FORWARD)
        # CylinderMesh is Y-up; rotate to align with direction
        mi.rotation = Vector3.ZERO
        var up := Vector3.UP
        var axis := up.cross(dir.normalized())
        var angle := up.angle_to(dir.normalized())
        if axis.length() > 0.001:
            mi.basis = Basis(axis.normalized(), angle)
    var top := base + Vector3(lean.x, h, lean.z)
    _sphere(parent, 0.12, top, trunk_mat, Vector3(1.1, 0.6, 1.1), 10)
    for i in 7:
        var a := float(i) * TAU / 7.0
        var frond_len := 0.62 + 0.12 * sin(float(i) * 2.1)
        var frond := _box(parent, Vector3(frond_len, 0.035, 0.15), top + Vector3(cos(a) * frond_len * 0.42, -0.06 - 0.04 * (i % 2), sin(a) * frond_len * 0.42), leaf_mat, Vector3(0, -rad_to_deg(a), -18.0 - 6.0 * (i % 3)))
        frond.scale = Vector3(1.0, 1.0, 1.0)
    _sphere(parent, 0.09, top + Vector3(0, -0.02, 0), leaf_mat, Vector3(1, 0.7, 1), 10)


func _build_royal_city() -> Node3D:
    var n := Node3D.new()
    _contact_shadow(n, 3.2, 3.2)
    var stone := _mat(Color(0.60, 0.48, 0.32), 0.92)
    var stone_dark := _mat(Color(0.40, 0.32, 0.22), 0.94)
    var stone_light := _mat(Color(0.74, 0.62, 0.43), 0.9)
    var gold := _mat(Color(0.85, 0.66, 0.22), 0.34, 0.72)
    var gold_dark := _mat(Color(0.60, 0.44, 0.12), 0.45, 0.6)
    var turquoise := _mat(Color(0.05, 0.36, 0.40), 0.30, 0.42)
    var turquoise_dark := _mat(Color(0.03, 0.24, 0.29), 0.40, 0.35)
    var crimson := _mat(Color(0.52, 0.09, 0.14), 0.7)
    var dark := _mat(Color(0.05, 0.08, 0.11), 0.9)
    var ember := _mat(Color(1.0, 0.55, 0.18), 0.6, 0.0, Color(1.0, 0.38, 0.08), 1.5)

    # stepped plinth with gold trim
    _box(n, Vector3(3.0, 0.12, 3.0), Vector3(0, 0.06, 0), stone_dark)
    _box(n, Vector3(2.62, 0.22, 2.62), Vector3(0, 0.22, 0), stone)
    for side in [-1.0, 1.0]:
        _box(n, Vector3(2.66, 0.05, 0.09), Vector3(0, 0.34, side * 1.30), gold)
        _box(n, Vector3(0.09, 0.05, 2.66), Vector3(side * 1.30, 0.34, 0), gold)

    # main palace body + glazed tile band + cornices
    _box(n, Vector3(1.62, 0.98, 1.62), Vector3(0, 0.82, 0), stone_light)
    _box(n, Vector3(1.66, 0.10, 1.66), Vector3(0, 0.48, 0), stone_dark)
    _box(n, Vector3(1.67, 0.15, 1.67), Vector3(0, 0.95, 0), turquoise)
    _box(n, Vector3(1.70, 0.06, 1.70), Vector3(0, 1.04, 0), gold)
    _box(n, Vector3(1.74, 0.11, 1.74), Vector3(0, 1.32, 0), stone_light)
    _box(n, Vector3(1.76, 0.05, 1.76), Vector3(0, 1.24, 0), gold_dark)

    # south iwan portal (+z face)
    _box(n, Vector3(0.72, 1.00, 0.26), Vector3(0, 0.82, 0.88), stone)
    _box(n, Vector3(0.78, 0.08, 0.30), Vector3(0, 1.34, 0.88), turquoise_dark)
    _box(n, Vector3(0.80, 0.05, 0.32), Vector3(0, 1.39, 0.88), gold)
    _box(n, Vector3(0.30, 0.52, 0.05), Vector3(0, 0.62, 1.02), dark)
    _cyl(n, 0.15, 0.15, 0.05, Vector3(0, 0.88, 1.02), dark, 20, Vector3(90, 0, 0))
    _box(n, Vector3(0.04, 0.56, 0.035), Vector3(-0.19, 0.66, 1.03), gold)
    _box(n, Vector3(0.04, 0.56, 0.035), Vector3(0.19, 0.66, 1.03), gold)
    _box(n, Vector3(0.42, 0.05, 0.035), Vector3(0, 0.94, 1.03), gold)
    # banners flanking the gate
    for side in [-1.0, 1.0]:
        _box(n, Vector3(0.11, 0.46, 0.025), Vector3(side * 0.36, 0.88, 1.03), crimson)
        _box(n, Vector3(0.12, 0.05, 0.03), Vector3(side * 0.36, 1.12, 1.03), gold)
        _sphere(n, 0.035, Vector3(side * 0.27, 0.66, 1.06), ember, Vector3.ONE, 10)

    # side wings
    _box(n, Vector3(0.42, 0.62, 0.92), Vector3(-0.95, 0.64, 0), stone)
    _box(n, Vector3(0.42, 0.62, 0.92), Vector3(0.95, 0.64, 0), stone)
    _box(n, Vector3(0.46, 0.07, 0.96), Vector3(-0.95, 0.98, 0), gold_dark)
    _box(n, Vector3(0.46, 0.07, 0.96), Vector3(0.95, 0.98, 0), gold_dark)
    for z in [-0.28, 0.0, 0.28]:
        _box(n, Vector3(0.03, 0.16, 0.10), Vector3(-1.17, 0.68, z), dark)
        _box(n, Vector3(0.03, 0.16, 0.10), Vector3(1.17, 0.68, z), dark)

    # central onion dome on drum
    _cyl(n, 0.54, 0.58, 0.26, Vector3(0, 1.50, 0), stone_light, 28)
    _cyl(n, 0.55, 0.55, 0.07, Vector3(0, 1.38, 0), turquoise_dark, 28)
    _sphere(n, 0.58, Vector3(0, 1.82, 0), turquoise, Vector3(1.0, 0.92, 1.0), 28)
    _cyl(n, 0.0, 0.16, 0.34, Vector3(0, 2.33, 0), turquoise, 20)
    _cyl(n, 0.025, 0.045, 0.42, Vector3(0, 2.66, 0), gold, 12)
    _sphere(n, 0.075, Vector3(0, 2.86, 0), gold, Vector3.ONE, 12)
    _torus(n, 0.075, 0.115, Vector3(0.06, 2.74, 0), gold, Vector3(0, 0, 20))

    # corner turquoise domes
    for sx in [-1.0, 1.0]:
        for sz in [-1.0, 1.0]:
            _cyl(n, 0.16, 0.18, 0.24, Vector3(sx * 0.78, 1.28, sz * 0.78), stone_light, 16)
            _sphere(n, 0.19, Vector3(sx * 0.78, 1.46, sz * 0.78), turquoise, Vector3(1, 0.95, 1), 16)
            _cyl(n, 0.0, 0.09, 0.2, Vector3(sx * 0.78, 1.66, sz * 0.78), turquoise_dark, 14)
            _sphere(n, 0.035, Vector3(sx * 0.78, 1.78, sz * 0.78), gold, Vector3.ONE, 8)

    # twin front minarets
    for sx in [-1.0, 1.0]:
        _cyl(n, 0.12, 0.15, 1.92, Vector3(sx * 1.16, 1.30, 1.16), stone_light, 18)
        _cyl(n, 0.135, 0.135, 0.08, Vector3(sx * 1.16, 0.92, 1.16), turquoise_dark, 18)
        _cyl(n, 0.20, 0.16, 0.09, Vector3(sx * 1.16, 2.04, 1.16), gold_dark, 18)
        _cyl(n, 0.10, 0.14, 0.30, Vector3(sx * 1.16, 2.24, 1.16), stone, 16)
        _cyl(n, 0.0, 0.12, 0.34, Vector3(sx * 1.16, 2.55, 1.16), turquoise, 16)
        _sphere(n, 0.045, Vector3(sx * 1.16, 2.76, 1.16), gold, Vector3.ONE, 10)
        for wy in [1.15, 1.48, 1.80]:
            _box(n, Vector3(0.04, 0.12, 0.06), Vector3(sx * 1.16, wy, 1.315), dark)

    # perimeter crenellated wall segments
    for i in 7:
        var off := -1.05 + float(i) * 0.35
        _box(n, Vector3(0.16, 0.20, 0.12), Vector3(off, 0.45, 1.28), stone_dark)
        _box(n, Vector3(0.12, 0.12, 0.12), Vector3(off, 0.47, -1.28), stone)
    # palms by the gate
    var palm_leaf := _mat(Color(0.20, 0.38, 0.18), 0.8)
    var palm_trunk := _mat(Color(0.34, 0.25, 0.16), 0.9)
    _palm(n, Vector3(-1.28, 0.28, 1.05), 0.72, Vector3(-0.14, 0, 0.05), palm_leaf, palm_trunk)
    _palm(n, Vector3(1.30, 0.28, -0.92), 0.66, Vector3(0.12, 0, -0.05), palm_leaf, palm_trunk)
    return n


func _build_oasis() -> Node3D:
    var n := Node3D.new()
    _contact_shadow(n, 2.5, 2.5)
    var water := _mat(Color(0.07, 0.45, 0.48), 0.12, 0.25, Color(0.05, 0.35, 0.38), 0.35)
    var rim := _mat(Color(0.70, 0.59, 0.41), 0.9)
    var stone := _mat(Color(0.52, 0.47, 0.38), 0.9)
    var leaf := _mat(Color(0.20, 0.42, 0.19), 0.78)
    var leaf_dark := _mat(Color(0.13, 0.30, 0.16), 0.82)
    var trunk := _mat(Color(0.36, 0.26, 0.16), 0.9)
    var red := _mat(Color(0.55, 0.10, 0.13), 0.7)
    _cyl(n, 0.92, 1.00, 0.09, Vector3(0, 0.045, 0), rim, 28)
    _cyl(n, 0.74, 0.82, 0.10, Vector3(0, 0.055, 0), water, 28)
    _sphere(n, 0.12, Vector3(0.28, 0.04, 0.20), stone, Vector3(1.4, 0.45, 1.0), 12)
    _sphere(n, 0.10, Vector3(-0.34, 0.04, -0.24), stone, Vector3(1.2, 0.4, 1.1), 12)
    _palm(n, Vector3(-0.45, 0.10, 0.36), 0.9, Vector3(-0.10, 0, 0.06), leaf, trunk)
    _palm(n, Vector3(0.48, 0.10, -0.28), 1.05, Vector3(0.13, 0, -0.05), leaf_dark, trunk)
    _palm(n, Vector3(-0.10, 0.10, -0.58), 0.78, Vector3(0.05, 0, -0.10), leaf, trunk)
    _palm(n, Vector3(0.46, 0.10, 0.46), 0.68, Vector3(0.08, 0, 0.10), leaf_dark, trunk)
    # small orange-gold awning by the water
    _box(n, Vector3(0.42, 0.05, 0.32), Vector3(-0.26, 0.42, -0.28), red, Vector3(0, 22, 0))
    _cyl(n, 0.025, 0.025, 0.4, Vector3(-0.42, 0.24, -0.30), trunk, 8)
    _cyl(n, 0.025, 0.025, 0.4, Vector3(-0.10, 0.24, -0.24), trunk, 8)
    return n


func _build_farm_estate() -> Node3D:
    var n := Node3D.new()
    _contact_shadow(n, 2.6, 2.6)
    var wall := _mat(Color(0.80, 0.69, 0.49), 0.9)
    var wall_dark := _mat(Color(0.63, 0.53, 0.37), 0.92)
    var roof := _mat(Color(0.50, 0.20, 0.14), 0.82)
    var gold := _mat(Color(0.80, 0.62, 0.20), 0.4, 0.55)
    var wheat := _mat(Color(0.78, 0.62, 0.22), 0.85)
    var soil := _mat(Color(0.35, 0.28, 0.18), 0.95)
    var leaf := _mat(Color(0.22, 0.42, 0.18), 0.82)
    var wood := _mat(Color(0.36, 0.26, 0.16), 0.9)
    var dark := _mat(Color(0.06, 0.08, 0.10), 0.9)
    # farmhouse
    _box(n, Vector3(0.95, 0.58, 0.80), Vector3(-0.35, 0.29, -0.25), wall)
    _box(n, Vector3(1.02, 0.08, 0.88), Vector3(-0.35, 0.58, -0.25), wall_dark)
    _prism(n, Vector3(1.0, 0.26, 0.86), Vector3(-0.35, 0.75, -0.25), roof)
    _box(n, Vector3(0.16, 0.28, 0.04), Vector3(-0.35, 0.24, 0.16), dark)
    _box(n, Vector3(0.5, 0.09, 0.50), Vector3(0.18, 0.70, 0.05), wall_dark)
    _sphere(n, 0.20, Vector3(0.18, 0.80, 0.05), roof, Vector3(1, 0.8, 1), 14)
    _sphere(n, 0.03, Vector3(0.18, 0.98, 0.05), gold, Vector3.ONE, 8)
    _box(n, Vector3(0.10, 0.12, 0.03), Vector3(-0.62, 0.32, 0.16), _mat(Color(1.0, 0.60, 0.22), 0.5, 0.0, Color(1.0, 0.42, 0.10), 1.2))
    # wheat field rows
    for i in 4:
        _box(n, Vector3(0.62, 0.06, 0.16), Vector3(0.55, 0.07, 0.38 + float(i) * 0.22), soil)
        _box(n, Vector3(0.56, 0.16, 0.11), Vector3(0.55, 0.16, 0.38 + float(i) * 0.22), wheat if i % 2 == 0 else leaf)
    # haystacks and fence
    _cyl(n, 0.12, 0.16, 0.24, Vector3(-0.72, 0.16, 0.62), wheat, 14)
    _cyl(n, 0.0, 0.14, 0.18, Vector3(-0.72, 0.36, 0.62), wheat, 14)
    _cyl(n, 0.09, 0.12, 0.18, Vector3(-0.42, 0.13, 0.72), wheat, 12)
    for i in 5:
        _cyl(n, 0.022, 0.026, 0.30, Vector3(-0.92 + float(i) * 0.36, 0.15, -0.78), wood, 8)
    _box(n, Vector3(1.75, 0.035, 0.04), Vector3(-0.20, 0.20, -0.78), wood)
    _palm(n, Vector3(0.98, 0.02, -0.68), 0.62, Vector3(0.08, 0, 0.0), leaf, wood)
    return n


func _build_lumber_camp() -> Node3D:
    var n := Node3D.new()
    _contact_shadow(n, 2.6, 2.6)
    var wood := _mat(Color(0.34, 0.23, 0.13), 0.9)
    var wood_light := _mat(Color(0.52, 0.37, 0.21), 0.88)
    var log_end := _mat(Color(0.72, 0.56, 0.34), 0.9)
    var roof := _mat(Color(0.24, 0.34, 0.18), 0.85)
    var dark := _mat(Color(0.05, 0.06, 0.08), 0.9)
    var leaf := _mat(Color(0.14, 0.34, 0.17), 0.82)
    var leaf2 := _mat(Color(0.20, 0.42, 0.20), 0.82)
    # timber lodge
    _box(n, Vector3(0.95, 0.52, 0.76), Vector3(-0.32, 0.27, -0.20), wood)
    _box(n, Vector3(0.98, 0.07, 0.80), Vector3(-0.32, 0.52, -0.20), wood_light)
    _prism(n, Vector3(1.0, 0.30, 0.82), Vector3(-0.32, 0.70, -0.20), roof)
    _box(n, Vector3(0.15, 0.26, 0.04), Vector3(-0.32, 0.20, 0.19), dark)
    _box(n, Vector3(0.12, 0.18, 0.12), Vector3(-0.62, 0.78, -0.42), _mat(Color(0.42, 0.36, 0.32), 0.9))
    # log stacks
    for row in 3:
        for i in 3 - row:
            var x := 0.32 + float(i) * 0.22 + float(row) * 0.10
            var y := 0.09 + float(row) * 0.15
            var mi := _cyl(n, 0.085, 0.085, 0.62, Vector3(x, y, 0.45), wood_light, 12, Vector3(0, 0, 90))
            mi.material_override = wood_light
            _cyl(n, 0.088, 0.088, 0.018, Vector3(x - 0.31, y, 0.45), log_end, 12, Vector3(0, 0, 90))
            _cyl(n, 0.088, 0.088, 0.018, Vector3(x + 0.31, y, 0.45), log_end, 12, Vector3(0, 0, 90))
    # saw frame
    for sx in [-0.12, 0.12]:
        _box(n, Vector3(0.05, 0.34, 0.05), Vector3(0.74 + sx, 0.17, -0.25), wood)
    _box(n, Vector3(0.40, 0.04, 0.06), Vector3(0.74, 0.34, -0.25), wood_light)
    # cedar trees
    for pos in [Vector3(-0.90, 0, 0.72), Vector3(0.92, 0, -0.72), Vector3(-0.85, 0, -0.78)]:
        _cyl(n, 0.05, 0.075, 0.28, pos + Vector3(0, 0.14, 0), wood, 10)
        for i in 3:
            _cyl(n, 0.0, 0.30 - float(i) * 0.06, 0.34, pos + Vector3(0, 0.42 + float(i) * 0.20, 0), leaf if i % 2 == 0 else leaf2, 12)
    return n


func _build_stone_outcrop() -> Node3D:
    var n := Node3D.new()
    _contact_shadow(n, 2.4, 2.4)
    var rock := _mat(Color(0.46, 0.43, 0.38), 0.93)
    var rock_light := _mat(Color(0.58, 0.54, 0.46), 0.9)
    var rock_dark := _mat(Color(0.40, 0.38, 0.34), 0.94)
    var cut := _mat(Color(0.66, 0.61, 0.50), 0.88)
    var wood := _mat(Color(0.36, 0.26, 0.15), 0.9)
    var rope := _mat(Color(0.62, 0.52, 0.34), 0.95)
    _sphere(n, 0.55, Vector3(-0.25, 0.30, -0.10), rock, Vector3(1.2, 0.85, 1.0), 12)
    _sphere(n, 0.42, Vector3(0.25, 0.22, 0.26), rock_dark, Vector3(1.3, 0.9, 1.0), 12)
    _sphere(n, 0.34, Vector3(-0.42, 0.18, 0.38), rock_light, Vector3(1.1, 0.8, 1.2), 12)
    _sphere(n, 0.30, Vector3(0.42, 0.16, -0.36), rock, Vector3(1.2, 0.85, 1.0), 12)
    # carved blocks ready for transport
    _box(n, Vector3(0.42, 0.24, 0.34), Vector3(0.44, 0.14, 0.56), cut)
    _box(n, Vector3(0.34, 0.20, 0.30), Vector3(0.76, 0.12, 0.34), cut)
    _box(n, Vector3(0.36, 0.22, 0.30), Vector3(0.22, 0.42, 0.54), rock_light)
    # wooden crane
    _cyl(n, 0.045, 0.06, 0.98, Vector3(-0.52, 0.48, -0.52), wood, 10)
    _box(n, Vector3(1.10, 0.065, 0.065), Vector3(-0.10, 0.92, -0.52), wood, Vector3(0, 0, 8))
    _cyl(n, 0.015, 0.015, 0.52, Vector3(0.36, 0.66, -0.52), rope, 8)
    _box(n, Vector3(0.28, 0.22, 0.26), Vector3(0.36, 0.32, -0.52), cut)
    _box(n, Vector3(0.10, 0.06, 0.10), Vector3(0.36, 0.44, -0.52), rope)
    return n


func _build_gold_vein() -> Node3D:
    var n := Node3D.new()
    _contact_shadow(n, 2.4, 2.4)
    var rock := _mat(Color(0.37, 0.33, 0.29), 0.92)
    var rock_dark := _mat(Color(0.24, 0.22, 0.20), 0.94)
    var gold := _mat(Color(0.94, 0.72, 0.22), 0.28, 0.85, Color(0.85, 0.55, 0.10), 0.25)
    var wood := _mat(Color(0.36, 0.26, 0.15), 0.9)
    var dark := _mat(Color(0.03, 0.04, 0.06), 0.95)
    _sphere(n, 0.62, Vector3(-0.20, 0.36, -0.16), rock, Vector3(1.25, 0.9, 1.0), 14)
    _sphere(n, 0.44, Vector3(0.36, 0.26, 0.24), rock_dark, Vector3(1.15, 0.85, 1.0), 12)
    _sphere(n, 0.30, Vector3(-0.46, 0.20, 0.40), rock, Vector3(1.2, 0.8, 1.1), 12)
    # gold ore nuggets embedded in rock
    for pos in [Vector3(-0.28, 0.58, 0.20), Vector3(0.04, 0.38, 0.44), Vector3(-0.56, 0.36, 0.10), Vector3(0.32, 0.50, 0.12), Vector3(-0.12, 0.26, 0.58)]:
        _sphere(n, 0.085, pos, gold, Vector3(1.2, 0.8, 1.0), 8)
    # mine entrance with timber frame
    _box(n, Vector3(0.58, 0.55, 0.10), Vector3(0.34, 0.30, 0.62), dark)
    _box(n, Vector3(0.06, 0.58, 0.08), Vector3(0.06, 0.30, 0.68), wood)
    _box(n, Vector3(0.06, 0.58, 0.08), Vector3(0.62, 0.30, 0.68), wood)
    _box(n, Vector3(0.66, 0.07, 0.09), Vector3(0.34, 0.60, 0.68), wood)
    _sphere(n, 0.05, Vector3(0.34, 0.24, 0.68), _mat(Color(1.0, 0.6, 0.2), 0.5, 0.0, Color(1.0, 0.40, 0.10), 1.3), Vector3.ONE, 8)
    # ore cart
    _box(n, Vector3(0.32, 0.18, 0.24), Vector3(-0.62, 0.14, 0.62), rock_dark)
    _sphere(n, 0.08, Vector3(-0.62, 0.26, 0.62), gold, Vector3(1.5, 0.8, 1.0), 8)
    return n


func _build_barbarian_camp() -> Node3D:
    var n := Node3D.new()
    _contact_shadow(n, 2.6, 2.6)
    var hide := _mat(Color(0.30, 0.24, 0.19), 0.95)
    var hide_dark := _mat(Color(0.20, 0.16, 0.13), 0.96)
    var wood := _mat(Color(0.30, 0.21, 0.13), 0.92)
    var crimson := _mat(Color(0.46, 0.07, 0.10), 0.75)
    var iron := _mat(Color(0.32, 0.34, 0.38), 0.45, 0.6)
    var ember := _mat(Color(1.0, 0.48, 0.12), 0.6, 0.0, Color(1.0, 0.34, 0.06), 1.7)
    var rock := _mat(Color(0.38, 0.35, 0.31), 0.95)
    # hide tents
    for t in [Vector3(-0.42, 0.0, -0.28), Vector3(0.44, 0.0, -0.08), Vector3(-0.06, 0.0, 0.50)]:
        _cyl(n, 0.0, 0.48, 0.82, t + Vector3(0, 0.41, 0), hide, 14)
        _cyl(n, 0.05, 0.07, 0.24, t + Vector3(0, 0.90, 0), wood, 8)
        _box(n, Vector3(0.14, 0.28, 0.04), t + Vector3(0, 0.2, 0.42), hide_dark, Vector3(-14, 0, 0))
    # palisade stakes
    for i in 10:
        var a := -2.4 + float(i) * 0.45
        var p := Vector3(cos(a) * 1.05, 0.30, sin(a) * 1.05 - 0.08)
        _cyl(n, 0.0, 0.055, 0.72, p, wood, 8)
    # campfire
    for i in 4:
        var a := float(i) * PI / 2.0 + 0.3
        _cyl(n, 0.035, 0.035, 0.42, Vector3(cos(a) * 0.12, 0.08, 0.62 + sin(a) * 0.12), wood, 6, Vector3(0, 0, 70))
    _sphere(n, 0.10, Vector3(0, 0.16, 0.62), ember, Vector3(0.9, 1.7, 0.9), 10)
    _cyl(n, 0.0, 0.11, 0.34, Vector3(0, 0.32, 0.62), ember, 10)
    _sphere(n, 0.055, Vector3(0.02, 0.44, 0.62), ember, Vector3(0.8, 1.4, 0.8), 8)
    # barbarian banners
    for pos in [Vector3(-0.92, 0.0, 0.40), Vector3(0.90, 0.0, -0.56)]:
        _cyl(n, 0.028, 0.035, 1.15, pos + Vector3(0, 0.58, 0), wood, 8)
        _prism(n, Vector3(0.34, 0.52, 0.025), pos + Vector3(0.16, 0.86, 0), crimson, Vector3(0, 0, 90))
        _sphere(n, 0.055, pos + Vector3(0, 1.18, 0), iron, Vector3.ONE, 8)
    # weapon rack + rocks
    _box(n, Vector3(0.05, 0.46, 0.05), Vector3(-0.34, 0.23, -0.86), wood)
    _box(n, Vector3(0.05, 0.46, 0.05), Vector3(0.06, 0.23, -0.86), wood)
    _box(n, Vector3(0.44, 0.04, 0.05), Vector3(-0.14, 0.40, -0.86), wood)
    _sphere(n, 0.18, Vector3(0.76, 0.10, 0.60), rock, Vector3(1.2, 0.6, 1.0), 10)
    return n


func _build_pass_watchtower() -> Node3D:
    var n := Node3D.new()
    _contact_shadow(n, 2.5, 2.5)
    var stone := _mat(Color(0.70, 0.62, 0.47), 0.9)
    var stone_dark := _mat(Color(0.49, 0.43, 0.34), 0.92)
    var stone_light := _mat(Color(0.82, 0.74, 0.57), 0.86)
    var gold := _mat(Color(0.85, 0.66, 0.22), 0.35, 0.7)
    var turquoise := _mat(Color(0.10, 0.50, 0.53), 0.28, 0.35)
    var dark := _mat(Color(0.04, 0.06, 0.09), 0.9)
    var wood := _mat(Color(0.34, 0.24, 0.14), 0.9)
    var crimson := _mat(Color(0.50, 0.08, 0.13), 0.75)
    var ember := _mat(Color(1.0, 0.55, 0.18), 0.6, 0.0, Color(1.0, 0.38, 0.08), 1.5)
    _box(n, Vector3(1.5, 0.20, 1.5), Vector3(0, 0.10, 0), stone_dark)
    _box(n, Vector3(1.14, 1.18, 1.14), Vector3(0, 0.79, 0), stone)
    _box(n, Vector3(1.18, 0.11, 1.18), Vector3(0, 0.56, 0), stone_dark)
    _box(n, Vector3(1.30, 0.10, 1.30), Vector3(0, 1.40, 0), stone_light)
    _box(n, Vector3(1.32, 0.05, 1.32), Vector3(0, 1.32, 0), gold)
    _box(n, Vector3(1.20, 0.12, 1.20), Vector3(0, 1.00, 0), turquoise)
    # crenellations
    for i in 4:
        var off := -0.47 + float(i) * 0.31
        for s in [-1.0, 1.0]:
            _box(n, Vector3(0.15, 0.15, 0.14), Vector3(off, 1.52, s * 0.55), stone_light)
            _box(n, Vector3(0.14, 0.15, 0.15), Vector3(s * 0.55, 1.52, off), stone_light)
    # gatehouse arch on south face
    _box(n, Vector3(0.46, 0.66, 0.10), Vector3(0, 0.45, 0.60), dark)
    _box(n, Vector3(0.08, 0.72, 0.12), Vector3(-0.27, 0.46, 0.61), wood)
    _box(n, Vector3(0.08, 0.72, 0.12), Vector3(0.27, 0.46, 0.61), wood)
    _box(n, Vector3(0.64, 0.09, 0.13), Vector3(0, 0.84, 0.61), gold)
    # small turquoise dome roof + banner
    _cyl(n, 0.28, 0.32, 0.18, Vector3(0, 1.56, 0), stone_light, 18)
    _sphere(n, 0.31, Vector3(0, 1.76, 0), turquoise, Vector3(1, 0.95, 1), 18)
    _cyl(n, 0.0, 0.09, 0.22, Vector3(0, 2.03, 0), turquoise, 14)
    _sphere(n, 0.045, Vector3(0, 2.17, 0), gold, Vector3.ONE, 8)
    _cyl(n, 0.025, 0.03, 1.0, Vector3(0.62, 1.95, -0.45), wood, 8)
    _box(n, Vector3(0.30, 0.44, 0.025), Vector3(0.79, 2.26, -0.45), crimson)
    # torches by gate
    for sx in [-0.40, 0.40]:
        _sphere(n, 0.045, Vector3(sx, 0.62, 0.66), ember, Vector3.ONE, 8)
    return n


func _build_merchant_village() -> Node3D:
    var n := Node3D.new()
    _contact_shadow(n, 2.6, 2.6)
    var wall := _mat(Color(0.80, 0.70, 0.51), 0.9)
    var wall_dark := _mat(Color(0.62, 0.52, 0.37), 0.92)
    var roof := _mat(Color(0.55, 0.14, 0.13), 0.8)
    var turquoise := _mat(Color(0.10, 0.50, 0.52), 0.3, 0.32)
    var gold := _mat(Color(0.85, 0.66, 0.22), 0.35, 0.7)
    var dark := _mat(Color(0.05, 0.07, 0.09), 0.9)
    var wood := _mat(Color(0.36, 0.26, 0.15), 0.9)
    var leaf := _mat(Color(0.19, 0.40, 0.18), 0.82)
    var ember := _mat(Color(1.0, 0.55, 0.18), 0.6, 0.0, Color(1.0, 0.38, 0.08), 1.3)
    var houses := [Vector3(-0.48, 0, -0.30), Vector3(0.42, 0, -0.18), Vector3(-0.18, 0, 0.48), Vector3(0.58, 0, 0.46)]
    for i in houses.size():
        var p: Vector3 = houses[i]
        var w := 0.52 if i < 2 else 0.42
        _box(n, Vector3(w, 0.52, w), p + Vector3(0, 0.26, 0), wall if i % 2 == 0 else wall_dark)
        if i < 2:
            _sphere(n, w * 0.52, p + Vector3(0, 0.58, 0), turquoise if i == 0 else roof, Vector3(1, 0.85, 1), 14)
            _sphere(n, 0.03, p + Vector3(0, 0.86, 0), gold, Vector3.ONE, 8)
        else:
            _box(n, Vector3(w + 0.05, 0.06, w + 0.05), p + Vector3(0, 0.55, 0), roof)
        _box(n, Vector3(0.10, 0.24, 0.03), p + Vector3(0, 0.14, w * 0.5 + 0.02), dark)
    # market stalls with striped awnings
    for p in [Vector3(-0.62, 0, 0.30), Vector3(0.10, 0, -0.68)]:
        for sx in [-0.18, 0.18]:
            _cyl(n, 0.022, 0.026, 0.46, p + Vector3(sx, 0.23, 0.0), wood, 8)
        _box(n, Vector3(0.46, 0.045, 0.34), p + Vector3(0, 0.47, 0), roof, Vector3(0, 0, 10))
        _box(n, Vector3(0.46, 0.045, 0.12), p + Vector3(0, 0.48, 0.11), gold, Vector3(0, 0, 10))
    _palm(n, Vector3(0.94, 0.0, -0.62), 0.66, Vector3(0.10, 0, 0.0), leaf, wood)
    _sphere(n, 0.05, Vector3(0.02, 0.42, 0.56), ember, Vector3.ONE, 8)
    return n


func _build_scout_camp() -> Node3D:
    var n := Node3D.new()
    _contact_shadow(n, 2.2, 2.2)
    var canvas := _mat(Color(0.62, 0.53, 0.36), 0.9)
    var canvas_dark := _mat(Color(0.44, 0.37, 0.25), 0.92)
    var wood := _mat(Color(0.34, 0.24, 0.14), 0.9)
    var crimson := _mat(Color(0.52, 0.08, 0.13), 0.75)
    var gold := _mat(Color(0.85, 0.66, 0.22), 0.35, 0.7)
    var ember := _mat(Color(1.0, 0.52, 0.16), 0.6, 0.0, Color(1.0, 0.36, 0.08), 1.4)
    var iron := _mat(Color(0.33, 0.35, 0.39), 0.45, 0.55)
    _box(n, Vector3(0.78, 0.06, 0.68), Vector3(-0.25, 0.06, -0.12), canvas_dark)
    _prism(n, Vector3(0.68, 0.64, 0.62), Vector3(-0.25, 0.24, -0.12), canvas)
    _prism(n, Vector3(0.56, 0.46, 0.60), Vector3(-0.25, 0.48, -0.10), canvas_dark)
    # watch post
    _cyl(n, 0.06, 0.075, 1.12, Vector3(0.52, 0.56, -0.36), wood, 10)
    _box(n, Vector3(0.44, 0.06, 0.40), Vector3(0.52, 1.06, -0.36), wood)
    _box(n, Vector3(0.06, 0.34, 0.06), Vector3(0.36, 1.24, -0.50), wood)
    _box(n, Vector3(0.06, 0.34, 0.06), Vector3(0.68, 1.24, -0.50), wood)
    _box(n, Vector3(0.52, 0.06, 0.46), Vector3(0.52, 1.44, -0.36), crimson)
    _box(n, Vector3(0.52, 0.04, 0.06), Vector3(0.52, 1.44, -0.14), gold)
    _sphere(n, 0.04, Vector3(0.52, 1.52, -0.36), gold, Vector3.ONE, 8)
    # banner pole
    _cyl(n, 0.028, 0.034, 1.25, Vector3(-0.72, 0.62, 0.42), wood, 8)
    _box(n, Vector3(0.30, 0.50, 0.025), Vector3(-0.56, 0.96, 0.42), crimson)
    _sphere(n, 0.045, Vector3(-0.72, 1.28, 0.42), gold, Vector3.ONE, 8)
    # campfire and supplies
    _sphere(n, 0.10, Vector3(0.26, 0.14, 0.48), ember, Vector3(0.9, 1.6, 0.9), 10)
    _cyl(n, 0.0, 0.10, 0.28, Vector3(0.26, 0.28, 0.48), ember, 10)
    _box(n, Vector3(0.28, 0.16, 0.22), Vector3(-0.04, 0.10, 0.68), wood)
    _box(n, Vector3(0.10, 0.12, 0.08), Vector3(0.84, 0.10, 0.28), iron)
    return n


func _build_mountain_crag() -> Node3D:
    var n := Node3D.new()
    _contact_shadow(n, 2.8, 2.8)
    var rock := _mat(Color(0.42, 0.36, 0.29), 0.95)
    var rock_light := _mat(Color(0.57, 0.48, 0.36), 0.92)
    var rock_warm := _mat(Color(0.50, 0.40, 0.28), 0.94)
    var rock_dark := _mat(Color(0.27, 0.24, 0.20), 0.97)
    # angular rock shards (low-segment peaks) for a craggy desert massif
    var shards := [
        [Vector3(-0.12, 0.0, -0.08), 1.65, 1.15, 5, 12.0, rock],
        [Vector3(-0.34, 0.0, -0.22), 1.95, 0.78, 6, 35.0, rock_light],
        [Vector3(0.48, 0.0, 0.22), 1.45, 0.95, 5, 55.0, rock_dark],
        [Vector3(0.16, 0.0, -0.52), 1.25, 0.74, 6, 18.0, rock_warm],
        [Vector3(-0.52, 0.0, 0.36), 1.05, 0.78, 5, 70.0, rock_warm],
        [Vector3(0.10, 0.0, 0.58), 0.85, 0.66, 6, 5.0, rock],
        [Vector3(0.62, 0.0, -0.28), 0.90, 0.58, 5, 40.0, rock_light],
    ]
    for sh in shards:
        var base_pos: Vector3 = sh[0]
        var height: float = sh[1]
        var radius: float = sh[2]
        var segs: int = sh[3]
        var tilt: float = sh[4]
        var mat: Material = sh[5]
        var mi := _cyl(n, 0.06, radius, height, base_pos + Vector3(0, height * 0.42, 0), mat, segs)
        mi.rotation_degrees = Vector3(sin(tilt) * 7.0, tilt, cos(tilt) * 7.0)
    # boulders and strata blocks around the base
    _sphere(n, 0.34, Vector3(-0.68, 0.20, -0.06), rock, Vector3(1.15, 0.72, 0.95), 8)
    _sphere(n, 0.28, Vector3(0.58, 0.16, 0.58), rock_dark, Vector3(1.2, 0.68, 1.0), 8)
    _box(n, Vector3(0.46, 0.26, 0.34), Vector3(0.30, 0.14, -0.68), rock_warm, Vector3(0, 24, 8))
    _box(n, Vector3(0.34, 0.22, 0.40), Vector3(-0.58, 0.12, 0.70), rock_light, Vector3(0, -18, -6))
    var shrub := _mat(Color(0.24, 0.31, 0.17), 0.92)
    _sphere(n, 0.11, Vector3(-0.62, 0.54, 0.20), shrub, Vector3(1.5, 0.7, 1.2), 8)
    _sphere(n, 0.09, Vector3(0.74, 0.42, 0.04), shrub, Vector3(1.4, 0.7, 1.1), 8)
    return n


func _build_mountain_crag_b() -> Node3D:
    var n := Node3D.new()
    _contact_shadow(n, 2.8, 2.8)
    var rock := _mat(Color(0.38, 0.33, 0.27), 0.95)
    var rock_light := _mat(Color(0.53, 0.45, 0.34), 0.92)
    var rock_warm := _mat(Color(0.46, 0.37, 0.26), 0.94)
    var rock_dark := _mat(Color(0.24, 0.21, 0.18), 0.97)
    var shards := [
        [Vector3(0.26, 0.0, -0.16), 1.50, 1.05, 5, 28.0, rock],
        [Vector3(0.52, 0.0, -0.38), 1.85, 0.72, 6, 58.0, rock_light],
        [Vector3(-0.44, 0.0, 0.18), 1.32, 0.88, 5, 12.0, rock_dark],
        [Vector3(-0.12, 0.0, 0.50), 1.12, 0.70, 6, 44.0, rock_warm],
        [Vector3(-0.60, 0.0, -0.34), 0.96, 0.72, 5, 33.0, rock],
        [Vector3(0.30, 0.0, 0.56), 0.82, 0.60, 6, 80.0, rock_light],
        [Vector3(-0.36, 0.0, 0.62), 0.72, 0.50, 5, 22.0, rock_warm],
    ]
    for sh in shards:
        var base_pos: Vector3 = sh[0]
        var height: float = sh[1]
        var radius: float = sh[2]
        var segs: int = sh[3]
        var tilt: float = sh[4]
        var mat: Material = sh[5]
        var mi := _cyl(n, 0.05, radius, height, base_pos + Vector3(0, height * 0.42, 0), mat, segs)
        mi.rotation_degrees = Vector3(cos(tilt) * 8.0, tilt + 25.0, sin(tilt) * 8.0)
    _sphere(n, 0.32, Vector3(0.64, 0.18, 0.16), rock, Vector3(1.1, 0.7, 0.95), 8)
    _sphere(n, 0.26, Vector3(-0.54, 0.14, 0.58), rock_dark, Vector3(1.15, 0.66, 1.0), 8)
    _box(n, Vector3(0.42, 0.22, 0.34), Vector3(-0.18, 0.12, -0.68), rock_warm, Vector3(0, -22, 6))
    var shrub := _mat(Color(0.24, 0.31, 0.17), 0.92)
    _sphere(n, 0.10, Vector3(-0.74, 0.48, 0.02), shrub, Vector3(1.5, 0.7, 1.2), 8)
    _sphere(n, 0.08, Vector3(0.66, 0.40, 0.42), shrub, Vector3(1.4, 0.7, 1.1), 8)
    return n


func _build_palm_cluster() -> Node3D:
    var n := Node3D.new()
    _contact_shadow(n, 2.2, 2.2)
    var leaf := _mat(Color(0.20, 0.42, 0.19), 0.8)
    var leaf_dark := _mat(Color(0.14, 0.31, 0.16), 0.84)
    var trunk := _mat(Color(0.36, 0.26, 0.16), 0.9)
    var rock := _mat(Color(0.52, 0.47, 0.38), 0.9)
    _palm(n, Vector3(-0.30, 0.0, 0.12), 0.95, Vector3(-0.12, 0, 0.05), leaf, trunk)
    _palm(n, Vector3(0.34, 0.0, -0.18), 1.10, Vector3(0.14, 0, -0.06), leaf_dark, trunk)
    _palm(n, Vector3(0.18, 0.0, 0.42), 0.75, Vector3(0.06, 0, 0.10), leaf, trunk)
    _sphere(n, 0.16, Vector3(-0.02, 0.08, -0.48), rock, Vector3(1.4, 0.55, 1.0), 10)
    _sphere(n, 0.10, Vector3(0.54, 0.06, 0.24), rock, Vector3(1.2, 0.5, 1.1), 10)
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
    print("SPRITE_SAVED %s %dx%d" % [name, image.get_width(), image.get_height()])
    world_root.remove_child(model)
    model.queue_free()
    await process_frame
