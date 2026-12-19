class_name Hud
extends Control

signal action(name: String)

var title: Label
var hint: Label
var record: Label
var night_btn: Button
var sound_btn: Button
var throw_btn: Button
var sit_btn: Button
var lie_btn: Button
var pose_btn: Button
var up_btn: Button
var banner: Label
var banner_body: Label
var banner_gold: Label
var banner_pill: Panel
var sound_tip: Label
var aim_box: Control
var aim_panel: Panel
var frame_btn: Button
var hint_pill: Panel
var yaw_slider: HSlider
var elev_slider: HSlider
var power_slider: HSlider
var yaw_value: Label
var elev_value: Label
var power_value: Label
var _font: Font
var _right: VBoxContainer
var _aim_rect_noted := false
var _hud_logged := Vector2.ZERO
var _hint_sig := ""
var _banner_sig := "\t"


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = _with_cjk(load("res://assets/ui.otf") as Font)
	title = _label("海岛打水漂", Vector2(16, 12), 22)
	_pin_top_left(title, 16, 12, 200, 32)
	record = _label("最高纪录：弹跳 0 次 · 最远 0.0 米", Vector2(16, 40), 14)
	_pin_top_left(record, 16, 40, 280, 22)
	hint_pill = Panel.new()
	hint_pill.name = "HintPill"
	hint_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_pill.visible = false
	var pill := StyleBoxFlat.new()
	pill.bg_color = Color(0.04, 0.09, 0.14, 0.66)
	pill.border_color = Color(0.78, 0.90, 0.96, 0.28)
	pill.set_border_width_all(1)
	pill.set_corner_radius_all(16)
	pill.shadow_color = Color(0, 0, 0, 0.16)
	pill.shadow_size = 8
	pill.shadow_offset = Vector2(0, 2)
	hint_pill.add_theme_stylebox_override("panel", pill)
	add_child(hint_pill)
	# Short enough to sit on one line each, above the stick. The full mute
	# sentence stays intact. Nothing is clipped mid-character.
	hint = _label("摇杆走路，推到底就跑\n去码头尽头打水漂", Vector2(16, 760), 13)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	hint.clip_text = false
	hint.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_right = VBoxContainer.new()
	_right.name = "RightRail"
	_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right.add_theme_constant_override("separation", 8)
	add_child(_right)
	# Code-created controls default to position layout, which treats a negative
	# offset as a negative coordinate. Anchors have to be set explicitly or the
	# rail sits off the left edge on every phone.
	_anchor(_right, Control.PRESET_TOP_RIGHT, -136, 16, -12, 480)
	_right.grow_vertical = Control.GROW_DIRECTION_END
	var names := ["观景", "固定视角", "声音：开", "夜晚"]
	for i in names.size():
		var b := _rail_button(names[i])
		if names[i] == "夜晚":
			night_btn = b
		elif names[i].begins_with("声音"):
			sound_btn = b
		b.pressed.connect(_on_btn.bind(names[i]))
	throw_btn = _rail_button("打水漂")
	throw_btn.visible = false
	throw_btn.pressed.connect(_on_btn.bind("打水漂"))
	pose_btn = _rail_button("半蹲")
	pose_btn.visible = false
	pose_btn.pressed.connect(_on_btn.bind("半蹲"))
	sit_btn = _rail_button("坐下")
	sit_btn.visible = false
	sit_btn.pressed.connect(_on_btn.bind("坐下"))
	lie_btn = _rail_button("躺下")
	lie_btn.visible = false
	lie_btn.pressed.connect(_on_btn.bind("躺下"))
	up_btn = _rail_button("起来")
	up_btn.visible = false
	up_btn.pressed.connect(_on_btn.bind("起来"))
	frame_btn = _button("帧时间", Vector2.ZERO)
	frame_btn.custom_minimum_size = Vector2(124, 36)
	_anchor(frame_btn, Control.PRESET_BOTTOM_RIGHT, -136, -52, -12, -16)
	frame_btn.pressed.connect(_on_btn.bind("帧时间"))
	banner_pill = Panel.new()
	banner_pill.name = "ThrowBanner"
	banner_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_pill.visible = false
	var banner_box := StyleBoxFlat.new()
	banner_box.bg_color = Color(0.05, 0.11, 0.18, 0.46)
	banner_box.border_color = Color(0.82, 0.93, 0.98, 0.62)
	banner_box.set_border_width_all(1)
	banner_box.set_corner_radius_all(14)
	banner_pill.add_theme_stylebox_override("panel", banner_box)
	add_child(banner_pill)
	banner = _label("", Vector2(16, 274), 16)
	sound_tip = _label("若无声，请关闭侧面静音开关", Vector2(16, 92), 12)
	sound_tip.visible = false
	sound_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sound_tip.autowrap_mode = TextServer.AUTOWRAP_OFF
	sound_tip.clip_text = false
	sound_tip.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	sound_tip.add_theme_color_override("font_color", Color(0.82, 0.91, 0.96))
	_reparent_hint(sound_tip)
	_reparent_hint(hint)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	banner.clip_text = false
	banner.autowrap_mode = TextServer.AUTOWRAP_OFF
	_reparent_banner()
	# banner keeps the plain string the game sets. The pill draws body and the
	# gold record line separately so the third line cannot spill the border.
	banner.visible = false
	banner_body = _label("", Vector2.ZERO, 16)
	banner_gold = _label("", Vector2.ZERO, 16)
	banner_gold.add_theme_color_override("font_color", Color(1.0, 0.86, 0.46))
	_reparent_banner_line(banner_body)
	_reparent_banner_line(banner_gold)
	_aim_panel()
	resized.connect(_fit_chrome)
	get_viewport().size_changed.connect(_fit_chrome)
	call_deferred("_fit_chrome")


