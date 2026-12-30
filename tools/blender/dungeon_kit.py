# -*- coding: utf-8 -*-
"""dungeon_kit.py — 迷宫主题套件：地板 / 走廊 / 墙模块 / 门框（10 主题）。
坐标：Blender X 右、Y 纵深（-Y 为正面 → glTF +Z）、Z 上；1 单位 = 1 米。
地板 13.0(X) × 9.0(Y/Z)，顶面 z=0；走廊 2.8(X) × 6.0(Y/Z)；墙 1.0 × 0.4 × 1.35(+压顶灯带 1.425)；
门框 2.8 × 1.55，中间留空。
"""
import math
import dgeokit as K
from dungeon_themes import PALETTES

TAU = math.pi * 2.0


# ------------------------------------------------------------------ 公共
def reg(b, p):
    """登记主题通用材质（sRGB 配色来自 _style_for）。"""
    b.mat("floor", p["floor"], rough=0.80)
    b.mat("floor_dk", K.darken(p["floor"], 0.42), rough=0.85)
    b.mat("floor_hi", K.lighten(p["floor"], 0.16), rough=0.72)
    b.mat("pat", p["grid"], rough=0.68)
    b.mat("pat_hi", K.lighten(p["grid"], 0.20), rough=0.55)
    b.mat("glow", p["accent"], rough=0.38, emit=p["accent"], emit_strength=2.4)
    b.mat("glow_soft", p["trim"], rough=0.42, emit=p["trim"], emit_strength=1.15)
    b.mat("wall", p["wall"], rough=0.84)
    b.mat("wall_hi", K.lighten(p["wall"], 0.14), rough=0.76)
    b.mat("wall_lo", K.darken(p["wall"], 0.45), rough=0.88)
    b.mat("cap", K.mix(K.darken(p["wall"], 0.50), p["trim"], 0.08), rough=0.62)
    b.mat("trim", p["trim"], rough=0.32, emit=p["trim"], emit_strength=3.2)
    b.mat("trim_dim", p["trim"], rough=0.42, emit=p["trim"], emit_strength=1.5)
    b.mat("accent", p["accent"], rough=0.48, emit=p["accent"], emit_strength=1.7)
    b.mat("metal", (0.16, 0.19, 0.27), rough=0.45, metal=0.55)
    b.mat("metal_hi", (0.44, 0.50, 0.64), rough=0.34, metal=0.65)
    b.mat("dark", (0.03, 0.035, 0.06), rough=0.90)
    b.mat("crystal", K.lighten(p["grid"], 0.20), rough=0.25, emit=p["accent"], emit_strength=0.95)
    return b


def _area2(pts):
    s = 0.0
    n = len(pts)
    for i in range(n):
        x0, y0 = pts[i][0], pts[i][1]
        x1, y1 = pts[(i + 1) % n][0], pts[(i + 1) % n][1]
        s += x0 * y1 - x1 * y0
    return s


def _poly(b, pts, z0, z1, mat):
    """XY 凸多边形薄板（自动 CCW）。"""
    pts = [(float(x), float(y)) for x, y in pts]
    if _area2(pts) < 0:
        pts.reverse()
    b.prism(pts, z0, z1, mat)


def _xz_poly(b, pts_xz, y0, y1, mat):
    """XZ 凸多边形沿 Y 拉伸（自动修正为从 -Y 看逆时针）。"""
    pts = [(float(x), float(z)) for x, z in pts_xz]
    if _area2(pts) < 0:
        pts.reverse()
    b.extrude_y(pts, y0, y1, mat)


def _rect(b, cx, cy, w, d, z0, z1, mat):
    b.box(cx, cy, (z0 + z1) * 0.5, w, d, z1 - z0, mat)


def _floor_base(b):
    # 下层深色基座 13×9×0.10（z -0.12..-0.02）+ 上层主色板 12.92×8.92×0.02（顶面 z=0）
    b.box(0, 0, -0.07, 13.0, 9.0, 0.10, "floor_dk")
    b.box(0, 0, -0.01, 12.92, 8.92, 0.02, "floor")


def _corridor_base(b):
    b.box(0, 0, -0.07, 2.8, 6.0, 0.10, "floor_dk")
    b.box(0, 0, -0.01, 2.72, 5.92, 0.02, "floor")


def _border(b, inset, w, z0, z1, mat):
    w_ = 13.0 - inset * 2.0
    b.box(0, 4.5 - inset - w * 0.5, (z0 + z1) * 0.5, w_, w, z1 - z0, mat)
    b.box(0, -(4.5 - inset - w * 0.5), (z0 + z1) * 0.5, w_, w, z1 - z0, mat)
    h_ = 9.0 - inset * 2.0 - w * 2.0
    b.box(6.5 - inset - w * 0.5, 0, (z0 + z1) * 0.5, w, h_, z1 - z0, mat)
    b.box(-(6.5 - inset - w * 0.5), 0, (z0 + z1) * 0.5, w, h_, z1 - z0, mat)


def _diamond(b, cx, cy, rx, ry, z0, z1, mat):
    _poly(b, [(cx + rx, cy), (cx, cy + ry), (cx - rx, cy), (cx, cy - ry)], z0, z1, mat)


def _corridor_frame(b):
    # 两侧边轨 + 两端横条（共 48 面，给主题纹样留 ≤128 面）
    for sx in (-1, 1):
        _rect(b, sx * 1.16, 0, 0.12, 5.5, 0.004, 0.016, "pat")
    for sy in (-1, 1):
        _rect(b, 0, sy * 2.74, 2.2, 0.12, 0.004, 0.018, "pat")


