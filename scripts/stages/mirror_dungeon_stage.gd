class_name MirrorDungeonStage
extends StageBase
## 镜界 · 200 层地牢（元气骑士式：5×5 逻辑格 → 房间/走廊/门 → 逐房清怪）
##  - 每层布局来自 data/mirror_floors.json（第 1–200 层，确定性生成）：入口 + 战斗/精英/宝箱/商店/镜泉/Boss/裂隙房
##  - 房间由走廊连接，玩家按房推进；清空镜室后开门；每层保证：返回镜门 + 镜界裂隙 + 通往下一层的镜梯
##  - 本场景只负责 3D 搭建/房间查询/道具节点；战斗与流程由 main（_dungeon_*）驱动

const DATA_PATH := "res://data/mirror_floors.json"
const ROOM_HALF_W := 6.5
const ROOM_HALF_H := 4.5
const SPACING_X := 20.0
const SPACING_Z := 15.0
const WALL_H := 1.35
const WALL_T := 0.4
const CORRIDOR_HALF := 1.4
const COMBAT_MARGIN := 0.55

# v2.4 夜晚词条 / 复制品教室
const ECHO_LINES_PATH := "res://data/daily/echo_lines.json"
const REPLICA_LINES_PATH := "res://data/daily/replica_lines.json"
const ECHO_MIN_FLOOR := 100
const ECHO_MAX_ALPHA := 0.55
const REPLICA_FADE_IN := 0.45
const REPLICA_HOLD := 2.5
const REPLICA_FADE_OUT := 0.8
const REPLICA_MAX_ALPHA := 0.92

# v2.5 迷宫主题场景包（Blender 低模 GLB）：floor / corridor / wall / door + 5 个主题道具 + 8 个共享交互道具。
# 所有 GLB 纯装饰（无碰撞）；墙仍按旧 _wall 的占地 append 障碍矩形（保持原有墙体阻挡语义）。
const GLB_DUNGEON_DIR := "res://assets/models/dungeon/"
const GLB_SHARED_DIR := "res://assets/models/dungeon/shared/"
const THEME_PROPS := {
	"mirror_corridor": ["prop_cracked_frame", "prop_lantern_post", "prop_mirror_mobile", "prop_shard_arch", "prop_shard_pile"],
	"shadow_nest": ["prop_bone_spire", "prop_cocoon", "prop_hand_pod", "prop_vine_pillar", "prop_web_arch"],
	"glass_garden": ["prop_crystal_planter", "prop_dew_lamp", "prop_glass_bloom", "prop_glass_vine_arch", "prop_leaf_fan"],
	"echo_abyss": ["prop_echo_horn", "prop_resonance_ring", "prop_ripple_basin", "prop_sound_bell", "prop_wave_stele"],
	"reflection_hall": ["prop_candelabra", "prop_gilt_mirror", "prop_gold_frame", "prop_offset_column", "prop_velvet_bench"],
	"deep_mirror": ["prop_drowned_lamp", "prop_mirror_ladder", "prop_nested_gate", "prop_water_obelisk", "prop_well_ring"],
	"cracked_vault": ["prop_amulet_stand", "prop_broken_pillar", "prop_coin_fountain", "prop_cracked_safe", "prop_treasure_pile"],
	"frozen_glass": ["prop_frost_bloom", "prop_frozen_pillar", "prop_ice_arch", "prop_ice_spire", "prop_snow_lantern"],
	"void_throne": ["prop_crimson_brazier", "prop_floating_shards", "prop_obsidian_spike", "prop_throne_banner", "prop_void_throne"],
	"final_glass": ["prop_altar_steps", "prop_crown_arch", "prop_glass_saint", "prop_halo_ring", "prop_light_pillar"],
}
# 主题道具候选槽位（房间本地坐标，13×9 房中心为原点）：四角 + 贴北/南墙；全部避开中央通道带与战斗区
const PROP_SLOTS: Array = [
	Vector2(-4.9, -2.9), Vector2(4.9, -2.9), Vector2(-4.9, 2.9), Vector2(4.9, 2.9),
	Vector2(-3.1, -3.4), Vector2(3.1, -3.4), Vector2(-3.1, 3.4), Vector2(3.1, 3.4),
	Vector2(-2.1, -3.55), Vector2(2.1, -3.55), Vector2(-2.1, 3.55), Vector2(2.1, 3.55),
]
# 本层内 GLB/粒子资源缓存（随舞台实例一起释放；引擎自带 ResourceCache，重复 load() 不会反复读磁盘）
var _glb_cache: Dictionary = {}
var _particle_mat_cache: Dictionary = {}
var _particle_mesh_cache: Dictionary = {}

var floor_num := 1
## v2.7 楼层类型（读取 data/mirror_floors.json 的 kind）：normal / treasure / horde / elite / rare / boss
var floor_kind: String = "normal"
var layout: Dictionary = {}
var rooms: Dictionary = {}
var room_order: Array = []
var theme_id := "mirror_corridor"
var is_boss_floor := false
var boss_kind := ""
var spawn_room_id := ""
var return_room_id := ""
var exit_room_id := ""
var boss_room_id := ""
var rift_room_id := ""
var combat: ActionCombat = null
## v2.4 夜晚词条（normal / surge / quiet / echo）：主代理进地牢前赋值即可（_ready 前或后都生效）。
## - quiet：monster_spawns() 每房 -1（最少 1）；echo：第 100 层起走廊/房间浮现 echo_lines 低语。
## - surge 的 enemy_mult / coin_mult 与 echo 的 coin_mult 由主代理在难度/清房结算里乘。
var night_mod := "normal"

var _edge_built: Dictionary = {}
var _floaters: Array = []
var _t := 0.0
var _next_ring_mat: StandardMaterial3D = null
var _return_ring_mat: StandardMaterial3D = null
var _rift_ring_mat: StandardMaterial3D = null
var _portal_mats: Dictionary = {}
var _next_portal_open := true
var _world_built := false
var _applied_night_mod := ""
var _echo_nodes: Array = []       # [{node: Label3D, period, phase, color, max_alpha}]
var _replica_rooms: Array = []    # replica 房 id（纯演出，不进 uncleared_combat_rooms）
var _replica_active: Array = []   # 正在播放的复制品低语序列
var _replica_lines_cache: Array = []
var _replica_lines_loaded := false
var _player_cache: Node3D = null


func _ready() -> void:
	if baked:
		bind_baked()
		return
	player_model = "res://assets/models/characters/lin_zhou.glb"
	bgm = "bgm_rift.ogg"
	# 俯瞰整间房：默认相机稍微拉远（13×9m 房间 + 四壁 + 传送门/门牌都在画面内）
	cam_offset = Vector3(0.0, 13.8, 6.9)
	cam_look_offset = Vector3(0.0, 0.55, -0.45)
	_load_floor()
	_build_world()
	if not bake_skip_runtime:
		_setup_runtime()


func _setup_runtime() -> void:
	if combat == null:
		combat = ActionCombat.new()
		combat.name = "ActionCombat"
		add_child(combat)


func bind_baked() -> void:
	super.bind_baked()
	_setup_runtime()


# ---------------------------------------------------------------- 数据

func _load_floor() -> void:
	floor_num = clampi(floor_num, 1, 200)
	layout = {}
	if FileAccess.file_exists(DATA_PATH):
		var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		if raw is Dictionary:
			var data: Dictionary = raw
			for fv in data.get("floors", []):
				if fv is Dictionary and int((fv as Dictionary).get("floor", 0)) == floor_num:
					layout = fv
					break
	if layout.is_empty():
		# 兜底：数据缺失时也能玩（一个入口 + 一个战斗房 + 一个镜梯房 + 一个裂隙房）
		layout = {
			"floor": floor_num, "theme": "mirror_corridor", "kind": "normal", "is_boss": false, "boss": "",
			"rooms": [
				{"id": "r0", "type": "entrance", "col": 2, "row": 2, "links": ["r1", "r2"], "monsters": [], "chest": false, "portal": "return", "event": ""},
				{"id": "r1", "type": "combat", "col": 3, "row": 2, "links": ["r0", "r2"], "monsters": ["mirror_shard", "mirror_wisp"], "chest": false, "portal": "", "event": ""},
				{"id": "r2", "type": "exit", "col": 4, "row": 2, "links": ["r1"], "monsters": [], "chest": false, "portal": "next", "event": ""},
				{"id": "r3", "type": "rift", "col": 2, "row": 3, "links": ["r0"], "monsters": [], "chest": false, "portal": "rift", "event": ""},
			],
			"portals": {"return": "r0", "next": "r2", "rift": "r3"},
		}
	theme_id = str(layout.get("theme", "mirror_corridor"))
	floor_kind = DungeonFloorKind.normalize(str(layout.get("kind", "normal")))
	is_boss_floor = bool(layout.get("is_boss", false))
	boss_kind = str(layout.get("boss", ""))
	if is_boss_floor and boss_kind == "":
		boss_kind = "shard_guardian"


