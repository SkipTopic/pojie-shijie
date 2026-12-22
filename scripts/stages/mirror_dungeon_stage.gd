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

var floor_num := 1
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

var _edge_built: Dictionary = {}
var _floaters: Array = []
var _t := 0.0
var _next_ring_mat: StandardMaterial3D = null
var _return_ring_mat: StandardMaterial3D = null
var _rift_ring_mat: StandardMaterial3D = null
var _portal_mats: Dictionary = {}
var _next_portal_open := true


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
			"floor": floor_num, "theme": "mirror_corridor", "is_boss": false, "boss": "",
			"rooms": [
				{"id": "r0", "type": "entrance", "col": 2, "row": 2, "links": ["r1", "r2"], "monsters": [], "chest": false, "portal": "return", "event": ""},
				{"id": "r1", "type": "combat", "col": 3, "row": 2, "links": ["r0", "r2"], "monsters": ["mirror_shard", "mirror_wisp"], "chest": false, "portal": "", "event": ""},
				{"id": "r2", "type": "exit", "col": 4, "row": 2, "links": ["r1"], "monsters": [], "chest": false, "portal": "next", "event": ""},
				{"id": "r3", "type": "rift", "col": 2, "row": 3, "links": ["r0"], "monsters": [], "chest": false, "portal": "rift", "event": ""},
			],
			"portals": {"return": "r0", "next": "r2", "rift": "r3"},
		}
	theme_id = str(layout.get("theme", "mirror_corridor"))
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


# ---------------------------------------------------------------- 3D 搭建

func _build_world() -> void:
	var style := _style_for(theme_id)
	rooms.clear()
	room_order.clear()
	_edge_built.clear()
	_floaters.clear()
	_portal_mats.clear()
	_next_ring_mat = null
	_return_ring_mat = null
	_rift_ring_mat = null
	var bg_c: Color = style["bg"]
	add_env(bg_c, Color(0.62, 0.68, 0.92), 0.80, true, style["fog"], 0.014)
	add_plane(Vector3(0.0, -0.06, 0.0), Vector2(150.0, 120.0), Color(0.02, 0.025, 0.045))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58.0, 24.0, 0.0)
	sun.light_energy = 0.36
	sun.light_color = Color(0.74, 0.84, 1.0)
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
		}
		room_order.append(rid)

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


func _build_room(rid: String, style: Dictionary) -> void:
	var room: Dictionary = rooms[rid]
	var c: Vector3 = room["center"]
	var rtype := str(room["type"])
	var accent: Color = style["accent"]
	var floor_c: Color = style["floor"]
	var grid_c: Color = style["grid"]
	# 地板 + 网格 + 边线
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
			_return_ring_mat = _add_portal(ppos, Color(0.36, 0.86, 1.0), Loc.t("dungeon.portal.return"), false)
			_add_room_label(Vector3(c.x, 1.85, c.z - ROOM_HALF_H + 1.15), Loc.t("dungeon.room.entrance"), accent, 38)
			# 入口地面导引条 + 中央镜纹
			add_box(Vector3(c.x, 0.018, c.z + 1.0), Vector3(0.12, 0.02, 3.4), accent, 1.1)
			_add_floor_ring(c, 2.1, accent.darkened(0.15), 0.55)
		"exit":
			var npos := Vector3(c.x, 0.0, c.z - 0.3)
			room["portal_pos"] = npos
			var nfloor := mini(200, floor_num + 1)
			_next_ring_mat = _add_portal(npos, Color(0.46, 0.86, 1.0), Loc.tf("dungeon.portal.next", {"n": nfloor}), true)
			_add_room_label(Vector3(c.x, 1.9, c.z - ROOM_HALF_H + 1.15), Loc.t("dungeon.room.exit"), accent, 38)
		"boss":
			room["boss_pos"] = Vector3(c.x, 0.0, c.z - 0.6)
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
			_rift_ring_mat = _add_portal(rpos, Color(0.86, 0.46, 1.0), Loc.t("dungeon.portal.rift"), false)
			_add_floor_ring(rpos, 1.5, Color(0.82, 0.42, 1.0), 0.9)
			_add_room_label(Vector3(c.x, 1.85, c.z - ROOM_HALF_H + 1.15), Loc.t("dungeon.room.rift"), Color(0.88, 0.62, 1.0), 36)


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


