# -*- coding: utf-8 -*-
"""《破裂的世界》镜界扩展怪物低模生成脚本（纯 Python 标准库，无需 Blender）
用法：python tools/gen_monster_ext_glb.py
产出：assets/models/monsters/ 下 8 个 GLB：
  mirror_wisp.glb    镜灵（悬浮菱形核心 + 环绕碎晶）
  glass_spider.glb   镜蛛（低伏八角蛛形 + 玻璃腿节 + 红眼）
  echo_bat.glb       回音蝠（悬浮紫蝠 + 展开双翼 + 大耳 + 发光眼）
  reflect_mage.glb   映法师（紫蓝长袍 + 兜帽镜面 + 悬浮镜晶法杖）
  shard_knight.glb   镜甲骑士（重甲 + 晶刺肩甲 + 塔盾 + 长剑）
  mirror_priest.glb  镜祷者（青绿长袍 + 圣带十字 + 高冠 + 十字镜杖）
  mimic_chest.glb    伪镜匣（半开宝箱怪 + 金边 + 尖牙长舌 + 暗腔黄眼）
  crystal_golem.glb  镜晶巨像（岩石躯体 + 肩背晶簇 + 巨拳）
约定：单节点单网格、多材质 primitive（纯色 + 部分自发光）；低模数百面以内；
      面朝 +Z，脚底 y=0（悬浮类留出离地高度），原始尺寸约 0.8–2.2m。
"""
import json
import math
import os
import struct

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "models", "monsters")

# 自发光材质：hex -> 发光强度（仅用于眼睛 / 晶体 / 镜面核心等高亮部件）
EMISSIVE = {
    "#ffffff": 0.75,
    "#eafcff": 0.90,
    "#bff4ff": 0.85,
    "#8fe8ff": 0.75,
    "#7fe0f5": 0.55,
    "#a8f0ff": 0.65,
    "#9fe8ff": 0.80,
    "#d8f6ff": 0.50,
    "#ff4a3a": 0.90,
    "#ffe070": 0.85,
}


# ------------------------------------------------------------------ 向量工具

def _v_sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def _v_cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def _v_dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def _v_len(a):
    return math.sqrt(_v_dot(a, a))


def _v_norm(a):
    l = _v_len(a)
    if l < 1e-9:
        return (0.0, 0.0, 0.0)
    return (a[0] / l, a[1] / l, a[2] / l)


def _rot_apply(p, rot):
    """按 X → Y → Z 顺序做欧拉旋转（右手系，+Y 旋转把 +Z 转向 +X，与 Godot 一致）"""
    x, y, z = p
    rx, ry, rz = rot
    if rx:
        c, s = math.cos(rx), math.sin(rx)
        y, z = y * c - z * s, y * s + z * c
    if ry:
        c, s = math.cos(ry), math.sin(ry)
        x, z = x * c + z * s, -x * s + z * c
    if rz:
        c, s = math.cos(rz), math.sin(rz)
        x, y = x * c - y * s, x * s + y * c
    return (x, y, z)


def _xform(p, pos=(0.0, 0.0, 0.0), rot=(0.0, 0.0, 0.0)):
    q = _rot_apply(p, rot)
    return (q[0] + pos[0], q[1] + pos[1], q[2] + pos[2])


# ------------------------------------------------------------------ 网格构建器

def _local_box_tris(hx, hy, hz):
    """中心在原点的盒子 12 个三角形（每面 2 个），逆时针朝外"""
    faces = [
        [(-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz)],        # +Z
        [(hx, -hy, -hz), (-hx, -hy, -hz), (-hx, hy, -hz), (hx, hy, -hz)],    # -Z
        [(hx, -hy, hz), (hx, -hy, -hz), (hx, hy, -hz), (hx, hy, hz)],        # +X
        [(-hx, -hy, -hz), (-hx, -hy, hz), (-hx, hy, hz), (-hx, hy, -hz)],    # -X
        [(-hx, hy, hz), (hx, hy, hz), (hx, hy, -hz), (-hx, hy, -hz)],        # +Y
        [(-hx, -hy, -hz), (hx, -hy, -hz), (hx, -hy, hz), (-hx, -hy, hz)],    # -Y
    ]
    tris = []
    for v in faces:
        tris.append((v[0], v[1], v[2]))
        tris.append((v[0], v[2], v[3]))
    return tris


