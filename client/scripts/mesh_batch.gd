extends RefCounted
## Procedural original 3D geometry builder for Throne and Sword (Art Pass 4).
## Accumulates low-poly royal architecture / props / units into material
## buckets so every static scene commits as a handful of merged meshes
## (one draw call per material bucket -> weak-phone <=150 draw calls).
## Coordinates: 1.0 unit = 1 isometric tile step; +Y is up.

var buckets: Dictionary = {}
var tri_count: int = 0


func _bucket(mat: String) -> Dictionary:
	if not buckets.has(mat):
		buckets[mat] = {
			"v": PackedVector3Array(),
			"n": PackedVector3Array(),
			"c": PackedColorArray(),
			"uv": PackedVector2Array(),
			"idx": PackedInt32Array(),
		}
	return buckets[mat]


func is_empty() -> bool:
	return buckets.is_empty()


func _push_vertex(b: Dictionary, p: Vector3, n: Vector3, c: Color, uv: Vector2) -> int:
	var i: int = b["v"].size()
	b["v"].append(p)
	b["n"].append(n)
	b["c"].append(c)
	b["uv"].append(uv)
	return i


func _emit_quad(mat: String, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n0: Vector3, n1: Vector3, n2: Vector3, n3: Vector3, c0: Color, c1: Color, c2: Color, c3: Color, uv0: Vector2, uv1: Vector2, uv2: Vector2, uv3: Vector2, hint: Vector3) -> void:
	var b := _bucket(mat)
	var i0 := _push_vertex(b, p0, n0, c0, uv0)
	var i1 := _push_vertex(b, p1, n1, c1, uv1)
	var i2 := _push_vertex(b, p2, n2, c2, uv2)
	var i3 := _push_vertex(b, p3, n3, c3, uv3)
	# Two triangles (p0,p1,p2) and (p0,p2,p3). Decide winding vs outward hint.
	var cr := (p1 - p0).cross(p2 - p0)
	var idx: PackedInt32Array = b["idx"]
	if cr.dot(hint) >= 0.0:
		# CCW relative to hint; Godot front faces are clockwise.
		idx.append(i0)
		idx.append(i2)
		idx.append(i1)
		idx.append(i0)
		idx.append(i3)
		idx.append(i2)
	else:
		idx.append(i0)
		idx.append(i1)
		idx.append(i2)
		idx.append(i0)
		idx.append(i2)
		idx.append(i3)
	b["idx"] = idx
	tri_count += 2


func add_quad(mat: String, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, color: Color, color_top: Color = Color(-1, 0, 0), double_sided: bool = false) -> void:
	var cr := (p1 - p0).cross(p2 - p0)
	if cr.length_squared() < 1e-12:
		return
	var n := cr.normalized()
	var c2 := color if color_top.r < 0.0 else color_top
	_emit_quad(mat, p0, p1, p2, p3, n, n, n, n, color, color, c2, c2, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), n)
	if double_sided:
		_emit_quad(mat, p0, p3, p2, p1, -n, -n, -n, -n, color, c2, c2, color, Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), -n)


func add_box(mat: String, center: Vector3, size: Vector3, color: Color, rot_y: float = 0.0, top_tint: float = 1.06, side_tint: float = 1.0, skip_bottom: bool = true) -> void:
	add_box_rot(mat, center, size, color, Vector3(0.0, rot_y, 0.0), top_tint, side_tint, skip_bottom)


