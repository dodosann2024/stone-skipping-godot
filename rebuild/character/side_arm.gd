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
var _pose_tag := ""
var _roll_noted := false
var _bi: Array[int] = []
var _head := -2
var _neck := -2
var _shoulder := -2
## Positive roll around the spine's forward axis drops the right shoulder.
var _tilt_sign := 1.0


func start(is_crouch: bool) -> void:
	crouch = is_crouch
	playing = true
	phase = 0.0
	_fired = false
	_wind_noted = false
	_pebble_noted = false
	_pose_tag = ""
	_roll_noted = false


func _process_modification_with_delta(delta: float) -> void:
	# The throw is a baked AnimationPlayer clip. This modifier only times the
	# release and the pose log. It does not solve the arm.
	_drive_clip(delta)
	return


func _drive_clip(delta: float) -> void:
	var skel := get_skeleton()
	if skel == null:
		return
	if not playing and not armed:
		return
	_bind(skel)
	if _bi.size() < 7 or _bi[0] < 0:
		playing = false
		return
	if delta <= 0.0:
		delta = 1.0 / 60.0
	if armed and not playing:
		phase = 0.0
	elif playing and not hold:
		var boy := _boy()
		var ap: AnimationPlayer = boy.anim if boy != null else null
		if ap != null and ap.is_playing():
			phase = ap.current_animation_position
		elif phase > 0.2:
			phase = 1.40
		else:
			phase += minf(delta, 1.0 / 30.0)
	if not _wind_noted and phase >= 0.34 and phase < 0.52:
		_wind_noted = true
		print("ARM_WIND phase=%.2f" % phase)
	var s := clampf(phase, 0.0, 1.40)
	var fwd := skel.global_transform.basis.z
	fwd.y = 0.0
	fwd = Vector3(0, 0, -1) if fwd.length_squared() < 1e-6 else fwd.normalized()
	var shoulder := _world(skel, _bi[0]) if _bi[0] >= 0 else Vector3.ZERO
	_audit(skel, s, fwd, shoulder, 0.0, 0.3, 0.16, 0.14, 0.0, skel.global_position.y)
	if playing and not hold and not _fired and phase >= 0.58:
		_fired = true
		skel.force_update_all_bone_transforms()
		var origin := _world(skel, _bi[2])
		var grip := skel.get_node_or_null("PebbleGrip") as Node3D
		if grip != null:
			grip.force_update_transform()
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
	if playing and not hold and phase >= 1.399:
		playing = false
		emit_signal("finished")


func _boy() -> BoyVisual:
	var n: Node = self
	while n != null:
		if n is BoyVisual:
			return n
		n = n.get_parent()
	return null


func _curve(s: float, keys: Array) -> float:
	if keys.is_empty():
		return 0.0
	if s <= float(keys[0][0]):
		return float(keys[0][1])
	for i in range(1, keys.size()):
		var a: Array = keys[i - 1]
		var b: Array = keys[i]
		var b_s := float(b[0])
		if s <= b_s or i == keys.size() - 1:
			var a_s := float(a[0])
			var u := clampf((s - a_s) / maxf(b_s - a_s, 0.0001), 0.0, 1.0)
			var ease := int(b[2]) if b.size() > 2 else 0
			if ease == 1:
				u = u * u
			elif ease == 2:
				u = 1.0 - (1.0 - u) * (1.0 - u)
			else:
				u = u * u * (3.0 - 2.0 * u)
			return lerpf(float(a[1]), float(b[1]), u)
	return float(keys[keys.size() - 1][1])


func _flat_dir(fwd: Vector3, right: Vector3, theta: float) -> Vector3:
	return (fwd * cos(theta) - right * sin(theta)).normalized()


func _hand_on_arc(shoulder: Vector3, fwd: Vector3, right: Vector3, theta: float, reach: float, plane_y: float) -> Vector3:
	var dir := _flat_dir(fwd, right, theta)
	var dy := plane_y - shoulder.y
	var cap := sqrt(maxf(reach * reach - 0.04 * 0.04, 0.0))
	dy = clampf(dy, -cap, cap)
	var horiz := sqrt(maxf(reach * reach - dy * dy, 0.001))
	return Vector3(shoulder.x, shoulder.y + dy, shoulder.z) + dir * horiz


