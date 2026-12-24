class_name SchoolRideStage
extends StageBase
## 去上学的路上（双车道右侧行驶 + 对向车流 + 滚动街景/房子 + 随机堵车事件）
## 固定机位侧俯视：本车在行进方向右侧车道（z=+LANE_Z，靠画面下方），
## 对向车在另一条车道（z=-LANE_Z，以对向视角也是靠右行驶），自右向左驶来。
## 路面虚线 / 行道树 / 房子 / 街景向左滚动循环；对向车自右向左驶来。
## 运行期搭建（含滚动动画节点），不烘焙静态几何；场景文件 scenes/maps/school_ride.tscn 仅挂本脚本。

const SPEED := 5.2
const ONCOMING_SPEED := 4.8
const ROAD_HALF_W := 2.05
const LANE_Z := 1.02
const SCENERY_MIN := -12.0
const SCENERY_LEN := 24.0
const DASH_MIN := -12.0
const DASH_LEN := 24.0
const HOUSE_MIN := -14.0
const HOUSE_LEN := 28.0
const FAR_HOUSE_MIN := -20.0
const FAR_HOUSE_LEN := 40.0
const ONCOMING_MIN := -11.5
const ONCOMING_LEN := 23.0
const JAM_DECEL_TIME := 1.15
const JAM_ACCEL_TIME := 1.45
const WHEEL_R := 0.33

var jam_active := false
var jam_played := false
var speed_factor := 1.0
var _jam_target := 1.0
var _brake_lean := 0.0
var _brakes_on := false
var _t := 0.0
var _trees: Array[Node3D] = []
var _dashes: Array[Node3D] = []
var _houses: Array[Dictionary] = []      # {node, speed_mul, min_x, len}
var _same_lane: Array[Dictionary] = []   # {node, wheels, brakes}
var _oncoming: Array[Dictionary] = []    # {node, wheels}
var _car: Node3D = null
var _car_wheels: Array[MeshInstance3D] = []
var _car_brake_mats: Array[StandardMaterial3D] = []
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
	_build_houses()
	_build_far_scenery()
	_build_traffic()
	_build_car()

	add_omni(Vector3(0.0, 5.5, 2.0), Color(1.0, 0.96, 0.9), 0.85, 20.0)


func _build_ground() -> void:
	# 草地
	add_plane(Vector3(0.0, -0.04, -8.0), Vector2(70.0, 60.0), Color(0.44, 0.64, 0.34))
	# 人行道（路两侧浅色带）
	add_box(Vector3(0.0, 0.03, -(ROAD_HALF_W + 0.42)), Vector3(48.0, 0.08, 0.7), Color(0.72, 0.69, 0.62))
	add_box(Vector3(0.0, 0.03, ROAD_HALF_W + 0.42), Vector3(48.0, 0.08, 0.7), Color(0.72, 0.69, 0.62))
	# 路缘石
	add_box(Vector3(0.0, 0.06, -(ROAD_HALF_W + 0.06)), Vector3(48.0, 0.12, 0.16), Color(0.82, 0.8, 0.76))
	add_box(Vector3(0.0, 0.06, ROAD_HALF_W + 0.06), Vector3(48.0, 0.12, 0.16), Color(0.82, 0.8, 0.76))


func _build_road() -> void:
	# 双向两车道沥青路面
	add_plane(Vector3(0.0, 0.0, 0.0), Vector2(48.0, ROAD_HALF_W * 2.0), Color(0.27, 0.28, 0.33))
	# 两侧边线
	add_box(Vector3(0.0, 0.012, -(ROAD_HALF_W - 0.14)), Vector3(48.0, 0.012, 0.08), Color(0.86, 0.86, 0.82))
	add_box(Vector3(0.0, 0.012, ROAD_HALF_W - 0.14), Vector3(48.0, 0.012, 0.08), Color(0.86, 0.86, 0.82))
	# 中央黄色虚线（滚动）
	var n := 12
	for i in n:
		var x := DASH_MIN + float(i) * (DASH_LEN / float(n))
		var dash := add_box(Vector3(x, 0.016, 0.0), Vector3(1.1, 0.014, 0.13), Color(0.96, 0.82, 0.36))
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
	var step := SCENERY_LEN / 8.0
	for i in 8:
		var x := SCENERY_MIN + float(i) * step
		_make_tree(x, -3.65, 0.95 + 0.08 * float(i % 3), greens[i % 3])
		_make_tree(x + step * 0.5, 3.7, 0.78 + 0.06 * float(i % 2), greens[(i + 1) % 3])


