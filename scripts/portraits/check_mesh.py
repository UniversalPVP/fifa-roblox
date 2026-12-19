"""Inspect the actual client mesh read-back, without adding geometry or painting over the result."""

import base64
import json
import math
import pathlib
import sys

import bpy
import numpy as np
import zstandard
from mathutils import Vector
from mathutils.bvhtree import BVHTree

where = pathlib.Path(sys.argv[1]).resolve().parent
label = pathlib.Path(sys.argv[1]).stem
dec = base64.b64decode
parts = json.loads(
    zstandard.ZstdDecompressor().decompress(
        dec((where / (label + ".zst64")).read_bytes()), max_output_size=50000000
    )
)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = "CYCLES"
sc.cycles.samples = 6
sc.cycles.use_denoising = True
sc.cycles.max_bounces = 2
sc.cycles.transparent_max_bounces = 12
sc.render.resolution_percentage = 100
sc.render.resolution_x = sc.render.resolution_y = 480
sc.world = bpy.data.worlds.new("Studio")
sc.world.use_nodes = True
sc.world.node_tree.nodes["Background"].inputs[0].default_value = (0.24, 0.32, 0.38, 1)
sc.world.node_tree.nodes["Background"].inputs[1].default_value = 0.44
report = {}
objs = {}
for a in parts:
    name = a["name"]
    V = np.frombuffer(dec(a["v"]), "<f4").reshape(-1, 3)
    F = np.frombuffer(
        dec(a["f"]), [("idx", "<u2"), ("u", "<f4"), ("v", "<f4"), ("rgb", "3u1")]
    )
    assert (
        np.isfinite(V).all() and np.isfinite(F["u"]).all() and np.isfinite(F["v"]).all()
    )
    I = F["idx"].reshape(-1, 3)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(V.tolist(), [], I.tolist())
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    sc.collection.objects.link(obj)
    objs[name] = obj
    uv = mesh.uv_layers.new()
    UV = np.column_stack([F["u"], F["v"]])
    uv.data.foreach_set("uv", UV.ravel())
    clr = mesh.color_attributes.new(name="Skin", type="FLOAT_COLOR", domain="CORNER")
    rgb = np.array(F["rgb"] / 255, dtype=np.float32)
    rgb = rgb * np.array(list(bytes.fromhex(a["tint"]))) / 255
    clr.data.foreach_set(
        "color", np.column_stack([rgb**2.2, np.ones(len(rgb))]).astype("f").ravel()
    )
    for p in mesh.polygons:
        p.use_smooth = True
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mesh.materials.append(mat)
    n = mat.node_tree.nodes
    link = mat.node_tree.links.new
    bs = n["Principled BSDF"]
    bs.inputs["Roughness"].default_value = 0.71
    col = n.new("ShaderNodeVertexColor")
    col.layer_name = "Skin"
    result = col.outputs[0]
    for key in ["tex", "rough", "normal"]:
        if key not in a:
            continue
        x, y, b = a[key]
        img = bpy.data.images.new(name + key, width=x, height=y, alpha=True)
        if key != "tex":
            img.colorspace_settings.name = "Non-Color"
        rgba = np.frombuffer(dec(b), np.uint8).reshape(y, x, 4)[::-1].astype("f") / 255
        if key == "tex":
            rgba[:, :, :3] **= 2.2
        img.pixels.foreach_set(rgba.ravel())
        img.pack()
        t = n.new("ShaderNodeTexImage")
        t.image = img
        if key == "tex":
            mix = n.new("ShaderNodeMixRGB")
            # Overlay keeps the vertex tint visible under cutaneous pigment.
            if a.get("overlay"):
                mix.blend_type = "MIX"
                link(t.outputs[1], mix.inputs[0])
            else:
                mix.blend_type = "MULTIPLY"
                mix.inputs[0].default_value = 1
            link(result, mix.inputs[1])
            link(t.outputs[0], mix.inputs[2])
            result = mix.outputs[0]
            if name == "Fibres":
                link(t.outputs[1], bs.inputs["Alpha"])
        elif key == "rough":
            link(t.outputs[0], bs.inputs["Roughness"])
        else:
            nm = n.new("ShaderNodeNormalMap")
            link(t.outputs[0], nm.inputs["Color"])
            link(nm.outputs[0], bs.inputs["Normal"])
    link(result, bs.inputs["Base Color"])
    f3 = V[I]
    f2 = UV.reshape(-1, 3, 2)
    area = np.linalg.norm(np.cross(f3[:, 1] - f3[:, 0], f3[:, 2] - f3[:, 0]), axis=1)
    uvA = np.cross(f2[:, 1] - f2[:, 0], f2[:, 2] - f2[:, 0])
    if "tex" in a and "overlay" in a:
        assert (np.abs(uvA) >= 1e-10).all(), f"Collapsed texture coordinates on {name}"
    report[name] = {
        "verts": len(V),
        "tris": len(I),
        "min": V.min(axis=0).tolist(),
        "max": V.max(axis=0).tolist(),
        "degenerate": int((area < 1e-10).sum()),
        "collapsedUV": int((np.abs(uvA) < 1e-10).sum()),
        "UVsign": [int((uvA < 0).sum()), int((uvA > 0).sum())],
        "tex": {k: a[k][:2] for k in ["tex", "rough", "normal"] if k in a},
        "repair": mesh.validate(),
    }
    if name == "Visage sculpté":
        tree = BVHTree.FromPolygons(V.tolist(), I.tolist(), all_triangles=True)
