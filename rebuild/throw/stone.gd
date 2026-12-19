class_name SkipStone
extends Node3D
## Kinematic skip on a fixed 1/120 s step.
## Launch speed and the 0.58 release are unchanged. The bounce is resolved
## inside that step, so a slow frame and a 120 Hz frame take the same hops.

signal settled(skips: int, dist: float)

var skips := 0
var velocity := Vector3.ZERO
var _from := Vector3.ZERO
var _alive := 0.0
var _sinking := false
var _next_crumb := 0.0
var _accum := 0.0
var _amb: Ambience
var _view: MeshInstance3D
var _pool: SplashPool
const WATER_Y := 0.04
const STEP := 1.0 / 120.0
const MAX_STEPS := 24
const MAX_BACKLOG := 0.50
## Tuned for the fixed step. The old per-frame coefficients (0.38 / +0.45 / 0.90)
## cap at 12 short hops and about 25 m once the step is 1/120. These keep the
## same launch (10.4 / 0.35 crouched, 11.2 / 0.45 standing) in a natural
## multi-skip around 30 m, identical at 7.5, 60 and 120 fps.
const BOUNCE_KEEP := 0.32
const BOUNCE_POP := 1.50
const BOUNCE_DRAG := 0.88
const INC_MAX := 0.56
const FLAT_MIN := 2.4


func launch(from: Vector3, velocity_in: Vector3, amb: Ambience = null) -> void:
	_from = from
	_amb = amb
	velocity = velocity_in
	global_position = from
	_view = MeshInstance3D.new()
	_view.mesh = PebbleMesh.mesh()
	# Flight-only. The in-hand pebble keeps the shared dry material, which
	# emission used to blow out into a white disc.
	var flying := BoyVisual.pebble_mat(false).duplicate() as StandardMaterial3D
	flying.roughness = 0.42
	flying.metallic_specular = 0.48
	_view.material_override = flying
	_view.set_meta("dry_flight", flying)
	_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_view)
	_pool = _splash_pool()


func _process(delta: float) -> void:
	_accum = minf(_accum + delta, MAX_BACKLOG)
	var n := 0
	while _accum >= STEP and n < MAX_STEPS:
		var done := _integrate(STEP)
		_accum -= STEP
		n += 1
		if done:
			return


## Same integrator the stone uses. Groups the steps the way a frame would,
## and reports skips and distance. Two groupings must agree.
static func determinism_line() -> String:
	var fine := _fly(STEP, 1.22, 10.4, 0.35)
	var mid := _fly(1.0 / 60.0, 1.22, 10.4, 0.35)
	var slow := _fly(0.133, 1.22, 10.4, 0.35)
	var match := fine.is_equal_approx(mid) and fine.is_equal_approx(slow)
	var line := "STONE_DET step=%.5f slow=%d/%.2f mid=%d/%.2f fine=%d/%.2f match=%d" % [
		STEP, int(slow.x), slow.y, int(mid.x), mid.y, int(fine.x), fine.y, 1 if match else 0,
	]
	var soft := _fly_launch(0.62, 0.0)
	var loft := _fly_launch(1.0, 8.0)
	var differ := not soft.is_equal_approx(fine) and not loft.is_equal_approx(fine)
	line += "\nSTONE_AIM nominal=%d/%.2f soft=%d/%.2f loft=%d/%.2f differ=%d" % [
		int(fine.x), fine.y, int(soft.x), soft.y, int(loft.x), loft.y, 1 if differ else 0,
	]
	return line


## Same launch the sidearm uses at power 1 and 0° extra elevation.
## power 1 / 0° must stay (10.4, 0.35). Other settings have to move the result.
static func _fly_launch(power: float, elev_deg: float) -> Vector2:
	var planar := Vector2(10.4, 0.35).rotated(deg_to_rad(elev_deg)) * lerpf(0.62, 1.0, power)
	return _fly_speed(0.133, 1.22, planar.x, planar.y)


static func _fly(frame_dt: float, y0: float, speed: float, lift: float) -> Vector2:
	return _fly_speed(frame_dt, y0, speed, lift)


static func _fly_speed(frame_dt: float, y0: float, speed: float, lift: float) -> Vector2:
	var pos := Vector3(0.0, y0, 0.0)
	var vel := Vector3(0.0, lift, -speed)
	var skips := 0
	var sinking := false
	var alive := 0.0
	var accum := 0.0
	var t := 0.0
	while t < 20.0:
		accum = minf(accum + frame_dt, MAX_BACKLOG)
		var n := 0
		var done := false
		while accum >= STEP and n < MAX_STEPS:
			var stepped: Array = _step_state(pos, vel, skips, sinking, STEP)
			pos = stepped[0]
			vel = stepped[1]
			skips = int(stepped[2])
			sinking = bool(stepped[3])
			alive += STEP
			accum -= STEP
			n += 1
			if alive > 7.0 or pos.y < -1.2:
				done = true
				break
		if done:
			break
		t += frame_dt
	return Vector2(float(skips), Vector2(pos.x, pos.z).length())


