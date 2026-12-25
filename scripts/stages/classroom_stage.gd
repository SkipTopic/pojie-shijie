class_name ClassroomStage
extends StageBase
## 第一天～第三天 · 临江二中 高一（2）班教室（v1.9 校园重设计：真实教室模块 6.6m×9.0m）
## 室内净尺寸：x∈[-3.3,3.3] 净宽 6.6m（黑板墙方向，左-右）；z∈[-4.5,4.5] 净深 9.0m（前墙-后墙 / 走廊墙长）
##   墙厚 0.20m，墙中心线 x=±3.4 / z=±4.6（内表面 ±3.3 / ±4.5）；墙高 2.8m（画面适配，规范高中 3.10m 见设计文档）
## 北墙黑板 + 讲台（5.2×1.5×0.20）讲桌（陈立）；西墙连续带形大窗 6.84m×1.92m（窗台 0.83，窗顶 2.75，含框外沿距墙内面 1.00m，窗地比≈1:4.52）
## 东墙（走廊墙）前/后门 + 门间 2 扇 2.0m×1.6m 走廊窗（窗台 0.9，窗顶 2.5）；前后门中心距前/后墙内面各 1.2m（两门中心距 6.6m）
## 课桌椅 6 列 × 6 排（0.9m 排距，3 组双人桌：单桌 0.6×0.4m，纵走道 0.6m / 两侧过道 0.9m），合并为一个顶点色网格
## 主角座位：靠窗第 3 排（第 1 列 x=-2.10、第 3 排 z=-0.05），座位旁过道 SEAT_POINT=(-2.85, 0, -0.05)

const ROOM_HALF_X := 3.3            # 室内净宽一半（墙内表面）
const ROOM_HALF_Z := 4.5            # 室内净深一半（墙内表面）
const WALL_T := 0.2
const WALL_CX := 3.4                # 东/西墙中心线（内表面 3.3 + 0.1）
const WALL_CZ := 4.6                # 南/北墙中心线（内表面 4.5 + 0.1）
const DOOR_Z := [-3.3, 3.3]         # 前门 / 后门中心（距前/后墙内面各 1.2m）
const CORR_WINDOW_Z := [-1.4, 1.4]  # 东墙走廊窗中心（两门之间，2.0×1.6，窗台 0.9）
const CORR_WIN_W := 2.0
const CORR_WIN_H := 1.6
## 西墙连续带形窗：z -3.42..3.42（6.84m），高 1.92m，窗台 0.83 → 窗顶 2.75；含框外沿距墙内面 1.00m
const BAND_Z0 := -3.42
const BAND_Z1 := 3.42
const BAND_SILL := 0.83
const BAND_H := 1.92

const SEAT_POINT := Vector3(-2.85, 0.0, -0.05)    # 主角座位旁（西侧过道，距墙/课桌各留通行余量）
const FRONT_POINT := Vector3(0.0, 0.0, -2.51)     # 讲台前（第一天自我介绍站位）
const DOOR_POINT := Vector3(2.82, 0.0, -3.3)      # 教室前门内（靠讲台/黑板一侧）
const BACK_DOOR_POINT := Vector3(2.82, 0.0, 3.3)  # 教室后门内（东墙南段，靠教室后部）
## 取消离开教室/进门后的安全站位（距离门触发圈 >1.0m 且不压讲台/课桌）
const DOOR_RETREAT_FRONT := Vector3(2.20, 0.0, -2.45)
const DOOR_RETREAT_BACK := Vector3(2.00, 0.0, 4.00)
const EXPLORE_SPAWN_FRONT := Vector3(1.90, 0.0, -2.55)
const EXPLORE_SPAWN_BACK := Vector3(1.90, 0.0, 3.85)
## 3/2 早读前就座位置（主角靠窗第 3 排；夏栀相邻座位；周航第 4 排同列）
const SEAT_SIT_POS := Vector3(-2.10, 0.0, 0.33)
const XIA_ZHI_SEAT_POS := Vector3(-1.50, 0.0, 0.33)
const ZHOU_SEAT_POS := Vector3(-1.50, 0.0, 1.23)

## 6 列 = 3 组双人桌：列中心 -2.10/-1.50（组1）、-0.30/0.30（组2）、1.50/2.10（组3）
const COL_X := [-2.10, -1.50, -0.30, 0.30, 1.50, 2.10]
const ROW_Z := [-1.85, -0.95, -0.05, 0.85, 1.75, 2.65]
const DESK_W := 0.60
const DESK_D := 0.40
const CHAIR_OFFSET := 0.38

var npc_filter: Array = []   # 非空时只放指定 id 的可对话 NPC（第二/三天按剧情需要）
var phase := "normal"        # "class"＝第一天上课中（只有讲台上的陈立，无目标同学）；"class_sit"＝3/2 早读前全员就座；"normal"＝按 npc_filter 直接放人
var _seated: Array = []      # 坐姿群演（不参与对话）
var _runtime_done := false   # 运行期对象（坐姿同学 / NPC）是否已生成
var _break_started := false  # 第一天：是否已下课（陈立离开、同学起身走动、目标同学出现）
var _markers: Dictionary = {}  # npc id -> 头顶星标节点（Node3D）
var _marker_t := 0.0

