class_name StatusPanel
extends CanvasLayer
## 个人状态栏（按手绘「个人状态栏」示意图）：中间人物 3D 立绘 + 周围五个评级框
## 成绩 / 勇气 / 手工 / 自我 / 睡眠（GameState.grades，默认值按草图）+ 右上「返回」

signal closed

const GRADE_LAYOUT := [
	{"key": "study", "rect": Rect2(56, 52, 320, 116), "fsize": 32},
	{"key": "courage", "rect": Rect2(658, 108, 296, 144), "fsize": 32},
	{"key": "hand", "rect": Rect2(152, 326, 330, 122), "fsize": 32},
	{"key": "self", "rect": Rect2(662, 322, 256, 142), "fsize": 32},
	{"key": "sleep", "rect": Rect2(1004, 270, 160, 112), "fsize": 26},
]

var _root: Control = null
var _open := false


func _ready() -> void:
	layer = 38
	visible = false
	if not Loc.locale_changed.is_connected(_on_locale_changed):
		Loc.locale_changed.connect(_on_locale_changed)
	if not GameState.grades_changed.is_connected(_on_changed):
		GameState.grades_changed.connect(_on_changed)
	if not GameState.stats_changed.is_connected(_on_changed):
		GameState.stats_changed.connect(_on_changed)
	if not GameState.inventory_changed.is_connected(_on_changed):
		GameState.inventory_changed.connect(_on_changed)
	if not GameState.leveled_up.is_connected(_on_leveled_up):
		GameState.leveled_up.connect(_on_leveled_up)


func is_open() -> bool:
	return _open


func open() -> void:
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


func _on_changed() -> void:
	if _open:
		_rebuild()


func _on_leveled_up(_new_level: int) -> void:
	if _open:
		_rebuild()


func _rebuild() -> void:
	if _root != null:
		_root.queue_free()
	_root = Control.new()
	_root.name = "StatusRoot"
	_root.position = Vector2.ZERO
	_root.size = Vector2(1280, 720)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.035, 0.82)
	dim.position = Vector2.ZERO
	dim.size = Vector2(1280, 720)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)

	# 顶部标题
	UiKit.make_label(_root, Loc.t("ui.status.title_person"), Vector2(0, 22), 34, Color(1.0, 0.86, 0.64), 1280, HORIZONTAL_ALIGNMENT_CENTER)

	# 标题下状态行：等级 / 经验 / 生命 / 攻击（当前武器）/ 防御（含防具）
	var status_line := Loc.tf("ui.status.level_line_fmt", {
		"lv": int(GameState.level),
		"xp": int(GameState.xp),
		"next": int(GameState.xp_to_next()),
		"hp": int(GameState.stat("hp")),
		"max": int(GameState.stat("max_hp")),
		"atk": int(GameState.total_atk()),
		"def": int(GameState.total_def()),
	})
	var sl := UiKit.make_label(_root, status_line, Vector2(380, 80), 18, Color(0.82, 0.9, 1.0), 620, HORIZONTAL_ALIGNMENT_CENTER)
	sl.name = "LevelLine"

	# 中间人物立绘（3D 预览，轻微摇摆）
	var preview := CharPreview.new()
	preview.name = "PersonPreview"
	preview.setup(GameState.char_model_path("lin_zhou"), Vector2(400, 560), "full", false, 0.0, 0.22, 0.0)
	preview.position = Vector2(440, 112)
	_root.add_child(preview)

	# 五个评级框（悬浮在人物周围）
	for g in GRADE_LAYOUT:
		var key := str(g.key)
		var r: Rect2 = g.rect
		var box := Panel.new()
		box.name = "Grade_" + key
		box.position = r.position
		box.size = r.size
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.07, 0.10, 0.19, 0.92)
		sb.border_color = Color(0.62, 0.76, 0.98, 0.9)
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(18)
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
		sb.shadow_size = 6
		sb.shadow_offset = Vector2(0.0, 3.0)
		box.add_theme_stylebox_override("panel", sb)
		_root.add_child(box)
		var text := Loc.tf("ui.status.grade_fmt", {"name": Loc.t("ui.grade." + key), "grade": GameState.grade(key)})
		UiKit.make_label(box, text, Vector2(0, 0), int(g.fsize), Color(0.96, 0.97, 1.0), r.size.x, HORIZONTAL_ALIGNMENT_CENTER, r.size.y)

	# 底部提示
	UiKit.make_label(_root, Loc.t("ui.status.grade_hint"), Vector2(0, 678), 18, Color(0.58, 0.66, 0.82), 1280, HORIZONTAL_ALIGNMENT_CENTER)

	# 右上「返回」
	var back := UiKit.make_button(_root, Loc.t("ui.common.back"), Vector2(1000, 40), Vector2(170, 72), 30)
	back.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		close())


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
