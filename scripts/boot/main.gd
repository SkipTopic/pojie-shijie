extends Node3D
## 《破裂的世界》移动版主流程控制器（v0.6：旧主线「七年前实验室 → 上学三天」+ 新线「第一章 · 镜之门」并存）
## 旧主线：序章·镜界研究所（七年前实验室）→ 第一天·临江二中（家/教室）→ 第一章·镜界初探（第二天·镜界裂隙）
##   → 第二章·倒影（第三天·镜界深层 Boss）→ 第一幕 · 完
## 新线：第一章·镜之门（第一天放学值日 → 走廊偷听 → 社团教室镜门 → 镜中世界实时动作战斗教学 → 学姐 → 镜中大厅 → 博士 → 队长）→ 第二章·正式生活（待续）

const STAGE_TITLE := "title"
const STAGE_LAB_CORRIDOR := "lab_corridor"
const STAGE_LAB_ROOM := "lab_room"
const STAGE_HOME := "home"
const STAGE_SCHOOL := "school"
const STAGE_RIFT := "rift"
const STAGE_END := "end"
# 新线（v0.5 镜之门）专用场景
const STAGE_CLEAN := "clean_classroom"
const STAGE_CORRIDOR := "corridor"
const STAGE_CLUBROOM := "clubroom"
const STAGE_ARENA := "arena"
const STAGE_HALL := "hall"

const FONT_PATH := "res://assets/fonts/fusion-pixel-12px-zh_hans.woff2"
const BATTLE_PATH := "res://data/battle.json"
const SCHOOL_DAY1 := ["xia_zhi", "gu_qinglan", "zhou_hang"]
const SCHOOL_DAY2 := ["xia_zhi", "chen_li"]
const SCHOOL_DAY3 := ["xia_zhi", "gu_qinglan"]

var current_stage := ""
var busy := false
var stage_obj: StageBase = null
var player: PlayerController = null
var cam: CameraRig = null
var hud: HudUI = null
var dialogue: DialogueUI = null
var joystick: TouchJoystick = null
var interact_btn: Button = null
var ui_world: CanvasLayer = null
var title_layer: CanvasLayer = null
var end_layer: CanvasLayer = null
var battle_ui: BattleUI = null
var battle: BattleSystem = null
var confirm: ConfirmDialog = null
var action_hud: ActionHUD = null
var battle_data: Dictionary = {}

var day := 1
var school_npcs: Array = SCHOOL_DAY1
var _near_npc: Dictionary = {}
var _frame := 0
var _font: Font = null

# 流程触发开关
var _home_living_armed := false
var _home_exit_armed := false
var _home_bed_armed := false
var _school_exit_armed := false
var _rift_step := 0        # 镜界·裂隙：1=第一战前 2=第二战前 4=返回出口
var _rift_deep_step := 0   # 镜界·深层：1=Boss 前
var _player_lying := false  # 第一天清晨：主角仰卧在床上（起床演出）
var _corridor_listened := false  # 新线：走廊偷听是否已触发
var _hall_doctor_armed := false  # 新线：镜中大厅「去见博士」是否可触发

# 调试 / 截图参数
var _shot_path := ""
var _shot_frames := 45
var _shot_done := false
var _auto_advance := 0
var _debug_stage := ""
var _debug_say := ""
var _debug_battle := ""
var _debug_flow := false
var _debug_flow_new := false
var _stop_at_choice := false
var _auto_walk := 0
var _auto_battle := false
var _debug_repeat := false
var _debug_confirm_shot := false
var _debug_chapter := -1
var _auto_combat := false


func _ready() -> void:
	_font = load(FONT_PATH)
	var bf := FileAccess.open(BATTLE_PATH, FileAccess.READ)
	if bf != null:
		var bd: Variant = JSON.parse_string(bf.get_as_text())
		if bd is Dictionary:
			battle_data = bd
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_shot_path = a.substr(7)
		elif a.begins_with("--frames="):
			_shot_frames = int(a.substr(9))
		elif a.begins_with("--advance="):
			_auto_advance = int(a.substr(10))
		elif a.begins_with("--stage="):
			_debug_stage = a.substr(8)
		elif a.begins_with("--say="):
			_debug_say = a.substr(6)
		elif a.begins_with("--battle="):
			_debug_battle = a.substr(9)
		elif a == "--flow":
			_debug_flow = true
		elif a == "--flow-new":
			_debug_flow_new = true
		elif a == "--auto-combat":
			_auto_combat = true
		elif a == "--stop-choice":
			_stop_at_choice = true
		elif a == "--autowalk":
			_auto_walk = 1
		elif a == "--autowalk=back":
			_auto_walk = -1
		elif a == "--auto-battle":
			_auto_battle = true
		elif a == "--repeat-test":
			_debug_repeat = true
		elif a == "--confirm-shot":
			_debug_confirm_shot = true
		elif a.begins_with("--chapter="):
			_debug_chapter = int(a.substr(10))

	_build_ui()
	cam = CameraRig.new()
	cam.name = "CameraRig"
	add_child(cam)

	if _debug_flow:
		debug_full_flow()
		return
	if _debug_flow_new:
		debug_full_flow_new()
		return
	if _debug_chapter >= 0:
		# 调试：模拟在标题画面点击第 N 个章节按钮
		show_title()
		await get_tree().process_frame
		await get_tree().process_frame
		_on_chapter_selected(_debug_chapter)
		return
	if _debug_battle != "":
		_debug_start_battle(_debug_battle)
		return
	if _debug_stage != "":
		_debug_jump(_debug_stage)
		if _debug_say != "":
			_debug_say_scene(_debug_say)
		if _debug_repeat:
			_debug_repeat_test()
		elif _debug_confirm_shot:
			_debug_show_confirm()
	else:
		show_title()


# ---------------------------------------------------------------- UI 搭建

func _build_ui() -> void:
	hud = HudUI.new()
	hud.name = "Hud"
	add_child(hud)
	GameState.objective_changed.connect(hud.show_objective)

	dialogue = DialogueUI.new()
	dialogue.name = "Dialogue"
	add_child(dialogue)
	dialogue.line_started.connect(_on_dialogue_line)

	battle = BattleSystem.new()
	battle.name = "BattleSystem"
	add_child(battle)

	battle_ui = BattleUI.new()
	battle_ui.name = "BattleUI"
	add_child(battle_ui)
	battle_ui.action_pressed.connect(_on_battle_action)
	battle_ui.target_selected.connect(_on_battle_target)

	confirm = ConfirmDialog.new()
	confirm.name = "Confirm"
	add_child(confirm)

	action_hud = ActionHUD.new()
	action_hud.name = "ActionHUD"
	add_child(action_hud)

	ui_world = CanvasLayer.new()
	ui_world.name = "WorldUI"
	ui_world.layer = 10
	add_child(ui_world)

	joystick = TouchJoystick.new()
	joystick.name = "Joystick"
	joystick.position = Vector2(40.0, 720.0 - 40.0 - 260.0)
	ui_world.add_child(joystick)
	joystick.visible = false
	joystick.enabled = false

	interact_btn = Button.new()
	interact_btn.name = "InteractButton"
	interact_btn.text = "对话"
	interact_btn.position = Vector2(1280.0 - 44.0 - 152.0, 720.0 - 44.0 - 152.0)
	interact_btn.size = Vector2(152.0, 152.0)
	interact_btn.custom_minimum_size = Vector2(152.0, 152.0)
	interact_btn.focus_mode = Control.FOCUS_NONE
	interact_btn.add_theme_font_override("font", _font)
	interact_btn.add_theme_font_size_override("font_size", 32)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.2, 0.36, 0.86)
	sb.border_color = Color(0.62, 0.76, 0.98, 0.95)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(76)
	interact_btn.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate()
	sbh.bg_color = Color(0.2, 0.32, 0.54, 0.94)
	interact_btn.add_theme_stylebox_override("hover", sbh)
	interact_btn.add_theme_stylebox_override("pressed", sbh)
	interact_btn.add_theme_stylebox_override("focus", sbh)
	interact_btn.add_theme_color_override("font_color", Color(1, 1, 1))
	interact_btn.visible = false
	interact_btn.pressed.connect(_on_interact_pressed)
	ui_world.add_child(interact_btn)


func _make_label(parent: Control, text: String, pos: Vector2, fsize: int, color: Color, width := 1280.0, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = Vector2(width, fsize + 16.0)
	l.horizontal_alignment = align
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _make_button(parent: Control, text: String, pos: Vector2, sz: Vector2, fsize: int) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.position = pos
	btn.size = sz
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_override("font", _font)
	btn.add_theme_font_size_override("font_size", fsize)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.2, 0.36, 0.92)
	sb.border_color = Color(0.62, 0.76, 0.98, 0.95)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	btn.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate()
	sbh.bg_color = Color(0.2, 0.32, 0.54, 0.96)
	btn.add_theme_stylebox_override("hover", sbh)
	btn.add_theme_stylebox_override("pressed", sbh)
	btn.add_theme_stylebox_override("focus", sbh)
	btn.add_theme_color_override("font_color", Color(1, 1, 1))
	parent.add_child(btn)
	return btn


