# -*- coding: utf-8 -*-
"""dgeokit.py — 迷宫/道具 Blender 程序化低模构建工具（v2.5）
所有坐标：Blender X=右、Y=纵深（-Y 为正面，导出 glTF 后为 +Z）、Z=上。
只在 Blender 无界面环境（blender-mcp 桥接）里使用；不依赖 Godot。
"""
import bpy
import math
import os
from mathutils import Vector, Euler, Matrix

TAU = math.pi * 2.0


# ------------------------------------------------------------------ 颜色工具
def s2l(v):
    """sRGB 通道 -> 线性。"""
    if v <= 0.04045:
        return v / 12.92
    return ((v + 0.055) / 1.055) ** 2.4


def col_lin(c):
    return (s2l(float(c[0])), s2l(float(c[1])), s2l(float(c[2])), 1.0)


def mix(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)


def lighten(c, t):
    return mix(c, (1.0, 1.0, 1.0), t)


def darken(c, t):
    return mix(c, (0.0, 0.0, 0.0), t)


def clampc(c):
    return (max(0.0, min(1.0, c[0])), max(0.0, min(1.0, c[1])), max(0.0, min(1.0, c[2])))


# ------------------------------------------------------------------ 材质
def _find_node(nt, ntype):
    for n in nt.nodes:
        if n.type == ntype:
            return n
    return None


def make_material(name, d):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    # 注意：Blender 中文界面下节点名是「原理化 BSDF / 材质输出」，必须按类型查找
    bsdf = _find_node(nt, "BSDF_PRINCIPLED")
    out = _find_node(nt, "OUTPUT_MATERIAL")
    if out is None:
        out = nt.nodes.new("ShaderNodeOutputMaterial")
    if bsdf is None:
        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        nt.links.new(bsdf.outputs[0], out.inputs[0])
    bsdf.inputs["Base Color"].default_value = col_lin(d["color"])
    bsdf.inputs["Roughness"].default_value = float(d.get("rough", 0.75))
    bsdf.inputs["Metallic"].default_value = float(d.get("metal", 0.0))
    emit = d.get("emit")
    if emit is not None and float(d.get("emit_strength", 0.0)) > 0.0:
        if "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = col_lin(emit)
        elif "Emission" in bsdf.inputs:
            bsdf.inputs["Emission"].default_value = col_lin(emit)
        if "Emission Strength" in bsdf.inputs:
            bsdf.inputs["Emission Strength"].default_value = float(d["emit_strength"])
    mat.diffuse_color = col_lin(d["color"])
    return mat


