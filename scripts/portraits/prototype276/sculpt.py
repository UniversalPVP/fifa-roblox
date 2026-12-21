"""Run with Blender 4.5 bpy, at the root of PLEIN AXE. CC0 sources in build/QA276."""

import gzip
import json
import random
from math import atan2, cos, exp, pi, sin, sqrt
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

q = Path("build/QA276")
m = (q / "base.obj").read_text()
p = np.array([list(map(float, x.split()[1:])) for x in m.splitlines() if x.startswith("v ")])


def fs(group):
    s = m.split("\ng " + group + "\n")[1].split("\ng ")[0]
    return np.array(
        [
            [int(t.split("/")[0]) - 1 for t in x.split()[1:]]
            for x in s.splitlines()
            if x.startswith("f ")
        ]
    )


def load(n):
    a = np.zeros_like(p)
    for row in gzip.decompress((q / (n + ".gz")).read_bytes()).decode().splitlines():
        if row and row[0].isdigit():
            i, x, y, z = row.split()
            a[int(i)] = [float(x), float(y), float(z)]
    return a


for name, t in [
    ("caucasian-male-young", 0.61),
    ("asian-male-young", 0.14),
    ("african-male-young", 0.25),
    ("chin-bones-incr", 0.21),
    ("l-cheek-bones-incr", 0.17),
    ("r-cheek-bones-incr", 0.17),
    ("l-ear-scale-decr", 0.26),
    ("r-ear-scale-decr", 0.26),
    ("l-cheek-volume-decr", 0.12),
    ("r-cheek-volume-decr", 0.12),
    ("chin-prominent-incr", 0.16),
    ("chin-width-incr", 0.15),
    ("head-square", 0.13),
    ("mouth-scale-horiz-incr", 0.08),
]:
    p += load(name) * t
eyes = p[fs("joint-l-eye")].mean((0, 1))
f = fs("body")
p -= np.array([0, eyes[1], 0.54])
vf = np.array(
    [
        [int(t.split("/")[1]) - 1 for t in x.split()[1:]]
        for x in m.split("\ng body\n")[1].split("\ng ")[0].splitlines()
        if x.startswith("f ")
    ]
)
uv = np.array([list(map(float, x.split()[1:3])) for x in m.splitlines() if x.startswith("vt ")])
keep = p[f].mean(1)[:, 1] > -1.37
f, uv = f[keep], uv[vf[keep]]
uv[:, :, 1] = 1 - uv[:, :, 1]

# Drop the shoulder loops. The rest-pose neck enters the collar.
p[:, 1] = np.maximum(p[:, 1], -1.355)
p[:, 0] *= 1 - 0.19 * np.clip((-p[:, 1] - 1.12) / 0.23, 0, 1)
ids, indices = np.unique(f, return_inverse=True)
points = p[ids]
faces = indices.reshape(-1, 4).tolist()
bpy.ops.wm.read_factory_settings(use_empty=True)


def mesh(name, verts, polys):
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts, [], polys)
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    for poly in data.polygons:
        poly.use_smooth = True
    return obj


master = mesh("AXE • Base", points.tolist(), faces)
layer = master.data.uv_layers.new(name="MakeHuman")
for loop, (x, y) in zip(layer.data, uv.reshape(-1, 2)):
    loop.uv = (x, 1 - y)
mat = bpy.data.materials.new(name="Derme • CC0")
mat.use_nodes = True
tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
tex.image = bpy.data.images.load(str((q / "young_lightskinned_male_diffuse2.png").resolve()))
tex.image.pack()
mat.node_tree.links.new(
    tex.outputs["Color"], mat.node_tree.nodes.get("Principled BSDF").inputs["Base Color"]
)
master.data.materials.append(mat)
master.shape_key_add(name="Basis")
for name, keys in {
    "Largeur visage": ["head-scale-horiz-incr"],
    "Hauteur visage": ["head-scale-vert-incr"],
    "Profondeur crâne": ["head-scale-depth-incr"],
    "Ovale": ["head-oval"],
    "Angle de mâchoire": ["head-square"],
    "Menton": ["chin-width-incr"],
    "Projection menton": ["chin-prominent-incr"],
    "Mandibule": ["chin-bones-incr"],
    "Largeur nez": ["nose-scale-horiz-decr"],
    "Largeur bouche": ["mouth-scale-horiz-incr"],
    "Lèvre haute": ["mouth-upperlip-height-incr"],
    "Lèvre basse": ["mouth-lowerlip-height-incr"],
    **{
        title: [side + base for side in ["l-", "r-"]]
        for title, base in [
            ("Pommettes", "cheek-bones-incr"),
            ("Volume joues", "cheek-volume-decr"),
            ("Oreilles", "ear-scale-decr"),
            ("Taille yeux", "eye-scale-incr"),
            ("Écart yeux", "eye-trans-out"),
        ]
    },
}.items():
    key = master.shape_key_add(name=name)
    delta = sum(load(k) for k in keys)[ids]
    for pt, x in zip(key.data, points + delta):
        pt.co = x
    key.slider_min = -0.45
    key.slider_max = 0.55
