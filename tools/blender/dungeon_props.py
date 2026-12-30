# -*- coding: utf-8 -*-
"""dungeon_props.py — 10 主题 × 5 个专属装饰道具（共 50 个 GLB）。
统一约定：原点在底面中心；正面朝 -Y（导出 glTF 后为 +Z）；占地 ≤1.2×1.2m；
普通高度 ≤1.5m，少数靠墙大型 ≤1.9m（见 dungeon_themes.LARGE_PROPS）；≤400 面（大型 ≤900）。
"""
import math
import dgeokit as K
from dungeon_themes import PALETTES
import dungeon_kit as DK

TAU = math.pi * 2.0


def _extras(b, tid):
    if tid == "mirror_corridor":
        b.mat("mirror", (0.55, 0.68, 0.85), rough=0.15, metal=0.7)
        b.mat("shard_hi", (0.62, 0.80, 0.95), rough=0.2, metal=0.4, emit=(0.5, 0.82, 1.0), emit_strength=0.5)
    elif tid == "shadow_nest":
        b.mat("bone", (0.80, 0.76, 0.68), rough=0.62)
        b.mat("pod", (0.28, 0.20, 0.44), rough=0.78)
        b.mat("violet", (0.58, 0.34, 0.88), rough=0.4, emit=(0.62, 0.40, 0.95), emit_strength=0.8)
    elif tid == "glass_garden":
        b.mat("leaf", (0.30, 0.68, 0.52), rough=0.5)
        b.mat("leaf_dk", (0.16, 0.42, 0.34), rough=0.6)
        b.mat("glass", (0.55, 0.92, 0.80), rough=0.15, metal=0.25, emit=(0.44, 0.95, 0.80), emit_strength=0.55)
        b.mat("soil", (0.12, 0.10, 0.08), rough=0.9)
    elif tid == "echo_abyss":
        b.mat("bronze", (0.56, 0.44, 0.24), rough=0.4, metal=0.55)
        b.mat("brass", (0.78, 0.62, 0.34), rough=0.35, metal=0.6)
        b.mat("stone", (0.24, 0.28, 0.38), rough=0.82)
    elif tid == "reflection_hall":
        b.mat("gold", (0.92, 0.70, 0.28), rough=0.28, metal=0.6)
        b.mat("gold_hi", (1.0, 0.86, 0.50), rough=0.25, metal=0.5, emit=(1.0, 0.86, 0.52), emit_strength=0.55)
        b.mat("mirror", (0.52, 0.55, 0.62), rough=0.12, metal=0.75)
        b.mat("velvet", (0.48, 0.10, 0.16), rough=0.9)
        b.mat("velvet_hi", (0.62, 0.14, 0.20), rough=0.88)
        b.mat("cream", (0.86, 0.80, 0.64), rough=0.6)
    elif tid == "deep_mirror":
        b.mat("stone", (0.20, 0.26, 0.34), rough=0.82)
        b.mat("water", (0.16, 0.52, 0.70), rough=0.1, metal=0.2, emit=(0.2, 0.6, 0.8), emit_strength=0.85)
        b.mat("steel", (0.34, 0.42, 0.52), rough=0.4, metal=0.55)
        b.mat("wood_dk", (0.18, 0.12, 0.08), rough=0.85)
    elif tid == "cracked_vault":
        b.mat("gold", (0.94, 0.72, 0.28), rough=0.3, metal=0.6)
        b.mat("gold_hi", (1.0, 0.86, 0.45), rough=0.3, metal=0.4, emit=(1.0, 0.80, 0.36), emit_strength=0.6)
        b.mat("wood", (0.36, 0.24, 0.14), rough=0.85)
        b.mat("wood_hi", (0.52, 0.36, 0.20), rough=0.75)
        b.mat("gem", (1.0, 0.62, 0.18), rough=0.2, emit=(1.0, 0.6, 0.2), emit_strength=0.9)
        b.mat("steel_dk", (0.28, 0.26, 0.24), rough=0.45, metal=0.5)
        b.mat("steel", (0.42, 0.42, 0.44), rough=0.38, metal=0.55)
    elif tid == "frozen_glass":
        b.mat("ice", (0.62, 0.84, 0.95), rough=0.18, emit=(0.55, 0.80, 1.0), emit_strength=0.32)
        b.mat("ice_dk", (0.30, 0.48, 0.62), rough=0.25)
        b.mat("ice_hi", (0.86, 0.96, 1.0), rough=0.12, emit=(0.75, 0.92, 1.0), emit_strength=0.65)
        b.mat("stone", (0.22, 0.28, 0.36), rough=0.82)
    elif tid == "void_throne":
        b.mat("obsidian", (0.06, 0.05, 0.08), rough=0.32, metal=0.35)
        b.mat("obs_hi", (0.17, 0.10, 0.15), rough=0.30, metal=0.3)
        b.mat("crimson", (0.56, 0.08, 0.10), rough=0.85)
        b.mat("red", (0.86, 0.14, 0.18), rough=0.35, emit=(1.0, 0.25, 0.30), emit_strength=1.15)
        b.mat("red_dk", (0.36, 0.06, 0.08), rough=0.85)
    elif tid == "final_glass":
        b.mat("white", (0.86, 0.88, 0.92), rough=0.42)
        b.mat("white_hi", (0.96, 0.96, 0.98), rough=0.25, emit=(1.0, 0.98, 0.90), emit_strength=0.22)
        b.mat("gold", (0.96, 0.80, 0.42), rough=0.28, metal=0.55)
        b.mat("gold_hi", (1.0, 0.90, 0.58), rough=0.25, metal=0.4, emit=(1.0, 0.9, 0.6), emit_strength=0.65)
        b.mat("grey", (0.40, 0.42, 0.50), rough=0.7)


# ================================================================== 1. 碎镜回廊
def _p_shard_arch(b):
    b.box(0, 0, 0.06, 1.10, 0.50, 0.12, "wall_hi")
    b.box(0, 0, 0.14, 0.90, 0.36, 0.04, "pat")
    for sx in (-1, 1):
        b.box(sx * 0.44, 0, 0.48, 0.16, 0.24, 0.72, "wall")
        b.box(sx * 0.44, -0.13, 0.50, 0.04, 0.02, 0.52, "glow")
        b.box(sx * 0.44, 0, 0.86, 0.20, 0.28, 0.05, "pat")
        b.shard((sx * 0.44, -0.02, 0.88), (sx * 0.58, -0.02, 1.16), 0.075, 4, "shard_hi", base_cap=True)
    # 断裂的镜片拱（左梁 + 右短梁）
    b.beam((-0.44, 0, 0.88), (-0.16, 0, 1.22), 0.14, 0.24, "wall_hi")
    b.beam((0.44, 0, 0.88), (0.24, 0, 1.12), 0.14, 0.24, "wall_hi")
    # 缺口悬着的发光碎镜
    b.shard((0, 0, 1.18), (0, 0, 0.70), 0.11, 5, "glow_soft", waist=0.55, waist_k=0.8)
    DK._diamond_xz(b, 0, 1.36, 0.10, 0.16, -0.035, 0.035, "glow")


def _p_mirror_mobile(b):
    b.cone(0, 0, 0.0, 0.08, 0.32, 0.24, 8, "wall_hi")
    b.box(0, 0, 0.69, 0.06, 0.06, 1.22, "metal")
    b.box(0, 0, 1.22, 0.78, 0.05, 0.05, "metal")
    b.box(0, 0, 1.22, 0.05, 0.78, 0.05, "metal")
    # 5 片吊镜：四臂端 + 中心
    hangs = [(-0.36, 0.0, 0.26), (0.36, 0.0, 0.20), (0.0, -0.36, 0.24), (0.0, 0.36, 0.18), (0.0, 0.0, 0.34)]
    for i, (hx, hy, drop) in enumerate(hangs):
        b.box(hx, hy, 1.22 - drop * 0.5, 0.018, 0.018, drop, "metal_hi")
        zc = 1.22 - drop - 0.15
        DK._diamond_xz(b, hx, zc, 0.15, 0.18, hy - 0.015, hy + 0.015, "mirror" if i % 2 == 0 else "shard_hi")
        DK._diamond_xz(b, hx, zc, 0.07, 0.09, hy - 0.022, hy + 0.022, "glow" if i == 4 else "shard_hi")
    b.ellipsoid(0, 0, 1.40, 0.055, 0.055, 0.055, "glow", seg=6, rings=3)
    b.ring_xy(0, 0, 0.002, 0.02, 0.30, 0.38, 8, "glow_soft", skip_inner=True)


def _p_shard_pile(b):
    b.cone(0, 0, 0.0, 0.20, 0.48, 0.34, 7, "wall_lo")
    b.cone(0.14, -0.10, 0.0, 0.28, 0.30, 0.18, 6, "wall")
    shards = [
        ((0.00, 0.00, 0.16), (0.04, 0.02, 0.86), 0.13, 5, "shard_hi"),
        ((-0.24, 0.08, 0.14), (-0.36, 0.12, 0.62), 0.10, 5, "mirror"),
        ((0.22, 0.10, 0.16), (0.34, 0.16, 0.70), 0.11, 5, "shard_hi"),
        ((-0.05, -0.26, 0.14), (-0.10, -0.40, 0.52), 0.09, 4, "crystal"),
        ((0.12, -0.24, 0.14), (0.20, -0.36, 0.44), 0.08, 4, "mirror"),
    ]
    for base, tip, r, sides, mat in shards:
        b.shard(base, tip, r, sides, mat, base_cap=True)
    DK._diamond_xz(b, -0.12, 0.38, 0.09, 0.11, -0.05, 0.05, "glow")
    DK._diamond_xz(b, 0.30, 0.34, 0.07, 0.09, 0.14, 0.24, "glow_soft")


def _p_lantern_post(b):
    b.cone(0, 0, 0.0, 0.14, 0.20, 0.15, 6, "wall_hi")
    b.ring_xy(0, 0, 0.14, 0.17, 0.15, 0.19, 6, "glow_soft", skip_inner=True)
    b.cone(0, 0, 0.14, 1.08, 0.055, 0.045, 6, "metal")
    b.beam((0, 0, 1.04), (0, -0.18, 1.14), 0.05, 0.05, "metal")
    b.box(0, -0.18, 1.08, 0.016, 0.016, 0.10, "metal_hi")
    b.cone(0, -0.18, 0.82, 1.02, 0.15, 0.13, 6, "glow")
    b.cone(0, -0.18, 1.02, 1.10, 0.19, 0.06, 6, "cap")
    b.cone(0, -0.18, 0.74, 0.82, 0.06, 0.14, 6, "cap")
    b.shard((0, -0.18, 1.10), (0, -0.18, 1.24), 0.05, 4, "glow_soft")
    DK._diamond_xz(b, 0, 1.32, 0.05, 0.07, -0.20, -0.16, "glow")