class MeshBuilder:
    """按颜色分桶累积三角形（平直法线，非索引顶点 + 索引）"""

    def __init__(self):
        self.parts = {}
        self.order = []

    def _bucket(self, color):
        if color not in self.parts:
            self.parts[color] = {"pos": [], "nrm": [], "idx": []}
            self.order.append(color)
        return self.parts[color]

    def tri(self, color, a, b, c):
        n = _v_cross(_v_sub(b, a), _v_sub(c, a))
        ln = _v_len(n)
        if ln < 1e-9:
            return
        n = (n[0] / ln, n[1] / ln, n[2] / ln)
        bk = self._bucket(color)
        base = len(bk["pos"])
        for p in (a, b, c):
            bk["pos"].append((float(p[0]), float(p[1]), float(p[2])))
            bk["nrm"].append(n)
        bk["idx"] += [base, base + 1, base + 2]

    def _tri_ref(self, color, a, b, c, ref_dir):
        """按参考方向自动修正绕序后加三角形"""
        n = _v_cross(_v_sub(b, a), _v_sub(c, a))
        if _v_len(n) < 1e-9:
            return
        if _v_dot(n, ref_dir) < 0.0:
            b, c = c, b
        self.tri(color, a, b, c)

    def box(self, color, size, pos=(0.0, 0.0, 0.0), rot=(0.0, 0.0, 0.0)):
        hx, hy, hz = size[0] * 0.5, size[1] * 0.5, size[2] * 0.5
        for tri in _local_box_tris(hx, hy, hz):
            self.tri(color, _xform(tri[0], pos, rot), _xform(tri[1], pos, rot), _xform(tri[2], pos, rot))

    def beam(self, color, p0, p1, w, d=None):
        """两点之间的方柱（w 为横向宽度，d 为另一方向厚度，默认同 w）"""
        if d is None:
            d = w
        p0 = tuple(float(v) for v in p0)
        p1 = tuple(float(v) for v in p1)
        delta = _v_sub(p1, p0)
        length = _v_len(delta)
        if length < 1e-6:
            return
        ey = (delta[0] / length, delta[1] / length, delta[2] / length)
        ref = (1.0, 0.0, 0.0) if abs(ey[1]) > 0.95 else (0.0, 1.0, 0.0)
        ex = _v_norm(_v_cross(ey, ref))
        ez = _v_cross(ex, ey)   # ex × ey = ez（右手系）
        mid = ((p0[0] + p1[0]) * 0.5, (p0[1] + p1[1]) * 0.5, (p0[2] + p1[2]) * 0.5)
        hx, hy, hz = w * 0.5, length * 0.5, d * 0.5

        def to_world(lp):
            return (
                mid[0] + ex[0] * lp[0] + ey[0] * lp[1] + ez[0] * lp[2],
                mid[1] + ex[1] * lp[0] + ey[1] * lp[1] + ez[1] * lp[2],
                mid[2] + ex[2] * lp[0] + ey[2] * lp[1] + ez[2] * lp[2],
            )

        for tri in _local_box_tris(hx, hy, hz):
            self.tri(color, to_world(tri[0]), to_world(tri[1]), to_world(tri[2]))

    def cone(self, color, r_bottom, r_top, height, pos=(0.0, 0.0, 0.0), rot=(0.0, 0.0, 0.0), segs=8):
        """圆台 / 圆锥：局部 y 从 -height/2（底，r_bottom）到 +height/2（顶，r_top）"""
        hh = height * 0.5
        bot, top = [], []
        for i in range(segs):
            a = 2.0 * math.pi * float(i) / float(segs)
            ca, sa = math.cos(a), math.sin(a)
            bot.append(_xform((r_bottom * ca, -hh, r_bottom * sa), pos, rot))
            top.append(_xform((r_top * ca, hh, r_top * sa), pos, rot))
        for i in range(segs):
            j = (i + 1) % segs
            a0, a1 = bot[i], bot[j]
            b0, b1 = top[i], top[j]
            self.tri(color, a0, b1, a1)
            self.tri(color, a0, b0, b1)
        if r_bottom > 1e-6:
            c = _xform((0.0, -hh, 0.0), pos, rot)
            for i in range(segs):
                self.tri(color, c, bot[i], bot[(i + 1) % segs])
        if r_top > 1e-6:
            c = _xform((0.0, hh, 0.0), pos, rot)
            for i in range(segs):
                self.tri(color, c, top[(i + 1) % segs], top[i])

    def octa(self, color, radii, pos=(0.0, 0.0, 0.0), rot=(0.0, 0.0, 0.0)):
        """八面体（菱形晶体）：radii = (rx, ry, rz)"""
        rx, ry, rz = radii
        px, nx = (rx, 0.0, 0.0), (-rx, 0.0, 0.0)
        py, ny = (0.0, ry, 0.0), (0.0, -ry, 0.0)
        pz, nz = (0.0, 0.0, rz), (0.0, 0.0, -rz)
        faces = [
            (py, pz, px), (py, px, nz), (py, nz, nx), (py, nx, pz),
            (ny, px, pz), (ny, nz, px), (ny, nx, nz), (ny, pz, nx),
        ]
        for a, b, c in faces:
            self.tri(color, _xform(a, pos, rot), _xform(b, pos, rot), _xform(c, pos, rot))

    def sphere(self, color, radii, pos=(0.0, 0.0, 0.0), segs=6, rings=4, rot=(0.0, 0.0, 0.0)):
        """低模椭球：radii = (rx, ry, rz)，segs 经向段数、rings 纬向圈数"""
        rx, ry, rz = radii

        def pt(lat, lon):
            cl = math.cos(lat)
            return (rx * cl * math.cos(lon), ry * math.sin(lat), rz * cl * math.sin(lon))

        for i in range(rings):
            lat0 = -math.pi * 0.5 + math.pi * float(i) / float(rings)
            lat1 = -math.pi * 0.5 + math.pi * float(i + 1) / float(rings)
            for j in range(segs):
                lon0 = 2.0 * math.pi * float(j) / float(segs)
                lon1 = 2.0 * math.pi * float(j + 1) / float(segs)
                lo0 = pt(lat0, lon0)
                lo1 = pt(lat0, lon1)
                up0 = pt(lat1, lon0)
                up1 = pt(lat1, lon1)
                self.tri(color, _xform(lo0, pos, rot), _xform(up1, pos, rot), _xform(lo1, pos, rot))
                self.tri(color, _xform(lo0, pos, rot), _xform(up0, pos, rot), _xform(up1, pos, rot))

    def panel(self, color_top, color_side, pts, thickness=0.035):
        """水平薄板（翼面）：pts 为周边点（世界坐标），厚 thickness 沿 Y 上下偏移"""
        n = len(pts)
        if n < 3:
            return
        ht = thickness * 0.5
        top = [(p[0], p[1] + ht, p[2]) for p in pts]
        bot = [(p[0], p[1] - ht, p[2]) for p in pts]
        cx = sum(p[0] for p in pts) / float(n)
        cy = sum(p[1] for p in pts) / float(n)
        cz = sum(p[2] for p in pts) / float(n)
        # 上下表面（扇形三角化，按法线方向自动修正绕序）
        for i in range(1, n - 1):
            self._tri_ref(color_top, top[0], top[i], top[i + 1], (0.0, 1.0, 0.0))
            self._tri_ref(color_side, bot[0], bot[i], bot[i + 1], (0.0, -1.0, 0.0))
        # 侧边
        for i in range(n):
            j = (i + 1) % n
            mx = (pts[i][0] + pts[j][0]) * 0.5
            mz = (pts[i][2] + pts[j][2]) * 0.5
            out = (mx - cx, 0.0, mz - cz)
            if _v_len(out) < 1e-6:
                out = (0.0, 1.0, 0.0)
            self._tri_ref(color_side, top[i], top[j], bot[j], out)
            self._tri_ref(color_side, top[i], bot[j], bot[i], out)