# ---------------------------------------------------------------- 标题 / 结束画面

func _build_title_screen() -> void:
	if title_layer != null:
		return
	title_layer = CanvasLayer.new()
	title_layer.layer = 40
	add_child(title_layer)
	var root := Control.new()
	root.position = Vector2.ZERO
	root.size = Vector2(1280, 720)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	title_layer.add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(0.035, 0.045, 0.085)
	bg.position = Vector2.ZERO
	bg.size = Vector2(1280, 720)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	for i in 9:
		var shard := ColorRect.new()
		shard.color = Color(0.45, 0.72, 0.9, 0.06 + 0.025 * (i % 3))
		shard.size = Vector2(180.0 + (i % 4) * 70.0, 10.0 + (i % 2) * 8.0)
		shard.position = Vector2(90.0 + (i * 167) % 1020, 70.0 + (i * 113) % 580)
		shard.rotation = deg_to_rad(-28.0 + i * 9.0)
		shard.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(shard)
	_make_label(root, "破裂的世界", Vector2(0, 84), 84, Color(0.95, 0.97, 1.0))
	_make_label(root, "序章 · 镜界研究所　｜　第一章 · 镜之门　｜　双面生活", Vector2(0, 192), 24, Color(0.7, 0.82, 1.0))
	_make_label(root, "—— 选择章节开始 ——", Vector2(0, 232), 22, Color(1.0, 0.92, 0.62))
	# 章节选择（关卡选择）：旧主线 4 个入口（七年前实验室 / 上学三天）+ 新线 2 个入口（镜之门 / 第二章待续）
	var chapters := [
		["序章 · 镜界研究所　｜　七年前实验室 · 从最开始", 0],
		["第一天 · 临江二中　｜　家 → 教室（转学第一天）", 1],
		["第一章 · 镜界初探　｜　第二天 · 镜界裂隙", 2],
		["第二章 · 倒影　｜　第三天 · 镜界深层", 3],
		["第一章 · 镜之门　｜　放学后的镜中世界（动作战斗）", 4],
		["第二章 · 正式生活　｜　待续", 5],
	]
	for i in chapters.size():
		var btn := _make_button(root, str(chapters[i][0]), Vector2(230, 272 + i * 64), Vector2(820, 56), 22)
		btn.pressed.connect(_on_chapter_selected.bind(int(chapters[i][1])))
	_make_label(root, "移动版 v0.6 ｜ 2026-12-19 ｜ 720P 横屏", Vector2(0, 680), 18, Color(0.55, 0.6, 0.7))


func _free_title_screen() -> void:
	if title_layer != null:
		title_layer.queue_free()
		title_layer = null


## 标题画面选择章节：
## 0=序章（七年前实验室） 1=第一天（家→教室） 2=第一章·镜界初探（第二天） 3=第二章·倒影（第三天）
## 4=第一章·镜之门（新线：放学后的镜中世界） 5=第二章·正式生活（待续）
func _on_chapter_selected(idx: int) -> void:
	if busy or current_stage != STAGE_TITLE:
		return
	busy = true
	AudioManager.play_sfx("ui_confirm.ogg", -8.0)
	_free_title_screen()
	await hud.fade_to(1.0, 0.35)
	busy = false
	GameState.reset()
	battle.auto = false
	match idx:
		0:
			day = 1
			_enter_lab_corridor(false)
		1:
			day = 1
			_enter_home_day1()
		2:
			day = 2
			_day2_morning()
		3:
			day = 3
			_day3_morning()
		4:
			_enter_classroom_clean()
		_:
			_show_chapter2_teaser()


func _show_end_screen(mode := "act1") -> void:
	if end_layer != null:
		return
	end_layer = CanvasLayer.new()
	end_layer.layer = 40
	add_child(end_layer)
	var root := Control.new()
	root.position = Vector2.ZERO
	root.size = Vector2(1280, 720)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	end_layer.add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.04, 0.075)
	bg.position = Vector2.ZERO
	bg.size = Vector2(1280, 720)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	if mode == "ch1":
		_make_label(root, "第 一 章 · 完", Vector2(0, 120), 84, Color(1, 1, 1))
		_make_label(root, "林昼成为了镜界研究所的队长。", Vector2(0, 250), 32, Color(0.86, 0.92, 1.0))
		_make_label(root, "白天是学生，放学后是队长——双面生活，从这一刻开始。", Vector2(0, 306), 26, Color(0.76, 0.84, 0.98))
		_make_label(root, "第二章 · 正式生活　待续", Vector2(0, 384), 28, Color(1.0, 0.9, 0.62))
		_make_label(root, "感谢游玩《破裂的世界》移动版 v0.6", Vector2(0, 440), 20, Color(0.6, 0.66, 0.78))
	elif mode == "ch2":
		_make_label(root, "第二章 · 正式生活", Vector2(0, 150), 80, Color(1, 1, 1))
		_make_label(root, "待 续", Vector2(0, 286), 40, Color(1.0, 0.9, 0.6))
		_make_label(root, "林昼成为了镜界研究所的队长。", Vector2(0, 372), 28, Color(0.84, 0.9, 1.0))
		_make_label(root, "后续剧情等待作者补充。", Vector2(0, 418), 24, Color(0.7, 0.76, 0.88))
	else:
		_make_label(root, "第 一 幕 · 完", Vector2(0, 140), 84, Color(1, 1, 1))
		_make_label(root, "镜中的另一个你，暂时安静了。", Vector2(0, 270), 32, Color(0.82, 0.9, 1.0))
		_make_label(root, "但生活还在继续——白天，和夜晚。", Vector2(0, 330), 26, Color(0.74, 0.82, 0.96))
		_make_label(root, "感谢游玩《破裂的世界》移动版 v0.6", Vector2(0, 402), 22, Color(0.66, 0.7, 0.8))
		_make_label(root, "—— 七年前的事故 · 七年后，双面生活的开始 ——", Vector2(0, 444), 19, Color(0.48, 0.54, 0.66))
	var btn := _make_button(root, "返回标题", Vector2(540, 516), Vector2(200, 64), 26)
	btn.pressed.connect(_on_restart_pressed)


func _free_end_screen() -> void:
	if end_layer != null:
		end_layer.queue_free()
		end_layer = null


func show_title() -> void:
	current_stage = STAGE_TITLE
	day = 1
	busy = false
	_clear_world()
	_free_end_screen()
	_build_title_screen()
	joystick.visible = false
	joystick.enabled = false
	interact_btn.visible = false
	AudioManager.play_bgm("bgm_menu.ogg", true, -10.0)
	hud.fade_to(0.0, 0.3)


func _on_start_pressed() -> void:
	_on_chapter_selected(0)


func _on_restart_pressed() -> void:
	if busy:
		return
	busy = true
	AudioManager.play_sfx("ui_confirm.ogg", -8.0)
	_free_end_screen()
	await hud.fade_to(1.0, 0.3)
	busy = false
	GameState.reset()
	battle.auto = false
	show_title()


# ---------------------------------------------------------------- 世界管理

func _clear_world() -> void:
	if battle_ui != null:
		battle_ui.close()
	if stage_obj != null:
		stage_obj.queue_free()
		stage_obj = null
	if player != null:
		player.queue_free()
		player = null
	if cam != null:
		cam.target = null
	_near_npc = {}
	_player_lying = false
	_home_living_armed = false
	_home_exit_armed = false
	_home_bed_armed = false
	_school_exit_armed = false
	_rift_step = 0
	_rift_deep_step = 0
	_corridor_listened = false
	_hall_doctor_armed = false
	if action_hud != null:
		action_hud.set_active(false)
	GameState.set_objective("")
	hud.set_alarm(false)
	hud.set_prompt("")
	interact_btn.visible = false


func _setup_player(st: StageBase, spawn: Vector3, model_path: String) -> void:
	player = PlayerController.new()
	player.name = "Player"
	add_child(player)
	player.joystick = joystick
	player.setup(model_path, spawn, st.walk_bounds, st.obstacles)
	# 游走 NPC：绑定玩家引用，并注册为玩家的动态碰撞体
	for w in st.wanderers:
		w.player = player
		player.dynamic_blockers.append({"node": w, "radius": w.radius})
	if player.model != null:
		player.model.rotation_degrees = Vector3(0, 180.0, 0)
	cam.offset = st.cam_offset if st.cam_offset != Vector3.ZERO else CameraRig.DEFAULT_OFFSET
	cam.look_offset = st.cam_look_offset if st.cam_look_offset != Vector3.ZERO else CameraRig.DEFAULT_LOOK_OFFSET
	cam.target = st.cam_anchor if st.cam_anchor != null else player
	cam.snap()