const MARKER_Y := 2.28       # 星标悬浮高度

const C_FLOOR := Color(0.5, 0.41, 0.31)
const C_WALL := Color(0.86, 0.82, 0.72)
const C_WALL_EXT := Color(0.76, 0.7, 0.6)
const C_CAP := Color(0.38, 0.32, 0.26)
const C_WOOD := Color(0.52, 0.38, 0.24)
const C_WOOD_D := Color(0.32, 0.23, 0.15)
const C_DESK := Color(0.74, 0.6, 0.42)
const C_DESK_BOX := Color(0.6, 0.47, 0.32)
const C_METAL := Color(0.32, 0.34, 0.38)
const C_CHAIR := Color(0.56, 0.44, 0.3)
const C_BOARD := Color(0.16, 0.32, 0.24)
const C_SKY := Color(0.74, 0.87, 0.98)
const C_WIN_IN := Color(0.82, 0.9, 0.97)      # 走廊窗玻璃（借光）


func _ready() -> void:
	if baked:
		bind_baked()
		return
	player_model = "res://assets/models/characters/lin_zhou.glb"
	bgm = "bgm_town.mp3"
	if spawn_point == Vector3.ZERO:
		spawn_point = SEAT_POINT
	walk_bounds = Rect2(-3.28, -4.48, 6.56, 8.96)

	add_env(Color(0.06, 0.07, 0.1), Color(1.0, 0.95, 0.86), 0.62)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, 68.0, 0.0)
	sun.light_energy = 0.42
	sun.light_color = Color(1.0, 0.95, 0.84)
	add_child(sun)

	# 教室固定机位（区域镜头）：镜头锚在教室中心，整间教室尽收眼底
	cam_offset = Vector3(0.0, 14.4, 7.0)
	cam_look_offset = Vector3(0.0, 0.7, -0.5)
	var anchor := Node3D.new()
	anchor.name = "CamAnchor"
	anchor.position = Vector3(0.0, 0.0, 0.0)
	add_child(anchor)
	cam_anchor = anchor

	# 沙盘底座 + 地板（地板铺到墙中心线：x ±3.4 / z ±4.6）
	add_box(Vector3(0, -0.09, 0), Vector3(7.7, 0.16, 10.1), Color(0.12, 0.11, 0.10))
	add_plane(Vector3(0, 0, 0), Vector2(6.8, 9.2), C_FLOOR)
	# 讲台区地板（稍深）
	add_plane(Vector3(0, 0.006, -3.72), Vector2(6.8, 1.5), Color(0.44, 0.35, 0.26))

	_build_walls()
	_build_board()
	_build_door_and_east()
	_build_desks()
	_build_lights()

	if not bake_skip_runtime:
		_setup_runtime()