# ================================================================== 地板
def _floor_mirror_corridor(b):
    _floor_base(b)
    _border(b, 0.38, 0.14, 0.004, 0.018, "pat")
    # 四角碎镜三角
    for sx in (-1, 1):
        for sy in (-1, 1):
            _poly(b, [(sx * 6.15, sy * 4.2), (sx * 4.85, sy * 4.2), (sx * 6.15, sy * 2.95)], 0.004, 0.024, "glow_soft")
    # 四条对角导引条
    for sx in (-1, 1):
        for sy in (-1, 1):
            p0 = (sx * 1.75, sy * 1.15)
            p1 = (sx * 4.55, sy * 2.95)
            dx, dy = p1[0] - p0[0], p1[1] - p0[1]
            L = math.hypot(dx, dy)
            nx, ny = -dy / L * 0.06, dx / L * 0.06
            _poly(b, [(p0[0] + nx, p0[1] + ny), (p1[0] + nx, p1[1] + ny), (p1[0] - nx, p1[1] - ny), (p0[0] - nx, p0[1] - ny)], 0.004, 0.020, "pat_hi")
    # 中心八角镜核
    oct_pts = [(math.cos(TAU * i / 8 + TAU / 16) * 0.66, math.sin(TAU * i / 8 + TAU / 16) * 0.66) for i in range(8)]
    _poly(b, oct_pts, 0.004, 0.022, "floor_hi")
    _diamond(b, 0, 0, 0.28, 0.28, 0.022, 0.030, "glow")
    # 12 片放射碎镜
    mats = ["pat_hi", "glow_soft", "pat"]
    for i in range(12):
        a = TAU * i / 12 + 0.13
        r0 = 0.78 + 0.1 * math.sin(i * 2.1)
        r1 = 1.45 + 0.95 * abs(math.sin(i * 1.7 + 0.4))
        half = 0.075 + 0.025 * math.cos(i * 1.3)
        _poly(b, [
            (math.cos(a) * r0, math.sin(a) * r0),
            (math.cos(a + half) * r1, math.sin(a + half) * r1),
            (math.cos(a - half) * r1, math.sin(a - half) * r1),
        ], 0.006, 0.020, mats[i % 3])
    # 四向短导引条（南北）
    for sx in (-1, 1):
        _rect(b, sx * 2.5, 3.08, 1.25, 0.09, 0.005, 0.022, "glow_soft")
        _rect(b, sx * 2.5, -3.08, 1.25, 0.09, 0.005, 0.022, "glow_soft")


def _floor_shadow_nest(b):
    _floor_base(b)
    _border(b, 0.38, 0.14, 0.004, 0.018, "pat")
    # 中心暗坑 + 紫光环
    pit = [(math.cos(TAU * i / 8 + 0.2) * 0.98, math.sin(TAU * i / 8 + 0.2) * 0.82) for i in range(8)]
    _poly(b, pit, 0.004, 0.018, "floor_dk")
    b.ring_xy(0, 0, 0.012, 0.028, 0.58, 0.74, 8, "glow_soft", rot=0.2, skip_inner=True)
    _diamond(b, 0, 0, 0.22, 0.22, 0.02, 0.03, "glow")
    # 8 条放射脉管
    for i in range(8):
        a = TAU * i / 8 + 0.15
        r0 = 1.02
        r1 = 2.3 + 0.8 * abs(math.sin(i * 1.9))
        half = 0.10 + 0.04 * (i % 2)
        _poly(b, [
            (math.cos(a) * r0, math.sin(a) * r0 * 0.85),
            (math.cos(a + half) * r1, math.sin(a + half) * r1 * 0.85),
            (math.cos(a - half) * r1, math.sin(a - half) * r1 * 0.85),
        ], 0.005, 0.018, "pat" if i % 2 == 0 else "pat_hi")
        # 末端紫光菱点（隔一条一个）
        if i % 2 == 0:
            tx, ty = math.cos(a) * (r1 + 0.22), math.sin(a) * (r1 + 0.22) * 0.85
            _diamond(b, tx, ty, 0.12, 0.12, 0.02, 0.028, "glow_soft")
    # 四角网膜三角
    for sx in (-1, 1):
        for sy in (-1, 1):
            _poly(b, [(sx * 6.1, sy * 4.12), (sx * 4.95, sy * 4.12), (sx * 6.1, sy * 3.05)], 0.004, 0.020, "wall_hi")
            _poly(b, [(sx * 5.65, sy * 3.72), (sx * 4.95, sy * 3.72), (sx * 5.65, sy * 2.95)], 0.020, 0.028, "glow_soft")
    # 两侧爪痕
    for sx in (-1, 1):
        for k in (-1, 0, 1):
            x = sx * 2.7 + k * 0.24
            _poly(b, [(x - 0.035, 2.35), (x + 0.035, 2.35), (x + 0.035 + sx * 0.22, 3.35), (x - 0.035 + sx * 0.22, 3.35)], 0.005, 0.016, "pat_hi")


def _floor_glass_garden(b):
    _floor_base(b)
    _border(b, 0.38, 0.14, 0.004, 0.018, "pat")
    # 四角花坛方块 + 花苞
    for sx in (-1, 1):
        for sy in (-1, 1):
            _rect(b, sx * 5.55, sy * 3.55, 1.05, 1.05, 0.004, 0.020, "floor_hi")
            _diamond(b, sx * 5.55, sy * 3.55, 0.24, 0.24, 0.020, 0.03, "glow")
    # 细格线（2 纵）
    for gx in (-3.2, 3.2):
        _rect(b, gx, 0, 0.07, 6.0, 0.004, 0.014, "pat")
    # 四角大玻璃叶（斜向）
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx, cy = sx * 3.35, sy * 2.15
            ang = math.atan2(sy, sx) + (0.5 if sx * sy > 0 else -0.5)
            L = 1.15
            ux, uy = math.cos(ang), math.sin(ang)
            vx, vy = -uy, ux
            _poly(b, [
                (cx + ux * L, cy + uy * L),
                (cx + vx * 0.30, cy + vy * 0.30),
                (cx - ux * 0.35, cy - uy * 0.35),
                (cx - vx * 0.30, cy - vy * 0.30),
            ], 0.005, 0.022, "pat_hi")
    # 中心六瓣花
    _poly(b, [(math.cos(TAU * i / 8 + 0.2) * 0.36, math.sin(TAU * i / 8 + 0.2) * 0.36) for i in range(8)], 0.016, 0.028, "floor_hi")
    _diamond(b, 0, 0, 0.17, 0.17, 0.028, 0.030, "glow")
    mats = ["pat_hi", "glow_soft"]
    for i in range(6):
        a = TAU * i / 6 + 0.2
        ca, sa = math.cos(a), math.sin(a)
        r0, r1 = 0.42, 1.95
        w0, w1 = 0.10, 0.34
        _poly(b, [
            (ca * r0 - sa * w0, sa * r0 + ca * w0),
            (ca * r1 - sa * w1, sa * r1 + ca * w1),
            (ca * r1 + sa * w1, sa * r1 - ca * w1),
            (ca * r0 + sa * w0, sa * r0 - ca * w0),
        ], 0.006, 0.022, mats[i % 2])
        # 叶尖发光苞（隔一个）
        if i % 2 == 0:
            _diamond(b, ca * (r1 + 0.14), sa * (r1 + 0.14), 0.12, 0.12, 0.022, 0.03, "glow")


