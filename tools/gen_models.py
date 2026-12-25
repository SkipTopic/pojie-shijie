"""《破裂的世界》低模生成脚本（Blender 无界面运行）
用法： blender.exe --background --factory-startup --python tools/gen_models.py
产出： assets/models/characters/*.glb  与  assets/models/monsters/*.glb
风格： PS1 低模（角色 300–800 三角面），纯色材质，面朝 -Y（Blender），脚底 z=0
"""
import bpy
import math
from mathutils import Matrix
import os
import sys

ROOT = r"C:/Users/admin/Desktop/破裂的世界"
OUT_CHAR = os.path.join(ROOT, "assets", "models", "characters")
OUT_MON = os.path.join(ROOT, "assets", "models", "monsters")
os.makedirs(OUT_CHAR, exist_ok=True)
os.makedirs(OUT_MON, exist_ok=True)

# ---------------------------------------------------------------- 基础工具

def srgb_to_linear(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hexlin(h):
    h = h.lstrip("#")
    return tuple(srgb_to_linear(int(h[i:i + 2], 16)) for i in (0, 2, 4))


_MATS = {}

def mat(hexcolor, name=None, rough=0.95, metal=0.0, emission=None, estr=0.0):
    key = name or f"{hexcolor}_{rough}_{metal}_{emission}_{estr}"
    if key in _MATS:
        return _MATS[key]
    m = bpy.data.materials.new(key)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*hexlin(hexcolor), 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emission:
        try:
            bsdf.inputs["Emission Color"].default_value = (*hexlin(emission), 1.0)
            bsdf.inputs["Emission Strength"].default_value = estr
        except Exception:
            pass
    _MATS[key] = m
    return m


def new_mesh_obj(name, verts, faces, material):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(material)
    return obj


def box(name, center, size, material):
    """长方体（frustum 特例）。center=(x,y,z), size=(w,d,h)"""
    w, d, h = size
    return frustum(name, center, (w, d), (w, d), h, material)


def frustum(name, center, bottom, top, height, material, rot=(0.0, 0.0, 0.0)):
    """上下底不同大小的方台。bottom=(w,d) 在下，top=(w,d) 在上。"""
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
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth,
                                    location=center, rotation=tuple(math.radians(a) for a in rot))
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(material)
    return obj


def sphere(name, center, radius, material, segments=10, rings=6, scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, radius=radius, location=center)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    obj.data.materials.append(material)
    return obj


def octa(name, center, rx, ry, rz, material):
    """八面体（菱形）"""
    verts = [(0, 0, rz), (0, 0, -rz), (rx, 0, 0), (0, ry, 0), (-rx, 0, 0), (0, -ry, 0)]
    faces = [(0, 2, 3), (0, 3, 4), (0, 4, 5), (0, 5, 2), (1, 3, 2), (1, 4, 3), (1, 5, 4), (1, 2, 5)]
    obj = new_mesh_obj(name, verts, faces, material)
    obj.location = center
    return obj


def join_export(objs, name, path):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.context.scene.cursor.location = (0, 0, 0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True)
    print(f"MODEL {name}: tris={tris} -> {path}")
    # 删除该对象，避免影响下一个模型
    bpy.data.objects.remove(obj, do_unlink=True)
    return tris


# ---------------------------------------------------------------- 颜色

C_SKIN = "#e6b88f"
C_SKIN_D = "#c99a74"
C_BLACK = "#141418"
C_HAIR = "#16161c"
C_HAIR_BROWN = "#6b4326"
C_HAIR_GRAY = "#a9adb0"
C_NAVY = "#23305c"
C_NAVY_D = "#1a2444"
C_WHITE = "#e8e8e4"
C_WINE = "#a8323e"
C_ORANGE = "#e08a2e"
C_CHESTNUT = "#7a4a28"
C_GRAY = "#4a4d52"
C_GRAY_L = "#8a8d90"
C_BEIGE = "#d8c3a5"
C_BROWN = "#7a5a3c"
C_CHARCOAL = "#33363c"
C_EYE = "#1a1a20"
C_SHOE = "#1c1c22"
C_BROWN_SHOE = "#5a3c26"


