extends SceneTree
## v1.2 定向重烘：只重烘镜中大厅（新增「镜界阶梯」入口），不触碰其它已烘地图。
## 用法：godot --headless --path . --script res://tools/bake_v12_maps.gd

const OUT_DIR := "res://scenes/maps/"
const MAPS := [
	["mirror_hall", "res://scripts/stages/mirror_hall_stage.gd", {}],
]


func _initialize() -> void:
	_run()


func _run() -> void:
	var ok := 0
	for m in MAPS:
		if await _bake(str(m[0]), str(m[1]), m[2]):
			ok += 1
	print("V12_BAKE_DONE ok=", ok, "/", MAPS.size())
	quit()


func _bake(key: String, script_path: String, props: Dictionary) -> bool:
	var scr: Script = load(script_path)
	if scr == null:
		print("V12_BAKE_FAIL load script ", script_path)
		return false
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