func _box_in(parent: Node3D, pos: Vector3, size: Vector3, color: Color, emission := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = make_mat(color, emission)
	mi.position = pos
	parent.add_child(mi)
	return mi


## 低模房子/住宅楼：正面（+Z）朝向马路，平面屋顶带女儿墙/水箱或坡屋顶，逐层窗户
func _make_house(x: float, z: float, w: float, depth: float, h: float, wall_col: Color, roof_col: Color,
		floors: int, shop: bool, pitched: bool, apartment: bool) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(x, 0.0, z)
	add_child(root)
	# 主体
	_box_in(root, Vector3(0.0, h * 0.5, 0.0), Vector3(w, h, depth), wall_col)
	# 屋顶 / 檐口
	if pitched:
		var roof := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(depth + 0.5, 1.15, w + 0.5)
		roof.mesh = pm
		roof.material_override = make_mat(roof_col)
		roof.position = Vector3(0.0, h + 0.575, 0.0)
		roof.rotation_degrees = Vector3(0.0, 90.0, 0.0)
		root.add_child(roof)
	else:
		_box_in(root, Vector3(0.0, h + 0.12, 0.0), Vector3(w + 0.36, 0.24, depth + 0.36), roof_col)
		if apartment:
			# 楼梯间 + 屋顶水箱
			_box_in(root, Vector3(w * 0.22, h + 0.62, -depth * 0.12), Vector3(w * 0.3, 0.8, depth * 0.35), wall_col.darkened(0.12))
			var tank := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.32
			cm.bottom_radius = 0.36
			cm.height = 0.8
			cm.radial_segments = 8
			tank.mesh = cm
			tank.material_override = make_mat(Color(0.62, 0.66, 0.7))
			tank.position = Vector3(-w * 0.26, h + 0.65, -depth * 0.1)
			root.add_child(tank)
	# 正面（+Z）窗户
	var front_z := depth * 0.5 + 0.035
	var floor_h := h / float(maxi(1, floors))
	var cols := maxi(2, int(w / 1.05))
	for f in floors:
		var base_y := floor_h * float(f)
		if apartment:
			# 每层阳台板 + 栏板
			_box_in(root, Vector3(0.0, base_y + 0.55, depth * 0.5 + 0.2), Vector3(w * 0.9, 0.08, 0.36), wall_col.lightened(0.08))
			_box_in(root, Vector3(0.0, base_y + 0.85, depth * 0.5 + 0.36), Vector3(w * 0.9, 0.52, 0.05), wall_col.darkened(0.08))
		var wy := base_y + floor_h * (0.68 if apartment else 0.58)
		if f == 0 and shop:
			# 底商店铺：大玻璃橱窗 + 招牌 + 门
			_box_in(root, Vector3(-w * 0.12, 1.05, front_z), Vector3(w * 0.55, 1.15, 0.07), Color(0.36, 0.52, 0.66), 0.12)
			_box_in(root, Vector3(w * 0.32, 0.95, front_z), Vector3(0.62, 1.8, 0.09), Color(0.3, 0.24, 0.2))
			_box_in(root, Vector3(0.0, 1.95, front_z + 0.02), Vector3(w * 0.82, 0.36, 0.08), roof_col.lightened(0.08))
			continue
		if f == 0 and not apartment:
			# 住宅底层：门
			_box_in(root, Vector3(-w * 0.22, 0.95, front_z), Vector3(0.66, 1.7, 0.08), Color(0.32, 0.25, 0.2))
		var col_step := (w - 0.9) / float(cols)
		for c in cols:
			var wx := -w * 0.5 + 0.45 + col_step * (float(c) + 0.5)
			if f == 0 and not apartment and absf(wx - (-w * 0.22)) < 0.55:
				continue
			var lit := ((f * 7 + c * 3 + int(absf(x) * 10.0)) % 11) == 0
			var wcol := Color(1.0, 0.86, 0.56) if lit else Color(0.25, 0.36, 0.5)
			_box_in(root, Vector3(wx, wy, front_z), Vector3(0.48, 0.62, 0.06), wcol, 0.35 if lit else 0.08)
			_box_in(root, Vector3(wx, wy - 0.35, front_z + 0.01), Vector3(0.58, 0.06, 0.1), wall_col.darkened(0.2))
	return root


func _build_houses() -> void:
	var walls := [Color(0.86, 0.82, 0.72), Color(0.79, 0.74, 0.66), Color(0.73, 0.79, 0.81), Color(0.85, 0.76, 0.69), Color(0.9, 0.87, 0.79)]
	var roofs := [Color(0.46, 0.29, 0.25), Color(0.34, 0.37, 0.41), Color(0.52, 0.31, 0.28), Color(0.39, 0.43, 0.47)]
	# 近排：两三层临街小楼（视差 0.72，向左滚动循环）
	var step := HOUSE_LEN / 7.0
	for i in 7:
		var x := HOUSE_MIN + float(i) * step
		var w := 3.0 + float((i * 2) % 3) * 0.5
		var h := 4.4 + float((i * 3) % 3) * 1.25
		var floors := 2 + (i % 2)
		var node := _make_house(x, -8.7 - float(i % 2) * 0.6, w, 2.8, h, walls[i % walls.size()], roofs[i % roofs.size()],
			floors, i % 3 == 0, i % 2 == 1, false)
		_houses.append({"node": node, "speed_mul": 0.72, "min_x": HOUSE_MIN, "len": HOUSE_LEN})
	# 远排：高层住宅楼（视差 0.42）
	var far_cols := [Color(0.62, 0.7, 0.8), Color(0.72, 0.76, 0.82), Color(0.58, 0.66, 0.76), Color(0.68, 0.73, 0.76)]
	var far_step := FAR_HOUSE_LEN / 6.0
	for i in 6:
		var x := FAR_HOUSE_MIN + float(i) * far_step
		var w := 4.8 + float((i * 2) % 3) * 0.8
		var h := 8.5 + float((i * 3) % 4) * 1.9
		var node := _make_house(x, -14.2 - float(i % 2) * 1.2, w, 3.2, h, far_cols[i % far_cols.size()], Color(0.36, 0.39, 0.44),
			4 + (i % 2), false, false, true)
		_houses.append({"node": node, "speed_mul": 0.42, "min_x": FAR_HOUSE_MIN, "len": FAR_HOUSE_LEN})


func _build_far_scenery() -> void:
	# 远处天际线（低矮山影，静止远景）
	add_box(Vector3(0.0, 2.2, -27.0), Vector3(64.0, 5.2, 1.6), Color(0.58, 0.72, 0.84))
	add_box(Vector3(-12.0, 3.6, -27.2), Vector3(22.0, 7.8, 1.4), Color(0.55, 0.69, 0.82))
	add_box(Vector3(14.0, 3.0, -27.1), Vector3(20.0, 6.6, 1.4), Color(0.59, 0.73, 0.85))


func _add_car_box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, emission := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = make_mat(color, emission)
	mi.position = pos
	parent.add_child(mi)
	return mi


## 尾灯专用材质（独立实例，堵车时可单独调亮刹车灯）
func _add_glow_box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, energy: float, mats: Array) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.5
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	mats.append(m)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


