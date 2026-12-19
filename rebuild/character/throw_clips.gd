extends RefCounted
## Full-body sidearm clips for the mixamorig boy.
## Sampled at 60 Hz from the idle pose's local axes and baked into Animation
## resources. The throw plays from AnimationPlayer. Nothing here runs per frame.


const DUR := 1.40
const RELEASE := 0.58
const FPS := 60.0

const _FWD := Vector3(0, 0, 1)
const _RIGHT := Vector3(-1, 0, 0)


static func build(player: AnimationPlayer, skel: Skeleton3D) -> void:
	if player == null or skel == null:
		return
	var idle_name := _find(player, "idle")
	if idle_name == "":
		push_warning("throw clips missing idle")
		return
	var idle := player.get_animation(idle_name)
	var baker := _Baker.new()
	baker.setup(skel, idle)
	var libs := player.get_animation_library_list()
	if libs.is_empty():
		return
	var lib := player.get_animation_library(libs[0])
	for crouch in [false, true]:
		var throw_name := "throw_crouch" if crouch else "throw_stand"
		var ready_name := throw_name + "_ready"
		var thrown: Array = baker.bake_throw(crouch)
		var ready: Animation = baker.bake_ready(thrown[1])
		_put(lib, throw_name, thrown[0])
		_put(lib, ready_name, ready)
	print("THROW_CLIPS throw_crouch throw_crouch_ready throw_stand throw_stand_ready release=%.2f" % RELEASE)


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


