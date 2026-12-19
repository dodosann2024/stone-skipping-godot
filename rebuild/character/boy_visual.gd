class_name BoyVisual
extends Node3D
## Loads the approved boy. One scale. Clips keep their own speed.

const _SideArm = preload("res://character/side_arm.gd")
const _RestPose = preload("res://character/rest_pose.gd")
const _ClipAuthor = preload("res://character/clip_author.gd")
const _ThrowClips = preload("res://character/throw_clips.gd")
const _Posture = preload("res://character/posture.gd")

var anim: AnimationPlayer
var skel: Skeleton3D
var ik: FootIK
var arm
var rest
var posture
var model: Node3D
var clip_idle := "idle"
var clip_walk := "walk"
var clip_run := "run"
var _clip := ""
var holding := false


func _ready() -> void:
	# Skeleton modifiers, including FootIK, finish after the default process.
	# Place the held stone after that, or a rapid whip leaves it a frame behind.
	process_priority = 40
	var packed := load("res://assets/boy.glb") as PackedScene
	if packed == null:
		push_error("boy glb missing")
		return
	model = packed.instantiate()
	model.scale = Vector3.ONE * Constants.MODEL_SCALE
	model.rotation.y = PI
	# Capsule bottom is this far above the body origin. The mesh feet sit on that contact.
	model.position.y = Constants.CAPSULE_BOTTOM
	_keep_full_lod(model)
	_force_opaque(model)
	add_child(model)
	anim = _find_player(model)
	skel = _find_skel(model)
	_shadow_proxy()
	if skel != null:
		_pebble(skel)
		ik = FootIK.new()
		ik.name = "FootIK"
		skel.add_child(ik)
		arm = _SideArm.new()
		arm.name = "SideArm"
		skel.add_child(arm)
		posture = _Posture.new()
		posture.name = "Posture"
		skel.add_child(posture)
		# Side arm, then upper-body life, then the feet. A seated clip is last.
		skel.move_child(arm, 0)
		skel.move_child(posture, 1)
		rest = _RestPose.new()
		rest.name = "RestPose"
		skel.add_child(rest)
	if anim != null:
		_pick_names()
		_ClipAuthor.build(anim)
		_ThrowClips.build(anim, skel)
		anim.play(clip_idle)


var pebble: MeshInstance3D


func _pebble(skel: Skeleton3D) -> void:
	var grip := BoneAttachment3D.new()
	grip.name = "PebbleGrip"
	grip.bone_name = "mixamorig_RightHand"
	var idx := skel.find_bone("mixamorig_RightHand")
	if idx < 0:
		idx = skel.find_bone("mixamorig:RightHand")
	grip.bone_idx = idx
	skel.add_child(grip)
	# The throw modifier places this from the hand pose. A bone attachment
	# was lagging the coil, so the stone floated behind the shoulder.
	pebble = MeshInstance3D.new()
	pebble.name = "HeldPebble"
	pebble.mesh = PebbleMesh.mesh()
	pebble.material_override = pebble_mat()
	pebble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pebble.top_level = true
	pebble.visible = false
	skel.add_child(pebble)


func _process(_delta: float) -> void:
	if pebble == null or arm == null or skel == null:
		return
	# A held still at the release frame still shows the stone. A live throw
	# hides it at 0.58, the same moment the physics stone is spawned.
	var cut := 0.60 if arm.hold else 0.58
	var showing: bool = arm.armed or (arm.playing and arm.phase < cut)
	if showing:
		skel.force_update_all_bone_transforms()
		var grip := skel.get_node_or_null("PebbleGrip") as Node3D
		if grip != null:
			grip.force_update_transform()
		arm.place_pebble(skel, pebble)
	else:
		pebble.visible = false


func bind_ground(ground: Ground) -> void:
	if ik != null:
		ik.ground = ground


func hold_speed() -> void:
	pass


