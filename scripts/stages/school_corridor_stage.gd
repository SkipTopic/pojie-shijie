class_name SchoolCorridorStage
extends StageBase
## 第一章 · 教学楼走廊（第一天 · 放学后）
## 走廊沿 Z 轴：x∈[-2.1,2.1]，z∈[-7.6,6.2]；西墙（左）一排夜景窗户 + 长椅/垃圾桶，
## 东墙（右）矮剖切墙 + 三间教室门 + 公告栏 + 消防栓；北端尽头是「社团活动室」（门缝透出暖光）。

const LISTEN_Z := -4.2     # 走近社团活动室门口 → 触发偷听
const ENTER_Z := -5.9      # 门开了之后继续走到门口 → 进入社团教室

var _club_door_pivot: Node3D = null
var _door_light: MeshInstance3D = null
var _door_omni: OmniLight3D = null
var _door_opened := false
var _t := 0.0


func _ready() -> void:
	if baked:
		bind_baked()
		return
	player_model = "res://assets/models/characters/lin_zhou.glb"
	bgm = "bgm_town.mp3"
	spawn_point = Vector3(0.0, 0.0, 4.4)
	walk_bounds = Rect2(-1.75, -6.5, 3.5, 11.2)

	cam_offset = Vector3(0.0, 9.8, 4.5)
	cam_look_offset = Vector3(0.0, 0.7, -1.15)

	add_env(Color(0.03, 0.04, 0.08), Color(0.62, 0.7, 0.88), 0.6)

	# 地板（走廊瓷砖）+ 砖缝 + 底座
	add_box(Vector3(0, -0.06, -0.7), Vector3(4.9, 0.12, 15.8), Color(0.1, 0.1, 0.14))
	add_plane(Vector3(0, 0, -0.7), Vector2(4.6, 15.6), Color(0.46, 0.48, 0.55))
	for i in 15:
		add_plane(Vector3(0, 0.004, -7.4 + i * 1.0), Vector2(4.1, 0.03), Color(0.33, 0.35, 0.42))
	add_plane(Vector3(0, 0.005, -0.7), Vector2(0.04, 15.6), Color(0.33, 0.35, 0.42))

	_build_west_side()
	_build_east_side()
	_build_north_end()
	_build_props()
	_build_lights()


# ---------------------------------------------------------------- 西墙（夜景窗）

func _build_west_side() -> void:
	add_solid_box(Vector3(-2.34, 1.3, -0.7), Vector3(0.24, 2.6, 15.6), Color(0.42, 0.46, 0.58))
	add_box(Vector3(-2.34, 2.64, -0.7), Vector3(0.34, 0.1, 15.7), Color(0.24, 0.26, 0.34))
	for wz in [-4.8, -1.6, 1.6, 4.6]:
		# 窗玻璃（夜空 + 远处灯火）
		add_box(Vector3(-2.2, 1.65, wz), Vector3(0.05, 1.5, 1.5), Color(0.1, 0.16, 0.36), 0.45)
		add_box(Vector3(-2.17, 1.28, wz - 0.3), Vector3(0.03, 0.07, 0.1), Color(1.0, 0.86, 0.5), 1.4)
		add_box(Vector3(-2.17, 1.44, wz + 0.35), Vector3(0.03, 0.07, 0.14), Color(1.0, 0.82, 0.45), 1.2)
		add_box(Vector3(-2.17, 1.14, wz + 0.1), Vector3(0.03, 0.06, 0.09), Color(0.7, 0.85, 1.0), 1.1)
		# 窗框
		add_box(Vector3(-2.16, 1.65, wz), Vector3(0.05, 1.58, 0.07), Color(0.76, 0.8, 0.88))
		add_box(Vector3(-2.16, 1.65, wz), Vector3(0.05, 0.07, 1.58), Color(0.76, 0.8, 0.88))
		add_box(Vector3(-2.16, 1.65, wz - 0.38), Vector3(0.05, 1.5, 0.04), Color(0.76, 0.8, 0.88))
		add_box(Vector3(-2.16, 1.65, wz + 0.38), Vector3(0.05, 1.5, 0.04), Color(0.76, 0.8, 0.88))
		add_box(Vector3(-2.12, 0.86, wz), Vector3(0.18, 0.07, 1.68), Color(0.64, 0.66, 0.72))


