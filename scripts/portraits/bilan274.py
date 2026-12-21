"""Audit 2.73 vs 2.74 from the captured Studio sheets, without touching either.

Run from repository root with Atelier250/deps on PYTHONPATH:
  python scripts/portraits/bilan274.py --partial
  python scripts/portraits/bilan274.py
The partial report covers available, valid JPG + JSON pairs only. The final
report requires all 166 sheets. Cached computations are keyed by file contents.
"""
import argparse
import hashlib
import json
from pathlib import Path

import cv2 as cv
import numpy as np

import haircheck272 as check
from livraison272 import ORDER_SHA, jpeg

ROOT = Path("build/QA274")
BASE = Path("build/QA272/Volumes")
OUT = ROOT / "Volumes"
IMAGES = ROOT / "Effectifs"


def baseline(order, refs):
    # Reuse cached front masks from the actual plates in the 2.73 package.
    # The 16 refreshed sheets were numbered consecutively in QA273/Lots.
    before = {}
    pages = {}
    for folder in (BASE / "Apres", ROOT / "Photos/Lots"):
        for path in sorted(folder.glob("???.json")):
            rows = check.load(path)["rows"]
            page = int(path.stem) if folder.name == "Apres" else int(before[next(iter(rows))]["page"])
            key = f"{page:03}"
            source = Path("build/QA273/Lots") if folder.name == "Lots" else BASE.parent / "Apres"
            sheet = source / path.with_suffix(".jpg").name
            if list(rows) != order[24*(page-1):24*page]:
                raise ValueError(f"Ordre source incorrect {path}")
            pages[key] = sheet
            for i, (uid, r) in enumerate(rows.items()):
                if r["slot"] != i:
                    raise ValueError(f"Emplacement source incorrect {uid}")
                before[uid] = dict(r, page=key)
    if len(pages) != 166 or set(before) != set(refs) or len(list((ROOT/"Photos/Lots").glob("???.json"))) != 16:
        raise ValueError("Mesures source incomplètes. Exécuter photo274.py")
    for key, path in pages.items():
        dest = ROOT / "EffectifsAvant" / f"{key}.jpg"
        if path.read_bytes() != dest.read_bytes():
            raise ValueError(f"Capture avant incompatible {dest}")
    return before


def validate(meta, expected):
    manifest = check.load(meta)
    if [row[0] for row in manifest] != expected:
        raise ValueError("Ordre des portraits ou nombre de lignes incohérent")
    for row in manifest:
        if len(row) != 10 or not (0 < row[4] + row[5] < 20000 and 0 < row[6] < 40000):
            raise ValueError(f"Géométrie invalide {row[0]}")
    raw = jpeg(meta.with_suffix(".jpg"))
    image = cv.imdecode(np.frombuffer(raw, np.uint8), cv.IMREAD_COLOR)
    if image is None or image.shape != (960, 1920, 3):
        raise ValueError("JPEG illisible ou dimensions incorrectes")
    # Ignore unused slots on the last sheet. Sample each head, estimating
    # neutral background at both edges so the light gradient is immaterial.
    cells = image.reshape(8, 120, 15, 128, 3).transpose(0, 2, 1, 3, 4)
    cells = cells.reshape(24, 5, 120, 128, 3)[:len(expected)].astype(np.int16)
    core = cells[:, :, 23:90, 36:92]
    edge = cells[:, :, 23:90, :5].mean(axis=3, keepdims=True)
    edge += cells[:, :, 23:90, -5:].mean(axis=3, keepdims=True)
    fill = (np.abs(core-edge*.5).max(axis=-1) > 18).mean(axis=(2, 3))
    missing = [f"{expected[i]} {check.ANGLES[j]}" for i, j in np.argwhere(fill < .30)]
    if missing:
        raise ValueError("Vue potentiellement vide " + ", ".join(missing))
    return hashlib.sha256(raw).hexdigest(), round(float(fill.min()), 4)


class Completed:
    # Feed only the verified pairs to haircheck272.sheets. In particular,
    # do not consume base64 fragments while Studio is exporting them.
    name = "Effectifs"

    def __init__(self):
        self.files = []

    def glob(self, pattern):
        return self.files