func _add_wheel(parent: Node3D, pos: Vector3, radius: float, width: float, wheels: Array) -> void:
	var pivot := Node3D.new()
	pivot.position = pos
	pivot.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	parent.add_child(pivot)
	var tire := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = width
	cm.radial_segments = 10
	tire.mesh = cm
	tire.material_override = make_mat(Color(0.09, 0.09, 0.11))
	pivot.add_child(tire)
	var hub := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = radius * 0.45
	hm.bottom_radius = radius * 0.45
	hm.height = width + 0.02
	hm.radial_segments = 8
	hub.mesh = hm
	hub.material_override = make_mat(Color(0.72, 0.74, 0.78))
	pivot.add_child(hub)
	wheels.append(tire)


## 低模车辆（车头朝 +X）：sedan / van / truck / pickup；meta 保存 wheels 与 brake_mats
func _build_vehicle(kind: String, body_col: Color) -> Node3D:
	var root := Node3D.new()
	var wheels: Array = []
	var brake_mats: Array = []
	var dark := body_col.darkened(0.3)
	var glass := Color(0.42, 0.62, 0.78, 0.95)
	if kind == "van":
		# 面包车 / 小客车
		_add_car_box(root, Vector3(0.0, 0.48, 0.0), Vector3(3.3, 0.36, 1.24), dark)
		_add_car_box(root, Vector3(0.0, 0.98, 0.0), Vector3(3.36, 0.66, 1.3), body_col)
		_add_car_box(root, Vector3(-0.1, 1.56, 0.0), Vector3(3.02, 0.56, 1.24), body_col)
		_add_car_box(root, Vector3(-0.1, 1.86, 0.0), Vector3(3.08, 0.07, 1.26), dark)
		_add_car_box(root, Vector3(1.44, 1.52, 0.0), Vector3(0.06, 0.44, 1.08), glass, 0.25)
		for side in [-1.0, 1.0]:
			_add_car_box(root, Vector3(0.55, 1.56, 0.63 * side), Vector3(1.0, 0.4, 0.035), glass, 0.25)
			_add_car_box(root, Vector3(-0.55, 1.56, 0.63 * side), Vector3(0.9, 0.4, 0.035), glass, 0.25)
		_add_car_box(root, Vector3(1.7, 0.52, 0.0), Vector3(0.12, 0.22, 1.24), Color(0.14, 0.15, 0.18))
		_add_car_box(root, Vector3(-1.68, 0.52, 0.0), Vector3(0.12, 0.22, 1.24), Color(0.14, 0.15, 0.18))
		for side in [-1.0, 1.0]:
			_add_car_box(root, Vector3(1.7, 0.82, 0.46 * side), Vector3(0.06, 0.14, 0.22), Color(1.0, 0.94, 0.7), 1.4)
			_add_glow_box(root, Vector3(-1.7, 0.82, 0.46 * side), Vector3(0.06, 0.16, 0.22), Color(1.0, 0.32, 0.28), 1.2, brake_mats)
		for wx in [1.12, -1.12]:
			for wz in [0.62, -0.62]:
				_add_wheel(root, Vector3(wx, 0.34, wz), 0.32, 0.2, wheels)
	elif kind == "truck":
		# 厢式货车
		_add_car_box(root, Vector3(0.0, 0.5, 0.0), Vector3(3.7, 0.28, 1.2), Color(0.2, 0.21, 0.23))
		_add_car_box(root, Vector3(1.22, 0.95, 0.0), Vector3(1.15, 1.18, 1.28), body_col)
		_add_car_box(root, Vector3(1.82, 1.12, 0.0), Vector3(0.06, 0.48, 1.05), glass, 0.25)
		for side in [-1.0, 1.0]:
			_add_car_box(root, Vector3(1.25, 1.15, 0.645 * side), Vector3(0.66, 0.42, 0.04), glass, 0.25)
		_add_car_box(root, Vector3(1.86, 0.55, 0.0), Vector3(0.1, 0.22, 1.26), Color(0.14, 0.15, 0.18))
		_add_car_box(root, Vector3(-0.62, 1.28, 0.0), Vector3(2.42, 1.78, 1.42), Color(0.86, 0.87, 0.84))
		_add_car_box(root, Vector3(-0.62, 0.44, 0.0), Vector3(2.44, 0.14, 1.44), Color(0.55, 0.56, 0.58))
		_add_car_box(root, Vector3(-0.62, 2.2, 0.0), Vector3(2.46, 0.08, 1.44), Color(0.72, 0.73, 0.7))
		for side in [-1.0, 1.0]:
			_add_car_box(root, Vector3(1.87, 0.78, 0.42 * side), Vector3(0.06, 0.14, 0.22), Color(1.0, 0.94, 0.7), 1.4)
			_add_glow_box(root, Vector3(-1.86, 0.72, 0.5 * side), Vector3(0.06, 0.16, 0.24), Color(1.0, 0.32, 0.28), 1.2, brake_mats)
		for wz in [0.63, -0.63]:
			_add_wheel(root, Vector3(1.2, 0.36, wz), 0.35, 0.22, wheels)
			_add_wheel(root, Vector3(-1.25, 0.36, wz), 0.35, 0.22, wheels)
	elif kind == "pickup":
		# 皮卡 / 小货车
		_add_car_box(root, Vector3(0.0, 0.46, 0.0), Vector3(3.05, 0.32, 1.18), dark)
		_add_car_box(root, Vector3(0.0, 0.78, 0.0), Vector3(3.1, 0.34, 1.24), body_col)
		_add_car_box(root, Vector3(0.95, 0.98, 0.0), Vector3(0.8, 0.1, 1.18), body_col)
		_add_car_box(root, Vector3(0.25, 1.2, 0.0), Vector3(1.15, 0.56, 1.16), body_col)
		_add_car_box(root, Vector3(0.25, 1.5, 0.0), Vector3(1.05, 0.06, 1.18), dark)
		_add_car_box(root, Vector3(0.84, 1.24, 0.0), Vector3(0.05, 0.38, 0.96), glass, 0.25)
		for side in [-1.0, 1.0]:
			_add_car_box(root, Vector3(0.28, 1.24, 0.585 * side), Vector3(0.7, 0.35, 0.035), glass, 0.25)
		_add_car_box(root, Vector3(-0.95, 0.98, 0.0), Vector3(1.35, 0.12, 1.2), dark)
		for side in [-1.0, 1.0]:
			_add_car_box(root, Vector3(-0.95, 1.12, 0.55 * side), Vector3(1.35, 0.28, 0.1), body_col)
			_add_car_box(root, Vector3(1.62, 0.88, 0.4 * side), Vector3(0.06, 0.14, 0.22), Color(1.0, 0.94, 0.7), 1.4)
			_add_glow_box(root, Vector3(-1.65, 0.86, 0.45 * side), Vector3(0.06, 0.16, 0.22), Color(1.0, 0.32, 0.28), 1.2, brake_mats)
		_add_car_box(root, Vector3(-1.62, 1.12, 0.0), Vector3(0.06, 0.28, 1.2), body_col)
		_add_car_box(root, Vector3(1.6, 0.55, 0.0), Vector3(0.1, 0.2, 1.2), Color(0.14, 0.15, 0.18))
		_add_car_box(root, Vector3(-1.64, 0.55, 0.0), Vector3(0.1, 0.2, 1.2), Color(0.14, 0.15, 0.18))
		for wz in [0.61, -0.61]:
			_add_wheel(root, Vector3(1.0, 0.34, wz), 0.33, 0.21, wheels)
			_add_wheel(root, Vector3(-0.95, 0.34, wz), 0.33, 0.21, wheels)
	else:
		# 轿车（低模三厢）
		var body_dark := body_col.darkened(0.3)
		_add_car_box(root, Vector3(0.0, 0.42, 0.0), Vector3(2.55, 0.26, 1.12), body_dark)
		_add_car_box(root, Vector3(0.0, 0.72, 0.0), Vector3(2.62, 0.42, 1.18), body_col)
		_add_car_box(root, Vector3(0.86, 0.95, 0.0), Vector3(0.86, 0.08, 1.1), body_col)
		_add_car_box(root, Vector3(-0.98, 0.95, 0.0), Vector3(0.58, 0.08, 1.1), body_col)
		_add_car_box(root, Vector3(-0.2, 1.14, 0.0), Vector3(1.34, 0.52, 1.04), body_col)
		_add_car_box(root, Vector3(-0.2, 1.42, 0.0), Vector3(1.22, 0.07, 1.06), body_dark)
		_add_car_box(root, Vector3(0.49, 1.14, 0.0), Vector3(0.05, 0.34, 0.9), glass, 0.25)
		_add_car_box(root, Vector3(-0.89, 1.14, 0.0), Vector3(0.05, 0.32, 0.88), glass, 0.25)
		_add_car_box(root, Vector3(-0.2, 1.16, 0.53), Vector3(1.02, 0.3, 0.035), glass, 0.3)
		_add_car_box(root, Vector3(-0.2, 1.16, -0.53), Vector3(1.02, 0.3, 0.035), glass, 0.3)
		_add_car_box(root, Vector3(1.32, 0.5, 0.0), Vector3(0.12, 0.2, 1.14), Color(0.14, 0.15, 0.18))
		_add_car_box(root, Vector3(-1.32, 0.5, 0.0), Vector3(0.12, 0.2, 1.14), Color(0.14, 0.15, 0.18))
		for side in [-1.0, 1.0]:
			_add_car_box(root, Vector3(1.33, 0.76, 0.38 * side), Vector3(0.06, 0.14, 0.24), Color(1.0, 0.94, 0.7), 1.6)
			_add_glow_box(root, Vector3(-1.33, 0.76, 0.4 * side), Vector3(0.06, 0.14, 0.22), Color(1.0, 0.32, 0.28), 1.2, brake_mats)
		for wz in [0.57, -0.57]:
			_add_wheel(root, Vector3(0.8, 0.36, wz), 0.34, 0.22, wheels)
			_add_wheel(root, Vector3(-0.82, 0.36, wz), 0.34, 0.22, wheels)
	root.set_meta("wheels", wheels)
	root.set_meta("brake_mats", brake_mats)
	return root


