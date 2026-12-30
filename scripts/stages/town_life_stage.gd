class_name TownLifeStage
extends StageBase
## 城镇生活场景（v1.1 · 作者口述「超市/广场/各种场景全部建模出来，可自由移动探索」）：
##   supermarket 临江超市（室内：货架 / 冷柜 / 收银台 / 菜摊）
##   plaza       中心广场（露天：石桌棋局 / 面摊 / 长椅 / 树 / 周边楼房）
##   park        河滨公园（露天：江边护栏 / 石凳 / 树 / 路灯）
##   school_walk 教学楼走廊（白天：两侧教室门 / 窗 / 公告栏；日常循环「放学后在学校走廊转转」）
## 一个地点一个 .tscn（scenes/maps/town_supermarket.tscn 等），静态几何烘焙；NPC 在运行期由 _setup_runtime() 生成。
## NPC 对话不写在这里：由 NpcDialogueDB 按「今天的日期」从 data/npc_dialogues/<npc_id>.json 取台词（见 main._talk_to）。
## 坐标约定：x 向东、z 向南；1 单位 = 1 米；镜头在南侧上方朝北看（cam_offset.x 必须为 0）。

@export var location_id := "supermarket"
var _data_only := false
# v1.13 广场运行期轻量动效（旗帜 / 喷泉水柱 / 面摊热气 / 鸽子）——不参与烘焙
var _plaza_fx_root: Node3D = null
var _plaza_fx_done := false
var _plaza_t := 0.0
var _plaza_flags: Array = []      # [{segs: Array, phase: float}]
var _plaza_jets: Array = []       # [{node: Node3D, h: float, phase: float}]
var _plaza_steam: Array = []      # [{node: Node3D, phase: float}]
var _plaza_pigeons: Array = []    # [{node: Node3D, base: Vector3, phase: float, head: Node3D, head_y: float}]
# v1.14 临江超市运行期轻量动效（冷柜灯带呼吸 / 促销摇摆牌）——不参与烘焙
var _sm_fx_root: Node3D = null
var _sm_fx_done := false
var _sm_fx_t := 0.0
var _sm_fx_cards: Array = []      # [{node: Node3D, phase: float, amp: float}]
var _sm_fx_glow_mat: StandardMaterial3D = null
# v2.4 广场套圈摊 / 世博横幅、公园橘猫（运行期生成，不参与烘焙，避免重烘 town_*.tscn）
var _v24_plaza_done := false
var _v24_park_done := false
# v2.5 城镇 3 道具 GLB 缓存（res://assets/models/props/*.glb；缺失缓存 false → 走旧盒子几何兜底）
var _v25_prop_cache: Dictionary = {}

const C_FLOOR_SHOP := Color(0.72, 0.74, 0.76)
const C_FLOOR_EDGE := Color(0.56, 0.58, 0.62)
const C_WALL_SHOP := Color(0.86, 0.84, 0.78)
const C_WALL_OUT := Color(0.74, 0.7, 0.62)
const C_CAP := Color(0.36, 0.31, 0.26)
const C_BASE := Color(0.12, 0.11, 0.11)
const C_SHELF := Color(0.58, 0.6, 0.64)
const C_SHELF_D := Color(0.42, 0.44, 0.48)
const C_WOOD := Color(0.52, 0.4, 0.28)
const C_WOOD_D := Color(0.34, 0.26, 0.18)
const C_METAL := Color(0.4, 0.42, 0.46)
const C_GRASS := Color(0.28, 0.46, 0.28)
const C_PATH := Color(0.62, 0.6, 0.56)
const C_PAVE := Color(0.58, 0.58, 0.6)
const C_WATER := Color(0.24, 0.44, 0.62)
const C_TREE := Color(0.2, 0.44, 0.28)
const C_TRUNK := Color(0.42, 0.3, 0.2)
const C_DOOR := Color(0.44, 0.3, 0.19)
const C_DOOR_IN := Color(0.5, 0.36, 0.23)
const C_FRAME := Color(0.3, 0.21, 0.14)
const C_MAT := Color(0.2, 0.34, 0.4)
const C_ARROW := Color(0.98, 0.82, 0.36)
const C_GLASS := Color(0.62, 0.8, 0.94)
# ---- v1.13 市政广场调色板（参考中国城市市政府前广场：中轴对称 + 石材铺装 + 红金点缀）----
const C_PLAZA_PAVE := Color(0.66, 0.65, 0.62)
const C_PLAZA_LIGHT := Color(0.8, 0.77, 0.7)
const C_PLAZA_WARM := Color(0.72, 0.65, 0.54)
const C_PLAZA_DARK := Color(0.5, 0.48, 0.45)
const C_PLAZA_GOLD := Color(0.86, 0.68, 0.3)
const C_PLAZA_RED := Color(0.7, 0.2, 0.16)
const C_STONE := Color(0.8, 0.78, 0.74)
const C_STONE_D := Color(0.56, 0.54, 0.51)
const C_CURB := Color(0.6, 0.58, 0.54)
const C_HEDGE := Color(0.18, 0.4, 0.22)
const C_FLOWER_R := Color(0.86, 0.26, 0.24)
const C_FLOWER_Y := Color(0.94, 0.78, 0.28)
const C_FLOWER_P := Color(0.9, 0.52, 0.68)
const C_FLOWER_W := Color(0.94, 0.92, 0.86)
const C_WATER_POOL := Color(0.24, 0.55, 0.75)
const C_BLDG := Color(0.84, 0.82, 0.76)
const C_BLDG_WING := Color(0.78, 0.76, 0.7)
const C_BLDG_WIN := Color(0.22, 0.34, 0.48)
const C_ROOF := Color(0.34, 0.3, 0.28)
const C_ROAD := Color(0.24, 0.25, 0.28)
const PLAZA_FOUNTAIN_POS := Vector3(0.0, 0.0, -0.5)
const PLAZA_FLAG_CENTER := Vector3(0.0, 0.0, -3.6)
const PLAZA_FLAG_SIDE_L := Vector3(-0.5, 0.0, -3.72)
const PLAZA_FLAG_SIDE_R := Vector3(0.5, 0.0, -3.72)
# ---- v1.14 临江超市调色板（真实社区生鲜超市：暖木粮油 + 砖红零食 + 绿黄生鲜 + 蓝收银 + 紫防盗门）----
const C_SM_WALL := Color(0.72, 0.68, 0.6)
const C_SM_WALL_D := Color(0.6, 0.58, 0.52)
const C_SM_FLOOR := Color(0.6, 0.59, 0.56)
const C_SM_TILE := Color(0.48, 0.47, 0.45)
const C_SM_FRESH_FLOOR := Color(0.6, 0.59, 0.52)
const C_SM_CHECK_FLOOR := Color(0.4, 0.45, 0.49)
const C_SM_ENTRY_FLOOR := Color(0.36, 0.37, 0.4)
const C_SM_SLAB := Color(0.12, 0.11, 0.11)
const C_SM_SIDE := Color(0.45, 0.43, 0.4)
const C_SM_ASPHALT := Color(0.15, 0.16, 0.18)
const C_SM_WOOD := Color(0.46, 0.33, 0.21)
const C_SM_WOOD_D := Color(0.3, 0.21, 0.14)
const C_SM_SHELF := Color(0.79, 0.72, 0.6)
const C_SM_RED := Color(0.54, 0.2, 0.17)
const C_SM_RED_D := Color(0.38, 0.12, 0.1)
const C_SM_CREAM := Color(0.86, 0.8, 0.68)
const C_SM_ALUM := Color(0.6, 0.62, 0.64)
const C_SM_GLASS := Color(0.55, 0.78, 0.9)
const C_SM_PURPLE := Color(0.42, 0.24, 0.56)
const C_SM_ACCENT_GREEN := Color(0.26, 0.5, 0.3)
const C_SM_ACCENT_YELLOW := Color(0.76, 0.58, 0.18)
const SM_CAM_OFFSET := Vector3(0.0, 15.6, 8.4)
const SM_CAM_LOOK := Vector3(0.0, 0.7, 0.0)
const SM_CAM_ANCHOR := Vector3(0.0, 0.0, 0.45)
const C_WALL_H := 2.6          # 室内墙高 2.6m
const CUT_H := 1.05            # 镜头同侧剖切墙高 1.05m
const DOOR_H := 2.1            # 门板高 2.1m
const FRAME_H := 2.2           # 门框高 2.2m
const DOOR_W := 1.0

const LOC_CFG := {
	"supermarket": {
		# v1.14 临江超市重做：14m×9.5m 社区生鲜超市；固定沙盘机位，整店一屏可见
		"bgm": "bgm_town.mp3",
		"spawn": Vector3(0.0, 0.0, 2.7), "spawn_yaw": 180.0,
		"walk_bounds": Rect2(-6.55, -4.55, 13.1, 8.8),
		"cam_offset": Vector3(0.0, 15.6, 8.4), "cam_look_offset": Vector3(0.0, 0.7, 0.0),
		"exit_rect": Rect2(-1.0, 3.45, 2.0, 0.85),
		"exit_label": Vector3(-1.56, 1.36, 3.64),
		"action_kind": "buy_coffee", "action_pos": Vector3(0.0, 0.0, -3.55), "action_radius": 1.25,
		"npcs": [
			{"id": "npc_wang_jie", "model": "town_wang_jie", "pos": Vector3(-4.5, 0.0, 3.86), "yaw": 180.0},
			{"id": "npc_xu_clerk", "model": "town_xu_clerk", "pos": Vector3(3.0, 0.0, -3.15), "yaw": 180.0},
			{"id": "npc_liu_shen", "model": "town_liu_shen", "pos": Vector3(-2.62, 0.0, -2.65), "yaw": 90.0},
		],
	},
	"plaza": {
		# v1.13 市政广场重做：出生点在南入口中轴空地上（远离任何障碍），面向北侧市政大楼
		"bgm": "bgm_town.mp3",
		"spawn": Vector3(0.0, 0.0, 3.05), "spawn_yaw": 180.0,
		"walk_bounds": Rect2(-6.5, -4.5, 13.0, 9.2),
		"cam_offset": Vector3(0.0, 12.6, 7.8), "cam_look_offset": Vector3(0.0, 0.7, -1.5),
		"exit_rect": Rect2(-1.2, 4.15, 2.4, 0.9),
		"exit_label": Vector3(-1.95, 1.35, 4.55),
		# v2.4：广场动作从「散步」改为「套圈摊」（摊位在礼宾道西侧，运行期 _setup_v24_plaza_props 生成）
		"action_kind": "ring_toss", "action_pos": Vector3(-2.4, 0.0, 1.95), "action_radius": 1.35,
		"npcs": [
			{"id": "npc_chess_grandpa", "model": "town_chess_grandpa", "pos": Vector3(-4.5, 0.0, 2.15), "yaw": 180.0},
			{"id": "npc_lao_zhao", "model": "town_lao_zhao", "pos": Vector3(4.5, 0.0, 2.12), "yaw": 0.0},
			{"id": "npc_walk_aunt", "model": "town_walk_aunt", "pos": Vector3(2.1, 0.0, 1.35), "yaw": 205.0},
			{"id": "npc_grandpa_kid", "model": "town_grandpa_kid", "pos": Vector3(-2.4, 0.0, 3.35), "yaw": 35.0},
		],
	},
	"park": {
		"bgm": "bgm_town.mp3",
		# v1.13 修复：原出生点 (0,3.6) 落在南入口花坛的碰撞圈内导致完全卡死；花坛移到两侧，出生点前移
		"spawn": Vector3(0.0, 0.0, 2.9), "spawn_yaw": 180.0,
		"walk_bounds": Rect2(-6.4, -3.05, 12.8, 7.75),
		"cam_offset": Vector3(0.0, 13.0, 6.2), "cam_look_offset": Vector3(0.0, 0.7, -0.6),
		"exit_rect": Rect2(-1.2, 4.0, 2.4, 0.95),
		"exit_label": Vector3(-1.95, 1.35, 4.55),
		# v2.4：公园动作从「散步」改为「喂猫」（橘猫在长椅前，运行期 _setup_v24_park_cat 生成）
		"action_kind": "feed_cat", "action_pos": Vector3(-3.6, 0.0, 2.95), "action_radius": 1.3,
		"npcs": [
			{"id": "npc_fishing_grandpa", "model": "town_fishing_grandpa", "pos": Vector3(2.8, 0.0, -2.55), "yaw": 180.0},
			{"id": "npc_kite_aunt", "model": "town_kite_aunt", "pos": Vector3(-3.2, 0.0, -0.8), "yaw": 140.0},
			{"id": "npc_jog_uncle", "model": "town_jog_uncle", "pos": Vector3(-0.9, 0.0, 2.3), "yaw": 20.0},
		],
	},
	"school_walk": {
		"bgm": "bgm_town.mp3",
		"spawn": Vector3(0.0, 0.0, 6.2), "spawn_yaw": 180.0,
		"walk_bounds": Rect2(-1.5, -8.0, 3.0, 16.0),
		"cam_offset": Vector3(0.0, 12.8, 6.1), "cam_look_offset": Vector3(0.0, 0.7, -0.5),
		"exit_rect": Rect2(-1.15, 6.9, 2.3, 0.85),
		"exit_label": Vector3(0.95, 1.55, 7.2),
		"action_kind": "", "action_pos": Vector3.ZERO, "action_radius": 0.0,
		"npcs": [
			{"id": "npc_student_a", "model": "student_a", "pos": Vector3(0.55, 0.0, -1.6), "yaw": 170.0},
			{"id": "npc_student_b", "model": "student_b", "pos": Vector3(-0.45, 0.0, 1.4), "yaw": 15.0},
			{"id": "npc_student_c", "model": "student_c", "pos": Vector3(0.55, 0.0, 4.3), "yaw": 195.0},
		],
	},
}


func _cfg() -> Dictionary:
	return LOC_CFG.get(location_id, LOC_CFG["supermarket"])


func _ready() -> void:
	if baked:
		bind_baked()
		return
	var cfg := _cfg()
	player_model = "res://assets/models/characters/lin_zhou.glb"
	bgm = str(cfg.get("bgm", "bgm_town.mp3"))
	spawn_point = cfg.get("spawn", Vector3(0.0, 0.0, 2.3))
	spawn_yaw = float(cfg.get("spawn_yaw", 180.0))
	walk_bounds = cfg.get("walk_bounds", Rect2(-4.75, -3.1, 9.5, 6.9))
	cam_offset = cfg.get("cam_offset", Vector3(0.0, 12.6, 6.0))
	cam_look_offset = cfg.get("cam_look_offset", Vector3(0.0, 0.7, -0.6))
	add_env(Color(0.07, 0.08, 0.11), Color(1.0, 0.95, 0.88), 0.68)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, 48.0, 0.0)
	sun.light_energy = 0.55
	sun.light_color = Color(1.0, 0.95, 0.86)
	add_child(sun)
	match location_id:
		"supermarket":
			_build_supermarket()
		"plaza":
			_build_plaza()
		"park":
			_build_park()
		_:
			_build_school_walk()
	if not bake_skip_runtime:
		_setup_runtime()


## 烘焙场景加载后：绑定运行期 NPC（台词由 NpcDialogueDB 按日期解析）
func bind_baked() -> void:
	super.bind_baked()
	_setup_runtime()


func _setup_runtime() -> void:
	if location_id == "plaza":
		_setup_plaza_fx()
		_setup_v24_plaza_props()
	elif location_id == "supermarket":
		_setup_supermarket_fx()
	elif location_id == "park":
		_setup_v24_park_cat()
	if not npcs.is_empty():
		return
	var cfg := _cfg()
	for n_v in cfg.get("npcs", []):
		if not (n_v is Dictionary):
			continue
		var n: Dictionary = n_v
		var nid := str(n.get("id", ""))
		if nid == "":
			continue
		var model := str(n.get("model", "student_a"))
		add_npc(nid, Loc.char_name(nid), model, n.get("pos", Vector3.ZERO), float(n.get("yaw", 0.0)), 2.1, "")


## v1.13 广场运行期动效：国旗飘动 / 喷泉水柱 / 面摊热气 / 广场鸽啄食（烘焙场景加载后也由 _setup_runtime 生成）
func _process(delta: float) -> void:
	# v1.14 超市动效：冷柜灯带呼吸 + 促销摇摆牌（与广场动效互不影响）
	if _sm_fx_root != null and is_instance_valid(_sm_fx_root):
		_sm_fx_t += delta
		if _sm_fx_glow_mat != null:
			_sm_fx_glow_mat.emission_energy_multiplier = 0.34 + 0.18 * sin(_sm_fx_t * 1.9)
		for cv in _sm_fx_cards:
			var c: Dictionary = cv
			var cn := c.get("node") as Node3D
			if cn == null or not is_instance_valid(cn):
				continue
			var ph := float(c.get("phase", 0.0))
			var amp := float(c.get("amp", 0.1))
			cn.rotation.z = sin(_sm_fx_t * 1.65 + ph) * amp
			cn.rotation.x = sin(_sm_fx_t * 1.15 + ph * 1.7) * amp * 0.45
	if _plaza_fx_root == null or not is_instance_valid(_plaza_fx_root):
		return
	_plaza_t += delta
	for fv in _plaza_flags:
		var f: Dictionary = fv
		var segs: Array = f.get("segs", [])
		var phase := float(f.get("phase", 0.0))
		for i in segs.size():
			var seg := segs[i] as Node3D
			if seg == null or not is_instance_valid(seg):
				continue
			var k := float(i + 1) / float(maxi(1, segs.size()))
			seg.rotation.y = sin(_plaza_t * 2.3 - float(i) * 0.85 + phase) * 0.34 * k
			seg.rotation.z = cos(_plaza_t * 1.7 - float(i) * 0.7 + phase) * 0.06 * k
			seg.position.z = sin(_plaza_t * 2.7 - float(i) * 0.9 + phase) * 0.055 * k
			seg.position.y = f.get("base_y", 0.0) + sin(_plaza_t * 1.9 - float(i) * 0.6 + phase) * 0.018 * k
	for jv in _plaza_jets:
		var j: Dictionary = jv
		var jn := j.get("node") as Node3D
		if jn == null or not is_instance_valid(jn):
			continue
		var h := float(j.get("h", 0.42))
		var k2 := 0.72 + 0.28 * sin(_plaza_t * 3.1 + float(j.get("phase", 0.0)))
		jn.scale = Vector3(1.0, k2, 1.0)
		jn.position.y = 0.36 + h * k2 * 0.5
	for sv in _plaza_steam:
		var s: Dictionary = sv
		var sn := s.get("node") as Node3D
		if sn == null or not is_instance_valid(sn):
			continue
		var t := fmod(_plaza_t * 0.42 + float(s.get("phase", 0.0)), 1.0)
		var sc := 0.55 + t * 1.2
		sn.scale = Vector3(sc, sc, sc)
		sn.position.y = 1.16 + t * 0.95
		sn.position.x = float(s.get("base_x", 0.0)) + sin(t * 5.2 + float(s.get("phase", 0.0)) * 6.0) * 0.07
		if sn is MeshInstance3D:
			(sn as MeshInstance3D).transparency = clampf(t * 0.9, 0.0, 0.85)
	for pv in _plaza_pigeons:
		var p: Dictionary = pv
		var pn := p.get("node") as Node3D
		if pn == null or not is_instance_valid(pn):
			continue
		var base: Vector3 = p.get("base", Vector3.ZERO)
		var ph := float(p.get("phase", 0.0))
		var peck := maxf(0.0, sin(_plaza_t * 2.6 + ph))
		pn.position.y = base.y + peck * 0.012
		var hd := p.get("head") as Node3D
		if hd != null and is_instance_valid(hd):
			hd.position.y = float(p.get("head_y", 0.16)) - peck * 0.055
			hd.position.z = -0.13 - (peck * 0.03 if peck > 0.9 else 0.0)
		pn.rotation.y = float(p.get("yaw", 0.0)) + sin(_plaza_t * 0.7 + ph) * 0.16


