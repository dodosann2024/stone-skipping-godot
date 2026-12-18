class_name SkipStone
extends Node3D
## Kinematic skip. Shallow hits bounce; a steep or slow hit sinks.

signal settled(skips: int, dist: float)

var skips := 0
var velocity := Vector3.ZERO
var _from := Vector3.ZERO
var _alive := 0.0
var _sinking := false
var _splashes: Array[MeshInstance3D] = []
var _crumbs: Array[MeshInstance3D] = []
var _next_crumb := 0.0
var _amb: Ambience
var _view: MeshInstance3D
var _drop_mesh: SphereMesh
var _crumb_mesh: SphereMesh
var _drop_mat: StandardMaterial3D
var _col_mesh: CylinderMesh
var _disc_small: CylinderMesh
var _disc_foam: CylinderMesh
const WATER_Y := 0.04


func launch(from: Vector3, velocity_in: Vector3, amb: Ambience = null) -> void:
	_from = from
	_amb = amb
	velocity = velocity_in
	global_position = from
	_view = MeshInstance3D.new()
	_view.mesh = PebbleMesh.mesh()
	_view.material_override = BoyVisual.pebble_mat(false)
	_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_view)
	_ensure_fx()


func _process(delta: float) -> void:
	_alive += delta
	_crumb(delta)
	rotate_x(velocity.length() * delta * 3.0)
	var next := global_position + velocity * delta
	velocity.y -= 9.8 * delta
	if not _sinking and global_position.y > WATER_Y and next.y <= WATER_Y and velocity.y < 0.0:
		var flat := Vector2(velocity.x, velocity.z).length()
		var incidence := absf(velocity.y) / maxf(flat, 0.2)
		if incidence < 0.62 and flat > 2.4 and skips < 12:
			skips += 1
			next.y = WATER_Y + 0.02
			velocity.y = absf(velocity.y) * 0.38 + 0.45
			velocity.x *= 0.90
			velocity.z *= 0.90
			if skips >= 1 and _view != null:
				_view.material_override = BoyVisual.pebble_mat(true)
			_skip_fx(Vector3(next.x, WATER_Y, next.z), false)
		else:
			_sinking = true
			_skip_fx(Vector3(next.x, WATER_Y, next.z), true)
	global_position = next
	var keep: Array[MeshInstance3D] = []
	for drop in _splashes:
		if not is_instance_valid(drop):
			continue
		var life := float(drop.get_meta("life", 0.4)) - delta
		drop.set_meta("life", life)
		var born := float(drop.get_meta("born", 0.4))
		if bool(drop.get_meta("pin", false)):
			var mat := drop.material_override as StandardMaterial3D
			if mat != null and born > 0.0:
				var c := mat.albedo_color
				c.a = clampf(life / born, 0.0, 1.0) * float(drop.get_meta("peak", 0.7))
				mat.albedo_color = c
			if life <= 0.0:
				drop.queue_free()
				continue
			keep.append(drop)
			continue
		var vel: Vector3 = drop.get_meta("vel", Vector3.ZERO)
		vel.y -= 9.8 * delta
		drop.set_meta("vel", vel)
		drop.global_position += vel * delta
		if life <= 0.0 or drop.global_position.y < WATER_Y - 0.02:
			drop.queue_free()
			continue
		keep.append(drop)
	_splashes = keep
	if _alive > 7.0 or global_position.y < -1.2:
		var dist := Vector2(global_position.x - _from.x, global_position.z - _from.z).length()
		emit_signal("settled", skips, dist)
		queue_free()


func _pebble_mat() -> StandardMaterial3D:
	return BoyVisual.pebble_mat()


func _crumb(delta: float) -> void:
	_next_crumb -= delta
	if not _sinking and _alive < 2.0 and _next_crumb <= 0.0:
		_next_crumb = 0.02
		_ensure_fx()
		var bit := MeshInstance3D.new()
		bit.mesh = _crumb_mesh
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.95, 0.94, 0.90, 0.42)
		bit.material_override = mat
		bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bit.top_level = true
		add_child(bit)
		bit.global_position = global_position
		_crumbs.append(bit)
	var keep: Array[MeshInstance3D] = []
	for bit in _crumbs:
		if not is_instance_valid(bit):
			continue
		var mat := bit.material_override as StandardMaterial3D
		if mat != null:
			var c := mat.albedo_color
			c.a = maxf(c.a - delta * 1.15, 0.0)
			mat.albedo_color = c
			bit.scale = bit.scale * (1.0 - delta * 0.6)
			if c.a <= 0.02:
				bit.queue_free()
				continue
		keep.append(bit)
	_crumbs = keep


