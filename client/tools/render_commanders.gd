extends SceneTree
## Original painted-style royal commander portraits rendered offline in Godot 3D.
## Four original characters (no third-party or Lilith likenesses), consistent
## royal palette and lighting. Outputs 512x512 PNGs in res://assets/commanders/.

const OUT_DIR := "res://assets/commanders/"
const SIZE := 512
const BG_SHADER := """
shader_type spatial;
render_mode unshaded;
uniform vec3 top_color : source_color = vec3(0.035, 0.07, 0.12);
uniform vec3 bottom_color : source_color = vec3(0.015, 0.02, 0.035);
uniform vec3 aura_color : source_color = vec3(0.55, 0.36, 0.12);
uniform vec3 rim_color : source_color = vec3(0.48, 0.08, 0.11);
void fragment() {
    vec2 uv = UV;
    vec3 col = mix(top_color, bottom_color, uv.y);
    vec2 c = uv - vec2(0.5, 0.42);
    float d = length(c * vec2(1.0, 1.25));
    col += aura_color * smoothstep(0.55, 0.0, d) * 0.55;
    col += vec3(0.9, 0.72, 0.32) * smoothstep(0.055, 0.0, abs(length(c) - 0.30)) * 0.09;
    col += rim_color * smoothstep(0.65, 0.1, length(uv - vec2(0.15, 0.45))) * 0.20;
    // painterly canvas grain
    float n = fract(sin(dot(floor(uv * 420.0), vec2(12.9898, 78.233))) * 43758.5453);
    col += (n - 0.5) * 0.035;
    float vig = smoothstep(1.05, 0.35, length((uv - 0.5) * vec2(1.05, 1.12)));
    col *= mix(0.55, 1.0, vig);
    ALBEDO = col;
}
"""

var viewport: SubViewport
var world_root: Node3D
var camera: Camera3D
var _detail_tex: Texture2D


func _initialize() -> void:
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
    _setup_stage()
    await process_frame
    var builders := {
        "ardeshir": Callable(self, "_build_ardeshir"),
        "shapur": Callable(self, "_build_shapur"),
        "farrokh": Callable(self, "_build_farrokh"),
        "kianoush": Callable(self, "_build_kianoush"),
    }
    for name in builders.keys():
        await _render(name, builders[name])
    print("COMMANDER_PORTRAITS_RENDERED count=%d" % builders.size())
    quit(0)


func _setup_stage() -> void:
    viewport = SubViewport.new()
    viewport.size = Vector2i(SIZE, SIZE)
    viewport.transparent_bg = false
    viewport.own_world_3d = true
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    viewport.msaa_3d = Viewport.MSAA_2X
    root.add_child(viewport)
    world_root = Node3D.new()
    viewport.add_child(world_root)
    camera = Camera3D.new()
    camera.fov = 32.0
    camera.near = 0.1
    camera.far = 30.0
    camera.look_at_from_position(Vector3(0.0, 1.48, 3.35), Vector3(0.0, 1.40, 0.0), Vector3.UP)
    camera.current = true
    world_root.add_child(camera)

    var key := DirectionalLight3D.new()
    key.rotation_degrees = Vector3(-26.0, -32.0, 0.0)
    key.light_color = Color(1.0, 0.86, 0.66)
    key.light_energy = 1.55
    key.shadow_enabled = true
    key.directional_shadow_max_distance = 12.0
    world_root.add_child(key)
    var fill := DirectionalLight3D.new()
    fill.rotation_degrees = Vector3(-8.0, 48.0, 0.0)
    fill.light_color = Color(0.48, 0.62, 0.94)
    fill.light_energy = 0.55
    fill.shadow_enabled = false
    world_root.add_child(fill)
    var rim := DirectionalLight3D.new()
    rim.rotation_degrees = Vector3(-14.0, 165.0, 0.0)
    rim.light_color = Color(1.0, 0.52, 0.25)
    rim.light_energy = 1.10
    rim.shadow_enabled = false
    world_root.add_child(rim)

    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.02, 0.035, 0.06)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.42, 0.48, 0.64)
    env.ambient_light_energy = 0.46
    env.tonemap_mode = Environment.TONE_MAPPER_ACES
    env.tonemap_exposure = 1.02
    var env_node := WorldEnvironment.new()
    env_node.environment = env
    world_root.add_child(env_node)

    if ResourceLoader.exists("res://assets/map/sprites/detail_noise.png"):
        _detail_tex = load("res://assets/map/sprites/detail_noise.png")

    var bg_mesh := QuadMesh.new()
    bg_mesh.size = Vector2(7.0, 7.0)
    var bg := MeshInstance3D.new()
    bg.mesh = bg_mesh
    bg.position = Vector3(0, 1.1, -1.4)
    var bg_mat := ShaderMaterial.new()
    var sh := Shader.new()
    sh.code = BG_SHADER
    bg_mat.shader = sh
    bg.material_override = bg_mat
    world_root.add_child(bg)


