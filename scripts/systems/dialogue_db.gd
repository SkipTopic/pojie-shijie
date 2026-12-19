class_name DialogueDB
extends RefCounted
## 读取角色表与对白数据（data/characters.json、data/dialogues/chapter0.json）

const CHAR_PATH := "res://data/characters.json"
const DLG_PATH := "res://data/dialogues/chapter0.json"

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
	var df := FileAccess.open(DLG_PATH, FileAccess.READ)
	if df != null:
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
