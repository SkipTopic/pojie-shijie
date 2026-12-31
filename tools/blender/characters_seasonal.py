# -*- coding: utf-8 -*-
"""《破裂的世界》v2.6 季节服装建模（夏装 6-10 月 / 冬装 11-5 月）。

在运行中的 Blender（blender-mcp 桥接 127.0.0.1:9876）内通过 importlib 调用：
  generate(ids=None, seasons=("summer","winter"))        生成 54 个 GLB 到 assets/models/characters/
  validate_all(out_json=None, ids=None)                  bpy.ops.import_scene.gltf 重新导入校验
  render_group(group, season, out_path, ids)             Cycles CPU 渲染验收对比图
结构与坐标完全沿用 tools/gen_models.py / gen_town_npc_glb.py / gen_lu_zhao_glb.py /
gen_man_in_black_glb.py：脚底 z=0、面朝 -Y、原点在脚底中心、关节层级
Hips → Head / ArmL→ForeL / ArmR→ForeR / LegL / LegR（空物体枢轴位置与基础模型一致）。
纯色 Principled BSDF 材质（rough 0.95 / metal 0），无贴图；每个 GLB 300-800 三角面。
不修改任何现有基础 GLB，也不触碰 .gd/.tscn/data。
"""
import bpy
import math
import os
import json
import time

ROOT = "C:/Users/admin/Desktop/破裂的世界"
OUT_DIR = ROOT + "/assets/models/characters"
REPORTS_DIR = ROOT + "/docs/reports"

# ---------------------------------------------------------------- 基础工具

