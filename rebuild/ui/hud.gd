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
var yaw_slider: HSlider
var elev_slider: HSlider
var power_slider: HSlider
var _font: Font


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = _with_cjk(load("res://assets/ui.otf") as Font)
	title = _label("海岛打水漂", Vector2(16, 12), 22)
	var frame_btn := _button("帧时间", Vector2(250, 620))
	frame_btn.custom_minimum_size = Vector2(124, 36)
	frame_btn.pressed.connect(_on_btn.bind("帧时间"))
	record = _label("最高纪录：弹跳 0 次 · 最远 0.0 米", Vector2(16, 40), 14)
	hint = _label("左下摇杆走路，推到底就跑 · 拖屏幕转视角\n打水漂要去码头尽头", Vector2(16, 760), 15)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -78
	hint.offset_bottom = -16
	hint.offset_left = 12
	hint.offset_right = -12
	var names := ["观景", "固定视角", "声音：开", "夜晚"]
	for i in names.size():
		var b := _button(names[i], Vector2(250, 16 + i * 52))
		if names[i] == "夜晚":
			night_btn = b
		elif names[i].begins_with("声音"):
			sound_btn = b
		b.pressed.connect(_on_btn.bind(names[i]))
	throw_btn = _button("打水漂", Vector2(250, 236))
	throw_btn.visible = false
	throw_btn.pressed.connect(_on_btn.bind("打水漂"))
	pose_btn = _button("半蹲", Vector2(250, 288))
	pose_btn.visible = false
	pose_btn.pressed.connect(_on_btn.bind("半蹲"))
	sit_btn = _button("坐下", Vector2(250, 340))
	sit_btn.visible = false
	sit_btn.pressed.connect(_on_btn.bind("坐下"))
	lie_btn = _button("躺下", Vector2(250, 392))
	lie_btn.visible = false
	lie_btn.pressed.connect(_on_btn.bind("躺下"))
	up_btn = _button("起来", Vector2(250, 444))
	up_btn.visible = false
	up_btn.pressed.connect(_on_btn.bind("起来"))
	# Below the debug panel and its copy button. The right-hand buttons start at x=250.
	banner = _label("", Vector2(16, 274), 18)
	sound_tip = _label("若无声，请关闭侧面静音开关", Vector2(16, 92), 13)
	sound_tip.visible = false
	banner.size = Vector2(210, 28)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_aim_panel()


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
	# Lower-left, above the stick. The stick's capture circle tops out about
	# 196 px from the bottom; this panel ends 178 px up so a full run still lands.
	aim_box = Control.new()
	aim_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	aim_box.offset_left = 8.0
	aim_box.offset_right = 156.0
	aim_box.offset_top = -292.0
	aim_box.offset_bottom = -178.0
	aim_box.custom_minimum_size = Vector2(148, 114)
	aim_box.mouse_filter = Control.MOUSE_FILTER_STOP
	aim_box.visible = false
	add_child(aim_box)
	var panel := Panel.new()
	panel.position = Vector2(0, 0)
	panel.size = Vector2(148, 114)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.05, 0.1, 0.14, 0.72)
	box.set_corner_radius_all(12)
	box.set_content_margin_all(6)
	panel.add_theme_stylebox_override("panel", box)
	aim_box.add_child(panel)
	_aim_label("方向", Vector2(8, 2))
	yaw_slider = _slider(Vector2(6, 18), -35.0, 35.0, 0.0)
	_aim_label("仰角", Vector2(8, 38))
	elev_slider = _slider(Vector2(6, 54), -4.0, 14.0, 0.0)
	_aim_label("力度", Vector2(8, 74))
	power_slider = _slider(Vector2(6, 90), 62.0, 100.0, 100.0)


func show_aim(on: bool) -> void:
	if aim_box == null or aim_box.visible == on:
		return
	aim_box.visible = on
	print("AIM_PANEL %d" % (1 if on else 0))


func aim_yaw_deg() -> float:
	return yaw_slider.value if yaw_slider != null else 0.0


func aim_elev_deg() -> float:
	return elev_slider.value if elev_slider != null else 0.0


func aim_power() -> float:
	if power_slider == null:
		return 1.0
	return clampf(power_slider.value / 100.0, 0.62, 1.0)


func _aim_label(text: String, pos: Vector2) -> void:
	var lab := _label(text, pos, 13)
	remove_child(lab)
	aim_box.add_child(lab)
	lab.position = pos


func _slider(pos: Vector2, min_v: float, max_v: float, value: float) -> HSlider:
	var s := HSlider.new()
	s.position = pos
	s.custom_minimum_size = Vector2(136, 18)
	s.size = Vector2(136, 18)
	s.min_value = min_v
	s.max_value = max_v
	s.step = 1.0
	s.value = value
	aim_box.add_child(s)
	return s


func place_stand(lying: bool) -> void:
	# Lying puts the hat on the right. The stand button stays off the face.
	if lying:
		up_btn.position = Vector2(16, 620)
	else:
		up_btn.position = Vector2(250, 444)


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
