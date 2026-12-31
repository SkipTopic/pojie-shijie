class_name StoryDirector
extends Node
## 五卷主线剧情导演：按 data/story/flow_vol1..5.json 执行「关键日」流程
##  - 每个 step 加载一张可走 3D 地图（一个地图一个 .tscn），支持自动对白、NPC/光点触发、Boss 战、期中考试、凌晨潜入、结局判定
##  - 详细字段规范见 docs/design/story_flow_schema.md
##  - 与 main 协作：main 提供加载地图/对话/黑屏/结局画面等能力；本脚本只在剧情模式（active=true）接管流程

const FLOW_PATHS := [
	"res://data/story/flow_vol1.json",
	"res://data/story/flow_vol2.json",
	"res://data/story/flow_vol3.json",
	"res://data/story/flow_vol4.json",
	"res://data/story/flow_vol5.json",
]
const EXAM_PATH := "res://data/exam_midterm.json"
const FLOW_EN_PATH := "res://data/i18n/flow_en.json"
const STORY_STAGE := "story"

## 现有地图锚点（[x, z]）；新地图（StoryLocationStage）用自己的 anchor_pos()
const ANCHORS := {
	"home": {
		# bed_wake 在剧情导演里统一指向「床边站立的空地」（床的碰撞盒 x1.9–3.1/z-4.1–-2.1，grow 后到 z=-1.82）
		# exit 指向玄关内的安全站位（EXIT_POS 本身紧贴北墙，出生会被墙的碰撞卡住）；desk 指向书桌/椅子南侧空地
		"default": [2.55, -1.55], "bed_side": [2.55, -1.55], "bed_wake": [2.55, -1.55],
		"living": [-1.9, 0.25], "kitchen": [-0.8, -0.9], "mirror": [-1.2, -3.0],
		"exit": [0.95, -3.3], "desk": [3.7, -1.1], "center": [-1.5, 0.5], "balcony": [-3.25, 4.2],
	},
	# v1.9 标准教室模块：净 6.6m(x) × 9.0m(z)，门在 z=-3.3 / +3.3，第 3 排主角座位于 (-2.10, 0.33)
	"classroom": {
		"default": [-2.85, -0.05], "seat": [-2.85, -0.05], "front": [0.0, -2.51], "door": [2.82, -3.3],
		"back_door": [2.82, 3.3], "podium": [1.0, -3.3], "center": [0.0, 0.0],
		"aisle_w": [-2.85, 0.0], "aisle_e": [2.85, 0.5], "window": [-2.85, 0.0],
		# 3/2 早读前就座：主角自己的座位（靠窗第 3 排）与夏栀相邻座位（同排右侧）、周航第 4 排
		"seat_sit": [-2.10, 0.33], "xia_zhi_seat": [-1.50, 0.33], "zhou_seat": [-1.50, 1.23],
	},
	"classroom_clean": {
		"default": [-2.85, -0.05], "seat": [-2.85, -0.05], "front": [0.0, -2.51], "door": [2.82, -3.3],
		"back_door": [2.82, 3.3], "podium": [1.0, -3.3], "center": [0.0, 0.0],
		"aisle_w": [-2.85, 0.0], "aisle_e": [2.85, 0.5], "window": [-2.85, 0.0],
	},
	"clubroom": {
		"default": [0.0, 1.6], "door": [0.0, 1.6], "mirror": [0.0, -1.0], "center": [0.3, 0.3],
		"desk": [2.2, 0.8], "window": [-2.6, 0.0],
	},
	"school_corridor": {
		"default": [0.0, 4.0], "start": [0.0, 4.0], "center": [0.0, -1.5], "door": [0.0, -4.5],
		"listen": [0.0, -4.2], "end": [0.0, -5.6],
	},
	"mirror_hall": {
		"default": [0.0, 3.8], "doctor": [0.0, -2.5], "center": [0.0, 0.8],
		"girl_left": [-2.3, -0.4], "girl_right": [2.3, -0.4], "save": [3.6, 2.2],
		"shop": [4.2, 0.9], "exit": [0.0, 4.2],
	},
	"mirror_floor1": {
		"default": [0.0, 3.4], "spawn": [0.0, 3.4], "center": [0.0, 0.0], "south": [0.0, 3.0],
		"north": [0.0, -3.4], "stairs": [0.0, -4.0], "chest": [5.6, -3.4],
		"return": [-6.2, 3.4], "east": [4.5, 1.5], "west": [-4.5, 1.5],
	},
	"lab_corridor": {
		# 东西向玻璃观察走廊（序章场景 2）：x 轴为主轴，西端 = 起点、东端 = 三号镜室气密门；
		# north/south 为五卷主线旧 flow 的别名，保留兼容（north→东端，south→西端）。
		"default": [-9.0, 0.0], "center": [0.0, 0.0], "west": [-9.0, 0.0], "east": [9.6, 0.0],
		"north": [9.6, 0.0], "south": [-9.0, 0.0],
	},
	"lab_room": {
		# 大镜厅（序章场景 3）：default=南侧入口内；center=房间中央同步位（剧情点）；mirror=镜台前可站人处
		# （fin_06_lab NPC 触发半径 1.5 / fin_08_lab required 点半径 1.35 均可从 default 走到）；west/east=两侧控制台过道。
		"default": [0.0, 3.55], "center": [0.0, 0.9], "mirror": [0.0, -1.35],
		"west": [-5.4, 0.0], "east": [5.4, 0.0],
	},
	"mirror_arena": {
		"default": [0.0, 2.6], "spawn": [0.0, 2.6], "center": [0.0, 0.0],
		"west": [-3.8, 1.0], "east": [3.8, 1.0], "north": [0.0, -2.6],
	},
}
## 新地图兜底锚点（StoryLocationStage 若未提供 anchor_pos 时使用）
const NEW_MAP_FALLBACK := {
	"car": {"default": [0.0, 2.4], "center": [0.0, 0.0], "dad": [-1.2, 0.2], "door": [1.4, 1.2], "curb": [0.0, 3.0]},
	"old_school": {"default": [0.0, 3.2], "center": [0.0, 0.5], "gate": [0.0, 4.0], "guard": [-1.6, 4.0],
		"corridor": [0.0, 1.0], "classroom": [-3.0, 0.2], "clubroom": [2.8, -1.2], "mirror": [2.8, -2.2], "yard": [0.0, 4.6]},
	"old_school_basement": {"default": [0.0, 3.0], "center": [0.0, 0.0], "door": [0.0, -2.2], "wall": [-2.2, 0.0], "stairs": [2.2, 1.6]},
	"hospital": {"default": [0.0, 3.0], "center": [0.0, 0.5], "clinic": [0.0, -1.0], "corridor": [2.2, 1.4], "ward": [-2.4, 0.6], "desk": [0.0, -0.4]},
	"river_park": {"default": [0.0, 3.0], "center": [0.0, 0.5], "bench": [0.0, 0.2], "river": [0.0, -2.8], "stall": [2.4, 0.8], "tree": [-2.6, 0.4]},
	"graveyard": {"default": [0.0, 3.2], "center": [0.0, 0.5], "grave": [0.0, -1.4], "car": [0.0, 3.8], "steps": [1.8, 1.6]},
	"qingshi_du": {"default": [0.0, 3.2], "center": [0.0, 0.5], "stone_table": [-1.5, 0.8], "river": [0.0, -2.6], "banyan": [2.2, -0.4], "steps": [0.0, 2.2]},
	"repair_shop": {"default": [0.0, 2.6], "center": [0.0, 0.5], "shen": [0.0, -0.4], "door": [-2.2, 1.2], "radio": [1.8, -0.6]},
	"auditorium": {"default": [0.0, 3.4], "center": [0.0, 0.8], "stage": [0.0, -2.6], "backstage": [3.2, -2.2],
		"parent_seat": [0.0, 1.4], "empty_seat": [-2.2, 1.2], "door": [3.0, 2.6]},
	"school_gate": {"default": [0.0, 3.2], "center": [0.0, 1.2], "gate": [0.0, 0.4], "line": [0.0, 1.6], "guard": [2.4, 1.0], "board": [-2.2, 0.8]},
	"school_office": {"default": [2.4, 1.4], "center": [0.0, 0.4], "dean": [0.0, -1.2], "door": [1.4, 0.4], "sofa": [-1.8, 0.6]},
	"street_shop": {"default": [0.0, 2.6], "center": [0.0, 0.5], "wang": [0.0, 0.2], "counter": [-1.6, 0.4], "shelf": [1.6, 0.2]},
	"mirror_lake": {"default": [0.0, 3.6], "center": [0.0, -0.5], "north": [0.0, -3.2], "south": [0.0, 3.2], "east": [3.6, 0.0], "west": [-3.6, 0.0]},
}
const MIRROR_MAPS := ["mirror_hall", "mirror_floor1", "mirror_lake", "mirror_arena"]