func _style_for(id: String) -> Dictionary:
	match id:
		"shadow_nest":
			return {"floor": Color(0.14, 0.11, 0.24), "corridor": Color(0.10, 0.08, 0.18), "grid": Color(0.30, 0.22, 0.48), "wall": Color(0.08, 0.06, 0.15), "trim": Color(0.62, 0.40, 0.95), "accent": Color(0.66, 0.44, 1.0), "bg": Color(0.04, 0.03, 0.09), "fog": Color(0.05, 0.03, 0.11)}
		"glass_garden":
			return {"floor": Color(0.12, 0.20, 0.22), "corridor": Color(0.09, 0.15, 0.17), "grid": Color(0.24, 0.44, 0.44), "wall": Color(0.07, 0.13, 0.14), "trim": Color(0.40, 0.86, 0.74), "accent": Color(0.44, 0.95, 0.80), "bg": Color(0.03, 0.07, 0.08), "fog": Color(0.04, 0.09, 0.10)}
		"echo_abyss":
			return {"floor": Color(0.10, 0.13, 0.26), "corridor": Color(0.08, 0.10, 0.20), "grid": Color(0.24, 0.34, 0.62), "wall": Color(0.06, 0.08, 0.16), "trim": Color(0.40, 0.56, 1.0), "accent": Color(0.46, 0.62, 1.0), "bg": Color(0.02, 0.03, 0.09), "fog": Color(0.03, 0.05, 0.13)}
		"reflection_hall":
			return {"floor": Color(0.19, 0.18, 0.23), "corridor": Color(0.14, 0.13, 0.17), "grid": Color(0.42, 0.40, 0.46), "wall": Color(0.11, 0.10, 0.14), "trim": Color(0.95, 0.80, 0.48), "accent": Color(1.0, 0.86, 0.52), "bg": Color(0.06, 0.055, 0.07), "fog": Color(0.08, 0.075, 0.10)}
		"deep_mirror":
			return {"floor": Color(0.08, 0.13, 0.20), "corridor": Color(0.06, 0.10, 0.15), "grid": Color(0.20, 0.36, 0.52), "wall": Color(0.04, 0.07, 0.12), "trim": Color(0.30, 0.78, 0.92), "accent": Color(0.34, 0.85, 1.0), "bg": Color(0.02, 0.04, 0.07), "fog": Color(0.03, 0.06, 0.10)}
		"cracked_vault":
			return {"floor": Color(0.20, 0.15, 0.11), "corridor": Color(0.15, 0.11, 0.08), "grid": Color(0.46, 0.34, 0.22), "wall": Color(0.12, 0.09, 0.06), "trim": Color(1.0, 0.66, 0.30), "accent": Color(1.0, 0.72, 0.34), "bg": Color(0.07, 0.05, 0.03), "fog": Color(0.09, 0.06, 0.04)}
		"frozen_glass":
			return {"floor": Color(0.16, 0.21, 0.27), "corridor": Color(0.12, 0.16, 0.21), "grid": Color(0.36, 0.48, 0.60), "wall": Color(0.09, 0.12, 0.17), "trim": Color(0.72, 0.92, 1.0), "accent": Color(0.78, 0.95, 1.0), "bg": Color(0.05, 0.07, 0.10), "fog": Color(0.07, 0.09, 0.13)}
		"void_throne":
			return {"floor": Color(0.20, 0.10, 0.14), "corridor": Color(0.15, 0.07, 0.10), "grid": Color(0.44, 0.20, 0.28), "wall": Color(0.12, 0.05, 0.08), "trim": Color(1.0, 0.36, 0.42), "accent": Color(1.0, 0.42, 0.48), "bg": Color(0.07, 0.02, 0.04), "fog": Color(0.09, 0.03, 0.05)}
		"final_glass":
			return {"floor": Color(0.20, 0.22, 0.28), "corridor": Color(0.15, 0.17, 0.22), "grid": Color(0.50, 0.56, 0.68), "wall": Color(0.11, 0.12, 0.17), "trim": Color(1.0, 0.95, 0.72), "accent": Color(1.0, 0.97, 0.80), "bg": Color(0.06, 0.07, 0.10), "fog": Color(0.08, 0.09, 0.13)}
		_:
			return {"floor": Color(0.16, 0.19, 0.30), "corridor": Color(0.12, 0.14, 0.23), "grid": Color(0.34, 0.42, 0.62), "wall": Color(0.09, 0.11, 0.19), "trim": Color(0.46, 0.82, 1.0), "accent": Color(0.48, 0.86, 1.0), "bg": Color(0.045, 0.055, 0.11), "fog": Color(0.05, 0.07, 0.14)}


## v2.5 每主题氛围参数（雾密度 / 环境光 / 太阳光 / 粒子），数值取 docs/design/2026-12-31-迷宫主题场景重制.md 第 2 章
func _theme_fx(id: String) -> Dictionary:
	match id:
		"shadow_nest":
			return {"fog": 0.019, "ambient": Color(0.64, 0.60, 0.90), "ambient_energy": 0.82, "sun": Color(0.80, 0.72, 1.0), "sun_energy": 0.36, "p_color": Color(0.62, 0.40, 0.95), "p_amount": 22, "p_life": 6.5, "p_speed": 0.15, "p_grav": 0.015, "p_dir": Vector3(0, 1, 0), "p_spread": 40.0, "p_size": 0.10, "p_alpha": 0.50}
		"glass_garden":
			return {"fog": 0.012, "ambient": Color(0.60, 0.76, 0.76), "ambient_energy": 0.84, "sun": Color(0.80, 0.94, 0.88), "sun_energy": 0.40, "p_color": Color(0.44, 0.95, 0.80), "p_amount": 20, "p_life": 6.0, "p_speed": 0.18, "p_grav": 0.01, "p_dir": Vector3(0, 1, 0), "p_spread": 35.0, "p_size": 0.075, "p_alpha": 0.60}
		"echo_abyss":
			return {"fog": 0.021, "ambient": Color(0.58, 0.64, 0.94), "ambient_energy": 0.80, "sun": Color(0.70, 0.80, 1.0), "sun_energy": 0.36, "p_color": Color(0.46, 0.62, 1.0), "p_amount": 15, "p_life": 6.5, "p_speed": 0.22, "p_grav": 0.01, "p_dir": Vector3(0, 1, 0), "p_spread": 50.0, "p_size": 0.085, "p_alpha": 0.55}
		"reflection_hall":
			return {"fog": 0.012, "ambient": Color(0.74, 0.68, 0.62), "ambient_energy": 0.84, "sun": Color(0.98, 0.88, 0.72), "sun_energy": 0.40, "p_color": Color(1.0, 0.86, 0.52), "p_amount": 15, "p_life": 5.5, "p_speed": 0.12, "p_grav": 0.01, "p_dir": Vector3(0, 1, 0), "p_spread": 40.0, "p_size": 0.08, "p_alpha": 0.60}
		"deep_mirror":
			return {"fog": 0.024, "ambient": Color(0.54, 0.64, 0.82), "ambient_energy": 0.80, "sun": Color(0.62, 0.78, 0.96), "sun_energy": 0.36, "p_color": Color(0.34, 0.85, 1.0), "p_amount": 13, "p_life": 5.5, "p_speed": 0.20, "p_grav": 0.02, "p_dir": Vector3(0, 1, 0), "p_spread": 22.0, "p_size": 0.08, "p_alpha": 0.55}
		"cracked_vault":
			return {"fog": 0.014, "ambient": Color(0.76, 0.68, 0.56), "ambient_energy": 0.84, "sun": Color(0.98, 0.82, 0.62), "sun_energy": 0.40, "p_color": Color(1.0, 0.72, 0.34), "p_amount": 17, "p_life": 6.0, "p_speed": 0.14, "p_grav": 0.01, "p_dir": Vector3(0, 1, 0), "p_spread": 35.0, "p_size": 0.085, "p_alpha": 0.60}
		"frozen_glass":
			return {"fog": 0.016, "ambient": Color(0.66, 0.74, 0.86), "ambient_energy": 0.86, "sun": Color(0.84, 0.92, 1.0), "sun_energy": 0.42, "p_color": Color(0.78, 0.95, 1.0), "p_amount": 24, "p_life": 6.5, "p_speed": 0.30, "p_grav": 0.06, "p_dir": Vector3(0, -1, 0), "p_spread": 30.0, "p_size": 0.085, "p_alpha": 0.62}
		"void_throne":
			return {"fog": 0.019, "ambient": Color(0.72, 0.56, 0.58), "ambient_energy": 0.80, "sun": Color(0.98, 0.70, 0.66), "sun_energy": 0.36, "p_color": Color(1.0, 0.42, 0.48), "p_amount": 17, "p_life": 5.0, "p_speed": 0.35, "p_grav": 0.03, "p_dir": Vector3(0, 1, 0), "p_spread": 20.0, "p_size": 0.08, "p_alpha": 0.65}
		"final_glass":
			return {"fog": 0.012, "ambient": Color(0.80, 0.79, 0.76), "ambient_energy": 0.88, "sun": Color(1.0, 0.96, 0.84), "sun_energy": 0.44, "p_color": Color(1.0, 0.97, 0.80), "p_amount": 21, "p_life": 6.5, "p_speed": 0.18, "p_grav": 0.015, "p_dir": Vector3(0, 1, 0), "p_spread": 30.0, "p_size": 0.09, "p_alpha": 0.62}
		_:
			return {"fog": 0.014, "ambient": Color(0.62, 0.68, 0.92), "ambient_energy": 0.82, "sun": Color(0.74, 0.84, 1.0), "sun_energy": 0.38, "p_color": Color(0.62, 0.86, 1.0), "p_amount": 18, "p_life": 6.0, "p_speed": 0.20, "p_grav": 0.02, "p_dir": Vector3(0, 1, 0), "p_spread": 26.0, "p_size": 0.09, "p_alpha": 0.60}


## 主题 GLB 场景缓存（同一路径只 load 一次；缺失/失败缓存 false，走兜底几何）
func _glb_scene(path: String) -> PackedScene:
	if _glb_cache.has(path):
		var cached: Variant = _glb_cache[path]
		return cached as PackedScene if cached is PackedScene else null
	var ps: PackedScene = null
	if ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is PackedScene:
			ps = res as PackedScene
	_glb_cache[path] = ps if ps != null else false
	return ps


## 实例化一个 GLB 并挂到场景根（失败返回 null，由调用方走旧几何兜底）
func _spawn_glb(path: String, pos: Vector3, yaw := 0.0, name_hint := "") -> Node3D:
	var ps := _glb_scene(path)
	if ps == null:
		return null
	var inst: Node = ps.instantiate()
	var n3 := inst as Node3D
	if n3 == null:
		inst.free()
		return null
	if name_hint != "":
		n3.name = name_hint
	n3.position = pos
	n3.rotation = Vector3(0.0, yaw, 0.0)
	add_child(n3)
	return n3


# ---------------------------------------------------------------- 3D 搭建