func _with_cjk(font: Font) -> Font:
	if font == null or not (font is FontFile):
		return font
	var fb := load("res://assets/cjk_fallback.ttf") as Font
	if fb == null:
		return font
	var ff := font as FontFile
	if not ff.fallbacks.has(fb):
		ff.fallbacks.append(fb)
	return ff


func _aim_panel() -> void:
	# Upper left, under the record line. The box itself ignores touches so
	# the joystick and the camera drag keep the rest of the screen.
	aim_box = Control.new()
	aim_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aim_box.visible = false
	add_child(aim_box)
	_anchor(aim_box, Control.PRESET_TOP_LEFT, 12, 78, 168, 186)
	aim_panel = Panel.new()
	aim_box.add_child(aim_panel)
	_anchor(aim_panel, Control.PRESET_FULL_RECT, 0, 0, 0, 0)
	aim_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.05, 0.12, 0.16, 0.78)
	box.border_color = Color(0.72, 0.88, 0.94, 0.55)
	box.set_border_width_all(1)
	box.set_corner_radius_all(14)
	aim_panel.add_theme_stylebox_override("panel", box)
	_aim_label("方向", Vector2(8, 8))
	yaw_value = _aim_value(Vector2(112, 8))
	yaw_slider = _slider(Vector2(44, 8), -35.0, 35.0, 0.0)
	_aim_label("仰角", Vector2(8, 40))
	elev_value = _aim_value(Vector2(112, 40))
	elev_slider = _slider(Vector2(44, 40), -4.0, 14.0, 0.0)
	_aim_label("力度", Vector2(8, 72))
	power_value = _aim_value(Vector2(108, 72))
	power_slider = _slider(Vector2(44, 72), 62.0, 100.0, 100.0)
	yaw_slider.value_changed.connect(func(_v: float) -> void: _refresh_aim())
	elev_slider.value_changed.connect(func(_v: float) -> void: _refresh_aim())
	power_slider.value_changed.connect(func(_v: float) -> void: _refresh_aim())
	_refresh_aim()


func show_aim(on: bool) -> void:
	if aim_box == null:
		return
	if aim_box.visible == on:
		return
	aim_box.visible = on
	_banner_sig = ""
	print("AIM_PANEL %d" % (1 if on else 0))
	if on and not _aim_rect_noted:
		_aim_rect_noted = true
		var r := aim_box.get_global_rect()
		print("AIM_RECT %.0f %.0f %.0f %.0f" % [r.position.x, r.position.y, r.size.x, r.size.y])