def _floor_echo_abyss(b):
    _floor_base(b)
    _border(b, 0.38, 0.14, 0.004, 0.018, "pat")
    # 中心声盘
    b.disk_z(0, 0, 0.022, 0.62, 16, "pat_hi")
    _diamond(b, 0, 0, 0.20, 0.20, 0.022, 0.030, "glow")
    # 三圈同心涟漪
    for r0, r1, mat in [(0.98, 1.12, "pat"), (1.62, 1.74, "pat_hi"), (2.34, 2.44, "glow_soft")]:
        b.ring_xy(0, 0, 0.004, 0.020, r0, r1, 12, mat, skip_inner=True, skip_outer=False)
    # 四角波浪折线（各 2 段）
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx, cy = sx * 4.55, sy * 2.85
            for k, (ox, oy) in enumerate(((-0.55, 0.0), (0.55, 0.0))):
                x0, y0 = cx + ox * sx - 0.32 * sx, cy - oy * sy + (0.20 if k == 0 else 0.0) * sy
                x1, y1 = cx + ox * sx + 0.32 * sx, cy - oy * sy - (0.20 if k == 0 else 0.0) * sy
                dx, dy = x1 - x0, y1 - y0
                L = math.hypot(dx, dy)
                nx, ny = -dy / L * 0.055, dx / L * 0.055
                _poly(b, [(x0 + nx, y0 + ny), (x1 + nx, y1 + ny), (x1 - nx, y1 - ny), (x0 - nx, y0 - ny)], 0.005, 0.018, "pat_hi" if k == 0 else "glow_soft")
    # 四向声点
    for sx in (-1, 1):
        for sy in (-1, 1):
            _diamond(b, sx * 5.9, sy * 3.95, 0.13, 0.13, 0.018, 0.028, "glow")


def _floor_reflection_hall(b):
    _floor_base(b)
    _border(b, 0.38, 0.14, 0.004, 0.018, "pat")
    # 3×3 菱形拼花（外菱 9 片 + 中央 5 片内菱）
    for ix in (-1, 0, 1):
        for iy in (-1, 0, 1):
            cx, cy = ix * 3.55, iy * 2.35
            _diamond(b, cx, cy, 1.45, 0.95, 0.004, 0.018, "floor_hi" if (ix + iy) % 2 == 0 else "pat")
            if ix == 0 or iy == 0:
                _diamond(b, cx, cy, 0.70, 0.46, 0.018, 0.024, "pat_hi" if (ix + iy) % 2 == 0 else "floor_hi")
    # 对角金线
    for sx in (-1, 1):
        p0 = (sx * 0.85, 0.0)
        p1 = (sx * 5.15, 3.35)
        dx, dy = p1[0] - p0[0], p1[1] - p0[1]
        L = math.hypot(dx, dy)
        nx, ny = -dy / L * 0.06, dx / L * 0.06
        for sy in (-1, 1):
            _poly(b, [
                (p0[0] + nx, sy * (p0[1] + ny)), (p1[0] + nx, sy * (p1[1] + ny)),
                (p1[0] - nx, sy * (p1[1] - ny)), (p0[0] - nx, sy * (p0[1] - ny)),
            ], 0.006, 0.020, "trim_dim")
    # 中央金框（方形环）+ 金菱
    b.ring_xy(0, 0, 0.010, 0.026, 0.78, 0.92, 4, "glow_soft", rot=math.pi / 4, skip_inner=True)
    _diamond(b, 0, 0, 0.42, 0.42, 0.012, 0.028, "floor_hi")
    _diamond(b, 0, 0, 0.22, 0.22, 0.026, 0.03, "glow")
    # 四角金徽
    for sx in (-1, 1):
        for sy in (-1, 1):
            _diamond(b, sx * 5.45, sy * 3.55, 0.38, 0.32, 0.006, 0.022, "trim_dim")


def _floor_deep_mirror(b):
    _floor_base(b)
    _border(b, 0.38, 0.14, 0.004, 0.018, "pat")
    # 两圈方形迷宫线
    for hw, hh, w in ((4.35, 2.85, 0.10), (2.95, 1.85, 0.10)):
        _rect(b, 0, hh, hw * 2 + w, w, 0.004, 0.020, "pat")
        _rect(b, 0, -hh, hw * 2 + w, w, 0.004, 0.020, "pat")
        _rect(b, hw, 0, w, hh * 2 - w, 0.004, 0.020, "pat")
        _rect(b, -hw, 0, w, hh * 2 - w, 0.004, 0.020, "pat")
    # 四角深度线 + 水点
    for sx in (-1, 1):
        for sy in (-1, 1):
            p0 = (sx * 4.9, sy * 1.9)
            p1 = (sx * 5.85, sy * 3.55)
            dx, dy = p1[0] - p0[0], p1[1] - p0[1]
            L = math.hypot(dx, dy)
            nx, ny = -dy / L * 0.06, dx / L * 0.06
            _poly(b, [(p0[0] + nx, p0[1] + ny), (p1[0] + nx, p1[1] + ny), (p1[0] - nx, p1[1] - ny), (p0[0] - nx, p0[1] - ny)], 0.005, 0.018, "pat_hi")
    # 中央深井：发光井沿 + 暗井水 + 井心
    b.ring_xy(0, 0, 0.006, 0.026, 0.62, 0.88, 12, "pat_hi", skip_inner=False)
    b.ring_xy(0, 0, 0.010, 0.030, 0.74, 0.80, 8, "glow_soft", skip_inner=True)
    b.disk_z(0, 0, 0.018, 0.60, 12, "dark")
    _diamond(b, 0, 0, 0.22, 0.22, 0.022, 0.030, "glow")
    # 两向水点
    for sx in (-1, 1):
        _rect(b, sx * 3.65, 0, 0.42, 0.06, 0.005, 0.018, "glow_soft")


