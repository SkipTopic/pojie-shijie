extends SceneTree
## 把校园地图（静态烘焙场景）导出成干净 GLB（只保留可见 MeshInstance3D 几何，去掉碰撞/障碍/脚本/灯光/标签/运行期 NPC）
## 用法：godot --headless --path . --script res://tools/export_school_maps_blender.gd -- --out="模型接口/glb"
## 之后用 tools/glb_to_blend.py 在 Blender 里批量转成 .blend

const MAPS := [
	"classroom", "classroom_clean", "clubroom", "school_corridor",
	"school_1f_clubs", "school_1f_east_lower", "school_1f_east_upper",
	"school_1f_garden", "school_1f_mid", "school_1f_north",
	"school_1f_office", "school_1f_south", "school_1f_southmost",
	"school_walk", "school_gate", "school_office",
	"old_school", "old_school_basement",
]


func _init() -> void:
	var out_rel := "模型接口/glb"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_rel = a.substr(6)
	var out_abs := ProjectSettings.globalize_path("res://" + out_rel.strip_edges().trim_suffix("/"))
	var derr := DirAccess.make_dir_recursive_absolute(out_abs)
	if derr != OK and not DirAccess.dir_exists_absolute(out_abs):
		push_error("export: cannot create out dir " + out_abs)
		quit(1)
		return
	var total := 0
	for map_name in MAPS:
		var src_path := "res://scenes/maps/%s.tscn" % map_name
		if not ResourceLoader.exists(src_path):
			push_warning("export: missing map " + map_name)
			continue
		var ps := load(src_path) as PackedScene
		if ps == null:
			push_warning("export: cannot load " + src_path)
			continue
		var src := ps.instantiate()
		if src == null:
			push_warning("export: cannot instantiate " + map_name)
			continue
		var clean := Node3D.new()
		clean.name = map_name
		_clone_visual(src, clean)
		var mesh_count := _count_meshes(clean)
		var out_path := out_abs.path_join(map_name + ".glb")
		var gltf := GLTFDocument.new()
		var state := GLTFState.new()
		var err := gltf.append_from_scene(clean, state)
		if err == OK:
			err = gltf.write_to_filesystem(state, out_path)
		if err != OK:
			push_error("export: GLB failed %s err=%s" % [map_name, str(err)])
		else:
			print("EXPORT_GLB %s meshes=%d -> %s" % [map_name, mesh_count, out_path])
			total += 1
		clean.free()
		src.free()
	print("EXPORT_GLB_DONE maps=%d out=%s" % [total, out_abs])
	quit(0 if total == len(MAPS) else 1)


func _is_collision_like(n: Node) -> bool:
	if n is CollisionObject3D or n is CollisionShape3D or n is CollisionPolygon3D:
		return true
	var nm := str(n.name).to_lower()
	return nm.contains("collision") or nm.contains("obstacle") or nm.contains("hitbox") or nm.contains("trigger")


func _has_visual(n: Node) -> bool:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and not _is_collision_like(n):
		return true
	for c in n.get_children():
		if _has_visual(c):
			return true
	return false


func _clone_visual(src: Node, dst: Node3D) -> void:
	for ch in src.get_children():
		if _is_collision_like(ch):
			continue
		if ch is MeshInstance3D:
			var mi := ch as MeshInstance3D
			if mi.mesh == null or not mi.visible:
				continue   # 隐藏的运行时特效/机关不导出（也避免 glTF 写入 KHR_node_visibility）
			var c := MeshInstance3D.new()
			c.name = ch.name
			c.mesh = mi.mesh
			c.material_override = mi.material_override
			c.transform = mi.transform
			c.visible = true
			for i in mi.get_surface_override_material_count():
				c.set_surface_override_material(i, mi.get_surface_override_material(i))
			dst.add_child(c)
		elif ch is Node3D and _has_visual(ch):
			var g := Node3D.new()
			g.name = ch.name
			g.transform = (ch as Node3D).transform
			dst.add_child(g)
			_clone_visual(ch, g)


func _count_meshes(n: Node) -> int:
	var cnt := 1 if n is MeshInstance3D else 0
	for c in n.get_children():
		cnt += _count_meshes(c)
	return cnt