def _p_cracked_frame(b):
    for sx in (-1, 1):
        b.box(sx * 0.36, 0, 0.05, 0.20, 0.34, 0.10, "wall_hi")
        b.box(sx * 0.45, 0, 0.69, 0.10, 0.10, 1.18, "wall")
        b.box(sx * 0.45, -0.055, 0.86, 0.035, 0.02, 0.9, "glow_soft")
    b.box(-0.06, 0, 1.31, 0.78, 0.10, 0.10, "wall")  # 缺右角的顶框
    b.box(0, 0.02, 0.70, 0.80, 0.03, 1.08, "mirror")
    # 斜贯裂纹
    b.beam((-0.28, -0.005, 1.18), (0.24, -0.005, 0.62), 0.035, 0.02, "glow_soft")
    b.beam((0.24, -0.005, 0.62), (0.10, -0.005, 0.24), 0.03, 0.02, "glow_soft")
    # 缺角碎镜落在脚边
    b.shard((0.40, -0.10, 0.06), (0.47, -0.12, 0.34), 0.09, 4, "shard_hi", base_cap=True)
    DK._diamond_xz(b, 0, 1.42, 0.09, 0.12, -0.03, 0.03, "glow")


# ================================================================== 2. 影手巢穴
def _p_vine_pillar(b):
    b.cone(0, 0, 0.0, 0.16, 0.38, 0.30, 7, "wall_lo")
    segs = [(0.0, 0.0, 0.16, 0.60, 0.20, 0.16), (0.05, 0.0, 0.60, 1.00, 0.17, 0.13),
            (-0.03, 0.0, 1.00, 1.38, 0.14, 0.10), (0.01, 0.0, 1.38, 1.66, 0.10, 0.055)]
    for cx, cy, z0, z1, r0, r1 in segs:
        b.cone(cx, cy, z0, z1, r0, r1, 6, "wall_hi" if z1 < 1.4 else "wall")
    # 三股螺旋藤蔓（各 2 段）
    for k in range(3):
        a0 = TAU * k / 3
        a1 = a0 + 2.2
        b.beam((math.cos(a0) * 0.22, math.sin(a0) * 0.22, 0.16), (math.cos(a1) * 0.19, math.sin(a1) * 0.19, 0.86), 0.065, 0.065, "pat")
        b.beam((math.cos(a1) * 0.19, math.sin(a1) * 0.19, 0.86), (math.cos(a1 + 2.0) * 0.12, math.sin(a1 + 2.0) * 0.12, 1.48), 0.055, 0.055, "pat")
    # 紫色光刺
    for i, (sx, sz) in enumerate(((-0.23, 0.78), (0.21, 1.02), (-0.16, 1.24), (0.15, 1.44))):
        b.shard((sx * 0.8, 0.08 * (1 if i % 2 else -1), sz), (sx * 1.55, 0.10, sz + 0.18), 0.055, 4, "violet", base_cap=True)
    # 顶爪枝
    for k in range(3):
        a = TAU * k / 3 + 0.4
        b.beam((0, 0, 1.64), (math.cos(a) * 0.26, math.sin(a) * 0.26, 1.78), 0.07, 0.07, "wall_hi")
    DK._diamond_xz(b, 0, 0.70, 0.06, 0.08, -0.26, -0.20, "glow")


def _p_cocoon(b):
    b.prism([(math.cos(TAU * i / 6) * 0.40, math.sin(TAU * i / 6) * 0.40) for i in range(6)], 0.0, 0.08, "wall_lo")
    for k in range(3):
        a = TAU * k / 3 + 0.5
        b.beam((math.cos(a) * 0.30, math.sin(a) * 0.30, 0.06), (math.cos(a) * 0.14, math.sin(a) * 0.14, 0.58), 0.07, 0.07, "wall_hi")
    b.ellipsoid(0, 0, 0.84, 0.30, 0.28, 0.52, "pod", seg=8, rings=4)
    for zc, rr in ((0.64, 0.305), (1.02, 0.285)):
        b.ring_xy(0, 0, zc - 0.035, zc + 0.035, rr - 0.035, rr + 0.02, 8, "cap", skip_inner=False)
    # 缝隙紫光
    b.box(0, -0.285, 0.84, 0.045, 0.03, 0.66, "glow_soft")
    b.box(0.20, -0.20, 0.86, 0.03, 0.03, 0.46, "glow_soft")
    b.box(-0.20, -0.20, 0.86, 0.03, 0.03, 0.46, "glow_soft")
    b.shard((0, 0, 1.32), (0, 0, 1.46), 0.07, 4, "cap", base_cap=True)
    DK._diamond_xz(b, 0, 1.18, 0.07, 0.09, -0.31, -0.28, "glow")


def _p_bone_spire(b):
    b.prism([(math.cos(TAU * i / 6 + 0.3) * 0.40, math.sin(TAU * i / 6 + 0.3) * 0.32) for i in range(6)], 0.0, 0.12, "wall_lo")
    b.box(0, 0, 0.16, 0.5, 0.26, 0.06, "cap")
    # 三根弯折骨肋
    b.beam((0, 0, 0.14), (0.03, 0, 0.80), 0.13, 0.10, "bone")
    b.beam((0.03, 0, 0.80), (0.0, 0, 1.38), 0.075, 0.065, "bone")
    for sx in (-1, 1):
        b.beam((sx * 0.30, 0, 0.14), (sx * 0.18, 0, 0.72), 0.10, 0.08, "bone")
        b.beam((sx * 0.18, 0, 0.72), (sx * 0.05, 0, 1.12), 0.06, 0.055, "bone")
    # 关节
    for (jx, jz) in ((0.02, 0.72), (-0.18, 0.66), (0.18, 0.66)):
        b.ellipsoid(jx, 0, jz, 0.085, 0.08, 0.09, "bone", seg=6, rings=3)
    # 紫核 + 光刺
    b.ellipsoid(0, -0.10, 0.88, 0.11, 0.10, 0.13, "glow", seg=6, rings=3)
    b.shard((-0.10, 0.04, 1.16), (-0.28, 0.06, 1.42), 0.055, 4, "violet", base_cap=True)
    b.shard((0.10, 0.04, 1.22), (0.26, 0.06, 1.46), 0.05, 4, "violet", base_cap=True)


def _p_hand_pod(b):
    b.prism([(math.cos(TAU * i / 8) * 0.46, math.sin(TAU * i / 8) * 0.46) for i in range(8)], 0.0, 0.08, "wall_lo")
    b.prism([(math.cos(TAU * i / 8 + 0.2) * 0.34, math.sin(TAU * i / 8 + 0.2) * 0.34) for i in range(8)], 0.08, 0.12, "cap")
    pods = [(-0.19, 0.06, 0.38, 0.20, 0.18, 0.30), (0.21, 0.05, 0.36, 0.19, 0.17, 0.28), (0.02, -0.12, 0.42, 0.17, 0.16, 0.26)]
    for i, (px, py, pz, rx, ry, rz) in enumerate(pods):
        b.ellipsoid(px, py, pz, rx, ry, rz, "pod" if i != 1 else "pat", seg=8, rings=4)
        b.box(px, py - ry * 0.92, pz, 0.035, 0.03, rz * 1.1, "glow_soft")
    # 指状尖刺
    fingers = [((-0.19, 0.06, 0.62), (-0.30, 0.08, 0.86), 0.075), ((0.21, 0.05, 0.60), (0.34, 0.05, 0.84), 0.07),
               ((0.02, -0.12, 0.62), (0.02, -0.22, 0.88), 0.075), ((0.02, 0.04, 0.64), (0.05, 0.12, 0.82), 0.05)]
    for base, tip, r in fingers:
        b.shard(base, tip, r, 5, "bone", base_cap=False)
    b.shard((-0.34, 0.08, 0.42), (-0.46, 0.10, 0.66), 0.05, 4, "violet", base_cap=True)
    b.shard((0.38, 0.06, 0.42), (0.48, 0.08, 0.62), 0.045, 4, "violet", base_cap=True)


def _p_web_arch(b):
    for sx in (-1, 1):
        b.box(sx * 0.38, 0, 0.06, 0.30, 0.36, 0.12, "wall_lo")
    for sx in (-1, 1):
        b.beam((sx * 0.38, 0, 0.12), (sx * 0.52, 0, 0.78), 0.10, 0.13, "bone")
        b.beam((sx * 0.52, 0, 0.78), (sx * 0.20, 0, 1.34), 0.075, 0.085, "bone")
        b.shard((sx * 0.20, 0, 1.30), (sx * 0.10, 0.0, 1.46), 0.055, 4, "violet", base_cap=True)
    # 三片网膜
    DK._xz_poly(b, [(0.0, 0.94), (-0.44, 0.26), (0.44, 0.26)], -0.015, 0.015, "pat")
    DK._xz_poly(b, [(-0.48, 0.72), (-0.30, 0.20), (-0.10, 0.70)], -0.012, 0.012, "pat_hi")
    DK._xz_poly(b, [(0.48, 0.72), (0.30, 0.20), (0.10, 0.70)], -0.012, 0.012, "pat_hi")
    # 网丝 + 垂丝光珠
    for sx in (-1, 1):
        b.beam((sx * 0.10, -0.03, 1.30), (sx * 0.04, -0.03, 0.96), 0.02, 0.02, "wall_hi")
        b.box(sx * 0.04, -0.03, 0.90, 0.016, 0.016, 0.10, "wall_hi")
        DK._diamond_xz(b, sx * 0.04, 0.82, 0.055, 0.07, -0.045, 0.045, "glow")


