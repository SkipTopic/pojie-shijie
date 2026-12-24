class_name MonsterPreview
extends SubViewportContainer
## 怪物 3D 预览（独立 SubViewport + 透明背景）：用于怪物图鉴右侧展示
## 怪物 GLB 是单网格模型（无关节层级），按包围盒自动居中/取景，缓慢自转展示 3D 外形

var model_path := ""
var _vp: SubViewport = null
var _pivot: Node3D = null
var _cam: Camera3D = null
var _spin := 0.45
var _t := 0.0


func setup(p_model_path: String, view_size: Vector2, spin_speed := 0.45) -> void:
	model_path = p_model_path
	position = Vector2.ZERO
	size = view_size
	stretch = true
	stretch_shrink = 1
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spin = spin_speed

	_vp = SubViewport.new()
	_vp.size = Vector2i(maxi(8, int(view_size.x)), maxi(8, int(view_size.y)))
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if spin_speed != 0.0 else SubViewport.UPDATE_ONCE
	add_child(_vp)

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.86, 0.9, 1.0)
	env.ambient_light_energy = 0.95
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
	fill.light_energy = 0.55
	fill.light_color = Color(0.72, 0.84, 1.0)
	_vp.add_child(fill)

	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	_vp.add_child(_pivot)

	var aabb := AABB(Vector3(-0.5, -0.5, -0.5), Vector3(1.0, 1.0, 1.0))
	if model_path != "" and ResourceLoader.exists(model_path):
		var ps := load(model_path) as PackedScene
		if ps != null:
			var inst := ps.instantiate() as Node3D
			if inst != null:
				_pivot.add_child(inst)
				var boxes: Array = []
				_collect_aabb(inst, Transform3D.IDENTITY, boxes)
				if not boxes.is_empty():
					var box: AABB = boxes[0]
					for bi in range(1, boxes.size()):
						box = box.merge(boxes[bi])
					if box.size.length() > 0.001:
						aabb = box
						var center := box.position + box.size * 0.5
						inst.position -= Vector3(center.x, center.y, center.z)

	var aspect := view_size.x / maxf(1.0, view_size.y)
	var half_tan := tan(deg_to_rad(15.0))   # fov 30
	var wide := sqrt(aabb.size.x * aabb.size.x + aabb.size.z * aabb.size.z)
	var need_h := maxf(aabb.size.y, 0.2) * 1.18
	var need_w := maxf(wide, 0.2) * 1.12
	var dist := maxf(need_h, need_w / maxf(0.05, aspect)) / (2.0 * half_tan)
	dist = maxf(dist, 1.1)

	_cam = Camera3D.new()
	_cam.fov = 30.0
	_cam.current = true
	var elev := dist * 0.24
	_cam.position = Vector3(0.0, elev, dist)
	_cam.rotation = Vector3(-atan2(elev, dist), 0.0, 0.0)
	_vp.add_child(_cam)


func _collect_aabb(node: Node, parent_xform: Transform3D, boxes: Array) -> void:
	var xf := parent_xform
	if node is Node3D:
		xf = parent_xform * (node as Node3D).transform
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			var b := _transform_aabb(mi.get_aabb(), xf)
			boxes.append(b)
	for c in node.get_children():
		_collect_aabb(c, xf, boxes)


func _transform_aabb(a: AABB, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	for i in 8:
		var p := a.position + Vector3(
			a.size.x * (1.0 if (i & 1) != 0 else 0.0),
			a.size.y * (1.0 if (i & 2) != 0 else 0.0),
			a.size.z * (1.0 if (i & 4) != 0 else 0.0))
		var q := xf * p
		if first:
			out = AABB(q, Vector3.ZERO)
			first = false
		else:
			out = out.expand(q)
	return out


func _process(delta: float) -> void:
	if _pivot == null or not is_instance_valid(_pivot):
		return
	if _spin == 0.0:
		return
	_t += delta
	_pivot.rotation.y += _spin * delta