def _floor_cracked_vault(b):
    _floor_base(b)
    _border(b, 0.38, 0.14, 0.004, 0.018, "pat")
    # 四块大石板（留缝）
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx, cy = sx * 2.85, sy * 2.02
            _rect(b, cx, cy, 5.25, 3.55, 0.004, 0.020, "floor_hi")
    # 8 条金色裂纹（斜向折线，4 条带金点）
    cracks = [
        ((-5.9, -3.6), (-4.5, -2.4)), ((-4.5, -2.4), (-3.7, -2.75)),
        ((5.9, -3.6), (4.4, -2.3)), ((4.4, -2.3), (3.6, -2.7)),
        ((-5.9, 3.6), (-4.4, 2.35)), ((-4.4, 2.35), (-3.55, 2.7)),
        ((5.9, 3.6), (4.5, 2.15)), ((4.5, 2.15), (3.5, 2.55)),
    ]
    for i, (p0, p1) in enumerate(cracks):
        dx, dy = p1[0] - p0[0], p1[1] - p0[1]
        L = math.hypot(dx, dy)
        nx, ny = -dy / L * 0.075, dx / L * 0.075
        _poly(b, [(p0[0] + nx, p0[1] + ny), (p1[0] + nx, p1[1] + ny), (p1[0] - nx, p1[1] - ny), (p0[0] - nx, p0[1] - ny)], 0.008, 0.024, "trim_dim" if i % 2 == 0 else "glow_soft")
        if i % 2 == 0:
            _diamond(b, p1[0], p1[1], 0.11, 0.11, 0.022, 0.030, "glow")
    # 中央八角库徽 + 金环 + 钥匙孔
    oct_pts = [(math.cos(TAU * i / 8 + 0.1) * 1.02, math.sin(TAU * i / 8 + 0.1) * 1.02) for i in range(8)]
    _poly(b, oct_pts, 0.008, 0.024, "pat_hi")
    b.ring_xy(0, 0, 0.012, 0.028, 1.06, 1.18, 8, "glow_soft", skip_inner=True)
    _poly(b, [(0, 0.40), (0.15, 0.08), (0.0, -0.18), (-0.15, 0.08)], 0.020, 0.030, "glow")
    # 两枚散落金币点
    for (cx, cy) in [(-1.9, 1.1), (2.0, -1.2)]:
        _diamond(b, cx, cy, 0.14, 0.12, 0.020, 0.028, "glow_soft")


def _floor_frozen_glass(b):
    _floor_base(b)
    _border(b, 0.38, 0.14, 0.004, 0.018, "pat")
    # 六臂大雪花
    for i in range(6):
        a = TAU * i / 6 + math.pi / 6
        ca, sa = math.cos(a), math.sin(a)
        r0, r1, w0, w1 = 0.62, 3.10, 0.10, 0.045
        _poly(b, [
            (ca * r0 - sa * w0, sa * r0 + ca * w0),
            (ca * r1 - sa * w1, sa * r1 + ca * w1),
            (ca * r1 + sa * w1, sa * r1 - ca * w1),
            (ca * r0 + sa * w0, sa * r0 - ca * w0),
        ], 0.006, 0.022, "pat_hi")
        # 每臂一对短枝（V 形）
        for sgn in (1, -1):
            rb = 1.65
            bx, by = ca * rb, sa * rb
            ab = a + sgn * 0.62
            ex, ey = bx + math.cos(ab) * 0.52, by + math.sin(ab) * 0.52
            dx, dy = ex - bx, ey - by
            L = math.hypot(dx, dy)
            nx, ny = -dy / L * 0.065, dx / L * 0.065
            _poly(b, [(bx + nx, by + ny), (ex + nx, ey + ny), (ex - nx, ey - ny), (bx - nx, by - ny)], 0.020, 0.028, "glow_soft")
        # 臂端冰珠
        _diamond(b, ca * (r1 + 0.16), sa * (r1 + 0.16), 0.13, 0.13, 0.018, 0.028, "glow")
    # 中心六边霜核
    hex_pts = [(math.cos(TAU * i / 6 + math.pi / 6) * 0.62, math.sin(TAU * i / 6 + math.pi / 6) * 0.62) for i in range(6)]
    _poly(b, hex_pts, 0.008, 0.024, "floor_hi")
    _diamond(b, 0, 0, 0.26, 0.26, 0.024, 0.030, "glow")


def _floor_void_throne(b):
    _floor_base(b)
    _border(b, 0.38, 0.14, 0.004, 0.018, "pat")
    # 双层八角台
    oct1 = [(math.cos(TAU * i / 8 + TAU / 16) * 2.45, math.sin(TAU * i / 8 + TAU / 16) * 2.05) for i in range(8)]
    _poly(b, oct1, 0.004, 0.020, "floor_hi")
    b.ring_xy(0, 0, 0.016, 0.030, 1.62, 1.78, 12, "glow", skip_inner=True)
    oct2 = [(math.cos(TAU * i / 8 + TAU / 16) * 1.55, math.sin(TAU * i / 8 + TAU / 16) * 1.30) for i in range(8)]
    _poly(b, oct2, 0.020, 0.030, "pat")
    _diamond(b, 0, 0, 0.42, 0.34, 0.024, 0.030, "glow_soft")
    # 四角血纹射线
    for sx in (-1, 1):
        for sy in (-1, 1):
            p0 = (sx * 2.45, sy * 1.45)
            p1 = (sx * 5.45, sy * 3.35)
            dx, dy = p1[0] - p0[0], p1[1] - p0[1]
            L = math.hypot(dx, dy)
            nx, ny = -dy / L * 0.11, dx / L * 0.11
            _poly(b, [(p0[0] + nx, p0[1] + ny), (p1[0] + nx, p1[1] + ny), (p1[0] - nx, p1[1] - ny), (p0[0] - nx, p0[1] - ny)], 0.006, 0.018, "pat_hi")
            nx2, ny2 = -dy / L * 0.035, dx / L * 0.035
            _poly(b, [(p0[0] + nx2, p0[1] + ny2), (p1[0] + nx2, p1[1] + ny2), (p1[0] - nx2, p1[1] - ny2), (p0[0] - nx2, p0[1] - ny2)], 0.018, 0.026, "glow_soft")
            # 黑曜尖齿
            _poly(b, [(sx * 6.15, sy * 4.2), (sx * 5.25, sy * 4.2), (sx * 6.15, sy * 3.15)], 0.006, 0.026, "dark")
            _diamond(b, sx * 5.75, sy * 3.75, 0.13, 0.13, 0.026, 0.030, "glow")