func exit_rect() -> Rect2:
	return _cfg().get("exit_rect", Rect2(-1.0, 3.0, 2.0, 0.8))


func action_kind() -> String:
	return str(_cfg().get("action_kind", ""))


func action_pos() -> Vector3:
	return _cfg().get("action_pos", Vector3.ZERO)


func action_radius() -> float:
	return float(_cfg().get("action_radius", 0.0))


func place_name_key() -> String:
	return "place." + location_id + ".name"


# ================================================================ 通用搭建工具

func _box(pos: Vector3, size: Vector3, color: Color, emission := 0.0) -> void:
	if _data_only:
		return
	add_box(pos, size, color, emission)


func _solid(pos: Vector3, size: Vector3, color: Color) -> void:
	if _data_only:
		return
	add_solid_box(pos, size, color)


func _floor(rect: Rect2, color: Color, y := 0.0) -> void:
	if _data_only:
		return
	var c := rect.position + rect.size * 0.5
	add_plane(Vector3(c.x, y, c.y), rect.size, color)


func _slab(rect: Rect2) -> void:
	if _data_only:
		return
	var r := rect.grow(0.3)
	var c := r.position + r.size * 0.5
	add_box(Vector3(c.x, -0.085, c.y), Vector3(r.size.x, 0.15, r.size.y), C_BASE)


func _label(pos: Vector3, text: String, fsize := 40, color := Color(0.96, 0.97, 1.0), pixel := 0.01) -> void:
	if _data_only:
		return
	add_label(pos, text, fsize, color, pixel, true)


func _light(pos: Vector3, color := Color(1.0, 0.95, 0.86), energy := 0.85, light_range := 11.0) -> void:
	if _data_only:
		return
	add_omni(pos, color, energy, light_range)


## 室内墙（全高 2.6m，沿 x 方向 / 沿 z 方向）
func _wall_x(z: float, x0: float, x1: float, h := C_WALL_H, thick := 0.24, color := C_WALL_SHOP) -> void:
	if _data_only or x1 - x0 < 0.05:
		return
	add_solid_box(Vector3((x0 + x1) * 0.5, h * 0.5, z), Vector3(x1 - x0, h, thick), color)
	add_box(Vector3((x0 + x1) * 0.5, h + 0.03, z), Vector3(x1 - x0, 0.06, thick + 0.08), C_CAP)


func _wall_z(x: float, z0: float, z1: float, h := C_WALL_H, thick := 0.24, color := C_WALL_SHOP) -> void:
	if _data_only or z1 - z0 < 0.05:
		return
	add_solid_box(Vector3(x, h * 0.5, (z0 + z1) * 0.5), Vector3(thick, h, z1 - z0), color)
	add_box(Vector3(x, h + 0.03, (z0 + z1) * 0.5), Vector3(thick + 0.08, 0.06, z1 - z0), C_CAP)


func _tiles(rect: Rect2, step: float, along_z: bool, col := Color(0.5, 0.52, 0.56)) -> void:
	if _data_only:
		return
	if along_z:
		var x := rect.position.x + step
		while x < rect.position.x + rect.size.x - 0.15:
			add_plane(Vector3(x, 0.004, rect.position.y + rect.size.y * 0.5), Vector2(0.04, rect.size.y), col)
			x += step
	else:
		var z := rect.position.y + step
		while z < rect.position.y + rect.size.y - 0.15:
			add_plane(Vector3(rect.position.x + rect.size.x * 0.5, 0.004, z), Vector2(rect.size.x, 0.04), col)
			z += step


## 出口地垫 + 箭头 + 文字（触发离开）
func _exit_mat(rect: Rect2, text: String, dir: String, label_pos: Vector3) -> void:
	if _data_only:
		return
	var c := rect.position + rect.size * 0.5
	add_plane(Vector3(c.x, 0.012, c.y), Vector2(minf(rect.size.x, 2.0), minf(rect.size.y, 1.3)), C_MAT)
	_arrow(Vector3(c.x, 0.04, c.y), dir)
	add_label(label_pos, text, 34, Color(1.0, 0.9, 0.62), 0.009, true)


func _arrow(pos: Vector3, dir: String) -> void:
	var dirv := Vector3(0, 0, 1)
	match dir:
		"up":
			dirv = Vector3(0, 0, -1)
		"down":
			dirv = Vector3(0, 0, 1)
		"left":
			dirv = Vector3(-1, 0, 0)
		"right":
			dirv = Vector3(1, 0, 0)
	var base := Node3D.new()
	base.name = "ExitArrow"
	base.position = pos
	base.rotation.y = atan2(dirv.x, dirv.z)
	add_child(base)
	var mat := make_mat(C_ARROW, 0.85)
	var parts := [
		[Vector3(0.0, 0.0, -0.08), Vector3(0.18, 0.035, 0.78), 0.0],
		[Vector3(-0.15, 0.0, 0.18), Vector3(0.18, 0.035, 0.44), deg_to_rad(-135.0)],
		[Vector3(0.15, 0.0, 0.18), Vector3(0.18, 0.035, 0.44), deg_to_rad(135.0)],
	]
	for p in parts:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = p[1]
		mi.mesh = bm
		mi.material_override = mat
		mi.position = p[0]
		mi.rotation.y = p[2]
		base.add_child(mi)


func _tree(x: float, z: float, scale := 1.0) -> void:
	if _data_only:
		return
	_box(Vector3(x, 0.55 * scale, z), Vector3(0.36, 1.1 * scale, 0.36), C_TRUNK)
	_box(Vector3(x, 1.65 * scale, z), Vector3(1.5 * scale, 1.1 * scale, 1.5 * scale), C_TREE)
	_box(Vector3(x, 2.3 * scale, z), Vector3(1.0 * scale, 0.55 * scale, 1.0 * scale), Color(0.26, 0.52, 0.34))
	_box(Vector3(x - 0.55 * scale, 1.45 * scale, z + 0.3 * scale), Vector3(0.8 * scale, 0.65 * scale, 0.8 * scale), Color(0.22, 0.46, 0.3))


func _bench(pos: Vector3, along_z := false) -> void:
	if _data_only:
		return
	var s := Vector3(0.5, 0.1, 1.6) if along_z else Vector3(1.6, 0.1, 0.5)
	_solid(Vector3(pos.x, 0.42, pos.z), s, C_WOOD)
	_box(Vector3(pos.x, 0.3, pos.z), s * 0.9, C_WOOD_D)
	if along_z:
		_box(Vector3(pos.x + 0.24, 0.72, pos.z), Vector3(0.08, 0.5, 1.6), C_WOOD)
	else:
		_box(Vector3(pos.x, 0.72, pos.z - 0.24), Vector3(1.6, 0.5, 0.08), C_WOOD)


## 门（贴墙门板 + 门框 + 门牌；axis "z" 墙沿 z，face 朝走廊法线）
func _door_visual(pos: Vector3, axis: String, face: float, label: String, thick := 0.24) -> void:
	if _data_only:
		return
	var off := thick * 0.5 + 0.035
	var frame_off := thick * 0.5 + 0.04
	var half := DOOR_W * 0.5
	var post_w := 0.10
	if axis == "z":
		var dx := pos.x + face * off
		_box(Vector3(dx, DOOR_H * 0.5, pos.z), Vector3(0.06, DOOR_H, DOOR_W - 0.04), C_DOOR)
		_box(Vector3(dx + face * 0.034, DOOR_H * 0.5, pos.z), Vector3(0.02, DOOR_H - 0.34, DOOR_W - 0.24), C_DOOR_IN)
		_box(Vector3(dx + face * 0.05, 1.02, pos.z + 0.30), Vector3(0.05, 0.14, 0.06), Color(0.88, 0.78, 0.46))
		var fx := pos.x + face * frame_off
		_box(Vector3(fx, FRAME_H * 0.5, pos.z - half - post_w * 0.5), Vector3(0.12, FRAME_H, post_w), C_FRAME)
		_box(Vector3(fx, FRAME_H * 0.5, pos.z + half + post_w * 0.5), Vector3(0.12, FRAME_H, post_w), C_FRAME)
		_box(Vector3(fx, DOOR_H + 0.05, pos.z), Vector3(0.12, 0.10, DOOR_W + post_w * 2.0), C_FRAME)
		if label != "":
			_label(Vector3(fx + face * 0.06, 2.42, pos.z), label, 32, Color(0.96, 0.97, 1.0), 0.008)
	else:
		var dz := pos.z + face * off
		_box(Vector3(pos.x, DOOR_H * 0.5, dz), Vector3(DOOR_W - 0.04, DOOR_H, 0.06), C_DOOR)
		_box(Vector3(pos.x, DOOR_H * 0.5, dz + face * 0.034), Vector3(DOOR_W - 0.24, DOOR_H - 0.34, 0.02), C_DOOR_IN)
		_box(Vector3(pos.x + 0.30, 1.02, dz + face * 0.05), Vector3(0.06, 0.14, 0.05), Color(0.88, 0.78, 0.46))
		var fz := pos.z + face * frame_off
		_box(Vector3(pos.x - half - post_w * 0.5, FRAME_H * 0.5, fz), Vector3(post_w, FRAME_H, 0.12), C_FRAME)
		_box(Vector3(pos.x + half + post_w * 0.5, FRAME_H * 0.5, fz), Vector3(post_w, FRAME_H, 0.12), C_FRAME)
		_box(Vector3(pos.x, DOOR_H + 0.05, fz), Vector3(DOOR_W + post_w * 2.0, 0.10, 0.12), C_FRAME)
		if label != "":
			_label(Vector3(pos.x, 2.42, fz + face * 0.06), label, 32, Color(0.96, 0.97, 1.0), 0.008)


# ================================================================ 超市（v1.14 重做：临江社区生鲜超市，室内 x -7..7, z -5..4.5）
# 分区：西侧 3 排暖棕粮油/百货货架；中央 2 绿蔬菜 + 4 黄水果岛台；东侧 4 排砖红货架；
# 北墙米面粮油柜 + 乳品冷柜 + 咖啡·冲调 + 冷饮柜；东北角员工室/员工厕所（实心不可进）；
# 西南 L 形蓝面收银台；南侧正门自动玻璃门 + 紫色防盗门 + 购物车/购物篮 + 门前招牌/海报。

func _build_supermarket() -> void:
	if _data_only:
		return
	_sm_tune_env()
	# 固定沙盘机位：镜头锚在店铺中心，整店与门前招牌一屏可见（俯角约 60.6°）
	cam_offset = SM_CAM_OFFSET
	cam_look_offset = SM_CAM_LOOK
	if cam_anchor == null:
		var anchor := Node3D.new()
		anchor.name = "CamAnchor"
		anchor.position = SM_CAM_ANCHOR
		add_child(anchor)
		cam_anchor = anchor
	_sm_build_shell()
	_sm_build_north_fixtures()
	_sm_build_staff_block()
	_sm_build_west_shelves()
	_sm_build_produce()
	_sm_build_east_shelves()
	_sm_build_checkout()
	_sm_build_entrance()
	_sm_build_exterior()
	_sm_build_misc()
	_sm_build_lights()


## 超市环境光调暗（旧版偏亮；烘焙时修改会随 WorldEnvironment / DirectionalLight3D 一起保存）
func _sm_tune_env() -> void:
	for c in get_children():
		if c is WorldEnvironment:
			var we := c as WorldEnvironment
			if we.environment != null:
				we.environment.background_color = Color(0.055, 0.06, 0.08)
				we.environment.ambient_light_color = Color(1.0, 0.95, 0.88)
				we.environment.ambient_light_energy = 0.47
		elif c is DirectionalLight3D:
			var sun := c as DirectionalLight3D
			sun.light_energy = 0.22
			sun.light_color = Color(1.0, 0.93, 0.82)


## 超市专用搭建工具
func _sm_obstacle(rect: Rect2) -> void:
	if _data_only:
		return
	obstacles.append(rect)


func _sm_cyl(pos: Vector3, radius: float, height: float, color: Color, emission := 0.0, top_radius := -1.0, segs := 10) -> MeshInstance3D:
	if _data_only:
		return null
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius if top_radius < 0.0 else top_radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = segs
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = make_mat(color, emission)
	mi.position = pos
	add_child(mi)
	return mi


func _sm_sphere(pos: Vector3, radius: float, color: Color, emission := 0.0, segs := 8, rings := 4) -> MeshInstance3D:
	if _data_only:
		return null
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = segs
	sm.rings = rings
	mi.mesh = sm
	mi.material_override = make_mat(color, emission)
	mi.position = pos
	add_child(mi)
	return mi


func _sm_label_node(text: String, fsize: int, color: Color, pixel: float, outline := 12) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = font()
	l.font_size = fsize
	l.pixel_size = pixel
	l.modulate = color
	l.outline_size = outline
	l.outline_modulate = Color(0, 0, 0, 0.88)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	return l


## 超市专用 Label3D（字号 ≤32，像素字体最清晰；大招牌靠 pixel_size 放大）
func _sm_label_at(pos: Vector3, text: String, fsize := 32, color := Color(1.0, 1.0, 1.0), pixel := 0.008, outline := 12) -> void:
	if _data_only:
		return
	var l := _sm_label_node(text, fsize, color, pixel, outline)
	l.position = pos
	add_child(l)


## 建筑外壳：沙盘底 + 室外人行道/马路 + 室内地砖/分区色带 + 三面全高墙 + 南侧剖切墙
func _sm_build_shell() -> void:
	# 沙盘底座 + 室外地面
	_box(Vector3(0.0, -0.085, 0.15), Vector3(15.6, 0.15, 10.9), C_SM_SLAB)
	_floor(Rect2(-10.5, -6.5, 21.0, 14.0), C_SM_ASPHALT, -0.02)
	_floor(Rect2(-7.55, 4.62, 15.1, 0.96), C_SM_SIDE, 0.0)
	_box(Vector3(0.0, 0.025, 5.61), Vector3(15.2, 0.09, 0.12), Color(0.56, 0.54, 0.5))
	for fx in [-3.6, 3.6]:
		_box(Vector3(float(fx), 0.0, 6.65), Vector3(1.9, 0.015, 0.13), Color(0.82, 0.74, 0.38), 0.08)
	# 室内地面 + 分区色带
	_floor(Rect2(-7.0, -5.0, 14.0, 9.5), C_SM_FLOOR)
	_floor(Rect2(-2.72, -4.05, 5.44, 6.0), C_SM_FRESH_FLOOR, 0.002)
	_floor(Rect2(-6.72, 2.3, 4.42, 2.05), C_SM_CHECK_FLOOR, 0.002)
	_floor(Rect2(-1.45, 2.0, 2.9, 2.35), C_SM_ENTRY_FLOOR, 0.003)
	# 生鲜区绿色边线
	for bx in [-2.74, 2.74]:
		_floor(Rect2(float(bx) - 0.03, -4.05, 0.06, 6.0), C_SM_ACCENT_GREEN, 0.005)
	_floor(Rect2(-2.74, 1.95, 5.48, 0.06), C_SM_ACCENT_GREEN, 0.005)
	# 1.75m 地砖分缝
	_tiles(Rect2(-7.0, -5.0, 14.0, 9.5), 2.4, true, C_SM_TILE)
	_tiles(Rect2(-7.0, -5.0, 14.0, 9.5), 2.4, false, C_SM_TILE)
	# 三面全高墙（2.6m）+ 南侧镜头同侧剖切墙（1.05m，中间留 1.8m 自动门洞）
	_wall_x(-5.0, -7.12, 7.12, C_WALL_H, 0.24, C_SM_WALL)
	_wall_z(-7.0, -5.12, 4.62, C_WALL_H, 0.24, C_SM_WALL)
	_wall_z(7.0, -5.12, 4.62, C_WALL_H, 0.24, C_SM_WALL)
	_wall_x(4.5, -7.12, -0.9, CUT_H, 0.24, C_SM_WALL)
	_wall_x(4.5, 0.9, 7.12, CUT_H, 0.24, C_SM_WALL)
	# 墙裙与北墙绿色饰线
	_box(Vector3(-6.855, 0.45, -0.25), Vector3(0.04, 0.86, 9.2), Color(0.46, 0.34, 0.23))
	_box(Vector3(6.855, 0.45, -0.25), Vector3(0.04, 0.86, 9.2), Color(0.5, 0.26, 0.22))
	_box(Vector3(0.0, 2.53, -4.855), Vector3(13.9, 0.07, 0.035), C_SM_ACCENT_GREEN)