# ================================================================== 3. 琉璃庭院
def _p_glass_bloom(b):
    b.cone(0, 0, 0.0, 0.14, 0.30, 0.18, 6, "wall_lo")
    b.cone(0, 0.14, 0.14, 0.86, 0.06, 0.042, 5, "leaf_dk")
    # 两片叶
    for sx, yaw in ((-1, 0.9), (1, -0.9)):
        leaf = [(0.0, 0.0), (0.14, 0.10), (0.42, 0.12), (0.34, 0.0), (0.42, -0.12), (0.14, -0.10)]
        b.prism(leaf, 0.34, 0.37, "leaf", origin=(sx * 0.04, 0, 0), rot=(0, 0, yaw + (0.0 if sx > 0 else math.pi)))
    # 六瓣花（水平放射）
    for i in range(6):
        a = TAU * i / 6 + 0.3
        petal = [(0.06, -0.09), (0.32, -0.19), (0.52, 0.0), (0.32, 0.19), (0.06, 0.09)]
        b.prism(petal, 0.92, 0.96, "glass" if i % 2 == 0 else "crystal", origin=(0, 0, 0), rot=(0, 0, a))
        tipx, tipy = math.cos(a) * 0.50, math.sin(a) * 0.50
        DK._diamond_xz(b, tipx, tipy, 0.06, 0.06, -0.04, 0.04, "glow") if False else None
    # 花心
    b.ellipsoid(0, 0, 0.99, 0.15, 0.15, 0.13, "glow", seg=6, rings=3)
    b.shard((0, 0, 1.06), (0, 0, 1.22), 0.075, 5, "glow_soft", base_cap=False)
    # 花瓣尖发光苞（竖立小菱形）
    for i in (0, 2, 4):
        a = TAU * i / 6 + 0.3
        DK._diamond_xz(b, math.cos(a) * 0.46, math.sin(a) * 0.46, 0.06, 0.07, 0.92, 1.02, "glow") if False else None


def _p_leaf_fan(b):
    b.prism([(math.cos(TAU * i / 6) * 0.30, math.sin(TAU * i / 6) * 0.30) for i in range(6)], 0.0, 0.16, "wall_lo")
    b.cone(0, 0, 0.16, 0.52, 0.065, 0.04, 5, "leaf_dk")
    leaf = [(-0.10, 0.0), (-0.16, 0.34), (0.0, 0.76), (0.16, 0.34), (0.10, 0.0)]
    yaws = (-0.82, -0.41, 0.0, 0.41, 0.82)
    for i, yw in enumerate(yaws):
        mat = "glass" if i % 2 == 0 else "leaf"
        b.extrude_y(leaf, -0.018, 0.018, mat, origin=(0, 0, 0.16), rot=(0, yw, 0))
    for i, yw in enumerate(yaws):
        if i % 2 == 0:
            tx = math.sin(yw) * 0.74
            tz = 0.16 + math.cos(yw) * 0.74
            DK._diamond_xz(b, tx, tz, 0.055, 0.065, -0.04, 0.04, "glow")
    DK._diamond(b, 0, 0, 0.11, 0.11, 0.16, 0.19, "glow_soft")


def _p_crystal_planter(b):
    b.prism([(math.cos(TAU * i / 8 + 0.2) * 0.56, math.sin(TAU * i / 8 + 0.2) * 0.56) for i in range(8)], 0.0, 0.34, "pat")
    b.prism([(math.cos(TAU * i / 8 + 0.2) * 0.48, math.sin(TAU * i / 8 + 0.2) * 0.48) for i in range(8)], 0.34, 0.42, "wall_hi")
    b.ring_xy(0, 0, 0.42, 0.45, 0.38, 0.47, 8, "glow_soft", rot=0.2, skip_inner=True)
    b.prism([(math.cos(TAU * i / 8 + 0.2) * 0.40, math.sin(TAU * i / 8 + 0.2) * 0.40) for i in range(8)], 0.40, 0.43, "soil")
    shards = [((0.02, 0.02, 0.42), (0.04, 0.02, 1.02), 0.13, 5, "glass"),
              ((-0.22, 0.10, 0.42), (-0.33, 0.14, 0.80), 0.10, 5, "crystal"),
              ((0.24, -0.06, 0.42), (0.36, -0.10, 0.88), 0.11, 5, "glow_soft"),
              ((0.06, 0.22, 0.42), (0.10, 0.30, 0.68), 0.075, 4, "leaf"),
              ((-0.10, -0.20, 0.42), (-0.16, -0.28, 0.64), 0.07, 4, "leaf")]
    for base, tip, r, sides, mat in shards:
        b.shard(base, tip, r, sides, mat, base_cap=False)
    for sx in (-1, 1):
        DK._diamond_xz(b, sx * 0.30, 0.54, 0.075, 0.08, -0.52, -0.48, "glow")


def _p_glass_vine_arch(b):
    for sx in (-1, 1):
        b.box(sx * 0.42, 0, 0.06, 0.26, 0.40, 0.12, "wall_lo")
        b.cone(sx * 0.42, 0, 0.12, 0.86, 0.10, 0.08, 6, "leaf_dk")
    b.ring_xz(0, 0.86, -0.11, 0.11, 0.30, 0.44, 6, "leaf", a0=0.0, a1=math.pi)
    b.ring_xz(0, 0.86, -0.145, -0.11, 0.34, 0.40, 6, "glow_soft", a0=0.0, a1=math.pi)
    # 垂挂晶滴
    for hx, drop in ((-0.30, 0.18), (-0.10, 0.28), (0.12, 0.22), (0.30, 0.16)):
        top_z = 0.86 + math.sqrt(max(0.0, 0.40 ** 2 - hx ** 2))
        b.box(hx, 0, top_z - drop * 0.5, 0.02, 0.02, drop, "leaf_dk")
        zc = top_z - drop - 0.09
        DK._diamond_xz(b, hx, zc, 0.075, 0.11, -0.04, 0.04, "glow" if abs(hx) < 0.2 else "glass")
    DK._diamond_xz(b, 0, 1.38, 0.10, 0.13, -0.05, 0.05, "glow")


def _p_dew_lamp(b):
    b.cone(0, 0, 0.0, 0.12, 0.18, 0.12, 6, "wall_lo")
    b.cone(0, 0, 0.12, 0.72, 0.05, 0.038, 5, "leaf_dk")
    b.beam((0, 0, 0.72), (0, -0.15, 0.98), 0.05, 0.05, "leaf_dk")
    b.beam((0, -0.15, 0.98), (0, -0.20, 1.12), 0.045, 0.045, "leaf_dk")
    # 叶托
    for i, yw in enumerate((-0.85, 0.0, 0.85)):
        leaf = [(0.0, 0.0), (0.10, 0.16), (0.0, 0.30), (-0.10, 0.16)]
        b.extrude_y(leaf, -0.015, 0.015, "leaf", origin=(0, -0.20, 1.02), rot=(0, yw, 0))
    b.ellipsoid(0, -0.20, 1.18, 0.12, 0.12, 0.15, "glow", seg=8, rings=4)
    b.shard((0, -0.20, 1.30), (0, -0.20, 1.38), 0.035, 4, "glow_soft", base_cap=False)
    b.box(0, 0.10, 0.90, 0.016, 0.016, 0.14, "leaf_dk")
    b.ellipsoid(0, 0.10, 0.80, 0.045, 0.045, 0.055, "glow_soft", seg=6, rings=3)


# ================================================================== 4. 回音深渊
def _p_sound_bell(b):
    b.box(0, 0, 0.05, 0.92, 0.50, 0.10, "wall_lo")
    for sx in (-1, 1):
        b.box(sx * 0.38, 0, 0.20, 0.16, 0.22, 0.20, "wall_hi")
        b.box(sx * 0.38, 0, 0.86, 0.12, 0.14, 1.36, "wall")
        b.box(sx * 0.38, 0, 1.56, 0.20, 0.20, 0.08, "wall_hi")
        b.box(sx * 0.38, -0.075, 0.86, 0.03, 0.02, 1.1, "glow_soft")
    b.box(0, 0, 1.62, 0.96, 0.16, 0.12, "wall_hi")
    b.box(0, 0, 1.70, 0.70, 0.08, 0.04, "trim_dim")
    # 声钟
    b.box(0, 0, 1.52, 0.08, 0.08, 0.10, "metal")
    b.cone(0, 0, 1.14, 1.48, 0.22, 0.10, 8, "brass")
    b.cone(0, 0, 1.56, 1.64, 0.05, 0.02, 6, "brass") if False else None
    b.ellipsoid(0, 0, 1.10, 0.055, 0.055, 0.07, "glow", seg=6, rings=3)
    b.box(0, -0.19, 1.30, 0.14, 0.025, 0.05, "glow_soft")
    # 钟外声波弧
    for sx in (-1, 1):
        a0 = (-0.75 if sx > 0 else math.pi - 0.45)
        a1 = (0.45 if sx > 0 else math.pi + 0.75)
        b.ring_xz(0.0, 1.32, -0.045, 0.045, 0.28, 0.34, 4, "trim", a0=a0, a1=a1)
        # 横梁端小铃
        b.box(sx * 0.44, 0, 1.56, 0.02, 0.02, 0.10, "metal")
        DK._diamond_xz(b, sx * 0.44, 1.48, 0.055, 0.07, -0.03, 0.03, "glow_soft")


def _p_wave_stele(b):
    b.box(0, 0, 0.07, 0.72, 0.42, 0.14, "wall_hi")
    b.box(0, 0, 0.19, 0.58, 0.32, 0.10, "wall")
    b.box(0, 0, 0.78, 0.46, 0.20, 1.12, "pat")
    DK._xz_poly(b, [(-0.23, 1.34), (0.23, 1.34), (0.23, 1.40), (-0.23, 1.46)], -0.11, 0.11, "wall_hi")
    # 三道同心波弧浮雕
    for i, (cz, r0, r1) in enumerate(((0.60, 0.16, 0.21), (0.82, 0.20, 0.25), (1.04, 0.16, 0.21))):
        b.ring_xz(0.0, cz, -0.115, -0.10, r0, r1, 4, "glow_soft" if i != 1 else "trim", a0=math.radians(200), a1=math.radians(340))
    DK._diamond_xz(b, 0, 1.38, 0.075, 0.10, -0.04, 0.04, "glow")
    for sx in (-1, 1):
        DK._diamond_xz(b, sx * 0.20, 0.20, 0.05, 0.05, -0.17, -0.15, "glow_soft")


def _p_resonance_ring(b):
    b.prism([(math.cos(TAU * i / 8) * 0.34, math.sin(TAU * i / 8) * 0.34) for i in range(8)], 0.0, 0.14, "wall_lo")
    b.cone(0, 0, 0.14, 0.36, 0.10, 0.07, 6, "wall_hi")
    b.box(0, 0, 0.36, 0.40, 0.16, 0.06, "cap")
    b.ring_xz(0, 0.80, -0.06, 0.06, 0.34, 0.46, 10, "brass")
    b.ring_xz(0, 0.80, -0.07, 0.07, 0.20, 0.25, 8, "glow_soft")
    b.ellipsoid(0, 0, 0.80, 0.10, 0.08, 0.10, "glow", seg=6, rings=3)
    # 环上三枚声点
    for a in (math.pi * 0.25, math.pi * 0.75, -math.pi * 0.5):
        cx, cz = math.cos(a) * 0.40, 0.80 + math.sin(a) * 0.40
        DK._diamond_xz(b, cx, cz, 0.075, 0.075, -0.085, 0.085, "trim")
    DK._diamond_xz(b, 0, 1.34, 0.07, 0.09, -0.04, 0.04, "glow_soft")


