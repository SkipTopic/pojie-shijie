class_name LabRoomStage
extends StageBase
## 序章 · 三号镜室（上帝俯视微缩沙盘）：北墙镜门 + 镜台 + 控制台 + 三名科学家；支持警报/镜面增亮
## 布局按上帝俯视（俯角约 61.5°）收紧：出生点即可看到完整镜门与招牌

var _mirror_mat: StandardMaterial3D
var _alarm_mat: StandardMaterial3D
var _alarm_on := false
var _mirror_boost := 0.0
var _t := 0.0


func _ready() -> void:
	if baked:
		bind_baked()
		return
	player_model = "res://assets/models/characters/xu_wen.glb"
	bgm = "bgm_rift.ogg"
	spawn_point = Vector3(0.0, 0.0, 2.0)
	walk_bounds = Rect2(-5.4, -0.4, 10.8, 3.8)

	add_env(Color(0.03, 0.04, 0.07), Color(0.52, 0.58, 0.74), 0.48)

	# 地面 / 北墙 / 侧墙（不设天花板：俯视会挡镜头）
	add_plane(Vector3(0, 0, 1.2), Vector2(12.2, 10.6), Color(0.14, 0.16, 0.2))
	add_box(Vector3(0, 1.8, -3.15), Vector3(12.2, 3.6, 0.3), Color(0.19, 0.22, 0.27))
	add_box(Vector3(-6.15, 1.8, 1.2), Vector3(0.3, 3.6, 10.6), Color(0.2, 0.23, 0.28))
	add_box(Vector3(6.15, 1.8, 1.2), Vector3(0.3, 3.6, 10.6), Color(0.2, 0.23, 0.28))

	# 灯光（不设悬空灯带：俯视下会变成漂浮白块并挡住镜门）
	for p in [Vector3(-3.2, 3.0, -1.6), Vector3(3.2, 3.0, -1.6), Vector3(0, 3.0, 1.6)]:
		add_omni(p, Color(0.76, 0.85, 1.0), 1.05, 10.0)

	# 镜门（北墙中央，背板 + 发光镜面 + 金色上框）
	add_box(Vector3(0, 1.7, -3.0), Vector3(3.4, 3.4, 0.3), Color(0.24, 0.29, 0.35))
	_mirror_mat = StandardMaterial3D.new()
	_mirror_mat.albedo_color = Color(0.56, 0.82, 0.9)
	_mirror_mat.roughness = 0.25
	_mirror_mat.emission_enabled = true
	_mirror_mat.emission = Color(0.5, 0.86, 1.0)
	_mirror_mat.emission_energy_multiplier = 0.55
	var mirror := MeshInstance3D.new()
	mirror.name = "MirrorSurface"
	var mm := BoxMesh.new()
	mm.size = Vector3(2.6, 2.3, 0.12)
	mirror.mesh = mm
	mirror.material_override = _mirror_mat
	mirror.position = Vector3(0, 1.45, -2.62)
	add_child(mirror)
	add_box(Vector3(0, 2.72, -2.66), Vector3(3.2, 0.16, 0.24), Color(0.7, 0.58, 0.24))
	add_label(Vector3(0, 3.04, -2.0), "镜界研究所 · 三号镜室", 38, Color(0.86, 0.94, 1.0), 0.010)
	add_label(Vector3(-2.55, 2.0, -2.35), "镜钥同步装置", 34, Color(0.6, 0.95, 1.0), 0.009)

	# 镜台与台阶
	add_solid_box(Vector3(0, 0.12, -1.6), Vector3(4.4, 0.24, 2.2), Color(0.21, 0.25, 0.3))
	add_box(Vector3(0, 0.07, -0.25), Vector3(2.6, 0.14, 0.5), Color(0.25, 0.29, 0.35))

	# 控制台 ×2 + 屏幕
	add_solid_box(Vector3(-4.1, 0.55, 0.6), Vector3(1.9, 1.1, 0.7), Color(0.2, 0.24, 0.3))
	add_box(Vector3(-4.1, 1.32, 0.97), Vector3(1.1, 0.42, 0.06), Color(0.25, 0.9, 0.78), 1.6)
	add_solid_box(Vector3(4.1, 0.55, 0.6), Vector3(1.9, 1.1, 0.7), Color(0.2, 0.24, 0.3))
	add_box(Vector3(4.1, 1.32, 0.97), Vector3(1.1, 0.42, 0.06), Color(1.0, 0.58, 0.28), 1.4)
	# 地面线缆
	add_box(Vector3(-3.4, 0.03, -0.4), Vector3(0.12, 0.05, 2.4), Color(0.06, 0.06, 0.08))
	add_box(Vector3(3.4, 0.03, -0.4), Vector3(0.12, 0.05, 2.4), Color(0.06, 0.06, 0.08))
	# 墙边管道
	add_box(Vector3(-6.0, 2.9, 1.2), Vector3(0.16, 0.16, 10.4), Color(0.34, 0.38, 0.44))
	add_box(Vector3(6.0, 2.9, 1.2), Vector3(0.16, 0.16, 10.4), Color(0.34, 0.38, 0.44))

	# 警报灯（平时暗，警报时闪烁）
	_alarm_mat = StandardMaterial3D.new()
	_alarm_mat.albedo_color = Color(0.4, 0.08, 0.08)
	_alarm_mat.emission_enabled = true
	_alarm_mat.emission = Color(1.0, 0.12, 0.08)
	_alarm_mat.emission_energy_multiplier = 0.15
	var alarm_pos := [Vector3(-5.9, 3.05, -2.3), Vector3(5.9, 3.05, -2.3), Vector3(-5.9, 3.05, 2.2), Vector3(5.9, 3.05, 2.2), Vector3(0, 3.42, -2.86)]
	for ai in alarm_pos.size():
		var lamp := MeshInstance3D.new()
		lamp.name = "AlarmLamp_%d" % ai
		var bm := BoxMesh.new()
		bm.size = Vector3(0.42, 0.22, 0.16)
		lamp.mesh = bm
		lamp.material_override = _alarm_mat
		lamp.position = alarm_pos[ai]
		add_child(lamp)

	if not bake_skip_runtime:
		_setup_runtime()