# ------------------------------------------------------------------ 8 种怪物造型

def build_mirror_wisp(mb):
    """镜灵：悬浮菱形核心 + 顶部尖晶 + 尾刺 + 侧翼 + 4 枚环绕碎晶"""
    mb.octa("#8fe8ff", (0.21, 0.33, 0.21), (0.0, 0.58, 0.0))
    mb.octa("#eafcff", (0.11, 0.18, 0.11), (0.0, 0.59, 0.04))
    mb.octa("#ffffff", (0.045, 0.075, 0.045), (0.0, 0.58, 0.18))
    mb.cone("#9fe8ff", 0.06, 0.0, 0.10, (0.0, 0.885, 0.0), segs=6)
    mb.cone("#6fb8e8", 0.0, 0.07, 0.18, (0.0, 0.21, 0.0), segs=6)
    for sx in (1.0, -1.0):
        mb.octa("#bff4ff", (0.16, 0.07, 0.05), (0.27 * sx, 0.58, 0.0), (0.0, 0.0, 0.35 * sx))
    shards = [
        ((0.27, 0.42, 0.15), (0.0, 0.0, 0.60), (0.045, 0.11, 0.045)),
        ((-0.29, 0.68, 0.10), (0.20, 0.0, -0.55), (0.050, 0.12, 0.050)),
        ((0.25, 0.76, -0.13), (-0.25, 0.0, 0.45), (0.045, 0.10, 0.045)),
        ((-0.23, 0.38, -0.14), (0.30, 0.0, -0.40), (0.040, 0.09, 0.040)),
    ]
    for pos, rot, radii in shards:
        mb.octa("#bff4ff", radii, pos, rot)


def build_glass_spider(mb):
    """镜蛛：低伏八角蛛形，深蓝甲壳 + 青色镜面背甲 + 红眼 + 玻璃腿关节"""
    mb.octa("#2a3350", (0.26, 0.22, 0.32), (0.0, 0.42, -0.26))
    mb.octa("#6fd6e8", (0.16, 0.10, 0.20), (0.0, 0.55, -0.26))
    mb.octa("#38456a", (0.19, 0.17, 0.22), (0.0, 0.38, 0.14))
    mb.octa("#2f3a5c", (0.14, 0.12, 0.14), (0.0, 0.34, 0.33))
    # 背刺（微微后倾）
    for z, cy, h, tilt in [(-0.40, 0.64, 0.16, -0.25), (-0.26, 0.70, 0.26, -0.15), (-0.12, 0.66, 0.20, -0.05)]:
        mb.cone("#bff4ff", 0.06, 0.0, h, (0.0, cy, z), (tilt, 0.0, 0.0), segs=5)
    # 4 只红眼
    for ex, ey, ez in [(0.065, 0.40, 0.43), (-0.065, 0.40, 0.43),
                       (0.115, 0.34, 0.385), (-0.115, 0.34, 0.385)]:
        mb.octa("#ff4a3a", (0.035, 0.035, 0.03), (ex, ey, ez))
    # 前伸螯牙
    for sx in (1.0, -1.0):
        mb.cone("#cfeef5", 0.035, 0.0, 0.15, (0.07 * sx, 0.27, 0.44), (math.pi / 2, 0.0, 0.0), segs=5)
    # 8 条两段式腿：髋 → 膝 → 足尖
    leg_defs = [
        (0.20, (0.50, 0.60, 0.38), (0.66, 0.06, 0.62)),
        (0.07, (0.56, 0.66, 0.16), (0.72, 0.06, 0.32)),
        (-0.06, (0.56, 0.66, -0.18), (0.72, 0.06, -0.36)),
        (-0.19, (0.50, 0.60, -0.40), (0.66, 0.06, -0.66)),
    ]
    for sx in (1.0, -1.0):
        for hz, knee, foot in leg_defs:
            hip = (0.15 * sx, 0.38, hz)
            kn = (knee[0] * sx, knee[1], knee[2])
            ft = (foot[0] * sx, foot[1], foot[2])
            mb.beam("#3a4a6e", hip, kn, 0.055, 0.055)
            mb.beam("#55708f", kn, ft, 0.045, 0.045)
            mb.octa("#8fe0ef", (0.06, 0.06, 0.06), kn)
            mb.octa("#d8f6ff", (0.05, 0.05, 0.08), (ft[0], 0.05, ft[2]))


