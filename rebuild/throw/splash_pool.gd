class_name SplashPool
extends Node3D
## Pooled skip spray. Ripples lie flat on the water. Fans and wake ticks are the same
## pre-warmed nodes (36 drops + 6 crowns). No extra draw pass.

const WATER_Y := 0.04

var _drops: Array[MeshInstance3D] = []
var _crowns: Array[MeshInstance3D] = []
var _ci := 0
var _pi := 0
var _wi := 0
const _PLUMES := 10
const _DASHES := 16


func _ready() -> void:
	var ripple := _ripple_mesh()
	var plume := _plume_mesh()
	var dash := _dash_mesh()
	for i in _PLUMES:
		_drops.append(_hide(_node(plume, Color(0.93, 0.98, 1.0, 0.0), true, true)))
	for i in _DASHES:
		_drops.append(_hide(_node(dash, Color(0.90, 0.97, 1.0, 0.0), true, true)))
	# The rest of the old droplet slots stay built so the pool size does not shrink.
	for i in 10:
		_drops.append(_hide(_node(dash, Color(0.90, 0.97, 1.0, 0.0), true, true)))
	for i in 6:
		var crown := _hide(_node(ripple, Color(0.95, 0.99, 1.0, 0.0), true, true))
		var mat := crown.material_override as StandardMaterial3D
		if mat != null:
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			mat.vertex_color_use_as_albedo = true
			mat.vertex_color_is_srgb = false
		_crowns.append(crown)


func flash(at: Vector3) -> void:
	var nodes: Array[MeshInstance3D] = []
	if not _drops.is_empty():
		nodes.append(_drops[0])
	if _drops.size() > _PLUMES:
		nodes.append(_drops[_PLUMES])
	if not _crowns.is_empty():
		nodes.append(_crowns[0])
	for i in nodes.size():
		var node := nodes[i]
		node.visible = true
		node.global_position = at + Vector3(0.08 * float(i) - 0.08, 0.0, 0.0)
		node.scale = Vector3(1.4, 1.4, 1.4)
		node.set_meta("life", 1.2)
		node.set_meta("born", 1.2)
		node.set_meta("vel", Vector3.ZERO)
		node.set_meta("pin", true)
		node.set_meta("kind", "flash")
		node.set_meta("size", 1.0)
		node.set_meta("at", node.global_position)
		node.set_meta("dir", Vector3(0, 0, -1))


func hush() -> void:
	if not _drops.is_empty():
		_hide(_drops[0])
	if _drops.size() > _PLUMES:
		_hide(_drops[_PLUMES])
	if not _crowns.is_empty():
		_hide(_crowns[0])


func burst(at: Vector3, plunk: bool, travel: Vector3 = Vector3(0, 0, -1), power: float = 1.0) -> void:
	var dir := Vector3(travel.x, 0.0, travel.z)
	if dir.length_squared() < 0.04:
		dir = Vector3(0, 0, -1)
	dir = dir.normalized()
	var k := clampf(power, 0.28, 1.0)
	if plunk:
		k = minf(k, 0.42)
	# 1 at the first bounce, about 0.4 by the eighth. Later marks stay smaller.
	var size := lerpf(0.40, 1.0, clampf((k - 0.28) / 0.72, 0.0, 1.0))
	_spawn(_crowns, _ci, 0, _crowns.size(), at, dir, size, plunk, "ripple")
	_ci = (_ci + 1) % maxi(_crowns.size(), 1)
	_spawn(_drops, _pi, 0, _PLUMES, at, dir, size, plunk, "plume")
	_pi = (_pi + 1) % _PLUMES
	_spawn(_drops, _wi, _PLUMES, _DASHES, at, dir, size, plunk, "dash")
	_wi = (_wi + 1) % _DASHES


func _spawn(pool: Array[MeshInstance3D], cursor: int, offset: int, count: int, at: Vector3, dir: Vector3, size: float, plunk: bool, kind: String) -> void:
	if pool.is_empty() or count <= 0:
		return
	var node := pool[offset + (cursor % count)]
	node.visible = true
	# A crouch chain is about 3 s from the first bounce to the sixth.
	# Ripples have to still be on the water when the later shots are taken.
	# About 1.85 s. A crouch skip is a little under half a second, so three
	# or four rings stay on the water and the older ones fade instead of
	# stacking into a sheet.
	var life := 1.85
	if kind == "plume":
		life = 1.25 if not plunk else 0.55
	elif kind == "dash":
		life = 3.2 if not plunk else 1.2
	elif plunk:
		life = 1.70
	node.set_meta("life", life)
	node.set_meta("born", life)
	node.set_meta("pin", true)
	node.set_meta("kind", kind)
	node.set_meta("size", size)
	node.set_meta("at", at)
	node.set_meta("dir", dir)
	node.set_meta("plunk", plunk)
	_pose(node, 0.0)


