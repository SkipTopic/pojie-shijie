class_name SchoolStage
extends StageBase
## 第一天 · 临江二中：教学楼前，和夏栀 / 顾清岚 / 陈立打招呼，然后进教学楼

var door_pos := Vector3(0.0, 0.0, -5.2)


func _ready() -> void:
	player_model = "res://assets/models/characters/lin_zhou.glb"
	bgm = "bgm_town.mp3"
	spawn_point = Vector3(0.0, 0.0, 4.8)
	walk_bounds = Rect2(-8.4, -4.9, 16.8, 9.4)
	# 更平缓的机位：让教学楼立面与“临江二中”招牌入画（俯角约 16°）
	cam_offset = Vector3(0.0, 4.2, 11.2)

	add_env(Color(0.52, 0.70, 0.9), Color(0.88, 0.92, 1.0), 0.7)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -32.0, 0.0)
	sun.light_energy = 1.0
	sun.light_color = Color(1.0, 0.96, 0.88)
	add_child(sun)

	# 草地与步道
	add_plane(Vector3(0, 0, 0), Vector2(34, 26), Color(0.42, 0.56, 0.36))
	add_plane(Vector3(0, 0.01, 0.6), Vector2(11.5, 8.6), Color(0.56, 0.57, 0.6))
	add_box(Vector3(0, 0.03, -3.4), Vector3(4.6, 0.06, 3.0), Color(0.62, 0.62, 0.64))

	# 教学楼立面
	add_box(Vector3(0, 3.0, -7.2), Vector3(24, 6.0, 0.6), Color(0.76, 0.69, 0.56))
	add_box(Vector3(0, 0.45, -7.15), Vector3(24, 0.9, 0.64), Color(0.5, 0.44, 0.36))
	add_box(Vector3(0, 6.2, -7.05), Vector3(24, 0.35, 1.0), Color(0.42, 0.36, 0.3))
	for wx in [-9.2, -6.0, -2.9, 2.9, 6.0, 9.2]:
		for wy in [2.1, 4.35]:
			add_box(Vector3(wx, wy, -6.86), Vector3(1.7, 1.25, 0.08), Color(0.4, 0.55, 0.68), 0.3)
	# 大门 + 门廊
	add_box(Vector3(0, 1.45, -6.84), Vector3(2.3, 2.9, 0.14), Color(0.3, 0.22, 0.15))
	add_box(Vector3(0, 1.75, -6.76), Vector3(1.5, 1.1, 0.05), Color(0.5, 0.68, 0.8), 0.45)
	add_box(Vector3(0, 3.35, -5.5), Vector3(6.2, 0.28, 2.6), Color(0.5, 0.3, 0.24))
	for px in [-2.9, 2.9]:
		add_solid_box(Vector3(px, 1.65, -4.35), Vector3(0.32, 3.3, 0.32), Color(0.8, 0.75, 0.66))
	add_label(Vector3(0, 5.25, -6.8), "临江二中", 96, Color(1.0, 0.95, 0.78), 0.014)
	add_label(Vector3(0, 4.1, -6.8), "教 学 楼", 54, Color(0.95, 0.92, 0.82), 0.011)

	# 树
	for t in [Vector3(-8.2, 0, -2.2), Vector3(8.0, 0, -1.6), Vector3(-6.6, 0, 3.4), Vector3(7.2, 0, 3.6)]:
		add_solid_box(Vector3(t.x, 0.85, t.z), Vector3(0.34, 1.7, 0.34), Color(0.34, 0.24, 0.15))
		add_box(Vector3(t.x, 2.55, t.z), Vector3(2.1, 1.9, 2.1), Color(0.22, 0.44, 0.26))
		add_box(Vector3(t.x + 0.5, 2.05, t.z + 0.4), Vector3(1.2, 1.0, 1.2), Color(0.26, 0.5, 0.3))

	# 旗杆 + 长椅 + 花坛
	add_solid_box(Vector3(-4.6, 2.5, 2.2), Vector3(0.1, 5.0, 0.1), Color(0.62, 0.64, 0.66))
	add_box(Vector3(-3.95, 4.45, 2.2), Vector3(1.2, 0.7, 0.04), Color(0.78, 0.2, 0.2))
	add_solid_box(Vector3(5.2, 0.25, 2.7), Vector3(1.9, 0.5, 0.5), Color(0.42, 0.3, 0.18))
	for fx in [-5.6, 5.8]:
		add_solid_box(Vector3(fx, 0.16, -3.9), Vector3(2.4, 0.32, 0.8), Color(0.3, 0.42, 0.24))
		add_box(Vector3(fx - 0.5, 0.38, -3.9), Vector3(0.22, 0.14, 0.22), Color(0.9, 0.55, 0.62))
		add_box(Vector3(fx + 0.4, 0.38, -3.9), Vector3(0.22, 0.14, 0.22), Color(0.95, 0.85, 0.35))

	# NPC：夏栀 / 顾清岚 / 陈立
	add_npc("xia_zhi", "夏栀", "xia_zhi", Vector3(-2.4, 0, 0.9), 0.0, 2.2, "对话")
	add_npc("gu_qinglan", "顾清岚", "gu_qinglan", Vector3(3.1, 0, -2.4), 0.0, 2.2, "对话")
	add_npc("chen_li", "陈立", "chen_li", Vector3(0.2, 0, -3.9), 0.0, 2.2, "对话")