## 运行期对象：坐姿同学（群演）+ 可对话 NPC（按 phase / npc_filter）
func _setup_runtime() -> void:
	if _runtime_done:
		return
	_runtime_done = true
	# 坐姿同学（群演，不可对话）：选若干座位
	# class_sit（3/2 早读前）：第 1 列第 3 排（col=1,row=2）留给夏栀坐，群演跳过该座位
	# evening_study（日常晚自习）：第 1 列第 1~3 排（col=1,row=0/1/2）留给顾清岚/周航/夏栀坐，群演跳过
	var seats := [[1, 0], [3, 0], [4, 0], [2, 1], [5, 1], [1, 2], [3, 2], [4, 2], [2, 3], [0, 4], [3, 4], [5, 4]]
	var models := ["student_a", "student_b", "student_c"]
	for i in seats.size():
		var ci: int = seats[i][0]
		var ri: int = seats[i][1]
		if phase == "class_sit" and ci == 1 and ri == 2:
			continue
		if phase == "evening_study" and ci == 1 and ri >= 0 and ri <= 2:
			continue
		var sx: float = COL_X[ci]
		var sz: float = ROW_Z[ri] + CHAIR_OFFSET
		var rig := add_decor_npc("seat_%d" % i, models[i % models.size()], Vector3(sx, 0.0, sz), 180.0, true)
		_seated.append(rig)
	# 探索模式（1 楼自由探索进入自己的教室）：只保留坐姿群演，不放剧情 NPC
	if phase == "explore":
		return
	# 可对话 NPC
	if phase == "class":
		# 第一天上课中：只有讲台上的陈立（面向全班），目标同学要等下课才出现
		add_npc("chen_li", "陈立", "chen_li", Vector3(1.0, 0.20, -3.3), 180.0, 2.2, "对话")
	elif phase == "class_sit":
		# 3/2 早读前（作者要求：上课时学生都坐在位置上，主角也坐在自己座位上）：
		# 讲台上的陈立 + 坐在邻近座位的周航（夏栀由剧情触发放在相邻座位，坐姿，近距离对话）
		add_npc("chen_li", "陈立", "chen_li", Vector3(1.0, 0.20, -3.3), 180.0, 2.2, "对话")
		var zh := add_npc("zhou_hang", "周航", "student_c", Vector3(COL_X[1], 0.0, ROW_Z[3] + CHAIR_OFFSET), 180.0, 2.2, "对话")
		var zh_rig := zh.get("rig") as CharacterRig
		if zh_rig != null:
			zh_rig.sitting = true
	elif phase == "evening_study":
		# 日常晚自习（v1.3）：没有老师；夏栀 / 顾清岚 / 周航坐在第 1 列三排，可走过去闲聊（好感 +1）
		# 半径 2.35：主角站在西侧过道（x=-2.85）距第 1 列 2.30m 也能搭话，不必挤进课桌之间
		for def in [
			["gu_qinglan", "顾清岚", "gu_qinglan", 0],
			["zhou_hang", "周航", "student_c", 1],
			["xia_zhi", "夏栀", "xia_zhi", 2],
		]:
			var en := add_npc(str(def[0]), str(def[1]), str(def[2]), Vector3(COL_X[1], 0.0, ROW_Z[int(def[3])] + CHAIR_OFFSET), 180.0, 2.35, "对话")
			var erig := en.get("rig") as CharacterRig
			if erig != null:
				erig.sitting = true
			add_npc_marker(en)
	else:
		if npc_filter.is_empty() or npc_filter.has("chen_li"):
			add_npc_marker(add_npc("chen_li", "陈立", "chen_li", Vector3(1.0, 0.20, -3.3), 180.0, 2.2, "对话"))
		if npc_filter.is_empty() or npc_filter.has("xia_zhi"):
			add_npc_marker(add_npc("xia_zhi", "夏栀", "xia_zhi", Vector3(2.85, 0.0, 0.30), 270.0, 2.2, "对话"))
		if npc_filter.is_empty() or npc_filter.has("gu_qinglan"):
			add_npc_marker(add_npc("gu_qinglan", "顾清岚", "gu_qinglan", Vector3(2.85, 0.0, 2.10), 270.0, 2.2, "对话"))
		if npc_filter.is_empty() or npc_filter.has("zhou_hang"):
			# 周航无独立 GLB（见 AGENTS v0.4 约定）：统一使用 student_c 模型
			add_npc_marker(add_npc("zhou_hang", "周航", "student_c", Vector3(-1.50, 0.0, -2.55), 180.0, 2.2, "对话"))


## 烘焙场景加载后：恢复运行期对象（坐姿同学 / NPC / 星标）
func bind_baked() -> void:
	super.bind_baked()
	_seated.clear()
	_markers.clear()
	_runtime_done = false
	_break_started = false
	_setup_runtime()


## 第一天：下课铃响后调用 —— 陈立离开教室，部分坐姿同学起身变成走动的群演，
## 三个可对话的同学出现（夏栀 / 顾清岚 / 周航）并在头顶加金色五角星标记。
func start_break() -> void:
	if _break_started:
		return
	_break_started = true
	# 1) 陈立离开教室：从 npcs 移除并隐藏
	for npc in npcs.duplicate():
		if str(npc.id) == "chen_li":
			var cr := npc.get("rig") as Node3D
			if cr != null:
				cr.visible = false
			clear_npc_marker("chen_li")
			npcs.erase(npc)
	# 2) 一半坐姿同学起身（空出座位，避免和走动的同学重叠）
	for i in _seated.size():
		if i % 2 == 1:
			var r := _seated[i] as Node3D
			if r != null:
				r.visible = false
	# 3) 下课后在教室后排横向空带（末排桌后沿 z=2.85 到南墙内面 z=4.54）走动的两位同学
	#    纯氛围：不加入玩家动态碰撞（no_block），避免窄过道里与玩家互锁；后排有效中心带 z 3.38..4.0（r=0.24）
	var back := Rect2(-2.2, 3.38, 4.0, 0.62)
	var walkers: Array = []
	var wb_a := add_wanderer("break_a", "student_a", Vector3(-1.6, 0.0, 3.68), back, 0.62)
	wb_a.radius = 0.24
	wb_a.set_meta("no_block", true)
	walkers.append(wb_a)
	var wb_b := add_wanderer("break_b", "student_b", Vector3(1.2, 0.0, 3.68), back, 0.58)
	wb_b.radius = 0.24
	wb_b.set_meta("no_block", true)
	walkers.append(wb_b)
	# 过道里站着聊天的同学（纯装饰、无碰撞，不挡玩家）
	add_decor_npc("break_c", "student_c", Vector3(-2.85, 0.0, -1.90), 160.0)
	add_decor_npc("break_d", "student_a", Vector3(2.85, 0.0, -2.50), 200.0)
	add_decor_npc("break_e", "student_b", Vector3(-2.85, 0.0, 1.55), 20.0)
	add_decor_npc("break_f", "student_c", Vector3(2.85, 0.0, 1.20), 200.0)
	# 4) 三个可对话的同学 + 头顶星标
	add_npc_marker(add_npc("xia_zhi", "夏栀", "xia_zhi", Vector3(2.85, 0.0, 0.30), 270.0, 2.2, "对话"))
	add_npc_marker(add_npc("gu_qinglan", "顾清岚", "gu_qinglan", Vector3(2.85, 0.0, 2.10), 270.0, 2.2, "对话"))
	add_npc_marker(add_npc("zhou_hang", "周航", "student_c", Vector3(-1.50, 0.0, -2.55), 180.0, 2.2, "对话"))
	# 走动的同学避开站着的三位同学
	for w in walkers:
		var wn := w as WandererNpc
		if wn == null:
			continue
		for npc in npcs:
			var rig := npc.get("rig") as Node3D
			if rig != null:
				wn.avoid.append(rig)


