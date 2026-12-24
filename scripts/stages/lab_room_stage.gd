class_name LabRoomStage
extends StageBase
## 序章 · 七年前镜界研究所 场景 3：三号镜室（大镜厅）
##
## 布局（参考作者手绘 `人手工画的示意素材/研究所7年前/第3个场景.png`）：
##  - 大房间约 16.3m × 10.3m；北侧抬高台子（两级台阶/实心）+ 巨大镀银镜（3.4m × 2.5m，`MirrorSurface`）
##  - 镜前并排 3 位科学家（钟怀远 / 高远 / 方岚），台前朝向房间
##  - 房间中央「剧情点」：地面同步位圆环 + 编号 SYNC-01（center 锚点）
##  - 左右两侧各 3 排 × 2 个控制台/设备机柜（共 12 台，实心障碍）
##  - 南侧入口：门禁龙门 + 门禁台 + 地垫；南墙剖切 1.05m；北/侧墙全高，墙上玻璃观察窗/标语/管线/应急警报灯
##  - 视觉：《生化危机1》电影实验室气质（冷白/蓝灰地砖 + 黄色/红色警示线 + 青蓝镜光 + 绿色/橙色屏幕 + 暖白工作灯）
##
## 复用：五卷主线「第 100 / 199 层 七年前的实验室」也加载本场景；锚点 default/center/mirror/west/east。
## 接口（main.gd 依赖）：
##  const 无需；`MirrorSurface` 节点 + `_mirror_mat`、`AlarmLamp_0..` + `_alarm_mat`、set_alarm(on)、boost_mirror(v)
##  spawn_point（南侧入口内安全点）、spawn_yaw=180（面向北）、player_model=xu_wen、bgm=bgm_rift.ogg。

const SPAWN_POINT := Vector3(0.0, 0.0, 3.55)
const ROOM_X := 8.15          # 东西墙内面 ±8.15（净宽 16.3m）
const ROOM_N_Z := -5.2        # 北墙内面
const ROOM_S_Z := 5.15        # 南墙内面
const DAIS_Z0 := -5.2
const DAIS_Z1 := -3.1
const DAIS_HALF_X := 2.9
const DAIS_H := 0.28
const STEP_Z0 := -3.38
const STEP_Z1 := -3.1
const STEP_HALF_X := 3.3
const STEP_H := 0.14
const WALL_H := 3.7
const CUT_H := 1.05

const CONSOLE_COLS := [-5.85, -4.35, 4.35, 5.85]
const CONSOLE_ROWS := [-1.2, 0.8, 2.8]
const CONSOLE_W := 1.15
const CONSOLE_D := 0.70
const CENTER_MARK := Vector3(0.0, 0.0, 0.9)   # 剧情点 / 同步位
const MIRROR_POS := Vector3(0.0, 1.63, -4.96)

const C_FLOOR := Color(0.25, 0.27, 0.31)
const C_FLOOR_DARK := Color(0.19, 0.21, 0.25)
const C_FLOOR_LINE := Color(0.37, 0.40, 0.45)
const C_WALL := Color(0.29, 0.32, 0.38)
const C_WALL_D := Color(0.15, 0.17, 0.21)
const C_WALL_PANEL := Color(0.24, 0.27, 0.32)
const C_CAP := Color(0.09, 0.10, 0.13)
const C_STEEL := Color(0.54, 0.58, 0.63)
const C_METAL := Color(0.38, 0.42, 0.47)
const C_GOLD := Color(0.74, 0.60, 0.28)
const C_GOLD_D := Color(0.50, 0.40, 0.18)
const C_RED := Color(0.70, 0.13, 0.11)
const C_RED_DIM := Color(0.50, 0.14, 0.12)
const C_YELLOW := Color(0.85, 0.69, 0.19)
const C_CYAN := Color(0.42, 0.80, 0.94)
const C_GLASS := Color(0.20, 0.34, 0.46)
const C_DOOR := Color(0.27, 0.31, 0.37)
const C_DOOR_IN := Color(0.34, 0.39, 0.46)
const C_SCREEN_C := Color(0.28, 0.78, 0.95)
const C_SCREEN_G := Color(0.30, 0.92, 0.72)
const C_SCREEN_O := Color(0.98, 0.62, 0.28)
const C_SCREEN_R := Color(0.96, 0.36, 0.30)

var _mirror_mat: StandardMaterial3D
var _alarm_mat: StandardMaterial3D
var _alarm_on := false
var _mirror_boost := 0.0
var _t := 0.0
var _alarm_lights: Array[OmniLight3D] = []


func _ready() -> void:
	if baked:
		bind_baked()
		return
	player_model = "res://assets/models/characters/xu_wen.glb"
	bgm = "bgm_rift.ogg"
	spawn_point = SPAWN_POINT
	spawn_yaw = 180.0
	walk_bounds = Rect2(-ROOM_X, -4.9, ROOM_X * 2.0, ROOM_S_Z + 4.9)
	cam_offset = Vector3(0.0, 13.6, 8.6)
	cam_look_offset = Vector3(0.0, 0.7, -1.8)
	_alarm_on = false
	_mirror_boost = 0.0
	_t = 0.0
	_alarm_lights.clear()
	obstacles.clear()
	_build()

	if not bake_skip_runtime:
		_setup_runtime()


func _build() -> void:
	add_env(Color(0.02, 0.03, 0.055), Color(0.50, 0.58, 0.74), 0.52, true, Color(0.04, 0.06, 0.10), 0.012)

	_build_floor()
	_build_walls()
	_build_dais_and_mirror()
	_build_consoles()
	_build_entrance()
	_build_wall_props()
	_build_alarm()
	_build_lights()


# ---------------------------------------------------------------- 地面 / 地标