func _skip_fx(at: Vector3, plunk: bool) -> void:
	if _amb != null:
		_amb.splash()
	var host := get_parent()
	if host != null and host.has_method("add_ripple"):
		host.add_ripple(at)
		# A second ring follows the first so the splash reads as a wave, not a single tick.
		host.add_ripple_aged(at, -0.16)
		if plunk:
			host.add_ripple(at + Vector3(0.05, 0, 0.04))
	_ensure_fx()
	var n := 12
	var parent := host if host != null else self
	for i in n:
		var drop := MeshInstance3D.new()
		drop.mesh = _drop_mesh
		drop.material_override = _drop_mat
		drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ang := TAU * float(i) / float(n)
		var ring := 0.16 if i < 8 else 0.08
		var rise := 1.6 if i < 8 else 2.4
		drop.set_meta("life", 0.55)
		drop.set_meta("vel", Vector3(cos(ang) * ring * 3.2, rise, sin(ang) * ring * 3.2))
		parent.add_child(drop)
		drop.global_position = at + Vector3(cos(ang) * ring, 0.12, sin(ang) * ring)
		_splashes.append(drop)
	_pin_disc(parent, at, 0.08, 0.008, Color(0.02, 0.04, 0.06, 0.7), 0.45)
	if plunk:
		_column(parent, at)
	else:
		_pin_disc(parent, at, 0.26, 0.01, Color(0.97, 0.99, 1.0, 0.62), 1.05)


func _column(parent: Node, at: Vector3) -> void:
	_ensure_fx()
	var col := MeshInstance3D.new()
	col.mesh = _col_mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.97, 0.99, 1.0, 0.85)
	col.material_override = mat
	col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	col.set_meta("life", 0.55)
	col.set_meta("vel", Vector3(0, 0.35, 0))
	parent.add_child(col)
	col.global_position = at + Vector3(0, 0.36, 0)
	_splashes.append(col)


func _ensure_fx() -> void:
	if _drop_mesh != null:
		return
	_drop_mesh = SphereMesh.new()
	_drop_mesh.radius = 0.02
	_drop_mesh.height = 0.04
	_drop_mesh.radial_segments = 6
	_drop_mesh.rings = 3
	_crumb_mesh = SphereMesh.new()
	_crumb_mesh.radius = 0.012
	_crumb_mesh.height = 0.024
	_crumb_mesh.radial_segments = 6
	_crumb_mesh.rings = 3
	_drop_mat = StandardMaterial3D.new()
	_drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_drop_mat.albedo_color = Color(1, 1, 1)
	_col_mesh = CylinderMesh.new()
	_col_mesh.top_radius = 0.015
	_col_mesh.bottom_radius = 0.07
	_col_mesh.height = 0.72
	_col_mesh.radial_segments = 7
	_disc_small = CylinderMesh.new()
	_disc_small.top_radius = 0.08
	_disc_small.bottom_radius = 0.08
	_disc_small.height = 0.008
	_disc_small.radial_segments = 12
	_disc_foam = CylinderMesh.new()
	_disc_foam.top_radius = 0.26
	_disc_foam.bottom_radius = 0.26
	_disc_foam.height = 0.01
	_disc_foam.radial_segments = 12


func _pin_disc(parent: Node, at: Vector3, radius: float, height: float, col: Color, life: float) -> void:
	_ensure_fx()
	var disc := MeshInstance3D.new()
	disc.mesh = _disc_small if radius < 0.15 else _disc_foam
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = col
	disc.material_override = mat
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.set_meta("pin", true)
	disc.set_meta("life", life)
	disc.set_meta("born", life)
	disc.set_meta("peak", col.a)
	parent.add_child(disc)
	disc.global_position = Vector3(at.x, WATER_Y + 0.08, at.z)
	_splashes.append(disc)
