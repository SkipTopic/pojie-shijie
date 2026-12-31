class_name MirrorHallStage
extends StageBase
## 第一章 · 镜中大厅（镜界研究所 · 主城 / 出发点）
## 宽阔大厅：成排电脑与显示器、满墙数据屏、主控台、服务器机柜、发光地板；
## 钟怀远（博士）在主控台前，顾清岚 / 夏栀在大厅中央，研究员在电脑前值守。
## 大厅是进入镜界后的落脚点（主城）：从这里可以去往周围各个区域（第二章开放）。

const DOCTOR_POS := Vector3(0.0, 0.0, -3.4)
const DOCTOR_TALK_DIST := 2.1
const SAVE_POS := Vector3(3.6, 0.0, 3.0)        # 存档终端（镜中大厅）
const SAVE_DIST := 1.5
const SHOP_POS := Vector3(4.2, 0.0, 0.9)        # 商店终端（右侧电脑桌旁）
const SHOP_DIST := 1.5
const PARTY_POS := Vector3(-3.6, 0.0, 2.4)      # 队伍编成终端（大厅西南侧）
const PARTY_DIST := 1.6
const EXIT_POS := Vector3(0.0, 0.0, 4.9)        # 入口镜门（回家）
const TOWER_POS := Vector3(-5.35, 0.0, -4.25)   # 镜界阶梯（大厅左侧 → 镜界第 1 层）
const TOWER_DIST := 1.35
const TELEPORT_POS := Vector3(6.7, 0.0, -3.7)   # 镜界传送装置（大厅最右侧 → 从已到达的最高层重新开始爬）
const TELEPORT_DIST := 1.35
const BOARD_POS := Vector3(-4.6, 0.0, -0.8)     # 委托布告板（v2.4：大厅西侧，周任务面板入口）
const BOARD_DIST := 1.5

var teleport_floor := 1                         # 传送装置可直达的最高已到达层（main 进入大厅前设置）
var teleport_enabled := true                    # 功能是否开放（仅展示爬塔入口的大厅状态才显示装置）
var _t := 0.0
var _screen_mat: StandardMaterial3D = null
var _teleport_mat: StandardMaterial3D = null
var _lights_nodes: Array = []


func _ready() -> void:
	if baked:
		bind_baked()
		return
	player_model = "res://assets/models/characters/lin_zhou.glb"
	bgm = "bgm_town.mp3"
	spawn_point = Vector3(0.0, 0.0, 3.4)
	walk_bounds = Rect2(-8.0, -5.0, 16.0, 9.4)

	add_env(Color(0.03, 0.035, 0.07), Color(0.62, 0.7, 0.95), 0.62)

	# 固定区域机位：整座大厅一屏可见
	cam_offset = Vector3(0.0, 16.8, 9.0)
	cam_look_offset = Vector3(0.0, 0.8, -0.5)
	var anchor := Node3D.new()
	anchor.name = "CamAnchor"
	anchor.position = Vector3(0.0, 0.0, 0.3)
	add_child(anchor)
	cam_anchor = anchor

	# 底座 + 地板
	add_box(Vector3(0, -0.09, 0.0), Vector3(19.0, 0.16, 13.0), Color(0.06, 0.07, 0.1))
	add_plane(Vector3(0, 0, 0.0), Vector2(18.0, 12.0), Color(0.1, 0.12, 0.19))
	# 地板发光导引条（入口 → 中央平台 → 主控台）
	add_box(Vector3(0, 0.012, 2.6), Vector3(0.14, 0.02, 2.6), Color(0.4, 0.78, 1.0), 1.4)
	add_box(Vector3(0, 0.012, -2.9), Vector3(0.14, 0.02, 1.6), Color(0.4, 0.78, 1.0), 1.4)
	# 中央平台（圆形）+ 发光边环
	var ring := MeshInstance3D.new()
	var rcm := CylinderMesh.new()
	rcm.top_radius = 3.3
	rcm.bottom_radius = 3.3
	rcm.height = 0.03
	ring.mesh = rcm
	ring.material_override = make_mat(Color(0.36, 0.74, 1.0), 1.5)
	ring.position = Vector3(0, 0.015, -0.4)
	add_child(ring)
	var plat := MeshInstance3D.new()
	var pcm := CylinderMesh.new()
	pcm.top_radius = 3.1
	pcm.bottom_radius = 3.1
	pcm.height = 0.08
	plat.mesh = pcm
	plat.material_override = make_mat(Color(0.16, 0.2, 0.32))
	plat.position = Vector3(0, 0.04, -0.4)
	add_child(plat)

	_build_walls_and_screens()
	_build_consoles()
	_build_tower_gate()
	_build_lights()
	if not bake_skip_runtime:
		_setup_runtime()


