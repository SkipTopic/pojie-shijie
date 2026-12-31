class_name AffectionToast
extends CanvasLayer
## 好感度提升提示（非阻塞）：右上角目标栏下方的小提示，队列依次显示「XX 的好感度提高了 N（当前 V）」
## 接口：push(id, delta, value) 入队；push_rank_up(id, new_rank) 入队关系升级金色卡片（v2.7）；
##       clear_all() 清空并隐藏；close() 同 clear_all；is_showing() / pending_count() 查询
## 节点名：ToastRoot / ToastPanel / ToastLabel（测试按名查找）；RankPanel / RankTitle / RankLabel（v2.7 关系升级卡）
## 不抢输入、不暂停游戏、不阻塞对话

const SHOW_TIME := 2.4        # 普通好感提示总显示时长（秒，含淡入淡出）
const RANK_SHOW_TIME := 3.0   # 关系升级金色卡片显示时长（秒）
const FADE_TIME := 0.15       # 淡入 / 淡出时长（秒）
const MAX_QUEUE := 6          # 等待队列上限（不含正在显示的那条）；超出丢最旧
const PANEL_POS := Vector2(812, 96)   # 顶部图标与左上目标栏下方，不遮挡
const PANEL_SIZE := Vector2(432, 56)
const PANEL_BG := Color(0.05, 0.07, 0.13, 0.95)
const RANK_PANEL_POS := Vector2(812, 86)
const RANK_PANEL_SIZE := Vector2(432, 88)
const RANK_PANEL_BG := Color(0.14, 0.10, 0.035, 0.97)
const RANK_PANEL_BORDER := Color(1.0, 0.84, 0.42, 0.98)

var _root: Control = null
var _panel: Panel = null
var _label: Label = null
var _rank_panel: Panel = null
var _rank_title: Label = null
var _rank_label: Label = null
var _queue: Array = []        # [{kind, id, ...}, ...]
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

	# v2.7：关系升级金色卡片（独立节点，不改动 ToastPanel/ToastLabel）
	_rank_panel = UiKit.make_panel(_root, RANK_PANEL_POS, RANK_PANEL_SIZE, RANK_PANEL_BG, RANK_PANEL_BORDER)
	_rank_panel.name = "RankPanel"
	_rank_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rank_panel.modulate = Color(1, 1, 1, 0)
	_rank_panel.visible = false

	var accent := ColorRect.new()
	accent.name = "RankAccent"
	accent.color = Color(1.0, 0.86, 0.45, 0.95)
	accent.position = Vector2(14, 10)
	accent.size = Vector2(5, 68)
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rank_panel.add_child(accent)

	_rank_title = Label.new()
	_rank_title.name = "RankTitle"
	_rank_title.position = Vector2(32, 8)
	_rank_title.size = Vector2(386, 22)
	_rank_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_rank_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rank_title.add_theme_font_override("font", Loc.font())
	_rank_title.add_theme_font_size_override("font_size", 16)
	_rank_title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.46))
	_rank_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rank_title.text = ""
	_rank_panel.add_child(_rank_title)

	_rank_label = Label.new()
	_rank_label.name = "RankLabel"
	_rank_label.position = Vector2(32, 30)
	_rank_label.size = Vector2(388, 52)
	_rank_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rank_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_rank_label.add_theme_font_override("font", Loc.font())
	_rank_label.add_theme_font_size_override("font_size", 20)
	_rank_label.add_theme_color_override("font_color", UiKit.C_GOLD)
	_rank_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rank_label.text = ""
	_rank_panel.add_child(_rank_label)


func _enqueue(item: Dictionary) -> void:
	_ensure_ui()
	if _showing:
		if _queue.size() >= MAX_QUEUE:
			_queue.pop_front()
		_queue.append(item)
		return
	_begin(item)


## 入队一条好感度提升提示（delta <= 0 不提示）
func push(id: String, delta: int, value: int) -> void:
	if delta <= 0:
		return
	_enqueue({"kind": "affection", "id": id, "delta": delta, "value": value})


## v2.7：入队一条关系升级提示（金色卡片；new_rank <= 0 或 id 为空不提示）
func push_rank_up(id: String, new_rank: int) -> void:
	if id == "" or new_rank <= 0:
		return
	_enqueue({"kind": "rank_up", "id": id, "rank": new_rank})


## 清空队列并隐藏（不销毁节点）
func clear_all() -> void:
	_queue.clear()
	_showing = false
	_cur = {}
	_elapsed = 0.0
	if _panel != null:
		_panel.modulate = Color(1, 1, 1, 1)
	if _rank_panel != null:
		_rank_panel.modulate = Color(1, 1, 1, 1)
		_rank_panel.visible = false
	if _panel != null:
		_panel.visible = true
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
	if _panel != null:
		_panel.modulate = Color(1, 1, 1, 0)
	if _rank_panel != null:
		_rank_panel.modulate = Color(1, 1, 1, 0)
	_apply_text()
	visible = true
	set_process(true)


func _is_rank_item() -> bool:
	return str(_cur.get("kind", "affection")) == "rank_up"


func _active_panel() -> Control:
	if _is_rank_item():
		return _rank_panel
	return _panel


func _apply_text() -> void:
	if _root == null or _cur.is_empty():
		return
	var is_rank := _is_rank_item()
	if _panel != null:
		_panel.visible = not is_rank
	if _rank_panel != null:
		_rank_panel.visible = is_rank
	if is_rank:
		if _rank_title != null:
			_rank_title.add_theme_font_override("font", Loc.font())
			_rank_title.text = Loc.t("ui.affection.rank_up_title")
		if _rank_label != null:
			_rank_label.add_theme_font_override("font", Loc.font())
			var rid := str(_cur.get("id", ""))
			var rk := int(_cur.get("rank", 1))
			# v2.7：按事件携带的 new_rank 取称号（不依赖当前好感值；跨档/延迟显示也准确）
			var name_key := "aff.rank.%d" % rk
			if not Loc.has_key(name_key):
				name_key = str(GameState.aff_rank_name_key(rid))
			if name_key == "":
				name_key = "aff.rank.%d" % rk
			_rank_label.text = Loc.tf("ui.affection.rank_up_fmt", {
				"name": Loc.char_name(rid),
				"rank": Loc.t(name_key),
				"n": rk,
			})
		return
	if _label != null:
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
	if _rank_panel != null:
		_rank_panel.modulate = Color(1, 1, 1, 1)
	visible = false
	set_process(false)


func _process(delta: float) -> void:
	if not _showing:
		set_process(false)
		return
	_elapsed += delta
	var dur := RANK_SHOW_TIME if _is_rank_item() else SHOW_TIME
	var a := 1.0
	if _elapsed < FADE_TIME:
		a = _elapsed / FADE_TIME
	elif _elapsed > dur - FADE_TIME:
		a = maxf(0.0, (dur - _elapsed) / FADE_TIME)
	var p := _active_panel()
	if p != null:
		p.modulate = Color(1, 1, 1, clampf(a, 0.0, 1.0))
	if _elapsed >= dur:
		_finish_current()


func _on_locale_changed(_loc: String) -> void:
	if _showing:
		_apply_text()
		return
	if _label != null:
		_label.add_theme_font_override("font", Loc.font())
	if _rank_title != null:
		_rank_title.add_theme_font_override("font", Loc.font())
	if _rank_label != null:
		_rank_label.add_theme_font_override("font", Loc.font())
