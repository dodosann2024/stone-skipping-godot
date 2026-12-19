class_name Ground
extends StaticBody3D
## One vertex list becomes the mesh and the walk collision. Rays read that body.

var faces: PackedVector3Array = PackedVector3Array()
var _down: PhysicsRayQueryParameters3D


func _ready() -> void:
	collision_layer = Constants.LAYER_GROUND
	collision_mask = 0
	var mesh := _build_mesh()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/ground.gdshader")
	var planks := load("res://assets/tex/planks.jpg")
	if planks != null:
		mat.set_shader_parameter("wood_tex", planks)
	var ends := IslandData.dock_ends()
	mat.set_shader_parameter("lantern_pos", Vector3(1.32, Constants.DECK_Y + 1.08, ends.y + 4.6))
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	faces = mesh.get_faces()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	add_child(cs)


func height(x: float, z: float) -> float:
	var hit := _cast_down(x, z)
	if hit.has("position"):
		return float(hit.position.y)
	return -999.0


func normal_at(x: float, z: float) -> Vector3:
	var hit := _cast_down(x, z)
	if hit.has("normal"):
		return (hit.normal as Vector3).normalized()
	return Vector3.UP


func _cast_down(x: float, z: float) -> Dictionary:
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	if space == null:
		return {}
	if _down == null:
		_down = PhysicsRayQueryParameters3D.new()
		_down.collision_mask = Constants.LAYER_GROUND
		_down.collide_with_areas = false
		_down.collide_with_bodies = true
	_down.from = Vector3(x, 12.0, z)
	_down.to = Vector3(x, -6.0, z)
	return space.intersect_ray(_down)


func _build_mesh() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var terrain := SurfaceTool.new()
	terrain.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_terrain(terrain)
	# index()+generate_normals() left the 1 m quads faceted. Average the face
	# normals onto shared corners instead, and keep the dock on its own surface.
	_commit_smooth(terrain, mesh)
	var dock := SurfaceTool.new()
	dock.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_dock(dock)
	dock.generate_normals()
	dock.commit(mesh)
	return mesh


func _commit_smooth(st: SurfaceTool, mesh: ArrayMesh) -> void:
	var arrays := st.commit_to_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var n := verts.size()
	var face := PackedVector3Array()
	face.resize(n)
	var i := 0
	while i + 2 < n:
		var e1 := verts[i + 1] - verts[i]
		var e2 := verts[i + 2] - verts[i]
		var fn := e1.cross(e2)
		# The grid winding points down. A downward normal blacks out the grass.
		if fn.y < 0.0:
			fn = -fn
		if fn.length_squared() > 1e-12:
			fn = fn.normalized()
		else:
			fn = Vector3.UP
		face[i] = fn
		face[i + 1] = fn
		face[i + 2] = fn
		i += 3
	var sum := {}
	for j in n:
		var key := _corner_key(verts[j])
		sum[key] = (sum.get(key, Vector3.ZERO) as Vector3) + face[j]
	var normals := PackedVector3Array()
	normals.resize(n)
	for j in n:
		normals[j] = (sum[_corner_key(verts[j])] as Vector3).normalized()
	arrays[Mesh.ARRAY_NORMAL] = normals
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


func _corner_key(p: Vector3) -> String:
	return "%d,%d,%d" % [int(round(p.x * 100.0)), int(round(p.y * 100.0)), int(round(p.z * 100.0))]


