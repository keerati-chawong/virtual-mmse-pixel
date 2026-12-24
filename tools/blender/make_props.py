"""ปั้นโมเดล low-poly ของร้านดูดวงและฉากกลางคืนด้วย Blender แล้วส่งออกเป็น .glb

วิธีใช้ (อย่างใดอย่างหนึ่ง):
  blender --background --python tools/blender/make_props.py
  python tools/blender/make_props.py          # ถ้าติดตั้งแพ็กเกจ bpy ไว้

ไฟล์ที่ได้อยู่ใน assets/models/ — แก้รูปทรง/สีที่ฟังก์ชันของแต่ละชิ้นแล้วรันใหม่ได้เลย
แกนใน Blender: X = ขวา, -Y = หันเข้าหากล้อง, Z = ขึ้น (Godot แปลงเป็น Y ขึ้นให้เอง) หน่วยเป็นเมตร
"""
import math
import os
import random

import bpy
import bmesh  # ต้องโหลดหลัง bpy

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models")


# ---------------------------------------------------------------- ตัวช่วย
def srgb(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c] + [1.0]


def material(hex_color, glow=0.0, metal=0.0, rough=0.9):
    name = f"{hex_color}_{glow}_{metal}_{rough}"
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = srgb(hex_color)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if glow:
        b.inputs["Emission Color"].default_value = srgb(hex_color)
        b.inputs["Emission Strength"].default_value = glow
    return m


def finish(o, mat, smooth=False, bevel=0.0, segments=2):
    o.data.materials.clear()
    o.data.materials.append(mat)
    if bevel:
        mod = o.modifiers.new("bevel", "BEVEL")
        mod.width = bevel
        mod.segments = segments
        mod.limit_method = "ANGLE"
    for p in o.data.polygons:
        p.use_smooth = smooth
    return o


def box(size, at, mat, rot=(0, 0, 0), bevel=0.0, smooth=False):
    bpy.ops.mesh.primitive_cube_add(size=1, location=at, rotation=rot)
    o = bpy.context.object
    o.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(o, mat, smooth, bevel)


def cyl(r, h, at, mat, r2=None, n=16, rot=(0, 0, 0), bevel=0.0, smooth=True):
    bpy.ops.mesh.primitive_cone_add(vertices=n, radius1=r, radius2=r if r2 is None else r2,
                                    depth=h, location=at, rotation=rot)
    o = finish(bpy.context.object, mat, False, bevel)
    if smooth:
        for p in o.data.polygons:
            p.use_smooth = abs(p.normal.z) < 0.9
    return o


def ball(r, at, mat, scale=(1, 1, 1), sub=2, smooth=True, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=r, location=at, rotation=rot)
    o = bpy.context.object
    o.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(o, mat, smooth)


def ring(r, r2, at, mat, rot=(0, 0, 0), n=24):
    bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=r2, major_segments=n,
                                     minor_segments=6, location=at, rotation=rot)
    return finish(bpy.context.object, mat, True)


def mesh(name, verts, faces, mat, smooth=False):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return finish(o, mat, smooth)


