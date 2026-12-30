# -*- coding: utf-8 -*-
"""render_preview.py — 通过 Blender（blender-mcp 桥接）导入已导出的 GLB 并用 Cycles 渲染验收图。
  render_theme(tid, out_path, res=[800,450], samples=12)
  render_town(out_path, res=[800,450], samples=12)
依赖：bpy 桥接内的 dgeokit（clean_scene / col_lin）与 dungeon_themes.PALETTES。
"""
import os
import math
import bpy
import dgeokit as K
from dungeon_themes import PALETTES, THEME_ORDER

PROJECT = "C:/Users/admin/Desktop/破裂的世界"
DUNGEON = PROJECT + "/assets/models/dungeon"
PROPS = PROJECT + "/assets/models/props"


# ------------------------------------------------------------------ 基础
def _setup_render(res, samples):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = int(samples)
    sc.cycles.use_denoising = True
    try:
        sc.cycles.max_bounces = 3
        sc.cycles.diffuse_bounces = 2
        sc.cycles.glossy_bounces = 2
        sc.cycles.transmission_bounces = 2
        sc.cycles.transparent_max_bounces = 2
    except Exception:
        pass
    sc.render.resolution_x = int(res[0])
    sc.render.resolution_y = int(res[1])
    sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGB"
    sc.render.image_settings.color_depth = "8"
    sc.render.film_transparent = False
    try:
        sc.view_settings.view_transform = "AgX"
        sc.view_settings.look = "AgX - Medium High Contrast"
    except Exception:
        pass
    sc.view_settings.exposure = 0.65
    sc.view_settings.gamma = 1.0
    return sc


def _world(color, strength):
    w = bpy.data.worlds.new("PreviewWorld")
    w.use_nodes = True
    nt = w.node_tree
    bg = None
    if nt is not None:
        for n in nt.nodes:
            if n.type == "BACKGROUND":
                bg = n
                break
    if bg is None:
        if nt is None:
            w.use_nodes = True
            nt = w.node_tree
        bg = nt.nodes.new("ShaderNodeBackground")
        out = None
        for n in nt.nodes:
            if n.type == "OUTPUT_WORLD":
                out = n
                break
        if out is None:
            out = nt.nodes.new("ShaderNodeOutputWorld")
        nt.links.new(bg.outputs[0], out.inputs[0])
    bg.inputs[0].default_value = K.col_lin(color)
    bg.inputs[1].default_value = strength
    bpy.context.scene.world = w


def _sun(name, from_pos, energy, color, angle=0.12):
    ld = bpy.data.lights.new(name, "SUN")
    ld.energy = energy
    ld.color = color
    ld.angle = angle
    ob = bpy.data.objects.new(name, ld)
    bpy.context.scene.collection.objects.link(ob)
    d = (-__import__("mathutils").Vector(from_pos)).normalized()
    ob.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    return ob


def _point(name, pos, color, energy, radius=0.35):
    ld = bpy.data.lights.new(name, "POINT")
    ld.energy = energy
    ld.color = color
    ld.shadow_soft_size = radius
    ob = bpy.data.objects.new(name, ld)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = pos
    return ob


def _area(name, pos, target, color, energy, size=6.0):
    from mathutils import Vector
    ld = bpy.data.lights.new(name, "AREA")
    ld.energy = energy
    ld.color = color
    ld.size = size
    ob = bpy.data.objects.new(name, ld)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = pos
    d = (Vector(target) - Vector(pos)).normalized()
    ob.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    return ob