func _add_terrain(st: SurfaceTool) -> void:
	var step := IslandData.TERRAIN_STEP
	var half := IslandData.TERRAIN_HALF
	var n := int(half * 2.0 / step)
	for j in n:
		for i in n:
			var x0 := -half + float(i) * step
			var z0 := -half + float(j) * step
			var x1 := x0 + step
			var z1 := z0 + step
			var h00 := _under_deck(x0, z0, IslandData.height_at(x0, z0))
			var h10 := _under_deck(x1, z0, IslandData.height_at(x1, z0))
			var h01 := _under_deck(x0, z1, IslandData.height_at(x0, z1))
			var h11 := _under_deck(x1, z1, IslandData.height_at(x1, z1))
			if maxf(maxf(h00, h10), maxf(h01, h11)) < -0.55:
				continue
			var a := Vector3(x0, h00, z0)
			var b := Vector3(x1, h10, z0)
			var c := Vector3(x0, h01, z1)
			var d := Vector3(x1, h11, z1)
			_tri_own(st, a, b, c)
			_tri_own(st, b, d, c)


func _under_deck(x: float, z: float, h: float) -> float:
	var cap := _deck_top(x, z)
	if cap > 900.0:
		return h
	return minf(h, cap - 0.22)


func _deck_top(x: float, z: float) -> float:
	var ends := IslandData.dock_ends()
	var z0: float = ends.x
	var z1: float = ends.y
	var z_beach := z0 - 0.8
	if absf(x) <= 3.15 and z >= z1 - 0.25 and z <= z1 + 3.5:
		return Constants.DECK_Y
	# Tee corners walk inland on a taper. A straight cut from the right inland
	# corner is still outside the 1.15 m walkway for several metres.
	var seam := z1 + 3.4
	if z >= seam - 0.02 and z <= seam + 1.25 and absf(x) <= 2.70:
		return Constants.DECK_Y
	if z >= seam + 1.20 and z <= seam + 2.65 and absf(x) <= 2.30:
		return Constants.DECK_Y
	if z >= seam + 2.60 and z <= seam + 4.25 and absf(x) <= 1.90:
		return Constants.DECK_Y
	if z >= seam + 4.20 and z <= seam + 5.85 and absf(x) <= 1.50:
		return Constants.DECK_Y
	if absf(x) <= 1.2 and z >= z1 - 0.1 and z <= z_beach + 0.15:
		return Constants.DECK_Y
	var z_to := z0 + 3.2
	if absf(x) <= 1.2 and z >= z_beach - 0.15 and z <= z_to + 0.15:
		var t := clampf((z - z_beach) / maxf(z_to - z_beach, 0.01), 0.0, 1.0)
		var sand := IslandData.height_at(0.0, z0 + 3.0)
		return lerpf(Constants.DECK_Y, sand, t)
	return 999.0


func _tri_own(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.set_color(_color(a.y, a.x, a.z))
	st.add_vertex(a)
	st.set_color(_color(b.y, b.x, b.z))
	st.add_vertex(b)
	st.set_color(_color(c.y, c.x, c.z))
	st.add_vertex(c)


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, paint: Color = Color(0, 0, 0, 0)) -> void:
	var col := paint
	if paint.a <= 0.0:
		col = _color((a.y + b.y + c.y) / 3.0, (a.x + b.x + c.x) / 3.0, (a.z + b.z + c.z) / 3.0)
	st.set_color(col)
	st.add_vertex(a)
	st.set_color(col)
	st.add_vertex(b)
	st.set_color(col)
	st.add_vertex(c)


func _color(y: float, x: float, z: float) -> Color:
	if y < 0.08:
		return Color(0.76, 0.71, 0.52)
	if IslandData.shore_d(x, z) < -5.5 and y > 0.45:
		return Color(0.45, 0.62, 0.34)
	return Color(0.84, 0.76, 0.55)


func _on_pier(x: float, z: float) -> bool:
	var ends := IslandData.dock_ends()
	if absf(x) > 2.0:
		return false
	return z < ends.x + 4.0 and z > ends.y - 2.0


