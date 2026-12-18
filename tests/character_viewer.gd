extends Node3D
## 模型阵容查看器：加载 assets/models 下的 GLB 排成一排，渲染若干帧后截图。
## 用法： godot --path . --rendering-method gl_compatibility --rendering-driver opengl3_angle \
##          res://tests/character_viewer.tscn -- --group=characters --out=docs/reports/lineup_characters.png

var _group := "characters"
var _out_path := "res://docs/reports/lineup.png"
var _frames := 40
var _saved := false
var _frame := 0
var _spacing := 1.25
var _title := ""
var _only := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--group="):
			_group = a.substr(8)
		elif a.begins_with("--out="):
			_out_path = a.substr(6)
		elif a.begins_with("--frames="):
			_frames = int(a.substr(9))
		elif a.begins_with("--spacing="):
			_spacing = float(a.substr(10))
		elif a.begins_with("--only="):
			_only = a.substr(7)

	RenderingServer.set_default_clear_color(Color(0.07, 0.08, 0.13))

	# 环境光
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.07, 0.08, 0.13)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.8, 0.95)
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	# 灯光
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38.0, 28.0, 0.0)
	key.light_energy = 1.15
	add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20.0, -140.0, 0.0)
	fill.light_energy = 0.35
	add_child(fill)

	# 地面
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40.0, 30.0)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.18, 0.19, 0.24)
	fm.roughness = 1.0
	floor_mi.material_override = fm
	add_child(floor_mi)

	# 收集模型
	var files: Array[String] = []
	if _group == "characters" or _group == "all":
		files.append_array(_list_glb("res://assets/models/characters"))
	if _group == "monsters" or _group == "all":
		files.append_array(_list_glb("res://assets/models/monsters"))
	files.sort()
	if _only != "":
		var filtered: Array[String] = []
		for f in files:
			if f.get_file().get_basename() == _only:
				filtered.append(f)
		files = filtered

	var n := files.size()
	var total_w := maxf(1.0, float(n - 1) * _spacing + 1.2)
	for i in n:
		var ps: PackedScene = load(files[i])
		if ps == null:
			print("VIEWER load_failed ", files[i])
			continue
		var inst := ps.instantiate()
		inst.position = Vector3((float(i) - float(n - 1) * 0.5) * _spacing, 0.0, 0.0)
		add_child(inst)
		var meshes := _count_meshes(inst)
		print("VIEWER model=", files[i].get_file().get_basename(), " meshes=", meshes)

	# 相机
	var cam := Camera3D.new()
	cam.fov = 38.0
	var aspect := 16.0 / 9.0
	var dist := (total_w * 0.5) / (tan(deg_to_rad(cam.fov * 0.5)) * aspect) + 0.9
	dist = maxf(dist, 3.6)
	cam.position = Vector3(0.0, 1.55, dist)
	add_child(cam)
	cam.look_at(Vector3(0.0, 0.95, 0.0))
	cam.current = true

	# 标题
	_title = "角色阵容 — 破裂的世界" if _group == "characters" else ("怪物阵容 — 破裂的世界" if _group == "monsters" else "全员阵容 — 破裂的世界")
	var layer := CanvasLayer.new()
	add_child(layer)
	var label := Label.new()
	label.text = _title
	label.position = Vector2(12.0, 8.0)
	layer.add_child(label)

	print("VIEWER group=", _group, " count=", n, " camera_z=%.2f" % dist)


func _list_glb(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir_path)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".glb"):
			out.append(dir_path.path_join(f))
	return out


func _count_meshes(node: Node) -> int:
	var c := 0
	if node is MeshInstance3D:
		c += 1
	for ch in node.get_children():
		c += _count_meshes(ch)
	return c


func _process(_delta: float) -> void:
	_frame += 1
	if _frame == _frames and not _saved:
		_saved = true
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var err := img.save_png(_out_path)
		print("VIEWER save_err=", err, " out=", _out_path, " frames=", _frames)
		get_tree().quit()