def build_echo_bat(mb):
    """回音蝠：悬浮紫色蝠身 + 展开双翼 + 大耳 + 发光眼 + 獠牙"""
    mb.sphere("#5a3a86", (0.17, 0.21, 0.18), (0.0, 0.96, 0.0), segs=7, rings=4)
    mb.sphere("#6b45a0", (0.15, 0.14, 0.15), (0.0, 1.16, 0.08), segs=7, rings=3)
    # 大耳（外倾）+ 内耳
    for sx in (1.0, -1.0):
        mb.cone("#4a2e72", 0.075, 0.0, 0.22, (0.11 * sx, 1.31, 0.05), (0.0, 0.0, -0.25 * sx), segs=5)
        mb.octa("#d8b8ff", (0.03, 0.07, 0.02), (0.11 * sx, 1.30, 0.115))
    # 发光眼 / 鼻子 / 獠牙
    for sx in (1.0, -1.0):
        mb.octa("#ffe070", (0.032, 0.032, 0.026), (0.065 * sx, 1.185, 0.215))
        mb.cone("#f4f0ff", 0.02, 0.0, 0.08, (0.035 * sx, 1.045, 0.20), (math.pi, 0.0, 0.0), segs=5)
    mb.octa("#3e2860", (0.045, 0.03, 0.045), (0.0, 1.12, 0.225))
    # 双翼：内翼 + 外翼（带小双面上反角），配前缘翼骨
    for sx in (1.0, -1.0):
        inner = [(0.10, 0.14), (0.44, 0.10), (0.46, -0.14), (0.10, -0.18)]
        outer = [(0.44, 0.10), (0.80, 0.18), (0.62, -0.22), (0.46, -0.14)]
        for poly in (inner, outer):
            pts = [(x * sx, 1.02 + 0.16 * x, z) for (x, z) in poly]
            mb.panel("#7a54b8", "#4e3276", pts, 0.035)
        a0 = (0.10 * sx, 1.05, 0.08)
        a1 = (0.46 * sx, 1.12, 0.12)
        a2 = (0.80 * sx, 1.17, 0.18)
        mb.beam("#3e2860", a0, a1, 0.035, 0.035)
        mb.beam("#3e2860", a1, a2, 0.030, 0.030)
        mb.beam("#4a2e72", a1, (0.62 * sx, 1.03, -0.22), 0.025, 0.025)
    # 尾巴
    mb.octa("#4a2e72", (0.05, 0.12, 0.05), (0.0, 0.76, -0.10), (0.35, 0.0, 0.0))
    mb.octa("#c8a4ff", (0.035, 0.06, 0.035), (0.0, 0.64, -0.16))


def build_reflect_mage(mb):
    """映法师：紫蓝长袍 + 兜帽镜面 + 悬浮镜晶法杖"""
    mb.cone("#2e2a5e", 0.36, 0.16, 1.05, (0.0, 0.545, 0.0), segs=8)       # 长袍 0.02..1.07
    mb.cone("#6a7cff", 0.385, 0.36, 0.10, (0.0, 0.07, 0.0), segs=8)      # 下摆饰边
    mb.cone("#4a8fe8", 0.285, 0.25, 0.11, (0.0, 0.66, 0.0), segs=8)      # 腰带
    mb.octa("#ffe070", (0.055, 0.065, 0.035), (0.0, 0.66, 0.275))        # 腰带扣
    mb.cone("#3b387a", 0.30, 0.12, 0.26, (0.0, 1.14, 0.0), segs=8)       # 披肩 1.01..1.27
    for sx in (1.0, -1.0):
        mb.octa("#4a4690", (0.11, 0.08, 0.11), (0.27 * sx, 1.20, 0.0))
    # 兜帽 / 镜面面具 / 眼缝
    mb.sphere("#26234c", (0.145, 0.15, 0.145), (0.0, 1.36, 0.01), segs=6, rings=3)
    mb.cone("#232048", 0.15, 0.0, 0.24, (0.0, 1.58, -0.05), (-0.35, 0.0, 0.0), segs=6)
    mb.octa("#bff4ff", (0.10, 0.125, 0.035), (0.0, 1.36, 0.135))
    mb.box("#15142a", (0.135, 0.022, 0.02), (0.0, 1.375, 0.165))
    # 施法臂前伸 + 悬浮镜晶
    mb.beam("#35316e", (0.24, 1.16, 0.02), (0.40, 1.20, 0.34), 0.085, 0.085)
    mb.octa("#9fe8ff", (0.05, 0.05, 0.05), (0.40, 1.20, 0.35))
    mb.octa("#8fe8ff", (0.055, 0.11, 0.055), (0.41, 1.40, 0.38), (0.0, 0.0, 0.15))
    # 持杖臂
    mb.beam("#35316e", (-0.24, 1.16, 0.02), (-0.42, 1.02, 0.20), 0.085, 0.085)
    mb.octa("#bff4ff", (0.05, 0.05, 0.05), (-0.43, 1.00, 0.22))
    # 法杖：杖身 + 金箍 + 镜晶头
    mb.beam("#3a3650", (-0.44, 0.04, 0.21), (-0.47, 1.56, 0.24), 0.045, 0.045)
    mb.cone("#e0c060", 0.06, 0.04, 0.10, (-0.47, 1.52, 0.24), segs=6)
    mb.octa("#8fe8ff", (0.11, 0.14, 0.11), (-0.475, 1.66, 0.245), (0.0, 0.0, 0.20))


