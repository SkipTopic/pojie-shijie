class_name SchoolStage
extends StageBase
## 第一天 · 临江二中（上帝俯视微缩沙盘）：校门墙 + 广场 + 三名同学；和夏栀 / 顾清岚 / 陈立打招呼后进校门
## 布局按上帝俯视（俯角约 61.5°）收紧：出生点即可看到校门墙与「临江二中」招牌

var door_pos := Vector3(0.0, 0.0, -1.55)
var npc_filter: Array = []   # 非空时只放指定 id 的 NPC（第二/三天按剧情需要）


func _ready() -> void:
	player_model = "res://assets/models/characters/lin_zhou.glb"
	bgm = "bgm_town.mp3"
	spawn_point = Vector3(0.0, 0.0, 2.6)
	walk_bounds = Rect2(-7.5, -1.2, 15.0, 5.2)

	add_env(Color(0.52, 0.70, 0.9), Color(0.88, 0.92, 1.0), 0.7)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -32.0, 0.0)
	sun.light_energy = 1.0
	sun.light_color = Color(1.0, 0.96, 0.88)
	add_child(sun)

	# 草地与广场
	add_plane(Vector3(0, 0, 0), Vector2(36, 30), Color(0.42, 0.56, 0.36))
	add_plane(Vector3(0, 0.01, 0.6), Vector2(12.4, 5.6), Color(0.56, 0.57, 0.6))

	# 校门墙（z=-1.9）：墙身 + 墙裙 + 压顶
	add_box(Vector3(0, 1.35, -1.9), Vector3(13.0, 2.7, 0.45), Color(0.76, 0.69, 0.56))
	add_box(Vector3(0, 0.3, -1.88), Vector3(13.0, 0.6, 0.5), Color(0.5, 0.44, 0.36))
	add_box(Vector3(0, 2.79, -1.9), Vector3(13.5, 0.18, 0.75), Color(0.42, 0.36, 0.3))
	# 校门 + 门柱
	add_box(Vector3(0, 1.05, -1.66), Vector3(2.3, 2.1, 0.1), Color(0.3, 0.22, 0.15))
	add_box(Vector3(0, 1.25, -1.6), Vector3(1.5, 1.1, 0.05), Color(0.5, 0.68, 0.8), 0.45)
	for px in [-1.5, 1.5]:
		add_solid_box(Vector3(px, 1.35, -1.62), Vector3(0.34, 2.7, 0.34), Color(0.8, 0.75, 0.66))
	add_box(Vector3(0, 0.05, -1.0), Vector3(3.4, 0.1, 1.0), Color(0.62, 0.62, 0.64))
	# 招牌（贴在墙面上方）
	add_label(Vector3(0, 2.32, -1.55), "临江二中", 52, Color(1.0, 0.95, 0.78), 0.010)

	# 门后的教学楼（走近校门时入画）
	add_box(Vector3(0, 2.6, -4.6), Vector3(17.0, 5.2, 1.0), Color(0.72, 0.65, 0.53))
	add_box(Vector3(0, 5.3, -4.6), Vector3(17.6, 0.3, 1.4), Color(0.42, 0.36, 0.3))
	for wx in [-6.4, -4.0, -1.6, 1.6, 4.0, 6.4]:
		for wy in [2.2, 3.9]:
			add_box(Vector3(wx, wy, -4.06), Vector3(1.5, 1.0, 0.08), Color(0.4, 0.55, 0.68), 0.25)

	# 树（广场两侧）
	for t in [Vector3(-6.4, 0, 1.6), Vector3(6.2, 0, 1.4), Vector3(-5.9, 0, -0.8), Vector3(5.8, 0, -0.8)]:
		add_solid_box(Vector3(t.x, 0.7, t.z), Vector3(0.32, 1.4, 0.32), Color(0.34, 0.24, 0.15))
		add_box(Vector3(t.x, 1.95, t.z), Vector3(1.9, 1.5, 1.9), Color(0.22, 0.44, 0.26))
		add_box(Vector3(t.x + 0.45, 1.65, t.z + 0.35), Vector3(1.1, 0.9, 1.1), Color(0.26, 0.5, 0.3))

	# 旗杆 + 长椅 + 花坛
	add_solid_box(Vector3(-4.2, 1.5, 1.2), Vector3(0.09, 3.0, 0.09), Color(0.62, 0.64, 0.66))
	add_box(Vector3(-3.62, 2.55, 1.2), Vector3(1.15, 0.62, 0.04), Color(0.78, 0.2, 0.2))
	add_solid_box(Vector3(4.6, 0.22, 1.5), Vector3(1.7, 0.44, 0.5), Color(0.42, 0.3, 0.18))
	for fx in [-4.6, 4.6]:
		add_solid_box(Vector3(fx, 0.14, -1.1), Vector3(2.0, 0.28, 0.6), Color(0.3, 0.42, 0.24))
		add_box(Vector3(fx - 0.45, 0.34, -1.1), Vector3(0.2, 0.14, 0.2), Color(0.9, 0.55, 0.62))
		add_box(Vector3(fx + 0.4, 0.34, -1.1), Vector3(0.2, 0.14, 0.2), Color(0.95, 0.85, 0.35))

	# NPC：夏栀 / 顾清岚 / 陈立（npc_filter 非空时只放指定角色）
	if npc_filter.is_empty() or npc_filter.has("xia_zhi"):
		add_npc("xia_zhi", "夏栀", "xia_zhi", Vector3(-2.6, 0, 0.9), 0.0, 2.2, "对话")
	if npc_filter.is_empty() or npc_filter.has("gu_qinglan"):
		add_npc("gu_qinglan", "顾清岚", "gu_qinglan", Vector3(2.8, 0, -0.3), 0.0, 2.2, "对话")
	if npc_filter.is_empty() or npc_filter.has("chen_li"):
		add_npc("chen_li", "陈立", "chen_li", Vector3(0.25, 0, -0.85), 0.0, 2.2, "对话")
