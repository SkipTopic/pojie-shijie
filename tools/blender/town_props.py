# -*- coding: utf-8 -*-
"""town_props.py — 3 个城镇 3D 道具（v2.5 Blender 重制）：
  ring_toss_stall（套圈摊，~2.8m 宽，≤2500 面）
  expo_banner（世博横幅 5.7×0.44m + 挂绳挂环，无文字，≤400 面）
  park_cat（公园橘猫 + 圆垫 + 食盆，~0.9×0.9×0.5m，≤1200 面）
坐标：Blender X 右、-Y 为正面（导出 glTF 后 +Z）、Z 上；原点在底面中心。
"""
import math
import dgeokit as K
import dungeon_kit as DK

TAU = math.pi * 2.0


def _reg(b):
    # 木/布/红白棚
    b.mat("wood", (0.46, 0.32, 0.20), rough=0.82)
    b.mat("wood_dk", (0.30, 0.20, 0.12), rough=0.85)
    b.mat("wood_hi", (0.66, 0.48, 0.30), rough=0.75)
    b.mat("red", (0.80, 0.22, 0.18), rough=0.78)
    b.mat("red_dk", (0.58, 0.14, 0.12), rough=0.82)
    b.mat("cream", (0.94, 0.90, 0.80), rough=0.78)
    b.mat("gold", (0.94, 0.76, 0.32), rough=0.35, metal=0.5)
    b.mat("gold_hi", (1.0, 0.86, 0.46), rough=0.35, metal=0.4, emit=(1.0, 0.82, 0.4), emit_strength=0.45)
    b.mat("rope", (0.56, 0.44, 0.28), rough=0.9)
    b.mat("bulb", (1.0, 0.90, 0.62), rough=0.3, emit=(1.0, 0.88, 0.55), emit_strength=2.6)
    b.mat("blue", (0.36, 0.62, 0.72), rough=0.6)
    b.mat("green", (0.34, 0.62, 0.42), rough=0.65)
    b.mat("ring_r", (0.86, 0.30, 0.24), rough=0.5)
    b.mat("ring_y", (0.94, 0.78, 0.30), rough=0.5)
    b.mat("ring_b", (0.36, 0.66, 0.72), rough=0.5)
    b.mat("orange", (0.92, 0.65, 0.34), rough=0.75)
    b.mat("orange_dk", (0.78, 0.48, 0.22), rough=0.78)
    b.mat("orange_cream", (0.98, 0.93, 0.82), rough=0.78)
    b.mat("cat_dark", (0.10, 0.07, 0.06), rough=0.5)
    b.mat("pink", (0.95, 0.55, 0.55), rough=0.6)
    b.mat("cushion", (0.62, 0.30, 0.26), rough=0.9)
    b.mat("cushion_hi", (0.76, 0.42, 0.34), rough=0.88)
    return b


