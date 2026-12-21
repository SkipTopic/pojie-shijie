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
			{"id": "npc_liu_shen", "model": "town_liu_shen", "pos": Vector3(-2.4, 0.0, 3.1), "yaw": 180.0},
		],
	},
	"plaza": {
		"bgm": "bgm_town.mp3",
		"spawn": Vector3(0.0, 0.0, 3.4), "spawn_yaw": 180.0,
		"walk_bounds": Rect2(-6.4, -4.4, 12.8, 9.0),
		"cam_offset": Vector3(0.0, 13.0, 6.2), "cam_look_offset": Vector3(0.0, 0.7, -0.6),
		"exit_rect": Rect2(-1.15, 4.1, 2.3, 0.85),
		"exit_label": Vector3(-1.95, 1.35, 4.45),
		"action_kind": "walk", "action_pos": Vector3(0.4, 0.0, 0.3), "action_radius": 1.3,
		"npcs": [
			{"id": "npc_chess_grandpa", "model": "town_chess_grandpa", "pos": Vector3(-2.6, 0.0, 0.95), "yaw": 10.0},
			{"id": "npc_lao_zhao", "model": "town_lao_zhao", "pos": Vector3(3.2, 0.0, -0.6), "yaw": 180.0},
			{"id": "npc_walk_aunt", "model": "town_walk_aunt", "pos": Vector3(0.9, 0.0, 1.9), "yaw": 200.0},
			{"id": "npc_grandpa_kid", "model": "town_grandpa_kid", "pos": Vector3(-4.6, 0.0, 2.2), "yaw": 40.0},
		],
	},
	"park": {
		"bgm": "bgm_town.mp3",
		"spawn": Vector3(0.0, 0.0, 3.6), "spawn_yaw": 180.0,
		"walk_bounds": Rect2(-6.4, -3.05, 12.8, 7.75),
		"cam_offset": Vector3(0.0, 13.0, 6.2), "cam_look_offset": Vector3(0.0, 0.7, -0.6),
		"exit_rect": Rect2(-1.15, 4.2, 2.3, 0.85),
		"exit_label": Vector3(-1.95, 1.35, 4.55),
		"action_kind": "walk", "action_pos": Vector3(-3.4, 0.0, 1.5), "action_radius": 1.3,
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


# ================================================================ 广场（露天：x -7..7, z -5..5）

func _build_plaza() -> void:
	_slab(Rect2(-7.0, -5.0, 14.0, 10.0))
	_floor(Rect2(-7.0, -5.0, 14.0, 10.0), C_PAVE)
	# 广场中心圆形铺装（用两个同心方环近似）+ 中心花坛
	_floor(Rect2(-2.6, -2.4, 5.2, 5.2), Color(0.66, 0.62, 0.56), 0.004)
	_floor(Rect2(-1.8, -1.6, 3.6, 3.6), Color(0.72, 0.66, 0.56), 0.006)
	# 北侧两栋楼（背景，实心）
	_building_block(Rect2(-7.0, -6.6, 5.6, 1.8), 4.2, Color(0.42, 0.46, 0.56))
	_building_block(Rect2(1.4, -6.6, 5.6, 1.8), 5.0, Color(0.46, 0.44, 0.52))
	# 石桌棋局（西侧）
	_solid(Vector3(-2.6, 0.38, 0.55), Vector3(1.0, 0.76, 1.0), Color(0.62, 0.6, 0.56))
	_box(Vector3(-2.6, 0.78, 0.55), Vector3(1.1, 0.06, 1.1), Color(0.74, 0.72, 0.68))
	_box(Vector3(-2.6, 0.82, 0.55), Vector3(0.8, 0.02, 0.8), Color(0.32, 0.3, 0.28))
	_box(Vector3(-2.72, 0.85, 0.42), Vector3(0.1, 0.05, 0.1), Color(0.86, 0.3, 0.26))
	_box(Vector3(-2.46, 0.85, 0.66), Vector3(0.1, 0.05, 0.1), Color(0.2, 0.22, 0.26))
	# 石凳
	_solid(Vector3(-3.9, 0.24, 0.55), Vector3(0.5, 0.48, 1.2), Color(0.6, 0.58, 0.54))
	_solid(Vector3(-1.3, 0.24, 0.55), Vector3(0.5, 0.48, 1.2), Color(0.6, 0.58, 0.54))
	# 面摊（东侧）：推车 + 锅 + 招牌 + 小桌
	_solid(Vector3(3.9, 0.45, -0.6), Vector3(1.7, 0.9, 0.8), Color(0.56, 0.42, 0.3))
	_box(Vector3(3.9, 0.93, -0.6), Vector3(1.78, 0.06, 0.86), Color(0.66, 0.5, 0.36))
	_box(Vector3(3.5, 1.06, -0.6), Vector3(0.5, 0.2, 0.5), C_METAL)
	_box(Vector3(4.3, 1.02, -0.6), Vector3(0.36, 0.14, 0.36), Color(0.8, 0.82, 0.86))
	_box(Vector3(3.9, 1.75, -1.05), Vector3(1.4, 0.42, 0.06), Color(0.84, 0.3, 0.24))
	_label(Vector3(3.9, 1.75, -1.0), "老赵面摊", 30, Color(1.0, 0.94, 0.76), 0.008)
	_solid(Vector3(2.4, 0.36, 0.6), Vector3(0.9, 0.72, 0.9), C_WOOD)
	_box(Vector3(2.4, 0.74, 0.6), Vector3(0.96, 0.05, 0.96), Color(0.62, 0.48, 0.32))
	# 树 + 长椅 + 路灯 + 花坛
	_tree(-5.4, -2.8, 1.0)
	_tree(5.6, -2.6, 1.05)
	_tree(-5.6, 3.2, 0.95)
	_tree(5.7, 3.3, 1.0)
	_bench(Vector3(-4.8, 0.0, 0.4), true)
	_bench(Vector3(0.2, 0.0, -3.4), false)
	_planter(Vector3(0.2, 0.0, 3.6), 1.8, 0.7)
	_lamp(Vector3(-1.8, 0.0, -3.2))
	_lamp(Vector3(1.9, 0.0, 3.6))
	_exit_mat(exit_rect(), "离开 ↓", "down", _cfg().get("exit_label", Vector3(0.0, 1.25, 4.45)))
	for p in [Vector3(-3.5, 2.9, -1.5), Vector3(3.2, 2.9, -1.5), Vector3(-3.0, 2.9, 2.4), Vector3(3.0, 2.9, 2.4)]:
		_light(p, Color(1.0, 0.94, 0.84), 0.7, 12.0)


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
	_planter(Vector3(-0.0, 0.0, 4.0), 2.6, 0.6)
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
