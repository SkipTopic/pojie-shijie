# -*- coding: utf-8 -*-
"""monster_rigs.py — 把行走怪物 GLB 从「单节点单网格」拆成带关节层级的 GLB。

用法（Blender 5.2，无界面；可在项目根目录重复运行）：
    "D:\\Blender\\blender.exe" --background --factory-startup --python tools/blender/monster_rigs.py
    "D:\\Blender\\blender.exe" --background --factory-startup --python tools/blender/monster_rigs.py -- --render

默认只重写 7 个 GLB（4 个人形 + 3 个多足/有翼/宝箱）：
    shard_guardian / reflection_linzhou / shard_knight / crystal_golem
    glass_spider / echo_bat / mimic_chest
其它 7 个 floating 怪物（mirror_wisp / reflect_mage / mirror_priest /
mirror_shard / shadow_hand / watcher_eye / cracked_mask）不动。

关节层级合约（Godot 坐标：x 左右、y 上、z 前；模型面朝 +Z，脚底 y=0）：
  人形四只：根空节点 Hips（(0, pelvis_y, 0)）→ Body(mesh) + Head/ArmL/ArmR/LegL/LegR 空节点
             每个关节空节点下挂一个 <Joint>_Mesh 网格节点。
  镜蛛：根空节点 Body（原点）→ Body_Mesh + LegLF/LegLB/LegRF/LegRB 空节点 + 各自的 <Joint>_Mesh。
  回音蝠：根空节点 Body（原点）→ Body_Mesh + WingL/WingR 空节点 + 各自的 Wing*_Mesh。
  伪镜匣：根空节点 Body（原点）→ Body_Mesh + LegL/LegR 空节点 + 各自的 Leg*_Mesh。

实现要点：
  * 导入（可能已经拆过关节）→ 清父级并应用世界变换 → 合并全部 mesh → 按「顶点位置相同」求连通块
    （原生成器的每个 box/cone/beam/octa/sphere 都是独立连通块）→ 按世界包围盒中心/尺寸/材质分类。
  * 每块复制一份并用 bmesh 删掉其它面（不改顶点/法线/UV/材质/面数），再按关节合并。
  * 关节空节点按约定命名、位置为 pivot 的 Godot 坐标（Blender 内部转成 (x, -z, y)）；
    网格顶点保持在原世界坐标，挂到空节点下时用局部平移抵消父级平移，
    因此实例化到原点时默认姿态与原始 GLB 完全一致。
  * 导出前先把原文件备份到 C:/Users/admin/Temp/monster_glb_backup/（只在首次备份，不覆盖）。
  * 导出到临时目录后解析 GLB 自检（根节点/子关节名/层级/pivot 平移/世界包围盒误差 <1e-4/
    三角面数与逐材质面数/材质数与属性/逐材质顶点位置与法线/UV），全部通过才替换正式文件。
  * 幂等：对已经拆过关节的 GLB 再跑一遍，会重新合并/拆 loose parts/重新分组，得到相同层级与几何。

--render 额外用 Cycles CPU 渲染两张验收拼图：
    docs/reports/v28_monster_rigs_humanoids.png （4 个人形 × 默认/走路姿势）
    docs/reports/v28_monster_rigs_ext.png       （镜蛛/回音蝠/伪镜匣 × 默认/动作姿势）
"""
import bpy
import bmesh
import os
import sys
import json
import struct
import shutil
import math
import itertools
from mathutils import Matrix, Vector, Quaternion

SCRIPT_PATH = os.path.abspath(globals().get("__file__", __file__))
SCRIPT_DIR = os.path.dirname(SCRIPT_PATH)
PROJECT_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, "..", ".."))
MONSTER_DIR = os.path.join(PROJECT_ROOT, "assets", "models", "monsters")
REPORT_DIR = os.path.join(PROJECT_ROOT, "docs", "reports")
BACKUP_DIR = r"C:/Users/admin/Temp/monster_glb_backup"
TMP_OUT_DIR = r"C:/Users/admin/Temp/monster_glb_out"


# ------------------------------------------------------------------ 坐标工具
def g2b(p):
    """Godot (x, y, z) -> Blender (x, -z, y)。"""
    return Vector((float(p[0]), -float(p[2]), float(p[1])))


def b2g(v):
    """Blender (x, y, z) -> Godot (x, y, z)。"""
    return (float(v[0]), float(v[2]), -float(v[1]))


def g_axis_to_blender(axis):
    """Godot 轴向基向量 -> Blender 轴向基向量。"""
    if axis == "X":
        return Vector((1.0, 0.0, 0.0))
    if axis == "Y":
        return Vector((0.0, 0.0, 1.0))
    if axis == "Z":
        return Vector((0.0, -1.0, 0.0))
    raise ValueError("bad axis: " + str(axis))


# ------------------------------------------------------------------ 分组规则
def classify_shard_guardian(c):
    x, y, z = c["ctr"]
    ax = abs(x)
    # 手臂/剑/盾：x 远离中线（肩甲/肩刺 x≈±0.28~0.30 留 body）
    if ax > 0.34:
        return "ArmL" if x < 0 else "ArmR"
    # 腿（含脚/大腿）
    if 0.05 <= ax <= 0.25 and y < 1.10:
        return "LegL" if x < 0 else "LegR"
    # 头/头盔/冠/面罩
    if ax < 0.05 and y > 1.60:
        return "Head"
    return "Body"


def classify_reflection_linzhou(c):
    x, y, z = c["ctr"]
    ax = abs(x)
    # 身周裂纹细条在背后（z=-0.08）留 body；右手的短刀发光刃在身前（z≈+0.20）归 ArmR
    if "refl_crack" in c["mats"] and z < -0.02:
        return "Body"
    if 0.05 <= ax <= 0.15 and y < 1.10:
        return "LegL" if x < 0 else "LegR"
    if ax < 0.05 and y > 1.55:
        return "Head"
    if ax > 0.18 and y < 1.50:
        return "ArmL" if x < 0 else "ArmR"
    return "Body"


