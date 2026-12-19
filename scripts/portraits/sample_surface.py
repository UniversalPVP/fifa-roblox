"""Measure original, non-textured club surfaces offline. No photos or raw landmarks exported."""

import json
from pathlib import Path

import numpy as np
from analyse import extract, people

folder = Path("build/Atelier250/sections")
folder.mkdir(exist_ok=True)
# Rows relative to the glabella, positive downward. Columns run from
# the central plane to the cheek. Average both sides to reject yaw noise.
Y = [
    -0.34,
    -0.22,
    -0.125,
    -0.065,
    0.0,
    0.068,
    0.14,
    0.21,
    0.29,
    0.355,
    0.425,
    0.5,
    0.59,
    0.69,
    0.77,
]
X = [0, 0.05, 0.095, 0.145, 0.207, 0.284, 0.369, 0.438]
gx, gy = np.meshgrid(X, Y)
stations = np.stack([gx.ravel(), gy.ravel()], axis=1)


def measure(p):
    # Align to stable bony landmarks, preserving measured proportions
    # separately from expression-sensitive changes around the mouth.
    top, bottom = -p[10, 1], p[152, 1]
    if not (0.18 < top < 0.78 and 0.48 < bottom < 1.24):
        return None
    y = np.where(p[:, 1] < 0, p[:, 1] * (0.41 / top), p[:, 1] * (0.80 / bottom))
    x = abs(p[:, 0])
    uv = np.stack([x, y], axis=1)[:468]
    diff = stations[:, None, :] - uv[None, :, :]
    d = (diff**2).sum(axis=-1)
    weights = np.exp(-d / (0.058**2))
    z = (weights @ p[:468, 2]) / np.maximum(weights.sum(axis=1), 1e-10)
    jaw = [
        abs(p[a, 0] - p[b, 0])
        for a, b in [
            (109, 338),
            (67, 297),
            (162, 389),
            (127, 356),
            (234, 454),
            (93, 323),
            (132, 361),
            (58, 288),
            (172, 397),
            (136, 365),
            (150, 379),
            (149, 378),
            (148, 377),
        ]
    ]
    return np.concatenate([z, jaw, [top, bottom]])


if __name__ == "__main__":
    for i, (uid, row) in enumerate(people.items()):
        cache = folder / (uid + ".json")
        keys = [p["sha256"] for p in row["photos"]]
        if cache.exists() and json.loads(cache.read_text())["hashes"] == keys:
            continue
        votes = []
        for f in row["photos"]:
            r = extract(uid, f, surface=True)
            if "surface" not in r or "dos" in f["vue"].lower():
                continue
            q = (
                min(1, r["width"] / 128)
                * max(0.05, 1 - r["yaw"] / 68)
                * max(0.15, 1 - r["pitch"] / 65)
            )
            if r["width"] <= 27 or r["yaw"] >= 51 or q <= 0.095:
                continue
            grid = measure(r["surface"])
            if grid is not None and np.isfinite(grid).all():
                votes.append((q, grid))
        record = {"hashes": keys, "used": len(votes)}
        if votes:
            grid = np.average(
                [v[1] for v in votes], axis=0, weights=[v[0] ** 2 for v in votes]
            )
            record.update(
                grid=grid.round(6).tolist(), score=round(max(v[0] for v in votes), 4)
            )
        cache.write_text(json.dumps(record))
        if i % 400 == 0:
            print(i, uid, len(votes), flush=True)
