class_name SchoolZoneStage
extends StageBase
## 临江二中 1 楼分区场景（v1.1 重建：只渲染走廊地面 + 墙体 + 门，不渲染教室 / 厕所 / 办公室 / 社团内部）
## 尺寸标准（1 单位 = 1 米，x 向东、z 向南；镜头在南侧上方朝北看）：
##   墙高 2.80m（南北向墙、东西向走廊的北墙、端墙）· 剖切墙 1.05m（仅东西向走廊的南墙：镜头同侧，不剖切会挡住走廊）
##   墙厚 0.16m · 门板高 2.10m / 门框高 2.20m / 门宽 1.00m · 走廊净宽 3.00m（墙中线）
##   机位 cam_offset=(0,12.8,6.1) / cam_look_offset=(0,0.7,-0.5)，俯角约 61.4°（与教室 classroom 一致）
## 门全部贴装在走廊侧墙面（墙保持实心，不切门洞）；门名 Label 挂在门上方；门锁状态用门上的小牌区分
## 运行期数据（exit 出口、door 门、spawn 出生点）由 main 读取处理；几何/灯光/标签烘焙进 scenes/maps/school_1f_*.tscn

@export var zone := "southmost"   # southmost / south / mid / office / north / east_upper / east_lower / clubs / garden

const WALL_H := 2.8            # 墙高（= 走廊净高）2.80m
const CUT_H := 1.05            # 剖切墙高（仅镜头同侧的南墙）
const WALL_T := 0.16           # 墙厚 0.16m
const DOOR_W := 1.0            # 门宽（门框立柱之间）1.00m
const DOOR_H := 2.1            # 门板高 2.10m
const FRAME_H := 2.2           # 门框高（立柱 / 门楣外沿）2.20m
const DOOR_T := 0.06           # 门板厚 0.06m
const MAGIC_DOOR_POINT := Vector3(-0.65, 0.0, 5.4)   # 社团部门走廊 · 魔术部门口（第一章剧情模式触发点）
const CAT_SAVE_POS := Vector3(2.1, 0.0, 2.5)         # 中间花园 · 小猫存档点（v1.8）
const CAT_SAVE_DIST := 1.55
const CAM_OFFSET := Vector3(0.0, 12.8, 6.1)
const CAM_LOOK_OFFSET := Vector3(0.0, 0.7, -0.5)
## 门牌 Label 高度：墙高 2.8m，挂在墙顶上方一点，避免卡进墙体（作者 2026-12-22 反馈）
const LABEL_Y := 3.12

## 学校 1 楼分区游走 NPC（v1.5）：每个场景 1–2 个，有碰撞、可对话（data/npc_dialogues/ 日期轮换台词池）
## office 区域为老师；其余为学生（聊吃的 / 吐槽作业 / 游戏 / 小说漫画等）
const ROAMERS := {
	"southmost": [
		{"id": "npc_school_food", "model": "student_a", "pos": Vector2(0.3, -7.2), "bounds": Rect2(-0.75, -10.2, 2.1, 4.6), "speed": 0.80},
		{"id": "npc_school_gamer", "model": "student_b", "pos": Vector2(-4.5, 2.5), "bounds": Rect2(-8.0, 1.4, 8.8, 2.0), "speed": 0.85},
	],
	"south": [
		{"id": "npc_school_complainer", "model": "student_c", "pos": Vector2(1.7, -2.0), "bounds": Rect2(0.5, -7.8, 2.0, 10.8), "speed": 0.80},
	],
	"mid": [
		{"id": "npc_school_reader", "model": "student_a", "pos": Vector2(1.7, -4.5), "bounds": Rect2(0.5, -8.5, 2.0, 10.2), "speed": 0.75},
		{"id": "npc_school_art", "model": "student_b", "pos": Vector2(6.5, -0.9), "bounds": Rect2(4.0, -2.0, 6.2, 2.2), "speed": 0.80},
	],
	"office": [
		{"id": "npc_teacher_zhou", "model": "town_walk_aunt", "pos": Vector2(-5.5, 0.0), "bounds": Rect2(-10.6, -0.95, 20.6, 1.9), "speed": 0.70},
		{"id": "npc_teacher_he", "model": "town_xu_clerk", "pos": Vector2(4.0, 0.0), "bounds": Rect2(-10.6, -0.95, 20.6, 1.9), "speed": 0.72},
	],
	"north": [
		{"id": "npc_school_sports", "model": "student_c", "pos": Vector2(1.8, -4.0), "bounds": Rect2(0.5, -8.0, 2.0, 9.0), "speed": 0.82},
	],
	"east_upper": [
		{"id": "npc_school_music", "model": "student_b", "pos": Vector2(2.3, -4.0), "bounds": Rect2(1.4, -8.0, 2.2, 11.2), "speed": 0.80},
	],
	"east_lower": [
		{"id": "npc_school_anime", "model": "student_a", "pos": Vector2(2.5, -5.0), "bounds": Rect2(1.4, -8.5, 2.2, 5.0), "speed": 0.80},
	],
	"clubs": [
		{"id": "npc_school_club", "model": "student_c", "pos": Vector2(0.55, 2.2), "bounds": Rect2(-1.05, -8.0, 2.1, 14.8), "speed": 0.78},
		{"id": "npc_school_reader", "model": "student_a", "pos": Vector2(-0.5, -3.5), "bounds": Rect2(-1.05, -8.0, 2.1, 14.8), "speed": 0.72},
	],
	"garden": [
		{"id": "npc_school_art", "model": "student_b", "pos": Vector2(-2.6, -2.6), "bounds": Rect2(-4.0, -3.6, 8.0, 1.9), "speed": 0.70},
	],
}

const C_CORRIDOR := Color(0.58, 0.61, 0.66)
const C_WALL := Color(0.86, 0.82, 0.73)
const C_WALL_OUT := Color(0.72, 0.68, 0.6)
const C_CAP := Color(0.36, 0.31, 0.26)
const C_BASE := Color(0.12, 0.11, 0.11)
const C_DOOR := Color(0.44, 0.3, 0.19)
const C_DOOR_IN := Color(0.5, 0.36, 0.23)
const C_FRAME := Color(0.3, 0.21, 0.14)
const C_METAL := Color(0.32, 0.34, 0.38)
const C_ARROW := Color(0.98, 0.82, 0.36)
const C_MAT := Color(0.2, 0.34, 0.4)
const C_TREE := Color(0.2, 0.42, 0.28)
const C_TRUNK := Color(0.42, 0.3, 0.2)
const C_GRASS := Color(0.24, 0.38, 0.25)
const C_PATH := Color(0.56, 0.55, 0.52)
const C_HEDGE := Color(0.18, 0.36, 0.22)

var exits: Array = []          # [{id, to, spawn, rect: Rect2(x, z, w, d)}]
var doors: Array = []          # [{kind, pos: Vector3, axis, locked, face, no, side, name, prompt_key, radius}]
var spawn_points: Dictionary = {}   # id -> {pos: Vector3, yaw: float}
var _data_only := false
var _runtime_done := false