func _build_floor() -> void:
	# 沙盘底座 + 地板
	add_box(Vector3(0.0, -0.09, 0.0), Vector3(17.0, 0.16, 11.0), C_CAP)
	add_plane(Vector3(0.0, 0.0, 0.0), Vector2(16.6, 10.6), C_FLOOR)

	# 地砖分缝（2m 大格）
	for tx in [-7.0, -5.0, -3.0, -1.0, 1.0, 3.0, 5.0, 7.0]:
		add_plane(Vector3(float(tx), 0.005, 0.0), Vector2(0.035, 10.3), C_FLOOR_LINE)
	for tz in [-4.0, -2.0, 0.0, 2.0, 4.0]:
		add_plane(Vector3(0.0, 0.005, float(tz)), Vector2(16.3, 0.035), C_FLOOR_LINE)

	# 中央走道深色拼花带（入口 → 同步位）
	add_plane(Vector3(0.0, 0.007, 3.05), Vector2(1.7, 3.6), C_FLOOR_DARK)
	add_plane(Vector3(0.0, 0.007, 1.95), Vector2(2.1, 0.10), Color(0.42, 0.45, 0.50))
	# 两侧设备区深色地台（控制台下面）
	add_plane(Vector3(-5.1, 0.007, 0.8), Vector2(3.3, 5.2), Color(0.21, 0.23, 0.27))
	add_plane(Vector3(5.1, 0.007, 0.8), Vector2(3.3, 5.2), Color(0.21, 0.23, 0.27))

	# 北台前黄黑警示带
	for i in 8:
		var bx := -2.8 + float(i) * 0.8
		var col := C_YELLOW if i % 2 == 0 else Color(0.12, 0.13, 0.15)
		add_plane(Vector3(bx, 0.012, -2.99), Vector2(0.80, 0.14), col)
	# 镜子正前方地面定位线（同步位 → 镜台）
	add_plane(Vector3(0.0, 0.010, -2.05), Vector2(0.10, 1.55), Color(0.40, 0.62, 0.78))
	add_plane(Vector3(0.0, 0.010, -1.28), Vector2(0.56, 0.08), Color(0.40, 0.62, 0.78))
	add_plane(Vector3(0.0, 0.010, -0.92), Vector2(0.56, 0.08), Color(0.40, 0.62, 0.78))

	# 中央剧情点：同步位方台 + 发光圆环 + 中心光斑
	add_plane(Vector3(CENTER_MARK.x, 0.011, CENTER_MARK.z), Vector2(2.5, 2.5), Color(0.16, 0.19, 0.23))
	add_plane(Vector3(CENTER_MARK.x, 0.013, CENTER_MARK.z), Vector2(2.24, 2.24), Color(0.28, 0.31, 0.37))
	add_plane(Vector3(CENTER_MARK.x, 0.015, CENTER_MARK.z), Vector2(2.14, 2.14), Color(0.21, 0.24, 0.29))
	_flat_ring(Vector3(CENTER_MARK.x, 0.020, CENTER_MARK.z), 0.86, 0.09, Color(0.42, 0.80, 0.95), 0.9)
	_flat_ring(Vector3(CENTER_MARK.x, 0.021, CENTER_MARK.z), 0.62, 0.05, Color(0.42, 0.80, 0.95), 0.7)
	# 中心光斑（圆盘）
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.34
	cm.bottom_radius = 0.34
	cm.height = 0.02
	cm.radial_segments = 20
	disc.mesh = cm
	disc.material_override = make_mat(Color(0.46, 0.84, 0.98), 1.15)
	disc.position = Vector3(CENTER_MARK.x, 0.026, CENTER_MARK.z)
	add_child(disc)
	# 四角定位角标
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			add_plane(Vector3(CENTER_MARK.x + sx * 1.02, 0.022, CENTER_MARK.z + sz * 1.02), Vector2(0.28, 0.07), C_YELLOW)
			add_plane(Vector3(CENTER_MARK.x + sx * 1.02, 0.022, CENTER_MARK.z + sz * 1.02), Vector2(0.07, 0.28), C_YELLOW)
	_floor_label(Vector3(0.0, 0.024, 2.16), "同步位 · SYNC-01", 42, Color(0.66, 0.84, 0.96, 0.88), 0.0075)
	# 镜界层名（五卷主线复用时由 StoryDirector 写入，如「镜界 · 第 199 层」；序章为空不显示）
	var fl := _floor_label(Vector3(0.0, 0.024, 2.92), "", 38, Color(0.66, 0.84, 1.0, 0.9), 0.0076)
	fl.name = "FloorLabel"

	# 区域编号 / 其它地贴
	_floor_label(Vector3(-5.0, 0.024, 4.42), "B3-03 · 三号镜室", 44, Color(0.64, 0.80, 0.94, 0.80), 0.0078)
	_floor_label(Vector3(5.9, 0.024, 3.68), "镜环集团 · 镜界计划", 34, Color(0.64, 0.80, 0.94, 0.70), 0.0070)
	# 两侧通道导向线
	add_plane(Vector3(-7.3, 0.010, 0.8), Vector2(0.08, 5.4), C_YELLOW)
	add_plane(Vector3(7.3, 0.010, 0.8), Vector2(0.08, 5.4), C_YELLOW)

	# 地面线缆（从控制台到台前）
	add_box(Vector3(-4.15, 0.028, -2.05), Vector3(0.10, 0.045, 1.55), Color(0.07, 0.07, 0.09))
	add_box(Vector3(4.15, 0.028, -2.05), Vector3(0.10, 0.045, 1.55), Color(0.07, 0.07, 0.09))
	add_box(Vector3(-5.10, 0.028, 3.60), Vector3(2.4, 0.045, 0.09), Color(0.07, 0.07, 0.09))
	add_box(Vector3(5.10, 0.028, 3.60), Vector3(2.4, 0.045, 0.09), Color(0.07, 0.07, 0.09))


