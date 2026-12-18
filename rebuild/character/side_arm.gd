class_name SideArm
extends SkeletonModifier3D
## Side-arm skip throw on the approved skeleton.
## The library's pitch_baseball clip is an overhand pitch, so it is not used.

signal released(origin: Vector3, velocity: Vector3)
signal finished

var playing := false
var armed := false
var crouch := false
var hold := false
var phase := 0.0
var look_on := false
var look_point := Vector3.ZERO
## Extra elevation in radians and a 0..1 power scale. Defaults reproduce 10.4/0.35 and 11.2/0.45.
var aim_elev := 0.0
var aim_power := 1.0
var _fired := false
var _wind_noted := false
var _pebble_noted := false
var _bal_phase := -1.0
var _bi: Array[int] = []
var _head := -2
var _shoulder := -2


func start(is_crouch: bool) -> void:
	crouch = is_crouch
	playing = true
	phase = 0.0
	_fired = false
	_wind_noted = false
	_pebble_noted = false


func _process_modification_with_delta(delta: float) -> void:
	var skel := get_skeleton()
	if skel == null:
		return
	if not playing and not armed:
		_set_nudge(skel, Vector3.ZERO, Vector3.ZERO)
		return
	if delta <= 0.0:
		delta = 1.0 / 60.0
	_bind(skel)
	if _bi[0] < 0:
		playing = false
		return
	if armed and not playing:
		phase = 0.0
	elif playing and not hold:
		# A hitch must not skip the windup. 60 fps and 30 fps are under this cap.
		phase += minf(delta, 1.0 / 30.0)
	if not _wind_noted and phase >= 0.34 and phase < 0.52:
		_wind_noted = true
		print("ARM_WIND phase=%.2f" % phase)
	var dur := 1.15
	var u := clampf(phase / dur, 0.0, 1.0)
	# 0 coil, 1 deep load, then the whip and the follow-through.
	var s := clampf((phase - 0.02) / 0.95, 0.0, 1.0)
	# Mixamo's face is +Z. The model node is turned 180°, so that face lies on
	# the player's forward: yaw 0 looks down world −Z, out to sea. −basis.z is
	# the back of the head. v51 released along it, so the stone went inland
	# up the pier (tee z=-27.5, first contact z=-21) and the open sea stayed dry.
	var fwd := skel.global_transform.basis.z
	fwd.y = 0.0
	fwd = Vector3(0, 0, -1) if fwd.length_squared() < 1e-6 else fwd.normalized()
	# Character right, so the sidearm stays on the throwing arm as the aim turns to sea.
	var right := -skel.global_transform.basis.x
	right.y = 0.0
	right = Vector3(1, 0, 0) if right.length_squared() < 1e-6 else right.normalized()
	var drive := smoothstep(0.34, 0.62, s)
	# Hips ~26°, upper spine ~23°, chest ~7°. Total stays under 60°.
	var hip_yaw := lerpf(0.46, 0.16, smoothstep(0.32, 0.72, s))
	var spine_yaw := lerpf(0.40, 0.08, smoothstep(0.30, 0.70, s))
	var chest_yaw := lerpf(0.12, 0.0, smoothstep(0.28, 0.62, s))
	if _bi[6] >= 0:
		var hp := skel.get_bone_pose(_bi[6])
		# Athletic knees. Crouch is a deeper lunge, not a folded squat.
		var drop_m := lerpf(0.06, 0.04, drive)
		if crouch:
			# Deep lunge. 0.22 put the back knee on the deck.
			drop_m = lerpf(0.16, 0.12, drive)
		hp.origin.y -= drop_m / Constants.MODEL_SCALE
		hp.basis = hp.basis * Basis(Vector3.UP, hip_yaw)
		skel.set_bone_pose(_bi[6], hp)
		var spine := _bone(skel, ["mixamorig_Spine", "mixamorig:Spine"])
		if spine >= 0:
			var sp := skel.get_bone_pose(spine)
			# A small sideways lean toward the water, not a bow over the knees.
			var lean := 0.08 if crouch else 0.05
			sp.basis = sp.basis * Basis(Vector3.UP, spine_yaw) * Basis(Vector3.FORWARD, lean)
			skel.set_bone_pose(spine, sp)
		var spine2 := _bone(skel, ["mixamorig_Spine2", "mixamorig:Spine2"])
		if spine2 >= 0:
			var s2 := skel.get_bone_pose(spine2)
			s2.basis = s2.basis * Basis(Vector3.UP, chest_yaw)
			skel.set_bone_pose(spine2, s2)
		if _shoulder < -1:
			_shoulder = _bone(skel, ["mixamorig_RightShoulder", "mixamorig:RightShoulder"])
		if _shoulder >= 0:
			var sh := skel.get_bone_pose(_shoulder)
			# Lift the throwing shoulder so a sidearm hand can sit at the hip
			# instead of folding up under the chin.
			sh.origin.y += 0.07
			sh.basis = sh.basis * Basis(Vector3.UP, lerpf(-0.12, 0.18, drive)) * Basis(Vector3.FORWARD, lerpf(0.08, -0.16, drive))
			skel.set_bone_pose(_shoulder, sh)
		skel.force_update_all_bone_transforms()
	# Left foot toward the sea, right foot back as the push-off leg.
	var front := lerpf(0.22, 0.24, drive)
	var back := lerpf(-0.18, -0.05, smoothstep(0.55, 0.9, s))
	if crouch:
		front = lerpf(0.24, 0.26, drive)
		back = lerpf(-0.20, -0.06, smoothstep(0.55, 0.9, s))
	_set_nudge(skel, fwd * front - right * 0.05, fwd * back + right * 0.07)
	var shoulder := _world(skel, _bi[0])
	var deck_y := skel.global_position.y
	# The whip used to reach 0.40 m forward and the wrist rode up to the shoulder:
	# crouch release landed at 0.61 m above the deck, stand at 0.74 m.
	# Bands are 0.46–0.56 m crouched and 0.62–0.72 m standing. A shorter reach
	# keeps the elbow bent so the wrist can sit in the band instead of locking straight.
	var arm_y := deck_y + (0.40 if crouch else 0.61)
	var rest := Vector3(shoulder.x, arm_y, shoulder.z) - fwd * 0.04 + right * 0.16
	var cocked := Vector3(shoulder.x, arm_y, shoulder.z) - fwd * 0.14 + right * 0.26
	var whip_pt := Vector3(shoulder.x, arm_y, shoulder.z) + fwd * 0.26 + right * 0.05
	var across := Vector3(shoulder.x, arm_y, shoulder.z) + fwd * 0.12 - right * 0.26
	var hand := rest.lerp(cocked, smoothstep(0.0, 0.36, s))
	if s >= 0.36:
		hand = cocked.lerp(whip_pt, smoothstep(0.36, 0.58, s))
	if s >= 0.58:
		hand = whip_pt.lerp(across, smoothstep(0.58, 0.9, s))
	# Elbow stays down and out in the windup so the hand does not flip up to the chin.
	# On the whip it leads forward. Follow-through crosses the chest.
	var pole := right * 0.85 + fwd * 0.15 - Vector3.UP * 0.45
	if s >= 0.40:
		pole = fwd * 1.05 + right * 0.2 + Vector3.UP * 0.02
	if s >= 0.58:
		pole = fwd * 0.25 - right * 0.95 + Vector3.UP * 0.02
	_solve(skel, _bi[0], _bi[1], _bi[2], hand, pole)
	# Horizontal pronation. A downward wrist kink reads as a broken hand.
	var snap := smoothstep(0.46, 0.64, s) * (1.0 - smoothstep(0.78, 0.96, s))
	if _bi[2] >= 0 and snap > 0.01:
		var hb := skel.get_bone_pose(_bi[2])
		hb.basis = hb.basis * Basis(Vector3.UP, snap * 0.55)
		skel.set_bone_pose(_bi[2], hb)
	if _head < -1:
		_head = _bone(skel, ["mixamorig_Head", "mixamorig:Head"])
	if _head >= 0:
		var hd := skel.get_bone_pose(_head)
		var face_back := -(hip_yaw + spine_yaw + chest_yaw) * 0.75
		hd.basis = hd.basis * Basis(Vector3.UP, face_back)
		skel.set_bone_pose(_head, hd)
	# Fingers open first. The stone leaves a moment later, still inside the wrist snap.
	if s < 0.46:
		# A pinch, not a fist, so the flat stone stays visible in the palm.
		_curl_fingers(skel, 0.38)
	else:
		_curl_fingers(skel, clampf(1.0 - (s - 0.46) / 0.14, 0.0, 1.0))
	# Balance arm. The hand stays out to his left, off the neck. An upward
	# pole cocked the elbow into a wing. Down and out hangs a relaxed curve.
	# The spine coil and the throwing arm are unchanged.
	var lsh := _world(skel, _bi[3])
	var aim := lsh - right * 0.32 + fwd * 0.05 - Vector3.UP * 0.04
	if s > 0.55:
		aim = lsh - right * 0.28 + fwd * 0.03 - Vector3.UP * 0.06
	var lpole := -right * 0.90 - Vector3.UP * 0.85
	_solve(skel, _bi[3], _bi[4], _bi[5], aim, lpole)
	if phase >= 0.03 and phase < 0.09 and (_bal_phase < 0.03 or _bal_phase >= 0.09) and _bi[4] >= 0 and _bi[5] >= 0:
		var elb := _world(skel, _bi[4])
		var hnd := _world(skel, _bi[5])
		print("BALANCE %s sh=%.2f %.2f %.2f elb=%.2f %.2f %.2f hand=%.2f %.2f %.2f dy=%.2f" % [
			"crouch" if crouch else "stand",
			lsh.x, lsh.y, lsh.z, elb.x, elb.y, elb.z, hnd.x, hnd.y, hnd.z, elb.y - lsh.y,
		])
	_bal_phase = phase
	# Eyes stay on the water ahead, including through the coil.
	var gaze := skel.global_position + fwd * 8.0 + Vector3(0, 0.35, 0)
	if look_on:
		gaze = look_point
	_track_head(skel, clampf(0.25 + s, 0.0, 1.0), gaze)
	var held := skel.get_node_or_null("HeldPebble") as MeshInstance3D
	if held != null and phase < 0.58:
		place_pebble(skel, held)
	if playing and not hold and not _fired and phase >= 0.58:
		_fired = true
		var origin := _world(skel, _bi[2])
		var grip := skel.get_node_or_null("PebbleGrip")
		if grip != null:
			origin = grip.global_position
		var base_s := 10.4 if crouch else 11.2
		var base_l := 0.35 if crouch else 0.45
		var scale := lerpf(0.62, 1.0, clampf(aim_power, 0.0, 1.0))
		var planar := Vector2(base_s, base_l).rotated(aim_elev) * scale
		var vel := fwd * planar.x + Vector3.UP * planar.y
		print("RELEASE %s fwd=%.3f %.3f %.3f origin=%.2f %.2f %.2f" % [
			"crouch" if crouch else "stand", fwd.x, fwd.y, fwd.z, origin.x, origin.y, origin.z,
		])
		emit_signal("released", origin, vel)
	if u >= 1.0:
		playing = false
		emit_signal("finished")