func _refresh_aim() -> void:
	if yaw_value != null and yaw_slider != null:
		yaw_value.text = "%d°" % int(round(yaw_slider.value))
	if elev_value != null and elev_slider != null:
		elev_value.text = "%d°" % int(round(elev_slider.value))
	if power_value != null and power_slider != null:
		power_value.text = "%d%%" % int(round(power_slider.value))


func aim_yaw_deg() -> float:
	return yaw_slider.value if yaw_slider != null else 0.0


func aim_elev_deg() -> float:
	return elev_slider.value if elev_slider != null else 0.0


func aim_power() -> float:
	if power_slider == null:
		return 1.0
	return clampf(power_slider.value / 100.0, 0.62, 1.0)


func _aim_label(text: String, pos: Vector2) -> void:
	var lab := _label(text, pos, 14)
	remove_child(lab)
	aim_box.add_child(lab)
	lab.position = pos
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _aim_value(pos: Vector2) -> Label:
	var lab := _label("0", pos, 14)
	remove_child(lab)
	aim_box.add_child(lab)
	lab.position = pos
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lab.add_theme_color_override("font_color", Color(0.86, 0.96, 1.0))
	return lab


func _slider(pos: Vector2, min_v: float, max_v: float, value: float) -> HSlider:
	var s := HSlider.new()
	s.position = pos
	s.custom_minimum_size = Vector2(64, 18)
	s.size = Vector2(64, 18)
	# Only the track takes the touch. The panel around it does not.
	s.mouse_filter = Control.MOUSE_FILTER_STOP
	s.min_value = min_v
	s.max_value = max_v
	s.step = 1.0
	s.value = value
	var track := StyleBoxFlat.new()
	track.bg_color = Color(1, 1, 1, 0.22)
	track.set_corner_radius_all(4)
	track.content_margin_top = 5
	track.content_margin_bottom = 5
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.78, 0.92, 0.98, 0.95)
	fill.set_corner_radius_all(4)
	fill.content_margin_top = 5
	fill.content_margin_bottom = 5
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)
	aim_box.add_child(s)
	return s


func place_stand(lying: bool) -> void:
	# Lying puts the hat on the right. The stand button moves to the lower left.
	if up_btn == null:
		return
	if lying:
		if up_btn.get_parent() == _right:
			_right.remove_child(up_btn)
			add_child(up_btn)
		_anchor(up_btn, Control.PRESET_BOTTOM_LEFT, 16, -60, 140, -16)
	elif up_btn.get_parent() != _right:
		var parent := up_btn.get_parent()
		if parent != null:
			parent.remove_child(up_btn)
		_right.add_child(up_btn)
		up_btn.layout_mode = 2
		up_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _on_btn(name: String) -> void:
	# Stick motion and a screen tap already hide the pill. A HUD button did not,
	# so the throw stills kept the idle text. Any of these buttons clears it.
	dismiss_hints()
	emit_signal("action", name)


func _label(text: String, pos: Vector2, size: int) -> Label:
	var lab := Label.new()
	lab.text = text
	lab.position = pos
	lab.add_theme_font_size_override("font_size", size)
	lab.add_theme_color_override("font_color", Color(0.95, 0.97, 1))
	lab.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	lab.add_theme_constant_override("shadow_offset_x", 1)
	lab.add_theme_constant_override("shadow_offset_y", 1)
	if _font != null:
		lab.add_theme_font_override("font", _font)
	add_child(lab)
	return lab


func _pin_top_left(lab: Label, x: float, y: float, w: float, h: float) -> void:
	_anchor(lab, Control.PRESET_TOP_LEFT, x, y, x + w, y + h)


func _anchor(node: Control, preset: Control.LayoutPreset, left: float, top: float, right: float, bottom: float) -> void:
	# Godot 4.7 has no LAYOUT_MODE_* constants. 1 is Anchors.
	# Position mode (the default for a control built in code) treats a negative
	# offset as a negative coordinate, which parks the right rail off-screen.
	node.layout_mode = 1
	node.set_anchors_preset(preset, false)
	node.layout_mode = 1
	node.offset_left = left
	node.offset_top = top
	node.offset_right = right
	node.offset_bottom = bottom