# ---------------------------------------------------------------- 东墙（矮剖切 + 教室门）

func _build_east_side() -> void:
	add_solid_box(Vector3(2.34, 0.55, -0.7), Vector3(0.24, 1.1, 15.6), Color(0.78, 0.74, 0.66))
	add_box(Vector3(2.34, 1.12, -0.7), Vector3(0.34, 0.06, 15.7), Color(0.34, 0.3, 0.26))
	# 三间教室的门（门板 + 门框 + 门牌）
	var doors := [[-3.2, "高二（1）班"], [-0.2, "高二（2）班"], [2.8, "高二（3）班"]]
	for d in doors:
		var dz: float = d[0]
		add_box(Vector3(2.2, 0.55, dz), Vector3(0.06, 1.06, 1.0), Color(0.42, 0.3, 0.19))
		add_box(Vector3(2.17, 0.55, dz), Vector3(0.04, 0.94, 0.84), Color(0.5, 0.36, 0.23))
		add_box(Vector3(2.13, 0.52, dz + 0.32), Vector3(0.05, 0.12, 0.06), Color(0.88, 0.78, 0.46))
		add_box(Vector3(2.14, 1.1, dz), Vector3(0.12, 0.1, 1.16), Color(0.54, 0.4, 0.27))
		add_label(Vector3(2.08, 1.46, dz), str(d[1]), 26, Color(0.96, 0.94, 0.86), 0.0072, true)
	# 公告栏（东墙）
	add_box(Vector3(2.2, 0.72, 1.3), Vector3(0.05, 0.52, 1.3), Color(0.24, 0.38, 0.32))
	for i in 4:
		add_box(Vector3(2.16, 0.72 + (0.1 if i % 2 == 0 else -0.08), 0.86 + i * 0.3), Vector3(0.02, 0.26, 0.22), Color(0.92, 0.9, 0.82))


# ---------------------------------------------------------------- 北端：社团活动室

func _build_north_end() -> void:
	# 北墙（带门洞）
	add_solid_box(Vector3(-1.54, 1.5, -7.72), Vector3(1.84, 3.0, 0.24), Color(0.38, 0.42, 0.52))
	add_solid_box(Vector3(1.54, 1.5, -7.72), Vector3(1.84, 3.0, 0.24), Color(0.38, 0.42, 0.52))
	add_solid_box(Vector3(0.0, 2.66, -7.72), Vector3(1.3, 0.68, 0.24), Color(0.38, 0.42, 0.52))
	add_box(Vector3(0, 3.04, -7.72), Vector3(4.9, 0.1, 0.34), Color(0.24, 0.26, 0.34))
	# 门框
	add_box(Vector3(-0.62, 1.15, -7.56), Vector3(0.12, 2.3, 0.2), Color(0.3, 0.22, 0.16))
	add_box(Vector3(0.62, 1.15, -7.56), Vector3(0.12, 2.3, 0.2), Color(0.3, 0.22, 0.16))
	add_box(Vector3(0.0, 2.3, -7.56), Vector3(1.36, 0.12, 0.2), Color(0.3, 0.22, 0.16))
	# 门板（带铰链枢轴：门打开时绕左侧门轴转）
	_club_door_pivot = Node3D.new()
	_club_door_pivot.name = "ClubDoorPivot"
	_club_door_pivot.position = Vector3(-0.55, 0.0, -7.56)
	add_child(_club_door_pivot)
	add_box(Vector3(0.55, 1.1, 0.0), Vector3(1.1, 2.2, 0.08), Color(0.36, 0.26, 0.17)).reparent(_club_door_pivot, false)
	add_box(Vector3(0.55, 1.1, 0.05), Vector3(0.9, 1.7, 0.03), Color(0.42, 0.31, 0.2)).reparent(_club_door_pivot, false)
	add_box(Vector3(1.0, 1.05, 0.07), Vector3(0.08, 0.16, 0.08), Color(0.84, 0.74, 0.44)).reparent(_club_door_pivot, false)
	# 门缝暖光 + 门牌
	_door_light = add_box(Vector3(0.0, 0.03, -7.46), Vector3(1.06, 0.05, 0.08), Color(1.0, 0.86, 0.55), 1.8)
	_door_light.name = "DoorLight"
	add_label(Vector3(0.0, 2.46, -7.5), "社团活动室", 32, Color(1.0, 0.9, 0.66), 0.009, false)
	_door_omni = add_omni(Vector3(0.0, 0.5, -7.2), Color(1.0, 0.8, 0.5), 0.6, 5.0)
	_door_omni.name = "DoorOmni"


