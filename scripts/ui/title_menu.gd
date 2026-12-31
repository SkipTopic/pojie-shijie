class_name TitleMenu
extends CanvasLayer
## 主菜单（标题画面）：3D 背景是黑暗空间里随机漂浮的多面镜子（像太空里漂浮的碎片）
## 左侧：开始新游戏 / 读取 / 离开；左上：debug（章节入口）；右上：设置
## 背景用独立 SubViewport 渲染（own_world_3d），不干扰游戏世界相机

signal new_game_requested
signal load_requested
signal chapter_requested(idx: int)
signal settings_requested
signal quit_requested
signal debug_saturday_requested
signal debug_sunday_requested
signal debug_cheat_toggled(kind: String, on: bool)
signal debug_teleport_requested(stage_id: String)
signal debug_floor_jump_requested

const VIEW_W := 1280.0
const VIEW_H := 720.0
const MIRROR_COUNT := 12

var _root: Control = null
var _viewport: SubViewport = null
var _world: Node3D = null
var _cam: Camera3D = null
var _ui: Control = null
var _mirrors: Array = []      # [{node, base, phase, amp, speed, rot, spin}]
var _debug_open := false
var _debug_menu: DebugMenu = null
var _t := 0.0
var _built_ui_locale := ""


func _ready() -> void:
	layer = 33   # 低于各面板(38)与确认框(42)，主菜单打开设置/读取时面板显示在标题之上
	_root = Control.new()
	_root.name = "TitleRoot"
	_root.position = Vector2.ZERO
	_root.size = Vector2(VIEW_W, VIEW_H)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_build_backdrop()
	_build_ui()
	if not Loc.locale_changed.is_connected(_on_locale_changed):
		Loc.locale_changed.connect(_on_locale_changed)


# ---------------------------------------------------------------- 3D 背景：漂浮的镜子