var main: Node = null
var active := false
var auto := false
var _loaded := false
var _days: Dictionary = {}          # date -> day dict
var _run_token := 0
var _cur_day: Dictionary = {}
var _cur_steps: Array = []
var _cur_step: Dictionary = {}
var _cur_map_key := ""
var _step_locked := false          # 当前 step 是否锁定玩家移动（上课就座 / 车途看风景）
var _triggers: Array = []
var _prompt_shown := ""
var _debug_log := false
var _flow_en: Dictionary = {}
var _flow_en_loaded := false


func setup(p_main: Node) -> void:
	main = p_main
	_debug_log = OS.get_cmdline_user_args().has("--story-log")
	_load_flow_en()


func _load_flow_en() -> void:
	if _flow_en_loaded:
		return
	_flow_en_loaded = true
	if FileAccess.file_exists(FLOW_EN_PATH):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(FLOW_EN_PATH))
		if d is Dictionary:
			_flow_en = d


func _log(msg: String) -> void:
	if _debug_log:
		print("STORY ", msg)


func _load_flows() -> void:
	if _loaded:
		return
	_loaded = true
	for path in FLOW_PATHS:
		if not FileAccess.file_exists(path):
			continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not (d is Dictionary):
			continue
		for day_v in (d as Dictionary).get("days", []):
			if day_v is Dictionary and str((day_v as Dictionary).get("date", "")) != "":
				_days[str((day_v as Dictionary)["date"])] = day_v
	_log("flows loaded days=%d" % _days.size())