class _Baker:
	var skel: Skeleton3D
	var n := 0
	var par: Array[int] = []
	var base_q: Array[Quaternion] = []
	var base_p: Array[Vector3] = []
	var base_s: Array[Vector3] = []
	var q: Array[Quaternion] = []
	var p: Array[Vector3] = []
	var scl: Array[Vector3] = []
	var cache: Array[Transform3D] = []
	var seen: Array[int] = []
	var gen := 1
	var id := {}
	var src: Animation
	var rot_track: Array[int] = []
	var pos_track: Array[int] = []
	var _l_ankle := Vector3.ZERO
	var _r_ankle := Vector3.ZERO
	var _r_toe_y := 0.0
	var _l_foot_basis := Basis.IDENTITY
	var _r_foot_basis := Basis.IDENTITY
	var _foot_sign := 1.0

	func setup(skeleton: Skeleton3D, idle: Animation) -> void:
		skel = skeleton
		src = idle
		n = skel.get_bone_count()
		par.resize(n)
		base_q.resize(n)
		base_p.resize(n)
		base_s.resize(n)
		q.resize(n)
		p.resize(n)
		scl.resize(n)
		cache.resize(n)
		seen.resize(n)
		rot_track.resize(n)
		pos_track.resize(n)
		for i in n:
			par[i] = skel.get_bone_parent(i)
			rot_track[i] = -1
			pos_track[i] = -1
			seen[i] = 0
			id[skel.get_bone_name(i)] = i
		_apply_idle(0.25)
		for i in n:
			base_q[i] = skel.get_bone_pose_rotation(i)
			base_p[i] = skel.get_bone_pose_position(i)
			base_s[i] = skel.get_bone_pose_scale(i)
		_reset()
		_l_ankle = _glob(_b("mixamorig_LeftFoot")).origin
		_r_ankle = _glob(_b("mixamorig_RightFoot")).origin
		_r_toe_y = _glob(_b("mixamorig_RightToeBase")).origin.y
		_l_foot_basis = _glob(_b("mixamorig_LeftFoot")).basis
		_r_foot_basis = _glob(_b("mixamorig_RightFoot")).basis
		_foot_sign = _probe_foot_sign()

	func bake_throw(crouch: bool) -> Array:
		var anim := Animation.new()
		anim.length = DUR
		anim.loop_mode = Animation.LOOP_NONE
		_tracks(anim)
		var steps := int(round(DUR * FPS))
		var ready: Array = []
		for step in steps + 1:
			var t := float(step) / FPS
			_pose_at(t, crouch)
			if step == 0:
				ready = [_snap_q(), _snap_p()]
			_insert(anim, t)
			_audit(t, crouch)
		return [anim, ready]

	func bake_ready(snap: Array) -> Animation:
		var anim := Animation.new()
		anim.length = 2.40
		anim.loop_mode = Animation.LOOP_LINEAR
		_tracks(anim)
		var rq: Array = snap[0]
		var rp: Array = snap[1]
		var steps := int(round(2.40 * FPS))
		var spine := _b("mixamorig_Spine")
		var hips := _b("mixamorig_Hips")
		for step in steps + 1:
			var t := float(step) / FPS
			var breath := sin(TAU * t / 2.40)
			for i in n:
				q[i] = rq[i]
				p[i] = rp[i]
			if spine >= 0:
				q[spine] = rq[spine] * Quaternion(Vector3.RIGHT, deg_to_rad(1.15) * breath)
			if hips >= 0:
				p[hips] = rp[hips] + Vector3(0.008 * breath, 0.003 * breath, 0.0)
			_insert(anim, t)
		return anim

	func _pose_at(t: float, crouch: bool) -> void:
		_reset()
		var s := clampf(t, 0.0, DUR)
		var hips := _b("mixamorig_Hips")
		var spine := _b("mixamorig_Spine")
		var spine1 := _b("mixamorig_Spine1")
		var spine2 := _b("mixamorig_Spine2")
		var neck := _b("mixamorig_Neck")
		var head := _b("mixamorig_Head")
		# Negative yaw takes the throwing shoulder back. Positive opens it toward the water.
		var hip_yaw := _curve(s, [[0.00, -0.15], [0.34, -0.08], [0.48, 0.05], [0.58, 0.18], [1.05, 0.06], [1.40, -0.15]])
		var sp_yaw := _curve(s, [[0.00, -0.06], [0.40, -0.14], [0.48, -0.10], [0.56, -0.04], [0.58, 0.04], [1.05, 0.02], [1.40, -0.06]])
		var sp1_yaw := _curve(s, [[0.00, -0.04], [0.42, -0.24], [0.50, -0.12], [0.58, 0.02], [1.05, 0.01], [1.40, -0.04]])
		var ch_yaw := _curve(s, [[0.00, -0.02], [0.44, -0.12], [0.52, -0.06], [0.62, 0.00], [1.05, 0.00], [1.40, -0.02]])
		var load := smoothstep(0.0, 0.36, s)
		var open := smoothstep(0.50, 1.05, s)
		var pitch := deg_to_rad(lerpf(lerpf(8.0, 12.0, load), 8.0, open))
		var roll := deg_to_rad(lerpf(lerpf(6.0, 11.0, load), 6.0, open))
		if hips >= 0:
			var drop := (0.045 if not crouch else 0.108) + (0.012 if not crouch else 0.02) * load
			drop = lerpf(drop, (0.040 if not crouch else 0.096), smoothstep(0.64, 1.05, s))
			drop = lerpf(drop, (0.045 if not crouch else 0.108), smoothstep(1.05, 1.40, s))
			var along := _curve(s, [[0.00, -0.01], [0.34, -0.045], [0.48, 0.02], [0.58, 0.055], [1.05, 0.03], [1.40, -0.01]])
			var lat := _curve(s, [[0.00, -0.01], [0.34, -0.028], [0.58, 0.016], [1.05, 0.0], [1.40, -0.01]])
			p[hips] = base_p[hips] + Vector3(lat, -drop, along)
			_local(hips, 0.0, hip_yaw, roll * 0.35)
		_local(spine, pitch * 0.62, sp_yaw, roll * 0.55)
		_local(spine1, pitch * 0.22, sp1_yaw, roll * 0.25)
		_local(spine2, pitch * 0.28, ch_yaw, roll * 0.20)
		var coil := smoothstep(0.0, 0.36, s) * (1.0 - smoothstep(0.42, 0.64, s))
		# The release reaches forward. The clavicle has to go with it or the vest
		# tears at the armpit once the elbow opens.
		var reach_k := smoothstep(0.44, 0.58, s) * (1.0 - smoothstep(0.92, 1.28, s))
		var rclav := _b("mixamorig_RightShoulder")
		var lclav := _b("mixamorig_LeftShoulder")
		_local(rclav, deg_to_rad(-14.0) * coil + deg_to_rad(9.0) * reach_k, deg_to_rad(-8.0) * coil + deg_to_rad(14.0) * reach_k, deg_to_rad(-18.0) * coil + deg_to_rad(8.0) * reach_k)
		_local(lclav, deg_to_rad(8.0) * coil + deg_to_rad(-4.0) * reach_k, deg_to_rad(6.0) * coil, deg_to_rad(12.0) * coil + deg_to_rad(-6.0) * reach_k)
		_dirty()
		_arms(s, crouch)
		_legs(s, crouch)
		_fingers(s)
		_face(neck, head, s)
		_dirty()

	func _arms(s: float, crouch: bool) -> void:
		var r_up := _b("mixamorig_RightArm")
		var r_mid := _b("mixamorig_RightForeArm")
		var r_end := _b("mixamorig_RightHand")
		var l_up := _b("mixamorig_LeftArm")
		var l_mid := _b("mixamorig_LeftForeArm")
		var l_end := _b("mixamorig_LeftHand")
		if r_up < 0 or r_end < 0:
			return
		_dirty()
		var shoulder: Vector3 = _glob(r_up).origin
		var lsh: Vector3 = _glob(l_up).origin
		# Windup stays coiled (~105°). The whip opens through ~75°. Release is a
		# low front-right sidearm, elbow about 30°, clear of the hip and vest.
		var theta := deg_to_rad(_curve(s, [
			[0.00, -62.0], [0.36, -128.0], [0.46, -78.0], [0.48, -58.0],
			[0.52, -44.0], [0.58, -34.0], [0.78, -16.0], [1.05, -8.0], [1.40, -62.0],
		]))
		var frac := _curve(s, [
			[0.00, 0.64], [0.36, 0.608], [0.46, 0.72], [0.48, 0.793],
			[0.52, 0.90], [0.58, 0.966], [0.78, 0.78], [1.05, 0.70], [1.40, 0.64],
		])
		var below := _curve(s, [
			[0.00, 0.14], [0.36, 0.17], [0.48, 0.10], [0.52, 0.07],
			[0.58, 0.05], [0.78, 0.06], [1.05, 0.05], [1.40, 0.14],
		])
		if not crouch:
			below = below * 0.82 + 0.02
		below /= Constants.MODEL_SCALE
		var l1 := shoulder.distance_to(_glob(r_mid).origin)
		var l2 := _glob(r_mid).origin.distance_to(_glob(r_end).origin)
		var reach := clampf(frac, 0.54, 0.985) * (l1 + l2)
		var hand := _on_arc(shoulder, theta, reach, shoulder.y - below)
		var chest: Vector3 = _glob(_b("mixamorig_Spine2")).origin
		if s >= 0.22 and s <= 0.48:
			# The arc can fold the hand into the vest. Keep the reach, and aim
			# further out along the shoulder and a little behind the hip.
			var k := smoothstep(0.22, 0.34, s) * (1.0 - smoothstep(0.42, 0.50, s))
			var rel := hand - shoulder
			var horiz := Vector3(rel.x, 0.0, rel.z)
			# Same coil length as the 105° windup, swung out to his right so
			# the right-rear camera sees the hand past the hip.
			# Bone lengths are short, so a deep drop leaves no horizontal reach
			# and the hand hides under the armpit. Hold ~105° and spend the
			# reach out to his right, a little behind the hip.
			var drop_mag := minf(absf(rel.y), 0.055)
			var reach_d := 0.148
			var horiz_len := sqrt(maxf(reach_d * reach_d - drop_mag * drop_mag, 0.004))
			var want := _RIGHT * horiz_len * 0.98 - _FWD * horiz_len * 0.10
			hand.y = shoulder.y - drop_mag
			var mixed := horiz.lerp(want, k)
			if mixed.length() > 0.001:
				hand = Vector3(shoulder.x + mixed.x, hand.y, shoulder.z + mixed.z)
		var reach_cap := reach
		if s >= 0.52 and s <= 1.20:
			hand = _push(hand, chest, 0.12, 0.16)
			hand = _cap(shoulder, hand, reach_cap)
		var lead := _curve(s, [[0.00, 0.40], [0.36, 0.55], [0.48, 0.95], [0.58, 0.20], [0.82, 0.14], [1.40, 0.40]])
		var pole_down := _curve(s, [[0.00, 0.55], [0.36, 0.18], [0.48, 0.40], [0.58, 0.10], [0.82, 0.04], [1.40, 0.55]])
		var outward := _curve(s, [[0.00, 0.55], [0.36, 1.65], [0.48, 0.95], [0.58, 0.55], [0.82, 0.70], [1.05, 0.55], [1.40, 0.55]])
		var pole := _dir(theta + lead) + _RIGHT * outward - Vector3.UP * pole_down
		_solve(r_up, r_mid, r_end, hand, pole)
		if s >= 0.52 and s <= 1.20:
			var elbow: Vector3 = _glob(r_mid).origin
			var hw: Vector3 = _glob(r_end).origin
			var midp := elbow.lerp(hw, 0.55)
			if _close(elbow, chest, 0.12) or _close(midp, chest, 0.14) or _close(hw, chest, 0.18):
				var rel := hand - shoulder
				var bent := minf(rel.length(), reach_cap)
				if rel.length_squared() > 1e-8:
					hand = shoulder + rel.normalized() * bent
				hand = _push(hand, chest, 0.12, 0.16)
				hand = _cap(shoulder, hand, reach_cap)
				pole = pole + _RIGHT * 0.8 + _FWD * 0.25
				_solve(r_up, r_mid, r_end, hand, pole)
		var flick := smoothstep(0.52, 0.60, s) * (1.0 - smoothstep(0.88, 1.15, s))
		if flick > 0.02 and r_mid >= 0:
			q[r_mid] = q[r_mid] * Quaternion(Vector3.UP, flick * 0.7)
			_dirty()
		var l_fwd := _curve(s, [[0.00, 0.22], [0.36, 0.46], [0.52, 0.10], [0.70, 0.08], [1.05, 0.10], [1.40, 0.22]])
		var l_out := _curve(s, [[0.00, 0.12], [0.36, 0.08], [0.52, 0.06], [1.05, 0.08], [1.40, 0.12]])
		var l_drop := _curve(s, [[0.00, 0.18], [0.36, 0.26], [0.52, 0.24], [1.05, 0.22], [1.40, 0.18]])
		var aim := lsh + _FWD * (l_fwd / Constants.MODEL_SCALE) - _RIGHT * (l_out / Constants.MODEL_SCALE) - Vector3.UP * (l_drop / Constants.MODEL_SCALE)
		var llen := lsh.distance_to(_glob(l_mid).origin) + _glob(l_mid).origin.distance_to(_glob(l_end).origin)
		var lrel := aim - lsh
		var ldist := lrel.length()
		var lreach := clampf(ldist, llen * 0.55, llen * 0.92)
		if ldist > 0.001:
			aim = lsh + lrel * (lreach / ldist)
		var lpole := _FWD * 0.35 - _RIGHT * 0.15 - Vector3.UP
		_solve(l_up, l_mid, l_end, aim, lpole)

	func _legs(s: float, _crouch: bool) -> void:
		var heel := smoothstep(0.54, 0.70, s) * (1.0 - smoothstep(1.08, 1.32, s))
		var l_up := _b("mixamorig_LeftUpLeg")
		var l_kn := _b("mixamorig_LeftLeg")
		var l_ft := _b("mixamorig_LeftFoot")
		var r_up := _b("mixamorig_RightUpLeg")
		var r_kn := _b("mixamorig_RightLeg")
		var r_ft := _b("mixamorig_RightFoot")
		var l_goal := _l_ankle + Vector3(0.012, 0.0, 0.045)
		var r_goal := _r_ankle + Vector3(-0.008, heel * 0.075, -0.03)
		_solve(l_up, l_kn, l_ft, l_goal, _FWD + Vector3(0.15, 0.35, 0.0))
		_solve(r_up, r_kn, r_ft, r_goal, _FWD + Vector3(-0.15, 0.35, 0.0))
		_flat_foot(l_ft, _l_foot_basis)
		_flat_foot(r_ft, _r_foot_basis)
		if heel > 0.02 and r_ft >= 0:
			var toe := _b("mixamorig_RightToeBase")
			var best := 0.0
			var err := 1.0
			for step in 10:
				var ang := deg_to_rad(float(step) * 7.0) * heel
				_flat_foot(r_ft, _r_foot_basis)
				q[r_ft] = q[r_ft] * Quaternion(Vector3.RIGHT, _foot_sign * ang)
				_dirty()
				var dy := absf(_glob(toe).origin.y - _r_toe_y)
				if dy < err:
					err = dy
					best = ang
			_flat_foot(r_ft, _r_foot_basis)
			q[r_ft] = q[r_ft] * Quaternion(Vector3.RIGHT, _foot_sign * best)
			_dirty()

	func _fingers(s: float) -> void:
		var curl := 0.72
		if s >= 0.54 and s < 1.05:
			curl = 0.0 if s >= 0.62 else clampf(1.0 - (s - 0.54) / 0.08, 0.0, 1.0)
		elif s >= 1.05:
			curl = lerpf(0.0, 0.72, smoothstep(1.05, 1.40, s))
		if curl < 0.02:
			return
		_bend("mixamorig_RightHandIndex1", 0.32 * curl)
		_bend("mixamorig_RightHandIndex2", 1.05 * curl)
		_bend("mixamorig_RightHandIndex3", 0.62 * curl)
		_bend("mixamorig_RightHandMiddle1", 1.15 * curl)
		_bend("mixamorig_RightHandMiddle2", 1.28 * curl)
		_bend("mixamorig_RightHandMiddle3", 0.88 * curl)
		_bend("mixamorig_RightHandRing1", 0.72 * curl)
		_bend("mixamorig_RightHandRing2", 0.84 * curl)
		_bend("mixamorig_RightHandRing3", 0.58 * curl)
		_bend("mixamorig_RightHandPinky1", 0.42 * curl)
		_bend("mixamorig_RightHandPinky2", 0.55 * curl)
		_bend("mixamorig_RightHandPinky3", 0.38 * curl)
		_bend("mixamorig_RightHandThumb1", -0.42 * curl)
		_bend("mixamorig_RightHandThumb2", -0.58 * curl)
		_bend("mixamorig_RightHandThumb3", -0.36 * curl)

	func _face(neck: int, head: int, s: float) -> void:
		if head < 0:
			return
		_dirty()
		var hb := _glob(head).basis
		var face := hb.x
		face.y = 0.0
		if face.length_squared() > 1e-6:
			var yaw := face.normalized().signed_angle_to(_FWD, Vector3.UP)
			yaw = clampf(yaw, deg_to_rad(-50.0), deg_to_rad(50.0))
			if neck >= 0:
				_turn(neck, Vector3.UP, yaw * 0.42)
				_dirty()
			hb = _glob(head).basis
			face = hb.x
			face.y = 0.0
			if face.length_squared() > 1e-6:
				yaw = face.normalized().signed_angle_to(_FWD, Vector3.UP)
				_turn(head, Vector3.UP, clampf(yaw, deg_to_rad(-40.0), deg_to_rad(40.0)))
				_dirty()
		var level := smoothstep(0.46, 0.54, s) * (1.0 - smoothstep(1.05, 1.35, s))
		if level < 0.02:
			return
		hb = _glob(head).basis
		var lateral := hb.z
		if lateral.length_squared() < 1e-6:
			return
		var roll := asin(clampf(lateral.normalized().y, -1.0, 1.0))
		if absf(roll) < deg_to_rad(1.2):
			return
		var axis := hb.x.normalized()
		var comp := roll * 0.82 * level
		if neck >= 0:
			_turn(neck, axis, comp * 0.45)
			_dirty()
		hb = _glob(head).basis
		_turn(head, hb.x.normalized(), comp * 0.55)
		_dirty()

	func _probe_foot_sign() -> float:
		var toe := _b("mixamorig_RightToeBase")
		var foot := _b("mixamorig_RightFoot")
		if toe < 0 or foot < 0:
			return 1.0
		var before := _glob(toe).origin.y - _glob(foot).origin.y
		q[foot] = q[foot] * Quaternion(Vector3.RIGHT, deg_to_rad(20.0))
		_dirty()
		var after := _glob(toe).origin.y - _glob(foot).origin.y
		_reset()
		# Positive local X should drop the toe (heel up around the ankle is the other way).
		# Heel-up keeps the toe down, so we want the sign that lowers the toe relative to the ankle.
		return 1.0 if after < before else -1.0

	func _flat_foot(foot: int, idle_basis: Basis) -> void:
		if foot < 0:
			return
		var parent_b := Basis.IDENTITY
		if par[foot] >= 0:
			parent_b = _glob(par[foot]).basis
		q[foot] = (parent_b.inverse() * idle_basis).get_rotation_quaternion()
		_dirty()

	func _solve(up_i: int, mid_i: int, end_i: int, goal: Vector3, pole_hint: Vector3) -> void:
		if up_i < 0 or mid_i < 0 or end_i < 0:
			return
		var hip: Vector3 = _glob(up_i).origin
		var mid: Vector3 = _glob(mid_i).origin
		var tip: Vector3 = _glob(end_i).origin
		var len1 := hip.distance_to(mid)
		var len2 := mid.distance_to(tip)
		if len1 < 0.01 or len2 < 0.01:
			return
		var to_t := goal - hip
		if to_t.length_squared() < 1e-8:
			return
		var dist := clampf(to_t.length(), absf(len1 - len2) + 0.004, (len1 + len2) * 0.995)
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
		_aim(up_i, mid_i, elbow)
		var nk: Vector3 = _glob(mid_i).origin
		var to_a := goal - nk
		if to_a.length_squared() < 1e-8:
			return
		_aim(mid_i, end_i, nk + to_a.normalized() * len2)

	func _aim(bone: int, child: int, target: Vector3) -> void:
		var gb := _glob(bone)
		var gc := _glob(child)
		var current := gc.origin - gb.origin
		var desired := target - gb.origin
		if current.length_squared() < 1e-8 or desired.length_squared() < 1e-8:
			return
		var a := current.normalized()
		var b := desired.normalized()
		if a.dot(b) > 0.9995:
			return
		var swing := Quaternion.IDENTITY
		if a.dot(b) < -0.9995:
			var axis := a.cross(Vector3.UP)
			if axis.length_squared() < 1e-6:
				axis = a.cross(Vector3.RIGHT)
			swing = Quaternion(axis.normalized(), PI)
		else:
			swing = Quaternion(a, b)
		var parent_b := Basis.IDENTITY
		if par[bone] >= 0:
			parent_b = _glob(par[bone]).basis
		var spun := Basis(swing) * gb.basis
		q[bone] = (parent_b.inverse() * spun).get_rotation_quaternion()
		_dirty()

	func _on_arc(shoulder: Vector3, theta: float, reach: float, plane_y: float) -> Vector3:
		var dir := _dir(theta)
		var dy := plane_y - shoulder.y
		var cap := sqrt(maxf(reach * reach - 0.002, 0.0))
		dy = clampf(dy, -cap, cap)
		var horiz := sqrt(maxf(reach * reach - dy * dy, 0.0001))
		return Vector3(shoulder.x, shoulder.y + dy, shoulder.z) + dir * horiz

	func _dir(theta: float) -> Vector3:
		return (_FWD * cos(theta) - _RIGHT * sin(theta)).normalized()

	func _push(point: Vector3, chest: Vector3, min_ahead: float, min_dist: float) -> Vector3:
		var y := point.y
		var ahead := (point - chest).dot(_FWD)
		var side := (point - chest).dot(_RIGHT)
		if ahead < min_ahead:
			point += _FWD * (min_ahead - ahead)
			ahead = min_ahead
		var dist := sqrt(ahead * ahead + side * side)
		if dist < min_dist and dist > 0.0001:
			point += (_FWD * ahead + _RIGHT * side).normalized() * (min_dist - dist)
		point.y = y
		return point

	func _close(point: Vector3, chest: Vector3, min_dist: float) -> bool:
		var rel := point - chest
		rel.y = 0.0
		if rel.dot(_FWD) < 0.01:
			return false
		return rel.length() < min_dist

	func _cap(shoulder: Vector3, hand: Vector3, reach: float) -> Vector3:
		var rel := hand - shoulder
		var dist := rel.length()
		if dist > reach and dist > 0.001:
			return shoulder + rel * (reach / dist)
		return hand

	func _local(bone: int, rx: float, ry: float, rz: float) -> void:
		if bone < 0:
			return
		var extra := Quaternion(Vector3.RIGHT, rx) * Quaternion(Vector3.UP, ry) * Quaternion(Vector3.FORWARD, rz)
		q[bone] = base_q[bone] * extra

	func _bend(bone_name: String, ang: float) -> void:
		var bone := _b(bone_name)
		if bone < 0:
			return
		q[bone] = base_q[bone] * Quaternion(Vector3.RIGHT, ang)

	func _turn(bone: int, axis_in_skel: Vector3, angle: float) -> void:
		if bone < 0 or absf(angle) < 0.0008 or axis_in_skel.length_squared() < 1e-8:
			return
		var parent_b := Basis.IDENTITY
		if par[bone] >= 0:
			parent_b = _glob(par[bone]).basis
		var local_axis: Vector3 = parent_b.inverse() * axis_in_skel
		if local_axis.length_squared() < 1e-8:
			return
		q[bone] = Quaternion(local_axis.normalized(), angle) * q[bone]

	func _audit(t: float, crouch: bool) -> void:
		var marks := {"ready": 0.0, "wind": 0.36, "whip": 0.48, "release": 0.58, "follow": 0.82}
		var tag := ""
		for k in marks:
			if absf(t - float(marks[k])) < 0.5 / FPS:
				tag = str(k)
		if tag == "":
			return
		_dirty()
		var hand: Vector3 = _glob(_b("mixamorig_RightHand")).origin
		var elbow: Vector3 = _glob(_b("mixamorig_RightForeArm")).origin
		var shoulder: Vector3 = _glob(_b("mixamorig_RightArm")).origin
		var lhand: Vector3 = _glob(_b("mixamorig_LeftHand")).origin
		var lsh: Vector3 = _glob(_b("mixamorig_LeftArm")).origin
		var chest: Vector3 = _glob(_b("mixamorig_Spine2")).origin
		var rfoot: Vector3 = _glob(_b("mixamorig_RightFoot")).origin
		var lfoot: Vector3 = _glob(_b("mixamorig_LeftFoot")).origin
		var rtoe: Vector3 = _glob(_b("mixamorig_RightToeBase")).origin
		var upper := elbow - shoulder
		var fore := hand - elbow
		var bend := 0.0
		if upper.length_squared() > 1e-6 and fore.length_squared() > 1e-6:
			bend = rad_to_deg(acos(clampf(upper.normalized().dot(fore.normalized()), -1.0, 1.0)))
		var sc := Constants.MODEL_SCALE
		var rel := hand - chest
		var ahead := rel.dot(_FWD)
		var side := rel.dot(_RIGHT)
		var clear := Vector2(ahead, side).length() * sc
		var sh_ahead := (hand - shoulder).dot(_FWD) * sc
		print("BAKE %s %s bend=%.0f hand_deck=%.2f sh_deck=%.2f lhand_z=%.2f ahead=%.2f sh_ahead=%.2f side=%.2f clear=%.2f toe_dy=%.2f" % [
			"crouch" if crouch else "stand", tag, bend,
			0.025 + hand.y * sc, 0.025 + shoulder.y * sc, (lhand - lsh).dot(_FWD),
			ahead * sc, sh_ahead, side * sc, clear, (rtoe.y - rfoot.y) * sc,
		])

	func _tracks(anim: Animation) -> void:
		for i in n:
			rot_track[i] = -1
			pos_track[i] = -1
		var prefix := "Armature/Skeleton3D:"
		for i in src.get_track_count():
			var path := str(src.track_get_path(i))
			var colon := path.rfind(":")
			if colon >= 0:
				prefix = path.substr(0, colon + 1)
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
				anim.scale_track_insert_key(ti, 0.0, base_s[bi])
		for bone_name in [
			"mixamorig_RightHandIndex1", "mixamorig_RightHandIndex2", "mixamorig_RightHandIndex3",
			"mixamorig_RightHandMiddle1", "mixamorig_RightHandMiddle2", "mixamorig_RightHandMiddle3",
			"mixamorig_RightHandRing1", "mixamorig_RightHandRing2", "mixamorig_RightHandRing3",
			"mixamorig_RightHandPinky1", "mixamorig_RightHandPinky2", "mixamorig_RightHandPinky3",
			"mixamorig_RightHandThumb1", "mixamorig_RightHandThumb2", "mixamorig_RightHandThumb3",
		]:
			var bi: int = id.get(bone_name, -1)
			if bi < 0 or rot_track[bi] >= 0:
				continue
			var ti := anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(ti, NodePath(prefix + bone_name))
			anim.track_set_interpolation_type(ti, Animation.INTERPOLATION_LINEAR)
			rot_track[bi] = ti

	func _insert(anim: Animation, t: float) -> void:
		for i in n:
			if rot_track[i] >= 0:
				anim.rotation_track_insert_key(rot_track[i], t, q[i])
			if pos_track[i] >= 0:
				anim.position_track_insert_key(pos_track[i], t, p[i])

	func _snap_q() -> Array:
		var out: Array[Quaternion] = []
		out.resize(n)
		for i in n:
			out[i] = q[i]
		return out

	func _snap_p() -> Array:
		var out: Array[Vector3] = []
		out.resize(n)
		for i in n:
			out[i] = p[i]
		return out

	func _reset() -> void:
		for i in n:
			q[i] = base_q[i]
			p[i] = base_p[i]
			scl[i] = base_s[i]
		_dirty()

	func _apply_idle(t: float) -> void:
		for i in src.get_track_count():
			var path := str(src.track_get_path(i))
			var colon := path.rfind(":")
			var bone := path.substr(colon + 1) if colon >= 0 else path
			var bi: int = skel.find_bone(bone)
			if bi < 0:
				continue
			var typ := src.track_get_type(i)
			if typ == Animation.TYPE_ROTATION_3D:
				skel.set_bone_pose_rotation(bi, src.rotation_track_interpolate(i, t))
			elif typ == Animation.TYPE_POSITION_3D:
				skel.set_bone_pose_position(bi, src.position_track_interpolate(i, t))
			elif typ == Animation.TYPE_SCALE_3D:
				skel.set_bone_pose_scale(bi, src.scale_track_interpolate(i, t))

	func _glob(i: int) -> Transform3D:
		if i < 0:
			return Transform3D.IDENTITY
		if seen[i] == gen:
			return cache[i]
		var local := Transform3D(Basis(q[i]).scaled(scl[i]), p[i])
		var g := local
		if par[i] >= 0:
			g = _glob(par[i]) * local
		cache[i] = g
		seen[i] = gen
		return g

	func _dirty() -> void:
		gen += 1

	func _b(bone_name: String) -> int:
		return int(id.get(bone_name, -1))

	func _curve(s: float, keys: Array) -> float:
		if s <= float(keys[0][0]):
			return float(keys[0][1])
		for i in range(1, keys.size()):
			var a: Array = keys[i - 1]
			var b: Array = keys[i]
			var b_s := float(b[0])
			if s <= b_s or i == keys.size() - 1:
				var a_s := float(a[0])
				var u := clampf((s - a_s) / maxf(b_s - a_s, 0.0001), 0.0, 1.0)
				u = u * u * (3.0 - 2.0 * u)
				return lerpf(float(a[1]), float(b[1]), u)
		return float(keys[keys.size() - 1][1])
