"""ปั้นโมเดลทั้งหมดของเกมด้วย Blender แล้ว export เป็น assets/models/*.glb

วิธีใช้:  blender -b -P tools/blender/build_models.py            (ทุกตัว)
         blender -b -P tools/blender/build_models.py -- bed car  (เฉพาะบางตัว)
         หรือ `pip install bpy` แล้ว python tools/blender/build_models.py [ชื่อ ...]

- พิกัดในไฟล์นี้ใช้แบบ Godot: x = ขวา · y = ขึ้น · z = เข้าหากล้อง · หน่วยเมตร · ฐานอยู่ที่ y = 0
- โมเดลหนึ่งตัว = mesh เดียว (วาดเร็วบนมือถือ) สีเก็บใน vertex color (ค่า sRGB) ชนิดผิวเก็บใน UV.x
  แล้ว assets/shaders/model.gdshader เป็นตัวลงแสงและลาย
"""
import math
import os
import random
import sys

import bpy   # ต้อง import ก่อน bmesh เมื่อใช้แบบ pip install bpy
import bmesh
from mathutils import Euler, Matrix, Vector, noise

STD, PAINT, LEAF, GLOW, GLASS, WOOD, PAINT2 = range(7)
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models")
MODELS = {}


def model(fn):
    MODELS[fn.__name__] = fn
    return fn


def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def shade(h, k):
    return tuple(max(0.0, min(1.0, c * k)) for c in (rgb(h) if isinstance(h, str) else h))


def to_b(p):
    return Vector((p[0], -p[2], p[1]))


class Mdl:
    def __init__(self, seed=1):
        self.bm = bmesh.new()
        self.col = self.bm.loops.layers.float_color.new("Col")
        self.uv = self.bm.loops.layers.uv.new("UVMap")
        self.rng = random.Random(seed)

    def _take(self, tmp, mat, col, kind, smooth, jit=0.0):
        """ย้าย bmesh ชั่วคราวเข้าโมเดล พร้อมลงสีและชนิดผิว"""
        c = rgb(col) if isinstance(col, str) else col
        k = 1.0 + self.rng.uniform(-jit, jit)
        c = tuple(min(1.0, v * k) for v in c)
        vm = {v: self.bm.verts.new(mat @ v.co) for v in tmp.verts}
        flip = mat.determinant() < 0
        for f in tmp.faces:
            vs = [vm[v] for v in f.verts]
            nf = self.bm.faces.new(reversed(vs) if flip else vs)
            nf.smooth = smooth
            for l in nf.loops:
                l[self.col] = (*c, 1.0)
                l[self.uv].uv = (kind / 10.0, 0.5)
        tmp.free()

    @staticmethod
    def _mat(pos, rot):
        # rot = องศารอบแกน x, y, z ของเกม
        e = Euler((math.radians(rot[0]), math.radians(-rot[2]), math.radians(rot[1])), "XYZ")
        return Matrix.Translation(to_b(pos)) @ e.to_matrix().to_4x4()

    def box(self, pos, size, col, kind=STD, bev=0.02, rot=(0, 0, 0), jit=0.0, taper=1.0):
        """กล่องลบมุม · taper = ย่อด้านบน"""
        t = bmesh.new()
        bmesh.ops.create_cube(t, size=1.0)
        for v in t.verts:
            k = taper if v.co.z > 0 else 1.0
            v.co = Vector((v.co.x * size[0] * k, v.co.y * size[2] * k, v.co.z * size[1]))
        b = min(bev, min(size) * 0.3)
        if b > 0.003:
            bmesh.ops.bevel(t, geom=t.edges[:], offset=b, segments=1, affect="EDGES")
        self._take(t, self._mat(pos, rot), col, kind, False, jit)
        return self

    def cyl(self, a, b, r0, r1, col, kind=STD, seg=8, smooth=True, cap=True):
        """ทรงกระบอก/กรวยจากจุด a ไป b"""
        A, B = to_b(a), to_b(b)
        d = B - A
        t = bmesh.new()
        bmesh.ops.create_cone(t, cap_ends=cap, segments=seg, radius1=r0, radius2=max(r1, 0.0005), depth=d.length)
        m = Matrix.Translation((A + B) / 2) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
        self._take(t, m, col, kind, smooth and seg > 6)
        return self

    def tube(self, pts, r, col, kind=STD, seg=6):
        for a, b in zip(pts, pts[1:]):
            self.cyl(a, b, r, r, col, kind, seg)
        return self

    def ball(self, pos, rad, col, kind=STD, sub=2, lump=0.0, smooth=True, squash=0.0):
        t = bmesh.new()
        bmesh.ops.create_icosphere(t, subdivisions=sub, radius=1.0)
        off = Vector((self.rng.uniform(0, 50),) * 3)
        for v in t.verts:
            k = 1.0 + (noise.noise(v.co * 1.6 + off) * lump if lump else 0.0)
            z = v.co.z
            if squash and z < 0:
                z *= 1.0 - squash
            v.co = Vector((v.co.x * rad[0] * k, v.co.y * rad[2] * k, z * rad[1] * k))
        self._take(t, self._mat(pos, (0, 0, 0)), col, kind, smooth)
        return self

    def slab(self, prof, z0, z1, col, kind=STD, bev=0.0, axis="z", smooth=False):
        """ดึงรูปทรง 2 มิติ [(x, y), ...] ให้หนาจาก z0 ถึง z1 (axis='x' = รูปอยู่ในระนาบ z,y)"""
        t = bmesh.new()

        def P(u, v, w):
            return to_b((u, v, w) if axis == "z" else (w, v, u))
        a = [t.verts.new(P(u, v, z0)) for u, v in prof]
        b = [t.verts.new(P(u, v, z1)) for u, v in prof]
        n = len(prof)
        t.faces.new(a)
        t.faces.new(b[::-1])
        for i in range(n):
            t.faces.new((a[i], b[i], b[(i + 1) % n], a[(i + 1) % n]))
        bmesh.ops.recalc_face_normals(t, faces=t.faces[:])
        if bev:
            bmesh.ops.bevel(t, geom=t.edges[:], offset=bev, segments=1, affect="EDGES")
        self._take(t, Matrix.Identity(4), col, kind, smooth)
        return self

    def strip(self, pts, widths, col, kind=STD, side=(0, 0, 1), fold=0.0):
        """แถบแบนตามเส้น (ใบกล้วย ใบมะพร้าว ผ้า) · fold = พับกลางใบ"""
        t = bmesh.new()
        s = Vector(side)
        rows = []
        for p, w in zip(pts, widths):
            c = Vector(p)
            rows.append([t.verts.new(to_b(c - s * w)), t.verts.new(to_b(c + Vector((0, fold * w, 0)))), t.verts.new(to_b(c + s * w))])
        for r0, r1 in zip(rows, rows[1:]):
            for i in (0, 1):
                t.faces.new((r0[i], r0[i + 1], r1[i + 1], r1[i]))
        self._take(t, Matrix.Identity(4), col, kind, False)
        return self

    def lathe(self, prof, col, pos=(0, 0, 0), seg=12, kind=STD):
        """หมุนโปรไฟล์ [(รัศมี, สูง), ...] เป็นโอ่ง/กระถาง"""
        for (r0, y0), (r1, y1) in zip(prof, prof[1:]):
            if abs(y0 - y1) < 1e-4:
                y1 += 1e-3
            self.cyl((pos[0], pos[1] + y0, pos[2]), (pos[0], pos[1] + y1, pos[2]), r0, r1, col, kind, seg, cap=False)
        r, y = prof[-1]
        self.cyl((pos[0], pos[1] + y, pos[2]), (pos[0], pos[1] + y + 0.004, pos[2]), r, r, shade(col, 0.55), kind, seg)
        return self

    def turn(self, prof, col, seg=20, kind=STD):
        """หมุนโปรไฟล์แบบเปิดปาก (จาน ชาม กระทะ): ไล่จากก้นด้านนอกขึ้นไปขอบ แล้วลงด้านใน ผิวหันถูกด้านทั้งนอกและใน"""
        t = bmesh.new()
        rows = [[t.verts.new(to_b((math.cos(i * math.tau / seg) * r, y, math.sin(i * math.tau / seg) * r))) for i in range(seg)] for r, y in prof]
        for a, b in zip(rows, rows[1:]):
            for i in range(seg):
                j = (i + 1) % seg
                t.faces.new((a[i], b[i], b[j], a[j]))
        self._take(t, Matrix.Identity(4), col, kind, False)
        return self

    def save(self, name):
        me = bpy.data.meshes.new(name)
        self.bm.to_mesh(me)
        me.color_attributes.active_color = me.color_attributes["Col"]
        me.color_attributes.render_color_index = 0
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", use_selection=True,
                                  export_yup=True, export_materials="NONE", export_vertex_color="ACTIVE",
                                  export_animations=False, export_apply=False)
        n = len(me.polygons)
        bpy.data.objects.remove(ob)
        return n


# ============================================================ ธรรมชาติ
BARK, BARK_D = "#8a5f42", "#6b4732"


def _tree(m, g, blobs, h=1.75):
    m.cyl((0, 0, 0), (0.05, h * 0.55, 0), 0.19, 0.13, BARK, WOOD, 8)
    m.cyl((0.05, h * 0.55, 0), (0, h + 0.4, 0), 0.13, 0.08, BARK, WOOD, 8)
    for a in range(5):
        t = a * 1.257 + 0.3
        m.cyl((math.cos(t) * 0.12, 0.12, math.sin(t) * 0.12), (math.cos(t) * 0.36, -0.02, math.sin(t) * 0.36), 0.08, 0.03, BARK_D, WOOD, 6)
    m.cyl((0.04, h * 0.6, 0), (0.6, h + 0.25, 0.1), 0.07, 0.04, BARK, WOOD, 6)
    m.cyl((0.04, h * 0.7, 0), (-0.6, h + 0.3, -0.05), 0.07, 0.04, BARK, WOOD, 6)
    for (x, y, z, r, k) in blobs:
        m.ball((x, y, z), (r, r * 0.82, r * 0.9), shade(g, k), LEAF, 3, 0.35, squash=0.25)


@model
def tree_a(m):
    _tree(m, "#62b356", [(0, 2.55, 0, 0.95, 1.0), (-0.72, 2.2, 0.1, 0.62, 0.9), (0.74, 2.25, 0.05, 0.64, 0.92), (0.05, 3.25, 0, 0.62, 1.12),
                         (-0.4, 2.85, 0.35, 0.55, 1.08), (0.45, 2.8, 0.35, 0.5, 1.05), (0, 2.05, 0.35, 0.55, 0.82)])


@model
def tree_b(m):
    _tree(m, "#4b9f6a", [(0, 2.4, 0, 0.88, 0.95), (0, 3.05, 0, 0.72, 1.05), (0, 3.6, 0, 0.46, 1.15), (-0.6, 2.1, 0.15, 0.55, 0.86),
                         (0.62, 2.12, 0.12, 0.56, 0.9), (0.3, 2.7, 0.4, 0.45, 1.05)], 1.6)


@model
def tree_c(m):   # ต้นคูน: พุ่มเขียวอ่อน + ช่อดอกเหลืองห้อย
    _tree(m, "#86c254", [(0, 2.5, 0, 0.9, 1.0), (-0.75, 2.45, 0, 0.6, 0.94), (0.78, 2.4, 0, 0.6, 0.94), (0.1, 3.05, 0, 0.62, 1.1), (-0.35, 2.75, 0.4, 0.5, 1.06)])
    for x, y, z in [(-0.95, 2.1, 0.35), (-0.5, 1.95, 0.6), (0.1, 2.0, 0.75), (0.6, 1.9, 0.55), (1.0, 2.05, 0.3), (-0.15, 2.5, 0.85), (0.5, 2.55, 0.7)]:
        for i in range(4):
            m.ball((x, y - i * 0.13, z), (0.11 - i * 0.018,) * 3, "#ffd648", STD, 1, smooth=False)