## 北墙靠墙设备：粮油柜 + 乳品冷柜 + 咖啡·冲调货架 + 冷饮柜
func _sm_build_north_fixtures() -> void:
	# 1) 米面粮油立柜（x -6.55..-4.55）
	_sm_obstacle(Rect2(-6.55, -4.88, 2.0, 0.58))
	_box(Vector3(-5.55, 0.07, -4.59), Vector3(2.04, 0.14, 0.52), C_SM_WOOD_D)
	_box(Vector3(-5.55, 0.98, -4.635), Vector3(2.0, 1.76, 0.41), Color(0.4, 0.28, 0.18))
	_box(Vector3(-5.55, 1.88, -4.63), Vector3(2.04, 0.06, 0.45), C_SM_WOOD)
	for py in [0.42, 0.86, 1.30]:
		_box(Vector3(-5.55, float(py), -4.42), Vector3(1.96, 0.045, 0.22), C_SM_SHELF)
	var rack_cols := [Color(0.88, 0.82, 0.66), Color(0.74, 0.56, 0.28), Color(0.42, 0.28, 0.16), Color(0.72, 0.3, 0.24), Color(0.36, 0.52, 0.32), Color(0.86, 0.68, 0.32), Color(0.56, 0.4, 0.24), Color(0.8, 0.34, 0.28)]
	var ys := [0.4425, 0.8825, 1.3225]
	for lv in 3:
		for i in 4:
			var bw := 0.32 + 0.04 * float((i + lv) % 2)
			var bh := 0.22 + 0.05 * float((i + lv) % 3)
			var px := -5.55 - 0.85 + 0.425 * (float(i) + 0.5)
			var pc: Color = rack_cols[(i * 2 + lv * 3) % rack_cols.size()]
			_box(Vector3(px, float(ys[lv]) + bh * 0.5, -4.34), Vector3(bw, bh, 0.11), pc)
	_box(Vector3(-5.55, 2.0, -4.42), Vector3(1.56, 0.26, 0.06), Color(0.2, 0.32, 0.22))
	_sm_label_at(Vector3(-5.55, 2.0, -4.36), "米面粮油", 28, Color(1.0, 0.94, 0.8), 0.008)
	# 2) 乳品冷柜（x -4.4..-2.05）
	_sm_cooler(-3.225, 2.35, "乳品冷饮", 3, Color(0.18, 0.34, 0.46))
	# 3) 咖啡·冲调货架（x -1.85..1.85；action_pos=(0,-3.55) 正对此处）
	_sm_coffee_shelf()
	# 4) 冷饮柜（x 2.05..3.6）
	_sm_cooler(2.825, 1.55, "冷饮", 2, Color(0.16, 0.3, 0.44))


## 冷柜：白色外框 + 冷色内胆 + 三层饮料块 + 玻璃门框/把手 + 冷光灯带 + 分类牌
func _sm_cooler(cx: float, w: float, title: String, bottles_n: int, accent: Color) -> void:
	if _data_only:
		return
	_sm_obstacle(Rect2(cx - w * 0.5, -4.88, w, 0.63))
	var frame_col := Color(0.8, 0.82, 0.84)
	_box(Vector3(cx, 0.98, -4.84), Vector3(w - 0.06, 1.78, 0.07), Color(0.16, 0.22, 0.28))
	_box(Vector3(cx, 1.88, -4.565), Vector3(w, 0.16, 0.62), frame_col)
	_box(Vector3(cx, 0.13, -4.565), Vector3(w, 0.26, 0.62), Color(0.7, 0.72, 0.75))
	for sx in [-1.0, 1.0]:
		_box(Vector3(cx + float(sx) * (w * 0.5 - 0.04), 1.0, -4.565), Vector3(0.08, 1.72, 0.6), frame_col)
	_box(Vector3(cx, 1.0, -4.58), Vector3(0.06, 1.58, 0.5), Color(0.74, 0.76, 0.78))
	var shelf_ys := [0.52, 0.92, 1.32]
	for sy in shelf_ys:
		_box(Vector3(cx, float(sy), -4.58), Vector3(w - 0.18, 0.035, 0.48), Color(0.72, 0.8, 0.86))
	var bottle_cols := [Color(0.86, 0.9, 0.94), Color(0.42, 0.68, 0.86), Color(0.42, 0.74, 0.52), Color(0.9, 0.62, 0.3), Color(0.82, 0.34, 0.3), Color(0.88, 0.82, 0.42)]
	var inner_w := w - 0.26
	var bw := inner_w / float(bottles_n) * 0.6
	for lv in 3:
		for i in bottles_n:
			var bh := 0.22 + 0.04 * float((i + lv) % 2)
			var bx := cx - inner_w * 0.5 + inner_w * (float(i) + 0.5) / float(bottles_n)
			var bc: Color = bottle_cols[(i * 2 + lv + int(absf(cx))) % bottle_cols.size()]
			_box(Vector3(bx, float(shelf_ys[lv]) + 0.018 + bh * 0.5, -4.46), Vector3(bw, bh, 0.12), bc)
	# 冷光灯带 + 把手 + 玻璃反光条
	_box(Vector3(cx, 1.79, -4.26), Vector3(w - 0.22, 0.035, 0.025), Color(0.72, 0.9, 1.0), 0.4)
	for hx in [-0.11, 0.11]:
		_box(Vector3(cx + float(hx), 0.98, -4.22), Vector3(0.045, 0.5, 0.06), Color(0.22, 0.24, 0.27))
	_box(Vector3(cx - w * 0.25, 1.0, -4.23), Vector3(0.05, 1.35, 0.02), Color(0.75, 0.92, 1.0), 0.22)
	# 顶部分类牌
	var hdr_w := minf(w - 0.2, 1.9)
	_box(Vector3(cx, 2.02, -4.34), Vector3(hdr_w, 0.28, 0.08), accent)
	_sm_label_at(Vector3(cx, 2.02, -4.27), title, 30, Color(0.93, 0.97, 1.0), 0.009)


## 咖啡·冲调货架（北墙中央，醒目咖啡陈列；买咖啡交互点在其前方）
func _sm_coffee_shelf() -> void:
	if _data_only:
		return
	_sm_obstacle(Rect2(-1.85, -4.88, 3.7, 0.58))
	_box(Vector3(0.0, 0.08, -4.58), Vector3(3.74, 0.16, 0.50), C_SM_WOOD_D)
	_box(Vector3(0.0, 0.87, -4.64), Vector3(3.7, 1.46, 0.42), Color(0.38, 0.26, 0.16))
	var shelf_ys := [0.44, 0.88, 1.30]
	for sy in shelf_ys:
		_box(Vector3(0.0, float(sy), -4.38), Vector3(3.64, 0.045, 0.22), C_SM_SHELF)
	var coffee_cols := [Color(0.28, 0.17, 0.1), Color(0.56, 0.34, 0.17), Color(0.86, 0.62, 0.26), Color(0.72, 0.24, 0.18), Color(0.88, 0.82, 0.68), Color(0.4, 0.26, 0.14), Color(0.24, 0.36, 0.22)]
	var yb := [0.4625, 0.9025, 1.3225]
	for lv in 3:
		for i in 6:
			var bw := 0.42 + 0.05 * float((i + lv) % 3)
			var bh := 0.2 + 0.05 * float((i * 2 + lv) % 3)
			var px := -1.65 + 0.55 * (float(i) + 0.5)
			var pc: Color = coffee_cols[(i * 2 + lv * 3) % coffee_cols.size()]
			_box(Vector3(px, float(yb[lv]) + bh * 0.5, -4.32), Vector3(bw, bh, 0.11), pc)
	# 咖啡·冲调大牌 + 两个醒目价签
	_box(Vector3(0.0, 1.86, -4.36), Vector3(2.4, 0.32, 0.07), Color(0.26, 0.15, 0.09))
	_sm_label_at(Vector3(0.0, 1.86, -4.28), "咖啡 · 冲调", 32, Color(1.0, 0.88, 0.62), 0.0095)
	_box(Vector3(1.18, 1.08, -4.255), Vector3(0.34, 0.22, 0.025), Color(0.74, 0.2, 0.16), 0.08)
	_box(Vector3(-1.22, 0.68, -4.255), Vector3(0.26, 0.17, 0.025), Color(0.95, 0.8, 0.3), 0.08)


## 东北角服务间：员工室 + 员工厕所（实心墙 + 门 + 门牌 + 锁牌，不可进入）
func _sm_build_staff_block() -> void:
	if _data_only:
		return
	_solid(Vector3(5.34, 1.25, -4.12), Vector3(3.08, 2.5, 1.52), C_SM_WALL_D)
	_box(Vector3(5.34, 2.54, -4.12), Vector3(3.18, 0.08, 1.62), C_CAP)
	_box(Vector3(5.34, 0.16, -3.335), Vector3(3.04, 0.28, 0.05), Color(0.36, 0.42, 0.38))
	_box(Vector3(5.34, 1.88, -3.335), Vector3(3.04, 0.12, 0.05), Color(0.36, 0.42, 0.38))
	for i in 2:
		var dx := 4.52 if i == 0 else 6.16
		var door_col := Color(0.76, 0.7, 0.58) if i == 0 else Color(0.64, 0.7, 0.68)
		# 门框（深木色）+ 门板 + 磨砂观察窗 + 把手 + 红色锁牌
		_box(Vector3(dx - 0.45, 0.99, -3.325), Vector3(0.07, 1.96, 0.08), Color(0.38, 0.35, 0.3))
		_box(Vector3(dx + 0.45, 0.99, -3.325), Vector3(0.07, 1.96, 0.08), Color(0.38, 0.35, 0.3))
		_box(Vector3(dx, 1.97, -3.325), Vector3(0.97, 0.08, 0.08), Color(0.38, 0.35, 0.3))
		_box(Vector3(dx, 0.97, -3.31), Vector3(0.82, 1.86, 0.05), door_col)
		_box(Vector3(dx, 1.38, -3.28), Vector3(0.36, 0.4, 0.02), Color(0.6, 0.78, 0.86), 0.14)
		_box(Vector3(dx - 0.28, 0.98, -3.27), Vector3(0.05, 0.16, 0.05), Color(0.8, 0.8, 0.74))
		_box(Vector3(dx + 0.26, 1.42, -3.28), Vector3(0.1, 0.14, 0.025), Color(0.78, 0.24, 0.18), 0.08)
	_sm_label_at(Vector3(4.52, 2.1, -3.06), "员工室\n非请勿入", 27, Color(1.0, 0.95, 0.84), 0.008)
	_sm_label_at(Vector3(6.16, 2.1, -3.06), "厕所\n只限员工", 27, Color(1.0, 0.95, 0.84), 0.008)


## 西侧 3 排暖棕货架（粮油调味 / 方便食品 / 日用百货）
func _sm_build_west_shelves() -> void:
	var cols := [
		[Color(0.34, 0.52, 0.3), Color(0.78, 0.64, 0.3), Color(0.72, 0.35, 0.26), Color(0.86, 0.82, 0.68), Color(0.4, 0.3, 0.22), Color(0.84, 0.56, 0.24)],
		[Color(0.8, 0.32, 0.24), Color(0.9, 0.66, 0.26), Color(0.88, 0.82, 0.62), Color(0.3, 0.58, 0.52), Color(0.66, 0.42, 0.28), Color(0.86, 0.48, 0.34)],
		[Color(0.32, 0.52, 0.72), Color(0.86, 0.84, 0.76), Color(0.76, 0.44, 0.56), Color(0.42, 0.64, 0.46), Color(0.64, 0.56, 0.78), Color(0.88, 0.72, 0.36)],
	]
	var titles := ["粮油调味", "方便食品", "日用百货"]
	var zs := [-2.55, -0.70, 1.15]
	for i in 3:
		var c: Array = cols[i]
		_sm_gondola(-5.025, float(zs[i]), 3.05, C_SM_WOOD, Color(0.3, 0.2, 0.12), str(titles[i]), c, 5, true)


## 东侧 4 排砖红货架（休闲零食 / 饮料冲调 / 酒水乳饮 / 日化洗护）
func _sm_build_east_shelves() -> void:
	var cols := [
		[Color(0.88, 0.4, 0.26), Color(0.92, 0.74, 0.3), Color(0.86, 0.3, 0.3), Color(0.34, 0.56, 0.78), Color(0.56, 0.74, 0.36), Color(0.9, 0.62, 0.36)],
		[Color(0.34, 0.6, 0.82), Color(0.44, 0.76, 0.66), Color(0.88, 0.56, 0.28), Color(0.84, 0.86, 0.84), Color(0.36, 0.48, 0.72), Color(0.76, 0.84, 0.44)],
		[Color(0.3, 0.42, 0.26), Color(0.56, 0.32, 0.2), Color(0.86, 0.72, 0.34), Color(0.88, 0.84, 0.76), Color(0.66, 0.22, 0.2), Color(0.52, 0.4, 0.3)],
		[Color(0.36, 0.62, 0.84), Color(0.86, 0.56, 0.68), Color(0.88, 0.86, 0.82), Color(0.42, 0.7, 0.52), Color(0.66, 0.54, 0.82), Color(0.9, 0.78, 0.4)],
	]
	var titles := ["休闲零食", "饮料冲调", "酒水乳饮", "日化洗护"]
	var zs := [-1.96, -0.31, 1.34, 2.99]
	for i in 4:
		var c: Array = cols[i]
		_sm_gondola(4.95, float(zs[i]), 2.8, C_SM_RED, C_SM_RED_D, str(titles[i]), c, 4, false)


## 一段双面货架（从南侧看到正面商品）：底座 + 柜体 + 三层搁板 + 彩色商品块 + 分类牌 + 促销价签
func _sm_gondola(cx: float, cz: float, length: float, body_col: Color, header_col: Color, header_text: String, colors: Array, n_items: int, warm: bool) -> void:
	if _data_only:
		return
	var depth := 0.52
	_sm_obstacle(Rect2(cx - length * 0.5, cz - depth * 0.5, length, depth))
	_box(Vector3(cx, 0.085, cz - 0.02), Vector3(length + 0.04, 0.17, 0.46), C_SM_WOOD_D if warm else C_SM_RED_D)
	_box(Vector3(cx, 0.7, cz - 0.07), Vector3(length, 1.1, 0.32), body_col)
	var plank_col := C_SM_SHELF if warm else Color(0.8, 0.75, 0.66)
	for py in [0.33, 0.72, 1.09]:
		_box(Vector3(cx, float(py), cz + 0.10), Vector3(length - 0.04, 0.045, 0.24), plank_col)
	var span := length - 0.34
	var pitch := span / float(maxi(1, n_items))
	var seed := int(absf(cx) * 10.0) % 5
	var ybs := [0.355, 0.745, 1.115]
	for lv in 3:
		for i in n_items:
			var bw := pitch * (0.7 + 0.1 * float((i + lv) % 3))
			var bh := 0.17 + 0.055 * float((i * 2 + lv) % 3)
			var px := cx - span * 0.5 + pitch * (float(i) + 0.5) + (0.025 if (i + lv) % 2 == 0 else -0.02)
			var pc: Color = colors[(i * 2 + lv * 3 + seed) % colors.size()]
			_box(Vector3(px, float(ybs[lv]) + bh * 0.5, cz + 0.18), Vector3(bw, bh, 0.11), pc)
	# 顶部分类牌（立在柜顶，牌面朝南；Label3D 广告牌朝镜头）
	var hdr_w := minf(length - 1.0, 1.8)
	_box(Vector3(cx, 1.45, cz - 0.05), Vector3(hdr_w, 0.3, 0.06), header_col)
	_sm_label_at(Vector3(cx, 1.45, cz + 0.27), header_text, 32, Color(1.0, 0.93, 0.78), 0.008)


## 中央生鲜岛台：2 个绿色蔬菜台（北排）+ 4 个黄色水果台（中排/南排），2 列 × 3 排
func _sm_build_produce() -> void:
	if _data_only:
		return
	var green_head := Color(0.16, 0.34, 0.2)
	var yellow_head := Color(0.44, 0.32, 0.1)
	var gaccent := Color(0.22, 0.46, 0.28)
	var yaccent := Color(0.72, 0.54, 0.16)
	_sm_produce_table(-1.45, -2.65, true, gaccent, green_head, "蔬菜", "¥1.5", [Color(0.3, 0.58, 0.28), Color(0.44, 0.68, 0.34), Color(0.26, 0.48, 0.22), Color(0.82, 0.84, 0.76), Color(0.5, 0.72, 0.36), Color(0.34, 0.6, 0.3)])
	_sm_produce_table(1.45, -2.65, true, gaccent, green_head, "蔬菜", "¥2.0", [Color(0.82, 0.3, 0.24), Color(0.44, 0.26, 0.52), Color(0.36, 0.62, 0.3), Color(0.9, 0.56, 0.26), Color(0.8, 0.32, 0.26), Color(0.48, 0.3, 0.56)])
	_sm_produce_table(-1.45, -0.65, false, yaccent, yellow_head, "水果", "¥3.5", [Color(0.82, 0.26, 0.22), Color(0.9, 0.74, 0.26), Color(0.6, 0.72, 0.3), Color(0.86, 0.34, 0.26), Color(0.92, 0.78, 0.3), Color(0.82, 0.3, 0.24)])
	_sm_produce_table(1.45, -0.65, false, yaccent, yellow_head, "水果", "¥2.5", [Color(0.92, 0.6, 0.2), Color(0.86, 0.42, 0.18), Color(0.94, 0.76, 0.3), Color(0.9, 0.5, 0.2), Color(0.94, 0.7, 0.26), Color(0.84, 0.4, 0.18)])
	_sm_produce_table(-1.45, 1.35, false, yaccent, yellow_head, "水果", "¥2.8", [Color(0.92, 0.82, 0.32), Color(0.86, 0.76, 0.24), Color(0.62, 0.68, 0.28), Color(0.9, 0.8, 0.3), Color(0.84, 0.74, 0.26), Color(0.7, 0.78, 0.34)])
	_sm_produce_table(1.45, 1.35, false, yaccent, yellow_head, "水果", "¥4.0", [Color(0.46, 0.28, 0.56), Color(0.6, 0.36, 0.68), Color(0.74, 0.82, 0.42), Color(0.52, 0.32, 0.62), Color(0.64, 0.42, 0.72), Color(0.62, 0.74, 0.4)])


## 生鲜岛台：木台 + 2 木托盘 + 6 个低模果蔬球 + 前侧分类牌/价格牌
func _sm_produce_table(cx: float, cz: float, is_green: bool, accent: Color, header_col: Color, title: String, price: String, produce: Array) -> void:
	if _data_only:
		return
	_sm_obstacle(Rect2(cx - 0.725, cz - 0.45, 1.45, 0.9))
	_box(Vector3(cx, 0.37, cz), Vector3(1.45, 0.68, 0.9), C_SM_WOOD)
	_box(Vector3(cx, 0.72, cz), Vector3(1.5, 0.06, 0.95), C_SM_CREAM)
	_box(Vector3(cx, 0.45, cz + 0.458), Vector3(1.28, 0.3, 0.035), accent)
	# 两个木托盘
	var tray_col := Color(0.62, 0.47, 0.3)
	for sx in [-0.34, 0.34]:
		_box(Vector3(cx + float(sx), 0.78, cz + 0.02), Vector3(0.64, 0.1, 0.7), tray_col)
	# 4 个低模果蔬（每盘 2 个，个头大一些）
	var offs := [[-0.44, -0.04], [-0.22, 0.1], [0.22, -0.04], [0.44, 0.1]]
	for i in 4:
		var off: Array = offs[i]
		var pr := 0.17 + 0.02 * float(i % 2)
		var pc: Color = produce[(i + (0 if is_green else 1)) % produce.size()]
		_sm_sphere(Vector3(cx + float(off[0]), 0.87 + pr * 0.55, cz + float(off[1])), pr, pc)
	# 前侧立牌（分类）+ 价格小黑板（朝南，保证可读）
	_box(Vector3(cx - 0.38, 0.91, cz + 0.39), Vector3(0.68, 0.32, 0.06), header_col)
	_sm_label_at(Vector3(cx - 0.38, 0.92, cz + 0.44), title, 32, Color(1.0, 0.94, 0.8), 0.0085)
	_box(Vector3(cx + 0.36, 0.47, cz + 0.48), Vector3(0.62, 0.22, 0.025), Color(0.15, 0.15, 0.15))
	_sm_label_at(Vector3(cx + 0.36, 0.47, cz + 0.51), price, 24, Color(1.0, 0.9, 0.55), 0.008)