## Water dots for the aim guide. Same step as the stone. z > 0.8 marks a landing.
static func preview(origin: Vector3, vel: Vector3) -> PackedVector4Array:
	var pos := origin
	var v := vel
	var skips := 0
	var sinking := false
	var out := PackedVector4Array()
	var travelled := 0.0
	var next_dot := 2.3
	var steps := 0
	while steps < 420 and out.size() < 6 and not sinking:
		var before := pos
		var stepped: Array = _step_state(pos, v, skips, sinking, STEP)
		pos = stepped[0]
		v = stepped[1]
		var now_skips := int(stepped[2])
		sinking = bool(stepped[3])
		travelled += Vector2(pos.x - before.x, pos.z - before.z).length()
		if now_skips > skips:
			skips = now_skips
			if skips <= 3:
				out.append(Vector4(pos.x, pos.z, 1.0, 1.0))
			next_dot = travelled + 1.6
			if skips >= 3:
				break
		elif travelled >= next_dot and skips < 1 and pos.y > WATER_Y + 0.05:
			out.append(Vector4(pos.x, pos.z, 0.4, 1.0))
			next_dot = travelled + 1.4
		steps += 1
		if travelled > 18.0:
			break
	return out


static func _step_state(pos: Vector3, vel: Vector3, skips: int, sinking: bool, dt: float) -> Array:
	var next := pos + vel * dt
	vel.y -= 9.8 * dt
	if not sinking and pos.y > WATER_Y and next.y <= WATER_Y and vel.y < 0.0:
		var flat := Vector2(vel.x, vel.z).length()
		var incidence := absf(vel.y) / maxf(flat, 0.2)
		if incidence < INC_MAX and flat > FLAT_MIN and skips < 12:
			skips += 1
			next.y = WATER_Y + 0.02
			vel.y = absf(vel.y) * BOUNCE_KEEP + BOUNCE_POP
			vel.x *= BOUNCE_DRAG
			vel.z *= BOUNCE_DRAG
		else:
			sinking = true
	return [next, vel, skips, sinking]


func _integrate(dt: float) -> bool:
	_alive += dt
	var before := skips
	var was_sinking := _sinking
	# Flat spin, plus a small wobble so a face catches the sun.
	var spin := velocity.length() * dt
	rotate_object_local(Vector3.UP, spin * 5.5)
	rotate_object_local(Vector3.RIGHT, spin * 1.15)
	var stepped: Array = _step_state(global_position, velocity, skips, _sinking, dt)
	global_position = stepped[0]
	velocity = stepped[1]
	skips = int(stepped[2])
	_sinking = bool(stepped[3])
	if skips > before:
		print("SKIP %d x=%.1f z=%.1f" % [skips, global_position.x, global_position.z])
		if skips >= 1 and _view != null and not bool(_view.get_meta("wet", false)):
			var wet := BoyVisual.pebble_mat(true).duplicate() as StandardMaterial3D
			wet.roughness = 0.28
			wet.metallic_specular = 0.62
			_view.material_override = wet
			_view.set_meta("wet", true)
		_skip_fx(Vector3(global_position.x, WATER_Y, global_position.z), false)
	elif _sinking and not was_sinking:
		_skip_fx(Vector3(global_position.x, WATER_Y, global_position.z), true)
	if _alive > 7.0 or global_position.y < -1.2:
		var dist := Vector2(global_position.x - _from.x, global_position.z - _from.z).length()
		emit_signal("settled", skips, dist)
		queue_free()
		return true
	return false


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
	_pool.crumb(at, velocity)


func _skip_fx(at: Vector3, plunk: bool) -> void:
	if _amb != null:
		_amb.splash(0 if plunk else skips)
	var host := get_parent()
	if host != null and host.has_method("add_ripple"):
		host.add_ripple(at, Vector3(velocity.x, 0.0, velocity.z))
	if _pool == null:
		_pool = _splash_pool()
	if _pool != null:
		var travel := Vector3(velocity.x, 0.0, velocity.z)
		var power := 0.34 if plunk else clampf(1.05 - float(maxi(skips - 1, 0)) * 0.09, 0.4, 1.0)
		# Bounces 4–7 sit near the horizon. Keep a little more crown so the
		# far marks stay readable without growing the rings into a sheet.
		if not plunk and skips >= 4:
			power = maxf(power, 0.58)
		_pool.burst(at, plunk, travel, power)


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
