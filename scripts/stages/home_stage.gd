class_name HomeStage
extends StageBase
## 林昼的家：卧室（+Z）与客厅（-Z），玄关在客厅北墙
## mode: morning（清晨·暖光） / evening（傍晚·橙色夕照） / night（深夜·冷蓝月光 + 浴室镜面）

var exit_pos := Vector3(1.6, 0.0, -5.0)
var living_trigger_z := -1.8
var mode := "morning"
var _mirror_mat: StandardMaterial3D = null
var _t := 0.0


func _ready() -> void:
	player_model = "res://assets/models/characters/lin_zhou.glb"
	bgm = "bgm_town.mp3"
	if spawn_point == Vector3.ZERO:
		spawn_point = Vector3(0.9, 0.0, 2.8)
	walk_bounds = Rect2(-4.6, -5.5, 9.2, 9.2)

	if mode == "night":
		add_env(Color(0.025, 0.035, 0.08), Color(0.44, 0.52, 0.82), 0.42)
	elif mode == "evening":
		add_env(Color(0.09, 0.065, 0.07), Color(1.0, 0.78, 0.6), 0.52)
	else:
		add_env(Color(0.05, 0.05, 0.08), Color(1.0, 0.9, 0.8), 0.55)

	# 地板 / 墙（向镜头后方延伸到 z=7.5，避免俯视底部露空）
	add_plane(Vector3(0, 0, 0.6), Vector2(10.4, 13.8), Color(0.36, 0.27, 0.20))
	add_box(Vector3(0, 1.4, -6.2), Vector3(10.4, 2.8, 0.3), Color(0.6, 0.55, 0.47))
	add_box(Vector3(-5.1, 1.4, 0.6), Vector3(0.3, 2.8, 13.8), Color(0.63, 0.58, 0.5))
	add_box(Vector3(5.1, 1.4, 0.6), Vector3(0.3, 2.8, 13.8), Color(0.63, 0.58, 0.5))

	# 窗户（北墙左侧）：晨光 / 夕照 / 月色
	if mode == "night":
		add_box(Vector3(-3.4, 1.85, -6.02), Vector3(1.9, 1.35, 0.08), Color(0.10, 0.14, 0.30), 0.35)
		add_omni(Vector3(-3.4, 2.3, -4.4), Color(0.42, 0.52, 0.9), 0.55, 8.0)
		add_omni(Vector3(1.6, 2.4, -1.6), Color(0.46, 0.52, 0.86), 0.5, 9.0)
	elif mode == "evening":
		add_box(Vector3(-3.4, 1.85, -6.02), Vector3(1.9, 1.35, 0.08), Color(0.95, 0.6, 0.32), 1.0)
		add_omni(Vector3(-3.4, 2.3, -4.4), Color(1.0, 0.64, 0.38), 1.05, 8.0)
		add_omni(Vector3(1.6, 2.4, -1.6), Color(1.0, 0.82, 0.6), 1.1, 9.0)
	else:
		add_box(Vector3(-3.4, 1.85, -6.02), Vector3(1.9, 1.35, 0.08), Color(0.66, 0.8, 0.94), 0.9)
		add_omni(Vector3(-3.4, 2.3, -4.4), Color(0.72, 0.84, 1.0), 1.1, 8.0)
		add_omni(Vector3(1.6, 2.4, -1.6), Color(1.0, 0.86, 0.66), 1.15, 9.0)
	add_box(Vector3(-3.4, 1.85, -5.98), Vector3(0.08, 1.4, 0.06), Color(0.35, 0.3, 0.25))
	add_box(Vector3(-3.4, 1.85, -5.98), Vector3(1.95, 0.08, 0.06), Color(0.35, 0.3, 0.25))

	# 卧室区（+Z）：床 / 书桌 / 衣柜
	add_solid_box(Vector3(-3.6, 0.28, 2.3), Vector3(1.75, 0.56, 2.3), Color(0.26, 0.36, 0.52))
	add_box(Vector3(-3.6, 0.64, 1.4), Vector3(0.95, 0.16, 0.42), Color(0.86, 0.86, 0.84))
	add_box(Vector3(-3.6, 0.60, 2.75), Vector3(1.62, 0.1, 1.25), Color(0.2, 0.3, 0.46))
	add_solid_box(Vector3(3.7, 0.38, 2.9), Vector3(1.7, 0.76, 0.7), Color(0.42, 0.29, 0.18))
	add_box(Vector3(3.7, 0.93, 2.95), Vector3(0.56, 0.3, 0.06), Color(0.14, 0.16, 0.2))
	add_box(Vector3(3.7, 0.95, 2.92), Vector3(0.5, 0.24, 0.03), Color(0.5, 0.75, 0.9), 0.7)
	add_solid_box(Vector3(3.7, 0.24, 2.05), Vector3(0.5, 0.48, 0.5), Color(0.22, 0.2, 0.18))
	add_solid_box(Vector3(4.72, 1.2, 1.1), Vector3(0.66, 2.4, 1.4), Color(0.33, 0.24, 0.16))

	# 客厅区（-Z）：电视柜 / 沙发 / 餐桌 / 厨房 / 冰箱
	add_solid_box(Vector3(-2.8, 0.3, -5.55), Vector3(2.3, 0.6, 0.5), Color(0.2, 0.16, 0.12))
	add_box(Vector3(-2.8, 1.2, -5.95), Vector3(1.75, 0.98, 0.1), Color(0.08, 0.09, 0.11))
	add_box(Vector3(-2.8, 1.2, -5.89), Vector3(1.58, 0.82, 0.04), Color(0.3, 0.5, 0.62), 0.6)
	add_solid_box(Vector3(-2.8, 0.35, -4.0), Vector3(2.6, 0.7, 1.0), Color(0.26, 0.33, 0.42))
	add_box(Vector3(-2.8, 0.95, -4.42), Vector3(2.6, 0.6, 0.24), Color(0.22, 0.28, 0.37))
	add_solid_box(Vector3(2.75, 0.38, -2.8), Vector3(1.8, 0.76, 1.0), Color(0.46, 0.32, 0.19))
	add_box(Vector3(2.3, 0.78, -2.8), Vector3(0.28, 0.03, 0.28), Color(0.9, 0.9, 0.86))
	add_box(Vector3(3.2, 0.78, -2.8), Vector3(0.28, 0.03, 0.28), Color(0.9, 0.9, 0.86))
	add_solid_box(Vector3(2.0, 0.25, -2.05), Vector3(0.46, 0.5, 0.46), Color(0.3, 0.22, 0.14))
	add_solid_box(Vector3(3.5, 0.25, -2.05), Vector3(0.46, 0.5, 0.46), Color(0.3, 0.22, 0.14))
	add_solid_box(Vector3(4.66, 0.45, -4.4), Vector3(0.7, 0.9, 2.5), Color(0.5, 0.5, 0.47))
	add_solid_box(Vector3(4.62, 0.9, -1.5), Vector3(0.8, 1.8, 0.9), Color(0.72, 0.75, 0.78))

	# 玄关的门（北墙 x=1.6）
	add_box(Vector3(1.6, 1.1, -6.02), Vector3(1.25, 2.2, 0.12), Color(0.3, 0.21, 0.14))
	add_box(Vector3(1.6, 1.1, -5.95), Vector3(1.0, 1.9, 0.04), Color(0.24, 0.17, 0.11))
	add_label(Vector3(1.6, 2.52, -5.9), "玄关", 46, Color(1.0, 0.9, 0.6), 0.010)

	if mode == "night":
		# 浴室镜（东墙边，贴镜钥的镜子）：深夜里泛着微光
		add_box(Vector3(4.78, 1.05, 3.55), Vector3(0.16, 2.0, 1.1), Color(0.26, 0.2, 0.14))
		_mirror_mat = StandardMaterial3D.new()
		_mirror_mat.albedo_color = Color(0.5, 0.72, 0.86)
		_mirror_mat.roughness = 0.2
		_mirror_mat.emission_enabled = true
		_mirror_mat.emission = Color(0.45, 0.78, 1.0)
		_mirror_mat.emission_energy_multiplier = 0.5
		var mg := MeshInstance3D.new()
		var mb := BoxMesh.new()
		mb.size = Vector3(0.05, 1.7, 0.84)
		mg.mesh = mb
		mg.material_override = _mirror_mat
		mg.position = Vector3(4.68, 1.05, 3.55)
		add_child(mg)
		add_omni(Vector3(4.1, 1.6, 3.3), Color(0.5, 0.78, 1.0), 0.7, 4.5)
		add_label(Vector3(4.2, 2.3, 3.4), "浴室镜", 34, Color(0.72, 0.88, 1.0), 0.009)
	else:
		# 父母 NPC（深夜不出现）
		add_npc("su_qing", "苏晴", "su_qing", Vector3(2.6, 0, -1.75), 0.0, 2.0, "对话")
		add_npc("lin_yue", "林岳", "lin_yue", Vector3(4.0, 0, 0.7), 0.0, 2.0, "对话")


func boost_mirror(v: float) -> void:
	_mirror_mat.emission_energy_multiplier = v


func _process(delta: float) -> void:
	_t += delta
	if _mirror_mat != null:
		_mirror_mat.emission_energy_multiplier = 0.5 + 0.15 * sin(_t * 1.6)