func reload_flows() -> void:
	_loaded = false
	_days.clear()
	_load_flows()


func has_day(date_str: String) -> bool:
	_load_flows()
	return _days.has(date_str)


func day_ids() -> Array:
	_load_flows()
	return _days.keys()


func stop() -> void:
	_run_token += 1
	active = false
	_clear_triggers()
	_set_prompt("")


## 开始某一天的关键日流程（由 main._enter_day 调用；本函数不阻塞调用方）
func start_day(date_str: String) -> bool:
	_load_flows()
	if not _days.has(date_str):
		return false
	_run_token += 1
	var token := _run_token
	active = true
	_cur_day = _days[date_str]
	_cur_steps = _cur_day.get("steps", [])
	_log("start_day %s id=%s steps=%d" % [date_str, str(_cur_day.get("id", "")), _cur_steps.size()])
	_run_sequence(token)
	return true


func _run_sequence(token: int) -> void:
	var i := 0
	while i < _cur_steps.size():
		if token != _run_token:
			return
		var step_v: Variant = _cur_steps[i]
		if not (step_v is Dictionary):
			i += 1
			continue
		var step: Dictionary = step_v
		if not StoryCond.check(step.get("cond")):
			i += 1
			continue
		var res: String = await _run_step(step, token)
		if token != _run_token:
			return
		if res == "ending":
			active = false
			return
		if res == "finish_day":
			break
		if res.begins_with("jump:"):
			var target := res.substr(5)
			var found := -1
			for k in range(i + 1, _cur_steps.size()):
				if _cur_steps[k] is Dictionary and str((_cur_steps[k] as Dictionary).get("id", "")) == target:
					found = k
					break
			i = found if found >= 0 else i + 1
		else:
			i += 1
	if token != _run_token:
		return
	active = false
	_log("day done")
	if main != null and main.has_method("_after_story_day"):
		main._after_story_day()


# ---------------------------------------------------------------- 单步执行

func _run_step(step: Dictionary, token: int) -> String:
	_cur_step = step
	_step_locked = bool(step.get("lock_move", false)) or bool(step.get("player_sitting", false))
	var kind := str(step.get("kind", "normal"))
	var sid := str(step.get("id", ""))
	_log("step %s kind=%s map=%s" % [sid, kind, str(step.get("map", ""))])
	if step.has("black_text"):
		main._lock_player()
		for bt in step.get("black_text", []):
			await main.hud.black_text(_text(str(bt)), 1.0)
			if token != _run_token:
				return "next"
		main._unlock_player()
	var ok: bool = await _enter_map(step, token)
	if token != _run_token:
		return "next"
	if not ok:
		return "next"
	_set_objective(step)
	await _play_scene_list(step.get("scenes_before", []), token)
	if token != _run_token:
		return "next"
	# 过场停留（如「去上学的路上」看车窗外风景）：正常游玩停留 linger 秒，自动回归只停一小会儿
	var linger_s := float(step.get("linger", 0.0))
	if linger_s > 0.0:
		await get_tree().create_timer(0.15 if auto else linger_s).timeout
		if token != _run_token:
			return "next"
	# 去上学的路上：固定旁白/停留之后随机堵车事件（爸爸抱怨堵车，最后仍然赶上）
	if str(step.get("map", "")) == "school_ride" and main != null and main.has_method("_maybe_ride_traffic_jam"):
		await main._maybe_ride_traffic_jam("story")
		if token != _run_token:
			return "next"
	if kind == "exam":
		await _run_exam(step, token)
		if token != _run_token:
			return "next"
	elif kind == "stealth":
		await _run_stealth(step, token)
		if token != _run_token:
			return "next"
	elif kind == "battle":
		await _run_battle_step(step, token)
		if token != _run_token:
			return "next"
	else:
		await _run_triggers(step, token)
		if token != _run_token:
			return "next"
	# v1.6：凌晨潜入摸到镜子后进入镜界 200 层地牢（真正刷怪/清房/找下一层出口），打完再结束当天
	if bool(step.get("dungeon_after", false)) and main != null and main.has_method("_run_story_dungeon"):
		await main._run_story_dungeon(int(step.get("dungeon_floor", -1)))
		if token != _run_token:
			return "next"
	await _play_scene_list(step.get("scenes_after", []), token)
	if token != _run_token:
		return "next"
	if step.has("effect"):
		var eff: Variant = step.get("effect")
		if eff is Dictionary:
			GameState.apply_effect(eff)
	_set_prompt("")
	if step.has("ending"):
		var emode := str(step.get("ending", "auto_true"))
		_log("ending %s" % emode)
		main._show_story_ending(emode)
		return "ending"
	if bool(step.get("finish_day", false)):
		return "finish_day"
	if step.has("next") and str(step.get("next", "")) != "":
		return "jump:" + str(step.get("next", ""))
	return "next"


func _text(key_or_text: String, args: Dictionary = {}) -> String:
	if key_or_text == "":
		return ""
	if key_or_text == "TIME":
		return TimeSystem.time_text()
	if Loc.has_key(key_or_text):
		return Loc.t(key_or_text, args)
	if Loc.locale != "zh_CN" and _flow_en.has(key_or_text):
		return str(_flow_en[key_or_text])
	return key_or_text


