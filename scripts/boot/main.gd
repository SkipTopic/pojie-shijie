extends Node3D
## 《破裂的世界》移动版主流程控制器
## 流程：标题 → 序章·实验室通道 → 三号镜室（实验/事故/黑屏）→ 七年后·家 → 第一天·学校 → 结束

const STAGE_TITLE := "title"
const STAGE_LAB_CORRIDOR := "lab_corridor"
const STAGE_LAB_ROOM := "lab_room"
const STAGE_HOME := "home"
const STAGE_SCHOOL := "school"
const STAGE_END := "end"

const FONT_PATH := "res://assets/fonts/fusion-pixel-12px-zh_hans.woff2"
const SCHOOL_NPCS := ["xia_zhi", "gu_qinglan", "chen_li"]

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

var _near_npc: Dictionary = {}
var _frame := 0
var _font: Font = null

# 调试 / 截图参数
var _shot_path := ""
var _shot_frames := 45
var _shot_done := false
var _auto_advance := 0
var _debug_stage := ""
var _debug_say := ""
var _debug_flow := false
var _stop_at_choice := false
var _auto_walk := 0


func _ready() -> void:
	_font = load(FONT_PATH)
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
		elif a == "--flow":
			_debug_flow = true
		elif a == "--stop-choice":
			_stop_at_choice = true
		elif a == "--autowalk":
			_auto_walk = 1
		elif a == "--autowalk=back":
			_auto_walk = -1

	_build_ui()
	cam = CameraRig.new()
	cam.name = "CameraRig"
	add_child(cam)

	if _debug_flow:
		debug_full_flow()
		return
	if _debug_stage != "":
		_debug_jump(_debug_stage)
		if _debug_say != "":
			_debug_say_scene(_debug_say)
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
	root.gui_input.connect(_on_title_gui_input)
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
	_make_label(root, "破裂的世界", Vector2(0, 190), 96, Color(0.95, 0.97, 1.0))
	_make_label(root, "序章 · 镜界研究所　｜　第一天", Vector2(0, 318), 30, Color(0.7, 0.82, 1.0))
	_make_label(root, "—— 点击屏幕开始 ——", Vector2(0, 470), 28, Color(1.0, 0.92, 0.62))
	_make_label(root, "移动版 v0.1 ｜ 2026-12-19 ｜ 720P 横屏", Vector2(0, 668), 18, Color(0.55, 0.6, 0.7))


func _free_title_screen() -> void:
	if title_layer != null:
		title_layer.queue_free()
		title_layer = null


func _on_title_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_on_start_pressed()


func _show_end_screen() -> void:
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
	_make_label(root, "序 章 完", Vector2(0, 150), 84, Color(1, 1, 1))
	_make_label(root, "双面生活，才刚刚开始。", Vector2(0, 282), 32, Color(0.82, 0.9, 1.0))
	_make_label(root, "感谢试玩《破裂的世界》移动版 v0.1", Vector2(0, 356), 24, Color(0.72, 0.76, 0.86))
	_make_label(root, "—— 七年前的事故，与七年后的第一天 ——", Vector2(0, 400), 20, Color(0.5, 0.56, 0.68))
	var btn := Button.new()
	btn.text = "重新开始"
	btn.position = Vector2(540, 500)
	btn.size = Vector2(200, 64)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_override("font", _font)
	btn.add_theme_font_size_override("font_size", 26)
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
	btn.pressed.connect(_on_restart_pressed)
	root.add_child(btn)


func _free_end_screen() -> void:
	if end_layer != null:
		end_layer.queue_free()
		end_layer = null


func show_title() -> void:
	current_stage = STAGE_TITLE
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
	if busy or current_stage != STAGE_TITLE:
		return
	busy = true
	AudioManager.play_sfx("ui_confirm.ogg", -8.0)
	_free_title_screen()
	await hud.fade_to(1.0, 0.35)
	busy = false
	_enter_lab_corridor(false)


func _on_restart_pressed() -> void:
	if busy:
		return
	busy = true
	AudioManager.play_sfx("ui_confirm.ogg", -8.0)
	_free_end_screen()
	await hud.fade_to(1.0, 0.3)
	busy = false
	GameState.reset()
	show_title()


# ---------------------------------------------------------------- 世界管理

func _clear_world() -> void:
	if stage_obj != null:
		stage_obj.queue_free()
		stage_obj = null
	if player != null:
		player.queue_free()
		player = null
	if cam != null:
		cam.target = null
	_near_npc = {}
	GameState.set_objective("")
	hud.set_alarm(false)
	interact_btn.visible = false


