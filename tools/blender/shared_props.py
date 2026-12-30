# -*- coding: utf-8 -*-
"""shared_props.py — 全主题共用交互道具（中性偏冷配色 + 发光，可适配 10 个主题）。
输出到 assets/models/dungeon/shared/：
  portal_return / portal_next / portal_rift / chest / shop_stall / mirror_spring / rift_crystal / boss_dais
坐标同 dgeokit：-Y 为正面（glTF +Z），Z 上，原点底面中心。
"""
import math
import dgeokit as K
import dungeon_kit as DK

TAU = math.pi * 2.0


def _reg(b):
    b.mat("stone", (0.17, 0.20, 0.29), rough=0.82)
    b.mat("stone_hi", (0.30, 0.35, 0.47), rough=0.72)
    b.mat("stone_lo", (0.09, 0.11, 0.17), rough=0.88)
    b.mat("steel", (0.40, 0.46, 0.58), rough=0.36, metal=0.62)
    b.mat("steel_dk", (0.20, 0.24, 0.34), rough=0.45, metal=0.55)
    b.mat("dark", (0.045, 0.055, 0.10), rough=0.9)
    b.mat("cyan", (0.46, 0.84, 1.0), rough=0.35, emit=(0.46, 0.84, 1.0), emit_strength=2.6)
    b.mat("cyan_soft", (0.46, 0.84, 1.0), rough=0.4, emit=(0.46, 0.84, 1.0), emit_strength=1.3)
    b.mat("purple", (0.80, 0.48, 1.0), rough=0.35, emit=(0.80, 0.48, 1.0), emit_strength=2.4)
    b.mat("purple_soft", (0.80, 0.48, 1.0), rough=0.4, emit=(0.80, 0.48, 1.0), emit_strength=1.2)
    b.mat("gold", (0.94, 0.76, 0.40), rough=0.30, metal=0.55)
    b.mat("gold_hi", (1.0, 0.88, 0.55), rough=0.3, metal=0.45, emit=(1.0, 0.84, 0.45), emit_strength=0.7)
    b.mat("mirror", (0.34, 0.44, 0.60), rough=0.12, metal=0.72)
    b.mat("water", (0.16, 0.50, 0.68), rough=0.10, metal=0.2, emit=(0.2, 0.62, 0.85), emit_strength=0.9)
    b.mat("wood", (0.32, 0.22, 0.16), rough=0.85)
    b.mat("wood_hi", (0.48, 0.34, 0.22), rough=0.78)
    b.mat("cloth", (0.18, 0.22, 0.44), rough=0.9)
    b.mat("cloth_hi", (0.30, 0.38, 0.66), rough=0.85)
    b.mat("crimson", (0.48, 0.12, 0.16), rough=0.88)
    return b


def _diamond_xy(b, cx, cy, rx, ry, z0, z1, mat):
    DK._diamond(b, cx, cy, rx, ry, z0, z1, mat)


