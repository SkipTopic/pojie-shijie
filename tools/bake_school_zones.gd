extends SceneTree
## 只烘焙校园相关地图（v1.9 校园重设计）：
##   - 学校 1 楼 9 张分区地图 scenes/maps/school_1f_<zone>.tscn（SchoolZoneStage）
##   - 3 张室内场景 scenes/maps/classroom.tscn / classroom_clean.tscn / clubroom.tscn
## 用法：godot --headless --path . --script res://tools/bake_school_zones.gd
## 说明：不触碰 home / mirror_* / lab_* / rift_* / story 等其它场景（避免覆盖已提交场景）。

const OUT_DIR := "res://scenes/maps/"
const STAGE_SCRIPT := "res://scripts/stages/school_zone_stage.gd"
const ZONES := ["southmost", "south", "mid", "office", "north", "east_upper", "east_lower", "clubs", "garden"]
const ROOM_MAPS := [
	["classroom", "res://scripts/stages/classroom_stage.gd", {"phase": "class"}],
	["classroom_clean", "res://scripts/stages/classroom_clean_stage.gd", {}],
	["clubroom", "res://scripts/stages/clubroom_stage.gd", {}],
]


func _initialize() -> void:
	_run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var ok := 0
	var total := 0
	var scr: Script = load(STAGE_SCRIPT)
	if scr == null:
		print("SCHOOL_BAKE_FAIL load script ", STAGE_SCRIPT)
		quit()
		return
	for z in ZONES:
		total += 1
		if await _bake_script("school_1f_" + str(z), scr, {"zone": str(z)}):
			ok += 1
	for m in ROOM_MAPS:
		total += 1
		var rscr: Script = load(str(m[1]))
		if rscr == null:
			print("SCHOOL_BAKE_FAIL load script ", m[1])
			continue
		if await _bake_script(str(m[0]), rscr, m[2]):
			ok += 1
	print("SCHOOL_BAKE_DONE ok=", ok, "/", total)
	quit()


func _bake_script(key: String, scr: Script, props: Dictionary) -> bool:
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
	return err == OK and serr == OK


func _own(node: Node, owner: Node) -> void:
	for c in node.get_children():
		c.owner = owner
		_own(c, owner)
