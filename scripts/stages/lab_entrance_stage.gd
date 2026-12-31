class_name LabEntranceStage
extends StageBase
## 序章 · 七年前镜界研究所 场景 1：T 形通道 / 电梯厅（黑衣人撞人过场）
##
## 布局（参考作者手绘 `人手工画的示意素材/研究所7年前/第一个场景.png`；v1.15 按作者要求整体向左（逆时针）旋转 90°）：
##  - 纵向主走廊（南北向）：画面下方（南端）= 起点，向上走（北）到实验区气密门（EXIT_POINT，画面上方）
##  - 路口向右（东）分叉的电梯厅：分支北侧 3 部电梯（电梯1/2/3），分支东端一扇密封门；路口左侧（西）短通道 + 「设备间」门
##  - 路口附近 BUMP_POINT：黑衣人从电梯侧快步走来撞到玩家 → 对白后经西侧小门快步离开
##  - 实现：所有静态几何用旧横向布局的本地坐标搭建在 GeoRoot 下，GeoRoot 绕 Y +90°（世界 (x,z) = 本地 (z,-x)）；
##    外部接口（SPAWN_POINT / EXIT_POINT / BUMP_POINT / BUMP_RECT / obstacles / walk_bounds）全部为世界坐标。
## 视觉参考《生化危机1》电影地下实验室 The Hive 气质（冷白/蓝灰墙板 + 金属压条 + 红色警示带 + 应急灯 +
## 管线/通风口/监控摄像头 + 地面导向线/区域编号 + 气密门 + 电梯），全部为原创机构名（镜界研究所 / 镜环集团 / 镜界计划）。
##
## 接口（main.gd 依赖，勿改签名）：
##  const EXIT_POINT / EXIT_RADIUS / BUMP_POINT / BUMP_RADIUS / BUMP_RECT
##  var bump_done / var man_in_black
##  func bump_walk_in(target_pos) / func bump_walk_away(from_target)   # target_pos 为世界坐标

const EXIT_POINT := Vector3(0.0, 0.0, -10.1)      # 北端（画面上方）实验区气密门内侧
const EXIT_RADIUS := 1.45          # ≥ 走廊角落到出口点距离 1.38：贴墙走也能触发
const BUMP_POINT := Vector3(0.35, 0.0, 0.0)       # 路口（世界坐标，视觉圆环中心）
const BUMP_RADIUS := 1.35
const BUMP_RECT := Rect2(-1.65, -1.55, 3.3, 3.1)  # 路口整幅触发区（世界坐标；覆盖走廊全宽 + 分支口，贴墙也绕不过）
const SPAWN_POINT := Vector3(0.0, 0.0, 8.6)       # 南端（画面下方）起点
const SPAWN_YAW := 180.0                          # 面向北（画面上方）
const WALK_BOUNDS := Rect2(-3.2, -11.0, 10.6, 22.0)
# 碰撞（世界坐标，对应 GeoRoot 旋转后的 T 形）：主走廊 x∈[-1.51,1.51] 贯通南北；东分支 z∈[-1.34,1.51]、x∈[1.51,7.4]
const WORLD_OBSTACLES := [
	Rect2(-3.2, 1.51, 1.69, 9.49),     # 主走廊西侧（南段）
	Rect2(-3.2, -11.0, 1.69, 9.49),    # 主走廊西侧（北段）
	Rect2(1.51, 1.51, 5.89, 9.49),     # 东分支南侧
	Rect2(1.51, -11.0, 5.89, 9.66),    # 东分支北侧（电梯门框在 z≈-1.34，贴齐不穿模）
]
# GeoRoot 绕 Y +90°（向左/逆时针旋转 90°）：旧横向布局本地 (x,z) → 世界 (z,-x)
const GEO_ROT := PI * 0.5
const BUMP_LOCAL := Vector3(0.0, 0.0, 0.35)       # 路口地贴中心（GeoRoot 本地坐标）
const MAN_START_POS := Vector3(0.45, 0.0, 3.9)    # GeoRoot 本地坐标（旧布局电梯厅东侧、电梯 1/2 之间）
const MAN_MODEL := "res://assets/models/characters/man_in_black.glb"

const FLOOR_Y := 0.0
const WALL_H := 2.8
const CUT_H := 1.05
const WALL_T := 0.3
const CORRIDOR_HALF := 1.5      # 横向走廊净宽 3.0m
const CORRIDOR_X0 := -11.0
const CORRIDOR_X1 := 11.0
const BRANCH_NORTH_Z := -3.2    # 北端小门内墙面
const BRANCH_SOUTH_Z := 7.4     # 南端密封门内墙面
const ELEV_Z := [2.65, 4.45, 6.25]

# ---- 调色板（冷白 / 蓝灰 / 金属 / 红黄警示）
const C_FLOOR := Color(0.21, 0.24, 0.28)
const C_FLOOR_BRANCH := Color(0.19, 0.22, 0.26)
const C_FLOOR_LINE := Color(0.33, 0.37, 0.42)
const C_FLOOR_GUIDE := Color(0.52, 0.68, 0.82)
const C_WALL := Color(0.30, 0.33, 0.38)
const C_WALL_PANEL := Color(0.25, 0.28, 0.33)
const C_WALL_DARK := Color(0.16, 0.18, 0.22)
const C_CAP := Color(0.10, 0.11, 0.14)
const C_STEEL := Color(0.55, 0.58, 0.63)
const C_METAL := Color(0.40, 0.43, 0.48)
const C_PIPE := Color(0.36, 0.39, 0.44)
const C_PIPE_RED := Color(0.48, 0.20, 0.18)
const C_RED := Color(0.72, 0.12, 0.10)
const C_RED_DIM := Color(0.52, 0.14, 0.12)
const C_YELLOW := Color(0.84, 0.68, 0.18)
const C_DOOR := Color(0.27, 0.31, 0.37)
const C_DOOR_IN := Color(0.33, 0.38, 0.45)
const C_ELEV_FRAME := Color(0.33, 0.36, 0.41)
const C_ELEV_DARK := Color(0.10, 0.11, 0.13)
const C_ELEV_DOOR := Color(0.50, 0.53, 0.58)
const C_SCREEN := Color(0.25, 0.86, 0.76)
const C_CYAN := Color(0.42, 0.80, 0.92)

var bump_done := false
var man_in_black: CharacterRig = null
var _blink_mat: StandardMaterial3D
var _t := 0.0
var _man_busy := false
var _geo_root: Node3D = null   # 旋转容器：静态几何/灯光/黑衣人都在旧横向本地坐标下挂在这里（绕 Y +90°）


func _ready() -> void:
	if baked:
		bind_baked()
		return
	player_model = "res://assets/models/characters/xu_wen.glb"
	bgm = "bgm_rift.ogg"
	spawn_point = SPAWN_POINT
	spawn_yaw = SPAWN_YAW
	walk_bounds = WALK_BOUNDS
	# 纵向走廊机位：镜头略抬高并往前（北）看，主角在画面下半部、前方路口与电梯厅进入同一屏
	cam_offset = Vector3(0.0, 14.6, 7.8)
	cam_look_offset = Vector3(0.0, 0.7, -2.6)
	bump_done = false
	_man_busy = false
	_t = 0.0
	obstacles.clear()
	_build()

	if not bake_skip_runtime:
		_setup_runtime()


