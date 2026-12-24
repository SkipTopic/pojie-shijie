class_name LabCorridorStage
extends StageBase
## 序章 · 七年前镜界研究所 场景 2：玻璃观察走廊（东西向）
##
## 布局（参考作者手绘 `人手工画的示意素材/研究所7年前/第2个场景.png`）：
##  - 东西向中央走廊（净宽 3.0m，长约 22m）：西端 = 起点（SPAWN_POINT），东端 = 三号镜室气密门（EXIT_POINT）
##  - 南北两侧玻璃墙（金属窗框/立柱/玻璃高光/警示条/窗台），玻璃后是两间实验室：
##      北侧实验室（背景，全高后墙 2.8m）：通风橱 / 培养罐 / 实验台 / 显微镜 / 设备立柱 / 试剂柜 / 白板 / 管线
##      南侧实验室（镜头同侧，低剖切展示内部）：实验台 / 储存柜 / 培养罐 / 通风橱 / 电脑屏幕 / 设备柜
##  - 视觉：《生化危机1》电影地下实验室的气质（冷白/蓝灰/玻璃反光/红色警示条/绿色屏幕/暖色工作灯），保证可读性不太暗。
##
## 复用：五卷主线「第 100 / 199 层 七年前的实验室」也加载本场景（锚点 default/center/west/east，旧 north/south 保留为别名）。
## 接口（main.gd 依赖）：
##  const EXIT_POINT / EXIT_RADIUS；spawn_point / spawn_yaw=90（面向东）；player_model=xu_wen；bgm=bgm_rift.ogg
##  _setup_runtime() 保留 fang_lan / gao_yuan / zhong_huaiyuan + 游走 researcher_a / researcher_b。

const EXIT_POINT := Vector3(10.05, 0.0, 0.0)
const EXIT_RADIUS := 1.45          # ≥ 走廊角落到出口点距离 1.39：贴墙走也能触发
const SPAWN_POINT := Vector3(-9.0, 0.0, 0.0)

const CORRIDOR_X0 := -11.0
const CORRIDOR_X1 := 11.0
const CORRIDOR_HALF := 1.5
const GLASS_N_Z := -1.56
const GLASS_S_Z := 1.56
const LAB_BACK_N_Z := -5.75
const LAB_BACK_S_Z := 5.65
const WALL_H := 2.8
const CUT_H := 1.05

const C_CORR_FLOOR := Color(0.26, 0.29, 0.33)
const C_CORR_FLOOR_HI := Color(0.31, 0.35, 0.40)
const C_LAB_FLOOR := Color(0.30, 0.33, 0.37)
const C_LAB_FLOOR_S := Color(0.31, 0.33, 0.36)
const C_FRAME := Color(0.42, 0.46, 0.52)
const C_FRAME_D := Color(0.24, 0.27, 0.32)
const C_WALL := Color(0.30, 0.34, 0.40)
const C_WALL_D := Color(0.18, 0.20, 0.25)
const C_CAP := Color(0.10, 0.11, 0.14)
const C_STEEL := Color(0.56, 0.60, 0.65)
const C_METAL := Color(0.38, 0.42, 0.47)
const C_WHITE := Color(0.82, 0.85, 0.88)
const C_RED := Color(0.70, 0.13, 0.11)
const C_RED_DIM := Color(0.50, 0.14, 0.12)
const C_YELLOW := Color(0.86, 0.70, 0.20)
const C_GUIDE := Color(0.55, 0.74, 0.88)
const C_SCREEN_G := Color(0.30, 0.92, 0.72)
const C_SCREEN_C := Color(0.28, 0.78, 0.95)
const C_SCREEN_O := Color(0.98, 0.62, 0.28)
const C_TANK := Color(0.24, 0.72, 0.58)
const C_TANK2 := Color(0.32, 0.62, 0.82)
const C_DOOR := Color(0.27, 0.31, 0.37)
const C_DOOR_IN := Color(0.33, 0.38, 0.45)
const C_BENCH := Color(0.62, 0.64, 0.66)
const C_BENCH_D := Color(0.32, 0.35, 0.40)
const C_CAB := Color(0.44, 0.48, 0.53)
const C_CAB_D := Color(0.26, 0.29, 0.34)

var _blink_mat: StandardMaterial3D
var _glass_mat: StandardMaterial3D
var _glass_idx := 0
var _t := 0.0


func _ready() -> void:
	if baked:
		bind_baked()
		return
	player_model = "res://assets/models/characters/xu_wen.glb"
	bgm = "bgm_rift.ogg"
	spawn_point = SPAWN_POINT
	spawn_yaw = 90.0
	walk_bounds = Rect2(-11.0, -1.5, 22.0, 3.0)
	cam_offset = Vector3(0.0, 12.8, 6.1)
	cam_look_offset = Vector3(0.0, 0.7, -0.5)
	_t = 0.0
	_glass_idx = 0
	obstacles.clear()
	_build()

	if not bake_skip_runtime:
		_setup_runtime()


func _build() -> void:
	add_env(Color(0.025, 0.035, 0.06), Color(0.54, 0.62, 0.76), 0.58, true, Color(0.05, 0.07, 0.11), 0.014)

	_glass_mat = StandardMaterial3D.new()
	_glass_mat.albedo_color = Color(0.62, 0.84, 0.95, 0.22)
	_glass_mat.roughness = 0.08
	_glass_mat.metallic = 0.12
	_glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_glass_mat.emission_enabled = true
	_glass_mat.emission = Color(0.36, 0.64, 0.82)
	_glass_mat.emission_energy_multiplier = 0.22

	_build_surroundings()
	_build_floors()
	_build_glass_walls()
	_build_outer_walls()
	_build_lab_north()
	_build_lab_south()
	_build_corridor_marks()
	_build_lamps()
	_build_lights()


# ---------------------------------------------------------------- 地面

# ---------------------------------------------------------------- 场景外延（纯视觉，不参与碰撞/可行走范围）
# 让跟随机位走到地图端头时镜头边缘落在建筑/地面上，而不是大片纯黑背景。

