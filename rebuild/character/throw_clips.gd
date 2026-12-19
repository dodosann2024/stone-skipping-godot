extends RefCounted
## Retarget CMU 124_02 onto the mixamorig boy.
## World-space rest-pose quaternion retarget. No hand-guessed throw Eulers.
## The baked clips play from AnimationPlayer. Nothing here solves the arm.
## 124_02 is a baseball pitch. The bake keeps the post-kick coil, stride and
## hip whip, then drops the arm slot to a low sidearm.

const DUR := 1.40
const RELEASE := 0.58
const FPS := 60.0
const READY_LEN := 2.40
const BVH_PATH := "res://assets/mocap/124_02.bvh"
const BAKED_PATH := "res://character/throw_mocap.res"

## Source frames on the 120 fps clip, after the leg-kick.
## Frame 388: left foot is down, right hand is still back, shoulders opening.
## Frame 407 is peak wrist speed. Frame 410 is the forward seaward extension.
## Phase 0.58 sits on frame 410. Follow 446 is the cross-body finish.
const FRAME_READY := 388
const FRAME_PEAK := 410
const FRAME_FOLLOW := 446
const FRAME_IDLE_A := 384
const FRAME_IDLE_B := 392

const MAP := {
	"Hips": "mixamorig_Hips",
	"LowerBack": "mixamorig_Spine",
	"Spine": "mixamorig_Spine1",
	"Spine1": "mixamorig_Spine2",
	"Neck": "mixamorig_Neck",
	"Head": "mixamorig_Head",
	"LeftShoulder": "mixamorig_LeftShoulder",
	"LeftArm": "mixamorig_LeftArm",
	"LeftForeArm": "mixamorig_LeftForeArm",
	"LeftHand": "mixamorig_LeftHand",
	"RightShoulder": "mixamorig_RightShoulder",
	"RightArm": "mixamorig_RightArm",
	"RightForeArm": "mixamorig_RightForeArm",
	"RightHand": "mixamorig_RightHand",
	"LeftUpLeg": "mixamorig_LeftUpLeg",
	"LeftLeg": "mixamorig_LeftLeg",
	"LeftFoot": "mixamorig_LeftFoot",
	"LeftToeBase": "mixamorig_LeftToeBase",
	"RightUpLeg": "mixamorig_RightUpLeg",
	"RightLeg": "mixamorig_RightLeg",
	"RightFoot": "mixamorig_RightFoot",
	"RightToeBase": "mixamorig_RightToeBase",
}


static func build(player: AnimationPlayer, skel: Skeleton3D) -> void:
	if player == null or skel == null:
		return
	var libs := player.get_animation_library_list()
	if libs.is_empty():
		return
	var lib := player.get_animation_library(libs[0])
	var baked := _load_baked()
	if baked == null:
		baked = bake_library(player, skel)
	if baked == null:
		push_warning("throw mocap bake failed")
		return
	for clip_name in ["throw_stand", "throw_stand_ready", "throw_crouch", "throw_crouch_ready"]:
		if not baked.has_animation(clip_name):
			continue
		_put(lib, clip_name, baked.get_animation(clip_name))
	print("THROW_CLIPS throw_crouch throw_crouch_ready throw_stand throw_stand_ready release=%.2f mocap=124_02 peak=%d" % [RELEASE, FRAME_PEAK])


static func bake_library(player: AnimationPlayer, skel: Skeleton3D) -> AnimationLibrary:
	var idle_name := _find(player, "idle")
	if idle_name == "":
		push_warning("throw clips missing idle")
		return null
	var idle := player.get_animation(idle_name)
	var bvh := _Bvh.new()
	if not bvh.load_file(BVH_PATH):
		push_warning("throw mocap missing " + BVH_PATH)
		return null
	var baker := _Baker.new()
	baker.setup(skel, idle, bvh)
	var lib := AnimationLibrary.new()
	for crouch in [false, true]:
		var throw_name := "throw_crouch" if crouch else "throw_stand"
		var ready_name := throw_name + "_ready"
		var thrown: Animation = baker.bake_throw(crouch)
		var ready: Animation = baker.bake_ready(crouch)
		lib.add_animation(throw_name, thrown)
		lib.add_animation(ready_name, ready)
	return lib


static func _load_baked() -> AnimationLibrary:
	if not ResourceLoader.exists(BAKED_PATH):
		return null
	var res := load(BAKED_PATH)
	if res is AnimationLibrary:
		return res
	return null


static func _find(player: AnimationPlayer, suffix: String) -> String:
	for n in player.get_animation_list():
		var s := str(n)
		if s == suffix or s.ends_with("/" + suffix):
			return s
	return ""


static func _put(lib: AnimationLibrary, clip_name: String, anim: Animation) -> void:
	if lib.has_animation(clip_name):
		lib.remove_animation(clip_name)
	lib.add_animation(clip_name, anim)


