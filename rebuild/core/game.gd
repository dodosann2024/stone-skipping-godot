extends Node
## Frame order:
## 1. Physics (60 Hz): stick → PlayerBody.move_and_slide on Ground. One root writer.
## 2. Render: AnimationPlayer → FootIK (skeleton space) → camera arm → occluder fade.
## Nothing else samples the ground to move the body.

var ground: Ground
var player: PlayerBody
var rig: CameraRig
var fader: OccluderFader
var joy: JoyStick
var hud: Hud
var dbg: DebugHud
var amb: Ambience
var props: Props
var live := false
var night := false
var sun: DirectionalLight3D
var water_mat: ShaderMaterial
var sky_mat: ShaderMaterial
var _aiming := false
## Set once the stick has actually walked him. Until then the tee is the ready pose.
var _walked := false
## How long he has been still. A gap between walk pulses is not a ready stance.
var _aim_still := 0.0
var _guide_was := -1
var _hud_laid_out := false
var _gallery_cmd := ""
var _orbit := -1
var _hint_guard := 0.0
var _best_skips := 0
var _best_dist := 0.0
var _sitting := false
var _pose_ready := false
var _lying := false
var _sit_align := false
var _pose_msec := 0
var _audit_still := 0.0
var _audit_spot := Vector2.ZERO
var _crouch := false
var _throwing := false
var _banner_result := false
var rest_kind := ""
var _rest_item: Fadable
var _gmat: ShaderMaterial
var _nk := -1.0
var _stone: SkipStone
var _stone_trail: StoneTrail
var _warm: Node3D
var _warm_frames := 0
var _warm_done := false
var _warm_groups: Array[Node3D] = []
var _clips_warmed := false
var _skim_on := false
var _near_shape: SphereShape3D
var _near_query: PhysicsShapeQueryParameters3D


func _ready() -> void:
	_world()
	_player()
	_camera()
	_ui()
	_audio()
	var q := _query()
	if q.contains("debug=1") or q.contains("route=1"):
		dbg.on = true
		dbg.visible = true
		print(SkipStone.determinism_line())
	if q.contains("route=1"):
		player.route = true
	if q.contains("occ=0"):
		fader.enabled = false
	if q.contains("shot=") or q.contains("route=1") or q.contains("debug=1") or OS.get_environment("R42_ROUTE") == "1" or OS.get_environment("R42_SHOT") == "1" or DisplayServer.get_name() == "headless":
		_begin()
		if q.contains("shot="):
			_pose_shot()
	else:
		_start_gate()


func _world() -> void:
	var envn := WorldEnvironment.new()
	envn.name = "WorldEnvironment"
	var env := Environment.new()
	var sky := Sky.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky_day.gdshader")
	sky_mat.set_shader_parameter("night_k", 0.0)
	sky.sky_material = sky_mat
	# One bake. 1024 keeps the night pinpricks from vanishing in a 256 cubemap.
	sky.radiance_size = Sky.RADIANCE_SIZE_1024
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.78, 0.74)
	env.ambient_light_energy = 0.38
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	envn.environment = env
	add_child(envn)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28, 48, 0)
	# Photons travel along -Z. The disc sits on the opposite ray.
	var toward_sun := sun.transform.basis.z.normalized()
	sky_mat.set_shader_parameter("sun_dir", toward_sun)
	print("SUN_DIR %.3f %.3f %.3f" % [toward_sun.x, toward_sun.y, toward_sun.z])
	sun.light_energy = 1.25
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = true
	sun.shadow_blur = 0.8
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	# The boy is the only caster. A short map puts the texels on his feet
	# and the planks, instead of a 42 m frustum that softens the contact.
	sun.directional_shadow_max_distance = 18.0
	sun.directional_shadow_split_1 = 0.22
	sun.directional_shadow_fade_start = 0.82
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_pancake_size = 2.0
	# A little more bias so the boy's shadow does not acne across the planks.
	sun.shadow_bias = 0.09
	sun.shadow_normal_bias = 1.35
	add_child(sun)
	ground = Ground.new()
	add_child(ground)
	var gmat := _ground_mat()
	if gmat != null:
		gmat.set_shader_parameter("cheap", 0.0)
	props = Props.new()
	add_child(props)
	_silence_prop_shadows(props)
	var water := MeshInstance3D.new()
	water.mesh = _sea_mesh()
	water_mat = ShaderMaterial.new()
	water_mat.shader = load("res://shaders/sea.gdshader")
	water.material_override = water_mat
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The web build is what the phone runs. The lace path stays in the shader behind cheap=0.
	water_mat.set_shader_parameter("cheap", 0.0)
	water_mat.set_shader_parameter("skim", Vector4(0, 0, 0, 0))
	water_mat.set_shader_parameter("horizon_color", Vector3(0.62, 0.80, 0.92))
	_clear_trail()
	water.position.y = 0.02
	add_child(water)


func _player() -> void:
	player = PlayerBody.new()
	var ends := IslandData.dock_ends()
	player.position = Vector3(0.0, Constants.DECK_Y + 0.05, ends.y + 1.3)
	player.face_yaw = PI
	player.rotation.y = PI
	player.cam_basis = Basis(Vector3.UP, PI)
	add_child(player)
	var fill := OmniLight3D.new()
	fill.name = "FaceFill"
	fill.light_color = Color(1.0, 0.86, 0.72)
	fill.light_energy = 0.65
	fill.omni_range = 1.3
	fill.shadow_enabled = false
	# Local -Z is the face. A small warm fill keeps the eyes under the brim.
	fill.position = Vector3(0.0, 1.22, -0.38)
	player.add_child(fill)
	player.ground = ground
	await get_tree().process_frame
	if player.boy != null:
		player.boy.bind_ground(ground)
	player.stepped.connect(_on_step)
	if player.boy != null and player.boy.arm != null:
		player.boy.arm.released.connect(_on_release)
		player.boy.arm.finished.connect(_on_throw_done)
	_load_save()


func _camera() -> void:
	rig = CameraRig.new()
	rig.player = player
	rig.yaw = player.face_yaw
	add_child(rig)
	fader = OccluderFader.new()
	fader.camera = rig.cam
	fader.player = player
	fader.props = props
	add_child(fader)


func _ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	layer.add_child(hud)
	hud.action.connect(_on_action)
	dbg = DebugHud.new()
	layer.add_child(dbg)
	joy = JoyStick.new()
	layer.add_child(joy)


func _audio() -> void:
	amb = Ambience.new()
	add_child(amb)


func _start_gate() -> void:
	var layer := CanvasLayer.new()
	layer.name = "Start"
	layer.layer = 10
	add_child(layer)
	var b := Button.new()
	b.text = "点击开始"
	b.set_anchors_preset(Control.PRESET_FULL_RECT)
	var font := load("res://assets/ui.otf") as Font
	if font != null:
		b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 28)
	layer.add_child(b)
	b.pressed.connect(func() -> void:
		layer.queue_free()
		_begin()
	)


func _begin() -> void:
	live = true
	amb.start()
	amb.prime()
	if OS.has_feature("web") and hud != null and hud.sound_tip != null:
		hud.sound_tip.visible = true
		hud.refresh_chrome()
	# The start tap can arrive as an unhandled touch in the same frame.
	_hint_guard = 0.45
	if dbg != null and dbg.on:
		var ends := IslandData.dock_ends()
		var bench := _seat_named("Bench")
		if bench != null:
			print("MARK bench %.2f %.2f" % [bench.global_position.x, bench.global_position.z])
		print("MARK tee %.2f %.2f" % [0.15, ends.y + 2.4])


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var nk := 1.0 if night else 0.0
	if water_mat != null:
		water_mat.set_shader_parameter("game_time", t)
		if nk != _nk:
			water_mat.set_shader_parameter("night_k", nk)
			if sky_mat != null:
				sky_mat.set_shader_parameter("night_k", nk)
		_push_ripples(t)
		_push_trail(t)
	var gmat := _ground_mat()
	if gmat != null:
		gmat.set_shader_parameter("game_time", t)
		if nk != _nk:
			gmat.set_shader_parameter("night_k", nk)
	_nk = nk
	# Compile the variants the gate is hiding, before the first orbit or throw.
	if not _warm_done and rig != null and rig.cam != null:
		_warm_step()
	if _hint_guard > 0.0:
		_hint_guard = maxf(0.0, _hint_guard - delta)
	if not live:
		return
	player.stick = joy.value
	var auto := _audit_stick()
	if auto.length() > 0.02:
		var spot := Vector2(player.global_position.x, player.global_position.z)
		if spot.distance_to(_audit_spot) < 0.1:
			_audit_still += delta
		else:
			_audit_spot = spot
			_audit_still = 0.0
		# A trunk in the wish direction stalls the walk. Step sideways until it clears.
		# Sidestep only on the island. On the pier a sideways shove walks off the
		# planks and the lip snap puts him back, so he never reaches the tee.
		if _audit_still > 0.45 and player.global_position.z > IslandData.dock_ends().x + 2.0:
			var side := 1.0 if int(_audit_still / 0.55) % 2 == 0 else -1.0
			auto = Vector2(side, -0.35).limit_length(1.0)
		elif _audit_still > 0.55:
			# Nosed into a post on the pier. Step back toward the centerline.
			var toward := -signf(player.global_position.x)
			if absf(player.global_position.x) < 0.15:
				toward = 1.0
			auto = Vector2(toward * 0.7, -0.7).limit_length(1.0)
		player.stick = auto
		# The harness recomputes this stick from the live camera. A latched
		# basis from an earlier gesture would walk that stick the wrong way.
		player.move_basis = player.cam_basis
	else:
		_audit_still = 0.0
	if hud != null and joy != null and joy.value.length() > 0.2:
		# The hint sits above the stick until he actually moves. Then the deck stays clear.
		hud.dismiss_hints()
	if player.boy != null:
		var busy := _sitting or _throwing or player.locked
		player.boy.note_action(busy, _crouch and not busy, player.speed)
		if player.boy.posture != null:
			player.boy.posture.seated = _sit_align and not _lying and _pose_ready
			var watching := _stone != null and is_instance_valid(_stone) and not _sitting
			player.boy.posture.track = _stone.global_position if watching else Vector3.ZERO
			player.boy.posture.track_w = 1.0 if watching and not _throwing else 0.0
		if player.boy.arm != null:
			var flying := _stone != null and is_instance_valid(_stone)
			player.boy.arm.look_on = flying
			if flying:
				player.boy.arm.look_point = _stone.global_position
	_push_skim()
	_sync_throw_banner()
	_note_stone_cam()
	_note_stone_trail()
	_prompts(delta)
	_gallery()
	_push_aim_guide()
	if dbg != null:
		dbg.note(delta, player.speed > 0.12)
		if dbg.on and Engine.get_process_frames() % 2 == 0:
			var fwd := -player.cam_basis.z
			fwd.y = 0.0
			if fwd.length_squared() < 1e-8:
				fwd = Vector3(0, 0, 1)
			else:
				fwd = fwd.normalized()
			print("NAV %.2f %.2f %.3f %.3f stick %.2f %.2f" % [player.global_position.x, player.global_position.z, fwd.x, fwd.z, player.stick.x, player.stick.y])
			print("CAM_PITCH deg=%.1f framing=%s" % [rad_to_deg(rig.pitch), rig.framing])
		if dbg.on and _crouch and not _sitting and Engine.get_process_frames() % 20 == 0:
			_print_crouch_gap()
		if dbg.on and Engine.get_process_frames() % 15 == 0:
			_print_pier_feet()
	if _sit_align and not _lying:
		_plant_on_seat(_sit_weight())
	if dbg != null and dbg.on and Engine.get_process_frames() % 45 == 0:
		_fade_audit()
		_near_audit()
	# Warmup runs above, including while the start gate is up.


func _print_crouch_gap() -> void:
	if player == null or player.boy == null or player.boy.ik == null:
		return
	var ik: FootIK = player.boy.ik
	print("CROUCH gap_cm=%.2f/%.2f" % [ik.sole_gap[0] * 100.0, ik.sole_gap[1] * 100.0])