func _build_traffic() -> void:
	# 同车道车流（前方 / 后方，同向行驶，与本车同速；堵车时一起停下并亮刹车灯）
	var same_defs := [
		[4.75, "sedan", Color(0.84, 0.86, 0.88)],
		[8.6, "van", Color(0.58, 0.66, 0.74)],
		[-4.8, "sedan", Color(0.62, 0.3, 0.26)],
	]
	for d in same_defs:
		var root := _build_vehicle(str(d[1]), d[2] as Color)
		root.position = Vector3(float(d[0]), 0.0, LANE_Z)
		add_child(root)
		_same_lane.append({
			"node": root,
			"wheels": root.get_meta("wheels", []),
			"brakes": root.get_meta("brake_mats", []),
		})
	# 对向车道车流（车头朝 -X，自右向左驶来；靠对向视角的右侧行驶）
	var onc_defs := [
		[-8.625, "van", Color(0.8, 0.82, 0.84)],
		[-2.875, "truck", Color(0.86, 0.86, 0.82)],
		[2.875, "sedan", Color(0.3, 0.4, 0.52)],
		[8.625, "pickup", Color(0.52, 0.62, 0.44)],
	]
	for d in onc_defs:
		var root := _build_vehicle(str(d[1]), d[2] as Color)
		root.position = Vector3(float(d[0]), 0.0, -LANE_Z)
		root.rotation_degrees = Vector3(0.0, 180.0, 0.0)
		add_child(root)
		_oncoming.append({
			"node": root,
			"wheels": root.get_meta("wheels", []),
		})


