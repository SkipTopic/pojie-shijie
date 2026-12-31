class_name ActionHUD
extends CanvasLayer
## 实时动作战斗 HUD：
##  - 左侧：队伍血条（玩家 + 最多 2 名队友）+ 剩余镜屑数量
##  - 顶部居中：锁定目标（怪物名 + 血条）
##  - 中上：教学提示条
##  - 右下：王者荣耀式布局 —— 右下角大攻击键「挥刀/射击」，左上侧弧形排布 3 个技能按钮（Btn_skill1/2/3）
##    可以在「技能设置」（状态 → 技能）里自由挑选 3 个技能装配到按钮 1/2/3
##    手机触屏；键盘 J/空格=攻击，K/L/X（或 1/2/3）= 技能按钮 1/2/3，R=换弹
##  - 弹药标签（热兵器）+ 受击红屏闪、提示 toast

signal attack_pressed
signal parry_pressed
signal skill_pressed
signal skill_selected(skill_id: String)
signal skill_slot_pressed(slot: int)

const FONT_PATH := "res://assets/fonts/fusion-pixel-12px-zh_hans.woff2"
const MAX_ROWS := 3
## 王者荣耀式布局：右下角大攻击键（164px）+ 左上侧弧形 3 个技能按钮（112px）
const SKILL_BTN_COUNT := 3
const SKILL_BTN_SIZE := 112
const SKILL_BTN_FONT := 18
const SKILL_BTN_LAYOUT := [Vector2(871, 526), Vector2(924, 393), Vector2(1046, 317)]
const SKILL_BTN_HIT_PAD := 12.0

var _font: Font
var _root: Control
var _hp_fill: ColorRect
var _hp_label: Label
var _enemy_label: Label
var _buff_label: Label
var _prompt_panel: Panel
var _prompt_label: Label
var _toast_label: Label
var _floor_label: Label          # v2.7 楼层类型层号标签（左上角，默认隐藏）
var _floor_no := 0
var _floor_kind := ""
var _floor_manual := ""
var _hit_flash: ColorRect
var _btn_attack: Button
var _btn_skill: Button = null   # 兼容旧变量名：指向技能按钮 1（Btn_skill1）
var _btn_parry: Button = null   # 兼容旧变量名：指向技能按钮 1（Btn_skill1）
var _skill_btns: Array = []     # 3 个技能按钮 [Btn_skill1, Btn_skill2, Btn_skill3]
var _skill_btn_slots: Array = []   # 最近一次 set_skill_bar 的 3 个槽位数据 [{id,name,unlocked,cd_left,...}]
var _skill_slot_state: Array = ["empty", "empty", "empty"]   # ready / cooling / locked / empty
var _skill_slot_text: Array = ["", "", ""]
var _skill_slot_fsize: Array = [SKILL_BTN_FONT, SKILL_BTN_FONT, SKILL_BTN_FONT]
var _skill_slot_color: Array = [Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 1)]
var _active := false
var _t := 0.0
var _attack_held := false        # v2.9：射击按钮/触屏是否正被按住（连发用）
var _attack_touch_idx := -1      # v2.9：按住射击键的那根手指（多点触控 index）
var _toast_t := 0.0
var _hp_ratio := 1.0
var _enemy_count := 0
var _name_label: Label
# 弹药标签
var _ammo_label: Label
var _ammo_text := ""
var _ammo_show := false
var _ammo_reloading := false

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

	# 左上：楼层类型层号标签（v2.7；由 main 在进入地牢时 set_floor_label 设置；默认隐藏，不占位）
	_floor_label = _mk_label(_root, Vector2(24, 14), 22, Color(0.72, 0.82, 0.94), HORIZONTAL_ALIGNMENT_LEFT)
	_floor_label.name = "FloorLabel"
	_floor_label.size = Vector2(380, 32)
	_floor_label.clip_text = true
	_floor_label.visible = false
	_floor_label.text = ""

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

	# 弹药标签（热兵器；放在技能按钮弧线最上方、不挡 3 个技能按钮；冷兵器隐藏）
	_ammo_label = _mk_label(_root, Vector2(1000, 268), 26, Color(1.0, 0.86, 0.45), HORIZONTAL_ALIGNMENT_RIGHT)
	_ammo_label.name = "AmmoLabel"
	_ammo_label.size = Vector2(200, 34)
	_ammo_label.text = ""
	_ammo_label.visible = false

	# 右下：大攻击键 + 王者荣耀式弧形 3 个技能按钮（左 → 左上 → 上）
	_btn_attack = _make_round_btn(Loc.t("combat.attack"), Vector2(1280 - 40 - 164, 720 - 40 - 164), 164, 36, Color(0.86, 0.3, 0.22, 0.92), Color(1.0, 0.72, 0.5, 0.98))
	_btn_attack.name = "Btn_attack"
	# v2.9：按下即开火并记录「按住」状态；松开结束连发（Button.pressed 在松开时才发，不适合连发）
	_btn_attack.button_down.connect(_on_attack_button_down)
	_btn_attack.button_up.connect(_on_attack_button_up)
	_root.add_child(_btn_attack)
	_skill_btns.clear()
	_skill_btn_slots.clear()
	for i in SKILL_BTN_COUNT:
		var pos: Vector2 = SKILL_BTN_LAYOUT[i]
		var b := _make_round_btn("", pos, SKILL_BTN_SIZE, SKILL_BTN_FONT, Color(0.16, 0.42, 0.62, 0.92), Color(0.55, 0.86, 1.0, 0.98))
		b.name = "Btn_skill%d" % (i + 1)
		var slot_idx := i
		b.pressed.connect(func() -> void: skill_slot_pressed.emit(slot_idx))
		_root.add_child(b)
		_skill_btns.append(b)
		_skill_btn_slots.append({})
		if i == 0:
			_btn_skill = b
			_btn_parry = b
	_apply_skill_bar()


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
	b.clip_text = true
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
	# v2.9：显示状态切换时清掉按住状态，避免切场景/战斗结束后残留连发
	_attack_held = false
	_attack_touch_idx = -1
	if not on:
		_prompt_panel.visible = false
		_target_panel.visible = false
		clear_floor_label()