# ---------------------------------------------------------------- 人形角色（分件 + 关节层级）

# 关节枢轴（base 1.75m 坐标系，未按身高缩放）
JOINT_HIPS = (0.0, 0.0, 0.90)
JOINT_LEG_L = (-0.0975, 0.0, 0.90)
JOINT_LEG_R = (0.0975, 0.0, 0.90)
JOINT_ARM_L = (-0.215, 0.0, 1.42)
JOINT_ARM_R = (0.215, 0.0, 1.42)
JOINT_FORE_L = (-0.222, 0.0, 1.14)
JOINT_FORE_R = (0.222, 0.0, 1.14)
JOINT_HEAD = (0.0, 0.0, 1.47)


def build_human(spec):
    """按 base 1.75m 建模后按目标身高缩放。返回分组部件 dict：
    hips / head / arm_l / arm_r / fore_l / fore_r / leg_l / leg_r"""
    g = {k: [] for k in ("hips", "head", "arm_l", "arm_r", "fore_l", "fore_r", "leg_l", "leg_r")}
    skin = mat(C_SKIN, "skin")
    eye = mat(C_EYE, "eye")

    jacket = mat(spec["jacket"])
    jacket_d = mat(spec.get("jacket_dark", spec["jacket"]))
    pants = mat(spec["pants"])
    shoe = mat(spec.get("shoe", C_SHOE))
    hair = mat(spec["hair"])
    shirt = mat(spec.get("shirt", C_WHITE))

    is_skirt = spec.get("skirt", False)
    # 鞋 + 腿（左右各一组，挂在髋关节下）
    for sx in (-1, 1):
        leg = g["leg_l"] if sx < 0 else g["leg_r"]
        leg.append(box("shoe", (sx * 0.09, -0.035, 0.04), (0.105, 0.25, 0.08), shoe))
        if is_skirt:
            leg.append(frustum("calf", (sx * 0.095, 0.0, 0.27), (0.085, 0.09), (0.11, 0.115), 0.40, mat(spec.get("socks", C_BLACK))))
            leg.append(frustum("thigh", (sx * 0.095, 0.0, 0.68), (0.115, 0.12), (0.14, 0.145), 0.46, skin))
        else:
            leg.append(frustum("calf", (sx * 0.095, 0.0, 0.27), (0.10, 0.105), (0.12, 0.125), 0.40, pants))
            leg.append(frustum("thigh", (sx * 0.10, 0.0, 0.68), (0.125, 0.13), (0.15, 0.155), 0.44, pants))
    # 裙 / 躯干 / 领口等 → hips
    hips = g["hips"]
    if is_skirt:
        hips.append(frustum("skirt", (0.0, 0.0, 0.84), (0.44, 0.36), (0.30, 0.20), 0.32, mat(spec.get("skirt_color", C_NAVY))))
    hips.append(frustum("torso", (0.0, 0.0, 1.15), (0.30, 0.18), (0.37, 0.20), 0.58, jacket))
    hips.append(box("collar", (0.0, -0.096, 1.405), (0.11, 0.03, 0.075), shirt))
    if spec.get("shirt_strip"):
        hips.append(box("shirt_strip", (0.0, -0.097, 1.16), (0.085, 0.025, 0.44), shirt))
    if spec.get("tie"):
        hips.append(box("tie", (0.0, -0.102, 1.26), (0.045, 0.02, 0.26), mat(spec["tie"])))
    if spec.get("bow"):
        bc = mat(spec["bow"])
        hips.append(box("bow_c", (0.0, -0.105, 1.385), (0.055, 0.03, 0.05), bc))
        hips.append(box("bow_l", (-0.065, -0.102, 1.385), (0.075, 0.025, 0.055), bc))
        hips.append(box("bow_r", (0.065, -0.102, 1.385), (0.075, 0.025, 0.055), bc))
    if spec.get("apron"):
        hips.append(box("apron", (0.0, -0.105, 0.93), (0.27, 0.02, 0.46), mat(spec["apron"])))
    if spec.get("labcoat"):
        hips.append(frustum("coat_skirt", (0.0, 0.005, 0.72), (0.42, 0.28), (0.32, 0.20), 0.52, jacket))
    if spec.get("jacket_hem"):
        hips.append(frustum("hem", (0.0, 0.0, 0.90), (0.34, 0.21), (0.31, 0.19), 0.10, jacket_d))

    # 手臂：上臂挂肩关节，前臂+手挂肘关节
    for sx in (-1, 1):
        arm = g["arm_l"] if sx < 0 else g["arm_r"]
        fore = g["fore_l"] if sx < 0 else g["fore_r"]
        arm.append(frustum("upper_arm", (sx * 0.215, 0.0, 1.28), (0.09, 0.10), (0.11, 0.115), 0.30, jacket))
        fore.append(frustum("forearm", (sx * 0.225, 0.0, 1.00), (0.08, 0.09), (0.095, 0.10), 0.28, jacket))
        fore.append(box("hand", (sx * 0.228, 0.0, 0.83), (0.075, 0.085, 0.10), skin))

    # 脖子留在躯干，头（含发型/眼镜/眼睛）挂颈关节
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

    # 发型（全部跟头）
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
            hd.append(frustum("tail", (sx * 0.17, 0.03, 1.52), (0.075, 0.075), (0.05, 0.05), 0.28, hair, rot=(0, sx * 18, 0)))
            hd.append(box("ribbon", (sx * 0.125, 0.0, 1.675), (0.05, 0.05, 0.06), mat(spec.get("ribbon", C_ORANGE))))
    elif style == "bun":
        hd.append(sphere("bun", (0.0, 0.075, 1.745), 0.075, hair, segments=8, rings=5))
    elif style == "messy":
        hd.append(box("tuft1", (-0.07, 0.0, 1.765), (0.07, 0.14, 0.05), hair))
        hd.append(box("tuft2", (0.06, 0.02, 1.77), (0.08, 0.13, 0.05), hair))
        hd.append(box("tuft3", (0.0, 0.08, 1.76), (0.12, 0.07, 0.05), hair))
    elif style == "sidepart":
        hd.append(box("part", (-0.04, -0.02, 1.755), (0.13, 0.17, 0.035), hair))

    # 配饰
    if spec.get("backpack"):
        bp = mat(spec["backpack"])
        hips.append(box("backpack", (0.0, 0.175, 1.17), (0.27, 0.12, 0.36), bp))
        for sx in (-1, 1):
            hips.append(box("strap", (sx * 0.105, -0.105, 1.28), (0.032, 0.022, 0.30), bp))
    if spec.get("book"):
        # 教案本拿在右手（挂右肘关节）
        g["fore_r"].append(box("book", (0.245, -0.055, 0.93), (0.05, 0.16, 0.22), mat(spec["book"])))
    if spec.get("badge"):
        hips.append(box("badge", (0.105, -0.103, 1.30), (0.06, 0.022, 0.08), mat(spec["badge"])))

    # 缩放至目标身高：先缩放位置与尺寸，再应用缩放
    scale = spec["height"] / 1.755
    all_parts = []
    for key in g:
        for o in g[key]:
            o.location = (o.location.x * scale, o.location.y * scale, o.location.z * scale)
            o.scale = (o.scale.x * scale, o.scale.y * scale, o.scale.z * scale)
            all_parts.append(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in all_parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = all_parts[0]
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return g, scale


CHARACTERS = [
    dict(id="lin_zhou", name="林昼", height=1.70, jacket=C_NAVY, jacket_dark=C_NAVY_D, pants="#181820",
         hair=C_HAIR, hair_style="short", backpack="#101014", jacket_hem=True),
    # v2.3 新增：陆昭（灰白 / 深灰 / 暗红；实际交付的 GLB 由 tools/gen_lu_zhao_glb.py 纯 Python 生成，此条目用于 Blender 复现）
    dict(id="lu_zhao", name="陆昭", height=1.76, jacket="#d8dde6", jacket_dark="#3a3f4a", pants="#23262e",
         hair=C_HAIR, hair_style="sidepart", shirt="#8a2f36", tie="#8a2f36", backpack="#3a3f4a",
         jacket_hem=True, shoe="#141418"),
    dict(id="gu_qinglan", name="顾清岚", height=1.72, jacket=C_NAVY, pants=C_BLACK, skirt=True, skirt_color=C_NAVY_D,
         hair=C_HAIR, hair_style="long", bow=C_WINE, socks=C_BLACK),
    dict(id="xia_zhi", name="夏栀", height=1.58, jacket=C_NAVY, pants=C_BLACK, skirt=True, skirt_color=C_NAVY,
         hair=C_HAIR_BROWN, hair_style="twintails", ribbon=C_ORANGE, bow=C_ORANGE, socks=C_WHITE,
         shirt_strip=True, shoe="#e8e6e0"),
    dict(id="zhong_huaiyuan", name="钟怀远", height=1.68, jacket=C_WHITE, pants="#2a2d33", hair=C_HAIR_GRAY,
         hair_style="messy", glasses="#2a2a2e", labcoat=True, shirt_strip=True, shirt="#22304a",
         shoe=C_BROWN_SHOE),
    dict(id="lin_yue", name="林岳", height=1.78, jacket="#4a4d52", pants="#1c1c22", hair=C_HAIR,
         hair_style="short", glasses="#141418", shirt_strip=True, shoe=C_SHOE),
    dict(id="su_qing", name="苏晴", height=1.62, jacket=C_BEIGE, pants=C_BROWN, hair=C_HAIR, hair_style="bun",
         apron="#7a5a3c", shirt_strip=True, shoe=C_BROWN_SHOE),
    dict(id="chen_li", name="陈立", height=1.74, jacket=C_CHARCOAL, pants="#2a2c32", hair=C_HAIR,
         hair_style="sidepart", glasses="#8a8d90", tie=C_NAVY, shirt_strip=True, book="#5a3c26", shoe=C_SHOE),
    # ---- 序章（七年前·镜界研究所）新增角色 ----
    dict(id="xu_wen", name="许闻", height=1.74, jacket=C_WHITE, pants="#23262c", hair=C_HAIR,
         hair_style="short", labcoat=True, shirt_strip=True, shirt="#2a3550", badge="#d9a441", shoe=C_SHOE),
    dict(id="fang_lan", name="方岚", height=1.64, jacket=C_WHITE, pants="#2f3340", hair=C_HAIR,
         hair_style="bun", labcoat=True, shirt_strip=True, shirt="#4a5a70", glasses="#2a2a2e", badge="#4aa3c0",
         shoe=C_BROWN_SHOE),
    dict(id="gao_yuan", name="高远", height=1.76, jacket=C_WHITE, pants="#2a2d33", hair="#2c2620",
         hair_style="sidepart", labcoat=True, shirt_strip=True, shirt="#3a4a66", glasses="#8a8d90",
         badge="#4aa3c0", shoe=C_BROWN_SHOE),
    # ---- v0.3 群演：序章通道游走研究员（不可对话）----
    dict(id="researcher_a", name="研究员甲", height=1.72, jacket=C_WHITE, pants="#2b2f38", hair="#2a2620",
         hair_style="short", labcoat=True, shirt_strip=True, shirt="#3a5a78", glasses="#2a2a2e",
         badge="#4aa3c0", shoe=C_SHOE),
    dict(id="researcher_b", name="研究员乙", height=1.60, jacket=C_WHITE, pants="#30343c", hair=C_HAIR_BROWN,
         hair_style="long", labcoat=True, shirt_strip=True, shirt="#6a4a5c", badge="#4aa3c0",
         shoe=C_BROWN_SHOE),
    # ---- v0.3 教室同学（坐姿群演）----
    dict(id="student_a", name="同学甲", height=1.70, jacket=C_NAVY, jacket_dark=C_NAVY_D, pants="#181820",
         hair=C_HAIR, hair_style="short", jacket_hem=True, shoe=C_SHOE),
    dict(id="student_b", name="同学乙", height=1.60, jacket=C_NAVY, pants=C_BLACK, skirt=True, skirt_color=C_NAVY_D,
         hair=C_HAIR_BROWN, hair_style="long", bow=C_WINE, socks=C_WHITE, shoe="#e8e6e0"),
    dict(id="student_c", name="同学丙", height=1.66, jacket=C_NAVY, jacket_dark=C_NAVY_D, pants="#181820",
         hair="#2c2620", hair_style="messy", jacket_hem=True, glasses="#2a2a2e", shoe=C_SHOE),
]


def export_rig(groups, scale, name, path):
    """把分组部件挂到关节空物体层级下导出 GLB：Hips → [torso 部件, Head, ArmL→ForeL, ArmR→ForeR, LegL, LegR]"""
    def mk_empty(nm, parent, local):
        e = bpy.data.objects.new(nm, None)
        e.empty_display_size = 0.04
        bpy.context.collection.objects.link(e)
        if parent is not None:
            e.parent = parent
            e.matrix_parent_inverse = Matrix.Identity(4)
        e.location = local
        return e

    def sp(p):
        return (p[0] * scale, p[1] * scale, p[2] * scale)

    hips_p = sp(JOINT_HIPS)
    hips = mk_empty("Hips", None, hips_p)
    joints = {
        "hips": (hips, hips_p),
        "leg_l": (mk_empty("LegL", hips, sp((JOINT_LEG_L[0], 0.0, JOINT_LEG_L[2] - JOINT_HIPS[2]))), sp(JOINT_LEG_L)),
        "leg_r": (mk_empty("LegR", hips, sp((JOINT_LEG_R[0], 0.0, JOINT_LEG_R[2] - JOINT_HIPS[2]))), sp(JOINT_LEG_R)),
        "head": (mk_empty("Head", hips, sp((0.0, 0.0, JOINT_HEAD[2] - JOINT_HIPS[2]))), sp(JOINT_HEAD)),
    }
    arm_l, arm_lp = mk_empty("ArmL", hips, sp((JOINT_ARM_L[0], 0.0, JOINT_ARM_L[2] - JOINT_HIPS[2]))), sp(JOINT_ARM_L)
    arm_r, arm_rp = mk_empty("ArmR", hips, sp((JOINT_ARM_R[0], 0.0, JOINT_ARM_R[2] - JOINT_HIPS[2]))), sp(JOINT_ARM_R)
    joints["arm_l"] = (arm_l, arm_lp)
    joints["arm_r"] = (arm_r, arm_rp)
    joints["fore_l"] = (mk_empty("ForeL", arm_l, sp((JOINT_FORE_L[0] - JOINT_ARM_L[0], 0.0, JOINT_FORE_L[2] - JOINT_ARM_L[2]))), sp(JOINT_FORE_L))
    joints["fore_r"] = (mk_empty("ForeR", arm_r, sp((JOINT_FORE_R[0] - JOINT_ARM_R[0], 0.0, JOINT_FORE_R[2] - JOINT_ARM_R[2]))), sp(JOINT_FORE_R))

    all_objs = [j[0] for j in joints.values()]
    tris = 0
    for key, parts in groups.items():
        empty, jp = joints[key]
        for o in parts:
            o.parent = empty
            o.matrix_parent_inverse = Matrix.Identity(4)
            o.location = (o.location.x - jp[0], o.location.y - jp[1], o.location.z - jp[2])
            all_objs.append(o)
            tris += sum(len(p.vertices) - 2 for p in o.data.polygons)

    bpy.ops.object.select_all(action="DESELECT")
    for o in all_objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = hips
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True)
    print(f"RIG {name}: tris={tris} nodes={len(all_objs)} -> {path}")
    return tris


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _MATS.clear()