func place_pebble(skel: Skeleton3D, pebble: MeshInstance3D) -> void:
	if pebble == null or _bi.size() < 3 or _bi[2] < 0:
		return
	var xf := skel.global_transform * skel.get_bone_global_pose(_bi[2])
	# +Y runs toward the fingers, +Z into the palm. The stone sits in that cup.
	# Sit the flat face up, in the palm. The thin mesh axis is local Y.
	var pos: Vector3 = xf * Vector3(0.0, 0.046, 0.022) + Vector3(0.0, 0.02, 0.0)
	var finger := xf.basis.y
	finger.y = 0.0
	if finger.length_squared() < 1e-6:
		finger = Vector3(0.0, 0.0, -1.0)
	finger = finger.normalized()
	var side := Vector3.UP.cross(finger).normalized()
	var b := Basis(side, Vector3.UP, -finger).orthonormalized().scaled(Vector3.ONE * 1.25)
	pebble.top_level = true
	pebble.global_transform = Transform3D(b, pos)
	pebble.visible = true
	if phase >= 0.34 and phase < 0.52 and not _pebble_noted:
		_pebble_noted = true
		print("PEBBLE pos=%.2f %.2f %.2f" % [pos.x, pos.y, pos.z])


func _track_head(skel: Skeleton3D, weight: float, point: Vector3) -> void:
	if weight < 0.02 or _bi.size() < 7:
		return
	if _head < -1:
		_head = _bone(skel, ["mixamorig_Head", "mixamorig:Head"])
	if _head < 0:
		return
	var head_xf := skel.global_transform * skel.get_bone_global_pose(_head)
	var to := point - head_xf.origin
	if to.length_squared() < 0.04:
		return
	# Mixamo's face is +Z. -Z is the back of the head, which tracked the old inland aim.
	var fwd := head_xf.basis.z
	fwd.y = 0.0
	var flat := Vector3(to.x, 0.0, to.z)
	if fwd.length_squared() < 1e-6 or flat.length_squared() < 1e-6:
		return
	var yaw := clampf(fwd.normalized().signed_angle_to(flat.normalized(), Vector3.UP), deg_to_rad(-34.0), deg_to_rad(34.0))
	var pitch := clampf(-to.normalized().y * 0.5, deg_to_rad(-16.0), deg_to_rad(18.0))
	var hp := skel.get_bone_pose(_head)
	hp.basis = hp.basis * Basis(Vector3.UP, yaw * weight) * Basis(Vector3.RIGHT, pitch * weight)
	skel.set_bone_pose(_head, hp)