func add_box_rot(mat: String, center: Vector3, size: Vector3, color: Color, rot_euler: Vector3 = Vector3.ZERO, top_tint: float = 1.06, side_tint: float = 1.0, skip_bottom: bool = true) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var basis := Basis.from_euler(rot_euler)
	var corners: Array = []
	for i in 8:
		var lx := hx if (i & 1) != 0 else -hx
		var ly := hy if (i & 2) != 0 else -hy
		var lz := hz if (i & 4) != 0 else -hz
		corners.append(center + basis * Vector3(lx, ly, lz))
	var ctop := color * Color(top_tint, top_tint, top_tint, 1.0)
	ctop.a = color.a
	var cside := color * Color(side_tint, side_tint, side_tint, 1.0)
	cside.a = color.a
	# +Z, -Z, +X, -X, +Y, -Y faces (indices into corners: bit0=x, bit1=y, bit2=z)
	var faces := [[4, 5, 6, 7], [1, 0, 3, 2], [5, 1, 2, 6], [0, 4, 7, 3], [3, 7, 6, 2], [0, 1, 5, 4]]
	var normals := [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, -1, 0)]
	for fi in 6:
		if fi == 5 and skip_bottom:
			continue
		var f: Array = faces[fi]
		var nl: Vector3 = normals[fi]
		var nw := (basis * nl).normalized()
		var is_top: bool = fi == 4
		var shade: Color = ctop if is_top else cside
		if fi == 1 or fi == 3:
			shade = cside * Color(0.93, 0.93, 0.93, 1.0)
			shade.a = color.a
		var p0: Vector3 = corners[f[0]]
		var p1: Vector3 = corners[f[1]]
		var p2: Vector3 = corners[f[2]]
		var p3: Vector3 = corners[f[3]]
		_emit_quad(mat, p0, p1, p2, p3, nw, nw, nw, nw, shade, shade, shade, shade, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), nw)


func add_ellipsoid(mat: String, center: Vector3, radii: Vector3, color: Color, color_top: Color = Color(-1, 0, 0), sides: int = 16, rings: int = 9) -> void:
	# Smooth original ellipsoid (cheeks, beard masses, cloth knots, fruit, clouds).
	var ctop := color if color_top.r < 0.0 else color_top
	var grid: Array = []
	for r in range(rings + 1):
		var v := float(r) / float(rings)
		var phi := (v - 0.5) * PI
		var cy := sin(phi)
		var cr := maxf(cos(phi), 0.0001)
		var row: Array = []
		for s_i in range(sides + 1):
			var u := float(s_i) / float(sides)
			var th := u * TAU
			var nx := cos(th) * cr
			var nz := sin(th) * cr
			var ny := cy
			var p := center + Vector3(nx * radii.x, ny * radii.y, nz * radii.z)
			var nn := Vector3(nx / maxf(radii.x, 0.001), ny / maxf(radii.y, 0.001), nz / maxf(radii.z, 0.001)).normalized()
			var t := clampf(v, 0.0, 1.0)
			var cc := color.lerp(ctop, smoothstep(0.35, 1.0, t) * 0.5)
			row.append([p, nn, cc])
		grid.append(row)
	for r in range(rings):
		for s_i in range(sides):
			var a = grid[r][s_i]
			var b = grid[r][s_i + 1]
			var c = grid[r + 1][s_i + 1]
			var d = grid[r + 1][s_i]
			var hint: Vector3 = ((a[1] as Vector3) + (c[1] as Vector3)).normalized()
			if hint.length_squared() < 0.001:
				hint = Vector3.UP
			_emit_quad(mat, a[0], b[0], c[0], d[0], a[1], b[1], c[1], d[1], a[2], b[2], c[2], d[2], Vector2(float(s_i) / sides, float(r) / rings), Vector2(float(s_i + 1) / sides, float(r) / rings), Vector2(float(s_i + 1) / sides, float(r + 1) / rings), Vector2(float(s_i) / sides, float(r + 1) / rings), hint)


