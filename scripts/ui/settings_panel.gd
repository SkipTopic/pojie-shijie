class_name SettingsPanel
extends CanvasLayer
## 设置面板：BGM / 音效音量、语言（简体中文 / English）、返回主菜单、关闭
## 注意：没有存档按钮（存档只在存档点进行）

signal closed
signal return_to_title_requested
signal debug_chapter_requested(idx: int)
signal debug_saturday_requested
signal debug_sunday_requested
signal debug_skip_days_requested(days: int)
signal debug_cheat_toggled(kind: String, on: bool)
signal debug_teleport_requested(stage_id: String)
signal debug_floor_up_requested
signal debug_floor_down_requested
signal debug_floor_jump_requested

var _root: Control = null
var _open := false
var _from_title := false
var _debug_open := false
var _debug_menu: DebugMenu = null
var _debug_in_dungeon := false
var _debug_dungeon_floor := 1


func _ready() -> void:
	layer = 38
	visible = false
	if not Loc.locale_changed.is_connected(_on_locale_changed):
		Loc.locale_changed.connect(_on_locale_changed)


func is_open() -> bool:
	return _open


func is_debug_open() -> bool:
	return _open and _debug_open


## 直接打开设置里的调试子菜单（截图/调试用：--panel=settings --tab=debug）
func open_debug() -> void:
	if not _open:
		return
	_debug_open = true
	_rebuild()


## 直接打开调试子菜单的「传送 → 某分类」列表页（截图/调试用：--tab=debug_tp:<cat>）
func open_debug_category(cat_id: String) -> void:
	if not _open:
		return
	_debug_open = true
	_rebuild()
	if _debug_menu != null and is_instance_valid(_debug_menu):
		_debug_menu.open_tp_category(cat_id)


func refresh_debug() -> void:
	if _debug_menu != null and is_instance_valid(_debug_menu):
		_debug_menu.refresh()


## 打开设置前由 main 告知当前是否在镜界地牢与层数（调试菜单据此显示快速升/下一层楼）
func set_debug_context(in_dungeon: bool, floor_no: int) -> void:
	_debug_in_dungeon = in_dungeon
	_debug_dungeon_floor = floor_no
	if _debug_menu != null and is_instance_valid(_debug_menu):
		_debug_menu.in_dungeon = in_dungeon
		_debug_menu.dungeon_floor = floor_no
		_debug_menu.refresh()


func open(from_title := false) -> void:
	_from_title = from_title
	_debug_open = false
	_open = true
	visible = true
	_rebuild()


func close() -> void:
	if not _open:
		return
	_debug_open = false
	_debug_menu = null
	_open = false
	visible = false
	closed.emit()


func _on_locale_changed(_loc: String) -> void:
	if _open:
		_rebuild()


func _rebuild() -> void:
	_debug_menu = null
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

	# 调试子菜单打开时只显示同一套 DebugMenu 界面（与主菜单 debug 完全一致），设置面板内容先收起
	if _debug_open:
		_build_debug_menu()
		return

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
	# 调试菜单（与主菜单左上 debug 同一套界面/功能；游戏内额外包含跳过日期等）
	var b_debug := UiKit.make_button(panel, Loc.t("ui.settings.debug"), Vector2(48 + locs.size() * 232, 288), Vector2(216, 56), 24, _debug_open)
	b_debug.name = "Btn_Debug"
	b_debug.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		_debug_open = true
		_rebuild())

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

func _build_debug_menu() -> void:
	var dm := DebugMenu.new()
	dm.name = "SettingsDebugMenu"
	dm.in_game = not _from_title
	dm.in_dungeon = (not _from_title) and _debug_in_dungeon
	dm.dungeon_floor = _debug_dungeon_floor
	_root.add_child(dm)
	_debug_menu = dm
	dm.chapter_requested.connect(func(idx: int) -> void:
		debug_chapter_requested.emit(idx))
	dm.jump_saturday_requested.connect(func() -> void:
		debug_saturday_requested.emit())
	dm.jump_sunday_requested.connect(func() -> void:
		debug_sunday_requested.emit())
	dm.skip_days_requested.connect(func(days: int) -> void:
		debug_skip_days_requested.emit(days))
	dm.cheat_toggled.connect(func(kind: String, on: bool) -> void:
		debug_cheat_toggled.emit(kind, on))
	dm.teleport_requested.connect(func(stage_id: String) -> void:
		debug_teleport_requested.emit(stage_id))
	dm.floor_up_requested.connect(func() -> void:
		debug_floor_up_requested.emit())
	dm.floor_down_requested.connect(func() -> void:
		debug_floor_down_requested.emit())
	dm.floor_jump_requested.connect(func() -> void:
		debug_floor_jump_requested.emit())
	dm.closed.connect(func() -> void:
		_debug_open = false
		_rebuild())


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if _debug_open:
			_debug_open = false
			_rebuild()
		else:
			close()
		get_viewport().set_input_as_handled()