# ------------------------------------------------------------------ portal_return
def _portal_return(b):
    # 地面镜环（外半径约 1.24m）
    b.ring_xy(0, 0, 0.0, 0.06, 0.90, 1.24, 16, "stone_hi", skip_inner=False)
    b.ring_xy(0, 0, 0.06, 0.09, 0.98, 1.06, 16, "cyan_soft", skip_inner=True)
    for i in range(6):
        a = TAU * i / 6 + 0.3
        _diamond_xy(b, math.cos(a) * 1.14, math.sin(a) * 1.14, 0.11, 0.07, 0.06, 0.11, "cyan" if i % 2 == 0 else "cyan_soft")
    b.disk_z(0, 0, 0.02, 0.88, 16, "dark")
    b.disk_z(0, 0, 0.03, 0.62, 16, "mirror")
    b.ring_xy(0, 0, 0.03, 0.06, 0.62, 0.70, 16, "cyan_soft", skip_inner=True)
    # 双立柱
    for sx in (-1, 1):
        b.box(sx * 1.12, 0, 0.10, 0.32, 0.38, 0.14, "stone")
        b.box(sx * 1.12, 0, 0.72, 0.22, 0.30, 1.20, "stone_hi")
        b.box(sx * 1.12, -0.16, 0.74, 0.07, 0.02, 0.94, "cyan")
        b.box(sx * 1.12, 0, 1.34, 0.28, 0.36, 0.10, "steel")
        # 柱头尖饰
        b.shard((sx * 1.12, 0, 1.38), (sx * 1.16, 0, 1.60), 0.075, 4, "cyan_soft", base_cap=True)
    # 顶梁 + 斜撑
    b.box(0, 0, 1.46, 2.58, 0.30, 0.22, "steel")
    b.box(0, -0.06, 1.46, 2.0, 0.06, 0.06, "cyan")
    for sx in (-1, 1):
        b.beam((sx * 0.94, 0, 1.30), (sx * 0.52, 0, 1.46), 0.10, 0.10, "steel_dk")
    # 中央悬环徽（贴在顶梁正面）
    b.ring_xz(0, 1.32, -0.19, -0.13, 0.13, 0.22, 8, "cyan")
    b.box(0, -0.17, 1.32, 0.06, 0.05, 0.06, "cyan")
    b.shard((0, 0, 1.56), (0, 0, 1.60), 0.05, 4, "cyan_soft", base_cap=False)
    # 两侧小垂饰
    for sx in (-1, 1):
        b.box(sx * 0.74, -0.16, 1.32, 0.02, 0.02, 0.12, "steel")
        _diamond_xy(b, sx * 0.74, -0.16, 0.05, 0.05, 1.20, 1.26, "cyan_soft") if False else None
        b.shard((sx * 0.74, -0.16, 1.28), (sx * 0.74, -0.16, 1.18), 0.045, 4, "cyan_soft", base_cap=False)


# ------------------------------------------------------------------ portal_next
def _portal_next(b):
    b.box(0, 0, 0.05, 2.0, 1.8, 0.10, "stone")
    b.box(0, -0.05, 0.11, 1.6, 1.4, 0.04, "stone_hi")
    # 四级台阶（向 +Y 升高）
    for i in range(4):
        top = 0.34 + i * 0.20
        yc = -0.70 + i * 0.34
        w = 1.24 - i * 0.08
        b.box(0, yc, (0.10 + top) * 0.5, w, 0.34, top - 0.10, "stone_hi")
        b.box(0, yc - 0.175, top - 0.035, w - 0.10, 0.03, 0.05, "cyan")
    # 两侧斜栏
    for sx in (-1, 1):
        b.beam((sx * 0.74, -0.95, 0.22), (sx * 0.74, 0.52, 1.16), 0.10, 0.12, "steel")
        b.box(sx * 0.80, -0.60, 0.30, 0.16, 0.16, 0.50, "stone")
        b.ellipsoid(sx * 0.80, -0.60, 0.62, 0.09, 0.09, 0.10, "cyan", seg=6, rings=3)
    # 后方镜框与镜面
    for sx in (-1, 1):
        b.box(sx * 0.80, 0.62, 0.82, 0.14, 0.18, 1.44, "stone_hi")
        b.box(sx * 0.80, 0.52, 0.86, 0.04, 0.02, 1.16, "cyan")
    b.box(0, 0.62, 1.54, 1.84, 0.24, 0.16, "steel")
    b.box(0, 0.52, 1.54, 1.50, 0.04, 0.06, "cyan")
    b.box(0, 0.64, 0.86, 1.46, 0.06, 1.22, "mirror")
    b.box(0, 0.60, 0.86, 1.10, 0.02, 0.86, "dark")
    b.ring_xy(0, 0, 0.0, 0.0, 0.1, 0.2, 4, "dark") if False else None
    # 镜面中央光菱
    DK._diamond_xz(b, 0, 0.96, 0.20, 0.30, 0.585, 0.625, "cyan_soft")
    DK._diamond_xz(b, 0, 0.96, 0.10, 0.16, 0.57, 0.60, "cyan")
    # 上升箭头（三道浮空光菱）
    for i, (ay, az) in enumerate(((-0.52, 1.32), (-0.12, 1.48), (0.26, 1.64))):
        DK._diamond_xz(b, 0, az, 0.20 - i * 0.03, 0.12, ay - 0.03, ay + 0.03, "cyan" if i != 1 else "gold_hi")
    # 四角小灯柱
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.box(sx * 0.94, sy * 0.82, 0.18, 0.12, 0.12, 0.16, "steel_dk")
            b.ellipsoid(sx * 0.94, sy * 0.82, 0.30, 0.065, 0.065, 0.065, "cyan_soft", seg=6, rings=3)