## 给可对话 NPC 头顶加一颗悬浮金色五角星（朝向固定俯视相机，上下浮动 + 自转）
func add_npc_marker(npc: Dictionary) -> void:
	var id := str(npc.id)
	if _markers.has(id):
		return
	var pos: Vector3 = npc.pos
	var root := Node3D.new()
	root.name = "Marker_" + id
	root.position = Vector3(pos.x, MARKER_Y, pos.z)
	add_child(root)
	# 五角星平面：绕 X 轴倾斜，使正面朝向南上方的固定相机
	var pivot := Node3D.new()
	pivot.name = "Pivot"
	pivot.rotation_degrees = Vector3(-64.0, 0.0, 0.0)
	root.add_child(pivot)
	# 深色描边星（稍大，垫在后面）
	var back := MeshInstance3D.new()
	back.name = "Back"
	back.mesh = _star_mesh(0.33, 0.145)
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.32, 0.18, 0.02)
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	back.material_override = bm
	back.position = Vector3(0.0, 0.0, -0.012)
	pivot.add_child(back)
	# 金色五角星
	var star := MeshInstance3D.new()
	star.name = "Star"
	star.mesh = _star_mesh(0.25, 0.108)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(1.0, 0.86, 0.25)
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	star.material_override = sm
	pivot.add_child(star)
	_markers[id] = root


func has_npc_marker(id: String) -> bool:
	return _markers.has(id)


func clear_npc_marker(id: String) -> void:
	if not _markers.has(id):
		return
	var m: Variant = _markers[id]
	_markers.erase(id)
	if m != null and is_instance_valid(m):
		(m as Node).queue_free()


## 五角星平面网格（XY 平面，法线 +Z，三角扇）
func _star_mesh(r_out: float, r_in: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array = []
	for i in 10:
		var ang := -PI * 0.5 + float(i) * PI / 5.0
		var r := r_out if i % 2 == 0 else r_in
		pts.append(Vector3(cos(ang) * r, sin(ang) * r, 0.0))
	for i in 10:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % 10]
		st.set_normal(Vector3(0.0, 0.0, 1.0))
		st.add_vertex(Vector3.ZERO)
		st.add_vertex(a)
		st.add_vertex(b)
	return st.commit()


func _process(delta: float) -> void:
	_marker_t += delta
	for id in _markers.keys():
		var m := _markers[id] as Node3D
		if m == null or not is_instance_valid(m):
			continue
		var phase_off := float(absi(hash(str(id))) % 100) * 0.06
		m.position.y = MARKER_Y + sin(_marker_t * 3.4 + phase_off) * 0.07
		var star := m.get_node_or_null("Pivot/Star") as Node3D
		if star != null:
			star.rotation.z += delta * 1.6
		var back := m.get_node_or_null("Pivot/Back") as Node3D
		if back != null:
			back.rotation.z += delta * 1.6


# ---------------------------------------------------------------- 通用构件（窗 / 门）

## 东西向墙上的窗（墙沿 z 方向，位于墙中心 x_wall）：inward=+1 朝 +x（西墙室内侧），-1 朝 -x（东墙室内侧）
func _window_z(x_wall: float, z: float, inward: float, width: float, height: float, sill: float, glass_col: Color, emission: float) -> void:
	var ymid := sill + height * 0.5
	var gx := x_wall + inward * (WALL_T * 0.5 + 0.005)
	var fx := x_wall + inward * (WALL_T * 0.5 + 0.03)
	var frame_col := Color(0.86, 0.88, 0.9)
	add_box(Vector3(gx, ymid, z), Vector3(0.05, height, width), glass_col, emission)
	add_box(Vector3(fx, ymid, z - width * 0.5 - 0.04), Vector3(0.06, height + 0.14, 0.08), frame_col)
	add_box(Vector3(fx, ymid, z + width * 0.5 + 0.04), Vector3(0.06, height + 0.14, 0.08), frame_col)
	add_box(Vector3(fx, sill + height + 0.04, z), Vector3(0.06, 0.08, width + 0.12), frame_col)
	add_box(Vector3(fx, sill - 0.04, z), Vector3(0.06, 0.08, width + 0.12), frame_col)
	add_box(Vector3(gx + inward * 0.02, ymid, z), Vector3(0.04, height, 0.05), frame_col)
	add_box(Vector3(gx + inward * 0.02, sill + height * 0.62, z), Vector3(0.04, 0.05, width), frame_col)
	add_box(Vector3(fx, sill - 0.09, z), Vector3(0.16, 0.07, width + 0.22), Color(0.82, 0.78, 0.7))


