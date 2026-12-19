class_name PebbleMesh
extends RefCounted
## One flat river slate, built once. About 7.4 cm across, with a pale rim.


static var _mesh: ArrayMesh


static func mesh() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 6
	var seg := 10
	# A flat river slate, about 7.4 cm across and 1.4 cm thick.
	# The equator is a pale rim so the disc reads from the right-rear eye.
	var grid: Array = []
	var colors: Array = []
	for r in rings + 1:
		var row: Array[Vector3] = []
		var crow: Array[Color] = []
		var v := PI * float(r) / float(rings)
		var equator := sin(v)
		for s in seg:
			var u := TAU * float(s) / float(seg)
			var n := 1.0 + 0.07 * sin(u * 3.0 + 0.4) * equator + 0.03 * cos(u * 5.0 - 0.6)
			var lip := 1.0 + 0.05 * pow(equator, 6.0)
			var p := Vector3(sin(v) * cos(u) * n * lip, cos(v) * 0.19 * n, sin(v) * sin(u) * n * 0.94 * lip) * 0.037
			row.append(p)
			# Slate face, pale rim. Kept under the sun so the disc does not clip to white.
			var rim := smoothstep(0.62, 0.98, equator)
			crow.append(Color(0.20, 0.22, 0.24).lerp(Color(0.58, 0.60, 0.58), rim))
		grid.append(row)
		colors.append(crow)
	for r in rings:
		for s in seg:
			var s2 := (s + 1) % seg
			var a: Vector3 = grid[r][s]
			var b: Vector3 = grid[r][s2]
			var c: Vector3 = grid[r + 1][s]
			var d: Vector3 = grid[r + 1][s2]
			var ca: Color = colors[r][s]
			var cb: Color = colors[r][s2]
			var cc: Color = colors[r + 1][s]
			var cd: Color = colors[r + 1][s2]
			_tri(st, a, c, b, ca, cc, cb)
			_tri(st, b, c, d, cb, cc, cd)
	st.generate_normals()
	_mesh = st.commit()
	return _mesh


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	st.set_color(ca)
	st.add_vertex(a)
	st.set_color(cb)
	st.add_vertex(b)
	st.set_color(cc)
	st.add_vertex(c)
