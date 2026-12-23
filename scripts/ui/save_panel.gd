class_name SavePanel
extends CanvasLayer
## 存档点面板（只在存档点交互时打开）：15 个槽位（列表可上下滑动），存档 / 读档；v1.8 增加明文导出 / 导入（带版本校验）

signal closed
signal save_requested(slot: int)
signal load_requested(slot: int)
signal export_requested(slot: int)
signal import_requested(slot: int, path: String)

const CARD_W := 716.0
const CARD_H := 112.0
const CARD_GAP := 12.0

var _root: Control = null
var _open := false
var _mode := "save"    # save / load
var _msg := ""
var _msg_ok := true
var _importing := false
var _import_selected := ""
var escape_blocked := false
var _scroll_node: ScrollContainer = null
var _scroll_node_key := ""
var _list_scroll_v := 0
var _import_scroll_v := 0


func _ready() -> void:
	layer = 38
	visible = false
	if not Loc.locale_changed.is_connected(_on_locale_changed):
		Loc.locale_changed.connect(_on_locale_changed)


func is_open() -> bool:
	return _open


func open(mode := "save", msg := "") -> void:
	_mode = mode
	_msg = msg
	_msg_ok = true
	_importing = false
	_import_selected = ""
	_open = true
	visible = true
	_rebuild()


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	_importing = false
	_import_selected = ""
	closed.emit()


func set_message(msg: String, ok := true) -> void:
	_msg = msg
	_msg_ok = ok
	if _open:
		_rebuild()


func finish_import(msg: String) -> void:
	_importing = false
	_import_selected = ""
	_msg = msg
	_msg_ok = true
	if _open:
		_rebuild()


func set_import_message(msg: String, ok: bool) -> void:
	_msg = msg
	_msg_ok = ok
	if _open:
		_rebuild()


func _on_locale_changed(_loc: String) -> void:
	if _open:
		_rebuild()


func _remember_scroll() -> void:
	if _scroll_node != null and is_instance_valid(_scroll_node):
		if _scroll_node_key == "import":
			_import_scroll_v = int(_scroll_node.scroll_vertical)
		elif _scroll_node_key == "list":
			_list_scroll_v = int(_scroll_node.scroll_vertical)
	_scroll_node = null
	_scroll_node_key = ""


func _restore_scroll(scroll: ScrollContainer, v: int) -> void:
	if v <= 0:
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(scroll) and scroll.is_inside_tree():
		scroll.scroll_vertical = v


func _style_scrollbar(scroll: ScrollContainer) -> void:
	var vs := scroll.get_v_scroll_bar()
	vs.custom_minimum_size = Vector2(14, 0)
	var sb_bg := StyleBoxFlat.new()
	sb_bg.bg_color = Color(0.1, 0.13, 0.2, 0.9)
	sb_bg.set_corner_radius_all(7)
	var sb_grab := StyleBoxFlat.new()
	sb_grab.bg_color = Color(0.55, 0.68, 0.92, 0.9)
	sb_grab.set_corner_radius_all(7)
	vs.add_theme_stylebox_override("scroll", sb_bg)
	vs.add_theme_stylebox_override("grabber", sb_grab)
	vs.add_theme_stylebox_override("grabber_highlight", sb_grab)
	vs.add_theme_stylebox_override("grabber_pressed", sb_grab)


func _rebuild() -> void:
	_remember_scroll()
	if _root != null:
		_root.queue_free()
	_root = Control.new()
	_root.name = "SaveRoot"
	_root.position = Vector2.ZERO
	_root.size = Vector2(1280, 720)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.58)
	dim.position = Vector2.ZERO
	dim.size = Vector2(1280, 720)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)

	var panel := UiKit.make_panel(_root, Vector2(230, 70), Vector2(820, 580))
	if _importing:
		_build_import_view(panel)
	else:
		_build_list_view(panel)