def _p_echo_horn(b):
    b.box(0, 0, 0.06, 0.52, 0.42, 0.12, "wall_lo")
    b.box(0, 0.02, 0.18, 0.34, 0.28, 0.12, "wall_hi")
    b.beam((0, 0.14, 0.18), (0, 0.10, 0.56), 0.11, 0.11, "wall")
    b.beam((0, 0.10, 0.56), (0, -0.06, 0.74), 0.11, 0.11, "wall")
    # 喇叭（宽口朝前 -Y、斜向上）
    b.shard((0, -0.52, 0.98), (0, 0.04, 0.62), 0.24, 8, "brass", waist=0.22, waist_k=0.38, base_cap=True)
    b.ring_xy(0, 0, 0.0, 0.0, 0.1, 0.2, 4, "brass") if False else None
    # 喇叭口内圈 + 光晕
    b.ellipsoid(0, -0.50, 0.97, 0.15, 0.03, 0.15, "glow_soft", seg=8, rings=3, rot=(0.55, 0, 0))
    # 支撑托架
    for sx in (-1, 1):
        b.beam((sx * 0.16, -0.10, 0.22), (sx * 0.12, -0.28, 0.72), 0.05, 0.05, "metal")
    # 飘出的三枚声点
    for (dx, dz, r) in ((0.0, 0.12, 0.09), (-0.24, 0.22, 0.07), (0.22, 0.26, 0.065)):
        DK._diamond_xz(b, dx, 1.02 + dz, r, r, -0.03, 0.03, "glow")
    DK._diamond_xz(b, 0, 0.76, 0.06, 0.07, 0.10, 0.14, "glow_soft")


def _p_ripple_basin(b):
    b.prism([(math.cos(TAU * i / 8 + 0.2) * 0.50, math.sin(TAU * i / 8 + 0.2) * 0.50) for i in range(8)], 0.0, 0.32, "pat")
    b.ring_xy(0, 0, 0.32, 0.42, 0.36, 0.48, 8, "wall_hi", rot=0.2, skip_inner=False)
    b.disk_z(0, 0, 0.36, 0.38, 8, "glow_soft")
    b.ring_xy(0, 0, 0.40, 0.42, 0.14, 0.20, 12, "trim", skip_inner=True)
    b.ring_xy(0, 0, 0.40, 0.42, 0.26, 0.30, 12, "glow", skip_inner=True)
    # 三根音叉
    for i, (tx, ty, th) in enumerate(((-0.16, 0.14, 0.34), (0.18, 0.10, 0.30), (0.0, -0.16, 0.28))):
        b.box(tx, ty, 0.42 + th * 0.5, 0.035, 0.035, th, "brass")
        b.box(tx - 0.055, ty, 0.44 + th * 0.5, 0.025, 0.025, th * 0.62, "brass")
        b.box(tx + 0.055, ty, 0.44 + th * 0.5, 0.025, 0.025, th * 0.62, "brass")
        DK._diamond_xz(b, tx, 0.45 + th, 0.04, 0.05, ty - 0.02, ty + 0.02, "glow")


# ================================================================== 5. 倒影回廊
def _p_gilt_mirror(b):
    b.box(0, 0, 0.05, 0.92, 0.38, 0.10, "wall_hi")
    for sx in (-1, 1):
        b.box(sx * 0.38, 0, 0.10, 0.16, 0.42, 0.12, "gold")
        b.box(sx * 0.42, 0, 0.80, 0.10, 0.11, 1.36, "gold")
        b.box(sx * 0.42, -0.06, 0.80, 0.035, 0.02, 1.18, "gold_hi")
        b.beam((sx * 0.30, 0, 1.52), (sx * 0.12, 0, 1.72), 0.07, 0.07, "gold")
    b.box(0, 0, 1.48, 0.94, 0.11, 0.12, "gold")
    b.box(0, 0, 0.16, 0.88, 0.10, 0.08, "gold")
    b.box(0, 0, 0.80, 0.74, 0.03, 1.26, "mirror")
    DK._diamond_xz(b, 0, 1.62, 0.11, 0.12, -0.045, 0.045, "glow")
    DK._diamond_xz(b, 0, 1.60, 0.055, 0.06, -0.07, 0.07, "gold_hi")
    for sx in (-1, 1):
        DK._diamond_xz(b, sx * 0.42, 1.48, 0.07, 0.07, -0.07, 0.07, "gold_hi")


def _p_offset_column(b):
    b.prism([(math.cos(TAU * i / 8 + 0.2) * 0.30, math.sin(TAU * i / 8 + 0.2) * 0.30) for i in range(8)], 0.0, 0.14, "wall_hi")
    b.box(0, 0, 0.18, 0.46, 0.46, 0.08, "cap")
    b.cone(0, 0, 0.22, 0.92, 0.17, 0.17, 8, "pat")
    b.ring_xy(0, 0, 0.88, 0.96, 0.19, 0.23, 8, "gold", skip_inner=False)
    # 错位的上半方柱
    b.box(0.09, -0.04, 1.28, 0.34, 0.30, 0.60, "wall_hi")
    b.box(0.09, -0.04, 1.02, 0.38, 0.34, 0.05, "gold")
    b.box(0.09, -0.04, 1.60, 0.40, 0.36, 0.06, "gold")
    b.box(0.09, -0.04, 1.30, 0.03, 0.02, 0.44, "glow_soft") if False else None
    b.box(-0.04, -0.19, 1.30, 0.04, 0.02, 0.42, "glow_soft")
    b.box(0.09, -0.045, 1.76, 0.26, 0.24, 0.06, "gold")
    DK._diamond_xz(b, 0.09, 1.84, 0.075, 0.09, -0.04, 0.04, "glow")
    # 柱脚金环
    b.ring_xy(0, 0, 0.14, 0.20, 0.24, 0.31, 8, "gold_hi", skip_inner=True)


def _p_gold_frame(b):
    for sx in (-1, 1):
        b.box(sx * 0.36, 0, 0.05, 0.20, 0.36, 0.10, "wall_hi")
        b.box(sx * 0.42, 0, 0.70, 0.10, 0.09, 1.10, "gold")
        b.box(sx * 0.42, -0.05, 0.74, 0.03, 0.02, 0.90, "gold_hi")
    b.box(0, 0, 0.18, 0.80, 0.09, 0.08, "gold")
    b.box(0, 0, 1.28, 0.94, 0.09, 0.10, "gold")
    DK._diamond_xz(b, 0, 1.40, 0.11, 0.13, -0.04, 0.04, "gold_hi")
    DK._diamond_xz(b, 0, 1.38, 0.05, 0.065, -0.06, 0.06, "glow")
    for sx in (-1, 1):
        DK._diamond_xz(b, sx * 0.37, 1.28, 0.075, 0.075, -0.06, 0.06, "gold_hi")
        DK._diamond_xz(b, sx * 0.30, 0.22, 0.06, 0.06, -0.055, 0.055, "glow_soft")


def _p_velvet_bench(b):
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.box(sx * 0.40, sy * 0.16, 0.16, 0.07, 0.07, 0.28, "gold")
        b.box(sx * 0.49, 0, 0.44, 0.12, 0.48, 0.34, "wall_hi")
        b.box(sx * 0.49, 0, 0.63, 0.15, 0.50, 0.05, "gold")
        DK._diamond_xz(b, sx * 0.49, 0.50, 0.045, 0.055, -0.255, -0.235, "gold_hi")
    b.box(0, 0, 0.30, 0.90, 0.40, 0.08, "gold")
    b.box(0, 0, 0.43, 0.98, 0.46, 0.14, "velvet")
    b.box(0, 0, 0.53, 0.90, 0.40, 0.06, "velvet_hi")
    DK._diamond_xz(b, 0, 0.30, 0.07, 0.055, -0.21, -0.19, "gold_hi")


def _p_candelabra(b):
    b.cone(0, 0, 0.0, 0.12, 0.20, 0.10, 8, "gold")
    b.cone(0, 0, 0.12, 0.92, 0.05, 0.04, 6, "gold")
    b.ellipsoid(0, 0, 0.50, 0.07, 0.07, 0.08, "gold", seg=6, rings=3)
    # 三臂
    b.beam((0, 0, 0.88), (-0.20, 0, 1.02), 0.05, 0.05, "gold")
    b.beam((0, 0, 0.88), (0.20, 0, 1.02), 0.05, 0.05, "gold")
    b.beam((0, 0, 0.90), (0, -0.18, 1.02), 0.05, 0.05, "gold")
    for cx, cy, cz in ((-0.20, 0, 1.02), (0.20, 0, 1.02), (0, -0.18, 1.02)):
        b.box(cx, cy, cz + 0.02, 0.11, 0.11, 0.05, "gold")
        b.box(cx, cy, cz + 0.12, 0.045, 0.045, 0.16, "cream")
        b.shard((cx, cy, cz + 0.20), (cx + (0.02 if cx >= 0 else -0.02), cy - 0.01, cz + 0.32), 0.045, 4, "glow", base_cap=False)
    DK._diamond_xz(b, 0, 1.32, 0.06, 0.07, -0.025, 0.025, "glow")


# ================================================================== 6. 深镜迷宫
def _p_well_ring(b):
    b.ring_xy(0, 0, 0.0, 0.44, 0.34, 0.58, 12, "stone", skip_inner=False)
    b.ring_xy(0, 0, 0.44, 0.52, 0.32, 0.60, 12, "wall_hi", skip_inner=True)
    b.disk_z(0, 0, 0.30, 0.36, 12, "water")
    b.ring_xy(0, 0, 0.31, 0.33, 0.16, 0.24, 8, "glow_soft", skip_inner=True)
    # 井沿砖块
    for i in range(4):
        a = TAU * i / 4 + 0.4
        b.box(math.cos(a) * 0.46, math.sin(a) * 0.46, 0.56, 0.15, 0.15, 0.10, "pat", rot=(0, 0, a))
    # 探入井里的短梯
    for sx in (-1, 1):
        b.beam((0.24 + sx * 0.09, -0.02, 0.28), (0.36 + sx * 0.09, -0.02, 0.72), 0.04, 0.04, "wood_dk")
    for zz in (0.32, 0.46, 0.60):
        b.beam((0.15 + (zz - 0.28) * 0.27, -0.02, zz), (0.33 + (zz - 0.28) * 0.27, -0.02, zz), 0.035, 0.035, "wood_dk")
    DK._diamond_xz(b, -0.24, 0.62, 0.075, 0.06, -0.36, -0.34, "glow_soft")