func _build_world() -> void:
	var style := _style_for(theme_id)
	var fx := _theme_fx(theme_id)
	_world_built = false
	_clear_echo_whispers()
	_clear_replica_whispers()
	_replica_rooms.clear()
	_player_cache = null
	rooms.clear()
	room_order.clear()
	_edge_built.clear()
	_floaters.clear()
	_portal_mats.clear()
	_next_ring_mat = null
	_return_ring_mat = null
	_rift_ring_mat = null
	var bg_c: Color = style["bg"]
	add_env(bg_c, fx["ambient"], float(fx["ambient_energy"]), true, style["fog"], float(fx["fog"]))
	add_plane(Vector3(0.0, -0.06, 0.0), Vector2(150.0, 120.0), Color(0.02, 0.025, 0.045))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58.0, 24.0, 0.0)
	sun.light_energy = float(fx["sun_energy"])
	sun.light_color = fx["sun"]
	add_child(sun)

	var raw_rooms: Array = layout.get("rooms", [])
	for rv in raw_rooms:
		if not (rv is Dictionary):
			continue
		var rd: Dictionary = rv
		var rid := str(rd.get("id", ""))
		if rid == "":
			continue
		var col := int(rd.get("col", 2))
		var row := int(rd.get("row", 2))
		var c := Vector3(float(col - 2) * SPACING_X, 0.0, float(row - 2) * SPACING_Z)
		var rrect := Rect2(c.x - ROOM_HALF_W, c.z - ROOM_HALF_H, ROOM_HALF_W * 2.0, ROOM_HALF_H * 2.0)
		var links: Array = []
		for lv in rd.get("links", []):
			links.append(str(lv))
		var mons: Array = []
		for mv in rd.get("monsters", []):
			mons.append(str(mv))
		rooms[rid] = {
			"id": rid,
			"type": str(rd.get("type", "combat")),
			"col": col, "row": row,
			"center": c, "rect": rrect,
			"links": links, "monsters": mons,
			"elite": bool(rd.get("elite", false)),
			"chest": bool(rd.get("chest", false)), "chest_opened": false,
			"portal": str(rd.get("portal", "")),
			"event": str(rd.get("event", "")), "event_done": false,
			"visited": false, "cleared": false, "spawned": false,
			"portal_pos": c, "event_pos": c, "chest_pos": c, "boss_pos": c,
			"depth": 0, "chest_node": null, "room_label": null,
			"replica_shown": false,
		}
		room_order.append(rid)
		if str(rd.get("type", "combat")) == "replica":
			_replica_rooms.append(rid)

	spawn_room_id = ""
	for rid in room_order:
		if str((rooms[rid] as Dictionary)["type"]) == "entrance":
			spawn_room_id = rid
			break
	if spawn_room_id == "" and room_order.size() > 0:
		spawn_room_id = str(room_order[0])

	# BFS 深度
	var q: Array = [spawn_room_id]
	var seen := {spawn_room_id: 0}
	while not q.is_empty():
		var cur: String = str(q.pop_front())
		var cur_room: Dictionary = rooms.get(cur, {})
		if cur_room.is_empty():
			continue
		cur_room["depth"] = int(seen.get(cur, 0))
		for nid_v in cur_room.get("links", []):
			var ns := str(nid_v)
			if rooms.has(ns) and not seen.has(ns):
				seen[ns] = int(seen.get(cur, 0)) + 1
				q.append(ns)

	return_room_id = spawn_room_id
	exit_room_id = ""
	boss_room_id = ""
	rift_room_id = ""
	for rid in room_order:
		var rm: Dictionary = rooms[rid]
		match str(rm["type"]):
			"exit":
				if exit_room_id == "":
					exit_room_id = rid
			"boss":
				if boss_room_id == "":
					boss_room_id = rid
			"rift":
				if rift_room_id == "":
					rift_room_id = rid
	# 兜底：布局里 portal 字段优先
	var portals_v: Variant = layout.get("portals", {})
	if portals_v is Dictionary:
		var pd: Dictionary = portals_v
		for key in ["return", "next", "rift"]:
			var pid := str(pd.get(key, ""))
			if pid != "" and rooms.has(pid):
				if key == "return":
					return_room_id = pid
				elif key == "next":
					exit_room_id = pid
				else:
					rift_room_id = pid

	if rooms.has(spawn_room_id):
		var ec: Vector3 = rooms[spawn_room_id]["center"]
		spawn_point = Vector3(ec.x, 0.0, ec.z + 2.8)
	spawn_yaw = 180.0

	# 世界边界
	var min_x := 1e9
	var min_z := 1e9
	var max_x := -1e9
	var max_z := -1e9
	for rid in room_order:
		var rr: Rect2 = rooms[rid]["rect"]
		min_x = minf(min_x, rr.position.x)
		min_z = minf(min_z, rr.position.y)
		max_x = maxf(max_x, rr.end.x)
		max_z = maxf(max_z, rr.end.y)
	if min_x > max_x:
		min_x = -8.0
		min_z = -6.0
		max_x = 8.0
		max_z = 6.0
	walk_bounds = Rect2(min_x - 3.0, min_z - 3.0, max_x - min_x + 6.0, max_z - min_z + 6.0)

	for rid in room_order:
		_build_room(rid, style)
	for rid_v in room_order:
		var rid_s := str(rid_v)
		var rm2: Dictionary = rooms[rid_s]
		for nid_v in rm2.get("links", []):
			var ns2 := str(nid_v)
			if not rooms.has(ns2):
				continue
			var ka := rid_s + "|" + ns2
			var kb := ns2 + "|" + rid_s
			if _edge_built.has(ka) or _edge_built.has(kb):
				continue
			_edge_built[ka] = true
			_build_corridor(rid_s, ns2, style)
	_next_portal_open = not is_boss_floor
	_update_next_portal_visual()
	_build_lights(style)
	_world_built = true
	_apply_night_mod()


func _build_room(rid: String, style: Dictionary) -> void:
	var room: Dictionary = rooms[rid]
	var c: Vector3 = room["center"]
	var rtype := str(room["type"])
	var accent: Color = style["accent"]
	var floor_c: Color = style["floor"]
	var grid_c: Color = style["grid"]
	# v2.5 地板：主题 floor.glb（13×9，顶面 y=0，自带纹样/描边）；缺失时退回旧平面 + 网格 + 边线
	var floor_node := _spawn_glb(GLB_DUNGEON_DIR + theme_id + "/floor.glb", Vector3(c.x, 0.0, c.z), 0.0, "Floor")
	if floor_node == null:
		add_plane(Vector3(c.x, 0.0, c.z), Vector2(ROOM_HALF_W * 2.0, ROOM_HALF_H * 2.0), floor_c)
		for i in range(-2, 3):
			var gx := c.x + float(i) * 2.2
			add_box(Vector3(gx, 0.012, c.z), Vector3(0.025, 0.012, ROOM_HALF_H * 2.0 - 0.6), grid_c)
		for j in range(-1, 2):
			var gz := c.z + float(j) * 2.2
			add_box(Vector3(c.x, 0.012, gz), Vector3(ROOM_HALF_W * 2.0 - 0.6, 0.012, 0.025), grid_c)
		add_box(Vector3(c.x, 0.016, c.z - ROOM_HALF_H + 0.12), Vector3(ROOM_HALF_W * 2.0 - 0.5, 0.02, 0.05), accent, 0.8)
		add_box(Vector3(c.x, 0.016, c.z + ROOM_HALF_H - 0.12), Vector3(ROOM_HALF_W * 2.0 - 0.5, 0.02, 0.05), accent, 0.8)

	_build_room_walls(rid, style)

	# 浮空碎镜装饰
	for i in 2:
		var fx := c.x + (-4.6 if i == 0 else 4.6)
		var fz := c.z + (-2.8 if i == 0 else 2.4)
		var fy := 2.3 + float(i) * 0.5
		var mi := add_box(Vector3(fx, fy, fz), Vector3(0.5, 0.85, 0.07), accent, 0.55)
		mi.rotation_degrees = Vector3(12.0 + i * 8.0, 30.0 - i * 52.0, -14.0 + i * 18.0)
		_floaters.append({"node": mi, "base_y": fy, "phase": float(rid.hash() % 17) * 0.3 + float(i) * 1.7})

	match rtype:
		"entrance":
			var ppos := Vector3(c.x - 4.0, 0.0, c.z - 2.6)
			room["portal_pos"] = ppos
			_return_ring_mat = _add_portal(ppos, Color(0.36, 0.86, 1.0), Loc.t("dungeon.portal.return"), false, "return")
			_add_room_label(Vector3(c.x, 1.85, c.z - ROOM_HALF_H + 1.15), Loc.t("dungeon.room.entrance"), accent, 38)
			# v2.7 楼层类型标签（入口房北墙上方，颜色按类型区分；普通/特殊/守卫都显示，不挡路、无碰撞）
			var kind_lb := _add_room_label(
				Vector3(c.x, 2.44, c.z - ROOM_HALF_H + 1.15),
				Loc.t(DungeonFloorKind.label_key(floor_kind)),
				DungeonFloorKind.color(floor_kind),
				28)
			kind_lb.name = "FloorKindLabel"
			# 中央镜纹（地面导引条已由 floor.glb 自带花纹承担）
			_add_floor_ring(c, 2.1, accent.darkened(0.15), 0.55)
		"exit":
			var npos := Vector3(c.x, 0.0, c.z - 0.3)
			room["portal_pos"] = npos
			var nfloor := mini(200, floor_num + 1)
			_next_ring_mat = _add_portal(npos, Color(0.46, 0.86, 1.0), Loc.tf("dungeon.portal.next", {"n": nfloor}), true, "next")
			_add_room_label(Vector3(c.x, 1.9, c.z - ROOM_HALF_H + 1.15), Loc.t("dungeon.room.exit"), accent, 38)
		"boss":
			room["boss_pos"] = Vector3(c.x, 0.0, c.z - 0.6)
			# v2.5：boss_dais.glb 自带双层圆台/符文环/尖柱（替代旧 _add_floor_ring(c, 3.0)）；缺失时退回旧红环
			if _spawn_glb(GLB_SHARED_DIR + "boss_dais.glb", Vector3(c.x, 0.0, c.z), 0.0, "BossDais") == null:
				_add_floor_ring(c, 3.0, Color(1.0, 0.34, 0.38), 1.2)
			_add_room_label(Vector3(c.x, 1.9, c.z - ROOM_HALF_H + 1.15), Loc.t("dungeon.room.boss"), Color(1.0, 0.58, 0.52), 42)
		"elite":
			_add_floor_ring(c, 2.6, Color(1.0, 0.62, 0.30), 0.95)
			_add_room_label(Vector3(c.x, 1.85, c.z - ROOM_HALF_H + 1.15), Loc.t("dungeon.room.elite"), Color(1.0, 0.72, 0.42), 36)
		"treasure":
			room["chest_pos"] = c
			room["chest_node"] = _add_chest(c, accent)
			_add_floor_ring(c, 1.7, Color(1.0, 0.86, 0.46), 0.8)
			_add_room_label(Vector3(c.x, 1.85, c.z - ROOM_HALF_H + 1.15), Loc.t("dungeon.room.treasure"), Color(1.0, 0.88, 0.55), 36)
		"shop":
			room["event_pos"] = Vector3(c.x, 0.0, c.z - 0.2)
			_add_shop_prop(c, accent)
			_add_room_label(Vector3(c.x, 1.85, c.z - ROOM_HALF_H + 1.15), Loc.t("dungeon.room.shop"), Color(0.96, 0.86, 0.56), 36)
		"rest":
			room["event_pos"] = c
			_add_rest_prop(c, accent)
			_add_room_label(Vector3(c.x, 1.85, c.z - ROOM_HALF_H + 1.15), Loc.t("dungeon.room.rest"), Color(0.55, 0.92, 1.0), 36)
		"rift":
			var rpos := Vector3(c.x + 3.6, 0.0, c.z - 2.4)
			room["portal_pos"] = rpos
			_rift_ring_mat = _add_portal(rpos, Color(0.86, 0.46, 1.0), Loc.t("dungeon.portal.rift"), false, "rift")
			_add_floor_ring(rpos, 1.5, Color(0.82, 0.42, 1.0), 0.9)
			# v2.5 裂隙旁的裂隙水晶簇（纯装饰）
			_spawn_glb(GLB_SHARED_DIR + "rift_crystal.glb", Vector3(c.x + 4.95, 0.0, c.z - 2.05), 0.0, "RiftCrystal")
			_add_room_label(Vector3(c.x, 1.85, c.z - ROOM_HALF_H + 1.15), Loc.t("dungeon.room.rift"), Color(0.88, 0.62, 1.0), 36)
		"replica":
			# v2.4 复制品教室：纯演出（无战斗/无奖励/无交互）；进房后由 _process 触发 replica_lines 低语
			_add_replica_room_decor(rid, c)
			_add_floor_ring(c, 2.2, Color(0.72, 0.76, 0.88), 0.35)
			_add_room_label(Vector3(c.x, 1.85, c.z - ROOM_HALF_H + 1.15), Loc.t("dungeon.room.replica"), Color(0.82, 0.86, 0.95), 36)

	# v2.5 主题装饰道具（确定性摆放、全无碰撞）+ 主题氛围粒子
	_add_theme_props(rid, style)
	_add_theme_particles(c, _theme_fx(theme_id))