func add_torus(mat: String, center: Vector3, major_r: float, minor_r: float, color: Color, seg_major: int = 20, seg_minor: int = 8, rot_euler: Vector3 = Vector3.ZERO, arc_start: float = 0.0, arc_len: float = TAU, minor_scale_y: float = 1.0, color_top: Color = Color(-1, 0, 0)) -> void:
	# Original swept tube (tilted cloth wrap rolls, gold rings, arches, turban folds).
	var basis := Basis.from_euler(rot_euler)
	var ctop := color if color_top.r < 0.0 else color_top
	var grid: Array = []
	for i in range(seg_major + 1):
		var u := arc_start + float(i) / float(seg_major) * arc_len
		var cu := cos(u)
		var su := sin(u)
		var ring: Array = []
		for j in range(seg_minor + 1):
			var v := float(j) / float(seg_minor) * TAU
			var cv := cos(v)
			var sv := sin(v)
			var rr := major_r + cv * minor_r
			var local := Vector3(cu * rr, sv * minor_r * minor_scale_y, su * rr)
			var nloc := Vector3(cu * cv, sv / maxf(minor_scale_y, 0.05), su * cv).normalized()
			var p := center + basis * local
			var nn := (basis * nloc).normalized()
			var cc := color.lerp(ctop, clampf(sv * 0.5 + 0.5, 0.0, 1.0))
			cc = cc * (0.93 + 0.07 * sin(u * 3.0 + v * 2.0))
			cc.a = color.a
			ring.append([p, nn, cc])
		grid.append(ring)
	for i in range(seg_major):
		for j in range(seg_minor):
			var a = grid[i][j]
			var b = grid[i + 1][j]
			var c = grid[i + 1][j + 1]
			var d = grid[i][j + 1]
			var hint: Vector3 = ((a[1] as Vector3) + (c[1] as Vector3)).normalized()
			if hint.length_squared() < 0.001:
				hint = Vector3.UP
			_emit_quad(mat, a[0], b[0], c[0], d[0], a[1], b[1], c[1], d[1], a[2], b[2], c[2], d[2], Vector2(float(i) / seg_major, float(j) / seg_minor), Vector2(float(i + 1) / seg_major, float(j) / seg_minor), Vector2(float(i + 1) / seg_major, float(j + 1) / seg_minor), Vector2(float(i) / seg_major, float(j + 1) / seg_minor), hint)


func add_cyl(mat: String, base: Vector3, r_bottom: float, r_top: float, height: float, sides: int, color: Color, cap_top: bool = true, cap_bottom: bool = false, top_color: Color = Color(-1, 0, 0)) -> void:
	var cc := color
	var tc := color if top_color.r < 0.0 else top_color
	for i in sides:
		var a0 := TAU * float(i) / float(sides)
		var a1 := TAU * float(i + 1) / float(sides)
		var c0 := cos(a0)
		var s0 := sin(a0)
		var c1 := cos(a1)
		var s1 := sin(a1)
		var b0 := base + Vector3(c0 * r_bottom, 0, s0 * r_bottom)
		var b1 := base + Vector3(c1 * r_bottom, 0, s1 * r_bottom)
		var t0 := base + Vector3(c0 * r_top, height, s0 * r_top)
		var t1 := base + Vector3(c1 * r_top, height, s1 * r_top)
		var n0 := Vector3(c0, (r_bottom - r_top) / maxf(height, 0.001), s0).normalized()
		var n1 := Vector3(c1, (r_bottom - r_top) / maxf(height, 0.001), s1).normalized()
		var hint := (n0 + n1).normalized()
		var shade := cc * Color(0.94 + 0.06 * float(i % 2), 0.94 + 0.06 * float(i % 2), 0.94 + 0.06 * float(i % 2), 1.0)
		shade.a = cc.a
		_emit_quad(mat, b0, b1, t1, t0, n0, n1, n1, n0, shade, shade, shade, shade, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), hint)
	if cap_top and r_top > 0.0001:
		var up := Vector3(0, 1, 0)
		var center_top := base + Vector3(0, height, 0)
		for i in sides:
			var a0 := TAU * float(i) / float(sides)
			var a1 := TAU * float(i + 1) / float(sides)
			var p0 := center_top
			var p1 := base + Vector3(cos(a0) * r_top, height, sin(a0) * r_top)
			var p2 := base + Vector3(cos(a1) * r_top, height, sin(a1) * r_top)
			_emit_quad(mat, p0, p1, p2, p2, up, up, up, up, tc, tc, tc, tc, Vector2(0.5, 0.5), Vector2(0, 0), Vector2(1, 0), Vector2(1, 0), up)
	if cap_bottom and r_bottom > 0.0001:
		var dn := Vector3(0, -1, 0)
		for i in sides:
			var a0 := TAU * float(i) / float(sides)
			var a1 := TAU * float(i + 1) / float(sides)
			var p0 := base
			var p1 := base + Vector3(cos(a0) * r_bottom, 0, sin(a0) * r_bottom)
			var p2 := base + Vector3(cos(a1) * r_bottom, 0, sin(a1) * r_bottom)
			_emit_quad(mat, p0, p1, p2, p2, dn, dn, dn, dn, cc, cc, cc, cc, Vector2(0.5, 0.5), Vector2(0, 0), Vector2(1, 0), Vector2(1, 0), dn)


