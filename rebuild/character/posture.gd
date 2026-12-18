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
	_crouch = lerpf(_crouch, 1.0 if crouch_want else 0.0, 1.0 - exp(-delta / 0.14))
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
	if _hips >= 0 and _crouch > 0.004:
		var hp := skel.get_bone_pose(_hips)
		hp.origin.y -= (0.18 * _crouch) / Constants.MODEL_SCALE
		skel.set_bone_pose(_hips, hp)
	if _spine >= 0:
		var sp := skel.get_bone_pose(_spine)
		var lean := breath + _crouch * 0.42
		sp.basis = sp.basis * Basis(Vector3.RIGHT, lean) * Basis(Vector3(0, 0, 1), sway + step) * Basis(Vector3.UP, _chest)
		skel.set_bone_pose(_spine, sp)
	if _spine2 >= 0:
		var s2 := skel.get_bone_pose(_spine2)
		s2.basis = s2.basis * Basis(Vector3.UP, _chest * 0.65) * Basis(Vector3.RIGHT, breath * 0.45)
		skel.set_bone_pose(_spine2, s2)
	if _head_i >= 0:
		var hd := skel.get_bone_pose(_head_i)
		# The chest leans in a crouch. The head tips back so the eyes stay up.
		hd.basis = hd.basis * Basis(Vector3.UP, _head) * Basis(Vector3.RIGHT, -breath * 0.8 - _crouch * 0.14)
		skel.set_bone_pose(_head_i, hd)


func _bind(skel: Skeleton3D) -> void:
	if _spine >= 0 or _head_i >= 0:
		return
	_hips = skel.find_bone("mixamorig_Hips")
	_spine = skel.find_bone("mixamorig_Spine")
	_spine2 = skel.find_bone("mixamorig_Spine2")
	_head_i = skel.find_bone("mixamorig_Head")