## 西南 L 形收银台：蓝色前挡板 + 传送带 + 收银机 + 扫码枪 + 刷卡机 + 购物袋 + 烟糖小架 + 立牌
func _sm_build_checkout() -> void:
	if _data_only:
		return
	var top_col := Color(0.72, 0.6, 0.44)
	var front_col := Color(0.2, 0.4, 0.48)
	var front_dark := Color(0.14, 0.3, 0.37)
	# 主台（沿 x，z 2.79..3.41）+ 回折段（沿 z，3.39..4.14）；L 形围出西南收银区
	_solid(Vector3(-4.35, 0.46, 3.10), Vector3(3.5, 0.92, 0.62), front_dark)
	_solid(Vector3(-2.87, 0.46, 3.765), Vector3(0.58, 0.92, 0.75), front_dark)
	_box(Vector3(-4.35, 0.95, 3.10), Vector3(3.62, 0.06, 0.70), top_col)
	_box(Vector3(-2.87, 0.95, 3.765), Vector3(0.66, 0.06, 0.83), top_col)
	# 蓝色饰板（朝镜头一侧：主台南面 + 回折段东面）+ 踢脚
	_box(Vector3(-4.35, 0.5, 3.42), Vector3(3.36, 0.62, 0.03), front_col)
	_box(Vector3(-2.565, 0.5, 3.765), Vector3(0.03, 0.62, 0.70), front_col)
	_box(Vector3(-4.35, 0.07, 3.42), Vector3(3.5, 0.12, 0.04), Color(0.12, 0.13, 0.15))
	_box(Vector3(-2.565, 0.07, 3.765), Vector3(0.04, 0.12, 0.74), Color(0.12, 0.13, 0.15))
	# 传送带 + 带上的商品
	_box(Vector3(-5.05, 0.995, 2.98), Vector3(1.5, 0.025, 0.34), Color(0.16, 0.17, 0.2))
	_box(Vector3(-5.2, 1.1, 2.98), Vector3(0.26, 0.18, 0.22), Color(0.84, 0.44, 0.26))
	_box(Vector3(-4.85, 1.14, 2.96), Vector3(0.12, 0.26, 0.12), Color(0.34, 0.62, 0.42))
	# 收银机（底座 + 显示器 + 屏幕）
	_box(Vector3(-3.42, 1.06, 3.08), Vector3(0.42, 0.16, 0.34), Color(0.2, 0.22, 0.25))
	_box(Vector3(-3.42, 1.27, 3.08), Vector3(0.34, 0.26, 0.05), Color(0.16, 0.18, 0.21))
	_box(Vector3(-3.42, 1.28, 3.11), Vector3(0.27, 0.17, 0.012), Color(0.42, 0.76, 0.9), 0.35)
	# 扫码枪 + 刷卡机 + 购物袋
	_box(Vector3(-4.05, 1.02, 2.96), Vector3(0.2, 0.07, 0.16), Color(0.18, 0.19, 0.22))
	_box(Vector3(-4.05, 1.065, 2.94), Vector3(0.06, 0.02, 0.04), Color(0.95, 0.3, 0.25), 0.5)
	_box(Vector3(-4.55, 1.03, 3.02), Vector3(0.14, 0.09, 0.2), Color(0.18, 0.19, 0.22))
	_box(Vector3(-4.55, 1.085, 3.0), Vector3(0.09, 0.02, 0.07), Color(0.35, 0.85, 0.5), 0.35)
	_box(Vector3(-4.92, 1.02, 3.05), Vector3(0.28, 0.08, 0.3), Color(0.86, 0.88, 0.9))
	# 回折段上的烟糖/口香糖小架（2 排 3 列）
	_box(Vector3(-2.9, 1.24, 3.78), Vector3(0.28, 0.48, 0.62), Color(0.3, 0.22, 0.15))
	var pack_cols := [Color(0.86, 0.34, 0.28), Color(0.92, 0.76, 0.3), Color(0.36, 0.58, 0.8), Color(0.5, 0.74, 0.42), Color(0.86, 0.56, 0.68), Color(0.9, 0.86, 0.74)]
	for r in 2:
		for cidx in 2:
			var pc: Color = pack_cols[r * 3 + cidx]
			_box(Vector3(-2.745, 1.13 + float(r) * 0.19, 3.66 + float(cidx) * 0.22), Vector3(0.035, 0.14, 0.13), pc)
	# 收银台立牌（短杆 + 橙底招牌）
	_box(Vector3(-2.87, 1.53, 3.78), Vector3(0.04, 0.12, 0.04), Color(0.3, 0.28, 0.26))
	_box(Vector3(-2.87, 1.68, 3.78), Vector3(0.95, 0.26, 0.06), Color(0.68, 0.34, 0.16))
	_sm_label_at(Vector3(-2.87, 1.68, 3.85), "收银台", 30, Color(1.0, 0.94, 0.8), 0.008)


## 南侧正门：自动玻璃门 + 感应器 + 紫色防盗门 + 购物篮/购物车 + 出口地垫/箭头/标签
func _sm_build_entrance() -> void:
	if _data_only:
		return
	# 自动门：两侧铝框门柱 + 右柱顶部感应器/指示灯（顶梁放低做细，避免挡住出口箭头）
	for sx in [-0.9, 0.9]:
		_box(Vector3(float(sx), 1.0, 4.42), Vector3(0.12, 2.0, 0.2), C_SM_ALUM)
	_box(Vector3(0.82, 1.97, 4.36), Vector3(0.28, 0.09, 0.12), Color(0.18, 0.2, 0.23))
	_box(Vector3(0.91, 1.97, 4.295), Vector3(0.035, 0.035, 0.02), Color(0.35, 0.95, 0.55), 0.6)
	_box(Vector3(0.75, 1.97, 4.295), Vector3(0.035, 0.035, 0.02), Color(0.95, 0.35, 0.3), 0.45)
	# 两扇滑开停靠的自动玻璃门（窄幅，分列门洞两侧）
	for sx in [-1.18, 1.18]:
		_box(Vector3(float(sx), 0.98, 4.34), Vector3(0.44, 1.92, 0.04), C_SM_GLASS, 0.12)
		_box(Vector3(float(sx), 1.96, 4.34), Vector3(0.48, 0.045, 0.055), C_SM_ALUM)
		_box(Vector3(float(sx), 1.1, 4.315), Vector3(0.3, 0.06, 0.012), Color(0.86, 0.32, 0.24), 0.1)
	# 紫色防盗感应门（参考图紫色立柱）×2
	for gx in [-1.18, 1.18]:
		_solid(Vector3(float(gx), 0.45, 3.55), Vector3(0.16, 0.86, 0.36), C_SM_PURPLE)
		_box(Vector3(float(gx), 0.9, 3.55), Vector3(0.18, 0.08, 0.4), Color(0.18, 0.16, 0.22))
		var strip_x := float(gx) + (0.085 if float(gx) < 0.0 else -0.085)
		_box(Vector3(strip_x, 0.48, 3.55), Vector3(0.02, 0.56, 0.1), Color(0.78, 0.55, 0.96), 0.35)
	# 出口地垫 + 黄色箭头 + 清晰「离开 ↓」标签
	var er := exit_rect()
	var ec := er.position + er.size * 0.5
	_floor(Rect2(er.position.x + 0.06, er.position.y + 0.03, er.size.x - 0.12, er.size.y - 0.06), Color(0.14, 0.32, 0.36), 0.014)
	for bx in [-0.95, 0.95]:
		_box(Vector3(ec.x + float(bx), 0.02, ec.y), Vector3(0.05, 0.012, er.size.y - 0.08), Color(0.95, 0.82, 0.45), 0.12)
	_arrow(Vector3(ec.x, 0.05, ec.y - 0.08), "down")
	_sm_label_at(_cfg().get("exit_label", Vector3(-1.56, 1.36, 3.64)), "离开 ↓", 32, Color(1.0, 0.9, 0.62), 0.008)
	# 购物篮叠放（西侧，门洞与收银台回折段之间）
	var bask_x := -2.02
	var bask_z := 3.76
	_sm_obstacle(Rect2(bask_x - 0.25, bask_z - 0.19, 0.5, 0.38))
	for k in 4:
		var bcol := Color(0.72, 0.2, 0.17) if k % 2 == 0 else Color(0.18, 0.48, 0.54)
		_box(Vector3(bask_x, 0.2 + float(k) * 0.055, bask_z), Vector3(0.48, 0.045, 0.38), bcol)
	for bx2 in [-0.19, 0.19]:
		_box(Vector3(bask_x + float(bx2), 0.56, bask_z), Vector3(0.025, 0.24, 0.03), Color(0.88, 0.88, 0.86))
	_box(Vector3(bask_x, 0.69, bask_z), Vector3(0.42, 0.035, 0.035), Color(0.88, 0.88, 0.86))
	# 购物车列（东侧，2 辆并排）：金属篮 + 红色儿童座板/把手 + 靠背框 + 下层托板 + 轮轴
	_sm_obstacle(Rect2(1.46, 3.44, 0.94, 0.84))
	for cx in [1.7, 2.18]:
		var cz := 3.86
		_box(Vector3(float(cx), 0.71, cz), Vector3(0.4, 0.28, 0.7), Color(0.42, 0.58, 0.72))
		_box(Vector3(float(cx), 0.86, cz - 0.15), Vector3(0.28, 0.05, 0.16), Color(0.8, 0.28, 0.24))
		_box(Vector3(float(cx), 0.9, cz + 0.36), Vector3(0.42, 0.2, 0.05), Color(0.72, 0.76, 0.8))
		_box(Vector3(float(cx), 1.01, cz + 0.38), Vector3(0.44, 0.055, 0.06), Color(0.78, 0.26, 0.22))
		_box(Vector3(float(cx), 0.28, cz - 0.02), Vector3(0.34, 0.035, 0.58), Color(0.5, 0.54, 0.58))
		_box(Vector3(float(cx) - 0.18, 0.07, cz), Vector3(0.045, 0.12, 0.62), Color(0.16, 0.17, 0.19))
		_box(Vector3(float(cx) + 0.18, 0.07, cz), Vector3(0.045, 0.12, 0.62), Color(0.16, 0.17, 0.19))


## 门前室外：人行道/马路 + 「临江超市」招牌 + 营业时间/今日特价立牌 + 花盆
func _sm_build_exterior() -> void:
	if _data_only:
		return
	# 店前招牌（Label3D 在底板南侧朝镜头，不被底板遮挡；位于出口地垫下方不遮店内）
	_box(Vector3(0.0, 1.15, 5.18), Vector3(3.6, 1.6, 0.08), Color(0.56, 0.16, 0.13))
	_box(Vector3(0.0, 1.93, 5.18), Vector3(3.64, 0.05, 0.09), Color(0.86, 0.68, 0.34))
	for sx in [-1.55, 1.55]:
		_box(Vector3(float(sx), 0.2, 5.18), Vector3(0.09, 0.36, 0.09), Color(0.26, 0.24, 0.22))
	_sm_label_at(Vector3(0.0, 1.4, 5.27), "临江超市", 32, Color(1.0, 0.9, 0.68), 0.0145)
	# 营业时间牌（左）+ 今日特价 A 字板（右）；Label3D 在底板南侧
	var frame_col := Color(0.32, 0.3, 0.27)
	_box(Vector3(-2.75, 0.03, 5.16), Vector3(1.2, 0.06, 0.4), frame_col)
	_box(Vector3(-2.75, 0.9, 5.16), Vector3(1.12, 1.72, 0.08), Color(0.2, 0.36, 0.28))
	_box(Vector3(-2.75, 1.7, 5.16), Vector3(1.16, 0.1, 0.09), Color(0.84, 0.7, 0.36))
	_sm_label_at(Vector3(-2.75, 0.95, 5.25), "营业时间\n7:30-22:00", 24, Color(1.0, 0.94, 0.8), 0.011)
	_box(Vector3(2.75, 0.03, 5.16), Vector3(1.2, 0.06, 0.4), frame_col)
	_box(Vector3(2.75, 0.9, 5.16), Vector3(1.12, 1.72, 0.08), Color(0.52, 0.17, 0.13))
	_box(Vector3(2.75, 1.7, 5.16), Vector3(1.16, 0.1, 0.09), Color(0.84, 0.7, 0.36))
	_sm_label_at(Vector3(2.75, 0.95, 5.25), "今日特价\n鸡蛋 3.98元", 24, Color(1.0, 0.94, 0.8), 0.011)
	# 门口两盆绿植
	for px in [-4.65, 4.65]:
		_sm_cyl(Vector3(float(px), 0.18, 5.05), 0.22, 0.36, Color(0.32, 0.3, 0.28), 0.0, 0.26, 10)
		_sm_sphere(Vector3(float(px), 0.66, 5.05), 0.36, Color(0.3, 0.52, 0.32))


## 品牌招牌、海报、挂钟、摄像头、喇叭、灭火器、垃圾桶、促销堆头、理货纸箱
func _sm_build_misc() -> void:
	if _data_only:
		return
	# 北墙中央品牌招牌「临江超市」
	_box(Vector3(0.0, 2.35, -4.84), Vector3(3.6, 0.48, 0.08), Color(0.56, 0.16, 0.13))
	_box(Vector3(0.0, 2.585, -4.8), Vector3(3.64, 0.035, 0.09), Color(0.86, 0.68, 0.34))
	_box(Vector3(0.0, 2.115, -4.8), Vector3(3.64, 0.035, 0.09), Color(0.86, 0.68, 0.34))
	_sm_label_at(Vector3(0.0, 2.35, -4.74), "临江超市", 32, Color(1.0, 0.9, 0.68), 0.02)
	# 北墙两侧促销海报
	_box(Vector3(-5.55, 2.38, -4.83), Vector3(1.7, 0.34, 0.06), Color(0.62, 0.2, 0.15))
	_sm_label_at(Vector3(-5.55, 2.38, -4.77), "每日新鲜", 30, Color(1.0, 0.92, 0.76), 0.0085)
	_box(Vector3(3.05, 2.38, -4.83), Vector3(1.35, 0.34, 0.06), Color(0.16, 0.36, 0.52))
	_sm_label_at(Vector3(3.05, 2.38, -4.77), "会员招募", 30, Color(0.94, 0.97, 1.0), 0.0085)
	# 西墙挂钟（3 点）
	_sm_cyl(Vector3(-6.84, 2.12, 2.3), 0.27, 0.06, Color(0.26, 0.24, 0.22), 0.0, -1.0, 16).rotation_degrees = Vector3(0.0, 0.0, 90.0)
	_sm_cyl(Vector3(-6.81, 2.12, 2.3), 0.22, 0.03, Color(0.93, 0.91, 0.84), 0.0, -1.0, 16).rotation_degrees = Vector3(0.0, 0.0, 90.0)
	_box(Vector3(-6.785, 2.16, 2.3), Vector3(0.012, 0.16, 0.024), Color(0.12, 0.12, 0.14))
	_box(Vector3(-6.78, 2.12, 2.38), Vector3(0.012, 0.024, 0.18), Color(0.12, 0.12, 0.14))
	# 监控摄像头（西北角 + 东墙）
	_box(Vector3(-6.62, 2.42, -4.7), Vector3(0.2, 0.11, 0.14), Color(0.84, 0.84, 0.82))
	_box(Vector3(-6.54, 2.38, -4.64), Vector3(0.07, 0.07, 0.05), Color(0.16, 0.18, 0.22))
	_box(Vector3(-6.6, 2.4, -4.635), Vector3(0.03, 0.03, 0.02), Color(0.95, 0.3, 0.25), 0.6)
	# 广播喇叭 ×2
	_box(Vector3(-2.76, 2.42, -4.8), Vector3(0.24, 0.16, 0.1), Color(0.8, 0.8, 0.78))
	_box(Vector3(-3.44, 2.42, -4.8), Vector3(0.24, 0.16, 0.1), Color(0.8, 0.8, 0.78))
	# 灭火器（西南角）
	_sm_cyl(Vector3(-6.55, 0.26, 4.1), 0.1, 0.44, Color(0.78, 0.2, 0.16), 0.0, 0.08, 10)
	_box(Vector3(-6.55, 0.51, 4.1), Vector3(0.08, 0.08, 0.08), Color(0.16, 0.16, 0.18))
	_box(Vector3(-6.55, 0.44, 4.02), Vector3(0.05, 0.05, 0.18), Color(0.16, 0.16, 0.18))
	_sm_obstacle(Rect2(-6.68, 3.98, 0.26, 0.26))
	# 垃圾桶（西北角近收银区）
	_sm_cyl(Vector3(-6.42, 0.27, 2.26), 0.15, 0.54, Color(0.24, 0.26, 0.3), 0.0, 0.17, 10)
	_sm_obstacle(Rect2(-6.59, 2.09, 0.34, 0.34))
	# 东南角促销堆头（纸箱 + 商品 + 特价牌）
	_sm_obstacle(Rect2(5.98, 3.48, 0.78, 0.72))
	_box(Vector3(6.38, 0.22, 3.84), Vector3(0.72, 0.44, 0.66), Color(0.62, 0.5, 0.34))
	_box(Vector3(6.22, 0.55, 3.76), Vector3(0.2, 0.18, 0.22), Color(0.78, 0.3, 0.24))
	_box(Vector3(6.42, 0.55, 3.94), Vector3(0.2, 0.18, 0.22), Color(0.3, 0.52, 0.72))
	_box(Vector3(6.58, 0.55, 3.78), Vector3(0.2, 0.18, 0.22), Color(0.86, 0.72, 0.3))
	_box(Vector3(6.3, 0.72, 3.92), Vector3(0.04, 0.52, 0.04), Color(0.3, 0.28, 0.26))
	_box(Vector3(6.3, 1.08, 3.92), Vector3(0.66, 0.26, 0.05), Color(0.74, 0.2, 0.16))
	_sm_label_at(Vector3(6.3, 1.08, 3.99), "特价", 26, Color(1.0, 0.92, 0.72), 0.009)
	# 理货纸箱（小徐身旁，靠冷柜）
	_sm_obstacle(Rect2(2.15, -4.07, 0.59, 0.34))
	_box(Vector3(2.44, 0.19, -3.9), Vector3(0.56, 0.36, 0.32), Color(0.66, 0.53, 0.36))
	_box(Vector3(2.42, 0.52, -3.9), Vector3(0.44, 0.3, 0.28), Color(0.72, 0.58, 0.4))
	_box(Vector3(2.44, 0.2, -3.735), Vector3(0.56, 0.05, 0.015), Color(0.86, 0.8, 0.64))