func _process(delta: float) -> void:
	for drop in _drops:
		_step(drop, delta)
	for crown in _crowns:
		_step(crown, delta)


func _step(node: MeshInstance3D, delta: float) -> void:
	if not node.visible:
		return
	var life := float(node.get_meta("life", 0.5)) - delta
	node.set_meta("life", life)
	var born := float(node.get_meta("born", 0.5))
	var u := 1.0 - clampf(life / maxf(born, 0.001), 0.0, 1.0)
	if str(node.get_meta("kind", "")) == "flash":
		if life <= 0.0:
			_hide(node)
		return
	_pose(node, u)
	var mat := node.material_override as StandardMaterial3D
	if mat != null:
		var kind := str(node.get_meta("kind", ""))
		var hold := 1.0 - smoothstep(0.78, 1.0, u)
		var peak := 0.92
		var glint_boost := 0.0
		if kind == "ripple":
			# Gentle fade across the life. The newest ring stays crisp.
			hold = 1.0 - smoothstep(0.28, 1.0, u)
			peak = 0.64
		elif kind == "plume":
			hold = 1.0 - smoothstep(0.18, 0.9, u)
			peak = 0.9
			# Later crowns are smaller in world size. Lift the glint so a
			# bounce near the horizon still reads as a white splash.
			var sz := float(node.get_meta("size", 1.0))
			if sz < 0.78:
				peak = 0.98
				glint_boost = 0.10
		elif kind == "dash":
			hold = 1.0 - smoothstep(0.4, 1.0, u)
			peak = 0.5
		var c := mat.albedo_color
		var plunk := bool(node.get_meta("plunk", false))
		# A short sun-glint on the same plume and ring. No extra mesh.
		var glint := 0.0 if plunk else (1.0 - smoothstep(0.0, 0.18, u))
		if kind == "dash":
			glint *= 0.35
		c.r = lerpf(0.90, 1.0, glint)
		c.g = lerpf(0.98, 0.96, glint)
		c.b = lerpf(1.0, 0.82, glint)
		c.a = clampf(hold * peak + glint * 0.22 + glint_boost, 0.0, 1.0)
		mat.albedo_color = c
	if life <= 0.0:
		_hide(node)


func _pose(node: MeshInstance3D, u: float) -> void:
	var kind := str(node.get_meta("kind", ""))
	var at: Vector3 = node.get_meta("at", node.global_position)
	var dir: Vector3 = node.get_meta("dir", Vector3(0, 0, -1))
	var size := float(node.get_meta("size", 1.0))
	if kind == "ripple":
		# Fast at the start, like a real crest, then it holds and fades.
		var ease := 1.0 - pow(1.0 - clampf(u / 0.45, 0.0, 1.0), 2.0)
		# Later bounces are closer together (~2.7 m). Stay under half of that
		# so the ellipses do not merge into a sheet.
		var radial := lerpf(0.12, lerpf(0.62, 1.05, size), ease)
		radial = _readable_radial(at, radial, size)
		_place_ripple(node, at, radial)
	elif kind == "plume":
		var pop := smoothstep(0.0, 0.14, u)
		var fall := 1.0 - smoothstep(0.30, 0.88, u)
		# Short enough that a fan does not climb into the next ellipse.
		# The first bounce still gets a real upward fan. Later ones stay fine.
		var h := lerpf(0.16, 0.58, size) * maxf(pop, 0.12) * maxf(fall, 0.0)
		var w := lerpf(0.34, 0.72, size)
		var fwd := lerpf(0.28, 0.55, size)
		if size < 0.78:
			h *= 1.18
			w *= 1.10
		_place_plume(node, at, dir, w, h, fwd)
	elif kind == "dash":
		_place_dash(node, at, dir, lerpf(0.72, 1.12, size))


func _place_ripple(node: MeshInstance3D, at: Vector3, radial: float) -> void:
	# Flat on the water. The 8° eye turns the circle into an ellipse.
	# A camera-facing ring was the upright bullseye.
	var yaw := at.x * 1.7 + at.z * 0.37
	var basis := Basis(Vector3.UP, yaw).scaled(Vector3(radial, 1.0, radial))
	var pos := Vector3(at.x, WATER_Y + 0.14, at.z)
	node.global_transform = Transform3D(basis, pos)


