class_name CameraRig
extends Node3D
## Spring arm. Large blockers pull the camera in. Nothing is cut to see the boy.

var player: PlayerBody
var pivot_y := 0.62
var dist := Constants.CAM_DIST
var pitch := Constants.CAM_PITCH
var yaw := PI
var framing := ""
var follow := true
var looking := false
var hold_pitch := false
var cam: Camera3D
var _was_looking := false
var _drag_ms := 0
var _ahead_for := 0.0
var tight := false
var aim_yaw := 0.0
var _swing_on := false
var _swing_from := 0.0
var _swing_to := 0.0
var _swing_dist_from := 6.0
var _swing_t := 1.0
var _swung_flip := false
var _near_sphere: SphereShape3D
var _near_query: PhysicsShapeQueryParameters3D
var _throw_noted := false
var _throw_w := 0.0
var release_kick := 0.0
var _still := 0.0
var _ray: PhysicsRayQueryParameters3D
var _point: PhysicsPointQueryParameters3D


func _ready() -> void:
	# The eye is placed every render frame from the interpolated body.
	# An interpolated Camera3D warns if that write happens outside the physics
	# tick, and interpolating it again would smooth the camera twice.
	# The documented path is to turn interpolation off on this camera and
	# drive it from the body's already-interpolated transform.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam = Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.fov = 48.0
	cam.near = 0.12
	add_child(cam)


func note_drag() -> void:
	_drag_ms = Time.get_ticks_msec()
	looking = true
	_ahead_for = 0.0


