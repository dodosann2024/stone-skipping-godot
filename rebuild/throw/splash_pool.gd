class_name SplashPool
extends Node3D
## One set of splash meshes for every skip. Throws reuse them.

const WATER_Y := 0.04

var _drops: Array[MeshInstance3D] = []
var _discs: Array[MeshInstance3D] = []
var _cols: Array[MeshInstance3D] = []
var _crumbs: Array[MeshInstance3D] = []
var _di := 0
var _si := 0
var _ci := 0
var _ki := 0


func _ready() -> void:
	var drop_mesh := SphereMesh.new()
	drop_mesh.radius = 0.038
	drop_mesh.height = 0.07
	drop_mesh.radial_segments = 6
	drop_mesh.rings = 3
	var crumb_mesh := SphereMesh.new()
	crumb_mesh.radius = 0.012
	crumb_mesh.height = 0.024
	crumb_mesh.radial_segments = 6
	crumb_mesh.rings = 3
	var col_mesh := CylinderMesh.new()
	col_mesh.top_radius = 0.015
	col_mesh.bottom_radius = 0.07
	col_mesh.height = 0.72
	col_mesh.radial_segments = 7
	var disc_small := CylinderMesh.new()
	disc_small.top_radius = 0.07
	disc_small.bottom_radius = 0.07
	disc_small.height = 0.008
	disc_small.radial_segments = 12
	var disc_foam := _annulus(0.28, 0.46, 18)
	var disc_inner := _annulus(0.14, 0.24, 16)
	for i in 48:
		_drops.append(_hide(_node(drop_mesh, Color(1, 1, 1, 1), false)))
	for i in 24:
		_crumbs.append(_hide(_node(crumb_mesh, Color(0.95, 0.94, 0.90, 0.42), true)))
	for i in 16:
		var disc := _hide(_node(disc_small, Color(1, 1, 1, 1), true))
		disc.set_meta("small", disc_small)
		disc.set_meta("foam", disc_foam)
		disc.set_meta("inner", disc_inner)
		_discs.append(disc)
	for i in 3:
		_cols.append(_hide(_node(col_mesh, Color(0.97, 0.99, 1.0, 0.85), true)))


func flash(at: Vector3) -> void:
	# Draw one of each mesh once at boot so the first skip does not compile them.
	if not _discs.is_empty():
		_discs[0].mesh = _discs[0].get_meta("foam")
	if _discs.size() > 1:
		_discs[1].mesh = _discs[1].get_meta("inner")
	var nodes: Array[MeshInstance3D] = [_drops[0], _crumbs[0], _discs[0], _cols[0]]
	if _discs.size() > 1:
		nodes.append(_discs[1])
	for i in nodes.size():
		var node := nodes[i]
		node.visible = true
		node.global_position = at + Vector3(0.02 * float(i), 0.0, 0.0)


func hush() -> void:
	for node in [_drops[0], _crumbs[0], _discs[0], _cols[0]]:
		_hide(node)
	if _discs.size() > 1:
		_hide(_discs[1])


func burst(at: Vector3, plunk: bool) -> void:
	var n := 8 if plunk else 18
	for i in n:
		var drop := _take(_drops, _di)
		_di = (_di + 1) % _drops.size()
		var ang := TAU * float(i) / float(n)
		var ring := 0.16 if i < 10 else 0.07
		var rise := 2.4
		var out := 3.6
		if not plunk:
			# A flat crown of white droplets, then a few that kick higher.
			rise = 0.7 if i < 12 else 1.9
			out = 5.2 if i < 12 else 2.2
			ring = 0.20 if i < 12 else 0.08
		drop.set_meta("life", 0.42)
		drop.set_meta("born", 0.42)
		drop.set_meta("vel", Vector3(cos(ang) * ring * out, rise, sin(ang) * ring * out))
		drop.set_meta("pin", false)
		var mat := drop.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
		drop.global_position = at + Vector3(cos(ang) * ring, 0.06, sin(ang) * ring)
	_pin(at, 0.08, Color(0.02, 0.04, 0.06, 0.7), 0.45, false)
	if plunk:
		var col := _take(_cols, _ci)
		_ci = (_ci + 1) % _cols.size()
		col.set_meta("life", 0.55)
		col.set_meta("born", 0.55)
		col.set_meta("vel", Vector3(0, 0.35, 0))
		col.set_meta("pin", false)
		_restore(col, 0.85)
		col.global_position = at + Vector3(0, 0.36, 0)
	else:
		var glint := _pin(at, 0.05, Color(1.0, 0.98, 0.88, 0.95), 0.16, false)
		glint.set_meta("grow", 5.2)
		var inner := _pin(at, 0.28, Color(1.0, 1.0, 1.0, 0.95), 0.85, true)
		inner.mesh = inner.get_meta("inner")
		inner.set_meta("grow", 4.2)
		var outer := _pin(at, 0.34, Color(0.97, 0.99, 1.0, 0.82), 1.15, true)
		outer.set_meta("grow", 6.4)