func log_layout() -> void:
	_hud_logged = Vector2.ZERO
	_hint_sig = ""
	_fit_chrome()


func refresh_chrome() -> void:
	_hint_sig = ""
	_fit_chrome()


func dismiss_hints() -> void:
	if hint != null:
		hint.visible = false
	if sound_tip != null:
		sound_tip.visible = false
	if hint_pill != null:
		hint_pill.visible = false


func _process(_delta: float) -> void:
	if banner == null:
		return
	if banner.text == _banner_sig:
		return
	_banner_sig = banner.text
	_place_banner(get_viewport_rect().size)


func _reparent_banner() -> void:
	_reparent_banner_line(banner)


func _reparent_banner_line(lab: Label) -> void:
	if lab == null or banner_pill == null:
		return
	if lab.get_parent() != banner_pill:
		var parent := lab.get_parent()
		if parent != null:
			parent.remove_child(lab)
		banner_pill.add_child(lab)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lab.layout_mode = 0
	lab.clip_text = false
	lab.autowrap_mode = TextServer.AUTOWRAP_OFF
	lab.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	lab.add_theme_constant_override("line_spacing", 2)


func _reparent_hint(lab: Label) -> void:
	if lab == null or hint_pill == null:
		return
	if lab.get_parent() == hint_pill:
		return
	var parent := lab.get_parent()
	if parent != null:
		parent.remove_child(lab)
	hint_pill.add_child(lab)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _fit_chrome() -> void:
	# Anchors on a code-built control stay at the raw offset in this export
	# (right rail logged at x=-136, off the left edge). Place from the live
	# viewport so the rail hugs the right edge at 390, 430, and landscape.
	var vp := get_viewport_rect().size
	if vp.x < 50.0:
		return
	if _right != null:
		_right.layout_mode = 0
		_right.position = Vector2(vp.x - 136.0, 16.0)
		_right.size = Vector2(124.0, minf(464.0, maxf(44.0, vp.y - 80.0)))
	if frame_btn != null and frame_btn.get_parent() == self:
		frame_btn.layout_mode = 0
		frame_btn.position = Vector2(vp.x - 136.0, vp.y - 52.0)
		frame_btn.size = Vector2(124.0, 36.0)
	_place_hint_pill(vp)
	_place_banner(vp)
	if up_btn != null and up_btn.get_parent() == self:
		up_btn.layout_mode = 0
		up_btn.position = Vector2(16.0, vp.y - 60.0)
		up_btn.size = Vector2(124.0, 44.0)
	_log_hud()


func _place_hint_pill(vp: Vector2) -> void:
	# A short pill centered above the joystick and 帧时间. The old slot was the
	# narrow gap between them, which wrapped one line into four and cut the
	# mute sentence off mid-character.
	if hint_pill == null:
		return
	var show_sound := sound_tip != null and sound_tip.visible
	var show_hint := hint != null and hint.visible
	if not show_sound and not show_hint:
		hint_pill.visible = false
		return
	hint_pill.visible = true
	var max_inner := maxf(96.0, vp.x - 52.0)
	var font_size := 13
	var sound_size := 12
	var widest := 48.0
	if _font != null:
		while font_size >= 11:
			widest = 48.0
			sound_size = mini(12, font_size)
			if show_sound:
				widest = maxf(widest, _line_width(sound_tip.text, sound_size))
			if show_hint:
				for part in hint.text.split("\n"):
					if part != "":
						widest = maxf(widest, _line_width(part, font_size))
			if widest <= max_inner:
				break
			font_size -= 1
	var inner := minf(widest, max_inner)
	var clip := 0
	if widest > inner + 1.0:
		clip = 1
	var line_h := float(font_size) + 5.0
	var sound_h := float(sound_size) + 4.0
	var hint_lines := 0
	if show_hint:
		for part in hint.text.split("\n"):
			if part != "":
				hint_lines += 1
	var gap := 3.0 if show_sound and show_hint else 0.0
	var block := (sound_h if show_sound else 0.0) + line_h * float(maxi(hint_lines, 0)) + gap
	var pad_x := 14.0
	var pad_y := 8.0
	var pill_w := inner + pad_x * 2.0
	var pill_h := block + pad_y * 2.0
	var stick_top := vp.y - 90.0 - 70.0
	var y := stick_top - 8.0 - pill_h
	y = clampf(y, 8.0, maxf(8.0, vp.y - pill_h - 8.0))
	hint_pill.layout_mode = 0
	hint_pill.position = Vector2(maxf(8.0, (vp.x - pill_w) * 0.5), y)
	hint_pill.size = Vector2(pill_w, pill_h)
	var cursor := pad_y
	if show_sound:
		_seat_hint_line(sound_tip, pad_x, cursor, inner, sound_h, sound_size)
		cursor += sound_h + gap
	if show_hint:
		_seat_hint_line(hint, pad_x, cursor, inner, maxf(pill_h - pad_y - cursor, line_h), font_size)
	var sig := "%d|%d|%d|%d|%d" % [int(vp.x), int(vp.y), font_size, int(show_sound), clip]
	if sig != _hint_sig:
		_hint_sig = sig
		print("HINT_FIT vp=%.0f %.0f font=%d pill=%.0f %.0f at=%.0f %.0f need=%.0f inner=%.0f clip=%d" % [
			vp.x, vp.y, font_size, pill_w, pill_h, hint_pill.position.x, hint_pill.position.y, widest, inner, clip,
		])