class _Bvh:
	var names: PackedStringArray = []
	var parent: PackedInt32Array = []
	var offset: Array[Vector3] = []
	var channels: Array = []
	var frames: Array = []
	var dt := 1.0 / 120.0
	var index := {}

	func load_file(path: String) -> bool:
		if not FileAccess.file_exists(path):
			return false
		var text := FileAccess.get_file_as_string(path)
		if text == "":
			return false
		var lines := text.split("\n")
		var stack: Array[int] = []
		var i := 0
		while i < lines.size():
			var line := lines[i].strip_edges()
			if line.begins_with("ROOT") or line.begins_with("JOINT"):
				var nm := line.split(" ", false)[1]
				var p := stack[-1] if stack.size() > 0 else -1
				index[nm] = names.size()
				names.append(nm)
				parent.append(p)
				offset.append(Vector3.ZERO)
				channels.append([])
				stack.append(names.size() - 1)
			elif line.begins_with("End Site"):
				var p2 := stack[-1]
				var nm2 := names[p2] + "_end"
				index[nm2] = names.size()
				names.append(nm2)
				parent.append(p2)
				offset.append(Vector3.ZERO)
				channels.append([])
				stack.append(names.size() - 1)
			elif line.begins_with("OFFSET"):
				var bits := line.split(" ", false)
				offset[stack[-1]] = Vector3(float(bits[1]), float(bits[2]), float(bits[3]))
			elif line.begins_with("CHANNELS"):
				var bits2 := line.split(" ", false)
				var n := int(bits2[1])
				var ch: Array[String] = []
				for k in n:
					ch.append(bits2[2 + k])
				channels[stack[-1]] = ch
			elif line == "}":
				if stack.size() > 0:
					stack.pop_back()
			elif line.begins_with("MOTION"):
				i += 1
				break
			i += 1
		if i + 1 >= lines.size():
			return false
		var frame_count := int(lines[i].split(" ", false)[1])
		dt = float(lines[i + 1].split(" ", false)[-1])
		i += 2
		frames.clear()
		while i < lines.size() and frames.size() < frame_count:
			var row := lines[i].strip_edges()
			i += 1
			if row == "":
				continue
			var nums := row.split(" ", false)
			var vals: PackedFloat32Array = []
			for n in nums:
				vals.append(float(n))
			frames.append(vals)
		return frames.size() == frame_count

	func fk(frame: int) -> Array:
		var f := clampi(frame, 0, frames.size() - 1)
		var vals: PackedFloat32Array = frames[f]
		var world_q: Array[Quaternion] = []
		var world_p: Array[Vector3] = []
		world_q.resize(names.size())
		world_p.resize(names.size())
		var cursor := 0
		for i in names.size():
			var ch: Array = channels[i]
			if ch.is_empty():
				var p := parent[i]
				world_q[i] = world_q[p]
				world_p[i] = world_p[p] + Basis(world_q[p]) * offset[i]
				continue
			var t := offset[i]
			var rot: Array = []
			for c in ch:
				var v := vals[cursor]
				cursor += 1
				var cs := str(c)
				if cs.ends_with("position"):
					if cs.begins_with("X"):
						t.x = v
					elif cs.begins_with("Y"):
						t.y = v
					else:
						t.z = v
				else:
					rot.append([cs.substr(0, 1), v])
			# Empirical CMU order for this file: ZYX listing, R = Rz * Ry * Rx.
			var local_q := Quaternion.IDENTITY
			for k in range(rot.size() - 1, -1, -1):
				var axis := Vector3.RIGHT
				var letter := str(rot[k][0])
				if letter == "Y":
					axis = Vector3.UP
				elif letter == "Z":
					axis = Vector3.BACK
				local_q = Quaternion(axis, deg_to_rad(float(rot[k][1]))) * local_q
			var p := parent[i]
			if p < 0:
				world_q[i] = local_q
				world_p[i] = t
			else:
				world_q[i] = world_q[p] * local_q
				world_p[i] = world_p[p] + Basis(world_q[p]) * t
		return [world_q, world_p]


