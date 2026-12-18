class_name SplashPool
extends Node3D
## Pooled skip spray. Crowns and beads are built once and warmed at boot.

const WATER_Y := 0.04

var _drops: Array[MeshInstance3D] = []
var _crowns: Array[MeshInstance3D] = []
var _di := 0
var _ci := 0


func _ready() -> void:
	# One shared arc. The pool is built and flashed at boot, so the first skip does not hitch.
	var drop_mesh := _drop_mesh()
	var crown_mesh := _crown_mesh()
	for i in 36:
		_drops.append(_hide(_node(drop_mesh, Color(0.90, 0.98, 1.0, 0.0), true, true)))
	for i in 6:
		var crown := _hide(_node(crown_mesh, Color(0.95, 0.99, 1.0, 0.0), true))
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
	if _drops.size() > 1:
		nodes.append(_drops[1])
	if not _crowns.is_empty():
		nodes.append(_crowns[0])
	for i in nodes.size():
		var node := nodes[i]
		node.visible = true
		node.global_position = at + Vector3(0.05 * float(i) - 0.05, 0.0, 0.0)
		if i < 2:
			# Large enough, facing the lens, so the additive arc compiles before the first skip.
			node.scale = Vector3(4.0, 4.0, 4.0)
			node.set_meta("life", 1.4)
			node.set_meta("born", 1.4)
			node.set_meta("vel", Vector3(0.0, 0.2, 0.0))
			node.set_meta("base_s", node.scale)
			_face_drop(node, Vector3(0.2, 0.45, -1.0))


func hush() -> void:
	if not _drops.is_empty():
		_hide(_drops[0])
	if _drops.size() > 1:
		_hide(_drops[1])
	if not _crowns.is_empty():
		_hide(_crowns[0])


func burst(at: Vector3, plunk: bool, travel: Vector3 = Vector3(0, 0, -1), power: float = 1.0) -> void:
	var dir := Vector3(travel.x, 0.0, travel.z)
	if dir.length_squared() < 0.04:
		dir = Vector3(0, 0, -1)
	dir = dir.normalized()
	var side := Vector3.UP.cross(dir)
	if side.length_squared() < 1e-6:
		side = Vector3.RIGHT
	side = side.normalized()
	var k := clampf(power, 0.28, 1.0)
	if plunk:
		k = minf(k, 0.4)
	_crown(at, dir, side, k, plunk)
	var n := 8 if plunk else int(round(lerpf(12.0, 16.0, k)))
	for i in n:
		var drop := _take(_drops, _di)
		_di = (_di + 1) % _drops.size()
		var u := float(i) / float(maxi(n - 1, 1))
		var ang := lerpf(-1.35, 1.35, u)
		if plunk:
			ang = TAU * u
		var lift := lerpf(2.1, 4.2, absf(sin(float(i) * 1.7))) * lerpf(0.72, 1.0, k)
		var fwd_v := lerpf(0.35, 1.7, absf(cos(float(i) * 0.9))) * k
		if plunk:
			fwd_v *= 0.32
			lift *= 0.75
		var spread := side * sin(ang) * lerpf(0.7, 1.8, k)
		var vel := dir * (cos(ang) * fwd_v) + Vector3.UP * lift + spread
		var life := 0.58
		drop.set_meta("life", life)
		drop.set_meta("born", life)
		drop.set_meta("vel", vel)
		drop.set_meta("pin", false)
		var mist := i >= n - 4 and not plunk
		drop.set_meta("mist", mist)
		var mat := drop.material_override as StandardMaterial3D
		if mat != null:
			# Sea-foam white with an ice-blue tint. Additive, so overlaps stay bright.
			mat.albedo_color = Color(0.86, 0.96, 1.0, 0.38) if mist else Color(0.96, 0.99, 1.0, 0.92)
		var out := 0.09 + 0.04 * float(i % 4)
		drop.global_position = at + dir * out + side * sin(ang) * 0.09 + Vector3(0, 0.07, 0)
		if mist:
			drop.scale = Vector3(0.85, 0.7, 1.05) * lerpf(0.8, 1.0, k)
		else:
			# Thin bright arcs. Wider than a hair, still not a disc.
			drop.scale = Vector3(lerpf(0.95, 1.2, k), lerpf(0.9, 1.1, k), lerpf(1.15, 1.45, k))
		drop.set_meta("base_s", drop.scale)
		_face_drop(drop, vel)