## v2.9：射击按钮是否正被按住（ActionCombat 轮询驱动连发）
func is_attack_held() -> bool:
	return _attack_held


## v2.9：清空按住状态（面板暂停 / 战斗重置 / 停止时调用）
func clear_attack_hold() -> void:
	_attack_held = false
	_attack_touch_idx = -1


func _on_attack_button_down() -> void:
	if _attack_touch_idx >= 0:
		return
	var was_held := _attack_held
	_attack_held = true
	if not was_held:
		attack_pressed.emit()


func _on_attack_button_up() -> void:
	if _attack_touch_idx >= 0:
		return
	_attack_held = false


## v2.7 设置地牢层号 + 楼层类型（normal 用旧格式「第 N 层」；特殊类型「第 N 层 · 秘宝镜层」/ "Floor N · Treasure Floor"）
func set_floor_label(floor_no: int, kind: String = "normal") -> void:
	_floor_no = maxi(1, floor_no)
	_floor_kind = DungeonFloorKind.normalize(kind)
	_floor_manual = ""
	_refresh_floor_label()


## v2.7 直接设置层号文本（留给自定义文本/测试；locale 切换不重译）
func set_floor_label_text(text: String, color := Color(1.0, 0.92, 0.7)) -> void:
	_floor_no = 0
	_floor_kind = ""
	_floor_manual = text
	if _floor_label == null:
		return
	_floor_label.text = text
	_floor_label.add_theme_color_override("font_color", color)
	_floor_label.visible = text != ""


## v2.7 清空并隐藏层号标签（离开地牢 / ActionHUD.set_active(false) 时自动调用）
func clear_floor_label() -> void:
	_floor_no = 0
	_floor_kind = ""
	_floor_manual = ""
	if _floor_label == null:
		return
	_floor_label.text = ""
	_floor_label.visible = false


func floor_label_text() -> String:
	if _floor_label == null:
		return ""
	return _floor_label.text