def plate(pts, depth, at, mat):
    """แผ่นหนา depth จากเส้นรอบรูปในระนาบ XZ (หันหน้าเข้ากล้อง)"""
    n = len(pts)
    v = [(at[0] + x, at[1] - depth / 2, at[2] + z) for x, z in pts]
    v += [(at[0] + x, at[1] + depth / 2, at[2] + z) for x, z in pts]
    f = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))]
    f += [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    return mesh("plate", v, f, mat)


def star_pts(r, inner=0.45, n=5):
    return [((r if i % 2 == 0 else r * inner) * math.sin(math.pi * i / n),
             (r if i % 2 == 0 else r * inner) * math.cos(math.pi * i / n)) for i in range(2 * n)]


def moon_pts(r, bite=0.62, n=14):
    a0 = math.radians(50)
    outer = [(r * math.cos(a), r * math.sin(a))
             for a in (a0 + (2 * math.pi - 2 * a0) * i / n for i in range(n + 1))]
    x0, y0 = outer[0]
    cx = x0 - math.sqrt(max(0.0, (r * (bite + 0.18)) ** 2 - y0 ** 2)) + r * 0.62
    inner_r = math.hypot(x0 - cx, y0)
    b0 = math.atan2(-y0, x0 - cx)
    b1 = math.atan2(y0, x0 - cx)
    if b0 > 0:
        b0 -= 2 * math.pi
    if b1 > 0:
        b1 -= 2 * math.pi
    inner = [(cx + inner_r * math.cos(b), inner_r * math.sin(b))
             for b in (b0 + (b1 - b0) * i / n for i in range(1, n))]
    return outer + inner


def curtain(w, h, at, mat, waves=6, amp=0.06, gather=0.0, side=0, rows=8):
    """ผ้าม่านเป็นลอน · gather > 0 = รวบไปด้าน side (-1 ซ้าย, 1 ขวา) ตรงกลางผืน"""
    cols = waves * 6
    v, f = [], []
    for r in range(rows + 1):
        t = r / rows
        pinch = gather * math.exp(-((t - 0.62) / 0.24) ** 2) + gather * 0.45 * max(0, t - 0.62)
        for c in range(cols + 1):
            u = c / cols
            x = (u - 0.5) * w
            if gather:
                edge = side * w / 2
                x = edge + (x - edge) * (1 - pinch)
            y = math.sin(u * waves * 2 * math.pi) * amp * (0.6 + 0.6 * t)
            v.append((at[0] + x, at[1] + y, at[2] + h * (1 - t)))
    for r in range(rows):
        for c in range(cols):
            a = r * (cols + 1) + c
            f.append((a, a + 1, a + cols + 2, a + cols + 1))
    o = mesh("curtain", v, f, mat, True)
    s = o.modifiers.new("solid", "SOLIDIFY")
    s.thickness = 0.02
    return o


def start():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    random.seed(7)


def save(name):
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.join()
    o = bpy.context.object
    o.name = name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_yup=True, export_animations=False, export_texcoords=False)
    print(f"{name}: {len(o.data.polygons)} faces, {os.path.getsize(path) // 1024} KB")


PURPLE, PURPLE_D, PLUM = "6a3fa0", "472873", "2f1a4d"
GOLD, CREAM, WOOD, WOOD_D = "e8b84a", "f6ead2", "8a5a3a", "5a3826"


# ---------------------------------------------------------------- ร้านดูดวง
def tarot_shop():
    """หน้าร้านดูดวงในตลาด: ซุ้มไม้ ม่านกำมะหยี่ หลังคาลายสลับ พระจันทร์กับดาวบนยอด"""
    start()
    purple, dark, plum = material(PURPLE), material(PURPLE_D), material(PLUM)
    gold = material(GOLD, 0.25, 0.3, 0.45)
    wood, wood_d = material(WOOD), material(WOOD_D)
    box((3.3, 2.0, 0.12), (0, 0, 0.06), wood_d, bevel=0.03)
    box((3.0, 0.08, 2.5), (0, 0.9, 1.3), plum)
    for s in (-1, 1):
        box((0.08, 1.8, 2.5), (s * 1.46, 0, 1.3), dark)
        cyl(0.09, 2.6, (s * 1.46, -0.92, 1.36), wood, n=10)
        ring(0.1, 0.025, (s * 1.46, -0.92, 0.5), gold)
        ring(0.1, 0.025, (s * 1.46, -0.92, 2.2), gold)
        ball(0.13, (s * 1.46, -0.92, 2.76), gold)
        curtain(1.15, 2.2, (s * 0.88, -0.78, 0.14), purple, waves=5, amp=0.055, gather=0.6, side=s)
        ring(0.17, 0.035, (s * 1.3, -0.82, 0.98), gold, rot=(0, 0, 0))
    # หลังคาทรงพีระมิดผ้าลายสลับ
    n = 16
    apex = (0, 0.05, 4.0)
    rim = []
    for i in range(n):
        a = 2 * math.pi * i / n
        sq = 1 / max(abs(math.cos(a)), abs(math.sin(a)))
        k = min(sq, 1.22)
        rim.append((math.cos(a) * 1.72 * k, math.sin(a) * 1.18 * k, 2.55))
    mid = [(x * 0.42, y * 0.42 + 0.03, 3.08) for x, y, _ in rim]
    for i in range(n):
        j = (i + 1) % n
        m = purple if i % 2 else material(CREAM)
        mesh("roof", [rim[i], rim[j], mid[j], mid[i]], [(0, 1, 2, 3)], m)
        mesh("roof2", [mid[i], mid[j], apex], [(0, 1, 2)], m)
        # ชายหลังคาเป็นลอนครึ่งวงกลม
        a, b = rim[i], rim[j]
        pts = [a, b]
        for q in range(1, 6):
            t = q / 6
            pts.append((b[0] + (a[0] - b[0]) * t, b[1] + (a[1] - b[1]) * t,
                        b[2] - 0.2 * math.sin(math.pi * t)))
        o = mesh("scallop", pts, [tuple(range(len(pts)))], purple if i % 2 == 0 else gold)
        o.modifiers.new("s", "SOLIDIFY").thickness = 0.03
    # พระจันทร์เสี้ยวกับดาวบนยอด
    cyl(0.03, 0.35, (0, 0.05, 4.1), gold, n=8)
    bright = material("ffd76a", 1.6)
    plate(moon_pts(0.3), 0.08, (0, 0.05, 4.52), bright)
    plate(star_pts(0.13), 0.07, (0.16, 0.05, 4.52), bright)
    for x, z, r in ((-1.0, 2.3, 0.09), (-0.5, 2.22, 0.07), (0.5, 2.22, 0.07), (1.0, 2.3, 0.09)):
        cyl(0.008, 0.25, (x, -0.98, z + 0.2), gold, n=6)
        plate(star_pts(r), 0.04, (x, -0.98, z), bright)
    save("tarot_shop")