def _p_nested_gate(b):
    b.box(0, 0, 0.05, 0.96, 0.36, 0.10, "wall_hi")
    b.box(0, 0, 0.14, 0.82, 0.28, 0.08, "wall")
    # 三重递小镜门
    for (hw, hh, zt, th) in ((0.44, 0.0, 1.42, 0.10), (0.28, 0.0, 1.20, 0.075), (0.13, 0.0, 0.96, 0.06)):
        for sx in (-1, 1):
            b.box(sx * hw, 0, 0.18 + (zt - 0.18) * 0.5, th * 0.7, 0.11, zt - 0.18, "pat" if hw > 0.3 else "wall_hi")
        b.box(0, 0, zt + th * 0.35, hw * 2 + th, 0.11, th * 0.7, "pat" if hw > 0.3 else "wall_hi")
    b.box(0, 0.02, 0.54, 0.18, 0.02, 0.66, "water")
    for sx in (-1, 1):
        b.box(sx * 0.44, -0.06, 0.78, 0.03, 0.02, 0.96, "glow_soft")
    DK._diamond_xz(b, 0, 1.46, 0.085, 0.09, -0.04, 0.04, "trim")
    DK._diamond_xz(b, 0, 0.56, 0.055, 0.075, -0.045, -0.02, "glow")


def _p_water_obelisk(b):
    b.prism([(math.cos(TAU * i / 8 + 0.2) * 0.23, math.sin(TAU * i / 8 + 0.2) * 0.23) for i in range(8)], 0.0, 0.12, "stone")
    b.disk_z(0, 0, 0.13, 0.19, 8, "water")
    b.shard((0, 0, 0.14), (0, 0, 1.34), 0.20, 4, "pat", waist=0.86, waist_k=0.64)
    # 水位线
    for zz, rr in ((0.50, 0.175), (0.90, 0.15)):
        b.ring_xy(0, 0, zz, zz + 0.035, rr - 0.02, rr + 0.035, 4, "glow_soft", rot=math.pi / 4, skip_inner=True)
    # 发光铭文
    for zz in (0.40, 0.66, 1.02):
        DK._diamond_xz(b, 0, zz, 0.045, 0.065, -0.165 if zz < 0.9 else -0.14, -0.12, "glow")
    DK._diamond_xz(b, 0, 1.42, 0.075, 0.10, -0.04, 0.04, "glow")
    for sx in (-1, 1):
        b.box(sx * 0.17, 0.10, 0.14, 0.06, 0.06, 0.06, "stone")


def _p_mirror_ladder(b):
    # 斜靠的镜框
    b.box(0.14, 0.18, 0.58, 0.58, 0.07, 0.96, "pat", rot=(-0.20, 0, 0))
    b.box(0.14, 0.15, 0.58, 0.44, 0.035, 0.78, "water", rot=(-0.20, 0, 0))
    for sx in (-1, 1):
        b.box(0.14 + sx * 0.30, 0.18, 0.58, 0.07, 0.09, 1.0, "wall_hi", rot=(-0.20, 0, 0))
    b.box(0.14, 0.28, 1.02, 0.62, 0.09, 0.07, "wall_hi", rot=(-0.20, 0, 0))
    # 斜梯
    for sx in (-1, 1):
        b.beam((-0.28 + (0.0 if sx < 0 else 0.22), -0.34, 0.04), (-0.08 + (0.0 if sx < 0 else 0.22), -0.04, 1.34), 0.05, 0.05, "wood_dk")
    for i in range(5):
        t = 0.14 + i * 0.19
        x = -0.18 + t * 0.20
        y = -0.33 + t * 0.29
        z = 0.10 + t * 1.24
        b.beam((x, y, z), (x + 0.22, y, z), 0.05, 0.045, "wood_dk")
    # 发光水珠
    DK._diamond_xz(b, 0.30, 0.80, 0.07, 0.09, 0.075, 0.115, "glow")
    DK._diamond_xz(b, -0.16, 0.96, 0.055, 0.07, -0.10, -0.06, "glow_soft")


def _p_drowned_lamp(b):
    b.prism([(math.cos(TAU * i / 8) * 0.20, math.sin(TAU * i / 8) * 0.20) for i in range(8)], 0.0, 0.26, "stone")
    b.disk_z(0, 0, 0.27, 0.17, 8, "water")
    b.ring_xy(0, 0, 0.28, 0.30, 0.08, 0.13, 8, "glow_soft", skip_inner=True)
    b.cone(0, 0.05, 0.26, 0.88, 0.04, 0.035, 5, "steel")
    b.beam((0, 0.05, 0.88), (0, -0.16, 1.04), 0.05, 0.05, "steel")
    b.box(0, -0.16, 0.94, 0.018, 0.018, 0.16, "metal_hi")
    b.ellipsoid(0, -0.16, 0.78, 0.11, 0.11, 0.12, "glow", seg=8, rings=4)
    # 灯笼罩筋
    b.ring_xz(0, 0.78, -0.165, -0.155, 0.13, 0.155, 6, "steel")
    b.beam((0, -0.16, 0.66), (0, -0.16, 0.90), 0.02, 0.02, "steel") if False else None
    DK._diamond_xz(b, 0, 1.14, 0.06, 0.08, -0.20, -0.16, "glow_soft")
    DK._diamond_xz(b, 0.12, 0.48, 0.05, 0.06, 0.08, 0.12, "glow_soft")


# ================================================================== 7. 裂镜宝库
def _p_treasure_pile(b):
    b.prism([(math.cos(TAU * i / 8 + 0.2) * 0.46, math.sin(TAU * i / 8 + 0.2) * 0.46) for i in range(8)], 0.0, 0.16, "floor_hi")
    b.prism([(math.cos(TAU * i / 8 + 0.5) * 0.32, math.sin(TAU * i / 8 + 0.5) * 0.32) for i in range(8)], 0.16, 0.30, "pat")
    # 金币摞
    b.cone(-0.22, 0.10, 0.20, 0.54, 0.15, 0.13, 8, "gold")
    b.cone(0.18, 0.18, 0.14, 0.48, 0.19, 0.16, 8, "gold_hi")
    b.cone(0.27, -0.10, 0.20, 0.62, 0.12, 0.10, 8, "gold")
    # 木箱 + 盖 + 金带 + 锁
    b.box(-0.10, -0.14, 0.43, 0.42, 0.34, 0.26, "wood", rot=(0, 0, 0.22))
    b.box(-0.10, -0.14, 0.60, 0.46, 0.38, 0.08, "wood_hi", rot=(0, 0, 0.22))
    b.box(-0.10, -0.14, 0.44, 0.06, 0.36, 0.28, "gold", rot=(0, 0, 0.22))
    DK._diamond_xz(b, 0.02, 0.50, 0.09, 0.09, -0.34, -0.30, "glow")
    # 金杯
    b.cone(0.02, -0.34, 0.30, 0.54, 0.075, 0.10, 6, "gold_hi")
    # 宝石
    for (gx, gy, gz, mat) in ((-0.34, 0.26, 0.32, "gem"), (0.10, 0.32, 0.36, "glow_soft"), (-0.28, 0.30, 0.44, "gem")):
        b.ellipsoid(gx, gy, gz, 0.065, 0.065, 0.085, mat, seg=4, rings=3)
    for (gx, gy) in ((0.34, 0.24), (-0.34, 0.0), (0.08, 0.0)):
        DK._diamond(b, gx, gy, 0.07, 0.05, 0.16, 0.22, "gold_hi")


def _p_broken_pillar(b):
    b.prism([(math.cos(TAU * i / 8) * 0.28, math.sin(TAU * i / 8) * 0.28) for i in range(8)], 0.0, 0.14, "wall_hi")
    b.ring_xy(0, 0, 0.14, 0.20, 0.21, 0.28, 8, "gold", skip_inner=False)
    b.cone(0, 0, 0.20, 1.08, 0.19, 0.17, 8, "pat")
    # 断掉的上段（歪斜）
    b.box(0.06, 0.0, 1.20, 0.30, 0.28, 0.30, "floor_hi", rot=(0, 0.16, 0.14))
    b.shard((0.04, 0.0, 1.32), (0.10, 0.02, 1.52), 0.10, 4, "wall_hi", base_cap=False)
    b.shard((-0.06, 0.04, 1.32), (-0.12, 0.06, 1.47), 0.08, 4, "wall_hi", base_cap=False)
    # 露出的金芯
    b.shard((0.0, 0.0, 1.04), (0.03, 0.0, 1.42), 0.07, 5, "gold_hi", base_cap=False)
    # 落石
    b.box(-0.34, -0.10, 0.05, 0.18, 0.14, 0.10, "floor_hi", rot=(0, 0, 0.4))
    b.box(0.32, 0.14, 0.05, 0.15, 0.12, 0.10, "floor_hi", rot=(0, 0, -0.3))
    DK._diamond_xz(b, 0, 0.62, 0.065, 0.08, -0.20, -0.17, "glow_soft")
    DK._diamond_xz(b, 0, 0.36, 0.05, 0.06, -0.20, -0.17, "glow_soft")


def _p_cracked_safe(b):
    b.box(0, 0, 0.05, 0.98, 0.50, 0.10, "wall_lo")
    b.box(0, 0.03, 0.69, 0.86, 0.46, 1.18, "steel_dk")
    # 柜内开口（发光宝物）
    b.box(0, -0.21, 0.68, 0.60, 0.04, 0.86, "dark")
    b.box(0, -0.19, 0.68, 0.48, 0.03, 0.72, "glow_soft")
    b.box(0, -0.17, 0.60, 0.30, 0.04, 0.18, "gold")
    # 斜开的库门（绕左前铰链小角度打开，整体宽 ≤1.1m）
    b.box(-0.27, -0.27, 0.68, 0.60, 0.09, 0.98, "steel", rot=(0, 0, 0.34))
    b.box(-0.27, -0.325, 0.68, 0.48, 0.03, 0.80, "pat", rot=(0, 0, 0.34))
    b.box(-0.26, -0.345, 0.68, 0.22, 0.04, 0.22, "gold", rot=(0, 0, 0.34 + math.pi / 4))
    b.box(-0.25, -0.36, 0.68, 0.09, 0.04, 0.09, "gold_hi", rot=(0, 0, 0.34))
    # 柜顶金饰与金币
    b.box(0, 0.03, 1.31, 0.90, 0.48, 0.06, "gold")
    for sx in (-1, 1):
        b.box(sx * 0.34, 0.03, 1.38, 0.12, 0.12, 0.10, "gold_hi")
        DK._diamond_xz(b, sx * 0.34, 1.46, 0.075, 0.07, 0.0, 0.06, "glow")
    # 裂缝金线
    b.beam((-0.30, -0.24, 1.18), (-0.10, -0.24, 0.86), 0.045, 0.03, "gold_hi")
    b.beam((0.20, -0.24, 0.32), (0.34, -0.24, 0.62), 0.04, 0.03, "gold_hi")
    DK._diamond_xz(b, 0.36, 0.10, 0.075, 0.055, 0.18, 0.24, "gold_hi")
    DK._diamond_xz(b, -0.30, 0.10, 0.065, 0.05, -0.26, -0.20, "gold_hi")


