class_name Posture
extends SkeletonModifier3D
## Upper-body life only. Feet stay with FootIK, which runs after this.
## A throw or a seated clip sets blocked and this modifier steps aside.

var blocked := false
var crouch_want := false
var gait := 0.0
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
	var breath := sin(t * 1.55) * deg_to_rad(1.5) * idle_k
	var sway := sin(t * 0.62) * deg_to_rad(1.15) * idle_k
	var step := sin(t * lerpf(2.4, 6.2, clampf(gait / 1.4, 0.0, 1.0))) * deg_to_rad(2.1) * move_k
	# A moving crouch hands the legs back to the walk. The still pose is the squat.
	var depth := _crouch * clampf(1.0 - gait * 1.5, 0.0, 1.0)
	if _hips >= 0 and depth > 0.004:
		var hp := skel.get_bone_pose(_hips)
		# 0.34 m in the world. The old 0.18 m still read as a stand from behind.
		hp.origin.y -= (0.34 * depth) / Constants.MODEL_SCALE
		skel.set_bone_pose(_hips, hp)
	if _spine >= 0:
		var sp := skel.get_bone_pose(_spine)
		var lean := breath + depth * 0.62
		sp.basis = sp.basis * Basis(Vector3.RIGHT, lean) * Basis(Vector3(0, 0, 1), sway + step) * Basis(Vector3.UP, _chest)
		skel.set_bone_pose(_spine, sp)
	if _spine2 >= 0:
		var s2 := skel.get_bone_pose(_spine2)
		s2.basis = s2.basis * Basis(Vector3.UP, _chest * 0.65) * Basis(Vector3.RIGHT, breath * 0.45)
		skel.set_bone_pose(_spine2, s2)
	if _head_i >= 0:
		var hd := skel.get_bone_pose(_head_i)
		# The chest leans in a crouch. The head tips back so the eyes stay up.
		hd.basis = hd.basis * Basis(Vector3.UP, _head) * Basis(Vector3.RIGHT, -breath * 0.8 - depth * 0.22)
		skel.set_bone_pose(_head_i, hd)
	# Pre-bend so FootIK's pole points forward and the knees show from the rear camera.
	if depth > 0.02:
		for side in 2:
			if _up[side] < 0 or _knee[side] < 0:
				continue
			var splay := 0.32 * depth * (1.0 if side == 0 else -1.0)
			var up := skel.get_bone_pose(_up[side])
			up.basis = up.basis * Basis(Vector3.RIGHT, 1.05 * depth) * Basis(Vector3.FORWARD, splay)
			skel.set_bone_pose(_up[side], up)
			var kn := skel.get_bone_pose(_knee[side])
			kn.basis = kn.basis * Basis(Vector3.RIGHT, -1.35 * depth)
			skel.set_bone_pose(_knee[side], kn)
		skel.force_update_all_bone_transforms()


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