func _show_gameplay_ui() -> void:
	joystick.visible = true
	joystick.enabled = true
	joystick.reset()
	interact_btn.visible = false


func _lock_player() -> void:
	busy = true
	if player != null:
		player.locked = true
	joystick.enabled = false
	interact_btn.visible = false
	hud.set_prompt("")


func _unlock_player() -> void:
	busy = false
	if player != null:
		player.locked = false
	joystick.enabled = true


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _wait_until(cond: Callable, timeout: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not cond.call():
		if Time.get_ticks_msec() - t0 > int(timeout * 1000.0):
			push_warning("wait_until timeout")
			return false
		await get_tree().process_frame
	return true


func _play_dialogue(scene_id: String) -> void:
	if DialogueDB.scene(scene_id).is_empty():
		push_warning("missing dialogue scene: " + scene_id)
		return
	dialogue.play_scene(scene_id)
	await dialogue.finished
	_clear_dialogue_focus()


# ---------------------------------------------------------------- 阶段 1：实验室通道

func _enter_lab_corridor(skip_intro: bool) -> void:
	current_stage = STAGE_LAB_CORRIDOR
	busy = true
	_clear_world()
	GameState.set_objective("沿通道前往三号镜室")
	var st := LabCorridorStage.new()
	st.name = "LabCorridorStage"
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -13.0)
	await hud.fade_to(0.0, 0.45)
	if skip_intro:
		_unlock_player()
		return
	player.locked = true
	joystick.enabled = false
	await hud.title_card("序章 · 镜界研究所", "七年前 · 实验当晚", 1.5)
	await _play_dialogue("lab_broadcast")
	GameState.set_objective("前往通道尽头的三号镜室（可先和研究员交谈）")
	_unlock_player()


# ---------------------------------------------------------------- 阶段 2：三号镜室 + 事故

func _goto_lab_room() -> void:
	_lock_player()
	AudioManager.play_sfx("door_open.ogg", -6.0)
	await hud.fade_to(1.0, 0.35)
	_clear_world()
	current_stage = STAGE_LAB_ROOM
	GameState.set_objective("三号镜室 · 实验即将开始")
	var st := LabRoomStage.new()
	st.name = "LabRoomStage"
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	AudioManager.play_bgm(st.bgm, true, -14.0)
	await hud.fade_to(0.0, 0.4)
	await hud.title_card("三号镜室", "镜界同步实验", 1.3)
	await _play_dialogue("lab_experiment")
	await _run_accident_sequence()


func _run_accident_sequence() -> void:
	var st := stage_obj as LabRoomStage
	if st != null:
		st.set_alarm(true)
	hud.set_alarm(true, "警告：能量回流失控")
	cam.add_shake(0.10, 12.0)
	AudioManager.play_sfx("ui_error.ogg", -5.0)
	AudioManager.play_sfx("mirror_portal.ogg", -6.0)
	await _wait(1.5)
	AudioManager.stop_bgm()
	AudioManager.play_sfx("glass_break.ogg", 0.0)
	AudioManager.play_sfx("hit_heavy.ogg", 0.0)
	cam.add_shake(0.45, 3.0)
	if st != null:
		st.boost_mirror(5.0)
	hud.flash(Color(1, 1, 1), 0.45)
	await _wait(0.5)
	await hud.fade_to(1.0, 0.1)
	hud.set_alarm(false)
	cam.add_shake(0.0, 0.0)
	await _wait(0.9)
	await hud.black_text("——实验失控。", 1.5)
	await hud.black_text("镜界研究所被强制关停。", 1.5)
	await hud.black_text("那场事故，被列为最高机密。", 1.7)
	await hud.title_card("七 年 后", "", 1.8)
	_enter_home_day1()


# ---------------------------------------------------------------- 家的通用构建

func _build_home(mode: String, spawn: Vector3, bgm_vol: float) -> HomeStage:
	_clear_world()
	current_stage = STAGE_HOME
	var st := HomeStage.new()
	st.name = "HomeStage"
	st.mode = mode
	st.spawn_point = spawn
	add_child(st)
	stage_obj = st
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	AudioManager.play_bgm(st.bgm, true, bgm_vol)
	return st


# ---------------------------------------------------------------- 阶段 3：第一天 · 家 → 学校

func _enter_home_day1() -> void:
	busy = true
	_build_home("morning", HomeStage.BED_WAKE_POS, -12.0)
	_set_player_lying(true)
	GameState.set_objective("起床，去客厅吃早饭")
	await hud.fade_to(0.0, 0.6)
	await hud.title_card("林昼的家", "开学第一天 · 清晨", 1.4)
	await _play_dialogue("home_morning")
	await _stand_up_from_bed()
	GameState.set_flag("home_morning_done")
	GameState.set_objective("去客厅吃早饭，然后出门")
	_home_living_armed = true
	_unlock_player()


## 起床演出：把主角摆成仰卧在床上（头朝北、面朝上）
func _set_player_lying(on: bool) -> void:
	_player_lying = on
	if player == null or player.model == null:
		return
	if on:
		player.model.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		if player.rig != null:
			player.rig.moving = false
		cam.snap()
	else:
		player.model.rotation_degrees = Vector3(0.0, 180.0, 0.0)