# ================================================================== 套圈摊
def _ring_toss_stall(b):
    # ---- 地台 + 柜台
    b.box(0, 0.05, 0.04, 2.05, 1.05, 0.08, "wood_dk")
    b.box(0, 0.05, 0.50, 1.92, 0.80, 0.84, "wood")
    b.box(0, 0.05, 0.96, 2.08, 0.92, 0.09, "wood_hi")
    # 柜台竖板纹
    for i in range(4):
        sx = -0.72 + i * 0.48
        b.box(sx, -0.36, 0.50, 0.08, 0.02, 0.72, "wood_hi")
    # 正面红布 + 米色内框
    b.box(0, -0.405, 0.48, 1.90, 0.045, 0.64, "red")
    b.box(0, -0.432, 0.48, 1.66, 0.015, 0.44, "cream")
    b.box(0, -0.442, 0.48, 1.30, 0.012, 0.22, "red")
    DK._diamond_xz(b, 0, 0.68, 0.13, 0.10, -0.452, -0.438, "gold")
    # ---- 四根立柱
    for sx in (-1.28, 1.28):
        for sy in (-0.44, 0.62):
            b.box(sx, sy, 1.06, 0.075, 0.075, 2.12, "wood_dk")
    for sx in (-1.28, 1.28):
        b.box(sx, -0.44, 0.96, 0.13, 0.13, 0.08, "wood_hi")
        b.box(sx, 0.62, 0.96, 0.13, 0.13, 0.08, "wood_hi")
        # 斜撑
        b.beam((sx, 0.62, 1.30), (sx, -0.10, 1.30), 0.05, 0.05, "wood_dk") if False else None
    # ---- 红白条纹遮阳棚（向前微倾，8 条）
    n_stripes = 8
    sw = 2.86 / n_stripes
    for i in range(n_stripes):
        sx = -1.43 + sw * (i + 0.5)
        mat = "red" if i % 2 == 0 else "cream"
        b.box(sx, -0.04, 2.14, sw, 1.52, 0.055, mat, rot=(0.15, 0, 0))
        # 前沿垂片
        b.box(sx, -0.80, 2.00, sw, 0.035, 0.16, mat)
        DK._xz_poly(b, [(sx - sw * 0.45, 1.92), (sx + sw * 0.45, 1.92), (sx, 1.79)], -0.83, -0.805, mat)
    b.box(0, 0.66, 2.22, 2.82, 0.08, 0.08, "wood_dk")
    b.box(0, -0.80, 2.10, 2.90, 0.06, 0.06, "wood_dk")
    # ---- 前招牌板（红底 + 米框 + 套圈徽）
    b.box(0, -0.50, 1.76, 1.62, 0.07, 0.36, "red")
    b.box(0, -0.54, 1.93, 1.68, 0.03, 0.035, "cream")
    b.box(0, -0.54, 1.59, 1.68, 0.03, 0.035, "cream")
    for sx in (-1, 1):
        b.box(sx * 0.82, -0.54, 1.76, 0.035, 0.03, 0.38, "cream")
    # 徽记：三个套圈 + 桩
    for i, (mx, mat) in enumerate(((-0.40, "gold"), (0.0, "cream"), (0.40, "gold"))):
        b.ring_xz(mx, 1.76, -0.585, -0.555, 0.075, 0.115, 8, mat)
        b.box(mx, -0.57, 1.76, 0.035, 0.03, 0.12, "cream")
    # ---- 桌面：三根木桩 + 4 个套圈
    for i, px in enumerate((-0.56, 0.0, 0.56)):
        b.cone(px, 0.02, 1.00, 1.16, 0.045, 0.032, 8, "wood_dk")
        b.cone(px, 0.02, 1.16, 1.20, 0.052, 0.036, 8, "gold_hi")
    for (rx, ry, rz, mat, rr) in ((-0.56, 0.02, 1.055, "ring_r", 0.115), (0.56, 0.02, 1.065, "ring_b", 0.11),
                                  (0.0, 0.02, 1.085, "ring_y", 0.105), (0.10, 0.16, 1.02, "ring_r", 0.12)):
        b.ring_xy(rx, ry, rz, rz + 0.055, rr - 0.045, rr + 0.045, 10, mat, skip_inner=False)
    # ---- 桌面奖品（左：小熊；右：咖啡杯 + 镜币摞）
    # 小熊
    b.ellipsoid(-0.86, -0.10, 1.10, 0.11, 0.10, 0.13, "orange", seg=8, rings=4)
    b.ellipsoid(-0.86, -0.12, 1.27, 0.085, 0.08, 0.085, "orange", seg=8, rings=4)
    for sx in (-1, 1):
        b.ellipsoid(-0.86 + sx * 0.065, -0.12, 1.34, 0.033, 0.025, 0.033, "orange_dk", seg=6, rings=3)
        b.ellipsoid(-0.86 + sx * 0.10, -0.12, 1.10, 0.04, 0.04, 0.07, "orange_dk", seg=6, rings=3)
    b.ellipsoid(-0.86, -0.20, 1.25, 0.038, 0.03, 0.032, "orange_cream", seg=6, rings=3)
    b.ellipsoid(-0.92, -0.15, 1.285, 0.018, 0.014, 0.018, "cat_dark", seg=4, rings=3)
    b.ellipsoid(-0.80, -0.15, 1.285, 0.018, 0.014, 0.018, "cat_dark", seg=4, rings=3)
    b.box(-0.86, -0.11, 1.12, 0.10, 0.02, 0.05, "red")
    # 咖啡杯
    b.cone(0.84, -0.10, 1.00, 1.13, 0.075, 0.09, 10, "cream")
    b.cone(0.84, -0.10, 1.13, 1.16, 0.095, 0.09, 10, "wood_dk")
    b.box(0.94, -0.10, 1.07, 0.045, 0.05, 0.09, "cream")
    # 镜币摞
    for i in range(3):
        b.cone(1.00, 0.16, 1.005 + i * 0.035, 1.04 + i * 0.035, 0.085, 0.08, 10, "gold_hi")
    # ---- 右侧三层奖品架
    b.box(0.86, 0.24, 1.18, 0.10, 0.48, 0.06, "wood_hi") if False else None
    for sx in (0.72, 1.08):
        b.box(sx, 0.34, 1.32, 0.05, 0.05, 0.68, "wood_dk")
    for i, zz in enumerate((1.12, 1.38, 1.64)):
        b.box(0.90, 0.34, zz, 0.40, 0.26, 0.04, "wood_hi")
        if i == 0:
            b.box(0.82, 0.34, zz + 0.10, 0.15, 0.14, 0.16, "blue")
            b.box(0.99, 0.34, zz + 0.09, 0.13, 0.12, 0.14, "green")
        elif i == 1:
            b.ellipsoid(0.82, 0.34, zz + 0.09, 0.08, 0.07, 0.09, "orange", seg=6, rings=3)
            b.cone(0.99, 0.34, zz + 0.02, zz + 0.18, 0.055, 0.035, 8, "gold")
        else:
            b.box(0.82, 0.34, zz + 0.08, 0.14, 0.12, 0.12, "red")
            b.ellipsoid(0.99, 0.34, zz + 0.09, 0.07, 0.07, 0.08, "blue", seg=6, rings=3)
    # ---- 两盏暖光灯泡 + 电线
    for sx in (-0.62, 0.62):
        b.box(sx, -0.50, 1.98, 0.015, 0.015, 0.10, "wood_dk")
        b.ellipsoid(sx, -0.50, 1.91, 0.055, 0.055, 0.065, "bulb", seg=8, rings=3)
    # 侧面挂布（左柱）
    b.box(-1.30, 0.10, 1.48, 0.03, 0.42, 0.62, "red_dk")
    b.box(-1.32, 0.10, 1.48, 0.012, 0.30, 0.46, "cream")
    DK._diamond_xz(b, -1.33, 1.48, 0.08, 0.10, 0.0, 0.0, "gold") if False else None


