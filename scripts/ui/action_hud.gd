class_name ActionHUD
extends CanvasLayer
## 实时动作战斗 HUD：
##  - 左侧：队伍血条（玩家 + 最多 2 名队友）+ 剩余镜屑数量
##  - 顶部居中：锁定目标（怪物名 + 血条）
##  - 中上：教学提示条
##  - 右下：两个圆形按钮「挥刀/射击」「技能（原震刀按钮）」（手机触屏；键盘 J/空格=攻击，K/L/Shift/X=技能，R=换弹，Q/E=切技能）
##  - v1.20：技能按钮文本显示当前技能名/冷却倒计时；上方技能 chips（SkillChip_<id>，仅已解锁）+ 弹药标签
##  - 受击红屏闪、提示 toast

signal attack_pressed
signal parry_pressed
signal skill_pressed
signal skill_selected(skill_id: String)

const FONT_PATH := "res://assets/fonts/fusion-pixel-12px-zh_hans.woff2"
const MAX_ROWS := 3

var _font: Font
var _root: Control
var _hp_fill: ColorRect
var _hp_label: Label
var _enemy_label: Label
var _buff_label: Label
var _prompt_panel: Panel
var _prompt_label: Label
var _toast_label: Label
var _hit_flash: ColorRect
var _btn_attack: Button
var _btn_skill: Button
var _btn_parry: Button   # 兼容旧变量名：与 _btn_skill 指向同一个按钮（原震刀按钮现为技能按钮）
var _btn_attack_rect := Rect2()
var _btn_parry_rect := Rect2()
var _active := false
var _t := 0.0
var _toast_t := 0.0
var _hp_ratio := 1.0
var _enemy_count := 0
var _name_label: Label
# v1.20：弹药标签 / 技能按钮 / 技能 chips
var _ammo_label: Label
var _ammo_text := ""
var _ammo_show := false
var _ammo_reloading := false
var _skill_active_id := "parry"
var _skill_active_name := ""
var _skill_cd_left := 0.0
var _skill_cd_max := 0.0
var _skill_btn_fsize := 22
var _skills_cache: Array = []
var _skill_chips: Dictionary = {}
var _chips_sig := ""

# 队伍血条（玩家 + 队友）
var _party_panel: Panel
var _rows: Array = []          # [{name_label, hp_label, fill}]
var _party_data: Array = []