def _p_coin_fountain(b):
    b.prism([(math.cos(TAU * i / 8 + 0.2) * 0.44, math.sin(TAU * i / 8 + 0.2) * 0.44) for i in range(8)], 0.0, 0.18, "wall_hi")
    b.cone(0, 0, 0.18, 0.40, 0.32, 0.26, 8, "pat")
    b.cone(0, 0, 0.40, 0.62, 0.21, 0.17, 8, "floor_hi")
    b.cone(0, 0, 0.62, 0.84, 0.13, 0.08, 8, "gold")
    b.ellipsoid(0, 0, 0.92, 0.10, 0.10, 0.12, "gem", seg=6, rings=3)
    # 溢出的金币（六边形叠币，6 枚）
    for (cx, cy, cz, r, mat) in ((-0.24, 0.06, 0.42, 0.10, "gold_hi"), (0.22, -0.08, 0.42, 0.11, "gold"), (0.0, 0.22, 0.42, 0.09, "gold_hi"),
                                 (-0.08, -0.02, 0.64, 0.075, "gold_hi"), (0.10, 0.10, 0.65, 0.07, "gold"), (-0.28, -0.24, 0.20, 0.08, "gold")):
        b.cone(cx, cy, cz - 0.03, cz + 0.03, r, r * 0.92, 6, mat)
    for sx in (-1, 1):
        DK._diamond(b, sx * 0.30, -0.22, 0.065, 0.05, 0.20, 0.26, "gold_hi")


def _p_amulet_stand(b):
    b.prism([(math.cos(TAU * i / 6) * 0.22, math.sin(TAU * i / 6) * 0.22) for i in range(6)], 0.0, 0.10, "wall_hi")
    b.box(0, 0, 0.58, 0.06, 0.06, 0.96, "gold")
    b.box(0, 0, 1.06, 0.54, 0.05, 0.05, "gold")
    DK._diamond_xz(b, 0, 1.20, 0.075, 0.09, -0.03, 0.03, "glow")
    for sx in (-1, 1):
        DK._diamond_xz(b, sx * 0.27, 1.06, 0.055, 0.055, -0.03, 0.03, "gold_hi")
    # 三件挂饰
    for sx, kind in ((-0.18, 0), (0.0, 1), (0.18, 2)):
        b.box(sx, 0, 0.94, 0.015, 0.015, 0.20, "gold")
        if kind == 0:
            DK._diamond_xz(b, sx, 0.76, 0.085, 0.11, -0.025, 0.025, "gem")
        elif kind == 1:
            b.ring_xz(sx, 0.78, -0.025, 0.025, 0.045, 0.085, 6, "gold_hi")
            DK._diamond_xz(b, sx, 0.78, 0.035, 0.045, -0.03, 0.03, "glow")
        else:
            b.box(sx, 0, 0.80, 0.055, 0.04, 0.11, "gold_hi")
            b.box(sx + 0.035, 0, 0.76, 0.05, 0.04, 0.04, "gold_hi")
            DK._diamond_xz(b, sx, 0.72, 0.05, 0.06, -0.025, 0.025, "gem")
    DK._diamond_xz(b, 0, 0.30, 0.06, 0.07, -0.22, -0.19, "gold_hi")


# ================================================================== 8. 霜镜秘廊
def _p_ice_spire(b):
    b.prism([(math.cos(TAU * i / 7) * 0.42, math.sin(TAU * i / 7) * 0.42) for i in range(7)], 0.0, 0.14, "wall_hi")
    shards = [((0.0, 0.0, 0.14), (0.02, 0.0, 1.46), 0.17, 5, "ice"),
              ((-0.25, 0.10, 0.14), (-0.36, 0.14, 0.94), 0.12, 5, "crystal"),
              ((0.26, 0.08, 0.14), (0.40, 0.10, 1.08), 0.13, 5, "ice"),
              ((-0.04, -0.26, 0.14), (-0.10, -0.40, 0.82), 0.11, 5, "crystal"),
              ((0.10, 0.26, 0.14), (0.16, 0.38, 0.74), 0.10, 5, "ice_hi")]
    for base, tip, r, sides, mat in shards:
        b.shard(base, tip, r, sides, mat, base_cap=True)
    for (sx, sy, sz, h) in ((-0.32, -0.16, 0.14, 0.42), (0.34, -0.14, 0.14, 0.36), (0.02, 0.34, 0.14, 0.34)):
        b.shard((sx, sy, sz), (sx * 1.12, sy * 1.12, sz + h), 0.07, 4, "ice_hi", base_cap=True)
    DK._diamond_xz(b, 0.26, 0.30, 0.07, 0.09, 0.20, 0.28, "glow")


def _p_frost_bloom(b):
    b.cone(0, 0, 0.0, 0.22, 0.26, 0.16, 8, "stone")
    b.cone(0, 0, 0.22, 0.64, 0.08, 0.06, 6, "ice_dk")
    b.ellipsoid(0, 0, 0.84, 0.15, 0.15, 0.13, "glow", seg=6, rings=3)
    for i in range(6):
        a = TAU * i / 6
        ca, sa = math.cos(a), math.sin(a)
        b.beam((ca * 0.10, sa * 0.10, 0.84), (ca * 0.42, sa * 0.42, 0.84), 0.06, 0.05, "ice")
        DK._diamond(b, ca * 0.46, sa * 0.46, 0.075, 0.075, 0.80, 0.88, "ice_hi")
        # 短枝（朝上）
        b.beam((ca * 0.28, sa * 0.28, 0.86), (ca * 0.34 - sa * 0.12, sa * 0.34 + ca * 0.12, 0.98), 0.035, 0.035, "glow_soft")
    b.ring_xy(0, 0, 0.22, 0.26, 0.17, 0.25, 8, "glow_soft", skip_inner=True)


def _p_frozen_pillar(b):
    b.prism([(math.cos(TAU * i / 8) * 0.32, math.sin(TAU * i / 8) * 0.32) for i in range(8)], 0.0, 0.16, "stone")
    b.prism([(math.cos(TAU * i / 8 + 0.2) * 0.26, math.sin(TAU * i / 8 + 0.2) * 0.26) for i in range(8)], 0.16, 0.26, "wall_hi")
    b.cone(0, 0, 0.26, 1.52, 0.23, 0.19, 8, "ice_dk")
    # 封在柱里的发光晶核（正面露出）
    b.shard((0, -0.10, 0.42), (0, -0.10, 1.36), 0.10, 4, "ice_hi", base_cap=True)
    b.box(0, -0.235, 0.88, 0.07, 0.02, 0.86, "glow")
    for sx in (-1, 1):
        b.shard((sx * 0.22, -0.05, 0.40), (sx * 0.32, -0.08, 0.92), 0.08, 4, "crystal", base_cap=True)
    b.cone(0, 0, 1.52, 1.64, 0.27, 0.21, 8, "wall_hi")
    b.cone(0, 0, 1.64, 1.82, 0.17, 0.05, 6, "ice")
    # 垂冰
    for (ix, iy, drop) in ((-0.24, -0.12, 0.22), (0.24, -0.10, 0.28), (-0.08, -0.26, 0.18), (0.12, 0.24, 0.2)):
        b.shard((ix, iy, 1.50), (ix * 1.06, iy * 1.06, 1.50 - drop), 0.055, 4, "ice_hi", base_cap=False)
    DK._diamond_xz(b, 0, 0.80, 0.06, 0.08, -0.25, -0.23, "glow")


def _p_ice_arch(b):
    for sx in (-1, 1):
        b.prism([(math.cos(TAU * i / 6) * 0.22, math.sin(TAU * i / 6) * 0.22) for i in range(6)], 0.0, 0.14, "wall_hi", origin=(sx * 0.40, 0, 0)) if False else None
        b.cone(sx * 0.40, 0, 0.0, 0.24, 0.22, 0.16, 6, "stone")
        b.box(sx * 0.42, 0, 0.58, 0.20, 0.28, 0.70, "ice_dk")
        b.box(sx * 0.42, -0.15, 0.58, 0.05, 0.02, 0.56, "glow_soft")
    b.ring_xz(0, 0.92, -0.16, 0.16, 0.32, 0.50, 7, "ice", a0=0.0, a1=math.pi)
    b.ring_xz(0, 0.92, -0.175, -0.16, 0.38, 0.44, 7, "ice_hi", a0=0.0, a1=math.pi)
    # 垂冰
    for (hx, drop) in ((-0.20, 0.30), (0.02, 0.22), (0.22, 0.26)):
        top_z = 0.92 + math.sqrt(max(0.0, 0.32 ** 2 - hx ** 2)) - 0.02
        b.shard((hx, 0, top_z), (hx, 0, top_z - drop), 0.06, 4, "ice_hi", base_cap=False)
    for sx in (-1, 1):
        b.shard((sx * 0.42, 0.10, 0.92), (sx * 0.56, 0.12, 1.34), 0.08, 4, "crystal", base_cap=True)
    DK._diamond_xz(b, 0, 1.40, 0.08, 0.09, -0.04, 0.04, "glow")


