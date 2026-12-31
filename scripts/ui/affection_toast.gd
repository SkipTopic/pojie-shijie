class_name AffectionToast
extends CanvasLayer
## 好感度提升提示（非阻塞）：右上角目标栏下方的小提示，队列依次显示「XX 的好感度提高了 N（当前 V）」
## 接口：push(id, delta, value) 入队；clear_all() 清空并隐藏；close() 同 clear_all；is_showing() / pending_count() 查询
## 节点名：ToastRoot / ToastPanel / ToastLabel（测试按名查找）；不抢输入、不暂停游戏、不阻塞对话

const SHOW_TIME := 2.4        # 每条总显示时长（秒，含淡入淡出）
const FADE_TIME := 0.15       # 淡入 / 淡出时长（秒）
const MAX_QUEUE := 6          # 等待队列上限（不含正在显示的那条）；超出丢最旧
const PANEL_POS := Vector2(812, 96)   # 顶部图标与左上目标栏下方，不遮挡
const PANEL_SIZE := Vector2(432, 56)
const PANEL_BG := Color(0.05, 0.07, 0.13, 0.95)

var _root: Control = null
var _panel: Panel = null
var _label: Label = null
var _queue: Array = []        # [{id, delta, value}, ...]
var _showing := false
var _elapsed := 0.0
var _cur: Dictionary = {}


func _ready() -> void:
	layer = 39
	visible = _showing
	_ensure_ui()
	set_process(_showing)
	if not Loc.locale_changed.is_connected(_on_locale_changed):
		Loc.locale_changed.connect(_on_locale_changed)


func _ensure_ui() -> void:
	if _root != null:
		return
	_root = Control.new()
	_root.name = "ToastRoot"
	_root.position = Vector2.ZERO
	_root.size = Vector2(1280, 720)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_panel = UiKit.make_panel(_root, PANEL_POS, PANEL_SIZE, PANEL_BG, UiKit.C_GOLD)
	_panel.name = "ToastPanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.modulate = Color(1, 1, 1, 0)

	_label = Label.new()
	_label.name = "ToastLabel"
	_label.position = Vector2(16, 6)
	_label.size = Vector2(400, 44)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_label.add_theme_font_override("font", Loc.font())
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_color", UiKit.C_GOLD)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.text = ""
	_panel.add_child(_label)


## 入队一条好感度提升提示（delta <= 0 不提示）
func push(id: String, delta: int, value: int) -> void:
	if delta <= 0:
		return
	_ensure_ui()
	var item: Dictionary = {"id": id, "delta": delta, "value": value}
	if _showing:
		if _queue.size() >= MAX_QUEUE:
			_queue.pop_front()
		_queue.append(item)
		return
	_begin(item)


## 清空队列并隐藏（不销毁节点）
func clear_all() -> void:
	_queue.clear()
	_showing = false
	_cur = {}
	_elapsed = 0.0
	if _panel != null:
		_panel.modulate = Color(1, 1, 1, 1)
	visible = false
	set_process(false)


func close() -> void:
	clear_all()


func is_showing() -> bool:
	return _showing


func pending_count() -> int:
	return _queue.size()


func _begin(item: Dictionary) -> void:
	_cur = item
	_showing = true
	_elapsed = 0.0
	_apply_text()
	if _panel != null:
		_panel.modulate = Color(1, 1, 1, 0)
	visible = true
	set_process(true)


func _apply_text() -> void:
	if _label == null or _cur.is_empty():
		return
	_label.add_theme_font_override("font", Loc.font())
	_label.text = Loc.tf("ui.affection.up_fmt", {
		"name": Loc.char_name(str(_cur.get("id", ""))),
		"n": int(_cur.get("delta", 0)),
		"value": int(_cur.get("value", 0)),
	})


func _finish_current() -> void:
	_showing = false
	_cur = {}
	_elapsed = 0.0
	if not _queue.is_empty():
		_begin(_queue.pop_front())
		return
	if _panel != null:
		_panel.modulate = Color(1, 1, 1, 1)
	visible = false
	set_process(false)


func _process(delta: float) -> void:
	if not _showing:
		set_process(false)
		return
	_elapsed += delta
	var a := 1.0
	if _elapsed < FADE_TIME:
		a = _elapsed / FADE_TIME
	elif _elapsed > SHOW_TIME - FADE_TIME:
		a = maxf(0.0, (SHOW_TIME - _elapsed) / FADE_TIME)
	if _panel != null:
		_panel.modulate = Color(1, 1, 1, clampf(a, 0.0, 1.0))
	if _elapsed >= SHOW_TIME:
		_finish_current()


func _on_locale_changed(_loc: String) -> void:
	if _showing:
		_apply_text()
	elif _label != null:
		_label.add_theme_font_override("font", Loc.font())