@model
def palm(m):
    pts = [(0.0, 0, 0), (0.05, 0.9, 0), (0.16, 1.9, 0), (0.22, 2.9, 0), (0.2, 3.7, 0)]
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        m.cyl(a, b, 0.17 - i * 0.02, 0.15 - i * 0.02, "#a68560", WOOD, 8)
    for i in range(13):
        k = i / 13 * 4
        a, b = pts[min(int(k), 3)], pts[min(int(k), 3) + 1]
        f = k - int(k)
        p = [a[j] + (b[j] - a[j]) * f for j in range(3)]
        m.cyl(p, (p[0], p[1] + 0.05, p[2]), 0.185 - k * 0.018, 0.17 - k * 0.018, "#7d6044", WOOD, 8)
    for i in range(11):
        t = i * math.tau / 11 + 0.2
        L = 1.35 + 0.2 * (i % 3)
        up = 0.55 - 0.28 * (i % 3)
        q = [(0.2 + math.cos(t) * L * s, 3.72 + up * math.sin(s * 2.2) - 1.0 * s * s * s, math.sin(t) * L * s) for s in (0, 0.25, 0.5, 0.75, 1.0)]
        m.strip(q, (0.05, 0.24, 0.27, 0.19, 0.02), shade("#52ab58", 0.88 + 0.08 * (i % 4)), STD, (-math.sin(t), 0, math.cos(t)), 0.5)
    for i in range(5):
        t = i * 1.257
        m.ball((0.2 + math.cos(t) * 0.17, 3.56, math.sin(t) * 0.17), (0.12, 0.13, 0.12), "#8bb04a", STD, 1)


@model
def banana(m):
    m.cyl((0, 0, 0), (0.03, 1.15, 0), 0.13, 0.08, "#93ad60", WOOD, 8)
    for i in range(8):
        t = i * math.tau / 8 + 0.35
        L = 0.95 + 0.14 * (i % 2)
        up = 1.15 + 0.35 * ((i * 3) % 4) / 3
        q = [(0.03 + math.cos(t) * L * s, 1.05 + up * math.sin(s * 1.9) * 0.75 - 0.35 * s * s, math.sin(t) * L * s * 0.9) for s in (0, 0.2, 0.45, 0.7, 0.9, 1.0)]
        m.strip(q, (0.03, 0.15, 0.22, 0.2, 0.11, 0.01), shade("#63b851", 0.86 + 0.1 * (i % 3)), STD, (-math.sin(t), 0, math.cos(t)), 0.35)
    m.tube([(0.03, 1.1, 0.05), (0.22, 1.2, 0.26), (0.26, 0.95, 0.34)], 0.02, "#7b9a4a")
    for i in range(6):
        t = i * 1.047
        m.ball((0.26 + math.cos(t) * 0.07, 0.96 - 0.05 * (i % 2), 0.34 + math.sin(t) * 0.07), (0.035, 0.1, 0.035), "#e7d44e", STD, 1)
    m.ball((0.26, 0.74, 0.34), (0.07, 0.12, 0.07), "#8f3b5c", STD, 1)


@model
def bush(m):
    for x, y, z, r, k in [(-0.42, 0.2, 0, 0.32, 0.92), (0, 0.28, 0, 0.42, 1.05), (0.42, 0.2, 0.02, 0.32, 0.95), (0.18, 0.2, 0.2, 0.28, 1.1), (-0.2, 0.18, 0.2, 0.26, 1.0)]:
        m.ball((x, y, z), (r, r * 0.85, r * 0.8), shade("#5cb054", k), LEAF, 3, 0.3, squash=0.4)
    for x, y, z, c in [(-0.4, 0.42, 0.2, "#ff8fb0"), (-0.1, 0.5, 0.26, "#fff2f6"), (0.25, 0.42, 0.34, "#ff8fb0"), (0.5, 0.36, 0.2, "#ffd95a"), (0.02, 0.3, 0.42, "#ffd95a")]:
        m.ball((x, y, z), (0.055, 0.055, 0.055), c, STD, 1, smooth=False)


@model
def flowers(m):
    for i in range(9):
        x, z = m.rng.uniform(-0.28, 0.28), m.rng.uniform(-0.14, 0.14)
        h = m.rng.uniform(0.16, 0.3)
        m.cyl((x, 0, z), (x, h, z), 0.012, 0.01, "#4f9a4c", STD, 4)
        m.strip([(x, 0.03, z), (x + 0.07, h * 0.5, z + 0.02)], (0.02, 0.01), "#64b45a")
        for a in range(5):
            t = a * 1.257
            m.ball((x + math.cos(t) * 0.035, h, z + math.sin(t) * 0.035), (0.03, 0.02, 0.03), "#ffffff", PAINT, 1, smooth=False)
        m.ball((x, h + 0.012, z), (0.022, 0.02, 0.022), "#ffd95a", STD, 1)


@model
def grass_tuft(m):
    for i in range(9):
        t = i * 0.698
        x, z = math.cos(t) * 0.05, math.sin(t) * 0.05
        h = m.rng.uniform(0.14, 0.26)
        m.strip([(x, 0, z), (x * 2.0, h * 0.6, z * 2.0), (x * 3.4, h, z * 3.4)], (0.018, 0.014, 0.002), shade("#79bd58", m.rng.uniform(0.85, 1.15)), STD, (-math.sin(t), 0, math.cos(t)))


@model
def rice_tuft(m):
    for i in range(12):
        t = i * 0.524
        h = m.rng.uniform(0.3, 0.44)
        d = m.rng.uniform(0.05, 0.13)
        m.strip([(0, 0, 0), (math.cos(t) * d * 0.5, h * 0.7, math.sin(t) * d * 0.5), (math.cos(t) * d * 1.6, h, math.sin(t) * d * 1.6)], (0.016, 0.014, 0.002),
                shade("#86cf55", m.rng.uniform(0.85, 1.2)), STD, (-math.sin(t), 0, math.cos(t)))


@model
def rock(m):
    m.ball((0, 0.1, 0), (0.26, 0.2, 0.2), "#a7a39d", STD, 1, 0.5, False, 0.5)
    m.ball((0.24, 0.06, 0.06), (0.14, 0.11, 0.12), "#918d8a", STD, 1, 0.5, False, 0.5)


@model
def reeds(m):
    for i in range(11):
        x, z = m.rng.uniform(-0.3, 0.3), m.rng.uniform(-0.12, 0.12)
        h = m.rng.uniform(0.55, 1.05)
        m.strip([(x, 0, z), (x + 0.03, h * 0.6, z), (x + m.rng.uniform(-0.12, 0.12), h, z)], (0.02, 0.018, 0.002), shade("#6fa956", m.rng.uniform(0.8, 1.15)), STD, (1, 0, 0))
        if i % 3 == 0:
            m.cyl((x, 0, z), (x, h * 0.95, z), 0.01, 0.01, "#7f9a52", STD, 4)
            m.cyl((x, h * 0.82, z), (x, h * 1.05, z), 0.035, 0.03, "#8a5a38", STD, 7)


@model
def lotus(m):
    for x, z, r in [(-0.3, 0.05, 0.22), (0.12, -0.12, 0.26), (0.32, 0.16, 0.17)]:
        m.cyl((x, 0.0, z), (x, 0.025, z), r, r, "#5da567", STD, 10)
    for ring, (n, r, y) in enumerate([(6, 0.1, 0.07), (5, 0.06, 0.12)]):
        for i in range(n):
            t = i * math.tau / n + ring * 0.4
            m.ball((0.12 + math.cos(t) * r, y, -0.1 + math.sin(t) * r), (0.045, 0.075, 0.045), "#ff9fc4" if ring == 0 else "#ffc4da", STD, 1)
    m.ball((0.12, 0.1, -0.1), (0.035, 0.04, 0.035), "#ffd95a", STD, 1)


# ============================================================ ริมถนน
STEEL, STEEL_D = "#5a6274", "#3f4656"


@model
def bench(m):
    for y, z in [(0.42, -0.12), (0.42, 0.02), (0.42, 0.16)]:
        m.box((0, y, z), (1.6, 0.05, 0.12), "#c0875a", WOOD, 0.012, jit=0.06)
    for y, z in [(0.6, -0.22), (0.76, -0.26)]:
        m.box((0, y, z), (1.6, 0.12, 0.045), "#b67c50", WOOD, 0.012, (-12, 0, 0), jit=0.06)
    for x in (-0.66, 0.66):
        m.tube([(x, 0, 0.18), (x, 0.4, 0.18), (x, 0.4, -0.18), (x, 0, -0.22)], 0.026, STEEL_D)
        m.tube([(x, 0.4, -0.18), (x, 0.86, -0.3)], 0.026, STEEL_D)
        m.tube([(x, 0.4, 0.18), (x, 0.6, 0.18), (x, 0.62, -0.22)], 0.022, STEEL_D)


@model
def lamp_post(m):
    m.cyl((0, 0, 0), (0, 0.12, 0), 0.2, 0.17, STEEL_D, STD, 10)
    m.cyl((0, 0.12, 0), (0, 0.4, 0), 0.1, 0.07, STEEL_D, STD, 10)
    m.cyl((0, 0.4, 0), (0, 2.95, 0), 0.05, 0.04, STEEL, STD, 8)
    m.cyl((0, 1.0, 0), (0, 1.06, 0), 0.075, 0.075, STEEL_D, STD, 8)
    m.cyl((0, 2.92, 0), (0, 3.02, 0), 0.06, 0.16, STEEL_D, STD, 8)
    m.cyl((0, 3.02, 0), (0, 3.42, 0), 0.13, 0.2, "#fff3cf", GLOW, 8, smooth=False)
    for i in range(4):
        t = i * math.pi / 2 + 0.785
        m.cyl((math.cos(t) * 0.14, 3.02, math.sin(t) * 0.14), (math.cos(t) * 0.21, 3.42, math.sin(t) * 0.21), 0.016, 0.016, STEEL_D, STD, 5)
    m.cyl((0, 3.42, 0), (0, 3.6, 0), 0.27, 0.06, STEEL_D, STD, 8)
    m.ball((0, 3.64, 0), (0.05, 0.05, 0.05), STEEL, STD, 1)


@model
def power_pole(m):
    m.cyl((0, 0, 0), (0, 5.0, 0), 0.15, 0.1, "#c9c8c4", STD, 8)
    m.box((0, 4.55, 0), (1.5, 0.1, 0.1), "#a9a7a3")
    m.box((0, 4.2, 0), (1.0, 0.08, 0.08), "#a9a7a3")
    for x in (-0.65, -0.3, 0.3, 0.65):
        m.cyl((x, 4.6, 0), (x, 4.75, 0), 0.05, 0.035, "#7a4a36", STD, 7)
    m.box((-0.22, 3.35, 0.05), (0.26, 0.5, 0.26), "#9aa3ae", STD, 0.03)
    m.tube([(0, 3.6, 0), (0.35, 3.85, 0.18), (0.5, 3.82, 0.26)], 0.03, "#8d95a1")
    m.box((0.58, 3.76, 0.3), (0.34, 0.07, 0.16), "#8d95a1", STD, 0.02)
    m.box((0.58, 3.715, 0.3), (0.28, 0.03, 0.12), "#ffeab8", GLOW, 0.005)
    m.box((0, 1.25, 0.14), (0.24, 0.16, 0.02), "#ffd43b", STD, 0.005)
    m.box((0, 1.25, 0.153), (0.16, 0.025, 0.006), "#2b2b33", STD, 0)


@model
def fence(m):
    for i in range(6):
        x = -0.45 + i * 0.18
        m.cyl((x, 0, 0), (x + 0.01, 0.46 + 0.05 * (i % 2), 0), 0.03, 0.028, "#d8b56e", WOOD, 6)
    for y in (0.16, 0.36):
        m.cyl((-0.52, y, 0.03), (0.52, y + 0.01, 0.03), 0.024, 0.024, "#c49d58", WOOD, 6)