func _flat_ring(center: Vector3, radius: float, width: float, color: Color, emission := 0.0) -> Node3D:
	var root := Node3D.new()
	root.name = "SyncRing"
	root.position = center
	add_child(root)
	var n := 18
	for i in n:
		var ang := float(i) / float(n) * TAU
		var seg := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(width, 0.012, radius * 0.36)
		seg.mesh = bm
		seg.material_override = make_mat(color, emission)
		var r := radius - width * 0.5
		seg.position = Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		seg.rotation.y = -ang
		root.add_child(seg)
	return root


func _floor_label(pos: Vector3, text: String, font_size := 40, color := Color(0.8, 0.86, 0.94), pixel_size := 0.007) -> Label3D:
	var l := add_label(pos, text, font_size, color, pixel_size, false)
	l.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	l.no_depth_test = true
	l.outline_size = 8
	l.outline_modulate = Color(0.02, 0.03, 0.05, 0.7)
	return l


# ---------------------------------------------------------------- 墙体

func _build_walls() -> void:
	# 北墙（全高 3.7m，镜子背景）
	add_box(Vector3(0.0, WALL_H * 0.5, ROOM_N_Z - 0.15), Vector3(16.9, WALL_H, 0.3), C_WALL)
	add_box(Vector3(0.0, WALL_H + 0.03, ROOM_N_Z - 0.15), Vector3(17.0, 0.06, 0.38), C_CAP)
	_north_finish()

	# 东西侧墙（全高）
	for sx in [-1.0, 1.0]:
		var x: float = float(sx) * (ROOM_X + 0.15)
		add_box(Vector3(x, WALL_H * 0.5, -0.025), Vector3(0.3, WALL_H, 10.95), C_WALL)
		add_box(Vector3(x, WALL_H + 0.03, -0.025), Vector3(0.38, 0.06, 11.0), C_CAP)
		_side_finish(sx)

	# 南墙（镜头同侧，剖切 1.05m；中间留 3.5m 入口）
	add_box(Vector3(-5.1, CUT_H * 0.5, 5.3), Vector3(6.4, CUT_H, 0.3), C_WALL)
	add_box(Vector3(5.1, CUT_H * 0.5, 5.3), Vector3(6.4, CUT_H, 0.3), C_WALL)
	add_box(Vector3(-5.1, CUT_H + 0.03, 5.3), Vector3(6.4, 0.06, 0.38), C_CAP)
	add_box(Vector3(5.1, CUT_H + 0.03, 5.3), Vector3(6.4, 0.06, 0.38), C_CAP)
	for seg in [[-5.1, 6.4], [5.1, 6.4]]:
		add_box(Vector3(float(seg[0]), 0.72, 5.455), Vector3(float(seg[1]), 0.10, 0.03), C_RED_DIM)
		add_box(Vector3(float(seg[0]), 0.16, 5.455), Vector3(float(seg[1]), 0.18, 0.03), C_WALL_D)
	# 入口两侧短墙垛（收口）
	for sx in [-1.0, 1.0]:
		add_box(Vector3(sx * 1.86, 1.24, 5.22), Vector3(0.24, 2.48, 0.30), C_STEEL)
		add_box(Vector3(sx * 1.86, 0.20, 5.06), Vector3(0.30, 0.40, 0.06), C_YELLOW)


func _north_finish() -> void:
	var zf := ROOM_N_Z + 0.02
	# 墙裙 + 红色警示带 + 金属腰线
	add_box(Vector3(0.0, 0.5, zf), Vector3(16.3, 1.0, 0.028), C_WALL_D)
	add_box(Vector3(0.0, 1.04, zf + 0.006), Vector3(16.3, 0.09, 0.04), C_RED_DIM)
	add_box(Vector3(0.0, 1.11, zf + 0.010), Vector3(16.3, 0.045, 0.048), C_STEEL)
	# 面板分缝（左右两侧露出的墙面）
	for px in [-7.6, -6.2, -4.9, 4.9, 6.2, 7.6]:
		add_box(Vector3(float(px), 2.2, zf + 0.006), Vector3(0.07, 2.1, 0.04), C_WALL_PANEL)
	# 顶部管线（左右两侧）
	for sx in [-1.0, 1.0]:
		var cx: float = float(sx) * 5.85
		add_box(Vector3(cx, 3.42, zf + 0.07), Vector3(4.4, 0.12, 0.12), C_METAL)
		add_box(Vector3(cx, 3.26, zf + 0.06), Vector3(4.4, 0.08, 0.10), Color(0.46, 0.20, 0.18))
		add_box(Vector3(sx * 7.85, 1.85, zf + 0.05), Vector3(0.14, 3.4, 0.12), C_METAL)
		add_box(Vector3(sx * 7.62, 1.85, zf + 0.04), Vector3(0.09, 3.4, 0.10), Color(0.46, 0.20, 0.18))
	# 墙面标语（右上方北墙 + 南侧剖切墙外立面：避开左上角 HUD 遮挡，也不会在镜头边缘裁切）
	add_label(Vector3(5.6, 2.86, ROOM_N_Z + 0.10), "镜界计划 · 第三阶段", 34, Color(0.84, 0.93, 1.0), 0.0080)
	add_label(Vector3(5.2, 0.50, 5.52), "镜界同步实验", 34, Color(0.84, 0.93, 1.0), 0.0078)
	# 左墙大屏（状态监控墙）
	add_box(Vector3(-5.6, 1.98, ROOM_N_Z + 0.06), Vector3(2.5, 1.15, 0.06), Color(0.07, 0.09, 0.13))
	add_box(Vector3(-5.6, 1.98, ROOM_N_Z + 0.095), Vector3(2.28, 0.94, 0.02), Color(0.05, 0.22, 0.28), 0.5)
	add_box(Vector3(-5.98, 2.16, ROOM_N_Z + 0.11), Vector3(1.44, 0.10, 0.012), C_SCREEN_C, 1.4)
	add_box(Vector3(-6.02, 1.96, ROOM_N_Z + 0.11), Vector3(1.36, 0.08, 0.012), C_SCREEN_G, 1.1)
	add_box(Vector3(-5.92, 1.76, ROOM_N_Z + 0.11), Vector3(1.56, 0.08, 0.012), C_SCREEN_O, 1.0)
	add_box(Vector3(-5.50, 1.98, ROOM_N_Z + 0.11), Vector3(0.5, 0.6, 0.012), Color(0.10, 0.30, 0.34), 0.6)
	# 右墙观察窗（控制间玻璃）
	add_box(Vector3(5.6, 1.98, ROOM_N_Z + 0.05), Vector3(2.5, 1.2, 0.07), Color(0.10, 0.12, 0.16))
	add_box(Vector3(5.6, 1.98, ROOM_N_Z + 0.09), Vector3(2.26, 0.96, 0.02), C_GLASS, 0.4)
	add_box(Vector3(5.6, 1.98, ROOM_N_Z + 0.105), Vector3(0.05, 0.96, 0.02), C_METAL)
	add_box(Vector3(5.6, 1.98, ROOM_N_Z + 0.105), Vector3(2.26, 0.05, 0.02), C_METAL)