## 起床演出：从床上起来站到床尾（面向房间）
func _stand_up_from_bed() -> void:
	if player == null or player.model == null:
		_player_lying = false
		return
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(player, "position", HomeStage.BED_SIDE_POINT, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(player.model, "rotation_degrees", Vector3(0.0, 0.0, 0.0), 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	_player_lying = false
	if player.model != null:
		player.model.rotation_degrees = Vector3(0.0, 0.0, 0.0)
	cam.snap()


## 夜晚：短暂黑屏把主角挪到浴室镜前（面向镜子）
func _goto_mirror_view() -> void:
	await hud.fade_to(1.0, 0.22)
	if player != null:
		player.position = HomeStage.MIRROR_FRONT_POINT
		if player.model != null:
			player.model.rotation_degrees = Vector3(0.0, 180.0, 0.0)
		cam.snap()
	await hud.fade_to(0.0, 0.25)


func _play_home_livingroom() -> void:
	_lock_player()
	await _play_dialogue("home_livingroom")
	GameState.set_flag("home_livingroom_done")
	_home_living_armed = false
	GameState.set_objective("从玄关出门，去学校")
	_home_exit_armed = true
	_unlock_player()


func _goto_school(d: int) -> void:
	day = d
	_lock_player()
	AudioManager.play_sfx("door_open.ogg", -6.0)
	await hud.fade_to(1.0, 0.4)
	_clear_world()
	current_stage = STAGE_SCHOOL
	if d == 1:
		school_npcs = SCHOOL_DAY1
	elif d == 2:
		school_npcs = SCHOOL_DAY2
	else:
		school_npcs = SCHOOL_DAY3
	GameState.talk_count.clear()
	GameState.set_objective("")
	# v0.3：过场后直接进高二（2）班教室（不再有校门/走廊场景）
	var st := ClassroomStage.new()
	st.name = "ClassroomStage"
	st.spawn_point = ClassroomStage.DOOR_POINT
	if d == 1:
		st.phase = "class"   # 上课中：只有讲台上的陈立，同学都坐在座位上
	else:
		st.npc_filter = school_npcs.duplicate()
		st.spawn_point = ClassroomStage.SEAT_POINT
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	AudioManager.play_bgm(st.bgm, true, -10.0)
	if d == 1:
		# 第一天：进教室后站到讲台前（黑屏中就位，淡入时已在讲台边）
		player.position = ClassroomStage.FRONT_POINT
		if player.model != null:
			player.model.rotation_degrees = Vector3(0.0, 0.0, 0.0)
		cam.snap()
	await hud.fade_to(0.0, 0.5)
	if d == 1:
		await hud.title_card("第一天 · 临江二中", "高二（2）班 · 早读前", 1.4)
		# 陈立向全班介绍转学生，让林昼去靠窗第三排坐下（上课期间不能乱走）
		await _play_dialogue("class_intro")
		await _goto_class_seat()
		# 第一节 · 数学（玩家锁定，只有对白与过场）
		await hud.title_card("第一节 · 数学", "上课铃响了", 1.2)
		await _play_dialogue("class_lesson")
		await hud.fade_to(1.0, 0.35)
		await hud.black_text("……", 0.8)
		await hud.black_text("下课铃响了。", 1.0)
		# 下课：陈立离开教室，同学们起身走动，三位可对话同学 + 头顶星标出现
		st.start_break()
		_bind_wanderers()
		await hud.fade_to(0.0, 0.45)
		await _play_dialogue("class_break")
		GameState.set_flag("class_break_done")
		GameState.set_objective("去认识一下班里的同学（0/%d）" % school_npcs.size())
		_school_exit_armed = true
		_unlock_player()
		return
	elif d == 2:
		await hud.title_card("第二天 · 临江二中", "高二（2）班 · 课间", 1.4)
	else:
		await hud.title_card("第三天 · 临江二中", "高二（2）班 · 午休", 1.4)
	GameState.set_objective("和同学们打个招呼（0/%d）" % school_npcs.size())
	_school_exit_armed = true
	_unlock_player()


## 把场景里后加入的游走 NPC 绑定到玩家（玩家碰撞 + 游走者避让玩家）
func _bind_wanderers() -> void:
	if stage_obj == null or player == null:
		return
	for w in stage_obj.wanderers:
		w.player = player
		var found := false
		for b in player.dynamic_blockers:
			if b.get("node") == w:
				found = true
				break
		if not found:
			player.dynamic_blockers.append({"node": w, "radius": w.radius})


## 第一天：黑屏把主角从讲台挪到座位旁（靠窗第三排）
func _goto_class_seat() -> void:
	await hud.fade_to(1.0, 0.2)
	if player != null:
		player.position = ClassroomStage.SEAT_POINT
		if player.model != null:
			player.model.rotation_degrees = Vector3(0.0, 0.0, 0.0)
		cam.snap()
	await hud.fade_to(0.0, 0.25)


func _school_talked_count() -> int:
	var n := 0
	for id in school_npcs:
		if GameState.talked(str(id)):
			n += 1
	return n


func _on_school_exit() -> void:
	_school_exit_armed = false
	if day == 1:
		_day1_end()
	elif day == 2:
		_day2_evening()
	else:
		_day3_night()


# ---------------------------------------------------------------- 第一天结束 → 第二天

func _day1_end() -> void:
	_lock_player()
	AudioManager.play_sfx("door_open.ogg", -6.0)
	await _play_dialogue("school_end")
	await _day2_morning()


func _day2_morning() -> void:
	day = 2
	busy = true
	await hud.fade_to(1.0, 0.5)
	_build_home("morning", HomeStage.BED_SIDE_POINT, -12.0)
	await hud.fade_to(0.0, 0.5)
	await hud.title_card("第二天 · 清晨", "开学第一天，好像已经很远了", 1.3)
	await _play_dialogue("d2_home_morning")
	GameState.set_objective("出门上学")
	_home_exit_armed = true
	_unlock_player()


func _day2_evening() -> void:
	busy = true
	await hud.fade_to(1.0, 0.4)
	_build_home("evening", HomeStage.LIVING_POINT, -12.0)
	await hud.fade_to(0.0, 0.5)
	await hud.title_card("傍晚 · 林昼的家", "晚饭时间", 1.3)
	await _play_dialogue("d2_home_evening")
	GameState.set_objective("回房间休息（走到床边）")
	_home_bed_armed = true
	_unlock_player()


# ---------------------------------------------------------------- 家的触发出口

func _on_home_exit() -> void:
	_home_exit_armed = false
	if day == 1:
		_goto_school(1)
	elif day == 2:
		_goto_school(2)
	else:
		_goto_school(3)


func _on_home_bed() -> void:
	_home_bed_armed = false
	if day == 2:
		_day2_night()
	else:
		_day3_night()


func _day2_night() -> void:
	_lock_player()
	await hud.fade_to(1.0, 0.45)
	_build_home("night", HomeStage.BED_SIDE_POINT, -14.0)
	await hud.fade_to(0.0, 0.5)
	await hud.title_card("深夜", "听，门外的脚步声", 1.3)
	await _play_dialogue("d2_home_night")
	var st := stage_obj as HomeStage
	await _goto_mirror_view()
	if st != null:
		st.boost_mirror(2.6)
	await hud.black_text("镜面像水一样荡开——", 1.2)
	await hud.fade_to(1.0, 0.5)
	_goto_rift(false)


func _day3_night() -> void:
	_lock_player()
	await hud.fade_to(1.0, 0.45)
	_clear_world()
	current_stage = STAGE_HOME
	var st := HomeStage.new()
	st.name = "HomeStage"
	st.mode = "night"
	st.spawn_point = Vector3(0.0, 0.0, -0.9)
	st.show_dad_night = true
	add_child(st)
	stage_obj = st
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	AudioManager.play_bgm(st.bgm, true, -14.0)
	await hud.fade_to(0.0, 0.5)
	await hud.title_card("深夜", "今晚，要去更深的地方", 1.3)
	await _play_dialogue("d3_home_night")
	st.hide_dad()
	await _goto_mirror_view()
	st.boost_mirror(2.6)
	await hud.black_text("镜面像水一样荡开——", 1.2)
	await hud.fade_to(1.0, 0.5)
	_goto_rift(true)


# ---------------------------------------------------------------- 镜界（第一章：裂隙 / 第二章：深层）

func _goto_rift(deep: bool) -> void:
	_clear_world()
	current_stage = STAGE_RIFT
	var st := RiftStage.new()
	st.name = "RiftStage"
	st.deep = deep
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	AudioManager.play_bgm(st.bgm, true, -12.0)
	await hud.fade_to(0.0, 0.5)
	if deep:
		await hud.title_card("镜界 · 深层", "黑色巨镜之下", 1.5)
		st.show_boss()
		await _play_dialogue("d3_rift_deep_arrive")
		GameState.set_objective("走向倒影·林昼")
		_rift_deep_step = 1
	else:
		await hud.title_card("镜界 · 裂隙", "外界 1 小时 = 镜界 8 小时", 1.5)
		await _play_dialogue("d2_rift_arrive")
		GameState.set_objective("向前走，清理裂隙里的镜屑")
		_rift_step = 1
	_unlock_player()


func _on_rift_battle1() -> void:
	_rift_step = 0
	_lock_player()
	var st := stage_obj as RiftStage
	var res := await _run_encounter("rift_1", st, [Vector3(-1.5, 0.0, -0.5), Vector3(1.5, 0.0, -0.8)])
	if res != "win":
		return
	await _play_dialogue("d2_rift_after_battle1")
	GameState.set_objective("继续向前，看看裂缝里有什么")
	_rift_step = 2
	_unlock_player()


func _on_rift_battle2() -> void:
	_rift_step = 0
	_lock_player()
	var st := stage_obj as RiftStage
	var res := await _run_encounter("rift_2", st, [Vector3(-1.5, 0.0, -2.6), Vector3(1.6, 0.0, -2.8)])
	if res != "win":
		return
	st.show_core()
	st.show_shadow()
	await _wait(0.5)
	await _play_dialogue("d2_rift_after_battle2")
	st.hide_shadow()
	GameState.set_objective("回到来时的镜面，返回现实")
	_rift_step = 4
	_unlock_player()


func _on_rift_exit() -> void:
	_rift_step = 0
	_lock_player()
	await hud.fade_to(1.0, 0.45)
	_build_home("night", Vector3(0.9, 0.0, 1.4), -14.0)
	await hud.fade_to(0.0, 0.5)
	await hud.title_card("回到房间", "镜面变亮了", 1.3)
	await _play_dialogue("d2_home_back")
	await _play_dialogue("d2_end")
	await _day3_morning()


func _day3_morning() -> void:
	day = 3
	busy = true
	await hud.fade_to(1.0, 0.5)
	_build_home("morning", HomeStage.BED_SIDE_POINT, -12.0)
	await hud.fade_to(0.0, 0.5)
	await hud.title_card("第三天 · 清晨", "没睡够的早晨", 1.3)
	await _play_dialogue("d3_home_morning")
	GameState.set_objective("出门上学")
	_home_exit_armed = true
	_unlock_player()


func _on_boss() -> void:
	_rift_deep_step = 0
	_lock_player()
	await _play_dialogue("d3_boss_pre")
	var st := stage_obj as RiftStage
	var pre: Array = []
	if st != null and st.boss_node != null:
		pre = [st.boss_node]
	var res := await _run_encounter("boss", st, [], pre)
	if res != "win":
		return
	await _wait(0.4)
	if st != null:
		st.hide_boss()
	await _play_dialogue("d3_boss_after")
	await _day3_back_home()


func _day3_back_home() -> void:
	busy = true
	await hud.fade_to(1.0, 0.5)
	_build_home("morning", HomeStage.MIRROR_FRONT_POINT, -12.0)
	await hud.fade_to(0.0, 0.6)
	await hud.title_card("清晨 · 林昼的家", "天刚蒙蒙亮", 1.4)
	await _play_dialogue("d3_home_back")
	await _play_dialogue("d3_end")
	await _show_final_end()


func _show_final_end() -> void:
	busy = true
	await hud.fade_to(1.0, 0.6)
	_clear_world()
	current_stage = STAGE_END
	joystick.visible = false
	_show_end_screen()
	await hud.fade_to(0.0, 0.6)
	busy = false


# ---------------------------------------------------------------- 战斗

func _on_battle_action(action: String) -> void:
	if battle != null:
		battle.player_action(action)


func _on_battle_target(i: int) -> void:
	if battle != null:
		battle.set_target(i)


## 执行一场遭遇战，返回 "win"（失败会自动重来）。pre_enemies 非空时直接使用已有敌人节点（Boss）。
func _run_encounter(enc_id: String, st: RiftStage, positions: Array, pre_enemies: Array = []) -> String:
	var enc: Dictionary = battle_data.get("encounters", {}).get(enc_id, {})
	if enc.is_empty():
		return "win"
	var enemy_nodes: Array = []
	if pre_enemies.size() > 0:
		enemy_nodes = pre_enemies.duplicate()
	elif st != null:
		var enemy_ids: Array = []
		for ed in enc.get("enemies", []):
			enemy_ids.append(str(ed.get("id", "mirror_shard")))
		enemy_nodes = st.spawn_enemies(enemy_ids, positions)
	var ally_nodes: Dictionary = {}
	for a in enc.get("allies", []):
		var r := _npc_rig(str(a))
		if r != null:
			ally_nodes[str(a)] = r
	# 记录各节点初始位置/缩放（失败重来时恢复）
	var base_pos: Dictionary = {}
	var base_scale: Dictionary = {}
	var all_nodes: Array = []
	if player != null and player.model != null:
		all_nodes.append(player.model)
	for k in ally_nodes.keys():
		all_nodes.append(ally_nodes[k])
	for n in enemy_nodes:
		all_nodes.append(n)
	for n in all_nodes:
		if n != null and is_instance_valid(n):
			base_pos[n] = n.position
			base_scale[n] = n.scale

	AudioManager.play_bgm(str(enc.get("bgm", "bgm_battle.ogg")), true, -10.0)
	var saved_obj: String = GameState.objective
	GameState.set_objective("")  # 战斗中隐藏 HUD 目标，避免与战斗标题重叠
	var result := ""
	while true:
		if _auto_battle or _debug_flow:
			battle.auto = true
		battle.start(enc, battle_data, {"player": _player_rig(), "allies": ally_nodes, "enemies": enemy_nodes})
		battle_ui.open(battle, enc)
		result = await battle.finished
		battle_ui.close()
		if result == "win":
			break
		# 失败：恢复节点后重来
		for n in all_nodes:
			if n != null and is_instance_valid(n):
				n.position = base_pos[n]
				n.scale = base_scale[n]
		hud.flash(Color(0.6, 0.05, 0.05), 0.5)
		await hud.black_text("……你倒下了。再试一次。", 1.2)
	AudioManager.play_bgm(st.bgm if st != null else "bgm_rift.ogg", true, -12.0)
	GameState.set_objective(saved_obj)
	if pre_enemies.is_empty() and st != null:
		st.clear_enemies()
	return result


# ---------------------------------------------------------------- 交互 / 触发

func _dialogue_for_npc(id: String) -> String:
	match current_stage:
		STAGE_LAB_CORRIDOR:
			match id:
				"fang_lan":
					return "lab_fanglan"
				"gao_yuan":
					return "lab_gaoyuan"
				"zhong_huaiyuan":
					return "lab_zhong"
		STAGE_SCHOOL:
			if day == 1:
				match id:
					"xia_zhi":
						return "school_xiazhi"
					"gu_qinglan":
						return "school_guqinglan"
					"zhou_hang":
						return "school_zhouhang"
			elif day == 2:
				match id:
					"xia_zhi":
						return "d2_school_morning"
					"chen_li":
						return "d2_class_chenli"
			else:
				match id:
					"xia_zhi":
						return "d3_school_xiazhi"
					"gu_qinglan":
						return "d3_school_guqinglan"
		STAGE_HOME:
			if day == 1 and _home_living_armed:
				return "home_livingroom"
	return ""


func _on_interact_pressed() -> void:
	if busy or dialogue.active or _near_npc.is_empty():
		return
	_talk_to(_near_npc)


func _talk_to(npc: Dictionary) -> void:
	_lock_player()
	var id := str(npc.id)
	# 重复对话：先确认（已记录在案的人，再点「对话」会提示是否还要继续聊）
	if GameState.talked(id) and confirm != null:
		var yes: bool = await confirm.ask("已经和%s聊过了，\n确定还要继续对话吗？" % str(npc.name))
		if not yes:
			_unlock_player()
			return
	AudioManager.play_sfx("ui_click.ogg", -10.0)
	var scene_id := _dialogue_for_npc(id)
	if scene_id != "":
		await _play_dialogue(scene_id)
	GameState.add_talk(id)
	_after_talk(id)
	_unlock_player()


## 已认识的同学名单（按 school_npcs 顺序）
func _school_known_names() -> String:
	var names: Array = []
	for nid in school_npcs:
		if GameState.talked(str(nid)):
			names.append(DialogueDB.char_name(str(nid)))
	return "、".join(names)


func _after_talk(id: String) -> void:
	if current_stage == STAGE_HOME and day == 1:
		if not bool(GameState.get_flag("home_livingroom_done", false)):
			GameState.set_flag("home_livingroom_done")
			_home_living_armed = false
			GameState.set_objective("从玄关出门，去学校")
			_home_exit_armed = true
	elif current_stage == STAGE_SCHOOL:
		var cls := stage_obj as ClassroomStage
		if cls != null:
			cls.clear_npc_marker(id)   # 聊过的人：头顶星标消失
		var n := _school_talked_count()
		if n >= school_npcs.size():
			GameState.set_objective("都认识过了。从教室前门离开，放学回家")
		else:
			var prefix := "去认识一下班里的同学" if day == 1 else "和同学们打个招呼"
			var obj := "%s（%d/%d）" % [prefix, n, school_npcs.size()]
			var known := _school_known_names()
			if known != "":
				obj += "　已认识：" + known
			GameState.set_objective(obj)


func _update_near_npc() -> void:
	if stage_obj == null or player == null or busy or dialogue.active or battle_ui.visible or current_stage == STAGE_END or current_stage == STAGE_TITLE:
		_near_npc = {}
		hud.set_prompt("")
		interact_btn.visible = false
		return
	var best := {}
	var best_d := 999.0
	for npc in stage_obj.npcs:
		if _dialogue_for_npc(str(npc.id)) == "":
			continue  # 当前阶段没有对白的 NPC 不显示「对话」按钮
		var d: float = player.position.distance_to(npc.pos)
		if d < float(npc.radius) and d < best_d:
			best = npc
			best_d = d
	_near_npc = best
	if best.is_empty():
		hud.set_prompt("")
		interact_btn.visible = false
	else:
		hud.set_prompt("点击右下角「对话」 · %s" % str(best.name))
		interact_btn.visible = true


func _check_triggers() -> void:
	if stage_obj == null or player == null or busy or dialogue.active or battle_ui.visible:
		return
	if current_stage == STAGE_LAB_CORRIDOR:
		if player.position.z < stage_obj.exit_z:
			_goto_lab_room()
	elif current_stage == STAGE_HOME:
		var home := stage_obj as HomeStage
		if home == null:
			return
		if _home_bed_armed:
			if player.position.distance_to(HomeStage.BED_SIDE_POINT) < 1.15:
				_on_home_bed()
		elif _home_exit_armed:
			if player.position.distance_to(HomeStage.EXIT_POS) < 1.0:
				_on_home_exit()
		elif _home_living_armed:
			if home.living_trigger_rect.has_point(Vector2(player.position.x, player.position.z)):
				_play_home_livingroom()
	elif current_stage == STAGE_SCHOOL:
		if _school_exit_armed and _school_talked_count() >= school_npcs.size() and player.position.distance_to(ClassroomStage.DOOR_POINT) < 1.35:
			_on_school_exit()
	elif current_stage == STAGE_RIFT:
		if _rift_step == 1 and player.position.z < 1.2:
			_on_rift_battle1()
		elif _rift_step == 2 and player.position.z < -1.0:
			_on_rift_battle2()
		elif _rift_step == 4 and player.position.z > 4.4:
			_on_rift_exit()
		elif _rift_deep_step == 1 and player.position.z < 0.9:
			_on_boss()
	# ---- 新线（第一章 · 镜之门）----
	elif current_stage == STAGE_CLEAN:
		if player.position.distance_to(ClassroomCleanStage.DOOR_POINT) < 1.15:
			_goto_corridor()
	elif current_stage == STAGE_CORRIDOR:
		if not _corridor_listened and player.position.z < SchoolCorridorStage.LISTEN_Z:
			_on_corridor_listen()
		elif _corridor_listened and player.position.z < SchoolCorridorStage.ENTER_Z:
			_goto_clubroom()
	elif current_stage == STAGE_CLUBROOM:
		if player.position.distance_to(ClubroomStage.MIRROR_POS) < ClubroomStage.TOUCH_DIST:
			_on_mirror_touch()
	elif current_stage == STAGE_HALL:
		if _hall_doctor_armed and player.position.distance_to(MirrorHallStage.DOCTOR_POS) < MirrorHallStage.DOCTOR_TALK_DIST:
			_on_hall_doctor()


func _process(_delta: float) -> void:
	_frame += 1
	if _shot_path != "" and _frame >= _shot_frames and not _shot_done:
		_shot_done = true
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var err := img.save_png(_shot_path)
		print("SHOT save_err=", err, " path=", _shot_path, " stage=", current_stage)
		get_tree().quit()
		return
	if _auto_advance > 0 and dialogue.active and _frame % 12 == 0:
		if dialogue.is_choices_visible():
			if _stop_at_choice:
				pass  # 截图调试：停在选项界面
			else:
				dialogue.choose_first()
				_auto_advance -= 1
		else:
			dialogue.advance()
			_auto_advance -= 1
	if _auto_walk != 0 and joystick != null:
		joystick.value = Vector2(0.0, -1.0 if _auto_walk > 0 else 1.0)  # 调试：自动向前/向后走（截图走路姿态用）
	_update_near_npc()
	_check_triggers()
	# 对话/过场/战斗期间隐藏摇杆（避免禁用状态下的圆环露在界面上方）
	var want_joy := joystick.enabled and not dialogue.active and not battle_ui.visible
	if joystick.visible != want_joy:
		joystick.visible = want_joy


func _input(event: InputEvent) -> void:
	# 触屏兜底：Godot 只把第一根手指模拟为鼠标；按住摇杆时另一根手指点「对话」不会触发 Button，
	# 这里直接用原始触摸事件判断是否落在按钮矩形内（重复触发由 busy 拦截）。
	if event is InputEventScreenTouch and event.pressed:
		if interact_btn.visible and not busy and not dialogue.active and not _near_npc.is_empty():
			if interact_btn.get_global_rect().has_point(event.position):
				_on_interact_pressed()
				get_viewport().set_input_as_handled()
				return
	if event is InputEventKey and event.pressed and not event.echo:
		if current_stage == STAGE_TITLE:
			if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E]:
				_on_chapter_selected(0)
			elif event.keycode in [KEY_1, KEY_KP_1]:
				_on_chapter_selected(0)
			elif event.keycode in [KEY_2, KEY_KP_2]:
				_on_chapter_selected(1)
			elif event.keycode in [KEY_3, KEY_KP_3]:
				_on_chapter_selected(2)
			elif event.keycode in [KEY_4, KEY_KP_4]:
				_on_chapter_selected(3)
			elif event.keycode in [KEY_5, KEY_KP_5]:
				_on_chapter_selected(4)
			elif event.keycode in [KEY_6, KEY_KP_6]:
				_on_chapter_selected(5)
		elif current_stage == STAGE_END and event.keycode in [KEY_ENTER, KEY_SPACE, KEY_R]:
			_on_restart_pressed()
		elif event.keycode == KEY_E and not dialogue.active and not busy and not _near_npc.is_empty():
			_on_interact_pressed()


# ---------------------------------------------------------------- 对话表演：转头/注视/手势

func _player_rig() -> CharacterRig:
	if player != null and player.model is CharacterRig:
		return player.model as CharacterRig
	return null


func _npc_rig(id: String) -> CharacterRig:
	if stage_obj == null:
		return null
	for npc in stage_obj.npcs:
		if str(npc.id) == id:
			return npc.get("rig") as CharacterRig
	return null


func _nearest_npc_rig(max_dist := 6.0) -> CharacterRig:
	if stage_obj == null or player == null:
		return null
	var best: CharacterRig = null
	var bd := max_dist
	for npc in stage_obj.npcs:
		var d: float = player.position.distance_to(npc.pos)
		if d < bd:
			bd = d
			best = npc.get("rig") as CharacterRig
	return best


func _all_rigs() -> Array:
	var out: Array = []
	var pr := _player_rig()
	if pr != null:
		out.append(pr)
	if stage_obj != null:
		for npc in stage_obj.npcs:
			var r := npc.get("rig") as CharacterRig
			if r != null:
				out.append(r)
	return out


func _clear_dialogue_focus() -> void:
	for r in _all_rigs():
		r.clear_look()
		r.talking = false


## 每句台词开始时：说话人看向对方并做手势，其他在场角色转头看向说话人，玩家看向说话人
func _on_dialogue_line(speaker: String) -> void:
	if stage_obj == null:
		return
	if _player_lying:
		_clear_dialogue_focus()
		return
	var prig := _player_rig()
	if speaker == "__choice__":
		for r in _all_rigs():
			r.talking = false
		return
	if speaker == "narration" or speaker == "":
		_clear_dialogue_focus()
		return
	var srig := _npc_rig(speaker)
	var is_player := speaker == "lin_zhou" or speaker == "xu_wen"
	if is_player and prig != null:
		var target := _nearest_npc_rig()
		for r in _all_rigs():
			r.clear_look()
			r.talking = false
		if target != null:
			prig.set_look(target)
		prig.talking = true
		for npc in stage_obj.npcs:
			var r2 := npc.get("rig") as CharacterRig
			if r2 != null and player.position.distance_to(npc.pos) < 4.8:
				r2.set_look(prig)
	elif srig != null:
		for r in _all_rigs():
			r.clear_look()
			r.talking = false
		if prig != null:
			prig.set_look(srig)
		srig.set_look(prig)
		srig.talking = true
		for npc in stage_obj.npcs:
			var r3 := npc.get("rig") as CharacterRig
			if r3 != null and r3 != srig:
				r3.set_look(srig)
	else:
		_clear_dialogue_focus()


# ---------------------------------------------------------------- 调试 / 自动测试

func _debug_jump(stage_id: String) -> void:
	match stage_id:
		"title":
			show_title()
		"lab_corridor":
			_enter_lab_corridor(true)
		"lab_room":
			_debug_enter_lab_room(false)
		"lab_accident":
			_debug_enter_lab_room(true)
		"home":
			_debug_enter_home("morning")
		"home_evening":
			_debug_enter_home("evening")
		"home_night":
			_debug_enter_home("night")
		"school":
			day = 1
			_debug_enter_school(SCHOOL_DAY1)
		"school_day2":
			day = 2
			_debug_enter_school(SCHOOL_DAY2)
		"school_day3":
			day = 3
			_debug_enter_school(SCHOOL_DAY3)
		"rift":
			_debug_enter_rift(false)
		"rift_deep":
			_debug_enter_rift(true)
		"end":
			_clear_world()
			current_stage = STAGE_END
			joystick.visible = false
			hud.fade_to(0.0, 0.0)
			_show_end_screen()
		"clean":
			_debug_enter_clean()
		"corridor":
			_debug_enter_corridor()
		"clubroom":
			_debug_enter_clubroom()
		"arena":
			_debug_enter_arena()
		"hall":
			_debug_enter_hall()
		"end_ch1":
			_clear_world()
			current_stage = STAGE_END
			joystick.visible = false
			hud.fade_to(0.0, 0.0)
			_show_end_screen("ch1")
		"end_ch2":
			_clear_world()
			current_stage = STAGE_END
			joystick.visible = false
			hud.fade_to(0.0, 0.0)
			_show_end_screen("ch2")


func _debug_enter_lab_room(accident: bool) -> void:
	current_stage = STAGE_LAB_ROOM
	_clear_world()
	GameState.set_objective("三号镜室 · 实验即将开始")
	var st := LabRoomStage.new()
	st.name = "LabRoomStage"
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	AudioManager.play_bgm(st.bgm, true, -14.0)
	hud.fade_to(0.0, 0.0)
	busy = false
	if accident:
		st.set_alarm(true)
		st.boost_mirror(2.2)
		hud.set_alarm(true, "警告：能量回流失控")
		cam.add_shake(0.22, 12.0)


func _debug_enter_home(mode: String) -> void:
	var sp := HomeStage.BED_SIDE_POINT
	if mode == "evening":
		sp = HomeStage.LIVING_POINT
	elif mode == "night":
		sp = HomeStage.BED_SIDE_POINT
	elif mode == "morning":
		sp = HomeStage.BED_WAKE_POS
	_build_home(mode, sp, -13.0)
	if mode == "morning":
		_set_player_lying(true)
	hud.fade_to(0.0, 0.0)
	GameState.set_objective("起床，去客厅吃早饭" if mode == "morning" else ("晚饭时间" if mode == "evening" else "深夜 · 听门外的脚步声"))
	_unlock_player()


func _debug_enter_school(npcs: Array) -> void:
	current_stage = STAGE_SCHOOL
	school_npcs = npcs
	_clear_world()
	GameState.talk_count.clear()
	var st := ClassroomStage.new()
	st.name = "ClassroomStage"
	st.spawn_point = ClassroomStage.SEAT_POINT
	if day == 1:
		# 第一天调试入口：直接呈现「下课后」的教室（三位同学 + 星标 + 走动的同学）
		st.phase = "class"
	else:
		st.npc_filter = npcs.duplicate()
	stage_obj = st
	add_child(st)
	if day == 1:
		st.start_break()
		GameState.set_objective("去认识一下班里的同学（0/%d）" % npcs.size())
	else:
		GameState.set_objective("和同学们打个招呼（0/%d）" % npcs.size())
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -10.0)
	hud.fade_to(0.0, 0.0)
	_school_exit_armed = true
	_unlock_player()


