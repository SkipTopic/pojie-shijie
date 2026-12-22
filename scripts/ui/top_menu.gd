class_name TopMenu
extends CanvasLayer
## 右上角三个功能图标：背包 / 状态 / 设置（点击后由 main 打开对应面板）

signal panel_requested(panel_name: String)

var _root: Control
var _buttons: Dictionary = {}
var _available := false
var _panel_open := false
var _mode := "all"   # all / settings（序章只显示设置）


func _ready() -> void:
	layer = 34
	visible = false
	_root = Control.new()
	_root.name = "TopMenuRoot"
	_root.position = Vector2.ZERO
	_root.size = Vector2(1280, 720)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build()
	if not Loc.locale_changed.is_connected(_on_locale_changed):
		Loc.locale_changed.connect(_on_locale_changed)


func _build() -> void:
	for c in _root.get_children():
		c.queue_free()
	_buttons.clear()
	var defs := [
		["backpack", UiKit.ICON_BAG, "ui.menu.backpack", 1280.0 - 24.0 - 52.0 * 3.0 - 16.0],
		["status", UiKit.ICON_PERSON, "ui.menu.status", 1280.0 - 24.0 - 52.0 * 2.0 - 8.0],
		["settings", UiKit.ICON_GEAR, "ui.menu.settings", 1280.0 - 24.0 - 52.0],
		["skip", [], "ui.menu.skip_day", 1280.0 - 24.0 - 52.0 * 4.0 - 24.0],
	]
	for d in defs:
		var b := Button.new()
		b.name = "Btn_" + str(d[0])
		b.position = Vector2(float(d[3]), 14.0)
		b.size = Vector2(52.0, 52.0)
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = Loc.t(str(d[2]))
		if str(d[0]) == "skip":
			b.text = Loc.t(str(d[2]))
			b.add_theme_font_override("font", Loc.font())
			b.add_theme_font_size_override("font_size", 16)
		else:
			b.icon = UiKit.make_pixel_icon(d[1] as Array, Color(0.92, 0.96, 1.0))
			b.expand_icon = true
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var sb := UiKit.panel_style(Color(0.06, 0.085, 0.15, 0.86), Color(0.6, 0.74, 0.98, 0.9), 10, 2)
		if str(d[0]) == "skip":
			sb.content_margin_left = 2
			sb.content_margin_right = 2
			sb.content_margin_top = 2
			sb.content_margin_bottom = 2
		else:
			sb.content_margin_left = 9
			sb.content_margin_right = 9
			sb.content_margin_top = 9
			sb.content_margin_bottom = 9
		b.add_theme_stylebox_override("normal", sb)
		var sbh := sb.duplicate()
		sbh.bg_color = Color(0.16, 0.26, 0.44, 0.95)
		b.add_theme_stylebox_override("hover", sbh)
		b.add_theme_stylebox_override("pressed", sbh)
		b.add_theme_stylebox_override("focus", sbh)
		b.pressed.connect(_on_btn_pressed.bind(str(d[0])))
		_root.add_child(b)
		_buttons[str(d[0])] = b
	set_mode(_mode)


func _on_btn_pressed(panel_name: String) -> void:
	AudioManager.play_sfx("ui_click.ogg", -9.0)
	panel_requested.emit(panel_name)


func set_available(on: bool) -> void:
	_available = on
	visible = _available and not _panel_open


## 模式：all = 三个图标；settings = 只显示设置（序章）；daily = 三个图标 + 日常日「快进到下一个关键日」
func set_mode(mode: String) -> void:
	_mode = mode
	if _buttons.has("backpack"):
		(_buttons["backpack"] as Button).visible = mode != "settings"
	if _buttons.has("status"):
		(_buttons["status"] as Button).visible = mode != "settings"
	if _buttons.has("skip"):
		(_buttons["skip"] as Button).visible = mode == "daily"


func set_panel_open(open: bool) -> void:
	_panel_open = open
	visible = _available and not _panel_open


func is_available() -> bool:
	return _available


func _on_locale_changed(_loc: String) -> void:
	_build()