func _side_finish(sgn: float) -> void:
	var xf := sgn * (ROOM_X - 0.02)
	var face := -sgn
	# 墙裙 + 警示带
	add_box(Vector3(xf, 0.5, -0.025), Vector3(0.028, 1.0, 10.9), C_WALL_D)
	add_box(Vector3(xf + face * 0.006, 1.04, -0.025), Vector3(0.04, 0.09, 10.9), C_RED_DIM)
	add_box(Vector3(xf + face * 0.010, 1.11, -0.025), Vector3(0.048, 0.045, 10.9), C_STEEL)
	# 面板竖缝
	for pz in [-4.6, -2.9, -1.2, 0.5, 2.2, 3.9]:
		add_box(Vector3(xf + face * 0.006, 2.2, float(pz)), Vector3(0.04, 2.1, 0.07), C_WALL_PANEL)
	# 玻璃观察窗 ×2（望向隔壁实验室）
	for wz in [-2.6, 1.5]:
		add_box(Vector3(xf + face * 0.05, 1.98, float(wz)), Vector3(0.07, 1.5, 2.2), Color(0.10, 0.12, 0.16))
		add_box(Vector3(xf + face * 0.09, 1.98, float(wz)), Vector3(0.02, 1.26, 1.96), C_GLASS, 0.38)
		add_box(Vector3(xf + face * 0.105, 1.98, float(wz)), Vector3(0.02, 1.26, 0.05), C_METAL)
		add_box(Vector3(xf + face * 0.105, 1.98, float(wz)), Vector3(0.02, 0.05, 1.96), C_METAL)
		add_box(Vector3(xf + face * 0.11, 2.78, float(wz)), Vector3(0.10, 0.08, 2.3), C_STEEL)
	# 顶部管线
	add_box(Vector3(xf + face * 0.05, 3.42, -0.025), Vector3(0.12, 0.12, 10.8), C_METAL)
	add_box(Vector3(xf + face * 0.04, 3.26, -0.025), Vector3(0.10, 0.08, 10.8), Color(0.46, 0.20, 0.18))


# ---------------------------------------------------------------- 北侧台子 + 大镜子

