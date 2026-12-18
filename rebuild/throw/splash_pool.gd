class_name SplashPool
extends Node3D
## Pooled skip chain. Rings, plumes and wake dashes are built once and warmed at boot.
## No extra draw pass: the same unshaded additive instances, flashed before the first skip.

const WATER_Y := 0.04

var _drops: Array[MeshInstance3D] = []
var _crowns: Array[MeshInstance3D] = []
var _ci := 0
var _pi := 0
var _wi := 0
const _PLUMES := 10
const _DASHES := 16


func _ready() -> void:
	var ring := _ring_mesh()
	var plume := _plume_mesh()
	var dash := _dash_mesh()
	for i in _PLUMES:
		_drops.append(_hide(_node(plume, Color(0.93, 0.98, 1.0, 0.0), true, true)))
	for i in _DASHES:
		_drops.append(_hide(_node(dash, Color(0.90, 0.97, 1.0, 0.0), true, true)))
	# The rest of the old droplet slots stay built so the pool size does not shrink,
	# but they are not spawned. A flying disc was the gray blob beside the hat.
	for i in 10:
		_drops.append(_hide(_node(dash, Color(0.90, 0.97, 1.0, 0.0), true, true)))
	for i in 6:
		var crown := _hide(_node(ring, Color(0.95, 0.99, 1.0, 0.0), true, true))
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
	_spawn(_crowns, _ci, 0, _crowns.size(), at, dir, size, plunk, "ring")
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
	var life := 4.4 if not plunk else 2.2
	if kind == "dash":
		life = 4.0 if not plunk else 1.6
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
		var hold := 1.0 - smoothstep(0.62, 1.0, u)
		var kind := str(node.get_meta("kind", ""))
		var peak := 0.92
		if kind == "plume":
			peak = 0.96
		elif kind == "dash":
			peak = 0.78
		var c := mat.albedo_color
		c.r = 0.90
		c.g = 0.98
		c.b = 1.0
		c.a = clampf(hold * peak, 0.0, peak)
		mat.albedo_color = c
	if life <= 0.0:
		_hide(node)


func _pose(node: MeshInstance3D, u: float) -> void:
	var kind := str(node.get_meta("kind", ""))
	var at: Vector3 = node.get_meta("at", node.global_position)
	var dir: Vector3 = node.get_meta("dir", Vector3(0, 0, -1))
	var size := float(node.get_meta("size", 1.0))
	var grow := lerpf(0.84, 1.0, smoothstep(0.0, 0.28, u))
	# Keep each crown under ~40 px at 8° so the 6 m gap stays a gap of sea.
	# Far crowns grow only until they are about 13 px, and never past 0.48 m.
	var dist := _cam_dist(at)
	var radial := lerpf(0.16, 0.28, size) * grow
	var px := 1588.0 * radial / dist
	if px < 13.0:
		radial = minf(0.48, radial * 13.0 / maxf(px, 1.0))
	if kind == "ring":
		_place_ring(node, at, radial)
	elif kind == "plume":
		var h := radial * lerpf(0.85, 1.25, size)
		var w := maxf(radial * 0.55, dist * 0.008)
		_place_plume(node, at, radial * 1.05, h, w)
	elif kind == "dash":
		_place_dash(node, at, dir, clampf(radial / 0.64, 0.62, 1.15))


func _place_ring(node: MeshInstance3D, at: Vector3, radial: float) -> void:
	# Face the camera. A flat ring on the water is a slit at 8°. The ring is one
	# plane, so it stays a pair of concentric rims instead of a wire cage.
	var to_cam := _to_cam(at)
	var side := Vector3.UP.cross(to_cam)
	if side.length_squared() < 1e-6:
		side = Vector3.RIGHT
	side = side.normalized()
	var up := to_cam.cross(side).normalized()
	var basis := Basis(side, up, to_cam).scaled(Vector3(radial, radial, 1.0))
	var pos := Vector3(at.x, WATER_Y + radial * 0.42, at.z)
	node.global_transform = Transform3D(basis, pos)


func _place_plume(node: MeshInstance3D, at: Vector3, lift: float, height: float, wide: float) -> void:
	var to_cam := _to_cam(at)
	var side := Vector3.UP.cross(to_cam)
	if side.length_squared() < 1e-6:
		side = Vector3.RIGHT
	side = side.normalized()
	var basis := Basis(side, Vector3.UP, to_cam).scaled(Vector3(wide, height, 1.0))
	# Sit the spray on the crown so it does not fill the ring into a disc.
	node.global_transform = Transform3D(basis, Vector3(at.x, WATER_Y + lift, at.z))