# ------------------------------------------------------------------ Builder
class Builder:
    """把多个低模图元合并成单个网格（多材质槽）。"""

    def __init__(self, name):
        self.name = name
        self.verts = []
        self.faces = []
        self.fmat = []
        self.mat_order = []
        self.mat_defs = {}
        self.z_off = 0.0

    # ---- 材质登记
    def mat(self, key, color, rough=0.75, metal=0.0, emit=None, emit_strength=0.0):
        if key not in self.mat_defs:
            self.mat_defs[key] = {
                "color": clampc(color) if len(color) == 3 else color,
                "rough": rough,
                "metal": metal,
                "emit": clampc(emit) if emit is not None else None,
                "emit_strength": emit_strength,
            }
            self.mat_order.append(key)
        return key

    def _mi(self, key):
        return self.mat_order.index(key)

    def _face(self, idxs, key):
        self.faces.append(tuple(idxs))
        self.fmat.append(self._mi(key))

    def _push(self, pts, origin=(0.0, 0.0, 0.0), rot=(0.0, 0.0, 0.0)):
        """把局部点集旋转/平移到世界，返回起始索引。"""
        if rot != (0.0, 0.0, 0.0):
            m = Euler(rot, "XYZ").to_matrix()
            pts = [tuple(m @ Vector(p)) for p in pts]
        ox, oy, oz = origin
        oz += self.z_off
        base = len(self.verts)
        self.verts.extend([(p[0] + ox, p[1] + oy, p[2] + oz) for p in pts])
        return base

    # ---- 图元
    def box(self, cx, cy, cz, sx, sy, sz, mat, rot=(0.0, 0.0, 0.0)):
        hx, hy, hz = sx * 0.5, sy * 0.5, sz * 0.5
        p = [
            (-hx, -hy, -hz), (hx, -hy, -hz), (hx, hy, -hz), (-hx, hy, -hz),
            (-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz),
        ]
        b = self._push(p, (cx, cy, cz), rot)
        for f in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (2, 3, 7, 6), (3, 0, 4, 7), (1, 2, 6, 5)):
            self._face([b + i for i in f], mat)
        return b

    def beam(self, p0, p1, w, h, mat):
        """两点之间的方截面梁（可用于斜梁/绳/藤蔓/射线）。"""
        a = Vector(p0)
        b1 = Vector(p1)
        ax = b1 - a
        L = ax.length
        if L < 1e-6:
            return
        w_ = ax / L
        ref = Vector((0.0, 0.0, 1.0)) if abs(w_.z) < 0.9 else Vector((1.0, 0.0, 0.0))
        u = w_.cross(ref).normalized()
        v = w_.cross(u).normalized()
        hu, hv = w * 0.5, h * 0.5
        pts = []
        for base in (a, b1):
            pts.extend([
                tuple(base - u * hu - v * hv),
                tuple(base + u * hu - v * hv),
                tuple(base + u * hu + v * hv),
                tuple(base - u * hu + v * hv),
            ])
        bb = self._push(pts)
        for f in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (2, 3, 7, 6), (3, 0, 4, 7), (1, 2, 6, 5)):
            self._face([bb + i for i in f], mat)

    def prism(self, pts, z0, z1, mat, origin=(0.0, 0.0, 0.0), rot=(0.0, 0.0, 0.0),
              top=True, bottom=True, sides=True):
        """XY 平面凸多边形（从 +Z 看逆时针）沿 Z 拉伸。"""
        n = len(pts)
        p = [(x, y, z0) for x, y in pts] + [(x, y, z1) for x, y in pts]
        b = self._push(p, origin, rot)
        if top:
            for i in range(1, n - 1):
                self._face((b, b + i, b + i + 1), mat)
        if bottom:
            for i in range(1, n - 1):
                self._face((b + n, b + n + i + 1, b + n + i), mat)
        if sides:
            for i in range(n):
                j = (i + 1) % n
                self._face((b + i, b + j, b + n + j, b + n + i), mat)

    def extrude_y(self, pts_xz, y0, y1, mat, origin=(0.0, 0.0, 0.0), rot=(0.0, 0.0, 0.0),
                  front=True, back=True, sides=True):
        """XZ 平面凸多边形（从 -Y 看逆时针，法线朝 -Y）沿 Y 拉伸。"""
        n = len(pts_xz)
        p = [(x, y0, z) for x, z in pts_xz] + [(x, y1, z) for x, z in pts_xz]
        b = self._push(p, origin, rot)
        if front:
            for i in range(1, n - 1):
                self._face((b, b + i, b + i + 1), mat)
        if back:
            for i in range(1, n - 1):
                self._face((b + n, b + n + i + 1, b + n + i), mat)
        if sides:
            for i in range(n):
                j = (i + 1) % n
                self._face((b + j, b + i, b + n + i, b + n + j), mat)

    def cone(self, cx, cy, z0, z1, r0, r1, n, mat, rot=0.0, cap_top=True, cap_bot=True,
             origin=(0.0, 0.0, 0.0), rot3=(0.0, 0.0, 0.0)):
        """竖直圆台/圆锥：底 z0 半径 r0，顶 z1 半径 r1（可为 0）。"""
        pts = []
        ring0 = []
        ring1 = []
        for i in range(n):
            a = rot + TAU * i / n
            ca, sa = math.cos(a), math.sin(a)
            if r0 > 1e-5:
                ring0.append(len(pts))
                pts.append((cx + ca * r0, cy + sa * r0, z0))
            if r1 > 1e-5:
                ring1.append(len(pts))
                pts.append((cx + ca * r1, cy + sa * r1, z1))
        c0 = None
        c1 = None
        if r0 <= 1e-5:
            c0 = len(pts)
            pts.append((cx, cy, z0))
        if r1 <= 1e-5:
            c1 = len(pts)
            pts.append((cx, cy, z1))
        ct = cb = None
        if cap_top and r1 > 1e-5:
            ct = len(pts)
            pts.append((cx, cy, z1))
        if cap_bot and r0 > 1e-5:
            cb = len(pts)
            pts.append((cx, cy, z0))
        b = self._push(pts, origin, rot3)
        for i in range(n):
            j = (i + 1) % n
            if r0 > 1e-5 and r1 > 1e-5:
                self._face((b + ring0[i], b + ring0[j], b + ring1[j], b + ring1[i]), mat)
            elif r0 > 1e-5:
                self._face((b + ring0[i], b + ring0[j], b + c1), mat)
            elif r1 > 1e-5:
                self._face((b + c0, b + ring1[j], b + ring1[i]), mat)
            if ct is not None:
                self._face((b + ct, b + ring1[i], b + ring1[j]), mat)
            if cb is not None:
                self._face((b + cb, b + ring0[j], b + ring0[i]), mat)

    def disk_z(self, cx, cy, z, r, n, mat, up=True, rot=0.0):
        pts = [(cx, cy, z)] + [(cx + math.cos(rot + TAU * i / n) * r, cy + math.sin(rot + TAU * i / n) * r, z) for i in range(n)]
        b = self._push(pts)
        for i in range(n):
            j = (i + 1) % n
            if up:
                self._face((b, b + 1 + i, b + 1 + j), mat)
            else:
                self._face((b, b + 1 + j, b + 1 + i), mat)

    def ring_xy(self, cx, cy, z0, z1, r_in, r_out, n, mat, a0=0.0, a1=None, rot=0.0,
                skip_bottom=True, skip_inner=False, skip_outer=False):
        """XY 平面环形（扇区）沿 Z 拉伸。"""
        if a1 is None:
            a1 = a0 + TAU
        full = abs((a1 - a0) - TAU) < 1e-4
        segs = n if full else n
        pts = []
        for i in range(segs + (0 if full else 1)):
            a = rot + a0 + (a1 - a0) * i / segs
            ca, sa = math.cos(a), math.sin(a)
            pts.append((cx + ca * r_in, cy + sa * r_in))
            pts.append((cx + ca * r_out, cy + sa * r_out))
        # pts[2*i] = inner_i, pts[2*i+1] = outer_i
        m = segs + (0 if full else 1)
        allp = [(x, y, z0) for x, y in pts] + [(x, y, z1) for x, y in pts]
        b = self._push(allp)
        top = m * 2
        count = segs
        for i in range(count):
            j = (i + 1) % m if full else i + 1
            i0, o0 = 2 * i, 2 * i + 1
            i1, o1 = 2 * j, 2 * j + 1
            # 顶面（z1）
            self._face((b + top + i0, b + top + o0, b + top + o1, b + top + i1), mat)
            if not skip_bottom:
                self._face((b + i0, b + i1, b + o1, b + o0), mat)
            if not skip_outer:
                self._face((b + o0, b + top + o0, b + top + o1, b + o1), mat)
            if not skip_inner:
                self._face((b + i0, b + i1, b + top + i1, b + top + i0), mat)
        if not full:
            # 端盖（a0 朝 -切向；a1 朝 +切向）
            i0, o0 = 0, 1
            i1, o1 = 2 * count, 2 * count + 1
            self._face((b + i0, b + o0, b + top + o0, b + top + i0), mat)
            self._face((b + i1, b + top + i1, b + top + o1, b + o1), mat)

    def ring_xz(self, cx, cz, y0, y1, r_in, r_out, n, mat, a0=0.0, a1=None, rot=0.0,
                skip_end_caps=True):
        """XZ 平面环形（可扇形）沿 Y 拉伸；正面（法线 -Y）在 y0。a 从 +X 朝 +Z 逆时针。"""
        if a1 is None:
            a1 = a0 + TAU
        full = abs((a1 - a0) - TAU) < 1e-4
        segs = n
        cnt = segs + (0 if full else 1)
        pts = []
        for i in range(cnt):
            a = rot + a0 + (a1 - a0) * i / segs
            ca, sa = math.cos(a), math.sin(a)
            pts.append((cx + ca * r_in, cz + sa * r_in))
            pts.append((cx + ca * r_out, cz + sa * r_out))
        allp = [(x, y0, z) for x, z in pts] + [(x, y1, z) for x, z in pts]
        b = self._push(allp)
        half = len(pts)
        for i in range(segs):
            j = (i + 1) % cnt if full else i + 1
            i0, o0 = 2 * i, 2 * i + 1
            i1, o1 = 2 * j, 2 * j + 1
            # front (y0): normal -Y
            self._face((b + i0, b + o0, b + o1, b + i1), mat)
            # back (y1): normal +Y
            self._face((b + half + i0, b + half + i1, b + half + o1, b + half + o0), mat)
            # outer wall
            self._face((b + o0, b + half + o0, b + half + o1, b + o1), mat)
            # inner wall
            self._face((b + i0, b + i1, b + half + i1, b + half + i0), mat)
        if not full and not skip_end_caps:
            i0, o0 = 0, 1
            i1, o1 = 2 * segs, 2 * segs + 1
            # 端面位于 a0 / a1，沿径向
            self._face((b + i0, b + half + i0, b + half + o0, b + o0), mat)
            self._face((b + i1, b + o1, b + half + o1, b + half + i1), mat)

    def shard(self, base, tip, r, sides, mat, waist=0.58, waist_k=0.72, rot=0.0, base_cap=True):
        """任意朝向的晶柱/尖刺：底部 n 边形 -> 腰部 n 边形 -> 尖端。"""
        a = Vector(base)
        t = Vector(tip)
        ax = t - a
        L = ax.length
        if L < 1e-6:
            return
        w = ax / L
        ref = Vector((0.0, 0.0, 1.0)) if abs(w.z) < 0.92 else Vector((1.0, 0.0, 0.0))
        u = w.cross(ref).normalized()
        v = w.cross(u).normalized()
        pts = []
        r0 = r
        r1 = max(0.005, r * waist_k)
        for i in range(sides):
            ang = rot + TAU * i / sides
            d = u * math.cos(ang) + v * math.sin(ang)
            pts.append(tuple(a + d * r0))
        for i in range(sides):
            ang = rot + TAU * i / sides
            d = u * math.cos(ang) + v * math.sin(ang)
            pts.append(tuple(a + w * (L * waist) + d * r1))
        apex = len(pts)
        pts.append(tuple(t))
        b = self._push(pts)
        for i in range(sides):
            j = (i + 1) % sides
            self._face((b + i, b + j, b + sides + j, b + sides + i), mat)
            self._face((b + sides + i, b + sides + j, b + apex), mat)
        if base_cap:
            # 底盖（法线 -w）：中心点
            c = len(self.verts)
            self.verts.append(tuple(a))
            for i in range(sides):
                j = (i + 1) % sides
                self._face((c, b + j, b + i), mat)

    def ellipsoid(self, cx, cy, cz, rx, ry, rz, mat, seg=6, rings=3, rot=(0.0, 0.0, 0.0)):
        """低模椭球：rings=3 -> 24 面(6 边)；rings=4 -> 48 面(8 边)。"""
        pts = []
        # 顶极
        pts.append((0.0, 0.0, rz))
        ring_start = []
        for r in range(1, rings):
            phi = math.pi * r / rings  # 从顶极往下
            z = math.cos(phi) * rz
            rr = math.sin(phi)
            ring_start.append(len(pts))
            for i in range(seg):
                ang = TAU * i / seg
                pts.append((math.cos(ang) * rr * rx, math.sin(ang) * rr * ry, z))
        bot = len(pts)
        pts.append((0.0, 0.0, -rz))
        b = self._push(pts, (cx, cy, cz), rot)
        # 顶
        rs = ring_start[0]
        for i in range(seg):
            j = (i + 1) % seg
            self._face((b, b + rs + i, b + rs + j), mat)
        # 中带
        for r in range(len(ring_start) - 1):
            r0 = ring_start[r]
            r1 = ring_start[r + 1]
            for i in range(seg):
                j = (i + 1) % seg
                self._face((b + r0 + i, b + r1 + i, b + r1 + j, b + r0 + j), mat)
        # 底
        rl = ring_start[-1]
        for i in range(seg):
            j = (i + 1) % seg
            self._face((b + bot, b + rl + j, b + rl + i), mat)

    def pyramid(self, base_center, base_u, base_v, height_tip, mat, base_cap=False):
        """四棱锥：base_center + 基点 u/v（半向量），tip = base_center + height_tip。"""
        c = Vector(base_center)
        u = Vector(base_u)
        v = Vector(base_v)
        tip = c + Vector(height_tip)
        pts = [tuple(c - u - v), tuple(c + u - v), tuple(c + u + v), tuple(c - u + v), tuple(tip)]
        b = self._push(pts)
        for i in range(4):
            j = (i + 1) % 4
            self._face((b + i, b + j, b + 4), mat)
        if base_cap:
            self._face((b + 0, b + 3, b + 2, b + 1), mat)