## 灯光：暖白主光 + 收银暖光 + 咖啡暖光 + 冷柜冷光（旧版过亮，整体压低）
func _sm_build_lights() -> void:
	_light(Vector3(0.0, 2.35, -1.35), Color(1.0, 0.96, 0.88), 0.58, 8.5)
	_light(Vector3(-4.6, 2.35, -0.5), Color(1.0, 0.93, 0.82), 0.54, 7.0)
	_light(Vector3(4.8, 2.35, 0.5), Color(0.96, 0.96, 0.94), 0.54, 7.0)
	_light(Vector3(-4.4, 2.2, 3.0), Color(1.0, 0.9, 0.78), 0.58, 5.8)
	_light(Vector3(0.0, 2.2, 3.0), Color(1.0, 0.95, 0.86), 0.46, 5.0)
	_light(Vector3(0.0, 2.1, -3.85), Color(1.0, 0.88, 0.72), 0.42, 4.2)
	_light(Vector3(-3.225, 1.75, -3.85), Color(0.68, 0.86, 1.0), 0.4, 4.0)
	_light(Vector3(2.825, 1.75, -3.85), Color(0.68, 0.86, 1.0), 0.38, 3.8)


# ---------------------------------------------------------------- 超市运行期动效（不参与烘焙）

func _setup_supermarket_fx() -> void:
	if _data_only or _sm_fx_done or bake_skip_runtime:
		return
	_sm_fx_done = true
	_sm_fx_root = Node3D.new()
	_sm_fx_root.name = "SupermarketFx"
	add_child(_sm_fx_root)
	_sm_fx_cards.clear()
	# 冷柜灯带呼吸（叠加在烘焙冷柜顶部发光条上，纯视觉）
	_sm_fx_glow_mat = StandardMaterial3D.new()
	_sm_fx_glow_mat.albedo_color = Color(0.76, 0.92, 1.0)
	_sm_fx_glow_mat.emission_enabled = true
	_sm_fx_glow_mat.emission = Color(0.6, 0.86, 1.0)
	_sm_fx_glow_mat.emission_energy_multiplier = 0.42
	for gv in [[-3.225, 1.79, -4.24, 2.13], [2.825, 1.79, -4.24, 1.33]]:
		var gm := MeshInstance3D.new()
		var gb := BoxMesh.new()
		gb.size = Vector3(float(gv[3]), 0.045, 0.025)
		gm.mesh = gb
		gm.material_override = _sm_fx_glow_mat
		gm.position = Vector3(float(gv[0]), float(gv[1]), float(gv[2]))
		_sm_fx_root.add_child(gm)
	# 货架顶促销摇摆牌 ×3
	_sm_add_wobble_card(Vector3(-3.72, 1.26, -2.72), "特价", Color(0.78, 0.2, 0.16), 0.0, 0.13)
	_sm_add_wobble_card(Vector3(3.68, 1.26, -0.12), "新品", Color(0.88, 0.64, 0.18), 1.7, 0.12)
	_sm_add_wobble_card(Vector3(3.68, 1.26, 3.16), "热卖", Color(0.74, 0.22, 0.18), 3.1, 0.13)


func _sm_add_wobble_card(pos: Vector3, text: String, color: Color, phase: float, amp: float) -> void:
	if _sm_fx_root == null:
		return
	var pivot := Node3D.new()
	pivot.name = "PromoWobble"
	pivot.position = pos
	_sm_fx_root.add_child(pivot)
	var rod := MeshInstance3D.new()
	var rb := BoxMesh.new()
	rb.size = Vector3(0.018, 0.3, 0.018)
	rod.mesh = rb
	rod.material_override = make_mat(Color(0.3, 0.28, 0.26))
	rod.position = Vector3(0.0, 0.15, 0.0)
	pivot.add_child(rod)
	var card := MeshInstance3D.new()
	var cb := BoxMesh.new()
	cb.size = Vector3(0.44, 0.28, 0.03)
	card.mesh = cb
	card.material_override = make_mat(color, 0.1)
	card.position = Vector3(0.0, 0.39, 0.0)
	pivot.add_child(card)
	var l := _sm_label_node(text, 24, Color(1.0, 0.94, 0.8), 0.009)
	l.position = Vector3(0.0, 0.39, 0.035)
	pivot.add_child(l)
	_sm_fx_cards.append({"node": pivot, "phase": phase, "amp": amp})


# ================================================================ 广场（v1.13 市政广场重做）
# 参考中国城市市政府前广场范式：中轴对称（南入口 → 圆形地雕 → 中心喷泉 → 升旗台 → 市政大楼），
# 两侧对称花坛 + 树阵 + 宣传栏 + 双头宫灯，西侧石桌棋局、东侧老赵面摊、南侧街道/斑马线/公交站。

func _build_plaza() -> void:
	if _data_only:
		return
	# 基底 + 远景地面
	_slab(Rect2(-10.8, -9.6, 21.6, 18.4))
	_floor(Rect2(-11.6, -9.8, 23.2, 18.8), Color(0.3, 0.33, 0.31), -0.01)
	# 广场石材铺装（x -7.2..7.2, z -5.2..5.4）+ 1.2m 分缝
	_floor(Rect2(-7.2, -5.2, 14.4, 10.6), C_PLAZA_PAVE, 0.0)
	_tiles(Rect2(-7.2, -5.2, 14.4, 10.6), 1.2, true, Color(0.57, 0.56, 0.53))
	_tiles(Rect2(-7.2, -5.2, 14.4, 10.6), 1.2, false, Color(0.57, 0.56, 0.53))
	# 中轴礼宾道（南入口 → 旗台）+ 金边 + 横向分格
	_floor(Rect2(-1.5, -2.75, 3.0, 6.95), C_PLAZA_WARM, 0.006)
	for sx in [-1.5, 1.5]:
		_floor(Rect2(float(sx) - 0.035, -2.75, 0.07, 6.95), C_PLAZA_GOLD, 0.008)
	for i in 6:
		_floor(Rect2(-1.44, -2.1 + float(i) * 1.18, 2.88, 0.05), Color(0.58, 0.52, 0.43), 0.007)
	# 南入口圆形地雕（同心圆 + 四向金饰）
	_plaza_disc(0.0, 2.35, 1.22, 0.009, Color(0.74, 0.68, 0.57))
	_plaza_disc(0.0, 2.35, 0.96, 0.011, Color(0.58, 0.52, 0.42))
	_plaza_disc(0.0, 2.35, 0.66, 0.013, Color(0.8, 0.72, 0.57))
	for i in 4:
		var a := TAU * float(i) / 4.0 + PI * 0.25
		var d := _plaza_block(Vector3(cos(a) * 0.88, 0.016, 2.35 + sin(a) * 0.88), Vector3(0.3, 0.006, 0.3), C_PLAZA_GOLD, 0.06)
		if d != null:
			d.rotation.y = PI * 0.25
	# 北侧市政大楼 + 两翼配楼
	_plaza_city_hall()
	_plaza_backdrop_buildings()
	# （楼名/徽章高度与机位见上方 _plaza_city_hall 注释）
	# 南侧人行道 / 马路 / 斑马线 / 公交站 / 绿篱
	_plaza_south_street()
	# 中心喷泉（含圆形铺装纹样）
	_plaza_fountain()
	# 主旗台（三旗杆，旗面由 _setup_plaza_fx 生成）
	_plaza_flag_platform()
	# 东西对称花坛
	_plaza_flowerbed(-4.45, -1.35, 3.0, 1.7)
	_plaza_flowerbed(4.45, -1.35, 3.0, 1.7)
	# 两侧树阵（树池 + 低模球冠；绿 / 金桂 / 粉花交替）
	var tree_z := [-4.1, -2.1, -0.1, 1.9, 3.9]
	for i in tree_z.size():
		var tz := float(tree_z[i])
		var tone_l := "green"
		if i == 4:
			tone_l = "pink"
		elif i == 1:
			tone_l = "gold"
		var tone_r := "pink" if i == 4 else ("gold" if i == 3 else "green")
		_plaza_tree(-6.85, tz, 1.0, tone_l)
		_plaza_tree(6.85, tz, 1.0, tone_r)
	# 市政大厅两侧大树
	_plaza_tree(-6.45, -5.05, 1.15, "green")
	_plaza_tree(6.45, -5.05, 1.15, "green")
	# 北侧宣传栏（对称）+ 八景石柱（参考赣州黄金广场/长征广场的八景石雕柱，取一对做门面）
	_plaza_sign(-5.1, -4.15, "临江市民公约")
	_plaza_sign(5.1, -4.15, "文明城市 共建共享")
	_plaza_scenic_column(-3.35, -4.78)
	_plaza_scenic_column(3.35, -4.78)
	# 四盏双头宫灯式景观灯
	_plaza_lamp(-2.75, -2.8)
	_plaza_lamp(2.75, -2.8)
	_plaza_lamp(-2.75, 2.55)
	_plaza_lamp(2.75, 2.55)
	# 西侧：石桌棋局 + 长椅
	_plaza_chess()
	_plaza_bench(-3.7, 3.55)
	# 东侧：老赵面摊 + 长椅
	_plaza_noodle_stall()
	_plaza_bench(3.7, 3.55)
	# 入口两侧石花钵
	_plaza_urn(-2.15, 4.2)
	_plaza_urn(2.15, 4.2)
	# 出口地垫
	_exit_mat(exit_rect(), "离开 ↓", "down", _cfg().get("exit_label", Vector3(-1.95, 1.45, 4.55)))
	# 暖色补光（建筑立面）
	_light(Vector3(-3.8, 2.7, -4.4), Color(1.0, 0.92, 0.78), 0.45, 8.0)
	_light(Vector3(3.8, 2.7, -4.4), Color(1.0, 0.92, 0.78), 0.45, 8.0)


func _building_block(rect: Rect2, h: float, color: Color) -> void:
	if _data_only:
		return
	var c := rect.position + rect.size * 0.5
	add_box(Vector3(c.x, h * 0.5, c.y), Vector3(rect.size.x, h, rect.size.y), color)
	add_box(Vector3(c.x, h + 0.08, c.y), Vector3(rect.size.x + 0.2, 0.16, rect.size.y + 0.2), Color(0.3, 0.28, 0.3))
	# 窗格
	var cols := int(rect.size.x / 1.1)
	for i in cols:
		var wx := rect.position.x + 0.55 + float(i) * 1.1
		for lv in 2:
			add_box(Vector3(wx, 1.2 + float(lv) * 1.35, rect.position.y + rect.size.y + 0.02), Vector3(0.62, 0.7, 0.05), Color(0.2, 0.3, 0.42), 0.25)


func _planter(pos: Vector3, w: float, d: float) -> void:
	if _data_only:
		return
	_solid(Vector3(pos.x, 0.3, pos.z), Vector3(w, 0.6, d), Color(0.6, 0.56, 0.5))
	_box(Vector3(pos.x, 0.62, pos.z), Vector3(w - 0.2, 0.14, d - 0.2), Color(0.3, 0.52, 0.3))


func _lamp(pos: Vector3) -> void:
	if _data_only:
		return
	_box(Vector3(pos.x, 1.3, pos.z), Vector3(0.1, 2.6, 0.1), Color(0.26, 0.28, 0.32))
	_box(Vector3(pos.x, 2.65, pos.z), Vector3(0.34, 0.2, 0.34), Color(1.0, 0.9, 0.62), 1.2)


# ---------------------------------------------------------------- 广场专用低模搭建工具（v1.13）

func _plaza_block(pos: Vector3, size: Vector3, color: Color, emission := 0.0) -> MeshInstance3D:
	if _data_only:
		return null
	return add_box(pos, size, color, emission)


func _plaza_cyl(pos: Vector3, radius: float, height: float, color: Color, emission := 0.0, top_radius := -1.0, segs := 12) -> MeshInstance3D:
	if _data_only:
		return null
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius if top_radius < 0.0 else top_radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = segs
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = make_mat(color, emission)
	mi.position = pos
	add_child(mi)
	return mi


func _plaza_sphere(pos: Vector3, radius: float, color: Color, emission := 0.0) -> MeshInstance3D:
	if _data_only:
		return null
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 8
	sm.rings = 4
	mi.mesh = sm
	mi.material_override = make_mat(color, emission)
	mi.position = pos
	add_child(mi)
	return mi


func _plaza_disc(cx: float, cz: float, radius: float, y: float, color: Color, emission := 0.0) -> MeshInstance3D:
	return _plaza_cyl(Vector3(cx, y + 0.004, cz), radius, 0.008, color, emission, -1.0, 28)


func _plaza_obstacle(rect: Rect2) -> void:
	if _data_only:
		return
	obstacles.append(rect)


## 广场树：方形树池 + 圆柱树干 + 多球低模树冠（tone: green / gold / pink）
func _plaza_tree(x: float, z: float, s := 1.0, tone := "green") -> void:
	if _data_only:
		return
	var c1 := Color(0.22, 0.46, 0.28)
	var c2 := Color(0.29, 0.55, 0.34)
	var c3 := Color(0.18, 0.4, 0.25)
	if tone == "pink":
		c1 = Color(0.86, 0.58, 0.68)
		c2 = Color(0.94, 0.72, 0.8)
		c3 = Color(0.78, 0.48, 0.6)
	elif tone == "gold":
		c1 = Color(0.56, 0.58, 0.24)
		c2 = Color(0.68, 0.66, 0.3)
		c3 = Color(0.46, 0.5, 0.22)
	# 树池格栅 + 石框
	_plaza_block(Vector3(x, 0.012, z), Vector3(1.02 * s, 0.024, 1.02 * s), Color(0.2, 0.19, 0.18))
	_plaza_block(Vector3(x, 0.04, z - 0.52 * s), Vector3(1.15 * s, 0.08, 0.1 * s), C_CURB)
	_plaza_block(Vector3(x, 0.04, z + 0.52 * s), Vector3(1.15 * s, 0.08, 0.1 * s), C_CURB)
	_plaza_block(Vector3(x - 0.52 * s, 0.04, z), Vector3(0.1 * s, 0.08, 1.15 * s), C_CURB)
	_plaza_block(Vector3(x + 0.52 * s, 0.04, z), Vector3(0.1 * s, 0.08, 1.15 * s), C_CURB)
	# 树干 + 树冠
	_plaza_cyl(Vector3(x, 0.72 * s, z), 0.15 * s, 1.44 * s, C_TRUNK, 0.0, 0.11 * s, 8)
	_plaza_sphere(Vector3(x, 2.02 * s, z), 0.8 * s, c1)
	_plaza_sphere(Vector3(x - 0.52 * s, 1.76 * s, z + 0.26 * s), 0.56 * s, c2)
	_plaza_sphere(Vector3(x + 0.5 * s, 1.82 * s, z - 0.2 * s), 0.52 * s, c3)
	_plaza_sphere(Vector3(x + 0.06 * s, 2.52 * s, z + 0.04 * s), 0.48 * s, c2)


## 木条长椅（朝北，靠背在南侧）
func _plaza_bench(cx: float, cz: float) -> void:
	if _data_only:
		return
	for sx in [-0.58, 0.58]:
		_plaza_block(Vector3(cx + float(sx), 0.19, cz), Vector3(0.08, 0.38, 0.42), Color(0.24, 0.25, 0.28))
	for i in 3:
		_plaza_block(Vector3(cx, 0.43, cz - 0.15 + float(i) * 0.15), Vector3(1.5, 0.055, 0.12), C_WOOD)
	for i in 2:
		_plaza_block(Vector3(cx, 0.66 + float(i) * 0.18, cz + 0.25), Vector3(1.5, 0.12, 0.05), C_WOOD)
	for sx in [-0.66, 0.66]:
		_plaza_block(Vector3(cx + float(sx), 0.58, cz + 0.23), Vector3(0.06, 0.52, 0.06), Color(0.24, 0.25, 0.28))
	_plaza_obstacle(Rect2(cx - 0.78, cz - 0.28, 1.56, 0.62))


## 石花钵（入口两侧）
func _plaza_urn(cx: float, cz: float) -> void:
	if _data_only:
		return
	_plaza_cyl(Vector3(cx, 0.26, cz), 0.3, 0.52, C_STONE, 0.0, 0.34, 12)
	_plaza_cyl(Vector3(cx, 0.55, cz), 0.37, 0.1, C_PLAZA_LIGHT, 0.0, -1.0, 12)
	_plaza_sphere(Vector3(cx, 0.68, cz), 0.24, Color(0.24, 0.48, 0.28))
	_plaza_sphere(Vector3(cx - 0.14, 0.8, cz + 0.08), 0.12, C_FLOWER_R)
	_plaza_sphere(Vector3(cx + 0.14, 0.8, cz - 0.06), 0.12, C_FLOWER_Y)
	_plaza_sphere(Vector3(cx + 0.02, 0.88, cz + 0.1), 0.11, C_FLOWER_P)
	_plaza_sphere(Vector3(cx - 0.04, 0.82, cz - 0.16), 0.1, C_FLOWER_W)
	_plaza_obstacle(Rect2(cx - 0.3, cz - 0.3, 0.6, 0.6))


## 双头宫灯式景观灯（带暖色点光）
func _plaza_lamp(x: float, z: float) -> void:
	if _data_only:
		return
	_plaza_cyl(Vector3(x, 0.12, z), 0.2, 0.24, C_STONE_D, 0.0, 0.16, 12)
	_plaza_cyl(Vector3(x, 1.42, z), 0.055, 2.4, Color(0.22, 0.24, 0.28), 0.0, -1.0, 8)
	_plaza_cyl(Vector3(x, 0.52, z), 0.095, 0.1, C_PLAZA_GOLD, 0.2, -1.0, 10)
	_plaza_block(Vector3(x, 2.28, z), Vector3(0.9, 0.06, 0.06), Color(0.22, 0.24, 0.28))
	for sx in [-0.36, 0.36]:
		_plaza_block(Vector3(x + float(sx), 2.08, z), Vector3(0.2, 0.28, 0.2), Color(1.0, 0.86, 0.56), 1.25)
		_plaza_block(Vector3(x + float(sx), 2.25, z), Vector3(0.27, 0.06, 0.27), Color(0.2, 0.2, 0.22))
		_plaza_block(Vector3(x + float(sx), 1.92, z), Vector3(0.24, 0.04, 0.24), Color(0.2, 0.2, 0.22))
	_plaza_sphere(Vector3(x, 2.6, z), 0.08, C_PLAZA_GOLD, 0.25)
	_light(Vector3(x, 2.08, z), Color(1.0, 0.88, 0.62), 0.5, 7.5)
	_plaza_obstacle(Rect2(x - 0.16, z - 0.16, 0.32, 0.32))


