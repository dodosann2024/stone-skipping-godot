class_name Posture
extends SkeletonModifier3D
## Upper-body life only. Feet stay with FootIK, which runs after this.
## A throw or a seated clip sets blocked and this modifier steps aside.

var blocked := false
var crouch_want := false
var seated := false
var gait := 0.0
var track := Vector3.ZERO
var track_w := 0.0
var _crouch := 0.0
var _head := 0.0
var _chest := 0.0
var _yaw_prev := 0.0
var _yaw_ok := false
var _spine := -1
var _spine2 := -1
var _head_i := -1
var _hips := -1
var _up: Array[int] = [-1, -1]
var _knee: Array[int] = [-1, -1]
var _foot: Array[int] = [-1, -1]


func _process_modification_with_delta(delta: float) -> void:
	var skel := get_skeleton()
	if skel == null:
		return
	if delta <= 0.0:
		delta = 1.0 / 60.0
	if blocked:
		_crouch = 0.0
		_head = 0.0
		_chest = 0.0
		if seated:
			_bind(skel)
			_seat_clear(skel)
		return
	_bind(skel)
	_crouch = lerpf(_crouch, 1.0 if crouch_want else 0.0, 1.0 - exp(-delta / 0.18))
	var yaw := skel.global_rotation.y
	if not _yaw_ok:
		_yaw_prev = yaw
		_yaw_ok = true
	var rate := angle_difference(yaw, _yaw_prev) / delta
	_yaw_prev = yaw
	var head_goal := clampf(-rate * 0.042, deg_to_rad(-11.0), deg_to_rad(11.0))
	var chest_goal := clampf(-rate * 0.02, deg_to_rad(-6.0), deg_to_rad(6.0))
	_head = lerpf(_head, head_goal, 1.0 - exp(-delta / 0.09))
	_chest = lerpf(_chest, chest_goal, 1.0 - exp(-delta / 0.13))
	var t := Time.get_ticks_msec() / 1000.0
	var idle_k := clampf(1.0 - gait, 0.0, 1.0)
	var move_k := clampf(gait, 0.0, 1.0)
	var breath := sin(t * 1.35) * deg_to_rad(2.15) * idle_k
	breath += sin(t * 2.7) * deg_to_rad(0.28) * idle_k
	var sway := sin(t * 0.42) * deg_to_rad(2.05) * idle_k
	var glance := 0.0
	if idle_k > 0.82 and absf(rate) < 0.35 and track_w < 0.2:
		var cyc := fposmod(t / 7.4, 1.0)
		if cyc > 0.64 and cyc < 0.94:
			var u := (cyc - 0.64) / 0.3
			var side := 1.0 if int(t / 7.4) % 2 == 0 else -1.0
			glance = sin(u * PI) * deg_to_rad(12.0) * side
	var step := sin(t * lerpf(2.4, 6.2, clampf(gait / 1.4, 0.0, 1.0))) * deg_to_rad(2.1) * move_k
	# A moving crouch hands the legs back to the walk. The still pose is the squat.
	var depth := _crouch * clampf(1.0 - gait * 1.5, 0.0, 1.0)
	if _hips >= 0 and depth > 0.004:
		var hp := skel.get_bone_pose(_hips)
		# Athletic ready stance: low, but not folded into a ball.
		hp.origin.y -= (0.16 * depth) / Constants.MODEL_SCALE
		skel.set_bone_pose(_hips, hp)
	if _spine >= 0:
		var sp := skel.get_bone_pose(_spine)
		# A small lean keeps the back straight. 0.62 folded the chest onto the knees.
		var lean := breath + depth * 0.14
		sp.basis = sp.basis * Basis(Vector3.RIGHT, lean) * Basis(Vector3(0, 0, 1), sway + step) * Basis(Vector3.UP, _chest)
		skel.set_bone_pose(_spine, sp)
	if _spine2 >= 0:
		var s2 := skel.get_bone_pose(_spine2)
		s2.basis = s2.basis * Basis(Vector3.UP, _chest * 0.65) * Basis(Vector3.RIGHT, breath * 0.45)
		skel.set_bone_pose(_spine2, s2)
	if _head_i >= 0:
		var hd := skel.get_bone_pose(_head_i)
		# The chest leans in a crouch. The head tips back so the eyes stay up.
		var look := _head + glance
		var nod := -breath * 0.8 - depth * 0.02
		if track_w > 0.08 and track.length_squared() > 0.01:
			var aim := _gaze(skel, track)
			look = lerpf(look, aim.x, track_w)
			nod = lerpf(nod, aim.y, track_w)
		hd.basis = hd.basis * Basis(Vector3.UP, look) * Basis(Vector3.RIGHT, nod)
		skel.set_bone_pose(_head_i, hd)
	# Pre-bend so FootIK's pole points forward and the knees show from the rear camera.
	if depth > 0.02:
		for side in 2:
			if _up[side] < 0 or _knee[side] < 0:
				continue
			# Knees forward and a bit wide. The shin stays under the thigh, not jackknifed.
			var splay := 0.48 * depth * (1.0 if side == 0 else -1.0)
			var up := skel.get_bone_pose(_up[side])
			up.basis = up.basis * Basis(Vector3.RIGHT, 0.42 * depth) * Basis(Vector3.FORWARD, splay)
			skel.set_bone_pose(_up[side], up)
			var kn := skel.get_bone_pose(_knee[side])
			kn.basis = kn.basis * Basis(Vector3.RIGHT, -0.50 * depth)
			skel.set_bone_pose(_knee[side], kn)
		skel.force_update_all_bone_transforms()


