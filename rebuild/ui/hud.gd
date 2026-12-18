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
var sound_tip: Label
var aim_box: Control
var aim_panel: Panel
var frame_btn: Button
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


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = _with_cjk(load("res://assets/ui.otf") as Font)
	title = _label("海岛打水漂", Vector2(16, 12), 22)
	_pin_top_left(title, 16, 12, 200, 32)
	record = _label("最高纪录：弹跳 0 次 · 最远 0.0 米", Vector2(16, 40), 14)
	_pin_top_left(record, 16, 40, 280, 22)
	hint = _label("左下摇杆走路，推到底就跑 · 拖屏幕转视角\n打水漂要去码头尽头", Vector2(16, 760), 13)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.clip_text = true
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
	banner = _label("", Vector2(16, 274), 18)
	_pin_top_left(banner, 16, 196, 210, 28)
	sound_tip = _label("若无声，请关闭侧面静音开关", Vector2(16, 92), 12)
	sound_tip.visible = false
	sound_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sound_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sound_tip.clip_text = true
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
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
	_fit_chrome()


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
	# Gap between the joystick (circle ends near x=124) and 帧时间 (x = vp.x - 136).
	# Tall enough for the full lines. They fade once he walks, so the deck stays clear.
	var hint_left := 138.0
	var hint_right := 144.0
	var hint_w := maxf(96.0, vp.x - hint_left - hint_right)
	if sound_tip != null:
		sound_tip.layout_mode = 0
		sound_tip.add_theme_font_size_override("font_size", 11)
		sound_tip.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		sound_tip.position = Vector2(hint_left, vp.y - 132.0)
		sound_tip.size = Vector2(hint_w, 36.0)
	if hint != null:
		hint.layout_mode = 0
		hint.add_theme_font_size_override("font_size", 11)
		hint.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		hint.position = Vector2(hint_left, vp.y - 94.0)
		hint.size = Vector2(hint_w, 78.0)
	if up_btn != null and up_btn.get_parent() == self:
		up_btn.layout_mode = 0
		up_btn.position = Vector2(16.0, vp.y - 60.0)
		up_btn.size = Vector2(124.0, 44.0)
	_log_hud()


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
	if _font != null:
		b.add_theme_font_override("font", _font)
	add_child(b)
	return b
