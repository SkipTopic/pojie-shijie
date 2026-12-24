class_name HomeStage
extends StageBase
## 林昼的家（v0.3 · 按中国 90㎡ 两室一厅一厨一卫一阳台户型图还原，见 docs/design/2026-12-19-户型图与教室参考.md）
## 室内 x∈[-4.8,4.8] z∈[-4.2,4.4]，阳台 z∈[4.4,5.5] x∈[-4.8,-1.7]
## 北排：厨房 | 卫生间(浴室镜) | 玄关(入户门)；东北：林昼卧室；西侧：客厅餐厅（朝南接阳台）；东南：主卧
## mode: morning（清晨·暖光） / evening（傍晚·橙色夕照） / night（深夜·冷蓝月光 + 浴室镜微光）

# 关键点位（main.gd 流程用）
const BED_WAKE_POS := Vector3(2.5, 0.64, -2.25)      # 林昼仰卧在床上的位置（头朝北）
const BED_SIDE_POINT := Vector3(2.55, 0.0, -1.55)    # 起床后站到床尾（床 obstacle grow 到 z=-1.82，留 0.27m 余量）
const LIVING_POINT := Vector3(-1.9, 0.0, 0.25)       # 客厅/餐厅中央（傍晚出生点）
const MIRROR_FRONT_POINT := Vector3(-1.2, 0.0, -3.0) # 浴室镜前
const EXIT_POS := Vector3(0.95, 0.0, -3.9)           # 入户门前（玄关）
const DESK_POS := Vector3(3.7, 0.0, -1.1)            # 书桌前（存档点 / 夜晚学习处；椅子/书桌/床/衣柜之间的空地）
const LIVING_TRIGGER_RECT := Rect2(-4.8, -2.4, 5.1, 6.8)  # 客厅/餐厅区域

var exit_pos := EXIT_POS
var living_trigger_rect := LIVING_TRIGGER_RECT
var mode := "morning"
var show_dad_night := false

var _mirror_mat: StandardMaterial3D = null
var _dad_node: Node3D = null
var _dad_npc: Dictionary = {}
var _t := 0.0
var _mirror_boost := 0.0
var _win_color := Color(0.66, 0.8, 0.94)
var _win_emit := 0.9
var _night := false

## 室内墙体：默认全高 2.6m（与外墙一致）；东西向隔墙（镜头同侧）在玩家贴近墙后
## 1.5m 内时自动剖切上半截，避免 61° 俯视相机挡住玩家（不再全屋统一 1.05m 矮墙）
const WALL_H := 2.6
const CUT_H := 1.05
const DOOR_H := 2.1
const CUT_LINES := {
	"m24": {"z": -2.4, "x0": -4.8, "x1": 0.3},   # 厨房/卫生间南墙（z=-2.4）
	"z00": {"z": 0.0, "x0": 0.3, "x1": 4.8},    # 林昼卧室/主卧隔墙（z=0.0）
}
var _cut_groups: Array = []   # [{key, z, x0, x1, upper: Node3D, cap: Node3D, cut: bool}]

const C_FLOOR := Color(0.44, 0.33, 0.23)
const C_FLOOR_BAL := Color(0.6, 0.6, 0.56)
const C_WALL_EXT := Color(0.74, 0.68, 0.58)
const C_WALL_IN := Color(0.84, 0.78, 0.68)
const C_WALL_CAP := Color(0.36, 0.3, 0.24)
const C_WOOD := Color(0.46, 0.34, 0.22)
const C_WOOD_D := Color(0.3, 0.22, 0.15)
const C_RAIL := Color(0.56, 0.72, 0.82)


func _ready() -> void:
	if baked:
		bind_baked()
		return
	player_model = "res://assets/models/characters/lin_zhou.glb"
	bgm = "bgm_town.mp3"
	if spawn_point == Vector3.ZERO:
		spawn_point = BED_SIDE_POINT
	walk_bounds = Rect2(-4.65, -4.05, 9.3, 9.4)
	# 家用机位：稍远一点（保持镜头正对北、不倾斜），让 9.6m 宽的两室一厅尽量完整入画
	cam_offset = Vector3(0.0, 12.6, 6.0)
	cam_look_offset = Vector3(0.0, 0.7, -0.6)

	_night = mode == "night" or mode == "late_night"
	if _night:
		add_env(Color(0.025, 0.035, 0.08), Color(0.44, 0.52, 0.82), 0.42)
		_win_color = Color(0.10, 0.14, 0.30)
		_win_emit = 0.35
	elif mode == "evening":
		add_env(Color(0.09, 0.065, 0.07), Color(1.0, 0.78, 0.6), 0.52)
		_win_color = Color(0.95, 0.6, 0.32)
		_win_emit = 1.0
	else:
		add_env(Color(0.05, 0.05, 0.08), Color(1.0, 0.9, 0.8), 0.55)
		_win_color = Color(0.66, 0.8, 0.94)
		_win_emit = 0.9

	# 沙盘底座 + 地板
	add_box(Vector3(0, -0.09, 0.65), Vector3(10.6, 0.16, 10.6), Color(0.12, 0.11, 0.10))
	add_plane(Vector3(0, 0, 0.1), Vector2(9.6, 8.6), C_FLOOR)
	add_plane(Vector3(-3.25, 0.008, 4.95), Vector2(3.1, 1.1), C_FLOOR_BAL)

	_build_exterior()
	_build_interior_walls()
	_build_kitchen()
	_build_bathroom()
	_build_entry()
	_build_bedroom()
	_build_living()
	_build_master()
	_build_balcony()
	_build_lights()

	if not bake_skip_runtime:
		_setup_runtime()