def _wheel(m, x, z, r, w=0.12):
    s = 1 if z > 0 else -1
    m.cyl((x, r, z - s * w / 2), (x, r, z + s * w / 2), r, r, "#2c2d36", STD, 12)
    m.cyl((x, r, z + s * w / 2), (x, r, z + s * (w / 2 + 0.015)), r * 0.58, r * 0.5, "#c8ced6", STD, 10)




@model
def car(m):
    body = [(-1.4, 0.28), (-1.42, 0.55), (-1.34, 0.68), (-0.72, 0.74), (0.62, 0.76), (1.24, 0.66), (1.42, 0.52), (1.42, 0.28)]
    m.slab(body, -0.55, 0.55, "#ffffff", PAINT, 0.05)
    m.slab([(-1.05, 0.7), (-0.7, 1.12), (0.28, 1.14), (0.78, 0.74)], -0.47, 0.47, "#ffffff", PAINT, 0.05)
    for z in (-0.478, 0.478):
        m.slab([(-0.86, 0.76), (-0.63, 1.05), (-0.24, 1.06), (-0.24, 0.76)], z - 0.012, z + 0.012, "#4c6f92", GLASS)
        m.slab([(-0.16, 0.76), (-0.16, 1.06), (0.24, 1.06), (0.58, 0.77)], z - 0.012, z + 0.012, "#4c6f92", GLASS)
        m.box((-0.05, 0.62, z * 1.17), (0.12, 0.025, 0.02), "#dfe4ea", STD, 0)
    m.slab([(0.36, 1.08), (0.42, 1.08), (0.77, 0.79), (0.71, 0.79)], -0.4, 0.4, "#5c86ad", GLASS)
    m.slab([(-1.06, 0.76), (-1.0, 0.76), (-0.72, 1.07), (-0.78, 1.07)], -0.4, 0.4, "#5c86ad", GLASS)
    for z in (-0.4, 0.4):
        m.box((1.42, 0.54, z), (0.05, 0.1, 0.2), "#fff4cf", GLOW, 0.01)
        m.box((-1.42, 0.56, z), (0.05, 0.1, 0.18), "#e5484a", STD, 0.01)
        for x in (-0.86, 0.88):
            _wheel(m, x, z * 1.36, 0.25)
    m.box((1.42, 0.34, 0), (0.08, 0.1, 1.06), "#4a4f5c", STD, 0.02)
    m.box((-1.42, 0.34, 0), (0.08, 0.1, 1.06), "#4a4f5c", STD, 0.02)


@model
def pickup(m):
    m.slab([(-1.5, 0.32), (-1.5, 0.72), (0.7, 0.72), (1.3, 0.68), (1.48, 0.56), (1.48, 0.32)], -0.56, 0.56, "#ffffff", PAINT, 0.05)
    m.slab([(-0.25, 0.7), (-0.18, 1.2), (0.42, 1.22), (0.86, 0.72)], -0.49, 0.49, "#ffffff", PAINT, 0.05)
    for z in (-0.5, 0.5):
        m.slab([(-0.12, 0.78), (-0.09, 1.12), (0.36, 1.13), (0.66, 0.78)], z - 0.012, z + 0.012, "#4c6f92", GLASS)
        for x in (-0.95, 0.95):
            _wheel(m, x, z * 1.12, 0.27)
        m.box((-0.9, 0.82, z * 1.02), (1.2, 0.2, 0.06), "#ffffff", PAINT, 0.02)
        m.box((1.48, 0.56, z * 0.8), (0.05, 0.1, 0.2), "#fff4cf", GLOW, 0.01)
    m.slab([(0.47, 1.16), (0.53, 1.16), (0.87, 0.78), (0.81, 0.78)], -0.42, 0.42, "#5c86ad", GLASS)
    for i, (c, x) in enumerate([("#58a552", -1.2), ("#f0b63c", -0.85), ("#58a552", -0.5)]):
        m.ball((x, 0.92, 0.12 * (-1) ** i), (0.24, 0.2, 0.34), c, LEAF if c == "#58a552" else STD, 2, 0.3)
    m.box((1.48, 0.38, 0), (0.08, 0.1, 1.08), "#4a4f5c", STD, 0.02)


@model
def ambulance(m):
    m.slab([(-1.6, 0.32), (-1.6, 1.72), (0.72, 1.74), (1.02, 1.1), (1.55, 0.95), (1.6, 0.32)], -0.62, 0.62, "#fafbfd", STD, 0.05)
    for z in (-0.63, 0.63):
        m.box((-0.05, 0.86, z), (3.1, 0.12, 0.02), "#e5484a", STD, 0)
        m.slab([(0.24, 1.1), (0.24, 1.55), (0.66, 1.55), (0.88, 1.1)], z - 0.012, z + 0.012, "#4c6f92", GLASS)
        m.box((-0.75, 1.34, z), (0.12, 0.4, 0.03), "#e5484a", STD, 0)
        m.box((-0.75, 1.34, z), (0.4, 0.12, 0.03), "#e5484a", STD, 0)
        for x in (-1.0, 1.05):
            _wheel(m, x, z * 0.98, 0.29)
        m.box((1.6, 0.72, z * 0.72), (0.05, 0.12, 0.2), "#fff4cf", GLOW, 0.01)
    m.slab([(0.78, 1.66), (0.84, 1.66), (1.08, 1.12), (1.02, 1.12)], -0.5, 0.5, "#5c86ad", GLASS)
    m.box((0.35, 1.82, -0.24), (0.22, 0.14, 0.42), "#ff5a5a", GLOW, 0.03)
    m.box((0.35, 1.82, 0.24), (0.22, 0.14, 0.42), "#5a9cff", GLOW, 0.03)


@model
def motorbike(m):
    for x in (-0.46, 0.46):
        m.cyl((x, 0.22, -0.045), (x, 0.22, 0.045), 0.22, 0.22, "#2c2d36", STD, 12)
        m.cyl((x, 0.22, -0.055), (x, 0.22, 0.055), 0.12, 0.12, "#c8ced6", STD, 8)
    m.slab([(-0.42, 0.4), (-0.52, 0.6), (-0.1, 0.62), (0.05, 0.42), (0.26, 0.44), (0.4, 0.78), (0.3, 0.8), (0.12, 0.34), (-0.2, 0.28)], -0.09, 0.09, "#ffffff", PAINT, 0.025)
    m.box((-0.24, 0.66, 0), (0.56, 0.08, 0.2), "#2f3038", STD, 0.03)
    m.box((0.38, 0.62, 0), (0.05, 0.36, 0.22), "#ffffff", PAINT, 0.02, (0, 0, 18))
    m.tube([(0.46, 0.22, 0.06), (0.36, 0.86, 0.06)], 0.02, "#8d95a1")
    m.tube([(0.34, 0.88, -0.24), (0.36, 0.86, 0), (0.34, 0.88, 0.24)], 0.02, STEEL_D)
    m.ball((0.44, 0.78, 0), (0.05, 0.06, 0.06), "#fff4cf", GLOW, 1)
    m.box((-0.3, 0.24, 0.1), (0.4, 0.07, 0.07), "#c8ced6", STD, 0.02)
    m.box((-0.54, 0.56, 0), (0.05, 0.07, 0.12), "#e5484a", STD, 0.01)
    m.tube([(0.36, 0.88, 0.2), (0.32, 1.0, 0.26)], 0.01, STEEL_D)
    m.ball((0.32, 1.02, 0.27), (0.02, 0.045, 0.045), STEEL_D, STD, 1)


@model
def tuktuk(m):
    m.slab([(-0.95, 0.3), (-0.95, 0.78), (0.35, 0.78), (0.42, 0.45), (0.8, 0.45), (0.95, 0.7), (1.02, 0.35), (0.9, 0.3)], -0.5, 0.5, "#ffffff", PAINT, 0.04)
    m.box((-0.62, 0.92, 0), (0.12, 0.4, 0.9), "#3d3f4b", STD, 0.04)
    m.box((-0.38, 0.72, 0), (0.42, 0.12, 0.9), "#3d3f4b", STD, 0.04)
    for z in (-0.45, 0.45):
        m.tube([(-0.9, 0.75, z), (-0.9, 1.6, z)], 0.025, "#d8dde4")
        m.tube([(0.2, 0.75, z), (0.3, 1.6, z)], 0.025, "#d8dde4")
        m.tube([(0.92, 0.7, z), (0.62, 1.6, z)], 0.025, "#d8dde4")
        _wheel(m, -0.62, z * 1.1, 0.23, 0.1)
        m.box((-0.3, 1.6, z * 1.08), (1.3, 0.1, 0.02), "#ffd43b", STD, 0)
    m.slab([(-1.05, 1.58), (-0.98, 1.74), (0.6, 1.76), (0.76, 1.58)], -0.54, 0.54, "#ffffff", PAINT, 0.04)
    m.cyl((0.82, 0.23, -0.05), (0.82, 0.23, 0.05), 0.23, 0.23, "#2c2d36", STD, 12)
    m.slab([(0.9, 0.72), (0.94, 0.72), (0.68, 1.55), (0.64, 1.55)], -0.42, 0.42, "#8fc0e0", GLASS)
    m.ball((1.0, 0.62, 0), (0.06, 0.09, 0.09), "#fff4cf", GLOW, 1)
    m.box((-0.1, 1.86, 0), (0.6, 0.16, 0.08), "#ffe08a", GLOW, 0.02)


# ============================================================ อาคาร
@model
def window(m):   # หน้าต่างอาคาร กว้าง 1.0 สูง 1.0 · จุดหมุนอยู่กลางบาน ติดผนังที่ z = 0
    fr = "#f3f5f8"
    m.box((0, 0, 0.0), (0.92, 0.92, 0.03), "#ffffff", PAINT, 0)
    m.box((0, 0, 0.016), (0.8, 0.8, 0.012), "#6fa8d4", GLASS, 0)
    m.box((0, 0.24, 0.024), (0.8, 0.32, 0.006), "#5b90bc", GLASS, 0)
    for x in (-0.43, 0.0, 0.43):
        m.box((x, 0, 0.05), (0.07 if x else 0.05, 0.92, 0.07), fr, STD, 0.01)
    for y in (-0.43, 0.43):
        m.box((0, y, 0.05), (0.92, 0.07, 0.07), fr, STD, 0.01)
    m.box((0, -0.5, 0.1), (1.04, 0.06, 0.2), fr, STD, 0.015)
    m.box((0, 0.53, 0.12), (1.04, 0.05, 0.24), "#dfe4ea", STD, 0.015)


@model
def window_ac(m):
    window(m)
    m.box((0, -0.72, 0.16), (0.62, 0.36, 0.26), "#e7ebef", STD, 0.03)
    m.cyl((-0.1, -0.72, 0.29), (-0.1, -0.72, 0.3), 0.13, 0.13, "#8b95a3", STD, 10)
    m.box((0.2, -0.72, 0.295), (0.1, 0.2, 0.01), "#aab4c0", STD, 0)


@model
def glass_door(m):   # ประตูกระจกบานเลื่อน 2.4 × 2.1
    fr = "#7d8a9d"
    m.box((0, 1.06, -0.03), (2.44, 2.12, 0.02), "#46607a", STD, 0)
    for s in (-1, 1):
        m.box((s * 0.56, 1.0, 0.03), (1.08, 1.96, 0.03), "#8fc3e6", GLASS, 0.005)
        for x in (s * 0.05, s * 1.08):
            m.box((x, 1.0, 0.05), (0.06, 1.98, 0.06), fr, STD, 0.01)
        m.box((s * 0.56, 0.05, 0.05), (1.06, 0.1, 0.06), fr, STD, 0.01)
        m.box((s * 0.56, 1.02, 0.05), (1.02, 0.04, 0.05), "#ffffff", STD, 0.01)
        m.box((s * 0.14, 1.1, 0.09), (0.04, 0.4, 0.04), "#eef2f6", STD, 0.01)
        m.box((s * 1.18, 1.06, 0.05), (0.1, 2.16, 0.12), "#e9edf2", STD, 0.02)
    m.box((0, 2.14, 0.07), (2.5, 0.2, 0.18), "#e9edf2", STD, 0.02)
    m.box((0, 2.14, 0.165), (0.5, 0.08, 0.01), "#6fd6a0", GLOW, 0)


