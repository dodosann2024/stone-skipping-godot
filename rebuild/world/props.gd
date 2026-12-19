class_name Props
extends Node3D
## Each blocker is its own mesh. Nothing here is clipped or discarded.

var items: Array[Fadable] = []
var _lod_full: Array[MeshInstance3D] = []
var _lod_far: Array[MeshInstance3D] = []
var _lod_distance: Array[float] = []
var _flames: Array[MeshInstance3D] = []
var _bark_shader: Shader
var _grass_shader: Shader
var _bark_mats: Array[ShaderMaterial] = []
var _grass_mat: ShaderMaterial
var _flower_mat: ShaderMaterial


func _ready() -> void:
	var ends := IslandData.dock_ends()
	var shore_z: float = ends.x
	_palm(Vector3(-1.7, 0.0, shore_z + 0.7), 5.4, 0.12)
	_palm(Vector3(-2.5, 0.0, shore_z + 2.4), 4.3, -0.08)
	_palm(Vector3(-3.3, 0.0, shore_z + 4.2), 3.7, 0.16)
	_palm(Vector3(-4.6, 0.0, shore_z + 6.4), 4.8, -0.1)
	_palm(Vector3(2.6, 0.0, shore_z + 0.5), 4.1, 0.06)
	_palm(Vector3(6.2, 0.0, shore_z + 5.2), 5.1, -0.14)
	_palm(Vector3(-6.4, 0.0, shore_z + 9.0), 3.5, 0.18)
	_hut(Vector3(4.2, 0.0, shore_z + 2.6))
	_bush(Vector3(1.4, 0.0, shore_z + 2.2))
	_bush(Vector3(3.2, 0.0, shore_z + 4.6))
	_barrel(Vector3(-1.15, 0.0, shore_z + 1.2))
	_barrel(Vector3(1.55, 0.0, ends.y + 2.4))
	_barrel(Vector3(-1.7, 0.0, ends.y + 2.15))
	# Off the tee. On the planks this coil read as a twig from both cameras.
	_coil(Vector3(3.55, 0.08, ends.y + 0.45))
	_sign(Vector3(-1.6, 0.0, shore_z + 0.8))
	_lighthouse(Vector3(8.5, 0.0, 6.5))
	_bench(Vector3(3.2, 0.0, 2.2))
	_log(Vector3(-4.0, 0.0, shore_z + 7.5))
	var fire_at := Vector3(-2.5, 0.0, shore_z + 8.5)
	_campfire(fire_at)
	for i in 3:
		var ang := TAU * float(i) / 3.0 + 0.5
		_log(fire_at + Vector3(cos(ang) * 0.95, 0.0, sin(ang) * 0.95), "FireLog%d" % i)
	_hammock(Vector3(-7.4, 0.0, shore_z + 6.6))
	_towel(Vector3(-5.0, 0.0, shore_z + 4.0))
	_lounger(Vector3(-4.2, 0.0, shore_z + 5.2))
	_boat(Vector3(2.4, 0.05, ends.y + 0.35), 0.35)
	_boat(Vector3(-3.6, 0.02, shore_z - 1.1), 2.4)
	_lantern(Vector3(1.32, 0.0, ends.y + 4.6))
	_crate(Vector3(-0.82, 0.0, ends.x + 1.6))
	_umbrella(Vector3(-3.4, 0.0, shore_z + 3.6))
	_bush(Vector3(-2.4, 0.0, shore_z + 5.6))
	_bush(Vector3(5.1, 0.0, shore_z + 3.5))
	_bush(Vector3(1.1, 0.0, shore_z + 7.2))
	_palm(Vector3(3.6, 0.0, shore_z + 7.8), 4.5, 0.08)
	_palm(Vector3(-5.6, 0.0, shore_z + 2.8), 4.2, -0.1)
	# A row that frames the dock approach the way the phone shot does.
	_palm(Vector3(-1.15, 0.0, shore_z + 4.7), 5.5, 0.06)
	_palm(Vector3(-1.65, 0.0, shore_z + 3.3), 4.7, -0.1)
	_palm(Vector3(-2.05, 0.0, shore_z + 2.0), 4.1, 0.12)
	# Farther crowns. The card LOD keeps the close view on the near trunks.
	_palm(Vector3(8.4, 0.0, shore_z + 1.4), 5.2, 0.08)
	_palm(Vector3(-8.2, 0.0, shore_z + 1.8), 4.6, -0.12)
	_palm(Vector3(6.8, 0.0, shore_z + 8.6), 4.4, 0.1)
	_palm(Vector3(-7.6, 0.0, 2.4), 5.0, -0.06)
	_palm(Vector3(9.2, 0.0, -1.6), 4.0, 0.14)
	_palm(Vector3(-2.8, 0.0, 9.2), 4.8, 0.05)
	_barrel(Vector3(3.4, 0.0, shore_z + 1.6))
	_barrel(Vector3(4.8, 0.0, shore_z + 3.4))
	_barrel(Vector3(1.25, 0.0, shore_z - 0.35))
	_barrel(Vector3(-1.35, 0.0, shore_z + 0.45))
	# Beside the tee, in the water. The old line crossed the walking boards.
	_rope(Vector3(3.35, 0.16, ends.y + 0.2), Vector3(3.2, 0.22, ends.y + 2.4))
	_reeds(shore_z)
	_garden(ends)
	_grass(Vector3(1.8, 0.0, shore_z + 3.2))
	_shells(Vector3(-1.4, 0.0, shore_z + 2.4))
	_pier_rail(ends)
	_ground_cover(shore_z)
	_beach(shore_z)
	_meadow()
	for item in items:
		var flame := item.get_node_or_null("Flame") as MeshInstance3D
		if flame != null:
			_flames.append(flame)
	_pier_audit()


func _palm(at: Vector3, height: float, lean: float = 0.0, frond_len: float = 1.7) -> void:
	at.y = IslandData.height_at(at.x, at.z)
	var root := Fadable.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_smooth_trunk(st, height, 0.24, 0.11)
	var crown := Vector3(0, height - 0.05, 0)
	for i in 8:
		var ang := TAU * float(i) / 8.0 + 0.2
		var dir := Vector3(cos(ang), 0.35, sin(ang))
		var col := Color(0.14, 0.46, 0.16) if i % 2 == 0 else Color(0.30, 0.62, 0.22)
		_frond(st, crown, dir, frond_len, col)
	_sphere(st, crown + Vector3(0.15, -0.15, 0.1), 0.09, Color(0.64, 0.42, 0.22))
	_sphere(st, crown + Vector3(-0.12, -0.2, -0.08), 0.08, Color(0.62, 0.40, 0.22))
	# Normals are already set. generate_normals() would flatten the trunk.
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var bark := _bark_mat()
	mi.material_override = bark
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var card := _palm_card(height)
	card.material_override = bark
	card.visible = false
	root.add_child(card)
	_lod_full.append(mi)
	_lod_far.append(card)
	_lod_distance.append(16.0)
	var body := StaticBody3D.new()
	body.collision_layer = Constants.LAYER_BLOCK
	body.collision_mask = 0
	var cap := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.22
	shape.height = maxf(height, 1.2)
	cap.shape = shape
	cap.position = Vector3(0, height * 0.5, 0)
	body.add_child(cap)
	root.setup(mi, body)
	root.position = at
	# Lean the crown only. The capsule stays upright so a canopy does not block the path.
	mi.rotation.z = lean
	card.rotation.z = lean
	add_child(root)
	items.append(root)


func _hut(at: Vector3) -> void:
	at.y = IslandData.height_at(at.x, at.z)
	var root := Fadable.new()
	root.name = "Hut"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var floor_y := 1.2
	var wood := Color(0.55, 0.38, 0.2)
	var plank := Color(0.70, 0.52, 0.3)
	var trim := Color(0.36, 0.24, 0.14)
	var straw := Color(0.93, 0.78, 0.42)
	var straw2 := Color(0.74, 0.56, 0.28)
	# Stilts and a plank floor that runs out into a porch.
	for px in [-1.35, 0.0, 1.35]:
		for pz in [-1.15, 1.15, 2.15]:
			_cylinder(st, Vector3(px, floor_y * 0.5, pz), 0.07, floor_y, trim, 5)
	for i in 8:
		var z := -1.35 + float(i) * 0.48
		_box(st, Vector3(0, floor_y, z), Vector3(3.1, 0.06, 0.42), plank if i % 2 == 0 else wood)
	# Vertical plank walls. The sea side keeps a door and a window.
	_wall_planks(st, Vector3(0, floor_y, -1.2), Vector3(1, 0, 0), 2.6, 1.7, wood, -99.0, -99.0)
	_wall_planks(st, Vector3(-1.4, floor_y, 0.3), Vector3(0, 0, 1), 2.6, 1.7, wood, -99.0, -99.0)
	_wall_planks(st, Vector3(1.4, floor_y, 0.3), Vector3(0, 0, 1), 2.6, 1.7, wood, -99.0, -99.0)
	_wall_planks(st, Vector3(0, floor_y, 1.15), Vector3(1, 0, 0), 2.6, 1.7, wood, -0.35, 0.55)
	_box(st, Vector3(0, floor_y + 1.55, 1.15), Vector3(2.7, 0.12, 0.08), trim)
	_box(st, Vector3(-1.4, floor_y + 0.85, 0.3), Vector3(0.06, 1.7, 2.7), trim)
	_box(st, Vector3(1.4, floor_y + 0.85, 0.3), Vector3(0.06, 1.7, 2.7), trim)
	# Open blue door and a warm window.
	_box(st, Vector3(0.55, floor_y + 0.75, 1.45), Vector3(0.05, 1.4, 0.55), Color(0.32, 0.58, 0.72))
	_box(st, Vector3(-0.85, floor_y + 1.15, 1.2), Vector3(0.7, 0.55, 0.04), Color(1.0, 0.78, 0.42))
	_box(st, Vector3(-0.85, floor_y + 0.82, 1.22), Vector3(0.78, 0.05, 0.06), trim)
	# Interior so the doorway reads as a room.
	_box(st, Vector3(0, floor_y + 0.9, -1.05), Vector3(2.4, 1.6, 0.05), Color(0.16, 0.11, 0.08))
	_box(st, Vector3(-0.7, floor_y + 0.48, -0.45), Vector3(0.9, 0.08, 0.4), wood)
	_box(st, Vector3(0.7, floor_y + 0.28, 0.2), Vector3(0.32, 0.4, 0.32), trim)
	# Thatched roof with overhang, two slopes.
	for side in [-1.0, 1.0]:
		for layer in 4:
			var t := float(layer) / 3.0
			var y := floor_y + 2.55 - t * 0.85
			var x := float(side) * (0.28 + t * 1.35)
			_box(st, Vector3(x, y, 0.35), Vector3(1.15, 0.1, 3.5), straw if layer % 2 == 0 else straw2)
	_box(st, Vector3(0, floor_y + 2.62, 0.35), Vector3(0.18, 0.16, 3.6), trim)
	# Porch posts and a rope rail.
	for px in [-1.45, 1.45]:
		_cylinder(st, Vector3(px, floor_y + 0.4, 2.15), 0.05, 0.8, trim, 5)
	_box(st, Vector3(0, floor_y + 0.78, 2.15), Vector3(2.8, 0.05, 0.05), wood)
	_box(st, Vector3(0, floor_y * 0.45, 2.55), Vector3(1.1, floor_y * 0.9, 0.42), plank)
	_box(st, Vector3(0.85, floor_y + 0.42, -0.2), Vector3(0.32, 0.55, 0.32), trim)
	# Sign board and a lantern.
	_box(st, Vector3(0, floor_y + 1.85, 1.35), Vector3(1.15, 0.32, 0.06), Color(0.93, 0.88, 0.7))
	_box(st, Vector3(1.15, floor_y + 1.55, 2.05), Vector3(0.16, 0.22, 0.16), Color(1.0, 0.72, 0.28))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(Color(1, 1, 1))
	var body := StaticBody3D.new()
	body.collision_layer = Constants.LAYER_BLOCK
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.4, 2.4, 2.2)
	cs.shape = box
	cs.position = Vector3(0, 1.3, 0)
	body.add_child(cs)
	root.setup(mi, body)
	root.position = at
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.2, floor_y + 1.35, 1.15)
	lamp.light_color = Color(1.0, 0.72, 0.4)
	lamp.light_energy = 0.0
	lamp.omni_range = 3.2
	lamp.name = "Lamp"
	root.add_child(lamp)
	var sign := Label3D.new()
	sign.text = "钓鱼小屋"
	sign.font = load("res://assets/ui.otf")
	sign.font_size = 42
	sign.pixel_size = 0.006
	sign.position = Vector3(0, floor_y + 1.85, 1.4)
	sign.modulate = Color(0.35, 0.22, 0.1)
	root.add_child(sign)
	add_child(root)
	items.append(root)