func _refresh_floor_label() -> void:
	if _floor_label == null:
		return
	if _floor_manual != "":
		_floor_label.text = _floor_manual
		_floor_label.visible = true
		return
	if _floor_no <= 0:
		_floor_label.text = ""
		_floor_label.visible = false
		return
	var k := DungeonFloorKind.normalize(_floor_kind)
	var txt := ""
	if k == DungeonFloorKind.KIND_NORMAL:
		txt = Loc.tf("dungeon.hud.floor_fmt", {"n": _floor_no})
	else:
		txt = Loc.tf("dungeon.hud.floor_kind_fmt", {"n": _floor_no, "kind": Loc.t(DungeonFloorKind.label_key(k))})
	_floor_label.text = txt
	_floor_label.add_theme_color_override("font_color", DungeonFloorKind.color(k))
	_floor_label.visible = true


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


## 3 技能按钮状态：slots = [{slot, id, name, unlocked, cd_left, cd_max}]（长度 3，对应 Btn_skill1/2/3）
func set_skill_bar(slots: Array) -> void:
	for i in SKILL_BTN_COUNT:
		if i < slots.size() and slots[i] is Dictionary:
			_skill_btn_slots[i] = slots[i]
		else:
			_skill_btn_slots[i] = {}
	_apply_skill_bar()


func _skill_display_name(id: String) -> String:
	var key := "skill." + id + ".name"
	if Loc.has_key(key):
		return Loc.t(key)
	if id == "parry":
		return Loc.t("combat.parry")
	return Loc.t(key)


func _skill_font_size_for(name_str: String) -> int:
	var n := name_str.length()
	if n <= 2:
		return 20
	if n <= 4:
		return 18
	if n <= 6:
		return 16
	if n <= 9:
		return 13
	return 11


## 刷新 3 个技能按钮的文字 / 冷却倒计时 / 锁定与空槽样式（每帧调用，内部做变更检测）
func _apply_skill_bar() -> void:
	if _skill_btns.size() < SKILL_BTN_COUNT:
		return
	for i in SKILL_BTN_COUNT:
		var btn := _skill_btns[i] as Button
		if btn == null:
			continue
		var d: Dictionary = _skill_btn_slots[i] if i < _skill_btn_slots.size() else {}
		var sid := str(d.get("id", ""))
		var unlocked := bool(d.get("unlocked", false)) and sid != ""
		var nm := str(d.get("name", ""))
		if nm == "" and sid != "":
			nm = _skill_display_name(sid)
		var state := "empty"
		var txt := Loc.t("ui.common.empty")
		var base_name := txt
		if sid != "" and unlocked:
			var cd_left := maxf(0.0, float(d.get("cd_left", 0.0)))
			state = "cooling" if cd_left > 0.05 else "ready"
			base_name = nm
			txt = ("%s\n%.1fs" % [nm, cd_left]) if state == "cooling" else nm
		elif sid != "" and not unlocked:
			state = "locked"
			txt = Loc.t("ui.skills.locked")
			base_name = txt
		_skill_slot_state[i] = state
		if str(_skill_slot_text[i]) != txt:
			_skill_slot_text[i] = txt
			btn.text = txt
		var fs := _skill_font_size_for(base_name)
		if int(_skill_slot_fsize[i]) != fs:
			_skill_slot_fsize[i] = fs
			btn.add_theme_font_size_override("font_size", fs)
		var fc := Color(1, 1, 1, 1)
		if state == "cooling":
			fc = Color(0.9, 0.94, 1.0, 1.0)
		elif state == "locked" or state == "empty":
			fc = Color(0.8, 0.84, 0.92, 1.0)
		var fcol_old: Color = _skill_slot_color[i]
		if fcol_old != fc:
			_skill_slot_color[i] = fc
			btn.add_theme_color_override("font_color", fc)
			btn.add_theme_color_override("font_hover_color", fc)
			btn.add_theme_color_override("font_pressed_color", fc)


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
	# 按钮脉动提示（3 个技能按钮按 就绪 / 冷却 / 未解锁或空槽 区分亮度）
	var pulse := 0.5 + 0.5 * sin(_t * 5.0)
	var pa := 0.92 + 0.08 * pulse
	_btn_attack.modulate = Color(1, 1, 1, pa)
	for i in SKILL_BTN_COUNT:
		if i >= _skill_btns.size():
			continue
		var b := _skill_btns[i] as Button
		if b == null:
			continue
		var st := str(_skill_slot_state[i])
		if st == "ready":
			b.modulate = Color(1, 1, 1, pa)
		elif st == "cooling":
			b.modulate = Color(0.72, 0.76, 0.86, pa)
		else:
			b.modulate = Color(0.62, 0.64, 0.7, 0.95)


