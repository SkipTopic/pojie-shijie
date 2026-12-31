class_name DateEvents
extends RefCounted
## 固定日期日常注入事件（v2.4）。数据：data/daily/date_events.json + data/daily/friend_events.json。
## 由 SYS 子代理实现；主代理在各日常 phase 入口调用 pending()，在 _talk_to 晚自习分支调用 friend_scene()。
## pending() 内部职责：按 date+phase 过滤；cond 用 StoryCond.check 求值；
##   once 用 GameState flag "ev_<id>" 去重（播过的由主代理在播放后置 flag，或本函数置——二选一，报告里写明）；
##   返回数组元素至少含 {id, scene, effect, family_night}。
## friend_scene() 内部职责：按角色链顺序找第一个满足 min_aff/from/to/once_flag 的节点，
##   返回 {} 或 {scene, effect, once_flag}（once_flag 由主代理播放后置位）。
##
## 实现约定（v2.4 SYS）：
##  - pending() 只读、不置位：播放后由主代理调用 mark_played(id)（内部置 flag "ev_<id>" = true）；
##  - event 的 once 缺省视为 true（固定日期事件默认只播一次）；effect 缺省为 {}；
##  - friend_events 链按数组顺序解锁：前一节点 once_flag 已置才判下一节；
##    返回字典额外带 id / place（place 供主代理判断 evening_study / campus / night_home 场景）；
##    SYS 新增 friend_scene_for_place(char_id, date_str, aff, place)：只接受该 place 的节点（不匹配返回 {}）；
##  - 数据文件缺失 / JSON 损坏 / 字段缺失一律安静降级（返回空），不报错、不崩溃。

const EVENTS_PATH := "res://data/daily/date_events.json"
const FRIEND_PATH := "res://data/daily/friend_events.json"


static func _read_dict(path: String) -> Dictionary:
	if path == "" or not FileAccess.file_exists(path):
		return {}
	var txt := FileAccess.get_file_as_string(path)
	if txt.strip_edges() == "":
		return {}
	var parsed: Variant = JSON.parse_string(txt)
	if parsed is Dictionary:
		return parsed
	return {}


static func _dup_dict(v: Variant) -> Dictionary:
	if v is Dictionary:
		return (v as Dictionary).duplicate(true)
	return {}


## 事件去重 flag 名（主代理播放完调用 mark_played(id) 置位；也可用 GameState.set_flag("ev_<id>", true)）
static func once_flag(id: String) -> String:
	return "ev_" + id


## 标记某个 date_event 已播放（置 flag ev_<id>）
static func mark_played(id: String) -> void:
	if id != "":
		GameState.set_flag(once_flag(id), true)


## 某 date_event 是否已播放
static func is_played(id: String) -> bool:
	if id == "":
		return true
	return bool(GameState.get_flag(once_flag(id), false))


## 某一天某触发时机待播的日常事件（按 JSON 数组顺序）。
## date_str 为空时用 TimeSystem.date_str()；phase 为空返回 []。
## 返回 [{id, scene, effect, family_night, morning_scene, stay_scene, go_scene, sub_scenes}]；不含已满足 once 的事件。
static func pending(date_str: String, phase: String) -> Array:
	var out: Array = []
	if phase == "":
		return out
	var ds := date_str
	if ds == "":
		ds = TimeSystem.date_str()
	if ds == "":
		return out
	var data := _read_dict(EVENTS_PATH)
	var arr_v: Variant = data.get("events", [])
	if not (arr_v is Array):
		return out
	for ev_v in (arr_v as Array):
		if not (ev_v is Dictionary):
			continue
		var ev: Dictionary = ev_v
		var eid := str(ev.get("id", ""))
		var edate := str(ev.get("date", ""))
		var ephase := str(ev.get("phase", ""))
		var scene := str(ev.get("scene", ""))
		if eid == "" or scene == "" or edate == "" or ephase == "":
			continue
		if edate != ds or ephase != phase:
			continue
		if not StoryCond.check(ev.get("cond", null)):
			continue
		if bool(ev.get("once", true)) and is_played(eid):
			continue
		out.append({
			"id": eid,
			"scene": scene,
			"effect": _dup_dict(ev.get("effect", {})),
			"family_night": bool(ev.get("family_night", false)),
			"morning_scene": str(ev.get("morning_scene", "")),
			"stay_scene": str(ev.get("stay_scene", "")),
			"go_scene": str(ev.get("go_scene", "")),
			"sub_scenes": _dup_dict(ev.get("sub_scenes", {})),
		})
	return out