func add_lathe(mat: String, base: Vector3, profile: Array, sides: int, color: Color, smooth: bool = true, cap_bottom: bool = false, xz_scale: Vector2 = Vector2(1.0, 1.0)) -> void:
	# profile: Array of Vector2(radius, height) from bottom to top, y up.
	# Optional elliptical cross-section xz_scale = Vector2(x_radius_scale, z_radius_scale)
	# for sculpted torsos / heads instead of circular vases.
	var sx := maxf(xz_scale.x, 0.001)
	var sz := maxf(xz_scale.y, 0.001)
	var inv_sx := 1.0 / sx
	var inv_sz := 1.0 / sz
	var rings := profile.size()
	if rings < 2:
		return
	var ring_normals: Array = []
	for i in rings:
		var pprev: Vector2 = profile[maxi(0, i - 1)]
		var pnext: Vector2 = profile[mini(rings - 1, i + 1)]
		var d := pnext - pprev
		var nr := d.y
		var ny := -d.x
		var v2 := Vector2(nr, ny)
		if v2.length_squared() < 1e-10:
			v2 = Vector2(1, 0)
		v2 = v2.normalized()
		ring_normals.append(v2)
	for i in range(rings - 1):
		var r0: float = profile[i].x
		var r1: float = profile[i + 1].x
		var y0: float = profile[i].y
		var y1: float = profile[i + 1].y
		var n0r: Vector2 = ring_normals[i]
		var n1r: Vector2 = ring_normals[i + 1]
		for j in sides:
			var a0 := TAU * float(j) / float(sides)
			var a1 := TAU * float(j + 1) / float(sides)
			var c0 := cos(a0)
			var s0 := sin(a0)
			var c1 := cos(a1)
			var s1 := sin(a1)
			var p00 := base + Vector3(c0 * r0 * sx, y0, s0 * r0 * sz)
			var p10 := base + Vector3(c1 * r0 * sx, y0, s1 * r0 * sz)
			var p11 := base + Vector3(c1 * r1 * sx, y1, s1 * r1 * sz)
			var p01 := base + Vector3(c0 * r1 * sx, y1, s0 * r1 * sz)
			var n00 := Vector3(c0 * n0r.x * inv_sx, n0r.y, s0 * n0r.x * inv_sz).normalized()
			var n10 := Vector3(c1 * n0r.x * inv_sx, n0r.y, s1 * n0r.x * inv_sz).normalized()
			var n11 := Vector3(c1 * n1r.x * inv_sx, n1r.y, s1 * n1r.x * inv_sz).normalized()
			var n01 := Vector3(c0 * n1r.x * inv_sx, n1r.y, s0 * n1r.x * inv_sz).normalized()
			var hint := (n00 + n11).normalized()
			var shade := color * (0.94 + 0.06 * float(j % 2))
			shade.a = color.a
			if smooth:
				_emit_quad(mat, p00, p10, p11, p01, n00, n10, n11, n01, shade, shade, shade, shade, Vector2(float(j) / sides, 1.0), Vector2(float(j + 1) / sides, 1.0), Vector2(float(j + 1) / sides, 0.0), Vector2(float(j) / sides, 0.0), hint)
			else:
				var fn := (p10 - p00).cross(p11 - p00)
				if fn.dot(hint) < 0.0:
					fn = -fn
				fn = fn.normalized()
				_emit_quad(mat, p00, p10, p11, p01, fn, fn, fn, fn, shade, shade, shade, shade, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), hint)
	if cap_bottom and profile[0].x > 0.0001:
		var r: float = profile[0].x
		var yb: float = profile[0].y
		var dn := Vector3(0, -1, 0)
		for j in sides:
			var a0 := TAU * float(j) / float(sides)
			var a1 := TAU * float(j + 1) / float(sides)
			var p0 := base + Vector3(0, yb, 0)
			var p1 := base + Vector3(cos(a0) * r * sx, yb, sin(a0) * r * sz)
			var p2 := base + Vector3(cos(a1) * r * sx, yb, sin(a1) * r * sz)
			_emit_quad(mat, p0, p1, p2, p2, dn, dn, dn, dn, color, color, color, color, Vector2(0.5, 0.5), Vector2(0, 0), Vector2(1, 0), Vector2(1, 0), dn)