func _mat(color: Color, rough: float = 0.82, metal: float = 0.0, emission: Color = Color(0, 0, 0), emission_energy: float = 0.0, detail: bool = true) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = rough
    m.metallic = metal
    if detail and emission_energy <= 0.0:
        if _detail_tex != null:
            m.albedo_texture = _detail_tex
        m.uv1_triplanar = true
        m.uv1_scale = Vector3(3.2, 3.2, 3.2)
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


func _sphere(parent: Node3D, radius: float, pos: Vector3, material: Material, scale_v: Vector3 = Vector3.ONE, seg: int = 28) -> MeshInstance3D:
    var m := SphereMesh.new()
    m.radius = radius
    m.height = radius * 2.0
    m.radial_segments = seg
    m.rings = 14
    return _node(parent, m, pos, material, scale_v)


func _torus(parent: Node3D, inner: float, outer: float, pos: Vector3, material: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var m := TorusMesh.new()
    m.inner_radius = inner
    m.outer_radius = outer
    m.rings = 28
    m.ring_segments = 10
    return _node(parent, m, pos, material, Vector3.ONE, rot_deg)


func _palette() -> Dictionary:
    return {
        "skin": _mat(Color(0.62, 0.44, 0.31), 0.78, 0.0, Color(0, 0, 0), 0.0, false),
        "skin_shadow": _mat(Color(0.46, 0.31, 0.22), 0.82, 0.0, Color(0, 0, 0), 0.0, false),
        "lip": _mat(Color(0.40, 0.24, 0.20), 0.82, 0.0, Color(0, 0, 0), 0.0, false),
        "eye": _mat(Color(0.05, 0.04, 0.04), 0.35, 0.0, Color(0, 0, 0), 0.0, false),
        "eye_white": _mat(Color(0.80, 0.78, 0.70), 0.45, 0.0, Color(0, 0, 0), 0.0, false),
        "beard": _mat(Color(0.10, 0.075, 0.06), 0.92, 0.0, Color(0, 0, 0), 0.0, false),
        "beard_grey": _mat(Color(0.34, 0.33, 0.32), 0.92, 0.0, Color(0, 0, 0), 0.0, false),
        "gold": _mat(Color(0.86, 0.66, 0.22), 0.32, 0.78),
        "gold_dark": _mat(Color(0.55, 0.39, 0.11), 0.42, 0.65),
        "steel": _mat(Color(0.38, 0.41, 0.46), 0.38, 0.72),
        "steel_dark": _mat(Color(0.20, 0.23, 0.27), 0.46, 0.64),
        "turquoise": _mat(Color(0.06, 0.42, 0.46), 0.26, 0.38),
        "crimson": _mat(Color(0.50, 0.07, 0.11), 0.78),
        "crimson_dark": _mat(Color(0.30, 0.045, 0.07), 0.84),
        "navy": _mat(Color(0.04, 0.075, 0.13), 0.86),
        "leather": _mat(Color(0.28, 0.19, 0.11), 0.88),
        "leather_light": _mat(Color(0.42, 0.30, 0.17), 0.85),
        "fur": _mat(Color(0.25, 0.20, 0.15), 0.95),
        "olive": _mat(Color(0.22, 0.27, 0.16), 0.88),
        "turban": _mat(Color(0.70, 0.64, 0.50), 0.88),
    }


func _base_bust(pal: Dictionary, torso_mat: Material, shoulder_mat: Material, cloak: Material) -> Node3D:
    var n := Node3D.new()
    # heavy cloak falling behind both shoulders
    _box(n, Vector3(1.62, 0.38, 0.46), Vector3(0, 0.96, -0.20), cloak)
    _box(n, Vector3(0.46, 1.35, 0.20), Vector3(-0.80, 0.55, -0.14), cloak, Vector3(0, 0, 10))
    _box(n, Vector3(0.46, 1.35, 0.20), Vector3(0.80, 0.55, -0.14), cloak, Vector3(0, 0, -10))
    # torso + layered shoulder plates (angular, not round balls)
    _box(n, Vector3(1.08, 0.94, 0.54), Vector3(0, 0.55, 0), torso_mat)
    _box(n, Vector3(1.46, 0.20, 0.62), Vector3(0, 0.94, 0.0), shoulder_mat)
    for sx in [-1.0, 1.0]:
        _box(n, Vector3(0.42, 0.28, 0.58), Vector3(sx * 0.66, 0.94, 0.0), shoulder_mat, Vector3(0, 0, sx * -16.0))
        _box(n, Vector3(0.34, 0.16, 0.54), Vector3(sx * 0.74, 0.78, 0.0), shoulder_mat, Vector3(0, 0, sx * -20.0))
        _torus(n, 0.20, 0.25, Vector3(sx * 0.62, 0.94, 0.05), pal["gold"], Vector3(90, 0, 0))
    # gorget and high collar
    _cyl(n, 0.26, 0.36, 0.20, Vector3(0, 1.05, 0.02), pal["steel_dark"], 20)
    _cyl(n, 0.275, 0.275, 0.05, Vector3(0, 1.13, 0.02), pal["gold"], 20)
    # neck
    _cyl(n, 0.15, 0.19, 0.30, Vector3(0, 1.27, 0.0), pal["skin_shadow"], 18)
    # sculpted head (longer, narrower, serious)
    _sphere(n, 0.36, Vector3(0, 1.57, 0.02), pal["skin"], Vector3(0.84, 1.08, 0.90), 32)
    _sphere(n, 0.25, Vector3(0, 1.38, 0.10), pal["skin"], Vector3(0.88, 1.0, 0.82), 24)
    # cheekbones / temples shadow planes
    for sx in [-1.0, 1.0]:
        _sphere(n, 0.09, Vector3(sx * 0.115, 1.50, 0.255), pal["skin"], Vector3(1.0, 0.7, 0.5), 12)
    # ears
    _sphere(n, 0.07, Vector3(-0.295, 1.55, 0.01), pal["skin"], Vector3(0.45, 1.15, 0.75), 12)
    _sphere(n, 0.07, Vector3(0.295, 1.55, 0.01), pal["skin"], Vector3(0.45, 1.15, 0.75), 12)
    # narrow stern eyes tucked under heavy brows
    for sx in [-1.0, 1.0]:
        _sphere(n, 0.038, Vector3(sx * 0.125, 1.595, 0.278), pal["eye_white"], Vector3(1.45, 0.42, 0.30), 12)
        _sphere(n, 0.021, Vector3(sx * 0.125, 1.595, 0.296), pal["eye"], Vector3(1.0, 1.0, 0.4), 10)
        _box(n, Vector3(0.17, 0.05, 0.07), Vector3(sx * 0.125, 1.632, 0.275), pal["beard"], Vector3(0, 0, sx * -13.0))
        _box(n, Vector3(0.14, 0.02, 0.05), Vector3(sx * 0.125, 1.624, 0.29), pal["skin_shadow"], Vector3(0, 0, sx * -10.0))
    # strong nose bridge and wedge
    _box(n, Vector3(0.065, 0.14, 0.10), Vector3(0, 1.565, 0.315), pal["skin_shadow"], Vector3(-10, 0, 0))
    _box(n, Vector3(0.085, 0.10, 0.11), Vector3(0, 1.49, 0.355), pal["skin"], Vector3(-18, 0, 0))
    _box(n, Vector3(0.12, 0.035, 0.06), Vector3(0, 1.445, 0.355), pal["skin_shadow"])
    _box(n, Vector3(0.12, 0.045, 0.06), Vector3(0, 1.375, 0.305), pal["lip"])
    return n


func _add_beard(n: Node3D, pal: Dictionary, beard_mat: Material, length: float) -> void:
    # full cheek/jaw beard blending into temple hair
    _sphere(n, 0.29, Vector3(0, 1.33, 0.12), beard_mat, Vector3(0.96, 0.88, 0.78), 24)
    _sphere(n, 0.20, Vector3(0, 1.16 - length * 0.22, 0.15), beard_mat, Vector3(0.86, 1.28, 0.68), 20)
    _cyl(n, 0.0, 0.135, 0.30 + length * 0.32, Vector3(0, 1.05 - length * 0.36, 0.12), beard_mat, 16)
    # thick moustache over the mouth
    _box(n, Vector3(0.27, 0.065, 0.075), Vector3(0, 1.405, 0.30), beard_mat, Vector3(0, 0, 8))
    _box(n, Vector3(0.27, 0.065, 0.075), Vector3(0, 1.405, 0.30), beard_mat, Vector3(0, 0, -8))
    # sideburns
    for sx in [-1.0, 1.0]:
        _box(n, Vector3(0.075, 0.30, 0.20), Vector3(sx * 0.255, 1.50, 0.09), beard_mat, Vector3(0, 0, sx * -6.0))


func _add_turban(n: Node3D, pal: Dictionary, cloth: Material, tall: bool, band_mat: Material) -> void:
    _cyl(n, 0.30 + (0.04 if tall else 0.0), 0.36, 0.44 + (0.20 if tall else 0.0), Vector3(0, 1.85 + (0.08 if tall else 0.0), 0.0), cloth, 24)
    _sphere(n, 0.30 + (0.03 if tall else 0.0), Vector3(0, 1.98 + (0.18 if tall else 0.0), 0.0), cloth, Vector3(1.0, 0.55, 1.0), 22)
    _torus(n, 0.30, 0.38, Vector3(0, 1.68, 0.0), band_mat, Vector3(6, 0, 0))
    _sphere(n, 0.075, Vector3(0, 1.72, 0.36), pal["turquoise"], Vector3(1.0, 1.2, 0.65), 14)
    _torus(n, 0.045, 0.10, Vector3(0, 1.72, 0.365), band_mat, Vector3(90, 0, 0))
    # feather plume
    _box(n, Vector3(0.07, 0.50, 0.05), Vector3(0.10, 2.30 + (0.18 if tall else 0.0), -0.12), pal["crimson"], Vector3(-8, 0, -14))
    _sphere(n, 0.075, Vector3(0.17, 2.54 + (0.18 if tall else 0.0), -0.18), pal["crimson"], Vector3(0.8, 1.3, 0.5), 10)
    _sphere(n, 0.045, Vector3(0.10, 1.86, 0.36), pal["turquoise"], Vector3(1, 1, 0.6), 10)


func _build_ardeshir() -> Node3D:
    var pal := _palette()
    var n := _base_bust(pal, _mat(Color(0.46, 0.40, 0.30), 0.72, 0.25), _mat(Color(0.60, 0.50, 0.32), 0.45, 0.55), pal["crimson_dark"])
    # scale armor bands and central gold medallion
    for i in 4:
        _box(n, Vector3(1.26, 0.05, 0.60), Vector3(0, 0.30 + float(i) * 0.16, 0), pal["gold_dark"])
    _sphere(n, 0.16, Vector3(0, 0.78, 0.32), pal["gold"], Vector3(1.0, 1.0, 0.45), 18)
    _sphere(n, 0.085, Vector3(0, 0.78, 0.36), pal["turquoise"], Vector3(1.0, 1.0, 0.5), 14)
    # layered pauldrons
    for sx in [-1.0, 1.0]:
        _box(n, Vector3(0.50, 0.16, 0.62), Vector3(sx * 0.66, 1.02, 0.02), pal["steel"], Vector3(0, 0, sx * -18.0))
        _box(n, Vector3(0.44, 0.12, 0.58), Vector3(sx * 0.76, 0.90, 0.02), pal["steel_dark"], Vector3(0, 0, sx * -24.0))
    # royal helmet: turquoise dome, gold brow band, nose guard, chainmail aventail, plumes
    _cyl(n, 0.27, 0.35, 0.34, Vector3(0, 1.80, 0.0), pal["steel"], 24)
    _sphere(n, 0.34, Vector3(0, 2.00, 0.0), pal["turquoise"], Vector3(1.0, 0.9, 1.0), 24)
    _cyl(n, 0.0, 0.11, 0.30, Vector3(0, 2.34, 0.0), pal["gold"], 16)
    _sphere(n, 0.07, Vector3(0, 2.51, 0.0), pal["gold"], Vector3(1.0, 1.25, 1.0), 14)
    _torus(n, 0.30, 0.40, Vector3(0, 1.69, 0.0), pal["gold"], Vector3(6, 0, 0))
    # brow / cheek guards
    _box(n, Vector3(0.62, 0.015, 0.40), Vector3(0, 1.585, 0.30), pal["gold_dark"], Vector3(18, 0, 0))
    _box(n, Vector3(0.065, 0.30, 0.07), Vector3(0, 1.66, 0.335), pal["gold"], Vector3(6, 0, 0))
    for sx in [-1.0, 1.0]:
        _box(n, Vector3(0.075, 0.36, 0.24), Vector3(sx * 0.29, 1.45, 0.11), pal["steel_dark"], Vector3(0, 0, sx * -10.0))
        _box(n, Vector3(0.045, 0.11, 0.04), Vector3(sx * 0.19, 1.63, 0.325), pal["turquoise"])
    # chainmail neck guard
    for i in 3:
        _box(n, Vector3(0.70 - float(i) * 0.10, 0.05, 0.45), Vector3(0, 1.58 - float(i) * 0.07, -0.06 - float(i) * 0.02), pal["steel_dark"], Vector3(-10, 0, 0))
    # grim beard + moustache
    _add_beard(n, pal, pal["beard"], 1.1)
    # twin crimson plumes
    _box(n, Vector3(0.09, 0.48, 0.06), Vector3(-0.04, 2.40, -0.16), pal["crimson"], Vector3(-20, 0, 8))
    _sphere(n, 0.10, Vector3(-0.02, 2.66, -0.26), pal["crimson"], Vector3(0.9, 1.4, 0.55), 10)
    return n


func _build_shapur() -> Node3D:
    var pal := _palette()
    var n := _base_bust(pal, _mat(Color(0.32, 0.24, 0.16), 0.84, 0.1), _mat(Color(0.25, 0.27, 0.30), 0.42, 0.7), pal["crimson"])
    # leather chest harness + lamellar plates
    for i in 3:
        _box(n, Vector3(1.16, 0.06, 0.60), Vector3(0, 0.46 + float(i) * 0.18, 0), pal["leather_light"])
    _box(n, Vector3(0.10, 0.9, 0.60), Vector3(-0.32, 0.62, 0), pal["gold"], Vector3(0, 0, 18))
    _box(n, Vector3(0.10, 0.9, 0.60), Vector3(0.32, 0.62, 0), pal["gold"], Vector3(0, 0, -18))
    # fur mantle over shoulders
    for sx in [-1.0, 1.0]:
        _sphere(n, 0.25, Vector3(sx * 0.60, 1.00, 0.04), pal["fur"], Vector3(1.25, 0.55, 1.0), 18)
        _sphere(n, 0.16, Vector3(sx * 0.72, 1.02, 0.10), pal["fur"], Vector3(1.2, 0.5, 1.0), 14)
    # pointed steel/crimson helmet with long horsehair plume
    _cyl(n, 0.24, 0.34, 0.32, Vector3(0, 1.82, 0.0), pal["steel"], 24)
    _sphere(n, 0.32, Vector3(0, 2.02, 0.0), pal["steel"], Vector3(1.0, 0.95, 1.0), 24)
    _cyl(n, 0.0, 0.10, 0.34, Vector3(0, 2.36, 0.0), pal["gold"], 16)
    _torus(n, 0.29, 0.40, Vector3(0, 1.70, 0.0), pal["gold"], Vector3(8, 0, 0))
    _sphere(n, 0.085, Vector3(0, 1.76, 0.35), pal["turquoise"], Vector3(1.0, 1.25, 0.55), 14)
    _box(n, Vector3(0.06, 0.32, 0.07), Vector3(0, 1.68, 0.335), pal["steel_dark"], Vector3(8, 0, 0))
    for sx in [-1.0, 1.0]:
        _box(n, Vector3(0.07, 0.42, 0.24), Vector3(sx * 0.29, 1.46, 0.10), pal["steel"], Vector3(0, 0, sx * -12.0))
        _box(n, Vector3(0.05, 0.10, 0.04), Vector3(sx * 0.18, 1.64, 0.325), pal["gold"])
    # sweeping dark crimson horsehair crest
    for i in 5:
        var t := float(i) / 4.0
        _box(n, Vector3(0.10, 0.42, 0.10), Vector3(0.0 + t * 0.10, 2.30 + t * 0.28, -0.22 - t * 0.24), pal["crimson_dark"], Vector3(-24 - t * 36.0, 0, 0))
    _sphere(n, 0.12, Vector3(0.07, 2.72, -0.50), pal["crimson_dark"], Vector3(0.8, 1.5, 0.55), 10)
    # trimmed moustache and short beard
    _add_beard(n, pal, pal["beard"], 0.55)
    # lance shaft behind shoulder
    _cyl(n, 0.035, 0.045, 3.0, Vector3(0.95, 1.25, -0.30), pal["leather_light"], 10, Vector3(0, 0, -9))
    _sphere(n, 0.10, Vector3(1.18, 2.60, -0.30), pal["steel"], Vector3(0.6, 1.7, 0.5), 12)
    return n


func _build_farrokh() -> Node3D:
    var pal := _palette()
    var n := _base_bust(pal, _mat(Color(0.28, 0.32, 0.20), 0.88, 0.0), _mat(Color(0.38, 0.28, 0.17), 0.88, 0.0), pal["olive"])
    # leather straps, bracers and beryls
    _box(n, Vector3(0.14, 0.90, 0.60), Vector3(-0.24, 0.62, 0), pal["leather"])
    _box(n, Vector3(0.14, 0.90, 0.60), Vector3(0.24, 0.62, 0), pal["leather"])
    _sphere(n, 0.13, Vector3(0, 0.72, 0.33), pal["gold"], Vector3(1.0, 1.0, 0.4), 16)
    _sphere(n, 0.07, Vector3(0, 0.72, 0.37), pal["turquoise"], Vector3(1.0, 1.0, 0.5), 12)
    for sx in [-1.0, 1.0]:
        _box(n, Vector3(0.42, 0.16, 0.58), Vector3(sx * 0.62, 0.98, 0.02), pal["leather_light"], Vector3(0, 0, sx * -16.0))
        _box(n, Vector3(0.34, 0.12, 0.52), Vector3(sx * 0.72, 0.84, 0.0), pal["olive"], Vector3(0, 0, sx * -20.0))
    # crimson/olive turban with gold circlet and long feather
    _add_turban(n, pal, pal["crimson_dark"], false, pal["gold"])
    _torus(n, 0.31, 0.36, Vector3(0, 1.71, 0.0), pal["olive"], Vector3(6, 0, 0))
    _sphere(n, 0.065, Vector3(0.0, 1.78, 0.36), pal["gold"], Vector3(1.1, 1.2, 0.6), 12)
    _box(n, Vector3(0.06, 0.60, 0.045), Vector3(-0.22, 2.42, -0.10), pal["gold"], Vector3(-10, 0, 12))
    _sphere(n, 0.06, Vector3(-0.29, 2.70, -0.16), pal["gold"], Vector3(0.8, 1.5, 0.4), 10)
    # light beard and sharp brows
    _add_beard(n, pal, pal["beard"], 0.35)
    # bow over shoulder + quiver
    _torus(n, 0.72, 0.79, Vector3(-0.74, 1.38, -0.48), pal["leather_light"], Vector3(0, 0, 12))
    _cyl(n, 0.012, 0.012, 1.54, Vector3(-0.74, 1.38, -0.46), pal["turban"], 6, Vector3(0, 0, 12))
    _cyl(n, 0.11, 0.13, 0.75, Vector3(0.72, 1.34, -0.48), pal["leather"], 14, Vector3(0, 0, -18))
    for i in 3:
        _box(n, Vector3(0.025, 0.55, 0.025), Vector3(0.60 + float(i) * 0.05, 1.82, -0.48), pal["gold_dark"], Vector3(0, 0, -18))
        _sphere(n, 0.035, Vector3(0.52 + float(i) * 0.05, 2.13, -0.48), pal["crimson"], Vector3(0.8, 1.4, 0.4), 8)
    return n


func _build_kianoush() -> Node3D:
    var pal := _palette()
    var n := _base_bust(pal, _mat(Color(0.06, 0.10, 0.17), 0.85, 0.0), _mat(Color(0.10, 0.14, 0.22), 0.82, 0.1), pal["navy"])
    # royal robe with gold trim and astrolabe medallion
    _box(n, Vector3(0.12, 1.0, 0.62), Vector3(-0.30, 0.60, 0), pal["gold"])
    _box(n, Vector3(0.12, 1.0, 0.62), Vector3(0.30, 0.60, 0), pal["gold"])
    _box(n, Vector3(1.20, 0.06, 0.62), Vector3(0, 0.28, 0), pal["gold"])
    # astrolabe ring on chest
    _torus(n, 0.12, 0.17, Vector3(0, 0.76, 0.33), pal["gold"], Vector3(90, 0, 0))
    for ang in [0.0, 45.0, 90.0, 135.0]:
        _box(n, Vector3(0.02, 0.32, 0.02), Vector3(0, 0.76, 0.34), pal["gold_dark"], Vector3(0, 0, ang))
    _sphere(n, 0.07, Vector3(0, 0.76, 0.36), pal["turquoise"], Vector3(1.0, 1.0, 0.5), 12)
    for sx in [-1.0, 1.0]:
        _box(n, Vector3(0.46, 0.18, 0.60), Vector3(sx * 0.64, 0.98, 0.02), pal["navy"], Vector3(0, 0, sx * -16.0))
        _box(n, Vector3(0.36, 0.12, 0.54), Vector3(sx * 0.74, 0.84, 0.0), pal["navy"], Vector3(0, 0, sx * -22.0))
        _box(n, Vector3(0.40, 0.05, 0.05), Vector3(sx * 0.68, 1.00, 0.30), pal["gold_dark"])
    # tall royal astrolabe turban with turquoise jewel and gold rod
    _add_turban(n, pal, pal["navy"], true, pal["gold"])
    _torus(n, 0.28, 0.34, Vector3(0, 2.02, 0.0), pal["gold"], Vector3(6, 0, 0))
    _sphere(n, 0.09, Vector3(0, 2.10, 0.31), pal["turquoise"], Vector3(1.0, 1.2, 0.6), 14)
    _torus(n, 0.06, 0.11, Vector3(0, 2.10, 0.32), pal["gold"], Vector3(90, 0, 0))
    _cyl(n, 0.02, 0.025, 0.42, Vector3(0, 2.55, 0.0), pal["gold"], 10)
    _sphere(n, 0.055, Vector3(0, 2.78, 0.0), pal["gold"], Vector3(1.0, 1.0, 1.0), 12)
    # grey beard, older lined face
    _add_beard(n, pal, pal["beard_grey"], 1.35)
    _box(n, Vector3(0.50, 0.05, 0.06), Vector3(0, 1.72, 0.28), pal["gold"], Vector3(20, 0, 0))
    return n


func _render(name: String, builder: Callable) -> void:
    var model: Node3D = builder.call()
    world_root.add_child(model)
    for i in 3:
        await process_frame
    await RenderingServer.frame_post_draw
    var image := viewport.get_texture().get_image()
    var target := OUT_DIR + name + ".png"
    var err := image.save_png(ProjectSettings.globalize_path(target))
    if err != OK:
        push_error("portrait save failed: %s (%d)" % [target, err])
        quit(1)
        return
    print("COMMANDER_PORTRAIT_SAVED %s %dx%d" % [name, image.get_width(), image.get_height()])
    world_root.remove_child(model)
    model.queue_free()
    await process_frame