func _build_dais_and_mirror() -> void:
	# 两级台子（实心障碍）
	add_solid_box(Vector3(0.0, DAIS_H * 0.5, (DAIS_Z0 + DAIS_Z1) * 0.5), Vector3(DAIS_HALF_X * 2.0, DAIS_H, DAIS_Z1 - DAIS_Z0), Color(0.20, 0.23, 0.28))
	add_solid_box(Vector3(0.0, STEP_H * 0.5, (STEP_Z0 + STEP_Z1) * 0.5), Vector3(STEP_HALF_X * 2.0, STEP_H, STEP_Z1 - STEP_Z0), Color(0.24, 0.27, 0.32))
	# 台面压边 + 台阶警示条 + 前沿灯带
	add_box(Vector3(0.0, DAIS_H + 0.02, -4.15), Vector3(DAIS_HALF_X * 2.0 + 0.10, 0.04, 2.16), Color(0.27, 0.30, 0.36))
	add_box(Vector3(0.0, 0.155, STEP_Z1 - 0.01), Vector3(STEP_HALF_X * 2.0 - 0.1, 0.03, 0.05), C_YELLOW)
	add_box(Vector3(0.0, 0.235, DAIS_Z1 + 0.015), Vector3(DAIS_HALF_X * 2.0 - 0.2, 0.05, 0.035), C_YELLOW)
	add_box(Vector3(0.0, 0.17, DAIS_Z1 - 0.005), Vector3(DAIS_HALF_X * 2.0 - 0.6, 0.035, 0.03), C_CYAN, 1.3)
	# 台阶两侧端头
	for sx in [-1.0, 1.0]:
		add_box(Vector3(sx * 3.32, 0.10, -3.24), Vector3(0.12, 0.20, 0.32), C_STEEL)
		add_box(Vector3(sx * 2.92, 0.18, -4.15), Vector3(0.12, 0.36, 2.12), C_STEEL)

	# 镜框背板（靠北墙）
	add_box(Vector3(0.0, 1.70, -5.06), Vector3(4.08, 2.82, 0.24), Color(0.13, 0.15, 0.19))
	# 金色外框：上 / 下 / 左右
	add_box(Vector3(0.0, 2.98, -4.93), Vector3(3.92, 0.22, 0.20), C_GOLD)
	add_box(Vector3(0.0, 0.36, -4.93), Vector3(3.92, 0.24, 0.22), C_GOLD_D)
	add_box(Vector3(-1.86, 1.67, -4.93), Vector3(0.20, 2.48, 0.20), C_GOLD)
	add_box(Vector3(1.86, 1.67, -4.93), Vector3(0.20, 2.48, 0.20), C_GOLD)
	# 金色框上的蚀刻/灯点
	for k in 5:
		add_box(Vector3(-1.4 + float(k) * 0.7, 2.98, -4.82), Vector3(0.34, 0.055, 0.03), Color(0.55, 0.90, 1.0), 1.1)
	add_box(Vector3(-1.86, 1.67, -4.82), Vector3(0.035, 1.5, 0.03), Color(0.55, 0.90, 1.0), 0.9)
	add_box(Vector3(1.86, 1.67, -4.82), Vector3(0.035, 1.5, 0.03), Color(0.55, 0.90, 1.0), 0.9)

	# 镜面（保留节点名 MirrorSurface + _mirror_mat）：约 3.4m 宽 × 2.46m 高
	_mirror_mat = StandardMaterial3D.new()
	_mirror_mat.albedo_color = Color(0.60, 0.84, 0.92)
	_mirror_mat.roughness = 0.18
	_mirror_mat.metallic = 0.25
	_mirror_mat.emission_enabled = true
	_mirror_mat.emission = Color(0.48, 0.85, 1.0)
	_mirror_mat.emission_energy_multiplier = 0.55
	var mirror := MeshInstance3D.new()
	mirror.name = "MirrorSurface"
	var mm := BoxMesh.new()
	mm.size = Vector3(3.42, 2.46, 0.10)
	mirror.mesh = mm
	mirror.material_override = _mirror_mat
	mirror.position = MIRROR_POS
	add_child(mirror)
	# 镜面高光斜条（反射感）
	var shine1 := add_box(Vector3(-0.86, 2.02, -4.892), Vector3(0.16, 1.36, 0.012), Color(0.84, 0.96, 1.0), 1.2)
	shine1.rotation_degrees = Vector3(0.0, 0.0, 24.0)
	var shine2 := add_box(Vector3(-0.36, 1.82, -4.892), Vector3(0.07, 1.06, 0.012), Color(0.84, 0.96, 1.0), 0.9)
	shine2.rotation_degrees = Vector3(0.0, 0.0, 24.0)
	# 镜面底边同步读数条
	add_box(Vector3(0.0, 0.56, -4.885), Vector3(3.0, 0.06, 0.02), Color(0.52, 0.88, 1.0), 1.5)
	# 镜顶横梁 + 同步装置
	add_box(Vector3(0.0, 3.14, -4.96), Vector3(4.3, 0.16, 0.30), C_METAL)
	add_box(Vector3(0.0, 3.14, -4.80), Vector3(2.4, 0.07, 0.04), C_CYAN, 1.5)
	add_box(Vector3(-1.7, 3.14, -4.80), Vector3(0.26, 0.10, 0.06), C_SCREEN_G, 1.4)
	add_box(Vector3(1.7, 3.14, -4.80), Vector3(0.26, 0.10, 0.06), C_SCREEN_O, 1.4)
	add_label(Vector3(0.0, 3.44, -4.94), "镜界研究所 · 三号镜室", 36, Color(0.90, 0.96, 1.0), 0.0080)
	# 镜子左右：镜钥同步立柱
	for sx in [-1.0, 1.0]:
		var px: float = float(sx) * 2.55
		add_box(Vector3(px, 1.42, -4.55), Vector3(0.50, 2.24, 0.56), Color(0.20, 0.23, 0.28))
		add_box(Vector3(px, 2.56, -4.55), Vector3(0.58, 0.12, 0.64), C_METAL)
		add_box(Vector3(px, 2.30, -4.255), Vector3(0.30, 0.34, 0.04), Color(0.07, 0.10, 0.14))
		add_box(Vector3(px, 2.32, -4.232), Vector3(0.20, 0.20, 0.02), C_SCREEN_G, 1.5)
		add_box(Vector3(px, 1.92, -4.26), Vector3(0.34, 0.05, 0.04), C_CYAN, 1.3)
		add_box(Vector3(px, 1.62, -4.26), Vector3(0.34, 0.05, 0.04), C_CYAN, 1.0)
		add_box(Vector3(px, 0.68, -4.26), Vector3(0.42, 0.50, 0.03), Color(0.12, 0.14, 0.18))
		add_box(Vector3(px - sx * 0.09, 0.78, -4.24), Vector3(0.08, 0.08, 0.02), C_SCREEN_O, 1.6)
		add_box(Vector3(px + sx * 0.07, 0.72, -4.24), Vector3(0.08, 0.08, 0.02), C_RED, 1.6)
		add_label(Vector3(px, 2.86, -4.50), "镜钥同步装置", 24, Color(0.64, 0.94, 1.0), 0.0065)
		# 立柱顶部线缆通向北墙
		add_box(Vector3(px, 2.72, -4.88), Vector3(0.12, 0.12, 0.62), Color(0.10, 0.11, 0.13))


# ---------------------------------------------------------------- 控制台 ×12（两侧各 3 排 × 2 台）

func _build_consoles() -> void:
	var variant := 0
	for row in CONSOLE_ROWS.size():
		for col in CONSOLE_COLS.size():
			_console(Vector3(float(CONSOLE_COLS[col]), 0.0, float(CONSOLE_ROWS[row])), variant)
			variant += 1
	# 角落设备柜（贴北墙两侧，实心）
	for sx in [-1.0, 1.0]:
		var cx: float = float(sx) * 7.55
		add_solid_box(Vector3(cx, 0.82, -4.88), Vector3(1.0, 1.64, 0.52), Color(0.22, 0.25, 0.31))
		add_box(Vector3(cx, 1.66, -4.88), Vector3(1.06, 0.08, 0.58), C_METAL)
		add_box(Vector3(cx, 1.20, -4.61), Vector3(0.72, 0.44, 0.02), Color(0.08, 0.10, 0.13))
		add_box(Vector3(cx - 0.12, 1.28, -4.59), Vector3(0.30, 0.06, 0.02), C_SCREEN_G, 1.3)
		add_box(Vector3(cx + 0.16, 1.16, -4.59), Vector3(0.22, 0.05, 0.02), C_SCREEN_O, 1.1)
		add_box(Vector3(cx + 0.26, 1.42, -4.59), Vector3(0.06, 0.06, 0.02), C_RED, 1.8)