func add_dome(mat: String, base_center: Vector3, radius: float, height: float, color: Color, sides: int = 12, onion: bool = true) -> void:
	# Original Persian onion / royal dome profile.
	var profile: Array = []
	var steps := 7
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var r: float
		if onion:
			# bulge then taper to a point: r = cos(t*pi/2)^0.85 with slight base neck
			r = radius * pow(cos(t * PI * 0.5), 0.82) * (0.88 + 0.12 * sin(t * PI))
		else:
			r = radius * cos(t * PI * 0.5)
		profile.append(Vector2(maxf(r, 0.004), height * t))
	add_lathe(mat, base_center, profile, sides, color, true, false)
	# gold finial spire on top
	add_cyl("gold", base_center + Vector3(0, height - 0.02, 0), 0.028, 0.006, height * 0.26 + 0.08, 6, Color(0.90, 0.70, 0.30), true)


func add_prism(mat: String, center: Vector3, width: float, depth: float, height: float, color: Color, along_x: bool = true) -> void:
	# Gable roof prism (ridge along X or Z).
	var hw := width * 0.5
	var hd := depth * 0.5
	var x0 := center.x - hw
	var x1 := center.x + hw
	var z0 := center.z - hd
	var z1 := center.z + hd
	var yb := center.y
	var yt := center.y + height
	if along_x:
		var ridge_a := Vector3(x0, yt, center.z)
		var ridge_b := Vector3(x1, yt, center.z)
		var a0 := Vector3(x0, yb, z0)
		var a1 := Vector3(x1, yb, z0)
		var b0 := Vector3(x0, yb, z1)
		var b1 := Vector3(x1, yb, z1)
		var c_top := color * 1.05
		c_top.a = color.a
		# long slopes facing -Z and +Z
		_emit_quad(mat, a0, a1, ridge_b, ridge_a, Vector3(0, 0.5, -0.866), Vector3(0, 0.5, -0.866), Vector3(0, 0.5, -0.866), Vector3(0, 0.5, -0.866), color, color, c_top, c_top, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector3(0, 0.5, -0.866))
		_emit_quad(mat, b0, b1, ridge_b, ridge_a, Vector3(0, 0.5, 0.866), Vector3(0, 0.5, 0.866), Vector3(0, 0.5, 0.866), Vector3(0, 0.5, 0.866), color, color, c_top, c_top, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector3(0, 0.5, 0.866))
		# gable ends
		_emit_quad(mat, a0, b0, ridge_a, ridge_a, Vector3(-1, 0, 0), Vector3(-1, 0, 0), Vector3(-1, 0, 0), Vector3(-1, 0, 0), color * 0.88, color * 0.88, color * 0.96, color * 0.96, Vector2(0, 1), Vector2(1, 1), Vector2(0.5, 0), Vector2(0.5, 0), Vector3(-1, 0, 0))
		_emit_quad(mat, a1, b1, ridge_b, ridge_b, Vector3(1, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 0), color * 0.88, color * 0.88, color * 0.96, color * 0.96, Vector2(0, 1), Vector2(1, 1), Vector2(0.5, 0), Vector2(0.5, 0), Vector3(1, 0, 0))
	else:
		var ridge_a2 := Vector3(center.x, yt, z0)
		var ridge_b2 := Vector3(center.x, yt, z1)
		var a0b := Vector3(x0, yb, z0)
		var a1b := Vector3(x0, yb, z1)
		var b0b := Vector3(x1, yb, z0)
		var b1b := Vector3(x1, yb, z1)
		# slopes facing -X and +X
		_emit_quad(mat, a0b, a1b, ridge_b2, ridge_a2, Vector3(-0.866, 0.5, 0), Vector3(-0.866, 0.5, 0), Vector3(-0.866, 0.5, 0), Vector3(-0.866, 0.5, 0), color, color, color * 1.05, color * 1.05, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector3(-0.866, 0.5, 0))
		_emit_quad(mat, b0b, b1b, ridge_b2, ridge_a2, Vector3(0.866, 0.5, 0), Vector3(0.866, 0.5, 0), Vector3(0.866, 0.5, 0), Vector3(0.866, 0.5, 0), color, color, color * 1.05, color * 1.05, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector3(0.866, 0.5, 0))
		# gable ends
		_emit_quad(mat, a0b, b0b, ridge_a2, ridge_a2, Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, -1), color * 0.88, color * 0.88, color * 0.96, color * 0.96, Vector2(0, 1), Vector2(1, 1), Vector2(0.5, 0), Vector2(0.5, 0), Vector3(0, 0, -1))
		_emit_quad(mat, a1b, b1b, ridge_b2, ridge_b2, Vector3(0, 0, 1), Vector3(0, 0, 1), Vector3(0, 0, 1), Vector3(0, 0, 1), color * 0.88, color * 0.88, color * 0.96, color * 0.96, Vector2(0, 1), Vector2(1, 1), Vector2(0.5, 0), Vector2(0.5, 0), Vector3(0, 0, 1))