func _curl_fingers(skel: Skeleton3D, amount: float) -> void:
	if amount < 0.02:
		return
	var digits := ["Index", "Middle", "Ring", "Pinky"]
	for digit in digits:
		_bend(skel, "mixamorig_RightHand%s1" % digit, 0.85 * amount)
		_bend(skel, "mixamorig_RightHand%s2" % digit, 1.05 * amount)
		_bend(skel, "mixamorig_RightHand%s3" % digit, 0.75 * amount)
	_bend(skel, "mixamorig_RightHandThumb1", -0.7 * amount)
	_bend(skel, "mixamorig_RightHandThumb2", -0.9 * amount)
	_bend(skel, "mixamorig_RightHandThumb3", -0.6 * amount)


func _bend(skel: Skeleton3D, bone_name: String, ang: float) -> void:
	var i := skel.find_bone(bone_name)
	if i < 0:
		return
	var pose := skel.get_bone_pose(i)
	pose.basis = pose.basis * Basis(Vector3.RIGHT, ang)
	skel.set_bone_pose(i, pose)


func _set_nudge(skel: Skeleton3D, left: Vector3, right_n: Vector3) -> void:
	var ik := skel.get_node_or_null("FootIK")
	if ik == null:
		return
	ik.plant_nudge[0] = left
	ik.plant_nudge[1] = right_n