func _seat_clear(skel: Skeleton3D) -> void:
	# The sit clip leaves the shin against the front slat. A small straighten
	# swings the calf forward of that lip. The foot bone cancels it so the sole stays flat.
	var swing := 0.48
	for side in 2:
		if _up[side] >= 0:
			var up := skel.get_bone_pose(_up[side])
			up.basis = up.basis * Basis(Vector3.RIGHT, -0.26)
			skel.set_bone_pose(_up[side], up)
		if _knee[side] >= 0:
			var kn := skel.get_bone_pose(_knee[side])
			kn.basis = kn.basis * Basis(Vector3.RIGHT, swing)
			skel.set_bone_pose(_knee[side], kn)
		if _foot[side] >= 0:
			var fp := skel.get_bone_pose(_foot[side])
			fp.basis = fp.basis * Basis(Vector3.RIGHT, -swing)
			skel.set_bone_pose(_foot[side], fp)


func _gaze(skel: Skeleton3D, point: Vector3) -> Vector2:
	if _head_i < 0:
		return Vector2.ZERO
	var head_xf := skel.global_transform * skel.get_bone_global_pose(_head_i)
	var to := point - head_xf.origin
	if to.length_squared() < 0.04:
		return Vector2.ZERO
	var fwd := -head_xf.basis.z
	fwd.y = 0.0
	var flat := Vector3(to.x, 0.0, to.z)
	if fwd.length_squared() < 1e-6 or flat.length_squared() < 1e-6:
		return Vector2.ZERO
	var yaw := clampf(fwd.normalized().signed_angle_to(flat.normalized(), Vector3.UP), deg_to_rad(-32.0), deg_to_rad(32.0))
	var pitch := clampf(-to.normalized().y * 0.55, deg_to_rad(-14.0), deg_to_rad(16.0))
	return Vector2(yaw, pitch)


func _bind(skel: Skeleton3D) -> void:
	if _spine >= 0 or _head_i >= 0:
		return
	_hips = skel.find_bone("mixamorig_Hips")
	_spine = skel.find_bone("mixamorig_Spine")
	_spine2 = skel.find_bone("mixamorig_Spine2")
	_head_i = skel.find_bone("mixamorig_Head")
	_up[0] = skel.find_bone("mixamorig_LeftUpLeg")
	_up[1] = skel.find_bone("mixamorig_RightUpLeg")
	_knee[0] = skel.find_bone("mixamorig_LeftLeg")
	_knee[1] = skel.find_bone("mixamorig_RightLeg")
	_foot[0] = skel.find_bone("mixamorig_LeftFoot")
	_foot[1] = skel.find_bone("mixamorig_RightFoot")
