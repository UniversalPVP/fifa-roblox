"""Score aligned, frontal hair silhouettes in the actual 2.71 Studio sheets.

Run from repository root with Atelier250/deps on PYTHONPATH. Repeated calls
during capture only process changed pages. No face recognition is attempted.
Compare matching people and masks only; poor segmentation, lighting or a
different angle can lower this proxy even when a style improves visually.
"""

import argparse
import base64
import hashlib
import json
from pathlib import Path
from statistics import median

import cv2 as cv
import numpy as np
from check_scalps import MASK, compare, silhouette

ROOT = Path("build/QA271")
WORK = ROOT / "hair"
WORK.mkdir(exist_ok=True, parents=True)
cv.setNumThreads(1)


def read(path):
    return json.loads(path.read_text(encoding="utf-8-sig"))


def measures(folder, wanted):
    cache = WORK / folder.name
    cache.mkdir(exist_ok=True)
    data = {}
    for manifest in sorted(folder.glob("???.json")):
        image = manifest.with_suffix(".jpg")
        source = manifest.with_suffix(".b64")
        if source.exists() and (not image.exists() or source.stat().st_mtime_ns > image.stat().st_mtime_ns):
            raw = base64.b64decode(source.read_text(encoding="utf-8-sig"))
        elif image.exists():
            raw = image.read_bytes()
        else:
            continue
        if not raw.endswith(b"\xff\xd9"):
            continue
        rows = read(manifest)
        assert 1 <= len(rows) <= 15
        key = hashlib.sha256(raw + manifest.read_bytes()).hexdigest()
        filename = cache / manifest.name
        existing = read(filename) if filename.exists() else {}
        if key == existing.get("key"):
            data.update(existing["rows"])
            continue
        im = cv.imdecode(np.frombuffer(raw, np.uint8), cv.IMREAD_COLOR)
        h, w = im.shape[:2]
        assert abs(2 - w / h) <= 0.02 and w >= 1200
        frame = cv.cvtColor(im, cv.COLOR_BGR2RGB)
        scores = {}
        for slot, row in enumerate(rows):
            uid = row[0]
            if uid not in wanted:
                continue
            y, x = divmod(slot, 3)
            tile = frame[round(h*y/5):round(h*(y+1)/5), round(w*x/3):round(w*(x+0.25)/3)]
            mask = MASK / (uid + ".png")
            score = None
            if mask.exists():
                target = cv.imread(str(mask), cv.IMREAD_GRAYSCALE)[:151] == 1
                if target.sum() >= 120:
                    score = compare(silhouette(np.ascontiguousarray(tile)), target)
            scores[uid] = [None if score is None else float(score), manifest.stem, slot, row[-1], row[4] + row[5]]
        filename.write_text(json.dumps(dict(key=key, rows=scores)))
        data.update(scores)
    return data


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--after", default="Valides")
    parser.add_argument("--retakes", nargs="*", default=[])
    args = parser.parse_args()
    labels = read(Path(__file__).with_name("hair271.json"))
    fitted = {u for u, row in labels.items() if row != "sculpt"}
    assert len(fitted) == 979
    before = measures(ROOT / "Base", fitted)
    after = measures(ROOT / args.after, fitted)
    for folder in args.retakes:
        after.update(measures(ROOT / folder, fitted))
    pairs = []
    for u in sorted(before.keys() & after.keys()):
        old, new = before[u][0], after[u][0]
        if old is not None and new is not None:
            pairs.append(dict(id=u, cut=labels[u].split()[0], before=old, after=new, delta=round(new-old, 5)))
    pairs.sort(key=lambda t: t["delta"])
    summary = dict(fitted=len(fitted), old=len(before), new=len(after), paired=len(pairs))
    if pairs:
        summary.update(previous=median(p["before"] for p in pairs), current=median(p["after"] for p in pairs),
                       improved=sum(1 for p in pairs if p["delta"] > 0.01),
                       declined=sum(1 for p in pairs if p["delta"] < -0.01),
                       low=sum(1 for p in pairs if p["after"] < 0.42),
                       maxHairTriangles=max(row[4] for row in after.values()))
    (WORK / "silhouettes.json").write_text(json.dumps(dict(summary=summary, pairs=pairs), indent=1))
    print(summary)


if __name__ == "__main__":
    main()
