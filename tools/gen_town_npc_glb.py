# -*- coding: utf-8 -*-
"""《破裂的世界》城镇 NPC 低模生成脚本（纯 Python，无需 Blender）
用法：python tools/gen_town_npc_glb.py
产出：assets/models/characters/town_*.glb（10 个镇民 NPC：超市老板娘 / 店员 / 广场大爷 / 公园大爷等）
结构：与 tools/gen_models.py 导出的学生模型一致的分件关节层级（Hips → Head / ArmL→ForeL / ArmR→ForeR / LegL / LegR），
      每个部件一个盒子网格，纯色材质（baseColorFactor），面朝 -Y（Blender）→ glTF 导出后 +Z 朝前，脚底 y≈0。
"""
import json
import os
import struct

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "models", "characters")


def srgb_to_linear(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hexlin(h):
    h = h.lstrip("#")
    return [round(srgb_to_linear(int(h[i:i + 2], 16)), 5) for i in (0, 2, 4)] + [1.0]


def box_data(sx, sy, sz):
    hx, hy, hz = sx * 0.5, sy * 0.5, sz * 0.5
    faces = [
        ((0, 0, 1), [(-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz)]),
        ((0, 0, -1), [(hx, -hy, -hz), (-hx, -hy, -hz), (-hx, hy, -hz), (hx, hy, -hz)]),
        ((1, 0, 0), [(hx, -hy, hz), (hx, -hy, -hz), (hx, hy, -hz), (hx, hy, hz)]),
        ((-1, 0, 0), [(-hx, -hy, -hz), (-hx, -hy, hz), (-hx, hy, hz), (-hx, hy, -hz)]),
        ((0, 1, 0), [(-hx, hy, hz), (hx, hy, hz), (hx, hy, -hz), (-hx, hy, -hz)]),
        ((0, -1, 0), [(-hx, -hy, -hz), (hx, -hy, -hz), (hx, -hy, hz), (-hx, -hy, hz)]),
    ]
    pos, nrm, idx = [], [], []
    for n, verts in faces:
        base = len(pos)
        for v in verts:
            pos.append(v)
            nrm.append(n)
        idx += [base, base + 1, base + 2, base, base + 2, base + 3]
    return pos, nrm, idx


def build_glb(spec):
    """spec: id, height, jacket, jacket_dark, pants, hair, hair_style, shoe, skin, shirt, apron, skirt, skirt_color, hat, hat_color, glasses, collar"""
    s = spec.get("height", 1.70) / 1.70
    colors = {}

    def mat(color):
        if color not in colors:
            colors[color] = len(colors)
        return colors[color]

    mats_order = []

    def mat_idx(color):
        i = mat(color)
        if color not in mats_order:
            mats_order.append(color)
        return i

    meshes = []      # {name, pos, nrm, idx, mat}
    nodes = []       # dict(name, translation, mesh, children)

    def add_mesh(name, size, color, translation):
        p, n, ix = box_data(size[0] * s, size[1] * s, size[2] * s)
        mi = len(meshes)
        meshes.append({"name": name, "pos": p, "nrm": n, "idx": ix, "mat": mat_idx(color)})
        ni = len(nodes)
        nodes.append({"name": name, "translation": [translation[0] * s, translation[1] * s, translation[2] * s], "mesh": mi})
        return ni

    def add_joint(name, translation):
        ni = len(nodes)
        nodes.append({"name": name, "translation": [translation[0] * s, translation[1] * s, translation[2] * s], "children": []})
        return ni

    def set_children(parent, kids):
        nodes[parent]["children"] = kids

    skin = spec.get("skin", "#e8c48f")
    hair = spec.get("hair", "#1c1c22")
    jacket = spec.get("jacket", "#3a4a66")
    jacket_d = spec.get("jacket_dark", "#26344a")
    pants = spec.get("pants", "#22242c")
    shoe = spec.get("shoe", "#2a2a2e")
    shirt = spec.get("shirt", "#e8e8e4")
    hair_style = spec.get("hair_style", "short")

    # ---- Hips 下的部件
    hips = add_joint("Hips", (0, 0.8718, 0))
    kids = []

    # 躯干（节点位置 = 网格中心相对 Hips）
    kids.append(add_mesh("torso", (0.358, 0.562, 0.194), jacket, (0, 0.242, 0)))
    # 上衣下摆
    kids.append(add_mesh("hem", (0.33, 0.096, 0.204), jacket_d, (0, 0.0, 0)))
    # 脖子 / 领子
    kids.append(add_mesh("neck", (0.096, 0.088, 0.096), skin, (0, 0.5376, 0)))
    kids.append(add_mesh("collar", (0.106, 0.072, 0.03), shirt, (0, 0.4892, 0.093)))
    # 围裙 / 裙子
    if spec.get("apron"):
        kids.append(add_mesh("apron", (0.30, 0.50, 0.035), spec["apron"], (0, 0.10, 0.108)))
        kids.append(add_mesh("apron_top", (0.20, 0.22, 0.035), spec["apron"], (0, 0.36, 0.104)))
    if spec.get("skirt"):
        kids.append(add_mesh("skirt", (0.40, 0.34, 0.28), spec.get("skirt_color", "#2a3048"), (0, -0.15, 0)))

    # ---- 手臂
    arm_l = add_joint("ArmL", (-0.208, 0.504, 0))
    fore_l = add_joint("ForeL", (-0.0068, -0.271, 0))
    set_children(arm_l, [fore_l, add_mesh("upper_arm", (0.106, 0.29, 0.112), jacket, (0, -0.136, 0))])
    set_children(fore_l, [add_mesh("forearm", (0.092, 0.272, 0.096), jacket, (0, -0.136, 0)),
                          add_mesh("hand", (0.072, 0.096, 0.082), skin, (0, -0.300, 0))])
    arm_r = add_joint("ArmR", (0.208, 0.504, 0))
    fore_r = add_joint("ForeR", (0.0068, -0.271, 0))
    set_children(arm_r, [fore_r, add_mesh("upper_arm.001", (0.106, 0.29, 0.112), jacket, (0, -0.136, 0))])
    set_children(fore_r, [add_mesh("forearm.001", (0.092, 0.272, 0.096), jacket, (0, -0.136, 0)),
                          add_mesh("hand.001", (0.072, 0.096, 0.082), skin, (0, -0.300, 0))])
    kids += [arm_l, arm_r]

    # ---- 头
    head = add_joint("Head", (0, 0.552, 0))
    hk = []
    hk.append(add_mesh("eye", (0.028, 0.030, 0.012), "#16161c", (-0.0407, 0.1259, 0.0959)))
    hk.append(add_mesh("eye.001", (0.028, 0.030, 0.012), "#16161c", (0.0407, 0.1259, 0.0959)))
    hk.append(add_mesh("head", (0.184, 0.214, 0.194), skin, (0, 0.1259, 0)))
    hk.append(add_mesh("hair_top", (0.200, 0.066, 0.210), hair, (0, 0.242, -0.004)))
    hk.append(add_mesh("hair_bangs", (0.190, 0.070, 0.036), hair, (0, 0.188, 0.095)))
    if hair_style == "long":
        hk.append(add_mesh("hair_back", (0.205, 0.330, 0.050), hair, (0, 0.030, -0.096)))
    elif hair_style == "bun":
        hk.append(add_mesh("hair_back", (0.194, 0.126, 0.044), hair, (0, 0.155, -0.097)))
        hk.append(add_mesh("hair_bun", (0.105, 0.105, 0.105), hair, (0, 0.285, -0.070)))
    elif hair_style == "bald":
        hk.append(add_mesh("hair_back", (0.196, 0.070, 0.044), hair, (0, 0.095, -0.097)))
    else:
        hk.append(add_mesh("hair_back", (0.194, 0.126, 0.044), hair, (0, 0.155, -0.097)))
    if spec.get("hat"):
        hc = spec["hat_color"]
        hk.append(add_mesh("hat_brim", (0.34, 0.035, 0.36), hc, (0, 0.272, 0.0)))
        hk.append(add_mesh("hat_crown", (0.20, 0.10, 0.22), hc, (0, 0.325, 0.0)))
    if spec.get("glasses"):
        hk.append(add_mesh("glasses", (0.165, 0.034, 0.014), spec["glasses"], (0, 0.128, 0.100)))
    if spec.get("scarf"):
        hk.append(add_mesh("scarf", (0.20, 0.07, 0.21), spec["scarf"], (0, 0.01, 0.0)))
    set_children(head, hk)
    kids.append(head)

    # ---- 腿
    leg_l = add_joint("LegL", (-0.0944, 0.0, 0))
    set_children(leg_l, [add_mesh("calf", (0.116, 0.388, 0.122), pants, (0.0024, -0.610, 0)),
                         add_mesh("shoe", (0.102, 0.078, 0.242), shoe, (0.0073, -0.833, 0.034)),
                         add_mesh("thigh", (0.146, 0.426, 0.150), pants, (-0.0024, -0.213, 0))])
    leg_r = add_joint("LegR", (0.0944, 0.0, 0))
    set_children(leg_r, [add_mesh("calf.001", (0.116, 0.388, 0.122), pants, (-0.0024, -0.610, 0)),
                         add_mesh("shoe.001", (0.102, 0.078, 0.242), shoe, (-0.0073, -0.833, 0.034)),
                         add_mesh("thigh.001", (0.146, 0.426, 0.150), pants, (0.0024, -0.213, 0))])
    kids += [leg_l, leg_r]
    set_children(hips, kids)

    # 根节点
    root = len(nodes)
    nodes.append({"name": "Scene", "children": [hips]})

    # ---- 组装 glTF
    bin_parts = []
    offset = 0
    accessors = []
    buffer_views = []
    gl_meshes = []
    gl_mats = []

    def add_view(data_bytes, target=None):
        nonlocal offset
        pad = (4 - len(data_bytes) % 4) % 4
        bin_parts.append(data_bytes + b"\x00" * pad)
        bv = {"buffer": 0, "byteOffset": offset, "byteLength": len(data_bytes)}
        if target is not None:
            bv["target"] = target
        buffer_views.append(bv)
        offset += len(data_bytes) + pad
        return len(buffer_views) - 1

    for color in mats_order:
        gl_mats.append({"name": color, "pbrMetallicRoughness": {"baseColorFactor": hexlin(color), "metallicFactor": 0.0, "roughnessFactor": 0.95}})

    for m in meshes:
        p = m["pos"]
        n = m["nrm"]
        ix = m["idx"]
        xs = [v[0] for v in p]
        ys = [v[1] for v in p]
        zs = [v[2] for v in p]
        pos_bytes = b"".join(struct.pack("<3f", *v) for v in p)
        nrm_bytes = b"".join(struct.pack("<3f", *v) for v in n)
        idx_bytes = b"".join(struct.pack("<H", i) for i in ix)
        v_pos = add_view(pos_bytes, 34962)
        v_nrm = add_view(nrm_bytes, 34962)
        v_idx = add_view(idx_bytes, 34963)
        a_pos = len(accessors)
        accessors.append({"bufferView": v_pos, "componentType": 5126, "count": len(p), "type": "VEC3",
                          "min": [round(min(xs), 5), round(min(ys), 5), round(min(zs), 5)],
                          "max": [round(max(xs), 5), round(max(ys), 5), round(max(zs), 5)]})
        a_nrm = len(accessors)
        accessors.append({"bufferView": v_nrm, "componentType": 5126, "count": len(n), "type": "VEC3"})
        a_idx = len(accessors)
        accessors.append({"bufferView": v_idx, "componentType": 5123, "count": len(ix), "type": "SCALAR"})
        gl_meshes.append({"name": m["name"], "primitives": [{
            "attributes": {"POSITION": a_pos, "NORMAL": a_nrm}, "indices": a_idx, "material": m["mat"]}]})

    gltf = {
        "asset": {"version": "2.0", "generator": "pojie-shijie town npc generator"},
        "scene": 0,
        "scenes": [{"name": "Scene", "nodes": [root]}],
        "nodes": nodes,
        "materials": gl_mats,
        "meshes": gl_meshes,
        "accessors": accessors,
        "bufferViews": buffer_views,
        "buffers": [{"byteLength": offset}],
    }
    bin_data = b"".join(bin_parts)
    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    json_bytes += b" " * ((4 - len(json_bytes) % 4) % 4)
    total = 12 + 8 + len(json_bytes) + 8 + len(bin_data)
    out = bytearray()
    out += struct.pack("<4sII", b"glTF", 2, total)
    out += struct.pack("<II", len(json_bytes), 0x4E4F534A) + json_bytes
    out += struct.pack("<II", len(bin_data), 0x004E4942) + bin_data
    return bytes(out)


SPECS = [
    # 超市老板娘 王姐
    dict(id="town_wang_jie", height=1.60, jacket="#8a5a4a", jacket_dark="#6a4438", pants="#3a3038", hair="#2a2020",
         hair_style="bun", apron="#d8c8a8", shoe="#4a3626"),
    # 超市店员 小徐（年轻男店员）
    dict(id="town_xu_clerk", height=1.70, jacket="#3a6a8a", jacket_dark="#2a5070", pants="#2a2e38", hair="#1c1c22",
         hair_style="short", shirt="#e8e8e4", shoe="#22242a"),
    # 广场面摊 老赵
    dict(id="town_lao_zhao", height=1.72, jacket="#d8d2c4", jacket_dark="#b8b2a4", pants="#2a2c34", hair="#3a3028",
         hair_style="short", apron="#5a6a8a", shoe="#2a2a2e"),
    # 广场下棋大爷
    dict(id="town_chess_grandpa", height=1.64, jacket="#4a5a4a", jacket_dark="#364436", pants="#2a2c32", hair="#b8bcc4",
         hair_style="bald", hat=True, hat_color="#2a3038", shoe="#22242a"),
    # 广场散步阿姨
    dict(id="town_walk_aunt", height=1.58, jacket="#8a3a4a", jacket_dark="#6a2c3a", pants="#3a3640", hair="#2c2420",
         hair_style="long", shoe="#3a2e26"),
    # 广场带孙子的爷爷
    dict(id="town_grandpa_kid", height=1.66, jacket="#7a8a9a", jacket_dark="#5a6a7a", pants="#3a3c44", hair="#c8ccd4",
         hair_style="short", glasses="#2a2a2e", shoe="#2a2a2e"),
    # 公园钓鱼大爷
    dict(id="town_fishing_grandpa", height=1.62, jacket="#5a6a4a", jacket_dark="#46543a", pants="#3a3a3a", hair="#c0c4cc",
         hair_style="bald", hat=True, hat_color="#c8b078", shoe="#2a2a2e"),
    # 公园放风筝的阿姨
    dict(id="town_kite_aunt", height=1.60, jacket="#c87a3a", jacket_dark="#a8622c", pants="#3a3640", hair="#2c2420",
         hair_style="long", scarf="#e8d8b0", shoe="#4a3626"),
    # 公园晨跑大叔
    dict(id="town_jog_uncle", height=1.74, jacket="#b84a3a", jacket_dark="#8a3428", pants="#2a303a", hair="#1c1c22",
         hair_style="short", shoe="#e8e6e0"),
    # 菜市场刘婶（超市）
    dict(id="town_liu_shen", height=1.57, jacket="#5a7a8a", jacket_dark="#44606e", pants="#3a3640", hair="#2a2020",
         hair_style="bun", apron="#8a6a4a", hat=True, hat_color="#d8c8a8", shoe="#3a2e26"),
]


def main():
    os.makedirs(OUT, exist_ok=True)
    for spec in SPECS:
        data = build_glb(spec)
        path = os.path.join(OUT, spec["id"] + ".glb")
        with open(path, "wb") as f:
            f.write(data)
        print("WROTE", spec["id"], len(data), "bytes")


if __name__ == "__main__":
    main()