func _debug_enter_rift(deep: bool) -> void:
	current_stage = STAGE_RIFT
	_clear_world()
	var st := RiftStage.new()
	st.name = "RiftStage"
	st.deep = deep
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -12.0)
	hud.fade_to(0.0, 0.0)
	if deep:
		st.show_boss()
		_rift_deep_step = 1
		GameState.set_objective("走向倒影·林昼")
	else:
		_rift_step = 1
		GameState.set_objective("向前走，清理裂隙里的镜屑")
	_unlock_player()


func _debug_start_battle(enc_id: String) -> void:
	if _auto_battle:
		battle.auto = true
	if enc_id == "boss":
		_debug_enter_rift(true)
		player.position.z = 1.0
		cam.snap()
		await _wait(0.25)
		_on_boss()
	elif enc_id == "rift_2":
		_debug_enter_rift(false)
		player.position.z = -1.2
		cam.snap()
		await _wait(0.25)
		_on_rift_battle2()
	else:
		_debug_enter_rift(false)
		player.position.z = 1.3
		cam.snap()
		await _wait(0.25)
		_on_rift_battle1()


func _debug_say_scene(scene_id: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	busy = true
	if player != null:
		player.locked = true
	joystick.enabled = false
	interact_btn.visible = false
	hud.set_prompt("")
	dialogue.play_scene(scene_id)


## 调试：重复对话确认流程自测（--stage=school --repeat-test）
## 第 1 次对话 → 第 2 次弹确认框并选「算了」（不应进入对话）→ 第 3 次弹框选「再聊一次」（应再次进入对话）
func _debug_repeat_test() -> void:
	dialogue.auto_play = true
	await _wait(0.4)
	var npc: Dictionary = stage_obj.npcs[0]
	var nid := str(npc.id)
	_talk_to(npc)
	await _wait_until(func() -> bool: return not busy, 30.0)
	print("REPEAT first talk_count=", int(GameState.talk_count.get(nid, 0)), " marker_left=", (stage_obj as ClassroomStage).has_npc_marker(nid))
	_talk_to(npc)
	await _wait(0.5)
	print("REPEAT second confirm_open=", confirm.is_open())
	confirm._on_answer(false)
	await _wait(0.3)
	print("REPEAT cancel busy=", busy, " dialogue_active=", dialogue.active, " talk_count=", int(GameState.talk_count.get(nid, 0)))
	_talk_to(npc)
	await _wait(0.5)
	print("REPEAT third confirm_open=", confirm.is_open())
	confirm._on_answer(true)
	await _wait_until(func() -> bool: return not busy, 30.0)
	print("REPEAT yes talk_count=", int(GameState.talk_count.get(nid, 0)), " dialogue_active=", dialogue.active, " confirm_open=", confirm.is_open())
	get_tree().quit()


## 调试：仅弹出确认框（截图用）
func _debug_show_confirm() -> void:
	await _wait(0.4)
	confirm.ask("已经和夏栀聊过了，\n确定还要继续对话吗？")


## 自动通关全流程（回归测试）：--flow
func debug_full_flow() -> void:
	dialogue.auto_play = true
	_auto_battle = true
	battle.auto = true
	show_title()
	await get_tree().create_timer(0.2).timeout
	var t0 := Time.get_ticks_msec()
	_on_start_pressed()
	await _wait_until(func() -> bool: return current_stage == STAGE_LAB_CORRIDOR and not busy and not player.locked, 40.0)
	print("FLOW stage=lab_corridor")
	await _wait(0.2)
	_goto_lab_room()
	await _wait_until(func() -> bool: return current_stage == STAGE_HOME and day == 1 and not busy and not player.locked, 120.0)
	print("FLOW stage=home(day1)")
	_play_home_livingroom()
	await _wait_until(func() -> bool: return bool(GameState.get_flag("home_livingroom_done", false)) and not busy, 40.0)
	_goto_school(1)
	await _wait_until(func() -> bool: return current_stage == STAGE_SCHOOL and day == 1 and not busy and not player.locked, 90.0)
	print("FLOW stage=school(day1)")
	await _flow_talk_all()
	_on_school_exit()
	await _wait_until(func() -> bool: return current_stage == STAGE_HOME and day == 2 and not busy and not player.locked, 90.0)
	print("FLOW stage=home(day2 morning)")
	_on_home_exit()
	await _wait_until(func() -> bool: return current_stage == STAGE_SCHOOL and day == 2 and not busy and not player.locked, 40.0)
	print("FLOW stage=school(day2)")
	await _flow_talk_all()
	_on_school_exit()
	await _wait_until(func() -> bool: return current_stage == STAGE_HOME and day == 2 and _home_bed_armed and not busy and not player.locked, 60.0)
	print("FLOW stage=home(day2 evening)")
	_on_home_bed()
	await _wait_until(func() -> bool: return current_stage == STAGE_RIFT and _rift_step == 1 and not busy and not player.locked, 90.0)
	print("FLOW stage=rift")
	_on_rift_battle1()
	await _wait_until(func() -> bool: return current_stage == STAGE_RIFT and _rift_step == 2 and not busy and not player.locked, 120.0)
	print("FLOW stage=rift_battle1_done")
	_on_rift_battle2()
	await _wait_until(func() -> bool: return current_stage == STAGE_RIFT and _rift_step == 4 and not busy and not player.locked, 120.0)
	print("FLOW stage=rift_battle2_done")
	_on_rift_exit()
	await _wait_until(func() -> bool: return current_stage == STAGE_HOME and day == 3 and not busy and not player.locked, 90.0)
	print("FLOW stage=home(day3 morning)")
	_on_home_exit()
	await _wait_until(func() -> bool: return current_stage == STAGE_SCHOOL and day == 3 and not busy and not player.locked, 40.0)
	print("FLOW stage=school(day3)")
	await _flow_talk_all()
	_on_school_exit()
	await _wait_until(func() -> bool: return current_stage == STAGE_RIFT and _rift_deep_step == 1 and not busy and not player.locked, 90.0)
	print("FLOW stage=rift_deep")
	_on_boss()
	await _wait_until(func() -> bool: return current_stage == STAGE_END and not busy, 200.0)
	print("FLOW_OK stage=", current_stage, " elapsed=%.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
	get_tree().quit()


func _flow_talk_all() -> void:
	for npc in stage_obj.npcs.duplicate():
		_talk_to(npc)
		await _wait_until(func() -> bool: return not busy, 60.0)
	await _wait(0.1)


# ================================================================ 新线：第一章 · 镜之门（v0.5/v0.6）
# 教室值日打扫 → 走廊偷听 → 社团教室镜门 → 镜中世界实时动作战斗教学 → 学姐赶到 → 镜中大厅 → 博士 → 队长 → 第二章待续

## 1. 教室 · 放学后打扫（第一天）
func _enter_classroom_clean() -> void:
	_clear_world()
	current_stage = STAGE_CLEAN
	busy = true
	var st := ClassroomCleanStage.new()
	st.name = "ClassroomCleanStage"
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	AudioManager.play_bgm(st.bgm, true, -12.0)
	await hud.fade_to(0.0, 0.5)
	await hud.title_card("第一章 · 镜之门", "第一天 · 放学后", 1.5)
	GameState.set_objective("打扫完教室，最后一个离开（走到前门）")
	await _play_dialogue("p_classroom")
	_unlock_player()


## 2. 走廊 · 偷听争吵
func _goto_corridor() -> void:
	_lock_player()
	AudioManager.play_sfx("door_open.ogg", -6.0)
	await hud.fade_to(1.0, 0.35)
	_clear_world()
	current_stage = STAGE_CORRIDOR
	var st := SchoolCorridorStage.new()
	st.name = "SchoolCorridorStage"
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	AudioManager.play_bgm(st.bgm, true, -12.0)
	await hud.fade_to(0.0, 0.5)
	GameState.set_objective("沿着走廊走（回家）")
	_unlock_player()


func _on_corridor_listen() -> void:
	if _corridor_listened:
		return
	_corridor_listened = true
	_lock_player()
	await _play_dialogue("p_corridor")
	var st := stage_obj as SchoolCorridorStage
	if st != null:
		st.open_club_door()
	AudioManager.play_sfx("door_open.ogg", -8.0)
	GameState.set_objective("推开社团活动室的门")
	_unlock_player()


## 3. 社团教室 · 镜门
func _goto_clubroom() -> void:
	_lock_player()
	AudioManager.play_sfx("door_open.ogg", -6.0)
	await hud.fade_to(1.0, 0.3)
	_clear_world()
	current_stage = STAGE_CLUBROOM
	var st := ClubroomStage.new()
	st.name = "ClubroomStage"
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	AudioManager.play_bgm(st.bgm, true, -12.0)
	await hud.fade_to(0.0, 0.45)
	GameState.set_objective("走近那面镜子")
	_unlock_player()


func _on_mirror_touch() -> void:
	_lock_player()
	await _play_dialogue("p_clubroom")
	AudioManager.play_sfx("mirror_open.ogg", -4.0)
	AudioManager.play_sfx("mirror_portal.ogg", -6.0)
	hud.flash(Color(0.8, 0.92, 1.0), 0.5)
	await _wait(0.35)
	await hud.fade_to(1.0, 0.4)
	_goto_arena()


## 4. 镜中世界 · 实时动作战斗教学
func _goto_arena() -> void:
	_clear_world()
	current_stage = STAGE_ARENA
	busy = true
	var st := MirrorArenaStage.new()
	st.name = "MirrorArenaStage"
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	AudioManager.play_bgm(st.bgm, true, -12.0)
	await hud.fade_to(0.0, 0.5)
	await hud.title_card("镜中世界", "第一章 · 镜之门", 1.2)
	GameState.set_objective("")
	await _play_dialogue("p_mirror_arrive")
	st.hide_weapon()
	_setup_combat(st)
	_unlock_player()
	st.combat.start_tutorial()


func _setup_combat(st: MirrorArenaStage) -> void:
	if st == null or st.combat == null:
		return
	st.combat.setup(player, action_hud, joystick, cam, st.walk_bounds)
	st.combat.auto = _auto_combat
	if not st.combat.tutorial_finished.is_connected(_on_arena_clear):
		st.combat.tutorial_finished.connect(_on_arena_clear)
	if not st.combat.player_died.is_connected(_on_arena_player_died):
		st.combat.player_died.connect(_on_arena_player_died)


func _on_arena_player_died() -> void:
	_lock_player()
	await hud.black_text("……被镜屑扑倒了。", 0.9)
	await hud.black_text("再来一次。", 0.6)
	_unlock_player()
	var st := stage_obj as MirrorArenaStage
	if st != null and st.combat != null:
		st.combat.restart_step()


func _on_arena_clear() -> void:
	if current_stage != STAGE_ARENA:
		return
	_lock_player()
	action_hud.set_active(false)
	var st := stage_obj as MirrorArenaStage
	if st == null:
		return
	await _wait(0.4)
	st.show_senpais()
	await _wait(0.35)
	await _play_dialogue("p_senpai_arrive")
	_goto_hall()


## 5. 镜中大厅（主城）
func _goto_hall() -> void:
	_lock_player()
	await hud.fade_to(1.0, 0.45)
	_clear_world()
	current_stage = STAGE_HALL
	var st := MirrorHallStage.new()
	st.name = "MirrorHallStage"
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	AudioManager.play_bgm(st.bgm, true, -12.0)
	await hud.fade_to(0.0, 0.55)
	await hud.title_card("镜中大厅", "镜界研究所", 1.4)
	await _play_dialogue("p_hall_arrive")
	_hall_doctor_armed = true
	GameState.set_objective("去见博士（走到主控台前）")
	_unlock_player()


func _on_hall_doctor() -> void:
	if not _hall_doctor_armed:
		return
	_hall_doctor_armed = false
	_lock_player()
	GameState.set_objective("")
	await _play_dialogue("p_hall_doctor")
	await _play_dialogue("p_hall_captain")
	await hud.title_card("第二章 · 正式生活", "双面生活，从这一刻开始", 1.6)
	await _show_chapter1_end()


func _show_chapter1_end() -> void:
	_lock_player()
	await hud.fade_to(1.0, 0.6)
	_clear_world()
	current_stage = STAGE_END
	joystick.visible = false
	joystick.enabled = false
	_show_end_screen("ch1")
	await hud.fade_to(0.0, 0.6)
	busy = false


func _show_chapter2_teaser() -> void:
	_clear_world()
	current_stage = STAGE_END
	joystick.visible = false
	joystick.enabled = false
	_show_end_screen("ch2")
	hud.fade_to(0.0, 0.3)


# ---------------------------------------------------------------- 新线调试入口

func _debug_enter_clean() -> void:
	_clear_world()
	current_stage = STAGE_CLEAN
	var st := ClassroomCleanStage.new()
	st.name = "ClassroomCleanStage"
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -13.0)
	hud.fade_to(0.0, 0.0)
	GameState.set_objective("打扫完教室，最后一个离开（走到前门）")
	_unlock_player()


func _debug_enter_corridor() -> void:
	_clear_world()
	current_stage = STAGE_CORRIDOR
	var st := SchoolCorridorStage.new()
	st.name = "SchoolCorridorStage"
	stage_obj = st
	add_child(st)
	_setup_player(st, Vector3(0.0, 0.0, -3.4), st.player_model)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -13.0)
	hud.fade_to(0.0, 0.0)
	GameState.set_objective("沿着走廊走（回家）")
	_unlock_player()