# Blender geometry is Y up, face toward positive Z. Rotate for navigation in Blender only.
master.rotation_euler[0] = pi / 2
bvh = BVHTree.FromPolygons(points.tolist(), faces)


def ray(origin, direction):
    loc, n, _idx, _d = bvh.ray_cast(Vector(origin), Vector(direction), 4)
    assert loc is not None, origin
    return loc, n


def skin(level, ratio):
    obj = master.copy()
    obj.data = master.data.copy()
    bpy.context.collection.objects.link(obj)
    obj.shape_key_clear()
    if ratio < 1:
        m = obj.modifiers.new("Reduction", "DECIMATE")
        m.ratio = ratio
        m.use_collapse_triangulate = True
    m = obj.modifiers.new("Triangles", "TRIANGULATE")
    o = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    data = o.to_mesh()
    shape = Shape()
    for poly in data.polygons:
        tri = []
        for j in poly.loop_indices:
            loop = data.loops[j]
            vp = data.vertices[loop.vertex_index]
            x, y, z = vp.co
            u, v = data.uv_layers.active.data[j].uv
            u, v = u * 2048, (1 - v) * 2048
            # Two islands, with room for filtering across the nape. Do not mix the
            # original neck coordinates with a fallback coordinate on the forehead.
            if 539 < u < 1020 and 44 < v < 200:
                u += 770
                v += 1725
            elif 1300 < u < 2047 and 360 < v < 1755:
                pass
            elif v > 1760 and u > 1500:
                u, v = 1930, 1840
            elif u < 320 and 745 < v < 936:
                u, v = 2010, 1840
            else:
                raise ValueError((level, u, v))
            u, v = (u - 1280) / 768, (v - 336) / 1600
            clr = (239, 223, 213)
            # Sideburn shadow on the anatomical skin. Neutralise the scalp above.
            a = atan2(x, z)
            diff = y - line(a)
            fade = smooth((diff + 0.096) / 0.116)
            beard = smooth((-y - 0.41 - 0.21 * max(0, z)) / 0.36) * smooth((z - 0.12) / 0.52)
            pigment = 1 - 0.17 * beard
            if z > 0.87 and abs(x) < 0.245 and -0.83 < y < -0.56:
                pigment = 1
            tone = [round(c * pigment * (1 - 0.79 * fade)) for c in clr]
            tri.append(shape.vert(vp.co, vp.normal, tone, (u, v)))
        shape.tris.append(tri)
    o.to_mesh_clear()
    bpy.data.objects.remove(obj, do_unlink=True)
    return shape


class Shape:
    def __init__(self):
        self.verts = []
        self.tris = []
        self.reg = {}

    def vert(self, pos, n, c, uv=(0.0, 0.0)):
        v = tuple(round(float(x), 6) for x in (*pos, *n, *uv)) + tuple(
            int(max(0, min(255, x))) for x in c
        )
        if v not in self.reg:
            self.reg[v] = len(self.verts)
            self.verts.append(v)
        return self.reg[v]

    def tri(self, a, b, c):
        self.tris.append([a, b, c])

    def join(self, a, b, wrap=False):
        for j in range(len(a) if wrap else len(a) - 1):
            k = (j + 1) % len(a)
            self.tri(a[j], a[k], b[j])
            self.tri(b[j], a[k], b[k])

    def export(self, name):
        import base64
        import struct

        raw = bytearray(struct.pack("<HH", len(self.verts), len(self.tris)))
        for x, y, z, nx, ny, nz, u, v, r, g, b in self.verts:
            raw.extend(
                struct.pack(
                    "<6h2H3B",
                    *(round(x * 16000) for x in [x, y, z, nx, ny, nz]),
                    round(u * 65535),
                    round(v * 65535),
                    r,
                    g,
                    b,
                )
            )
        for t in self.tris:
            raw.extend(struct.pack("<3H", *t))
        (out / (name + ".luau")).write_text('return "' + base64.b64encode(raw).decode() + '"\n')
        return len(self.tris)


def smooth(t):
    t = max(0, min(t, 1))
    return t * t * (3 - 2 * t)


def gauss(t):
    return exp(-t * t)


