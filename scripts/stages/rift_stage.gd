class_name RiftStage
extends StageBase
## 镜界场景（上帝俯视微缩沙盘）：
##  - deep=false：镜界·裂隙（第一章）—— 碎镜地面、镜面水洼、发光裂缝、悬浮镜片；两场遭遇战 + 镜核 + 倒影闪现
##  - deep=true ：镜界·深层（第二章）—— 镜面湖、黑色巨镜、倒影·林昼
## 敌人节点由 main 调用 spawn_enemies() 生成；不参与行走碰撞

const MON_DIR := "res://assets/models/monsters/"

var deep := false
var spawn_enemies_nodes: Array = []
var core_node: Node3D = null
var shadow_node: Node3D = null
var boss_node: Node3D = null
var _t := 0.0
var _shard_nodes: Array = []


func _ready() -> void:
	if baked:
		bind_baked()
		return
	player_model = "res://assets/models/characters/lin_zhou.glb"
	bgm = "bgm_rift.ogg"
	if deep:
		_build_deep()
	else:
		_build_outer()


# ---------------------------------------------------------------- 公共工具

func _shard(pos: Vector3, size: Vector3, rot_deg: Vector3, col: Color, em: float = 0.5) -> MeshInstance3D:
	var mi := add_box(pos, size, col, em)
	mi.name = "FloatShard_%d" % _shard_nodes.size()
	mi.rotation_degrees = rot_deg
	_shard_nodes.append(mi)
	return mi


## 烘焙场景加载后：恢复悬浮镜片引用（spawn/bounds 随场景保存）
func bind_baked() -> void:
	super.bind_baked()
	_shard_nodes.clear()
	for c in get_children():
		if String(c.name).begins_with("FloatShard_"):
			_shard_nodes.append(c)


func _crack(pos: Vector3, length: float, rot_y: float, col: Color = Color(0.45, 0.85, 1.0)) -> void:
	var mi := add_box(pos, Vector3(0.09, 0.04, length), col, 1.7)
	mi.rotation_degrees = Vector3(0, rot_y, 0)


func _puddle(pos: Vector3, size: Vector2, col: Color = Color(0.16, 0.30, 0.52), em: float = 0.35) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = make_mat(col, em)
	mi.position = Vector3(pos.x, 0.015, pos.z)
	add_child(mi)


# ---------------------------------------------------------------- 第一章：镜界·裂隙

func _build_outer() -> void:
	spawn_point = Vector3(0.0, 0.0, 4.2)
	walk_bounds = Rect2(-5.2, -3.4, 10.4, 8.4)

	add_env(Color(0.045, 0.055, 0.11), Color(0.5, 0.58, 0.82), 0.58, true, Color(0.06, 0.08, 0.15), 0.026)

	# 碎镜地面 + 镜面水洼
	add_plane(Vector3(0, 0, 0.5), Vector2(26, 24), Color(0.10, 0.11, 0.18))
	add_plane(Vector3(0, 0.005, -0.2), Vector2(9.0, 9.6), Color(0.13, 0.145, 0.23))
	_puddle(Vector3(0.0, 0, -1.8), Vector2(3.4, 2.0))
	_puddle(Vector3(-3.5, 0, 0.9), Vector2(2.4, 3.0))
	_puddle(Vector3(3.7, 0, -2.2), Vector2(2.2, 2.4))
	_puddle(Vector3(2.6, 0, 2.4), Vector2(1.8, 1.6))

	# 发光裂缝（地面）
	_crack(Vector3(0.4, 0.03, -0.3), 2.2, 18.0)
	_crack(Vector3(-2.3, 0.03, -2.5), 1.8, -32.0)
	_crack(Vector3(2.5, 0.03, -1.0), 1.6, 44.0)
	_crack(Vector3(-1.4, 0.03, 1.9), 1.5, -12.0)
	_crack(Vector3(3.0, 0.03, 2.9), 1.4, 58.0)
	_crack(Vector3(-3.6, 0.03, -0.6), 1.3, 8.0)
	_crack(Vector3(0.0, 0.03, -3.0), 2.4, -6.0)

	# 悬浮镜片（四周，高低错落）
	_shard(Vector3(-5.0, 2.4, -1.2), Vector3(0.9, 1.5, 0.12), Vector3(14, 28, 18), Color(0.55, 0.8, 0.96), 0.55)
	_shard(Vector3(-4.4, 1.2, -2.6), Vector3(0.6, 0.9, 0.10), Vector3(-18, -22, 30), Color(0.42, 0.66, 0.86), 0.45)
	_shard(Vector3(5.0, 2.6, -0.6), Vector3(0.8, 1.4, 0.12), Vector3(20, -32, -16), Color(0.55, 0.8, 0.96), 0.55)
	_shard(Vector3(4.5, 1.3, 1.6), Vector3(0.55, 0.8, 0.10), Vector3(-12, 24, 26), Color(0.42, 0.66, 0.86), 0.45)
	_shard(Vector3(-4.8, 2.0, 2.6), Vector3(0.7, 1.1, 0.10), Vector3(24, 40, -22), Color(0.5, 0.74, 0.9), 0.5)
	_shard(Vector3(0.6, 3.3, -3.6), Vector3(1.1, 0.5, 0.10), Vector3(62, 12, 8), Color(0.5, 0.78, 0.96), 0.6)
	_shard(Vector3(-2.4, 3.1, -3.8), Vector3(0.8, 0.4, 0.08), Vector3(56, -30, 14), Color(0.45, 0.7, 0.9), 0.5)
	_shard(Vector3(3.6, 3.2, -3.2), Vector3(0.9, 0.45, 0.08), Vector3(58, 36, -10), Color(0.45, 0.7, 0.9), 0.5)
	# 倒悬的黑色柱体（远景边缘）
	for px in [-6.6, 6.6]:
		for pz in [-3.4, 0.6, 4.4]:
			add_box(Vector3(px, 2.6, pz), Vector3(0.5, 5.2, 0.5), Color(0.07, 0.08, 0.14))
			add_box(Vector3(px, 5.25, pz), Vector3(0.7, 0.12, 0.7), Color(0.3, 0.55, 0.8), 0.8)

	# 灯光
	for p in [Vector3(0, 3.2, 2.4), Vector3(0, 3.2, -1.6), Vector3(-4.0, 2.8, 0.2), Vector3(4.0, 2.8, 0.4)]:
		add_omni(p, Color(0.62, 0.76, 1.0), 0.95, 10.0)

	# 来时的镜面（出口，在出生点身后）
	var exit_mi := MeshInstance3D.new()
	var exit_pm := PlaneMesh.new()
	exit_pm.size = Vector2(2.4, 1.1)
	exit_mi.mesh = exit_pm
	exit_mi.material_override = make_mat(Color(0.45, 0.8, 1.0), 1.2)
	exit_mi.position = Vector3(0.0, 0.02, 5.3)
	add_child(exit_mi)
	add_label(Vector3(0.0, 0.75, 5.3), "来时的镜面", 34, Color(0.75, 0.92, 1.0), 0.009)

	# 同伴：顾清岚 / 夏栀
	add_npc("gu_qinglan", "顾清岚", "gu_qinglan", Vector3(-2.0, 0, 2.2), 14.0, 2.0, "对话")
	add_npc("xia_zhi", "夏栀", "xia_zhi", Vector3(2.0, 0, 2.0), -16.0, 2.0, "对话")