def srgb_to_linear(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hexlin(h):
    h = h.lstrip("#")
    return tuple(srgb_to_linear(int(h[i:i + 2], 16)) for i in (0, 2, 4))


_MATS = {}
_MESHES = []
_SCN = None
_TAG = "S1_"


def _principled(m):
    for n in m.node_tree.nodes:
        if n.bl_idname == "ShaderNodeBsdfPrincipled":
            return n
    return None


def mat(hexcolor):
    key = hexcolor.upper()
    if key in _MATS:
        return _MATS[key]
    name = _TAG + key.lstrip("#")
    m = bpy.data.materials.get(name)
    if m is None:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        p = _principled(m)
        p.inputs["Base Color"].default_value = (*hexlin(hexcolor), 1.0)
        p.inputs["Roughness"].default_value = 0.95
        p.inputs["Metallic"].default_value = 0.0
    _MATS[key] = m
    return m


def new_mesh_obj(name, verts, faces, material):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    _SCN.collection.objects.link(obj)
    obj.data.materials.append(material)
    _MESHES.append(mesh)
    return obj


def box(name, center, size, material):
    w, d, h = size
    return frustum(name, center, (w, d), (w, d), h, material)


def frustum(name, center, bottom, top, height, material, rot=(0.0, 0.0, 0.0)):
    bw, bd = bottom
    tw, td = top
    hz = height / 2.0
    verts = [
        (-bw / 2, -bd / 2, -hz), (bw / 2, -bd / 2, -hz), (bw / 2, bd / 2, -hz), (-bw / 2, bd / 2, -hz),
        (-tw / 2, -td / 2, hz), (tw / 2, -td / 2, hz), (tw / 2, td / 2, hz), (-tw / 2, td / 2, hz),
    ]
    faces = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    obj = new_mesh_obj(name, verts, faces, material)
    obj.location = center
    obj.rotation_euler = (math.radians(rot[0]), math.radians(rot[1]), math.radians(rot[2]))
    return obj


def cone(name, center, r1, r2, depth, material, verts=8, rot=(0.0, 0.0, 0.0)):
    """同 primitive_cone_add（verts 边形、大小底、depth 高），旋转直接烘进顶点。"""
    n = verts
    r = (math.radians(rot[0]), math.radians(rot[1]), math.radians(rot[2]))
    cr, sr = math.cos(r[0]), math.sin(r[0])
    cp, sp = math.cos(r[1]), math.sin(r[1])
    cy, sy = math.cos(r[2]), math.sin(r[2])

    def rotp(x, y, z):
        # Euler XYZ: Rz @ Ry @ Rx
        y, z = cr * y - sr * z, sr * y + cr * z
        x, z = cp * x + sp * z, -sp * x + cp * z
        x, y = cy * x - sy * y, sy * x + cy * y
        return (x, y, z)

    hz = depth / 2.0
    vv = []
    for i in range(n):
        a = 2 * math.pi * i / n
        vv.append(rotp(math.cos(a) * r1, math.sin(a) * r1, -hz))
    for i in range(n):
        a = 2 * math.pi * i / n
        vv.append(rotp(math.cos(a) * r2, math.sin(a) * r2, hz))
    faces = []
    for i in range(n):
        j = (i + 1) % n
        faces.append((i, j, n + j, n + i))
    faces.append(tuple(reversed(range(n))))
    faces.append(tuple(range(n, 2 * n)))
    obj = new_mesh_obj(name, vv, faces, material)
    obj.location = center
    return obj


def sphere(name, center, radius, material, segments=10, rings=6, scale=(1, 1, 1)):
    """同 primitive_uv_sphere_add（segments 经度段、ring_count 纬圈数）。"""
    S, R = segments, rings
    vv = []
    # north pole
    vv.append((0.0, 0.0, radius * scale[2]))
    for j in range(1, R):
        th = math.pi * j / R
        z = radius * math.cos(th)
        rr = radius * math.sin(th)
        for i in range(S):
            a = 2 * math.pi * i / S
            vv.append((rr * math.cos(a) * scale[0], rr * math.sin(a) * scale[1], z * scale[2]))
    vv.append((0.0, 0.0, -radius * scale[2]))
    south = len(vv) - 1
    faces = []
    ring0 = 1

    def ridx(j, i):
        return ring0 + (j - 1) * S + (i % S)

    for i in range(S):
        faces.append((0, ridx(1, i), ridx(1, i + 1)))
    for j in range(1, R - 1):
        for i in range(S):
            faces.append((ridx(j, i), ridx(j + 1, i), ridx(j + 1, i + 1), ridx(j, i + 1)))
    for i in range(S):
        faces.append((south, ridx(R - 1, i + 1), ridx(R - 1, i)))
    obj = new_mesh_obj(name, vv, faces, material)
    obj.location = center
    return obj


# 关节枢轴（base 1.755m 坐标系，与 gen_models.py JOINT_* 完全一致）
JOINT_HIPS = (0.0, 0.0, 0.90)
JOINT_LEG_L = (-0.0975, 0.0, 0.90)
JOINT_LEG_R = (0.0975, 0.0, 0.90)
JOINT_ARM_L = (-0.215, 0.0, 1.42)
JOINT_ARM_R = (0.215, 0.0, 1.42)
JOINT_FORE_L = (-0.222, 0.0, 1.14)
JOINT_FORE_R = (0.222, 0.0, 1.14)
JOINT_HEAD = (0.0, 0.0, 1.47)

# 盒子风格角色（1.70 归一化坐标）关节基准（base 1.755）
K17 = 1.755 / 1.70
J0 = {
    "hips": (0.0, 0.0, 0.90),
    "head": (0.0, 0.0, 1.47),
    "arm_l": (-0.215, 0.0, 1.42),
    "arm_r": (0.215, 0.0, 1.42),
    "fore_l": (-0.222, 0.0, 1.14),
    "fore_r": (0.222, 0.0, 1.14),
    "leg_l": (-0.0975, 0.0, 0.90),
    "leg_r": (0.0975, 0.0, 0.90),
}


def _bp(joint, local, size):
    """gen_*_npc_glb.py 的 gltf 局部坐标（x, y_up, z_front；1.70 归一化）→ Blender base-1.755 中心/尺寸。"""
    center = (joint[0] + local[0] * K17, joint[1] - local[2] * K17, joint[2] + local[1] * K17)
    sz = (size[0] * K17, size[2] * K17, size[1] * K17)
    return center, sz


C_SKIN = "#e6b88f"
C_EYE = "#1a1a20"
C_SHOE = "#1c1c22"

WHITE = "#eceae6"
WHITE2 = "#e8e8e4"
WHITE_SOCK = "#e8e6e0"
NAVY = "#23305c"
NAVY_D = "#1a2444"
PANTS_S = "#1c2439"
TIGHTS = "#2a2d33"
GOLD = "#d9a441"
WINE = "#a8323e"
ORANGE = "#e08a2e"


# ---------------------------------------------------------------- 场景管理

def _open_scene(name):
    global _SCN
    for o in list(bpy.context.selected_objects):
        try:
            o.select_set(False)
        except Exception:
            pass
    old = bpy.data.scenes.get(name)
    if old is not None:
        for o in list(old.objects):
            bpy.data.objects.remove(o, do_unlink=True)
        bpy.data.scenes.remove(old)
    scn = bpy.data.scenes.new(name)
    bpy.context.window.scene = scn
    bpy.context.view_layer.update()
    _SCN = scn
    return scn


def _clear_scene_objects(scn):
    for o in list(scn.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for m in list(_MESHES):
        try:
            bpy.data.meshes.remove(m)
        except Exception:
            pass
    del _MESHES[:]
    _purge_orphans()


def _purge_orphans():
    for m in list(bpy.data.meshes):
        if m.users == 0:
            try:
                bpy.data.meshes.remove(m)
            except Exception:
                pass
    for m in list(bpy.data.materials):
        if m.users == 0:
            try:
                bpy.data.materials.remove(m)
            except Exception:
                pass
    for c in list(bpy.data.curves):
        if c.users == 0:
            try:
                bpy.data.curves.remove(c)
            except Exception:
                pass
    for l in list(bpy.data.lights):
        if l.users == 0 and l.name.startswith(_TAG):
            try:
                bpy.data.lights.remove(l)
            except Exception:
                pass
    for c in list(bpy.data.cameras):
        if c.users == 0 and c.name.startswith(_TAG):
            try:
                bpy.data.cameras.remove(c)
            except Exception:
                pass
    for w in list(bpy.data.worlds):
        if w.users == 0 and w.name.startswith(_TAG):
            try:
                bpy.data.worlds.remove(w)
            except Exception:
                pass
    # glTF 导入器每轮会新建一个 "Scene.NNN" 场景：删掉无对象的
    win_scene = bpy.context.window.scene if bpy.context.window else None
    for s in list(bpy.data.scenes):
        if s is win_scene:
            continue
        if len(s.objects) == 0 and (s.name.startswith("Scene.") or s.name.startswith(_TAG)):
            try:
                bpy.data.scenes.remove(s)
            except Exception:
                pass
    for c in list(bpy.data.collections):
        if len(c.objects) == 0 and len(c.children) == 0:
            try:
                bpy.data.collections.remove(c)
            except Exception:
                pass


def _close_scene(scn):
    global _SCN
    if scn is None:
        return
    try:
        for o in list(scn.objects):
            bpy.data.objects.remove(o, do_unlink=True)
    except Exception:
        pass
    target = None
    for s in bpy.data.scenes:
        if s is not scn and s.name == "Scene":
            target = s
            break
    if target is None:
        for s in bpy.data.scenes:
            if s is not scn and len(s.objects) > 0:
                target = s
                break
    if target is None:
        for s in bpy.data.scenes:
            if s is not scn:
                target = s
                break
    if target is not None:
        try:
            bpy.context.window.scene = target
        except Exception:
            pass
    try:
        bpy.data.scenes.remove(scn)
    except Exception:
        pass
    for m in list(_MESHES):
        try:
            bpy.data.meshes.remove(m)
        except Exception:
            pass
    del _MESHES[:]
    _MATS.clear()
    _purge_orphans()
    _SCN = None


def _pre_clean():
    """清理之前异常中断可能残留的 S1_ 场景与无用户数据块。"""
    for scn in list(bpy.data.scenes):
        if scn.name in ("S1_GEN", "S1_VAL", "S1_RENDER"):
            for o in list(scn.objects):
                bpy.data.objects.remove(o, do_unlink=True)
            bpy.data.scenes.remove(scn)
    _purge_orphans()


# ---------------------------------------------------------------- 导出（同 gen_models.export_rig）

def export_rig(scn, groups, scale, name, path):
    def mk_empty(nm, parent, local):
        e = bpy.data.objects.new(nm, None)
        e.empty_display_size = 0.04
        scn.collection.objects.link(e)
        if parent is not None:
            from mathutils import Matrix
            e.parent = parent
            e.matrix_parent_inverse = Matrix.Identity(4)
        e.location = local
        return e

    def sp(p):
        return (p[0] * scale, p[1] * scale, p[2] * scale)

    hips_p = sp(JOINT_HIPS)
    hips = mk_empty("Hips", None, hips_p)
    joints = {"hips": (hips, hips_p)}
    joints["leg_l"] = (mk_empty("LegL", hips, sp((JOINT_LEG_L[0], 0.0, JOINT_LEG_L[2] - JOINT_HIPS[2]))), sp(JOINT_LEG_L))
    joints["leg_r"] = (mk_empty("LegR", hips, sp((JOINT_LEG_R[0], 0.0, JOINT_LEG_R[2] - JOINT_HIPS[2]))), sp(JOINT_LEG_R))
    joints["head"] = (mk_empty("Head", hips, sp((0.0, 0.0, JOINT_HEAD[2] - JOINT_HIPS[2]))), sp(JOINT_HEAD))
    arm_l = mk_empty("ArmL", hips, sp((JOINT_ARM_L[0], 0.0, JOINT_ARM_L[2] - JOINT_HIPS[2])))
    arm_r = mk_empty("ArmR", hips, sp((JOINT_ARM_R[0], 0.0, JOINT_ARM_R[2] - JOINT_HIPS[2])))
    joints["arm_l"] = (arm_l, sp(JOINT_ARM_L))
    joints["arm_r"] = (arm_r, sp(JOINT_ARM_R))
    joints["fore_l"] = (mk_empty("ForeL", arm_l, sp((JOINT_FORE_L[0] - JOINT_ARM_L[0], 0.0, JOINT_FORE_L[2] - JOINT_ARM_L[2]))), sp(JOINT_FORE_L))
    joints["fore_r"] = (mk_empty("ForeR", arm_r, sp((JOINT_FORE_R[0] - JOINT_ARM_R[0], 0.0, JOINT_FORE_R[2] - JOINT_ARM_R[2]))), sp(JOINT_FORE_R))

    all_objs = [j[0] for j in joints.values()]
    tris = 0
    for key, parts in groups.items():
        empty, jp = joints[key]
        for o in parts:
            o.parent = empty
            from mathutils import Matrix
            o.matrix_parent_inverse = Matrix.Identity(4)
            o.location = (o.location.x - jp[0], o.location.y - jp[1], o.location.z - jp[2])
            all_objs.append(o)
            tris += sum(len(p.vertices) - 2 for p in o.data.polygons)

    bpy.ops.object.select_all(action="DESELECT")
    for o in all_objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = hips
    import logging
    lvl = logging.getLogger().level
    logging.getLogger().setLevel(logging.WARNING)
    try:
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True)
    finally:
        logging.getLogger().setLevel(lvl)
    return tris


# ================================================================ 规格：15 个 gen_models 风格角色

def _student_boy_seasons(scarf="#9aa3ad", scarf_d="#7d8690"):
    summer = dict(
        top=WHITE, sleeve_cuff=NAVY, collar=NAVY, placket="#d7d8d3",
        buttons=[1.34, 1.24, 1.14], button_color=NAVY,
        shoulder_trim=NAVY, emblem=GOLD, pants=PANTS_S,
    )
    winter = dict(
        top=NAVY, wrist_cuff=NAVY_D, collar=WHITE,
        strip=dict(color=WHITE, z=1.20, h=0.32, w=0.06),
        hem=(NAVY_D, 0.87, (0.385, 0.24), (0.325, 0.20), 0.22),
        back_collar=NAVY_D, scarf=scarf, scarf_dark=scarf_d,
        emblem=GOLD, pants=NAVY_D,
    )
    return summer, winter


def _student_girl_seasons(skirt_color, bow_color, scarf, scarf_d, ribbon=False):
    summer = dict(
        top=WHITE, sleeve_cuff=NAVY, collar=NAVY, skirt_color=skirt_color,
        legs_lower=WHITE_SOCK, legs_upper=C_SKIN,
        bow=bow_color, placket="#d7d8d3", buttons=[1.20, 1.06], button_color=NAVY,
        shoulder_trim=NAVY, emblem=GOLD, pants="#141418",
    )
    winter = dict(
        top=NAVY, wrist_cuff=NAVY_D, collar=WHITE, skirt_color=skirt_color,
        legs_lower=TIGHTS, legs_upper=TIGHTS, bow=bow_color,
        hem=(NAVY_D, 0.88, (0.385, 0.245), (0.325, 0.20), 0.14),
        back_collar=NAVY_D, scarf=scarf, scarf_dark=scarf_d, emblem=GOLD,
    )
    return summer, winter


def _lab_seasons(scarf, scarf_d, accent="#c4c9cc", strip_color="#22304a"):
    summer = dict(
        top="#eef0ee", sleeve_cuff=accent, collar="#dfe3e6", strip=dict(color=strip_color, z=1.16, h=0.44, w=0.085),
        labcoat=True, lab_pocket=accent, pants="#2a2d33",
    )
    winter = dict(
        top="#e8e8e4", wrist_cuff=accent, collar="#dfe3e6", strip=dict(color=strip_color, z=1.16, h=0.44, w=0.085),
        labcoat=True, lab_pocket=accent, scarf=scarf, scarf_dark=scarf_d, back_collar=accent, pants="#2a2d33",
    )
    return summer, winter


def _add(spec, key, value):
    spec[key] = value
    return spec


def _gm(id, height, hair, hair_style, summer, winter, **kw):
    d = dict(id=id, style="gm", height=height, hair=hair, hair_style=hair_style, summer=summer, winter=winter)
    d.update(kw)
    return d


def _make_gm_chars():
    chars = []
    # ---- 学生（7）
    s, w = _student_boy_seasons()
    chars.append(_gm("lin_zhou", 1.70, "#16161c", "short", s, w, backpack="#101014", shoe=C_SHOE))
    s, w = _student_boy_seasons()
    chars.append(_gm("student_a", 1.70, "#16161c", "short", s, w, shoe=C_SHOE))
    s, w = _student_boy_seasons(scarf="#a7b0ba", scarf_d="#88919c")
    chars.append(_gm("student_c", 1.66, "#2c2620", "messy", s, w, glasses="#2a2a2e", shoe=C_SHOE))

    s, w = _student_girl_seasons(NAVY_D, WINE, WINE, "#7d2029")
    chars.append(_gm("gu_qinglan", 1.72, "#16161c", "long", s, w, skirt=True, bow=WINE, shoe=C_SHOE))
    s, w = _student_girl_seasons(NAVY, ORANGE, ORANGE, "#b8681c")
    chars.append(_gm("xia_zhi", 1.58, "#6b4326", "twintails", s, w, skirt=True, bow=ORANGE, ribbon=ORANGE,
                     shoe="#e8e6e0"))
    s, w = _student_girl_seasons(NAVY_D, WINE, WINE, "#7d2029")
    chars.append(_gm("student_b", 1.60, "#6b4326", "long", s, w, skirt=True, bow=WINE, shoe="#e8e6e0"))

    # ---- 大人（lin_yue / su_qing / chen_li）
    summer = dict(
        top="#6f7478", sleeve_cuff="#5c6165", collar=WHITE2, placket="#5c6165", pocket="#5c6165",
        buttons=[1.22, 1.10], button_color=WHITE2, pants="#1c1c22",
    )
    winter = dict(
        top="#4a4d52", wrist_cuff="#33363c", collar=WHITE2,
        strip=dict(color=WHITE2, z=1.22, h=0.34, w=0.06),
        hem=("#33363c", 0.87, (0.385, 0.24), (0.33, 0.205), 0.22),
        back_collar="#33363c", scarf="#5c6a78", scarf_dark="#46525e", pants="#1c1c22",
    )
    chars.append(_gm("lin_yue", 1.78, "#16161c", "short", summer, winter, glasses="#141418", shoe=C_SHOE))

    summer = dict(
        top="#e6d3b4", sleeve_cuff="#c9b08a", collar="#f2eee4", placket="#c9b08a",
        buttons=[1.22, 1.08], button_color="#f2eee4", apron="#7a5a3c", pants="#7a5a3c",
    )
    winter = dict(
        top="#d8c3a5", wrist_cuff="#b89a78", collar="#f2eee4",
        strip=dict(color="#f2eee4", z=1.22, h=0.30, w=0.06),
        hem=("#b89a78", 0.87, (0.385, 0.24), (0.33, 0.205), 0.22),
        back_collar="#b89a78", scarf="#8a6a4a", scarf_dark="#6a4e34", apron="#7a5a3c", pants="#7a5a3c",
    )
    chars.append(_gm("su_qing", 1.62, "#16161c", "bun", summer, winter, apron="#7a5a3c", shoe="#5a3c26"))

    summer = dict(
        top="#d8e0e8", sleeve_cuff="#33363c", collar=WHITE2,
        strip=dict(color=WHITE2, z=1.16, h=0.44, w=0.085), tie="#23305c", pants="#2a2c32",
    )
    winter = dict(
        top="#33363c", wrist_cuff="#24272c", collar=WHITE2,
        strip=dict(color=WHITE2, z=1.16, h=0.44, w=0.085), tie="#23305c",
        hem=("#24272c", 0.87, (0.385, 0.24), (0.33, 0.205), 0.22),
        back_collar="#24272c", scarf="#4a5a6a", scarf_dark="#374554", pants="#2a2c32",
    )
    chars.append(_gm("chen_li", 1.74, "#16161c", "sidepart", summer, winter, glasses="#8a8d90",
                     book="#5a3c26", shoe=C_SHOE))

    # ---- 实验室（6）
    s, w = _lab_seasons("#3a4a66", "#2a3850", strip_color="#22304a")
    w["pants"] = s["pants"] = "#2a2d33"
    chars.append(_gm("zhong_huaiyuan", 1.68, "#a9adb0", "messy", s, w, glasses="#2a2a2e", shoe="#5a3c26"))

    s, w = _lab_seasons("#5a7a90", "#42606f", strip_color="#4a5a70")
    w["pants"] = s["pants"] = "#2f3340"
    chars.append(_gm("fang_lan", 1.64, "#16161c", "bun", s, w, glasses="#2a2a2e", badge="#4aa3c0", shoe="#5a3c26"))

    s, w = _lab_seasons("#4a6a8a", "#35536e", strip_color="#3a4a66")
    w["pants"] = s["pants"] = "#2a2d33"
    chars.append(_gm("gao_yuan", 1.76, "#2c2620", "sidepart", s, w, glasses="#8a8d90", badge="#4aa3c0",
                     shoe="#5a3c26"))

    s, w = _lab_seasons("#33456a", "#243356", strip_color="#2a3550")
    w["pants"] = s["pants"] = "#23262c"
    chars.append(_gm("xu_wen", 1.74, "#16161c", "short", s, w, badge="#d9a441", shoe=C_SHOE))

    s, w = _lab_seasons("#3a5a78", "#2a4660", strip_color="#3a5a78")
    w["pants"] = s["pants"] = "#2b2f38"
    chars.append(_gm("researcher_a", 1.72, "#2a2620", "short", s, w, glasses="#2a2a2e", badge="#4aa3c0",
                     shoe=C_SHOE))

    s, w = _lab_seasons("#7a5a6a", "#5c4050", accent="#cfc7cc", strip_color="#6a4a5c")
    s["collar"] = "#e2e0e2"
    w["collar"] = "#e2e0e2"
    w["pants"] = s["pants"] = "#30343c"
    chars.append(_gm("researcher_b", 1.60, "#6b4326", "long", s, w, badge="#4aa3c0", shoe="#5a3c26"))
    return chars


# ================================================================ 规格：10 个城镇 NPC（盒子风格）

TOWN_DEFS = {
    # 超市老板娘 王姐（围裙 + 发髻）
    "town_wang_jie": dict(
        height=1.60, jacket="#8a5a4a", jacket_dark="#6a4438", pants="#3a3038", hair="#2a2020",
        hair_style="bun", apron="#d8c8a8", shoe="#4a3626", skin="#e8c48f",
        summer=dict(top="#b07a6a", top_dark="#9a6455", collar=WHITE2, sleeve_cuff="#9a6455", placket="#9a6455",
                    buttons="#f2eee4", pocket=None, pants="#3a3038"),
        winter=dict(top="#8a5a4a", top_dark="#6a4438", collar=WHITE2, scarf="#e8d8b0", pants="#3a3038"),
    ),
    # 超市店员 小徐
    "town_xu_clerk": dict(
        height=1.70, jacket="#3a6a8a", jacket_dark="#2a5070", pants="#2a2e38", hair="#1c1c22",
        hair_style="short", shirt="#e8e8e4", shoe="#22242a", skin="#e8c48f",
        summer=dict(top="#5a8aaa", top_dark="#40708e", collar=WHITE2, sleeve_cuff="#2a5070", placket="#40708e",
                    buttons="#f2eee4", pocket="#40708e", pants="#2a2e38"),
        winter=dict(top="#3a6a8a", top_dark="#2a5070", collar=WHITE2, scarf="#e8e8e4", pants="#2a2e38"),
    ),
    # 广场面摊 老赵（围裙）
    "town_lao_zhao": dict(
        height=1.72, jacket="#d8d2c4", jacket_dark="#b8b2a4", pants="#2a2c34", hair="#3a3028",
        hair_style="short", apron="#5a6a8a", shoe="#2a2a2e", skin="#e8c48f",
        summer=dict(top="#e6dfd0", top_dark="#c8c0ae", collar="#f4f1e8", sleeve_cuff="#b8b2a4", placket="#c8c0ae",
                    buttons="#f4f1e8", pocket=None, pants="#2a2c34"),
        winter=dict(top="#d8d2c4", top_dark="#b8b2a4", collar="#f4f1e8", scarf="#5a6a8a", pants="#2a2c34"),
    ),
    # 广场下棋大爷（礼帽）
    "town_chess_grandpa": dict(
        height=1.64, jacket="#4a5a4a", jacket_dark="#364436", pants="#2a2c32", hair="#b8bcc4",
        hair_style="bald", hat=True, hat_color="#2a3038", shoe="#22242a", skin="#e8c48f",
        summer=dict(top="#6a7a6a", top_dark="#556555", collar=WHITE2, sleeve_cuff="#364436", placket="#556555",
                    buttons="#f2eee4", pocket="#556555", pants="#2a2c32"),
        winter=dict(top="#4a5a4a", top_dark="#364436", collar=WHITE2, scarf="#b8bcc4", pants="#2a2c32"),
    ),
    # 广场散步阿姨（长发）
    "town_walk_aunt": dict(
        height=1.58, jacket="#8a3a4a", jacket_dark="#6a2c3a", pants="#3a3640", hair="#2c2420",
        hair_style="long", shoe="#3a2e26", skin="#e8c48f",
        summer=dict(top="#b85a6a", top_dark="#9a4453", collar=WHITE2, sleeve_cuff="#6a2c3a", placket="#9a4453",
                    buttons="#f2eee4", pocket=None, pants="#3a3640"),
        winter=dict(top="#8a3a4a", top_dark="#6a2c3a", collar=WHITE2, scarf="#e8d8b0", pants="#3a3640"),
    ),
    # 广场带孙子的爷爷（眼镜）
    "town_grandpa_kid": dict(
        height=1.66, jacket="#7a8a9a", jacket_dark="#5a6a7a", pants="#3a3c44", hair="#c8ccd4",
        hair_style="short", glasses="#2a2a2e", shoe="#2a2a2e", skin="#e8c48f",
        summer=dict(top="#a8b4c0", top_dark="#8e9aa6", collar=WHITE2, sleeve_cuff="#5a6a7a", placket="#8e9aa6",
                    buttons="#f2eee4", pocket="#8e9aa6", pants="#3a3c44"),
        winter=dict(top="#7a8a9a", top_dark="#5a6a7a", collar=WHITE2, scarf="#e8d8b0", pants="#3a3c44"),
    ),
    # 公园钓鱼大爷（草帽）
    "town_fishing_grandpa": dict(
        height=1.62, jacket="#5a6a4a", jacket_dark="#46543a", pants="#3a3a3a", hair="#c0c4cc",
        hair_style="bald", hat=True, hat_color="#c8b078", shoe="#2a2a2e", skin="#e8c48f",
        summer=dict(top="#7a8a6a", top_dark="#637354", collar=WHITE2, sleeve_cuff="#46543a", placket="#637354",
                    buttons="#f2eee4", pocket="#637354", pants="#3a3a3a"),
        winter=dict(top="#5a6a4a", top_dark="#46543a", collar=WHITE2, scarf="#b8bcc4", pants="#3a3a3a"),
    ),
    # 公园放风筝的阿姨（长发 + 围巾）
    "town_kite_aunt": dict(
        height=1.60, jacket="#c87a3a", jacket_dark="#a8622c", pants="#3a3640", hair="#2c2420",
        hair_style="long", scarf="#e8d8b0", shoe="#4a3626", skin="#e8c48f",
        summer=dict(top="#e09a5a", top_dark="#c67e44", collar=WHITE2, sleeve_cuff="#a8622c", placket="#c67e44",
                    buttons="#f2eee4", pocket=None, pants="#3a3640", keep_head_scarf=False),
        winter=dict(top="#c87a3a", top_dark="#a8622c", collar=WHITE2, scarf="#e8d8b0", pants="#3a3640",
                    keep_head_scarf=True),
    ),
    # 公园晨跑大叔（夏装短裤）
    "town_jog_uncle": dict(
        height=1.74, jacket="#b84a3a", jacket_dark="#8a3428", pants="#2a303a", hair="#1c1c22",
        hair_style="short", shoe="#e8e6e0", skin="#e8c48f",
        summer=dict(top="#d05a48", top_dark="#b44536", collar=WHITE2, sleeve_cuff="#2a303a", placket="#b44536",
                    buttons="#f2eee4", pocket=None, pants="#2a303a", shorts=True),
        winter=dict(top="#b84a3a", top_dark="#8a3428", collar=WHITE2, scarf="#e8e8e4", pants="#2a303a"),
    ),
    # 菜市场刘婶（围裙 + 遮阳帽 + 发髻）
    "town_liu_shen": dict(
        height=1.57, jacket="#5a7a8a", jacket_dark="#44606e", pants="#3a3640", hair="#2a2020",
        hair_style="bun", apron="#8a6a4a", hat=True, hat_color="#d8c8a8", shoe="#3a2e26", skin="#e8c48f",
        summer=dict(top="#7a9aa8", top_dark="#62818f", collar=WHITE2, sleeve_cuff="#44606e", placket="#62818f",
                    buttons="#f2eee4", pocket=None, pants="#3a3640"),
        winter=dict(top="#5a7a8a", top_dark="#44606e", collar=WHITE2, scarf="#d8c8a8", pants="#3a3640"),
    ),
}


# ================================================================ 建模：gen_models 风格

def build_human_gm(spec, season):
    S = spec[season]
    g = {k: [] for k in ("hips", "head", "arm_l", "arm_r", "fore_l", "fore_r", "leg_l", "leg_r")}
    skin = mat(spec.get("skin", C_SKIN))
    eye = mat(C_EYE)
    hair = mat(spec["hair"])
    shoe = mat(spec.get("shoe", C_SHOE))
    is_skirt = spec.get("skirt", False)

    # ---- 腿
    for sx in (-1, 1):
        leg = g["leg_l"] if sx < 0 else g["leg_r"]
        leg.append(box("shoe", (sx * 0.09, -0.035, 0.04), (0.105, 0.25, 0.08), shoe))
        if is_skirt:
            leg.append(frustum("calf", (sx * 0.095, 0.0, 0.27), (0.085, 0.09), (0.11, 0.115), 0.40, mat(S["legs_lower"])))
            leg.append(frustum("thigh", (sx * 0.095, 0.0, 0.68), (0.115, 0.12), (0.14, 0.145), 0.46, mat(S["legs_upper"])))
        else:
            leg.append(frustum("calf", (sx * 0.095, 0.0, 0.27), (0.10, 0.105), (0.12, 0.125), 0.40, mat(S["pants"])))
            leg.append(frustum("thigh", (sx * 0.10, 0.0, 0.68), (0.125, 0.13), (0.15, 0.155), 0.44, mat(S["pants"])))

    # ---- 躯干与衣服
    hips = g["hips"]
    if is_skirt:
        hips.append(frustum("skirt", (0.0, 0.0, 0.84), (0.44, 0.36), (0.30, 0.20), 0.32, mat(S["skirt_color"])))
    if S.get("labcoat"):
        hips.append(frustum("coat_skirt", (0.0, 0.005, 0.72), (0.42, 0.28), (0.32, 0.20), 0.52, mat(S["top"])))
    if S.get("hem"):
        col, zc, bot, top, hh = S["hem"]
        hips.append(frustum("hem", (0.0, 0.0, zc), bot, top, hh, mat(col)))
    hips.append(frustum("torso", (0.0, 0.0, 1.15), (0.30, 0.18), (0.37, 0.20), 0.58, mat(S["top"])))
    hips.append(box("collar", (0.0, -0.096, 1.405), (0.11, 0.03, 0.075), mat(S["collar"])))
    if S.get("strip"):
        st = S["strip"]
        hips.append(box("shirt_strip", (0.0, -0.097, st.get("z", 1.16)), (st.get("w", 0.085), 0.025, st.get("h", 0.44)),
                        mat(st["color"])))
    if S.get("tie"):
        hips.append(box("tie", (0.0, -0.102, 1.26), (0.045, 0.02, 0.26), mat(S["tie"])))
    if S.get("bow"):
        bc = mat(S["bow"])
        hips.append(box("bow_c", (0.0, -0.105, 1.385), (0.055, 0.03, 0.05), bc))
        hips.append(box("bow_l", (-0.065, -0.102, 1.385), (0.075, 0.025, 0.055), bc))
        hips.append(box("bow_r", (0.065, -0.102, 1.385), (0.075, 0.025, 0.055), bc))
    if S.get("apron"):
        hips.append(box("apron", (0.0, -0.105, 0.93), (0.27, 0.02, 0.46), mat(S["apron"])))
    if S.get("placket"):
        hips.append(box("placket", (0.0, -0.096, S.get("placket_z", 1.22)), (0.028, 0.022, S.get("placket_h", 0.40)),
                        mat(S["placket"])))
    for i, bz in enumerate(S.get("buttons", [])):
        hips.append(box("button_%d" % i, (S.get("button_x", 0.0), -0.102, bz), (0.024, 0.022, 0.024),
                        mat(S["button_color"])))
    if S.get("pocket"):
        hips.append(box("pocket", S.get("pocket_pos", (-0.10, -0.099, 1.30)), (0.065, 0.02, 0.062), mat(S["pocket"])))
    if S.get("lab_pocket"):
        hips.append(box("lab_pocket", (-0.095, -0.116, 0.88), (0.075, 0.018, 0.07), mat(S["lab_pocket"])))
        for i, bz in enumerate(S.get("lab_buttons", [1.05, 0.93])):
            hips.append(box("lab_button_%d" % i, (0.062, -0.108, bz), (0.03, 0.02, 0.03), mat(S["lab_pocket"])))
    if S.get("emblem"):
        hips.append(box("emblem", (0.095, -0.102, 1.30), (0.05, 0.018, 0.055), mat(S["emblem"])))
    if S.get("shoulder_trim"):
        for sx in (-1, 1):
            hips.append(box("shoulder_trim", (sx * 0.12, 0.0, 1.437), (0.10, 0.205, 0.03), mat(S["shoulder_trim"])))
    if S.get("back_collar"):
        hips.append(box("back_collar", (0.0, 0.072, 1.505), (0.16, 0.055, 0.08), mat(S["back_collar"])))
    if S.get("scarf"):
        sc = mat(S["scarf"])
        sd = mat(S.get("scarf_dark", S["scarf"]))
        hips.append(box("scarf_wrap", (0.0, 0.0, 1.452), (0.20, 0.225, 0.085), sc))
        hips.append(box("scarf_tail_a", (0.062, -0.106, 1.30), (0.065, 0.03, 0.24), sc))
        hips.append(box("scarf_tail_b", (-0.065, -0.110, 1.33), (0.055, 0.028, 0.20), sd))
    if spec.get("backpack"):
        bp = mat(spec["backpack"])
        hips.append(box("backpack", (0.0, 0.175, 1.17), (0.27, 0.12, 0.36), bp))
        for sx in (-1, 1):
            hips.append(box("strap", (sx * 0.105, -0.105, 1.28), (0.032, 0.022, 0.30), bp))
    if spec.get("badge"):
        hips.append(box("badge", (0.105, -0.103, 1.30), (0.06, 0.022, 0.08), mat(spec["badge"])))

    # ---- 手臂
    for sx in (-1, 1):
        arm = g["arm_l"] if sx < 0 else g["arm_r"]
        fore = g["fore_l"] if sx < 0 else g["fore_r"]
        if season == "summer":
            arm.append(frustum("sleeve", (sx * 0.215, 0.0, 1.345), (0.094, 0.104), (0.112, 0.117), 0.17, mat(S["top"])))
            arm.append(frustum("sleeve_cuff", (sx * 0.216, 0.0, 1.255), (0.104, 0.114), (0.101, 0.111), 0.04,
                               mat(S["sleeve_cuff"])))
            arm.append(frustum("upper_arm", (sx * 0.218, 0.0, 1.195), (0.082, 0.09), (0.092, 0.10), 0.15, skin))
            fore.append(frustum("forearm", (sx * 0.225, 0.0, 1.00), (0.082, 0.09), (0.095, 0.10), 0.28, skin))
        else:
            arm.append(frustum("upper_arm", (sx * 0.215, 0.0, 1.28), (0.098, 0.106), (0.115, 0.119), 0.30,
                               mat(S["top"])))
            fore.append(frustum("forearm", (sx * 0.225, 0.0, 1.00), (0.086, 0.094), (0.10, 0.104), 0.28,
                                mat(S["top"])))
            if S.get("wrist_cuff"):
                fore.append(frustum("cuff", (sx * 0.226, 0.0, 0.885), (0.088, 0.096), (0.104, 0.108), 0.06,
                                    mat(S["wrist_cuff"])))
        fore.append(box("hand", (sx * 0.228, 0.0, 0.83), (0.075, 0.085, 0.10), skin))

    if spec.get("book"):
        g["fore_r"].append(box("book", (0.245, -0.055, 0.93), (0.05, 0.16, 0.22), mat(spec["book"])))

    # ---- 脖子与头（与原模型完全一致）
    hips.append(cone("neck", (0.0, 0.0, 1.455), 0.05, 0.05, 0.09, skin, verts=8))
    hd = g["head"]
    hd.append(frustum("head", (0.0, 0.0, 1.60), (0.16, 0.17), (0.19, 0.20), 0.22, skin))
    for sx in (-1, 1):
        hd.append(box("eye", (sx * 0.042, -0.099, 1.60), (0.028, 0.012, 0.030), eye))
    if spec.get("glasses"):
        gc = mat(spec["glasses"])
        for sx in (-1, 1):
            hd.append(box("g_lens", (sx * 0.048, -0.104, 1.60), (0.066, 0.012, 0.048), gc))
        hd.append(box("g_bridge", (0.0, -0.104, 1.61), (0.03, 0.012, 0.012), gc))
        for sx in (-1, 1):
            hd.append(box("g_temple", (sx * 0.088, -0.04, 1.605), (0.01, 0.125, 0.012), gc))

    style = spec.get("hair_style", "short")
    hd.append(box("hair_top", (0.0, 0.005, 1.72), (0.205, 0.215, 0.065), hair))
    hd.append(box("hair_bangs", (0.0, -0.098, 1.665), (0.195, 0.035, 0.075), hair))
    hd.append(box("hair_back", (0.0, 0.10, 1.63), (0.20, 0.045, 0.13), hair))
    if style == "long":
        hd.append(box("hair_long", (0.0, 0.12, 1.38), (0.22, 0.055, 0.52), hair))
        for sx in (-1, 1):
            hd.append(box("hair_side", (sx * 0.105, -0.03, 1.50), (0.045, 0.06, 0.36), hair))
    elif style == "twintails":
        for sx in (-1, 1):
            hd.append(frustum("tail", (sx * 0.17, 0.03, 1.52), (0.075, 0.075), (0.05, 0.05), 0.28, hair,
                              rot=(0, sx * 18, 0)))
            hd.append(box("ribbon", (sx * 0.125, 0.0, 1.675), (0.05, 0.05, 0.06), mat(spec.get("ribbon", ORANGE))))
    elif style == "bun":
        hd.append(sphere("bun", (0.0, 0.075, 1.745), 0.075, hair, segments=8, rings=5))
    elif style == "messy":
        hd.append(box("tuft1", (-0.07, 0.0, 1.765), (0.07, 0.14, 0.05), hair))
        hd.append(box("tuft2", (0.06, 0.02, 1.77), (0.08, 0.13, 0.05), hair))
        hd.append(box("tuft3", (0.0, 0.08, 1.76), (0.12, 0.07, 0.05), hair))
    elif style == "sidepart":
        hd.append(box("part", (-0.04, -0.02, 1.755), (0.13, 0.17, 0.035), hair))

    return g, spec["height"] / 1.755


# ================================================================ 建模：城镇 NPC（盒子风格）

def build_box_town(spec, season):
    S = spec[season]
    g = {k: [] for k in ("hips", "head", "arm_l", "arm_r", "fore_l", "fore_r", "leg_l", "leg_r")}
    skin = spec.get("skin", "#e8c48f")

    def add(group, name, local, size, color):
        center, sz = _bp(J0[group], local, size)
        g[group].append(box(name, center, sz, mat(color)))

    # ---- 躯干
    add("hips", "torso", (0, 0.242, 0), (0.358, 0.562, 0.194), S["top"])
    add("hips", "hem", (0, 0.0, 0), (0.33, 0.096, 0.204), S["top_dark"])
    if season == "winter":
        add("hips", "coat_hem", (0, -0.075, 0), (0.366, 0.17, 0.210), S["top_dark"])
    add("hips", "neck", (0, 0.5376, 0), (0.096, 0.088, 0.096), skin)
    add("hips", "collar", (0, 0.4892, 0.093), (0.106, 0.072, 0.03), S["collar"])
    if spec.get("apron"):
        add("hips", "apron", (0, 0.10, 0.108), (0.30, 0.50, 0.035), spec["apron"])
        add("hips", "apron_top", (0, 0.36, 0.104), (0.20, 0.22, 0.035), spec["apron"])
    if season == "summer":
        add("hips", "placket", (0, 0.24, 0.100), (0.028, 0.40, 0.014), S["placket"])
        for i, by in enumerate(S.get("button_ys", [0.40, 0.30, 0.20])):
            add("hips", "button_%d" % i, (0, by, 0.104), (0.020, 0.020, 0.014), S["buttons"])
        if S.get("pocket"):
            add("hips", "pocket", (-0.10, 0.33, 0.100), (0.070, 0.060, 0.014), S["pocket"])
    else:
        if not spec.get("apron"):
            for i, by in enumerate(S.get("button_ys", [0.41, 0.30])):
                add("hips", "button_%d" % i, (0.0, by, 0.103), (0.024, 0.024, 0.016),
                    S.get("buttons", S["top_dark"]))
        if spec.get("scarf") and S.get("keep_head_scarf"):
            add("hips", "scarf_tail", (0.06, 0.42, 0.112), (0.07, 0.22, 0.032), S["scarf"])
        else:
            add("hips", "scarf_wrap", (0, 0.548, 0.0), (0.210, 0.085, 0.225), S["scarf"])
            tz = 0.120 if spec.get("apron") else 0.108
            add("hips", "scarf_tail", (0.06, 0.415, tz), (0.07, 0.22, 0.032), S["scarf"])

    # ---- 手臂
    for sx in (-1, 1):
        ak = "arm_l" if sx < 0 else "arm_r"
        fk = "fore_l" if sx < 0 else "fore_r"
        if season == "summer":
            add(ak, "sleeve", (0, -0.072, 0), (0.110, 0.160, 0.116), S["top"])
            add(ak, "sleeve_cuff", (0, -0.152, 0), (0.118, 0.026, 0.124), S["sleeve_cuff"])
            add(ak, "upper_skin", (0, -0.215, 0), (0.088, 0.130, 0.092), skin)
            add(fk, "forearm", (0, -0.136, 0), (0.088, 0.272, 0.092), skin)
        else:
            add(ak, "upper_arm", (0, -0.136, 0), (0.110, 0.29, 0.116), S["top"])
            add(fk, "forearm", (0, -0.136, 0), (0.096, 0.272, 0.100), S["top"])
            add(fk, "cuff", (0, -0.250, 0), (0.104, 0.042, 0.108), S["top_dark"])
        add(fk, "hand", (0, -0.300, 0), (0.072, 0.096, 0.082), skin)

    # ---- 头（与原生成脚本完全一致）
    add("head", "eye", (-0.0407, 0.1259, 0.0959), (0.028, 0.030, 0.012), "#16161c")
    add("head", "eye.001", (0.0407, 0.1259, 0.0959), (0.028, 0.030, 0.012), "#16161c")
    add("head", "head", (0, 0.1259, 0), (0.184, 0.214, 0.194), skin)
    add("head", "hair_top", (0, 0.242, -0.004), (0.200, 0.066, 0.210), spec["hair"])
    add("head", "hair_bangs", (0, 0.188, 0.095), (0.190, 0.070, 0.036), spec["hair"])
    hs = spec.get("hair_style", "short")
    if hs == "long":
        add("head", "hair_back", (0, 0.030, -0.096), (0.205, 0.330, 0.050), spec["hair"])
    elif hs == "bun":
        add("head", "hair_back", (0, 0.155, -0.097), (0.194, 0.126, 0.044), spec["hair"])
        add("head", "hair_bun", (0, 0.285, -0.070), (0.105, 0.105, 0.105), spec["hair"])
    elif hs == "bald":
        add("head", "hair_back", (0, 0.095, -0.097), (0.196, 0.070, 0.044), spec["hair"])
    else:
        add("head", "hair_back", (0, 0.155, -0.097), (0.194, 0.126, 0.044), spec["hair"])
    if spec.get("hat"):
        add("head", "hat_brim", (0, 0.272, 0.0), (0.34, 0.035, 0.36), spec["hat_color"])
        add("head", "hat_crown", (0, 0.325, 0.0), (0.20, 0.10, 0.22), spec["hat_color"])
    if spec.get("glasses"):
        add("head", "glasses", (0, 0.128, 0.100), (0.165, 0.034, 0.014), spec["glasses"])
    if spec.get("scarf") and (season == "winter" or S.get("keep_head_scarf")):
        add("head", "scarf", (0, 0.01, 0.0), (0.20, 0.07, 0.21), spec["scarf"])

    # ---- 腿
    shorts = S.get("shorts", False)
    for sx in (-1, 1):
        lk = "leg_l" if sx < 0 else "leg_r"
        if shorts:
            add(lk, "shorts", (sx * 0.0024, -0.30, 0), (0.152, 0.30, 0.156), S["pants"])
            add(lk, "calf", (sx * -0.0024, -0.615, 0), (0.112, 0.40, 0.118), skin)
        else:
            add(lk, "thigh", (sx * 0.0024, -0.213, 0), (0.146, 0.426, 0.150), S["pants"])
            add(lk, "calf", (sx * -0.0024, -0.610, 0), (0.116, 0.388, 0.122), S["pants"])
        add(lk, "shoe", (sx * -0.0073, -0.833, 0.034), (0.102, 0.078, 0.242), spec["shoe"])

    return g, spec["height"] / 1.755


# ================================================================ 建模：lu_zhao（盒子风格，保留挎包/笔记本/疤）

LU_ZHAO_BASE = dict(
    height=1.76, skin="#e6b88f", hair="#16161c", hair_part="#2b2b34", shoe="#141418", eye="#16161c",
    scar="#ecebe6", jacket="#d8dde6", jacket_d="#3a3f4a", pants="#23262e", shirt="#8a2f36",
)


def build_box_lu(spec, season):
    base = LU_ZHAO_BASE
    g = {k: [] for k in ("hips", "head", "arm_l", "arm_r", "fore_l", "fore_r", "leg_l", "leg_r")}

    def add(group, name, local, size, color):
        center, sz = _bp(J0[group], local, size)
        g[group].append(box(name, center, sz, mat(color)))

    if season == "summer":
        top, trim, shirt_c, pants_c = "#e6e9ee", "#3a3f4a", "#8a2f36", "#23262e"
    else:
        top, trim, shirt_c, pants_c = base["jacket"], base["jacket_d"], base["shirt"], base["pants"]

    # ---- Hips 穿戴
    add("hips", "torso", (0, 0.242, 0), (0.358, 0.562, 0.194), top)
    add("hips", "hem", (0, 0, 0), (0.33, 0.096, 0.204), trim)
    add("hips", "belt", (0, 0.035, 0), (0.33, 0.045, 0.205), trim)
    add("hips", "neck", (0, 0.5376, 0), (0.096, 0.088, 0.096), base["skin"])
    add("hips", "collar", (0, 0.492, 0.094), (0.112, 0.078, 0.038), shirt_c)
    add("hips", "placket", (0, 0.26, 0.098), (0.030, 0.40, 0.014), trim)
    for i, by in enumerate((0.40, 0.31, 0.22)):
        add("hips", "button_%d" % i, (0, by, 0.104), (0.022, 0.022, 0.014), shirt_c)
    add("hips", "pocket_l", (-0.105, 0.33, 0.098), (0.070, 0.055, 0.012), trim)
    add("hips", "pocket_r", (0.105, 0.33, 0.098), (0.070, 0.055, 0.012), trim)
    add("hips", "strap_front", (0.11, 0.30, 0.099), (0.028, 0.42, 0.014), trim)
    add("hips", "strap_back", (0.11, 0.30, -0.099), (0.028, 0.42, 0.014), trim)
    add("hips", "bag", (0.205, 0.02, -0.01), (0.075, 0.18, 0.24), trim)
    add("hips", "bag_flap", (0.205, 0.095, -0.005), (0.080, 0.060, 0.25), shirt_c)
    add("hips", "notebook", (-0.195, 0.24, -0.02), (0.045, 0.20, 0.15), shirt_c)
    add("hips", "notebook_pages", (-0.198, 0.24, -0.02), (0.048, 0.18, 0.13), "#e8e8e4")
    if season == "summer":
        add("hips", "emblem", (-0.13, 0.45, 0.100), (0.045, 0.045, 0.020), shirt_c)
    else:
        add("hips", "coat_tail", (0, -0.09, 0), (0.345, 0.20, 0.208), top)
        add("hips", "coat_hem", (0, -0.195, 0), (0.350, 0.045, 0.214), trim)
        add("hips", "stand_collar", (0, 0.532, 0.0), (0.150, 0.085, 0.150), trim)
        add("hips", "scarf_wrap", (0, 0.50, 0.005), (0.195, 0.085, 0.215), shirt_c)
        add("hips", "scarf_tail_a", (0.065, 0.37, 0.108), (0.065, 0.24, 0.032), shirt_c)
        add("hips", "scarf_tail_b", (-0.070, 0.39, 0.106), (0.060, 0.20, 0.030), "#6f2029")

    # ---- 手臂
    for sx in (-1, 1):
        ak = "arm_l" if sx < 0 else "arm_r"
        fk = "fore_l" if sx < 0 else "fore_r"
        add(ak, "shoulder", (0, -0.010, 0), (0.118, 0.060, 0.124), trim)
        if season == "summer":
            add(ak, "sleeve", (0, -0.072, 0), (0.110, 0.160, 0.116), top)
            add(ak, "sleeve_cuff", (0, -0.152, 0), (0.118, 0.024, 0.124), trim)
            add(ak, "upper_skin", (0, -0.215, 0), (0.090, 0.130, 0.094), base["skin"])
            add(fk, "forearm", (0, -0.136, 0), (0.090, 0.272, 0.094), base["skin"])
        else:
            add(ak, "upper_arm", (0, -0.136, 0), (0.106, 0.29, 0.112), top)
            add(fk, "forearm", (0, -0.136, 0), (0.092, 0.272, 0.096), top)
            add(fk, "cuff", (0, -0.248, 0), (0.098, 0.045, 0.102), trim)
        if sx < 0:
            add(fk, "wrist_scar", (0, -0.283, 0), (0.075, 0.018, 0.086), base["scar"])
        add(fk, "hand", (0, -0.300, 0), (0.072, 0.096, 0.082), base["skin"])

    # ---- 头
    add("head", "head", (0, 0.1259, 0), (0.184, 0.214, 0.194), base["skin"])
    add("head", "eye", (-0.0407, 0.1259, 0.0959), (0.028, 0.030, 0.012), base["eye"])
    add("head", "eye.001", (0.0407, 0.1259, 0.0959), (0.028, 0.030, 0.012), base["eye"])
    add("head", "brow", (-0.041, 0.156, 0.0965), (0.040, 0.010, 0.012), base["hair"])
    add("head", "brow.001", (0.041, 0.156, 0.0965), (0.040, 0.010, 0.012), base["hair"])
    add("head", "hair_top", (0, 0.242, -0.004), (0.200, 0.066, 0.210), base["hair"])
    add("head", "hair_bangs", (0, 0.188, 0.095), (0.190, 0.070, 0.036), base["hair"])
    add("head", "hair_side_l", (-0.093, 0.195, -0.004), (0.030, 0.105, 0.185), base["hair"])
    add("head", "hair_side_r", (0.093, 0.195, -0.004), (0.030, 0.105, 0.185), base["hair"])
    add("head", "hair_back", (0, 0.150, -0.097), (0.194, 0.150, 0.044), base["hair"])
    add("head", "hair_part", (-0.035, 0.272, -0.004), (0.075, 0.012, 0.170), base["hair_part"])

    # ---- 腿
    for sx in (-1, 1):
        lk = "leg_l" if sx < 0 else "leg_r"
        add(lk, "thigh", (sx * 0.0024, -0.213, 0), (0.146, 0.426, 0.150), pants_c)
        add(lk, "calf", (sx * -0.0024, -0.610, 0), (0.116, 0.388, 0.122), pants_c)
        add(lk, "shoe", (sx * -0.0073, -0.833, 0.034), (0.102, 0.078, 0.242), base["shoe"])

    return g, base["height"] / 1.755


# ================================================================ 建模：man_in_black（盒子风格）

MIB_BASE = dict(
    height=1.80, skin="#e2b98c", hair="#0d0d12", jacket="#15171e", jacket_d="#0e1015", lapel="#20242e",
    pants="#101218", shoe="#060608", shirt="#eceae4", tie="#301318",
    sunglasses="#0a0a0e", sunglasses_frame="#1a1a20",
)


def build_box_mib(spec, season):
    base = MIB_BASE
    g = {k: [] for k in ("hips", "head", "arm_l", "arm_r", "fore_l", "fore_r", "leg_l", "leg_r")}

    def add(group, name, local, size, color):
        center, sz = _bp(J0[group], local, size)
        g[group].append(box(name, center, sz, mat(color)))

    # ---- Hips 穿着
    if season == "summer":
        top, trim, pants_c = "#22262f", "#0e1015", base["pants"]
        add("hips", "torso", (0, 0.242, 0), (0.358, 0.562, 0.194), top)
        add("hips", "hem", (0, 0, 0), (0.33, 0.072, 0.202), "#1a1d25")
        add("hips", "neck", (0, 0.5376, 0), (0.096, 0.088, 0.096), base["skin"])
        add("hips", "collar", (0, 0.4892, 0.095), (0.112, 0.074, 0.036), base["shirt"])
        add("hips", "tie_knot", (0, 0.474, 0.113), (0.058, 0.048, 0.028), base["tie"])
        add("hips", "tie_body", (0, 0.322, 0.115), (0.050, 0.275, 0.022), base["tie"])
        for i, by in enumerate((0.41, 0.31, 0.21)):
            add("hips", "button_%d" % i, (0, by, 0.101), (0.024, 0.024, 0.016), "#3a3f4a")
    else:
        top, trim, pants_c = base["jacket"], base["jacket_d"], base["pants"]
        add("hips", "torso", (0, 0.242, 0), (0.358, 0.562, 0.194), top)
        add("hips", "hem", (0, 0, 0), (0.33, 0.096, 0.204), trim)
        add("hips", "neck", (0, 0.5376, 0), (0.096, 0.088, 0.096), base["skin"])
        add("hips", "collar", (0, 0.4892, 0.095), (0.112, 0.074, 0.036), base["shirt"])
        add("hips", "shirt_front", (0, 0.435, 0.100), (0.10, 0.17, 0.024), base["shirt"])
        add("hips", "tie_knot", (0, 0.474, 0.113), (0.058, 0.048, 0.028), base["tie"])
        add("hips", "tie_body", (0, 0.322, 0.115), (0.050, 0.275, 0.022), base["tie"])
        add("hips", "lapel_l", (-0.070, 0.385, 0.099), (0.052, 0.265, 0.024), base["lapel"])
        add("hips", "lapel_r", (0.070, 0.385, 0.099), (0.052, 0.265, 0.024), base["lapel"])
        add("hips", "button_1", (0, 0.165, 0.101), (0.030, 0.030, 0.020), trim)
        add("hips", "button_2", (0, 0.085, 0.101), (0.030, 0.030, 0.020), trim)
        add("hips", "coat_tail", (0, -0.13, 0), (0.350, 0.30, 0.210), top)
        add("hips", "coat_hem", (0, -0.285, 0), (0.356, 0.045, 0.216), trim)
        add("hips", "coat_belt", (0, 0.018, 0), (0.342, 0.045, 0.214), base["lapel"])
        add("hips", "button_3", (0.075, 0.13, 0.104), (0.030, 0.030, 0.020), trim)
        add("hips", "button_4", (0.075, 0.05, 0.104), (0.030, 0.030, 0.020), trim)
        add("hips", "back_collar", (0, 0.520, -0.078), (0.160, 0.070, 0.060), trim)

    # ---- 手臂
    for sx in (-1, 1):
        ak = "arm_l" if sx < 0 else "arm_r"
        fk = "fore_l" if sx < 0 else "fore_r"
        if season == "summer":
            add(ak, "sleeve", (0, -0.072, 0), (0.112, 0.160, 0.118), top)
            add(ak, "sleeve_cuff", (0, -0.152, 0), (0.119, 0.024, 0.125), trim)
            add(ak, "upper_skin", (0, -0.215, 0), (0.088, 0.130, 0.092), base["skin"])
            add(fk, "forearm", (0, -0.136, 0), (0.092, 0.272, 0.096), base["skin"])
        else:
            add(ak, "upper_arm", (0, -0.136, 0), (0.108, 0.29, 0.114), top)
            add(fk, "forearm", (0, -0.136, 0), (0.092, 0.272, 0.096), top)
            add(fk, "cuff", (0, -0.258, 0), (0.100, 0.034, 0.102), base["shirt"])
        add(fk, "hand", (0, -0.300, 0), (0.072, 0.096, 0.082), base["skin"])

    # ---- 头（墨镜 + 黑色短发）
    add("head", "eye", (-0.0407, 0.1259, 0.0959), (0.028, 0.030, 0.012), "#16161c")
    add("head", "eye.001", (0.0407, 0.1259, 0.0959), (0.028, 0.030, 0.012), "#16161c")
    add("head", "head", (0, 0.1259, 0), (0.184, 0.214, 0.194), base["skin"])
    add("head", "hair_top", (0, 0.245, -0.004), (0.204, 0.070, 0.214), base["hair"])
    add("head", "hair_bangs", (0, 0.195, 0.096), (0.194, 0.066, 0.038), base["hair"])
    add("head", "hair_back", (0, 0.150, -0.098), (0.198, 0.132, 0.046), base["hair"])
    add("head", "hair_side_l", (-0.092, 0.185, 0.020), (0.030, 0.110, 0.140), base["hair"])
    add("head", "hair_side_r", (0.092, 0.185, 0.020), (0.030, 0.110, 0.140), base["hair"])
    add("head", "glasses_frame", (0, 0.130, 0.098), (0.180, 0.050, 0.020), base["sunglasses_frame"])
    add("head", "lens_l", (-0.043, 0.130, 0.106), (0.074, 0.038, 0.020), base["sunglasses"])
    add("head", "lens_r", (0.043, 0.130, 0.106), (0.074, 0.038, 0.020), base["sunglasses"])
    add("head", "glasses_bridge", (0, 0.136, 0.106), (0.030, 0.016, 0.022), base["sunglasses_frame"])

    # ---- 腿
    for sx in (-1, 1):
        lk = "leg_l" if sx < 0 else "leg_r"
        add(lk, "thigh", (sx * 0.0024, -0.213, 0), (0.146, 0.426, 0.150), pants_c)
        add(lk, "calf", (sx * -0.0024, -0.610, 0), (0.116, 0.388, 0.122), pants_c)
        add(lk, "shoe", (sx * -0.0073, -0.833, 0.034), (0.102, 0.078, 0.242), base["shoe"])

    return g, base["height"] / 1.755


# ================================================================ 汇总角色清单

def all_chars():
    chars = _make_gm_chars()
    chars.append(dict(id="lu_zhao", style="lu"))
    chars.append(dict(id="man_in_black", style="mib"))
    for cid, d in TOWN_DEFS.items():
        spec = dict(id=cid, style="town")
        spec.update(d)
        chars.append(spec)
    return chars


def all_ids():
    return sorted(c["id"] for c in all_chars())


GROUPS = {
    "students": ["lin_zhou", "lu_zhao", "gu_qinglan", "xia_zhi", "student_a", "student_b", "student_c"],
    "adults": ["lin_yue", "su_qing", "chen_li", "man_in_black"],
    "lab": ["zhong_huaiyuan", "fang_lan", "gao_yuan", "xu_wen", "researcher_a", "researcher_b"],
    "town": ["town_wang_jie", "town_xu_clerk", "town_lao_zhao", "town_chess_grandpa", "town_walk_aunt",
             "town_grandpa_kid", "town_fishing_grandpa", "town_kite_aunt", "town_jog_uncle", "town_liu_shen"],
}
GROUP_TITLES = {
    "students": "STUDENTS",
    "adults": "ADULTS",
    "lab": "LAB",
    "town": "TOWN NPC",
}
SEASON_TITLES = {"summer": "SUMMER (Jun-Oct)", "winter": "WINTER (Nov-May)"}


def _scale_groups(groups, scale):
    """把 base-1.755 坐标系下的部件按目标身高缩放（位置 + 网格顶点，等价 gen_models 的 scale + transform_apply）。"""
    if abs(scale - 1.0) < 1e-9:
        return
    from mathutils import Matrix
    m = Matrix.Scale(scale, 4)
    for parts in groups.values():
        for o in parts:
            o.location = (o.location.x * scale, o.location.y * scale, o.location.z * scale)
            o.data.transform(m)


def build_one(spec, season, out_dir=None):
    if spec["style"] == "gm":
        groups, scale = build_human_gm(spec, season)
    elif spec["style"] == "town":
        groups, scale = build_box_town(spec, season)
    elif spec["style"] == "lu":
        groups, scale = build_box_lu(spec, season)
    elif spec["style"] == "mib":
        groups, scale = build_box_mib(spec, season)
    else:
        raise ValueError("unknown style %r" % spec.get("style"))
    _scale_groups(groups, scale)
    path = os.path.join(out_dir or OUT_DIR, "%s_%s.glb" % (spec["id"], season))
    tris = export_rig(_SCN, groups, scale, "%s_%s" % (spec["id"], season), path)
    return path, tris


# ================================================================ 生成入口

def generate(ids=None, seasons=("summer", "winter"), out_dir=None, verbose=True):
    _pre_clean()
    scn = _open_scene("S1_GEN")
    out = []
    try:
        for spec in all_chars():
            if ids and spec["id"] not in ids:
                continue
            for season in seasons:
                path, tris = build_one(spec, season, out_dir)
                _clear_scene_objects(scn)
                out.append({"id": spec["id"], "season": season, "tris": tris, "bytes": os.path.getsize(path),
                            "path": path})
                if verbose:
                    print("GEN %s_%s tris=%d bytes=%d" % (spec["id"], season, tris, os.path.getsize(path)))
    finally:
        _close_scene(scn)
    return out


# ================================================================ 重新导入校验

def _inspect_import(scn, path):
    from mathutils import Vector  # noqa
    before_obj = set(o.name for o in bpy.data.objects)
    before_mesh = set(m.name for m in bpy.data.meshes)
    before_mat = set(m.name for m in bpy.data.materials)
    before_img = set(i.name for i in bpy.data.images)
    before_scn = set(bpy.data.scenes)
    bpy.ops.import_scene.gltf(filepath=path)
    bpy.context.view_layer.update()
    objs = list(scn.objects)
    meshes = [o for o in objs if o.type == "MESH"]
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in meshes)
    verts = sum(len(o.data.vertices) for o in meshes)
    mn = [1e9, 1e9, 1e9]
    mx = [-1e9, -1e9, -1e9]
    for o in meshes:
        mw = o.matrix_world
        for v in o.data.vertices:
            w = mw @ v.co
            for k in range(3):
                if w[k] < mn[k]:
                    mn[k] = w[k]
                if w[k] > mx[k]:
                    mx[k] = w[k]
    by_name = {o.name: o for o in objs}
    req = ["Hips", "Head", "ArmL", "ForeL", "ArmR", "ForeR", "LegL", "LegR"]
    expect = {"Hips": None, "Head": "Hips", "ArmL": "Hips", "ArmR": "Hips", "LegL": "Hips", "LegR": "Hips",
              "ForeL": "ArmL", "ForeR": "ArmR"}
    parents = {}
    nodes_found = {}
    for r in req:
        o = by_name.get(r)
        nodes_found[r] = o is not None
        parents[r] = (o.parent.name if (o is not None and o.parent is not None) else None)
    hierarchy_ok = all(nodes_found.values()) and all(parents[r] == expect[r] for r in req)
    hips = by_name.get("Hips")
    hips_loc = [round(v, 4) for v in hips.matrix_world.to_translation()] if hips is not None else None
    hips_rot = [round(v, 5) for v in hips.matrix_world.to_euler()] if hips is not None else None
    hips_ok = (hips is not None and hips.parent is None and abs(hips_loc[0]) < 1e-3 and abs(hips_loc[1]) < 1e-3
               and all(abs(e) < 1e-3 for e in hips_rot))
    mats = {}
    for o in meshes:
        for m in o.data.materials:
            if m is not None and m.name not in mats:
                mats[m.name] = m
    mat_names = sorted(mats.keys())
    materials_ok = True
    no_textures = True
    for m in mats.values():
        if not m.use_nodes:
            materials_ok = False
            continue
        pn = [n for n in m.node_tree.nodes if n.bl_idname == "ShaderNodeBsdfPrincipled"]
        if len(pn) != 1:
            materials_ok = False
            continue
        for n in m.node_tree.nodes:
            if n.bl_idname in ("ShaderNodeTexImage", "ShaderNodeTexEnvironment"):
                no_textures = False
            if n.bl_idname == "ShaderNodeBsdfPrincipled":
                if n.inputs["Base Color"].is_linked:
                    materials_ok = False
    new_imgs = [i.name for i in bpy.data.images if i.name not in before_img and i.users > 0]
    if new_imgs:
        no_textures = False
    eye_objs = [o for o in meshes if o.name.lower().startswith("eye")]
    eye_y = None
    if eye_objs:
        ys = []
        for o in eye_objs:
            mw = o.matrix_world
            for v in o.data.vertices:
                ys.append((mw @ v.co).y)
        eye_y = round(sum(ys) / len(ys), 4)
    res = {
        "tris": tris, "verts": verts, "n_meshes": len(meshes), "n_objects": len(objs),
        "bbox_min": [round(v, 4) for v in mn], "bbox_max": [round(v, 4) for v in mx],
        "height": round(mx[2] - mn[2], 4), "feet_z": round(mn[2], 4),
        "nodes_found": nodes_found, "parents": parents, "hierarchy_ok": bool(hierarchy_ok),
        "hips_location": hips_loc, "hips_rotation": hips_rot, "hips_ok": bool(hips_ok),
        "material_names": mat_names, "n_materials": len(mat_names),
        "materials_ok": bool(materials_ok), "no_textures": bool(no_textures),
        "eye_y": eye_y, "facing_ok": bool(eye_y is not None and eye_y < -0.03),
        "image_count": len(new_imgs),
    }
    # cleanup（强制移除本次导入新增的所有对象/网格/材质/图片，避免数据块累积导致后续导入变慢）
    for o in list(scn.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for o in list(bpy.data.objects):
        if o.name not in before_obj:
            try:
                bpy.data.objects.remove(o, do_unlink=True)
            except Exception:
                pass
    for m in list(bpy.data.meshes):
        if m.name not in before_mesh:
            try:
                bpy.data.meshes.remove(m)
            except Exception:
                pass
    for m in list(bpy.data.materials):
        if m.name not in before_mat:
            try:
                bpy.data.materials.remove(m)
            except Exception:
                pass
    for i in list(bpy.data.images):
        if i.name not in before_img:
            try:
                bpy.data.images.remove(i)
            except Exception:
                pass
    # 删除 glTF 导入器新建的 "Scene.NNN" 场景（对象已移除，删场景不会丢对象）
    for s in list(bpy.data.scenes):
        if s not in before_scn and s is not scn:
            for o in list(s.objects):
                try:
                    bpy.data.objects.remove(o, do_unlink=True)
                except Exception:
                    pass
            try:
                bpy.data.scenes.remove(s)
            except Exception:
                pass
    for c in list(bpy.data.collections):
        if len(c.objects) == 0 and len(c.children) == 0:
            try:
                bpy.data.collections.remove(c)
            except Exception:
                pass
    return res


def validate_all(out_json=None, ids=None, base_dir=None, merge=False):
    _pre_clean()
    scn = _open_scene("S1_VAL")
    ids = ids or all_ids()
    rows = []
    failures = []
    try:
        for cid in ids:
            base_path = os.path.join(base_dir or OUT_DIR, cid + ".glb")
            b = _inspect_import(scn, base_path)
            for season in ("summer", "winter"):
                p = os.path.join(base_dir or OUT_DIR, "%s_%s.glb" % (cid, season))
                if not os.path.exists(p):
                    failures.append("%s_%s missing" % (cid, season))
                    continue
                r = _inspect_import(scn, p)
                hdiff = abs(r["height"] - b["height"]) / b["height"] * 100.0 if b["height"] else 99.0
                tris_ok = 300 <= r["tris"] <= 800
                height_ok = hdiff < 5.0
                feet_ok = abs(r["feet_z"]) <= 0.015
                facing_ok = bool(r["facing_ok"])
                mat_ok = bool(r["materials_ok"]) and bool(r["no_textures"]) and r["n_materials"] <= 16
                all_ok = (tris_ok and height_ok and feet_ok and facing_ok and mat_ok and r["hierarchy_ok"]
                          and r["hips_ok"])
                row = {
                    "id": cid, "season": season,
                    "file": "assets/models/characters/%s_%s.glb" % (cid, season),
                    "bytes": os.path.getsize(p),
                    "tris": r["tris"], "verts": r["verts"],
                    "height": r["height"], "height_base": b["height"],
                    "height_diff_pct": round(hdiff, 3),
                    "material_names": r["material_names"], "n_materials": r["n_materials"],
                    "hierarchy_ok": r["hierarchy_ok"], "nodes_found": r["nodes_found"],
                    "parents": r["parents"], "hips_ok": r["hips_ok"], "hips_location": r["hips_location"],
                    "feet_z": r["feet_z"], "eye_y": r["eye_y"],
                    "tris_ok": tris_ok, "height_ok": height_ok, "feet_ok": feet_ok,
                    "facing_ok": facing_ok, "materials_ok": bool(r["materials_ok"]),
                    "no_textures": bool(r["no_textures"]),
                    "all_ok": bool(all_ok),
                }
                rows.append(row)
                if not all_ok:
                    failures.append("%s_%s %s" % (cid, season, json.dumps({k: row[k] for k in (
                        "tris", "tris_ok", "height", "height_base", "height_diff_pct", "height_ok", "feet_z",
                        "feet_ok", "facing_ok", "material_names", "materials_ok", "no_textures", "hierarchy_ok",
                        "parents", "hips_ok", "hips_location")}, ensure_ascii=False)))
                print("VAL %s_%s tris=%d h=%.4f(base %.4f, %.2f%%) feet=%.4f eye_y=%s mats=%d hier=%s ok=%s" % (
                    cid, season, r["tris"], r["height"], b["height"], hdiff, r["feet_z"], r["eye_y"],
                    r["n_materials"], r["hierarchy_ok"], all_ok))
            print("BASE %s h=%.4f tris=%d hier=%s parents=%s hips=%s" % (
                cid, b["height"], b["tris"], b["hierarchy_ok"], b["parents"], b["hips_location"]))
    finally:
        _close_scene(scn)
    payload = {
        "generated_at": time.strftime("%Y-%m-%d %H:%M:%S"),
        "total_files": len(rows),
        "total_bytes": sum(r["bytes"] for r in rows),
        "tris_min": min(r["tris"] for r in rows) if rows else None,
        "tris_max": max(r["tris"] for r in rows) if rows else None,
        "height_diff_max_pct": max(r["height_diff_pct"] for r in rows) if rows else None,
        "failed_count": len(failures),
        "failures": failures,
        "entries": rows,
    }
    if merge and out_json and os.path.exists(out_json):
        with open(out_json, "r", encoding="utf-8") as f:
            old = json.load(f)
        merged = {}
        for e in old.get("entries", []) + rows:
            merged[(e["id"], e["season"])] = e
        rows2 = [merged[k] for k in sorted(merged.keys())]
        failures = []
        for e in rows2:
            if not e.get("all_ok"):
                failures.append("%s_%s" % (e["id"], e["season"]))
        payload = {
            "generated_at": time.strftime("%Y-%m-%d %H:%M:%S"),
            "total_files": len(rows2),
            "total_bytes": sum(r["bytes"] for r in rows2),
            "tris_min": min(r["tris"] for r in rows2) if rows2 else None,
            "tris_max": max(r["tris"] for r in rows2) if rows2 else None,
            "height_diff_max_pct": max(r["height_diff_pct"] for r in rows2) if rows2 else None,
            "failed_count": len(failures),
            "failures": failures,
            "entries": rows2,
        }
    if out_json:
        with open(out_json, "w", encoding="utf-8") as f:
            json.dump(payload, f, ensure_ascii=False, indent=1)
    print("VALIDATE_DONE files=%d failed=%d total_bytes=%d tris=[%s..%s]" % (
        len(payload["entries"]), payload["failed_count"], payload["total_bytes"], payload["tris_min"],
        payload["tris_max"]))
    return payload


# ================================================================ 渲染验收图（Cycles CPU）

def _add_plain_mat(name, color_hex, rough=0.95):
    m = bpy.data.materials.new(_TAG + name)
    m.use_nodes = True
    p = _principled(m)
    p.inputs["Base Color"].default_value = (*hexlin(color_hex), 1.0)
    p.inputs["Roughness"].default_value = rough
    p.inputs["Metallic"].default_value = 0.0
    return m


def _add_text(scn, body, loc, size, color_hex, align="CENTER"):
    cu = bpy.data.curves.new(_TAG + "txt", type="FONT")
    cu.body = body
    cu.size = size
    cu.align_x = align
    cu.align_y = "CENTER"
    ob = bpy.data.objects.new(_TAG + "txt", cu)
    scn.collection.objects.link(ob)
    ob.location = loc
    ob.rotation_euler = (math.radians(90), 0.0, 0.0)
    m = bpy.data.materials.get(_TAG + "txtmat")
    if m is None:
        m = _add_plain_mat("txtmat", "#2a2c30")
    cu.materials.append(m)
    return ob


def render_group(group, season, out_path, ids=None, samples=14, verbose=True, src_dir=None):
    """把一组角色的某季节 GLB 并排渲染成一张对比图。"""
    ids = ids or GROUPS[group]
    src_dir = src_dir or OUT_DIR
    _pre_clean()
    scn = _open_scene("S1_RENDER")
    try:
        n = len(ids)
        spacing = 0.62 if group == "town" else 0.66
        width = (n - 1) * spacing + 0.70
        height_m = 2.72 if group == "town" else 2.58
        label_size = 0.076 if group == "town" else 0.095
        W = int(round(max(840, 520 * width / height_m)))
        H = int(round(W * height_m / width))
        if H > 700:
            H = 700
            W = int(round(H * width / height_m))
        # 导入并按 x 排开
        roots = []
        for i, cid in enumerate(ids):
            p = os.path.join(src_dir, "%s_%s.glb" % (cid, season))
            before = set(scn.objects)
            bpy.ops.import_scene.gltf(filepath=p)
            bpy.context.view_layer.update()
            new_objs = [o for o in scn.objects if o not in before]
            hips = None
            for o in new_objs:
                if o.name.startswith("Hips") and o.parent is None:
                    hips = o
                    break
            if hips is None:
                raise RuntimeError("Hips not found for %s" % cid)
            x = (i - (n - 1) / 2.0) * spacing
            hips.location.x += x
            bpy.context.view_layer.update()
            roots.append(hips)
            lz = 2.02 + (0.125 if (group == "town" and (i % 2) == 1) else 0.0)
            lab = _add_text(scn, cid, (x, -0.55, lz), label_size, "#2a2c30")
            roots.append(lab)
        total_w = (n - 1) * spacing + 0.75
        # 地台 / 背景
        bpy.ops.mesh.primitive_plane_add(size=1.0, location=(0, 0, -0.002))
        ground = bpy.context.active_object
        ground.name = _TAG + "ground"
        ground.scale = (total_w + 4.0, 6.0, 1.0)
        ground.data.materials.append(_add_plain_mat("ground", "#cfd2d4"))
        bpy.ops.mesh.primitive_plane_add(size=1.0, location=(0, 1.35, 2.0), rotation=(math.radians(90), 0, 0))
        back = bpy.context.active_object
        back.name = _TAG + "back"
        back.scale = (total_w + 6.0, 5.0, 1.0)
        back.data.materials.append(_add_plain_mat("back", "#e7e8ea"))
        # 标题
        _add_text(scn, "v2.6  %s  -  %s" % (SEASON_TITLES[season], GROUP_TITLES.get(group, group)),
                  (-total_w / 2.0 + 0.12, -0.55, 2.30 + (0.14 if group == "town" else 0.0)), 0.115, "#30343a",
                  align="LEFT")
        # 相机（略俯视 10° 的正交相机）
        tilt = math.radians(10.0)
        zc = 1.08 if group == "town" else 1.02
        D = 12.0
        cam_data = bpy.data.cameras.new(_TAG + "cam")
        cam = bpy.data.objects.new(_TAG + "cam", cam_data)
        scn.collection.objects.link(cam)
        cam.location = (0.0, -D * math.cos(tilt), zc + D * math.sin(tilt))
        cam.rotation_euler = (math.radians(90.0) - tilt, 0.0, 0.0)
        cam_data.type = "ORTHO"
        asp = W / float(H)
        cam_data.ortho_scale = max(total_w, height_m * asp)
        cam_data.clip_end = 100.0
        scn.camera = cam
        # 灯光
        sun_d = bpy.data.lights.new(_TAG + "sun", "SUN")
        sun = bpy.data.objects.new(_TAG + "sun", sun_d)
        scn.collection.objects.link(sun)
        sun.rotation_euler = (math.radians(52), 0.0, math.radians(-32))
        sun_d.energy = 2.6
        sun_d.angle = math.radians(12)
        fill_d = bpy.data.lights.new(_TAG + "fill", "SUN")
        fill = bpy.data.objects.new(_TAG + "fill", fill_d)
        scn.collection.objects.link(fill)
        fill.rotation_euler = (math.radians(62), 0.0, math.radians(48))
        fill_d.energy = 0.9
        fill_d.angle = math.radians(25)
        world = bpy.data.worlds.new(_TAG + "world")
        world.use_nodes = True
        bg = [nd for nd in world.node_tree.nodes if nd.bl_idname == "ShaderNodeBackground"][0]
        bg.inputs[0].default_value = (0.83, 0.84, 0.86, 1.0)
        bg.inputs[1].default_value = 0.55
        scn.world = world
        # 渲染设置
        scn.render.engine = "CYCLES"
        scn.cycles.device = "CPU"
        scn.cycles.samples = int(samples)
        try:
            scn.cycles.use_denoising = True
            scn.cycles.denoiser = "OPENIMAGEDENOISE"
        except Exception:
            try:
                scn.cycles.use_denoising = False
            except Exception:
                pass
        try:
            scn.view_settings.view_transform = "Standard"
            scn.view_settings.look = "None"
        except Exception:
            pass
        scn.render.resolution_x = W
        scn.render.resolution_y = H
        scn.render.resolution_percentage = 100
        scn.render.image_settings.file_format = "PNG"
        scn.render.film_transparent = False
        scn.render.filepath = out_path
        t0 = time.time()
        bpy.ops.render.render(write_still=True)
        if verbose:
            print("RENDER %s %s -> %s (%dx%d, %d samples, %.1fs)" % (
                group, season, out_path, W, H, samples, time.time() - t0))
        return {"group": group, "season": season, "out": out_path, "width": W, "height": H,
                "ids": ids, "seconds": round(time.time() - t0, 1)}
    finally:
        _close_scene(scn)
        # 清掉文本 / 灯 / world 残留
        for m in list(bpy.data.materials):
            if m.name.startswith(_TAG) and m.users == 0:
                bpy.data.materials.remove(m)
        for w in list(bpy.data.worlds):
            if w.name.startswith(_TAG) and w.users == 0:
                bpy.data.worlds.remove(w)
        for c in list(bpy.data.curves):
            if c.name.startswith(_TAG) and c.users == 0:
                bpy.data.curves.remove(c)
        for l in list(bpy.data.lights):
            if l.name.startswith(_TAG) and l.users == 0:
                bpy.data.lights.remove(l)
        for c in list(bpy.data.cameras):
            if c.name.startswith(_TAG) and c.users == 0:
                bpy.data.cameras.remove(c)
