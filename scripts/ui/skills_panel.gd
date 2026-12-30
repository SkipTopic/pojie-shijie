class_name SkillsPanel
extends CanvasLayer
## 技能设置面板（状态面板 → 技能设置）
##  - 左侧：全部 6 个技能（已解锁正常显示，未解锁显示 Lv.n 解锁；已装配的显示「按钮 N」）
##  - 中间：名称 / 类型 / 描述 / 数值 / 解锁等级 / 3 个技能按钮槽位（点击把当前技能装到对应按钮；已装到别处会自动交换）
##  - 右侧：分类窄栏（主动 / 被动 / 生活）与右上「返回」
##  - 右下角的 3 个技能按钮（Btn_skill1/2/3）读取 GameState.skill_slots

signal closed

const C_BOX := Color(0.055, 0.075, 0.13, 0.94)
const C_BOX_BORDER := Color(0.35, 0.45, 0.66, 0.85)
const CATS := ["active", "passive", "life"]

var _root: Control = null
var _open := false
var _cat := "active"
var _selected := "parry"


func _ready() -> void:
	layer = 38
	visible = false
	if not Loc.locale_changed.is_connected(_on_locale_changed):
		Loc.locale_changed.connect(_on_locale_changed)


func is_open() -> bool:
	return _open


func open() -> void:
	_open = true
	visible = true
	_cat = "active"
	var slots := _slots()
	_selected = str(GameState.skill_slot_id(0))
	if _selected == "" or not slots.has(_selected):
		_selected = str(slots[0]) if not slots.is_empty() else ""
	_rebuild()


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	closed.emit()


func _on_locale_changed(_loc: String) -> void:
	if _open:
		_rebuild()


func _slots() -> Array:
	if _cat != "active":
		return []
	var out: Array = []
	for id_v in GameState.skill_ids():
		out.append(str(id_v))
	return out


func _on_select_skill(id: String) -> void:
	if id == _selected:
		return
	_selected = id
	AudioManager.play_sfx("ui_click.ogg", -12.0)
	_rebuild()


## 把当前选中的技能装到第 slot 个技能按钮（0/1/2）；已在别的按钮会自动交换
func _on_assign_slot(slot: int) -> void:
	if _selected == "":
		return
	if GameState.set_skill_slot(slot, _selected):
		AudioManager.play_sfx("ui_confirm.ogg", -9.0)
	else:
		AudioManager.play_sfx("ui_error.ogg", -10.0)
	_rebuild()


func _on_cat(cat: String) -> void:
	if cat == _cat:
		return
	_cat = cat
	_selected = ""
	if _cat == "active":
		var slots := _slots()
		for sid_v in GameState.skill_slots_effective():
			var sid := str(sid_v)
			if sid != "" and slots.has(sid):
				_selected = sid
				break
		if _selected == "" and not slots.is_empty():
			_selected = str(slots[0])
	AudioManager.play_sfx("ui_click.ogg", -12.0)
	_rebuild()


func _skill_name_fsize(nm: String) -> int:
	if nm.length() <= 4:
		return 18
	if nm.length() <= 8:
		return 15
	return 13