func _build_surroundings() -> void:
	# 远景暗色地面
	add_plane(Vector3(0.0, -0.03, 0.5), Vector2(62.0, 34.0), Color(0.06, 0.075, 0.10))
	# 远景上层建筑背景（在实验室 A 后墙之后的设施墙体，填住镜头最上方空隙；不挡可行走区）
	add_box(Vector3(0.0, 2.9, -7.4), Vector3(52.0, 5.8, 2.2), Color(0.085, 0.10, 0.135))
	add_box(Vector3(0.0, 5.86, -7.4), Vector3(52.4, 0.16, 2.4), Color(0.05, 0.06, 0.08))
	for ri in 9:
		add_box(Vector3(-16.0 + float(ri) * 4.0, 3.0, -6.28), Vector3(0.30, 5.2, 0.12), Color(0.12, 0.14, 0.18))
	for wi in 5:
		add_box(Vector3(-12.0 + float(wi) * 6.0, 4.45, -6.26), Vector3(1.7, 0.55, 0.06), Color(0.18, 0.32, 0.42), 0.35)
	# 南实验室后墙外（z 5.7..9.5）：设备夹层地面 + 管线（填满镜头下缘）
	add_plane(Vector3(0.0, -0.012, 7.6), Vector2(38.0, 3.4), Color(0.085, 0.10, 0.13))
	for i in 6:
		var px := -15.5 + float(i) * 6.2
		add_box(Vector3(px, 0.16, 6.55), Vector3(4.4, 0.32, 0.40), C_METAL)
		add_box(Vector3(px - 1.2, 0.12, 7.75), Vector3(2.4, 0.24, 0.30), C_FRAME_D)
		add_box(Vector3(px + 0.6, 0.22, 7.15), Vector3(0.6, 0.44, 0.46), C_WALL_D)
		add_box(Vector3(px + 1.8, 0.10, 8.45), Vector3(1.8, 0.20, 0.28), C_RED_DIM)
	# 西端延伸：B3 入口前厅（x -19..-11.2）
	add_plane(Vector3(-15.1, -0.012, 0.0), Vector2(7.8, 3.4), Color(0.24, 0.27, 0.31))
	add_box(Vector3(-15.1, 1.4, GLASS_N_Z - 0.14), Vector3(7.8, 2.8, 0.32), C_WALL_D)
	add_box(Vector3(-15.1, 0.525, GLASS_S_Z + 0.14), Vector3(7.8, 1.05, 0.32), C_WALL)
	add_box(Vector3(-15.1, 1.10, GLASS_S_Z + 0.14), Vector3(7.8, 0.06, 0.40), C_CAP)
	add_box(Vector3(-19.0, 1.4, 0.0), Vector3(0.32, 2.8, 3.7), C_WALL_D)
	add_box(Vector3(-18.8, 1.08, 0.0), Vector3(0.08, 2.16, 2.0), C_DOOR)
	for gy in 5:
		add_box(Vector3(-18.74, 0.32 + float(gy) * 0.38, 0.0), Vector3(0.03, 0.05, 1.8), C_FRAME_D)
	add_box(Vector3(-18.72, 0.12, 0.0), Vector3(0.04, 0.16, 2.0), C_YELLOW)
	add_box(Vector3(-14.6, 2.35, GLASS_N_Z - 0.20), Vector3(5.6, 0.14, 0.14), C_METAL)
	add_box(Vector3(-14.6, 2.56, GLASS_N_Z - 0.20), Vector3(5.6, 0.10, 0.10), C_RED_DIM)
	for bx in [-16.6, -12.8]:
		add_box(Vector3(float(bx), 1.15, GLASS_N_Z - 0.22), Vector3(0.9, 1.0, 0.12), C_WALL)
		add_box(Vector3(float(bx), 1.30, GLASS_N_Z - 0.15), Vector3(0.54, 0.22, 0.03), Color(0.08, 0.10, 0.13))
		add_box(Vector3(float(bx) - 0.14, 1.32, GLASS_N_Z - 0.13), Vector3(0.1, 0.08, 0.02), C_SCREEN_G, 1.3)
		add_box(Vector3(float(bx) + 0.14, 1.32, GLASS_N_Z - 0.13), Vector3(0.1, 0.08, 0.02), C_SCREEN_O, 1.2)
	# 东端延伸：三号镜室前厅（x 11.2..19）
	add_plane(Vector3(15.1, -0.012, 0.0), Vector2(7.8, 3.4), Color(0.24, 0.27, 0.31))
	add_box(Vector3(15.1, 1.4, GLASS_N_Z - 0.14), Vector3(7.8, 2.8, 0.32), C_WALL_D)
	add_box(Vector3(15.1, 0.525, GLASS_S_Z + 0.14), Vector3(7.8, 1.05, 0.32), C_WALL)
	add_box(Vector3(15.1, 1.10, GLASS_S_Z + 0.14), Vector3(7.8, 0.06, 0.40), C_CAP)
	add_box(Vector3(19.0, 1.4, 0.0), Vector3(0.32, 2.8, 3.7), C_WALL_D)
	add_box(Vector3(18.8, 1.08, 0.0), Vector3(0.08, 2.16, 1.8), C_DOOR)
	for gy in 4:
		add_box(Vector3(18.74, 0.36 + float(gy) * 0.44, 0.0), Vector3(0.03, 0.05, 1.6), C_FRAME_D)
	add_box(Vector3(18.72, 2.38, 0.0), Vector3(0.05, 0.16, 2.0), C_YELLOW)
	add_box(Vector3(18.70, 2.38, 0.0), Vector3(0.06, 0.10, 1.2), C_RED, 1.4)
	add_label(Vector3(17.4, 2.55, 0.0), "三号镜室 · 前厅", 34, Color(0.92, 0.86, 0.62), 0.0075)
	add_box(Vector3(14.5, 2.35, GLASS_N_Z - 0.20), Vector3(5.4, 0.14, 0.14), C_METAL)
	add_box(Vector3(14.5, 2.56, GLASS_N_Z - 0.20), Vector3(5.4, 0.10, 0.10), C_RED_DIM)
	for bx in [12.9, 16.6]:
		add_box(Vector3(float(bx), 1.15, GLASS_N_Z - 0.22), Vector3(0.9, 1.0, 0.12), C_WALL)
		add_box(Vector3(float(bx), 1.30, GLASS_N_Z - 0.15), Vector3(0.54, 0.22, 0.03), Color(0.08, 0.10, 0.13))
		add_box(Vector3(float(bx) - 0.14, 1.32, GLASS_N_Z - 0.13), Vector3(0.1, 0.08, 0.02), C_SCREEN_G, 1.3)
		add_box(Vector3(float(bx) + 0.14, 1.32, GLASS_N_Z - 0.13), Vector3(0.1, 0.08, 0.02), C_SCREEN_C, 1.3)