def low_contrast_view(meta, slot, angle):
    """Recheck a pale silhouette against neutral grey, independently of the hair mask.

    The ordinary luminance threshold can split platinum hair into small islands.
    Keep the original anomaly in the report. Never rescue clipped or missing views.
    """
    image = cv.imread(str(meta.with_suffix(".jpg")))
    y = (slot // 3) * 120
    x = (slot % 3 * 5 + list(check.ANGLES).index(angle)) * 128
    tile = image[y:y+120, x:x+128].astype(np.int16)
    if np.ptp(tile[:70, :5], axis=2).mean() > 5 or np.ptp(tile[:70, -5:], axis=2).mean() > 5:
        return {"error": "background"}
    # Boost chroma around each pixel's own luma. Only used for a diagnostic
    # outline. The source JPEG and the reference-overlap metric stay intact.
    luma = tile.mean(axis=2, keepdims=True)
    return check.silhouette(np.clip(luma + (tile - luma)*2.5, 0, 255))


def run(partial=False):
    OUT.mkdir(exist_ok=True, parents=True)
    order = check.load(BASE.parent / "cohorte.json")["order"]
    if len(set(order)) != 3967 or hashlib.sha256("\n".join(order).encode()).hexdigest() != ORDER_SHA:
        raise ValueError("Ordre de la cohorte incorrect")
    refs = check.load(BASE / "references.json")["rows"]
    before = baseline(order, refs)
    ready = Completed()
    waiting = []
    errors = {}
    seen = {}
    fill = {}
    for page in range(1, 167):
        key = f"{page:03}"
        meta = IMAGES / f"{key}.json"
        if not (meta.is_file() and meta.with_suffix(".jpg").is_file()):
            waiting.append(key)
            continue
        try:
            sha, minimum = validate(meta, order[24*(page-1):24*page])
            if sha in seen:
                raise ValueError(f"Planche identique à {seen[sha]}")
            seen[sha] = key
            fill[key] = minimum
            ready.files.append(meta)
        except (ValueError, KeyError, TypeError, OSError, RuntimeError, AssertionError, IndexError) as err:
            errors[key] = str(err)
    check.WORK = OUT
    check.signature = lambda uid: BASE/"masks"/(uid+".bin")
    after = check.sheets(ready, refs)
    present = [uid for uid in order if uid in after]
    alternatives = {}
    for meta in ready.files:
        page = int(meta.stem)
        for i, uid in enumerate(order[24*(page-1):24*page]):
            if uid not in after or after[uid]["page"] != meta.stem or after[uid]["slot"] != i:
                errors[meta.stem] = f"Position incohérente ou mesure manquante {uid}"
                continue
            for angle, view in after[uid]["views"].items():
                if view.get("error") == "outlier":
                    alt = low_contrast_view(meta, i, angle)
                    alternatives[uid + "/" + angle] = dict(initial=view, contraste=alt)
                    if not alt.get("error"):
                        continue
                if view.get("error"):
                    errors[meta.stem] = f"Vue à contrôler {uid} {angle}"
    # A dramatic change of the segmented area with virtually no movement
    # of the five outer contours may be a pale/red hair detection failure.
    # Flag it in a separate list. Never silently change the original scores.
    contrast = {}
    for uid in present:
        old, new = before[uid], after[uid]
        a, b = old["front"].get("pixels"), new["front"].get("pixels")
        if not a or not b or min(a, b) > .58*max(a, b):
            continue
        if any("error" in data for r in (old, new) for data in r["views"].values()):
            continue
        displacement = max(abs(new["views"][name][axis]-old["views"][name][axis])
                           for name in check.ANGLES for axis in ("top", "width"))
        if displacement < .02:
            contrast[uid] = dict(planche=new["page"], place=new["slot"], avant=a, apres=b)
    progress = dict(planches=len(ready.files), portraits=len(present), angles=5*len(present),
                    enAttente=waiting, erreurs=errors, couvertureMin=fill, masquesAVerifier=contrast,
                    contoursAVerifier=alternatives)
    check.save(OUT/"controle.json", progress)
    print("Planches", len(ready.files), "portraits", len(present), "erreurs", errors, flush=True)
    if not partial and (errors or waiting or len(present) != len(order)):
        raise SystemExit("Rapport incomplet. Vérifier Volumes/controle.json")
    target = OUT / "Partiel" if partial else OUT
    check.report(present, {u: refs[u] for u in present}, {u: before[u] for u in present}, after, folder=target)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--partial", action="store_true", help="Mesurer seulement les planches disponibles")
    run(parser.parse_args().partial)
