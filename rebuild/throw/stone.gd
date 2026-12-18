class_name SkipStone
extends Node3D
## Kinematic skip. Shallow hits bounce; a steep or slow hit sinks.

signal settled(skips: int, dist: float)

var skips := 0
var velocity := Vector3.ZERO
var _from := Vector3.ZERO
var _alive := 0.0
var _sinking := false
var _next_crumb := 0.0
var _amb: Ambience
var _view: MeshInstance3D
var _pool: SplashPool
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
	_pool = _splash_pool()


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
			print("SKIP %d" % skips)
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
	if _alive > 7.0 or global_position.y < -1.2:
		var dist := Vector2(global_position.x - _from.x, global_position.z - _from.z).length()
		emit_signal("settled", skips, dist)
		queue_free()


func _pebble_mat() -> StandardMaterial3D:
	return BoyVisual.pebble_mat()


func _crumb(delta: float) -> void:
	_next_crumb -= delta
	if _pool == null or _sinking or _alive >= 2.0 or _next_crumb > 0.0:
		return
	_next_crumb = 0.02
	var at := global_position
	if at.y < 0.4:
		at.y = WATER_Y
	_pool.crumb(at)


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
	if _pool == null:
		_pool = _splash_pool()
	if _pool != null:
		_pool.burst(at, plunk)


func _splash_pool() -> SplashPool:
	var host := get_parent()
	if host == null:
		return null
	var pool := host.get_node_or_null("SplashPool") as SplashPool
	if pool == null:
		pool = SplashPool.new()
		pool.name = "SplashPool"
		host.add_child(pool)
	return pool
