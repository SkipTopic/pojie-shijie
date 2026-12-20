class_name TownMapPanel
extends CanvasLayer
## 城镇地图（周日自由活动）：世界地图点选地点直接前往（无时间限制）；回家跳过下午直接到晚上
## 地点参考福建省三明市三元区（沙溪河 / 列东 / 列西 / 城关 / 徐碧 / 车站）

signal closed
signal return_home_requested

const TOWN_PATH := "res://data/town/linjiang.json"

var _root: Control = null
var _open := false
var _selected := ""
var _msg := ""
var _locs: Array = []
var _loaded := false


func _ready() -> void:
	layer = 38
	visible = false
	if not Loc.locale_changed.is_connected(_on_locale_changed):
		Loc.locale_changed.connect(_on_locale_changed)
	_load_data()


func _load_data() -> void:
	if _loaded:
		return
	_loaded = true
	if FileAccess.file_exists(TOWN_PATH):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(TOWN_PATH))
		if d is Dictionary:
			_locs = (d as Dictionary).get("locations", [])


func is_open() -> bool:
	return _open


func open() -> void:
	_open = true
	visible = true
	_msg = ""
	if _selected == "" and not _locs.is_empty():
		_selected = "lidong"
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


func _loc_by_id(id: String) -> Dictionary:
	for l in _locs:
		if l is Dictionary and str(l.get("id", "")) == id:
			return l
	return {}


func _done_flag(id: String) -> String:
	return "town_%s_%s" % [id, TimeSystem.date_str()]


func _rebuild() -> void:
	if _root != null:
		_root.queue_free()
	_root = Control.new()
	_root.name = "TownRoot"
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

	var panel := UiKit.make_panel(_root, Vector2(70, 52), Vector2(1140, 616))
	UiKit.make_label(panel, Loc.t("town.title"), Vector2(36, 18), 34, Color(1, 1, 1), 600)
	UiKit.make_label(panel, TimeSystem.time_text(), Vector2(640, 28), 20, UiKit.C_DIM, 464, HORIZONTAL_ALIGNMENT_RIGHT)

	# 地图区域
	var map := Control.new()
	map.position = Vector2(36, 78)
	map.size = Vector2(680, 440)
	map.clip_contents = true
	panel.add_child(map)
	var canvas := _TownCanvas.new()
	canvas.position = Vector2.ZERO
	canvas.size = Vector2(680, 440)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.add_child(canvas)

	for l in _locs:
		if not (l is Dictionary):
			continue
		var loc: Dictionary = l
		var id := str(loc.get("id", ""))
		var b := UiKit.make_button(map, Loc.t(str(loc.get("name_key", id))), Vector2(float(loc.get("x", 60)) - 78.0, float(loc.get("y", 60)) - 22.0), Vector2(156, 44), 20, id == _selected)
		b.pressed.connect(func() -> void:
			_selected = id
			_msg = ""
			AudioManager.play_sfx("ui_click.ogg", -12.0)
			_rebuild())

	# 右侧详情
	var detail := UiKit.make_panel(panel, Vector2(736, 78), Vector2(368, 440), Color(0.055, 0.075, 0.13, 0.92), Color(0.35, 0.45, 0.66, 0.8))
	var sel := _loc_by_id(_selected)
	if sel.is_empty():
		UiKit.make_label(detail, Loc.t("ui.common.empty"), Vector2(0, 190), 24, UiKit.C_DIM, 368, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var sid := str(sel.get("id", ""))
		UiKit.make_label(detail, Loc.t(str(sel.get("name_key", sid))), Vector2(24, 24), 30, Color(1, 1, 1), 320)
		var desc := UiKit.make_label(detail, Loc.t(str(sel.get("desc_key", ""))), Vector2(24, 76), 21, UiKit.C_TEXT, 320, HORIZONTAL_ALIGNMENT_LEFT, 150)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var kind := str(sel.get("kind", "info"))
		if kind == "action":
			var action := str(sel.get("action", ""))
			var done := bool(GameState.get_flag(_done_flag(sid), false))
			var btn := UiKit.make_button(detail, Loc.t("town.done") if done else Loc.t("town.action." + action), Vector2(24, 256), Vector2(320, 56), 21)
			btn.disabled = done
			btn.pressed.connect(func() -> void: _on_action(sid, action))
			UiKit.make_label(detail, Loc.tf("ui.backpack.currency", {"n": GameState.currency}), Vector2(24, 334), 20, UiKit.C_GOLD, 320)
			UiKit.make_label(detail, Loc.t("town.lidong.hint"), Vector2(24, 372), 17, UiKit.C_DIM, 320, HORIZONTAL_ALIGNMENT_LEFT, 48).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		elif kind == "home":
			UiKit.make_label(detail, Loc.t("town.return_home"), Vector2(24, 256), 20, UiKit.C_GOLD, 320, HORIZONTAL_ALIGNMENT_LEFT, 80).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	if _msg != "":
		UiKit.make_label(panel, _msg, Vector2(36, 532), 22, Color(0.55, 0.95, 0.65), 680)

	var home_btn := UiKit.make_button(panel, Loc.t("town.return_home"), Vector2(620, 536), Vector2(340, 56), 22)
	home_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		return_home_requested.emit())
	var close_btn := UiKit.make_button(panel, Loc.t("ui.common.close"), Vector2(976, 536), Vector2(130, 56), 22)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		close())


func _on_action(id: String, action: String) -> void:
	var flag := _done_flag(id)
	if bool(GameState.get_flag(flag, false)):
		_msg = Loc.t("town.done")
		_rebuild()
		return
	match action:
		"buy_coffee":
			if GameState.currency < 20:
				_msg = Loc.t("town.no_money")
				_rebuild()
				return
			GameState.add_currency(-20)
			GameState.add_item("coffee", 1)
		"walk":
			GameState.add_stat("eq", 2)
	GameState.set_flag(flag, true)
	_msg = Loc.t("town.action_ok")
	AudioManager.play_sfx("ui_confirm.ogg", -9.0)
	_rebuild()


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()


## 地图底图：沙溪河 + 道路 + 街区（简约示意）
class _TownCanvas extends Control:
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 680, 440), Color(0.09, 0.12, 0.16))
		# 街区色块
		draw_rect(Rect2(40, 60, 190, 120), Color(0.13, 0.17, 0.23))
		draw_rect(Rect2(280, 90, 200, 150), Color(0.13, 0.17, 0.23))
		draw_rect(Rect2(520, 80, 130, 120), Color(0.13, 0.17, 0.23))
		draw_rect(Rect2(250, 300, 240, 110), Color(0.12, 0.16, 0.2))
		# 道路
		draw_line(Vector2(0, 260), Vector2(680, 220), Color(0.25, 0.29, 0.36), 10.0)
		draw_line(Vector2(300, 0), Vector2(360, 440), Color(0.22, 0.26, 0.32), 8.0)
		# 沙溪河（从西北向东南）
		var pts := PackedVector2Array([Vector2(-20, 150), Vector2(160, 230), Vector2(360, 250), Vector2(520, 310), Vector2(700, 360)])
		draw_polyline(pts, Color(0.14, 0.36, 0.52), 26.0)
		draw_polyline(pts, Color(0.24, 0.5, 0.68), 10.0)
		# 指北针
		draw_colored_polygon(PackedVector2Array([Vector2(640, 26), Vector2(652, 54), Vector2(640, 46), Vector2(628, 54)]), Color(0.8, 0.86, 0.96))