func _crown(at: Vector3, dir: Vector3, side: Vector3, k: float, plunk: bool) -> void:
	var crown := _take(_crowns, _ci)
	_ci = (_ci + 1) % _crowns.size()
	var life := 0.72 if plunk else 0.95
	crown.set_meta("life", life)
	crown.set_meta("born", life)
	crown.set_meta("pin", true)
	crown.set_meta("plume", true)
	crown.set_meta("at", at)
	crown.set_meta("dir", dir)
	crown.set_meta("side", side)
	crown.set_meta("pk", k)
	var h := lerpf(0.16, 0.28, k)
	crown.set_meta("peak_h", h)
	var wide := lerpf(0.28, 0.42, k)
	crown.scale = Vector3(wide, h / 0.7, wide)
	_aim_crown(crown, at, dir, side, h)
	var mat := crown.material_override as StandardMaterial3D
	if mat != null:
		mat.albedo_color = Color(0.96, 0.99, 1.0, 0.22)


func _aim_crown(crown: MeshInstance3D, at: Vector3, dir: Vector3, side: Vector3, h: float) -> void:
	# Mesh +Z is the fan. Tip it forward along the skip so the sheet leans, not stands.
	var tilt := deg_to_rad(16.0)
	var up := Vector3.UP.rotated(side, -tilt)
	var fwd := dir.rotated(side, -tilt)
	var basis := Basis(side, up, fwd).orthonormalized()
	var s := crown.scale
	basis = basis.scaled(s)
	crown.global_transform = Transform3D(basis, Vector3(at.x, WATER_Y + h * 0.08, at.z))


func _process(delta: float) -> void:
	for drop in _drops:
		_step_drop(drop, delta)
	for crown in _crowns:
		_step_crown(crown, delta)


func _step_drop(drop: MeshInstance3D, delta: float) -> void:
	if not drop.visible:
		return
	var life := float(drop.get_meta("life", 0.5)) - delta
	drop.set_meta("life", life)
	var born := float(drop.get_meta("born", 0.5))
	var vel: Vector3 = drop.get_meta("vel", Vector3.ZERO)
	vel.y -= 9.8 * delta
	drop.set_meta("vel", vel)
	drop.global_position += vel * delta
	var base: Vector3 = drop.get_meta("base_s", drop.scale)
	var cam := get_viewport().get_camera_3d()
	var reach := 1.0
	if cam != null:
		var dist := drop.global_position.distance_to(cam.global_position)
		# A little larger far away, still a streak. The old 3.4 cap turned them into discs.
		reach = clampf(dist * 0.065, 0.95, 1.7)
	drop.scale = Vector3(base.x * reach, base.y * reach, base.z * lerpf(0.85, reach, 0.35))
	_face_drop(drop, vel)
	var mat := drop.material_override as StandardMaterial3D
	if mat != null:
		var u := 1.0 - clampf(life / maxf(born, 0.001), 0.0, 1.0)
		var mist := bool(drop.get_meta("mist", false))
		var c := mat.albedo_color
		var peak := 0.42 if mist else 0.95
		c.a = clampf((1.0 - smoothstep(0.35, 1.0, u)) * peak, 0.0, peak)
		c.r = 0.90
		c.g = 0.98
		c.b = 1.0
		mat.albedo_color = c
	if life <= 0.0 or drop.global_position.y < WATER_Y - 0.01:
		_hide(drop)


func _step_crown(crown: MeshInstance3D, delta: float) -> void:
	if not crown.visible:
		return
	var life := float(crown.get_meta("life", 0.8)) - delta
	crown.set_meta("life", life)
	var born := float(crown.get_meta("born", 0.8))
	var u := 1.0 - clampf(life / maxf(born, 0.001), 0.0, 1.0)
	var k := float(crown.get_meta("pk", 1.0))
	var h := float(crown.get_meta("peak_h", 0.55))
	var grow := smoothstep(0.0, 0.16, u)
	var fade := 1.0 - smoothstep(0.42, 1.0, u)
	var wide := lerpf(0.62, 1.05, k) * lerpf(0.84, 1.08, u)
	crown.scale = Vector3(wide, (h / 0.7) * maxf(grow, 0.08), wide)
	var at: Vector3 = crown.get_meta("at", crown.global_position)
	var dir: Vector3 = crown.get_meta("dir", Vector3(0, 0, -1))
	var side: Vector3 = crown.get_meta("side", Vector3.RIGHT)
	_aim_crown(crown, at, dir, side, h * grow)
	var mat := crown.material_override as StandardMaterial3D
	if mat != null:
		var c := mat.albedo_color
		c.a = clampf(fade * lerpf(0.18, 0.34, k), 0.0, 0.38)
		mat.albedo_color = c
	if life <= 0.0:
		_hide(crown)