# ------------------------------------------------------------------ portal_rift
def _portal_rift(b):
    # 地裂
    pts = [(-0.62, -0.18), (-0.34, -0.44), (0.02, -0.34), (0.38, -0.5), (0.66, -0.12), (0.48, 0.22), (0.62, 0.52), (0.18, 0.44), (-0.14, 0.62), (-0.46, 0.38), (-0.64, 0.16)]
    DK._poly(b, pts, 0.0, 0.05, "dark")
    # 发光裂缝（折线）
    seam = [(-0.50, -0.10), (-0.18, 0.02), (0.08, -0.12), (0.36, 0.10), (0.52, 0.36)]
    for i in range(len(seam) - 1):
        x0, y0 = seam[i]
        x1, y1 = seam[i + 1]
        dx, dy = x1 - x0, y1 - y0
        L = math.hypot(dx, dy)
        nx, ny = -dy / L * 0.065, dx / L * 0.065
        DK._poly(b, [(x0 + nx, y0 + ny), (x1 + nx, y1 + ny), (x1 - nx, y1 - ny), (x0 - nx, y0 - ny)], 0.05, 0.075, "purple" if i % 2 == 0 else "purple_soft")
    # 周围岩石尖
    for (rx, ry, h, mat) in ((-0.58, 0.22, 0.34, "stone_lo"), (0.56, -0.32, 0.38, "stone_lo"), (-0.30, -0.46, 0.30, "stone"),
                             (0.46, 0.46, 0.32, "stone"), (0.04, 0.60, 0.28, "stone_lo")):
        b.shard((rx, ry, 0.03), (rx * 1.10, ry * 1.10, h + 0.22), 0.10, 4, mat, waist=0.5, waist_k=0.6, base_cap=False)
    # 中央晶簇（5 根）
    crystals = [((0.0, 0.04, 0.05), (0.04, 0.06, 1.42), 0.20, 6, "purple_soft"),
                ((-0.22, 0.10, 0.05), (-0.42, 0.16, 0.98), 0.14, 5, "purple"),
                ((0.24, 0.06, 0.05), (0.44, 0.10, 1.10), 0.15, 5, "mirror"),
                ((-0.06, -0.28, 0.05), (-0.12, -0.44, 0.72), 0.11, 5, "purple_soft"),
                ((0.14, 0.34, 0.05), (0.24, 0.50, 0.80), 0.11, 4, "purple")]
    for base, tip, r, sides, mat in crystals:
        b.shard(base, tip, r, sides, mat, waist=0.58, waist_k=0.7, base_cap=True)
    # 环绕光点
    for (fx, fy, fz) in ((-0.50, 0.08, 0.86), (0.52, 0.14, 0.72), (0.22, -0.38, 0.92)):
        DK._diamond_xz(b, fx, fz, 0.075, 0.10, fy - 0.03, fy + 0.03, "purple" if fx > 0 else "purple_soft")
    for i in range(2):
        a = TAU * i / 2 + 0.4
        _diamond_xy(b, math.cos(a) * 0.74, math.sin(a) * 0.44, 0.08, 0.05, 0.05, 0.10, "purple_soft")