## 运行期对象：父母 NPC（深夜不出现；深夜带 show_dad_night 时林岳在客厅沙发）
func _setup_runtime() -> void:
	if not npcs.is_empty():
		return
	_night = mode == "night" or mode == "late_night"
	if _night:
		if show_dad_night:
			var d := add_npc("lin_yue", "林岳", "lin_yue", Vector3(-3.72, 0, 2.1), 90.0, 2.0, "对话")
			_dad_node = d.node as Node3D
			_dad_npc = d
	else:
		add_npc("su_qing", "苏晴", "su_qing", Vector3(-0.8, 0, -0.9), 270.0, 2.0, "对话")
		if mode == "evening":
			add_npc("lin_yue", "林岳", "lin_yue", Vector3(-2.0, 0, -1.95), 0.0, 2.0, "对话")
		else:
			add_npc("lin_yue", "林岳", "lin_yue", Vector3(0.85, 0, -3.25), 0.0, 2.0, "对话")


## 烘焙场景加载后（烘焙的是清晨版）：绑定浴室镜材质与父母 NPC
func bind_baked() -> void:
	super.bind_baked()
	_night = mode == "night" or mode == "late_night"
	_mirror_boost = 0.0
	_dad_node = null
	_dad_npc = {}
	var ms := get_node_or_null("BathMirror") as MeshInstance3D
	if ms != null:
		_mirror_mat = ms.material_override as StandardMaterial3D
	_bind_cut_groups()
	_setup_runtime()


# ---------------------------------------------------------------- 通用搭建

func _obstacle(x0: float, z0: float, x1: float, z1: float) -> void:
	obstacles.append(Rect2(minf(x0, x1), minf(z0, z1), absf(x1 - x0), absf(z1 - z0)))


## 沿 X 的墙（东西向）：z 为中心线，x0..x1 为范围
func _wall_x(z: float, x0: float, x1: float, h := WALL_H, thick := 0.12, color := C_WALL_IN, cap := true) -> void:
	if x1 - x0 < 0.01:
		return
	add_solid_box(Vector3((x0 + x1) * 0.5, h * 0.5, z), Vector3(x1 - x0, h, thick), color)
	if cap:
		add_box(Vector3((x0 + x1) * 0.5, h + 0.02, z), Vector3(x1 - x0, 0.05, thick + 0.06), C_WALL_CAP)


## 沿 Z 的墙（南北向）：x 为中心线，z0..z1 为范围
func _wall_z(x: float, z0: float, z1: float, h := WALL_H, thick := 0.12, color := C_WALL_IN, cap := true) -> void:
	if z1 - z0 < 0.01:
		return
	add_solid_box(Vector3(x, h * 0.5, (z0 + z1) * 0.5), Vector3(thick, h, z1 - z0), color)
	if cap:
		add_box(Vector3(x, h + 0.02, (z0 + z1) * 0.5), Vector3(thick + 0.06, 0.05, z1 - z0), C_WALL_CAP)


