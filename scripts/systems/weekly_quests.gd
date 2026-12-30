class_name WeeklyQuests
extends RefCounted
## 周任务/委托板系统（v2.4）。数据：data/quests/weekly.json。
## 由 SYS 子代理实现；主代理负责 main.gd/action_combat 的 notify 调用点与大厅布告板。
## ⚠️ 进度必须存 GameState.flags（随存档持久；key 建议 "wq_<weekid>_<type>" 存 int），
##    不要用 apply_effect 的 counter（meta 实现，不入存档、重启即丢）。
## 周 = 周一至周日；roll_for_week 用 (year, week_index) 对 pool 确定性抽取，同周稳定。
##
## 约定（v2.4 SYS）：
##  - 周号 week_no：2009-03-02（第一个周一）所在周为第 1 周；2009-03-01（周日）为第 0 周。
##  - 进度 flag：wq_<week>_<quest_id> = int；领取标记：wq_<week>_claimed = true；
##    talk 去重：wq_<week>_talk_<char_id> = true。
##  - notify(kind, arg)：只有「当前周任务的 type == kind」时才计数；
##      hunt 需 arg == 任务 kind（任务未指定 kind 时任意 arg 均可）；
##      talk 需 arg（角色 id）且同周同一角色只计一次；parry/chest/evening/sleep 每次调用 +1
##      （由调用方保证每天/每场只调一次）。
##  - roll_for_week 返回值是 pool 条目的副本（含 id/type/kind/count/reward/title/desc），抽不到返回 {}。

const DATA_PATH := "res://data/quests/weekly.json"
const WEEK_MONDAY := "2009-03-02"


# ---------------------------------------------------------------- 内部工具

## 与 DailyVariation 同款 FNV-1a 哈希（确定性，跨平台一致）
static func _h(s: String) -> int:
	var v := 2166136261
	for i in s.length():
		v = (v ^ s.unicode_at(i)) & 0x7fffffff
		v = (v * 16777619) & 0x7fffffff
	return v


static func _pool() -> Array:
	if not FileAccess.file_exists(DATA_PATH):
		return []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if not (parsed is Dictionary):
		return []
	var arr_v: Variant = (parsed as Dictionary).get("pool", [])
	if not (arr_v is Array):
		return []
	var out: Array = []
	for item_v in (arr_v as Array):
		if item_v is Dictionary and str((item_v as Dictionary).get("id", "")) != "":
			out.append(item_v)
	return out


static func _progress_key(week: int, quest_id: String) -> String:
	return "wq_%d_%s" % [week, quest_id]


static func _claimed_key(week: int) -> String:
	return "wq_%d_claimed" % week


static func _loc_text(v: Variant, fallback: String = "") -> String:
	if v is String:
		var s := str(v)
		return s if s != "" else fallback
	if v is Dictionary:
		var d: Dictionary = v
		var loc := str(Loc.locale)
		if d.has(loc) and str(d[loc]) != "":
			return str(d[loc])
		for k in ["zh", "zh_CN", "en"]:
			if d.has(k) and str(d[k]) != "":
				return str(d[k])
	return fallback


# ---------------------------------------------------------------- 公共 API（签名不可改）

## 某日期所在周的周号（周一为一周之始；2009-03-02 = 第 1 周）
static func week_no(date_str: String) -> int:
	var ds := date_str
	if ds == "":
		ds = TimeSystem.date_str()
	var diff := TimeSystem.days_between(WEEK_MONDAY, ds)
	return int(floor(float(diff) / 7.0)) + 1


## 本周任务：由 (年份, 周号) 哈希确定性抽取 pool 中 1 条（同周任何一天结果相同）；无数据返回 {}
static func roll_for_week(date_str: String) -> Dictionary:
	var pool := _pool()
	if pool.is_empty():
		return {}
	var ds := date_str
	if ds == "":
		ds = TimeSystem.date_str()
	var wn := week_no(ds)
	var year_s := ds.substr(0, 4) if ds.length() >= 4 else ""
	var idx := _h("%s|wq|%d" % [year_s, wn]) % pool.size()
	var q_v: Variant = pool[idx]
	if q_v is Dictionary:
		return (q_v as Dictionary).duplicate(true)
	return {}


## 当前周任务进度：{done: int, need: int, quest: Dictionary, claimed: bool, week: int}
static func progress() -> Dictionary:
	var ds := TimeSystem.date_str()
	var wn := week_no(ds)
	var q := roll_for_week(ds)
	if q.is_empty():
		return {"done": 0, "need": 0, "quest": {}, "claimed": false, "week": wn}
	var qid := str(q.get("id", ""))
	var need := maxi(0, int(q.get("count", 1)))
	var done := clampi(int(GameState.get_flag(_progress_key(wn, qid), 0)), 0, need)
	var claimed := bool(GameState.get_flag(_claimed_key(wn), false))
	return {"done": done, "need": need, "quest": q, "claimed": claimed, "week": wn}