func _build_walls_and_screens() -> void:
	# 北墙（大屏墙）
	add_solid_box(Vector3(0, 2.6, -6.0), Vector3(18.24, 5.2, 0.24), Color(0.14, 0.16, 0.24))
	add_box(Vector3(0, 5.22, -6.0), Vector3(18.4, 0.1, 0.36), Color(0.3, 0.34, 0.44))
	# 东/西墙
	add_solid_box(Vector3(-9.06, 1.6, 0.0), Vector3(0.24, 3.2, 12.2), Color(0.13, 0.15, 0.22))
	add_box(Vector3(-9.06, 3.24, 0.0), Vector3(0.34, 0.1, 12.3), Color(0.3, 0.34, 0.44))
	add_solid_box(Vector3(9.06, 1.6, 0.0), Vector3(0.24, 3.2, 12.2), Color(0.13, 0.15, 0.22))
	add_box(Vector3(9.06, 3.24, 0.0), Vector3(0.34, 0.1, 12.3), Color(0.3, 0.34, 0.44))
	# 南墙：矮剖切 + 入口门洞
	add_solid_box(Vector3(-4.8, 0.55, 6.0), Vector3(8.7, 1.1, 0.16), Color(0.16, 0.18, 0.26))
	add_box(Vector3(-4.8, 1.12, 6.0), Vector3(8.8, 0.06, 0.24), Color(0.3, 0.34, 0.42))
	add_solid_box(Vector3(4.8, 0.55, 6.0), Vector3(8.7, 1.1, 0.16), Color(0.16, 0.18, 0.26))
	add_box(Vector3(4.8, 1.12, 6.0), Vector3(8.8, 0.06, 0.24), Color(0.3, 0.34, 0.42))
	add_box(Vector3(0, 1.5, 6.0), Vector3(1.0, 3.0, 0.24), Color(0.1, 0.12, 0.2))
	add_label(Vector3(0.0, 2.4, 5.84), "入 口", 28, Color(0.72, 0.86, 1.0), 0.008, false)

	# 大屏（发光）
	_screen_mat = StandardMaterial3D.new()
	_screen_mat.albedo_color = Color(0.12, 0.22, 0.42)
	_screen_mat.emission_enabled = true
	_screen_mat.emission = Color(0.18, 0.36, 0.66)
	_screen_mat.emission_energy_multiplier = 0.9
	# 中央主屏 4.4×2.3
	var s0 := MeshInstance3D.new()
	s0.name = "MainScreen"
	var b0 := BoxMesh.new()
	b0.size = Vector3(4.4, 2.3, 0.08)
	s0.mesh = b0
	s0.material_override = _screen_mat
	s0.position = Vector3(0.0, 3.0, -5.84)
	add_child(s0)
	add_box(Vector3(0, 4.2, -5.82), Vector3(4.6, 0.08, 0.12), Color(0.28, 0.32, 0.42))
	add_box(Vector3(0, 1.8, -5.82), Vector3(4.6, 0.08, 0.12), Color(0.28, 0.32, 0.42))
	add_label(Vector3(0.0, 3.35, -5.78), "镜 界 研 究 所", 64, Color(0.82, 0.94, 1.0), 0.0095, false)
	add_label(Vector3(0.0, 2.62, -5.78), "镜界观测系统 · 运行中", 30, Color(0.62, 0.86, 1.0), 0.0078, false)
	add_label(Vector3(0.0, 2.22, -5.78), "外界 1 小时 ＝ 镜界 8 小时", 26, Color(0.9, 0.86, 0.6), 0.0072, false)
	# 左屏 2.2×1.7：观测数据（收窄并靠左，给「镜界阶梯」让出北墙左侧位置）
	var s1 := add_box(Vector3(-7.75, 3.0, -5.84), Vector3(2.2, 1.7, 0.08), Color(0.1, 0.2, 0.34), 0.75)
	s1.name = "ScreenLeft"
	add_label(Vector3(-7.75, 3.45, -5.78), "镜界观测", 30, Color(0.66, 0.88, 1.0), 0.0072, false)
	add_label(Vector3(-7.75, 2.96, -5.78), "裂隙波动 ▁▃▅▂", 20, Color(0.5, 0.86, 0.74), 0.0062, false)
	add_label(Vector3(-7.75, 2.58, -5.78), "镜屑活动 · 外围", 20, Color(0.9, 0.8, 0.5), 0.0062, false)
	# 右屏 2.8×1.7：区域出击（待开放）
	add_box(Vector3(4.9, 3.0, -5.84), Vector3(2.8, 1.7, 0.08), Color(0.1, 0.18, 0.32), 0.75)
	add_label(Vector3(4.9, 3.45, -5.78), "区域出击", 34, Color(0.66, 0.88, 1.0), 0.008, false)
	add_label(Vector3(4.9, 2.92, -5.78), "外围区域 · 待开放", 24, Color(0.95, 0.78, 0.5), 0.007, false)
	add_label(Vector3(4.9, 2.52, -5.78), "（第二章开放）", 22, Color(0.8, 0.84, 0.92), 0.0068, false)

	# 主控台（博士面前的长桌 + 显示器）
	add_solid_box(Vector3(0.0, 0.42, -4.55), Vector3(3.4, 0.84, 0.8), Color(0.18, 0.2, 0.28))
	add_box(Vector3(0.0, 0.86, -4.55), Vector3(3.5, 0.06, 0.9), Color(0.28, 0.32, 0.42))
	for i in 3:
		add_box(Vector3(-0.95 + i * 0.95, 1.15, -4.68), Vector3(0.8, 0.46, 0.05), Color(0.14, 0.28, 0.52), 0.9)
		add_box(Vector3(-0.95 + i * 0.95, 0.94, -4.68), Vector3(0.5, 0.06, 0.1), Color(0.1, 0.11, 0.14))
	add_label(Vector3(0.0, 1.52, -4.7), "主控台", 24, Color(0.72, 0.86, 1.0), 0.007, true)