func _build_list_view(panel: Panel) -> void:
	UiKit.make_label(panel, Loc.t("save.title"), Vector2(40, 20), 38, Color(1, 1, 1), 400)
	UiKit.make_label(panel, Loc.t("save.tab_save" if _mode == "save" else "save.tab_load"), Vector2(600, 30), 24, UiKit.C_GOLD, 180, HORIZONTAL_ALIGNMENT_RIGHT)

	# 15 个槽位放进可上下滑动的列表（触摸拖动 / 滚轮 / 拖动右侧滚动条）
	var scroll := ScrollContainer.new()
	scroll.name = "SlotScroll"
	scroll.position = Vector2(40, 88)
	scroll.size = Vector2(740, 368)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.scroll_deadzone = 10
	scroll.add_theme_stylebox_override("panel", UiKit.panel_style(Color(0.035, 0.05, 0.09, 0.55), Color(0.28, 0.36, 0.54, 0.7), 10, 2))
	panel.add_child(scroll)
	_scroll_node = scroll
	_scroll_node_key = "list"
	_style_scrollbar(scroll)

	var list := VBoxContainer.new()
	list.name = "SlotList"
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	list.custom_minimum_size = Vector2(CARD_W, 0)
	list.add_theme_constant_override("separation", int(CARD_GAP))
	scroll.add_child(list)

	for s in range(1, SaveSystem.SLOTS + 1):
		var card := UiKit.make_panel(list, Vector2.ZERO, Vector2(CARD_W, CARD_H), Color(0.055, 0.075, 0.13, 0.92), Color(0.35, 0.45, 0.66, 0.8))
		card.name = "SlotCard_%d" % s
		card.custom_minimum_size = Vector2(CARD_W, CARD_H)
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		UiKit.make_label(card, Loc.tf("save.slot_fmt", {"n": s}), Vector2(20, 14), 26, Color(1, 1, 1), 200)
		var sum := SaveSystem.slot_summary(s)
		var empty := bool(sum.get("empty", true))
		var compatible := bool(sum.get("compatible", true))
		if empty:
			UiKit.make_label(card, Loc.t("save.empty"), Vector2(20, 54), 22, UiKit.C_DIM, 404)
		elif not compatible:
			var ekey := str(sum.get("error", "save.err_corrupt"))
			var eargs: Dictionary = sum.get("error_args", {})
			var etxt := Loc.t(ekey, eargs)
			UiKit.make_wrap_label(card, etxt, Vector2(20, 44), 18, Color(1.0, 0.58, 0.48), 404, 60)
			UiKit.make_label(card, str(sum.get("saved_at", "")), Vector2(20, 86), 15, UiKit.C_DIM, 404)
		else:
			var place := Loc.t(str(sum.get("place", "save.place.hall")))
			var line := Loc.tf("save.info_fmt", {"date": str(sum.get("date", "")), "place": place, "hp": int(sum.get("hp", 0))})
			UiKit.make_label(card, line, Vector2(20, 50), 22, UiKit.C_TEXT, 404)
			UiKit.make_label(card, str(sum.get("saved_at", "")), Vector2(20, 80), 16, UiKit.C_DIM, 404)

		var exp_b := UiKit.make_button(card, Loc.t("save.export"), Vector2(436, 30), Vector2(112, 52), 21)
		exp_b.disabled = empty
		exp_b.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click.ogg", -9.0)
			export_requested.emit(s))

		if _mode == "save":
			var b := UiKit.make_button(card, Loc.t("save.tab_save"), Vector2(560, 30), Vector2(140, 52), 24)
			b.pressed.connect(func() -> void:
				AudioManager.play_sfx("ui_confirm.ogg", -9.0)
				save_requested.emit(s))
		else:
			var b2 := UiKit.make_button(card, Loc.t("save.tab_load"), Vector2(560, 30), Vector2(140, 52), 24)
			b2.disabled = empty or not compatible
			b2.pressed.connect(func() -> void:
				AudioManager.play_sfx("ui_confirm.ogg", -9.0)
				load_requested.emit(s))

	_restore_scroll(scroll, _list_scroll_v)

	if _msg != "":
		UiKit.make_wrap_label(panel, _msg, Vector2(40, 458), 17, Color(0.55, 0.95, 0.65) if _msg_ok else Color(1.0, 0.55, 0.45), 740, 42)
	var imp_btn := UiKit.make_button(panel, Loc.t("save.import"), Vector2(436, 506), Vector2(170, 48), 23)
	imp_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		_importing = true
		_msg = ""
		_msg_ok = true
		_import_selected = ""
		_import_scroll_v = 0
		_rebuild())
	var close_btn := UiKit.make_button(panel, Loc.t("ui.common.close"), Vector2(620, 506), Vector2(160, 48), 24)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		close())


