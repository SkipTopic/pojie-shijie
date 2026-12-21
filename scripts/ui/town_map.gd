class_name TownMapPanel
extends CanvasLayer
## 城镇地图（周日自由活动，按手绘「城镇地图」示意图重绘）：
## 全屏地图：家 → 弧形公路 → 分岔到广场 / 学校 / 公园；超市在家上方；右上「返回」；
## 点击地点：左上角信息卡显示介绍与动作（超市买咖啡 / 广场·公园散步 / 回家跳过下午）

signal closed
signal return_home_requested
signal enter_location_requested(id: String)

const TOWN_PATH := "res://data/town/linjiang.json"
const C_BOX := Color(0.055, 0.075, 0.13, 0.95)
const C_BOX_BORDER := Color(0.35, 0.45, 0.66, 0.85)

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
		_selected = "home"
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
	var key := "supermarket" if id == "market" else id
	return "town_%s_%s" % [key, TimeSystem.date_str()]


func _rebuild() -> void:
	if _root != null:
		_root.queue_free()
	_root = Control.new()
	_root.name = "TownRoot"
	_root.position = Vector2.ZERO
	_root.size = Vector2(1280, 720)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	# 全屏地图底图（手绘风格：弧形公路 + 家 / 超市 / 广场 / 学校 / 公园）
	var canvas := _TownCanvas.new()
	canvas.position = Vector2.ZERO
	canvas.size = Vector2(1280, 720)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(canvas)

	# 顶部标题
	UiKit.make_label(_root, Loc.t("town.title"), Vector2(0, 26), 26, Color(0.82, 0.88, 1.0), 1280, HORIZONTAL_ALIGNMENT_CENTER)

	# 地点按钮（按数据里的坐标放在地图上）
	for l in _locs:
		if not (l is Dictionary):
			continue
		var loc: Dictionary = l
		var id := str(loc.get("id", ""))
		var lx := float(loc.get("x", 200.0))
		var ly := float(loc.get("y", 200.0))
		var b := Button.new()
		b.name = "Loc_" + id
		b.text = Loc.t(str(loc.get("name_key", id)))
		b.position = Vector2(lx - 95.0, ly - 26.0)
		b.size = Vector2(190, 52)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override("font", Loc.font())
		b.add_theme_font_size_override("font_size", 26)
		var sel := id == _selected
		var sb := UiKit.panel_style(Color(0.1, 0.14, 0.24, 0.94) if not sel else Color(0.2, 0.3, 0.5, 0.97), Color(1.0, 0.88, 0.56, 0.95) if sel else Color(0.6, 0.74, 0.98, 0.9), 12, 3)
		sb.shadow_color = Color(0, 0, 0, 0.45)
		sb.shadow_size = 4
		sb.shadow_offset = Vector2(0, 2)
		b.add_theme_stylebox_override("normal", sb)
		var sbh := UiKit.panel_style(Color(0.2, 0.3, 0.5, 0.97), Color(1.0, 0.9, 0.62, 0.95), 12, 3)
		b.add_theme_stylebox_override("hover", sbh)
		b.add_theme_stylebox_override("pressed", sbh)
		b.add_theme_stylebox_override("focus", sbh)
		b.add_theme_color_override("font_color", Color(1.0, 0.95, 0.72) if sel else Color(0.95, 0.97, 1.0))
		b.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.72))
		b.add_theme_color_override("font_pressed_color", Color(1.0, 0.95, 0.72))
		b.pressed.connect(func() -> void:
			_selected = id
			_msg = ""
			AudioManager.play_sfx("ui_click.ogg", -12.0)
			_rebuild())
		_root.add_child(b)

	# 左上角信息卡（选中地点：名称 / 介绍 / 动作）
	var card := UiKit.make_panel(_root, Vector2(36, 36), Vector2(392, 288), C_BOX, C_BOX_BORDER)
	var sel_loc := _loc_by_id(_selected)
	if sel_loc.is_empty():
		UiKit.make_label(card, Loc.t("ui.common.empty"), Vector2(0, 130), 24, UiKit.C_DIM, 392, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var sid := str(sel_loc.get("id", ""))
		UiKit.make_label(card, Loc.t(str(sel_loc.get("name_key", sid))), Vector2(24, 16), 30, Color(1, 1, 1), 344)
		UiKit.make_wrap_label(card, Loc.t(str(sel_loc.get("desc_key", ""))), Vector2(24, 60), 19, UiKit.C_TEXT, 344, 108)
		var kind := str(sel_loc.get("kind", "info"))
		if kind == "explore" or kind == "action":
			# v1.1：超市 / 广场 / 公园 都是可自由走动的 3D 场景 —— 点「进入」进场景探索
			var action := str(sel_loc.get("action", ""))
			var done := bool(GameState.get_flag(_done_flag(sid), false))
			var btn := UiKit.make_button(card, Loc.t("town.enter"), Vector2(24, 176), Vector2(344, 52), 22)
			btn.pressed.connect(func() -> void:
				AudioManager.play_sfx("ui_confirm.ogg", -9.0)
				enter_location_requested.emit(sid))
			if done:
				UiKit.make_label(card, Loc.t("town.done"), Vector2(24, 234), 18, UiKit.C_DIM, 344)
			else:
				UiKit.make_label(card, Loc.t("town.action." + action), Vector2(24, 234), 18, UiKit.C_DIM, 344)
			UiKit.make_label(card, Loc.tf("ui.backpack.currency", {"n": GameState.currency}), Vector2(24, 258), 18, UiKit.C_GOLD, 344)
		elif kind == "home":
			var hb := UiKit.make_button(card, Loc.t("town.return_home"), Vector2(24, 182), Vector2(344, 52), 20)
			hb.pressed.connect(func() -> void:
				AudioManager.play_sfx("ui_click.ogg", -9.0)
				return_home_requested.emit())
			UiKit.make_label(card, Loc.t("town.home.hint"), Vector2(24, 246), 18, UiKit.C_DIM, 344)
		else:
			UiKit.make_label(card, Loc.t("town.hint.info"), Vector2(24, 186), 20, UiKit.C_GOLD, 344)

	if _msg != "":
		UiKit.make_label(_root, _msg, Vector2(36, 334), 22, Color(0.55, 0.95, 0.65), 420)

	# 右上「返回」
	var close_btn := UiKit.make_button(_root, Loc.t("ui.common.back"), Vector2(1114, 36), Vector2(130, 56), 26)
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


## 地图底图（按手绘城镇示意图）：深色底 + 弧形公路 + 家 / 超市 / 广场 / 学校 / 公园 的简笔建筑
class _TownCanvas extends Control:
	func _draw() -> void:
		# 底色 + 远山 / 街区色块
		draw_rect(Rect2(0, 0, 1280, 720), Color(0.065, 0.09, 0.14))
		draw_colored_polygon(PackedVector2Array([Vector2(0, 250), Vector2(240, 150), Vector2(520, 205), Vector2(820, 130), Vector2(1280, 210), Vector2(1280, 0), Vector2(0, 0)]), Color(0.08, 0.11, 0.17))
		draw_colored_polygon(PackedVector2Array([Vector2(0, 470), Vector2(280, 380), Vector2(560, 330), Vector2(900, 430), Vector2(1280, 470), Vector2(1280, 720), Vector2(0, 720)]), Color(0.075, 0.105, 0.155))
		# 网格淡线
		for i in range(1, 8):
			draw_line(Vector2(0, i * 90.0), Vector2(1280, i * 90.0), Color(0.12, 0.16, 0.22, 0.35), 1.0)
		for i in range(1, 14):
			draw_line(Vector2(i * 96.0, 0), Vector2(i * 96.0, 720), Color(0.12, 0.16, 0.22, 0.35), 1.0)

		# 弧形公路（两条边线 + 中间虚线）：家 → 弧顶 → 分岔口
		var road := _arc_points(Vector2(150, 560), Vector2(470, 330), Vector2(930, 500), 36)
		draw_polyline(road, Color(0.2, 0.25, 0.33), 34.0, true)
		draw_polyline(road, Color(0.26, 0.31, 0.4), 26.0, true)
		_dashed(road, Color(0.62, 0.68, 0.78, 0.85), 3.0, 16.0, 14.0)
		# 分岔：→ 学校 / → 广场
		var to_school := _arc_points(Vector2(930, 500), Vector2(1010, 470), Vector2(1090, 452), 12)
		draw_polyline(to_school, Color(0.2, 0.25, 0.33), 24.0, true)
		draw_polyline(to_school, Color(0.26, 0.31, 0.4), 18.0, true)
		_dashed(to_school, Color(0.62, 0.68, 0.78, 0.85), 2.5, 12.0, 12.0)
		var to_plaza := _arc_points(Vector2(900, 480), Vector2(880, 510), Vector2(862, 540), 8)
		draw_polyline(to_plaza, Color(0.2, 0.25, 0.33), 18.0, true)
		draw_polyline(to_plaza, Color(0.26, 0.31, 0.4), 13.0, true)

		# ---- 家（左下）：小房子（三角屋顶 + 屋身 + 亮灯窗）
		_house(Vector2(178, 560), 1.0, Color(0.62, 0.46, 0.3), Color(0.42, 0.28, 0.2), Color(1.0, 0.86, 0.52))
		# ---- 超市（左侧，家上方）：带雨棚的小店
		_shop(Vector2(154, 330), Color(0.34, 0.5, 0.62), Color(0.82, 0.88, 0.95))
		# ---- 广场：椭圆广场 + 旁边的楼
		_plaza(Vector2(852, 572))
		# ---- 学校：两栋教学楼 + 椭圆操场
		_school(Vector2(1140, 420))
		# ---- 公园：几棵树
		_trees()

	func _arc_points(a: Vector2, ctrl: Vector2, b: Vector2, n: int) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in n + 1:
			var t := float(i) / float(n)
			var p := a.lerp(ctrl, t).lerp(ctrl.lerp(b, t), t)
			pts.append(p)
		return pts

	func _dashed(pts: PackedVector2Array, color: Color, width: float, dash: float, gap: float) -> void:
		var acc := 0.0
		var drawing := true
		var left := dash
		for i in range(pts.size() - 1):
			var a := pts[i]
			var b := pts[i + 1]
			var seg := a.distance_to(b)
			var pos := 0.0
			while pos < seg:
				var step := minf(left, seg - pos)
				var p0 := a.lerp(b, pos / seg)
				var p1 := a.lerp(b, (pos + step) / seg)
				if drawing:
					draw_line(p0, p1, color, width, true)
				pos += step
				left -= step
				if left <= 0.001:
					drawing = not drawing
					left = dash if drawing else gap
			acc += seg

	func _house(c: Vector2, s: float, roof: Color, wall: Color, glow: Color) -> void:
		# 屋身
		var body := Rect2(c.x - 46.0 * s, c.y - 10.0 * s, 92.0 * s, 54.0 * s)
		draw_rect(body, wall)
		draw_rect(body, Color(0.85, 0.9, 1.0, 0.55), false, 2.0)
		# 三角屋顶
		draw_colored_polygon(PackedVector2Array([Vector2(c.x - 60.0 * s, c.y - 10.0 * s), Vector2(c.x, c.y - 52.0 * s), Vector2(c.x + 60.0 * s, c.y - 10.0 * s)]), roof)
		draw_polyline(PackedVector2Array([Vector2(c.x - 60.0 * s, c.y - 10.0 * s), Vector2(c.x, c.y - 52.0 * s), Vector2(c.x + 60.0 * s, c.y - 10.0 * s)]), Color(0.85, 0.9, 1.0, 0.55), 2.0, true)
		# 窗
		draw_rect(Rect2(c.x - 16.0 * s, c.y + 4.0 * s, 16.0 * s, 16.0 * s), glow)
		draw_rect(Rect2(c.x + 8.0 * s, c.y + 4.0 * s, 16.0 * s, 16.0 * s), glow)

	func _shop(c: Vector2, wall: Color, stripe: Color) -> void:
		# 店身
		var body := Rect2(c.x - 44.0, c.y - 14.0, 88.0, 42.0)
		draw_rect(body, wall)
		draw_rect(body, Color(0.85, 0.9, 1.0, 0.55), false, 2.0)
		# 雨棚（条纹）
		for i in 4:
			var col := stripe if i % 2 == 0 else Color(0.86, 0.45, 0.38)
			draw_rect(Rect2(c.x - 50.0 + i * 25.0, c.y - 30.0, 25.0, 16.0), col)
		draw_rect(Rect2(c.x - 50.0, c.y - 30.0, 100.0, 16.0), Color(0.85, 0.9, 1.0, 0.5), false, 2.0)
		# 招牌小方块（草图里超市上方的小牌）
		draw_rect(Rect2(c.x - 18.0, c.y - 56.0, 36.0, 18.0), Color(0.2, 0.28, 0.4))
		draw_rect(Rect2(c.x - 18.0, c.y - 56.0, 36.0, 18.0), Color(0.85, 0.9, 1.0, 0.5), false, 2.0)

	func _plaza(c: Vector2) -> void:
		# 广场地面（椭圆）
		draw_colored_polygon(_ellipse(c, 96.0, 50.0, 28), Color(0.14, 0.19, 0.26))
		draw_polyline(_ellipse(c, 96.0, 50.0, 28), Color(0.5, 0.62, 0.82, 0.7), 2.0, true)
		# 广场旁的楼（立体小楼）
		var b := Vector2(c.x - 110.0, c.y - 28.0)
		draw_colored_polygon(PackedVector2Array([b + Vector2(0, 0), b + Vector2(34, -8), b + Vector2(34, 48), b + Vector2(0, 54)]), Color(0.32, 0.42, 0.56))
		draw_colored_polygon(PackedVector2Array([b + Vector2(34, -8), b + Vector2(58, 2), b + Vector2(58, 54), b + Vector2(34, 48)]), Color(0.24, 0.32, 0.44))
		draw_polyline(PackedVector2Array([b + Vector2(0, 0), b + Vector2(34, -8), b + Vector2(58, 2), b + Vector2(24, 10), b + Vector2(0, 0)]), Color(0.85, 0.9, 1.0, 0.6), 2.0, true)
		# 窗户
		for i in 3:
			draw_rect(Rect2(b.x + 8.0, b.y + 10.0 + i * 13.0, 14.0, 6.0), Color(1.0, 0.86, 0.52, 0.9))

	func _school(c: Vector2) -> void:
		# 两栋教学楼（立体方块，草图右上角那两个小方块）
		_building(c + Vector2(-98.0, -30.0), 44.0, 38.0, Color(0.34, 0.44, 0.58), Color(0.24, 0.32, 0.45))
		_building(c + Vector2(-40.0, -68.0), 52.0, 46.0, Color(0.38, 0.48, 0.62), Color(0.26, 0.34, 0.48))
		# 椭圆操场（跑道）
		var track := c + Vector2(58.0, -60.0)
		draw_polyline(_ellipse(track, 54.0, 34.0, 32), Color(0.7, 0.42, 0.36), 9.0, true)
		draw_polyline(_ellipse(track, 54.0, 34.0, 32), Color(0.42, 0.62, 0.48), 3.0, true)
		# 校门小旗
		draw_line(c + Vector2(-18.0, 8.0), c + Vector2(-18.0, -20.0), Color(0.8, 0.86, 0.96), 3.0)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-18.0, -20.0), c + Vector2(4.0, -14.0), c + Vector2(-18.0, -8.0)]), Color(0.86, 0.42, 0.36))

	func _building(base: Vector2, w: float, h: float, front: Color, side: Color) -> void:
		# 简易立体方块：正面 + 顶面 + 右侧面
		draw_colored_polygon(PackedVector2Array([base, base + Vector2(w, 0), base + Vector2(w, h), base + Vector2(0, h)]), front)
		draw_colored_polygon(PackedVector2Array([base, base + Vector2(w, 0), base + Vector2(w + 14.0, -8.0), base + Vector2(14.0, -8.0)]), Color(0.72, 0.8, 0.92, 0.85))
		draw_colored_polygon(PackedVector2Array([base + Vector2(w, 0), base + Vector2(w + 14.0, -8.0), base + Vector2(w + 14.0, h - 8.0), base + Vector2(w, h)]), side)
		for i in 2:
			for j in 2:
				draw_rect(Rect2(base.x + 8.0 + i * (w * 0.5), base.y + 10.0 + j * (h * 0.42), w * 0.22, h * 0.2), Color(1.0, 0.88, 0.56, 0.85))

	func _trees() -> void:
		var spots := [Vector2(1020, 618), Vector2(1068, 588), Vector2(1136, 652), Vector2(1186, 600), Vector2(1232, 644), Vector2(962, 662)]
		for p in spots:
			draw_line(p + Vector2(0, 10.0), p + Vector2(0, 30.0), Color(0.42, 0.3, 0.2), 5.0)
			draw_colored_polygon(_ellipse(p, 22.0, 20.0, 16), Color(0.2, 0.42, 0.3))
			draw_polyline(_ellipse(p, 22.0, 20.0, 16), Color(0.5, 0.72, 0.56, 0.7), 2.0, true)

	func _ellipse(c: Vector2, rx: float, ry: float, n: int) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in n:
			var a := TAU * float(i) / float(n)
			pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		pts.append(pts[0])
		return pts