func _add_replica_room_decor(rid: String, c: Vector3) -> void:
	# 6 块课桌（3 列 × 2 排，中间留过道）+ 4–6 个深灰近乎剪影的「同学」；纯装饰 add_box（无碰撞、不挡寻路）
	var desk_c := Color(0.24, 0.23, 0.27)
	var desk_top := Color(0.42, 0.42, 0.48)
	var xs := [-3.9, 0.0, 3.9]
	var zs := [-1.9, 1.7]
	var seats: Array = []
	for zi in zs.size():
		var dz: float = float(zs[zi])
		for xi in xs.size():
			var dx: float = float(xs[xi])
			add_box(Vector3(c.x + dx, 0.23, c.z + dz), Vector3(2.1, 0.46, 0.95), desk_c)
			add_box(Vector3(c.x + dx, 0.49, c.z + dz), Vector3(2.24, 0.06, 1.06), desk_top)
			seats.append(Vector2(c.x + dx, c.z + dz - 0.46))
	# 剪影同学：4–6 个（按房间 id 哈希确定），坐在课桌北侧
	var body_c := Color(0.085, 0.085, 0.115)
	var head_c := Color(0.11, 0.11, 0.15)
	var count := 4 + (_hash_str(rid + "|replica") % 3)
	var pick := [1, 4, 2, 5, 0, 3]
	var rot := _hash_str(rid + "|sil") % pick.size()
	for i in mini(count, seats.size()):
		var si: int = int(pick[(i + rot) % pick.size()])
		var sp: Vector2 = seats[si]
		add_box(Vector3(sp.x, 0.90, sp.y), Vector3(0.46, 1.02, 0.30), body_c)
		add_box(Vector3(sp.x, 1.58, sp.y), Vector3(0.34, 0.34, 0.34), head_c)


func _build_room_walls(rid: String, style: Dictionary) -> void:
	var room: Dictionary = rooms[rid]
	var c: Vector3 = room["center"]
	var dirs := {"n": "", "s": "", "e": "", "w": ""}
	for nid_v in room.get("links", []):
		var ns := str(nid_v)
		if not rooms.has(ns):
			continue
		var nc: Vector3 = rooms[ns]["center"]
		var dx := nc.x - c.x
		var dz := nc.z - c.z
		if absf(dx) > absf(dz):
			if dx > 0.0:
				dirs["e"] = ns
			else:
				dirs["w"] = ns
		else:
			if dz > 0.0:
				dirs["s"] = ns
			else:
				dirs["n"] = ns
	var horiz_total := ROOM_HALF_W * 2.0 + WALL_T * 2.0
	var vert_total := ROOM_HALF_H * 2.0 + WALL_T * 2.0
	# 北墙 / 南墙（沿 X）
	for side in ["n", "s"]:
		var z := c.z - (ROOM_HALF_H + WALL_T * 0.5) if side == "n" else c.z + (ROOM_HALF_H + WALL_T * 0.5)
		if str(dirs[side]) == "":
			_wall(Vector3(c.x, 0.0, z), Vector3(horiz_total, WALL_H, WALL_T), style)
		else:
			var seg_len := horiz_total * 0.5 - CORRIDOR_HALF
			if seg_len > 0.2:
				_wall(Vector3(c.x - (CORRIDOR_HALF + seg_len * 0.5), 0.0, z), Vector3(seg_len, WALL_H, WALL_T), style)
				_wall(Vector3(c.x + (CORRIDOR_HALF + seg_len * 0.5), 0.0, z), Vector3(seg_len, WALL_H, WALL_T), style)
	# 东墙 / 西墙（沿 Z）
	for side in ["e", "w"]:
		var x := c.x + (ROOM_HALF_W + WALL_T * 0.5) if side == "e" else c.x - (ROOM_HALF_W + WALL_T * 0.5)
		if str(dirs[side]) == "":
			_wall(Vector3(x, 0.0, c.z), Vector3(WALL_T, WALL_H, vert_total), style)
		else:
			var seg_len2 := vert_total * 0.5 - CORRIDOR_HALF
			if seg_len2 > 0.2:
				_wall(Vector3(x, 0.0, c.z - (CORRIDOR_HALF + seg_len2 * 0.5)), Vector3(WALL_T, WALL_H, seg_len2), style)
				_wall(Vector3(x, 0.0, c.z + (CORRIDOR_HALF + seg_len2 * 0.5)), Vector3(WALL_T, WALL_H, seg_len2), style)
	# v2.5 门框（door.glb，2.8m 宽 × 中空净空 2.32×1.30）：每条通往走廊的口放 1 个（对齐墙中线）
	var door_path := GLB_DUNGEON_DIR + theme_id + "/door.glb"
	if str(dirs["n"]) != "":
		_spawn_glb(door_path, Vector3(c.x, 0.0, c.z - (ROOM_HALF_H + WALL_T * 0.5)), 0.0, "Door_n")
	if str(dirs["s"]) != "":
		_spawn_glb(door_path, Vector3(c.x, 0.0, c.z + (ROOM_HALF_H + WALL_T * 0.5)), 0.0, "Door_s")
	if str(dirs["e"]) != "":
		_spawn_glb(door_path, Vector3(c.x + (ROOM_HALF_W + WALL_T * 0.5), 0.0, c.z), PI * 0.5, "Door_e")
	if str(dirs["w"]) != "":
		_spawn_glb(door_path, Vector3(c.x - (ROOM_HALF_W + WALL_T * 0.5), 0.0, c.z), PI * 0.5, "Door_w")


func _wall(pos: Vector3, size: Vector3, style: Dictionary) -> void:
	# v2.5：主题 wall.glb（1.0m 长模块，沿 X 缩放到段长；Z 向墙转 90°）。碰撞语义与旧 add_solid_box 完全一致：
	# 旧实现会 append 一个同样占地的障碍矩形，这里保留（墙仍阻挡玩家，房间/走廊连通关系不变）。
	var along_x := size.x >= size.z
	var seg_len := size.x if along_x else size.z
	var ps := _glb_scene(GLB_DUNGEON_DIR + theme_id + "/wall.glb")
	if ps != null:
		var inst := ps.instantiate() as Node3D
		if inst != null:
			inst.name = "Wall"
			inst.position = Vector3(pos.x, 0.0, pos.z)
			inst.rotation = Vector3(0.0, 0.0 if along_x else PI * 0.5, 0.0)
			inst.scale = Vector3(maxf(seg_len, 0.05), 1.0, 1.0)
			add_child(inst)
			obstacles.append(Rect2(pos.x - size.x * 0.5, pos.z - size.z * 0.5, size.x, size.z))
			return
	# 兜底：旧盒子墙（同样 append 障碍）
	var wall_c: Color = style["wall"]
	var trim_c: Color = style["trim"]
	add_solid_box(Vector3(pos.x, WALL_H * 0.5, pos.z), Vector3(size.x, WALL_H, size.z), wall_c)
	# 墙顶压顶（深色）+ 一条细霓虹灯带（不要整面发光，俯视更清爽）
	add_box(Vector3(pos.x, WALL_H + 0.02, pos.z), Vector3(size.x + 0.02, 0.05, size.z + 0.02), wall_c.lightened(0.10))
	if size.x >= size.z:
		add_box(Vector3(pos.x, WALL_H + 0.055, pos.z), Vector3(size.x - 0.08, 0.025, 0.07), trim_c, 1.0)
	else:
		add_box(Vector3(pos.x, WALL_H + 0.055, pos.z), Vector3(0.07, 0.025, size.z - 0.08), trim_c, 1.0)


