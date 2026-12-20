class_name StealthHUD
extends CanvasLayer
## 凌晨潜入 HUD：底部噪音条（0–100，80% 阈值刻度）+ 右侧警觉条（2–5 格）+ 提示 toast

var _root: Control
var _noise_fill: ColorRect
var _noise_title: Label
var _noise_val: Label
var _alert_title: Label
var _alert_segs: Array = []
var _toast_label: Label
var _toast_t := 0.0
var _max_segs := 4
var _active := false
var _tutorial := false
var _noise := 0.0
var _filled := 0


func _ready() -> void:
	layer = 27
	visible = false
	if not Loc.locale_changed.is_connected(_on_locale_changed):
		Loc.locale_changed.connect(_on_locale_changed)
	_root = Control.new()
	_root.name = "StealthRoot"
	_root.position = Vector2.ZERO
	_root.size = Vector2(1280, 720)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# 底部噪音条
	var panel := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.045, 0.085, 0.82)
	sb.border_color = Color(0.55, 0.68, 0.92, 0.85)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(350, 622)
	panel.size = Vector2(580, 74)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(panel)
	_noise_title = _mk_label(panel, Vector2(18, 10), 22, Color(1.0, 0.92, 0.7), HORIZONTAL_ALIGNMENT_LEFT)
	_noise_title.size = Vector2(100, 28)
	_noise_title.text = Loc.t("stealth.noise")
	var bg := ColorRect.new()
	bg.color = Color(0.12, 0.14, 0.2, 0.95)
	bg.position = Vector2(112, 20)
	bg.size = Vector2(360, 24)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(bg)
	_noise_fill = ColorRect.new()
	_noise_fill.color = Color(0.36, 0.82, 0.5, 1.0)
	_noise_fill.position = Vector2(2, 2)
	_noise_fill.size = Vector2(0, 20)
	_noise_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(_noise_fill)
	# 80% 阈值刻度
	var tick := ColorRect.new()
	tick.color = Color(1.0, 0.85, 0.4, 0.9)
	tick.position = Vector2(112 + 360 * 0.8, 12)
	tick.size = Vector2(3, 40)
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(tick)
	_noise_val = _mk_label(panel, Vector2(484, 16), 20, Color(0.92, 0.96, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
	_noise_val.size = Vector2(78, 28)
	_noise_val.text = "0%"

	# 右侧警觉条
	_alert_title = _mk_label(_root, Vector2(1160, 168), 22, Color(1.0, 0.86, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
	_alert_title.size = Vector2(96, 28)
	_alert_title.text = Loc.t("stealth.alert")

	_toast_label = _mk_label(_root, Vector2(240, 548), 30, Color(1.0, 0.9, 0.55), HORIZONTAL_ALIGNMENT_CENTER)
	_toast_label.size = Vector2(800, 44)
	_toast_label.modulate = Color(1, 1, 1, 0)
	_toast_label.text = ""


func _mk_label(parent: Control, pos: Vector2, fsize: int, color: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.position = pos
	l.horizontal_alignment = align
	l.add_theme_font_override("font", Loc.font())
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func open(max_segments: int, tutorial: bool) -> void:
	_max_segs = clampi(max_segments, 2, 5)
	_tutorial = tutorial
	_noise = 0.0
	_filled = 0
	_active = true
	visible = true
	# 重建警觉条格子（竖直排列，右侧居中）
	for s in _alert_segs:
		if s != null and is_instance_valid(s):
			s.queue_free()
	_alert_segs.clear()
	var seg_h := 42.0
	var gap := 8.0
	var total := _max_segs * seg_h + (_max_segs - 1) * gap
	var y0 := 360.0 - total * 0.5 + 40.0
	for i in _max_segs:
		var seg := ColorRect.new()
		seg.position = Vector2(1214, y0 + i * (seg_h + gap))
		seg.size = Vector2(30, seg_h)
		seg.color = Color(0.14, 0.16, 0.22, 0.92)
		seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(seg)
		_alert_segs.append(seg)
	_alert_title.text = Loc.t("stealth.alert")
	_noise_title.text = Loc.t("stealth.noise")
	_refresh()


func close() -> void:
	_active = false
	visible = false


func set_values(noise: float, filled: int) -> void:
	_noise = clampf(noise, 0.0, 100.0)
	_filled = filled
	_refresh()


func _refresh() -> void:
	if _noise_fill == null:
		return
	_noise_fill.size.x = 356.0 * _noise / 100.0
	if _noise >= 80.0:
		_noise_fill.color = Color(0.95, 0.32, 0.26, 1.0)
	elif _noise >= 50.0:
		_noise_fill.color = Color(0.95, 0.75, 0.3, 1.0)
	else:
		_noise_fill.color = Color(0.36, 0.82, 0.5, 1.0)
	if _noise_val != null:
		_noise_val.text = "%d%%" % int(round(_noise))
	for i in _alert_segs.size():
		var seg: ColorRect = _alert_segs[i]
		if seg != null and is_instance_valid(seg):
			seg.color = Color(1.0, 0.42, 0.3, 1.0) if i < _filled else Color(0.14, 0.16, 0.22, 0.92)


func toast(text: String, color := Color(1.0, 0.9, 0.55)) -> void:
	_toast_label.text = text
	_toast_label.add_theme_color_override("font_color", color)
	_toast_label.modulate = Color(1, 1, 1, 1)
	_toast_t = 1.6


func _process(delta: float) -> void:
	if not _active:
		return
	if _toast_t > 0.0:
		_toast_t -= delta
		_toast_label.modulate.a = clampf(_toast_t / 0.5, 0.0, 1.0)


func _on_locale_changed(_loc: String) -> void:
	_noise_title.text = Loc.t("stealth.noise")
	_alert_title.text = Loc.t("stealth.alert")
	for l in [_noise_title, _noise_val, _alert_title, _toast_label]:
		if l != null:
			l.add_theme_font_override("font", Loc.font())