def build_character(spec):
    reset_scene()
    groups, scale = build_human(spec)
    path = os.path.join(OUT_CHAR, spec["id"] + ".glb")
    return export_rig(groups, scale, spec["id"], path)


# ---------------------------------------------------------------- 怪物

def build_mirror_shard():
    parts = []
    body = mat("#3a4a5c", "shard_body")
    edge = mat("#bfe9f2", "shard_edge")
    red = mat("#d03030", "shard_eye", emission="#d03030", estr=1.5)
    dark = mat("#141418", "shard_pupil")
    parts.append(octa("shard", (0.0, 0.0, 1.05), 0.30, 0.13, 0.55, body))
    parts.append(octa("eye_w", (0.0, -0.145, 1.05), 0.11, 0.03, 0.11, edge))
    parts.append(octa("eye_r", (0.0, -0.175, 1.05), 0.06, 0.025, 0.06, red))
    parts.append(octa("pupil", (0.0, -0.20, 1.05), 0.02, 0.012, 0.03, dark))
    # 侧翼小碎片
    parts.append(octa("fin_l", (-0.28, 0.02, 0.92), 0.14, 0.05, 0.22, edge))
    parts.append(octa("fin_r", (0.28, 0.02, 0.92), 0.14, 0.05, 0.22, edge))
    return join_export(parts, "mirror_shard", os.path.join(OUT_MON, "mirror_shard.glb"))


