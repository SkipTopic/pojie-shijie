class_name CameraRig
extends Camera3D
## 俯视 2.5D 跟随相机 + 震屏
## 震屏采用 trauma 式「单次冲击」模型（参考 Squirrel Eiserloh GDC 2016 Juicing Your Cameras With Math）：
##  - add_shake(strength, duration)：strength 为最大位移（米），duration 为持续秒数（通常 0.1–0.3s）
##  - 重复命中会覆盖/重置当前抖动计时器（取新时长，不把上一次的时间叠加），振幅按二次曲线衰减到 0
##  - 用平滑的多频正弦叠加（而非逐帧随机）避免静止噪点式抖动

## 上帝俯视（MOBA 式）默认机位：俯角约 61.5°，角色约占屏高 9%，可见前方约 7.9m
const DEFAULT_OFFSET := Vector3(0.0, 11.0, 5.0)
const DEFAULT_LOOK_OFFSET := Vector3(0.0, 0.7, -0.6)
const SHAKE_MIN_DURATION := 0.04
const SHAKE_MAX_DURATION := 0.6

var target: Node3D = null
var offset := DEFAULT_OFFSET
var look_offset := DEFAULT_LOOK_OFFSET
var follow_speed := 7.0
var _shake_time := 0.0
var _shake_duration := 0.0
var _shake_strength := 0.0
var _shake_seed := 0.0
var _base_pos := Vector3.ZERO
var _t := 0.0
var _has_base := false


func _ready() -> void:
	fov = 42.0
	near = 0.1
	far = 150.0
	current = true


func snap() -> void:
	if target == null:
		return
	_base_pos = target.global_position + offset
	global_position = _base_pos
	_has_base = true
	look_at(target.global_position + look_offset, Vector3.UP)


## 触发一次震屏。strength = 最大偏移（米），duration = 持续秒数。
## 新的冲击会覆盖旧冲击的时间（重置计时器），不会与旧冲击叠加时长。
func add_shake(strength: float, duration: float) -> void:
	if strength <= 0.0 or duration <= 0.0:
		stop_shake()
		return
	# 保留当前尚未衰减完的有效振幅（按二次衰减曲线），避免轻击打断重击；
	# 但时间只按本次 duration 重新计算，绝不把上一次的剩余时间叠加上去
	var cur_eff := 0.0
	if _shake_time > 0.0 and _shake_duration > 0.0:
		var ck := _shake_time / maxf(_shake_duration, 0.001)
		cur_eff = _shake_strength * ck * ck
	_shake_duration = clampf(duration, SHAKE_MIN_DURATION, SHAKE_MAX_DURATION)
	_shake_time = _shake_duration
	_shake_strength = maxf(strength, cur_eff)
	_shake_seed = fmod(_shake_seed + 1.6180339, 17.0)


func stop_shake() -> void:
	_shake_time = 0.0
	_shake_duration = 0.0
	_shake_strength = 0.0


func _process(delta: float) -> void:
	_t += delta
	if target == null:
		return
	var want := target.global_position + offset
	if not _has_base:
		_base_pos = want
		_has_base = true
	else:
		_base_pos = _base_pos.lerp(want, clampf(delta * follow_speed, 0.0, 1.0))
	var pos := _base_pos
	if _shake_time > 0.0:
		_shake_time = maxf(0.0, _shake_time - delta)
		var k := _shake_time / maxf(_shake_duration, 0.001)
		var s := _shake_strength * k * k   # 二次衰减：重击有力、尾段自然收束
		if _shake_time > 0.0 and s > 0.0001:
			var tt := _t * 58.0 + _shake_seed * 3.7
			var nx := sin(tt) * 0.6 + sin(tt * 2.17 + 1.3) * 0.4
			var ny := sin(tt * 1.31 + 0.7) * 0.5 + sin(tt * 2.71 + 2.1) * 0.5
			var nz := sin(tt * 0.83 + 2.4) * 0.55 + sin(tt * 2.39 + 0.2) * 0.45
			pos += Vector3(nx * s, ny * s * 0.55, nz * s)
		else:
			stop_shake()
	global_position = pos
	look_at(target.global_position + look_offset, Vector3.UP)
