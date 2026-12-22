class_name StealthGame
extends Node
## 凌晨潜入（躲避父母）：噪音条 + 警觉条（随机 2–5 格）
##  - 噪音 = 环境随机底噪（静止时也大幅上下波动，但封顶 78%，绝不会自己触发警觉）
##           + 脚步噪音（走路按距离累加、停下后衰减）
##  - 噪音 ≥ 80% 激活一格警觉条并重置噪音
##  - 警觉条满格 → 被发现：教学夜（3/1 凌晨，第一次进镜界）无惩罚（父母继续睡，重置警觉条）；
##    3/2 凌晨起教程结束，警觉条满格会真的被父母发现、强制睡觉

signal caught
signal tutorial_caught

const NOISE_THRESHOLD := 80.0
const NOISE_PER_METER := 12.0
const NOISE_DECAY := 26.0
const IDLE_NOISE_MAX := 78.0      # 静止时噪音上限（严格低于 80% 阈值）
const AMBIENT_MIN := 6.0          # 环境底噪最低值
const AMBIENT_MAX := 74.0         # 环境底噪最高值
const AMBIENT_TARGET_MIN_GAP := 20.0  # 相邻两次底噪目标至少差这么多，保证「一下大一下小」
const AMBIENT_CHANGE_MIN := 0.7
const AMBIENT_CHANGE_MAX := 1.4
const AMBIENT_LERP := 8.0

var active := false
var tutorial := false
var noise := 0.0
var ambient := 10.0
var alert_max := 4
var alert_filled := 0
var player: PlayerController = null
var hud: StealthHUD = null
var _last_pos := Vector3.ZERO
var _move_noise := 0.0
var _ambient_target := 10.0
var _ambient_timer := 0.0
var _rng := RandomNumberGenerator.new()


func start(p_player: PlayerController, p_hud: StealthHUD, is_tutorial: bool) -> void:
	player = p_player
	hud = p_hud
	tutorial = is_tutorial
	_rng.randomize()
	alert_max = randi_range(2, 5)
	alert_filled = 0
	_move_noise = 0.0
	ambient = _rng.randf_range(AMBIENT_MIN, 26.0)
	_ambient_target = ambient
	_ambient_timer = _rng.randf_range(0.2, 0.5)
	noise = clampf(ambient, 0.0, IDLE_NOISE_MAX)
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
	if not is_inside_tree():
		return key
	var loc := get_node_or_null("/root/Loc")
	if loc != null:
		return str(loc.t(key))
	return key


func _pick_ambient_target() -> float:
	# 每次换一个和当前值差距明显的目标：大→小、小→大交替，玩家能等到噪音低的时候再走
	var t := _rng.randf_range(AMBIENT_MIN, AMBIENT_MAX)
	if absf(t - _ambient_target) < AMBIENT_TARGET_MIN_GAP:
		if _ambient_target >= (AMBIENT_MIN + AMBIENT_MAX) * 0.5:
			t = _rng.randf_range(AMBIENT_MIN, AMBIENT_MIN + 18.0)
		else:
			t = _rng.randf_range(AMBIENT_MAX - 18.0, AMBIENT_MAX)
	return clampf(t, AMBIENT_MIN, AMBIENT_MAX)


func _process(delta: float) -> void:
	if not active or player == null:
		return
	var moved := Vector2(player.position.x - _last_pos.x, player.position.z - _last_pos.z).length()
	_last_pos = player.position
	var moving := moved > 0.0005

	# 1) 环境底噪：无论动不动都持续随机起伏
	_ambient_timer -= delta
	if _ambient_timer <= 0.0:
		_ambient_target = _pick_ambient_target()
		_ambient_timer = _rng.randf_range(AMBIENT_CHANGE_MIN, AMBIENT_CHANGE_MAX)
	ambient = lerpf(ambient, _ambient_target, clampf(delta * AMBIENT_LERP, 0.0, 1.0))

	# 2) 脚步噪音：走路按距离累加，停下后衰减
	if moving:
		_move_noise += moved * NOISE_PER_METER
	else:
		_move_noise = maxf(0.0, _move_noise - NOISE_DECAY * delta)

	# 3) 总噪音：静止时封顶 78%（绝不自己触发警觉）；走路时可冲破 80% 触发警觉
	var total := ambient + _move_noise
	if not moving:
		total = minf(total, IDLE_NOISE_MAX)
	noise = clampf(total, 0.0, 100.0)
	if noise >= NOISE_THRESHOLD:
		_activate_segment()
	if hud != null:
		hud.set_values(noise, alert_filled)


## 外部触发警觉（巡逻父母看见玩家时调用）：每调用一次填一格警觉条
func add_alert(n: int = 1) -> void:
	if not active:
		return
	for i in maxi(1, n):
		if not active:
			break
		_activate_segment()


func _activate_segment() -> void:
	noise = 0.0
	_move_noise = 0.0
	# 触发后环境底噪回到低位，给玩家重新起步的窗口
	ambient = _rng.randf_range(AMBIENT_MIN, 20.0)
	_ambient_target = ambient
	_ambient_timer = _rng.randf_range(0.5, 0.9)
	alert_filled += 1
	var am: Node = get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am != null:
		am.call("play_sfx", "ui_error.ogg", -6.0)
	if alert_filled >= alert_max:
		if tutorial:
			# 教学夜（3/1 凌晨）：父母翻个身继续睡，无惩罚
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