func _bush(at: Vector3) -> void:
	at.y = IslandData.height_at(at.x, at.z)
	var root := Fadable.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_sphere(st, Vector3(0, 0.42, 0), 0.42, Color(0.24, 0.52, 0.22))
	_sphere(st, Vector3(0.28, 0.32, 0.1), 0.28, Color(0.34, 0.62, 0.26))
	_sphere(st, Vector3(-0.22, 0.30, -0.08), 0.26, Color(0.20, 0.46, 0.20))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(Color(1, 1, 1))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var card := _bush_card()
	card.visible = false
	root.add_child(card)
	_lod_full.append(mi)
	_lod_far.append(card)
	_lod_distance.append(12.0)
	var body := StaticBody3D.new()
	body.collision_layer = Constants.LAYER_PROP
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.5
	cs.shape = sph
	cs.position = Vector3(0, 0.45, 0)
	body.add_child(cs)
	root.setup(mi, body)
	root.position = at
	add_child(root)
	items.append(root)


func _barrel(at: Vector3) -> void:
	at.y = IslandData.height_at(at.x, at.z)
	var root := Fadable.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cylinder(st, Vector3(0, 0.4, 0), 0.28, 0.8, Color(0.48, 0.32, 0.18), 10)
	for hoop_y in [0.16, 0.4, 0.64]:
		_cylinder(st, Vector3(0, hoop_y, 0), 0.305, 0.045, Color(0.22, 0.16, 0.1), 10)
	_box(st, Vector3(0, 0.82, 0), Vector3(0.5, 0.04, 0.5), Color(0.62, 0.46, 0.28))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(Color(1, 1, 1))
	var body := StaticBody3D.new()
	body.collision_layer = Constants.LAYER_PROP
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 0.8
	cs.shape = cap
	cs.position = Vector3(0, 0.4, 0)
	body.add_child(cs)
	root.setup(mi, body)
	root.position = at
	add_child(root)
	items.append(root)


func _sign(at: Vector3) -> void:
	at.y = IslandData.height_at(at.x, at.z)
	var root := Fadable.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cylinder(st, Vector3(0, 0.7, 0), 0.06, 1.4, Color(0.42, 0.30, 0.18), 6)
	_box(st, Vector3(0, 1.45, 0), Vector3(0.7, 0.4, 0.06), Color(0.82, 0.78, 0.62))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(Color(1, 1, 1))
	var body := StaticBody3D.new()
	body.collision_layer = Constants.LAYER_PROP
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.7, 1.6, 0.2)
	cs.shape = box
	cs.position = Vector3(0, 0.8, 0)
	body.add_child(cs)
	root.setup(mi, body)
	root.position = at
	add_child(root)
	items.append(root)


func _bench(at: Vector3) -> void:
	at.y = IslandData.height_at(at.x, at.z)
	var root := Fadable.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wood := Color(0.55, 0.38, 0.22)
	var leg := Color(0.38, 0.26, 0.14)
	for lx in [-0.62, 0.62]:
		for lz in [-0.18, 0.18]:
			_box(st, Vector3(lx, 0.2, lz), Vector3(0.06, 0.4, 0.06), leg)
	for i in 8:
		var x := -0.62 + float(i) * 0.18
		_box(st, Vector3(x, 0.42, 0.02), Vector3(0.12, 0.035, 0.46), wood.lightened(0.04) if i % 2 == 0 else wood)
	_box(st, Vector3(0.0, 0.4, -0.18), Vector3(1.45, 0.05, 0.045), leg)
	# Low and forward of the lap. The old beam at z=0.22 cut the shorts.
	_box(st, Vector3(0.0, 0.32, 0.36), Vector3(1.45, 0.045, 0.04), leg)
	for i in 3:
		_box(st, Vector3(0.0, 0.56 + float(i) * 0.08, -0.26), Vector3(1.4, 0.04, 0.04), wood)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(Color(1, 1, 1))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var body := StaticBody3D.new()
	body.collision_layer = Constants.LAYER_PROP
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.55, 0.55, 0.55)
	cs.shape = box
	cs.position = Vector3(0, 0.45, 0.0)
	body.add_child(cs)
	root.setup(mi, body)
	root.position = at
	root.name = "Bench"
	root.set_meta("on_prop", true)
	_seat(root, "bench", 0.0, Vector3(0.26, 0.32, 0.63), 0.0)
	add_child(root)
	items.append(root)


func _lighthouse(at: Vector3) -> void:
	at.y = IslandData.height_at(at.x, at.z)
	var root := _solid_visual(at, "Lighthouse", Constants.LAYER_BLOCK, Vector3(0, 2.2, 0), Vector3(1.4, 4.4, 1.4))
	var st: SurfaceTool = root.get_meta("st")
	_cylinder(st, Vector3(0, 1.6, 0), 0.55, 3.2, Color(0.9, 0.9, 0.86), 10)
	_cylinder(st, Vector3(0, 2.4, 0), 0.58, 0.35, Color(0.75, 0.22, 0.18), 10)
	_cylinder(st, Vector3(0, 3.5, 0), 0.42, 0.7, Color(0.85, 0.92, 0.95), 8)
	_cylinder(st, Vector3(0, 3.95, 0), 0.7, 0.12, Color(0.35, 0.32, 0.3), 8)
	_finish(root)


func _log(at: Vector3, node_name: String = "Log") -> void:
	at.y = IslandData.height_at(at.x, at.z)
	var root := _solid_visual(at, node_name, Constants.LAYER_PROP, Vector3(0, 0.18, 0), Vector3(1.3, 0.36, 0.36))
	var st: SurfaceTool = root.get_meta("st")
	_cylinder_x(st, Vector3(0, 0.18, 0), 0.16, 1.25, Color(0.42, 0.28, 0.16), 8)
	_seat(root, "log", PI, Vector3(0, 0.02, -0.05))
	_finish(root)


func _campfire(at: Vector3) -> void:
	at.y = IslandData.height_at(at.x, at.z)
	var root := _solid_visual(at, "Campfire", Constants.LAYER_PROP, Vector3(0, 0.2, 0), Vector3(0.9, 0.5, 0.9))
	var st: SurfaceTool = root.get_meta("st")
	for i in 6:
		var a := TAU * float(i) / 6.0
		_sphere(st, Vector3(cos(a) * 0.38, 0.1, sin(a) * 0.38), 0.12, Color(0.45, 0.44, 0.42))
	_box(st, Vector3(0.1, 0.18, 0), Vector3(0.5, 0.08, 0.08), Color(0.28, 0.16, 0.08))
	_box(st, Vector3(-0.05, 0.2, 0.05), Vector3(0.08, 0.08, 0.45), Color(0.32, 0.18, 0.1))
	_finish(root)
	var flame := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.02
	cone.bottom_radius = 0.16
	cone.height = 0.42
	flame.mesh = cone
	flame.position = Vector3(0, 0.42, 0)
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(1.0, 0.55, 0.12, 0.85)
	fmat.emission_enabled = true
	fmat.emission = Color(1.0, 0.45, 0.08)
	fmat.emission_energy_multiplier = 1.4
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame.material_override = fmat
	flame.name = "Flame"
	root.add_child(flame)
	var light := OmniLight3D.new()
	light.position = Vector3(0, 0.55, 0)
	light.light_color = Color(1.0, 0.62, 0.28)
	light.light_energy = 0.55
	light.omni_range = 5.0
	light.name = "FireLight"
	root.add_child(light)