## 文化宣传栏（双立柱 + 红框米色展板 + 彩色海报块 + 顶檐）
func _plaza_sign(cx: float, cz: float, title: String) -> void:
	if _data_only:
		return
	for sx in [-0.66, 0.66]:
		_plaza_block(Vector3(cx + float(sx), 0.82, cz), Vector3(0.08, 1.64, 0.1), Color(0.3, 0.2, 0.16))
	_plaza_block(Vector3(cx, 1.12, cz), Vector3(1.56, 1.02, 0.12), C_PLAZA_RED)
	_plaza_block(Vector3(cx, 1.12, cz + 0.07), Vector3(1.38, 0.84, 0.03), Color(0.94, 0.91, 0.82), 0.05)
	_plaza_block(Vector3(cx, 1.42, cz + 0.09), Vector3(1.16, 0.16, 0.02), Color(0.75, 0.22, 0.18))
	for i in 4:
		var pc := Color(0.82, 0.62, 0.38)
		if i == 1:
			pc = Color(0.45, 0.62, 0.78)
		elif i == 2:
			pc = Color(0.62, 0.74, 0.52)
		elif i == 3:
			pc = Color(0.8, 0.54, 0.44)
		_plaza_block(Vector3(cx - 0.42 + float(i) * 0.28, 1.16, cz + 0.09), Vector3(0.2, 0.26, 0.02), pc)
	_plaza_block(Vector3(cx, 0.92, cz + 0.09), Vector3(1.16, 0.05, 0.02), Color(0.42, 0.45, 0.5))
	_plaza_block(Vector3(cx, 0.84, cz + 0.09), Vector3(1.0, 0.04, 0.02), Color(0.55, 0.57, 0.6))
	_plaza_block(Vector3(cx, 1.67, cz), Vector3(1.76, 0.07, 0.26), Color(0.26, 0.27, 0.3))
	_plaza_block(Vector3(cx, 1.72, cz), Vector3(1.66, 0.04, 0.18), C_PLAZA_GOLD)
	_label(Vector3(cx, 1.42, cz + 0.13), title, 24, Color(1.0, 0.94, 0.78), 0.0062)
	_plaza_obstacle(Rect2(cx - 0.8, cz - 0.14, 1.6, 0.28))


## 八景石柱（市政广场门面对柱；柱身红/金浮雕带）
func _plaza_scenic_column(x: float, z: float) -> void:
	if _data_only:
		return
	_plaza_block(Vector3(x, 0.18, z), Vector3(0.56, 0.36, 0.56), C_STONE_D)
	_plaza_block(Vector3(x, 1.3, z), Vector3(0.36, 1.88, 0.36), C_STONE)
	_plaza_block(Vector3(x, 2.28, z), Vector3(0.48, 0.14, 0.48), C_PLAZA_LIGHT)
	_plaza_block(Vector3(x, 2.39, z), Vector3(0.32, 0.08, 0.32), C_PLAZA_GOLD, 0.12)
	_plaza_block(Vector3(x, 1.76, z + 0.19), Vector3(0.3, 0.12, 0.03), C_PLAZA_RED)
	_plaza_block(Vector3(x, 1.3, z + 0.19), Vector3(0.3, 0.12, 0.03), C_PLAZA_GOLD, 0.1)
	_plaza_block(Vector3(x, 0.84, z + 0.19), Vector3(0.3, 0.12, 0.03), C_PLAZA_RED)


## 模纹花坛（石路缘 + 修剪绿篱 + 两排对称花丛 + 中心修剪球）
func _plaza_flowerbed(cx: float, cz: float, w: float, d: float) -> void:
	if _data_only:
		return
	var x0 := cx - w * 0.5
	var x1 := cx + w * 0.5
	var z0 := cz - d * 0.5
	var z1 := cz + d * 0.5
	for zz in [z0, z1]:
		_plaza_block(Vector3(cx, 0.16, float(zz)), Vector3(w, 0.32, 0.16), C_CURB)
		_plaza_block(Vector3(cx, 0.33, float(zz)), Vector3(w + 0.06, 0.05, 0.22), C_PLAZA_LIGHT)
	for xx in [x0, x1]:
		_plaza_block(Vector3(float(xx), 0.16, cz), Vector3(0.16, 0.32, d), C_CURB)
		_plaza_block(Vector3(float(xx), 0.33, cz), Vector3(0.22, 0.05, d + 0.06), C_PLAZA_LIGHT)
	_plaza_block(Vector3(cx, 0.19, cz), Vector3(w - 0.3, 0.26, d - 0.3), Color(0.22, 0.36, 0.2))
	for zz in [cz - d * 0.5 + 0.32, cz + d * 0.5 - 0.32]:
		_plaza_block(Vector3(cx, 0.38, float(zz)), Vector3(w - 0.5, 0.2, 0.18), C_HEDGE)
	for xx in [cx - w * 0.5 + 0.32, cx + w * 0.5 - 0.32]:
		_plaza_block(Vector3(float(xx), 0.38, cz), Vector3(0.18, 0.2, d - 0.68), C_HEDGE)
	var fcols := [C_FLOWER_R, C_FLOWER_Y, C_FLOWER_P, C_FLOWER_W]
	for row in 2:
		var zoff := -0.24 if row == 0 else 0.24
		for col in 5:
			if col == 2:
				continue
			var xoff := -1.0 + float(col) * 0.5
			var c0: Color = fcols[(col + row) % fcols.size()]
			var c1: Color = fcols[(col + row + 2) % fcols.size()]
			_plaza_sphere(Vector3(cx + xoff, 0.46, cz + zoff), 0.155, c0)
			_plaza_sphere(Vector3(cx + xoff + 0.12, 0.44, cz + zoff - 0.08), 0.12, c1)
	_plaza_sphere(Vector3(cx, 0.68, cz), 0.28, Color(0.24, 0.48, 0.28))
	_plaza_sphere(Vector3(cx, 0.88, cz), 0.18, Color(0.3, 0.56, 0.32))
	_plaza_obstacle(Rect2(x0, z0, w, d))


## 市政大楼（北侧背景；位于可走范围之外）：中央主楼 + 两翼 + 台阶门廊 + 六柱 + 红字横幅 + 楼名 + 徽章
func _plaza_city_hall() -> void:
	if _data_only:
		return
	# 中央主楼（正立面 z=-5.40；高度按 52° 俯视机位压缩，保证屋顶/徽章/旗杆完整入画）
	_plaza_block(Vector3(0, 1.42, -6.55), Vector3(5.4, 2.84, 2.3), C_BLDG)
	_plaza_block(Vector3(0, 0.25, -6.55), Vector3(5.5, 0.5, 2.38), C_STONE_D)
	_plaza_block(Vector3(0, 2.88, -6.55), Vector3(5.72, 0.1, 2.52), C_PLAZA_LIGHT)
	_plaza_block(Vector3(0, 2.96, -6.6), Vector3(5.2, 0.07, 2.24), C_ROOF)
	# 两翼
	for sx in [-1.0, 1.0]:
		var fx := 4.15 * float(sx)
		_plaza_block(Vector3(fx, 1.15, -6.4), Vector3(2.9, 2.3, 2.0), C_BLDG_WING)
		_plaza_block(Vector3(fx, 0.22, -6.4), Vector3(3.0, 0.44, 2.08), C_STONE_D)
		_plaza_block(Vector3(fx, 2.34, -6.4), Vector3(3.06, 0.1, 2.14), C_PLAZA_LIGHT)
		_plaza_block(Vector3(fx, 2.42, -6.45), Vector3(2.76, 0.07, 1.9), C_ROOF)
		for ix in 3:
			var wx := fx - 0.9 + float(ix) * 0.9
			for iy in 2:
				var wy := 0.94 + float(iy) * 0.68
				_plaza_block(Vector3(wx, wy, -5.385), Vector3(0.56, 0.46, 0.05), C_BLDG_WIN, 0.22)
				_plaza_block(Vector3(wx, wy + 0.26, -5.36), Vector3(0.66, 0.05, 0.05), C_PLAZA_LIGHT)
				_plaza_block(Vector3(wx, wy, -5.36), Vector3(0.05, 0.46, 0.05), C_PLAZA_LIGHT)
		# 翼楼基座绿篱 + 花带
		_plaza_block(Vector3(fx, 0.32, -5.28), Vector3(2.2, 0.28, 0.32), C_HEDGE)
		for fi in 4:
			var fc := C_FLOWER_R if fi % 2 == 0 else C_FLOWER_Y
			_plaza_sphere(Vector3(fx - 0.78 + float(fi) * 0.52, 0.5, -5.26), 0.11, fc)
	# 中央入口玻璃门 + 红底金字横幅
	_plaza_block(Vector3(0, 0.98, -5.375), Vector3(2.3, 1.56, 0.05), Color(0.14, 0.22, 0.34), 0.25)
	for mx in [-0.55, 0.0, 0.55]:
		_plaza_block(Vector3(float(mx), 0.98, -5.34), Vector3(0.05, 1.56, 0.05), C_PLAZA_GOLD, 0.15)
	_plaza_block(Vector3(0, 1.78, -5.34), Vector3(2.5, 0.06, 0.06), C_PLAZA_LIGHT)
	_plaza_block(Vector3(0, 1.97, -5.35), Vector3(2.3, 0.26, 0.07), C_PLAZA_RED)
	_label(Vector3(0, 1.97, -5.3), "为人民服务", 25, Color(1.0, 0.9, 0.62), 0.007)
	# 门廊台阶 + 6 根圆柱 + 檐部 + 屋顶
	_plaza_block(Vector3(0, 0.11, -4.98), Vector3(5.6, 0.22, 0.9), C_STONE)
	_plaza_block(Vector3(0, 0.07, -4.55), Vector3(6.0, 0.14, 0.18), C_STONE_D)
	for ci in 6:
		var colx := -2.1 + float(ci) * 0.84
		_plaza_block(Vector3(colx, 0.31, -5.02), Vector3(0.26, 0.12, 0.26), C_PLAZA_LIGHT)
		_plaza_cyl(Vector3(colx, 1.16, -5.02), 0.105, 1.62, Color(0.92, 0.89, 0.82), 0.0, 0.09, 10)
		_plaza_block(Vector3(colx, 2.0, -5.02), Vector3(0.28, 0.09, 0.28), C_PLAZA_LIGHT)
	_plaza_block(Vector3(0, 2.24, -5.08), Vector3(5.3, 0.36, 0.86), C_PLAZA_LIGHT)
	_plaza_block(Vector3(0, 2.46, -5.12), Vector3(5.66, 0.1, 1.02), C_ROOF)
	_plaza_block(Vector3(0, 2.07, -4.66), Vector3(5.1, 0.035, 0.05), C_PLAZA_GOLD, 0.12)
	_label(Vector3(0, 2.25, -4.63), "临江市人民政府", 36, Color(1.0, 0.96, 0.84), 0.0092)
	# 屋顶中央徽章（红底金徽）
	_plaza_block(Vector3(0, 2.64, -5.28), Vector3(2.6, 0.42, 0.5), C_BLDG)
	var ring_disc := _plaza_cyl(Vector3(0, 2.64, -5.02), 0.33, 0.05, C_PLAZA_GOLD, 0.2, -1.0, 16)
	if ring_disc != null:
		ring_disc.rotation_degrees = Vector3(90, 0, 0)
	var red_disc := _plaza_cyl(Vector3(0, 2.64, -5.0), 0.27, 0.05, C_PLAZA_RED, 0.15, -1.0, 16)
	if red_disc != null:
		red_disc.rotation_degrees = Vector3(90, 0, 0)
	var star := _plaza_sphere(Vector3(0, 2.64, -4.96), 0.095, C_PLAZA_GOLD, 0.5)
	if star != null:
		star.scale = Vector3(1.0, 1.0, 0.45)


## 市政大楼两侧配楼（城市背景框景）
func _plaza_backdrop_buildings() -> void:
	if _data_only:
		return
	# 左：蓝灰色办公楼
	_plaza_block(Vector3(-8.75, 2.1, -6.1), Vector3(2.9, 4.2, 3.0), Color(0.46, 0.51, 0.6))
	_plaza_block(Vector3(-8.75, 4.24, -6.1), Vector3(3.06, 0.12, 3.16), C_ROOF)
	_plaza_block(Vector3(-8.2, 4.5, -6.4), Vector3(0.9, 0.4, 0.9), Color(0.34, 0.36, 0.4))
	for ix in 2:
		for iy in 3:
			var lx := -9.45 + float(ix) * 1.4
			var ly := 1.0 + float(iy) * 1.15
			_plaza_block(Vector3(lx, ly, -4.57), Vector3(0.72, 0.62, 0.05), Color(0.24, 0.36, 0.5), 0.35)
			_plaza_block(Vector3(lx, ly - 0.33, -4.54), Vector3(0.78, 0.05, 0.04), C_PLAZA_LIGHT)
	# 右：米灰色办公楼
	_plaza_block(Vector3(8.65, 1.85, -6.3), Vector3(2.7, 3.7, 2.8), Color(0.6, 0.56, 0.5))
	_plaza_block(Vector3(8.65, 3.74, -6.3), Vector3(2.86, 0.12, 2.96), C_ROOF)
	for ix in 2:
		for iy in 3:
			var rx := 7.95 + float(ix) * 1.4
			var ry := 0.95 + float(iy) * 1.02
			_plaza_block(Vector3(rx, ry, -4.87), Vector3(0.66, 0.56, 0.05), Color(0.28, 0.38, 0.5), 0.25)
			_plaza_block(Vector3(rx, ry - 0.3, -4.84), Vector3(0.72, 0.05, 0.04), C_PLAZA_LIGHT)


## 南侧人行道 / 马路 / 斑马线 / 公交站 / 绿篱 / 街道树
func _plaza_south_street() -> void:
	if _data_only:
		return
	_floor(Rect2(-8.6, 5.4, 17.2, 0.8), Color(0.62, 0.61, 0.58), 0.004)
	_plaza_block(Vector3(0.0, 0.06, 6.2), Vector3(17.2, 0.12, 0.14), C_STONE_D)
	_floor(Rect2(-9.4, 6.27, 18.8, 2.6), C_ROAD, 0.001)
	for i in 9:
		var dx := -8.0 + float(i) * 2.0
		if absf(dx) < 1.4:
			continue
		_plaza_block(Vector3(dx, 0.012, 7.55), Vector3(0.9, 0.01, 0.08), Color(0.88, 0.84, 0.66))
	for i in 5:
		_plaza_block(Vector3(-1.0 + float(i) * 0.5, 0.012, 7.55), Vector3(0.3, 0.01, 2.0), Color(0.88, 0.87, 0.82))
	for sx in [-1.0, 1.0]:
		_plaza_block(Vector3(4.75 * float(sx), 0.26, 5.3), Vector3(4.4, 0.52, 0.36), C_HEDGE)
		_plaza_block(Vector3(4.75 * float(sx), 0.53, 5.3), Vector3(4.5, 0.05, 0.44), Color(0.3, 0.55, 0.32))
	# 公交站牌 + 候车亭（东南角）
	_plaza_block(Vector3(5.9, 1.1, 5.75), Vector3(0.07, 2.2, 0.07), Color(0.3, 0.32, 0.36))
	_plaza_block(Vector3(5.9, 1.95, 5.75), Vector3(0.42, 0.34, 0.06), Color(0.22, 0.44, 0.72), 0.15)
	_label(Vector3(5.9, 1.95, 5.79), "公交", 20, Color(0.95, 0.97, 1.0), 0.006)
	_plaza_block(Vector3(4.35, 2.15, 5.7), Vector3(2.2, 0.08, 0.72), Color(0.3, 0.34, 0.4))
	for sx in [-0.95, 0.95]:
		_plaza_block(Vector3(4.35 + float(sx), 1.05, 5.45), Vector3(0.06, 2.1, 0.06), Color(0.36, 0.38, 0.42))
	_plaza_block(Vector3(4.35, 1.35, 6.0), Vector3(1.9, 0.08, 0.42), C_WOOD)
	for sx in [-0.75, 0.75]:
		_plaza_block(Vector3(4.35 + float(sx), 0.65, 6.0), Vector3(0.06, 1.3, 0.36), Color(0.3, 0.32, 0.36))
	# 街道树 + 路灯
	_plaza_tree(-6.5, 5.95, 0.9, "green")
	_plaza_tree(6.95, 5.98, 0.85, "pink")
	for sx in [-4.6, 2.8]:
		_plaza_block(Vector3(float(sx), 1.55, 5.72), Vector3(0.08, 3.1, 0.08), Color(0.24, 0.26, 0.3))
		_plaza_block(Vector3(float(sx), 3.12, 5.66), Vector3(0.3, 0.12, 0.46), Color(1.0, 0.88, 0.6), 1.0)


## 中心音乐喷泉：同心圆铺装 + 石池 + 金饰 + 双层水盘 + 金色镜环雕塑（水柱由运行期 FX 驱动）
func _plaza_fountain() -> void:
	if _data_only:
		return
	var cx := PLAZA_FOUNTAIN_POS.x
	var cz := PLAZA_FOUNTAIN_POS.z
	_plaza_disc(cx, cz, 2.62, 0.006, Color(0.76, 0.73, 0.67))
	_plaza_disc(cx, cz, 2.2, 0.008, Color(0.6, 0.58, 0.54))
	_plaza_disc(cx, cz, 1.78, 0.01, Color(0.78, 0.74, 0.65))
	for i in 8:
		var a := TAU * float(i) / 8.0
		var mi := _plaza_block(Vector3(cx + cos(a) * 1.97, 0.014, cz + sin(a) * 1.97), Vector3(0.62, 0.006, 0.075), C_PLAZA_GOLD, 0.08)
		if mi != null:
			mi.rotation.y = -a
	_plaza_cyl(Vector3(cx, 0.04, cz), 1.34, 0.08, C_STONE_D, 0.0, -1.0, 28)
	_plaza_cyl(Vector3(cx, 0.17, cz), 1.16, 0.3, C_STONE, 0.0, -1.0, 28)
	_plaza_cyl(Vector3(cx, 0.31, cz), 0.98, 0.06, C_WATER_POOL, 0.3, -1.0, 28)
	for i in 8:
		var a2 := TAU * float(i) / 8.0 + PI / 8.0
		_plaza_sphere(Vector3(cx + cos(a2) * 1.08, 0.345, cz + sin(a2) * 1.08), 0.055, C_PLAZA_GOLD, 0.25)
	_plaza_cyl(Vector3(cx, 0.55, cz), 0.32, 0.5, C_STONE, 0.0, 0.26, 16)
	_plaza_cyl(Vector3(cx, 0.86, cz), 0.5, 0.18, C_PLAZA_LIGHT, 0.0, 0.66, 16)
	_plaza_cyl(Vector3(cx, 1.12, cz), 0.16, 0.36, C_STONE, 0.0, 0.13, 12)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.22
	tm.outer_radius = 0.36
	tm.rings = 20
	tm.ring_segments = 10
	ring.mesh = tm
	ring.material_override = make_mat(C_PLAZA_GOLD, 0.5)
	ring.position = Vector3(cx, 1.62, cz)
	ring.rotation_degrees = Vector3(90, 0, 0)
	add_child(ring)
	for s in [[-0.07, 0.08, 0.16, -18.0], [0.09, -0.04, 0.22, 14.0]]:
		var sh := _plaza_block(Vector3(cx + float(s[0]), 1.62 + float(s[1]), cz), Vector3(0.1, float(s[2]), 0.06), Color(0.72, 0.9, 1.0), 0.75)
		if sh != null:
			sh.rotation_degrees = Vector3(0, 0, float(s[3]))
	_plaza_obstacle(Rect2(cx - 1.0, cz - 1.0, 2.0, 2.0))
	_light(Vector3(cx, 1.3, cz), Color(0.62, 0.85, 1.0), 0.55, 5.5)