func _unhandled_input(event: InputEvent) -> void:
	if not live or _sitting:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if joy.take(touch):
			player.stick = joy.value
			if joy.value.length() > 0.2 and hud != null:
				hud.dismiss_hints()
			return
		if touch.pressed:
			if hud != null and _hint_guard <= 0.0:
				hud.dismiss_hints()
			_orbit = touch.index
		elif touch.index == _orbit:
			_orbit = -1
			rig.looking = false
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if joy.drag(drag):
			player.stick = joy.value
			return
		if drag.index == _orbit:
			rig.note_drag()
			rig.yaw -= drag.relative.x * 0.006
			var pitch_add := drag.relative.y * 0.004
			var sea_eye := rig.framing == "throw" or rig.framing == "aim"
			var pitch_lo := deg_to_rad(5.0) if sea_eye else deg_to_rad(30.0)
			var pitch_hi := deg_to_rad(12.0) if sea_eye else deg_to_rad(40.0)
			rig.pitch = clampf(rig.pitch + pitch_add, pitch_lo, pitch_hi)
	elif event is InputEventKey and event.pressed:
		var k := event as InputEventKey
		if k.keycode == KEY_W:
			joy.value = Vector2(0, -1)
		elif k.keycode == KEY_S:
			joy.value = Vector2(0, 1)


func _audit_stick() -> Vector2:
	# The touch harness sets window.__gx/__gz. The same camera-relative stick
	# the route uses then walks there every physics frame. A finger still wins
	# once the page clears the goal.
	if not Engine.has_singleton("JavaScriptBridge"):
		return Vector2.ZERO
	var js: Object = Engine.get_singleton("JavaScriptBridge")
	var raw = js.call("eval", "(window.__gx==null?'':(''+window.__gx+','+window.__gz))", true)
	var s := str(raw)
	if s == "" or not s.contains(","):
		return Vector2.ZERO
	var parts := s.split(",")
	if parts.size() < 2:
		return Vector2.ZERO
	var goal := Vector2(float(parts[0]), float(parts[1]))
	var here := Vector2(player.global_position.x, player.global_position.z)
	var dir := goal - here
	if dir.length() < 0.35:
		return Vector2.ZERO
	dir = dir.normalized()
	var fwd := -player.cam_basis.z
	fwd.y = 0.0
	fwd = Vector3(0, 0, 1) if fwd.length_squared() < 1e-6 else fwd.normalized()
	var right := player.cam_basis.x
	right.y = 0.0
	right = right.normalized()
	var world := Vector3(dir.x, 0.0, dir.y)
	return Vector2(world.dot(right), -world.dot(fwd)).limit_length(1.0)


func _gallery() -> void:
	if dbg == null or not dbg.on or player == null or player.boy == null or player.boy.arm == null:
		return
	if not Engine.has_singleton("JavaScriptBridge"):
		return
	var js: Object = Engine.get_singleton("JavaScriptBridge")
	var cmd := str(js.call("eval", "(window.__pose==null?'':''+window.__pose)", true))
	var eye := str(js.call("eval", "(window.__eye==null?'':''+window.__eye)", true))
	# A native build has the bridge but no page. str(null) is "<null>", which must not zero the throw.
	if cmd == "<null>" or cmd == "null" or cmd == "Null":
		cmd = ""
	if eye == "<null>" or eye == "null" or eye == "Null":
		eye = ""
	if cmd == "":
		if _gallery_cmd != "":
			_gallery_cmd = ""
			player.boy.arm.hold = false
			player.boy.arm.playing = false
			player.locked = false
			if rig != null and rig.framing == "side":
				rig.framing = ""
		return
	if cmd != _gallery_cmd:
		_gallery_cmd = cmd
		print("GALLERY %s eye=%s" % [cmd, eye])
	player.locked = true
	player.boy.arm.armed = false
	player.boy.arm.crouch = cmd.begins_with("crouch")
	player.boy.arm.playing = true
	player.boy.arm.hold = true
	if player.boy.ik != null:
		player.boy.ik.paused = false
		player.boy.ik.both_down = true
		player.boy.ik.contact_y = Constants.DECK_Y
	if hud != null:
		hud.dismiss_hints()
	var key := cmd
	var mark := cmd.rfind("_")
	if mark >= 0:
		key = cmd.substr(mark + 1)
	# Stills land on the four poses: deep load, the lagging whip, release, follow.
	var phase_at := {"ready": 0.0, "windup": 0.36, "whip": 0.48, "release": 0.58, "follow": 0.82}
	player.boy.arm.phase = float(phase_at.get(key, 0.0))
	player.boy.hold_throw_phase(player.boy.arm.crouch, player.boy.arm.phase)
	if rig == null:
		return
	if eye == "side":
		rig.framing = "side"
	elif rig.framing == "side" or rig.framing == "":
		rig.framing = "aim"


func _prompts(delta: float) -> void:
	var p := player.global_position
	var ends := IslandData.dock_ends()
	var on_tee := absf(p.x) < 3.2 and p.z < ends.y + 4.2 and p.z > ends.y - 1.0
	var busy := _sitting or _throwing
	# Stay on screen through the throw. v43 kept 打水漂 and 半蹲 up while the stone flew.
	hud.throw_btn.visible = on_tee and not _sitting
	hud.throw_btn.disabled = _throwing
	hud.pose_btn.visible = on_tee and not _sitting
	# Visible while he is standing or crouched on the tee, ready to throw.
	# Hidden only for the windup and the flight. Walking keeps the 30–40° eye.
	var flying := _stone != null and is_instance_valid(_stone)
	var moving := player.stick.length() > 0.12 or player.speed > 0.22
	if moving:
		_aim_still = 0.0
	else:
		_aim_still += delta
	if player.route or player.stick.length() > 0.18:
		_walked = true
	var aim_yaw := deg_to_rad(hud.aim_yaw_deg())
	var facing_sea := absf(angle_difference(player.face_yaw, aim_yaw)) < deg_to_rad(28.0)
	# The throw mark, not the whole tee. Turning past it still faces the water
	# for a moment, and that used to snap the eye seaward between stick pulses.
	var mark := Vector2(0.15, ends.y + 2.4)
	var near_mark := Vector2(p.x, p.z).distance_to(mark) < 1.75
	var settled := _aim_still > 0.40
	var ready := (not _walked) or _crouch or (facing_sea and near_mark and settled)
	_aiming = on_tee and not _sitting and not _throwing and not flying and not moving and not player.locked and ready
	hud.show_aim(_aiming)
	if player.boy != null and player.boy.arm != null:
		player.boy.arm.armed = _aiming
		if _aiming:
			player.boy.arm.crouch = _crouch
		player.boy.sync_throw_clip()
	if on_tee and not _hud_laid_out and hud.has_method("log_layout"):
		_hud_laid_out = true
		hud.log_layout()
	if rig != null:
		if _aiming:
			if rig.framing != "aim" and rig.framing != "throw":
				rig.framing = "aim"
			player.face_yaw = lerp_angle(player.face_yaw, aim_yaw, 1.0 - exp(-delta * 6.0))
		elif player.stick.length() > 0.12 and not _throwing and (rig.framing == "aim" or rig.framing == "throw"):
			# A walk, including back up the pier while a stone is still out, owns the eye.
			rig.framing = ""
		elif rig.framing == "aim":
			rig.framing = ""
	hud.pose_btn.text = "站立" if _crouch else "半蹲"
	var near := _nearest_seat()
	var kind := ""
	if near != null:
		kind = str(near.get_meta("kind", ""))
	var can_sit := kind == "bench" or kind == "log"
	var can_sleep := kind == "hammock"
	var can_sun := kind == "towel" or kind == "lounger"
	hud.sit_btn.visible = not busy and (can_sit or can_sleep or can_sun)
	if can_sleep:
		hud.sit_btn.text = "睡觉"
	elif can_sun:
		hud.sit_btn.text = "晒太阳"
	else:
		hud.sit_btn.text = "坐下"
	var seated := rest_kind == "bench" or rest_kind == "log"
	# 躺下 and 起来 wait until the hips are actually on the seat.
	hud.lie_btn.visible = _pose_ready and seated and not _lying
	hud.up_btn.visible = (_pose_ready or _lying) and _sitting and not _throwing
	hud.place_stand(_lying)


func _on_action(name: String) -> void:
	if name == "夜晚" or name == "白天":
		night = not night
		_apply_night()
		_save()
	elif name == "声音：开" or name == "声音：关":
		amb.muted = not amb.muted
		hud.sound_btn.text = "声音：关" if amb.muted else "声音：开"
		if amb.muted:
			amb.ocean.stop()
		else:
			amb.start()
	elif name == "打水漂":
		_throw()
	elif name == "半蹲" or name == "站立":
		_crouch = not _crouch
		if _crouch and _on_tee_now():
			# The ready stance looks out to sea, not back up the pier.
			player.face_yaw = 0.0
			player.rotation.y = 0.0
	elif name == "观景":
		rig.hold_pitch = not rig.hold_pitch
	elif name == "固定视角":
		rig.follow = not rig.follow
	elif name == "帧时间":
		dbg.on = not dbg.on
		dbg.visible = dbg.on
		if dbg.copy_btn != null:
			dbg.copy_btn.visible = dbg.on
	elif name == "坐下" or name == "睡觉" or name == "晒太阳":
		var seat := _nearest_seat()
		if seat != null:
			_begin_rest(seat)
	elif name == "躺下":
		_begin_lie()
	elif name == "起来":
		_end_rest()


func _nearest_seat() -> Fadable:
	var best: Fadable
	var best_d := 1.7
	var p := player.global_position
	for item in props.items:
		if not item.has_meta("kind"):
			continue
		var d := item.global_position.distance_to(p)
		if d < best_d:
			best = item
			best_d = d
	return best


func _begin_rest(item: Fadable) -> void:
	if _sitting or player.boy == null:
		return
	_sitting = true
	_pose_ready = false
	_lying = false
	_sit_align = false
	_rest_item = item
	rest_kind = str(item.get_meta("kind", ""))
	item.hold_solid(true)
	joy.value = Vector2.ZERO
	player.stick = Vector2.ZERO
	player.locked = true
	var yaw := float(item.get_meta("yaw", 0.0))
	var pos := _seat_pos(item)
	if rest_kind == "bench":
		# Stand just in front of the seat, back toward the backrest, then sit down onto it.
		yaw = 0.0
		pos = item.global_transform * Vector3(0.0, 0.0, 0.78)
		pos.y = item.global_position.y + 0.02
		var open := item.global_transform.basis.z
		open.y = 0.0
		if open.length_squared() < 0.01:
			open = Vector3(0, 0, 1)
		open = open.normalized()
		rig.aim_yaw = atan2(open.x, open.z)
	else:
		rig.framing = "front"
		rig.pivot_y = 0.45 if rest_kind == "towel" or rest_kind == "lounger" or rest_kind == "hammock" else 0.7
	await _glide(pos, yaw, true)
	if rest_kind == "lounger" or rest_kind == "towel":
		player.boy.play_clip("lounger_lie", 0.2)
		return
	var enter := _clip_for(rest_kind, "enter")
	var idle := _clip_for(rest_kind, "idle")
	_sit_align = rest_kind == "bench"
	if enter != "":
		player.boy.play_clip(enter, 0.15)
		await _wait_clip(8.0 if rest_kind != "hammock" else 12.0)
	if idle != "":
		player.boy.play_clip(idle, 0.2)
	else:
		player.boy.play_clip("sit", 0.2)
	_plant_on_seat(1.0)
	if rest_kind == "bench":
		# Swing to the open side once the sit pose is on, not while he is still walking up.
		rig.framing = "seat"
		rig.pivot_y = 0.72
		rig.start_swing(rig.aim_yaw)


