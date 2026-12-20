"""Screen actual Studio sheets for missing meshes and cold casts.

The crown band is a diagnostic region, not a hair segmentation. It can
include skin and accessories, especially for a bald or very short cut.
Never feed a screen colour back into the portrait recipe.
"""
import base64
import csv
import json
from pathlib import Path

import cv2 as cv
import numpy as np

ROOT = Path("build/QA272")


def scan(stage, order):
    results = {}
    missing = []
    for n in range(1, 167):
        manifest = ROOT / stage / f"{n:03}.json"
        ids = [row[0] for row in json.loads(manifest.read_bytes())]
        assert ids == order[(n - 1) * 24:n * 24], manifest
        jpeg = manifest.with_suffix(".jpg").read_bytes()
        packed = manifest.with_suffix(".b64")
        if packed.is_file():
            assert jpeg == base64.b64decode(packed.read_bytes()), packed
        image = cv.imdecode(np.frombuffer(jpeg, np.uint8), cv.IMREAD_COLOR)
        assert image.shape == (960, 1920, 3), manifest
        tiles = image.reshape(8, 120, 3, 5, 128, 3).transpose(0, 2, 3, 1, 4, 5)
        tiles = tiles.reshape(24, 5, 120, 128, 3)[:len(ids)].astype(np.int16)
        grey = np.median(tiles[:, :, :6, :8, :], axis=(2, 3, 4), keepdims=True)
        b, g, r = (tiles[..., k] for k in range(3))
        bg = grey[..., 0].astype(np.int16)
        subject = ((np.abs(r - g) > 9) | (np.abs(b - g) > 9) | (np.abs(b - r) > 9)
                   | (np.abs(g - bg) > 16) | (np.abs(b - bg) > 16) | (np.abs(r - bg) > 16))
        fill = subject[:, :, 23:90, 36:92].mean(axis=(2, 3))
        for i, a in zip(*np.where(fill < 0.30)):
            missing.append((ids[i], n, int(a)))
        # Check the mid-tones at the crown in front, left, right and back.
        band = tiles[:, (0, 2, 3, 4), 21:40, 48:80, :]
        mask = subject[:, (0, 2, 3, 4), 21:40, 48:80]
        for uid, crop, choose in zip(ids, band, mask):
            pixels = crop[choose]
            if len(pixels) < 60:
                results[uid] = ("", None)
                continue
            b, g, r = np.rint(np.median(pixels, axis=0)).astype(int)
            cold = bool(b > r + 7 or (b > g + 8 and r > g + 7) or g > r + 9)
            results[uid] = (f"{r:02X}{g:02X}{b:02X}", cold)
    return results, missing


def main():
    order = json.loads((ROOT / "cohorte.json").read_bytes())["order"]
    before, old_missing = scan("Avant", order)
    after, new_missing = scan("Apres", order)
    assert len(before) == len(after) == len(set(order)) == 3967
    with (ROOT / "Trace/teintes_studio.csv").open("w", encoding="utf-8-sig", newline="") as stream:
        writer = csv.writer(stream, delimiter=";")
        writer.writerow(["uid","sommet_avant","alerte_avant","sommet_apres","alerte_apres"])
        for uid in order:
            writer.writerow([uid, *before[uid], *after[uid]])
    for stage, rows, missing in (("avant",before,old_missing),("après",after,new_missing)):
        flagged = [uid for uid, (_, cold) in rows.items() if cold]
        print(stage, "vues incomplètes", len(missing), missing[:10],
              "couleurs à examiner", len(flagged), flagged[:12],
              "exclus", sum(c is None for _, c in rows.values()))
    for uid in ("J351749","J367149","J397486","J789533"):
        print(uid, before[uid], after[uid])
    assert not old_missing and not new_missing


if __name__ == "__main__":
    main()
