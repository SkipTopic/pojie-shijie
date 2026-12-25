# -*- coding: utf-8 -*-
"""《破裂的世界》陆昭（lu_zhao）低模生成脚本（纯 Python，无需 Blender）
用法：python tools/gen_lu_zhao_glb.py
产出：assets/models/characters/lu_zhao.glb
结构：与 tools/gen_models.py 导出的学生模型一致的分件关节层级
      （Hips → Head / ArmL→ForeL / ArmR→ForeR / LegL / LegR），纯色材质（baseColorFactor），
      面朝 +Z（glTF 前向），脚底 y≈0，身高约 1.76m，约 500 三角面（角色预算 300–800）。
配色（v2.3 角色卡）：灰白校服 #d8dde6 / 深灰 #3a3f4a / 暗红 #8a2f36（与林昼的深蓝区分）；
细节：扣到最上面一颗的领口、胸袋、右肩挎包、左肋笔记本（游戏设计师）、左手腕旧疤。
"""
import json
import os
import struct

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "models", "characters")
MODEL_ID = "lu_zhao"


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


def build_glb(height=1.76):
    s = height / 1.70
    colors = {}
    mats_order = []

    def mat_idx(color):
        if color not in colors:
            colors[color] = len(colors)
            mats_order.append(color)
        return colors[color]

    meshes = []
    nodes = []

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

    # ---- 配色（灰白 / 深灰 / 暗红）
    skin = "#e6b88f"
    hair = "#16161c"
    hair_part = "#2b2b34"
    jacket = "#d8dde6"
    jacket_d = "#3a3f4a"
    pants = "#23262e"
    shoe = "#141418"
    shirt = "#8a2f36"
    eye = "#16161c"
    scar = "#ecebe6"

    # ---- Hips 与躯干
    hips = add_joint("Hips", (0, 0.8718, 0))
    kids = []
    kids.append(add_mesh("torso", (0.358, 0.562, 0.194), jacket, (0, 0.242, 0)))
    kids.append(add_mesh("hem", (0.33, 0.096, 0.204), jacket_d, (0, 0.0, 0)))
    kids.append(add_mesh("belt", (0.33, 0.045, 0.205), jacket_d, (0, 0.035, 0)))
    kids.append(add_mesh("neck", (0.096, 0.088, 0.096), skin, (0, 0.5376, 0)))
    # 扣到最上面一颗的高领（暗红）
    kids.append(add_mesh("collar", (0.112, 0.078, 0.038), shirt, (0, 0.492, 0.094)))
    # 门襟与三颗扣子
    kids.append(add_mesh("placket", (0.030, 0.40, 0.014), jacket_d, (0, 0.26, 0.098)))
    for i, by in enumerate((0.40, 0.31, 0.22)):
        kids.append(add_mesh("button_%d" % i, (0.022, 0.022, 0.014), shirt, (0, by, 0.104)))
    # 胸袋
    kids.append(add_mesh("pocket_l", (0.070, 0.055, 0.012), jacket_d, (-0.105, 0.33, 0.098)))
    kids.append(add_mesh("pocket_r", (0.070, 0.055, 0.012), jacket_d, (0.105, 0.33, 0.098)))
    # 斜挎带（右肩到左肋）+ 右侧挎包
    kids.append(add_mesh("strap_front", (0.028, 0.42, 0.014), jacket_d, (0.11, 0.30, 0.099)))
    kids.append(add_mesh("strap_back", (0.028, 0.42, 0.014), jacket_d, (0.11, 0.30, -0.099)))
    kids.append(add_mesh("bag", (0.075, 0.18, 0.24), jacket_d, (0.205, 0.02, -0.01)))
    kids.append(add_mesh("bag_flap", (0.080, 0.060, 0.25), shirt, (0.205, 0.095, -0.005)))
    # 左肋夹着的笔记本（画满关卡草图/怪物设定）
    kids.append(add_mesh("notebook", (0.045, 0.20, 0.15), shirt, (-0.195, 0.24, -0.02)))
    kids.append(add_mesh("notebook_pages", (0.048, 0.18, 0.13), "#e8e8e4", (-0.198, 0.24, -0.02)))

    # ---- 手臂（ArmL → ForeL / ArmR → ForeR）
    arm_l = add_joint("ArmL", (-0.208, 0.504, 0))
    fore_l = add_joint("ForeL", (-0.0068, -0.271, 0))
    set_children(arm_l, [fore_l,
                         add_mesh("upper_arm", (0.106, 0.29, 0.112), jacket, (0, -0.136, 0)),
                         add_mesh("shoulder_l", (0.118, 0.060, 0.124), jacket_d, (0, -0.010, 0))])
    set_children(fore_l, [add_mesh("forearm", (0.092, 0.272, 0.096), jacket, (0, -0.136, 0)),
                          add_mesh("cuff_l", (0.098, 0.045, 0.102), jacket_d, (0, -0.248, 0)),
                          add_mesh("wrist_scar", (0.075, 0.018, 0.086), scar, (0, -0.283, 0)),
                          add_mesh("hand", (0.072, 0.096, 0.082), skin, (0, -0.300, 0))])
    arm_r = add_joint("ArmR", (0.208, 0.504, 0))
    fore_r = add_joint("ForeR", (0.0068, -0.271, 0))
    set_children(arm_r, [fore_r,
                         add_mesh("upper_arm.001", (0.106, 0.29, 0.112), jacket, (0, -0.136, 0)),
                         add_mesh("shoulder_r", (0.118, 0.060, 0.124), jacket_d, (0, -0.010, 0))])
    set_children(fore_r, [add_mesh("forearm.001", (0.092, 0.272, 0.096), jacket, (0, -0.136, 0)),
                          add_mesh("cuff_r", (0.098, 0.045, 0.102), jacket_d, (0, -0.248, 0)),
                          add_mesh("hand.001", (0.072, 0.096, 0.082), skin, (0, -0.300, 0))])
    kids += [arm_l, arm_r]

    # ---- 头（黑色短发、侧分、眉眼偏冷）
    head = add_joint("Head", (0, 0.552, 0))
    hk = []
    hk.append(add_mesh("head", (0.184, 0.214, 0.194), skin, (0, 0.1259, 0)))
    hk.append(add_mesh("eye", (0.028, 0.030, 0.012), eye, (-0.0407, 0.1259, 0.0959)))
    hk.append(add_mesh("eye.001", (0.028, 0.030, 0.012), eye, (0.0407, 0.1259, 0.0959)))
    hk.append(add_mesh("brow", (0.040, 0.010, 0.012), hair, (-0.041, 0.156, 0.0965)))
    hk.append(add_mesh("brow.001", (0.040, 0.010, 0.012), hair, (0.041, 0.156, 0.0965)))
    hk.append(add_mesh("hair_top", (0.200, 0.066, 0.210), hair, (0, 0.242, -0.004)))
    hk.append(add_mesh("hair_bangs", (0.190, 0.070, 0.036), hair, (0, 0.188, 0.095)))
    hk.append(add_mesh("hair_side_l", (0.030, 0.105, 0.185), hair, (-0.093, 0.195, -0.004)))
    hk.append(add_mesh("hair_side_r", (0.030, 0.105, 0.185), hair, (0.093, 0.195, -0.004)))
    hk.append(add_mesh("hair_back", (0.194, 0.150, 0.044), hair, (0, 0.150, -0.097)))
    hk.append(add_mesh("hair_part", (0.075, 0.012, 0.170), hair_part, (-0.035, 0.272, -0.004)))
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

    tris_total = 0
    for m in meshes:
        p = m["pos"]
        n = m["nrm"]
        ix = m["idx"]
        tris_total += len(ix) // 3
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
        "asset": {"version": "2.0", "generator": "pojie-shijie lu_zhao generator"},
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
    return bytes(out), tris_total, len(gl_meshes)


def main():
    os.makedirs(OUT, exist_ok=True)
    data, tris, nboxes = build_glb()
    path = os.path.join(OUT, MODEL_ID + ".glb")
    with open(path, "wb") as f:
        f.write(data)
    print("WROTE", MODEL_ID, len(data), "bytes tris=%d boxes=%d -> %s" % (tris, nboxes, path))


if __name__ == "__main__":
    main()