@model
def stilt_house(m):   # บ้านใต้ถุนสูง · paint = หลังคา · paint2 = ผนัง
    post = "#8a5f42"
    for x in (-1.6, 0, 1.6):
        for z in (-1.1, 1.1):
            m.box((x, 0.72, z), (0.17, 1.44, 0.17), post, WOOD, 0.02, jit=0.08)
            m.box((x, 0.06, z), (0.3, 0.12, 0.3), "#c4c0b8", STD, 0.03)
    for i in range(9):
        m.box((0, 1.46, -1.24 + i * 0.31), (3.8, 0.09, 0.29), "#a67650", WOOD, 0.012, jit=0.08)
    m.box((0, 1.36, 1.38), (3.8, 0.14, 0.08), post, WOOD, 0.02)
    m.box((0, 2.35, -0.05), (3.36, 1.7, 2.1), "#d9c9b4", PAINT2, 0.02)
    for i in range(13):
        m.box((-1.62 + i * 0.27, 2.35, 1.02), (0.25, 1.7, 0.05), shade("#ffffff", m.rng.uniform(0.9, 1.06)), PAINT2, 0.012)
    for x in (-1.7, 1.7):
        m.box((x, 2.35, 1.03), (0.12, 1.74, 0.12), post, WOOD, 0.02)
        for i in range(7):
            m.box((x, 2.35, -1.0 + i * 0.3), (0.05, 1.7, 0.28), shade("#ffffff", m.rng.uniform(0.88, 1.02)), PAINT2, 0.012)
    # ประตู + หน้าต่างบานเปิด
    m.box((0.8, 2.15, 1.07), (0.86, 1.34, 0.05), "#6b3d2c", WOOD, 0.02)
    m.box((0.8, 2.15, 1.1), (0.68, 1.2, 0.03), "#874d36", WOOD, 0.02)
    m.ball((1.06, 2.1, 1.14), (0.04, 0.04, 0.03), "#f0c14a", STD, 1)
    m.box((-0.75, 2.42, 1.06), (0.74, 0.7, 0.04), "#33506b", STD, 0)
    m.box((-0.75, 2.42, 1.085), (0.04, 0.7, 0.03), "#f1e3c6", STD, 0)
    for s in (-1, 1):
        m.box((-0.75 + s * 0.57, 2.42, 1.17), (0.38, 0.72, 0.04), "#5f9a86", WOOD, 0.012, (0, -s * 32, 0))
    m.box((-0.75, 2.02, 1.14), (0.86, 0.06, 0.16), "#f1e3c6", STD, 0.015)
    m.box((-0.75, 2.12, 1.2), (0.7, 0.14, 0.14), "#b5633f", STD, 0.02)
    for i in range(5):
        m.ball((-1.02 + i * 0.135, 2.24, 1.2), (0.08, 0.08, 0.08), "#5cb054", LEAF, 2)
        m.ball((-1.02 + i * 0.135, 2.31, 1.24), (0.032, 0.032, 0.032), "#ff7f9f", STD, 1)
    # ระเบียง + บันได
    for x in (-1.85, -1.25):
        m.box((x, 1.72, 1.36), (0.05, 0.45, 0.05), post, WOOD, 0.01)
    m.box((-1.55, 1.94, 1.36), (0.7, 0.05, 0.07), post, WOOD, 0.01)
    for i in range(5):
        m.box((2.2, 0.2 + i * 0.29, 1.42 - i * 0.24), (0.62, 0.06, 0.24), "#a67650", WOOD, 0.012, jit=0.06)
    for x in (1.88, 2.52):
        m.box((x, 0.78, 0.92), (0.06, 0.12, 1.75), post, WOOD, 0.01, (50, 0, 0))
    # หลังคาจั่วยื่น + ลอนสังกะสี
    for s in (-1, 1):
        for i in range(15):
            x = -2.14 + i * 0.306
            m.box((x, 3.72, s * 0.83), (0.3, 0.07, 2.12), shade("#ffffff", 1.0 if i % 2 else 0.88), PAINT, 0.015, (s * 38, 0, 0))
    m.box((0, 4.36, 0), (4.6, 0.1, 0.24), shade("#ffffff", 0.8), PAINT, 0.03)
    for x in (-1.72, 1.72):
        m.slab([(-1.1, 3.18), (0, 4.12), (1.1, 3.18)], x - 0.03, x + 0.03, "#ffffff", PAINT2, 0, "x")


@model
def sala(m):   # ศาลา อสม. · paint = หลังคา
    m.box((0, 0.17, 0), (3.3, 0.34, 2.2), "#d6d0c4", STD, 0.03)
    m.box((0, 0.36, 0), (3.1, 0.04, 2.0), "#e8e2d6", STD, 0.01)
    m.box((0, 0.1, 1.24), (1.5, 0.2, 0.3), "#c8c2b6", STD, 0.03)
    for x in (-1.4, 1.4):
        for z in (-0.88, 0.88):
            m.box((x, 1.38, z), (0.15, 2.0, 0.15), "#b9804f", WOOD, 0.02)
            m.box((x * 0.88, 2.16, z), (0.42, 0.07, 0.08), "#a06c42", WOOD, 0.01, (0, 0, 38 if x < 0 else -38))
        m.box((x, 0.86, 0), (0.07, 0.07, 1.7), "#a06c42", WOOD, 0.01)
        for i in range(6):
            m.box((x, 0.62, -0.7 + i * 0.28), (0.05, 0.44, 0.05), "#b9804f", WOOD, 0.01)
    m.box((0, 0.86, -0.88), (2.7, 0.07, 0.07), "#a06c42", WOOD, 0.01)
    for i in range(10):
        m.box((-1.2 + i * 0.267, 0.62, -0.88), (0.05, 0.44, 0.05), "#b9804f", WOOD, 0.01)
    for i in range(3):
        m.box((0, 0.78, -0.72 + i * 0.13), (2.4, 0.05, 0.11), "#d29a64", WOOD, 0.01, jit=0.05)
    for x in (-1.0, 1.0):
        m.box((x, 0.57, -0.6), (0.08, 0.4, 0.34), "#a06c42", WOOD, 0.01)
    for z in (-0.88, 0.88):
        m.box((0, 2.38, z), (3.2, 0.12, 0.12), "#a06c42", WOOD, 0.015)
    for s in (-1, 1):
        for r in range(6):
            t = r / 5
            m.box((0, 2.42 + 0.92 * t, s * (1.42 - 1.3 * t)), (3.9 - 0.02 * r, 0.09, 0.36), shade("#ffffff", 0.86 + 0.045 * r), PAINT, 0.02, (s * 34, 0, 0))
    m.box((0, 3.42, 0), (4.0, 0.12, 0.2), shade("#ffffff", 0.74), PAINT, 0.03)
    for x in (-1.6, 1.6):
        m.slab([(-1.05, 2.42), (0, 3.28), (1.05, 2.42)], x - 0.03, x + 0.03, "#c99a66", WOOD, 0, "x")


@model
def field_hut(m):
    for x in (-0.8, 0.8):
        for z in (-0.5, 0.5):
            m.cyl((x, 0, z), (x, 1.9, z), 0.05, 0.045, "#b58d54", WOOD, 7)
    for i in range(6):
        m.box((0, 0.95, -0.55 + i * 0.22), (1.9, 0.05, 0.2), "#d1ab6c", WOOD, 0.01, jit=0.08)
    for s in (-1, 1):
        for r in range(4):
            m.box((0, 1.92 + r * 0.17, s * (0.82 - r * 0.22)), (2.4, 0.1, 0.36), shade("#d8b769", 0.86 + 0.06 * r), WOOD, 0.03, (s * 36, 0, 0))
    m.box((0, 2.56, 0), (2.44, 0.12, 0.18), "#b9954c", WOOD, 0.03)


@model
def scarecrow(m):
    m.cyl((0, 0, 0), (0, 1.5, 0), 0.04, 0.035, "#a67a4a", WOOD, 6)
    m.cyl((-0.62, 1.12, 0), (0.62, 1.15, 0), 0.035, 0.03, "#a67a4a", WOOD, 6)
    m.box((0, 0.98, 0), (0.46, 0.56, 0.16), "#4d8fd6", STD, 0.05, taper=0.85)
    for x in (-0.38, 0.38):
        m.box((x, 1.12, 0), (0.36, 0.16, 0.13), "#4d8fd6", STD, 0.03)
        for i in range(3):
            m.strip([(x * 1.5, 1.12, 0), (x * 1.95, 1.06 + i * 0.05, 0)], (0.02, 0.005), "#e3c266")
    m.ball((0, 1.45, 0), (0.17, 0.18, 0.16), "#ecd49a", STD, 2)
    m.cyl((0, 1.56, 0), (0, 1.59, 0), 0.36, 0.34, "#d8ab48", WOOD, 12)
    m.cyl((0, 1.58, 0), (0, 1.8, 0), 0.17, 0.1, "#d8ab48", WOOD, 10)
    for x in (-0.06, 0.06):
        m.ball((x, 1.47, 0.15), (0.02, 0.025, 0.02), "#2c2d36", STD, 1)


@model
def water_jar(m):
    m.lathe([(0.2, 0), (0.33, 0.16), (0.37, 0.34), (0.32, 0.5), (0.2, 0.6), (0.25, 0.66)], "#a5603c", seg=14)
    m.cyl((0, 0.34, 0), (0, 0.39, 0), 0.375, 0.37, "#e0b04a", STD, 14, cap=False)
    m.cyl((0, 0.66, 0), (0, 0.7, 0), 0.27, 0.25, "#b98a58", WOOD, 12)
    m.tube([(0.05, 0.72, 0), (0.24, 0.78, 0.08)], 0.018, "#8d95a1")
    m.ball((0.02, 0.74, 0), (0.08, 0.05, 0.08), "#c8ced6", STD, 1)


@model
def bamboo_bed(m):
    for i in range(9):
        m.cyl((-0.92, 0.48, -0.44 + i * 0.11), (0.92, 0.48, -0.44 + i * 0.11), 0.05, 0.05, shade("#e0bd74", m.rng.uniform(0.9, 1.06)), WOOD, 6)
    for x in (-0.78, 0.78):
        m.cyl((x, 0.4, -0.48), (x, 0.4, 0.48), 0.04, 0.04, "#c49d58", WOOD, 6)
        for z in (-0.38, 0.38):
            m.cyl((x, 0, z), (x, 0.42, z), 0.05, 0.05, "#c49d58", WOOD, 6)


@model
def stove(m):
    m.lathe([(0.17, 0), (0.24, 0.12), (0.26, 0.34)], "#b5633f", seg=12)
    m.cyl((0, 0.33, 0), (0, 0.36, 0), 0.2, 0.2, "#ff8a3c", GLOW, 10)
    m.box((0, 0.12, 0.23), (0.16, 0.12, 0.05), "#5a2f22", STD, 0.01)
    m.cyl((0, 0.4, 0), (0, 0.58, 0), 0.19, 0.23, "#9aa3ae", STD, 12)
    m.cyl((0, 0.58, 0), (0, 0.61, 0), 0.24, 0.24, "#c8ced6", STD, 12)


# ============================================================ หอพัก
OAK, OAK_L, OAK_D = "#b98052", "#dcb185", "#8d5b3a"