for name in ["Coiffure", "Fibres"]:
    mesh = objs[name].data
    ds = []
    for v in mesh.vertices:
        p, n, i, dist = tree.find_nearest(v.co)
        ds.append((v.co - p).dot(n))
    report[name]["skinDistancePercentiles"] = np.percentile(
        ds, [0, 1, 25, 50, 95, 99, 100]
    ).tolist()
print(report)
(where / (label + ".stats.json")).write_text(
    json.dumps(report, indent=2, ensure_ascii=False), encoding="utf8"
)
for loc, energy, sz in [
    ((-0.8, -1.6, 1.3), 49, 1.2),
    ((1.2, -1, 0.3), 17, 1.8),
    ((0.6, 0.9, 0.95), 41, 0.84),
]:
    bpy.ops.object.light_add(type="AREA", location=loc)
    ob = bpy.context.object
    ob.data.energy = energy
    ob.data.shape = "DISK"
    ob.data.size = sz
    ob.rotation_euler = (-ob.location).to_track_quat("-Z", "Y").to_euler()
bpy.ops.object.camera_add()
cam = sc.camera = bpy.context.object
cam.data.type = "ORTHO"


def pose(az, el, z, span):
    r, h = math.radians(az), math.radians(el)
    center = Vector((0, 0.018, z))
    cam.location = (
        center
        + Vector((math.sin(r) * math.cos(h), -math.cos(r) * math.cos(h), math.sin(h)))
        * 2
    )
    cam.rotation_euler = (center - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.ortho_scale = span


pose(0, 0, 0, 0.79)
sc.render.image_settings.file_format = "PNG"
bpy.ops.wm.save_as_mainfile(filepath=str(where / (label + ".blend")))
for k, v in enumerate(
    [
        (0, 0, -0.015, 0.82),
        (-36, 3, -0.015, 0.82),
        (90, 0, -0.015, 0.85),
        (-90, 0, -0.015, 0.85),
        (180, 0, -0.01, 0.85),
        (0, 89, 0.03, 0.85),
        (0, -3, -0.1, 0.52),
        (-15, 8, 0.15, 0.4),
        (65, 2, 0.07, 0.53),
        (172, 0, 0.018, 0.56),
    ]
):
    pose(*v)
    sc.render.filepath = str(where / (label + str(k) + ".png"))
    bpy.ops.render.render(write_still=True)
