class_name DialogueDB
extends RefCounted
## 读取角色表与对白数据（data/characters.json、data/dialogues/chapter1~2.json）
## 多语言：文本按 key（dlg.<scene>.<index>）从 Loc 取当前语言；zh_CN 直接用对白 JSON 里的 text 原文

const CHAR_PATH := "res://data/characters.json"
const MON_PATH := "res://data/monsters.json"
## 主线（合并后）：chapter0 = 序章七年前实验室 + 第一天家/教室；chapter1 = 第一章·镜之门；chapter2 = 第二章待续
## chapter_day2.json / chapter_day3.json 为旧第二天/第三天剧情（回合制裂隙/倒影），已归档未接入主线
const DLG_PATHS := [
	"res://data/dialogues/chapter0.json",
	"res://data/dialogues/chapter1.json",
	"res://data/dialogues/chapter2.json",
	# 五卷正式主线（3/2–11/9）：第二章 正式生活 / 第三章 妈妈我没事 / 第四章 高考与暑假 / 第五章 倒计时 / 终章
	"res://data/dialogues/chapter_vol1.json",
	"res://data/dialogues/chapter_vol2.json",
	"res://data/dialogues/chapter_vol3.json",
	"res://data/dialogues/chapter_vol4.json",
	"res://data/dialogues/chapter_vol5.json",
	# v2.4 日常事件对白（固定日期事件 / 家庭事件夜 / 伙伴支线 / 父母暗流 / 陆昭面包屑 / 代打谢幕）
	"res://data/dialogues/chapter_friends.json",
]

static var _chars: Dictionary = {}
static var _scenes: Dictionary = {}
static var _loaded := false


static func _loc() -> Node:
	var ml := Engine.get_main_loop()
	if ml is SceneTree:
		return (ml as SceneTree).root.get_node_or_null("Loc")
	return null


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var cf := FileAccess.open(CHAR_PATH, FileAccess.READ)
	if cf != null:
		var data: Variant = JSON.parse_string(cf.get_as_text())
		if data is Dictionary:
			for c in data.get("characters", []):
				if c is Dictionary:
					_chars[str(c.get("id", ""))] = c
	# 怪物也可以有台词（如 reflection_linzhou），把中文名/配色并入名字表
	var mf := FileAccess.open(MON_PATH, FileAccess.READ)
	if mf != null:
		var mdata: Variant = JSON.parse_string(mf.get_as_text())
		if mdata is Dictionary:
			for m in mdata.get("monsters", []):
				if m is Dictionary and not _chars.has(str(m.get("id", ""))):
					_chars[str(m.get("id", ""))] = m
	for path in DLG_PATHS:
		var df := FileAccess.open(path, FileAccess.READ)
		if df == null:
			continue
		var ddata: Variant = JSON.parse_string(df.get_as_text())
		if ddata is Dictionary:
			for sc in ddata.get("scenes", []):
				if sc is Dictionary:
					_scenes[str(sc.get("id", ""))] = sc


static func char_name(id: String) -> String:
	_ensure_loaded()
	var l := _loc()
	if l != null:
		var key := "char." + id + ".name"
		if not bool(l.has_key(key)):
			key = "mon." + id + ".name"
		if bool(l.has_key(key)):
			return str(l.t(key))
	if _chars.has(id):
		return str(_chars[id].get("name", id))
	return id


static func char_color(id: String) -> Color:
	_ensure_loaded()
	if _chars.has(id):
		var c := Color(str(_chars[id].get("color", "#ffffff")))
		return c.lerp(Color.WHITE, 0.45)
	return Color(0.8, 0.85, 0.95)


static func scene(id: String) -> Dictionary:
	_ensure_loaded()
	return _scenes.get(id, {})


static func scene_ids() -> Array:
	_ensure_loaded()
	return _scenes.keys()


## 对白文本：优先用行内显式 key（选项回复插入的行），否则 dlg.<scene>.<index>
static func text_for(scene_id: String, index: int, line: Dictionary) -> String:
	var zh := str(line.get("text", ""))
	var key := str(line.get("key", ""))
	if key == "":
		key = "dlg.%s.%03d" % [scene_id, index]
	return text_by_key(key, zh)


static func text_by_key(key: String, zh: String) -> String:
	var l := _loc()
	if l == null:
		return zh
	if str(l.locale) == "zh_CN":
		return zh
	return str(l.t_or(key, zh))


static func choice_text(scene_id: String, index: int, j: int, ch: Dictionary) -> String:
	var zh := str(ch.get("text", "…"))
	var key := str(ch.get("key", ""))
	if key == "":
		key = "dlg.%s.%03d.c%d" % [scene_id, index, j]
	return text_by_key(key, zh)


static func reply_key(scene_id: String, index: int, j: int) -> String:
	return "dlg.%s.%03d.r%d" % [scene_id, index, j]