func note_action(busy: bool, crouch_on: bool, gait_speed: float) -> void:
	var throwing: bool = arm != null and arm.playing
	var stance: bool = arm != null and arm.armed
	var lying: bool = rest != null and str(rest.mode) != ""
	if posture != null:
		posture.blocked = busy or throwing or lying or stance
		posture.crouch_want = crouch_on and not posture.blocked
		posture.gait = clampf(gait_speed / Constants.WALK_SPEED, 0.0, 1.6)
	var stance_on: bool = throwing or stance
	if ik != null:
		ik.clip_ground = stance_on
		if stance_on:
			ik.heel_lift = 0.0
			ik.pelvis_nudge = Vector3.ZERO
			ik.plant_nudge[0] = Vector3.ZERO
			ik.plant_nudge[1] = Vector3.ZERO
	if ik == null or busy:
		return
	if stance_on:
		ik.both_down = true
		return
	ik.both_down = crouch_on and gait_speed < 0.08


func set_speed(speed: float) -> void:
	if anim == null or holding:
		return
	if arm != null and (arm.playing or arm.armed):
		return
	var clip := clip_idle
	var scale := 1.0
	if speed > 1.35:
		clip = clip_run
		scale = clampf(speed / Constants.RUN_CLIP, 0.7, 1.15)
	elif speed > 0.08:
		clip = clip_walk
		scale = clampf(speed / Constants.WALK_CLIP, 0.62, 1.15)
	if clip != _clip:
		var blend := 0.2 if clip == clip_idle or _clip == clip_idle else 0.16
		anim.play(clip, _blend_from_current(blend))
		_clip = clip
	anim.speed_scale = scale


func sync_throw_clip() -> void:
	if arm == null or anim == null:
		return
	if arm.hold and arm.playing:
		return
	if arm.playing:
		_play_throw_named("throw_crouch" if arm.crouch else "throw_stand", 0.1, false)
		return
	if arm.armed:
		_play_throw_named("throw_crouch_ready" if arm.crouch else "throw_stand_ready", 0.16, true)
		return
	if _is_throw_clip():
		holding = false


func hold_throw_phase(crouch_on: bool, t: float) -> void:
	_play_throw_named("throw_crouch" if crouch_on else "throw_stand", 0.0, false)
	if anim == null:
		return
	anim.seek(clampf(t, 0.0, 1.4), true)
	anim.pause()


func _play_throw_named(suffix: String, blend: float, looping: bool) -> void:
	var name := find_clip(suffix)
	if name == "" or anim == null:
		return
	var clip := anim.get_animation(name)
	if clip != null:
		clip.loop_mode = Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
	if arm != null and str(_clip) == name and (anim.is_playing() or arm.hold or arm.playing):
		return
	holding = true
	anim.play(name, _blend_from_current(blend))
	anim.speed_scale = 1.0
	_clip = name


func _is_throw_clip() -> bool:
	var s := str(_clip)
	return s.contains("throw_crouch") or s.contains("throw_stand")


func find_clip(suffix: String) -> String:
	if anim == null:
		return ""
	for n in anim.get_animation_list():
		var s := str(n)
		if s == suffix or s.ends_with("/" + suffix):
			return s
	return ""


func play_clip(suffix: String, blend: float) -> String:
	var name := find_clip(suffix)
	if name == "" or anim == null:
		return ""
	var clip := anim.get_animation(name)
	if clip != null:
		var once := suffix.ends_with("enter") or suffix.ends_with("exit")
		if once:
			clip.loop_mode = Animation.LOOP_NONE
		else:
			clip.loop_mode = Animation.LOOP_LINEAR
	holding = true
	if ik != null:
		ik.paused = true
	# A blend from a stopped player looks up animation "". That is the stand-up spam.
	anim.play(name, _blend_from_current(blend))
	anim.speed_scale = 1.0
	_clip = name
	return name


func clear_hold() -> void:
	holding = false
	if rest != null:
		rest.mode = ""
	if model != null:
		model.rotation = Vector3(0, PI, 0)
		model.position = Vector3(0, Constants.CAPSULE_BOTTOM, 0)
	if ik != null:
		ik.paused = false
	if anim != null:
		anim.play(clip_idle, _blend_from_current(0.2))
		_clip = clip_idle