func _build_corridor(a_id: String, b_id: String, style: Dictionary) -> void:
	var ca: Vector3 = rooms[a_id]["center"]
	var cb: Vector3 = rooms[b_id]["center"]
	var floor_c: Color = style["corridor"]
	var trim_c: Color = style["trim"]
	var cor_path := GLB_DUNGEON_DIR + theme_id + "/corridor.glb"
	var dark_c := Color(0.02, 0.025, 0.045)
	if absf(ca.x - cb.x) > absf(ca.z - cb.z):
		var left := minf(ca.x, cb.x) + ROOM_HALF_W
		var right := maxf(ca.x, cb.x) - ROOM_HALF_W
		var length := maxf(right - left, 0.6)
		var midx := (left + right) * 0.5
		var z := ca.z
		# 深色底衬（防漏光；GLB 缺失时退回旧平面 + 中线）
		add_plane(Vector3(midx, -0.02, z), Vector2(length, CORRIDOR_HALF * 2.0), dark_c)
		if _spawn_corridor_glb(cor_path, Vector3(midx, 0.0, z), PI * 0.5, length) == null:
			add_plane(Vector3(midx, 0.0, z), Vector2(length, CORRIDOR_HALF * 2.0), floor_c)
			add_box(Vector3(midx, 0.014, z), Vector3(length, 0.014, 0.05), trim_c, 0.9)
		_wall(Vector3(midx, 0.0, z - (CORRIDOR_HALF + WALL_T * 0.5)), Vector3(length + WALL_T * 2.0, WALL_H, WALL_T), style)
		_wall(Vector3(midx, 0.0, z + (CORRIDOR_HALF + WALL_T * 0.5)), Vector3(length + WALL_T * 2.0, WALL_H, WALL_T), style)
	else:
		var top := minf(ca.z, cb.z) + ROOM_HALF_H
		var bottom := maxf(ca.z, cb.z) - ROOM_HALF_H
		var length2 := maxf(bottom - top, 0.6)
		var midz := (top + bottom) * 0.5
		var x := ca.x
		add_plane(Vector3(x, -0.02, midz), Vector2(CORRIDOR_HALF * 2.0, length2), dark_c)
		if _spawn_corridor_glb(cor_path, Vector3(x, 0.0, midz), 0.0, length2) == null:
			add_plane(Vector3(x, 0.0, midz), Vector2(CORRIDOR_HALF * 2.0, length2), floor_c)
			add_box(Vector3(x, 0.014, midz), Vector3(0.05, 0.014, length2), trim_c, 0.9)
		_wall(Vector3(x - (CORRIDOR_HALF + WALL_T * 0.5), 0.0, midz), Vector3(WALL_T, WALL_H, length2 + WALL_T * 2.0), style)
		_wall(Vector3(x + (CORRIDOR_HALF + WALL_T * 0.5), 0.0, midz), Vector3(WALL_T, WALL_H, length2 + WALL_T * 2.0), style)


## 走廊地板 GLB：2.8 宽 × 6.0 长（本地 Z 为长边），沿 Z 缩放到实际长度；缺失返回 null（调用方走旧平面）
func _spawn_corridor_glb(path: String, pos: Vector3, yaw: float, length: float) -> Node3D:
	var ps := _glb_scene(path)
	if ps == null:
		return null
	var inst := ps.instantiate() as Node3D
	if inst == null:
		return null
	inst.name = "Corridor"
	inst.position = pos
	inst.rotation = Vector3(0.0, yaw, 0.0)
	inst.scale = Vector3(1.0, 1.0, maxf(length / 6.0, 0.1))
	add_child(inst)
	return inst


func _build_lights(style: Dictionary) -> void:
	# v2.5：每房 1 盏低能量主题色氛围光（≤12 盏）；特殊房略亮
	var accent: Color = style["accent"]
	var count := 0
	for rid in room_order:
		if count >= 12:
			break
		var room: Dictionary = rooms[rid]
		var rtype := str(room["type"])
		var c: Vector3 = room["center"]
		var energy := 0.55 if rtype in ["entrance", "exit", "boss", "shop", "rest", "rift", "elite", "treasure", "replica"] else 0.42
		add_omni(Vector3(c.x, 2.3, c.z), accent.lerp(Color(0.86, 0.9, 1.0), 0.35), energy, 9.5)
		count += 1


func _add_portal(pos: Vector3, color: Color, text: String, stairs: bool, kind := "") -> StandardMaterial3D:
	# v2.5：共享 GLB（返回镜门 / 下一层镜梯 / 镜界裂隙）；仍返回状态环材质（_update_next_portal_visual 解锁/封印变色）
	var k := kind
	if k == "":
		k = "next" if stairs else "return"
	var glb_name := "portal_next.glb" if k == "next" else ("portal_rift.glb" if k == "rift" else "portal_return.glb")
	var portal := _spawn_glb(GLB_SHARED_DIR + glb_name, Vector3(pos.x, 0.0, pos.z), 0.0, "Portal_" + k)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.35
	if portal != null:
		# 状态细环（叠在 GLB 底部的发光环；解锁/封印时 _update_next_portal_visual 改它的颜色）
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		var rr := 1.03
		if k == "return":
			rr = 1.40
		elif k == "rift":
			rr = 0.88
		tm.inner_radius = rr - 0.055
		tm.outer_radius = rr + 0.055
		tm.rings = 32
		tm.ring_segments = 6
		ring.name = "PortalStateRing"
		ring.mesh = tm
		ring.material_override = mat
		ring.position = Vector3(pos.x, 0.06, pos.z)
		ring.scale = Vector3(1.0, 0.28, 1.0)
		add_child(ring)
	else:
		# 兜底：旧几何（圆盘 + 内盘 + 门框立柱/顶梁 + 台阶）
		var ring2 := MeshInstance3D.new()
		var rcm := CylinderMesh.new()
		rcm.top_radius = 0.88
		rcm.bottom_radius = 0.88
		rcm.height = 0.035
		ring2.mesh = rcm
		ring2.material_override = mat
		ring2.position = Vector3(pos.x, 0.03, pos.z)
		add_child(ring2)
		var inner := MeshInstance3D.new()
		var icm := CylinderMesh.new()
		icm.top_radius = 0.64
		icm.bottom_radius = 0.64
		icm.height = 0.045
		inner.mesh = icm
		inner.material_override = make_mat(color.darkened(0.55), 0.55)
		inner.position = Vector3(pos.x, 0.04, pos.z)
		add_child(inner)
		for side in [-1.0, 1.0]:
			add_box(Vector3(pos.x + 1.02 * side, 1.15, pos.z), Vector3(0.16, 2.3, 0.16), Color(0.10, 0.12, 0.20))
			add_box(Vector3(pos.x + 1.02 * side, 1.15, pos.z + 0.02), Vector3(0.05, 1.9, 0.05), color, 1.5)
		add_box(Vector3(pos.x, 2.32, pos.z), Vector3(2.2, 0.14, 0.18), Color(0.10, 0.12, 0.20))
		add_box(Vector3(pos.x, 2.25, pos.z + 0.02), Vector3(1.8, 0.05, 0.05), color, 1.5)
		if stairs:
			for s in 3:
				add_box(Vector3(pos.x, 0.06 + float(s) * 0.09, pos.z - 0.8 - float(s) * 0.28), Vector3(1.35, 0.12 + float(s) * 0.18, 0.24), Color(0.22, 0.25, 0.36))
	_add_room_label(Vector3(pos.x, 1.95, pos.z), text, color.lightened(0.25), 32)
	return mat


func _add_floor_ring(c: Vector3, radius: float, color: Color, energy: float) -> void:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = maxf(0.2, radius - 0.09)
	tm.outer_radius = radius + 0.03
	tm.rings = 28
	tm.ring_segments = 6
	mi.mesh = tm
	mi.material_override = make_mat(color, energy)
	mi.position = Vector3(c.x, 0.045, c.z)
	mi.scale = Vector3(1.0, 0.28, 1.0)
	add_child(mi)


func _add_chest(pos: Vector3, accent: Color) -> Node3D:
	var root := Node3D.new()
	root.name = "Chest"
	root.position = Vector3(pos.x, 0.0, pos.z)
	add_child(root)
	# v2.5：chest.glb（0.97×0.95×0.66，原点底面中心）；open_chest() 仍把 Chest 根节点 visible=false
	var ps := _glb_scene(GLB_SHARED_DIR + "chest.glb")
	if ps != null:
		var inst := ps.instantiate() as Node3D
		if inst != null:
			inst.name = "ChestGlb"
			root.add_child(inst)
			return root
	# 兜底：旧盒子宝箱
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.78, 0.52, 0.54)
	body.mesh = bm
	body.material_override = make_mat(Color(0.42, 0.32, 0.20))
	body.position.y = 0.26
	root.add_child(body)
	var lid := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.82, 0.16, 0.58)
	lid.mesh = lm
	lid.material_override = make_mat(accent.lerp(Color(0.85, 0.70, 0.36), 0.5), 0.7)
	lid.position.y = 0.60
	root.add_child(lid)
	var lock_m := MeshInstance3D.new()
	var lkm := BoxMesh.new()
	lkm.size = Vector3(0.14, 0.16, 0.06)
	lock_m.mesh = lkm
	lock_m.material_override = make_mat(Color(1.0, 0.88, 0.55), 1.4)
	lock_m.position = Vector3(0.0, 0.40, 0.30)
	root.add_child(lock_m)
	return root