func _push_out(point: Vector3, chest: Vector3, fwd: Vector3, right: Vector3, min_ahead: float, min_dist: float) -> Vector3:
	var y := point.y
	var ahead := (point - chest).dot(fwd)
	var side := (point - chest).dot(right)
	if ahead < min_ahead:
		point += fwd * (min_ahead - ahead)
		ahead = min_ahead
	var dist := sqrt(ahead * ahead + side * side)
	if dist < min_dist:
		var dir := fwd * ahead + right * side
		if ahead < min_dist * 0.7:
			dir += fwd * 0.9 + right * 0.45
		if dir.length_squared() < 1e-6:
			dir = fwd * 0.85 + right * 0.4
		point += dir.normalized() * (min_dist - dist)
	point.y = y
	return point


func _too_close(point: Vector3, chest: Vector3, fwd: Vector3, min_dist: float) -> bool:
	var rel := point - chest
	rel.y = 0.0
	# The coil sits behind the hip. Only the front of the vest is guarded.
	if rel.dot(fwd) < 0.02:
		return false
	return rel.length() < min_dist


func _limit_reach(shoulder: Vector3, hand: Vector3, reach: float) -> Vector3:
	var rel := hand - shoulder
	var dist := rel.length()
	if dist > reach and dist > 0.001:
		return shoulder + rel * (reach / dist)
	return hand


func _set_heel(skel: Skeleton3D, amount: float) -> void:
	var ik := skel.get_node_or_null("FootIK")
	if ik == null:
		return
	ik.heel_lift = amount


func _set_pelvis(skel: Skeleton3D, local_xz: Vector3) -> void:
	var ik := skel.get_node_or_null("FootIK")
	if ik == null:
		return
	ik.pelvis_nudge = local_xz


func _audit(skel: Skeleton3D, s: float, fwd: Vector3, shoulder: Vector3, theta: float, arm_len: float, len1: float, len2: float, hip_along: float, deck_y: float) -> void:
	var marks := {"ready": 0.0, "wind": 0.36, "whip": 0.48, "release": 0.58, "follow": 0.82}
	var tag := ""
	var best := 0.035
	for k in marks:
		var d := absf(phase - float(marks[k]))
		if d < best:
			best = d
			tag = str(k)
	if tag == "" or tag == _pose_tag:
		return
	_pose_tag = tag
	var ik := skel.get_node_or_null("FootIK")
	if ik != null:
		ik.pose_audit = ("%s %s" % ["crouch" if crouch else "stand", tag])
	var hand := _world(skel, _bi[2])
	var elbow := _world(skel, _bi[1])
	var lsh := _world(skel, _bi[3])
	var lelb := _world(skel, _bi[4])
	var rk := _bone(skel, ["mixamorig_RightLeg", "mixamorig:RightLeg"])
	var knee_r := _world(skel, rk).y - deck_y if rk >= 0 else -1.0
	var rel := hand - shoulder
	var frac := rel.length() / arm_len
	var upper := elbow - shoulder
	var fore := hand - elbow
	var bend := 0.0
	if upper.length_squared() > 1e-6 and fore.length_squared() > 1e-6:
		bend = rad_to_deg(acos(clampf(upper.normalized().dot(fore.normalized()), -1.0, 1.0)))
	var right := -skel.global_transform.basis.x
	right.y = 0.0
	right = right.normalized() if right.length_squared() > 1e-6 else Vector3(1, 0, 0)
	var chest := shoulder - right * 0.11
	var mid := elbow.lerp(hand, 0.55)
	var clear_h := Vector2((hand - chest).dot(fwd), (hand - chest).dot(right)).length()
	var clear_e := Vector2((elbow - chest).dot(fwd), (elbow - chest).dot(right)).length()
	var clear_m := Vector2((mid - chest).dot(fwd), (mid - chest).dot(right)).length()
	var ahead_h := (hand - chest).dot(fwd)
	print("POSE %s %s s=%.2f hand_deck=%.3f sh_r=%.3f sh_drop=%.3f theta=%.0f frac=%.2f elb_dy=%.3f bend=%.0f knee_r=%.3f hip=%.3f arm=%.3f+%.3f l_dy=%.3f ahead=%.3f clear=%.3f %.3f %.3f ahead_h=%.3f" % [
		"crouch" if crouch else "stand", tag, s,
		hand.y - deck_y, shoulder.y, shoulder.y - lsh.y,
		rad_to_deg(theta), frac, elbow.y - shoulder.y, bend, knee_r, hip_along,
		len1, len2, lelb.y - lsh.y, rel.dot(fwd), clear_h, clear_e, clear_m, ahead_h,
	])