def classify_shard_knight(c):
    x, y, z = c["ctr"]
    ax = abs(x)
    if 0.05 <= ax <= 0.22 and y < 0.60:
        return "LegL" if x < 0 else "LegR"
    if ax < 0.20 and y > 1.30:
        return "Head"
    # 手臂+长剑：肩甲（x≈±0.34, y≈1.08, z=0）和肩部晶刺（y≈1.23, z=0）留 body；
    # 长剑剑身/剑尖虽然在头顶高度，但 z≈+0.30（身前）→ ArmR。
    if ax > 0.25 and (y < 1.0 or z > 0.15):
        return "ArmL" if x < 0 else "ArmR"
    return "Body"


def classify_crystal_golem(c):
    x, y, z = c["ctr"]
    ax = abs(x)
    if 0.08 <= ax <= 0.40 and y < 0.55:
        return "LegL" if x < 0 else "LegR"
    if ax < 0.20 and y >= 1.50:
        return "Head"
    # 手臂：肩石 + 上臂 + 前臂 + 巨拳 + 指节晶刺（肩背晶簇 y>=1.30 留 body）
    if ax >= 0.35 and y < 1.26:
        return "ArmL" if x < 0 else "ArmR"
    return "Body"


def classify_glass_spider(c):
    x, y, z = c["ctr"]
    if abs(x) > 0.25:
        # 左/右 + 前(z>0)/后(z<0)，8 条腿每条 4 块（上腿梁/下腿梁/膝晶/足尖）
        return "Leg" + ("L" if x < 0 else "R") + ("F" if z > 0 else "B")
    return "Body"


def classify_echo_bat(c):
    x, y, z = c["ctr"]
    # 合约：|center x| > 0.2 且 center y < 1.28 的 loose part 归翼，其余归身体
    if abs(x) > 0.20 and y < 1.28:
        return "WingL" if x < 0 else "WingR"
    return "Body"


def classify_mimic_chest(c):
    x, y, z = c["ctr"]
    # 4 只小脚：y≈0.04, x≈±0.30；其余全部 Body
    if y < 0.10 and abs(x) > 0.20:
        return "LegL" if x < 0 else "LegR"
    return "Body"


HUMAN_JOINT_ORDER = ["LegL", "LegR", "ArmL", "ArmR", "Head"]

SPECS = {
    # ---------------- 人形四只 ----------------
    "shard_guardian": {
        "kind": "humanoid",
        "root": "Hips",
        "root_pivot": (0.0, 0.98, 0.0),
        "joints": [
            ("LegL", (-0.14, 0.98, 0.0)),
            ("LegR", (0.14, 0.98, 0.0)),
            ("ArmL", (-0.36, 1.35, 0.0)),
            ("ArmR", (0.36, 1.35, 0.0)),
            ("Head", (0.0, 1.54, 0.0)),
        ],
        "classify": classify_shard_guardian,
        "pose": {
            "LegL": [("X", 0.50)],
            "LegR": [("X", -0.50)],
            "ArmL": [("X", 0.45)],
            "ArmR": [("X", -0.80)],
        },
        "label": "shard_guardian",
    },
    "reflection_linzhou": {
        "kind": "humanoid",
        "root": "Hips",
        "root_pivot": (0.0, 0.92, 0.0),
        "joints": [
            ("LegL", (-0.10, 0.92, 0.0)),
            ("LegR", (0.10, 0.92, 0.0)),
            ("ArmL", (-0.215, 1.42, 0.0)),
            ("ArmR", (0.215, 1.42, 0.0)),
            ("Head", (0.0, 1.47, 0.0)),
        ],
        "classify": classify_reflection_linzhou,
        "pose": {
            "LegL": [("X", 0.50)],
            "LegR": [("X", -0.50)],
            "ArmL": [("X", 0.45)],
            "ArmR": [("X", -0.80)],
        },
        "label": "reflection_linzhou",
    },
    "shard_knight": {
        "kind": "humanoid",
        "root": "Hips",
        "root_pivot": (0.0, 0.62, 0.0),
        "joints": [
            ("LegL", (-0.13, 0.55, 0.0)),
            ("LegR", (0.13, 0.55, 0.0)),
            ("ArmL", (-0.34, 1.02, 0.0)),
            ("ArmR", (0.34, 1.02, 0.0)),
            ("Head", (0.0, 1.23, 0.0)),
        ],
        "classify": classify_shard_knight,
        "pose": {
            "LegL": [("X", 0.50)],
            "LegR": [("X", -0.50)],
            "ArmL": [("X", 0.45)],
            "ArmR": [("X", -0.80)],
        },
        "label": "shard_knight",
    },
    "crystal_golem": {
        "kind": "humanoid",
        "root": "Hips",
        "root_pivot": (0.0, 0.58, 0.0),
        "joints": [
            ("LegL", (-0.25, 0.56, 0.0)),
            ("LegR", (0.25, 0.56, 0.0)),
            ("ArmL", (-0.50, 1.20, 0.02)),
            ("ArmR", (0.50, 1.20, 0.02)),
            ("Head", (0.0, 1.40, 0.0)),
        ],
        "classify": classify_crystal_golem,
        "pose": {
            "LegL": [("X", 0.50)],
            "LegR": [("X", -0.50)],
            "ArmL": [("X", 0.45)],
            "ArmR": [("X", -0.80)],
        },
        "label": "crystal_golem",
    },
    # ---------------- 多足 / 有翼 / 宝箱 ----------------
    "glass_spider": {
        "kind": "ext",
        "root": "Body",
        "root_pivot": (0.0, 0.0, 0.0),
        "joints": [
            ("LegLF", (-0.15, 0.38, 0.135)),
            ("LegLB", (-0.15, 0.38, -0.125)),
            ("LegRF", (0.15, 0.38, 0.135)),
            ("LegRB", (0.15, 0.38, -0.125)),
        ],
        "classify": classify_glass_spider,
        "pose": {
            "LegLF": [("Z", -0.42), ("Y", 0.30)],
            "LegLB": [("Z", -0.18), ("Y", -0.30)],
            "LegRF": [("Z", 0.42), ("Y", -0.30)],
            "LegRB": [("Z", 0.18), ("Y", 0.30)],
        },
        "label": "glass_spider",
    },
    "echo_bat": {
        "kind": "ext",
        "root": "Body",
        "root_pivot": (0.0, 0.0, 0.0),
        "joints": [
            ("WingL", (-0.10, 1.05, 0.08)),
            ("WingR", (0.10, 1.05, 0.08)),
        ],
        "classify": classify_echo_bat,
        "pose": {
            "WingL": [("Z", -0.65)],
            "WingR": [("Z", 0.65)],
        },
        "label": "echo_bat",
    },
    "mimic_chest": {
        "kind": "ext",
        "root": "Body",
        "root_pivot": (0.0, 0.0, 0.0),
        "joints": [
            ("LegL", (-0.30, 0.10, 0.0)),
            ("LegR", (0.30, 0.10, 0.0)),
        ],
        "classify": classify_mimic_chest,
        "pose": {
            "LegL": [("Y", 0.90), ("X", 0.20)],
            "LegR": [("Y", -0.90), ("X", -0.20)],
        },
        "label": "mimic_chest",
    },
}
MODEL_ORDER = ["shard_guardian", "reflection_linzhou", "shard_knight", "crystal_golem",
               "glass_spider", "echo_bat", "mimic_chest"]