## 偷听结束后调用：门被推开一条缝（没锁）
func open_club_door() -> void:
	if _door_opened or _club_door_pivot == null:
		return
	_door_opened = true
	var tw := create_tween()
	tw.tween_property(_club_door_pivot, "rotation:y", -1.05, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if _door_omni != null:
		_door_omni.light_energy = 1.3
		_door_omni.omni_range = 7.0


# ---------------------------------------------------------------- 杂物

func _build_props() -> void:
	# 消防栓（东墙）
	add_box(Vector3(2.14, 0.45, 3.9), Vector3(0.14, 0.62, 0.5), Color(0.74, 0.18, 0.15))
	add_box(Vector3(2.1, 0.5, 3.9), Vector3(0.04, 0.3, 0.3), Color(0.92, 0.9, 0.86))
	# 盆栽（南端）
	add_box(Vector3(1.86, 0.18, 5.3), Vector3(0.36, 0.36, 0.36), Color(0.6, 0.42, 0.3))
	add_box(Vector3(1.86, 0.62, 5.3), Vector3(0.5, 0.6, 0.5), Color(0.22, 0.44, 0.28))
	# 垃圾桶（西墙）
	add_box(Vector3(-1.94, 0.3, 3.3), Vector3(0.36, 0.6, 0.36), Color(0.32, 0.44, 0.5))
	add_box(Vector3(-1.94, 0.62, 3.3), Vector3(0.4, 0.05, 0.4), Color(0.42, 0.54, 0.6))
	# 长椅（西墙窗下）
	add_box(Vector3(-1.88, 0.24, 0.2), Vector3(0.42, 0.08, 1.6), Color(0.52, 0.4, 0.28))
	add_box(Vector3(-1.88, 0.1, -0.5), Vector3(0.36, 0.2, 0.08), Color(0.3, 0.32, 0.38))
	add_box(Vector3(-1.88, 0.1, 0.9), Vector3(0.36, 0.2, 0.08), Color(0.3, 0.32, 0.38))
	# 拖把与水桶（社团活动室门口旁，值日生放的）
	add_box(Vector3(1.85, 0.26, -5.0), Vector3(0.36, 0.52, 0.36), Color(0.34, 0.52, 0.62))
	add_box(Vector3(1.85, 0.54, -5.0), Vector3(0.4, 0.05, 0.4), Color(0.5, 0.68, 0.78))


# ---------------------------------------------------------------- 灯光

func _build_lights() -> void:
	for p in [Vector3(0.0, 2.7, 3.6), Vector3(0.0, 2.7, 0.4), Vector3(0.0, 2.7, -2.8)]:
		add_omni(p, Color(0.88, 0.92, 1.0), 0.95, 10.0)
	add_omni(Vector3(-1.5, 1.8, 4.6), Color(0.45, 0.58, 0.95), 0.55, 7.0)
	add_omni(Vector3(-1.5, 1.8, -1.4), Color(0.45, 0.58, 0.95), 0.5, 7.0)


func _process(delta: float) -> void:
	_t += delta
	if _door_light != null and _door_opened:
		_door_light.scale.x = 1.0 + 0.04 * sin(_t * 5.0)


## 烘焙场景加载后：重新绑定动态节点引用（门轴 / 门缝光 / 门缝点光）
func bind_baked() -> void:
	super.bind_baked()
	_club_door_pivot = get_node_or_null("ClubDoorPivot") as Node3D
	_door_light = get_node_or_null("DoorLight") as MeshInstance3D
	_door_omni = get_node_or_null("DoorOmni") as OmniLight3D
	_door_opened = false
