class_name LabRoomStage
extends StageBase
## 序章 · 三号镜室：中央镜门 + 控制台 + 三名科学家；支持警报/镜面增亮

var _mirror_mat: StandardMaterial3D
var _alarm_mat: StandardMaterial3D
var _alarm_on := false
var _mirror_boost := 0.0
var _t := 0.0


func _ready() -> void:
	player_model = "res://assets/models/characters/xu_wen.glb"
	bgm = "bgm_rift.ogg"
	spawn_point = Vector3(0.0, 0.0, 3.6)
	walk_bounds = Rect2(-5.4, -3.0, 10.8, 8.0)

	add_env(Color(0.03, 0.04, 0.07), Color(0.52, 0.58, 0.74), 0.48)

	# 地面 / 墙 / 天花板
	add_plane(Vector3(0, 0, -0.5), Vector2(12.2, 13.2), Color(0.14, 0.16, 0.2))
	add_box(Vector3(0, 1.9, -6.65), Vector3(12.2, 3.8, 0.3), Color(0.19, 0.22, 0.27))
	add_box(Vector3(-6.15, 1.9, -0.5), Vector3(0.3, 3.8, 13.2), Color(0.2, 0.23, 0.28))
	add_box(Vector3(6.15, 1.9, -0.5), Vector3(0.3, 3.8, 13.2), Color(0.2, 0.23, 0.28))
	# 顶部灯带与灯光
	for z in [-4.0, -0.5, 3.0]:
		add_box(Vector3(0, 3.7, z), Vector3(2.4, 0.06, 0.5), Color(0.82, 0.9, 1.0), 1.6)
	for p in [Vector3(-3.2, 3.0, -2.0), Vector3(3.2, 3.0, -2.0), Vector3(0, 3.0, 2.0)]:
		add_omni(p, Color(0.76, 0.85, 1.0), 1.05, 10.0)

	# 镜门（北墙中央）
	add_box(Vector3(0, 2.0, -6.3), Vector3(3.8, 4.1, 0.35), Color(0.24, 0.29, 0.35))
	_mirror_mat = StandardMaterial3D.new()
	_mirror_mat.albedo_color = Color(0.56, 0.82, 0.9)
	_mirror_mat.roughness = 0.25
	_mirror_mat.emission_enabled = true
	_mirror_mat.emission = Color(0.5, 0.86, 1.0)
	_mirror_mat.emission_energy_multiplier = 0.55
	var mirror := MeshInstance3D.new()
	var mm := BoxMesh.new()
	mm.size = Vector3(2.9, 3.3, 0.12)
	mirror.mesh = mm
	mirror.material_override = _mirror_mat
	mirror.position = Vector3(0, 2.1, -6.08)
	add_child(mirror)
	# 镜框上沿
	add_box(Vector3(0, 3.82, -6.15), Vector3(3.6, 0.2, 0.3), Color(0.7, 0.58, 0.24))
	add_label(Vector3(0, 4.25, -6.2), "镜界研究所 · 三号镜室", 58, Color(0.86, 0.94, 1.0), 0.012)
	add_label(Vector3(2.3, 2.9, -6.0), "镜钥同步装置", 42, Color(0.6, 0.95, 1.0), 0.010)

	# 镜台与台阶
	add_solid_box(Vector3(0, 0.15, -4.6), Vector3(4.6, 0.3, 2.6), Color(0.21, 0.25, 0.3))
	add_box(Vector3(0, 0.42, -5.75), Vector3(3.4, 0.5, 0.5), Color(0.28, 0.33, 0.4))
	add_box(Vector3(0, 0.08, -3.15), Vector3(2.6, 0.16, 0.5), Color(0.25, 0.29, 0.35))

	# 控制台 ×2 + 屏幕
	add_solid_box(Vector3(-4.2, 0.55, -2.2), Vector3(1.9, 1.1, 0.7), Color(0.2, 0.24, 0.3))
	add_box(Vector3(-4.2, 1.32, -1.9), Vector3(1.1, 0.42, 0.06), Color(0.25, 0.9, 0.78), 1.6)
	add_solid_box(Vector3(4.2, 0.55, -2.2), Vector3(1.9, 1.1, 0.7), Color(0.2, 0.24, 0.3))
	add_box(Vector3(4.2, 1.32, -1.9), Vector3(1.1, 0.42, 0.06), Color(1.0, 0.58, 0.28), 1.4)
	# 地面线缆
	add_box(Vector3(-3.4, 0.03, -3.6), Vector3(0.12, 0.05, 3.2), Color(0.06, 0.06, 0.08))
	add_box(Vector3(3.4, 0.03, -3.6), Vector3(0.12, 0.05, 3.2), Color(0.06, 0.06, 0.08))
	# 墙边管道
	add_box(Vector3(-6.0, 2.9, -0.5), Vector3(0.16, 0.16, 13.0), Color(0.34, 0.38, 0.44))
	add_box(Vector3(6.0, 2.9, -0.5), Vector3(0.16, 0.16, 13.0), Color(0.34, 0.38, 0.44))

	# 警报灯（平时暗，警报时闪烁）
	_alarm_mat = StandardMaterial3D.new()
	_alarm_mat.albedo_color = Color(0.4, 0.08, 0.08)
	_alarm_mat.emission_enabled = true
	_alarm_mat.emission = Color(1.0, 0.12, 0.08)
	_alarm_mat.emission_energy_multiplier = 0.15
	for p in [Vector3(-5.9, 3.1, -4.5), Vector3(5.9, 3.1, -4.5), Vector3(-5.9, 3.1, 1.5), Vector3(5.9, 3.1, 1.5), Vector3(0, 4.55, -6.1)]:
		var lamp := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.42, 0.22, 0.16)
		lamp.mesh = bm
		lamp.material_override = _alarm_mat
		lamp.position = p
		add_child(lamp)

	# NPC：钟怀远 / 高远 / 方岚
	add_npc("zhong_huaiyuan", "钟怀远", "zhong_huaiyuan", Vector3(-1.8, 0, -1.7), 0.0, 2.0, "对话")
	add_npc("gao_yuan", "高远", "gao_yuan", Vector3(1.7, 0, -1.6), 0.0, 2.0, "对话")
	add_npc("fang_lan", "方岚", "fang_lan", Vector3(2.75, 0, -3.4), 0.0, 2.0, "对话")


func set_alarm(on: bool) -> void:
	_alarm_on = on
	if not on:
		_alarm_mat.emission_energy_multiplier = 0.15


func boost_mirror(v: float) -> void:
	_mirror_boost = v


func _process(delta: float) -> void:
	_t += delta
	var base := 0.55 + 0.12 * sin(_t * 1.8) + _mirror_boost
	if _alarm_on:
		base += 0.6 + 0.4 * absf(sin(_t * 6.0))
	_mirror_mat.emission_energy_multiplier = base
	if _alarm_on:
		_alarm_mat.emission_energy_multiplier = 0.4 + 2.8 * absf(sin(_t * 9.0))