# ================================================================== 世博横幅
def _expo_banner(b):
    b.z_off = 0.08  # 让流苏最低点落在 z=0（原点=最低点底面中心；布面位于 z 0.08..0.52）
    # 布面：5.7 × 0.44（z 0.08..0.52，y -0.03..0.03）
    b.box(0, 0, 0.22, 5.70, 0.06, 0.44, "red")
    # 上下金边
    b.box(0, -0.036, 0.415, 5.70, 0.015, 0.045, "gold")
    b.box(0, -0.036, 0.025, 5.70, 0.015, 0.045, "gold")
    # 中央飘带纹饰（米色三段菱形 + 红芯）
    for (cx, rx) in ((-0.55, 0.42), (0.0, 0.52), (0.55, 0.42)):
        DK._diamond_xz(b, cx, 0.22, rx, 0.085, -0.052, -0.034, "cream")
        DK._diamond_xz(b, cx, 0.22, rx * 0.55, 0.045, -0.060, -0.050, "red")
    # 四枚金质徽章（两端 + 中段；两端带红芯）
    for (cx, r, inner) in ((-2.42, 0.13, True), (-1.62, 0.09, False), (1.62, 0.09, False), (2.42, 0.13, True)):
        DK._diamond_xz(b, cx, 0.22, r, r, -0.052, -0.034, "gold_hi")
        if inner:
            DK._diamond_xz(b, cx, 0.22, r * 0.55, r * 0.55, -0.060, -0.050, "red")
    # 两侧竖条金饰
    for sx in (-1, 1):
        b.box(sx * 2.86, -0.036, 0.22, 0.05, 0.012, 0.36, "gold")
    # 背面稍深压边
    b.box(0, 0.036, 0.22, 5.62, 0.012, 0.36, "red_dk")
    # 两端挂环 + 挂绳 + 流苏
    for sx in (-1, 1):
        x = sx * 2.90
        b.ring_xz(x, 0.44, -0.025, 0.025, 0.055, 0.095, 6, "gold")
        b.beam((sx * 2.82, 0, 0.44), (sx * 3.04, 0, 0.58), 0.035, 0.035, "rope")
        b.box(x, 0, 0.06, 0.045, 0.045, 0.12, "gold")
        b.shard((x, 0, 0.02), (x + sx * 0.02, 0, -0.08), 0.045, 4, "gold_hi", base_cap=False)
    # 挂绳中央小结
    b.ellipsoid(0, 0, 0.57, 0.03, 0.03, 0.03, "gold", seg=6, rings=3) if False else None