# 顶部锁定目标
var _target_panel: Panel
var _target_name: Label
var _target_hp_label: Label
var _target_fill: ColorRect
var _target_text := ""
var _target_hp := -1
var _target_max := -1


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

	# 左侧：队伍血条面板
	_party_panel = Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.045, 0.085, 0.78)
	sb.border_color = Color(0.55, 0.68, 0.92, 0.8)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	_party_panel.add_theme_stylebox_override("panel", sb)
	_party_panel.position = Vector2(24, 58)
	_party_panel.size = Vector2(360, 188)
	_party_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_party_panel)

	for i in MAX_ROWS:
		var y := 8.0 + i * 40.0
		var nm := _mk_label(_party_panel, Vector2(14, y), 19, Color(1.0, 0.92, 0.7), HORIZONTAL_ALIGNMENT_LEFT)
		nm.size = Vector2(170, 24)
		var hp_l := _mk_label(_party_panel, Vector2(170, y), 17, Color(0.92, 0.96, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
		hp_l.size = Vector2(176, 24)
		var bg := ColorRect.new()
		bg.color = Color(0.12, 0.14, 0.2, 0.95)
		bg.position = Vector2(14, y + 24)
		bg.size = Vector2(332, 12)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_party_panel.add_child(bg)
		var fill := ColorRect.new()
		fill.color = Color(0.36, 0.82, 0.5, 1.0)
		fill.position = Vector2(1, 1)
		fill.size = Vector2(330, 10)
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg.add_child(fill)
		_rows.append({"name_label": nm, "hp_label": hp_l, "fill": fill})
		nm.visible = false
		hp_l.visible = false
		bg.visible = false
		fill.visible = true

	_hp_label = (_rows[0] as Dictionary)["hp_label"] as Label
	_name_label = (_rows[0] as Dictionary)["name_label"] as Label
	_hp_fill = (_rows[0] as Dictionary)["fill"] as ColorRect
	_name_label.text = Loc.char_name("lin_zhou")

	_enemy_label = _mk_label(_party_panel, Vector2(14, 128), 17, Color(0.8, 0.9, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
	_enemy_label.size = Vector2(332, 22)
	_enemy_label.text = Loc.tf("combat.enemy_left", {"n": 0})
	_buff_label = _mk_label(_party_panel, Vector2(14, 152), 17, Color(0.62, 0.95, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
	_buff_label.size = Vector2(332, 24)
	_buff_label.text = ""

	# 顶部居中：锁定目标
	_target_panel = Panel.new()
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.06, 0.035, 0.045, 0.82)
	tsb.border_color = Color(1.0, 0.5, 0.42, 0.9)
	tsb.set_border_width_all(2)
	tsb.set_corner_radius_all(8)
	_target_panel.add_theme_stylebox_override("panel", tsb)
	_target_panel.position = Vector2(420, 14)
	_target_panel.size = Vector2(440, 62)
	_target_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_panel.visible = false
	_root.add_child(_target_panel)
	_target_name = _mk_label(_target_panel, Vector2(12, 4), 20, Color(1.0, 0.86, 0.8), HORIZONTAL_ALIGNMENT_LEFT)
	_target_name.size = Vector2(280, 26)
	_target_hp_label = _mk_label(_target_panel, Vector2(280, 6), 17, Color(0.95, 0.95, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
	_target_hp_label.size = Vector2(148, 22)
	var tbg := ColorRect.new()
	tbg.color = Color(0.12, 0.1, 0.12, 0.95)
	tbg.position = Vector2(12, 34)
	tbg.size = Vector2(416, 16)
	tbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_panel.add_child(tbg)
	_target_fill = ColorRect.new()
	_target_fill.color = Color(1.0, 0.34, 0.28, 1.0)
	_target_fill.position = Vector2(2, 2)
	_target_fill.size = Vector2(412, 12)
	_target_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tbg.add_child(_target_fill)

	# 提示条
	_prompt_panel = Panel.new()
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.06, 0.05, 0.02, 0.86)
	psb.border_color = Color(1.0, 0.84, 0.4, 0.95)
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(8)
	_prompt_panel.add_theme_stylebox_override("panel", psb)
	_prompt_panel.position = Vector2(400, 86)
	_prompt_panel.size = Vector2(840, 50)
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.visible = false
	_root.add_child(_prompt_panel)
	_prompt_label = _mk_label(_prompt_panel, Vector2(10, 8), 23, Color(1.0, 0.93, 0.66), HORIZONTAL_ALIGNMENT_CENTER)
	_prompt_label.size = Vector2(820, 34)
	_prompt_label.text = ""

	# toast（震刀成功 / 命中提示）
	_toast_label = _mk_label(_root, Vector2(340, 212), 34, Color(1.0, 0.88, 0.45), HORIZONTAL_ALIGNMENT_CENTER)
	_toast_label.size = Vector2(600, 48)
	_toast_label.modulate = Color(1, 1, 1, 0)
	_toast_label.text = ""

	# 弹药标签（热兵器；位于技能 chips 上方右侧；冷兵器隐藏）
	_ammo_label = _mk_label(_root, Vector2(1050, 438), 26, Color(1.0, 0.86, 0.45), HORIZONTAL_ALIGNMENT_RIGHT)
	_ammo_label.name = "AmmoLabel"
	_ammo_label.size = Vector2(190, 34)
	_ammo_label.text = ""
	_ammo_label.visible = false

	# 右下：攻击 / 技能（原震刀按钮）
	_btn_attack = _make_round_btn(Loc.t("combat.attack"), Vector2(1280 - 40 - 164, 720 - 40 - 164), 164, 36, Color(0.86, 0.3, 0.22, 0.92), Color(1.0, 0.72, 0.5, 0.98))
	_btn_attack.name = "Btn_attack"
	_btn_attack.pressed.connect(func() -> void: attack_pressed.emit())
	_root.add_child(_btn_attack)
	if _skill_active_name == "":
		_skill_active_name = _skill_display_name("parry")
	_btn_skill = _make_round_btn(_skill_active_name, Vector2(1280 - 40 - 164 - 28 - 120, 720 - 40 - 120 - 14), 120, 22, Color(0.16, 0.42, 0.62, 0.92), Color(0.55, 0.86, 1.0, 0.98))
	_btn_skill.name = "Btn_skill"
	_btn_skill.pressed.connect(func() -> void: skill_pressed.emit())
	_btn_parry = _btn_skill
	_root.add_child(_btn_skill)
	_apply_skill_button_text()
	_rebuild_skill_chips(false)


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
		_target_panel.visible = false


func set_hp(hp: int, max_hp: int) -> void:
	_hp_ratio = clampf(float(hp) / float(max_hp), 0.0, 1.0)
	_hp_fill.size.x = 330.0 * _hp_ratio
	if _hp_ratio > 0.5:
		_hp_fill.color = Color(0.36, 0.82, 0.5, 1.0)
	elif _hp_ratio > 0.25:
		_hp_fill.color = Color(0.95, 0.75, 0.3, 1.0)
	else:
		_hp_fill.color = Color(0.92, 0.32, 0.28, 1.0)
	_hp_label.text = "HP %d / %d" % [maxi(hp, 0), max_hp]


## 队伍血条：rows = [{id, name, hp, max_hp}, ...]（第一行是玩家，最多 3 行）
func set_party(rows: Array) -> void:
	_party_data = rows
	for i in MAX_ROWS:
		var row: Dictionary = _rows[i]
		var nl: Label = row["name_label"]
		var hl: Label = row["hp_label"]
		var fl: ColorRect = row["fill"]
		var bg: ColorRect = fl.get_parent() as ColorRect
		if i >= rows.size():
			nl.visible = false
			hl.visible = false
			if bg != null:
				bg.visible = false
			continue
		var d: Dictionary = rows[i]
		var hp := int(d.get("hp", 0))
		var mx := maxi(1, int(d.get("max_hp", 1)))
		var dead := bool(d.get("dead", false))
		var ratio := 0.0 if dead else clampf(float(hp) / float(mx), 0.0, 1.0)
		nl.text = str(d.get("name", ""))
		nl.visible = true
		if dead:
			hl.text = Loc.t("combat.party.dead")
			hl.add_theme_color_override("font_color", Color(1.0, 0.55, 0.5))
		else:
			hl.text = "%d / %d" % [maxi(hp, 0), mx]
			hl.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
		hl.visible = true
		if bg != null:
			bg.visible = true
		fl.size.x = 330.0 * ratio
		if dead:
			fl.color = Color(0.25, 0.25, 0.3, 1.0)
		elif ratio > 0.5:
			fl.color = Color(0.36, 0.82, 0.5, 1.0)
		elif ratio > 0.25:
			fl.color = Color(0.95, 0.75, 0.3, 1.0)
		else:
			fl.color = Color(0.92, 0.32, 0.28, 1.0)
	if rows.size() > 0:
		_hp_label = (_rows[0] as Dictionary)["hp_label"] as Label
		_hp_fill = (_rows[0] as Dictionary)["fill"] as ColorRect
		_hp_ratio = clampf(float(int(rows[0].get("hp", 0))) / float(maxi(1, int(rows[0].get("max_hp", 1)))), 0.0, 1.0)


func set_enemy_count(n: int) -> void:
	_enemy_count = n
	_enemy_label.text = Loc.tf("combat.enemy_left", {"n": n})


## 增益状态条（如「无敌 4.2 秒」；空字符串隐藏）
func set_buff(text: String) -> void:
	if _buff_label != null:
		_buff_label.text = text


## 顶部锁定目标：名称 + 血条
func set_target(display_name: String, hp: int, max_hp: int) -> void:
	if _target_text != display_name:
		_target_text = display_name
		_target_name.text = display_name
	if _target_hp != hp or _target_max != max_hp:
		_target_hp = hp
		_target_max = max_hp
		var mx := maxi(1, max_hp)
		_target_hp_label.text = "%d / %d" % [maxi(hp, 0), mx]
		_target_fill.size.x = 412.0 * clampf(float(hp) / float(mx), 0.0, 1.0)
	_target_panel.visible = true


func clear_target() -> void:
	if _target_panel.visible:
		_target_panel.visible = false
	_target_text = ""
	_target_hp = -1
	_target_max = -1


func set_attack_label(text: String) -> void:
	if _btn_attack != null and _btn_attack.text != text:
		_btn_attack.text = text


## 弹药标签：text 为空/ show_ammo=false 时隐藏（冷兵器）；reloading=true 时用橙色显示换弹倒计时
func set_ammo(text: String, show_ammo: bool, reloading: bool = false) -> void:
	_ammo_text = text
	_ammo_show = show_ammo
	_ammo_reloading = reloading
	if _ammo_label == null:
		return
	_ammo_label.visible = show_ammo
	if _ammo_label.text != text:
		_ammo_label.text = text
	_ammo_label.add_theme_color_override("font_color", Color(1.0, 0.64, 0.3) if reloading else Color(1.0, 0.86, 0.45))


## 技能按钮 + 技能 chips 状态：skills = [{id, name, unlocked, selected, cd}]（HUD 只显示 unlocked 的 chips）
func set_skill_state(active_id: String, skill_name: String, cd_left: float, cd_max: float, skills: Array) -> void:
	_skill_active_id = active_id
	_skill_active_name = skill_name
	_skill_cd_left = maxf(0.0, cd_left)
	_skill_cd_max = maxf(0.0, cd_max)
	_skills_cache = skills
	_apply_skill_button_text()
	_rebuild_skill_chips(false)


func _skill_display_name(id: String) -> String:
	var key := "skill." + id + ".name"
	if Loc.has_key(key):
		return Loc.t(key)
	if id == "parry":
		return Loc.t("combat.parry")
	return Loc.t(key)


func _apply_skill_button_text() -> void:
	if _btn_skill == null:
		return
	var nm := _skill_active_name
	if nm == "":
		nm = _skill_display_name(_skill_active_id)
	var txt := nm
	if _skill_cd_left > 0.05:
		txt = "%s\n%.1fs" % [nm, _skill_cd_left]
	if _btn_skill.text != txt:
		_btn_skill.text = txt
	var fs := 22
	if nm.length() > 5:
		fs = 18
	elif nm.length() > 3:
		fs = 20
	if fs != _skill_btn_fsize:
		_skill_btn_fsize = fs
		_btn_skill.add_theme_font_size_override("font_size", fs)


## 技能切换 chips（SkillChip_<id>）：仅显示已解锁技能；选中金色高亮；点击 emit skill_selected(id)
func _rebuild_skill_chips(force: bool) -> void:
	if _root == null:
		return
	var unlocked: Array = []
	for s_v in _skills_cache:
		if s_v is Dictionary:
			var s: Dictionary = s_v
			if bool(s.get("unlocked", true)):
				unlocked.append(s)
	var sig := ""
	for s_v in unlocked:
		var s: Dictionary = s_v
		sig += "%s:%s|" % [str(s.get("id", "")), "1" if bool(s.get("selected", false)) else "0"]
	if not force and sig == _chips_sig:
		return
	_chips_sig = sig
	for c_v in _skill_chips.values():
		if c_v != null and is_instance_valid(c_v):
			var cb := c_v as Button
			if cb.get_parent() != null:
				cb.get_parent().remove_child(cb)
			cb.queue_free()
	_skill_chips.clear()
	var idx := 0
	for s_v in unlocked:
		var s: Dictionary = s_v
		var sid := str(s.get("id", ""))
		if sid == "":
			continue
		var btn := Button.new()
		btn.name = "SkillChip_" + sid
		var nm := str(s.get("name", ""))
		if nm == "":
			nm = _skill_display_name(sid)
		btn.text = nm
		btn.position = Vector2(780 + idx * 77, 470)
		btn.size = Vector2(74, 34)
		btn.custom_minimum_size = Vector2(74, 34)
		btn.focus_mode = Control.FOCUS_NONE
		btn.clip_text = true
		btn.add_theme_font_override("font", _font)
		var fsz := 15
		if nm.length() > 10:
			fsz = 11
		elif nm.length() > 6:
			fsz = 13
		btn.add_theme_font_size_override("font_size", fsz)
		var selected := bool(s.get("selected", false))
		var sb := StyleBoxFlat.new()
		if selected:
			sb.bg_color = Color(0.66, 0.5, 0.16, 0.96)
			sb.border_color = Color(1.0, 0.88, 0.5, 0.98)
		else:
			sb.bg_color = Color(0.1, 0.14, 0.24, 0.92)
			sb.border_color = Color(0.48, 0.6, 0.82, 0.9)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		btn.add_theme_stylebox_override("normal", sb)
		var sbh := sb.duplicate() as StyleBoxFlat
		sbh.bg_color = sb.bg_color.lightened(0.14)
		btn.add_theme_stylebox_override("hover", sbh)
		btn.add_theme_stylebox_override("pressed", sbh)
		btn.add_theme_stylebox_override("focus", sbh)
		btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.82) if selected else Color(0.86, 0.9, 1.0))
		btn.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
		btn.add_theme_constant_override("outline_size", 4)
		btn.pressed.connect(func() -> void: skill_selected.emit(sid))
		_root.add_child(btn)
		_skill_chips[sid] = btn
		idx += 1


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
		_toast_label.position.y = 212.0 - (1.1 - _toast_t) * 14.0
	# 按钮脉动提示
	var pulse := 0.5 + 0.5 * sin(_t * 5.0)
	_btn_attack.modulate = Color(1, 1, 1, 0.92 + 0.08 * pulse)
	_btn_skill.modulate = Color(1, 1, 1, 0.92 + 0.08 * pulse)


## 触屏兜底：Godot 只把第一根手指模拟为鼠标；这里用原始触摸判断两个圆形按钮（与交互按钮同一套思路）
func _input(event: InputEvent) -> void:
	if not _active or not visible:
		return
	if event is InputEventScreenTouch and event.pressed:
		var p: Vector2 = event.position
		if _in_btn(p, _btn_attack):
			attack_pressed.emit()
			get_viewport().set_input_as_handled()
		elif _in_btn(p, _btn_skill):
			skill_pressed.emit()
			get_viewport().set_input_as_handled()


func _in_btn(p: Vector2, b: Button) -> bool:
	var c := b.position + b.size * 0.5
	var r := b.size.x * 0.5 + 14.0
	return p.distance_to(c) <= r


## 语言切换：刷新字体与文字
func _on_locale_changed(_loc: String) -> void:
	_font = Loc.font()
	var all_labels: Array = [_name_label, _hp_label, _enemy_label, _buff_label, _prompt_label, _toast_label, _target_name, _target_hp_label, _ammo_label]
	for r in _rows:
		all_labels.append((r as Dictionary)["name_label"])
		all_labels.append((r as Dictionary)["hp_label"])
	for l in all_labels:
		if l != null:
			l.add_theme_font_override("font", _font)
	for b in [_btn_attack, _btn_skill]:
		if b != null:
			b.add_theme_font_override("font", _font)
	if _enemy_label != null:
		_enemy_label.text = Loc.tf("combat.enemy_left", {"n": _enemy_count})
	# 技能按钮 / chips 用缓存按新语言重译（技能 id 不变）
	if _skill_active_id != "":
		_skill_active_name = _skill_display_name(_skill_active_id)
	for s_v in _skills_cache:
		if s_v is Dictionary:
			var s: Dictionary = s_v
			var sid := str(s.get("id", ""))
			if sid != "":
				s["name"] = _skill_display_name(sid)
	_apply_skill_button_text()
	_rebuild_skill_chips(true)
	if _target_text != "":
		_target_text = ""
		set_target(Loc.t("mon.mirror_shard.name"), maxi(_target_hp, 0), maxi(_target_max, 1))
	if not _party_data.is_empty():
		var rows: Array = []
		for d in _party_data:
			var dd: Dictionary = d
			rows.append({"id": dd.get("id", ""), "name": Loc.char_name(str(dd.get("id", ""))), "hp": int(dd.get("hp", 0)), "max_hp": int(dd.get("max_hp", 1))})
		set_party(rows)
