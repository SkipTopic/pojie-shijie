# -*- coding: utf-8 -*-
"""《破裂的世界》黑衣人低模生成脚本（纯 Python，无需 Blender）
用法：python tools/gen_man_in_black_glb.py
产出：assets/models/characters/man_in_black.glb（序章 · 七年前研究所撞人过场的黑衣人）

结构：与 tools/gen_town_npc_glb.py / tools/gen_models.py 完全一致的分件关节层级
      Hips → Head / ArmL→ForeL / ArmR→ForeR / LegL / LegR；每个部件一个盒子网格，纯色材质 baseColorFactor，
      面朝 -Y（Blender）→ glTF 导出后 +Z 朝前，脚底 y≈0，身高约 1.80m。

外观：黑色西装外套 + 黑西裤 + 黑皮鞋 + 白衬衫领口/袖口 + 深色领带 + 深色墨镜 + 黑色短发。
独立脚本（不修改 gen_town_npc_glb.py，避免重跑覆盖已有 town_*.glb）。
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
    s = spec.get("height", 1.80) / 1.70
    colors = {}
    mats_order = []

    def mat_idx(color):
        if color not in colors:
            colors[color] = len(colors)
            mats_order.append(color)
        return colors[color]

    meshes = []      # {name, pos, nrm, idx, mat}
    nodes = []       # {name, translation, mesh, children}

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

    skin = spec.get("skin", "#e2b98c")
    hair = spec.get("hair", "#0d0d12")
    jacket = spec.get("jacket", "#15171e")
    jacket_d = spec.get("jacket_dark", "#0e1015")
    lapel = spec.get("lapel", "#20242e")
    pants = spec.get("pants", "#101218")
    shoe = spec.get("shoe", "#060608")
    shirt = spec.get("shirt", "#eceae4")
    tie = spec.get("tie", "#301318")
    lens = spec.get("sunglasses", "#0a0a0e")
    lens_frame = spec.get("sunglasses_frame", "#1a1a20")

    # ---- Hips 下的部件（节点位置 = 网格中心相对 Hips）
    hips = add_joint("Hips", (0, 0.8718, 0))
    kids = []
    kids.append(add_mesh("torso", (0.358, 0.562, 0.194), jacket, (0, 0.242, 0)))
    kids.append(add_mesh("hem", (0.33, 0.096, 0.204), jacket_d, (0, 0.0, 0)))
    kids.append(add_mesh("neck", (0.096, 0.088, 0.096), skin, (0, 0.5376, 0)))
    # 白衬衫领口 + 前襟 V 区 + 深色领带 + 西装翻领
    kids.append(add_mesh("collar", (0.112, 0.074, 0.036), shirt, (0, 0.4892, 0.095)))
    kids.append(add_mesh("shirt_front", (0.10, 0.17, 0.024), shirt, (0, 0.435, 0.100)))
    kids.append(add_mesh("tie_knot", (0.058, 0.048, 0.028), tie, (0, 0.474, 0.113)))
    kids.append(add_mesh("tie_body", (0.050, 0.275, 0.022), tie, (0, 0.322, 0.115)))
    kids.append(add_mesh("lapel_l", (0.052, 0.265, 0.024), lapel, (-0.070, 0.385, 0.099)))
    kids.append(add_mesh("lapel_r", (0.052, 0.265, 0.024), lapel, (0.070, 0.385, 0.099)))
    # 西装纽扣
    kids.append(add_mesh("button_1", (0.030, 0.030, 0.020), jacket_d, (0.0, 0.165, 0.101)))
    kids.append(add_mesh("button_2", (0.030, 0.030, 0.020), jacket_d, (0.0, 0.085, 0.101)))

    # ---- 手臂
    arm_l = add_joint("ArmL", (-0.208, 0.504, 0))
    fore_l = add_joint("ForeL", (-0.0068, -0.271, 0))
    set_children(arm_l, [fore_l, add_mesh("upper_arm", (0.108, 0.29, 0.114), jacket, (0, -0.136, 0))])
    set_children(fore_l, [
        add_mesh("forearm", (0.092, 0.272, 0.096), jacket, (0, -0.136, 0)),
        add_mesh("cuff_l", (0.100, 0.034, 0.102), shirt, (0, -0.258, 0)),
        add_mesh("hand", (0.072, 0.096, 0.082), skin, (0, -0.300, 0)),
    ])
    arm_r = add_joint("ArmR", (0.208, 0.504, 0))
    fore_r = add_joint("ForeR", (0.0068, -0.271, 0))
    set_children(arm_r, [fore_r, add_mesh("upper_arm.001", (0.108, 0.29, 0.114), jacket, (0, -0.136, 0))])
    set_children(fore_r, [
        add_mesh("forearm.001", (0.092, 0.272, 0.096), jacket, (0, -0.136, 0)),
        add_mesh("cuff_r", (0.100, 0.034, 0.102), shirt, (0, -0.258, 0)),
        add_mesh("hand.001", (0.072, 0.096, 0.082), skin, (0, -0.300, 0)),
    ])
    kids += [arm_l, arm_r]

    # ---- 头（黑色短发 + 深色墨镜）
    head = add_joint("Head", (0, 0.552, 0))
    hk = []
    hk.append(add_mesh("eye", (0.028, 0.030, 0.012), "#16161c", (-0.0407, 0.1259, 0.0959)))
    hk.append(add_mesh("eye.001", (0.028, 0.030, 0.012), "#16161c", (0.0407, 0.1259, 0.0959)))
    hk.append(add_mesh("head", (0.184, 0.214, 0.194), skin, (0, 0.1259, 0)))
    hk.append(add_mesh("hair_top", (0.204, 0.070, 0.214), hair, (0, 0.245, -0.004)))
    hk.append(add_mesh("hair_bangs", (0.194, 0.066, 0.038), hair, (0, 0.195, 0.096)))
    hk.append(add_mesh("hair_back", (0.198, 0.132, 0.046), hair, (0, 0.150, -0.098)))
    hk.append(add_mesh("hair_side_l", (0.030, 0.110, 0.140), hair, (-0.092, 0.185, 0.020)))
    hk.append(add_mesh("hair_side_r", (0.030, 0.110, 0.140), hair, (0.092, 0.185, 0.020)))
    # 墨镜：镜框 + 双镜片 + 鼻梁
    hk.append(add_mesh("glasses_frame", (0.180, 0.050, 0.020), lens_frame, (0, 0.130, 0.098)))
    hk.append(add_mesh("lens_l", (0.074, 0.038, 0.020), lens, (-0.043, 0.130, 0.106)))
    hk.append(add_mesh("lens_r", (0.074, 0.038, 0.020), lens, (0.043, 0.130, 0.106)))
    hk.append(add_mesh("glasses_bridge", (0.030, 0.016, 0.022), lens_frame, (0, 0.136, 0.106)))
    set_children(head, hk)
    kids.append(head)

    # ---- 腿
    leg_l = add_joint("LegL", (-0.0944, 0.0, 0))
    set_children(leg_l, [
        add_mesh("calf", (0.116, 0.388, 0.122), pants, (0.0024, -0.610, 0)),
        add_mesh("shoe", (0.102, 0.078, 0.242), shoe, (0.0073, -0.833, 0.034)),
        add_mesh("thigh", (0.146, 0.426, 0.150), pants, (-0.0024, -0.213, 0)),
    ])
    leg_r = add_joint("LegR", (0.0944, 0.0, 0))
    set_children(leg_r, [
        add_mesh("calf.001", (0.116, 0.388, 0.122), pants, (-0.0024, -0.610, 0)),
        add_mesh("shoe.001", (0.102, 0.078, 0.242), shoe, (-0.0073, -0.833, 0.034)),
        add_mesh("thigh.001", (0.146, 0.426, 0.150), pants, (0.0024, -0.213, 0)),
    ])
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
        "asset": {"version": "2.0", "generator": "pojie-shijie man-in-black generator"},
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
    # 黑衣人：黑色西装 + 黑西裤 + 黑皮鞋 + 白衬衫领口/袖口 + 深色领带 + 深色墨镜 + 黑色短发，约 1.80m
    dict(id="man_in_black", height=1.80, jacket="#15171e", jacket_dark="#0e1015", lapel="#20242e",
         pants="#101218", shoe="#060608", hair="#0d0d12", hair_style="short",
         shirt="#eceae4", tie="#301318", skin="#e2b98c", sunglasses="#0a0a0e", sunglasses_frame="#1a1a20"),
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