func _add_shop_prop(c: Vector3, accent: Color) -> void:
	# v2.5：shop_stall.glb（3.0×2.19×1.31，正面 +Z 朝南）放北侧 (c.x, c.z - 2.75)
	if _spawn_glb(GLB_SHARED_DIR + "shop_stall.glb", Vector3(c.x, 0.0, c.z - 2.75), 0.0, "ShopStall") != null:
		return
	# 兜底：旧盒子小摊（不挡路，放北侧）
	add_box(Vector3(c.x, 0.45, c.z - 2.8), Vector3(3.2, 0.9, 0.7), Color(0.22, 0.18, 0.24))
	add_box(Vector3(c.x, 0.93, c.z - 2.8), Vector3(3.4, 0.08, 0.86), accent.lerp(Color(0.8, 0.66, 0.36), 0.5), 0.5)
	for side in [-1.0, 1.0]:
		add_box(Vector3(c.x + 1.55 * side, 1.55, c.z - 2.8), Vector3(0.12, 1.3, 0.12), Color(0.16, 0.14, 0.2))
		add_box(Vector3(c.x + 1.55 * side, 2.2, c.z - 2.8), Vector3(0.16, 0.08, 0.16), accent, 1.4)
	add_box(Vector3(c.x, 2.18, c.z - 2.8), Vector3(3.34, 0.10, 0.86), Color(0.30, 0.22, 0.28))
	for i in 3:
		add_box(Vector3(c.x - 0.9 + float(i) * 0.9, 1.04, c.z - 2.72), Vector3(0.34, 0.16, 0.24), [Color(0.8, 0.42, 0.36), Color(0.42, 0.72, 0.86), Color(0.86, 0.78, 0.44)][i], 0.4)


func _add_rest_prop(c: Vector3, accent: Color) -> void:
	# v2.5：mirror_spring.glb（⌀3.14，高 1.27）
	if _spawn_glb(GLB_SHARED_DIR + "mirror_spring.glb", Vector3(c.x, 0.0, c.z), 0.0, "MirrorSpring") != null:
		return
	# 兜底：旧圆池 + 四柱
	var pool := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.35
	cm.bottom_radius = 1.35
	cm.height = 0.05
	pool.mesh = cm
	pool.material_override = make_mat(Color(0.22, 0.56, 0.72), 0.9)
	pool.position = Vector3(c.x, 0.025, c.z)
	add_child(pool)
	var ring := MeshInstance3D.new()
	var rcm := CylinderMesh.new()
	rcm.top_radius = 1.65
	rcm.bottom_radius = 1.65
	rcm.height = 0.035
	ring.mesh = rcm
	ring.material_override = make_mat(accent.darkened(0.15), 1.1)
	ring.position = Vector3(c.x, 0.018, c.z)
	add_child(ring)
	for i in 4:
		var a := TAU * float(i) / 4.0 + 0.4
		add_box(Vector3(c.x + cos(a) * 1.7, 0.42, c.z + sin(a) * 1.7), Vector3(0.22, 0.84, 0.22), Color(0.16, 0.20, 0.30))
		add_box(Vector3(c.x + cos(a) * 1.7, 0.88, c.z + sin(a) * 1.7), Vector3(0.26, 0.08, 0.26), accent, 1.4)


## v2.5 主题装饰道具：确定性（floor_num + room id）从该主题 5 个道具里选 4 个（Boss / 复制品房 3 个），
## 摆在预设安全槽位（房间本地坐标）。全无碰撞、不加 obstacles；禁区：四向门洞/走廊口、传送点、宝箱、事件点、Boss 台座、replica 课桌。
func _add_theme_props(rid: String, _style: Dictionary) -> void:
	var room: Dictionary = rooms[rid]
	if room.is_empty():
		return
	var c: Vector3 = room["center"]
	var rtype := str(room["type"])
	var names: Array = THEME_PROPS.get(theme_id, [])
	if names.is_empty():
		return
	var target := 4
	if rtype == "boss" or rtype == "replica":
		target = 3
	# 禁区圆（房间本地坐标 = 世界 xz - 房间中心）
	var avoid: Array = []
	avoid.append({"p": Vector2(0.0, -ROOM_HALF_H), "r": 2.0})
	avoid.append({"p": Vector2(0.0, ROOM_HALF_H), "r": 2.0})
	avoid.append({"p": Vector2(ROOM_HALF_W, 0.0), "r": 2.0})
	avoid.append({"p": Vector2(-ROOM_HALF_W, 0.0), "r": 2.0})
	for field in ["portal_pos", "chest_pos", "event_pos", "boss_pos"]:
		var v: Variant = room.get(field, null)
		if v is Vector3:
			var pv: Vector3 = v
			var lv := Vector2(pv.x - c.x, pv.z - c.z)
			var rad := 1.9
			if field == "chest_pos":
				rad = 1.4
			elif field == "boss_pos":
				rad = 2.2
			if field == "portal_pos":
				rad = 2.35   # portal_return / portal_next GLB 本身约 2.0–2.6m 宽，比文档 1.9 略放宽避免贴脸
			avoid.append({"p": lv, "r": rad})
	if rtype == "boss":
		avoid.append({"p": Vector2.ZERO, "r": 3.0})
		avoid.append({"p": Vector2.ZERO, "r": 3.7})   # boss_dais 占地（5.24×5.47）
	if rtype == "replica":
		for dz in [-1.9, 1.7]:
			for dx in [-3.9, 0.0, 3.9]:
				avoid.append({"p": Vector2(float(dx), float(dz)), "r": 1.75})
	if rtype == "shop":
		avoid.append({"p": Vector2(0.0, -2.75), "r": 2.6})
	if rtype == "rift":
		avoid.append({"p": Vector2(4.95, -2.05), "r": 1.3})
	var prop_order := _score_order(names.size(), "%d|%s|v25_prop" % [floor_num, rid])
	var slot_order := _score_order(PROP_SLOTS.size(), "%d|%s|v25_slot" % [floor_num, rid])
	var chosen: Array = []
	var placed := 0
	for si_v in slot_order:
		if placed >= target:
			break
		var sp: Vector2 = PROP_SLOTS[int(si_v)]
		var ok_slot := true
		for a_v in avoid:
			var a: Dictionary = a_v
			if sp.distance_to(a["p"]) < float(a["r"]):
				ok_slot = false
				break
		if ok_slot:
			for ch_v in chosen:
				var chp: Vector2 = ch_v
				if sp.distance_to(chp) < 1.6:
					ok_slot = false
					break
		if not ok_slot:
			continue
		var pname: String = str(names[int(prop_order[placed % prop_order.size()])])
		# 朝向房间中心（道具正面 +Z）
		var yaw := atan2(-sp.x, -sp.y)
		var node := _spawn_glb(GLB_DUNGEON_DIR + theme_id + "/" + pname + ".glb", Vector3(c.x + sp.x, 0.0, c.z + sp.y), yaw, "Prop_%s_%d" % [rid, placed])
		if node == null:
			continue
		chosen.append(sp)
		placed += 1


## v2.5 主题氛围粒子：每房 1 个轻量 CPUParticles3D（16–24 粒 / 房，缓慢漂浮/升降/闪烁）
func _add_theme_particles(c: Vector3, fx: Dictionary) -> void:
	var col: Color = fx.get("p_color", Color(0.62, 0.86, 1.0))
	var q := CPUParticles3D.new()
	q.name = "AmbienceParticles"
	q.amount = int(fx.get("p_amount", 18))
	q.lifetime = float(fx.get("p_life", 6.0))
	q.preprocess = 2.0
	q.randomness = 0.8
	q.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	q.emission_box_extents = Vector3(ROOM_HALF_W - 0.8, 1.45, ROOM_HALF_H - 0.8)
	q.direction = fx.get("p_dir", Vector3(0.0, 1.0, 0.0))
	q.spread = float(fx.get("p_spread", 28.0))
	q.gravity = Vector3(0.0, float(fx.get("p_grav", 0.02)), 0.0)
	var spd := float(fx.get("p_speed", 0.18))
	q.initial_velocity_min = spd * 0.7
	q.initial_velocity_max = spd * 1.35
	q.scale_amount_min = 0.65
	q.scale_amount_max = 1.35
	q.angular_velocity_min = -35.0
	q.angular_velocity_max = 35.0
	q.angle_min = 0.0
	q.angle_max = 360.0
	q.color = Color(col.r, col.g, col.b, float(fx.get("p_alpha", 0.6)))
	q.mesh = _particle_quad(float(fx.get("p_size", 0.09)), col)
	q.position = Vector3(c.x, 1.55, c.z)
	q.visibility_aabb = AABB(Vector3(-ROOM_HALF_W - 1.0, -2.4, -ROOM_HALF_H - 1.0), Vector3(ROOM_HALF_W * 2.0 + 2.0, 5.0, ROOM_HALF_H * 2.0 + 2.0))
	add_child(q)


## 粒子用小方片（billboard 无光照、颜色/透明度取 CPUParticles3D.color；静态缓存复用）
func _particle_quad(size: float, col: Color) -> QuadMesh:
	var key := "%.3f|%s" % [size, col.to_html()]
	if _particle_mesh_cache.has(key):
		return _particle_mesh_cache[key] as QuadMesh
	var mat: StandardMaterial3D = null
	if _particle_mat_cache.has(key):
		mat = _particle_mat_cache[key] as StandardMaterial3D
	if mat == null:
		mat = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.billboard_keep_scale = true
		mat.vertex_color_use_as_albedo = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_particle_mat_cache[key] = mat
	var qm := QuadMesh.new()
	qm.size = Vector2(size, size)
	qm.material = mat
	_particle_mesh_cache[key] = qm
	return qm


func _add_room_label(pos: Vector3, text: String, color: Color, fsize := 36) -> Label3D:
	var lb := Label3D.new()
	lb.text = text
	lb.font = Loc.font()
	lb.font_size = fsize
	lb.pixel_size = 0.0085
	lb.modulate = color
	lb.outline_size = 14
	lb.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.position = pos
	add_child(lb)
	return lb


