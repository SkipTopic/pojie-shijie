class_name SavePanel
extends CanvasLayer
## 存档点面板（只在存档点交互时打开）：3 个槽位，存档 / 读档

signal closed
signal save_requested(slot: int)
signal load_requested(slot: int)

var _root: Control = null
var _open := false
var _mode := "save"    # save / load
var _msg := ""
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
	UiKit.make_label(panel, Loc.t("save.title"), Vector2(40, 20), 38, Color(1, 1, 1), 400)
	UiKit.make_label(panel, Loc.t("save.tab_save" if _mode == "save" else "save.tab_load"), Vector2(600, 30), 24, UiKit.C_GOLD, 180, HORIZONTAL_ALIGNMENT_RIGHT)

	for s in range(1, SaveSystem.SLOTS + 1):
		var y := 92.0 + (s - 1) * 128.0
		var card := UiKit.make_panel(panel, Vector2(40, y), Vector2(740, 112), Color(0.055, 0.075, 0.13, 0.92), Color(0.35, 0.45, 0.66, 0.8))
		UiKit.make_label(card, Loc.tf("save.slot_fmt", {"n": s}), Vector2(20, 14), 26, Color(1, 1, 1), 200)
		var sum := SaveSystem.slot_summary(s)
		if bool(sum.get("empty", true)):
			UiKit.make_label(card, Loc.t("save.empty"), Vector2(20, 54), 22, UiKit.C_DIM, 480)
		else:
			var place := Loc.t(str(sum.get("place", "save.place.hall")))
			var line := Loc.tf("save.info_fmt", {"date": str(sum.get("date", "")), "place": place, "hp": int(sum.get("hp", 0))})
			UiKit.make_label(card, line, Vector2(20, 50), 22, UiKit.C_TEXT, 500)
			UiKit.make_label(card, str(sum.get("saved_at", "")), Vector2(20, 80), 16, UiKit.C_DIM, 500)
		if _mode == "save":
			var b := UiKit.make_button(card, Loc.t("save.tab_save"), Vector2(580, 30), Vector2(140, 52), 24)
			b.pressed.connect(func() -> void:
				AudioManager.play_sfx("ui_confirm.ogg", -9.0)
				save_requested.emit(s))
		else:
			var b2 := UiKit.make_button(card, Loc.t("save.tab_load"), Vector2(580, 30), Vector2(140, 52), 24)
			b2.disabled = bool(sum.get("empty", true))
			b2.pressed.connect(func() -> void:
				AudioManager.play_sfx("ui_confirm.ogg", -9.0)
				load_requested.emit(s))

	if _msg != "":
		UiKit.make_label(panel, _msg, Vector2(40, 486), 22, Color(0.55, 0.95, 0.65), 500)
	var close_btn := UiKit.make_button(panel, Loc.t("ui.common.close"), Vector2(620, 492), Vector2(160, 52), 24)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		close())


func _input(event: InputEvent) -> void:
	if not _open or escape_blocked:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
