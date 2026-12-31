extends Node3D
## 《破裂的世界》移动版主流程控制器（v0.7 · 合并为一条主线）
## 一条线：序章·镜界研究所（七年前实验室事故，操作许闻）→「七年后」→ 第一天·临江二中（家清晨醒来 → 客厅 → 出门 →
##   教室：陈立介绍转学生 / 数学课 / 下课 / 认识夏栀·顾清岚·周航 → 放学）→ 放学后被留下值日打扫、最后一个走 →
##   走廊偷听两位学姐争吵 → 社团教室镜门 → 镜中世界（捡铁管 → 实时动作战斗教学）→ 学姐赶到 → 镜中大厅 → 博士介绍并邀请当队长 →
##   第二章 · 正式生活（待续）
## 地图场景：scenes/maps/*.tscn（一个地图一个场景，可在 Godot 编辑器里直接打开查看/编辑）

const STAGE_TITLE := "title"
const STAGE_LAB_ENTRANCE := "lab_entrance"
const STAGE_LAB_CORRIDOR := "lab_corridor"
const STAGE_LAB_ROOM := "lab_room"
const STAGE_HOME := "home"
const STAGE_SCHOOL := "school"
const STAGE_CLEAN := "clean_classroom"
const STAGE_CORRIDOR := "corridor"
const STAGE_SCHOOL_ZONE := "school_zone"
const STAGE_CLUBROOM := "clubroom"
const STAGE_ARENA := "arena"
const STAGE_HALL := "hall"
const STAGE_FLOOR1 := "floor1"
const STAGE_DUNGEON := "dungeon"
const STAGE_STORY := "story"
const STAGE_DAILY := "daily"
const STAGE_TOWN_LIFE := "town_life"
const STAGE_END := "end"

const FONT_PATH := "res://assets/fonts/fusion-pixel-12px-zh_hans.woff2"
const SCHOOL_DAY1 := ["xia_zhi", "gu_qinglan", "zhou_hang"]
const RIDE_JAM_CHANCE := 0.35   # 去上学的路上随机堵车概率（固定剧情/日常车聊之后）
const SeasonOutfit := preload("res://scripts/systems/season_outfit.gd")
const TeammateSkillsScript := preload("res://scripts/systems/teammate_skills.gd")

## 地图场景表（一个地图 = 一个 .tscn，位于 scenes/maps/）
const MAP_SCENES := {
	"lab_entrance": "res://scenes/maps/lab_entrance.tscn",
	"lab_corridor": "res://scenes/maps/lab_corridor.tscn",
	"lab_room": "res://scenes/maps/lab_room.tscn",
	"home": "res://scenes/maps/home.tscn",
	"classroom": "res://scenes/maps/classroom.tscn",
	"classroom_clean": "res://scenes/maps/classroom_clean.tscn",
	"school_corridor": "res://scenes/maps/school_corridor.tscn",
	"clubroom": "res://scenes/maps/clubroom.tscn",
	"mirror_arena": "res://scenes/maps/mirror_arena.tscn",
	"mirror_hall": "res://scenes/maps/mirror_hall.tscn",
	"mirror_floor1": "res://scenes/maps/mirror_floor1.tscn",
	"mirror_dungeon": "res://scenes/maps/mirror_dungeon.tscn",
	# 学校 1 楼分区（手绘 8 分区 + 中间花园，一个分区一个场景）
	"school_1f_southmost": "res://scenes/maps/school_1f_southmost.tscn",
	"school_1f_south": "res://scenes/maps/school_1f_south.tscn",
	"school_1f_mid": "res://scenes/maps/school_1f_mid.tscn",
	"school_1f_office": "res://scenes/maps/school_1f_office.tscn",
	"school_1f_north": "res://scenes/maps/school_1f_north.tscn",
	"school_1f_east_upper": "res://scenes/maps/school_1f_east_upper.tscn",
	"school_1f_east_lower": "res://scenes/maps/school_1f_east_lower.tscn",
	"school_1f_clubs": "res://scenes/maps/school_1f_clubs.tscn",
	"school_1f_garden": "res://scenes/maps/school_1f_garden.tscn",
	# 五卷主线（3/2–11/9）新增剧情地图（StoryLocationStage）
	"car": "res://scenes/maps/car.tscn",
	"school_ride": "res://scenes/maps/school_ride.tscn",
	"old_school": "res://scenes/maps/old_school.tscn",
	"old_school_basement": "res://scenes/maps/old_school_basement.tscn",
	"hospital": "res://scenes/maps/hospital.tscn",
	"river_park": "res://scenes/maps/river_park.tscn",
	"graveyard": "res://scenes/maps/graveyard.tscn",
	"qingshi_du": "res://scenes/maps/qingshi_du.tscn",
	"repair_shop": "res://scenes/maps/repair_shop.tscn",
	"auditorium": "res://scenes/maps/auditorium.tscn",
	"school_gate": "res://scenes/maps/school_gate.tscn",
	"school_office": "res://scenes/maps/school_office.tscn",
	"street_shop": "res://scenes/maps/street_shop.tscn",
	"mirror_lake": "res://scenes/maps/mirror_lake.tscn",
	# 城镇生活场景（v1.1：TownLifeStage，可自由移动探索 + NPC 日期对话）
	"town_supermarket": "res://scenes/maps/town_supermarket.tscn",
	"town_plaza": "res://scenes/maps/town_plaza.tscn",
	"town_park": "res://scenes/maps/town_park.tscn",
	"school_walk": "res://scenes/maps/school_walk.tscn",
}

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
var title_menu: TitleMenu = null
var end_layer: CanvasLayer = null
var confirm: ConfirmDialog = null
var action_hud: ActionHUD = null
var top_menu: TopMenu = null
var affection_toast: AffectionToast = null
var floor_select_panel: FloorSelectPanel = null
var settings_panel: SettingsPanel = null
var backpack_panel: BackpackPanel = null
var status_panel: StatusPanel = null
var status_hub: StatusHubPanel = null
var weapon_panel: WeaponPanel = null
var social_panel: SocialPanel = null
var teammate_panel: TeammatePanel = null
var skills_panel: SkillsPanel = null
var compendium_panel: CompendiumPanel = null
var _active_panel := ""
var _hub_sub := ""
var _all_panels: Array = []   # v2.7：统一面板注册表（传送/回标题时统一关闭，避免手写清单遗漏）
var _end_mode := "ch1"

var day := 1
var school_npcs: Array = SCHOOL_DAY1
var _near_npc: Dictionary = {}
var _frame := 0
var _font: Font = null
var _play_seconds := 0.0   # v2.7：游玩时长累计（秒；存档顶层 play_seconds，旧档缺省 0；标题/面板打开期间不计）

# 流程触发开关
var _home_living_armed := false
var _home_exit_armed := false
var _school_exit_armed := false
var _player_lying := false
var _corridor_listened := false
var _hall_doctor_armed := false

# 调试 / 截图参数
var _shot_path := ""
var _shot_frames := 45
var _shot_done := false
var _auto_advance := 0
var _debug_bump_preview := false  # --bump-preview：--stage=lab_entrance 时直接把许闻放到路口触发黑衣人过场（截图/调试用）
var _debug_ride_jam := false      # --ride-jam：强制上学路途堵车（--stage=ride 截图 / --story-test 回归用）
var _debug_at := Vector2.ZERO     # --at=x,z：配合 --stage 把玩家放到指定 XZ（截图/调试用）
var _debug_at_set := false
var _debug_stage := ""
var _debug_say := ""
var _debug_flow := false
var _stop_at_choice := false
var _auto_combat := false
var _debug_repeat := false
var _debug_confirm_shot := false
var _debug_chapter := -1
var _debug_panel := ""
var _debug_tab := ""
var _debug_weapon := ""
var _debug_level := 0
var _debug_battle_test := false
var _debug_save_test := false
var _debug_title_debug := false
var _debug_title_panel := ""
var _debug_ui_test := ""
var _teleporting := false          # 调试传送清理中（面板关闭回调在此期间不产生副作用）
var _teleport_keep_state := false  # 游戏内调试传送：保留当前 GameState，不调用 _prep_story_state 重置
var stealth_hud: StealthHUD = null
var stealth: StealthGame = null
var town_map: TownMapPanel = null
var save_panel: SavePanel = null
var shop_panel: ShopPanel = null
var party_panel: PartyPanel = null
# ---- 五卷主线（3/2–11/9）----
var story: StoryDirector = null
var daily_loop: DailyLoopUI = null
var quiz_panel: QuizPanel = null
var exam_panel: ExamPanel = null
var _auto_story := false
var _debug_day := ""
var _debug_schedule := ""        # --schedule[=YYYY-MM-DD]：打印某天日程总表（v2.7）
var _debug_schedule_set := false
var _debug_date := ""            # --date=YYYY-MM-DD：配合 --stage/--panel 的调试/截图指定日期（v2.7）
var _story_test := ""
var _debug_ending := ""
var _debug_check_spawns_flag := false
var _quiz_bank_data: Dictionary = {}
var _daily_quiz_date := ""
var _daily_quiz_subject := ""
var _daily_quiz_q: Dictionary = {}
var _daily_quiz_slot := "am"   # am=上午上课抽问 / pm=下午上课抽问（各一次，flag 分开记）
var _daily_town_active := false
# ---- v1.3 日常循环 3D：放学后校园自由探索 / 晚自习教室闲聊 ----
var _daily_campus_active := false    # true = 当前在 1 楼分区里进行「放学后自由探索」
var _evening_study_active := false   # true = 当前在教室里进行「晚自习闲聊」
# ---- v1.4 非关键日 3D 日常流程：家 → 上学路途 → 教室 → 校园 → 晚自习 → 夜晚的家 ----
var _daily3d_active := false
var _daily3d_date := ""
var _daily3d_phase := ""             # home_morning / ride / class_am / class_pm / class_exam / after_school / evening_study / night_home / weekend_*
var _daily3d_awaiting_quiz := false
var _daily3d_home_armed := false     # 周末/清晨家里「进入客厅」触发防抖（离开再进入才触发下一次）
var _daily3d_pending_line := ""      # 进入下一个 3D 场景后要补播的一句旁白（如从临江逛街回家）
var _story_test_stop := ""
var _story_test_t0 := 0
var _ending_record_bak: Dictionary = {}   # v2.4：--story-test 结束时还原真实通关记录
var _ending_record_bak_valid := false
var _ending_record_bak_had := false
var _near_save := ""
var _stealth_active := false
var _night_layer: CanvasLayer = null
var _night_tint: ColorRect = null
var _hall_exit_armed := false
var _hall_tower_armed := false
var _hall_exit_need_leave := false   # 取消离开大厅后需先走远再靠近，避免立刻重新弹出确认框
var _hall_teleport_need_leave := false  # 取消传送装置选择后需先走远再靠近
var _floor_select_mode := ""           # "" / hall（大厅传送装置）/ debug（调试跳楼层）
# ---- v1.7 日常凌晨：摸镜后先进入镜中大厅整备，再从镜界阶梯进地牢 ----
var _hall_daily_active := false       # 当前镜中大厅是日常凌晨的“大厅整备”模式（存档/商店/队伍编成/离开）
var _hall_daily_floor := 1            # 大厅右侧传送装置可直达的层数（已到达的最高层）
var _home_install_armed := false
var _home_sleep_armed := false
var _home_night_menu_armed := false
var _floor_return_confirm := false
var _floor_chest_done := false
var _floor_stairs_told := false
# ---- v1.6 镜界 200 层地牢（元气骑士式：5×5 房间/走廊、多出口、下一层镜梯、多怪物）----
signal dungeon_run_finished(reason: String)
var _dungeon_active := false
var _dungeon_floor := 1
var _dungeon_context := ""       # daily / hall / story / debug / test
var _dungeon_room_id := ""
var _dungeon_portal_cd := 0.0
var _dungeon_locked_toast_cd := 0.0
var _dungeon_return_confirming := false
var _dungeon_auto_t := 0.0
var _dungeon_auto_leg_to := ""
var _dungeon_auto_leg_phase := 0
var _dungeon_finish_notified := false
# v1.19：地牢内队伍状态跨层保持 {member_id: {alive, hp, max_hp}}（阵亡不会因上楼/换房复活；离开迷宫才重置）
var _dungeon_party_state: Dictionary = {}
# v1.20：地牢商人（复用 ShopPanel）/ 20 层爬塔上限无线电 / 睡眠 & 猝死
var _shop_from_dungeon := false
var _merchant_room: Dictionary = {}
var _merchant_room_id := ""
var _climb_radio_cooling := false
var _hall_tower_need_leave := false
var _dungeon_climb_need_leave := false
var _dungeon_night_mod := "normal"    # v2.4：今晚地牢词条（normal/surge/quiet/echo；daily 上下文每晚掷一次）
# v2.4：家庭事件夜次日清晨场景 / 伙伴代打谢幕场景改为存 GameState.flags（key: fam_morning_pending / sub_scene_pending，随存档保存）
var quest_panel: QuestPanel = null   # v2.4：周任务委托面板（大厅布告板打开）
var ring_toss_game: RingTossGame = null  # v2.4：广场套圈小游戏（plaza 动作打开）
var collection_panel: CollectionPanel = null  # v2.4：收藏册面板（hub collection 格）
var _ngplus_requested := false  # v2.4：标题「陆昭的批注」二周目确认
# ---- 学校 1 楼探索（新分区地图：最南部/南部/中部/办公室/北部/东部上/东下/社团部门/中间花园）----
var _zone_guard := 0.0          # 切换分区后的短暂保护时间（避免出生点立刻再次触发出口）
var _near_door: Dictionary = {} # 当前靠近的门（提示/进入）
var _school_explore := false    # 当前教室场景是否为「探索模式」（无剧情 NPC，前后门通往 1 楼分区）
var _school_story_exit := ""    # 从剧情教室后门走出时的剧情出口："day1"（放学）/ "clean"（值日→走廊）
var _club_explore := false      # 当前社团教室是否为「探索模式」（魔术部，不触发镜门吸入）
var _club_story := false        # 当前社团教室是否为第一章剧情模式（触碰镜子被吸入）
var _club_mirror_told := false  # 探索模式靠近镜子的一次性提示
# ---- v1.5 凌晨 2:47 选项 + 家内潜行（噪音/警觉 + 巡逻父母）----
var _daily3d_night_mode := ""   # "" / choosing / go / rest
var _night_patrols: Array = []
var _weather_overlay: WeatherOverlay = null
# ---- 第一章 · 社团部门走廊（剧情模式：v1.1 起正常流程不再允许自由探索学校）----
var _zone_story := false            # true = 社团部门走廊剧情模式（只走魔术部门口，不走分区出口）
var _club_corridor_listened := false  # 是否已在社团部门走廊触发偷听（p_corridor）
# ---- 城镇生活场景（v1.1：超市 / 广场 / 公园 / 教学楼走廊）----
var _town_loc := ""                 # 当前所在的城镇 3D 地点（supermarket/plaza/park/school_walk）
var _town_from_daily := false       # true = 从日常循环面板进入（离开后回临江地图或回到日程面板）


func _ready() -> void:
	_font = Loc.font()
	GameState.sync_debug_cheats()
	if not GameState.leveled_up.is_connected(_on_leveled_up):
		GameState.leveled_up.connect(_on_leveled_up)
	if not GameState.teammate_leveled_up.is_connected(_on_teammate_leveled_up):
		GameState.teammate_leveled_up.connect(_on_teammate_leveled_up)
	if not Loc.locale_changed.is_connected(_on_locale_changed):
		Loc.locale_changed.connect(_on_locale_changed)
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
		elif a == "--repeat-test":
			_debug_repeat = true
		elif a == "--confirm-shot":
			_debug_confirm_shot = true
		elif a == "--bump-preview":
			_debug_bump_preview = true
		elif a == "--ride-jam":
			_debug_ride_jam = true
		elif a.begins_with("--at="):
			var aparts := a.substr(5).split(",")
			if aparts.size() == 2:
				_debug_at = Vector2(float(aparts[0]), float(aparts[1]))
				_debug_at_set = true
		elif a.begins_with("--chapter="):
			_debug_chapter = int(a.substr(10))
		elif a.begins_with("--locale="):
			Settings.set_locale(a.substr(9))
		elif a.begins_with("--panel="):
			_debug_panel = a.substr(8)
		elif a.begins_with("--tab="):
			_debug_tab = a.substr(6)
		elif a.begins_with("--weapon="):
			_debug_weapon = a.substr(9)
		elif a.begins_with("--debug-level="):
			_debug_level = int(a.substr(14))
		elif a == "--battle-test":
			_debug_battle_test = true
		elif a == "--save-test":
			_debug_save_test = true
		elif a == "--title-debug":
			_debug_title_debug = true
		elif a.begins_with("--title-panel="):
			_debug_title_panel = a.substr(14)
		elif a.begins_with("--ui-test="):
			_debug_ui_test = a.substr(10)
		elif a.begins_with("--day="):
			_debug_day = a.substr(6)
		elif a == "--schedule":
			_debug_schedule_set = true
			_debug_schedule = ""
		elif a.begins_with("--schedule="):
			_debug_schedule_set = true
			_debug_schedule = a.substr(11)
		elif a.begins_with("--date="):
			_debug_date = a.substr(7)
		elif a.begins_with("--story-test="):
			_story_test = a.substr(13)
		elif a.begins_with("--ending="):
			_debug_ending = a.substr(9)
		elif a == "--story-auto":
			_auto_story = true
		elif a == "--check-spawns":
			_debug_check_spawns_flag = true

	if _debug_weapon != "":
		GameState.add_weapon(_debug_weapon)
		GameState.equip_weapon(_debug_weapon)
	if _debug_level > 0:
		_debug_apply_level(_debug_level)
	_build_ui()
	cam = CameraRig.new()
	cam.name = "CameraRig"
	add_child(cam)

	if _debug_schedule_set:
		var sched_ds := _debug_schedule
		if sched_ds == "":
			sched_ds = _debug_day if _debug_day != "" else TimeSystem.START_DATE
		var sched_plan := SchedulePlan.day_plan(sched_ds)
		print(SchedulePlan.format_plan(sched_plan, Loc.locale))
		get_tree().quit()
		return
	if _debug_ui_test != "":
		_debug_run_ui_test(_debug_ui_test)
		return
	if _debug_check_spawns_flag:
		_debug_check_spawns()
		return
	if _debug_flow:
		debug_full_flow()
		return
	if _story_test != "":
		_debug_story_test_run(_story_test)
		return
	if _debug_day != "":
		_debug_enter_day(_debug_day)
		return
	if _debug_ending != "":
		current_stage = STAGE_END
		_show_end_screen(_debug_ending)
		hud.fade_to(0.0, 0.0)
		return
	if _debug_chapter >= 0:
		show_title()
		await get_tree().process_frame
		await get_tree().process_frame
		_on_chapter_selected(_debug_chapter)
		return
	if _debug_stage != "":
		# v2.7：--date 在场景构建前与构建后各应用一次（既让按日期构建的面板/场景读到正确日期，也覆盖调试入口自带的默认日期）
		if _debug_date != "":
			TimeSystem.begin(_debug_date, "morning")
		_debug_jump(_debug_stage)
		if _debug_date != "":
			TimeSystem.begin(_debug_date, "morning")
		if _debug_at_set and player != null:
			player.position = Vector3(_debug_at.x, 0.0, _debug_at.y)
		if _debug_bump_preview and current_stage == STAGE_LAB_ENTRANCE and player != null:
			player.position = LabEntranceStage.BUMP_POINT
		if _debug_panel != "":
			await get_tree().create_timer(0.6).timeout
			if _debug_stage == "dungeon" or _debug_stage.begins_with("dungeon_"):
				await _wait_until(func() -> bool:
					return current_stage == STAGE_DUNGEON and _dungeon_active and not busy, 12.0)
			_debug_open_panel(_debug_panel)
		if _debug_say != "":
			_debug_say_scene(_debug_say)
		if _debug_repeat:
			_debug_repeat_test()
		elif _debug_confirm_shot:
			_debug_show_confirm()
		elif _debug_save_test:
			_debug_save_test_run()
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

	affection_toast = AffectionToast.new()
	affection_toast.name = "AffectionToast"
	add_child(affection_toast)
	if not GameState.affection_increased.is_connected(_on_affection_increased):
		GameState.affection_increased.connect(_on_affection_increased)
	# v2.7：关系等级升级提示（金色卡片）
	if not GameState.affection_rank_up.is_connected(_on_affection_rank_up):
		GameState.affection_rank_up.connect(_on_affection_rank_up)

	confirm = ConfirmDialog.new()
	confirm.name = "Confirm"
	add_child(confirm)

	floor_select_panel = FloorSelectPanel.new()
	floor_select_panel.name = "FloorSelectPanel"
	add_child(floor_select_panel)
	floor_select_panel.floor_chosen.connect(_on_floor_select_chosen)
	floor_select_panel.closed.connect(_on_floor_select_closed)

	action_hud = ActionHUD.new()
	action_hud.name = "ActionHUD"
	add_child(action_hud)

	top_menu = TopMenu.new()
	top_menu.name = "TopMenu"
	add_child(top_menu)
	top_menu.panel_requested.connect(_on_menu_panel_requested)

	settings_panel = SettingsPanel.new()
	settings_panel.name = "SettingsPanel"
	add_child(settings_panel)
	settings_panel.closed.connect(_on_panel_closed)
	settings_panel.return_to_title_requested.connect(_on_return_to_title_requested)
	settings_panel.debug_chapter_requested.connect(_on_debug_chapter_requested)
	settings_panel.debug_saturday_requested.connect(_on_debug_jump_saturday)
	settings_panel.debug_sunday_requested.connect(_on_debug_jump_sunday)
	settings_panel.debug_skip_days_requested.connect(_on_debug_skip_days)
	settings_panel.debug_cheat_toggled.connect(_on_debug_cheat_toggled)
	settings_panel.debug_teleport_requested.connect(_on_debug_teleport_requested)
	settings_panel.debug_floor_up_requested.connect(_on_debug_dungeon_floor_step.bind(1))
	settings_panel.debug_floor_down_requested.connect(_on_debug_dungeon_floor_step.bind(-1))
	settings_panel.debug_floor_jump_requested.connect(_on_debug_floor_jump_requested)

	backpack_panel = BackpackPanel.new()
	backpack_panel.name = "BackpackPanel"
	add_child(backpack_panel)
	backpack_panel.closed.connect(_on_sub_panel_closed.bind("backpack"))
	backpack_panel.return_hub_requested.connect(_on_return_hub_requested)
	backpack_panel.effect_applied.connect(_on_item_effect_applied)
	backpack_panel.revive_requested.connect(_on_revive_potion_requested)

	# 状态面板（七块悬浮框游走）→ 子面板：个人状态栏 / 武器 / 社交 / 队友状态 / 技能
	status_hub = StatusHubPanel.new()
	status_hub.name = "StatusHubPanel"
	add_child(status_hub)
	status_hub.closed.connect(_on_panel_closed)
	status_hub.tile_requested.connect(_on_hub_tile_requested)

	status_panel = StatusPanel.new()
	status_panel.name = "StatusPanel"
	add_child(status_panel)
	status_panel.closed.connect(_on_sub_panel_closed.bind("status"))

	weapon_panel = WeaponPanel.new()
	weapon_panel.name = "WeaponPanel"
	add_child(weapon_panel)
	weapon_panel.closed.connect(_on_sub_panel_closed.bind("weapons"))

	social_panel = SocialPanel.new()
	social_panel.name = "SocialPanel"
	add_child(social_panel)
	social_panel.closed.connect(_on_sub_panel_closed.bind("social"))

	teammate_panel = TeammatePanel.new()
	teammate_panel.name = "TeammatePanel"
	add_child(teammate_panel)
	teammate_panel.closed.connect(_on_sub_panel_closed.bind("teammates"))

	skills_panel = SkillsPanel.new()
	skills_panel.name = "SkillsPanel"
	add_child(skills_panel)
	skills_panel.closed.connect(_on_sub_panel_closed.bind("skills"))

	compendium_panel = CompendiumPanel.new()
	compendium_panel.name = "CompendiumPanel"
	add_child(compendium_panel)
	compendium_panel.closed.connect(_on_sub_panel_closed.bind("compendium"))

	# v2.4：收藏册（相册 / 临江年鉴 / 武器架；hub collection 格）
	collection_panel = CollectionPanel.new()
	collection_panel.name = "CollectionPanel"
	add_child(collection_panel)
	collection_panel.closed.connect(_on_sub_panel_closed.bind("collection"))

	stealth_hud = StealthHUD.new()
	stealth_hud.name = "StealthHUD"
	add_child(stealth_hud)
	stealth = StealthGame.new()
	stealth.name = "StealthGame"
	add_child(stealth)
	stealth.caught.connect(_on_stealth_caught)
	stealth.tutorial_caught.connect(_on_stealth_tutorial_caught)

	town_map = TownMapPanel.new()
	town_map.name = "TownMap"
	add_child(town_map)
	town_map.closed.connect(_on_town_closed)
	town_map.return_home_requested.connect(_on_town_return_home)
	town_map.enter_location_requested.connect(_on_town_enter_location)

	save_panel = SavePanel.new()
	save_panel.name = "SavePanel"
	add_child(save_panel)
	save_panel.closed.connect(_on_save_panel_closed)
	save_panel.save_requested.connect(_on_save_requested)
	save_panel.load_requested.connect(_on_load_requested)
	save_panel.export_requested.connect(_on_export_slot_requested)
	save_panel.import_requested.connect(_on_import_save_requested)

	shop_panel = ShopPanel.new()
	shop_panel.name = "ShopPanel"
	add_child(shop_panel)
	shop_panel.closed.connect(_on_shop_panel_closed)

	party_panel = PartyPanel.new()
	party_panel.name = "PartyPanel"
	add_child(party_panel)
	party_panel.closed.connect(_on_party_panel_closed)

	# v2.4：周任务委托面板（大厅布告板交互打开）
	quest_panel = QuestPanel.new()
	quest_panel.name = "QuestPanel"
	add_child(quest_panel)
	quest_panel.closed.connect(_on_board_panel_closed)

	# v2.4：广场套圈小游戏（town:ring_toss 动作打开；finished 信号在 _open_ring_toss_game 懒连接）
	ring_toss_game = RingTossGame.new()
	ring_toss_game.name = "RingTossGame"
	add_child(ring_toss_game)

	# ---- 五卷主线：课堂抽问 / 期中考试 / 日常循环 / 剧情导演 ----
	quiz_panel = QuizPanel.new()
	quiz_panel.name = "QuizPanel"
	add_child(quiz_panel)
	quiz_panel.answered.connect(_on_quiz_answered)
	quiz_panel.closed.connect(_on_quiz_closed)

	exam_panel = ExamPanel.new()
	exam_panel.name = "ExamPanel"
	add_child(exam_panel)

	daily_loop = DailyLoopUI.new()
	daily_loop.name = "DailyLoop"
	daily_loop.main = self
	add_child(daily_loop)
	daily_loop.day_finished.connect(_on_daily_day_finished)
	daily_loop.skip_done.connect(_on_daily_skip_done)
	daily_loop.quiz_requested.connect(_on_daily_quiz_requested)
	daily_loop.save_requested.connect(_on_daily_save_requested)
	daily_loop.town_requested.connect(_on_daily_town_requested)
	daily_loop.explore_requested.connect(_on_daily_explore_requested)

	story = StoryDirector.new()
	story.name = "StoryDirector"
	add_child(story)
	story.setup(self)
	# v2.7：统一面板注册表（含全部弹窗面板；TopMenu/HUD/Dialogue 等非面板不在此列）
	_all_panels = [
		floor_select_panel, settings_panel, backpack_panel, status_hub, status_panel,
		weapon_panel, social_panel, teammate_panel, skills_panel, compendium_panel,
		collection_panel, town_map, save_panel, shop_panel, party_panel, quest_panel,
		ring_toss_game, quiz_panel, exam_panel,
	]

	_night_layer = CanvasLayer.new()
	_night_layer.name = "NightTint"
	_night_layer.layer = 5
	add_child(_night_layer)
	_night_tint = ColorRect.new()
	_night_tint.color = Color(0.03, 0.05, 0.14, 0.5)
	_night_tint.position = Vector2.ZERO
	_night_tint.size = Vector2(1280, 720)
	_night_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_night_tint.visible = false
	_night_layer.add_child(_night_tint)
	_weather_overlay = WeatherOverlay.new()
	_weather_overlay.name = "WeatherOverlay"
	_night_layer.add_child(_weather_overlay)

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
	interact_btn.text = Loc.t("ui.hud.talk")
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


# ---------------------------------------------------------------- 标题 / 章节选择 / 结束画面

## 主菜单（TitleMenu）：3D 漂浮镜子背景 + 开始新游戏/读取/离开 + 左上 debug（章节入口）+ 右上设置
func _build_title_screen() -> void:
	if title_menu != null:
		return
	title_menu = TitleMenu.new()
	title_menu.name = "TitleMenu"
	add_child(title_menu)
	title_menu.new_game_requested.connect(_on_start_pressed)
	title_menu.load_requested.connect(_on_title_load_pressed)
	title_menu.chapter_requested.connect(_on_chapter_selected)
	title_menu.settings_requested.connect(_on_title_settings_pressed)
	title_menu.quit_requested.connect(_on_quit_pressed)
	title_menu.debug_saturday_requested.connect(_on_debug_jump_saturday)
	title_menu.debug_sunday_requested.connect(_on_debug_jump_sunday)
	title_menu.debug_cheat_toggled.connect(_on_debug_cheat_toggled)
	title_menu.debug_teleport_requested.connect(_on_debug_teleport_requested)


func _free_title_screen() -> void:
	if title_menu != null:
		title_menu.queue_free()
		title_menu = null


## 主菜单：读取（打开存档面板的读档页）
func _on_title_load_pressed() -> void:
	if busy or current_stage != STAGE_TITLE or _active_panel != "":
		return
	_active_panel = "load"
	top_menu.set_panel_open(true)
	save_panel.open("load")


## 主菜单：设置（无存档；返回主菜单按钮隐藏）
func _on_title_settings_pressed() -> void:
	if busy or current_stage != STAGE_TITLE or _active_panel != "":
		return
	_active_panel = "settings"
	top_menu.set_panel_open(true)
	settings_panel.open(true)


## 主菜单：离开（退出游戏）
func _on_quit_pressed() -> void:
	if busy or current_stage != STAGE_TITLE:
		return
	get_tree().quit()


## 章节选择（一条主线上的入口）：
## 0=序章 1=第一天 2=第一章·镜之门 3=第二章·正式生活（3/2 新队长第一天）
## 4=第三章·妈妈，我没事（5/1 调试起点） 5=终章·11月1日（11/1 调试起点，父母 100%）
func _on_chapter_selected(idx: int) -> void:
	if busy or current_stage != STAGE_TITLE:
		return
	_free_title_screen()
	await _start_chapter(idx)


## 从主菜单 / 调试菜单进入指定章节起点（游戏内调试跳章节也走这里）
func _start_chapter(idx: int) -> void:
	busy = true
	AudioManager.play_sfx("ui_confirm.ogg", -8.0)
	await hud.fade_to(1.0, 0.35)
	busy = false
	GameState.reset()
	TimeSystem.reset()
	_play_seconds = 0.0
	_reset_daily_runtime_state()
	_free_end_screen()
	if _ngplus_requested:
		_ngplus_requested = false
		GameState.set_flag("ngplus", true)   # v2.4 二周目：陆昭批注模式（对白 if flag ngplus 行生效）
	match idx:
		0:
			day = 1
			_enter_lab_entrance(false)
		1:
			day = 1
			_enter_home_day1()
		2:
			_enter_classroom_clean()
		3:
			_prep_story_state("2009-03-02")
			_enter_day("2009-03-02")
		4:
			_prep_story_state("2009-05-01")
			_enter_day("2009-05-01")
		5:
			_prep_story_state("2009-11-01")
			_enter_day("2009-11-01")
		_:
			_show_chapter2_teaser()


## 重置日常 3D / 大厅 / 镜界等运行期标记（章节跳转、调试跳日期前调用；不触碰存档与 GameState 数值）
func _reset_daily_runtime_state() -> void:
	_daily_town_active = false
	_daily3d_active = false
	_daily3d_date = ""
	_daily3d_phase = ""
	_daily3d_night_mode = ""
	_daily3d_awaiting_quiz = false
	_daily3d_home_armed = false
	_daily3d_pending_line = ""
	_hall_daily_active = false
	_hall_daily_floor = 1
	_daily_campus_active = false
	_evening_study_active = false
	_daily_quiz_date = ""
	_daily_quiz_subject = ""
	_daily_quiz_q = {}
	_daily_quiz_slot = "am"
	_clear_night_patrols()
	if top_menu != null:
		top_menu.set_panel_open(false)


## ---- 调试菜单（主菜单左上 debug / 游戏内设置「调试」共用）----

## 调试菜单：章节直达（游戏内会先关掉设置面板、停止当前剧情，再按章节重开）
func _on_debug_chapter_requested(idx: int) -> void:
	if current_stage == STAGE_TITLE:
		_on_chapter_selected(idx)
		return
	if busy:
		return
	_close_settings_for_debug()
	if story != null:
		story.stop()
	if daily_loop != null and daily_loop.is_open():
		daily_loop.close()
	await _start_chapter(idx)


## 调试菜单：无限金钱 / 无限血量开关（写入 Settings 并即时生效；新游戏/读档后仍生效）
func _on_debug_cheat_toggled(kind: String, on: bool) -> void:
	Settings.set_debug_cheat(kind, on)
	GameState.sync_debug_cheats()
	_refresh_debug_menus()


func _refresh_debug_menus() -> void:
	if title_menu != null:
		title_menu.refresh_debug()
	if settings_panel != null:
		settings_panel.refresh_debug()


## 调试菜单：跳到星期六 / 星期日（当前日期之后最近的一个周六/周日；主菜单从 3/1 之后找第一个）
func _on_debug_jump_saturday() -> void:
	await _debug_jump_to_weekday(6)


func _on_debug_jump_sunday() -> void:
	await _debug_jump_to_weekday(7)


func _debug_jump_to_weekday(weekday: int) -> void:
	if busy:
		return
	var in_title := current_stage == STAGE_TITLE
	var base := "2009-03-01"
	if not in_title and TimeSystem.active:
		base = TimeSystem.date_str()
	var target := _next_weekday_after(base, weekday)
	if target == "":
		return
	if in_title:
		if title_menu == null:
			return
		await _debug_goto_date(target, true)
	else:
		await _debug_goto_date(target, false)


func _next_weekday_after(base_date: String, weekday: int) -> String:
	for d in TimeSystem.days:
		if not (d is Dictionary):
			continue
		var ds := str((d as Dictionary).get("date", ""))
		if ds <= base_date or ds > "2009-11-09":
			continue
		if int((d as Dictionary).get("weekday", 0)) == weekday:
			return ds
	return ""


## 调试菜单（游戏内）：跳过当前日期 —— days=1 到明天 / days=2 到后天
func _on_debug_skip_days(days: int) -> void:
	if busy or days <= 0:
		return
	if current_stage == STAGE_TITLE or current_stage == STAGE_END or not TimeSystem.active:
		return
	var end_idx := TimeSystem.days.size() - 1
	for i in TimeSystem.days.size():
		if TimeSystem.days[i] is Dictionary and str((TimeSystem.days[i] as Dictionary).get("date", "")) == "2009-11-09":
			end_idx = i
			break
	var cur_idx := TimeSystem.date_index()
	var ti := clampi(cur_idx + days, 0, end_idx)
	if ti == cur_idx or ti < 0 or ti >= TimeSystem.days.size():
		return
	var target := str((TimeSystem.days[ti] as Dictionary).get("date", ""))
	if target == "":
		return
	await _debug_goto_date(target, false)


## 调试：跳到某天开头（fresh=true 重置 GameState 并套用章节起始状态，用于主菜单 debug 跳周末）
func _debug_goto_date(target_date: String, fresh := false) -> void:
	if busy or target_date < "2009-03-01" or target_date > "2009-11-09":
		return
	busy = true
	_close_settings_for_debug()
	if current_stage == STAGE_TITLE:
		_free_title_screen()
	if story != null:
		story.stop()
	if daily_loop != null and daily_loop.is_open():
		daily_loop.close()
	await hud.fade_to(1.0, 0.3)
	busy = false
	if fresh:
		_prep_story_state(target_date)
	_reset_daily_runtime_state()
	TimeSystem.begin(target_date, "morning")
	_clear_world()
	_enter_day(target_date)


func _close_settings_for_debug() -> void:
	if settings_panel != null and settings_panel.is_open():
		settings_panel.close()
	if _active_panel != "":
		_on_panel_closed()


## 调试菜单（镜界地牢内）：快速升 / 下一层楼（保持当前上下文：daily / hall / story / debug / test）
func _on_debug_dungeon_floor_step(delta: int) -> void:
	if delta == 0 or _teleporting:
		return
	if not (current_stage == STAGE_DUNGEON and _dungeon_active):
		return
	var target := clampi(_dungeon_floor + delta, 1, 200)
	if target == _dungeon_floor:
		_close_settings_for_debug()
		if action_hud != null:
			var maxed := delta > 0
			action_hud.toast(Loc.t("dungeon.portal.floor_max" if maxed else "dungeon.portal.floor_min"), Color(0.95, 0.85, 0.55))
		return
	var ctx := _dungeon_context
	if ctx == "":
		ctx = "debug"
	_close_settings_for_debug()
	await _enter_mirror_dungeon(target, ctx, true)


## 调试菜单：传送到场景（主菜单 / 游戏内设置→调试 均可；覆盖城镇、校园、家与日常、主线、剧情地图）
## 先停止一切源头协程/弹窗并清理残留状态，再走 _debug_jump 统一入口；游戏内传送保留当前 GameState 进度。
func _on_debug_teleport_requested(stage_id: String) -> void:
	if _teleporting:
		return
	_teleporting = true
	var from_title := current_stage == STAGE_TITLE
	busy = true
	if player != null:
		player.locked = true
	if joystick != null:
		joystick.enabled = false
	# 1) 停止源头协程（先 story.stop 再取消对话/确认框）
	if story != null and story.active:
		story.stop()
	_daily3d_active = false
	_daily3d_date = ""
	_daily3d_phase = ""
	_daily_town_active = false
	_daily_campus_active = false
	_evening_study_active = false
	_hall_daily_active = false
	_hall_daily_floor = 1
	if daily_loop != null and daily_loop.is_open():
		daily_loop.close()
	var was_story_dungeon := _dungeon_active and _dungeon_context == "story"
	_dungeon_active = false
	_dungeon_context = ""
	_dungeon_party_state = {}
	if was_story_dungeon:
		dungeon_run_finished.emit("teleport")
	if stealth != null:
		stealth.stop()
	_stealth_active = false
	_clear_night_patrols()
	var ac := _stage_action_combat()
	if ac != null:
		ac.stop()
	_set_action_combat_ui_paused(false)
	if cam != null:
		cam.stop_shake()
	if dialogue != null and dialogue.active:
		dialogue.cancel()
	if confirm != null and confirm.is_open():
		confirm.cancel()
	if quiz_panel != null and quiz_panel.is_open():
		quiz_panel.close()
	if exam_panel != null and exam_panel.is_open():
		exam_panel.close()
	await get_tree().process_frame
	# 2) 关闭所有常驻面板 / 结局层 / 主菜单层
	_close_all_panels_for_teleport()
	_free_end_screen()
	if from_title:
		_free_title_screen()
	await hud.fade_to(1.0, 0.18)
	# 3) 重置运行期标记并清场
	_reset_daily_runtime_state()
	_town_from_daily = false
	_school_story_exit = ""
	_zone_guard = 0.0
	_dungeon_floor = 1
	_clear_world()
	busy = false
	if from_title:
		_prep_story_state("2009-03-02")
	elif not TimeSystem.active:
		_prep_story_state("2009-03-02")
	# 4) 分发目标（游戏内保留 GameState，不重置进度；仅切换场景所需日期）
	_teleport_keep_state = not from_title
	_debug_tab = ""
	_debug_jump(stage_id)
	_teleport_keep_state = false
	await get_tree().process_frame
	_teleporting = false


func _close_all_panels_for_teleport() -> void:
	for p_v in _all_panels:
		if p_v == null or not is_instance_valid(p_v):
			continue
		var p := p_v as Node
		if p.has_method("is_open") and p.has_method("close") and bool(p.call("is_open")):
			p.call("close")
	_active_panel = ""
	_hub_sub = ""
	if top_menu != null:
		top_menu.set_panel_open(false)


func _show_end_screen(mode := "ch1") -> void:
	_end_mode = mode
	if end_layer != null:
		end_layer.queue_free()
		end_layer = null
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
	var ending_modes := ["true_plus", "true_dad", "true_mom", "bad_stopped", "bad_reflection", "ending1", "ending2", "ending3"]
	if ending_modes.has(mode):
		var is_bad := mode.begins_with("bad_")
		# v2.3 三个结局配色：ending1 冷蓝 / ending2 灰蓝 / ending3 金色暖色；旧模式保持原配色
		var tcol := Color(0.72, 0.84, 1.0) if is_bad else Color(1.0, 0.92, 0.66)
		var l1col := Color(0.86, 0.92, 1.0)
		var l2col := Color(0.76, 0.84, 0.98)
		if mode == "ending1":
			tcol = Color(0.58, 0.76, 1.0)
			l1col = Color(0.74, 0.86, 1.0)
			l2col = Color(0.6, 0.74, 0.93)
		elif mode == "ending2":
			tcol = Color(0.7, 0.78, 0.88)
			l1col = Color(0.82, 0.87, 0.93)
			l2col = Color(0.68, 0.76, 0.86)
		elif mode == "ending3":
			tcol = Color(1.0, 0.9, 0.62)
			l1col = Color(1.0, 0.95, 0.82)
			l2col = Color(0.95, 0.86, 0.68)
		_make_label(root, Loc.t("ui.end." + mode + "_title"), Vector2(0, 92), 66, Color(1, 1, 1))
		_make_label(root, Loc.t("ui.end." + mode + "_sub"), Vector2(0, 196), 28, tcol)
		_make_label(root, Loc.t("ui.end." + mode + "_line1"), Vector2(0, 272), 25, l1col)
		_make_label(root, Loc.t("ui.end." + mode + "_line2"), Vector2(0, 318), 23, l2col)
		var stats := Loc.tf("ui.end.stats_fmt", {"dad": GameState.aff_value("lin_yue"), "mom": GameState.aff_value("su_qing"), "floor": GameState.mirror_floor})
		_make_label(root, stats, Vector2(0, 396), 21, Color(0.7, 0.82, 0.95))
		_make_label(root, Loc.t("ui.end.thanks"), Vector2(0, 438), 20, Color(0.6, 0.66, 0.78))
	elif mode == "game_over":
		# v1.19：镜界地牢中玩家阵亡 → 游戏直接结束（只能返回标题重新开始）
		_make_label(root, Loc.t("ui.end.game_over_title"), Vector2(0, 140), 88, Color(1.0, 0.74, 0.68))
		_make_label(root, Loc.t("ui.end.game_over_sub"), Vector2(0, 286), 36, Color(0.95, 0.9, 0.92))
		_make_label(root, Loc.t("ui.end.game_over_line1"), Vector2(0, 370), 26, Color(0.86, 0.9, 1.0))
		_make_label(root, Loc.t("ui.end.game_over_line2"), Vector2(0, 418), 22, Color(0.72, 0.78, 0.9))
		_make_label(root, Loc.t("ui.end.thanks"), Vector2(0, 466), 20, Color(0.6, 0.66, 0.78))
	elif mode == "sudden_death":
		# v1.20：睡眠评级 D- 仍选择凌晨爬塔 → 猝死 Game Over
		_make_label(root, Loc.t("ui.end.sudden_death_title"), Vector2(0, 140), 88, Color(1.0, 0.74, 0.68))
		_make_label(root, Loc.t("ui.end.sudden_death_sub"), Vector2(0, 286), 32, Color(0.95, 0.9, 0.92))
		_make_label(root, Loc.t("ui.end.sudden_death_line1"), Vector2(0, 370), 24, Color(0.86, 0.9, 1.0))
		_make_label(root, Loc.t("ui.end.sudden_death_line2"), Vector2(0, 418), 22, Color(0.72, 0.78, 0.9))
		_make_label(root, Loc.t("ui.end.thanks"), Vector2(0, 466), 20, Color(0.6, 0.66, 0.78))
	elif mode == "ch2":
		_make_label(root, Loc.t("ui.end.ch2_title"), Vector2(0, 150), 80, Color(1, 1, 1))
		_make_label(root, Loc.t("ui.end.ch2_tbd"), Vector2(0, 286), 40, Color(1.0, 0.9, 0.6))
		_make_label(root, Loc.t("ui.end.ch2_line1"), Vector2(0, 372), 28, Color(0.84, 0.9, 1.0))
		_make_label(root, Loc.t("ui.end.ch2_line2"), Vector2(0, 418), 24, Color(0.7, 0.76, 0.88))
	else:
		_make_label(root, Loc.t("ui.end.ch1_title"), Vector2(0, 120), 84, Color(1, 1, 1))
		_make_label(root, Loc.t("ui.end.ch1_line1"), Vector2(0, 250), 32, Color(0.86, 0.92, 1.0))
		_make_label(root, Loc.t("ui.end.ch1_line2"), Vector2(0, 306), 26, Color(0.76, 0.84, 0.98))
		_make_label(root, Loc.t("ui.end.ch1_next"), Vector2(0, 384), 28, Color(1.0, 0.9, 0.62))
		_make_label(root, Loc.t("ui.end.thanks"), Vector2(0, 440), 20, Color(0.6, 0.66, 0.78))
	var by := 548.0 if (ending_modes.has(mode) or mode == "game_over" or mode == "sudden_death") else 516.0
	var btn := _make_button(root, Loc.t("ui.end.back"), Vector2(540, by), Vector2(200, 64), 26)
	btn.pressed.connect(_on_restart_pressed)


func _free_end_screen() -> void:
	if end_layer != null:
		end_layer.queue_free()
		end_layer = null


func show_title() -> void:
	if story != null:
		story.stop()
	if daily_loop != null and daily_loop.is_open():
		daily_loop.close()
	TimeSystem.reset()
	_daily_town_active = false
	_daily3d_active = false
	_daily3d_date = ""
	_daily3d_phase = ""
	_daily3d_night_mode = ""
	_daily3d_awaiting_quiz = false
	_daily3d_home_armed = false
	_hall_daily_active = false
	_hall_daily_floor = 1
	_daily_campus_active = false
	_evening_study_active = false
	_story_test_stop = ""
	_ngplus_requested = false
	_clear_night_patrols()
	current_stage = STAGE_TITLE
	day = 1
	busy = false
	_active_panel = ""
	_school_story_exit = ""
	_school_explore = false
	_club_explore = false
	_near_door = {}
	_zone_guard = 0.0
	_town_from_daily = false
	_town_loc = ""
	if top_menu != null:
		top_menu.set_panel_open(false)
		top_menu.set_available(false)
	if affection_toast != null:
		affection_toast.clear_all()
	_hub_sub = ""
	# v2.7：按统一面板注册表关闭全部弹窗（不再手写清单，避免漏关新面板）
	for p in _all_panels:
		if p != null and is_instance_valid(p) and p.is_open():
			p.close()
	_clear_world()
	_free_end_screen()
	_build_title_screen()
	if _debug_title_debug and title_menu != null:
		title_menu._debug_open = true
		title_menu._build_ui()
	if _debug_title_panel == "settings":
		_on_title_settings_pressed()
	elif _debug_title_panel == "load":
		_on_title_load_pressed()
	joystick.visible = false
	joystick.enabled = false
	interact_btn.visible = false
	AudioManager.play_bgm("bgm_menu.ogg", true, -10.0)
	hud.fade_to(0.0, 0.3)


func _on_start_pressed() -> void:
	# v2.4 二周目：通关过任意结局 → 询问是否以「陆昭的批注」模式开始（ngplus flag 让批注行显示）
	if confirm != null and confirm.is_open():
		return
	if confirm != null and SaveSystem.has_method("read_ending_record"):
		var rec: Variant = SaveSystem.read_ending_record()
		if rec is Dictionary and int((rec as Dictionary).get("count", 0)) > 0:
			var yes: bool = await confirm.ask(Loc.t("ui.title.ngplus_confirm"), Loc.t("ui.confirm.yes"), Loc.t("ui.confirm.cancel"))
			if busy or current_stage != STAGE_TITLE:
				return
			_ngplus_requested = yes
	_on_chapter_selected(0)


func _on_continue_pressed() -> void:
	if busy or current_stage != STAGE_TITLE or title_menu == null:
		return
	var slot := SaveSystem.latest_slot()
	if slot <= 0:
		return
	busy = true
	AudioManager.play_sfx("ui_confirm.ogg", -8.0)
	_free_title_screen()
	await hud.fade_to(1.0, 0.3)
	busy = false
	_do_load_slot(slot)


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


# ---------------------------------------------------------------- 右上角图标 / 面板 / 多语言

func _on_menu_panel_requested(panel_name: String) -> void:
	if busy or dialogue.active or _active_panel != "" or confirm.is_open():
		return
	if panel_name == "skip":
		_on_daily_skip_pressed()
		return
	_active_panel = panel_name
	top_menu.set_panel_open(true)
	_set_action_combat_ui_paused(true)
	if player != null:
		player.locked = true
	joystick.enabled = false
	interact_btn.visible = false
	match panel_name:
		"settings":
			settings_panel.set_debug_context(current_stage == STAGE_DUNGEON and _dungeon_active, _dungeon_floor)
			settings_panel.open(false)
		"backpack":
			backpack_panel.open()
		"status":
			status_hub.open()


## 状态面板（游走方块）→ 子面板
func _sub_panel_by_id(id: String) -> CanvasLayer:
	match id:
		"backpack":
			return backpack_panel
		"status":
			return status_panel
		"weapons":
			return weapon_panel
		"social":
			return social_panel
		"teammates":
			return teammate_panel
		"skills":
			return skills_panel
		"compendium":
			return compendium_panel
		"collection":
			return collection_panel
	return null


func _on_hub_tile_requested(tile_id: String) -> void:
	if busy or dialogue.active or _active_panel != "status":
		return
	var panel := _sub_panel_by_id(tile_id)
	if panel == null:
		return
	_hub_sub = tile_id
	status_hub.hide_for_sub()
	_active_panel = tile_id
	if panel.has_method("open"):
		panel.call("open")


## 子面板关闭：从状态面板进入的 → 回到状态面板；从右上角图标直接打开的 → 回到游戏
func _on_sub_panel_closed(tile_id: String) -> void:
	if _teleporting:
		return
	if current_stage == STAGE_TITLE:
		_hub_sub = ""
		_active_panel = ""
		return
	if _hub_sub == tile_id and status_hub != null:
		_hub_sub = ""
		_active_panel = "status"
		status_hub.show_again()
		return
	_on_panel_closed()


func _on_panel_closed() -> void:
	if _teleporting:
		return
	if _active_panel == "":
		return
	_active_panel = ""
	top_menu.set_panel_open(false)
	_set_action_combat_ui_paused(false)
	if current_stage == STAGE_TITLE:
		return
	if not busy:
		if player != null:
			player.locked = false
		joystick.enabled = true


func _on_return_to_title_requested() -> void:
	if current_stage == STAGE_TITLE:
		settings_panel.close()
		return
	var yes: bool = await confirm.ask(Loc.t("ui.settings.confirm_title"), Loc.t("ui.confirm.yes"), Loc.t("ui.confirm.cancel"))
	if yes:
		settings_panel.close()
		await _back_to_title_from_game()


func _back_to_title_from_game() -> void:
	if busy:
		return
	busy = true
	await hud.fade_to(1.0, 0.3)
	busy = false
	GameState.reset()
	show_title()


## 返地灵：镜世界中立即传送回镜中大厅
func _on_return_hub_requested() -> void:
	if current_stage == STAGE_HALL or current_stage == STAGE_TITLE or current_stage == STAGE_END:
		return
	# 关键日剧情（非地牢）进行中不能用返地灵脱离 StoryDirector 流程
	if story != null and story.active and not (current_stage == STAGE_DUNGEON and _dungeon_active):
		return
	# 从「状态面板 → 背包」使用返地灵时，先收起残留的状态/背包面板，避免传送后仍盖在新场景上
	if status_hub != null and status_hub.is_open():
		status_hub.close()
	if backpack_panel != null and backpack_panel.is_open():
		backpack_panel.close()
	if _active_panel != "":
		_on_panel_closed()
	if _stage_action_combat() != null:
		_set_action_combat_ui_paused(true)   # 传送过场期间保持冻结，直到场景清空/战斗停止
	if current_stage == STAGE_DUNGEON and _dungeon_active:
		if _dungeon_context == "daily" or _dungeon_context == "hall":
			_leave_dungeon_to_hall()
		else:
			_finish_dungeon_story("return")
		return
	if GameState.in_mirror_world:
		_lock_player()
		await hud.fade_to(1.0, 0.25)
		_goto_hall()


## v1.19：背包使用道具后的战斗内效果（奇异药品 5 秒无敌 / 不知名的药剂 10 秒无敌）
## v1.20：新增回复药剂（regen：每秒回血持续若干秒）与镜界盲盒（随机奖励）
func _on_item_effect_applied(id: String, eff: Dictionary) -> void:
	if eff.has("mystery_box"):
		_apply_mystery_box()
		return
	if eff.has("regen"):
		var rg: Dictionary = eff.get("regen", {})
		var rsec := float(rg.get("sec", 10.0))
		var rhps := float(rg.get("hps", 10.0))
		var cr := _stage_action_combat()
		if cr == null or not cr.active:
			GameState.add_item(id, 1)
			call_deferred("_show_backpack_message", Loc.t("ui.backpack.combat_only"), false)
			return
		cr.grant_buff("regen", rsec, rhps)
		if action_hud != null:
			action_hud.toast(Loc.t("item.regen_potion.effect"), Color(0.55, 0.95, 0.68))
		return
	if not eff.has("invincible"):
		return
	var secs := float(eff.get("invincible", 0.0))
	var c := _stage_action_combat()
	if c == null or not c.active:
		# 不在战斗中：退还道具并提示（无敌只在战斗里生效）
		GameState.add_item(id, 1)
		call_deferred("_show_backpack_message", Loc.t("ui.backpack.combat_only"), false)
		return
	c.grant_invincible(secs)
	if action_hud != null:
		action_hud.toast(Loc.tf("combat.toast.invincible_start_fmt", {"t": str(int(round(secs)))}), Color(0.6, 0.95, 1.0))


## 镜界盲盒：随机获得镜币 / 消耗品 / 经验（在背包里直接生效）
func _apply_mystery_box() -> void:
	var roll := randf()
	var text := ""
	if roll < 0.32:
		var coins := randi_range(40, 100)
		GameState.add_currency(coins)
		text = Loc.tf("item.mystery_box.result_coins_fmt", {"n": coins})
	elif roll < 0.58:
		var pool := ["bandage", "small_heal", "high_heal", "regen_potion", "strange_medicine", "return_orb"]
		var iid: String = str(pool[randi() % pool.size()])
		GameState.add_item(iid, 1)
		text = Loc.tf("item.mystery_box.result_item_fmt", {"name": Loc.t("item." + iid + ".name"), "n": 1})
	elif roll < 0.82:
		var xp_n := randi_range(25, 65)
		GameState.add_xp(xp_n)
		text = Loc.tf("item.mystery_box.result_xp_fmt", {"n": xp_n})
	else:
		var pool2 := ["revive_potion", "xp_book", "unknown_potion"]
		var iid2: String = str(pool2[randi() % pool2.size()])
		GameState.add_item(iid2, 1)
		text = Loc.tf("item.mystery_box.result_item_fmt", {"name": Loc.t("item." + iid2 + ".name"), "n": 1})
	AudioManager.play_sfx("ui_confirm.ogg", -8.0)
	if backpack_panel != null and backpack_panel.is_open():
		backpack_panel.show_message(text, true)
	else:
		call_deferred("_toast_line", text)


## 玩家升级（GameState.add_xp 触发）：战斗 HUD 弹 toast；非战斗且空闲时用对白框旁白提示
func _on_affection_increased(id: String, delta: int, value: int) -> void:
	if _story_test != "" or _debug_flow or GameState.suppress_affection_notify:
		return
	if affection_toast != null:
		affection_toast.push(id, delta, value)


## v2.7：关系等级上升（GameState.affection_rank_up 触发）→ 金色关系升级卡片
func _on_affection_rank_up(id: String, new_rank: int, _old_rank: int) -> void:
	if _story_test != "" or _debug_flow or GameState.suppress_affection_notify:
		return
	if affection_toast != null:
		affection_toast.push_rank_up(id, new_rank)


func _on_leveled_up(lv: int) -> void:
	var txt := Loc.tf("combat.toast.level_up_fmt", {"lv": lv})
	if action_hud != null and action_hud.visible:
		action_hud.toast(txt, Color(1.0, 0.9, 0.55))
		var c := _stage_action_combat()
		if c != null and c.has_method("refresh_skill_hud"):
			c.call("refresh_skill_hud")
		return
	if not busy and (dialogue == null or not dialogue.active) and current_stage != "" and current_stage != STAGE_TITLE and current_stage != STAGE_END:
		call_deferred("_level_up_toast_line", txt)


func _level_up_toast_line(txt: String) -> void:
	if busy or (dialogue != null and dialogue.active):
		return
	_toast_line(txt)


## v1.20.1：队友升级（GameState 共享经验触发）：刷新在场队友血量上限/防御，并提示
func _on_teammate_leveled_up(member_id: String, lv: int) -> void:
	var c := _stage_action_combat()
	if c != null and c.has_method("refresh_teammate_stats"):
		c.refresh_teammate_stats(member_id)
	var txt := Loc.tf("combat.toast.teammate_level_up_fmt", {"name": Loc.char_name(member_id), "lv": lv})
	if action_hud != null and action_hud.visible:
		action_hud.toast(txt, Color(0.82, 0.95, 1.0))
		return
	if not busy and (dialogue == null or not dialogue.active) and current_stage != "" and current_stage != STAGE_TITLE and current_stage != STAGE_END:
		call_deferred("_level_up_toast_line", txt)


func _show_backpack_message(text: String, ok: bool) -> void:
	if backpack_panel != null and backpack_panel.is_open():
		backpack_panel.show_message(text, ok)


## v1.19：背包使用复活药剂——只复活队友（玩家阵亡直接 Game Over，不能自救）
## 1 名队友阵亡直接复活；2 名同时阵亡弹出选项询问复活哪一位；无人阵亡不消耗道具
func _on_revive_potion_requested() -> void:
	var c := _stage_action_combat()
	if c == null or not c.active:
		if backpack_panel != null and backpack_panel.is_open():
			backpack_panel.show_message(Loc.t("ui.backpack.no_dead_teammate"), false)
		AudioManager.play_sfx("ui_error.ogg", -10.0)
		return
	var dead := c.get_dead_teammates()
	if dead.is_empty():
		if backpack_panel != null and backpack_panel.is_open():
			backpack_panel.show_message(Loc.t("ui.backpack.no_dead_teammate"), false)
		AudioManager.play_sfx("ui_error.ogg", -10.0)
		return
	if dead.size() == 1:
		_consume_revive_potion(c, str((dead[0] as Dictionary).get("id", "")))
		return
	# 多名队友阵亡：先收起背包，弹出选项询问要复活哪一位
	if backpack_panel != null and backpack_panel.is_open():
		backpack_panel.close()
	_lock_player()
	_set_action_combat_ui_paused(true)
	var choices: Array = []
	for d_v in dead:
		var d: Dictionary = d_v
		var did := str(d.get("id", ""))
		choices.append({"id": did, "text": Loc.tf("ui.revive.pick_fmt", {"name": str(d.get("name", ""))}), "effect": {"dungeon_choice_pick": did}})
	choices.append({"id": "cancel", "text": Loc.t("ui.revive.cancel"), "effect": {"dungeon_choice_pick": ""}})
	var picked := await _dungeon_play_choice("ui.revive.pick_prompt", choices)
	_set_action_combat_ui_paused(false)
	if current_stage != STAGE_DUNGEON or not _dungeon_active:
		return
	if picked != "" and c != null and c.active:
		_consume_revive_potion(c, picked)


func _consume_revive_potion(c: ActionCombat, id: String) -> void:
	if c == null or id == "" or GameState.item_count("revive_potion") <= 0:
		return
	if not c.revive_teammate(id):
		return
	GameState.add_item("revive_potion", -1)
	var nm := Loc.char_name(id)
	if action_hud != null:
		action_hud.toast(Loc.tf("ui.revive.ok_fmt", {"name": nm}), Color(0.62, 0.95, 1.0))
	if backpack_panel != null and backpack_panel.is_open():
		backpack_panel.show_message(Loc.tf("ui.revive.ok_fmt", {"name": nm}), true)
	_dungeon_party_state = c.get_party_state()


func _menu_allowed() -> bool:
	if current_stage == "" or current_stage == STAGE_TITLE or current_stage == STAGE_END:
		return false
	if current_stage == STAGE_DAILY:
		return false
	if dialogue.active or confirm.is_open() or _stealth_active:
		return false
	# 镜中世界（镜界地牢 / 第 1 层 / 镜界教学战斗）全程显示战斗 HUD，
	# 但右上角菜单必须可用（背包回血等）；关键日剧情战（current_stage="story" 的 StoryCombat）
	# 与非镜中世界的战斗仍隐藏菜单（避免剧情战里用返地灵脱离 StoryDirector 流程）。
	var in_mirror_combat := current_stage in [STAGE_DUNGEON, STAGE_FLOOR1, STAGE_ARENA] \
		and GameState.in_mirror_world \
		and _stage_action_combat() != null \
		and action_hud != null and action_hud.visible
	if story != null and story.active and not in_mirror_combat:
		return false
	if action_hud != null and action_hud.visible and not in_mirror_combat:
		return false
	return not busy


## 当前场景上的实时动作战斗节点（MirrorArena / MirrorFloor1 / MirrorDungeon 的子节点 "ActionCombat"；
## 关键日剧情战是 StoryDirector 挂的 "StoryCombat"）
func _stage_action_combat() -> ActionCombat:
	if stage_obj == null:
		return null
	var c := stage_obj.get_node_or_null("ActionCombat") as ActionCombat
	if c != null:
		return c
	return stage_obj.get_node_or_null("StoryCombat") as ActionCombat


## 右上角面板打开期间暂停实时战斗；关闭面板时把 GameState 的回血结果同步回战斗
func _set_action_combat_ui_paused(paused: bool) -> void:
	var c := _stage_action_combat()
	if c != null:
		c.set_ui_paused(paused)


func _update_top_menu() -> void:
	if top_menu == null:
		return
	var allowed := _menu_allowed()
	var tmode := "all"
	if current_stage in [STAGE_LAB_ENTRANCE, STAGE_LAB_CORRIDOR, STAGE_LAB_ROOM]:
		tmode = "settings"
	elif _daily3d_active and _daily3d_phase not in ["night_hall", "night_dungeon"]:
		tmode = "daily"
	top_menu.set_mode(tmode)
	top_menu.set_available(allowed)


func _on_locale_changed(_loc: String) -> void:
	_font = Loc.font()
	if interact_btn != null:
		interact_btn.add_theme_font_override("font", _font)
		interact_btn.text = Loc.t("ui.hud.talk")
	GameState.refresh_locale()
	_update_time_hud()
	if current_stage == STAGE_END and end_layer != null:
		_show_end_screen(_end_mode)


# ---------------------------------------------------------------- 世界管理

## 从 scenes/maps/ 实例化一个地图场景（一个地图 = 一个 .tscn）
func _load_map(key: String) -> StageBase:
	var path: String = str(MAP_SCENES.get(key, ""))
	if path == "":
		push_warning("missing map key: " + key)
		return null
	var ps: PackedScene = load(path)
	if ps == null:
		push_warning("missing map scene: " + path)
		return null
	var st := ps.instantiate() as StageBase
	if st != null:
		st.name = key.to_pascal_case()
	return st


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
	_player_lying = false
	_home_living_armed = false
	_home_exit_armed = false
	_school_exit_armed = false
	_corridor_listened = false
	_hall_doctor_armed = false
	_hall_tower_armed = false
	_hall_exit_need_leave = false
	_hall_teleport_need_leave = false
	if action_hud != null:
		action_hud.set_active(false)
	GameState.in_mirror_world = false
	_stealth_active = false
	if stealth != null:
		stealth.stop()
	if _night_tint != null:
		_night_tint.visible = false
	_near_save = ""
	_hall_exit_armed = false
	_home_install_armed = false
	_home_sleep_armed = false
	_home_night_menu_armed = false
	_floor_return_confirm = false
	_floor_chest_done = false
	_floor_stairs_told = false
	_near_door = {}
	_school_explore = false
	_club_explore = false
	_club_story = false
	_club_mirror_told = false
	_zone_story = false
	_club_corridor_listened = false
	_daily3d_night_mode = ""
	_clear_night_patrols()
	_town_loc = ""
	_dungeon_active = false
	_dungeon_context = ""
	_dungeon_room_id = ""
	_dungeon_portal_cd = 0.0
	_dungeon_locked_toast_cd = 0.0
	_dungeon_return_confirming = false
	_dungeon_auto_t = 0.0
	_dungeon_auto_leg_to = ""
	_dungeon_auto_leg_phase = 0
	_dungeon_finish_notified = false
	_shop_from_dungeon = false
	_merchant_room = {}
	_merchant_room_id = ""
	_climb_radio_cooling = false
	_hall_tower_need_leave = false
	_dungeon_climb_need_leave = false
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
	dialogue.speaker_alias = _dialogue_speaker_aliases()
	dialogue.play_scene(scene_id)
	await dialogue.finished
	dialogue.speaker_alias = {}
	_clear_dialogue_focus()


## 第一天教室：还没对话过的同学不立刻显示真名（提示与对白名牌都显示「同班同学」）
func _dialogue_speaker_aliases() -> Dictionary:
	var out: Dictionary = {}
	if current_stage == STAGE_SCHOOL and day == 1 and not _evening_study_active:
		var alias := Loc.t("ui.hud.unknown_classmate")
		for nid in ["xia_zhi", "gu_qinglan", "zhou_hang"]:
			if not GameState.talked(nid):
				out[nid] = alias
	return out


func _npc_display_name(id: String) -> String:
	if current_stage == STAGE_SCHOOL and day == 1 and not _evening_study_active:
		if ["xia_zhi", "gu_qinglan", "zhou_hang"].has(id) and not GameState.talked(id):
			return Loc.t("ui.hud.unknown_classmate")
	return DialogueDB.char_name(id)


# ---------------------------------------------------------------- 序章 · 镜界研究所（七年前实验室 · 三张地图）
# 地图 1 lab_entrance（T 形通道/电梯厅，黑衣人撞人）→ 地图 2 lab_corridor（玻璃观察走廊）→ 地图 3 lab_room（三号镜室 · 事故）

func _enter_lab_entrance(skip_intro: bool) -> void:
	current_stage = STAGE_LAB_ENTRANCE
	busy = true
	_clear_world()
	GameState.set_objective_key("obj.lab.corridor")
	var st := _load_map("lab_entrance") as LabEntranceStage
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	if player != null and player.model != null:
		player.model.rotation_degrees = Vector3(0.0, st.spawn_yaw, 0.0)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -13.0)
	await hud.fade_to(0.0, 0.45)
	if skip_intro:
		_unlock_player()
		return
	player.locked = true
	joystick.enabled = false
	interact_btn.visible = false
	await hud.title_card(Loc.t("title.prologue"), Loc.t("title.prologue_sub"), 1.5)
	_unlock_player()


## 场景 1 撞人过场：黑衣人从电梯厅分支快步撞上许闻 → 对白「你怎么回事？走路不长眼睛吗？」→ 黑衣人不说话快步离开
func _on_lab_bump_triggered() -> void:
	var st := stage_obj as LabEntranceStage
	if st == null or st.bump_done or busy:
		return
	st.bump_done = true
	_lock_player()
	if player != null and player.model != null:
		var to_branch := LabEntranceStage.BUMP_POINT - player.position
		to_branch.y = 0.0
		if to_branch.length() > 0.05:
			player.model.rotation.y = atan2(to_branch.x, to_branch.z)
	await st.bump_walk_in(player.position)
	if not is_instance_valid(st) or stage_obj != st or current_stage != STAGE_LAB_ENTRANCE or player == null:
		return
	cam.add_shake(0.08, 0.18)
	AudioManager.play_sfx("hit_heavy.ogg", -11.0)
	await _play_dialogue("lab_bump")
	if not is_instance_valid(st) or stage_obj != st or current_stage != STAGE_LAB_ENTRANCE or player == null:
		return
	await st.bump_walk_away(player.position)
	if not is_instance_valid(st) or stage_obj != st or current_stage != STAGE_LAB_ENTRANCE or player == null:
		return
	if player.model != null:
		player.model.rotation_degrees = Vector3(0.0, st.spawn_yaw, 0.0)   # 撞人后转回面向北（继续向上走）
	_unlock_player()


## 场景 1 → 场景 2（玻璃观察走廊；开场广播 lab_broadcast 移到走廊开场，与 bg 及「尽头三号镜室」文本一致）
func _goto_lab_corridor() -> void:
	if busy:
		return
	_lock_player()
	AudioManager.play_sfx("door_open.ogg", -6.0)
	await hud.fade_to(1.0, 0.35)
	_clear_world()
	current_stage = STAGE_LAB_CORRIDOR
	GameState.set_objective_key("obj.lab.corridor_talk")
	var st := _load_map("lab_corridor") as LabCorridorStage
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	if player != null and player.model != null:
		player.model.rotation_degrees = Vector3(0.0, st.spawn_yaw, 0.0)
	_show_gameplay_ui()
	player.locked = true
	joystick.enabled = false
	AudioManager.play_bgm(st.bgm, true, -13.0)
	await hud.fade_to(0.0, 0.4)
	await hud.title_card(Loc.t("title.lab_corridor"), Loc.t("title.lab_corridor_sub"), 1.3)
	await _play_dialogue("lab_broadcast")
	_unlock_player()


## 调试入口 --stage=lab_corridor（直接进场景 2）
func _enter_lab_corridor(skip_intro: bool) -> void:
	current_stage = STAGE_LAB_CORRIDOR
	busy = true
	_clear_world()
	GameState.set_objective_key("obj.lab.corridor_talk")
	var st := _load_map("lab_corridor") as LabCorridorStage
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	if player != null and player.model != null:
		player.model.rotation_degrees = Vector3(0.0, st.spawn_yaw, 0.0)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -13.0)
	await hud.fade_to(0.0, 0.45)
	if skip_intro:
		_unlock_player()
		return
	player.locked = true
	joystick.enabled = false
	await hud.title_card(Loc.t("title.lab_corridor"), Loc.t("title.lab_corridor_sub"), 1.3)
	await _play_dialogue("lab_broadcast")
	_unlock_player()


func _goto_lab_room() -> void:
	_lock_player()
	AudioManager.play_sfx("door_open.ogg", -6.0)
	await hud.fade_to(1.0, 0.35)
	_clear_world()
	current_stage = STAGE_LAB_ROOM
	GameState.set_objective_key("obj.lab.room")
	var st := _load_map("lab_room") as LabRoomStage
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	if player != null and player.model != null:
		player.model.rotation_degrees = Vector3(0.0, st.spawn_yaw, 0.0)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	AudioManager.play_bgm(st.bgm, true, -14.0)
	await hud.fade_to(0.0, 0.4)
	await hud.title_card(Loc.t("title.lab_room"), Loc.t("title.lab_room_sub"), 1.3)
	await _play_dialogue("lab_experiment")
	await _run_accident_sequence()


func _run_accident_sequence() -> void:
	var st := stage_obj as LabRoomStage
	if st != null:
		st.set_alarm(true)
	hud.set_alarm(true, Loc.t("ui.hud.alarm"))
	cam.add_shake(0.12, 0.55)
	AudioManager.play_sfx("ui_error.ogg", -5.0)
	AudioManager.play_sfx("mirror_portal.ogg", -6.0)
	await _wait(1.5)
	AudioManager.stop_bgm()
	AudioManager.play_sfx("glass_break.ogg", 0.0)
	AudioManager.play_sfx("hit_heavy.ogg", 0.0)
	cam.add_shake(0.45, 0.45)
	if st != null:
		st.boost_mirror(5.0)
	hud.flash(Color(1, 1, 1), 0.45)
	await _wait(0.5)
	await hud.fade_to(1.0, 0.1)
	hud.set_alarm(false)
	cam.stop_shake()
	await _wait(0.9)
	await hud.black_text(Loc.t("black.accident1"), 1.5)
	await hud.black_text(Loc.t("black.accident2"), 1.5)
	await hud.black_text(Loc.t("black.accident3"), 1.7)
	await hud.title_card(Loc.t("title.seven_years"), "", 1.8)
	if st != null and is_instance_valid(st):
		st.set_alarm(false)   # 复位共享警报材质，避免后续复用 lab_room 时警报灯常亮
	_enter_home_day1()


# ---------------------------------------------------------------- 第一天 · 家

func _build_home(mode: String, spawn: Vector3, bgm_vol: float) -> HomeStage:
	_clear_world()
	current_stage = STAGE_HOME
	var st := _load_map("home") as HomeStage
	st.mode = mode
	if spawn != Vector3.ZERO:
		st.spawn_point = spawn
	add_child(st)
	stage_obj = st
	if _night_tint != null:
		_night_tint.visible = mode == "night" or mode == "late_night"
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	AudioManager.play_bgm(st.bgm, true, bgm_vol)
	return st


func _enter_home_day1() -> void:
	busy = true
	_build_home("morning", HomeStage.BED_WAKE_POS, -12.0)
	_set_player_lying(true)
	GameState.set_objective_key("obj.home.wake")
	await hud.fade_to(0.0, 0.6)
	await hud.title_card(Loc.t("title.home"), Loc.t("title.home_sub"), 1.4)
	await _play_dialogue("home_morning")
	await _stand_up_from_bed()
	GameState.set_flag("home_morning_done")
	GameState.set_objective_key("obj.home.living")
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


func _play_home_livingroom() -> void:
	_lock_player()
	await _play_dialogue("home_livingroom")
	GameState.set_flag("home_livingroom_done")
	_home_living_armed = false
	GameState.set_objective_key("obj.home.exit")
	_home_exit_armed = true
	_unlock_player()


# ---------------------------------------------------------------- 第一天 · 临江二中（教室：上课 → 下课 → 认识同学 → 放学）

func _goto_school(d: int) -> void:
	day = d
	_lock_player()
	AudioManager.play_sfx("door_open.ogg", -6.0)
	await hud.fade_to(1.0, 0.4)
	_clear_world()
	current_stage = STAGE_SCHOOL
	school_npcs = SCHOOL_DAY1
	GameState.talk_count.clear()
	GameState.set_objective("")
	# 旧教室场景（scenes/maps/classroom.tscn）：上课中只放讲台上的陈立
	var st := _load_map("classroom") as ClassroomStage
	st.phase = "class"
	st.spawn_point = ClassroomStage.DOOR_POINT
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	AudioManager.play_bgm(st.bgm, true, -10.0)
	# 第一天：进教室后站到讲台前（黑屏中就位，淡入时已在讲台边）
	player.position = ClassroomStage.FRONT_POINT
	if player.model != null:
		player.model.rotation_degrees = Vector3(0.0, 0.0, 0.0)
	cam.snap()
	await hud.fade_to(0.0, 0.5)
	await hud.title_card(Loc.t("title.day1"), Loc.t("title.day1_sub"), 1.4)
	# 陈立向全班介绍转学生，让林昼去靠窗第三排坐下（上课期间不能乱走）
	await _play_dialogue("class_intro")
	await _goto_class_seat()
	# 第一节 · 数学（玩家锁定，只有对白与过场）
	await hud.title_card(Loc.t("title.math"), Loc.t("title.math_sub"), 1.2)
	await _play_dialogue("class_lesson")
	await hud.fade_to(1.0, 0.35)
	await hud.black_text("……", 0.8)
	await hud.black_text(Loc.t("black.bell"), 1.0)
	# 下课：主角从座位起身站到过道，陈立离开教室，同学们起身走动，三位可对话同学 + 头顶星标出现
	if player != null:
		if player.rig != null:
			player.rig.sitting = false
			player.rig.moving = false
		player.position = ClassroomStage.SEAT_POINT
		if player.model != null:
			player.model.rotation_degrees = Vector3(0.0, 0.0, 0.0)
		cam.snap()
	st.start_break()
	_bind_wanderers()
	await hud.fade_to(0.0, 0.45)
	await _play_dialogue("class_break")
	GameState.set_flag("class_break_done")
	_update_school_objective()
	_school_exit_armed = true
	_unlock_player()


func _bind_wanderers() -> void:
	if stage_obj == null or player == null:
		return
	for w in stage_obj.wanderers:
		w.player = player
		# 纯氛围游走者（例如教室课间后排同学 no_block）不加入玩家碰撞，避免窄过道互锁
		if w.has_meta("no_block") and bool(w.get_meta("no_block")):
			continue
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
		# 坐到自己座位（靠窗第 3 排）：坐姿 + 面向黑板，上课期间保持就座
		player.position = ClassroomStage.SEAT_SIT_POS
		if player.model != null:
			player.model.rotation_degrees = Vector3(0.0, 180.0, 0.0)
		if player.rig != null:
			player.rig.sitting = true
			player.rig.moving = false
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
	_school_story_exit = ""
	_day1_end()


## 第一天放学 → 合并进「第一章 · 镜之门」：放学后被留下打扫卫生、最后一个走
func _day1_end() -> void:
	_lock_player()
	AudioManager.play_sfx("door_open.ogg", -6.0)
	await _play_dialogue("school_end")
	_enter_classroom_clean()


# ================================================================ 第一章 · 镜之门（放学后 → 镜中世界 → 镜中大厅 → 队长）

## 1. 教室 · 放学后打扫（scenes/maps/classroom_clean.tscn）
func _enter_classroom_clean() -> void:
	_clear_world()
	current_stage = STAGE_CLEAN
	busy = true
	var st := _load_map("classroom_clean") as ClassroomCleanStage
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	AudioManager.play_bgm(st.bgm, true, -12.0)
	await hud.fade_to(0.0, 0.5)
	await hud.title_card(Loc.t("title.clean"), Loc.t("title.clean_sub"), 1.4)
	GameState.set_objective_key("obj.clean")
	await _play_dialogue("p_classroom")
	_unlock_player()


## 2. 走廊 · 偷听争吵（scenes/maps/school_corridor.tscn）
func _goto_corridor() -> void:
	_lock_player()
	_school_story_exit = ""
	AudioManager.play_sfx("door_open.ogg", -6.0)
	await hud.fade_to(1.0, 0.35)
	_clear_world()
	current_stage = STAGE_CORRIDOR
	var st := _load_map("school_corridor") as SchoolCorridorStage
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	AudioManager.play_bgm(st.bgm, true, -12.0)
	await hud.fade_to(0.0, 0.5)
	GameState.set_objective_key("obj.corridor")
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
	GameState.set_objective_key("obj.corridor_door")
	_unlock_player()


## 2（v1.1 起）. 社团部门走廊 · 偷听（scenes/maps/school_1f_clubs.tscn 剧情模式）
## 值日结束后强制传送到这里：只走「听到声音 → 好奇走到魔术部门口 → 偷听 → 推门进社团教室」，不允许自由探索学校
func _goto_club_corridor() -> void:
	_lock_player()
	_school_story_exit = ""
	AudioManager.play_sfx("door_open.ogg", -6.0)
	await hud.fade_to(1.0, 0.35)
	_clear_world()
	current_stage = STAGE_SCHOOL_ZONE
	_zone_story = true
	_zone_guard = 0.9
	var st := _load_map("school_1f_clubs") as SchoolZoneStage
	stage_obj = st
	add_child(st)
	var sp := st.spawn_pos("from_east_upper")
	_setup_player(st, sp.pos, st.player_model)
	if player.model != null:
		player.model.rotation_degrees = Vector3(0.0, float(sp.yaw), 0.0)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	AudioManager.play_bgm(st.bgm, true, -12.0)
	await hud.fade_to(0.0, 0.5)
	# 自动旁白：听见活动室里的声音（好奇）
	_lock_player()
	await _play_dialogue("p_club_corridor")
	GameState.set_objective_key("obj.club_corridor")
	_unlock_player()


## 社团部门走廊：走近魔术部门口 → 偷听争吵（p_corridor）→ 门没锁（open_club_door）
func _on_club_corridor_listen() -> void:
	if _club_corridor_listened or busy:
		return
	_club_corridor_listened = true
	_lock_player()
	await _play_dialogue("p_corridor")
	var st := stage_obj as SchoolZoneStage
	if st != null:
		st.open_club_door()
	AudioManager.play_sfx("door_open.ogg", -8.0)
	GameState.set_objective_key("obj.club_corridor_enter")
	_unlock_player()


## 3. 社团教室 · 镜门（scenes/maps/clubroom.tscn）
func _goto_clubroom() -> void:
	_lock_player()
	AudioManager.play_sfx("door_open.ogg", -6.0)
	await hud.fade_to(1.0, 0.3)
	_clear_world()
	current_stage = STAGE_CLUBROOM
	var st := _load_map("clubroom") as ClubroomStage
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	AudioManager.play_bgm(st.bgm, true, -12.0)
	await hud.fade_to(0.0, 0.45)
	_club_story = true
	_club_explore = false
	_club_mirror_told = false
	GameState.set_objective_key("obj.clubroom")
	_unlock_player()


## 第一章剧情：还没碰镜子就从南门出去 → 回到社团部门走廊（门已推开，可再进）
func _on_clubroom_story_exit() -> void:
	if busy:
		return
	_lock_player()
	AudioManager.play_sfx("door_open.ogg", -10.0)
	await hud.fade_to(1.0, 0.26)
	_clear_world()
	current_stage = STAGE_SCHOOL_ZONE
	_zone_story = true
	_club_corridor_listened = true
	_zone_guard = 0.9
	var st := _load_map("school_1f_clubs") as SchoolZoneStage
	stage_obj = st
	add_child(st)
	st.open_club_door()
	var sp := st.spawn_pos("from_magic")
	_setup_player(st, sp.pos, st.player_model)
	if player.model != null:
		player.model.rotation_degrees = Vector3(0.0, float(sp.yaw), 0.0)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -12.0)
	await hud.fade_to(0.0, 0.32)
	GameState.set_objective_key("obj.club_corridor_enter")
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


## 4. 镜中世界 · 实时动作战斗教学（scenes/maps/mirror_arena.tscn）
func _goto_arena() -> void:
	_clear_world()
	GameState.in_mirror_world = true
	current_stage = STAGE_ARENA
	busy = true
	var st := _load_map("mirror_arena") as MirrorArenaStage
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	AudioManager.play_bgm(st.bgm, true, -12.0)
	await hud.fade_to(0.0, 0.5)
	await hud.title_card(Loc.t("title.mirror_world"), Loc.t("title.mirror_world_sub"), 1.2)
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
	await hud.black_text(Loc.t("black.defeated1"), 0.9)
	await hud.black_text(Loc.t("black.defeated2"), 0.6)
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


## 5. 镜中大厅（主城，scenes/maps/mirror_hall.tscn）
func _goto_hall() -> void:
	_lock_player()
	await hud.fade_to(1.0, 0.45)
	_clear_world()
	GameState.in_mirror_world = true
	GameState.refill_ammo()   # v2.8：进入镜中大厅自动补满武器弹药
	current_stage = STAGE_HALL
	_hall_daily_active = false
	_hall_daily_floor = 1
	var st := _load_map("mirror_hall") as MirrorHallStage
	st.teleport_floor = 1
	st.teleport_enabled = false      # 第一章大厅当前流程只走博士，入场即隐藏传送装置（避免过场中途突然消失）
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	AudioManager.play_bgm(st.bgm, true, -12.0)
	await hud.fade_to(0.0, 0.55)
	await hud.title_card(Loc.t("title.hall"), Loc.t("title.hall_sub"), 1.4)
	await _play_dialogue("p_hall_arrive")
	_hall_doctor_armed = true
	_hall_tower_armed = false
	_hall_exit_armed = false
	st.set_teleport_visible(false)
	GameState.set_objective_key("obj.hall.doctor")
	_unlock_player()


func _on_hall_doctor() -> void:
	if not _hall_doctor_armed:
		return
	_hall_doctor_armed = false
	_lock_player()
	GameState.set_objective("")
	await _play_dialogue("p_hall_doctor")
	await _play_dialogue("p_hall_captain")
	await _play_dialogue("p_hall_go_home")
	_goto_evening_study()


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



# ---------------------------------------------------------------- 新流程：晚自习 → 回家装镜界装置 → 凌晨潜入 → 镜界第 1 层 → 商店/存档/城镇

func _update_time_hud() -> void:
	if hud == null:
		return
	if TimeSystem.active and current_stage != STAGE_DAILY and (action_hud == null or not action_hud.visible):
		hud.set_time_text(TimeSystem.time_text())
	else:
		hud.set_time_text("")


func _goto_evening_study() -> void:
	_lock_player()
	AudioManager.play_sfx("door_open.ogg", -6.0)
	await hud.fade_to(1.0, 0.4)
	_clear_world()
	current_stage = STAGE_CLEAN
	TimeSystem.begin("2009-03-01", "evening_study")
	var st := _load_map("classroom_clean") as ClassroomCleanStage
	stage_obj = st
	add_child(st)
	_setup_player(st, ClassroomCleanStage.SEAT_POINT, st.player_model)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	AudioManager.play_bgm(st.bgm, true, -13.0)
	await hud.fade_to(0.0, 0.5)
	await hud.title_card(Loc.t("title.evening_study"), Loc.t("title.evening_study_sub"), 1.3)
	GameState.set_objective("")
	_update_time_hud()
	await _play_dialogue("p_evening_study")
	await hud.fade_to(1.0, 0.4)
	await hud.black_text(Loc.t("black.evening_study_end"), 1.0)
	_enter_home_night_install()


func _enter_home_night_install() -> void:
	_clear_world()
	current_stage = STAGE_HOME
	TimeSystem.begin("2009-03-01", "night")
	_build_home("night", HomeStage.BED_SIDE_POINT, -13.0)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	await hud.fade_to(0.0, 0.5)
	await hud.title_card(Loc.t("title.home_night"), Loc.t("title.home_night_sub"), 1.3)
	GameState.set_objective_key("stealth.install")
	_home_install_armed = true
	_update_time_hud()
	_unlock_player()


func _on_home_mirror_install() -> void:
	if not _home_install_armed or busy or dialogue.active:
		return
	_home_install_armed = false
	_lock_player()
	var st := stage_obj as HomeStage
	if st != null:
		st.boost_mirror(1.4)
	AudioManager.play_sfx("ui_confirm.ogg", -8.0)
	await _play_dialogue("p_home_mirror_install")
	GameState.set_flag("home_mirror_device_installed")
	GameState.set_objective_key("stealth.sleep_objective")
	_home_sleep_armed = true
	_unlock_player()


func _on_home_night_sleep() -> void:
	if not _home_sleep_armed or busy or dialogue.active:
		return
	_home_sleep_armed = false
	_lock_player()
	await hud.fade_to(1.0, 0.5)
	await hud.title_card(Loc.t("title.late_night"), Loc.t("title.late_night_sub"), 1.4)
	_enter_home_late_night()


func _enter_home_late_night() -> void:
	_clear_world()
	current_stage = STAGE_HOME
	TimeSystem.set_slot("late_night")
	_build_home("late_night", HomeStage.BED_SIDE_POINT, -18.0)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	if _night_tint != null:
		_night_tint.visible = true
	await hud.fade_to(0.0, 0.6)
	GameState.set_objective("")
	_update_time_hud()
	await _play_dialogue("p_late_night_intro")
	GameState.set_objective_key("stealth.objective")
	# 作者规则：3/1 凌晨（第一次进镜界）是新手教程；3/2 凌晨起教程结束，警觉条满格会被发现
	var is_tut := TimeSystem.date_str() < "2009-03-02" and not bool(GameState.get_flag("stealth_tutorial_done", false))
	stealth.start(player, stealth_hud, is_tut)
	_stealth_active = true
	_unlock_player()


func _on_stealth_tutorial_caught() -> void:
	if cam != null:
		cam.add_shake(0.12, 0.16)


func _on_stealth_caught() -> void:
	if not _stealth_active:
		return
	_stealth_active = false
	stealth.stop()
	_clear_night_patrols()
	_lock_player()
	if _daily3d_active and _daily3d_phase == "night_home":
		# v1.5 日常凌晨潜入失败：被发现 → 今晚只能老实睡觉 → 第二天
		_daily3d_night_mode = ""
		await hud.black_text(Loc.t("stealth.caught"), 0.8)
		await _play_dialogue("p_stealth_caught")
		await _wait(0.2)
		_daily3d_finish_day()
		return
	await hud.black_text(Loc.t("stealth.caught"), 0.8)
	await _play_dialogue("p_stealth_caught")
	await hud.fade_to(1.0, 0.5)
	_end_night_next_day()


func _on_stealth_success() -> void:
	if not _stealth_active:
		return
	_stealth_active = false
	stealth.stop()
	GameState.set_flag("stealth_tutorial_done")
	_lock_player()
	await hud.black_text(Loc.t("stealth.success"), 0.8)
	AudioManager.play_sfx("mirror_open.ogg", -4.0)
	AudioManager.play_sfx("mirror_portal.ogg", -6.0)
	hud.flash(Color(0.8, 0.92, 1.0), 0.4)
	await _wait(0.3)
	await hud.fade_to(1.0, 0.35)
	# 作者规则：从家里镜子进入镜界，先到研究所大厅（实验室）落脚，再自己走到镜界阶梯爬塔；不再直接丢进战斗
	_enter_hall_from_home()


## 凌晨从家里镜子进入镜界：先到镜中大厅（镜界研究所）落脚，不直接开战；走到西北角镜界阶梯才进第 1 层
func _enter_hall_from_home() -> void:
	_clear_world()
	GameState.in_mirror_world = true
	GameState.refill_ammo()   # v2.8：只有回到镜中大厅才自动补满武器弹药（玩家 + 队友）
	current_stage = STAGE_HALL
	_hall_daily_active = false
	_hall_daily_floor = 1
	busy = true
	if _night_tint != null:
		_night_tint.visible = false
	var st := _load_map("mirror_hall") as MirrorHallStage
	st.teleport_floor = clampi(maxi(1, GameState.mirror_floor), 1, 200)
	st.teleport_enabled = true
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	AudioManager.play_bgm(st.bgm, true, -12.0)
	await hud.fade_to(0.0, 0.5)
	await hud.title_card(Loc.t("title.hall"), Loc.t("title.hall_sub"), 1.3)
	_hall_doctor_armed = false
	_hall_exit_armed = false
	_hall_tower_armed = true
	_hall_teleport_need_leave = false
	_hall_tower_need_leave = false
	GameState.set_objective_key("obj.hall.tower")
	_update_time_hud()
	busy = false
	_unlock_player()


## v1.7 日常凌晨（3/3 起）从家里镜子进入镜界：先到镜中大厅整备（存档点 / 商店 / 队伍编成），
## 再从大厅西北角的镜界阶梯进入地牢；打完可从返回镜门回大厅存档，最后从入口镜门离开结束今晚。
func _enter_daily_hall(start_floor := -1, from_dungeon := false) -> void:
	_lock_player()
	# v2.5：进入新一周后首次进大厅时，补发上周已完成未领取的委托奖励（幂等）
	_settle_previous_week_quest()
	if not from_dungeon:
		await hud.fade_to(1.0, 0.28)
	_clear_world()
	GameState.in_mirror_world = true
	GameState.refill_ammo()   # v2.8：回到镜中大厅自动补满武器弹药（玩家 + 队友）
	current_stage = STAGE_HALL
	_daily3d_phase = "night_hall"
	_hall_daily_active = true
	if start_floor > 0:
		_hall_daily_floor = clampi(start_floor, 1, 200)
		GameState.mirror_floor = maxi(GameState.mirror_floor, _hall_daily_floor)
	else:
		_hall_daily_floor = clampi(maxi(1, GameState.mirror_floor), 1, 200)
	var st := _load_map("mirror_hall") as MirrorHallStage
	st.teleport_floor = _hall_daily_floor
	st.teleport_enabled = true
	stage_obj = st
	add_child(st)
	# 出生在入口镜门稍北侧（3.2）：与 EXIT_POS(4.9) 距离 1.7m，避免一进大厅就触发离开确认
	_setup_player(st, Vector3(0.0, 0.0, 3.2), st.player_model)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	if _night_tint != null:
		_night_tint.visible = false
	AudioManager.play_bgm(st.bgm, true, -12.0)
	_hall_doctor_armed = false
	_hall_tower_armed = true
	_hall_exit_armed = true
	_hall_teleport_need_leave = false
	_hall_exit_need_leave = false
	_hall_tower_need_leave = false
	# v2.7：大厅目标附带今晚爬塔剩余层数（只读 SchedulePlan，不提前清零计数）
	var hall_nb := SchedulePlan.night_brief(TimeSystem.date_str())
	GameState.set_objective_key("obj.hall.daily_tower_climb_fmt", {
		"n": _hall_daily_floor,
		"remaining": int(hall_nb.get("remaining", 0)),
		"limit": int(hall_nb.get("climb_limit", GameState.CLIMB_LIMIT)),
	})
	_update_time_hud()
	await hud.fade_to(0.0, 0.45)
	if not from_dungeon:
		await hud.title_card(Loc.t("title.hall"), Loc.t("title.hall_sub"), 1.2)
		if _daily3d_active:
			await _daily3d_play_date_events("hall")   # v2.4：大厅进入时的日期事件（如陆昭 4/16 面包屑）
	_update_time_hud()
	busy = false
	_unlock_player()


## 左侧镜界阶梯：永远从第 1 层开始爬（与门牌「通往镜界第 1 层」一致）
func _on_hall_tower_enter() -> void:
	if busy or not _hall_tower_armed or _hall_tower_need_leave:
		return
	_hall_tower_armed = false
	_start_hall_floor(1)


## 右侧镜界传送装置可直达的层数 = 已到达的最高层（至少第 1 层）
func _hall_teleport_floor() -> int:
	return clampi(maxi(1, GameState.mirror_floor), 1, 200)


## 右侧镜界传送装置：弹出楼层选择（1 .. 已到达最高层），选完从该层重新开始爬塔
func _on_hall_teleport_enter() -> void:
	if busy or not _hall_tower_armed or dialogue.active:
		return
	if floor_select_panel == null or floor_select_panel.is_open():
		return
	_lock_player()
	_floor_select_mode = "hall"
	var mx := _hall_teleport_floor()
	var cur := clampi(GameState.mirror_floor, 1, mx)
	floor_select_panel.open(mx, Loc.t("ui.floor_select.hall_title"), Loc.tf("ui.floor_select.hall_hint_fmt", {"max": mx}), cur)


## 楼层选择面板：选中楼层（面板点击时先发 floor_chosen 再发 closed）
func _on_floor_select_chosen(floor_no: int) -> void:
	var mode := _floor_select_mode
	_floor_select_mode = ""
	if mode == "hall":
		_hall_teleport_need_leave = false
		_hall_tower_armed = false
		_start_hall_floor(floor_no, true)
	elif mode == "debug":
		if current_stage == STAGE_DUNGEON and _dungeon_active:
			var ctx := _dungeon_context
			if ctx == "":
				ctx = "debug"
			await _enter_mirror_dungeon(floor_no, ctx, true)
		else:
			await _on_debug_teleport_requested("dungeon_%d" % floor_no)


## 楼层选择面板：取消/关闭（没选楼层）
func _on_floor_select_closed() -> void:
	var mode := _floor_select_mode
	_floor_select_mode = ""
	if _teleporting or current_stage == STAGE_TITLE:
		return
	if mode == "hall":
		_hall_teleport_need_leave = true
		_unlock_player()
	elif mode == "debug":
		_unlock_player()


## 调试菜单「跳转到指定楼层」：关闭设置面板后打开 1–200 层选择
func _on_debug_floor_jump_requested() -> void:
	if _teleporting:
		return
	if current_stage == STAGE_TITLE:
		return
	if floor_select_panel == null or floor_select_panel.is_open():
		return
	_close_settings_for_debug()
	_floor_select_mode = "debug"
	_lock_player()
	var cur := 1
	if current_stage == STAGE_DUNGEON and _dungeon_active:
		cur = _dungeon_floor
	else:
		cur = clampi(maxi(1, GameState.mirror_floor), 1, 200)
	floor_select_panel.open(200, Loc.t("ui.floor_select.debug_title"), Loc.t("ui.floor_select.debug_hint"), cur)


## 从镜中大厅进入指定层（左侧阶梯=第 1 层 / 右侧传送装置=最高到达层）
func _start_hall_floor(floor_no: int, from_teleport := false) -> void:
	var f := clampi(floor_no, 1, 200)
	var ctx := "daily" if _hall_daily_active else "hall"
	# v1.20：一个晚上最多爬 20 层（日常/大厅自由爬塔；剧情/调试/测试与 debug 开关不受限）
	if not await _climb_gate(ctx):
		_hall_tower_armed = true
		if from_teleport:
			_hall_teleport_need_leave = true
		else:
			_hall_tower_need_leave = true
		_unlock_player()
		return
	if _hall_daily_active:
		# 日常凌晨：先在大厅整备，再进入所选层数
		_daily3d_phase = "night_dungeon"
		if _daily3d_date != "":
			GameState.set_flag("daily_mirror_" + _daily3d_date, true)
		_enter_mirror_dungeon(f, "daily")
		return
	_enter_mirror_dungeon(f, "hall")


## 结束今晚（回家睡觉 / 被父母抓到 / 大厅「今晚休息」）→ 第二天清晨 → 进入五卷主线或日常循环
func _end_night_next_day() -> void:
	TimeSystem.next_day()
	_enter_day(TimeSystem.date_str())


func _enter_mirror_floor1(first_night := false) -> void:
	_lock_player()
	await hud.fade_to(1.0, 0.3)
	_clear_world()
	GameState.in_mirror_world = true
	current_stage = STAGE_FLOOR1
	if _night_tint != null:
		_night_tint.visible = false
	var st := _load_map("mirror_floor1") as MirrorFloor1Stage
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -12.0)
	await hud.fade_to(0.0, 0.45)
	await hud.title_card(Loc.t("floor.title"), Loc.t("title.mirror_world_sub"), 1.2)
	if first_night:
		await _play_dialogue("p_floor1_arrive")
	_setup_floor1_combat(st)
	GameState.set_objective_key("stealth.floor1_objective")
	_update_time_hud()
	_unlock_player()


func _setup_floor1_combat(st: MirrorFloor1Stage) -> void:
	if st == null or st.combat == null:
		return
	st.combat.setup(player, action_hud, joystick, cam, st.walk_bounds)
	st.combat.set_obstacles(st.obstacles)
	st.combat.auto = _auto_combat
	if not st.combat.player_died.is_connected(_on_floor_player_died):
		st.combat.player_died.connect(_on_floor_player_died)
	st.combat.start_battle(_party_ids())
	for p in MirrorFloor1Stage.ENEMY_SPAWNS:
		st.combat.spawn_enemy_at(p)


func _on_floor_player_died() -> void:
	_lock_player()
	action_hud.set_active(false)
	await hud.black_text(Loc.t("black.defeated1"), 0.9)
	await hud.black_text(Loc.t("black.defeated2"), 0.6)
	GameState.stats["hp"] = GameState.stat("max_hp")
	GameState.stats_changed.emit()
	var st := stage_obj as MirrorFloor1Stage
	if st != null and player != null:
		player.position = st.spawn_point
		_setup_floor1_combat(st)
		_unlock_player()


func _on_floor_return_portal() -> void:
	_lock_player()
	var yes: bool = await confirm.ask(Loc.t("floor.return_hub"), Loc.t("ui.confirm.yes"), Loc.t("ui.confirm.cancel"))
	if not yes:
		_floor_return_confirm = false
		_unlock_player()
		return
	var st := stage_obj as MirrorFloor1Stage
	if st != null and st.combat != null:
		st.combat.stop()
	action_hud.set_active(false)
	await hud.fade_to(1.0, 0.3)
	_enter_hall_quiet(true)


# ---------------------------------------------------------------- v1.20 防沉迷（20 层）/ 睡眠 & 猝死 / 升级提示

## 是否在调试/自动回归模式下解除 20 层爬塔上限
func _climb_limit_disabled() -> bool:
	if Settings.debug_no_floor_limit:
		return true
	if _auto_story or _debug_flow:
		return true
	return false


## 20 层上限覆盖所有可手动爬塔的上下文（含调试传送进入的地牢「debug」）；
## 仅关键日剧情（story）/自动化测试（test）不受限，且 Settings.debug_no_floor_limit / 自动回归可解除
func _climb_context_limited(ctx: String) -> bool:
	if ctx == "story" or ctx == "test":
		return false
	return not _climb_limit_disabled()


## 进入下一层前的上限检查：返回 true 可进入；false 表示已弹无线电提示并阻止
func _climb_gate(ctx: String) -> bool:
	if not _climb_context_limited(ctx):
		return true
	GameState.climb_today()
	if GameState.climb_remaining() > 0:
		return true
	await _show_climb_limit_radio()
	return false


## 博士无线电（复用 DialogueUI）：今晚已爬满 20 层
func _show_climb_limit_radio() -> void:
	if _climb_radio_cooling:
		return
	_climb_radio_cooling = true
	_lock_player()
	var key := "ui.radio.too_fast"
	dialogue.play_lines([{"speaker": "zhong_huaiyuan", "text": Loc.t(key), "key": key}], "__radio_climb_limit")
	if dialogue.active:
		await dialogue.finished
	_clear_dialogue_focus()
	_unlock_player()
	_climb_radio_cooling = false


## 标记当天凌晨去镜界爬过塔（第二天睡眠评级 -1）
func _sleep_mark_climbed(date_str: String) -> void:
	if date_str != "":
		GameState.set_flag("sleep_climbed_" + date_str, true)


## 一天结束时结算睡眠评级：当天爬过塔 → -1 格；正常睡觉/未爬塔 → +1 格（最高 A+，最低 D-）
func _apply_sleep_day_end(date_str: String) -> void:
	if date_str == "":
		return
	if bool(GameState.get_flag("sleep_climbed_" + date_str, false)):
		GameState.shift_sleep_grade(-1)
	else:
		GameState.shift_sleep_grade(1)


## 课堂趴睡：每天第一次恢复一格睡眠（最高 A+）
func _maybe_class_nap_recover() -> void:
	var ds := _daily3d_date
	if ds == "":
		return
	var key := "daily_nap_" + ds
	if bool(GameState.get_flag(key, false)):
		return
	GameState.set_flag(key, true)
	GameState.shift_sleep_grade(1)


## 睡眠评级 D- 仍选择凌晨去打怪 → 猝死 Game Over
func _run_sudden_death() -> void:
	_daily3d_night_mode = ""
	_lock_player()
	AudioManager.play_sfx("ui_error.ogg", -6.0)
	GameState.set_flag("sleep_sudden_death", true)
	var ds := _daily3d_date
	if ds != "":
		GameState.set_flag("sleep_sudden_death_" + ds, true)
	_daily3d_active = false
	_daily3d_date = ""
	_daily3d_phase = ""
	_daily3d_pending_line = ""
	_hall_daily_active = false
	_hall_daily_floor = 1
	_clear_night_patrols()
	await hud.black_text(Loc.t("ui.end.sudden_death_line1"), 1.0)
	await hud.fade_to(1.0, 0.35)
	_clear_world()
	current_stage = STAGE_END
	joystick.visible = false
	joystick.enabled = false
	_show_end_screen("sudden_death")
	await hud.fade_to(0.0, 0.4)
	busy = false


# ---------------------------------------------------------------- v1.6 镜界 200 层地牢（元气骑士式）

func _dungeon_auto_enabled() -> bool:
	if _auto_combat or _auto_story or _debug_flow:
		return true
	return dialogue != null and dialogue.auto_play


## 当前上阵队友（大厅队伍编成选择；默认顾清岚 + 夏栀）
func _party_ids() -> Array:
	return GameState.party_ids_effective()


func _dungeon_apply_difficulty(combat: ActionCombat) -> void:
	if combat == null:
		return
	var tier := float(maxi(0, _dungeon_floor - 1))
	var hp_mul := 1.0 + minf(2.2, tier * 0.024)
	var atk_mul := 1.0 + minf(1.2, tier * 0.011)
	var spd_mul := 1.0 + minf(0.30, tier * 0.0020)
	var em := NightModifier.enemy_mult(_dungeon_night_mod)   # v2.4 夜晚词条（镜潮之夜）敌方倍率
	combat.set_difficulty(hp_mul * em, atk_mul * em, spd_mul)


## 进入镜界第 floor_no 层（context：daily=日常凌晨 / hall=大厅镜梯 / story=关键日剧情 / debug / test）
## bypass_climb=true：调试跳层不计数、不受 20 层上限影响
func _enter_mirror_dungeon(floor_no: int, context: String, bypass_climb := false) -> void:
	# v1.19：判断是否同一轮爬塔的续层（上楼/调试跳层）——阵亡队友必须保持阵亡
	var continuing := _dungeon_active and current_stage == STAGE_DUNGEON
	if continuing:
		var old_st := stage_obj as MirrorDungeonStage
		if old_st != null and old_st.combat != null:
			var pstate := old_st.combat.get_party_state()
			if not pstate.is_empty():
				_dungeon_party_state = pstate
	# v1.20.1：日常/大厅/调试传送进入的地牢都按层计数（每天最多 20 层；入口已由 _climb_gate 检查）
	var counted_climb := context in ["daily", "hall", "debug"] and not bypass_climb and not _climb_limit_disabled()
	if counted_climb:
		GameState.climb_add(1)
	_lock_player()
	await hud.fade_to(1.0, 0.3)
	_clear_world()
	_dungeon_active = true
	_dungeon_context = context
	_dungeon_floor = clampi(floor_no, 1, 200)
	_dungeon_room_id = ""
	_dungeon_portal_cd = 1.0
	_dungeon_locked_toast_cd = 0.0
	_dungeon_return_confirming = false
	_dungeon_auto_t = 0.0
	_dungeon_auto_leg_to = ""
	_dungeon_auto_leg_phase = 0
	_dungeon_finish_notified = false
	_dungeon_climb_need_leave = false
	if not continuing:
		_dungeon_party_state = {}
	else:
		# 续层：活着的队友在镜梯处休整回满血；阵亡的保持阵亡（需要复活药剂或离开迷宫）
		for pid in _dungeon_party_state.keys():
			var pst: Dictionary = _dungeon_party_state[pid]
			if bool(pst.get("alive", true)):
				pst["hp"] = int(pst.get("max_hp", 80))
	GameState.in_mirror_world = true
	current_stage = STAGE_DUNGEON
	if _night_tint != null:
		_night_tint.visible = false
	if context == "daily" or context == "hall" or context == "debug" or context == "test":
		GameState.mirror_floor = maxi(GameState.mirror_floor, _dungeon_floor)
	if context == "daily":
		_daily3d_phase = "night_dungeon"
		if _daily3d_date != "":
			GameState.set_flag("daily_mirror_" + _daily3d_date, true)
	GameState.stats["hp"] = GameState.stat("max_hp")
	GameState.stats_changed.emit()
	var st := _load_map("mirror_dungeon") as MirrorDungeonStage
	if st == null:
		_unlock_player()
		return
	st.floor_num = _dungeon_floor
	# v2.4 夜晚词条：daily 上下文每晚掷一次（同晚多层保持，flag 入档）；其余上下文恒为 normal
	if context == "daily" and _daily3d_date != "":
		var rolled_key := "nightmod_" + _daily3d_date
		if not bool(GameState.get_flag(rolled_key, false)):
			_dungeon_night_mod = NightModifier.roll_for_date(_daily3d_date)
			GameState.set_flag(rolled_key, true)
			GameState.set_flag("nightmod_val_" + _daily3d_date, _dungeon_night_mod)
		else:
			_dungeon_night_mod = str(GameState.get_flag("nightmod_val_" + _daily3d_date, "normal"))
	else:
		_dungeon_night_mod = "normal"
	if "night_mod" in st:
		st.night_mod = _dungeon_night_mod
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	if player != null and player.model != null:
		player.model.rotation_degrees = Vector3(0.0, st.spawn_yaw, 0.0)
	# 调试入口（--stage=dungeon_*）：--at=x,z 在玩家创建后放到指定坐标（仅 context=="debug"，不影响 daily/hall/story/test）
	if context == "debug" and _debug_at_set and player != null:
		player.position = Vector3(_debug_at.x, 0.0, _debug_at.y)
		if cam != null:
			cam.snap()
	_show_gameplay_ui()
	_lock_player()
	AudioManager.play_bgm(st.bgm, true, -12.0)
	await hud.fade_to(0.0, 0.4)
	var theme_name := Loc.t("dungeon.theme." + st.theme_id)
	var floor_kind := st.floor_kind
	var kind_name := Loc.t(DungeonFloorKind.label_key(floor_kind))
	var dungeon_sub := Loc.tf("dungeon.subtitle_fmt", {"theme": theme_name, "n": _dungeon_floor})
	if floor_kind != "normal":
		dungeon_sub = Loc.tf("dungeon.subtitle_kind_fmt", {"theme": theme_name, "n": _dungeon_floor, "kind": kind_name})
	await hud.title_card(Loc.tf("dungeon.title_fmt", {"n": _dungeon_floor}), dungeon_sub, 1.15)
	# v2.7：每 20 层新主题层区首层播一次层区大标题（第 21、41、61… 层）
	if _dungeon_floor > 1 and (_dungeon_floor - 1) % 20 == 0:
		var seg_from := _dungeon_floor
		var seg_to := mini(200, seg_from + 19)
		await hud.title_card(
			Loc.tf("dungeon.theme_sector_title_fmt", {"theme": theme_name}),
			Loc.tf("dungeon.theme_sector_sub_fmt", {"from": seg_from, "to": seg_to}),
			0.95)
	if not _dungeon_active or current_stage != STAGE_DUNGEON:
		return
	_setup_dungeon_combat(st)
	if action_hud != null:
		action_hud.set_floor_label(_dungeon_floor, floor_kind)
	_dungeon_room_id = st.spawn_room_id
	var er: Dictionary = st.get_room(_dungeon_room_id)
	if not er.is_empty():
		er["visited"] = true
	_dungeon_update_objective(st)
	if action_hud != null:
		action_hud.toast(Loc.tf("dungeon.toast.enter_fmt", {"n": _dungeon_floor, "theme": theme_name}), Color(0.82, 0.94, 1.0))
		if _dungeon_night_mod != "normal":
			action_hud.toast(Loc.tf("nightmod.toast_fmt", {"mod": Loc.t(NightModifier.display_key(_dungeon_night_mod))}), Color(0.95, 0.75, 1.0))
		if floor_kind != "normal":
			action_hud.toast(Loc.t(DungeonFloorKind.toast_key(floor_kind)), DungeonFloorKind.color(floor_kind))
		if counted_climb and GameState.climb_today() >= GameState.CLIMB_LIMIT:
			action_hud.toast(Loc.t("dungeon.toast.climb_limit_reached"), Color(0.95, 0.85, 0.55))
	_unlock_player()
	_update_time_hud()


func _setup_dungeon_combat(st: MirrorDungeonStage) -> void:
	if st == null or st.combat == null or player == null:
		return
	var combat := st.combat
	combat.setup(player, action_hud, joystick, cam, st.walk_bounds)
	combat.set_obstacles(st.obstacles)
	_dungeon_apply_difficulty(combat)
	combat.auto = _dungeon_auto_enabled()
	if not combat.player_died.is_connected(_on_dungeon_player_died):
		combat.player_died.connect(_on_dungeon_player_died)
	if not combat.battle_cleared.is_connected(_on_dungeon_room_cleared):
		combat.battle_cleared.connect(_on_dungeon_room_cleared)
	combat.start_battle(_party_ids(), _dungeon_party_state)
	_dungeon_party_state = combat.get_party_state()
	if player != null:
		player.bounds = st.walk_bounds


func _dungeon_on_room_entered(rid: String) -> void:
	if not _dungeon_active:
		return
	var st := stage_obj as MirrorDungeonStage
	if st == null or st.combat == null:
		return
	var room: Dictionary = st.get_room(rid)
	if room.is_empty():
		return
	_dungeon_room_id = rid
	var rtype := str(room.get("type", "combat"))
	if not bool(room.get("visited", false)):
		room["visited"] = true
		if action_hud != null:
			var tkey := "dungeon.room." + rtype
			action_hud.toast(Loc.t(tkey), Color(0.84, 0.94, 1.0))
	if rtype in ["combat", "elite", "boss"] and not bool(room.get("cleared", false)):
		if not bool(room.get("spawned", false)):
			_dungeon_start_room_combat(rid)
		elif player != null:
			player.bounds = st.room_combat_rect(rid)
	else:
		if player != null:
			player.bounds = st.walk_bounds
		st.combat.set_bounds(st.walk_bounds)
		if player != null:
			st.combat.snap_teammates_near(player.position, 3.2)
	_dungeon_update_objective(st)


func _dungeon_start_room_combat(rid: String) -> void:
	if not _dungeon_active or player == null:
		return
	var st := stage_obj as MirrorDungeonStage
	if st == null or st.combat == null:
		return
	var room: Dictionary = st.get_room(rid)
	if room.is_empty():
		return
	var combat := st.combat
	# 换房重开战斗前，先保存当前队伍状态（阵亡的队友不会因换房复活）
	var cur_state := combat.get_party_state()
	if not cur_state.is_empty():
		_dungeon_party_state = cur_state
	_dungeon_apply_difficulty(combat)
	combat.auto = _dungeon_auto_enabled()
	var crect := st.room_combat_rect(rid)
	combat.set_bounds(crect)
	combat.set_obstacles(st.obstacles)
	combat.start_battle(_party_ids(), _dungeon_party_state)
	_dungeon_party_state = combat.get_party_state()
	player.bounds = crect
	player.position = Vector3(
		clampf(player.position.x, crect.position.x + 0.5, crect.end.x - 0.5),
		0.0,
		clampf(player.position.z, crect.position.y + 0.5, crect.end.y - 0.5))
	combat.snap_teammates_near(player.position, 2.6)
	room["spawned"] = true
	room["cleared"] = false
	var rtype := str(room.get("type", "combat"))
	if rtype == "boss":
		var bk := str(st.boss_kind)
		if bk == "":
			bk = "shard_guardian"
		combat.spawn_boss(bk, st.boss_spawn_pos(rid))
		if action_hud != null:
			action_hud.toast(Loc.tf("dungeon.toast.enter_boss_fmt", {"n": _dungeon_floor}), Color(1.0, 0.68, 0.55))
	else:
		var base_mons: Array = room.get("monsters", [])
		# v2.7：楼层类型额外怪（怪潮普通/精英战斗房 +1、强敌层精英房 +1；不写回 room 数据）
		var mons: Array = DungeonFloorKind.runtime_monster_list(st.floor_kind, rtype, base_mons)
		var spawns: Array = st.monster_spawns(rid, mons.size())
		for i in mons.size():
			if i >= spawns.size():
				break
			combat.spawn_enemy_kind(spawns[i], str(mons[i]))
		if bool(room.get("elite", false)) and action_hud != null:
			action_hud.toast(Loc.t("dungeon.room.elite"), Color(1.0, 0.74, 0.42))


func _on_dungeon_player_died() -> void:
	# v1.19：玩家自己阵亡 = 游戏直接结束（不再原地重来），显示 Game Over 画面 → 返回标题
	if not _dungeon_active:
		return
	_dungeon_active = false
	_dungeon_party_state = {}
	_lock_player()
	var st := stage_obj as MirrorDungeonStage
	if st != null and st.combat != null:
		st.combat.stop()
	action_hud.set_active(false)
	AudioManager.play_sfx("ui_error.ogg", -6.0)
	await hud.black_text(Loc.t("black.dungeon_dead1"), 0.9)
	await hud.black_text(Loc.t("black.dungeon_dead2"), 0.7)
	if current_stage != STAGE_DUNGEON:
		return
	await hud.fade_to(1.0, 0.35)
	_clear_world()
	current_stage = STAGE_END
	joystick.visible = false
	joystick.enabled = false
	_show_end_screen("game_over")
	await hud.fade_to(0.0, 0.4)
	busy = false


func _on_dungeon_room_cleared() -> void:
	if not _dungeon_active:
		return
	var st := stage_obj as MirrorDungeonStage
	if st == null or st.combat == null:
		return
	var rid := _dungeon_room_id
	var room: Dictionary = st.get_room(rid)
	if room.is_empty():
		return
	if bool(room.get("cleared", false)):
		return
	room["cleared"] = true
	room["spawned"] = false
	if player != null:
		player.bounds = st.walk_bounds
	st.combat.set_bounds(st.walk_bounds)
	if player != null:
		st.combat.snap_teammates_near(player.position, 3.2)
	_dungeon_party_state = st.combat.get_party_state()
	var rtype := str(room.get("type", "combat"))
	# v1.20：上调镜界镜币掉落，匹配 CS2 武器定价（AK47 2700 / AWP 4750）
	var reward := 40 + _dungeon_floor * 4 + int(room.get("depth", 0)) * 8
	if rtype == "elite":
		reward += 60
	elif rtype == "boss":
		reward += 200
	# v2.4 夜晚词条镜币倍率（镜潮×2 / 回音×1.1）× v2.7 楼层类型倍率（怪潮×1.2 / 强敌层精英房×1.5）
	reward = int(round(float(reward) * NightModifier.coin_mult(_dungeon_night_mod) * DungeonFloorKind.coin_mult(st.floor_kind, rtype)))
	GameState.add_currency(reward)
	var xp_gain := 10 + _dungeon_floor * 2
	if rtype == "elite":
		xp_gain += 25
	elif rtype == "boss":
		xp_gain += 60
	xp_gain = int(round(float(xp_gain) * DungeonFloorKind.xp_mult(st.floor_kind, rtype)))
	GameState.add_xp(xp_gain)
	if rtype == "boss":
		st.set_next_portal_unlocked(true)
		if action_hud != null:
			action_hud.toast(Loc.t("dungeon.toast.boss_down"), Color(1.0, 0.86, 0.55))
	elif rtype == "elite":
		if action_hud != null:
			action_hud.toast(Loc.t("dungeon.toast.elite_cleared"), Color(1.0, 0.82, 0.55))
	else:
		if action_hud != null:
			action_hud.toast(Loc.t("dungeon.toast.room_cleared"), Color(0.86, 0.95, 1.0))
	_dungeon_delayed_toast(Loc.tf("dungeon.toast.coins_fmt", {"n": reward}), Color(0.95, 0.86, 0.52), 0.75)
	_dungeon_update_objective(st)


func _dungeon_delayed_toast(text: String, color: Color, delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	if _dungeon_active and current_stage == STAGE_DUNGEON and action_hud != null and action_hud.visible:
		action_hud.toast(text, color)


func _dungeon_update_objective(st: MirrorDungeonStage) -> void:
	if st == null:
		return
	var key := ""
	var args := {}
	if _dungeon_context == "daily":
		key = "obj.daily.night_dungeon_fmt"
		args = {"n": _dungeon_floor}
	elif st.is_boss_floor and not st.is_next_portal_unlocked():
		key = "dungeon.obj.boss"
		args = {"n": _dungeon_floor}
	else:
		key = "dungeon.obj.exit"
		args = {"n": mini(200, _dungeon_floor + 1)}
	GameState.set_objective_key(key, args)
	if action_hud != null:
		var prompt_txt := Loc.tf(key, args)
		# v2.7：日常/大厅爬塔时在目标提示后附带今晚剩余可爬层数
		if _dungeon_context == "daily" or _dungeon_context == "hall":
			var nb := SchedulePlan.night_brief(TimeSystem.date_str())
			var climb_key := "schedule.hud.climb_left_fmt"
			if Loc.has_key(climb_key):
				prompt_txt += "　" + Loc.tf(climb_key, {
					"remaining": int(nb.get("remaining", 0)),
					"limit": int(nb.get("climb_limit", GameState.CLIMB_LIMIT)),
				})
		action_hud.set_prompt(prompt_txt)


func _dungeon_process(delta: float) -> void:
	if not _dungeon_active or current_stage != STAGE_DUNGEON:
		return
	if _active_panel != "":
		return
	if busy or dialogue.active or player == null or stage_obj == null:
		return
	var st := stage_obj as MirrorDungeonStage
	if st == null or st.combat == null:
		return
	_dungeon_portal_cd = maxf(0.0, _dungeon_portal_cd - delta)
	_dungeon_locked_toast_cd = maxf(0.0, _dungeon_locked_toast_cd - delta)
	var rid := st.room_at(player.position)
	if rid != "" and rid != _dungeon_room_id:
		_dungeon_on_room_entered(rid)
	if _dungeon_auto_enabled():
		st.combat.auto = true
		_dungeon_auto_t += delta
		_dungeon_auto_step(delta)
		return
	st.combat.auto = false
	_dungeon_manual_interactions(st)


func _dungeon_manual_interactions(st: MirrorDungeonStage) -> void:
	if player == null or dialogue.active or busy:
		return
	var room: Dictionary = st.get_room(_dungeon_room_id)
	if room.is_empty():
		return
	# 返回镜门（出口 1）
	if str(room.get("portal", "")) == "return":
		var rpos := st.portal_pos("return")
		if rpos != Vector3.ZERO and player.position.distance_to(rpos) < 1.25 and _dungeon_portal_cd <= 0.0 and not _dungeon_return_confirming:
			_dungeon_confirm_return()
			return
	# 下一层镜梯
	if str(room.get("portal", "")) == "next":
		var npos := st.portal_pos("next")
		if _dungeon_climb_need_leave and (npos == Vector3.ZERO or player.position.distance_to(npos) > 2.2):
			_dungeon_climb_need_leave = false
		if npos != Vector3.ZERO and player.position.distance_to(npos) < 1.35 and _dungeon_portal_cd <= 0.0 and not _dungeon_climb_need_leave:
			if _dungeon_floor >= 200:
				_dungeon_portal_cd = 1.5
				if action_hud != null:
					action_hud.toast(Loc.t("dungeon.portal.floor_max"), Color(0.95, 0.85, 0.55))
				return
			if not st.is_next_portal_unlocked():
				if _dungeon_locked_toast_cd <= 0.0 and action_hud != null:
					_dungeon_locked_toast_cd = 1.6
					action_hud.toast(Loc.t("dungeon.portal.next_locked_boss"), Color(1.0, 0.68, 0.52))
				return
			_dungeon_portal_cd = 1.5
			_dungeon_use_next_portal()
			return
	# 镜界裂隙（出口 2 / 隐藏出口）
	if str(room.get("portal", "")) == "rift" and not bool(room.get("event_done", false)):
		var fpos := st.portal_pos("rift")
		if fpos != Vector3.ZERO and player.position.distance_to(fpos) < 1.35 and _dungeon_portal_cd <= 0.0:
			_dungeon_portal_cd = 1.5
			_dungeon_rift_choice(room)
			return
	# 宝箱房
	if bool(room.get("chest", false)) and not bool(room.get("chest_opened", false)):
		var cpos: Vector3 = room.get("chest_pos", room["center"])
		if player.position.distance_to(cpos) < 1.5:
			_dungeon_open_chest(room)
			return
	# 镜中商店 / 镜泉
	if str(room.get("event", "")) != "" and not bool(room.get("event_done", false)):
		var epos: Vector3 = room.get("event_pos", room["center"])
		if player.position.distance_to(epos) < 1.55:
			if str(room["event"]) == "shop":
				_dungeon_shop_choice(room)
			else:
				_dungeon_rest_choice(room)


func _dungeon_confirm_return() -> void:
	if _dungeon_return_confirming or busy or dialogue.active:
		return
	_dungeon_return_confirming = true
	_lock_player()
	var key := "dungeon.portal.return_confirm_daily" if _dungeon_context == "daily" else ("dungeon.portal.return_confirm_hall" if _dungeon_context == "hall" else "dungeon.portal.return_confirm_debug")
	var yes: bool = await confirm.ask(Loc.t(key), Loc.t("ui.confirm.yes"), Loc.t("ui.confirm.cancel"))
	_dungeon_return_confirming = false
	if not yes:
		_dungeon_portal_cd = 0.8
		_unlock_player()
		return
	if _dungeon_context == "daily" or _dungeon_context == "hall":
		# v1.7：日常凌晨也从返回镜门回到镜中大厅（存读档 / 商店 / 队伍编成），再从入口镜门离开结束今晚
		_leave_dungeon_to_hall()
	else:
		_finish_dungeon_story("return")


func _dungeon_use_next_portal() -> void:
	if not _dungeon_active:
		return
	match _dungeon_context:
		"daily":
			GameState.set_flag("daily_mirror_" + _daily3d_date, true)
			GameState.mirror_floor = maxi(GameState.mirror_floor, _dungeon_floor)
			if _dungeon_floor >= 200:
				if action_hud != null:
					action_hud.toast(Loc.t("dungeon.portal.floor_max"), Color(0.95, 0.85, 0.55))
				_dungeon_portal_cd = 1.5
				return
			# v1.7：日常凌晨走下一层镜梯也继续爬塔（不再直接跳到第二天；要结束今晚从返回镜门回大厅离开）
			if not await _climb_gate("daily"):
				_dungeon_portal_cd = 1.5
				_dungeon_climb_need_leave = true
				return
			await _enter_mirror_dungeon(_dungeon_floor + 1, "daily")
		"story", "test":
			GameState.mirror_floor = maxi(GameState.mirror_floor, _dungeon_floor)
			_finish_dungeon_story("next")
		_:
			if _dungeon_floor >= 200:
				if action_hud != null:
					action_hud.toast(Loc.t("dungeon.portal.floor_max"), Color(0.95, 0.85, 0.55))
				_dungeon_portal_cd = 1.5
				return
			if not await _climb_gate(_dungeon_context):
				_dungeon_portal_cd = 1.5
				_dungeon_climb_need_leave = true
				return
			await _enter_mirror_dungeon(_dungeon_floor + 1, _dungeon_context)


func _dungeon_advance_floor_same_context() -> void:
	if not _dungeon_active:
		return
	if _dungeon_floor >= 200:
		if action_hud != null:
			action_hud.toast(Loc.t("dungeon.portal.floor_max"), Color(0.95, 0.85, 0.55))
		return
	if not await _climb_gate(_dungeon_context):
		return
	await _enter_mirror_dungeon(_dungeon_floor + 1, _dungeon_context)


func _finish_dungeon_daily(reason: String) -> void:
	if not _dungeon_active or _dungeon_context != "daily":
		return
	_dungeon_active = false
	_dungeon_party_state = {}
	_lock_player()
	await _wait(0.36)
	var st := stage_obj as MirrorDungeonStage
	if st != null and st.combat != null:
		st.combat.stop()
	action_hud.set_active(false)
	GameState.stats["hp"] = GameState.stat("max_hp")
	GameState.stats_changed.emit()
	var f := maxi(1, _dungeon_floor)
	GameState.mirror_floor = maxi(GameState.mirror_floor, f)
	GameState.set_flag("daily_mirror_" + _daily3d_date, true)
	await hud.fade_to(1.0, 0.35)
	var txt := ""
	if reason == "return":
		txt = Loc.tf("dungeon.toast.daily_return_fmt", {"n": f})
	else:
		txt = Loc.tf("dungeon.toast.daily_done_fmt", {"n": f})
	await hud.black_text(txt, 1.0)
	_daily3d_finish_day()


func _finish_dungeon_story(reason: String) -> void:
	if not _dungeon_active:
		return
	if _dungeon_finish_notified:
		return
	_dungeon_finish_notified = true
	_dungeon_active = false
	_dungeon_party_state = {}
	_lock_player()
	await _wait(0.36)
	var st := stage_obj as MirrorDungeonStage
	if st != null and st.combat != null:
		st.combat.stop()
	action_hud.set_active(false)
	GameState.stats["hp"] = GameState.stat("max_hp")
	GameState.stats_changed.emit()
	var f := _dungeon_floor
	if _dungeon_context == "story":
		GameState.mirror_floor = maxi(GameState.mirror_floor, f)
	await hud.fade_to(1.0, 0.35)
	await hud.black_text(Loc.tf("dungeon.toast.daily_done_fmt", {"n": f}), 0.95)
	dungeon_run_finished.emit(reason)


func _leave_dungeon_to_hall() -> void:
	if not _dungeon_active:
		return
	var was_daily := _dungeon_context == "daily"
	_dungeon_active = false
	_dungeon_party_state = {}
	_lock_player()
	await _wait(0.36)
	var st := stage_obj as MirrorDungeonStage
	if st != null and st.combat != null:
		st.combat.stop()
	action_hud.set_active(false)
	GameState.stats["hp"] = GameState.stat("max_hp")
	GameState.stats_changed.emit()
	GameState.mirror_floor = maxi(GameState.mirror_floor, _dungeon_floor)
	await hud.fade_to(1.0, 0.3)
	if was_daily and _daily3d_active:
		_hall_daily_floor = clampi(maxi(1, GameState.mirror_floor), 1, 200)
		_enter_daily_hall(_hall_daily_floor, true)
		return
	_enter_hall_quiet(true)


## 关键日夜晚潜入后进入镜界：StoryDirector 用 await main._run_story_dungeon(...)
func _run_story_dungeon(floor_no := -1) -> void:
	var f := floor_no
	if f <= 0:
		f = clampi(GameState.mirror_floor, 1, 200)
	await _enter_mirror_dungeon(f, "story")
	if current_stage != STAGE_DUNGEON or not _dungeon_active:
		return
	await dungeon_run_finished


func _dungeon_open_chest(room: Dictionary) -> void:
	var st := stage_obj as MirrorDungeonStage
	if st == null or room.is_empty():
		return
	var rid := str(room.get("id", ""))
	if not st.open_chest(rid):
		return
	# v2.7 秘宝镜层：宝箱镜币/经验 ×1.5、额外绷带 +1
	var floor_kind := st.floor_kind
	var coins := int(round(float(80 + _dungeon_floor * 6 + int(room.get("depth", 0)) * 12) * DungeonFloorKind.chest_coin_mult(floor_kind)))
	GameState.add_currency(coins)
	var extra_items: Dictionary = DungeonFloorKind.chest_extra_items(floor_kind)
	var bandage_n := 1 + int(extra_items.get("bandage", 0))
	GameState.add_item("bandage", bandage_n)
	GameState.add_xp(int(round(float(8 + _dungeon_floor) * DungeonFloorKind.chest_xp_mult(floor_kind))))
	if action_hud != null:
		action_hud.toast(Loc.tf("dungeon.toast.chest_fmt", {"name": Loc.t("item.bandage.name"), "n": bandage_n}), Color(1.0, 0.9, 0.58))
	_dungeon_delayed_toast(Loc.tf("dungeon.toast.chest_coins_fmt", {"n": coins}), Color(0.95, 0.86, 0.52), 0.75)


func _dungeon_play_choice(prompt_key: String, choices: Array) -> String:
	if not busy:
		_lock_player()
	GameState.flags.erase("dungeon_choice_pick")
	var lines: Array = [
		{"speaker": "narration", "text": Loc.t(prompt_key), "key": prompt_key},
		{"choice": choices},
	]
	dialogue.play_lines(lines, "__dungeon_choice")
	if dialogue.active:
		await dialogue.finished
	_clear_dialogue_focus()
	var picked := str(GameState.get_flag("dungeon_choice_pick", ""))
	GameState.flags.erase("dungeon_choice_pick")
	_unlock_player()
	return picked


## v1.20：地牢商人——按楼层与玩家等级生成货架，复用镜中大厅的翻书式 ShopPanel
func _dungeon_shop_choice(room: Dictionary) -> void:
	if busy or dialogue.active or _active_panel != "":
		return
	if shop_panel == null or shop_panel.is_open():
		return
	_merchant_room = room
	_merchant_room_id = str(room.get("id", ""))
	var floor_no := maxi(1, _dungeon_floor)
	var shop_data := MerchantDB.build_shop(floor_no, GameState.level, _merchant_room_id)
	# v2.7 奇遇镜层：镜界商人全场 8 折（把折后价写进传入 ShopPanel 的条目，显示与扣款一致）
	var _stm := stage_obj as MirrorDungeonStage
	if _stm != null and _stm.floor_kind == DungeonFloorKind.KIND_RARE:
		var lookup := func(e: Dictionary) -> int:
			var t := str(e.get("type", "item"))
			var eid := str(e.get("id", ""))
			if t == "weapon":
				return int(GameState.weapon_def(eid).get("price", 0))
			if t == "armor":
				return int(GameState.armor_def(eid).get("price", 0))
			return int(GameState.item_def(eid).get("price", 0))
		shop_data = DungeonFloorKind.apply_shop_discount(shop_data, _stm.floor_kind, lookup)
	_shop_from_dungeon = true
	_lock_player()
	_active_panel = "shop"
	top_menu.set_panel_open(true)
	_set_action_combat_ui_paused(true)
	if player != null:
		player.locked = true
	joystick.enabled = false
	interact_btn.visible = false
	shop_panel.open_merchant(shop_data)


func _dungeon_rest_choice(room: Dictionary) -> void:
	if busy or dialogue.active:
		return
	var choices: Array = [
		{"id": "drink", "text": Loc.t("dungeon.rest.drink"), "key": "dungeon.rest.drink",
			"effect": {"dungeon_choice_pick": "drink"}},
		{"id": "leave", "text": Loc.t("dungeon.rest.leave"), "key": "dungeon.rest.leave",
			"effect": {"dungeon_choice_pick": "leave"}},
	]
	var picked := await _dungeon_play_choice("dungeon.rest.prompt", choices)
	room["event_done"] = true
	if not _dungeon_active:
		return
	if picked == "drink":
		var st := stage_obj as MirrorDungeonStage
		if st != null and st.combat != null:
			st.combat.heal_player(999)
		GameState.stats["hp"] = GameState.stat("max_hp")
		GameState.stats_changed.emit()
		if action_hud != null:
			action_hud.toast(Loc.t("dungeon.toast.rest_fmt"), Color(0.68, 0.94, 1.0))
		_dungeon_apply_rest_bonus(st)


## v2.7 奇遇镜层：镜泉额外奖励（绷带 +1）；手动与自动两条路径共用
func _dungeon_apply_rest_bonus(st: MirrorDungeonStage) -> void:
	var floor_kind := "normal"
	if st != null:
		floor_kind = st.floor_kind
	var bonus := DungeonFloorKind.rest_bonus(floor_kind)
	var items_v: Variant = bonus.get("items", {})
	if items_v is Dictionary:
		var items: Dictionary = items_v
		for iid_v in items.keys():
			GameState.add_item(str(iid_v), int(items[iid_v]))
	var tkey := DungeonFloorKind.rest_bonus_toast_key(floor_kind)
	if tkey != "" and action_hud != null:
		action_hud.toast(Loc.t(tkey), Color(0.68, 0.94, 1.0))


func _dungeon_rift_choice(room: Dictionary) -> void:
	if busy or dialogue.active:
		return
	var nf := mini(200, _dungeon_floor + 1)
	var _stm_r := stage_obj as MirrorDungeonStage
	var _kind_r := _stm_r.floor_kind if _stm_r != null else "normal"
	var reward := int(round(float(120 + _dungeon_floor * 10) * DungeonFloorKind.rift_reward_mult(_kind_r)))
	var choices: Array = [
		{"id": "reward", "text": Loc.tf("dungeon.rift.take_reward", {"n": reward}),
			"effect": {"dungeon_choice_pick": "reward"}},
		{"id": "next", "text": Loc.tf("dungeon.rift.to_next", {"n": nf}),
			"effect": {"dungeon_choice_pick": "next"}},
		{"id": "leave", "text": Loc.t("dungeon.rift.leave"), "key": "dungeon.rift.leave",
			"effect": {"dungeon_choice_pick": "leave"}},
	]
	var picked := await _dungeon_play_choice("dungeon.rift.prompt", choices)
	if not _dungeon_active:
		return
	room["event_done"] = true
	match picked:
		"reward":
			GameState.add_currency(reward)
			if action_hud != null:
				action_hud.toast(Loc.tf("dungeon.toast.rift_reward_fmt", {"n": reward}), Color(0.88, 0.72, 1.0))
			if _dungeon_context == "daily" or _dungeon_context == "hall":
				_leave_dungeon_to_hall()
			else:
				_finish_dungeon_story("return")
		"next":
			if _dungeon_context == "story" or _dungeon_context == "test":
				_finish_dungeon_story("return")
			elif _dungeon_floor >= 200:
				if action_hud != null:
					action_hud.toast(Loc.t("dungeon.portal.floor_max"), Color(0.95, 0.85, 0.55))
			else:
				if action_hud != null:
					action_hud.toast(Loc.t("dungeon.toast.rift_bypass"), Color(0.88, 0.72, 1.0))
				_dungeon_advance_floor_same_context()
		_:
			pass


func _dungeon_auto_events(room: Dictionary) -> void:
	var rtype := str(room.get("type", ""))
	if rtype == "treasure" and not bool(room.get("chest_opened", false)):
		_dungeon_open_chest(room)
	elif rtype == "rest" and not bool(room.get("event_done", false)):
		room["event_done"] = true
		var st := stage_obj as MirrorDungeonStage
		if st != null and st.combat != null:
			st.combat.heal_player(999)
		GameState.stats["hp"] = GameState.stat("max_hp")
		GameState.stats_changed.emit()
		if action_hud != null:
			action_hud.toast(Loc.t("dungeon.toast.rest_fmt"), Color(0.68, 0.94, 1.0))
		_dungeon_apply_rest_bonus(st)
	elif rtype in ["shop", "rift"] and not bool(room.get("event_done", false)):
		room["event_done"] = true


func _dungeon_auto_target(st: MirrorDungeonStage) -> String:
	var rid := _dungeon_room_id
	var pending: Array = st.uncleared_combat_rooms()
	if not pending.is_empty():
		var best := ""
		var best_len := 999
		for pid_v in pending:
			var pid := str(pid_v)
			if pid == rid and not bool(st.get_room(pid).get("cleared", false)):
				return pid
			var path := st.find_path(rid, pid)
			if path.is_empty():
				continue
			if path.size() < best_len:
				best_len = path.size()
				best = pid
		if best != "":
			return best
	if st.exit_room_id != "":
		return st.exit_room_id
	return ""


func _dungeon_auto_move_to(dest: Vector3, delta: float, speed := 4.4) -> void:
	if player == null:
		return
	var target := Vector3(dest.x, 0.0, dest.z)
	var to := target - player.position
	to.y = 0.0
	var d := to.length()
	if d < 0.04:
		if player.rig != null:
			player.rig.moving = false
		return
	var step := minf(d, speed * delta)
	player.position = Vector3(player.position.x + to.x / d * step, 0.0, player.position.z + to.z / d * step)
	if player.model != null:
		player.model.rotation.y = lerp_angle(player.model.rotation.y, atan2(to.x, to.z), clampf(delta * 10.0, 0.0, 1.0))
	if player.rig != null:
		player.rig.moving = true
		player.rig.move_speed = 1.0


func _dungeon_auto_step(delta: float) -> void:
	if not _dungeon_active or player == null:
		return
	var st := stage_obj as MirrorDungeonStage
	if st == null or st.combat == null:
		return
	st.combat.auto = true
	var rid := _dungeon_room_id
	if rid == "":
		rid = st.spawn_room_id
		_dungeon_room_id = rid
	var room: Dictionary = st.get_room(rid)
	if room.is_empty():
		return
	_dungeon_auto_events(room)
	var rtype := str(room.get("type", "combat"))
	if rtype in ["combat", "elite", "boss"] and not bool(room.get("cleared", false)):
		if not bool(room.get("spawned", false)):
			_dungeon_start_room_combat(rid)
		return
	var target := _dungeon_auto_target(st)
	if target == "":
		return
	if target == rid:
		if target == st.exit_room_id:
			var npos := st.portal_pos("next")
			if npos == Vector3.ZERO or not st.is_next_portal_unlocked():
				return
			_dungeon_auto_move_to(npos, delta, 4.6)
			if player.position.distance_to(npos) < 0.8:
				if _dungeon_floor >= 200:
					match _dungeon_context:
						"daily", "hall":
							_leave_dungeon_to_hall()
						_:
							_finish_dungeon_story("next")
				elif _dungeon_context == "hall" and _debug_flow:
					_dungeon_portal_cd = 1.5
					_leave_dungeon_to_hall()
				elif _dungeon_context == "daily":
					# 自动回归/自动游玩时日常地牢打完后回镜中大厅（而不是无限爬塔）；手动游玩可走下一层镜梯继续爬
					_dungeon_portal_cd = 1.5
					_leave_dungeon_to_hall()
				else:
					_dungeon_portal_cd = 1.5
					_dungeon_use_next_portal()
		return
	var path := st.find_path(rid, target)
	var next_id := target
	if path.size() >= 2:
		next_id = str(path[1])
	var nr: Dictionary = st.get_room(next_id)
	if nr.is_empty():
		return
	if _dungeon_auto_leg_to != next_id:
		_dungeon_auto_leg_to = next_id
		_dungeon_auto_leg_phase = 0
		_dungeon_auto_t = 0.0
	if _dungeon_auto_leg_phase == 0:
		var cc: Vector3 = room.get("center", player.position)
		_dungeon_auto_move_to(cc, delta, 4.8)
		if player.position.distance_to(cc) < 0.42:
			_dungeon_auto_leg_phase = 1
	else:
		var nc: Vector3 = nr.get("center", player.position)
		_dungeon_auto_move_to(nc, delta, 4.8)


## 安静进入镜中大厅（读档 / 从镜界返回）：不播到达对白
## hall_state: doctor / tower / exit / tower_exit / none（读档时按存档恢复可推进的交互；空串为旧档/从镜界返回）
func _enter_hall_quiet(from_floor := false, hall_state := "") -> void:
	_clear_world()
	GameState.in_mirror_world = true
	GameState.refill_ammo()   # v2.8：回到镜中大厅自动补满武器弹药（玩家 + 队友）
	current_stage = STAGE_HALL
	_hall_daily_active = false
	_hall_daily_floor = 1
	busy = true
	var st := _load_map("mirror_hall") as MirrorHallStage
	st.teleport_floor = clampi(maxi(1, GameState.mirror_floor), 1, 200)
	stage_obj = st
	add_child(st)
	var state := hall_state
	if state == "":
		if from_floor:
			# 从镜界返回：保留爬塔入口与入口镜门，玩家可继续爬塔或选择离开
			state = "tower_exit"
		elif not bool(GameState.get_flag("stealth_tutorial_done", false)):
			state = "doctor"
		else:
			state = "tower"
	if state == "exit":
		# 旧 v1.7–v1.9 存档兼容：旧 bug 从塔返回大厅后只 arm 出口会写出 "exit"；
		# 迁移为 tower_exit（镜界阶梯/传送装置 + 入口镜门同时可用），避免旧档读入后仍锁塔
		state = "tower_exit"
	if not state in ["doctor", "tower", "exit", "tower_exit"]:
		# 旧档/未知状态兜底：至少保留爬塔入口，避免大厅无任何交互可推进
		state = "tower"
	# 从镜界返回/读档到出口状态时出生在入口镜门北侧安全位置（3.2）：原 spawn_point(4.0) 距 EXIT_POS(4.9) 仅 0.9m，
	# 一落地就会触发「回家睡觉」确认框，看起来像从塔里直接回了家
	var safe_at_mirror := from_floor or state == "exit" or state == "tower_exit"
	var sp := Vector3(0.0, 0.0, 3.2) if safe_at_mirror else st.spawn_point
	_setup_player(st, sp, st.player_model)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -12.0)
	GameState.set_objective("")
	_hall_doctor_armed = state == "doctor"
	_hall_tower_armed = state == "tower" or state == "tower_exit"
	_hall_exit_armed = state == "exit" or state == "tower_exit"
	_hall_exit_need_leave = false
	_hall_teleport_need_leave = false
	_hall_tower_need_leave = false
	st.set_teleport_visible(_hall_tower_armed)
	if state == "doctor":
		GameState.set_objective_key("obj.hall.doctor")
	elif state == "tower":
		GameState.set_objective_key("obj.hall.tower")
	elif state == "tower_exit":
		GameState.set_objective_key("obj.hall.tower_exit")
	hud.fade_to(0.0, 0.4)
	busy = false
	_unlock_player()
	_update_time_hud()


func _on_hall_exit_confirm() -> void:
	if busy:
		return
	_lock_player()
	var daily := _hall_daily_active and _daily3d_active
	var qkey := "ui.daily.night.hall_exit_confirm" if daily else ("ui.hall.tower_exit_confirm" if _hall_tower_armed else "stealth.night_rest")
	var yes: bool = await confirm.ask(Loc.t(qkey), Loc.t("ui.confirm.yes"), Loc.t("ui.confirm.cancel"))
	if not yes:
		# 取消后玩家仍在镜门触发圈内：先锁住再次触发，走远（>2m）后才重新允许
		_hall_exit_need_leave = true
		_unlock_player()
		return
	_hall_exit_need_leave = false
	_hall_exit_armed = false
	await hud.fade_to(1.0, 0.4)
	if daily:
		_hall_daily_active = false
		_hall_daily_floor = 1
		_daily3d_finish_day()
	else:
		_end_night_next_day()


# ---------------------------------------------------------------- 夜晚家里活动（书桌学习 / 看漫画 / 睡觉）

func _on_home_night_desk() -> void:
	if not _home_night_menu_armed or busy or dialogue.active:
		return
	_home_night_menu_armed = false
	_lock_player()
	for f in ["night_study", "night_manga", "night_sleep"]:
		GameState.flags.erase(f)
	await _play_dialogue("home_night_menu")
	if bool(GameState.get_flag("night_study", false)):
		GameState.add_stat("iq", 2)
		GameState.add_stat("energy", -10)
		GameState.add_stat("health", -2)
		await hud.black_text(Loc.t("home.night.study_ok"), 1.2)
	elif bool(GameState.get_flag("night_manga", false)):
		GameState.add_stat("eq", 2)
		GameState.add_stat("energy", -5)
		await hud.black_text(Loc.t("home.night.manga_ok"), 1.2)
	else:
		_unlock_player()
		_home_sleep_armed = true
		_on_home_night_sleep()
		return
	_home_sleep_armed = true
	GameState.set_objective_key("stealth.sleep_objective")
	_unlock_player()


# ---------------------------------------------------------------- 存档点 / 商店 / 城镇地图

func _near_action_key() -> String:
	if player == null or stage_obj == null:
		return ""
	if current_stage == STAGE_HALL:
		if player.position.distance_to(MirrorHallStage.SAVE_POS) < MirrorHallStage.SAVE_DIST:
			return "save_hall"
		if player.position.distance_to(MirrorHallStage.SHOP_POS) < MirrorHallStage.SHOP_DIST:
			return "shop"
		if player.position.distance_to(MirrorHallStage.PARTY_POS) < MirrorHallStage.PARTY_DIST:
			return "party_hall"
		if player.position.distance_to(MirrorHallStage.BOARD_POS) < MirrorHallStage.BOARD_DIST:
			return "board_hall"
	if current_stage == STAGE_SCHOOL_ZONE:
		var zst := stage_obj as SchoolZoneStage
		if zst != null and zst.zone == "garden" and player.position.distance_to(SchoolZoneStage.CAT_SAVE_POS) < SchoolZoneStage.CAT_SAVE_DIST:
			return "save_cat"
	if current_stage == STAGE_HOME:
		if _daily3d_active and _daily3d_phase == "night_home":
			return ""   # 凌晨 2:47 由选项弹窗接管（睡觉 / 潜入镜界），不再直接点床/镜子
		var home := stage_obj as HomeStage
		if home != null and home.mode != "late_night" and not _stealth_active and player.position.distance_to(HomeStage.DESK_POS) < 0.95:
			return "save_home"
	if current_stage == STAGE_TOWN_LIFE:
		var tl := stage_obj as TownLifeStage
		if tl != null and tl.action_kind() != "" and player.position.distance_to(tl.action_pos()) < tl.action_radius():
			var done_flag := "town_%s_%s" % [_town_loc, TimeSystem.date_str()]
			if not bool(GameState.get_flag(done_flag, false)):
				return "town:" + tl.action_kind()
	return ""


func _open_save_panel(already_locked := false) -> void:
	if dialogue.active:
		return
	if not already_locked:
		if busy:
			return
		_lock_player()
	_active_panel = "save"
	top_menu.set_panel_open(true)
	_set_action_combat_ui_paused(true)
	save_panel.open("save")


## 中间花园的小猫存档点：先「喵～」一下，再弹出存档菜单
func _on_cat_save_interact() -> void:
	if busy or dialogue.active or _active_panel != "":
		return
	_lock_player()
	var zst := stage_obj as SchoolZoneStage
	if zst != null:
		zst.show_cat_meow(true)
	AudioManager.play_sfx("ui_click.ogg", -8.0)
	await _wait(0.55)
	if zst != null and is_instance_valid(zst):
		zst.show_cat_meow(false)
	if current_stage != STAGE_SCHOOL_ZONE:
		_unlock_player()
		return
	_open_save_panel(true)


func _open_shop_panel() -> void:
	if busy or dialogue.active:
		return
	_lock_player()
	_active_panel = "shop"
	top_menu.set_panel_open(true)
	_set_action_combat_ui_paused(true)
	shop_panel.open()


func _open_party_panel() -> void:
	if busy or dialogue.active:
		return
	_lock_player()
	_active_panel = "party"
	top_menu.set_panel_open(true)
	_set_action_combat_ui_paused(true)
	party_panel.open()


## v2.5：跨周自动补发上周已完成未领取的委托奖励（幂等；仅 ActionHUD 可见时弹金色 toast，绝不阻塞流程）
func _settle_previous_week_quest() -> void:
	var settled: Dictionary = WeeklyQuests.settle_previous_week()
	if not bool(settled.get("ok", false)):
		return
	if action_hud == null or not action_hud.visible:
		return
	var rw: Dictionary = settled.get("reward", {}) if settled.get("reward") is Dictionary else {}
	action_hud.toast(Loc.tf("quest.auto_claimed_fmt", {"reward": WeeklyQuests.reward_text(rw)}), UiKit.C_GOLD)


## v2.4：大厅委托布告板 → 周任务面板
func _open_board_panel() -> void:
	if busy or dialogue.active:
		return
	if quest_panel == null or not is_instance_valid(quest_panel):
		return
	_settle_previous_week_quest()
	_lock_player()
	_active_panel = "board"
	top_menu.set_panel_open(true)
	_set_action_combat_ui_paused(true)
	quest_panel.open()


## v2.7：由存档点/商店/队伍/布告板打开的“锁玩家面板”统一关闭收尾（清 active、恢复 TopMenu、解冻战斗、解锁玩家）
func _finish_owned_panel_close() -> void:
	_active_panel = ""
	if top_menu != null:
		top_menu.set_panel_open(false)
	_set_action_combat_ui_paused(false)
	if current_stage != STAGE_TITLE:
		_unlock_player()


func _on_board_panel_closed() -> void:
	if _teleporting:
		return
	if _active_panel == "board":
		_finish_owned_panel_close()
		return
	top_menu.set_panel_open(false)
	if current_stage != STAGE_TITLE:
		_unlock_player()


func _on_save_panel_closed() -> void:
	if _teleporting:
		return
	top_menu.set_panel_open(false)
	if daily_loop != null and daily_loop.is_open():
		_active_panel = ""
		_set_action_combat_ui_paused(false)
		busy = false
		daily_loop._rebuild()
		return
	if _active_panel == "save" or _active_panel == "load":
		_finish_owned_panel_close()
		return
	if current_stage != STAGE_TITLE:
		_unlock_player()


func _on_shop_panel_closed() -> void:
	if _teleporting:
		return
	top_menu.set_panel_open(false)
	if _shop_from_dungeon:
		# v1.20：地牢商人面板关闭 → 标记该商店房已访问，恢复战斗/玩家
		_shop_from_dungeon = false
		if not _merchant_room.is_empty():
			_merchant_room["event_done"] = true
		_merchant_room = {}
		_merchant_room_id = ""
		if _active_panel == "shop":
			_active_panel = ""
		_set_action_combat_ui_paused(false)
		_dungeon_portal_cd = 0.8
		_unlock_player()
		return
	if _active_panel == "shop":
		_finish_owned_panel_close()
		return
	_unlock_player()


func _on_party_panel_closed() -> void:
	if _teleporting:
		return
	if _active_panel == "party":
		_finish_owned_panel_close()
		return
	top_menu.set_panel_open(false)
	if current_stage != STAGE_TITLE:
		_unlock_player()


func _save_place_key() -> String:
	# v2.7：存档摘要地点文案细化（顺序重要：先具体场景，再日常/剧情兜底；SavePanel 会用 place_args 填楼层）
	if current_stage == STAGE_HALL:
		if _hall_daily_active and _daily3d_active:
			return "save.place.hall_daily_fmt"   # 镜界大厅 · 第 {hall_floor} 层
		return "save.place.hall"                 # 镜中大厅
	if current_stage == STAGE_SCHOOL_ZONE:
		var zst := stage_obj as SchoolZoneStage
		if zst != null and zst.zone == "garden":
			return "save.place.garden"           # 学校花园 · 小猫身旁
		return "save.place.day"
	if current_stage == STAGE_HOME:
		return "save.place.home_desk"            # 林昼家的书桌（家唯一存档点 HomeStage.DESK_POS）
	if current_stage == STAGE_DUNGEON or current_stage == STAGE_FLOOR1:
		if GameState.mirror_floor > 0:
			return "save.place.dungeon_fmt"      # 镜界 · 第 {floor} 层
		return "save.place.floor1"
	if _daily3d_active or current_stage == STAGE_DAILY or current_stage == STAGE_STORY:
		return "save.place.day"
	return "save.place.hall"


## 存档里的家流程子状态（第一天清晨 / 夜晚装装置 / 等待睡觉 / 夜晚书桌菜单）
func _save_home_flow_state() -> String:
	if _home_install_armed:
		return "install"
	if _home_sleep_armed:
		return "sleep"
	if _home_night_menu_armed:
		return "night_menu"
	if _home_living_armed:
		return "living"
	if _home_exit_armed:
		return "exit"
	return ""


## 镜中大厅当前可推进的交互状态（博士 / 镜界入口 / 出口 / 镜界入口+出口 / 无）
func _save_hall_state() -> String:
	if _hall_doctor_armed:
		return "doctor"
	if _hall_tower_armed and _hall_exit_armed:
		return "tower_exit"
	if _hall_tower_armed:
		return "tower"
	if _hall_exit_armed:
		return "exit"
	return "none"


func _on_save_requested(slot: int) -> void:
	if SaveSystem.has_slot(slot):
		save_panel.escape_blocked = true
		var yes_o: bool = await confirm.ask(Loc.t("save.confirm_overwrite"), Loc.t("ui.confirm.yes"), Loc.t("ui.confirm.cancel"))
		save_panel.escape_blocked = false
		if not yes_o:
			return
	var is_story_save := _daily3d_active or current_stage == STAGE_DAILY or current_stage == STAGE_STORY or (daily_loop != null and daily_loop.is_open())
	var data := {
		"game": GameState.to_dict(),
		"time": TimeSystem.to_dict(),
		"date_text": TimeSystem.date_str(),
		"place_key": _save_place_key(),
		"hp": GameState.stat("hp"),
		"stage": ("daily" if is_story_save else current_stage),
		"home_mode": (stage_obj as HomeStage).mode if stage_obj is HomeStage else "",
		"home_flow": _save_home_flow_state(),
		"hall_state": _save_hall_state(),
		"story_mode": is_story_save,
		"story_date": TimeSystem.date_str(),
		"daily3d_active": _daily3d_active,
		"daily3d_phase": _daily3d_phase,
		"hall_daily_active": _hall_daily_active,
		"hall_daily_floor": _hall_daily_floor,
		"play_seconds": float(_play_seconds),
	}
	var ok := SaveSystem.write_slot(slot, data)
	save_panel.open("save", Loc.tf("save.saved_fmt", {"n": slot}) if ok else Loc.t("ui.common.error"))


func _on_load_requested(slot: int) -> void:
	var d := SaveSystem.read_slot(slot)
	if d.is_empty():
		save_panel.open("load", Loc.t("save.no_save"))
		return
	var chk := SaveSystem.check_save_data(d)
	if not bool(chk.get("ok", false)):
		save_panel.open("load", Loc.t(str(chk.get("error", "save.err_corrupt")), chk.get("args", {})))
		return
	save_panel.escape_blocked = true
	var yes: bool = await confirm.ask(Loc.t("save.confirm_load"), Loc.t("ui.confirm.yes"), Loc.t("ui.confirm.cancel"))
	save_panel.escape_blocked = false
	if not yes:
		return
	save_panel.close()
	_do_load_slot(slot)


func _do_load_slot(slot: int) -> void:
	var d := SaveSystem.read_slot(slot)
	if d.is_empty():
		return
	if not bool(SaveSystem.check_save_data(d).get("ok", false)):
		return
	# 读档淡出期间锁住输入，避免标题键盘在 0.2s 内并发触发新游戏
	busy = true
	# 从主菜单「读取」读档时标题层（layer 33 的 3D 背景）必须释放，否则会一直挡在游戏画面上
	_free_title_screen()
	if story != null:
		story.stop()
	if daily_loop != null and daily_loop.is_open():
		daily_loop.close()
	_daily3d_active = false
	_daily3d_date = ""
	_daily3d_phase = ""
	_daily3d_night_mode = ""
	_daily3d_awaiting_quiz = false
	_hall_daily_active = false
	_hall_daily_floor = 1
	_clear_night_patrols()
	_daily_campus_active = false
	_evening_study_active = false
	_daily_town_active = false
	_town_from_daily = false
	_daily_quiz_date = ""
	_daily_quiz_subject = ""
	_daily_quiz_q = {}
	_daily_quiz_slot = "am"
	GameState.from_dict(d.get("game", {}))
	TimeSystem.from_dict(d.get("time", {}))
	_play_seconds = maxf(0.0, float(d.get("play_seconds", 0.0)))
	await hud.fade_to(1.0, 0.2)
	if bool(d.get("story_mode", false)):
		var sdate := str(d.get("story_date", ""))
		if sdate == "":
			sdate = TimeSystem.date_str()
		if sdate < "2009-03-02":
			sdate = "2009-03-02"
		var dphase := str(d.get("daily3d_phase", ""))
		if bool(d.get("daily3d_active", false)) and dphase != "":
			_hall_daily_active = bool(d.get("hall_daily_active", false)) or dphase == "night_hall"
			_hall_daily_floor = maxi(0, int(d.get("hall_daily_floor", 0)))
			_resume_daily3d(sdate, dphase)
			return
		_enter_day(sdate, false)
		# 关键日剧情地图会自行淡出；旧版日常存档若直接落到日常面板，这里补一次淡出避免停在黑屏
		if current_stage == STAGE_DAILY:
			_show_gameplay_ui()
			hud.fade_to(0.0, 0.35)
		return
	var sid := str(d.get("stage", ""))
	if sid == STAGE_HOME:
		_clear_world()
		var hm := str(d.get("home_mode", "morning"))
		var hf := str(d.get("home_flow", ""))
		if hm == "night" or hm == "late_night":
			# 按存档子状态恢复可推进的交互：装镜界装置 / 等待睡觉 / 夜晚书桌菜单
			var load_as_install := hf == "install" or (hf == "" and not bool(GameState.get_flag("home_mirror_device_installed", false)) and TimeSystem.date_str() == "2009-03-01")
			var load_as_sleep := hf == "sleep" or (hf == "" and bool(GameState.get_flag("home_mirror_device_installed", false)))
			# 读档到「等待睡觉」时出生在客厅，避免出生在床边就立刻再次触发睡觉
			var home_sp := HomeStage.LIVING_POINT if (load_as_sleep and not load_as_install) else HomeStage.BED_SIDE_POINT
			_build_home("night", home_sp, -13.0)
			_show_gameplay_ui()
			hud.fade_to(0.0, 0.4)
			if load_as_install:
				_home_install_armed = true
				GameState.set_objective_key("stealth.install")
			elif load_as_sleep:
				_home_sleep_armed = true
				GameState.set_objective_key("stealth.sleep_objective")
			else:
				_home_night_menu_armed = true
				GameState.set_objective_key("home.night.menu_hint")
			_unlock_player()
		else:
			var mode := hm if hm == "evening" else "morning"
			_build_home(mode, HomeStage.BED_SIDE_POINT, -12.0)
			_show_gameplay_ui()
			hud.fade_to(0.0, 0.4)
			# 第一天清晨：按已完成进度恢复客厅对话 / 玄关出门的触发
			if hf == "exit" or (hf == "" and bool(GameState.get_flag("home_livingroom_done", false))):
				_home_exit_armed = true
				GameState.set_objective_key("obj.home.exit")
			elif hf == "living" or hf == "" or hf == "morning":
				_home_living_armed = true
				GameState.set_objective_key("obj.home.living")
			_unlock_player()
		_update_time_hud()
	elif sid == STAGE_FLOOR1:
		_enter_mirror_floor1(false)
	else:
		_enter_hall_quiet(false, str(d.get("hall_state", "")))


func _on_export_slot_requested(slot: int) -> void:
	var res := SaveSystem.export_slot_to_file(slot)
	if not bool(res.get("ok", false)):
		save_panel.set_message(Loc.t(str(res.get("error", "ui.common.error")), res.get("args", {})), false)
		return
	save_panel.set_message(Loc.tf("save.export_ok_fmt", {"name": str(res.get("name", "")), "dir": SaveSystem.export_dir_display()}), true)


func _on_import_save_requested(slot: int, path: String) -> void:
	var res := SaveSystem.import_file_to_slot(slot, path)
	if bool(res.get("ok", false)):
		save_panel.finish_import(Loc.tf("save.import_ok_fmt", {"n": slot}))
		return
	var ekey := str(res.get("error", "save.err_corrupt"))
	var eargs: Dictionary = res.get("args", {})
	save_panel.set_import_message(Loc.t(ekey, eargs), false)


func _on_town_closed() -> void:
	if _teleporting:
		return
	top_menu.set_panel_open(false)
	if daily_loop != null and daily_loop.is_open():
		busy = false
		_daily_town_active = false
		_town_from_daily = false
		daily_loop.visible = true
		daily_loop._rebuild()
		return
	if _daily3d_active:
		var was_phase := _daily3d_phase
		var entering := _town_from_daily
		busy = false
		_daily_town_active = false
		if not entering:
			_town_from_daily = false
			if was_phase == "weekend_town":
				# 从临江地图按返回：回到周末自由活动的 3D 家里重新选择
				_daily3d_enter_weekend_home(_daily3d_date, "afternoon")
				return
		_unlock_player()
		return
	_unlock_player()


func _open_town_map() -> void:
	if busy or dialogue.active:
		return
	_lock_player()
	GameState.set_objective("")
	top_menu.set_panel_open(true)
	town_map.open()


func _on_town_return_home() -> void:
	if _daily_town_active:
		var yes2: bool = await confirm.ask(Loc.t("town.confirm_home_daily"), Loc.t("ui.confirm.yes"), Loc.t("ui.confirm.cancel"))
		if not yes2:
			return
		_daily_town_active = false
		if _daily3d_active:
			# v1.4：周末 3D 日常从临江地图回家 → 进入 3D 的傍晚/晚饭
			GameState.apply_effect({"parent_aff": {"lin_yue": 1, "su_qing": 1}, "stat": {"energy": -5}})
			GameState.set_flag(_daily3d_slot_flag_key("after_school"), "town")
			TimeSystem.set_slot("morning")
			_daily3d_pending_line = Loc.t("ui.daily.after.reply_town")
			_daily3d_phase = "weekend_evening"
			town_map.close()
			top_menu.set_panel_open(false)
			_town_from_daily = false
			_daily3d_enter_weekend_home(_daily3d_date, "evening")
			return
		_town_from_daily = false
		town_map.close()
		top_menu.set_panel_open(false)
		GameState.apply_effect({"parent_aff": {"lin_yue": 1, "su_qing": 1}, "stat": {"energy": -5}})
		if daily_loop != null and daily_loop.is_open():
			# 回家：结算「放学后 / 假日自由活动」时段（时间流逝，进入下一时段）
			TimeSystem.set_slot("morning")
			busy = false
			daily_loop.visible = true
			daily_loop.resolve_external("town", "ui.daily.after.reply_town")
		_unlock_player()
		return
	var yes: bool = await confirm.ask(Loc.t("town.confirm_home"), Loc.t("ui.confirm.yes"), Loc.t("ui.confirm.cancel"))
	if not yes:
		return
	town_map.close()
	top_menu.set_panel_open(false)
	await hud.fade_to(1.0, 0.35)
	_enter_home_night_after_town()


func _enter_home_night_after_town() -> void:
	_lock_player()
	_clear_world()
	current_stage = STAGE_HOME
	TimeSystem.set_slot("night")
	_build_home("night", HomeStage.BED_SIDE_POINT, -13.0)
	_show_gameplay_ui()
	await hud.fade_to(0.0, 0.45)
	await hud.title_card(Loc.t("title.home_night"), TimeSystem.time_text(), 1.3)
	_home_night_menu_armed = true
	GameState.set_objective_key("home.night.menu_hint")
	_unlock_player()
	_update_time_hud()


# ---------------------------------------------------------------- 城镇生活场景（v1.1：超市 / 广场 / 公园 / 教学楼走廊）

## 进入城镇 3D 地点（location = supermarket / plaza / park / school_walk）
## 场景可自由移动探索：和 NPC 对话（NpcDialogueDB 按日期取台词）、做日常活动、走到出口离开
func _enter_town_life(location: String) -> void:
	if busy:
		return
	_lock_player()
	AudioManager.play_sfx("door_open.ogg", -12.0)
	await hud.fade_to(1.0, 0.28)
	_clear_world()
	current_stage = STAGE_TOWN_LIFE
	_town_loc = location
	_zone_guard = 0.7
	var map_key := "school_walk" if location == "school_walk" else ("town_" + location)
	var st := _load_map(map_key) as TownLifeStage
	if st == null:
		await hud.fade_to(0.0, 0.1)
		_unlock_player()
		return
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	if player.model != null:
		player.model.rotation_degrees = Vector3(0.0, st.spawn_yaw, 0.0)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -12.0)
	if not TimeSystem.active or TimeSystem.date_str() == "":
		TimeSystem.begin("2009-03-02", "after_school")
	else:
		TimeSystem.set_slot("after_school")
	hud.set_time_text(TimeSystem.time_text())
	GameState.set_objective_key("obj.town.explore")
	await hud.fade_to(0.0, 0.36)
	await hud.title_card(Loc.t(st.place_name_key()), TimeSystem.time_text(), 1.1)
	_unlock_player()


## 离开城镇 3D 地点：回到临江地图（超市/广场/公园）或直接回到日常循环面板（教学楼走廊）
func _leave_town_life() -> void:
	if busy:
		return
	_lock_player()
	AudioManager.play_sfx("door_open.ogg", -12.0)
	await hud.fade_to(1.0, 0.26)
	var was_loc := _town_loc
	_clear_world()
	if _daily3d_active:
		# v1.4：周末从城镇 3D 地点出来 → 回到临江地图继续逛或回家
		_town_from_daily = false
		_daily_town_active = true
		current_stage = STAGE_DAILY
		busy = false
		if player != null:
			player.locked = true
		_open_town_map()
		hud.fade_to(0.0, 0.26)
		return
	if _town_from_daily:
		current_stage = STAGE_DAILY
		if daily_loop != null and daily_loop.is_open():
			if was_loc == "school_walk":
				# 放学后走廊散步结束：结算「放学后」时段
				_town_from_daily = false
				TimeSystem.set_slot("morning")
				busy = false
				daily_loop.visible = true
				daily_loop.resolve_external("school_walk", "ui.daily.after.reply_walk_school")
				hud.fade_to(0.0, 0.26)
				return
			# 回临江地图继续选地点（时间照旧是放学后）
			_daily_town_active = true
			busy = false
			_open_town_map()
			hud.fade_to(0.0, 0.26)
			return
	_town_from_daily = false
	_unlock_player()


## 城镇活动：买咖啡（超市，20 镜币）/ 散步（广场、公园，情商 +2）；每个地点每天一次
func _do_town_action(kind: String) -> void:
	if busy or dialogue.active:
		return
	var date_str := TimeSystem.date_str()
	var flag := "town_%s_%s" % [_town_loc, date_str]
	if bool(GameState.get_flag(flag, false)):
		return
	var text := ""
	match kind:
		"buy_coffee":
			if GameState.currency < 20:
				_toast_line(Loc.t("town.no_money"))
				return
			GameState.add_currency(-20)
			GameState.add_item("coffee", 1)
			text = Loc.t("town.bought_coffee")
		"walk":
			GameState.add_stat("eq", 2)
			text = Loc.t("town.walked_plaza" if _town_loc == "plaza" else "town.walked_park")
		"feed_cat":
			# v2.4 公园喂猫：免费小放松（每天一次，情商 +2）
			GameState.add_stat("eq", 2)
			text = Loc.t("town.fed_cat")
		"ring_toss":
			# v2.4 广场套圈小游戏（门票 10 镜币；结算走 finished 信号）
			if ring_toss_game == null or not is_instance_valid(ring_toss_game):
				return
			if GameState.currency < 10:
				_toast_line(Loc.t("town.no_money_ringtoss"))
				return
			GameState.add_currency(-10)
			GameState.set_flag(flag, true)
			_open_ring_toss_game()
			return
	GameState.set_flag(flag, true)
	_toast_line(text)


## v2.4：广场套圈——打开小游戏（RingTossGame.finished(prize_id) 结算：coins/coffee/plush_bear/none）
func _open_ring_toss_game() -> void:
	if busy or dialogue.active:
		return
	if ring_toss_game == null or not is_instance_valid(ring_toss_game):
		return
	if not ring_toss_game.has_signal("finished"):
		return
	if not ring_toss_game.is_connected("finished", _on_ring_toss_finished):
		ring_toss_game.connect("finished", _on_ring_toss_finished)
	_lock_player()
	top_menu.set_panel_open(true)
	ring_toss_game.call("open")


func _on_ring_toss_finished(prize_id: String) -> void:
	top_menu.set_panel_open(false)
	match prize_id:
		"coins":
			GameState.add_currency(20)
		"coffee":
			GameState.add_item("coffee", 1)
		"plush_bear":
			if not bool(GameState.get_flag("got_plush_bear", false)):
				GameState.set_flag("got_plush_bear", true)
				GameState.add_item("plush_bear", 1)
			else:
				GameState.add_currency(20)
	await _toast_line(Loc.t("town.ring_toss_done"))


## 用对白框弹一条旁白（支持中英切换：文本已按当前语言取好，key 用 "__raw" 原样显示）
func _toast_line(text: String) -> void:
	if text == "":
		return
	_lock_player()
	AudioManager.play_sfx("ui_confirm.ogg", -9.0)
	dialogue.play_lines([{"speaker": "narration", "text": text, "key": "__raw"}], "__toast")
	await dialogue.finished
	_clear_dialogue_focus()
	_unlock_player()


## 临江地图点「进入」某地点（日常循环自由活动）
func _on_town_enter_location(id: String) -> void:
	if dialogue.active:
		return
	if not ["market", "plaza", "park"].has(id):
		return
	_town_from_daily = true
	if town_map != null and town_map.is_open():
		town_map.close()
	_town_from_daily = true
	_daily_town_active = false
	if daily_loop != null and daily_loop.is_open():
		daily_loop.visible = false
	busy = false
	var loc := "supermarket" if id == "market" else id
	_enter_town_life(loc)


## 日常循环面板选择「自由探索学校 / 进教室晚自习 / 去临江街上逛逛」→ 进入 3D 场景
func _on_daily_explore_requested(place: String) -> void:
	if dialogue.active:
		return
	if daily_loop != null and daily_loop.is_open():
		daily_loop.visible = false
	busy = false
	if place == "campus":
		# v1.3：放学后自由探索学校（1 楼 9 分区；离开学校 → 晚自习）
		_town_from_daily = false
		_daily_town_active = false
		_evening_study_active = false
		_daily_campus_active = true
		_school_explore = false
		_club_explore = false
		TimeSystem.set_slot("after_school")
		_goto_school_zone("southmost", "class109_front")
		return
	if place == "evening_study":
		# v1.3：晚自习 3D 教室（无老师，同学坐座位，可闲聊加好感；离开教室 → 直接回家进凌晨）
		_town_from_daily = false
		_daily_town_active = false
		_daily_campus_active = false
		_enter_evening_study_3d()
		return
	_town_from_daily = true
	_enter_town_life(place)


## v1.3：离开学校 → 直接进入晚自习（3D 教室）
func _leave_campus_to_evening_study() -> void:
	_daily_campus_active = false
	_school_explore = false
	_club_explore = false
	if _daily3d_active:
		_daily3d_phase = "evening_study"
		GameState.set_flag(_daily3d_slot_flag_key("after_school"), "campus")
	if daily_loop != null and daily_loop.is_open():
		daily_loop.mark_slot_done("after_school", "campus")
		daily_loop.jump_to_slot("evening_study")
	await _enter_evening_study_3d()


## v1.3：晚自习 3D 教室（phase="evening_study"：陈立不在，夏栀/顾清岚/周航坐座位可对话）
func _enter_evening_study_3d() -> void:
	if _daily3d_active:
		_daily3d_phase = "evening_study"
	_lock_player()
	AudioManager.play_sfx("door_open.ogg", -10.0)
	await hud.fade_to(1.0, 0.32)
	_clear_world()
	current_stage = STAGE_SCHOOL
	_school_explore = false
	_club_explore = false
	_evening_study_active = true
	_daily_campus_active = false
	_school_exit_armed = false
	TimeSystem.set_slot("evening_study")
	var st := _load_map("classroom") as ClassroomStage
	st.phase = "evening_study"
	stage_obj = st
	add_child(st)
	_setup_player(st, ClassroomStage.SEAT_POINT, st.player_model)
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	AudioManager.play_bgm(st.bgm, true, -12.0)
	_update_evening_objective()
	await hud.fade_to(0.0, 0.42)
	await hud.title_card(Loc.t("title.evening_study"), _daily3d_title_sub(), 1.2)
	if _daily3d_active:
		await _daily3d_play_var_line("evening", _daily3d_date)
		await _daily3d_play_date_events("evening_study")
		# v2.4 周任务：晚自习出勤计数（每天只计一次，防读档重入重复计）
		var efk := "wq_counted_evening_" + _daily3d_date
		if not bool(GameState.get_flag(efk, false)):
			GameState.set_flag(efk, true)
			WeeklyQuests.notify("evening")
	busy = false
	_unlock_player()


## 晚自习：和同学闲聊（每个同学当日晚自习第一次对话好感 +1）
func _update_evening_objective() -> void:
	var n := 0
	var ds := TimeSystem.date_str()
	for id in ["xia_zhi", "gu_qinglan", "zhou_hang"]:
		if bool(GameState.get_flag("evening_talk_%s_%s" % [ds, str(id)], false)):
			n += 1
	GameState.set_objective_key("obj.school.evening", {"n": n, "total": 3})


## 晚自习：走到教室前门/后门 → 确认离开教室回家 → 直接跳到凌晨（晚自习后不经过晚饭/夜晚活动）
func _on_evening_study_leave() -> void:
	if busy or dialogue.active or not _evening_study_active:
		return
	_lock_player()
	var yes: bool = await confirm.ask(Loc.t("ui.school.confirm_home_evening"), Loc.t("ui.confirm.yes"), Loc.t("ui.confirm.cancel"))
	if not yes:
		# 取消离开教室：往教室里面退一步，避免站在门口立刻再次触发
		if player != null:
			if player.position.distance_to(ClassroomStage.DOOR_POINT) < 1.2:
				player.position = ClassroomStage.DOOR_RETREAT_FRONT
			else:
				player.position = ClassroomStage.DOOR_RETREAT_BACK
		_unlock_player()
		return
	await hud.fade_to(1.0, 0.35)
	_clear_world()
	_evening_study_active = false
	TimeSystem.set_slot("late_night")
	if _daily3d_active:
		# v1.4：晚自习结束 → 直接回 3D 的家（凌晨：书桌存档 / 上床休息 / 镜子潜入镜界）
		GameState.set_flag(_daily3d_slot_flag_key("evening_study"), "leave")
		_daily3d_enter_night_home()
		return
	current_stage = STAGE_DAILY
	if daily_loop != null and daily_loop.is_open():
		daily_loop.mark_slot_done("evening_study", "leave")
		daily_loop.jump_to_slot("late")
		daily_loop.visible = true
		daily_loop._rebuild()
	busy = false
	joystick.visible = false
	joystick.enabled = false
	if player != null:
		player.locked = true
	await hud.fade_to(0.0, 0.3)


# ---------------------------------------------------------------- 学校 1 楼探索（8 分区 + 中间花园）

## 切换到指定分区（scenes/maps/school_1f_<zone>.tscn），出生在 spawn_id 对应的出生点
func _goto_school_zone(zone: String, spawn_id: String, fade := true) -> void:
	if busy:
		return
	_lock_player()
	if fade:
		AudioManager.play_sfx("door_open.ogg", -12.0)
		await hud.fade_to(1.0, 0.26)
	_clear_world()
	current_stage = STAGE_SCHOOL_ZONE
	_zone_guard = 0.8
	var st := _load_map("school_1f_" + zone) as SchoolZoneStage
	if st == null:
		await hud.fade_to(0.0, 0.1)
		_unlock_player()
		return
	stage_obj = st
	add_child(st)
	var sp := st.spawn_pos(spawn_id)
	_setup_player(st, sp.pos, st.player_model)
	if player.model != null:
		player.model.rotation_degrees = Vector3(0.0, float(sp.yaw), 0.0)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -12.0)
	GameState.set_objective_key("obj.school.campus" if _daily_campus_active else "obj.school.explore")
	await hud.fade_to(0.0, 0.32)
	_unlock_player()


func _on_zone_exit(e: Dictionary) -> void:
	var to := str(e.get("to", ""))
	if to == "leave":
		_on_leave_school()
		return
	_goto_school_zone(to, str(e.get("spawn", "")))


## 离开学校（出口「离开学校」）：
##  - 日常循环「放学后自由探索」：确认后直接进入晚自习（3D 教室）
##  - 其它调试模式：确认后回到标题画面
func _on_leave_school() -> void:
	if busy:
		return
	_lock_player()
	if _daily_campus_active:
		var yes_c: bool = await confirm.ask(Loc.t("ui.school.confirm_leave_evening"), Loc.t("ui.confirm.yes"), Loc.t("ui.confirm.cancel"))
		if not yes_c:
			# 取消离开：退回当前分区默认出生点，避免站在出口判定区里立刻再次弹确认
			_zone_guard = 0.8
			if stage_obj != null and player != null:
				player.position = stage_obj.spawn_point
				cam.snap()
			_unlock_player()
			return
		_leave_campus_to_evening_study()
		return
	var yes: bool = await confirm.ask(Loc.t("ui.school.confirm_leave"), Loc.t("ui.confirm.yes"), Loc.t("ui.confirm.cancel"))
	if not yes:
		_unlock_player()
		return
	busy = false
	await _back_to_title_from_game()


## 当前靠近的门（教室门 / 社团门 / 办公室 / 社团总部 / 厕所 / 楼梯）
func _near_school_door() -> Dictionary:
	if current_stage != STAGE_SCHOOL_ZONE or stage_obj == null or player == null:
		return {}
	var zst := stage_obj as SchoolZoneStage
	if zst == null:
		return {}
	var best := {}
	var best_d := 999.0
	for d in zst.doors:
		var p: Vector3 = d.pos
		var dist := Vector2(player.position.x - p.x, player.position.z - p.z).length()
		var lim := float(d.get("radius", 1.12))
		if dist < lim and dist < best_d:
			best_d = dist
			best = d
	return best


## 交互键：进入自己的教室（109 前/后门）或魔术部
func _enter_school_door(d: Dictionary) -> void:
	if busy:
		return
	var kind := str(d.get("kind", ""))
	if kind == "class":
		_enter_classroom_explore(str(d.get("side", "front")))
	elif kind == "club":
		_enter_clubroom_explore()


## 进入主角教室（探索模式：没有剧情 NPC；前门/后门回到 1 楼最南部走廊）
func _enter_classroom_explore(side: String) -> void:
	if busy:
		return
	_lock_player()
	AudioManager.play_sfx("door_open.ogg", -10.0)
	await hud.fade_to(1.0, 0.24)
	_clear_world()
	current_stage = STAGE_SCHOOL
	_school_explore = true
	_zone_guard = 0.7
	var st := _load_map("classroom") as ClassroomStage
	st.phase = "explore"
	stage_obj = st
	add_child(st)
	var sp := ClassroomStage.EXPLORE_SPAWN_FRONT if side == "front" else ClassroomStage.EXPLORE_SPAWN_BACK
	_setup_player(st, sp, st.player_model)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -12.0)
	GameState.set_objective_key("obj.school.campus" if _daily_campus_active else "obj.school.explore")
	await hud.fade_to(0.0, 0.32)
	_unlock_player()


## 进入魔术部（社团教室，探索模式：不触发镜门吸入；走到南侧门口回到社团部门走廊）
func _enter_clubroom_explore() -> void:
	if busy:
		return
	_lock_player()
	AudioManager.play_sfx("door_open.ogg", -10.0)
	await hud.fade_to(1.0, 0.24)
	_clear_world()
	current_stage = STAGE_CLUBROOM
	_club_explore = true
	_club_story = false
	_club_mirror_told = false
	_zone_guard = 0.7
	var st := _load_map("clubroom") as ClubroomStage
	stage_obj = st
	add_child(st)
	_setup_player(st, Vector3(0.0, 0.0, 1.5), st.player_model)
	if player.model != null:
		player.model.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -13.0)
	GameState.set_objective_key("obj.school.campus" if _daily_campus_active else "obj.school.explore")
	await hud.fade_to(0.0, 0.32)
	_unlock_player()


func _debug_enter_school_zone(zone: String, spawn_id: String) -> void:
	_clear_world()
	current_stage = STAGE_SCHOOL_ZONE
	_zone_guard = 0.0
	var st := _load_map("school_1f_" + zone) as SchoolZoneStage
	stage_obj = st
	add_child(st)
	var sp := st.spawn_pos(spawn_id)
	_setup_player(st, sp.pos, st.player_model)
	if player.model != null:
		player.model.rotation_degrees = Vector3(0.0, float(sp.yaw), 0.0)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -13.0)
	hud.fade_to(0.0, 0.0)
	GameState.set_objective_key("obj.school.explore")
	_unlock_player()


# ---------------------------------------------------------------- 交互（旧教室同学 / 通道研究员）

func _dialogue_for_npc(id: String) -> String:
	# 城镇 / 走廊 NPC（data/npc_dialogues/）：任何场景都可以对话（日期台词由 NpcDialogueDB 解析）
	if NpcDialogueDB.has_npc(id):
		return "@npc:" + id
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
			if _evening_study_active:
				match id:
					"xia_zhi":
						return "evening_xia"
					"gu_qinglan":
						return "evening_gu"
					"zhou_hang":
						return "evening_zhou"
				return ""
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
	if story != null and story.active:
		return
	if busy or dialogue.active or _active_panel != "":
		return
	if _near_save != "" and _near_npc.is_empty():
		if _near_save.begins_with("town:"):
			_do_town_action(_near_save.substr(5))
			return
		if _near_save == "daily_bed":
			_daily3d_rest()
			return
		if _near_save == "daily_mirror":
			_daily3d_mirror_go()
			return
		if _near_save == "shop":
			_open_shop_panel()
		elif _near_save == "party_hall":
			_open_party_panel()
		elif _near_save == "board_hall":
			_open_board_panel()
		elif _near_save == "save_cat":
			_on_cat_save_interact()
		else:
			_open_save_panel()
		return
	if _near_npc.is_empty() and not _near_door.is_empty() and not bool(_near_door.get("locked", true)):
		_enter_school_door(_near_door)
		return
	if _near_npc.is_empty():
		return
	_talk_to(_near_npc)


func _talk_to(npc: Dictionary) -> void:
	_lock_player()
	var id := str(npc.id)
	# 城镇 / 走廊 NPC（作者口述设计）：激活后先向系统询问今天日期，再从 data/npc_dialogues/<id>.json 取对应日期的台词
	if NpcDialogueDB.has_npc(id):
		AudioManager.play_sfx("ui_click.ogg", -10.0)
		var res := NpcDialogueDB.resolve(id, TimeSystem.date_str())
		var lines: Array = res.get("lines", [])
		if not lines.is_empty():
			dialogue.play_lines(lines, "npc_%s_%s" % [id, str(res.get("entry", "default"))])
			await dialogue.finished
			_clear_dialogue_focus()
		GameState.add_talk(id)
		# 每天第一次和街坊 / 同学搭话：情商 +1（鼓励探索与交流）
		var tf := "npc_talk_%s_%s" % [id, TimeSystem.date_str()]
		if not bool(GameState.get_flag(tf, false)):
			GameState.set_flag(tf, true)
			GameState.add_stat("eq", 1)
		_unlock_player()
		return
	# 重复对话：先确认（已记录在案的人，再点「对话」会提示是否还要继续聊）
	if GameState.talked(id) and confirm != null:
		var yes: bool = await confirm.ask(Loc.tf("ui.confirm.repeat", {"name": DialogueDB.char_name(id)}))
		if not yes:
			_unlock_player()
			return
	AudioManager.play_sfx("ui_click.ogg", -10.0)
	# 晚自习闲聊（v1.5 起按日期轮换台词：每天聊的内容不一样）
	if current_stage == STAGE_SCHOOL and _evening_study_active and ["xia_zhi", "gu_qinglan", "zhou_hang"].has(id):
		# v2.4：伙伴支线（friend_events.json：好感/日期窗口触发的链式小剧场）优先于日常闲聊
		var fev := DateEvents.friend_scene_for_place(id, TimeSystem.date_str(), int(GameState.aff_value(id)), "evening_study")
		if not fev.is_empty():
			var fscene := str(fev.get("scene", ""))
			if fscene != "":
				await _play_dialogue(fscene)
				var feff: Dictionary = fev.get("effect", {}) if fev.get("effect") is Dictionary else {}
				if not feff.is_empty():
					GameState.apply_effect(feff)
				var oflag := str(fev.get("once_flag", ""))
				if oflag != "":
					GameState.set_flag(oflag, true)
				WeeklyQuests.notify("talk", id)
				GameState.add_talk(id)
				_after_talk(id)
				_unlock_player()
				return
		var elines := DailyVariation.evening_lines(id, TimeSystem.date_str())
		if not elines.is_empty():
			dialogue.play_lines(elines, "evening_talk_" + id)
			if dialogue.active:
				await dialogue.finished
			_clear_dialogue_focus()
		WeeklyQuests.notify("talk", id)
		GameState.add_talk(id)
		_after_talk(id)
		_unlock_player()
		return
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
	return Loc.t("ui.common.list_sep").join(names)


func _update_school_objective() -> void:
	var n := _school_talked_count()
	var total := school_npcs.size()
	if n >= total:
		GameState.set_objective_key("obj.school.done")
		return
	var known := _school_known_names()
	var key := ("obj.school.talk" if day == 1 else "obj.school.greet") + ("_known" if known != "" else "")
	GameState.set_objective_key(key, {"n": n, "total": total, "known": known})


func _after_talk(id: String) -> void:
	if current_stage == STAGE_HOME and day == 1:
		if not bool(GameState.get_flag("home_livingroom_done", false)):
			GameState.set_flag("home_livingroom_done")
			_home_living_armed = false
			GameState.set_objective_key("obj.home.exit")
			_home_exit_armed = true
	elif current_stage == STAGE_SCHOOL and _evening_study_active:
		# 晚自习闲聊：每位同学当日晚自习第一次对话好感 +1（星标消失）
		var ecls := stage_obj as ClassroomStage
		if ecls != null:
			ecls.clear_npc_marker(id)
		var ef := "evening_talk_%s_%s" % [TimeSystem.date_str(), id]
		if not bool(GameState.get_flag(ef, false)):
			GameState.set_flag(ef, true)
			# v2.7：日常好感走 add_affection_daily（今日契合日 ×1.5，+1 → +2）
			GameState.add_affection_daily(id, 1, TimeSystem.date_str())
		_update_evening_objective()
	elif current_stage == STAGE_SCHOOL:
		var cls := stage_obj as ClassroomStage
		if cls != null:
			cls.clear_npc_marker(id)   # 聊过的人：头顶星标消失
		_update_school_objective()


func _update_near_npc() -> void:
	_near_door = {}
	if story != null and story.active:
		# 剧情模式：提示与交互由 StoryDirector 管理
		_near_npc = {}
		_near_save = ""
		interact_btn.visible = false
		return
	if current_stage == STAGE_DAILY:
		_near_npc = {}
		_near_save = ""
		interact_btn.visible = false
		return
	if stage_obj == null or player == null or busy or dialogue.active or _active_panel != "" or _stealth_active or current_stage == STAGE_END or current_stage == STAGE_TITLE:
		_near_npc = {}
		_near_save = ""
		hud.set_prompt("")
		interact_btn.visible = false
		return
	var best := {}
	var best_d := 999.0
	# 城镇交互点（超市咖啡等）：站进活动圈时优先于附近 NPC 对话，避免 2.1m 对话圈抢走买咖啡提示
	var town_action_now := current_stage == STAGE_TOWN_LIFE and _near_action_key() != ""
	if not town_action_now:
		for npc in stage_obj.npcs:
			if _dialogue_for_npc(str(npc.id)) == "":
				continue  # 当前阶段没有对白的 NPC 不显示「对话」按钮
			var d: float = player.position.distance_to(npc.pos)
			if d < float(npc.radius) and d < best_d:
				best = npc
				best_d = d
	# 学校分区：站在门前时门优先于游走 NPC 的「对话」（避免游走同学走到门口挡住进出口/门牌提示）
	var door_now := {} if _zone_story else _near_school_door()
	if not door_now.is_empty():
		best = {}
	_near_npc = best
	if best.is_empty():
		_near_save = _near_action_key()
		if _near_save != "":
			if _near_save.begins_with("town:"):
				var kind := _near_save.substr(5)
				hud.set_prompt(Loc.t("town.action." + kind))
				interact_btn.text = Loc.t("ui.hud.enter")
			elif _near_save == "daily_bed":
				hud.set_prompt(Loc.t("ui.daily.late.rest"))
				interact_btn.text = Loc.t("ui.hud.enter")
			elif _near_save == "daily_mirror":
				hud.set_prompt(Loc.t("ui.daily.late.go"))
				interact_btn.text = Loc.t("ui.hud.enter")
			elif _near_save == "shop":
				hud.set_prompt(Loc.t("shop.title"))
				interact_btn.text = Loc.t("shop.buy")
			elif _near_save == "party_hall":
				hud.set_prompt(Loc.t("ui.party.prompt"))
				interact_btn.text = Loc.t("ui.hud.enter")
			elif _near_save == "board_hall":
				hud.set_prompt(Loc.t("ui.board.prompt"))
				interact_btn.text = Loc.t("ui.hud.enter")
			elif _near_save == "save_cat":
				hud.set_prompt(Loc.t("save.cat_prompt"))
				interact_btn.text = Loc.t("ui.hud.enter")
			else:
				hud.set_prompt(Loc.t("save.prompt"))
				interact_btn.text = Loc.t("save.tab_save")
			interact_btn.visible = true
		else:
			_near_door = door_now
			if not _near_door.is_empty():
				if bool(_near_door.get("locked", true)):
					# 不能进的门（别人的教室 / 别的社团 / 办公室 / 社团总部 / 厕所 / 楼梯）：走到门口直接提示
					hud.set_prompt(Loc.t(str(_near_door.get("prompt_key", ""))))
					interact_btn.text = Loc.t("ui.hud.talk")
					interact_btn.visible = false
				else:
					hud.set_prompt(Loc.tf("ui.hud.prompt_enter", {"name": str(_near_door.get("name", ""))}))
					interact_btn.text = Loc.t("ui.hud.enter")
					interact_btn.visible = true
			else:
				if current_stage == STAGE_CLUBROOM and _club_explore and player.position.distance_to(ClubroomStage.MIRROR_POS) < ClubroomStage.TOUCH_DIST:
					hud.set_prompt(Loc.t("ui.school.mirror_hint"))
				else:
					hud.set_prompt("")
				interact_btn.text = Loc.t("ui.hud.talk")
				interact_btn.visible = false
	else:
		_near_save = ""
		interact_btn.text = Loc.t("ui.hud.talk")
		hud.set_prompt(Loc.tf("ui.hud.prompt_talk", {"name": _npc_display_name(str(best.id))}))
		interact_btn.visible = true


# ================================================================ 五卷主线（3/2–11/9）：关键日剧情 + 日常循环

## 调试/章节选择用：按日期准备一个大致合理的存档状态（正常游玩时由流程自然累积）
func _prep_story_state(date_str: String) -> void:
	if _teleport_keep_state:
		# 游戏内调试传送：保留玩家当前进度（金钱/道具/好感/flags），只把日期切到目标场景需要的日期
		if not TimeSystem.active:
			TimeSystem.begin(date_str, "morning")
		else:
			TimeSystem.set_date(date_str)
		return
	GameState.suppress_affection_notify = true
	GameState.reset()
	TimeSystem.reset()
	GameState.set_flag("ch1_done")
	GameState.set_flag("stealth_tutorial_done")
	GameState.set_flag("home_mirror_device_installed")
	GameState.mirror_floor = 1
	if date_str >= "2009-04-01":
		# v2.3：4/1 陆昭入队（之前是“消失的人”，不在大厅、不在队伍）
		GameState.set_flag("lu_zhao_joined")
	if date_str >= "2009-05-01":
		# 第一学期（3–4 月）已完成：裂镜觉醒、周航入队、第 10 层
		GameState.add_parent_affection("lin_yue", 30)
		GameState.add_parent_affection("su_qing", 25)
		GameState.add_affection("gu_qinglan", 25)
		GameState.add_affection("xia_zhi", 25)
		GameState.add_affection("zhou_hang", 25)
		GameState.add_weapon("cracked_mirror")
		GameState.equip_weapon("cracked_mirror")
		GameState.mirror_floor = 10
		GameState.add_currency(200)
	if date_str >= "2009-05-10":
		GameState.add_parent_affection("su_qing", 10)
		# 5/10 母亲节完整版纪念物（调试/章节起点跳过 5/10 时补齐，与 10/25 书信引用一致）
		GameState.apply_effect({"items": {"charm": 1, "first_aid_kit": 1}})
	if date_str > "2009-05-10" and date_str < "2009-06-06":
		GameState.unlock_heart("su_qing")
	if date_str >= "2009-06-06":
		GameState.unlock_heart("su_qing")
		GameState.add_parent_affection("lin_yue", 40)
		GameState.mirror_floor = 20
		GameState.add_affection("shen_yan", 5)
	if date_str >= "2009-06-21":
		GameState.add_parent_affection("lin_yue", 10)
		GameState.apply_effect({"items": {"old_watch": 1}})
	if date_str > "2009-06-21" and date_str < "2009-09-01":
		GameState.unlock_heart("lin_yue")
	if date_str >= "2009-09-01":
		GameState.unlock_heart("lin_yue")
		GameState.mirror_floor = 100
		GameState.add_affection("shen_yan", 20)
	if date_str >= "2009-11-01":
		GameState.unlock_heart("lin_yue")
		GameState.unlock_heart("su_qing")
		GameState.mirror_floor = 195
		# v2.3：旧剧情道具（旧校舍图纸 / 备用车钥匙）不再出现；平安符/急救包/旧手表已在 5/10、6/21 分支补齐
	GameState.suppress_affection_notify = false
	TimeSystem.begin(date_str, "morning")


## 进入某一天：关键日 → StoryDirector 走图剧情；非关键日 → 3D 日常流程（家/路途/教室/校园/晚自习/夜晚）
## grant_daily_teammate_xp=false 用于读档恢复当天（不算「过了一天」，不补发队友每日 20 经验）
func _enter_day(date_str: String, grant_daily_teammate_xp := true) -> void:
	if _story_test_stop != "" and date_str > _story_test_stop:
		_restore_ending_record_backup()
		print("STORY_TEST OK stop_date=%s elapsed=%.1fs" % [date_str, (Time.get_ticks_msec() - _story_test_t0) / 1000.0])
		get_tree().quit()
		return
	_daily_town_active = false
	_daily_campus_active = false
	_evening_study_active = false
	_daily3d_active = false
	_daily3d_date = ""
	_daily3d_phase = ""
	_daily3d_night_mode = ""
	_daily3d_awaiting_quiz = false
	_daily3d_home_armed = false
	_daily3d_pending_line = ""
	_hall_daily_active = false
	_hall_daily_floor = 1
	_clear_night_patrols()
	_daily_quiz_date = ""
	_daily_quiz_subject = ""
	_daily_quiz_q = {}
	_daily_quiz_slot = "am"
	if date_str > "2009-11-09":
		_show_story_ending("auto_ending")
		return
	# v1.20.2：每过一天，队友自然获得 20 经验（同一天只发一次，flag 入存档）
	if grant_daily_teammate_xp and GameState.has_method("grant_daily_teammate_xp"):
		GameState.grant_daily_teammate_xp(date_str)
	if busy and (story == null or not story.active):
		busy = false
	TimeSystem.begin(date_str, "morning")
	if daily_loop != null and daily_loop.is_open():
		daily_loop.close()
	_clear_world()
	if story != null and story.has_day(date_str):
		current_stage = STAGE_STORY
		story.auto = _auto_story
		story.start_day(date_str)
		return
	if _story_test != "" and _auto_story:
		# 自动剧情回归：非关键日仍按旧逻辑自动安排并跳到下一天
		_auto_finish_daily_day(date_str)
		return
	_daily3d_begin(date_str)


## 自动回归：跳过非关键日（数值照常增长）
func _auto_finish_daily_day(date_str: String) -> void:
	if daily_loop != null:
		daily_loop.main = self
		daily_loop._auto_day(date_str)
	GameState.set_flag("daily_done_" + date_str, true)
	TimeSystem.next_day()
	_enter_day(TimeSystem.date_str())


## 开始某天的 3D 日常：上学日 → 清晨的家；周末/假日 → 自由日流程
func _daily3d_begin(date_str: String) -> void:
	_daily3d_active = true
	_daily3d_date = date_str
	_daily3d_phase = ""
	_daily3d_awaiting_quiz = false
	_daily3d_home_armed = false
	_hall_daily_active = false
	_hall_daily_floor = 1
	_daily_campus_active = false
	_evening_study_active = false
	_daily_town_active = false
	_daily3d_pending_line = ""
	if TimeSystem.day_kind(date_str) == "school":
		_daily3d_enter_home_morning(date_str)
	else:
		_daily3d_enter_weekend_home(date_str, "morning")


## 从存档恢复 3D 日常的某个阶段
func _resume_daily3d(date_str: String, phase: String) -> void:
	_daily3d_active = true
	_daily3d_date = date_str
	_daily3d_phase = phase
	_daily3d_awaiting_quiz = false
	_daily3d_home_armed = false
	_daily3d_pending_line = ""
	match phase:
		"home_morning":
			_daily3d_enter_home_morning(date_str)
		"ride":
			_daily3d_enter_ride()
		"class_am":
			_daily3d_enter_classroom("am")
		"class_pm":
			_daily3d_enter_classroom("pm")
		"class_exam":
			_daily3d_enter_classroom("exam")
		"after_school":
			_daily3d_goto_after_school()
		"evening_study":
			_enter_evening_study_3d()
		"night_home":
			_daily3d_enter_night_home()
		"night_hall":
			# v1.7：日常凌晨存档在镜中大厅 → 回到大厅整备
			# 迁移：旧档 hall_daily_floor 是 mirror_floor+1（旧「今晚目标层」），
			# 新语义「已到达最高层」= GameState.mirror_floor，读档统一以 mirror_floor 为准
			_hall_daily_active = true
			_hall_daily_floor = clampi(maxi(1, GameState.mirror_floor), 1, 200)
			_enter_daily_hall(_hall_daily_floor, false)
		"weekend_morning":
			_daily3d_enter_weekend_home(date_str, "morning")
		"weekend_afternoon":
			_daily3d_enter_weekend_home(date_str, "afternoon")
		"weekend_evening":
			_daily3d_enter_weekend_home(date_str, "evening")
		"weekend_night":
			_daily3d_enter_weekend_home(date_str, "night")
		_:
			_daily3d_begin(date_str)


# ================================================================ v1.4 非关键日 3D 日常流程

func _daily3d_slots() -> Array:
	if daily_loop == null:
		return []
	daily_loop.main = self
	return daily_loop.slots_for_date(_daily3d_date)


func _daily3d_slot(slot_id: String) -> Dictionary:
	for s in _daily3d_slots():
		if s is Dictionary and str((s as Dictionary).get("id", "")) == slot_id:
			return s
	return {}


func _daily3d_choices(slot_id: String) -> Array:
	return _daily3d_slot(slot_id).get("choices", [])


func _daily3d_choice(slot_id: String, choice_id: String) -> Dictionary:
	for ch in _daily3d_choices(slot_id):
		if ch is Dictionary and str((ch as Dictionary).get("id", "")) == choice_id:
			return ch
	return {}


func _daily3d_slot_flag_key(slot_id: String) -> String:
	return "daily_slot_%s_%s" % [_daily3d_date, slot_id]


func _daily3d_quiz_subject(slot: String) -> String:
	var idx := TimeSystem.date_index() * 2 + (1 if slot == "pm" else 0)
	var subs := DailyLoopUI.SUBJECTS
	return str(subs[idx % subs.size()])


## 日常 3D 标题副标题：日期时间 · 今日天气（按日期确定性变化）· 今日契合（v2.7）
func _daily3d_title_sub() -> String:
	var base := TimeSystem.time_text()
	if not _daily3d_active or _daily3d_date == "":
		return base
	var sub := DailyVariation.weather_name(_daily3d_date)
	var plan := SchedulePlan.day_plan(_daily3d_date)
	var fid := str(plan.get("focus_id", ""))
	if fid != "":
		var focus_key := "ui.affection.focus_bonus_fmt"
		if Loc.has_key(focus_key):
			sub += " · " + Loc.tf(focus_key, {"name": Loc.char_name(fid)})
	return base + " · " + sub


## 播放当日某时段的小变化（旁白一句；效果每天只结算一次，重复进入同一天不重复加属性）
func _daily3d_play_var_line(phase: String, date_str: String) -> void:
	if date_str == "":
		return
	var ev := {}
	match phase:
		"home":
			ev = DailyVariation.home_event(date_str)
		"ride":
			ev = DailyVariation.ride_event(date_str)
		"class_am":
			ev = DailyVariation.class_am_event(date_str)
		"class_pm":
			ev = DailyVariation.class_pm_event(date_str)
		"campus":
			ev = DailyVariation.campus_event(date_str)
		"evening":
			ev = DailyVariation.evening_event(date_str)
		"weekend":
			ev = DailyVariation.weekend_event(date_str)
	if ev.is_empty():
		return
	var fkey := "daily_var_%s_%s" % [phase, date_str]
	if not bool(GameState.get_flag(fkey, false)):
		GameState.set_flag(fkey, true)
		if ev.get("effect") is Dictionary and not (ev.get("effect") as Dictionary).is_empty():
			GameState.apply_effect(ev.get("effect"))
	var txt := str(ev.get("text", ""))
	if txt == "":
		return
	var was_locked := busy or (player != null and player.locked)
	if not was_locked:
		_lock_player()
	dialogue.play_lines([{"speaker": "narration", "text": txt, "key": "__raw"}], "__var_" + phase)
	if dialogue.active:
		await dialogue.finished
	_clear_dialogue_focus()
	if not was_locked and _daily3d_active and not dialogue.active:
		_unlock_player()


## 天气叠加层：日常 3D 生效；室外场景（1 楼分区 / 城镇 / 上学路途）才画雨丝
func _update_weather_overlay() -> void:
	if _weather_overlay == null:
		return
	var wid := "sunny"
	if _daily3d_active and _daily3d_date != "":
		wid = DailyVariation.weather_id(_daily3d_date)
	var outdoor := current_stage == STAGE_SCHOOL_ZONE or current_stage == STAGE_TOWN_LIFE or (current_stage == STAGE_STORY and stage_obj is SchoolRideStage)
	_weather_overlay.set_weather(wid, outdoor)


func _clear_night_patrols() -> void:
	for p in _night_patrols:
		if p != null and is_instance_valid(p):
			if p.has_method("stop"):
				p.call("stop")
			p.queue_free()
	_night_patrols.clear()


## 在 3D 场景上弹出某时段的选择（复用 DailyLoopUI 的文案与数值效果）
func _daily3d_play_slot_choice(slot_id: String, prompt_lines: Array = []) -> String:
	var slot := _daily3d_slot(slot_id)
	var raw_choices: Array = slot.get("choices", [])
	var dchoices: Array = []
	var pick_key := "daily3d_pick_%s_%s" % [_daily3d_date, slot_id]
	GameState.flags.erase(pick_key)
	for ch_v in raw_choices:
		if not (ch_v is Dictionary):
			continue
		var ch: Dictionary = ch_v
		var cid := str(ch.get("id", ""))
		if str(ch.get("explore", "")) != "":
			continue
		var lk := str(ch.get("label_key", ""))
		var rk := str(ch.get("result_key", ""))
		var eff: Dictionary = {}
		if ch.get("effect") is Dictionary:
			eff = (ch.get("effect") as Dictionary).duplicate(true)
		# v2.7：日常时段选项的好感获取改走 affection_daily（今日契合日 ×1.5）；父母/剧情效果不走这里
		if eff.get("affection") is Dictionary:
			var aff_daily: Dictionary = eff.get("affection")
			eff.erase("affection")
			eff["affection_daily"] = aff_daily
		eff[pick_key] = cid
		var dc := {
			"text": Loc.t(lk) if Loc.has_key(lk) else lk,
			"key": lk,
			"effect": eff,
			"id": cid,
		}
		if cid != "town":
			dc["reply"] = Loc.t(rk) if Loc.has_key(rk) else rk
			dc["reply_key"] = rk
		dchoices.append(dc)
	var lines: Array = []
	for pl in prompt_lines:
		if pl is Dictionary:
			lines.append(pl)
	lines.append({"choice": dchoices})
	if not busy:
		_lock_player()
	dialogue.play_lines(lines, "__daily_" + slot_id)
	if dialogue.active:
		await dialogue.finished
	_clear_dialogue_focus()
	var picked := str(GameState.get_flag(pick_key, ""))
	GameState.flags.erase(pick_key)
	GameState.set_flag(_daily3d_slot_flag_key(slot_id), picked)
	return picked


func _daily3d_play_intro(date_str: String) -> void:
	if daily_loop == null:
		return
	daily_loop.main = self
	var lines: Array = daily_loop.day_intro_lines(date_str)
	if lines.is_empty():
		return
	if not busy:
		_lock_player()
	dialogue.play_lines(lines, "__daily_intro")
	if dialogue.active:
		await dialogue.finished
	_clear_dialogue_focus()


## ---- 上学日：清晨的家 → 上学路途（车聊）→ 上午/下午课堂 → 放学后校园 → 晚自习 → 夜晚的家

func _daily3d_enter_home_morning(date_str: String) -> void:
	_daily3d_phase = "home_morning"
	_daily3d_home_armed = false
	_daily_campus_active = false
	_evening_study_active = false
	_lock_player()
	await hud.fade_to(1.0, 0.3)
	_clear_world()
	current_stage = STAGE_HOME
	TimeSystem.set_slot("morning")
	var st := _load_map("home") as HomeStage
	if st == null:
		_unlock_player()
		return
	st.mode = "morning"
	stage_obj = st
	add_child(st)
	_setup_player(st, HomeStage.BED_SIDE_POINT, st.player_model)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -12.0)
	GameState.set_objective_key("obj.daily.home_morning")
	await hud.fade_to(0.0, 0.4)
	await hud.title_card(Loc.t("ui.daily.morning"), _daily3d_title_sub(), 1.0)
	await _daily3d_play_var_line("home", date_str)
	await _daily3d_play_date_events("morning_home")
	await _daily3d_play_pending_mornings()
	_unlock_player()


func _daily3d_on_home_exit() -> void:
	if busy or dialogue.active or not _daily3d_active:
		return
	if _daily3d_phase == "home_morning":
		_lock_player()
		_daily3d_enter_ride()


func _daily3d_enter_ride() -> void:
	_daily3d_phase = "ride"
	TimeSystem.set_slot("morning")
	_lock_player()
	await hud.fade_to(1.0, 0.3)
	_clear_world()
	current_stage = STAGE_STORY
	var st := _load_map("school_ride") as SchoolRideStage
	if st == null:
		_unlock_player()
		return
	stage_obj = st
	add_child(st)
	_setup_player(st, Vector3.ZERO, st.player_model)
	if player != null and player.model != null:
		player.model.visible = false
	_show_gameplay_ui()
	if player != null:
		player.locked = true
	joystick.enabled = false
	AudioManager.play_bgm(st.bgm, true, -12.0)
	GameState.set_objective("")
	await hud.fade_to(0.0, 0.42)
	await hud.title_card(Loc.t("title.ride"), _daily3d_title_sub(), 1.1)
	await _daily3d_play_intro(_daily3d_date)
	await _daily3d_play_var_line("ride", _daily3d_date)
	await _daily3d_play_date_events("ride")
	# v2.4 时代彩蛋：约 1/3 的清晨，收音机里来一句 2009 年的时代声（同一天结果稳定）
	if DailyVariation.pick(_daily3d_date, "era_meme_gate", 3) == 0:
		var era_ev: Dictionary = DailyVariation.era_meme_event(_daily3d_date)
		var era_txt := str(era_ev.get("text", ""))
		if era_txt != "":
			dialogue.play_lines([{"speaker": "narration", "text": era_txt, "key": "__raw"}], "__var_era")
			if dialogue.active:
				await dialogue.finished
			_clear_dialogue_focus()
	if not bool(GameState.get_flag(_daily3d_slot_flag_key("morning"), false)):
		await _daily3d_play_slot_choice("morning")
	if not _daily3d_active:
		return
	# 固定剧情 / 车聊之后：随机堵车事件（爸爸抱怨堵车，最后仍然赶上）
	await _maybe_ride_traffic_jam("daily")
	if not _daily3d_active:
		return
	await _wait(0.2 if _auto_story else 1.2)
	if TimeSystem.exam_kind(_daily3d_date) != "":
		_daily3d_enter_classroom("exam")
	else:
		_daily3d_enter_classroom("am")


## 堵车事件台词（5 句：堵车旁白 → 爸爸抱怨 → 林昼发问 → 爸爸安慰 → 车流动起来、赶上）
func _ride_jam_lines() -> Array:
	var speakers := ["narration", "lin_yue", "lin_zhou", "lin_yue", "narration"]
	var out: Array = []
	for i in speakers.size():
		var key := "ui.ride.jam.%d" % i
		out.append({"speaker": str(speakers[i]), "text": Loc.t(key), "key": key})
	return out


## 去上学的路上：固定剧情 / 日常车聊之后按概率触发随机堵车（--ride-jam 可强制）
func _maybe_ride_traffic_jam(context := "story", force := false) -> void:
	var st := stage_obj as SchoolRideStage
	if st == null or not is_instance_valid(st) or st.jam_played:
		return
	var forced := force or _debug_ride_jam
	if not forced:
		if _auto_story or _debug_flow or dialogue.auto_play:
			return
		if randf() > RIDE_JAM_CHANCE:
			return
	st.jam_played = true
	await _run_ride_traffic_jam(st, context)


## 堵车演出：减速停车 + 刹车灯 + 爸爸抱怨对白 → 恢复行驶 → 收尾旁白（最后赶上了）
func _run_ride_traffic_jam(st: SchoolRideStage, _context: String) -> void:
	var auto_mode := _auto_story or _debug_flow or dialogue.auto_play
	st.start_traffic_jam()
	await _wait(0.12 if auto_mode else 1.0)
	if not is_instance_valid(st) or stage_obj != st:
		return
	var lines := _ride_jam_lines()
	if dialogue.active:
		dialogue.cancel()
	if lines.size() >= 4:
		dialogue.play_lines(lines.slice(0, 4), "__ride_jam")
		if dialogue.active:
			await dialogue.finished
		_clear_dialogue_focus()
	if not is_instance_valid(st) or stage_obj != st:
		return
	st.end_traffic_jam()
	await _wait(0.1 if auto_mode else 1.25)
	if not is_instance_valid(st) or stage_obj != st:
		return
	if lines.size() >= 5:
		dialogue.play_lines([lines[4]], "__ride_jam_end")
		if dialogue.active:
			await dialogue.finished
		_clear_dialogue_focus()


func _daily3d_enter_classroom(slot: String) -> void:
	_daily3d_phase = "class_am" if slot == "am" else ("class_pm" if slot == "pm" else "class_exam")
	_daily_campus_active = false
	_evening_study_active = false
	_lock_player()
	await hud.fade_to(1.0, 0.3)
	_clear_world()
	current_stage = STAGE_SCHOOL
	TimeSystem.set_slot("afternoon" if slot == "pm" else "morning")
	var st := _load_map("classroom") as ClassroomStage
	if st == null:
		_unlock_player()
		return
	st.phase = "class_sit"
	stage_obj = st
	add_child(st)
	_setup_player(st, ClassroomStage.SEAT_SIT_POS, st.player_model)
	if player != null and player.model != null:
		player.model.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	if player != null and player.rig != null:
		player.rig.sitting = true
		player.rig.moving = false
	_show_gameplay_ui()
	joystick.enabled = false
	if player != null:
		player.locked = true
	AudioManager.play_bgm(st.bgm, true, -12.0)
	GameState.set_objective_key("obj.daily.exam" if slot == "exam" else "obj.daily.class_quiz")
	await hud.fade_to(0.0, 0.4)
	var tkey := "ui.daily.class"
	if slot == "pm":
		tkey = "ui.daily.afternoon"
	var sub_j := ""
	if slot != "exam":
		var subj := _daily3d_quiz_subject(slot)
		if Loc.has_key("quiz.subject." + subj):
			sub_j = Loc.t("quiz.subject." + subj) + " · "
	await hud.title_card(Loc.t(tkey), sub_j + _daily3d_title_sub(), 1.0)
	if slot == "exam":
		await _daily3d_run_exam()
		return
	await _daily3d_play_var_line("class_am" if slot == "am" else "class_pm", _daily3d_date)
	await _daily3d_play_date_events("class_am" if slot == "am" else "class_pm")
	var flag_quiz := ("daily_quiz_pm_" if slot == "pm" else "daily_quiz_") + _daily3d_date
	if not bool(GameState.get_flag(flag_quiz, false)):
		_daily3d_awaiting_quiz = true
		_on_daily_quiz_requested(_daily3d_quiz_subject(slot))
	else:
		await _daily3d_after_quiz()


func _daily3d_run_exam() -> void:
	var slot := _daily3d_slot("class")
	var ek := str(slot.get("exam", ""))
	var ek_name := ek
	if Loc.has_key("exam.kind." + ek):
		ek_name = Loc.t("exam.kind." + ek)
	var prompt: Array = [{"speaker": "narration", "text": Loc.tf("ui.daily.exam_fmt", {"kind": ek_name}), "key": "__raw"}]
	if not bool(GameState.get_flag(_daily3d_slot_flag_key("class"), false)):
		await _daily3d_play_slot_choice("class", prompt)
		var ex_key := "daily_exam_xp_" + _daily3d_date
		if _daily3d_date != "" and not bool(GameState.get_flag(ex_key, false)):
			GameState.set_flag(ex_key, true)
			GameState.add_xp(20)
	if not _daily3d_active:
		return
	_daily3d_goto_after_school()


func _daily3d_after_quiz() -> void:
	if not _daily3d_active:
		return
	var phase := _daily3d_phase
	var slot_id := "class" if phase == "class_am" else "afternoon_class"
	if not bool(GameState.get_flag(_daily3d_slot_flag_key(slot_id), false)):
		if not busy:
			_lock_player()
		var picked := await _daily3d_play_slot_choice(slot_id)
		if picked == "sleep":
			_maybe_class_nap_recover()
		elif picked == "listen":
			GameState.add_xp(3)
	if not _daily3d_active:
		return
	if phase == "class_am":
		_daily3d_enter_classroom("pm")
	elif phase == "class_pm":
		_daily3d_goto_after_school()
	else:
		_daily3d_goto_after_school()


func _daily3d_goto_after_school() -> void:
	if not _daily3d_active:
		return
	_daily3d_phase = "after_school"
	_evening_study_active = false
	_daily_campus_active = true
	_school_explore = false
	_club_explore = false
	TimeSystem.set_slot("after_school")
	GameState.set_flag(_daily3d_slot_flag_key("after_school"), "campus")
	busy = false
	await _goto_school_zone("southmost", "class109_front")
	if not _daily3d_active or current_stage != STAGE_SCHOOL_ZONE:
		return
	await _daily3d_play_var_line("campus", _daily3d_date)
	await _daily3d_play_date_events("after_school")


func _daily3d_enter_night_home() -> void:
	_daily3d_phase = "night_home"
	_daily_campus_active = false
	_evening_study_active = false
	_lock_player()
	await hud.fade_to(1.0, 0.0)
	_clear_world()
	current_stage = STAGE_HOME
	TimeSystem.set_slot("late_night")
	var st := _load_map("home") as HomeStage
	if st == null:
		_unlock_player()
		return
	st.mode = "night"
	stage_obj = st
	add_child(st)
	if _night_tint != null:
		_night_tint.color = Color(0.03, 0.05, 0.14, 0.5)
		_night_tint.visible = true
	# 凌晨 2:47 从林昼自己的卧室出来（床侧空地），不从客厅中间开始
	_setup_player(st, HomeStage.BED_SIDE_POINT, st.player_model)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -14.0)
	GameState.set_objective_key("obj.daily.night_home")
	await hud.fade_to(0.0, 0.38)
	await hud.title_card(Loc.t("ui.daily.late"), _daily3d_title_sub(), 1.0)
	if _daily3d_active and _daily3d_phase == "night_home":
		if not busy:
			_lock_player()
		await _daily3d_play_date_events("night_home")
		await _daily3d_play_friend_night_event()
		if not _daily3d_active or _daily3d_phase != "night_home":
			return
		_daily3d_night_choice()


func _daily3d_rest() -> void:
	if busy or dialogue.active or not _daily3d_active:
		return
	_lock_player()
	var ch := _daily3d_choice("late", "rest")
	if ch.get("effect") is Dictionary and not (ch.get("effect") as Dictionary).is_empty():
		GameState.apply_effect(ch.get("effect"))
	GameState.set_flag(_daily3d_slot_flag_key("late"), "rest")
	dialogue.play_lines([{"speaker": "narration", "text": Loc.t("ui.daily.late.reply_rest"), "key": "ui.daily.late.reply_rest"}], "__daily_late_rest")
	if dialogue.active:
		await dialogue.finished
	_clear_dialogue_focus()
	_daily3d_finish_day()


func _daily3d_mirror_go() -> void:
	if busy or dialogue.active or not _daily3d_active:
		return
	_lock_player()
	_sleep_mark_climbed(_daily3d_date)
	var ch := _daily3d_choice("late", "go")
	if ch.get("effect") is Dictionary and not (ch.get("effect") as Dictionary).is_empty():
		GameState.apply_effect(ch.get("effect"))
	var nf := mini(195, GameState.mirror_floor + 1)
	GameState.mirror_floor = maxi(GameState.mirror_floor, nf)
	GameState.set_flag("daily_mirror_" + _daily3d_date, true)
	GameState.add_currency(randi_range(12, 24))
	GameState.add_stat("energy", -8)
	GameState.set_flag(_daily3d_slot_flag_key("late"), "go")
	var txt := Loc.tf("ui.daily.late.reply_floor_fmt", {"n": GameState.mirror_floor})
	dialogue.play_lines([{"speaker": "narration", "text": txt, "key": "__raw"}], "__daily_late_go")
	if dialogue.active:
		await dialogue.finished
	_clear_dialogue_focus()
	_daily3d_finish_day()


## ---- v1.5 凌晨 2:47：弹窗二选一（去打怪 / 老老实实睡觉）；v2.4 家庭事件夜追加第三选项「伙伴代打」
func _daily3d_night_choice() -> void:
	if dialogue.active or not _daily3d_active or _daily3d_phase != "night_home":
		return
	_lock_player()
	_daily3d_night_mode = "choosing"
	GameState.flags.erase("daily3d_night_pick")
	GameState.flags.erase(_daily3d_slot_flag_key("late"))
	# v2.4：家庭事件夜（如 6/13 妈妈带病煮面 / 9/18 爸爸楼下等四十分钟）先播 _pre 场景
	var fam := _daily3d_family_event()
	if not fam.is_empty():
		await _daily3d_play_date_event(fam)
		if not _daily3d_active or _daily3d_phase != "night_home":
			return
	var choices: Array = [
		{"id": "go", "text": Loc.t("ui.daily.night.choice_go"), "key": "ui.daily.night.choice_go",
			"effect": {"daily3d_night_pick": "go"}},
		{"id": "rest", "text": Loc.t("ui.daily.night.choice_rest"), "key": "ui.daily.night.choice_rest",
			"effect": {"daily3d_night_pick": "rest", "stat": {"energy": 10}}},
	]
	var sub_id := _daily3d_substitute_id()
	if not fam.is_empty() and sub_id != "":
		var sub_key := "ui.daily.night.sub_xia" if sub_id == "xia_zhi" else "ui.daily.night.sub_gu"
		choices.append({"id": "substitute", "text": Loc.t(sub_key), "key": sub_key,
			"effect": {"daily3d_night_pick": "substitute"}})
	var night_lines: Array = [
		{"speaker": "narration", "text": Loc.t("ui.daily.night.choice_prompt"), "key": "__raw"},
	]
	# v2.7：凌晨 2:47 二选一前提示今晚镜界词条 / 剩余可爬层数 / 睡眠评级（只读日程简报）
	var night_brief := SchedulePlan.night_brief(TimeSystem.date_str())
	var night_mod := str(night_brief.get("night_mod", "normal"))
	night_lines.append({"speaker": "narration", "text": Loc.tf("schedule.night.brief_fmt", {
		"mod": Loc.t(NightModifier.display_key(night_mod)),
		"remaining": int(night_brief.get("remaining", 0)),
		"limit": int(night_brief.get("climb_limit", GameState.CLIMB_LIMIT)),
	}), "key": "__raw"})
	var sleep_grade := str(night_brief.get("sleep_grade", "-"))
	var sleep_txt := Loc.tf("schedule.night.sleep_warn_fmt" if bool(night_brief.get("sleep_exhausted", false)) else "schedule.night.sleep_fmt", {"grade": sleep_grade})
	night_lines.append({"speaker": "narration", "text": sleep_txt, "key": "__raw"})
	night_lines.append({"choice": choices})
	dialogue.play_lines(night_lines, "__daily_night_choice")
	if dialogue.active:
		await dialogue.finished
	_clear_dialogue_focus()
	if not _daily3d_active or _daily3d_phase != "night_home":
		return
	var picked := str(GameState.get_flag("daily3d_night_pick", ""))
	GameState.flags.erase("daily3d_night_pick")
	if picked != "go" and picked != "rest" and picked != "substitute":
		picked = "rest"
	GameState.set_flag(_daily3d_slot_flag_key("late"), picked)
	if not fam.is_empty():
		GameState.set_flag("fam_morning_pending", str(fam.get("morning_scene", "")))
	if picked == "go":
		# v2.4：家庭事件夜出门 = 错过家人（_go 场景 + 好感代价）
		if not fam.is_empty():
			await _daily3d_play_family_variant(fam, "go")
			_daily_night_family_penalty(fam)
			if not _daily3d_active or _daily3d_phase != "night_home":
				return
		# v1.20：睡眠评级 D- 还继续爬塔不休息 → 直接猝死 Game Over
		if GameState.is_sleep_exhausted():
			_run_sudden_death()
			return
		_daily3d_start_night_stealth()
	elif picked == "substitute":
		await _daily3d_night_substitute(fam, sub_id)
	else:
		if not fam.is_empty():
			await _daily3d_play_family_variant(fam, "stay")
			if not _daily3d_active or _daily3d_phase != "night_home":
				return
			_daily3d_night_rest(false)
			return
		_daily3d_night_rest()


func _daily3d_night_rest(play_reply := true) -> void:
	if not _daily3d_active:
		return
	_lock_player()
	_daily3d_night_mode = ""
	# v2.4 周任务：睡觉计数（每天只计一次，防读档重入重复计）
	var slk := "wq_counted_sleep_" + _daily3d_date
	if not bool(GameState.get_flag(slk, false)):
		GameState.set_flag(slk, true)
		WeeklyQuests.notify("sleep")
	if play_reply:
		dialogue.play_lines([{"speaker": "narration", "text": Loc.t("ui.daily.night.reply_rest"), "key": "ui.daily.night.reply_rest"}], "__daily_night_rest")
		if dialogue.active:
			await dialogue.finished
	_clear_dialogue_focus()
	_daily3d_finish_day()


## ---- v2.4：固定日期日常注入事件（data/daily/date_events.json；DateEvents 负责按日期/phase/cond/once 过滤）

func _daily3d_play_date_events(phase: String) -> void:
	if not _daily3d_active or _daily3d_date == "":
		return
	var evs: Array = DateEvents.pending(_daily3d_date, phase)
	for ev_v in evs:
		var ev: Dictionary = ev_v
		if bool(ev.get("family_night", false)):
			continue   # 家庭事件夜由 _daily3d_night_choice 单独处理（_pre 场景 + 额外选项）
		await _daily3d_play_date_event(ev)
		if not _daily3d_active:
			return


func _daily3d_play_date_event(ev: Dictionary) -> void:
	var scene_id := str(ev.get("scene", ""))
	if scene_id == "":
		return
	await _play_dialogue(scene_id)
	var eff: Dictionary = ev.get("effect", {}) if ev.get("effect") is Dictionary else {}
	if not eff.is_empty():
		GameState.apply_effect(eff)
	GameState.set_flag("ev_" + str(ev.get("id", scene_id)), true)
	_clear_dialogue_focus()


## 沈砚短信链（place=night_home 的伙伴支线）：凌晨家 2:47 弹窗之前触发
func _daily3d_play_friend_night_event() -> void:
	if not _daily3d_active or _daily3d_date == "":
		return
	var fev := DateEvents.friend_scene_for_place("shen_yan", _daily3d_date, int(GameState.aff_value("shen_yan")), "night_home")
	if fev.is_empty():
		return
	var fscene := str(fev.get("scene", ""))
	if fscene == "":
		return
	await _play_dialogue(fscene)
	var feff: Dictionary = fev.get("effect", {}) if fev.get("effect") is Dictionary else {}
	if not feff.is_empty():
		GameState.apply_effect(feff)
	var oflag := str(fev.get("once_flag", ""))
	if oflag != "":
		GameState.set_flag(oflag, true)
	_clear_dialogue_focus()


## 今晚是否家庭事件夜（date_events 里 family_night=true 的 night_home 事件）
func _daily3d_family_event() -> Dictionary:
	if not _daily3d_active or _daily3d_date == "":
		return {}
	for ev_v in DateEvents.pending(_daily3d_date, "night_home"):
		var ev: Dictionary = ev_v
		if bool(ev.get("family_night", false)):
			return ev
	return {}


## 家庭事件夜 stay / go 变体（_pre 场景 id 换后缀）
func _daily3d_play_family_variant(fam: Dictionary, suffix: String) -> void:
	var scene_id := str(fam.get("scene", ""))
	if not scene_id.ends_with("_pre"):
		return
	var var_id := scene_id.substr(0, scene_id.length() - 4) + "_" + suffix
	await _play_dialogue(var_id)
	_clear_dialogue_focus()


## 家庭事件夜可代打的伙伴（好感 ≥ 55；顾清岚/夏栀有专属谢幕场景，取好感最高）
func _daily3d_substitute_id() -> String:
	var best := ""
	var best_aff := -1
	for cid in ["gu_qinglan", "xia_zhi"]:
		if not GameState.party_available_ids().has(cid):
			continue
		var aff := int(GameState.aff_value(cid))
		if aff >= 55 and aff > best_aff:
			best = cid
			best_aff = aff
	return best


## v2.4 伙伴代打（仅家庭事件夜第三选项）：今晚 {sub} 替你去塔——家人按“留下陪伴”结算，次日清晨播谢幕场景
func _daily3d_night_substitute(fam: Dictionary, sub_id: String) -> void:
	if not _daily3d_active or sub_id == "":
		return
	_lock_player()
	_daily3d_night_mode = ""
	await _daily3d_play_family_variant(fam, "stay")
	GameState.apply_effect({"stat": {"energy": 10}})
	GameState.set_flag("night_substitute_" + _daily3d_date, true)
	# 代打夜主角老老实实睡了：周任务睡觉计数（每天一次）
	var sub_slk := "wq_counted_sleep_" + _daily3d_date
	if not bool(GameState.get_flag(sub_slk, false)):
		GameState.set_flag(sub_slk, true)
		WeeklyQuests.notify("sleep")
	if sub_id == "gu_qinglan":
		GameState.set_flag("sub_scene_pending", "fr_sub_gu")
	elif sub_id == "xia_zhi":
		GameState.set_flag("sub_scene_pending", "fr_sub_xia")
	_clear_dialogue_focus()
	_daily3d_finish_day()


## 家庭事件夜次日的清晨场景 + 代打谢幕场景（家清晨 / 周末清晨各播一次；flag 存 GameState.flags，随存档保存）
func _daily3d_play_pending_mornings() -> void:
	if not _daily3d_active:
		return
	var mid := str(GameState.get_flag("fam_morning_pending", ""))
	if mid != "":
		GameState.flags.erase("fam_morning_pending")
		await _play_dialogue(mid)
		_clear_dialogue_focus()
	var sid := str(GameState.get_flag("sub_scene_pending", ""))
	if sid != "":
		GameState.flags.erase("sub_scene_pending")
		await _play_dialogue(sid)
		_clear_dialogue_focus()


## 家庭事件夜出门的好感代价（parent_aff_short 负数在 GameState 是 no-op：手动扣 -2，下限 40，心结解锁不扣）
func _daily_night_family_penalty(fam: Dictionary) -> void:
	var scene_id := str(fam.get("scene", ""))
	if scene_id == "":
		return
	var pid := "lin_yue" if scene_id.begins_with("fr_family_2") else "su_qing"
	if GameState.heart_unlocked(pid):
		return
	GameState.set_affection(pid, maxi(40, int(GameState.aff_value(pid)) - 2))


## 选择「去打怪」：11/1 前开始家内潜行（噪音/警觉条 + 两盏巡逻父母视野锥），摸到浴室镜 → 进入镜界；
## 11/1 父母好感达标（flag parents_support）后不再有躲父母环节：爸妈把恢复道具塞进包里，直接走到浴室镜前即可
func _daily3d_start_night_stealth() -> void:
	if not _daily3d_active or _daily3d_phase != "night_home" or player == null:
		return
	_daily3d_night_mode = "go"
	_lock_player()
	if bool(GameState.get_flag("parents_support", false)):
		var gift_key := "parent_gift_" + _daily3d_date
		if not bool(GameState.get_flag(gift_key, false)):
			GameState.set_flag(gift_key, true)
			GameState.apply_effect({"items": {"high_heal": 2, "bandage": 2}})
		dialogue.play_lines([{"speaker": "narration", "text": Loc.t("ui.daily.night.parents_gift"), "key": "ui.daily.night.parents_gift"}], "__daily_night_parents_gift")
		if dialogue.active:
			await dialogue.finished
		_clear_dialogue_focus()
		if not _daily3d_active or _daily3d_phase != "night_home":
			return
		# 不启动潜行 HUD、不生成巡逻父母；_stealth_active 仅用作“已选去打怪、可摸镜进镜界”的标记
		_stealth_active = true
		GameState.set_objective_key("obj.daily.night_support")
		_unlock_player()
		return
	dialogue.play_lines([{"speaker": "narration", "text": Loc.t("ui.daily.night.stealth_hint"), "key": "__raw"}], "__daily_night_stealth_intro")
	if dialogue.active:
		await dialogue.finished
	_clear_dialogue_focus()
	if not _daily3d_active or _daily3d_phase != "night_home":
		return
	_stealth_active = true
	stealth.start(player, stealth_hud, false)
	_spawn_night_patrols()
	GameState.set_objective_key("obj.daily.night_stealth")
	_unlock_player()


func _spawn_night_patrols() -> void:
	_clear_night_patrols()
	if player == null or stealth == null:
		return
	var defs: Array = [
		{"id": "lin_yue", "model": "lin_yue", "pos": Vector3(-2.3, 0.0, 3.4), "yaw": 180.0,
			"wps": [Vector3(-2.3, 0.0, 3.4), Vector3(-2.35, 0.0, 0.6), Vector3(-0.65, 0.0, 0.6), Vector3(-0.65, 0.0, 3.4)]},
		{"id": "su_qing", "model": "su_qing", "pos": Vector3(-3.45, 0.0, -2.2), "yaw": 90.0,
			"wps": [Vector3(-3.45, 0.0, -2.2), Vector3(-0.75, 0.0, -2.2), Vector3(-0.75, 0.0, -0.2), Vector3(-3.45, 0.0, -0.2)]},
	]
	for d_v in defs:
		var d: Dictionary = d_v
		var p := StealthPatrol.new()
		add_child(p)
		p.setup(str(d.get("id", "")), str(d.get("model", "lin_yue")), d.get("pos", Vector3.ZERO), d.get("wps", []), player, stealth, float(d.get("yaw", 0.0)), 0.85)
		p.spotted.connect(_on_night_patrol_spotted)
		_night_patrols.append(p)


func _on_night_patrol_spotted() -> void:
	if _stealth_active and stealth_hud != null:
		stealth_hud.toast(Loc.t("ui.daily.night.spotted"), Color(1.0, 0.6, 0.5))


## 潜行成功摸到浴室镜：进入镜界 200 层地牢（真正刷怪/清房/开箱/找出口），打完出口再结算到第二天
func _daily3d_on_mirror_reached() -> void:
	if busy or dialogue.active or not _daily3d_active or not _stealth_active:
		return
	_stealth_active = false
	stealth.stop()
	_clear_night_patrols()
	_lock_player()
	_daily3d_night_mode = ""
	AudioManager.play_sfx("mirror_open.ogg", -4.0)
	AudioManager.play_sfx("mirror_portal.ogg", -6.0)
	hud.flash(Color(0.8, 0.92, 1.0), 0.4)
	await _wait(0.25)
	GameState.set_flag("stealth_tutorial_done", true)
	# v1.20：凌晨去镜界爬塔 → 第二天睡眠评级 -1
	_sleep_mark_climbed(_daily3d_date)
	# v1.7：先进入镜中大厅（存档/商店/队伍编成/镜界阶梯/传送装置），由玩家自己选择入口再进地牢
	var nf := clampi(maxi(1, GameState.mirror_floor), 1, 200)
	GameState.set_flag("daily_mirror_" + _daily3d_date, true)
	GameState.set_flag(_daily3d_slot_flag_key("late"), "go")
	GameState.add_stat("energy", -8)
	await hud.black_text(Loc.t("stealth.success"), 0.6)
	var txt := Loc.tf("ui.daily.night.mirror_hall_fmt", {"n": nf})
	await hud.black_text(txt, 0.9)
	if not _daily3d_active or _daily3d_date == "":
		return
	_hall_daily_floor = nf
	await _enter_daily_hall(nf, false)


func _daily3d_finish_day() -> void:
	if not _daily3d_active:
		return
	var date_str := _daily3d_date
	# v1.20：睡眠评级结算——当天爬过塔 → -1 格；正常睡觉/未爬塔 → +1 格
	var climbed_today := bool(GameState.get_flag("sleep_climbed_" + date_str, false))
	_apply_sleep_day_end(date_str)
	if climbed_today:
		GameState.set_flag("sleep_penalty_date_" + date_str, true)
	GameState.set_flag("daily_done_" + date_str, true)
	_lock_player()
	_daily3d_night_mode = ""
	_clear_night_patrols()
	_hall_daily_active = false
	_hall_daily_floor = 1
	_daily3d_active = false
	_daily3d_date = ""
	_daily3d_phase = ""
	_daily3d_awaiting_quiz = false
	await hud.fade_to(1.0, 0.35)
	_clear_world()
	TimeSystem.next_day()
	_enter_day(TimeSystem.date_str())


## ---- 周末/假日：清晨家 → 自由活动（周日可去临江）→ 晚饭 → 夜晚活动 → 凌晨（可休息/潜入镜界）

func _daily3d_enter_weekend_home(date_str: String, part: String) -> void:
	_lock_player()
	await hud.fade_to(1.0, 0.3)
	_clear_world()
	current_stage = STAGE_HOME
	_daily_campus_active = false
	_evening_study_active = false
	_daily_town_active = false
	_daily3d_home_armed = false
	var mode := "morning"
	var tkey := "ui.daily.morning"
	var obj_key := "obj.daily.weekend_morning"
	match part:
		"morning":
			_daily3d_phase = "weekend_morning"
			mode = "morning"
			tkey = "ui.daily.morning"
			obj_key = "obj.daily.weekend_morning"
			TimeSystem.set_slot("morning")
			_daily3d_home_armed = true
		"afternoon":
			_daily3d_phase = "weekend_afternoon"
			mode = "morning"
			tkey = "ui.daily.free_time"
			obj_key = "obj.daily.weekend_free"
			TimeSystem.set_slot("afternoon")
			_daily3d_home_armed = true
		"evening":
			_daily3d_phase = "weekend_evening"
			mode = "evening"
			tkey = "ui.daily.night_dinner"
			obj_key = ""
			TimeSystem.set_slot("night")
		"night":
			_daily3d_phase = "weekend_night"
			mode = "night"
			tkey = "ui.daily.night_activity"
			obj_key = ""
			TimeSystem.set_slot("night")
	var st := _load_map("home") as HomeStage
	if st == null:
		_unlock_player()
		return
	st.mode = mode
	stage_obj = st
	add_child(st)
	if part == "night" and _night_tint != null:
		_night_tint.color = Color(0.03, 0.05, 0.14, 0.5)
		_night_tint.visible = true
	var sp := HomeStage.BED_SIDE_POINT
	if part == "evening" or part == "night":
		sp = HomeStage.LIVING_POINT
	_setup_player(st, sp, st.player_model)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -12.0)
	if obj_key != "":
		GameState.set_objective_key(obj_key)
	else:
		GameState.set_objective("")
	await hud.fade_to(0.0, 0.38)
	await hud.title_card(Loc.t(tkey), _daily3d_title_sub(), 1.0)
	match part:
		"morning":
			await _daily3d_play_date_events("morning_home")
			await _daily3d_play_pending_mornings()
		"evening":
			await _daily3d_play_date_events("home_evening")
	if part == "evening":
		_unlock_player()
		if _daily3d_pending_line != "":
			var pl := _daily3d_pending_line
			_daily3d_pending_line = ""
			await _toast_line(pl)
		if _daily3d_active:
			await _daily3d_weekend_dinner_choice()
	elif part == "night":
		_unlock_player()
		await _daily3d_weekend_night_choice()
	else:
		if part == "morning":
			await _daily3d_play_var_line("weekend", _daily3d_date)
		_unlock_player()


func _daily3d_check_home_trigger(home: HomeStage) -> void:
	if not _daily3d_active or player == null or home == null:
		return
	match _daily3d_phase:
		"home_morning":
			if player.position.distance_to(HomeStage.EXIT_POS) < 1.0:
				_daily3d_on_home_exit()
		"night_home":
			if _stealth_active and _daily3d_night_mode == "go" and player.position.distance_to(HomeStage.MIRROR_FRONT_POINT) < 0.95:
				_daily3d_on_mirror_reached()
		"weekend_morning", "weekend_afternoon":
			var inside := home.living_trigger_rect.has_point(Vector2(player.position.x, player.position.z))
			if not inside:
				_daily3d_home_armed = true
			elif _daily3d_home_armed:
				_daily3d_home_armed = false
				if _daily3d_phase == "weekend_morning":
					_daily3d_weekend_morning_choice()
				else:
					_daily3d_weekend_afternoon_choice()


func _daily3d_weekend_morning_choice() -> void:
	if busy or dialogue.active or not _daily3d_active:
		return
	_lock_player()
	await _daily3d_play_slot_choice("morning")
	if not _daily3d_active:
		return
	_daily3d_enter_weekend_home(_daily3d_date, "afternoon")


func _daily3d_weekend_afternoon_choice() -> void:
	if busy or dialogue.active or not _daily3d_active:
		return
	_lock_player()
	var picked := await _daily3d_play_slot_choice("after_school")
	if not _daily3d_active:
		return
	if picked == "town":
		_daily3d_phase = "weekend_town"
		busy = false
		_on_daily_town_requested()
		return
	_daily3d_enter_weekend_home(_daily3d_date, "evening")


func _daily3d_weekend_dinner_choice() -> void:
	if busy or dialogue.active or not _daily3d_active:
		return
	_lock_player()
	await _daily3d_play_slot_choice("night_mom")
	if not _daily3d_active:
		return
	_daily3d_enter_weekend_home(_daily3d_date, "night")


func _daily3d_weekend_night_choice() -> void:
	if busy or dialogue.active or not _daily3d_active:
		return
	_lock_player()
	await _daily3d_play_slot_choice("night_activity")
	if not _daily3d_active:
		return
	TimeSystem.set_slot("late_night")
	_daily3d_phase = "night_home"
	_daily3d_home_armed = false
	GameState.set_objective_key("obj.daily.night_home")
	# 周末夜晚活动结束后到凌晨 2:47：把玩家从客厅挪回自己的卧室，再从卧室出来
	_move_player_to_bedroom()
	# v2.4 修复：周末/假日/暑假夜晚与上学日一致，弹出凌晨选项前先播日期事件与沈砚短信（如暑假 7/20–8/16 沈砚第一节）
	if not busy:
		_lock_player()
	await _daily3d_play_date_events("night_home")
	await _daily3d_play_friend_night_event()
	if not _daily3d_active or _daily3d_phase != "night_home":
		return
	_daily3d_night_choice()


## 凌晨 2:47 出生/站位：林昼自己的卧室床边（床侧安全空地）
func _move_player_to_bedroom() -> void:
	if player == null:
		return
	player.position = HomeStage.BED_SIDE_POINT
	if player.model != null:
		player.model.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	if cam != null:
		cam.snap()


## StoryDirector 完成某关键日流程后回调：推进到下一天
func _after_story_day() -> void:
	if current_stage == STAGE_END:
		return
	TimeSystem.next_day()
	_enter_day(TimeSystem.date_str())


func _on_daily_day_finished() -> void:
	busy = false
	TimeSystem.next_day()
	_enter_day(TimeSystem.date_str())


func _on_daily_skip_done(target_date: String) -> void:
	busy = false
	_enter_day(target_date)


## 3D 日常右上角「快进」：自动安排中间的非关键日，直接跳到下一个关键日（等价旧面板的快进功能）
func _on_daily_skip_pressed() -> void:
	if not _daily3d_active or busy or dialogue.active:
		return
	_lock_player()
	var yes: bool = await confirm.ask(Loc.t("ui.daily.skip_confirm"), Loc.t("ui.confirm.yes"), Loc.t("ui.confirm.cancel"))
	if not yes:
		_unlock_player()
		return
	var from_date := _daily3d_date
	var idx := TimeSystem.date_index()
	var cand := idx + 1
	var days := 0
	var guard := 0
	while cand < TimeSystem.days.size() and guard < 400:
		guard += 1
		var ds := str((TimeSystem.days[cand] as Dictionary).get("date", ""))
		if ds > "2009-11-09":
			break
		if story != null and story.has_day(ds):
			break
		if daily_loop != null:
			daily_loop.main = self
			daily_loop._auto_day(ds)
		GameState.grant_daily_teammate_xp(ds)
		GameState.set_flag("daily_done_" + ds, true)
		days += 1
		cand += 1
	var target := from_date
	if cand < TimeSystem.days.size():
		target = str((TimeSystem.days[cand] as Dictionary).get("date", from_date))
	else:
		target = "2009-11-09"
	GameState.set_flag("daily_done_" + from_date, true)
	var txt := ""
	if days > 0:
		txt = Loc.tf("ui.daily.summary_fmt", {"from": from_date, "to": target, "days": days}) + "\n" + Loc.tf("ui.daily.summary_stats", {
			"dad": GameState.aff_value("lin_yue"),
			"mom": GameState.aff_value("su_qing"),
			"floor": GameState.mirror_floor,
			"iq": GameState.stat("iq"),
		}) + "\n"
	txt += Loc.tf("ui.daily.skip_done", {"date": target})
	if Loc.has_key("schedule.skip.note"):
		txt += "\n" + Loc.t("schedule.skip.note")
	_daily3d_active = false
	_daily3d_date = ""
	_daily3d_phase = ""
	_daily3d_awaiting_quiz = false
	await hud.fade_to(1.0, 0.35)
	_clear_world()
	await hud.black_text(txt, 1.6)
	TimeSystem.begin(target, "morning")
	_enter_day(target)


func _on_daily_quiz_requested(subject: String) -> void:
	if quiz_panel == null:
		return
	if _quiz_bank_data.is_empty() and FileAccess.file_exists("res://data/quiz_bank.json"):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/quiz_bank.json"))
		if d is Dictionary:
			_quiz_bank_data = d
	var qs: Array = []
	for qv in _quiz_bank_data.get("questions", []):
		if qv is Dictionary and str((qv as Dictionary).get("subject", "")) == subject:
			qs.append(qv)
	if qs.is_empty():
		return
	_daily_quiz_slot = "am"
	_daily_quiz_date = TimeSystem.date_str()
	if _daily3d_active:
		_daily_quiz_slot = "pm" if _daily3d_phase == "class_pm" else "am"
		_daily_quiz_date = _daily3d_date
	elif daily_loop != null and daily_loop._date != "":
		_daily_quiz_slot = daily_loop.current_quiz_slot()
		_daily_quiz_date = daily_loop._date
	var idx := TimeSystem.date_index() * 2 + (1 if _daily_quiz_slot == "pm" else 0)
	var q: Dictionary = qs[idx % qs.size()]
	_daily_quiz_subject = subject
	_daily_quiz_q = q
	var subject_name := subject
	if Loc.has_key("quiz.subject." + subject):
		subject_name = Loc.t("quiz.subject." + subject)
	elif _quiz_bank_data.get("subject_names") is Dictionary:
		subject_name = str((_quiz_bank_data["subject_names"] as Dictionary).get(subject, subject))
	var teachers := {"chinese": "teacher_liang", "math": "chen_li", "english": "teacher_wen", "physics": "teacher_lu", "science": "teacher_tang"}
	var teacher_name := Loc.char_name(str(teachers.get(subject, "chen_li")))
	quiz_panel.auto = _auto_story
	quiz_panel.open_question(q, subject_name, teacher_name)


func _on_quiz_answered(qid: String, chosen: int, correct: bool) -> void:
	var q := _daily_quiz_q
	if q.is_empty() or str(q.get("id", "")) != qid:
		# 非日常抽问（若以后有其它入口），直接返回
		q = {}
	var lvl := int(q.get("level", 1))
	var iq := 0
	var skill := 1
	var imp := 0
	if correct:
		if lvl >= 3:
			iq = 2
			skill = 4
			imp = 2
		elif lvl == 2:
			iq = 1
			skill = 3
			imp = 2
		else:
			iq = 1
			skill = 2
			imp = 1
	GameState.add_stat("iq", iq)
	GameState.add_xp(5 if correct else 2)
	var subj := _daily_quiz_subject if _daily_quiz_subject != "" else str(q.get("subject", ""))
	if subj != "":
		GameState.flags["skill_" + subj] = int(GameState.flags.get("skill_" + subj, 50)) + skill
		GameState.flags["teacher_" + subj] = int(GameState.flags.get("teacher_" + subj, 40)) + imp
	if correct:
		var streak := int(GameState.flags.get("quiz_streak", 0)) + 1
		if streak >= 3:
			GameState.add_stat("iq", 1)
			streak = 0
		GameState.flags["quiz_streak"] = streak
	else:
		GameState.flags["quiz_streak"] = 0
	var ds := _daily_quiz_date if _daily_quiz_date != "" else TimeSystem.date_str()
	if not q.is_empty():
		var prefix := "daily_quiz_pm_" if _daily_quiz_slot == "pm" else "daily_quiz_"
		var ok_prefix := "daily_quiz_pm_ok_" if _daily_quiz_slot == "pm" else "daily_quiz_ok_"
		GameState.set_flag(prefix + ds, true)
		GameState.set_flag(ok_prefix + ds, correct)


func _on_quiz_closed() -> void:
	if _teleporting:
		return
	if daily_loop != null and daily_loop.is_open():
		daily_loop.on_quiz_closed()
	if _daily3d_active and _daily3d_awaiting_quiz:
		_daily3d_awaiting_quiz = false
		_daily3d_after_quiz()


func _on_daily_save_requested() -> void:
	if busy:
		return
	GameState.set_flag("daily_saved_" + TimeSystem.date_str(), true)
	_open_save_panel()


func _on_daily_town_requested() -> void:
	if busy or dialogue.active:
		return
	_daily_town_active = true
	_open_town_map()


## 显示五卷主线结局（v2.3：ending1 / ending2 / ending3 / auto_ending；兼容旧 true_plus / true_dad / true_mom / bad_stopped / bad_reflection / auto_true）
func _show_story_ending(mode: String) -> void:
	var resolved := mode
	if mode == "auto_ending":
		resolved = _resolve_story_ending_mode()
	elif mode == "auto_true":
		resolved = _resolve_true_ending()
	if resolved == "":
		resolved = "ending2"
	GameState.set_flag("ending_" + resolved, true)
	if SaveSystem.has_method("record_ending") and not _is_auto_test_context():
		SaveSystem.record_ending(resolved)   # v2.4 跨存档通关记录（user://ending_record.json，二周目入口；自动测试/调试不写）
	_end_mode = resolved
	await hud.fade_to(1.0, 0.45)
	if story != null:
		story.stop()
	if daily_loop != null and daily_loop.is_open():
		daily_loop.close()
	_clear_world()
	current_stage = STAGE_END
	joystick.visible = false
	joystick.enabled = false
	_show_end_screen(resolved)
	await hud.fade_to(0.0, 0.5)
	busy = false


## 自动测试/调试上下文（不写真实通关记录 user://ending_record.json）
func _is_auto_test_context() -> bool:
	return _story_test != "" or _debug_flow or _debug_ui_test != "" or _debug_day != "" or _debug_stage != "" or _debug_chapter >= 0 or _debug_ending != "" or _auto_story


## 还原 --story-test 开始时备份的真实通关记录
func _restore_ending_record_backup() -> void:
	if not _ending_record_bak_valid:
		return
	_ending_record_bak_valid = false
	if _ending_record_bak_had:
		if SaveSystem.has_method("write_ending_record"):
			SaveSystem.write_ending_record(_ending_record_bak)
	elif FileAccess.file_exists(SaveSystem.ending_record_path()):
		DirAccess.remove_absolute(SaveSystem.ending_record_path())


## v2.3 结局解析（auto_ending）：
##   11/1 父母好感不达标（fin_bad_stopped / ending1_parents）→ ending1（被合并的世界）
##   11/7 说服成功（fin_persuade_ok）→ ending3（新的一天开始了）
##   其余（说服失败 / 陆昭没有回来）→ ending2（没有回来的人）
func _resolve_story_ending_mode() -> String:
	if bool(GameState.get_flag("fin_bad_stopped", false)) or bool(GameState.get_flag("ending1_parents", false)):
		return "ending1"
	if bool(GameState.get_flag("fin_persuade_ok", false)):
		return "ending3"
	return "ending2"


## 旧版结局解析（true_plus / true_dad / true_mom / bad_stopped），仅保留兼容旧流程/旧存档
func _resolve_true_ending() -> String:
	var d := GameState.aff_value("lin_yue")
	var m := GameState.aff_value("su_qing")
	if d >= 100 and m >= 100:
		return "true_plus"
	if d >= 100:
		return "true_dad"
	if m >= 100:
		return "true_mom"
	return "bad_stopped"


## 自测（--check-spawns）：全部 flow 步骤的出生点不得落在障碍物内或边界外（防止出生在床/桌椅里卡住）
func _debug_check_spawns() -> void:
	await get_tree().process_frame
	var items := story.spawn_audit()
	var total := 0
	var blocked_n := 0
	var cache: Dictionary = {}
	for it in items:
		var step: Dictionary = it["step"]
		var map_key := str(step.get("map", "home"))
		var props: Dictionary = step.get("map_props", {})
		var key := map_key + "|" + JSON.stringify(props)
		var st: StageBase = cache.get(key, null)
		if st == null:
			st = _load_map(map_key)
			if st == null:
				print("SPAWN_AUDIT FAIL missing map ", map_key)
				blocked_n += 1
				continue
			if props.has("mode"):
				st.set("mode", str(props["mode"]))
			if props.has("phase"):
				st.set("phase", str(props["phase"]))
			if props.has("show_dad_night"):
				st.set("show_dad_night", bool(props["show_dad_night"]))
			add_child(st)
			cache[key] = st
		var spawn_name: Variant = step.get("spawn", "default")
		var sp := Vector3.ZERO
		if spawn_name is Array and (spawn_name as Array).size() >= 2:
			sp = Vector3(float(spawn_name[0]), 0.0, float(spawn_name[1]))
		else:
			sp = story._anchor_pos(st, map_key, str(spawn_name))
		total += 1
		# 就座步骤的出生点就是课桌椅位置（player_sitting），不是可行走空地，不参与阻挡审计
		if bool(step.get("player_sitting", false)):
			continue
		if story._spawn_blocked_at(st, Vector2(sp.x, sp.z)):
			blocked_n += 1
			var safe := story._safe_spawn(st, sp)
			print("SPAWN_AUDIT BLOCKED ", it["date"], " ", step.get("id", ""), " map=", map_key, " props=", props, " spawn=", spawn_name, " pos=(", sp.x, ",", sp.z, ") -> safe=(", safe.x, ",", safe.z, ")")
	for k in cache.keys():
		(cache[k] as Node).queue_free()
	print("SPAWN_AUDIT ", "OK" if blocked_n == 0 else "FAIL", " total=", total, " blocked=", blocked_n)
	get_tree().quit()


func _debug_enter_day(date_str: String) -> void:
	_prep_story_state(date_str)
	_enter_day(date_str)


## 自动回归测试：--story-test=vol1|vol2|vol3|vol4|vol5|all|bad|dad_only|mom_only|e1|e2|e3|<日期>
## e1/bad = 结局1（父母好感不达标）；dad_only/mom_only = 结局1（仅一方达标）；e2 = 结局2（说服失败）；e3 = 结局3（说服成功）
func _debug_story_test_run(what: String) -> void:
	dialogue.auto_play = true
	_auto_story = true
	_auto_combat = true
	# v2.4：自动测试不污染玩家真实通关记录（先备份；结束/超时还原；_show_story_ending 另有守卫不写）
	_ending_record_bak_valid = SaveSystem.has_method("read_ending_record") and SaveSystem.has_method("write_ending_record")
	_ending_record_bak_had = FileAccess.file_exists(SaveSystem.ending_record_path())
	_ending_record_bak = SaveSystem.read_ending_record() if _ending_record_bak_valid else {}
	if story != null:
		story.auto = true
	var start_date := "2009-03-02"
	match what:
		"vol1":
			start_date = "2009-03-02"
			_story_test_stop = "2009-04-30"
		"vol2":
			start_date = "2009-05-01"
			_story_test_stop = "2009-05-31"
		"vol3":
			start_date = "2009-06-06"
			_story_test_stop = "2009-08-30"
		"vol4":
			start_date = "2009-09-01"
			_story_test_stop = "2009-10-31"
		"vol5":
			start_date = "2009-11-01"
			_story_test_stop = ""
		"all":
			start_date = "2009-03-02"
			_story_test_stop = ""
		"bad", "dad_only", "mom_only", "e1", "e2", "e3":
			start_date = "2009-11-01"
			_story_test_stop = ""
		_:
			if what.begins_with("2009-"):
				start_date = what
				_story_test_stop = what
	_prep_story_state(start_date)
	# v2.3：从 11/1 起跑前清理旧结局/分支 flag，确保结局判定干净
	for fk in ["fin_bad_stopped", "ending1_parents", "fin_persuade_ok", "fin_persuade_fail",
			"fin_choose_reflection_bad", "parents_support", "debug_auto_choice"]:
		GameState.flags.erase(fk)
	if what == "bad" or what == "e1":
		# 结局 1：11/1 父母好感不达标（60 / 70，无心结）
		GameState.affection["lin_yue"] = 60
		GameState.affection["su_qing"] = 70
		GameState.flags.erase("dad_heart_unlocked")
		GameState.flags.erase("mom_heart_unlocked")
	elif what == "dad_only":
		# 结局 1：只有爸爸达标（林岳 100 + 心结，苏晴 75）
		GameState.affection["lin_yue"] = 100
		GameState.flags["dad_heart_unlocked"] = true
		GameState.affection["su_qing"] = 75
		GameState.flags.erase("mom_heart_unlocked")
	elif what == "mom_only":
		# 结局 1：只有妈妈达标（苏晴 100 + 心结，林岳 75）
		GameState.affection["su_qing"] = 100
		GameState.flags["mom_heart_unlocked"] = true
		GameState.affection["lin_yue"] = 75
		GameState.flags.erase("dad_heart_unlocked")
	elif what == "e2":
		# 结局 2：父母都达标 + 11/7 自动选说服失败（id: persuade_fail）
		GameState.affection["lin_yue"] = 100
		GameState.affection["su_qing"] = 100
		GameState.flags["dad_heart_unlocked"] = true
		GameState.flags["mom_heart_unlocked"] = true
		GameState.flags["debug_auto_choice"] = "persuade_fail"
	elif what == "e3":
		# 结局 3：父母都达标 + 默认 prefer: true（说服成功）
		GameState.affection["lin_yue"] = 100
		GameState.affection["su_qing"] = 100
		GameState.flags["dad_heart_unlocked"] = true
		GameState.flags["mom_heart_unlocked"] = true
	_story_test_t0 = Time.get_ticks_msec()
	print("STORY_TEST start=%s what=%s" % [start_date, what])
	_enter_day(start_date)
	var last := ""
	while true:
		await get_tree().process_frame
		var ds := TimeSystem.date_str()
		if ds != last:
			last = ds
			print("STORY_TEST date=%s stage=%s" % [ds, current_stage])
		if current_stage == STAGE_END:
			_restore_ending_record_backup()
			print("STORY_TEST OK ending=%s elapsed=%.1fs" % [_end_mode, (Time.get_ticks_msec() - _story_test_t0) / 1000.0])
			get_tree().quit()
			return
		if daily_loop != null and daily_loop.is_open():
			# 自动安排日常日
			var dday := ds
			if daily_loop._date != "":
				dday = daily_loop._date
			daily_loop._auto_day(dday)
			GameState.set_flag("daily_done_" + dday, true)
			daily_loop.close()
			TimeSystem.next_day()
			_enter_day(TimeSystem.date_str())
			continue
		if (Time.get_ticks_msec() - _story_test_t0) > 1200000:
			_restore_ending_record_backup()
			print("STORY_TEST TIMEOUT date=%s stage=%s" % [ds, current_stage])
			get_tree().quit()
			return


# ---------------------------------------------------------------- 触发 / 每帧 / 输入

func _check_triggers() -> void:
	if stage_obj == null or player == null or busy or dialogue.active:
		return
	match current_stage:
		STAGE_LAB_ENTRANCE:
			var lst := stage_obj as LabEntranceStage
			if lst == null:
				return
			# 路口整幅矩形触发（覆盖走廊全宽 + 分支口，贴北墙/走分支侧都绕不过）；出口在撞人完成后才放行
			if not lst.bump_done and LabEntranceStage.BUMP_RECT.has_point(Vector2(player.position.x, player.position.z)):
				_on_lab_bump_triggered()
			elif lst.bump_done and player.position.distance_to(LabEntranceStage.EXIT_POINT) < LabEntranceStage.EXIT_RADIUS:
				_goto_lab_corridor()
		STAGE_LAB_CORRIDOR:
			if player.position.distance_to(LabCorridorStage.EXIT_POINT) < LabCorridorStage.EXIT_RADIUS:
				_goto_lab_room()
		STAGE_HOME:
			var home := stage_obj as HomeStage
			if home == null:
				return
			if _daily3d_active:
				_daily3d_check_home_trigger(home)
				return
			if _stealth_active:
				if player.position.distance_to(HomeStage.MIRROR_FRONT_POINT) < 0.85:
					_on_stealth_success()
			elif _home_exit_armed:
				if player.position.distance_to(HomeStage.EXIT_POS) < 1.0:
					_on_home_exit()
			elif _home_living_armed:
				if home.living_trigger_rect.has_point(Vector2(player.position.x, player.position.z)):
					_play_home_livingroom()
			elif _home_install_armed:
				if player.position.distance_to(HomeStage.MIRROR_FRONT_POINT) < 1.0:
					_on_home_mirror_install()
			elif _home_sleep_armed:
				if player.position.distance_to(HomeStage.BED_SIDE_POINT) < 1.0:
					_on_home_night_sleep()
			elif _home_night_menu_armed and home.mode == "night":
				if player.position.distance_to(HomeStage.DESK_POS) < 1.05:
					_on_home_night_desk()
		STAGE_SCHOOL:
			if _evening_study_active:
				# 晚自习：活动范围固定在教室里；走到前门/后门 = 离开教室直接回家（跳到凌晨）
				if player.position.distance_to(ClassroomStage.DOOR_POINT) < 0.95 or player.position.distance_to(ClassroomStage.BACK_DOOR_POINT) < 0.95:
					_on_evening_study_leave()
				return
			if _school_explore and _zone_guard > 0.0:
				return
			var day1_done := _school_exit_armed and _school_talked_count() >= school_npcs.size()
			if _school_explore:
				# 探索模式的教室（仅调试用 --stage=class_explore / zoneflow 自测）：前门 / 后门 → 1 楼最南部走廊
				if player.position.distance_to(ClassroomStage.DOOR_POINT) < 0.85:
					_goto_school_zone("southmost", "class109_front")
				elif player.position.distance_to(ClassroomStage.BACK_DOOR_POINT) < 0.85:
					_goto_school_zone("southmost", "class109_back")
			elif day1_done and player.position.distance_to(ClassroomStage.DOOR_POINT) < 1.35:
				_on_school_exit()
			elif day1_done and player.position.distance_to(ClassroomStage.BACK_DOOR_POINT) < 1.0:
				# 放学后（已和三位同学聊过）从后门出去：同样进入放学剧情（不再进入自由探索）
				_on_school_exit()
		STAGE_CLEAN:
			if player.position.distance_to(ClassroomCleanStage.DOOR_POINT) < 1.15:
				_goto_club_corridor()
			elif player.position.distance_to(ClassroomCleanStage.BACK_DOOR_POINT) < 1.0:
				# 值日时从后门出去：同样直接进入社团部门走廊（第一章剧情，不允许自由探索）
				_goto_club_corridor()
		STAGE_SCHOOL_ZONE:
			if _zone_guard > 0.0:
				return
			var zst := stage_obj as SchoolZoneStage
			if zst == null:
				return
			if _zone_story:
				# 第一章 · 社团部门走廊剧情模式：只有魔术部门口有交互（自动触发）
				var md := player.position.distance_to(SchoolZoneStage.MAGIC_DOOR_POINT)
				if _club_corridor_listened:
					if md < 1.05:
						_goto_clubroom()
				elif md < 1.45:
					_on_club_corridor_listen()
				return
			var pp := Vector2(player.position.x, player.position.z)
			for e in zst.exits:
				var er: Rect2 = e.rect
				if er.has_point(pp):
					_on_zone_exit(e)
					return
		STAGE_TOWN_LIFE:
			if _zone_guard > 0.0:
				return
			var tl := stage_obj as TownLifeStage
			if tl != null and tl.exit_rect().has_point(Vector2(player.position.x, player.position.z)):
				_leave_town_life()
		STAGE_CORRIDOR:
			if not _corridor_listened and player.position.z < SchoolCorridorStage.LISTEN_Z:
				_on_corridor_listen()
			elif _corridor_listened and player.position.z < SchoolCorridorStage.ENTER_Z:
				_goto_clubroom()
		STAGE_CLUBROOM:
			var cr_exit := player.position.z > ClubroomStage.EXIT_Z and absf(player.position.x) < ClubroomStage.EXIT_HALF_X
			var cr_mirror := player.position.distance_to(ClubroomStage.MIRROR_POS) < ClubroomStage.TOUCH_DIST
			if _club_explore:
				# 探索模式（魔术部）：走到南侧门口 → 回到社团部门走廊；镜子白天不能进，只给提示
				if cr_exit:
					_goto_school_zone("clubs", "from_magic")
				elif cr_mirror and not _club_mirror_told:
					_club_mirror_told = true
					_toast_line(Loc.t("ui.school.mirror_toast"))
			elif _club_story:
				# 第一章剧情：还没碰镜子也可以从南门回走廊；碰镜子 → 被吸入镜中世界
				if cr_mirror:
					_on_mirror_touch()
				elif cr_exit:
					_on_clubroom_story_exit()
			elif cr_mirror:
				_on_mirror_touch()
		STAGE_HALL:
			if _hall_exit_need_leave and player.position.distance_to(MirrorHallStage.EXIT_POS) > 2.0:
				_hall_exit_need_leave = false
			if _hall_teleport_need_leave and player.position.distance_to(MirrorHallStage.TELEPORT_POS) > 2.0:
				_hall_teleport_need_leave = false
			if _hall_tower_need_leave and player.position.distance_to(MirrorHallStage.TOWER_POS) > 2.0:
				_hall_tower_need_leave = false
			if _hall_doctor_armed and player.position.distance_to(MirrorHallStage.DOCTOR_POS) < MirrorHallStage.DOCTOR_TALK_DIST:
				_on_hall_doctor()
			elif _hall_tower_armed and not _hall_tower_need_leave and player.position.distance_to(MirrorHallStage.TOWER_POS) < MirrorHallStage.TOWER_DIST:
				_on_hall_tower_enter()
			elif _hall_tower_armed and not _hall_teleport_need_leave and player.position.distance_to(MirrorHallStage.TELEPORT_POS) < MirrorHallStage.TELEPORT_DIST:
				_on_hall_teleport_enter()
			elif _hall_exit_armed and not _hall_exit_need_leave and player.position.distance_to(MirrorHallStage.EXIT_POS) < 1.2:
				_on_hall_exit_confirm()
		STAGE_FLOOR1:
			var fl := stage_obj as MirrorFloor1Stage
			if fl == null or fl.combat == null or not fl.combat.active:
				return
			if not _floor_chest_done and player.position.distance_to(MirrorFloor1Stage.CHEST_POS) < 1.15:
				_floor_chest_done = true
				if fl.open_chest():
					GameState.add_item("bandage", 2)
					GameState.add_currency(40)
					action_hud.toast(Loc.tf("floor.chest_open", {"name": Loc.t("item.bandage.name"), "n": 2}), Color(0.95, 0.9, 0.6))
			if player.position.distance_to(MirrorFloor1Stage.STAIRS_POS) < 1.25:
				if not _floor_stairs_told:
					_floor_stairs_told = true
					action_hud.toast(Loc.t("floor.stairs_locked"), Color(0.95, 0.78, 0.5))
			elif player.position.distance_to(MirrorFloor1Stage.STAIRS_POS) > 2.2:
				_floor_stairs_told = false
			if player.position.distance_to(MirrorFloor1Stage.RETURN_POS) < 1.1 and not _floor_return_confirm:
				_floor_return_confirm = true
				_on_floor_return_portal()


func _on_home_exit() -> void:
	_home_exit_armed = false
	_goto_school(1)


## 是否计入游玩时长：正式游戏画面 + 未打开面板 + 非自动测试/截图模式（标题/结局/测试不计）
func _count_play_time() -> bool:
	if _debug_ui_test != "" or _story_test != "" or _debug_flow or _debug_check_spawns_flag or _shot_path != "":
		return false
	if current_stage == "" or current_stage == STAGE_TITLE or current_stage == STAGE_END:
		return false
	if _active_panel != "":
		return false
	return true


func _process(_delta: float) -> void:
	_frame += 1
	if _count_play_time():
		_play_seconds += _delta
	if _zone_guard > 0.0:
		_zone_guard = maxf(0.0, _zone_guard - _delta)
	if current_stage == STAGE_DUNGEON and _dungeon_active:
		_dungeon_process(_delta)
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
	if current_stage != STAGE_DAILY and _active_panel == "":
		_update_near_npc()
		_check_triggers()
	_update_top_menu()
	_update_time_hud()
	_update_weather_overlay()
	if hud != null:
		hud.objective_label.visible = not (action_hud != null and action_hud.visible) and current_stage != STAGE_DAILY
	# 对话/过场期间隐藏摇杆
	var want_joy := joystick.enabled and not dialogue.active and current_stage != STAGE_DAILY and current_stage != STAGE_END and current_stage != STAGE_TITLE and not (story != null and story.active and dialogue.active)
	if joystick.visible != want_joy:
		joystick.visible = want_joy


func _input(event: InputEvent) -> void:
	# 触屏兜底：按住摇杆时另一根手指点「对话」
	if event is InputEventScreenTouch and event.pressed:
		if interact_btn.visible and not busy and not dialogue.active and (not _near_npc.is_empty() or _near_save != "" or not _near_door.is_empty()):
			if interact_btn.get_global_rect().has_point(event.position):
				_on_interact_pressed()
				get_viewport().set_input_as_handled()
				return
	if event is InputEventKey and event.pressed and not event.echo:
		if current_stage == STAGE_TITLE:
			if _active_panel != "" or busy or title_menu == null or (confirm != null and confirm.is_open()):
				return
			if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E]:
				_on_start_pressed()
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
		elif event.keycode == KEY_E and not dialogue.active and not busy and (not _near_npc.is_empty() or _near_save != "" or not _near_door.is_empty()):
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

## 调试：主菜单自测（--ui-test=titleflow）：设置/读取面板开关（标题下不解锁摇杆）→ 开始新游戏进入序章
func _debug_title_flow_test() -> void:
	var ok := true
	show_title()
	await get_tree().create_timer(0.4).timeout
	if title_menu == null or current_stage != STAGE_TITLE:
		print("TITLE_TEST fail show title")
		ok = false
	_on_title_settings_pressed()
	await get_tree().create_timer(0.25).timeout
	if not settings_panel.is_open() or _active_panel != "settings" or not settings_panel._from_title:
		print("TITLE_TEST fail settings open active=", _active_panel)
		ok = false
	settings_panel.close()
	await get_tree().create_timer(0.25).timeout
	if _active_panel != "" or settings_panel.is_open() or joystick.enabled:
		print("TITLE_TEST fail settings close active=", _active_panel)
		ok = false
	_on_title_load_pressed()
	await get_tree().create_timer(0.25).timeout
	if not save_panel.is_open() or _active_panel != "load":
		print("TITLE_TEST fail load open active=", _active_panel)
		ok = false
	save_panel.close()
	await get_tree().create_timer(0.25).timeout
	if _active_panel != "" or save_panel.is_open() or joystick.enabled:
		print("TITLE_TEST fail load close active=", _active_panel)
		ok = false
	_on_start_pressed()
	await get_tree().create_timer(1.6).timeout
	if current_stage != STAGE_LAB_ENTRANCE or title_menu != null:
		print("TITLE_TEST fail new game stage=", current_stage, " menu=", title_menu)
		ok = false
	print("TITLE_TEST titleflow ", "OK" if ok else "FAIL")


## 调试：学校 1 楼分区自测（--ui-test=zoneflow）：所有出口→目标分区/出生点、109 前后门进出、不可进门的提示、魔术部进出
func _debug_zone_flow_test() -> void:
	var ok := true
	var zones := ["southmost", "south", "mid", "office", "north", "east_upper", "east_lower", "clubs", "garden"]
	for z in zones:
		_debug_enter_school_zone(str(z), "")
		await get_tree().create_timer(0.35).timeout
		var st := stage_obj as SchoolZoneStage
		if st == null:
			print("ZONE_TEST fail load ", z)
			ok = false
			continue
		for e in st.exits.duplicate():
			if str(e.to) == "leave":
				continue
			var to := str(e.to)
			var sp := str(e.spawn)
			_goto_school_zone(to, sp)
			await get_tree().create_timer(0.95).timeout
			var nst := stage_obj as SchoolZoneStage
			if current_stage != STAGE_SCHOOL_ZONE or nst == null or nst.zone != to:
				print("ZONE_TEST fail exit ", z, "->", to, " stage=", current_stage)
				ok = false
				_debug_enter_school_zone(str(z), "")
				await get_tree().create_timer(0.35).timeout
				continue
			var want: Vector3 = nst.spawn_pos(sp).pos
			if player.position.distance_to(want) > 0.6:
				print("ZONE_TEST fail spawn ", z, "->", to, " spawn=", sp, " pos=", player.position, " want=", want)
				ok = false
	# 教室 109 后门（可进）→ 探索教室 → 后门回到走廊
	_debug_enter_school_zone("southmost", "class109_back")
	await get_tree().create_timer(0.35).timeout
	_update_near_npc()
	var d := _near_door
	if d.is_empty() or str(d.get("kind", "")) != "class" or bool(d.get("locked", true)) or str(d.get("side", "")) != "back":
		print("ZONE_TEST fail near 109 back door: ", d)
		ok = false
	else:
		_enter_school_door(d)
		await get_tree().create_timer(1.0).timeout
		if current_stage != STAGE_SCHOOL or not _school_explore or not (stage_obj is ClassroomStage):
			print("ZONE_TEST fail enter classroom explore stage=", current_stage, " explore=", _school_explore)
			ok = false
		else:
			player.position = ClassroomStage.BACK_DOOR_POINT
			await get_tree().create_timer(0.3).timeout
			await get_tree().create_timer(0.95).timeout
			var bst := stage_obj as SchoolZoneStage
			if current_stage != STAGE_SCHOOL_ZONE or bst == null or bst.zone != "southmost" or player.position.distance_to(bst.spawn_pos("class109_back").pos) > 0.6:
				print("ZONE_TEST fail leave classroom back door stage=", current_stage)
				ok = false
	# 教室 108 门（不可进）：提示「不是自己的教室」
	_debug_enter_school_zone("southmost", "shot_108")
	await get_tree().create_timer(0.35).timeout
	_update_near_npc()
	d = _near_door
	if d.is_empty() or not bool(d.get("locked", true)) or str(d.get("prompt_key", "")) != "ui.school.locked_class":
		print("ZONE_TEST fail near 108 door: ", d)
		ok = false
	# 魔术部（可进）→ 社团教室探索 → 南门回社团部门
	_debug_enter_school_zone("clubs", "shot_magic")
	await get_tree().create_timer(0.35).timeout
	_update_near_npc()
	d = _near_door
	if d.is_empty() or str(d.get("kind", "")) != "club" or bool(d.get("locked", true)):
		print("ZONE_TEST fail near magic door: ", d)
		ok = false
	else:
		_enter_school_door(d)
		await get_tree().create_timer(1.0).timeout
		if current_stage != STAGE_CLUBROOM or not _club_explore:
			print("ZONE_TEST fail enter club explore stage=", current_stage)
			ok = false
		else:
			player.position = Vector3(0.0, 0.0, 2.25)
			await get_tree().create_timer(0.3).timeout
			await get_tree().create_timer(0.95).timeout
			var cst := stage_obj as SchoolZoneStage
			if current_stage != STAGE_SCHOOL_ZONE or cst == null or cst.zone != "clubs":
				print("ZONE_TEST fail leave magic club stage=", current_stage)
				ok = false
	# 学习部（不可进）
	_debug_enter_school_zone("clubs", "shot_locked_club")
	await get_tree().create_timer(0.35).timeout
	_update_near_npc()
	d = _near_door
	if d.is_empty() or not bool(d.get("locked", true)) or str(d.get("prompt_key", "")) != "ui.school.locked_club":
		print("ZONE_TEST fail near locked club door: ", d)
		ok = false
	print("ZONE_TEST zoneflow ", "OK" if ok else "FAIL")


## 调试自测（v1.14）：序章三地图全流程（lab_entrance 撞人 → lab_corridor 玻璃走廊 → lab_room 实验事故 → 第一天）
func _debug_prologue_test() -> void:
	var ok := true
	dialogue.auto_play = true
	_auto_story = true
	show_title()
	await _wait(0.4)
	_on_chapter_selected(0)
	var got := await _wait_until(func() -> bool: return current_stage == STAGE_LAB_ENTRANCE and not busy and player != null and not player.locked, 30.0)
	if not got:
		print("UI_TEST fail prologuetest enter lab_entrance stage=", current_stage, " busy=", busy)
		ok = false
	else:
		var est := stage_obj as LabEntranceStage
		if est == null or est.man_in_black == null or est.man_in_black.visible:
			print("UI_TEST fail prologuetest lab_entrance setup est=", est, " mib=", (est.man_in_black if est != null else null))
			ok = false
		elif not _audit_reachable(Vector2(player.position.x, player.position.z), Vector2(LabEntranceStage.BUMP_POINT.x, LabEntranceStage.BUMP_POINT.z), est.walk_bounds, est.obstacles):
			print("UI_TEST fail prologuetest bump point unreachable from spawn=", player.position)
			ok = false
		elif not _audit_reachable(Vector2(player.position.x, player.position.z), Vector2(LabEntranceStage.EXIT_POINT.x, LabEntranceStage.EXIT_POINT.z), est.walk_bounds, est.obstacles):
			print("UI_TEST fail prologuetest exit point unreachable from spawn=", player.position)
			ok = false
		else:
			# 负向回归（P0）：贴走廊西墙走路口（旧 1.35m 圆半径外）也必须触发撞人，不能绕过
			player.position = Vector3(-1.20, 0.0, 0.0)
			var b_ok := await _wait_until(func() -> bool: return not busy and player != null and not player.locked and stage_obj is LabEntranceStage and (stage_obj as LabEntranceStage).bump_done, 30.0)
			if not b_ok:
				print("UI_TEST fail prologuetest bump not triggered at side wall lane busy=", busy, " locked=", (player.locked if player != null else true))
				ok = false
			else:
				var est2 := stage_obj as LabEntranceStage
				if est2.man_in_black == null or est2.man_in_black.visible:
					print("UI_TEST fail prologuetest man_in_black visible after leave=", (est2.man_in_black.visible if est2.man_in_black != null else true))
					ok = false
				# 出口角落回归（P1）：贴走廊东北角（旧 1.15m 圆半径外）也要触发进场景 2
				player.position = Vector3(1.15, 0.0, -10.6)
				var c_ok := await _wait_until(func() -> bool: return current_stage == STAGE_LAB_CORRIDOR and not busy and player != null and not player.locked, 25.0)
				if not c_ok:
					print("UI_TEST fail prologuetest goto lab_corridor (corner exit) stage=", current_stage, " pos=", (player.position if player != null else Vector3.ZERO))
					ok = false
				else:
					var cst := stage_obj as LabCorridorStage
					if cst == null or cst.npcs.size() < 3:
						print("UI_TEST fail prologuetest lab_corridor npcs=", (cst.npcs.size() if cst != null else -1))
						ok = false
					elif not _audit_reachable(Vector2(player.position.x, player.position.z), Vector2(LabCorridorStage.EXIT_POINT.x, LabCorridorStage.EXIT_POINT.z), cst.walk_bounds, cst.obstacles):
						print("UI_TEST fail prologuetest corridor exit unreachable from spawn=", player.position)
						ok = false
					else:
						# 玻璃走廊东端角落（贴北侧玻璃）也要触发进三号镜室
						player.position = Vector3(10.6, 0.0, -1.15)
						var r_ok := await _wait_until(func() -> bool: return current_stage == STAGE_LAB_ROOM, 25.0)
						if not r_ok:
							print("UI_TEST fail prologuetest goto lab_room (corner exit) stage=", current_stage)
							ok = false
						else:
							var rst := stage_obj as LabRoomStage
							if rst == null or rst.npcs.size() < 3:
								print("UI_TEST fail prologuetest lab_room npcs=", (rst.npcs.size() if rst != null else -1))
								ok = false
							elif not _audit_reachable(Vector2(0.0, 3.55), Vector2(0.0, 0.9), rst.walk_bounds, rst.obstacles) or not _audit_reachable(Vector2(0.0, 3.55), Vector2(0.0, -1.35), rst.walk_bounds, rst.obstacles):
								print("UI_TEST fail prologuetest lab_room center/mirror unreachable from default spawn")
								ok = false
							var h_ok := await _wait_until(func() -> bool: return current_stage == STAGE_HOME and day == 1 and not busy and player != null and not player.locked, 90.0)
							if not h_ok:
								print("UI_TEST fail prologuetest to home stage=", current_stage, " day=", day)
								ok = false
	dialogue.auto_play = false
	_auto_story = false
	print("UI_TEST prologuetest ", "OK" if ok else "FAIL")
	get_tree().quit()


## 调试：UI 流程自测（--ui-test=hubflow）：状态面板 → 子面板 → 返回状态面板 → 关闭
func _debug_run_ui_test(name: String) -> void:
	await get_tree().create_timer(0.2).timeout
	if name == "prologuetest":
		await _debug_prologue_test()
		return
	if name == "zoneflow":
		await _debug_zone_flow_test()
		get_tree().quit()
		return
	if name == "titleflow":
		await _debug_title_flow_test()
		get_tree().quit()
		return
	if name == "dailyflow" or name == "daily3dflow":
		await _debug_daily3d_flow_test()
		get_tree().quit()
		return
	if name == "quizoral":
		await _debug_quiz_oral_test()
		get_tree().quit()
		return
	if name == "townflow" or name == "town3dflow":
		await _debug_town3d_flow_test()
		get_tree().quit()
		return
	if name == "saveflow":
		await _debug_save_flow_test()
		get_tree().quit()
		return
	if name == "questtest":
		await _debug_quest_test()
		get_tree().quit()
		return
	if name == "npctest":
		_debug_npc_test()
		return
	if name == "stealthtest":
		_debug_stealth_test()
		return
	if name == "rigtest":
		_debug_rig_test()
		return
	if name == "debugtest":
		await _debug_debug_menu_test()
		get_tree().quit()
		return
	if name == "teleporttest":
		await _debug_teleport_test()
		get_tree().quit()
		return
	if name == "maptest":
		await _debug_map_audit_test()
		get_tree().quit()
		return
	if name == "nighttest":
		await _debug_night_stealth_test()
		get_tree().quit()
		return
	if name == "schooltest":
		await _debug_school_roamers_test()
		get_tree().quit()
		return
	if name == "dungeonflow":
		await _debug_dungeon_flow_test()
		get_tree().quit()
		return
	if name == "mirroruitest":
		await _debug_mirror_ui_test()
		get_tree().quit()
		return
	if name == "hometest":
		await _debug_home_test()
		return
	if name == "bestiarytest":
		await _debug_bestiary_test()
		return
	if name == "halltest":
		await _debug_hall_return_test()
		return
	if name == "v26test":
		await _debug_v26_test()
		get_tree().quit()
		return
	if name == "v27test":
		await _debug_v27_test()
		return
	if name == "v28test":
		await _debug_v28_test()
		return
	if name == "v29test":
		await _debug_v29_test()
		return
	if name == "v26shot_floor" or name == "v26shot_toast":
		await _debug_v26_shot(name)
		return
	if name == "ridetest":
		await _debug_ride_test()
		return
	if name == "floortest":
		await _debug_floor_jump_test()
		return
	if name == "weapontest":
		await _debug_weapon_test()
		get_tree().quit()
		return
	if name == "skilltest":
		await _debug_skill_bar_test()
		get_tree().quit()
		return
	if name == "v20test":
		await _debug_v20_test()
		get_tree().quit()
		return
	if name == "climbtest":
		await _debug_climb_test()
		get_tree().quit()
		return
	if name != "hubflow":
		print("UI_TEST unknown ", name)
		get_tree().quit()
		return
	_debug_jump("hall")
	await get_tree().create_timer(0.8).timeout
	var ok := true
	_on_menu_panel_requested("status")
	await get_tree().create_timer(0.25).timeout
	if not (status_hub.is_open() and status_hub.visible and _active_panel == "status"):
		print("UI_TEST fail step1 hub open active=", _active_panel)
		ok = false
	if status_hub.find_child("Tile_compendium", true, false) == null or status_hub.find_child("Tile_mystery", true, false) != null:
		print("UI_TEST fail step1b hub compendium tile missing / mystery still present")
		ok = false
	_on_hub_tile_requested("backpack")
	await get_tree().create_timer(0.25).timeout
	if not (backpack_panel.is_open() and not status_hub.visible and _active_panel == "backpack"):
		print("UI_TEST fail step2 backpack open active=", _active_panel, " hub_vis=", status_hub.visible)
		ok = false
	backpack_panel.close()
	await get_tree().create_timer(0.25).timeout
	if not (status_hub.visible and _active_panel == "status" and not backpack_panel.is_open()):
		print("UI_TEST fail step3 back to hub active=", _active_panel, " hub_vis=", status_hub.visible)
		ok = false
	_on_hub_tile_requested("teammates")
	await get_tree().create_timer(0.25).timeout
	if not (teammate_panel.is_open() and teammate_panel._page == 0):
		print("UI_TEST fail step4 teammates open active=", _active_panel)
		ok = false
	teammate_panel.select_char("lin_zhou")
	await get_tree().create_timer(0.25).timeout
	if teammate_panel._page != 1:
		print("UI_TEST fail step5 teammates detail")
		ok = false
	teammate_panel.close()
	await get_tree().create_timer(0.25).timeout
	if not (status_hub.visible and _active_panel == "status"):
		print("UI_TEST fail step6 back to hub active=", _active_panel)
		ok = false
	_on_hub_tile_requested("status")
	await get_tree().create_timer(0.25).timeout
	if not (status_panel.is_open() and not status_hub.visible):
		print("UI_TEST fail step7 status open active=", _active_panel)
		ok = false
	status_panel.close()
	await get_tree().create_timer(0.25).timeout
	if not (status_hub.visible and _active_panel == "status"):
		print("UI_TEST fail step8 back to hub active=", _active_panel)
		ok = false
	_on_hub_tile_requested("compendium")
	await get_tree().create_timer(0.25).timeout
	if not (compendium_panel.is_open() and not status_hub.visible and _active_panel == "compendium"):
		print("UI_TEST fail step8b compendium open active=", _active_panel, " open=", compendium_panel.is_open())
		ok = false
	compendium_panel.close()
	await get_tree().create_timer(0.25).timeout
	if not (status_hub.visible and _active_panel == "status" and not compendium_panel.is_open()):
		print("UI_TEST fail step8c back to hub from compendium active=", _active_panel)
		ok = false
	status_hub.close()
	await get_tree().create_timer(0.25).timeout
	if not (_active_panel == "" and not status_hub.is_open() and not player.locked):
		print("UI_TEST fail step9 hub close active=", _active_panel, " locked=", player.locked)
		ok = false
	_on_menu_panel_requested("backpack")
	await get_tree().create_timer(0.25).timeout
	if not (backpack_panel.is_open() and _active_panel == "backpack"):
		print("UI_TEST fail step10 top backpack active=", _active_panel)
		ok = false
	backpack_panel.close()
	await get_tree().create_timer(0.25).timeout
	if not (_active_panel == "" and not backpack_panel.is_open() and not player.locked):
		print("UI_TEST fail step11 top backpack close active=", _active_panel)
		ok = false
	print("UI_TEST hubflow ", "OK" if ok else "FAIL", " active=", _active_panel)
	get_tree().quit()


## 调试自测（2026-12-24 第二轮）：课堂口头点名问答（--ui-test=quizoral）
## 旧 DialogueUI 同款底框 + 分页：点名→提问→点选/1-4 即交→点评→逐句讲解→最后点击干净关闭；
## 覆盖样式/位置/尺寸/字号、分页原文不丢、全题库 170×2 分页、passage、英文、auto、Esc、点击回归。
func _debug_quiz_oral_test() -> void:
	var bad: Array = []
	var start_locale := Loc.locale
	Loc.set_locale("zh_CN")
	if _shot_path != "":
		# 截图复核时用课堂坐姿场景作背景（不影响普通无头自测）
		_free_title_screen()
		_debug_enter_class_sit()
	var raw_bank: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/quiz_bank.json"))
	var bank: Dictionary = raw_bank if raw_bank is Dictionary else {}
	var qs: Array = bank.get("questions", [])
	var by_id := {}
	for qv in qs:
		if qv is Dictionary:
			by_id[str((qv as Dictionary).get("id", ""))] = qv
	var qs005: Dictionary = by_id.get("NS-005", {})
	var qch020: Dictionary = by_id.get("CH-020", {})
	var qch018: Dictionary = by_id.get("CH-018", {})
	var tdata := {"answered": 0, "qid": "", "chosen": -1, "correct": false, "closed": 0}
	var qp := QuizPanel.new()
	qp.name = "QuizOralTestPanel"
	add_child(qp)
	qp.answered.connect(func(qid: String, chosen: int, correct: bool) -> void:
		tdata["answered"] = int(tdata["answered"]) + 1
		tdata["qid"] = qid
		tdata["chosen"] = chosen
		tdata["correct"] = correct
	)
	qp.closed.connect(func() -> void:
		tdata["closed"] = int(tdata["closed"]) + 1
	)
	var click_root := func() -> void:
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.pressed = true
		qp._on_root_gui_input(mb)
	var send_key := func(key: int) -> void:
		var ke := InputEventKey.new()
		ke.keycode = key
		ke.pressed = true
		qp._input(ke)
	var reset_stats := func() -> void:
		tdata["answered"] = 0
		tdata["qid"] = ""
		tdata["chosen"] = -1
		tdata["correct"] = false
		tdata["closed"] = 0
	var compact := func(text: String) -> String:
		var s := text
		for ws in [" ", "\n", "\t", "\r", "　"]:
			s = s.replace(ws, "")
		return s
	var roll_to_options := func() -> bool:
		var g := 0
		while qp.is_open() and not qp._options_active() and g < 60:
			click_root.call()
			g += 1
		return qp.is_open() and qp._options_active()

	# 0) 旧 DialogueUI 同款底框 + 点名；roll 点击进入题目/选项
	reset_stats.call()
	qp.auto = false
	qp.open_question(qs005, Loc.t("quiz.subject.science"), Loc.char_name("teacher_tang"))
	await _quiz_oral_audit_dialogue(qp, "zh_roll", bad)
	_quiz_oral_audit_style(qp, bad)
	await _capture_quiz_oral_shot("_zh_roll")
	if not qp.is_open() or qp._phase != "roll":
		bad.append("open phase=" + qp._phase)
	if qp._display_text() != Loc.char_name("lin_zhou") + "，你来回答一下这个问题。":
		bad.append("call_zh=" + qp._display_text())
	if qp._root.find_child("ResultBox", true, false) != null or qp._root.find_child("QuizScroll", true, false) != null:
		bad.append("old exam widgets still exist")
	if qp._root.find_child("Option0", true, false) != null or qp._root.find_child("QuestionBoard", true, false) != null:
		bad.append("options/board visible before question")
	if not roll_to_options.call():
		bad.append("could not reach option pages")
	await _quiz_oral_audit_dialogue(qp, "zh_question", bad)
	_quiz_oral_audit_style(qp, bad)
	await _capture_quiz_oral_shot("_zh_question")
	var btn0 := qp._option_btns[0] as Button if qp._option_btns.size() > 0 else null
	if qp._option_btns.size() != 4 or btn0 == null:
		bad.append("option buttons=" + str(qp._option_btns.size()))
	else:
		btn0.emit_signal("pressed")
	await _quiz_oral_audit_dialogue(qp, "zh_result_wrong", bad)
	await _capture_quiz_oral_shot("_zh_result_wrong")
	if int(tdata["answered"]) != 1 or bool(tdata["correct"]) or int(tdata["chosen"]) != 0 or str(tdata["qid"]) != "NS-005":
		bad.append("click submit stats=" + str(tdata))
	if qp._phase != "result" or not qp._result_text().contains("说得不对") or not qp._result_text().contains("柠檬汁"):
		bad.append("wrong result text=" + qp._result_text())
	if qp._result_text().find("解析：") >= 0 or qp._result_text().find("智商 +") >= 0:
		bad.append("result contains exam/result reward copy")
	# 点击翻过点评页 → 进入讲解
	var click_guard := 0
	while qp.is_open() and qp._phase == "result" and click_guard < 40:
		click_root.call()
		click_guard += 1
	if qp._phase != "explain":
		bad.append("click did not open explanation, phase=" + qp._phase)
	await _quiz_oral_audit_dialogue(qp, "zh_explain", bad)
	await _capture_quiz_oral_shot("_zh_explain")
	var chunks_zh: Array = qp._explain_lines.duplicate()
	var joined_zh := ""
	for c in chunks_zh:
		joined_zh += str(c)
	if chunks_zh.size() < 2 or chunks_zh.size() > 4:
		bad.append("zh explain chunks=" + str(chunks_zh.size()))
	if compact.call(joined_zh) != compact.call(str(qs005.get("explain", ""))):
		bad.append("zh explain text changed after chunking")
	# 逐页点击讲解（含分页），记录每页显示文本，最后一句点击必须干净关闭
	var seen_zh := ""
	var closed_clean := false
	var explain_guard := 0
	while qp.is_open() and qp._phase == "explain" and explain_guard < 200:
		var at_last := qp._explain_index == qp._explain_lines.size() - 1 and qp._explain_page == qp._explain_pages.size() - 1
		seen_zh += qp._display_text()
		await _quiz_oral_audit_dialogue(qp, "zh_explain_p" + str(explain_guard), bad)
		click_root.call()
		explain_guard += 1
		if at_last:
			closed_clean = (not qp.is_open()) and qp._root == null
			break
	if not closed_clean or qp.is_open() or qp._root != null:
		bad.append("last explain click not clean: open=" + str(qp.is_open()) + " root=" + str(qp._root))
	if int(tdata["closed"]) != 1 or int(tdata["answered"]) != 1:
		bad.append("zh finish stats=" + str(tdata))
	if compact.call(seen_zh) != compact.call(str(qs005.get("explain", ""))):
		bad.append("zh explanation pages lost text")

	# 1) 数字键 3 选对（正确项 C），answered 立即一次；Enter 翻点评、Space 进入讲解、Esc 关闭
	reset_stats.call()
	qp.open_question(qs005, Loc.t("quiz.subject.science"), Loc.char_name("teacher_tang"))
	if not roll_to_options.call():
		bad.append("key scenario did not reach options")
	send_key.call(KEY_3)
	if int(tdata["answered"]) != 1 or not bool(tdata["correct"]) or int(tdata["chosen"]) != 2:
		bad.append("key 3 submit stats=" + str(tdata))
	if qp._phase != "result" or not qp._result_text().contains("柠檬汁"):
		bad.append("correct result text=" + qp._result_text())
	var enter_guard := 0
	while qp.is_open() and qp._phase == "result" and enter_guard < 40:
		send_key.call(KEY_ENTER)
		enter_guard += 1
	if qp._phase != "explain":
		bad.append("enter did not open explanation, phase=" + qp._phase)
	if qp.is_open():
		send_key.call(KEY_SPACE)
	if qp.is_open():
		send_key.call(KEY_ESCAPE)
	if qp.is_open() or int(tdata["closed"]) != 1 or int(tdata["answered"]) != 1:
		bad.append("key branch finish stats=" + str(tdata))

	# 2) 未作答 Esc：只关面板，不发 answered；_root 清空
	reset_stats.call()
	qp.open_question(qs005, Loc.t("quiz.subject.science"), Loc.char_name("teacher_tang"))
	if not roll_to_options.call():
		bad.append("esc scenario did not reach options")
	send_key.call(KEY_ESCAPE)
	if qp.is_open() or int(tdata["closed"]) != 1 or int(tdata["answered"]) != 0:
		bad.append("unanswered esc stats=" + str(tdata))
	if qp._root != null:
		bad.append("root not cleared after esc")

	# 3) auto：短延迟自动选正确答案→遍历所有分页/讲解→自动关闭
	reset_stats.call()
	qp.auto = true
	qp.open_question(qs005, Loc.t("quiz.subject.science"), Loc.char_name("teacher_tang"))
	var t0 := Time.get_ticks_msec()
	while qp.is_open() and Time.get_ticks_msec() - t0 < 8000:
		await get_tree().process_frame
	var auto_ms := Time.get_ticks_msec() - t0
	qp.auto = false
	if qp.is_open() or int(tdata["answered"]) != 1 or not bool(tdata["correct"]) or int(tdata["closed"]) != 1:
		bad.append("auto stats=" + str(tdata) + " open=" + str(qp.is_open()))
	if auto_ms <= 0:
		bad.append("auto had no delay")

	# 4) 带 passage 的题：阅读区在问答板上方可滚动，不压住旧对话框
	reset_stats.call()
	qp.open_question(qch020, Loc.t("quiz.subject.chinese"), Loc.char_name("teacher_liang"))
	if not roll_to_options.call():
		bad.append("passage question did not reach options")
	await _quiz_oral_audit_dialogue(qp, "zh_passage_question", bad)
	await _capture_quiz_oral_shot("_zh_passage_question")
	var psc := qp._root.find_child("PassageScroll", true, false) as ScrollContainer
	var ptxt := qp._root.find_child("PassageText", true, false) as Label
	if qp._phase != "question" or psc == null or ptxt == null or ptxt.text.strip_edges() == "":
		bad.append("passage widgets missing")
	else:
		var pvbar := psc.get_v_scroll_bar()
		if pvbar.max_value <= pvbar.page:
			bad.append("passage scrollbar not engaged max=" + str(pvbar.max_value) + " page=" + str(pvbar.page))
	send_key.call(KEY_ESCAPE)

	# 5) 英文：主角名 Loc.char_name("lin_zhou")，题干/选项/点评/讲解走 quiz_en
	Loc.set_locale("en")
	reset_stats.call()
	qp.open_question(qs005, Loc.t("quiz.subject.science"), Loc.char_name("teacher_tang"))
	if qp._display_text() != "Lin Zhou, answer this question.":
		bad.append("en call=" + qp._display_text())
	if not roll_to_options.call():
		bad.append("en question did not reach options")
	await _quiz_oral_audit_dialogue(qp, "en_question", bad)
	await _capture_quiz_oral_shot("_en_question")
	if qp._display_text() != Loc.t("quiz.NS-005.q"):
		bad.append("en question=" + qp._display_text())
	if qp._option_btns.size() < 3 or not (qp._option_btns[2] as Button).text.contains(Loc.t("quiz.NS-005.o2")):
		bad.append("en option text missing")
	send_key.call(KEY_3)
	if qp._phase != "result" or qp._result_text().find("Lin Zhou") < 0 or qp._result_text().find("Lemon juice") < 0 or qp._result_text().find("同学") >= 0:
		bad.append("en result=" + qp._result_text())
	send_key.call(KEY_ESCAPE)

	# 6) 长英文题目 CH-018：分多页才显示选项/问答板；逐页点击前进，原文不丢
	reset_stats.call()
	qp.open_question(qch018, "Chinese", "Teacher Liang")
	var qguard := 0
	var checked_mid := false
	while qp.is_open() and not qp._options_active() and qguard < 120:
		if qp._phase == "question":
			if qp._root.find_child("QuestionBoard", true, false) != null:
				bad.append("QuestionBoard visible before last question page")
			if not checked_mid:
				var qh := qp._root.find_child("HintLabel", true, false) as Label
				if qh == null or not qh.visible:
					bad.append("old hint not visible on question page")
				checked_mid = true
			await _quiz_oral_audit_dialogue(qp, "en_long_q" + str(qguard), bad)
		click_root.call()
		qguard += 1
	await _quiz_oral_audit_dialogue(qp, "en_long_q_options", bad)
	if not qp.is_open() or qp._phase != "question" or not qp._options_active():
		bad.append("long question did not reach options")
	if qp._question_pages.size() <= 1:
		bad.append("long question not paged=%d" % qp._question_pages.size())
	var qjoined := ""
	for pg in qp._question_pages:
		if qjoined != "":
			qjoined += " "
		qjoined += str(pg)
	if compact.call(qjoined) != compact.call(Loc.t("quiz.CH-018.q")):
		bad.append("long question pages lost text")
	if qp._root.find_child("QuestionBoard", true, false) == null:
		bad.append("board missing after long question")
	send_key.call(KEY_ESCAPE)

	# 7) 英文长 passage CH-020
	reset_stats.call()
	qp.open_question(qch020, "Chinese", "Teacher Liang")
	if not roll_to_options.call():
		bad.append("en passage question did not reach options")
	await _quiz_oral_audit_dialogue(qp, "en_passage_question", bad)
	await _capture_quiz_oral_shot("_en_passage_question")
	var epsc := qp._root.find_child("PassageScroll", true, false) as ScrollContainer
	if epsc != null:
		var epv := epsc.get_v_scroll_bar()
		if epv.max_value <= epv.page:
			bad.append("en passage scrollbar not engaged max=" + str(epv.max_value) + " page=" + str(epv.page))
	send_key.call(KEY_ESCAPE)
	Loc.set_locale("zh_CN")

	# 8) 全题库（170）× 中英：2-4 条讲解 + 每段点名/题目/对错点评/讲解在 26px 旧框内分页，
	#    每页都不缩字号能放下，翻页/拼接后原文不丢
	var split_n := 0
	var pages_n := 0
	var multi_texts := 0
	var max_page_len := 0
	for loc in ["zh_CN", "en"]:
		Loc.set_locale(loc)
		for qv in qs:
			if not (qv is Dictionary):
				continue
			var qd: Dictionary = qv
			qp._q = qd.duplicate(true)
			var qid := str(qd.get("id", ""))
			var raw_e := str(qd.get("explain", ""))
			if loc == "en":
				raw_e = Loc.t("quiz." + qid + ".e")
			var chunks: Array = qp._split_explain()
			split_n += 1
			if chunks.size() < 2 or chunks.size() > 4:
				bad.append("split count " + loc + "/" + qid + "=" + str(chunks.size()))
			var explain_join := ""
			for cv in chunks:
				var cs := str(cv)
				if explain_join != "" and loc == "en":
					explain_join += " "
				explain_join += cs
			if compact.call(explain_join) != compact.call(raw_e):
				bad.append("split text changed " + loc + "/" + qid)
			var qtext := str(qd.get("question", "")) if loc == "zh_CN" else Loc.t("quiz." + qid + ".q")
			var opts: Array = qd.get("options", [])
			var ai := clampi(int(qd.get("answer", 0)), 0, maxi(0, opts.size() - 1))
			var ans_text := str(opts[ai]) if ai < opts.size() else ""
			if loc == "en":
				ans_text = Loc.t("quiz." + qid + ".o" + str(ai))
			var student := Loc.char_name("lin_zhou")
			var call2 := Loc.tf("ui.quiz.oral_call_fmt", {"name": student})
			var res_ok := Loc.tf("ui.quiz.oral_correct_fmt", {"name": student, "answer": ans_text})
			var res_bad := Loc.tf("ui.quiz.oral_wrong_fmt", {"name": student, "answer": ans_text})
			var entries: Array = [["call", call2], ["q", qtext], ["ok", res_ok], ["bad", res_bad]]
			for cv in chunks:
				entries.append(["explain", str(cv)])
			for ent in entries:
				var raw_t := str(ent[1])
				var pages: Array = qp._paginate_text(raw_t)
				if pages.is_empty():
					bad.append("no pages " + loc + "/" + qid + " " + str(ent[0]))
				if pages.size() > 1:
					multi_texts += 1
				pages_n += pages.size()
				var pjoin := ""
				for pg in pages:
					var ps := str(pg)
					max_page_len = maxi(max_page_len, ps.length())
					if not qp._text_fits_one_page(ps):
						bad.append("page overflow " + loc + "/" + qid + " " + str(ent[0]))
					if pjoin != "" and loc == "en":
						pjoin += " "
					pjoin += ps
				if compact.call(pjoin) != compact.call(raw_t):
					bad.append("page text changed " + loc + "/" + qid + " " + str(ent[0]))
	qp._q = {}
	Loc.set_locale(start_locale)
	qp.queue_free()
	print("QUIZ_ORAL splits=", split_n, " pages=", pages_n, " multipage=", multi_texts, " max_page_len=", max_page_len, " auto_ms=", auto_ms)
	for b in bad:
		print("UI_TEST fail quizoral ", b)
	print("UI_TEST quizoral ", "OK" if bad.is_empty() else "FAIL")


func _quiz_oral_close_color(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.001 and absf(a.g - b.g) < 0.001 and absf(a.b - b.b) < 0.001 and absf(a.a - b.a) < 0.001


func _quiz_oral_audit_style(qp: QuizPanel, bad: Array) -> void:
	if qp == null or qp._root == null:
		bad.append("style: root is null")
		return
	var root := qp._root
	if root.find_child("SpeechPanel", true, false) != null or root.find_child("TeacherPlate", true, false) != null:
		bad.append("style: custom SpeechPanel/TeacherPlate still exists")
	var panel := root.find_child("DialoguePanel", true, false) as Panel
	if panel == null:
		bad.append("style: DialoguePanel missing")
		return
	if panel.position != QuizPanel.C_DIALOGUE_POS:
		bad.append("style: DialoguePanel pos=" + str(panel.position))
	if panel.size != QuizPanel.C_DIALOGUE_SIZE:
		bad.append("style: DialoguePanel size=" + str(panel.size))
	var sb := panel.get_theme_stylebox("panel") as StyleBoxFlat
	if sb == null:
		bad.append("style: DialoguePanel stylebox not flat")
	else:
		if not _quiz_oral_close_color(sb.bg_color, QuizPanel.C_DIALOGUE_BG):
			bad.append("style: DialoguePanel bg=" + str(sb.bg_color))
		if not _quiz_oral_close_color(sb.border_color, QuizPanel.C_DIALOGUE_BORDER):
			bad.append("style: DialoguePanel border=" + str(sb.border_color))
		if sb.border_width_left != 3 or sb.border_width_top != 3 or sb.border_width_right != 3 or sb.border_width_bottom != 3:
			bad.append("style: DialoguePanel border widths")
		if sb.corner_radius_top_left != 10 or sb.corner_radius_top_right != 10 or sb.corner_radius_bottom_left != 10 or sb.corner_radius_bottom_right != 10:
			bad.append("style: DialoguePanel corner radii")
		if sb.shadow_size != 0:
			bad.append("style: DialoguePanel has shadow")
	var name_l := root.find_child("NameLabel", true, false) as Label
	if name_l == null:
		bad.append("style: NameLabel missing")
	else:
		if name_l.position != QuizPanel.C_NAME_POS:
			bad.append("style: NameLabel pos=" + str(name_l.position))
		if name_l.get_theme_font_size("font_size") != QuizPanel.C_DIALOGUE_FS:
			bad.append("style: NameLabel font_size")
		if not _quiz_oral_close_color(name_l.get_theme_color("font_color"), Color(1, 1, 1)):
			bad.append("style: NameLabel color")
		if name_l.text != qp._teacher_name.strip_edges():
			bad.append("style: NameLabel text=" + name_l.text)
	var text_l := root.find_child("DialogueText", true, false) as Label
	if text_l == null:
		bad.append("style: DialogueText missing")
	else:
		if text_l.position != QuizPanel.C_TEXT_POS:
			bad.append("style: DialogueText pos=" + str(text_l.position))
		if text_l.size != QuizPanel.C_TEXT_SIZE:
			bad.append("style: DialogueText size=" + str(text_l.size))
		if text_l.get_theme_font_size("font_size") != QuizPanel.C_DIALOGUE_FS:
			bad.append("style: DialogueText font_size")
		if text_l.get_theme_constant("line_spacing") != QuizPanel.C_DIALOGUE_LINE_SPACING:
			bad.append("style: DialogueText line_spacing")
		if not _quiz_oral_close_color(text_l.get_theme_color("font_color"), QuizPanel.C_DIALOGUE_TEXT):
			bad.append("style: DialogueText color")
		if text_l.autowrap_mode != TextServer.AUTOWRAP_WORD_SMART:
			bad.append("style: DialogueText autowrap")
		if text_l.text != qp._display_text():
			bad.append("style: DialogueText differs from display")
	var hint_l := root.find_child("HintLabel", true, false) as Label
	if hint_l == null:
		bad.append("style: HintLabel missing")
	else:
		if hint_l.position != QuizPanel.C_HINT_POS or hint_l.size != QuizPanel.C_HINT_SIZE:
			bad.append("style: HintLabel rect")
		if hint_l.get_theme_font_size("font_size") != QuizPanel.C_HINT_FS:
			bad.append("style: HintLabel font_size")
		if hint_l.text != Loc.t("ui.dialogue.hint"):
			bad.append("style: HintLabel text=" + hint_l.text)
		if not _quiz_oral_close_color(hint_l.get_theme_color("font_color"), QuizPanel.C_HINT_COLOR):
			bad.append("style: HintLabel color")
		if hint_l.visible != (not qp._options_active()):
			bad.append("style: HintLabel visibility")
	var board := root.find_child("QuestionBoard", true, false) as Control
	if board != null and board.position.y + board.size.y > QuizPanel.C_DIALOGUE_POS.y:
		bad.append("style: QuestionBoard overlaps DialoguePanel")


func _quiz_oral_audit_dialogue(qp: QuizPanel, tag: String, bad: Array) -> void:
	await get_tree().process_frame
	if qp == null or qp._root == null:
		bad.append(tag + " root is null")
		return
	var root := qp._root
	var text_l := root.find_child("DialogueText", true, false) as Label
	if text_l == null:
		bad.append(tag + " DialogueText missing")
		return
	if text_l.position != QuizPanel.C_TEXT_POS or text_l.size != QuizPanel.C_TEXT_SIZE:
		bad.append("%s DialogueText rect wrong" % tag)
	if text_l.get_theme_font_size("font_size") != QuizPanel.C_DIALOGUE_FS:
		bad.append("%s DialogueText font_size=%d" % [tag, text_l.get_theme_font_size("font_size")])
	if text_l.text != qp._display_text():
		bad.append("%s DialogueText differs from page text" % tag)
	var f := text_l.get_theme_font("font")
	var fs := text_l.get_theme_font_size("font_size")
	var spacing := text_l.get_theme_constant("line_spacing")
	var lines := text_l.get_line_count()
	var needed := float(lines) * float(f.get_height(fs)) + float(maxi(0, lines - 1)) * float(spacing)
	if needed > text_l.size.y + 1.0:
		bad.append("%s DialogueText overflow lines=%d needed=%.1f h=%.1f" % [tag, lines, needed, text_l.size.y])
	var hint_l := root.find_child("HintLabel", true, false) as Label
	if hint_l == null:
		bad.append(tag + " HintLabel missing")
	elif hint_l.visible == qp._options_active():
		bad.append(tag + " hint visibility wrong")


func _capture_quiz_oral_shot(suffix: String) -> void:
	if _shot_path == "":
		return
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var base := _shot_path
	if base.to_lower().ends_with(".png"):
		base = base.substr(0, base.length() - 4)
	var err := img.save_png(base + suffix + ".png")
	print("SHOT quizoral ", suffix, " save_err=", err)


## 调试自测：日常循环（--ui-test=dailyflow）：2009-03-03（周二）
## 验证新时段表：早上 → 上午上课(抽问) → 下午上课(抽问) → 放学后(校园 3D 探索) → 晚自习(3D 教室闲聊加好感) → 凌晨
func _debug_daily_flow_test() -> void:
	var ok := true
	dialogue.auto_play = true
	_prep_story_state("2009-03-03")
	_enter_day("2009-03-03")
	await get_tree().create_timer(0.4).timeout
	if daily_loop == null or not daily_loop.is_open() or TimeSystem.date_str() != "2009-03-03":
		print("UI_TEST fail daily open stage=", current_stage, " date=", TimeSystem.date_str())
		ok = false
	else:
		var ids: Array = []
		for s in daily_loop._slots:
			ids.append(str((s as Dictionary).get("id", "")))
		print("DAILY_TEST slots=", ids)
		if ids != ["morning", "class", "afternoon_class", "after_school", "evening_study", "late"]:
			print("UI_TEST fail daily slots=", ids)
			ok = false
		# 1) 早上
		var s0: Dictionary = daily_loop._slots[daily_loop._slot_i]
		daily_loop._select_choice((s0.get("choices", []) as Array)[0])
		await _wait(0.08)
		if daily_loop._phase != "result":
			print("UI_TEST fail daily morning result")
			ok = false
		daily_loop._continue()
		await _wait(0.08)
		# 2) 上午上课（抽问）
		if daily_loop.current_slot_id() != "class":
			print("UI_TEST fail daily expected class got=", daily_loop.current_slot_id())
			ok = false
		var iq0 := GameState.stat("iq")
		_auto_story = true
		_on_daily_quiz_requested(daily_loop.quiz_subject_for_current())
		await _wait(0.7)
		_auto_story = false
		if not bool(GameState.get_flag("daily_quiz_2009-03-03", false)):
			print("UI_TEST fail daily am quiz flag not set; quiz_open=", quiz_panel.is_open())
			ok = false
		if GameState.stat("iq") <= iq0:
			print("UI_TEST fail daily am quiz iq not increased")
			ok = false
		daily_loop._select_choice((daily_loop._slots[daily_loop._slot_i].get("choices", []) as Array)[0])
		await _wait(0.08)
		daily_loop._continue()
		await _wait(0.08)
		# 3) 下午上课（抽问，与上午分开记）
		if daily_loop.current_slot_id() != "afternoon_class":
			print("UI_TEST fail daily expected afternoon_class got=", daily_loop.current_slot_id())
			ok = false
		if daily_loop._quiz_done:
			print("UI_TEST fail daily pm quiz should start unanswered")
			ok = false
		_auto_story = true
		_on_daily_quiz_requested(daily_loop.quiz_subject_for_current())
		await _wait(0.7)
		_auto_story = false
		if not bool(GameState.get_flag("daily_quiz_pm_2009-03-03", false)):
			print("UI_TEST fail daily pm quiz flag not set; quiz_open=", quiz_panel.is_open())
			ok = false
		daily_loop._select_choice((daily_loop._slots[daily_loop._slot_i].get("choices", []) as Array)[0])
		await _wait(0.08)
		daily_loop._continue()
		await _wait(0.08)
		# 4) 放学后：校园自由探索（1 楼 9 分区）
		if daily_loop.current_slot_id() != "after_school":
			print("UI_TEST fail daily expected after_school got=", daily_loop.current_slot_id())
			ok = false
		var campus_ch := {}
		for ch in (daily_loop._slots[daily_loop._slot_i] as Dictionary).get("choices", []):
			if ch is Dictionary and str((ch as Dictionary).get("explore", "")) == "campus":
				campus_ch = ch
		if campus_ch.is_empty():
			print("UI_TEST fail daily campus choice missing")
			ok = false
		else:
			daily_loop._select_choice(campus_ch)
			await _wait_until(func() -> bool: return current_stage == STAGE_SCHOOL_ZONE and _daily_campus_active and not busy and not player.locked, 30.0)
			var zst := stage_obj as SchoolZoneStage
			if zst == null or zst.zone != "southmost":
				print("UI_TEST fail daily campus enter stage=", current_stage, " zone=", (zst.zone if zst != null else "?"))
				ok = false
			if daily_loop.visible:
				print("UI_TEST fail daily panel should hide in campus")
				ok = false
			# 逛到北端（1 楼北部），再走到「离开学校」出口
			_goto_school_zone("north", "from_mid")
			await _wait_until(func() -> bool: return current_stage == STAGE_SCHOOL_ZONE and not busy and not player.locked and stage_obj is SchoolZoneStage and (stage_obj as SchoolZoneStage).zone == "north", 25.0)
			_on_leave_school()
			await _wait(0.35)
			if confirm.is_open():
				confirm._on_answer(true)
			await _wait_until(func() -> bool: return _evening_study_active and current_stage == STAGE_SCHOOL and not busy and not player.locked, 30.0)
			var est := stage_obj as ClassroomStage
			if est == null or est.phase != "evening_study":
				print("UI_TEST fail daily evening study enter stage=", current_stage, " phase=", (est.phase if est != null else "?"))
				ok = false
			elif est.npcs.size() != 3:
				print("UI_TEST fail daily evening npcs=", est.npcs.size())
				ok = false
			else:
				var has_teacher := false
				var all_sit := true
				var xz := {}
				for n in est.npcs:
					if str(n.id) == "chen_li":
						has_teacher = true
					var rr := n.get("rig") as CharacterRig
					if rr == null or not rr.sitting:
						all_sit = false
					if str(n.id) == "xia_zhi":
						xz = n
				if has_teacher or not all_sit or xz.is_empty():
					print("UI_TEST fail daily evening teacher=", has_teacher, " all_sit=", all_sit, " xz=", not xz.is_empty())
					ok = false
				else:
					var aff0 := GameState.aff_value("xia_zhi")
					_talk_to(xz)
					await _wait_until(func() -> bool: return not busy and not dialogue.active, 30.0)
					# v2.7：日常好感走 add_affection_daily（今日契合日 ×1.5 向上取整，3/3 周二契合夏栀 → +2）
					var aff_gain := int(ceil(1.0 * GameState.affection_boost_mul("xia_zhi", TimeSystem.date_str())))
					if GameState.aff_value("xia_zhi") != aff0 + aff_gain:
						print("UI_TEST fail daily evening affection before=", aff0, " after=", GameState.aff_value("xia_zhi"), " want_gain=", aff_gain)
						ok = false
					if not bool(GameState.get_flag("evening_talk_2009-03-03_xia_zhi", false)):
						print("UI_TEST fail daily evening talk flag")
						ok = false
					if est.has_npc_marker("xia_zhi"):
						print("UI_TEST fail daily evening marker not cleared")
						ok = false
				# 离开教室 → 直接进入凌晨面板
				player.position = ClassroomStage.DOOR_POINT
				await _wait(0.35)
				if confirm.is_open():
					confirm._on_answer(true)
				await _wait_until(func() -> bool: return current_stage == STAGE_DAILY and daily_loop.is_open() and daily_loop.current_slot_id() == "late", 25.0)
				if daily_loop.current_slot_id() != "late" or TimeSystem.slot != "late_night":
					print("UI_TEST fail daily evening leave slot=", daily_loop.current_slot_id(), " tslot=", TimeSystem.slot)
					ok = false
				if str(GameState.get_flag("daily_slot_2009-03-03_after_school", "")) != "campus":
					print("UI_TEST fail daily after_school flag=", GameState.get_flag("daily_slot_2009-03-03_after_school", ""))
					ok = false
				if str(GameState.get_flag("daily_slot_2009-03-03_evening_study", "")) != "leave":
					print("UI_TEST fail daily evening_study flag=", GameState.get_flag("daily_slot_2009-03-03_evening_study", ""))
					ok = false
				# 5) 凌晨：休息 → 结束当天 → 3/4
				var late_slot: Dictionary = daily_loop._slots[daily_loop._slot_i]
				daily_loop._select_choice((late_slot.get("choices", []) as Array)[1])
				await _wait(0.1)
				daily_loop._continue()
				await _wait(0.1)
				if daily_loop._phase != "end":
					print("UI_TEST fail daily did not reach end phase=", daily_loop._phase)
					ok = false
				else:
					daily_loop._continue()
					await _wait(0.6)
					if TimeSystem.date_str() != "2009-03-04" or not daily_loop.is_open():
						print("UI_TEST fail daily next day date=", TimeSystem.date_str(), " open=", daily_loop.is_open())
						ok = false
	dialogue.auto_play = false
	print("UI_TEST dailyflow ", "OK" if ok else "FAIL", " date=", TimeSystem.date_str())
	get_tree().quit()


## 调试：城镇生活场景自测（--ui-test=townflow）
## A. 2009-03-15（周日）日常 → 自由活动选「去临江街上逛逛」→ 临江地图 → 进入超市 3D → 和王姐对话（按日期取台词）
##    → 买咖啡 → 走到出口回临江地图 → 回家结算本时段
## B. 2009-03-10（周二）日常 → 放学后选「在学校走廊转转」→ 教学楼走廊 3D → 和同学对话 → 出口 → 回面板结算
func _debug_town_flow_test() -> void:
	var ok := true
	dialogue.auto_play = true
	_prep_story_state("2009-03-15")
	_enter_day("2009-03-15")
	await _wait(0.5)
	if daily_loop == null or not daily_loop.is_open():
		print("UI_TEST fail town daily not open stage=", current_stage)
		ok = false
	else:
		# 推进到 after_school 时段
		var guard := 0
		while daily_loop.is_open() and daily_loop._phase == "choose" and guard < 20:
			guard += 1
			var slot: Dictionary = daily_loop._slots[daily_loop._slot_i]
			if str(slot.get("id", "")) == "after_school":
				break
			daily_loop._select_choice((slot.get("choices", []) as Array)[0])
			await _wait(0.1)
			if daily_loop._phase == "result":
				daily_loop._continue()
				await _wait(0.1)
		var at_after := daily_loop._slot_i < daily_loop._slots.size() and str((daily_loop._slots[daily_loop._slot_i] as Dictionary).get("id", "")) == "after_school"
		if not at_after:
			print("UI_TEST fail town cannot reach after_school slot=", daily_loop._slot_i)
			ok = false
		else:
			var town_ch := {}
			for ch in (daily_loop._slots[daily_loop._slot_i] as Dictionary).get("choices", []):
				if ch is Dictionary and bool((ch as Dictionary).get("town", false)):
					town_ch = ch
			if town_ch.is_empty():
				print("UI_TEST fail town choice missing")
				ok = false
			else:
				daily_loop._select_choice(town_ch)
				await _wait(0.4)
				if town_map == null or not town_map.is_open():
					print("UI_TEST fail town map not open")
					ok = false
				else:
					_on_town_enter_location("market")
					await _wait_until(func() -> bool: return current_stage == STAGE_TOWN_LIFE and not busy and not player.locked, 25.0)
					var tl := stage_obj as TownLifeStage
					if tl == null or _town_loc != "supermarket" or tl.npcs.size() != 3:
						print("UI_TEST fail town enter stage=", current_stage, " loc=", _town_loc, " npcs=", (tl.npcs.size() if tl != null else -1))
						ok = false
					else:
						# 与王姐对话（NPC 激活 → 向系统问今天日期 → 取 2009-03-15 的台词）
						var res := NpcDialogueDB.resolve("npc_wang_jie", TimeSystem.date_str())
						if (res.get("lines", []) as Array).is_empty():
							print("UI_TEST fail town npc resolve empty")
							ok = false
						_talk_to(tl.npcs[0])
						await _wait_until(func() -> bool: return not busy and not dialogue.active, 30.0)
						if not bool(GameState.get_flag("npc_talk_npc_wang_jie_2009-03-15", false)):
							print("UI_TEST fail town npc talk flag")
							ok = false
						# 买咖啡（20 镜币 → 咖啡 +1）
						GameState.add_currency(50)
						var cur0 := GameState.currency
						var coffee0 := GameState.item_count("coffee")
						_do_town_action("buy_coffee")
						await _wait_until(func() -> bool: return not busy and not dialogue.active, 20.0)
						if GameState.item_count("coffee") != coffee0 + 1 or GameState.currency != cur0 - 20:
							print("UI_TEST fail town buy coffee cur=", GameState.currency, " coffee=", GameState.item_count("coffee"))
							ok = false
						# 走到出口 → 回临江地图
						player.position = Vector3(0.0, 0.0, 3.7)
						await _wait_until(func() -> bool: return current_stage == STAGE_DAILY and town_map != null and town_map.is_open(), 25.0)
						if town_map == null or not town_map.is_open():
							print("UI_TEST fail town exit did not reopen map stage=", current_stage)
							ok = false
						else:
							_on_town_return_home()
							await _wait(0.4)
							if confirm.is_open():
								confirm._on_answer(true)
							await _wait(0.6)
							if daily_loop._phase != "result" or str(GameState.get_flag("daily_slot_2009-03-15_after_school", "")) != "town":
								print("UI_TEST fail town home resolve phase=", daily_loop._phase, " flag=", GameState.get_flag("daily_slot_2009-03-15_after_school", ""))
								ok = false
	# ---- B. 非周日：城镇地图不可用（上学日放学后只有校园探索入口，没有 town 选项）----
	_prep_story_state("2009-03-10")
	_enter_day("2009-03-10")
	await _wait(0.5)
	var has_town := false
	var has_campus := false
	if daily_loop != null and daily_loop.is_open():
		for sv in daily_loop._slots:
			if sv is Dictionary and str((sv as Dictionary).get("id", "")) == "after_school":
				for ch2 in (sv as Dictionary).get("choices", []):
					if ch2 is Dictionary:
						if bool((ch2 as Dictionary).get("town", false)):
							has_town = true
						if str((ch2 as Dictionary).get("explore", "")) == "campus":
							has_campus = true
	if has_town or not has_campus:
		print("UI_TEST fail town weekday after_school has_town=", has_town, " campus=", has_campus)
		ok = false
	print("UI_TEST townflow ", "OK" if ok else "FAIL")
	get_tree().quit()


## 调试自测（v1.4）：非关键日 3D 日常流程（--ui-test=daily3dflow）：2009-03-03（周二）
## 家清晨 → 上学路途车聊 → 上午上课(抽问) → 下午上课(抽问) → 校园 1 楼 → 晚自习 → 3D 的凌晨家 → 书桌存档/读档 → 休息 → 3/4
func _debug_daily3d_flow_test() -> void:
	var ok := true
	dialogue.auto_play = true
	_auto_story = true
	_prep_story_state("2009-03-03")
	_enter_day("2009-03-03")
	var reached := await _wait_until(func() -> bool: return _daily3d_active and _daily3d_phase == "home_morning" and current_stage == STAGE_HOME and not busy and player != null and not player.locked, 30.0)
	if not reached:
		print("UI_TEST fail daily3d home_morning stage=", current_stage, " phase=", _daily3d_phase, " busy=", busy)
		ok = false
	else:
		var ids: Array = []
		for s in _daily3d_slots():
			ids.append(str((s as Dictionary).get("id", "")))
		print("DAILY3D slots=", ids)
		if ids != ["morning", "class", "afternoon_class", "after_school", "evening_study", "late"]:
			print("UI_TEST fail daily3d slots=", ids)
			ok = false
		# 1) 走到玄关 → 上学路途（3 行今日气息 + 车聊）→ 上午课堂抽问
		player.position = HomeStage.EXIT_POS
		await _wait(0.3)
		var am_ok := await _wait_until(func() -> bool: return GameState.get_flag("daily_quiz_2009-03-03", false) == true and str(GameState.get_flag("daily_slot_2009-03-03_class", "")) != "", 60.0)
		if not am_ok:
			print("UI_TEST fail daily3d am quiz/class phase=", _daily3d_phase, " quiz=", GameState.get_flag("daily_quiz_2009-03-03", false), " open=", quiz_panel.is_open())
			ok = false
		var iq1 := GameState.stat("iq")
		var pm_ok := await _wait_until(func() -> bool: return GameState.get_flag("daily_quiz_pm_2009-03-03", false) == true and str(GameState.get_flag("daily_slot_2009-03-03_afternoon_class", "")) != "", 60.0)
		if not pm_ok:
			print("UI_TEST fail daily3d pm quiz/class phase=", _daily3d_phase, " pm_quiz=", GameState.get_flag("daily_quiz_pm_2009-03-03", false))
			ok = false
		if GameState.stat("iq") <= iq1:
			print("UI_TEST fail daily3d pm quiz iq not increased")
			ok = false
		# 2) 放学后：3D 校园 1 楼
		var campus_ok := await _wait_until(func() -> bool: return current_stage == STAGE_SCHOOL_ZONE and _daily_campus_active and not busy and player != null and not player.locked, 60.0)
		var zst := stage_obj as SchoolZoneStage
		if not campus_ok or zst == null or zst.zone != "southmost":
			print("UI_TEST fail daily3d campus ok=", campus_ok, " stage=", current_stage, " zone=", (zst.zone if zst != null else "?"))
			ok = false
		else:
			_goto_school_zone("north", "from_mid")
			await _wait_until(func() -> bool: return current_stage == STAGE_SCHOOL_ZONE and not busy and player != null and not player.locked and stage_obj is SchoolZoneStage and (stage_obj as SchoolZoneStage).zone == "north", 25.0)
			_on_leave_school()
			await _wait(0.35)
			if confirm.is_open():
				confirm._on_answer(true)
			var ev_ok := await _wait_until(func() -> bool: return _evening_study_active and current_stage == STAGE_SCHOOL and not busy and player != null and not player.locked, 30.0)
			var est := stage_obj as ClassroomStage
			if not ev_ok or est == null or est.phase != "evening_study":
				print("UI_TEST fail daily3d evening ok=", ev_ok, " stage=", current_stage, " phase=", (est.phase if est != null else "?"))
				ok = false
			else:
				var has_teacher := false
				var all_sit := true
				var xz := {}
				for n in est.npcs:
					if str(n.id) == "chen_li":
						has_teacher = true
					var rr := n.get("rig") as CharacterRig
					if rr == null or not rr.sitting:
						all_sit = false
					if str(n.id) == "xia_zhi":
						xz = n
				if has_teacher or not all_sit or xz.is_empty() or est.npcs.size() != 3:
					print("UI_TEST fail daily3d evening teacher=", has_teacher, " sit=", all_sit, " xz=", not xz.is_empty(), " n=", est.npcs.size())
					ok = false
				else:
					var aff0 := GameState.aff_value("xia_zhi")
					_talk_to(xz)
					await _wait_until(func() -> bool: return not busy and not dialogue.active, 30.0)
					# v2.7：3/3 周二契合夏栀 → +1 变 +2（add_affection_daily 向上取整）
					var aff_gain := int(ceil(1.0 * GameState.affection_boost_mul("xia_zhi", TimeSystem.date_str())))
					if GameState.aff_value("xia_zhi") != aff0 + aff_gain or not bool(GameState.get_flag("evening_talk_2009-03-03_xia_zhi", false)) or est.has_npc_marker("xia_zhi"):
						print("UI_TEST fail daily3d evening talk aff=", aff0, "->", GameState.aff_value("xia_zhi"), " want_gain=", aff_gain)
						ok = false
				# 3) 离开教室 → 3D 的凌晨家：2:47 弹窗二选一（去打怪 / 老老实实睡觉）
				dialogue.auto_play = false
				player.position = ClassroomStage.DOOR_POINT
				await _wait(0.35)
				if confirm.is_open():
					confirm._on_answer(true)
				var nh_ok := await _wait_until(func() -> bool: return _daily3d_active and _daily3d_phase == "night_home" and current_stage == STAGE_HOME and dialogue.active, 40.0)
				for _k in 8:
					if dialogue.is_choices_visible():
						break
					dialogue.advance()
					await _wait(0.06)
				if not nh_ok or not dialogue.is_choices_visible() or TimeSystem.slot != "late_night":
					print("UI_TEST fail daily3d night choice ok=", nh_ok, " stage=", current_stage, " phase=", _daily3d_phase, " slot=", TimeSystem.slot)
					ok = false
				if player == null or player.position.distance_to(HomeStage.BED_SIDE_POINT) > 0.35:
					print("UI_TEST fail daily3d night spawn not bedroom pos=", (player.position if player != null else Vector3.ZERO))
					ok = false
				if str(GameState.get_flag("daily_slot_2009-03-03_after_school", "")) != "campus" or str(GameState.get_flag("daily_slot_2009-03-03_evening_study", "")) != "leave":
					print("UI_TEST fail daily3d slot flags after=", GameState.get_flag("daily_slot_2009-03-03_after_school", ""), " evening=", GameState.get_flag("daily_slot_2009-03-03_evening_study", ""))
					ok = false
				# 选项校验 + 存档字段校验（3 号槽，先备份真实槽位）
				var has_go := false
				var has_rest := false
				var rest_idx := -1
				for j in dialogue._cur_choices.size():
					var cj: Variant = dialogue._cur_choices[j]
					if cj is Dictionary:
						var cid := str((cj as Dictionary).get("id", ""))
						if cid == "go":
							has_go = true
						elif cid == "rest":
							has_rest = true
							rest_idx = j
				if not has_go or not has_rest:
					print("UI_TEST fail daily3d night choices go=", has_go, " rest=", has_rest)
					ok = false
				var slot3_path := SaveSystem.slot_path(3)
				var had3 := FileAccess.file_exists(slot3_path)
				var bak3 := FileAccess.get_file_as_string(slot3_path) if had3 else ""
				if had3:
					SaveSystem.delete_slot(3)
				_on_save_requested(3)
				await _wait(0.2)
				var d3 := SaveSystem.read_slot(3)
				if not SaveSystem.has_slot(3) or not bool(d3.get("daily3d_active", false)) or str(d3.get("daily3d_phase", "")) != "night_home":
					print("UI_TEST fail daily3d save data=", d3.get("daily3d_active", "?"), "/", d3.get("daily3d_phase", "?"))
					ok = false
				save_panel.close()
				await _wait(0.25)
				if dialogue.active:
					_lock_player()
				SaveSystem.delete_slot(3)
				if had3:
					var fbak := FileAccess.open(slot3_path, FileAccess.WRITE)
					if fbak != null:
						fbak.store_string(bak3)
						fbak.close()
				# 4) 选「老老实实睡觉」→ 3/4 清晨
				if rest_idx >= 0:
					var rbtn := dialogue._choices_box.get_child(rest_idx) as Button
					if rbtn != null:
						dialogue.auto_play = true
						rbtn.emit_signal("pressed")
				var nd_ok := await _wait_until(func() -> bool: return TimeSystem.date_str() == "2009-03-04" and _daily3d_active and _daily3d_phase == "home_morning" and current_stage == STAGE_HOME and not busy and player != null and not player.locked, 45.0)
				if not nd_ok or str(GameState.get_flag("daily_slot_2009-03-03_late", "")) != "rest":
					print("UI_TEST fail daily3d rest next ok=", nd_ok, " date=", TimeSystem.date_str(), " phase=", _daily3d_phase, " late=", GameState.get_flag("daily_slot_2009-03-03_late", ""))
					ok = false
	# 6) 考试日（非关键日 6/29）：家 → 路途 → 教室考试（单选项）→ 校园
	_prep_story_state("2009-06-29")
	_enter_day("2009-06-29")
	var ex0 := await _wait_until(func() -> bool: return _daily3d_active and _daily3d_phase == "home_morning" and current_stage == STAGE_HOME and not busy and player != null and not player.locked, 30.0)
	if not ex0:
		print("UI_TEST fail daily3d exam home morning")
		ok = false
	else:
		player.position = HomeStage.EXIT_POS
		await _wait(0.3)
		var ex1 := await _wait_until(func() -> bool: return str(GameState.get_flag("daily_slot_2009-06-29_class", "")) == "exam" and current_stage == STAGE_SCHOOL_ZONE and _daily_campus_active and not busy and player != null and not player.locked, 50.0)
		if not ex1:
			print("UI_TEST fail daily3d exam flow phase=", _daily3d_phase, " stage=", current_stage, " cls=", GameState.get_flag("daily_slot_2009-06-29_class", ""))
			ok = false
	# 7) 右上角「快进」：6/29 → 7/1（自动跳过 6/30 非关键日）
	_on_daily_skip_pressed()
	await _wait(0.3)
	if not confirm.is_open():
		print("UI_TEST fail daily3d skip confirm not open")
		ok = false
	else:
		confirm._on_answer(true)
		var sk_ok := await _wait_until(func() -> bool: return TimeSystem.date_str() == "2009-07-01" and current_stage == STAGE_STORY and story != null and story.active, 30.0)
		if not sk_ok:
			print("UI_TEST fail daily3d skip date=", TimeSystem.date_str(), " stage=", current_stage)
			ok = false
	dialogue.auto_play = false
	_auto_story = false
	var test_label := "daily3dflow" if _debug_ui_test == "daily3dflow" else "dailyflow"
	print("UI_TEST ", test_label, " ", "OK" if ok else "FAIL", " date=", TimeSystem.date_str())
	get_tree().quit()


## 调试自测（v1.5）：凌晨 2:47 选项 → 家内潜行（警觉/巡逻/镜子）→ 3/4；再测被父母发现 → 3/5
func _debug_night_stealth_test() -> void:
	var ok := true
	dialogue.auto_play = false
	_auto_story = true
	_prep_story_state("2009-03-03")
	TimeSystem.begin("2009-03-03", "late_night")
	_daily3d_active = true
	_daily3d_date = "2009-03-03"
	_daily3d_phase = "night_home"
	_daily3d_enter_night_home()
	var ch_ok := await _wait_until(func() -> bool: return dialogue.active, 30.0)
	if player == null or player.position.distance_to(HomeStage.BED_SIDE_POINT) > 0.35:
		print("UI_TEST fail nighttest spawn not bedroom pos=", (player.position if player != null else Vector3.ZERO))
		ok = false
	for _k in 8:
		if dialogue.is_choices_visible():
			break
		dialogue.advance()
		await _wait(0.06)
	if not ch_ok or not dialogue.is_choices_visible():
		print("UI_TEST fail nighttest choice not shown")
		ok = false
	else:
		var go_idx := -1
		for j in dialogue._cur_choices.size():
			var cj: Variant = dialogue._cur_choices[j]
			if cj is Dictionary and str((cj as Dictionary).get("id", "")) == "go":
				go_idx = j
		if go_idx < 0:
			print("UI_TEST fail nighttest go choice missing")
			ok = false
		else:
			var gbtn := dialogue._choices_box.get_child(go_idx) as Button
			dialogue.auto_play = true
			if gbtn != null:
				gbtn.emit_signal("pressed")
			var st_ok := await _wait_until(func() -> bool: return _stealth_active and stealth.active and _night_patrols.size() == 2 and not busy and player != null and not player.locked, 20.0)
			if not st_ok:
				print("UI_TEST fail nighttest stealth start active=", _stealth_active, " patrols=", _night_patrols.size(), " busy=", busy)
				ok = false
			else:
				if stealth.alert_max < 2 or stealth.alert_max > 5 or stealth_hud == null or not stealth_hud.visible:
					print("UI_TEST fail nighttest stealth hud/alert max=", stealth.alert_max)
					ok = false
				# 巡逻父母视野检测：把玩家放到第一个巡逻正前方 1.0m，等警觉 +1
				var p0 := _night_patrols[0] as StealthPatrol
				var fwd := Vector3(sin(p0.rotation.y), 0.0, cos(p0.rotation.y))
				player.position = p0.position + fwd * 1.0
				var det_ok := await _wait_until(func() -> bool: return stealth.alert_filled >= 1 or not _stealth_active, 8.0)
				if not det_ok or stealth.alert_filled < 1:
					print("UI_TEST fail nighttest patrol detect filled=", stealth.alert_filled, " active=", _stealth_active)
					ok = false
				if not _stealth_active:
					print("UI_TEST fail nighttest caught during single detection")
					ok = false
				# 摸到浴室镜 → 先进入镜中大厅（v1.7）→ 走到镜界阶梯进地牢（自动清房）→ 返回大厅 → 入口镜门离开 → 3/4 清晨
				var floor0 := GameState.mirror_floor
				var cur0 := GameState.currency
				if player != null:
					player.position = HomeStage.MIRROR_FRONT_POINT
				var saw_hall_first := [false]
				var saw_dungeon := [false]
				var saw_hall_after := [false]
				var hall_cond := func() -> bool:
					if current_stage == STAGE_HALL and _hall_daily_active and _daily3d_phase == "night_hall" and not busy and player != null and not player.locked:
						if saw_dungeon[0]:
							saw_hall_after[0] = true
						else:
							saw_hall_first[0] = true
					return saw_hall_first[0]
				var h_first_ok := await _wait_until(hall_cond, 40.0)
				if not h_first_ok:
					print("UI_TEST fail nighttest did not enter hall first stage=", current_stage, " phase=", _daily3d_phase, " hall_daily=", _hall_daily_active, " dungeons=", saw_dungeon[0])
					ok = false
				else:
					if _daily3d_phase != "night_hall" or not _hall_tower_armed or not _hall_exit_armed or _hall_daily_floor != floor0:
						print("UI_TEST fail nighttest hall arm/floor phase=", _daily3d_phase, " tower=", _hall_tower_armed, " exit=", _hall_exit_armed, " floor=", _hall_daily_floor, " want=", floor0)
						ok = false
					# 大厅队伍编成：改为夏栀 + 周航，验证地牢战斗读取所选队友（周航模型映射到 student_c）
					GameState.set_party(["xia_zhi", "zhou_hang"])
					if player != null:
						player.position = MirrorHallStage.TOWER_POS
					var saw_party := [false]
					var after_cond := func() -> bool:
						if current_stage == STAGE_DUNGEON and _dungeon_active:
							saw_dungeon[0] = true
							var dst := stage_obj as MirrorDungeonStage
							if dst != null and dst.combat != null:
								var tm_ids: Array = []
								for tm_v in dst.combat._teammates:
									if tm_v is TeammateAI:
										tm_ids.append((tm_v as TeammateAI).member_id)
								if tm_ids.size() == 2 and tm_ids.has("xia_zhi") and tm_ids.has("zhou_hang"):
									saw_party[0] = true
						if current_stage == STAGE_HALL and _hall_daily_active and _daily3d_phase == "night_hall" and saw_dungeon[0] and not busy and player != null and not player.locked:
							saw_hall_after[0] = true
						return saw_dungeon[0] and saw_hall_after[0]
					var h_after_ok := await _wait_until(after_cond, 180.0)
					if not h_after_ok:
						print("UI_TEST fail nighttest hall->dungeon->hall dungeon=", saw_dungeon[0], " hall_after=", saw_hall_after[0], " stage=", current_stage, " phase=", _daily3d_phase, " dungeon_ctx=", _dungeon_context)
						ok = false
					else:
						if not saw_hall_first[0] or not saw_dungeon[0] or not saw_hall_after[0]:
							print("UI_TEST fail nighttest order hall_first=", saw_hall_first[0], " dungeon=", saw_dungeon[0], " hall_after=", saw_hall_after[0])
							ok = false
						if not saw_party[0]:
							print("UI_TEST fail nighttest party selection not applied")
							ok = false
						if bool(GameState.get_flag("daily_mirror_2009-03-03", false)) != true or GameState.mirror_floor < floor0 or GameState.currency <= cur0:
							print("UI_TEST fail nighttest rewards mirror=", GameState.get_flag("daily_mirror_2009-03-03", false), " floor=", floor0, "->", GameState.mirror_floor, " cur=", cur0, "->", GameState.currency)
							ok = false
						if str(GameState.get_flag("daily_slot_2009-03-03_late", "")) != "go" or not _night_patrols.is_empty() or _stealth_active:
							print("UI_TEST fail nighttest cleanup late=", GameState.get_flag("daily_slot_2009-03-03_late", ""), " patrols=", _night_patrols.size(), " stealth=", _stealth_active)
							ok = false
						# 入口镜门确认框「取消」：关闭后不能立刻重新弹出；走远再回来才会重新触发
						if player != null:
							player.position = MirrorHallStage.EXIT_POS
						await _wait(0.35)
						if not confirm.is_open():
							print("UI_TEST fail nighttest hall exit trigger not open")
							ok = false
						else:
							confirm._on_answer(false)
							await _wait(0.5)
							if confirm.is_open() or busy or (player != null and player.locked):
								print("UI_TEST fail nighttest hall exit cancel confirm=", confirm.is_open(), " busy=", busy, " locked=", (player.locked if player != null else true))
								ok = false
							await _wait(0.4)
							if confirm.is_open():
								print("UI_TEST fail nighttest hall exit cancel reopened immediately")
								ok = false
							# 走远（>2m）再回到镜门 → 应重新触发确认
							if player != null:
								player.position = Vector3(0.0, 0.0, 1.5)
							await _wait(0.2)
							if player != null:
								player.position = MirrorHallStage.EXIT_POS
							await _wait(0.35)
							if not confirm.is_open():
								print("UI_TEST fail nighttest hall exit not rearmed after leaving")
								ok = false
							else:
								confirm._on_answer(true)
						var nd_ok := await _wait_until(func() -> bool: return TimeSystem.date_str() == "2009-03-04" and _daily3d_active and _daily3d_phase == "home_morning" and current_stage == STAGE_HOME and not busy and player != null and not player.locked, 45.0)
						if not nd_ok:
							print("UI_TEST fail nighttest hall exit next date=", TimeSystem.date_str(), " phase=", _daily3d_phase, " active=", _daily3d_active, " stage=", current_stage)
							ok = false
	# 第二段：被发现（警觉满格）→ 只能睡觉 → 3/5 清晨
	_prep_story_state("2009-03-04")
	TimeSystem.begin("2009-03-04", "late_night")
	_daily3d_active = true
	_daily3d_date = "2009-03-04"
	_daily3d_phase = "night_home"
	dialogue.auto_play = false
	_daily3d_enter_night_home()
	var ch2 := await _wait_until(func() -> bool: return dialogue.active, 30.0)
	for _k in 8:
		if dialogue.is_choices_visible():
			break
		dialogue.advance()
		await _wait(0.06)
	if not ch2 or not dialogue.is_choices_visible():
		print("UI_TEST fail nighttest caught choice not shown")
		ok = false
	else:
		var go_idx2 := -1
		for j in dialogue._cur_choices.size():
			var cj2: Variant = dialogue._cur_choices[j]
			if cj2 is Dictionary and str((cj2 as Dictionary).get("id", "")) == "go":
				go_idx2 = j
		if go_idx2 >= 0:
			var gbtn2 := dialogue._choices_box.get_child(go_idx2) as Button
			dialogue.auto_play = true
			if gbtn2 != null:
				gbtn2.emit_signal("pressed")
		var st2 := await _wait_until(func() -> bool: return _stealth_active and stealth.active and not busy, 20.0)
		if not st2:
			print("UI_TEST fail nighttest caught stealth start")
			ok = false
		else:
			stealth.add_alert(10)
			var cd_ok := await _wait_until(func() -> bool: return TimeSystem.date_str() == "2009-03-05" and _daily3d_active and _daily3d_phase == "home_morning" and current_stage == STAGE_HOME and not busy, 45.0)
			if not cd_ok or bool(GameState.get_flag("daily_mirror_2009-03-04", false)) or not _night_patrols.is_empty():
				print("UI_TEST fail nighttest caught next ok=", cd_ok, " date=", TimeSystem.date_str(), " mirror=", GameState.get_flag("daily_mirror_2009-03-04", false), " patrols=", _night_patrols.size())
				ok = false
	dialogue.auto_play = false
	_auto_story = false
	print("UI_TEST nighttest ", "OK" if ok else "FAIL")
	get_tree().quit()


## 调试自测：镜中大厅返回不直接回家/不锁塔 + 左阶梯第1层 / 右传送装置按最高到达层
func _debug_hall_return_test() -> void:
	var ok := true
	dialogue.auto_play = true
	_prep_story_state("2009-03-01")
	GameState.mirror_floor = 6
	_enter_hall_from_home()
	var h_ok := await _wait_until(func() -> bool: return current_stage == STAGE_HALL and not busy and player != null and not player.locked and _hall_tower_armed, 30.0)
	if not h_ok or _hall_teleport_floor() != 6:
		print("UI_TEST fail halltest enter hall_ok=", h_ok, " tower=", _hall_tower_armed, " tfloor=", _hall_teleport_floor())
		ok = false
	# 左侧阶梯：固定从第 1 层开始
	_on_hall_tower_enter()
	var d1 := await _wait_until(func() -> bool: return current_stage == STAGE_DUNGEON and _dungeon_active and not busy and player != null and not player.locked, 60.0)
	if not d1 or _dungeon_context != "hall" or _dungeon_floor != 1:
		print("UI_TEST fail halltest tower floor_ok=", d1, " ctx=", _dungeon_context, " floor=", _dungeon_floor)
		ok = false
	# 返回大厅：应落在安全位置、不立刻弹回家确认、塔和出口都可用
	_leave_dungeon_to_hall()
	var hb := await _wait_until(func() -> bool: return current_stage == STAGE_HALL and not busy and player != null and not player.locked and _hall_tower_armed and _hall_exit_armed, 40.0)
	if not hb:
		print("UI_TEST fail halltest return hall_ok=", hb, " stage=", current_stage, " tower=", _hall_tower_armed, " exit=", _hall_exit_armed)
		ok = false
	else:
		await _wait(0.5)
		if confirm.is_open() or player.position.distance_to(MirrorHallStage.EXIT_POS) < 1.3:
			print("UI_TEST fail halltest immediate exit confirm=", confirm.is_open(), " pos=", player.position)
			ok = false
		if _hall_teleport_floor() != 6:
			print("UI_TEST fail halltest teleport floor=", _hall_teleport_floor())
			ok = false
		# 右侧传送装置：弹出楼层选择（1 .. 已到达最高层 6），选第 4 层进入
		player.position = MirrorHallStage.TELEPORT_POS
		var p1 := await _wait_until(func() -> bool: return floor_select_panel.is_open(), 3.0)
		if not p1:
			print("UI_TEST fail halltest teleport panel not open")
			ok = false
		else:
			var fg1 := floor_select_panel.find_child("FloorGrid", true, false)
			if fg1 == null or fg1.get_child_count() != 6 or floor_select_panel.find_child("Btn_Floor_7", true, false) != null or floor_select_panel.find_child("Btn_Floor_6", true, false) == null:
				print("UI_TEST fail halltest teleport panel floors count=", (fg1.get_child_count() if fg1 != null else -1))
				ok = false
			var b4 := floor_select_panel.find_child("Btn_Floor_4", true, false) as Button
			if b4 == null:
				print("UI_TEST fail halltest teleport floor 4 button missing")
				ok = false
			else:
				b4.pressed.emit()
			var d6 := await _wait_until(func() -> bool: return current_stage == STAGE_DUNGEON and _dungeon_active and not busy and player != null and not player.locked, 60.0)
			if not d6 or _dungeon_floor != 4 or _dungeon_context != "hall" or floor_select_panel.is_open():
				print("UI_TEST fail halltest teleport floor_ok=", d6, " ctx=", _dungeon_context, " floor=", _dungeon_floor, " panel=", floor_select_panel.is_open())
				ok = false
			else:
				# 再次返回大厅 → 取消传送确认不立刻重弹 → 走远再回来 → 进日常大厅测试右传送
				_leave_dungeon_to_hall()
				var hb2 := await _wait_until(func() -> bool: return current_stage == STAGE_HALL and not busy and player != null and not player.locked and _hall_tower_armed and _hall_exit_armed, 40.0)
				if not hb2:
					print("UI_TEST fail halltest return after teleport")
					ok = false
				else:
					# 旧 v1.7–v1.9 存档 hall_state="exit" 兼容：读档后塔与入口镜门都可用，不锁塔
					_enter_hall_quiet(false, "exit")
					var legacy_ok := await _wait_until(func() -> bool: return current_stage == STAGE_HALL and not busy and player != null and not player.locked and _hall_tower_armed and _hall_exit_armed, 20.0)
					if not legacy_ok or player.position.distance_to(MirrorHallStage.EXIT_POS) < 1.3:
						print("UI_TEST fail halltest legacy exit state tower=", _hall_tower_armed, " exit=", _hall_exit_armed, " pos=", (player.position if player != null else Vector3.ZERO))
						ok = false
					player.position = MirrorHallStage.TELEPORT_POS
					var p2 := await _wait_until(func() -> bool: return floor_select_panel.is_open(), 3.0)
					if not p2:
						print("UI_TEST fail halltest teleport panel 2 not open")
						ok = false
					else:
						var cb := floor_select_panel.find_child("Btn_FloorCancel", true, false) as Button
						if cb == null:
							print("UI_TEST fail halltest teleport cancel button missing")
							ok = false
						else:
							cb.pressed.emit()
						await _wait(0.5)
						if floor_select_panel.is_open() or busy or player.locked:
							print("UI_TEST fail halltest teleport cancel state panel=", floor_select_panel.is_open(), " busy=", busy, " locked=", player.locked)
							ok = false
						await _wait(0.3)
						if floor_select_panel.is_open():
							print("UI_TEST fail halltest teleport panel reopened")
							ok = false
						# 走远 >2m 再回来应重新触发楼层选择
						player.position = Vector3(0.0, 0.0, 1.5)
						await _wait(0.25)
						player.position = MirrorHallStage.TELEPORT_POS
						var p2b := await _wait_until(func() -> bool: return floor_select_panel.is_open(), 3.0)
						if not p2b:
							print("UI_TEST fail halltest teleport not rearmed after leaving")
							ok = false
						else:
							var cb2 := floor_select_panel.find_child("Btn_FloorCancel", true, false) as Button
							if cb2 != null:
								cb2.pressed.emit()
							await _wait(0.4)
				# 日常大厅旧档迁移：旧 hall_daily_floor=5（mirror_floor+1）→ 以 mirror_floor=4 为准，右传送按最高到达层 4 层
				_daily3d_active = true
				_daily3d_date = "2009-03-03"
				_daily3d_phase = "night_hall"
				GameState.mirror_floor = 4
				_hall_daily_floor = 5
				_resume_daily3d("2009-03-03", "night_hall")
				var dh := await _wait_until(func() -> bool: return current_stage == STAGE_HALL and _hall_daily_active and _daily3d_phase == "night_hall" and _hall_daily_floor == 4 and not busy and player != null and not player.locked and _hall_tower_armed, 30.0)
				if not dh or _hall_teleport_floor() != 4:
					print("UI_TEST fail halltest daily hall ok=", dh, " floor=", _hall_daily_floor, " tfloor=", _hall_teleport_floor())
					ok = false
				else:
					player.position = MirrorHallStage.TELEPORT_POS
					var p3 := await _wait_until(func() -> bool: return floor_select_panel.is_open(), 3.0)
					if not p3:
						print("UI_TEST fail halltest daily teleport panel not open")
						ok = false
					else:
						var fg3 := floor_select_panel.find_child("FloorGrid", true, false)
						if fg3 == null or fg3.get_child_count() != 4 or floor_select_panel.find_child("Btn_Floor_5", true, false) != null:
							print("UI_TEST fail halltest daily teleport panel floors count=", (fg3.get_child_count() if fg3 != null else -1))
							ok = false
						var b2 := floor_select_panel.find_child("Btn_Floor_2", true, false) as Button
						if b2 == null:
							print("UI_TEST fail halltest daily teleport floor 2 button missing")
							ok = false
						else:
							b2.pressed.emit()
						var d4 := await _wait_until(func() -> bool: return current_stage == STAGE_DUNGEON and _dungeon_active and not busy and player != null and not player.locked, 60.0)
						if not d4 or _dungeon_floor != 2 or _dungeon_context != "daily":
							print("UI_TEST fail halltest daily teleport floor_ok=", d4, " ctx=", _dungeon_context, " floor=", _dungeon_floor)
							ok = false
	dialogue.auto_play = false
	print("UI_TEST halltest ", "OK" if ok else "FAIL")
	get_tree().quit()


## 调试自测（v1.5）：学校 1 楼分区游走 NPC（每区 1-2 个 / 碰撞 / 走动 / 可对话）+ 社团教室可出门与镜子提示
func _debug_school_roamers_test() -> void:
	var ok := true
	dialogue.auto_play = true
	_auto_story = true
	_prep_story_state("2009-03-03")
	TimeSystem.begin("2009-03-03", "after_school")
	_daily_campus_active = false
	var zones := ["southmost", "south", "mid", "office", "north", "east_upper", "east_lower", "clubs", "garden"]
	for zone in zones:
		_debug_enter_school_zone(zone, "center")
		await _wait(0.2)
		var zst := stage_obj as SchoolZoneStage
		if zst == null or zst.zone != zone:
			print("UI_TEST fail schooltest zone load ", zone)
			ok = false
			continue
		var n := zst.npcs.size()
		if n < 1 or n > 2 or zst.wanderers.size() != n:
			print("UI_TEST fail schooltest zone=", zone, " npcs=", n, " wanderers=", zst.wanderers.size())
			ok = false
			continue
		if player == null or player.dynamic_blockers.size() < zst.wanderers.size():
			print("UI_TEST fail schooltest collision zone=", zone, " blockers=", (player.dynamic_blockers.size() if player != null else -1))
			ok = false
		var ids: Array = []
		for npc in zst.npcs:
			ids.append(str(npc.id))
			if not NpcDialogueDB.has_npc(str(npc.id)):
				print("UI_TEST fail schooltest npc dialogue missing zone=", zone, " id=", npc.id)
				ok = false
		if zone == "office":
			for id_v in ids:
				if not str(id_v).begins_with("npc_teacher_"):
					print("UI_TEST fail schooltest office non-teacher ", id_v)
					ok = false
		else:
			var has_student := false
			for id_v in ids:
				if str(id_v).begins_with("npc_school_"):
					has_student = true
			if not has_student:
				print("UI_TEST fail schooltest zone no student ", zone)
				ok = false
	# 走动 + 对话（southmost 第一个游走 NPC）
	_debug_enter_school_zone("southmost", "center")
	await _wait(0.25)
	var zs := stage_obj as SchoolZoneStage
	if zs == null or zs.npcs.is_empty():
		print("UI_TEST fail schooltest southmost empty")
		ok = false
	else:
		var npc0: Dictionary = zs.npcs[0]
		var wid := str(npc0.id)
		var w := npc0.get("wanderer") as WandererNpc
		if w == null:
			print("UI_TEST fail schooltest wanderer missing")
			ok = false
		else:
			var pos0 := w.position
			await _wait(3.0)
			if w.position.distance_to(pos0) < 0.08:
				print("UI_TEST fail schooltest roamer did not move id=", wid, " pos=", w.position)
				ok = false
		# 靠近后搭话（自动推进对白）→ 日期台词池 + 每日首次搭话情商 +1
		if player != null:
			player.position = Vector3(w.position.x + 0.9, 0.0, w.position.z + 0.9)
		await _wait(0.25)
		var eq0 := GameState.stat("eq")
		_talk_to(npc0)
		await _wait_until(func() -> bool: return not busy and not dialogue.active, 25.0)
		if not GameState.talked(wid) or not bool(GameState.get_flag("npc_talk_%s_2009-03-03" % wid, false)) or GameState.stat("eq") != eq0 + 1:
			print("UI_TEST fail schooltest talk id=", wid, " talked=", GameState.talked(wid), " eq=", eq0, "->", GameState.stat("eq"))
			ok = false
		var res := NpcDialogueDB.resolve(wid, "2009-03-03")
		if (res.get("lines", []) as Array).is_empty() or not str(res.get("entry", "")).begins_with("pool_"):
			print("UI_TEST fail schooltest pool resolve id=", wid, " entry=", res.get("entry", ""))
			ok = false
	# 社团教室（探索模式）：镜子只提示不吸入；走到南门能回社团部门走廊
	_prep_story_state("2009-03-03")
	TimeSystem.begin("2009-03-03", "after_school")
	busy = false
	_enter_clubroom_explore()
	var cb_ok := await _wait_until(func() -> bool: return current_stage == STAGE_CLUBROOM and _club_explore and not busy and player != null and not player.locked, 25.0)
	var cst := stage_obj as ClubroomStage
	if not cb_ok or cst == null:
		print("UI_TEST fail schooltest clubroom enter stage=", current_stage)
		ok = false
	else:
		if cst.walk_bounds.position.y + cst.walk_bounds.size.y < 2.45:
			print("UI_TEST fail schooltest clubroom bounds maxz=", cst.walk_bounds.position.y + cst.walk_bounds.size.y)
			ok = false
		player.position = Vector3(0.0, 0.0, -0.7)   # 镜子前（dist < TOUCH_DIST）
		await _wait(0.4)
		var hint_ok := await _wait_until(func() -> bool: return _club_mirror_told and not dialogue.active and not busy, 12.0)
		if not hint_ok or current_stage != STAGE_CLUBROOM:
			print("UI_TEST fail schooltest clubroom mirror hint told=", _club_mirror_told, " stage=", current_stage, " busy=", busy)
			ok = false
		# 走到南门离开 → 社团部门走廊
		if player != null:
			player.position = Vector3(0.0, 0.0, 2.2)
		var out_ok := await _wait_until(func() -> bool: return current_stage == STAGE_SCHOOL_ZONE and stage_obj is SchoolZoneStage and (stage_obj as SchoolZoneStage).zone == "clubs" and not busy and player != null and not player.locked, 25.0)
		if not out_ok:
			print("UI_TEST fail schooltest clubroom exit stage=", current_stage, " busy=", busy)
			ok = false
	# v1.8：中间花园小猫存档点（靠近提示 → 交互先「喵～」→ 弹出存档菜单）
	_debug_enter_school_zone("garden", "center")
	await _wait(0.3)
	var gz := stage_obj as SchoolZoneStage
	if gz == null or gz.zone != "garden" or gz.get_node_or_null("CatSavePoint") == null:
		print("UI_TEST fail schooltest garden cat missing zone=", (gz.zone if gz != null else "?"))
		ok = false
	else:
		if player != null:
			player.position = Vector3(SchoolZoneStage.CAT_SAVE_POS.x - 0.5, 0.0, SchoolZoneStage.CAT_SAVE_POS.z)
		await _wait(0.25)
		if _near_action_key() != "save_cat":
			print("UI_TEST fail schooltest garden cat near key=", _near_action_key())
			ok = false
		_on_cat_save_interact()
		await _wait(0.2)
		var meow := gz.get_node_or_null("CatSavePoint/MeowBubble") as Label3D
		if meow == null or not meow.visible:
			print("UI_TEST fail schooltest cat meow not shown")
			ok = false
		await _wait(0.55)
		if not save_panel.is_open():
			print("UI_TEST fail schooltest cat save panel not open after meow")
			ok = false
		else:
			save_panel.close()
			await _wait(0.2)
	dialogue.auto_play = false
	_auto_story = false
	print("UI_TEST schooltest ", "OK" if ok else "FAIL")
	get_tree().quit()


## 调试自测（v1.4）：周末 3D 日常 + 城镇（--ui-test=town3dflow）
func _debug_town3d_flow_test() -> void:
	var ok := true
	dialogue.auto_play = true
	_auto_story = true
	_prep_story_state("2009-03-15")
	_enter_day("2009-03-15")
	var w0 := await _wait_until(func() -> bool: return _daily3d_active and _daily3d_phase == "weekend_morning" and current_stage == STAGE_HOME and not busy and player != null and not player.locked, 30.0)
	if not w0:
		print("UI_TEST fail town3d weekend morning phase=", _daily3d_phase, " stage=", current_stage)
		ok = false
	else:
		player.position = HomeStage.LIVING_POINT
		await _wait(0.2)
		var w1 := await _wait_until(func() -> bool: return _daily3d_active and _daily3d_phase == "weekend_afternoon" and current_stage == STAGE_HOME and not busy and player != null and not player.locked, 30.0)
		if not w1:
			print("UI_TEST fail town3d weekend afternoon phase=", _daily3d_phase)
			ok = false
		else:
			# 自由活动：手动选「去临江街上逛逛」
			dialogue.auto_play = false
			player.position = HomeStage.LIVING_POINT
			await _wait(0.3)
			var ch_ok := await _wait_until(func() -> bool: return dialogue.is_choices_visible(), 10.0)
			var town_idx := -1
			if ch_ok:
				for j in dialogue._cur_choices.size():
					var c: Variant = dialogue._cur_choices[j]
					if c is Dictionary and str((c as Dictionary).get("id", "")) == "town":
						town_idx = j
			if not ch_ok or town_idx < 0:
				print("UI_TEST fail town3d town choice ch_ok=", ch_ok, " idx=", town_idx)
				ok = false
			else:
				var btn := dialogue._choices_box.get_child(town_idx) as Button
				if btn != null:
					btn.emit_signal("pressed")
				await _wait(0.5)
				if town_map == null or not town_map.is_open() or _daily3d_phase != "weekend_town":
					print("UI_TEST fail town3d map open=", (town_map.is_open() if town_map != null else false), " phase=", _daily3d_phase)
					ok = false
				else:
					_on_town_enter_location("market")
					var t_ok := await _wait_until(func() -> bool: return current_stage == STAGE_TOWN_LIFE and _town_loc == "supermarket" and not busy and player != null and not player.locked, 30.0)
					var tl := stage_obj as TownLifeStage
					if not t_ok or tl == null or tl.npcs.size() != 3:
						print("UI_TEST fail town3d enter stage=", current_stage, " loc=", _town_loc)
						ok = false
					else:
						dialogue.auto_play = true
						_talk_to(tl.npcs[0])
						await _wait_until(func() -> bool: return not busy and not dialogue.active, 30.0)
						if not bool(GameState.get_flag("npc_talk_npc_wang_jie_2009-03-15", false)):
							print("UI_TEST fail town3d npc talk flag")
							ok = false
						GameState.add_currency(50)
						var cur0 := GameState.currency
						var coffee0 := GameState.item_count("coffee")
						_do_town_action("buy_coffee")
						await _wait_until(func() -> bool: return not busy and not dialogue.active, 20.0)
						if GameState.item_count("coffee") != coffee0 + 1 or GameState.currency != cur0 - 20:
							print("UI_TEST fail town3d buy coffee")
							ok = false
						player.position = Vector3(0.0, 0.0, 3.7)
						var back_map := await _wait_until(func() -> bool: return current_stage == STAGE_DAILY and town_map != null and town_map.is_open(), 25.0)
						if not back_map:
							print("UI_TEST fail town3d exit reopen map stage=", current_stage)
							ok = false
						else:
							_on_town_return_home()
							await _wait(0.4)
							if confirm.is_open():
								confirm._on_answer(true)
							var ev_ok := await _wait_until(func() -> bool: return _daily3d_active and _daily3d_phase == "weekend_evening" and current_stage == STAGE_HOME, 30.0)
							if not ev_ok or str(GameState.get_flag("daily_slot_2009-03-15_after_school", "")) != "town":
								print("UI_TEST fail town3d return home ev=", ev_ok, " phase=", _daily3d_phase, " flag=", GameState.get_flag("daily_slot_2009-03-15_after_school", ""))
								ok = false
							var nh_ok := await _wait_until(func() -> bool: return _daily3d_active and _daily3d_phase == "night_home" and current_stage == STAGE_HOME and not busy and player != null and not player.locked, 45.0)
							if not nh_ok or str(GameState.get_flag("daily_slot_2009-03-15_night_activity", "")) == "":
								print("UI_TEST fail town3d weekend night ok=", nh_ok, " phase=", _daily3d_phase)
								ok = false
	# 非周日：上学日放学后没有 town 选项、有校园探索
	_prep_story_state("2009-03-10")
	_enter_day("2009-03-10")
	await _wait(0.4)
	var has_town := false
	var has_campus := false
	for ch2 in _daily3d_choices("after_school"):
		if ch2 is Dictionary:
			if bool((ch2 as Dictionary).get("town", false)):
				has_town = true
			if str((ch2 as Dictionary).get("explore", "")) == "campus":
				has_campus = true
	if has_town or not has_campus:
		print("UI_TEST fail town3d weekday has_town=", has_town, " campus=", has_campus)
		ok = false
	dialogue.auto_play = false
	_auto_story = false
	print("UI_TEST townflow ", "OK" if ok else "FAIL")
	get_tree().quit()


## 调试自测（v1.4）：存档/读档关键状态（--ui-test=saveflow）
## 覆盖：第一天家（客厅待触发 / 玄关待出门）、镜中大厅（塔入口 / 博士）、3/1 夜晚家（装装置 / 等睡觉）、覆盖确认、标题读取、TimeSystem 重置
## v2.4 纯逻辑自测：周任务 / 日期事件 / 伙伴支线 / 夜晚词条 / 结局记录（不进 3D 场景）
func _debug_quest_test() -> void:
	var ok := true
	# ① 周任务确定性：同周同题、跨周换题
	var q1: Dictionary = WeeklyQuests.roll_for_week("2009-03-02")
	var q2: Dictionary = WeeklyQuests.roll_for_week("2009-03-08")
	var q3: Dictionary = WeeklyQuests.roll_for_week("2009-03-09")
	if str(q1.get("id", "")) == "" or str(q1.get("id", "")) != str(q2.get("id", "")) or str(q1.get("id", "")) == str(q3.get("id", "")):
		print("UI_TEST fail questtest roll ", str(q1.get("id", "?")), str(q2.get("id", "?")), str(q3.get("id", "?")))
		ok = false
	# ② 计数 / 去重 / 领取 / 防重复领取（按本周任务类型驱动；notify 内部按 TimeSystem 当前日期 roll，先对准 3/2）
	TimeSystem.set_date("2009-03-02")
	var week_q: Dictionary = WeeklyQuests.roll_for_week("2009-03-02")
	var wtype := str(week_q.get("type", ""))
	var need := maxi(1, int(week_q.get("count", 1)))
	if wtype == "talk":
		WeeklyQuests.notify("talk", "xia_zhi")
		WeeklyQuests.notify("talk", "xia_zhi")   # 同周同 id 只计一次
		WeeklyQuests.notify("talk", "gu_qinglan")
		WeeklyQuests.notify("talk", "zhou_hang")
	else:
		for i in need:
			WeeklyQuests.notify(wtype, str(week_q.get("kind", "")))
	if not WeeklyQuests.can_claim():
		print("UI_TEST fail questtest can_claim type=", wtype)
		ok = false
	var cur := GameState.currency
	var claimed: Dictionary = WeeklyQuests.claim()
	if not bool(claimed.get("ok", false)):
		print("UI_TEST fail questtest claim")
		ok = false
	var rw: Dictionary = claimed.get("reward", {}) if claimed.get("reward") is Dictionary else {}
	if int(rw.get("coins", 0)) > 0 and GameState.currency - cur <= 0:
		print("UI_TEST fail questtest reward currency")
		ok = false
	var again: Dictionary = WeeklyQuests.claim()
	if bool(again.get("ok", false)):
		print("UI_TEST fail questtest double claim")
		ok = false
	var prog: Dictionary = WeeklyQuests.progress()
	if not bool(prog.get("claimed", false)):
		print("UI_TEST fail questtest claimed flag")
		ok = false
	# ②b v2.5：跨周自动补发上周已完成未领取的委托奖励（幂等，不重复发）
	var auto_flags_bak: Dictionary = GameState.flags.duplicate(true)
	var auto_items_bak: Dictionary = GameState.items.duplicate(true)
	var auto_cur_bak := GameState.currency
	var auto_date_bak := TimeSystem.date_str()
	TimeSystem.set_date("2009-03-16")
	var prev_w := WeeklyQuests.week_no("2009-03-16") - 1
	var prev_q: Dictionary = WeeklyQuests.roll_for_week("2009-03-09")
	var prev_qid := str(prev_q.get("id", ""))
	var prev_need := maxi(1, int(prev_q.get("count", 1)))
	if prev_w != WeeklyQuests.week_no("2009-03-09") or prev_qid == "":
		print("UI_TEST fail questtest settle prev week=", prev_w, " q=", prev_qid)
		ok = false
	GameState.flags.erase("wq_%d_claimed" % prev_w)
	GameState.set_flag("wq_%d_%s" % [prev_w, prev_qid], prev_need)
	var auto_cur0 := GameState.currency
	var auto_res: Dictionary = WeeklyQuests.settle_previous_week()
	var want_coins := 0
	if prev_q.get("reward") is Dictionary:
		want_coins = int((prev_q.get("reward") as Dictionary).get("coins", 0))
	if not bool(auto_res.get("ok", false)) or int(auto_res.get("week", -1)) != prev_w:
		print("UI_TEST fail questtest settle prev ok=", auto_res)
		ok = false
	if not bool(GameState.get_flag("wq_%d_claimed" % prev_w, false)):
		print("UI_TEST fail questtest settle claimed flag")
		ok = false
	if GameState.currency - auto_cur0 != want_coins:
		print("UI_TEST fail questtest settle coins delta=", GameState.currency - auto_cur0, " want=", want_coins)
		ok = false
	var auto_cur1 := GameState.currency
	var auto_res2: Dictionary = WeeklyQuests.settle_previous_week()
	if bool(auto_res2.get("ok", false)) or GameState.currency != auto_cur1:
		print("UI_TEST fail questtest settle double ok=", auto_res2.get("ok", false), " cur=", GameState.currency, " before=", auto_cur1)
		ok = false
	GameState.flags = auto_flags_bak
	GameState.items = auto_items_bak
	GameState.currency = auto_cur_bak
	GameState.currency_changed.emit()
	TimeSystem.set_date(auto_date_bak)
	# ③ 日期事件解析（含 cond 与 family_night 识别）
	GameState.set_flag("lu_zhao_joined", true)
	var pend: Array = DateEvents.pending("2009-04-16", "hall")
	if pend.is_empty() or str((pend[0] as Dictionary).get("scene", "")) != "fr_luzhao_pocket":
		print("UI_TEST fail questtest pending 4/16 hall size=", pend.size())
		ok = false
	var fams: Array = DateEvents.pending("2009-06-13", "night_home")
	if fams.is_empty() or not bool((fams[0] as Dictionary).get("family_night", false)):
		print("UI_TEST fail questtest family night 6/13 size=", fams.size())
		ok = false
	if not fams.is_empty():
		var fam0: Dictionary = fams[0]
		if str(fam0.get("morning_scene", "")) != "fr_family_1_morning" or str(fam0.get("stay_scene", "")) != "fr_family_1_stay" or str(fam0.get("go_scene", "")) != "fr_family_1_go":
			print("UI_TEST fail questtest family night scenes=", fam0.get("morning_scene", ""), "/", fam0.get("stay_scene", ""), "/", fam0.get("go_scene", ""))
			ok = false
		var subs0: Variant = fam0.get("sub_scenes", {})
		if not (subs0 is Dictionary) or str((subs0 as Dictionary).get("gu_qinglan", "")) != "fr_sub_gu" or str((subs0 as Dictionary).get("xia_zhi", "")) != "fr_sub_xia":
			print("UI_TEST fail questtest family night sub_scenes=", subs0)
			ok = false
	# ③b 套圈奖品 key 映射（plush_bear → bear；i18n 存在）
	if RingTossGame.prize_key("plush_bear") != "bear" or RingTossGame.prize_key("coffee") != "coffee" or RingTossGame.prize_key("coins") != "coins":
		print("UI_TEST fail questtest ring prize_key")
		ok = false
	var ring_txt := Loc.t("minigame.ringtoss.prize_" + RingTossGame.prize_key("plush_bear"))
	if ring_txt == "" or ring_txt.begins_with("⟦"):
		print("UI_TEST fail questtest ring prize i18n=", ring_txt)
		ok = false
	# ⑨ DialogueUI.prepare_lines：带回复的选项插入回复行后，普通行 key / 第二选项行 __line_index 仍是原始下标
	var raw_lines: Array = [
		{"speaker": "narration", "text": "q", "choice": [{"text": "c", "reply": "r"}]},
		{"speaker": "narration", "text": "line1"},
		{"speaker": "narration", "text": "line2"},
		{"speaker": "narration", "text": "second_q", "choice": [{"text": "c2", "reply": "r2"}]},
	]
	var marked := DialogueUI.prepare_lines(raw_lines, "test_scene")
	marked.insert(1, {"speaker": "narration", "text": "r", "key": "dlg.test_scene.000.r0"})
	if str((marked[2] as Dictionary).get("key", "")) != "dlg.test_scene.001" or str((marked[3] as Dictionary).get("key", "")) != "dlg.test_scene.002":
		print("UI_TEST fail questtest prepare_lines keys ", marked)
		ok = false
	if raw_lines[1].has("key") or raw_lines[0].has("__line_index"):
		print("UI_TEST fail questtest prepare_lines mutated source")
		ok = false
	var second_choice_idx := int((marked[4] as Dictionary).get("__line_index", -1))
	if second_choice_idx != 3:
		print("UI_TEST fail questtest prepare_lines second choice index=", second_choice_idx)
		ok = false
	var second_choice_key := "dlg.test_scene.%03d.c0" % second_choice_idx
	if second_choice_key != "dlg.test_scene.003.c0" or DialogueDB.reply_key("test_scene", second_choice_idx, 0) != "dlg.test_scene.003.r0":
		print("UI_TEST fail questtest prepare_lines second choice key=", second_choice_key, " reply=", DialogueDB.reply_key("test_scene", second_choice_idx, 0))
		ok = false
	# ②⑤⑥ 家庭事件夜：选「留下」→ 记录次日清晨场景；代打当晚不加好感，次日谢幕场景只 +2
	var fam_flags_bak: Dictionary = GameState.flags.duplicate(true)
	var fam_aff_bak: Dictionary = GameState.affection.duplicate(true)
	var fam_stats_bak: Dictionary = GameState.stats.duplicate(true)
	var fp_date := TimeSystem.date_str()
	var fp_slot := TimeSystem.slot
	var fp_active := _daily3d_active
	var fp_d3date := _daily3d_date
	var fp_phase := _daily3d_phase
	var fp_mode := _daily3d_night_mode
	var fp_armed := _daily3d_home_armed
	var fp_busy := busy
	var fp_auto := dialogue.auto_play
	if not fams.is_empty():
		var fam_ev: Dictionary = fams[0]
		TimeSystem.set_date("2009-06-13")
		_daily3d_active = true
		_daily3d_date = "2009-06-13"
		_daily3d_phase = "night_home"
		_daily3d_home_armed = false
		dialogue.auto_play = true
		GameState.flags.erase("ev_ev_20090613_family_fever")
		GameState.flags.erase("fam_morning_pending")
		GameState.flags.erase("sub_scene_pending")
		GameState.flags.erase("daily_slot_2009-06-13_late")
		GameState.set_flag("debug_auto_choice", "rest")
		var guard_fam := func(sid: String) -> void:
			if sid == "fr_family_1_stay":
				_daily3d_active = false
		dialogue.finished.connect(guard_fam)
		await _daily3d_night_choice()
		if dialogue.finished.is_connected(guard_fam):
			dialogue.finished.disconnect(guard_fam)
		if str(GameState.get_flag("fam_morning_pending", "")) != "fr_family_1_morning":
			print("UI_TEST fail questtest family pending=", GameState.get_flag("fam_morning_pending", ""))
			ok = false
		# 代打：当晚不加好感（+2 只在次日谢幕场景末行结算）
		_daily3d_active = true
		_daily3d_date = "2009-06-13"
		_daily3d_phase = "night_home"
		_daily3d_night_mode = "choosing"
		GameState.flags.erase("sub_scene_pending")
		GameState.flags.erase("fam_morning_pending")
		GameState.flags.erase("fr_fam1_stayed")
		var gu0 := int(GameState.aff_value("gu_qinglan"))
		dialogue.finished.connect(guard_fam)
		await _daily3d_night_substitute(fam_ev, "gu_qinglan")
		if dialogue.finished.is_connected(guard_fam):
			dialogue.finished.disconnect(guard_fam)
		if int(GameState.aff_value("gu_qinglan")) != gu0:
			print("UI_TEST fail questtest substitute added affection early delta=", int(GameState.aff_value("gu_qinglan")) - gu0)
			ok = false
		if str(GameState.get_flag("sub_scene_pending", "")) != "fr_sub_gu":
			print("UI_TEST fail questtest substitute pending=", GameState.get_flag("sub_scene_pending", ""))
			ok = false
		# 次日清晨：播完即清，谢幕场景末行只 +2（总 +2 不是 +4）
		_daily3d_active = true
		_daily3d_date = "2009-06-14"
		_daily3d_phase = "home_morning"
		GameState.set_flag("fam_morning_pending", "fr_family_1_morning")
		await _daily3d_play_pending_mornings()
		if str(GameState.get_flag("fam_morning_pending", "")) != "" or str(GameState.get_flag("sub_scene_pending", "")) != "":
			print("UI_TEST fail questtest pending not cleared fam=", GameState.get_flag("fam_morning_pending", ""), " sub=", GameState.get_flag("sub_scene_pending", ""))
			ok = false
		if int(GameState.aff_value("gu_qinglan")) != gu0 + 2:
			print("UI_TEST fail questtest substitute total affection delta=", int(GameState.aff_value("gu_qinglan")) - gu0)
			ok = false
	GameState.flags = fam_flags_bak
	GameState.affection = fam_aff_bak
	GameState.stats = fam_stats_bak
	_daily3d_active = fp_active
	_daily3d_date = fp_d3date
	_daily3d_phase = fp_phase
	_daily3d_night_mode = fp_mode
	_daily3d_home_armed = fp_armed
	dialogue.auto_play = fp_auto
	TimeSystem.set_date(fp_date)
	TimeSystem.set_slot(fp_slot)
	busy = fp_busy
	if not fp_busy:
		_unlock_player()
	# ④ 伙伴支线解析（好感/窗口/链首）
	var fev: Dictionary = DateEvents.friend_scene("xia_zhi", "2009-03-20", 25)
	if str(fev.get("scene", "")) != "fr_xiazhi_1":
		print("UI_TEST fail questtest friend xia_zhi got=", str(fev.get("scene", "?")))
		ok = false
	# ⑤ 夜晚词条确定性与指定日期（DUN 校准：2009-03-14=echo）
	var m1 := NightModifier.roll_for_date("2009-03-14")
	var m2 := NightModifier.roll_for_date("2009-03-14")
	if m1 != m2 or not ["normal", "surge", "quiet", "echo"].has(m1):
		print("UI_TEST fail questtest night mod ", m1, m2)
		ok = false
	if m1 != "echo":
		print("UI_TEST fail questtest echo date 03-14 got=", m1)
		ok = false
	# ⑥ 结局记录：备份 → 写 → 读 → 还原（不污染真实记录）
	var backup: Dictionary = {}
	if SaveSystem.has_method("read_ending_record"):
		backup = SaveSystem.read_ending_record()
	SaveSystem.record_ending("ending3")
	var rec: Dictionary = SaveSystem.read_ending_record()
	if not (rec.get("endings", []) as Array).has("ending3") or int(rec.get("count", 0)) < 1:
		print("UI_TEST fail questtest ending record")
		ok = false
	if SaveSystem.has_method("write_ending_record"):
		SaveSystem.write_ending_record(backup)
	# ⑦ 周末夜晚流程补接沈砚短信（v2.4）：暑假非上学日 7/25 走 _daily3d_weekend_night_choice → fe_sy_1_done
	var p_date := TimeSystem.date_str()
	var p_slot := TimeSystem.slot
	var p_active := _daily3d_active
	var p_d3date := _daily3d_date
	var p_phase := _daily3d_phase
	var p_armed := _daily3d_home_armed
	var p_busy := busy
	var p_auto := dialogue.auto_play
	var p_aff := int(GameState.aff_value("shen_yan"))
	var p_obj := GameState.objective
	var p_stats: Dictionary = GameState.stats.duplicate(true)
	var had_sy := GameState.flags.has("fe_sy_1_done")
	var old_sy: Variant = GameState.flags.get("fe_sy_1_done")
	var slot_key := "daily_slot_2009-07-25_night_activity"
	var had_slot := GameState.flags.has(slot_key)
	var old_slot: Variant = GameState.flags.get(slot_key)
	TimeSystem.set_date("2009-07-25")
	_daily3d_active = true
	_daily3d_date = "2009-07-25"
	_daily3d_phase = "weekend_night"
	_daily3d_home_armed = false
	dialogue.auto_play = true
	GameState.flags.erase("fe_sy_1_done")
	GameState.set_affection("shen_yan", 5)
	var guard_cb := func(sid: String) -> void:
		if sid == "fr_shenyan_1" or sid == "__daily_night_choice":
			_daily3d_active = false
	dialogue.finished.connect(guard_cb)
	await _daily3d_weekend_night_choice()
	if dialogue.finished.is_connected(guard_cb):
		dialogue.finished.disconnect(guard_cb)
	if not bool(GameState.get_flag("fe_sy_1_done", false)):
		print("UI_TEST fail questtest weekend shen_yan fe_sy_1_done not set")
		ok = false
	if had_sy:
		GameState.flags["fe_sy_1_done"] = old_sy
	else:
		GameState.flags.erase("fe_sy_1_done")
	if had_slot:
		GameState.flags[slot_key] = old_slot
	else:
		GameState.flags.erase(slot_key)
	GameState.flags.erase("daily3d_night_pick")
	GameState.set_affection("shen_yan", p_aff)
	GameState.stats = p_stats
	GameState.set_objective(p_obj)
	_daily3d_active = p_active
	_daily3d_date = p_d3date
	_daily3d_phase = p_phase
	_daily3d_home_armed = p_armed
	_daily3d_night_mode = ""
	dialogue.auto_play = p_auto
	TimeSystem.set_date(p_date)
	TimeSystem.set_slot(p_slot)
	busy = p_busy
	if not p_busy:
		_unlock_player()
	print("UI_TEST questtest ", "OK" if ok else "FAIL")


func _debug_save_flow_test() -> void:
	var ok := true
	dialogue.auto_play = true
	_auto_story = true
	var slot2_bak := {}
	for sp in SaveSystem.slot_read_paths(2):
		var spath := str(sp)
		if FileAccess.file_exists(spath):
			slot2_bak[spath] = FileAccess.get_file_as_string(spath)
	SaveSystem.delete_slot(2)
	# A. 第一天家：起床后（客厅对话待触发）
	show_title()
	await _wait(0.4)
	_on_chapter_selected(1)
	var d1_ok := await _wait_until(func() -> bool: return current_stage == STAGE_HOME and not busy and player != null and not player.locked and bool(GameState.get_flag("home_morning_done", false)), 45.0)
	if not d1_ok or not _home_living_armed:
		print("UI_TEST fail saveflow day1 wake ok=", d1_ok, " living=", _home_living_armed, " stage=", current_stage)
		ok = false
	else:
		_on_save_requested(2)
		await _wait(0.3)
		var sum2 := SaveSystem.slot_summary(2)
		if bool(sum2.get("empty", true)) or str(sum2.get("date", "")) == "":
			print("UI_TEST fail saveflow day1 summary=", sum2)
			ok = false
		save_panel.close()
		await _wait(0.25)
		show_title()
		await _wait(0.4)
		if TimeSystem.active or TimeSystem.slot != "morning":
			print("UI_TEST fail saveflow time reset active=", TimeSystem.active, " slot=", TimeSystem.slot)
			ok = false
		_do_load_slot(2)
		var d2_ok := await _wait_until(func() -> bool: return current_stage == STAGE_HOME and not busy and player != null and not player.locked and _home_living_armed, 25.0)
		if not d2_ok:
			print("UI_TEST fail saveflow day1 living load ok=", d2_ok, " stage=", current_stage, " living=", _home_living_armed, " exit=", _home_exit_armed)
			ok = false
		else:
			# 客厅对话后存档（玄关待触发）+ 覆盖确认
			_play_home_livingroom()
			await _wait_until(func() -> bool: return not busy and not dialogue.active and _home_exit_armed, 25.0)
			_on_save_requested(2)
			await _wait(0.3)
			if not confirm.is_open():
				print("UI_TEST fail saveflow overwrite confirm not open")
				ok = false
			else:
				confirm._on_answer(true)
				await _wait(0.3)
			var dd := SaveSystem.read_slot(2)
			if str(dd.get("home_flow", "")) != "exit":
				print("UI_TEST fail saveflow home_flow=", dd.get("home_flow", ""))
				ok = false
			save_panel.close()
			await _wait(0.25)
			show_title()
			await _wait(0.4)
			_do_load_slot(2)
			var d3_ok := await _wait_until(func() -> bool: return current_stage == STAGE_HOME and not busy and player != null and not player.locked and _home_exit_armed and not _home_living_armed, 25.0)
			if not d3_ok:
				print("UI_TEST fail saveflow day1 exit load exit=", _home_exit_armed, " living=", _home_living_armed)
				ok = false
	# B. 镜中大厅（塔入口 / 博士）
	_prep_story_state("2009-03-02")
	_enter_hall_from_home()
	var h1 := await _wait_until(func() -> bool: return current_stage == STAGE_HALL and not busy and player != null and not player.locked and _hall_tower_armed, 25.0)
	if not h1:
		print("UI_TEST fail saveflow hall tower entry")
		ok = false
	else:
		SaveSystem.delete_slot(2)
		_on_save_requested(2)
		await _wait(0.3)
		if str(SaveSystem.read_slot(2).get("hall_state", "")) != "tower":
			print("UI_TEST fail saveflow hall_state tower=", SaveSystem.read_slot(2).get("hall_state", ""))
			ok = false
		save_panel.close()
		await _wait(0.25)
		show_title()
		await _wait(0.4)
		_do_load_slot(2)
		var h2 := await _wait_until(func() -> bool: return current_stage == STAGE_HALL and not busy and player != null and not player.locked and _hall_tower_armed, 25.0)
		if not h2:
			print("UI_TEST fail saveflow hall tower load tower=", _hall_tower_armed, " doctor=", _hall_doctor_armed, " exit=", _hall_exit_armed)
			ok = false
	_prep_story_state("2009-03-01")
	_goto_hall()
	var hd1 := await _wait_until(func() -> bool: return current_stage == STAGE_HALL and not busy and player != null and not player.locked and _hall_doctor_armed, 40.0)
	if not hd1:
		print("UI_TEST fail saveflow hall doctor entry")
		ok = false
	else:
		SaveSystem.delete_slot(2)
		_on_save_requested(2)
		await _wait(0.3)
		save_panel.close()
		await _wait(0.25)
		show_title()
		await _wait(0.4)
		_do_load_slot(2)
		var hd2 := await _wait_until(func() -> bool: return current_stage == STAGE_HALL and not busy and player != null and not player.locked and _hall_doctor_armed, 25.0)
		if not hd2:
			print("UI_TEST fail saveflow hall doctor load doctor=", _hall_doctor_armed, " tower=", _hall_tower_armed)
			ok = false
	# C. 3/1 夜晚家：装镜界装置 → 等待睡觉
	_prep_story_state("2009-03-01")
	_enter_home_night_install()
	var n1 := await _wait_until(func() -> bool: return current_stage == STAGE_HOME and not busy and player != null and not player.locked and _home_install_armed, 25.0)
	if not n1:
		print("UI_TEST fail saveflow install entry")
		ok = false
	else:
		SaveSystem.delete_slot(2)
		_on_save_requested(2)
		await _wait(0.3)
		if str(SaveSystem.read_slot(2).get("home_flow", "")) != "install":
			print("UI_TEST fail saveflow home_flow install=", SaveSystem.read_slot(2).get("home_flow", ""))
			ok = false
		save_panel.close()
		await _wait(0.25)
		show_title()
		await _wait(0.4)
		_do_load_slot(2)
		var n2 := await _wait_until(func() -> bool: return current_stage == STAGE_HOME and not busy and player != null and not player.locked and _home_install_armed and not _home_night_menu_armed, 25.0)
		if not n2:
			print("UI_TEST fail saveflow install load install=", _home_install_armed, " menu=", _home_night_menu_armed)
			ok = false
		else:
			# 模拟真实流程：玩家走到镜前装好装置（离开床边，否则装完后「等待睡觉」会被立刻触发）
			if player != null:
				player.position = HomeStage.MIRROR_FRONT_POINT
			_on_home_mirror_install()
			await _wait_until(func() -> bool: return not busy and not dialogue.active and bool(GameState.get_flag("home_mirror_device_installed", false)) and _home_sleep_armed, 30.0)
			SaveSystem.delete_slot(2)
			_on_save_requested(2)
			await _wait(0.3)
			if str(SaveSystem.read_slot(2).get("home_flow", "")) != "sleep":
				print("UI_TEST fail saveflow home_flow sleep=", SaveSystem.read_slot(2).get("home_flow", ""))
				ok = false
			save_panel.close()
			await _wait(0.25)
			show_title()
			await _wait(0.4)
			_do_load_slot(2)
			var n3 := await _wait_until(func() -> bool: return current_stage == STAGE_HOME and not busy and player != null and not player.locked and _home_sleep_armed and not _home_night_menu_armed, 25.0)
			if not n3:
				print("UI_TEST fail saveflow sleep load sleep=", _home_sleep_armed, " menu=", _home_night_menu_armed)
				ok = false
	# D. v1.7 3/3 凌晨：镜中大厅整备（存档点 / 队伍编成）→ 存档明文可读 JSON + 读档回到日常大厅
	_prep_story_state("2009-03-03")
	TimeSystem.begin("2009-03-03", "late_night")
	_daily3d_active = true
	_daily3d_date = "2009-03-03"
	_daily3d_phase = "night_hall"
	GameState.set_party(["xia_zhi", "zhou_hang"])
	SaveSystem.delete_slot(2)
	_enter_daily_hall(3, false)
	var dh1 := await _wait_until(func() -> bool: return current_stage == STAGE_HALL and _hall_daily_active and _daily3d_phase == "night_hall" and _hall_daily_floor == 3 and not busy and player != null and not player.locked and _hall_tower_armed, 25.0)
	if not dh1:
		print("UI_TEST fail saveflow daily hall entry stage=", current_stage, " hall_daily=", _hall_daily_active, " phase=", _daily3d_phase, " floor=", _hall_daily_floor)
		ok = false
	else:
		# 走到大厅存档点 → 打开存档面板
		player.position = MirrorHallStage.SAVE_POS
		await _wait(0.2)
		_on_interact_pressed()
		await _wait(0.15)
		if not save_panel.is_open():
			print("UI_TEST fail saveflow daily hall save terminal not open near=", _near_save)
			ok = false
		save_panel.close()
		await _wait(0.15)
		_on_save_requested(2)
		await _wait(0.3)
		var raw := FileAccess.get_file_as_string(SaveSystem.slot_path(2))
		var dd2 := SaveSystem.read_slot(2)
		if not raw.contains("\n") or not raw.contains("  \"") or not raw.contains("\"daily3d_phase\": \"night_hall\"") or not raw.contains("\"hall_daily_floor\": 3") or str(dd2.get("daily3d_phase", "")) != "night_hall" or int(dd2.get("hall_daily_floor", 0)) != 3:
			print("UI_TEST fail saveflow daily hall save plaintext/fields raw_head=", raw.substr(0, 80), " phase=", dd2.get("daily3d_phase", ""), " floor=", dd2.get("hall_daily_floor", -1))
			ok = false
		var saved_party: Variant = (dd2.get("game", {}) as Dictionary).get("party_ids", [])
		if not (saved_party is Array) or not (saved_party as Array).has("zhou_hang"):
			print("UI_TEST fail saveflow daily hall party saved=", saved_party)
			ok = false
		save_panel.close()
		await _wait(0.2)
		GameState.set_party(["gu_qinglan", "xia_zhi"])
		show_title()
		await _wait(0.4)
		_do_load_slot(2)
		var dh2 := await _wait_until(func() -> bool: return current_stage == STAGE_HALL and _hall_daily_active and _daily3d_phase == "night_hall" and _hall_daily_floor == 3 and GameState.party_ids_effective().has("zhou_hang") and not busy and player != null and not player.locked, 30.0)
		if not dh2:
			print("UI_TEST fail saveflow daily hall load stage=", current_stage, " hall_daily=", _hall_daily_active, " phase=", _daily3d_phase, " floor=", _hall_daily_floor, " party=", GameState.party_ids_effective())
			ok = false
		else:
			if confirm.is_open():
				print("UI_TEST fail saveflow daily hall load immediate confirm open")
				ok = false
			# 走到队伍编成终端 → 打开队伍面板并关闭
			player.position = MirrorHallStage.PARTY_POS
			await _wait(0.2)
			_on_interact_pressed()
			await _wait(0.15)
			if not party_panel.is_open():
				print("UI_TEST fail saveflow daily hall party terminal not open near=", _near_save)
				ok = false
			else:
				party_panel.close()
				await _wait(0.15)
	# E. v1.8.1 存档导出文件/导入 + 版本兼容（高版本兼容低版本；低版本拒绝高版本）
	var exp_text := SaveSystem.build_export_text(2)
	if exp_text == "" or not exp_text.contains("\"format\": \"pojie_save_export\"") or not exp_text.contains("\"game_version\": \"" + SaveSystem.game_version() + "\""):
		print("UI_TEST fail saveflow export text missing format/version")
		ok = false
	var parsed_imp := SaveSystem.parse_export_text(exp_text)
	if not bool(parsed_imp.get("ok", false)):
		print("UI_TEST fail saveflow export parse=", parsed_imp)
		ok = false
	var raw_save := FileAccess.get_file_as_string(SaveSystem.slot_path(2))
	if not bool(SaveSystem.parse_export_text(raw_save).get("ok", false)):
		print("UI_TEST fail saveflow raw save import parse")
		ok = false
	# 高版本兼容低版本：v1.7 结构（version=1、无 game_version）应可读取
	var old_data: Dictionary = (parsed_imp.get("data", {}) as Dictionary).duplicate(true)
	old_data["version"] = 1
	old_data.erase("game_version")
	var old_chk := SaveSystem.check_save_data(old_data)
	if not bool(old_chk.get("ok", false)):
		print("UI_TEST fail saveflow old version incompatible=", old_chk)
		ok = false
	# 低版本不兼容高版本：save_version / game_version 高于当前必须拒绝
	var newer_sv: Dictionary = (parsed_imp.get("data", {}) as Dictionary).duplicate(true)
	newer_sv["version"] = SaveSystem.VERSION + 1
	newer_sv["game_version"] = "99.0"
	var rej_sv := SaveSystem.parse_export_text(JSON.stringify({"format": "pojie_save_export", "export_format_version": 1, "save_version": SaveSystem.VERSION + 1, "game_version": "99.0", "data": newer_sv}))
	if bool(rej_sv.get("ok", true)) or str(rej_sv.get("error", "")) != "save.err_newer_version":
		print("UI_TEST fail saveflow newer save_version not rejected=", rej_sv)
		ok = false
	var newer_gv: Dictionary = (parsed_imp.get("data", {}) as Dictionary).duplicate(true)
	newer_gv["version"] = SaveSystem.VERSION
	newer_gv["game_version"] = "99.0"
	var rej_gv := SaveSystem.parse_export_text(JSON.stringify({"format": "pojie_save_export", "export_format_version": 1, "save_version": SaveSystem.VERSION, "game_version": "99.0", "data": newer_gv}))
	if bool(rej_gv.get("ok", true)) or str(rej_gv.get("error", "")) != "save.err_newer_game":
		print("UI_TEST fail saveflow newer game_version not rejected=", rej_gv)
		ok = false
	if bool(SaveSystem.parse_export_text("not json").get("ok", true)) or bool(SaveSystem.parse_export_text("").get("ok", true)):
		print("UI_TEST fail saveflow invalid import text accepted")
		ok = false
	# 导出到导出目录文件（Android: Android/data/<包名>/files/，桌面: user://exports/）
	save_panel.open("save")
	var before_exp := {}
	for it_v in SaveSystem.list_export_files():
		if it_v is Dictionary:
			before_exp[str((it_v as Dictionary).get("name", ""))] = true
	_on_export_slot_requested(2)
	await _wait(0.1)
	var new_exports: Array = []
	for it_v in SaveSystem.list_export_files():
		if it_v is Dictionary and not before_exp.has(str((it_v as Dictionary).get("name", ""))):
			new_exports.append(it_v)
	if new_exports.is_empty():
		print("UI_TEST fail saveflow export file not written dir=", SaveSystem.export_dir())
		ok = false
	else:
		var exp_item: Dictionary = new_exports[0]
		var exp_path := str(exp_item.get("path", ""))
		if not bool(exp_item.get("ok", false)) or not FileAccess.file_exists(exp_path) or not str(exp_item.get("name", "")).begins_with("export_slot_2_"):
			print("UI_TEST fail saveflow export file invalid item=", exp_item, " path=", exp_path)
			ok = false
		# 实际导入：删除槽位 2 后从导出文件导入并刷新面板
		SaveSystem.delete_slot(2)
		_on_import_save_requested(2, exp_path)
		await _wait(0.1)
		var reimp := SaveSystem.read_slot(2)
		var reimp_sum := SaveSystem.slot_summary(2)
		if reimp.is_empty() or int(reimp.get("version", 0)) != SaveSystem.VERSION or str(reimp.get("game_version", "")) != SaveSystem.game_version() or str(reimp.get("daily3d_phase", "")) != "night_hall" or not bool(reimp_sum.get("compatible", false)):
			print("UI_TEST fail saveflow import slot2 version=", reimp.get("version", -1), " gv=", reimp.get("game_version", ""), " phase=", reimp.get("daily3d_phase", ""), " compat=", reimp_sum.get("compatible", "?"))
			ok = false
		if not save_panel.is_open():
			print("UI_TEST fail saveflow import panel closed unexpectedly")
			ok = false
		# v1.11：第 15 个槽位可正常写入/读取（临时写入，测试后恢复）
		var slot15_bak := {}
		for sp15 in SaveSystem.slot_read_paths(15):
			var p15 := str(sp15)
			if FileAccess.file_exists(p15):
				slot15_bak[p15] = FileAccess.get_file_as_string(p15)
		var src15 := SaveSystem.read_slot(2)
		if not src15.is_empty():
			SaveSystem.delete_slot(15)
			if not SaveSystem.write_slot(15, src15) or SaveSystem.read_slot(15).is_empty() or bool(SaveSystem.slot_summary(15).get("empty", true)):
				print("UI_TEST fail saveflow slot15 write/read")
				ok = false
		SaveSystem.delete_slot(15)
		for sp15 in slot15_bak.keys():
			var f15 := FileAccess.open(str(sp15), FileAccess.WRITE)
			if f15 != null:
				f15.store_string(str(slot15_bak[sp15]))
				f15.close()
		save_panel.close()
		await _wait(0.2)
		for it_v in new_exports:
			if it_v is Dictionary:
				var ep := str((it_v as Dictionary).get("path", ""))
				if ep != "" and FileAccess.file_exists(ep):
					DirAccess.remove_absolute(ProjectSettings.globalize_path(ep))
	SaveSystem.delete_slot(2)
	for sp2 in slot2_bak.keys():
		var fbak := FileAccess.open(str(sp2), FileAccess.WRITE)
		if fbak != null:
			fbak.store_string(str(slot2_bak[sp2]))
			fbak.close()
	# F. v1.11：15 个槽位列表可上下滑动 + 导入界面 15 个槽位按钮
	if SaveSystem.SLOTS != 15:
		print("UI_TEST fail saveflow slots=", SaveSystem.SLOTS)
		ok = false
	save_panel.open("save")
	await _wait(0.25)
	var slot_scroll := save_panel.find_child("SlotScroll", true, false) as ScrollContainer
	var slot_list := save_panel.find_child("SlotList", true, false) as VBoxContainer
	if slot_scroll == null or slot_list == null or slot_list.get_child_count() != SaveSystem.SLOTS:
		print("UI_TEST fail saveflow slot list scroll=", (slot_scroll != null), " cards=", (slot_list.get_child_count() if slot_list != null else -1))
		ok = false
	elif int(slot_list.get_child_count()) != 15:
		print("UI_TEST fail saveflow slot cards=", slot_list.get_child_count())
		ok = false
	else:
		var vs := slot_scroll.get_v_scroll_bar()
		if vs.max_value <= vs.page + 1.0:
			print("UI_TEST fail saveflow slot list not scrollable max=", vs.max_value, " page=", vs.page)
			ok = false
		slot_scroll.scroll_vertical = 500
		await _wait(0.1)
		if slot_scroll.scroll_vertical <= 0:
			print("UI_TEST fail saveflow slot list scroll_vertical=", slot_scroll.scroll_vertical)
			ok = false
		# 滚动区域能接收 GUI 滚轮/触摸拖动输入（Android 上同一 ScrollContainer 走触摸拖动）
		slot_scroll.scroll_vertical = 0
		await _wait(0.05)
		var gpos := slot_scroll.global_position + Vector2(40, 200)
		var wheel := InputEventMouseButton.new()
		wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
		wheel.pressed = true
		wheel.position = gpos
		wheel.global_position = gpos
		get_viewport().push_input(wheel, true)
		await _wait(0.1)
		if slot_scroll.scroll_vertical <= 0:
			print("UI_TEST fail saveflow slot list scroll input not working v=", slot_scroll.scroll_vertical)
			ok = false
	save_panel._importing = true
	save_panel._msg = ""
	save_panel._rebuild()
	await _wait(0.15)
	var imp_grid := save_panel.find_child("ImportSlotGrid", true, false) as GridContainer
	if imp_grid == null or imp_grid.get_child_count() != SaveSystem.SLOTS:
		print("UI_TEST fail saveflow import slot grid=", (imp_grid != null), " buttons=", (imp_grid.get_child_count() if imp_grid != null else -1))
		ok = false
	save_panel.close()
	await _wait(0.1)
	dialogue.auto_play = false
	_auto_story = false
	print("UI_TEST saveflow ", "OK" if ok else "FAIL")
	get_tree().quit()


## 调试：NPC 日期对话档案自检（--ui-test=npctest）：每个 NPC 在多日期都能取到台词、中英 key 齐全、精确日期条目生效
func _debug_npc_test() -> void:
	var ok := true
	var ids := NpcDialogueDB.ids()
	if ids.size() < 10:
		print("UI_TEST fail npc count=", ids.size())
		ok = false
	var dates := ["2009-03-01", "2009-03-02", "2009-04-20", "2009-07-15", "2009-11-01"]
	var total_entries := 0
	var en_tbl: Dictionary = Loc._tables.get("en", {})
	for id_v in ids:
		var nid := str(id_v)
		total_entries += NpcDialogueDB.entry_count(nid)
		var d := NpcDialogueDB.def(nid)
		var model := str(d.get("model", ""))
		if model == "" or not ResourceLoader.exists("res://assets/models/characters/" + model + ".glb"):
			print("UI_TEST fail npc model missing ", nid, " ", model)
			ok = false
		if not Loc.has_key("char." + nid + ".name"):
			print("UI_TEST fail npc name key missing ", nid)
			ok = false
		for ds in dates:
			var res := NpcDialogueDB.resolve(nid, ds)
			var lines: Array = res.get("lines", [])
			if lines.is_empty():
				print("UI_TEST fail npc resolve empty ", nid, " ", ds)
				ok = false
				continue
			for ln_v in lines:
				var ln: Dictionary = ln_v
				var k := str(ln.get("key", ""))
				if str(ln.get("text", "")) == "":
					print("UI_TEST fail npc zh text empty ", nid, " ", ds, " ", k)
					ok = false
				if k == "" or not en_tbl.has(k) or str(en_tbl.get(k, "")).strip_edges() == "":
					print("UI_TEST fail npc en missing ", nid, " ", ds, " ", k)
					ok = false
	var wang := NpcDialogueDB.resolve("npc_wang_jie", "2009-03-31")
	if str(wang.get("entry", "")) != "d20090331":
		print("UI_TEST fail npc date entry wang 2009-03-31 -> ", wang.get("entry", ""))
		ok = false
	var pair := NpcDialogueDB.resolve("npc_student_a", "2009-03-05")
	if (pair.get("lines", []) as Array).size() < 2:
		print("UI_TEST fail npc pair overhear entry 2009-03-05")
		ok = false
	print("UI_TEST npctest ", "OK" if ok else "FAIL", " npcs=", ids.size(), " entries=", total_entries)
	get_tree().quit()


## 调试：凌晨潜入数值自检（--ui-test=stealthtest）
##  - 静止 20 秒：噪音持续大幅波动（最低 <25%、最高 >55%），但始终 ≤78%，不会自己触发警觉
##  - 3/2 起（tutorial=false）：一直走路会让警觉条满格并被抓
##  - 3/1 教学夜（tutorial=true）：一直走路警觉条满格也不会被抓（只 toast 并重置）
func _debug_stealth_test() -> void:
	var ok := true
	var dt := 1.0 / 60.0
	# 1) 静止波动
	var p1 := PlayerController.new()
	p1.position = Vector3.ZERO
	var sg1 := StealthGame.new()
	sg1.start(p1, null, false)
	var mn := 999.0
	var mx := -1.0
	var idle_alert := 0
	for i in 1200:
		sg1._process(dt)
		mn = minf(mn, sg1.noise)
		mx = maxf(mx, sg1.noise)
		if sg1.noise > 78.01:
			ok = false
		idle_alert = sg1.alert_filled
	print("STEALTH_TEST idle min=%.1f max=%.1f alert=%d" % [mn, mx, idle_alert])
	if mn > 25.0 or mx < 55.0 or idle_alert != 0:
		ok = false
	sg1.free()
	p1.free()
	# 2) 3/2 起：走路会满格被抓
	var p2 := PlayerController.new()
	p2.position = Vector3.ZERO
	var sg2 := StealthGame.new()
	var caught2 := [false]
	sg2.caught.connect(func() -> void: caught2[0] = true)
	sg2.start(p2, null, false)
	for i in 2400:
		p2.position.x += 0.03
		sg2._process(dt)
		if caught2[0]:
			break
	print("STEALTH_TEST normal caught=%s after=%.1fs" % [str(caught2[0]), float(p2.position.x) / 0.03 * dt])
	if not caught2[0]:
		ok = false
	sg2.free()
	p2.free()
	# 3) 3/1 教学夜：满格不被抓
	var p3 := PlayerController.new()
	p3.position = Vector3.ZERO
	var sg3 := StealthGame.new()
	var caught3 := [false]
	var tut_n := [0]
	sg3.caught.connect(func() -> void: caught3[0] = true)
	sg3.tutorial_caught.connect(func() -> void: tut_n[0] += 1)
	sg3.start(p3, null, true)
	for i in 3600:
		p3.position.x += 0.03
		sg3._process(dt)
		if caught3[0]:
			break
	print("STEALTH_TEST tutorial caught=%s resets=%d" % [str(caught3[0]), tut_n[0]])
	if caught3[0] or tut_n[0] < 1:
		ok = false
	sg3.free()
	p3.free()
	print("STEALTH_TEST ", "OK" if ok else "FAIL")
	get_tree().quit()


func _make_rig_for_test() -> CharacterRig:
	var ps: PackedScene = load("res://assets/models/characters/lin_zhou.glb")
	var rig := CharacterRig.new()
	add_child(rig)
	rig.setup(ps.instantiate() if ps != null else Node3D.new())
	rig._idle_next = 999.0
	return rig


## 调试：角色程序化动画自检（--ui-test=rigtest）
##  - 待机小动作 / 说话手势偏移必须每帧以「基础姿态 + 本帧偏移」写回，不能逐帧 += 到关节（否则高帧率下整身绕胯部滚转、手臂绕肩打转）
##  - 30/60/120fps 下：换重心（髋部滚转约 4°）、挠头（抬臂约 97°）、说话手势（手臂约 30°）峰值一致且不放大
##  - 走路摆腿 / 坐姿 / 注视转头仍正常
func _debug_rig_test() -> void:
	var ok := true
	var hips_peaks: Array = []
	for fps in [30, 60, 120]:
		var dt := 1.0 / float(fps)
		# 换重心（idle kind 2）：只允许小幅度重心偏移，整身不能绕髋部滚转
		var r1 := _make_rig_for_test()
		r1._idle_kind = 2
		r1._idle_dur = 2.0
		r1._idle_t = 0.0
		var mh := 0.0
		var ma := 0.0
		for i in int(2.2 / dt):
			r1._process(dt)
			mh = maxf(mh, absf(r1.hips.rotation.z))
			ma = maxf(ma, absf(r1.arm_r.rotation.x))
		print("RIG_TEST kind2 fps=%d hips_roll=%.1fdeg arm_r=%.1fdeg" % [fps, rad_to_deg(mh), rad_to_deg(ma)])
		if mh > 0.14 or ma > 0.14:
			ok = false
		hips_peaks.append(mh)
		r1.free()
		# 挠头（idle kind 4）：抬臂约 97°，不能多圈旋转
		var r2 := _make_rig_for_test()
		r2._idle_kind = 4
		r2._idle_dur = 1.3
		r2._idle_t = 0.0
		var ma2 := 0.0
		var mf2 := 0.0
		for i in int(1.5 / dt):
			r2._process(dt)
			ma2 = maxf(ma2, absf(r2.arm_r.rotation.x))
			mf2 = maxf(mf2, absf(r2.fore_r.rotation.x))
		print("RIG_TEST kind4 fps=%d arm_r=%.1fdeg fore_r=%.1fdeg" % [fps, rad_to_deg(ma2), rad_to_deg(mf2)])
		if ma2 < 1.4 or ma2 > 2.0 or mf2 < 0.95 or mf2 > 1.5:
			ok = false
		r2.free()
		# 说话手势：右臂前抬约 30°、前臂屈约 58°
		var r3 := _make_rig_for_test()
		r3.set_talking(true)
		var ma3 := 0.0
		var mf3 := 0.0
		for i in int(2.2 / dt):
			r3._process(dt)
			ma3 = maxf(ma3, absf(r3.arm_r.rotation.x))
			mf3 = maxf(mf3, absf(r3.fore_r.rotation.x))
		print("RIG_TEST talk fps=%d arm_r=%.1fdeg fore_r=%.1fdeg" % [fps, rad_to_deg(ma3), rad_to_deg(mf3)])
		if ma3 < 0.25 or ma3 > 0.80 or mf3 < 0.80 or mf3 > 1.25:
			ok = false
		r3.free()
	if absf(float(hips_peaks[0]) - float(hips_peaks[2])) > 0.05:
		print("RIG_TEST fail framerate drift ", hips_peaks)
		ok = false
	# 走路摆腿
	var r4 := _make_rig_for_test()
	r4.moving = true
	for i in 30:
		r4._process(1.0 / 60.0)
	if absf(r4.leg_l.rotation.x) < 0.25:
		print("RIG_TEST fail walk leg=", r4.leg_l.rotation.x)
		ok = false
	# 坐姿
	r4.moving = false
	r4.sitting = true
	for i in 90:
		r4._process(1.0 / 60.0)
	if absf((r4._hips_y - 0.42) - r4.hips.position.y) > 0.03 or absf(r4.leg_l.rotation.x + 1.42) > 0.12:
		print("RIG_TEST fail sitting hips=", r4.hips.position.y, " leg=", r4.leg_l.rotation.x)
		ok = false
	r4.free()
	# 注视：身体转向目标但被限制在 ±0.85 rad 内
	var r5 := _make_rig_for_test()
	r5.set_look_point(Vector3(2.0, 1.35, 0.5))
	for i in 120:
		r5._process(1.0 / 60.0)
	if absf(r5.model_root.rotation.y) < 0.80 or absf(r5.model_root.rotation.y) > 0.90:
		print("RIG_TEST fail look body_yaw=", r5.model_root.rotation.y)
		ok = false
	r5.free()
	print("RIG_TEST ", "OK" if ok else "FAIL")
	get_tree().quit()


func _open_debug_panel_for_test() -> void:
	if settings_panel == null:
		return
	if not settings_panel.is_open():
		_on_menu_panel_requested("settings")
	if settings_panel.is_open():
		settings_panel.open_debug()


# ---------------------------------------------------------------- 地图出生点审计工具（--ui-test=maptest 等复用）

func _audit_blocked_at(p: Vector2, radius: float, obs: Array) -> bool:
	for o in obs:
		if (o as Rect2).grow(radius).has_point(p):
			return true
	return false


func _audit_free(p: Vector2, radius: float, bounds: Rect2, obs: Array) -> bool:
	if p.x < bounds.position.x + radius or p.x > bounds.position.x + bounds.size.x - radius:
		return false
	if p.y < bounds.position.y + radius or p.y > bounds.position.y + bounds.size.y - radius:
		return false
	return not _audit_blocked_at(p, radius, obs)


func _audit_can_move(p: Vector2, bounds: Rect2, obs: Array, radius := 0.28) -> bool:
	for d in [Vector2(0.12, 0.0), Vector2(-0.12, 0.0), Vector2(0.0, 0.12), Vector2(0.0, -0.12)]:
		if _audit_free(p + d, radius, bounds, obs):
			return true
	return false


## 0.25m 网格 BFS：判断 start 是否能走到 target（target 会夹到可走边界内）
func _audit_reachable(start: Vector2, target: Vector2, bounds: Rect2, obs: Array, radius := 0.28) -> bool:
	if not _audit_free(start, radius, bounds, obs):
		return false
	var step := 0.25
	var tx := clampf(target.x, bounds.position.x + radius, bounds.position.x + bounds.size.x - radius)
	var ty := clampf(target.y, bounds.position.y + radius, bounds.position.y + bounds.size.y - radius)
	var off := Vector2(start.x - floorf(start.x / step) * step, start.y - floorf(start.y / step) * step)
	var sc := Vector2(roundi((start.x - off.x) / step), roundi((start.y - off.y) / step))
	var q: Array = [sc]
	var seen: Dictionary = {sc: true}
	var guard := 0
	while not q.is_empty() and guard < 16000:
		guard += 1
		var c: Vector2 = q.pop_front()
		var wp := Vector2(off.x + c.x * step, off.y + c.y * step)
		if absf(wp.x - tx) <= step * 1.5 and absf(wp.y - ty) <= step * 1.5:
			return true
		for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			var n: Vector2 = c + d
			if seen.has(n):
				continue
			seen[n] = true
			var np := Vector2(off.x + n.x * step, off.y + n.y * step)
			if _audit_free(np, radius, bounds, obs):
				q.append(n)
	return false


## 全地图出生点/出口/锚点审计（--ui-test=maptest）
##  - 39 张 scenes/maps/*.tscn：出生点不在碰撞圈内、可移动；城镇场景额外校验出口/活动点可达与 NPC 不嵌障碍
##  - 学校 1 楼 9 分区：全部 spawn_points 不卡死且可移动；默认出生点可到达各出口
##  - 五卷 13 张剧情地图：默认锚点不卡死；全部锚点仅告警
##  - 家/教室等关键固定点位
func _debug_map_audit_test() -> void:
	await get_tree().process_frame
	var ok := true
	var total_maps := 0
	var blocked_maps := 0
	for key_v in MAP_SCENES.keys():
		var key := str(key_v)
		var st := _load_map(key)
		if st == null:
			print("MAP_AUDIT FAIL load ", key)
			ok = false
			continue
		add_child(st)
		await get_tree().process_frame
		if st is MirrorDungeonStage:
			var md := st as MirrorDungeonStage
			md.floor_num = 1
			md._load_floor()
			md._build_world()
			await get_tree().process_frame
		var wb := st.walk_bounds
		var sp := Vector2(st.spawn_point.x, st.spawn_point.z)
		total_maps += 1
		var free := _audit_free(sp, 0.28, wb, st.obstacles)
		var can_move := _audit_can_move(sp, wb, st.obstacles)
		if not can_move:
			blocked_maps += 1
			ok = false
			print("MAP_AUDIT BLOCKED map=", key, " spawn=(", st.spawn_point.x, ",", st.spawn_point.z, ") free=", free, " can_move=", can_move, " bounds=", wb, " obstacles=", st.obstacles.size())
		elif not free:
			print("MAP_AUDIT WARN map=", key, " spawn near edge/obstacle spawn=(", st.spawn_point.x, ",", st.spawn_point.z, ") but movable")
		if st is TownLifeStage:
			var tl := st as TownLifeStage
			var er := tl.exit_rect()
			var ec := er.position + er.size * 0.5
			if not _audit_reachable(sp, ec, wb, st.obstacles):
				ok = false
				print("MAP_AUDIT FAIL town exit unreachable map=", key, " spawn=", sp, " exit=", er)
			var ak := tl.action_kind()
			if ak != "":
				var ap := tl.action_pos()
				if not _audit_reachable(sp, Vector2(ap.x, ap.z), wb, st.obstacles, 0.28):
					ok = false
					print("MAP_AUDIT FAIL town action unreachable map=", key, " action=", ap)
			for npc_v in tl.npcs:
				if npc_v is Dictionary:
					var np: Dictionary = npc_v
					var npos: Vector3 = np.get("pos", Vector3.ZERO)
					if _audit_blocked_at(Vector2(npos.x, npos.z), 0.05, st.obstacles):
						print("MAP_AUDIT WARN npc inside obstacle map=", key, " npc=", np.get("id", "?"), " pos=", npos)
			print("MAP_AUDIT town ", key, " spawn=", sp, " exit_ok=", _audit_reachable(sp, ec, wb, st.obstacles), " action=", ak)
		if st is StoryLocationStage:
			var sl := st as StoryLocationStage
			var dsp := sl.anchor_pos("default")
			if not _audit_free(Vector2(dsp.x, dsp.z), 0.28, wb, st.obstacles):
				print("MAP_AUDIT WARN story default anchor via spawn_point only ", key)
			var bad_anchors := 0
			for an in sl.anchor_names():
				var av: Vector3 = sl.anchor_pos(str(an))
				if not _audit_free(Vector2(av.x, av.z), 0.28, wb, st.obstacles):
					bad_anchors += 1
			if bad_anchors > 0:
				print("MAP_AUDIT WARN story anchors blocked map=", key, " blocked_anchors=", bad_anchors)
		st.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	# 学校 1 楼 9 分区：所有 spawn_points 不卡死且可移动；默认出生点可达任一出口
	var zone_total := 0
	for zone in ["southmost", "south", "mid", "office", "north", "east_upper", "east_lower", "clubs", "garden"]:
		var zst := _load_map("school_1f_" + zone) as SchoolZoneStage
		if zst == null:
			print("MAP_AUDIT FAIL zone load ", zone)
			ok = false
			continue
		add_child(zst)
		await get_tree().process_frame
		var wb := zst.walk_bounds
		var default_sp := Vector3.ZERO
		for sid in zst.spawn_points.keys():
			var info: Dictionary = zst.spawn_points[sid]
			var p: Vector3 = info.get("pos", Vector3.ZERO)
			if str(sid) == "default":
				default_sp = p
			zone_total += 1
			var p2 := Vector2(p.x, p.z)
			if not _audit_free(p2, 0.28, wb, zst.obstacles) or not _audit_can_move(p2, wb, zst.obstacles):
				ok = false
				print("MAP_AUDIT BLOCKED zone=", zone, " spawn=", sid, " pos=", p, " bounds=", wb)
		if default_sp == Vector3.ZERO:
			default_sp = zst.spawn_pos("").pos
		var any_exit := false
		for e in zst.exits:
			var er: Rect2 = (e as Dictionary).get("rect", Rect2())
			if er.size != Vector2.ZERO:
				var ec := er.position + er.size * 0.5
				if _audit_reachable(Vector2(default_sp.x, default_sp.z), ec, wb, zst.obstacles):
					any_exit = true
					break
		if not any_exit:
			print("MAP_AUDIT WARN zone=", zone, " no exit reachable from default spawn=", default_sp)
		zst.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	# 关键固定点位（家 / 教室 / 魔术部 / 镜中大厅 / 镜中世界）
	# 只检查「站立/出生」点位；门点、交互终端点（EXIT_POS/DOOR_POINT/SHOP_POS 等）是触发圈中心，不要求正好站上去
	var spots := [
		["home", [HomeStage.BED_SIDE_POINT, HomeStage.LIVING_POINT, HomeStage.DESK_POS, HomeStage.MIRROR_FRONT_POINT]],
		["classroom", [ClassroomStage.SEAT_POINT, ClassroomStage.FRONT_POINT, ClassroomStage.EXPLORE_SPAWN_FRONT, ClassroomStage.EXPLORE_SPAWN_BACK]],
		["clubroom", [Vector3(0, 0, 1.5), Vector3(0, 0, 0.3)]],
		["mirror_arena", [Vector3(0, 0, 2.6)]],
		["mirror_floor1", [MirrorFloor1Stage.SPAWN_POS]],
		["mirror_hall", [Vector3(0, 0, 4.0)]],
	]
	for item in spots:
		var key := str(item[0])
		var st2 := _load_map(key)
		if st2 == null:
			continue
		add_child(st2)
		await get_tree().process_frame
		for pv in item[1]:
			var p: Vector3 = pv
			var p2 := Vector2(p.x, p.z)
			if not _audit_free(p2, 0.28, st2.walk_bounds, st2.obstacles):
				ok = false
				print("MAP_AUDIT BLOCKED fixed-point map=", key, " pos=", p)
		st2.queue_free()
		await get_tree().process_frame
	if not ok:
		blocked_maps = maxi(blocked_maps, 1)
	print("MAP_AUDIT ", "OK" if ok else "FAIL", " maps=", total_maps, " blocked=", blocked_maps, " zone_spawns=", zone_total)


## 调试传送自检（--ui-test=teleporttest）：
##  - 主菜单调试 → 传送到场景 → 城镇 → 广场：出生不卡死、可移动、出口/活动点可达
##  - 游戏内设置调试 → 剧情地图 car：保留 GameState 进度、清理面板/对话/读条状态
##  - 13 张剧情地图逐一可进入且默认出生点不卡死
##  - 地牢战斗 / 家内潜行 中直接传送：残留状态全部清理、不锁玩家、HUD 收起
func _debug_teleport_test() -> void:
	var ok := true
	var orig_auto := dialogue.auto_play
	dialogue.auto_play = true
	show_title()
	await _wait(0.5)
	# 1) 主菜单 debug → 传送到场景 → 城镇 → 广场
	if title_menu == null:
		print("UI_TEST fail teleporttest title menu missing")
		ok = false
	else:
		if not title_menu.is_debug_open():
			title_menu._debug_open = true
			title_menu._build_ui()
			await _wait(0.15)
		var dm := title_menu._debug_menu
		if dm == null:
			print("UI_TEST fail teleporttest title debug menu missing")
			ok = false
		else:
			var tp := dm.find_child("Btn_Teleport", true, false) as Button
			if tp == null:
				print("UI_TEST fail teleporttest missing Btn_Teleport")
				ok = false
			else:
				tp.pressed.emit()
				await _wait(0.15)
				var cat := dm.find_child("Btn_TpCat_town", true, false) as Button
				if cat == null:
					print("UI_TEST fail teleporttest missing Btn_TpCat_town")
					ok = false
				else:
					cat.pressed.emit()
					await _wait(0.15)
					var dst := dm.find_child("Btn_Tp_town_plaza", true, false) as Button
					if dst == null:
						print("UI_TEST fail teleporttest missing Btn_Tp_town_plaza")
						ok = false
					else:
						dst.pressed.emit()
						var got_plaza := await _wait_until(func() -> bool:
							return current_stage == STAGE_TOWN_LIFE and _town_loc == "plaza" and not busy and player != null and not player.locked, 15.0)
						if not got_plaza:
							print("UI_TEST fail teleporttest plaza ok=", got_plaza, " stage=", current_stage, " loc=", _town_loc, " busy=", busy, " locked=", player.locked if player != null else true)
							ok = false
						else:
							var tl := stage_obj as TownLifeStage
							var p := Vector2(player.position.x, player.position.z)
							if title_menu != null or settings_panel.is_open() or _active_panel != "" or tl == null or tl.location_id != "plaza" or not TimeSystem.active:
								print("UI_TEST fail teleporttest plaza state title=", title_menu != null, " panel=", _active_panel, " loc=", tl.location_id if tl != null else "?", " time=", TimeSystem.active)
								ok = false
							if tl != null:
								if not _audit_free(p, 0.28, tl.walk_bounds, tl.obstacles) or not _audit_can_move(p, tl.walk_bounds, tl.obstacles):
									print("UI_TEST fail teleporttest plaza spawn blocked pos=", player.position, " free=", _audit_free(p, 0.28, tl.walk_bounds, tl.obstacles))
									ok = false
								var er := tl.exit_rect()
								var ec := er.position + er.size * 0.5
								if not _audit_reachable(p, ec, tl.walk_bounds, tl.obstacles):
									print("UI_TEST fail teleporttest plaza exit unreachable pos=", player.position, " exit=", er)
									ok = false
								if not _audit_reachable(p, Vector2(tl.action_pos().x, tl.action_pos().z), tl.walk_bounds, tl.obstacles):
									print("UI_TEST fail teleporttest plaza action unreachable")
									ok = false
	# 2) 游戏内设置→调试 → 剧情地图 car（保留 GameState）
	GameState.add_currency(77)
	var cur_before := GameState.currency
	await _wait(0.2)
	_open_debug_panel_for_test()
	await _wait(0.2)
	if settings_panel._debug_menu == null:
		print("UI_TEST fail teleporttest settings debug reopen")
		ok = false
	else:
		var sdm := settings_panel._debug_menu
		var tp2 := sdm.find_child("Btn_Teleport", true, false) as Button
		if tp2 == null:
			print("UI_TEST fail teleporttest in-game missing Btn_Teleport")
			ok = false
		else:
			tp2.pressed.emit()
			await _wait(0.15)
			var cat2 := sdm.find_child("Btn_TpCat_story", true, false) as Button
			if cat2 == null:
				print("UI_TEST fail teleporttest missing Btn_TpCat_story")
				ok = false
			else:
				cat2.pressed.emit()
				await _wait(0.15)
				var dst2 := sdm.find_child("Btn_Tp_car", true, false) as Button
				if dst2 == null:
					print("UI_TEST fail teleporttest missing Btn_Tp_car")
					ok = false
				else:
					dst2.pressed.emit()
					var got_car := await _wait_until(func() -> bool:
						return current_stage == STAGE_STORY and stage_obj is StoryLocationStage and not busy and player != null and not player.locked, 10.0)
					if not got_car:
						print("UI_TEST fail teleporttest car ok=", got_car, " stage=", current_stage, " busy=", busy)
						ok = false
					else:
						var sl := stage_obj as StoryLocationStage
						if sl == null or sl.location_id != "car" or settings_panel.is_open() or _active_panel != "" or dialogue.active or (story != null and story.active) or GameState.in_mirror_world:
							print("UI_TEST fail teleporttest car state loc=", sl.location_id if sl != null else "?", " panel=", _active_panel, " dlg=", dialogue.active)
							ok = false
						if GameState.currency != cur_before:
							print("UI_TEST fail teleporttest car state not preserved cur=", GameState.currency, " want=", cur_before)
							ok = false
						var cp := Vector2(player.position.x, player.position.z)
						if not _audit_free(cp, 0.28, sl.walk_bounds, sl.obstacles) or not _audit_can_move(cp, sl.walk_bounds, sl.obstacles):
							print("UI_TEST fail teleporttest car spawn blocked pos=", player.position)
							ok = false
	# 3) 13 张剧情地图逐一进入 + 出生点校验
	for k in StoryLocationStage.LOCATION_KEYS:
		_debug_enter_story_location(str(k))
		await get_tree().process_frame
		var st := stage_obj as StoryLocationStage
		if st == null or st.location_id != str(k) or player == null or busy or player.locked:
			print("UI_TEST fail teleporttest story enter ", k, " stage=", current_stage, " busy=", busy)
			ok = false
			continue
		var p2 := Vector2(player.position.x, player.position.z)
		if not _audit_free(p2, 0.28, st.walk_bounds, st.obstacles) or not _audit_can_move(p2, st.walk_bounds, st.obstacles):
			print("UI_TEST fail teleporttest story spawn blocked ", k, " pos=", player.position)
			ok = false
		var want_mirror := str(k) == "mirror_lake"
		if bool(GameState.in_mirror_world) != want_mirror:
			print("UI_TEST fail teleporttest story mirror flag ", k, " flag=", GameState.in_mirror_world)
			ok = false
	# 4) 地牢战斗中直接传送 → 城镇公园：残留地牢/战斗/HUD 状态清理
	_debug_enter_dungeon(15)
	var got_d := await _wait_until(func() -> bool:
		return current_stage == STAGE_DUNGEON and _dungeon_active and not busy and player != null, 30.0)
	if not got_d:
		print("UI_TEST fail teleporttest dungeon enter stage=", current_stage, " active=", _dungeon_active, " busy=", busy)
		ok = false
	else:
		await _on_debug_teleport_requested("town_park")
		var got_park := await _wait_until(func() -> bool:
			return current_stage == STAGE_TOWN_LIFE and _town_loc == "park" and not busy and player != null and not player.locked, 15.0)
		if not got_park:
			print("UI_TEST fail teleporttest park from dungeon ok=", got_park, " stage=", current_stage, " loc=", _town_loc, " busy=", busy)
			ok = false
		else:
			var ptl := stage_obj as TownLifeStage
			if _dungeon_active or GameState.in_mirror_world or action_hud.visible or _active_panel != "":
				print("UI_TEST fail teleporttest dungeon residue active=", _dungeon_active, " mirror=", GameState.in_mirror_world, " hud=", action_hud.visible, " panel=", _active_panel)
				ok = false
			var pp := Vector2(player.position.x, player.position.z)
			if ptl == null or not _audit_free(pp, 0.28, ptl.walk_bounds, ptl.obstacles) or not _audit_can_move(pp, ptl.walk_bounds, ptl.obstacles):
				print("UI_TEST fail teleporttest park spawn blocked pos=", player.position)
				ok = false
			else:
				var per := ptl.exit_rect()
				var pec := per.position + per.size * 0.5
				if not _audit_reachable(pp, pec, ptl.walk_bounds, ptl.obstacles):
					print("UI_TEST fail teleporttest park exit unreachable pos=", player.position, " exit=", per)
					ok = false
	# 5) 家内潜行中直接传送 → 广场：潜行 HUD / 巡逻 / 夜晚状态清理
	_debug_enter_stealth()
	await _wait(0.6)
	await _on_debug_teleport_requested("town_plaza")
	var got_plaza2 := await _wait_until(func() -> bool:
		return current_stage == STAGE_TOWN_LIFE and _town_loc == "plaza" and not busy and player != null and not player.locked, 15.0)
	if not got_plaza2:
		print("UI_TEST fail teleporttest plaza from stealth ok=", got_plaza2, " stage=", current_stage, " loc=", _town_loc)
		ok = false
	if _stealth_active or (stealth != null and stealth.active) or stealth_hud.visible or not _night_patrols.is_empty():
		print("UI_TEST fail teleporttest stealth residue active=", _stealth_active, " st=", stealth.active if stealth != null else "?", " hud=", stealth_hud.visible, " patrols=", _night_patrols.size())
		ok = false
	if _teleporting:
		print("UI_TEST fail teleporttest _teleporting stuck true")
		ok = false
	dialogue.auto_play = orig_auto
	GameState.reset()
	TimeSystem.reset()
	print("UI_TEST teleporttest ", "OK" if ok else "FAIL")


## 调试菜单自检（--ui-test=debugtest）
##  - 主菜单 debug：章节 / 跳到星期六 / 跳到星期日 / 无限金钱 / 无限血量 按钮；无「跳过当前日期」
##  - 无限金钱 / 无限血量：开启即时生效（扣钱不减少、受伤为 0）；开始新游戏/重置后仍生效
##  - 主菜单「跳到星期六」→ 2009-03-07（校历周六为上学日，进入 3D 清晨家）
##  - 游戏内设置「调试」：同一套 DebugMenu（界面一致）+ 跳过当前日期（+1/+2）与当前日期
##  - 跳过 +1 → 3/8 妇女节关键日剧情；再跳过 +2 → 3/10 普通上学日 3D；跳到星期日 → 3/15 自由周日（临江地图 town 选项可用）
##  - 游戏内章节直达（重置到指定章节起点）；测试结束恢复 Settings 作弊开关原值
func _debug_debug_menu_test() -> void:
	var ok := true
	var orig_money := Settings.debug_infinite_money
	var orig_hp := Settings.debug_infinite_hp
	var orig_auto := dialogue.auto_play
	dialogue.auto_play = true
	_on_debug_cheat_toggled("money", false)
	_on_debug_cheat_toggled("hp", false)
	show_title()
	await _wait(0.5)
	if title_menu == null:
		print("UI_TEST fail debugtest title menu missing")
		ok = false
	else:
		if not title_menu.is_debug_open():
			title_menu._debug_open = true
			title_menu._build_ui()
			await _wait(0.15)
		if not title_menu.is_debug_open() or title_menu._debug_menu == null:
			print("UI_TEST fail debugtest title debug open")
			ok = false
		else:
			var dm := title_menu._debug_menu
			for bn in ["Btn_Chapter0", "Btn_Chapter5", "Btn_Saturday", "Btn_Sunday", "Btn_Teleport", "Btn_Money", "Btn_Hp", "Btn_Close"]:
				if dm.find_child(bn, true, false) == null:
					print("UI_TEST fail debugtest title missing ", bn)
					ok = false
			if dm.find_child("Btn_Skip1", true, false) != null:
				print("UI_TEST fail debugtest title should not have skip buttons")
				ok = false
			if dm.find_child("Btn_FloorUp", true, false) != null or dm.find_child("Btn_FloorDown", true, false) != null:
				print("UI_TEST fail debugtest title should not have dungeon floor buttons")
				ok = false
			if dm.find_child("Btn_FloorJump", true, false) != null or dm.find_child("Btn_Affection", true, false) != null:
				print("UI_TEST fail debugtest title should not have in-game floor jump/affection buttons")
				ok = false
			# 传送页：分类页 → 城镇列表（含广场）→ 逐级返回主调试页
			var tp_t := dm.find_child("Btn_Teleport", true, false) as Button
			if tp_t != null:
				tp_t.pressed.emit()
				await _wait(0.12)
				if dm.find_child("Btn_TpCat_town", true, false) == null or dm.find_child("Btn_TpCat_story", true, false) == null:
					print("UI_TEST fail debugtest teleport category page missing")
					ok = false
				else:
					(dm.find_child("Btn_TpCat_town", true, false) as Button).pressed.emit()
					await _wait(0.12)
					if dm.find_child("Btn_Tp_town_plaza", true, false) == null:
						print("UI_TEST fail debugtest teleport town list missing plaza")
						ok = false
					var back1 := dm.find_child("Btn_TpBack", true, false) as Button
					if back1 != null:
						back1.pressed.emit()
						await _wait(0.12)
					var back2 := dm.find_child("Btn_TpBack", true, false) as Button
					if back2 != null:
						back2.pressed.emit()
						await _wait(0.12)
					if dm.find_child("Btn_Saturday", true, false) == null:
						print("UI_TEST fail debugtest teleport back to main failed")
						ok = false
			var bm := dm.find_child("Btn_Money", true, false) as Button
			if bm != null:
				bm.pressed.emit()
				await _wait(0.1)
			var bh := title_menu._debug_menu.find_child("Btn_Hp", true, false) as Button
			if bh != null:
				bh.pressed.emit()
				await _wait(0.1)
			if not Settings.debug_infinite_money or not GameState.debug_infinite_money or GameState.currency < GameState.DEBUG_INFINITE_MONEY:
				print("UI_TEST fail debugtest infinite money toggle cur=", GameState.currency)
				ok = false
			if not Settings.debug_infinite_hp or not GameState.debug_infinite_hp:
				print("UI_TEST fail debugtest infinite hp toggle")
				ok = false
			var taken := GameState.damage_player(50)
			if taken != 0 or GameState.stat("hp") != GameState.stat("max_hp"):
				print("UI_TEST fail debugtest infinite hp damage taken=", taken, " hp=", GameState.stat("hp"))
				ok = false
			GameState.add_currency(-20)
			if GameState.currency < GameState.DEBUG_INFINITE_MONEY:
				print("UI_TEST fail debugtest infinite money spend cur=", GameState.currency)
				ok = false
			# 主菜单「跳到星期六」→ 2009-03-07（校历周六为上学日 → 3D 日常清晨家）
			var sat := title_menu._debug_menu.find_child("Btn_Saturday", true, false) as Button
			if sat != null:
				sat.pressed.emit()
			var got_sat := await _wait_until(func() -> bool:
				return _daily3d_active and _daily3d_date == "2009-03-07" and not busy, 8.0)
			if not got_sat or TimeSystem.date_str() != "2009-03-07" or current_stage != STAGE_HOME or _daily3d_phase != "home_morning":
				print("UI_TEST fail debugtest jump saturday ok=", got_sat, " date=", TimeSystem.date_str(), " stage=", current_stage, " phase=", _daily3d_phase)
				ok = false
			if not GameState.debug_infinite_money or GameState.currency < GameState.DEBUG_INFINITE_MONEY or not GameState.debug_infinite_hp:
				print("UI_TEST fail debugtest cheats after new state cur=", GameState.currency, " m=", GameState.debug_infinite_money, " h=", GameState.debug_infinite_hp)
				ok = false
	# 游戏内设置 → 调试子菜单
	await _wait(0.2)
	_open_debug_panel_for_test()
	await _wait(0.2)
	if settings_panel == null or not settings_panel.is_open() or not settings_panel.is_debug_open() or settings_panel._debug_menu == null:
		print("UI_TEST fail debugtest settings debug open")
		ok = false
	else:
		var sdm := settings_panel._debug_menu
		if not sdm.in_game or sdm.find_child("Btn_Skip1", true, false) == null or sdm.find_child("Btn_Skip2", true, false) == null or sdm.find_child("DebugDate", true, false) == null or sdm.find_child("Btn_Teleport", true, false) == null:
			print("UI_TEST fail debugtest settings debug buttons in_game=", sdm.in_game)
			ok = false
		if sdm.find_child("Btn_FloorUp", true, false) != null or sdm.find_child("Btn_FloorDown", true, false) != null:
			print("UI_TEST fail debugtest settings debug floor buttons outside dungeon")
			ok = false
		if sdm.find_child("Btn_FloorJump", true, false) == null or sdm.find_child("Btn_Affection", true, false) == null:
			print("UI_TEST fail debugtest settings debug missing floor jump/affection button")
			ok = false
		else:
			# 好感度拉满页：点击苏晴 → 100，页面刷新；返回主调试页
			var old_aff := GameState.aff_value("su_qing")
			(sdm.find_child("Btn_Affection", true, false) as Button).pressed.emit()
			await _wait(0.15)
			var b_aff := settings_panel._debug_menu.find_child("Btn_Aff_su_qing", true, false) as Button
			if b_aff == null or settings_panel._debug_menu.find_child("Btn_AffAll", true, false) == null:
				print("UI_TEST fail debugtest affection page buttons missing")
				ok = false
			else:
				b_aff.pressed.emit()
				await _wait(0.15)
				if GameState.aff_value("su_qing") != 100:
					print("UI_TEST fail debugtest affection max value=", GameState.aff_value("su_qing"))
					ok = false
				var b_aff2 := settings_panel._debug_menu.find_child("Btn_Aff_su_qing", true, false) as Button
				if b_aff2 == null or not b_aff2.text.contains("100"):
					print("UI_TEST fail debugtest affection page not refreshed text=", (b_aff2.text if b_aff2 != null else "?"))
					ok = false
			var ab := settings_panel._debug_menu.find_child("Btn_AffBack", true, false) as Button
			if ab == null:
				print("UI_TEST fail debugtest affection back button missing")
				ok = false
			else:
				ab.pressed.emit()
				await _wait(0.15)
				if settings_panel._debug_menu.find_child("Btn_Skip1", true, false) == null:
					print("UI_TEST fail debugtest affection back to main failed")
					ok = false
			GameState.set_affection("su_qing", old_aff)
		# 跳过 +1 → 3/8 关键日（妇女节 c2_02）
		var sk1 := sdm.find_child("Btn_Skip1", true, false) as Button
		if sk1 != null:
			sk1.pressed.emit()
		var got_308 := await _wait_until(func() -> bool:
			return TimeSystem.date_str() == "2009-03-08" and current_stage == STAGE_STORY, 8.0)
		if not got_308 or story == null or not story.active:
			print("UI_TEST fail debugtest skip+1 ok=", got_308, " date=", TimeSystem.date_str(), " stage=", current_stage)
			ok = false
		if settings_panel.is_open() or _active_panel != "":
			print("UI_TEST fail debugtest settings still open after skip")
			ok = false
		await _wait_until(func() -> bool: return not busy, 6.0)
		_open_debug_panel_for_test()
		await _wait(0.2)
		if settings_panel._debug_menu == null:
			print("UI_TEST fail debugtest debug menu reopen (3/8)")
			ok = false
		else:
			var sk2 := settings_panel._debug_menu.find_child("Btn_Skip2", true, false) as Button
			if sk2 != null:
				sk2.pressed.emit()
			var got_310 := await _wait_until(func() -> bool:
				return _daily3d_active and _daily3d_date == "2009-03-10" and not busy, 8.0)
			if not got_310 or TimeSystem.date_str() != "2009-03-10" or current_stage != STAGE_HOME or _daily3d_phase != "home_morning":
				print("UI_TEST fail debugtest skip+2 ok=", got_310, " date=", TimeSystem.date_str(), " stage=", current_stage, " phase=", _daily3d_phase)
				ok = false
			if story != null and story.active:
				print("UI_TEST fail debugtest story still active after skip")
				ok = false
		await _wait(0.2)
		_open_debug_panel_for_test()
		await _wait(0.2)
		if settings_panel._debug_menu == null:
			print("UI_TEST fail debugtest debug menu reopen (3/10)")
			ok = false
		else:
			# 跳到星期日 → 3/15 第一个非关键周日（自由活动；临江地图 town 选项可用）
			var sun := settings_panel._debug_menu.find_child("Btn_Sunday", true, false) as Button
			if sun != null:
				sun.pressed.emit()
			var got_315 := await _wait_until(func() -> bool:
				return _daily3d_active and _daily3d_date == "2009-03-15" and not busy, 8.0)
			if not got_315 or TimeSystem.date_str() != "2009-03-15" or _daily3d_phase != "weekend_morning" or TimeSystem.weekday() != 7:
				print("UI_TEST fail debugtest jump sunday ok=", got_315, " date=", TimeSystem.date_str(), " phase=", _daily3d_phase, " wd=", TimeSystem.weekday())
				ok = false
			var has_town := false
			if daily_loop != null:
				for s in daily_loop.slots_for_date("2009-03-15"):
					if s is Dictionary and str((s as Dictionary).get("id", "")) == "after_school":
						for ch in (s as Dictionary).get("choices", []):
							if ch is Dictionary and bool((ch as Dictionary).get("town", false)):
								has_town = true
			if not has_town:
				print("UI_TEST fail debugtest 3/15 town option missing")
				ok = false
			# 调试「跳转到指定楼层」：1–200 选择面板 → 第 15 层调试地牢
			await _wait(0.2)
			_open_debug_panel_for_test()
			await _wait(0.2)
			if settings_panel._debug_menu == null or settings_panel._debug_menu.find_child("Btn_FloorJump", true, false) == null:
				print("UI_TEST fail debugtest floor jump button missing (2)")
				ok = false
			else:
				(settings_panel._debug_menu.find_child("Btn_FloorJump", true, false) as Button).pressed.emit()
				var fp_ok := await _wait_until(func() -> bool: return floor_select_panel.is_open(), 3.0)
				if not fp_ok:
					print("UI_TEST fail debugtest floor select panel not open")
					ok = false
				else:
					var dfg := floor_select_panel.find_child("FloorGrid", true, false)
					if dfg == null or dfg.get_child_count() != 200 or floor_select_panel.find_child("Btn_Floor_200", true, false) == null:
						print("UI_TEST fail debugtest floor select grid count=", (dfg.get_child_count() if dfg != null else -1))
						ok = false
					var fb15 := floor_select_panel.find_child("Btn_Floor_15", true, false) as Button
					if fb15 == null:
						print("UI_TEST fail debugtest floor select 15 missing")
						ok = false
					else:
						fb15.pressed.emit()
					var f15_ok := await _wait_until(func() -> bool: return current_stage == STAGE_DUNGEON and _dungeon_active and _dungeon_floor == 15 and _dungeon_context == "debug" and not busy and player != null and not player.locked, 60.0)
					if not f15_ok or floor_select_panel.is_open() or settings_panel.is_open():
						print("UI_TEST fail debugtest floor jump 15 ok=", f15_ok, " floor=", _dungeon_floor, " ctx=", _dungeon_context, " panel=", floor_select_panel.is_open(), " settings=", settings_panel.is_open())
						ok = false
			# 游戏内章节直达：第一章（重置到 3/2 新队长第一天）
			await _wait(0.25)
			_open_debug_panel_for_test()
			await _wait(0.2)
			if settings_panel._debug_menu != null:
				var ch2 := settings_panel._debug_menu.find_child("Btn_Chapter3", true, false) as Button
				if ch2 != null:
					ch2.pressed.emit()
				await _wait(1.2)
				if TimeSystem.date_str() != "2009-03-02" or _daily3d_active or current_stage == STAGE_TITLE:
					print("UI_TEST fail debugtest in-game chapter date=", TimeSystem.date_str(), " daily3d=", _daily3d_active, " stage=", current_stage)
					ok = false
	# 恢复作弊开关原值
	Settings.set_debug_cheat("money", orig_money)
	Settings.set_debug_cheat("hp", orig_hp)
	GameState.sync_debug_cheats()
	_refresh_debug_menus()
	GameState.reset()
	dialogue.auto_play = orig_auto
	if Settings.debug_infinite_money != orig_money or Settings.debug_infinite_hp != orig_hp:
		print("UI_TEST fail debugtest restore cheats")
		ok = false
	print("UI_TEST debugtest ", "OK" if ok else "FAIL")


## 截图辅助（配 --shot= --frames=N；不退出由截图流程退出）
func _debug_v26_shot(kind: String) -> void:
	await _wait(0.3)
	if kind == "v26shot_floor":
		floor_select_panel.open(15, Loc.t("ui.floor_select.hall_title"), Loc.tf("ui.floor_select.hall_hint_fmt", {"max": 15}), 7)
	else:
		GameState.reset()
		GameState.add_parent_affection("su_qing", 5)


## 调试自测（v2.6）：走廊学生称呼 / 第一天同学名字隐藏 / 好感度提升提示 / 季节服装解析
func _debug_v26_test() -> void:
	var ok := true
	dialogue.auto_play = true
	# 1) 学校走廊 9 个学生 NPC：非真实姓名、有特点、中英与 i18n 一致
	var old_names := ["陈昊", "周凯", "吴磊", "许知微", "苏小雅", "刘强", "沈北", "阿哲", "何乐"]
	var seen := {}
	for nid in ["npc_school_food", "npc_school_gamer", "npc_school_complainer", "npc_school_reader", "npc_school_art", "npc_school_sports", "npc_school_music", "npc_school_anime", "npc_school_club"]:
		var d := NpcDialogueDB.def(nid)
		if d.is_empty():
			print("UI_TEST fail v26test missing npc def ", nid)
			ok = false
			continue
		var nm := DialogueDB.char_name(nid)
		if nm == "" or old_names.has(nm) or seen.has(nm):
			print("UI_TEST fail v26test bad alias ", nid, " = ", nm)
			ok = false
		seen[nm] = true
		var raw_name := str(d.get("name", ""))
		var raw_en := str(d.get("name_en", ""))
		if Loc.locale == "zh_CN":
			if raw_name != nm:
				print("UI_TEST fail v26test zh mismatch ", nid, " raw=", raw_name, " i18n=", nm)
				ok = false
		else:
			if raw_en != nm:
				print("UI_TEST fail v26test en mismatch ", nid, " raw=", raw_en, " i18n=", nm)
				ok = false
	if DialogueDB.char_name("npc_teacher_zhou") != Loc.t("char.npc_teacher_zhou.name"):
		print("UI_TEST fail v26test teacher name changed")
		ok = false
	# 2) 第一天教室：没对话过的同学不显示真名（提示 + 对白名牌都显示「同班同学」）
	GameState.reset()
	TimeSystem.reset()
	current_stage = STAGE_SCHOOL
	day = 1
	_evening_study_active = false
	var alias_txt := Loc.t("ui.hud.unknown_classmate")
	if _npc_display_name("xia_zhi") != alias_txt or _npc_display_name("gu_qinglan") != alias_txt or _npc_display_name("zhou_hang") != alias_txt:
		print("UI_TEST fail v26test day1 prompt names not hidden: ", _npc_display_name("xia_zhi"), "/", _npc_display_name("gu_qinglan"), "/", _npc_display_name("zhou_hang"))
		ok = false
	if _npc_display_name("chen_li") != DialogueDB.char_name("chen_li"):
		print("UI_TEST fail v26test day1 teacher prompt hidden")
		ok = false
	var als := _dialogue_speaker_aliases()
	if str(als.get("xia_zhi", "")) != alias_txt or str(als.get("gu_qinglan", "")) != alias_txt or str(als.get("zhou_hang", "")) != alias_txt or als.has("chen_li"):
		print("UI_TEST fail v26test day1 speaker alias map=", als)
		ok = false
	dialogue.speaker_alias = als
	dialogue.play_lines([{"speaker": "xia_zhi", "text": "x"}], "__v26_alias")
	await _wait(0.05)
	if dialogue._name_label.text != alias_txt:
		print("UI_TEST fail v26test day1 dialogue name label=", dialogue._name_label.text)
		ok = false
	dialogue.cancel(true)
	await _wait(0.1)
	GameState.add_talk("xia_zhi")
	if _npc_display_name("xia_zhi") != DialogueDB.char_name("xia_zhi"):
		print("UI_TEST fail v26test talked name still hidden")
		ok = false
	als = _dialogue_speaker_aliases()
	if als.has("xia_zhi") or not als.has("gu_qinglan"):
		print("UI_TEST fail v26test alias after talk=", als)
		ok = false
	dialogue.speaker_alias = {}
	# 3) 好感度提高提示：实际上升才显示、文本正确、批量准备/下降不显示
	GameState.reset()
	GameState.suppress_affection_notify = true
	GameState.add_parent_affection("su_qing", 10)
	GameState.suppress_affection_notify = false
	await _wait(0.1)
	if affection_toast.is_showing():
		print("UI_TEST fail v26test suppressed affection still toasted")
		ok = false
	affection_toast.clear_all()
	var before := GameState.aff_value("su_qing")
	GameState.add_parent_affection("su_qing", 5)
	await _wait(0.1)
	var want := Loc.tf("ui.affection.up_fmt", {"name": Loc.char_name("su_qing"), "n": 5, "value": GameState.aff_value("su_qing")})
	var tl := affection_toast.find_child("ToastLabel", true, false) as Label
	if not affection_toast.is_showing() or tl == null or tl.text != want:
		print("UI_TEST fail v26test affection toast showing=", affection_toast.is_showing(), " text=", (tl.text if tl != null else "?"), " want=", want)
		ok = false
	if GameState.aff_value("su_qing") != before + 5:
		print("UI_TEST fail v26test affection value=", GameState.aff_value("su_qing"), " before=", before)
		ok = false
	affection_toast.clear_all()
	GameState.set_affection("shen_yan", 20)
	await _wait(0.05)
	affection_toast.clear_all()
	GameState.set_affection("shen_yan", 10)
	await _wait(0.05)
	if affection_toast.is_showing():
		print("UI_TEST fail v26test affection decrease toasted")
		ok = false
	affection_toast.clear_all()
	# 4) 季节服装解析：6–10 月夏装、其余冬装
	if SeasonOutfit.season_for_month(5) != "winter" or SeasonOutfit.season_for_month(6) != "summer" or SeasonOutfit.season_for_month(10) != "summer" or SeasonOutfit.season_for_month(11) != "winter":
		print("UI_TEST fail v26test season_for_month")
		ok = false
	if SeasonOutfit.season_for_date("2009-05-31") != "winter" or SeasonOutfit.season_for_date("2009-06-01") != "summer" or SeasonOutfit.season_for_date("2009-10-31") != "summer" or SeasonOutfit.season_for_date("2009-11-01") != "winter":
		print("UI_TEST fail v26test season_for_date")
		ok = false
	TimeSystem.begin("2009-07-01", "morning")
	if SeasonOutfit.current_season() != "summer":
		print("UI_TEST fail v26test current_season summer")
		ok = false
	var summer_lz := GameState.char_model_path("lin_zhou")
	var summer_zh := GameState.char_model_path("zhou_hang")
	if not summer_lz.ends_with("/lin_zhou_summer.glb"):
		print("UI_TEST fail v26test summer lin_zhou path=", summer_lz)
		ok = false
	if not summer_zh.ends_with("/student_c_summer.glb"):
		print("UI_TEST fail v26test summer zhou_hang path=", summer_zh)
		ok = false
	TimeSystem.begin("2009-03-02", "morning")
	if SeasonOutfit.current_season() != "winter":
		print("UI_TEST fail v26test current_season winter")
		ok = false
	var winter_lz := GameState.char_model_path("lin_zhou")
	if not winter_lz.ends_with("/lin_zhou_winter.glb"):
		print("UI_TEST fail v26test winter lin_zhou path=", winter_lz)
		ok = false
	if SeasonOutfit.resolve_model_id("gu_qinglan", "summer") != "gu_qinglan_summer" or SeasonOutfit.resolve_model_id("gu_qinglan", "winter") != "gu_qinglan_winter":
		print("UI_TEST fail v26test stage base resolve_model_id")
		ok = false
	if not ResourceLoader.exists("res://assets/models/characters/lin_zhou_summer.glb") or not ResourceLoader.exists("res://assets/models/characters/lin_zhou_winter.glb"):
		print("UI_TEST fail v26test seasonal glb missing")
		ok = false
	GameState.reset()
	TimeSystem.reset()
	current_stage = STAGE_TITLE
	dialogue.auto_play = false
	print("UI_TEST v26test ", "OK" if ok else "FAIL")


## 调试自测（v2.7）：好感 10 级 rank / 今日契合 / 日程总表 / 楼层类型 / 战斗弱点与破防 / 存档摘要 / 面板 ESC 与确认框
func _debug_v27_test() -> void:
	var ok := true
	dialogue.auto_play = false
	GameState.suppress_affection_notify = true
	GameState.reset()
	TimeSystem.reset()
	# ---- A. 好感 10 级 / 战斗加成等价 / 升级信号 / 今日契合 ----
	for pair in [[0, 1], [9, 1], [10, 2], [19, 2], [20, 3], [29, 3], [30, 4], [39, 4], [40, 5], [49, 5], [50, 6], [59, 6], [60, 7], [69, 7], [70, 8], [79, 8], [80, 9], [99, 9], [100, 10]]:
		if GameState.aff_rank_for_value(int(pair[0])) != int(pair[1]):
			print("UI_TEST fail v27test aff rank value=", pair[0], " got=", GameState.aff_rank_for_value(int(pair[0])), " want=", pair[1])
			ok = false
	var expect_bonus := [{"atk": 0, "def": 0}, {"atk": 5, "def": 0}, {"atk": 10, "def": 0}, {"atk": 10, "def": 5}, {"atk": 15, "def": 10}]
	for v in [0, 9, 10, 20, 30, 40, 50, 60, 70, 80, 100]:
		GameState.set_affection("xia_zhi", int(v))
		var old_tier := clampi(1 + int(int(v) / 20), 1, 5) - 1
		var got_b := GameState.aff_bonus("xia_zhi")
		if got_b != expect_bonus[old_tier]:
			print("UI_TEST fail v27test aff bonus v=", v, " got=", got_b, " want=", expect_bonus[old_tier])
			ok = false
	GameState.set_affection("xia_zhi", 55)
	var pr := GameState.aff_rank_progress("xia_zhi")
	if int(pr.get("rank", 0)) != 6 or int(pr.get("cur_threshold", 0)) != 50 or int(pr.get("next_threshold", 0)) != 60 or str(GameState.aff_rank_name_key("xia_zhi")) != "aff.rank.6" or absf(float(pr.get("pct", 0.0)) - 0.5) > 0.01:
		print("UI_TEST fail v27test aff progress=", pr, " key=", GameState.aff_rank_name_key("xia_zhi"))
		ok = false
	# 升级信号：只升不降、跨档一次、suppress 压制、from_dict 不触发
	var rank_events: Array = []
	var on_rank_up := func(id: String, nr: int, orank: int) -> void:
		rank_events.append([id, nr, orank])
	GameState.affection_rank_up.connect(on_rank_up)
	GameState.suppress_affection_notify = false
	GameState.set_affection("xia_zhi", 9)
	GameState.add_affection("xia_zhi", 1)   # 9 → 10：rank 1 → 2（一次）
	if rank_events.size() != 1 or str(rank_events[0][0]) != "xia_zhi" or int(rank_events[0][1]) != 2 or int(rank_events[0][2]) != 1:
		print("UI_TEST fail v27test rank up events=", rank_events)
		ok = false
	rank_events.clear()
	GameState.set_affection("xia_zhi", 55)  # 10 → 55：rank 2 → 6（只发一次）
	if rank_events.size() != 1 or int(rank_events[0][1]) != 6 or int(rank_events[0][2]) != 2:
		print("UI_TEST fail v27test big rank up events=", rank_events)
		ok = false
	rank_events.clear()
	GameState.set_affection("xia_zhi", 48)  # 55 → 48：rank 6 → 5（下降不发）
	GameState.add_affection("xia_zhi", -1)
	if rank_events.size() != 0:
		print("UI_TEST fail v27test decrease emitted rank up=", rank_events)
		ok = false
	GameState.from_dict(GameState.to_dict())
	if rank_events.size() != 0:
		print("UI_TEST fail v27test from_dict emitted rank up=", rank_events)
		ok = false
	GameState.suppress_affection_notify = true
	GameState.affection_rank_up.disconnect(on_rank_up)
	# 关系升级卡片
	affection_toast.clear_all()
	affection_toast.push_rank_up("xia_zhi", 6)
	await _wait(0.25)
	var rp := affection_toast.find_child("RankPanel", true, false) as Control
	var rl := affection_toast.find_child("RankLabel", true, false) as Label
	var want_rank_txt := Loc.tf("ui.affection.rank_up_fmt", {"name": Loc.char_name("xia_zhi"), "rank": Loc.t("aff.rank.6")})
	if rp == null or not rp.visible or rl == null or rl.text != want_rank_txt:
		print("UI_TEST fail v27test rank toast panel=", (rp != null), " vis=", (rp.visible if rp != null else false), " text=", (rl.text if rl != null else "?"), " want=", want_rank_txt)
		ok = false
	affection_toast.clear_all()
	# 今日契合：周一顾清岚 / 周二夏栀 / 周三周航 / 周四沈砚 / 周日周航
	if GameState.affection_focus_for_date("2009-03-01") != "zhou_hang" or GameState.affection_focus_for_date("2009-03-02") != "gu_qinglan" or GameState.affection_focus_for_date("2009-03-03") != "xia_zhi" or GameState.affection_focus_for_date("2009-03-04") != "zhou_hang" or GameState.affection_focus_for_date("2009-03-05") != "shen_yan":
		print("UI_TEST fail v27test focus map 3/1..3/5=", GameState.affection_focus_for_date("2009-03-01"), "/", GameState.affection_focus_for_date("2009-03-02"), "/", GameState.affection_focus_for_date("2009-03-03"), "/", GameState.affection_focus_for_date("2009-03-04"), "/", GameState.affection_focus_for_date("2009-03-05"))
		ok = false
	if absf(GameState.affection_boost_mul("xia_zhi", "2009-03-03") - 1.5) > 0.001 or absf(GameState.affection_boost_mul("xia_zhi", "2009-03-02") - 1.0) > 0.001 or absf(GameState.affection_boost_mul("su_qing", "2009-03-03") - 1.0) > 0.001:
		print("UI_TEST fail v27test boost mul")
		ok = false
	GameState.set_affection("xia_zhi", 10)
	var gained := GameState.add_affection_daily("xia_zhi", 1, "2009-03-03")
	if gained != 2 or GameState.aff_value("xia_zhi") != 12:
		print("UI_TEST fail v27test add_affection_daily focus gained=", gained, " val=", GameState.aff_value("xia_zhi"))
		ok = false
	GameState.set_affection("xia_zhi", 10)
	gained = GameState.add_affection_daily("xia_zhi", 1, "2009-03-02")
	if gained != 1 or GameState.aff_value("xia_zhi") != 11:
		print("UI_TEST fail v27test add_affection_daily non-focus gained=", gained, " val=", GameState.aff_value("xia_zhi"))
		ok = false
	GameState.set_affection("su_qing", 50)
	GameState.add_affection_daily("su_qing", 1, "2009-03-03")
	if GameState.aff_value("su_qing") != 51:
		print("UI_TEST fail v27test add_affection_daily parent=", GameState.aff_value("su_qing"))
		ok = false
	TimeSystem.begin("2009-03-03", "morning")
	GameState.set_affection("xia_zhi", 10)
	GameState.apply_effect({"affection_daily": {"xia_zhi": 1}})
	if GameState.aff_value("xia_zhi") != 12:
		print("UI_TEST fail v27test affection_daily effect=", GameState.aff_value("xia_zhi"))
		ok = false
	GameState.set_affection("xia_zhi", 55)
	if not StoryCond.check({"aff_rank_gte": {"xia_zhi": 6}}) or StoryCond.check({"aff_rank_gte": {"xia_zhi": 7}}):
		print("UI_TEST fail v27test StoryCond aff_rank_gte")
		ok = false
	GameState.set_affection("xia_zhi", 49)
	if not StoryCond.check({"aff_rank_lt": {"xia_zhi": 6}}):
		print("UI_TEST fail v27test StoryCond aff_rank_lt")
		ok = false
	GameState.reset()
	var fp := DateEvents.friend_events_progress("xia_zhi")
	if int(fp.get("done", -1)) != 0 or int(fp.get("total", 0)) != 3 or str(fp.get("next_id", "")) != "fe_xz_1":
		print("UI_TEST fail v27test friend progress0=", fp)
		ok = false
	GameState.set_flag("fe_xz_1_done", true)
	fp = DateEvents.friend_events_progress("xia_zhi")
	if int(fp.get("done", -1)) != 1 or str(fp.get("next_id", "")) != "fe_xz_2":
		print("UI_TEST fail v27test friend progress1=", fp)
		ok = false
	GameState.reset()

	# ---- B. 日程总表 SchedulePlan ----
	GameState.suppress_affection_notify = true
	var p033 := SchedulePlan.day_plan("2009-03-03")
	if str(p033.get("date", "")) != "2009-03-03" or int(p033.get("weekday", 0)) != 2 or str(p033.get("day_kind", "")) != "school" or str(p033.get("focus_id", "")) != "xia_zhi" or str(p033.get("night_mod", "")) != NightModifier.roll_for_date("2009-03-03") or str(p033.get("weather_id", "")) != DailyVariation.weather_id("2009-03-03"):
		print("UI_TEST fail v27test schedule 3/3 plan=", p033)
		ok = false
	var p032 := SchedulePlan.day_plan("2009-03-02")
	if not bool(p032.get("is_key_day", false)) or str(p032.get("key_day_id", "")) == "" or str(p032.get("title", "")) == "" or str(p032.get("focus_id", "")) != "gu_qinglan":
		print("UI_TEST fail v27test schedule 3/2 keyday=", p032)
		ok = false
	# night_brief 只读：不提前清零/改写爬塔计数
	GameState.mirror_climb_date = "1999-01-01"
	GameState.mirror_climb_count = 7
	var nb0 := SchedulePlan.night_brief("2009-03-03")
	if int(nb0.get("climb_used", -1)) != 0 or int(nb0.get("climb_limit", 0)) != 20 or int(nb0.get("remaining", -1)) != 20 or str(GameState.mirror_climb_date) != "1999-01-01" or int(GameState.mirror_climb_count) != 7:
		print("UI_TEST fail v27test night_brief readonly=", nb0, " climb_date=", GameState.mirror_climb_date, " count=", GameState.mirror_climb_count)
		ok = false
	GameState.mirror_climb_date = "2009-03-03"
	GameState.mirror_climb_count = 3
	var nb1 := SchedulePlan.night_brief("2009-03-03")
	if int(nb1.get("climb_used", -1)) != 3 or int(nb1.get("remaining", -1)) != 17 or str(nb1.get("sleep_grade", "")) == "":
		print("UI_TEST fail v27test night_brief used=", nb1)
		ok = false
	GameState.mirror_climb_date = ""
	GameState.mirror_climb_count = 0
	var yl := SchedulePlan.yearbook_lines("2009-03-15")
	if yl.is_empty() or str(yl[0]).contains("⟦"):
		print("UI_TEST fail v27test yearbook_lines=", yl)
		ok = false
	if SchedulePlan.format_plan(p033, "zh_CN").contains("⟦") or not SchedulePlan.format_plan(p033, "zh_CN").contains("今日契合") or SchedulePlan.format_plan(p033, "en").contains("⟦") or not SchedulePlan.format_plan(p033, "en").contains("Today's focus"):
		print("UI_TEST fail v27test format_plan")
		ok = false
	if not SchedulePlan.day_tag_text("2009-05-24", "zh_CN").contains("关键日"):
		print("UI_TEST fail v27test day_tag_text=", SchedulePlan.day_tag_text("2009-05-24", "zh_CN"))
		ok = false
	# 临江年鉴 UI：2009-03-15 前可点选，详情含日程附加行
	TimeSystem.begin("2009-03-15", "morning")
	collection_panel.open("yearbook")
	await _wait(0.15)
	if not collection_panel.is_open() or collection_panel.find_child("YearDetailSchedule", true, false) == null:
		print("UI_TEST fail v27test yearbook panel/schedule label")
		ok = false
	collection_panel.select_date("2009-03-15")
	await _wait(0.05)
	if not collection_panel.is_open():
		ok = false
	collection_panel.close()
	await _wait(0.05)

	# ---- C. 地牢楼层类型 ----
	var floors_raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/mirror_floors.json"))
	var kind_counts := {}
	var bad_kind := false
	if not (floors_raw is Dictionary):
		print("UI_TEST fail v27test mirror_floors parse")
		ok = false
	else:
		var floors_arr: Array = (floors_raw as Dictionary).get("floors", [])
		if floors_arr.size() != 200:
			print("UI_TEST fail v27test floors=", floors_arr.size())
			ok = false
		for fv in floors_arr:
			if not (fv is Dictionary):
				continue
			var fd: Dictionary = fv
			var fn := int(fd.get("floor", 0))
			var fk := str(fd.get("kind", ""))
			if not DungeonFloorKind.is_valid(fk):
				bad_kind = true
			kind_counts[fk] = int(kind_counts.get(fk, 0)) + 1
			if fn <= 4 and fk != "normal":
				bad_kind = true
			if bool(fd.get("is_boss", false)) and fk != "boss":
				bad_kind = true
			if fk == "boss" and not bool(fd.get("is_boss", false)):
				bad_kind = true
			if fk == "elite":
				var ec := 0
				for rv in fd.get("rooms", []):
					if rv is Dictionary and str((rv as Dictionary).get("type", "")) == "elite":
						ec += 1
				if ec != 1:
					bad_kind = true
	if bad_kind or int(kind_counts.get("boss", 0)) != 40 or int(kind_counts.get("normal", 0)) < 80 or int(kind_counts.get("treasure", 0)) < 5 or int(kind_counts.get("horde", 0)) < 5 or int(kind_counts.get("elite", 0)) < 5 or int(kind_counts.get("rare", 0)) < 5:
		print("UI_TEST fail v27test floor kinds bad=", bad_kind, " counts=", kind_counts)
		ok = false
	if DungeonFloorKind.extra_monsters("horde", "combat") != 1 or DungeonFloorKind.extra_monsters("horde", "elite") != 1 or DungeonFloorKind.extra_monsters("elite", "elite") != 1 or DungeonFloorKind.extra_monsters("elite", "combat") != 0 or DungeonFloorKind.extra_monsters("boss", "boss") != 0:
		print("UI_TEST fail v27test floor kind extra_monsters")
		ok = false
	var rm_list := DungeonFloorKind.runtime_monster_list("horde", "combat", ["mirror_shard", "shadow_hand"])
	if rm_list.size() != 3 or rm_list.size() > DungeonFloorKind.MAX_RUNTIME_MONSTERS:
		print("UI_TEST fail v27test runtime_monster_list=", rm_list)
		ok = false
	if absf(DungeonFloorKind.coin_mult("horde", "combat") - 1.2) > 0.001 or absf(DungeonFloorKind.coin_mult("elite", "elite") - 1.5) > 0.001 or absf(DungeonFloorKind.coin_mult("boss", "boss") - 1.0) > 0.001 or absf(DungeonFloorKind.chest_coin_mult("treasure") - 1.5) > 0.001 or absf(DungeonFloorKind.chest_xp_mult("treasure") - 1.5) > 0.001:
		print("UI_TEST fail v27test floor kind mults")
		ok = false
	if int(DungeonFloorKind.chest_extra_items("treasure").get("bandage", 0)) != 1 or int(DungeonFloorKind.chest_extra_items("normal").get("bandage", 0)) != 0 or DungeonFloorKind.discounted_price(100, "rare") != 80 or absf(DungeonFloorKind.rift_reward_mult("rare") - 1.5) > 0.001 or int((DungeonFloorKind.rest_bonus("rare").get("items", {}) as Dictionary).get("bandage", 0)) != 1:
		print("UI_TEST fail v27test floor kind rare/treasure helpers")
		ok = false
	action_hud.set_floor_label(19, "rare")
	var fl_txt := action_hud.floor_label_text()
	if not fl_txt.contains(Loc.t(DungeonFloorKind.label_key("rare"))) or action_hud.find_child("FloorLabel", true, false) == null:
		print("UI_TEST fail v27test hud floor label=", fl_txt)
		ok = false
	action_hud.set_floor_label(1, "normal")
	if action_hud.floor_label_text() != Loc.tf("dungeon.hud.floor_fmt", {"n": 1}):
		print("UI_TEST fail v27test hud normal label=", action_hud.floor_label_text())
		ok = false
	action_hud.clear_floor_label()
	floor_select_panel.open(21, Loc.t("ui.debug.floor_jump"), "", 19)
	await _wait(0.1)
	if not floor_select_panel.is_open() or floor_select_panel.find_child("KindTag_19", true, false) == null or floor_select_panel.find_child("KindTag_20", true, false) == null or floor_select_panel.find_child("KindTag_1", true, false) != null:
		print("UI_TEST fail v27test floor select kind tags")
		ok = false
	floor_select_panel.close()
	await _wait(0.05)

	# ---- D. 战斗弱点 / 耐性 / 破防 / AI 数据表 ----
	if GameState.monster_ids().size() < 14:
		print("UI_TEST fail v27test monster count=", GameState.monster_ids().size())
		ok = false
	for mid in GameState.monster_ids():
		var md: Dictionary = GameState.monster_def(str(mid))
		if str(md.get("weak_element", "")) == "" or int(md.get("break_hits", 0)) <= 0:
			print("UI_TEST fail v27test monster def fields id=", mid, " md=", md)
			ok = false
	var weapon_expected := {"iron_pipe": "blunt", "knife": "slash", "machete": "slash", "axe": "slash", "sword": "slash", "spear": "thunder", "pistol": "pierce", "shotgun": "pierce", "ak47": "pierce", "sniper": "pierce", "cracked_mirror": "slash", "frost_line": "ice", "orange_flame": "fire", "raven": "dark", "gui_mirror": "light"}
	for wid in weapon_expected.keys():
		if str(GameState.weapon_def(str(wid)).get("element", "")) != str(weapon_expected[wid]):
			print("UI_TEST fail v27test weapon element id=", wid, " got=", GameState.weapon_def(str(wid)).get("element", ""), " want=", weapon_expected[wid])
			ok = false
	var c := ActionCombat.new()
	c.name = "V27TestCombat"
	c._font = load("res://assets/fonts/fusion-pixel-12px-zh_hans.woff2")
	c.bounds = Rect2(-8.0, -8.0, 16.0, 16.0)
	add_child(c)
	c._ensure_enemy_kinds()
	if c.ENEMY_KINDS.size() < 14 or not bool((c.ENEMY_KINDS["reflection_linzhou"] as Dictionary).get("blink", false)) or not ((c.ENEMY_KINDS["mirror_shard"] as Dictionary).get("intents", []) is Array) or ((c.ENEMY_KINDS["mirror_shard"] as Dictionary).get("intents", []) as Array).is_empty():
		print("UI_TEST fail v27test monster_ai table keys=", c.ENEMY_KINDS.size())
		ok = false
	# 弱点 ×1.5 / 无耐性
	c.spawn_enemy_kind(Vector3(0.0, 0.0, 0.0), "mirror_shard")
	var e1: Dictionary = c._enemies[c._enemies.size() - 1]
	if str(e1.get("weak_element", "")) != "slash" or str(e1.get("resist_element", "")) != "" or int(e1.get("break_hits", 0)) != 2:
		print("UI_TEST fail v27test mirror_shard fields=", e1.get("weak_element"), "/", e1.get("resist_element"), "/", e1.get("break_hits"))
		ok = false
	var hp1 := float(e1.hp)
	c._damage_enemy(e1, 10.0, Vector3.FORWARD, "player", "slash")
	if absf((hp1 - float(e1.hp)) - 15.0) > 0.01:
		print("UI_TEST fail v27test weak dmg delta=", hp1 - float(e1.hp))
		ok = false
	hp1 = float(e1.hp)
	c._damage_enemy(e1, 10.0, Vector3.FORWARD, "player", "blunt")
	if absf((hp1 - float(e1.hp)) - 10.0) > 0.01:
		print("UI_TEST fail v27test neutral dmg delta=", hp1 - float(e1.hp))
		ok = false
	# 耐性 ×0.6 / 弱点火 ×1.5
	c.spawn_enemy_kind(Vector3(1.0, 0.0, 0.0), "shadow_hand")
	var e2: Dictionary = c._enemies[c._enemies.size() - 1]
	if str(e2.get("weak_element", "")) != "fire" or str(e2.get("resist_element", "")) != "slash":
		print("UI_TEST fail v27test shadow_hand fields=", e2.get("weak_element"), "/", e2.get("resist_element"))
		ok = false
	var hp2 := float(e2.hp)
	c._damage_enemy(e2, 10.0, Vector3.FORWARD, "player", "slash")
	if absf((hp2 - float(e2.hp)) - 6.0) > 0.01:
		print("UI_TEST fail v27test resist dmg delta=", hp2 - float(e2.hp))
		ok = false
	# 破防：shadow_hand（弱火，break_hits 2）
	c._damage_enemy(e2, 1.0, Vector3.FORWARD, "player", "fire")
	if bool(e2.get("broken", false)):
		print("UI_TEST fail v27test broke after 1 hit")
		ok = false
	c._damage_enemy(e2, 1.0, Vector3.FORWARD, "player", "fire")
	if not bool(e2.get("broken", false)) or str(e2.get("state", "")) != "stagger" or float(e2.get("broken_t", 0.0)) <= 0.0:
		print("UI_TEST fail v27test break not triggered broken=", e2.get("broken"), " state=", e2.get("state"), " t=", e2.get("broken_t"))
		ok = false
	var bm := e2.get("break_mark") as Label3D
	if bm == null or not bm.visible:
		print("UI_TEST fail v27test break mark not visible")
		ok = false
	var hp_broken := float(e2.hp)
	c._damage_enemy(e2, 1.0, Vector3.FORWARD, "player", "fire")
	# 破防中：1 × 弱点1.5 × 破防1.25 = 1.875
	if absf((hp_broken - float(e2.hp)) - 1.875) > 0.01:
		print("UI_TEST fail v27test broken dmg delta=", hp_broken - float(e2.hp))
		ok = false
	c._end_break(e2)
	var hp_after := float(e2.hp)
	c._damage_enemy(e2, 1.0, Vector3.FORWARD, "player", "fire")
	if bool(e2.get("broken", false)) or float(e2.get("break_immune_t", 0.0)) <= 5.0 or float(e2.get("break_count", 0)) != 0.0 or absf((hp_after - float(e2.hp)) - 1.5) > 0.01:
		print("UI_TEST fail v27test break immune broken=", e2.get("broken"), " immune=", e2.get("break_immune_t"), " count=", e2.get("break_count"), " delta=", hp_after - float(e2.hp))
		ok = false
	# 雷属性长枪（补齐弱雷怪的弱点触发方式）
	GameState.add_weapon("spear")
	GameState.equip_weapon("spear")
	c._load_weapon()
	if str(c.w_element) != "thunder":
		print("UI_TEST fail v27test spear w_element=", c.w_element)
		ok = false
	remove_child(c)
	c.queue_free()
	await _wait(0.05)

	# ---- E. 存档摘要扩展 + 游玩时长 ----
	if SaveSystem.format_playtime(0) != "00:00" or SaveSystem.format_playtime(754) != "12:34" or SaveSystem.format_playtime(3723) != "1:02:03" or SaveSystem.format_playtime(-5) != "00:00":
		print("UI_TEST fail v27test format_playtime=", SaveSystem.format_playtime(0), "/", SaveSystem.format_playtime(754), "/", SaveSystem.format_playtime(3723), "/", SaveSystem.format_playtime(-5))
		ok = false
	# 备份槽位 15 的所有读取路径（含 Windows 回退档），避免测试失败/中断损坏作者真实存档
	var slot15_bak: Dictionary = {}
	for sp15v in SaveSystem.slot_read_paths(15):
		var p15 := str(sp15v)
		if FileAccess.file_exists(p15):
			slot15_bak[p15] = FileAccess.get_file_as_string(p15)
	SaveSystem.delete_slot(15)
	GameState.reset()
	TimeSystem.begin("2009-03-03", "morning")
	GameState.set_party(["xia_zhi", "zhou_hang"])
	GameState.level = 5
	GameState.mirror_floor = 12
	GameState.currency = 345
	GameState.stats["max_hp"] = 160
	GameState.stats["hp"] = 123
	var test_save := {
		"game": GameState.to_dict(),
		"time": TimeSystem.to_dict(),
		"date_text": "2009-03-03",
		"place_key": "save.place.hall_daily_fmt",
		"hp": 123,
		"stage": "hall",
		"story_mode": true,
		"story_date": "2009-03-03",
		"daily3d_active": true,
		"daily3d_phase": "night_hall",
		"hall_daily_active": true,
		"hall_daily_floor": 3,
		"play_seconds": 754.0,
	}
	if not SaveSystem.write_slot(15, test_save):
		print("UI_TEST fail v27test write slot 15")
		ok = false
	else:
		var sm := SaveSystem.slot_summary(15)
		if bool(sm.get("empty", true)) or int(sm.get("level", 0)) != 5 or int(sm.get("mirror_floor", 0)) != 12 or int(sm.get("currency", 0)) != 345 or int(sm.get("max_hp", 0)) != 160 or absf(float(sm.get("play_seconds", 0.0)) - 754.0) > 0.01 or not (sm.get("party_ids", []) as Array).has("xia_zhi") or not (sm.get("party_ids", []) as Array).has("zhou_hang") or str(sm.get("place", "")) != "save.place.hall_daily_fmt" or int((sm.get("place_args", {}) as Dictionary).get("hall_floor", 0)) != 3:
			print("UI_TEST fail v27test slot_summary=", sm)
			ok = false
		save_panel.open("save")
		await _wait(0.1)
		if save_panel.find_child("SlotCard_15", true, false) == null:
			print("UI_TEST fail v27test save card 15 missing")
			ok = false
		else:
			var lines := save_panel._summary_lines(sm)
			if not str(lines.get("line1", "")).contains("Lv.5") or not str(lines.get("line2", "")).contains("12:34") or not str(lines.get("line2", "")).contains("123/160"):
				print("UI_TEST fail v27test save card lines=", lines)
				ok = false
		save_panel.close()
		await _wait(0.05)
	SaveSystem.delete_slot(15)
	for sp15k in slot15_bak.keys():
		var fbak := FileAccess.open(str(sp15k), FileAccess.WRITE)
		if fbak != null:
			fbak.store_string(str(slot15_bak[sp15k]))
			fbak.close()

	# ---- F. 面板 BasePanel + 确认框 ESC 让路 ----
	settings_panel.open(false)
	await _wait(0.1)
	var esc_ev := InputEventKey.new()
	esc_ev.keycode = KEY_ESCAPE
	esc_ev.pressed = true
	if not settings_panel.is_open() or ConfirmDialog.is_any_open():
		print("UI_TEST fail v27test settings open/confirm state")
		ok = false
	settings_panel.escape_blocked = true
	if bool(settings_panel._handle_cancel_event(esc_ev)) or not settings_panel.is_open():
		print("UI_TEST fail v27test escape_blocked not respected")
		ok = false
	settings_panel.escape_blocked = false
	if not bool(settings_panel._handle_cancel_event(esc_ev)) or settings_panel.is_open():
		print("UI_TEST fail v27test normal esc did not close settings")
		ok = false
	await _wait(0.05)
	# 调试子页 ESC 先回设置主页，再按一次才关闭
	settings_panel.open(false)
	await _wait(0.05)
	settings_panel.open_debug()
	await _wait(0.05)
	if not settings_panel.is_debug_open():
		print("UI_TEST fail v27test debug subpage open")
		ok = false
	settings_panel._handle_cancel_event(esc_ev)
	await _wait(0.05)
	if settings_panel.is_debug_open() or not settings_panel.is_open():
		print("UI_TEST fail v27test debug esc back to settings debug=", settings_panel.is_debug_open(), " open=", settings_panel.is_open())
		ok = false
	settings_panel._handle_cancel_event(esc_ev)
	await _wait(0.05)
	if settings_panel.is_open():
		print("UI_TEST fail v27test settings second esc close")
		ok = false
	# 确认框打开时面板 ESC 必须让路（不关闭面板、不抢事件）
	settings_panel.open(false)
	await _wait(0.05)
	confirm.call_deferred("ask", "v27test", "yes", "no")
	await _wait(0.1)
	if not confirm.is_open() or not ConfirmDialog.is_any_open():
		print("UI_TEST fail v27test confirm deferred open open=", confirm.is_open(), " any=", ConfirmDialog.is_any_open())
		ok = false
	if bool(settings_panel._handle_cancel_event(esc_ev)) or not settings_panel.is_open():
		print("UI_TEST fail v27test panel stole esc while confirm open")
		ok = false
	confirm.cancel()
	await _wait(0.05)
	if ConfirmDialog.is_any_open() or not settings_panel.is_open():
		print("UI_TEST fail v27test confirm cancel state any=", ConfirmDialog.is_any_open(), " settings=", settings_panel.is_open())
		ok = false
	if not bool(settings_panel._handle_cancel_event(esc_ev)) or settings_panel.is_open():
		print("UI_TEST fail v27test panel esc after confirm cancel")
		ok = false
	await _wait(0.05)

	# ---- G. main 协调：存档/商店/队伍/布告板面板统一锁玩家 + 关闭恢复（v2.7） ----
	_debug_jump("hall")
	await _wait(0.8)
	if player != null and not busy and not player.locked:
		for kind in ["party", "shop", "board", "save"]:
			if kind == "party":
				_open_party_panel()
			elif kind == "shop":
				_open_shop_panel()
			elif kind == "board":
				_open_board_panel()
			else:
				_open_save_panel()
			await _wait(0.1)
			if _active_panel != kind or busy == false or not player.locked:
				print("UI_TEST fail v27test open locked panel kind=", kind, " active=", _active_panel, " busy=", busy, " locked=", player.locked)
				ok = false
			if kind == "party":
				party_panel.close()
			elif kind == "shop":
				shop_panel.close()
			elif kind == "board":
				quest_panel.close()
			else:
				save_panel.close()
			await _wait(0.1)
			if _active_panel != "" or busy or player.locked:
				print("UI_TEST fail v27test close locked panel kind=", kind, " active=", _active_panel, " busy=", busy, " locked=", player.locked)
				ok = false
	else:
		print("UI_TEST fail v27test hall not ready for panel coordinator test stage=", current_stage, " busy=", busy)
		ok = false

	# ---- 收尾 ----
	GameState.suppress_affection_notify = false
	GameState.reset()
	TimeSystem.reset()
	current_stage = STAGE_TITLE
	_active_panel = ""
	dialogue.auto_play = false
	print("UI_TEST v27test ", "OK" if ok else "FAIL")
	get_tree().quit()


## 调试：直接打开某个面板（--panel=hub|settings|backpack|status|weapons|social|teammates|skills|collection|board，--tab= 可指定人物/页面：collection 取 album|yearbook|weapons，板子面板见 _open_board_panel）
func _debug_open_panel(panel_name: String) -> void:
	match panel_name:
		"hub":
			_on_menu_panel_requested("status")
		"settings":
			_on_menu_panel_requested("settings")
			if _debug_tab == "debug" and settings_panel != null and settings_panel.is_open():
				settings_panel.open_debug()
			elif _debug_tab.begins_with("debug_tp:") and settings_panel != null and settings_panel.is_open():
				settings_panel.open_debug_category(_debug_tab.substr(9))
		"backpack":
			_on_menu_panel_requested("backpack")
		"collection":
			_on_menu_panel_requested("status")
			if _active_panel == "status":
				_on_hub_tile_requested("collection")
				if _debug_tab != "" and collection_panel != null:
					collection_panel.select_tab(_debug_tab)
		"board":
			_open_board_panel()
		_:
			if panel_name == "compendium" and _debug_tab.begins_with("demo"):
				# 截图/调试：模拟已获得图鉴并记录了几种怪物；--tab=demo:<怪物id> 可指定选中项
				GameState.apply_effect({"flag": "monster_compendium"})
				for mid_v in ["mirror_shard", "mirror_wisp", "cracked_mask", "echo_bat", "shard_guardian"]:
					GameState.mark_monster_seen(str(mid_v))
				var ci := _debug_tab.find(":")
				if ci >= 0:
					compendium_panel._selected = _debug_tab.substr(ci + 1)
			if panel_name == "social" and _debug_tab != "":
				social_panel._selected = _debug_tab
			elif panel_name == "teammates":
				if _debug_tab == "list":
					teammate_panel._page = 0
				else:
					if _debug_tab != "":
						teammate_panel._selected = _debug_tab
					teammate_panel._page = 1
			_on_menu_panel_requested("status")
			if _active_panel == "status":
				_on_hub_tile_requested(panel_name)


func _debug_jump(stage_id: String) -> void:
	if StoryLocationStage.LOCATION_KEYS.has(stage_id):
		_debug_enter_story_location(stage_id)
		return
	if stage_id == "dungeon" or stage_id.begins_with("dungeon_"):
		var f := 3
		if stage_id.begins_with("dungeon_"):
			f = int(stage_id.substr(8))
		if f < 1:
			f = 1
		if f > 200:
			f = 200
		_debug_enter_dungeon(f)
		return
	match stage_id:
		"title":
			show_title()
		"lab_entrance":
			_enter_lab_entrance(true)
		"lab_corridor":
			_enter_lab_corridor(true)
		"lab_room":
			_debug_enter_lab_room(false)
		"lab_accident":
			_debug_enter_lab_room(true)
		"home":
			_debug_enter_home("morning")
		"school":
			day = 1
			_debug_enter_school(SCHOOL_DAY1)
		"day1_class":
			_debug_enter_day1_class()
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
		"end", "end_ch1":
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
		"floor1":
			_debug_enter_floor1()
		"town":
			_debug_enter_town()
		"home_night":
			_debug_enter_home_night()
		"stealth":
			_debug_enter_stealth()
		"shop":
			_debug_enter_hall()
			_open_shop_panel()
			if _debug_tab != "" and shop_panel != null:
				# 截图/调试：--stage=shop --tab=weapon:1（分类:页码，页码可省略）
				var sp_parts := _debug_tab.split(":")
				shop_panel._on_tab(sp_parts[0])
				if sp_parts.size() > 1:
					shop_panel._flip(int(sp_parts[1]))
		"merchant":
			_debug_enter_merchant(3)
		"save":
			_debug_enter_hall()
			_open_save_panel()
		"save_import":
			_debug_enter_hall()
			_open_save_panel()
			save_panel._importing = true
			save_panel._msg = ""
			save_panel._rebuild()
		"zone_southmost", "zone_south", "zone_mid", "zone_office", "zone_north", "zone_east_upper", "zone_east_lower", "zone_clubs", "zone_garden":
			_debug_enter_school_zone(stage_id.substr(5), _debug_tab)
		"class_explore":
			_enter_classroom_explore("front")
		"club_explore":
			_enter_clubroom_explore()
		"town_supermarket", "town_plaza", "town_park":
			TimeSystem.begin("2009-03-08", "after_school")
			_town_from_daily = false
			_enter_town_life(stage_id.substr(5))
		"school_walk":
			TimeSystem.begin("2009-03-03", "after_school")
			_town_from_daily = false
			_enter_town_life("school_walk")
		"club_corridor":
			TimeSystem.begin("2009-03-01", "after_school")
			_goto_club_corridor()
		"ride":
			_debug_enter_ride()
		"class_sit":
			_debug_enter_class_sit()
		"hall_lobby":
			TimeSystem.begin("2009-03-01", "late_night")
			_enter_hall_from_home()
		"campus":
			TimeSystem.begin("2009-03-03", "after_school")
			_daily_campus_active = true
			_school_explore = false
			_club_explore = false
			_goto_school_zone("southmost", "class109_front")
		"evening_study":
			TimeSystem.begin("2009-03-03", "evening_study")
			_debug_enter_evening_study()
		"daily_class":
			_prep_story_state("2009-03-03")
			_daily3d_active = true
			_daily3d_date = "2009-03-03"
			_daily3d_phase = "class_am"
			_daily3d_enter_classroom("am")
		"daily_ride":
			_prep_story_state("2009-03-03")
			_daily3d_active = true
			_daily3d_date = "2009-03-03"
			_daily3d_phase = "ride"
			_daily3d_enter_ride()
		"daily_night":
			_prep_story_state("2009-03-03")
			_daily3d_active = true
			_daily3d_date = "2009-03-03"
			_daily3d_phase = "night_home"
			_daily3d_enter_night_home()
		"daily_hall":
			_debug_enter_daily_hall(false)
		"daily_party":
			_debug_enter_daily_hall(true)
		"daily_stealth":
			_debug_enter_daily_stealth()
		_:
			push_warning("unknown debug stage: " + stage_id)


## 调试传送/截图：直接进入五卷剧情地图（StoryLocationStage 的 13 个地点）
func _debug_enter_story_location(key: String) -> void:
	if not StoryLocationStage.LOCATION_KEYS.has(key):
		return
	if story != null and story.active:
		story.stop()
	_clear_world()
	_daily3d_active = false
	_daily3d_date = ""
	_daily3d_phase = ""
	_daily_town_active = false
	_daily_campus_active = false
	_evening_study_active = false
	current_stage = STAGE_STORY
	var st := _load_map(key) as StoryLocationStage
	if st == null:
		_unlock_player()
		return
	stage_obj = st
	add_child(st)
	var sp: Vector3 = st.anchor_pos("default")
	if story != null:
		sp = story._safe_spawn(st, sp)
	_setup_player(st, sp, st.player_model)
	if player != null and player.model != null:
		player.model.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -12.0)
	GameState.in_mirror_world = key == "mirror_lake"
	if _night_tint != null:
		_night_tint.visible = false
	if not TimeSystem.active:
		TimeSystem.begin("2009-03-02", "after_school")
	GameState.set_objective("")
	hud.fade_to(0.0, 0.0)
	_unlock_player()


## 调试自测（v2.8）：--ui-test=v28test
## 覆盖：CS2 弹药与备弹（玩家/队友、存档往返与旧档迁移、仅大厅补满）、
## 队友技能表 + AI 决策（低频治疗/护盾/群攻/火球、冷却、空弹）、
## 怪物关节动画（人形迈步/镜蛛/蝠翼/伪镜匣/漂浮怪，关节存在且逐帧不累积）。
func _debug_v28_test() -> void:
	var ok := true
	dialogue.auto_play = false
	_auto_story = false
	_auto_combat = false
	_debug_flow = false
	GameState.suppress_affection_notify = true

	# ---- 1) CS2 弹药数据：每把远程武器的弹匣 + 备弹 ----
	var cs2_ammo := {"pistol": [12, 24], "shotgun": [8, 32], "ak47": [30, 90], "sniper": [5, 30]}
	for wid_v in cs2_ammo.keys():
		var wid := str(wid_v)
		var wd := GameState.weapon_def(wid)
		var want_mag := int((cs2_ammo[wid] as Array)[0])
		var want_res := int((cs2_ammo[wid] as Array)[1])
		if int(wd.get("magazine", 0)) != want_mag or int(wd.get("reserve", 0)) != want_res or int(GameState.reserve_max(wid)) != want_res:
			print("UI_TEST fail v28test cs2 ammo ", wid, " mag=", wd.get("magazine", 0), " reserve=", wd.get("reserve", 0), " want=", want_mag, "/", want_res)
			ok = false
	if GameState.magazine_size("iron_pipe") != 0 or GameState.reserve_max("iron_pipe") != 0:
		print("UI_TEST fail v28test melee should have no ammo")
		ok = false

	# ---- 2) GameState：玩家/队友弹药、存档、旧档、补满 ----
	_prep_story_state("2009-03-03")
	TimeSystem.begin("2009-03-03", "late_night")
	if GameState.ammo_for("ak47") != 30 or GameState.reserve_for("ak47") != 90:
		print("UI_TEST fail v28test ammo defaults=", GameState.ammo_for("ak47"), "/", GameState.reserve_for("ak47"))
		ok = false
	GameState.add_weapon("ak47")
	GameState.equip_weapon("ak47")
	GameState.set_ammo("ak47", 7)
	GameState.set_reserve("ak47", 33)
	if GameState.ammo_for("ak47") != 7 or GameState.reserve_for("ak47") != 33:
		print("UI_TEST fail v28test set/get ammo=", GameState.ammo_for("ak47"), "/", GameState.reserve_for("ak47"))
		ok = false
	GameState.add_weapon_for("xia_zhi", "pistol", true)
	GameState.set_teammate_ammo("xia_zhi", "pistol", 5)
	GameState.set_teammate_reserve("xia_zhi", "pistol", 11)
	if GameState.teammate_ammo_for("xia_zhi", "pistol") != 5 or GameState.teammate_reserve_for("xia_zhi", "pistol") != 11:
		print("UI_TEST fail v28test teammate ammo=", GameState.teammate_ammo_for("xia_zhi", "pistol"), "/", GameState.teammate_reserve_for("xia_zhi", "pistol"))
		ok = false
	var sd := GameState.to_dict()
	for need_k in ["weapon_reserve", "teammate_weapon_ammo", "teammate_weapon_reserve"]:
		if not sd.has(str(need_k)):
			print("UI_TEST fail v28test save missing ", need_k)
			ok = false
	GameState.from_dict(sd)
	if GameState.ammo_for("ak47") != 7 or GameState.reserve_for("ak47") != 33 or GameState.teammate_ammo_for("xia_zhi", "pistol") != 5 or GameState.teammate_reserve_for("xia_zhi", "pistol") != 11:
		print("UI_TEST fail v28test ammo save roundtrip")
		ok = false
	# 旧档缺新字段 → 默认满弹匣满备弹
	var oldd := sd.duplicate(true)
	for rm_k in ["weapon_reserve", "teammate_weapon_ammo", "teammate_weapon_reserve"]:
		oldd.erase(str(rm_k))
	oldd["weapon_ammo"] = {}
	GameState.from_dict(oldd)
	if GameState.ammo_for("ak47") != 30 or GameState.reserve_for("ak47") != 90 or GameState.teammate_ammo_for("xia_zhi", "pistol") != 12 or GameState.teammate_reserve_for("xia_zhi", "pistol") != 24:
		print("UI_TEST fail v28test old save ammo defaults")
		ok = false
	# refill_ammo：玩家 + 全部 4 名队友候选人全部补满，已满返回 0
	GameState.set_ammo("ak47", 0)
	GameState.set_reserve("ak47", 0)
	GameState.set_teammate_ammo("xia_zhi", "pistol", 0)
	GameState.set_teammate_reserve("xia_zhi", "pistol", 0)
	for cid_r_v in GameState.PARTY_CANDIDATES:
		var cid_r := str(cid_r_v)
		GameState.set_teammate_ammo(cid_r, "ak47", 0)
		GameState.set_teammate_reserve(cid_r, "ak47", 0)
	var refilled := GameState.refill_ammo()
	if refilled <= 0 or GameState.ammo_for("ak47") != 30 or GameState.reserve_for("ak47") != 90 or GameState.teammate_ammo_for("xia_zhi", "pistol") != 12 or GameState.teammate_reserve_for("xia_zhi", "pistol") != 24:
		print("UI_TEST fail v28test refill_ammo changed=", refilled, " ak=", GameState.ammo_for("ak47"), "/", GameState.reserve_for("ak47"), " xz=", GameState.teammate_ammo_for("xia_zhi", "pistol"), "/", GameState.teammate_reserve_for("xia_zhi", "pistol"))
		ok = false
	for cid_r2_v in GameState.PARTY_CANDIDATES:
		var cid_r2 := str(cid_r2_v)
		if GameState.teammate_ammo_for(cid_r2, "ak47") != 30 or GameState.teammate_reserve_for(cid_r2, "ak47") != 90:
			print("UI_TEST fail v28test refill_ammo missing candidate ", cid_r2, "=", GameState.teammate_ammo_for(cid_r2, "ak47"), "/", GameState.teammate_reserve_for(cid_r2, "ak47"))
			ok = false
	if GameState.refill_ammo() != 0:
		print("UI_TEST fail v28test refill_ammo should be idempotent")
		ok = false

	# ---- 3) 队友技能表 + 纯逻辑 AI 决策 ----
	for cid_v in GameState.PARTY_CANDIDATES:
		var cid := str(cid_v)
		var skl := TeammateSkillsScript.skills_for(cid)
		if skl.size() < 2:
			print("UI_TEST fail v28test teammate skills missing ", cid, " n=", skl.size())
			ok = false
		else:
			for sv in skl:
				if not (sv is Dictionary) or not TeammateSkillsScript.is_valid_kind(str((sv as Dictionary).get("kind", ""))):
					print("UI_TEST fail v28test bad skill def ", cid, " ", sv)
					ok = false
	var base_ctx := {
		"skill_cds": {}, "self_hp_ratio": 1.0, "player_hp_ratio": 1.0, "ally_hp_ratios": [1.0, 1.0],
		"near_enemies": [], "enemy_count": 0, "nearest_dist": 999.0,
		"weapon_type": "melee", "weapon_atk": 24.0, "weapon_ammo": 0, "weapon_reserve": 0, "reloading": false,
		"enemy_near_player_telegraph": false, "enemy_near_self_telegraph": false,
	}
	var low_ctx := base_ctx.duplicate(true)
	low_ctx["self_hp_ratio"] = 0.3
	low_ctx["player_hp_ratio"] = 0.3
	low_ctx["ally_hp_ratios"] = [0.3, 0.3]
	low_ctx["near_enemies"] = [{"dist": 1.4, "hp_ratio": 1.0, "is_boss": false, "is_elite": false, "telegraphing": false}]
	low_ctx["enemy_count"] = 1
	low_ctx["nearest_dist"] = 1.4
	low_ctx["enemy_near_player_telegraph"] = true
	var pick_low: Dictionary = TeammateSkillsScript.pick_skill("gu_qinglan", low_ctx)
	if str(pick_low.get("id", "")) != "gl_mirror_aegis":
		print("UI_TEST fail v28test low hp should pick aegis got=", pick_low.get("id", ""))
		ok = false
	# v2.8 审计修复：低血但场上没有敌人时，不应释放治疗/护盾（避免空房间白刷冷却）
	var no_enemy_ctx := low_ctx.duplicate(true)
	no_enemy_ctx["near_enemies"] = []
	no_enemy_ctx["enemy_count"] = 0
	no_enemy_ctx["nearest_dist"] = 999.0
	no_enemy_ctx["enemy_near_player_telegraph"] = false
	if not TeammateSkillsScript.pick_skill("gu_qinglan", no_enemy_ctx).is_empty():
		print("UI_TEST fail v28test no-enemy low hp should not cast support")
		ok = false
	var aoe_ctx := base_ctx.duplicate(true)
	aoe_ctx["near_enemies"] = [
		{"dist": 1.5, "hp_ratio": 1.0, "is_boss": false, "is_elite": false, "telegraphing": false},
		{"dist": 2.0, "hp_ratio": 1.0, "is_boss": false, "is_elite": false, "telegraphing": false},
	]
	aoe_ctx["enemy_count"] = 2
	aoe_ctx["nearest_dist"] = 1.5
	var pick_aoe: Dictionary = TeammateSkillsScript.pick_skill("xia_zhi", aoe_ctx)
	if str(pick_aoe.get("id", "")) != "xz_flame_burst":
		print("UI_TEST fail v28test 2 near enemies should pick flame burst got=", pick_aoe.get("id", ""))
		ok = false
	var cd_ctx := aoe_ctx.duplicate(true)
	cd_ctx["skill_cds"] = {"xz_flame_burst": 3.0, "xz_blazing_orb": 2.0}
	if not TeammateSkillsScript.pick_skill("xia_zhi", cd_ctx).is_empty():
		print("UI_TEST fail v28test cooldown should block skill")
		ok = false
	var single_ctx := base_ctx.duplicate(true)
	single_ctx["near_enemies"] = [{"dist": 4.0, "hp_ratio": 1.0, "is_boss": false, "is_elite": false, "telegraphing": false}]
	single_ctx["enemy_count"] = 1
	single_ctx["nearest_dist"] = 4.0
	single_ctx["weapon_type"] = "ranged"
	single_ctx["weapon_ammo"] = 10
	single_ctx["weapon_reserve"] = 30
	var pick_single: Dictionary = TeammateSkillsScript.pick_skill("xia_zhi", single_ctx)
	if str(pick_single.get("id", "")) != "xz_blazing_orb":
		print("UI_TEST fail v28test single enemy should pick fireball got=", pick_single.get("id", ""))
		ok = false

	# ---- 4) 战斗整合（玩家/队友弹药 + 队友技能只读技能 AI + 怪物动画）----
	_prep_story_state("2009-03-03")
	TimeSystem.begin("2009-03-03", "late_night")
	GameState.add_weapon("ak47")
	GameState.equip_weapon("ak47")
	# 进地牢前故意留少量弹药：验证进地牢不会补满（只有大厅才补）
	GameState.set_ammo("ak47", 20)
	GameState.set_reserve("ak47", 40)
	await _enter_mirror_dungeon(1, "debug")
	var ready_c := await _wait_until(func() -> bool:
		return current_stage == STAGE_DUNGEON and _dungeon_active and not busy and player != null and not player.locked and _stage_action_combat() != null, 45.0)
	if not ready_c:
		print("UI_TEST fail v28test dungeon not ready stage=", current_stage, " active=", _dungeon_active, " busy=", busy)
		ok = false
	else:
		var c := _stage_action_combat()
		c.auto = false
		await _wait(0.15)
		c._clear_enemies()
		# 4.1 玩家弹药：地牢不补弹；开一枪弹匣-1；换弹从备弹装填；备弹不足/为 0 的处理
		if GameState.ammo_for("ak47") != 20 or GameState.reserve_for("ak47") != 40:
			print("UI_TEST fail v28test dungeon should not refill ammo gs=", GameState.ammo_for("ak47"), "/", GameState.reserve_for("ak47"))
			ok = false
		c._loaded_weapon_key = ""
		c._load_weapon()
		if c.mag_size != 30 or c.ammo != 20 or c.reserve != 40 or c.get_ammo_text() != "20/40":
			print("UI_TEST fail v28test weapon load ammo mag=", c.mag_size, " ammo=", c.ammo, " reserve=", c.reserve, " text=", c.get_ammo_text())
			ok = false
		GameState.set_ammo("ak47", 30)
		GameState.set_reserve("ak47", 90)
		c.ammo = 30
		c.reserve = 90
		c._attack_t = -1.0
		c._attack_cd = 0.0
		c.try_attack()
		await _wait(0.3)
		if c.ammo != 29 or c.reserve != 90 or c.get_ammo_text() != "29/90" or GameState.ammo_for("ak47") != 29:
			print("UI_TEST fail v28test ak shot1 ammo=", c.ammo, " res=", c.reserve, " text=", c.get_ammo_text(), " gs=", GameState.ammo_for("ak47"))
			ok = false
		c._clear_enemies()
		c.ammo = 1
		GameState.set_ammo("ak47", 1)
		c._attack_t = -1.0
		c._attack_cd = 0.0
		c.try_attack()
		await _wait(0.35)
		if not c.is_reloading() or c.ammo != 0:
			print("UI_TEST fail v28test auto reload not started ammo=", c.ammo, " reloading=", c.is_reloading())
			ok = false
		else:
			await _wait(c.reload_time + 0.2)
			if c.is_reloading() or c.ammo != 30 or c.reserve != 60 or GameState.ammo_for("ak47") != 30 or GameState.reserve_for("ak47") != 60:
				print("UI_TEST fail v28test reload finish reloading=", c.is_reloading(), " ammo=", c.ammo, " res=", c.reserve, " gs_res=", GameState.reserve_for("ak47"))
				ok = false
		# 备弹不够一梭子：只装剩余备弹，备弹归零
		c.ammo = 0
		c.reserve = 5
		c._write_ammo_state()
		c.try_reload()
		await _wait(c.reload_time + 0.2)
		if c.is_reloading() or c.ammo != 5 or c.reserve != 0:
			print("UI_TEST fail v28test partial reload ammo=", c.ammo, " res=", c.reserve)
			ok = false
		# 空仓：不能换弹也不能开枪
		c.ammo = 0
		c.reserve = 0
		c._write_ammo_state()
		c._attack_t = -1.0
		c._attack_cd = 0.0
		c.try_attack()
		await _wait(0.35)
		c.try_reload()
		await _wait(0.2)
		if c.is_reloading() or c.ammo != 0 or c.reserve != 0:
			print("UI_TEST fail v28test empty ammo reloading=", c.is_reloading(), " ammo=", c.ammo, " res=", c.reserve)
			ok = false
		# 空枪（弹匣+备弹 0）仍可近身枪托/空手敲：不会在剧情战软锁（P0 审计修复）
		c._clear_enemies()
		var e_fist: Dictionary = c._spawn_enemy(player.position + Vector3(1.0, 0.0, 0.8), "mirror_shard")
		var hp_fist0 := float(e_fist.hp)
		c._attack_t = -1.0
		c._attack_cd = 0.0
		c.try_attack()
		if c.is_reloading():
			print("UI_TEST fail v28test empty gun should not start reload")
			ok = false
		await _wait(0.4)
		if float(e_fist.hp) >= hp_fist0 or c.ammo != 0 or c.reserve != 0:
			print("UI_TEST fail v28test empty gun melee fallback hp=", e_fist.hp, "/", hp_fist0, " ammo=", c.ammo, " res=", c.reserve)
			ok = false
		c._clear_enemies()
		# 换弹中暂停：计时冻结、恢复后继续，不刷备弹
		c.ammo = 10
		c.reserve = 60
		c._write_ammo_state()
		c._attack_t = -1.0
		c._attack_cd = 0.0
		c.try_reload()
		await _wait(0.15)
		c.set_ui_paused(true)
		await _wait(0.25)
		var paused_ammo := c.ammo
		var paused_res := c.reserve
		c.set_ui_paused(false)
		if not c.is_reloading() or paused_ammo != 10 or paused_res != 60 or c.reserve != 60:
			print("UI_TEST fail v28test pause during reload reloading=", c.is_reloading(), " ammo=", c.ammo, " res=", c.reserve)
			ok = false
		await _wait(c.reload_time + 0.2)
		if c.is_reloading() or c.ammo != 30 or c.reserve != 30:
			print("UI_TEST fail v28test resume reload ammo=", c.ammo, " res=", c.reserve)
			ok = false

		# 4.2 队友技能 AI 整合：低血量 + 近身敌人 → 放护盾/治疗（玩家回血或无敌）+ 对敌人造成伤害/减速
		c.start_battle(["gu_qinglan", "xia_zhi"], {})
		c.auto = false
		await _wait(0.12)
		c._player_hp = 20
		GameState.stats["hp"] = 20
		c._update_party_hud()
		var e_sk1: Dictionary = c._spawn_enemy(player.position + Vector3(1.2, 0.0, 1.1), "mirror_shard")
		var e_sk2: Dictionary = c._spawn_enemy(player.position + Vector3(-1.2, 0.0, 1.1), "mirror_shard")
		var hp_sk1 := float(e_sk1.hp)
		var hp_sk2 := float(e_sk2.hp)
		await _wait(0.5)
		var any_skill := false
		var any_cd := ""
		for tm_v in c._teammates:
			var tm0 := tm_v as TeammateAI
			if tm0 == null:
				continue
			for k in tm0.skill_cds.keys():
				if float(tm0.skill_cds[k]) > 0.0:
					any_skill = true
					any_cd = str(k)
		var enemy_affected := float(e_sk1.hp) < hp_sk1 or float(e_sk2.hp) < hp_sk2 or float(e_sk1.get("slow_t", 0.0)) > 0.0 or float(e_sk2.get("slow_t", 0.0)) > 0.0 or not bool(e_sk1.alive) or not bool(e_sk2.alive)
		if not any_skill or (c._player_hp <= 20 and c._invincible_t <= 0.0) or not enemy_affected:
			print("UI_TEST fail v28test teammate skill AI any=", any_skill, " cd=", any_cd, " hp=", c._player_hp, " inv=", c._invincible_t, " enemy_affected=", enemy_affected)
			ok = false
		# party_guard 无敌：队友 invincible_t 期间免疫伤害，到期后恢复受伤
		var tm_g2 := _find_teammate(c, "gu_qinglan")
		if tm_g2 != null and tm_g2.alive:
			tm_g2.hp = tm_g2.max_hp
			tm_g2.invincible_t = 2.0
			c._damage_teammate(tm_g2, 50)
			var shield_ok := tm_g2.hp == tm_g2.max_hp
			tm_g2.invincible_t = 0.0
			c._damage_teammate(tm_g2, 50)
			if not shield_ok or tm_g2.hp >= tm_g2.max_hp:
				print("UI_TEST fail v28test party_guard invincible shield=", shield_ok, " hp=", tm_g2.hp, "/", tm_g2.max_hp)
				ok = false
		c._clear_enemies()

		# 4.3 远程队友有限弹药：读档弹匣/备弹、开枪消耗、换弹消耗备弹、备弹 0 不能换弹、空弹放技能
		GameState.add_weapon_for("xia_zhi", "ak47", true)
		GameState.set_teammate_ammo("xia_zhi", "ak47", 2)
		GameState.set_teammate_reserve("xia_zhi", "ak47", 30)
		c.start_battle(["xia_zhi"], {})
		c.auto = false
		await _wait(0.12)
		var tm_x := _find_teammate(c, "xia_zhi")
		if tm_x == null or tm_x.weapon_id != "ak47" or tm_x.mag_size != 30 or tm_x.ammo != 2 or tm_x.reserve != 30:
			print("UI_TEST fail v28test teammate setup weapon=", (tm_x.weapon_id if tm_x != null else "null"), " mag=", (tm_x.mag_size if tm_x != null else -1), " ammo=", (tm_x.ammo if tm_x != null else -1), " res=", (tm_x.reserve if tm_x != null else -1))
			ok = false
		else:
			for s_v in TeammateSkillsScript.skills_for("xia_zhi"):
				if s_v is Dictionary:
					tm_x.skill_cds[str((s_v as Dictionary).get("id", ""))] = 999.0
			var e_t: Dictionary = c._spawn_enemy(player.position + Vector3(2.6, 0.0, 2.4), "crystal_golem")
			var hp_t0 := float(e_t.hp)
			await _wait(0.9)
			var fired := tm_x.ammo < 2 or tm_x.reloading or tm_x.reserve != 30
			if float(e_t.hp) >= hp_t0 or not fired:
				print("UI_TEST fail v28test teammate shoot enemy_hp=", e_t.hp, "/", hp_t0, " ammo=", tm_x.ammo, " res=", tm_x.reserve, " reloading=", tm_x.reloading)
				ok = false
			# 换弹逻辑：CS 式丢弃弹匣余弹、从备弹装填
			tm_x.ammo = 0
			tm_x.reserve = 10
			tm_x.reloading = false
			if not tm_x.begin_reload():
				print("UI_TEST fail v28test teammate begin_reload")
				ok = false
			else:
				tm_x.finish_reload()
				if tm_x.ammo != 10 or tm_x.reserve != 0 or tm_x.reloading:
					print("UI_TEST fail v28test teammate finish_reload ammo=", tm_x.ammo, " res=", tm_x.reserve)
					ok = false
			tm_x.ammo = 0
			tm_x.reserve = 0
			tm_x.write_ammo_state()
			if GameState.teammate_ammo_for("xia_zhi", "ak47") != 0 or GameState.teammate_reserve_for("xia_zhi", "ak47") != 0:
				print("UI_TEST fail v28test teammate ammo write state")
				ok = false
			if not tm_x.out_of_ammo() or tm_x.begin_reload():
				print("UI_TEST fail v28test teammate out_of_ammo=", tm_x.out_of_ammo(), " begin_reload should fail")
				ok = false
			for k2 in tm_x.skill_cds.keys():
				tm_x.skill_cds[k2] = 0.0
			await _wait(0.4)
			var cast_empty := false
			for k3 in tm_x.skill_cds.keys():
				if float(tm_x.skill_cds[k3]) > 0.0:
					cast_empty = true
			if not cast_empty:
				print("UI_TEST fail v28test out-of-ammo teammate should cast skill")
				ok = false
			# 队友击杀：经验只给该队友，主角不拿（v1.20.2 规则；审计修复不再双重加经验）
			var xp_p0 := int(GameState.xp)
			var xp_x0 := GameState.teammate_xp_value("xia_zhi")
			c._clear_enemies()
			var e_xp: Dictionary = c._spawn_enemy(player.position + Vector3(1.6, 0.0, 0.0), "mirror_shard")
			c._damage_enemy(e_xp, 99999.0, Vector3(1.0, 0.0, 0.0), "xia_zhi")
			if GameState.teammate_xp_value("xia_zhi") <= xp_x0 or int(GameState.xp) != xp_p0:
				print("UI_TEST fail v28test teammate kill xp rule player=", xp_p0, "->", GameState.xp, " xia=", xp_x0, "->", GameState.teammate_xp_value("xia_zhi"))
				ok = false
		c._clear_enemies()

		# 4.4 怪物关节动画：关节存在；移动时腿/腿组/翅膀摆动且相位推进（不累积发散）
		c.start_battle([])
		c.auto = false
		c.grant_invincible(30.0)
		var anim_cases := [
			{"kind": "shard_guardian", "style": "humanoid", "joints": ["LegL", "LegR", "ArmL", "ArmR", "Head"]},
			{"kind": "reflection_linzhou", "style": "humanoid", "joints": ["LegL", "LegR", "ArmL", "ArmR", "Head"]},
			{"kind": "shard_knight", "style": "humanoid", "joints": ["LegL", "LegR", "ArmL", "ArmR", "Head"]},
			{"kind": "crystal_golem", "style": "humanoid", "joints": ["LegL", "LegR", "ArmL", "ArmR", "Head"]},
			{"kind": "glass_spider", "style": "spider", "joints": ["LegLF", "LegLB", "LegRF", "LegRB"]},
			{"kind": "echo_bat", "style": "bat", "joints": ["WingL", "WingR"]},
			{"kind": "mimic_chest", "style": "waddle", "joints": ["LegL", "LegR"]},
		]
		for ac_v in anim_cases:
			var ac: Dictionary = ac_v
			var ak := str(ac["kind"])
			c._clear_enemies()
			var off := Vector3(2.1, 0.0, 1.7) if ak == "mimic_chest" else Vector3(2.6, 0.0, 2.2)
			var en: Dictionary = c._spawn_enemy(player.position + off, ak)
			var anim_node: Variant = en.get("anim", null)
			if anim_node == null:
				print("UI_TEST fail v28test monster anim missing ", ak)
				ok = false
				continue
			for jn_v in (ac["joints"] as Array):
				if en.node.find_child(str(jn_v), true, false) == null:
					print("UI_TEST fail v28test monster joint missing ", ak, " ", jn_v)
					ok = false
			# v2.8：非走路状态姿态（蓄力下蹲 / 睡眠蹲伏）——用人形守卫抽样验证
			if ak == "shard_guardian":
				anim_node.reset_pose()
				for _i_t in 3:
					anim_node.tick(0.1, "telegraph", false)
				var dbg_t: Dictionary = anim_node.get_animation_debug()
				anim_node.reset_pose()
				for _i_s in 3:
					anim_node.tick(0.1, "sleep", false)
				var dbg_s: Dictionary = anim_node.get_animation_debug()
				if float(dbg_t.get("hips_y", 0.0)) >= 0.97 or float(dbg_s.get("hips_y", 0.0)) >= float(dbg_t.get("hips_y", 0.0)) - 0.05:
					print("UI_TEST fail v28test humanoid state poses tele=", dbg_t.get("hips_y"), " sleep=", dbg_s.get("hips_y"))
					ok = false
				anim_node.reset_pose()
			await _wait(0.25)
			var dbg1: Dictionary = anim_node.get_animation_debug()
			await _wait(0.25)
			var dbg2: Dictionary = anim_node.get_animation_debug()
			if str(dbg2.get("style", "")) != str(ac["style"]) or float(dbg2.get("phase", 0.0)) <= float(dbg1.get("phase", 0.0)):
				print("UI_TEST fail v28test monster anim phase ", ak, " style=", dbg2.get("style"), " p1=", dbg1.get("phase"), " p2=", dbg2.get("phase"))
				ok = false
			var changed := false
			match str(ac["style"]):
				"humanoid":
					var d1 := float(dbg1.get("leg_l_x", 0.0)) - float(dbg1.get("leg_r_x", 0.0))
					var d2 := float(dbg2.get("leg_l_x", 0.0)) - float(dbg2.get("leg_r_x", 0.0))
					changed = absf(d2 - d1) > 0.06 or maxf(absf(d1), absf(d2)) > 0.12
					if absf(float(dbg2.get("leg_l_x", 0.0))) > 1.3 or absf(float(dbg2.get("leg_r_x", 0.0))) > 1.3:
						print("UI_TEST fail v28test humanoid leg rotation runaway ", ak, " leg_l=", dbg2.get("leg_l_x"), " leg_r=", dbg2.get("leg_r_x"))
						ok = false
				"spider":
					var s1 := float(dbg1.get("leg_lf_y", 0.0)) - float(dbg1.get("leg_lb_y", 0.0))
					var s2 := float(dbg2.get("leg_lf_y", 0.0)) - float(dbg2.get("leg_lb_y", 0.0))
					changed = absf(s2 - s1) > 0.03 or maxf(absf(s1), absf(s2)) > 0.06
				"bat":
					changed = absf(float(dbg2.get("wing_l_z", 0.0)) - float(dbg1.get("wing_l_z", 0.0))) > 0.05 or absf(float(dbg2.get("wing_l_z", 0.0))) > 0.05
				"waddle":
					changed = absf(float(dbg2.get("leg_l_x", 0.0)) - float(dbg1.get("leg_l_x", 0.0))) > 0.03 or absf(float(dbg2.get("leg_l_x", 0.0))) > 0.05
			if not changed:
				print("UI_TEST fail v28test monster anim not swinging ", ak, " d1=", dbg1, " d2=", dbg2)
				ok = false
		# 漂浮怪（镜屑）也要有浮动动画
		c._clear_enemies()
		var en_h: Dictionary = c._spawn_enemy(player.position + Vector3(2.6, 0.0, 2.2), "mirror_shard")
		var anim_h: Variant = en_h.get("anim", null)
		await _wait(0.2)
		var dbgh1: Dictionary = anim_h.get_animation_debug() if anim_h != null else {}
		await _wait(0.25)
		var dbgh2: Dictionary = anim_h.get_animation_debug() if anim_h != null else {}
		if anim_h == null or str(dbgh2.get("style", "")) != "hover" or float(dbgh2.get("phase", 0.0)) <= float(dbgh1.get("phase", 0.0)) or (absf(float(dbgh2.get("model_y", 0.0)) - float(dbgh1.get("model_y", 0.0))) < 0.002 and absf(float(dbgh2.get("model_rot_z", 0.0)) - float(dbgh1.get("model_rot_z", 0.0))) < 0.002):
			print("UI_TEST fail v28test hover anim dbg1=", dbgh1, " dbg2=", dbgh2)
			ok = false
		c._clear_enemies()

		# 4.5 只有镜中大厅自动补满弹药：清空玩家与队友弹药 → 离开地牢回大厅 → 自动补满
		GameState.equip_weapon("ak47")
		c._load_weapon()
		c.ammo = 0
		c.reserve = 0
		c._write_ammo_state()
		GameState.set_teammate_ammo("xia_zhi", "ak47", 0)
		GameState.set_teammate_reserve("xia_zhi", "ak47", 0)
		await _leave_dungeon_to_hall()
		var hall_ok := await _wait_until(func() -> bool:
			return current_stage == STAGE_HALL and not busy and player != null, 30.0)
		if not hall_ok:
			print("UI_TEST fail v28test leave dungeon to hall")
			ok = false
		else:
			if GameState.ammo_for("ak47") != 30 or GameState.reserve_for("ak47") != 90 or GameState.teammate_ammo_for("xia_zhi", "ak47") != 30 or GameState.teammate_reserve_for("xia_zhi", "ak47") != 90:
				print("UI_TEST fail v28test hall refill player=", GameState.ammo_for("ak47"), "/", GameState.reserve_for("ak47"), " xz=", GameState.teammate_ammo_for("xia_zhi", "ak47"), "/", GameState.teammate_reserve_for("xia_zhi", "ak47"))
				ok = false
			# 4.6 剧情关键日经 StoryDirector 进入 mirror_hall 也要自动补满（P1 审计修复）
			GameState.set_ammo("ak47", 0)
			GameState.set_reserve("ak47", 0)
			var story_map_ok := await story._enter_map({"map": "mirror_hall", "spawn": "default"}, story._run_token)
			if not story_map_ok or GameState.ammo_for("ak47") != 30 or GameState.reserve_for("ak47") != 90:
				print("UI_TEST fail v28test story mirror_hall refill ok=", story_map_ok, " ammo=", GameState.ammo_for("ak47"), "/", GameState.reserve_for("ak47"))
				ok = false

	# ---- 收尾 ----
	GameState.suppress_affection_notify = false
	GameState.reset()
	TimeSystem.reset()
	current_stage = STAGE_TITLE
	_active_panel = ""
	dialogue.auto_play = false
	print("UI_TEST v28test ", "OK" if ok else "FAIL")
	get_tree().quit()


## 调试自测（v2.9）：--ui-test=v29test
## 覆盖：热武器按住连发数据（AK-47 60 发/秒、手枪较慢、霰弹枪更慢、狙击枪半自动单发）、
## HUD 触屏/鼠标按住与松开状态、AK-47 按住 30 发弹匣连发耗时与逐发伤害、松手停止、打空自动换弹、
## 手枪/霰弹枪/狙击枪按住对比。
func _debug_v29_test() -> void:
	var ok := true
	dialogue.auto_play = false
	_auto_story = false
	_auto_combat = false
	_debug_flow = false
	GameState.suppress_affection_notify = true

	# ---- 1) 数据：auto_fire / fire_rate ----
	var ak_d := GameState.weapon_def("ak47")
	var pistol_d := GameState.weapon_def("pistol")
	var shotgun_d := GameState.weapon_def("shotgun")
	var sniper_d := GameState.weapon_def("sniper")
	if not bool(ak_d.get("auto_fire", false)) or absf(float(ak_d.get("fire_rate", 0.0)) - 60.0) > 0.01:
		print("UI_TEST fail v29test ak47 auto data=", ak_d.get("auto_fire", "MISSING"), " rate=", ak_d.get("fire_rate", "MISSING"))
		ok = false
	if not bool(pistol_d.get("auto_fire", false)) or float(pistol_d.get("fire_rate", 0.0)) <= 0.0 or float(pistol_d.get("fire_rate", 0.0)) >= 60.0:
		print("UI_TEST fail v29test pistol auto data=", pistol_d.get("auto_fire", "MISSING"), " rate=", pistol_d.get("fire_rate", "MISSING"))
		ok = false
	if not bool(shotgun_d.get("auto_fire", false)) or float(shotgun_d.get("fire_rate", 0.0)) <= 0.0 or float(shotgun_d.get("fire_rate", 0.0)) >= float(pistol_d.get("fire_rate", 1.0)):
		print("UI_TEST fail v29test shotgun auto data=", shotgun_d.get("auto_fire", "MISSING"), " rate=", shotgun_d.get("fire_rate", "MISSING"))
		ok = false
	if bool(sniper_d.get("auto_fire", true)):
		print("UI_TEST fail v29test sniper should be semi-auto")
		ok = false
	for melee_id in ["iron_pipe", "knife", "machete", "axe", "sword", "spear"]:
		if bool(GameState.weapon_def(str(melee_id)).get("auto_fire", false)):
			print("UI_TEST fail v29test melee should not auto_fire ", melee_id)
			ok = false
	if float(pistol_d.get("fire_rate", 0.0)) <= float(shotgun_d.get("fire_rate", 0.0)):
		print("UI_TEST fail v29test pistol should be faster than shotgun")
		ok = false

	# ---- 2) HUD：触屏按住/松开、多点触控、滑出、鼠标按下/松开 ----
	var hud_t := ActionHUD.new()
	add_child(hud_t)
	hud_t.set_active(true)
	await _wait(0.05)
	var btn_a := hud_t._btn_attack as Button
	var press_ev := [0]
	hud_t.attack_pressed.connect(func() -> void: press_ev[0] += 1)
	if btn_a == null:
		print("UI_TEST fail v29test HUD attack button missing")
		ok = false
	else:
		var hit_pos := btn_a.position + btn_a.size * 0.5
		var ev := InputEventScreenTouch.new()
		ev.index = 3
		ev.pressed = true
		ev.position = hit_pos
		hud_t._input(ev)
		if not hud_t.is_attack_held() or press_ev[0] != 1:
			print("UI_TEST fail v29test touch press held=", hud_t.is_attack_held(), " n=", press_ev[0])
			ok = false
		# 另一根手指松开不应结束射击
		var ev_other := InputEventScreenTouch.new()
		ev_other.index = 1
		ev_other.pressed = false
		ev_other.position = Vector2(100, 600)
		hud_t._input(ev_other)
		if not hud_t.is_attack_held():
			print("UI_TEST fail v29test other finger release cleared hold")
			ok = false
		# 手指滑出按钮 → 松开
		var drag_out := InputEventScreenDrag.new()
		drag_out.index = 3
		drag_out.position = Vector2(100, 100)
		hud_t._input(drag_out)
		if hud_t.is_attack_held():
			print("UI_TEST fail v29test drag out did not clear hold")
			ok = false
		# 触屏松开
		ev.pressed = false
		hud_t._input(ev)
		if hud_t.is_attack_held():
			print("UI_TEST fail v29test touch release still held")
			ok = false
		# 鼠标按下/松开（Button 信号）
		var n0: int = int(press_ev[0])
		btn_a.button_down.emit()
		if not hud_t.is_attack_held() or press_ev[0] != n0 + 1:
			print("UI_TEST fail v29test mouse down held=", hud_t.is_attack_held(), " n=", press_ev[0], " want=", n0 + 1)
			ok = false
		btn_a.button_up.emit()
		if hud_t.is_attack_held():
			print("UI_TEST fail v29test mouse up still held")
			ok = false
		# 切隐藏/失活清空按住
		btn_a.button_down.emit()
		hud_t.set_active(false)
		if hud_t.is_attack_held():
			print("UI_TEST fail v29test set_active(false) kept hold")
			ok = false
	hud_t.queue_free()
	await _wait(0.08)

	# ---- 3) 战斗：AK-47 按住连发 60 发/秒（30 发弹匣约 0.5 秒打空 + 逐发伤害）----
	_prep_story_state("2009-03-03")
	TimeSystem.begin("2009-03-03", "late_night")
	GameState.add_weapon("ak47")
	GameState.equip_weapon("ak47")
	await _enter_mirror_dungeon(1, "debug")
	var ready_c := await _wait_until(func() -> bool:
		return current_stage == STAGE_DUNGEON and _dungeon_active and not busy and player != null and not player.locked and _stage_action_combat() != null, 45.0)
	if not ready_c:
		print("UI_TEST fail v29test dungeon not ready stage=", current_stage, " active=", _dungeon_active, " busy=", busy)
		ok = false
	else:
		var c := _stage_action_combat()
		c.auto = false
		await _wait(0.15)
		c._clear_enemies()
		c._clear_teammates()
		c._loaded_weapon_key = ""
		c._load_weapon()
		if c.w_type != "ranged" or not c.w_auto_fire or absf(c.w_fire_rate - 60.0) > 0.01:
			print("UI_TEST fail v29test ak loaded auto=", c.w_auto_fire, " rate=", c.w_fire_rate, " type=", c.w_type)
			ok = false
		var e_test: Dictionary = c._spawn_enemy(player.position + Vector3(0.0, 0.0, 3.0), "mirror_shard")
		e_test["hp"] = 100000.0
		e_test["max_hp"] = 100000.0
		e_test["knockback"] = 0.0
		e_test["state"] = "stagger"
		e_test["t"] = 30.0
		e_test["stagger_total"] = 30.0
		var hit_dmg := c._weapon_damage() * c.w_stagger_bonus
		var hp_start := float(e_test.hp)
		c.ammo = 30
		c.reserve = 90
		c._write_ammo_state()
		c._attack_t = -1.0
		c._attack_cd = 0.0
		c._pending_shots.clear()
		action_hud._attack_held = true
		var t0 := Time.get_ticks_msec()
		c.try_attack()
		var got_20 := await _wait_until(func() -> bool: return c.ammo <= 20 or c.is_reloading(), 1.5)
		var dt_20 := Time.get_ticks_msec() - t0
		if not got_20 or c.ammo > 20 or dt_20 > 600 or dt_20 < 30:
			print("UI_TEST fail v29test ak hold 10 shots ok=", got_20, " ammo=", c.ammo, " ms=", dt_20)
			ok = false
		var emptied := await _wait_until(func() -> bool: return c.ammo <= 0 or c.is_reloading(), 1.5)
		action_hud._attack_held = false
		var dt_empty := Time.get_ticks_msec() - t0
		if not emptied or c.ammo != 0 or not c.is_reloading() or dt_empty > 1500:
			print("UI_TEST fail v29test ak hold empty ok=", emptied, " ammo=", c.ammo, " reloading=", c.is_reloading(), " ms=", dt_empty)
			ok = false
		await _wait(0.35)
		var dmg_done := hp_start - float(e_test.hp)
		if dmg_done < hit_dmg * 27.0 or dmg_done > hit_dmg * 31.0:
			print("UI_TEST fail v29test ak rapid dmg=", dmg_done, " per_hit=", hit_dmg, " hits≈", dmg_done / maxf(hit_dmg, 0.01))
			ok = false
		# 松手后不再开火：等待换弹完成，弹药 30/60 且敌人血量不再变化
		await _wait(c.reload_time + 0.25)
		var hp_after_reload := float(e_test.hp)
		if c.is_reloading() or c.ammo != 30 or c.reserve != 60:
			print("UI_TEST fail v29test ak reload after auto reloading=", c.is_reloading(), " ammo=", c.ammo, " res=", c.reserve)
			ok = false
		await _wait(0.25)
		if float(e_test.hp) < hp_after_reload - 0.01 or c.ammo != 30:
			print("UI_TEST fail v29test ak kept firing after release hp=", e_test.hp, "/", hp_after_reload, " ammo=", c.ammo)
			ok = false

		# ---- 4) 手枪：按住也连发但明显慢于 AK-47（约 8 发/秒）----
		GameState.add_weapon("pistol")
		GameState.equip_weapon("pistol")
		c._loaded_weapon_key = ""
		c._load_weapon()
		if not c.w_auto_fire or absf(c.w_fire_rate - 8.0) > 0.01:
			print("UI_TEST fail v29test pistol loaded auto=", c.w_auto_fire, " rate=", c.w_fire_rate)
			ok = false
		c.ammo = 12
		c.reserve = 24
		c._write_ammo_state()
		c._attack_t = -1.0
		c._attack_cd = 0.0
		c._pending_shots.clear()
		action_hud._attack_held = true
		c.try_attack()
		await _wait(0.35)
		action_hud._attack_held = false
		var pistol_used := 12 - c.ammo
		if pistol_used < 2 or pistol_used > 5:
			print("UI_TEST fail v29test pistol hold used=", pistol_used, " ammo=", c.ammo)
			ok = false
		var pistol_ammo_after := c.ammo
		await _wait(0.2)
		if c.ammo != pistol_ammo_after:
			print("UI_TEST fail v29test pistol kept firing after release ", c.ammo, " vs ", pistol_ammo_after)
			ok = false

		# ---- 5) 霰弹枪：按住更慢（约 1.25 发/秒，1 秒只多打 1 发）----
		GameState.add_weapon("shotgun")
		GameState.equip_weapon("shotgun")
		c._loaded_weapon_key = ""
		c._load_weapon()
		if not c.w_auto_fire or c.w_fire_rate <= 0.0 or c.w_fire_rate >= 8.0:
			print("UI_TEST fail v29test shotgun loaded auto=", c.w_auto_fire, " rate=", c.w_fire_rate)
			ok = false
		c.ammo = 8
		c.reserve = 32
		c._write_ammo_state()
		c._attack_t = -1.0
		c._attack_cd = 0.0
		c._pending_shots.clear()
		action_hud._attack_held = true
		c.try_attack()
		await _wait(1.0)
		action_hud._attack_held = false
		var shotgun_used := 8 - c.ammo
		if shotgun_used < 2 or shotgun_used > 3:
			print("UI_TEST fail v29test shotgun hold used=", shotgun_used, " ammo=", c.ammo)
			ok = false
		await _wait(0.15)

		# ---- 6) 狙击枪：半自动，按住也只打第一发 ----
		GameState.add_weapon("sniper")
		GameState.equip_weapon("sniper")
		c._loaded_weapon_key = ""
		c._load_weapon()
		if c.w_auto_fire:
			print("UI_TEST fail v29test sniper loaded auto_fire=true")
			ok = false
		c.ammo = 5
		c.reserve = 30
		c._write_ammo_state()
		c._attack_t = -1.0
		c._attack_cd = 0.0
		c._pending_shots.clear()
		action_hud._attack_held = true
		c.try_attack()
		await _wait(0.45)
		action_hud._attack_held = false
		if c.ammo != 4:
			print("UI_TEST fail v29test sniper hold ammo=", c.ammo, " want=4")
			ok = false
		await _wait(0.15)
		c._clear_enemies()

	# ---- 收尾 ----
	GameState.suppress_affection_notify = false
	GameState.reset()
	TimeSystem.reset()
	current_stage = STAGE_TITLE
	_active_panel = ""
	dialogue.auto_play = false
	print("UI_TEST v29test ", "OK" if ok else "FAIL")
	get_tree().quit()


## 调试/截图：直接进入镜界第 f 层地牢（--stage=dungeon[ _N ]）
## 调试/截图：把林昼设为指定等级（1..20），按正常升级公式补发经验并校正生命上限
func _debug_apply_level(lv: int) -> void:
	var n := clampi(lv, 1, GameState.MAX_LEVEL)
	GameState.level = 1
	GameState.xp = 0
	GameState.stats["max_hp"] = GameState.max_hp_for("lin_zhou")
	GameState.stats["hp"] = int(GameState.stats["max_hp"])
	var need := 0
	for l in range(1, n):
		need += GameState.xp_to_next(l)
	if need > 0:
		GameState.add_xp(need)


func _debug_enter_dungeon(f: int) -> void:
	_prep_story_state("2009-03-03")
	TimeSystem.begin("2009-03-03", "late_night")
	_daily3d_active = false
	_daily3d_date = ""
	_daily3d_phase = ""
	# 截图/调试：--weapon=ak47 --debug-level=8 在地牢调试入口仍生效（_prep_story_state 会重置 GameState）
	if _debug_weapon != "":
		GameState.add_weapon(_debug_weapon)
		GameState.equip_weapon(_debug_weapon)
	if _debug_level > 0:
		_debug_apply_level(_debug_level)
	_enter_mirror_dungeon(f, "debug")


## 调试/截图：进入第 floor_no 层并直接打开地牢商人面板（--stage=merchant）
func _debug_enter_merchant(floor_no := 3) -> void:
	_prep_story_state("2009-03-03")
	TimeSystem.begin("2009-03-03", "late_night")
	_daily3d_active = false
	_daily3d_date = ""
	_daily3d_phase = ""
	await _enter_mirror_dungeon(floor_no, "debug")
	if not _dungeon_active:
		return
	var ok := await _wait_until(func() -> bool:
		return current_stage == STAGE_DUNGEON and _dungeon_active and not busy and player != null and not player.locked, 30.0)
	if ok:
		_dungeon_shop_choice({"id": "debug_merchant", "type": "shop", "event": "shop"})


## 调试自测（v1.6）：--ui-test=dungeonflow
##  - 校验 200 层布局数据（连通/至少两个出口 + 下一层入口/怪物多样性/Boss 层）
##  - 自动进入第 15 层（Boss 层）清完所有战斗房 + Boss → 走下一层镜梯；验证地牢流程/奖励/信号
func _debug_dungeon_flow_test() -> void:
	var ok := true
	# 1) 200 层布局数据校验
	var path := "res://data/mirror_floors.json"
	if not FileAccess.file_exists(path):
		print("UI_TEST fail dungeonflow data missing")
		ok = false
	else:
		var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not (raw is Dictionary):
			print("UI_TEST fail dungeonflow data invalid")
			ok = false
		else:
			var data: Dictionary = raw
			var floors: Array = data.get("floors", [])
			if floors.size() != 200:
				print("UI_TEST fail dungeonflow floors=", floors.size())
				ok = false
			var seen_kinds := {}
			var boss_floors := 0
			for fv in floors:
				if not (fv is Dictionary):
					ok = false
					continue
				var fd: Dictionary = fv
				var fn := int(fd.get("floor", 0))
				var fm: Dictionary = {}
				var rooms: Array = fd.get("rooms", [])
				if rooms.size() < 5:
					print("UI_TEST fail dungeonflow floor=", fn, " rooms=", rooms.size())
					ok = false
				for rv in rooms:
					if not (rv is Dictionary):
						continue
					var rd: Dictionary = rv
					var rid := str(rd.get("id", ""))
					fm[rid] = rd
					for mv in rd.get("monsters", []):
						seen_kinds[str(mv)] = true
				# 房间类型与三个传送点
				var portals: Dictionary = fd.get("portals", {})
				var has_return := false
				var has_next := false
				var has_rift := false
				for key in ["return", "next", "rift"]:
					var pid := str(portals.get(key, ""))
					if pid != "" and fm.has(pid):
						var pr: Dictionary = fm[pid]
						if str(pr.get("portal", "")) == key:
							if key == "return":
								has_return = true
							elif key == "next":
								has_next = true
							elif key == "rift":
								has_rift = true
				if not has_return or not has_next or not has_rift:
					print("UI_TEST fail dungeonflow floor=", fn, " portals return=", has_return, " next=", has_next, " rift=", has_rift)
					ok = false
				# 连通性（从入口 BFS）
				var start := ""
				for rid2 in fm.keys():
					if str((fm[rid2] as Dictionary).get("type", "")) == "entrance":
						start = str(rid2)
						break
				if start == "":
					print("UI_TEST fail dungeonflow floor=", fn, " no entrance")
					ok = false
				else:
					var vis := {start: true}
					var q: Array = [start]
					while not q.is_empty():
						var cur: String = str(q.pop_front())
						for lv in (fm[cur] as Dictionary).get("links", []):
							var ls := str(lv)
							if fm.has(ls) and not vis.has(ls):
								vis[ls] = true
								q.append(ls)
					if vis.size() != fm.size():
						print("UI_TEST fail dungeonflow floor=", fn, " disconnected ", vis.size(), "/", fm.size())
						ok = false
				if bool(fd.get("is_boss", false)):
					boss_floors += 1
			if boss_floors < 30:
				print("UI_TEST fail dungeonflow boss_floors=", boss_floors)
				ok = false
			if seen_kinds.size() < 10:
				print("UI_TEST fail dungeonflow monster kinds=", seen_kinds.size())
				ok = false
			print("DUNGEON_TEST floors=", floors.size(), " boss_floors=", boss_floors, " monster_kinds=", seen_kinds.size())
	# 2) 自动运行第 15 层（Boss 层：小怪 + 守卫 + 下一层镜梯）
	dialogue.auto_play = true
	_auto_story = true
	_auto_combat = true
	_prep_story_state("2009-03-03")
	TimeSystem.begin("2009-03-03", "late_night")
	var floor0 := GameState.mirror_floor
	var cur0 := GameState.currency
	var finished := [false]
	var fin_reason := [""]
	var cb := func(reason: String) -> void:
		finished[0] = true
		fin_reason[0] = reason
	if not dungeon_run_finished.is_connected(cb):
		dungeon_run_finished.connect(cb)
	_run_story_dungeon(15)
	var saw_stage := [false]
	var saw_rooms := [0]
	var saw_boss := [false]
	var saw_cleared_rooms := [false]
	var df_cond := func() -> bool:
		if current_stage == STAGE_DUNGEON and _dungeon_active:
			saw_stage[0] = true
			var st := stage_obj as MirrorDungeonStage
			if st != null:
				saw_rooms[0] = st.rooms.size()
				if str(st.boss_kind) == "shard_guardian":
					saw_boss[0] = true
				var cleared_n := 0
				for rid in st.room_order:
					if bool((st.get_room(rid) as Dictionary).get("cleared", false)):
						cleared_n += 1
				if cleared_n >= 3:
					saw_cleared_rooms[0] = true
		return finished[0]
	var t_ok := await _wait_until(df_cond, 300.0)
	if dungeon_run_finished.is_connected(cb):
		dungeon_run_finished.disconnect(cb)
	if not t_ok or not finished[0]:
		print("UI_TEST fail dungeonflow run finished=", finished[0], " stage=", current_stage, " floor=", _dungeon_floor)
		ok = false
	else:
		if not saw_stage[0] or saw_rooms[0] < 5 or not saw_boss[0]:
			print("UI_TEST fail dungeonflow stage=", saw_stage[0], " rooms=", saw_rooms[0], " boss=", saw_boss[0])
			ok = false
		if not saw_cleared_rooms[0]:
			print("UI_TEST fail dungeonflow no rooms cleared")
			ok = false
		if GameState.mirror_floor < 15 or GameState.currency <= cur0:
			print("UI_TEST fail dungeonflow rewards floor=", floor0, "->", GameState.mirror_floor, " cur=", cur0, "->", GameState.currency)
			ok = false
		if str(fin_reason[0]) == "":
			print("UI_TEST fail dungeonflow finish reason empty")
			ok = false
		print("DUNGEON_TEST ran floor=15 reason=", fin_reason[0], " floor_now=", GameState.mirror_floor, " cur=", GameState.currency)
	dialogue.auto_play = false
	_auto_story = false
	_auto_combat = false
	print("UI_TEST dungeonflow ", "OK" if ok else "FAIL")
	get_tree().quit()


## 调试自测：--ui-test=ridetest（上学路途：双车道靠右 / 对向车流 / 房子滚动 / 堵车事件对白与动画）
func _debug_ride_test() -> void:
	var ok := true
	var orig_auto := dialogue.auto_play
	dialogue.auto_play = false
	_auto_story = false
	_auto_combat = false
	_daily3d_active = false
	_daily3d_phase = ""
	_debug_enter_ride()
	await _wait(0.25)
	var st := stage_obj as SchoolRideStage
	if st == null:
		print("UI_TEST fail ridetest stage missing")
		ok = false
	else:
		var snap := st.debug_snapshot()
		var lane_z := float(snap.get("lane_z", 0.0))
		# 1) 本车在右车道（靠画面下方 z>0）；同向车同车道；对向车在另一车道（z<0）且车头朝 -X
		if float(snap.get("car_z", 0.0)) <= 0.5:
			print("UI_TEST fail ridetest car not in right lane z=", snap.get("car_z", 0.0))
			ok = false
		var same_z: Array = snap.get("same_z", [])
		if same_z.is_empty():
			print("UI_TEST fail ridetest no same-lane traffic")
			ok = false
		for z_v in same_z:
			if absf(float(z_v) - lane_z) > 0.05:
				print("UI_TEST fail ridetest same-lane car z=", z_v)
				ok = false
		var onc: Array = snap.get("oncoming", [])
		if onc.size() < 3:
			print("UI_TEST fail ridetest oncoming count=", onc.size())
			ok = false
		for ov in onc:
			var od: Dictionary = ov
			if float(od.get("z", 0.0)) >= -0.5:
				print("UI_TEST fail ridetest oncoming z=", od.get("z", 0.0))
				ok = false
			var yaw := float(od.get("yaw", 0.0))
			if absf(absf(yaw) - PI) > 0.05:
				print("UI_TEST fail ridetest oncoming not facing -X yaw=", yaw)
				ok = false
		# 2) 对向车与房子都在移动（房子不再静止）
		var hx_arr0: Array = snap.get("houses_x", [])
		var hx0 := float(hx_arr0[0]) if hx_arr0.size() > 0 else 0.0
		var ox0 := float((onc[0] as Dictionary).get("x", 0.0)) if onc.size() > 0 else 0.0
		await _wait(0.25)
		var snap2 := st.debug_snapshot()
		var hx_arr1: Array = snap2.get("houses_x", [])
		var hx1 := float(hx_arr1[0]) if hx_arr1.size() > 0 else 0.0
		var onc2: Array = snap2.get("oncoming", [])
		var ox1 := float((onc2[0] as Dictionary).get("x", 0.0)) if onc2.size() > 0 else 0.0
		if absf(ox1 - ox0) < 0.05:
			print("UI_TEST fail ridetest oncoming not moving dx=", ox1 - ox0)
			ok = false
		if absf(hx1 - hx0) < 0.05:
			print("UI_TEST fail ridetest houses not moving dx=", hx1 - hx0)
			ok = false
		# 3) 堵车动画：减速到停 + 刹车灯亮 → 恢复行驶
		st.start_traffic_jam()
		await _wait(1.45)
		var sj := st.debug_snapshot()
		if not bool(sj.get("jam_active", false)) or float(sj.get("speed_factor", 1.0)) > 0.08:
			print("UI_TEST fail ridetest jam did not stop active=", sj.get("jam_active"), " speed=", sj.get("speed_factor"))
			ok = false
		if not bool(sj.get("brakes_on", false)):
			print("UI_TEST fail ridetest jam brake lights off")
			ok = false
		st.end_traffic_jam()
		await _wait(1.75)
		var sj2 := st.debug_snapshot()
		if bool(sj2.get("jam_active", true)) or float(sj2.get("speed_factor", 0.0)) < 0.9:
			print("UI_TEST fail ridetest jam did not resume active=", sj2.get("jam_active"), " speed=", sj2.get("speed_factor"))
			ok = false
		if bool(sj2.get("brakes_on", true)):
			print("UI_TEST fail ridetest brake lights stuck on")
			ok = false
		# 4) 堵车台词：5 句、爸爸抱怨/林昼发问/爸爸安慰/赶上 + i18n key
		var lines := _ride_jam_lines()
		if lines.size() != 5:
			print("UI_TEST fail ridetest jam lines=", lines.size())
			ok = false
		else:
			if str((lines[1] as Dictionary).get("speaker", "")) != "lin_yue" \
					or str((lines[3] as Dictionary).get("speaker", "")) != "lin_yue" \
					or str((lines[2] as Dictionary).get("speaker", "")) != "lin_zhou":
				print("UI_TEST fail ridetest jam line speakers")
				ok = false
			for i in lines.size():
				var key := "ui.ride.jam.%d" % i
				if str((lines[i] as Dictionary).get("key", "")) != key or str((lines[i] as Dictionary).get("text", "")) == "":
					print("UI_TEST fail ridetest jam line key=", key)
					ok = false
			if not Loc.has_key("ui.ride.jam.1"):
				print("UI_TEST fail ridetest jam i18n missing")
				ok = false
		# 5) 事件流程（强制触发）：停车 → 对白 → 恢复 → 同一场景不重复触发
		_debug_enter_ride()
		await _wait(0.25)
		st = stage_obj as SchoolRideStage
		if st == null:
			print("UI_TEST fail ridetest re-enter stage missing")
			ok = false
		else:
			dialogue.auto_play = true
			await _maybe_ride_traffic_jam("daily", true)
			await _wait(0.1)
			var se := st.debug_snapshot()
			if not bool(se.get("jam_played", false)) or bool(se.get("jam_active", true)) or float(se.get("speed_factor", 0.0)) < 0.8:
				print("UI_TEST fail ridetest jam event played=", se.get("jam_played"), " active=", se.get("jam_active"), " speed=", se.get("speed_factor"))
				ok = false
			var before := float(se.get("speed_factor", 1.0))
			await _maybe_ride_traffic_jam("daily", true)
			var sr := st.debug_snapshot()
			if bool(sr.get("jam_active", false)) or float(sr.get("speed_factor", 0.0)) < before - 0.01:
				print("UI_TEST fail ridetest jam retriggered")
				ok = false
	dialogue.auto_play = orig_auto
	print("UI_TEST ridetest ", "OK" if ok else "FAIL")
	get_tree().quit()


## 调试自测：--ui-test=floortest（镜界地牢内调试菜单「快速升一层楼 / 快速下一层楼」）
func _debug_floor_jump_test() -> void:
	var ok := true
	dialogue.auto_play = false
	_auto_story = false
	_auto_combat = false
	_debug_enter_dungeon(3)
	var ready_ok := await _wait_until(func() -> bool:
		return current_stage == STAGE_DUNGEON and _dungeon_active and not busy and player != null and not player.locked, 45.0)
	if not ready_ok:
		print("UI_TEST fail floortest enter dungeon stage=", current_stage, " active=", _dungeon_active, " floor=", _dungeon_floor)
		ok = false
	else:
		await _wait(0.2)
		_open_debug_panel_for_test()
		await _wait(0.2)
		if settings_panel == null or not settings_panel.is_open() or settings_panel._debug_menu == null:
			print("UI_TEST fail floortest settings debug open")
			ok = false
		else:
			var dm := settings_panel._debug_menu
			var up := dm.find_child("Btn_FloorUp", true, false) as Button
			var dn := dm.find_child("Btn_FloorDown", true, false) as Button
			if up == null or dn == null or not dm.in_dungeon or dm.dungeon_floor != 3:
				print("UI_TEST fail floortest floor buttons missing in_dungeon=", dm.in_dungeon, " floor=", dm.dungeon_floor)
				ok = false
			else:
				if up.disabled or dn.disabled:
					print("UI_TEST fail floortest buttons disabled at floor 3")
					ok = false
				up.pressed.emit()
				var up_ok := await _wait_until(func() -> bool:
					return _dungeon_floor == 4 and _dungeon_active and current_stage == STAGE_DUNGEON and not busy and not settings_panel.is_open(), 20.0)
				if not up_ok or _dungeon_context != "debug" or (player != null and player.locked):
					print("UI_TEST fail floortest floor up ok=", up_ok, " floor=", _dungeon_floor, " ctx=", _dungeon_context, " locked=", (player != null and player.locked))
					ok = false
			if ok:
				await _wait(0.15)
				_open_debug_panel_for_test()
				await _wait(0.2)
				if settings_panel._debug_menu == null:
					print("UI_TEST fail floortest debug reopen")
					ok = false
				else:
					var dm2 := settings_panel._debug_menu
					var dn2 := dm2.find_child("Btn_FloorDown", true, false) as Button
					if dm2.dungeon_floor != 4 or dn2 == null:
						print("UI_TEST fail floortest reopen floor=", dm2.dungeon_floor)
						ok = false
					else:
						dn2.pressed.emit()
						var dn_ok := await _wait_until(func() -> bool:
							return _dungeon_floor == 3 and _dungeon_active and not busy and not settings_panel.is_open(), 20.0)
						if not dn_ok or _dungeon_context != "debug":
							print("UI_TEST fail floortest floor down ok=", dn_ok, " floor=", _dungeon_floor, " ctx=", _dungeon_context)
							ok = false
		# 边界：跳到第 1 层 → 「下一层楼」禁用；跳到第 200 层 → 「升一层楼」禁用
		if ok:
			await _wait(0.15)
			await _on_debug_dungeon_floor_step(-10)
			var f1_ok := await _wait_until(func() -> bool:
				return _dungeon_floor == 1 and _dungeon_active and not busy and not settings_panel.is_open(), 20.0)
			if not f1_ok:
				print("UI_TEST fail floortest jump floor 1 ok=", f1_ok, " floor=", _dungeon_floor)
				ok = false
			else:
				_open_debug_panel_for_test()
				await _wait(0.2)
				if settings_panel._debug_menu != null:
					var d1 := settings_panel._debug_menu.find_child("Btn_FloorDown", true, false) as Button
					var u1 := settings_panel._debug_menu.find_child("Btn_FloorUp", true, false) as Button
					if d1 == null or not d1.disabled or u1 == null or u1.disabled:
						print("UI_TEST fail floortest floor 1 buttons disabled state")
						ok = false
				await _on_debug_dungeon_floor_step(-1)
				await _wait(0.25)
				if _dungeon_floor != 1 or settings_panel.is_open():
					print("UI_TEST fail floortest floor 1 clamp floor=", _dungeon_floor)
					ok = false
			await _wait(0.15)
			await _on_debug_dungeon_floor_step(199)
			var f200_ok := await _wait_until(func() -> bool:
				return _dungeon_floor == 200 and _dungeon_active and not busy, 20.0)
			if not f200_ok:
				print("UI_TEST fail floortest jump floor 200 ok=", f200_ok, " floor=", _dungeon_floor)
				ok = false
			else:
				_open_debug_panel_for_test()
				await _wait(0.2)
				if settings_panel._debug_menu != null:
					var u2 := settings_panel._debug_menu.find_child("Btn_FloorUp", true, false) as Button
					if u2 == null or not u2.disabled:
						print("UI_TEST fail floortest floor 200 up should be disabled")
						ok = false
				await _on_debug_dungeon_floor_step(1)
				await _wait(0.25)
				if _dungeon_floor != 200 or settings_panel.is_open():
					print("UI_TEST fail floortest floor 200 clamp floor=", _dungeon_floor)
					ok = false
		# 非地牢里调试菜单不显示楼层按钮
		await _wait(0.15)
		_debug_jump("ride")
		await _wait(0.2)
		_open_debug_panel_for_test()
		await _wait(0.15)
		if settings_panel._debug_menu != null and settings_panel._debug_menu.find_child("Btn_FloorUp", true, false) != null:
			print("UI_TEST fail floortest floor buttons shown outside dungeon")
			ok = false
		if settings_panel.is_open():
			settings_panel.close()
	dialogue.auto_play = false
	_auto_story = false
	_auto_combat = false
	print("UI_TEST floortest ", "OK" if ok else "FAIL")
	get_tree().quit()


## 调试自测（v1.11）：--ui-test=mirroruitest
##  - 镜界地牢里右上角三图标可见、可打开背包/状态面板（修复图标凭空消失）
##  - 面板打开期间实时战斗暂停；背包使用绷带回血后关闭面板，ActionCombat 血量同步
func _debug_mirror_ui_test() -> void:
	var ok := true
	dialogue.auto_play = false
	_auto_story = false
	_auto_combat = false
	_debug_enter_dungeon(1)
	var ready_ok := await _wait_until(func() -> bool:
		return current_stage == STAGE_DUNGEON and _dungeon_active and not busy and player != null and not player.locked and action_hud != null and action_hud.visible, 45.0)
	if not ready_ok:
		print("UI_TEST fail mirroruitest enter stage=", current_stage, " active=", _dungeon_active, " busy=", busy, " hud=", (action_hud != null and action_hud.visible))
		ok = false
	else:
		var c := _stage_action_combat()
		if c == null:
			print("UI_TEST fail mirroruitest no combat node")
			ok = false
		await _wait(0.25)
		if not _menu_allowed() or top_menu == null or not top_menu.visible:
			print("UI_TEST fail mirroruitest menu allowed=", _menu_allowed(), " visible=", (top_menu != null and top_menu.visible))
			ok = false
		var tb: Button = null
		var ts: Button = null
		var tg: Button = null
		if top_menu != null:
			tb = top_menu.get_node_or_null("TopMenuRoot/Btn_backpack") as Button
			ts = top_menu.get_node_or_null("TopMenuRoot/Btn_status") as Button
			tg = top_menu.get_node_or_null("TopMenuRoot/Btn_settings") as Button
		if tb == null or not tb.visible or ts == null or not ts.visible or tg == null or not tg.visible:
			print("UI_TEST fail mirroruitest top buttons missing")
			ok = false
		if c != null:
			# 模拟受伤到 40 HP，背包里用绷带回血
			GameState.stats["hp"] = 40
			c._player_hp = 40
			c._update_party_hud()
			GameState.add_item("bandage", 1)
			if not GameState.can_use_item("bandage") or not GameState.in_mirror_world:
				print("UI_TEST fail mirroruitest bandage unusable in_mirror=", GameState.in_mirror_world)
				ok = false
			var t_before := c._t
			_on_menu_panel_requested("backpack")
			await _wait(0.2)
			if not (backpack_panel.is_open() and _active_panel == "backpack" and c.ui_paused and not top_menu.visible and player != null and player.locked):
				print("UI_TEST fail mirroruitest backpack open active=", _active_panel, " paused=", c.ui_paused, " top_vis=", top_menu.visible, " locked=", (player != null and player.locked))
				ok = false
			await _wait(0.3)
			if absf(c._t - t_before) > 0.001:
				print("UI_TEST fail mirroruitest combat not paused t=", t_before, "->", c._t)
				ok = false
			backpack_panel._on_use_item("bandage")
			await _wait(0.1)
			if GameState.stat("hp") != 80:
				print("UI_TEST fail mirroruitest heal hp=", GameState.stat("hp"))
				ok = false
			backpack_panel.close()
			await _wait(0.15)
			if c.ui_paused or _active_panel != "" or not top_menu.visible or int(c._player_hp) != 80:
				print("UI_TEST fail mirroruitest resume paused=", c.ui_paused, " active=", _active_panel, " top_vis=", top_menu.visible, " combat_hp=", c._player_hp)
				ok = false
			# 状态面板 → 子面板 → 返回状态面板 → 关闭：期间保持暂停，关闭后才恢复
			_on_menu_panel_requested("status")
			await _wait(0.2)
			if not status_hub.is_open() or not c.ui_paused:
				print("UI_TEST fail mirroruitest status open=", status_hub.is_open(), " paused=", c.ui_paused)
				ok = false
			_on_hub_tile_requested("backpack")
			await _wait(0.2)
			if _active_panel != "backpack" or not c.ui_paused:
				print("UI_TEST fail mirroruitest sub open active=", _active_panel, " paused=", c.ui_paused)
				ok = false
			backpack_panel.close()
			await _wait(0.2)
			if _active_panel != "status" or not c.ui_paused or not status_hub.visible:
				print("UI_TEST fail mirroruitest back hub active=", _active_panel, " paused=", c.ui_paused, " hub_vis=", status_hub.visible)
				ok = false
			status_hub.close()
			await _wait(0.2)
			if c.ui_paused or _active_panel != "":
				print("UI_TEST fail mirroruitest hub close paused=", c.ui_paused, " active=", _active_panel)
				ok = false
			if int(c._player_hp) != 80:
				print("UI_TEST fail mirroruitest hp after close=", c._player_hp)
				ok = false
			# 状态面板 → 背包使用返地灵：离开后不应残留状态/背包面板或 _active_panel
			GameState.add_item("return_orb", 1)
			_on_menu_panel_requested("status")
			await _wait(0.2)
			_on_hub_tile_requested("backpack")
			await _wait(0.2)
			backpack_panel._on_use_item("return_orb")
			await _wait(1.9)
			if _dungeon_active or _active_panel != "" or status_hub.is_open() or backpack_panel.is_open():
				print("UI_TEST fail mirroruitest return orb leftovers active_dungeon=", _dungeon_active, " active=", _active_panel, " hub=", status_hub.is_open(), " bag=", backpack_panel.is_open())
				ok = false
	dialogue.auto_play = false
	_auto_story = false
	_auto_combat = false
	print("UI_TEST mirroruitest ", "OK" if ok else "FAIL")
	get_tree().quit()


## 调试自测：凌晨 2:47 卧室出生 + 家里全高墙自动剖切（--ui-test=hometest）
func _debug_home_test() -> void:
	var ok := true
	dialogue.auto_play = false
	_prep_story_state("2009-03-03")
	TimeSystem.begin("2009-03-03", "late_night")
	_daily3d_active = true
	_daily3d_date = "2009-03-03"
	_daily3d_phase = "night_home"
	_daily3d_enter_night_home()
	var arr_ok := await _wait_until(func() -> bool: return current_stage == STAGE_HOME and stage_obj is HomeStage and dialogue.active and player != null, 30.0)
	if not arr_ok:
		print("UI_TEST fail hometest night home enter stage=", current_stage, " phase=", _daily3d_phase)
		ok = false
	else:
		if player.position.distance_to(HomeStage.BED_SIDE_POINT) > 0.35:
			print("UI_TEST fail hometest night spawn pos=", player.position, " want=", HomeStage.BED_SIDE_POINT)
			ok = false
		var home := stage_obj as HomeStage
		var up_m := home.get_node_or_null("CutUpper_m24") as Node3D
		var cap_m := home.get_node_or_null("CutCap_m24") as Node3D
		var up_z := home.get_node_or_null("CutUpper_z00") as Node3D
		var cap_z := home.get_node_or_null("CutCap_z00") as Node3D
		if up_m == null or cap_m == null or up_z == null or cap_z == null:
			print("UI_TEST fail hometest cutaway groups missing")
			ok = false
		else:
			if not up_m.visible or cap_m.visible or not up_z.visible or cap_z.visible:
				print("UI_TEST fail hometest initial wall state m=", up_m.visible, "/", cap_m.visible, " z=", up_z.visible, "/", cap_z.visible)
				ok = false
			# 玩家在厨房贴近 z=-2.4 墙北侧 → 自动剖切
			player.position = Vector3(-3.25, 0.0, -3.2)
			await get_tree().process_frame
			await get_tree().process_frame
			if up_m.visible or not cap_m.visible:
				print("UI_TEST fail hometest m24 cutaway not applied")
				ok = false
			# 玩家在卧室深处（距 z=0 墙 2m）→ 两处墙都恢复全高
			player.position = Vector3(3.5, 0.0, -2.0)
			await get_tree().process_frame
			await get_tree().process_frame
			if not up_m.visible or cap_m.visible or not up_z.visible or cap_z.visible:
				print("UI_TEST fail hometest cutaway not restored m=", up_m.visible, "/", cap_m.visible, " z=", up_z.visible, "/", cap_z.visible)
				ok = false
			# 玩家在卧室南侧贴近 z=0 墙北侧 → z00 自动剖切
			player.position = Vector3(2.55, 0.0, -0.9)
			await get_tree().process_frame
			await get_tree().process_frame
			if up_z.visible or not cap_z.visible:
				print("UI_TEST fail hometest z00 cutaway not applied")
				ok = false
			# 周末夜晚活动结束后把玩家挪回卧室
			player.position = HomeStage.LIVING_POINT
			_move_player_to_bedroom()
			if player.position.distance_to(HomeStage.BED_SIDE_POINT) > 0.05:
				print("UI_TEST fail hometest move bedroom pos=", player.position)
				ok = false
	_daily3d_active = false
	_daily3d_phase = ""
	if dialogue.active:
		dialogue.cancel()
	await _wait(0.1)
	_unlock_player()
	GameState.set_objective("")
	print("UI_TEST hometest ", "OK" if ok else "FAIL")
	get_tree().quit()


## 调试自测：怪物图鉴（--ui-test=bestiarytest）
## 锁定/解锁、状态面板替换 ???、博士赠予 flag、ActionCombat 遭遇记录、详情/未解锁显示、随存档往返与明文写入、旧档迁移
func _debug_bestiary_test() -> void:
	var ok := true
	dialogue.auto_play = false
	_prep_story_state("2009-03-02")
	TimeSystem.begin("2009-03-02", "morning")
	GameState.flags.erase("monster_compendium")
	GameState.monsters_seen.clear()
	if GameState.compendium_unlocked():
		print("UI_TEST fail bestiary unlocked on 3/2 before doctor")
		ok = false
	var sc := DialogueDB.scene("c2_01_05b")
	var found_gift := false
	for ln_v in sc.get("lines", []):
		if ln_v is Dictionary:
			var eff: Variant = (ln_v as Dictionary).get("effect", {})
			if eff is Dictionary and str((eff as Dictionary).get("flag", "")) == "monster_compendium":
				found_gift = true
	if not found_gift:
		print("UI_TEST fail bestiary doctor gift flag missing in c2_01_05b")
		ok = false
	if GameState.monster_ids().size() < 14:
		print("UI_TEST fail bestiary monster count=", GameState.monster_ids().size())
		ok = false
	# 3/2 尚未获得：图鉴面板显示锁定页
	_debug_jump("home")
	await _wait(0.3)
	_on_menu_panel_requested("status")
	await _wait(0.15)
	if status_hub == null or status_hub.find_child("Tile_compendium", true, false) == null or status_hub.find_child("Tile_mystery", true, false) != null:
		print("UI_TEST fail bestiary hub tile missing / mystery still present")
		ok = false
	_on_hub_tile_requested("compendium")
	await _wait(0.15)
	if not compendium_panel.is_open() or _active_panel != "compendium" or not compendium_panel.is_locked():
		print("UI_TEST fail bestiary locked open=", compendium_panel.is_open(), " active=", _active_panel, " locked=", compendium_panel.is_locked())
		ok = false
	compendium_panel.close()
	await _wait(0.15)
	if not status_hub.visible or _active_panel != "status":
		print("UI_TEST fail bestiary close locked back to hub active=", _active_panel)
		ok = false
	status_hub.close()
	await _wait(0.15)
	# 博士赠予（flag）后解锁；3/3 起日期本身也会自动解锁
	GameState.apply_effect({"flag": "monster_compendium"})
	if not GameState.compendium_unlocked():
		print("UI_TEST fail bestiary still locked after doctor gift")
		ok = false
	# 真实生成怪物 → 图鉴自动记录（ActionCombat._spawn_enemy）
	var c := ActionCombat.new()
	c.name = "BestiaryTestCombat"
	c._font = load("res://assets/fonts/fusion-pixel-12px-zh_hans.woff2")
	c.bounds = Rect2(-5.0, -5.0, 10.0, 10.0)
	add_child(c)
	c.spawn_enemy_kind(Vector3(0.0, 0.0, 0.0), "echo_bat")
	c.spawn_enemy_kind(Vector3(1.0, 0.0, 0.0), "echo_bat")
	c.spawn_boss("shard_guardian", Vector3(2.0, 0.0, 0.0))
	await _wait(0.1)
	if GameState.monster_seen_count("echo_bat") != 2 or GameState.monster_seen_count("shard_guardian") != 1 or not GameState.monster_seen("echo_bat") or GameState.monsters_seen_total() != 2:
		print("UI_TEST fail bestiary spawn record echo=", GameState.monster_seen_count("echo_bat"), " guardian=", GameState.monster_seen_count("shard_guardian"), " total=", GameState.monsters_seen_total())
		ok = false
	remove_child(c)
	c.queue_free()
	# 打开图鉴：14 条、进度、已记录详情 / 未记录 ???
	_on_menu_panel_requested("status")
	await _wait(0.15)
	_on_hub_tile_requested("compendium")
	await _wait(0.2)
	if not compendium_panel.is_open() or compendium_panel.is_locked():
		print("UI_TEST fail bestiary unlocked panel open=", compendium_panel.is_open(), " locked=", compendium_panel.is_locked())
		ok = false
	else:
		var grid := compendium_panel.find_child("MonsterGrid", true, false) as GridContainer
		if grid == null or grid.get_child_count() < 14:
			print("UI_TEST fail bestiary grid count=", (grid.get_child_count() if grid != null else -1))
			ok = false
		var prog := compendium_panel.find_child("ProgressLabel", true, false) as Label
		if prog == null or prog.text != Loc.tf("ui.bestiary.progress_fmt", {"n": 2, "total": GameState.monster_ids().size()}):
			print("UI_TEST fail bestiary progress=", (prog.text if prog != null else "?"))
			ok = false
		compendium_panel.select_monster("shard_guardian")
		await _wait(0.1)
		var dn := compendium_panel.find_child("DetailName", true, false) as Label
		var db := compendium_panel.find_child("DetailBio", true, false) as Label
		var ds := compendium_panel.find_child("DetailSeen", true, false) as Label
		if dn == null or dn.text != Loc.t("mon.shard_guardian.name") or db == null or db.text == "" or ds == null or ds.text != Loc.tf("ui.bestiary.seen_fmt", {"n": 1}):
			print("UI_TEST fail bestiary seen detail name=", (dn.text if dn != null else "?"), " seen=", (ds.text if ds != null else "?"))
			ok = false
		var pv := compendium_panel.find_child("MonsterPreview", true, false) as MonsterPreview
		if pv == null or pv.model_path != str(GameState.monster_def("shard_guardian").get("model", "")) or compendium_panel.find_child("PreviewPlaceholder", true, false) != null:
			print("UI_TEST fail bestiary seen 3d preview missing pv=", (pv != null), " path=", (pv.model_path if pv != null else "?"))
			ok = false
		compendium_panel.select_monster("shadow_hand")
		await _wait(0.1)
		dn = compendium_panel.find_child("DetailName", true, false) as Label
		if dn == null or dn.text != Loc.t("ui.bestiary.unknown"):
			print("UI_TEST fail bestiary unknown detail name=", (dn.text if dn != null else "?"))
			ok = false
		if compendium_panel.find_child("MonsterPreview", true, false) != null or compendium_panel.find_child("PreviewPlaceholder", true, false) == null:
			print("UI_TEST fail bestiary unseen preview should show placeholder only")
			ok = false
	compendium_panel.close()
	await _wait(0.1)
	if status_hub.visible and _active_panel == "status":
		status_hub.close()
	await _wait(0.15)
	# 随存档：to_dict / from_dict 往返 + 明文写入含 monsters_seen
	var d := GameState.to_dict()
	if not (d.get("monsters_seen") is Dictionary) or int((d["monsters_seen"] as Dictionary).get("echo_bat", 0)) != 2:
		print("UI_TEST fail bestiary to_dict monsters_seen=", d.get("monsters_seen", "?"))
		ok = false
	GameState.reset()
	if GameState.monster_seen("echo_bat"):
		print("UI_TEST fail bestiary reset did not clear monsters_seen")
		ok = false
	GameState.from_dict(d)
	if not GameState.monster_seen("echo_bat") or GameState.monster_seen_count("echo_bat") != 2 or not bool(GameState.get_flag("monster_compendium", false)):
		print("UI_TEST fail bestiary from_dict roundtrip seen=", GameState.monster_seen_count("echo_bat"), " flag=", GameState.get_flag("monster_compendium", false))
		ok = false
	var slot := 15
	var slot_path := SaveSystem.slot_path(slot)
	var had_slot := FileAccess.file_exists(slot_path)
	var bak_slot := FileAccess.get_file_as_string(slot_path) if had_slot else ""
	if had_slot:
		SaveSystem.delete_slot(slot)
	var save_data := {"game": GameState.to_dict(), "time": TimeSystem.to_dict(), "date_text": TimeSystem.date_str(), "stage": "hall"}
	if not SaveSystem.write_slot(slot, save_data):
		print("UI_TEST fail bestiary write_slot")
		ok = false
	else:
		var raw := FileAccess.get_file_as_string(slot_path)
		if not raw.contains("\"monsters_seen\"") or not raw.contains("\"echo_bat\""):
			print("UI_TEST fail bestiary saved json missing monsters_seen")
			ok = false
	SaveSystem.delete_slot(slot)
	if had_slot:
		var fbak := FileAccess.open(slot_path, FileAccess.WRITE)
		if fbak != null:
			fbak.store_string(bak_slot)
			fbak.close()
	# 旧存档迁移：没有 monsters_seen 的存档至少迁移出镜屑
	GameState.reset()
	GameState.from_dict({"flags": {"ch1_done": true}, "mirror_floor": 2})
	if not GameState.monster_seen("mirror_shard"):
		print("UI_TEST fail bestiary legacy migration")
		ok = false
	# 3/3 日期自动解锁（旧存档/调试章节起点）
	GameState.reset()
	TimeSystem.begin("2009-03-03", "morning")
	if not GameState.compendium_unlocked():
		print("UI_TEST fail bestiary 3/3 date auto unlock")
		ok = false
	_daily3d_active = false
	print("UI_TEST bestiarytest ", "OK" if ok else "FAIL")
	get_tree().quit()


## 调试/截图：3/3 凌晨日常镜中大厅（--stage=daily_hall / daily_party 直接打开队伍编成面板）
func _debug_enter_daily_hall(open_party := false) -> void:
	_prep_story_state("2009-03-03")
	TimeSystem.begin("2009-03-03", "late_night")
	_daily3d_active = true
	_daily3d_date = "2009-03-03"
	_daily3d_phase = "night_hall"
	_enter_daily_hall(3, false)
	await _wait_until(func() -> bool: return current_stage == STAGE_HALL and _hall_daily_active and not busy and player != null and not player.locked, 20.0)
	if open_party and party_panel != null:
		_open_party_panel()


## 调试/截图：直接进入 3/3 凌晨家内潜行（跳过 2:47 选项，直接显示警觉条 + 巡逻父母视野锥）
func _debug_enter_daily_stealth() -> void:
	_prep_story_state("2009-03-03")
	TimeSystem.begin("2009-03-03", "late_night")
	_daily3d_active = true
	_daily3d_date = "2009-03-03"
	_daily3d_phase = "night_home"
	_lock_player()
	await hud.fade_to(1.0, 0.0)
	_clear_world()
	current_stage = STAGE_HOME
	TimeSystem.set_slot("late_night")
	var st := _load_map("home") as HomeStage
	st.mode = "night"
	stage_obj = st
	add_child(st)
	if _night_tint != null:
		_night_tint.color = Color(0.03, 0.05, 0.14, 0.5)
		_night_tint.visible = true
	_setup_player(st, HomeStage.BED_SIDE_POINT, st.player_model)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -14.0)
	GameState.set_objective_key("obj.daily.night_stealth")
	await hud.fade_to(0.0, 0.2)
	_daily3d_night_mode = "go"
	_stealth_active = true
	stealth.start(player, stealth_hud, false)
	_spawn_night_patrols()
	for p in _night_patrols:
		if p is StealthPatrol:
			(p as StealthPatrol).detect_grace = 30.0   # 调试/截图：不被巡逻立刻发现
	_unlock_player()


func _debug_enter_lab_room(accident: bool) -> void:
	current_stage = STAGE_LAB_ROOM
	_clear_world()
	GameState.set_objective_key("obj.lab.room")
	var st := _load_map("lab_room") as LabRoomStage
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
		hud.set_alarm(true, Loc.t("ui.hud.alarm"))
		cam.add_shake(0.22, 0.30)


func _debug_enter_home(mode: String) -> void:
	# 调试传送/截图：morning 也从床边安全空地 BED_SIDE_POINT 站立出生
	# （BED_WAKE_POS 在实心床 obstacle 内，只有第一天躺床过场可用；直接解锁会出现 P0 原地卡死）
	var sp := HomeStage.BED_SIDE_POINT
	if mode == "evening":
		sp = HomeStage.LIVING_POINT
	elif mode == "night":
		sp = HomeStage.BED_SIDE_POINT
	_build_home(mode, sp, -13.0)
	hud.fade_to(0.0, 0.0)
	if mode == "morning":
		GameState.set_objective_key("obj.home.wake")
	elif mode == "evening":
		GameState.set_objective_key("obj.home.evening")
	else:
		GameState.set_objective_key("obj.home.night")
	_unlock_player()


func _debug_enter_school(npcs: Array) -> void:
	current_stage = STAGE_SCHOOL
	school_npcs = npcs
	_clear_world()
	GameState.talk_count.clear()
	var st := _load_map("classroom") as ClassroomStage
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
		GameState.set_objective_key("obj.school.talk", {"n": 0, "total": npcs.size()})
	else:
		GameState.set_objective_key("obj.school.greet", {"n": 0, "total": npcs.size()})
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -10.0)
	hud.fade_to(0.0, 0.0)
	_school_exit_armed = true
	_unlock_player()


func _debug_enter_clean() -> void:
	_clear_world()
	current_stage = STAGE_CLEAN
	var st := _load_map("classroom_clean") as ClassroomCleanStage
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -13.0)
	hud.fade_to(0.0, 0.0)
	GameState.set_objective_key("obj.clean")
	_unlock_player()


func _debug_enter_corridor() -> void:
	_clear_world()
	current_stage = STAGE_CORRIDOR
	var st := _load_map("school_corridor") as SchoolCorridorStage
	stage_obj = st
	add_child(st)
	_setup_player(st, Vector3(0.0, 0.0, -3.4), st.player_model)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -13.0)
	hud.fade_to(0.0, 0.0)
	GameState.set_objective_key("obj.corridor")
	_unlock_player()


func _debug_enter_clubroom() -> void:
	_clear_world()
	current_stage = STAGE_CLUBROOM
	var st := _load_map("clubroom") as ClubroomStage
	stage_obj = st
	add_child(st)
	_setup_player(st, Vector3(0.0, 0.0, 0.3), st.player_model)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -13.0)
	hud.fade_to(0.0, 0.0)
	GameState.set_objective_key("obj.clubroom")
	_unlock_player()


func _debug_enter_arena() -> void:
	_clear_world()
	GameState.in_mirror_world = true
	current_stage = STAGE_ARENA
	var st := _load_map("mirror_arena") as MirrorArenaStage
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -13.0)
	hud.fade_to(0.0, 0.0)
	GameState.set_objective("")
	_setup_combat(st)
	_unlock_player()
	if _debug_battle_test:
		st.combat.start_battle(["gu_qinglan", "xia_zhi"])
		st.combat.spawn_enemy_at(Vector3(0.0, 0.0, -1.8))
		st.combat.spawn_enemy_at(Vector3(-2.4, 0.0, -2.4))
		st.combat.spawn_enemy_at(Vector3(2.4, 0.0, -2.4))
		print("BATTLE_TEST enemies=", st.combat._alive_count(), " party=", st.combat._teammates.size(), " weapon=", st.combat.weapon_id)
	else:
		st.combat.start_tutorial()
		if not _auto_combat:
			st.combat._enter_step(2)


## 调试/截图：3/2 上学路途场景（车在行驶、树后退、旁白「我看着窗外的风景」）
func _debug_enter_ride() -> void:
	_clear_world()
	busy = false
	current_stage = "ride"
	var st := _load_map("school_ride") as SchoolRideStage
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	if player != null and player.model != null:
		player.model.visible = false
	_show_gameplay_ui()
	joystick.enabled = false
	player.locked = true
	AudioManager.play_bgm(st.bgm, true, -12.0)
	if _debug_ride_jam:
		st.start_traffic_jam(true)
	hud.fade_to(0.0, 0.0)
	GameState.set_objective("")


## 调试/截图：第一天（3/1）数学课中的教室（主角坐在靠窗第 3 排座位，陈立在讲台）
func _debug_enter_day1_class() -> void:
	_clear_world()
	busy = false
	current_stage = STAGE_SCHOOL
	day = 1
	school_npcs = SCHOOL_DAY1
	var st := _load_map("classroom") as ClassroomStage
	st.phase = "class"
	stage_obj = st
	add_child(st)
	_setup_player(st, ClassroomStage.SEAT_SIT_POS, st.player_model)
	if player != null:
		if player.model != null:
			player.model.rotation_degrees = Vector3(0.0, 180.0, 0.0)
		if player.rig != null:
			player.rig.sitting = true
			player.rig.moving = false
		player.locked = true
	_show_gameplay_ui()
	joystick.enabled = false
	AudioManager.play_bgm(st.bgm, true, -10.0)
	hud.fade_to(0.0, 0.0)
	GameState.set_objective("")


## 调试/截图：3/2 早读前教室（全员就座，主角坐在自己座位，夏栀坐在相邻座位）
func _debug_enter_class_sit() -> void:
	_clear_world()
	busy = false
	current_stage = STAGE_SCHOOL
	day = 1
	school_npcs = []
	var st := _load_map("classroom") as ClassroomStage
	st.phase = "class_sit"
	stage_obj = st
	add_child(st)
	_setup_player(st, ClassroomStage.SEAT_SIT_POS, st.player_model)
	if player != null:
		if player.model != null:
			player.model.rotation_degrees = Vector3(0.0, 180.0, 0.0)
		if player.rig != null:
			player.rig.sitting = true
		player.locked = true
	var xz := st.add_npc("xia_zhi", "夏栀", "xia_zhi", ClassroomStage.XIA_ZHI_SEAT_POS, 180.0, 2.2, "对话")
	var xz_rig := xz.get("rig") as CharacterRig
	if xz_rig != null:
		xz_rig.sitting = true
	_show_gameplay_ui()
	joystick.enabled = false
	AudioManager.play_bgm(st.bgm, true, -12.0)
	hud.fade_to(0.0, 0.0)
	GameState.set_objective("")


## 调试/截图：日常晚自习 3D 教室（无老师，三位同学坐座位可闲聊）
func _debug_enter_evening_study() -> void:
	_clear_world()
	busy = false
	current_stage = STAGE_SCHOOL
	_evening_study_active = true
	_school_explore = false
	_club_explore = false
	var st := _load_map("classroom") as ClassroomStage
	st.phase = "evening_study"
	stage_obj = st
	add_child(st)
	_setup_player(st, ClassroomStage.SEAT_POINT, st.player_model)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -12.0)
	hud.fade_to(0.0, 0.0)
	_update_evening_objective()
	_unlock_player()


func _debug_enter_hall() -> void:
	_clear_world()
	GameState.in_mirror_world = true
	GameState.refill_ammo()   # v2.8：大厅自动补满弹药
	current_stage = STAGE_HALL
	_hall_daily_active = false
	_hall_daily_floor = 1
	var st := _load_map("mirror_hall") as MirrorHallStage
	st.teleport_floor = 1
	st.teleport_enabled = false
	stage_obj = st
	add_child(st)
	_setup_player(st, st.spawn_point, st.player_model)
	_show_gameplay_ui()
	AudioManager.play_bgm(st.bgm, true, -13.0)
	hud.fade_to(0.0, 0.0)
	_hall_doctor_armed = true
	_hall_tower_armed = false
	st.set_teleport_visible(false)
	GameState.set_objective_key("obj.hall.doctor")
	_unlock_player()


func _debug_enter_floor1() -> void:
	TimeSystem.begin("2009-03-01", "late_night")
	_enter_mirror_floor1(false)


func _debug_enter_town() -> void:
	TimeSystem.begin("2009-03-08", "morning")
	_debug_enter_clean()
	await get_tree().create_timer(0.3).timeout
	_open_town_map()


func _debug_enter_home_night() -> void:
	TimeSystem.begin("2009-03-01", "night")
	_build_home("night", HomeStage.BED_SIDE_POINT, -13.0)
	_show_gameplay_ui()
	hud.fade_to(0.0, 0.0)
	_home_night_menu_armed = true
	GameState.set_objective_key("home.night.menu_hint")
	_unlock_player()
	_update_time_hud()


func _debug_enter_stealth() -> void:
	TimeSystem.begin("2009-03-01", "late_night")
	_build_home("late_night", HomeStage.BED_SIDE_POINT, -16.0)
	_show_gameplay_ui()
	if _night_tint != null:
		_night_tint.visible = true
	hud.fade_to(0.0, 0.0)
	GameState.set_objective_key("stealth.objective")
	stealth.start(player, stealth_hud, true)
	_stealth_active = true
	_unlock_player()
	_update_time_hud()


func _debug_save_test_run() -> void:
	await get_tree().create_timer(0.5).timeout
	# 不破坏玩家真实存档：先备份 1 号槽，测完还原
	var p1 := SaveSystem.slot_path(1)
	var had1 := FileAccess.file_exists(p1)
	var bak1 := FileAccess.get_file_as_string(p1) if had1 else ""
	if had1:
		SaveSystem.delete_slot(1)
	GameState.add_currency(123)
	_on_save_requested(1)
	await get_tree().create_timer(0.2).timeout
	print("SAVE_TEST written=", SaveSystem.has_slot(1), " summary=", SaveSystem.slot_summary(1))
	GameState.add_currency(999)
	GameState.add_item("bandage", 5)
	GameState.from_dict(SaveSystem.read_slot(1).get("game", {}))
	print("SAVE_TEST restored currency=", GameState.currency, " bandage=", GameState.item_count("bandage"))
	SaveSystem.delete_slot(1)
	if had1:
		var f1 := FileAccess.open(p1, FileAccess.WRITE)
		if f1 != null:
			f1.store_string(bak1)
			f1.close()
	get_tree().quit()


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
	confirm.ask(Loc.tf("ui.confirm.repeat", {"name": Loc.char_name("xia_zhi")}))


## 自动通关全流程（回归测试）：--flow


## 主线全流程自动回归（开发侧关键自测）：--flow（自动对白 + 自动动作战斗）
func debug_full_flow() -> void:
	dialogue.auto_play = true
	_auto_combat = true
	_auto_story = true
	show_title()
	await get_tree().create_timer(0.2).timeout
	var t0 := Time.get_ticks_msec()
	_on_chapter_selected(0)
	await _wait_until(func() -> bool: return current_stage == STAGE_LAB_ENTRANCE and not busy and not player.locked, 40.0)
	print("FLOW stage=lab_entrance")
	# 走到路口触发黑衣人撞人过场（auto_play 自动推进对白）
	player.position = LabEntranceStage.BUMP_POINT
	await _wait_until(func() -> bool: return not busy and not player.locked and stage_obj is LabEntranceStage and (stage_obj as LabEntranceStage).bump_done, 30.0)
	print("FLOW stage=lab_bump")
	player.position = LabEntranceStage.EXIT_POINT
	await _wait_until(func() -> bool: return current_stage == STAGE_LAB_CORRIDOR and not busy and not player.locked, 30.0)
	print("FLOW stage=lab_corridor")
	player.position = LabCorridorStage.EXIT_POINT
	await _wait_until(func() -> bool: return current_stage == STAGE_LAB_ROOM, 30.0)
	print("FLOW stage=lab_room")
	await _wait_until(func() -> bool: return current_stage == STAGE_HOME and day == 1 and not busy and not player.locked, 120.0)
	print("FLOW stage=home(day1)")
	_play_home_livingroom()
	await _wait_until(func() -> bool: return bool(GameState.get_flag("home_livingroom_done", false)) and not busy, 40.0)
	_goto_school(1)
	await _wait_until(func() -> bool: return current_stage == STAGE_SCHOOL and not busy and not player.locked, 90.0)
	print("FLOW stage=school(day1)")
	await _flow_talk_all()
	_on_school_exit()
	await _wait_until(func() -> bool: return current_stage == STAGE_CLEAN and not busy and not player.locked, 60.0)
	print("FLOW stage=clean")
	_goto_club_corridor()
	await _wait_until(func() -> bool: return current_stage == STAGE_SCHOOL_ZONE and _zone_story and not busy and not player.locked, 40.0)
	print("FLOW stage=club_corridor")
	_on_club_corridor_listen()
	await _wait_until(func() -> bool: return _club_corridor_listened and not busy and not player.locked, 50.0)
	print("FLOW stage=club_corridor_listened")
	_goto_clubroom()
	await _wait_until(func() -> bool: return current_stage == STAGE_CLUBROOM and not busy and not player.locked, 30.0)
	print("FLOW stage=clubroom")
	_on_mirror_touch()
	await _wait_until(func() -> bool: return current_stage == STAGE_ARENA and not busy and not player.locked, 50.0)
	print("FLOW stage=arena")
	await _wait_until(func() -> bool: return current_stage == STAGE_HALL and not busy and not player.locked, 120.0)
	print("FLOW stage=hall")
	_on_hall_doctor()
	await _wait_until(func() -> bool: return current_stage == STAGE_HOME and _home_install_armed and not busy and not player.locked, 90.0)
	print("FLOW stage=home_night_install")
	_on_home_mirror_install()
	await _wait_until(func() -> bool: return bool(GameState.get_flag("home_mirror_device_installed", false)) and not busy, 60.0)
	print("FLOW stage=mirror_installed")
	_on_home_night_sleep()
	await _wait_until(func() -> bool: return _stealth_active and not busy and not player.locked and current_stage == STAGE_HOME, 60.0)
	print("FLOW stage=stealth")
	_on_stealth_success()
	await _wait_until(func() -> bool: return current_stage == STAGE_HALL and _hall_tower_armed and not busy and not player.locked, 90.0)
	print("FLOW stage=hall_lobby")
	_on_hall_tower_enter()
	await _wait_until(func() -> bool: return current_stage == STAGE_DUNGEON and _dungeon_active and not busy and player != null and not player.locked, 90.0)
	print("FLOW stage=floor1(dungeon)")
	var floor_cond := func() -> bool:
		if current_stage != STAGE_DUNGEON:
			return true
		var dst := stage_obj as MirrorDungeonStage
		return dst != null and dst.uncleared_combat_rooms().is_empty()
	var floor_ok := await _wait_until(floor_cond, 360.0)
	print("FLOW stage=floor1_cleared ok=", floor_ok)
	if current_stage == STAGE_DUNGEON and _dungeon_active:
		_leave_dungeon_to_hall()
	await _wait_until(func() -> bool: return current_stage == STAGE_HALL and not busy and not player.locked, 40.0)
	print("FLOW stage=hall_return")
	_end_night_next_day()
	await _wait_until(func() -> bool: return TimeSystem.date_str() == "2009-03-02" and (daily_loop.is_open() or (story != null and story.active)), 60.0)
	print("FLOW stage=day2 date=", TimeSystem.date_str(), " stage_id=", current_stage)
	print("FLOW_OK stage=", current_stage, " elapsed=%.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
	get_tree().quit()


func _flow_talk_all() -> void:
	for npc in stage_obj.npcs.duplicate():
		_talk_to(npc)
		await _wait_until(func() -> bool: return not busy, 60.0)
	await _wait(0.1)


## 调试自测：--ui-test=skilltest
## 覆盖：3 技能按钮槽位（Lv1 仅震刀 / 升级自动补位 / 交换 / 未解锁拒绝）、存档往返与旧档兼容、
## HUD 王者荣耀式布局（大攻击键 + 3 个弧形技能按钮、不重叠、文字/冷却/空槽/未解锁、触摸点击信号）、
## 技能设置面板（3 个槽位按钮装配与交换）。
func _debug_skill_bar_test() -> void:
	var ok := true
	_prep_story_state("2009-03-03")
	TimeSystem.begin("2009-03-03", "late_night")
	# 1) 初始 Lv1：只有震刀在按钮 1，其余为空；未解锁技能不能装配
	if GameState.skill_slots_effective() != ["parry", "", ""]:
		print("UI_TEST fail skilltest lv1 slots=", GameState.skill_slots_effective())
		ok = false
	if GameState.set_skill_slot(1, "fireball") or GameState.set_skill_slot(2, "heal_wave"):
		print("UI_TEST fail skilltest locked slot accepted lv1")
		ok = false
	# 2) 升到 Lv8：前 3 个已解锁技能自动填满 3 个按钮；可替换 / 交换 / 查询
	_debug_apply_level(8)
	if GameState.skill_slots_effective() != ["parry", "fireball", "heal_wave"]:
		print("UI_TEST fail skilltest lv8 default slots=", GameState.skill_slots_effective())
		ok = false
	if not GameState.set_skill_slot(2, "mirror_guard") or GameState.skill_slots_effective() != ["parry", "fireball", "mirror_guard"]:
		print("UI_TEST fail skilltest replace slot3=", GameState.skill_slots_effective())
		ok = false
	if not GameState.set_skill_slot(1, "mirror_guard") or GameState.skill_slots_effective() != ["parry", "mirror_guard", "fireball"]:
		print("UI_TEST fail skilltest swap slot2/3=", GameState.skill_slots_effective())
		ok = false
	if GameState.skill_slot_of("mirror_guard") != 1 or GameState.skill_slot_of("heal_wave") != -1 or GameState.skill_slot_id(0) != "parry":
		print("UI_TEST fail skilltest slot query=", GameState.skill_slot_of("mirror_guard"), "/", GameState.skill_slot_of("heal_wave"), "/", GameState.skill_slot_id(0))
		ok = false
	# 3) 存档往返：skill_slots 写入并读回；旧档缺字段按已解锁前 3 个补齐
	GameState.set_skill_slot(1, "fireball")
	GameState.set_skill_slot(2, "heal_wave")
	var saved := GameState.to_dict()
	if not saved.has("skill_slots") or saved["skill_slots"] != ["parry", "fireball", "heal_wave"]:
		print("UI_TEST fail skilltest save skill_slots=", saved.get("skill_slots", "MISSING"))
		ok = false
	GameState.set_skill_slot(0, "whirlwind")
	if not GameState.set_skill_slot(1, "whirlwind") or GameState.skill_slots_effective() != ["fireball", "whirlwind", "heal_wave"]:
		print("UI_TEST fail skilltest swap before load=", GameState.skill_slots_effective())
		ok = false
	GameState.from_dict(saved)
	if GameState.skill_slots_effective() != ["parry", "fireball", "heal_wave"]:
		print("UI_TEST fail skilltest save reload slots=", GameState.skill_slots_effective())
		ok = false
	var oldd := saved.duplicate(true)
	oldd.erase("skill_slots")
	GameState.from_dict(oldd)
	if GameState.skill_slots_effective() != ["parry", "fireball", "heal_wave"]:
		print("UI_TEST fail skilltest old save migrate slots=", GameState.skill_slots_effective())
		ok = false
	# 4) HUD：大攻击键 + 3 个技能按钮（左 → 左上 → 上，王者荣耀式弧形；互不重叠）
	var hud_t := ActionHUD.new()
	add_child(hud_t)
	hud_t.set_active(true)
	var btn_a := hud_t._btn_attack as Button
	var btns: Array = hud_t._skill_btns
	if btn_a == null or btns.size() != 3:
		print("UI_TEST fail skilltest HUD buttons count=", btns.size())
		ok = false
	else:
		for i in 3:
			var sb := btns[i] as Button
			if sb == null or sb.name != "Btn_skill%d" % (i + 1) or hud_t.find_child("Btn_skill%d" % (i + 1), true, false) == null or not is_equal_approx(sb.size.x, 112.0) or not is_equal_approx(sb.size.y, 112.0):
				print("UI_TEST fail skilltest HUD button names/size i=", i)
				ok = false
		var ca := btn_a.position + btn_a.size * 0.5
		var c0 := (btns[0] as Button).position + (btns[0] as Button).size * 0.5
		var c1 := (btns[1] as Button).position + (btns[1] as Button).size * 0.5
		var c2 := (btns[2] as Button).position + (btns[2] as Button).size * 0.5
		if not (c0.x < ca.x and c1.x < ca.x and c2.x < ca.x and c1.y < ca.y and c2.y < c1.y and c0.y > c1.y):
			print("UI_TEST fail skilltest HUD layout c0=", c0, " c1=", c1, " c2=", c2, " atk=", ca)
			ok = false
		if c0.distance_to(ca) <= 148.0 or c1.distance_to(ca) <= 148.0 or c2.distance_to(ca) <= 148.0 or c0.distance_to(c1) <= 112.0 or c1.distance_to(c2) <= 112.0:
			print("UI_TEST fail skilltest HUD buttons overlap")
			ok = false
		var rect_a := Rect2(btn_a.position, btn_a.size)
		for i in 3:
			var rb := Rect2((btns[i] as Button).position, (btns[i] as Button).size)
			if not Rect2(0, 0, 1280, 720).encloses(rb) or rb.intersects(rect_a):
				print("UI_TEST fail skilltest HUD button rect ", i, " out/overlap")
				ok = false
		hud_t.set_skill_bar([
			{"slot": 0, "id": "parry", "name": Loc.t("skill.parry.name"), "unlocked": true, "cd_left": 0.0, "cd_max": 0.8},
			{"slot": 1, "id": "fireball", "name": Loc.t("skill.fireball.name"), "unlocked": true, "cd_left": 2.3, "cd_max": 4.0},
			{"slot": 2, "id": "", "name": "", "unlocked": false, "cd_left": 0.0, "cd_max": 0.0},
		])
		if (btns[0] as Button).text != Loc.t("skill.parry.name") or (btns[1] as Button).text != "%s\n2.3s" % Loc.t("skill.fireball.name") or (btns[2] as Button).text != Loc.t("ui.common.empty") or str(hud_t._skill_slot_state[1]) != "cooling" or str(hud_t._skill_slot_state[2]) != "empty":
			print("UI_TEST fail skilltest HUD texts=", (btns[0] as Button).text, " / ", (btns[1] as Button).text, " / ", (btns[2] as Button).text)
			ok = false
		hud_t.set_skill_bar([
			{"slot": 0, "id": "parry", "name": Loc.t("skill.parry.name"), "unlocked": true, "cd_left": 0.0, "cd_max": 0.8},
			{"slot": 1, "id": "fireball", "name": Loc.t("skill.fireball.name"), "unlocked": true, "cd_left": 0.0, "cd_max": 4.0},
			{"slot": 2, "id": "mirror_guard", "name": Loc.t("skill.mirror_guard.name"), "unlocked": true, "cd_left": 0.0, "cd_max": 20.0},
		])
		var pressed_slots: Array = []
		hud_t.skill_slot_pressed.connect(func(s: int) -> void: pressed_slots.append(s))
		var ev := InputEventScreenTouch.new()
		ev.pressed = true
		var b3 := btns[2] as Button
		ev.position = b3.position + b3.size * 0.5
		hud_t._input(ev)
		if pressed_slots != [2]:
			print("UI_TEST fail skilltest HUD touch slot=", pressed_slots)
			ok = false
		hud_t.set_skill_bar([{"slot": 0, "id": "lock_x", "name": "X", "unlocked": false, "cd_left": 0.0, "cd_max": 0.0}])
		if (btns[0] as Button).text != Loc.t("ui.skills.locked"):
			print("UI_TEST fail skilltest HUD locked text=", (btns[0] as Button).text)
			ok = false
	hud_t.set_active(false)
	hud_t.queue_free()
	await _wait(0.1)
	# 5) 技能设置面板：3 个槽位按钮装配 + 已装配技能自动交换
	_prep_story_state("2009-03-03")
	TimeSystem.begin("2009-03-03", "late_night")
	_debug_apply_level(8)
	skills_panel.open()
	await _wait(0.1)
	if not skills_panel.is_open() or skills_panel.find_child("Btn_Slot_1", true, false) == null or skills_panel.find_child("Btn_Slot_2", true, false) == null or skills_panel.find_child("Btn_Slot_3", true, false) == null:
		print("UI_TEST fail skilltest panel slot buttons missing")
		ok = false
	else:
		skills_panel._on_select_skill("mirror_guard")
		await _wait(0.05)
		var slot3_btn := skills_panel.find_child("Btn_Slot_3", true, false) as Button
		if slot3_btn == null:
			print("UI_TEST fail skilltest panel no slot3 after select")
			ok = false
		else:
			slot3_btn.pressed.emit()
			await _wait(0.05)
			if GameState.skill_slots_effective() != ["parry", "fireball", "mirror_guard"]:
				print("UI_TEST fail skilltest panel assign slot3=", GameState.skill_slots_effective())
				ok = false
		skills_panel._on_select_skill("fireball")
		await _wait(0.05)
		var slot3b := skills_panel.find_child("Btn_Slot_3", true, false) as Button
		if slot3b != null:
			slot3b.pressed.emit()
			await _wait(0.05)
		if GameState.skill_slots_effective() != ["parry", "mirror_guard", "fireball"]:
			print("UI_TEST fail skilltest panel swap=", GameState.skill_slots_effective())
			ok = false
		skills_panel.close()
		await _wait(0.05)
	if skills_panel.is_open():
		print("UI_TEST fail skilltest panel not closed")
		ok = false
	print("UI_TEST skilltest ", "OK" if ok else "FAIL")


## 调试自测（v1.20）：--ui-test=v20test
## 覆盖：CS2 定价/弹匣换弹、每角色武器+防具与商店目标购买、经验等级（只加血防/攻击只看武器）、
## 6 技能、回复/无敌 Buff、击退、冷兵器土狼时间、队友远程武器、地牢商人分档、20 层上限+无线电+debug 开关、
## 睡眠评级+课堂趴睡+猝死、存档字段与旧档兼容。
func _debug_v20_test() -> void:
	var ok := true
	dialogue.auto_play = false
	_auto_story = false
	_auto_combat = false
	_debug_flow = false
	var orig_no_limit := bool(Settings.debug_no_floor_limit)
	Settings.set_debug_cheat("floor_limit", false)

	# ---- 1) 数据：CS2 定价 / 弹匣与换弹 / 道具 / 防具 / 技能 / 商人分档
	var prices := {"iron_pipe": 0, "knife": 200, "machete": 500, "axe": 700, "sword": 900, "spear": 1100,
		"pistol": 200, "shotgun": 1050, "ak47": 2700, "sniper": 4750}
	for wid_v in prices.keys():
		var wid := str(wid_v)
		var wd := GameState.weapon_def(wid)
		if int(wd.get("price", -1)) != int(prices[wid]):
			print("UI_TEST fail v20test price ", wid, "=", wd.get("price", -1), " want=", prices[wid])
			ok = false
	for wid2 in ["pistol", "shotgun", "ak47", "sniper"]:
		var wd2 := GameState.weapon_def(str(wid2))
		var mag := int(wd2.get("magazine", 0))
		var rl := float(wd2.get("reload", 0.0))
		var resv := int(wd2.get("reserve", 0))
		if mag <= 0 or rl < 2.0 or rl > 5.0 or resv <= 0:
			print("UI_TEST fail v20test ranged ammo data ", wid2, " mag=", mag, " reserve=", resv, " reload=", rl)
			ok = false
	if int(GameState.weapon_def("ak47").get("magazine", 0)) != 30 or int(GameState.weapon_def("ak47").get("reserve", 0)) != 90:
		print("UI_TEST fail v20test ak47 magazine/reserve != 30/90")
		ok = false
	for iid in ["regen_potion", "xp_book", "mystery_box"]:
		if GameState.item_def(str(iid)).is_empty():
			print("UI_TEST fail v20test item missing ", iid)
			ok = false
	for aid in ["school_jacket", "light_vest", "kevlar_vest", "mirror_mail", "guardian_plate"]:
		if GameState.armor_def(str(aid)).is_empty():
			print("UI_TEST fail v20test armor missing ", aid)
			ok = false
	var sids := GameState.skill_ids()
	if sids.size() != 6:
		print("UI_TEST fail v20test skill count=", sids.size())
		ok = false
	if GameState.SKILL_SLOT_COUNT != 3:
		print("UI_TEST fail v20test skill slot count=", GameState.SKILL_SLOT_COUNT)
		ok = false
	var unlock_expect := {"parry": 1, "fireball": 2, "heal_wave": 3, "whirlwind": 4, "frost_nova": 6, "mirror_guard": 8}
	for sid_v in unlock_expect.keys():
		var sid := str(sid_v)
		if int(GameState.skill_def(sid).get("unlock_level", 0)) != int(unlock_expect[sid]):
			print("UI_TEST fail v20test skill unlock ", sid, "=", GameState.skill_def(sid).get("unlock_level", 0))
			ok = false
	if MerchantDB.tier_index_for(1, 1) != 0 or MerchantDB.tier_index_for(25, 1) != 1 or MerchantDB.tier_index_for(45, 1) != 2 or MerchantDB.tier_index_for(80, 1) != 3 or MerchantDB.tier_index_for(150, 1) != 4:
		print("UI_TEST fail v20test merchant floor tiers ", [MerchantDB.tier_index_for(1, 1), MerchantDB.tier_index_for(25, 1), MerchantDB.tier_index_for(45, 1), MerchantDB.tier_index_for(80, 1), MerchantDB.tier_index_for(150, 1)])
		ok = false
	if MerchantDB.tier_index_for(1, 8) != 1 or MerchantDB.tier_index_for(1, 14) != 2:
		print("UI_TEST fail v20test merchant level tiers ", [MerchantDB.tier_index_for(1, 8), MerchantDB.tier_index_for(1, 14)])
		ok = false
	var ms1 := MerchantDB.build_shop(5, 1, "r1")
	var ms2 := MerchantDB.build_shop(5, 1, "r1")
	var ms3 := MerchantDB.build_shop(150, 10, "r1")
	var mcats1: Array = ms1.get("categories", [])
	var ment1: Array = (mcats1[0] as Dictionary).get("entries", []) if not mcats1.is_empty() else []
	var mcats3: Array = ms3.get("categories", [])
	var ment3: Array = (mcats3[0] as Dictionary).get("entries", []) if not mcats3.is_empty() else []
	if ment1.size() != 5 or ment3.size() != 5 or JSON.stringify(ms1) != JSON.stringify(ms2):
		print("UI_TEST fail v20test merchant build n1=", ment1.size(), " n3=", ment3.size())
		ok = false

	# ---- 2) GameState：攻击只看武器 / 升级 / 每角色装备 / 防具 / 弹药 / 存档兼容
	_prep_story_state("2009-03-03")
	TimeSystem.begin("2009-03-03", "late_night")
	if GameState.stats.has("atk") or GameState.total_atk() != 20 or absf(GameState.attack_damage("ak47") - 26.0) > 0.01:
		print("UI_TEST fail v20test attack base stats_has_atk=", GameState.stats.has("atk"), " total=", GameState.total_atk(), " ak_dmg=", GameState.attack_damage("ak47"))
		ok = false
	if GameState.xp_to_next() != 80 or GameState.level != 1:
		print("UI_TEST fail v20test xp start next=", GameState.xp_to_next(), " lv=", GameState.level)
		ok = false
	var gained := GameState.add_xp(80)
	if not GameState.has_signal("leveled_up") or gained != 1 or GameState.level != 2 or GameState.stat("max_hp") != 115 or GameState.total_def() != 12:
		print("UI_TEST fail v20test levelup gained=", gained, " lv=", GameState.level, " sig=", GameState.has_signal("leveled_up"), " max_hp=", GameState.stat("max_hp"), " def=", GameState.total_def())
		ok = false
	# 3 技能按钮槽位：Lv1 只有震刀；Lv2 解锁火球术自动填槽；可交换、未解锁不可装配
	if GameState.skill_slots_effective() != ["parry", "fireball", ""]:
		print("UI_TEST fail v20test skill slots lv2=", GameState.skill_slots_effective())
		ok = false
	if not GameState.set_skill_slot(0, "fireball") or GameState.skill_slots_effective() != ["fireball", "parry", ""]:
		print("UI_TEST fail v20test skill slot swap=", GameState.skill_slots_effective())
		ok = false
	if GameState.set_skill_slot(2, "heal_wave"):
		print("UI_TEST fail v20test locked skill slot accepted")
		ok = false
	if not GameState.set_skill_slot(0, "parry") or GameState.skill_slots_effective() != ["parry", "fireball", ""]:
		print("UI_TEST fail v20test skill slot swap back=", GameState.skill_slots_effective())
		ok = false
	# v1.20.2：主角经验不共享给队友（队友只靠自己击杀 + 每过一天自然 20 经验）
	if GameState.teammate_level("xia_zhi") != 2 or GameState.teammate_xp_value("xia_zhi") != 0 or GameState.teammate_level("zhou_hang") != 2 or GameState.teammate_xp_value("zhou_hang") != 0 or GameState.teammate_level("gu_qinglan") != 3 or GameState.teammate_xp_value("gu_qinglan") != 0 or GameState.max_hp_for("xia_zhi") != 95 or GameState.total_def("xia_zhi") != 12:
		print("UI_TEST fail v20test player xp must not share to teammates xia=", GameState.teammate_level("xia_zhi"), "/", GameState.teammate_xp_value("xia_zhi"), " zhou=", GameState.teammate_level("zhou_hang"), "/", GameState.teammate_xp_value("zhou_hang"), " gu=", GameState.teammate_level("gu_qinglan"), "/", GameState.teammate_xp_value("gu_qinglan"), " xia_hp=", GameState.max_hp_for("xia_zhi"), " xia_def=", GameState.total_def("xia_zhi"))
		ok = false
	if not GameState.skill_unlocked("fireball") or GameState.skill_unlocked("heal_wave") or not GameState.set_active_skill("fireball") or GameState.set_active_skill("heal_wave"):
		print("UI_TEST fail v20test skill unlock/active level=", GameState.level, " active=", GameState.active_skill)
		ok = false
	GameState.add_currency(10000)
	var cur_a := GameState.currency
	var r_w := GameState.buy_weapon_for("xia_zhi", "ak47")
	if not bool(r_w.get("ok", false)) or GameState.weapon_of("xia_zhi") != "ak47" or GameState.currency != cur_a - 2700 or GameState.own_weapon("ak47"):
		print("UI_TEST fail v20test buy weapon for xia_zhi ok=", r_w, " weapon=", GameState.weapon_of("xia_zhi"), " cur=", GameState.currency, " before=", cur_a)
		ok = false
	var r_a := GameState.buy_armor_for("xia_zhi", "light_vest")
	if not bool(r_a.get("ok", false)) or GameState.armor_of("xia_zhi") != "light_vest" or GameState.max_hp_for("xia_zhi") != 120:
		print("UI_TEST fail v20test buy armor xia_zhi ok=", r_a, " armor=", GameState.armor_of("xia_zhi"), " maxhp=", GameState.max_hp_for("xia_zhi"))
		ok = false
	var r_a2 := GameState.buy_armor_for("lin_zhou", "light_vest")
	if not bool(r_a2.get("ok", false)) or GameState.armor_of("lin_zhou") != "light_vest" or GameState.stat("max_hp") != 140 or GameState.stat("hp") != 140:
		print("UI_TEST fail v20test buy armor player ok=", r_a2, " armor=", GameState.armor_of("lin_zhou"), " hp=", GameState.stat("hp"), "/", GameState.stat("max_hp"))
		ok = false
	var prof_p := GameState.char_profile("lin_zhou")
	var prof_x := GameState.char_profile("xia_zhi")
	if int(prof_p.get("lv", 0)) != 2 or int(prof_p.get("atk", 0)) != 20 or int(prof_x.get("atk", 0)) != 26:
		print("UI_TEST fail v20test profile lv/atk ", prof_p.get("lv"), " ", prof_p.get("atk"), " / ", prof_x.get("atk"))
		ok = false
	if GameState.ammo_for("ak47") != 30 or GameState.reserve_for("ak47") != 90:
		print("UI_TEST fail v20test ammo default=", GameState.ammo_for("ak47"), "/", GameState.reserve_for("ak47"))
		ok = false
	GameState.set_ammo("ak47", 7)
	if GameState.ammo_for("ak47") != 7:
		print("UI_TEST fail v20test ammo set/get=", GameState.ammo_for("ak47"))
		ok = false
	GameState.set_ammo("ak47", 30)
	# 队友经验：自己击杀（这里直接给夏栀 100）+ 每日自然 20（3/3）→ 夏栀 Lv2 100+20=120 升 Lv3；顾清岚/周航只 +20
	GameState.add_teammate_xp("xia_zhi", 100)
	GameState.grant_daily_teammate_xp("2009-03-03")
	if GameState.teammate_level("xia_zhi") != 3 or GameState.teammate_xp_value("xia_zhi") != 0 or GameState.teammate_xp_value("gu_qinglan") != 20 or GameState.teammate_xp_value("zhou_hang") != 20:
		print("UI_TEST fail v20test teammate xp/daily xia=", GameState.teammate_level("xia_zhi"), "/", GameState.teammate_xp_value("xia_zhi"), " gu=", GameState.teammate_xp_value("gu_qinglan"), " zhou=", GameState.teammate_xp_value("zhou_hang"))
		ok = false
	if GameState.grant_daily_teammate_xp("2009-03-03") != 0 or GameState.teammate_xp_value("gu_qinglan") != 20:
		print("UI_TEST fail v20test daily teammate xp must once per day gu=", GameState.teammate_xp_value("gu_qinglan"))
		ok = false
	# 存档往返
	var saved_new := GameState.to_dict()
	for need_k in ["level", "xp", "active_skill", "skill_slots", "weapon_ammo", "weapon_reserve", "teammate_weapon_ammo", "teammate_weapon_reserve", "teammate_weapons", "teammate_owned_weapons", "teammate_levels", "teammate_xp", "owned_armors", "equipped_armors", "mirror_climb_date", "mirror_climb_count"]:
		if not saved_new.has(str(need_k)):
			print("UI_TEST fail v20test save field missing ", need_k)
			ok = false
	saved_new["mirror_climb_date"] = "2009-03-03"
	saved_new["mirror_climb_count"] = 5
	GameState.from_dict(saved_new)
	if GameState.level != 2 or GameState.active_skill != "fireball" or GameState.skill_slots_effective() != ["parry", "fireball", ""] or GameState.weapon_of("xia_zhi") != "ak47" or GameState.armor_of("lin_zhou") != "light_vest" or GameState.stat("max_hp") != 140 or int(GameState.climb_today()) != 5 or GameState.teammate_level("xia_zhi") != 3 or GameState.teammate_xp_value("xia_zhi") != 0 or GameState.teammate_xp_value("gu_qinglan") != 20:
		print("UI_TEST fail v20test save roundtrip lv=", GameState.level, " active=", GameState.active_skill, " slots=", GameState.skill_slots_effective(), " wx=", GameState.weapon_of("xia_zhi"), " armor=", GameState.armor_of("lin_zhou"), " maxhp=", GameState.stat("max_hp"), " climb=", GameState.climb_today(), " tl=", GameState.teammate_level("xia_zhi"), " tx=", GameState.teammate_xp_value("xia_zhi"), " tgu=", GameState.teammate_xp_value("gu_qinglan"))
		ok = false
	# 旧档兼容（缺所有新字段 + 旧 stats.atk）
	var oldd := saved_new.duplicate(true)
	for rm_k in ["level", "xp", "active_skill", "skill_slots", "weapon_ammo", "weapon_reserve", "teammate_weapon_ammo", "teammate_weapon_reserve", "teammate_weapons", "teammate_owned_weapons", "teammate_levels", "teammate_xp", "owned_armors", "equipped_armors", "mirror_climb_date", "mirror_climb_count"]:
		oldd.erase(rm_k)
	oldd["stats"] = {"hp": 100, "max_hp": 100, "atk": 20, "def": 10, "iq": 30, "eq": 30, "health": 80, "energy": 100}
	oldd["weapons"] = ["iron_pipe", "knife"]
	oldd["equipped_weapon"] = "knife"
	GameState.from_dict(oldd)
	if GameState.level != 1 or GameState.xp != 0 or GameState.weapon_of("gu_qinglan") != "frost_line" or GameState.armor_of("lin_zhou") != "" or GameState.stats.has("atk") or GameState.total_atk() != 16 or GameState.stat("max_hp") != 100 or GameState.teammate_level("gu_qinglan") != 3 or GameState.teammate_level("xia_zhi") != 2 or GameState.teammate_xp_value("xia_zhi") != 0:
		print("UI_TEST fail v20test old save migrate lv=", GameState.level, " gq=", GameState.weapon_of("gu_qinglan"), " armor=", GameState.armor_of("lin_zhou"), " has_atk=", GameState.stats.has("atk"), " atk=", GameState.total_atk(), " maxhp=", GameState.stat("max_hp"), " tlv=", GameState.teammate_level("gu_qinglan"), "/", GameState.teammate_level("xia_zhi"))
		ok = false

	# ---- 3) 大厅商店：4 分类（含防具）/ 目标角色购买
	_prep_story_state("2009-03-03")
	TimeSystem.begin("2009-03-03", "after_school")
	_debug_jump("hall")
	var hall_ok := await _wait_until(func() -> bool: return current_stage == STAGE_HALL and player != null and not busy, 25.0)
	if not hall_ok:
		print("UI_TEST fail v20test hall not ready")
		ok = false
	else:
		GameState.add_currency(12000)
		_open_shop_panel()
		await _wait(0.2)
		if not shop_panel.is_open():
			print("UI_TEST fail v20test hall shop not open")
			ok = false
		else:
			var has_armor_tab := false
			for c_v in shop_panel._categories():
				if c_v is Dictionary and str((c_v as Dictionary).get("id", "")) == "armor":
					has_armor_tab = true
			if not has_armor_tab:
				print("UI_TEST fail v20test shop armor tab missing")
				ok = false
			shop_panel._on_tab("weapon")
			await _wait(0.1)
			shop_panel._on_select("ak47")
			await _wait(0.06)
			shop_panel._target = "xia_zhi"
			var cur_s0 := GameState.currency
			shop_panel._on_buy("ak47", true)
			await _wait(0.08)
			if not GameState.owns_weapon("xia_zhi", "ak47") or GameState.weapon_of("xia_zhi") != "ak47" or GameState.currency != cur_s0 - 2700 or GameState.own_weapon("ak47"):
				print("UI_TEST fail v20test shop buy ak47 for xia_zhi owned=", GameState.owns_weapon("xia_zhi", "ak47"), " eq=", GameState.weapon_of("xia_zhi"), " cur=", GameState.currency, " before=", cur_s0)
				ok = false
			shop_panel._on_tab("armor")
			await _wait(0.1)
			shop_panel._on_select("light_vest")
			await _wait(0.06)
			shop_panel._target = "zhou_hang"
			var cur_s1 := GameState.currency
			var armor_entries: Array = shop_panel._entries()
			shop_panel._on_buy("light_vest", false)
			await _wait(0.08)
			if not GameState.owns_armor("zhou_hang", "light_vest") or GameState.armor_of("zhou_hang") != "light_vest" or GameState.currency != cur_s1 - 320:
				print("UI_TEST fail v20test shop buy armor for zhou_hang owns=", GameState.owns_armor("zhou_hang", "light_vest"), " eq=", GameState.armor_of("zhou_hang"), " cur=", GameState.currency, " before=", cur_s1, " entries=", armor_entries.size())
				ok = false
			shop_panel.close()
			await _wait(0.2)

	# ---- 4) 战斗：弹匣/换弹 / 击退 / 土狼时间 / Buff / 队友远程 / 技能 / 击杀经验
	_prep_story_state("2009-03-03")
	TimeSystem.begin("2009-03-03", "late_night")
	GameState.add_weapon("ak47")
	GameState.equip_weapon("ak47")
	await _enter_mirror_dungeon(1, "debug")
	var ready_c := await _wait_until(func() -> bool:
		return current_stage == STAGE_DUNGEON and _dungeon_active and not busy and player != null and not player.locked and _stage_action_combat() != null, 45.0)
	if not ready_c:
		print("UI_TEST fail v20test dungeon not ready stage=", current_stage, " active=", _dungeon_active, " busy=", busy)
		ok = false
	else:
		var c := _stage_action_combat()
		c.auto = false
		await _wait(0.15)
		c._clear_enemies()
		# 4.1 弹药与换弹（v2.8：弹匣/备弹有限，换弹从备弹装填）
		GameState.set_ammo("ak47", 30)
		GameState.set_reserve("ak47", 90)
		c._loaded_weapon_key = ""
		c._load_weapon()
		if c.mag_size != 30 or c.ammo != 30 or c.reserve != 90 or c.is_reloading():
			print("UI_TEST fail v20test ak ammo init mag=", c.mag_size, " ammo=", c.ammo, " res=", c.reserve)
			ok = false
		c._attack_t = -1.0
		c._attack_cd = 0.0
		c.try_attack()
		await _wait(0.3)
		if c.ammo != 29 or c.get_ammo_text() != "29/90" or GameState.ammo_for("ak47") != 29 or GameState.reserve_for("ak47") != 90:
			print("UI_TEST fail v20test ak shot1 ammo=", c.ammo, " text=", c.get_ammo_text(), " res=", GameState.reserve_for("ak47"))
			ok = false
		if player.locked:
			print("UI_TEST fail v20test player still locked after shot")
			ok = false
		c._clear_enemies()
		c.ammo = 1
		GameState.set_ammo("ak47", 1)
		c._attack_t = -1.0
		c._attack_cd = 0.0
		c.try_attack()
		await _wait(0.35)
		if not c.is_reloading() or c.ammo != 0:
			print("UI_TEST fail v20test auto reload not started ammo=", c.ammo, " reloading=", c.is_reloading())
			ok = false
		else:
			if c.get_ammo_text() == "0/90":
				print("UI_TEST fail v20test reload text still ammo")
				ok = false
			if player.locked:
				print("UI_TEST fail v20test reload locked player")
				ok = false
			await _wait(c.reload_time + 0.2)
			if c.is_reloading() or c.ammo != 30 or c.reserve != 60 or GameState.ammo_for("ak47") != 30 or GameState.reserve_for("ak47") != 60:
				print("UI_TEST fail v20test reload finish reloading=", c.is_reloading(), " ammo=", c.ammo, " res=", c.reserve, " gs_res=", GameState.reserve_for("ak47"))
				ok = false
		c.ammo = 10
		GameState.set_ammo("ak47", 10)
		c.try_reload()
		await _wait(0.2)
		if not c.is_reloading():
			print("UI_TEST fail v20test manual reload not started")
			ok = false
		else:
			await _wait(c.reload_time + 0.2)
			if c.ammo != 30 or c.reserve != 30:
				print("UI_TEST fail v20test manual reload finish ammo=", c.ammo, " res=", c.reserve)
				ok = false

		# 4.2 击退（不穿墙/不出界）
		GameState.equip_weapon("iron_pipe")
		c._load_weapon()
		c._clear_enemies()
		c._buffs.clear()
		c._invincible_t = 0.0
		c._knock_t = 0.0
		c._knock_vel = Vector3.ZERO
		GameState.stats["hp"] = 100
		c._player_hp = 100
		c._update_party_hud()
		var st_c := stage_obj as MirrorDungeonStage
		var room_c: Dictionary = st_c.get_room(_dungeon_room_id) if st_c != null else {}
		var center_c: Vector3 = room_c.get("center", player.position)
		var kb_dir := center_c - player.position
		kb_dir.y = 0.0
		if kb_dir.length() < 0.2:
			kb_dir = Vector3(0.0, 0.0, -1.0)
		kb_dir = kb_dir.normalized()
		var pos_before := player.position
		c.apply_player_knockback(kb_dir, 9.0)
		await _wait(0.3)
		var kb_moved := player.position.distance_to(pos_before)
		if kb_moved < 0.12 or not c._is_free(player.position, player.body_radius):
			print("UI_TEST fail v20test knockback moved=", kb_moved, " free=", c._is_free(player.position, player.body_radius))
			ok = false
		c._player_hp = 100
		GameState.stats["hp"] = 100
		c._update_party_hud()
		var pos_b2 := player.position
		var hp_b2 := int(c._player_hp)
		c._damage_player(10, kb_dir)
		await _wait(0.3)
		if int(c._player_hp) >= hp_b2 or player.position.distance_to(pos_b2) < 0.12:
			print("UI_TEST fail v20test damage knockback hp=", hp_b2, "->", c._player_hp, " moved=", player.position.distance_to(pos_b2))
			ok = false

		# 4.3 冷兵器土狼时间：输入缓冲 + 命中宽容
		c._clear_enemies()
		c._attack_t = -1.0
		c._attack_cd = 0.0
		c._attack_buffered = false
		c._parry_t = -1.0
		if player.model != null:
			player.model.rotation.y = PI
		var fwd_c := Vector3(0.0, 0.0, -1.0)
		c._spawn_enemy(player.position + fwd_c * 1.15, "mirror_shard")
		c.try_attack()
		if c._attack_t < 0.0:
			print("UI_TEST fail v20test melee attack did not start")
			ok = false
		c._attack_t = -1.0
		c._attack_cd = 0.1
		c._attack_buffered = false
		c.try_attack()
		if not c._attack_buffered:
			print("UI_TEST fail v20test coyote buffer not set")
			ok = false
		await _wait(0.18)
		if not (c._attack_t >= 0.0 or c._attack_cd > 0.2):
			print("UI_TEST fail v20test coyote buffer did not fire atk_t=", c._attack_t, " cd=", c._attack_cd)
			ok = false
		await _wait(0.45)
		c._clear_enemies()
		c._attack_t = -1.0
		c._attack_cd = 0.0
		c._attack_buffered = false
		var e_grace: Dictionary = c._spawn_enemy(player.position + fwd_c * 1.15, "mirror_shard")
		var hp_grace := float(e_grace.hp)
		c.try_attack()
		var enode: Node3D = e_grace.node
		if enode != null:
			enode.position = player.position + fwd_c * (c.w_range + 0.55)
		await _wait(0.28)
		if float(e_grace.hp) >= hp_grace:
			print("UI_TEST fail v20test coyote hit grace hp=", e_grace.hp, "/", hp_grace)
			ok = false
		c._clear_enemies()
		await _wait(0.2)

		# 4.4 Buff：回复药剂每秒 +10（10 秒）与暂停不流逝
		# v2.8：屏蔽在场队友技能（低血量时队友会放护盾/治疗，干扰 regen 精确数值断言）
		for tm_v in c._teammates:
			var tm_r := tm_v as TeammateAI
			if tm_r != null:
				for s_v in TeammateSkillsScript.skills_for(tm_r.member_id):
					if s_v is Dictionary:
						tm_r.skill_cds[str((s_v as Dictionary).get("id", ""))] = 999.0
		c._player_hp = 40
		GameState.stats["hp"] = 40
		c._update_party_hud()
		c.grant_buff("regen", 10.0, 10.0)
		await _wait(0.6)
		var hp_after_regen := int(c._player_hp)
		if hp_after_regen < 43 or hp_after_regen > 50 or not c.is_buff_active("regen"):
			print("UI_TEST fail v20test regen hp 40->", hp_after_regen, " active=", c.is_buff_active("regen"))
			ok = false
		var hp_pause0 := int(c._player_hp)
		c.set_ui_paused(true)
		await _wait(0.35)
		c.set_ui_paused(false)
		if int(c._player_hp) != hp_pause0:
			print("UI_TEST fail v20test regen not paused ", hp_pause0, "->", c._player_hp)
			ok = false
		c._buffs.clear()
		c._player_hp = 40
		GameState.stats["hp"] = 40
		c.grant_buff("regen", 0.25, 10.0)
		await _wait(0.55)
		if c.is_buff_active("regen") or int(c._player_hp) < 41 or int(c._player_hp) > 47:
			print("UI_TEST fail v20test regen expire hp=", c._player_hp, " active=", c.is_buff_active("regen"))
			ok = false
		c._player_hp = 100
		GameState.stats["hp"] = 100
		c._update_party_hud()

		# 4.5 队友武器/防具/远程
		GameState.add_weapon_for("xia_zhi", "ak47", true)
		GameState.buy_armor_for("xia_zhi", "light_vest")
		c.start_battle(["gu_qinglan", "xia_zhi"], {})
		c.auto = false
		await _wait(0.15)
		var tm_x := _find_teammate(c, "xia_zhi")
		var tm_g := _find_teammate(c, "gu_qinglan")
		if tm_x == null or tm_x.weapon_id != "ak47" or tm_x.weapon_type != "ranged" or tm_x.mag_size != 30 or tm_x.max_hp != GameState.max_hp_for("xia_zhi"):
			print("UI_TEST fail v20test teammate xia_zhi ranged setup weapon=", (tm_x.weapon_id if tm_x != null else "null"), " type=", (tm_x.weapon_type if tm_x != null else "?"), " mag=", (tm_x.mag_size if tm_x != null else -1), " hp=", (tm_x.max_hp if tm_x != null else -1))
			ok = false
		if tm_g == null or tm_g.weapon_id != "frost_line" or tm_g.weapon_type != "melee":
			print("UI_TEST fail v20test teammate gu_qinglan default weapon=", (tm_g.weapon_id if tm_g != null else "null"))
			ok = false
		c._clear_enemies()
		var e_tm: Dictionary = c._spawn_enemy(player.position + fwd_c * (-3.5), "crystal_golem")
		var hp_tm0 := float(e_tm.hp)
		for tm_v in c._teammates:
			var tm_a := tm_v as TeammateAI
			if tm_a != null:
				tm_a.attack_cd = 0.0
				# v2.8：测远程队友枪械射击：先让队友技能进入长冷却，避免只放技能不开枪
				for s_v in TeammateSkillsScript.skills_for(tm_a.member_id):
					if s_v is Dictionary:
						tm_a.skill_cds[str((s_v as Dictionary).get("id", ""))] = 999.0
		await _wait(1.2)
		if float(e_tm.hp) >= hp_tm0 or (tm_x != null and tm_x.ammo >= tm_x.mag_size):
			print("UI_TEST fail v20test ranged teammate attack enemy_hp=", e_tm.hp, "/", hp_tm0, " ammo=", (tm_x.ammo if tm_x != null else -1))
			ok = false
		c._clear_enemies()

		# 4.6 升级解锁技能 + 击杀经验
		var lv_before := GameState.level
		GameState.add_xp(2000)
		if GameState.level < 8 or not GameState.skill_unlocked("mirror_guard"):
			print("UI_TEST fail v20test level unlock skills lv=", GameState.level)
			ok = false
		var e_kill: Dictionary = c._spawn_enemy(player.position + fwd_c * 1.5, "mirror_shard")
		var lv_k0 := GameState.level
		var xp_k0 := GameState.xp
		c._damage_enemy(e_kill, 9999.0, fwd_c)
		if GameState.level == lv_k0 and GameState.xp == xp_k0:
			print("UI_TEST fail v20test kill gave no xp")
			ok = false
		c._clear_enemies()
		GameState.stats["hp"] = GameState.stat("max_hp")
		c._player_hp = c.player_max_hp()
		c._update_party_hud()

		# 4.7 技能：火球 / 旋风斩 / 霜冻新星减速 / 群体回血 / 镜光护体 + HUD
		c._clear_enemies()
		c.select_skill("fireball")
		if c.active_skill_id() != "fireball" or GameState.active_skill != "fireball":
			print("UI_TEST fail v20test select fireball active=", c.active_skill_id(), " gs=", GameState.active_skill)
			ok = false
		var e_fb: Dictionary = c._spawn_enemy(player.position + fwd_c * 3.0, "crystal_golem")
		var hp_fb0 := float(e_fb.hp)
		c.try_skill()
		if c.skill_cooldown_left("fireball") <= 0.0:
			print("UI_TEST fail v20test fireball cooldown not set")
			ok = false
		await _wait(0.9)
		if float(e_fb.hp) >= hp_fb0:
			print("UI_TEST fail v20test fireball did no damage hp=", e_fb.hp, "/", hp_fb0)
			ok = false
		c._clear_enemies()
		c.select_skill("whirlwind")
		var e_ww: Dictionary = c._spawn_enemy(player.position + fwd_c * 1.2, "crystal_golem")
		var hp_ww0 := float(e_ww.hp)
		c.try_skill()
		await _wait(0.2)
		if float(e_ww.hp) >= hp_ww0:
			print("UI_TEST fail v20test whirlwind did no damage")
			ok = false
		c._clear_enemies()
		c.select_skill("frost_nova")
		var e_fn: Dictionary = c._spawn_enemy(player.position + fwd_c * 1.5, "crystal_golem")
		var hp_fn0 := float(e_fn.hp)
		c.try_skill()
		await _wait(0.2)
		if float(e_fn.hp) >= hp_fn0 or float(e_fn.get("slow_t", 0.0)) <= 0.0:
			print("UI_TEST fail v20test frost nova hp=", e_fn.hp, "/", hp_fn0, " slow_t=", e_fn.get("slow_t", 0.0))
			ok = false
		c._clear_enemies()
		c.select_skill("heal_wave")
		c._player_hp = 30
		GameState.stats["hp"] = 30
		c._update_party_hud()
		var tm_heal: TeammateAI = _find_teammate(c, "xia_zhi")
		if tm_heal != null:
			tm_heal.hp = 20
		c.try_skill()
		await _wait(0.15)
		if int(c._player_hp) <= 30 or (tm_heal != null and tm_heal.alive and tm_heal.hp <= 20):
			print("UI_TEST fail v20test heal wave player=", c._player_hp, " tm=", (tm_heal.hp if tm_heal != null else -1))
			ok = false
		c._buffs.clear()
		c._invincible_t = 0.0
		c.select_skill("mirror_guard")
		c._player_hp = 30
		GameState.stats["hp"] = 30
		c.try_skill()
		await _wait(0.15)
		if not c.is_invincible() or int(c._player_hp) <= 30:
			print("UI_TEST fail v20test mirror guard inv=", c.is_invincible(), " hp=", c._player_hp)
			ok = false
		await _wait(0.12)
		if action_hud != null:
			if action_hud.find_child("Btn_skill1", true, false) == null or action_hud.find_child("Btn_skill2", true, false) == null or action_hud.find_child("Btn_skill3", true, false) == null:
				print("UI_TEST fail v20test HUD 3 skill buttons missing")
				ok = false
			# 3 技能槽位装配 + HUD 同步 + 按钮 2 直接施放火球
			if not GameState.set_skill_slot(0, "mirror_guard") or not GameState.set_skill_slot(1, "fireball") or not GameState.set_skill_slot(2, "heal_wave"):
				print("UI_TEST fail v20test skill slot assign=", GameState.skill_slots_effective())
				ok = false
			c.refresh_skill_hud()
			await _wait(0.12)
			if c.skill_slot_id(0) != "mirror_guard" or c.skill_slot_id(1) != "fireball" or c.skill_slot_id(2) != "heal_wave":
				print("UI_TEST fail v20test combat skill slots=", c.skill_slot_id(0), "/", c.skill_slot_id(1), "/", c.skill_slot_id(2))
				ok = false
			if str(action_hud._skill_btn_slots[0].get("id", "")) != "mirror_guard" or not str(action_hud._skill_btns[0].text).begins_with(Loc.t("skill.mirror_guard.name")) or not str(action_hud._skill_btns[2].text).begins_with(Loc.t("skill.heal_wave.name")):
				print("UI_TEST fail v20test HUD skill button texts=", action_hud._skill_btns[0].text, " / ", action_hud._skill_btns[2].text)
				ok = false
			c.skill_cds.erase("fireball")
			c._clear_enemies()
			c._spawn_enemy(player.position + fwd_c * 3.0, "crystal_golem")
			action_hud._skill_btns[1].pressed.emit()
			await _wait(0.1)
			if c.skill_cooldown_left("fireball") <= 0.0:
				print("UI_TEST fail v20test HUD button 2 did not cast fireball")
				ok = false
			c._clear_enemies()
			c.skill_cds.clear()
			GameState.set_skill_slot(0, "parry")
			GameState.set_skill_slot(1, "fireball")
			GameState.set_skill_slot(2, "heal_wave")
			c.refresh_skill_hud()
		c.select_skill("parry")
		c._buffs.clear()
		c._invincible_t = 0.0

	# ---- 5) 地牢商人（复用 ShopPanel；按楼层/等级分档；关闭后恢复）
	await _debug_enter_merchant(3)
	var m_ok := await _wait_until(func() -> bool: return shop_panel != null and shop_panel.is_open() and _active_panel == "shop" and _shop_from_dungeon, 30.0)
	if not m_ok:
		print("UI_TEST fail v20test merchant panel not open active=", _active_panel, " open=", (shop_panel != null and shop_panel.is_open()))
		ok = false
	else:
		var mc: Array = shop_panel._categories()
		var me: Array = (mc[0] as Dictionary).get("entries", []) if not mc.is_empty() else []
		if me.size() != 5:
			print("UI_TEST fail v20test merchant entries=", me.size())
			ok = false
		var c_m := _stage_action_combat()
		if c_m != null and not c_m.ui_paused:
			print("UI_TEST fail v20test merchant did not pause combat")
			ok = false
		if player != null and not player.locked:
			print("UI_TEST fail v20test merchant did not lock player")
			ok = false
		# 买第一个 item 条目
		for ev in me:
			if ev is Dictionary and str((ev as Dictionary).get("type", "")) == "item":
				var iid_m := str((ev as Dictionary).get("id", ""))
				var price_m := int(shop_panel._price_of(ev as Dictionary))
				GameState.add_currency(price_m + 50)
				var cur_m := GameState.currency
				var cnt_m := GameState.item_count(iid_m)
				shop_panel._on_buy(iid_m, false)
				await _wait(0.08)
				if GameState.item_count(iid_m) != cnt_m + 1 or GameState.currency != cur_m - price_m:
					print("UI_TEST fail v20test merchant buy ", iid_m, " cnt=", GameState.item_count(iid_m), " cur=", GameState.currency)
					ok = false
				break
		shop_panel.close()
		await _wait(0.2)
		if _shop_from_dungeon or _active_panel != "" or busy or (player != null and player.locked) or (c_m != null and c_m.ui_paused):
			print("UI_TEST fail v20test merchant close state from_dungeon=", _shop_from_dungeon, " active=", _active_panel, " busy=", busy, " paused=", (c_m != null and c_m.ui_paused))
			ok = false

	# ---- 6) 防沉迷：20 层上限 + 博士无线电 + debug 开关
	_prep_story_state("2009-03-03")
	TimeSystem.begin("2009-03-03", "late_night")
	_daily3d_active = true
	_daily3d_date = "2009-03-03"
	_daily3d_phase = "night_dungeon"
	_hall_daily_active = true
	GameState.mirror_climb_date = "2009-03-03"
	GameState.mirror_climb_count = 20
	Settings.set_debug_cheat("floor_limit", false)
	dialogue.auto_play = true
	var gate1: bool = await _climb_gate("daily")
	dialogue.auto_play = false
	if gate1 or GameState.climb_today() != 20:
		print("UI_TEST fail v20test climb gate at 20 returned=", gate1, " count=", GameState.climb_today())
		ok = false
	var radio_txt := Loc.t("ui.radio.too_fast")
	if radio_txt == "" or radio_txt.begins_with("⟦") or not (radio_txt.contains("太快") or radio_txt.to_lower().contains("too fast")):
		print("UI_TEST fail v20test radio text=", radio_txt)
		ok = false
	if _climb_context_limited("story") or _climb_context_limited("test") or not _climb_context_limited("debug"):
		print("UI_TEST fail v20test story/test should bypass climb limit, debug should be limited")
		ok = false
	Settings.set_debug_cheat("floor_limit", true)
	var gate2: bool = await _climb_gate("daily")
	Settings.set_debug_cheat("floor_limit", false)
	if not gate2:
		print("UI_TEST fail v20test debug floor_limit toggle did not bypass")
		ok = false
	# 进入第 1 层计数 + 第 21 层被无线电阻止
	GameState.mirror_climb_count = 0
	GameState.mirror_climb_date = "2009-03-03"
	_hall_daily_active = true
	_daily3d_active = true
	_daily3d_date = "2009-03-03"
	await _enter_mirror_dungeon(1, "daily")
	var c_d := await _wait_until(func() -> bool: return current_stage == STAGE_DUNGEON and _dungeon_active and not busy and _stage_action_combat() != null and player != null and not player.locked, 40.0)
	if not c_d or GameState.climb_today() != 1:
		print("UI_TEST fail v20test climb count entry=", GameState.climb_today(), " ready=", c_d)
		ok = false
	else:
		GameState.mirror_climb_count = 20
		dialogue.auto_play = true
		await _dungeon_use_next_portal()
		dialogue.auto_play = false
		await _wait(0.15)
		if _dungeon_floor != 1 or not _dungeon_climb_need_leave:
			print("UI_TEST fail v20test 21st floor not blocked floor=", _dungeon_floor, " need_leave=", _dungeon_climb_need_leave)
			ok = false
	# v1.20.1：调试传送进入的地牢（debug 上下文）同样受 20 层上限约束
	_daily3d_active = false
	_daily3d_date = ""
	_hall_daily_active = false
	_debug_enter_dungeon(1)
	var c_dbg := await _wait_until(func() -> bool: return current_stage == STAGE_DUNGEON and _dungeon_active and not busy and _stage_action_combat() != null and player != null and not player.locked, 40.0)
	if not c_dbg or _dungeon_context != "debug" or GameState.climb_today() != 1:
		print("UI_TEST fail v20test debug dungeon entry ready=", c_dbg, " ctx=", _dungeon_context, " count=", GameState.climb_today())
		ok = false
	else:
		GameState.mirror_climb_count = 20
		GameState.mirror_climb_date = TimeSystem.date_str()
		dialogue.auto_play = true
		await _dungeon_use_next_portal()
		dialogue.auto_play = false
		await _wait(0.15)
		if _dungeon_floor != 1 or not _dungeon_climb_need_leave:
			print("UI_TEST fail v20test debug context 21st floor not blocked floor=", _dungeon_floor, " need_leave=", _dungeon_climb_need_leave)
			ok = false

	# ---- 7) 睡眠评级 / 课堂趴睡 / 猝死 Game Over / 存档字段
	_prep_story_state("2009-03-03")
	TimeSystem.begin("2009-03-03", "morning")
	if GameState.grade("sleep") != "B":
		print("UI_TEST fail v20test sleep default=", GameState.grade("sleep"))
		ok = false
	if GameState.shift_sleep_grade(-1) != "B-" or GameState.is_sleep_exhausted():
		print("UI_TEST fail v20test sleep shift down=", GameState.grade("sleep"))
		ok = false
	_daily3d_active = true
	_daily3d_date = "2009-03-03"
	GameState.set_flag("daily_nap_2009-03-03", false)
	_maybe_class_nap_recover()
	if GameState.grade("sleep") != "B":
		print("UI_TEST fail v20test class nap recover=", GameState.grade("sleep"))
		ok = false
	GameState.shift_sleep_grade(-1)
	_maybe_class_nap_recover()
	if GameState.grade("sleep") != "B-":
		print("UI_TEST fail v20test class nap should once per day=", GameState.grade("sleep"))
		ok = false
	GameState.set_grade("sleep", "A+")
	GameState.shift_sleep_grade(1)
	if GameState.grade("sleep") != "A+":
		print("UI_TEST fail v20test sleep cap A+=", GameState.grade("sleep"))
		ok = false
	GameState.set_grade("sleep", "B")
	GameState.set_flag("sleep_climbed_2009-03-03", true)
	_apply_sleep_day_end("2009-03-03")
	if GameState.grade("sleep") != "B-":
		print("UI_TEST fail v20test sleep day end climb=", GameState.grade("sleep"))
		ok = false
	GameState.set_flag("sleep_climbed_2009-03-04", false)
	_apply_sleep_day_end("2009-03-04")
	if GameState.grade("sleep") != "B":
		print("UI_TEST fail v20test sleep day end rest=", GameState.grade("sleep"))
		ok = false
	# 猝死 Game Over
	_prep_story_state("2009-03-03")
	TimeSystem.begin("2009-03-03", "late_night")
	_daily3d_active = true
	_daily3d_date = "2009-03-03"
	_daily3d_phase = "night_home"
	GameState.set_grade("sleep", "D-")
	await _run_sudden_death()
	await _wait(0.2)
	if current_stage != STAGE_END or _end_mode != "sudden_death" or end_layer == null:
		print("UI_TEST fail v20test sudden death stage=", current_stage, " mode=", _end_mode, " layer=", (end_layer != null))
		ok = false
	Settings.set_debug_cheat("floor_limit", orig_no_limit)
	dialogue.auto_play = false
	_auto_story = false
	print("UI_TEST v20test ", "OK" if ok else "FAIL")


## 调试自测（v1.20.1/v1.20.2）：--ui-test=climbtest
## 覆盖：日常凌晨大厅左侧镜界阶梯→第 1 层起逐层爬到第 20 层，第 21 层被博士无线电（钟怀远）阻止；
##      调试传送进入的地牢（debug 上下文）同样受限并计数；Settings.debug_no_floor_limit 解除上限；
##      story/test 上下文不受限；队友经验规则（v1.20.2：不共享主角经验；只来自自己击杀怪物 + 每过一天自然 20，
##      同日一次）、队友升级成长/在场队友血量防御刷新/存档往返与旧档默认。
func _debug_climb_test() -> void:
	var ok := true
	var orig_no_limit := bool(Settings.debug_no_floor_limit)
	Settings.set_debug_cheat("floor_limit", false)
	dialogue.auto_play = false
	_auto_story = false
	_auto_combat = false
	_debug_flow = false

	# 1) 上下文判定
	if not _climb_context_limited("daily") or not _climb_context_limited("hall") or not _climb_context_limited("debug"):
		print("UI_TEST fail climbtest daily/hall/debug should be limited")
		ok = false
	if _climb_context_limited("story") or _climb_context_limited("test"):
		print("UI_TEST fail climbtest story/test should bypass")
		ok = false

	# 2) 日常凌晨大厅：左侧阶梯进第 1 层 → 逐层爬镜梯到第 20 层 → 第 21 层被无线电阻止
	_prep_story_state("2009-03-07")
	TimeSystem.begin("2009-03-07", "late_night")
	_daily3d_active = true
	_daily3d_date = "2009-03-07"
	_daily3d_phase = "night_hall"
	_hall_daily_active = true
	_hall_daily_floor = 1
	GameState.mirror_climb_date = "2009-03-07"
	GameState.mirror_climb_count = 0
	await _enter_daily_hall(1, false)
	var hall_ok := await _wait_until(func() -> bool: return current_stage == STAGE_HALL and not busy and player != null and not player.locked, 30.0)
	if not hall_ok:
		print("UI_TEST fail climbtest daily hall not ready")
		Settings.set_debug_cheat("floor_limit", orig_no_limit)
		print("UI_TEST climbtest FAIL")
		return
	_on_hall_tower_enter()
	var f1_ok := await _wait_until(func() -> bool: return current_stage == STAGE_DUNGEON and _dungeon_active and not busy and _stage_action_combat() != null and player != null and not player.locked, 40.0)
	if not f1_ok or _dungeon_floor != 1 or GameState.climb_today() != 1:
		print("UI_TEST fail climbtest tower floor1=", _dungeon_floor, " count=", GameState.climb_today(), " ready=", f1_ok)
		ok = false
	else:
		Engine.time_scale = 6.0
		for i in 19:
			await _dungeon_use_next_portal()
			var want_floor := i + 2
			var ready := await _wait_until(func() -> bool: return current_stage == STAGE_DUNGEON and _dungeon_active and not busy and player != null and not player.locked and _dungeon_floor == want_floor, 30.0)
			if not ready:
				print("UI_TEST fail climbtest floor not ready want=", want_floor, " got=", _dungeon_floor)
				ok = false
				break
		Engine.time_scale = 1.0
		if _dungeon_floor != 20 or GameState.climb_today() != 20:
			print("UI_TEST fail climbtest climb to 20 floor=", _dungeon_floor, " count=", GameState.climb_today())
			ok = false
		else:
			dialogue.auto_play = true
			await _dungeon_use_next_portal()
			dialogue.auto_play = false
			await _wait(0.15)
			if _dungeon_floor != 20 or not _dungeon_climb_need_leave or GameState.climb_today() != 20:
				print("UI_TEST fail climbtest 21st floor not blocked floor=", _dungeon_floor, " count=", GameState.climb_today(), " need_leave=", _dungeon_climb_need_leave)
				ok = false
		Engine.time_scale = 1.0

	# 3) 调试传送进入的地牢（debug 上下文）同样受 20 层上限约束
	_daily3d_active = false
	_daily3d_date = ""
	_hall_daily_active = false
	_debug_enter_dungeon(1)
	var d_ok := await _wait_until(func() -> bool: return current_stage == STAGE_DUNGEON and _dungeon_active and not busy and _stage_action_combat() != null and player != null and not player.locked, 40.0)
	if not d_ok or _dungeon_context != "debug" or GameState.climb_today() != 1:
		print("UI_TEST fail climbtest debug entry ready=", d_ok, " ctx=", _dungeon_context, " count=", GameState.climb_today())
		ok = false
	else:
		GameState.mirror_climb_count = 20
		GameState.mirror_climb_date = TimeSystem.date_str()
		dialogue.auto_play = true
		await _dungeon_use_next_portal()
		dialogue.auto_play = false
		await _wait(0.15)
		if _dungeon_floor != 1 or not _dungeon_climb_need_leave:
			print("UI_TEST fail climbtest debug 21st floor not blocked floor=", _dungeon_floor, " need_leave=", _dungeon_climb_need_leave)
			ok = false

	# 4) 调试开关解除上限
	Settings.set_debug_cheat("floor_limit", true)
	var g_open: bool = await _climb_gate("debug")
	if not g_open:
		print("UI_TEST fail climbtest debug floor_limit toggle did not bypass")
		ok = false
	Settings.set_debug_cheat("floor_limit", orig_no_limit)

	# 5) 队友经验规则（v1.20.2）：不共享主角经验；只来自「自己击杀怪物」+「每过一天自然 +20」
	_prep_story_state("2009-03-07")
	TimeSystem.begin("2009-03-07", "late_night")
	if GameState.teammate_level("gu_qinglan") != 3 or GameState.teammate_level("xia_zhi") != 2 or GameState.teammate_level("zhou_hang") != 2 or GameState.max_hp_for("xia_zhi") != 95 or GameState.total_def("xia_zhi") != 12:
		print("UI_TEST fail climbtest teammate base lv=", GameState.teammate_level("xia_zhi"), "/", GameState.teammate_level("gu_qinglan"), " hp=", GameState.max_hp_for("xia_zhi"), " def=", GameState.total_def("xia_zhi"))
		ok = false
	var lv_flags := [false]
	GameState.teammate_leveled_up.connect(func(cid: String, _lv: int) -> void:
		if cid == "xia_zhi":
			lv_flags[0] = true)
	# 5.1 主角经验绝不共享给队友
	GameState.add_xp(240)
	if bool(lv_flags[0]) or GameState.teammate_level("xia_zhi") != 2 or GameState.teammate_xp_value("xia_zhi") != 0 or GameState.teammate_xp_value("gu_qinglan") != 0 or GameState.teammate_xp_value("zhou_hang") != 0:
		print("UI_TEST fail climbtest player xp should not share xia=", GameState.teammate_level("xia_zhi"), "/", GameState.teammate_xp_value("xia_zhi"), " gu_xp=", GameState.teammate_xp_value("gu_qinglan"), " zhou_xp=", GameState.teammate_xp_value("zhou_hang"), " sig=", lv_flags[0])
		ok = false
	# 5.2 每过一天自然 +20 经验（三人各 +20，同一天只发一次）
	GameState.grant_daily_teammate_xp("2009-03-07")
	if GameState.teammate_xp_value("xia_zhi") != 20 or GameState.teammate_xp_value("gu_qinglan") != 20 or GameState.teammate_xp_value("zhou_hang") != 20:
		print("UI_TEST fail climbtest daily xp xia=", GameState.teammate_xp_value("xia_zhi"), " gu=", GameState.teammate_xp_value("gu_qinglan"), " zhou=", GameState.teammate_xp_value("zhou_hang"))
		ok = false
	if GameState.grant_daily_teammate_xp("2009-03-07") != 0 or GameState.teammate_xp_value("xia_zhi") != 20:
		print("UI_TEST fail climbtest daily xp must once per day xia=", GameState.teammate_xp_value("xia_zhi"))
		ok = false
	GameState.grant_daily_teammate_xp("2009-03-08")
	if GameState.teammate_xp_value("xia_zhi") != 40 or GameState.teammate_xp_value("gu_qinglan") != 40 or GameState.teammate_xp_value("zhou_hang") != 40:
		print("UI_TEST fail climbtest daily xp next day xia=", GameState.teammate_xp_value("xia_zhi"), " gu=", GameState.teammate_xp_value("gu_qinglan"))
		ok = false
	# 存档往返（队友等级/经验 + 每日发放 flag）
	var sdict := GameState.to_dict()
	if not sdict.has("teammate_levels") or not sdict.has("teammate_xp"):
		print("UI_TEST fail climbtest save missing teammate fields")
		ok = false
	GameState.from_dict(sdict)
	if GameState.teammate_xp_value("xia_zhi") != 40 or not bool(GameState.get_flag("teammate_daily_xp_2009-03-07", false)):
		print("UI_TEST fail climbtest save roundtrip xia_xp=", GameState.teammate_xp_value("xia_zhi"))
		ok = false
	if GameState.grant_daily_teammate_xp("2009-03-07") != 0:
		print("UI_TEST fail climbtest daily xp flag not saved")
		ok = false
	var oldd := sdict.duplicate(true)
	oldd.erase("teammate_levels")
	oldd.erase("teammate_xp")
	GameState.from_dict(oldd)
	if GameState.teammate_level("gu_qinglan") != 3 or GameState.teammate_level("xia_zhi") != 2 or GameState.teammate_xp_value("xia_zhi") != 0:
		print("UI_TEST fail climbtest old save teammate defaults gu=", GameState.teammate_level("gu_qinglan"), " xia=", GameState.teammate_level("xia_zhi"))
		ok = false
	# 5.3 队友自己击杀怪物才获得经验（击杀归属 = 该队友）+ 升级时在场队友刷新
	_prep_story_state("2009-03-07")
	TimeSystem.begin("2009-03-07", "late_night")
	await _enter_mirror_dungeon(1, "test")
	var c_ok := await _wait_until(func() -> bool: return current_stage == STAGE_DUNGEON and _dungeon_active and not busy and _stage_action_combat() != null and player != null and not player.locked, 40.0)
	if not c_ok:
		print("UI_TEST fail climbtest combat not ready")
		ok = false
	else:
		var cb := _stage_action_combat()
		var tm := _find_teammate(cb, "xia_zhi")
		if tm == null or player == null:
			print("UI_TEST fail climbtest teammate missing")
			ok = false
		else:
			var fwd_x := Vector3(0.0, 0.0, 1.0)
			# 主角击杀 mirror_shard：主角拿经验，队友不加
			var px0 := int(GameState.xp)
			var e_p: Dictionary = cb._spawn_enemy(player.position + fwd_x * 1.2, "mirror_shard")
			cb._damage_enemy(e_p, 99999.0, fwd_x)
			if GameState.teammate_xp_value("xia_zhi") != 0 or GameState.teammate_xp_value("gu_qinglan") != 0 or GameState.teammate_xp_value("zhou_hang") != 0 or GameState.xp == px0:
				print("UI_TEST fail climbtest player kill xia_xp=", GameState.teammate_xp_value("xia_zhi"), " gu_xp=", GameState.teammate_xp_value("gu_qinglan"), " pxp=", px0, "->", GameState.xp)
				ok = false
			# 夏栀击杀 mirror_shard：只有夏栀 +12，其他队友不加
			var e_x: Dictionary = cb._spawn_enemy(player.position + fwd_x * 1.4, "mirror_shard")
			cb._damage_enemy(e_x, 99999.0, fwd_x, "xia_zhi")
			if GameState.teammate_xp_value("xia_zhi") != 12 or GameState.teammate_xp_value("gu_qinglan") != 0 or GameState.teammate_xp_value("zhou_hang") != 0:
				print("UI_TEST fail climbtest teammate own kill xia_xp=", GameState.teammate_xp_value("xia_zhi"), " gu_xp=", GameState.teammate_xp_value("gu_qinglan"), " zhou_xp=", GameState.teammate_xp_value("zhou_hang"))
				ok = false
			# 夏栀再自己击杀碎镜守卫（+120）：12+120 → Lv2→Lv3，在场队友上限+15/HP+15/防御+2 + 升级信号
			lv_flags[0] = false
			var mh0 := tm.max_hp
			var hp0 := tm.hp
			var df0 := tm.defense
			var e_b: Dictionary = cb._spawn_enemy(player.position + fwd_x * 1.6, "shard_guardian")
			cb._damage_enemy(e_b, 999999.0, fwd_x, "xia_zhi")
			if not bool(lv_flags[0]) or GameState.teammate_level("xia_zhi") != 3 or GameState.teammate_xp_value("xia_zhi") != 12 or tm.max_hp != mh0 + 15 or tm.hp != hp0 + 15 or tm.defense != df0 + 2:
				print("UI_TEST fail climbtest teammate kill levelup sig=", lv_flags[0], " lv=", GameState.teammate_level("xia_zhi"), " xp=", GameState.teammate_xp_value("xia_zhi"), " max ", mh0, "->", tm.max_hp, " hp ", hp0, "->", tm.hp, " def ", df0, "->", tm.defense)
				ok = false
			if GameState.max_hp_for("xia_zhi") != 110 or GameState.total_def("xia_zhi") != 14:
				print("UI_TEST fail climbtest teammate growth hp=", GameState.max_hp_for("xia_zhi"), " def=", GameState.total_def("xia_zhi"))
				ok = false
	# 5.4 真正进入新的一天（_enter_day）自动发放每日 20 经验；同一天不重复发
	_prep_story_state("2009-03-09")
	var xp_before_day := GameState.teammate_xp_value("xia_zhi")
	_enter_day("2009-03-10")
	if GameState.teammate_xp_value("xia_zhi") != xp_before_day + 20 or GameState.teammate_xp_value("gu_qinglan") != 20 or not bool(GameState.get_flag("teammate_daily_xp_2009-03-10", false)) or GameState.grant_daily_teammate_xp("2009-03-10") != 0:
		print("UI_TEST fail climbtest enter_day daily xp before=", xp_before_day, " xia=", GameState.teammate_xp_value("xia_zhi"), " gu=", GameState.teammate_xp_value("gu_qinglan"), " flag=", bool(GameState.get_flag("teammate_daily_xp_2009-03-10", false)))
		ok = false
	Engine.time_scale = 1.0
	dialogue.auto_play = false
	Settings.set_debug_cheat("floor_limit", orig_no_limit)
	_auto_story = false
	print("UI_TEST climbtest ", "OK" if ok else "FAIL")


func _find_teammate(c: ActionCombat, id: String) -> TeammateAI:
	if c == null:
		return null
	for tm_v in c._teammates:
		var tm := tm_v as TeammateAI
		if tm != null and tm.member_id == id:
			return tm
	return null


## 调试自测（v1.19）：--ui-test=weapontest
## 覆盖：10 把武器/模型数据、商店翻书式分页（分类/翻页/购买）、角色挂载 3D 武器、
## 冷兵器可移动攻击 / 热武器射击锁移动、霰弹枪扇形多目标、无敌药剂、队友碰撞（不穿墙）、
## 队友阵亡跨层保持 + 复活药剂、离开迷宫重置、玩家阵亡 Game Over。
func _debug_weapon_test() -> void:
	var ok := true
	dialogue.auto_play = false
	_auto_story = false
	_auto_combat = false

	# ---- 1) 数据：10 把商店武器 + 模型文件 + 医疗/道具
	var shop := GameState.shop_def("hall_shop")
	var cats: Array = shop.get("categories", [])
	var w_ids: Array = []
	var cat_ids: Array = []
	for c_v in cats:
		if not (c_v is Dictionary):
			continue
		var c: Dictionary = c_v
		cat_ids.append(str(c.get("id", "")))
		for e_v in c.get("entries", []):
			if e_v is Dictionary and str((e_v as Dictionary).get("type", "")) == "weapon":
				w_ids.append(str((e_v as Dictionary).get("id", "")))
	if w_ids.size() != 10:
		print("UI_TEST fail weapontest shop weapons=", w_ids.size())
		ok = false
	for cid in ["medical", "weapon", "item"]:
		if not cat_ids.has(cid):
			print("UI_TEST fail weapontest shop category missing ", cid)
			ok = false
	for wid_v in w_ids:
		var wd := GameState.weapon_def(str(wid_v))
		var model := str(wd.get("model", ""))
		if model == "" or not ResourceLoader.exists("res://assets/models/weapons/" + model + ".glb"):
			print("UI_TEST fail weapontest weapon model missing ", wid_v, " model=", model)
			ok = false
	for iid in ["low_heal", "small_heal", "bandage", "high_heal", "big_heal", "strange_medicine", "unknown_potion", "revive_potion", "return_orb"]:
		if GameState.item_def(iid).is_empty():
			print("UI_TEST fail weapontest item missing ", iid)
			ok = false

	# ---- 2) 大厅商店翻书式面板
	_debug_jump("hall")
	var hall_ok := await _wait_until(func() -> bool: return current_stage == STAGE_HALL and player != null and not busy, 20.0)
	if not hall_ok:
		print("UI_TEST fail weapontest hall not ready")
		ok = false
	else:
		GameState.add_currency(5000)
		_open_shop_panel()
		await _wait(0.2)
		if not shop_panel.is_open():
			print("UI_TEST fail weapontest shop not open")
			ok = false
		else:
			shop_panel._on_tab("weapon")
			await _wait(0.15)
			if shop_panel._cat != "weapon" or shop_panel._page != 0 or shop_panel._page_count() != 2:
				print("UI_TEST fail weapontest weapon pages cat=", shop_panel._cat, " page=", shop_panel._page, " count=", shop_panel._page_count())
				ok = false
			shop_panel._flip(1)
			await _wait(0.25)
			if shop_panel._page != 1:
				print("UI_TEST fail weapontest flip page=", shop_panel._page)
				ok = false
			shop_panel._on_select("ak47")
			await _wait(0.08)
			var cur0 := GameState.currency
			shop_panel._on_buy("ak47", true)
			await _wait(0.08)
			if not GameState.own_weapon("ak47") or GameState.currency != cur0 - 2700:
				print("UI_TEST fail weapontest buy ak47 owned=", GameState.own_weapon("ak47"), " cur=", GameState.currency, " before=", cur0)
				ok = false
			shop_panel._on_tab("medical")
			await _wait(0.1)
			if shop_panel._page_count() != 2:
				print("UI_TEST fail weapontest medical pages=", shop_panel._page_count())
				ok = false
			shop_panel._on_select("strange_medicine")
			shop_panel._on_buy("strange_medicine", false)
			await _wait(0.08)
			shop_panel._on_tab("item")
			await _wait(0.1)
			shop_panel._on_select("revive_potion")
			shop_panel._on_buy("revive_potion", false)
			await _wait(0.08)
			if GameState.item_count("strange_medicine") != 1 or GameState.item_count("revive_potion") != 1:
				print("UI_TEST fail weapontest buy items strange=", GameState.item_count("strange_medicine"), " revive=", GameState.item_count("revive_potion"))
				ok = false
			shop_panel.close()
			await _wait(0.2)

	# ---- 3) 进入地牢：武器挂载 / 移动规则 / 霰弹枪 / 无敌 / 队友碰撞
	_debug_enter_dungeon(1)
	var ready := await _wait_until(func() -> bool:
		return current_stage == STAGE_DUNGEON and _dungeon_active and not busy and player != null and not player.locked and _stage_action_combat() != null, 45.0)
	if not ready:
		print("UI_TEST fail weapontest dungeon not ready stage=", current_stage, " active=", _dungeon_active, " busy=", busy)
		ok = false
	else:
		var c := _stage_action_combat()
		await _wait(0.2)
		# 3.1 武器挂载：玩家 + 2 队友
		GameState.equip_weapon("iron_pipe")
		c._load_weapon()
		if player.rig == null or not player.rig.has_weapon() or player.rig.weapon_ranged:
			print("UI_TEST fail weapontest pipe not attached has=", (player.rig != null and player.rig.has_weapon()))
			ok = false
		for tm_v in c._teammates:
			var tm := tm_v as TeammateAI
			if tm == null or tm.rig == null or not tm.rig.has_weapon():
				print("UI_TEST fail weapontest teammate weapon missing")
				ok = false
		# 3.2 冷兵器：攻击不锁移动，可在挥砍中移动
		c._clear_enemies()
		c.spawn_enemy_at(player.position + Vector3(0.0, 0.0, -1.25))
		c._attack_t = -1.0
		c._attack_cd = 0.0
		c.try_attack()
		if player.locked or c._attack_t < 0.0:
			print("UI_TEST fail weapontest melee locked=", player.locked, " atk_t=", c._attack_t)
			ok = false
		var p0 := player.position
		joystick.value = Vector2(1.0, 0.0)
		await _wait(0.12)
		joystick.value = Vector2.ZERO
		if player.position.distance_to(p0) < 0.05:
			print("UI_TEST fail weapontest melee cannot move while attacking dist=", player.position.distance_to(p0))
			ok = false
		await _wait(0.45)
		# 3.3 热武器（AK47）：射击时锁移动，收枪后解锁
		GameState.add_weapon("ak47")
		GameState.equip_weapon("ak47")
		c._load_weapon()
		if not player.rig.weapon_ranged:
			print("UI_TEST fail weapontest ak47 not ranged model")
			ok = false
		c._clear_enemies()
		c.spawn_enemy_at(player.position + Vector3(0.0, 0.0, -3.0))
		c._attack_t = -1.0
		c._attack_cd = 0.0
		c.try_attack()
		if not player.locked:
			print("UI_TEST fail weapontest ranged did not lock player")
			ok = false
		var p1 := player.position
		joystick.value = Vector2(1.0, 0.0)
		await _wait(0.08)
		joystick.value = Vector2.ZERO
		if player.position.distance_to(p1) > 0.01:
			print("UI_TEST fail weapontest ranged moved while shooting dist=", player.position.distance_to(p1))
			ok = false
		await _wait(0.25)
		if player.locked:
			print("UI_TEST fail weapontest ranged still locked after shot")
			ok = false
		# 3.4 霰弹枪扇形同时命中两个敌人（测试期间让队友停手，避免干扰）
		for tm_v in c._teammates:
			var tmx := tm_v as TeammateAI
			if tmx != null:
				tmx.attack_cd = 5.0
				# v2.8：同时压住队友技能，避免测试霰弹枪时被队友技能干扰
				for s_v in TeammateSkillsScript.skills_for(tmx.member_id):
					if s_v is Dictionary:
						tmx.skill_cds[str((s_v as Dictionary).get("id", ""))] = 999.0
		GameState.add_weapon("shotgun")
		GameState.equip_weapon("shotgun")
		c._load_weapon()
		c._clear_enemies()
		var yaw := c._face_yaw()
		var fwd := c._forward(yaw)
		var right := Vector3(fwd.z, 0.0, -fwd.x)
		var e1: Dictionary = c._spawn_enemy(player.position + fwd * 2.0, "mirror_shard")
		var e2: Dictionary = c._spawn_enemy(player.position + fwd * 2.6 + right * 0.2, "mirror_shard")
		var hp1 := float(e1.hp)
		var hp2 := float(e2.hp)
		c._attack_t = -1.0
		c._attack_cd = 0.0
		c.try_attack()
		await _wait(0.14)
		if float(e1.hp) >= hp1 or float(e2.hp) >= hp2:
			print("UI_TEST fail weapontest shotgun spread hp1=", e1.hp, "/", hp1, " hp2=", e2.hp, "/", hp2)
			ok = false
		c._clear_enemies()
		c._attack_t = -1.0
		c._attack_cd = 0.0
		await _wait(0.3)
		# 3.5 无敌药剂：期间不受伤害，结束后恢复受伤
		GameState.equip_weapon("iron_pipe")
		c._load_weapon()
		GameState.stats["hp"] = 100
		c._player_hp = 100
		c._update_party_hud()
		c.grant_invincible(5.0)
		c._damage_player(30, Vector3(1.0, 0.0, 0.0))
		if c._player_hp != 100 or not c.is_invincible():
			print("UI_TEST fail weapontest invincible took damage hp=", c._player_hp, " inv=", c.is_invincible())
			ok = false
		c._invincible_t = 0.04
		await _wait(0.15)
		c._damage_player(10, Vector3(1.0, 0.0, 0.0))
		if c._player_hp >= 100:
			print("UI_TEST fail weapontest invincible did not expire hp=", c._player_hp)
			ok = false
		GameState.stats["hp"] = 100
		c._player_hp = 100
		c._update_party_hud()
		# 3.6 队友碰撞：不能穿墙，snap 只落到空位
		if c.obstacles.is_empty():
			print("UI_TEST fail weapontest combat obstacles empty")
			ok = false
		else:
			var tm0: TeammateAI = c._teammates[0] as TeammateAI
			var wall_r := Rect2()
			var found_wall := false
			for r_v in c.obstacles:
				var r: Rect2 = r_v
				if r.size.x >= 2.0 and r.size.y <= 1.0:
					wall_r = r
					found_wall = true
					break
			if found_wall and tm0 != null:
				var start := Vector3(wall_r.position.x - 0.4, 0.0, wall_r.position.y + wall_r.size.y * 0.5)
				if c._is_free(start, tm0.body_radius):
					tm0.position = start
					c._move_teammate(tm0, 3.0, 0.0)
					if not c._is_free(tm0.position, tm0.body_radius) or tm0.position.x > wall_r.position.x - tm0.body_radius + 0.01:
						print("UI_TEST fail weapontest teammate entered wall pos=", tm0.position, " wall=", wall_r)
						ok = false
				else:
					print("UI_TEST note weapontest wall test start not free, skipped")
			if tm0 != null and found_wall:
				tm0.position = Vector3(wall_r.position.x + wall_r.size.x * 0.5, 0.0, wall_r.position.y + wall_r.size.y * 0.5)
				c.snap_teammates_near(player.position, 2.2)
				if not c._is_free(tm0.position, tm0.body_radius):
					print("UI_TEST fail weapontest snap left teammate in wall pos=", tm0.position)
					ok = false

		# ---- 4) 队友阵亡跨层保持 + 复活药剂 + 离开迷宫重置
		c._clear_enemies()
		var victim: TeammateAI = c._teammates[0] as TeammateAI
		var victim_id := victim.member_id
		c._damage_teammate(victim, 999)
		if victim.alive or c.get_dead_teammates().size() != 1:
			print("UI_TEST fail weapontest teammate not dead alive=", victim.alive, " dead_n=", c.get_dead_teammates().size())
			ok = false
		await _enter_mirror_dungeon(_dungeon_floor + 1, _dungeon_context)
		var ready2 := await _wait_until(func() -> bool: return _dungeon_active and not busy and _stage_action_combat() != null and player != null and not player.locked, 30.0)
		if not ready2:
			print("UI_TEST fail weapontest floor2 not ready")
			ok = false
		else:
			var c2 := _stage_action_combat()
			var v2: TeammateAI = null
			var other_alive := true
			for tm_v in c2._teammates:
				var tm := tm_v as TeammateAI
				if tm == null:
					continue
				if tm.member_id == victim_id:
					v2 = tm
				elif not tm.alive:
					other_alive = false
			if v2 == null or v2.alive or (v2.rig != null and v2.rig.visible):
				print("UI_TEST fail weapontest dead teammate revived on next floor v2=", (v2 != null and v2.alive))
				ok = false
			if not other_alive:
				print("UI_TEST fail weapontest alive teammate died across floor")
				ok = false
			# 复活药剂
			GameState.add_item("revive_potion", 1)
			var rv_before := GameState.item_count("revive_potion")
			_consume_revive_potion(c2, victim_id)
			if v2 == null or not v2.alive or v2.hp <= 0 or not v2.rig.visible or GameState.item_count("revive_potion") != rv_before - 1:
				print("UI_TEST fail weapontest revive potion failed alive=", (v2 != null and v2.alive), " hp=", (v2.hp if v2 != null else -1), " count=", GameState.item_count("revive_potion"))
				ok = false
			# 离开迷宫后重置（再次进入全部存活）
			await _leave_dungeon_to_hall()
			var hall2 := await _wait_until(func() -> bool: return current_stage == STAGE_HALL and not busy and player != null, 30.0)
			if not hall2:
				print("UI_TEST fail weapontest leave dungeon to hall failed")
				ok = false
			else:
				if not _dungeon_party_state.is_empty():
					print("UI_TEST fail weapontest party state not cleared on leave")
					ok = false
				_debug_enter_dungeon(1)
				var ready3 := await _wait_until(func() -> bool: return _dungeon_active and not busy and _stage_action_combat() != null and player != null and not player.locked, 40.0)
				if not ready3:
					print("UI_TEST fail weapontest reenter dungeon failed")
					ok = false
				else:
					var c3 := _stage_action_combat()
					for tm_v in c3._teammates:
						var tm := tm_v as TeammateAI
						if tm != null and not tm.alive:
							print("UI_TEST fail weapontest teammate still dead after leaving dungeon")
							ok = false
					# ---- 5) 玩家阵亡 → Game Over 结束画面
					c3._clear_enemies()
					GameState.stats["hp"] = 5
					c3._player_hp = 5
					c3._update_party_hud()
					c3._damage_player(999, Vector3(0.0, 0.0, 1.0))
					var over_ok := await _wait_until(func() -> bool: return current_stage == STAGE_END and end_layer != null and _end_mode == "game_over", 15.0)
					if not over_ok:
						print("UI_TEST fail weapontest game over screen missing stage=", current_stage, " mode=", _end_mode, " end_layer=", (end_layer != null))
						ok = false
					elif _dungeon_active:
						print("UI_TEST fail weapontest dungeon still active after game over")
						ok = false
	print("UI_TEST weapontest ", "OK" if ok else "FAIL")
