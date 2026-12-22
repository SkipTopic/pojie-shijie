class_name SchoolRideStage
extends StageBase
## 3/2 周一清晨 · 去上学的路上（手绘示意：车在公路上行驶，两侧的树向后退，旁白「我看着窗外的风景」）
## 固定机位侧俯视；车保持画面中央，路面虚线 / 行道树 / 电线杆向左滚动并循环。
## 运行期搭建（含滚动动画节点），不烘焙静态几何；场景文件 scenes/maps/school_ride.tscn 仅挂本脚本。

const SPEED := 5.2
const LOOP_MIN := -11.2
const LOOP_LEN := 22.4
const DASH_MIN := -9.5
const DASH_LEN := 19.0

var _t := 0.0
var _trees: Array[Node3D] = []
var _dashes: Array[Node3D] = []
var _wheels: Array[Node3D] = []
var _car: Node3D = null
var _car_y := 0.0


func _ready() -> void:
	player_model = "res://assets/models/characters/lin_zhou.glb"
	bgm = "bgm_town.mp3"
	spawn_point = Vector3(0.0, 0.0, 0.0)
	walk_bounds = Rect2(-0.4, -0.4, 0.8, 0.8)

	add_env(Color(0.66, 0.84, 0.97), Color(1.0, 0.96, 0.9), 0.85)

	# 固定侧俯视机位
	cam_offset = Vector3(0.0, 8.8, 8.8)
	cam_look_offset = Vector3(0.0, 0.85, -0.1)
	var anchor := Node3D.new()
	anchor.name = "CamAnchor"
	anchor.position = Vector3(0.0, 0.0, 0.0)
	add_child(anchor)
	cam_anchor = anchor

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
	sun.light_energy = 0.7
	sun.light_color = Color(1.0, 0.95, 0.84)
	add_child(sun)

	_build_ground()
	_build_road()
	_build_trees()
	_build_far_scenery()
	_build_car()

	add_omni(Vector3(0.0, 5.5, 2.0), Color(1.0, 0.96, 0.9), 0.85, 20.0)


func _build_ground() -> void:
	# 草地
	add_plane(Vector3(0.0, -0.04, 0.0), Vector2(36.0, 26.0), Color(0.44, 0.64, 0.34))
	# 人行道（路两侧浅色带）
	add_box(Vector3(0.0, 0.03, -2.05), Vector3(34.0, 0.08, 0.62), Color(0.72, 0.69, 0.62))
	add_box(Vector3(0.0, 0.03, 2.05), Vector3(34.0, 0.08, 0.62), Color(0.72, 0.69, 0.62))
	# 路缘石
	add_box(Vector3(0.0, 0.06, -1.72), Vector3(34.0, 0.12, 0.16), Color(0.82, 0.8, 0.76))
	add_box(Vector3(0.0, 0.06, 1.72), Vector3(34.0, 0.12, 0.16), Color(0.82, 0.8, 0.76))


func _build_road() -> void:
	# 沥青路面
	add_plane(Vector3(0.0, 0.0, 0.0), Vector2(34.0, 3.3), Color(0.27, 0.28, 0.33))
	# 两侧边线
	add_box(Vector3(0.0, 0.012, -1.42), Vector3(34.0, 0.012, 0.08), Color(0.86, 0.86, 0.82))
	add_box(Vector3(0.0, 0.012, 1.42), Vector3(34.0, 0.012, 0.08), Color(0.86, 0.86, 0.82))
	# 中央黄色虚线（滚动）
	var n := 10
	for i in n:
		var x := DASH_MIN + float(i) * (DASH_LEN / float(n))
		var dash := add_box(Vector3(x, 0.016, 0.0), Vector3(0.95, 0.014, 0.13), Color(0.96, 0.82, 0.36))
		_dashes.append(dash)


