extends Node3D
## 《破裂的世界》移动版主流程控制器（v0.5 · 剧情重置：严格按作者口述）
## 第一章 · 镜之门（第一天）：教室放学打扫 → 走廊偷听争吵 → 社团教室镜门 → 意外进入镜中世界
##   → 随手捡起铁管 → 实时动作战斗教学（挥刀 / 震刀 / 攻击范围判定）→ 两位学姐赶到震惊
##   → 镜中大厅（主城：电脑 / 显示器 / 主控台 / 博士）→ 博士介绍并邀请当队长 → 第二章 · 正式生活（待续）

const STAGE_TITLE := "title"
const STAGE_CLASSROOM := "classroom"
const STAGE_CORRIDOR := "corridor"
const STAGE_CLUBROOM := "clubroom"
const STAGE_ARENA := "arena"
const STAGE_HALL := "hall"
const STAGE_END := "end"

const FONT_PATH := "res://assets/fonts/fusion-pixel-12px-zh_hans.woff2"

var current_stage := ""
var busy := false
var stage_obj: StageBase = null
var player: PlayerController = null
var cam: CameraRig = null
var hud: HudUI = null
var dialogue: DialogueUI = null
var action_hud: ActionHUD = null
var joystick: TouchJoystick = null
var ui_world: CanvasLayer = null
var title_layer: CanvasLayer = null
var end_layer: CanvasLayer = null

var _frame := 0
var _font: Font = null

# 流程状态
var _corridor_listened := false
var _hall_doctor_armed := false

# 调试 / 截图参数
var _shot_path := ""
var _shot_frames := 45
var _shot_done := false
var _auto_advance := 0
var _debug_stage := ""
var _debug_say := ""
var _debug_flow := false
var _debug_chapter := -1
var _auto_combat := false
var _stop_at_choice := false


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
		elif a == "--auto-combat":
			_auto_combat = true
		elif a == "--stop-choice":
			_stop_at_choice = true
		elif a.begins_with("--chapter="):
			_debug_chapter = int(a.substr(10))

	_build_ui()
	cam = CameraRig.new()
	cam.name = "CameraRig"
	add_child(cam)

	if _debug_flow:
		debug_full_flow()
		return
	if _debug_chapter >= 0:
		show_title()
		await get_tree().process_frame
		await get_tree().process_frame
		_on_chapter_selected(_debug_chapter)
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


# ---------------------------------------------------------------- 标题 / 章节选择 / 结束画面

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
	_make_label(root, "破裂的世界", Vector2(0, 150), 96, Color(0.95, 0.97, 1.0))
	_make_label(root, "第一章 · 镜之门　｜　双面生活的开始", Vector2(0, 276), 26, Color(0.7, 0.82, 1.0))
	_make_label(root, "—— 选择章节开始 ——", Vector2(0, 330), 24, Color(1.0, 0.92, 0.62))
	var chapters := [
		["第一章 · 镜之门　｜　第一天 · 放学后", 0],
		["第二章 · 正式生活　｜　待续", 1],
	]
	for i in chapters.size():
		var btn := _make_button(root, str(chapters[i][0]), Vector2(280, 392 + i * 86), Vector2(720, 66), 26)
		btn.pressed.connect(_on_chapter_selected.bind(int(chapters[i][1])))
	_make_label(root, "移动版 v0.5 ｜ 2026-12-19 ｜ 720P 横屏", Vector2(0, 678), 18, Color(0.55, 0.6, 0.7))


func _free_title_screen() -> void:
	if title_layer != null:
		title_layer.queue_free()
		title_layer = null


func _on_chapter_selected(idx: int) -> void:
	if busy or current_stage != STAGE_TITLE:
		return
	busy = true
	AudioManager.play_sfx("ui_confirm.ogg", -8.0)
	_free_title_screen()
	await hud.fade_to(1.0, 0.35)
	busy = false
	GameState.reset()
	if idx == 1:
		_show_chapter2_teaser()
	else:
		_start_chapter1()


func _start_chapter1() -> void:
	_enter_classroom_clean()


func _show_chapter2_teaser() -> void:
	_clear_world()
	current_stage = STAGE_END
	joystick.visible = false
	joystick.enabled = false
	_show_end_screen(true)
	hud.fade_to(0.0, 0.3)