def tarot_table():
    start()
    cloth, trim = material("7a4ab8"), material(GOLD, 0.15, 0.2, 0.5)
    n, rows = 48, 7
    v, f = [(0, 0, 0.8)], []
    for r in range(rows + 1):
        t = r / rows
        for i in range(n):
            a = 2 * math.pi * i / n
            if r == 0:
                rad, z = 0.94, 0.8
            else:
                rad = 0.96 + 0.05 * t + 0.07 * t * math.sin(a * 12)
                z = 0.79 - 0.74 * t
            v.append((math.cos(a) * rad * 1.25, math.sin(a) * rad * 0.8, z))
    for i in range(n):
        f.append((0, 1 + i, 1 + (i + 1) % n))
        for r in range(rows):
            a, b = 1 + r * n + i, 1 + r * n + (i + 1) % n
            f.append((a, a + n, b + n, b))
    mesh("cloth", v, f, cloth, True)
    # ขอบทองกับดาวรอบโต๊ะ
    o = ring(0.96, 0.022, (0, 0, 0.8), trim, n=48)
    o.scale = (1.25, 0.8, 1)
    for i in range(9):
        a = math.pi * (1 + (i + 0.5) / 9)
        plate(star_pts(0.07), 0.02, (math.cos(a) * 1.3, math.sin(a) * 0.86, 0.42), trim)
    o = ring(0.62, 0.012, (0, 0, 0.802), trim, n=40)
    o.scale = (1.25, 0.8, 1)
    save("tarot_table")


def crystal_stand():
    start()
    gold = material(GOLD, 0.1, 0.5, 0.35)
    cyl(0.2, 0.06, (0, 0, 0.03), gold, 0.17, n=20, bevel=0.01)
    cyl(0.08, 0.08, (0, 0, 0.1), gold, 0.13, n=16)
    ring(0.15, 0.028, (0, 0, 0.15), gold)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        ball(0.035, (math.cos(a) * 0.18, math.sin(a) * 0.18, 0.05), gold, sub=1)
    save("crystal_stand")


def candles():
    start()
    wax, wax2 = material("f6ead2"), material("e9c6e8")
    flame, core = material("ffb04a", 3.0), material("fff2b8", 4.0)
    plate_m = material("c99a3e", 0, 0.5, 0.4)
    cyl(0.2, 0.025, (0, 0, 0.012), plate_m, 0.22, n=18)
    for x, y, h, r, m in ((-0.08, 0.03, 0.3, 0.055, wax), (0.07, 0.05, 0.21, 0.05, wax2), (0.01, -0.08, 0.13, 0.05, wax)):
        cyl(r, h, (x, y, 0.02 + h / 2), m, r * 0.92, n=12, bevel=0.008)
        ball(0.018, (x + r * 0.8, y - r * 0.4, 0.02 + h * 0.7), m, (1, 1, 2.6), 1)
        ball(0.028, (x, y, h + 0.075), flame, (1, 1, 1.9), 2)
        ball(0.014, (x, y, h + 0.06), core, (1, 1, 1.6), 1)
    save("candles")