# ---------------------------------------------------------------- 第二章：镜界·深层

func _build_deep() -> void:
	spawn_point = Vector3(0.0, 0.0, 3.8)
	walk_bounds = Rect2(-5.0, -0.4, 10.0, 5.0)

	add_env(Color(0.03, 0.035, 0.08), Color(0.46, 0.52, 0.84), 0.55, true, Color(0.05, 0.06, 0.13), 0.03)

	# 镜面湖（深蓝发光地面）
	add_plane(Vector3(0, 0, 0.5), Vector2(28, 26), Color(0.07, 0.09, 0.17))
	var lake := add_plane(Vector3(0, 0.008, -0.6), Vector2(9.6, 8.2), Color(0.12, 0.18, 0.34))
	lake.material_override = make_mat(Color(0.12, 0.18, 0.34), 0.28)
	_puddle(Vector3(0.0, 0, -1.4), Vector2(5.2, 3.0), Color(0.2, 0.34, 0.6), 0.4)
	# 镜面上的发光裂纹
	_crack(Vector3(-1.9, 0.03, 0.2), 2.0, 28.0)
	_crack(Vector3(2.1, 0.03, -1.6), 2.2, -34.0)
	_crack(Vector3(0.2, 0.03, -2.6), 1.8, 8.0)
	_crack(Vector3(-3.2, 0.03, 2.4), 1.6, 52.0)
	# 横贯地面的裂缝（把两侧同伴隔开，中间留出通道）
	_crack(Vector3(-3.4, 0.035, 1.3), 3.4, 90.0, Color(0.5, 0.9, 1.0))
	_crack(Vector3(3.4, 0.035, 1.3), 3.4, 90.0, Color(0.5, 0.9, 1.0))

	# 黑色巨镜（北端）：深色镜板 + 发光镜框
	add_box(Vector3(0, 1.5, -3.3), Vector3(9.6, 3.0, 0.3), Color(0.03, 0.04, 0.08))
	add_box(Vector3(0, 3.06, -3.25), Vector3(10.0, 0.16, 0.4), Color(0.45, 0.8, 1.0), 1.4)
	add_box(Vector3(-4.9, 1.5, -3.25), Vector3(0.16, 3.0, 0.4), Color(0.45, 0.8, 1.0), 1.4)
	add_box(Vector3(4.9, 1.5, -3.25), Vector3(0.16, 3.0, 0.4), Color(0.45, 0.8, 1.0), 1.4)
	add_label(Vector3(0, 2.2, -3.05), "镜 界 · 深 层", 44, Color(0.72, 0.9, 1.0), 0.010)

	# 四周悬浮巨镜片
	_shard(Vector3(-5.4, 2.8, -1.4), Vector3(1.0, 1.8, 0.14), Vector3(16, 30, 20), Color(0.42, 0.62, 0.9), 0.5)
	_shard(Vector3(5.4, 2.9, -1.0), Vector3(1.0, 1.7, 0.14), Vector3(18, -30, -18), Color(0.42, 0.62, 0.9), 0.5)
	_shard(Vector3(-5.2, 1.5, 2.2), Vector3(0.7, 1.0, 0.10), Vector3(-14, 26, 24), Color(0.36, 0.54, 0.8), 0.42)
	_shard(Vector3(5.2, 1.5, 2.4), Vector3(0.7, 1.0, 0.10), Vector3(12, -26, -22), Color(0.36, 0.54, 0.8), 0.42)
	_shard(Vector3(0.0, 3.9, -2.0), Vector3(1.6, 0.6, 0.12), Vector3(64, 0, 0), Color(0.4, 0.62, 0.92), 0.55)
	for px in [-6.8, 6.8]:
		for pz in [-2.2, 1.6, 4.6]:
			add_box(Vector3(px, 2.8, pz), Vector3(0.55, 5.6, 0.55), Color(0.06, 0.07, 0.13))
			add_box(Vector3(px, 5.65, pz), Vector3(0.75, 0.12, 0.75), Color(0.35, 0.62, 0.9), 0.9)

	# 灯光（冷蓝 + 中央偏紫）
	add_omni(Vector3(0, 3.4, 2.2), Color(0.62, 0.7, 1.0), 1.0, 11.0)
	add_omni(Vector3(0, 3.4, -1.6), Color(0.68, 0.62, 1.0), 1.05, 11.0)
	add_omni(Vector3(-4.0, 2.8, 0.6), Color(0.5, 0.62, 0.95), 0.7, 9.0)
	add_omni(Vector3(4.0, 2.8, 0.6), Color(0.5, 0.62, 0.95), 0.7, 9.0)

	# 同伴（被裂缝隔在两侧后方）
	add_npc("gu_qinglan", "顾清岚", "gu_qinglan", Vector3(-3.3, 0, 2.5), 10.0, 2.0, "对话")
	add_npc("xia_zhi", "夏栀", "xia_zhi", Vector3(3.3, 0, 2.5), -10.0, 2.0, "对话")


