class_name MirrorFloor1Stage
extends StageBase
## 镜界 · 第 1 层（200 层镜界的第一层：自由探索 + 与 2 名队友一起战斗）
## 灰色石台迷宫：入口（南）→ 镜屑群 → 宝箱（东）→ 通往第 2 层的楼梯（北，暂未开放）→ 返回点（西南）

const SPAWN_POS := Vector3(0.0, 0.0, 3.6)
const STAIRS_POS := Vector3(0.0, 0.0, -4.5)
const RETURN_POS := Vector3(-6.2, 0.0, 3.6)
const CHEST_POS := Vector3(5.6, 0.0, -3.6)
const BOUNDS := Rect2(-7.2, -5.2, 14.4, 10.0)
const ENEMY_SPAWNS := [
	Vector3(-3.6, 0.0, -1.6),
	Vector3(3.4, 0.0, -2.0),
	Vector3(0.0, 0.0, -3.4),
	Vector3(-5.0, 0.0, -3.6),
	Vector3(5.2, 0.0, 0.6),
]

var combat: ActionCombat = null
var _shards: Array = []
var _t := 0.0
var _chest_node: Node3D = null
var _chest_open := false


func _ready() -> void:
	if baked:
		bind_baked()
		return
	player_model = "res://assets/models/characters/lin_zhou.glb"
	bgm = "bgm_rift.ogg"
	spawn_point = SPAWN_POS
	walk_bounds = BOUNDS

	add_env(Color(0.05, 0.06, 0.11), Color(0.62, 0.68, 0.92), 0.72, true, Color(0.05, 0.07, 0.14), 0.02)

	# 地面 + 石台网格
	add_plane(Vector3(0, 0, -0.4), Vector2(34, 30), Color(0.12, 0.13, 0.21))
	add_plane(Vector3(0, 0.006, -0.2), Vector2(14.6, 10.4), Color(0.2, 0.22, 0.34))
	for i in 8:
		add_plane(Vector3(-7.0 + i * 2.0, 0.01, -0.2), Vector2(0.03, 10.2), Color(0.3, 0.36, 0.54))
	for j in 6:
		add_plane(Vector3(0.0, 0.01, -5.0 + j * 2.0), Vector2(14.4, 0.03), Color(0.3, 0.36, 0.54))
	# 边界发光条
	var c := Color(0.42, 0.8, 1.0)
	add_box(Vector3(0, 0.02, BOUNDS.position.y), Vector3(BOUNDS.size.x, 0.04, 0.08), c, 1.3)
	add_box(Vector3(0, 0.02, BOUNDS.position.y + BOUNDS.size.y), Vector3(BOUNDS.size.x, 0.04, 0.08), c, 1.3)
	add_box(Vector3(BOUNDS.position.x, 0.02, -0.2), Vector3(0.08, 0.04, BOUNDS.size.y), c, 1.3)
	add_box(Vector3(BOUNDS.position.x + BOUNDS.size.x, 0.02, -0.2), Vector3(0.08, 0.04, BOUNDS.size.y), c, 1.3)

	# 石柱（障碍）
	var pillars := [[Vector3(-2.8, 0.0, -1.0), 1.0, 2.2], [Vector3(2.8, 0.0, -1.0), 1.0, 2.2], [Vector3(0.0, 0.0, 1.4), 1.2, 1.8]]
	for p in pillars:
		var pp: Vector3 = p[0]
		add_solid_box(Vector3(pp.x, 1.1, pp.z), Vector3(float(p[1]), 2.2, float(p[1])), Color(0.24, 0.26, 0.38))
		add_box(Vector3(pp.x, 2.24, pp.z), Vector3(float(p[1]) + 0.1, 0.08, float(p[1]) + 0.1), Color(0.4, 0.74, 0.96), 1.2)

	# 通往第 2 层的楼梯（北，暂锁）
	for s in 4:
		add_box(Vector3(0.0, 0.12 + s * 0.24, -4.2 - s * 0.34), Vector3(2.0, 0.24, 0.4), Color(0.28, 0.3, 0.44))
	add_box(Vector3(0.0, 1.1, -5.5), Vector3(2.4, 2.2, 0.12), Color(0.06, 0.08, 0.14), 0.2)
	add_box(Vector3(0.0, 2.24, -5.5), Vector3(2.6, 0.1, 0.2), Color(0.42, 0.8, 1.0), 1.4)
	# 返回大厅点（西南发光圆环）
	var ring := MeshInstance3D.new()
	var rcm := CylinderMesh.new()
	rcm.top_radius = 0.9
	rcm.bottom_radius = 0.9
	rcm.height = 0.04
	ring.mesh = rcm
	ring.material_override = make_mat(Color(0.4, 0.82, 1.0), 1.4)
	ring.position = Vector3(RETURN_POS.x, 0.03, RETURN_POS.z)
	add_child(ring)

	# 宝箱（东侧）
	_chest_node = Node3D.new()
	_chest_node.name = "ChestProp"
	_chest_node.position = CHEST_POS
	add_child(_chest_node)
	var chest := MeshInstance3D.new()
	var cbm := BoxMesh.new()
	cbm.size = Vector3(0.7, 0.5, 0.5)
	chest.mesh = cbm
	chest.material_override = make_mat(Color(0.56, 0.42, 0.2))
	chest.position.y = 0.25
	_chest_node.add_child(chest)
	var lid := MeshInstance3D.new()
	var lbm := BoxMesh.new()
	lbm.size = Vector3(0.74, 0.14, 0.54)
	lid.mesh = lbm
	lid.material_override = make_mat(Color(0.86, 0.72, 0.36), 0.6)
	lid.position.y = 0.56
	_chest_node.add_child(lid)

	# 悬浮碎镜
	var shard_defs := [
		[Vector3(-7.8, 2.8, -2.0), Vector3(1.0, 1.8, 0.12), Vector3(14, 30, 16)],
		[Vector3(7.8, 2.6, -1.0), Vector3(0.9, 1.6, 0.12), Vector3(18, -34, -14)],
		[Vector3(-5.0, 3.4, -5.6), Vector3(0.8, 1.4, 0.1), Vector3(22, 12, 18)],
		[Vector3(4.6, 3.6, -5.8), Vector3(0.9, 1.5, 0.1), Vector3(-20, -18, 12)],
		[Vector3(-8.4, 1.8, 3.0), Vector3(0.7, 1.1, 0.1), Vector3(8, 40, -20)],
		[Vector3(8.6, 2.0, 3.8), Vector3(0.7, 1.2, 0.1), Vector3(-14, -28, 24)],
	]
	for si in shard_defs.size():
		var sd: Array = shard_defs[si]
		var mi2 := add_box(sd[0], sd[1], Color(0.55, 0.8, 0.96), 0.55)
		mi2.rotation_degrees = sd[2]
		mi2.name = "FloatShard_%d" % si
		_shards.append(mi2)

	# 远处碎镜天空
	add_box(Vector3(0, 7.0, -15.0), Vector3(22.0, 8.0, 0.4), Color(0.04, 0.06, 0.12), 0.15)
	for i in 6:
		var sky_cr := add_box(Vector3(-8.0 + i * 3.2, 7.2 + (i % 2) * 0.7, -14.7), Vector3(0.08, 4.6, 0.1), Color(0.5, 0.82, 1.0), 1.6)
		sky_cr.rotation_degrees = Vector3(0, 0, -18.0 + i * 8.0)

	# 灯光
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-56.0, 24.0, 0.0)
	sun.light_energy = 0.4
	sun.light_color = Color(0.74, 0.84, 1.0)
	add_child(sun)
	add_omni(Vector3(0.0, 3.8, 1.0), Color(0.72, 0.84, 1.0), 1.5, 18.0)
	add_omni(Vector3(-5.0, 2.8, -2.0), Color(0.55, 0.7, 1.0), 0.9, 11.0)
	add_omni(Vector3(5.0, 2.8, -1.5), Color(0.55, 0.7, 1.0), 0.9, 11.0)
	add_omni(Vector3(0.0, 2.6, -4.4), Color(0.5, 0.82, 1.0), 0.9, 8.0)

	if not bake_skip_runtime:
		_setup_runtime()