func _bind(skel: Skeleton3D) -> void:
	if _bi.size() == 7:
		return
	_bi = [
		_bone(skel, ["mixamorig_RightArm", "mixamorig:RightArm"]),
		_bone(skel, ["mixamorig_RightForeArm", "mixamorig:RightForeArm"]),
		_bone(skel, ["mixamorig_RightHand", "mixamorig:RightHand"]),
		_bone(skel, ["mixamorig_LeftArm", "mixamorig:LeftArm"]),
		_bone(skel, ["mixamorig_LeftForeArm", "mixamorig:LeftForeArm"]),
		_bone(skel, ["mixamorig_LeftHand", "mixamorig:LeftHand"]),
		_bone(skel, ["mixamorig_Hips", "mixamorig:Hips"]),
	]


func _bone(skel: Skeleton3D, names: Array) -> int:
	for n in names:
		var i := skel.find_bone(n)
		if i >= 0:
			return i
	return -1


func _solve(skel: Skeleton3D, up_i: int, mid_i: int, end_i: int, goal: Vector3, pole_hint: Vector3) -> void:
	if up_i < 0 or mid_i < 0 or end_i < 0:
		return
	var hip := _world(skel, up_i)
	var mid := _world(skel, mid_i)
	var tip := _world(skel, end_i)
	var len1 := hip.distance_to(mid)
	var len2 := mid.distance_to(tip)
	if len1 < 0.01 or len2 < 0.01:
		return
	var to_t := goal - hip
	if to_t.length_squared() < 1e-8:
		return
	var dist := clampf(to_t.length(), absf(len1 - len2) + 0.001, len1 + len2 - 0.001)
	var dir := to_t.normalized()
	var pole := pole_hint
	if pole.length_squared() < 1e-6:
		pole = Vector3.UP
	var ax := dir.cross(pole)
	if ax.length_squared() < 1e-8:
		ax = dir.cross(Vector3.UP)
	ax = ax.normalized()
	var cos_a := clampf((len1 * len1 + dist * dist - len2 * len2) / (2.0 * len1 * dist), -1.0, 1.0)
	var sin_a := sqrt(maxf(0.0, 1.0 - cos_a * cos_a))
	var side_v := ax.cross(dir).normalized()
	var elbow := hip + dir * (len1 * cos_a) + side_v * (len1 * sin_a)
	_aim(skel, up_i, mid_i, elbow)
	skel.force_update_all_bone_transforms()
	var nk := _world(skel, mid_i)
	var to_a := goal - nk
	if to_a.length_squared() < 1e-8:
		return
	_aim(skel, mid_i, end_i, nk + to_a.normalized() * len2)
	skel.force_update_all_bone_transforms()


func _aim(skel: Skeleton3D, parent_i: int, child_i: int, world_target: Vector3) -> void:
	var parent := skel.get_bone_global_pose(parent_i)
	var child := skel.get_bone_global_pose(child_i)
	var target: Vector3 = skel.global_transform.affine_inverse() * world_target
	var current := child.origin - parent.origin
	var desired := target - parent.origin
	if current.length_squared() < 1e-8 or desired.length_squared() < 1e-8:
		return
	var a := current.normalized()
	var b := desired.normalized()
	if a.dot(b) > 0.9995:
		return
	var q := Quaternion.IDENTITY
	if a.dot(b) < -0.9995:
		var axis := a.cross(Vector3.UP)
		if axis.length_squared() < 1e-6:
			axis = a.cross(Vector3.RIGHT)
		q = Quaternion(axis.normalized(), PI)
	else:
		q = Quaternion(a, b)
	var spun := (Basis(q) * parent.basis).orthonormalized()
	spun.x *= parent.basis.x.length()
	spun.y *= parent.basis.y.length()
	spun.z *= parent.basis.z.length()
	skel.set_bone_global_pose(parent_i, Transform3D(spun, parent.origin))


func _world(skel: Skeleton3D, bone: int) -> Vector3:
	return (skel.global_transform * skel.get_bone_global_pose(bone)).origin