def build_shadow_hand():
    parts = []
    dark = mat("#1c1628", "hand_dark")
    mid = mat("#33254d", "hand_mid")
    crack = mat("#0e0c16", "hand_crack")
    parts.append(box("crack", (0.0, 0.0, 0.02), (1.0, 0.8, 0.04), crack))
    parts.append(frustum("forearm", (0.0, 0.0, 0.45), (0.17, 0.17), (0.13, 0.13), 0.86, mid))
    parts.append(box("palm", (0.0, 0.0, 0.98), (0.30, 0.15, 0.26), mid))
    for i, fx in enumerate((-0.115, -0.04, 0.04, 0.115)):
        parts.append(frustum("finger", (fx, -0.02, 1.26), (0.05, 0.06), (0.035, 0.045), 0.30, dark, rot=(-12, 0, 0)))
    parts.append(frustum("thumb", (0.185, -0.01, 1.02), (0.05, 0.06), (0.035, 0.045), 0.20, dark, rot=(0, 42, 0)))
    return join_export(parts, "shadow_hand", os.path.join(OUT_MON, "shadow_hand.glb"))


def build_watcher_eye():
    parts = []
    white = mat("#e8eef0", "eye_white")
    cyan = mat("#38c8c0", "eye_iris")
    red = mat("#d03030", "eye_pupil", emission="#d03030", estr=1.5)
    spike = mat("#cfd8da", "eye_spike")
    tail = mat("#2a2f38", "eye_tail")
    c = (0.0, 0.0, 1.25)
    parts.append(sphere("sclera", c, 0.42, white, segments=10, rings=6))
    parts.append(cone("iris", (0.0, -0.37, 1.25), 0.21, 0.21, 0.07, cyan, verts=10, rot=(90, 0, 0)))
    parts.append(cone("pupil", (0.0, -0.41, 1.25), 0.09, 0.09, 0.05, red, verts=8, rot=(90, 0, 0)))
    for k in range(8):
        a = math.radians(45 * k)
        px = math.cos(a) * 0.46
        pz = 1.25 + math.sin(a) * 0.46
        parts.append(cone("spike", (px, 0.0, pz), 0.055, 0.0, 0.20, spike, verts=5, rot=(0, 90 - 45 * k, 0)))
    parts.append(box("tail1", (0.0, 0.0, 0.76), (0.05, 0.05, 0.16), tail))
    parts.append(box("tail2", (0.03, 0.0, 0.62), (0.04, 0.04, 0.12), tail))
    return join_export(parts, "watcher_eye", os.path.join(OUT_MON, "watcher_eye.glb"))