func _setup_runtime() -> void:
	if combat == null:
		combat = ActionCombat.new()
		combat.name = "ActionCombat"
		add_child(combat)
	if get_node_or_null("FloorLabel") == null:
		var lb := Label3D.new()
		lb.name = "FloorLabel"
		lb.text = Loc.t("floor.title")
		lb.font = font()
		lb.font_size = 64
		lb.pixel_size = 0.009
		lb.modulate = Color(0.72, 0.88, 1.0)
		lb.outline_size = 16
		lb.outline_modulate = Color(0, 0, 0, 0.9)
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.position = Vector3(0.0, 2.9, -4.4)
		add_child(lb)


func bind_baked() -> void:
	super.bind_baked()
	_chest_node = get_node_or_null("ChestProp") as Node3D
	_chest_open = false
	_shards.clear()
	for c in get_children():
		if String(c.name).begins_with("FloatShard_"):
			_shards.append(c)
	_setup_runtime()


func open_chest() -> bool:
	if _chest_open or _chest_node == null:
		return false
	_chest_open = true
	_chest_node.visible = false
	return true


func _process(delta: float) -> void:
	_t += delta
	for i in _shards.size():
		var s: MeshInstance3D = _shards[i]
		if is_instance_valid(s):
			s.position.y += sin(_t * 1.1 + i * 1.3) * 0.0022
