# -*- coding: utf-8 -*-
"""批量把 GLB 转成 Blender .blend（无碰撞体积；导入后清理任何名字含 collision/obstacle/hitbox 的对象）。
用法：blender --background --factory-startup --python tools/glb_to_blend.py -- <glb_dir> <out_dir>
"""
import glob
import os
import sys

import bpy

argv = sys.argv
args = argv[argv.index("--") + 1:] if "--" in argv else []
if len(args) < 2:
    raise SystemExit("usage: blender --background --factory-startup --python tools/glb_to_blend.py -- <glb_dir> <out_dir>")
glb_dir = os.path.abspath(args[0])
out_dir = os.path.abspath(args[1])
os.makedirs(out_dir, exist_ok=True)
files = sorted(glob.glob(os.path.join(glb_dir, "*.glb")))
if not files:
    raise SystemExit("no glb files in " + glb_dir)
for glb in files:
    name = os.path.splitext(os.path.basename(glb))[0]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=glb)
    removed = 0
    for obj in list(bpy.data.objects):
        low = obj.name.lower()
        if any(k in low for k in ("collision", "obstacle", "hitbox", "trigger")):
            bpy.data.objects.remove(obj, do_unlink=True)
            removed += 1
    # 只保留网格对象（如果导入产生空物体/相机/灯也一并移除，保持地图干净）
    for obj in list(bpy.data.objects):
        if obj.type != "MESH":
            bpy.data.objects.remove(obj, do_unlink=True)
    out_path = os.path.join(out_dir, name + ".blend")
    bpy.ops.wm.save_as_mainfile(filepath=out_path)
    mesh_count = sum(1 for o in bpy.data.objects if o.type == "MESH")
    print("BLEND_SAVED %s meshes=%d removed_collision=%d -> %s" % (name, mesh_count, removed, out_path))
print("BLEND_DONE files=%d" % len(files))