func _build_consoles() -> void:
	# 左右两排电脑桌（每排 3 台显示器 + 椅子 + 键盘）
	for side in [-1.0, 1.0]:
		var cx: float = 5.5 * side
		add_solid_box(Vector3(cx, 0.4, 0.75), Vector3(3.2, 0.8, 0.85), Color(0.2, 0.22, 0.3))
		add_box(Vector3(cx, 0.83, 0.75), Vector3(3.3, 0.06, 0.95), Color(0.3, 0.34, 0.44))
		for i in 3:
			var mx: float = cx - 1.0 + i * 1.0
			add_box(Vector3(mx, 1.14, 0.52), Vector3(0.76, 0.46, 0.05), Color(0.16, 0.32, 0.6), 0.95)
			add_box(Vector3(mx, 0.92, 0.52), Vector3(0.12, 0.14, 0.1), Color(0.1, 0.11, 0.15))
			add_box(Vector3(mx, 0.88, 0.86), Vector3(0.46, 0.03, 0.16), Color(0.14, 0.15, 0.19))
			# 椅子（在桌子南侧，面向北）
			add_box(Vector3(mx, 0.44, 1.55), Vector3(0.44, 0.05, 0.44), Color(0.16, 0.18, 0.24))
			add_box(Vector3(mx, 0.72, 1.76), Vector3(0.44, 0.42, 0.05), Color(0.16, 0.18, 0.24))
			add_box(Vector3(mx, 0.22, 1.55), Vector3(0.06, 0.42, 0.06), Color(0.1, 0.11, 0.14))
	# 两侧服务器机柜（带闪烁指示灯）
	for side in [-1.0, 1.0]:
		for j in 4:
			var rz: float = -3.6 + j * 2.2
			add_solid_box(Vector3(8.5 * side, 1.15, rz), Vector3(0.7, 2.3, 1.2), Color(0.1, 0.12, 0.17))
			for k in 4:
				var lc := Color(0.35, 0.95, 0.7) if (j + k) % 2 == 0 else Color(0.95, 0.72, 0.3)
				add_box(Vector3((8.5 - 0.37) * side, 0.55 + k * 0.45, rz - 0.3), Vector3(0.03, 0.06, 0.12), lc, 1.6)
				add_box(Vector3((8.5 - 0.37) * side, 0.55 + k * 0.45, rz + 0.3), Vector3(0.03, 0.06, 0.12), lc, 1.2)
	# 入口两侧的发光立柱
	for side in [-1.0, 1.0]:
		add_box(Vector3(1.9 * side, 1.3, 5.1), Vector3(0.34, 2.6, 0.34), Color(0.16, 0.2, 0.3))
		add_box(Vector3(1.9 * side, 2.62, 5.1), Vector3(0.4, 0.08, 0.4), Color(0.42, 0.8, 1.0), 1.5)


