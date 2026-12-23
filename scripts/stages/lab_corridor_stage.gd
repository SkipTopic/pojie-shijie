class_name LabCorridorStage
extends StageBase
## 序章 · 镜界研究所通道（黑山基地风）：沿 -Z 方向走到尽头的三号镜室

var _blink_mat: StandardMaterial3D
var _t := 0.0
var exit_z := -27.4


func _ready() -> void:
	if baked:
		bind_baked()
		return
	player_model = "res://assets/models/characters/xu_wen.glb"
	bgm = "bgm_rift.ogg"
	spawn_point = Vector3(0.0, 0.0, 0.0)
	walk_bounds = Rect2(-1.85, -28.6, 3.7, 29.2)

	add_env(Color(0.04, 0.05, 0.08), Color(0.55, 0.62, 0.78), 0.5, true, Color(0.06, 0.08, 0.13), 0.022)

	# 地面 / 天花板 / 墙
	add_plane(Vector3(0, 0, -11), Vector2(4.9, 40), Color(0.165, 0.18, 0.215))
	add_box(Vector3(-2.72, 1.65, -11), Vector3(1.05, 3.3, 40), Color(0.23, 0.255, 0.30))
	add_box(Vector3(2.72, 1.65, -11), Vector3(1.05, 3.3, 40), Color(0.23, 0.255, 0.30))
	# 墙裙与警示黄条
	add_box(Vector3(-2.22, 0.5, -11), Vector3(0.06, 1.0, 40), Color(0.15, 0.17, 0.21))
	add_box(Vector3(2.22, 0.5, -11), Vector3(0.06, 1.0, 40), Color(0.15, 0.17, 0.21))
	add_box(Vector3(-2.2, 1.06, -11), Vector3(0.06, 0.1, 40), Color(0.78, 0.62, 0.18))
	add_box(Vector3(2.2, 1.06, -11), Vector3(0.06, 0.1, 40), Color(0.78, 0.62, 0.18))
	# 管道
	add_box(Vector3(2.05, 2.72, -11), Vector3(0.14, 0.14, 40), Color(0.36, 0.39, 0.44))
	add_box(Vector3(-2.05, 2.78, -11), Vector3(0.12, 0.12, 40), Color(0.54, 0.23, 0.20))
	add_box(Vector3(-2.05, 2.56, -11), Vector3(0.10, 0.10, 40), Color(0.36, 0.39, 0.44))
	# 顶部灯带已移除：上帝俯视下会变成压在角色头顶的白色浮块；照明由下方点光源提供
	for z in [-1.0, -8.0, -15.0, -22.0, -27.5]:
		add_omni(Vector3(0, 2.7, z), Color(0.78, 0.86, 1.0), 0.95, 9.0)

	# 两侧门牌
	add_box(Vector3(2.18, 1.1, -4.2), Vector3(0.08, 2.2, 1.3), Color(0.30, 0.35, 0.41))
	add_label(Vector3(1.78, 1.55, -4.0), "更衣室", 36, Color(0.85, 0.92, 1.0), 0.010)
	add_box(Vector3(-2.18, 1.1, -8.2), Vector3(0.08, 2.2, 1.3), Color(0.30, 0.35, 0.41))
	add_label(Vector3(-1.78, 1.55, -8.0), "配电间", 36, Color(0.85, 0.92, 1.0), 0.010)
	add_box(Vector3(2.18, 1.1, -12.2), Vector3(0.08, 2.2, 1.3), Color(0.30, 0.35, 0.41))
	add_label(Vector3(1.78, 1.55, -12.0), "监控室", 36, Color(0.85, 0.92, 1.0), 0.010)
	add_box(Vector3(-2.18, 1.1, -16.2), Vector3(0.08, 2.2, 1.3), Color(0.30, 0.35, 0.41))
	add_label(Vector3(-1.78, 1.55, -16.0), "资料室", 36, Color(0.85, 0.92, 1.0), 0.010)
	add_box(Vector3(2.18, 1.1, -21.0), Vector3(0.08, 2.2, 1.3), Color(0.30, 0.35, 0.41))
	add_label(Vector3(1.78, 1.55, -20.8), "样本库", 36, Color(0.85, 0.92, 1.0), 0.010)

	# 木箱等障碍
	add_solid_box(Vector3(1.62, 0.45, -2.4), Vector3(0.8, 0.9, 0.8), Color(0.44, 0.37, 0.25))
	add_solid_box(Vector3(-1.62, 0.35, -11.2), Vector3(0.7, 0.7, 0.7), Color(0.40, 0.34, 0.24))
	add_solid_box(Vector3(-1.66, 0.5, -19.2), Vector3(0.6, 1.0, 0.6), Color(0.32, 0.37, 0.46))
	add_solid_box(Vector3(1.66, 0.3, -24.6), Vector3(0.7, 0.6, 0.7), Color(0.42, 0.36, 0.26))

	# 起点后墙已移除：会挡在俯视镜头与角色之间（地面/墙体已向镜头后方延伸至 z=+9）
	# 尽头墙 + 三号镜室大门
	add_box(Vector3(0, 1.65, -31.0), Vector3(4.9, 3.3, 0.3), Color(0.19, 0.21, 0.25))
	add_box(Vector3(0, 1.25, -30.7), Vector3(2.3, 2.5, 0.16), Color(0.29, 0.35, 0.42))
	add_box(Vector3(0, 2.62, -30.6), Vector3(2.9, 0.2, 0.24), Color(0.78, 0.62, 0.18))
	add_box(Vector3(-1.42, 1.25, -30.6), Vector3(0.22, 2.5, 0.24), Color(0.78, 0.62, 0.18))
	add_box(Vector3(1.42, 1.25, -30.6), Vector3(0.22, 2.5, 0.24), Color(0.78, 0.62, 0.18))
	add_label(Vector3(0, 3.08, -30.4), "三号镜室", 72, Color(1.0, 0.88, 0.5), 0.013)

	# 红色警示灯（闪烁）
	_blink_mat = StandardMaterial3D.new()
	_blink_mat.albedo_color = Color(0.9, 0.15, 0.12)
	_blink_mat.emission_enabled = true
	_blink_mat.emission = Color(1.0, 0.15, 0.1)
	_blink_mat.emission_energy_multiplier = 1.6
	var lamp_z := [-6.0, -17.0, -26.5]
	for li in lamp_z.size():
		var lamp := MeshInstance3D.new()
		lamp.name = "BlinkLamp_%d" % li
		var bm := BoxMesh.new()
		bm.size = Vector3(0.28, 0.16, 0.12)
		lamp.mesh = bm
		lamp.material_override = _blink_mat
		lamp.position = Vector3(0, 2.95, lamp_z[li])
		add_child(lamp)

	if not bake_skip_runtime:
		_setup_runtime()