func _hammock(at: Vector3) -> void:
	at.y = IslandData.height_at(at.x, at.z)
	var root := _solid_visual(at, "Hammock", Constants.LAYER_PROP, Vector3(0, 0.6, 0), Vector3(2.2, 1.4, 0.6))
	var st: SurfaceTool = root.get_meta("st")
	var post := Color(0.4, 0.28, 0.16)
	_cylinder(st, Vector3(-1.05, 0.7, 0), 0.055, 1.4, post, 6)
	_cylinder(st, Vector3(1.05, 0.7, 0), 0.055, 1.4, post, 6)
	var rope := Color(0.72, 0.62, 0.4)
	var cloth := Color(0.82, 0.28, 0.3)
	var cols := 8
	var rows := 4
	for i in cols:
		for j in rows:
			var t0 := float(i) / float(cols)
			var t1 := float(i + 1) / float(cols)
			var u0 := float(j) / float(rows) - 0.5
			var u1 := float(j + 1) / float(rows) - 0.5
			var sag0 := sin(t0 * PI)
			var sag1 := sin(t1 * PI)
			var a := Vector3(lerpf(-0.9, 0.9, t0), 0.95 - sag0 * 0.42, u0 * 0.55)
			var b := Vector3(lerpf(-0.9, 0.9, t1), 0.95 - sag1 * 0.42, u0 * 0.55)
			var c := Vector3(lerpf(-0.9, 0.9, t0), 0.95 - sag0 * 0.42, u1 * 0.55)
			var d := Vector3(lerpf(-0.9, 0.9, t1), 0.95 - sag1 * 0.42, u1 * 0.55)
			_face(st, a, c, b, d, cloth if (i + j) % 2 == 0 else cloth.lightened(0.08))
	_cord(st, Vector3(-1.05, 1.38, 0.22), Vector3(-0.9, 0.95, 0.26), 0.012, rope)
	_cord(st, Vector3(-1.05, 1.38, -0.22), Vector3(-0.9, 0.95, -0.26), 0.012, rope)
	_cord(st, Vector3(1.05, 1.38, 0.22), Vector3(0.9, 0.95, 0.26), 0.012, rope)
	_cord(st, Vector3(1.05, 1.38, -0.22), Vector3(0.9, 0.95, -0.26), 0.012, rope)
	for i in 6:
		var t0 := float(i) / 6.0
		var t1 := float(i + 1) / 6.0
		var x0 := lerpf(-0.9, 0.9, t0)
		var x1 := lerpf(-0.9, 0.9, t1)
		var y0 := 0.95 - sin(t0 * PI) * 0.42
		var y1 := 0.95 - sin(t1 * PI) * 0.42
		_cord(st, Vector3(x0, y0, 0.26), Vector3(x1, y1, 0.26), 0.01, rope)
		_cord(st, Vector3(x0, y0, -0.26), Vector3(x1, y1, -0.26), 0.01, rope)
	root.set_meta("on_prop", true)
	_seat(root, "hammock", 0.0, Vector3(0.26, 0.34, 0.63), 0.0)
	_finish(root)


func _towel(at: Vector3) -> void:
	at.y = IslandData.height_at(at.x, at.z) + 0.02
	var root := _solid_visual(at, "Towel", Constants.LAYER_PROP, Vector3(0, 0.02, 0), Vector3(0.7, 0.05, 1.4))
	var st: SurfaceTool = root.get_meta("st")
	_box(st, Vector3(0, 0.02, 0), Vector3(0.7, 0.02, 1.4), Color(0.86, 0.32, 0.34))
	_box(st, Vector3(0, 0.025, 0.35), Vector3(0.7, 0.012, 0.28), Color(0.95, 0.9, 0.82))
	_seat(root, "towel", 0.0, Vector3(0, 0.05, 0))
	_finish(root)


func _lounger(at: Vector3) -> void:
	at.y = IslandData.height_at(at.x, at.z)
	var root := _solid_visual(at, "Lounger", Constants.LAYER_PROP, Vector3(0, 0.25, 0), Vector3(0.7, 0.6, 1.6))
	var st: SurfaceTool = root.get_meta("st")
	var cloth := Color(0.25, 0.45, 0.72)
	_box(st, Vector3(0, 0.28, 0.15), Vector3(0.62, 0.05, 1.1), cloth)
	_box(st, Vector3(0, 0.5, -0.55), Vector3(0.62, 0.4, 0.06), cloth)
	_seat(root, "lounger", PI, Vector3(0, 0.2, -0.15), 0.12)
	_finish(root)


func _solid_visual(at: Vector3, node_name: String, layer: int, shape_pos: Vector3, shape_size: Vector3) -> Fadable:
	var root := Fadable.new()
	root.name = node_name
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	root.set_meta("st", st)
	root.set_meta("layer", layer)
	root.set_meta("shape_pos", shape_pos)
	root.set_meta("shape_size", shape_size)
	root.position = at
	return root


func _finish(root: Fadable) -> void:
	var st: SurfaceTool = root.get_meta("st")
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(Color(1, 1, 1))
	var body := StaticBody3D.new()
	body.collision_layer = int(root.get_meta("layer"))
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = root.get_meta("shape_size")
	cs.shape = box
	cs.position = root.get_meta("shape_pos")
	body.add_child(cs)
	root.setup(mi, body)
	add_child(root)
	items.append(root)


func _mat(c: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = c
	mat.roughness = 1.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return mat


func _box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color) -> void:
	var h := size * 0.5
	var corners: Array[Vector3] = [
		center + Vector3(-h.x, -h.y, -h.z), center + Vector3(h.x, -h.y, -h.z),
		center + Vector3(-h.x, h.y, -h.z), center + Vector3(h.x, h.y, -h.z),
		center + Vector3(-h.x, -h.y, h.z), center + Vector3(h.x, -h.y, h.z),
		center + Vector3(-h.x, h.y, h.z), center + Vector3(h.x, h.y, h.z),
	]
	_face(st, corners[2], corners[3], corners[6], corners[7], col)
	_face(st, corners[0], corners[4], corners[1], corners[5], col)
	_face(st, corners[0], corners[2], corners[4], corners[6], col)
	_face(st, corners[1], corners[5], corners[3], corners[7], col)
	_face(st, corners[4], corners[6], corners[5], corners[7], col)
	_face(st, corners[0], corners[1], corners[2], corners[3], col)


func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	_grad_face(st, a, b, c, d, col, col, col, col)


func _grad_face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-10:
		n = Vector3.UP
	else:
		n = n.normalized()
	var pts: Array[Vector3] = [a, b, c, b, d, c]
	var cols: Array[Color] = [ca, cb, cc, cb, cd, cc]
	for i in pts.size():
		st.set_normal(n)
		st.set_color(cols[i])
		st.add_vertex(pts[i])


func _bevel_cap(st: SurfaceTool, y0: float, y1: float, r0: float, r1: float, col: Color) -> void:
	var btm: Array[Vector3] = [
		Vector3(-r0, y0, -r0), Vector3(r0, y0, -r0), Vector3(r0, y0, r0), Vector3(-r0, y0, r0),
	]
	var top: Array[Vector3] = [
		Vector3(-r1, y1, -r1), Vector3(r1, y1, -r1), Vector3(r1, y1, r1), Vector3(-r1, y1, r1),
	]
	for i in 4:
		var j := (i + 1) % 4
		_face(st, btm[i], btm[j], top[i], top[j], col)
	_face(st, top[0], top[1], top[3], top[2], col.lightened(0.06))


func _smooth_trunk(st: SurfaceTool, height: float, r0: float, r1: float) -> void:
	var rings := 12
	var sides := 16
	var grid: Array = []
	for i in rings + 1:
		var t := float(i) / float(rings)
		var y := height * t
		var wobble := 1.0 + 0.04 * sin(t * 18.0 + 0.6) + 0.018 * sin(t * 7.0)
		var r := lerpf(r0, r1, t) * wobble
		var band := smoothstep(0.58, 0.9, 0.5 + 0.5 * sin(t * 28.0))
		var bark := Color(0.50, 0.38, 0.26).lerp(Color(0.36, 0.26, 0.18), t * 0.45)
		bark = bark.lerp(Color(0.30, 0.22, 0.15), band * 0.55)
		var row: Array = []
		for s in sides:
			var a := TAU * float(s) / float(sides)
			var p := Vector3(cos(a) * r, y, sin(a) * r)
			var nrm := Vector3(cos(a), 0.14, sin(a)).normalized()
			row.append([p, nrm, bark])
		grid.append(row)
	for i in rings:
		for s in sides:
			var s2 := (s + 1) % sides
			var va: Array = grid[i][s]
			var vb: Array = grid[i][s2]
			var vc: Array = grid[i + 1][s]
			var vd: Array = grid[i + 1][s2]
			_corner(st, va[0], va[1], va[2])
			_corner(st, vb[0], vb[1], vb[2])
			_corner(st, vc[0], vc[1], vc[2])
			_corner(st, vb[0], vb[1], vb[2])
			_corner(st, vd[0], vd[1], vd[2])
			_corner(st, vc[0], vc[1], vc[2])


func _corner(st: SurfaceTool, p: Vector3, n: Vector3, col: Color) -> void:
	st.set_normal(n)
	st.set_color(col)
	st.add_vertex(p)


func _cylinder(st: SurfaceTool, center: Vector3, radius: float, height: float, col: Color, sides: int) -> void:
	var y0 := center.y - height * 0.5
	var y1 := center.y + height * 0.5
	for i in sides:
		var a0 := TAU * float(i) / float(sides)
		var a1 := TAU * float(i + 1) / float(sides)
		var p0 := center + Vector3(cos(a0) * radius, y0 - center.y, sin(a0) * radius)
		var p1 := center + Vector3(cos(a1) * radius, y0 - center.y, sin(a1) * radius)
		var q0 := Vector3(p0.x, y1, p0.z)
		var q1 := Vector3(p1.x, y1, p1.z)
		_face(st, p0, p1, q0, q1, col)


func _sphere(st: SurfaceTool, center: Vector3, radius: float, col: Color) -> void:
	var rings := 5
	var seg := 8
	for r in rings:
		var v0 := PI * float(r) / float(rings)
		var v1 := PI * float(r + 1) / float(rings)
		for s in seg:
			var u0 := TAU * float(s) / float(seg)
			var u1 := TAU * float(s + 1) / float(seg)
			var a := center + _sph(radius, u0, v0)
			var b := center + _sph(radius, u1, v0)
			var c := center + _sph(radius, u0, v1)
			var d := center + _sph(radius, u1, v1)
			_face(st, a, b, c, d, col)


func _sph(radius: float, u: float, v: float) -> Vector3:
	return Vector3(cos(u) * sin(v), cos(v), sin(u) * sin(v)) * radius


func _frond(st: SurfaceTool, origin: Vector3, dir: Vector3, length: float, col: Color) -> void:
	var steps := 5
	var side0 := dir.cross(Vector3.UP)
	if side0.length_squared() < 1e-6:
		side0 = Vector3.RIGHT
	side0 = side0.normalized()
	var prev := origin
	for i in steps:
		var t := float(i + 1) / float(steps)
		var droop := t * t * 0.85
		var p := origin + dir.normalized() * (length * t) + Vector3.DOWN * droop * length * 0.55
		var w := lerpf(0.16, 0.02, t)
		var side := side0 * w
		var tip_col := col.lerp(Color(0.55, 0.75, 0.28), t * 0.45)
		_face(st, prev + side, prev - side, p + side * 0.6, p - side * 0.6, tip_col)
		prev = p


