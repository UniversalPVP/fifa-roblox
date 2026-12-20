"""Paired image-space checks, not a measure of recognition or identification."""

import json
from pathlib import Path

import numpy as np
from fit_clubs import base, load, marks, marks_by_id
from PIL import Image
from skin_review import compare, patches

root = Path("build/QA270")
old = load(base / "Skin88.json")
now, skin = {}, {}
for sheet in sorted((root / "Valides").glob("???.json")):
    with Image.open(sheet.with_suffix(".jpg")) as frame:
        im = np.asarray(frame.convert("RGB"))
    h, w = im.shape[:2]
    for i, (uid, *_) in enumerate(load(sheet)):
        row, col = divmod(i, 3)
        face = np.ascontiguousarray(
            im[
                round(row * h / 5) : round((row + 1) * h / 5),
                round(4 * col * w / 12) : round((4 * col + 1) * w / 12),
            ]
        )
        assert uid not in now
        now[uid] = marks(face)
        skin[uid] = {**old[uid], "shot": patches(face)}
        assert now[uid] and skin[uid]["shot"], uid

assert now.keys() == marks_by_id.keys() == old.keys()
ids = sorted(set(now) - {"J1004725"})
results = {}
for k in (
    "mouthWidth",
    "upper",
    "lower",
    "opening",
    "eyeSpacing",
    "eyeWidth",
    "eyeToChin",
    "noseWidth",
    "noseY",
    "mouthY",
    "jaw45",
    "jaw65",
    "jaw80",
    "jaw90",
):
    previous = np.array([marks_by_id[u]["model"][k] for u in ids])
    actual = np.array([now[u][k] for u in ids])
    target = np.array([marks_by_id[u]["target"][k] for u in ids])
    a, b = np.abs(previous - target) * 100, np.abs(actual - target) * 100
    results[k] = {
        "old": round(float(np.median(a)), 3),
        "new": round(float(np.median(b)), 3),
        "better": int(np.sum(b < a)),
    }
report = {
    "tested": len(ids),
    "measures": results,
    "units": "median absolute residual in percent of cheek width",
}
(root / "morph-audit-Valides.json").write_text(json.dumps(report, indent=2))
(root / "Valides-report.json").write_text(json.dumps(compare(old, skin)))
print(len(ids), results["mouthWidth"], compare(old, skin)["skin"])