## 西墙连续带形大窗（6.84m×1.92m，窗台 0.83，窗顶 2.75；框外沿距墙内面 1.00m）：4 根竖梃按 5 等分（每格 1.368m）+ 横梃 + 窗台板
func _window_band_z(x_wall: float, z0: float, z1: float, inward: float, height: float, sill: float, glass_col: Color, emission: float) -> void:
	var zmid := (z0 + z1) * 0.5
	var width := z1 - z0
	var ymid := sill + height * 0.5
	var gx := x_wall + inward * (WALL_T * 0.5 + 0.005)
	var fx := x_wall + inward * (WALL_T * 0.5 + 0.03)
	var frame_col := Color(0.86, 0.88, 0.9)
	add_box(Vector3(gx, ymid, zmid), Vector3(0.05, height, width), glass_col, emission)
	add_box(Vector3(fx, ymid, z0 - 0.04), Vector3(0.06, height + 0.14, 0.08), frame_col)
	add_box(Vector3(fx, ymid, z1 + 0.04), Vector3(0.06, height + 0.14, 0.08), frame_col)
	add_box(Vector3(fx, sill + height + 0.04, zmid), Vector3(0.06, 0.08, width + 0.14), frame_col)
	add_box(Vector3(fx, sill - 0.04, zmid), Vector3(0.06, 0.08, width + 0.14), frame_col)
	# 竖梃（5 格，每格 1.4m）
	for i in 4:
		var mz := z0 + (z1 - z0) * float(i + 1) / 5.0
		add_box(Vector3(gx + inward * 0.02, ymid, mz), Vector3(0.05, height, 0.05), frame_col)
	# 横梃（下 1.2m / 上 0.7m）
	add_box(Vector3(gx + inward * 0.02, sill + 1.2, zmid), Vector3(0.05, 0.05, width), frame_col)
	# 窗台板
	add_box(Vector3(fx, sill - 0.09, zmid), Vector3(0.16, 0.07, width + 0.22), Color(0.82, 0.78, 0.7))


# ---------------------------------------------------------------- 墙体

func _wall_x(z: float, x0: float, x1: float, h: float, thick: float, color: Color, cap := false) -> void:
	if x1 - x0 < 0.01:
		return
	add_solid_box(Vector3((x0 + x1) * 0.5, h * 0.5, z), Vector3(x1 - x0, h, thick), color)
	if cap:
		add_box(Vector3((x0 + x1) * 0.5, h + 0.02, z), Vector3(x1 - x0, 0.05, thick + 0.06), C_CAP)


func _wall_z(x: float, z0: float, z1: float, h: float, thick: float, color: Color, cap := false) -> void:
	if z1 - z0 < 0.01:
		return
	add_solid_box(Vector3(x, h * 0.5, (z0 + z1) * 0.5), Vector3(thick, h, z1 - z0), color)
	if cap:
		add_box(Vector3(x, h + 0.02, (z0 + z1) * 0.5), Vector3(thick + 0.06, 0.05, z1 - z0), C_CAP)


func _build_walls() -> void:
	# 北墙（黑板墙）z=-4.6 中心（内表面 -4.5），高 2.8
	_wall_x(-WALL_CZ, -WALL_CX, WALL_CX, 2.8, WALL_T, C_WALL_EXT)
	add_box(Vector3(0, 2.84, -WALL_CZ), Vector3(6.94, 0.1, WALL_T + 0.12), Color(0.44, 0.38, 0.32))
	# 西墙（外窗墙）x=-3.4 中心（内表面 -3.3）
	_wall_z(-WALL_CX, -WALL_CZ, WALL_CZ, 2.8, WALL_T, C_WALL_EXT)
	add_box(Vector3(-WALL_CX, 2.84, 0), Vector3(WALL_T + 0.12, 0.1, 9.34), Color(0.44, 0.38, 0.32))
	# 东墙（走廊墙）x=3.4 中心（内表面 3.3）
	_wall_z(WALL_CX, -WALL_CZ, WALL_CZ, 2.8, WALL_T, C_WALL_EXT)
	add_box(Vector3(WALL_CX, 2.84, 0), Vector3(WALL_T + 0.12, 0.1, 9.34), Color(0.44, 0.38, 0.32))
	# 南墙：矮剖切墙 1.05m（镜头同侧）
	_wall_x(WALL_CZ, -WALL_CX, WALL_CX, 1.05, 0.12, C_WALL, true)

	# 西墙连续带形大窗（7.0m×1.9m，窗台 0.85，窗顶 2.75；窗端墙各 1.0m）+ 窗帘
	_window_band_z(-WALL_CX, BAND_Z0, BAND_Z1, 1.0, BAND_H, BAND_SILL, C_SKY, 0.45)
	add_box(Vector3(-WALL_CX + 0.18, 1.72, BAND_Z0 - 0.12), Vector3(0.08, 1.84, 0.22), Color(0.78, 0.74, 0.64))
	add_box(Vector3(-WALL_CX + 0.18, 1.72, BAND_Z1 + 0.12), Vector3(0.08, 1.84, 0.22), Color(0.78, 0.74, 0.64))