def tent_drape():
    """ผ้าผนังด้านหลังในเต็นท์ + ผ้าระบายด้านบน"""
    start()
    curtain(9.0, 4.4, (0, 0, 0), material("4a2a7a"), waves=20, amp=0.09, rows=4)
    gold = material(GOLD, 0.1, 0.3, 0.5)
    sw = material("7a3f9e")
    for i in range(6):
        cx = -3.75 + i * 1.5
        v, f = [], []
        for r in range(5):
            for c in range(13):
                u = c / 12
                sag = 0.75 * math.sin(math.pi * u) * (0.35 + 0.65 * r / 4)
                v.append((cx + (u - 0.5) * 1.5, -0.16 - 0.1 * math.sin(math.pi * r / 4), 4.3 - r * 0.05 - sag))
        for r in range(4):
            for c in range(12):
                a = r * 13 + c
                f.append((a, a + 1, a + 14, a + 13))
        o = mesh("swag", v, f, sw, True)
        o.modifiers.new("s", "SOLIDIFY").thickness = 0.03
        ball(0.09, (cx - 0.75, -0.24, 4.2), gold)
        cyl(0.05, 0.28, (cx - 0.75, -0.24, 4.0), gold, 0.02, n=8)
    save("tent_drape")


def moon_mobile():
    start()
    glow = material("ffdf8a", 1.1)
    plate(moon_pts(0.34), 0.07, (0, 0, 0), glow)
    save("moon")
    start()
    plate(star_pts(0.16), 0.05, (0, 0, 0), material("ffe9a8", 1.3))
    save("star")


# ---------------------------------------------------------------- ฉากกลางคืน
def projector():
    start()
    body, dark = material("f2f3f7", 0, 0, 0.6), material("3a4056")
    box((0.42, 0.3, 0.16), (0, 0, 0.12), body, bevel=0.03, smooth=False)
    cyl(0.075, 0.08, (-0.09, 0.17, 0.13), dark, n=18, rot=(math.pi / 2, 0, 0))
    cyl(0.055, 0.09, (-0.09, 0.175, 0.13), material("cfe6ff", 2.5), n=18, rot=(math.pi / 2, 0, 0))
    for i in range(4):
        box((0.12, 0.012, 0.012), (0.11, -0.152, 0.08 + i * 0.03), dark)
    ball(0.012, (-0.14, -0.15, 0.17), material("6dff9a", 3), sub=1)
    for x in (-0.15, 0.15):
        cyl(0.025, 0.05, (x, -0.08, 0.025), dark, n=8)
    save("projector")


def popcorn():
    start()
    red, white = material("d8433f"), material("fbf6ea")
    n = 16
    for i in range(n):
        a, b = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        r0, r1 = 0.12, 0.18
        mesh("side", [(math.cos(a) * r0, math.sin(a) * r0, 0), (math.cos(b) * r0, math.sin(b) * r0, 0),
                      (math.cos(b) * r1, math.sin(b) * r1, 0.34), (math.cos(a) * r1, math.sin(a) * r1, 0.34)],
             [(0, 1, 2, 3)], red if i % 2 else white)
    corn = [material("fff3c8"), material("ffe08a")]
    for i in range(46):
        a, q = random.random() * 2 * math.pi, math.sqrt(random.random()) * 0.17
        ball(random.uniform(0.03, 0.045), (math.cos(a) * q, math.sin(a) * q, 0.34 + 0.09 * (1 - q / 0.17) + random.random() * 0.02),
             corn[i % 2], (1, 1, 0.85), 1, False, (random.random() * 3, random.random() * 3, 0))
    save("popcorn")


def blanket_bed():
    """เตียงนุ่ม ๆ ผ้าห่มพอง หมอนใหญ่ (ใช้ในฉากดูหนังและฉากฝัน)"""
    start()
    box((2.3, 2.3, 0.34), (0, 0, 0.17), material("a5693f"), bevel=0.05)
    box((2.2, 2.2, 0.26), (0, 0, 0.44), material("fbf6ee"), bevel=0.1)
    o = box((2.34, 1.5, 0.2), (0, -0.42, 0.56), material("f3a8bd"), bevel=0.09, smooth=True)
    sub = o.modifiers.new("sub", "SUBSURF")
    sub.levels = 2
    tex = bpy.data.textures.new("puff", "CLOUDS")
    tex.noise_scale = 0.45
    d = o.modifiers.new("d", "DISPLACE")
    d.texture, d.strength = tex, 0.14
    box((2.36, 0.26, 0.1), (0, 0.32, 0.67), material("fff6f0"), bevel=0.045, smooth=True)
    for x in (-0.55, 0.55):
        box((0.86, 0.5, 0.22), (x, 0.8, 0.68), material("cfe2fa"), rot=(0.22, 0, 0), bevel=0.1, smooth=True)
    save("bed_cozy")


