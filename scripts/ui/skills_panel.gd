class_name SkillsPanel
extends CanvasLayer
## 技能面板（状态面板 → 技能，v1.20）
##  - 左侧：全部 6 个技能（已解锁正常显示，未解锁显示 Lv.n 解锁；可点开查看详情）
##  - 中间：名称 / 类型 / 描述 / 数值 / 解锁等级 / 设为当前技能
##  - 右侧：分类窄栏（主动 / 被动 / 生活）与右上「返回」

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
	_selected = str(GameState.active_skill)
	var slots := _slots()
	if not slots.has(_selected):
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


func _on_set_active(id: String) -> void:
	if GameState.set_active_skill(id):
		_selected = id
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
		if slots.has(str(GameState.active_skill)):
			_selected = str(GameState.active_skill)
		elif not slots.is_empty():
			_selected = str(slots[0])
	AudioManager.play_sfx("ui_click.ogg", -12.0)
	_rebuild()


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
			var cur := str(GameState.active_skill)
			if slots.has(cur):
				_selected = cur
			elif not slots.is_empty():
				_selected = str(slots[0])
			else:
				_selected = ""
	else:
		_selected = ""

	# 左侧：技能条目（6 个，每项 88 高 + 6 间距）
	var list_panel := UiKit.make_panel(_root, Vector2(36, 40), Vector2(530, 640), C_BOX, C_BOX_BORDER)
	list_panel.name = "SkillList"
	if slots.is_empty():
		UiKit.make_label(list_panel, Loc.t("ui.skills.empty"), Vector2(0, 280), 26, UiKit.C_DIM, 530, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var active_id := str(GameState.active_skill)
		for i in slots.size():
			var row_id := str(slots[i])
			var row_unlocked := bool(GameState.skill_unlocked(row_id))
			var row_is_cur := active_id == row_id
			var b := UiKit.make_button(list_panel, Loc.t("skill." + row_id + ".name"), Vector2(25.0, 24.0 + float(i) * 94.0), Vector2(480, 88), 24, row_id == _selected)
			b.name = "SkillRow_" + row_id
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.clip_text = true
			if not row_unlocked:
				b.add_theme_color_override("font_color", Color(0.62, 0.68, 0.8))
			b.pressed.connect(func() -> void: _on_select_skill(row_id))
			if not row_unlocked:
				var row_def := GameState.skill_def(row_id)
				UiKit.make_label(b, Loc.tf("ui.skills.unlock_level_fmt", {"n": int(row_def.get("unlock_level", 1))}), Vector2(260, 30), 15, Color(0.62, 0.68, 0.8), 200, HORIZONTAL_ALIGNMENT_RIGHT)
			elif row_is_cur:
				UiKit.make_label(b, Loc.t("ui.skills.current_skill"), Vector2(260, 30), 15, UiKit.C_GOLD, 200, HORIZONTAL_ALIGNMENT_RIGHT)

	# 中间：详情
	var detail := UiKit.make_panel(_root, Vector2(584, 40), Vector2(490, 640), C_BOX, C_BOX_BORDER)
	detail.name = "SkillDetail"
	if _selected == "":
		UiKit.make_label(detail, Loc.t("ui.skills.empty"), Vector2(0, 280), 26, UiKit.C_DIM, 490, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var cur_id := _selected
		var cur_def := GameState.skill_def(cur_id)
		var cur_unlocked := bool(GameState.skill_unlocked(cur_id))
		var cur_is_active := str(GameState.active_skill) == cur_id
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
		elif cur_is_active:
			UiKit.make_label(detail, Loc.t("ui.skills.current_skill"), Vector2(28, 488), 26, UiKit.C_GOLD, 434)
		else:
			var set_btn := UiKit.make_button(detail, Loc.t("ui.skills.set_active"), Vector2(28, 484), Vector2(240, 54), 22)
			set_btn.name = "Btn_SetActive"
			set_btn.pressed.connect(func() -> void: _on_set_active(cur_id))
		if cur_unlocked and not cur_is_active:
			UiKit.make_label(detail, Loc.t("ui.skills.active_hint"), Vector2(28, 566), 17, Color(0.55, 0.62, 0.78), 434)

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