def _p_snow_lantern(b):
    b.cone(0, 0, 0.0, 0.10, 0.21, 0.17, 6, "stone")
    b.cone(0, 0, 0.10, 0.18, 0.17, 0.14, 6, "ice_dk")
    b.box(0, 0, 0.20, 0.27, 0.27, 0.04, "ice_dk")
    b.cone(0, 0, 0.22, 0.54, 0.115, 0.115, 6, "glow")
    # 六根冰栏
    for i in range(4):
        a = TAU * i / 4 + 0.4
        b.box(math.cos(a) * 0.15, math.sin(a) * 0.15, 0.38, 0.028, 0.028, 0.38, "ice_dk")
    b.cone(0, 0, 0.58, 0.70, 0.19, 0.06, 6, "ice")
    b.shard((0, 0, 0.70), (0, 0, 0.96), 0.10, 4, "ice_hi", base_cap=True)
    for (sx, sy, h) in ((-0.20, 0.10, 0.30), (0.22, 0.06, 0.26), (0.02, -0.20, 0.24)):
        b.shard((sx, sy, 0.12), (sx * 1.1, sy * 1.1, 0.12 + h), 0.055, 4, "crystal", base_cap=True)
    DK._diamond_xz(b, 0, 1.06, 0.06, 0.08, -0.03, 0.03, "glow")


# ================================================================== 9. 虚空镜座
def _p_void_throne(b):
    b.box(0, 0.04, 0.06, 1.00, 0.90, 0.12, "obsidian")
    b.box(0, 0.04, 0.18, 0.82, 0.72, 0.12, "obs_hi")
    b.box(0, -0.37, 0.12, 0.66, 0.02, 0.04, "glow_soft")
    # 座 + 垫
    b.box(0, 0.02, 0.40, 0.52, 0.46, 0.32, "obsidian")
    b.box(0, 0.02, 0.60, 0.46, 0.40, 0.08, "crimson")
    # 靠背
    b.box(0, 0.30, 1.08, 0.58, 0.14, 0.96, "obsidian")
    b.box(0, 0.22, 1.10, 0.34, 0.04, 0.62, "crimson")
    for sx in (-1, 1):
        b.box(sx * 0.34, 0.04, 0.58, 0.14, 0.56, 0.20, "obs_hi")
        b.box(sx * 0.34, 0.04, 0.70, 0.15, 0.54, 0.05, "crimson")
        DK._diamond_xz(b, sx * 0.34, 0.74, 0.075, 0.075, -0.26, -0.22, "red")
        b.box(sx * 0.22, -0.24, 0.30, 0.10, 0.10, 0.24, "obs_hi")
        b.box(sx * 0.19, 0.29, 1.10, 0.04, 0.02, 0.66, "glow_soft")
    # 靠背尖刺
    for i, (sx, h) in enumerate(((-0.25, 0.22), (-0.11, 0.30), (0.0, 0.36), (0.11, 0.30), (0.25, 0.22))):
        b.shard((sx, 0.30, 1.54), (sx * 1.25, 0.30, 1.54 + h), 0.075, 4, "obsidian" if i % 2 else "obs_hi", base_cap=False)
    b.ellipsoid(0, 0.19, 1.36, 0.10, 0.07, 0.12, "red", seg=6, rings=3)
    DK._diamond_xz(b, 0, 1.76, 0.07, 0.09, 0.26, 0.34, "red")
    # 台阶红纹
    b.box(0, -0.25, 0.24, 0.30, 0.03, 0.035, "glow_soft")


def _p_obsidian_spike(b):
    b.prism([(math.cos(TAU * i / 7) * 0.30, math.sin(TAU * i / 7) * 0.30) for i in range(7)], 0.0, 0.14, "obsidian")
    b.ring_xy(0, 0, 0.14, 0.18, 0.16, 0.24, 8, "glow_soft", skip_inner=True)
    b.shard((0, 0, 0.14), (0.04, 0, 1.46), 0.20, 5, "obs_hi", waist=0.52, waist_k=0.55)
    b.box(0.04, -0.11, 0.78, 0.045, 0.035, 0.90, "glow_soft")
    # 悬浮碎刺
    for (fx, fy, fz, dx, dz) in ((0.34, 0.06, 0.86, 0.06, 0.26), (-0.30, 0.10, 1.06, -0.05, 0.24), (0.10, -0.28, 1.24, 0.04, 0.22)):
        b.shard((fx, fy, fz), (fx + dx, fy, fz + dz), 0.075, 4, "obsidian", waist=0.35, waist_k=0.5, base_cap=True)
    DK._diamond_xz(b, -0.22, 0.54, 0.06, 0.07, -0.24, -0.20, "red")
    DK._diamond_xz(b, 0.24, 0.40, 0.05, 0.06, -0.20, -0.16, "red")


def _p_crimson_brazier(b):
    # 三足
    for k in range(3):
        a = TAU * k / 3 + 0.5
        b.beam((math.cos(a) * 0.24, math.sin(a) * 0.24, 0.02), (math.cos(a) * 0.10, math.sin(a) * 0.10, 0.40), 0.055, 0.055, "obsidian")
        b.box(math.cos(a) * 0.25, math.sin(a) * 0.25, 0.03, 0.10, 0.10, 0.06, "obs_hi", rot=(0, 0, a))
    b.cone(0, 0, 0.40, 0.64, 0.16, 0.28, 8, "obs_hi")
    b.ring_xy(0, 0, 0.64, 0.68, 0.25, 0.31, 8, "obsidian", skip_inner=False)
    b.disk_z(0, 0, 0.66, 0.25, 8, "red_dk")
    b.disk_z(0, 0, 0.68, 0.18, 8, "glow_soft")
    # 三簇血焰
    for (fx, fy, fz, h, r, mat) in ((-0.10, 0.04, 0.68, 0.46, 0.11, "glow"), (0.10, -0.02, 0.68, 0.38, 0.10, "red"), (0.0, 0.10, 0.68, 0.30, 0.085, "glow")):
        b.shard((fx, fy, fz), (fx * 0.6, fy * 0.6, fz + h), r, 4, "glow" if mat == "glow" else "red", waist=0.45, waist_k=0.55, base_cap=False)
    # 盆沿尖齿
    for k in range(4):
        a = TAU * k / 4 + 0.2
        b.shard((math.cos(a) * 0.29, math.sin(a) * 0.29, 0.66), (math.cos(a) * 0.34, math.sin(a) * 0.34, 0.82), 0.045, 4, "obsidian", base_cap=False)
    DK._diamond_xz(b, 0, 0.88, 0.06, 0.09, 0.0, 0.0, "glow") if False else None


def _p_floating_shards(b):
    b.prism([(math.cos(TAU * i / 8) * 0.30, math.sin(TAU * i / 8) * 0.30) for i in range(8)], 0.0, 0.16, "obsidian")
    b.ring_xy(0, 0, 0.16, 0.20, 0.18, 0.26, 8, "glow_soft", skip_inner=True)
    b.cone(0, 0, 0.20, 0.46, 0.10, 0.06, 6, "obs_hi")
    b.ellipsoid(0, 0, 0.86, 0.15, 0.15, 0.18, "red", seg=8, rings=4)
    # 四片环绕碎刃
    for (fx, fy, fz, tilt) in ((0.32, 0.04, 0.88, 0.35), (-0.32, 0.02, 0.80, -0.4), (0.04, 0.32, 0.96, 0.3), (0.0, -0.32, 0.74, -0.35)):
        b.shard((fx, fy, fz), (fx * 0.85, fy * 0.85, fz + 0.42), 0.10, 4, "obsidian" if abs(fx) > 0.2 else "obs_hi", waist=0.4, waist_k=0.6, base_cap=True, rot=tilt)
    DK._diamond_xz(b, 0, 1.26, 0.07, 0.09, -0.03, 0.03, "glow")
    for (fx, fy) in ((-0.22, -0.22), (0.24, 0.20), (-0.24, 0.20)):
        DK._diamond(b, fx, fy, 0.055, 0.055, 0.20, 0.26, "glow_soft")


def _p_throne_banner(b):
    b.prism([(math.cos(TAU * i / 6) * 0.20, math.sin(TAU * i / 6) * 0.20) for i in range(6)], 0.0, 0.12, "obsidian")
    b.ring_xy(0, 0, 0.12, 0.16, 0.10, 0.17, 6, "glow_soft", skip_inner=True)
    b.cone(0, 0, 0.16, 1.40, 0.04, 0.035, 5, "obs_hi")
    b.shard((0, 0, 1.38), (0, 0, 1.56), 0.07, 4, "cap", base_cap=False)
    b.box(0, 0, 1.30, 0.50, 0.05, 0.05, "obs_hi")
    for sx in (-1, 1):
        DK._diamond_xz(b, sx * 0.26, 1.30, 0.055, 0.055, -0.03, 0.03, "red")
    # 破边血旗
    b.box(0.04, -0.035, 0.90, 0.40, 0.03, 0.76, "crimson")
    b.box(0.04, -0.052, 0.90, 0.32, 0.01, 0.10, "red_dk")
    b.box(0.04, -0.052, 0.72, 0.32, 0.01, 0.07, "red_dk")
    for (sx, drop) in ((-0.12, 0.16), (0.04, 0.24), (0.20, 0.14)):
        DK._xz_poly(b, [(sx, 0.52), (sx + 0.12, 0.52), (sx + 0.06, 0.52 - drop)], -0.05, -0.02, "crimson")
    DK._diamond_xz(b, 0.04, 0.96, 0.09, 0.11, -0.07, -0.045, "glow")
    # 旗面底边穗
    for sx in (-0.10, 0.18):
        b.box(sx, -0.05, 0.44, 0.025, 0.02, 0.12, "gold_hi" if False else "red")


# ================================================================== 10. 终焉镜界
def _p_altar_steps(b):
    b.prism([(math.cos(TAU * i / 8 + 0.2) * 0.58, math.sin(TAU * i / 8 + 0.2) * 0.58) for i in range(8)], 0.0, 0.18, "pat")
    b.prism([(math.cos(TAU * i / 8 + 0.2) * 0.44, math.sin(TAU * i / 8 + 0.2) * 0.44) for i in range(8)], 0.18, 0.38, "floor_hi")
    b.ring_xy(0, 0, 0.38, 0.42, 0.36, 0.46, 8, "gold", rot=0.2, skip_inner=True)
    b.prism([(math.cos(TAU * i / 8 + 0.2) * 0.28, math.sin(TAU * i / 8 + 0.2) * 0.28) for i in range(8)], 0.42, 0.78, "white")
    b.box(0, 0, 0.81, 0.54, 0.54, 0.06, "white_hi")
    b.ring_xy(0, 0, 0.84, 0.87, 0.16, 0.24, 8, "gold_hi", skip_inner=True)
    DK._diamond_xz(b, 0, 0.88, 0.12, 0.12, -0.02, 0.02, "glow")
    # 四角小柱
    for i in range(4):
        a = TAU * i / 4 + TAU / 8
        px, py = math.cos(a) * 0.36, math.sin(a) * 0.36
        b.box(px, py, 0.52, 0.10, 0.10, 0.26, "white")
        DK._diamond_xz(b, px, 0.69, 0.06, 0.07, py - 0.025, py + 0.025, "gold_hi")
    for sx in (-1, 1):
        b.box(sx * 0.30, -0.50, 0.09, 0.16, 0.03, 0.05, "glow_soft")


