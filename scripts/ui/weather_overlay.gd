class_name WeatherOverlay
extends Control
## 每日天气叠加层（CanvasLayer 5 内，HUD 之下）：晴=无；多云=淡灰蓝；小雨=雨丝；微风=飘动的落叶点
## main 每天按 DailyVariation.weather_id(date) 调用 set_weather + set_outdoor；只做氛围，不拦截输入

var weather := "sunny"
var outdoor := true
var _t := 0.0
var _drops: Array = []
var _leaves: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	visible = false
	_rng_setup()


func _rng_setup() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20090301
	for i in 70:
		_drops.append({
			"x": rng.randf_range(-80.0, 1320.0),
			"y": rng.randf_range(0.0, 760.0),
			"len": rng.randf_range(16.0, 34.0),
			"speed": rng.randf_range(520.0, 780.0),
			"alpha": rng.randf_range(0.10, 0.26),
		})
	for i in 12:
		_leaves.append({
			"x": rng.randf_range(-40.0, 1300.0),
			"y": rng.randf_range(40.0, 680.0),
			"speed": rng.randf_range(40.0, 90.0),
			"phase": rng.randf_range(0.0, TAU),
			"alpha": rng.randf_range(0.10, 0.22),
		})


func set_weather(id: String, is_outdoor := true) -> void:
	if weather == id and outdoor == is_outdoor:
		return
	weather = id
	outdoor = is_outdoor
	visible = weather != "sunny"
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	if weather == "rain":
		for d in _drops:
			d["y"] = float(d["y"]) + float(d["speed"]) * delta
			d["x"] = float(d["x"]) - float(d["speed"]) * 0.22 * delta
			if float(d["y"]) > 760.0:
				d["y"] = -40.0
				d["x"] += 180.0
				if float(d["x"]) > 1360.0:
					d["x"] = -40.0
	elif weather == "windy":
		for l in _leaves:
			l["x"] = float(l["x"]) + float(l["speed"]) * delta
			l["y"] = float(l["y"]) + sin(_t * 1.7 + float(l["phase"])) * 22.0 * delta
			if float(l["x"]) > 1320.0:
				l["x"] = -30.0
	queue_redraw()


func _draw() -> void:
	if weather == "sunny":
		return
	match weather:
		"cloudy":
			draw_rect(Rect2(0, 0, 1280, 720), Color(0.28, 0.34, 0.46, 0.07))
		"windy":
			draw_rect(Rect2(0, 0, 1280, 720), Color(0.62, 0.72, 0.56, 0.045))
			for l in _leaves:
				var col := Color(0.72, 0.82, 0.45, float(l["alpha"]) + 0.06)
				draw_rect(Rect2(float(l["x"]), float(l["y"]), 6.0, 3.0), col)
		"rain":
			draw_rect(Rect2(0, 0, 1280, 720), Color(0.16, 0.24, 0.36, 0.12))
			if outdoor:
				for d in _drops:
					var x := float(d["x"])
					var y := float(d["y"])
					var ln := float(d["len"])
					var a := float(d["alpha"])
					draw_line(Vector2(x, y), Vector2(x - ln * 0.22, y + ln), Color(0.72, 0.84, 1.0, a), 2.0)