def build_shard_knight(mb):
    """镜甲骑士：重甲 + 晶刺肩甲 + 塔盾 + 长剑 + 头盔"""
    # 腿 / 膝镜 / 靴
    for sx in (1.0, -1.0):
        mb.box("#2c3550", (0.17, 0.42, 0.19), (0.13 * sx, 0.31, 0.0))
        mb.octa("#8fd8ee", (0.10, 0.08, 0.11), (0.13 * sx, 0.36, 0.115))
        mb.box("#1e2638", (0.19, 0.12, 0.28), (0.13 * sx, 0.06, 0.04))
    # 腰 / 躯干 / 胸甲 / 胸口镜晶
    mb.box("#1e2638", (0.42, 0.09, 0.32), (0.0, 0.575, 0.0))
    mb.octa("#e0c060", (0.05, 0.05, 0.03), (0.0, 0.575, 0.172))
    mb.box("#3a4a6a", (0.46, 0.46, 0.30), (0.0, 0.83, 0.0))
    mb.box("#6a86a8", (0.38, 0.24, 0.06), (0.0, 0.88, 0.15))
    mb.octa("#9fe8ff", (0.07, 0.10, 0.045), (0.0, 0.90, 0.20))
    # 肩甲 + 晶刺
    for sx in (1.0, -1.0):
        mb.octa("#4a5c82", (0.19, 0.15, 0.19), (0.34 * sx, 1.08, 0.0))
        mb.cone("#9fe8ff", 0.075, 0.0, 0.22, (0.42 * sx, 1.24, 0.0), (0.0, 0.0, -0.30 * sx), segs=5)
    # 持剑臂
    mb.beam("#35425e", (0.34, 1.02, 0.0), (0.44, 0.78, 0.10), 0.11, 0.11)
    mb.beam("#2c3550", (0.44, 0.78, 0.10), (0.46, 0.60, 0.26), 0.10, 0.10)
    mb.octa("#8fd8ee", (0.07, 0.07, 0.07), (0.46, 0.59, 0.28))
    # 长剑：握柄 / 柄头 / 护手 / 剑身 / 剑尖
    mb.box("#2a2a34", (0.045, 0.20, 0.045), (0.47, 0.54, 0.30))
    mb.octa("#e0c060", (0.045, 0.045, 0.045), (0.47, 0.43, 0.30))
    mb.box("#e0c060", (0.26, 0.055, 0.06), (0.47, 0.645, 0.30))
    mb.box("#d6effa", (0.075, 1.00, 0.03), (0.47, 1.17, 0.30))
    mb.cone("#d6effa", 0.045, 0.0, 0.12, (0.47, 1.72, 0.30), segs=4)
    # 持盾臂
    mb.beam("#35425e", (-0.34, 1.02, 0.0), (-0.46, 0.80, 0.12), 0.11, 0.11)
    mb.beam("#2c3550", (-0.46, 0.80, 0.12), (-0.48, 0.66, 0.24), 0.10, 0.10)
    mb.octa("#8fd8ee", (0.07, 0.07, 0.07), (-0.48, 0.64, 0.26))
    # 塔盾
    mb.box("#3e5878", (0.50, 0.68, 0.06), (-0.49, 0.72, 0.33))
    mb.box("#6a8fb0", (0.42, 0.58, 0.05), (-0.49, 0.73, 0.375))
    mb.octa("#9fe8ff", (0.10, 0.15, 0.055), (-0.49, 0.74, 0.42))
    for gy in (0.46, 1.00):
        mb.box("#e0c060", (0.09, 0.06, 0.03), (-0.49, gy, 0.405))
    # 颈甲 / 头盔 / 面甲眼缝 / 发光眼 / 金冠饰
    mb.box("#2c3550", (0.24, 0.10, 0.24), (0.0, 1.21, 0.0))
    mb.box("#4a5c82", (0.28, 0.26, 0.28), (0.0, 1.36, 0.01))
    mb.box("#151a26", (0.22, 0.05, 0.03), (0.0, 1.375, 0.155))
    for sx in (1.0, -1.0):
        mb.octa("#9fe8ff", (0.028, 0.025, 0.02), (0.07 * sx, 1.375, 0.17))
    mb.box("#e0c060", (0.05, 0.16, 0.24), (0.0, 1.56, -0.02))


