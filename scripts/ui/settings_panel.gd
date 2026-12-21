class_name SettingsPanel
extends CanvasLayer
## 设置面板：BGM / 音效音量、语言（简体中文 / English）、返回主菜单、关闭
## 注意：没有存档按钮（存档只在存档点进行）

signal closed
signal return_to_title_requested

var _root: Control = null
var _open := false
var _from_title := false


func _ready() -> void:
	layer = 38
	visible = false
	if not Loc.locale_changed.is_connected(_on_locale_changed):
		Loc.locale_changed.connect(_on_locale_changed)


func is_open() -> bool:
	return _open


func open(from_title := false) -> void:
	_from_title = from_title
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
	_root.name = "SettingsRoot"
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

	var panel := UiKit.make_panel(_root, Vector2(250, 76), Vector2(780, 568))

	UiKit.make_label(panel, Loc.t("ui.settings.title"), Vector2(0, 24), 40, Color(1, 1, 1), 780, HORIZONTAL_ALIGNMENT_CENTER)

	# BGM 音量
	UiKit.make_label(panel, Loc.t("ui.settings.bgm"), Vector2(48, 112), 26, UiKit.C_TEXT, 220)
	var bgm_slider := HSlider.new()
	bgm_slider.position = Vector2(290, 112)
	bgm_slider.size = Vector2(340, 32)
	bgm_slider.min_value = 0
	bgm_slider.max_value = 100
	bgm_slider.step = 5
	bgm_slider.value = Settings.bgm_volume
	panel.add_child(bgm_slider)
	var bgm_val := UiKit.make_label(panel, str(Settings.bgm_volume), Vector2(648, 112), 26, UiKit.C_GOLD, 100, HORIZONTAL_ALIGNMENT_RIGHT)
	bgm_slider.value_changed.connect(func(v: float) -> void:
		Settings.set_bgm_volume(int(v))
		bgm_val.text = str(int(v)))

	# SFX 音量
	UiKit.make_label(panel, Loc.t("ui.settings.sfx"), Vector2(48, 176), 26, UiKit.C_TEXT, 220)
	var sfx_slider := HSlider.new()
	sfx_slider.position = Vector2(290, 176)
	sfx_slider.size = Vector2(340, 32)
	sfx_slider.min_value = 0
	sfx_slider.max_value = 100
	sfx_slider.step = 5
	sfx_slider.value = Settings.sfx_volume
	panel.add_child(sfx_slider)
	var sfx_val := UiKit.make_label(panel, str(Settings.sfx_volume), Vector2(648, 176), 26, UiKit.C_GOLD, 100, HORIZONTAL_ALIGNMENT_RIGHT)
	sfx_slider.value_changed.connect(func(v: float) -> void:
		Settings.set_sfx_volume(int(v))
		sfx_val.text = str(int(v)))

	# 语言
	UiKit.make_label(panel, Loc.t("ui.settings.language"), Vector2(48, 244), 26, UiKit.C_TEXT, 220)
	var locs: Array = Loc.SUPPORTED
	for i in locs.size():
		var loc: String = str(locs[i])
		var active := Settings.locale == loc
		var b := UiKit.make_button(panel, Loc.locale_name(loc), Vector2(48 + i * 232, 288), Vector2(216, 56), 24, active)
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_confirm.ogg", -9.0)
			Settings.set_locale(loc))

	# 状态占位符（血量 / 当前状态：全部走 key，随语言切换）
	var state_text := Loc.tf("ui.settings.state_line", {
		"hp": GameState.stat("hp"),
		"max_hp": GameState.stat("max_hp"),
		"state": Loc.t("ui.settings.state_ok"),
	})
	UiKit.make_label(panel, state_text, Vector2(48, 372), 22, UiKit.C_DIM, 684)
	UiKit.make_label(panel, Loc.t("ui.settings.autosave"), Vector2(48, 404), 18, Color(0.52, 0.58, 0.7), 684)

	# 返回主菜单 / 关闭（主菜单打开时没有「返回主菜单」）
	if _from_title:
		var close_only := UiKit.make_button(panel, Loc.t("ui.common.close"), Vector2(300, 474), Vector2(180, 60), 24)
		close_only.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click.ogg", -9.0)
			close())
	else:
		var back_btn := UiKit.make_button(panel, Loc.t("ui.settings.back_to_title"), Vector2(150, 474), Vector2(280, 60), 24)
		back_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click.ogg", -9.0)
			return_to_title_requested.emit())
		var close_btn := UiKit.make_button(panel, Loc.t("ui.common.close"), Vector2(470, 474), Vector2(160, 60), 24)
		close_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click.ogg", -9.0)
			close())


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