# ------------------------------------------------------------------ chest
def _chest(b):
    # 四脚
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.box(sx * 0.34, sy * 0.20, 0.06, 0.12, 0.12, 0.12, "steel_dk")
    # 箱体 + 箱盖
    b.box(0, 0, 0.34, 0.86, 0.56, 0.44, "wood")
    b.box(0, 0, 0.57, 0.90, 0.60, 0.08, "steel_dk")
    b.box(0, 0, 0.68, 0.82, 0.52, 0.14, "wood_hi")
    b.box(0, 0, 0.77, 0.68, 0.40, 0.06, "gold")
    # 发光缝隙
    b.box(0, -0.305, 0.55, 0.70, 0.02, 0.03, "cyan")
    b.box(0, 0.305, 0.55, 0.70, 0.02, 0.03, "cyan_soft")
    # 金色包边（正面）
    for sx in (-1, 1):
        b.box(sx * 0.40, -0.288, 0.36, 0.07, 0.03, 0.50, "gold")
    b.box(0, -0.288, 0.14, 0.86, 0.03, 0.07, "gold")
    # 锁扣 + 发光宝石
    b.box(0, -0.31, 0.46, 0.20, 0.04, 0.20, "gold_hi")
    DK._diamond_xz(b, 0, 0.46, 0.075, 0.09, -0.345, -0.315, "cyan")
    # 顶环
    b.ring_xz(0, 0.82, -0.045, 0.045, 0.08, 0.125, 8, "gold")
    # 侧边铆钉
    for sx in (-1, 1):
        for rz in (0.24, 0.47):
            DK._diamond_xz(b, sx * 0.445, rz, 0.04, 0.04, -0.05, 0.05, "gold_hi")