func _build_backdrop() -> void:
	_viewport = SubViewport.new()
	_viewport.name = "TitleViewport"
	_viewport.size = Vector2i(int(VIEW_W), int(VIEW_H))
	_viewport.own_world_3d = true
	_viewport.transparent_bg = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.msaa_3d = Viewport.MSAA_DISABLED
	var container := SubViewportContainer.new()
	container.name = "TitleBackdrop"
	container.position = Vector2.ZERO
	container.size = Vector2(VIEW_W, VIEW_H)
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.add_child(_viewport)
	_root.add_child(container)

	_world = Node3D.new()
	_world.name = "MirrorSpace"
	_viewport.add_child(_world)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.016, 0.036)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.52, 0.78)
	env.ambient_light_energy = 0.5
	var we := WorldEnvironment.new()
	we.environment = env
	_world.add_child(we)

	_cam = Camera3D.new()
	_cam.name = "TitleCam"
	_cam.fov = 55.0
	_cam.position = Vector3(0.0, 0.0, 6.4)
	_cam.current = true
	_world.add_child(_cam)

	var mat_frame := StandardMaterial3D.new()
	mat_frame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_frame.albedo_color = Color(0.2, 0.25, 0.36)
	var mat_glass_a := StandardMaterial3D.new()
	mat_glass_a.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_glass_a.albedo_color = Color(0.82, 0.9, 1.0)
	var mat_glass_b := StandardMaterial3D.new()
	mat_glass_b.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_glass_b.albedo_color = Color(0.58, 0.72, 0.94)
	var mat_shine := StandardMaterial3D.new()
	mat_shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_shine.albedo_color = Color(0.97, 0.99, 1.0)

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261221
	_mirrors.clear()
	for i in MIRROR_COUNT:
		var w := rng.randf_range(0.55, 1.35)
		var h := w * rng.randf_range(0.85, 1.6)
		var node := Node3D.new()
		node.name = "Mirror_%d" % i
		# 镜框（比镜面略大一圈，深色）
		var frame := MeshInstance3D.new()
		var fbm := BoxMesh.new()
		fbm.size = Vector3(w + 0.14, h + 0.14, 0.06)
		frame.mesh = fbm
		frame.material_override = mat_frame
		frame.position = Vector3(0.0, 0.0, -0.035)
		node.add_child(frame)
		# 镜面（自发光浅蓝白，像草图里亮白的矩形）
		var glass := MeshInstance3D.new()
		var gbm := BoxMesh.new()
		gbm.size = Vector3(w, h, 0.03)
		glass.mesh = gbm
		glass.material_override = mat_glass_a if i % 3 != 1 else mat_glass_b
		node.add_child(glass)
		# 镜面斜向高光条
		var shine := MeshInstance3D.new()
		var sbm := BoxMesh.new()
		sbm.size = Vector3(w * 0.72, 0.035, 0.012)
		shine.mesh = sbm
		shine.material_override = mat_shine
		shine.position = Vector3(0.0, 0.0, 0.022)
		shine.rotation.z = deg_to_rad(34.0)
		node.add_child(shine)
		# 随机分布：x 铺满画面、y 上下、z 有前后景深（避开正中央标题/按钮区过近的位置）
		var base := Vector3(rng.randf_range(-4.1, 4.1), rng.randf_range(-2.2, 2.2), rng.randf_range(-3.6, 0.4))
		if absf(base.x) < 1.2 and absf(base.y) < 0.9:
			base.x += 1.6 if base.x >= 0.0 else -1.6
		node.position = base
		var rot := Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.75, 0.75), rng.randf_range(-0.6, 0.6))
		node.rotation = rot
		_world.add_child(node)
		_mirrors.append({
			"node": node,
			"base": base,
			"phase": rng.randf_range(0.0, TAU),
			"amp": Vector3(rng.randf_range(0.2, 0.55), rng.randf_range(0.15, 0.4), rng.randf_range(0.1, 0.3)),
			"speed": Vector3(rng.randf_range(0.10, 0.28), rng.randf_range(0.08, 0.22), rng.randf_range(0.05, 0.14)),
			"rot": rot,
			"spin": Vector3(0.0, rng.randf_range(-0.16, 0.16), rng.randf_range(-0.12, 0.12)),
		})


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	for m in _mirrors:
		var n: Node3D = m.node as Node3D
		if n == null or not is_instance_valid(n):
			continue
		var base: Vector3 = m.base
		var amp: Vector3 = m.amp
		var sp: Vector3 = m.speed
		var ph: float = m.phase
		n.position = base + Vector3(sin(_t * sp.x + ph) * amp.x, cos(_t * sp.y + ph * 1.7) * amp.y, sin(_t * sp.z + ph * 0.6) * amp.z)
		var rot: Vector3 = m.rot
		var spin: Vector3 = m.spin
		n.rotation = Vector3(rot.x + sin(_t * 0.22 + ph) * 0.18, rot.y + _t * spin.y, rot.z + sin(_t * 0.17 + ph) * 0.12 + _t * spin.z * 0.4)
	if _cam != null and is_instance_valid(_cam):
		_cam.position = Vector3(sin(_t * 0.13) * 0.35, sin(_t * 0.09) * 0.18, 6.4)
		_cam.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)


# ---------------------------------------------------------------- 界面

func _on_locale_changed(_loc: String) -> void:
	_build_ui()


