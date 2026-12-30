class_name DailyVariation
extends RefCounted
## 非关键日「每日变化」：按日期确定的天气 + 各时段小事件 + 轮换闲聊 + 每日特殊选项
##  - 全部由日期字符串哈希决定（同一天结果固定，读档/重进一致；不同天不同）
##  - 文本走 i18n（ui.var.* / weather.*），中英同步；事件可带一次性的小数值效果（main 按天去重结算）

const WEATHERS := ["sunny", "cloudy", "rain", "windy"]

const HOME_POOL := [
	{"id": "noodle", "key": "ui.var.home.noodle", "effect": {"parent_aff": {"su_qing": 1}}},
	{"id": "note", "key": "ui.var.home.note", "effect": {"parent_aff": {"lin_yue": 1}}},
	{"id": "rain", "key": "ui.var.home.rain", "effect": {"stat": {"energy": 2}}},
	{"id": "key", "key": "ui.var.home.key", "effect": {"stat": {"eq": 1}}},
	{"id": "plant", "key": "ui.var.home.plant", "effect": {"parent_aff": {"su_qing": 1}}},
	{"id": "alarm", "key": "ui.var.home.alarm", "effect": {"stat": {"energy": 2}}},
]

const RIDE_POOL := [
	{"id": "song", "key": "ui.var.ride.song"},
	{"id": "traffic", "key": "ui.var.ride.traffic"},
	{"id": "weather", "key": "ui.var.ride.weather"},
	{"id": "snack", "key": "ui.var.ride.snack"},
	{"id": "crossing", "key": "ui.var.ride.crossing"},
]

const CLASS_AM_POOL := [
	{"id": "check", "key": "ui.var.class_am.check", "effect": {"stat": {"iq": 1}}},
	{"id": "bird", "key": "ui.var.class_am.bird", "effect": {"stat": {"eq": 1}}},
	{"id": "chalk", "key": "ui.var.class_am.chalk", "effect": {"stat": {"energy": 1}}},
	{"id": "notice", "key": "ui.var.class_am.notice", "effect": {"stat": {"eq": 1}}},
	{"id": "projector", "key": "ui.var.class_am.projector", "effect": {"stat": {"iq": 1}}},
	{"id": "note", "key": "ui.var.class_am.note", "effect": {"stat": {"energy": 2}}},
]

const CLASS_PM_POOL := [
	{"id": "sleepy", "key": "ui.var.class_pm.sleepy", "effect": {"stat": {"iq": 1}}},
	{"id": "rain", "key": "ui.var.class_pm.rain", "effect": {"stat": {"eq": 1}}},
	{"id": "song", "key": "ui.var.class_pm.song", "effect": {"stat": {"iq": 1}}},
	{"id": "blackout", "key": "ui.var.class_pm.blackout", "effect": {"stat": {"eq": 1}}},
	{"id": "board", "key": "ui.var.class_pm.board", "effect": {"stat": {"eq": 1}}},
	{"id": "sports", "key": "ui.var.class_pm.sports", "effect": {"stat": {"energy": 2}}},
]

const CAMPUS_POOL := [
	{"id": "radio", "key": "ui.var.campus.radio"},
	{"id": "recruit", "key": "ui.var.campus.recruit"},
	{"id": "flowers", "key": "ui.var.campus.flowers"},
	{"id": "soda", "key": "ui.var.campus.soda", "effect": {"stat": {"eq": 1}}},
	{"id": "whistle", "key": "ui.var.campus.whistle"},
	{"id": "posters", "key": "ui.var.campus.posters"},
]

const EVENING_POOL := [
	{"id": "blackout", "key": "ui.var.evening.blackout"},
	{"id": "sunset", "key": "ui.var.evening.sunset"},
	{"id": "moth", "key": "ui.var.evening.moth"},
	{"id": "snack", "key": "ui.var.evening.snack"},
	{"id": "steps", "key": "ui.var.evening.steps"},
	{"id": "bell", "key": "ui.var.evening.bell"},
]

const WEEKEND_POOL := [
	{"id": "pancakes", "key": "ui.var.weekend.pancakes", "effect": {"parent_aff": {"su_qing": 1}}},
	{"id": "laundry", "key": "ui.var.weekend.laundry", "effect": {"parent_aff": {"lin_yue": 1}}},
	{"id": "tv", "key": "ui.var.weekend.tv", "effect": {"stat": {"energy": 2}}},
	{"id": "bike", "key": "ui.var.weekend.bike", "effect": {"stat": {"energy": 2}}},
]

const MORNING_EXTRAS := [
	{"id": "extra_rice", "label_key": "ui.var.ride_extra.buy.label", "result_key": "ui.var.ride_extra.buy.result", "effect": {"stat": {"energy": 3}}},
	{"id": "extra_radio", "label_key": "ui.var.ride_extra.radio.label", "result_key": "ui.var.ride_extra.radio.result", "effect": {"stat": {"eq": 1}}},
	{"id": "extra_words", "label_key": "ui.var.ride_extra.words.label", "result_key": "ui.var.ride_extra.words.result", "effect": {"stat": {"iq": 1}}},
	{"id": "extra_dream", "label_key": "ui.var.ride_extra.dream.label", "result_key": "ui.var.ride_extra.dream.result", "effect": {"parent_aff": {"lin_yue": 1}}},
]

