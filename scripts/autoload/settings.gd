extends Node
## 全局设置：音量（BGM / SFX）、语言；保存到 user://settings.cfg

signal changed

const PATH := "user://settings.cfg"
const WritableData := preload("res://scripts/systems/writable_data.gd")

var bgm_volume := 80   # 0..100
var sfx_volume := 80   # 0..100
var locale := "zh_CN"
# 调试作弊开关（主菜单 debug / 游戏内设置「调试」共用；仅测试用，持久化到 settings.cfg）
var debug_infinite_money := false
var debug_infinite_hp := false
## v1.20：解除每日 20 层爬塔上限（true = 解除上限；false = 正常限制 20 层）
var debug_no_floor_limit := false


func _ready() -> void:
	load_settings()
	apply()


func _load_path() -> String:
	for p in WritableData.read_candidates("settings.cfg"):
		if FileAccess.file_exists(p):
			return str(p)
	return WritableData.make_path("settings.cfg")


func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(_load_path()) == OK:
		bgm_volume = clampi(int(cf.get_value("audio", "bgm", 80)), 0, 100)
		sfx_volume = clampi(int(cf.get_value("audio", "sfx", 80)), 0, 100)
		locale = str(cf.get_value("general", "locale", "zh_CN"))
		debug_infinite_money = bool(cf.get_value("debug", "infinite_money", false))
		debug_infinite_hp = bool(cf.get_value("debug", "infinite_hp", false))
		debug_no_floor_limit = bool(cf.get_value("debug", "no_floor_limit", false))
	if not Loc.SUPPORTED.has(locale):
		locale = "zh_CN"


func save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("audio", "bgm", bgm_volume)
	cf.set_value("audio", "sfx", sfx_volume)
	cf.set_value("general", "locale", locale)
	cf.set_value("debug", "infinite_money", debug_infinite_money)
	cf.set_value("debug", "infinite_hp", debug_infinite_hp)
	cf.set_value("debug", "no_floor_limit", debug_no_floor_limit)
	cf.save(WritableData.make_path("settings.cfg"))


func apply() -> void:
	Loc.set_locale(locale)
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.set_volumes(bgm_volume, sfx_volume)
	changed.emit()


func set_bgm_volume(v: int) -> void:
	bgm_volume = clampi(v, 0, 100)
	_apply_audio()
	save_settings()
	changed.emit()


func set_sfx_volume(v: int) -> void:
	sfx_volume = clampi(v, 0, 100)
	_apply_audio()
	save_settings()
	changed.emit()


func set_locale(loc: String) -> void:
	if not Loc.SUPPORTED.has(loc):
		return
	locale = loc
	Loc.set_locale(loc)
	save_settings()
	changed.emit()


## 调试作弊开关：kind = "money"（金钱无限）/ "hp"（血量无限）/ "floor_limit"（on = 解除 20 层爬塔上限）
func set_debug_cheat(kind: String, on: bool) -> void:
	match kind:
		"money":
			debug_infinite_money = on
		"hp":
			debug_infinite_hp = on
		"floor_limit":
			debug_no_floor_limit = on
		_:
			return
	save_settings()
	changed.emit()


func _apply_audio() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.set_volumes(bgm_volume, sfx_volume)