## 触屏兜底：Godot 只把第一根手指模拟为鼠标；这里用原始触摸判断攻击键与 3 个技能按钮
## v2.9：攻击键支持按住连发——手指按下记录 index 并置 _attack_held，抬起/滑出按钮松开
func _input(event: InputEvent) -> void:
	if not _active or not visible:
		return
	if event is InputEventScreenTouch:
		var tp: Vector2 = event.position
		if event.pressed:
			if _in_btn(tp, _btn_attack):
				var was_held := _attack_held
				_attack_held = true
				_attack_touch_idx = event.index
				if not was_held:
					attack_pressed.emit()
				get_viewport().set_input_as_handled()
				return
			for i in SKILL_BTN_COUNT:
				if i < _skill_btns.size():
					var sb := _skill_btns[i] as Button
					if sb != null and _in_btn(tp, sb):
						skill_slot_pressed.emit(i)
						get_viewport().set_input_as_handled()
						return
		elif event.index == _attack_touch_idx:
			_attack_held = false
			_attack_touch_idx = -1
			get_viewport().set_input_as_handled()
			return
	elif event is InputEventScreenDrag:
		if event.index == _attack_touch_idx and not _in_btn(event.position, _btn_attack):
			# 滑出按钮：停止连发，但保留 index 等手指真正抬起时再清
			_attack_held = false
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		# 鼠标在按钮外松开时的兜底（正常情况下 _btn_attack.button_up 已处理）
		if _attack_held and _attack_touch_idx < 0:
			_attack_held = false


func _in_btn(p: Vector2, b: Button) -> bool:
	var c := b.position + b.size * 0.5
	var r := b.size.x * 0.5 + 14.0
	return p.distance_to(c) <= r


## 语言切换：刷新字体与文字
func _on_locale_changed(_loc: String) -> void:
	_font = Loc.font()
	var all_labels: Array = [_name_label, _hp_label, _enemy_label, _buff_label, _prompt_label, _toast_label, _target_name, _target_hp_label, _ammo_label, _floor_label]
	for r in _rows:
		all_labels.append((r as Dictionary)["name_label"])
		all_labels.append((r as Dictionary)["hp_label"])
	for l in all_labels:
		if l != null:
			l.add_theme_font_override("font", _font)
	_refresh_floor_label()
	if _btn_attack != null:
		_btn_attack.add_theme_font_override("font", _font)
	for i in range(_skill_btns.size()):
		var sb := _skill_btns[i] as Button
		if sb != null:
			sb.add_theme_font_override("font", _font)
	if _enemy_label != null:
		_enemy_label.text = Loc.tf("combat.enemy_left", {"n": _enemy_count})
	# 3 个技能按钮：用槽位里的技能 id 按新语言重译名称（id 不变）
	for i in range(_skill_btn_slots.size()):
		if _skill_btn_slots[i] is Dictionary:
			var d: Dictionary = _skill_btn_slots[i]
			var sid := str(d.get("id", ""))
			if sid != "":
				d["name"] = _skill_display_name(sid)
	_skill_slot_text = ["", "", ""]
	_apply_skill_bar()
	if _target_text != "":
		_target_text = ""
		set_target(Loc.t("mon.mirror_shard.name"), maxi(_target_hp, 0), maxi(_target_max, 1))
	if not _party_data.is_empty():
		var rows: Array = []
		for d in _party_data:
			var dd: Dictionary = d
			rows.append({"id": dd.get("id", ""), "name": Loc.char_name(str(dd.get("id", ""))), "hp": int(dd.get("hp", 0)), "max_hp": int(dd.get("max_hp", 1))})
		set_party(rows)
