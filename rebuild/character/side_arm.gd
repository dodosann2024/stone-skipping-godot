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
	var skel := get_skeleton()
	if skel == null:
		return
	if not playing and not armed:
		_set_nudge(skel, Vector3.ZERO, Vector3.ZERO)
		_set_pelvis(skel, Vector3.ZERO)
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
	# s is the kinetic-chain parameter. Release stays at phase 0.58 s, which is s=0.58.
	var dur := 1.22
	var u := clampf(phase / dur, 0.0, 1.0)
	var s := clampf(phase, 0.0, 1.0)
	# Mixamo's face is +Z. The model node is turned 180°, so that face lies on
	# the player's forward: yaw 0 looks down world −Z, out to sea.
	var fwd := skel.global_transform.basis.z
	fwd.y = 0.0
	fwd = Vector3(0, 0, -1) if fwd.length_squared() < 1e-6 else fwd.normalized()
	var right := -skel.global_transform.basis.x
	right.y = 0.0
	right = Vector3(1, 0, 0) if right.length_squared() < 1e-6 else right.normalized()
	var stand := not crouch
	# Hips lead, chest follows. Positive yaw is coiled to the throwing side.
	var hip_yaw := _curve(s, [
		[0.00, 0.42, 0], [0.38, 0.62, 0], [0.56, -0.10, 2], [1.00, -0.28, 0],
	])
	var spine_yaw := _curve(s, [
		[0.00, 0.22, 0], [0.42, 0.34, 0], [0.60, -0.02, 0], [1.00, -0.17, 0],
	])
	var chest_yaw := _curve(s, [
		[0.00, 0.08, 0], [0.42, 0.18, 0], [0.58, 0.02, 0], [1.00, -0.06, 0],
	])
	var load := smoothstep(0.0, 0.40, s)
	var pitch_ready := 15.0 if stand else 16.0
	var pitch_load := 17.0 if stand else 21.0
	var pitch_deg := lerpf(pitch_ready, pitch_load, load)
	pitch_deg = lerpf(pitch_deg, pitch_ready * 0.72, smoothstep(0.64, 1.0, s))
	var tilt_ready := 11.0 if stand else 12.0
	var tilt_load := 16.0 if stand else 21.0
	var tilt_deg := lerpf(tilt_ready, tilt_load, load)
	tilt_deg = lerpf(tilt_deg, tilt_ready * 0.40, smoothstep(0.66, 1.0, s))
	var pitch := deg_to_rad(pitch_deg)
	var tilt := deg_to_rad(tilt_deg) * _tilt_sign
	# Hip drop is in metres. Pitch and the rightward tilt also lower the throwing shoulder,
	# so the drop stays under the old 0.22 clip and the wrist can stay level with that shoulder.
	var drop_m := (0.08 if stand else 0.15) + (0.03 if stand else 0.025) * load
	drop_m -= (0.02 if stand else 0.02) * smoothstep(0.66, 1.0, s)
	if _bi[6] >= 0:
		var hp := skel.get_bone_pose(_bi[6])
		hp.origin.y -= drop_m / Constants.MODEL_SCALE
		hp.basis = hp.basis * Basis(Vector3.UP, hip_yaw)
		skel.set_bone_pose(_bi[6], hp)
		var spine := _bone(skel, ["mixamorig_Spine", "mixamorig:Spine"])
		if spine >= 0:
			var sp := skel.get_bone_pose(spine)
			sp.basis = sp.basis * Basis(Vector3.UP, spine_yaw) * Basis(Vector3.RIGHT, pitch * 0.62) * Basis(Vector3.FORWARD, tilt * 0.70)
			skel.set_bone_pose(spine, sp)
		var spine2 := _bone(skel, ["mixamorig_Spine2", "mixamorig:Spine2"])
		if spine2 >= 0:
			var s2 := skel.get_bone_pose(spine2)
			s2.basis = s2.basis * Basis(Vector3.UP, chest_yaw) * Basis(Vector3.RIGHT, pitch * 0.38) * Basis(Vector3.FORWARD, tilt * 0.30)
			skel.set_bone_pose(spine2, s2)
		if _shoulder < -1:
			_shoulder = _bone(skel, ["mixamorig_RightShoulder", "mixamorig:RightShoulder"])
		if _shoulder >= 0:
			var sh := skel.get_bone_pose(_shoulder)
			# Depress the throwing shoulder. The old lift stood the arm up.
			sh.origin.y -= (0.012 + 0.008 * load) / Constants.MODEL_SCALE
			skel.set_bone_pose(_shoulder, sh)
		skel.force_update_all_bone_transforms()
	# Weight sits back over the right foot, then the hips drive onto the left.
	var hip_along := _curve(s, [
		[0.00, -0.03, 0], [0.40, -0.085, 0], [0.58, 0.10, 2], [1.00, 0.035, 0],
	])
	var hip_lat := _curve(s, [
		[0.00, 0.02, 0], [0.40, 0.045, 0], [0.58, -0.015, 0], [1.00, 0.0, 0],
	])
	var world_shift := fwd * hip_along + right * hip_lat
	var local_shift: Vector3 = skel.global_transform.basis.inverse() * world_shift
	_set_pelvis(skel, Vector3(local_shift.x, 0.0, local_shift.z))
	# Left foot planted toward the sea. The right foot only steps through after release.
	var front := 0.26 if crouch else 0.24
	var back0 := -0.22 if crouch else -0.20
	var back := lerpf(back0, back0 + 0.07, smoothstep(0.64, 0.96, s))
	_set_nudge(skel, fwd * front - right * 0.07, fwd * back + right * 0.11)
	var shoulder := _world(skel, _bi[0])
	var len1 := shoulder.distance_to(_world(skel, _bi[1]))
	var len2 := _world(skel, _bi[1]).distance_to(_world(skel, _bi[2]))
	var arm_len := len1 + len2
	if arm_len < 0.05:
		return
	var deck_y := skel.global_position.y
	# theta 0 is straight at the sea. Negative is the throwing side, out to his right.
	var theta := _curve(s, [
		[0.00, deg_to_rad(-36.0), 0],
		[0.40, deg_to_rad(-128.0), 0],
		[0.50, deg_to_rad(-48.0), 1],
		[0.58, deg_to_rad(18.0), 1],
		[0.80, deg_to_rad(70.0), 0],
		[1.00, deg_to_rad(48.0), 0],
	])
	# On this short arm a 90° elbow is only ~71% of reach and reads as a tuck.
	# Windup/release stay at 0.84–0.90 so the forearm clears the hip, still under the 0.93 lock.
	var frac := _curve(s, [
		[0.00, 0.76, 0], [0.40, 0.86, 0], [0.50, 0.90, 0], [0.58, 0.90, 0], [0.80, 0.84, 0], [1.00, 0.76, 0],
	])
	# The hand rides the throwing shoulder so the arc stays horizontal, then eases down.
	var below := lerpf(0.10, 0.03, load)
	if s >= 0.42:
		below = lerpf(0.03, 0.015, smoothstep(0.42, 0.58, s))
	if s >= 0.68:
		below = lerpf(0.015, 0.09, smoothstep(0.68, 1.0, s))
	var plane := shoulder.y - below
	if s >= 0.52 and s <= 0.64:
		var lo := deck_y + (0.42 if crouch else 0.58)
		var hi := deck_y + (0.56 if crouch else 0.72)
		var leveled := clampf(plane, lo, hi)
		plane = clampf(leveled, shoulder.y - 0.07, shoulder.y + 0.05)
	var reach := clampf(frac, 0.72, 0.92) * arm_len
	var hand := _hand_on_arc(shoulder, fwd, right, theta, reach, plane)
	var lead := _curve(s, [[0.00, 0.45, 0], [0.40, 0.70, 0], [0.58, 0.55, 0], [1.00, 0.28, 0]])
	# Elbow leads out in the horizontal plane. A heavy downward pole folds the forearm into the ribs.
	var pole_down := lerpf(0.16, 0.06, load)
	if s > 0.68:
		pole_down = lerpf(0.06, 0.16, smoothstep(0.68, 1.0, s))
	var pole := _flat_dir(fwd, right, theta + lead) - Vector3.UP * pole_down
	_solve(skel, _bi[0], _bi[1], _bi[2], hand, pole)
	# Horizontal pronation across the release. A downward kink reads as a broken wrist.
	var snap := smoothstep(0.50, 0.62, s) * (1.0 - smoothstep(0.78, 0.96, s))
	if _bi[2] >= 0 and snap > 0.01:
		var hb := skel.get_bone_pose(_bi[2])
		hb.basis = hb.basis * Basis(Vector3.UP, snap * 0.62)
		skel.set_bone_pose(_bi[2], hb)
	if _head < -1:
		_head = _bone(skel, ["mixamorig_Head", "mixamorig:Head"])
	if _head >= 0:
		var hd := skel.get_bone_pose(_head)
		var face_back := -(hip_yaw + spine_yaw + chest_yaw) * 0.92
		hd.basis = hd.basis * Basis(Vector3.UP, face_back)
		skel.set_bone_pose(_head, hd)
	if s < 0.50:
		_curl_fingers(skel, 0.40)
	else:
		_curl_fingers(skel, clampf(1.0 - (s - 0.50) / 0.12, 0.0, 1.0))
	# Left arm: aim forward, then pull back as the chest opens. Elbow stays down.
	var lsh := _world(skel, _bi[3])
	var l_fwd := _curve(s, [[0.00, 0.26, 0], [0.40, 0.38, 0], [0.62, -0.04, 0], [1.00, 0.02, 0]])
	var l_out := _curve(s, [[0.00, 0.22, 0], [0.40, 0.16, 0], [0.62, 0.30, 0], [1.00, 0.22, 0]])
	var l_drop := _curve(s, [[0.00, 0.08, 0], [0.40, 0.03, 0], [0.62, 0.14, 0], [1.00, 0.18, 0]])
	var l_len := lsh.distance_to(_world(skel, _bi[4])) + _world(skel, _bi[4]).distance_to(_world(skel, _bi[5]))
	var aim := lsh + fwd * l_fwd - right * l_out - Vector3.UP * l_drop
	if l_len > 0.05:
		var lrel := aim - lsh
		var ldist := lrel.length()
		var lreach := clampf(ldist, l_len * 0.72, l_len * 0.88)
		if ldist > 0.001:
			aim = lsh + lrel * (lreach / ldist)
	var lpole := -right * 0.55 - Vector3.UP * 0.95 + fwd * 0.12
	_solve(skel, _bi[3], _bi[4], _bi[5], aim, lpole)
	if phase >= 0.03 and phase < 0.09 and (_bal_phase < 0.03 or _bal_phase >= 0.09) and _bi[4] >= 0 and _bi[5] >= 0:
		var elb := _world(skel, _bi[4])
		var hnd := _world(skel, _bi[5])
		print("BALANCE %s sh=%.2f %.2f %.2f elb=%.2f %.2f %.2f hand=%.2f %.2f %.2f dy=%.2f" % [
			"crouch" if crouch else "stand",
			lsh.x, lsh.y, lsh.z, elb.x, elb.y, elb.z, hnd.x, hnd.y, hnd.z, elb.y - lsh.y,
		])
	_bal_phase = phase
	var gaze := skel.global_position + fwd * 12.0 + Vector3(0, 0.45, 0)
	if look_on:
		gaze = look_point
	_track_head(skel, 0.9, gaze)
	# Whip, release and follow-through keep the eyes and the straw hat near
	# horizon-level. Measured from the posed head, not from the local bone axis.
	_level_head(skel, s)
	var held := skel.get_node_or_null("HeldPebble") as MeshInstance3D
	var pebble_cut := 0.60 if hold else 0.58
	if held != null and phase < pebble_cut:
		# Pose writes land only after the skeleton rebuilds. Place from that pose
		# so a rapid whip cannot leave the stone a frame behind the fingers.
		skel.force_update_all_bone_transforms()
		place_pebble(skel, held)
		var grip := skel.get_node_or_null("PebbleGrip") as Node3D
		if grip != null:
			grip.force_update_transform()
	_audit(skel, s, fwd, shoulder, theta, arm_len, len1, len2, hip_along, deck_y)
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
	var hand := Vector3(shoulder.x, shoulder.y + dy, shoulder.z) + dir * horiz
	# Crossing the body stays in front of the chest, not through it.
	if theta > 0.2:
		var ahead := (hand - shoulder).dot(fwd)
		if ahead < 0.18:
			hand += fwd * (0.18 - ahead)
			var rel := hand - shoulder
			var dist := rel.length()
			if dist > reach and dist > 0.001:
				hand = shoulder + rel * (reach / dist)
	return hand