def _floor_final_glass(b):
    _floor_base(b)
    _border(b, 0.38, 0.14, 0.004, 0.018, "pat")
    # 大礼仪环（双环）
    b.ring_xy(0, 0, 0.006, 0.022, 1.78, 2.10, 12, "glow_soft", skip_inner=True)
    b.ring_xy(0, 0, 0.010, 0.028, 1.14, 1.24, 12, "trim_dim", skip_inner=True)
    b.disk_z(0, 0, 0.020, 0.52, 12, "floor_hi")
    _diamond(b, 0, 0, 0.30, 0.30, 0.024, 0.030, "glow")
    # 8 道放射光芒（三角）
    for i in range(8):
        a = TAU * i / 8
        ca, sa = math.cos(a), math.sin(a)
        r0, r1 = 2.22, 3.62
        w0 = 0.30
        nx, ny = -sa, ca
        _poly(b, [
            (ca * r0 + nx * w0, sa * r0 + ny * w0),
            (ca * r1, sa * r1),
            (ca * r0 - nx * w0, sa * r0 - ny * w0),
        ], 0.006, 0.022, "pat_hi" if i % 2 == 0 else "glow_soft")
    # 四向金线
    for sx in (-1, 1):
        _rect(b, sx * 3.65, 0, 1.4, 0.12, 0.006, 0.020, "trim_dim")
    for sy in (-1, 1):
        _rect(b, 0, sy * 3.0, 0.12, 0.9, 0.006, 0.020, "trim_dim")
    # 四角光徽
    for sx in (-1, 1):
        for sy in (-1, 1):
            _diamond(b, sx * 5.45, sy * 3.55, 0.40, 0.32, 0.006, 0.022, "trim_dim")
    # 环上四枚光点
    for i in range(4):
        a = TAU * i / 4 + TAU / 8
        _diamond(b, math.cos(a) * 1.94, math.sin(a) * 1.94, 0.14, 0.14, 0.022, 0.030, "glow")


# ================================================================== 走廊
def _corridor_mirror_corridor(b):
    _corridor_base(b)
    _corridor_frame(b)
    _rect(b, 0, 0, 0.10, 4.6, 0.005, 0.020, "glow_soft")
    for i, cy in enumerate((-1.5, 0.0, 1.5)):
        _poly(b, [(0, cy + 0.42), (0.26, cy), (0, cy - 0.42), (-0.26, cy)], 0.006, 0.022, "pat_hi" if i != 1 else "glow")
    for sx in (-1, 1):
        for sy in (-1, 1):
            _poly(b, [(sx * 1.05, sy * 2.55), (sx * 0.55, sy * 2.55), (sx * 1.05, sy * 2.05)], 0.006, 0.020, "pat_hi")


def _corridor_shadow_nest(b):
    _corridor_base(b)
    _corridor_frame(b)
    # 中央藤蔓折线（4 段）
    pts = [(0.0, -2.3), (0.22, -1.15), (-0.18, 0.0), (0.20, 1.15), (0.0, 2.3)]
    for i in range(len(pts) - 1):
        p0, p1 = pts[i], pts[i + 1]
        dx, dy = p1[0] - p0[0], p1[1] - p0[1]
        L = math.hypot(dx, dy)
        nx, ny = -dy / L * 0.07, dx / L * 0.07
        _poly(b, [(p0[0] + nx, p0[1] + ny), (p1[0] + nx, p1[1] + ny), (p1[0] - nx, p1[1] - ny), (p0[0] - nx, p0[1] - ny)], 0.005, 0.020, "pat_hi")
    for cy in (-1.8, -0.62, 0.62, 1.8):
        _diamond(b, 0.0, cy, 0.12, 0.15, 0.020, 0.028, "glow_soft" if abs(cy) > 0.8 else "glow")
    for sx in (-1, 1):
        for sy in (-1, 1):
            _poly(b, [(sx * 1.05, sy * 2.55), (sx * 0.55, sy * 2.55), (sx * 1.05, sy * 2.05)], 0.006, 0.020, "wall_hi")


def _corridor_glass_garden(b):
    _corridor_base(b)
    _corridor_frame(b)
    for i, cy in enumerate((-1.75, 0.0, 1.75)):
        _poly(b, [(0, cy + 0.42), (0.34, cy), (0, cy - 0.42), (-0.34, cy)], 0.005, 0.020, "pat_hi")
        _diamond(b, 0, cy, 0.14, 0.16, 0.020, 0.028, "glow")
    for i, cy in enumerate((-0.88, 0.88)):
        _poly(b, [(0, cy + 0.26), (0.22, cy + 0.05), (0.12, cy - 0.24), (-0.12, cy - 0.24), (-0.22, cy + 0.05)], 0.006, 0.022, "glow_soft")
    for sx in (-1, 1):
        _rect(b, sx * 1.0, 0, 0.22, 4.4, 0.006, 0.018, "pat")


def _corridor_echo_abyss(b):
    _corridor_base(b)
    _corridor_frame(b)
    _rect(b, 0, 0, 0.08, 5.0, 0.005, 0.020, "pat_hi")
    for i, cy in enumerate((-1.55, 0.0, 1.55)):
        for k, dx in enumerate((-0.35, 0.0, 0.35)):
            _rect(b, dx, cy, 0.14, 0.62 - abs(dx) * 0.4, 0.006, 0.022, "glow" if k == 1 else "glow_soft")


def _corridor_reflection_hall(b):
    _corridor_base(b)
    _corridor_frame(b)
    _rect(b, 0, 0, 0.56, 4.9, 0.005, 0.018, "trim_dim")
    for cy in (-1.8, -0.6, 0.6, 1.8):
        _diamond(b, 0, cy, 0.20, 0.26, 0.018, 0.028, "pat_hi" if abs(cy) > 1.0 else "glow")
    for sy in (-1, 1):
        _rect(b, 0, sy * 2.45, 0.56, 0.12, 0.018, 0.026, "glow_soft")


def _corridor_deep_mirror(b):
    _corridor_base(b)
    _corridor_frame(b)
    _rect(b, 0, 0, 0.86, 5.1, 0.004, 0.016, "pat")
    _rect(b, 0, 0, 0.14, 4.7, 0.016, 0.024, "glow_soft")
    for cy in (-1.7, 0.0, 1.7):
        _diamond(b, 0, cy, 0.24, 0.34, 0.005, 0.020, "pat_hi")
    for sx in (-1, 1):
        for sy in (-1, 1):
            _rect(b, sx * 0.95, sy * 2.3, 0.26, 0.26, 0.005, 0.018, "pat_hi")


def _corridor_cracked_vault(b):
    _corridor_base(b)
    _corridor_frame(b)
    pts = [(-0.18, -2.4), (0.16, -1.2), (-0.14, 0.0), (0.18, 1.2), (-0.10, 2.4)]
    for i in range(len(pts) - 1):
        p0, p1 = pts[i], pts[i + 1]
        dx, dy = p1[0] - p0[0], p1[1] - p0[1]
        L = math.hypot(dx, dy)
        nx, ny = -dy / L * 0.06, dx / L * 0.06
        _poly(b, [(p0[0] + nx, p0[1] + ny), (p1[0] + nx, p1[1] + ny), (p1[0] - nx, p1[1] - ny), (p0[0] - nx, p0[1] - ny)], 0.005, 0.020, "trim_dim")
    for cy in (-1.8, -0.6, 0.6, 1.8):
        _diamond(b, 0.0, cy, 0.12, 0.12, 0.020, 0.028, "glow")
    for sx in (-1, 1):
        _rect(b, sx * 0.92, 0, 0.10, 4.6, 0.005, 0.016, "pat")