def _import(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    roots = [o for o in new if o.parent is None]
    return new, roots


def _place(roots, pos=(0.0, 0.0, 0.0), rot_z=0.0, scale=(1.0, 1.0, 1.0)):
    from mathutils import Matrix, Euler
    M = Matrix.Translation(pos) @ Euler((0.0, 0.0, rot_z), "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
    for r in roots:
        r.matrix_world = M @ r.matrix_world


def _camera(pos, target, lens=32.0, ortho=None):
    from mathutils import Vector
    cd = bpy.data.cameras.new("PreviewCam")
    cam = bpy.data.objects.new("PreviewCam", cd)
    bpy.context.scene.collection.objects.link(cam)
    if ortho is not None:
        cd.type = "ORTHO"
        cd.ortho_scale = ortho
    else:
        cd.lens = lens
    cd.clip_start = 0.05
    cd.clip_end = 200.0
    cam.location = pos
    d = (Vector(target) - Vector(pos)).normalized()
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = cam
    return cam


def _plane(name, size, z, color, rough=0.9):
    bpy.ops.mesh.primitive_plane_add(size=1.0, location=(0.0, 0.0, z))
    ob = bpy.context.active_object
    ob.name = name
    ob.scale = (size[0], size[1], 1.0)
    mat = K.make_material(name + "_mat", {"color": color, "rough": rough})
    ob.data.materials.append(mat)
    return ob


def _render(sc, out_path):
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    sc.render.filepath = out_path
    bpy.ops.render.render(write_still=True)
    return os.path.exists(out_path) and os.path.getsize(out_path)


def _prop_names(tid):
    return sorted([f[:-4] for f in os.listdir(DUNGEON + "/" + tid) if f.startswith("prop_") and f.endswith(".glb")])


# ------------------------------------------------------------------ 主题验收图
def render_theme(tid, out_path, res=(800, 450), samples=12):
    K.clean_scene()
    sc = _setup_render(res, samples)
    pal = PALETTES[tid]
    accent = pal["accent"]
    trim = pal["trim"]
    bg = pal["bg"]
    _world(K.mix(bg, pal["fog"], 0.5), 0.75)

    # 地板 / 走廊 / 门框 / 墙
    _, r = _import(DUNGEON + "/%s/floor.glb" % tid)
    _place(r)
    _, r = _import(DUNGEON + "/%s/corridor.glb" % tid)
    _place(r, pos=(0.0, -7.5, 0.0))
    _, r = _import(DUNGEON + "/%s/door.glb" % tid)
    _place(r, pos=(0.0, -4.5, 0.0))
    # 北墙（13.6）+ 东西墙（9.4）+ 南墙两段（5.4）
    wall_path = DUNGEON + "/%s/wall.glb" % tid
    for pos, rz, lx in (((0.0, 4.7, 0.0), 0.0, 13.6), ((-4.1, -4.7, 0.0), 0.0, 5.4), ((4.1, -4.7, 0.0), 0.0, 5.4),
                        ((6.7, 0.0, 0.0), math.pi / 2, 9.4), ((-6.7, 0.0, 0.0), -math.pi / 2, 9.4)):
        _, r = _import(wall_path)
        _place(r, pos=pos, rot_z=rz, scale=(lx, 1.0, 1.0))
    # 5 个主题道具
    props = _prop_names(tid)
    slots = [(-4.55, -2.55, 0.28), (-2.95, 2.65, -0.18), (2.90, 2.60, 0.20), (4.65, -2.45, -0.30), (0.15, 3.45, 0.0)]
    for i, name in enumerate(props[:5]):
        _, r = _import(DUNGEON + "/%s/%s.glb" % (tid, name))
        x, y, rz = slots[i]
        _place(r, pos=(x, y, 0.0), rot_z=rz)
    # 走廊尽头暗色背景板 + 房间地面下垫底
    _plane("Backdrop", (60.0, 60.0), -0.135, K.darken(pal["fog"], 0.35), 0.95)

    # 灯光：主光 + 补光 + 主题光
    _sun("Key", (5.5, -7.0, 10.5), 2.6, (0.86, 0.92, 1.0), 0.25)
    _sun("Fill", (-6.0, 5.0, 8.0), 0.9, K.lighten(accent, 0.55), 0.4)
    _area("TopFill", (0.0, -2.5, 8.5), (0.0, -0.6, 0.0), K.lighten(trim, 0.35), 520.0, 9.0)
    for px, py, pw in ((-4.0, -1.8, 160.0), (4.2, 2.0, 150.0), (0.0, -6.8, 100.0)):
        _point("Accent_%d" % int(px * 10), (px, py, 2.35), accent, pw, 0.5)

    # 相机（近似游戏 61° 俯视、从南向北看）
    _camera((0.0, -11.4, 12.0), (0.0, -0.65, 0.55), lens=31.0)
    size = _render(sc, out_path)
    return {"ok": bool(size), "bytes": int(size or 0), "out": out_path, "theme": tid}


# ------------------------------------------------------------------ 城镇道具验收图
def render_town(out_path, res=(800, 450), samples=12, closeup=False):
    K.clean_scene()
    sc = _setup_render(res, samples)
    _world((0.62, 0.72, 0.84), 0.85)
    # 广场地面
    _plane("Plaza", (22.0, 14.0), 0.0, (0.56, 0.52, 0.46), 0.92)
    # 远处矮墙 + 两根挂横幅的杆（只用于预览场景，不导出）
    if not closeup:
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.4, 2.95, 0.45))
        wall = bpy.context.active_object
        wall.scale = (15.0, 0.35, 0.9)
        wall.data.materials.append(K.make_material("TownWall", {"color": (0.58, 0.53, 0.46), "rough": 0.9}))
        for px in (-2.75, 3.55):
            bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.055, depth=2.45, location=(px, 2.35, 1.225))
            pole = bpy.context.active_object
            pole.data.materials.append(K.make_material("Pole", {"color": (0.30, 0.26, 0.22), "rough": 0.6}))
    # 三个道具
    if not closeup:
        _, r = _import(PROPS + "/ring_toss_stall.glb")
        _place(r, pos=(-1.75, 0.25, 0.0), rot_z=0.10)
        _, r = _import(PROPS + "/park_cat.glb")
        _place(r, pos=(1.32, -1.05, 0.0), rot_z=0.20)
        _, r = _import(PROPS + "/expo_banner.glb")
        _place(r, pos=(0.35, 2.22, 1.14))
    else:
        _, r = _import(PROPS + "/park_cat.glb")
        _place(r, pos=(0.0, 0.0, 0.0), rot_z=0.15)
    _sun("TownKey", (6.0, -8.0, 9.5), 2.5, (1.0, 0.95, 0.84), 0.2)
    _sun("TownFill", (-7.0, 4.0, 6.0), 0.7, (0.78, 0.86, 1.0), 0.5)
    _area("TownTop", (0.0, -1.0, 8.0), (0.0, 0.0, 0.6), (1.0, 0.94, 0.84), 240.0, 9.0)
    if closeup:
        _camera((0.15, -2.25, 1.78), (0.0, -0.05, 0.22), lens=42.0)
    else:
        _camera((0.0, -6.3, 3.45), (0.05, 0.55, 0.96), lens=33.0)
    size = _render(sc, out_path)
    return {"ok": bool(size), "bytes": int(size or 0), "out": out_path}