func _place_plume(node: MeshInstance3D, at: Vector3, dir: Vector3, wide: float, height: float, fwd: float) -> void:
	var side := Vector3.UP.cross(dir)
	if side.length_squared() < 1e-6:
		side = Vector3.RIGHT
	side = side.normalized()
	var jitter := sin(at.x * 3.1 + at.z * 1.4) * 0.14
	var spun := dir.rotated(Vector3.UP, jitter)
	var side2 := Vector3.UP.cross(spun)
	if side2.length_squared() < 1e-6:
		side2 = side
	side2 = side2.normalized()
	var basis := Basis(side2, Vector3.UP, spun).scaled(Vector3(wide, height, fwd))
	var pos := Vector3(at.x, WATER_Y + 0.02, at.z) + spun * 0.05
	node.global_transform = Transform3D(basis, pos)


func _place_dash(node: MeshInstance3D, at: Vector3, dir: Vector3, s: float) -> void:
	var back := -dir
	if back.length_squared() < 0.04:
		back = Vector3(0, 0, 1)
	back = back.normalized()
	var side := Vector3.UP.cross(back)
	if side.length_squared() < 1e-6:
		side = Vector3.RIGHT
	side = side.normalized()
	var basis := Basis(side, Vector3.UP, back).scaled(Vector3(s, 1.0, s))
	var pos := at + back * (0.12 * s)
	pos.y = WATER_Y + 0.02
	node.global_transform = Transform3D(basis, pos)


func _readable_radial(at: Vector3, radial: float, size: float) -> float:
	# Far crests from 8° collapse. Grow them until the ellipse is about 6 px
	# tall. The cap stays under half the late-bounce spacing so neighbors
	# remain separate lines, not one white lens.
	var cam := get_viewport().get_camera_3d()
	# The follow camera looks straight at the rings. The old cap filled the
	# portrait. Stay under half the late-bounce gap so the chain stays a
	# dotted path of separate rings.
	var cap := lerpf(0.30, 0.48, clampf(size, 0.0, 1.0))
	if cam == null:
		return minf(radial, cap)
	var dist := maxf(cam.global_position.distance_to(at), 4.0)
	var cam_h := maxf(cam.global_position.y - WATER_Y, 0.35)
	var sin_d := clampf(cam_h / dist, 0.04, 0.55)
	var vp_h := get_viewport().get_visible_rect().size.y
	if vp_h < 50.0:
		vp_h = 844.0
	var px_per_rad := vp_h / maxf(deg_to_rad(cam.fov), 0.2)
	var minor := (2.0 * radial * sin_d / dist) * px_per_rad
	var want_px := 7.0
	if size < 0.78:
		want_px = 8.4
	if minor < want_px:
		radial = minf(cap, radial * want_px / maxf(minor, 0.4))
	return minf(radial, cap)


func _ripple_mesh() -> ArrayMesh:
	# A narrow crest plus a faint inner swell. A wide band foreshortens into
	# a filled lens and the next bounce disappears into it.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_soft_band(st, 0.54, 0.64, 0.16)
	_soft_band(st, 0.88, 1.0, 0.92)
	return st.commit()


func _soft_band(st: SurfaceTool, r_in: float, r_out: float, peak: float) -> void:
	var seg := 24
	var rings := 3
	for i in seg:
		var a0 := TAU * float(i) / float(seg)
		var a1 := TAU * float(i + 1) / float(seg)
		var w0 := 1.0 + 0.04 * sin(a0 * 3.0) + 0.02 * sin(a0 * 5.0)
		var w1 := 1.0 + 0.04 * sin(a1 * 3.0) + 0.02 * sin(a1 * 5.0)
		for k in rings:
			var t0 := float(k) / float(rings)
			var t1 := float(k + 1) / float(rings)
			var p0 := _ring_pt(a0, lerpf(r_in, r_out, t0) * w0)
			var p1 := _ring_pt(a1, lerpf(r_in, r_out, t0) * w1)
			var q0 := _ring_pt(a0, lerpf(r_in, r_out, t1) * w0)
			var q1 := _ring_pt(a1, lerpf(r_in, r_out, t1) * w1)
			var c0 := _band_color(t0, peak)
			var c1 := _band_color(t1, peak)
			_quad(st, p0, p1, q0, q1, c0, c0, c1, c1)


func _ring_pt(ang: float, radius: float) -> Vector3:
	return Vector3(cos(ang) * radius, 0.0, sin(ang) * radius)