func _build_import_view(panel: Panel) -> void:
	UiKit.make_label(panel, Loc.t("save.import_title"), Vector2(40, 18), 34, Color(1, 1, 1), 500)
	UiKit.make_wrap_label(panel, Loc.t("save.import_hint"), Vector2(40, 58), 17, UiKit.C_DIM, 740, 42)
	UiKit.make_wrap_label(panel, Loc.tf("save.import_dir_fmt", {"path": SaveSystem.export_dir_display()}), Vector2(40, 104), 14, Color(0.62, 0.74, 0.92), 740, 24)

	var files := SaveSystem.list_export_files()
	var scroll := ScrollContainer.new()
	scroll.name = "ImportScroll"
	scroll.position = Vector2(40, 134)
	scroll.size = Vector2(740, 126)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.scroll_deadzone = 8
	scroll.add_theme_stylebox_override("panel", UiKit.panel_style(Color(0.04, 0.055, 0.1, 0.9), Color(0.35, 0.45, 0.66, 0.8), 8, 2))
	panel.add_child(scroll)
	_scroll_node = scroll
	_scroll_node_key = "import"
	_style_scrollbar(scroll)
	var list := VBoxContainer.new()
	list.name = "ImportList"
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	list.custom_minimum_size = Vector2(716, 0)
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)

	if files.is_empty():
		UiKit.make_wrap_label(list, Loc.t("save.import_empty"), Vector2.ZERO, 18, UiKit.C_DIM, 700, 50)
	else:
		for item_v in files:
			var item: Dictionary = item_v
			var pth := str(item.get("path", ""))
			var label := str(item.get("name", ""))
			var b := UiKit.make_button(list, label, Vector2.ZERO, Vector2(716, 42), 18, pth == _import_selected)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.pressed.connect(func() -> void:
				AudioManager.play_sfx("ui_click.ogg", -12.0)
				_import_selected = pth
				_msg = ""
				_msg_ok = true
				_rebuild())
	_restore_scroll(scroll, _import_scroll_v)

	var info_text := ""
	var info_col := UiKit.C_DIM
	if _import_selected == "":
		if not files.is_empty():
			info_text = Loc.t("save.import_pick_hint")
	else:
		var sel := {}
		for item_v in files:
			if item_v is Dictionary and str((item_v as Dictionary).get("path", "")) == _import_selected:
				sel = item_v
				break
		if sel.is_empty():
			info_text = Loc.t("save.import_pick_hint")
		elif not bool(sel.get("ok", false)):
			info_text = Loc.t(str(sel.get("error", "save.err_corrupt")), sel.get("error_args", {}))
			info_col = Color(1.0, 0.55, 0.45)
		else:
			var date_s := str(sel.get("date", ""))
			if date_s == "":
				date_s = "-"
			var gv := str(sel.get("game_version", ""))
			if gv == "":
				gv = "-"
			info_text = Loc.tf("save.import_file_info_fmt", {"date": date_s, "slot": int(sel.get("slot", 0)), "game": gv, "save_v": int(sel.get("save_version", 1))})
			info_col = UiKit.C_TEXT
	if info_text != "":
		UiKit.make_wrap_label(panel, info_text, Vector2(40, 262), 17, info_col, 740, 26)

	# 导入目标槽位：15 个按钮按 5 列 × 3 行排布（全部可见）
	var dest_box := UiKit.make_panel(panel, Vector2(40, 292), Vector2(740, 148), Color(0.035, 0.05, 0.09, 0.55), Color(0.28, 0.36, 0.54, 0.7))
	var grid := GridContainer.new()
	grid.name = "ImportSlotGrid"
	grid.columns = 5
	grid.position = Vector2(14, 10)
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	dest_box.add_child(grid)
	for s in range(1, SaveSystem.SLOTS + 1):
		var btn := UiKit.make_button(grid, Loc.tf("save.import_slot_fmt", {"n": s}), Vector2.ZERO, Vector2(136, 38), 19)
		btn.name = "ImportSlotBtn_%d" % s
		btn.custom_minimum_size = Vector2(136, 38)
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click.ogg", -9.0)
			if _import_selected == "":
				_msg = Loc.t("save.import_pick_hint")
				_msg_ok = false
				_rebuild()
				return
			import_requested.emit(s, _import_selected))

	if _msg != "":
		UiKit.make_wrap_label(panel, _msg, Vector2(40, 446), 18, Color(0.55, 0.95, 0.65) if _msg_ok else Color(1.0, 0.55, 0.45), 740, 40)
	var refresh_btn := UiKit.make_button(panel, Loc.t("save.import_refresh"), Vector2(40, 496), Vector2(170, 48), 22)
	refresh_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		_msg = ""
		_msg_ok = true
		_import_scroll_v = 0
		_scroll_node_key = ""   # 不把当前滚动位置记回去（刷新回到顶部）
		_import_selected = ""
		_rebuild())
	var back_btn := UiKit.make_button(panel, Loc.t("ui.common.back"), Vector2(620, 496), Vector2(160, 48), 24)
	back_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		_importing = false
		_import_selected = ""
		_msg = ""
		_msg_ok = true
		_rebuild())


func _input(event: InputEvent) -> void:
	if not _open or escape_blocked:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if _importing:
			_importing = false
			_import_selected = ""
			_msg = ""
			_msg_ok = true
			_rebuild()
		else:
			close()
		get_viewport().set_input_as_handled()