# ------------------------------------------------------------------ shop_stall
def _shop_stall(b):
    # 地垫（3.0 × 1.2）
    b.box(0, 0, 0.03, 3.0, 1.2, 0.06, "cloth")
    DK._diamond_xy(b, 0, 0, 1.25, 0.44, 0.06, 0.085, "cloth_hi") if False else None
    # 柜台 + 台面 + 前布
    b.box(0, 0.04, 0.48, 2.54, 0.64, 0.84, "wood")
    b.box(0, 0.04, 0.94, 2.74, 0.76, 0.08, "wood_hi")
    b.box(0, -0.30, 0.46, 2.36, 0.04, 0.62, "cloth")
    b.box(0, -0.325, 0.66, 2.36, 0.02, 0.08, "gold")
    b.box(0, -0.325, 0.26, 2.36, 0.02, 0.06, "gold")
    # 四根立柱
    for sx in (-1, 1):
        b.box(sx * 1.30, 0.36, 1.12, 0.11, 0.11, 2.12, "wood")
        b.box(sx * 1.30, -0.40, 1.00, 0.10, 0.10, 1.88, "wood")
        b.box(sx * 1.30, 0.36, 0.16, 0.18, 0.18, 0.14, "steel_dk")
    # 遮阳棚（微斜）+ 后梁 + 前檐波浪
    b.box(0, -0.02, 2.06, 2.94, 1.26, 0.07, "cloth_hi", rot=(0.14, 0, 0))
    b.box(0, 0.40, 2.14, 2.74, 0.10, 0.10, "wood")
    b.box(0, -0.62, 1.98, 2.94, 0.05, 0.12, "gold")
    for i in range(5):
        sx = -1.12 + i * 0.56
        DK._xz_poly(b, [(sx - 0.24, 1.94), (sx + 0.24, 1.94), (sx, 1.74)], -0.635, -0.60, "cloth_hi" if i % 2 == 0 else "gold")
    # 顶招牌板（无字，仅框与菱徽）
    b.box(0, -0.645, 1.84, 2.1, 0.08, 0.36, "wood")
    b.box(0, -0.69, 2.03, 2.16, 0.03, 0.05, "gold_hi")
    b.box(0, -0.69, 1.65, 2.16, 0.03, 0.05, "gold_hi")
    for sx in (-1, 1):
        b.box(sx * 1.06, -0.69, 1.84, 0.05, 0.03, 0.38, "gold_hi")
    DK._diamond_xz(b, 0, 1.84, 0.16, 0.14, -0.705, -0.685, "cyan")
    for sx in (-1, 1):
        DK._diamond_xz(b, sx * 0.56, 1.84, 0.10, 0.10, -0.705, -0.685, "gold_hi")
    # 两盏吊灯
    for sx in (-1, 1):
        b.box(sx * 0.92, -0.34, 1.94, 0.03, 0.03, 0.22, "steel_dk")
        b.cone(sx * 0.92, -0.34, 1.62, 1.82, 0.13, 0.09, 6, "cyan_soft")
        b.cone(sx * 0.92, -0.34, 1.82, 1.90, 0.15, 0.04, 6, "steel_dk")
        _diamond_xy(b, sx * 0.92, -0.34, 0.05, 0.05, 1.56, 1.62, "cyan") if False else None
    # 背柜 + 镜面 + 架子
    b.box(0, 0.44, 1.22, 2.36, 0.08, 1.94, "wood")
    b.box(0, 0.39, 1.34, 1.62, 0.05, 0.92, "mirror")
    for sx in (-1, 1):
        b.box(sx * 0.84, 0.39, 1.34, 0.06, 0.06, 0.98, "gold")
    b.box(0, 0.39, 1.85, 1.74, 0.06, 0.06, "gold")
    b.box(0, 0.39, 0.84, 1.74, 0.06, 0.06, "gold")
    # 架上货品
    for sx, kind in ((-0.62, 0), (-0.30, 1), (0.02, 2), (0.36, 0), (0.66, 1)):
        if kind == 0:
            b.cone(sx, 0.30, 0.98, 1.22, 0.06, 0.035, 6, "cyan_soft")
            b.cone(sx, 0.30, 1.22, 1.28, 0.04, 0.02, 6, "gold")
        elif kind == 1:
            b.box(sx, 0.30, 1.03, 0.13, 0.11, 0.16, "gold")
        else:
            b.ellipsoid(sx, 0.30, 1.08, 0.085, 0.08, 0.085, "purple", seg=6, rings=3)
    # 台面货品（3 件）
    b.ellipsoid(-0.86, -0.06, 1.04, 0.11, 0.11, 0.11, "cyan", seg=6, rings=3)
    b.box(-0.52, -0.02, 1.03, 0.18, 0.16, 0.16, "wood_hi")
    b.cone(0.78, -0.04, 0.98, 1.26, 0.07, 0.04, 6, "purple_soft")
    b.box(0.48, 0.02, 0.99, 0.24, 0.20, 0.10, "stone_hi")
    # 柜台小招牌
    b.box(0, -0.345, 0.86, 0.5, 0.03, 0.16, "wood_hi")
    DK._diamond_xz(b, 0, 0.86, 0.09, 0.065, -0.365, -0.35, "gold_hi")


