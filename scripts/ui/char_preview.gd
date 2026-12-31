class_name CharPreview
extends SubViewportContainer
## 人物 3D 预览（独立 SubViewport + 透明背景）：用于个人状态栏 / 社交 / 队友状态面板
## mode: "full" 全身 / "bust" 半身 / "face" 头像特写
## once=true 时只渲染一帧（列表缩略图省性能）；spin / idle 不为 0 时持续渲染

const SeasonOutfit := preload("res://scripts/systems/season_outfit.gd")

var _vp: SubViewport = null
var _pivot: Node3D = null
var _cam: Camera3D = null
var _spin := 0.0
var _idle := 0.0
var _t := 0.0
var _phase := 0.0


func setup(model_path: String, view_size: Vector2, mode := "full", once := true, spin := 0.0, idle := 0.0, phase := 0.0) -> void:
	position = Vector2.ZERO
	size = view_size
	stretch = true
	stretch_shrink = 1
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spin = spin
	_idle = idle
	_phase = phase
	_vp = SubViewport.new()
	_vp.size = Vector2i(maxi(8, int(view_size.x)), maxi(8, int(view_size.y)))
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE if (once and spin == 0.0 and idle == 0.0) else SubViewport.UPDATE_ALWAYS
	add_child(_vp)

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.86, 0.9, 1.0)
	env.ambient_light_energy = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-32.0, 26.0, 0.0)
	key.light_energy = 1.0
	key.light_color = Color(1.0, 0.97, 0.92)
	_vp.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-8.0, -140.0, 0.0)
	fill.light_energy = 0.5
	fill.light_color = Color(0.72, 0.84, 1.0)
	_vp.add_child(fill)

	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	_vp.add_child(_pivot)
	var resolved_path := SeasonOutfit.resolve_path(model_path)
	if resolved_path != "" and ResourceLoader.exists(resolved_path):
		var ps: PackedScene = load(resolved_path)
		if ps != null:
			var rig := CharacterRig.new()
			rig.name = "PreviewRig"
			_pivot.add_child(rig)
			rig.setup(ps.instantiate())

	_cam = Camera3D.new()
	_cam.fov = 30.0
	var aspect := view_size.x / maxf(1.0, view_size.y)
	var half_tan := tan(deg_to_rad(_cam.fov * 0.5))
	var need_h := 2.05
	var need_w := 0.82
	var center_y := 0.92
	match mode:
		"bust":
			need_h = 0.86
			need_w = 0.52
			center_y = 1.36
		"face":
			need_h = 0.52
			need_w = 0.42
			center_y = 1.5
	var dist := maxf(need_h, need_w / maxf(0.05, aspect)) / (2.0 * half_tan)
	_cam.position = Vector3(0.0, center_y, dist)
	_cam.current = true
	_vp.add_child(_cam)


func _process(delta: float) -> void:
	if _pivot == null or not is_instance_valid(_pivot):
		return
	if _spin == 0.0 and _idle == 0.0:
		return
	_t += delta
	if _spin != 0.0:
		_pivot.rotation.y += _spin * delta
	if _idle != 0.0:
		_pivot.rotation.y = sin(_t * 0.55 + _phase) * _idle