## 主旗台：三层石台 + 三根旗杆（中央主旗杆 4.48m、两侧 3.54m）+ 金顶
func _plaza_flag_platform() -> void:
	if _data_only:
		return
	var cx := PLAZA_FLAG_CENTER.x
	var cz := PLAZA_FLAG_CENTER.z
	_plaza_block(Vector3(cx, 0.07, cz), Vector3(2.0, 0.14, 1.7), C_STONE_D)
	_plaza_block(Vector3(cx, 0.22, cz), Vector3(1.7, 0.16, 1.4), C_STONE)
	_plaza_block(Vector3(cx, 0.36, cz), Vector3(1.4, 0.12, 1.1), C_PLAZA_LIGHT)
	# 顶面金边
	_plaza_block(Vector3(cx, 0.43, cz - 0.55), Vector3(1.42, 0.02, 0.06), C_PLAZA_GOLD, 0.12)
	_plaza_block(Vector3(cx, 0.43, cz + 0.55), Vector3(1.42, 0.02, 0.06), C_PLAZA_GOLD, 0.12)
	_plaza_block(Vector3(cx - 0.7, 0.43, cz), Vector3(0.06, 0.02, 1.12), C_PLAZA_GOLD, 0.12)
	_plaza_block(Vector3(cx + 0.7, 0.43, cz), Vector3(0.06, 0.02, 1.12), C_PLAZA_GOLD, 0.12)
	# 南侧踏步
	_plaza_block(Vector3(cx, 0.05, cz + 0.86), Vector3(1.1, 0.1, 0.24), C_STONE)
	# 旗杆（高度按俯视机位收短，保证红旗完整入画）
	_plaza_cyl(Vector3(cx, 1.91, cz), 0.05, 3.02, Color(0.82, 0.84, 0.88), 0.1, -1.0, 10)
	_plaza_sphere(Vector3(cx, 3.46, cz), 0.075, C_PLAZA_GOLD, 0.35)
	for sx in [-1.0, 1.0]:
		var px := cx + 0.5 * float(sx)
		_plaza_cyl(Vector3(px, 1.52, cz - 0.12), 0.035, 2.22, Color(0.82, 0.84, 0.88), 0.1, -1.0, 8)
		_plaza_sphere(Vector3(px, 2.66, cz - 0.12), 0.055, C_PLAZA_GOLD, 0.35)
	_plaza_obstacle(Rect2(cx - 1.0, cz - 0.85, 2.0, 1.7))


## 西侧石桌棋局（石桌 + 棋盘 + 红黑棋子 + 两侧石凳）
func _plaza_chess() -> void:
	if _data_only:
		return
	var tx := -4.5
	var tz := 1.2
	_plaza_cyl(Vector3(tx, 0.34, tz), 0.26, 0.68, C_STONE, 0.0, 0.3, 12)
	_plaza_cyl(Vector3(tx, 0.72, tz), 0.46, 0.08, C_PLAZA_LIGHT, 0.0, -1.0, 16)
	_plaza_block(Vector3(tx, 0.77, tz), Vector3(0.64, 0.02, 0.64), Color(0.26, 0.28, 0.26))
	for i in 4:
		for j in 4:
			if (i + j) % 2 == 0:
				_plaza_block(Vector3(tx - 0.24 + float(i) * 0.16, 0.786, tz - 0.24 + float(j) * 0.16), Vector3(0.14, 0.006, 0.14), Color(0.64, 0.6, 0.46))
	_plaza_cyl(Vector3(tx - 0.16, 0.83, tz - 0.12), 0.055, 0.06, Color(0.84, 0.26, 0.22), 0.0, 0.045, 8)
	_plaza_cyl(Vector3(tx + 0.14, 0.83, tz + 0.2), 0.055, 0.06, Color(0.18, 0.2, 0.24), 0.0, 0.045, 8)
	_plaza_cyl(Vector3(tx + 0.2, 0.83, tz - 0.2), 0.055, 0.06, Color(0.84, 0.26, 0.22), 0.0, 0.045, 8)
	_plaza_cyl(Vector3(tx - 0.12, 0.83, tz + 0.22), 0.055, 0.06, Color(0.18, 0.2, 0.24), 0.0, 0.045, 8)
	_plaza_obstacle(Rect2(tx - 0.42, tz - 0.42, 0.84, 0.84))
	for sx in [-0.68, 0.68]:
		_plaza_cyl(Vector3(tx + float(sx), 0.22, tz), 0.17, 0.44, C_STONE_D, 0.0, 0.19, 10)
		_plaza_obstacle(Rect2(tx + float(sx) - 0.17, tz - 0.17, 0.34, 0.34))


## 东侧老赵面摊（推车 + 大锅 + 蒸笼 + 红白遮阳棚 + 招牌 + 小桌小凳）
func _plaza_noodle_stall() -> void:
	if _data_only:
		return
	var cx := 4.55
	var cz := 1.15
	_plaza_block(Vector3(cx, 0.45, cz), Vector3(1.9, 0.88, 0.78), C_WOOD)
	_plaza_block(Vector3(cx, 0.92, cz), Vector3(2.0, 0.08, 0.86), Color(0.68, 0.5, 0.34))
	_plaza_block(Vector3(cx, 0.3, cz + 0.42), Vector3(1.86, 0.16, 0.04), Color(0.36, 0.27, 0.18))
	for sx in [-0.72, 0.72]:
		var wl := _plaza_cyl(Vector3(cx + float(sx), 0.26, cz + 0.42), 0.24, 0.08, Color(0.16, 0.16, 0.18), 0.0, -1.0, 12)
		if wl != null:
			wl.rotation_degrees = Vector3(90, 0, 0)
	_plaza_cyl(Vector3(cx - 0.42, 1.02, cz), 0.3, 0.16, C_METAL, 0.0, 0.34, 14)
	_plaza_cyl(Vector3(cx - 0.42, 1.09, cz), 0.27, 0.03, Color(0.86, 0.74, 0.5), 0.05, -1.0, 14)
	_plaza_cyl(Vector3(cx + 0.18, 1.0, cz), 0.24, 0.14, Color(0.72, 0.54, 0.34), 0.0, 0.26, 12)
	_plaza_cyl(Vector3(cx + 0.55, 0.99, cz), 0.16, 0.1, Color(0.82, 0.84, 0.86), 0.0, -1.0, 12)
	# 遮阳棚（四杆 + 红白条纹顶 + 前檐）
	for sx in [-0.95, 0.95]:
		for sz in [-0.42, 0.42]:
			_plaza_block(Vector3(cx + float(sx), 1.28, cz + float(sz)), Vector3(0.05, 2.56, 0.05), Color(0.3, 0.24, 0.2))
	for i in 5:
		var sc := Color(0.82, 0.26, 0.22) if i % 2 == 0 else Color(0.94, 0.9, 0.82)
		_plaza_block(Vector3(cx - 0.8 + float(i) * 0.4, 2.6, cz), Vector3(0.4, 0.06, 1.05), sc)
	_plaza_block(Vector3(cx, 2.64, cz - 0.5), Vector3(2.0, 0.05, 0.1), Color(0.55, 0.18, 0.16))
	_plaza_block(Vector3(cx, 2.2, cz + 0.47), Vector3(1.5, 0.36, 0.06), Color(0.82, 0.24, 0.2))
	_label(Vector3(cx, 2.2, cz + 0.51), "老赵面摊", 28, Color(1.0, 0.94, 0.78), 0.0075)
	# 小桌 + 两只小凳
	var tx := 5.28
	var tz := 2.72
	_plaza_cyl(Vector3(tx, 0.36, tz), 0.08, 0.72, Color(0.3, 0.28, 0.26))
	_plaza_cyl(Vector3(tx, 0.74, tz), 0.42, 0.06, Color(0.62, 0.48, 0.32), 0.0, -1.0, 12)
	_plaza_obstacle(Rect2(tx - 0.4, tz - 0.4, 0.8, 0.8))
	for sz in [-0.55, 0.55]:
		_plaza_cyl(Vector3(tx, 0.22, tz + float(sz)), 0.15, 0.44, Color(0.5, 0.36, 0.24), 0.0, 0.17, 10)
		_plaza_obstacle(Rect2(tx - 0.15, tz + float(sz) - 0.15, 0.3, 0.3))
	_plaza_obstacle(Rect2(cx - 0.98, cz - 0.42, 1.96, 0.84))


# ---------------------------------------------------------------- 广场运行期动效（旗帜 / 喷泉 / 热气 / 鸽子）

func _setup_plaza_fx() -> void:
	if _data_only or _plaza_fx_done or bake_skip_runtime:
		return
	_plaza_fx_done = true
	_plaza_fx_root = Node3D.new()
	_plaza_fx_root.name = "PlazaFx"
	add_child(_plaza_fx_root)
	_plaza_flags.clear()
	_plaza_jets.clear()
	_plaza_steam.clear()
	_plaza_pigeons.clear()
	# 旗帜（旗面挂在旗杆顶部附近；主旗带五星）
	_add_plaza_flag(PLAZA_FLAG_CENTER, 3.16, 0.96, 0.58, 3, true, 0.0)
	_add_plaza_flag(PLAZA_FLAG_SIDE_L, 2.42, 0.64, 0.42, 2, false, 1.3)
	_add_plaza_flag(PLAZA_FLAG_SIDE_R, 2.42, 0.64, 0.42, 2, false, 2.4)
	# 喷泉水柱（半透明蓝白自发光圆柱）
	var jet_mat := StandardMaterial3D.new()
	jet_mat.albedo_color = Color(0.82, 0.94, 1.0, 0.72)
	jet_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	jet_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	jet_mat.emission_enabled = true
	jet_mat.emission = Color(0.62, 0.86, 1.0)
	jet_mat.emission_energy_multiplier = 0.8
	var fc := PLAZA_FOUNTAIN_POS
	for i in 8:
		var a := TAU * float(i) / 8.0
		var jm := CylinderMesh.new()
		jm.top_radius = 0.022
		jm.bottom_radius = 0.045
		jm.height = 0.42
		jm.radial_segments = 6
		jm.rings = 1
		var mi := MeshInstance3D.new()
		mi.mesh = jm
		mi.material_override = jet_mat
		mi.position = Vector3(fc.x + cos(a) * 0.68, 0.57, fc.z + sin(a) * 0.68)
		_plaza_fx_root.add_child(mi)
		_plaza_jets.append({"node": mi, "h": 0.42, "phase": float(i) * 0.8})
	# 面摊锅上热气
	var steam_mat := StandardMaterial3D.new()
	steam_mat.albedo_color = Color(0.94, 0.94, 0.96, 0.4)
	steam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	steam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 3:
		var sm := SphereMesh.new()
		sm.radius = 0.13
		sm.height = 0.22
		sm.radial_segments = 6
		sm.rings = 3
		var sp := MeshInstance3D.new()
		sp.mesh = sm
		sp.material_override = steam_mat
		sp.position = Vector3(4.13, 1.25, 1.15)
		_plaza_fx_root.add_child(sp)
		_plaza_steam.append({"node": sp, "phase": float(i) / 3.0, "base_x": 4.13})
	# 广场鸽（7 只，围在带孙子的爷爷脚边）
	var ppos := [Vector2(-1.35, 2.15), Vector2(-1.75, 2.35), Vector2(-2.15, 2.2), Vector2(-1.55, 2.65), Vector2(-2.35, 2.45), Vector2(-1.05, 2.45), Vector2(-1.9, 2.05)]
	var pyaw := [-25.0, 40.0, 120.0, -70.0, 15.0, 170.0, -140.0]
	for i in ppos.size():
		_add_plaza_pigeon(ppos[i], pyaw[i], float(i) * 0.9, i)


func _add_plaza_flag(pos_xz: Vector3, top_y: float, width: float, height: float, segs: int, star: bool, phase: float) -> void:
	if _plaza_fx_root == null:
		return
	var draw := Node3D.new()
	draw.name = "Flag"
	draw.position = Vector3(pos_xz.x, top_y, pos_xz.z)
	_plaza_fx_root.add_child(draw)
	var mat := make_mat(Color(0.82, 0.17, 0.14), 0.08)
	var star_mat := make_mat(Color(1.0, 0.85, 0.3), 0.4)
	var seg_w := width / float(segs)
	var segs_arr: Array = []
	for i in segs:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(seg_w + 0.012, height, 0.022)
		mi.mesh = bm
		mi.material_override = mat
		mi.position = Vector3(0.06 + seg_w * (float(i) + 0.5), -height * 0.5, 0.0)
		draw.add_child(mi)
		segs_arr.append(mi)
		if i == 0 and star:
			for sv in [[-0.05, 0.14, 0.32, 0.22], [0.24, 0.26, 0.14, 0.09], [0.31, 0.12, 0.14, 0.09], [0.24, -0.02, 0.14, 0.09], [0.1, -0.12, 0.14, 0.09]]:
				var st := MeshInstance3D.new()
				var sb := BoxMesh.new()
				sb.size = Vector3(seg_w * float(sv[2]), height * float(sv[3]), 0.012)
				st.mesh = sb
				st.material_override = star_mat
				st.position = Vector3(seg_w * float(sv[0]), height * float(sv[1]), 0.02)
				mi.add_child(st)
	_plaza_flags.append({"segs": segs_arr, "phase": phase, "base_y": -height * 0.5})


func _fx_box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, emission := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = make_mat(color, emission)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _add_plaza_pigeon(p2: Vector2, yaw_deg: float, phase: float, idx: int) -> void:
	if _plaza_fx_root == null:
		return
	var root := Node3D.new()
	root.position = Vector3(p2.x, 0.0, p2.y)
	_plaza_fx_root.add_child(root)
	var cols := [Color(0.93, 0.93, 0.91), Color(0.68, 0.72, 0.78), Color(0.93, 0.93, 0.91), Color(0.74, 0.66, 0.6)]
	var body_col: Color = cols[idx % cols.size()]
	_fx_box(root, Vector3(0.0, 0.085, 0.0), Vector3(0.16, 0.11, 0.26), body_col)
	_fx_box(root, Vector3(0.0, 0.085, 0.16), Vector3(0.1, 0.035, 0.13), Color(0.58, 0.62, 0.68))
	_fx_box(root, Vector3(-0.055, 0.03, 0.0), Vector3(0.02, 0.06, 0.02), Color(0.86, 0.48, 0.32))
	_fx_box(root, Vector3(0.055, 0.03, 0.0), Vector3(0.02, 0.06, 0.02), Color(0.86, 0.48, 0.32))
	var head := Node3D.new()
	head.position = Vector3(0.0, 0.16, -0.13)
	root.add_child(head)
	var head_col := Color(0.78, 0.82, 0.88) if idx % 4 != 3 else Color(0.72, 0.64, 0.58)
	_fx_box(head, Vector3.ZERO, Vector3(0.11, 0.11, 0.11), head_col)
	_fx_box(head, Vector3(0.0, -0.01, -0.075), Vector3(0.035, 0.035, 0.07), Color(0.95, 0.78, 0.3))
	root.rotation.y = deg_to_rad(yaw_deg)
	_plaza_pigeons.append({"node": root, "base": root.position, "phase": phase, "head": head, "head_y": 0.16, "yaw": deg_to_rad(yaw_deg)})


# ================================================================ 公园（露天：x -7..7, z -5..5；北侧 z<-3.3 为江面）

func _build_park() -> void:
	_slab(Rect2(-7.0, -3.4, 14.0, 8.4))
	_floor(Rect2(-7.0, -3.4, 14.0, 8.4), C_GRASS)
	# 江面 + 护栏（z=-3.4）
	_floor(Rect2(-7.0, -5.0, 14.0, 1.6), C_WATER, -0.02)
	_box(Vector3(0.0, -0.03, -4.2), Vector3(14.0, 0.04, 0.5), Color(0.34, 0.56, 0.74), 0.15)
	for i in 9:
		var rx := -6.4 + float(i) * 1.6
		_box(Vector3(rx, 0.5, -3.4), Vector3(0.08, 1.0, 0.08), Color(0.3, 0.3, 0.34))
	_box(Vector3(0.0, 0.98, -3.4), Vector3(13.6, 0.08, 0.1), Color(0.34, 0.34, 0.38))
	_box(Vector3(0.0, 0.6, -3.4), Vector3(13.6, 0.05, 0.06), Color(0.34, 0.34, 0.38))
	# 石板路：南入口 → 江边（竖）+ 横路
	_floor(Rect2(-1.1, -3.4, 2.2, 8.4), C_PATH, 0.006)
	_floor(Rect2(-7.0, 0.9, 14.0, 1.6), C_PATH, 0.006)
	# 树 / 长椅 / 路灯 / 花坛
	_tree(-5.2, -2.4, 1.05)
	_tree(5.4, -1.8, 1.0)
	_tree(-5.3, 2.8, 1.0)
	_tree(5.5, 3.0, 1.05)
	_tree(3.4, 2.2, 0.85)
	_bench(Vector3(-3.6, 0.0, 1.7), false)
	_bench(Vector3(3.9, 0.0, -2.2), true)
	_lamp(Vector3(-1.6, 0.0, 0.0))
	_lamp(Vector3(1.6, 0.0, 2.8))
	_lamp(Vector3(1.6, 0.0, -2.8))
	# v1.13 修复卡死：入口花坛从正中移到两侧，给出口留出 2.4m 宽通道（原方案花坛把出生点和出口一起堵死）
	_planter(Vector3(-3.05, 0.0, 4.05), 2.2, 0.6)
	_planter(Vector3(3.05, 0.0, 4.05), 2.2, 0.6)
	# 江边长椅旁的小水桶（钓鱼大爷的）
	_box(Vector3(3.5, 0.18, -2.8), Vector3(0.32, 0.36, 0.32), Color(0.34, 0.52, 0.62))
	_box(Vector3(3.5, 0.38, -2.8), Vector3(0.36, 0.04, 0.36), Color(0.5, 0.68, 0.78))
	_exit_mat(exit_rect(), "离开 ↓", "down", _cfg().get("exit_label", Vector3(0.0, 1.25, 4.55)))
	for p in [Vector3(-3.6, 2.8, -1.0), Vector3(3.4, 2.8, -0.6), Vector3(-3.2, 2.8, 2.8), Vector3(3.2, 2.8, 2.8)]:
		_light(p, Color(1.0, 0.95, 0.86), 0.7, 12.0)