# ------------------------------------------------------------------ mirror_spring
def _mirror_spring(b):
    # 石盆（外圈 / 盆沿 / 水面）
    b.ring_xy(0, 0, 0.0, 0.26, 0.94, 1.34, 16, "stone", skip_inner=False)
    b.ring_xy(0, 0, 0.26, 0.34, 1.16, 1.40, 16, "stone_hi", skip_inner=True)
    b.disk_z(0, 0, 0.20, 1.00, 16, "water")
    b.ring_xy(0, 0, 0.21, 0.24, 0.58, 0.72, 12, "cyan_soft", skip_inner=True)
    b.ring_xy(0, 0, 0.21, 0.24, 0.86, 0.94, 16, "cyan_soft", skip_inner=True)
    b.disk_z(0, 0, 0.22, 0.30, 12, "cyan")
    b.disk_z(0, 0, 0.24, 0.16, 8, "mirror")
    # 踏石
    for i in range(4):
        a = TAU * i / 4 + 0.4
        b.box(math.cos(a) * 1.42, math.sin(a) * 1.42, 0.12, 0.30, 0.24, 0.10, "stone_hi", rot=(0, 0, a))
    # 四角晶柱
    for i in range(4):
        a = TAU * i / 4 + 0.4
        px, py = math.cos(a) * 1.52, math.sin(a) * 1.52
        b.cone(px, py, 0.0, 0.16, 0.16, 0.11, 6, "stone")
        b.shard((px, py, 0.16), (px * 1.12, py * 1.12, 0.72), 0.10, 5, "cyan_soft" if i % 2 == 0 else "mirror", waist=0.6, waist_k=0.7, base_cap=False)
        DK._diamond_xy(b, px * 1.04, py * 1.04, 0.06, 0.06, 0.76, 0.84, "cyan") if False else None
    # 后侧两盏灯柱
    for sx in (-1, 1):
        b.box(sx * 0.62, 0.98, 0.46, 0.16, 0.16, 0.92, "stone_hi")
        b.box(sx * 0.62, 0.90, 0.60, 0.05, 0.02, 0.50, "cyan_soft")
        b.ellipsoid(sx * 0.62, 0.98, 1.02, 0.11, 0.11, 0.12, "cyan", seg=6, rings=3)
    # 飘浮水珠
    for (fx, fy, fz) in ((-0.30, -0.24, 1.04), (0.36, -0.10, 0.92), (-0.06, 0.30, 1.16)):
        DK._diamond_xz(b, fx, fz, 0.08, 0.11, fy - 0.04, fy + 0.04, "cyan_soft")
    # 水面莲叶
    for (lx, ly) in ((0.42, 0.22), (-0.36, 0.30), (0.10, -0.52)):
        _diamond_xy(b, lx, ly, 0.20, 0.14, 0.24, 0.27, "cyan_soft")


# ------------------------------------------------------------------ rift_crystal
def _rift_crystal(b):
    b.prism([(math.cos(TAU * i / 8 + 0.2) * 0.34, math.sin(TAU * i / 8 + 0.2) * 0.34) for i in range(8)], 0.0, 0.18, "stone")
    b.prism([(math.cos(TAU * i / 8 + 0.5) * 0.26, math.sin(TAU * i / 8 + 0.5) * 0.26) for i in range(8)], 0.18, 0.26, "stone_hi")
    crystals = [((0.0, 0.0, 0.24), (0.03, 0.0, 1.28), 0.17, 6, "purple_soft"),
                ((-0.16, 0.08, 0.24), (-0.34, 0.12, 0.90), 0.11, 5, "purple"),
                ((0.18, 0.04, 0.24), (0.38, 0.08, 1.04), 0.12, 5, "mirror"),
                ((-0.04, -0.18, 0.24), (-0.08, -0.36, 0.64), 0.08, 4, "purple"),
                ((0.08, 0.20, 0.24), (0.14, 0.34, 0.72), 0.08, 4, "purple_soft")]
    for base, tip, r, sides, mat in crystals:
        b.shard(base, tip, r, sides, mat, waist=0.58, waist_k=0.7, base_cap=True)
    for i in range(4):
        a = TAU * i / 4 + 0.6
        b.shard((math.cos(a) * 0.24, math.sin(a) * 0.24, 0.16), (math.cos(a) * 0.36, math.sin(a) * 0.36, 0.42), 0.065, 4, "purple_soft", base_cap=False)
    b.ring_xy(0, 0, 0.26, 0.30, 0.30, 0.38, 8, "purple_soft", skip_inner=True)
    for (fx, fy, fz) in ((-0.36, -0.10, 0.72), (0.38, 0.10, 0.66)):
        DK._diamond_xz(b, fx, fz, 0.06, 0.085, fy - 0.025, fy + 0.025, "purple")
    _diamond_xy(b, 0.26, -0.24, 0.08, 0.06, 0.26, 0.30, "purple_soft")