@model
def bed(m):   # 1.05 × 2.05 หัวเตียงอยู่ด้านหลัง (-z)
    for x in (-0.46, 0.46):
        for z in (-0.95, 0.95):
            m.box((x, 0.1, z), (0.1, 0.2, 0.1), OAK_D, WOOD)
    m.box((0, 0.25, 0), (1.06, 0.2, 2.06), OAK, WOOD, 0.03)
    m.box((0, 0.6, -0.99), (1.12, 0.84, 0.09), OAK, WOOD, 0.04)
    for i in range(4):
        m.box((-0.375 + i * 0.25, 0.68, -0.94), (0.2, 0.5, 0.03), OAK_L, WOOD, 0.015)
    m.box((0, 0.42, 1.0), (1.1, 0.34, 0.08), OAK, WOOD, 0.03)
    m.box((0, 0.43, 0), (0.98, 0.2, 1.92), "#f7f8fc", STD, 0.06)
    m.box((0, 0.5, 0.34), (1.06, 0.13, 1.24), "#f3a7bc", STD, 0.05)
    for i in range(4):
        for j in range(4):
            if (i + j) % 2 == 0:
                m.box((-0.38 + i * 0.253, 0.568, -0.1 + j * 0.3), (0.2, 0.012, 0.24), "#fbd3dd", STD, 0)
    m.box((0, 0.54, -0.33), (1.05, 0.09, 0.2), "#fffaf6", STD, 0.04)
    m.box((-0.02, 0.6, -0.7), (0.74, 0.17, 0.38), "#fffdf8", STD, 0.07, (-14, 0, 0))


@model
def desk(m):   # 1.4 × 0.78 × 0.62
    m.box((0, 0.76, 0), (1.46, 0.06, 0.66), OAK_L, WOOD, 0.02)
    m.box((-0.65, 0.37, 0), (0.07, 0.73, 0.56), shade(OAK_L, 0.88), WOOD, 0.015)
    m.box((0.38, 0.4, 0), (0.56, 0.66, 0.56), shade(OAK_L, 0.92), WOOD, 0.02)
    for i in range(3):
        m.box((0.38, 0.6 - i * 0.2, 0.285), (0.48, 0.17, 0.03), OAK_L, WOOD, 0.015)
        m.ball((0.38, 0.6 - i * 0.2, 0.315), (0.028, 0.028, 0.028), "#f0c14a", STD, 1)
    m.box((-0.12, 0.45, -0.26), (1.0, 0.4, 0.03), shade(OAK_L, 0.8), WOOD, 0.01)
    # ชั้นเล็กบนโต๊ะ + สมุดเปิด + แก้วปากกา
    m.box((-0.34, 0.8, 0.08), (0.3, 0.02, 0.22), "#fdfdfa", STD, 0.005, (0, 8, 0))
    m.box((-0.34, 0.813, 0.08), (0.012, 0.012, 0.22), "#9fb4c8", STD, 0, (0, 8, 0))
    m.cyl((0.2, 0.79, 0.12), (0.2, 0.89, 0.12), 0.04, 0.045, "#64b5a6", STD, 8)
    for i, c in enumerate(("#e5605f", "#3f86d6", "#f2b03a")):
        m.cyl((0.19 + i * 0.012, 0.86, 0.12), (0.16 + i * 0.04, 0.99, 0.11), 0.009, 0.009, c, STD, 5)


@model
def chair(m):
    for x in (-0.19, 0.19):
        for z in (-0.17, 0.19):
            m.cyl((x * 1.1, 0, z * 1.1), (x, 0.44, z), 0.022, 0.022, OAK_D, WOOD, 6)
        m.box((x, 0.7, 0.21), (0.045, 0.56, 0.045), OAK_D, WOOD, 0.01)
    m.box((0, 0.46, 0), (0.48, 0.05, 0.46), OAK, WOOD, 0.015)
    m.box((0, 0.51, 0), (0.42, 0.07, 0.4), "#7db7e4", STD, 0.03)
    m.box((0, 0.84, 0.21), (0.44, 0.24, 0.05), "#7db7e4", STD, 0.03)


@model
def wardrobe(m):   # 1.2 × 2.06 × 0.58
    m.box((0, 1.05, 0), (1.2, 1.98, 0.56), OAK, WOOD, 0.03)
    m.box((0, 2.07, 0.01), (1.3, 0.09, 0.64), shade(OAK, 0.85), WOOD, 0.03)
    m.box((0, 0.06, 0), (1.24, 0.12, 0.58), shade(OAK, 0.75), WOOD, 0.02)
    m.box((-0.29, 1.14, 0.285), (0.54, 1.72, 0.04), shade(OAK, 1.1), WOOD, 0.015)
    for y, h in ((1.5, 0.84), (0.66, 0.6)):
        m.box((-0.29, y, 0.31), (0.38, h, 0.02), OAK_L, WOOD, 0.015)
    m.box((0.29, 1.14, 0.285), (0.54, 1.72, 0.04), shade(OAK, 1.1), WOOD, 0.015)
    m.box((0.29, 1.14, 0.31), (0.38, 1.5, 0.015), "#cfe7f5", GLASS, 0.005)
    for x in (-0.06, 0.06):
        m.box((x, 1.1, 0.33), (0.03, 0.2, 0.03), "#f0c14a", STD, 0.01)
    m.box((-0.3, 2.22, 0.02), (0.44, 0.22, 0.34), "#8fb7d6", STD, 0.03)
    m.box((-0.3, 2.22, 0.19), (0.14, 0.08, 0.01), "#fdfdfa", STD, 0)
    m.box((0.26, 2.17, 0.0), (0.4, 0.12, 0.3), "#f2c9a0", STD, 0.03)


@model
def low_table(m):
    m.box((0, 0.34, 0), (1.06, 0.055, 0.68), OAK_L, WOOD, 0.025)
    for x in (-0.44, 0.44):
        for z in (-0.25, 0.25):
            m.box((x, 0.16, z), (0.07, 0.32, 0.07), OAK, WOOD, 0.015)
    for z in (-0.27, 0.27):
        m.box((0, 0.27, z), (0.9, 0.07, 0.03), OAK, WOOD, 0.01)


@model
def desk_lamp(m):
    m.cyl((0, 0, 0), (0, 0.035, 0), 0.1, 0.09, "#3e7fbf", STD, 10)
    m.tube([(0, 0.03, 0), (0.09, 0.24, -0.02), (-0.03, 0.42, 0.03)], 0.014, "#c8ced6")
    m.cyl((-0.03, 0.44, 0.03), (-0.1, 0.33, 0.12), 0.045, 0.12, "#4d94d8", STD, 10)
    m.cyl((-0.094, 0.34, 0.112), (-0.104, 0.325, 0.125), 0.095, 0.095, "#fff0bf", GLOW, 10)


@model
def books(m):
    x = -0.22
    for c, w, h in (("#e5605f", 0.05, 0.25), ("#3f86d6", 0.06, 0.29), ("#f2b03a", 0.045, 0.24), ("#fdfdfa", 0.05, 0.27), ("#5aa86a", 0.06, 0.25), ("#8a6fc4", 0.05, 0.28)):
        m.box((x + w / 2, h / 2, 0), (w - 0.005, h, 0.19), c, STD, 0.008)
        m.box((x + w / 2, h * 0.72, 0.097), (w * 0.6, 0.03, 0.004), "#fff6da", STD, 0)
        x += w
    m.box((x + 0.075, 0.12, 0), (0.05, 0.25, 0.19), "#f08a4b", STD, 0.008, (0, 0, 22))


@model
def plant(m):
    m.lathe([(0.15, 0), (0.21, 0.26), (0.235, 0.27), (0.235, 0.33)], "#cf6f49", seg=12)
    m.cyl((0, 0.3, 0), (0, 0.72, 0), 0.03, 0.02, BARK, WOOD, 6)
    for i in range(13):
        t = i * 2.4
        up = 0.45 + i * 0.038
        L = 0.42 - i * 0.012
        q = [(math.cos(t) * L * s, 0.36 + up * s * (1.25 - 0.45 * s), math.sin(t) * L * s) for s in (0.05, 0.4, 0.75, 1.0)]
        m.strip(q, (0.02, 0.09, 0.075, 0.004), shade("#4fae5e", 0.82 + 0.06 * (i % 5)), STD, (-math.sin(t), 0, math.cos(t)), 0.4)


@model
def window_set(m):   # กรอบหน้าต่าง + ม่าน (วางทับภาพวิว 1.5 × 1.25) จุดหมุนกลางบาน
    for x in (-0.6, 0.0, 0.6):
        m.box((x, 0, 0.04), (0.07 if x else 0.045, 1.14, 0.08), "#fffdf8", STD, 0.015)
    for y in (-0.55, 0.12, 0.55):
        m.box((0, y, 0.04), (1.26, 0.07 if abs(y) > 0.2 else 0.045, 0.08), "#fffdf8", STD, 0.015)
    m.box((0, -0.62, 0.12), (1.6, 0.06, 0.26), "#fffdf8", STD, 0.02)
    m.cyl((-0.95, 0.68, 0.14), (0.95, 0.68, 0.14), 0.022, 0.022, OAK_D, WOOD, 7)
    for s in (-1, 1):
        m.ball((s * 0.96, 0.68, 0.14), (0.045, 0.045, 0.045), "#f0c14a", STD, 1)
        for i in range(5):
            x = s * (0.9 - i * 0.075)
            pinch = 0.55 + 0.45 * abs(i - 0) / 4
            m.cyl((x, 0.66, 0.14), (s * (0.9 - i * 0.075 * 0.45), -0.12, 0.15), 0.045, 0.034, shade("#74c69a", 1.0 if i % 2 else 0.88), STD, 7)
            m.cyl((s * (0.9 - i * 0.075 * 0.45), -0.12, 0.15), (s * (0.92 - i * 0.075 * pinch), -0.74, 0.14), 0.034, 0.05, shade("#74c69a", 1.0 if i % 2 else 0.88), STD, 7)
        m.box((s * 0.82, -0.12, 0.17), (0.26, 0.07, 0.11), "#f0c14a", STD, 0.02)


@model
def door(m):   # 1.0 × 2.05 · จุดหมุนที่พื้น ติดผนัง z = 0 · paint = สีบาน
    for x in (-0.52, 0.52):
        m.box((x, 1.03, 0.03), (0.1, 2.08, 0.1), "#fffaf0", STD, 0.02)
    m.box((0, 2.09, 0.03), (1.16, 0.12, 0.12), "#fffaf0", STD, 0.02)
    m.box((0, 1.01, 0.02), (0.94, 2.0, 0.05), "#ffffff", PAINT, 0.015)
    for x in (-0.22, 0.22):
        for y, h in ((1.46, 0.72), (0.52, 0.66)):
            m.box((x, y, 0.046), (0.34, h, 0.012), shade("#ffffff", 0.78), PAINT, 0.004)
            m.box((x, y, 0.056), (0.26, h - 0.1, 0.02), shade("#ffffff", 1.1), PAINT, 0.01)
    m.box((0.38, 0.98, 0.055), (0.07, 0.2, 0.02), "#f0c14a", STD, 0.008)
    m.ball((0.38, 1.0, 0.1), (0.045, 0.045, 0.045), "#ffd76b", STD, 2)


@model
def shelf(m):   # ชั้นติดผนัง + ของแต่ง
    m.box((0, 0, 0.12), (1.0, 0.05, 0.24), OAK, WOOD, 0.015)
    for x in (-0.36, 0.36):
        m.box((x, -0.09, 0.08), (0.04, 0.14, 0.14), OAK_D, WOOD, 0.01)
    m.lathe([(0.055, 0.03), (0.075, 0.13)], "#f4f1ea", (-0.36, 0, 0.12), 9)
    for i in range(6):
        t = i * 1.05
        m.strip([(-0.36, 0.13, 0.12), (-0.36 + math.cos(t) * 0.1, 0.24, 0.12 + math.sin(t) * 0.08)], (0.03, 0.004), shade("#5cb872", 0.85 + 0.07 * (i % 3)), STD, (-math.sin(t), 0, math.cos(t)))
    m.box((-0.06, 0.16, 0.08), (0.24, 0.26, 0.03), "#fffaf0", STD, 0.01, (-8, 0, 0))
    m.box((-0.06, 0.16, 0.098), (0.18, 0.2, 0.01), "#9fd0ec", STD, 0, (-8, 0, 0))
    m.ball((-0.07, 0.12, 0.108), (0.05, 0.06, 0.008), "#f2a48a", STD, 1)
    m.box((0.2, 0.09, 0.12), (0.06, 0.14, 0.15), "#e5605f", STD, 0.008)
    m.box((0.27, 0.105, 0.12), (0.06, 0.17, 0.15), "#f2b03a", STD, 0.008)
    m.box((0.35, 0.09, 0.12), (0.06, 0.14, 0.15), "#5a9ad8", STD, 0.008, (0, 0, 14))