func _begin_lie() -> void:
	if player.boy == null:
		return
	if player.boy.rest != null:
		player.boy.rest.mode = ""
	if rest_kind == "bench" and _rest_item != null:
		_lying = true
		_sit_align = false
		_apply_bench_lie(_rest_item)
		await get_tree().process_frame
		_snap_bench(_rest_item.global_position)
		rig.framing = "lie"
		rig.pivot_y = 0.4
		if absf(angle_difference(rig.yaw, rig.aim_yaw)) > 0.35:
			rig.start_swing(rig.aim_yaw)
		return
	var clip := "lounger_lie" if rest_kind == "lounger" else "bench_lie"
	player.boy.play_clip(clip, 0.2)
	rig.pivot_y = 0.55


func _end_rest() -> void:
	if not _sitting:
		return
	var kind := rest_kind
	if player.boy != null and player.boy.rest != null:
		player.boy.rest.mode = ""
	if kind == "bench" or kind == "log" or kind == "hammock":
		var exit_name := _clip_for(kind, "exit")
		if exit_name != "" and player.boy != null:
			player.boy.play_clip(exit_name, 0.15)
			await _wait_clip(8.0 if kind != "hammock" else 12.0)
	var back := player.global_position
	var yaw := player.face_yaw
	var step := Vector3(-sin(yaw), 0, -cos(yaw)) * -0.55
	await _glide(back + step, yaw, true)
	if player.boy != null:
		player.boy.clear_hold()
	if _rest_item != null:
		_rest_item.hold_solid(false)
	_sitting = false
	_pose_ready = false
	_lying = false
	_sit_align = false
	rest_kind = ""
	_rest_item = null
	player.locked = false
	player.use_anchor = false
	rig.framing = ""
	rig.tight = false
	rig.pivot_y = 0.62


func _sit_weight() -> float:
	if player.boy == null or player.boy.anim == null:
		return 1.0
	var anim := player.boy.anim
	var cur := str(anim.current_animation)
	if cur == "" or not anim.has_animation(cur):
		return 0.85
	if cur.ends_with("bench_sit_idle") or cur.ends_with("/sit") or cur == "sit":
		return 1.0
	if not cur.contains("enter"):
		return 0.85
	var clip := anim.get_animation(cur)
	if clip == null or clip.length < 0.1:
		return 1.0
	return clampf((anim.current_animation_position / clip.length - 0.4) / 0.6, 0.0, 1.0)


func _plant_on_seat(weight: float) -> void:
	if weight < 0.02 or _rest_item == null or player.boy == null or player.boy.skel == null:
		return
	var skel: Skeleton3D = player.boy.skel
	var hi := skel.find_bone("mixamorig_Hips")
	if hi < 0:
		return
	skel.force_update_all_bone_transforms()
	var hip: Vector3 = (skel.global_transform * skel.get_bone_global_pose(hi)).origin
	# On the slats, far enough forward that the shins hang in front of the front rail.
	var seat: Vector3 = _rest_item.global_transform * Vector3(0.0, 0.50, 0.24)
	var step := (seat - hip) * weight
	# A few centimetres a frame. The hips arrive on the slats instead of popping.
	if step.length() > 0.045:
		step = step.normalized() * 0.045
	player.global_position += step
	player.anchor = player.global_position
	player.use_anchor = true
	# Face the open side of the bench so the camera there sees his face, not the hat.
	player.face_yaw = 0.0
	player.rotation.y = 0.0
	var cur := ""
	if player.boy.anim != null:
		cur = str(player.boy.anim.current_animation)
	if cur.ends_with("bench_sit_idle") and not _pose_ready:
		_pose_ready = true
		_pose_msec = Time.get_ticks_msec()
		print("SIT_READY")
	if _pose_ready and rig != null:
		rig.tight = Time.get_ticks_msec() - _pose_msec > 1500


func _fade_audit() -> void:
	var bad: Array[String] = []
	if player.boy != null:
		_scan_fade(player.boy, "boy", bad, true)
	if _rest_item != null:
		_scan_fade(_rest_item, "seat", bad, true)
	if props != null:
		for i in props.lod_count():
			if props.lod_both_visible(i):
				bad.append("lod doubled")
		for item in props.items:
			_scan_prop_fade(item, bad)
	if bad.is_empty():
		return
	print("FADE_FAIL %s" % " ".join(bad))