def build_cracked_mask():
    parts = []
    white = mat("#e8e6df", "mask_white")
    black = mat("#141418", "mask_black")
    gold = mat("#d9a441", "mask_gold", emission="#d9a441", estr=0.8)
    hand = mat("#b9b3a6", "mask_hand")
    parts.append(frustum("face", (0.0, 0.0, 1.35), (0.30, 0.14), (0.46, 0.18), 0.62, white))
    for sx in (-1, 1):
        parts.append(box("eye_hole", (sx * 0.10, -0.088, 1.46), (0.11, 0.03, 0.075), black))
    parts.append(box("mouth", (0.0, -0.082, 1.17), (0.17, 0.03, 0.07), black))
    # 金色裂纹
    parts.append(box("crack1", (0.06, -0.095, 1.58), (0.015, 0.02, 0.18), gold, ))
    parts.append(box("crack2", (-0.10, -0.10, 1.30), (0.015, 0.02, 0.22), gold))
    parts[-2].rotation_euler = (0, 0, math.radians(18))
    parts[-1].rotation_euler = (0, 0, math.radians(-22))
    # 两侧小手
    for sx in (-1, 1):
        parts.append(box("hand", (sx * 0.34, -0.02, 1.30), (0.10, 0.09, 0.12), hand))
        for i in range(3):
            parts.append(box("finger", (sx * (0.30 + 0.04 * i), -0.05, 1.20), (0.03, 0.04, 0.10), hand))
    return join_export(parts, "cracked_mask", os.path.join(OUT_MON, "cracked_mask.glb"))