func _set_objective(step: Dictionary) -> void:
	if not step.has("objective"):
		return
	var key := str(step.get("objective", ""))
	if key == "":
		GameState.set_objective("")
		return
	var args: Dictionary = (step.get("objective_args", {}) as Dictionary).duplicate()
	if Loc.locale != "zh_CN":
		for k in args.keys():
			var av := str(args[k])
			if _flow_en.has(av):
				args[k] = str(_flow_en[av])
	if Loc.has_key(key):
		GameState.set_objective_key(key, args)
	else:
		GameState.set_objective(_text(key, args))


func _set_prompt(text: String) -> void:
	if text == _prompt_shown:
		return
	_prompt_shown = text
	if main != null and main.hud != null:
		main.hud.set_prompt(text)


# ---------------------------------------------------------------- 地图加载与配置

func _enter_map(step: Dictionary, token: int) -> bool:
	if main == null:
		return false
	var map_key := str(step.get("map", "home"))
	_cur_map_key = map_key
	await main.hud.fade_to(1.0, 0.3)
	if token != _run_token:
		return false
	main._clear_world()
	_clear_triggers()
	main.current_stage = STORY_STAGE
	var props: Dictionary = step.get("map_props", {})
	var st: StageBase = main._load_map(map_key)
	if st == null:
		push_warning("StoryDirector: missing map " + map_key)
		return false
	# 读取前设置舞台属性
	if props.has("mode"):
		st.set("mode", str(props["mode"]))
	if props.has("phase"):
		st.set("phase", str(props["phase"]))
	if props.has("show_dad_night"):
		st.set("show_dad_night", bool(props["show_dad_night"]))
	main.stage_obj = st
	main.add_child(st)
	# 清掉地图自动生成的非剧情 NPC
	if bool(step.get("clear_npcs", true)):
		_clear_stage_npcs(st, bool(step.get("clear_decor", false)))
	# 出生点
	var spawn_name: Variant = step.get("spawn", "default")
	var sp := Vector3.ZERO
	if spawn_name is Array and (spawn_name as Array).size() >= 2:
		sp = Vector3(float(spawn_name[0]), 0.0, float(spawn_name[1]))
	else:
		sp = _anchor_pos(st, map_key, str(spawn_name))
	# 就座步骤（player_sitting）的出生点就是课桌前的椅子，不能按可行走空地规则挪走
	if not bool(step.get("player_sitting", false)):
		sp = _safe_spawn(st, sp)
	main._setup_player(st, sp, st.player_model)
	if main.player != null and main.player.model != null:
		main.player.model.rotation_degrees = Vector3(0.0, float(step.get("yaw", 180.0)), 0.0)
	# 上课就座：主角坐在自己的座位上（坐姿 + 锁定移动，不能站起来乱走）
	if bool(step.get("player_sitting", false)) and main.player != null and main.player.rig != null:
		main.player.rig.sitting = true
		main.player.rig.moving = false
	# 车内过场等：隐藏主角模型（人在车里，由场景里的车代表）
	if bool(step.get("hide_player", false)) and main.player != null and main.player.model != null:
		main.player.model.visible = false
	if main.cam != null:
		main.cam.snap()
	# 镜子层名
	var floor_label := str(props.get("floor_label", step.get("floor_label", "")))
	if floor_label != "":
		var lb := st.get_node_or_null("FloorLabel") as Label3D
		if lb != null:
			lb.text = _text(floor_label)
	# 时间 / 镜界标记
	var date_str := str(_cur_day.get("date", TimeSystem.date_str()))
	if not TimeSystem.active or TimeSystem.date_str() != date_str:
		TimeSystem.begin(date_str, str(step.get("slot", "morning")))
	elif step.has("slot"):
		TimeSystem.set_slot(str(step.get("slot", "morning")))
	GameState.in_mirror_world = bool(step.get("mirror_world", MIRROR_MAPS.has(map_key)))
	if map_key == "mirror_hall":
		GameState.refill_ammo()   # v2.8：剧情进入镜中大厅也自动补满武器弹药（与 main 的大厅入口一致）
	# 屏幕色调
	_apply_tint(step, props)
	# 背景音乐
	var bgm_name := str(step.get("bgm", st.bgm))
	if bgm_name != "":
		AudioManager.play_bgm(bgm_name, true, float(step.get("bgm_volume", -12.0)))
	main._show_gameplay_ui()
	if _step_locked:
		main._lock_player()
		if main.joystick != null:
			main.joystick.enabled = false
	else:
		main.busy = false
		if main.player != null:
			main.player.locked = false
		if main.joystick != null:
			main.joystick.enabled = true
	main.hud.set_prompt("")
	await main.hud.fade_to(0.0, 0.42)
	if token != _run_token:
		return false
	if step.has("title"):
		var tarr: Variant = step.get("title")
		if tarr is Array and (tarr as Array).size() >= 2:
			await main.hud.title_card(_text(str(tarr[0])), _text(str(tarr[1])), float(step.get("title_time", 1.25)))
			if token != _run_token:
				return false
	return true