## 运行期对象：通道里的 NPC 与游走研究员（烘焙场景加载后由 bind_baked 调用）
func _setup_runtime() -> void:
	if not npcs.is_empty() or not wanderers.is_empty():
		return
	add_npc("fang_lan", "方岚", "fang_lan", Vector3(-1.05, 0, -8.6), 0.0, 2.1, "对话")
	add_npc("gao_yuan", "高远", "gao_yuan", Vector3(1.1, 0, -14.4), 0.0, 2.1, "对话")
	add_npc("zhong_huaiyuan", "钟怀远", "zhong_huaiyuan", Vector3(0.35, 0, -22.6), 180.0, 2.1, "对话")
	# 背景群演：两名在通道里来回走动的科学家（纯摆设，不可对话，有碰撞体积）
	add_wanderer("researcher_a", "researcher_a", Vector3(-0.8, 0, -6.4), Rect2(-1.55, -27.2, 3.1, 25.4), 0.85)
	add_wanderer("researcher_b", "researcher_b", Vector3(0.9, 0, -16.5), Rect2(-1.55, -27.2, 3.1, 25.4), 0.72)


## 烘焙场景加载后：重新绑定警示灯材质与 NPC
func bind_baked() -> void:
	super.bind_baked()
	_blink_mat = null
	var l0 := get_node_or_null("BlinkLamp_0") as MeshInstance3D
	if l0 != null:
		_blink_mat = l0.material_override as StandardMaterial3D
	_setup_runtime()


func _process(delta: float) -> void:
	_t += delta
	if _blink_mat != null:
		_blink_mat.emission_energy_multiplier = 0.6 + 1.8 * absf(sin(_t * 2.6))