def build_shard_guardian():
    parts = []
    steel = mat("#6c8aa0", "guard_steel")
    light = mat("#cfe6f0", "guard_light")
    dark = mat("#2c3a48", "guard_dark")
    glow = mat("#58b8ff", "guard_glow", emission="#58b8ff", estr=2.0)
    # 腿
    for sx in (-1, 1):
        parts.append(frustum("leg", (sx * 0.14, 0.0, 0.35), (0.15, 0.15), (0.19, 0.19), 0.55, dark))
        parts.append(frustum("thigh", (sx * 0.14, 0.0, 0.80), (0.19, 0.19), (0.22, 0.21), 0.42, steel))
        parts.append(box("foot", (sx * 0.14, -0.04, 0.05), (0.17, 0.30, 0.10), dark))
    # 躯干与头
    parts.append(frustum("torso", (0.0, 0.0, 1.25), (0.36, 0.22), (0.46, 0.26), 0.55, steel))
    parts.append(frustum("head", (0.0, 0.0, 1.68), (0.18, 0.18), (0.22, 0.22), 0.26, steel))
    parts.append(box("visor", (0.0, -0.095, 1.69), (0.16, 0.04, 0.05), glow))
    parts.append(box("crest", (0.0, 0.0, 1.84), (0.05, 0.20, 0.08), light))
    # 肩部镜片尖刺
    for sx in (-1, 1):
        parts.append(cone("shoulder", (sx * 0.36, 0.0, 1.60), 0.20, 0.0, 0.42, light, verts=4, rot=(0, sx * 38, 0)))
        parts.append(box("pauldron", (sx * 0.30, 0.0, 1.46), (0.20, 0.24, 0.18), steel))
    # 手臂
    parts.append(frustum("upper_arm_r", (0.36, 0.0, 1.20), (0.11, 0.12), (0.14, 0.14), 0.32, steel))
    parts.append(frustum("forearm_r", (0.40, -0.04, 0.95), (0.10, 0.11), (0.12, 0.12), 0.30, dark))
    parts.append(frustum("upper_arm_l", (-0.36, 0.0, 1.20), (0.11, 0.12), (0.14, 0.14), 0.32, steel))
    parts.append(frustum("forearm_l", (-0.40, -0.04, 0.95), (0.10, 0.11), (0.12, 0.12), 0.30, dark))
    # 剑（右手，剑尖朝下）
    parts.append(box("blade", (0.42, -0.10, 0.42), (0.05, 0.09, 0.92), light))
    parts.append(box("blade_tip", (0.42, -0.10, -0.06), (0.05, 0.09, 0.10), light))
    parts.append(box("guard", (0.42, -0.10, 0.90), (0.18, 0.07, 0.05), dark))
    parts.append(box("grip", (0.42, -0.10, 1.00), (0.05, 0.05, 0.16), dark))
    # 镜盾（左手）
    parts.append(frustum("shield", (-0.52, -0.12, 1.02), (0.08, 0.62), (0.08, 0.62), 0.70, steel))
    parts.append(cone("shield_boss", (-0.575, -0.12, 1.02), 0.13, 0.13, 0.05, light, verts=8, rot=(0, 90, 0)))
    parts.append(box("shield_rim", (-0.52, -0.12, 1.02), (0.10, 0.70, 0.08), dark))
    return join_export(parts, "shard_guardian", os.path.join(OUT_MON, "shard_guardian.glb"))