func _ready() -> void:
	if baked:
		bind_baked()
		return
	player_model = "res://assets/models/characters/lin_zhou.glb"
	bgm = "bgm_town.mp3"
	cam_offset = CAM_OFFSET
	cam_look_offset = CAM_LOOK_OFFSET
	add_env(Color(0.06, 0.07, 0.1), Color(1.0, 0.95, 0.86), 0.62)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, 62.0, 0.0)
	sun.light_energy = 0.4
	sun.light_color = Color(1.0, 0.95, 0.84)
	add_child(sun)
	_build_zone()
	if not bake_skip_runtime:
		_setup_runtime()


## 烘焙场景加载后：只重建运行期数据（出口/门/出生点），不再生成几何
func bind_baked() -> void:
	super.bind_baked()
	_data_only = true
	exits.clear()
	doors.clear()
	spawn_points.clear()
	_build_zone()
	_data_only = false
	_setup_runtime()


## 运行期对象：分区里来回走动的可对话 NPC（有碰撞；位置同步到 npcs 字典供 main 交互判定）
func _setup_runtime() -> void:
	if _runtime_done:
		return
	_runtime_done = true
	if zone == "garden":
		_build_cat_save_point()
	var defs_v: Variant = ROAMERS.get(zone, [])
	if not (defs_v is Array):
		return
	for def_v in defs_v:
		if not (def_v is Dictionary):
			continue
		var def: Dictionary = def_v
		var wid := str(def.get("id", ""))
		var pos2: Vector2 = def.get("pos", Vector2.ZERO)
		var bounds: Rect2 = def.get("bounds", Rect2(-1, -1, 2, 2))
		var w := add_wanderer(wid, str(def.get("model", "student_a")), Vector3(pos2.x, 0.0, pos2.y), bounds, float(def.get("speed", 0.8)))
		w.talkable = true
		w.talk_radius = 2.0
		var npc := {
			"id": wid, "name": DialogueDB.char_name(wid), "node": w, "rig": w.rig,
			"pos": w.position, "radius": 2.0, "prompt": Loc.t("ui.hud.talk"), "wanderer": w,
		}
		w.talk_npc = npc
		npcs.append(npc)


func _build_zone() -> void:
	match zone:
		"southmost":
			_build_southmost()
		"south":
			_build_south()
		"mid":
			_build_mid()
		"office":
			_build_office()
		"north":
			_build_north()
		"east_upper":
			_build_east_upper()
		"east_lower":
			_build_east_lower()
		"clubs":
			_build_clubs()
		_:
			_build_garden()


## 中间花园 · 小猫存档点（运行期生成，不烘焙）：小橘猫 + 小垫子 + 名牌 + 交互时的「喵～」气泡
func _build_cat_save_point() -> void:
	if get_node_or_null("CatSavePoint") != null:
		return
	var root := Node3D.new()
	root.name = "CatSavePoint"
	root.position = CAT_SAVE_POS
	root.rotation_degrees = Vector3(0.0, 165.0, 0.0)
	add_child(root)
	obstacles.append(Rect2(CAT_SAVE_POS.x - 0.28, CAT_SAVE_POS.z - 0.28, 0.56, 0.56))
	var c_orange := Color(0.92, 0.65, 0.34)
	var c_dark := Color(0.78, 0.48, 0.22)
	var c_cream := Color(0.98, 0.93, 0.82)
	# 垫子
	var rug := MeshInstance3D.new()
	var rug_mesh := CylinderMesh.new()
	rug_mesh.top_radius = 0.44
	rug_mesh.bottom_radius = 0.44
	rug_mesh.height = 0.02
	rug.mesh = rug_mesh
	rug.material_override = make_mat(Color(0.62, 0.38, 0.28))
	rug.position = Vector3(0.0, 0.011, 0.0)
	root.add_child(rug)
	# 身体 / 胸口
	_cat_ball(root, Vector3(0.0, 0.27, 0.0), 0.21, c_orange, Vector3(1.0, 1.15, 0.92))
	_cat_ball(root, Vector3(0.0, 0.29, 0.125), 0.125, c_cream, Vector3(0.95, 1.05, 0.55))
	# 头 / 脸颊 / 耳朵
	_cat_ball(root, Vector3(0.0, 0.55, 0.05), 0.17, c_orange, Vector3(1.0, 0.95, 0.95))
	_cat_ball(root, Vector3(0.0, 0.50, 0.18), 0.075, c_cream, Vector3(1.25, 0.8, 0.75))
	_cat_cone(root, Vector3(-0.105, 0.69, 0.03), 0.072, 0.15, c_dark, Vector3(0.0, 0.0, 14.0))
	_cat_cone(root, Vector3(0.105, 0.69, 0.03), 0.072, 0.15, c_dark, Vector3(0.0, 0.0, -14.0))
	# 眼睛 / 鼻子 / 项圈铃铛
	_cat_ball(root, Vector3(-0.075, 0.605, 0.182), 0.026, Color(0.08, 0.06, 0.06), Vector3(1.0, 1.0, 0.7))
	_cat_ball(root, Vector3(0.075, 0.605, 0.182), 0.026, Color(0.08, 0.06, 0.06), Vector3(1.0, 1.0, 0.7))
	_cat_ball(root, Vector3(0.0, 0.54, 0.232), 0.022, Color(0.95, 0.55, 0.55), Vector3(1.2, 0.8, 0.7))
	var collar := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.13
	cm.bottom_radius = 0.15
	cm.height = 0.04
	collar.mesh = cm
	collar.material_override = make_mat(Color(0.82, 0.24, 0.24))
	collar.position = Vector3(0.0, 0.41, 0.03)
	root.add_child(collar)
	_cat_ball(root, Vector3(0.0, 0.37, 0.155), 0.028, Color(0.98, 0.82, 0.3), Vector3.ONE)
	# 前爪
	_cat_ball(root, Vector3(-0.095, 0.06, 0.135), 0.055, c_cream, Vector3(1.0, 0.75, 1.35))
	_cat_ball(root, Vector3(0.095, 0.06, 0.135), 0.055, c_cream, Vector3(1.0, 0.75, 1.35))
	# 尾巴（三段弯曲）
	_cat_ball(root, Vector3(0.17, 0.12, -0.16), 0.06, c_orange, Vector3(1.0, 0.9, 1.1))
	_cat_ball(root, Vector3(0.27, 0.17, -0.14), 0.05, c_orange, Vector3.ONE)
	_cat_ball(root, Vector3(0.34, 0.23, -0.09), 0.04, c_cream, Vector3.ONE)
	# 名牌 + 「喵～」气泡
	var label := Label3D.new()
	label.name = "CatLabel"
	label.text = Loc.t("save.cat_label")
	label.font = font()
	label.font_size = 34
	label.pixel_size = 0.007
	label.modulate = Color(1.0, 0.94, 0.72)
	label.outline_size = 14
	label.outline_modulate = Color(0, 0, 0, 0.88)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position = Vector3(0.0, 1.35, 0.0)
	root.add_child(label)
	var meow := Label3D.new()
	meow.name = "MeowBubble"
	meow.text = Loc.t("ui.school.cat_meow")
	meow.font = font()
	meow.font_size = 52
	meow.pixel_size = 0.009
	meow.modulate = Color(1.0, 0.93, 0.68)
	meow.outline_size = 18
	meow.outline_modulate = Color(0, 0, 0, 0.92)
	meow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	meow.no_depth_test = true
	meow.position = Vector3(0.0, 1.72, 0.0)
	meow.visible = false
	root.add_child(meow)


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


