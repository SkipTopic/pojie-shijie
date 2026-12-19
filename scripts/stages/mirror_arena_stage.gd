class_name MirrorArenaStage
extends StageBase
## 第一章 · 镜中世界（入口 · 实时动作战斗教学场）
## 灰色地面、头顶碎镜、悬浮镜片、发光裂缝；地上一截断裂的铁管（主角随手捡起当武器）。
## 战斗由 ActionCombat 子节点驱动；教学结束后 show_senpais() 让顾清岚 / 夏栀赶到。

const WEAPON_POS := Vector3(0.75, 0.0, 1.55)
const SENPAI_GU := Vector3(-1.7, 0.0, 1.35)
const SENPAI_XIA := Vector3(1.7, 0.0, 1.35)
const ARENA_RECT := Rect2(-5.2, -4.0, 10.4, 8.2)

var combat: ActionCombat = null
var _weapon: Node3D = null
var _shards: Array = []
var _t := 0.0
var _senpais_shown := false


func _ready() -> void:
	if baked:
		bind_baked()
		return
	player_model = "res://assets/models/characters/lin_zhou.glb"
	bgm = "bgm_rift.ogg"
	spawn_point = Vector3(0.0, 0.0, 2.6)
	walk_bounds = ARENA_RECT

	add_env(Color(0.06, 0.075, 0.13), Color(0.68, 0.74, 0.95), 0.8, true, Color(0.06, 0.08, 0.15), 0.018)

	# 地面
	add_plane(Vector3(0, 0, -0.2), Vector2(30, 28), Color(0.14, 0.15, 0.24))
	add_plane(Vector3(0, 0.006, 0.0), Vector2(10.8, 8.6), Color(0.22, 0.24, 0.37))
	# 地面浅色网格线（方便看清走位）
	for i in 6:
		add_plane(Vector3(-5.0 + i * 2.0, 0.01, 0.0), Vector2(0.03, 8.4), Color(0.32, 0.38, 0.56))
	for j in 5:
		add_plane(Vector3(0.0, 0.01, -4.0 + j * 2.0), Vector2(10.6, 0.03), Color(0.32, 0.38, 0.56))
	# 场地边界发光条（标出战斗区域）
	var c := Color(0.42, 0.8, 1.0)
	add_box(Vector3(0, 0.02, ARENA_RECT.position.y), Vector3(ARENA_RECT.size.x, 0.04, 0.08), c, 1.3)
	add_box(Vector3(0, 0.02, ARENA_RECT.position.y + ARENA_RECT.size.y), Vector3(ARENA_RECT.size.x, 0.04, 0.08), c, 1.3)
	add_box(Vector3(ARENA_RECT.position.x, 0.02, 0.1), Vector3(0.08, 0.04, ARENA_RECT.size.y), c, 1.3)
	add_box(Vector3(ARENA_RECT.position.x + ARENA_RECT.size.x, 0.02, 0.1), Vector3(0.08, 0.04, ARENA_RECT.size.y), c, 1.3)

	# 地面发光裂缝
	for cr in [[Vector3(-2.6, 0.03, -2.6), 1.8, 24.0], [Vector3(2.8, 0.03, 2.2), 1.5, -36.0], [Vector3(0.2, 0.03, -3.3), 2.2, 8.0], [Vector3(3.3, 0.03, -2.4), 1.2, 52.0]]:
		var mi := add_box(cr[0], Vector3(0.08, 0.04, cr[1]), Color(0.45, 0.85, 1.0), 1.7)
		mi.rotation_degrees = Vector3(0, cr[2], 0)

	# 四周悬浮碎镜
	var shard_defs := [
		[Vector3(-5.6, 2.6, -1.6), Vector3(1.0, 1.7, 0.12), Vector3(14, 30, 16)],
		[Vector3(-5.0, 1.3, -3.2), Vector3(0.7, 1.0, 0.1), Vector3(-16, -24, 28)],
		[Vector3(5.7, 2.8, -1.0), Vector3(0.9, 1.6, 0.12), Vector3(18, -34, -14)],
		[Vector3(5.2, 1.4, 2.6), Vector3(0.7, 1.1, 0.1), Vector3(-10, 22, -24)],
		[Vector3(-3.2, 3.2, -4.4), Vector3(0.8, 1.3, 0.1), Vector3(22, 12, 18)],
		[Vector3(2.4, 3.4, -4.6), Vector3(0.9, 1.5, 0.1), Vector3(-20, -18, 12)],
		[Vector3(-6.2, 2.0, 2.4), Vector3(0.6, 1.0, 0.1), Vector3(8, 40, -20)],
		[Vector3(6.4, 2.2, 3.4), Vector3(0.7, 1.2, 0.1), Vector3(-14, -28, 24)],
	]
	for si in shard_defs.size():
		var sd = shard_defs[si]
		var mi2 := add_box(sd[0], sd[1], Color(0.55, 0.8, 0.96), 0.55)
		mi2.rotation_degrees = sd[2]
		mi2.name = "FloatShard_%d" % si
		_shards.append(mi2)

	# 远处的碎镜天空（高处的黑色镜面 + 裂光）
	add_box(Vector3(0, 6.0, -13.0), Vector3(16.0, 7.0, 0.4), Color(0.05, 0.07, 0.13), 0.15)
	for i in 5:
		var sky_cr := add_box(Vector3(-6.0 + i * 3.0, 6.2 + (i % 2) * 0.6, -12.7), Vector3(0.08, 4.2, 0.1), Color(0.5, 0.82, 1.0), 1.6)
		sky_cr.rotation_degrees = Vector3(0, 0, -18.0 + i * 9.0)

	# 地上的铁管（主角随手捡起的武器）
	_weapon = Node3D.new()
	_weapon.name = "WeaponProp"
	_weapon.position = WEAPON_POS
	add_child(_weapon)
	var pipe := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.075, 0.075, 1.05)
	pipe.mesh = pm
	pipe.material_override = make_mat(Color(0.56, 0.6, 0.66), 0.15)
	pipe.rotation_degrees = Vector3(0, 28.0, 0)
	pipe.position.y = 0.07
	_weapon.add_child(pipe)
	var joint := MeshInstance3D.new()
	var jm := BoxMesh.new()
	jm.size = Vector3(0.11, 0.11, 0.16)
	joint.mesh = jm
	joint.material_override = make_mat(Color(0.38, 0.3, 0.24))
	joint.rotation_degrees = Vector3(0, 28.0, 0)
	joint.position = Vector3(0.19, 0.07, -0.37)
	_weapon.add_child(joint)

	# 灯光
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-56.0, 24.0, 0.0)
	sun.light_energy = 0.42
	sun.light_color = Color(0.74, 0.84, 1.0)
	add_child(sun)
	add_omni(Vector3(0.0, 3.6, 1.0), Color(0.72, 0.84, 1.0), 1.5, 16.0)
	add_omni(Vector3(-3.8, 2.6, -1.0), Color(0.55, 0.7, 1.0), 0.9, 10.0)
	add_omni(Vector3(3.8, 2.6, 0.5), Color(0.55, 0.7, 1.0), 0.9, 10.0)

	if not bake_skip_runtime:
		_setup_runtime()


