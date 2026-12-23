class_name ConfirmDialog
extends CanvasLayer
## 通用确认弹窗（层级最高，盖在对话/战斗之上）：await confirm.ask("…") -> bool
## 用于「已经和这个人聊过了，确定还要继续对话吗？」等二次确认。

signal answered(yes: bool)

const FONT_PATH := "res://assets/fonts/fusion-pixel-12px-zh_hans.woff2"

var _font: Font
var _label: Label
var _btn_yes: Button
var _btn_no: Button
var _open := false
var _result := false


func _ready() -> void:
	layer = 42
	_font = Loc.font()
	visible = false
	var root := Control.new()
	root.name = "ConfirmRoot"
	root.position = Vector2.ZERO
	root.size = Vector2(1280, 720)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.position = Vector2.ZERO
	dim.size = Vector2(1280, 720)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)

	var panel := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.045, 0.06, 0.11, 0.97)
	sb.border_color = Color(0.62, 0.76, 0.98, 0.95)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(340, 222)
	panel.size = Vector2(600, 276)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel)

	_label = Label.new()
	_label.position = Vector2(34, 30)
	_label.size = Vector2(532, 124)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_override("font", _font)
	_label.add_theme_font_size_override("font_size", 26)
	_label.add_theme_color_override("font_color", Color(0.95, 0.96, 1.0))
	_label.add_theme_constant_override("line_spacing", 8)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(_label)

	_btn_yes = _make_btn(Loc.t("ui.confirm.yes_repeat"), Vector2(56, 186), Vector2(224, 60))
	_btn_yes.pressed.connect(_on_answer.bind(true))
	panel.add_child(_btn_yes)
	_btn_no = _make_btn(Loc.t("ui.confirm.no"), Vector2(320, 186), Vector2(224, 60))
	_btn_no.pressed.connect(_on_answer.bind(false))
	panel.add_child(_btn_no)


func _make_btn(text: String, pos: Vector2, sz: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = sz
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", _font)
	b.add_theme_font_size_override("font_size", 26)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.14, 0.24, 0.96)
	sb.border_color = Color(0.60, 0.74, 0.98, 0.95)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	b.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate()
	sbh.bg_color = Color(0.20, 0.30, 0.50, 0.98)
	b.add_theme_stylebox_override("hover", sbh)
	b.add_theme_stylebox_override("pressed", sbh)
	b.add_theme_stylebox_override("focus", sbh)
	b.add_theme_color_override("font_color", Color(1, 1, 1))
	b.add_theme_color_override("font_hover_color", Color(1, 0.95, 0.7))
	return b


## 弹出确认框并等待玩家选择：true=确定，false=取消
func ask(text: String, yes_text := "", no_text := "") -> bool:
	_label.text = text
	_btn_yes.text = yes_text if yes_text != "" else Loc.t("ui.confirm.yes_repeat")
	_btn_no.text = no_text if no_text != "" else Loc.t("ui.confirm.no")
	_result = false
	_open = true
	visible = true
	await answered
	return _result


func is_open() -> bool:
	return _open


## 强制取消当前确认框（调试传送/异常清理用）：等效于点「取消」，但不播提示音
func cancel() -> void:
	if not _open:
		return
	_open = false
	visible = false
	_result = false
	answered.emit(false)


func _on_answer(yes: bool) -> void:
	if not _open:
		return
	_open = false
	visible = false
	_result = yes
	AudioManager.play_sfx("ui_select.ogg" if yes else "ui_click.ogg", -8.0)
	answered.emit(yes)


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_Y, KEY_ENTER, KEY_KP_ENTER]:
			_on_answer(true)
			get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_N, KEY_ESCAPE]:
			_on_answer(false)
			get_viewport().set_input_as_handled()