def line(a):
    # Recession over the temples, a small peak at the hairline, and a curved nape.
    t = abs(a)
    return (
        0.52
        - 0.035 * gauss(a / 0.20)
        - 0.08 * smooth((t - 0.34) / 0.44)
        - 0.31 * smooth((t - 0.62) / 0.51)
        + 0.068 * gauss((t - 1.42) / 0.24)
        - 0.54 * smooth((t - 1.49) / 1.01)
        + 0.018 * sin(7 * a + 0.9)
        + 0.008 * sin(17 * a)
    )


def face_details(level):
    shape = Shape()
    for side in [-1, 1]:
        center = Vector((side * eyes[0], -0.026, 0.751))
        rim = None
        for a, clr in (
            [
                (0, (16, 12, 10)),
                (0.152, (18, 14, 12)),
                (0.18, (72, 43, 22)),
                (0.265, (101, 66, 34)),
                (0.324, (50, 32, 20)),
                (0.354, (32, 23, 19)),
                (0.378, (173, 155, 134)),
                (0.68, (203, 183, 165)),
                (1.09, (133, 93, 76)),
                (1.67, (82, 46, 34)),
            ]
            if level == 0
            else [
                (0, (17, 11, 9)),
                (0.3, (67, 42, 19)),
                (0.37, (54, 31, 20)),
                (0.42, (178, 154, 132)),
                (1.5, (96, 64, 52)),
            ]
        ):
            ring = []
            n = [25, 15, 8][level]
            for j in range(n):
                b = j * pi * 2 / n
                normal = Vector((cos(b) * sin(a), sin(b) * sin(a), cos(a)))
                pos = center + normal * 0.155
                # Keep the lower hemisphere behind the lower orbital rim.
                pos.z -= 0.022 * smooth((-pos.y - 0.047) / 0.034)
                value = (1 + 0.14 * sin(j * 27.43) if 0.17 < a < 0.34 else 1) * (
                    0.78 if normal.y > 0.11 else 1
                )
                color = [x * value for x in clr]
                if 0.17 < a < 0.33 and j == round(n * 0.36):
                    color = [226, 221, 202]
                ring.append(shape.vert(pos, normal, color))
            if rim:
                if a < 0.31 and len(set(rim)) == 1:
                    for j in range(n):
                        shape.tri(rim[0], ring[j], ring[(j + 1) % n])
                else:
                    shape.join(rim, ring, True)
            rim = ring
        # Brows follow two contact curves on the frontal bone.
        rand = random.Random(67 + side)

        def brow(u, h, side=side):
            x = side * (0.113 + 0.37 * u)
            y = (
                0.105
                + 0.055 * sin(2.98 * u)
                - 0.012 * u
                + (0.048 - 0.036 * u) * (0.32 + 0.68 * smooth(u / 0.17)) * h
            )
            pos, norm = ray((x, y, 1.56), (0, 0, -1))
            return pos + norm * 0.004, norm

        prev = None
        for i in range([22, 13, 7][level] + 1):
            t = i / [22, 13, 7][level]
            pts = []
            for a in [-0.5, 0.5]:
                pos, norm = brow(t, a + 0.049 * rand.uniform(-1, 1))
                pts.append(shape.vert(pos, norm, (66 + 16 * a, 41 + 9 * a, 32 + 7 * a)))
            if prev:
                shape.join(prev, pts)
            prev = pts
        if level == 0:
            for i in range(43):
                u = i / 47
                l = rand.uniform(0.025, 0.10)
                y = rand.uniform(-0.61, -0.37)
                shape.tri(
                    *[
                        shape.vert(*brow(t, h), (38, 27, 19))
                        for t, h in [(u, y), (u + 0.04, y), (u + l, 0.61 + rand.random() * 0.15)]
                    ]
                )
        if level < 2:
            prev = None
            for i in range(19):
                t = i / 18
                x = 0.171 + t * 0.267
                y = -0.014 + 0.037 * sin(t * pi) + 0.007 * t
                pos, norm = ray((x * side, y, 1.52), (0, 0, -1))
                row = [
                    shape.vert(pos + Vector((0, k * 0.007, 0.006)), norm, (45, 26, 19))
                    for k in [-0.4, 0.8]
                ]
                if prev:
                    shape.join(prev, row)
                prev = row
    return shape