@model
def cabinet(m):   # ตู้เตี้ย/ตู้รองเท้า 0.9 × 0.5 × 0.34 (หันหน้า +z)
    m.box((0, 0.25, 0), (0.92, 0.5, 0.34), OAK_L, WOOD, 0.02)
    m.box((0, 0.515, 0), (0.98, 0.04, 0.38), shade(OAK_L, 1.08), WOOD, 0.015)
    for x in (-0.225, 0.225):
        m.box((x, 0.25, 0.175), (0.42, 0.42, 0.02), shade(OAK_L, 0.94), WOOD, 0.012)
        for i in range(4):
            m.box((x, 0.13 + i * 0.08, 0.188), (0.32, 0.03, 0.012), shade(OAK_L, 0.76), WOOD, 0)
        m.ball((x * 0.2, 0.26, 0.2), (0.022, 0.022, 0.022), "#f0c14a", STD, 1)


@model
def shoe_rack(m):
    for y in (0.12, 0.34):
        m.box((0, y, 0), (0.78, 0.035, 0.3), OAK_L, WOOD, 0.01)
    for x in (-0.37, 0.37):
        m.box((x, 0.21, 0), (0.04, 0.42, 0.3), OAK, WOOD, 0.01)
    for i, c in enumerate(("#e5605f", "#fdfdfa", "#4d94d8", "#3d3f4b", "#f2b03a", "#8a6fc4")):
        x, y = -0.24 + (i % 3) * 0.24, 0.17 if i < 3 else 0.39
        for d in (-0.045, 0.045):
            m.box((x + d, y, 0.02), (0.075, 0.07, 0.24), c, STD, 0.025)
            m.box((x + d, y - 0.03, 0.02), (0.08, 0.02, 0.25), "#f4f1ea", STD, 0)


@model
def fan(m):
    m.cyl((0, 0, 0), (0, 0.05, 0), 0.19, 0.17, "#f4f6f9", STD, 12)
    m.cyl((0, 0.05, 0), (0, 0.72, 0), 0.025, 0.022, "#dfe4ea", STD, 7)
    m.ball((0, 0.8, -0.05), (0.08, 0.08, 0.1), "#64b5a6", STD, 2)
    for i in range(16):
        t = i * math.tau / 16
        u = t + math.tau / 16
        m.cyl((math.cos(t) * 0.24, 0.8 + math.sin(t) * 0.24, 0.05), (math.cos(u) * 0.24, 0.8 + math.sin(u) * 0.24, 0.05), 0.013, 0.013, "#f4f6f9", STD, 5)
        if i % 2 == 0:
            m.cyl((0, 0.8, 0.08), (math.cos(t) * 0.24, 0.8 + math.sin(t) * 0.24, 0.05), 0.005, 0.005, "#dfe4ea", STD, 4)
    for i in range(4):
        t = i * math.pi / 2 + 0.4
        m.ball((math.cos(t) * 0.11, 0.8 + math.sin(t) * 0.11, 0.03), (0.09, 0.09, 0.012), "#8fd6cb", STD, 2)


@model
def backpack(m):
    m.box((0, 0.22, 0), (0.34, 0.42, 0.2), "#ee8a5b", STD, 0.08)
    m.box((0, 0.15, 0.12), (0.25, 0.2, 0.08), "#f7b08c", STD, 0.04)
    m.box((0, 0.36, 0.07), (0.3, 0.1, 0.12), "#d8723f", STD, 0.04)
    m.tube([(-0.05, 0.43, 0), (0, 0.5, 0), (0.05, 0.43, 0)], 0.014, "#a8512a")
    m.ball((0.08, 0.16, 0.165), (0.03, 0.03, 0.01), "#ffd76b", STD, 1)


@model
def basket(m):
    m.lathe([(0.17, 0), (0.22, 0.34), (0.235, 0.36)], "#e8d3a6", seg=12, kind=WOOD)
    for i, (c, x, z) in enumerate((("#7db7e4", -0.06, 0.02), ("#f3a7bc", 0.08, 0.05), ("#fdfdfa", 0.02, -0.08))):
        m.ball((x, 0.36 + 0.02 * i, z), (0.13, 0.07, 0.11), c, STD, 1, 0.4)


@model
def extinguisher(m):
    m.cyl((0, 0.02, 0), (0, 0.42, 0), 0.09, 0.09, "#dd3f3b", STD, 10)
    m.ball((0, 0.42, 0), (0.09, 0.06, 0.09), "#dd3f3b", STD, 2)
    m.cyl((0, 0.46, 0), (0, 0.54, 0), 0.03, 0.03, "#2c2d36", STD, 6)
    m.box((0.03, 0.56, 0), (0.16, 0.025, 0.04), "#2c2d36", STD, 0.005)
    m.tube([(0.04, 0.5, 0), (0.13, 0.4, 0.02), (0.11, 0.16, 0.04)], 0.014, "#2c2d36")
    m.box((0, 0.24, 0.088), (0.1, 0.12, 0.01), "#fff6da", STD, 0)


# ============================================================ หอผู้ป่วย
@model
def hospital_bed(m):   # 1.3 × 2.3 หัวเตียงด้านหลัง · paint = ผ้าห่ม
    fr = "#c9d3de"
    for x in (-0.52, 0.52):
        for z in (-0.95, 0.95):
            m.cyl((x, 0.09, z - 0.03), (x, 0.09, z + 0.03), 0.08, 0.08, "#3f4656", STD, 9)
            m.box((x, 0.24, z), (0.05, 0.2, 0.05), fr, STD, 0.01)
    m.box((0, 0.38, 0), (1.24, 0.1, 2.24), fr, STD, 0.03)
    m.box((0, 0.5, 0.0), (1.16, 0.18, 2.14), "#f8fafd", STD, 0.06)
    m.box((0, 0.74, -0.84), (1.08, 0.12, 0.62), "#f8fafd", STD, 0.05, (52, 0, 0))
    m.box((0, 0.92, -0.86), (0.74, 0.14, 0.36), "#ffffff", STD, 0.06, (52, 0, 0))
    m.box((0, 0.6, 0.42), (1.22, 0.12, 1.3), "#ffffff", PAINT, 0.05)
    m.box((0, 0.65, -0.2), (1.23, 0.07, 0.18), "#ffffff", STD, 0.03)
    for z, h in ((-1.13, 1.0), (1.13, 0.72)):
        m.box((0, h / 2 + 0.2, z), (1.24, h - 0.16, 0.05), "#8fb4d6", STD, 0.04)
        m.box((0, h / 2 + 0.2, z + 0.02 * (1 if z > 0 else -1)), (0.96, h - 0.4, 0.05), "#b7d2ea", STD, 0.03)
    for x in (-0.64, 0.64):
        m.tube([(x, 0.45, -0.45), (x, 0.84, -0.42), (x, 0.84, 0.25), (x, 0.45, 0.28)], 0.022, "#e6ecf2")
        m.tube([(x, 0.65, -0.44), (x, 0.65, 0.27)], 0.016, "#e6ecf2")


@model
def iv_stand(m):
    for i in range(5):
        t = i * 1.257
        m.cyl((0, 0.08, 0), (math.cos(t) * 0.24, 0.05, math.sin(t) * 0.24), 0.018, 0.014, "#8d95a1", STD, 5)
        m.ball((math.cos(t) * 0.24, 0.03, math.sin(t) * 0.24), (0.03, 0.03, 0.03), "#3f4656", STD, 1)
    m.cyl((0, 0.08, 0), (0, 2.0, 0), 0.018, 0.016, "#c8ced6", STD, 7)
    m.tube([(-0.16, 1.95, 0), (0, 2.02, 0), (0.16, 1.95, 0)], 0.012, "#c8ced6")
    m.box((-0.15, 1.72, 0.01), (0.17, 0.32, 0.06), "#cfeefa", GLASS, 0.025)
    m.box((-0.15, 1.7, 0.045), (0.1, 0.12, 0.005), "#ffffff", STD, 0)
    m.tube([(-0.15, 1.55, 0.01), (-0.12, 1.2, 0.05), (-0.3, 0.9, 0.1)], 0.007, "#e4f4fb")
    m.box((0.01, 1.2, 0.05), (0.15, 0.22, 0.1), "#f4f6f9", STD, 0.02)
    m.box((0.01, 1.24, 0.103), (0.1, 0.06, 0.005), "#64e0a8", GLOW, 0)


@model
def overbed_table(m):   # โต๊ะคร่อมเตียง + ชุดอุปกรณ์ MMSE
    m.box((0, 0.87, 0), (0.92, 0.045, 0.48), "#eadcc6", WOOD, 0.015)
    m.box((-0.38, 0.46, 0), (0.06, 0.8, 0.08), "#c8ced6", STD, 0.01)
    m.box((-0.2, 0.06, 0), (0.5, 0.06, 0.44), "#c8ced6", STD, 0.02)
    m.box((0.1, 0.905, 0.02), (0.26, 0.02, 0.34), "#8d5b3a", WOOD, 0.006, (0, 6, 0))
    m.box((0.1, 0.918, 0.03), (0.22, 0.008, 0.28), "#ffffff", STD, 0, (0, 6, 0))
    m.box((0.1, 0.925, -0.12), (0.1, 0.02, 0.03), "#c8ced6", STD, 0.004, (0, 6, 0))
    m.cyl((0.27, 0.9, 0.12), (0.3, 0.9, -0.06), 0.01, 0.01, "#f2b03a", STD, 6)
    m.cyl((-0.18, 0.89, -0.05), (-0.18, 1.0, -0.05), 0.045, 0.05, "#8fd0ec", GLASS, 9)


@model
def bedside(m):
    m.box((0, 0.42, 0), (0.58, 0.76, 0.48), "#d9b78f", WOOD, 0.025)
    m.box((0, 0.82, 0), (0.64, 0.05, 0.53), "#f1e4d0", STD, 0.015)
    for i in range(3):
        m.box((0, 0.65 - i * 0.23, 0.245), (0.5, 0.2, 0.025), "#e6c9a4", WOOD, 0.012)
        m.box((0, 0.65 - i * 0.23, 0.265), (0.14, 0.025, 0.02), "#8d95a1", STD, 0.005)
    m.lathe([(0.05, 0.845), (0.065, 0.93), (0.035, 1.0), (0.045, 1.02)], "#8fc7e8", (-0.14, 0, 0), 10)
    for i in range(5):
        t = i * 1.257
        p = (-0.14 + math.cos(t) * 0.09, 1.2 + 0.04 * (i % 2), math.sin(t) * 0.07)
        m.cyl((-0.14, 1.0, 0), p, 0.007, 0.006, "#4f9a4c", STD, 4)
        m.ball(p, (0.05, 0.045, 0.05), ("#ff9fb8", "#fff2a8", "#ffffff")[i % 3], STD, 1, smooth=False)
    m.cyl((0.14, 0.845, 0.05), (0.14, 0.95, 0.05), 0.04, 0.045, "#d6eefa", GLASS, 8)


@model
def monitor(m):   # เครื่องวัดสัญญาณชีพติดผนัง
    m.box((0, 0, 0.08), (0.1, 0.1, 0.16), "#8d95a1", STD, 0.01)
    m.box((0, 0, 0.18), (0.56, 0.42, 0.1), "#e9eef4", STD, 0.03)
    m.box((0, 0.02, 0.234), (0.46, 0.3, 0.01), "#17293a", STD, 0)
    for j, c in enumerate(("#64f0a8", "#ffd95a", "#6fc3ff")):
        y = 0.1 - j * 0.085
        pts = [(-0.21, y), (-0.12, y), (-0.1, y + 0.035), (-0.07, y - 0.02), (-0.04, y), (0.03, y), (0.05, y + 0.03), (0.08, y), (0.11, y)]
        for a, b in zip(pts, pts[1:]):
            m.cyl((a[0], a[1], 0.242), (b[0], b[1], 0.242), 0.006, 0.006, c, GLOW, 4)
        m.box((0.17, y, 0.242), (0.07, 0.04, 0.004), c, GLOW, 0)