func crumb(at: Vector3) -> void:
	var bit := _take(_crumbs, _ki)
	_ki = (_ki + 1) % _crumbs.size()
	bit.set_meta("life", 0.4)
	bit.set_meta("pin", false)
	_restore(bit, 0.42)
	bit.global_position = at


func _process(delta: float) -> void:
	for drop in _drops:
		_step(drop, delta, true)
	for col in _cols:
		_step(col, delta, true)
	for disc in _discs:
		_step(disc, delta, false)
	for bit in _crumbs:
		if not bit.visible:
			continue
		var mat := bit.material_override as StandardMaterial3D
		if mat != null:
			var c := mat.albedo_color
			c.a = maxf(c.a - delta * 1.15, 0.0)
			mat.albedo_color = c
			bit.scale = bit.scale * (1.0 - delta * 0.6)
			if c.a <= 0.02:
				_hide(bit)


func _pin(at: Vector3, radius: float, col: Color, life: float, foam: bool) -> MeshInstance3D:
	var disc := _take(_discs, _si)
	_si = (_si + 1) % _discs.size()
	disc.mesh = disc.get_meta("foam") if foam else disc.get_meta("small")
	disc.set_meta("pin", true)
	disc.set_meta("life", life)
	disc.set_meta("born", life)
	disc.set_meta("peak", col.a)
	disc.set_meta("grow", 2.2 if foam else 0.7)
	_restore(disc, col.a)
	var mat := disc.material_override as StandardMaterial3D
	if mat != null:
		mat.albedo_color = col
	disc.global_position = Vector3(at.x, WATER_Y + 0.08, at.z)
	return disc


func _step(drop: MeshInstance3D, delta: float, move: bool) -> void:
	if not drop.visible:
		return
	var life := float(drop.get_meta("life", 0.4)) - delta
	drop.set_meta("life", life)
	var born := float(drop.get_meta("born", 0.4))
	if bool(drop.get_meta("pin", false)):
		var mat := drop.material_override as StandardMaterial3D
		if mat != null and born > 0.0:
			var c := mat.albedo_color
			c.a = clampf(life / born, 0.0, 1.0) * float(drop.get_meta("peak", 0.7))
			mat.albedo_color = c
			var grow := float(drop.get_meta("grow", 0.0))
			if grow > 0.0:
				var u := 1.0 - clampf(life / born, 0.0, 1.0)
				var s := 1.0 + u * grow
				drop.scale = Vector3(s, 1.0, s)
		if life <= 0.0:
			_hide(drop)
		return
	if move:
		var vel: Vector3 = drop.get_meta("vel", Vector3.ZERO)
		vel.y -= 9.8 * delta
		drop.set_meta("vel", vel)
		drop.global_position += vel * delta
		if life <= 0.0 or drop.global_position.y < WATER_Y - 0.02:
			_hide(drop)


func _take(pool: Array[MeshInstance3D], i: int) -> MeshInstance3D:
	var node := pool[i]
	node.visible = true
	node.scale = Vector3.ONE
	return node


func _restore(node: MeshInstance3D, alpha: float) -> void:
	var mat := node.material_override as StandardMaterial3D
	if mat == null:
		return
	var c := mat.albedo_color
	c.a = alpha
	mat.albedo_color = c


func _annulus(inner_r: float, outer_r: float, seg: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in seg:
		var a0 := TAU * float(i) / float(seg)
		var a1 := TAU * float(i + 1) / float(seg)
		var i0 := Vector3(cos(a0) * inner_r, 0.0, sin(a0) * inner_r)
		var i1 := Vector3(cos(a1) * inner_r, 0.0, sin(a1) * inner_r)
		var o0 := Vector3(cos(a0) * outer_r, 0.0, sin(a0) * outer_r)
		var o1 := Vector3(cos(a1) * outer_r, 0.0, sin(a1) * outer_r)
		st.add_vertex(i0)
		st.add_vertex(o0)
		st.add_vertex(i1)
		st.add_vertex(i1)
		st.add_vertex(o0)
		st.add_vertex(o1)
	return st.commit()


func _node(mesh: Mesh, col: Color, alpha: bool) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if alpha:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = col
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.top_level = true
	add_child(node)
	return node


func _hide(node: MeshInstance3D) -> MeshInstance3D:
	node.visible = false
	node.scale = Vector3.ONE
	return node