## 往指定父节点加一个盒子（用于可剖切墙的上半截/压顶分组）
func _box_in(parent: Node, pos: Vector3, size: Vector3, color: Color, emission := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = make_mat(color, emission)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _setup_cut_groups() -> void:
	_cut_groups.clear()
	for key_v in CUT_LINES.keys():
		var key := str(key_v)
		var d: Dictionary = CUT_LINES[key]
		var upper := Node3D.new()
		upper.name = "CutUpper_" + key
		add_child(upper)
		var cap := Node3D.new()
		cap.name = "CutCap_" + key
		cap.visible = false
		add_child(cap)
		_cut_groups.append({
			"key": key, "z": float(d.z), "x0": float(d.x0), "x1": float(d.x1),
			"upper": upper, "cap": cap, "cut": false,
		})


## 烘焙场景加载后：按名称重新绑定可剖切墙分组节点
func _bind_cut_groups() -> void:
	_cut_groups.clear()
	for key_v in CUT_LINES.keys():
		var key := str(key_v)
		var d: Dictionary = CUT_LINES[key]
		var upper := get_node_or_null("CutUpper_" + key) as Node3D
		var cap := get_node_or_null("CutCap_" + key) as Node3D
		if upper == null or cap == null:
			continue
		_cut_groups.append({
			"key": key, "z": float(d.z), "x0": float(d.x0), "x1": float(d.x1),
			"upper": upper, "cap": cap, "cut": false,
		})


func _cut_group(key: String) -> Dictionary:
	for g in _cut_groups:
		if str(g.get("key", "")) == key:
			return g
	return {}


## 可剖切的东西向内墙（下段 1.05m 实心 + 上段 1.05..2.6m 可隐藏 + 剖切压顶）
func _cut_wall_x(key: String, x0: float, x1: float, thick := 0.12) -> void:
	if x1 - x0 < 0.01:
		return
	var g := _cut_group(key)
	if g.is_empty():
		return
	var z := float(g.z)
	var cx := (x0 + x1) * 0.5
	add_solid_box(Vector3(cx, CUT_H * 0.5, z), Vector3(x1 - x0, CUT_H, thick), C_WALL_IN)
	_box_in(g.upper as Node3D, Vector3(cx, (CUT_H + WALL_H) * 0.5, z), Vector3(x1 - x0, WALL_H - CUT_H, thick), C_WALL_IN)
	_box_in(g.upper as Node3D, Vector3(cx, WALL_H + 0.02, z), Vector3(x1 - x0, 0.05, thick + 0.06), C_WALL_CAP)
	_box_in(g.cap as Node3D, Vector3(cx, CUT_H + 0.02, z), Vector3(x1 - x0, 0.05, thick + 0.06), C_WALL_CAP)


## 可剖切的东西向内墙上的门洞过梁（2.1m 以上与墙同高，随上段一起剖切）
func _cut_header_x(key: String, x0: float, x1: float, thick := 0.12) -> void:
	if x1 - x0 < 0.01:
		return
	var g := _cut_group(key)
	if g.is_empty():
		return
	var z := float(g.z)
	var cx := (x0 + x1) * 0.5
	_box_in(g.upper as Node3D, Vector3(cx, (DOOR_H + WALL_H) * 0.5, z), Vector3(x1 - x0, WALL_H - DOOR_H, thick), C_WALL_IN)
	_box_in(g.upper as Node3D, Vector3(cx, WALL_H + 0.02, z), Vector3(x1 - x0, 0.05, thick + 0.06), C_WALL_CAP)


## 南北向内墙门洞过梁（无剖切：不让镜头到玩家之间出现遮挡）
func _header_z(x: float, z0: float, z1: float, thick := 0.12) -> void:
	if z1 - z0 < 0.01:
		return
	add_box(Vector3(x, (DOOR_H + WALL_H) * 0.5, (z0 + z1) * 0.5), Vector3(thick, WALL_H - DOOR_H, z1 - z0), C_WALL_IN)
	add_box(Vector3(x, WALL_H + 0.02, (z0 + z1) * 0.5), Vector3(thick + 0.06, 0.05, z1 - z0), C_WALL_CAP)


## 北墙上的窗（内墙面 z=-4.08）
func _win_north(x: float, y: float, w: float, h: float) -> void:
	add_box(Vector3(x, y, -4.05), Vector3(w, h, 0.06), _win_color, _win_emit)
	add_box(Vector3(x, y, -4.0), Vector3(0.06, h + 0.08, 0.05), Color(0.35, 0.3, 0.25))
	add_box(Vector3(x, y, -4.0), Vector3(w + 0.08, 0.06, 0.05), Color(0.35, 0.3, 0.25))
	add_box(Vector3(x, y - h * 0.5 - 0.04, -4.0), Vector3(w + 0.2, 0.08, 0.16), Color(0.72, 0.66, 0.56))


## 东西墙上的窗（内墙面 x=±4.68，dir=-1 西墙 / +1 东墙）
func _win_side(dir: int, z: float, y: float, w: float, h: float) -> void:
	var xf := dir * 4.65
	add_box(Vector3(xf, y, z), Vector3(0.06, h, w), _win_color, _win_emit)
	add_box(Vector3(xf - dir * 0.04, y, z), Vector3(0.05, h + 0.08, 0.06), Color(0.35, 0.3, 0.25))
	add_box(Vector3(xf - dir * 0.04, y, z), Vector3(0.05, 0.06, w + 0.08), Color(0.35, 0.3, 0.25))
	add_box(Vector3(xf - dir * 0.04, y - h * 0.5 - 0.04, z), Vector3(0.16, 0.08, w + 0.2), Color(0.72, 0.66, 0.56))


# ---------------------------------------------------------------- 外墙 / 内墙

func _build_exterior() -> void:
	# 北外墙（带门窗）x -4.8..4.8, z=-4.2
	_wall_x(-4.2, -4.8, 4.8, 2.6, 0.24, C_WALL_EXT, false)
	add_box(Vector3(0, 2.64, -4.2), Vector3(9.84, 0.1, 0.34), Color(0.42, 0.36, 0.3))
	# 西外墙（z -4.2..4.4）
	_wall_z(-4.8, -4.2, 4.4, 2.6, 0.24, C_WALL_EXT, false)
	# 东外墙（z -4.2..4.4）
	_wall_z(4.8, -4.2, 4.4, 2.6, 0.24, C_WALL_EXT, false)
	add_box(Vector3(4.8, 2.64, 0.1), Vector3(0.34, 0.1, 8.84), Color(0.42, 0.36, 0.3))
	add_box(Vector3(-4.8, 2.64, 0.1), Vector3(0.34, 0.1, 8.84), Color(0.42, 0.36, 0.3))

	# 北墙窗：厨房 / 卫生间（磨砂小窗） / 林昼卧室
	_win_north(-3.25, 1.55, 1.3, 0.9)
	_win_north(-0.7, 1.85, 0.8, 0.55)
	_win_north(3.2, 1.55, 1.4, 0.9)
	# 西墙窗：客厅
	_win_side(-1, 1.8, 1.55, 1.6, 0.9)
	# 东墙窗：林昼卧室 / 主卧
	_win_side(1, -2.6, 1.55, 1.6, 0.9)
	_win_side(1, 2.4, 1.55, 1.6, 0.9)

	# 南侧矮剖切墙（高 1.05）：主卧南墙 / 客厅南墙（中间 2.3m 推拉门洞通阳台）
	_wall_x(4.4, 0.3, 4.8, 1.05)
	add_box(Vector3(2.55, 0.74, 4.31), Vector3(2.6, 0.5, 0.05), _win_color, _win_emit)  # 主卧南窗光带
	_wall_x(4.4, -4.8, -4.2, 1.05)
	_wall_x(4.4, -1.9, 0.3, 1.05)
	# 阳台推拉门框（开洞 -4.2..-1.9）
	add_box(Vector3(-4.2, 0.55, 4.4), Vector3(0.08, 1.1, 0.14), C_WOOD_D)
	add_box(Vector3(-1.9, 0.55, 4.4), Vector3(0.08, 1.1, 0.14), C_WOOD_D)
	add_box(Vector3(-4.16, 0.55, 4.34), Vector3(0.05, 0.95, 0.06), Color(0.62, 0.78, 0.86), 0.3)
	add_box(Vector3(-1.94, 0.55, 4.34), Vector3(0.05, 0.95, 0.06), Color(0.62, 0.78, 0.86), 0.3)


func _build_interior_walls() -> void:
	_setup_cut_groups()
	# z=-2.4：厨房/卫生间南墙（全高；门洞上方过梁；玩家贴近北侧时自动剖切）
	_cut_wall_x("m24", -4.8, -3.7)
	_cut_wall_x("m24", -2.5, -1.7)
	_cut_wall_x("m24", -1.7, -1.55)
	_cut_wall_x("m24", -0.45, 0.3)
	_cut_header_x("m24", -3.7, -2.5)     # 厨房门洞
	_cut_header_x("m24", -1.55, -0.45)   # 卫生间门洞
	# x=-1.7：厨房 / 卫生间隔墙（南北向全高）
	_wall_z(-1.7, -4.2, -2.4)
	# x=0.3：卫生间 / 玄关隔墙（南北向全高）
	_wall_z(0.3, -4.2, -2.4)
	# x=0.3：客厅 / 主卧隔墙（电视墙，南北向全高）
	_wall_z(0.3, 0.0, 4.4)
	# x=1.8：玄关+过道 / 林昼卧室隔墙（门洞 z -1.6..-0.5）
	_wall_z(1.8, -4.2, -1.6)
	_wall_z(1.8, -0.5, 0.0)
	_header_z(1.8, -1.6, -0.5)           # 林昼卧室门洞
	# z=0.0：过道+林昼卧室 / 主卧隔墙（主卧门洞 x 0.55..1.65；玩家在北侧时自动剖切）
	_cut_wall_x("z00", 0.3, 0.55)
	_cut_wall_x("z00", 1.65, 4.8)
	_cut_header_x("z00", 0.55, 1.65)     # 主卧门洞


# ---------------------------------------------------------------- 厨房（x -4.8..-1.7, z -4.2..-2.4）

func _build_kitchen() -> void:
	# 厨房地砖
	add_plane(Vector3(-3.25, 0.006, -3.3), Vector2(3.1, 1.8), Color(0.66, 0.66, 0.64))
	# L 型橱柜：北墙 + 西墙
	add_solid_box(Vector3(-3.25, 0.45, -3.85), Vector3(3.0, 0.9, 0.6), Color(0.6, 0.6, 0.58))
	add_box(Vector3(-3.25, 0.93, -3.85), Vector3(3.06, 0.06, 0.64), Color(0.42, 0.42, 0.45))
	add_solid_box(Vector3(-4.45, 0.45, -3.0), Vector3(0.6, 0.9, 1.1), Color(0.6, 0.6, 0.58))
	add_box(Vector3(-4.45, 0.93, -3.0), Vector3(0.64, 0.06, 1.14), Color(0.42, 0.42, 0.45))
	# 水槽 + 水龙头
	add_box(Vector3(-3.9, 0.97, -3.85), Vector3(0.52, 0.04, 0.4), Color(0.74, 0.78, 0.82))
	add_box(Vector3(-3.9, 1.08, -4.04), Vector3(0.06, 0.2, 0.06), Color(0.7, 0.72, 0.75))
	# 灶台 + 两个灶眼
	add_box(Vector3(-2.5, 0.97, -3.85), Vector3(0.62, 0.04, 0.42), Color(0.12, 0.12, 0.14))
	add_box(Vector3(-2.68, 1.0, -3.85), Vector3(0.16, 0.02, 0.16), Color(0.34, 0.34, 0.36))
	add_box(Vector3(-2.32, 1.0, -3.85), Vector3(0.16, 0.02, 0.16), Color(0.34, 0.34, 0.36))
	# 冰箱（东南角）
	add_solid_box(Vector3(-2.05, 0.85, -2.8), Vector3(0.62, 1.7, 0.68), Color(0.72, 0.75, 0.78))
	add_box(Vector3(-2.05, 0.9, -2.455), Vector3(0.04, 0.5, 0.04), Color(0.4, 0.42, 0.45))
	# 墙上置物架（装饰，不挡镜头）
	add_box(Vector3(-3.25, 1.75, -4.02), Vector3(1.2, 0.06, 0.16), C_WOOD)


# ---------------------------------------------------------------- 卫生间（x -1.7..0.3, z -4.2..-2.4）

func _build_bathroom() -> void:
	# 卫生间地砖
	add_plane(Vector3(-0.7, 0.006, -3.3), Vector2(2.0, 1.8), Color(0.6, 0.66, 0.7))
	# 洗手台（北墙西侧）
	add_solid_box(Vector3(-1.32, 0.42, -3.9), Vector3(0.72, 0.84, 0.48), Color(0.7, 0.72, 0.74))
	add_box(Vector3(-1.32, 0.86, -3.88), Vector3(0.52, 0.06, 0.34), Color(0.9, 0.92, 0.94))
	add_box(Vector3(-1.32, 0.98, -4.02), Vector3(0.06, 0.2, 0.06), Color(0.72, 0.74, 0.76))
	# 浴室镜（北墙，镜界入口）：木框 + 镜面
	add_box(Vector3(-1.32, 1.44, -4.04), Vector3(0.84, 0.94, 0.06), Color(0.35, 0.3, 0.26))
	_mirror_mat = StandardMaterial3D.new()
	_mirror_mat.albedo_color = Color(0.5, 0.72, 0.86)
	_mirror_mat.roughness = 0.2
	_mirror_mat.emission_enabled = true
	_mirror_mat.emission = Color(0.45, 0.78, 1.0)
	_mirror_mat.emission_energy_multiplier = 0.12 if not _night else 0.5
	var mg := MeshInstance3D.new()
	mg.name = "BathMirror"
	var mb := BoxMesh.new()
	mb.size = Vector3(0.7, 0.8, 0.04)
	mg.mesh = mb
	mg.material_override = _mirror_mat
	mg.position = Vector3(-1.32, 1.44, -3.99)
	add_child(mg)
	if _night:
		add_label(Vector3(-1.32, 2.1, -3.92), "浴室镜", 34, Color(0.72, 0.88, 1.0), 0.009)
	# 马桶（北墙东侧）
	add_solid_box(Vector3(-0.2, 0.22, -3.85), Vector3(0.42, 0.44, 0.6), Color(0.9, 0.92, 0.94))
	add_box(Vector3(-0.2, 0.6, -4.04), Vector3(0.44, 0.36, 0.18), Color(0.84, 0.86, 0.88))
	add_box(Vector3(-0.2, 0.46, -3.8), Vector3(0.36, 0.06, 0.44), Color(0.82, 0.84, 0.86))
	# 淋浴区（东南角，玻璃隔断装饰）
	add_box(Vector3(-0.45, 0.85, -2.85), Vector3(0.04, 1.7, 0.8), Color(0.62, 0.78, 0.86), 0.22)
	add_box(Vector3(0.24, 1.8, -2.85), Vector3(0.06, 0.06, 0.3), Color(0.72, 0.74, 0.76))
	add_box(Vector3(0.2, 1.6, -2.85), Vector3(0.12, 0.08, 0.12), Color(0.72, 0.74, 0.76))
	add_plane(Vector3(-0.05, 0.012, -2.85), Vector2(0.6, 0.8), Color(0.5, 0.56, 0.6))


# ---------------------------------------------------------------- 玄关（x 0.3..1.8, z -4.2..-2.4）

func _build_entry() -> void:
	# 入户门（北墙 x=1.0）
	add_box(Vector3(1.0, 1.05, -4.04), Vector3(1.0, 2.1, 0.1), Color(0.3, 0.21, 0.14))
	add_box(Vector3(1.0, 1.05, -3.97), Vector3(0.82, 1.9, 0.04), Color(0.25, 0.17, 0.11))
	add_box(Vector3(1.36, 1.05, -3.93), Vector3(0.06, 0.14, 0.06), Color(0.82, 0.72, 0.42))
	add_label(Vector3(1.0, 2.42, -3.98), "入户门", 40, Color(1.0, 0.9, 0.62), 0.010)
	# 鞋柜（东墙）
	add_solid_box(Vector3(1.6, 0.48, -3.2), Vector3(0.42, 0.96, 0.8), C_WOOD)
	add_box(Vector3(1.6, 0.98, -3.2), Vector3(0.46, 0.05, 0.84), Color(0.56, 0.42, 0.28))
	add_box(Vector3(1.38, 0.2, -3.2), Vector3(0.02, 0.5, 0.7), Color(0.52, 0.4, 0.26))
	# 地垫
	add_plane(Vector3(1.0, 0.012, -3.35), Vector2(0.9, 0.55), Color(0.32, 0.28, 0.26))


# ---------------------------------------------------------------- 林昼卧室（x 1.8..4.8, z -4.2..0.0）

func _build_bedroom() -> void:
	# 床（1.2×2.0，床头靠北墙）
	add_solid_box(Vector3(2.5, 0.17, -3.1), Vector3(1.2, 0.34, 2.0), C_WOOD_D)
	add_box(Vector3(2.5, 0.45, -3.1), Vector3(1.14, 0.22, 1.94), Color(0.86, 0.84, 0.78))
	add_box(Vector3(2.5, 0.6, -3.82), Vector3(0.72, 0.12, 0.36), Color(0.93, 0.93, 0.9))
	add_box(Vector3(2.5, 0.58, -2.85), Vector3(1.16, 0.06, 1.25), Color(0.28, 0.4, 0.58))  # 蓝色被子
	add_box(Vector3(2.5, 0.56, -4.12), Vector3(1.26, 0.95, 0.08), C_WOOD_D)  # 床头板
	# 床头柜 + 台灯 + 闹钟
	add_solid_box(Vector3(3.4, 0.25, -3.92), Vector3(0.46, 0.5, 0.46), C_WOOD)
	add_box(Vector3(3.4, 0.62, -3.98), Vector3(0.14, 0.24, 0.14), Color(0.95, 0.85, 0.6), 0.8)
	add_box(Vector3(3.3, 0.54, -3.8), Vector3(0.14, 0.08, 0.1), Color(0.14, 0.14, 0.16))
	# 书桌（东窗下）+ 桌面物品 + 椅子
	add_solid_box(Vector3(4.45, 0.36, -2.3), Vector3(0.56, 0.72, 1.3), C_WOOD)
	add_box(Vector3(4.44, 0.75, -2.3), Vector3(0.62, 0.06, 1.36), Color(0.56, 0.42, 0.28))
	add_box(Vector3(4.5, 0.95, -2.82), Vector3(0.2, 0.34, 0.2), Color(0.95, 0.86, 0.62), 0.7)  # 台灯
	add_box(Vector3(4.4, 0.81, -2.1), Vector3(0.3, 0.06, 0.42), Color(0.7, 0.5, 0.3))  # 课本
	add_box(Vector3(4.42, 0.86, -2.12), Vector3(0.26, 0.05, 0.36), Color(0.3, 0.5, 0.66))
	add_solid_box(Vector3(4.0, 0.22, -2.3), Vector3(0.42, 0.44, 0.42), Color(0.3, 0.34, 0.42))
	add_box(Vector3(3.76, 0.64, -2.3), Vector3(0.06, 0.42, 0.42), Color(0.26, 0.3, 0.38))
	# 衣柜（南墙）
	add_solid_box(Vector3(3.95, 0.95, -0.3), Vector3(1.5, 1.9, 0.55), C_WOOD)
	add_box(Vector3(3.95, 0.98, -0.6), Vector3(1.56, 0.05, 0.06), Color(0.56, 0.42, 0.28))
	add_box(Vector3(3.95, 0.95, -0.59), Vector3(0.04, 1.8, 0.03), Color(0.3, 0.22, 0.15))
	# 小地毯
	add_plane(Vector3(2.5, 0.012, -1.35), Vector2(1.1, 0.7), Color(0.32, 0.38, 0.52))


# ---------------------------------------------------------------- 客厅 / 餐厅（x -4.8..0.3, z -2.4..4.4）

func _build_living() -> void:
	# ---- 餐厅（北段）：餐桌 + 4 椅 + 餐具 ----
	add_solid_box(Vector3(-2.0, 0.37, -1.2), Vector3(1.36, 0.74, 0.82), C_WOOD)
	add_box(Vector3(-2.0, 0.77, -1.2), Vector3(1.44, 0.06, 0.9), Color(0.56, 0.42, 0.28))
	add_box(Vector3(-2.25, 0.82, -1.2), Vector3(0.16, 0.05, 0.16), Color(0.94, 0.94, 0.92))  # 粥碗
	add_box(Vector3(-1.9, 0.82, -1.12), Vector3(0.24, 0.03, 0.18), Color(0.9, 0.9, 0.88))   # 盘子
	add_box(Vector3(-2.5, 0.81, -1.05), Vector3(0.1, 0.08, 0.1), Color(0.86, 0.86, 0.84))   # 杯子
	add_box(Vector3(-1.55, 0.82, -1.32), Vector3(0.05, 0.04, 0.3), Color(0.6, 0.42, 0.26))  # 筷子筒/筷
	for cp in [Vector3(-2.0, 0.22, -1.88), Vector3(-2.0, 0.22, -0.52), Vector3(-2.98, 0.22, -1.2), Vector3(-1.02, 0.22, -1.2)]:
		add_box(Vector3(cp.x, 0.44, cp.z), Vector3(0.36, 0.05, 0.36), Color(0.42, 0.3, 0.2))
		add_box(Vector3(cp.x, 0.22, cp.z), Vector3(0.3, 0.4, 0.3), Color(0.36, 0.26, 0.17))
	# 椅子靠背（南北两侧椅子）
	add_box(Vector3(-2.0, 0.68, -2.04), Vector3(0.36, 0.44, 0.05), Color(0.42, 0.3, 0.2))
	add_box(Vector3(-2.0, 0.68, -0.36), Vector3(0.36, 0.44, 0.05), Color(0.42, 0.3, 0.2))
	# ---- 客厅（南段）：沙发（西墙）+ 茶几 + 地毯 + 电视柜（主卧西墙）----
	add_solid_box(Vector3(-4.42, 0.28, 2.1), Vector3(0.72, 0.56, 2.2), Color(0.32, 0.38, 0.48))
	add_box(Vector3(-4.74, 0.74, 2.1), Vector3(0.18, 0.62, 2.2), Color(0.27, 0.33, 0.43))
	add_box(Vector3(-4.4, 0.6, 1.45), Vector3(0.56, 0.1, 0.62), Color(0.38, 0.45, 0.56))
	add_box(Vector3(-4.4, 0.6, 2.1), Vector3(0.56, 0.1, 0.62), Color(0.38, 0.45, 0.56))
	add_box(Vector3(-4.4, 0.6, 2.75), Vector3(0.56, 0.1, 0.62), Color(0.38, 0.45, 0.56))
	add_box(Vector3(-4.42, 0.62, 0.94), Vector3(0.7, 0.24, 0.16), Color(0.27, 0.33, 0.43))
	add_box(Vector3(-4.42, 0.62, 3.26), Vector3(0.7, 0.24, 0.16), Color(0.27, 0.33, 0.43))
	add_plane(Vector3(-3.15, 0.011, 2.1), Vector2(2.5, 1.9), Color(0.36, 0.3, 0.38))
	add_solid_box(Vector3(-3.05, 0.2, 2.1), Vector3(0.95, 0.4, 0.55), C_WOOD)
	add_box(Vector3(-3.05, 0.42, 2.1), Vector3(1.02, 0.05, 0.62), Color(0.56, 0.42, 0.28))
	add_box(Vector3(-3.15, 0.47, 2.05), Vector3(0.1, 0.06, 0.1), Color(0.88, 0.9, 0.92))
	add_box(Vector3(-2.85, 0.46, 2.2), Vector3(0.26, 0.03, 0.18), Color(0.34, 0.5, 0.62))
	# 电视柜 + 电视（靠 x=0.3 隔墙西面，朝西）
	add_solid_box(Vector3(0.02, 0.24, 2.0), Vector3(0.42, 0.48, 1.8), Color(0.24, 0.2, 0.16))
	add_box(Vector3(0.2, 1.12, 2.0), Vector3(0.08, 0.76, 1.32), Color(0.08, 0.09, 0.11))
	add_box(Vector3(0.145, 1.12, 2.0), Vector3(0.04, 0.66, 1.2), Color(0.32, 0.52, 0.66), 0.6)
	# 绿植 + 挂画
	add_solid_box(Vector3(-4.4, 0.2, -0.15), Vector3(0.36, 0.4, 0.36), Color(0.5, 0.36, 0.26))
	add_box(Vector3(-4.4, 0.82, -0.15), Vector3(0.6, 0.72, 0.6), Color(0.24, 0.46, 0.28))
	add_box(Vector3(-4.66, 1.6, -0.9), Vector3(0.05, 0.56, 0.86), Color(0.5, 0.4, 0.3))
	add_box(Vector3(-4.63, 1.6, -0.9), Vector3(0.04, 0.44, 0.74), Color(0.62, 0.72, 0.78))


# ---------------------------------------------------------------- 主卧（x 0.3..4.8, z 0.0..4.4）

func _build_master() -> void:
	# 双人床 1.8×2.0（床头靠东墙）
	add_solid_box(Vector3(3.7, 0.18, 2.4), Vector3(2.0, 0.36, 1.8), C_WOOD_D)
	add_box(Vector3(3.7, 0.48, 2.4), Vector3(1.94, 0.24, 1.74), Color(0.88, 0.86, 0.82))
	add_box(Vector3(4.32, 0.64, 2.02), Vector3(0.42, 0.12, 0.62), Color(0.93, 0.93, 0.9))
	add_box(Vector3(4.32, 0.64, 2.78), Vector3(0.42, 0.12, 0.62), Color(0.93, 0.93, 0.9))
	add_box(Vector3(3.32, 0.62, 2.4), Vector3(1.18, 0.06, 1.8), Color(0.55, 0.42, 0.48))  # 被子
	add_box(Vector3(4.74, 0.62, 2.4), Vector3(0.08, 1.02, 1.9), C_WOOD_D)  # 床头板
	# 床头柜 ×2
	add_solid_box(Vector3(4.42, 0.25, 1.22), Vector3(0.42, 0.5, 0.42), C_WOOD)
	add_solid_box(Vector3(4.42, 0.25, 3.58), Vector3(0.42, 0.5, 0.42), C_WOOD)
	add_box(Vector3(4.42, 0.58, 1.22), Vector3(0.14, 0.16, 0.14), Color(0.95, 0.86, 0.62), 0.6)
	# 衣柜（北墙）
	add_solid_box(Vector3(3.3, 0.95, 0.36), Vector3(2.6, 1.9, 0.55), C_WOOD)
	add_box(Vector3(3.3, 0.98, 0.66), Vector3(2.66, 0.05, 0.06), Color(0.56, 0.42, 0.28))
	# 梳妆台 + 镜子（西墙）
	add_solid_box(Vector3(0.62, 0.4, 2.6), Vector3(0.45, 0.8, 1.0), C_WOOD)
	add_box(Vector3(0.5, 1.15, 2.6), Vector3(0.05, 0.64, 0.72), Color(0.6, 0.75, 0.85), 0.3)
	add_box(Vector3(0.62, 0.84, 2.6), Vector3(0.5, 0.05, 1.06), Color(0.56, 0.42, 0.28))
	# 主卧地毯
	add_plane(Vector3(2.6, 0.011, 2.6), Vector2(1.8, 1.5), Color(0.42, 0.34, 0.36))


# ---------------------------------------------------------------- 阳台（x -4.8..-1.7, z 4.4..5.5）

func _build_balcony() -> void:
	# 南 / 西 / 东 栏杆（高 0.95，玻璃感）
	_wall_x(5.5, -4.8, -1.7, 0.95, 0.1, C_RAIL, false)
	_wall_z(-4.8, 4.4, 5.5, 0.95, 0.1, C_RAIL, false)
	_wall_z(-1.7, 4.4, 5.5, 0.95, 0.1, C_RAIL, false)
	add_box(Vector3(-3.25, 0.98, 5.5), Vector3(3.1, 0.06, 0.16), Color(0.4, 0.4, 0.42))
	# 洗衣机
	add_solid_box(Vector3(-4.45, 0.42, 5.08), Vector3(0.6, 0.84, 0.6), Color(0.82, 0.84, 0.86))
	add_box(Vector3(-4.45, 0.52, 4.77), Vector3(0.34, 0.34, 0.04), Color(0.3, 0.36, 0.42))
	# 晾衣架 + 衣物
	add_box(Vector3(-3.0, 0.85, 4.68), Vector3(0.05, 1.7, 0.05), Color(0.6, 0.62, 0.64))
	add_box(Vector3(-3.0, 0.85, 5.3), Vector3(0.05, 1.7, 0.05), Color(0.6, 0.62, 0.64))
	add_box(Vector3(-3.0, 1.68, 4.99), Vector3(0.05, 0.05, 0.7), Color(0.6, 0.62, 0.64))
	add_box(Vector3(-2.75, 1.36, 4.99), Vector3(0.36, 0.58, 0.05), Color(0.86, 0.86, 0.9))
	add_box(Vector3(-3.22, 1.38, 4.99), Vector3(0.32, 0.54, 0.05), Color(0.36, 0.5, 0.72))
	# 盆栽
	add_solid_box(Vector3(-1.98, 0.18, 5.12), Vector3(0.32, 0.36, 0.32), Color(0.5, 0.36, 0.26))
	add_box(Vector3(-1.98, 0.68, 5.12), Vector3(0.5, 0.6, 0.5), Color(0.24, 0.46, 0.28))


# ---------------------------------------------------------------- 灯光

func _build_lights() -> void:
	if _night:
		add_omni(Vector3(-2.2, 2.4, 1.0), Color(0.44, 0.52, 0.88), 0.55, 10.0)
		add_omni(Vector3(3.2, 2.4, -2.2), Color(0.46, 0.52, 0.86), 0.5, 8.0)
		add_omni(Vector3(2.5, 2.4, 2.4), Color(0.42, 0.48, 0.82), 0.42, 8.0)
		add_omni(Vector3(-0.7, 2.2, -3.1), Color(0.5, 0.78, 1.0), 0.7, 4.5)
	elif mode == "evening":
		add_omni(Vector3(-2.2, 2.4, 1.0), Color(1.0, 0.76, 0.52), 1.05, 10.0)
		add_omni(Vector3(3.2, 2.4, -2.2), Color(1.0, 0.72, 0.46), 0.95, 8.0)
		add_omni(Vector3(2.5, 2.4, 2.4), Color(1.0, 0.74, 0.48), 0.95, 8.0)
		add_omni(Vector3(-3.2, 2.4, -3.2), Color(1.0, 0.76, 0.5), 0.85, 6.0)
		add_omni(Vector3(-0.7, 2.3, -3.1), Color(1.0, 0.82, 0.6), 0.75, 5.0)
		add_omni(Vector3(-3.2, 2.0, 4.9), Color(1.0, 0.62, 0.36), 0.9, 6.0)
	else:
		add_omni(Vector3(-2.2, 2.4, 1.0), Color(1.0, 0.86, 0.66), 1.1, 10.0)
		add_omni(Vector3(3.2, 2.4, -2.2), Color(0.74, 0.86, 1.0), 1.05, 8.0)
		add_omni(Vector3(2.5, 2.4, 2.4), Color(1.0, 0.86, 0.68), 0.9, 8.0)
		add_omni(Vector3(-3.2, 2.4, -3.2), Color(0.84, 0.9, 1.0), 0.85, 6.0)
		add_omni(Vector3(-0.7, 2.3, -3.1), Color(0.86, 0.92, 1.0), 0.8, 5.0)
		add_omni(Vector3(-3.2, 2.0, 4.9), Color(0.86, 0.92, 1.0), 0.8, 6.0)


# ---------------------------------------------------------------- 对外接口

func boost_mirror(v: float) -> void:
	_mirror_boost = v


func hide_dad() -> void:
	if _dad_node != null and is_instance_valid(_dad_node):
		_dad_node.queue_free()
	_dad_node = null
	if not _dad_npc.is_empty():
		npcs.erase(_dad_npc)
		_dad_npc = {}


func _process(delta: float) -> void:
	_t += delta
	if _mirror_mat != null:
		if _night:
			_mirror_mat.emission_energy_multiplier = 0.5 + 0.15 * sin(_t * 1.6) + _mirror_boost
		else:
			_mirror_mat.emission_energy_multiplier = 0.12 + _mirror_boost
	_update_cutaway()


## 玩家贴近东西向内墙北侧（墙在镜头与玩家之间）时隐藏该墙上半截并显示剖切压顶；
## 离开后恢复全高墙。南北向墙不影响玩家视线，始终保持全高。
func _update_cutaway() -> void:
	if _cut_groups.is_empty():
		return
	var p := get_node_or_null("../Player") as Node3D
	if p == null:
		return
	for g in _cut_groups:
		var upper := g.get("upper") as Node3D
		var cap := g.get("cap") as Node3D
		if upper == null or cap == null:
			continue
		var z := float(g.get("z", 0.0))
		var x0 := float(g.get("x0", 0.0))
		var x1 := float(g.get("x1", 0.0))
		var dz := p.position.z - z
		var in_x := p.position.x >= x0 - 0.25 and p.position.x <= x1 + 0.25
		var want_cut := in_x and dz < 0.0 and dz > -1.5
		if want_cut != bool(g.get("cut", false)):
			g["cut"] = want_cut
			upper.visible = not want_cut
			cap.visible = want_cut
