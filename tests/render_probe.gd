extends Node3D
## 渲染探测：真实窗口下运行，打印适配器/驱动信息，渲染简单 3D + 2D 场景并保存截图。
## 用法：godot --path . res://tests/render_probe.tscn -- --out=D:/path/probe.png

var _frames := 0
var _out_path := "res://probe.png"
var _start_usec := 0
var _saved := false
var _total_frames := 45
var _t0_usec := 0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out_path = a.substr(6)
		elif a.begins_with("--frames="):
			_total_frames = int(a.substr(9))
	_start_usec = Time.get_ticks_usec()
	RenderingServer.set_default_clear_color(Color(0.08, 0.08, 0.14))

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 1.6, 4.6)
	add_child(cam)
	cam.look_at(Vector3(0.0, 0.7, 0.0))
	cam.current = true

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45.0, 30.0, 0.0)
	light.light_energy = 1.2
	add_child(light)

	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.position = Vector3(-1.8, 0.6, 0.0)
	box.rotation_degrees = Vector3(0.0, 25.0, 0.0)
	var m1 := StandardMaterial3D.new()
	m1.albedo_color = Color(0.92, 0.32, 0.32)
	box.material_override = m1
	add_child(box)

	var sphere := MeshInstance3D.new()
	sphere.mesh = SphereMesh.new()
	sphere.position = Vector3(0.0, 0.6, 0.0)
	var m2 := StandardMaterial3D.new()
	m2.albedo_color = Color(0.35, 0.85, 0.45)
	sphere.material_override = m2
	add_child(sphere)

	var cyl := MeshInstance3D.new()
	cyl.mesh = CylinderMesh.new()
	cyl.position = Vector3(1.8, 0.6, 0.0)
	var m3 := StandardMaterial3D.new()
	m3.albedo_color = Color(0.35, 0.55, 0.95)
	cyl.material_override = m3
	add_child(cyl)

	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(8.0, 8.0)
	floor_mesh.mesh = plane
	var m4 := StandardMaterial3D.new()
	m4.albedo_color = Color(0.25, 0.25, 0.3)
	floor_mesh.material_override = m4
	add_child(floor_mesh)

	var layer := CanvasLayer.new()
	add_child(layer)
	var label := Label.new()
	label.text = "RENDER PROBE OK — 破裂的世界"
	label.position = Vector2(12.0, 8.0)
	layer.add_child(label)

	print("PROBE adapter=", RenderingServer.get_video_adapter_name(), " | vendor=", RenderingServer.get_video_adapter_vendor(), " | api=", RenderingServer.get_video_adapter_api_version())
	print("PROBE driver=", RenderingServer.get_current_rendering_driver_name(), " | method=", RenderingServer.get_current_rendering_method())
	print("PROBE window=", DisplayServer.window_get_size(), " | screen=", DisplayServer.screen_get_size(), " | os=", OS.get_name())


func _process(_delta: float) -> void:
	_frames += 1
	if _frames == 10:
		_t0_usec = Time.get_ticks_usec()
	if _frames == _total_frames and not _saved:
		_saved = true
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var err := img.save_png(_out_path)
		var steady := float(Time.get_ticks_usec() - _t0_usec) / 1000000.0
		var steady_frames := float(_total_frames - 10)
		print("PROBE save_err=", err, " | frames=", _total_frames, " | steady=%.2fs" % steady, " | steady_fps=%.1f" % (steady_frames / max(steady, 0.001)))
		print("PROBE screenshot=", _out_path)
		get_tree().quit()