@model
def curtain(m):   # ม่านกั้นเตียง ยาว 1.6 ตาม z สูง 2.4
    for i in range(13):
        z = -0.78 + i * 0.13
        m.cyl((0.035 * (-1) ** i, 0.32, z), (0.02 * (-1) ** i, 2.6, z), 0.085, 0.075, shade("#a5dbe2", 1.0 if i % 2 else 0.9), STD, 7)


@model
def wheelchair(m):
    for x in (-0.27, 0.27):
        for i in range(14):
            t, u = i * math.tau / 14, (i + 1) * math.tau / 14
            m.cyl((x, 0.3 + math.sin(t) * 0.28, math.cos(t) * 0.28 - 0.05), (x, 0.3 + math.sin(u) * 0.28, math.cos(u) * 0.28 - 0.05), 0.022, 0.022, "#3f4656", STD, 5)
        for i in range(6):
            t = i * math.pi / 3
            m.cyl((x, 0.3, -0.05), (x, 0.3 + math.sin(t) * 0.27, math.cos(t) * 0.27 - 0.05), 0.006, 0.006, "#c8ced6", STD, 4)
        m.cyl((x * 0.9 - 0.02, 0.08, 0.32), (x * 0.9 + 0.02, 0.08, 0.32), 0.08, 0.08, "#3f4656", STD, 9)
        m.tube([(x * 0.86, 0.45, 0.25), (x * 0.86, 0.45, -0.2), (x * 0.86, 0.95, -0.3), (x * 0.86, 0.97, -0.42)], 0.018, "#c8ced6")
        m.tube([(x * 0.86, 0.45, 0.25), (x * 0.8, 0.14, 0.42)], 0.016, "#c8ced6")
        m.box((x * 0.9, 0.68, -0.02), (0.06, 0.04, 0.32), "#3f4656", STD, 0.015)
        m.box((x * 0.55, 0.12, 0.46), (0.16, 0.02, 0.14), "#8d95a1", STD, 0.005)
    m.box((0, 0.46, 0.02), (0.46, 0.06, 0.44), "#3f86d6", STD, 0.02)
    m.box((0, 0.74, -0.27), (0.46, 0.42, 0.05), "#3f86d6", STD, 0.02, (-10, 0, 0))