func _debug_enter_clubroom() -> void:
	_clear_world()
	current_stage = STAGE_CLUBROOM
	var st := ClubroomStage.new()
	st.name = "ClubroomStage"
	stage_obj = st
	add_child(st)
	_setup_player(st, Vector3(0.0, 0.0, 0.3), st.player_model)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -13.0)
	hud.fade_to(0.0, 0.0)
	GameState.set_objective("走近那面镜子")
	_unlock_player()


func _debug_enter_arena() -> void:
	_clear_world()
	current_stage = STAGE_ARENA
	var st := MirrorArenaStage.new()
	st.name = "MirrorArenaStage"
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -13.0)
	hud.fade_to(0.0, 0.0)
	GameState.set_objective("")
	_setup_combat(st)
	_unlock_player()
	st.combat.start_tutorial()
	if not _auto_combat:
		st.combat._enter_step(2)


func _debug_enter_hall() -> void:
	_clear_world()
	current_stage = STAGE_HALL
	var st := MirrorHallStage.new()
	st.name = "MirrorHallStage"
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -13.0)
	hud.fade_to(0.0, 0.0)
	_hall_doctor_armed = true
	GameState.set_objective("去见博士（走到主控台前）")
	_unlock_player()


## 新线关键流程自动回归（开发侧自测）：--flow-new（自动对白 + 自动战斗）
func debug_full_flow_new() -> void:
	dialogue.auto_play = true
	_auto_combat = true
	show_title()
	await get_tree().create_timer(0.2).timeout
	var t0 := Time.get_ticks_msec()
	_on_chapter_selected(4)
	await _wait_until(func() -> bool: return current_stage == STAGE_CLEAN and not busy and not player.locked, 40.0)
	print("FLOW-NEW stage=classroom")
	_goto_corridor()
	await _wait_until(func() -> bool: return current_stage == STAGE_CORRIDOR and not busy and not player.locked, 30.0)
	print("FLOW-NEW stage=corridor")
	_on_corridor_listen()
	await _wait_until(func() -> bool: return _corridor_listened and not busy and not player.locked, 50.0)
	print("FLOW-NEW stage=corridor_listened")
	_goto_clubroom()
	await _wait_until(func() -> bool: return current_stage == STAGE_CLUBROOM and not busy and not player.locked, 30.0)
	print("FLOW-NEW stage=clubroom")
	_on_mirror_touch()
	await _wait_until(func() -> bool: return current_stage == STAGE_ARENA and not busy and not player.locked, 50.0)
	print("FLOW-NEW stage=arena")
	await _wait_until(func() -> bool: return current_stage == STAGE_HALL and not busy and not player.locked, 120.0)
	print("FLOW-NEW stage=hall")
	_on_hall_doctor()
	await _wait_until(func() -> bool: return current_stage == STAGE_END and not busy, 90.0)
	print("FLOW_NEW_OK stage=", current_stage, " elapsed=%.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
	get_tree().quit()
