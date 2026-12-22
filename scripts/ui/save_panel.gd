class_name SavePanel
extends CanvasLayer
## 存档点面板（只在存档点交互时打开）：3 个槽位，存档 / 读档；v1.8 增加明文导出 / 导入（带版本校验）

signal closed
signal save_requested(slot: int)
signal load_requested(slot: int)
signal export_requested(slot: int)
signal import_requested(slot: int, text: String)

var _root: Control = null
var _open := false
var _mode := "save"    # save / load
var _msg := ""
var _msg_ok := true
var _importing := false
var _import_text := ""
var _import_edit: TextEdit = null
var escape_blocked := false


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
	_import_text = ""
	_open = true
	visible = true
	_rebuild()


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	_importing = false
	_import_edit = null
	closed.emit()


func set_message(msg: String, ok := true) -> void:
	_msg = msg
	_msg_ok = ok
	if _open:
		_rebuild()


func finish_import(msg: String) -> void:
	_importing = false
	_import_edit = null
	_import_text = ""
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


func _rebuild() -> void:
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

	for s in range(1, SaveSystem.SLOTS + 1):
		var y := 92.0 + (s - 1) * 128.0
		var card := UiKit.make_panel(panel, Vector2(40, y), Vector2(740, 112), Color(0.055, 0.075, 0.13, 0.92), Color(0.35, 0.45, 0.66, 0.8))
		UiKit.make_label(card, Loc.tf("save.slot_fmt", {"n": s}), Vector2(20, 14), 26, Color(1, 1, 1), 200)
		var sum := SaveSystem.slot_summary(s)
		var empty := bool(sum.get("empty", true))
		var compatible := bool(sum.get("compatible", true))
		if empty:
			UiKit.make_label(card, Loc.t("save.empty"), Vector2(20, 54), 22, UiKit.C_DIM, 410)
		elif not compatible:
			var ekey := str(sum.get("error", "save.err_corrupt"))
			var eargs: Dictionary = sum.get("error_args", {})
			var etxt := Loc.t(ekey, eargs)
			UiKit.make_wrap_label(card, etxt, Vector2(20, 44), 18, Color(1.0, 0.58, 0.48), 414, 60)
			UiKit.make_label(card, str(sum.get("saved_at", "")), Vector2(20, 86), 15, UiKit.C_DIM, 410)
		else:
			var place := Loc.t(str(sum.get("place", "save.place.hall")))
			var line := Loc.tf("save.info_fmt", {"date": str(sum.get("date", "")), "place": place, "hp": int(sum.get("hp", 0))})
			UiKit.make_label(card, line, Vector2(20, 50), 22, UiKit.C_TEXT, 414)
			UiKit.make_label(card, str(sum.get("saved_at", "")), Vector2(20, 80), 16, UiKit.C_DIM, 410)

		var exp_b := UiKit.make_button(card, Loc.t("save.export"), Vector2(448, 30), Vector2(120, 52), 22)
		exp_b.disabled = empty
		exp_b.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click.ogg", -9.0)
			export_requested.emit(s))

		if _mode == "save":
			var b := UiKit.make_button(card, Loc.t("save.tab_save"), Vector2(582, 30), Vector2(140, 52), 24)
			b.pressed.connect(func() -> void:
				AudioManager.play_sfx("ui_confirm.ogg", -9.0)
				save_requested.emit(s))
		else:
			var b2 := UiKit.make_button(card, Loc.t("save.tab_load"), Vector2(582, 30), Vector2(140, 52), 24)
			b2.disabled = empty or not compatible
			b2.pressed.connect(func() -> void:
				AudioManager.play_sfx("ui_confirm.ogg", -9.0)
				load_requested.emit(s))

	if _msg != "":
		UiKit.make_wrap_label(panel, _msg, Vector2(40, 462), 19, Color(0.55, 0.95, 0.65) if _msg_ok else Color(1.0, 0.55, 0.45), 740, 32)
	var imp_btn := UiKit.make_button(panel, Loc.t("save.import"), Vector2(436, 498), Vector2(170, 50), 23)
	imp_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		_importing = true
		_msg = ""
		_msg_ok = true
		_import_text = ""
		var clip := DisplayServer.clipboard_get().strip_edges()
		if clip.begins_with("{") and (clip.contains("\"format\"") or clip.contains("\"game\"")):
			_import_text = clip
		_rebuild())
	var close_btn := UiKit.make_button(panel, Loc.t("ui.common.close"), Vector2(620, 498), Vector2(160, 50), 24)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		close())


func _build_import_view(panel: Panel) -> void:
	UiKit.make_label(panel, Loc.t("save.import_title"), Vector2(40, 18), 34, Color(1, 1, 1), 500)
	UiKit.make_wrap_label(panel, Loc.t("save.import_hint"), Vector2(40, 62), 18, UiKit.C_DIM, 740, 46)

	var edit := TextEdit.new()
	edit.name = "ImportText"
	edit.position = Vector2(40, 114)
	edit.size = Vector2(740, 194)
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.add_theme_font_override("font", Loc.font())
	edit.add_theme_font_size_override("font_size", 16)
	edit.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	edit.add_theme_stylebox_override("normal", UiKit.panel_style(Color(0.04, 0.055, 0.1, 0.96), Color(0.35, 0.45, 0.66, 0.85), 8, 2))
	edit.add_theme_stylebox_override("focus", UiKit.panel_style(Color(0.05, 0.07, 0.12, 0.98), Color(0.6, 0.78, 1.0, 0.95), 8, 2))
	edit.text = _import_text
	panel.add_child(edit)
	_import_edit = edit
	edit.text_changed.connect(func() -> void:
		if _import_edit != null:
			_import_text = _import_edit.text)

	var paste_btn := UiKit.make_button(panel, Loc.t("save.import_paste"), Vector2(40, 318), Vector2(190, 44), 21)
	paste_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		var clip := DisplayServer.clipboard_get().strip_edges()
		if clip == "":
			_msg = Loc.t("save.err_import_empty")
			_msg_ok = false
			_rebuild()
			return
		_import_text = clip
		_msg = ""
		_msg_ok = true
		_rebuild())

	for s in range(1, SaveSystem.SLOTS + 1):
		var btn := UiKit.make_button(panel, Loc.tf("save.import_to_fmt", {"n": s}), Vector2(40 + (s - 1) * 248, 374), Vector2(228, 46), 21)
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click.ogg", -9.0)
			var text := _import_edit.text if _import_edit != null else _import_text
			_import_text = text
			if text.strip_edges() == "":
				_msg = Loc.t("save.err_import_empty")
				_msg_ok = false
				_rebuild()
				return
			import_requested.emit(s, text))

	if _msg != "":
		UiKit.make_wrap_label(panel, _msg, Vector2(40, 430), 18, Color(0.55, 0.95, 0.65) if _msg_ok else Color(1.0, 0.55, 0.45), 740, 56)
	var back_btn := UiKit.make_button(panel, Loc.t("ui.common.back"), Vector2(620, 500), Vector2(160, 50), 24)
	back_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		_importing = false
		_import_edit = null
		_msg = ""
		_msg_ok = true
		_rebuild())


func _input(event: InputEvent) -> void:
	if not _open or escape_blocked:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if _importing:
			_importing = false
			_import_edit = null
			_msg = ""
			_msg_ok = true
			_rebuild()
		else:
			close()
		get_viewport().set_input_as_handled()
