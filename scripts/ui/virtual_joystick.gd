class_name TouchJoystick
extends Control
## 左下角虚拟摇杆：支持多点触摸与鼠标拖动（桌面测试）
## value: x 向右 / y 向下，长度 0..1

var radius := 92.0
var knob_radius := 40.0
var value: Vector2 = Vector2.ZERO
var enabled := true: set = set_enabled

var _touch_index := -1
var _mouse_active := false

const COL_BASE := Color(0.10, 0.13, 0.20, 0.55)
const COL_RING := Color(0.62, 0.75, 0.95, 0.75)
const COL_KNOB := Color(0.80, 0.88, 1.0, 0.88)
const COL_KNOB_IN := Color(0.35, 0.48, 0.70, 0.95)


func _ready() -> void:
	custom_minimum_size = Vector2(260, 260)
	size = Vector2(260, 260)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func set_enabled(v: bool) -> void:
	enabled = v
	if not v:
		reset()


func reset() -> void:
	_touch_index = -1
	_mouse_active = false
	value = Vector2.ZERO
	queue_redraw()


func _center() -> Vector2:
	return size * 0.5


func _in_area(pos: Vector2) -> bool:
	return Rect2(global_position - Vector2(40, 40), size + Vector2(80, 80)).has_point(pos)


func _set_from_pos(pos: Vector2) -> void:
	var off := pos - (global_position + _center())
	if off.length() > radius:
		off = off.normalized() * radius
	value = off / radius
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not enabled or not visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if _touch_index == -1 and _in_area(event.position):
				_touch_index = event.index
				_set_from_pos(event.position)
		elif event.index == _touch_index:
			_touch_index = -1
			value = Vector2.ZERO
			queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == _touch_index:
			_set_from_pos(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if _touch_index != -1:
			return
		if event.pressed and _in_area(event.position):
			_mouse_active = true
			_set_from_pos(event.position)
		elif not event.pressed and _mouse_active:
			_mouse_active = false
			value = Vector2.ZERO
			queue_redraw()
	elif event is InputEventMouseMotion and _mouse_active:
		_set_from_pos(event.position)


func _draw() -> void:
	var c := _center()
	draw_circle(c, radius, COL_BASE)
	draw_arc(c, radius, 0.0, TAU, 48, COL_RING, 3.0, true)
	draw_arc(c, radius * 0.45, 0.0, TAU, 32, Color(0.62, 0.75, 0.95, 0.25), 2.0, true)
	var kp := c + value * radius
	draw_circle(kp, knob_radius, COL_KNOB)
	draw_circle(kp, knob_radius * 0.52, COL_KNOB_IN)