func _build_floors() -> void:
	# 沙盘底座（略低于地板，边缘压暗）
	add_box(Vector3(0.0, -0.09, 0.0), Vector3(23.0, 0.16, 11.9), Color(0.07, 0.08, 0.10))
	# 走廊地面（略亮，中央有导向带）
	add_plane(Vector3(0.0, 0.0, 0.0), Vector2(22.7, 3.4), C_CORR_FLOOR)
	add_plane(Vector3(0.0, 0.004, 0.0), Vector2(21.6, 0.86), C_CORR_FLOOR_HI)
	# 南北实验室地面
	add_plane(Vector3(0.0, -0.002, (GLASS_N_Z + LAB_BACK_N_Z) * 0.5),
		Vector2(22.7, absf(LAB_BACK_N_Z - GLASS_N_Z) + 0.4), C_LAB_FLOOR)
	add_plane(Vector3(0.0, -0.002, (GLASS_S_Z + LAB_BACK_S_Z) * 0.5),
		Vector2(22.7, absf(LAB_BACK_S_Z - GLASS_S_Z) + 0.4), C_LAB_FLOOR_S)

	# 走廊地砖分缝（竖向）
	var x := -9.9
	while x < 10.2:
		add_plane(Vector3(x, 0.006, 0.0), Vector2(0.03, 3.0), Color(0.40, 0.44, 0.49))
		x += 2.2
	# 实验室地砖分缝（浅色网格）
	for lx in [-8.8, -5.5, -2.2, 1.1, 4.4, 7.7]:
		add_plane(Vector3(float(lx), 0.004, -3.66), Vector2(0.035, 4.1), Color(0.38, 0.41, 0.46))
		add_plane(Vector3(float(lx), 0.004, 3.62), Vector2(0.035, 4.0), Color(0.38, 0.41, 0.46))
	for lz in [-4.4, -2.6, 2.4, 4.4]:
		add_plane(Vector3(0.0, 0.005, float(lz)), Vector2(22.4, 0.035), Color(0.38, 0.41, 0.46))

	# 走廊两侧黄色警示线
	add_plane(Vector3(0.0, 0.008, 1.34), Vector2(21.8, 0.08), C_YELLOW)
	add_plane(Vector3(0.0, 0.008, -1.34), Vector2(21.8, 0.08), C_YELLOW)

	# 导向虚线 + 箭头（向东 → 三号镜室）
	for gx in [-9.2, -6.8, -4.4, -2.0, 0.4, 2.8, 5.2, 7.6]:
		add_plane(Vector3(gx, 0.010, 0.0), Vector2(0.86, 0.08), C_GUIDE)
		for sgn in [-1.0, 1.0]:
			var tip := add_plane(Vector3(gx + 0.52, 0.010, sgn * 0.10), Vector2(0.32, 0.065), C_GUIDE)
			tip.rotation_degrees = Vector3(0.0, sgn * 38.0, 0.0)

	# 地板文字（平铺）
	_floor_label(Vector3(-7.6, 0.02, 0.74), "B3 · 观察走廊", 42, Color(0.66, 0.80, 0.94, 0.82), 0.0075)
	_floor_label(Vector3(7.4, 0.02, 0.74), "三号镜室 →", 42, Color(0.66, 0.80, 0.94, 0.82), 0.0075)
	_floor_label(Vector3(-7.0, 0.02, 2.42), "实验室 B", 40, Color(0.80, 0.82, 0.86, 0.62), 0.0075)
	_floor_label(Vector3(6.2, 0.02, 2.42), "实验室 B", 40, Color(0.80, 0.82, 0.86, 0.62), 0.0075)

	# 起点 / 终点地垫
	add_plane(Vector3(-10.45, 0.011, 0.0), Vector2(0.72, 2.0), Color(0.16, 0.20, 0.26))
	add_plane(Vector3(-10.45, 0.013, 0.12), Vector2(0.08, 1.6), C_YELLOW)
	add_plane(Vector3(10.42, 0.011, 0.0), Vector2(0.86, 2.2), Color(0.76, 0.62, 0.20))
	add_plane(Vector3(10.42, 0.013, 0.0), Vector2(0.42, 1.7), Color(0.14, 0.15, 0.18))

	# 镜界层名（五卷主线复用时由 StoryDirector 写入，如「镜界 · 第 100 层」；序章为空不显示）
	var fl := _floor_label(Vector3(0.0, 0.026, 1.02), "", 36, Color(0.66, 0.84, 1.0, 0.9), 0.0072)
	fl.name = "FloorLabel"


func _floor_label(pos: Vector3, text: String, font_size := 40, color := Color(0.8, 0.86, 0.94), pixel_size := 0.007) -> Label3D:
	var l := add_label(pos, text, font_size, color, pixel_size, false)
	l.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	l.no_depth_test = true
	l.outline_size = 8
	l.outline_modulate = Color(0.02, 0.03, 0.05, 0.7)
	return l


# ---------------------------------------------------------------- 玻璃墙（南北两侧）