# ---------------------------------------------------------------- 运行期查询

func get_room(rid: String) -> Dictionary:
	if rooms.has(rid):
		return rooms[rid]
	return {}


func room_at(pos: Vector3) -> String:
	var p := Vector2(pos.x, pos.z)
	for rid in room_order:
		var r: Rect2 = rooms[rid]["rect"]
		if r.grow(0.25).has_point(p):
			return str(rid)
	return ""


func room_combat_rect(rid: String) -> Rect2:
	if not rooms.has(rid):
		return walk_bounds
	var r: Rect2 = rooms[rid]["rect"]
	return r.grow(-COMBAT_MARGIN)


func room_entry_pos(rid: String, from_rid: String) -> Vector3:
	if not rooms.has(rid):
		return spawn_point
	var c: Vector3 = rooms[rid]["center"]
	if from_rid == "" or not rooms.has(from_rid):
		return Vector3(c.x, 0.0, c.z + 2.4)
	var fc: Vector3 = rooms[from_rid]["center"]
	var d := fc - c
	d.y = 0.0
	var dir := d.normalized() if d.length() > 0.01 else Vector3(0.0, 0.0, 1.0)
	var px := c.x + dir.x * (ROOM_HALF_W - 2.4)
	var pz := c.z + dir.z * (ROOM_HALF_H - 2.0)
	return Vector3(px, 0.0, pz)


func monster_spawns(rid: String, count: int) -> Array:
	var out: Array = []
	if not rooms.has(rid) or count <= 0:
		return out
	# v2.4 夜晚词条「安静」：combat_delta=-1 → 普通战斗房怪物数 -1（最少 1）；精英房（type="elite" 或 elite=true）不减。
	# main 只按返回坐标的个数刷怪（for i in mons.size(): if i >= spawns.size(): break），所以少返回 1 个坐标即可。
	# v2.7 楼层类型（horde/elite）的额外怪由 main 在传入的 count 里加（DungeonFloorKind.extra_monsters），
	# 这里仍只做 quiet 的 -1：horde+quiet 普通战斗房净变化 0，精英房不受 quiet 影响。
	var spawn_count := count
	var room: Dictionary = rooms[rid]
	var is_plain_combat := str(room.get("type", "")) == "combat" and not bool(room.get("elite", false))
	var delta := NightModifier.combat_delta(night_mod) if is_plain_combat else 0
	if delta != 0:
		spawn_count = maxi(1, count + delta)
	var c: Vector3 = rooms[rid]["center"]
	var base_ang := -PI * 0.5 + float(abs(rid.hash()) % 5) * 0.22
	if spawn_count == 1:
		out.append(Vector3(c.x, 0.0, c.z - 1.6))
		return out
	for i in spawn_count:
		var ang := base_ang + TAU * float(i) / float(spawn_count)
		var px := c.x + cos(ang) * 3.5
		var pz := c.z + sin(ang) * 1.9
		px = clampf(px, c.x - 4.6, c.x + 4.6)
		pz = clampf(pz, c.z - 2.8, c.z + 2.8)
		out.append(Vector3(px, 0.0, pz))
	return out


func boss_spawn_pos(rid: String) -> Vector3:
	if rooms.has(rid):
		var room: Dictionary = rooms[rid]
		var bp: Variant = room.get("boss_pos", null)
		if bp is Vector3:
			return bp as Vector3
		return rooms[rid]["center"]
	return Vector3.ZERO


func portal_pos(kind: String) -> Vector3:
	var rid := ""
	match kind:
		"return":
			rid = return_room_id
		"next":
			rid = exit_room_id
		"rift":
			rid = rift_room_id
		_:
			return Vector3.ZERO
	if rid == "" or not rooms.has(rid):
		return Vector3.ZERO
	var room: Dictionary = rooms[rid]
	var pv: Variant = room.get("portal_pos", null)
	if pv is Vector3:
		return pv as Vector3
	return room["center"]


func portal_room_id(kind: String) -> String:
	match kind:
		"return":
			return return_room_id
		"next":
			return exit_room_id
		"rift":
			return rift_room_id
	return ""


func is_next_portal_unlocked() -> bool:
	if not is_boss_floor:
		return true
	if boss_room_id == "":
		return true
	var br: Dictionary = rooms.get(boss_room_id, {})
	return bool(br.get("cleared", false))


func set_next_portal_unlocked(on: bool) -> void:
	_next_portal_open = on
	_update_next_portal_visual()


func _update_next_portal_visual() -> void:
	if _next_ring_mat == null:
		return
	if _next_portal_open:
		_next_ring_mat.albedo_color = Color(0.46, 0.86, 1.0)
		_next_ring_mat.emission = Color(0.46, 0.86, 1.0)
		_next_ring_mat.emission_energy_multiplier = 1.45
	else:
		_next_ring_mat.albedo_color = Color(0.36, 0.24, 0.26)
		_next_ring_mat.emission = Color(0.62, 0.28, 0.30)
		_next_ring_mat.emission_energy_multiplier = 0.55


func open_chest(rid: String) -> bool:
	if not rooms.has(rid):
		return false
	var room: Dictionary = rooms[rid]
	if bool(room.get("chest_opened", false)):
		return false
	room["chest_opened"] = true
	# v2.4 周任务：开箱计数（WeeklyQuests 为全局类；SYS 实现前是安全空桩）
	WeeklyQuests.notify("chest")
	var node: Variant = room.get("chest_node")
	if node != null and is_instance_valid(node):
		(node as Node3D).visible = false
	return true


func reachable_from(from_id: String) -> Dictionary:
	var seen := {}
	if not rooms.has(from_id):
		return seen
	var q: Array = [from_id]
	seen[from_id] = true
	while not q.is_empty():
		var cur: String = str(q.pop_front())
		var rm: Dictionary = rooms[cur]
		for nid_v in rm.get("links", []):
			var ns := str(nid_v)
			if rooms.has(ns) and not seen.has(ns):
				seen[ns] = true
				q.append(ns)
	return seen


func find_path(from_id: String, to_id: String) -> Array:
	if from_id == "" or to_id == "" or not rooms.has(from_id) or not rooms.has(to_id):
		return []
	if from_id == to_id:
		return [from_id]
	var prev := {from_id: ""}
	var q: Array = [from_id]
	while not q.is_empty():
		var cur: String = str(q.pop_front())
		if cur == to_id:
			break
		var rm: Dictionary = rooms[cur]
		for nid_v in rm.get("links", []):
			var ns := str(nid_v)
			if rooms.has(ns) and not prev.has(ns):
				prev[ns] = cur
				q.append(ns)
	if not prev.has(to_id):
		return []
	var path: Array = []
	var at := to_id
	var guard := 0
	while at != "" and guard < 64:
		guard += 1
		path.push_front(at)
		at = str(prev.get(at, ""))
	return path


func uncleared_combat_rooms() -> Array:
	var out: Array = []
	for rid in room_order:
		var rm: Dictionary = rooms[rid]
		var rtype := str(rm["type"])
		# replica（v2.4 复制品教室）纯演出：不在列表里 → 不算战斗房、不阻塞清房/自动寻路
		if rtype in ["combat", "elite", "boss"] and not bool(rm.get("cleared", false)):
			out.append(str(rid))
	return out


# ---------------------------------------------------------------- 夜晚词条 / 复制品低语（v2.4）

func _hash_str(s: String) -> int:
	var v := 2166136261
	for i in s.length():
		v = (v ^ s.unicode_at(i)) & 0x7fffffff
		v = (v * 16777619) & 0x7fffffff
	return v


func _locale_is_en() -> bool:
	return Loc.locale == "en"


func _read_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if raw is Dictionary:
		return raw as Dictionary
	return {}


## 确定性排序：返回 0..count-1 的一个排列（按 salt|i 的哈希升序；并列时小下标优先）
func _score_order(count: int, salt: String) -> Array:
	var keys: Array = []
	for i in count:
		keys.append(_hash_str(salt + "|" + str(i)))
	var used: Array = []
	var out: Array = []
	while out.size() < count:
		var best := -1
		var best_key := 0
		for i in count:
			if used.has(i):
				continue
			var k: int = int(keys[i])
			if best < 0 or k < best_key:
				best = i
				best_key = k
		if best < 0:
			break
		used.append(best)
		out.append(best)
	return out


## 夜晚词条变化时应用：echo 才需要搭低语节点；quiet 在 monster_spawns() 即时生效；surge 由主代理乘数
func _apply_night_mod() -> void:
	_applied_night_mod = night_mod
	_clear_echo_whispers()
	if not _world_built:
		return
	if night_mod == "echo" and floor_num >= ECHO_MIN_FLOOR:
		_spawn_echo_whispers()


func _clear_echo_whispers() -> void:
	for e_v in _echo_nodes:
		var e: Dictionary = e_v
		var n_v: Variant = e.get("node")
		if n_v != null and is_instance_valid(n_v):
			(n_v as Node).queue_free()
	_echo_nodes.clear()


func _echo_candidate_positions() -> Array:
	var out: Array = []
	# 房间内（偏中心一侧，避开北侧房名牌）
	for rid in room_order:
		var room: Dictionary = rooms[rid]
		var c: Vector3 = room["center"]
		out.append(Vector3(c.x - 1.6, 1.78, c.z + 1.3))
	# 每条走廊中点（每条连边一次）
	var seen := {}
	for rid2 in room_order:
		var room2: Dictionary = rooms[rid2]
		for nid_v in room2.get("links", []):
			var ns := str(nid_v)
			if not rooms.has(ns):
				continue
			var ka := str(rid2) + "|" + ns
			var kb := ns + "|" + str(rid2)
			if seen.has(ka) or seen.has(kb):
				continue
			seen[ka] = true
			var ca: Vector3 = rooms[rid2]["center"]
			var cb: Vector3 = rooms[ns]["center"]
			var mid := (ca + cb) * 0.5
			out.append(Vector3(mid.x, 1.72, mid.z))
	return out