## 伙伴支线：按角色链数组顺序找第一个满足条件的节点。
## 条件：前面节点 once_flag 已置（链式解锁）；min_aff <= aff；min_rank（可选，v2.7）<= 当前关系等级；
## from <= date <= to（缺省不限）；once_flag 未置；cond（可选）。同时给 min_aff 与 min_rank 时两个都必须满足。
## aff < 0 时自动读取 GameState.aff_value(char_id)。
## 返回 {} 或 {scene, effect, once_flag, id, place}；once_flag 由主代理播放后置位。
static func friend_scene(char_id: String, date_str: String, aff: int) -> Dictionary:
	return _friend_scene(char_id, date_str, aff, "")


## 同上，但只接受 place 匹配（或节点未写 place）的结果；不匹配时返回 {}（链保持锁定，等对应场景再触发）。
## 例：晚自习搭话用 friend_scene_for_place(id, ds, aff, "evening_study")；校园游走 NPC 用 "campus"；凌晨短信用 "night_home"。
static func friend_scene_for_place(char_id: String, date_str: String, aff: int, place: String) -> Dictionary:
	return _friend_scene(char_id, date_str, aff, place)


static func _friend_scene(char_id: String, date_str: String, aff: int, place_filter: String) -> Dictionary:
	if char_id == "":
		return {}
	var ds := date_str
	if ds == "":
		ds = TimeSystem.date_str()
	if ds == "":
		return {}
	var data := _read_dict(FRIEND_PATH)
	var chars_v: Variant = data.get("chars", {})
	if not (chars_v is Dictionary):
		return {}
	var chain_v: Variant = (chars_v as Dictionary).get(char_id, [])
	if not (chain_v is Array):
		return {}
	var cur_aff := aff
	if cur_aff < 0:
		cur_aff = int(GameState.aff_value(char_id))
	for node_v in (chain_v as Array):
		if not (node_v is Dictionary):
			return {}
		var n: Dictionary = node_v
		var nid := str(n.get("id", ""))
		var nflag := str(n.get("once_flag", ""))
		if nflag == "" and nid != "":
			nflag = "fe_%s_done" % nid
		# 链式解锁：已完成的节点跳过；遇到第一个未完成节点即判定（不满足则整条链暂停）
		if nflag != "" and bool(GameState.get_flag(nflag, false)):
			continue
		var node_place := str(n.get("place", ""))
		if place_filter != "" and node_place != "" and node_place != place_filter:
			return {}
		var min_aff := int(n.get("min_aff", 0))
		if cur_aff < min_aff:
			return {}
		# v2.7：可选 min_rank（关系等级 1..10；与 min_aff 并存时都要满足）
		var min_rank := int(n.get("min_rank", 0))
		if min_rank > 0 and int(GameState.aff_rank_for_value(cur_aff)) < min_rank:
			return {}
		var from_d := str(n.get("from", ""))
		var to_d := str(n.get("to", ""))
		if from_d != "" and ds < from_d:
			return {}
		if to_d != "" and ds > to_d:
			return {}
		if not StoryCond.check(n.get("cond", null)):
			return {}
		var scene := str(n.get("scene", ""))
		if scene == "":
			return {}
		var out := {
			"scene": scene,
			"effect": _dup_dict(n.get("effect", {})),
			"once_flag": nflag,
			"id": nid,
		}
		if node_place != "":
			out["place"] = node_place
		return out
	return {}


## v2.7：只读查询伙伴支线进度：{done, total, next_id}
## done = 已置位（once_flag 缺省 fe_<id>_done）的节点数；total = 链节点总数；
## next_id = 第一个尚未完成节点的 id（全部完成或没有链时为空字符串）。不修改任何状态、不返回场景内容。
static func friend_events_progress(char_id: String) -> Dictionary:
	var out := {"done": 0, "total": 0, "next_id": ""}
	if char_id == "":
		return out
	var data := _read_dict(FRIEND_PATH)
	var chars_v: Variant = data.get("chars", {})
	if not (chars_v is Dictionary):
		return out
	var chain_v: Variant = (chars_v as Dictionary).get(char_id, [])
	if not (chain_v is Array):
		return out
	var total := 0
	var done := 0
	var next_id := ""
	for node_v in (chain_v as Array):
		if not (node_v is Dictionary):
			continue
		total += 1
		var n: Dictionary = node_v
		var nid := str(n.get("id", ""))
		var nflag := str(n.get("once_flag", ""))
		if nflag == "" and nid != "":
			nflag = "fe_%s_done" % nid
		var is_done := nflag != "" and bool(GameState.get_flag(nflag, false))
		if is_done:
			done += 1
		elif next_id == "":
			next_id = nid
	out["done"] = done
	out["total"] = total
	out["next_id"] = next_id
	return out