func _cylinder_x(st: SurfaceTool, center: Vector3, radius: float, length: float, col: Color, sides: int) -> void:
	var x0 := center.x - length * 0.5
	var x1 := center.x + length * 0.5
	for i in sides:
		var a0 := TAU * float(i) / float(sides)
		var a1 := TAU * float(i + 1) / float(sides)
		var p0 := Vector3(x0, center.y + cos(a0) * radius, center.z + sin(a0) * radius)
		var p1 := Vector3(x0, center.y + cos(a1) * radius, center.z + sin(a1) * radius)
		var q0 := Vector3(x1, p0.y, p0.z)
		var q1 := Vector3(x1, p1.y, p1.z)
		_face(st, p0, p1, q0, q1, col)


func _coil(at: Vector3) -> void:
	var ends := IslandData.dock_ends()
	var on_deck := absf(at.x) < 3.2 and at.z > ends.y - 0.5 and at.z < ends.x + 1.0
	at.y = Constants.DECK_Y + 0.04 if on_deck else 0.08
	var root := Fadable.new()
	root.name = "Coil"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rope := Color(0.72, 0.62, 0.42)
	for turn in 3:
		var rad := 0.12 + float(turn) * 0.045
		var y := 0.03 + float(turn) * 0.015
		for i in 8:
			var a0 := TAU * float(i) / 8.0
			var a1 := TAU * float(i + 1) / 8.0
			var p0 := Vector3(cos(a0) * rad, y, sin(a0) * rad)
			var p1 := Vector3(cos(a1) * rad, y, sin(a1) * rad)
			_face(st, p0, p1, p0 + Vector3(0, 0.02, 0), p1 + Vector3(0, 0.02, 0), rope)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(Color(1, 1, 1))
	root.setup(mi, null)
	root.position = at
	add_child(root)
	items.append(root)


func _rope(a: Vector3, b: Vector3) -> void:
	var root := Fadable.new()
	root.name = "Rope"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var col := Color(0.75, 0.66, 0.46)
	var steps := 6
	var prev := a
	for i in steps:
		var t := float(i + 1) / float(steps)
		var p := a.lerp(b, t)
		p.y -= sin(t * PI) * 0.18
		var dir := (p - prev)
		var side := dir.cross(Vector3.UP).normalized() * 0.015
		if side.length_squared() < 1e-8:
			side = Vector3(0.015, 0, 0)
		_face(st, prev + side, prev - side, p + side, p - side, col)
		prev = p
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(Color(1, 1, 1))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.setup(mi, null)
	add_child(root)
	items.append(root)


func _wall_planks(st: SurfaceTool, origin: Vector3, along: Vector3, length: float, height: float, col: Color, gap0: float, gap1: float) -> void:
	var n := int(length / 0.22)
	var dir := along.normalized()
	for i in n:
		var u := -length * 0.5 + 0.11 + float(i) * (length / float(n))
		if u > gap0 and u < gap1:
			_box(st, origin + dir * u + Vector3(0, height * 0.82, 0), Vector3(0.2, height * 0.32, 0.06) if absf(dir.x) > 0.5 else Vector3(0.06, height * 0.32, 0.2), col)
			continue
		var size := Vector3(0.2, height, 0.06) if absf(dir.x) > 0.5 else Vector3(0.06, height, 0.2)
		var tone := col.lightened(0.05) if i % 2 == 0 else col.darkened(0.06)
		_box(st, origin + dir * u + Vector3(0, height * 0.5, 0), size, tone)


func _garden(ends: Vector2) -> void:
	var shore := ends.x
	# Trunks just off the dirt path, leaned so the crowns cross overhead.
	# z stays off the route's shore+5 line, and x stays outside the walk capsule.
	# Far enough off the path that the trunks sit at the sides of the portrait,
	# not across the top of the frame. The route's shore+5 line stays clear.
	var spots: Array[Vector3] = [
		Vector3(-2.25, 0, shore + 2.2), Vector3(2.35, 0, shore + 2.8),
		Vector3(-2.15, 0, shore + 6.6), Vector3(2.3, 0, shore + 7.4),
		Vector3(-2.4, 0, shore + 9.6), Vector3(2.2, 0, shore + 10.2),
		Vector3(-2.3, 0, shore + 12.2), Vector3(2.45, 0, shore + 12.6),
		Vector3(2.3, 0, shore - 1.6), Vector3(-2.5, 0, shore - 2.2),
		Vector3(2.8, 0, shore + 1.4), Vector3(-3.0, 0, shore + 2.6),
		Vector3(3.6, 0, shore + 4.2), Vector3(-3.4, 0, shore + 5.4),
		Vector3(2.4, 0, shore + 8.0), Vector3(-2.6, 0, shore + 9.5),
		Vector3(3.2, 0, shore + 12.0), Vector3(-3.8, 0, shore + 11.0),
		Vector3(-5.4, 0, ends.y + 5.5), Vector3(-6.6, 0, ends.y + 8.0),
		Vector3(4.6, 0, shore + 0.6),
	]
	var heights: Array[float] = [6.2, 5.8, 6.0, 5.6, 6.4, 5.9, 5.7, 6.1, 5.2, 4.4, 4.8, 5.6, 4.1, 4.7, 4.6, 5.1, 4.3, 4.9, 5.3, 4.5, 3.9]
	# Negative z-rotation sends a left trunk's crown toward +X, over the path.
	var leans: Array[float] = [-0.12, 0.1, -0.1, 0.12, -0.08, 0.1, -0.1, 0.08]
	for i in spots.size():
		var lean := leans[i] if i < leans.size() else (0.08 if i % 2 == 0 else -0.1)
		var frond := 1.8 if i < leans.size() else 1.7
		_palm(spots[i], heights[i], lean, frond)
	var bushes: Array[Vector3] = [
		Vector3(1.8, 0, shore + 0.8), Vector3(-1.9, 0, shore + 1.1),
		Vector3(2.2, 0, shore + 3.2), Vector3(-2.1, 0, shore + 3.8),
		Vector3(1.4, 0, shore + 5.6), Vector3(-1.6, 0, shore + 6.2),
		Vector3(1.6, 0, shore + 8.8), Vector3(-1.5, 0, shore + 10.5),
		Vector3(3.8, 0, shore - 0.6),
	]
	for b in bushes:
		_bush(b)
	var fence := [Vector3(1.7, 0, shore + 0.4), Vector3(1.85, 0, shore + 3.2), Vector3(1.7, 0, shore + 6.0), Vector3(-1.7, 0, shore + 0.5), Vector3(-1.8, 0, shore + 3.4)]
	for i in fence.size():
		var p: Vector3 = fence[i]
		p.y = IslandData.height_at(p.x, p.z)
		_post(p)
		fence[i] = p
	_rope(fence[0] + Vector3(0, 0.62, 0), fence[1] + Vector3(0, 0.55, 0))
	_rope(fence[1] + Vector3(0, 0.55, 0), fence[2] + Vector3(0, 0.62, 0))
	_rope(fence[3] + Vector3(0, 0.6, 0), fence[4] + Vector3(0, 0.55, 0))
	_blooms(shore)
	_tufts(shore)