func _build_npcs() -> void:
	add_npc("zhong_huaiyuan", "钟怀远", "zhong_huaiyuan", DOCTOR_POS, 180.0, 2.4, "")
	add_npc("gu_qinglan", "顾清岚", "gu_qinglan", Vector3(-2.3, 0.0, -0.4), 145.0, 2.2, "")
	add_npc("xia_zhi", "夏栀", "xia_zhi", Vector3(2.3, 0.0, -0.4), 215.0, 2.2, "")
	add_decor_npc("res_a", "researcher_a", Vector3(-7.4, 0.0, -0.6), 90.0, false)
	add_decor_npc("res_b", "researcher_b", Vector3(7.4, 0.0, 0.4), 270.0, false)


## 镜界阶梯：大厅西北角的镜门 + 台阶（从家里镜子进来后，先在大厅落脚，再从这里爬塔）
func _build_tower_gate() -> void:
	var gx := TOWER_POS.x
	# 三级台阶（不写障碍，玩家可以踩上去触发）
	for s in 3:
		add_box(Vector3(gx, 0.05 + s * 0.07, -4.62 - s * 0.24), Vector3(2.1, 0.1 + s * 0.14, 0.26), Color(0.2, 0.24, 0.36))
		add_box(Vector3(gx, 0.11 + s * 0.14, -4.5 - s * 0.24), Vector3(2.16, 0.03, 0.05), Color(0.46, 0.82, 1.0), 1.3)
	# 镜门框（立柱 + 横梁 + 发光边）
	for side in [-1.0, 1.0]:
		add_box(Vector3(gx + 1.05 * side, 1.45, -5.36), Vector3(0.24, 2.9, 0.24), Color(0.16, 0.2, 0.32))
		add_box(Vector3(gx + 1.05 * side, 1.45, -5.22), Vector3(0.06, 2.6, 0.06), Color(0.46, 0.82, 1.0), 1.6)
	add_box(Vector3(gx, 2.92, -5.36), Vector3(2.5, 0.22, 0.28), Color(0.16, 0.2, 0.32))
	add_box(Vector3(gx, 2.8, -5.22), Vector3(2.1, 0.06, 0.06), Color(0.46, 0.82, 1.0), 1.6)
	# 镜面（发光渐变感：深蓝底 + 内层亮面）
	add_box(Vector3(gx, 1.4, -5.34), Vector3(1.86, 2.6, 0.08), Color(0.08, 0.14, 0.28), 0.35)
	add_box(Vector3(gx, 1.35, -5.28), Vector3(1.5, 2.2, 0.04), Color(0.22, 0.42, 0.78), 1.05)
	add_box(Vector3(gx, 1.2, -5.24), Vector3(0.72, 1.5, 0.03), Color(0.5, 0.8, 1.0), 1.35)
	# 阶梯名牌
	add_label(Vector3(gx, 3.32, -5.2), "镜 界 阶 梯", 44, Color(0.82, 0.94, 1.0), 0.009, false)
	add_label(Vector3(gx, 3.02, -5.18), "通往镜界第 1 层", 24, Color(0.62, 0.86, 1.0), 0.0072, false)
	# 地面导引灯带（中央 → 阶梯）
	add_box(Vector3(gx + 1.4, 0.014, -2.6), Vector3(0.1, 0.02, 3.2), Color(0.4, 0.78, 1.0), 1.2)
	add_box(Vector3(gx + 0.6, 0.014, -4.18), Vector3(1.7, 0.02, 0.1), Color(0.4, 0.78, 1.0), 1.2)