func _make_tree(x: float, z: float, scale_f: float, canopy_col: Color) -> void:
	var root := Node3D.new()
	root.position = Vector3(x, 0.0, z)
	root.scale = Vector3(scale_f, scale_f, scale_f)
	add_child(root)
	# 树干
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.13
	tm.bottom_radius = 0.2
	tm.height = 1.5
	tm.radial_segments = 6
	trunk.mesh = tm
	trunk.material_override = make_mat(Color(0.42, 0.3, 0.2))
	trunk.position = Vector3(0.0, 0.75, 0.0)
	root.add_child(trunk)
	# 树冠（低模球 + 侧边小球）
	var canopy := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 1.7
	sm.radial_segments = 8
	sm.rings = 4
	canopy.mesh = sm
	canopy.material_override = make_mat(canopy_col)
	canopy.position = Vector3(0.0, 2.35, 0.0)
	root.add_child(canopy)
	var side := MeshInstance3D.new()
	var sm2 := SphereMesh.new()
	sm2.radius = 0.62
	sm2.height = 1.1
	sm2.radial_segments = 7
	sm2.rings = 3
	side.mesh = sm2
	side.material_override = make_mat(canopy_col.darkened(0.08))
	side.position = Vector3(0.55, 2.05, 0.05)
	root.add_child(side)
	_trees.append(root)


func _build_trees() -> void:
	var greens := [Color(0.3, 0.56, 0.3), Color(0.36, 0.62, 0.32), Color(0.27, 0.5, 0.3)]
	var step := LOOP_LEN / 7.0
	for i in 7:
		var x := LOOP_MIN + float(i) * step
		_make_tree(x, -3.25, 0.95 + 0.08 * float(i % 3), greens[i % 3])
		_make_tree(x + step * 0.5, 3.55, 0.78 + 0.06 * float(i % 2), greens[(i + 1) % 3])


func _build_far_scenery() -> void:
	# 远处楼房剪影（静止背景）
	var cols := [Color(0.62, 0.7, 0.8), Color(0.72, 0.76, 0.82), Color(0.58, 0.66, 0.76)]
	for i in 7:
		var w := 2.0 + float(i % 3) * 0.7
		var h := 2.6 + float((i * 2) % 4) * 0.9
		add_box(Vector3(-15.0 + float(i) * 5.0, h * 0.5 - 0.1, -8.6 - float(i % 2) * 1.2), Vector3(w, h, 1.6), cols[i % 3])
	# 远处天际线（低矮山影）
	add_box(Vector3(0.0, 1.1, -12.0), Vector3(40.0, 2.6, 1.2), Color(0.55, 0.7, 0.82))
	add_box(Vector3(-7.0, 2.0, -12.2), Vector3(14.0, 4.4, 1.0), Color(0.52, 0.67, 0.8))
	add_box(Vector3(9.0, 1.8, -12.1), Vector3(12.0, 3.8, 1.0), Color(0.56, 0.71, 0.83))


func _add_car_box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, emission := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = make_mat(color, emission)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _add_wheel(parent: Node3D, pos: Vector3) -> void:
	var pivot := Node3D.new()
	pivot.position = pos
	pivot.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	parent.add_child(pivot)
	var tire := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.34
	cm.bottom_radius = 0.34
	cm.height = 0.22
	cm.radial_segments = 10
	tire.mesh = cm
	tire.material_override = make_mat(Color(0.09, 0.09, 0.11))
	pivot.add_child(tire)
	var hub := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.15
	hm.bottom_radius = 0.15
	hm.height = 0.24
	hm.radial_segments = 8
	hub.mesh = hm
	hub.material_override = make_mat(Color(0.72, 0.74, 0.78))
	pivot.add_child(hub)
	_wheels.append(tire)


