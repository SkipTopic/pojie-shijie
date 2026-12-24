# -*- coding: utf-8 -*-
"""《破裂的世界》武器低模生成脚本（纯 Python，无需 Blender）
用法：python tools/gen_weapon_glb.py
产出：assets/models/weapons/<id>.glb（10 把 3D 武器模型）

约定：握把中心位于原点，武器指向 +Y（枪口/刀尖朝 +Y），面朝 +Z 为厚度方向。
角色挂载时由 CharacterRig 把 +Y 对齐到右手前臂方向（冷兵器斜握 / 热武器瞄准时枪口朝前）。
风格与角色/怪物一致：纯盒子低模 + 纯色材质 baseColorFactor。
"""
import json
import os
import math
import struct

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "models", "weapons")


def srgb_to_linear(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hexlin(h):
    h = h.lstrip("#")
    return [round(srgb_to_linear(int(h[i:i + 2], 16)), 5) for i in (0, 2, 4)] + [1.0]


def rot_vec(v, rot):
    x, y, z = v
    rx, ry, rz = rot
    # X
    if rx != 0.0:
        c, s = math.cos(rx), math.sin(rx)
        y, z = y * c - z * s, y * s + z * c
    # Z
    if rz != 0.0:
        c, s = math.cos(rz), math.sin(rz)
        x, y = x * c - y * s, x * s + y * c
    # Y
    if ry != 0.0:
        c, s = math.cos(ry), math.sin(ry)
        x, z = x * c + z * s, -x * s + z * c
    return (x, y, z)


def box_data(sx, sy, sz, center=(0.0, 0.0, 0.0), rot=(0.0, 0.0, 0.0)):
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
        rn = rot_vec(n, rot)
        for v in verts:
            rv = rot_vec(v, rot)
            pos.append((rv[0] + center[0], rv[1] + center[1], rv[2] + center[2]))
            nrm.append(rn)
        idx += [base, base + 1, base + 2, base, base + 2, base + 3]
    return pos, nrm, idx


def build_glb(parts, gen_name="pojie-shijie weapon generator"):
    """parts: [{name, size:(x,y,z), color:'#rrggbb', pos:(x,y,z), rot:(rx,ry,rz) 可选}]"""
    colors = {}
    mats_order = []

    def mat_idx(color):
        if color not in colors:
            colors[color] = len(colors)
            mats_order.append(color)
        return colors[color]

    meshes = []
    nodes = []
    for p in parts:
        pos, nrm, idx = box_data(p["size"][0], p["size"][1], p["size"][2],
                                 p.get("pos", (0.0, 0.0, 0.0)), p.get("rot", (0.0, 0.0, 0.0)))
        meshes.append({"name": p["name"], "pos": pos, "nrm": nrm, "idx": idx, "mat": mat_idx(p["color"])})
        nodes.append({"name": p["name"], "mesh": len(meshes) - 1})
    nodes.append({"name": "Weapon", "children": list(range(len(meshes)))})
    root = len(nodes) - 1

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
        gl_mats.append({"name": color, "pbrMetallicRoughness": {"baseColorFactor": hexlin(color), "metallicFactor": 0.0, "roughnessFactor": 0.7}})

    for m in meshes:
        p = m["pos"]
        n = m["nrm"]
        ix = m["idx"]
        xs = [v[0] for v in p]
        ys = [v[1] for v in p]
        zs = [v[2] for v in p]
        v_pos = add_view(b"".join(struct.pack("<3f", *v) for v in p), 34962)
        v_nrm = add_view(b"".join(struct.pack("<3f", *v) for v in n), 34962)
        v_idx = add_view(b"".join(struct.pack("<H", i) for i in ix), 34963)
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
        "asset": {"version": "2.0", "generator": gen_name},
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


def P(name, size, color, pos, rot=None):
    d = {"name": name, "size": size, "color": color, "pos": pos}
    if rot is not None:
        d["rot"] = rot
    return d


STEEL = "#cfd6df"
STEEL_L = "#eef2f7"
STEEL_D = "#7a828e"
DARK = "#2c3038"
WOOD = "#6a4a2c"
WOOD_D = "#3a2a1c"
GOLD = "#d9b45a"

SPECS = {
    # 1. 铁管：一截断裂水管 + 两道箍
    "iron_pipe": [
        P("shaft", (0.055, 0.92, 0.055), "#8a9099", (0.0, 0.40, 0.0)),
        P("band_low", (0.072, 0.05, 0.072), "#5c626b", (0.0, 0.09, 0.0)),
        P("band_high", (0.072, 0.05, 0.072), "#5c626b", (0.0, 0.78, 0.0)),
        P("tip", (0.046, 0.06, 0.046), "#b9c0c9", (0.0, 0.885, 0.0)),
    ],
    # 2. 短刀：深色刀柄 + 铜护手 + 窄刃
    "knife": [
        P("handle", (0.04, 0.17, 0.045), "#2b2622", (0.0, -0.02, 0.0)),
        P("pommel", (0.048, 0.03, 0.052), "#b08d4a", (0.0, -0.115, 0.0)),
        P("guard", (0.11, 0.03, 0.06), "#b08d4a", (0.0, 0.075, 0.0)),
        P("blade", (0.068, 0.34, 0.02), STEEL, (0.006, 0.25, 0.0)),
        P("tip", (0.048, 0.07, 0.02), STEEL_L, (0.014, 0.445, 0.0)),
    ],
    # 3. 砍刀：宽厚刀身 + 斜切刀尖
    "machete": [
        P("handle", (0.045, 0.20, 0.05), WOOD_D, (0.0, -0.03, 0.0)),
        P("guard", (0.12, 0.03, 0.062), "#7a6a4a", (0.0, 0.075, 0.0)),
        P("blade", (0.115, 0.46, 0.022), "#c9d1da", (0.025, 0.31, 0.0)),
        P("tip", (0.085, 0.11, 0.022), "#dfe5ec", (0.04, 0.585, 0.0), (0.0, 0.0, -0.22)),
    ],
    # 4. 战斧：长柄 + 宽斧刃 + 背刺
    "axe": [
        P("handle", (0.05, 0.88, 0.055), WOOD, (0.0, 0.36, 0.0)),
        P("grip", (0.06, 0.16, 0.065), WOOD_D, (0.0, 0.0, 0.0)),
        P("head", (0.13, 0.20, 0.06), "#6e7681", (0.0, 0.74, 0.0)),
        P("blade", (0.16, 0.26, 0.036), STEEL, (0.13, 0.74, 0.0)),
        P("edge", (0.036, 0.30, 0.03), STEEL_L, (0.215, 0.74, 0.0)),
        P("spike", (0.10, 0.08, 0.04), "#8a929c", (-0.10, 0.74, 0.0)),
    ],
    # 5. 长剑：十字护手 + 修长剑身 + 血槽
    "sword": [
        P("grip", (0.042, 0.18, 0.05), "#2c2430", (0.0, -0.02, 0.0)),
        P("pommel", (0.06, 0.05, 0.06), GOLD, (0.0, -0.115, 0.0)),
        P("guard", (0.24, 0.045, 0.06), GOLD, (0.0, 0.08, 0.0)),
        P("blade", (0.075, 0.78, 0.022), "#dbe2ea", (0.0, 0.49, 0.0)),
        P("fuller", (0.02, 0.74, 0.028), "#b8c2cf", (0.0, 0.49, 0.0)),
        P("tip", (0.05, 0.09, 0.022), STEEL_L, (0.0, 0.925, 0.0)),
    ],
    # 6. 长枪：长杆 + 红缨 + 枪头
    "spear": [
        P("shaft", (0.04, 1.55, 0.04), WOOD, (0.0, 0.52, 0.0)),
        P("grip", (0.05, 0.18, 0.05), WOOD_D, (0.0, 0.0, 0.0)),
        P("tassel", (0.11, 0.10, 0.09), "#b83a34", (0.0, 1.25, 0.0)),
        P("collar", (0.07, 0.07, 0.07), "#c9a04a", (0.0, 1.32, 0.0)),
        P("head", (0.10, 0.22, 0.03), "#d7dde5", (0.0, 1.46, 0.0)),
        P("tip", (0.055, 0.11, 0.03), STEEL_L, (0.0, 1.62, 0.0)),
    ],
    # 7. 手枪：套筒 + 枪管 + 握把（+Z 方向向下，握在手里）
    "pistol": [
        P("slide", (0.06, 0.26, 0.07), "#3a3f4a", (0.0, 0.14, 0.0)),
        P("barrel", (0.035, 0.10, 0.035), DARK, (0.0, 0.31, -0.005)),
        P("grip", (0.05, 0.16, 0.075), "#4a3526", (0.0, 0.0, 0.075), (-0.16, 0.0, 0.0)),
        P("guard", (0.03, 0.07, 0.05), DARK, (0.0, 0.03, 0.02)),
        P("sight", (0.015, 0.022, 0.015), "#e0b84a", (0.0, 0.275, -0.036)),
    ],
    # 8. 霰弹枪：粗枪管 + 下管 + 泵动护木 + 木托
    "shotgun": [
        P("barrel", (0.075, 0.72, 0.075), "#4a505c", (0.0, 0.30, -0.02)),
        P("tube", (0.035, 0.70, 0.035), DARK, (0.0, 0.30, 0.035)),
        P("receiver", (0.085, 0.18, 0.10), "#5a6270", (0.0, -0.02, 0.0)),
        P("stock", (0.07, 0.26, 0.11), WOOD, (0.0, -0.20, 0.06)),
        P("pump", (0.095, 0.16, 0.095), "#7a5634", (0.0, 0.22, 0.01)),
        P("sight", (0.02, 0.028, 0.02), "#e0b84a", (0.0, 0.665, -0.058)),
    ],
    # 9. AK47：机匣 + 木托木护木 + 弯弹匣 + 导气管
    "ak47": [
        P("receiver", (0.07, 0.34, 0.09), "#3c414c", (0.0, 0.10, 0.0)),
        P("stock", (0.065, 0.28, 0.10), "#7a4a26", (0.0, -0.16, 0.05)),
        P("grip", (0.05, 0.14, 0.065), "#4a2f1c", (0.0, 0.0, 0.085), (-0.2, 0.0, 0.0)),
        P("handguard", (0.075, 0.22, 0.085), "#8a5a2e", (0.0, 0.40, 0.0)),
        P("gas_tube", (0.035, 0.26, 0.04), "#4a505c", (0.0, 0.43, -0.048)),
        P("barrel", (0.032, 0.38, 0.032), DARK, (0.0, 0.68, 0.0)),
        P("front_sight", (0.02, 0.075, 0.03), DARK, (0.0, 0.83, -0.005)),
        P("mag_top", (0.05, 0.15, 0.08), "#b0562a", (0.0, 0.0, 0.13), (-0.35, 0.0, 0.0)),
        P("mag_low", (0.05, 0.15, 0.08), "#b0562a", (0.0, -0.10, 0.185), (-0.75, 0.0, 0.0)),
    ],
    # 10. 狙击步枪：长枪管 + 瞄准镜 + 橄榄绿枪身
    "sniper": [
        P("stock", (0.07, 0.34, 0.11), "#3a3f36", (0.0, -0.12, 0.04)),
        P("body", (0.075, 0.42, 0.09), "#4a5248", (0.0, 0.20, 0.0)),
        P("barrel", (0.035, 0.85, 0.035), "#2a2e33", (0.0, 0.78, 0.0)),
        P("muzzle", (0.06, 0.09, 0.06), "#1e2126", (0.0, 1.21, 0.0)),
        P("scope", (0.07, 0.34, 0.07), "#1c1f26", (0.0, 0.26, -0.09)),
        P("lens", (0.055, 0.03, 0.055), "#6fc4ff", (0.0, 0.44, -0.09)),
        P("grip", (0.05, 0.13, 0.06), "#2a2e33", (0.0, 0.02, 0.08), (-0.2, 0.0, 0.0)),
    ],
}


def main():
    os.makedirs(OUT, exist_ok=True)
    for wid, parts in SPECS.items():
        data = build_glb(parts)
        path = os.path.join(OUT, wid + ".glb")
        with open(path, "wb") as f:
            f.write(data)
        print("WROTE", wid, len(data), "bytes")


if __name__ == "__main__":
    main()