def _corridor_frozen_glass(b):
    _corridor_base(b)
    _corridor_frame(b)
    _rect(b, 0, 0, 0.62, 5.2, 0.005, 0.018, "pat")
    for cy in (-1.7, 0.0, 1.7):
        _poly(b, [(0.0, cy + 0.36), (0.26, cy), (0.0, cy - 0.36), (-0.26, cy)], 0.018, 0.026, "glow_soft")
        _diamond(b, 0, cy, 0.10, 0.12, 0.026, 0.030, "glow")
    for sx in (-1, 1):
        for sy in (-1, 1):
            _poly(b, [(sx * 0.92, sy * 2.5), (sx * 0.56, sy * 2.5), (sx * 0.92, sy * 2.1)], 0.006, 0.022, "pat_hi")


def _corridor_void_throne(b):
    _corridor_base(b)
    _corridor_frame(b)
    _rect(b, 0, 0, 0.86, 5.0, 0.005, 0.018, "pat")
    for sx in (-1, 1):
        _rect(b, sx * 0.50, 0, 0.10, 5.0, 0.005, 0.022, "dark")
        _rect(b, sx * 0.50, 0, 0.04, 4.8, 0.022, 0.028, "glow_soft")
    for cy in (-1.5, 0.0, 1.5):
        _diamond(b, 0, cy, 0.20, 0.28, 0.018, 0.028, "glow")
    for sx in (-1, 1):
        for sy in (-1, 1):
            _poly(b, [(sx * 0.95, sy * 2.5), (sx * 0.55, sy * 2.5), (sx * 0.95, sy * 2.1)], 0.006, 0.022, "dark")


def _corridor_final_glass(b):
    _corridor_base(b)
    _corridor_frame(b)
    _rect(b, 0, 0, 0.50, 5.0, 0.005, 0.018, "glow_soft")
    for cy in (-1.75, 0.0, 1.75):
        _diamond(b, 0, cy, 0.26, 0.38, 0.018, 0.028, "pat_hi")
        _diamond(b, 0, cy, 0.13, 0.19, 0.028, 0.030, "glow")
    for sx in (-1, 1):
        for sy in (-1, 1):
            _poly(b, [(sx * 1.0, sy * 2.5), (sx * 0.56, sy * 2.5), (sx * 1.0, sy * 2.06)], 0.006, 0.022, "trim_dim")


# ================================================================== 墙
def _wall_extras(b, tid):
    if tid == "mirror_corridor":
        for sy in (-1, 1):
            for rx in (-0.22, 0.22):
                if sy < 0:
                    _xz_poly(b, [(rx, 0.76), (rx + 0.11, 0.56), (rx, 0.36), (rx - 0.11, 0.56)], -0.222, -0.208, "glow_soft")
                else:
                    _xz_poly(b, [(rx, 0.76), (rx + 0.11, 0.56), (rx, 0.36), (rx - 0.11, 0.56)], 0.208, 0.222, "glow_soft")
    elif tid == "shadow_nest":
        for sy in (-1, 1):
            y = sy * 0.196
            b.beam((-0.44, y, 0.36), (-0.14, y, 1.04), 0.04, 0.022, "wall_hi")
            b.beam((0.44, y, 0.36), (0.14, y, 1.04), 0.04, 0.022, "pat_hi")
    elif tid == "glass_garden":
        for sy in (-1, 1):
            for rx in (-0.24, 0.24):
                if sy < 0:
                    _xz_poly(b, [(rx, 0.86), (rx + 0.10, 0.60), (rx, 0.34), (rx - 0.10, 0.60)], -0.222, -0.208, "glow_soft")
                else:
                    _xz_poly(b, [(rx, 0.86), (rx + 0.10, 0.60), (rx, 0.34), (rx - 0.10, 0.60)], 0.208, 0.222, "glow_soft")
    elif tid == "echo_abyss":
        for sy in (-1, 1):
            for rz in (0.44, 0.70):
                b.box(0, sy * 0.212, rz, 0.68, 0.014, 0.05, "pat_hi")
    elif tid == "reflection_hall":
        for sy in (-1, 1):
            b.box(0, sy * 0.212, 0.56, 0.72, 0.014, 0.05, "trim_dim")
            if sy < 0:
                _xz_poly(b, [(0, 0.86), (0.12, 0.70), (0, 0.54), (-0.12, 0.70)], -0.224, -0.208, "glow_soft")
            else:
                _xz_poly(b, [(0, 0.86), (0.12, 0.70), (0, 0.54), (-0.12, 0.70)], 0.208, 0.224, "glow_soft")
    elif tid == "deep_mirror":
        for sy in (-1, 1):
            if sy < 0:
                b.box(0, -0.208, 0.62, 0.56, 0.018, 0.46, "pat")
                _xz_poly(b, [(0, 0.79), (0.08, 0.68), (0, 0.57), (-0.08, 0.68)], -0.225, -0.216, "glow_soft")
            else:
                b.box(0, 0.208, 0.62, 0.56, 0.018, 0.46, "pat")
                _xz_poly(b, [(0, 0.79), (0.08, 0.68), (0, 0.57), (-0.08, 0.68)], 0.216, 0.225, "glow_soft")
    elif tid == "cracked_vault":
        for sy in (-1, 1):
            for rx, rz, w in ((-0.26, 0.66, 0.10), (0.18, 0.52, 0.08), (0.05, 0.82, 0.07)):
                if sy < 0:
                    _xz_poly(b, [(rx, rz + 0.15), (rx + w, rz), (rx, rz - 0.15)], -0.224, -0.208, "trim_dim")
                else:
                    _xz_poly(b, [(rx, rz + 0.15), (rx + w, rz), (rx, rz - 0.15)], 0.208, 0.224, "trim_dim")
            if sy < 0:
                _diamond_xz(b, 0.30, 0.82, 0.07, 0.09, -0.224, 0.208)
    elif tid == "frozen_glass":
        for sy in (-1, 1):
            for rx in (-0.24, 0.22):
                if sy < 0:
                    _xz_poly(b, [(rx - 0.07, 1.04), (rx + 0.07, 1.04), (rx, 0.70)], -0.224, -0.208, "crystal")
                else:
                    _xz_poly(b, [(rx - 0.07, 1.04), (rx + 0.07, 1.04), (rx, 0.70)], 0.208, 0.224, "crystal")
    elif tid == "void_throne":
        for sy in (-1, 1):
            y0, y1 = (-0.222, -0.208) if sy < 0 else (0.208, 0.222)
            for rx in (-0.28, 0.0, 0.28):
                _xz_poly(b, [(rx - 0.055, 1.12), (rx + 0.055, 1.12), (rx, 0.94)], y0, y1, "wall_lo")
            _xz_poly(b, [(0, 0.86), (0.10, 0.70), (0, 0.54), (-0.10, 0.70)], y0, y1, "glow_soft")
    elif tid == "final_glass":
        for sy in (-1, 1):
            if sy < 0:
                _xz_poly(b, [(0, 0.88), (0.12, 0.68), (0, 0.42), (-0.12, 0.68)], -0.224, -0.208, "glow_soft")
                _xz_poly(b, [(-0.36, 0.52), (-0.20, 0.52), (-0.30, 0.78)], -0.222, -0.208, "trim_dim")
                _xz_poly(b, [(0.36, 0.52), (0.20, 0.52), (0.30, 0.78)], -0.222, -0.208, "trim_dim")
            else:
                _xz_poly(b, [(0, 0.88), (0.12, 0.68), (0, 0.42), (-0.12, 0.68)], 0.208, 0.224, "glow_soft")
        b.box(0, -0.14, 1.405, 0.30, 0.06, 0.03, "trim_dim")