## 运行期对象（烘焙场景加载后由 bind_baked 调用）：战斗控制器节点
func _setup_runtime() -> void:
	if combat != null:
		return
	combat = ActionCombat.new()
	combat.name = "ActionCombat"
	add_child(combat)


## 烘焙场景加载后：绑定铁管道具 / 悬浮碎镜动画节点 / 战斗控制器
func bind_baked() -> void:
	super.bind_baked()
	_weapon = get_node_or_null("WeaponProp") as Node3D
	_shards.clear()
	for c in get_children():
		if String(c.name).begins_with("FloatShard_"):
			_shards.append(c)
	_senpais_shown = false
	_setup_runtime()


func hide_weapon() -> void:
	if _weapon != null:
		_weapon.visible = false


## 教学战结束后：顾清岚、夏栀赶到
func show_senpais() -> void:
	if _senpais_shown:
		return
	_senpais_shown = true
	add_npc("gu_qinglan", "顾清岚", "gu_qinglan", SENPAI_GU, 160.0, 2.2, "")
	add_npc("xia_zhi", "夏栀", "xia_zhi", SENPAI_XIA, 200.0, 2.2, "")


func _process(delta: float) -> void:
	_t += delta
	for i in _shards.size():
		var s: MeshInstance3D = _shards[i]
		if is_instance_valid(s):
			s.position.y += sin(_t * 1.1 + i * 1.3) * 0.0022
