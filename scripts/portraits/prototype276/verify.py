"""Inspect the Blender keys and the exact buffers consumed by Studio."""

import base64
import json
from pathlib import Path

import bpy
import numpy as np

q = Path("build/QA276")
bpy.ops.wm.open_mainfile(filepath=str((q / "AXE-01.blend").resolve()))
obj = bpy.data.objects["AXE • Base"]
keys = obj.data.shape_keys.key_blocks
print(len(keys) - 1, "morphs")


def coords(k):
    x = np.zeros(len(k.data) * 3, np.float32)
    k.data.foreach_get("co", x)
    return x.reshape(-1, 3)


base = coords(keys[0])
d = [np.linalg.norm(coords(key) - base, axis=1).max() for key in list(keys)[1:]]
assert len(d) == 17 and min(d) > 0
assert all(
    im.packed_file for im in bpy.data.images if im.source == "FILE" and im.name.startswith("young_")
)
print("Amplitude", min(d), max(d))
for lod, values in json.loads((q / "mesh.json").read_text()).items():
    total = sum(values.values())
    if lod == "0":
        assert (
            7000 <= values["Skin"] + values["Details"] <= 10000 and 3000 <= values["Hair"] <= 6000
        )
    elif lod == "1":
        assert 4000 <= total <= 6000
    else:
        assert lod == "2" and total <= 1700
    for kind, n in values.items():
        b = base64.b64decode((q / "Proto/Data" / (kind + lod + ".luau")).read_text().split('"')[1])
        nv, nt = map(int, np.frombuffer(b, "<u2", 2))
        verts = np.frombuffer(
            b, np.dtype([("co", "<i2", 6), ("uv", "<u2", 2), ("color", "u1", 3)]), nv, 4
        )
        tris = np.frombuffer(b, "<u2", nt * 3, 4 + 19 * nv).reshape(-1, 3)
        assert nt == n and tris.max() < nv and np.isfinite(verts["co"]).all()
        a, x, y = (verts["co"][tris][:, :, :3].astype(float)[:, k] for k in range(3))
        assert np.all(np.linalg.norm(np.cross(x - a, y - a), axis=1) > 0), (kind, lod)
        print(kind, lod, n)