def top(a, t):
    a = (a + pi) % (pi * 2) - pi
    root, n = ray((0, line(a), 0), (sin(a), 0, cos(a)))
    alpha = atan2(root.y - 0.10, sqrt(root.x**2 + root.z**2))
    u = alpha + (pi / 2 - alpha) * t
    b = a - 0.55 * t + 0.09 * sin(t * pi) * cos(3 * a)
    normal = Vector((cos(u) * sin(b), sin(u), cos(u) * cos(b)))
    pos, n = ray((0, 0.10, 0), normal)
    # Sweep from the right temple across the brow into the crown.
    front = smooth((cos(b) - 0.37) / 0.55)
    crown = smooth((pos.y - 0.38) / 0.58)
    peak = smooth(t / 0.32)
    wave = (0.093 * front * gauss((t - 0.36) / 0.39) + 0.035) * smooth((1 - t) / 0.62)
    ripple = (
        0.017 * sin(21 * a + 3.1 * t) + 0.010 * cos(33 * a - 3 * t) + 0.005 * sin(45 * a)
    ) * smooth((1 - t) / 0.25)
    lift = (
        0.012 + 0.054 * crown + wave + ripple - 0.033 * gauss((a - 0.59) / 0.095) * front * (1 - t)
    )
    pos += n * (lift * peak + 0.009 * (1 - smooth(t / 0.10)))
    pos.x -= 0.056 * peak * crown
    pos.y += 0.019 * peak * crown
    return pos, n


def hair(level):
    s = Shape()
    across, rows = [(60, 17), (39, 10), (24, 7)][level]
    prev = None
    for i in range(rows):
        t = i / rows
        pts = []
        for j in range(across):
            a = 2 * pi * j / across
            pos, n = top(a, t)
            k = (0.89 + 0.10 * sin(a * 22) + 0.081 * cos(a * 9)) * smooth(t / 0.35) + 0.63 * (
                1 - smooth(t / 0.35)
            )
            pts.append(s.vert(pos, n, (42 * k, 29 * k, 23 * k), (t, j / across)))
        if prev:
            s.join(prev, pts, True)
        prev = pts
    pos, n = top(0, 1)
    idx = s.vert(pos, n, (37, 26, 22), (0.5, 1))
    for j in range(across):
        s.tri(prev[j], prev[(j + 1) % across], idx)
    rnd = random.Random(277)
    for i in range([209, 45, 0][level]):
        a = rnd.uniform(-1.06, 1.05) if i < 109 else rnd.uniform(-pi, pi)
        b0 = 0 if i % 4 == 0 else rnd.uniform(0.01, 0.5)
        end = min(0.975, b0 + rnd.uniform(0.33, 0.74))
        w = rnd.uniform(0.007, 0.039) if i % 4 else 0.005
        height = rnd.uniform(0.008, 0.060)
        light = rnd.uniform(0.63, 1.48)
        bend = rnd.uniform(-0.135, 0.069)
        prev = None
        steps = 5 if level else 9
        for j in range(steps + 1):
            t = j / steps
            b = b0 + (end - b0) * t
            c = a + bend * sin(t * pi) + 0.027 * sin(a * 7 + t * 4)
            pos, n = top(c, b)
            n = n.normalized()
            tangent = top(c, min(b + 0.012, 1))[0] - pos
            side = tangent.cross(n).normalized()
            pos += n * (height * sin(t * pi) ** 0.7 + 0.004 - 0.009 * (abs(2 * t - 1) ** 6))
            row = []
            for sign in (-1, 1):
                pt = pos + side * sign * w * (0.93 - 0.88 * t**3)
                col = (1 + 0.14 * sign) * light * (0.67 + 0.33 * sin(t * pi))
                row.append(
                    s.vert(
                        pt,
                        (n + sign * 0.25 * side).normalized(),
                        (48 * col, 34 * col, 26 * col),
                        ((j / steps), 0.5 + 0.47 * sign),
                    )
                )
            if prev:
                s.join(prev, row)
            prev = row
    return s


out = q / "Proto" / "Data"
out.mkdir(parents=True, exist_ok=True)
report = {}
for level, r in enumerate([1, 0.468, 0.138]):
    body = skin(level, r)
    eyesmesh = face_details(level)
    cap = hair(level)
    report[level] = {}
    for name, part in [("Skin", body), ("Details", eyesmesh), ("Hair", cap)]:
        report[level][name] = part.export(name + str(level))
        if level == 0 and name != "Skin":
            display = mesh(name, [v[:3] for v in part.verts], part.tris)
            display.rotation_euler[0] = pi / 2
            palette = display.data.color_attributes.new(
                name="Pigment", type="BYTE_COLOR", domain="POINT"
            )
            for pt, v in zip(palette.data, part.verts):
                pt.color_srgb = tuple(x / 255 for x in v[8:]) + (1,)
            shader = bpy.data.materials.new(name=name)
            shader.use_nodes = True
            attr = shader.node_tree.nodes.new("ShaderNodeVertexColor")
            attr.layer_name = "Pigment"
            shader.node_tree.links.new(
                attr.outputs["Color"],
                shader.node_tree.nodes.get("Principled BSDF").inputs["Base Color"],
            )
            display.data.materials.append(shader)
    print(level, report[level], sum(report[level].values()))
(q / "mesh.json").write_text(json.dumps(report))
bpy.ops.wm.save_as_mainfile(filepath=str((q / "AXE-01.blend").resolve()))