func _clear_stage_npcs(st: StageBase, clear_decor: bool = false) -> void:
	for npc in st.npcs:
		var n: Variant = npc.get("node")
		if n != null and is_instance_valid(n):
			n.queue_free()
	st.npcs.clear()
	for w in st.wanderers:
		if w != null and is_instance_valid(w):
			w.queue_free()
	st.wanderers.clear()
	if clear_decor:
		for d in st.decor_npcs:
			if d != null and is_instance_valid(d):
				d.queue_free()
		st.decor_npcs.clear()


func _apply_tint(step: Dictionary, props: Dictionary) -> void:
	if main == null or main._night_tint == null:
		return
	var mode := str(props.get("mode", ""))
	if props.has("tint"):
		var arr: Array = props.get("tint", [0.03, 0.05, 0.14, 0.45])
		var c := Color(0.03, 0.05, 0.14, 0.45)
		if arr.size() >= 3:
			c = Color(float(arr[0]), float(arr[1]), float(arr[2]), float(arr[3]) if arr.size() >= 4 else 0.4)
		main._night_tint.color = c
		main._night_tint.visible = true
	elif mode == "night" or mode == "late_night":
		main._night_tint.color = Color(0.03, 0.05, 0.14, 0.5)
		main._night_tint.visible = true
	else:
		main._night_tint.visible = false


func _anchor_pos(st: StageBase, map_key: String, anchor: String) -> Vector3:
	if st != null and st.has_method("anchor_pos"):
		var p_v: Variant = st.call("anchor_pos", anchor)
		if p_v is Vector3:
			return p_v
	var tbl: Dictionary = ANCHORS.get(map_key, NEW_MAP_FALLBACK.get(map_key, {}))
	if tbl.has(anchor):
		var a: Array = tbl[anchor]
		return Vector3(float(a[0]), 0.0, float(a[1]))
	if tbl.has("default"):
		var d: Array = tbl["default"]
		return Vector3(float(d[0]), 0.0, float(d[1]))
	if st != null:
		return st.spawn_point
	return Vector3.ZERO


func _model_of(id: String) -> String:
	var path := GameState.char_model_path(id)
	return str(path).get_file().get_basename()


## 出生点安全检查：若落在障碍物/边界外，就近找一块空地（防止出生在床/桌椅里被卡住）
func _safe_spawn(st: StageBase, sp: Vector3) -> Vector3:
	if st == null:
		return sp
	var p := Vector2(sp.x, sp.z)
	var wb := st.walk_bounds
	p.x = clampf(p.x, wb.position.x + 0.36, wb.position.x + wb.size.x - 0.36)
	p.y = clampf(p.y, wb.position.y + 0.36, wb.position.y + wb.size.y - 0.36)
	if not _spawn_blocked_at(st, p):
		return Vector3(p.x, 0.0, p.y)
	for ring in range(1, 16):
		var r := float(ring) * 0.3
		for i in 20:
			var a := TAU * float(i) / 20.0
			var q := p + Vector2(cos(a), sin(a)) * r
			if not _spawn_blocked_at(st, q):
				push_warning("StoryDirector: spawn %s blocked, moved to %s" % [str(sp), str(q)])
				return Vector3(q.x, 0.0, q.y)
	push_warning("StoryDirector: spawn %s blocked, fallback to stage spawn_point" % str(sp))
	return st.spawn_point


func _spawn_blocked_at(st: StageBase, p: Vector2) -> bool:
	# 与 PlayerController._blocked 一致（body_radius=0.28），另加 0.06 余量，避免贴边卡住
	var r := 0.34
	var wb := st.walk_bounds
	if p.x < wb.position.x + r or p.x > wb.position.x + wb.size.x - r or p.y < wb.position.y + r or p.y > wb.position.y + wb.size.y - r:
		return true
	for o in st.obstacles:
		if (o as Rect2).grow(r).has_point(p):
			return true
	return false


## 出生点审计用：返回全部关键日的全部步骤 [{date, step}]
func spawn_audit() -> Array:
	_load_flows()
	var out: Array = []
	for date in _days.keys():
		for step in _days[date].get("steps", []):
			if step is Dictionary:
				out.append({"date": str(date), "step": step})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["date"] == b["date"]:
			return str(a["step"].get("id", "")) < str(b["step"].get("id", ""))
		return a["date"] < b["date"])
	return out


# ---------------------------------------------------------------- 对白播放

func _play_scene_list(list_v: Variant, token: int) -> void:
	if not (list_v is Array):
		return
	for sid_v in list_v:
		if token != _run_token:
			return
		await _play_scene(str(sid_v))


func _play_scene(sid: String) -> void:
	if sid == "":
		return
	if DialogueDB.scene(sid).is_empty():
		push_warning("StoryDirector: missing dialogue scene " + sid)
		return
	main._lock_player()
	main.hud.set_prompt("")
	await main._play_dialogue(sid)
	if _step_locked:
		main._lock_player()
		if main.joystick != null:
			main.joystick.enabled = false
	else:
		main._unlock_player()
		if main.player != null:
			main.player.locked = false
		if main.joystick != null:
			main.joystick.enabled = true
	await get_tree().process_frame