func _ensure_geo_root() -> void:
	if _geo_root != null and is_instance_valid(_geo_root):
		return
	_geo_root = Node3D.new()
	_geo_root.name = "GeoRoot"
	_geo_root.rotation.y = GEO_ROT
	add_child(_geo_root)


# ---------------------------------------------------------------- 搭建辅助（全部挂到旋转后的 GeoRoot 下，使用旧横向本地坐标）

func add_box(pos: Vector3, size: Vector3, color: Color, emission := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = make_mat(color, emission)
	mi.position = pos
	_geo_root.add_child(mi)
	return mi


func add_plane(pos: Vector3, size: Vector2, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = make_mat(color)
	mi.position = pos
	_geo_root.add_child(mi)
	return mi


func add_label(pos: Vector3, text: String, font_size := 64, color := Color(1, 1, 1), pixel_size := 0.012, billboard := true) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = font()
	l.font_size = font_size
	l.pixel_size = pixel_size
	l.modulate = color
	l.outline_size = 14
	l.outline_modulate = Color(0, 0, 0, 0.9)
	if billboard:
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = pos
	_geo_root.add_child(l)
	return l


func add_omni(pos: Vector3, color: Color, energy := 1.2, light_range := 9.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	_geo_root.add_child(l)
	return l


## 世界坐标 → GeoRoot 本地 XZ（世界 (x,z) = 本地 (z,-x) ⇒ 本地 (x,z) = (-世界z, 世界x)）
func _world_to_local_xz(p: Vector3) -> Vector3:
	return Vector3(-p.z, 0.0, p.x)


func _build() -> void:
	add_env(Color(0.025, 0.035, 0.06), Color(0.52, 0.60, 0.74), 0.56, true, Color(0.04, 0.06, 0.10), 0.016)
	_ensure_geo_root()

	# ---- 碰撞（世界坐标）：T 形可行走区域之外的四角封死；内部坐标见 WORLD_OBSTACLES 注释 ----
	obstacles.clear()
	for r in WORLD_OBSTACLES:
		obstacles.append(r)

	_build_surroundings()
	_build_floors()
	_build_walls()
	_build_doors()
	_build_elevators()
	_build_props()
	_build_lamps()
	_build_lights()


# ---------------------------------------------------------------- 场景外延（纯视觉，不参与碰撞/可行走范围）
# 让跟随机位走到地图端头时镜头边缘落在建筑/地面上，而不是大片纯黑背景。

func _build_surroundings() -> void:
	# 远景暗色地面
	add_plane(Vector3(0.0, -0.03, 2.5), Vector2(62.0, 36.0), Color(0.06, 0.075, 0.10))
	# 远景上层建筑背景（在 2.8m 北墙之后的设施墙体，填住镜头最上方空隙；不挡可行走区）
	add_box(Vector3(0.0, 2.8, -4.6), Vector3(52.0, 5.6, 2.2), Color(0.085, 0.10, 0.135))
	add_box(Vector3(0.0, 5.66, -4.6), Vector3(52.4, 0.16, 2.4), Color(0.05, 0.06, 0.08))
	for ri in 9:
		add_box(Vector3(-16.0 + float(ri) * 4.0, 2.9, -3.48), Vector3(0.30, 5.2, 0.12), Color(0.12, 0.14, 0.18))
	for wi in 5:
		add_box(Vector3(-12.0 + float(wi) * 6.0, 4.35, -3.46), Vector3(1.6, 0.55, 0.06), Color(0.18, 0.32, 0.42), 0.35)
	# 主走廊南侧设备夹层（走廊南墙外，纯背景管线/机柜）
	for sx in [-1.0, 1.0]:
		var cx: float = float(sx) * 10.4
		add_plane(Vector3(cx, -0.012, 4.9), Vector2(16.2, 6.4), Color(0.08, 0.095, 0.125))
		for i in 3:
			var px: float = cx - 5.4 + float(i) * 5.4
			add_box(Vector3(px, 0.16, 3.15), Vector3(3.4, 0.32, 0.42), C_METAL)
			add_box(Vector3(px - 0.8, 0.22, 3.15), Vector3(0.5, 0.44, 0.5), C_WALL_DARK)
			add_box(Vector3(px + 0.9, 0.13, 4.3), Vector3(2.2, 0.26, 0.34), C_PIPE)
			add_box(Vector3(px + 0.2, 0.10, 5.45), Vector3(2.8, 0.20, 0.30), C_PIPE_RED)
	# 西端延伸：B3 设备通道前厅（x -19..-11.2，全高北墙 + 剖切南墙 + 西端卷帘闸门）
	add_plane(Vector3(-15.1, -0.012, 0.0), Vector2(7.8, 3.7), Color(0.16, 0.185, 0.22))
	add_box(Vector3(-15.1, 1.4, -1.68), Vector3(7.8, 2.8, 0.32), C_WALL_DARK)
	add_box(Vector3(-15.1, 0.525, 1.68), Vector3(7.8, 1.05, 0.32), C_WALL)
	add_box(Vector3(-15.1, 1.10, 1.68), Vector3(7.8, 0.06, 0.40), C_CAP)
	add_box(Vector3(-19.0, 1.4, 0.0), Vector3(0.32, 2.8, 3.68), C_WALL_DARK)
	add_box(Vector3(-18.8, 1.08, 0.0), Vector3(0.08, 2.16, 2.2), C_DOOR)
	for gy in 5:
		add_box(Vector3(-18.74, 0.32 + float(gy) * 0.38, 0.0), Vector3(0.03, 0.05, 2.0), C_ELEV_DARK)
	add_box(Vector3(-18.72, 0.12, 0.0), Vector3(0.04, 0.16, 2.2), C_YELLOW)
	add_box(Vector3(-18.70, 2.32, 0.0), Vector3(0.05, 0.16, 1.6), Color(0.85, 0.72, 0.30), 0.8)
	add_label(Vector3(-17.5, 2.60, 0.0), "B3 · 设备通道", 34, Color(0.72, 0.86, 1.0), 0.0075)
	add_box(Vector3(-14.6, 2.35, -1.44), Vector3(5.6, 0.14, 0.14), C_PIPE)
	add_box(Vector3(-14.6, 2.56, -1.44), Vector3(5.6, 0.10, 0.10), C_PIPE_RED)
	for bx in [-16.6, -12.8]:
		add_box(Vector3(float(bx), 1.15, -1.47), Vector3(0.9, 1.0, 0.12), C_WALL_PANEL)
		add_box(Vector3(float(bx), 1.30, -1.40), Vector3(0.54, 0.22, 0.03), Color(0.08, 0.10, 0.13))
		add_box(Vector3(float(bx) - 0.14, 1.32, -1.38), Vector3(0.1, 0.08, 0.02), C_SCREEN, 1.3)
		add_box(Vector3(float(bx) + 0.14, 1.32, -1.38), Vector3(0.1, 0.08, 0.02), Color(1.0, 0.62, 0.28), 1.2)
	# 东端延伸：实验区前厅（x 11.2..19）
	add_plane(Vector3(15.1, -0.012, 0.0), Vector2(7.8, 3.7), Color(0.16, 0.185, 0.22))
	add_box(Vector3(15.1, 1.4, -1.68), Vector3(7.8, 2.8, 0.32), C_WALL_DARK)
	add_box(Vector3(15.1, 0.525, 1.68), Vector3(7.8, 1.05, 0.32), C_WALL)
	add_box(Vector3(15.1, 1.10, 1.68), Vector3(7.8, 0.06, 0.40), C_CAP)
	add_box(Vector3(19.0, 1.4, 0.0), Vector3(0.32, 2.8, 3.68), C_WALL_DARK)
	add_box(Vector3(18.8, 1.08, 0.0), Vector3(0.08, 2.16, 1.7), C_DOOR)
	for gy in 4:
		add_box(Vector3(18.74, 0.36 + float(gy) * 0.44, 0.0), Vector3(0.03, 0.05, 1.5), C_ELEV_DARK)
	add_box(Vector3(18.72, 2.38, 0.0), Vector3(0.05, 0.16, 1.8), Color(0.85, 0.72, 0.30), 0.8)
	add_label(Vector3(17.4, 2.62, 0.0), "B3 · 实验区前厅", 34, Color(0.72, 0.86, 1.0), 0.0075)
	add_box(Vector3(14.5, 2.35, -1.44), Vector3(5.4, 0.14, 0.14), C_PIPE)
	add_box(Vector3(14.5, 2.56, -1.44), Vector3(5.4, 0.10, 0.10), C_PIPE)
	for bx in [12.9, 16.6]:
		add_box(Vector3(float(bx), 1.15, -1.47), Vector3(0.9, 1.0, 0.12), C_WALL_PANEL)
		add_box(Vector3(float(bx), 1.30, -1.40), Vector3(0.54, 0.22, 0.03), Color(0.08, 0.10, 0.13))
		add_box(Vector3(float(bx) - 0.14, 1.32, -1.38), Vector3(0.1, 0.08, 0.02), C_SCREEN, 1.3)
		add_box(Vector3(float(bx) + 0.14, 1.32, -1.38), Vector3(0.1, 0.08, 0.02), C_SCREEN, 1.3)
	# 南分支延伸：电梯厅南侧「B3-02 · 设备机房」（z 7.5..12.6）
	add_plane(Vector3(0.0, -0.012, 10.0), Vector2(7.4, 5.2), Color(0.115, 0.135, 0.165))
	for sx in [-1.0, 1.0]:
		add_box(Vector3(float(sx) * 3.55, 1.1, 10.0), Vector3(0.32, 2.2, 5.2), C_WALL_DARK)
	add_box(Vector3(0.0, 0.525, 12.58), Vector3(7.4, 1.05, 0.32), C_WALL)
	add_box(Vector3(0.0, 1.10, 12.58), Vector3(7.4, 0.06, 0.40), C_CAP)
	add_box(Vector3(0.0, 0.52, 12.38), Vector3(1.9, 1.04, 0.10), C_DOOR)
	add_box(Vector3(0.0, 0.52, 12.32), Vector3(1.6, 0.84, 0.04), C_DOOR_IN)
	add_box(Vector3(0.0, 1.32, 12.36), Vector3(2.3, 0.16, 0.10), Color(0.85, 0.72, 0.30), 0.6)
	add_label(Vector3(0.0, 1.72, 12.2), "B3-02 · 设备机房", 32, Color(0.72, 0.86, 1.0), 0.0072)
	for i in 3:
		add_box(Vector3(-2.4 + float(i) * 0.85, 0.32, 9.1), Vector3(0.68, 0.64, 0.68), C_WALL_PANEL)
	add_box(Vector3(2.25, 0.26, 10.5), Vector3(1.5, 0.52, 0.5), C_METAL)
	add_box(Vector3(2.25, 0.56, 10.5), Vector3(1.0, 0.08, 0.3), C_PIPE_RED)
	add_box(Vector3(-2.9, 0.12, 10.9), Vector3(1.9, 0.24, 0.30), C_PIPE)
	add_box(Vector3(2.9, 0.12, 8.6), Vector3(1.9, 0.24, 0.30), C_PIPE)


# ---------------------------------------------------------------- 地面

func _build_floors() -> void:
	# 沙盘底座（略低于地板，T 形轮廓）
	add_box(Vector3(0.0, -0.085, 0.0), Vector3(23.4, 0.15, 4.4), Color(0.07, 0.08, 0.10))
	add_box(Vector3(0.0, -0.085, 2.1), Vector3(4.6, 0.15, 12.2), Color(0.07, 0.08, 0.10))
	# 横向主走廊地面
	add_plane(Vector3(0.0, FLOOR_Y, 0.0), Vector2(22.6, 3.6), C_FLOOR)
	# 南北分支地面（略高 0.002 防共面）
	add_plane(Vector3(0.0, FLOOR_Y + 0.002, (BRANCH_NORTH_Z + BRANCH_SOUTH_Z) * 0.5),
		Vector2(3.6, BRANCH_SOUTH_Z - BRANCH_NORTH_Z + 0.4), C_FLOOR_BRANCH)

	# 地砖分缝（横向走廊：竖向缝 + 纵向中缝；分支：横向缝）
	for i in 9:
		var x := -8.8 + float(i) * 2.2
		if absf(x) < 1.7:
			continue
		add_plane(Vector3(x, 0.006, 0.0), Vector2(0.035, 3.0), C_FLOOR_LINE)
	for i in 4:
		var z := -2.9 + float(i) * 2.4
		add_plane(Vector3(0.0, 0.007, z), Vector2(3.0, 0.035), C_FLOOR_LINE)

	# 墙边黄色警示线（成品字形包住可行走区域）
	for seg in [
		[Vector3(-6.45, 0.008, 1.34), Vector2(9.9, 0.08)],   # 南墙内沿西段
		[Vector3(6.45, 0.008, 1.34), Vector2(9.9, 0.08)],    # 南墙内沿东段
		[Vector3(-6.45, 0.008, -1.34), Vector2(9.9, 0.08)],  # 北墙内沿西段
		[Vector3(6.45, 0.008, -1.34), Vector2(9.9, 0.08)],   # 北墙内沿东段
		[Vector3(-1.36, 0.008, 4.45), Vector2(0.08, 5.9)],   # 分支西侧
		[Vector3(1.34, 0.008, 4.45), Vector2(0.08, 5.9)],    # 分支东侧
		[Vector3(-1.36, 0.008, -2.35), Vector2(0.08, 1.7)],  # 北端西侧
		[Vector3(1.36, 0.008, -2.35), Vector2(0.08, 1.7)],   # 北端东侧
	]:
		add_plane(seg[0], seg[1], C_YELLOW)

	# 中央导向虚线（向东 → 实验区）
	for x in [-7.9, -5.5, -3.1, 3.8, 6.2, 8.6]:
		add_plane(Vector3(x, 0.009, 0.0), Vector2(0.9, 0.09), C_FLOOR_GUIDE)
		# 箭头尖（两个斜向短条）
		for sgn in [-1.0, 1.0]:
			var tip := add_plane(Vector3(x + 0.55, 0.009, sgn * 0.10), Vector2(0.34, 0.07), C_FLOOR_GUIDE)
			tip.rotation_degrees = Vector3(0.0, sgn * 38.0, 0.0)

	# 地板标识（平铺）
	_floor_label(Vector3(-5.2, 0.02, 0.62), "B3 · 外围通道", 42, Color(0.62, 0.78, 0.92, 0.78), 0.0075)
	_floor_label(Vector3(6.4, 0.02, 0.62), "B3 · 实验区 ↑", 42, Color(0.62, 0.78, 0.92, 0.78), 0.0075)
	_floor_label(Vector3(0.0, 0.02, 2.25), "电梯厅  B3-01", 38, Color(0.62, 0.78, 0.92, 0.72), 0.0070)

	# 起点地垫（西端）与出口气密门地垫（东端）
	add_plane(Vector3(-10.45, 0.011, 0.0), Vector2(0.7, 1.9), Color(0.16, 0.20, 0.26))
	add_plane(Vector3(-10.45, 0.013, 0.15), Vector2(0.08, 1.5), C_YELLOW)
	add_plane(Vector3(10.42, 0.011, 0.0), Vector2(0.85, 2.2), Color(0.76, 0.62, 0.20))
	add_plane(Vector3(10.42, 0.013, 0.0), Vector2(0.42, 1.7), Color(0.14, 0.15, 0.18))

	# 路口撞人点地贴（淡淡的圆形感应区，不写「撞人」）
	var ring := _flat_ring(Vector3(BUMP_LOCAL.x, 0.014, BUMP_LOCAL.z), 0.85, 0.12, Color(0.34, 0.46, 0.58))
	ring.name = "JunctionRing"


## 平铺在地面的环形标线（由 14 段弧条拼成；GeoRoot 本地坐标）
func _flat_ring(center: Vector3, radius: float, width: float, color: Color) -> Node3D:
	var root := Node3D.new()
	root.position = center
	_geo_root.add_child(root)
	var n := 14
	for i in n:
		var ang := float(i) / float(n) * TAU
		var seg := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(width, 0.012, radius * 0.46)
		seg.mesh = bm
		seg.material_override = make_mat(color)
		var r := radius - width * 0.5
		seg.position = Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		seg.rotation.y = -ang
		root.add_child(seg)
	return root


func _floor_label(pos: Vector3, text: String, font_size := 40, color := Color(0.8, 0.86, 0.94), pixel_size := 0.007, no_depth := true) -> Label3D:
	var l := add_label(pos, text, font_size, color, pixel_size, false)
	# GeoRoot 已绕 Y +90°：本地先绕 Y -90° 抵消，让平铺地贴在世界里仍横向左→右可读（平躺 Rx(-90)）
	l.rotation_degrees = Vector3(-90.0, -90.0, 0.0)
	l.no_depth_test = no_depth
	l.outline_size = 8
	l.outline_modulate = Color(0.02, 0.03, 0.05, 0.7)
	return l


# ---------------------------------------------------------------- 墙体

func _build_walls() -> void:
	# 北墙（横向走廊，全高 2.8m；路口 x∈[-1.5,1.5] 断开接北分支）
	_wall_x(-1.65, CORRIDOR_X0 - WALL_T, -CORRIDOR_HALF, WALL_H, C_WALL)
	_wall_x(-1.65, CORRIDOR_HALF, CORRIDOR_X1 + WALL_T, WALL_H, C_WALL)
	_north_finish(CORRIDOR_X0 - WALL_T, -CORRIDOR_HALF)
	_north_finish(CORRIDOR_HALF, CORRIDOR_X1 + WALL_T)
	# 北墙压顶
	_cap_x(-1.65, CORRIDOR_X0 - WALL_T, -CORRIDOR_HALF)
	_cap_x(-1.65, CORRIDOR_HALF, CORRIDOR_X1 + WALL_T)

	# 南墙（镜头同侧，剖切矮墙 1.05m + 压顶；路口断开接南分支）
	_wall_x(1.65, CORRIDOR_X0 - WALL_T, -CORRIDOR_HALF, CUT_H, C_WALL)
	_wall_x(1.65, CORRIDOR_HALF, CORRIDOR_X1 + WALL_T, CUT_H, C_WALL)
	_cap_x(1.65, CORRIDOR_X0 - WALL_T, -CORRIDOR_HALF, CUT_H)
	_cap_x(1.65, CORRIDOR_HALF, CORRIDOR_X1 + WALL_T, CUT_H)
	# 南墙外侧红色警示带（相机可见的一面）
	for seg in [[-6.4, 9.9], [6.4, 9.9]]:
		add_box(Vector3(float(seg[0]), 0.72, 1.815), Vector3(float(seg[1]), 0.10, 0.03), C_RED_DIM)
		add_box(Vector3(float(seg[0]), 0.14, 1.815), Vector3(float(seg[1]), 0.16, 0.03), C_WALL_DARK)

	# 分支西墙（全高 2.8m，从走廊南墙一直延伸到南端）
	_wall_z(-1.65, CORRIDOR_HALF, BRANCH_SOUTH_Z + WALL_T, WALL_H, C_WALL)
	_cap_z(-1.65, CORRIDOR_HALF, BRANCH_SOUTH_Z + WALL_T)
	_branch_west_finish()
	# 分支东墙（全高，电梯装在它的西面）
	_wall_z(1.65, CORRIDOR_HALF, BRANCH_SOUTH_Z + WALL_T, WALL_H, C_WALL)
	_cap_z(1.65, CORRIDOR_HALF, BRANCH_SOUTH_Z + WALL_T)

	# 北端短分支：左右墙 + 北端墙（全高）
	_wall_z(-1.65, BRANCH_NORTH_Z - WALL_T, -CORRIDOR_HALF, WALL_H, C_WALL)
	_wall_z(1.65, BRANCH_NORTH_Z - WALL_T, -CORRIDOR_HALF, WALL_H, C_WALL)
	_cap_z(-1.65, BRANCH_NORTH_Z - WALL_T, -CORRIDOR_HALF)
	_cap_z(1.65, BRANCH_NORTH_Z - WALL_T, -CORRIDOR_HALF)
	_wall_x(BRANCH_NORTH_Z - WALL_T * 0.5, -CORRIDOR_HALF - WALL_T, CORRIDOR_HALF + WALL_T, WALL_H, C_WALL)
	_cap_x(BRANCH_NORTH_Z - WALL_T * 0.5, -CORRIDOR_HALF - WALL_T, CORRIDOR_HALF + WALL_T)
	_north_finish_z()

	# 南端墙（镜头同侧，剖切 1.05m + 压顶 + 密封门标记）
	_wall_x(BRANCH_SOUTH_Z + WALL_T * 0.5, -CORRIDOR_HALF - WALL_T, CORRIDOR_HALF + WALL_T, CUT_H, C_WALL)
	_cap_x(BRANCH_SOUTH_Z + WALL_T * 0.5, -CORRIDOR_HALF - WALL_T, CORRIDOR_HALF + WALL_T, CUT_H)
	# 南端密封门（低剖切表示，门板只做 1.05m 可见高）
	add_box(Vector3(0.0, 0.50, BRANCH_SOUTH_Z - 0.03), Vector3(1.72, 0.92, 0.06), C_DOOR)
	add_box(Vector3(0.0, 0.50, BRANCH_SOUTH_Z - 0.07), Vector3(1.52, 0.76, 0.04), C_DOOR_IN)
	add_box(Vector3(0.0, 0.50, BRANCH_SOUTH_Z - 0.10), Vector3(0.04, 0.76, 0.03), C_ELEV_DARK)
	for sy in [0.18, 0.82]:
		add_box(Vector3(0.0, sy, BRANCH_SOUTH_Z - 0.10), Vector3(1.52, 0.10, 0.03), C_YELLOW)
	add_box(Vector3(-0.94, 0.62, BRANCH_SOUTH_Z - 0.06), Vector3(0.14, 1.24, 0.14), C_STEEL)
	add_box(Vector3(0.94, 0.62, BRANCH_SOUTH_Z - 0.06), Vector3(0.14, 1.24, 0.14), C_STEEL)
	add_label(Vector3(0.0, 1.58, BRANCH_SOUTH_Z - 0.1), "气密门 · 封锁区", 30, Color(0.92, 0.82, 0.55), 0.0075)

	# 西端墙（起点，全高）
	_wall_z(CORRIDOR_X0 - WALL_T * 0.5, -CORRIDOR_HALF - WALL_T, CORRIDOR_HALF + WALL_T, WALL_H, C_WALL)
	_cap_z(CORRIDOR_X0 - WALL_T * 0.5, -CORRIDOR_HALF - WALL_T, CORRIDOR_HALF + WALL_T)
	_west_end_finish()
	# 东端墙（出口，全高）
	_wall_z(CORRIDOR_X1 + WALL_T * 0.5, -CORRIDOR_HALF - WALL_T, CORRIDOR_HALF + WALL_T, WALL_H, C_WALL)
	_cap_z(CORRIDOR_X1 + WALL_T * 0.5, -CORRIDOR_HALF - WALL_T, CORRIDOR_HALF + WALL_T)


func _wall_x(z: float, x0: float, x1: float, height: float, color: Color) -> void:
	if x1 - x0 < 0.05:
		return
	add_box(Vector3((x0 + x1) * 0.5, height * 0.5, z), Vector3(x1 - x0, height, WALL_T), color)


func _wall_z(x: float, z0: float, z1: float, height: float, color: Color) -> void:
	if z1 - z0 < 0.05:
		return
	add_box(Vector3(x, height * 0.5, (z0 + z1) * 0.5), Vector3(WALL_T, height, z1 - z0), color)


func _cap_x(z: float, x0: float, x1: float, base_h := WALL_H) -> void:
	if x1 - x0 < 0.05:
		return
	add_box(Vector3((x0 + x1) * 0.5, base_h + 0.03, z), Vector3(x1 - x0, 0.06, WALL_T + 0.08), C_CAP)


func _cap_z(x: float, z0: float, z1: float) -> void:
	if z1 - z0 < 0.05:
		return
	add_box(Vector3(x, WALL_H + 0.03, (z0 + z1) * 0.5), Vector3(WALL_T + 0.08, 0.06, z1 - z0), C_CAP)


## 北墙走廊内侧装饰（墙裙 / 红色警示带 / 金属压条 / 面板分缝 / 顶部管线）
func _north_finish(x0: float, x1: float) -> void:
	if x1 - x0 < 0.2:
		return
	var xc := (x0 + x1) * 0.5
	var w := x1 - x0
	add_box(Vector3(xc, 0.45, -1.488), Vector3(w, 0.9, 0.026), C_WALL_DARK)
	add_box(Vector3(xc, 0.95, -1.482), Vector3(w, 0.09, 0.038), C_RED_DIM)
	add_box(Vector3(xc, 1.01, -1.478), Vector3(w, 0.04, 0.046), C_STEEL)
	add_box(Vector3(xc, 1.55, -1.486), Vector3(w, 0.03, 0.028), C_WALL_PANEL)
	# 面板竖缝
	var x := x0 + 2.2
	while x < x1 - 0.4:
		add_box(Vector3(x, 1.9, -1.482), Vector3(0.055, 1.72, 0.036), C_WALL_PANEL)
		x += 2.2
	# 顶部管线（贴墙，不悬空）
	add_box(Vector3(xc, 2.50, -1.445), Vector3(w, 0.11, 0.11), C_PIPE)
	add_box(Vector3(xc, 2.35, -1.452), Vector3(w, 0.08, 0.096), C_PIPE_RED)


func _north_finish_z() -> void:
	# 北端短分支的端墙内侧（面向南，正对相机）：墙裙 + 警示带 + 管线
	var zf := BRANCH_NORTH_Z + 0.015
	var xc := 0.0
	var w := (CORRIDOR_HALF + WALL_T) * 2.0
	add_box(Vector3(xc, 0.45, zf), Vector3(w, 0.9, 0.03), C_WALL_DARK)
	add_box(Vector3(xc, 0.95, zf + 0.006), Vector3(w, 0.09, 0.04), C_RED_DIM)
	add_box(Vector3(xc, 1.01, zf + 0.010), Vector3(w, 0.04, 0.05), C_STEEL)
	add_box(Vector3(xc, 2.50, zf + 0.06), Vector3(w, 0.11, 0.11), C_PIPE)
	add_box(Vector3(xc, 2.35, zf + 0.049), Vector3(w, 0.08, 0.096), C_PIPE_RED)


## 分支西墙内侧装饰（面向东；包含面板分缝 + 一条管线）
func _branch_west_finish() -> void:
	var xf := -1.488
	add_box(Vector3(xf, 0.45, 4.45), Vector3(0.026, 0.9, 5.9), C_WALL_DARK)
	add_box(Vector3(xf + 0.006, 0.95, 4.45), Vector3(0.038, 0.09, 5.9), C_RED_DIM)
	add_box(Vector3(xf + 0.010, 1.01, 4.45), Vector3(0.046, 0.04, 5.9), C_STEEL)
	for z in [2.4, 4.45, 6.5]:
		add_box(Vector3(xf + 0.006, 1.9, z), Vector3(0.036, 1.72, 0.055), C_WALL_PANEL)
	add_box(Vector3(xf + 0.055, 2.50, 4.45), Vector3(0.11, 0.11, 5.9), C_PIPE)
	add_box(Vector3(xf + 0.048, 2.35, 4.45), Vector3(0.096, 0.08, 5.9), C_PIPE_RED)


## 西端墙内侧（面向东）：起点门 + 安全标识
func _west_end_finish() -> void:
	var xf := CORRIDOR_X0
	# 起点门（关闭的金属门）
	add_box(Vector3(xf + 0.03, 1.05, 0.0), Vector3(0.06, 2.1, 1.5), C_DOOR)
	add_box(Vector3(xf + 0.065, 1.05, 0.0), Vector3(0.02, 1.86, 1.24), C_DOOR_IN)
	add_box(Vector3(xf + 0.078, 1.60, 0.0), Vector3(0.02, 0.52, 0.42), Color(0.12, 0.16, 0.22), 0.15)
	add_box(Vector3(xf + 0.06, 0.22, 0.0), Vector3(0.04, 0.2, 1.5), C_YELLOW)
	for sz in [-0.82, 0.82]:
		add_box(Vector3(xf + 0.05, 1.16, sz), Vector3(0.12, 2.32, 0.12), C_STEEL)
	add_box(Vector3(xf + 0.05, 2.26, 0.0), Vector3(0.12, 0.14, 1.76), C_STEEL)
	# 门上方：安全出口小灯（区域牌在地面：B3 · 外围通道）
	add_box(Vector3(xf + 0.05, 2.52, 0.0), Vector3(0.06, 0.18, 0.62), Color(0.30, 0.86, 0.56), 1.4)
	# 墙裙/腰线沿 z
	add_box(Vector3(xf, 0.45, 0.0), Vector3(0.026, 0.9, 3.6), C_WALL_DARK)
	add_box(Vector3(xf + 0.006, 0.95, 0.0), Vector3(0.038, 0.09, 3.6), C_RED_DIM)
	add_box(Vector3(xf + 0.010, 1.01, 0.0), Vector3(0.046, 0.04, 3.6), C_STEEL)


# ---------------------------------------------------------------- 门（北端门 / 东端气密门 / 南端密封门）

func _build_doors() -> void:
	# ---- 北端小门（黑衣人离开处）：全高门扇直接可见 ----
	var nz := BRANCH_NORTH_Z + 0.02
	add_box(Vector3(0.0, 1.05, nz + 0.03), Vector3(1.06, 2.1, 0.06), C_DOOR)
	add_box(Vector3(0.0, 1.05, nz + 0.065), Vector3(0.84, 1.84, 0.02), C_DOOR_IN)
	add_box(Vector3(0.24, 1.62, nz + 0.085), Vector3(0.26, 0.62, 0.02), Color(0.14, 0.19, 0.25), 0.28)
	add_box(Vector3(0.36, 1.02, nz + 0.09), Vector3(0.07, 0.16, 0.05), Color(0.86, 0.78, 0.46))
	add_box(Vector3(0.0, 0.16, nz + 0.07), Vector3(1.06, 0.22, 0.04), C_YELLOW)
	for sx in [-0.60, 0.60]:
		add_box(Vector3(sx, 1.14, nz + 0.04), Vector3(0.13, 2.28, 0.13), C_STEEL)
	add_box(Vector3(0.0, 2.24, nz + 0.04), Vector3(1.33, 0.14, 0.13), C_STEEL)
	add_box(Vector3(0.0, 2.56, nz + 0.05), Vector3(0.36, 0.14, 0.08), C_RED, 1.2)
	add_label(Vector3(0.0, 2.84, nz + 0.12), "设备间 · 非工作人员勿入", 32, Color(0.94, 0.86, 0.66), 0.0075)

	# ---- 东端气密门（出口）：双开金属门 + 黄黑警示门框 + 红色警示灯 ----
	var wf := CORRIDOR_X1
	add_box(Vector3(wf - 0.035, 1.08, -0.50), Vector3(0.07, 2.16, 0.96), C_DOOR)
	add_box(Vector3(wf - 0.035, 1.08, 0.50), Vector3(0.07, 2.16, 0.96), C_DOOR)
	add_box(Vector3(wf - 0.085, 1.08, -0.50), Vector3(0.02, 1.92, 0.78), C_DOOR_IN)
	add_box(Vector3(wf - 0.085, 1.08, 0.50), Vector3(0.02, 1.92, 0.78), C_DOOR_IN)
	add_box(Vector3(wf - 0.075, 1.08, 0.0), Vector3(0.05, 2.16, 0.05), C_ELEV_DARK)
	for sy in [0.30, 0.86]:
		add_box(Vector3(wf - 0.10, sy, -0.50), Vector3(0.02, 0.13, 0.78), C_YELLOW)
		add_box(Vector3(wf - 0.10, sy, 0.50), Vector3(0.02, 0.13, 0.78), C_YELLOW)
	for sz in [-1.12, 1.12]:
		add_box(Vector3(wf - 0.07, 1.20, sz), Vector3(0.14, 2.40, 0.15), C_STEEL)
	add_box(Vector3(wf - 0.07, 2.32, 0.0), Vector3(0.14, 0.18, 2.39), C_STEEL)
	add_box(Vector3(wf - 0.09, 2.60, 0.0), Vector3(0.10, 0.16, 2.0), C_YELLOW)
	for sz in [-0.58, 0.58]:
		add_box(Vector3(wf - 0.15, 2.60, sz), Vector3(0.10, 0.16, 0.30), C_RED, 1.6)
	add_label(Vector3(wf - 1.65, 2.90, 0.0), "B3 · 实验区通道", 40, Color(1.0, 0.88, 0.56), 0.0085)
	add_label(Vector3(wf - 0.60, 1.42, 0.62), "气密门", 30, Color(0.82, 0.92, 1.0), 0.0075)


# ---------------------------------------------------------------- 电梯（分支东侧 3 部）

func _build_elevators() -> void:
	for i in ELEV_Z.size():
		_elevator(float(ELEV_Z[i]), i + 1)


func _elevator(z: float, no: int) -> void:
	# 电梯前室金属门槛（贴地，俯视可见，可走过）
	add_box(Vector3(1.29, 0.018, z), Vector3(0.44, 0.028, 1.30), C_ELEV_FRAME)
	add_box(Vector3(1.27, 0.034, z), Vector3(0.38, 0.012, 1.20), C_ELEV_DOOR)
	for sz in [-0.64, 0.64]:
		add_box(Vector3(1.29, 0.040, z + float(sz)), Vector3(0.44, 0.012, 0.07), C_YELLOW)
	_floor_label(Vector3(1.24, 0.056, z), str(no), 46, Color(0.92, 0.96, 1.0), 0.0082, false)
	# 外框（凸出墙面，朝西）
	add_box(Vector3(1.455, 1.28, z), Vector3(0.09, 2.52, 1.40), C_ELEV_FRAME)
	add_box(Vector3(1.43, 1.08, z), Vector3(0.05, 2.14, 1.10), C_ELEV_DARK)
	# 双开门
	add_box(Vector3(1.415, 1.06, z - 0.235), Vector3(0.05, 2.02, 0.45), C_ELEV_DOOR)
	add_box(Vector3(1.415, 1.06, z + 0.235), Vector3(0.05, 2.02, 0.45), C_ELEV_DOOR)
	add_box(Vector3(1.405, 1.06, z), Vector3(0.04, 2.02, 0.035), C_ELEV_DARK)
	# 门板高光条
	add_box(Vector3(1.392, 1.38, z - 0.235), Vector3(0.02, 0.92, 0.09), C_STEEL, 0.2)
	add_box(Vector3(1.392, 1.38, z + 0.235), Vector3(0.02, 0.92, 0.09), C_STEEL, 0.2)
	# 门楣顶棚（贴墙，少凸出：不遮挡前一部电梯的地面编号；顶面楼层灯条俯视可见）
	add_box(Vector3(1.43, 2.44, z), Vector3(0.14, 0.22, 1.42), C_METAL)
	add_box(Vector3(1.43, 2.555, z), Vector3(0.10, 0.025, 1.06), Color(0.34, 0.95, 0.80), 1.5)
	add_box(Vector3(1.355, 2.30, z), Vector3(0.025, 0.26, 1.12), C_ELEV_DARK)
	add_box(Vector3(1.34, 2.36, z), Vector3(0.025, 0.14, 0.42), Color(0.36, 0.95, 0.80), 1.7)
	add_box(Vector3(1.34, 2.36, z - 0.51), Vector3(0.025, 0.10, 0.10), Color(1.0, 0.24, 0.18), 1.9)
	# 呼梯面板（门右侧）
	add_box(Vector3(1.47, 1.20, z + 0.82), Vector3(0.06, 0.36, 0.16), C_ELEV_DARK)
	add_box(Vector3(1.43, 1.27, z + 0.82), Vector3(0.03, 0.09, 0.08), Color(0.40, 0.95, 0.76), 1.5)
	add_box(Vector3(1.43, 1.14, z + 0.82), Vector3(0.03, 0.05, 0.06), Color(1.0, 0.32, 0.24), 1.3)
	# 门牌（门前 1.75m 高偏左，避免被东墙裁切，也不遮挡前一部电梯的地面编号）
	add_label(Vector3(0.80, 1.75, z), "电梯%d" % no, 28, Color(0.86, 0.95, 1.0), 0.0068)


# ---------------------------------------------------------------- 墙面道具（管线 / 通风口 / 摄像头 / 屏幕 / 标志）

func _build_props() -> void:
	# ---- 北墙西段：机构标志牌（镜界研究所 / 镜环集团 · 镜界计划）----
	var lx := -6.3
	add_box(Vector3(lx, 1.92, -1.475), Vector3(3.3, 1.26, 0.05), Color(0.08, 0.10, 0.14))
	add_box(Vector3(lx, 2.555, -1.462), Vector3(3.3, 0.05, 0.03), C_CYAN, 0.9)
	# 原创标志：镜环（圆环）+ 竖镜缝
	var torus := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.25
	tm.outer_radius = 0.37
	tm.rings = 20
	tm.ring_segments = 8
	torus.mesh = tm
	torus.material_override = make_mat(Color(0.38, 0.78, 0.90), 0.75)
	torus.position = Vector3(lx - 0.98, 1.94, -1.435)
	torus.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_geo_root.add_child(torus)
	add_box(Vector3(lx - 0.98, 1.94, -1.432), Vector3(0.055, 0.42, 0.03), Color(0.65, 0.94, 1.0), 1.4)
	add_label(Vector3(lx + 0.42, 2.16, -1.40), "镜界研究所", 44, Color(0.90, 0.96, 1.0), 0.0085)
	add_label(Vector3(lx + 0.42, 1.60, -1.40), "镜环集团 · 镜界计划", 22, Color(0.56, 0.84, 0.94), 0.0072)

	# ---- 北墙东段：区域导视屏 + 通风口 ----
	add_box(Vector3(3.6, 1.72, -1.475), Vector3(1.55, 0.82, 0.06), Color(0.08, 0.10, 0.14))
	add_box(Vector3(3.6, 1.72, -1.44), Vector3(1.36, 0.64, 0.02), Color(0.06, 0.26, 0.30), 0.55)
	add_box(Vector3(3.6, 1.85, -1.428), Vector3(1.10, 0.08, 0.012), C_SCREEN, 1.5)
	add_box(Vector3(3.32, 1.66, -1.428), Vector3(0.54, 0.06, 0.012), C_SCREEN, 1.1)
	add_box(Vector3(3.85, 1.50, -1.428), Vector3(0.86, 0.06, 0.012), Color(0.85, 0.58, 0.28), 1.0)
	add_label(Vector3(3.6, 2.30, -1.40), "B3-01 电梯厅", 30, Color(0.72, 0.92, 1.0), 0.0075)

	# 通风口（北墙两处 + 分支西墙一处）
	for vp in [Vector3(-3.6, 2.10, -1.47), Vector3(8.3, 2.10, -1.47)]:
		add_box(Vector3(vp.x, vp.y, vp.z), Vector3(1.0, 0.44, 0.04), Color(0.12, 0.14, 0.17))
		for k in 3:
			add_box(Vector3(vp.x, vp.y - 0.12 + float(k) * 0.12, vp.z + 0.025), Vector3(0.84, 0.045, 0.02), C_METAL)
	add_box(Vector3(-1.47, 2.10, 3.4), Vector3(0.04, 0.44, 1.0), Color(0.12, 0.14, 0.17))
	for k in 3:
		add_box(Vector3(-1.445, 2.10 - 0.12 + float(k) * 0.12, 3.4), Vector3(0.02, 0.045, 0.84), C_METAL)

	# 监控摄像头（北墙上方 2 个 + 朝向路口）
	for cp in [[-2.4, -1.42, 2.42, 35.0], [2.6, -1.42, 2.42, -35.0]]:
		var cx := float(cp[0])
		var cz := float(cp[1])
		var cy := float(cp[2])
		add_box(Vector3(cx, cy + 0.18, cz), Vector3(0.08, 0.26, 0.08), C_METAL)
		var cam_body := add_box(Vector3(cx, cy, cz), Vector3(0.26, 0.12, 0.14), Color(0.10, 0.11, 0.13))
		cam_body.rotation_degrees = Vector3(18.0, float(cp[3]), 0.0)
		add_box(Vector3(cx, cy - 0.06, cz + 0.05), Vector3(0.045, 0.04, 0.045), Color(1.0, 0.22, 0.16), 2.0)

	# 北墙西段：配电箱 / 管阀
	add_box(Vector3(-9.3, 1.62, -1.47), Vector3(0.86, 0.92, 0.08), Color(0.22, 0.25, 0.30))
	add_box(Vector3(-9.3, 1.62, -1.42), Vector3(0.68, 0.74, 0.02), Color(0.28, 0.32, 0.38))
	add_box(Vector3(-9.3, 1.86, -1.405), Vector3(0.20, 0.10, 0.02), C_RED, 1.4)
	add_box(Vector3(-9.52, 1.54, -1.405), Vector3(0.16, 0.16, 0.02), C_YELLOW)
	# 北墙东段：应急喷淋/消防箱
	add_box(Vector3(6.6, 1.34, -1.47), Vector3(0.62, 0.80, 0.10), Color(0.56, 0.14, 0.12))
	add_box(Vector3(6.6, 1.34, -1.41), Vector3(0.46, 0.62, 0.02), Color(0.72, 0.20, 0.16))
	add_label(Vector3(6.6, 1.86, -1.38), "消防", 26, Color(0.94, 0.88, 0.8), 0.007)

	# 分支西墙：导视牌 + 应急灯箱
	add_box(Vector3(-1.47, 1.72, 2.95), Vector3(0.05, 0.86, 1.5), Color(0.08, 0.10, 0.14))
	add_box(Vector3(-1.435, 1.72, 2.95), Vector3(0.02, 0.68, 1.32), Color(0.06, 0.24, 0.28), 0.5)
	add_label(Vector3(-0.98, 1.94, 2.95), "电梯 1-3", 30, Color(0.76, 0.94, 1.0), 0.0072)
	add_label(Vector3(-0.98, 1.63, 2.95), "↑ 电梯厅", 24, Color(0.85, 0.70, 0.35), 0.007)
	add_box(Vector3(-1.44, 1.42, 5.6), Vector3(0.06, 0.34, 0.72), Color(0.24, 0.82, 0.5), 1.2)
	add_label(Vector3(-0.98, 1.42, 5.6), "安全出口", 24, Color(0.9, 1.0, 0.92), 0.0065)

	# 地面管线压条（沿墙角，不占走道）
	add_box(Vector3(-6.0, 0.035, 1.42), Vector3(8.6, 0.05, 0.08), Color(0.12, 0.13, 0.15))
	add_box(Vector3(7.2, 0.035, 1.42), Vector3(5.8, 0.05, 0.08), Color(0.12, 0.13, 0.15))
	add_box(Vector3(-1.42, 0.035, 4.9), Vector3(0.08, 0.05, 4.2), Color(0.12, 0.13, 0.15))


# ---------------------------------------------------------------- 应急闪烁灯 / 点光源

func _build_lamps() -> void:
	_blink_mat = StandardMaterial3D.new()
	_blink_mat.albedo_color = Color(0.42, 0.08, 0.07)
	_blink_mat.emission_enabled = true
	_blink_mat.emission = Color(1.0, 0.16, 0.10)
	_blink_mat.emission_energy_multiplier = 1.2
	_blink_mat.roughness = 0.5
	var lamp_pos := [
		Vector3(-8.4, 2.42, -1.45),
		Vector3(-3.2, 2.42, -1.45),
		Vector3(2.8, 2.42, -1.45),
		Vector3(8.6, 2.42, -1.45),
		Vector3(-1.43, 2.66, 4.45),
	]
	for i in lamp_pos.size():
		var lamp := MeshInstance3D.new()
		lamp.name = "BlinkLamp_%d" % i
		var bm := BoxMesh.new()
		bm.size = Vector3(0.34, 0.14, 0.10)
		lamp.mesh = bm
		lamp.material_override = _blink_mat
		lamp.position = lamp_pos[i]
		if i == 4:
			lamp.rotation_degrees = Vector3(0.0, 90.0, 0.0)
		_geo_root.add_child(lamp)


func _build_lights() -> void:
	for lx in [-8.8, -4.6, 0.0, 4.6, 8.8]:
		add_omni(Vector3(float(lx), 2.55, 0.0), Color(0.78, 0.86, 1.0), 0.86, 9.0)
	for lz in [-2.45, 3.3, 5.9]:
		add_omni(Vector3(0.0, 2.55, float(lz)), Color(0.76, 0.86, 1.0), 0.82, 8.0)
	# 出口气密门暖光 + 电梯厅微冷光
	add_omni(Vector3(9.8, 2.3, 0.0), Color(1.0, 0.86, 0.62), 0.5, 5.5)
	add_omni(Vector3(0.4, 2.2, 4.45), Color(0.62, 0.82, 1.0), 0.45, 5.0)


# ---------------------------------------------------------------- 运行期：黑衣人

## 运行期对象：隐藏的黑衣人（非 solid、不进 obstacles、不参与玩家碰撞）
func _setup_runtime() -> void:
	if man_in_black != null and is_instance_valid(man_in_black):
		return
	_create_man_in_black()


func _create_man_in_black() -> void:
	_ensure_geo_root()
	var rig := CharacterRig.new()
	rig.name = "ManInBlack"
	rig.position = MAN_START_POS   # GeoRoot 本地坐标（随 GeoRoot 旋转到世界）
	rig.rotation.y = 0.0
	_geo_root.add_child(rig)
	var ps: PackedScene = load(SeasonOutfit.resolve_path(MAN_MODEL))
	var inst: Node3D = ps.instantiate() if ps != null else Node3D.new()
	rig.setup(inst)
	rig.moving = false
	rig.visible = false
	man_in_black = rig


## 烘焙场景加载后：重新绑定旋转容器/闪烁灯材质 + 创建隐藏黑衣人
func bind_baked() -> void:
	super.bind_baked()
	bump_done = false
	_man_busy = false
	_t = 0.0
	_blink_mat = null
	_geo_root = get_node_or_null("GeoRoot") as Node3D
	var l0: MeshInstance3D = null
	if _geo_root != null:
		l0 = _geo_root.get_node_or_null("BlinkLamp_0") as MeshInstance3D
	if l0 != null:
		_blink_mat = l0.material_override as StandardMaterial3D
	man_in_black = null
	_setup_runtime()


func _process(delta: float) -> void:
	_t += delta
	if _blink_mat != null:
		_blink_mat.emission_energy_multiplier = 0.45 + 1.75 * absf(sin(_t * 2.3))


# ---------------------------------------------------------------- 黑衣人过场接口

## 把黑衣人放到电梯侧（分支）并快步走到玩家面前（停在约 0.8m 处并面向玩家）；只做视觉，不锁输入
func bump_walk_in(target_pos: Vector3) -> void:
	if not is_inside_tree():
		return
	if man_in_black == null or not is_instance_valid(man_in_black):
		_setup_runtime()
	if man_in_black == null or not is_instance_valid(man_in_black):
		return
	if _man_busy:
		return
	_man_busy = true
	# 外部传入世界坐标；黑衣人挂在旋转后的 GeoRoot 下，路径计算用本地坐标
	var tgt := _world_to_local_xz(target_pos)
	var start := MAN_START_POS
	var dirv := tgt - start
	dirv.y = 0.0
	if dirv.length() < 0.2:
		dirv = Vector3(0.0, 0.0, -1.0)
	dirv = dirv.normalized()
	var stop := tgt - dirv * 0.80
	stop.x = clampf(stop.x, -1.05, 1.05)
	stop.z = clampf(stop.z, -2.80, 6.90)
	stop.y = 0.0
	if Vector2(stop.x - start.x, stop.z - start.z).length() < 0.35:
		stop = start + dirv * 0.35
		stop.x = clampf(stop.x, -1.05, 1.05)
		stop.z = clampf(stop.z, -2.80, 6.90)
		stop.y = 0.0
	man_in_black.position = start
	man_in_black.rotation.y = atan2(dirv.x, dirv.z)
	man_in_black.move_speed = 1.15
	man_in_black.moving = true
	man_in_black.visible = true
	await _move_man_to(stop, 2.7)
	if man_in_black == null or not is_instance_valid(man_in_black):
		_man_busy = false
		return
	man_in_black.moving = false
	var fd := tgt - man_in_black.position
	fd.y = 0.0
	if fd.length() > 0.05:
		man_in_black.rotation.y = atan2(fd.x, fd.z)
	_man_busy = false


## 黑衣人转身沿分支经北端小门快步离开，离开可见范围后隐藏
func bump_walk_away(from_target: Vector3) -> void:
	if not is_inside_tree():
		return
	if man_in_black == null or not is_instance_valid(man_in_black):
		return
	if _man_busy:
		return
	_man_busy = true
	var from := _world_to_local_xz(from_target)
	# 从玩家另一侧绕过（避免从玩家身上穿过）
	var lane_x := -0.85 if from.x > 0.15 else 0.85
	var cur_z := maxf(man_in_black.position.z, 1.60)
	var wp1 := Vector3(lane_x, 0.0, cur_z)
	var wp2 := Vector3(lane_x, 0.0, -2.45)
	var wp3 := Vector3(0.0, 0.0, -2.86)
	man_in_black.move_speed = 1.38
	man_in_black.moving = true
	await _move_man_to(wp1, 4.4)
	await _move_man_to(wp2, 4.4)
	await _move_man_to(wp3, 4.2)
	if man_in_black == null or not is_instance_valid(man_in_black):
		_man_busy = false
		return
	man_in_black.moving = false
	man_in_black.visible = false
	man_in_black.position = MAN_START_POS
	man_in_black.rotation.y = 0.0
	_man_busy = false


## 沿直线走到 dest（实测时间步进，无头/自动测试下也能在真实时长内完成）
func _move_man_to(dest: Vector3, speed: float) -> void:
	if man_in_black == null or not is_instance_valid(man_in_black):
		return
	var prev := Time.get_ticks_usec()
	var elapsed := 0.0
	while is_inside_tree() and man_in_black != null and is_instance_valid(man_in_black):
		var cur := man_in_black.position
		var d := Vector3(dest.x - cur.x, 0.0, dest.z - cur.z)
		var dist := d.length()
		if dist <= 0.035 or elapsed > 6.0:
			return
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var dt := clampf(float(now - prev) / 1000000.0, 0.0, 0.05)
		prev = now
		if dt <= 0.0:
			continue
		elapsed += dt
		if man_in_black == null or not is_instance_valid(man_in_black):
			return
		cur = man_in_black.position
		d = Vector3(dest.x - cur.x, 0.0, dest.z - cur.z)
		dist = d.length()
		if dist <= 0.001:
			return
		var dirv := d / dist
		man_in_black.position = cur + dirv * minf(speed * dt, dist)
		var want_yaw := atan2(dirv.x, dirv.z)
		man_in_black.rotation.y = lerp_angle(man_in_black.rotation.y, want_yaw, clampf(dt * 18.0, 0.0, 1.0))
		man_in_black.moving = true