func lay_flat(kind: String) -> void:
	holding = true
	if ik != null:
		ik.paused = true
	if rest != null:
		rest.mode = ""
	if anim != null:
		anim.play(clip_idle, 0.15)
	if model == null:
		return
	if kind == "lounger":
		model.rotation = Vector3(deg_to_rad(-58.0), PI, 0)
		model.position = Vector3(0, 0.34, -0.05)
	elif kind == "bench":
		# The sit clip folds him. The rest pose is the standing body; lay that on its back.
		if anim != null:
			anim.stop()
		if skel != null:
			skel.reset_bone_poses()
		# Native +Z is the face; it points up. Native +Y (the head) points along +X.
		var lie := Basis()
		lie.x = Vector3(0, 0, 1)
		lie.y = Vector3(1, 0, 0)
		lie.z = Vector3(0, 1, 0)
		model.transform = Transform3D(lie.scaled(Vector3.ONE * Constants.MODEL_SCALE), Vector3(0, 0.02, 0))
	else:
		model.rotation = Vector3(deg_to_rad(-80.0), PI, 0)
		model.position = Vector3(0, 0.20, 0.02)


static var _dry_mat: StandardMaterial3D
static var _wet_mat: StandardMaterial3D


static func pebble_mat(wet: bool = false) -> StandardMaterial3D:
	if wet:
		if _wet_mat == null:
			_wet_mat = _make_pebble(true)
		return _wet_mat
	if _dry_mat == null:
		_dry_mat = _make_pebble(false)
	return _dry_mat


static func _make_pebble(wet: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	# The mesh carries a pale rim in its vertex colors. A material rim on the
	# compatibility renderer blew the in-hand pebble out into a white disc.
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	if wet:
		mat.albedo_color = Color(0.70, 0.74, 0.78)
		mat.roughness = 0.42
	else:
		mat.albedo_color = Color(1.0, 1.0, 1.0)
		mat.roughness = 0.9
	mat.metallic = 0.0
	mat.emission_enabled = false
	mat.rim_enabled = false
	mat.clearcoat_enabled = false
	return mat


func _blend_from_current(requested: float) -> float:
	if anim == null or not anim.is_playing():
		return 0.0
	if str(anim.current_animation) == "":
		return 0.0
	return requested


func _force_opaque(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).transparency = 0.0
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var mats: Array[Material] = []
		if mi.material_override != null:
			mats.append(mi.material_override)
		for s in mi.get_surface_override_material_count():
			var sm := mi.get_surface_override_material(s)
			if sm != null:
				mats.append(sm)
		if mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				var sm2 := mi.mesh.surface_get_material(i)
				if sm2 != null:
					mats.append(sm2)
		for mat in mats:
			var base := mat as BaseMaterial3D
			if base == null:
				continue
			base.albedo_color.a = 1.0
			base.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	for c in node.get_children():
		_force_opaque(c)


func _keep_full_lod(node: Node) -> void:
	if node is GeometryInstance3D:
		var geo := node as GeometryInstance3D
		geo.lod_bias = 16.0
		# Colour pass keeps the full mesh. The shadow is the 5k proxy.
		geo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in node.get_children():
		_keep_full_lod(c)


func _shadow_proxy() -> void:
	if skel == null:
		return
	var packed := load("res://assets/boy_shadow.glb") as PackedScene
	if packed == null:
		push_error("boy shadow proxy missing")
		return
	var inst := packed.instantiate()
	var src := _find_mesh(inst)
	if src == null or src.mesh == null or src.skin == null:
		inst.free()
		push_error("boy shadow proxy has no skin")
		return
	var proxy := MeshInstance3D.new()
	proxy.name = "ShadowProxy"
	proxy.mesh = src.mesh
	proxy.skin = src.skin
	proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var caster := StandardMaterial3D.new()
	caster.albedo_color = Color(0.15, 0.15, 0.15)
	proxy.material_override = caster
	skel.add_child(proxy)
	proxy.skeleton = proxy.get_path_to(skel)
	inst.free()


func _find_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node
	for c in node.get_children():
		var found := _find_mesh(c)
		if found != null:
			return found
	return null


func _pick_names() -> void:
	var names := anim.get_animation_list()
	for n in names:
		var s := str(n)
		if s == "idle" or s.ends_with("/idle"):
			clip_idle = s
		elif s == "walk" or s.ends_with("/walk"):
			clip_walk = s
		elif s == "run" or s.ends_with("/run"):
			clip_run = s
	print("BOY_CLIPS idle=%s walk=%s run=%s n=%d" % [clip_idle, clip_walk, clip_run, names.size()])


func _find_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for c in node.get_children():
		var found := _find_player(c)
		if found != null:
			return found
	return null


func _find_skel(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for c in node.get_children():
		var found := _find_skel(c)
		if found != null:
			return found
	return null