# ---------------------------------------------------------------- 敌人与演出节点

func spawn_enemies(ids: Array, positions: Array) -> Array:
	var nodes: Array = []
	for i in ids.size():
		var id := str(ids[i])
		var ps: PackedScene = load(MON_DIR + id + ".glb")
		var node: Node3D = ps.instantiate() if ps != null else Node3D.new()
		var pos: Vector3 = positions[i] if i < positions.size() else Vector3(0, 0, -1.6)
		node.position = pos
		add_child(node)
		nodes.append(node)
		spawn_enemies_nodes.append(node)
	return nodes


func clear_enemies() -> void:
	for n in spawn_enemies_nodes:
		if is_instance_valid(n):
			n.queue_free()
	spawn_enemies_nodes.clear()


func show_core() -> void:
	if core_node != null:
		return
	core_node = Node3D.new()
	core_node.position = Vector3(0.0, 1.0, -2.4)
	add_child(core_node)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.42, 0.42, 0.42)
	mi.mesh = bm
	mi.material_override = make_mat(Color(0.6, 0.95, 1.0), 2.2)
	mi.rotation_degrees = Vector3(45, 45, 0)
	core_node.add_child(mi)
	add_omni(Vector3(0.0, 1.6, -2.2), Color(0.55, 0.9, 1.0), 1.1, 6.0)
	add_label(Vector3(0.0, 1.9, -2.3), "镜核", 34, Color(0.75, 0.95, 1.0), 0.009)


func show_shadow() -> void:
	if shadow_node != null:
		return
	var ps: PackedScene = load(MON_DIR + "reflection_linzhou.glb")
	shadow_node = ps.instantiate() if ps != null else Node3D.new()
	shadow_node.position = Vector3(0.0, 0.0, -3.2)
	add_child(shadow_node)


func hide_shadow() -> void:
	if shadow_node != null:
		shadow_node.queue_free()
		shadow_node = null


func show_boss() -> Node3D:
	if boss_node != null:
		return boss_node
	var ps: PackedScene = load(MON_DIR + "reflection_linzhou.glb")
	boss_node = ps.instantiate() if ps != null else Node3D.new()
	boss_node.position = Vector3(0.0, 0.0, -0.9)
	add_child(boss_node)
	return boss_node


func hide_boss() -> void:
	if boss_node != null:
		boss_node.queue_free()
		boss_node = null


func _process(delta: float) -> void:
	_t += delta
	if core_node != null:
		core_node.rotation.y += delta * 1.6
		core_node.position.y = 1.0 + sin(_t * 2.2) * 0.08
	for i in _shard_nodes.size():
		var s: MeshInstance3D = _shard_nodes[i]
		if is_instance_valid(s):
			s.position.y += sin(_t * 1.1 + i * 1.3) * 0.0016