func _line_width(text: String, font_size: int) -> float:
	if _font == null:
		return float(text.length()) * float(font_size)
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if _font is FontFile:
		for fb in (_font as FontFile).fallbacks:
			if fb is Font:
				w = maxf(w, (fb as Font).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	return w


func _seat_hint_line(lab: Label, x: float, y: float, w: float, h: float, font_size: int) -> void:
	lab.layout_mode = 0
	lab.position = Vector2(x, y)
	lab.size = Vector2(w, h)
	lab.clip_text = false
	lab.autowrap_mode = TextServer.AUTOWRAP_OFF
	lab.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.add_theme_font_size_override("font_size", font_size)


func _place_banner(vp: Vector2) -> void:
	# Upper sky only. Stepping past the debug panel lands the pill on the boy's hat.
	if banner_pill == null or banner == null or banner_body == null or banner_gold == null:
		return
	if banner.text == "":
		banner_pill.visible = false
		banner_body.visible = false
		banner_gold.visible = false
		_banner_sig = ""
		return
	if vp.x < 50.0:
		return
	var body := PackedStringArray()
	var gold := ""
	for part in banner.text.split("\n", false):
		var line := part.strip_edges()
		if line == "":
			continue
		if line == "新纪录!":
			gold = line
		else:
			body.append(line)
	if body.is_empty() and gold == "":
		banner_pill.visible = false
		return
	banner_pill.visible = true
	banner.visible = false
	# Right of the aim panel, left of the rail, under the record line.
	# The record control is 280 px wide, so a search that treats it as a wall
	# finds no slot and the old fallback sat the pill on the sliders.
	var slot_left := 8.0
	if aim_box != null and aim_box.visible:
		slot_left = aim_box.get_global_rect().end.x + 4.0
	var slot_right := vp.x - 136.0 - 4.0
	var font_size := 16
	var pad_x := 12.0
	# Single-line phase pills (蓄力 / 出手 / 水漂中) sit in a compact capsule.
	# The three-line result keeps the taller pad so 新纪录! stays inside.
	var phase_only := body.size() == 1 and gold == ""
	var pad_y := 6.0 if phase_only else 12.0
	var inner := 48.0
	var text_h := 20.0
	var pill_w := 76.0
	var pill_h := 36.0
	var y := 66.0 if phase_only else 68.0
	while font_size >= 12:
		var block := _banner_block(body, gold, font_size)
		inner = block.x
		text_h = _line_box(font_size) if phase_only else block.y
		pill_w = inner + pad_x * 2.0
		pill_h = text_h + pad_y * 2.0
		if phase_only:
			pill_h = clampf(pill_h, 34.0, 38.0)
		if pill_w <= slot_right - slot_left and y + pill_h <= 186.0:
			break
		font_size -= 1
	if font_size < 12:
		font_size = 12
		var block2 := _banner_block(body, gold, font_size)
		inner = block2.x
		text_h = _line_box(font_size) if phase_only else block2.y
		pill_w = inner + pad_x * 2.0
		pill_h = text_h + pad_y * 2.0
		if phase_only:
			pill_h = clampf(pill_h, 34.0, 38.0)
	# Center in the open sky between the aim panel and the right rail.
	var gap := slot_right - slot_left
	var x := slot_left + maxf(0.0, (gap - pill_w) * 0.5)
	x = clampf(x, 8.0, maxf(8.0, vp.x - pill_w - 8.0))
	var banner_box := banner_pill.get_theme_stylebox("panel") as StyleBoxFlat
	if banner_box != null:
		if phase_only:
			banner_box.bg_color = Color(0.05, 0.11, 0.18, 0.46)
			banner_box.set_corner_radius_all(int(round(pill_h * 0.5)))
		else:
			banner_box.bg_color = Color(0.04, 0.08, 0.14, 0.82)
			banner_box.border_color = Color(0.86, 0.94, 0.98, 0.72)
			banner_box.set_corner_radius_all(14)
	banner_pill.layout_mode = 0
	banner_pill.position = Vector2(x, y)
	banner_pill.size = Vector2(pill_w, pill_h)
	var step := _line_box(font_size) + 2.0
	var body_h := step * float(body.size()) - (2.0 if body.size() > 0 else 0.0)
	var body_y := pad_y
	var body_box := maxf(body_h, step)
	if phase_only:
		body_y = 0.0
		body_box = pill_h
	_seat_banner_line(banner_body, "\n".join(body), pad_x, body_y, inner, body_box, font_size, body.size() > 0)
	if phase_only:
		banner_body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var gold_y := pad_y + (body_h + 2.0 if body.size() > 0 else 0.0)
	_seat_banner_line(banner_gold, gold, pad_x, gold_y, inner, step, font_size, gold != "")
	_banner_sig = banner.text
	print("BANNER_RECT %.0f %.0f %.0f %.0f pad=%.0f %.0f lines=%d %s" % [x, y, pill_w, pill_h, pad_x, pad_y, body.size() + (1 if gold != "" else 0), banner.text.replace("\n", " / ")])


func _banner_block(body: PackedStringArray, gold: String, font_size: int) -> Vector2:
	var inner := 0.0
	for line in body:
		inner = maxf(inner, _line_width(line, font_size))
	if gold != "":
		inner = maxf(inner, _line_width(gold, font_size))
	var n := body.size() + (1 if gold != "" else 0)
	var step := _line_box(font_size) + 2.0
	var text_h := step * float(maxi(n, 1)) - 2.0
	# A few pixels under the measured em box, so a CJK descent stays inside the pad.
	text_h += 4.0
	return Vector2(maxf(inner, 36.0), text_h)


func _line_box(font_size: int) -> float:
	var h := float(font_size) + 8.0
	var fonts: Array[Font] = []
	if _font != null:
		fonts.append(_font)
		if _font is FontFile:
			for fb in (_font as FontFile).fallbacks:
				if fb is Font:
					fonts.append(fb)
	for f in fonts:
		h = maxf(h, f.get_height(font_size))
		h = maxf(h, f.get_string_size("新纪录!", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).y)
	return h


func _seat_banner_line(lab: Label, text: String, x: float, y: float, w: float, h: float, font_size: int, show: bool) -> void:
	lab.visible = show
	lab.text = text
	lab.layout_mode = 0
	lab.position = Vector2(x, y)
	lab.size = Vector2(w, h)
	lab.clip_text = false
	lab.autowrap_mode = TextServer.AUTOWRAP_OFF
	lab.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	lab.add_theme_font_size_override("font_size", font_size)
	lab.add_theme_constant_override("line_spacing", 2)


func _banner_blockers(vp: Vector2) -> Array[Rect2]:
	var blockers: Array[Rect2] = []
	if aim_box != null and aim_box.visible:
		blockers.append(aim_box.get_global_rect().grow(4.0))
	if title != null:
		blockers.append(title.get_global_rect().grow(2.0))
	if record != null:
		blockers.append(record.get_global_rect().grow(2.0))
	blockers.append(Rect2(vp.x - 138.0, 0.0, 160.0, vp.y))
	var layer := get_parent()
	if layer != null:
		for child in layer.get_children():
			if child is DebugHud and (child as DebugHud).visible:
				blockers.append(Rect2(4.0, 188.0, vp.x - 150.0, 160.0))
				break
	return blockers


func _banner_gap(y: float, h: float, w: float, center: float, blockers: Array[Rect2], rail_left: float) -> Vector2:
	var intervals: Array[Vector2] = [Vector2(8.0, maxf(8.0, rail_left))]
	var band := Rect2(8.0, y, maxf(1.0, rail_left - 8.0), h)
	for block in blockers:
		if not band.intersects(block):
			continue
		var next: Array[Vector2] = []
		var c := block.position.x - 2.0
		var d := block.end.x + 2.0
		for iv in intervals:
			if d <= iv.x or c >= iv.y:
				next.append(iv)
				continue
			if c > iv.x + 1.0:
				next.append(Vector2(iv.x, minf(iv.y, c)))
			if d < iv.y - 1.0:
				next.append(Vector2(maxf(iv.x, d), iv.y))
		intervals = next
	var best := Vector2(-1, -1)
	var best_score := 100000.0
	for iv in intervals:
		if iv.y - iv.x < w + 2.0:
			continue
		var left := clampf(center - w * 0.5, iv.x, iv.y - w)
		var score := absf(left + w * 0.5 - center)
		if score < best_score:
			best_score = score
			best = Vector2(left, y)
	return best


func _banner_hits(rect: Rect2, blockers: Array[Rect2]) -> bool:
	for block in blockers:
		if rect.intersects(block):
			return true
	return false


func _log_hud() -> void:
	var vp := get_viewport_rect().size
	if vp.x < 50.0 or vp.distance_to(_hud_logged) < 1.0:
		return
	_hud_logged = vp
	print("HUD_VP %.0f %.0f" % [vp.x, vp.y])
	if _right != null:
		for child in _right.get_children():
			if child is Button and (child as Button).visible:
				var r := (child as Button).get_global_rect()
				print("HUD_BTN %s %.0f %.0f %.0f %.0f" % [(child as Button).text, r.position.x, r.position.y, r.size.x, r.size.y])
	if frame_btn != null and frame_btn.visible:
		var fr := frame_btn.get_global_rect()
		print("HUD_BTN %s %.0f %.0f %.0f %.0f" % [frame_btn.text, fr.position.x, fr.position.y, fr.size.x, fr.size.y])
	if aim_box != null and aim_box.visible:
		var ar := aim_box.get_global_rect()
		print("AIM_RECT %.0f %.0f %.0f %.0f" % [ar.position.x, ar.position.y, ar.size.x, ar.size.y])


func _rail_button(text: String) -> Button:
	var b := _button(text, Vector2.ZERO)
	remove_child(b)
	_right.add_child(b)
	b.custom_minimum_size = Vector2(124, 44)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


func _button(text: String, pos: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.custom_minimum_size = Vector2(124, 44)
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", Color(0.12, 0.28, 0.42))
	# Slate on an opaque frost. 0.10/0.20/0.30 against 0.78/0.84/0.88 is about 7:1,
	# so a disabled 打水漂 cannot wash out to white-on-white over the sky.
	b.add_theme_color_override("font_disabled_color", Color(0.10, 0.20, 0.30, 1.0))
	b.add_theme_color_override("font_hover_color", Color(0.08, 0.22, 0.34))
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.86, 0.94, 0.98, 0.92)
	box.border_color = Color(0.35, 0.62, 0.82)
	box.set_border_width_all(2)
	box.set_corner_radius_all(16)
	box.content_margin_left = 8
	box.content_margin_right = 8
	b.add_theme_stylebox_override("normal", box)
	var hover := box.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.95, 0.98, 1.0)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	var off := box.duplicate() as StyleBoxFlat
	off.bg_color = Color(0.78, 0.84, 0.88, 1.0)
	off.border_color = Color(0.28, 0.42, 0.52, 1.0)
	b.add_theme_stylebox_override("disabled", off)
	if _font != null:
		b.add_theme_font_override("font", _font)
	add_child(b)
	return b