func _build_lights() -> void:
	_lights_nodes.append(add_omni(Vector3(0.0, 4.2, 1.0), Color(0.8, 0.88, 1.0), 1.35, 20.0))
	_lights_nodes.append(add_omni(Vector3(0.0, 2.8, -4.2), Color(0.52, 0.72, 1.0), 1.05, 11.0))
	_lights_nodes.append(add_omni(Vector3(-5.5, 2.8, 0.6), Color(0.54, 0.76, 1.0), 0.85, 10.0))
	_lights_nodes.append(add_omni(Vector3(5.5, 2.8, 0.6), Color(0.54, 0.76, 1.0), 0.85, 10.0))
	_lights_nodes.append(add_omni(Vector3(0.0, 2.6, 4.4), Color(0.6, 0.76, 1.0), 0.75, 8.0))
	_lights_nodes.append(add_omni(Vector3(TOWER_POS.x, 2.4, -4.4), Color(0.5, 0.8, 1.0), 0.95, 8.0))


func _process(delta: float) -> void:
	_t += delta
	if _screen_mat != null:
		_screen_mat.emission_energy_multiplier = 0.88 + 0.08 * sin(_t * 2.2)
	if _teleport_mat != null:
		_teleport_mat.emission_energy_multiplier = 1.25 + 0.3 * sin(_t * 3.1)


## 运行期对象：博士 / 顾清岚 / 夏栀 / 研究员群演（NPC 不烘焙进场景，运行时按当前代码生成）
func _setup_runtime() -> void:
	if not npcs.is_empty() or not decor_npcs.is_empty():
		return
	_build_npcs()
	_build_save_terminal()
	_build_shop_terminal()
	_build_party_terminal()
	_build_teleport_device()
	_build_board()


## 运行期：委托布告板（v2.4 周任务：大厅西侧看板，交互由 main _near_action_key "board_hall" 接管）
func _build_board() -> void:
	_build_terminal("CommissionBoard", BOARD_POS, "ui.board.title", Color(1.0, 0.72, 0.55))


## 运行期：存档终端（发光立柱 + 标签）
func _build_save_terminal() -> void:
	_build_terminal("SaveTerminal", SAVE_POS, "save.title", Color(0.42, 0.86, 1.0))


## 运行期：商店终端（右侧电脑桌旁；标签浮在桌子上方避免与桌椅穿插）
func _build_shop_terminal() -> void:
	_build_terminal("ShopTerminal", Vector3(3.85, 0.0, 1.45), "shop.title", Color(1.0, 0.82, 0.45))


## 运行期：队伍编成终端（大厅西南侧：选择最多 2 名上阵队友）
func _build_party_terminal() -> void:
	_build_terminal("PartyTerminal", PARTY_POS, "ui.party.title", Color(0.72, 0.9, 1.0))


func _build_terminal(node_name: String, pos: Vector3, label_key: String, glow: Color) -> void:
	if get_node_or_null(node_name) != null:
		return
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	add_child(root)
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.5, 0.95, 0.4)
	base.mesh = bm
	base.material_override = make_mat(Color(0.16, 0.2, 0.3))
	base.position = Vector3(0.0, 0.48, 0.0)
	root.add_child(base)
	var screen := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.4, 0.28, 0.05)
	screen.mesh = sm
	screen.material_override = make_mat(glow, 1.4)
	screen.position = Vector3(0.0, 0.95, 0.0)
	root.add_child(screen)
	var lb := Label3D.new()
	lb.text = Loc.t(label_key)
	lb.font = font()
	lb.font_size = 40
	lb.pixel_size = 0.008
	lb.modulate = Color(0.8, 0.94, 1.0)
	lb.outline_size = 14
	lb.outline_modulate = Color(0, 0, 0, 0.9)
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.position = Vector3(0.0, 1.65, 0.0)
	root.add_child(lb)