func _silence_prop_shadows(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in node.get_children():
		_silence_prop_shadows(c)


func _near_audit() -> void:
	if rig == null:
		return
	var origin := rig.global_position
	var bad: Array[String] = []
	if origin.y < 1.22:
		bad.append("water %.2f" % origin.y)
	var space := player.get_world_3d().direct_space_state if player != null else null
	if space != null:
		if _near_shape == null:
			_near_shape = SphereShape3D.new()
			_near_shape.radius = 1.2
			_near_query = PhysicsShapeQueryParameters3D.new()
			_near_query.shape = _near_shape
			_near_query.collision_mask = Constants.LAYER_BLOCK | Constants.LAYER_PROP
		_near_query.transform = Transform3D(Basis(), origin)
		if player != null:
			_near_query.exclude = [player.get_rid()]
		for hit in space.intersect_shape(_near_query, 6):
			var body := hit.collider as Node
			bad.append(body.name if body != null else "prop")
	if bad.is_empty():
		return
	print("NEAR_FAIL %s" % " ".join(bad))


func _scan_prop_fade(node: Node, bad: Array[String]) -> void:
	if str(node.name) == "Flame":
		return
	if node is MeshInstance3D:
		var mat := (node as MeshInstance3D).material_override as StandardMaterial3D
		if mat != null:
			var mode := mat.transparency
			var a := mat.albedo_color.a
			if mode == BaseMaterial3D.TRANSPARENCY_ALPHA_HASH or mode == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
				bad.append("%s hollow" % node.name)
			elif a < Constants.OCCLUSION_MIN - 0.02:
				bad.append("%s vanished %.2f" % [node.name, a])
	for c in node.get_children():
		_scan_prop_fade(c, bad)


func _scan_fade(node: Node, tag: String, bad: Array[String], must_solid: bool) -> void:
	if must_solid and node is GeometryInstance3D:
		var gi := node as GeometryInstance3D
		if gi.transparency > 0.01:
			bad.append("%s instance-fade %.2f" % [tag, gi.transparency])
			gi.transparency = 0.0
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var mats: Array[Material] = []
		if mi.material_override != null:
			mats.append(mi.material_override)
		for s in mi.get_surface_override_material_count():
			var sm := mi.get_surface_override_material(s)
			if sm != null:
				mats.append(sm)
		for mat in mats:
			var std := mat as StandardMaterial3D
			if std == null:
				continue
			if must_solid and (std.albedo_color.a < 0.99 or std.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED):
				bad.append("%s alpha %.2f" % [tag, std.albedo_color.a])
				std.albedo_color.a = 1.0
				std.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	for c in node.get_children():
		_scan_fade(c, tag, bad, must_solid)


func _clip_for(kind: String, phase: String) -> String:
	var table := {
		"bench": {"enter": "bench_sit_enter", "idle": "bench_sit_idle", "exit": "bench_sit_exit"},
		"log": {"enter": "log_sit_enter", "idle": "log_sit_idle", "exit": "log_sit_exit"},
		"hammock": {"enter": "hammock_enter", "idle": "hammock_sleep", "exit": "hammock_exit"},
	}
	if not table.has(kind):
		return "sit" if phase == "idle" else ""
	return str(table[kind][phase])


func _glide(pos: Vector3, yaw: float, stepping: bool = false) -> void:
	player.locked = true
	player.use_anchor = true
	var from := player.global_position
	var from_yaw := player.face_yaw
	var dist := from.distance_to(pos)
	var dur := clampf(dist / 0.85, 0.4, 0.9) if stepping else 0.45
	if stepping and player.boy != null:
		player.boy.play_clip("walk", 0.12)
		if player.boy.anim != null and dur > 0.05:
			player.boy.anim.speed_scale = clampf((dist / dur) / Constants.WALK_CLIP, 0.75, 1.25)
	var t := 0.0
	while t < dur:
		var dt := get_process_delta_time()
		if dt <= 0.0:
			dt = 1.0 / 30.0
		t += dt
		var k := smoothstep(0.0, 1.0, clampf(t / dur, 0.0, 1.0))
		player.anchor = from.lerp(pos, k)
		player.face_yaw = lerp_angle(from_yaw, yaw, k)
		player.rotation.y = player.face_yaw
		await get_tree().process_frame
	player.anchor = pos
	player.global_position = pos
	player.face_yaw = yaw
	player.rotation.y = yaw


func _wait_clip(limit: float) -> void:
	if player.boy == null or player.boy.anim == null:
		return
	var done := false
	var cb := func(_n: StringName) -> void:
		done = true
	player.boy.anim.animation_finished.connect(cb, CONNECT_ONE_SHOT)
	var start := Time.get_ticks_msec()
	while not done and Time.get_ticks_msec() - start < int(limit * 1000.0):
		var cur := str(player.boy.anim.current_animation)
		if cur != "" and player.boy.anim.has_animation(cur):
			var clip := player.boy.anim.get_animation(cur)
			if clip != null and player.boy.anim.current_animation_position >= clip.length - 0.08:
				break
		await get_tree().process_frame


func _throw() -> void:
	if _throwing or _sitting or player.boy == null or player.boy.arm == null:
		return
	var ends := IslandData.dock_ends()
	var p := player.global_position
	var on_tee := absf(p.x) < 3.2 and p.z < ends.y + 4.2 and p.z > ends.y - 1.0
	if not on_tee:
		return
	_throwing = true
	_banner_result = false
	joy.value = Vector2.ZERO
	player.stick = Vector2.ZERO
	player.locked = true
	if player.boy.ik != null:
		player.boy.ik.paused = false
		player.boy.ik.both_down = true
		player.boy.ik.contact_y = Constants.DECK_Y
	player.boy.holding = true
	rig.framing = "throw"
	var sea := Vector3(0, 0, -1)
	var aim := deg_to_rad(hud.aim_yaw_deg())
	player.face_yaw = atan2(-sea.x, -sea.z) + aim
	player.rotation.y = player.face_yaw
	player.boy.arm.aim_elev = deg_to_rad(hud.aim_elev_deg())
	player.boy.arm.aim_power = hud.aim_power()
	print("THROW_FACE yaw=%.3f crouch=%d aim=%.1f %.1f %.2f" % [
		player.face_yaw, 1 if _crouch else 0, hud.aim_yaw_deg(), hud.aim_elev_deg(), hud.aim_power(),
	])
	player.boy.arm.start(_crouch)
	player.boy.sync_throw_clip()


func _on_release(origin: Vector3, velocity: Vector3) -> void:
	if rig != null:
		rig.note_release()
	call_deferred("_spawn_stone", origin, velocity)


var _ripples: Array[Vector4] = []
var _wake: Array[Vector4] = []
var _wdir: Array[Vector4] = []


func add_ripple(at: Vector3, travel: Vector3 = Vector3.ZERO) -> void:
	add_ripple_aged(at, 0.0)
	_add_trail(at, travel)


func add_ripple_aged(at: Vector3, age: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	_ripples.append(Vector4(at.x, at.z, now - age, 1.0))
	while _ripples.size() > 6:
		_ripples.pop_front()
	_push_ripples(now)


func _push_ripples(now: float) -> void:
	if water_mat == null:
		return
	var i := 0
	while i < _ripples.size():
		if now - _ripples[i].z >= 3.7:
			_ripples.remove_at(i)
		else:
			i += 1
	var slots := ["ripple0", "ripple1", "ripple2", "ripple3", "ripple4", "ripple5"]
	for s in 6:
		var v := Vector4(0, 0, 0, 0)
		if s < _ripples.size():
			v = _ripples[s]
		water_mat.set_shader_parameter(slots[s], v)


func _add_trail(at: Vector3, travel: Vector3 = Vector3.ZERO) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var dir := Vector3(travel.x, 0.0, travel.z)
	if dir.length_squared() < 0.04 and not _wake.is_empty():
		var prev := _wake[_wake.size() - 1]
		dir = Vector3(at.x - prev.x, 0.0, at.z - prev.y)
	if dir.length_squared() < 0.04:
		dir = Vector3(0, 0, -1)
	dir = dir.normalized()
	if not _wake.is_empty():
		var last := _wake[_wake.size() - 1]
		if Vector2(last.x - at.x, last.y - at.z).length() < 0.45:
			return
	_wake.append(Vector4(at.x, at.z, now, 1.0))
	_wdir.append(Vector4(dir.x, dir.z, 1.0, 1.0))
	while _wake.size() > 8:
		_wake.pop_front()
		if not _wdir.is_empty():
			_wdir.pop_front()
	_push_trail(now)


func _push_trail(now: float) -> void:
	if water_mat == null:
		return
	var i := 0
	while i < _wake.size():
		if now - _wake[i].z >= 4.4:
			_wake.remove_at(i)
			if i < _wdir.size():
				_wdir.remove_at(i)
		else:
			i += 1
	for s in 8:
		var v := _wake[s] if s < _wake.size() else Vector4.ZERO
		var d := _wdir[s] if s < _wdir.size() else Vector4.ZERO
		water_mat.set_shader_parameter("trail%d" % s, v)
		water_mat.set_shader_parameter("td%d" % s, d)


func _clear_trail() -> void:
	_wake.clear()
	_wdir.clear()
	_push_trail(0.0)
	_push_guide(PackedVector4Array())
	if _stone_trail != null:
		_stone_trail.hush()


func _push_aim_guide() -> void:
	if water_mat == null:
		return
	var pts := PackedVector4Array()
	if _aiming and player != null and hud != null:
		var yaw := player.face_yaw
		var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
		var right := Vector3(-fwd.z, 0.0, fwd.x)
		var origin := player.global_position + Vector3(0.0, 0.46, 0.0) + fwd * 0.36 + right * 0.16
		var elev := deg_to_rad(hud.aim_elev_deg())
		var scale := lerpf(0.62, 1.0, clampf(hud.aim_power(), 0.0, 1.0))
		var base_s := 10.4 if _crouch else 11.2
		var base_l := 0.35 if _crouch else 0.45
		var planar := Vector2(base_s, base_l).rotated(elev) * scale
		var vel := fwd * planar.x + Vector3.UP * planar.y
		pts = SkipStone.preview(origin, vel)
	var on := 1 if _aiming and pts.size() > 0 else 0
	if on != _guide_was:
		_guide_was = on
		print("AIM_GUIDE on=%d n=%d" % [on, pts.size() if on == 1 else 0])
	_push_guide(pts)


func _push_guide(pts: PackedVector4Array) -> void:
	if water_mat == null:
		return
	for s in 6:
		var v := pts[s] if s < pts.size() else Vector4.ZERO
		water_mat.set_shader_parameter("guide%d" % s, v)


func _spawn_stone(origin: Vector3, velocity: Vector3) -> void:
	var stone := SkipStone.new()
	add_child(stone)
	_stone = stone
	stone.settled.connect(_on_stone_settled)
	stone.tree_exiting.connect(_forget_stone.bind(stone))
	stone.launch(origin, velocity, amb)
	_ensure_trail()
	_banner_result = false
	if hud != null and hud.banner != null:
		hud.banner.text = "出手"


func _forget_stone(stone: SkipStone) -> void:
	if _stone == stone:
		_stone = null
	if _stone_trail != null:
		_stone_trail.hush()
	_release_throw_cam()


func _push_skim() -> void:
	if water_mat == null:
		return
	var flying := _stone != null and is_instance_valid(_stone) and _stone.global_position.y < 0.55
	if not flying:
		if _skim_on:
			water_mat.set_shader_parameter("skim", Vector4(0, 0, 0, 0))
			_skim_on = false
		return
	var v := _stone.velocity
	var p := _stone.global_position
	_skim_on = true
	water_mat.set_shader_parameter("skim", Vector4(p.x, p.z, v.x, v.z))


func _warm_step() -> void:
	if _warm == null:
		_warm_build()
	_warm_frames += 1
	for i in _warm_groups.size():
		_warm_groups[i].visible = i == (_warm_frames - 1)
	if _warm_frames == 4 and not _clips_warmed:
		_warm_clips()
		_clips_warmed = true
	if _warm_frames < 6:
		return
	_warm.queue_free()
	_warm = null
	_warm_groups.clear()
	_warm_done = true
	var pool := get_node_or_null("SplashPool") as SplashPool
	if pool != null:
		pool.hush()


func _warm_build() -> void:
	# One group per frame, so a variant compile does not stack into one hitch.
	# The quads sit on the lens. They are a couple of centimetres across.
	_warm = Node3D.new()
	rig.cam.add_child(_warm)
	_warm.position = Vector3(0, 0, -0.28)
	var colored := _colored_card(Color(0.28, 0.46, 0.18))
	_warm_groups.append(_warm_group_shaders(colored))
	_warm_groups.append(_warm_group_multimesh(colored))
	_warm_groups.append(_warm_group_standard(true))
	_warm_groups.append(_warm_group_standard(false))
	_warm_groups.append(_warm_group_pebble())
	for i in _warm_groups.size():
		_warm_groups[i].visible = i == 0
	var pool := get_node_or_null("SplashPool") as SplashPool
	if pool == null:
		pool = SplashPool.new()
		pool.name = "SplashPool"
		add_child(pool)
	pool.flash(rig.cam.global_position + rig.cam.global_basis * Vector3(0.0, 0.0, -0.35))


func _warm_group_shaders(card: Mesh) -> Node3D:
	var g := Node3D.new()
	_warm.add_child(g)
	var grass := ShaderMaterial.new()
	grass.shader = load("res://shaders/grass.gdshader")
	grass.set_shader_parameter("sway_amp", 0.04)
	_warm_mesh(g, card, grass, -0.02)
	var bark := ShaderMaterial.new()
	bark.shader = load("res://shaders/bark.gdshader")
	bark.set_shader_parameter("fade", 0.42)
	_warm_mesh(g, card, bark, 0.02)
	return g


func _warm_group_multimesh(card: Mesh) -> Node3D:
	var g := Node3D.new()
	_warm.add_child(g)
	var grass := ShaderMaterial.new()
	grass.shader = load("res://shaders/grass.gdshader")
	grass.set_shader_parameter("sway_amp", 0.04)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = card
	mm.instance_count = 2
	mm.set_instance_transform(0, Transform3D(Basis.IDENTITY, Vector3(-0.02, 0, 0)))
	mm.set_instance_transform(1, Transform3D(Basis.IDENTITY, Vector3(0.02, 0, 0)))
	mm.set_instance_color(0, Color(0.9, 1.0, 0.85))
	mm.set_instance_color(1, Color(1.0, 0.95, 0.9))
	mm.set_instance_custom_data(0, Color(0, 0, 0, 0))
	mm.set_instance_custom_data(1, Color(1, 0.9, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = grass
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(mi)
	return g


func _warm_group_standard(vertex_color: bool) -> Node3D:
	var g := Node3D.new()
	_warm.add_child(g)
	var opaque := StandardMaterial3D.new()
	opaque.vertex_color_use_as_albedo = vertex_color
	opaque.roughness = 1.0
	opaque.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	opaque.albedo_color = Color(0.7, 0.55, 0.3)
	var fade := opaque.duplicate() as StandardMaterial3D
	fade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fade.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_OFF
	fade.albedo_color = Color(0.7, 0.55, 0.3, 0.4)
	var card := _colored_card(Color(0.8, 0.6, 0.3))
	_warm_mesh(g, card, opaque, -0.02)
	_warm_mesh(g, card, fade, 0.02)
	if not vertex_color:
		var flame := StandardMaterial3D.new()
		flame.albedo_color = Color(1.0, 0.55, 0.12, 0.8)
		flame.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var unshaded := StandardMaterial3D.new()
		unshaded.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		unshaded.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		unshaded.albedo_color = Color(1, 1, 1, 0.7)
		_warm_mesh(g, card, flame, -0.04)
		_warm_mesh(g, card, unshaded, 0.04)
	return g


func _warm_group_pebble() -> Node3D:
	var g := Node3D.new()
	_warm.add_child(g)
	var mesh := PebbleMesh.mesh()
	_warm_mesh(g, mesh, BoyVisual.pebble_mat(false), -0.02)
	_warm_mesh(g, mesh, BoyVisual.pebble_mat(true), 0.02)
	return g


func _warm_mesh(root: Node3D, mesh: Mesh, mat: Material, x: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(x, 0.0, 0.0)
	root.add_child(mi)


func _colored_card(col: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [
		Vector3(-0.012, -0.012, 0), Vector3(0.012, -0.012, 0), Vector3(0.012, 0.012, 0),
		Vector3(-0.012, -0.012, 0), Vector3(0.012, 0.012, 0), Vector3(-0.012, 0.012, 0),
	]
	for p in pts:
		st.set_color(col)
		st.set_uv(Vector2(0.5, 0.7))
		st.set_normal(Vector3(0, 0, 1))
		st.add_vertex(p)
	return st.commit()


func _warm_clips() -> void:
	# Decompress the sit clips behind the start gate, then put idle back
	# before the frame is drawn.
	if player == null or player.boy == null:
		return
	player.boy.play_clip("bench_sit_enter", 0.0)
	player.boy.play_clip("bench_sit_idle", 0.0)
	player.boy.play_clip("bench_sit_exit", 0.0)
	player.boy.clear_hold()


func _on_throw_done() -> void:
	_throwing = false
	player.locked = false
	player.boy.holding = false
	if player.boy.ik != null:
		player.boy.ik.paused = false
		player.boy.ik.both_down = false
		player.boy.ik.contact_y = 0.0
	_release_throw_cam()


func _ensure_trail() -> void:
	if _stone_trail != null and is_instance_valid(_stone_trail):
		return
	_stone_trail = StoneTrail.new()
	_stone_trail.name = "StoneTrail"
	# MeshInstance3D needs a Node3D ancestor to draw. Game is a plain Node.
	if rig != null:
		rig.add_child(_stone_trail)
	else:
		add_child(_stone_trail)


func _note_stone_trail() -> void:
	if _stone_trail == null:
		return
	var flying := _stone != null and is_instance_valid(_stone) and not _banner_result
	if flying:
		_stone_trail.follow(_stone.global_position, true)
	else:
		_stone_trail.hush()


func _note_stone_cam() -> void:
	if rig == null:
		return
	var live := false
	var at := Vector3.ZERO
	if _stone != null and is_instance_valid(_stone) and not _banner_result:
		var phase := 0.0
		if player != null and player.boy != null and player.boy.arm != null:
			phase = player.boy.arm.phase
		# Engage only after the stone has left the hand. The clip may already
		# have finished (phase 1.40) while the stone is still skipping.
		# The follow-through stays on the ready frame. The pan starts once
		# the stone is actually skipping, so bounce 1 is still in the lane
		# and the later rings stay in the portrait.
		if phase >= 0.58 and _stone.skips >= 1:
			live = true
			at = _stone.global_position
	rig.note_stone(at, live)


func _release_throw_cam() -> void:
	if _throwing:
		return
	if _stone != null and is_instance_valid(_stone):
		return
	if rig == null:
		return
	# Stay on the right-rear eye so the look can glide home. A walk still
	# clears this in _prompts and the camera eases back to the follow pose.
	var p := player.global_position
	var ends := IslandData.dock_ends()
	var on_tee := absf(p.x) < 3.2 and p.z < ends.y + 4.2 and p.z > ends.y - 1.0
	var moving := player.stick.length() > 0.12 or player.speed > 0.22
	if on_tee and not moving and not _sitting:
		rig.framing = "aim"
	else:
		rig.framing = ""


func _sync_throw_banner() -> void:
	if hud == null or hud.banner == null or player == null:
		return
	if _banner_result:
		if player.stick.length() > 0.25 and not _throwing:
			_banner_result = false
			hud.banner.text = ""
		return
	var line := ""
	var flying := _stone != null and is_instance_valid(_stone)
	if flying:
		line = "水漂中" if _stone.skips >= 1 else "出手"
	elif _throwing and player.boy != null and player.boy.arm != null and player.boy.arm.playing:
		line = "出手" if player.boy.arm.phase >= 0.52 else "蓄力"
	else:
		return
	if hud.banner.text != line:
		hud.banner.text = line


func _on_stone_settled(skips: int, dist: float) -> void:
	print("STONE skips=%d dist=%.2f" % [skips, dist])
	var better := skips > _best_skips or dist > _best_dist + 0.05
	var line := "弹跳 %d 次\n%.1f 米" % [skips, dist]
	if better:
		line += "\n新纪录!"
	_banner_result = true
	hud.banner.text = line
	_best_skips = maxi(_best_skips, skips)
	_best_dist = maxf(_best_dist, dist)
	hud.record.text = "最高纪录：弹跳 %d 次 · 最远 %.1f 米" % [_best_skips, _best_dist]
	if better:
		_save()


func _on_step(kind: String) -> void:
	amb.foot(kind)


func _load_save() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://settings.cfg") != OK:
		return
	night = bool(cf.get_value("game", "night", false))
	_best_skips = int(cf.get_value("game", "skips", 0))
	_best_dist = float(cf.get_value("game", "dist", 0.0))
	if hud != null:
		hud.record.text = "最高纪录：弹跳 %d 次 · 最远 %.1f 米" % [_best_skips, _best_dist]
	_apply_night()


func _apply_night() -> void:
	if sun == null:
		return
	sun.light_energy = 0.22 if night else 1.25
	sun.light_color = Color(0.62, 0.74, 1.0) if night else Color(1.0, 0.96, 0.88)
	if sky_mat != null:
		sky_mat.set_shader_parameter("night_k", 1.0 if night else 0.0)
	if water_mat != null:
		var haze := Vector3(0.10, 0.16, 0.28) if night else Vector3(0.62, 0.80, 0.92)
		water_mat.set_shader_parameter("horizon_color", haze)
	var envn := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if envn != null and envn.environment != null:
		envn.environment.ambient_light_energy = 0.18 if night else 0.55
		envn.environment.ambient_light_color = Color(0.35, 0.42, 0.62) if night else Color(0.72, 0.78, 0.74)
	props.apply_night(night)
	if hud != null:
		hud.night_btn.text = "白天" if night else "夜晚"


func _save() -> void:
	var cf := ConfigFile.new()
	cf.set_value("game", "night", night)
	cf.set_value("game", "skips", _best_skips)
	cf.set_value("game", "dist", _best_dist)
	cf.save("user://settings.cfg")


func _on_tee_now() -> bool:
	if player == null:
		return false
	var ends := IslandData.dock_ends()
	var p := player.global_position
	return absf(p.x) < 3.2 and p.z < ends.y + 4.2 and p.z > ends.y - 1.0


func _print_pier_feet() -> void:
	if player == null or player.boy == null or player.boy.ik == null:
		return
	var ends := IslandData.dock_ends()
	var p := player.global_position
	var on_pier := absf(p.x) < 3.4 and p.z < ends.x + 0.4 and p.z > ends.y - 1.2
	if not on_pier:
		return
	var ik := player.boy.ik
	print("PIER_FEET x=%.2f z=%.2f y=%.2f gap=%.2f/%.2f skate=%.2f" % [
		p.x, p.z, p.y, ik.sole_gap[0] * 100.0, ik.sole_gap[1] * 100.0, ik.skate_m * 100.0,
	])


func _sea_mesh() -> ArrayMesh:
	# Dense centre, then a coarse skirt past the 220 m horizon blend.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 32
	var half := 45.0
	var far := 260.0
	var grid: Array = []
	for z in n + 1:
		var row: Array[Vector3] = []
		for x in n + 1:
			row.append(Vector3(lerpf(-half, half, float(x) / float(n)), 0.0, lerpf(-half, half, float(z) / float(n))))
		grid.append(row)
	for z in n:
		for x in n:
			var a: Vector3 = grid[z][x]
			var b: Vector3 = grid[z][x + 1]
			var c: Vector3 = grid[z + 1][x]
			var d: Vector3 = grid[z + 1][x + 1]
			# a,b,c faces up. The other order is a back face, and cull_back
			# then shows the sky where the sea should be.
			_sea_tri(st, a, b, c)
			_sea_tri(st, b, d, c)
	_sea_skirt(st, grid, half, far)
	st.generate_normals()
	return st.commit()


func _sea_skirt(st: SurfaceTool, grid: Array, half: float, far: float) -> void:
	var n := 32
	var edges := [
		{"z": 0, "out": Vector3(0, 0, -1)},
		{"z": n, "out": Vector3(0, 0, 1)},
	]
	for edge in edges:
		var z: int = edge["z"]
		var out: Vector3 = edge["out"]
		for x in n:
			var inner_a: Vector3 = grid[z][x]
			var inner_b: Vector3 = grid[z][x + 1]
			var outer_a := Vector3(inner_a.x / half * far, 0.0, inner_a.z + out.z * (far - half))
			var outer_b := Vector3(inner_b.x / half * far, 0.0, inner_b.z + out.z * (far - half))
			_sea_up(st, inner_a, inner_b, outer_a, outer_b)
	for x_edge in [0, n]:
		var sign := -1.0 if x_edge == 0 else 1.0
		for z in n:
			var inner_a: Vector3 = grid[z][x_edge]
			var inner_b: Vector3 = grid[z + 1][x_edge]
			var outer_a := Vector3(inner_a.x + sign * (far - half), 0.0, inner_a.z / half * far)
			var outer_b := Vector3(inner_b.x + sign * (far - half), 0.0, inner_b.z / half * far)
			_sea_up(st, inner_a, inner_b, outer_a, outer_b)


func _sea_up(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	# generate_normals() faces the opposite way from Vector3.cross.
	# Pick the winding that comes out pointing up, or the sea is culled.
	var n := (b - a).cross(c - a)
	if n.y >= 0.0:
		_sea_tri(st, a, c, b)
		_sea_tri(st, c, d, b)
	else:
		_sea_tri(st, a, b, c)
		_sea_tri(st, b, d, c)


func _sea_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


func _ground_mat() -> ShaderMaterial:
	if _gmat != null:
		return _gmat
	if ground == null:
		return null
	for c in ground.get_children():
		if c is MeshInstance3D:
			_gmat = (c as MeshInstance3D).material_override as ShaderMaterial
			return _gmat
	return null


func _shot_name() -> String:
	var q := _query()
	var i := q.find("shot=")
	if i < 0:
		return ""
	var rest := q.substr(i + 5)
	var amp := rest.find("&")
	if amp >= 0:
		rest = rest.substr(0, amp)
	return rest


func _pose_shot() -> void:
	for _i in 12:
		await get_tree().process_frame
	if player == null or player.boy == null:
		return
	var ends := IslandData.dock_ends()
	var name := _shot_name()
	player.locked = true
	player.speed = 0.0
	fader.enabled = false
	rig.set_process(false)
	rig.cam.fov = 48.0
	var cam: Camera3D = rig.cam
	var tee := Vector3(0.0, Constants.DECK_Y, ends.y + 1.3)
	if name == "v63cap" or name == "v64cap" or name == "v65cap" or name == "v66cap" or name == "v67cap" or name == "v68cap" or name == "v69cap":
		var ver := "v63"
		if name == "v64cap":
			ver = "v64"
		elif name == "v65cap":
			ver = "v65"
		elif name == "v66cap":
			ver = "v66"
		elif name == "v67cap":
			ver = "v67"
		elif name == "v68cap":
			ver = "v68"
		elif name == "v69cap":
			ver = "v69"
		await _v63_capture(tee, ver)
		print("V63_CAP done")
		get_tree().quit()
		return
	if name == "near":
		_put(tee, 0.0)
		fader.enabled = true
		rig.yaw = 0.55
		rig.pitch = Constants.CAM_PITCH
		rig.dist = Constants.CAM_DIST
		rig.set_process(true)
		for _k in 24:
			await get_tree().process_frame
		print("SHOT_READY near")
		return
	if name == "face":
		_put(tee, PI)
		if player.boy.ik != null:
			player.boy.ik.paused = true
		player.boy.set_speed(0.0)
		_cam(cam, tee + Vector3(0.15, 1.15, 1.15), tee + Vector3(0, 0.95, 0))
		print("SHOT_READY face")
		return
	if name == "occ" or name.begins_with("occ_f"):
		var shore := ends.x
		var step := 0
		if name.begins_with("occ_f"):
			step = int(name.substr(5))
		var start := Vector3(0.7, 0.0, shore + 2.5)
		var goal := Vector3(1.5, 0.0, shore + 1.3)
		var occ := start.lerp(goal, clampf(float(step) / 7.0, 0.0, 1.0))
		var gy: float = ground.height(occ.x, occ.z)
		if gy > -2.0:
			occ.y = gy
		_put(occ, 0.0)
		player.boy.play_clip("walk", 0.0)
		if player.boy.anim != null:
			player.boy.anim.seek(0.12 + float(step) * 0.08, true)
			player.boy.anim.pause()
		if not _query().contains("occ=0"):
			fader.enabled = true
		# 35° down, tall-phone field, so the hut fits on the right and the palm row on the left.
		cam.fov = 80.0
		_cam(cam, Vector3(-0.2, 4.7, shore + 7.0), Vector3(2.0, 1.4, shore + 1.5))
		var settle := 0 if name == "occ" else 2 + step * 6
		for _k in settle:
			await get_tree().process_frame
		print("SHOT_READY ", name)
		return
	if name == "pace":
		dbg.on = true
		dbg.visible = true
		dbg.log_pace = true
		_put(Vector3(0.15, Constants.DECK_Y, ends.y + 7.5), PI)
		player.locked = false
		if player.boy.ik != null:
			player.boy.ik.paused = false
		rig.follow = true
		rig.yaw = PI
		rig.pitch = Constants.CAM_PITCH
		rig.dist = Constants.CAM_DIST
		rig.set_process(true)
		joy.value = Vector2(0, -1)
		player.stick = joy.value
		for _i in 120:
			await get_tree().process_frame
		print("PACE_DONE n=%d" % dbg.walk_ms.size())
		print("SHOT_READY pace")
		return
	if name == "walk":
		_put(Vector3(0.15, Constants.DECK_Y, ends.y + 3.2), 0.0)
		player.locked = false
		player.boy.holding = false
		if player.boy.ik != null:
			player.boy.ik.paused = false
		player.boy.set_speed(0.64)
		rig.set_process(true)
		print("SHOT_READY walk")
		return
	if name.begins_with("loc_"):
		var step := int(name.substr(4))
		# Mid-dock, facing inland, so a run stays on the planks.
		_put(Vector3(0.15, Constants.DECK_Y, ends.y + 7.5), PI)
		player.locked = false
		if player.boy.ik != null:
			player.boy.ik.paused = false
			player.boy.ik.both_down = false
		rig.follow = true
		rig.looking = false
		rig.hold_pitch = false
		rig.yaw = PI
		rig.pitch = Constants.CAM_PITCH
		rig.dist = Constants.CAM_DIST
		rig.set_process(true)
		var mag := 0.0
		var frames := 8
		if step == 1:
			mag = 0.55
			frames = 14
		elif step == 2:
			mag = 0.55
			frames = 48
		elif step == 3:
			mag = 1.0
			frames = 24
		elif step == 4:
			mag = 1.0
			frames = 36
		elif step == 5:
			joy.value = Vector2(0, -1)
			player.stick = joy.value
			for _i in 40:
				await get_tree().process_frame
			joy.value = Vector2.ZERO
			player.stick = Vector2.ZERO
			for _i in 16:
				await get_tree().process_frame
			print("SHOT_READY ", name)
			return
		joy.value = Vector2(0, -mag)
		player.stick = joy.value
		for _i in frames:
			await get_tree().process_frame
		print("SHOT_READY ", name)
		return
	if name.begins_with("orbit_"):
		var step := int(name.substr(6))
		_put(tee, 0.0)
		player.locked = true
		rig.follow = false
		rig.looking = false
		rig.hold_pitch = false
		rig.yaw = float(step) * TAU / 4.0
		rig.pitch = Constants.CAM_PITCH
		rig.dist = Constants.CAM_DIST
		rig.set_process(true)
		for _i in 8:
			await get_tree().process_frame
		print("SHOT_READY ", name)
		return
	if name.begins_with("throw_"):
		_put(tee, 0.0)
		if player.boy.ik != null:
			player.boy.ik.paused = false
			player.boy.ik.both_down = true
			player.boy.ik.contact_y = Constants.DECK_Y
		player.boy.arm.playing = true
		player.boy.arm.hold = true
		player.boy.arm.crouch = name == "throw_crouch"
		var phases := {
			"throw_windup": 0.16, "throw_whip": 0.48, "throw_release": 0.62, "throw_follow": 0.92, "throw_crouch": 0.44,
			"throw_s0": 0.18, "throw_s1": 0.30, "throw_s2": 0.40, "throw_s3": 0.50,
			"throw_s4": 0.60, "throw_s5": 0.72, "throw_s6": 0.84, "throw_s7": 0.96,
		}
		player.boy.arm.phase = float(phases.get(name, 0.48))
		player.boy.hold_throw_phase(player.boy.arm.crouch, player.boy.arm.phase)
		if player.boy.ik != null:
			player.boy.ik.clip_ground = true
		for _i in 6:
			await get_tree().process_frame
		var p := player.global_position
		# Wide enough that the hand and the first two skips share the frame.
		_throw_view(cam, p)
		if _query().contains("proxy=1"):
			_show_proxy_only()
		_show_flight(cam, name)
		print("SHOT_READY ", name)
		return
	if name.begins_with("skip_"):
		var step := int(name.substr(5))
		_put(tee, 0.0)
		if player.boy.ik != null:
			player.boy.ik.paused = false
			player.boy.ik.both_down = true
			player.boy.ik.contact_y = Constants.DECK_Y
		player.boy.arm.playing = true
		player.boy.arm.hold = true
		var phases := [0.34, 0.56, 0.64, 0.70, 0.82, 0.96]
		player.boy.arm.phase = float(phases[mini(step, 5)])
		player.boy.hold_throw_phase(false, player.boy.arm.phase)
		if player.boy.ik != null:
			player.boy.ik.clip_ground = true
		for _i in 4:
			await get_tree().process_frame
		var p := player.global_position
		_throw_view(cam, p)
		_show_skip(cam, p, step)
		print("SHOT_READY ", name)
		return
	if name.begins_with("bench_s") or name.begins_with("ham_s"):
		var bench := name.begins_with("bench_s")
		var step := int(name.substr(7 if bench else 5))
		var seat := "Bench" if bench else "Hammock"
		var item := _seat_named(seat)
		if item == null:
			print("SHOT_READY ", name)
			return
		var clips: Array[String] = []
		if bench:
			clips = ["", "bench_sit_idle", "bench_lie", ""]
		else:
			clips = ["", "hammock_sleep", "hammock_sleep", ""]
		if step == 0 or step == 3:
			var beside := item.global_position + Vector3(-1.1, 0, 1.2)
			var gy: float = ground.height(beside.x, beside.z)
			if gy > -1.5:
				beside.y = gy
			_put(beside, float(item.get_meta("yaw", 0.0)))
			if player.boy.ik != null:
				player.boy.ik.paused = false
			player.boy.clear_hold()
		else:
			_put_on_seat(seat)
			if player.boy.ik != null:
				player.boy.ik.paused = true
			player.boy.play_clip(clips[step], 0.0)
			if player.boy.anim != null:
				player.boy.anim.seek(0.35 if step == 1 else 0.7, true)
				player.boy.anim.pause()
		for _i in 4:
			await get_tree().process_frame
		var c := item.global_position
		if bench and step == 2:
			_apply_bench_lie(item)
			for _k in 2:
				await get_tree().process_frame
			_frame_bench(cam, item.global_position)
		else:
			_cam(cam, c + Vector3(-2.8, 1.7, 2.6), c + Vector3(0, 0.7, 0))
		print("SHOT_READY ", name)
		return
	if name == "bench_lie" or name == "lounger" or name == "hammock_rest":
		var seat_name: String = {"bench_lie": "Bench", "lounger": "Lounger", "hammock_rest": "Hammock"}[name]
		var clip: String = {"bench_lie": "hammock_sleep", "lounger": "lounger_lie", "hammock_rest": "hammock_sleep"}[name]
		_put_on_seat(seat_name)
		if player.boy.ik != null:
			player.boy.ik.paused = true
		player.boy.play_clip(clip, 0.0)
		if player.boy.anim != null:
			player.boy.anim.seek(0.6, true)
			player.boy.anim.pause()
		for _i in 4:
			await get_tree().process_frame
		var p := player.global_position
		var yaw := player.face_yaw
		var face := Vector3(-sin(yaw), 0.0, -cos(yaw))
		var side := Vector3(face.z, 0.0, -face.x)
		if name == "hammock_rest":
			var ham := _seat_named("Hammock")
			var c := ham.global_position if ham != null else p
			_cam(cam, c + Vector3(0.15, 1.65, 3.1), c + Vector3(0, 0.75, 0))
		elif name == "bench_lie":
			_cam(cam, p + side * 3.4 + Vector3(0, 1.9, 0) + face * 1.2, p + Vector3(0, 0.4, 0))
		else:
			_frame_for_shot(cam)
		print("SHOT_READY ", name)
		return
	var spot := tee
	var look := Vector3(1.5, 1.2, 4.0)
	var eye := Vector3(-5.5, 5.2, -7.5)
	if name == "pier":
		spot = Vector3(0.2, 0.0, ends.x + 0.6)
	elif name == "hut":
		var hut := _seat_named("Hut")
		spot = hut.global_position + Vector3(-1.6, 0, 2.2) if hut != null else spot
		eye = Vector3(-3.2, 2.6, 3.4)
		look = Vector3(1.2, 1.3, -0.4)
	elif name == "hammock":
		var ham := _seat_named("Hammock")
		spot = ham.global_position + Vector3(-1.8, 0, 1.6) if ham != null else spot
		eye = Vector3(-3.2, 2.6, 3.4)
		look = Vector3(1.2, 1.3, -0.4)
	if name != "spawn":
		var gy: float = ground.height(spot.x, spot.z)
		if gy > -2.0:
			spot.y = gy
	_put(spot, PI)
	_cam(cam, spot + eye, spot + look)
	print("SHOT_READY ", name)


func _v63_capture(tee: Vector3, ver: String = "v63") -> void:
	var out := "/agent/repos/stone-skipping-godot/screenshots/" + ver
	DirAccess.make_dir_recursive_absolute(out)
	_put(tee, 0.0)
	player.locked = true
	player.speed = 0.0
	fader.enabled = false
	rig.follow = true
	rig.looking = false
	rig.hold_pitch = false
	rig.set_process(true)
	rig.framing = ""
	rig.yaw = 0.0
	rig.pitch = Constants.CAM_PITCH
	rig.dist = Constants.CAM_DIST
	await _v63_size(390, 844)
	await _v63_frames(12)
	await _v63_save(out, "layout_390x844.png")
	await _v63_size(430, 932)
	await _v63_frames(6)
	await _v63_save(out, "layout_430x932.png")
	await _v63_size(844, 390)
	await _v63_frames(6)
	await _v63_save(out, "layout_844x390.png")
	await _v63_size(390, 844)
	if hud != null:
		hud.dismiss_hints()
	if (ver == "v68" or ver == "v69") and OS.get_environment("V68_AUDIT_ONLY") == "1":
		await _v68_audits(out)
		print("V63_CAP done")
		get_tree().quit()
		return
	var phases := {"ready": 0.0, "windup": 0.36, "whip": 0.48, "release": 0.58, "follow": 0.82}
	var order: Array[String] = ["ready", "windup", "whip", "release", "follow"]
	for stance in ["crouch", "stand"]:
		for tag in order:
			await _v63_pose(stance == "crouch", float(phases[tag]), tag)
			_v63_apply_throw_cam()
			await _v63_frames(2)
			await _v63_save(out, "pose_%s_%s.png" % [stance, tag])
			rig.framing = "side"
			rig._throw_w = 0.0
			await _v63_frames(8)
			await _v63_save(out, "pose_%s_%s_side.png" % [stance, tag])
			_v63_zoom(false)
			await _v63_frames(2)
			await _v63_save(out, "zoom_%s_%s_rear.png" % [stance, tag])
			_v63_zoom(true)
			await _v63_frames(2)
			await _v63_save(out, "zoom_%s_%s_side.png" % [stance, tag])
			if OS.get_environment("V63_FAST") == "1" and stance == "crouch" and tag == "follow":
				return
	print("V63_POSES saved")
	if ver == "v68" or ver == "v69":
		await _v68_audits(out)
	if ver == "v64" or ver == "v65" or ver == "v66" or ver == "v67" or ver == "v68" or ver == "v69":
		await _v64_night(out, tee)
	await _v63_gameplay(out, tee)


func _v63_pose(crouch_on: bool, phase: float, tag: String) -> void:
	player.boy.arm.playing = true
	player.boy.arm.hold = true
	player.boy.arm.armed = false
	player.boy.arm.crouch = crouch_on
	player.boy.arm.phase = phase
	if player.boy.ik != null:
		player.boy.ik.paused = false
		player.boy.ik.both_down = true
		player.boy.ik.contact_y = Constants.DECK_Y
		player.boy.ik.clip_ground = true
		player.boy.ik.pose_audit = tag
	player.boy.hold_throw_phase(crouch_on, phase)
	await _v63_frames(3)


func _v63_apply_throw_cam() -> void:
	rig.set_process(false)
	rig.framing = "throw"
	var chest: Vector3 = rig._chest()
	var hero: Array = rig._throw_frame(chest)
	var pos: Vector3 = hero[0]
	var look: Vector3 = hero[1]
	rig.cam.position = Vector3.ZERO
	rig.cam.rotation = Vector3.ZERO
	rig.cam.fov = 56.0
	rig.global_position = pos
	rig.look_at(look, Vector3.UP)
	var vp := get_viewport().get_visible_rect().size
	var screen := rig.cam.unproject_position(chest)
	var fwd := Vector3(-sin(player.face_yaw), 0.0, -cos(player.face_yaw))
	var right := Vector3(-fwd.z, 0.0, fwd.x)
	var rel := pos - chest
	var side_m := rel.dot(right)
	var back_m := rel.dot(-fwd)
	var az := rad_to_deg(atan2(side_m, maxf(back_m, 0.01)))
	var flat := Vector3(look.x - pos.x, 0.0, look.z - pos.z)
	var pitch := rad_to_deg(atan2(pos.y - look.y, maxf(flat.length(), 0.01)))
	print("FRAME chest=%.2f %.2f %.2f cam=%.2f %.2f %.2f look=%.2f %.2f %.2f screen=%.2f %.2f side=%.2f az=%.1f pitch=%.1f dist=%.2f" % [
		chest.x, chest.y, chest.z, pos.x, pos.y, pos.z, look.x, look.y, look.z,
		screen.x / maxf(vp.x, 1.0), screen.y / maxf(vp.y, 1.0), side_m, az, pitch, pos.distance_to(chest),
	])


func _v64_night(out: String, tee: Vector3) -> void:
	# Seaward from the tee: the lantern pool on the planks, then the moonlit sea.
	night = true
	_apply_night()
	_put(tee + Vector3(0.05, 0.0, 0.15), 0.0)
	player.locked = true
	if player.boy != null:
		player.boy.arm.playing = false
		player.boy.arm.armed = false
		player.boy.arm.hold = false
		player.boy.holding = false
		player.boy.clear_hold()
	if hud != null:
		hud.dismiss_hints()
		hud.night_btn.text = "白天"
	var ends := IslandData.dock_ends()
	# On the walkway, just inland of the post, looking seaward along the
	# lit boards. Portrait is narrow, so the post sits near the view axis.
	var eye := Vector3(0.72, Constants.DECK_Y + 1.28, ends.y + 7.4)
	var look := Vector3(1.05, Constants.DECK_Y + 0.18, ends.y - 8.0)
	rig.set_process(false)
	rig.cam.fov = 62.0
	rig.cam.position = Vector3.ZERO
	rig.cam.rotation = Vector3.ZERO
	rig.global_position = eye
	rig.look_at(look, Vector3.UP)
	await _v63_frames(10)
	await _v63_save(out, "night_pier.png")
	night = false
	_apply_night()
	rig.cam.fov = 56.0


func _v68_audits(out: String) -> void:
	# Front looks from the sea. Side is the throwing-arm side. Back looks seaward.
	var phases := {"ready": 0.0, "windup": 0.36, "whip": 0.48, "release": 0.58, "follow": 0.82}
	var order: Array[String] = ["ready", "windup", "whip", "release", "follow"]
	var hud_was := false
	if hud != null:
		hud_was = hud.visible
		hud.visible = false
	await _v63_size(640, 640)
	for tag in order:
		await _v63_pose(false, float(phases[tag]), tag)
		var chest := player.global_position + Vector3(0.0, 0.72, 0.0)
		var skel: Skeleton3D = player.boy.skel
		skel.force_update_all_bone_transforms()
		var lsh: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("mixamorig_LeftArm")).origin
		var rsh: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("mixamorig_RightArm")).origin
		var rhand: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("mixamorig_RightHand")).origin
		print("AUDIT %s lsh=%.2f %.2f %.2f rsh=%.2f %.2f %.2f rhand=%.2f %.2f %.2f chest=%.2f %.2f %.2f" % [
			tag, lsh.x, lsh.y, lsh.z, rsh.x, rsh.y, rsh.z, rhand.x, rhand.y, rhand.z, chest.x, chest.y, chest.z,
		])
		rig.set_process(false)
		rig.cam.fov = 36.0
		rig.cam.position = Vector3.ZERO
		rig.cam.rotation = Vector3.ZERO
		# Front from the sea. Side on the throwing-arm side. Back opposite the face.
		var left_dir := lsh - rsh
		left_dir.y = 0.0
		if left_dir.length_squared() < 1e-6:
			left_dir = Vector3(0.0, 0.0, -1.0)
		left_dir = left_dir.normalized()
		var face := Vector3(-left_dir.z, 0.0, left_dir.x)
		rig.global_position = chest + Vector3(0.0, 0.18, -2.35)
		rig.look_at(chest, Vector3.UP)
		await _v63_frames(2)
		await _v63_save(out, "audit_front_%s.png" % tag)
		rig.global_position = chest - left_dir * 2.30 + Vector3(0.0, 0.22, 0.0)
		rig.look_at(chest + Vector3(0.0, -0.04, 0.0), Vector3.UP)
		await _v63_frames(2)
		await _v63_save(out, "audit_side_%s.png" % tag)
		rig.global_position = chest - face * 2.25 + Vector3(0.0, 0.28, 0.0)
		rig.look_at(chest, Vector3.UP)
		await _v63_frames(2)
		await _v63_save(out, "audit_back_%s.png" % tag)
	if hud != null:
		hud.visible = hud_was
	await _v63_size(390, 844)
	print("V68_AUDITS saved")


func _v63_zoom(side: bool) -> void:
	rig.set_process(false)
	var yaw := player.face_yaw
	var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
	# True right. The old (fwd.z, 0, -fwd.x) looked at his left side.
	var right := Vector3(-fwd.z, 0.0, fwd.x)
	var chest := player.global_position + Vector3(0.0, 0.78, 0.0)
	var pos: Vector3
	var look: Vector3
	if side:
		pos = chest - fwd * 0.55 + right * 2.15 + Vector3(0.0, 0.28, 0.0)
		look = chest + fwd * 0.05 + Vector3(0.0, -0.12, 0.0)
	else:
		var ang := deg_to_rad(32.0)
		pos = chest + (-fwd * cos(ang) + right * sin(ang)) * 1.85 + Vector3(0.0, 0.42, 0.0)
		look = chest + fwd * 0.35 - right * 0.08 + Vector3(0.0, -0.08, 0.0)
	rig.global_position = pos
	rig.look_at(look, Vector3.UP)
	if rig.cam != null:
		rig.cam.fov = 40.0


func _v63_gameplay(out: String, tee: Vector3) -> void:
	# Crouch aim, the real throw camera, buttons still up.
	_put(tee, 0.0)
	_crouch = true
	_throwing = false
	player.locked = false
	player.boy.arm.hold = false
	player.boy.arm.playing = false
	player.boy.arm.armed = true
	player.boy.arm.crouch = true
	player.boy.sync_throw_clip()
	if player.boy.ik != null:
		player.boy.ik.clip_ground = true
		player.boy.ik.both_down = true
		player.boy.ik.contact_y = Constants.DECK_Y
	rig.set_process(true)
	rig.framing = "aim"
	rig._throw_w = 1.0
	await _v63_frames(10)
	await _v63_save(out, "14b_crouch.png")
	# Daytime pier walk.
	player.boy.arm.armed = false
	player.boy.holding = false
	player.boy.sync_throw_clip()
	rig.framing = ""
	rig._throw_w = 0.0
	rig.yaw = PI
	player.locked = false
	var walk_at := Vector3(0.15, Constants.DECK_Y, IslandData.dock_ends().y + 6.0)
	_put(walk_at, PI)
	joy.value = Vector2(0, -1)
	player.stick = joy.value
	await _v63_frames(36)
	await _v63_save(out, "14d_stick.png")
	joy.value = Vector2.ZERO
	player.stick = Vector2.ZERO
	await _v63_frames(10)
	await _v63_save(out, "14d_stick_land.png")
	# Live crouch throw. Follow-through, a skip, then the result pill.
	# A fresh record, so the still shows the three-line pill.
	if out.ends_with("/v65") or out.ends_with("/v66") or out.ends_with("/v67") or out.ends_with("/v68") or out.ends_with("/v69"):
		_best_skips = 0
		_best_dist = 0.0
		if hud != null and hud.record != null:
			hud.record.text = "最高纪录：弹跳 0 次 · 最远 0.0 米"
	_put(tee, 0.0)
	_crouch = true
	player.locked = false
	_throw()
	var saw_follow := false
	var saw_chain := false
	for _i in 900:
		await get_tree().process_frame
		var phase := 0.0
		if player.boy != null and player.boy.arm != null:
			phase = player.boy.arm.phase
		if not saw_follow and phase >= 0.80 and phase < 1.2:
			saw_follow = true
			var skips_now := -1
			if _stone != null and is_instance_valid(_stone):
				skips_now = _stone.skips
			await _v63_save(out, "16_rapid.png")
		var flying := _stone != null and is_instance_valid(_stone)
		var chain_at := 2
		if out.ends_with("/v65"):
			chain_at = 4
		elif out.ends_with("/v66"):
			chain_at = 5
		elif out.ends_with("/v67") or out.ends_with("/v68") or out.ends_with("/v69"):
			chain_at = 4
		if not saw_chain and flying and _stone.skips >= chain_at:
			var scr := rig.cam.unproject_position(_stone.global_position)
			var vp := get_viewport().get_visible_rect().size
			var xf := scr.x / maxf(vp.x, 1.0)
			var yf := scr.y / maxf(vp.y, 1.0)
			var boy := rig.cam.unproject_position(player.global_position + Vector3(0.0, 0.62, 0.0))
			var bx := boy.x / maxf(vp.x, 1.0)
			print("CHAIN_FRAME skips=%d x=%.2f y=%.2f boy=%.2f" % [_stone.skips, xf, yf, bx])
			# v66 waits until the stone is inside the portrait. A later skip
			# is still a fair chain still if the pan needed another beat.
			var framed := xf > 0.36 and xf < 0.80 and yf > 0.16 and yf < 0.64
			if out.ends_with("/v67") or out.ends_with("/v68") or out.ends_with("/v69"):
				framed = xf > 0.40 and xf < 0.92 and yf > 0.18 and yf < 0.70 and bx >= 0.09 and bx < 0.20
			if (out.ends_with("/v67") or out.ends_with("/v68") or out.ends_with("/v69")) and not framed:
				pass
			elif out.ends_with("/v66") and not framed and _stone.skips < 7:
				pass
			else:
				saw_chain = true
				await _v63_save(out, "16_chain.png")
		if _banner_result:
			if (out.ends_with("/v67") or out.ends_with("/v68") or out.ends_with("/v69")) and not saw_chain:
				saw_chain = true
				await _v63_save(out, "16_chain.png")
			if out.ends_with("/v66") or out.ends_with("/v67") or out.ends_with("/v68") or out.ends_with("/v69"):
				for _w in 120:
					await get_tree().process_frame
					if rig.pan_home():
						break
			await _v63_frames(4)
			await _v63_save(out, "16_result.png")
			break
	_crouch = false
	_throwing = false
	player.locked = false
	_put(tee, 0.0)
	_throw()
	for _i in 900:
		await get_tree().process_frame
		if _banner_result:
			break
	# Meadow frame with the debug counter on.
	dbg.on = true
	dbg.visible = true
	player.boy.arm.playing = false
	player.boy.arm.armed = false
	player.boy.holding = false
	player.locked = true
	rig.framing = ""
	rig._throw_w = 0.0
	var meadow := Vector3(3.2, 0.0, 2.2)
	var gy: float = ground.height(meadow.x, meadow.z)
	if gy > -2.0:
		meadow.y = gy
	_put(meadow, 0.4)
	rig.yaw = 0.4
	rig.pitch = Constants.CAM_PITCH
	rig.dist = 6.4
	rig.set_process(true)
	await _v63_frames(20)
	await _v63_save(out, "meadow_prim.png")


func _v63_frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame


func _v63_save(dir: String, file: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(dir.path_join(file))
	print("V63_SAVE %s %dx%d err=%d" % [file, img.get_width(), img.get_height(), err])


func _v63_size(w: int, h: int) -> void:
	DisplayServer.window_set_size(Vector2i(w, h))
	get_tree().root.size = Vector2i(w, h)
	await _v63_frames(3)


func _seat_named(node_name: String) -> Fadable:
	for item in props.items:
		if item.name == node_name:
			return item
	return null


func _show_proxy_only() -> void:
	var skel: Skeleton3D = player.boy.skel
	if skel == null:
		return
	var proxy := skel.get_node_or_null("ShadowProxy") as MeshInstance3D
	if proxy == null:
		return
	proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.75, 0.55, 0.35)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	proxy.material_override = mat
	_hide_color_meshes(player.boy.model)


func _hide_color_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).visible = false
	for c in node.get_children():
		_hide_color_meshes(c)


func _show_throw_stone(shot: String) -> void:
	var skel: Skeleton3D = player.boy.skel
	if skel == null:
		return
	var hand := skel.find_bone("mixamorig_RightHand")
	if hand < 0:
		return
	var xf := skel.global_transform * skel.get_bone_global_pose(hand)
	var elbow := skel.find_bone("mixamorig_RightForeArm")
	var origin := xf.origin
	var palm := Vector3.ZERO
	if elbow >= 0:
		var ep := (skel.global_transform * skel.get_bone_global_pose(elbow)).origin
		palm = origin - ep
		if palm.length_squared() > 1e-6:
			origin += palm.normalized() * 0.12
	# The throw camera sits on -X/+Z. Push the stone out of the fist toward that camera.
	origin += Vector3(-1.85, 0.35, 2.15).normalized() * 0.2
	var fwd := Vector3(-sin(player.face_yaw), 0.0, -cos(player.face_yaw))
	var phase := 0.0
	var phase_map := {
		"throw_release": 0.62, "throw_follow": 0.92, "throw_whip": 0.48,
		"throw_s0": 0.18, "throw_s1": 0.30, "throw_s2": 0.40, "throw_s3": 0.50,
		"throw_s4": 0.60, "throw_s5": 0.72, "throw_s6": 0.84, "throw_s7": 0.96,
	}
	if phase_map.has(shot):
		phase = float(phase_map[shot])
	if phase >= 0.48:
		var out := clampf((phase - 0.46) / 0.36, 0.0, 1.0)
		# Straight and flat toward the water, about knee height.
		origin += fwd * (0.05 + out * 0.55)
		origin.y = player.global_position.y + 0.40
	var stone := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.11
	mesh.height = 0.22
	stone.mesh = mesh
	stone.scale = Vector3(1.25, 0.28, 1.05)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.16, 0.15, 0.14)
	stone.material_override = mat
	stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stone)
	stone.global_position = origin


func _throw_view(cam: Camera3D, p: Vector3) -> void:
	# Boy in the lower frame, open water above him, release and the first skips together.
	_cam(cam, p + Vector3(-2.4, 1.55, 2.7), p + Vector3(0.15, 0.6, -0.7))


func _skip_spot(p: Vector3, ahead: float, side: float) -> Vector3:
	var yaw := player.face_yaw
	var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var right := Vector3(fwd.z, 0.0, -fwd.x)
	return p + fwd * ahead + right * side + Vector3(0, 0.12, 0)


func _sea_at(cam: Camera3D, sx: float, sy: float) -> Vector3:
	var vp := get_viewport().get_visible_rect().size
	var px := Vector2(vp.x * sx, vp.y * sy)
	var origin := cam.project_ray_origin(px)
	var dir := cam.project_ray_normal(px)
	if absf(dir.y) < 0.0001:
		return origin
	var t := (0.08 - origin.y) / dir.y
	return origin + dir * maxf(t, 0.05)


func _grip_pos(p: Vector3) -> Vector3:
	if player.boy == null or player.boy.skel == null:
		return p + Vector3(0, 0.7, -0.2)
	var grip := player.boy.skel.get_node_or_null("PebbleGrip") as Node3D
	if grip != null:
		return grip.global_position
	return p + Vector3(0, 0.7, -0.2)


func _show_flight(cam: Camera3D, shot: String) -> void:
	var phase_map := {
		"throw_s0": 0.18, "throw_s1": 0.30, "throw_s2": 0.40, "throw_s3": 0.50,
		"throw_s4": 0.60, "throw_s5": 0.72, "throw_s6": 0.84, "throw_s7": 0.96,
	}
	var phase := float(phase_map.get(shot, 0.3))
	if phase < 0.52 or player.boy == null:
		return
	if player.boy.pebble != null:
		player.boy.pebble.visible = false
	var hand := _grip_pos(player.global_position)
	var skip_a := _skip_spot(player.global_position, 2.8, -1.3)
	var skip_b := _skip_spot(player.global_position, 3.7, -0.9)
	var pos := hand
	if phase < 0.68:
		var t := clampf((phase - 0.52) / 0.16, 0.0, 1.0)
		pos = hand.lerp(skip_a, t)
		pos.y = lerpf(hand.y, 0.22, t) + sin(t * PI) * 0.28
	else:
		var t2 := clampf((phase - 0.68) / 0.22, 0.0, 1.0)
		pos = skip_a.lerp(skip_b, t2)
		pos.y = 0.2 + sin(t2 * PI) * 0.22
		if t2 < 0.15:
			_impact(skip_a, 0.08, true, false)
	_place_pebble(pos, phase >= 0.7)
	_trail(hand, pos)


func _show_skip(cam: Camera3D, p: Vector3, step: int) -> void:
	var hand := _grip_pos(p)
	var skip_a := _skip_spot(p, 2.8, -1.3)
	var skip_b := _skip_spot(p, 3.7, -0.9)
	if step <= 0:
		return
	if player.boy.pebble != null and step >= 1:
		player.boy.pebble.visible = false
	if step == 1:
		var pos := hand.lerp(skip_a, 0.72)
		pos.y = 0.34
		_place_pebble(pos)
		_trail(hand, pos)
		return
	if step == 2:
		_place_pebble(skip_a + Vector3(0, 0.2, 0))
		_impact(skip_a, 0.06, true, false)
		_trail(hand, skip_a)
	elif step == 3:
		var mid := skip_a.lerp(skip_b, 0.45)
		mid.y = 0.28
		_place_pebble(mid, true)
		_trail(skip_a, mid)
		_impact(skip_a, 0.42, false, true)
	elif step == 4:
		_place_pebble(skip_b + Vector3(0, 0.2, 0), true)
		_impact(skip_b, 0.06, true, false)
		_impact(skip_a, 0.72, false, true)
		_trail(skip_a, skip_b)
	else:
		var onward := skip_b + (skip_b - skip_a).normalized() * 0.35
		onward.y = 0.12
		_place_pebble(onward, true)
		_column(skip_b)
		_impact(skip_b, 0.08, true, true)
		_impact(skip_a, 0.9, false, true)


func _impact(at: Vector3, age: float, crown: bool, foam_on: bool) -> void:
	add_ripple_aged(at, age)
	if age < 0.35:
		_contact_shadow(at, lerpf(0.75, 0.25, age / 0.35))
	if crown:
		_spray(at)
	if foam_on and age < 1.05:
		var grow := clampf(age / 0.5, 0.35, 1.0)
		_foam(at, (1.0 - smoothstep(0.15, 1.05, age)) * 0.62, 0.4 + grow * 0.3)


func _trail(a: Vector3, b: Vector3) -> void:
	for i in 12:
		var t := float(i + 1) / 13.0
		var crumb := _soft_crumb(b.lerp(a, t))
		var mat := crumb.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color.a = 0.5 * (1.0 - t)


func _place_pebble(at: Vector3, wet: bool = false) -> MeshInstance3D:
	var stone := MeshInstance3D.new()
	stone.mesh = PebbleMesh.mesh()
	stone.material_override = BoyVisual.pebble_mat(wet)
	stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stone)
	stone.global_position = at
	return stone