func add_flag_mesh(mat: String, pole_base: Vector3, pole_height: float, all_color: Color, cloth_len: float = 0.62, cloth_h: float = 0.42, dir_angle: float = 0.0, segments: int = 5) -> void:
	# Pole is a thin cylinder; flag cloth is a subdivided grid mesh with UVs
	# (u along length 0..1) for the wind shader. Cloth is emitted in its own
	# material bucket with vertex color = cloth color.
	add_cyl("gold", pole_base, 0.022, 0.016, pole_height, 6, Color(0.86, 0.68, 0.34), true)
	add_cyl("gold", pole_base + Vector3(0, pole_height, 0), 0.036, 0.036, 0.04, 8, Color(0.93, 0.75, 0.35), true)
	var top := pole_base + Vector3(0, pole_height - 0.06, 0)
	var cs := cos(dir_angle)
	var sn := sin(dir_angle)
	var dir := Vector3(cs, 0, sn)
	var b := _bucket(mat)
	var uv_cols := segments + 1
	var rows := 3
	var start: int = b["v"].size()
	var n := Vector3(-sn, 0, cs)
	for r in range(rows + 1):
		var v := float(r) / float(rows)
		for c in range(uv_cols):
			var u := float(c) / float(segments)
			var p := top + dir * (u * cloth_len) + Vector3(0, -v * cloth_h, 0)
			_push_vertex(b, p, n, all_color, Vector2(u, v))
	var idx: PackedInt32Array = b["idx"]
	for r in rows:
		for c in segments:
			var i0: int = start + r * uv_cols + c
			var i1: int = i0 + 1
			var i2: int = i0 + uv_cols
			var i3: int = i2 + 1
			# double-sided cloth
			idx.append(i0); idx.append(i2); idx.append(i1)
			idx.append(i1); idx.append(i2); idx.append(i3)
			idx.append(i0); idx.append(i1); idx.append(i2)
			idx.append(i1); idx.append(i3); idx.append(i2)
			tri_count += 4
	b["idx"] = idx