func _blooms(shore_z: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_sphere(st, Vector3(0, 0.16, 0), 0.05, Color(0.92, 0.45, 0.42))
	_face(st, Vector3(-0.02, 0, 0), Vector3(0.02, 0, 0), Vector3(0, 0.16, 0), Vector3(0.01, 0.14, 0.02), Color(0.3, 0.55, 0.24))
	st.generate_normals()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	var rng := RandomNumberGenerator.new()
	rng.seed = 19
	var spots: Array[Vector3] = []
	for i in 36:
		var p := Vector3(rng.randf_range(-4.5, 4.5), 0, shore_z + rng.randf_range(-0.4, 7.0))
		if absf(p.x) < 1.15:
			p.x += 1.4 if p.x >= 0.0 else -1.4
		if _on_walk_planks(p.x, p.z):
			continue
		p.y = IslandData.height_at(p.x, p.z)
		if p.y < 0.02:
			continue
		spots.append(p)
	mm.instance_count = spots.size()
	for i in spots.size():
		var b := Basis(Vector3.UP, float(i)).scaled(Vector3.ONE * rng.randf_range(0.8, 1.4))
		mm.set_instance_transform(i, Transform3D(b, spots[i]))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _mat(Color(1, 1, 1))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _tufts(shore_z: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blade := Color(0.18, 0.34, 0.14)
	_face(st, Vector3(-0.015, 0, 0), Vector3(0.015, 0, 0), Vector3(-0.01, 0.22, 0.02), Vector3(0.012, 0.2, -0.01), blade)
	_face(st, Vector3(0, 0, -0.015), Vector3(0, 0, 0.015), Vector3(0.02, 0.18, 0), Vector3(-0.01, 0.16, 0.01), blade.lightened(0.08))
	st.generate_normals()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var spots: Array[Vector3] = []
	for i in 70:
		var p := Vector3(rng.randf_range(-3.2, 3.2), 0, shore_z + rng.randf_range(-0.2, 12.0))
		if absf(p.x) < 0.7 or _on_walk_planks(p.x, p.z):
			continue
		p.y = IslandData.height_at(p.x, p.z)
		if p.y < 0.04:
			continue
		spots.append(p)
	mm.instance_count = spots.size()
	for i in spots.size():
		var b := Basis(Vector3.UP, float(i) * 0.7).scaled(Vector3.ONE * rng.randf_range(0.7, 1.5))
		mm.set_instance_transform(i, Transform3D(b, spots[i]))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _mat(Color(1, 1, 1))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _pier_rail(ends: Vector2) -> void:
	# The wide tee is open. Posts begin where the narrow walkway starts,
	# just outside the 1.15 m plank edge.
	# Posts start after the tee-to-walkway taper, still outside the 1.15 m plank.
	var z := ends.y + 3.4 + 6.0
	while z < ends.x - 0.4:
		for side in [-1.0, 1.0]:
			var p := Vector3(side * 1.22, Constants.DECK_Y, z)
			_post(p)
		z += 2.4
	# The sea end is the throw. Ropes start inland of that stance.
	var rope_z := ends.y + 5.2
	_rope(Vector3(1.22, Constants.DECK_Y + 0.72, rope_z), Vector3(1.22, Constants.DECK_Y + 0.72, ends.x - 0.6))
	_rope(Vector3(-1.22, Constants.DECK_Y + 0.72, rope_z), Vector3(-1.22, Constants.DECK_Y + 0.72, ends.x - 0.6))


func _post(at: Vector3) -> void:
	var root := Fadable.new()
	root.name = "Post"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cylinder(st, Vector3(0, 0.4, 0), 0.045, 0.8, Color(0.4, 0.28, 0.16), 5)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(Color(1, 1, 1))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var body := StaticBody3D.new()
	body.collision_layer = Constants.LAYER_PROP
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.06
	cap.height = 0.8
	cs.shape = cap
	cs.position = Vector3(0, 0.4, 0)
	body.add_child(cs)
	root.setup(mi, body)
	root.position = at
	add_child(root)
	items.append(root)


func _ground_cover(shore_z: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_face(st, Vector3(-0.04, 0, 0), Vector3(0.04, 0, 0), Vector3(0.01, 0.32, 0.02), Vector3(-0.01, 0.28, -0.02), Color(0.28, 0.55, 0.22))
	_face(st, Vector3(0, 0, -0.04), Vector3(0, 0, 0.04), Vector3(0.02, 0.26, 0.01), Vector3(-0.02, 0.22, -0.01), Color(0.4, 0.66, 0.28))
	st.generate_normals()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	var spots: Array[Vector3] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 28:
		var p := Vector3(rng.randf_range(-8.0, 8.0), 0, shore_z + rng.randf_range(0.8, 8.0))
		if (absf(p.x) < 1.4 and p.z < shore_z + 2.0) or _on_walk_planks(p.x, p.z):
			continue
		p.y = IslandData.height_at(p.x, p.z)
		if p.y < 0.05:
			continue
		spots.append(p)
	mm.instance_count = spots.size()
	for i in spots.size():
		var b := Basis(Vector3.UP, float(i) * 0.9).scaled(Vector3.ONE * rng.randf_range(0.7, 1.3))
		mm.set_instance_transform(i, Transform3D(b, spots[i]))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _mat(Color(1, 1, 1))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _distant_palms() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cylinder(st, Vector3(0, 1.6, 0), 0.12, 3.2, Color(0.48, 0.36, 0.24), 5)
	for i in 5:
		var ang := TAU * float(i) / 5.0
		_frond(st, Vector3(0, 3.2, 0), Vector3(cos(ang), 0.2, sin(ang)), 1.3, Color(0.22, 0.5, 0.18))
	st.generate_normals()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	var spots: Array[Vector3] = [
		Vector3(-8.0, 0.0, 4.0), Vector3(9.0, 0.0, 2.0), Vector3(-9.0, 0.0, -2.0),
		Vector3(7.5, 0.0, 8.0), Vector3(-3.0, 0.0, 9.5),
	]
	mm.instance_count = spots.size()
	for i in spots.size():
		var p: Vector3 = spots[i]
		p.y = IslandData.height_at(p.x, p.z)
		var basis := Basis(Vector3.UP, float(i) * 0.7)
		mm.set_instance_transform(i, Transform3D(basis, p))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _mat(Color(1, 1, 1))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _seat(root: Fadable, kind: String, yaw: float, local_pos: Vector3, lift: float = 0.0) -> void:
	root.set_meta("kind", kind)
	root.set_meta("yaw", yaw)
	root.set_meta("seat_local", local_pos)
	root.set_meta("lift", lift)


func _cord(st: SurfaceTool, a: Vector3, b: Vector3, radius: float, col: Color) -> void:
	var n := b - a
	if n.length_squared() < 1e-8:
		return
	n = n.normalized()
	var side := n.cross(Vector3.UP)
	if side.length_squared() < 1e-6:
		side = Vector3.RIGHT
	side = side.normalized()
	var up := n.cross(side).normalized()
	_face(st, a + side * radius, a - side * radius, b + side * radius, b - side * radius, col)
	_face(st, a + up * radius, a - up * radius, b + up * radius, b - up * radius, col)


func _lantern(at: Vector3) -> void:
	at.y = Constants.DECK_Y
	var root := Fadable.new()
	root.name = "Lantern"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# One weathered bollard. Four legs read as a stool in the landscape frame.
	var timber := Color(0.32, 0.21, 0.12)
	var timber_hi := Color(0.50, 0.34, 0.18)
	var wet := Color(0.22, 0.15, 0.09)
	_taper(st, 0.0, 0.92, 0.062, 0.046, wet, timber_hi, 6)
	_taper(st, 0.0, 0.16, 0.074, 0.066, wet.darkened(0.08), timber, 6)
	_cylinder(st, Vector3(0, 0.38, 0), 0.058, 0.028, timber.darkened(0.22), 6)
	_cylinder(st, Vector3(0, 0.90, 0), 0.078, 0.04, timber, 6)
	_box(st, Vector3(0, 0.96, 0), Vector3(0.16, 0.028, 0.16), timber.darkened(0.1))
	var glass_lo := Color(1.0, 0.62, 0.24)
	var glass_hi := Color(0.86, 0.58, 0.28)
	var inset := 0.052
	var y0 := 0.99
	var y1 := 1.18
	_grad_face(st, Vector3(-inset, y0, inset), Vector3(inset, y0, inset), Vector3(-inset, y1, inset), Vector3(inset, y1, inset), glass_lo, glass_lo, glass_hi, glass_hi)
	_grad_face(st, Vector3(inset, y0, -inset), Vector3(-inset, y0, -inset), Vector3(inset, y1, -inset), Vector3(-inset, y1, -inset), glass_lo, glass_lo, glass_hi, glass_hi)
	_grad_face(st, Vector3(inset, y0, inset), Vector3(inset, y0, -inset), Vector3(inset, y1, inset), Vector3(inset, y1, -inset), glass_lo, glass_lo, glass_hi, glass_hi)
	_grad_face(st, Vector3(-inset, y0, -inset), Vector3(-inset, y0, inset), Vector3(-inset, y1, -inset), Vector3(-inset, y1, inset), glass_lo.darkened(0.08), glass_lo.darkened(0.08), glass_hi.darkened(0.06), glass_hi.darkened(0.06))
	var frame := timber.darkened(0.06)
	var fy := (y0 + y1) * 0.5
	var fh := (y1 - y0) + 0.02
	var corners: Array[Vector3] = [Vector3(-0.058, fy, -0.058), Vector3(0.058, fy, -0.058), Vector3(-0.058, fy, 0.058), Vector3(0.058, fy, 0.058)]
	for c in corners:
		_box(st, c, Vector3(0.016, fh, 0.016), frame)
	_bevel_cap(st, 1.19, 1.34, 0.09, 0.048, Color(0.24, 0.16, 0.09))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(Color(1, 1, 1))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var body := StaticBody3D.new()
	body.collision_layer = Constants.LAYER_PROP
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	# The mesh is a thin post. 0.48 blocked most of the walkway beside it.
	cap.radius = 0.045
	cap.height = 1.5
	cs.shape = cap
	cs.position = Vector3(0, 0.7, 0)
	body.add_child(cs)
	root.setup(mi, body)
	root.position = at
	var lamp := OmniLight3D.new()
	lamp.name = "Lamp"
	lamp.position = Vector3(0.0, 1.08, 0.0)
	lamp.light_color = Color(1.0, 0.66, 0.30)
	lamp.light_energy = 0.0
	lamp.omni_range = 6.6
	lamp.shadow_enabled = false
	root.add_child(lamp)
	add_child(root)
	items.append(root)


func _crate(at: Vector3) -> void:
	at.y = Constants.DECK_Y
	var root := Fadable.new()
	root.name = "Crate"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wood := Color(0.62, 0.46, 0.26)
	_box(st, Vector3(0, 0.16, 0), Vector3(0.42, 0.32, 0.42), wood)
	_box(st, Vector3(0, 0.33, 0), Vector3(0.44, 0.03, 0.06), wood.darkened(0.15))
	_box(st, Vector3(0, 0.33, 0), Vector3(0.06, 0.03, 0.44), wood.darkened(0.15))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(Color(1, 1, 1))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.setup(mi, null)
	root.position = at
	add_child(root)
	items.append(root)


func _umbrella(at: Vector3) -> void:
	at.y = IslandData.height_at(at.x, at.z)
	var root := Fadable.new()
	root.name = "Umbrella"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cylinder(st, Vector3(0, 0.7, 0), 0.025, 1.4, Color(0.85, 0.84, 0.8), 5)
	var cloth := Color(0.86, 0.28, 0.32)
	for i in 8:
		var a0 := TAU * float(i) / 8.0
		var a1 := TAU * float(i + 1) / 8.0
		var tip := Vector3(0, 1.55, 0)
		var p0 := Vector3(cos(a0) * 0.7, 1.28, sin(a0) * 0.7)
		var p1 := Vector3(cos(a1) * 0.7, 1.28, sin(a1) * 0.7)
		_face(st, tip, p0, tip + Vector3(0, -0.01, 0), p1, cloth if i % 2 == 0 else cloth.lightened(0.12))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(Color(1, 1, 1))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.setup(mi, null)
	root.position = at
	add_child(root)
	items.append(root)


func _reeds(shore_z: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		var x := -0.18 + float(i) * 0.09
		var h := 0.55 + float(i % 2) * 0.18
		var lean := 0.08 if i % 2 == 0 else -0.06
		_face(st, Vector3(x, 0, 0), Vector3(x + 0.02, 0, 0), Vector3(x + lean, h, 0.02), Vector3(x + lean + 0.015, h, 0), Color(0.25, 0.5, 0.28))
	st.generate_normals()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	var spots: Array[Vector3] = []
	for i in 18:
		var x := -8.0 + float(i) * 0.95
		if absf(x) < 2.2:
			continue
		var p := Vector3(x, 0, shore_z + 0.35 + float(i % 3) * 0.25)
		p.y = IslandData.height_at(p.x, p.z)
		if p.y < 0.02 or p.y > 0.8:
			continue
		spots.append(p)
	mm.instance_count = spots.size()
	for i in spots.size():
		var b := Basis(Vector3.UP, float(i) * 0.4)
		mm.set_instance_transform(i, Transform3D(b, spots[i]))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _mat(Color(1, 1, 1))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _boat(at: Vector3, yaw: float = 0.2) -> void:
	var root := Fadable.new()
	root.name = "Boat"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hull := Color(0.62, 0.44, 0.26)
	var stripe := Color(0.25, 0.45, 0.62)
	var pts: Array[Vector3] = []
	for i in 7:
		var t := float(i) / 6.0
		var z := lerpf(-1.15, 1.15, t)
		var flare := sin(t * PI)
		pts.append(Vector3(0.15 + flare * 0.42, 0.08 + flare * 0.08, z))
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var al := Vector3(-a.x, a.y, a.z)
		var bl := Vector3(-b.x, b.y, b.z)
		var keel_a := Vector3(0, -0.08, a.z)
		var keel_b := Vector3(0, -0.08, b.z)
		_face(st, keel_a, keel_b, a, b, hull)
		_face(st, keel_a, al, keel_b, bl, hull)
		_face(st, a, b, a + Vector3(0, 0.16, 0), b + Vector3(0, 0.16, 0), stripe if i == 3 else hull)
		_face(st, al, al + Vector3(0, 0.16, 0), bl, bl + Vector3(0, 0.16, 0), stripe if i == 3 else Color(0.93, 0.92, 0.88))
	_box(st, Vector3(0, 0.16, -0.35), Vector3(0.55, 0.05, 0.28), Color(0.4, 0.26, 0.14))
	_box(st, Vector3(0, 0.16, 0.4), Vector3(0.55, 0.05, 0.28), Color(0.4, 0.26, 0.14))
	_box(st, Vector3(0.42, 0.2, 0.85), Vector3(0.9, 0.04, 0.08), Color(0.45, 0.3, 0.16))
	_box(st, Vector3(0.48, 0.28, 0.0), Vector3(0.06, 0.06, 2.2), Color(0.36, 0.24, 0.14))
	_box(st, Vector3(-0.48, 0.28, 0.0), Vector3(0.06, 0.06, 2.2), Color(0.36, 0.24, 0.14))
	_cylinder(st, Vector3(0.72, 0.16, 0.2), 0.025, 1.15, Color(0.55, 0.4, 0.22), 5)
	_box(st, Vector3(0.95, 0.12, 0.55), Vector3(0.28, 0.02, 0.12), Color(0.72, 0.58, 0.36))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(Color(1, 1, 1))
	var body := StaticBody3D.new()
	body.collision_layer = Constants.LAYER_PROP
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.9, 0.4, 2.3)
	cs.shape = box
	cs.position = Vector3(0, 0.1, 0)
	body.add_child(cs)
	root.setup(mi, body)
	root.position = at
	root.rotation.y = yaw
	add_child(root)
	items.append(root)


func _grass(at: Vector3) -> void:
	at.y = IslandData.height_at(at.x, at.z)
	var root := Fadable.new()
	root.name = "Grass"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 14:
		var p := Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-0.8, 0.8))
		var h := rng.randf_range(0.22, 0.4)
		var lean := Vector3(rng.randf_range(-0.08, 0.08), h, rng.randf_range(-0.08, 0.08))
		var col := Color(0.30, 0.58, 0.24) if i % 2 == 0 else Color(0.42, 0.66, 0.28)
		_face(st, p + Vector3(-0.03, 0, 0), p + Vector3(0.03, 0, 0), p + lean, p + lean + Vector3(0.01, 0, 0.02), col)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(Color(1, 1, 1))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.setup(mi, null)
	root.position = at
	add_child(root)
	items.append(root)


func _shells(at: Vector3) -> void:
	at.y = IslandData.height_at(at.x, at.z) + 0.02
	var root := Fadable.new()
	root.name = "Shells"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_sphere(st, Vector3(0, 0.04, 0), 0.06, Color(0.92, 0.86, 0.72))
	_sphere(st, Vector3(0.2, 0.03, 0.1), 0.04, Color(0.95, 0.55, 0.45))
	for i in 5:
		var ang := TAU * float(i) / 5.0
		var tip := Vector3(cos(ang) * 0.12, 0.02, sin(ang) * 0.12)
		_face(st, Vector3(0.45, 0.02, 0.2), tip + Vector3(0.45, 0.03, 0.2), tip + Vector3(0.45, 0.02, 0.2) + Vector3(-sin(ang), 0, cos(ang)) * 0.03, Vector3(0.45, 0.02, 0.2) + Vector3(0, 0.01, 0), Color(0.9, 0.35, 0.38))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(Color(1, 1, 1))
	root.setup(mi, null)
	root.position = at
	add_child(root)
	items.append(root)


func apply_night(on: bool) -> void:
	var k := 1.0 if on else 0.0
	for mat in _bark_mats:
		mat.set_shader_parameter("night_k", k)
	if _grass_mat != null:
		_grass_mat.set_shader_parameter("night_k", k)
	if _flower_mat != null:
		_flower_mat.set_shader_parameter("night_k", k)
	for item in items:
		var lamp := item.get_node_or_null("Lamp") as OmniLight3D
		if lamp != null:
			var pier := str(item.name) == "Lantern"
			lamp.light_energy = (1.85 if pier else 0.8) if on else 0.0
		var fire := item.get_node_or_null("FireLight") as OmniLight3D
		if fire != null:
			fire.light_energy = 1.3 if on else 0.5


func _palm_card(height: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trunk := Color(0.48, 0.36, 0.24)
	var leaf := Color(0.22, 0.5, 0.18)
	_box(st, Vector3(0, height * 0.45, 0), Vector3(0.18, height * 0.9, 0.08), trunk)
	_box(st, Vector3(0, height * 0.45, 0), Vector3(0.08, height * 0.9, 0.18), trunk)
	var angs: Array[float] = [0.3, 1.2, 2.2, 3.4]
	for ang in angs:
		var dir := Vector3(cos(ang), 0.25, sin(ang))
		_frond(st, Vector3(0, height * 0.92, 0), dir, 1.5, leaf)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _bush_card() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var col := Color(0.28, 0.55, 0.22)
	_face(st, Vector3(-0.4, 0.05, 0), Vector3(0.4, 0.05, 0), Vector3(-0.15, 0.7, 0), Vector3(0.15, 0.7, 0), col)
	_face(st, Vector3(0, 0.05, -0.4), Vector3(0, 0.05, 0.4), Vector3(0, 0.7, -0.15), Vector3(0, 0.7, 0.15), col)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(Color(1, 1, 1))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _beach(shore_z: float) -> void:
	_scatter_rocks(shore_z)
	_scatter_wood(shore_z)
	_scatter_shells(shore_z)
	_scatter_grass(shore_z)


func _beach_points(shore_z: float, count: int, seed_n: int, x0: float, x1: float, z0: float, z1: float) -> Array[Vector3]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	var spots: Array[Vector3] = []
	var guard := 0
	while spots.size() < count and guard < count * 8:
		guard += 1
		var p := Vector3(rng.randf_range(x0, x1), 0, shore_z + rng.randf_range(z0, z1))
		if absf(p.x) < 1.7 or _on_walk_planks(p.x, p.z):
			continue
		p.y = maxf(IslandData.height_at(p.x, p.z), 0.05)
		spots.append(p)
	return spots


func _scatter_rocks(shore_z: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Flat coastal cobble. A tall ovoid read as a pale egg on the sand.
	_cobble(st)
	st.generate_normals()
	_place_stones(st.commit(), _beach_points(shore_z, 22, 31, -9.0, 9.0, -1.6, 2.4), _rock_mat(), false)
	var cluster := SurfaceTool.new()
	cluster.begin(Mesh.PRIMITIVE_TRIANGLES)
	_limestone(cluster)
	cluster.generate_normals()
	_place_stones(cluster.commit(), _beach_points(shore_z, 6, 53, -8.2, 8.2, -1.4, 2.2), _rock_mat(), true)


func _cobble(st: SurfaceTool) -> void:
	# Wider than it is tall. Darker where it sits, warmer on the sun face.
	_flat_stone(st, 0.10, 0.22, 0.16, Color(0.32, 0.34, 0.36), Color(0.70, 0.68, 0.62))
	_contact_disc(st, 0.26, 0.20, Color(0.24, 0.26, 0.28))


func _limestone(st: SurfaceTool) -> void:
	var side := Color(0.50, 0.50, 0.48)
	var sun := Color(0.74, 0.72, 0.66)
	var seam := Color(0.28, 0.30, 0.32)
	_slab(st, Vector3(0.0, 0.03, 0.0), Vector3(0.36, 0.06, 0.26), side, sun, seam)
	_slab(st, Vector3(0.04, 0.075, -0.02), Vector3(0.22, 0.045, 0.16), side.lightened(0.04), sun, seam)
	_slab(st, Vector3(-0.05, 0.108, 0.03), Vector3(0.13, 0.034, 0.11), side.lightened(0.08), sun.lightened(0.05), seam)
	_contact_disc(st, 0.22, 0.16, seam)


func _flat_stone(st: SurfaceTool, height: float, rx: float, rz: float, shade: Color, sun: Color) -> void:
	var seg := 8
	var bands := 3
	var pts: Array = []
	var cols: Array = []
	for b in bands + 1:
		var t := float(b) / float(bands)
		# Widest low, not through the middle, so it sits instead of standing.
		var belly := sin(pow(t, 0.55) * PI)
		var rad := lerpf(0.62, 1.0, belly)
		var y := height * t
		var lit := clampf(t * t, 0.0, 1.0)
		var col := shade.lerp(sun, lit)
		var row: Array[Vector3] = []
		var crow: Array[Color] = []
		for s in seg:
			var u := TAU * float(s) / float(seg)
			var wobble := 1.0 + 0.14 * cos(u * 2.0) + 0.05 * sin(u * 3.0 + 0.6)
			row.append(Vector3(cos(u) * rx * rad * wobble, y, sin(u) * rz * rad * (1.0 + 0.06 * sin(u * 2.0))))
			crow.append(col.lerp(shade, 0.18 * (1.0 - cos(u)) * (1.0 - t)))
		pts.append(row)
		cols.append(crow)
	for b in bands:
		for s in seg:
			var s2 := (s + 1) % seg
			var pa: Array[Vector3] = pts[b]
			var pb: Array[Vector3] = pts[b + 1]
			var ca: Array[Color] = cols[b]
			var cb: Array[Color] = cols[b + 1]
			_grad_face(st, pa[s], pa[s2], pb[s], pb[s2], ca[s], ca[s2], cb[s], cb[s2])
	var top: Array[Vector3] = pts[bands]
	var top_c: Array[Color] = cols[bands]
	var apex := Vector3(0.0, height, 0.0)
	for s in seg:
		var s2 := (s + 1) % seg
		_grad_face(st, apex, top[s2], top[s], top[s], sun, top_c[s2], top_c[s], top_c[s])
	var lip: Array[Vector3] = pts[0]
	var seat := Vector3.ZERO
	for s in seg:
		var s2 := (s + 1) % seg
		_grad_face(st, lip[s], seat, lip[s2], seat, shade, shade, shade, shade)


func _slab(st: SurfaceTool, center: Vector3, size: Vector3, side: Color, sun: Color, seam: Color) -> void:
	var h := size * 0.5
	var corners: Array[Vector3] = [
		center + Vector3(-h.x, -h.y, -h.z), center + Vector3(h.x, -h.y, -h.z),
		center + Vector3(-h.x, h.y, -h.z), center + Vector3(h.x, h.y, -h.z),
		center + Vector3(-h.x, -h.y, h.z), center + Vector3(h.x, -h.y, h.z),
		center + Vector3(-h.x, h.y, h.z), center + Vector3(h.x, h.y, h.z),
	]
	_grad_face(st, corners[2], corners[3], corners[6], corners[7], sun, sun, sun, sun)
	_face(st, corners[0], corners[4], corners[1], corners[5], seam)
	_face(st, corners[0], corners[2], corners[4], corners[6], side)
	_face(st, corners[1], corners[5], corners[3], corners[7], side.darkened(0.06))
	_face(st, corners[4], corners[6], corners[5], corners[7], side.lightened(0.04))
	_face(st, corners[0], corners[1], corners[2], corners[3], side.darkened(0.04))


func _contact_disc(st: SurfaceTool, rx: float, rz: float, col: Color) -> void:
	var seg := 6
	var y := 0.008
	for i in seg:
		var a0 := TAU * float(i) / float(seg)
		var a1 := TAU * float(i + 1) / float(seg)
		var p0 := Vector3(cos(a0) * rx, y, sin(a0) * rz)
		var p1 := Vector3(cos(a1) * rx, y, sin(a1) * rz)
		_grad_face(st, Vector3.ZERO, p1, p0, p0, col, col.lightened(0.04), col, col)


func _taper(st: SurfaceTool, y0: float, y1: float, r0: float, r1: float, lo: Color, hi: Color, sides: int) -> void:
	for i in sides:
		var a0 := TAU * float(i) / float(sides)
		var a1 := TAU * float(i + 1) / float(sides)
		var wob0 := 1.0 + 0.035 * sin(float(i) * 1.7)
		var wob1 := 1.0 + 0.035 * sin(float(i + 1) * 1.7)
		var p0 := Vector3(cos(a0) * r0 * wob0, y0, sin(a0) * r0 * wob0)
		var p1 := Vector3(cos(a1) * r0 * wob1, y0, sin(a1) * r0 * wob1)
		var q0 := Vector3(cos(a0) * r1 * wob0, y1, sin(a0) * r1 * wob0)
		var q1 := Vector3(cos(a1) * r1 * wob1, y1, sin(a1) * r1 * wob1)
		var shade := lo if i % 2 == 0 else lo.darkened(0.07)
		var top := hi if i % 2 == 0 else hi.darkened(0.05)
		_grad_face(st, p0, p1, q0, q1, shade, shade, top, top)


func _ovoid(st: SurfaceTool, ox: float, y0: float, height: float, rx: float, rz: float, shade: Color, sun: Color) -> void:
	var seg := 8
	var bands := 4
	var pts: Array = []
	var cols: Array = []
	for b in bands + 1:
		var t := float(b) / float(bands)
		var bulge := sin(t * PI)
		var rad := 0.34 + 0.66 * bulge
		var y := y0 + height * t
		var row: Array[Vector3] = []
		var crow: Array[Color] = []
		var lit := clampf(0.25 + t * 0.75, 0.0, 1.0)
		var col := shade.lerp(sun, lit)
		for s in seg:
			var u := TAU * float(s) / float(seg)
			var wobble := 1.0 + 0.06 * cos(u * 2.0)
			row.append(Vector3(ox + cos(u) * rx * rad * wobble, y, sin(u) * rz * rad))
			crow.append(col.lightened(0.04 * cos(u)))
		pts.append(row)
		cols.append(crow)
	for b in bands:
		for s in seg:
			var s2 := (s + 1) % seg
			var pa: Array[Vector3] = pts[b]
			var pb: Array[Vector3] = pts[b + 1]
			var ca: Array[Color] = cols[b]
			var cb: Array[Color] = cols[b + 1]
			_grad_face(st, pa[s], pa[s2], pb[s], pb[s2], ca[s], ca[s2], cb[s], cb[s2])
	var top: Array[Vector3] = pts[bands]
	var top_c: Array[Color] = cols[bands]
	var apex := Vector3(ox, y0 + height, 0.0)
	for s in seg:
		var s2 := (s + 1) % seg
		_grad_face(st, apex, top[s2], top[s], top[s], sun, top_c[s2], top_c[s], top_c[s])
	var lip: Array[Vector3] = pts[0]
	var seat := Vector3(ox, y0, 0.0)
	for s in seg:
		var s2 := (s + 1) % seg
		_grad_face(st, lip[s], seat, lip[s2], seat, shade, shade, shade, shade)


func _scatter_wood(shore_z: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(st, Vector3(0, 0.06, 0), Vector3(0.9, 0.08, 0.1), Color(0.45, 0.32, 0.18))
	_box(st, Vector3(0.15, 0.08, 0.08), Vector3(0.4, 0.06, 0.08), Color(0.36, 0.24, 0.14))
	st.generate_normals()
	_place_multi(st.commit(), _beach_points(shore_z, 8, 37, -7.0, 7.0, -0.6, 1.6), 0.8, 1.3)


func _scatter_shells(shore_z: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Two whole pebbles, clear of each other and of the sand. Clipped spheres
	# were the small crescents beside the cobbles.
	_ovoid(st, -0.03, 0.0, 0.055, 0.038, 0.030, Color(0.78, 0.70, 0.58), Color(0.94, 0.88, 0.74))
	_ovoid(st, 0.07, 0.0, 0.04, 0.024, 0.020, Color(0.72, 0.42, 0.36), Color(0.95, 0.62, 0.52))
	st.generate_normals()
	_place_multi(st.commit(), _beach_points(shore_z, 28, 41, -7.5, 7.5, -0.8, 1.8), 0.6, 1.2)


func _scatter_grass(shore_z: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blade := Color(0.22, 0.42, 0.16)
	_face(st, Vector3(-0.02, 0, 0), Vector3(0.02, 0, 0), Vector3(-0.01, 0.28, 0.02), Vector3(0.015, 0.26, -0.01), blade)
	_face(st, Vector3(0, 0, -0.02), Vector3(0, 0, 0.02), Vector3(0.02, 0.22, 0), Vector3(-0.01, 0.2, 0.01), blade.lightened(0.1))
	st.generate_normals()
	_place_multi(st.commit(), _beach_points(shore_z, 70, 43, -8.0, 8.0, -0.4, 2.8), 0.6, 1.5)


func _rock_mat() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(0.96, 0.96, 0.94)
	mat.roughness = 0.88
	mat.metallic = 0.0
	mat.metallic_specular = 0.06
	# A cool fill so the shaded face stays slate, not a black plane.
	mat.emission_enabled = true
	mat.emission = Color(0.18, 0.19, 0.20)
	# A light fill only. The cobble's own vertex color carries the sun.
	mat.emission_energy_multiplier = 0.10
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


func _place_stones(mesh: Mesh, spots: Array[Vector3], mat: Material, cluster: bool) -> void:
	if spots.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = spots.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = spots.size() * 29 + (7 if cluster else 3)
	for i in spots.size():
		var sx := rng.randf_range(0.85, 1.4)
		var sy := rng.randf_range(0.45, 0.82)
		var sz := rng.randf_range(0.72, 1.25)
		if cluster:
			sx = rng.randf_range(0.9, 1.3)
			sy = rng.randf_range(0.82, 1.12)
			sz = rng.randf_range(0.85, 1.25)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sx, sy, sz))
		mm.set_instance_transform(i, Transform3D(b, spots[i]))
		var warm := rng.randf()
		var tint := Color(0.96, 0.96, 0.94).lerp(Color(0.86, 0.88, 0.90), warm)
		if rng.randf() < 0.3:
			tint = Color(0.78, 0.80, 0.82)
		mm.set_instance_color(i, tint)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _place_multi(mesh: Mesh, spots: Array[Vector3], s0: float, s1: float, mat: Material = null) -> void:
	if spots.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = spots.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = spots.size() * 17 + 3
	for i in spots.size():
		var s := rng.randf_range(s0, s1)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s)
		mm.set_instance_transform(i, Transform3D(b, spots[i]))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat if mat != null else _mat(Color(1, 1, 1))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _on_walk_planks(x: float, z: float) -> bool:
	var ends := IslandData.dock_ends()
	var main := absf(x) <= 1.25 and z >= ends.y - 0.3 and z <= ends.x + 0.5
	var tee := absf(x) <= 3.2 and z >= ends.y - 0.45 and z <= ends.y + 3.6
	var seam := ends.y + 3.4
	var taper := z >= seam - 0.05 and z <= seam + 5.9 and absf(x) <= 2.75
	return main or tee or taper


func _pier_audit() -> void:
	var top := Constants.DECK_Y
	for item in items:
		if item.mesh == null or item.mesh.mesh == null:
			continue
		var aabb: AABB = item.mesh.global_transform * item.mesh.get_aabb()
		if aabb.size.y > 0.55:
			continue
		var c := aabb.get_center()
		if not _on_walk_planks(c.x, c.z):
			continue
		var y0 := aabb.position.y
		var y1 := y0 + aabb.size.y
		if y0 < top + 0.06 and y1 > top - 0.02:
			print("PIER_CLIP %s (%.2f, %.2f, %.2f)" % [item.name, c.x, c.y, c.z])


func _bark_mat() -> ShaderMaterial:
	if _bark_shader == null:
		_bark_shader = load("res://shaders/bark.gdshader")
	var mat := ShaderMaterial.new()
	mat.shader = _bark_shader
	mat.set_shader_parameter("fade", 1.0)
	mat.set_shader_parameter("night_k", 0.0)
	_bark_mats.append(mat)
	return mat


func _wind_mat(amp: float) -> ShaderMaterial:
	if _grass_shader == null:
		_grass_shader = load("res://shaders/grass.gdshader")
	var mat := ShaderMaterial.new()
	mat.shader = _grass_shader
	mat.set_shader_parameter("sway_amp", amp)
	mat.set_shader_parameter("night_k", 0.0)
	mat.set_shader_parameter("game_time", 0.0)
	return mat


func _meadow() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 50
	var grass: Array[Vector3] = []
	var flowers: Array[Vector3] = []
	var bench := Vector2(3.2, 2.2)
	var x := -9.2
	# Wider clumps. Far from the bench the grid opens up so the walk-back stays under 93k.
	while x <= 9.6 and grass.size() < 520:
		var near_col := absf(x - bench.x) < 3.8
		var z := -3.2
		while z <= 13.2 and grass.size() < 520:
			var near := Vector2(x, z).distance_to(bench) < 3.6
			var jx := x + rng.randf_range(-0.12, 0.12)
			var jz := z + rng.randf_range(-0.12, 0.12)
			if _grass_spot_ok(jx, jz) and (near or rng.randf() < 0.48):
				var p := Vector3(jx, IslandData.height_at(jx, jz) + 0.012, jz)
				grass.append(p)
				if flowers.size() < 84 and rng.randf() < (0.2 if near else 0.045):
					flowers.append(p + Vector3(rng.randf_range(-0.08, 0.08), 0.0, rng.randf_range(-0.08, 0.08)))
			z += 0.48 if near else 1.05
		x += 0.48 if near_col else 1.05
	var gtris := 24
	var ftris := 20
	print("MEADOW grass=%d flowers=%d tris=%d" % [grass.size(), flowers.size(), grass.size() * gtris + flowers.size() * ftris])
	_grass_mat = _wind_mat(0.055)
	_flower_mat = _wind_mat(0.02)
	_scatter_wind(grass, _tuft_mesh(), _grass_mat, 50, false)
	_scatter_wind(flowers, _flower_mesh(), _flower_mat, 53, true)


func _grass_spot_ok(x: float, z: float) -> bool:
	if _on_walk_planks(x, z):
		return false
	# The seated body and the slats. Tufts stay around the bench, not in the lap.
	if absf(x - 3.2) < 0.95 and z > 1.5 and z < 3.2:
		return false
	if IslandData.height_at(x, z) < 0.42:
		return false
	if IslandData.shore_d(x, z) > -2.4:
		return false
	var shore := IslandData.dock_ends().x
	if absf(x) < 1.05 and z < shore + 7.0 and z > shore - 1.2:
		return false
	return true


func _tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := Color(0.14, 0.27, 0.1)
	var mid := Color(0.28, 0.42, 0.16)
	var tip := Color(0.62, 0.74, 0.34)
	# Three broad arcs, three segments, so the close camera reads a curve.
	for i in 3:
		var yaw := float(i) * 1.15 + 0.2
		var h := 0.2 + float(i) * 0.035
		var curl := 0.15 + float(i) * 0.03
		var width := 0.07 - float(i) * 0.008
		_arc_blade(st, yaw, h, width, curl, base, mid, tip)
	return st.commit()


func _flower_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaf := Color(0.22, 0.4, 0.16)
	var leaf_tip := Color(0.4, 0.58, 0.26)
	for i in 2:
		var yaw := float(i) * 2.2 + 0.4
		var dir := Vector3(cos(yaw), 0.0, sin(yaw))
		var side := Vector3(-dir.z, 0.0, dir.x)
		var a := side * 0.012
		var b := -side * 0.012
		var tip := dir * 0.055 + Vector3(0, 0.012, 0)
		_grad_quad(st, a, b, tip + side * 0.16, tip - side * 0.16, leaf, leaf_tip, 0.0, 0.35, 0.2)
	var stem_c := Color(0.24, 0.4, 0.16)
	_grad_quad(st, Vector3(-0.006, 0.0, 0.0), Vector3(0.006, 0.0, 0.0), Vector3(-0.005, 0.07, 0.0), Vector3(0.005, 0.07, 0.0), stem_c, stem_c.lightened(0.08), 0.0, 0.3, 0.2)
	var cream := Color(0.97, 0.95, 0.88)
	var warm := Color(0.93, 0.88, 0.72)
	for i in 5:
		var yaw := float(i) * TAU / 5.0
		var dir := Vector3(cos(yaw), 0.0, sin(yaw))
		var side := Vector3(-dir.z, 0.0, dir.x)
		var root := Vector3(0, 0.078, 0) + dir * 0.008
		var tip := Vector3(0, 0.108, 0) + dir * 0.062
		var half := side * 0.02
		_grad_quad(st, root + side * 0.008, root - side * 0.008, tip + half, tip - half, warm, cream, 0.4, 1.0, 0.62)
	var yolk := Color(0.96, 0.72, 0.16)
	var top := Vector3(0, 0.1, 0)
	var cy := 0.078
	var cr := 0.016
	for i in 4:
		var a0 := TAU * float(i) / 4.0
		var a1 := TAU * float(i + 1) / 4.0
		var p0 := Vector3(cos(a0) * cr, cy, sin(a0) * cr)
		var p1 := Vector3(cos(a1) * cr, cy, sin(a1) * cr)
		_grad_tri(st, p0, p1, top, yolk, 0.45, 0.92)
	return st.commit()


func _arc_blade(st: SurfaceTool, yaw: float, height: float, width: float, curl: float, c0: Color, c1: Color, c2: Color) -> void:
	var c := cos(yaw)
	var s := sin(yaw)
	var fwd := Vector3(c, 0.0, s)
	var side := Vector3(-s, 0.0, c)
	var segs := 4
	var pts: Array[Vector3] = []
	for i in segs + 1:
		var t := float(i) / float(segs)
		var curl_t := curl * t * t
		var bow := sin(t * PI) * height * 0.32
		var droop := height * 0.30 * t * t * t
		var y := height * t * 0.92 + bow * 0.55 - droop
		# A sideways hook so the four-segment curve is not a flat ribbon.
		var hook := sin(t * PI) * sin(t * 0.5 * PI) * width * 0.9
		pts.append(fwd * curl_t + side * hook + Vector3(0.0, y, 0.0))
	for i in segs:
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var w0 := width * pow(1.0 - t0, 1.05)
		var w1 := width * pow(1.0 - t1, 1.05)
		w0 = maxf(w0, width * 0.06)
		w1 = maxf(w1, width * 0.035)
		var p0: Vector3 = pts[i]
		var p1: Vector3 = pts[i + 1]
		var tangent := p1 - p0
		if tangent.length_squared() < 1e-8:
			tangent = Vector3.UP
		else:
			tangent = tangent.normalized()
		var face := side.cross(tangent)
		if face.length_squared() < 1e-8:
			face = Vector3.UP
		else:
			face = face.normalized()
		if face.y < 0.0:
			face = -face
		# A soft round section, so the ribbon is not one flat normal.
		var n_l := (face * 0.42 + Vector3.UP * 0.72 - side * 0.22).normalized()
		var n_r := (face * 0.42 + Vector3.UP * 0.72 + side * 0.22).normalized()
		var col0 := _blade_color(c0, c1, c2, t0)
		var col1 := _blade_color(c0, c1, c2, t1)
		var a := p0 + side * w0
		var b := p0 - side * w0
		var cq := p1 + side * w1
		var d := p1 - side * w1
		_wind_vert(st, a, n_l, col0, t0)
		_wind_vert(st, b, n_r, col0, t0)
		_wind_vert(st, cq, n_l, col1, t1)
		_wind_vert(st, b, n_r, col0, t0)
		_wind_vert(st, d, n_r, col1, t1)
		_wind_vert(st, cq, n_l, col1, t1)


func _blade_color(c0: Color, c1: Color, c2: Color, t: float) -> Color:
	if t < 0.55:
		return c0.lerp(c1, t / 0.55)
	return c1.lerp(c2, (t - 0.55) / 0.45)


func _grad_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, c_root: Color, c_tip: Color, v0: float, v1: float, u: float = 0.5) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-10:
		n = Vector3.UP
	else:
		n = n.normalized()
	_wind_vert(st, a, n, c_root, v0, u)
	_wind_vert(st, b, n, c_root, v0, u)
	_wind_vert(st, c, n, c_tip, v1, u)
	_wind_vert(st, b, n, c_root, v0, u)
	_wind_vert(st, d, n, c_tip, v1, u)
	_wind_vert(st, c, n, c_tip, v1, u)


func _grad_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, v: float, u: float = 0.5) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-10:
		n = Vector3.UP
	else:
		n = n.normalized()
	_wind_vert(st, a, n, col, v, u)
	_wind_vert(st, b, n, col, v, u)
	_wind_vert(st, c, n, col.lightened(0.08), minf(v + 0.2, 1.0), u)


func _wind_vert(st: SurfaceTool, p: Vector3, n: Vector3, col: Color, v: float, u: float = 0.5) -> void:
	st.set_normal(n)
	st.set_color(col)
	st.set_uv(Vector2(u, v))
	st.add_vertex(p)


func _scatter_wind(spots: Array[Vector3], mesh: Mesh, mat: Material, seed_n: int, tilt: bool = false) -> void:
	if spots.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = spots.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	for i in spots.size():
		var s := rng.randf_range(0.86, 1.28)
		var b := Basis(Vector3.UP, rng.randf() * TAU)
		if tilt:
			b = b * Basis(Vector3.RIGHT, rng.randf_range(-0.22, 0.08))
		b = b.scaled(Vector3(s, rng.randf_range(0.84, 1.16), s))
		mm.set_instance_transform(i, Transform3D(b, spots[i]))
		if tilt and rng.randf() < 0.46:
			# Buttercup. Same mesh and the same draw. Instance color warms the petals;
			# custom data is the same tint for the shader, which the web renderer may ignore.
			var warm := rng.randf_range(0.78, 1.0)
			mm.set_instance_custom_data(i, Color(1.0, warm, 0.0, 0.0))
			mm.set_instance_color(i, Color(1.0, 0.84 + warm * 0.06, 0.46))
		elif tilt:
			mm.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, 0.0))
			mm.set_instance_color(i, Color(rng.randf_range(0.98, 1.04), rng.randf_range(0.98, 1.03), rng.randf_range(0.96, 1.02)))
		else:
			mm.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, 0.0))
			mm.set_instance_color(i, Color(rng.randf_range(0.92, 1.06), rng.randf_range(0.96, 1.08), rng.randf_range(0.82, 0.98)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 0.45
	add_child(mi)


func lod_count() -> int:
	return _lod_full.size()


func lod_both_visible(i: int) -> bool:
	if i < 0 or i >= _lod_full.size():
		return false
	return _lod_full[i].visible and _lod_far[i].visible


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var eye := cam.global_position
		for i in _lod_full.size():
			var far := eye.distance_to(_lod_full[i].global_position) > _lod_distance[i]
			if _lod_full[i].visible == far:
				_lod_full[i].visible = not far
			if _lod_far[i].visible != far:
				_lod_far[i].visible = far
	var t := Time.get_ticks_msec() / 1000.0
	if _grass_mat != null:
		_grass_mat.set_shader_parameter("game_time", t)
	if _flower_mat != null:
		_flower_mat.set_shader_parameter("game_time", t)
	for flame in _flames:
		var s := 0.85 + 0.2 * sin(t * 11.0) + 0.08 * sin(t * 23.0)
		flame.scale = Vector3(s, 0.75 + 0.35 * sin(t * 9.0 + 1.0), s)