def beanbag():
    start()
    c = material("5b8ff0")
    ball(0.62, (0, 0, 0.38), c, (1.05, 1.0, 0.62), 3)
    ball(0.44, (0, 0.3, 0.72), c, (1.0, 0.62, 0.8), 3)
    ball(0.045, (0, 0.36, 1.08), material("3a66c0"), sub=1)
    save("beanbag")


def arcade():
    """ตู้เกมเล็กข้างผนัง (จอว่างไว้ให้ Godot แปะภาพ)"""
    start()
    side, body, dark = material("ff6b9a"), material("3a3f78"), material("1a1c38")
    prof = [(-0.34, 0), (0.34, 0), (0.34, 1.75), (-0.22, 1.75), (-0.32, 1.45), (-0.12, 1.32), (-0.02, 0.92), (-0.4, 0.78), (-0.34, 0.6)]
    for s in (-1, 1):
        n = len(prof)
        v = [(s * 0.4 - 0.03, y, z) for y, z in prof] + [(s * 0.4 + 0.03, y, z) for y, z in prof]
        f = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
        mesh("side", v, f, side)
    box((0.76, 0.6, 0.62), (0, 0.03, 0.31), body)
    box((0.76, 0.3, 1.1), (0, 0.18, 1.18), body)
    box((0.76, 0.34, 0.06), (0, -0.2, 0.84), dark, rot=(0.36, 0, 0))
    box((0.76, 0.5, 0.26), (0, 0.06, 1.6), material("ffd34d", 0.9))
    box((0.66, 0.02, 0.44), (0, -0.06, 1.13), dark, rot=(-0.24, 0, 0))
    cyl(0.015, 0.1, (-0.2, -0.22, 0.92), material("c9d2de"), n=8)
    ball(0.035, (-0.2, -0.23, 0.98), material("ff4d5e", 0.6), sub=1)
    for i, c in enumerate(("5fe08a", "ffd34d", "5bb8ff")):
        cyl(0.03, 0.03, (0.04 + i * 0.1, -0.24, 0.89 + (i % 2) * 0.012), material(c, 0.8), n=10, rot=(0.36, 0, 0))
    save("arcade")


def study_desk():
    start()
    wood, leg = material("d9a878"), material("b98352")
    box((3.0, 1.15, 0.08), (0, 0, 0.78), wood, bevel=0.02)
    box((0.7, 1.0, 0.7), (1.05, 0, 0.38), leg, bevel=0.02)
    for i in range(3):
        box((0.6, 0.03, 0.2), (1.05, -0.51, 0.15 + i * 0.22), wood, bevel=0.01)
        ball(0.025, (1.05, -0.54, 0.15 + i * 0.22), material(GOLD, 0, 0.5, 0.4), sub=1)
    for y in (-0.48, 0.48):
        box((0.08, 0.08, 0.76), (-1.38, y, 0.38), leg)
    # กองหนังสือ + หนังสือเปิด + แก้วโกโก้
    z = 0.82
    for w, h, c, r in ((0.52, 0.09, "3f86d6", 0.1), (0.48, 0.07, "e0574f", -0.12), (0.44, 0.1, "4fa65e", 0.05), (0.4, 0.06, "f2c14e", 0.3)):
        box((w, 0.36, h), (-1.0, 0.2, z + h / 2), material(c), rot=(0, 0, r), bevel=0.012)
        box((w - 0.03, 0.34, h * 0.7), (-0.99, 0.185, z + h / 2), material("fbf6ea"), rot=(0, 0, r))
        z += h
    for s in (-1, 1):
        box((0.36, 0.46, 0.035), (s * 0.18, -0.16, 0.84), material("fffaf0"), rot=(0, -s * 0.1, 0), bevel=0.01)
        for i in range(5):
            box((0.26, 0.012, 0.004), (s * 0.18, -0.02 - i * 0.07, 0.862), material("9db2c8"), rot=(0, -s * 0.1, 0))
    cyl(0.08, 0.15, (0.72, -0.24, 0.9), material("ff8fa8"), 0.085, n=16)
    cyl(0.07, 0.01, (0.72, -0.24, 0.976), material("6a3f28"), n=16)
    ring(0.05, 0.014, (0.82, -0.24, 0.9), material("ff8fa8"), rot=(math.pi / 2, 0, 0), n=12)
    # ฟิกเกอร์สมองเล็ก ๆ (ของตั้งโต๊ะนักศึกษาพยาบาล)
    cyl(0.1, 0.04, (0.42, 0.28, 0.84), material("6a7a8e"), n=14)
    pink = material("f2a3b4")
    for i in range(14):
        a = i * 2.4
        ball(0.055, (0.42 + math.cos(a) * 0.055, 0.28 + math.sin(a) * 0.075, 0.93 + 0.04 * math.sin(i * 1.7)), pink, sub=1)
    save("study_desk")