# ================================================================ 教学楼走廊（白天；x -1.5..1.5, z -8..8；两侧墙全高 2.8m）

func _build_school_walk() -> void:
	_slab(Rect2(-1.5, -8.0, 3.0, 16.0))
	_floor(Rect2(-1.5, -8.0, 3.0, 16.0), Color(0.58, 0.61, 0.66))
	_tiles(Rect2(-1.5, -8.0, 3.0, 16.0), 2.0, false)
	# 两侧墙（南北走向，镜头在中间不遮挡）
	_wall_z(-1.5, -8.0, 8.0, 2.8, 0.16, C_WALL_SHOP)
	_wall_z(1.5, -8.0, 8.0, 2.8, 0.16, C_WALL_SHOP)
	_wall_x(-8.0, -1.58, 1.58, 2.8, 0.16, C_WALL_OUT)
	# 西墙窗（白天玻璃 + 窗框），在门之间
	for wz in [-6.4, -2.6, 0.6, 3.6]:
		_box(Vector3(-1.38, 1.75, wz), Vector3(0.04, 1.3, 1.5), C_GLASS, 0.55)
		_box(Vector3(-1.36, 1.75, wz), Vector3(0.05, 1.38, 0.07), Color(0.76, 0.8, 0.86))
		_box(Vector3(-1.36, 1.75, wz), Vector3(0.05, 0.07, 1.58), Color(0.76, 0.8, 0.86))
		_box(Vector3(-1.34, 1.06, wz), Vector3(0.14, 0.07, 1.66), Color(0.64, 0.66, 0.72))
	# 东墙教室门（3 扇，2.1m 门板 + 2.2m 门框）
	_door_visual(Vector3(1.5, 0.0, -5.2), "z", -1.0, "高一（1）班", 0.16)
	_door_visual(Vector3(1.5, 0.0, -0.6), "z", -1.0, "高一（2）班", 0.16)
	_door_visual(Vector3(1.5, 0.0, 3.4), "z", -1.0, "高一（3）班", 0.16)
	# 西墙教室门（2 扇）
	_door_visual(Vector3(-1.5, 0.0, -4.4), "z", 1.0, "高一（4）班", 0.16)
	_door_visual(Vector3(-1.5, 0.0, 2.0), "z", 1.0, "高一（5）班", 0.16)
	# 公告栏（东墙 z=-3.4）
	_box(Vector3(1.4, 1.45, -3.2), Vector3(0.05, 0.8, 1.6), Color(0.24, 0.38, 0.32))
	for i in 4:
		_box(Vector3(1.36, 1.45 + (0.12 if i % 2 == 0 else -0.1), -3.8 + float(i) * 0.4), Vector3(0.02, 0.42, 0.32), Color(0.92, 0.9, 0.82))
	# 北端窗户 + 标语
	_box(Vector3(0.0, 1.9, -7.9), Vector3(2.0, 1.1, 0.05), C_GLASS, 0.5)
	_label(Vector3(0.0, 2.62, -7.8), "临江二中 · 教学楼", 34, Color(0.96, 0.96, 1.0), 0.009)
	_exit_mat(exit_rect(), "离开 ↓", "down", _cfg().get("exit_label", Vector3(0.0, 1.25, 7.25)))
	for p in [Vector3(0.0, 2.55, -6.0), Vector3(0.0, 2.55, -1.5), Vector3(0.0, 2.55, 2.8), Vector3(0.0, 2.55, 6.2)]:
		_light(p, Color(1.0, 0.96, 0.9), 0.8, 10.0)


# ================================================================ v2.4 广场/公园运行期道具（不参与烘焙）
# 评审条目 12/14：广场套圈摊 + 世博横幅；公园橘猫（纯喂猫、无存档交互）。
# 烘焙场景 town_plaza.tscn / town_park.tscn 已在仓库里：这些节点统一在 _setup_runtime() 运行期生成，
# 不重新烘焙场景文件（烘焙工具 bake_skip_runtime=true 时会跳过）。

func _v24_label_node(pos: Vector3, text: String, fsize: int = 26, color: Color = Color(1, 1, 1), pixel: float = 0.0085) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Loc.font()
	l.font_size = fsize
	l.pixel_size = pixel
	l.modulate = color
	l.outline_size = 12
	l.outline_modulate = Color(0, 0, 0, 0.9)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = pos
	add_child(l)
	return l


## 广场：套圈摊（v2.5：ring_toss_stall.glb）+ 市政楼西翼世博横幅（expo_banner.glb）
## 摊位中心 (-2.4, 1.01)，正面朝南；障碍 Rect2(-3.3, 0.62, 1.8, 0.78) 与 LOC_CFG.plaza.action_pos(-2.4, 1.95) 配套（障碍矩形不变）
func _setup_v24_plaza_props() -> void:
	if _data_only or bake_skip_runtime or _v24_plaza_done:
		return
	_v24_plaza_done = true
	if get_node_or_null("RingTossStall") != null:
		return
	var marker := Node3D.new()
	marker.name = "RingTossStall"
	add_child(marker)
	var cx := -2.4
	var cz := 1.01
	_plaza_obstacle(Rect2(-3.3, 0.62, 1.8, 0.78))
	var stall_scene := _v25_prop_scene("ring_toss_stall.glb")
	if stall_scene != null:
		var stall := stall_scene.instantiate() as Node3D
		if stall != null:
			# GLB 2.90×2.28×1.55，原点底面中心、正面 +Z（朝南）；z 略向北移 0.07 让摊位前缘贴近旧位置
			stall.name = "StallModel"
			stall.position = Vector3(cx, 0.0, cz - 0.07)
			marker.add_child(stall)
			_v24_label_node(Vector3(cx, 1.82, cz + 0.54), Loc.t("town.ring_toss_sign"), 26, Color(1.0, 0.94, 0.78), 0.008)
			_light(Vector3(cx, 2.0, cz + 0.3), Color(1.0, 0.9, 0.72), 0.42, 4.6)
	else:
		# 兜底：旧盒子摊位（桌台 / 红布 / 条纹遮阳棚 / 招牌 / 木桩 + 竹圈 + 奖品样品）
		# ---- 桌台（木箱 + 台面 + 正面红布）
		_plaza_block(Vector3(cx, 0.45, cz), Vector3(1.8, 0.9, 0.78), C_WOOD)
		_plaza_block(Vector3(cx, 0.92, cz), Vector3(1.92, 0.08, 0.86), Color(0.68, 0.5, 0.34))
		_plaza_block(Vector3(cx, 0.34, cz + 0.42), Vector3(1.86, 0.6, 0.04), Color(0.8, 0.24, 0.2))
		_plaza_block(Vector3(cx, 0.34, cz + 0.45), Vector3(1.72, 0.46, 0.015), Color(0.92, 0.8, 0.56), 0.04)
		# ---- 遮阳棚（四根木杆 + 红白条纹顶 + 前沿红边）
		for sx in [-0.86, 0.86]:
			for sz in [-0.38, 0.38]:
				_plaza_block(Vector3(cx + float(sx), 1.05, cz + float(sz)), Vector3(0.05, 2.1, 0.05), Color(0.3, 0.24, 0.2))
		for i in 6:
			var sc := Color(0.82, 0.26, 0.22) if i % 2 == 0 else Color(0.94, 0.9, 0.82)
			_plaza_block(Vector3(cx - 0.75 + float(i) * 0.3, 2.13, cz), Vector3(0.3, 0.06, 1.0), sc)
		_plaza_block(Vector3(cx, 2.17, cz - 0.47), Vector3(1.86, 0.05, 0.08), Color(0.55, 0.18, 0.16))
		# 前沿招牌（套圈摊）
		_plaza_block(Vector3(cx, 1.8, cz + 0.46), Vector3(1.36, 0.28, 0.04), Color(0.82, 0.24, 0.2))
		_v24_label_node(Vector3(cx, 1.8, cz + 0.5), Loc.t("town.ring_toss_sign"), 26, Color(1.0, 0.94, 0.78), 0.008)
		# ---- 桌面：三根木桩 + 套中的竹圈 + 奖品样品（小熊 / 咖啡 / 镜币）
		var peg_xs := [-0.58, 0.0, 0.58]
		for i in peg_xs.size():
			var px := cx + float(peg_xs[i])
			_plaza_cyl(Vector3(px, 1.03, cz - 0.02), 0.034, 0.18, Color(0.44, 0.31, 0.2), 0.0, 0.026, 8)
			_plaza_cyl(Vector3(px, 1.12, cz - 0.02), 0.042, 0.03, Color(0.86, 0.72, 0.44), 0.1, -1.0, 8)
			var ring_cols := [Color(0.86, 0.3, 0.26), Color(0.94, 0.78, 0.3), Color(0.36, 0.66, 0.72)]
			var ring_col: Color = ring_cols[i % ring_cols.size()]
			_v24_ring(Vector3(px, 0.965, cz - 0.02), 0.095, 0.03, ring_col)
			if i == 1:
				_v24_ring(Vector3(px, 0.995, cz - 0.02), 0.095, 0.03, Color(0.9, 0.5, 0.28))
		# 奖品样品（桌面南侧：小熊 / 咖啡杯 / 镜币摞）
		_plaza_sphere(Vector3(cx - 0.8, 1.06, cz + 0.22), 0.105, Color(0.93, 0.55, 0.26))
		_plaza_sphere(Vector3(cx - 0.86, 1.15, cz + 0.2), 0.045, Color(0.85, 0.46, 0.2))
		_plaza_sphere(Vector3(cx - 0.74, 1.15, cz + 0.2), 0.045, Color(0.85, 0.46, 0.2))
		_plaza_sphere(Vector3(cx - 0.8, 1.03, cz + 0.31), 0.04, Color(0.98, 0.9, 0.76))
		_plaza_cyl(Vector3(cx + 0.82, 1.01, cz + 0.22), 0.05, 0.11, Color(0.9, 0.86, 0.76), 0.0, 0.058, 10)
		_plaza_cyl(Vector3(cx + 0.82, 1.07, cz + 0.22), 0.058, 0.025, Color(0.5, 0.34, 0.22), 0.0, -1.0, 10)
		_plaza_cyl(Vector3(cx + 0.94, 1.0, cz + 0.24), 0.062, 0.03, Color(0.92, 0.76, 0.3), 0.08, -1.0, 10)
		_plaza_cyl(Vector3(cx + 0.94, 1.035, cz + 0.24), 0.062, 0.03, Color(0.96, 0.82, 0.36), 0.08, -1.0, 10)
		_plaza_cyl(Vector3(cx + 0.94, 1.07, cz + 0.24), 0.062, 0.03, Color(0.98, 0.86, 0.42), 0.08, -1.0, 10)
		# 摊位灯泡（两串暖光小灯珠 + 一盏补光）
		for lx in [-0.62, 0.62]:
			_plaza_sphere(Vector3(cx + float(lx), 1.98, cz + 0.44), 0.05, Color(1.0, 0.88, 0.6), 1.1)
		_light(Vector3(cx, 2.0, cz + 0.3), Color(1.0, 0.9, 0.72), 0.42, 4.6)
	# ---- 世博横幅（v2.5：expo_banner.glb；布面中心本地 y=0.30 → position.y=1.36 对齐旧布面中心 1.66）
	var banner_scene := _v25_prop_scene("expo_banner.glb")
	var banner_done := false
	if banner_scene != null:
		var banner := banner_scene.instantiate() as Node3D
		if banner != null:
			banner.name = "ExpoBannerModel"
			banner.position = Vector3(0.0, 1.36, -2.72)
			add_child(banner)
			banner_done = true
	if not banner_done:
		_plaza_block(Vector3(0.0, 1.66, -2.72), Vector3(5.7, 0.44, 0.06), Color(0.78, 0.2, 0.16))
	_v24_label_node(Vector3(0.0, 1.66, -2.66), Loc.t("town.expo_banner"), 32, Color(1.0, 0.93, 0.7), 0.010)


## 桌面竹圈（TorusMesh 平放在桌面）
func _v24_ring(pos: Vector3, radius: float, tube: float, color: Color) -> void:
	if _data_only:
		return
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = maxf(0.01, radius - tube)
	tm.outer_radius = radius + tube
	tm.rings = 14
	tm.ring_segments = 6
	mi.mesh = tm
	mi.material_override = make_mat(color)
	mi.position = pos
	add_child(mi)


## 公园：长椅前的橘猫 + 小垫子 + 猫食盆（v2.5：park_cat.glb；action_pos=(-3.6, 2.95)；无存档点交互）
func _setup_v24_park_cat() -> void:
	if _data_only or bake_skip_runtime or _v24_park_done:
		return
	_v24_park_done = true
	if get_node_or_null("ParkCat") != null:
		return
	var root := Node3D.new()
	root.name = "ParkCat"
	root.position = Vector3(-3.6, 0.0, 2.3)
	root.rotation_degrees = Vector3(0.0, 168.0, 0.0)
	add_child(root)
	_plaza_obstacle(Rect2(-3.88, 2.02, 0.56, 0.56))
	var cat_scene := _v25_prop_scene("park_cat.glb")
	var cat_done := false
	if cat_scene != null:
		var cat := cat_scene.instantiate() as Node3D
		if cat != null:
			# GLB 0.915×0.465×0.884（含圆垫 + 橘猫 + 食盆），原点底面中心、正面 +Z（猫头朝 +Z）
			cat.name = "CatModel"
			root.add_child(cat)
			cat_done = true
	if not cat_done:
		# 兜底：旧几何（球体拼装橘猫 + 垫子 + 食盆）
		var c_orange := Color(0.92, 0.65, 0.34)
		var c_dark := Color(0.78, 0.48, 0.22)
		var c_cream := Color(0.98, 0.93, 0.82)
		# 小垫子 + 猫食盆（碗 + 猫粮）
		var rug := MeshInstance3D.new()
		var rug_mesh := CylinderMesh.new()
		rug_mesh.top_radius = 0.44
		rug_mesh.bottom_radius = 0.44
		rug_mesh.height = 0.02
		rug.mesh = rug_mesh
		rug.material_override = make_mat(Color(0.58, 0.44, 0.34))
		rug.position = Vector3(0.0, 0.011, 0.0)
		root.add_child(rug)
		var bowl := _v24_cyl(root, Vector3(0.36, 0.036, 0.18), 0.13, 0.085, 0.072, Color(0.32, 0.52, 0.62))
		if bowl != null:
			bowl.name = "FoodBowl"
		var food := _v24_cyl(root, Vector3(0.36, 0.075, 0.18), 0.1, 0.1, 0.02, Color(0.64, 0.46, 0.28))
		if food != null:
			food.name = "Food"
		# 橘猫（造型同学校中间花园小猫存档点：球体拼装；无项圈/无「喵～」气泡）
		_cat_ball(root, Vector3(0.0, 0.27, 0.0), 0.21, c_orange, Vector3(1.0, 1.15, 0.92))
		_cat_ball(root, Vector3(0.0, 0.29, 0.125), 0.125, c_cream, Vector3(0.95, 1.05, 0.55))
		_cat_ball(root, Vector3(0.0, 0.55, 0.05), 0.17, c_orange, Vector3(1.0, 0.95, 0.95))
		_cat_ball(root, Vector3(0.0, 0.50, 0.18), 0.075, c_cream, Vector3(1.25, 0.8, 0.75))
		_cat_cone(root, Vector3(-0.105, 0.69, 0.03), 0.072, 0.15, c_dark, Vector3(0.0, 0.0, 14.0))
		_cat_cone(root, Vector3(0.105, 0.69, 0.03), 0.072, 0.15, c_dark, Vector3(0.0, 0.0, -14.0))
		_cat_ball(root, Vector3(-0.075, 0.605, 0.182), 0.026, Color(0.08, 0.06, 0.06), Vector3(1.0, 1.0, 0.7))
		_cat_ball(root, Vector3(0.075, 0.605, 0.182), 0.026, Color(0.08, 0.06, 0.06), Vector3(1.0, 1.0, 0.7))
		_cat_ball(root, Vector3(0.0, 0.54, 0.232), 0.022, Color(0.95, 0.55, 0.55), Vector3(1.2, 0.8, 0.7))
		_cat_ball(root, Vector3(-0.095, 0.06, 0.135), 0.055, c_cream, Vector3(1.0, 0.75, 1.35))
		_cat_ball(root, Vector3(0.095, 0.06, 0.135), 0.055, c_cream, Vector3(1.0, 0.75, 1.35))
		_cat_ball(root, Vector3(0.17, 0.12, -0.16), 0.06, c_orange, Vector3(1.0, 0.9, 1.1))
		_cat_ball(root, Vector3(0.27, 0.17, -0.14), 0.05, c_orange, Vector3.ONE)
		_cat_ball(root, Vector3(0.34, 0.23, -0.09), 0.04, c_cream, Vector3.ONE)
	# 头顶小名牌
	_v24_label_node(Vector3(-3.6, 1.12, 2.3), Loc.t("town.park_cat_label"), 28, Color(1.0, 0.94, 0.72), 0.0068)


## v2.5 城镇道具 GLB 缓存（res://assets/models/props/<file>；缺失/失败缓存 false）
func _v25_prop_scene(file_name: String) -> PackedScene:
	var path := "res://assets/models/props/" + file_name
	if _v25_prop_cache.has(path):
		var cached: Variant = _v25_prop_cache[path]
		return cached as PackedScene if cached is PackedScene else null
	var ps: PackedScene = null
	if ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is PackedScene:
			ps = res as PackedScene
	_v25_prop_cache[path] = ps if ps != null else false
	return ps


func _v24_cyl(parent: Node3D, pos: Vector3, top_r: float, bottom_r: float, height: float, color: Color) -> MeshInstance3D:
	if _data_only:
		return null
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bottom_r
	cm.height = height
	cm.radial_segments = 12
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = make_mat(color)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _cat_ball(parent: Node3D, pos: Vector3, radius: float, color: Color, scale := Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 12
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = make_mat(color)
	mi.position = pos
	mi.scale = scale
	parent.add_child(mi)


func _cat_cone(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color, rot_deg := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 4
	mi.mesh = cm
	mi.material_override = make_mat(color)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