# ------------------------------------------------------------------ boss_dais
def _boss_dais(b):
    # 外环 + 外台面 + 内环 + 内台面
    b.ring_xy(0, 0, 0.0, 0.12, 2.26, 2.62, 16, "stone", skip_inner=False)
    b.disk_z(0, 0, 0.12, 2.28, 16, "stone_hi")
    b.ring_xy(0, 0, 0.12, 0.22, 1.56, 1.74, 16, "steel_dk", skip_inner=False)
    b.disk_z(0, 0, 0.22, 1.58, 16, "stone_hi")
    b.disk_z(0, 0, 0.24, 1.30, 16, "mirror")
    # 符文环 + 八枚符文
    b.ring_xy(0, 0, 0.13, 0.16, 1.86, 2.00, 16, "purple_soft", skip_inner=True)
    for i in range(8):
        a = TAU * i / 8 + TAU / 16
        _diamond_xy(b, math.cos(a) * 2.42, math.sin(a) * 2.42, 0.16, 0.10, 0.12, 0.17, "purple" if i % 2 == 0 else "purple_soft")
    # 中央核心环 + 暗芯
    b.ring_xy(0, 0, 0.24, 0.30, 0.52, 0.66, 12, "cyan", skip_inner=True)
    b.disk_z(0, 0, 0.26, 0.30, 8, "dark")
    b.ring_xy(0, 0, 0.27, 0.32, 0.18, 0.26, 8, "cyan_soft", skip_inner=True)
    # 四角黑曜尖柱（对角）
    for i in range(4):
        a = TAU * i / 4 + TAU / 8
        px, py = math.cos(a) * 2.42, math.sin(a) * 2.42
        b.cone(px, py, 0.0, 0.16, 0.22, 0.16, 6, "steel_dk")
        b.shard((px, py, 0.16), (px * 1.04, py * 1.04, 1.06), 0.13, 4, "steel_dk", waist=0.5, waist_k=0.6, base_cap=False)
        b.ellipsoid(px * 1.04, py * 1.04, 1.10, 0.07, 0.07, 0.08, "purple", seg=6, rings=3)
    # 四向裂纹光带
    for i in range(4):
        a = TAU * i / 4
        ca, sa = math.cos(a), math.sin(a)
        nx, ny = -sa, ca
        r0, r1, w0, w1 = 0.72, 2.20, 0.10, 0.03
        DK._poly(b, [
            (ca * r0 + nx * w0, sa * r0 + ny * w0), (ca * r1 + nx * w1, sa * r1 + ny * w1),
            (ca * r1 - nx * w1, sa * r1 - ny * w1), (ca * r0 - nx * w0, sa * r0 - ny * w0),
        ], 0.24, 0.28, "cyan_soft")
    # 正面两级踏阶（-Y）
    b.box(0, -2.70, 0.035, 1.5, 0.30, 0.07, "stone_hi")
    b.box(0, -2.54, 0.09, 1.9, 0.26, 0.10, "stone")
    # 外环上四枚光钉
    for i in range(4):
        a = TAU * i / 4
        _diamond_xy(b, math.cos(a) * 2.46, math.sin(a) * 2.46, 0.10, 0.10, 0.12, 0.18, "cyan")


BUILDERS = {
    "portal_return": _portal_return,
    "portal_next": _portal_next,
    "portal_rift": _portal_rift,
    "chest": _chest,
    "shop_stall": _shop_stall,
    "mirror_spring": _mirror_spring,
    "rift_crystal": _rift_crystal,
    "boss_dais": _boss_dais,
}

BUDGETS = {
    "portal_return": 700,
    "portal_next": 700,
    "portal_rift": 600,
    "chest": 500,
    "shop_stall": 1000,
    "mirror_spring": 700,
    "rift_crystal": 500,
    "boss_dais": 900,
}


def build_shared(name):
    b = K.Builder(name)
    _reg(b)
    BUILDERS[name](b)
    return b