func _build_car() -> void:
	# 本车：低模轿车（车头朝 +X，向右行驶；位于右侧车道 z=+LANE_Z）
	_car = _build_vehicle("sedan", Color(0.2, 0.32, 0.46))
	_car.name = "Car"
	_car.position = Vector3(0.35, 0.0, LANE_Z)
	_car.scale = Vector3(1.12, 1.12, 1.12)
	add_child(_car)
	_car_y = _car.position.y
	for wv in _car.get_meta("wheels", []):
		if wv is MeshInstance3D:
			_car_wheels.append(wv as MeshInstance3D)
	for mv in _car.get_meta("brake_mats", []):
		if mv is StandardMaterial3D:
			_car_brake_mats.append(mv as StandardMaterial3D)


## 堵车开始：减速停车 + 亮刹车灯（immediate=true 直接停在原地，用于调试截图）
func start_traffic_jam(immediate := false) -> void:
	jam_active = true
	jam_played = true
	_jam_target = 0.0
	if immediate:
		speed_factor = 0.0
		_brake_lean = 1.0
	_set_brakes(true)


## 堵车结束：车流恢复行驶
func end_traffic_jam() -> void:
	jam_active = false
	_jam_target = 1.0
	_set_brakes(false)


func _set_brakes(on: bool) -> void:
	_brakes_on = on
	var energy := 3.4 if on else 1.2
	for m in _car_brake_mats:
		if m != null:
			m.emission_energy_multiplier = energy
	for s in _same_lane:
		for mv in s.get("brakes", []):
			if mv is StandardMaterial3D:
				(mv as StandardMaterial3D).emission_energy_multiplier = energy