def build_mirror_priest(mb):
    """镜祷者：青绿长袍 + 圣带与胸前十字 + 高冠（mitre）+ 十字镜杖"""
    mb.cone("#2e5a62", 0.38, 0.17, 1.05, (0.0, 0.545, 0.0), segs=8)      # 长袍 0.02..1.07
    mb.cone("#cfe8e0", 0.40, 0.375, 0.10, (0.0, 0.07, 0.0), segs=8)     # 下摆
    mb.cone("#26505a", 0.31, 0.12, 0.24, (0.0, 1.14, 0.0), segs=8)      # 披肩 1.02..1.26
    mb.cone("#e8d8a8", 0.19, 0.13, 0.10, (0.0, 1.29, 0.0), segs=8)      # 领 1.24..1.34
    # 两条垂下的圣带（贴长袍斜面）
    for sx in (1.0, -1.0):
        mb.box("#e8d8a8", (0.085, 0.58, 0.035), (0.10 * sx, 0.68, 0.262), (-0.20, 0.0, 0.0))
    # 胸前十字
    mb.box("#e8d8a8", (0.035, 0.16, 0.03), (0.0, 0.92, 0.215))
    mb.box("#e8d8a8", (0.10, 0.035, 0.03), (0.0, 0.94, 0.215))
    # 头（瓷面）+ 眼缝
    mb.sphere("#cfd8d0", (0.135, 0.14, 0.135), (0.0, 1.38, 0.02), segs=6, rings=3)
    for sx in (1.0, -1.0):
        mb.box("#18222a", (0.05, 0.018, 0.02), (0.055 * sx, 1.40, 0.155))
    # 高冠 + 金带 + 冠前镜晶
    mb.cone("#28505a", 0.17, 0.05, 0.26, (0.0, 1.60, 0.01), segs=6)
    mb.cone("#e0c060", 0.185, 0.165, 0.07, (0.0, 1.50, 0.01), segs=6)
    mb.octa("#9fe8ff", (0.04, 0.055, 0.025), (0.0, 1.62, 0.125))
    # 举十字镜杖臂
    mb.beam("#2e5a62", (0.24, 1.14, 0.02), (0.40, 1.06, 0.26), 0.085, 0.085)
    mb.octa("#cfe8ec", (0.05, 0.05, 0.05), (0.40, 1.04, 0.28))
    mb.beam("#6a5a3e", (0.41, 0.04, 0.27), (0.43, 1.50, 0.29), 0.045, 0.045)
    mb.box("#e0c060", (0.06, 0.24, 0.05), (0.43, 1.56, 0.30))
    mb.box("#e0c060", (0.22, 0.06, 0.05), (0.43, 1.60, 0.30))
    mb.octa("#9fe8ff", (0.06, 0.075, 0.05), (0.43, 1.60, 0.335))
    # 托光晶臂
    mb.beam("#2e5a62", (-0.24, 1.14, 0.02), (-0.34, 0.98, 0.28), 0.085, 0.085)
    mb.octa("#cfe8ec", (0.05, 0.05, 0.05), (-0.34, 0.96, 0.30))
    mb.octa("#9fe8ff", (0.04, 0.08, 0.04), (-0.34, 1.11, 0.34))


def build_mimic_chest(mb):
    """伪镜匣：半开宝箱怪（木箱 + 金边 + 尖牙长舌 + 暗腔黄眼）"""
    # 箱体 + 四脚
    mb.box("#6a4a30", (0.80, 0.36, 0.56), (0.0, 0.26, 0.0))
    for sx in (1.0, -1.0):
        for sz in (1.0, -1.0):
            mb.box("#3a2a1e", (0.12, 0.08, 0.12), (0.30 * sx, 0.04, 0.18 * sz))
    # 金边 / 角条 / 锁板
    mb.box("#e0b040", (0.84, 0.07, 0.60), (0.0, 0.115, 0.0))
    mb.box("#e0b040", (0.84, 0.07, 0.60), (0.0, 0.43, 0.0))
    for sx in (1.0, -1.0):
        mb.box("#e0b040", (0.06, 0.30, 0.04), (0.27 * sx, 0.27, 0.30))
    mb.box("#e0b040", (0.12, 0.14, 0.05), (0.0, 0.32, 0.31))
    mb.box("#1a1410", (0.03, 0.065, 0.03), (0.0, 0.32, 0.34))
    # 暗腔 + 舌头
    mb.box("#1c1218", (0.70, 0.08, 0.46), (0.0, 0.455, 0.02))
    mb.box("#d84a5a", (0.24, 0.045, 0.34), (0.0, 0.43, 0.24), (0.45, 0.0, 0.0))
    mb.octa("#e86a78", (0.09, 0.03, 0.09), (0.0, 0.35, 0.42))
    # 下排尖牙
    for tx in (-0.27, -0.09, 0.09, 0.27):
        mb.cone("#f0ead8", 0.045, 0.0, 0.11, (tx, 0.50, 0.27), segs=4)
    # 掀起的箱盖（绕后缘铰链向后翻开）
    hinge = (0.0, 0.44, -0.27)
    lid_rx = -0.92
    c_l, s_l = math.cos(lid_rx), math.sin(lid_rx)

    def lid_pt(lx, ly, lz):
        return (hinge[0] + lx, hinge[1] + ly * c_l - lz * s_l, hinge[2] + ly * s_l + lz * c_l)

    mb.box("#7a5636", (0.80, 0.09, 0.52), lid_pt(0.0, 0.045, 0.26), (lid_rx, 0.0, 0.0))
    for sx in (1.0, -1.0):
        mb.box("#e0b040", (0.07, 0.02, 0.48), lid_pt(0.27 * sx, 0.095, 0.26), (lid_rx, 0.0, 0.0))
    mb.box("#e0b040", (0.82, 0.10, 0.05), lid_pt(0.0, 0.045, 0.52), (lid_rx, 0.0, 0.0))
    # 上排尖牙（从箱盖前缘向下）
    for tx in (-0.27, -0.09, 0.09, 0.27):
        mb.cone("#f0ead8", 0.045, 0.0, 0.11, (tx, 0.805, 0.02), (math.pi, 0.0, 0.0), segs=4)
    # 暗腔里的一对黄眼
    for sx in (1.0, -1.0):
        mb.octa("#ffe070", (0.045, 0.04, 0.03), (0.15 * sx, 0.51, 0.02))


