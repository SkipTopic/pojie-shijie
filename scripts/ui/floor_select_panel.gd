class_name FloorSelectPanel
extends CanvasLayer
## 楼层选择面板：可滚动网格选择 1..max_floor（1–200 层）
## 镜中大厅「传送装置」与调试菜单「跳转到指定楼层」共用。
## 信号：floor_chosen(floor_no)（点击某层恰好一次）、closed（面板关闭）。
## 节点名：FloorRoot / FloorPanel / FloorTitle / FloorHint / FloorScroll / FloorGrid / Btn_Floor_<n> / Btn_FloorCancel

signal floor_chosen(floor_no: int)
signal closed

const VIEW_W := 1280.0
const VIEW_H := 720.0
const PANEL_POS := Vector2(300.0, 70.0)
const PANEL_W := 680.0
const PANEL_H := 580.0
const SCROLL_POS := Vector2(24.0, 116.0)
const SCROLL_W := 632.0
const SCROLL_H := 440.0
const BTN_W := 110.0
const BTN_H := 46.0
const GRID_COLS := 5
const GRID_H_SEP := 8
const GRID_V_SEP := 8
const MIN_FLOOR := 1
const MAX_FLOOR := 200
const C_CADET := Color(0.373, 0.62, 0.627)

var _root: Control = null
var _open := false
var _max_floor := 1
var _title_text := ""
var _hint_text := ""
var _highlight := 0
var _scroll: ScrollContainer = null
var _highlight_btn: Button = null


func _ready() -> void:
	layer = 40
	visible = false


func is_open() -> bool:
	return _open


## 打开楼层选择面板：max_floor 限制在 1..200；highlight_floor 为 0 或越界时不高亮
func open(max_floor: int, title_text: String, hint_text: String, highlight_floor: int = 0) -> void:
	_max_floor = clampi(max_floor, MIN_FLOOR, MAX_FLOOR)
	_title_text = title_text
	_hint_text = hint_text
	if highlight_floor >= MIN_FLOOR and highlight_floor <= _max_floor:
		_highlight = highlight_floor
	else:
		_highlight = 0
	_open = true
	visible = true
	_rebuild()
	_scroll_to_highlight.call_deferred()


## 关闭面板（不 emit floor_chosen）；已关闭时重复调用无效
func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	closed.emit()


func _rebuild() -> void:
	if _root != null and is_instance_valid(_root):
		# 先移出树再释放，保证新根节点仍名为 FloorRoot（不被自动改名为 FloorRoot2）
		if _root.get_parent() == self:
			remove_child(_root)
		_root.queue_free()
	_root = Control.new()
	_root.name = "FloorRoot"
	_root.position = Vector2.ZERO
	_root.size = Vector2(VIEW_W, VIEW_H)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var dim := ColorRect.new()
	dim.name = "FloorDim"
	dim.color = Color(0, 0, 0, 0.6)
	dim.position = Vector2.ZERO
	dim.size = Vector2(VIEW_W, VIEW_H)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)

	var panel := UiKit.make_panel(_root, PANEL_POS, Vector2(PANEL_W, PANEL_H), UiKit.C_BG, UiKit.C_BORDER)
	panel.name = "FloorPanel"

	var title := UiKit.make_label(panel, _title_text, Vector2(24.0, 16.0), 28, Color(1, 1, 1), 470.0)
	title.name = "FloorTitle"
	title.clip_text = true

	var cancel_btn := UiKit.make_button(panel, Loc.t("ui.floor_select.cancel"), Vector2(PANEL_W - 24.0 - 140.0, 16.0), Vector2(140.0, 42.0), 20)
	cancel_btn.name = "Btn_FloorCancel"
	cancel_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -12.0)
		close())

	var hint := UiKit.make_wrap_label(panel, _hint_text, Vector2(24.0, 62.0), 18, C_CADET, PANEL_W - 48.0, 44.0)
	hint.name = "FloorHint"

	var scroll := ScrollContainer.new()
	scroll.name = "FloorScroll"
	scroll.position = SCROLL_POS
	scroll.size = Vector2(SCROLL_W, SCROLL_H)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.scroll_deadzone = 8
	scroll.add_theme_stylebox_override("panel", UiKit.panel_style(Color(0.035, 0.05, 0.09, 0.55), Color(0.28, 0.36, 0.54, 0.7), 10, 2))
	panel.add_child(scroll)
	_scroll = scroll
	_style_scrollbar(scroll)

	var grid := GridContainer.new()
	grid.name = "FloorGrid"
	grid.columns = GRID_COLS
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", GRID_H_SEP)
	grid.add_theme_constant_override("v_separation", GRID_V_SEP)
	scroll.add_child(grid)

	_highlight_btn = null
	for i in range(MIN_FLOOR, _max_floor + 1):
		var n := i
		var b := UiKit.make_button(grid, str(n), Vector2.ZERO, Vector2(BTN_W, BTN_H), 22, n == _highlight)
		b.name = "Btn_Floor_%d" % n
		b.custom_minimum_size = Vector2(BTN_W, BTN_H)
		b.pressed.connect(_on_floor_pressed.bind(n))
		if n == _highlight:
			_highlight_btn = b


func _scroll_to_highlight() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not _open or _scroll == null or not is_instance_valid(_scroll):
		return
	if _highlight_btn != null and is_instance_valid(_highlight_btn):
		_scroll.ensure_control_visible(_highlight_btn)


func _on_floor_pressed(n: int) -> void:
	if not _open:
		return
	AudioManager.play_sfx("ui_confirm.ogg", -9.0)
	# 先隐藏并置为关闭状态，再依次通知：点击后 is_open()==false、floor_chosen 恰好一次、closed 不会被重复触发
	_open = false
	visible = false
	floor_chosen.emit(n)
	closed.emit()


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


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