def desk_lamp():
    start()
    m, d = material("f2b84a", 0, 0, 0.5), material("4a5570")
    cyl(0.15, 0.04, (0, 0, 0.02), d, 0.13, n=18, bevel=0.008)
    cyl(0.018, 0.42, (0.06, 0, 0.23), d, n=8, rot=(0, 0.3, 0))
    cyl(0.018, 0.36, (0.0, 0, 0.53), d, n=8, rot=(0, -1.0, 0))
    ball(0.03, (0.125, 0, 0.43), m, sub=1)
    cyl(0.17, 0.18, (-0.18, 0, 0.6), m, 0.05, n=18, rot=(0, 0.25, 0))
    ball(0.07, (-0.2, 0, 0.54), material("fff0c0", 4.0), sub=2)
    save("study_lamp")


def sheep():
    start()
    wool, face = material("fbf8f2", 0.05), material("4a4258")
    rnd = random.Random(3)
    ball(0.3, (0, 0, 0.46), wool, (1.25, 0.9, 0.9), 2)
    for i in range(34):
        z = 1 - 2 * (i + 0.5) / 34
        a = i * 2.39996
        q = math.sqrt(1 - z * z)
        ball(rnd.uniform(0.1, 0.13), (math.cos(a) * q * 0.36, math.sin(a) * q * 0.26, 0.46 + z * 0.25), wool, sub=1)
    ball(0.15, (-0.46, 0, 0.58), face, (1.1, 0.85, 1.0), 2)
    ball(0.12, (-0.4, 0, 0.72), wool, (1, 1, 0.7), 1)
    for s in (-1, 1):
        ball(0.055, (-0.4, s * 0.16, 0.62), face, (0.7, 1.5, 0.6), 1)
        ball(0.03, (-0.565, s * 0.075, 0.61), material("ffffff"), sub=1)
        ball(0.016, (-0.59, s * 0.078, 0.61), material("1f1d27"), sub=1)
        ball(0.022, (-0.57, s * 0.1, 0.55), material("f2a3b4"), sub=1)
        for x in (-0.2, 0.2):
            cyl(0.045, 0.26, (x, s * 0.12, 0.13), face, 0.05, n=8)
    ball(0.07, (0.42, 0, 0.52), wool, sub=1)
    save("sheep")


def cloud():
    start()
    m = material("cdc6f2", 0.06)
    rnd = random.Random(11)
    for x, y, z, r in ((0, 0, 0, 0.75), (-0.8, 0.05, -0.08, 0.58), (0.85, 0, -0.1, 0.6), (-1.45, 0, -0.18, 0.38), (1.5, 0.05, -0.2, 0.4),
                       (-0.35, 0.1, 0.32, 0.5), (0.42, 0.1, 0.28, 0.48)):
        ball(r, (x, y, z), m, (1, 0.85, 0.72), 2, True, (rnd.random(), rnd.random(), 0))
    save("cloud")


def fence():
    start()
    m = material("fff3dc", 0.08)
    for x in (-0.36, 0.0, 0.36):
        box((0.12, 0.07, 0.62), (x, 0, 0.31), m, bevel=0.02)
        plate([(-0.06, 0), (0.06, 0), (0, 0.1)], 0.07, (x, 0, 0.62), m)
    for z in (0.2, 0.44):
        box((1.0, 0.05, 0.08), (0, -0.05, z), material("f2cf9a"), bevel=0.015)
    save("dream_fence")


for fn in (tarot_shop, tarot_table, crystal_stand, candles, tent_drape, moon_mobile, projector, popcorn, blanket_bed,
           beanbag, arcade, study_desk, desk_lamp, sheep, cloud, fence):
    fn()