def build_crystal_golem(mb):
    """镜晶巨像：岩石躯体 + 肩背晶簇 + 胸口/头部晶核 + 巨拳"""
    # 腿 / 脚 / 骨盆
    for sx in (1.0, -1.0):
        mb.box("#323c58", (0.30, 0.50, 0.34), (0.25 * sx, 0.27, 0.0))
        mb.box("#242c42", (0.34, 0.14, 0.44), (0.25 * sx, 0.07, 0.05))
    mb.box("#3a4664", (0.62, 0.20, 0.40), (0.0, 0.60, 0.0))
    # 躯干 + 胸甲 + 胸口晶核
    mb.box("#3e4a68", (0.78, 0.66, 0.52), (0.0, 1.02, 0.0))
    mb.box("#4a5676", (0.52, 0.26, 0.08), (0.0, 1.10, 0.27))
    mb.octa("#bff4ff", (0.14, 0.18, 0.09), (0.0, 1.08, 0.30))
    # 肩背晶簇
    mb.octa("#7fe0f5", (0.13, 0.26, 0.13), (-0.46, 1.42, -0.04), (0.0, 0.0, 0.25))
    mb.octa("#a8f0ff", (0.09, 0.18, 0.09), (-0.58, 1.32, 0.02), (0.0, 0.0, 0.45))
    mb.octa("#7fe0f5", (0.12, 0.22, 0.12), (0.47, 1.40, -0.02), (0.0, 0.0, -0.30))
    mb.octa("#a8f0ff", (0.08, 0.16, 0.08), (0.58, 1.30, 0.0), (0.0, 0.0, -0.50))
    mb.octa("#8fe8ff", (0.10, 0.24, 0.10), (0.0, 1.38, -0.26), (-0.30, 0.0, 0.0))
    for sx in (1.0, -1.0):
        mb.octa("#6fd6ee", (0.08, 0.18, 0.08), (0.20 * sx, 1.30, -0.24), (-0.25, 0.0, 0.15 * sx))
    # 头 / 眉脊 / 发光眼 / 头冠晶簇
    mb.box("#4a5676", (0.34, 0.28, 0.32), (0.0, 1.56, 0.06))
    mb.box("#323c58", (0.36, 0.07, 0.10), (0.0, 1.63, 0.20))
    for sx in (1.0, -1.0):
        mb.octa("#bff4ff", (0.05, 0.035, 0.03), (0.10 * sx, 1.56, 0.225))
    mb.cone("#7fe0f5", 0.09, 0.0, 0.26, (0.0, 1.82, 0.0), segs=5)
    for sx in (1.0, -1.0):
        mb.cone("#a8f0ff", 0.06, 0.0, 0.18, (0.16 * sx, 1.76, 0.0), (0.0, 0.0, -0.30 * sx), segs=5)
    # 双臂：肩石 → 上臂 → 前臂 → 巨拳 + 指节晶刺
    for sx in (1.0, -1.0):
        mb.octa("#3a4664", (0.22, 0.20, 0.22), (0.50 * sx, 1.20, 0.02))
        mb.beam("#3e4a68", (0.52 * sx, 1.16, 0.02), (0.66 * sx, 0.86, 0.10), 0.24, 0.24)
        mb.beam("#323c58", (0.66 * sx, 0.86, 0.10), (0.70 * sx, 0.50, 0.24), 0.28, 0.28)
        mb.box("#2c3650", (0.34, 0.30, 0.34), (0.70 * sx, 0.34, 0.28))
        for kx in (-0.08, 0.08):
            mb.octa("#8fe8ff", (0.05, 0.085, 0.05), ((0.70 + kx) * sx, 0.48, 0.43), (0.0, 0.0, 0.10 * sx))


BUILDERS = [
    ("mirror_wisp", build_mirror_wisp),
    ("glass_spider", build_glass_spider),
    ("echo_bat", build_echo_bat),
    ("reflect_mage", build_reflect_mage),
    ("shard_knight", build_shard_knight),
    ("mirror_priest", build_mirror_priest),
    ("mimic_chest", build_mimic_chest),
    ("crystal_golem", build_crystal_golem),
]


# ------------------------------------------------------------------ GLB 编码