func _show_end_screen(teaser: bool) -> void:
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
	if teaser:
		_make_label(root, "第二章 · 正式生活", Vector2(0, 150), 80, Color(1, 1, 1))
		_make_label(root, "待 续", Vector2(0, 286), 40, Color(1.0, 0.9, 0.6))
		_make_label(root, "林昼成为了镜界研究所的队长。", Vector2(0, 372), 28, Color(0.84, 0.9, 1.0))
		_make_label(root, "后续剧情等待作者补充。", Vector2(0, 418), 24, Color(0.7, 0.76, 0.88))
	else:
		_make_label(root, "第 一 章 · 完", Vector2(0, 120), 84, Color(1, 1, 1))
		_make_label(root, "林昼成为了镜界研究所的队长。", Vector2(0, 250), 32, Color(0.86, 0.92, 1.0))
		_make_label(root, "白天是学生，放学后是队长——双面生活，从这一刻开始。", Vector2(0, 306), 26, Color(0.76, 0.84, 0.98))
		_make_label(root, "第二章 · 正式生活　待续", Vector2(0, 384), 28, Color(1.0, 0.9, 0.62))
		_make_label(root, "感谢游玩《破裂的世界》移动版 v0.5", Vector2(0, 440), 20, Color(0.6, 0.66, 0.78))
	var btn := _make_button(root, "返回标题", Vector2(540, 516), Vector2(200, 64), 26)
	btn.pressed.connect(_on_restart_pressed)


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
	AudioManager.play_bgm("bgm_menu.ogg", true, -10.0)
	hud.fade_to(0.0, 0.3)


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
	_corridor_listened = false
	_hall_doctor_armed = false
	if action_hud != null:
		action_hud.set_active(false)
	GameState.set_objective("")
	if hud != null:
		hud.set_prompt("")


func _setup_player(st: StageBase, spawn: Vector3) -> void:
	player = PlayerController.new()
	player.name = "Player"
	add_child(player)
	player.joystick = joystick
	player.setup(st.player_model, spawn, st.walk_bounds, st.obstacles)
	if player.model != null:
		player.model.rotation_degrees = Vector3(0.0, 180.0, 0.0)   # 默认面向北（屏幕上方）
	cam.offset = st.cam_offset if st.cam_offset != Vector3.ZERO else CameraRig.DEFAULT_OFFSET
	cam.look_offset = st.cam_look_offset if st.cam_look_offset != Vector3.ZERO else CameraRig.DEFAULT_LOOK_OFFSET
	cam.target = st.cam_anchor if st.cam_anchor != null else player
	cam.snap()


func _show_gameplay_ui() -> void:
	joystick.visible = true
	joystick.enabled = true
	joystick.reset()


func _lock_player() -> void:
	busy = true
	if player != null:
		player.locked = true
	joystick.enabled = false
	joystick.reset()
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


# ---------------------------------------------------------------- 第一章 · 镜之门

## 1. 教室 · 放学后打扫（第一天）
func _enter_classroom_clean() -> void:
	_clear_world()
	current_stage = STAGE_CLASSROOM
	busy = true
	var st := ClassroomStage.new()
	st.name = "ClassroomStage"
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point)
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
	_setup_player(st, st.spawn_point)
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
	_setup_player(st, st.spawn_point)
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
	_setup_player(st, st.spawn_point)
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
	_setup_player(st, st.spawn_point)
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
	await _show_final_end()


func _show_final_end() -> void:
	_lock_player()
	await hud.fade_to(1.0, 0.6)
	_clear_world()
	current_stage = STAGE_END
	joystick.visible = false
	joystick.enabled = false
	_show_end_screen(false)
	await hud.fade_to(0.0, 0.6)
	busy = false


# ---------------------------------------------------------------- 每帧 / 输入

func _check_triggers() -> void:
	if stage_obj == null or player == null or busy or dialogue.active:
		return
	match current_stage:
		STAGE_CLASSROOM:
			if player.position.distance_to(ClassroomStage.DOOR_POINT) < 1.15:
				_goto_corridor()
		STAGE_CORRIDOR:
			if not _corridor_listened and player.position.z < SchoolCorridorStage.LISTEN_Z:
				_on_corridor_listen()
			elif _corridor_listened and player.position.z < SchoolCorridorStage.ENTER_Z:
				_goto_clubroom()
		STAGE_CLUBROOM:
			if player.position.distance_to(ClubroomStage.MIRROR_POS) < ClubroomStage.TOUCH_DIST:
				_on_mirror_touch()
		STAGE_HALL:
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
			if not _stop_at_choice:
				dialogue.choose_first()
				_auto_advance -= 1
		else:
			dialogue.advance()
			_auto_advance -= 1
	_check_triggers()
	# 对话/过场期间隐藏摇杆
	var want_joy := joystick.enabled and not dialogue.active
	if joystick.visible != want_joy:
		joystick.visible = want_joy


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if current_stage == STAGE_TITLE:
			if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E, KEY_1, KEY_KP_1]:
				_on_chapter_selected(0)
			elif event.keycode in [KEY_2, KEY_KP_2]:
				_on_chapter_selected(1)
		elif current_stage == STAGE_END and event.keycode in [KEY_ENTER, KEY_SPACE, KEY_R]:
			_on_restart_pressed()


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