def build_reflection():
    parts = []
    black = mat("#0c0c10", "refl_black")
    pale = mat("#e8e8e8", "refl_pale")
    hair = mat("#0a0a0e", "refl_hair")
    red = mat("#ff2a2a", "refl_eye", emission="#ff2a2a", estr=3.0)
    blade = mat("#1a1a20", "refl_blade")
    redline = mat("#b02030", "refl_crack", emission="#b02030", estr=0.8)
    # 腿
    for sx in (-1, 1):
        parts.append(box("shoe", (sx * 0.09, -0.035, 0.04), (0.105, 0.25, 0.08), black))
        parts.append(frustum("calf", (sx * 0.095, 0.0, 0.27), (0.10, 0.105), (0.12, 0.125), 0.40, black))
        parts.append(frustum("thigh", (sx * 0.10, 0.0, 0.68), (0.125, 0.13), (0.15, 0.155), 0.44, black))
    # 躯干
    parts.append(frustum("torso", (0.0, 0.0, 1.15), (0.30, 0.18), (0.37, 0.20), 0.58, black))
    parts.append(box("collar", (0.0, -0.096, 1.405), (0.11, 0.03, 0.075), black))
    # 手臂
    for sx in (-1, 1):
        parts.append(frustum("upper_arm", (sx * 0.215, 0.0, 1.28), (0.09, 0.10), (0.11, 0.115), 0.30, black))
        parts.append(frustum("forearm", (sx * 0.225, 0.0, 1.00), (0.08, 0.09), (0.095, 0.10), 0.28, black))
        parts.append(box("hand", (sx * 0.228, 0.0, 0.83), (0.075, 0.085, 0.10), pale))
    # 脖子/头
    parts.append(cone("neck", (0.0, 0.0, 1.455), 0.05, 0.05, 0.09, pale, verts=8))
    parts.append(frustum("head", (0.0, 0.0, 1.60), (0.16, 0.17), (0.19, 0.20), 0.22, pale))
    for sx in (-1, 1):
        parts.append(box("eye", (sx * 0.042, -0.099, 1.60), (0.032, 0.012, 0.034), red))
    parts.append(box("hair_top", (0.0, 0.005, 1.72), (0.205, 0.215, 0.065), hair))
    parts.append(box("hair_bangs", (0.0, -0.098, 1.665), (0.195, 0.035, 0.075), hair))
    parts.append(box("hair_back", (0.0, 0.10, 1.63), (0.20, 0.045, 0.13), hair))
    # 反手短刀（右手，刀尖朝后下）
    parts.append(box("blade", (0.27, -0.16, 0.62), (0.05, 0.035, 0.62), blade))
    parts[-1].rotation_euler = (math.radians(-25), 0, 0)
    parts.append(box("edge", (0.27, -0.195, 0.62), (0.018, 0.015, 0.60), redline))
    parts[-1].rotation_euler = (math.radians(-25), 0, 0)
    parts.append(box("guard", (0.26, -0.06, 0.90), (0.15, 0.05, 0.04), blade))
    # 身周裂纹（细长发光条）
    for (px, pz, rz) in ((-0.36, 1.15, 70), (0.38, 1.30, -65), (-0.30, 0.65, -30), (0.33, 0.55, 25)):
        parts.append(box("crack", (px, 0.08, pz), (0.012, 0.012, 0.34), redline))
        parts[-1].rotation_euler = (0, math.radians(rz), 0)
    return join_export(parts, "reflection_linzhou", os.path.join(OUT_MON, "reflection_linzhou.glb"))


def main():
    total = 0
    for spec in CHARACTERS:
        total += build_character(spec)
    for fn in (build_mirror_shard, build_shadow_hand, build_watcher_eye, build_cracked_mask,
               build_shard_guardian, build_reflection):
        reset_scene()
        total += fn()
    print(f"ALL DONE total_tris={total}")


if __name__ == "__main__":
    main()