class _Baker:
	var skel: Skeleton3D
	var bvh: _Bvh
	var n := 0
	var par: Array[int] = []
	var names: PackedStringArray = []
	var id := {}
	var rest_q: Array[Quaternion] = []
	var rest_p: Array[Vector3] = []
	var rest_s: Array[Vector3] = []
	var bind_q: Array[Quaternion] = []
	var bind_p: Array[Vector3] = []
	var idle_q: Array[Quaternion] = []
	var idle_p: Array[Vector3] = []
	var src: Animation
	var prefix := "Armature/Skeleton3D:"
	var scale := 0.022
	var yaw := Basis.IDENTITY
	var ready_hip := Vector3.ZERO
	var mapped_src: Array[int] = []
	var stance_yaw := 0.0
	var stance_ready := false

	func setup(skeleton: Skeleton3D, idle: Animation, motion: _Bvh) -> void:
		skel = skeleton
		src = idle
		bvh = motion
		n = skel.get_bone_count()
		par.resize(n)
		rest_q.resize(n)
		rest_p.resize(n)
		rest_s.resize(n)
		bind_q.resize(n)
		bind_p.resize(n)
		idle_q.resize(n)
		idle_p.resize(n)
		mapped_src.resize(n)
		for i in n:
			par[i] = skel.get_bone_parent(i)
			names.append(skel.get_bone_name(i))
			id[names[i]] = i
			mapped_src[i] = -1
			var rest := skel.get_bone_rest(i)
			rest_q[i] = rest.basis.get_rotation_quaternion()
			rest_p[i] = rest.origin
			rest_s[i] = rest.basis.get_scale()
		for src_name in MAP.keys():
			var dst := str(MAP[src_name])
			if id.has(dst) and bvh.index.has(src_name):
				mapped_src[int(id[dst])] = int(bvh.index[src_name])
		_read_prefix()
		_apply_idle(0.25)
		for i in n:
			idle_q[i] = skel.get_bone_pose_rotation(i)
			idle_p[i] = skel.get_bone_pose_position(i)
		_build_bind()
		var rest_fk: Array = bvh.fk(0)
		var ready_fk: Array = bvh.fk(FRAME_READY)
		var hips_i := int(bvh.index["Hips"])
		ready_hip = ready_fk[1][hips_i]
		var mix_hip := skel.get_bone_global_rest(_bone("mixamorig_Hips")).origin
		scale = mix_hip.y / maxf(ready_hip.y, 1.0)
		_align_yaw(ready_fk)
		print("MOCAP_RETARGET scale=%.5f ready_hip=%s mix_hip=%s" % [scale, ready_hip, mix_hip])

	func bake_throw(crouch: bool) -> Animation:
		var anim := Animation.new()
		anim.length = DUR
		anim.loop_mode = Animation.LOOP_NONE
		var tracks := _tracks(anim)
		var steps := int(round(DUR * FPS))
		for step in steps + 1:
			var t := float(step) / FPS
			_pose_time(t, crouch)
			_insert(anim, tracks, t)
			_audit(t, crouch)
		return anim

	func bake_ready(crouch: bool) -> Animation:
		var anim := Animation.new()
		anim.length = READY_LEN
		anim.loop_mode = Animation.LOOP_LINEAR
		var tracks := _tracks(anim)
		var steps := int(round(READY_LEN * FPS))
		for step in steps + 1:
			var t := float(step) / FPS
			var u := 0.5 + 0.5 * sin(TAU * t / READY_LEN)
			var frame := int(round(lerpf(float(FRAME_IDLE_A), float(FRAME_IDLE_B), u)))
			_pose_frame(frame, crouch)
			_insert(anim, tracks, t)
		return anim

	func _pose_time(t: float, crouch: bool) -> void:
		var s := clampf(t, 0.0, DUR)
		if s <= RELEASE:
			var u := s / RELEASE
			var frame := lerpf(float(FRAME_READY), float(FRAME_PEAK), u)
			_pose_frame_f(frame, crouch)
		elif s <= 1.05:
			var u2 := (s - RELEASE) / (1.05 - RELEASE)
			var frame2 := lerpf(float(FRAME_PEAK), float(FRAME_FOLLOW), u2)
			_pose_frame_f(frame2, crouch)
		else:
			var u3 := smoothstep(1.05, DUR, s)
			_pose_frame(FRAME_FOLLOW, crouch)
			var q_follow: Array[Quaternion] = []
			var p_follow: Array[Vector3] = []
			q_follow.resize(n)
			p_follow.resize(n)
			for i in n:
				q_follow[i] = skel.get_bone_pose_rotation(i)
				p_follow[i] = skel.get_bone_pose_position(i)
			_pose_frame(FRAME_READY, crouch)
			for i in n:
				skel.set_bone_pose_rotation(i, q_follow[i].slerp(skel.get_bone_pose_rotation(i), u3))
				skel.set_bone_pose_position(i, p_follow[i].lerp(skel.get_bone_pose_position(i), u3))
			return

	func _pose_frame_f(frame: float, crouch: bool) -> void:
		var f0 := int(floor(frame))
		var f1 := mini(f0 + 1, bvh.frames.size() - 1)
		var u := frame - float(f0)
		_pose_frame(f0, crouch)
		if u < 0.001 or f1 == f0:
			return
		var q0: Array[Quaternion] = []
		var p0: Array[Vector3] = []
		q0.resize(n)
		p0.resize(n)
		for i in n:
			q0[i] = skel.get_bone_pose_rotation(i)
			p0[i] = skel.get_bone_pose_position(i)
		_pose_frame(f1, crouch)
		for i in n:
			skel.set_bone_pose_rotation(i, q0[i].slerp(skel.get_bone_pose_rotation(i), u))
			skel.set_bone_pose_position(i, p0[i].lerp(skel.get_bone_pose_position(i), u))

	func _pose_frame(frame: int, crouch: bool) -> void:
		var fk: Array = bvh.fk(frame)
		var src_q: Array = fk[0]
		var src_p: Array = fk[1]
		var rest_fk: Array = bvh.fk(0)
		var rest_src_q: Array = rest_fk[0]
		var world_q: Array[Quaternion] = []
		var world_p: Array[Vector3] = []
		world_q.resize(n)
		world_p.resize(n)
		for i in n:
			skel.set_bone_pose_rotation(i, idle_q[i])
			skel.set_bone_pose_position(i, idle_p[i])
			skel.set_bone_pose_scale(i, rest_s[i])
		for i in n:
			var local_q := bind_q[i]
			var local_p := bind_p[i]
			var si := mapped_src[i]
			if si >= 0:
				var delta: Quaternion = yaw_q() * src_q[si] * rest_src_q[si].inverse() * yaw_q().inverse()
				var target_world := delta * bind_q_world(i)
				var parent_world := Quaternion.IDENTITY
				if par[i] >= 0:
					parent_world = world_q[par[i]]
				local_q = parent_world.inverse() * target_world
			if names[i] == "mixamorig_Hips":
				var hp: Vector3 = src_p[si]
				var delta_h := yaw * ((hp - ready_hip) * scale)
				local_p = rest_p[i] + delta_h
			world_q[i] = local_q if par[i] < 0 else world_q[par[i]] * local_q
			var parent_p := Vector3.ZERO
			var parent_basis := Basis.IDENTITY
			if par[i] >= 0:
				parent_p = world_p[par[i]]
				parent_basis = Basis(world_q[par[i]])
			world_p[i] = parent_p + parent_basis * local_p
			skel.set_bone_pose_rotation(i, local_q)
			skel.set_bone_pose_position(i, local_p)
		_fingers(frame)
		if crouch:
			_crouch()
		skel.force_update_all_bone_transforms()
		_sideways()
		skel.force_update_all_bone_transforms()
		_sidearm_slot(crouch, frame)
		skel.force_update_all_bone_transforms()

	func yaw_q() -> Quaternion:
		return yaw.get_rotation_quaternion()

	func bind_q_world(i: int) -> Quaternion:
		var q := bind_q[i]
		var p := par[i]
		while p >= 0:
			q = bind_q[p] * q
			p = par[p]
		return q

	func _build_bind() -> void:
		var rest_fk: Array = bvh.fk(0)
		var src_p: Array = rest_fk[1]
		# Start from the Mixamo rest pose, then swing each mapped bone onto the
		# BVH T-pose direction so the later world delta has a matching bind.
		for i in n:
			bind_q[i] = rest_q[i]
			bind_p[i] = rest_p[i]
		for i in n:
			var si := mapped_src[i]
			if si < 0:
				continue
			var child_src := _src_child(si)
			var child_dst := _dst_child(i)
			if child_src < 0 or child_dst < 0:
				continue
			var dst_from := _bind_world_p(i)
			var dst_to := _bind_world_p(child_dst)
			var src_dir: Vector3 = src_p[child_src] - src_p[si]
			if src_dir.length_squared() < 1e-8 or dst_from.distance_squared_to(dst_to) < 1e-8:
				continue
			var swing := _swing(dst_to - dst_from, src_dir)
			_rotate_bind_world(i, swing)
			var twist_src := _src_twist(si, src_p)
			var twist_dst := _dst_twist(i)
			if twist_src.length_squared() > 1e-6 and twist_dst.length_squared() > 1e-6:
				var axis := src_dir.normalized()
				var a := _project(twist_dst, axis)
				var b := _project(twist_src, axis)
				if a.length_squared() > 1e-6 and b.length_squared() > 1e-6:
					var ang := a.normalized().signed_angle_to(b.normalized(), axis)
					_rotate_bind_world(i, Quaternion(axis, ang))

	func _src_child(si: int) -> int:
		var nm := bvh.names[si]
		var prefer := {
			"Hips": "LowerBack",
			"LowerBack": "Spine",
			"Spine": "Spine1",
			"Spine1": "Neck",
			"Neck": "Neck1",
			"Neck1": "Head",
			"Head": "Head_end",
			"LeftShoulder": "LeftArm",
			"LeftArm": "LeftForeArm",
			"LeftForeArm": "LeftHand",
			"LeftHand": "LeftFingerBase",
			"RightShoulder": "RightArm",
			"RightArm": "RightForeArm",
			"RightForeArm": "RightHand",
			"RightHand": "RightFingerBase",
			"LeftUpLeg": "LeftLeg",
			"LeftLeg": "LeftFoot",
			"LeftFoot": "LeftToeBase",
			"LeftToeBase": "LeftToeBase_end",
			"RightUpLeg": "RightLeg",
			"RightLeg": "RightFoot",
			"RightFoot": "RightToeBase",
			"RightToeBase": "RightToeBase_end",
		}
		if prefer.has(nm) and bvh.index.has(prefer[nm]):
			return int(bvh.index[prefer[nm]])
		for j in bvh.names.size():
			if bvh.parent[j] == si:
				return j
		return -1

	func _dst_child(i: int) -> int:
		var nm := names[i]
		var prefer := {
			"mixamorig_Hips": "mixamorig_Spine",
			"mixamorig_Spine": "mixamorig_Spine1",
			"mixamorig_Spine1": "mixamorig_Spine2",
			"mixamorig_Spine2": "mixamorig_Neck",
			"mixamorig_Neck": "mixamorig_Head",
			"mixamorig_Head": "mixamorig_HeadTop_End",
			"mixamorig_LeftShoulder": "mixamorig_LeftArm",
			"mixamorig_LeftArm": "mixamorig_LeftForeArm",
			"mixamorig_LeftForeArm": "mixamorig_LeftHand",
			"mixamorig_LeftHand": "mixamorig_LeftHandMiddle1",
			"mixamorig_RightShoulder": "mixamorig_RightArm",
			"mixamorig_RightArm": "mixamorig_RightForeArm",
			"mixamorig_RightForeArm": "mixamorig_RightHand",
			"mixamorig_RightHand": "mixamorig_RightHandMiddle1",
			"mixamorig_LeftUpLeg": "mixamorig_LeftLeg",
			"mixamorig_LeftLeg": "mixamorig_LeftFoot",
			"mixamorig_LeftFoot": "mixamorig_LeftToeBase",
			"mixamorig_LeftToeBase": "mixamorig_LeftToe_End",
			"mixamorig_RightUpLeg": "mixamorig_RightLeg",
			"mixamorig_RightLeg": "mixamorig_RightFoot",
			"mixamorig_RightFoot": "mixamorig_RightToeBase",
			"mixamorig_RightToeBase": "mixamorig_RightToe_End",
		}
		if prefer.has(nm) and id.has(prefer[nm]):
			return int(id[prefer[nm]])
		for j in n:
			if par[j] == i:
				return j
		return -1

	func _src_twist(si: int, src_p: Array) -> Vector3:
		var nm := bvh.names[si]
		if nm == "Hips" or nm == "LowerBack" or nm == "Spine" or nm == "Spine1":
			if bvh.index.has("LeftUpLeg") and bvh.index.has("RightUpLeg"):
				return src_p[int(bvh.index["LeftUpLeg"])] - src_p[int(bvh.index["RightUpLeg"])]
		if nm == "LeftArm" or nm == "RightArm" or nm == "LeftForeArm" or nm == "RightForeArm":
			return Vector3.UP
		if nm.ends_with("UpLeg") or nm.ends_with("Leg"):
			return Vector3.FORWARD
		return Vector3.ZERO

	func _dst_twist(i: int) -> Vector3:
		var nm := names[i]
		if nm == "mixamorig_Hips" or nm.begins_with("mixamorig_Spine"):
			var l := _bone("mixamorig_LeftUpLeg")
			var r := _bone("mixamorig_RightUpLeg")
			if l >= 0 and r >= 0:
				return _bind_world_p(l) - _bind_world_p(r)
		if nm.ends_with("Arm") or nm.ends_with("ForeArm"):
			return Vector3.UP
		if nm.ends_with("UpLeg") or nm.ends_with("Leg"):
			return Vector3.FORWARD
		return Vector3.ZERO

	func _align_yaw(ready_fk: Array) -> void:
		var src_p: Array = ready_fk[1]
		var hips := int(bvh.index["Hips"])
		var hand := int(bvh.index["RightHand"])
		# Release travels +Z in this clip. Keep that heading on skeleton +Z.
		var peak: Array = bvh.fk(FRAME_PEAK)
		var prev: Array = bvh.fk(FRAME_PEAK - 1)
		var vel: Vector3 = peak[1][hand] - prev[1][hand]
		vel.y = 0.0
		if vel.length_squared() < 1e-6:
			vel = Vector3.FORWARD
		var from := vel.normalized()
		# Mixamo skeleton faces +Z. Godot FORWARD is -Z, which would flip the throw.
		var to := Vector3(0.0, 0.0, 1.0)
		var ang := from.signed_angle_to(to, Vector3.UP)
		yaw = Basis(Vector3.UP, ang)
		print("MOCAP_YAW deg=%.2f ready_lsh=%s" % [rad_to_deg(ang), src_p[int(bvh.index["LeftArm"])] - src_p[hips]])

	func _sidearm_slot(crouch: bool, frame: int) -> void:
		# Keep the 124_02 coil, stride, hip whip and elbow. Lay the throwing
		# arm into a horizontal waist slot. Do not swing it down beside the thigh.
		var lean := 26.0 if crouch else 28.0
		_lean_throw_side(lean)
		_drop_throw_shoulder(8.0 if crouch else 8.0)
		var hips_y := skel.get_bone_global_pose(_bone("mixamorig_Hips")).origin.y
		var waist := hips_y + (0.04 if crouch else 0.06)
		_level_arm("mixamorig_RightArm", "mixamorig_RightHand", waist)
		# Ready keeps the left arm aimed seaward. Through the whip it drops
		# as the counterweight instead of staying up like a pitcher's glove.
		var lsh_y := skel.get_bone_global_pose(_bone("mixamorig_LeftArm")).origin.y
		var pull := smoothstep(float(FRAME_READY), float(FRAME_PEAK), float(frame))
		_level_arm("mixamorig_LeftArm", "mixamorig_LeftHand", lerpf(lsh_y, hips_y + 0.16, pull))

	func _drop_throw_shoulder(deg: float) -> void:
		var sh := _bone("mixamorig_RightShoulder")
		var arm := _bone("mixamorig_RightArm")
		var hand := _bone("mixamorig_RightHand")
		if sh < 0 or arm < 0 or hand < 0:
			return
		skel.force_update_all_bone_transforms()
		var shp := skel.get_bone_global_pose(sh).origin
		var hp := skel.get_bone_global_pose(hand).origin
		var limb := hp - shp
		var horiz := Vector3(limb.x, 0.0, limb.z)
		if horiz.length_squared() < 1e-5:
			return
		var axis := horiz.normalized().cross(Vector3.UP)
		if axis.length_squared() < 1e-6:
			return
		axis = axis.normalized()
		var probe := Quaternion(axis, deg_to_rad(deg)) * limb
		if probe.y > limb.y:
			axis = -axis
		_rotate_world_axis(sh, axis, deg)
		skel.force_update_all_bone_transforms()

	func _lean_throw_side(deg: float) -> void:
		var spine := _bone("mixamorig_Spine")
		var lsh := skel.get_bone_global_pose(_bone("mixamorig_LeftArm")).origin
		var rsh := skel.get_bone_global_pose(_bone("mixamorig_RightArm")).origin
		var hips := skel.get_bone_global_pose(_bone("mixamorig_Hips")).origin
		var chest := (lsh + rsh) * 0.5
		var up := chest - hips
		var right := rsh - lsh
		right.y = 0.0
		if spine < 0 or up.length_squared() < 1e-6 or right.length_squared() < 1e-6:
			return
		# Axis along the throw-side lean: rotating up toward the right shoulder.
		var axis := up.normalized().cross(right.normalized())
		if axis.length_squared() < 1e-6:
			return
		axis = axis.normalized()
		var leaned := Quaternion(axis, deg_to_rad(deg)) * up
		if (leaned - up).dot(right) < 0.0:
			axis = -axis
		_rotate_world_axis(spine, axis, deg)
		skel.force_update_all_bone_transforms()

	func _level_arm(arm_name: String, hand_name: String, target_y: float) -> void:
		var arm_i := _bone(arm_name)
		var hand_i := _bone(hand_name)
		if arm_i < 0 or hand_i < 0:
			return
		# A bent elbow means the shoulder-to-hand pitch is not the upper-arm pitch.
		# Re-measure after each swing so a raised forearm still comes down.
		for _pass in 8:
			skel.force_update_all_bone_transforms()
			var shp := skel.get_bone_global_pose(arm_i).origin
			var hp := skel.get_bone_global_pose(hand_i).origin
			if absf(hp.y - target_y) <= 0.008:
				return
			var limb := hp - shp
			var horiz := Vector3(limb.x, 0.0, limb.z)
			if horiz.length_squared() < 1e-5:
				var lsh := skel.get_bone_global_pose(_bone("mixamorig_LeftArm")).origin
				var rsh := skel.get_bone_global_pose(_bone("mixamorig_RightArm")).origin
				horiz = (rsh - lsh) if arm_name.begins_with("mixamorig_Right") else (lsh - rsh)
				horiz.y = 0.0
			if horiz.length_squared() < 1e-6:
				return
			# Pitch in the vertical plane of the current reach. A hand that is back
			# stays back, and a hand that is seaward stays seaward.
			var axis := horiz.normalized().cross(Vector3.UP)
			if axis.length_squared() < 1e-6:
				return
			axis = axis.normalized()
			var reach := maxf(limb.length(), 0.04)
			var want_dy := clampf(target_y - shp.y, -reach * 0.92, reach * 0.92)
			var horiz_len := maxf(horiz.length(), 0.02)
			var cur := atan2(limb.y, horiz_len)
			var want := atan2(want_dy, horiz_len)
			var delta := clampf(rad_to_deg(want - cur), -16.0, 16.0)
			if absf(delta) < 0.4:
				delta = -2.0 if hp.y > target_y else 2.0
			var probe := Quaternion(axis, deg_to_rad(signf(delta))) * limb
			if (probe.y - limb.y) * (target_y - hp.y) < 0.0:
				axis = -axis
			_rotate_world_axis(arm_i, axis, delta)

	func _rotate_world_axis(bone: int, axis: Vector3, deg: float) -> void:
		if bone < 0 or absf(deg) < 0.01 or axis.length_squared() < 1e-8:
			return
		var world_q := skel.get_bone_global_pose(bone).basis.get_rotation_quaternion()
		_set_world_q(bone, Quaternion(axis.normalized(), deg_to_rad(deg)) * world_q)

	func _sideways() -> void:
		# 124_02 coils side-on after the leg kick, but the shoulder line is still
		# short of a skip stance. Yaw the body once, keep the mocap arm world
		# rotations so the elbow stays on the recorded bend, and put the feet
		# back on the same patch of deck.
		if not stance_ready:
			_measure_stance()
		if absf(stance_yaw) < 0.01:
			return
		var arm_q := {}
		for bone_name in [
			"mixamorig_LeftArm", "mixamorig_LeftForeArm", "mixamorig_LeftHand",
			"mixamorig_RightArm", "mixamorig_RightForeArm", "mixamorig_RightHand",
		]:
			var bi := _bone(bone_name)
			if bi >= 0:
				arm_q[bone_name] = skel.get_bone_global_pose(bi).basis.get_rotation_quaternion()
		var lf := skel.get_bone_global_pose(_bone("mixamorig_LeftFoot")).origin
		var rf := skel.get_bone_global_pose(_bone("mixamorig_RightFoot")).origin
		var feet := (lf + rf) * 0.5
		var hips := _bone("mixamorig_Hips")
		_set_world_q(hips, Quaternion(Vector3.UP, stance_yaw) * skel.get_bone_global_pose(hips).basis.get_rotation_quaternion())
		skel.force_update_all_bone_transforms()
		var lf2 := skel.get_bone_global_pose(_bone("mixamorig_LeftFoot")).origin
		var rf2 := skel.get_bone_global_pose(_bone("mixamorig_RightFoot")).origin
		var slip := feet - (lf2 + rf2) * 0.5
		slip.y = 0.0
		var hp := skel.get_bone_pose_position(hips)
		var parent_i := par[hips]
		if parent_i >= 0:
			slip = skel.get_bone_global_pose(parent_i).basis.inverse() * slip
		skel.set_bone_pose_position(hips, hp + slip)
		skel.force_update_all_bone_transforms()
		for bone_name in [
			"mixamorig_LeftArm", "mixamorig_LeftForeArm", "mixamorig_LeftHand",
			"mixamorig_RightArm", "mixamorig_RightForeArm", "mixamorig_RightHand",
		]:
			if arm_q.has(bone_name):
				_set_world_q(_bone(bone_name), arm_q[bone_name])
				skel.force_update_all_bone_transforms()

	func _measure_stance() -> void:
		stance_ready = true
		var lsh := skel.get_bone_global_pose(_bone("mixamorig_LeftArm")).origin
		var rsh := skel.get_bone_global_pose(_bone("mixamorig_RightArm")).origin
		# Left shoulder toward the throw means the shoulder line itself runs seaward.
		var dir := lsh - rsh
		dir.y = 0.0
		if dir.length_squared() < 1e-6:
			stance_yaw = 0.0
			return
		stance_yaw = dir.normalized().signed_angle_to(Vector3(0.0, 0.0, 1.0), Vector3.UP)
		print("MOCAP_SIDEWAYS deg=%.1f" % rad_to_deg(stance_yaw))

	func _set_world_q(bone: int, world_q: Quaternion) -> void:
		if bone < 0:
			return
		var parent_q := Quaternion.IDENTITY
		if par[bone] >= 0:
			parent_q = skel.get_bone_global_pose(par[bone]).basis.get_rotation_quaternion()
		skel.set_bone_pose_rotation(bone, parent_q.inverse() * world_q)

	func _crouch() -> void:
		var hips := _bone("mixamorig_Hips")
		if hips >= 0:
			var hp := skel.get_bone_pose_position(hips)
			hp.y -= 0.11
			skel.set_bone_pose_position(hips, hp)
		# Deeper knees, wide stance. Do not pitch the chest onto the boards.
		_add_local("mixamorig_LeftUpLeg", Vector3.RIGHT, 32.0)
		_add_local("mixamorig_RightUpLeg", Vector3.RIGHT, 32.0)
		_add_local("mixamorig_LeftLeg", Vector3.RIGHT, -52.0)
		_add_local("mixamorig_RightLeg", Vector3.RIGHT, -52.0)
		_add_local("mixamorig_Spine", Vector3.RIGHT, 4.0)
		_add_local("mixamorig_Spine1", Vector3.RIGHT, 2.0)

	func _fingers(frame: int) -> void:
		var curl := 0.72
		var t := _frame_to_time(frame)
		if t >= 0.54 and t < 1.05:
			curl = 0.0 if t >= 0.62 else clampf(1.0 - (t - 0.54) / 0.08, 0.0, 1.0)
		elif t >= 1.05:
			curl = lerpf(0.0, 0.72, smoothstep(1.05, 1.40, t))
		for i in n:
			if names[i].contains("Hand") and names[i] != "mixamorig_LeftHand" and names[i] != "mixamorig_RightHand":
				skel.set_bone_pose_rotation(i, idle_q[i])
		if curl < 0.02:
			return
		_bend_finger("mixamorig_RightHandIndex1", 0.32 * curl)
		_bend_finger("mixamorig_RightHandIndex2", 1.05 * curl)
		_bend_finger("mixamorig_RightHandIndex3", 0.62 * curl)
		_bend_finger("mixamorig_RightHandMiddle1", 1.15 * curl)
		_bend_finger("mixamorig_RightHandMiddle2", 1.28 * curl)
		_bend_finger("mixamorig_RightHandMiddle3", 0.88 * curl)
		_bend_finger("mixamorig_RightHandRing1", 0.72 * curl)
		_bend_finger("mixamorig_RightHandRing2", 0.84 * curl)
		_bend_finger("mixamorig_RightHandRing3", 0.58 * curl)
		_bend_finger("mixamorig_RightHandPinky1", 0.42 * curl)
		_bend_finger("mixamorig_RightHandPinky2", 0.55 * curl)
		_bend_finger("mixamorig_RightHandPinky3", 0.38 * curl)
		_bend_finger("mixamorig_RightHandThumb1", -0.42 * curl)
		_bend_finger("mixamorig_RightHandThumb2", -0.58 * curl)
		_bend_finger("mixamorig_RightHandThumb3", -0.36 * curl)

	func _frame_to_time(frame: int) -> float:
		if frame <= FRAME_READY:
			return 0.0
		if frame <= FRAME_PEAK:
			return RELEASE * float(frame - FRAME_READY) / float(FRAME_PEAK - FRAME_READY)
		if frame <= FRAME_FOLLOW:
			return RELEASE + (1.05 - RELEASE) * float(frame - FRAME_PEAK) / float(FRAME_FOLLOW - FRAME_PEAK)
		return 1.05

	func _bend_finger(bone_name: String, ang: float) -> void:
		var bone := _bone(bone_name)
		if bone < 0:
			return
		skel.set_bone_pose_rotation(bone, idle_q[bone] * Quaternion(Vector3.RIGHT, ang))

	func _add_local(bone_name: String, axis: Vector3, deg: float) -> void:
		var bone := _bone(bone_name)
		if bone < 0:
			return
		skel.set_bone_pose_rotation(bone, skel.get_bone_pose_rotation(bone) * Quaternion(axis, deg_to_rad(deg)))

	func _rotate_bind_world(i: int, swing: Quaternion) -> void:
		if swing.is_equal_approx(Quaternion.IDENTITY):
			return
		var world := bind_q_world(i)
		var target := swing * world
		var parent_world := Quaternion.IDENTITY
		if par[i] >= 0:
			parent_world = bind_q_world(par[i])
		bind_q[i] = parent_world.inverse() * target

	func _bind_world_p(i: int) -> Vector3:
		var p := bind_p[i]
		var q := bind_q[i]
		var idx := i
		while par[idx] >= 0:
			idx = par[idx]
			p = bind_p[idx] + Basis(bind_q[idx]) * p
			q = bind_q[idx] * q
		return p

	func _swing(from: Vector3, to: Vector3) -> Quaternion:
		var a := from.normalized()
		var b := to.normalized()
		var d := clampf(a.dot(b), -1.0, 1.0)
		if d > 0.9995:
			return Quaternion.IDENTITY
		if d < -0.9995:
			var axis := a.cross(Vector3.UP)
			if axis.length_squared() < 1e-6:
				axis = a.cross(Vector3.RIGHT)
			return Quaternion(axis.normalized(), PI)
		return Quaternion(a, b)

	func _project(v: Vector3, axis: Vector3) -> Vector3:
		return v - axis * v.dot(axis)

	func _tracks(anim: Animation) -> Dictionary:
		var rot_track: Array[int] = []
		var pos_track: Array[int] = []
		rot_track.resize(n)
		pos_track.resize(n)
		for i in n:
			rot_track[i] = -1
			pos_track[i] = -1
		for i in src.get_track_count():
			var path := str(src.track_get_path(i))
			var colon := path.rfind(":")
			var bone := path.substr(colon + 1) if colon >= 0 else path
			var bi: int = id.get(bone, -1)
			if bi < 0:
				continue
			var typ := src.track_get_type(i)
			var ti := anim.add_track(typ)
			anim.track_set_path(ti, src.track_get_path(i))
			anim.track_set_interpolation_type(ti, Animation.INTERPOLATION_LINEAR)
			if typ == Animation.TYPE_ROTATION_3D:
				rot_track[bi] = ti
			elif typ == Animation.TYPE_POSITION_3D:
				pos_track[bi] = ti
			elif typ == Animation.TYPE_SCALE_3D:
				anim.scale_track_insert_key(ti, 0.0, rest_s[bi])
		for i in n:
			if rot_track[i] >= 0:
				continue
			if not (mapped_src[i] >= 0 or names[i].contains("Hand")):
				continue
			var ti2 := anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(ti2, NodePath(prefix + names[i]))
			anim.track_set_interpolation_type(ti2, Animation.INTERPOLATION_LINEAR)
			rot_track[i] = ti2
		var hips := _bone("mixamorig_Hips")
		if hips >= 0 and pos_track[hips] < 0:
			var ti3 := anim.add_track(Animation.TYPE_POSITION_3D)
			anim.track_set_path(ti3, NodePath(prefix + "mixamorig_Hips"))
			anim.track_set_interpolation_type(ti3, Animation.INTERPOLATION_LINEAR)
			pos_track[hips] = ti3
		return {"rot": rot_track, "pos": pos_track}

	func _insert(anim: Animation, tracks: Dictionary, t: float) -> void:
		var rot_track: Array = tracks["rot"]
		var pos_track: Array = tracks["pos"]
		for i in n:
			if rot_track[i] >= 0:
				anim.rotation_track_insert_key(rot_track[i], t, skel.get_bone_pose_rotation(i))
			if pos_track[i] >= 0:
				anim.position_track_insert_key(pos_track[i], t, skel.get_bone_pose_position(i))

	func _audit(t: float, crouch: bool) -> void:
		var marks := {"ready": 0.0, "wind": 0.36, "whip": 0.48, "release": 0.58, "follow": 0.82}
		var tag := ""
		for k in marks:
			if absf(t - float(marks[k])) < 0.5 / FPS:
				tag = str(k)
		if tag == "":
			return
		skel.force_update_all_bone_transforms()
		var hand := skel.get_bone_global_pose(_bone("mixamorig_RightHand")).origin
		var elbow := skel.get_bone_global_pose(_bone("mixamorig_RightForeArm")).origin
		var shoulder := skel.get_bone_global_pose(_bone("mixamorig_RightArm")).origin
		var lsh := skel.get_bone_global_pose(_bone("mixamorig_LeftArm")).origin
		var hips := skel.get_bone_global_pose(_bone("mixamorig_Hips")).origin
		var lfoot := skel.get_bone_global_pose(_bone("mixamorig_LeftFoot")).origin
		var rfoot := skel.get_bone_global_pose(_bone("mixamorig_RightFoot")).origin
		var upper := elbow - shoulder
		var fore := hand - elbow
		var bend := 0.0
		if upper.length_squared() > 1e-6 and fore.length_squared() > 1e-6:
			bend = rad_to_deg(acos(clampf(upper.normalized().dot(fore.normalized()), -1.0, 1.0)))
		print("BAKE %s %s bend=%.0f hand=%s lsh=%s hips=%s feet=%.3f %.3f span=%.3f" % [
			"crouch" if crouch else "stand", tag, bend, hand, lsh, hips, lfoot.y, rfoot.y, lfoot.distance_to(rfoot),
		])

	func _read_prefix() -> void:
		for i in src.get_track_count():
			var path := str(src.track_get_path(i))
			var colon := path.rfind(":")
			if colon >= 0:
				prefix = path.substr(0, colon + 1)
				return

	func _apply_idle(t: float) -> void:
		for i in src.get_track_count():
			var path := str(src.track_get_path(i))
			var colon := path.rfind(":")
			var bone := path.substr(colon + 1) if colon >= 0 else path
			var bi := skel.find_bone(bone)
			if bi < 0:
				continue
			var typ := src.track_get_type(i)
			if typ == Animation.TYPE_ROTATION_3D:
				skel.set_bone_pose_rotation(bi, src.rotation_track_interpolate(i, t))
			elif typ == Animation.TYPE_POSITION_3D:
				skel.set_bone_pose_position(bi, src.position_track_interpolate(i, t))
			elif typ == Animation.TYPE_SCALE_3D:
				skel.set_bone_pose_scale(bi, src.scale_track_interpolate(i, t))

	func _bone(bone_name: String) -> int:
		return int(id.get(bone_name, -1))