func _on_dialogue_line(speaker: String) -> void:
	if stage_obj == null or player == null:
		return
	var prig := _player_rig()
	if speaker == "__choice__" or speaker == "narration" or speaker == "":
		_clear_dialogue_focus()
		return
	var srig := _npc_rig(speaker)
	if srig != null:
		for r in _all_rigs():
			r.clear_look()
			r.talking = false
		if prig != null:
			prig.set_look(srig)
		srig.set_look(prig)
		srig.talking = true
	elif prig != null:
		# 玩家台词（或画外音）：玩家面向最近的 NPC 做手势
		var best: CharacterRig = null
		var bd := 6.0
		for npc in stage_obj.npcs:
			var d: float = player.position.distance_to(npc.pos)
			if d < bd:
				bd = d
				best = npc.get("rig") as CharacterRig
		for r in _all_rigs():
			r.clear_look()
			r.talking = false
		if best != null:
			prig.set_look(best)
		prig.talking = true


# ---------------------------------------------------------------- 调试 / 自动测试

func _debug_jump(stage_id: String) -> void:
	match stage_id:
		"title":
			show_title()
		"classroom":
			_debug_enter_classroom()
		"corridor":
			_debug_enter_corridor()
		"clubroom":
			_debug_enter_clubroom()
		"arena":
			_debug_enter_arena()
		"hall":
			_debug_enter_hall()
		"end":
			_clear_world()
			current_stage = STAGE_END
			joystick.visible = false
			hud.fade_to(0.0, 0.0)
			_show_end_screen(false)


func _debug_enter_classroom() -> void:
	_clear_world()
	current_stage = STAGE_CLASSROOM
	var st := ClassroomStage.new()
	st.name = "ClassroomStage"
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point)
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
	_setup_player(st, Vector3(0.0, 0.0, -3.4))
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
	_setup_player(st, Vector3(0.0, 0.0, 0.3))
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
	_setup_player(st, st.spawn_point)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -13.0)
	hud.fade_to(0.0, 0.0)
	GameState.set_objective("")
	_setup_combat(st)
	_unlock_player()
	st.combat.start_tutorial()
	if not _auto_combat:
		# 调试截图：直接进入第 2 步（两只镜屑，会蓄力扑击）
		st.combat._enter_step(2)


func _debug_enter_hall() -> void:
	_clear_world()
	current_stage = STAGE_HALL
	var st := MirrorHallStage.new()
	st.name = "MirrorHallStage"
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -13.0)
	hud.fade_to(0.0, 0.0)
	_hall_doctor_armed = true
	GameState.set_objective("去见博士（走到主控台前）")
	_unlock_player()


func _debug_say_scene(scene_id: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	busy = true
	if player != null:
		player.locked = true
	joystick.enabled = false
	hud.set_prompt("")
	dialogue.play_scene(scene_id)


## 关键流程自动回归（开发侧自测用）：--flow --auto-combat（对话自动推进 + 战斗自动游玩）
func debug_full_flow() -> void:
	dialogue.auto_play = true
	_auto_combat = true
	show_title()
	await get_tree().create_timer(0.2).timeout
	var t0 := Time.get_ticks_msec()
	_on_chapter_selected(0)
	await _wait_until(func() -> bool: return current_stage == STAGE_CLASSROOM and not busy and not player.locked, 40.0)
	print("FLOW stage=classroom")
	_goto_corridor()
	await _wait_until(func() -> bool: return current_stage == STAGE_CORRIDOR and not busy and not player.locked, 30.0)
	print("FLOW stage=corridor")
	_on_corridor_listen()
	await _wait_until(func() -> bool: return _corridor_listened and not busy and not player.locked, 50.0)
	print("FLOW stage=corridor_listened")
	_goto_clubroom()
	await _wait_until(func() -> bool: return current_stage == STAGE_CLUBROOM and not busy and not player.locked, 30.0)
	print("FLOW stage=clubroom")
	_on_mirror_touch()
	await _wait_until(func() -> bool: return current_stage == STAGE_ARENA and not busy and not player.locked, 50.0)
	print("FLOW stage=arena")
	await _wait_until(func() -> bool: return current_stage == STAGE_HALL and not busy and not player.locked, 120.0)
	print("FLOW stage=hall")
	_on_hall_doctor()
	await _wait_until(func() -> bool: return current_stage == STAGE_END and not busy, 90.0)
	print("FLOW_OK stage=", current_stage, " elapsed=%.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
	get_tree().quit()