func _place_dash(node: MeshInstance3D, at: Vector3, dir: Vector3, s: float) -> void:
	var back := -dir
	if back.length_squared() < 0.04:
		back = Vector3(0, 0, 1)
	back = back.normalized()
	var side := Vector3.UP.cross(back)
	if side.length_squared() < 1e-6:
		side = Vector3.RIGHT
	side = side.normalized()
	var basis := Basis(side, Vector3.UP, back).scaled(Vector3(s, s, s))
	var pos := at + back * (0.28 * s)
	pos.y = WATER_Y + 0.02
	node.global_transform = Transform3D(basis, pos)


func _to_cam(at: Vector3) -> Vector3:
	var cam := get_viewport().get_camera_3d()
	var to := Vector3(0.0, 0.35, 1.0)
	if cam != null:
		to = cam.global_position - at
	if to.length_squared() < 0.01:
		to = Vector3(0.0, 0.35, 1.0)
	return to.normalized()


func _cam_dist(at: Vector3) -> float:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return 14.0
	return maxf(cam.global_position.distance_to(at), 6.0)


func _ring_mesh() -> ArrayMesh:
	# Two open rims in the XY plane. The middle stays empty so the sea stays deep blue.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_annulus(st, 0.94, 0.11, 0.90)
	_annulus(st, 0.62, 0.08, 0.62)
	return st.commit()


func _annulus(st: SurfaceTool, radius: float, stroke: float, alpha: float) -> void:
	var seg := 18
	var r0 := radius - stroke * 0.5
	var r1 := radius + stroke * 0.5
	for i in seg:
		var a0 := TAU * float(i) / float(seg)
		var a1 := TAU * float(i + 1) / float(seg)
		var i0 := Vector3(cos(a0) * r0, sin(a0) * r0, 0.0)
		var i1 := Vector3(cos(a1) * r0, sin(a1) * r0, 0.0)
		var o0 := Vector3(cos(a0) * r1, sin(a0) * r1, 0.0)
		var o1 := Vector3(cos(a1) * r1, sin(a1) * r1, 0.0)
		var edge := Color(0.86, 0.95, 1.0, alpha * 0.22)
		var core := Color(0.97, 1.0, 1.0, alpha)
		var m0 := i0.lerp(o0, 0.5)
		var m1 := i1.lerp(o1, 0.5)
		_quad(st, i0, m0, i1, m1, edge, core, edge, core)
		_quad(st, m0, o0, m1, o1, core, edge, core, edge)


func _plume_mesh() -> ArrayMesh:
	# One tapered spray, wide at the water and thin at the top. Unit height.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 5
	for s in steps:
		var t0 := float(s) / float(steps)
		var t1 := float(s + 1) / float(steps)
		var w0 := lerpf(0.50, 0.06, t0)
		var w1 := lerpf(0.50, 0.06, t1)
		var a0 := (1.0 - smoothstep(0.2, 1.0, t0)) * 0.92
		var a1 := (1.0 - smoothstep(0.2, 1.0, t1)) * 0.92
		var c0 := Color(0.96, 0.99, 1.0, a0)
		var e0 := Color(0.88, 0.96, 1.0, a0 * 0.28)
		var c1 := Color(0.96, 0.99, 1.0, a1)
		var e1 := Color(0.88, 0.96, 1.0, a1 * 0.28)
		_quad(st, Vector3(-w0, t0, 0.0), Vector3(w0, t0, 0.0), Vector3(-w1, t1, 0.0), Vector3(w1, t1, 0.0), e0, e0, e1, e1)
		var k0 := w0 * 0.42
		var k1 := w1 * 0.42
		_quad(st, Vector3(-k0, t0, 0.01), Vector3(k0, t0, 0.01), Vector3(-k1, t1, 0.01), Vector3(k1, t1, 0.01), c0, c0, c1, c1)
	return st.commit()


func _dash_mesh() -> ArrayMesh:
	# Three short upright foam ticks along local +Z, with gaps. Not a sheet.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var zs: Array[float] = [0.18, 0.62, 1.08]
	for z in zs:
		var hw := 0.055
		var top := 0.42
		var edge := Color(0.90, 0.97, 1.0, 0.25)
		var core := Color(0.97, 1.0, 1.0, 0.88)
		_quad(st, Vector3(-hw, 0.0, z), Vector3(hw, 0.0, z), Vector3(-hw * 0.45, top, z), Vector3(hw * 0.45, top, z), edge, edge, core, core)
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