func _console(pos: Vector3, variant: int) -> void:
	var body_col := Color(0.21, 0.24, 0.30) if variant % 2 == 0 else Color(0.23, 0.26, 0.32)
	# 实心柜体（障碍由 add_solid_box 自动登记）
	add_solid_box(Vector3(pos.x, 0.425, pos.z), Vector3(CONSOLE_W, 0.85, CONSOLE_D), body_col)
	add_box(Vector3(pos.x, 0.88, pos.z), Vector3(CONSOLE_W + 0.06, 0.06, CONSOLE_D + 0.06), Color(0.31, 0.35, 0.41))
	# 前面板（朝南，面向房间/镜头）：屏幕 + 按钮 + 散热格栅
	var fz := pos.z + CONSOLE_D * 0.5 + 0.012
	var scr_col: Color = [C_SCREEN_C, C_SCREEN_G, C_SCREEN_O, C_SCREEN_R][variant % 4]
	add_box(Vector3(pos.x - 0.12, 0.58, fz), Vector3(0.66, 0.34, 0.03), Color(0.06, 0.08, 0.11))
	add_box(Vector3(pos.x - 0.12, 0.58, fz + 0.02), Vector3(0.54, 0.24, 0.015), scr_col, 1.15)
	add_box(Vector3(pos.x - 0.18, 0.62, fz + 0.03), Vector3(0.34, 0.045, 0.01), Color(0.86, 0.97, 1.0), 1.3)
	add_box(Vector3(pos.x - 0.14, 0.54, fz + 0.03), Vector3(0.26, 0.035, 0.01), Color(0.86, 0.97, 1.0), 1.0)
	# 按钮列（右侧）
	for bi in 4:
		var bcol: Color = [C_SCREEN_G, C_SCREEN_O, C_SCREEN_C, C_RED][bi]
		add_box(Vector3(pos.x + 0.32, 0.72 - float(bi) * 0.11, fz + 0.01), Vector3(0.09, 0.07, 0.025), bcol, 1.5)
	# 下部散热格栅
	for gi in 3:
		add_box(Vector3(pos.x - 0.12, 0.28 - float(gi) * 0.07, fz + 0.005), Vector3(0.62, 0.03, 0.02), Color(0.10, 0.12, 0.15))
	# 台面显示器（朝南）
	add_box(Vector3(pos.x, 0.93, pos.z - 0.10), Vector3(0.30, 0.08, 0.24), C_METAL)
	add_box(Vector3(pos.x - 0.05, 1.16, pos.z - 0.14), Vector3(0.62, 0.40, 0.055), Color(0.08, 0.10, 0.13))
	add_box(Vector3(pos.x - 0.05, 1.16, pos.z - 0.108), Vector3(0.52, 0.30, 0.02), scr_col, 1.2)
	add_box(Vector3(pos.x - 0.12, 1.22, pos.z - 0.094), Vector3(0.32, 0.035, 0.01), Color(0.88, 0.98, 1.0), 1.4)
	add_box(Vector3(pos.x - 0.10, 1.14, pos.z - 0.094), Vector3(0.26, 0.03, 0.01), Color(0.88, 0.98, 1.0), 1.1)
	# 台面键盘 + 指示灯
	add_box(Vector3(pos.x + 0.06, 0.925, pos.z + 0.16), Vector3(0.50, 0.03, 0.20), Color(0.14, 0.16, 0.20))
	add_box(Vector3(pos.x - 0.42, 0.925, pos.z + 0.12), Vector3(0.06, 0.03, 0.06), C_SCREEN_G, 1.6)
	add_box(Vector3(pos.x + 0.44, 0.925, pos.z - 0.06), Vector3(0.08, 0.03, 0.08), C_RED, 1.6)
	# 地面出线
	add_box(Vector3(pos.x, 0.028, pos.z - CONSOLE_D * 0.5 - 0.16), Vector3(0.10, 0.045, 0.32), Color(0.07, 0.07, 0.09))


# ---------------------------------------------------------------- 南侧入口（门禁龙门 + 门禁台 + 地垫）