def srgb_to_linear(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hexlin(h):
    h = h.lstrip("#")
    return [round(srgb_to_linear(int(h[i:i + 2], 16)), 5) for i in (0, 2, 4)]


def build_glb(name, mb):
    """把 MeshBuilder 编码为 glTF 2.0 二进制（.glb）：单节点、单网格、多材质 primitive"""
    if not mb.order:
        raise ValueError("empty mesh: " + name)
    bin_parts = []
    offset = 0
    accessors = []
    buffer_views = []
    gl_prims = []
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

    for ci, color in enumerate(mb.order):
        lin = hexlin(color)
        mat = {
            "name": color.lstrip("#"),
            "doubleSided": True,
            "pbrMetallicRoughness": {
                "baseColorFactor": lin + [1.0],
                "metallicFactor": 0.0,
                "roughnessFactor": 0.85,
            },
        }
        if color in EMISSIVE:
            fac = EMISSIVE[color]
            mat["emissiveFactor"] = [round(min(1.0, c * fac), 5) for c in lin]
        gl_mats.append(mat)

        bk = mb.parts[color]
        pos = bk["pos"]
        nrm = bk["nrm"]
        idx = bk["idx"]
        pos_bytes = b"".join(struct.pack("<3f", *v) for v in pos)
        nrm_bytes = b"".join(struct.pack("<3f", *v) for v in nrm)
        idx_bytes = b"".join(struct.pack("<H", i) for i in idx)
        v_pos = add_view(pos_bytes, 34962)
        v_nrm = add_view(nrm_bytes, 34962)
        v_idx = add_view(idx_bytes, 34963)
        xs = [v[0] for v in pos]
        ys = [v[1] for v in pos]
        zs = [v[2] for v in pos]
        a_pos = len(accessors)
        accessors.append({"bufferView": v_pos, "componentType": 5126, "count": len(pos), "type": "VEC3",
                          "min": [round(min(xs), 5), round(min(ys), 5), round(min(zs), 5)],
                          "max": [round(max(xs), 5), round(max(ys), 5), round(max(zs), 5)]})
        a_nrm = len(accessors)
        accessors.append({"bufferView": v_nrm, "componentType": 5126, "count": len(nrm), "type": "VEC3"})
        a_idx = len(accessors)
        accessors.append({"bufferView": v_idx, "componentType": 5123, "count": len(idx), "type": "SCALAR"})
        gl_prims.append({
            "attributes": {"POSITION": a_pos, "NORMAL": a_nrm},
            "indices": a_idx,
            "material": ci,
        })

    gltf = {
        "asset": {"version": "2.0", "generator": "pojie-shijie monster ext generator"},
        "scene": 0,
        "scenes": [{"name": "Scene", "nodes": [0]}],
        "nodes": [{"mesh": 0, "name": name}],
        "materials": gl_mats,
        "meshes": [{"name": name, "primitives": gl_prims}],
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


def verify_glb(name, data):
    """校验 GLB 头 / 两个 chunk / glTF JSON，并打印包围盒与面数"""
    if len(data) < 28:
        raise ValueError("%s: file too small" % name)
    magic, version, total = struct.unpack("<4sII", data[:12])
    if magic != b"glTF" or version != 2 or total != len(data):
        raise ValueError("%s: bad GLB header" % name)
    jlen, jtype = struct.unpack("<II", data[12:20])
    if jtype != 0x4E4F534A:
        raise ValueError("%s: bad JSON chunk type" % name)
    gltf = json.loads(data[20:20 + jlen])
    blen, btype = struct.unpack("<II", data[20 + jlen:28 + jlen])
    if btype != 0x004E4942 or blen != len(data) - 28 - jlen:
        raise ValueError("%s: bad BIN chunk" % name)
    if gltf["buffers"][0]["byteLength"] != blen:
        raise ValueError("%s: buffer byteLength mismatch" % name)
    acc = gltf["accessors"]
    mn = [1e9, 1e9, 1e9]
    mx = [-1e9, -1e9, -1e9]
    tris = 0
    verts = 0
    for prim in gltf["meshes"][0]["primitives"]:
        pa = acc[prim["attributes"]["POSITION"]]
        ia = acc[prim["indices"]]
        verts += pa["count"]
        tris += ia["count"] // 3
        if pa["count"] == 0 or ia["count"] == 0 or ia["count"] % 3 != 0:
            raise ValueError("%s: empty or bad primitive" % name)
        for k in range(3):
            mn[k] = min(mn[k], pa["min"][k])
            mx[k] = max(mx[k], pa["max"][k])
    if mn[1] < -0.02:
        raise ValueError("%s: geometry below ground (min y=%.3f)" % (name, mn[1]))
    if mx[1] > 2.3:
        raise ValueError("%s: model too tall (max y=%.3f)" % (name, mx[1]))
    print("WROTE %-14s %6d bytes  tris=%3d verts=%4d mats=%2d  bounds x[%.2f,%.2f] y[%.2f,%.2f] z[%.2f,%.2f]" % (
        name, len(data), tris, verts, len(gltf["materials"]),
        mn[0], mx[0], mn[1], mx[1], mn[2], mx[2]))


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, builder in BUILDERS:
        mb = MeshBuilder()
        builder(mb)
        data = build_glb(name, mb)
        path = os.path.join(OUT, name + ".glb")
        with open(path, "wb") as f:
            f.write(data)
        verify_glb(name, data)


if __name__ == "__main__":
    main()
