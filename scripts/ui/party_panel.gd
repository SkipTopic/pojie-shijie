class_name PartyPanel
extends CanvasLayer
## 镜中大厅「队伍编成」面板：从可选队友中选择最多 2 名上阵（入存档；镜界战斗读取所选队友）

signal closed

const C_BOX := Color(0.055, 0.075, 0.13, 0.94)
const C_BOX_BORDER := Color(0.35, 0.45, 0.66, 0.85)

var _root: Control = null
var _open := false
var _picked: Array = []
var _msg := ""
var _msg_ok := true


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
	_picked = GameState.party_ids_effective().duplicate()
	_msg = ""
	_msg_ok = true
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


func _rebuild() -> void:
	if _root != null:
		_root.queue_free()
	_root = Control.new()
	_root.name = "PartyRoot"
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

	var panel := UiKit.make_panel(_root, Vector2(120, 54), Vector2(1040, 612), C_BOX, C_BOX_BORDER)
	UiKit.make_label(panel, Loc.t("ui.party.title"), Vector2(40, 18), 34, Color(0.95, 0.97, 1.0), 500)
	UiKit.make_wrap_label(panel, Loc.t("ui.party.hint"), Vector2(40, 64), 19, UiKit.C_DIM, 900, 48)

	var ids: Array = GameState.party_available_ids()
	var n := ids.size()
	var gap := 14.0 if n >= 4 else 22.0
	var card_w := minf(306.0, (960.0 - gap * float(maxi(0, n - 1))) / float(maxi(1, n)))
	var narrow := card_w < 280.0
	var x0 := 40.0
	for i in ids.size():
		var id := str(ids[i])
		var in_party := _picked.has(id)
		var card := UiKit.make_panel(panel, Vector2(x0 + i * (card_w + gap), 122), Vector2(card_w, 396),
			Color(0.07, 0.1, 0.17, 0.95),
			Color(1.0, 0.88, 0.55, 0.95) if in_party else Color(0.35, 0.45, 0.66, 0.8))
		var prof := GameState.char_profile(id)
		var wid := str(GameState.weapon_of(id))
		var wname := Loc.t("weapon." + wid + ".name") if wid != "" else Loc.t("ui.common.none")
		var aid := str(GameState.armor_of(id))
		var aname := Loc.t("armor." + aid + ".name") if aid != "" else Loc.t("ui.common.none")
		var hp_txt := str(prof.hp_text)
		var toggle_pos := Vector2(26, 346)
		var toggle_sz := Vector2(card_w - 52.0, 42)
		var toggle_fs := 21
		var pv := CharPreview.new()
		if narrow:
			# 4 人（陆昭入队后）窄卡布局：名字/等级一行，数值分两行，防溢出
			UiKit.make_label(card, str(prof.name), Vector2(16, 12), 22, Color(1.0, 0.93, 0.7) if in_party else Color(0.94, 0.96, 1.0), card_w - 100.0)
			UiKit.make_label(card, Loc.tf("ui.teammates.lv_fmt", {"n": int(prof.lv)}), Vector2(card_w - 84.0, 16), 17, UiKit.C_GOLD, 68.0, HORIZONTAL_ALIGNMENT_RIGHT)
			pv.setup(GameState.char_model_path(id), Vector2(card_w - 32.0, 180.0), "bust", true, 0.0, 0.0, 0.0)
			pv.position = Vector2(16, 52)
			UiKit.make_label(card, Loc.t("ui.teammates.hp") + " " + hp_txt, Vector2(16, 236), 15, UiKit.C_TEXT, card_w - 32.0)
			UiKit.make_label(card, Loc.t("ui.teammates.atk") + " %d" % int(prof.atk), Vector2(16, 257), 15, UiKit.C_TEXT, card_w - 32.0)
			UiKit.make_label(card, Loc.t("ui.teammates.def") + " %d" % int(prof.def), Vector2(16, 277), 15, UiKit.C_TEXT, card_w - 32.0)
			UiKit.make_label(card, Loc.tf("ui.party.weapon_fmt", {"name": wname}), Vector2(16, 299), 14, Color(0.82, 0.88, 1.0), card_w - 32.0)
			UiKit.make_label(card, Loc.tf("ui.party.armor_fmt", {"name": aname}), Vector2(16, 318), 14, Color(0.82, 0.88, 1.0), card_w - 32.0)
			toggle_pos = Vector2(20, 344)
			toggle_sz = Vector2(card_w - 40.0, 42)
			toggle_fs = 19
		else:
			UiKit.make_label(card, str(prof.name), Vector2(18, 12), 26, Color(1.0, 0.93, 0.7) if in_party else Color(0.94, 0.96, 1.0), 180)
			UiKit.make_label(card, Loc.tf("ui.teammates.lv_fmt", {"n": int(prof.lv)}), Vector2(180, 16), 20, UiKit.C_GOLD, 108, HORIZONTAL_ALIGNMENT_RIGHT)
			pv.setup(GameState.char_model_path(id), Vector2(card_w - 36.0, 196.0), "bust", true, 0.0, 0.0, 0.0)
			pv.position = Vector2(18, 54)
			UiKit.make_label(card, Loc.t("ui.teammates.hp") + "  " + hp_txt, Vector2(18, 256), 17, UiKit.C_TEXT, 270)
			UiKit.make_label(card, Loc.t("ui.teammates.atk") + "  %d    %s  %d" % [int(prof.atk), Loc.t("ui.teammates.def"), int(prof.def)], Vector2(18, 278), 17, UiKit.C_TEXT, 270)
			UiKit.make_label(card, Loc.tf("ui.party.weapon_fmt", {"name": wname}), Vector2(18, 302), 16, Color(0.82, 0.88, 1.0), 270)
			UiKit.make_label(card, Loc.tf("ui.party.armor_fmt", {"name": aname}), Vector2(18, 324), 16, Color(0.82, 0.88, 1.0), 270)
		card.add_child(pv)
		var toggle := UiKit.make_button(card, Loc.t("ui.party.on") if in_party else Loc.t("ui.party.off"), toggle_pos, toggle_sz, toggle_fs, in_party)
		toggle.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click.ogg", -10.0)
			if _picked.has(id):
				_picked.erase(id)
				_msg = ""
				_msg_ok = true
			elif _picked.size() >= 2:
				_msg = Loc.t("ui.party.max_msg")
				_msg_ok = false
				AudioManager.play_sfx("ui_error.ogg", -10.0)
			else:
				_picked.append(id)
				_msg = ""
				_msg_ok = true
			_rebuild())

	if _msg != "":
		UiKit.make_label(panel, _msg, Vector2(40, 532), 22, Color(0.55, 0.95, 0.65) if _msg_ok else Color(1.0, 0.55, 0.45), 640)
	var cur_names: Array = []
	for id_v in _picked:
		cur_names.append(Loc.char_name(str(id_v)))
	UiKit.make_label(panel, Loc.tf("ui.party.current_fmt", {"names": Loc.t("ui.common.list_sep").join(cur_names)}), Vector2(40, 562), 20, UiKit.C_GOLD, 640)

	var cancel_btn := UiKit.make_button(panel, Loc.t("ui.common.back"), Vector2(720, 534), Vector2(140, 52), 24)
	cancel_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		close())
	var ok_btn := UiKit.make_button(panel, Loc.t("ui.common.yes"), Vector2(876, 534), Vector2(124, 52), 24, true)
	ok_btn.pressed.connect(func() -> void:
		if _picked.is_empty():
			_msg = Loc.t("ui.party.min_msg")
			_msg_ok = false
			AudioManager.play_sfx("ui_error.ogg", -10.0)
			_rebuild()
			return
		GameState.set_party(_picked)
		AudioManager.play_sfx("ui_confirm.ogg", -9.0)
		close())


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