func place_pebble(skel: Skeleton3D, pebble: MeshInstance3D) -> void:
	if pebble == null or _bi.size() < 3 or _bi[2] < 0:
		return
	var xf := skel.global_transform * skel.get_bone_global_pose(_bi[2])
	# +Y runs toward the fingers, +Z into the palm. The stone sits in that cup.
	# Sit the flat face up, in the palm. The thin mesh axis is local Y.
	# Sit in the finger cup. No extra world lift, or the rear view shows a gap past the fist.
	var pos: Vector3 = xf * Vector3(0.0, 0.020, 0.008)
	var finger := xf.basis.y
	finger.y = 0.0
	if finger.length_squared() < 1e-6:
		finger = Vector3(0.0, 0.0, -1.0)
	finger = finger.normalized()
	# Lean the flat face toward the throwing side. The right-rear eye is only
	# about 10° down, so a level disc is a sliver. The stone stays in the cup.
	var cam_side := -skel.global_transform.basis.x
	cam_side.y = 0.0
	if cam_side.length_squared() < 1e-6:
		cam_side = Vector3.UP.cross(finger)
	cam_side = cam_side.normalized()
	var face_n := (Vector3.UP * 0.58 + cam_side * 0.78).normalized()
	var x_axis := finger.cross(face_n)
	if x_axis.length_squared() < 1e-6:
		x_axis = cam_side.cross(face_n)
	x_axis = x_axis.normalized()
	var z_axis := x_axis.cross(face_n).normalized()
	var spin := smoothstep(0.50, 0.60, phase) * 0.55
	var b := (Basis(Vector3.UP, spin) * Basis(x_axis, face_n, z_axis)).orthonormalized().scaled(Vector3(1.16, 1.0, 1.10))
	pebble.top_level = true
	pebble.global_transform = Transform3D(b, pos)
	pebble.visible = true
	if phase >= 0.34 and phase < 0.52 and not _pebble_noted:
		_pebble_noted = true
		var hand := _world(skel, _bi[2])
		print("PEBBLE pos=%.2f %.2f %.2f hand=%.2f %.2f %.2f d=%.3f" % [pos.x, pos.y, pos.z, hand.x, hand.y, hand.z, pos.distance_to(hand)])


func _level_head(skel: Skeleton3D, s: float) -> void:
	# Ready and the load keep the athletic lean. From the whip onward the
	# neck and the head take back about 80% of the measured head roll.
	var level := smoothstep(0.46, 0.52, s) * (1.0 - smoothstep(1.05, 1.35, s))
	if s < 0.50:
		_roll_noted = false
	if level < 0.02:
		return
	if _head < -1:
		_head = _bone(skel, ["mixamorig_Head", "mixamorig:Head"])
	if _head < 0:
		return
	if _neck < -1:
		_neck = _bone(skel, ["mixamorig_Neck", "mixamorig:Neck"])
	skel.force_update_all_bone_transforms()
	var roll := _head_roll(skel)
	if absf(roll) < deg_to_rad(1.5):
		return
	var face := _head_face(skel)
	if face.length_squared() < 1e-6:
		return
	# About 82% back toward horizon. The remaining lean keeps the athletic pose.
	# Positive lateral elevation is the hat rolled off level; the bone roll
	# that cancels it has the same sign on this skeleton.
	var comp := roll * 0.82 * level
	_roll_bone(skel, _neck, face, comp * 0.45)
	skel.force_update_all_bone_transforms()
	face = _head_face(skel)
	_roll_bone(skel, _head, face, comp * 0.55)
	skel.force_update_all_bone_transforms()
	if not _roll_noted and s >= 0.575 and s <= 0.60:
		_roll_noted = true
		print("HEAD_ROLL before=%.1f after=%.1f" % [rad_to_deg(roll), rad_to_deg(_head_roll(skel))])