# ---------------------------------------------------------------- 黑板 / 标语 / 挂钟 / 讲台

func _build_board() -> void:
	# 黑板（4.4m×1.15m，国标：中学黑板宽 ≥4m）；下沿 1.225m，讲台面 0.20m → 高差 1.025m
	add_box(Vector3(0, 1.8, -4.46), Vector3(4.4, 1.15, 0.06), C_BOARD)
	# 木框
	add_box(Vector3(0, 2.40, -4.45), Vector3(4.56, 0.09, 0.1), C_WOOD)
	add_box(Vector3(0, 1.20, -4.45), Vector3(4.56, 0.09, 0.1), C_WOOD)
	add_box(Vector3(-2.24, 1.8, -4.45), Vector3(0.09, 1.24, 0.1), C_WOOD)
	add_box(Vector3(2.24, 1.8, -4.45), Vector3(0.09, 1.24, 0.1), C_WOOD)
	# 粉笔槽 + 粉笔 + 黑板擦
	add_box(Vector3(0, 1.15, -4.36), Vector3(3.8, 0.05, 0.14), Color(0.4, 0.3, 0.2))
	add_box(Vector3(-1.2, 1.19, -4.36), Vector3(0.08, 0.04, 0.04), Color(0.95, 0.95, 0.92))
	add_box(Vector3(-1.0, 1.19, -4.36), Vector3(0.08, 0.04, 0.04), Color(0.95, 0.95, 0.92))
	add_box(Vector3(1.1, 1.2, -4.36), Vector3(0.22, 0.07, 0.08), Color(0.3, 0.32, 0.36))
	# 板书（固定朝向镜头，非 billboard）
	add_label(Vector3(0, 2.05, -4.39), "f(x) = ax² + bx + c", 40, Color(0.93, 0.95, 0.9), 0.0082, false)
	add_label(Vector3(-1.05, 1.59, -4.39), "二次函数 · 顶点式", 28, Color(0.86, 0.92, 0.86), 0.0075, false)
	add_label(Vector3(1.05, 1.59, -4.39), "y = a(x - h)² + k", 28, Color(0.92, 0.86, 0.6), 0.0075, false)
	# 标语
	add_label(Vector3(0, 2.60, -4.39), "好好学习  天天向上", 44, Color(1.0, 0.9, 0.66), 0.0095, false)
	# 挂钟（黑板右侧）
	add_box(Vector3(2.95, 2.15, -4.44), Vector3(0.56, 0.56, 0.07), Color(0.9, 0.9, 0.88))
	add_box(Vector3(2.95, 2.15, -4.40), Vector3(0.46, 0.46, 0.04), Color(0.96, 0.96, 0.94))
	add_box(Vector3(2.95, 2.23, -4.37), Vector3(0.03, 0.2, 0.02), Color(0.12, 0.12, 0.14))
	add_box(Vector3(3.03, 2.15, -4.37), Vector3(0.18, 0.03, 0.02), Color(0.12, 0.12, 0.14))
	add_label(Vector3(2.95, 1.72, -4.39), "8:05", 28, Color(0.96, 0.94, 0.86), 0.0075, false)

	# 讲台（5.2m×1.5m×0.20m，比 4.4m 黑板两端各宽 0.4m；整体西移 0.25m 给东侧前门留出 0.95m 出入通道）+ 讲桌（台面 0.98m）
	add_solid_box(Vector3(-0.25, 0.10, -3.72), Vector3(5.2, 0.20, 1.5), C_WOOD)
	add_solid_box(Vector3(0, 0.59, -3.52), Vector3(1.2, 0.78, 0.5), C_WOOD_D)
	add_box(Vector3(0, 1.0, -3.52), Vector3(1.3, 0.06, 0.58), Color(0.56, 0.42, 0.28))
	# 讲桌上：教案本 / 粉笔盒 / 保温杯
	add_box(Vector3(-0.28, 1.06, -3.52), Vector3(0.34, 0.06, 0.26), Color(0.3, 0.48, 0.64))
	add_box(Vector3(-0.28, 1.10, -3.52), Vector3(0.3, 0.03, 0.22), Color(0.9, 0.9, 0.86))
	add_box(Vector3(0.12, 1.06, -3.55), Vector3(0.2, 0.07, 0.14), Color(0.86, 0.82, 0.7))
	add_box(Vector3(0.42, 1.12, -3.48), Vector3(0.1, 0.2, 0.1), Color(0.78, 0.36, 0.3))
	# 讲台边粉笔盒（地面）
	add_box(Vector3(-2.1, 0.1, -2.72), Vector3(0.34, 0.2, 0.28), Color(0.62, 0.52, 0.4))