func _band_color(t: float, peak: float) -> Color:
	var rise := smoothstep(0.0, 0.42, t)
	var fall := 1.0 - smoothstep(0.55, 1.0, t)
	var a := peak * rise * fall
	return Color(0.93, 0.99, 1.0, clampf(a, 0.0, 0.9))


func _plume_mesh() -> ArrayMesh:
	# Fan of soft arcs rising up and slightly forward. No ring, no disc.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blades := 7
	for b in blades:
		var u := float(b) / float(blades - 1)
		var ang := lerpf(-1.05, 1.05, u)
		var tall := 0.58 + 0.42 * cos(ang * 0.85)
		_spray_arc(st, ang, tall, 0.05, 5, 0.9)
	for b in 5:
		var ang := lerpf(-0.72, 0.72, float(b) / 4.0) + 0.06
		var tall := 0.72 + 0.28 * float(b % 3) / 2.0
		_spray_arc(st, ang, tall, 0.022, 3, 0.62)
	return st.commit()


func _spray_arc(st: SurfaceTool, ang: float, tall: float, half_w: float, steps: int, alpha_k: float) -> void:
	var pts: Array[Vector3] = []
	var cols: Array[Color] = []
	for s in steps + 1:
		var t := float(s) / float(steps)
		var y := sin(t * PI) * tall
		var reach := t
		var x := sin(ang) * reach * 0.9
		var z := cos(ang) * reach * 0.7 + t * 0.16
		pts.append(Vector3(x, y, z))
		var along := sin(t * PI)
		var a := along * alpha_k * (0.4 + 0.6 * (1.0 - clampf(absf(ang) / 1.2, 0.0, 1.0)))
		cols.append(Color(0.94, 0.99, 1.0, clampf(a, 0.0, 0.95)))
	var n := Vector3(cos(ang), 0.0, -sin(ang))
	if n.length_squared() < 1e-6:
		n = Vector3.RIGHT
	n = n.normalized()
	for s in steps:
		var t0 := float(s) / float(steps)
		var t1 := float(s + 1) / float(steps)
		var w0 := half_w * lerpf(1.2, 0.25, t0)
		var w1 := half_w * lerpf(1.2, 0.25, t1)
		var a0: Vector3 = pts[s] - n * w0
		var b0: Vector3 = pts[s] + n * w0
		var a1: Vector3 = pts[s + 1] - n * w1
		var b1: Vector3 = pts[s + 1] + n * w1
		var c0: Color = cols[s]
		var c1: Color = cols[s + 1]
		var e0 := Color(c0.r, c0.g, c0.b, c0.a * 0.12)
		var e1 := Color(c1.r, c1.g, c1.b, c1.a * 0.12)
		_quad(st, a0, b0, a1, b1, e0, e0, e1, e1)
		var k0 := w0 * 0.36
		var k1 := w1 * 0.36
		_quad(st, pts[s] - n * k0, pts[s] + n * k0, pts[s + 1] - n * k1, pts[s + 1] + n * k1, c0, c0, c1, c1)


func _dash_mesh() -> ArrayMesh:
	# Short foam ticks lying on the water, trailing the bounce. Not upright.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var zs: Array[float] = [0.2, 0.55, 0.95, 1.38]
	for i in zs.size():
		var z: float = zs[i]
		var length := 0.18
		var hw := 0.04
		var a := 0.62 - float(i) * 0.1
		var core := Color(0.95, 0.99, 1.0, a)
		var edge := Color(0.88, 0.96, 1.0, a * 0.16)
		_quad(st, Vector3(-hw, 0.0, z), Vector3(hw, 0.0, z), Vector3(-hw * 0.65, 0.0, z + length), Vector3(hw * 0.65, 0.0, z + length), edge, edge, core, core)
	return st.commit()


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	st.set_color(ca)
	st.add_vertex(a)
	st.set_color(cc)
	st.add_vertex(c)
	st.set_color(cb)
	st.add_vertex(b)
	st.set_color(cb)
	st.add_vertex(b)
	st.set_color(cc)
	st.add_vertex(c)
	st.set_color(cd)
	st.add_vertex(d)


func _node(mesh: Mesh, col: Color, alpha: bool, additive: bool = false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if alpha:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	if additive:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = false
	mat.albedo_color = col
	mat.render_priority = 8
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.top_level = true
	add_child(node)
	return node


func _hide(node: MeshInstance3D) -> MeshInstance3D:
	node.visible = false
	node.scale = Vector3.ONE
	node.set_meta("kind", "")
	return node
