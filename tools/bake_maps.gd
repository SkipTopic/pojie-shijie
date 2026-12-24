extends SceneTree
## 把各舞台脚本搭出的静态场景烘焙为独立的地图场景 scenes/maps/<name>.tscn
## 用法（推荐传过滤参数，只烘焙指定场景，避免连带改写其它已提交场景）：
##   godot --headless --path . --script res://tools/bake_maps.gd -- lab_entrance lab_corridor lab_room
## 不传参数会烘焙列表内全部地图；校园 12 张（school_1f_* + classroom/classroom_clean/clubroom）请用 tools/bake_school_zones.gd 维护。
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
		["lab_entrance", "res://scripts/stages/lab_entrance_stage.gd", {}],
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
	var filter: Array = []
	for a in OS.get_cmdline_user_args():
		filter.append(str(a))
	if filter.is_empty():
		print("BAKE_WARN 未传过滤参数：将烘焙全部 ", maps.size(), " 张（含校园 12 张，建议改用 tools/bake_school_zones.gd 或传 key 过滤）")
	var todo: Array = []
	for m in maps:
		if filter.is_empty() or filter.has(str(m[0])):
			todo.append(m)
	if todo.is_empty():
		print("BAKE_FILTER_EMPTY filter=", filter)
		quit()
		return
	for m in todo:
		await _bake(str(m[0]), str(m[1]), m[2])
	print("BAKE_DONE baked=", todo.size(), "/", maps.size())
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