func _soft_crumb(at: Vector3) -> MeshInstance3D:
	var bit := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.032
	mesh.height = 0.064
	mesh.radial_segments = 6
	mesh.rings = 3
	bit.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.96, 0.95, 0.9, 0.5)
	bit.material_override = mat
	bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bit)
	bit.global_position = at
	return bit


func _contact_shadow(at: Vector3, alpha: float) -> void:
	var disc := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.11
	mesh.bottom_radius = 0.11
	mesh.height = 0.006
	mesh.radial_segments = 12
	disc.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.02, 0.04, 0.06, alpha)
	disc.material_override = mat
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disc)
	disc.global_position = Vector3(at.x, 0.11, at.z)


func _foam(at: Vector3, alpha: float, radius: float) -> void:
	var disc := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.008
	mesh.radial_segments = 16
	disc.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.97, 0.99, 1.0, alpha)
	disc.material_override = mat
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disc)
	disc.global_position = Vector3(at.x, 0.125, at.z)


func _column(at: Vector3) -> void:
	var col := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.02
	mesh.bottom_radius = 0.08
	mesh.height = 0.7
	mesh.radial_segments = 8
	col.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.96, 0.98, 1.0, 0.8)
	col.material_override = mat
	col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(col)
	col.global_position = Vector3(at.x, 0.4, at.z)


