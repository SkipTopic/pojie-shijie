class_name CameraRig
extends Camera3D
## 俯视 2.5D 跟随相机 + 震屏

## 上帝俯视（MOBA 式）默认机位：俯角约 61.5°，角色约占屏高 9%，可见前方约 7.9m
const DEFAULT_OFFSET := Vector3(0.0, 11.0, 5.0)
const DEFAULT_LOOK_OFFSET := Vector3(0.0, 0.7, -0.6)

var target: Node3D = null
var offset := DEFAULT_OFFSET
var look_offset := DEFAULT_LOOK_OFFSET
var follow_speed := 7.0
var _shake_time := 0.0
var _shake_strength := 0.0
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


func add_shake(strength: float, duration: float) -> void:
	_shake_strength = maxf(_shake_strength, strength)
	_shake_time = maxf(_shake_time, duration)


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
		_shake_time -= delta
		var s := _shake_strength * clampf(_shake_time / 0.35, 0.0, 1.0)
		pos += Vector3(sin(_t * 47.0) * s, cos(_t * 39.0) * s * 0.6, sin(_t * 53.0) * s)
		if _shake_time <= 0.0:
			_shake_strength = 0.0
	global_position = pos
	look_at(target.global_position + look_offset, Vector3.UP)