func _build_entrance() -> void:
	# 龙门横梁
	add_box(Vector3(0.0, 2.50, 5.16), Vector3(3.72, 0.20, 0.32), C_STEEL)
	add_box(Vector3(0.0, 2.50, 4.985), Vector3(3.2, 0.07, 0.03), C_CYAN, 1.2)
	for sx in [-1.0, 1.0]:
		add_box(Vector3(sx * 1.86, 1.25, 5.16), Vector3(0.24, 2.50, 0.32), C_STEEL)
		add_box(Vector3(sx * 1.86, 0.40, 5.01), Vector3(0.30, 0.72, 0.03), C_YELLOW)
	add_label(Vector3(0.0, 2.78, 5.02), "入口 · 三号镜室", 32, Color(1.0, 0.90, 0.62), 0.0080)

	# 入口地垫 + 标线
	add_plane(Vector3(0.0, 0.012, 4.72), Vector2(2.6, 0.62), Color(0.15, 0.19, 0.25))
	add_plane(Vector3(0.0, 0.014, 4.72), Vector2(2.6, 0.07), C_YELLOW)

	# 门禁台（入口右侧，实心障碍）
	var dx := 3.05
	var dz := 4.42
	add_solid_box(Vector3(dx, 0.42, dz), Vector3(1.30, 0.84, 0.60), Color(0.22, 0.25, 0.31))
	add_box(Vector3(dx, 0.86, dz), Vector3(1.38, 0.07, 0.68), Color(0.33, 0.37, 0.43))
	add_box(Vector3(dx - 0.16, 0.86 + 0.05, dz + 0.16), Vector3(0.44, 0.035, 0.18), Color(0.14, 0.16, 0.20))
	add_box(Vector3(dx - 0.34, 1.17, dz - 0.02), Vector3(0.42, 0.34, 0.05), Color(0.08, 0.10, 0.13))
	add_box(Vector3(dx - 0.34, 1.17, dz + 0.012), Vector3(0.34, 0.26, 0.02), C_SCREEN_C, 1.2)
	add_box(Vector3(dx + 0.22, 1.12, dz - 0.02), Vector3(0.20, 0.40, 0.06), Color(0.10, 0.12, 0.16))
	add_box(Vector3(dx + 0.22, 1.26, dz + 0.015), Vector3(0.12, 0.07, 0.02), C_SCREEN_G, 1.5)
	add_box(Vector3(dx + 0.22, 1.12, dz + 0.015), Vector3(0.12, 0.07, 0.02), C_RED, 1.5)
	# 门禁台正面标识
	add_box(Vector3(dx, 0.52, dz + 0.305), Vector3(1.04, 0.44, 0.02), Color(0.10, 0.12, 0.16))
	add_label(Vector3(dx, 0.55, dz + 0.36), "门禁台", 32, Color(0.72, 0.90, 1.0), 0.0100)
	# 门禁台旁小凳
	add_box(Vector3(dx + 0.05, 0.40, dz - 0.55), Vector3(0.36, 0.07, 0.36), C_METAL)
	add_box(Vector3(dx + 0.05, 0.20, dz - 0.55), Vector3(0.07, 0.40, 0.07), C_METAL)
	add_box(Vector3(dx + 0.05, 0.04, dz - 0.55), Vector3(0.34, 0.05, 0.34), C_METAL)

	# 南墙外侧（相机可见面）装饰：警示带 + 墙裙
	for seg in [[-5.1, 6.4], [5.1, 6.4]]:
		add_box(Vector3(float(seg[1]) * 0.0 + float(seg[0]), 0.44, 5.325), Vector3(float(seg[1]) - 0.3, 0.10, 0.03), C_WALL_D)


# ---------------------------------------------------------------- 墙面小道具（监控 / 消防 / 导视）

func _build_wall_props() -> void:
	# 北墙右角监控摄像头
	var cam_body := add_box(Vector3(7.2, 3.02, -4.95), Vector3(0.26, 0.12, 0.16), Color(0.10, 0.11, 0.13))
	cam_body.rotation_degrees = Vector3(20.0, -35.0, 0.0)
	add_box(Vector3(7.2, 3.18, -4.98), Vector3(0.08, 0.26, 0.08), C_METAL)
	add_box(Vector3(7.2, 2.96, -4.88), Vector3(0.045, 0.04, 0.045), Color(1.0, 0.22, 0.16), 2.0)
	# 北墙左角监控
	var cam_body2 := add_box(Vector3(-7.2, 3.02, -4.95), Vector3(0.26, 0.12, 0.16), Color(0.10, 0.11, 0.13))
	cam_body2.rotation_degrees = Vector3(20.0, 35.0, 0.0)
	add_box(Vector3(-7.2, 3.18, -4.98), Vector3(0.08, 0.26, 0.08), C_METAL)
	add_box(Vector3(-7.2, 2.96, -4.88), Vector3(0.045, 0.04, 0.045), Color(1.0, 0.22, 0.16), 2.0)

	# 西墙消防箱
	add_box(Vector3(-ROOM_X + 0.04, 1.36, 4.0), Vector3(0.07, 0.86, 0.68), Color(0.54, 0.14, 0.12))
	add_box(Vector3(-ROOM_X + 0.08, 1.36, 4.0), Vector3(0.02, 0.66, 0.50), Color(0.70, 0.20, 0.16))
	add_box(Vector3(-ROOM_X + 0.10, 1.36, 4.0), Vector3(0.02, 0.16, 0.24), Color(0.86, 0.82, 0.6))
	# 东墙配电台
	add_box(Vector3(ROOM_X - 0.04, 1.34, 4.15), Vector3(0.07, 0.96, 0.82), Color(0.22, 0.25, 0.30))
	add_box(Vector3(ROOM_X - 0.08, 1.34, 4.15), Vector3(0.02, 0.76, 0.64), Color(0.28, 0.32, 0.38))
	add_box(Vector3(ROOM_X - 0.10, 1.58, 4.15), Vector3(0.02, 0.09, 0.18), C_SCREEN_G, 1.4)
	add_box(Vector3(ROOM_X - 0.10, 1.40, 4.26), Vector3(0.02, 0.09, 0.09), C_RED, 1.6)

	# 墙脚小型通风口（北墙两侧）
	for vx in [-4.6, 4.6]:
		add_box(Vector3(float(vx), 2.02, ROOM_N_Z + 0.06), Vector3(0.86, 0.40, 0.04), Color(0.11, 0.13, 0.16))
		for k in 3:
			add_box(Vector3(float(vx), 2.02 - 0.11 + float(k) * 0.11, ROOM_N_Z + 0.085), Vector3(0.72, 0.04, 0.02), C_METAL)
	# 导视屏（贴在南墙外侧 / 相机可见面，入口左侧）
	add_box(Vector3(-4.3, 0.62, 5.47), Vector3(1.05, 0.70, 0.05), Color(0.08, 0.10, 0.14))
	add_box(Vector3(-4.3, 0.72, 5.50), Vector3(0.86, 0.07, 0.02), C_SCREEN_C, 1.4)
	add_box(Vector3(-4.36, 0.58, 5.50), Vector3(0.72, 0.06, 0.02), C_SCREEN_G, 1.1)
	add_box(Vector3(-4.34, 0.46, 5.50), Vector3(0.68, 0.06, 0.02), C_SCREEN_O, 1.0)
	add_label(Vector3(-4.3, 1.32, 5.54), "三号镜室 · 同步实验", 30, Color(0.74, 0.92, 1.0), 0.0090)


