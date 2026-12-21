class_name StatusHubPanel
extends CanvasLayer
## 状态面板（手绘「状态面板」示意图）：七块悬浮框像水缸里的鱼一样在屏幕里无规律游走
## 背包 / 状态 / 武器 / 社交 / 队友状态 / 技能 / ??? —— 点击进入对应子面板；右上「返回」关闭

signal closed
signal tile_requested(tile_id: String)

## 七块悬浮框：初始位置与大小按手绘示意图比例（1280×720）
const TILES := [
	{"id": "backpack", "key": "ui.hub.backpack", "rect": Rect2(96, 74, 290, 122), "fsize": 34},
	{"id": "status", "key": "ui.hub.status", "rect": Rect2(398, 64, 206, 350), "fsize": 34},
	{"id": "weapons", "key": "ui.hub.weapons", "rect": Rect2(664, 124, 178, 172), "fsize": 30},
	{"id": "social", "key": "ui.hub.social", "rect": Rect2(884, 158, 176, 164), "fsize": 30},
	{"id": "teammates", "key": "ui.hub.teammates", "rect": Rect2(618, 332, 296, 134), "fsize": 32},
	{"id": "skills", "key": "ui.hub.skills", "rect": Rect2(956, 338, 182, 186), "fsize": 30},
	{"id": "mystery", "key": "ui.hub.mystery", "rect": Rect2(156, 242, 182, 336), "fsize": 34},
]
const VIEW_W := 1280.0
const VIEW_H := 720.0
const MARGIN := 16.0
const BACK_RECT := Rect2(1044, 36, 160, 70)

var _root: Control = null
var _open := false
var _tiles: Array = []      # [{id, node: Button, pos, vel, dir, speed, wander, size}]
var _overlay: Control = null
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	layer = 38
	visible = false
	_rng.seed = 20090301
	if not Loc.locale_changed.is_connected(_on_locale_changed):
		Loc.locale_changed.connect(_on_locale_changed)


func is_open() -> bool:
	return _open


func open() -> void:
	_open = true
	visible = true
	_reset_motion()
	_rebuild()


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	_overlay = null
	closed.emit()


## 打开子面板时暂时隐藏（保留打开状态；子面板返回后 show_again）
func hide_for_sub() -> void:
	visible = false


func show_again() -> void:
	if _open:
		visible = true
		_overlay = null
		_rebuild()


func _on_locale_changed(_loc: String) -> void:
	if _open:
		_rebuild()


# ---------------------------------------------------------------- 游走（像水缸里的鱼）

func _reset_motion() -> void:
	_tiles.clear()
	for i in TILES.size():
		var d: Dictionary = TILES[i]
		var r: Rect2 = d.rect
		var ang := _rng.randf_range(0.0, TAU)
		var pos := r.position + Vector2(_rng.randf_range(-18.0, 18.0), _rng.randf_range(-14.0, 14.0))
		pos.x = clampf(pos.x, MARGIN, VIEW_W - r.size.x - MARGIN)
		pos.y = clampf(pos.y, MARGIN, VIEW_H - r.size.y - MARGIN)
		_tiles.append({
			"id": str(d.id),
			"node": null,
			"pos": pos,
			"dir": Vector2.RIGHT.rotated(ang),
			"vel": Vector2.ZERO,
			"speed": _rng.randf_range(24.0, 46.0),
			"wander": _rng.randf_range(0.6, 3.2),
			"size": r.size,
		})


func _process(delta: float) -> void:
	if not _open or not visible or _tiles.is_empty():
		return
	var dt := minf(delta, 0.05)
	for t in _tiles:
		var node: Button = t.node as Button
		if node == null or not is_instance_valid(node):
			continue
		var size: Vector2 = t.size
		# 不定期换方向（随机目标方向 + 平滑转向），偶尔改变速度 → 无规律游动
		t.wander = float(t.wander) - dt
		if float(t.wander) <= 0.0:
			t.wander = _rng.randf_range(1.8, 4.6)
			t.dir = Vector2.RIGHT.rotated(_rng.randf_range(0.0, TAU))
			t.speed = _rng.randf_range(22.0, 48.0)
		var dir: Vector2 = t.dir
		var vel: Vector2 = t.vel
		vel = vel.lerp(dir * float(t.speed), clampf(dt * 1.1, 0.0, 1.0))
		var pos: Vector2 = t.pos + vel * dt
		# 屏幕边界反弹
		if pos.x < MARGIN:
			pos.x = MARGIN
			dir.x = absf(dir.x)
			vel.x = absf(vel.x)
		elif pos.x > VIEW_W - size.x - MARGIN:
			pos.x = VIEW_W - size.x - MARGIN
			dir.x = -absf(dir.x)
			vel.x = -absf(vel.x)
		if pos.y < MARGIN:
			pos.y = MARGIN
			dir.y = absf(dir.y)
			vel.y = absf(vel.y)
		elif pos.y > VIEW_H - size.y - MARGIN:
			pos.y = VIEW_H - size.y - MARGIN
			dir.y = -absf(dir.y)
			vel.y = -absf(vel.y)
		# 避开右上角「返回」按钮
		var my := Rect2(pos, size).grow(10.0)
		if my.intersects(BACK_RECT):
			var push := (pos + size * 0.5) - (BACK_RECT.position + BACK_RECT.size * 0.5)
			if push.length() < 1.0:
				push = Vector2(-1.0, 0.4)
			push = push.normalized()
			dir = (dir * 0.5 + push).normalized()
			vel = vel.bounce(push) * 0.6 + push * 26.0
			pos += push * 1.6
		# 块与块之间轻微互斥（像鱼群一样互相绕开）
		for o in _tiles:
			if o == t:
				continue
			var opos: Vector2 = o.pos
			var osize: Vector2 = o.size
			var other := Rect2(opos, osize).grow(6.0)
			if my.intersects(other):
				var d2 := (pos + size * 0.5) - (opos + osize * 0.5)
				if d2.length() < 1.0:
					d2 = Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0))
				var n := d2.normalized()
				pos += n * 22.0 * dt
				dir = (dir * 0.6 + n).normalized()
				vel += n * 18.0 * dt
		t.dir = dir
		t.vel = vel
		t.pos = pos
		node.position = pos