func _drop_mesh() -> ArrayMesh:
	# A short radial arc. Bright along the core, soft at the tips and the edges.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 6
	var pts: Array[Vector3] = []
	var cols: Array[Color] = []
	for s in steps + 1:
		var t := float(s) / float(steps)
		var z := lerpf(-0.02, 0.42, t)
		var y := sin(t * PI) * 0.07
		pts.append(Vector3(0.0, y, z))
		var along := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.7, 1.0, t))
		cols.append(Color(0.93, 0.99, 1.0, along))
	var half_w := 0.034
	for s in steps:
		var t0 := float(s) / float(steps)
		var t1 := float(s + 1) / float(steps)
		var w0 := maxf(half_w * sin(maxf(t0, 0.04) * PI), 0.0025)
		var w1 := maxf(half_w * sin(maxf(t1, 0.04) * PI), 0.0025)
		var mid0: Vector3 = pts[s]
		var mid1: Vector3 = pts[s + 1]
		var a0 := mid0 + Vector3(-w0, 0.0, 0.0)
		var b0 := mid0 + Vector3(w0, 0.0, 0.0)
		var a1 := mid1 + Vector3(-w1, 0.0, 0.0)
		var b1 := mid1 + Vector3(w1, 0.0, 0.0)
		var c0: Color = cols[s]
		var c1: Color = cols[s + 1]
		var e0 := Color(c0.r, c0.g, c0.b, c0.a * 0.28)
		var e1 := Color(c1.r, c1.g, c1.b, c1.a * 0.28)
		_quad(st, a0, mid0, a1, mid1, e0, c0, e1, c1)
		_quad(st, mid0, b0, mid1, b1, c0, e0, c1, e1)
	st.generate_normals()
	return st.commit()


func _face_drop(drop: MeshInstance3D, vel: Vector3) -> void:
	var fwd := vel
	if fwd.length_squared() < 0.04:
		fwd = Vector3(0.0, 1.0, 0.0)
	fwd = fwd.normalized()
	var side := Vector3.UP.cross(fwd)
	if side.length_squared() < 1e-6:
		side = Vector3.RIGHT
	side = side.normalized()
	var up := fwd.cross(side).normalized()
	var basis := Basis(side, up, fwd).scaled(drop.scale)
	drop.global_transform = Transform3D(basis, drop.global_position)


func _crown_mesh() -> ArrayMesh:
	# A low forward fan. Peak height is 0.70 m before the per-skip scale.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blades := 5
	var steps := 4
	for b in blades:
		var ang := lerpf(-1.05, 1.05, float(b) / float(blades - 1))
		var pts: Array[Vector3] = []
		var cols: Array[Color] = []
		for s in steps + 1:
			var t := float(s) / float(steps)
			var rise := sin(t * PI) * 0.70 * (0.72 + 0.28 * cos(ang))
			var rad := 0.05 + t * 0.46
			var fwd := t * t * 0.22
			var p := Vector3(sin(ang) * rad, rise, cos(ang) * rad * 0.82 + fwd)
			pts.append(p)
			var edge := 1.0 - smoothstep(0.55, 1.05, absf(ang))
			var a := (1.0 - t) * (0.15 + 0.55 * edge)
			a *= 0.35 + 0.65 * sin(t * PI)
			cols.append(Color(1, 1, 1, clampf(a, 0.0, 0.72)))
		var half_w := 0.045
		for s in steps:
			var t0 := float(s) / float(steps)
			var t1 := float(s + 1) / float(steps)
			var w0 := half_w * (1.0 + t0 * 1.6)
			var w1 := half_w * (1.0 + t1 * 1.6)
			var n := Vector3(-cos(ang), 0.0, sin(ang)).normalized()
			var a0: Vector3 = pts[s] - n * w0
			var b0: Vector3 = pts[s] + n * w0
			var a1: Vector3 = pts[s + 1] - n * w1
			var b1: Vector3 = pts[s + 1] + n * w1
			var c0: Color = cols[s]
			var c1: Color = cols[s + 1]
			var e0 := Color(c0.r, c0.g, c0.b, c0.a * 0.15)
			var e1 := Color(c1.r, c1.g, c1.b, c1.a * 0.15)
			_quad(st, a0, b0, a1, b1, e0, c0, e1, c1)
	st.generate_normals()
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


func _take(pool: Array[MeshInstance3D], i: int) -> MeshInstance3D:
	var node := pool[i]
	node.visible = true
	node.scale = Vector3.ONE
	return node


func _node(mesh: Mesh, col: Color, alpha: bool, additive: bool = false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if alpha:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	if additive:
		# Overlapping alpha discs went muddy gray. Add keeps the spray white-blue.
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = false
	mat.albedo_color = col
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.top_level = true
	add_child(node)
	return node


func _hide(node: MeshInstance3D) -> MeshInstance3D:
	node.visible = false
	node.scale = Vector3.ONE
	node.set_meta("plume", false)
	return node