const WEEKEND_EXTRAS := [
	{"id": "extra_book", "label_key": "ui.var.weekend_extra.book.label", "result_key": "ui.var.weekend_extra.book.result", "effect": {"stat": {"eq": 1}}},
	{"id": "extra_kite", "label_key": "ui.var.weekend_extra.kite.label", "result_key": "ui.var.weekend_extra.kite.result", "effect": {"stat": {"energy": 2}}},
	{"id": "extra_room", "label_key": "ui.var.weekend_extra.room.label", "result_key": "ui.var.weekend_extra.room.result", "effect": {"parent_aff": {"su_qing": 1}}},
	{"id": "extra_tart", "label_key": "ui.var.weekend_extra.tart.label", "result_key": "ui.var.weekend_extra.tart.result", "effect": {"parent_aff": {"su_qing": 2}, "stat": {"energy": -2}}},
]

const EVENING_CHAT_COUNT := 4

## 时代彩蛋池（v2.4）：2009 年时代梗，独立于上方既有池（不改变既有日期的抽取结果）
const ERA_MEME_POOL := [
	{"id": "daoxiang", "key": "ui.var.era.daoxiang"},
	{"id": "ring_road", "key": "ui.var.era.ring_road"},
	{"id": "mobile_3g", "key": "ui.var.era.mobile_3g"},
	{"id": "nokia", "key": "ui.var.era.nokia"},
	{"id": "expo", "key": "ui.var.era.expo"},
	{"id": "olympic_anniv", "key": "ui.var.era.olympic_anniv"},
]


static func _h(s: String) -> int:
	var v := 2166136261
	for i in s.length():
		v = (v ^ s.unicode_at(i)) & 0x7fffffff
		v = (v * 16777619) & 0x7fffffff
	return v


static func pick(date_str: String, salt: String, n: int) -> int:
	if n <= 0:
		return 0
	return _h(date_str + "|" + salt) % n


static func weather_id(date_str: String) -> String:
	var r := _h(date_str + "|weather") % 100
	if r < 42:
		return "sunny"
	if r < 68:
		return "cloudy"
	if r < 87:
		return "rain"
	return "windy"


static func weather_key(date_str: String) -> String:
	return "weather." + weather_id(date_str)


static func weather_name(date_str: String) -> String:
	return Loc.t(weather_key(date_str))


static func _pick_pool(pool: Array, date_str: String, salt: String) -> Dictionary:
	if pool.is_empty():
		return {}
	var e: Dictionary = pool[pick(date_str, salt, pool.size())]
	return (e as Dictionary).duplicate(true)


static func fmt_args(date_str: String) -> Dictionary:
	return {"weather": weather_name(date_str)}


static func event_dict(entry: Dictionary, date_str: String) -> Dictionary:
	# 复制事件并填入格式化后的文本，方便 main 直接显示 / 结算
	var d := entry.duplicate(true)
	var key := str(d.get("key", ""))
	d["text"] = Loc.t(key, fmt_args(date_str)) if key != "" else ""
	return d


static func home_event(date_str: String) -> Dictionary:
	return event_dict(_pick_pool(HOME_POOL, date_str, "home"), date_str)


static func ride_event(date_str: String) -> Dictionary:
	return event_dict(_pick_pool(RIDE_POOL, date_str, "ride"), date_str)


static func class_am_event(date_str: String) -> Dictionary:
	return event_dict(_pick_pool(CLASS_AM_POOL, date_str, "class_am"), date_str)


static func class_pm_event(date_str: String) -> Dictionary:
	return event_dict(_pick_pool(CLASS_PM_POOL, date_str, "class_pm"), date_str)


static func campus_event(date_str: String) -> Dictionary:
	return event_dict(_pick_pool(CAMPUS_POOL, date_str, "campus"), date_str)


static func evening_event(date_str: String) -> Dictionary:
	return event_dict(_pick_pool(EVENING_POOL, date_str, "evening"), date_str)


static func weekend_event(date_str: String) -> Dictionary:
	return event_dict(_pick_pool(WEEKEND_POOL, date_str, "weekend"), date_str)


static func school_morning_extra(date_str: String) -> Dictionary:
	return (MORNING_EXTRAS[pick(date_str, "extra_morning", MORNING_EXTRAS.size())] as Dictionary).duplicate(true)


static func weekend_extra(date_str: String) -> Dictionary:
	return (WEEKEND_EXTRAS[pick(date_str, "extra_weekend", WEEKEND_EXTRAS.size())] as Dictionary).duplicate(true)


## 时代彩蛋（2009 年时代梗，独立 salt "era_meme"，同一天结果固定；不改动既有 ride_event 等池的抽取结果）
static func era_meme_event(date_str: String) -> Dictionary:
	return event_dict(_pick_pool(ERA_MEME_POOL, date_str, "era_meme"), date_str)


## 晚自习三位同学按日期轮换的闲聊（每天 2 句，中英 key 走 ui.var.eve.<id>.<idx>.0/1）
static func evening_lines(npc_id: String, date_str: String) -> Array:
	var idx := pick(date_str, "eve_" + npc_id, EVENING_CHAT_COUNT)
	var out: Array = []
	for i in 2:
		var k := "ui.var.eve.%s.%d.%d" % [npc_id, idx, i]
		out.append({"speaker": npc_id, "text": Loc.t(k), "key": "__raw"})
	return out