# ---------------------------------------------------------------- 界面

func _rebuild() -> void:
	if _root != null:
		_root.queue_free()
	_root = Control.new()
	_root.name = "HubRoot"
	_root.position = Vector2.ZERO
	_root.size = Vector2(VIEW_W, VIEW_H)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.035, 0.80)
	dim.position = Vector2.ZERO
	dim.size = Vector2(VIEW_W, VIEW_H)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)

	UiKit.make_label(_root, Loc.t("ui.hub.hint"), Vector2(24.0, 684.0), 18, Color(0.62, 0.7, 0.86), 700)

	# 右上「返回」
	var back := _tile_button(Loc.t("ui.common.back"), Vector2(1048.0, 40.0), Vector2(150.0, 64.0), 28, false)
	back.position = Vector2(1048.0, 40.0)
	back.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		close())

	# 七块游走的方块
	for i in _tiles.size():
		var t: Dictionary = _tiles[i]
		var def := {}
		for d in TILES:
			if str(d.id) == str(t.id):
				def = d
				break
		var is_mystery := str(t.id) == "mystery"
		var size: Vector2 = t.size
		var b := _tile_button(Loc.t(str(def.key)), t.pos, size, int(def.fsize), is_mystery)
		b.name = "Tile_" + str(t.id)
		b.pressed.connect(_on_tile_pressed.bind(str(t.id)))
		t.node = b

	if _overlay != null:
		_build_overlay()


func _tile_button(text: String, pos: Vector2, sz: Vector2, fsize: int, dim_text := false) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = sz
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", Loc.font())
	b.add_theme_font_size_override("font_size", fsize)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.10, 0.19, 0.92)
	sb.border_color = Color(0.62, 0.76, 0.98, 0.9)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(16)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0.0, 3.0)
	b.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate() as StyleBoxFlat
	sbh.bg_color = Color(0.15, 0.24, 0.42, 0.97)
	sbh.border_color = Color(1.0, 0.9, 0.62, 0.95)
	b.add_theme_stylebox_override("hover", sbh)
	b.add_theme_stylebox_override("pressed", sbh)
	b.add_theme_stylebox_override("focus", sbh)
	b.add_theme_color_override("font_color", Color(0.62, 0.68, 0.8) if dim_text else Color(0.95, 0.97, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.72))
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.95, 0.72))
	_root.add_child(b)
	return b


func _on_tile_pressed(tile_id: String) -> void:
	AudioManager.play_sfx("ui_click.ogg", -10.0)
	if tile_id == "mystery":
		_overlay = Control.new()
		_overlay.name = "MysteryOverlay"
		_overlay.position = Vector2.ZERO
		_overlay.size = Vector2(VIEW_W, VIEW_H)
		_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
		_root.add_child(_overlay)
		_build_overlay()
		return
	tile_requested.emit(tile_id)


func _build_overlay() -> void:
	if _overlay == null:
		return
	for c in _overlay.get_children():
		c.queue_free()
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.6)
	dim.position = Vector2.ZERO
	dim.size = Vector2(VIEW_W, VIEW_H)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(dim)
	var panel := UiKit.make_panel(_overlay, Vector2(420.0, 200.0), Vector2(440.0, 320.0), Color(0.05, 0.07, 0.13, 0.97), Color(0.62, 0.76, 0.98, 0.95))
	UiKit.make_label(panel, Loc.t("ui.hub.mystery"), Vector2(0.0, 48.0), 64, Color(0.85, 0.88, 0.95), 440.0, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.make_label(panel, Loc.t("ui.hub.mystery_desc"), Vector2(0.0, 150.0), 26, UiKit.C_DIM, 440.0, HORIZONTAL_ALIGNMENT_CENTER)
	var b := UiKit.make_button(panel, Loc.t("ui.common.back"), Vector2(145.0, 226.0), Vector2(150.0, 56.0), 26)
	b.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		_overlay.queue_free()
		_overlay = null)


func _input(event: InputEvent) -> void:
	if not _open or not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if _overlay != null:
			_overlay.queue_free()
			_overlay = null
		else:
			close()
		get_viewport().set_input_as_handled()
