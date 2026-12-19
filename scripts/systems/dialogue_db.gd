class_name DialogueDB
extends RefCounted
## 读取角色表与对白数据（data/characters.json、data/dialogues/chapter1~2.json）

const CHAR_PATH := "res://data/characters.json"
const MON_PATH := "res://data/monsters.json"
## 主线（合并后）：chapter0 = 序章七年前实验室 + 第一天家/教室；chapter1 = 第一章·镜之门；chapter2 = 第二章待续
## chapter_day2.json / chapter_day3.json 为旧第二天/第三天剧情（回合制裂隙/倒影），已归档未接入主线
const DLG_PATHS := [
	"res://data/dialogues/chapter0.json",
	"res://data/dialogues/chapter1.json",
	"res://data/dialogues/chapter2.json",
]

static var _chars: Dictionary = {}
static var _scenes: Dictionary = {}
static var _loaded := false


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