func _head_roll(skel: Skeleton3D) -> float:
	# This Mixamo head is not Y-up / Z-forward. Rest pose puts the face on
	# bone +X and the lateral axis on bone +Z. Hat roll is that lateral axis
	# leaving the horizon, not the face pitching down toward the stone.
	var head_xf := skel.global_transform * skel.get_bone_global_pose(_head)
	var lateral := head_xf.basis.z
	if lateral.length_squared() < 1e-6:
		return 0.0
	return asin(clampf(lateral.normalized().y, -1.0, 1.0))


func _head_face(skel: Skeleton3D) -> Vector3:
	var head_xf := skel.global_transform * skel.get_bone_global_pose(_head)
	var face := head_xf.basis.x
	if face.length_squared() < 1e-6:
		return Vector3.ZERO
	return face.normalized()


func _roll_bone(skel: Skeleton3D, bone: int, world_axis: Vector3, angle: float) -> void:
	if bone < 0 or absf(angle) < 0.0008 or world_axis.length_squared() < 1e-6:
		return
	var parent_i := skel.get_bone_parent(bone)
	# Poses are stored in skeleton space. The model node's yaw and scale sit on
	# global_transform, so a world axis has to be brought back through that basis
	# before it can roll the neck or the head.
	var axis_skel: Vector3 = skel.global_transform.basis.inverse() * world_axis
	var parent_basis := Basis.IDENTITY
	if parent_i >= 0:
		parent_basis = skel.get_bone_global_pose(parent_i).basis
	var local_axis := parent_basis.inverse() * axis_skel
	if local_axis.length_squared() < 1e-6:
		return
	var pose := skel.get_bone_pose(bone)
	pose.basis = Basis(local_axis.normalized(), angle) * pose.basis
	skel.set_bone_pose(bone, pose)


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
	# Index hooks the rim. Middle supports from underneath. Ring and pinky stay in the palm.
	_bend(skel, "mixamorig_RightHandIndex1", 0.32 * amount)
	_bend(skel, "mixamorig_RightHandIndex2", 1.05 * amount)
	_bend(skel, "mixamorig_RightHandIndex3", 0.62 * amount)
	_bend(skel, "mixamorig_RightHandMiddle1", 1.15 * amount)
	_bend(skel, "mixamorig_RightHandMiddle2", 1.28 * amount)
	_bend(skel, "mixamorig_RightHandMiddle3", 0.88 * amount)
	_bend(skel, "mixamorig_RightHandRing1", 0.72 * amount)
	_bend(skel, "mixamorig_RightHandRing2", 0.84 * amount)
	_bend(skel, "mixamorig_RightHandRing3", 0.58 * amount)
	_bend(skel, "mixamorig_RightHandPinky1", 0.42 * amount)
	_bend(skel, "mixamorig_RightHandPinky2", 0.55 * amount)
	_bend(skel, "mixamorig_RightHandPinky3", 0.38 * amount)
	# Thumb rests on top of the stone.
	_bend(skel, "mixamorig_RightHandThumb1", -0.42 * amount)
	_bend(skel, "mixamorig_RightHandThumb2", -0.58 * amount)
	_bend(skel, "mixamorig_RightHandThumb3", -0.36 * amount)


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
	var reach_cap := (len1 + len2) * 0.93
	var dist := clampf(to_t.length(), absf(len1 - len2) + 0.02, reach_cap)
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