func _process(delta: float) -> void:
	if player == null:
		return
	# A drag that stopped without a touch-end is a release. Otherwise the
	# orbit sticks and the next walk runs off the boards.
	if looking and _drag_ms > 0 and Time.get_ticks_msec() - _drag_ms > 380:
		looking = false
	if _was_looking and not looking:
		# Long enough that the orbit frame, taken after the finger lifts, already shows the path.
		_ahead_for = 4.2
	_was_looking = looking
	if looking:
		_ahead_for = 0.0
		_still = 0.0
	var want := Constants.CAM_DIST
	var ahead := _ahead_for > 0.0 and not looking and framing == ""
	if ahead:
		_ahead_for = maxf(_ahead_for - delta, 0.0)
	if framing == "front":
		want = 4.6
		yaw = lerp_angle(yaw, player.face_yaw + PI, 1.0 - exp(-delta * 5.0))
	elif framing == "side":
		# Front-right three-quarter. Wide enough for the backswing and both feet.
		# The throw blend must not keep looking out to sea or the boy leaves the frame.
		want = 4.2
		# Front-right three-quarter, so a backswing reads in profile instead of pointing at the lens.
		yaw = lerp_angle(yaw, player.face_yaw + 2.15, 1.0 - exp(-delta * 8.0))
		_throw_w = 0.0
	elif _sea_eye():
		# Slight three-quarter from the open side of the tee. The lantern sits
		# on +X, so the eye stays on -X and does not look through it.
		want = 5.05
		yaw = lerp_angle(yaw, player.face_yaw - 0.36, 1.0 - exp(-delta * 3.4))
	elif framing == "seat" or framing == "lie":
		# Open side of the bench, never through the backrest. 3–4 m, 35° down.
		var goal := 4.0 if framing == "lie" else (2.5 if tight else 3.6)
		if _swing_on:
			_swing_t = minf(_swing_t + delta / 0.7, 1.0)
			var e := _swing_t * _swing_t * (3.0 - 2.0 * _swing_t)
			yaw = lerp_angle(_swing_from, _swing_to, e)
			want = lerpf(_swing_dist_from, goal, e)
			if _swing_t >= 1.0:
				_swing_on = false
				print("CAM_FRONT")
		else:
			want = goal
			yaw = aim_yaw
	elif ahead:
		_still = 0.0
		yaw = lerp_angle(yaw, _ahead_yaw(), 1.0 - exp(-delta * 3.6))
	elif follow and not looking and not _sea_eye():
		# Walking, and the coast after the finger lifts, stay behind him.
		# The sea frame is not allowed to keep owning the yaw once he moves.
		var moving := player.speed > 0.18 or player.stick.length() > 0.12
		if moving:
			_still = 0.0
			var err := absf(angle_difference(yaw, player.face_yaw))
			var rate := lerpf(6.0, 10.0, clampf(err / 1.1, 0.0, 1.0))
			yaw = lerp_angle(yaw, player.face_yaw, 1.0 - exp(-delta * rate))
		elif framing == "" and not ahead:
			_still += delta
			if _still > 0.28:
				var settle := clampf((_still - 0.28) / 0.40, 0.0, 1.0)
				var ease := settle * settle * (3.0 - 2.0 * settle)
				var rate := lerpf(1.1, 2.6, ease)
				yaw = lerp_angle(yaw, player.face_yaw, 1.0 - exp(-delta * rate))
	# While a finger is orbiting, the drag owns the pitch. Easing back to 35
	# in the same frame eats the drag.
	var sea_eye := _sea_eye()
	if not looking:
		var pitch_goal := deg_to_rad(40.0) if hold_pitch else Constants.CAM_PITCH
		if framing == "side":
			pitch_goal = deg_to_rad(16.0)
		elif sea_eye:
			# Behind the boy, nearly level. Walking stays inside 30–40°.
			pitch_goal = deg_to_rad(8.0)
		pitch = lerpf(pitch, pitch_goal, 1.0 - exp(-delta * 2.8))
	if framing == "side":
		pitch = clampf(pitch, deg_to_rad(12.0), deg_to_rad(22.0))
	elif sea_eye:
		pitch = clampf(pitch, deg_to_rad(5.0), deg_to_rad(12.0))
	else:
		pitch = clampf(pitch, deg_to_rad(30.0), deg_to_rad(40.0))
	var fov_goal := 56.0 if sea_eye else (52.0 if framing == "side" else 48.0)
	cam.fov = lerpf(cam.fov, fov_goal, 1.0 - exp(-delta * 5.0))
	var chest := _chest()
	var arm := _arm_dir()
	var rest_view := framing == "seat" or framing == "lie"
	var desired := chest + arm * want
	var want_dist := want
	if not rest_view:
		var cleared := _clear(chest, desired)
		want_dist = maxf(chest.distance_to(cleared), Constants.CAM_MIN_DIST)
	var tau := 0.18 if want_dist < dist - 0.05 else 0.30
	dist = lerpf(dist, want_dist, 1.0 - exp(-delta / tau))
	if not rest_view:
		dist = maxf(dist, Constants.CAM_MIN_DIST)
	var pos := chest + arm * dist
	var space := get_world_3d().direct_space_state
	if space != null:
		var floor_hit := _cast(space, pos + Vector3(0, 4, 0), pos + Vector3(0, -8, 0), Constants.LAYER_GROUND)
		if floor_hit.has("position"):
			var floor_y := float(floor_hit.position.y)
			pos.y = maxf(pos.y, floor_y + 0.55)
	if ahead:
		pos = _frame_path(chest, pos)
	var look := chest
	if framing == "side":
		# Aim at the hips so the deck and both sandals stay in the still.
		look.y -= 0.28
	if ahead:
		look = _path_look(chest)
	elif framing == "lie":
		look = _lie_look(chest)
	elif framing == "seat":
		look = chest + Vector3(0, 0.22 if tight else 0.08, 0)
	if rest_view:
		# Stay on the open side. A blocker pushes the camera out, not back through the seat.
		pos = _keep_clear(chest, pos)
	else:
		pos = _off_prop(chest, pos)
		pos = _keep_clear(chest, pos)
		pos = _outside_boy(chest, pos)
	if not rest_view:
		pos = _outside_boy(chest, pos)
	if pos.y < 1.22:
		pos.y = 1.22
	# Ease into the throw frame and hold it until the caller clears framing,
	# which stays up through the skips. Then ease back to the follow pose.
	var throw_goal := 1.0 if _sea_eye() else 0.0
	var leaving := throw_goal < 0.5 and (player.stick.length() > 0.12 or player.speed > 0.25)
	var blend := 8.0 if leaving else (5.2 if throw_goal > 0.5 else 2.4)
	_throw_w = lerpf(_throw_w, throw_goal, 1.0 - exp(-delta * blend))
	if _throw_w > 0.001:
		var hero: Array = _throw_frame(_chest())
		var tpos := hero[0] as Vector3
		var tlook := hero[1] as Vector3
		pos = pos.lerp(tpos, _throw_w)
		look = look.lerp(tlook, _throw_w)
		look = _clamp_view_pitch(pos, look)
		if release_kick > 0.001:
			# A short follow-through along the throw, then back. Pitch stays clamped.
			release_kick = maxf(0.0, release_kick - delta * 3.6)
			var kick_fwd := Vector3(-sin(player.face_yaw), 0.0, -cos(player.face_yaw))
			var k := release_kick * release_kick
			pos += kick_fwd * (0.10 * k)
			look += kick_fwd * (0.14 * k)
			look = _clamp_view_pitch(pos, look)
		if _sea_eye() and not _throw_noted and _throw_w > 0.92:
			var flat := Vector3(look.x - pos.x, 0.0, look.z - pos.z)
			var view_pitch := atan2(pos.y - look.y, maxf(flat.length(), 0.01))
			var vp := get_viewport().get_visible_rect().size
			var screen := cam.unproject_position(chest)
			var xfrac := screen.x / maxf(vp.x, 1.0)
			var yfrac := screen.y / maxf(vp.y, 1.0)
			print("THROW_PITCH deg=%.1f dist=%.2f xfrac=%.2f yfrac=%.2f cam=%.2f %.2f %.2f" % [rad_to_deg(view_pitch), pos.distance_to(chest), xfrac, yfrac, pos.x, pos.y, pos.z])
			_throw_noted = true
	else:
		_throw_noted = false
	# The Camera3D stays at the rig origin. A leftover local offset is how the
	# eye ended up inside the hat.
	cam.position = Vector3.ZERO
	cam.rotation = Vector3.ZERO
	global_position = pos
	look_at(look, Vector3.UP)
	player.cam_basis = global_transform.basis
	# Hold the stick's world direction for the whole gesture.
	if player.stick.length() < 0.12 or player.move_basis.x.length_squared() < 0.5:
		player.move_basis = global_transform.basis