# ---------------------------------------------------------------- 触发点（走图）

func _run_triggers(step: Dictionary, token: int) -> void:
	_triggers.clear()
	var arr: Variant = step.get("triggers", [])
	if arr is Array:
		for t_v in arr:
			if not (t_v is Dictionary):
				continue
			var tr: Dictionary = (t_v as Dictionary).duplicate(true)
			if tr.has("cond") and not StoryCond.check(tr.get("cond")):
				continue
			tr["done"] = false
			tr["firing"] = false
			tr["required"] = bool(tr.get("required", true))
			tr["auto"] = bool(tr.get("auto", false))
			tr["hide_after"] = bool(tr.get("hide_after", true))
			var is_npc := str(tr.get("type", "spot")) == "npc" or tr.has("npc")
			if not tr.has("radius"):
				tr["radius"] = 1.45 if is_npc else 1.2
			tr["_is_npc"] = is_npc
			_spawn_trigger(tr)
			_triggers.append(tr)
	if _triggers.is_empty():
		return
	var auto_delay := 0.0
	while token == _run_token:
		var fired_any := false
		var near_label := ""
		var req_left := 0
		for tr in _triggers:
			if tr.done:
				continue
			if tr.required:
				req_left += 1
			if tr.firing:
				continue
			var fire := false
			if auto or tr.auto:
				if auto and not tr.auto:
					fire = true
				elif auto_delay >= 0.12:
					fire = true
			else:
				var pos: Vector3 = tr["_pos"]
				var pl: Vector3 = main.player.position if main.player != null else Vector3.ZERO
				var d := Vector2(pl.x - pos.x, pl.z - pos.z).length()
				if d <= float(tr.radius):
					fire = true
				elif d <= float(tr.radius) + 1.7 and near_label == "":
					near_label = _trigger_label(tr)
			if fire:
				tr.firing = true
				fired_any = true
				await _fire_trigger(tr, token)
				break
		if token != _run_token:
			return
		if req_left == 0 and not fired_any:
			break
		if not fired_any:
			_set_prompt(near_label)
			auto_delay += get_process_delta_time()
			await get_tree().process_frame
		else:
			auto_delay = 0.0
			_set_prompt("")
			await get_tree().process_frame
	_set_prompt("")
	for tr in _triggers:
		_remove_trigger(tr)
	_triggers.clear()


func _trigger_label(tr: Dictionary) -> String:
	if tr.has("prompt") and str(tr.get("prompt", "")) != "":
		return _text(str(tr.get("prompt", "")))
	if tr.get("_is_npc", false):
		var nd: Dictionary = tr.get("npc", {})
		var nid := str(nd.get("id", tr.get("id", "")))
		if Loc.has_key("char." + nid + ".name"):
			return Loc.t("char." + nid + ".name")
		return Loc.char_name(nid)
	return Loc.t("ui.story.hotspot")


func _spawn_trigger(tr: Dictionary) -> void:
	var st: StageBase = main.stage_obj
	if st == null:
		return
	var pos := Vector3.ZERO
	if tr.has("anchor"):
		pos = _anchor_pos(st, _cur_map_key, str(tr.get("anchor", "center")))
	elif tr.has("pos") and tr.get("pos") is Array and (tr.get("pos") as Array).size() >= 2:
		var pa: Array = tr["pos"]
		pos = Vector3(float(pa[0]), 0.0, float(pa[1]))
	else:
		pos = _anchor_pos(st, _cur_map_key, "center")
	tr["_pos"] = pos
	# NPC
	if tr.get("_is_npc", false):
		var nd: Dictionary = tr.get("npc", {})
		var nid := str(nd.get("id", tr.get("id", "npc")))
		var model := str(nd.get("model", _model_of(nid)))
		var yaw := float(nd.get("yaw", 180.0))
		var dname := Loc.char_name(nid)
		var entry: Dictionary = st.add_npc(nid, dname, model, pos, yaw, 2.1, Loc.t("ui.hud.talk"))
		if bool(nd.get("sitting", false)):
			var rig: Variant = entry.get("rig")
			if rig != null:
				rig.sitting = true
		tr["_npc"] = entry
	# 发光圈 + 悬浮标签
	var root := Node3D.new()
	root.name = "StoryTrigger_" + str(tr.get("id", "t"))
	root.position = pos
	st.add_child(root)
	var ring := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.58
	cm.bottom_radius = 0.58
	cm.height = 0.035
	ring.mesh = cm
	var mat := StandardMaterial3D.new()
	var col := Color(1.0, 0.82, 0.38, 0.55) if tr.get("_is_npc", false) else Color(0.45, 0.82, 1.0, 0.6)
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = Color(col.r, col.g, col.b)
	mat.emission_energy_multiplier = 1.4
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring.material_override = mat
	ring.position = Vector3(0.0, 0.045, 0.0)
	root.add_child(ring)
	var lb := Label3D.new()
	lb.text = _trigger_label(tr)
	lb.font = Loc.font()
	lb.font_size = 44
	lb.pixel_size = 0.0105
	lb.modulate = Color(1.0, 0.92, 0.65) if tr.get("_is_npc", false) else Color(0.75, 0.92, 1.0)
	lb.outline_size = 14
	lb.outline_modulate = Color(0, 0, 0, 0.92)
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.position = Vector3(0.0, 2.35, 0.0)
	root.add_child(lb)
	tr["_root"] = root
	tr["_ring"] = ring


