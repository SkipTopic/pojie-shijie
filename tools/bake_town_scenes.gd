extends SceneTree
## 只烘焙城镇生活场景（v1.1）-> res://scenes/maps/{town_supermarket,town_plaza,town_park,school_walk}.tscn
## 用法：godot --headless --path . --script res://tools/bake_town_scenes.gd
## 可选过滤（只烘焙指定场景，避免连带改写其它已提交场景）：
##   godot --headless --path . --script res://tools/bake_town_scenes.gd -- town_plaza town_park

const OUT_DIR := "res://scenes/maps/"
const STAGE_SCRIPT := "res://scripts/stages/town_life_stage.gd"
const KEYS := [
	["town_supermarket", "supermarket"],
	["town_plaza", "plaza"],
	["town_park", "park"],
	["school_walk", "school_walk"],
]


func _initialize() -> void:
	_run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var scr: Script = load(STAGE_SCRIPT)
	if scr == null:
		print("TOWN_BAKE_FAIL load script ", STAGE_SCRIPT)
		quit()
		return
	var filter: Array = []
	for a in OS.get_cmdline_user_args():
		filter.append(str(a))
	var todo: Array = []
	for item in KEYS:
		if filter.is_empty() or filter.has(str(item[0])):
			todo.append(item)
	var ok := 0
	for item in todo:
		if await _bake(str(item[0]), str(item[1]), scr):
			ok += 1
	print("TOWN_BAKE_DONE ok=", ok, "/", todo.size())
	quit()


func _bake(key: String, loc_id: String, scr: Script) -> bool:
	var root := Node3D.new()
	root.name = key.to_pascal_case()
	root.set_script(scr)
	root.set("location_id", loc_id)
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
	return err == OK and serr == OK


func _own(node: Node, owner: Node) -> void:
	for c in node.get_children():
		c.owner = owner
		_own(c, owner)