func _build_car() -> void:
	# 低模轿车（车头朝 +X，即向右行驶）；位置在画面中央偏右
	_car = Node3D.new()
	_car.name = "Car"
	_car.position = Vector3(0.45, 0.0, 0.05)
	_car.scale = Vector3(1.22, 1.22, 1.22)
	add_child(_car)
	_car_y = _car.position.y
	var body_col := Color(0.2, 0.32, 0.46)
	var body_dark := Color(0.14, 0.23, 0.34)
	var glass_col := Color(0.42, 0.62, 0.78, 0.95)
	# 车身（下裙 + 主箱 + 引擎盖 + 后备箱）
	_add_car_box(_car, Vector3(0.0, 0.42, 0.0), Vector3(2.55, 0.26, 1.12), body_dark)
	_add_car_box(_car, Vector3(0.0, 0.72, 0.0), Vector3(2.62, 0.42, 1.18), body_col)
	_add_car_box(_car, Vector3(0.86, 0.95, 0.0), Vector3(0.86, 0.08, 1.1), body_col)
	_add_car_box(_car, Vector3(-0.98, 0.95, 0.0), Vector3(0.58, 0.08, 1.1), body_col)
	# 驾驶舱
	_add_car_box(_car, Vector3(-0.2, 1.14, 0.0), Vector3(1.34, 0.52, 1.04), body_col)
	_add_car_box(_car, Vector3(-0.2, 1.42, 0.0), Vector3(1.22, 0.07, 1.06), body_dark)
	# 车窗（前后挡风 + 两侧）
	_add_car_box(_car, Vector3(0.49, 1.14, 0.0), Vector3(0.05, 0.34, 0.9), glass_col, 0.25)
	_add_car_box(_car, Vector3(-0.89, 1.14, 0.0), Vector3(0.05, 0.32, 0.88), glass_col, 0.25)
	_add_car_box(_car, Vector3(-0.2, 1.16, 0.53), Vector3(1.02, 0.3, 0.035), glass_col, 0.3)
	_add_car_box(_car, Vector3(-0.2, 1.16, -0.53), Vector3(1.02, 0.3, 0.035), glass_col, 0.3)
	# 前后保险杠 + 灯
	_add_car_box(_car, Vector3(1.32, 0.5, 0.0), Vector3(0.12, 0.2, 1.14), Color(0.14, 0.15, 0.18))
	_add_car_box(_car, Vector3(-1.32, 0.5, 0.0), Vector3(0.12, 0.2, 1.14), Color(0.14, 0.15, 0.18))
	for side in [-1.0, 1.0]:
		_add_car_box(_car, Vector3(1.33, 0.76, 0.38 * side), Vector3(0.06, 0.14, 0.24), Color(1.0, 0.94, 0.7), 1.6)
		_add_car_box(_car, Vector3(-1.33, 0.76, 0.4 * side), Vector3(0.06, 0.14, 0.22), Color(1.0, 0.32, 0.28), 1.5)
	# 车轮（前 0.78 / 后 -0.8，左右 ±0.57）
	_add_wheel(_car, Vector3(0.8, 0.36, 0.57))
	_add_wheel(_car, Vector3(0.8, 0.36, -0.57))
	_add_wheel(_car, Vector3(-0.82, 0.36, 0.57))
	_add_wheel(_car, Vector3(-0.82, 0.36, -0.57))


func _process(delta: float) -> void:
	_t += delta
	var dx := SPEED * delta
	for t in _trees:
		if t == null or not is_instance_valid(t):
			continue
		t.position.x -= dx
		if t.position.x < LOOP_MIN:
			t.position.x += LOOP_LEN
	for d in _dashes:
		if d == null or not is_instance_valid(d):
			continue
		d.position.x -= dx
		if d.position.x < DASH_MIN:
			d.position.x += DASH_LEN
	if _car != null and is_instance_valid(_car):
		_car.position.y = _car_y + sin(_t * 5.2) * 0.014
		_car.rotation.z = sin(_t * 3.6) * 0.006
	for w in _wheels:
		if w != null and is_instance_valid(w):
			w.rotation.y -= delta * (SPEED / 0.34)