func _glass_box(pos: Vector3, size: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "GlassPane_%d" % _glass_idx
	_glass_idx += 1
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _glass_mat
	mi.position = pos
	add_child(mi)
	return mi


func _build_glass_walls() -> void:
	# ---- 北侧玻璃墙（全高 2.17m：窗台 0.22 + 玻璃 1.80 + 金属上框 0.15）----
	var nz := GLASS_N_Z
	add_box(Vector3(0.0, 0.11, nz), Vector3(22.7, 0.22, 0.18), C_FRAME_D)       # 踢脚窗台
	add_box(Vector3(0.0, 0.225, nz + 0.09), Vector3(22.7, 0.045, 0.04), C_YELLOW)  # 窗台警示条
	_glass_box(Vector3(0.0, 1.12, nz), Vector3(22.0, 1.80, 0.04))
	add_box(Vector3(0.0, 2.09, nz), Vector3(22.7, 0.15, 0.20), C_FRAME)          # 上框
	add_box(Vector3(0.0, 2.02, nz + 0.075), Vector3(22.0, 0.035, 0.04), Color(0.72, 0.88, 1.0), 0.9)  # 洗墙灯条
	# 立柱（每 2.2m）
	var mx := -10.4
	while mx <= 10.5:
		add_box(Vector3(mx, 1.14, nz), Vector3(0.11, 2.06, 0.22), C_FRAME)
		add_box(Vector3(mx, 0.24, nz + 0.11), Vector3(0.15, 0.10, 0.14), C_STEEL)
		add_box(Vector3(mx, 2.11, nz + 0.11), Vector3(0.15, 0.10, 0.14), C_STEEL)
		mx += 2.2
	add_box(Vector3(0.0, 1.42, nz), Vector3(22.0, 0.045, 0.07), C_FRAME)         # 横向中梃
	add_box(Vector3(0.0, 0.72, nz), Vector3(22.0, 0.035, 0.06), C_FRAME)

	# ---- 南侧玻璃墙（镜头同侧：低剖切 1.06m，保证走廊与南实验室都看得清）----
	var sz := GLASS_S_Z
	add_box(Vector3(0.0, 0.09, sz), Vector3(22.7, 0.18, 0.18), C_FRAME_D)
	add_box(Vector3(0.0, 0.185, sz - 0.09), Vector3(22.7, 0.04, 0.04), C_YELLOW)
	_glass_box(Vector3(0.0, 0.60, sz), Vector3(22.0, 0.80, 0.04))
	add_box(Vector3(0.0, 0.99, sz), Vector3(22.7, 0.12, 0.20), C_FRAME)          # 顶扶手
	add_box(Vector3(0.0, 1.06, sz), Vector3(22.7, 0.03, 0.24), C_STEEL)          # 压顶金属条
	mx = -10.4
	while mx <= 10.5:
		add_box(Vector3(mx, 0.53, sz), Vector3(0.11, 1.04, 0.20), C_FRAME)
		add_box(Vector3(mx, 0.10, sz - 0.10), Vector3(0.15, 0.14, 0.14), C_STEEL)
		mx += 2.2

	# 实验室侧玻璃墙边地面警示条（实验室地面）
	add_plane(Vector3(0.0, 0.005, nz - 0.22), Vector2(22.4, 0.07), C_YELLOW)
	add_plane(Vector3(0.0, 0.005, sz + 0.22), Vector2(22.4, 0.07), C_YELLOW)

	# 玻璃墙上的区域门牌（挂在顶框上）
	add_label(Vector3(-6.8, 2.34, GLASS_N_Z + 0.12), "实验室 A · 样本分析", 28, Color(0.82, 0.93, 1.0), 0.0070)
	add_label(Vector3(5.8, 2.34, GLASS_N_Z + 0.12), "实验室 A · 镜界观测", 28, Color(0.82, 0.93, 1.0), 0.0070)


# ---------------------------------------------------------------- 外围墙（实验室后墙 / 侧墙 / 走廊端墙）

func _build_outer_walls() -> void:
	# 北实验室后墙（全高 2.8m，做背景）
	add_box(Vector3(0.0, WALL_H * 0.5, LAB_BACK_N_Z - 0.15), Vector3(23.3, WALL_H, 0.3), C_WALL)
	add_box(Vector3(0.0, WALL_H + 0.03, LAB_BACK_N_Z - 0.15), Vector3(23.3, 0.06, 0.38), C_CAP)
	_lab_back_north_finish()

	# 南实验室后墙（镜头同侧，剖切 1.05m）
	add_box(Vector3(0.0, CUT_H * 0.5, LAB_BACK_S_Z + 0.15), Vector3(23.3, CUT_H, 0.3), C_WALL)
	add_box(Vector3(0.0, CUT_H + 0.03, LAB_BACK_S_Z + 0.15), Vector3(23.3, 0.06, 0.38), C_CAP)
	add_box(Vector3(0.0, 0.72, LAB_BACK_S_Z + 0.315), Vector3(23.3, 0.10, 0.03), C_RED_DIM)

	# 东西两侧端墙（包住走廊 + 两间实验室；全高）
	for sx in [-1.0, 1.0]:
		var x: float = float(sx) * (CORRIDOR_X1 + 0.15)
		add_box(Vector3(x, WALL_H * 0.5, -2.1), Vector3(0.3, WALL_H, 7.3), C_WALL)   # 北半段 z -5.75..1.55
		add_box(Vector3(x, CUT_H * 0.5, 3.6), Vector3(0.3, CUT_H, 4.1), C_WALL)      # 南半段（低剖切）
		add_box(Vector3(x + float(sx) * 0.04, CUT_H + 0.03, 3.6), Vector3(0.38, 0.06, 4.1), C_CAP)
		add_box(Vector3(x, WALL_H + 0.03, -2.1), Vector3(0.38, 0.06, 7.3), C_CAP)

	# 走廊西端墙（起点门，全高）
	add_box(Vector3(CORRIDOR_X0 - 0.15, WALL_H * 0.5, 0.0), Vector3(0.3, WALL_H, 3.6), C_WALL)
	add_box(Vector3(CORRIDOR_X0 - 0.15, WALL_H + 0.03, 0.0), Vector3(0.38, 0.06, 3.6), C_CAP)
	# 走廊东端墙（三号镜室气密门，全高）
	add_box(Vector3(CORRIDOR_X1 + 0.15, WALL_H * 0.5, 0.0), Vector3(0.3, WALL_H, 3.6), C_WALL)
	add_box(Vector3(CORRIDOR_X1 + 0.15, WALL_H + 0.03, 0.0), Vector3(0.38, 0.06, 3.6), C_CAP)

	_build_west_door()
	_build_east_door()


func _lab_back_north_finish() -> void:
	var zf := LAB_BACK_N_Z + 0.02
	# 墙裙 + 腰线
	add_box(Vector3(0.0, 0.52, zf), Vector3(23.0, 1.04, 0.03), C_WALL_D)
	add_box(Vector3(0.0, 1.08, zf + 0.006), Vector3(23.0, 0.07, 0.04), C_STEEL)
	add_box(Vector3(0.0, 1.24, zf + 0.004), Vector3(23.0, 0.10, 0.036), C_RED_DIM)
	# 墙板分缝
	for px in [-10.0, -7.4, -4.8, -2.2, 0.4, 3.0, 5.6, 8.2, 10.6]:
		add_box(Vector3(float(px), 1.95, zf + 0.004), Vector3(0.06, 1.55, 0.04), C_FRAME_D)
	# 顶部管线
	add_box(Vector3(0.0, 2.56, zf + 0.07), Vector3(22.8, 0.12, 0.12), C_METAL)
	add_box(Vector3(0.0, 2.40, zf + 0.06), Vector3(22.8, 0.08, 0.10), Color(0.46, 0.20, 0.18))
	# 白板（墙面上，带几行手写感色条）
	add_box(Vector3(-3.6, 1.84, zf + 0.055), Vector3(2.5, 1.05, 0.06), C_FRAME_D)
	add_box(Vector3(-3.6, 1.84, zf + 0.09), Vector3(2.32, 0.90, 0.02), Color(0.76, 0.80, 0.82))
	for k in 4:
		add_box(Vector3(-3.6 - 0.12 + float(k % 2) * 0.25, 2.12 - float(k) * 0.17, zf + 0.105),
			Vector3(1.35 - float(k % 2) * 0.45, 0.035, 0.01), Color(0.24, 0.34, 0.5))
	# 后墙高位标牌
	add_label(Vector3(7.4, 2.10, zf + 0.12), "实验室 A", 34, Color(0.86, 0.93, 1.0), 0.008)
	# 墙面配电箱 / 灭火器（不挡玻璃）
	add_box(Vector3(9.9, 1.42, zf + 0.06), Vector3(0.62, 0.86, 0.10), C_CAB_D)
	add_box(Vector3(9.9, 1.42, zf + 0.12), Vector3(0.46, 0.68, 0.02), C_CAB)
	add_box(Vector3(9.9, 1.70, zf + 0.135), Vector3(0.14, 0.08, 0.02), C_RED, 1.5)
	add_box(Vector3(10.55, 0.42, zf + 0.12), Vector3(0.20, 0.52, 0.20), C_RED)
	add_box(Vector3(10.55, 0.74, zf + 0.12), Vector3(0.10, 0.12, 0.10), C_STEEL)


func _build_west_door() -> void:
	var wf := CORRIDOR_X0
	# 起点金属门（关闭）
	add_box(Vector3(wf - 0.03, 1.05, 0.0), Vector3(0.06, 2.1, 1.5), C_DOOR)
	add_box(Vector3(wf + 0.02, 1.05, 0.0), Vector3(0.02, 1.86, 1.24), C_DOOR_IN)
	add_box(Vector3(wf + 0.035, 1.62, 0.0), Vector3(0.02, 0.52, 0.40), Color(0.12, 0.16, 0.22), 0.15)
	add_box(Vector3(wf + 0.02, 0.22, 0.0), Vector3(0.05, 0.20, 1.5), C_YELLOW)
	for sz in [-0.82, 0.82]:
		add_box(Vector3(wf + 0.04, 1.16, sz), Vector3(0.13, 2.32, 0.13), C_STEEL)
	add_box(Vector3(wf + 0.04, 2.26, 0.0), Vector3(0.13, 0.14, 1.77), C_STEEL)
	add_box(Vector3(wf + 0.06, 2.52, 0.0), Vector3(0.06, 0.18, 0.62), Color(0.30, 0.86, 0.56), 1.4)
	add_label(Vector3(wf + 1.15, 2.76, 0.0), "B3 · 观察走廊", 34, Color(0.86, 0.95, 1.0), 0.008)
	# 墙裙腰线
	add_box(Vector3(wf - 0.02, 0.45, 0.0), Vector3(0.03, 0.9, 3.6), C_WALL_D)
	add_box(Vector3(wf + 0.0, 0.95, 0.0), Vector3(0.04, 0.09, 3.6), C_RED_DIM)


func _build_east_door() -> void:
	var wf := CORRIDOR_X1
	# 三号镜室气密门（双开金属门）
	add_box(Vector3(wf + 0.035, 1.08, -0.50), Vector3(0.07, 2.16, 0.96), C_DOOR)
	add_box(Vector3(wf + 0.035, 1.08, 0.50), Vector3(0.07, 2.16, 0.96), C_DOOR)
	add_box(Vector3(wf - 0.015, 1.08, -0.50), Vector3(0.02, 1.92, 0.78), C_DOOR_IN)
	add_box(Vector3(wf - 0.015, 1.08, 0.50), Vector3(0.02, 1.92, 0.78), C_DOOR_IN)
	add_box(Vector3(wf - 0.005, 1.08, 0.0), Vector3(0.05, 2.16, 0.05), C_FRAME_D)
	for sy in [0.30, 0.86]:
		add_box(Vector3(wf - 0.03, sy, -0.50), Vector3(0.02, 0.13, 0.78), C_YELLOW)
		add_box(Vector3(wf - 0.03, sy, 0.50), Vector3(0.02, 0.13, 0.78), C_YELLOW)
	for sz in [-1.12, 1.12]:
		add_box(Vector3(wf + 0.02, 1.20, sz), Vector3(0.16, 2.40, 0.15), C_STEEL)
	add_box(Vector3(wf + 0.02, 2.32, 0.0), Vector3(0.16, 0.18, 2.39), C_STEEL)
	add_box(Vector3(wf + 0.04, 2.62, 0.0), Vector3(0.10, 0.16, 2.0), C_YELLOW)
	for sz in [-0.58, 0.58]:
		add_box(Vector3(wf - 0.08, 2.62, sz), Vector3(0.10, 0.16, 0.30), C_RED, 1.6)
	add_label(Vector3(wf - 0.88, 2.92, 0.0), "三号镜室", 42, Color(1.0, 0.88, 0.56), 0.009)
	add_label(Vector3(wf - 0.60, 1.76, 0.0), "气密门", 30, Color(0.82, 0.92, 1.0), 0.0075)


# ---------------------------------------------------------------- 北侧实验室内部（背景）

func _build_lab_north() -> void:
	# (a) 通风橱
	_fume_hood(Vector3(-8.6, 0.0, -4.75), 1.7, 2.25, 0.80, 0.0, Color(0.24, 0.75, 0.62))
	# (b) 培养罐 ×2（发光液体）
	_tank_pair(Vector3(-5.6, 0.0, -4.45), 0.0, C_TANK)
	# (c) 实验台 + 显微镜 + 试剂架
	_lab_bench(Vector3(-2.6, 0.0, -4.35), 2.1, 0.80, ["micro", "rack", "screen"])
	# (d) 设备立柱（分析机柜，带灯点）
	_server_rack(Vector3(0.9, 0.0, -4.95), 1.1, 2.35, 0.55, 0.0)
	_server_rack(Vector3(2.15, 0.0, -4.95), 0.7, 1.95, 0.50, 0.0)
	# (e) 试剂架 / 储物柜
	_reagent_cabinet(Vector3(4.75, 0.0, -4.85), 1.75, 2.05, 0.55, 0.0)
	# (f) 实验台 + 双屏 + 键盘
	_lab_bench(Vector3(7.9, 0.0, -4.40), 2.2, 0.80, ["screen", "screen", "micro"])
	# (g) 角落储物柜 + 管线立管
	_reagent_cabinet(Vector3(10.28, 0.0, -4.9), 1.1, 1.85, 0.5, 0.0)
	_box_pipe_vertical(Vector3(-10.45, 1.4, -5.45), 2.8, C_METAL)
	_box_pipe_vertical(Vector3(-10.2, 1.4, -5.45), 2.8, Color(0.46, 0.20, 0.18))
	_box_pipe_vertical(Vector3(10.62, 1.4, -5.45), 2.8, C_METAL)
	# 地面推车 / 凳子（装饰）
	_stool(Vector3(-7.2, 0.0, -3.1), C_METAL)
	_stool(Vector3(6.4, 0.0, -3.25), C_METAL)
	_stool(Vector3(1.5, 0.0, -3.6), C_METAL)


# ---------------------------------------------------------------- 南侧实验室内部（低剖切展示）

func _build_lab_south() -> void:
	# (a) 实验台 + 显微镜 + 试剂架
	_lab_bench(Vector3(-8.8, 0.0, 3.30), 1.9, 0.80, ["micro", "rack", "screen"])
	# (b) 储物柜
	_reagent_cabinet(Vector3(-5.6, 0.0, 3.65), 1.15, 1.75, 0.55, 0.0)
	# (c) 培养罐 ×2
	_tank_pair(Vector3(-2.5, 0.0, 3.85), 0.0, C_TANK2)
	# (d) 通风橱（高，但位于南侧且靠内，不挡走廊）
	_fume_hood(Vector3(0.9, 0.0, 3.72), 1.65, 2.02, 0.80, 0.0, Color(0.28, 0.80, 0.66))
	# (e) 实验台 + 双屏 + 离心机
	_lab_bench(Vector3(4.5, 0.0, 3.35), 2.15, 0.80, ["screen", "screen", "rack"])
	# (f) 设备柜 / 服务器
	_server_rack(Vector3(7.65, 0.0, 3.72), 1.15, 2.02, 0.55, 0.0)
	# (g) 小实验台 + 屏幕
	_lab_bench(Vector3(10.0, 0.0, 3.45), 1.3, 0.80, ["screen", "micro"])
	# 地面线缆与凳子
	_stool(Vector3(-7.4, 0.0, 2.55), C_METAL)
	_stool(Vector3(3.4, 0.0, 2.75), C_METAL)
	_stool(Vector3(8.6, 0.0, 2.85), C_METAL)
	add_box(Vector3(-6.9, 0.03, 3.9), Vector3(0.09, 0.05, 1.5), Color(0.10, 0.10, 0.12))
	add_box(Vector3(2.9, 0.03, 3.8), Vector3(0.09, 0.05, 1.4), Color(0.10, 0.10, 0.12))
	add_box(Vector3(6.4, 0.03, 3.75), Vector3(0.09, 0.05, 1.3), Color(0.10, 0.10, 0.12))


# ---------------------------------------------------------------- 实验室家具 / 设备

func _fume_hood(pos: Vector3, w: float, h: float, d: float, yaw_deg: float, glow: Color) -> void:
	var base := Node3D.new()
	base.name = "FumeHood"
	base.position = pos
	base.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	add_child(base)
	_add_local_box(base, Vector3(0.0, 0.46, 0.0), Vector3(w, 0.92, d), C_CAB)
	_add_local_box(base, Vector3(0.0, 0.30, d * 0.5), Vector3(w - 0.18, 0.46, 0.03), C_CAB_D)
	_add_local_box(base, Vector3(-w * 0.5 + 0.09, 0.48, d * 0.5 - 0.02), Vector3(0.06, 0.04, 0.04), C_STEEL)
	_add_local_box(base, Vector3(w * 0.5 - 0.09, 0.48, d * 0.5 - 0.02), Vector3(0.06, 0.04, 0.04), C_STEEL)
	# 上部柜体 + 玻璃视窗（拉门）
	var upper_h := maxf(0.9, h - 0.92)
	_add_local_box(base, Vector3(0.0, 0.92 + upper_h * 0.5, -0.06), Vector3(w, upper_h, d - 0.12), C_CAB)
	_add_local_box(base, Vector3(0.0, 0.92 + upper_h * 0.52, d * 0.5 - 0.10), Vector3(w - 0.28, upper_h * 0.62, 0.04), Color(0.10, 0.15, 0.20))
	_add_local_box(base, Vector3(0.0, 0.92 + upper_h * 0.52, d * 0.5 - 0.075), Vector3(w - 0.42, upper_h * 0.48, 0.02), glow, 0.9)
	_add_local_box(base, Vector3(0.0, 0.92 + upper_h * 0.52, d * 0.5 - 0.06), Vector3(0.05, upper_h * 0.48, 0.03), C_CAB_D)
	# 顶部排风罩 + 管道
	_add_local_box(base, Vector3(0.0, h + 0.10, -0.06), Vector3(w + 0.08, 0.20, d * 0.7), C_FRAME_D)
	_add_local_box(base, Vector3(0.0, h + 0.42, -0.06), Vector3(w * 0.42, 0.45, d * 0.42), C_METAL)
	_add_local_box(base, Vector3(0.0, 1.04, d * 0.5 - 0.11), Vector3(w - 0.10, 0.05, 0.05), C_STEEL)
	# 状态灯
	_add_local_box(base, Vector3(-w * 0.5 + 0.14, 0.92 + upper_h - 0.10, d * 0.5 - 0.02), Vector3(0.10, 0.08, 0.04), glow, 1.6)


func _tank_pair(pos: Vector3, yaw_deg: float, glow: Color) -> void:
	var base := Node3D.new()
	base.name = "TankPair"
	base.position = pos
	base.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	add_child(base)
	_add_local_box(base, Vector3(0.0, 0.26, 0.0), Vector3(1.5, 0.52, 0.72), C_CAB)
	_add_local_box(base, Vector3(0.0, 0.54, 0.0), Vector3(1.62, 0.06, 0.82), C_STEEL)
	_add_local_box(base, Vector3(-0.38, 0.26, 0.37), Vector3(0.48, 0.26, 0.02), Color(0.08, 0.10, 0.13))
	_add_local_box(base, Vector3(-0.38, 0.28, 0.39), Vector3(0.10, 0.06, 0.02), C_SCREEN_G, 1.4)
	for sx in [-0.38, 0.38]:
		# 底座金属环
		_add_local_box(base, Vector3(sx, 0.66, 0.0), Vector3(0.50, 0.14, 0.50), C_FRAME_D)
		# 培养罐玻璃筒（发光液体）
		var cyl := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.28
		cm.bottom_radius = 0.28
		cm.height = 1.06
		cm.radial_segments = 12
		cm.rings = 1
		cyl.mesh = cm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(glow.r * 0.8, glow.g * 0.8, glow.b * 0.8, 0.82)
		mat.roughness = 0.2
		mat.emission_enabled = true
		mat.emission = glow
		mat.emission_energy_multiplier = 0.75
		cyl.material_override = mat
		cyl.position = Vector3(sx, 1.28, 0.0)
		base.add_child(cyl)
		# 顶部与底部金属盖
		_add_local_box(base, Vector3(sx, 1.85, 0.0), Vector3(0.58, 0.14, 0.58), C_FRAME_D)
		_add_local_box(base, Vector3(sx, 2.00, 0.0), Vector3(0.22, 0.18, 0.22), C_METAL)
		# 罐内标本暗影（抽象剪影，不血腥）
		_add_local_box(base, Vector3(sx, 1.32, 0.0), Vector3(0.12, 0.34, 0.12), Color(0.10, 0.20, 0.18))
		_add_local_box(base, Vector3(sx, 1.52, 0.0), Vector3(0.18, 0.14, 0.10), Color(0.10, 0.20, 0.18))


func _lab_bench(pos: Vector3, w: float, h: float, props: Array) -> void:
	var base := Node3D.new()
	base.name = "LabBench"
	base.position = pos
	add_child(base)
	# 桌体（柜门 + 台面）
	_add_local_box(base, Vector3(0.0, h * 0.42, 0.0), Vector3(w, h * 0.84, 0.70), C_CAB)
	_add_local_box(base, Vector3(0.0, h - 0.05, 0.0), Vector3(w + 0.10, 0.10, 0.80), C_BENCH)
	_add_local_box(base, Vector3(0.0, h - 0.11, 0.0), Vector3(w + 0.02, 0.03, 0.74), C_BENCH_D)
	# 抽屉/柜门缝
	var n := int(maxf(2.0, w / 0.55))
	for i in n:
		var dx := -w * 0.5 + w / float(n) * (float(i) + 0.5)
		_add_local_box(base, Vector3(dx, h * 0.42, 0.36), Vector3(0.035, h * 0.74, 0.02), C_BENCH_D)
		_add_local_box(base, Vector3(dx, h * 0.64, 0.38), Vector3(0.20, 0.035, 0.03), C_STEEL)
	# 台面道具
	var slots := props.size()
	for i in slots:
		var px := -w * 0.5 + 0.36 + (w - 0.72) * (float(i) / float(maxi(1, slots - 1))) if slots > 1 else 0.0
		var kind := str(props[i])
		match kind:
			"micro":
				_microscope(base, Vector3(px, h, 0.02))
			"rack":
				_vial_rack(base, Vector3(px, h, -0.04))
			"screen":
				_monitor(base, Vector3(px, h, -0.16), Color(0.10, 0.14, 0.18), C_SCREEN_C if i % 2 == 0 else C_SCREEN_G)


func _microscope(base: Node3D, p: Vector3) -> void:
	_add_local_box(base, p + Vector3(0.0, 0.025, 0.0), Vector3(0.24, 0.05, 0.20), C_FRAME_D)
	_add_local_box(base, p + Vector3(0.0, 0.14, -0.05), Vector3(0.07, 0.22, 0.07), C_METAL)
	_add_local_box(base, p + Vector3(0.0, 0.26, 0.03), Vector3(0.08, 0.08, 0.20), C_FRAME_D)
	_add_local_box(base, p + Vector3(0.0, 0.335, 0.07), Vector3(0.05, 0.08, 0.05), C_STEEL)


func _vial_rack(base: Node3D, p: Vector3) -> void:
	_add_local_box(base, p + Vector3(0.0, 0.04, 0.0), Vector3(0.42, 0.08, 0.22), C_BENCH_D)
	var cols := [C_SCREEN_G, C_SCREEN_C, C_SCREEN_O, Color(0.86, 0.36, 0.62), C_SCREEN_C, C_SCREEN_G]
	for i in 6:
		var vx := -0.16 + float(i) * 0.064
		var mat_col: Color = cols[i % cols.size()]
		_add_local_box(base, p + Vector3(vx, 0.19, 0.0), Vector3(0.042, 0.20, 0.042), mat_col, 0.9)


func _monitor(base: Node3D, p: Vector3, frame_col: Color, screen_col: Color) -> void:
	_add_local_box(base, p + Vector3(0.0, 0.02, 0.0), Vector3(0.30, 0.04, 0.20), C_FRAME_D)
	_add_local_box(base, p + Vector3(0.0, 0.13, -0.04), Vector3(0.07, 0.18, 0.06), C_METAL)
	_add_local_box(base, p + Vector3(0.0, 0.36, -0.02), Vector3(0.60, 0.40, 0.06), frame_col)
	_add_local_box(base, p + Vector3(0.0, 0.36, 0.015), Vector3(0.50, 0.30, 0.02), screen_col, 1.25)
	# 屏幕内容条
	_add_local_box(base, p + Vector3(-0.06, 0.42, 0.03), Vector3(0.30, 0.035, 0.01), Color(0.85, 0.97, 1.0), 1.5)
	_add_local_box(base, p + Vector3(-0.10, 0.35, 0.03), Vector3(0.22, 0.03, 0.01), Color(0.85, 0.97, 1.0), 1.2)
	_add_local_box(base, p + Vector3(0.06, 0.29, 0.03), Vector3(0.30, 0.03, 0.01), Color(0.95, 0.80, 0.5), 1.0)


func _server_rack(pos: Vector3, w: float, h: float, d: float, yaw_deg: float) -> void:
	var base := Node3D.new()
	base.name = "ServerRack"
	base.position = pos
	base.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	add_child(base)
	_add_local_box(base, Vector3(0.0, h * 0.5, 0.0), Vector3(w, h, d), C_CAB_D)
	_add_local_box(base, Vector3(0.0, h * 0.5, d * 0.5), Vector3(w - 0.12, h - 0.20, 0.03), Color(0.12, 0.14, 0.18))
	_add_local_box(base, Vector3(0.0, h + 0.08, 0.0), Vector3(w + 0.06, 0.16, d + 0.06), C_FRAME_D)
	# 指示灯横排
	var rows := int((h - 0.5) / 0.26)
	for r in rows:
		var yy := 0.40 + float(r) * 0.26
		_add_local_box(base, Vector3(-w * 0.18, yy, d * 0.5 + 0.025), Vector3(w * 0.34, 0.07, 0.02), C_SCREEN_G if r % 3 != 1 else C_SCREEN_C, 1.3)
		_add_local_box(base, Vector3(w * 0.28, yy, d * 0.5 + 0.025), Vector3(0.07, 0.07, 0.02), C_SCREEN_O if r % 2 == 0 else Color(1.0, 0.25, 0.2), 1.8)
		_add_local_box(base, Vector3(w * 0.16, yy, d * 0.5 + 0.025), Vector3(0.05, 0.05, 0.02), C_SCREEN_G, 1.0)
	# 顶部线缆
	_add_local_box(base, Vector3(0.0, h + 0.20, -d * 0.1), Vector3(0.10, 0.20, 0.10), C_METAL)


func _reagent_cabinet(pos: Vector3, w: float, h: float, d: float, yaw_deg: float) -> void:
	var base := Node3D.new()
	base.name = "ReagentCabinet"
	base.position = pos
	base.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	add_child(base)
	_add_local_box(base, Vector3(0.0, h * 0.5, 0.0), Vector3(w, h, d), C_CAB)
	_add_local_box(base, Vector3(0.0, h * 0.5, d * 0.5 - 0.02), Vector3(w - 0.14, h - 0.26, 0.03), Color(0.13, 0.17, 0.22))
	# 三层隔板 + 试剂瓶
	for k in 3:
		var yy := 0.42 + float(k) * 0.50
		_add_local_box(base, Vector3(0.0, yy - 0.16, d * 0.5 - 0.005), Vector3(w - 0.16, 0.04, 0.05), C_BENCH)
		var bottles := 4
		for b in bottles:
			var bx := -w * 0.5 + 0.24 + (w - 0.48) * float(b) / float(bottles - 1)
			var c := C_SCREEN_G if (b + k) % 3 == 0 else (C_SCREEN_C if (b + k) % 3 == 1 else C_SCREEN_O)
			_add_local_box(base, Vector3(bx, yy, d * 0.5 + 0.01), Vector3(0.10, 0.18, 0.08), c, 0.65)
	# 柜门框 + 把手
	_add_local_box(base, Vector3(0.0, h * 0.5, d * 0.5 + 0.012), Vector3(0.045, h - 0.26, 0.025), C_CAB_D)
	_add_local_box(base, Vector3(-0.10, h * 0.55, d * 0.5 + 0.025), Vector3(0.03, 0.16, 0.03), C_STEEL)
	add_label(pos + Vector3(0.0, h + 0.16, 0.0), "试剂柜", 24, Color(0.86, 0.92, 1.0), 0.006)


func _stool(pos: Vector3, color: Color) -> void:
	add_box(pos + Vector3(0.0, 0.42, 0.0), Vector3(0.36, 0.07, 0.36), color)
	add_box(pos + Vector3(0.0, 0.21, 0.0), Vector3(0.07, 0.42, 0.07), C_FRAME_D)
	add_box(pos + Vector3(0.0, 0.04, 0.0), Vector3(0.34, 0.05, 0.34), C_FRAME_D)


func _box_pipe_vertical(pos: Vector3, height: float, color: Color) -> void:
	add_box(Vector3(pos.x, height * 0.5, pos.z), Vector3(0.12, height, 0.12), color)


func _add_local_box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, emission := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = make_mat(color, emission)
	mi.position = pos
	parent.add_child(mi)
	return mi


# ---------------------------------------------------------------- 走廊地面 / 标记

func _build_corridor_marks() -> void:
	# 走廊两端信息牌（挂在西/东端墙侧，不占走道）
	add_box(Vector3(CORRIDOR_X0 + 0.03, 1.62, 1.05), Vector3(0.05, 0.72, 0.62), Color(0.08, 0.10, 0.14))
	add_box(Vector3(CORRIDOR_X0 + 0.065, 1.62, 1.05), Vector3(0.02, 0.54, 0.44), Color(0.06, 0.26, 0.30), 0.55)
	add_box(Vector3(CORRIDOR_X0 + 0.08, 1.74, 1.05), Vector3(0.012, 0.07, 0.34), C_SCREEN_G, 1.4)
	add_box(Vector3(CORRIDOR_X0 + 0.08, 1.60, 0.96), Vector3(0.012, 0.05, 0.24), C_SCREEN_C, 1.1)
	add_box(Vector3(CORRIDOR_X0 + 0.08, 1.48, 1.10), Vector3(0.012, 0.05, 0.30), C_SCREEN_O, 1.0)


# ---------------------------------------------------------------- 应急闪烁灯 / 点光源

func _build_lamps() -> void:
	_blink_mat = StandardMaterial3D.new()
	_blink_mat.albedo_color = Color(0.42, 0.08, 0.07)
	_blink_mat.emission_enabled = true
	_blink_mat.emission = Color(1.0, 0.16, 0.10)
	_blink_mat.emission_energy_multiplier = 1.2
	_blink_mat.roughness = 0.5
	var xs := [-8.8, -3.5, 3.3, 8.8]
	for i in xs.size():
		var lamp := MeshInstance3D.new()
		lamp.name = "BlinkLamp_%d" % i
		var bm := BoxMesh.new()
		bm.size = Vector3(0.34, 0.11, 0.06)
		lamp.mesh = bm
		lamp.material_override = _blink_mat
		lamp.position = Vector3(float(xs[i]), 2.09, GLASS_N_Z + 0.125)
		add_child(lamp)


func _build_lights() -> void:
	for lx in [-9.0, -4.5, 0.0, 4.5, 9.0]:
		add_omni(Vector3(float(lx), 2.35, 0.0), Color(0.78, 0.86, 1.0), 0.88, 9.0)
	# 北实验室：冷白工作光
	for lx in [-6.6, 0.2, 6.8]:
		add_omni(Vector3(float(lx), 2.55, -3.9), Color(0.72, 0.86, 1.0), 0.85, 8.0)
	# 南实验室：暖色工作灯（与冷走廊形成对比）
	for lx in [-6.2, 4.8]:
		add_omni(Vector3(float(lx), 2.45, 3.8), Color(1.0, 0.88, 0.72), 0.80, 7.5)


# ---------------------------------------------------------------- 运行期：NPC / 游走研究员

func _setup_runtime() -> void:
	if not npcs.is_empty() or not wanderers.is_empty():
		return
	add_npc("fang_lan", "方岚", "fang_lan", Vector3(-5.9, 0.0, 0.82), 180.0, 2.1, "对话")
	add_npc("gao_yuan", "高远", "gao_yuan", Vector3(0.8, 0.0, -0.82), 0.0, 2.1, "对话")
	add_npc("zhong_huaiyuan", "钟怀远", "zhong_huaiyuan", Vector3(7.3, 0.0, 0.78), 270.0, 2.1, "对话")
	# 背景群演：两名沿走廊来回走动的科学家（纯摆设，不可对话，有碰撞体积）
	# 游走范围 x -6.2..9.4：不覆盖西端出生点 (-9,0)，避免出生即被动态碰撞体顶住
	var wb := Rect2(-6.2, -0.62, 15.6, 1.24)
	var wa := add_wanderer("researcher_a", "researcher_a", Vector3(3.4, 0.0, -0.35), wb, 0.78)
	var wb2 := add_wanderer("researcher_b", "researcher_b", Vector3(5.0, 0.0, -0.20), wb, 0.66)
	for w in [wa, wb2]:
		if w == null:
			continue
		for n in npcs:
			var rig := n.get("rig") as Node3D
			if rig != null:
				(w as WandererNpc).avoid.append(rig)


## 烘焙场景加载后：重新绑定玻璃/闪烁灯材质 + 运行期 NPC
func bind_baked() -> void:
	super.bind_baked()
	_t = 0.0
	_glass_mat = null
	_blink_mat = null
	var g0 := get_node_or_null("GlassPane_0") as MeshInstance3D
	if g0 != null:
		_glass_mat = g0.material_override as StandardMaterial3D
	var l0 := get_node_or_null("BlinkLamp_0") as MeshInstance3D
	if l0 != null:
		_blink_mat = l0.material_override as StandardMaterial3D
	_setup_runtime()


func _process(delta: float) -> void:
	_t += delta
	if _blink_mat != null:
		_blink_mat.emission_energy_multiplier = 0.45 + 1.75 * absf(sin(_t * 2.3))