func note_release() -> void:
	release_kick = 1.0


func _sea_eye() -> bool:
	return framing == "throw" or framing == "aim"


func _throw_frame(chest: Vector3) -> Array:
	# Rear-right 3/4, over the throwing shoulder. Close enough that the sidearm
	# reads, and offset so the boy sits left of centre with the skip lane open
	# ahead of his right hand, clear of the right-hand rail.
	var fwd := Vector3(-sin(player.face_yaw), 0.0, -cos(player.face_yaw))
	# Character right. Facing -Z, that is -X, the throwing side.
	var right := Vector3(fwd.z, 0.0, -fwd.x)
	var ang := deg_to_rad(34.0)
	var dist := 3.05
	var back := -fwd * cos(ang) + right * sin(ang)
	var pos := chest + back * dist + Vector3(0.0, 0.55, 0.0)
	# Look just past the boy, a little to his throwing side, so he sits left of
	# centre and the skip lane stays in the frame. A far look point slides him
	# out of the narrow portrait view.
	var look := chest + fwd * 1.35 - right * 1.15 + Vector3(0.0, -0.22, 0.0)
	look = _clamp_view_pitch(pos, look)
	return [pos, look]


func _clamp_view_pitch(pos: Vector3, look: Vector3) -> Vector3:
	var flat := Vector3(look.x - pos.x, 0.0, look.z - pos.z)
	var span := maxf(flat.length(), 0.01)
	var vp := atan2(pos.y - look.y, span)
	var lo := deg_to_rad(5.0) if _sea_eye() else deg_to_rad(31.0)
	var hi := deg_to_rad(12.0) if _sea_eye() else deg_to_rad(39.0)
	if vp < lo:
		look.y -= (tan(lo) - tan(vp)) * span
	elif vp > hi:
		look.y += (tan(vp) - tan(hi)) * span
	return look