## 运行期：镜界传送装置（大厅最右侧，圆形发光平台 + 四根立柱 + 名牌）
## 左侧镜界阶梯固定从第 1 层开始；传送装置可在 1..已到达最高层（teleport_floor）之间选择楼层
func set_teleport_visible(on: bool) -> void:
	teleport_enabled = on
	var n := get_node_or_null("TeleportDevice") as Node3D
	if n != null:
		n.visible = on
	for ch in get_children():
		if ch is Node3D and ch.has_meta("teleport_part"):
			(ch as Node3D).visible = on


func _build_teleport_device() -> void:
	if get_node_or_null("TeleportDevice") != null:
		return
	var root := Node3D.new()
	root.name = "TeleportDevice"
	root.position = TELEPORT_POS
	root.visible = teleport_enabled
	add_child(root)
	# 底座
	var pad := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.94
	cm.bottom_radius = 1.0
	cm.height = 0.08
	cm.radial_segments = 24
	pad.mesh = cm
	pad.material_override = make_mat(Color(0.13, 0.17, 0.29))
	pad.position = Vector3(0.0, 0.04, 0.0)
	root.add_child(pad)
	# 发光环（外圈亮 + 内圈深）
	_teleport_mat = make_mat(Color(0.38, 0.78, 1.0), 1.3)
	var ring := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.8
	rm.bottom_radius = 0.8
	rm.height = 0.025
	rm.radial_segments = 24
	ring.mesh = rm
	ring.material_override = _teleport_mat
	ring.position = Vector3(0.0, 0.092, 0.0)
	root.add_child(ring)
	var inner := MeshInstance3D.new()
	var im := CylinderMesh.new()
	im.top_radius = 0.62
	im.bottom_radius = 0.62
	im.height = 0.03
	im.radial_segments = 24
	inner.mesh = im
	inner.material_override = make_mat(Color(0.08, 0.13, 0.26), 0.5)
	inner.position = Vector3(0.0, 0.108, 0.0)
	root.add_child(inner)
	# 四根发光立柱
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var post := add_box(Vector3(TELEPORT_POS.x + sx * 0.84, 0.78, TELEPORT_POS.z + sz * 0.84), Vector3(0.12, 1.56, 0.12), Color(0.16, 0.2, 0.32))
			post.set_meta("teleport_part", true)
			post.visible = teleport_enabled
			var tip := add_box(Vector3(TELEPORT_POS.x + sx * 0.84, 1.6, TELEPORT_POS.z + sz * 0.84), Vector3(0.16, 0.1, 0.16), Color(0.46, 0.84, 1.0), 1.6)
			tip.set_meta("teleport_part", true)
			tip.visible = teleport_enabled
	# 顶部横梁 + 名牌
	for sz in [-1.0, 1.0]:
		var beam := add_box(Vector3(TELEPORT_POS.x, 2.06, TELEPORT_POS.z + sz * 0.84), Vector3(1.84, 0.12, 0.12), Color(0.16, 0.2, 0.32))
		beam.set_meta("teleport_part", true)
		beam.visible = teleport_enabled
	var lb := add_label(Vector3(TELEPORT_POS.x, 2.72, TELEPORT_POS.z), Loc.t("ui.hall.teleport_label"), 40, Color(0.82, 0.94, 1.0), 0.0085, false)
	lb.set_meta("teleport_part", true)
	lb.visible = teleport_enabled
	var sub := add_label(Vector3(TELEPORT_POS.x, 2.38, TELEPORT_POS.z), Loc.tf("ui.hall.teleport_sub_fmt", {"n": maxi(1, teleport_floor)}), 26, Color(0.66, 0.88, 1.0), 0.0072, false)
	sub.name = "TeleportFloorLabel"
	sub.set_meta("teleport_part", true)
	sub.visible = teleport_enabled


## 烘焙场景加载后：重新绑定主屏材质与 NPC
func bind_baked() -> void:
	super.bind_baked()
	var ms := get_node_or_null("MainScreen") as MeshInstance3D
	if ms != null:
		_screen_mat = ms.material_override as StandardMaterial3D
	_setup_runtime()
