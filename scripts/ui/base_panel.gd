class_name BasePanel
extends CanvasLayer
## 常驻界面面板公共基类（v2.7）：
##  - 统一默认层级（PANEL_LAYER=38）、初始隐藏、打开状态（_open / is_open()）与 closed 信号；
##  - 统一语言切换刷新：Loc.locale_changed → _on_locale_changed() → 打开时 _rebuild()；
##  - 统一 ESC：仅本面板可见且没有二次确认框（ConfirmDialog）打开时响应；escape_blocked 可临时屏蔽；
##    默认 _on_escape() 关闭面板，特殊面板（如设置面板的调试子页）可覆盖；
##  - 子类保留自己的 open(...) 签名（内部调用 _show_panel() 再 _rebuild()），实现 _rebuild()，
##    按需覆盖 _on_panel_ready() / _on_opened() / _on_closed() / _on_escape() / _on_locale_changed()。

signal closed

## 默认面板层级（子类可在 _init 里改 layer，或覆盖本常量）
const PANEL_LAYER := 38

## 为 true 时本面板不处理 ESC（例如 main 正在等待 ConfirmDialog 的二次确认）
var escape_blocked := false

var _open := false


func _init() -> void:
	layer = _resolve_panel_layer()


func _ready() -> void:
	visible = false
	if not Loc.locale_changed.is_connected(_on_locale_changed):
		Loc.locale_changed.connect(_on_locale_changed)
	_on_panel_ready()


## 解析面板层级：优先取子类覆盖的 PANEL_LAYER 常量，否则用基类默认值
func _resolve_panel_layer() -> int:
	var scr := get_script() as Script
	if scr != null:
		var consts: Dictionary = scr.get_script_constant_map()
		if consts.has("PANEL_LAYER"):
			return int(consts["PANEL_LAYER"])
	return PANEL_LAYER


## 子类可覆盖：首次进入场景树时的额外初始化（连接 GameState 信号等）；不要直接重写 _ready
func _on_panel_ready() -> void:
	pass


func is_open() -> bool:
	return _open


## 关闭面板（未打开时无操作）：隐藏 → _on_closed() → closed 信号
func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	_on_closed()
	closed.emit()


## 子类可覆盖：关闭时清理自身状态（在 closed 信号发出之前调用）
func _on_closed() -> void:
	pass


## 子类可覆盖：打开后的额外状态初始化（在 _rebuild 之前调用）
func _on_opened() -> void:
	pass


## 子类可覆盖：ESC 触发的动作（默认关闭面板；如设置面板先退出调试子页）
func _on_escape() -> void:
	close()


## 子类可覆盖：语言切换时的刷新（默认仅在打开时重建界面）
func _on_locale_changed(_loc: String) -> void:
	if _open:
		_rebuild()


## 子类实现：按当前状态/语言重建界面
func _rebuild() -> void:
	pass


## 受保护 helper：打开面板（置 _open / visible，并调用 _on_opened）
func _show_panel() -> void:
	_open = true
	visible = true
	_on_opened()


## 受保护 helper：仅隐藏不关闭（例如状态面板让位给子面板，_open 仍为 true）
func _hide_panel() -> void:
	visible = false


func _input(event: InputEvent) -> void:
	_handle_cancel_event(event)


## 处理 ESC / ui_cancel：返回 true 表示已消费。
## 二次确认框打开或 escape_blocked 时不消费，让 ConfirmDialog 自己处理 ESC。
## 需自定义其它按键的面板可覆盖 _input，再调用本方法处理取消键。
func _handle_cancel_event(event: InputEvent) -> bool:
	if not _open or not visible:
		return false
	if not _is_cancel_event(event):
		return false
	if escape_blocked or ConfirmDialog.is_any_open():
		return false
	get_viewport().set_input_as_handled()
	_on_escape()
	return true


## 是否为取消按键（ESC / ui_cancel；按键需按下且不是长按重复 echo）
func _is_cancel_event(event: InputEvent) -> bool:
	if event is InputEventKey:
		var ke := event as InputEventKey
		if not ke.pressed or ke.echo:
			return false
		return ke.keycode == KEY_ESCAPE or ke.is_action_pressed("ui_cancel")
	if event is InputEventJoypadButton:
		return event.is_action_pressed("ui_cancel")
	if event is InputEventAction:
		return event.is_action_pressed("ui_cancel")
	return false