func _spray(at: Vector3) -> void:
	for i in 14:
		var drop := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.055 if i < 10 else 0.04
		mesh.height = mesh.radius * 2.0
		mesh.radial_segments = 6
		mesh.rings = 3
		drop.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(1, 1, 1)
		drop.material_override = mat
		drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(drop)
		var ang := TAU * float(i) / 10.0
		if i < 10:
			drop.global_position = at + Vector3(cos(ang) * 0.62, 0.38 + float(i % 3) * 0.08, sin(ang) * 0.62)
		else:
			var a2 := TAU * float(i) / 4.0
			drop.global_position = at + Vector3(cos(a2) * 0.18, 0.72, sin(a2) * 0.18)


func _bone_world(bone_name: String) -> Vector3:
	var skel: Skeleton3D = player.boy.skel
	var i := skel.find_bone(bone_name)
	if i < 0:
		return player.global_position
	return (skel.global_transform * skel.get_bone_global_pose(i)).origin


func _apply_bench_lie(item: Fadable) -> void:
	player.face_yaw = 0.0
	player.rotation.y = 0.0
	player.locked = true
	if player.boy.ik != null:
		player.boy.ik.paused = true
	player.boy.lay_flat("bench")
	var c := item.global_position
	player.global_position = c + Vector3(0.0, 0.7, 0.04)


