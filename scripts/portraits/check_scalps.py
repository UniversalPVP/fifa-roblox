"""Compare aligned hair silhouettes on the actual neutral Studio sheets.

The subject key comes from the sorted gallery index. No identity matching.
Freeze the earlier sheets until both versions have been analysed. All source
photos, semantic masks and per-subject diagnostics stay on the workstation.
"""

import argparse
import csv
import json
import os
import time
from pathlib import Path

import cv2 as cv
import numpy as np
from analyse import face, mask_data, read

WORK = Path(os.environ.get("PA_WORK", "build/QA265"))
MASK = Path("build/QA263/audit/mask")


def silhouette(im):
    h, w = im.shape[:2]
    points = face.detect(read(im)).face_landmarks
    if len(points) != 1:
        return None
    a = np.float32([[p.x * w, p.y * h] for p in points[0]])
    axis = a[263] - a[33]
    axis /= max(1.0, np.linalg.norm(axis))
    scale = float((a[454] - a[234]) @ axis)
    if not 30 < scale < 160:
        return None
    down = np.float32([-axis[1], axis[0]])
    # Same nasal root, cheek width and roll correction as the reference mask.
    rect = np.float32(
        [
            a[168] + scale * (i * axis + j * down)
            for i, j in [(-1, -1.1), (1, -1.1), (-1, 1.25)]
        ]
    )
    warp = cv.getAffineTransform(rect, np.float32([[0, 0], [256, 0], [0, 300]]))
    aligned = cv.warpAffine(im, warp, (256, 300), borderValue=(232, 232, 232))
    return mask_data(aligned)[:151] == 1


def compare(render, ref):
    if render is None:
        return None
    union = np.count_nonzero(render | ref)
    if union < 120:
        return None
    return round(np.count_nonzero(render & ref) / union, 5)


def sheet(path):
    rgb = cv.cvtColor(cv.imread(str(path)), cv.COLOR_BGR2RGB)
    assert rgb.shape == (852, 1920, 3)
    return rgb


def audit(previous, wait, retakes):
    records = json.loads((WORK / "photo_audit.json").read_text(encoding="utf-8-sig"))
    indices = sorted(records)
    scores = []
    cache = WORK / "mask-comparison"
    cache.mkdir(exist_ok=True)
    for page in range(1, 1 + (len(indices) + 19) // 20):
        name = f"PA{page:03}"
        new = WORK / "Envoi/Planches" / (name + ".jpg")
        deadline = time.monotonic() + wait
        while not new.exists() and time.monotonic() < deadline:
            time.sleep(2)
        assert new.exists(), name
        old = previous / "Planches" / new.name
        data = cache / (name + ".json")
        if data.exists() and data.stat().st_mtime > max(
            old.stat().st_mtime, new.stat().st_mtime
        ):
            scores.extend(json.loads(data.read_text()))
            continue

        versions = sheet(old), sheet(new)
        batch = []
        for i, key in enumerate(indices[(page - 1) * 20 : page * 20]):
            entry = records[key]
            mask = MASK / (key + ".png")
            if not entry["best"] or not mask.exists():
                continue
            best = next(p for p in entry["photos"] if p["path"] == entry["best"])
            target = cv.imread(str(mask), cv.IMREAD_GRAYSCALE)[:151] == 1
            if target.sum() < 120:
                continue
            y, x = 213 * (i // 5), 384 * (i % 5)
            readings = [
                compare(silhouette(frame[y : y + 213, x : x + 192]), target)
                for frame in versions
            ]
            batch.append([key, best.get("yaw", 90), *readings])
        data.write_text(json.dumps(batch))
        scores.extend(batch)
    if retakes:
        by_uid = {row[0]: row for row in scores}
        order = json.loads((WORK / "corrections.json").read_text(encoding="utf-8-sig"))
        assert len(set(order)) == len(order) and set(order) <= set(records)
        for j, key in enumerate(order):
            if j % 20 == 0:
                frame = sheet(WORK / "Envoi/Captures" / f"Reprise{1 + j // 20:03d}.jpg")
            if key not in by_uid:
                continue
            y, x = 213 * ((j % 20) // 5), 384 * (j % 5)
            target = (
                cv.imread(str(MASK / (key + ".png")), cv.IMREAD_GRAYSCALE)[:151] == 1
            )
            by_uid[key][3] = compare(
                silhouette(frame[y : y + 213, x : x + 192]), target
            )
        if (WORK / "closeups.json").exists():
            for j, key in enumerate(
                json.loads((WORK / "closeups.json").read_text(encoding="utf-8-sig"))
            ):
                if j % 4 == 0:
                    detail = sheet(WORK / "Envoi/Captures" / f"Detail{1 + j // 4}.jpg")
                    before = sheet(previous / "Captures" / f"Detail{1 + j // 4}.jpg")
                if key not in by_uid:
                    continue
                y, x = 426 * ((j % 4) // 2), 960 * (j % 2)
                target = (
                    cv.imread(str(MASK / (key + ".png")), cv.IMREAD_GRAYSCALE)[:151]
                    == 1
                )
                by_uid[key][2:] = [
                    compare(
                        silhouette(
                            cv.resize(
                                img[y : y + 426, x : x + 480],
                                (240, 213),
                                interpolation=cv.INTER_AREA,
                            )
                        ),
                        target,
                    )
                    for img in (before, detail)
                ]
    with (WORK / "scalps.csv").open("w", encoding="utf-8", newline="") as out:
        writer = csv.writer(out)
        writer.writerow(["id", "yaw", "previousIoU", "currentIoU"])
        writer.writerows(scores)
    valid = np.array([r[2:] for r in scores if r[1] <= 23 and None not in r[2:]])
    assert len(valid)
    result = {
        "attempted": len(scores),
        "frontalPairs": len(valid),
        "median": np.median(valid, axis=0).tolist(),
        "mean": valid.mean(axis=0).tolist(),
        "improved": int((valid[:, 1] > valid[:, 0]).sum()),
        "lower": int((valid[:, 1] < valid[:, 0]).sum()),
    }
    (WORK / "scalps.json").write_text(json.dumps(result, indent=2))
    print(result)


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--previous", type=Path, default=Path("build/PLEIN-AXE-Captures"))
    cli.add_argument("--wait", type=int, default=0)
    cli.add_argument("--retakes", action="store_true")
    args = cli.parse_args()
    audit(args.previous, args.wait, args.retakes)