func _chest() -> Vector3:
	var p := player.global_position
	if player.is_physics_interpolated():
		p = player.get_global_transform_interpolated().origin
	return p + Vector3(0, pivot_y, 0)


func _on_path() -> bool:
	var ends := IslandData.dock_ends()
	var p := player.global_position
	return absf(p.x) < 4.2 and p.z > ends.y - 1.2 and p.z < ends.x + 12.0


func _ahead_yaw() -> float:
	# On the dock the way ahead is inland (+Z). Camera sits on the sea side of the boy.
	if _on_path():
		return PI
	return player.face_yaw


func _frame_path(chest: Vector3, pos: Vector3) -> Vector3:
	if not _on_path():
		return pos
	# Stand off toward the side he is already on, so the planks ahead
	# sit in the middle instead of the water beside the lip.
	var side := clampf(player.global_position.x, -1.5, 1.5)
	pos.x += side * 0.85
	return pos


func _path_look(chest: Vector3) -> Vector3:
	if not _on_path():
		return chest
	var p := player.global_position
	return Vector3(lerpf(chest.x, 0.0, 0.7), chest.y, p.z + 2.2)


func start_swing(target_yaw: float) -> void:
	aim_yaw = target_yaw
	_swing_from = yaw
	_swing_to = target_yaw
	_swing_dist_from = dist
	_swing_t = 0.0
	_swing_on = true
	_swung_flip = false
	print("CAM_SWING")