func add_ground_plane(mat: String, iso_min: Vector2, iso_size: Vector2, y: float = 0.0, subdivisions: int = 1, tile_x_range: Vector2 = Vector2(0, 12), tile_z_range: Vector2 = Vector2(0, 12)) -> void:
	# Plane whose UV maps the 2D iso-painted ground image exactly.
	# iso_x = 64*(x - z); iso_y = 32*(x + z + 1)  (matches 2D tile projection)
	var x0 := tile_x_range.x
	var x1 := tile_x_range.y
	var z0 := tile_z_range.x
	var z1 := tile_z_range.y
	for iz in subdivisions:
		var za := lerpf(z0, z1, float(iz) / subdivisions)
		var zb := lerpf(z0, z1, float(iz + 1) / subdivisions)
		for ix in subdivisions:
			var xa := lerpf(x0, x1, float(ix) / subdivisions)
			var xb := lerpf(x0, x1, float(ix + 1) / subdivisions)
			var p00 := Vector3(xa, y, za)
			var p10 := Vector3(xb, y, za)
			var p11 := Vector3(xb, y, zb)
			var p01 := Vector3(xa, y, zb)
			var u00 := _ground_uv(xa, za, iso_min, iso_size)
			var u10 := _ground_uv(xb, za, iso_min, iso_size)
			var u11 := _ground_uv(xb, zb, iso_min, iso_size)
			var u01 := _ground_uv(xa, zb, iso_min, iso_size)
			var up := Vector3(0, 1, 0)
			var white := Color(1, 1, 1, 1)
			_emit_quad(mat, p00, p10, p11, p01, up, up, up, up, white, white, white, white, u00, u10, u11, u01, up)


func _ground_uv(x: float, z: float, iso_min: Vector2, iso_size: Vector2) -> Vector2:
	var iso_x := 64.0 * (x - z)
	var iso_y := 32.0 * (x + z + 1.0)
	return Vector2((iso_x - iso_min.x) / iso_size.x, (iso_y - iso_min.y) / iso_size.y)


func add_water_quad(mat: String, x0: float, z0: float, x1: float, z1: float, y: float) -> void:
	var up := Vector3(0, 1, 0)
	var white := Color(1, 1, 1, 1)
	_emit_quad(mat, Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), up, up, up, up, white, white, white, white, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), up)


func commit(parent: Node3D, materials: Dictionary, shadows: bool = true, name_prefix: String = "royal") -> Array:
	var out: Array = []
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
		mi.name = "%s_%s" % [name_prefix, mat_name]
		mi.mesh = mesh
		mi.material_override = materials.get(mat_name, materials.get("surface", null))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
		out.append(mi)
	return out


func to_mesh(mat_name: String = "surface") -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	var b := _bucket(mat_name)
	arrays[Mesh.ARRAY_VERTEX] = b["v"]
	arrays[Mesh.ARRAY_NORMAL] = b["n"]
	arrays[Mesh.ARRAY_COLOR] = b["c"]
	arrays[Mesh.ARRAY_TEX_UV] = b["uv"]
	arrays[Mesh.ARRAY_INDEX] = b["idx"]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func build_unit_mesh(materials: Dictionary, mat_name: String = "surface", shadows: bool = true) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	var b := _bucket(mat_name)
	arrays[Mesh.ARRAY_VERTEX] = b["v"]
	arrays[Mesh.ARRAY_NORMAL] = b["n"]
	arrays[Mesh.ARRAY_COLOR] = b["c"]
	arrays[Mesh.ARRAY_TEX_UV] = b["uv"]
	arrays[Mesh.ARRAY_INDEX] = b["idx"]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