func _add_dock(st: SurfaceTool) -> void:
	var ends := IslandData.dock_ends()
	var z0: float = ends.x
	var z1: float = ends.y
	var z_beach := z0 - 0.8
	# The walkway used to run under the whole tee. Two coplanar tops z-fought
	# on iPhone (the deck strobed) and the doubled triangles snagged the body.
	var seam := z1 + 3.4
	var tee_sea := z1 - 0.2
	var tee_mid := (seam + tee_sea) * 0.5
	var tee_len := absf(seam - tee_sea)
	_box(st, Vector3(0.0, Constants.DECK_Y - 0.07, tee_mid), Vector3(6.2, 0.14, tee_len))
	# Neck the tee onto the walkway. The old square seam was a wall for a walk
	# that left the right inland corner: the boards ended at x=1.15 while the
	# body was still near x=2.6.
	_box(st, Vector3(0.0, Constants.DECK_Y - 0.07, seam + 0.625), Vector3(5.40, 0.14, 1.25))
	_box(st, Vector3(0.0, Constants.DECK_Y - 0.07, seam + 1.950), Vector3(4.60, 0.14, 1.40))
	_box(st, Vector3(0.0, Constants.DECK_Y - 0.07, seam + 3.450), Vector3(3.80, 0.14, 1.60))
	_box(st, Vector3(0.0, Constants.DECK_Y - 0.07, seam + 5.025), Vector3(3.00, 0.14, 1.55))
	var walk_from := seam + 5.80
	var walk_mid := (z_beach + walk_from) * 0.5
	var walk_len := absf(z_beach - walk_from)
	_box(st, Vector3(0.0, Constants.DECK_Y - 0.07, walk_mid), Vector3(2.3, 0.14, walk_len))
	var sand := IslandData.height_at(0.0, z0 + 3.0)
	var z_from := z_beach
	var z_to := z0 + 3.2
	var steps := 18
	for i in steps:
		var t0 := float(i) / float(steps)
		var t1 := float(i + 1) / float(steps)
		var za := lerpf(z_from, z_to, t0)
		var zb := lerpf(z_from, z_to, t1)
		var top := lerpf(Constants.DECK_Y, sand, t0)
		# Adjacent treads sit at different heights, so a short overlap is a joint, not a coplanar fight.
		_box(st, Vector3(0.0, top - 0.06, (za + zb) * 0.5), Vector3(2.3, 0.12, absf(zb - za) + 0.04))


func _box(st: SurfaceTool, center: Vector3, size: Vector3) -> void:
	var h := size * 0.5
	var p000 := center + Vector3(-h.x, -h.y, -h.z)
	var p100 := center + Vector3(h.x, -h.y, -h.z)
	var p010 := center + Vector3(-h.x, h.y, -h.z)
	var p110 := center + Vector3(h.x, h.y, -h.z)
	var p001 := center + Vector3(-h.x, -h.y, h.z)
	var p101 := center + Vector3(h.x, -h.y, h.z)
	var p011 := center + Vector3(-h.x, h.y, h.z)
	var p111 := center + Vector3(h.x, h.y, h.z)
	var wood := Color(0.55, 0.38, 0.22)
	_tri(st, p010, p110, p011, wood)
	_tri(st, p110, p111, p011, wood)
	_tri(st, p000, p001, p100, wood)
	_tri(st, p100, p001, p101, wood)
	_tri(st, p000, p010, p001, wood)
	_tri(st, p001, p010, p011, wood)
	_tri(st, p100, p101, p110, wood)
	_tri(st, p101, p111, p110, wood)
	_tri(st, p001, p011, p101, wood)
	_tri(st, p101, p011, p111, wood)
	_tri(st, p000, p100, p010, wood)
	_tri(st, p100, p110, p010, wood)


func _ramp(st: SurfaceTool, z_sand: float, z_deck: float, y0: float, y1: float) -> void:
	var x := 1.2
	var wood := Color(0.55, 0.38, 0.22)
	var a := Vector3(-x, y0, z_sand)
	var b := Vector3(x, y0, z_sand)
	var c := Vector3(-x, y1, z_deck)
	var d := Vector3(x, y1, z_deck)
	_tri(st, a, b, c, wood)
	_tri(st, b, d, c, wood)
