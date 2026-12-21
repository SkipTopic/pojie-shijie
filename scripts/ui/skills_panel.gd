class_name SkillsPanel
extends CanvasLayer
## 技能面板（按手绘「技能面板」示意图）：左侧 4 个技能条目 + 中间大详情区 + 右侧分类窄栏与右上「返回」
## 目前只展示基础战斗动作（挥刀 / 震刀），其余槽位为空（技能系统后续再扩展）

signal closed

const C_BOX := Color(0.055, 0.075, 0.13, 0.94)
const C_BOX_BORDER := Color(0.35, 0.45, 0.66, 0.85)
const CATS := ["active", "passive", "life"]
const ACTIVE_SKILLS := ["slash", "parry"]

var _root: Control = null
var _open := false
var _cat := "active"
var _selected := "slash"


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
	if _cat == "active":
		return ["slash", "parry", "", ""]
	return ["", "", "", ""]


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

	var slots := _slots()
	if not slots.has(_selected):
		_selected = str(slots[0])

	# 左侧：4 个技能条目
	var list_panel := UiKit.make_panel(_root, Vector2(36, 40), Vector2(530, 640), C_BOX, C_BOX_BORDER)
	for i in 4:
		var sid := str(slots[i])
		var text := Loc.t("ui.skills." + sid + ".name") if sid != "" else Loc.t("ui.skills.slot_empty")
		var b := UiKit.make_button(list_panel, text, Vector2(25, 24.0 + i * 118.0), Vector2(480, 100), 28, sid != "" and sid == _selected)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if sid != "":
			b.pressed.connect(func() -> void:
				_selected = sid
				AudioManager.play_sfx("ui_click.ogg", -12.0)
				_rebuild())
		else:
			b.disabled = true

	# 中间：详情
	var detail := UiKit.make_panel(_root, Vector2(584, 40), Vector2(490, 640), C_BOX, C_BOX_BORDER)
	if _selected == "":
		UiKit.make_label(detail, Loc.t("ui.skills.empty"), Vector2(0, 280), 26, UiKit.C_DIM, 490, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		UiKit.make_label(detail, Loc.t("ui.skills." + _selected + ".name"), Vector2(28, 24), 36, Color(1, 1, 1), 430)
		UiKit.make_label(detail, Loc.t("ui.skills.cat." + _cat), Vector2(28, 74), 20, UiKit.C_DIM, 430)
		UiKit.make_wrap_label(detail, Loc.t("ui.skills." + _selected + ".desc"), Vector2(28, 116), 24, UiKit.C_TEXT, 434, 240)
		UiKit.make_wrap_label(detail, Loc.t("ui.skills." + _selected + ".stats"), Vector2(28, 420), 21, UiKit.C_GOLD, 434, 120)
		UiKit.make_label(detail, Loc.t("ui.skills.hint"), Vector2(28, 580), 18, Color(0.55, 0.62, 0.78), 434)

	# 右侧：分类窄栏 + 返回
	var side := UiKit.make_panel(_root, Vector2(1112, 126), Vector2(118, 554), C_BOX, C_BOX_BORDER)
	for i in CATS.size():
		var cat := str(CATS[i])
		var cb := UiKit.make_button(side, Loc.t("ui.skills.cat." + cat), Vector2(10, 16.0 + i * 74.0), Vector2(98, 60), 21, cat == _cat)
		cb.pressed.connect(func() -> void:
			_cat = cat
			_selected = str(_slots()[0]) if str(_slots()[0]) != "" else ""
			AudioManager.play_sfx("ui_click.ogg", -12.0)
			_rebuild())

	var back := UiKit.make_button(_root, Loc.t("ui.common.back"), Vector2(1096, 40), Vector2(150, 62), 28)
	back.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		close())


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