func _setup_player(st: StageBase, spawn: Vector3, model_path: String) -> void:
	player = PlayerController.new()
	player.name = "Player"
	add_child(player)
	player.joystick = joystick
	player.setup(model_path, spawn, st.walk_bounds, st.obstacles)
	if player.model != null:
		player.model.rotation_degrees = Vector3(0, 180.0, 0)
	cam.offset = st.cam_offset if st.cam_offset != Vector3.ZERO else CameraRig.DEFAULT_OFFSET
	cam.look_offset = st.cam_look_offset if st.cam_look_offset != Vector3.ZERO else CameraRig.DEFAULT_LOOK_OFFSET
	cam.target = player
	cam.snap()


func _show_gameplay_ui() -> void:
	joystick.visible = true
	joystick.enabled = true
	joystick.reset()
	interact_btn.visible = false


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
		player.locked = false
		busy = false
		return
	player.locked = true
	joystick.enabled = false
	await hud.title_card("序章 · 镜界研究所", "七年前 · 实验当晚", 1.5)
	await _play_dialogue("lab_broadcast")
	GameState.set_objective("前往通道尽头的三号镜室（可先和研究员交谈）")
	player.locked = false
	joystick.enabled = true
	busy = false


# ---------------------------------------------------------------- 阶段 2：三号镜室 + 事故

func _goto_lab_room() -> void:
	busy = true
	player.locked = true
	joystick.enabled = false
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
	_enter_home(true, false)


# ---------------------------------------------------------------- 阶段 3：家

func _enter_home(from_black: bool, skip_intro: bool) -> void:
	current_stage = STAGE_HOME
	busy = true
	_clear_world()
	GameState.set_objective("起床，去客厅吃早饭")
	var st := HomeStage.new()
	st.name = "HomeStage"
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	AudioManager.play_bgm(st.bgm, true, -12.0)
	await hud.fade_to(0.0, 0.6)
	if skip_intro:
		GameState.set_flag("home_morning_done")
		player.locked = false
		joystick.enabled = true
		busy = false
		return
	await hud.title_card("林昼的家", "开学第一天 · 清晨", 1.4)
	await _play_dialogue("home_morning")
	GameState.set_flag("home_morning_done")
	GameState.set_objective("去客厅吃早饭，然后出门")
	player.locked = false
	joystick.enabled = true
	busy = false


func _play_home_livingroom() -> void:
	busy = true
	player.locked = true
	joystick.enabled = false
	await _play_dialogue("home_livingroom")
	GameState.set_flag("home_livingroom_done")
	GameState.set_objective("从玄关出门，去学校")
	player.locked = false
	joystick.enabled = true
	busy = false


# ---------------------------------------------------------------- 阶段 4：学校

func _goto_school() -> void:
	busy = true
	player.locked = true
	joystick.enabled = false
	AudioManager.play_sfx("door_open.ogg", -6.0)
	await hud.fade_to(1.0, 0.4)
	_clear_world()
	current_stage = STAGE_SCHOOL
	GameState.talk_count.clear()
	GameState.set_objective("和同学们打个招呼（0/3）")
	var st := SchoolStage.new()
	st.name = "SchoolStage"
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	AudioManager.play_bgm(st.bgm, true, -10.0)
	await hud.fade_to(0.0, 0.5)
	await hud.title_card("第一天 · 临江二中", "新学期，新学校", 1.4)
	player.locked = false
	joystick.enabled = true
	busy = false


func _school_talked_count() -> int:
	var n := 0
	for id in SCHOOL_NPCS:
		if GameState.talked(id):
			n += 1
	return n


# ---------------------------------------------------------------- 阶段 5：结束

func _goto_end() -> void:
	busy = true
	player.locked = true
	joystick.enabled = false
	interact_btn.visible = false
	hud.set_prompt("")
	AudioManager.play_sfx("door_open.ogg", -6.0)
	# 走进教学楼 → 放学收尾旁白 → 结束画面
	await _play_dialogue("school_end")
	await hud.fade_to(1.0, 0.5)
	_clear_world()
	current_stage = STAGE_END
	joystick.visible = false
	_show_end_screen()
	await hud.fade_to(0.0, 0.5)
	busy = false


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
			match id:
				"xia_zhi":
					return "school_xiazhi"
				"gu_qinglan":
					return "school_guqinglan"
				"chen_li":
					return "school_chenli"
		STAGE_HOME:
			if not bool(GameState.get_flag("home_livingroom_done", false)):
				return "home_livingroom"
	return ""