# ------------------------------------------------------------------ 场景清理 / 导出
def clean_scene():
    """MCP 沙箱禁止 read_factory_settings/read_homefile，这里手动清空场景数据。"""
    for o in list(bpy.data.objects):
        try:
            bpy.data.objects.remove(o, do_unlink=True)
        except Exception:
            pass
    for coll in list(bpy.data.meshes):
        try:
            bpy.data.meshes.remove(coll)
        except Exception:
            pass
    for m in list(bpy.data.materials):
        try:
            bpy.data.materials.remove(m)
        except Exception:
            pass
    for cam in list(bpy.data.cameras):
        try:
            bpy.data.cameras.remove(cam)
        except Exception:
            pass
    for li in list(bpy.data.lights):
        try:
            bpy.data.lights.remove(li)
        except Exception:
            pass
    for w in list(bpy.data.worlds):
        try:
            bpy.data.worlds.remove(w)
        except Exception:
            pass
    for sc in list(bpy.data.scenes):
        for c in list(sc.collection.objects):
            try:
                sc.collection.objects.unlink(c)
            except Exception:
                pass


def export_builder(b, out_path):
    """把 Builder 导出为单网格 GLB，返回统计。"""
    clean_scene()
    used = []
    for mi in b.fmat:
        if mi not in used:
            used.append(mi)
    used.sort()
    remap = {old: new for new, old in enumerate(used)}
    mats = [make_material(b.mat_order[k], b.mat_defs[b.mat_order[k]]) for k in used]
    mesh = bpy.data.meshes.new(b.name + "_mesh")
    mesh.from_pydata(b.verts, [], b.faces)
    for m in mats:
        mesh.materials.append(m)
    mesh.update()
    if len(mesh.polygons) != len(b.fmat):
        raise RuntimeError("polygon count mismatch: %d vs %d" % (len(mesh.polygons), len(b.fmat)))
    for p, mi in zip(mesh.polygons, b.fmat):
        p.material_index = remap[mi]
        p.use_smooth = False
    obj = bpy.data.objects.new(b.name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_cameras=False,
        export_lights=False,
    )
    tris = sum(len(p.vertices) - 2 for p in mesh.polygons)
    size = os.path.getsize(out_path) if os.path.exists(out_path) else 0
    return {
        "name": b.name,
        "path": out_path,
        "tris": tris,
        "verts": len(mesh.vertices),
        "mats": len(used),
        "bytes": size,
    }


def box_bounds(verts):
    xs = [v[0] for v in verts]
    ys = [v[1] for v in verts]
    zs = [v[2] for v in verts]
    return (min(xs), max(xs), min(ys), max(ys), min(zs), max(zs))


def asset_stats(b):
    bb = box_bounds(b.verts)
    return {
        "name": b.name,
        "tris": sum(len(f) - 2 for f in b.faces),
        "verts": len(b.verts),
        "mats": len(b.mat_order),
        "bounds_blender": [round(x, 3) for x in bb],
    }
