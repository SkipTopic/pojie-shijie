extends Node
## 全局设置：音量（BGM / SFX）、语言；保存到 user://settings.cfg

signal changed

const PATH := "user://settings.cfg"

var bgm_volume := 80   # 0..100
var sfx_volume := 80   # 0..100
var locale := "zh_CN"


func _ready() -> void:
	load_settings()
	apply()


func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		bgm_volume = clampi(int(cf.get_value("audio", "bgm", 80)), 0, 100)
		sfx_volume = clampi(int(cf.get_value("audio", "sfx", 80)), 0, 100)
		locale = str(cf.get_value("general", "locale", "zh_CN"))
	if not Loc.SUPPORTED.has(locale):
		locale = "zh_CN"


func save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("audio", "bgm", bgm_volume)
	cf.set_value("audio", "sfx", sfx_volume)
	cf.set_value("general", "locale", locale)
	cf.save(PATH)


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


func _apply_audio() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.set_volumes(bgm_volume, sfx_volume)