func _wall(pos: Vector3, size: Vector3, style: Dictionary) -> void:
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
	if absf(ca.x - cb.x) > absf(ca.z - cb.z):
		var left := minf(ca.x, cb.x) + ROOM_HALF_W
		var right := maxf(ca.x, cb.x) - ROOM_HALF_W
		var length := maxf(right - left, 0.6)
		var midx := (left + right) * 0.5
		var z := ca.z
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
		add_plane(Vector3(x, 0.0, midz), Vector2(CORRIDOR_HALF * 2.0, length2), floor_c)
		add_box(Vector3(x, 0.014, midz), Vector3(0.05, 0.014, length2), trim_c, 0.9)
		_wall(Vector3(x - (CORRIDOR_HALF + WALL_T * 0.5), 0.0, midz), Vector3(WALL_T, WALL_H, length2 + WALL_T * 2.0), style)
		_wall(Vector3(x + (CORRIDOR_HALF + WALL_T * 0.5), 0.0, midz), Vector3(WALL_T, WALL_H, length2 + WALL_T * 2.0), style)


func _build_lights(style: Dictionary) -> void:
	var accent: Color = style["accent"]
	var count := 0
	for rid in room_order:
		var room: Dictionary = rooms[rid]
		var rtype := str(room["type"])
		if rtype in ["entrance", "exit", "boss", "shop", "rest", "rift", "elite", "treasure"]:
			if count >= 6:
				break
			var c: Vector3 = room["center"]
			add_omni(Vector3(c.x, 3.4, c.z), accent.lerp(Color(0.8, 0.86, 1.0), 0.45), 1.0, 12.0)
			count += 1


func _add_portal(pos: Vector3, color: Color, text: String, stairs: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.35
	var ring := MeshInstance3D.new()
	var rcm := CylinderMesh.new()
	rcm.top_radius = 0.88
	rcm.bottom_radius = 0.88
	rcm.height = 0.035
	ring.mesh = rcm
	ring.material_override = mat
	ring.position = Vector3(pos.x, 0.03, pos.z)
	add_child(ring)
	var inner := MeshInstance3D.new()
	var icm := CylinderMesh.new()
	icm.top_radius = 0.64
	icm.bottom_radius = 0.64
	icm.height = 0.045
	inner.mesh = icm
	var imat := make_mat(color.darkened(0.55), 0.55)
	inner.material_override = imat
	inner.position = Vector3(pos.x, 0.04, pos.z)
	add_child(inner)
	# 门框立柱 + 顶梁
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
	# 镜中商人小摊（不挡路，放北侧）
	add_box(Vector3(c.x, 0.45, c.z - 2.8), Vector3(3.2, 0.9, 0.7), Color(0.22, 0.18, 0.24))
	add_box(Vector3(c.x, 0.93, c.z - 2.8), Vector3(3.4, 0.08, 0.86), accent.lerp(Color(0.8, 0.66, 0.36), 0.5), 0.5)
	for side in [-1.0, 1.0]:
		add_box(Vector3(c.x + 1.55 * side, 1.55, c.z - 2.8), Vector3(0.12, 1.3, 0.12), Color(0.16, 0.14, 0.2))
		add_box(Vector3(c.x + 1.55 * side, 2.2, c.z - 2.8), Vector3(0.16, 0.08, 0.16), accent, 1.4)
	add_box(Vector3(c.x, 2.18, c.z - 2.8), Vector3(3.34, 0.10, 0.86), Color(0.30, 0.22, 0.28))
	for i in 3:
		add_box(Vector3(c.x - 0.9 + float(i) * 0.9, 1.04, c.z - 2.72), Vector3(0.34, 0.16, 0.24), [Color(0.8, 0.42, 0.36), Color(0.42, 0.72, 0.86), Color(0.86, 0.78, 0.44)][i], 0.4)


func _add_rest_prop(c: Vector3, accent: Color) -> void:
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
	var c: Vector3 = rooms[rid]["center"]
	var base_ang := -PI * 0.5 + float(abs(rid.hash()) % 5) * 0.22
	if count == 1:
		out.append(Vector3(c.x, 0.0, c.z - 1.6))
		return out
	for i in count:
		var ang := base_ang + TAU * float(i) / float(count)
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
		if rtype in ["combat", "elite", "boss"] and not bool(rm.get("cleared", false)):
			out.append(str(rid))
	return out


func _process(delta: float) -> void:
	_t += delta
	for f_v in _floaters:
		var f: Dictionary = f_v
		var node: Variant = f.get("node")
		if node == null or not is_instance_valid(node):
			continue
		var n3: Node3D = node as Node3D
		n3.position.y = float(f.get("base_y", 2.2)) + sin(_t * 1.1 + float(f.get("phase", 0.0))) * 0.12
		n3.rotation.y += delta * 0.45