func _on_interact_pressed() -> void:
	if busy or dialogue.active or _near_npc.is_empty():
		return
	_talk_to(_near_npc)


func _talk_to(npc: Dictionary) -> void:
	busy = true
	player.locked = true
	joystick.enabled = false
	hud.set_prompt("")
	interact_btn.visible = false
	AudioManager.play_sfx("ui_click.ogg", -10.0)
	var scene_id := _dialogue_for_npc(str(npc.id))
	if scene_id != "":
		await _play_dialogue(scene_id)
	GameState.add_talk(str(npc.id))
	_after_talk(str(npc.id))
	busy = false
	player.locked = false
	joystick.enabled = true


func _after_talk(id: String) -> void:
	if current_stage == STAGE_HOME:
		if not bool(GameState.get_flag("home_livingroom_done", false)):
			GameState.set_flag("home_livingroom_done")
			GameState.set_objective("从玄关出门，去学校")
	elif current_stage == STAGE_SCHOOL:
		var n := _school_talked_count()
		if n >= 3:
			GameState.set_objective("走进教学楼，去教室上课")
		else:
			GameState.set_objective("和同学们打个招呼（%d/3）" % n)


func _update_near_npc() -> void:
	if stage_obj == null or player == null or busy or dialogue.active or current_stage == STAGE_END or current_stage == STAGE_TITLE:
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
	if stage_obj == null or player == null or busy or dialogue.active:
		return
	if current_stage == STAGE_LAB_CORRIDOR:
		if player.position.z < stage_obj.exit_z:
			_goto_lab_room()
	elif current_stage == STAGE_HOME:
		if not bool(GameState.get_flag("home_livingroom_done", false)):
			if player.position.z < stage_obj.living_trigger_z:
				_play_home_livingroom()
		else:
			if player.position.distance_to(stage_obj.exit_pos) < 1.25:
				_goto_school()
	elif current_stage == STAGE_SCHOOL:
		if _school_talked_count() >= 3 and player.position.distance_to(stage_obj.door_pos) < 1.35:
			_goto_end()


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
	# 对话/过场期间隐藏摇杆（避免禁用状态下的圆环露在对话框上方）
	var want_joy := joystick.enabled and not dialogue.active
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
		if current_stage == STAGE_TITLE and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E]:
			_on_start_pressed()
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
			_enter_home(false, true)
		"school":
			_debug_enter_school()
		"end":
			_clear_world()
			current_stage = STAGE_END
			joystick.visible = false
			hud.fade_to(0.0, 0.0)
			_show_end_screen()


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


func _debug_enter_school() -> void:
	current_stage = STAGE_SCHOOL
	_clear_world()
	GameState.talk_count.clear()
	GameState.set_objective("和同学们打个招呼（0/3）")
	var st := SchoolStage.new()
	st.name = "SchoolStage"
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -10.0)
	hud.fade_to(0.0, 0.0)
	player.locked = false
	busy = false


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


## 自动通关全流程（用于回归测试）：需带 --flow 参数运行
func debug_full_flow() -> void:
	dialogue.auto_play = true
	show_title()  # 必须先进入标题状态，_on_start_pressed 才会响应
	await get_tree().create_timer(0.2).timeout
	var t0 := Time.get_ticks_msec()
	_on_start_pressed()
	await _wait_until(func() -> bool: return current_stage == STAGE_LAB_CORRIDOR and not busy and not player.locked, 40.0)
	print("FLOW stage=lab_corridor")
	await _wait(0.3)
	_goto_lab_room()
	await _wait_until(func() -> bool: return current_stage == STAGE_HOME and not busy, 120.0)
	print("FLOW stage=home")
	await _wait_until(func() -> bool: return not busy and not player.locked, 20.0)
	_play_home_livingroom()
	await _wait_until(func() -> bool: return bool(GameState.get_flag("home_livingroom_done", false)) and not busy, 30.0)
	_goto_school()
	await _wait_until(func() -> bool: return current_stage == STAGE_SCHOOL and not busy and not player.locked, 30.0)
	print("FLOW stage=school")
	for npc in stage_obj.npcs.duplicate():
		_talk_to(npc)
		await _wait_until(func() -> bool: return not busy, 40.0)
	await _wait_until(func() -> bool: return not busy, 10.0)
	_goto_end()
	await _wait_until(func() -> bool: return current_stage == STAGE_END and not busy, 20.0)
	print("FLOW_OK stage=", current_stage, " elapsed=%.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
	get_tree().quit()