func _rebuild() -> void:
	if _root != null:
		_root.queue_free()
	_root = Control.new()
	_root.name = "SkillsRoot"
	_root.position = Vector2.ZERO
	_root.size = Vector2(1280, 720)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.035, 0.82)
	dim.position = Vector2.ZERO
	dim.size = Vector2(1280, 720)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)

	if not CATS.has(_cat):
		_cat = "active"
	var slots := _slots()
	if _cat == "active":
		if _selected == "" or not slots.has(_selected):
			_selected = ""
			for sid_v in GameState.skill_slots_effective():
				var sid := str(sid_v)
				if sid != "" and slots.has(sid):
					_selected = sid
					break
			if _selected == "" and not slots.is_empty():
				_selected = str(slots[0])
	else:
		_selected = ""

	var eff_slots: Array = GameState.skill_slots_effective()

	# 左侧：技能条目（6 个，每项 88 高 + 6 间距）
	var list_panel := UiKit.make_panel(_root, Vector2(36, 40), Vector2(530, 640), C_BOX, C_BOX_BORDER)
	list_panel.name = "SkillList"
	if slots.is_empty():
		UiKit.make_label(list_panel, Loc.t("ui.skills.empty"), Vector2(0, 280), 26, UiKit.C_DIM, 530, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		for i in slots.size():
			var row_id := str(slots[i])
			var row_unlocked := bool(GameState.skill_unlocked(row_id))
			var b := UiKit.make_button(list_panel, Loc.t("skill." + row_id + ".name"), Vector2(25.0, 24.0 + float(i) * 94.0), Vector2(480, 88), 24, row_id == _selected)
			b.name = "SkillRow_" + row_id
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.clip_text = true
			if not row_unlocked:
				b.add_theme_color_override("font_color", Color(0.62, 0.68, 0.8))
			b.pressed.connect(func() -> void: _on_select_skill(row_id))
			if not row_unlocked:
				var row_def := GameState.skill_def(row_id)
				UiKit.make_label(b, Loc.tf("ui.skills.unlock_level_fmt", {"n": int(row_def.get("unlock_level", 1))}), Vector2(250, 30), 15, Color(0.62, 0.68, 0.8), 210, HORIZONTAL_ALIGNMENT_RIGHT)
			else:
				var eq_slot := eff_slots.find(row_id)
				if eq_slot >= 0:
					UiKit.make_label(b, Loc.tf("ui.skills.equipped_slot_fmt", {"n": eq_slot + 1}), Vector2(250, 30), 17, UiKit.C_GOLD, 210, HORIZONTAL_ALIGNMENT_RIGHT)
				else:
					UiKit.make_label(b, Loc.t("ui.skills.not_equipped"), Vector2(250, 30), 16, Color(0.6, 0.66, 0.8), 210, HORIZONTAL_ALIGNMENT_RIGHT)

	# 中间：详情
	var detail := UiKit.make_panel(_root, Vector2(584, 40), Vector2(490, 640), C_BOX, C_BOX_BORDER)
	detail.name = "SkillDetail"
	if _selected == "":
		UiKit.make_label(detail, Loc.t("ui.skills.empty"), Vector2(0, 280), 26, UiKit.C_DIM, 490, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var cur_id := _selected
		var cur_def := GameState.skill_def(cur_id)
		var cur_unlocked := bool(GameState.skill_unlocked(cur_id))
		UiKit.make_label(detail, Loc.t("skill." + cur_id + ".name"), Vector2(28, 24), 36, Color(1, 1, 1), 430)
		UiKit.make_label(detail, Loc.t("ui.skills.cat." + _cat), Vector2(28, 74), 20, UiKit.C_DIM, 430)
		UiKit.make_wrap_label(detail, Loc.t("skill." + cur_id + ".desc"), Vector2(28, 114), 24, UiKit.C_TEXT, 434, 190)
		var sk := "skill." + cur_id + ".stats"
		if Loc.has_key(sk):
			UiKit.make_wrap_label(detail, Loc.t(sk), Vector2(28, 314), 21, UiKit.C_GOLD, 434, 110)
		var ul := Loc.tf("ui.skills.unlock_level_fmt", {"n": int(cur_def.get("unlock_level", 1))})
		UiKit.make_label(detail, ul, Vector2(28, 434), 19, Color(0.7, 0.9, 0.72) if cur_unlocked else Color(0.7, 0.74, 0.85), 434)
		if not cur_unlocked:
			UiKit.make_label(detail, Loc.t("ui.skills.locked"), Vector2(28, 488), 24, Color(1.0, 0.72, 0.45), 434)
		else:
			UiKit.make_label(detail, Loc.t("ui.skills.assign_label"), Vector2(28, 474), 18, UiKit.C_DIM, 434)
			var cur_eq := eff_slots.find(cur_id)
			for si in GameState.SKILL_SLOT_COUNT:
				var bx := 28.0 + float(si) * 148.0
				var slot_btn := UiKit.make_button(detail, "", Vector2(bx, 502), Vector2(138, 76), 16, cur_eq == si)
				slot_btn.name = "Btn_Slot_%d" % (si + 1)
				slot_btn.pressed.connect(func() -> void: _on_assign_slot(si))
				UiKit.make_label(slot_btn, Loc.tf("ui.skills.slot_btn_fmt", {"n": si + 1}), Vector2(0, 7), 15, Color(0.72, 0.8, 0.94), 138, HORIZONTAL_ALIGNMENT_CENTER)
				var occ_id := str(eff_slots[si])
				var occ_name := Loc.t("ui.common.empty") if occ_id == "" else Loc.t("skill." + occ_id + ".name")
				var occ_col := UiKit.C_GOLD if cur_eq == si else UiKit.C_TEXT
				UiKit.make_label(slot_btn, occ_name, Vector2(0, 34), _skill_name_fsize(occ_name), occ_col, 138, HORIZONTAL_ALIGNMENT_CENTER)
			UiKit.make_wrap_label(detail, Loc.t("ui.skills.assign_hint"), Vector2(28, 590), 16, Color(0.58, 0.65, 0.8), 434, 44)

	# 右侧：分类窄栏 + 返回
	var side := UiKit.make_panel(_root, Vector2(1112, 126), Vector2(118, 554), C_BOX, C_BOX_BORDER)
	for i in CATS.size():
		var cat := str(CATS[i])
		var cb := UiKit.make_button(side, Loc.t("ui.skills.cat." + cat), Vector2(10, 16.0 + i * 74.0), Vector2(98, 60), 21, cat == _cat)
		cb.name = "Cat_" + cat
		cb.pressed.connect(func() -> void: _on_cat(cat))

	var back := UiKit.make_button(_root, Loc.t("ui.common.back"), Vector2(1096, 40), Vector2(150, 62), 28)
	back.name = "BtnBack"
	back.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		close())


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
