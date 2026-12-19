class_name StoneTrail
extends MeshInstance3D
## Airy mist ribbon along the stone's recent flight. Not a water-plane laser.

const MAX_PTS := 72
const MIN_STEP := 0.11

var _pts: Array[Vector3] = []


func _ready() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true
	extra_cull_margin = 32.0
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/stone_trail.gdshader")
	material_override = mat
	mesh = ArrayMesh.new()


func follow(at: Vector3, live: bool) -> void:
	if not live:
		_pts.clear()
		mesh = ArrayMesh.new()
		visible = false
		return
	visible = true
	global_transform = Transform3D.IDENTITY
	if _pts.is_empty() or _pts[_pts.size() - 1].distance_to(at) >= MIN_STEP:
		_pts.append(at)
		while _pts.size() > MAX_PTS:
			_pts.pop_front()
	_rebuild()


func hush() -> void:
	follow(Vector3.ZERO, false)


func _rebuild() -> void:
	if _pts.size() < 2:
		mesh = ArrayMesh.new()
		return
	var cam := get_viewport().get_camera_3d()
	var eye := Vector3(0.0, 2.0, 0.0)
	if cam != null:
		eye = cam.global_position
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := _pts.size()
	for i in n - 1:
		var a: Vector3 = _pts[i]
		var b: Vector3 = _pts[i + 1]
		var along := b - a
		if along.length_squared() < 1e-8:
			continue
		var mid := (a + b) * 0.5
		var view := mid - eye
		var side := along.cross(view)
		if side.length_squared() < 1e-8:
			side = along.cross(Vector3.UP)
		if side.length_squared() < 1e-8:
			side = Vector3.RIGHT
		side = side.normalized()
		var u0 := float(i) / float(n - 1)
		var u1 := float(i + 1) / float(n - 1)
		# Keep a few pixels of width at any throw-camera distance. A metre
		# width that reads up close vanishes once the stone is 20 m out.
		var dist := maxf(eye.distance_to(mid), 3.0)
		var w0 := dist * lerpf(0.0022, 0.0064, u0 * u0)
		var w1 := dist * lerpf(0.0022, 0.0064, u1 * u1)
		var a_l := a - side * w0
		var a_c := a
		var a_r := a + side * w0
		var b_l := b - side * w1
		var b_c := b
		var b_r := b + side * w1
		# Two half-ribbons so the core stays brighter than the rim.
		_quad(st, a_l, b_l, a_c, b_c, u0, u1, 1.0, 0.0)
		_quad(st, a_c, b_c, a_r, b_r, u0, u1, 0.0, 1.0)
	mesh = st.commit()


func _quad(st: SurfaceTool, a0: Vector3, b0: Vector3, a1: Vector3, b1: Vector3, u0: float, u1: float, e0: float, e1: float) -> void:
	_vert(st, a0, u0, e0)
	_vert(st, b0, u1, e0)
	_vert(st, a1, u0, e1)
	_vert(st, a1, u0, e1)
	_vert(st, b0, u1, e0)
	_vert(st, b1, u1, e1)


func _vert(st: SurfaceTool, p: Vector3, along: float, rim: float) -> void:
	st.set_color(Color(along, rim, 0.0, 1.0))
	st.add_vertex(p)