# ================================================================== 公园橘猫
def _park_cat(b):
    # 圆垫
    b.cone(0, 0, 0.0, 0.045, 0.44, 0.43, 16, "cushion")
    b.ring_xy(0, 0, 0.045, 0.062, 0.12, 0.40, 16, "cushion_hi", skip_inner=True)
    # 猫身（趴姿，头朝 -Y）
    b.ellipsoid(0, 0.04, 0.17, 0.19, 0.27, 0.15, "orange", seg=10, rings=5)
    b.ellipsoid(0, -0.14, 0.16, 0.14, 0.14, 0.13, "orange_cream", seg=8, rings=4)
    # 背纹（3 道深橘，贴合背部弧线）
    for (yy, zz, w) in ((0.11, 0.312, 0.20), (0.20, 0.286, 0.16), (0.28, 0.238, 0.12)):
        b.box(0, yy, zz, w, 0.04, 0.022, "orange_dk")
    # 头
    b.ellipsoid(0, -0.26, 0.29, 0.15, 0.14, 0.14, "orange", seg=10, rings=5)
    b.ellipsoid(0, -0.38, 0.25, 0.075, 0.055, 0.06, "orange_cream", seg=8, rings=3)
    # 耳朵（三角锥）
    for sx in (-1, 1):
        b.pyramid((sx * 0.10, -0.25, 0.36), (0.06, 0.0, 0.0), (0.0, 0.055, 0.0), (sx * 0.015, 0.0, 0.105), "orange", base_cap=False)
        b.pyramid((sx * 0.10, -0.255, 0.365), (0.035, 0.0, 0.0), (0.0, 0.03, 0.0), (sx * 0.01, 0.0, 0.07), "orange_dk", base_cap=False)
    # 眼睛 / 鼻子
    for sx in (-1, 1):
        b.ellipsoid(sx * 0.07, -0.365, 0.32, 0.028, 0.018, 0.034, "cat_dark", seg=6, rings=3)
        b.ellipsoid(sx * 0.07, -0.382, 0.325, 0.011, 0.008, 0.013, "orange_cream", seg=4, rings=3)
    b.ellipsoid(0, -0.43, 0.245, 0.025, 0.018, 0.02, "pink", seg=6, rings=3)
    # 前爪（伸在前方）
    for sx in (-1, 1):
        b.ellipsoid(sx * 0.10, -0.30, 0.07, 0.065, 0.12, 0.055, "orange_cream", seg=8, rings=3)
    # 尾巴（沿右侧卷到身前）
    tail = [(0.10, 0.26, 0.10), (0.26, 0.30, 0.11), (0.37, 0.18, 0.10), (0.36, 0.02, 0.09), (0.30, -0.08, 0.08)]
    for i in range(len(tail) - 1):
        b.beam(tail[i], tail[i + 1], 0.075, 0.075, "orange_dk" if i == 0 else "orange")
    b.ellipsoid(0.30, -0.08, 0.08, 0.05, 0.055, 0.05, "orange_cream", seg=6, rings=3)
    # 食盆（右前）
    b.cone(0.32, -0.24, 0.0, 0.11, 0.135, 0.155, 12, "blue")
    b.ring_xy(0.32, -0.24, 0.10, 0.13, 0.12, 0.155, 12, "cream", skip_inner=True)
    b.disk_z(0.32, -0.24, 0.105, 0.125, 12, "wood_dk")
    # 猫粮
    for (kx, ky) in ((0.28, -0.24), (0.34, -0.21), (0.35, -0.27), (0.30, -0.27), (0.38, -0.24)):
        b.ellipsoid(kx, ky, 0.125, 0.035, 0.03, 0.03, "orange_dk", seg=5, rings=3)


BUILDERS = {
    "ring_toss_stall": _ring_toss_stall,
    "expo_banner": _expo_banner,
    "park_cat": _park_cat,
}

BUDGETS = {
    "ring_toss_stall": 2500,
    "expo_banner": 400,
    "park_cat": 1200,
}


def build_town(name):
    b = K.Builder(name)
    _reg(b)
    BUILDERS[name](b)
    return b