def _diamond_xz(b, cx, cz, rx, rz, y0, y1, mat="glow_soft"):
    _xz_poly(b, [(cx, cz + rz), (cx + rx, cz), (cx, cz - rz), (cx - rx, cz)], min(y0, y1), max(y0, y1), mat)


def build_wall(tid):
    p = PALETTES[tid]
    b = K.Builder("wall_" + tid)
    reg(b, p)
    b.box(0, 0, 0.675, 1.0, 0.40, 1.35, "wall")
    b.box(0, 0, 0.09, 1.0, 0.42, 0.18, "wall_lo")
    b.box(0, 0, 0.90, 1.0, 0.424, 0.05, "wall_hi")
    b.box(0, 0, 1.375, 1.0, 0.44, 0.05, "cap")
    b.box(0, 0, 1.4125, 1.0, 0.07, 0.025, "trim")
    b.box(0, -0.205, 1.19, 1.0, 0.018, 0.06, "trim")
    b.box(0, 0.205, 1.19, 1.0, 0.018, 0.06, "trim")
    # 正/背面各一根竖向肋柱（共 24 面；通用件合计 108 面）
    for sy in (-1, 1):
        b.box(0.0, sy * 0.207, 0.66, 0.09, 0.022, 1.02, "wall_hi")
    _wall_extras(b, tid)
    return b


# ================================================================== 门框
def _door_base(b):
    # 立柱（左右）0..1.46 + 发光内条 + 柱脚 + 柱帽 + 门楣 1.30..1.50 + 上下灯条：共 132 三角面
    # 门洞净空：宽 2.32m（x ±1.16）、高 1.30m（到门楣下沿 1.30）；中空不挡路
    for sx in (-1, 1):
        b.box(sx * 1.28, 0, 0.73, 0.24, 0.40, 1.46, "wall")
        b.box(sx * 1.17, 0, 0.69, 0.024, 0.10, 1.26, "trim")
        b.box(sx * 1.28, 0, 0.07, 0.24, 0.46, 0.14, "cap")
        b.box(sx * 1.28, 0, 1.43, 0.24, 0.46, 0.06, "wall_hi")
    b.box(0, 0, 1.40, 2.80, 0.44, 0.20, "wall")
    b.box(0, 0, 1.295, 2.34, 0.12, 0.03, "trim")
    b.box(0, 0, 1.525, 2.44, 0.12, 0.03, "trim_dim")