func _fire_trigger(tr: Dictionary, token: int) -> void:
	_log("fire trigger %s" % str(tr.get("id", "")))
	var sid := _pick_trigger_scene(tr)
	if sid != "":
		await _play_scene(sid)
		if token != _run_token:
			return
	await _play_scene_list(tr.get("scenes_after", []), token)
	if token != _run_token:
		return
	if tr.has("effect"):
		var eff: Variant = tr.get("effect")
		if eff is Dictionary:
			GameState.apply_effect(eff)
	tr.done = true
	tr.firing = false
	_remove_trigger(tr, not tr.hide_after)


func _pick_trigger_scene(tr: Dictionary) -> String:
	var vars: Variant = tr.get("scene_variants", [])
	if vars is Array:
		for v in vars:
			if v is Dictionary and StoryCond.check((v as Dictionary).get("cond")):
				return str((v as Dictionary).get("scene", ""))
	return str(tr.get("scene", ""))


func _remove_trigger(tr: Dictionary, keep_npc: bool = false) -> void:
	if tr.has("_root"):
		var r: Variant = tr.get("_root")
		if r != null and is_instance_valid(r):
			r.queue_free()
		tr.erase("_root")
	if not keep_npc and tr.has("_npc"):
		var entry: Dictionary = tr.get("_npc", {})
		var n: Variant = entry.get("node")
		if n != null and is_instance_valid(n):
			n.queue_free()
		if main != null and main.stage_obj != null:
			var arr: Array = main.stage_obj.npcs
			var idx := arr.find(entry)
			if idx >= 0:
				arr.remove_at(idx)
		tr.erase("_npc")
	if keep_npc:
		# 保留 NPC 但隐藏光圈/标签
		tr.erase("_ring")


func _clear_triggers() -> void:
	for tr in _triggers:
		if tr is Dictionary:
			_remove_trigger(tr, false)
	_triggers.clear()


# ---------------------------------------------------------------- Boss 战 / 镜界战斗

func _ensure_combat(st: StageBase) -> ActionCombat:
	if st == null:
		return null
	var c: Variant = st.get("combat")
	if c is ActionCombat:
		return c as ActionCombat
	var node := st.get_node_or_null("StoryCombat")
	if node is ActionCombat:
		return node as ActionCombat
	var nc := ActionCombat.new()
	nc.name = "StoryCombat"
	st.add_child(nc)
	return nc


func _run_battle_step(step: Dictionary, token: int) -> void:
	var st: StageBase = main.stage_obj
	var combat := _ensure_combat(st)
	if combat == null:
		return
	var b: Dictionary = step.get("battle", {})
	var teammates: Array = b.get("teammates", [])
	var boss := str(b.get("boss", ""))
	var boss_anchor := str(b.get("boss_anchor", "north" if _cur_map_key == "mirror_floor1" else "center"))
	var enemies: Array = b.get("enemies", [])
	var won := [false]
	var lost := [false]
	var cb_win := func() -> void:
		won[0] = true
	var cb_die := func() -> void:
		lost[0] = true
	if not combat.battle_cleared.is_connected(cb_win):
		combat.battle_cleared.connect(cb_win)
	if not combat.player_died.is_connected(cb_die):
		combat.player_died.connect(cb_die)
	var first_try := true
	while token == _run_token:
		won[0] = false
		lost[0] = false
		combat.setup(main.player, main.action_hud, main.joystick, main.cam, st.walk_bounds)
		combat.auto = auto or bool(main._auto_combat)
		combat.start_battle(teammates)
		for e_v in enemies:
			if not (e_v is Dictionary):
				continue
			var e: Dictionary = e_v
			var epos := _anchor_pos(st, _cur_map_key, str(e.get("anchor", "north")))
			if e.has("anchor") and str(e.get("anchor", "")) == "":
				epos = st.spawn_point
			epos += Vector3(float(e.get("dx", 0.0)), 0.0, float(e.get("dz", 0.0)))
			combat.spawn_enemy_at(epos)
		if boss != "":
			var bpos := _anchor_pos(st, _cur_map_key, boss_anchor)
			if combat.has_method("spawn_boss"):
				combat.spawn_boss(boss, bpos)
			else:
				combat.spawn_enemy_at(bpos)
		_log("battle start boss=%s enemies=%d auto=%s" % [boss, enemies.size(), str(combat.auto)])
		if first_try and b.has("intro_toast") and str(b.get("intro_toast", "")) != "":
			main.action_hud.toast(_text(str(b.get("intro_toast", ""))), Color(1.0, 0.85, 0.55))
		first_try = false
		var wait_t := 0.0
		while token == _run_token and not won[0] and not lost[0]:
			wait_t += get_process_delta_time()
			if wait_t > 240.0:
				# 超时保护（避免自动测试卡死）
				lost[0] = true
				break
			await get_tree().process_frame
		if token != _run_token:
			break
		if won[0]:
			break
		if lost[0]:
			combat.stop()
			main._lock_player()
			await main.hud.black_text(Loc.t("black.defeated1"), 0.8)
			await main.hud.black_text(Loc.t("black.defeated2"), 0.5)
			GameState.stats["hp"] = GameState.stat("max_hp")
			GameState.stats_changed.emit()
			main._unlock_player()
			if token != _run_token:
				break
			main._show_gameplay_ui()
			main.busy = false
			if main.player != null:
				main.player.locked = false
			if main.joystick != null:
				main.joystick.enabled = true
			continue
	if won[0]:
		# 等击杀特效/缩放 tween 收尾，再清理敌人（避免 tween 回调捕获已释放节点）
		await get_tree().create_timer(0.5).timeout
	if combat.battle_cleared.is_connected(cb_win):
		combat.battle_cleared.disconnect(cb_win)
	if combat.player_died.is_connected(cb_die):
		combat.player_died.disconnect(cb_die)
	if token != _run_token:
		return
	combat.stop()
	main.action_hud.set_active(false)
	if token != _run_token:
		return
	GameState.stats["hp"] = GameState.stat("max_hp")
	GameState.stats_changed.emit()
	main._show_gameplay_ui()
	main.busy = false
	if main.player != null:
		main.player.locked = false
	if main.joystick != null:
		main.joystick.enabled = true
	await _play_scene_list(b.get("post_scenes", []), token)