def _p_halo_ring(b):
    b.prism([(math.cos(TAU * i / 8) * 0.30, math.sin(TAU * i / 8) * 0.30) for i in range(8)], 0.0, 0.12, "white")
    b.prism([(math.cos(TAU * i / 8 + 0.2) * 0.23, math.sin(TAU * i / 8 + 0.2) * 0.23) for i in range(8)], 0.12, 0.22, "floor_hi")
    b.ring_xy(0, 0, 0.22, 0.26, 0.17, 0.25, 8, "gold", skip_inner=True)
    for sx in (-1, 1):
        b.beam((sx * 0.16, 0, 0.24), (sx * 0.20, 0, 0.70), 0.055, 0.055, "gold")
    # 悬空白金镜环
    b.ring_xz(0, 1.06, -0.07, 0.07, 0.34, 0.44, 10, "gold_hi")
    b.ring_xz(0, 1.06, -0.055, 0.055, 0.40, 0.42, 10, "glow_soft")
    # 环内八芒
    for i in range(4):
        a = TAU * i / 4 + TAU / 8
        ca, sa = math.cos(a), math.sin(a)
        b.beam((ca * 0.16, 0, 1.06 + sa * 0.16), (ca * 0.30, 0, 1.06 + sa * 0.30), 0.045, 0.045, "gold")
    b.ellipsoid(0, 0, 1.06, 0.11, 0.09, 0.11, "glow", seg=6, rings=3)
    for i in range(2):
        a = TAU * i / 2 + math.pi / 2
        DK._diamond_xz(b, math.cos(a) * 0.44, 1.06 + math.sin(a) * 0.44, 0.06, 0.055, -0.075, 0.075, "glow")
    DK._diamond_xz(b, 0, 0.34, 0.08, 0.075, -0.19, -0.14, "gold_hi")


def _p_light_pillar(b):
    b.prism([(math.cos(TAU * i / 8 + 0.2) * 0.30, math.sin(TAU * i / 8 + 0.2) * 0.30) for i in range(8)], 0.0, 0.14, "pat")
    b.prism([(math.cos(TAU * i / 8 + 0.2) * 0.24, math.sin(TAU * i / 8 + 0.2) * 0.24) for i in range(8)], 0.14, 0.24, "white")
    b.cone(0, 0, 0.24, 1.56, 0.18, 0.16, 8, "white")
    b.box(0, -0.165, 0.90, 0.05, 0.025, 1.16, "gold_hi")
    for sx in (-1, 1):
        b.box(sx * 0.11, -0.14, 0.90, 0.03, 0.02, 1.10, "wall_hi")
    b.cone(0, 0, 1.56, 1.68, 0.22, 0.27, 8, "gold")
    b.box(0, 0, 1.72, 0.46, 0.46, 0.06, "white_hi")
    b.ring_xy(0, 0, 1.75, 1.83, 0.16, 0.22, 8, "gold_hi", skip_inner=True)
    b.shard((0, 0, 1.75), (0, 0, 1.88), 0.075, 4, "white_hi", base_cap=False)
    for i in range(4):
        a = TAU * i / 4 + TAU / 8
        DK._diamond_xz(b, math.cos(a) * 0.22, 1.86, 0.045, 0.05, math.sin(a) * 0.22 - 0.03, math.sin(a) * 0.22 + 0.03, "glow")


def _p_glass_saint(b):
    b.prism([(math.cos(TAU * i / 8 + 0.2) * 0.28, math.sin(TAU * i / 8 + 0.2) * 0.28) for i in range(8)], 0.0, 0.16, "pat")
    b.prism([(math.cos(TAU * i / 8 + 0.2) * 0.22, math.sin(TAU * i / 8 + 0.2) * 0.22) for i in range(8)], 0.16, 0.26, "white")
    b.cone(0, 0, 0.26, 0.76, 0.20, 0.14, 8, "white")
    b.cone(0, 0, 0.76, 1.04, 0.14, 0.17, 8, "white_hi")
    b.cone(0, 0, 1.04, 1.26, 0.17, 0.10, 8, "white")
    # 兜帽头
    b.cone(0, 0, 1.22, 1.46, 0.16, 0.07, 8, "floor_hi")
    b.ellipsoid(0, -0.04, 1.34, 0.12, 0.12, 0.14, "white_hi", seg=8, rings=4)
    b.ellipsoid(0, -0.135, 1.34, 0.075, 0.025, 0.095, "dark", seg=4, rings=3)
    # 双臂捧光球
    for sx in (-1, 1):
        b.beam((sx * 0.15, 0, 1.12), (sx * 0.05, -0.22, 1.02), 0.06, 0.06, "white")
        b.box(sx * 0.045, -0.22, 1.02, 0.065, 0.075, 0.065, "white_hi")
    b.ellipsoid(0, -0.26, 1.06, 0.10, 0.10, 0.10, "glow", seg=6, rings=3)
    # 头后金环
    b.ring_xz(0, 1.35, 0.11, 0.15, 0.13, 0.17, 8, "gold_hi")
    DK._diamond_xz(b, 0, 0.62, 0.06, 0.08, -0.20, -0.17, "glow_soft")


def _p_crown_arch(b):
    for sx in (-1, 1):
        b.box(sx * 0.42, 0, 0.06, 0.22, 0.36, 0.12, "wall_hi")
        b.box(sx * 0.42, 0, 0.66, 0.14, 0.20, 1.06, "white")
        b.box(sx * 0.42, -0.11, 0.80, 0.04, 0.02, 0.72, "gold_hi")
        b.box(sx * 0.42, 0, 0.62, 0.17, 0.22, 0.05, "gold")
    b.box(0, 0, 0.10, 0.92, 0.28, 0.08, "pat")
    # 尖拱
    b.beam((-0.42, 0, 1.18), (0, 0, 1.48), 0.14, 0.22, "white_hi")
    b.beam((0.42, 0, 1.18), (0, 0, 1.48), 0.14, 0.22, "white_hi")
    b.box(0, 0, 1.22, 0.14, 0.24, 0.14, "gold")
    DK._diamond_xz(b, 0, 1.40, 0.075, 0.09, -0.13, -0.10, "glow")
    # 冠冕五芒（最高 1.55）
    b.beam((0.0, 0, 1.44), (0.0, 0, 1.55), 0.055, 0.055, "gold_hi")
    for sx in (-1, 1):
        b.beam((sx * 0.14, 0, 1.33), (sx * 0.18, 0, 1.47), 0.05, 0.05, "gold")
        b.beam((sx * 0.30, 0, 1.22), (sx * 0.36, 0, 1.40), 0.05, 0.05, "gold")
    for sx in (-1, 1):
        DK._diamond_xz(b, sx * 0.42, 1.20, 0.07, 0.08, -0.12, -0.08, "glow_soft")
    DK._diamond_xz(b, 0, 0.20, 0.10, 0.07, -0.15, -0.13, "gold_hi")


PROP_BUILDERS = {
    "mirror_corridor": {
        "prop_shard_arch": _p_shard_arch,
        "prop_mirror_mobile": _p_mirror_mobile,
        "prop_shard_pile": _p_shard_pile,
        "prop_lantern_post": _p_lantern_post,
        "prop_cracked_frame": _p_cracked_frame,
    },
    "shadow_nest": {
        "prop_vine_pillar": _p_vine_pillar,
        "prop_cocoon": _p_cocoon,
        "prop_bone_spire": _p_bone_spire,
        "prop_hand_pod": _p_hand_pod,
        "prop_web_arch": _p_web_arch,
    },
    "glass_garden": {
        "prop_glass_bloom": _p_glass_bloom,
        "prop_leaf_fan": _p_leaf_fan,
        "prop_crystal_planter": _p_crystal_planter,
        "prop_glass_vine_arch": _p_glass_vine_arch,
        "prop_dew_lamp": _p_dew_lamp,
    },
    "echo_abyss": {
        "prop_sound_bell": _p_sound_bell,
        "prop_wave_stele": _p_wave_stele,
        "prop_resonance_ring": _p_resonance_ring,
        "prop_echo_horn": _p_echo_horn,
        "prop_ripple_basin": _p_ripple_basin,
    },
    "reflection_hall": {
        "prop_gilt_mirror": _p_gilt_mirror,
        "prop_offset_column": _p_offset_column,
        "prop_gold_frame": _p_gold_frame,
        "prop_velvet_bench": _p_velvet_bench,
        "prop_candelabra": _p_candelabra,
    },
    "deep_mirror": {
        "prop_well_ring": _p_well_ring,
        "prop_nested_gate": _p_nested_gate,
        "prop_water_obelisk": _p_water_obelisk,
        "prop_mirror_ladder": _p_mirror_ladder,
        "prop_drowned_lamp": _p_drowned_lamp,
    },
    "cracked_vault": {
        "prop_treasure_pile": _p_treasure_pile,
        "prop_broken_pillar": _p_broken_pillar,
        "prop_cracked_safe": _p_cracked_safe,
        "prop_coin_fountain": _p_coin_fountain,
        "prop_amulet_stand": _p_amulet_stand,
    },
    "frozen_glass": {
        "prop_ice_spire": _p_ice_spire,
        "prop_frost_bloom": _p_frost_bloom,
        "prop_frozen_pillar": _p_frozen_pillar,
        "prop_ice_arch": _p_ice_arch,
        "prop_snow_lantern": _p_snow_lantern,
    },
    "void_throne": {
        "prop_void_throne": _p_void_throne,
        "prop_obsidian_spike": _p_obsidian_spike,
        "prop_crimson_brazier": _p_crimson_brazier,
        "prop_floating_shards": _p_floating_shards,
        "prop_throne_banner": _p_throne_banner,
    },
    "final_glass": {
        "prop_altar_steps": _p_altar_steps,
        "prop_halo_ring": _p_halo_ring,
        "prop_light_pillar": _p_light_pillar,
        "prop_glass_saint": _p_glass_saint,
        "prop_crown_arch": _p_crown_arch,
    },
}


def build_prop(tid, name):
    b = K.Builder(name)
    DK.reg(b, PALETTES[tid])
    _extras(b, tid)
    PROP_BUILDERS[tid][name](b)
    return b