# ------------------------------------------------------------------ 场景 / 连通块
def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def import_and_join(path):
    """导入 GLB（原版或已拆分版均可），清父级、烘焙世界变换、合并为一个 mesh 对象。"""
    bpy.ops.import_scene.gltf(filepath=path)
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    if not meshes:
        raise RuntimeError("no mesh object in " + path)
    # 保留世界变换并断开父级（已拆分版本里 mesh 挂在空节点下）
    for o in meshes:
        mw = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = mw
    # 删除导入的相机/灯/空节点等
    for o in list(bpy.data.objects):
        if o.type != "MESH":
            bpy.data.objects.remove(o, do_unlink=True)
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(meshes) > 1:
        bpy.ops.object.select_all(action="DESELECT")
        for o in meshes:
            o.select_set(True)
        bpy.context.view_layer.objects.active = meshes[0]
        bpy.ops.object.join()
    base = bpy.context.view_layer.objects.active
    base.name = "__base__"
    base.data.name = "__base__"
    return base


def world_components(base):
    """按顶点位置连通性返回 loose parts 列表（不焊接、不改网格）。"""
    mesh = base.data
    n = len(mesh.vertices)
    parent = list(range(n))

    def find(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a

    def union(a, b):
        ra, rb = find(a), find(b)
        if ra != rb:
            parent[rb] = ra

    mw = base.matrix_world
    coords = []
    keymap = {}
    for v in mesh.vertices:
        w = mw @ v.co
        coords.append(w)
        k = (round(w.x, 5), round(w.y, 5), round(w.z, 5))
        if k in keymap:
            union(v.index, keymap[k])
        else:
            keymap[k] = v.index
    for p in mesh.polygons:
        vs = p.vertices
        for i in vs[1:]:
            union(vs[0], i)

    groups = {}
    for p in mesh.polygons:
        r = find(p.vertices[0])
        groups.setdefault(r, []).append(p.index)

    mat_slots = [s.material.name if s.material else "?" for s in base.material_slots]
    comps = []
    for root_id, faces in groups.items():
        vset = set()
        mats = set()
        for fi in faces:
            p = mesh.polygons[fi]
            vset.update(p.vertices)
            mi = p.material_index
            mats.add(mat_slots[mi] if mi < len(mat_slots) else "?")
        pts = [b2g(coords[i]) for i in vset]
        lo = [min(p[k] for p in pts) for k in range(3)]
        hi = [max(p[k] for p in pts) for k in range(3)]
        ctr = tuple((lo[k] + hi[k]) * 0.5 for k in range(3))
        size = tuple(hi[k] - lo[k] for k in range(3))
        comps.append({
            "faces": faces,
            "verts": sorted(vset),
            "ctr": ctr,
            "min": tuple(lo),
            "max": tuple(hi),
            "size": size,
            "mats": mats,
            "tris": sum(max(0, len(mesh.polygons[fi].vertices) - 2) for fi in faces),
        })
    comps.sort(key=lambda c: (round(c["ctr"][0], 3), round(c["ctr"][1], 3),
                              round(c["ctr"][2], 3), round(c["size"][0], 3),
                              round(c["size"][1], 3), round(c["size"][2], 3),
                              c["tris"], tuple(sorted(c["mats"]))))
    return comps


def extract_part(base, face_indices, tmp_name):
    """复制 base，只保留 face_indices 的面（bmesh 删其余面，不改保留几何数据）。"""
    dup = base.copy()
    dup.data = base.data.copy()
    bpy.context.collection.objects.link(dup)
    dup.name = tmp_name
    dup.data.name = tmp_name
    bm = bmesh.new()
    bm.from_mesh(dup.data)
    bm.faces.ensure_lookup_table()
    fset = set(face_indices)
    dele = [f for f in bm.faces if f.index not in fset]
    if dele:
        bmesh.ops.delete(bm, geom=dele, context="FACES")
    bm.to_mesh(dup.data)
    bm.free()
    dup.data.update()
    return dup


# ------------------------------------------------------------------ 组层级 / 导出
def new_empty(name, parent, world_pos_godot):
    e = bpy.data.objects.new(name, None)
    e.empty_display_size = 0.05
    bpy.context.collection.objects.link(e)
    if parent is not None:
        e.parent = parent
        e.matrix_parent_inverse = Matrix.Identity(4)
    e.location = g2b(world_pos_godot)
    e.rotation_mode = "XYZ"
    return e


def join_parts(parts, name):
    if len(parts) == 1:
        obj = parts[0]
    else:
        bpy.ops.object.select_all(action="DESELECT")
        for p in parts:
            p.select_set(True)
        bpy.context.view_layer.objects.active = parts[0]
        bpy.ops.object.join()
        obj = bpy.context.view_layer.objects.active
    obj.name = name
    obj.data.name = name
    return obj


def body_mesh_node_name(spec):
    return "Body" if spec["root"] != "Body" else "Body_Mesh"


def build_rig(model, spec, base, comps):
    classify = spec["classify"]
    groups = {}
    for c in comps:
        g = classify(c)
        groups.setdefault(g, []).append(c)
    allowed = {"Body"} | {j[0] for j in spec["joints"]}
    bad = set(groups) - allowed
    if bad:
        raise RuntimeError("%s: classify returned unknown groups %s" % (model, bad))

    # 1) 拆 loose parts 并立即按组收集
    part_objs = {}
    tmp_parts = []
    for ci, c in enumerate(comps):
        g = classify(c)
        obj = extract_part(base, c["faces"], "__p%02d" % ci)
        part_objs.setdefault(g, []).append(obj)
        tmp_parts.append(obj)

    # 2) 根空节点 + 关节空节点
    root_pivot = spec["root_pivot"]
    root = new_empty(spec["root"], None, root_pivot)
    joint_empties = {}
    for jname, jpivot in spec["joints"]:
        rel = tuple(jpivot[k] - root_pivot[k] for k in range(3))
        joint_empties[jname] = new_empty(jname, root, rel)

    # 3) 每组合并为一个 mesh 节点并挂到对应父节点
    created_meshes = []
    body_name = body_mesh_node_name(spec)
    if "Body" in groups:
        body = join_parts(part_objs["Body"], body_name)
        body.parent = root
        body.matrix_parent_inverse = Matrix.Identity(4)
        body.location = -g2b(root_pivot)
        created_meshes.append(body)
    for jname, _ in spec["joints"]:
        if jname not in groups:
            raise RuntimeError("%s: joint %s has no parts" % (model, jname))
        mesh_obj = join_parts(part_objs[jname], jname + "_Mesh")
        jp = dict(spec["joints"])[jname]
        mesh_obj.parent = joint_empties[jname]
        mesh_obj.matrix_parent_inverse = Matrix.Identity(4)
        mesh_obj.location = -g2b(jp)
        created_meshes.append(mesh_obj)

    # 删除 base 和 leftover
    bpy.data.objects.remove(base, do_unlink=True)

    all_objs = [root] + list(joint_empties.values()) + created_meshes
    return root, all_objs, groups


def export_rig(path, root, all_objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in all_objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = root
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_yup=True, export_animations=False)


# ------------------------------------------------------------------ GLB 解析 / 自检
_CT = {5120: ("b", 1), 5121: ("B", 1), 5122: ("h", 2), 5123: ("H", 2), 5125: ("I", 4), 5126: ("f", 4)}
_NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def parse_glb(path):
    with open(path, "rb") as f:
        data = f.read()
    if len(data) < 28:
        raise ValueError("GLB too small: " + path)
    magic, ver, total = struct.unpack_from("<4sII", data, 0)
    if magic != b"glTF" or ver != 2:
        raise ValueError("bad GLB header: " + path)
    jlen, jtype = struct.unpack_from("<II", data, 12)
    if jtype != 0x4E4F534A:
        raise ValueError("bad GLB JSON chunk: " + path)
    gltf = json.loads(data[20:20 + jlen].decode("utf-8"))
    boff = 20 + jlen
    blen, btype = struct.unpack_from("<II", data, boff)
    if btype != 0x004E4942:
        raise ValueError("bad GLB BIN chunk: " + path)
    binc = data[boff + 8:boff + 8 + blen]
    return gltf, binc


def read_accessor(gltf, binc, idx):
    acc = gltf["accessors"][idx]
    bv = gltf["bufferViews"][acc["bufferView"]]
    off = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
    fmt, sz = _CT[acc["componentType"]]
    nc = _NC[acc["type"]]
    cnt = acc["count"]
    stride = bv.get("byteStride", sz * nc)
    if stride == sz * nc:
        flat = struct.unpack_from("<" + fmt * (cnt * nc), binc, off)
        if nc == 1:
            return list(flat)
        return [tuple(flat[i * nc:(i + 1) * nc]) for i in range(cnt)]
    out = []
    for i in range(cnt):
        vals = struct.unpack_from("<" + fmt * nc, binc, off + i * stride)
        out.append(vals[0] if nc == 1 else tuple(vals))
    return out


def _mat_mul(a, b):
    return [[sum(a[i][k] * b[k][j] for k in range(4)) for j in range(4)] for i in range(4)]


def _node_local(n):
    if "matrix" in n:
        m = n["matrix"]
        return [[m[c * 4 + r] for c in range(4)] for r in range(4)]
    t = n.get("translation", [0.0, 0.0, 0.0])
    r = n.get("rotation", [0.0, 0.0, 0.0, 1.0])
    s = n.get("scale", [1.0, 1.0, 1.0])
    x, y, z, w = r
    R = [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
         [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
         [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
    M = [[R[i][j] * s[j] for j in range(3)] + [t[i]] for i in range(3)]
    M.append([0.0, 0.0, 0.0, 1.0])
    return M


def _world_mats(gltf):
    nodes = gltf["nodes"]
    parents = {}
    for i, n in enumerate(nodes):
        for c in n.get("children", []):
            parents[c] = i
    cache = {}

    def wm(i):
        if i in cache:
            return cache[i]
        L = _node_local(nodes[i])
        M = _mat_mul(wm(parents[i]), L) if i in parents else L
        cache[i] = M
        return M

    return [wm(i) for i in range(len(nodes))]


def _xf(M, p):
    return tuple(M[r][0] * p[0] + M[r][1] * p[1] + M[r][2] * p[2] + M[r][3] for r in range(3))


def summarize_glb(path):
    gltf, binc = parse_glb(path)
    nodes = gltf.get("nodes", [])
    W = _world_mats(gltf)
    mat_names = [m.get("name") for m in gltf.get("materials", [])]
    mats_out = {}
    for m in gltf.get("materials", []):
        mats_out[m.get("name")] = {k: v for k, v in m.items() if k != "name"}
    scene_roots = []
    scene_idx = gltf.get("scene", 0)
    if gltf.get("scenes"):
        scene_roots = [nodes[i].get("name") for i in gltf["scenes"][scene_idx].get("nodes", [])]
    else:
        children = set()
        for n in nodes:
            children.update(n.get("children", []))
        scene_roots = [n.get("name") for i, n in enumerate(nodes) if i not in children]

    hierarchy = {}
    trans = {}
    kinds = {}
    for i, n in enumerate(nodes):
        nm = n.get("name", "")
        hierarchy[nm] = [nodes[c].get("name", "") for c in n.get("children", [])]
        trans[nm] = tuple(n.get("translation", [0.0, 0.0, 0.0]))
        kinds[nm] = "mesh" if "mesh" in n else "empty"

    verts_by_mat = {}
    uvs_by_pos = {}
    verts_by_pos = {}
    attr_by_mat = {}
    tris_by_mat = {}
    tris_total = 0
    lo = [1e9, 1e9, 1e9]
    hi = [-1e9, -1e9, -1e9]
    for ni, node in enumerate(nodes):
        if "mesh" not in node:
            continue
        M = W[ni]
        R3 = [[M[r][c] for c in range(3)] for r in range(3)]
        mesh = gltf["meshes"][node["mesh"]]
        for prim in mesh["primitives"]:
            mname = mat_names[prim["material"]] if "material" in prim else None
            pos = read_accessor(gltf, binc, prim["attributes"]["POSITION"])
            nrm = read_accessor(gltf, binc, prim["attributes"]["NORMAL"]) if "NORMAL" in prim["attributes"] else None
            idx = read_accessor(gltf, binc, prim["indices"]) if "indices" in prim else list(range(len(pos)))
            wp = [_xf(M, p) for p in pos]
            attrs = set(prim["attributes"].keys())
            attr_by_mat.setdefault(mname, set()).update(attrs)
            if "TEXCOORD_0" in prim["attributes"]:
                uv = read_accessor(gltf, binc, prim["attributes"]["TEXCOORD_0"])
            else:
                uv = None
            for j, p in enumerate(wp):
                for k in range(3):
                    lo[k] = min(lo[k], p[k])
                    hi[k] = max(hi[k], p[k])
                rp = tuple(round(v, 5) for v in p)
                verts_by_pos[(mname, rp)] = verts_by_pos.get((mname, rp), 0) + 1
                nv = (0.0, 0.0, 0.0)
                if nrm is not None:
                    nv = tuple(R3[r][0] * nrm[j][0] + R3[r][1] * nrm[j][1] + R3[r][2] * nrm[j][2]
                               for r in range(3))
                verts_by_mat.setdefault((mname, rp), []).append(nv)
                if uv is not None:
                    kuv = (mname, rp)
                    uvs_by_pos.setdefault(kuv, []).append(tuple(uv[j]))
            nt = len(idx) // 3
            tris_total += nt
            tris_by_mat[mname] = tris_by_mat.get(mname, 0) + nt
    return {
        "size": os.path.getsize(path),
        "gltf": gltf,
        "roots": scene_roots,
        "hierarchy": hierarchy,
        "trans": trans,
        "kinds": kinds,
        "bbox_lo": lo,
        "bbox_hi": hi,
        "tris": tris_total,
        "tris_by_mat": tris_by_mat,
        "materials": mats_out,
        "mat_order": mat_names,
        "verts_by_mat": verts_by_mat,
        "verts_by_pos": verts_by_pos,
        "uvs_by_pos": uvs_by_pos,
        "attr_by_mat": attr_by_mat,
    }


def _compare_nested(a, b, path="", tol=2e-4):
    errs = []
    if isinstance(a, dict) and isinstance(b, dict):
        for k in sorted(set(a) | set(b)):
            if k not in a:
                errs.append("%s/%s missing in original" % (path, k))
            elif k not in b:
                errs.append("%s/%s missing in new" % (path, k))
            else:
                errs.extend(_compare_nested(a[k], b[k], path + "/" + k, tol))
    elif isinstance(a, (list, tuple)) and isinstance(b, (list, tuple)):
        if len(a) != len(b):
            errs.append("%s length %d vs %d" % (path, len(a), len(b)))
        else:
            for i, (x, y) in enumerate(zip(a, b)):
                errs.extend(_compare_nested(x, y, path + "[%d]" % i, tol))
    elif isinstance(a, (int, float)) and isinstance(b, (int, float)):
        if abs(float(a) - float(b)) > tol:
            errs.append("%s %r vs %r" % (path, a, b))
    else:
        if a != b:
            errs.append("%s %r vs %r" % (path, a, b))
    return errs


def _compare_normals(orig, new, tol=6e-4):
    """逐 (材质, 位置) 匹配法线（多法线时贪心最近匹配）。"""
    maxd = 0.0
    unmatched = 0
    keys = set(orig["verts_by_mat"]) | set(new["verts_by_mat"])
    for k in keys:
        la = list(orig["verts_by_mat"].get(k, []))
        lb = list(new["verts_by_mat"].get(k, []))
        if len(la) != len(lb):
            unmatched += abs(len(la) - len(lb))
            continue
        if len(la) <= 12:
            # 小多重集用精确最小化最大误差
            best = 1e9
            for perm in itertools.permutations(range(len(lb))):
                d = 0.0
                for i, j in enumerate(perm):
                    dd = max(abs(x - y) for x, y in zip(la[i], lb[j]))
                    if dd > d:
                        d = dd
                        if d >= best:
                            break
                if d < best:
                    best = d
                if best <= tol:
                    break
            maxd = max(maxd, best)
        else:
            rem = list(lb)
            for x in la:
                j = min(range(len(rem)), key=lambda q: max(abs(u - v) for u, v in zip(x, rem[q])))
                d = max(abs(u - v) for u, v in zip(x, rem[j]))
                maxd = max(maxd, d)
                rem.pop(j)
    return maxd, unmatched


def expected_hierarchy(spec):
    root = spec["root"]
    body_name = body_mesh_node_name(spec)
    root_children = [body_name] + [j[0] for j in spec["joints"]]
    exp = {root: sorted(root_children)}
    for jname, _ in spec["joints"]:
        exp[jname] = [jname + "_Mesh"]
    exp[body_name] = []
    for jname, _ in spec["joints"]:
        exp[jname + "_Mesh"] = []
    return exp


def self_check(model, spec, backup_path, new_path):
    orig = summarize_glb(backup_path)
    new = summarize_glb(new_path)
    errors = []

    # 1) 根节点 / 层级
    if new["roots"] != [spec["root"]]:
        errors.append("scene roots %r != [%r]" % (new["roots"], spec["root"]))
    exp = expected_hierarchy(spec)
    got_names = set(new["hierarchy"].keys())
    if got_names != set(exp.keys()):
        errors.append("node names mismatch: missing=%r extra=%r" %
                      (sorted(set(exp) - got_names), sorted(got_names - set(exp))))
    for parent, children in exp.items():
        got = new["hierarchy"].get(parent)
        if got is None or sorted(got) != sorted(children):
            errors.append("children of %s: got %r expected %r" % (parent, got, children))
    # 空节点 / mesh 节点类型
    for jname, _ in spec["joints"]:
        if new["kinds"].get(jname) != "empty":
            errors.append("%s should be empty node" % jname)
        if new["kinds"].get(jname + "_Mesh") != "mesh":
            errors.append("%s_Mesh should be mesh node" % jname)
    if new["kinds"].get(spec["root"]) != "empty":
        errors.append("root %s should be empty node" % spec["root"])
    # pivot 平移（根为 Godot pivot；子关节为相对根的位移）
    rp = spec["root_pivot"]
    rt = new["trans"].get(spec["root"], (0, 0, 0))
    for k in range(3):
        if abs(rt[k] - rp[k]) > 1e-5:
            errors.append("root %s translation %r != %r" % (spec["root"], rt, rp))
    for jname, jp in spec["joints"]:
        want = tuple(jp[k] - rp[k] for k in range(3))
        got = new["trans"].get(jname, (0, 0, 0))
        for k in range(3):
            if abs(got[k] - want[k]) > 1e-5:
                errors.append("joint %s translation %r != %r" % (jname, got, want))
    # mesh 节点局部平移 = -pivot（保证世界几何不变）
    body_name = body_mesh_node_name(spec)
    if body_name in new["trans"]:
        for k in range(3):
            if abs(new["trans"][body_name][k] + rp[k]) > 1e-4:
                errors.append("body mesh translation %r != %r" % (new["trans"][body_name], tuple(-v for v in rp)))
    for jname, jp in spec["joints"]:
        mn = jname + "_Mesh"
        for k in range(3):
            if abs(new["trans"].get(mn, (0, 0, 0))[k] + jp[k]) > 1e-4:
                errors.append("%s translation %r != %r" % (mn, new["trans"].get(mn), tuple(-v for v in jp)))

    # 2) 包围盒 / 三角面 / 材质
    bbox_diff = max(abs(a - b) for a, b in zip(orig["bbox_lo"] + orig["bbox_hi"],
                                               new["bbox_lo"] + new["bbox_hi"]))
    if bbox_diff > 1e-4:
        errors.append("bbox diff %.6g > 1e-4 (orig %r..%r, new %r..%r)" %
                      (bbox_diff, orig["bbox_lo"], orig["bbox_hi"], new["bbox_lo"], new["bbox_hi"]))
    if orig["tris"] != new["tris"]:
        errors.append("tri count %d -> %d" % (orig["tris"], new["tris"]))
    if orig["tris_by_mat"] != new["tris_by_mat"]:
        errors.append("per-material tris mismatch: %r vs %r" % (orig["tris_by_mat"], new["tris_by_mat"]))
    if len(orig["materials"]) != len(new["materials"]):
        errors.append("material count %d -> %d" % (len(orig["materials"]), len(new["materials"])))
    if set(orig["materials"]) != set(new["materials"]):
        errors.append("material names mismatch: %r vs %r" %
                      (sorted(orig["materials"]), sorted(new["materials"])))
    else:
        for mn in orig["materials"]:
            errs = _compare_nested(orig["materials"][mn], new["materials"][mn], "mat:" + str(mn))
            errors.extend(errs)
    # 属性：有 UV 的保持有，无 UV 的不多出 TEXCOORD_0
    for mn in set(orig["attr_by_mat"]) | set(new["attr_by_mat"]):
        oa = orig["attr_by_mat"].get(mn, set())
        na = new["attr_by_mat"].get(mn, set())
        if ("TEXCOORD_0" in oa) != ("TEXCOORD_0" in na):
            errors.append("TEXCOORD_0 presence mismatch for %s: %r vs %r" % (mn, sorted(oa), sorted(na)))
        if "NORMAL" not in na:
            errors.append("NORMAL missing for material %s" % mn)

    # 3) 顶点位置（逐材质）与法线、UV
    if orig["verts_by_pos"] != new["verts_by_pos"]:
        errors.append("vertex position multiset mismatch (per material)")
    nrm_max, nrm_unmatched = _compare_normals(orig, new)
    if nrm_unmatched:
        errors.append("normal multiset unmatched %d" % nrm_unmatched)
    if nrm_max > 6e-4:
        errors.append("normal max diff %.6g > 6e-4" % nrm_max)
    # UV
    orig_has_uv = any("TEXCOORD_0" in a for a in orig["attr_by_mat"].values())
    new_has_uv = any("TEXCOORD_0" in a for a in new["attr_by_mat"].values())
    uv_max = 0.0
    if orig_has_uv != new_has_uv:
        errors.append("UV presence mismatch")
    elif orig_has_uv:
        keys = set(orig["uvs_by_pos"]) | set(new["uvs_by_pos"])
        for k in keys:
            la = sorted(orig["uvs_by_pos"].get(k, []))
            lb = sorted(new["uvs_by_pos"].get(k, []))
            if len(la) != len(lb):
                errors.append("uv count mismatch at %r" % (k,))
                break
            for a, b in zip(la, lb):
                uv_max = max(uv_max, max(abs(x - y) for x, y in zip(a, b)))
        if uv_max > 1e-4:
            errors.append("uv max diff %.6g" % uv_max)

    # 统计节点/面数
    n_nodes = len(new["hierarchy"])
    return {
        "ok": not errors,
        "errors": errors,
        "bbox_diff": bbox_diff,
        "normal_diff": nrm_max,
        "uv_diff": uv_max,
        "tris": new["tris"],
        "mats": len(new["materials"]),
        "nodes": n_nodes,
        "verts": sum(new["verts_by_pos"].values()),
        "size_before": orig["size"],
        "size_after": new["size"],
    }


# ------------------------------------------------------------------ 主流程
def backup_original(model):
    os.makedirs(BACKUP_DIR, exist_ok=True)
    src = os.path.join(MONSTER_DIR, model + ".glb")
    dst = os.path.join(BACKUP_DIR, model + ".glb")
    if not os.path.exists(dst):
        shutil.copy2(src, dst)
        return dst, True
    return dst, False


def rig_model(model):
    spec = SPECS[model]
    src = os.path.join(MONSTER_DIR, model + ".glb")
    backup_path, created = backup_original(model)
    os.makedirs(TMP_OUT_DIR, exist_ok=True)
    tmp_out = os.path.join(TMP_OUT_DIR, model + ".glb")

    reset_scene()
    base = import_and_join(src)
    comps = world_components(base)
    root, all_objs, groups = build_rig(model, spec, base, comps)
    export_rig(tmp_out, root, all_objs)
    res = self_check(model, spec, backup_path, tmp_out)
    if not res["ok"]:
        print("RIG FAIL %s: %d error(s)" % (model, len(res["errors"])))
        for e in res["errors"][:20]:
            print("    - " + e)
        return None
    os.replace(tmp_out, src)
    group_summary = ", ".join("%s=%d" % (k, len(groups[k]))
                              for k in ["Body"] + [j[0] for j in spec["joints"]] if k in groups)
    print("RIG OK  %-20s root=%-4s joints=%-36s groups=[%s] nodes=%d tris=%d mats=%d bbox_diff=%.1e nrm_diff=%.1e size=%d->%d%s" % (
        model, spec["root"], ",".join(j[0] for j in spec["joints"]), group_summary,
        res["nodes"], res["tris"], res["mats"], res["bbox_diff"], res["normal_diff"],
        res["size_before"], res["size_after"], "" if not created else " (backup created)"))
    return res


# ------------------------------------------------------------------ 渲染验收图
def _srgb_hex(h):
    h = h.lstrip("#")
    def lin(c):
        c = c / 255.0
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return tuple(lin(int(h[i:i + 2], 16)) for i in (0, 2, 4))


def _make_mat(name, color, rough=0.9, emission=None, estr=0.0):
    m = bpy.data.materials.get(name)
    if m is not None:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    col = _srgb_hex(color) if isinstance(color, str) else tuple(color)
    bsdf.inputs["Base Color"].default_value = (*col, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    if emission is not None:
        ecol = _srgb_hex(emission) if isinstance(emission, str) else tuple(emission)
        try:
            bsdf.inputs["Emission Color"].default_value = (*ecol, 1.0)
            bsdf.inputs["Emission Strength"].default_value = estr
        except Exception:
            pass
    return m


def _setup_render(res_x, res_y, samples):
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
    sc.render.resolution_x = int(res_x)
    sc.render.resolution_y = int(res_y)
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
    sc.view_settings.exposure = 0.45
    sc.view_settings.gamma = 1.0
    return sc


def _set_world(color, strength):
    w = bpy.data.worlds.new("RigWorld")
    w.use_nodes = True
    nt = w.node_tree
    bg = None
    for n in nt.nodes:
        if n.type == "BACKGROUND":
            bg = n
            break
    if bg is None:
        bg = nt.nodes.new("ShaderNodeBackground")
        out = nt.nodes.new("ShaderNodeOutputWorld")
        nt.links.new(bg.outputs[0], out.inputs[0])
    bg.inputs[0].default_value = (*color, 1.0)
    bg.inputs[1].default_value = strength
    bpy.context.scene.world = w


def _sun(name, from_pos, energy, color, angle=0.15):
    ld = bpy.data.lights.new(name, "SUN")
    ld.energy = energy
    ld.color = color
    ld.angle = angle
    ob = bpy.data.objects.new(name, ld)
    bpy.context.scene.collection.objects.link(ob)
    d = (-Vector(from_pos)).normalized()
    ob.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    return ob


def _area(name, pos, target, color, energy, size=6.0):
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


def _camera_ortho(pos, target, ortho_width):
    cd = bpy.data.cameras.new("RigCam")
    cam = bpy.data.objects.new("RigCam", cd)
    bpy.context.scene.collection.objects.link(cam)
    cd.type = "ORTHO"
    cd.ortho_scale = ortho_width
    cd.clip_start = 0.1
    cd.clip_end = 300.0
    cam.location = pos
    d = (Vector(target) - Vector(pos)).normalized()
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = cam
    return cam


def _floor(size, color):
    bpy.ops.mesh.primitive_plane_add(size=1.0, location=(0.0, 0.0, -0.002))
    ob = bpy.context.active_object
    ob.name = "StudioFloor"
    ob.scale = (size, size, 1.0)
    mat = _make_mat("StudioFloorMat", color, rough=0.95)
    ob.data.materials.append(mat)
    return ob


def _add_label(text, loc, cam_rot, size, color_hex="#10131a"):
    cu = bpy.data.curves.new("RigLabel", type="FONT")
    cu.body = text
    cu.size = size
    cu.align_x = "CENTER"
    cu.align_y = "CENTER"
    ob = bpy.data.objects.new("RigLabel", cu)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = loc
    ob.rotation_euler = cam_rot
    mat = _make_mat("RigLabelMat", color_hex, rough=1.0, emission=color_hex, estr=0.8)
    cu.materials.append(mat)
    try:
        ob.visible_shadow = False
    except Exception:
        pass
    return ob


def _apply_pose(new_objs, pose):
    """pose: {joint_name: [(axis_godot, angle_rad), ...]}"""
    by_base = {}
    for o in new_objs:
        base = o.name.split(".")[0]
        by_base.setdefault(base, o)
    for jname, rots in (pose or {}).items():
        ob = by_base.get(jname)
        if ob is None:
            raise RuntimeError("pose joint not found: " + jname)
        q = Quaternion((1.0, 0.0, 0.0, 0.0))
        for axis, ang in rots:
            q = Quaternion(g_axis_to_blender(axis), ang) @ q
        ob.rotation_mode = "QUATERNION"
        ob.rotation_quaternion = q


def _import_rigged_copy(path, root_name):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    root = None
    for o in new:
        if o.parent is None and o.name.split(".")[0] == root_name and o.type == "EMPTY":
            root = o
            break
    if root is None:
        raise RuntimeError("root %s not found after importing %s" % (root_name, path))
    return new, root


def render_acceptance():
    os.makedirs(REPORT_DIR, exist_ok=True)
    os.makedirs(TMP_OUT_DIR, exist_ok=True)

    # ---------------- 人形怪：4 个模型 × 默认/走路姿势 ----------------
    human = ["shard_guardian", "reflection_linzhou", "shard_knight", "crystal_golem"]
    reset_scene()
    sc = _setup_render(2240, 620, 32)
    _set_world((0.42, 0.48, 0.58), 0.75)
    _floor(160.0, "#6f7a89")
    _sun("Key", (10.0, -14.0, 16.0), 2.6, (1.0, 0.96, 0.90), 0.18)
    _sun("Fill", (-12.0, -8.0, 8.0), 1.0, (0.72, 0.82, 1.0), 0.5)
    _sun("Rim", (2.0, 14.0, 10.0), 1.4, (0.80, 0.90, 1.0), 0.4)
    _area("Top", (0.0, -1.0, 9.0), (0.0, 0.0, 1.0), (1.0, 0.97, 0.92), 260.0, 10.0)
    target = Vector((0.0, 0.0, 1.20))
    cam = _camera_ortho(target + Vector((14.5, -11.2, 7.6)), target, 16.6)
    bpy.context.view_layer.update()
    q = cam.matrix_world.to_quaternion()
    right = q @ Vector((1.0, 0.0, 0.0))
    right_h = Vector((right.x, right.y, 0.0)).normalized()
    up = q @ Vector((0.0, 1.0, 0.0))
    entries = []
    for m in human:
        entries.append((m, "default", None, m + "\ndefault"))
        entries.append((m, "walk pose", SPECS[m]["pose"], m + "\nwalk pose"))
    n = len(entries)
    spacing = 1.98
    for i, (m, pname, pose, label) in enumerate(entries):
        off = (i - (n - 1) * 0.5) * spacing
        pos = right_h * off
        new, root = _import_rigged_copy(os.path.join(MONSTER_DIR, m + ".glb"), SPECS[m]["root"])
        _apply_pose(new, pose)
        root.location += Vector((pos.x, pos.y, 0.0))
        _add_label(label, Vector((pos.x, pos.y, 0.0)) + up * 2.46, cam.rotation_euler, 0.16)
        bpy.context.view_layer.update()
    out_h = os.path.join(REPORT_DIR, "v28_monster_rigs_humanoids.png")
    sc.render.filepath = out_h
    bpy.ops.render.render(write_still=True)
    print("RENDER %s (%d bytes)" % (out_h, os.path.getsize(out_h) if os.path.exists(out_h) else 0))

    # ---------------- 扩展怪：镜蛛 / 回音蝠 / 伪镜匣 ----------------
    ext = ["glass_spider", "echo_bat", "mimic_chest"]
    reset_scene()
    sc = _setup_render(1920, 580, 32)
    _set_world((0.42, 0.48, 0.58), 0.75)
    _floor(160.0, "#6f7a89")
    _sun("Key", (10.0, -14.0, 16.0), 2.6, (1.0, 0.96, 0.90), 0.18)
    _sun("Fill", (-12.0, -8.0, 8.0), 1.0, (0.72, 0.82, 1.0), 0.5)
    _sun("Rim", (2.0, 14.0, 10.0), 1.4, (0.80, 0.90, 1.0), 0.4)
    _area("Top", (0.0, -1.0, 9.0), (0.0, 0.0, 0.8), (1.0, 0.97, 0.92), 220.0, 10.0)
    target = Vector((0.0, 0.0, 0.82))
    cam = _camera_ortho(target + Vector((14.5, -11.2, 7.6)), target, 12.2)
    bpy.context.view_layer.update()
    q = cam.matrix_world.to_quaternion()
    right = q @ Vector((1.0, 0.0, 0.0))
    right_h = Vector((right.x, right.y, 0.0)).normalized()
    up = q @ Vector((0.0, 1.0, 0.0))
    entries = []
    for m in ext:
        entries.append((m, "default", None, m + "\ndefault"))
        entries.append((m, "pose", SPECS[m]["pose"], m + "\npose"))
    n = len(entries)
    spacing = 2.0
    for i, (m, pname, pose, label) in enumerate(entries):
        off = (i - (n - 1) * 0.5) * spacing
        pos = right_h * off
        new, root = _import_rigged_copy(os.path.join(MONSTER_DIR, m + ".glb"), SPECS[m]["root"])
        _apply_pose(new, pose)
        root.location += Vector((pos.x, pos.y, 0.0))
        _add_label(label, Vector((pos.x, pos.y, 0.0)) + up * 1.78, cam.rotation_euler, 0.15)
        bpy.context.view_layer.update()
    out_e = os.path.join(REPORT_DIR, "v28_monster_rigs_ext.png")
    sc.render.filepath = out_e
    bpy.ops.render.render(write_still=True)
    print("RENDER %s (%d bytes)" % (out_e, os.path.getsize(out_e) if os.path.exists(out_e) else 0))


# ------------------------------------------------------------------ 入口
def parse_args():
    argv = sys.argv
    args = argv[argv.index("--") + 1:] if "--" in argv else []
    opts = {"render": False, "only": None, "samples": None}
    i = 0
    while i < len(args):
        a = args[i]
        if a == "--render":
            opts["render"] = True
        elif a.startswith("--only="):
            opts["only"] = [s for s in a.split("=", 1)[1].split(",") if s]
        elif a == "--only" and i + 1 < len(args):
            i += 1
            opts["only"] = [s for s in args[i].split(",") if s]
        elif a.startswith("--samples="):
            opts["samples"] = int(a.split("=", 1)[1])
        i += 1
    return opts


def main():
    opts = parse_args()
    models = opts["only"] or MODEL_ORDER
    bad = [m for m in models if m not in SPECS]
    if bad:
        raise SystemExit("unknown models: %r" % bad)
    failures = []
    for m in models:
        res = rig_model(m)
        if res is None:
            failures.append(m)
    if failures:
        raise SystemExit("RIG FAILED: %r" % failures)
    if opts["render"]:
        render_acceptance()
    print("MONSTER_RIGS OK models=%d%s" % (len(models), " rendered=1" if opts["render"] else ""))


if __name__ == "__main__":
    main()
