extends SceneTree
## 只烘焙学校 1 楼 9 张分区地图（v1.1 重建版）-> res://scenes/maps/school_1f_<zone>.tscn
## 用法：godot --headless --path . --script res://tools/bake_school_zones.gd
## 说明：只处理 SchoolZoneStage 的 9 个分区，不触碰 tools/bake_maps.gd 的其它地图（避免覆盖已提交场景）。

const OUT_DIR := "res://scenes/maps/"
const STAGE_SCRIPT := "res://scripts/stages/school_zone_stage.gd"
const ZONES := ["southmost", "south", "mid", "office", "north", "east_upper", "east_lower", "clubs", "garden"]


func _initialize() -> void:
	_run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var scr: Script = load(STAGE_SCRIPT)
	if scr == null:
		print("SCHOOL_BAKE_FAIL load script ", STAGE_SCRIPT)
		quit()
		return
	var ok := 0
	for z in ZONES:
		if await _bake("school_1f_" + str(z), str(z), scr):
			ok += 1
	print("SCHOOL_BAKE_DONE ok=", ok, "/", ZONES.size())
	quit()


func _bake(key: String, zone: String, scr: Script) -> bool:
	var root := Node3D.new()
	root.name = key.to_pascal_case()
	root.set_script(scr)
	root.set("zone", zone)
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