## 运行期对象：三名科学家 NPC
func _setup_runtime() -> void:
	if not npcs.is_empty():
		return
	add_npc("zhong_huaiyuan", "钟怀远", "zhong_huaiyuan", Vector3(-1.75, 0, 0.05), 0.0, 2.0, "对话")
	add_npc("gao_yuan", "高远", "gao_yuan", Vector3(1.6, 0, 0.1), 0.0, 2.0, "对话")
	add_npc("fang_lan", "方岚", "fang_lan", Vector3(2.95, 0, -0.95), 0.0, 2.0, "对话")


## 烘焙场景加载后：重新绑定镜面/警报灯材质与 NPC
func bind_baked() -> void:
	super.bind_baked()
	_alarm_on = false
	_mirror_boost = 0.0
	var ms := get_node_or_null("MirrorSurface") as MeshInstance3D
	if ms != null:
		_mirror_mat = ms.material_override as StandardMaterial3D
	var al := get_node_or_null("AlarmLamp_0") as MeshInstance3D
	if al != null:
		_alarm_mat = al.material_override as StandardMaterial3D
	_setup_runtime()


func set_alarm(on: bool) -> void:
	_alarm_on = on
	if not on and _alarm_mat != null:
		_alarm_mat.emission_energy_multiplier = 0.15


func boost_mirror(v: float) -> void:
	_mirror_boost = v


func _process(delta: float) -> void:
	_t += delta
	var base := 0.55 + 0.12 * sin(_t * 1.8) + _mirror_boost
	if _alarm_on:
		base += 0.6 + 0.4 * absf(sin(_t * 6.0))
	if _mirror_mat != null:
		_mirror_mat.emission_energy_multiplier = base
	if _alarm_on and _alarm_mat != null:
		_alarm_mat.emission_energy_multiplier = 0.4 + 2.8 * absf(sin(_t * 9.0))