func _build_ui() -> void:
	_built_ui_locale = Loc.locale
	_debug_menu = null
	if _ui != null:
		_ui.queue_free()
	_ui = Control.new()
	_ui.name = "TitleUI"
	_ui.position = Vector2.ZERO
	_ui.size = Vector2(VIEW_W, VIEW_H)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_ui)

	# 标题（草图中位于中上偏右）
	var title := UiKit.make_label(_ui, Loc.t("ui.title.game"), Vector2(576, 82), 84, Color(0.96, 0.98, 1.0), 460, HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.08, 0.92))
	title.add_theme_constant_override("outline_size", 12)

	# 左侧：开始新游戏 / 读取 / 离开
	var bx := 72.0
	var by := 394.0
	var b_new := _menu_button(Loc.t("ui.title.new_game"), Vector2(bx, by), Vector2(280.0, 60.0), 28)
	b_new.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_confirm.ogg", -8.0)
		new_game_requested.emit())
	var has_save := SaveSystem.latest_slot() > 0
	var b_load := _menu_button(Loc.t("ui.title.load"), Vector2(bx, by + 78.0), Vector2(280.0, 60.0), 28)
	b_load.disabled = not has_save
	b_load.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		load_requested.emit())
	var b_quit := _menu_button(Loc.t("ui.title.quit"), Vector2(bx, by + 156.0), Vector2(280.0, 60.0), 28)
	b_quit.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		quit_requested.emit())

	# 左上：debug（展开章节入口）
	var b_debug := _menu_button(Loc.t("ui.title.debug"), Vector2(24.0, 20.0), Vector2(150.0, 54.0), 24, false)
	b_debug.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -12.0)
		_debug_open = not _debug_open
		_build_ui())
	# 右上：设置
	var b_settings := _menu_button(Loc.t("ui.menu.settings"), Vector2(VIEW_W - 24.0 - 150.0, 20.0), Vector2(150.0, 54.0), 26, false)
	b_settings.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		settings_requested.emit())

	# 底部版本信息
	UiKit.make_label(_ui, Loc.t("ui.title.footer"), Vector2(0.0, 680.0), 16, Color(0.55, 0.62, 0.76), VIEW_W, HORIZONTAL_ALIGNMENT_CENTER)

	if _debug_open:
		_build_debug_panel()


func _build_debug_panel() -> void:
	# 与游戏内设置「调试」共用同一套 DebugMenu 界面/功能
	var dm := DebugMenu.new()
	dm.name = "DebugMenu"
	dm.in_game = false
	_ui.add_child(dm)
	_debug_menu = dm
	dm.chapter_requested.connect(func(idx: int) -> void:
		_debug_open = false
		chapter_requested.emit(idx))
	dm.jump_saturday_requested.connect(func() -> void:
		_debug_open = false
		debug_saturday_requested.emit())
	dm.jump_sunday_requested.connect(func() -> void:
		_debug_open = false
		debug_sunday_requested.emit())
	dm.cheat_toggled.connect(func(kind: String, on: bool) -> void:
		debug_cheat_toggled.emit(kind, on))
	dm.teleport_requested.connect(func(stage_id: String) -> void:
		_debug_open = false
		debug_teleport_requested.emit(stage_id))
	dm.floor_jump_requested.connect(func() -> void:
		_debug_open = false
		debug_floor_jump_requested.emit())
	dm.closed.connect(func() -> void:
		_debug_open = false
		_build_ui())


## 刷新已打开的调试菜单（作弊开关状态/日期变化后）
func refresh_debug() -> void:
	if _debug_menu != null and is_instance_valid(_debug_menu):
		_debug_menu.refresh()


func _menu_button(text: String, pos: Vector2, sz: Vector2, fsize: int, align_left := true) -> Button:
	return _menu_button_in(_ui, text, pos, sz, fsize, align_left)


func _menu_button_in(parent: Control, text: String, pos: Vector2, sz: Vector2, fsize: int, align_left := true) -> Button:
	var b := UiKit.make_button(parent, text, pos, sz, fsize)
	if align_left:
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb := b.get_theme_stylebox(st)
		if sb is StyleBoxFlat:
			var d := sb.duplicate() as StyleBoxFlat
			d.content_margin_left = 24
			d.content_margin_right = 16
			b.add_theme_stylebox_override(st, d)
	return b


func close_debug() -> void:
	if _debug_open:
		_debug_open = false
		_build_ui()


func is_debug_open() -> bool:
	return _debug_open