# ---------------------------------------------------------------- 东墙：前门 + 走廊窗 + 后门 + 卫生角

## 一扇门（门框 + 门扇 + 观察窗 + 上亮窗 + 把手，位于东墙内表面 x=3.3）
func _door_visual(z: float) -> void:
	var inner := 3.3
	var px := inner - 0.05
	var fx := inner - 0.07
	# 门框：立柱 + 门楣
	add_box(Vector3(fx, 1.1, z - 0.545), Vector3(0.12, 2.2, 0.09), C_WOOD)
	add_box(Vector3(fx, 1.1, z + 0.545), Vector3(0.12, 2.2, 0.09), C_WOOD)
	add_box(Vector3(fx, 2.15, z), Vector3(0.12, 0.1, 1.18), C_WOOD)
	# 上亮窗（门楣以上 0.5m）
	add_box(Vector3(fx, 2.45, z), Vector3(0.05, 0.5, 0.96), C_WIN_IN, 0.35)
	add_box(Vector3(fx, 2.72, z), Vector3(0.12, 0.07, 1.18), C_WOOD)
	add_box(Vector3(fx, 2.45, z - 0.24), Vector3(0.08, 0.5, 0.04), C_WOOD)
	add_box(Vector3(fx, 2.45, z + 0.24), Vector3(0.08, 0.5, 0.04), C_WOOD)
	# 门扇 + 内嵌板
	add_box(Vector3(px, 1.05, z), Vector3(0.07, 2.1, 0.96), C_WOOD_D)
	add_box(Vector3(px - 0.04, 1.05, z), Vector3(0.025, 1.9, 0.82), Color(0.4, 0.28, 0.18))
	# 观察窗（门扇上部）
	add_box(Vector3(px - 0.055, 1.62, z + 0.20), Vector3(0.025, 0.62, 0.26), C_SKY, 0.4)
	add_box(Vector3(px - 0.045, 1.62, z + 0.20), Vector3(0.015, 0.70, 0.34), C_WOOD)
	# 把手
	add_box(Vector3(px - 0.07, 1.02, z - 0.32), Vector3(0.05, 0.14, 0.06), Color(0.82, 0.72, 0.42))


func _build_door_and_east() -> void:
	# 前门（东墙 z=-3.3，距前墙 1.2m）+ 门内脚垫
	_door_visual(DOOR_Z[0])
	add_plane(Vector3(2.80, 0.012, DOOR_Z[0]), Vector2(0.7, 1.0), Color(0.34, 0.3, 0.27))
	# 走廊窗（东墙中部，前后门之间：2 扇 2.0m×1.6m，窗台 0.9，窗顶 2.5）
	for cz in CORR_WINDOW_Z:
		_window_z(WALL_CX, cz, -1.0, CORR_WIN_W, CORR_WIN_H, 0.9, C_WIN_IN, 0.35)
	# 后门（东墙 z=3.3，距后墙 1.2m）+ 门内脚垫
	_door_visual(DOOR_Z[1])
	add_plane(Vector3(2.80, 0.012, DOOR_Z[1]), Vector2(0.7, 1.0), Color(0.34, 0.3, 0.27))
	# 卫生角（西南角）：书柜 + 扫把 + 水桶
	add_solid_box(Vector3(-3.0, 0.5, 4.15), Vector3(0.5, 1.0, 0.45), C_WOOD)
	add_box(Vector3(-3.0, 1.02, 4.15), Vector3(0.54, 0.05, 0.49), Color(0.56, 0.42, 0.28))
	add_box(Vector3(-3.06, 0.9, 4.08), Vector3(0.06, 0.7, 0.3), Color(0.3, 0.5, 0.66))
	add_box(Vector3(-3.06, 0.86, 4.20), Vector3(0.06, 0.62, 0.24), Color(0.72, 0.42, 0.36))
	add_box(Vector3(-2.90, 0.72, 4.30), Vector3(0.05, 1.2, 0.05), Color(0.62, 0.5, 0.34))
	add_box(Vector3(-2.90, 0.1, 4.28), Vector3(0.28, 0.2, 0.28), Color(0.36, 0.52, 0.56))
	add_box(Vector3(-2.90, 0.06, 4.18), Vector3(0.24, 0.12, 0.24), Color(0.5, 0.54, 0.58))


# ---------------------------------------------------------------- 课桌椅（合并网格）