func _snap_bench(c: Vector3) -> void:
	var head := _bone_world("mixamorig_Head")
	var hips := _bone_world("mixamorig_Hips")
	# Head bone near the +X end. Hips sit just above the slats so the back touches.
	var dx := (c.x + 0.55) - head.x
	var dy := (c.y + 0.52) - hips.y
	var dz := (c.z + 0.02) - hips.z
	player.global_position += Vector3(dx, dy, dz)
	player.anchor = player.global_position
	player.use_anchor = true


func _frame_bench(cam: Camera3D, c: Vector3) -> void:
	_snap_bench(c)
	var head := _bone_world("mixamorig_Head")
	var foot := _bone_world("mixamorig_LeftFoot")
	var hips := _bone_world("mixamorig_Hips")
	print("LIE head=", head, " hips=", hips, " foot=", foot, " bench=", c)
	var mid := (head + foot) * 0.5
	var along := foot - head
	along.y = 0.0
	if along.length() < 0.2:
		along = Vector3(1, 0, 0)
	var side := Vector3(-along.z, 0.0, along.x).normalized()
	if side.z < 0.0:
		side = -side
	var dist := along.length() / (2.0 * tan(deg_to_rad(12.0))) * 1.35
	dist = clampf(dist, 3.4, 8.5)
	_cam(cam, mid + side * dist + Vector3(0, 0.9, 0), mid + Vector3(0, 0.05, 0))