func show_cat_meow(show := true) -> void:
	var lb := get_node_or_null("CatSavePoint/MeowBubble") as Label3D
	if lb == null:
		return
	lb.visible = show
	if show:
		lb.text = Loc.t("ui.school.cat_meow")
		lb.scale = Vector3.ONE * 0.65
		var tw := create_tween()
		tw.tween_property(lb, "scale", Vector3.ONE * 1.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## 出生点：返回 {pos: Vector3, yaw: float}（找不到时回落到场景默认出生点）
func spawn_pos(id: String) -> Dictionary:
	if spawn_points.has(id):
		return spawn_points[id]
	if spawn_points.has("default"):
		return spawn_points["default"]
	return {"pos": spawn_point, "yaw": spawn_yaw}


## 第一章剧情：偷听完后推开魔术部的门（门板绕门轴转开 + 门缝暖光）
func open_club_door() -> void:
	var pivot := get_node_or_null("MagicDoorPivot") as Node3D
	if pivot != null:
		var tw := create_tween()
		tw.tween_property(pivot, "rotation:y", -1.05, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var glow := get_node_or_null("MagicDoorGlow") as MeshInstance3D
	if glow != null:
		glow.visible = true
	var omni := get_node_or_null("MagicDoorOmni") as OmniLight3D
	if omni != null:
		omni.light_energy = 1.35
		omni.omni_range = 7.0


func zone_title() -> String:
	match zone:
		"southmost":
			return "1楼最南部"
		"south":
			return "1楼南部"
		"mid":
			return "1楼中部"
		"office":
			return "1楼教室办公室区域"
		"north":
			return "1楼北部"
		"east_upper":
			return "1楼东部上"
		"east_lower":
			return "1楼东下"
		"clubs":
			return "学校社团部门"
		_:
			return "中间花园"


# ================================================================ 通用搭建工具（_data_only 时只登记数据）

func _box(pos: Vector3, size: Vector3, color: Color, emission := 0.0) -> void:
	if _data_only:
		return
	add_box(pos, size, color, emission)


func _solid(pos: Vector3, size: Vector3, color: Color) -> void:
	if _data_only:
		return
	add_solid_box(pos, size, color)


func _label(pos: Vector3, text: String, fsize := 44, color := Color(0.96, 0.97, 1.0), pixel := 0.011) -> void:
	if _data_only:
		return
	add_label(pos, text, fsize, color, pixel, true)


func _light(pos: Vector3, color := Color(1.0, 0.94, 0.84), energy := 0.85, light_range := 11.0) -> void:
	if _data_only:
		return
	add_omni(pos, color, energy, light_range)


## 全高墙：沿 x 方向（东西走向，位于 z 处，跨 x0..x1），高 2.8m
func _wx(z: float, x0: float, x1: float, color := C_WALL) -> void:
	if _data_only or x1 - x0 < 0.05:
		return
	add_solid_box(Vector3((x0 + x1) * 0.5, WALL_H * 0.5, z), Vector3(x1 - x0, WALL_H, WALL_T), color)
	add_box(Vector3((x0 + x1) * 0.5, WALL_H + 0.03, z), Vector3(x1 - x0, 0.06, WALL_T + 0.08), C_CAP)


## 全高墙：沿 z 方向（南北走向，位于 x 处，跨 z0..z1），高 2.8m
func _wz(x: float, z0: float, z1: float, color := C_WALL) -> void:
	if _data_only or z1 - z0 < 0.05:
		return
	add_solid_box(Vector3(x, WALL_H * 0.5, (z0 + z1) * 0.5), Vector3(WALL_T, WALL_H, z1 - z0), color)
	add_box(Vector3(x, WALL_H + 0.03, (z0 + z1) * 0.5), Vector3(WALL_T + 0.08, 0.06, z1 - z0), C_CAP)


## 剖切矮墙：沿 x 方向（东西走向，位于 z 处，跨 x0..x1），高 1.05m + 压顶
## 只用于东西向走廊的南墙（镜头同侧），与教室 / 家 / 教导处走廊的剖切做法一致
func _wxc(z: float, x0: float, x1: float, color := C_WALL) -> void:
	if _data_only or x1 - x0 < 0.05:
		return
	add_solid_box(Vector3((x0 + x1) * 0.5, CUT_H * 0.5, z), Vector3(x1 - x0, CUT_H, WALL_T), color)
	add_box(Vector3((x0 + x1) * 0.5, CUT_H + 0.03, z), Vector3(x1 - x0, 0.06, WALL_T + 0.08), C_CAP)


## 走廊地面
func _floor(rect: Rect2, color := C_CORRIDOR) -> void:
	if _data_only:
		return
	var c := rect.position + rect.size * 0.5
	add_plane(Vector3(c.x, 0.0, c.y), rect.size, color)


## 沙盘底座（只铺在走廊地面下方 +0.3m 余边；顶面略低于地板 -0.01，避免共面闪烁）
func _slab(rect: Rect2) -> void:
	if _data_only:
		return
	var r := rect.grow(0.3)
	var c := r.position + r.size * 0.5
	add_box(Vector3(c.x, -0.085, c.y), Vector3(r.size.x, 0.15, r.size.y), C_BASE)


## 走廊地砖分缝线（along_z=true 时画竖线）
func _tiles(rect: Rect2, step: float, along_z: bool) -> void:
	if _data_only:
		return
	var col := Color(0.44, 0.47, 0.52)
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


# ---------------------------------------------------------------- 门 / 出口 / 出生点

## 门（登记到 doors，并在走廊侧墙面贴出门框、门板、把手、门牌、门锁小牌）
## axis: "z" = 门所在墙沿 z 方向（南北向墙，如教室东墙 x=const）；"x" = 墙沿 x 方向（东西向墙，如厕所南墙 z=const）
## opts: locked(bool) / face(±1，门面朝走廊一侧的法线方向) / no / name / label / side / prompt_key / radius / no_visual / magic / own
func _door(kind: String, pos: Vector3, axis: String, opts := {}) -> void:
	var d := {"kind": kind, "pos": pos, "axis": axis, "locked": true}
	for k in opts.keys():
		d[k] = opts[k]
	doors.append(d)
	if bool(d.get("no_visual", false)):
		return
	var face := float(d.get("face", 1.0))
	var locked := bool(d.get("locked", true))
	var own := bool(d.get("own", kind == "class" and not locked))
	var label := str(d.get("label", ""))
	if label == "" and d.has("name"):
		label = str(d.get("name"))
	if label == "" and d.has("no"):
		label = "教室" + str(d.get("no"))
	if bool(d.get("magic", false)):
		_door_magic(pos, axis, face, label)
	else:
		_door_visual(pos, axis, face, locked, own, label)


## 门框（立柱 + 门楣）+ 门牌（所有门共用）
func _door_frame(pos: Vector3, axis: String, face: float, label: String) -> void:
	var frame_off := WALL_T * 0.5 + 0.04     # 门框凸出墙面 0.04m
	var half := DOOR_W * 0.5
	var post_w := 0.10
	var lintel_h := FRAME_H - DOOR_H          # 0.10m
	if axis == "z":
		var fx := pos.x + face * frame_off
		_box(Vector3(fx, FRAME_H * 0.5, pos.z - half - post_w * 0.5), Vector3(0.12, FRAME_H, post_w), C_FRAME)
		_box(Vector3(fx, FRAME_H * 0.5, pos.z + half + post_w * 0.5), Vector3(0.12, FRAME_H, post_w), C_FRAME)
		_box(Vector3(fx, DOOR_H + lintel_h * 0.5, pos.z), Vector3(0.12, lintel_h, DOOR_W + post_w * 2.0), C_FRAME)
		if label != "":
			_label(Vector3(fx + face * 0.06, LABEL_Y, pos.z), label, 34, Color(0.96, 0.97, 1.0), 0.008)
	else:
		var fz := pos.z + face * frame_off
		_box(Vector3(pos.x - half - post_w * 0.5, FRAME_H * 0.5, fz), Vector3(post_w, FRAME_H, 0.12), C_FRAME)
		_box(Vector3(pos.x + half + post_w * 0.5, FRAME_H * 0.5, fz), Vector3(post_w, FRAME_H, 0.12), C_FRAME)
		_box(Vector3(pos.x, DOOR_H + lintel_h * 0.5, fz), Vector3(DOOR_W + post_w * 2.0, lintel_h, 0.12), C_FRAME)
		if label != "":
			_label(Vector3(pos.x, LABEL_Y, fz + face * 0.06), label, 34, Color(0.96, 0.97, 1.0), 0.008)


## 普通门：门框 + 门板（0.96×2.10×0.06）+ 把手 + 门锁/主角教室小牌
func _door_visual(pos: Vector3, axis: String, face: float, locked: bool, own: bool, label := "") -> void:
	if _data_only:
		return
	_door_frame(pos, axis, face, label)
	var off := WALL_T * 0.5 + DOOR_T * 0.5 + 0.005   # 门板贴墙面（凸出墙面 0.035m）
	var handle_col := Color(0.88, 0.78, 0.46)
	if axis == "z":
		var dx := pos.x + face * off
		_box(Vector3(dx, DOOR_H * 0.5, pos.z), Vector3(DOOR_T, DOOR_H, DOOR_W - 0.04), C_DOOR)
		_box(Vector3(dx + face * 0.034, DOOR_H * 0.5, pos.z), Vector3(0.02, DOOR_H - 0.34, DOOR_W - 0.24), C_DOOR_IN)
		_box(Vector3(dx + face * 0.05, 1.02, pos.z + 0.30), Vector3(0.05, 0.14, 0.06), handle_col)
		_door_mark(Vector3(dx + face * 0.05, 1.6, pos.z - 0.28), Vector3(0.03, 0.18, 0.26), locked, own)
	else:
		var dz := pos.z + face * off
		_box(Vector3(pos.x, DOOR_H * 0.5, dz), Vector3(DOOR_W - 0.04, DOOR_H, DOOR_T), C_DOOR)
		_box(Vector3(pos.x, DOOR_H * 0.5, dz + face * 0.034), Vector3(DOOR_W - 0.24, DOOR_H - 0.34, 0.02), C_DOOR_IN)
		_box(Vector3(pos.x + 0.30, 1.02, dz + face * 0.05), Vector3(0.06, 0.14, 0.05), handle_col)
		_door_mark(Vector3(pos.x - 0.28, 1.6, dz + face * 0.05), Vector3(0.26, 0.18, 0.03), locked, own)


## 魔术部的门：门框 + 挂在 MagicDoorPivot 上可绕门轴转开的门板（打开后露出 MagicDoorGlow 暖光）
func _door_magic(pos: Vector3, axis: String, face: float, label: String) -> void:
	if _data_only:
		return
	_door_frame(pos, axis, face, label)
	var off := WALL_T * 0.5 + DOOR_T * 0.5 + 0.01
	var dx := pos.x + face * off
	var pivot := Node3D.new()
	pivot.name = "MagicDoorPivot"
	pivot.position = Vector3(dx, 0.0, pos.z - DOOR_W * 0.5)
	add_child(pivot)
	var panel := add_box(Vector3(0.0, DOOR_H * 0.5, DOOR_W * 0.5), Vector3(DOOR_T + 0.02, DOOR_H, DOOR_W - 0.04), C_DOOR)
	panel.reparent(pivot)
	var inner := add_box(Vector3(face * 0.036, DOOR_H * 0.5, DOOR_W * 0.5), Vector3(0.02, DOOR_H - 0.34, DOOR_W - 0.24), C_DOOR_IN)
	inner.reparent(pivot)
	var handle := add_box(Vector3(face * 0.05, 1.02, DOOR_W * 0.5 + 0.30), Vector3(0.05, 0.14, 0.06), Color(0.88, 0.78, 0.46))
	handle.reparent(pivot)
	var glow := add_box(Vector3(dx, 0.045, pos.z), Vector3(0.12, 0.09, DOOR_W - 0.06), Color(1.0, 0.86, 0.55), 2.0)
	glow.name = "MagicDoorGlow"
	glow.visible = false
	var omni := add_omni(Vector3(pos.x + face * 0.6, 1.2, pos.z), Color(1.0, 0.82, 0.52), 0.3, 5.0)
	omni.name = "MagicDoorOmni"


## 门上的小牌：上锁 = 暗红；主角自己的教室 = 暖黄发光
func _door_mark(pos: Vector3, size: Vector3, locked: bool, own: bool) -> void:
	if own:
		_box(pos, size, Color(1.0, 0.86, 0.5), 0.9)
	elif locked:
		_box(pos, size, Color(0.74, 0.3, 0.26), 0.15)


## 出口：登记到 exits，并画地垫 + 地面箭头 + 文字标签
func _exit(id: String, to: String, spawn: String, rect: Rect2, text: String, dir: String, label_pos: Variant = null, label_fsize := 38) -> void:
	exits.append({"id": id, "to": to, "spawn": spawn, "rect": rect})
	if _data_only:
		return
	var c := rect.position + rect.size * 0.5
	var mat_size := Vector2(minf(rect.size.x, 2.0), minf(rect.size.y, 1.3))
	add_plane(Vector3(c.x, 0.012, c.y), mat_size, C_MAT)
	_arrow(Vector3(c.x, 0.04, c.y), dir)
	var lp := Vector3(c.x, 1.2, c.y)
	if label_pos != null:
		lp = label_pos
	add_label(lp, text, label_fsize, Color(1.0, 0.9, 0.62), 0.009, true)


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


func _spawn(id: String, x: float, z: float, yaw: float) -> void:
	spawn_points[id] = {"pos": Vector3(x, 0.0, z), "yaw": yaw}


func _tree(x: float, z: float, scale := 1.0) -> void:
	if _data_only:
		return
	_box(Vector3(x, 0.5 * scale, z), Vector3(0.34, 1.0 * scale, 0.34), C_TRUNK)
	_box(Vector3(x, 1.45 * scale, z), Vector3(1.3 * scale, 1.0 * scale, 1.3 * scale), C_TREE)
	_box(Vector3(x, 2.05 * scale, z), Vector3(0.86 * scale, 0.5 * scale, 0.86 * scale), Color(0.26, 0.5, 0.32))
	_box(Vector3(x - 0.5 * scale, 1.3 * scale, z + 0.25 * scale), Vector3(0.7 * scale, 0.6 * scale, 0.7 * scale), Color(0.22, 0.46, 0.3))


# ================================================================ 分区 1：1楼最南部（竖走廊 + 横走廊 + 中间花园通道；教室108/109 门 + 男女厕所门）

func _build_southmost() -> void:
	spawn_point = Vector3(0.3, 0.0, -12.3)
	spawn_yaw = 0.0
	walk_bounds = Rect2(-10.2, -13.6, 23.4, 17.5)
	_slab(Rect2(-1.2, -13.6, 3.0, 14.5))
	_slab(Rect2(-10.2, 0.9, 23.4, 3.0))
	_slab(Rect2(1.8, -2.2, 2.4, 3.1))
	_floor(Rect2(-1.2, -13.6, 3.0, 14.5))           # 竖走廊 x -1.2..1.8, z -13.6..0.9
	_floor(Rect2(-10.2, 0.9, 23.4, 3.0))            # 横走廊 z 0.9..3.9
	_floor(Rect2(1.8, -2.2, 2.4, 3.1))              # 中间花园通道 x 1.8..4.2, z -2.2..0.9
	_tiles(Rect2(-1.2, -13.6, 3.0, 14.5), 2.0, true)
	_tiles(Rect2(-10.2, 0.9, 23.4, 3.0), 2.2, false)

	# 竖走廊西墙 x=-1.2（108/109 的门都在这面墙上，门面朝东 +1）
	_wz(-1.2, -13.6, 0.9)
	# 竖走廊东墙 x=1.8（北段，到中间花园通道口 -2.2 为止）
	_wz(1.8, -13.6, -2.2)
	# 中间花园通道东墙 x=4.2（z -2.2..0.9）
	_wz(4.2, -2.2, 0.9)
	# 横走廊北墙 z=0.9：西段（教室 109 南墙，无门）x -10.2..-1.2；东段（厕所门）x 4.2..13.2
	_wx(0.9, -10.2, -1.2)
	_wx(0.9, 4.2, 13.2)
	# 横走廊南墙 z=3.9（镜头同侧 → 剖切矮墙 1.05m）
	_wxc(3.9, -10.2, 13.2, C_WALL_OUT)

	# 门（108 前后门锁；109 前后门=主角教室可进；男女厕所门锁）
	_door("class", Vector3(-1.2, 0.0, -12.4), "z", {"locked": true, "face": 1.0, "no": "108", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(-1.2, 0.0, -7.8), "z", {"locked": true, "face": 1.0, "no": "108", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(-1.2, 0.0, -5.6), "z", {"locked": false, "face": 1.0, "no": "109", "side": "front", "name": "高二（2）班"})
	_door("class", Vector3(-1.2, 0.0, -0.4), "z", {"locked": false, "face": 1.0, "no": "109", "side": "back", "name": "高二（2）班"})
	_door("toilet", Vector3(5.5, 0.0, 0.9), "x", {"locked": true, "face": 1.0, "label": "男厕所", "prompt_key": "ui.school.locked_toilet"})
	_door("toilet", Vector3(8.7, 0.0, 0.9), "x", {"locked": true, "face": 1.0, "label": "女厕所", "prompt_key": "ui.school.locked_toilet"})

	_exit("to_south", "south", "from_southmost", Rect2(-1.2, -13.6, 3.0, 1.1), "↑ 1楼南部", "up")
	_exit("to_office", "office", "from_southmost", Rect2(-10.2, 1.2, 1.1, 2.4), "← 教师办公室区域", "left")
	_exit("to_east_lower", "east_lower", "from_southmost", Rect2(12.1, 1.2, 1.1, 2.4), "1楼东部 →", "right")
	_exit("to_garden", "garden", "from_southmost", Rect2(1.9, -2.2, 2.2, 1.0), "↑ 中间花园", "up")

	_spawn("from_southmost", 0.3, -12.2, 0.0)
	_spawn("from_office", -9.1, 2.4, 90.0)
	_spawn("from_east_lower", 12.0, 2.4, -90.0)
	_spawn("from_garden", 3.0, -0.4, 0.0)
	_spawn("class109_front", -0.35, -5.6, -90.0)
	_spawn("class109_back", -0.35, -0.4, -90.0)
	_spawn("shot_108", -0.35, -7.8, -90.0)   # 调试截图：站在教室 108 门口（不可进）
	_spawn("center", -0.35, -0.4, -90.0)     # 调试截图：区域中部视角

	for p in [Vector3(0.3, 2.55, -10.5), Vector3(0.3, 2.55, -5.6), Vector3(0.3, 2.55, -0.8), Vector3(0.3, 2.55, 2.4), Vector3(-6.5, 2.55, 2.4), Vector3(6.0, 2.55, 2.4), Vector3(11.0, 2.55, 2.4), Vector3(3.0, 2.55, -1.0)]:
		_light(p)


# ================================================================ 分区 2：1楼南部（竖走廊；教室106 / 105 四扇门在西墙）

func _build_south() -> void:
	spawn_point = Vector3(1.5, 0.0, -7.6)
	spawn_yaw = 0.0
	walk_bounds = Rect2(0.0, -9.0, 3.0, 14.8)
	_slab(Rect2(0.0, -9.0, 3.0, 14.8))
	_floor(Rect2(0.0, -9.0, 3.0, 14.8))
	_tiles(Rect2(0.0, -9.0, 3.0, 14.8), 2.0, false)

	_wz(0.0, -9.0, 5.8)                       # 西墙（106/105 门，门面朝东 +1）
	_wz(3.0, -9.0, 5.8, C_WALL_OUT)           # 东墙

	_door("class", Vector3(0.0, 0.0, -7.8), "z", {"locked": true, "face": 1.0, "no": "106", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(0.0, 0.0, -2.6), "z", {"locked": true, "face": 1.0, "no": "106", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(0.0, 0.0, -0.6), "z", {"locked": true, "face": 1.0, "no": "105", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(0.0, 0.0, 4.6), "z", {"locked": true, "face": 1.0, "no": "105", "prompt_key": "ui.school.locked_class"})

	_exit("to_mid", "mid", "from_south", Rect2(0.0, -9.0, 3.0, 1.1), "↑ 1楼中部", "up")
	_exit("to_southmost", "southmost", "from_south", Rect2(0.0, 4.7, 3.0, 1.1), "↓ 1楼最南部", "down")

	_spawn("from_mid", 1.5, -7.6, 0.0)
	_spawn("from_southmost", 1.5, 4.3, 180.0)

	for p in [Vector3(1.5, 2.55, -6.0), Vector3(1.5, 2.55, -1.0), Vector3(1.5, 2.55, 3.6)]:
		_light(p)


# ================================================================ 分区 3：1楼中部（竖走廊 + 东向横走廊；教室103 / 104 门 + 男女厕所门 + 花园门）

func _build_mid() -> void:
	spawn_point = Vector3(1.5, 0.0, -8.4)
	spawn_yaw = 0.0
	walk_bounds = Rect2(0.0, -9.6, 12.0, 15.6)
	_slab(Rect2(0.0, -9.6, 3.0, 15.6))
	_slab(Rect2(3.0, -2.4, 9.0, 3.0))
	_floor(Rect2(0.0, -9.6, 3.0, 15.6))        # 竖走廊 x 0..3, z -9.6..6.0
	_floor(Rect2(3.0, -2.4, 9.0, 3.0))         # 横走廊 x 3..12, z -2.4..0.6
	_tiles(Rect2(0.0, -9.6, 3.0, 15.6), 2.0, false)
	_tiles(Rect2(3.0, -2.4, 9.0, 3.0), 2.2, true)

	_wz(0.0, -9.6, 6.0)                        # 竖走廊西墙（103/104 门，面朝东 +1）
	_wz(3.0, -9.6, -2.4)                       # 竖走廊东墙（北段）
	_wz(3.0, 0.6, 6.0, C_WALL_OUT)             # 竖走廊东墙（南段，中间花园门在此）
	_wx(-2.4, 3.0, 12.0)                       # 横走廊北墙（厕所门，面朝南 +1）
	_wxc(0.6, 3.0, 12.0, C_WALL_OUT)           # 横走廊南墙（镜头同侧 → 剖切矮墙）

	_door("class", Vector3(0.0, 0.0, -7.8), "z", {"locked": true, "face": 1.0, "no": "103", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(0.0, 0.0, -2.6), "z", {"locked": true, "face": 1.0, "no": "103", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(0.0, 0.0, -0.6), "z", {"locked": true, "face": 1.0, "no": "104", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(0.0, 0.0, 4.6), "z", {"locked": true, "face": 1.0, "no": "104", "prompt_key": "ui.school.locked_class"})
	_door("toilet", Vector3(4.9, 0.0, -2.4), "x", {"locked": true, "face": 1.0, "label": "男厕所", "prompt_key": "ui.school.locked_toilet"})
	_door("toilet", Vector3(8.1, 0.0, -2.4), "x", {"locked": true, "face": 1.0, "label": "女厕所", "prompt_key": "ui.school.locked_toilet"})
	# 通往中间花园的门（东墙 x=3，装饰门，面朝西 -1；踩到门口地垫即切换）
	_door_visual(Vector3(3.0, 0.0, 2.8), "z", -1.0, false, false, "中间花园")

	_exit("to_north", "north", "from_mid", Rect2(0.0, -9.6, 3.0, 1.1), "↑ 1楼北部", "up")
	_exit("to_south", "south", "from_mid", Rect2(0.0, 4.9, 3.0, 1.1), "↓ 1楼南部", "down")
	_exit("to_east_upper", "east_upper", "from_mid", Rect2(11.0, -2.4, 1.0, 3.0), "1楼东部 →", "right")
	_exit("to_garden", "garden", "from_mid", Rect2(2.1, 1.9, 0.9, 1.8), "中间花园 →", "right")

	_spawn("from_north", 1.5, -8.5, 0.0)
	_spawn("from_south", 1.5, 4.6, 180.0)
	_spawn("from_east_upper", 10.8, -0.9, -90.0)
	_spawn("from_garden", 1.6, 2.8, -90.0)
	_spawn("center", 1.5, 1.0, 180.0)

	for p in [Vector3(1.5, 2.55, -6.5), Vector3(1.5, 2.55, -0.5), Vector3(1.5, 2.55, 4.6), Vector3(7.5, 2.55, -0.9)]:
		_light(p)


# ================================================================ 分区 4：1楼教室办公室区域（一条东西向走廊；北侧老师1/2/5/6 门，南侧老师3/4/7 门；不渲染办公室内部）

func _build_office() -> void:
	spawn_point = Vector3(11.4, 0.0, 0.0)
	spawn_yaw = -90.0
	walk_bounds = Rect2(-12.0, -1.5, 24.6, 3.0)
	_slab(Rect2(-12.0, -1.5, 24.6, 3.0))
	_floor(Rect2(-12.0, -1.5, 24.6, 3.0))
	_tiles(Rect2(-12.0, -1.5, 24.6, 3.0), 2.2, true)

	_wx(-1.5, -12.0, 12.6)                      # 北墙（老师1/2/5/6 门，面朝南 +1，全高 2.8m）
	_wxc(1.5, -12.0, 12.6)                      # 南墙（镜头同侧 → 剖切矮墙 1.05m；老师3/4/7 的门立在剖切墙上，门框/门板仍是 2.2/2.1m）
	_wz(-12.0, -1.5, 1.5, C_WALL_OUT)           # 西端封墙

	_door("office", Vector3(-9.2, 0.0, -1.5), "x", {"locked": true, "face": 1.0, "label": "老师1", "prompt_key": "ui.school.locked_office"})
	_door("office", Vector3(-3.7, 0.0, -1.5), "x", {"locked": true, "face": 1.0, "label": "老师2", "prompt_key": "ui.school.locked_office"})
	_door("office", Vector3(1.5, 0.0, -1.5), "x", {"locked": true, "face": 1.0, "label": "老师5", "prompt_key": "ui.school.locked_office"})
	_door("office", Vector3(6.8, 0.0, -1.5), "x", {"locked": true, "face": 1.0, "label": "老师6", "prompt_key": "ui.school.locked_office"})
	_door("office", Vector3(-9.2, 0.0, 1.5), "x", {"locked": true, "face": -1.0, "label": "老师3", "prompt_key": "ui.school.locked_office"})
	_door("office", Vector3(-3.7, 0.0, 1.5), "x", {"locked": true, "face": -1.0, "label": "老师4", "prompt_key": "ui.school.locked_office"})
	_door("office", Vector3(4.3, 0.0, 1.5), "x", {"locked": true, "face": -1.0, "label": "老师7", "prompt_key": "ui.school.locked_office"})

	_exit("to_southmost", "southmost", "from_office", Rect2(11.6, -1.5, 1.0, 3.0), "1楼最南部 →", "right")
	_spawn("from_southmost", 11.3, 0.0, -90.0)
	_spawn("center", -2.0, 0.0, 90.0)

	for p in [Vector3(-9.0, 2.55, 0.0), Vector3(-3.0, 2.55, 0.0), Vector3(3.0, 2.55, 0.0), Vector3(9.0, 2.55, 0.0)]:
		_light(p)


# ================================================================ 分区 5：1楼北部（竖走廊；教室102 / 101 四扇门 + 楼梯门在西墙；南端离开学校）

func _build_north() -> void:
	spawn_point = Vector3(1.55, 0.0, 3.8)
	spawn_yaw = 180.0
	walk_bounds = Rect2(0.0, -9.0, 3.0, 14.6)
	_slab(Rect2(0.0, -9.0, 3.0, 14.6))
	_floor(Rect2(0.0, -9.0, 3.0, 14.6))
	_tiles(Rect2(0.0, -9.0, 3.0, 14.6), 2.0, false)

	_wz(0.0, -9.0, 5.6)                        # 西墙（102/101 门 + 楼梯门，面朝东 +1；无缺口）
	_wz(3.0, -9.0, 5.6, C_WALL_OUT)            # 东墙

	_door("class", Vector3(0.0, 0.0, -7.8), "z", {"locked": true, "face": 1.0, "no": "102", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(0.0, 0.0, -3.4), "z", {"locked": true, "face": 1.0, "no": "102", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(0.0, 0.0, -1.4), "z", {"locked": true, "face": 1.0, "no": "101", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(0.0, 0.0, 2.4), "z", {"locked": true, "face": 1.0, "no": "101", "prompt_key": "ui.school.locked_class"})
	# 楼梯门（西墙 z=4.5，只渲染一扇门；走近提示：二楼尚未开放）
	_door("stairs", Vector3(0.0, 0.0, 4.5), "z", {"locked": true, "face": 1.0, "label": "楼梯", "prompt_key": "ui.school.stairs", "radius": 1.6})

	_exit("to_mid", "mid", "from_north", Rect2(0.0, 4.3, 0.95, 1.2), "↓ 1楼中部", "down", Vector3(-0.15, 1.2, 3.95), 36)
	_exit("leave", "leave", "", Rect2(1.15, 4.4, 1.85, 1.2), "离开学校", "down", Vector3(2.3, 1.2, 4.95), 40)

	_spawn("from_mid", 1.55, 3.8, 180.0)

	for p in [Vector3(1.5, 2.55, -6.5), Vector3(1.5, 2.55, -0.5), Vector3(1.5, 2.55, 3.6)]:
		_light(p)


# ================================================================ 分区 6：1楼东部上（L 形：横走廊 + 竖走廊；教室110 / 111 四扇门；出口 社团部门 / 中部 / 离开学校 / 东部下）

func _build_east_upper() -> void:
	spawn_point = Vector3(2.5, 0.0, -9.6)
	spawn_yaw = 0.0
	walk_bounds = Rect2(-8.0, -11.0, 12.0, 19.4)
	_slab(Rect2(1.0, -11.0, 3.0, 19.4))
	_slab(Rect2(-8.0, -9.0, 9.0, 3.0))
	_floor(Rect2(-8.0, -9.0, 12.0, 3.0))       # 横走廊 x -8..4? 实际 x -8..1（与竖走廊相接）
	_floor(Rect2(1.0, -11.0, 3.0, 19.4))       # 竖走廊 x 1..4, z -11..8.4
	_tiles(Rect2(1.0, -11.0, 3.0, 19.4), 2.0, false)
	_tiles(Rect2(-8.0, -9.0, 9.0, 3.0), 2.2, true)

	_wx(-9.0, -8.0, 1.0)                       # 横走廊北墙（全高 2.8m）
	_wxc(-6.0, -8.0, 1.0)                      # 横走廊南墙（镜头同侧 → 剖切矮墙）
	_wz(1.0, -11.0, -9.0)                      # 竖走廊西墙（北段）
	_wz(1.0, -6.0, 8.4)                        # 竖走廊西墙（南段，110/111 门，面朝东 +1）
	_wz(4.0, -11.0, 8.4, C_WALL_OUT)           # 竖走廊东墙

	_door("class", Vector3(1.0, 0.0, -4.4), "z", {"locked": true, "face": 1.0, "no": "110", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(1.0, 0.0, 0.4), "z", {"locked": true, "face": 1.0, "no": "110", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(1.0, 0.0, 2.4), "z", {"locked": true, "face": 1.0, "no": "111", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(1.0, 0.0, 7.2), "z", {"locked": true, "face": 1.0, "no": "111", "prompt_key": "ui.school.locked_class"})

	_exit("to_clubs", "clubs", "from_east_upper", Rect2(1.0, -11.0, 3.0, 1.1), "↑ 学校社团部门", "up")
	_exit("to_mid", "mid", "from_east_upper", Rect2(-8.0, -9.0, 1.0, 3.0), "← 学校中部地区", "left")
	_exit("leave", "leave", "", Rect2(3.0, -8.4, 1.0, 1.9), "离开学校 →", "right")
	_exit("to_east_lower", "east_lower", "from_east_upper", Rect2(1.0, 7.3, 3.0, 1.1), "↓ 1楼东部下", "down")

	_spawn("from_clubs", 2.5, -9.6, 0.0)
	_spawn("from_mid", -6.6, -7.5, 90.0)
	_spawn("from_east_lower", 2.5, 7.0, 180.0)
	_spawn("center", 2.5, -6.8, 180.0)

	for p in [Vector3(-3.5, 2.55, -7.5), Vector3(2.5, 2.55, -7.6), Vector3(2.5, 2.55, -2.5), Vector3(2.5, 2.55, 2.5), Vector3(2.5, 2.55, 6.0)]:
		_light(p)


# ================================================================ 分区 7：1楼东下（L 形：竖走廊 + 横走廊；教室115 / 116 四扇门 + 楼梯门；出口 东部上 / 最南部 / 离开学校）

func _build_east_lower() -> void:
	spawn_point = Vector3(2.5, 0.0, -8.6)
	spawn_yaw = 0.0
	walk_bounds = Rect2(-10.0, -10.0, 20.0, 17.0)
	_slab(Rect2(1.0, -10.0, 3.0, 14.0))
	_slab(Rect2(-10.0, 4.0, 20.0, 3.0))
	_floor(Rect2(1.0, -10.0, 3.0, 14.0))       # 竖走廊 x 1..4, z -10..4.0
	_floor(Rect2(-10.0, 4.0, 20.0, 3.0))       # 横走廊 x -10..10, z 4.0..7.0
	_tiles(Rect2(1.0, -10.0, 3.0, 14.0), 2.0, false)
	_tiles(Rect2(-10.0, 4.0, 20.0, 3.0), 2.2, true)

	_wz(1.0, -10.0, 4.0)                       # 竖走廊西墙（115/116 门 + 楼梯门，面朝东 +1；无缺口）
	_wz(4.0, -10.0, 4.0, C_WALL_OUT)           # 竖走廊东墙
	_wx(4.0, -10.0, 1.0)                       # 横走廊北墙（西段，全高 2.8m）
	_wx(4.0, 4.0, 10.0)                        # 横走廊北墙（东段，全高 2.8m）
	_wxc(7.0, -10.0, 10.0, C_WALL_OUT)         # 横走廊南墙（镜头同侧 → 剖切矮墙）

	_door("class", Vector3(1.0, 0.0, -8.4), "z", {"locked": true, "face": 1.0, "no": "115", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(1.0, 0.0, -3.6), "z", {"locked": true, "face": 1.0, "no": "115", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(1.0, 0.0, -1.6), "z", {"locked": true, "face": 1.0, "no": "116", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(1.0, 0.0, -0.4), "z", {"locked": true, "face": 1.0, "no": "116", "prompt_key": "ui.school.locked_class"})
	# 楼梯门（西墙 z=2.3，只渲染一扇门）
	_door("stairs", Vector3(1.0, 0.0, 2.3), "z", {"locked": true, "face": 1.0, "label": "楼梯", "prompt_key": "ui.school.stairs", "radius": 1.6})

	_exit("to_east_upper", "east_upper", "from_east_lower", Rect2(1.0, -10.0, 3.0, 1.1), "↑ 1楼东部上", "up")
	_exit("to_southmost", "southmost", "from_east_lower", Rect2(-10.0, 4.0, 1.0, 3.0), "← 1楼最南部", "left")
	_exit("leave", "leave", "", Rect2(9.0, 4.0, 1.0, 3.0), "离开学校 →", "right")

	_spawn("from_east_upper", 2.5, -8.6, 0.0)
	_spawn("from_southmost", -8.6, 5.5, 90.0)
	_spawn("center", 2.5, 1.0, 180.0)

	for p in [Vector3(2.5, 2.55, -6.0), Vector3(2.5, 2.55, -0.6), Vector3(2.5, 2.55, 2.6), Vector3(-6.5, 2.55, 5.5), Vector3(6.5, 2.55, 5.5)]:
		_light(p)


# ================================================================ 分区 8：学校社团部门（竖走廊；西列 野营/科学/计算机/魔术部 四门，东列 学习部/宇宙部门/表演部门 三门，北端 社团总部 门）

func _build_clubs() -> void:
	spawn_point = Vector3(0.0, 0.0, 8.8)
	spawn_yaw = 180.0
	walk_bounds = Rect2(-1.5, -10.5, 3.0, 21.0)
	_slab(Rect2(-1.5, -10.5, 3.0, 21.0))
	_floor(Rect2(-1.5, -10.5, 3.0, 21.0))
	_tiles(Rect2(-1.5, -10.5, 3.0, 21.0), 2.0, false)

	_wz(-1.5, -10.5, 10.5)                     # 西墙（野营/科学/计算机/魔术部，面朝东 +1）
	_wz(1.5, -10.5, 10.5)                      # 东墙（学习部/宇宙部门/表演部门，面朝西 -1）
	_wx(-10.5, -1.5, 1.5)                      # 北墙（社团总部大门，面朝南 +1；整面实心无缺口）

	_door("club", Vector3(-1.5, 0.0, -9.35), "z", {"locked": true, "face": 1.0, "label": "野营部门", "prompt_key": "ui.school.locked_club"})
	_door("club", Vector3(-1.5, 0.0, -5.9), "z", {"locked": true, "face": 1.0, "label": "科学部门", "prompt_key": "ui.school.locked_club"})
	_door("club", Vector3(-1.5, 0.0, -0.6), "z", {"locked": true, "face": 1.0, "label": "计算机部门", "prompt_key": "ui.school.locked_club"})
	_door("club", Vector3(-1.5, 0.0, 5.4), "z", {"locked": false, "face": 1.0, "no": "magic", "name": "魔术部", "magic": true})
	_door("club", Vector3(1.5, 0.0, -7.05), "z", {"locked": true, "face": -1.0, "label": "学习部", "prompt_key": "ui.school.locked_club"})
	_door("club", Vector3(1.5, 0.0, -0.6), "z", {"locked": true, "face": -1.0, "label": "宇宙部门", "prompt_key": "ui.school.locked_club"})
	_door("club", Vector3(1.5, 0.0, 5.4), "z", {"locked": true, "face": -1.0, "label": "表演部门", "prompt_key": "ui.school.locked_club"})
	_door("hq", Vector3(0.0, 0.0, -10.5), "x", {"locked": true, "face": 1.0, "label": "社团总部", "prompt_key": "ui.school.locked_hq"})

	_exit("to_east_upper", "east_upper", "from_clubs", Rect2(-1.5, 9.4, 3.0, 1.1), "↓ 1楼东部上", "down")

	_spawn("from_east_upper", 0.0, 8.8, 180.0)
	_spawn("from_magic", -0.6, 5.4, 90.0)
	_spawn("shot_locked_club", 0.65, -7.05, 90.0)   # 调试截图：站在学习部门口（不可进）
	_spawn("shot_magic", -0.65, 5.4, -90.0)         # 调试截图：站在魔术部门口（可进）
	_spawn("center", 0.0, 1.0, 180.0)

	for p in [Vector3(0.0, 2.55, -9.0), Vector3(0.0, 2.55, -4.5), Vector3(0.0, 2.55, 0.5), Vector3(0.0, 2.55, 5.5), Vector3(0.0, 2.55, 8.8)]:
		_light(p)


# ================================================================ 分区 9：中间花园（连接 1楼最南部 ↔ 1楼中部；露天，保留原有花园布置）

func _build_garden() -> void:
	spawn_point = Vector3(0.0, 0.0, 3.2)
	spawn_yaw = 180.0
	walk_bounds = Rect2(-4.6, -4.2, 9.2, 8.4)
	_slab(Rect2(-5.0, -4.5, 10.0, 9.0))
	_floor(Rect2(-5.0, -4.5, 10.0, 9.0), C_GRASS)
	# 石板小路（十字）+ 中心花坛
	_floor(Rect2(-1.1, -4.5, 2.2, 9.0), C_PATH)
	_floor(Rect2(-5.0, -0.9, 10.0, 1.8), C_PATH)
	_solid(Vector3(0.0, 0.18, 0.0), Vector3(2.4, 0.36, 2.4), Color(0.44, 0.52, 0.38))
	_box(Vector3(0.0, 0.4, 0.0), Vector3(2.0, 0.1, 2.0), Color(0.32, 0.28, 0.22))
	for i in 6:
		var ang := TAU * float(i) / 6.0
		_box(Vector3(cos(ang) * 0.62, 0.5, sin(ang) * 0.62), Vector3(0.26, 0.18, 0.26), [Color(0.86, 0.42, 0.42), Color(0.9, 0.8, 0.42), Color(0.86, 0.6, 0.8)][i % 3])
	# 绿篱围边（南北各留 2.2m 出口）
	_solid(Vector3(-3.1, 0.35, -4.5), Vector3(3.8, 0.7, 0.3), C_HEDGE)
	_solid(Vector3(3.1, 0.35, -4.5), Vector3(3.8, 0.7, 0.3), C_HEDGE)
	_solid(Vector3(-3.1, 0.35, 4.5), Vector3(3.8, 0.7, 0.3), C_HEDGE)
	_solid(Vector3(3.1, 0.35, 4.5), Vector3(3.8, 0.7, 0.3), C_HEDGE)
	_solid(Vector3(-5.0, 0.35, 0.0), Vector3(0.3, 0.7, 8.4), C_HEDGE)
	_solid(Vector3(5.0, 0.35, 0.0), Vector3(0.3, 0.7, 8.4), C_HEDGE)
	# 树 + 长椅
	_tree(-3.3, -2.9)
	_tree(3.3, -2.9)
	_tree(-3.3, 2.9)
	_tree(3.3, 2.9)
	_solid(Vector3(-3.0, 0.24, 0.0), Vector3(1.6, 0.12, 0.5), Color(0.52, 0.4, 0.28))
	_box(Vector3(-3.7, 0.5, 0.0), Vector3(0.1, 0.5, 0.5), Color(0.42, 0.32, 0.22))
	_solid(Vector3(3.0, 0.24, 0.0), Vector3(1.6, 0.12, 0.5), Color(0.52, 0.4, 0.28))
	_box(Vector3(3.7, 0.5, 0.0), Vector3(0.1, 0.5, 0.5), Color(0.42, 0.32, 0.22))

	_label(Vector3(0.0, 1.5, -1.8), "中间花园", 40, Color(0.86, 0.96, 0.82))

	_exit("to_mid", "mid", "from_garden", Rect2(-1.1, -4.5, 2.2, 0.9), "↑ 1楼中部", "up")
	_exit("to_southmost", "southmost", "from_garden", Rect2(-1.1, 3.6, 2.2, 0.9), "↓ 1楼最南部", "down")

	_spawn("from_southmost", 0.0, 3.2, 180.0)
	_spawn("from_mid", 0.0, -3.2, 0.0)

	for p in [Vector3(0.0, 2.8, 0.0), Vector3(-3.0, 2.8, -2.6), Vector3(3.0, 2.8, 2.6)]:
		_light(p, Color(1.0, 0.96, 0.86), 0.8, 9.0)
