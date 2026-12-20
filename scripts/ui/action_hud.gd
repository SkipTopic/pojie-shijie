class_name ActionHUD
extends CanvasLayer
## 实时动作战斗 HUD（镜中世界教学战）：
##  - 左上：林昼 HP 条 + 剩余镜屑数量
##  - 顶部居中：教学提示条
##  - 右下：两个圆形按钮「挥刀」「震刀」（手机触屏；桌面也可用鼠标点，键盘 J/空格=挥刀，K/Shift=震刀）
##  - 受击红屏闪、提示 toast

signal attack_pressed
signal parry_pressed

const FONT_PATH := "res://assets/fonts/fusion-pixel-12px-zh_hans.woff2"

var _font: Font
var _root: Control
var _hp_fill: ColorRect
var _hp_label: Label
var _enemy_label: Label
var _prompt_panel: Panel
var _prompt_label: Label
var _toast_label: Label
var _hit_flash: ColorRect
var _btn_attack: Button
var _btn_parry: Button
var _btn_attack_rect := Rect2()
var _btn_parry_rect := Rect2()
var _active := false
var _t := 0.0
var _toast_t := 0.0
var _hp_ratio := 1.0
var _enemy_count := 0
var _name_label: Label


func _ready() -> void:
	layer = 26
	_font = Loc.font()
	visible = false
	if not Loc.locale_changed.is_connected(_on_locale_changed):
		Loc.locale_changed.connect(_on_locale_changed)
	_root = Control.new()
	_root.name = "ActionHudRoot"
	_root.position = Vector2.ZERO
	_root.size = Vector2(1280, 720)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# 受击红屏
	_hit_flash = ColorRect.new()
	_hit_flash.color = Color(1.0, 0.15, 0.1, 1.0)
	_hit_flash.modulate = Color(1, 1, 1, 0)
	_hit_flash.position = Vector2.ZERO
	_hit_flash.size = Vector2(1280, 720)
	_hit_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hit_flash)

	# 左上：HP 面板
	var panel := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.045, 0.085, 0.78)
	sb.border_color = Color(0.55, 0.68, 0.92, 0.8)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(24, 58)
	panel.size = Vector2(360, 86)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(panel)

	var nm := _mk_label(panel, Vector2(16, 8), 22, Color(1.0, 0.92, 0.7), HORIZONTAL_ALIGNMENT_LEFT)
	_name_label = nm
	nm.text = Loc.char_name("lin_zhou")
	nm.size = Vector2(120, 28)
	_hp_label = _mk_label(panel, Vector2(140, 8), 20, Color(0.92, 0.96, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
	_hp_label.size = Vector2(204, 28)
	_hp_label.text = Loc.tf("combat.hp", {"hp": 100, "max": 100})

	var hp_bg := ColorRect.new()
	hp_bg.color = Color(0.12, 0.14, 0.2, 0.95)
	hp_bg.position = Vector2(16, 42)
	hp_bg.size = Vector2(328, 20)
	hp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(hp_bg)
	_hp_fill = ColorRect.new()
	_hp_fill.color = Color(0.36, 0.82, 0.5, 1.0)
	_hp_fill.position = Vector2(2, 2)
	_hp_fill.size = Vector2(324, 16)
	_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bg.add_child(_hp_fill)

	_enemy_label = _mk_label(panel, Vector2(16, 64), 18, Color(0.8, 0.9, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
	_enemy_label.size = Vector2(328, 22)
	_enemy_label.text = Loc.tf("combat.enemy_left", {"n": 0})

	# 顶部提示条
	_prompt_panel = Panel.new()
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.06, 0.05, 0.02, 0.86)
	psb.border_color = Color(1.0, 0.84, 0.4, 0.95)
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(8)
	_prompt_panel.add_theme_stylebox_override("panel", psb)
	_prompt_panel.position = Vector2(240, 88)
	_prompt_panel.size = Vector2(800, 52)
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.visible = false
	_root.add_child(_prompt_panel)
	_prompt_label = _mk_label(_prompt_panel, Vector2(12, 8), 24, Color(1.0, 0.93, 0.66), HORIZONTAL_ALIGNMENT_CENTER)
	_prompt_label.size = Vector2(776, 36)
	_prompt_label.text = ""

	# toast（震刀成功 / 命中提示）
	_toast_label = _mk_label(_root, Vector2(340, 150), 34, Color(1.0, 0.88, 0.45), HORIZONTAL_ALIGNMENT_CENTER)
	_toast_label.size = Vector2(600, 48)
	_toast_label.modulate = Color(1, 1, 1, 0)
	_toast_label.text = ""

	# 右下：挥刀 / 震刀
	_btn_attack = _make_round_btn(Loc.t("combat.attack"), Vector2(1280 - 40 - 164, 720 - 40 - 164), 164, 36, Color(0.86, 0.3, 0.22, 0.92), Color(1.0, 0.72, 0.5, 0.98))
	_btn_attack.pressed.connect(func() -> void: attack_pressed.emit())
	_root.add_child(_btn_attack)
	_btn_parry = _make_round_btn(Loc.t("combat.parry"), Vector2(1280 - 40 - 164 - 28 - 120, 720 - 40 - 120 - 14), 120, 28, Color(0.16, 0.42, 0.62, 0.92), Color(0.55, 0.86, 1.0, 0.98))
	_btn_parry.pressed.connect(func() -> void: parry_pressed.emit())
	_root.add_child(_btn_parry)


func _mk_label(parent: Control, pos: Vector2, fsize: int, color: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.position = pos
	l.horizontal_alignment = align
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _make_round_btn(text: String, pos: Vector2, sz: int, fsize: int, bg: Color, border: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = Vector2(sz, sz)
	b.custom_minimum_size = Vector2(sz, sz)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", _font)
	b.add_theme_font_size_override("font_size", fsize)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(sz / 2)
	b.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate()
	sbh.bg_color = bg.lightened(0.18)
	b.add_theme_stylebox_override("hover", sbh)
	b.add_theme_stylebox_override("pressed", sbh)
	b.add_theme_stylebox_override("focus", sbh)
	b.add_theme_color_override("font_color", Color(1, 1, 1))
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	b.add_theme_constant_override("outline_size", 8)
	return b


func set_active(on: bool) -> void:
	_active = on
	visible = on
	if not on:
		_prompt_panel.visible = false


func set_hp(hp: int, max_hp: int) -> void:
	_hp_ratio = clampf(float(hp) / float(max_hp), 0.0, 1.0)
	_hp_fill.size.x = 324.0 * _hp_ratio
	if _hp_ratio > 0.5:
		_hp_fill.color = Color(0.36, 0.82, 0.5, 1.0)
	elif _hp_ratio > 0.25:
		_hp_fill.color = Color(0.95, 0.75, 0.3, 1.0)
	else:
		_hp_fill.color = Color(0.92, 0.32, 0.28, 1.0)
	_hp_label.text = "HP %d / %d" % [maxi(hp, 0), max_hp]


func set_enemy_count(n: int) -> void:
	_enemy_count = n
	_enemy_label.text = Loc.tf("combat.enemy_left", {"n": n})


## 语言切换：刷新字体与按钮文字（HUD 常驻）
func _on_locale_changed(_loc: String) -> void:
	_font = Loc.font()
	for l in [_name_label, _hp_label, _enemy_label, _prompt_label, _toast_label]:
		if l != null:
			l.add_theme_font_override("font", _font)
	for b in [_btn_attack, _btn_parry]:
		if b != null:
			b.add_theme_font_override("font", _font)
	if _name_label != null:
		_name_label.text = Loc.char_name("lin_zhou")
	if _enemy_label != null:
		_enemy_label.text = Loc.tf("combat.enemy_left", {"n": _enemy_count})
	if _btn_attack != null:
		_btn_attack.text = Loc.t("combat.attack")
	if _btn_parry != null:
		_btn_parry.text = Loc.t("combat.parry")


func set_prompt(text: String) -> void:
	_prompt_label.text = text
	_prompt_panel.visible = text != ""


func toast(text: String, color := Color(1.0, 0.88, 0.45)) -> void:
	_toast_label.text = text
	_toast_label.add_theme_color_override("font_color", color)
	_toast_label.modulate = Color(1, 1, 1, 1)
	_toast_t = 1.1


func flash_hurt() -> void:
	_hit_flash.modulate = Color(1, 1, 1, 0.38)
	var tw := create_tween()
	tw.tween_property(_hit_flash, "modulate:a", 0.0, 0.32)


func _process(delta: float) -> void:
	if not _active:
		return
	_t += delta
	if _toast_t > 0.0:
		_toast_t -= delta
		_toast_label.modulate.a = clampf(_toast_t / 0.4, 0.0, 1.0)
		_toast_label.position.y = 150.0 - (1.1 - _toast_t) * 14.0
	# 按钮脉动提示
	var pulse := 0.5 + 0.5 * sin(_t * 5.0)
	_btn_attack.modulate = Color(1, 1, 1, 0.92 + 0.08 * pulse)
	_btn_parry.modulate = Color(1, 1, 1, 0.92 + 0.08 * pulse)


## 触屏兜底：Godot 只把第一根手指模拟为鼠标；这里用原始触摸判断两个圆形按钮（与交互按钮同一套思路）
func _input(event: InputEvent) -> void:
	if not _active or not visible:
		return
	if event is InputEventScreenTouch and event.pressed:
		var p: Vector2 = event.position
		if _in_btn(p, _btn_attack):
			attack_pressed.emit()
			get_viewport().set_input_as_handled()
		elif _in_btn(p, _btn_parry):
			parry_pressed.emit()
			get_viewport().set_input_as_handled()


func _in_btn(p: Vector2, b: Button) -> bool:
	var c := b.position + b.size * 0.5
	var r := b.size.x * 0.5 + 14.0
	return p.distance_to(c) <= r