# ------------------------------------------------------------------ 共享交互道具验收图
def render_shared(out_path, res=(800, 450), samples=12):
    K.clean_scene()
    sc = _setup_render(res, samples)
    _world((0.05, 0.07, 0.12), 0.8)
    _plane("SharedFloor", (34.0, 24.0), -0.01, (0.15, 0.18, 0.26), 0.9)
    layout = [
        ("boss_dais", (-7.2, 3.4, 0.0), 0.0),
        ("shop_stall", (-1.0, 3.9, 0.0), 0.0),
        ("portal_next", (3.1, 3.3, 0.0), 0.0),
        ("portal_return", (7.1, 3.3, 0.0), 0.0),
        ("mirror_spring", (-6.9, -2.0, 0.0), 0.0),
        ("portal_rift", (-2.7, -1.7, 0.0), 0.2),
        ("chest", (0.9, -1.25, 0.0), 0.25),
        ("rift_crystal", (3.1, -1.6, 0.0), 0.0),
    ]
    for name, pos, rz in layout:
        _, r = _import(DUNGEON + "/shared/" + name + ".glb")
        _place(r, pos=pos, rot_z=rz)
    _sun("SKey", (7.0, -9.0, 11.0), 2.4, (0.88, 0.93, 1.0), 0.25)
    _sun("SFill", (-7.0, 6.0, 8.0), 0.8, (0.72, 0.82, 1.0), 0.4)
    _area("STop", (0.0, 0.0, 10.0), (0.0, 0.0, 0.0), (0.86, 0.92, 1.0), 650.0, 12.0)
    for (px, py, col, pw) in ((-7.2, 3.4, (0.80, 0.48, 1.0), 110.0), (3.1, 3.3, (0.46, 0.84, 1.0), 110.0),
                              (-2.7, -1.7, (0.80, 0.48, 1.0), 110.0), (-6.9, -2.0, (0.46, 0.84, 1.0), 90.0)):
        _point("SP_%d" % int(px * 10), (px, py, 2.0), col, pw, 0.5)
    _camera((0.0, -13.2, 10.2), (0.0, 0.65, 0.85), lens=30.0)
    size = _render(sc, out_path)
    return {"ok": bool(size), "bytes": int(size or 0), "out": out_path}


# ------------------------------------------------------------------ 批量
def render_all_themes(out_dir=None, res=(800, 450), samples=12):
    out_dir = out_dir or (PROJECT + "/docs/reports")
    out = []
    for tid in THEME_ORDER:
        p = out_dir + "/v25_dungeon_blender_%s.png" % tid
        out.append(render_theme(tid, p, res, samples))
    return {"count": len(out), "rows": out}


def render_town_all(out_dir=None, res=(800, 450), samples=12):
    out_dir = out_dir or (PROJECT + "/docs/reports")
    a = render_town(out_dir + "/v25_props_blender_town.png", res, samples, closeup=False)
    b = render_town(out_dir + "/v25_props_blender_town_closeup.png", res, samples, closeup=True)
    return {"rows": [a, b]}