def _door_extras(b, tid):
    if tid == "mirror_corridor":
        b.ring_xz(0, 1.40, -0.235, -0.215, 0.085, 0.15, 6, "trim", a0=0.0, a1=math.pi)
        _diamond_xz(b, 0, 1.40, 0.07, 0.095, -0.248, -0.235, "glow")
        for sx in (-1, 1):
            _xz_poly(b, [(sx * 0.30, 1.50), (sx * 0.54, 1.50), (sx * 0.42, 1.60)], -0.05, 0.05, "glow_soft")
            _diamond_xz(b, sx * 0.78, 1.40, 0.06, 0.09, -0.248, -0.232, "glow_soft")
    elif tid == "shadow_nest":
        for sx in (-1, 1):
            b.shard((sx * 0.48, 0, 1.50), (sx * 0.26, 0, 1.60), 0.075, 4, "wall_hi", base_cap=True)
        _diamond_xz(b, 0, 1.40, 0.12, 0.10, -0.245, -0.21, "glow")
        for sx in (-1, 1):
            b.beam((sx * 0.12, -0.232, 1.455), (sx * 0.42, -0.232, 1.345), 0.045, 0.02, "pat_hi")
            b.beam((sx * 0.12, -0.232, 1.345), (sx * 0.40, -0.232, 1.455), 0.035, 0.02, "wall_hi")
    elif tid == "glass_garden":
        hexp = [(math.cos(TAU * i / 6 + 0.3) * 0.11, 1.40 + math.sin(TAU * i / 6 + 0.3) * 0.11) for i in range(6)]
        _xz_poly(b, hexp, -0.235, -0.21, "floor_hi")
        hexg = [(math.cos(TAU * i / 6 + 0.3) * 0.06, 1.40 + math.sin(TAU * i / 6 + 0.3) * 0.06) for i in range(6)]
        _xz_poly(b, hexg, -0.245, -0.235, "glow")
        for i in range(4):
            a = math.pi * (0.25 + 0.5 * i)
            cx, cz = math.cos(a) * 0.26, 1.40 + math.sin(a) * 0.17
            _diamond_xz(b, cx, cz, 0.05, 0.07, -0.238, -0.222, "glow_soft")
        for sx in (-1, 1):
            _diamond_xz(b, sx * 0.72, 1.40, 0.075, 0.10, -0.238, -0.222, "pat_hi")
    elif tid == "echo_abyss":
        b.box(0, 0, 1.50, 0.24, 0.26, 0.05, "wall_hi")
        b.cone(0, 0, 1.50, 1.60, 0.15, 0.06, 6, "trim_dim", rot=0.2)
        b.cone(0, 0, 1.46, 1.50, 0.03, 0.05, 6, "glow")
        for sx in (-1, 1):
            b.ring_xz(sx * 0.44, 1.40, -0.232, -0.218, 0.10, 0.15, 4, "trim", a0=(0.2 if sx > 0 else math.pi - 1.15), a1=(1.15 if sx > 0 else math.pi - 0.2))
            _diamond_xz(b, sx * 0.82, 1.40, 0.055, 0.075, -0.235, -0.222, "glow_soft")
    elif tid == "reflection_hall":
        for sx in (-1, 1):
            b.beam((sx * 0.68, 0, 1.48), (0.0, 0, 1.545), 0.09, 0.11, "trim_dim")
            _diamond_xz(b, sx * 0.62, 1.40, 0.07, 0.09, -0.238, -0.222, "glow_soft")
        _diamond_xz(b, 0, 1.40, 0.10, 0.105, -0.245, -0.21, "glow")
        b.box(0, 0, 1.545, 0.5, 0.28, 0.05, "wall_hi")
    elif tid == "deep_mirror":
        frames = ((0.78, 0.20, 1.40), (0.48, 0.14, 1.40), (0.22, 0.09, 1.40))
        for (w, h, zc) in frames:
            for sx in (-1, 1):
                b.box(sx * (w * 0.5 - 0.03), -0.228, zc, 0.06, 0.02, h, "trim_dim")
            b.box(0, -0.228, zc + h * 0.5 - 0.03, w, 0.02, 0.06, "trim_dim")
            b.box(0, -0.228, zc - h * 0.5 + 0.03, w, 0.02, 0.06, "trim_dim")
        _diamond_xz(b, 0, 1.40, 0.06, 0.085, -0.25, -0.235, "glow")
    elif tid == "cracked_vault":
        b.box(0, 0, 1.52, 0.38, 0.34, 0.10, "wall_hi", rot=(0.0, 0.14, 0.0))
        _diamond_xz(b, 0, 1.40, 0.10, 0.10, -0.245, -0.21, "glow")
        for sx in (-1, 1):
            _xz_poly(b, [(sx * 0.36, 1.48), (sx * 0.66, 1.34), (sx * 0.54, 1.46)], -0.235, -0.218, "trim_dim")
            _xz_poly(b, [(sx * 0.72, 1.50), (sx * 0.98, 1.50), (sx * 0.86, 1.32)], -0.05, 0.05, "wall")
    elif tid == "frozen_glass":
        for sx, h in ((-0.24, 0.08), (0.0, 0.10), (0.24, 0.075)):
            b.shard((sx, 0, 1.50), (sx * 1.12, 0, 1.50 + h), 0.075, 4, "crystal", base_cap=True)
        for sx in (-1, 1):
            _xz_poly(b, [(sx * 1.22, 1.24), (sx * 1.34, 1.24), (sx * 1.28, 1.06)], -0.222, -0.208, "crystal")
            _xz_poly(b, [(sx * 1.24, 0.92), (sx * 1.36, 0.92), (sx * 1.30, 0.74)], -0.222, -0.208, "crystal")
        _diamond_xz(b, 0, 1.40, 0.08, 0.10, -0.242, -0.21, "glow")
    elif tid == "void_throne":
        for sx, h, r in ((-0.30, 0.08, 0.065), (0.0, 0.10, 0.075), (0.30, 0.08, 0.065)):
            b.shard((sx, 0, 1.50), (sx * 1.10, 0, 1.50 + h), r, 4, "cap", base_cap=True)
        b.ellipsoid(0, 0, 1.40, 0.10, 0.10, 0.09, "glow", seg=6, rings=3)
        for sx in (-1, 1):
            _diamond_xz(b, sx * 0.68, 1.40, 0.06, 0.08, -0.24, -0.222, "glow_soft")
    elif tid == "final_glass":
        b.ring_xz(0, 1.43, -0.236, -0.216, 0.08, 0.14, 8, "trim")
        for i in range(4):
            a = math.pi * 0.25 + i * math.pi * 0.5
            ca, sa = math.cos(a), math.sin(a)
            b.beam((ca * 0.15, -0.23, 1.43 + sa * 0.15), (ca * 0.25, -0.23, 1.43 + sa * 0.25), 0.045, 0.02, "trim_dim")
        _diamond_xz(b, 0, 1.43, 0.055, 0.07, -0.25, -0.236, "glow")
        for sx in (-1, 1):
            _xz_poly(b, [(sx * 0.42, 1.50), (sx * 0.70, 1.50), (sx * 0.56, 1.60)], -0.05, 0.05, "trim_dim")
            _diamond_xz(b, sx * 0.86, 1.40, 0.06, 0.085, -0.238, -0.222, "glow_soft")


def build_door(tid):
    p = PALETTES[tid]
    b = K.Builder("door_" + tid)
    reg(b, p)
    _door_base(b)
    _door_extras(b, tid)
    return b


# ================================================================== 地板/走廊 入口
FLOORS = {
    "mirror_corridor": _floor_mirror_corridor,
    "shadow_nest": _floor_shadow_nest,
    "glass_garden": _floor_glass_garden,
    "echo_abyss": _floor_echo_abyss,
    "reflection_hall": _floor_reflection_hall,
    "deep_mirror": _floor_deep_mirror,
    "cracked_vault": _floor_cracked_vault,
    "frozen_glass": _floor_frozen_glass,
    "void_throne": _floor_void_throne,
    "final_glass": _floor_final_glass,
}

CORRIDORS = {
    "mirror_corridor": _corridor_mirror_corridor,
    "shadow_nest": _corridor_shadow_nest,
    "glass_garden": _corridor_glass_garden,
    "echo_abyss": _corridor_echo_abyss,
    "reflection_hall": _corridor_reflection_hall,
    "deep_mirror": _corridor_deep_mirror,
    "cracked_vault": _corridor_cracked_vault,
    "frozen_glass": _corridor_frozen_glass,
    "void_throne": _corridor_void_throne,
    "final_glass": _corridor_final_glass,
}


def build_floor(tid):
    p = PALETTES[tid]
    b = K.Builder("floor_" + tid)
    reg(b, p)
    FLOORS[tid](b)
    return b


def build_corridor(tid):
    p = PALETTES[tid]
    b = K.Builder("corridor_" + tid)
    reg(b, p)
    CORRIDORS[tid](b)
    return b