# ============================================================ ตลาดกังไนท์
@model
def stall(m):   # แผงขายของ กว้าง 2.2 · paint/paint2 = ลายผ้าใบ
    for i in range(9):
        m.box((-0.98 + i * 0.245, 0.46, 0.4), (0.235, 0.8, 0.05), "#a06c42", WOOD, 0.012, jit=0.1)
    m.box((0, 0.46, 0), (2.14, 0.8, 0.76), "#7d5236", WOOD, 0.02)
    m.box((0, 0.05, 0.02), (2.18, 0.1, 0.84), "#5f3d29", WOOD, 0.02)
    m.box((0, 0.9, 0.03), (2.3, 0.07, 0.96), "#f0e2c8", WOOD, 0.02)
    m.box((0, 0.8, 0.45), (2.2, 0.16, 0.03), "#ffffff", PAINT, 0.01)
    for x in (-1.06, 1.06):
        m.box((x, 1.42, -0.5), (0.08, 2.84, 0.08), "#6b4732", WOOD, 0.015)
        m.box((x, 1.28, 0.42), (0.07, 2.5, 0.07), "#6b4732", WOOD, 0.015)
        m.cyl((x, 2.82, -0.55), (x, 2.42, 0.5), 0.03, 0.03, "#6b4732", WOOD, 6)
    # ผ้าใบโค้งลายทาง + ชายครุย
    prof = [(-0.65, 2.95), (-0.25, 2.88), (0.12, 2.76), (0.38, 2.6), (0.54, 2.46)]
    n = 10
    for i in range(n):
        x0, x1 = -1.25 + i * 2.5 / n, -1.25 + (i + 1) * 2.5 / n
        k = PAINT if i % 2 == 0 else PAINT2
        top = prof + [(z, y - 0.04) for z, y in prof[::-1]]
        m.slab(top, x0, x1, "#ffffff", k, 0, "x")
        c = (x0 + x1) / 2
        w = (x1 - x0) / 2
        m.slab([(c - w, 2.47), (c + w, 2.47), (c + w, 2.31), (c + w * 0.6, 2.24), (c, 2.21), (c - w * 0.6, 2.24), (c - w, 2.31)], 0.53, 0.555, "#ffffff", k)
    m.tube([(0, 2.72, 0.2), (0, 2.32, 0.2)], 0.008, "#2c2d36")
    m.cyl((0, 2.34, 0.2), (0, 2.22, 0.2), 0.03, 0.13, "#3f4656", STD, 10)
    m.ball((0, 2.2, 0.2), (0.07, 0.07, 0.07), "#fff0bf", GLOW, 1)
    # ถาด + ลัง + ถังน้ำแข็งข้างแผง
    m.box((0, 0.95, 0.12), (1.7, 0.03, 0.46), "#c8ced6", STD, 0.01)
    m.box((-0.78, 0.17, 0.62), (0.42, 0.3, 0.32), "#c08c58", WOOD, 0.02)
    for i in range(5):
        m.ball((-0.92 + (i % 3) * 0.14, 0.34, 0.56 + (i // 3) * 0.12), (0.07, 0.065, 0.07), ("#e5605f", "#f2b03a", "#7bbf5a")[i % 3], STD, 1)


@model
def lantern(m):   # โคมแดงห้อย จุดหมุนอยู่ที่เชือกด้านบน
    m.cyl((0, 0, 0), (0, -0.1, 0), 0.008, 0.008, "#6b4732", STD, 4)
    m.cyl((0, -0.1, 0), (0, -0.15, 0), 0.08, 0.1, "#e0b04a", STD, 10)
    prof = [(0.1, -0.15), (0.17, -0.2), (0.2, -0.29), (0.17, -0.38), (0.1, -0.43)]
    for (r0, y0), (r1, y1) in zip(prof, prof[1:]):
        m.cyl((0, y0, 0), (0, y1, 0), r0, r1, "#ff5a45", GLOW, 12, cap=False)
    m.cyl((0, -0.285, 0), (0, -0.295, 0), 0.205, 0.205, "#ffd76b", GLOW, 12)
    m.cyl((0, -0.43, 0), (0, -0.47, 0), 0.1, 0.08, "#e0b04a", STD, 10)
    for i in range(5):
        t = i * 1.257
        m.cyl((math.cos(t) * 0.03, -0.47, math.sin(t) * 0.03), (math.cos(t) * 0.04, -0.66, math.sin(t) * 0.04), 0.012, 0.008, "#ffd76b", STD, 4)


@model
def plastic_table(m):   # โต๊ะพับ + เก้าอี้พลาสติก 2 ตัว · paint = สีเก้าอี้
    m.box((0, 0.56, 0), (0.96, 0.05, 0.6), "#f4f6f9", STD, 0.02)
    for x in (-0.38, 0.38):
        for z in (-0.22, 0.22):
            m.cyl((x, 0, z), (x * 0.9, 0.55, z * 0.9), 0.022, 0.022, "#aeb7c2", STD, 6)
    for x in (-0.74, 0.74):
        m.box((x, 0.36, 0.05), (0.3, 0.05, 0.3), "#ffffff", PAINT, 0.02)
        for a in (-0.11, 0.11):
            for b in (-0.11, 0.11):
                m.box((x + a * 1.15, 0.17, 0.05 + b * 1.15), (0.05, 0.35, 0.05), shade("#ffffff", 0.88), PAINT, 0.01)
    m.cyl((-0.2, 0.585, 0.02), (-0.2, 0.62, 0.02), 0.1, 0.14, "#ffffff", STD, 10)
    m.cyl((-0.2, 0.615, 0.02), (-0.2, 0.635, 0.02), 0.11, 0.1, "#d9803c", STD, 9)
    m.cyl((0.12, 0.585, -0.08), (0.12, 0.76, -0.08), 0.045, 0.055, "#ee9a4a", GLASS, 8)
    m.cyl((0.3, 0.585, 0.08), (0.3, 0.72, 0.08), 0.035, 0.035, "#e5605f", STD, 7)
    m.cyl((0.3, 0.72, 0.08), (0.3, 0.76, 0.08), 0.02, 0.01, "#ffffff", STD, 6)


@model
def crate(m):
    for y in (0.07, 0.2, 0.33):
        for z in (-0.2, 0.2):
            m.box((0, y, z), (0.6, 0.1, 0.03), "#c99a62", WOOD, 0.01, jit=0.08)
        for x in (-0.29, 0.29):
            m.box((x, y, 0), (0.03, 0.1, 0.4), "#b98852", WOOD, 0.01, jit=0.08)
    for i in range(11):
        m.ball((-0.2 + (i % 4) * 0.135, 0.36 + 0.04 * (i % 2), -0.12 + (i // 4) * 0.12), (0.075, 0.07, 0.075), ("#ee8a3c", "#7bbf5a", "#ee8a3c")[i % 3], STD, 1)


@model
def cooler(m):
    m.box((0, 0.22, 0), (0.66, 0.44, 0.42), "#e5605f", STD, 0.04)
    m.box((0, 0.48, 0), (0.7, 0.1, 0.46), "#fdfdfa", STD, 0.03)
    m.box((0, 0.3, 0.215), (0.34, 0.12, 0.01), "#fdfdfa", STD, 0)
    for i, c in enumerate(("#5aa86a", "#ee9a4a", "#4d94d8")):
        m.cyl((-0.2 + i * 0.2, 0.53, 0), (-0.2 + i * 0.2, 0.72, 0), 0.045, 0.04, c, GLASS, 8)
        m.cyl((-0.2 + i * 0.2, 0.72, 0), (-0.2 + i * 0.2, 0.8, 0), 0.02, 0.02, "#fdfdfa", STD, 6)


@model
def umbrella(m):   # ร่มใหญ่ สูง 2.1 · paint/paint2 = สีลาย
    m.cyl((0, 0, 0), (0, 2.0, 0), 0.028, 0.024, "#d8dde4", STD, 7)
    n = 10
    for i in range(n):
        t, u = i * math.tau / n, (i + 1) * math.tau / n
        k = PAINT if i % 2 == 0 else PAINT2
        for (r0, y0), (r1, y1) in (((0.0, 2.12), (0.5, 2.02)), ((0.5, 2.02), (0.98, 1.72))):
            b = bmesh.new()
            q = [b.verts.new(to_b((math.cos(a) * r, y, math.sin(a) * r))) for a, r, y in ((t, r0, y0), (t, r1, y1), (u, r1, y1), (u, r0, y0))]
            b.faces.new(q[1:] if r0 == 0 else q)
            if r0 == 0:
                b.verts.remove(q[0])
            m._take(b, Matrix.Identity(4), "#ffffff", k, False)
        m.strip([(math.cos((t + u) / 2) * 0.96, 1.73, math.sin((t + u) / 2) * 0.96), (math.cos((t + u) / 2) * 0.97, 1.62, math.sin((t + u) / 2) * 0.97)],
                (0.29, 0.22), "#ffffff", k, (-math.sin((t + u) / 2), 0, math.cos((t + u) / 2)))
    m.ball((0, 2.15, 0), (0.04, 0.05, 0.04), "#f0c14a", STD, 1)


@model
def ice_cart(m):   # รถไอติม
    m.box((0, 0.62, 0), (1.1, 0.62, 0.62), "#fdf6ea", STD, 0.05)
    m.box((0, 0.44, 0.315), (1.08, 0.2, 0.02), "#ff9fb8", STD, 0.005)
    m.box((0, 0.95, 0), (1.18, 0.06, 0.7), "#ff9fb8", STD, 0.02)
    for x in (-0.27, 0.27):
        m.cyl((x, 0.97, 0), (x, 1.02, 0), 0.17, 0.17, "#c8ced6", STD, 12)
        m.ball((x, 1.03, 0), (0.05, 0.04, 0.05), "#8d95a1", STD, 1)
    for x in (-0.32, 0.32):
        for z in (-0.33, 0.33):
            _wheel(m, x, z, 0.24, 0.06)
    m.tube([(-0.55, 0.85, -0.22), (-0.8, 0.95, -0.22), (-0.8, 0.95, 0.22), (-0.55, 0.85, 0.22)], 0.022, "#8d95a1")
    # ป้ายโคนไอติม
    m.cyl((0.0, 0.52, 0.34), (0.0, 0.7, 0.34), 0.01, 0.06, "#d99a55", WOOD, 8)
    for x, y, c in ((-0.04, 0.75, "#ffd0dc"), (0.04, 0.75, "#fff2a8"), (0, 0.81, "#b9e6cf")):
        m.ball((x, y, 0.345), (0.055, 0.055, 0.04), c, STD, 2)
    m.cyl((0.45, 0.95, -0.2), (0.45, 2.05, -0.2), 0.024, 0.02, "#d8dde4", STD, 7)
    n = 10
    for i in range(n):
        t, u = i * math.tau / n, (i + 1) * math.tau / n
        b = bmesh.new()
        q = [b.verts.new(to_b(p)) for p in ((0.45, 2.16, -0.2), (0.45 + math.cos(t) * 0.8, 1.82, -0.2 + math.sin(t) * 0.8), (0.45 + math.cos(u) * 0.8, 1.82, -0.2 + math.sin(u) * 0.8))]
        b.faces.new(q)
        m._take(b, Matrix.Identity(4), ("#ff8fa8", "#fffaf0")[i % 2], STD, False)


@model
def seat(m):   # เก้าอี้โรงหนัง (เห็นจากด้านหลัง) · paint = ผ้าเบาะ
    m.box((0, 0.6, 0.12), (0.62, 0.72, 0.12), "#ffffff", PAINT, 0.05)
    m.box((0, 0.9, 0.12), (0.5, 0.14, 0.15), shade("#ffffff", 1.15), PAINT, 0.05)
    m.box((0, 0.36, -0.12), (0.56, 0.12, 0.42), "#ffffff", PAINT, 0.04)
    for x in (-0.34, 0.34):
        m.box((x, 0.44, -0.04), (0.09, 0.09, 0.48), "#2f2a38", STD, 0.03)
        m.box((x, 0.21, 0.02), (0.07, 0.42, 0.22), "#3d3648", STD, 0.02)
    m.box((0, 0.52, 0.19), (0.4, 0.36, 0.02), shade("#ffffff", 0.7), PAINT, 0.01)


@model
def planter(m):   # กระบะต้นไม้ยาว 1.1 (ต่อกันได้)
    m.box((0, 0.2, 0), (1.1, 0.4, 0.68), "#dcd7cb", STD, 0.025)
    m.box((0, 0.41, 0), (1.12, 0.05, 0.72), "#ebe7dc", STD, 0.015)
    m.box((0, 0.42, 0), (0.98, 0.05, 0.56), "#6d4c36", STD, 0)
    for x, r, k in ((-0.36, 0.27, 0.95), (0, 0.31, 1.06), (0.36, 0.27, 0.98)):
        m.ball((x, 0.56, 0), (r, r * 0.86, r * 0.95), shade("#58ab56", k), LEAF, 3, 0.25, squash=0.3)


@model
def bin(m):
    m.box((0, 0.36, 0), (0.42, 0.66, 0.4), "#ffffff", PAINT, 0.03, taper=1.0)
    m.box((0, 0.74, 0), (0.48, 0.12, 0.46), shade("#ffffff", 0.82), PAINT, 0.04)
    m.box((0, 0.55, 0.205), (0.24, 0.08, 0.01), "#2c2d36", STD, 0)
    m.box((0, 0.3, 0.205), (0.16, 0.16, 0.01), "#fdfdfa", STD, 0)


# ============================================================ โต๊ะหมูกะทะ (มองจากด้านบน ขยายใหญ่กว่าจริง: รัศมีเตา 1.85)
@model
def grill_pan(m):
    m.turn([(1.35, 0.0), (1.72, 0.12), (1.85, 0.34), (1.85, 0.46), (1.6, 0.5)], "#a9694f", seg=28)          # เตาดินเผา
    for i in range(14):                                                                                           # ถ่านแดงรอบขอบ
        t = i * math.tau / 14 + 0.1
        m.ball((math.cos(t) * 1.66, 0.5, math.sin(t) * 1.66), (0.13, 0.09, 0.11), "#4a4350" if i % 3 else "#ff8a3c", STD if i % 3 else GLOW, 1, 0.3)
    m.turn([(1.5, 0.46), (1.6, 0.6), (1.6, 0.67), (1.53, 0.67), (1.5, 0.56)], "#c3c9d4", seg=28)                            # ขอบกระทะอะลูมิเนียม
    for s in (-1, 1):                                                                                             # หูจับ
        m.box((s * 1.72, 0.64, 0), (0.26, 0.07, 0.42), "#9aa2b2", STD, 0.03)
    m.cyl((0, 0.5, 0), (0, 0.585, 0), 1.53, 1.53, "#cfa67a", STD, 28, False)                                     # น้ำซุป
    for i in range(10):                                                                                           # มันลอยหน้าซุป
        t = i * 0.63 + 0.25
        r = 1.34 + 0.09 * (i % 3 - 1)
        m.cyl((math.cos(t) * r, 0.585, math.sin(t) * r), (math.cos(t) * r, 0.592, math.sin(t) * r), 0.05 + 0.02 * (i % 2), 0.05, "#e8c79a", STD, 7, False)
    prof = [(1.19, 0.56), (1.14, 0.68), (0.95, 0.82), (0.66, 0.93), (0.34, 0.99), (0.0, 1.01)]                    # โดม
    for (r0, y0), (r1, y1), k in zip(prof, prof[1:], (0.8, 0.92, 1.0, 1.06, 1.1)):
        m.cyl((0, y0, 0), (0, y1, 0), r0, r1, shade("#7b7f92", k), STD, 24, True, False)
    for i in range(18):                                                                                           # ร่องบนโดม
        t = i * math.tau / 18
        pts = [(math.cos(t) * r, y + 0.012, math.sin(t) * r) for r, y in ((0.28, 1.0), (0.66, 0.93), (0.95, 0.82), (1.12, 0.69))]
        m.tube(pts, 0.017, "#4d5064", STD, 4)
    m.ball((0.02, 1.03, 0), (0.15, 0.07, 0.13), "#fff1df", STD, 1, 0.2)                                           # มันหมูบนยอด


def _plate(m, r=0.62):
    m.turn([(r * 0.62, 0.0), (r * 0.7, 0.04), (r, 0.11), (r * 0.97, 0.13), (r * 0.72, 0.07)], "#f4f6f9", seg=20)
    m.cyl((0, 0.06, 0), (0, 0.075, 0), r * 0.74, r * 0.74, "#e3e9f1", STD, 20, False)
    for i in range(16):                                                                                           # ลายขอบจานสีฟ้า
        t = i * math.tau / 16
        m.box((math.cos(t) * r * 0.86, 0.108, math.sin(t) * r * 0.86), (0.05, 0.012, 0.05), "#6fa8dc", STD, 0, rot=(0, -math.degrees(t), 0))


@model
def plate_pork(m):
    _plate(m)
    for i in range(7):
        x, z = -0.3 + (i % 4) * 0.19, -0.13 + (i // 4) * 0.25 + 0.03 * (i % 2)
        for j, (c, w) in enumerate((("#ee8f9a", 0.07), ("#fff0e6", 0.035), ("#f2a0a8", 0.06), ("#fff0e6", 0.03))):
            m.box((x - 0.07 + j * 0.05, 0.12 + 0.015 * (i % 3) + 0.01 * j, z), (w, 0.035, 0.24), c, STD, 0.008, rot=(0, 14 - i * 5, 6))


@model
def plate_veg(m):
    _plate(m)
    for i in range(8):                                                                                            # ผักกาด
        t = i * 0.785
        m.ball((math.cos(t) * 0.24, 0.15, math.sin(t) * 0.2), (0.17, 0.09, 0.13), ("#7cc25e", "#a5d86e", "#5fae58")[i % 3], STD, 2, 0.4)
    for x, z in ((-0.05, 0.02), (0.13, 0.08), (0.05, -0.12)):                                                    # เห็ด
        m.cyl((x, 0.18, z), (x, 0.26, z), 0.03, 0.03, "#f8efe0", STD, 7)
        m.ball((x, 0.27, z), (0.085, 0.05, 0.085), "#d9a878", STD, 1, 0, squash=0.8)
    for i in range(3):                                                                                            # ข้าวโพดอ่อน
        m.cyl((-0.3 + i * 0.07, 0.2, 0.2), (-0.18 + i * 0.07, 0.24, 0.02), 0.03, 0.015, "#f8d75c", STD, 7)


@model
def plate_egg(m):   # วุ้นเส้น + ไข่
    _plate(m)
    for i in range(12):
        t = i * 0.52
        m.tube([(math.cos(t) * 0.3 - 0.05, 0.11, math.sin(t) * 0.24), (math.cos(t + 1.3) * 0.17, 0.17, math.sin(t + 1.3) * 0.15), (math.cos(t + 2.4) * 0.26, 0.13, math.sin(t + 2.4) * 0.2)], 0.018, ("#f7ecd2", "#ead9b4")[i % 2], STD, 4)
    m.ball((0.16, 0.2, 0.06), (0.15, 0.13, 0.12), "#fbf3e6", STD, 2)
    m.ball((-0.16, 0.18, 0.08), (0.14, 0.12, 0.12), "#e9b98e", STD, 2)


@model
def sauce_bowl(m):   # น้ำจิ้มสุกี้
    m.turn([(0.2, 0.0), (0.33, 0.12), (0.38, 0.24), (0.34, 0.25), (0.32, 0.18)], "#4d94d8", seg=16)
    m.cyl((0, 0.2, 0), (0, 0.215, 0), 0.335, 0.335, "#d8482f", STD, 16, False)
    for i in range(9):
        t = i * 2.4
        r = 0.05 + 0.027 * i
        m.box((math.cos(t) * r, 0.222, math.sin(t) * r), (0.045, 0.012, 0.03), ("#fff0c8", "#6fbf57", "#f08a4c")[i % 3], STD, 0, rot=(0, i * 40, 0))


@model
def drink(m):   # ชาไทยเย็นใส่น้ำแข็ง
    m.cyl((0, 0, 0), (0, 0.62, 0), 0.2, 0.25, "#ee9a4a", STD, 14, True)
    m.turn([(0.25, 0.6), (0.265, 0.72), (0.235, 0.72), (0.23, 0.6)], "#eaf4fb", seg=14)
    for x, z in ((-0.08, 0.03), (0.08, -0.05), (0.03, 0.11)):
        m.box((x, 0.66, z), (0.12, 0.1, 0.12), "#e4f3fd", STD, 0.02, rot=(12, 30 * x * 10, 8))
    m.cyl((0.08, 0.5, 0.05), (0.2, 1.0, -0.06), 0.022, 0.022, "#e5605f", STD, 7)


def main():
    names = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [a for a in sys.argv[1:] if a in MODELS]
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    total = 0
    for i, (name, fn) in enumerate(MODELS.items()):
        if names and name not in names:
            continue
        m = Mdl(seed=i + 1)
        fn(m)
        n = m.save(name)
        total += n
        print("MODEL %-16s %5d faces" % (name, n))
    print("TOTAL faces", total)


if __name__ == "__main__":
    main()