# ---------------------------------------------------------------- 警报灯 / 警报点光

func _build_alarm() -> void:
	_alarm_mat = StandardMaterial3D.new()
	_alarm_mat.albedo_color = Color(0.40, 0.08, 0.08)
	_alarm_mat.emission_enabled = true
	_alarm_mat.emission = Color(1.0, 0.12, 0.08)
	_alarm_mat.emission_energy_multiplier = 0.15
	_alarm_mat.roughness = 0.5
	var lamp_specs := [
		[Vector3(-8.08, 3.42, -4.8), Vector3(0.16, 0.22, 0.42)],
		[Vector3(8.08, 3.42, -4.8), Vector3(0.16, 0.22, 0.42)],
		[Vector3(-8.08, 3.42, 4.7), Vector3(0.16, 0.22, 0.42)],
		[Vector3(8.08, 3.42, 4.7), Vector3(0.16, 0.22, 0.42)],
		[Vector3(0.0, 3.58, -5.08), Vector3(0.46, 0.20, 0.16)],
	]
	for i in lamp_specs.size():
		var lamp := MeshInstance3D.new()
		lamp.name = "AlarmLamp_%d" % i
		var bm := BoxMesh.new()
		bm.size = lamp_specs[i][1]
		lamp.mesh = bm
		lamp.material_override = _alarm_mat
		lamp.position = lamp_specs[i][0]
		add_child(lamp)

	_alarm_lights.clear()
	var lp := [Vector3(-6.2, 3.2, -2.6), Vector3(6.2, 3.2, -2.6), Vector3(-6.2, 3.2, 3.6), Vector3(6.2, 3.2, 3.6)]
	for i in lp.size():
		var l := add_omni(lp[i], Color(1.0, 0.20, 0.14), 0.0, 10.0)
		l.name = "AlarmLight_%d" % i
		l.visible = false
		_alarm_lights.append(l)


func _build_lights() -> void:
	for lp in [
		[Vector3(-5.8, 3.3, -1.6), Color(0.78, 0.86, 1.0), 0.95, 10.0],
		[Vector3(5.8, 3.3, -1.6), Color(0.78, 0.86, 1.0), 0.95, 10.0],
		[Vector3(-5.8, 3.2, 2.9), Color(0.80, 0.88, 1.0), 0.88, 9.5],
		[Vector3(5.8, 3.2, 2.9), Color(0.80, 0.88, 1.0), 0.88, 9.5],
		[Vector3(0.0, 3.35, 1.0), Color(0.84, 0.91, 1.0), 1.05, 11.0],
		[Vector3(0.0, 3.2, -3.7), Color(0.70, 0.88, 1.0), 0.95, 8.5],
	]:
		add_omni(lp[0], lp[1], float(lp[2]), float(lp[3]))
	# 同步位中心小冷光
	add_omni(Vector3(CENTER_MARK.x, 0.55, CENTER_MARK.z), Color(0.48, 0.82, 1.0), 0.32, 3.4)


# ---------------------------------------------------------------- 运行期：3 名科学家 NPC

func _setup_runtime() -> void:
	if not npcs.is_empty():
		return
	add_npc("zhong_huaiyuan", "钟怀远", "zhong_huaiyuan", Vector3(-2.1, 0.0, -2.25), 0.0, 2.0, "对话")
	add_npc("gao_yuan", "高远", "gao_yuan", Vector3(0.0, 0.0, -2.35), 0.0, 2.0, "对话")
	add_npc("fang_lan", "方岚", "fang_lan", Vector3(2.1, 0.0, -2.25), 0.0, 2.0, "对话")


## 烘焙场景加载后：重新绑定镜面/警报灯材质与警报点光 + NPC
func bind_baked() -> void:
	super.bind_baked()
	_alarm_on = false
	_mirror_boost = 0.0
	_t = 0.0
	_mirror_mat = null
	_alarm_mat = null
	_alarm_lights.clear()
	var ms := get_node_or_null("MirrorSurface") as MeshInstance3D
	if ms != null:
		_mirror_mat = ms.material_override as StandardMaterial3D
	var al := get_node_or_null("AlarmLamp_0") as MeshInstance3D
	if al != null:
		_alarm_mat = al.material_override as StandardMaterial3D
		# 警报材质可能被上一实例（序章事故）留在高亮状态：加载时强制复位
		_alarm_mat.emission_energy_multiplier = 0.15
	for c in get_children():
		if c is OmniLight3D and str(c.name).begins_with("AlarmLight_"):
			var ol := c as OmniLight3D
			ol.visible = false
			ol.light_energy = 0.0
			_alarm_lights.append(ol)
	_setup_runtime()


func set_alarm(on: bool) -> void:
	_alarm_on = on
	if not on:
		if _alarm_mat != null:
			_alarm_mat.emission_energy_multiplier = 0.15
		for l in _alarm_lights:
			if l != null and is_instance_valid(l):
				l.visible = false
				l.light_energy = 0.0
	else:
		for l in _alarm_lights:
			if l != null and is_instance_valid(l):
				l.visible = true


func boost_mirror(v: float) -> void:
	_mirror_boost = v


func _process(delta: float) -> void:
	_t += delta
	var base := 0.55 + 0.12 * sin(_t * 1.8) + _mirror_boost
	if _alarm_on:
		base += 0.6 + 0.4 * absf(sin(_t * 6.0))
	if _mirror_mat != null:
		_mirror_mat.emission_energy_multiplier = base
	if _alarm_on:
		var blink := absf(sin(_t * 9.0))
		if _alarm_mat != null:
			_alarm_mat.emission_energy_multiplier = 0.4 + 2.8 * blink
		for l in _alarm_lights:
			if l != null and is_instance_valid(l):
				l.light_energy = 0.45 + 1.30 * blink