## 上报一次事件：kind = "hunt"/"parry"/"chest"/"evening"/"sleep"/"talk"
## 只有当前周任务类型匹配才累加；hunt 的 arg = 怪物 kind；talk 的 arg = 角色 id（周内去重）
static func notify(kind: String, arg: String = "") -> void:
	if kind == "":
		return
	var ds := TimeSystem.date_str()
	var wn := week_no(ds)
	var q := roll_for_week(ds)
	if q.is_empty():
		return
	if str(q.get("type", "")) != kind:
		return
	if bool(GameState.get_flag(_claimed_key(wn), false)):
		return
	var qid := str(q.get("id", ""))
	if qid == "":
		return
	var need := maxi(1, int(q.get("count", 1)))
	var pkey := _progress_key(wn, qid)
	var done := int(GameState.get_flag(pkey, 0))
	if done >= need:
		return
	match kind:
		"hunt":
			var want := str(q.get("kind", ""))
			var got := arg.strip_edges()
			if want != "" and got != want:
				return
		"talk":
			var tid := arg.strip_edges()
			if tid == "":
				return
			var seen_key := "wq_%d_talk_%s" % [wn, tid]
			if bool(GameState.get_flag(seen_key, false)):
				return
			GameState.set_flag(seen_key, true)
		_:
			pass
	GameState.set_flag(pkey, mini(done + 1, need))


## 当前周任务是否可领取：进度达标且本周未领
static func can_claim() -> bool:
	var p := progress()
	if not (p.get("quest", {}) is Dictionary) or (p.get("quest", {}) as Dictionary).is_empty():
		return false
	if bool(p.get("claimed", false)):
		return false
	var need := int(p.get("need", 0))
	return need > 0 and int(p.get("done", 0)) >= need


## 领取本周奖励：返回 {ok: bool, reward: Dictionary}
static func claim() -> Dictionary:
	if not can_claim():
		return {"ok": false, "reward": {}}
	var ds := TimeSystem.date_str()
	var wn := week_no(ds)
	var q := roll_for_week(ds)
	if q.is_empty():
		return {"ok": false, "reward": {}}
	var reward: Dictionary = {}
	if q.get("reward") is Dictionary:
		reward = (q.get("reward") as Dictionary).duplicate(true)
	var eff := _reward_to_effect(reward)
	if not eff.is_empty():
		GameState.apply_effect(eff)
	GameState.set_flag(_claimed_key(wn), true)
	return {"ok": true, "reward": reward}


# ---------------------------------------------------------------- 面板/展示辅助（SYS 新增，不改桩签名）

## 任务标题（优先 i18n key quest.<id>.title；缺失回退 data/quests/weekly.json 的 title/desc 字段）
static func quest_title(q: Dictionary) -> String:
	if q.is_empty():
		return ""
	var qid := str(q.get("id", ""))
	if qid != "":
		var key := "quest.%s.title" % qid
		if Loc.has_key(key):
			return Loc.t(key)
	return _loc_text(q.get("title", q.get("desc", {})), qid)


## 任务描述（优先 i18n key quest.<id>.desc；缺失回退 weekly.json 的 desc 字段）
static func quest_desc(q: Dictionary) -> String:
	if q.is_empty():
		return ""
	var qid := str(q.get("id", ""))
	if qid != "":
		var key := "quest.%s.desc" % qid
		if Loc.has_key(key):
			return Loc.t(key)
	return _loc_text(q.get("desc", {}), "")


## 奖励文本（coins/currency → quest.reward.coins_fmt；items → quest.reward.item_fmt 用 item.<id>.name）
static func reward_text(reward: Dictionary) -> String:
	if reward.is_empty():
		return Loc.t("ui.common.none")
	var parts: Array = []
	for k_v in reward.keys():
		var k := str(k_v)
		var v: Variant = reward[k_v]
		match k:
			"coins", "currency":
				parts.append(Loc.tf("quest.reward.coins_fmt", {"n": int(v)}))
			"items":
				if v is Dictionary:
					for iid_v in (v as Dictionary).keys():
						var iid := str(iid_v)
						var n := int((v as Dictionary)[iid_v])
						var ikey := "item.%s.name" % iid
						var nm := Loc.t(ikey) if Loc.has_key(ikey) else iid
						parts.append(Loc.tf("quest.reward.item_fmt", {"name": nm, "n": n}))
			_:
				pass
	if parts.is_empty():
		return Loc.t("ui.common.none")
	return Loc.t("ui.common.list_sep").join(parts)


## 把 weekly.json 的 reward（coins/items…）转成 GameState.apply_effect 能识别的效果（coins → currency）
static func _reward_to_effect(reward: Dictionary) -> Dictionary:
	var eff: Dictionary = {}
	if reward.is_empty():
		return eff
	for k_v in reward.keys():
		var k := str(k_v)
		var v: Variant = reward[k_v]
		match k:
			"coins", "currency":
				eff["currency"] = int(eff.get("currency", 0)) + int(v)
			"items":
				if v is Dictionary:
					var items: Dictionary = {}
					if eff.get("items") is Dictionary:
						items = (eff.get("items") as Dictionary).duplicate()
					for iid_v in (v as Dictionary).keys():
						var iid := str(iid_v)
						items[iid] = int(items.get(iid, 0)) + int((v as Dictionary)[iid_v])
					eff["items"] = items
			"xp", "stat", "affection", "parent_aff", "parent_aff_short", "flags", "flag", "mirror_floor", "sleep_grade", "weapon", "weapons":
				eff[k] = v
			_:
				pass
	return eff