func _build_desks() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for ci in COL_X.size():
		for ri in ROW_Z.size():
			var x: float = COL_X[ci]
			var z: float = ROW_Z[ri]
			# 桌子：桌面 + 桌斗 + 4 腿（3 组双人桌，单桌 0.60×0.40m）
			_mesh_box(st, Vector3(x, 0.74, z), Vector3(DESK_W, 0.04, DESK_D), C_DESK)
			_mesh_box(st, Vector3(x, 0.62, z), Vector3(0.48, 0.14, 0.32), C_DESK_BOX)
			for lx in [-0.24, 0.24]:
				for lz in [-0.16, 0.16]:
					_mesh_box(st, Vector3(x + lx, 0.36, z + lz), Vector3(0.035, 0.72, 0.035), C_METAL)
			# 椅子：座面 + 靠背 + 支撑 + 4 腿（在桌子南侧，学生面朝北）
			var cz := z + CHAIR_OFFSET
			_mesh_box(st, Vector3(x, 0.44, cz), Vector3(0.42, 0.035, 0.36), C_CHAIR)
			_mesh_box(st, Vector3(x, 0.68, cz + 0.18), Vector3(0.42, 0.34, 0.035), C_CHAIR)
			for lx in [-0.16, 0.16]:
				_mesh_box(st, Vector3(x + lx, 0.58, cz + 0.18), Vector3(0.03, 0.3, 0.03), C_METAL)
				for lz in [-0.15, 0.15]:
					_mesh_box(st, Vector3(x + lx, 0.22, cz + lz), Vector3(0.03, 0.44, 0.03), C_METAL)
			# 桌上的书本（部分座位）
			if (ci + ri) % 3 == 0:
				_mesh_box(st, Vector3(x - 0.10, 0.785, z), Vector3(0.24, 0.05, 0.3), Color(0.3, 0.5, 0.66))
			elif (ci + ri) % 3 == 1:
				_mesh_box(st, Vector3(x + 0.08, 0.78, z + 0.02), Vector3(0.26, 0.04, 0.28), Color(0.72, 0.42, 0.36))
				_mesh_box(st, Vector3(x + 0.08, 0.82, z + 0.02), Vector3(0.22, 0.04, 0.24), Color(0.9, 0.88, 0.8))
			else:
				_mesh_box(st, Vector3(x - 0.04, 0.785, z - 0.02), Vector3(0.32, 0.05, 0.24), Color(0.86, 0.84, 0.76))
			# 碰撞：只给桌子（椅子不挡路）
			obstacles.append(Rect2(x - DESK_W * 0.5, z - DESK_D * 0.5, DESK_W, DESK_D))

	# 讲台抬高区域阻挡（5.2×1.5，西移 0.25m）
	obstacles.append(Rect2(-2.85, -4.47, 5.2, 1.5))

	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.name = "DesksMesh"
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mat.metallic = 0.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	add_child(mi)


func _mesh_box(st: SurfaceTool, center: Vector3, size: Vector3, color: Color) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var c := center
	var v := [
		Vector3(c.x - hx, c.y - hy, c.z - hz), Vector3(c.x + hx, c.y - hy, c.z - hz),
		Vector3(c.x + hx, c.y - hy, c.z + hz), Vector3(c.x - hx, c.y - hy, c.z + hz),
		Vector3(c.x - hx, c.y + hy, c.z - hz), Vector3(c.x + hx, c.y + hy, c.z - hz),
		Vector3(c.x + hx, c.y + hy, c.z + hz), Vector3(c.x - hx, c.y + hy, c.z + hz),
	]
	# 每个面：法线 + 颜色 + 两个三角形（材质关闭背面剔除）
	var faces := [
		[[0, 1, 2, 3], Vector3(0, -1, 0)],
		[[4, 7, 6, 5], Vector3(0, 1, 0)],
		[[0, 4, 5, 1], Vector3(0, 0, -1)],
		[[3, 2, 6, 7], Vector3(0, 0, 1)],
		[[0, 3, 7, 4], Vector3(-1, 0, 0)],
		[[1, 5, 6, 2], Vector3(1, 0, 0)],
	]
	for f in faces:
		var idx: Array = f[0]
		var n: Vector3 = f[1]
		st.set_normal(n)
		st.set_color(color)
		st.add_vertex(v[idx[0]])
		st.add_vertex(v[idx[1]])
		st.add_vertex(v[idx[2]])
		st.add_vertex(v[idx[0]])
		st.add_vertex(v[idx[2]])
		st.add_vertex(v[idx[3]])


# ---------------------------------------------------------------- 灯光

func _build_lights() -> void:
	for p in [Vector3(-1.8, 2.65, -2.0), Vector3(1.8, 2.65, -2.0), Vector3(-1.8, 2.65, 1.6), Vector3(1.8, 2.65, 1.6)]:
		add_omni(p, Color(1.0, 0.94, 0.84), 0.95, 9.0)
	# 西窗透进来的天光
	add_omni(Vector3(-2.8, 2.0, 0.0), Color(0.76, 0.88, 1.0), 0.55, 7.0)
