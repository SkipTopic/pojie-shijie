class_name BattleUI
extends CanvasLayer
## 战斗界面：顶部敌人卡片（可点选目标）、消息行、底部玩家状态与指令按钮

signal action_pressed(action: String)
signal target_selected(index: int)

const FONT_PATH := "res://assets/fonts/fusion-pixel-12px-zh_hans.woff2"
const ACTION_ORDER := ["attack", "skill_slash", "skill_spin", "guard", "item_patch"]
const ACTION_TEXT := {"attack": "攻击", "skill_slash": "裂镜·斩 6", "skill_spin": "镜旋 10", "guard": "防御", "item_patch": "创可贴"}

var _font: Font
var _root: Control
var _title: Label
var _msg: Label
var _enemy_row: HBoxContainer
var _cards: Array = []
var _last_hp: Array = []
var _hp_bar: ProgressBar
var _sp_bar: ProgressBar
var _hp_lbl: Label
var _sp_lbl: Label
var _ally_lbl: Label
var _btns: Dictionary = {}
var _sys: BattleSystem = null
var _opened := false


func _ready() -> void:
	layer = 28
	_font = load(FONT_PATH)
	visible = false
	_root = Control.new()
	_root.name = "BattleRoot"
	_root.position = Vector2.ZERO
	_root.size = Vector2(1280, 720)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# 顶部半透明压条（让敌人卡片与标题在亮场景上也清晰）
	var top_bar := ColorRect.new()
	top_bar.color = Color(0.03, 0.04, 0.08, 0.62)
	top_bar.position = Vector2(0, 0)
	top_bar.size = Vector2(1280, 112)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(top_bar)

	_title = _mk_label(Vector2(24, 14), 26, Color(1.0, 0.9, 0.62), HORIZONTAL_ALIGNMENT_LEFT)
	_title.size = Vector2(420, 40)
	_title.text = ""

	_enemy_row = HBoxContainer.new()
	_enemy_row.position = Vector2(470, 10)
	_enemy_row.size = Vector2(790, 96)
	_enemy_row.alignment = BoxContainer.ALIGNMENT_END
	_enemy_row.add_theme_constant_override("separation", 14)
	_enemy_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_enemy_row)

	_msg = _mk_label(Vector2(140, 120), 26, Color(0.96, 0.97, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	_msg.size = Vector2(1000, 40)
	_msg.text = ""

	# 底部面板
	var panel := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.045, 0.085, 0.94)
	sb.border_color = Color(0.55, 0.68, 0.92, 0.9)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(36, 548)
	panel.size = Vector2(1208, 156)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(panel)

	var nm := _mk_label(Vector2(18, 8), 26, Color(1.0, 0.9, 0.62), HORIZONTAL_ALIGNMENT_LEFT, panel)
	nm.text = "林昼"
	nm.size = Vector2(80, 34)

	_hp_lbl = _mk_label(Vector2(104, 12), 22, Color(0.95, 0.97, 1.0), HORIZONTAL_ALIGNMENT_LEFT, panel)
	_hp_lbl.size = Vector2(180, 30)
	_hp_bar = _mk_bar(Vector2(236, 16), Vector2(230, 16), Color(0.92, 0.32, 0.3), panel)

	_sp_lbl = _mk_label(Vector2(488, 12), 22, Color(0.95, 0.97, 1.0), HORIZONTAL_ALIGNMENT_LEFT, panel)
	_sp_lbl.size = Vector2(180, 30)
	_sp_bar = _mk_bar(Vector2(612, 16), Vector2(190, 16), Color(0.36, 0.68, 0.98), panel)

	_ally_lbl = _mk_label(Vector2(824, 12), 20, Color(0.82, 0.88, 1.0), HORIZONTAL_ALIGNMENT_LEFT, panel)
	_ally_lbl.size = Vector2(370, 30)

	# 指令按钮行
	var row := HBoxContainer.new()
	row.position = Vector2(14, 62)
	row.size = Vector2(1180, 80)
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	for aid in ACTION_ORDER:
		var b := _mk_btn(str(ACTION_TEXT.get(aid, aid)), Vector2(226, 80), 26)
		b.pressed.connect(_on_action.bind(aid))
		row.add_child(b)
		_btns[aid] = b


func _mk_label(pos: Vector2, fsize: int, color: Color, align: int, parent: Control = null) -> Label:
	var l := Label.new()
	l.position = pos
	l.horizontal_alignment = align
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(parent if parent != null else _root).add_child(l)
	return l


func _mk_bar(pos: Vector2, sz: Vector2, fill: Color, parent: Control) -> ProgressBar:
	var b := ProgressBar.new()
	b.position = pos
	b.size = sz
	b.max_value = 100.0
	b.value = 100.0
	b.show_percentage = false
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.12, 0.14, 0.2, 0.95)
	bg.set_corner_radius_all(4)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill
	fg.set_corner_radius_all(4)
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	parent.add_child(b)
	return b


