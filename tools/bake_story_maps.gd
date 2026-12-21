extends SceneTree
## 只烘焙五卷剧情新增的 13 张地点地图 -> res://scenes/maps/<key>.tscn
## 用法：godot --headless --path . --script res://tools/bake_story_maps.gd
## 说明：只处理 StoryLocationStage 的 13 个地点，不触碰 tools/bake_maps.gd 的 21 张现有地图。
## 每个地点：设置 location_id + bake_skip_runtime=true 后加入场景树搭静态几何 -> 置 baked=true -> pack/save。

const OUT_DIR := "res://scenes/maps/"
const STAGE_SCRIPT := "res://scripts/stages/story_location_stage.gd"
const KEYS := [
	"car", "old_school", "old_school_basement", "hospital", "river_park", "graveyard",
	"qingshi_du", "repair_shop", "auditorium", "school_gate", "school_office",
	"street_shop", "mirror_lake",
]


func _initialize() -> void:
	_run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var scr: Script = load(STAGE_SCRIPT)
	if scr == null:
		print("STORY_BAKE_FAIL load script ", STAGE_SCRIPT)
		quit()
		return
	var ok := 0
	for key in KEYS:
		if await _bake(key, scr):
			ok += 1
	print("STORY_BAKE_DONE ok=", ok, "/", KEYS.size())
	quit()


func _bake(key: String, scr: Script) -> bool:
	var root := Node3D.new()
	root.name = key.to_pascal_case()
	root.set_script(scr)
	root.set("location_id", key)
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