func _bench_between(pos: Vector3, chest: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	if space == null:
		return false
	var hit := _cast(space, pos, chest, Constants.LAYER_BLOCK | Constants.LAYER_PROP)
	return hit.has("collider")


func _keep_clear(chest: Vector3, pos: Vector3) -> Vector3:
	# Nothing but the ground and the boy may sit inside 1.2 m of the lens.
	if pos.y < 1.22:
		pos.y = 1.22
	var space := get_world_3d().direct_space_state
	if space == null:
		return pos
	if _point == null:
		_point = PhysicsPointQueryParameters3D.new()
		_point.collision_mask = Constants.LAYER_BLOCK | Constants.LAYER_PROP
	_point.position = pos
	if player != null:
		_point.exclude = [player.get_rid()]
	if not space.intersect_point(_point, 1).is_empty():
		var back := pos - chest
		if back.length_squared() < 0.04:
			back = Vector3(sin(yaw), 0.4, cos(yaw))
		pos = chest + back.normalized() * (back.length() + 1.6)
		pos.y = maxf(pos.y, 1.22)
	for _step in 4:
		var moved := false
		var origin := pos
		var dirs: Array[Vector3] = [chest - origin, Vector3.DOWN, Vector3.UP]
		for i in 8:
			var a := TAU * float(i) / 8.0
			dirs.append(Vector3(cos(a), -0.25, sin(a)))
		for d in dirs:
			if d.length_squared() < 1e-6:
				continue
			var hit := _cast(space, origin, origin + d.normalized() * 1.2, Constants.LAYER_BLOCK | Constants.LAYER_PROP)
			if not hit.has("position"):
				continue
			var at: Vector3 = hit.position
			var gap := origin.distance_to(at)
			if gap >= 1.15:
				continue
			var n: Vector3 = hit.normal
			if n.length_squared() < 1e-6:
				n = -d.normalized()
			pos = at + n.normalized() * 1.25
			moved = true
			break
		if pos.y < 1.22:
			pos.y = 1.22
		if not moved:
			break
	# The audit is a 1.2 m sphere. Rays along eight headings can miss a capsule it still overlaps.
	if _near_sphere == null:
		_near_sphere = SphereShape3D.new()
		_near_sphere.radius = 1.2
		_near_query = PhysicsShapeQueryParameters3D.new()
		_near_query.shape = _near_sphere
		_near_query.collision_mask = Constants.LAYER_BLOCK | Constants.LAYER_PROP
	if player != null:
		_near_query.exclude = [player.get_rid()]
	for _i in 3:
		_near_query.transform = Transform3D(Basis(), pos)
		if space.intersect_shape(_near_query, 1).is_empty():
			break
		var toward := chest - pos
		if toward.length_squared() < 0.04:
			break
		pos += toward.normalized() * 0.6
		pos.y = maxf(pos.y, 1.22)
	return pos


func _outside_boy(chest: Vector3, pos: Vector3) -> Vector3:
	var away := pos - chest
	if away.length() < Constants.CAM_MIN_DIST:
		if away.length_squared() < 1e-6:
			away = _arm_dir()
		pos = chest + away.normalized() * Constants.CAM_MIN_DIST
	# Hat and shoulders. The portrait field crops the head if the eye is this close.
	var head := chest + Vector3(0, 0.42, 0)
	var from_head := pos - head
	var keep := 1.55
	if from_head.length() < keep:
		if from_head.length_squared() < 1e-6:
			from_head = _arm_dir()
		pos = head + from_head.normalized() * keep
	away = pos - chest
	if away.length() < Constants.CAM_MIN_DIST:
		if away.length_squared() < 1e-6:
			away = _arm_dir()
		pos = chest + away.normalized() * Constants.CAM_MIN_DIST
	return pos


func _cast(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3, mask: int) -> Dictionary:
	if _ray == null:
		_ray = PhysicsRayQueryParameters3D.new()
		_ray.collide_with_areas = false
		_ray.collide_with_bodies = true
	_ray.from = a
	_ray.to = b
	_ray.collision_mask = mask
	if player != null:
		_ray.exclude = [player.get_rid()]
	else:
		_ray.exclude = []
	return space.intersect_ray(_ray)


func _arm_dir() -> Vector3:
	var flat := Vector3(sin(yaw), 0, cos(yaw))
	return (flat * cos(pitch) + Vector3.UP * sin(pitch)).normalized()


func _clear(chest: Vector3, desired: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	if space == null:
		return desired
	var hit := _cast(space, chest, desired, Constants.LAYER_GROUND | Constants.LAYER_BLOCK | Constants.LAYER_PROP)
	if not hit.has("position"):
		return desired
	var n := hit.normal as Vector3
	if n.y > 0.65:
		return desired
	var pos: Vector3 = hit.position + n * 0.85
	return pos


func _off_prop(chest: Vector3, pos: Vector3) -> Vector3:
	# Sitting inside a trunk lets the near plane cut it into floating segments.
	var space := get_world_3d().direct_space_state
	if space == null:
		return pos
	var hit := _cast(space, pos, chest, Constants.LAYER_BLOCK | Constants.LAYER_PROP)
	if not hit.has("position"):
		return pos
	var at: Vector3 = hit.position
	if pos.distance_to(at) > 0.75:
		return pos
	var n := hit.normal as Vector3
	if n.length_squared() < 1e-6:
		n = (pos - chest).normalized()
	return at + n.normalized() * 0.9


func _lie_yaw() -> float:
	var along := _body_along()
	if along.length_squared() < 0.04:
		return player.face_yaw + PI * 0.5
	# Camera sits to the side of the body, on the +Z side of that axis.
	var side := Vector3(-along.z, 0, along.x).normalized()
	if side.z < 0.0:
		side = -side
	return atan2(side.x, side.z)


func _lie_look(chest: Vector3) -> Vector3:
	var ends := _body_ends()
	if ends.is_empty():
		return chest
	return ((ends[0] + ends[1]) * 0.5) + Vector3(0, 0.28, 0)


func _body_along() -> Vector3:
	var ends := _body_ends()
	if ends.size() < 2:
		return Vector3.ZERO
	var flat: Vector3 = ends[1] - ends[0]
	flat.y = 0.0
	return flat


func _body_ends() -> Array[Vector3]:
	if player.boy == null or player.boy.skel == null:
		return []
	var skel: Skeleton3D = player.boy.skel
	var head := skel.find_bone("mixamorig_Head")
	var foot := skel.find_bone("mixamorig_LeftFoot")
	if head < 0 or foot < 0:
		return []
	var h: Vector3 = (skel.global_transform * skel.get_bone_global_pose(head)).origin
	var f: Vector3 = (skel.global_transform * skel.get_bone_global_pose(foot)).origin
	return [h, f]