func _process(delta: float) -> void:
	_t += delta
	var target := _jam_target
	var dur := JAM_DECEL_TIME if target < speed_factor else JAM_ACCEL_TIME
	speed_factor = move_toward(speed_factor, target, delta / maxf(0.05, dur))
	_brake_lean = move_toward(_brake_lean, 1.0 if jam_active else 0.0, delta * 3.2)
	var road_speed := SPEED * speed_factor
	var dx := road_speed * delta
	# 行道树
	for t in _trees:
		if t == null or not is_instance_valid(t):
			continue
		t.position.x -= dx
		if t.position.x < SCENERY_MIN:
			t.position.x += SCENERY_LEN
	# 黄色虚线
	for d in _dashes:
		if d == null or not is_instance_valid(d):
			continue
		d.position.x -= dx
		if d.position.x < DASH_MIN:
			d.position.x += DASH_LEN
	# 房子 / 街景（两层视差滚动，随堵车一起停下）
	for h in _houses:
		var hn := h.get("node") as Node3D
		if hn == null or not is_instance_valid(hn):
			continue
		var mul := float(h.get("speed_mul", 1.0))
		var min_x := float(h.get("min_x", HOUSE_MIN))
		var loop_len := float(h.get("len", HOUSE_LEN))
		hn.position.x -= dx * mul
		if hn.position.x < min_x:
			hn.position.x += loop_len
	# 同车道车流：与本车同速，位置相对画面固定；车轮按路面速度转动
	for s in _same_lane:
		var sn := s.get("node") as Node3D
		if sn == null or not is_instance_valid(sn):
			continue
		sn.position.y = sin(_t * 4.6 + sn.position.x * 0.7) * 0.012 * speed_factor
		for wv in s.get("wheels", []):
			var w := wv as MeshInstance3D
			if w != null:
				w.rotation.y -= delta * (road_speed / WHEEL_R)
	# 对向车流：自右向左驶来（相对速度 = 本车速度 + 对向车速）
	var onc_speed := road_speed + ONCOMING_SPEED
	var onc_dx := onc_speed * delta
	for o in _oncoming:
		var on := o.get("node") as Node3D
		if on == null or not is_instance_valid(on):
			continue
		on.position.x -= onc_dx
		if on.position.x < ONCOMING_MIN:
			on.position.x += ONCOMING_LEN
		on.position.y = sin(_t * 5.0 + on.position.x * 0.6) * 0.012
		for wv in o.get("wheels", []):
			var w2 := wv as MeshInstance3D
			if w2 != null:
				w2.rotation.y -= delta * (onc_speed / WHEEL_R)
	# 本车：行驶轻微起伏，堵车时刹车点头
	if _car != null and is_instance_valid(_car):
		_car.position.y = _car_y + sin(_t * 5.2) * 0.014 * speed_factor
		_car.rotation.z = -0.02 * _brake_lean + sin(_t * 3.6) * 0.006 * speed_factor
	for w3 in _car_wheels:
		if w3 != null and is_instance_valid(w3):
			w3.rotation.y -= delta * (road_speed / 0.34)


## 自测用快照：车道位置、车流朝向、房子坐标、堵车状态
func debug_snapshot() -> Dictionary:
	var same_z: Array = []
	for s in _same_lane:
		var sn := s.get("node") as Node3D
		if sn != null:
			same_z.append(sn.position.z)
	var onc: Array = []
	for o in _oncoming:
		var on := o.get("node") as Node3D
		if on != null:
			onc.append({"x": on.position.x, "z": on.position.z, "yaw": on.rotation.y})
	var hx: Array = []
	for h in _houses:
		var hn := h.get("node") as Node3D
		if hn != null:
			hx.append(hn.position.x)
	return {
		"lane_z": LANE_Z,
		"car_z": _car.position.z if _car != null else 0.0,
		"same_z": same_z,
		"oncoming": onc,
		"houses": _houses.size(),
		"houses_x": hx,
		"speed_factor": speed_factor,
		"jam_active": jam_active,
		"jam_played": jam_played,
		"brakes_on": _brakes_on,
	}
