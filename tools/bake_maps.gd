extends SceneTree
## 把各舞台脚本搭出的静态场景烘焙为独立的地图场景 scenes/maps/<name>.tscn
## 用法：godot --headless --path . --script res://tools/bake_maps.gd
## 说明：烘焙时只搭静态几何/灯光/材质（bake_skip_runtime=true），NPC、游走者、战斗控制器等运行期对象由各舞台脚本的 _setup_runtime() 在运行时生成。

const OUT_DIR := "res://scenes/maps/"


func _initialize() -> void:
	_run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var maps := [
		["classroom_clean", "res://scripts/stages/classroom_clean_stage.gd", {}],
		["school_corridor", "res://scripts/stages/school_corridor_stage.gd", {}],
		["clubroom", "res://scripts/stages/clubroom_stage.gd", {}],
		["mirror_arena", "res://scripts/stages/mirror_arena_stage.gd", {}],
		["mirror_hall", "res://scripts/stages/mirror_hall_stage.gd", {}],
		["mirror_floor1", "res://scripts/stages/mirror_floor1_stage.gd", {}],
		["classroom", "res://scripts/stages/classroom_stage.gd", {"phase": "class"}],
		["home", "res://scripts/stages/home_stage.gd", {"mode": "morning"}],
		["lab_corridor", "res://scripts/stages/lab_corridor_stage.gd", {}],
		["lab_room", "res://scripts/stages/lab_room_stage.gd", {}],
		["rift_outer", "res://scripts/stages/rift_stage.gd", {"deep": false}],
		["rift_deep", "res://scripts/stages/rift_stage.gd", {"deep": true}],
		# 学校 1 楼分区（一个分区一个场景）+ 中间花园
		["school_1f_southmost", "res://scripts/stages/school_zone_stage.gd", {"zone": "southmost"}],
		["school_1f_south", "res://scripts/stages/school_zone_stage.gd", {"zone": "south"}],
		["school_1f_mid", "res://scripts/stages/school_zone_stage.gd", {"zone": "mid"}],
		["school_1f_office", "res://scripts/stages/school_zone_stage.gd", {"zone": "office"}],
		["school_1f_north", "res://scripts/stages/school_zone_stage.gd", {"zone": "north"}],
		["school_1f_east_upper", "res://scripts/stages/school_zone_stage.gd", {"zone": "east_upper"}],
		["school_1f_east_lower", "res://scripts/stages/school_zone_stage.gd", {"zone": "east_lower"}],
		["school_1f_clubs", "res://scripts/stages/school_zone_stage.gd", {"zone": "clubs"}],
		["school_1f_garden", "res://scripts/stages/school_zone_stage.gd", {"zone": "garden"}],
	]
	for m in maps:
		await _bake(str(m[0]), str(m[1]), m[2])
	print("BAKE_DONE")
	quit()


func _bake(key: String, script_path: String, props: Dictionary) -> void:
	var scr: Script = load(script_path)
	if scr == null:
		print("BAKE_FAIL load script ", script_path)
		return
	var root := Node3D.new()
	root.name = key.to_pascal_case()
	root.set_script(scr)
	for k in props.keys():
		root.set(k, props[k])
	root.set("bake_skip_runtime", true)
	get_root().add_child(root)
	await process_frame
	await process_frame
	root.set("baked", true)
	_own(root, root)
	var ps := PackedScene.new()
	var err := ps.pack(root)
	var out_path := OUT_DIR + key + ".tscn"
	var serr := ResourceSaver.save(ps, out_path)
	print("BAKED ", key, " pack=", err, " save=", serr, " children=", root.get_child_count())
	root.queue_free()
	await process_frame
	await process_frame


func _own(node: Node, owner: Node) -> void:
	for c in node.get_children():
		c.owner = owner
		_own(c, owner)
