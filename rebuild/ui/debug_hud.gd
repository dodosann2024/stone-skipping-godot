class_name DebugHud
extends Control

var on := false
var log_pace := false
var walk_ms: Array[float] = []
var all_ms: Array[float] = []
var label: Label
var panel: Panel
var copy_btn: Button
var _font: Font
var _log_n := 0
var _p95 := 0.0
var _p95_at := -20
var _peak_phys := 0.0
var _peak_proc := 0.0


func _ready() -> void:
	on = OS.get_environment("R42_DEBUG") == "1"
	var args := OS.get_cmdline_user_args()
	for a in args:
		if str(a).contains("debug=1"):
			on = true
	visible = on
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = _with_cjk(load("res://assets/ui.otf") as Font)
	panel = Panel.new()
	# Under the title and the one-line sound hint. The right-hand buttons stay clear.
	# Below the aim sliders (y 78–186) so the two panels do not stack.
	panel.position = Vector2(8, 198)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.05, 0.08, 0.1, 0.78)
	box.set_corner_radius_all(8)
	box.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", box)
	add_child(panel)
	label = Label.new()
	label.position = Vector2(8, 6)
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color(0.92, 1.0, 0.94))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	if _font != null:
		label.add_theme_font_override("font", _font)
	panel.add_child(label)
	copy_btn = Button.new()
	copy_btn.text = "复制数据"
	copy_btn.position = Vector2(12, 300)
	copy_btn.custom_minimum_size = Vector2(96, 36)
	copy_btn.visible = on
	if _font != null:
		copy_btn.add_theme_font_override("font", _font)
	copy_btn.pressed.connect(_copy)
	add_child(copy_btn)


func note(delta: float, walking: bool) -> void:
	if not on:
		return
	var ms := delta * 1000.0
	all_ms.append(ms)
	if all_ms.size() > 360:
		all_ms.pop_front()
	if walking:
		walk_ms.append(ms)
		if walk_ms.size() > 1800:
			walk_ms.pop_front()
	var vp := get_viewport().get_viewport_rid()
	var vis_dc := RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	var vis_pr := RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
	var sh_dc := RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	var sh_pr := RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
	var proc := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var phys := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var p95 := _pct(0.95)
	var peak := 0.0
	for sample in all_ms:
		peak = maxf(peak, sample)
	label.text = "v63\n帧 %.1f ms  最高 %.0f\nwalk p95 %.1f ms  n=%d\n图元 %d  绘制 %d+%d" % [ms, peak, p95, walk_ms.size(), vis_pr, vis_dc, sh_dc]
	var text_size := label.get_minimum_size()
	panel.size = text_size + Vector2(16, 14)
	_peak_phys = maxf(_peak_phys, phys)
	_peak_proc = maxf(_peak_proc, proc)
	if phys > 8.0 or proc > 420.0:
		print("SPIKE frame_ms=%.2f proc_ms=%.2f phys_ms=%.2f" % [ms, proc, phys])
	_log_n += 1
	if _log_n == 2 or _log_n == 8 or _log_n % 45 == 0:
		var p50 := _sorted_pct(all_ms, 0.50)
		var ap95 := _sorted_pct(all_ms, 0.95)
		print("PROFILE frame_ms=%.2f p50=%.2f p95=%.2f max=%.2f proc_ms=%.2f phys_ms=%.2f peak_proc=%.2f peak_phys=%.2f vis_dc=%d vis_prim=%d sh_dc=%d sh_prim=%d" % [ms, p50, ap95, peak, proc, phys, _peak_proc, _peak_phys, vis_dc, vis_pr, sh_dc, sh_pr])
		_peak_phys = 0.0
		_peak_proc = 0.0
	if log_pace and walking:
		print("PACE %.2f" % ms)


func _sorted_pct(samples: Array[float], q: float) -> float:
	if samples.is_empty():
		return 0.0
	var s: Array[float] = samples.duplicate()
	s.sort()
	var i := clampi(int(float(s.size() - 1) * q), 0, s.size() - 1)
	return float(s[i])


func _pct(q: float) -> float:
	if walk_ms.is_empty():
		return 0.0
	if walk_ms.size() - _p95_at < 12:
		return _p95
	var s: Array[float] = walk_ms.duplicate()
	s.sort()
	var i := clampi(int(float(s.size() - 1) * q), 0, s.size() - 1)
	_p95 = float(s[i])
	_p95_at = walk_ms.size()
	return _p95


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


func _copy() -> void:
	DisplayServer.clipboard_set(label.text)