func _shot_ring(at: Vector3, radius: float) -> void:
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius * 0.72
	mesh.outer_radius = radius
	mesh.rings = 10
	mesh.ring_segments = 8
	ring.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.97, 0.99, 1.0, 0.95)
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	ring.global_position = at


func _seat_pos(item: Fadable) -> Vector3:
	var local: Vector3 = item.get_meta("seat_local", Vector3.ZERO)
	var pos: Vector3 = item.global_transform * local
	if bool(item.get_meta("on_prop", false)):
		pos.y += float(item.get_meta("lift", 0.0))
		return pos
	var gy: float = ground.height(pos.x, pos.z)
	if gy > -1.5:
		pos.y = gy
	else:
		pos.y = item.global_position.y
	pos.y += float(item.get_meta("lift", 0.0))
	return pos


func _put_on_seat(node_name: String) -> void:
	var item := _seat_named(node_name)
	if item == null:
		return
	var yaw := float(item.get_meta("yaw", 0.0))
	_put(_seat_pos(item), yaw)


func _put(spot: Vector3, yaw: float) -> void:
	player.global_position = spot
	player.anchor = spot
	player.use_anchor = true
	player.face_yaw = yaw
	player.rotation.y = yaw
	player.reset_physics_interpolation()


func _cam(cam: Camera3D, eye: Vector3, at: Vector3) -> void:
	cam.global_position = eye
	cam.look_at(at, Vector3.UP)


func _frame_for_shot(cam: Camera3D) -> void:
	var p := player.global_position
	var yaw := player.face_yaw
	var face := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var side := Vector3(face.z, 0.0, -face.x)
	_cam(cam, p + side * 3.4 + Vector3(0, 1.45, 0) + face * 1.1, p + Vector3(0, 0.55, 0))


func _query() -> String:
	if OS.has_feature("web"):
		var v = JavaScriptBridge.eval("window.location.search", true)
		return str(v)
	var acc := ""
	for a in OS.get_cmdline_user_args():
		acc += str(a)
	return acc