func _btn_style(bg: Color, border: Color, bw := 2, radius := 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	return sb


func _mk_btn(text: String, sz: Vector2, fsize: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = sz
	b.size = sz
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", _font)
	b.add_theme_font_size_override("font_size", fsize)
	b.add_theme_stylebox_override("normal", _btn_style(Color(0.12, 0.2, 0.36, 0.92), Color(0.62, 0.76, 0.98, 0.95)))
	b.add_theme_stylebox_override("hover", _btn_style(Color(0.2, 0.32, 0.54, 0.96), Color(0.8, 0.9, 1.0, 0.95)))
	b.add_theme_stylebox_override("pressed", _btn_style(Color(0.28, 0.42, 0.66, 0.98), Color(0.9, 0.95, 1.0, 0.95)))
	b.add_theme_stylebox_override("focus", _btn_style(Color(0.2, 0.32, 0.54, 0.96), Color(0.8, 0.9, 1.0, 0.95)))
	b.add_theme_stylebox_override("disabled", _btn_style(Color(0.09, 0.1, 0.14, 0.8), Color(0.3, 0.32, 0.38, 0.8)))
	b.add_theme_color_override("font_color", Color(1, 1, 1))
	b.add_theme_color_override("font_hover_color", Color(1, 0.95, 0.72))
	b.add_theme_color_override("font_disabled_color", Color(0.45, 0.48, 0.55))
	return b


# ---------------------------------------------------------------- 开关

func open(sys: BattleSystem, enc: Dictionary) -> void:
	_sys = sys
	visible = true
	_opened = true
	_title.text = str(enc.get("title", "战斗"))
	_build_cards()
	if not sys.log_line.is_connected(_on_log):
		sys.log_line.connect(_on_log)
	if not sys.updated.is_connected(refresh):
		sys.updated.connect(refresh)
	_msg.text = "—— 你的行动 ——"
	refresh()


func close() -> void:
	visible = false
	_opened = false
	if _sys != null:
		if _sys.log_line.is_connected(_on_log):
			_sys.log_line.disconnect(_on_log)
		if _sys.updated.is_connected(refresh):
			_sys.updated.disconnect(refresh)
	_sys = null
	_clear_cards()


func _clear_cards() -> void:
	for c in _cards:
		var box: VBoxContainer = c.get("box")
		if is_instance_valid(box):
			box.queue_free()
	_cards.clear()
	_last_hp.clear()


func _build_cards() -> void:
	_clear_cards()
	if _sys == null:
		return
	for i in _sys.enemies.size():
		var e: Dictionary = _sys.enemies[i]
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_enemy_row.add_child(box)
		var b := _mk_btn("", Vector2(236, 66), 22)
		b.pressed.connect(_on_card_pressed.bind(i))
		box.add_child(b)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(236, 10)
		bar.max_value = 100.0
		bar.value = 100.0
		bar.show_percentage = false
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0.12, 0.14, 0.2, 0.95)
		var fg := StyleBoxFlat.new()
		fg.bg_color = Color(0.9, 0.38, 0.34)
		bar.add_theme_stylebox_override("background", bg)
		bar.add_theme_stylebox_override("fill", fg)
		box.add_child(bar)
		_cards.append({"box": box, "btn": b, "bar": bar})
		_last_hp.append(int(e.hp))


# ---------------------------------------------------------------- 刷新

func refresh() -> void:
	if _sys == null or not _opened or _sys.party.is_empty():
		return
	for i in _cards.size():
		if i >= _sys.enemies.size():
			break
		var e: Dictionary = _sys.enemies[i]
		var c: Dictionary = _cards[i]
		var b: Button = c.btn
		var bar: ProgressBar = c.bar
		var hp: int = int(e.hp)
		var mx: int = int(e.max_hp)
		var sel: bool = (i == _sys.target_idx) and bool(e.alive)
		if bool(e.alive):
			var weak_txt := (" · 弱:%s" % str(e.weak)) if str(e.weak) != "" else ""
			b.text = "%s\nHP %d/%d%s" % [str(e.name), hp, mx, weak_txt]
			b.disabled = false
			bar.value = 100.0 * float(hp) / float(maxi(1, mx))
			if sel:
				b.add_theme_stylebox_override("normal", _btn_style(Color(0.2, 0.3, 0.5, 0.95), Color(1.0, 0.86, 0.45, 1.0), 3))
				b.add_theme_color_override("font_color", Color(1.0, 0.95, 0.75))
			else:
				b.add_theme_stylebox_override("normal", _btn_style(Color(0.12, 0.2, 0.36, 0.92), Color(0.62, 0.76, 0.98, 0.95), 2))
				b.add_theme_color_override("font_color", Color(1, 1, 1))
		else:
			b.text = "%s\n已击碎" % str(e.name)
			b.disabled = true
			bar.value = 0.0
			b.add_theme_stylebox_override("normal", _btn_style(Color(0.09, 0.1, 0.14, 0.8), Color(0.3, 0.32, 0.38, 0.8), 2))
		# 伤害飘字
		if i < _last_hp.size():
			var last: int = int(_last_hp[i])
			if hp < last and hp >= 0 and last > 0:
				_popup("-%d" % (last - hp), Vector2(560 + i * 250, 60), Color(1.0, 0.55, 0.45) if hp > 0 else Color(1.0, 0.35, 0.35))
			_last_hp[i] = hp

	var p: Dictionary = _sys.party[0]
	_hp_bar.value = 100.0 * float(p.hp) / float(maxi(1, int(p.max_hp)))
	_sp_bar.value = 100.0 * float(p.sp) / float(maxi(1, int(p.max_sp)))
	_hp_lbl.text = "HP %d/%d" % [int(p.hp), int(p.max_hp)]
	_sp_lbl.text = "SP %d/%d" % [int(p.sp), int(p.max_sp)]
	var parts: Array = []
	for k in range(1, _sys.party.size()):
		var a: Dictionary = _sys.party[k]
		if bool(a.alive):
			parts.append("%s %d/%d" % [str(a.name), int(a.hp), int(a.max_hp)])
		else:
			parts.append("%s 倒下" % str(a.name))
	_ally_lbl.text = "　".join(parts)

	var lock: bool = _sys.busy or _sys.over
	for aid in _btns.keys():
		var btn: Button = _btns[aid]
		btn.disabled = lock or not _sys.can_use(aid)
		if aid == "item_patch":
			btn.text = "创可贴 %d" % int(_sys.items.get("patch", 0))
		else:
			btn.text = str(ACTION_TEXT.get(aid, aid))


func _on_log(text: String) -> void:
	_msg.text = text


func _on_action(action: String) -> void:
	if _sys == null or _sys.busy or _sys.over:
		return
	action_pressed.emit(action)


func _on_card_pressed(i: int) -> void:
	if _sys == null or _sys.busy or _sys.over:
		return
	target_selected.emit(i)


func _popup(text: String, pos: Vector2, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", 32)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(l)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", pos.y - 42.0, 0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.7)
	tw.chain().tween_callback(l.queue_free)
