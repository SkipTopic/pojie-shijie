class_name StealthGame
extends Node
## 凌晨潜入（躲避父母）：噪音条 + 警觉条（随机 2–5 格）
##  - 走路噪音上升、静止下降；噪音 ≥ 80% 激活一格警觉条并重置噪音
##  - 警觉条满格 → 被发现：教学夜无惩罚（父母继续睡，重置警觉条）；之后强制睡觉、当晚不能进镜界

signal caught
signal tutorial_caught

const NOISE_THRESHOLD := 80.0
const NOISE_PER_METER := 26.0
const NOISE_DECAY := 20.0

var active := false
var tutorial := false
var noise := 0.0
var alert_max := 4
var alert_filled := 0
var player: PlayerController = null
var hud: StealthHUD = null
var _last_pos := Vector3.ZERO


func start(p_player: PlayerController, p_hud: StealthHUD, is_tutorial: bool) -> void:
	player = p_player
	hud = p_hud
	tutorial = is_tutorial
	alert_max = randi_range(2, 5)
	alert_filled = 0
	noise = 0.0
	active = true
	_last_pos = player.position if player != null else Vector3.ZERO
	if hud != null:
		hud.open(alert_max, tutorial)
		hud.set_values(noise, alert_filled)


func stop() -> void:
	active = false
	if hud != null:
		hud.close()


func _t(key: String) -> String:
	var loc := get_node_or_null("/root/Loc")
	if loc != null:
		return str(loc.t(key))
	return key


func _process(delta: float) -> void:
	if not active or player == null:
		return
	var moved := Vector2(player.position.x - _last_pos.x, player.position.z - _last_pos.z).length()
	_last_pos = player.position
	if moved > 0.0005:
		noise += moved * NOISE_PER_METER
	else:
		noise -= NOISE_DECAY * delta
	noise = clampf(noise, 0.0, 100.0)
	if noise >= NOISE_THRESHOLD:
		_activate_segment()
	if hud != null:
		hud.set_values(noise, alert_filled)


func _activate_segment() -> void:
	noise = 0.0
	alert_filled += 1
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.play_sfx("ui_error.ogg", -6.0)
	if alert_filled >= alert_max:
		if tutorial:
			# 教学夜：父母翻个身继续睡，无惩罚
			alert_filled = 0
			noise = 0.0
			if hud != null:
				hud.toast(_t("stealth.tutorial_caught"), Color(0.7, 0.9, 1.0))
				hud.set_values(noise, alert_filled)
			tutorial_caught.emit()
		else:
			active = false
			if hud != null:
				hud.set_values(noise, alert_filled)
			caught.emit()
