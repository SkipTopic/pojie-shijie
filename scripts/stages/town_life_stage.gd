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
const C_WALL_H := 2.6          # 室内墙高 2.6m
const CUT_H := 1.05            # 镜头同侧剖切墙高 1.05m
const DOOR_H := 2.1            # 门板高 2.1m
const FRAME_H := 2.2           # 门框高 2.2m
const DOOR_W := 1.0

const LOC_CFG := {
	"supermarket": {
		"bgm": "bgm_town.mp3",
		"spawn": Vector3(0.0, 0.0, 2.3), "spawn_yaw": 180.0,
		"walk_bounds": Rect2(-4.75, -3.1, 9.5, 6.9),
		"cam_offset": Vector3(0.0, 12.6, 6.0), "cam_look_offset": Vector3(0.0, 0.7, -0.6),
		"exit_rect": Rect2(-1.15, 3.35, 2.3, 0.85),
		"exit_label": Vector3(-1.95, 1.35, 3.85),
		"action_kind": "buy_coffee", "action_pos": Vector3(2.4, 0.0, -2.1), "action_radius": 1.25,
		"npcs": [
			{"id": "npc_wang_jie", "model": "town_wang_jie", "pos": Vector3(3.7, 0.0, 2.2), "yaw": 180.0},
			{"id": "npc_xu_clerk", "model": "town_xu_clerk", "pos": Vector3(-3.4, 0.0, -2.0), "yaw": 170.0},
			{"id": "npc_liu_shen", "model": "town_liu_shen", "pos": Vector3(-2.4, 0.0, 3.5), "yaw": 180.0},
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
		"action_kind": "walk", "action_pos": Vector3(0.0, 0.0, 1.35), "action_radius": 1.35,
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
		"action_kind": "walk", "action_pos": Vector3(-3.4, 0.0, 0.95), "action_radius": 1.3,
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


# ================================================================ 超市（室内：x -5..5, z -3.4..4.0）

func _build_supermarket() -> void:
	_slab(Rect2(-5.0, -3.4, 10.0, 7.4))
	_floor(Rect2(-5.0, -3.4, 10.0, 7.4), C_FLOOR_SHOP)
	_tiles(Rect2(-5.0, -3.4, 10.0, 7.4), 1.25, true, Color(0.64, 0.66, 0.69))
	_tiles(Rect2(-5.0, -3.4, 10.0, 7.4), 1.25, false, Color(0.64, 0.66, 0.69))
	# 墙：北 / 西 / 东 全高 2.6m；南墙（镜头同侧）剖切 1.05m，中间留 2.4m 门口
	_wall_x(-3.4, -5.12, 5.12, C_WALL_H, 0.24, C_WALL_OUT)
	_wall_z(-5.0, -3.4, 4.0, C_WALL_H, 0.24, C_WALL_OUT)
	_wall_z(5.0, -3.4, 4.0, C_WALL_H, 0.24, C_WALL_OUT)
	_wall_x(4.0, -5.12, -1.2, CUT_H, 0.24, C_WALL_OUT)
	_wall_x(4.0, 1.2, 5.12, CUT_H, 0.24, C_WALL_OUT)
	_box(Vector3(-1.2, 1.1, 4.0), Vector3(0.14, 2.2, 0.26), C_FRAME)
	_box(Vector3(1.2, 1.1, 4.0), Vector3(0.14, 2.2, 0.26), C_FRAME)
	_box(Vector3(0.0, 2.24, 4.0), Vector3(2.54, 0.12, 0.26), C_FRAME)
	_label(Vector3(-2.7, 2.55, 3.88), "临江超市", 42, Color(1.0, 0.92, 0.66), 0.01)

	# 靠北墙的货架 + 冷柜（solid）
	_shelf_run(Vector3(-3.3, 0.0, -3.0), 2.6, ["#d86a5a", "#e8c05a", "#6aa8d8", "#7ac87a"])
	_shelf_run(Vector3(-0.4, 0.0, -3.0), 2.2, ["#e8a85a", "#c87ad8", "#5ac8b8", "#d8d05a"])
	_shelf_run(Vector3(2.5, 0.0, -3.0), 1.8, ["#8a5a3a", "#b87a4a", "#6a4a32", "#d8b88a"])
	# 冷柜（东墙北段）
	_solid(Vector3(4.45, 0.85, -2.9), Vector3(1.0, 1.7, 0.7), Color(0.82, 0.88, 0.92))
	_box(Vector3(4.45, 1.25, -2.53), Vector3(0.84, 0.9, 0.04), Color(0.55, 0.75, 0.9), 0.35)
	# 中岛货架
	_shelf_run(Vector3(-2.2, 0.0, -0.9), 2.8, ["#d85a5a", "#5a8ad8", "#e8c85a", "#5ac87a"])
	_shelf_run(Vector3(1.7, 0.0, -0.5), 2.2, ["#c85a8a", "#5ad8c8", "#e8a85a", "#8a7ad8"])
	# 收银台（东南）+ 收银机
	_solid(Vector3(3.6, 0.45, 1.45), Vector3(1.8, 0.9, 0.6), Color(0.56, 0.42, 0.3))
	_box(Vector3(3.6, 0.93, 1.45), Vector3(1.86, 0.06, 0.66), Color(0.66, 0.5, 0.36))
	_box(Vector3(4.0, 1.12, 1.42), Vector3(0.42, 0.32, 0.34), Color(0.24, 0.26, 0.3))
	_box(Vector3(4.0, 1.2, 1.24), Vector3(0.3, 0.16, 0.04), Color(0.5, 0.8, 0.9), 0.5)
	# 菜摊（西南）：木箱 + 蔬菜色块
	_solid(Vector3(-2.4, 0.28, 2.55), Vector3(1.8, 0.56, 0.9), C_WOOD)
	_box(Vector3(-2.4, 0.6, 2.55), Vector3(1.86, 0.08, 0.96), Color(0.62, 0.48, 0.32))
	for i in 5:
		var cx := -3.1 + float(i) * 0.35
		_box(Vector3(cx, 0.68, 2.45 + (0.08 if i % 2 == 0 else -0.06)), Vector3(0.26, 0.12, 0.24), [Color(0.36, 0.62, 0.3), Color(0.8, 0.36, 0.28), Color(0.9, 0.76, 0.3), Color(0.45, 0.66, 0.36), Color(0.75, 0.5, 0.3)][i])
	# 咖啡货架（买咖啡交互点 action_pos=(2.4,-2.1) 前）
	_box(Vector3(2.4, 1.42, -2.66), Vector3(0.9, 0.3, 0.06), Color(1.0, 0.86, 0.55), 0.4)
	_label(Vector3(2.4, 1.42, -2.58), "咖啡", 30, Color(0.24, 0.18, 0.12), 0.008)
	# 出口地垫（南门口）
	_exit_mat(exit_rect(), "离开 ↓", "down", _cfg().get("exit_label", Vector3(0.0, 1.25, 3.72)))
	for p in [Vector3(-2.5, 2.45, 1.0), Vector3(2.4, 2.45, 1.0), Vector3(-2.5, 2.45, -2.0), Vector3(2.4, 2.45, -2.0)]:
		_light(p, Color(1.0, 0.96, 0.9), 0.8, 9.0)


## 一段货架：solid 底座 + 多层彩色商品块
func _shelf_run(center: Vector3, width: float, colors: Array) -> void:
	if _data_only:
		return
	var depth := 0.55
	var h := 1.25
	_solid(Vector3(center.x, h * 0.5, center.z), Vector3(width, h, depth), C_SHELF)
	for lv in 3:
		var y := 0.32 + float(lv) * 0.36
		_box(Vector3(center.x, y, center.z + depth * 0.5 + 0.01), Vector3(width - 0.1, 0.04, 0.04), C_SHELF_D)
		var n := int(width / 0.3)
		for i in n:
			var bx := center.x - width * 0.5 + 0.2 + float(i) * 0.3
			var col := Color(str(colors[(i + lv) % colors.size()]))
			_box(Vector3(bx, y + 0.13, center.z + depth * 0.5 + 0.04), Vector3(0.2, 0.2, 0.1), col)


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
	_door_visual(Vector3(1.5, 0.0, -5.2), "z", -1.0, "高二（1）班", 0.16)
	_door_visual(Vector3(1.5, 0.0, -0.6), "z", -1.0, "高二（2）班", 0.16)
	_door_visual(Vector3(1.5, 0.0, 3.4), "z", -1.0, "高二（3）班", 0.16)
	# 西墙教室门（2 扇）
	_door_visual(Vector3(-1.5, 0.0, -4.4), "z", 1.0, "高二（4）班", 0.16)
	_door_visual(Vector3(-1.5, 0.0, 2.0), "z", 1.0, "高二（5）班", 0.16)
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