# ---------------------------------------------------------------- 期中考试（4/19）

func _run_exam(step: Dictionary, token: int) -> void:
	main._lock_player()
	var panel: ExamPanel = main.get("exam_panel") as ExamPanel
	var paper: Variant = null
	if FileAccess.file_exists(EXAM_PATH):
		paper = JSON.parse_string(FileAccess.get_file_as_string(EXAM_PATH))
	if panel == null or paper == null or not (paper is Dictionary):
		push_warning("StoryDirector: exam panel or paper missing")
		main._unlock_player()
		return
	var res_holder := [{}]
	var cb := func(res: Dictionary) -> void:
		res_holder[0] = res
	if not panel.finished.is_connected(cb):
		panel.finished.connect(cb)
	panel.auto = auto
	panel.open_paper(paper)
	while token == _run_token and panel.is_open():
		await get_tree().process_frame
	if panel.finished.is_connected(cb):
		panel.finished.disconnect(cb)
	if token != _run_token:
		return
	var res: Dictionary = res_holder[0]
	if not res.is_empty():
		_apply_exam_rewards(res)
	main._unlock_player()
	main._show_gameplay_ui()


func _apply_exam_rewards(res: Dictionary) -> void:
	var avg := float(res.get("avg", 0.0))
	var iq := 0
	var dad := 0
	var mom := 0
	if avg >= 90.0:
		iq = 8
		dad = 6
		mom = 6
	elif avg >= 80.0:
		iq = 5
		dad = 5
		mom = 5
	elif avg >= 70.0:
		iq = 3
		dad = 3
		mom = 3
	elif avg >= 60.0:
		iq = 1
		dad = 2
		mom = 2
	GameState.set_flag("c2_midterm_exam_done", true)
	GameState.set_meta("midterm_avg", avg)
	GameState.apply_effect({
		"stat": {"iq": iq},
		"parent_aff": {"lin_yue": dad, "su_qing": mom},
	})


# ---------------------------------------------------------------- 凌晨潜入（3/2 凌晨）

func _run_stealth(step: Dictionary, token: int) -> void:
	var cfg: Dictionary = step.get("stealth", {})
	var st: StageBase = main.stage_obj
	var mirror_pos := _anchor_pos(st, _cur_map_key, "mirror")
	if main.stealth == null:
		return
	if main._night_tint != null:
		main._night_tint.color = Color(0.03, 0.05, 0.14, 0.5)
		main._night_tint.visible = true
	main._stealth_active = true
	GameState.set_objective_key("stealth.objective")
	# 作者规则：3/1 凌晨（第一次进镜界）是新手教程，警觉满格也不会被发现；
	# 3/2 凌晨起教程结束，警觉条满格会真的被父母发现。flow 里的 tutorial 只对 3/2 之前生效。
	var day_date := str(_cur_day.get("date", TimeSystem.date_str()))
	var is_tut := bool(cfg.get("tutorial", false)) and day_date < "2009-03-02"
	main.stealth.start(main.player, main.stealth_hud, is_tut)
	main._show_gameplay_ui()
	main.busy = false
	if main.player != null:
		main.player.locked = false
	if main.joystick != null:
		main.joystick.enabled = true
	var t_wait := 0.0
	while token == _run_token:
		if auto:
			t_wait += get_process_delta_time()
			if t_wait > 0.4:
				if main.player != null:
					main.player.position = mirror_pos
				break
		if main.player != null:
			var d := Vector2(main.player.position.x - mirror_pos.x, main.player.position.z - mirror_pos.z).length()
			if d < 0.85:
				break
		await get_tree().process_frame
	main.stealth.stop()
	main._stealth_active = false
	if main.stealth_hud != null:
		main.stealth_hud.close()
	if token != _run_token:
		return
	GameState.set_objective("")
	_set_prompt("")
	await _play_scene_list(cfg.get("success_scenes", []), token)