func _set_pelvis(skel: Skeleton3D, local_xz: Vector3) -> void:
	var ik := skel.get_node_or_null("FootIK")
	if ik == null:
		return
	ik.pelvis_nudge = local_xz


func _audit(skel: Skeleton3D, s: float, fwd: Vector3, shoulder: Vector3, theta: float, arm_len: float, len1: float, len2: float, hip_along: float, deck_y: float) -> void:
	var marks := {"ready": 0.0, "wind": 0.40, "whip": 0.50, "release": 0.58, "follow": 0.82}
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
	print("POSE %s %s s=%.2f hand_deck=%.3f sh_r=%.3f sh_drop=%.3f theta=%.0f frac=%.2f elb_dy=%.3f bend=%.0f knee_r=%.3f hip=%.3f arm=%.3f+%.3f l_dy=%.3f ahead=%.3f" % [
		"crouch" if crouch else "stand", tag, s,
		hand.y - deck_y, shoulder.y, shoulder.y - lsh.y,
		rad_to_deg(theta), frac, elbow.y - shoulder.y, bend, knee_r, hip_along,
		len1, len2, lelb.y - lsh.y, rel.dot(fwd),
	])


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
		var hand := _world(skel, _bi[2])
		print("PEBBLE pos=%.2f %.2f %.2f hand=%.2f %.2f %.2f d=%.3f" % [pos.x, pos.y, pos.z, hand.x, hand.y, hand.z, pos.distance_to(hand)])


func _level_head(skel: Skeleton3D, s: float) -> void:
	# Ready and the load keep the athletic lean. From the whip onward the
	# neck and the head take back about 80% of the measured head roll.
	var level := smoothstep(0.46, 0.52, s)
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