func _localized_echo(ld: Dictionary) -> String:
	var use_en := _locale_is_en()
	var label := str(ld.get("label", ""))
	var text := str(ld.get("text", ""))
	if use_en:
		var le := str(ld.get("label_en", ""))
		var te := str(ld.get("text_en", ""))
		if le != "":
			label = le
		if te != "":
			text = te
	if text == "":
		return ""
	if label != "":
		return label + " · " + text
	return text


## echo 回音之夜（第 100 层起）：2–3 个漂浮低语点，淡入淡出循环（周期 6–10s，最高 alpha 0.55）
func _spawn_echo_whispers() -> void:
	var cfg := _read_json_dict(ECHO_LINES_PATH)
	if cfg.is_empty():
		return
	var raw_lines: Variant = cfg.get("lines", [])
	if not (raw_lines is Array):
		return
	var eligible: Array = []
	for lv in raw_lines:
		if not (lv is Dictionary):
			continue
		var ld: Dictionary = lv
		if floor_num < int(ld.get("min_floor", 1)):
			continue
		var t := _localized_echo(ld)
		if t != "":
			eligible.append(t)
	if eligible.is_empty():
		return
	var positions := _echo_candidate_positions()
	if positions.is_empty():
		return
	var want := 2 + (_hash_str(str(floor_num) + "|echo_n") % 2)
	want = mini(want, mini(eligible.size(), positions.size()))
	if want <= 0:
		return
	var line_order := _score_order(eligible.size(), str(floor_num) + "|echo_line")
	var pos_order := _score_order(positions.size(), str(floor_num) + "|echo_pos")
	var base_col := Color(0.78, 0.84, 1.0)
	for i in want:
		var text: String = str(eligible[int(line_order[i])])
		var pos: Vector3 = positions[int(pos_order[i])]
		var lb := Label3D.new()
		lb.text = text
		lb.font = Loc.font()
		lb.font_size = 28
		lb.pixel_size = 0.0085
		lb.modulate = Color(base_col.r, base_col.g, base_col.b, 0.0)
		lb.outline_size = 14
		lb.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.position = pos
		add_child(lb)
		var period := 6.0 + float(_hash_str("%d|echo_p|%d" % [floor_num, i]) % 40) * 0.1
		var phase := float(_hash_str("%d|echo_ph|%d" % [floor_num, i]) % 100) * 0.1
		_echo_nodes.append({"node": lb, "period": period, "phase": phase, "color": base_col, "max_alpha": ECHO_MAX_ALPHA})


func _update_echo_nodes() -> void:
	if _echo_nodes.is_empty():
		return
	for e_v in _echo_nodes:
		var e: Dictionary = e_v
		var n_v: Variant = e.get("node")
		if n_v == null or not is_instance_valid(n_v):
			continue
		var lb := n_v as Label3D
		if lb == null:
			continue
		var period := maxf(1.0, float(e.get("period", 8.0)))
		var frac := fposmod(_t + float(e.get("phase", 0.0)), period) / period
		var a := float(e.get("max_alpha", ECHO_MAX_ALPHA)) * sin(PI * frac)
		if a < 0.0:
			a = 0.0
		var col: Color = e.get("color", Color(0.78, 0.84, 1.0))
		lb.modulate = Color(col.r, col.g, col.b, a)


func _player_node() -> Node3D:
	if _player_cache != null and is_instance_valid(_player_cache):
		return _player_cache
	_player_cache = null
	var main_node := get_node_or_null("/root/Main")
	if main_node != null:
		var pv: Variant = main_node.get("player")
		if pv != null and pv is Node3D and is_instance_valid(pv as Node3D):
			_player_cache = pv as Node3D
			return _player_cache
	return null


func _replica_lines() -> Array:
	if _replica_lines_loaded:
		return _replica_lines_cache
	_replica_lines_loaded = true
	_replica_lines_cache = []
	var cfg := _read_json_dict(REPLICA_LINES_PATH)
	if cfg.is_empty():
		return _replica_lines_cache
	var raw_v: Variant = cfg.get("lines", [])
	if not (raw_v is Array):
		return _replica_lines_cache
	var raw: Array = raw_v
	var use_en := _locale_is_en()
	for i in raw.size():
		var item: Variant = raw[i]
		var t := ""
		if item is Dictionary:
			var d: Dictionary = item
			t = str(d.get("text", ""))
			if use_en:
				var te := str(d.get("text_en", ""))
				if te != "":
					t = te
		else:
			t = str(item)
		if t != "":
			_replica_lines_cache.append(t)
	return _replica_lines_cache


func _clear_replica_whispers() -> void:
	for seq_v in _replica_active:
		var seq: Dictionary = seq_v
		for n_v in seq.get("nodes", []):
			if n_v != null and is_instance_valid(n_v):
				(n_v as Node).queue_free()
	_replica_active.clear()


func _update_replica_trigger() -> void:
	if _replica_rooms.is_empty():
		return
	var p := _player_node()
	if p == null:
		return
	var ppos := Vector2(p.position.x, p.position.z)
	for rid_v in _replica_rooms:
		var rid := str(rid_v)
		if not rooms.has(rid):
			continue
		var room: Dictionary = rooms[rid]
		if bool(room.get("replica_shown", false)):
			continue
		var r: Rect2 = room["rect"]
		if r.grow(0.25).has_point(ppos):
			_trigger_replica_room(rid)


func _trigger_replica_room(rid: String) -> void:
	# 每次进入这层只触发一次；不改 bounds / 不弹对白 / 不锁玩家 —— 仅逐条浮现 2–3 句低语
	var room: Dictionary = rooms.get(rid, {})
	if room.is_empty():
		return
	room["replica_shown"] = true
	var lines := _replica_lines()
	if lines.is_empty():
		return
	var order := _score_order(lines.size(), "%d|%s|replica" % [floor_num, rid])
	var want := 2 + (_hash_str("%d|%s|replica_n" % [floor_num, rid]) % 2)
	want = mini(want, lines.size())
	if want <= 0:
		return
	var c: Vector3 = room["center"]
	var offsets := [
		Vector3(c.x - 2.4, 2.05, c.z + 0.2),
		Vector3(c.x + 1.9, 2.20, c.z - 0.4),
		Vector3(c.x - 0.3, 2.35, c.z + 1.2),
	]
	var nodes: Array = []
	for i in want:
		var text: String = str(lines[int(order[i])])
		var lb := Label3D.new()
		lb.text = text
		lb.font = Loc.font()
		lb.font_size = 28
		lb.pixel_size = 0.0085
		lb.modulate = Color(0.92, 0.93, 0.98, 0.0)
		lb.outline_size = 14
		lb.outline_modulate = Color(0.0, 0.0, 0.0, 0.92)
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.no_depth_test = true
		lb.visible = false
		var off: Vector3 = offsets[i % offsets.size()]
		lb.position = off
		add_child(lb)
		nodes.append(lb)
	_replica_active.append({"room_id": rid, "nodes": nodes, "i": 0, "phase": 0, "t": 0.0})


func _update_replica_whispers(delta: float) -> void:
	if _replica_active.is_empty():
		return
	var finished: Array = []
	for seq_v in _replica_active:
		var seq: Dictionary = seq_v
		var nodes: Array = seq.get("nodes", [])
		var i: int = int(seq.get("i", 0))
		if i >= nodes.size():
			finished.append(seq)
			continue
		var lb_v: Variant = nodes[i]
		if lb_v == null or not is_instance_valid(lb_v):
			seq["i"] = i + 1
			seq["phase"] = 0
			seq["t"] = 0.0
			if int(seq["i"]) >= nodes.size():
				finished.append(seq)
			continue
		var lb := lb_v as Label3D
		if lb == null:
			seq["i"] = i + 1
			seq["phase"] = 0
			seq["t"] = 0.0
			if int(seq["i"]) >= nodes.size():
				finished.append(seq)
			continue
		var t: float = float(seq.get("t", 0.0)) + delta
		seq["t"] = t
		var phase: int = int(seq.get("phase", 0))
		var base := Color(0.92, 0.93, 0.98, 1.0)
		if phase == 0:
			lb.visible = true
			var k := clampf(t / REPLICA_FADE_IN, 0.0, 1.0)
			lb.modulate = Color(base.r, base.g, base.b, REPLICA_MAX_ALPHA * k)
			if t >= REPLICA_FADE_IN:
				seq["phase"] = 1
				seq["t"] = 0.0
		elif phase == 1:
			lb.modulate = Color(base.r, base.g, base.b, REPLICA_MAX_ALPHA)
			if t >= REPLICA_HOLD:
				seq["phase"] = 2
				seq["t"] = 0.0
		else:
			var k2 := 1.0 - clampf(t / REPLICA_FADE_OUT, 0.0, 1.0)
			lb.modulate = Color(base.r, base.g, base.b, REPLICA_MAX_ALPHA * k2)
			if t >= REPLICA_FADE_OUT:
				lb.visible = false
				seq["i"] = i + 1
				seq["phase"] = 0
				seq["t"] = 0.0
				if int(seq["i"]) >= nodes.size():
					finished.append(seq)
	for seq_f in finished:
		var fseq: Dictionary = seq_f
		for n_v in fseq.get("nodes", []):
			if n_v != null and is_instance_valid(n_v):
				(n_v as Node).queue_free()
		_replica_active.erase(fseq)


func _process(delta: float) -> void:
	_t += delta
	if _applied_night_mod != night_mod:
		# 主代理在 add_child 之后才赋值 night_mod 也能生效（下一帧补齐）
		_apply_night_mod()
	for f_v in _floaters:
		var f: Dictionary = f_v
		var node: Variant = f.get("node")
		if node == null or not is_instance_valid(node):
			continue
		var n3: Node3D = node as Node3D
		n3.position.y = float(f.get("base_y", 2.2)) + sin(_t * 1.1 + float(f.get("phase", 0.0))) * 0.12
		n3.rotation.y += delta * 0.45
	_update_echo_nodes()
	_update_replica_trigger()
	_update_replica_whispers(delta)
