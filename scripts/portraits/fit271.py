"""Fit the additional clubs to their own local photos, never to another player's head.

Run from the root with build/Atelier250/deps on PYTHONPATH. Source pictures
and intermediate measurements stay local. The game receives 16 integers per
portrait, in the same order and units as PortraitContours.apply.
"""

import argparse
import hashlib
import json
from pathlib import Path

import numpy as np
from analyse import face
from analyse import read as decode
from photo_audit import ratios
from PIL import Image, ImageOps

ROOT = Path("build/QA271")
WORK = ROOT / "fit"
BASE = ROOT.parent / "QA269"
MODULE = Path("src/shared/PortraitFinishClubs.luau")

# Explicit local crops, percent of source image, left/top/right/bottom.
# These references include small players on the pitch, the right-hand player
# at a presentation, tightly framed photos, and two near profiles.
CROPS = {
    "J1183715": (62, 10, 78, 40),
    "J286047": (0, 0, 100, 100),
    "S044-15": (50, 3, 64, 34),
    "S046-25": (0, 0, 100, 100),
    "J1235899": (47, 0, 72, 46),
    "J1464908": (42, 0, 74, 40),
    "J1476009": (24, 0, 56, 45),
    "J1615993": (38, 13, 68, 34),
    "J1496850": (41, 12, 55, 39),
    "J1095597": (18, 0, 72, 54),
    "J282927": (0, 0, 100, 100),
    "J832308": (0, 0, 100, 100),
    "J983022": (6, 8, 36, 64),
    "J1074986": (64, 0, 88, 52),
    "J916708": (40, 6, 54, 46),
    "J1472095": (38, 0, 62, 42),
    "J1496834": (35, 0, 56, 38),
    "J1223877": (28, 0, 84, 64),
}


def load(p):
    return json.loads(p.read_text(encoding="utf-8-sig"))


def dump(p, data):
    p.write_text(json.dumps(data, indent=2, allow_nan=False), encoding="utf-8")


def marks(im):
    """Local axes through the eye corners, normalized by cheek width."""
    pts = face.detect(decode(im)).face_landmarks
    if len(pts) != 1:
        return None
    h, w = im.shape[:2]
    points = np.asarray([[a.x * w, a.y * h, a.z * w] for a in pts[0]])

    def unit(v):
        return v / max(1e-6, np.linalg.norm(v))

    x = unit(points[263] - points[33])
    z = unit(np.cross(x, points[152] - points[10]))
    y = unit(np.cross(z, x))
    front = (points - points[168]) @ np.stack([x, y, z], axis=1)
    width = front[454, 0] - front[234, 0]
    if width < 10:
        return None
    p = front / width

    def span(pairs):
        return float(np.mean([p[b, 1] - p[a, 1] for a, b in pairs]))

    result = {
        **ratios(p),
        "upper": span([(0, 13), (37, 82), (267, 312)]),
        "lower": span([(14, 17), (87, 84), (317, 314)]),
        "gap": span([(13, 14), (82, 87), (312, 317)]),
        "opening": span([(159, 145), (386, 374)]),
        "slope": span([(33, 133), (263, 362)]),
        "lipSlope": span([(61, 13), (291, 13), (61, 14), (291, 14)]),
        "yaw": abs(x[2]),
        "pitch": abs(y[2]),
        "width": width,
        "lidDiff": abs(span([(159, 145)]) - span([(386, 374)])),
    }
    return {k: round(float(v), 7) for k, v in result.items()}


def source(uid, entry):
    details = {r["path"]: r for r in entry["photoDetails"]}
    results = []
    for path in dict.fromkeys([entry["best"]] + entry["photos"]):
        meta = details[path]
        if not meta["fitted"] and uid not in CROPS:
            continue
        assert hashlib.sha256(Path(path).read_bytes()).hexdigest() == meta["sha256"]
        with Image.open(path) as raw:
            pic = ImageOps.exif_transpose(raw).convert("RGB")
        if uid in CROPS:
            box = tuple(round(v * d / 100) for v, d in zip(CROPS[uid], pic.size * 2))
            pic = pic.crop(box)
        pic.thumbnail((1300, 1300))
        scale = max(1, 260 / min(pic.size))
        if scale > 1:
            pic = pic.resize(tuple(round(i * scale) for i in pic.size), Image.Resampling.LANCZOS)
        for pad in ([0.18, 0, 0.30] if uid in CROPS else [0, 0.14]):
            border = round(min(pic.size) * pad)
            arr = np.asarray(ImageOps.expand(pic, border, (127, 127, 127)))
            m = marks(arr)
            if m:
                m["width"] /= scale
                m["quality"] = (
                    min(1.0, m["width"] / 128)
                    * max(0.1, 1 - m["yaw"])
                    * max(0.15, 1 - m["pitch"])
                    * max(0.45, 1 - 4 * m["gap"])
                )
                results.append(m)
                break
    if not results:
        return None
    weights = np.array([m["quality"] ** 2 for m in results])
    return {k: round(float(np.average([m[k] for m in results], weights=weights)), 7)
            for k in results[0]}


def sheet_measures(frame, ids):
    results = {}
    h, w = frame.shape[:2]
    for uid, index in ids:
        r, c = divmod(index, 3)
        front = frame[
            round(r * h / 5) : round((r + 1) * h / 5),
            round(4 * c * w / 12) : round((4 * c + 1) * w / 12),
        ]
        m = marks(np.ascontiguousarray(front))
        if m:
            results[uid] = m
    return results


def studio(subjects, paths):
    # Later *frozen* corrections supersede earlier shots. Never re-fit to a
    # post-change render, which would apply the same compensation twice.
    by_id = {}
    for folder in paths:
        for page in sorted(folder.glob("???.json")):
            for index, (uid, *_) in enumerate(load(page)):
                if uid in subjects:
                    by_id[uid] = page.with_suffix(".jpg"), index
    sheets = {}
    for uid, (sheet, index) in by_id.items():
        sheets.setdefault(sheet, []).append((uid, index))
    measurements = {}
    for sheet, ids in sheets.items():
        with Image.open(sheet) as raw:
            measurements.update(sheet_measures(np.asarray(raw.convert("RGB")), ids))
    return measurements


def measure():
    roster = load(BASE / "Inventaire.json")
    extra = load(ROOT / "extra.json")
    assert len(set(extra)) == len(extra)
    originals = load(Path(__file__).with_name("selection269.json"))
    assert set(extra).isdisjoint(uid for group in originals.values() for uid in group)
    subjects = sorted(uid for uid in extra if roster[uid]["photos"])
    WORK.mkdir(exist_ok=True, parents=True)
    target = {uid: source(uid, roster[uid]) for uid in subjects}
    print("Missing landmark sets", [uid for uid in subjects if not target[uid]], flush=True)
    dump(WORK / "target.json", target)
    model = studio(set(subjects), [BASE / d for d in ["Lots", "Retouches", "Finitions"]])
    print("Missing renders", sorted(set(subjects) - set(model)), flush=True)
    dump(WORK / "model.json", model)
    return target, model


# Resting widths and lip heights for the difficult crops above. Width,
# upper lip, lower lip and lid opening in thousandths of cheek width.
# The final number controls the corner lift. Do not copy a match grimace,
# compressed lips, foreshortening or the apparent size of a mouth full of teeth.
REST = {
    "J1183715": (350, 60, 75, 58, 0),
    "J286047": (323, 45, 59, 59, -3),
    "S044-15": (350, 43, 53, 58, -1),
    "S046-25": (379, 56, 76, 64, 6),
    "J1235899": (376, 57, 70, 64, 1),
    "J1464908": (400, 76, 89, 49, -4),
    "J1476009": (378, 73, 91, 56, -1),
    "J1615993": (364, 65, 78, 58, -2),
    "J1496850": (396, 62, 77, 56, 1),
    "J1095597": (367, 50, 64, 59, -3),
    "J282927": (369, 51, 65, 52, 1),
    "J832308": (339, 55, 66, 65, -3),
    "J983022": (348, 43, 59, 66, 5),
    "J1074986": (392, 37, 56, 65, 9),
    "J916708": (366, 53, 67, 64, 4),
    "J1472095": (354, 65, 80, 68, 0),
    "J1496834": (380, 65, 79, 56, 0),
    "J1223877": (376, 40, 54, 53, 6),
}


def clip(x, low, high):
    return max(low, min(high, x))


def rest(uid, p):
    if uid in REST:
        return REST[uid]
    # Calibrated against the neutral portrait review. Smile-induced
    # widening is strongest when both corners rise above the gap centre.
    smile = clip(p["lipSlope"] + 0.006, 0.0, 0.071)
    opened = clip(p["gap"] - 0.018, 0.0, 0.11)
    posed = clip(smile * 10 + opened * 4.0, 0, 1)
    width = 369 + (1000 * p["mouthWidth"] - 369) * (0.92 - 0.16 * posed)
    width -= smile * 1050
    upper = 54 + (1000 * p["upper"] - 54) * (0.96 - 0.15 * posed)
    lower = 70 + (1000 * p["lower"] - 70) * (0.95 - 0.17 * posed)
    lid = 62 + (1000 * p["opening"] - 62) * (0.92 - 0.23 * posed)
    lid += 44 * smile
    corner = 0.30 * (1000 * p["lipSlope"] + 12) - 117 * smile
    return (
        clip(width, 296, 455),
        clip(upper, 30, 95),
        clip(lower, 39, 107),
        clip(lid, 44, 82),
        clip(corner, -5, 11),
    )


def delta(uid, p, shot):
    # The low-resolution projection is the baseline. Avoid interpreting
    # a beard as a wider jaw or moving the nasal tip from a turned face.
    trust = clip(
        (1 - 1.24 * max(0, p["yaw"] - 0.13))
        * (1 - 1.15 * max(0, p["pitch"] - 0.15))
        * min(1.0, 0.29 + p["width"] / 128),
        0.08, 1.0,
    )
    jaw_trust = trust * (1 - 4.0 * clip(p["gap"] - 0.025, 0, 0.16))

    def tune(key, gain, bound, bias=0.0, weight=trust):
        return clip((p[key] - shot[key] - bias) * gain * weight, -bound, bound)

    height = tune("eyeToChin", 455, 25, 0.006, jaw_trust)
    if uid == "J1390649":
        height = 0  # Preserve the hand-sculpted profile on both mesh resolutions.
    eye = tune("eyeSpacing", 310, 9)
    span = tune("eyeWidth", 910, 28)
    nose = tune("noseWidth", 617, 26, 0.001)
    tip = tune("noseY", 264, 10)
    mouth_y = tune("mouthY", 375, 14, 0.004) - 0.42 * height
    # Blend adjacent sections, retaining the curve as the jaw narrows.
    cheek = tune("jaw45", 191, 8, -0.013, jaw_trust)
    angle = tune("jaw65", 253, 16, -0.024, jaw_trust)
    lower = tune("jaw80", 245, 18, -0.026, jaw_trust)
    tip_width = tune("jaw90", 160, 10, -0.022, jaw_trust)
    jaw = angle * 0.78 + 0.12 * lower + 0.10 * cheek
    chin = lower * 0.77 + 0.15 * angle + 0.08 * tip_width

    width, upper, bottom, lid, lift = rest(uid, p)
    # The hand-checked crops have an explicitly chosen mouth at rest.
    # Suppress the impact of yaw, asymmetric winks and tiny source photos.
    features = max(trust, 0.66 if uid in REST else 0.26)
    lips = clip((width - 1000 * shot["mouthWidth"]) * 0.87 * features, -27, 54)
    u = 0.86 * (upper - 1000 * shot["upper"]) + 0.31 * (upper - 47) + 7
    v = 0.72 * (bottom - 1000 * shot["lower"]) + 0.21 * (bottom - 65) + 5
    top = clip(u * features, -12, 36)
    base = clip(v * features, -10, 39)
    gap = 0.87 * (lid - 1000 * shot["opening"]) + 0.14 * (lid - 61) - 3.2
    both = 1 - clip((p["lidDiff"] - 0.005) * 55, 0, 0.60)
    aperture = clip(gap * features * both, -13, 20)
    tilt = tune("slope", 740, 7, 0.002, trust * both)
    offsets = (
        height, eye, span, nose, lips, tip, mouth_y, cheek, jaw, chin,
        tip_width, top, base, aperture, tilt, lift,
    )
    return tuple(round(x) for x in offsets)


def generate(target, model):
    if not (set(CROPS) == set(REST) <= target.keys() == model.keys()):
        raise ValueError("Crop, photo or baseline set is incomplete")
    lines = [
        "-- Additional club portraits. Generated by scripts/portraits/fit271.py.",
        "-- Same 16 channels as PortraitFinish, read once at construction.",
        "-- stylua: ignore",
        "return table.freeze({",
    ]
    for uid in sorted(target):
        if not target[uid]:
            raise ValueError(f"{uid} requires a new crop")
        values = delta(uid, target[uid], model[uid])
        if uid == "S143-13":
            # The lateral curls mask both ears on the source. Keep their
            # volume out of the jawline of the keeper at three quarters.
            values = list(values)
            values[7:11] = [-10, -21, -6, -2]
        assert len(values) == 16 and any(values), uid
        lines.append(f'\t["{uid}"] = {{ {", ".join(map(str, values))} }},')
    return "\n".join(lines + ["})", ""])


def read_series(folder, order):
    """Measure finished sheets only. Re-measure every replaced image."""
    cache = WORK / "sheets"
    cache.mkdir(exist_ok=True, parents=True)
    missing, present, frames = [], set(), {}
    for offset in range(0, len(order), 15):
        page = f"{offset // 15 + 1:03}"
        jpg, meta = folder / (page + ".jpg"), folder / (page + ".json")
        if not (jpg.is_file() and meta.is_file()):
            missing.append(page)
            continue
        image_bytes = jpg.read_bytes()
        if not image_bytes.endswith(b"\xff\xd9"):
            missing.append(page)
            continue
        try:
            records = load(meta)
        except json.JSONDecodeError:
            missing.append(page)
            continue
        ids = [row[0] for row in records]
        if ids != order[offset : offset + 15]:
            raise ValueError(f"{meta}: incorrect IDs, order or number of portraits")
        present.update(ids)
        token = hashlib.sha256(image_bytes + meta.read_bytes() + Path(__file__).read_bytes()).hexdigest()
        file = cache / f"{folder.name}-{page}.json"
        previous = load(file) if file.exists() else {}
        if previous.get("token") != token:
            with Image.open(jpg) as raw:
                w, h = raw.size
                if w < 1200 or abs(w - 2 * h) > 4:
                    raise ValueError(f"{jpg}: expected a 2:1 Studio sheet, got {w} by {h}")
                rows = [(uid, i) for i, uid in enumerate(ids)]
                measured = sheet_measures(np.asarray(raw.convert("RGB")), rows)
            previous = {"token": token, "measures": measured}
            dump(file, previous)
        frames.update(previous["measures"])
    return frames, missing, sorted(present - frames.keys())


METRICS = (
    "mouthWidth", "upper", "lower", "opening", "eyeSpacing", "eyeWidth",
    "eyeToChin", "noseWidth", "noseY", "mouthY", "jaw45", "jaw65", "jaw80", "jaw90",
)


def compare(partial):
    """Pair only real before/after Studio views; never impute absent photos."""
    reference = load(WORK / "target.json")
    order = load(ROOT / "all.json")
    extra, previous = set(load(ROOT / "extra.json")), set(load(ROOT / "previous.json"))
    assert len(order) == len(set(order)) and set(order) == extra | previous
    assert not extra & previous and set(reference) <= extra
    inventory = load(BASE / "Inventaire.json")
    assert set(reference) == {uid for uid in extra if inventory[uid]["photos"]}
    first, first_missing, first_errors = read_series(ROOT / "Base", order)
    final, final_missing, final_errors = read_series(ROOT / "Valides", order)
    pairs = sorted(set(reference) & first.keys() & final.keys())
    report = {
        "units": "Median absolute difference, percent of cheek width. Not a recognition score.",
        "series": ["Base", "Valides"],
        "expected": len(reference),
        "tested": len(pairs),
        "unpictured": len(extra - reference.keys()),
        "originalsExcluded": len(previous),
        "baseMissing": first_missing,
        "finalMissing": final_missing,
        "baseUndetected": first_errors,
        "finalUndetected": final_errors,
        "unpaired": sorted(reference.keys() - set(pairs)),
        "measures": {},
    }
    if pairs:
        for key in METRICS:
            a, b = [
                np.asarray([abs(ref[uid][key] - reference[uid][key]) * 100 for uid in pairs])
                for ref in (first, final)
            ]
            report["measures"][key] = {
                "before": round(float(np.median(a)), 3),
                "after": round(float(np.median(b)), 3),
                "closer": int(np.count_nonzero(b < a)),
                "further": int(np.count_nonzero(b > a)),
                "same": int(np.count_nonzero(b == a)),
            }
    complete = not (first_missing or final_missing or first_errors or final_errors)
    report["complete"] = complete
    dump(WORK / "comparison.json", report)
    print(f"{len(pairs)}/{len(reference)} additional pairs. Complete: {complete}")
    for k in ("mouthWidth", "eyeWidth", "eyeToChin", "jaw65"):
        if k in report["measures"]:
            print(k, report["measures"][k])
    if not complete and not partial:
        raise SystemExit("Incomplete capture series. See build/QA271/fit/comparison.json")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--check", action="store_true")
    mode.add_argument("--compare", action="store_true", help="Audit Studio Base against Valides")
    parser.add_argument("--partial", action="store_true", help="Allow incomplete Studio series")
    parser.add_argument("--cached", action="store_true", help="Reuse local landmark measurements")
    args = parser.parse_args()
    if args.compare:
        compare(args.partial)
        raise SystemExit(0)
    if args.partial:
        parser.error("--partial requires --compare")
    targets, renders = (
        (load(WORK / "target.json"), load(WORK / "model.json"))
        if args.cached else measure()
    )
    text = generate(targets, renders)
    if args.check:
        if MODULE.read_text(encoding="utf-8") != text:
            raise SystemExit(f"{MODULE} differs from the frozen review")
    else:
        MODULE.write_text(text, encoding="utf-8", newline="\n")
    print(f"{len(targets)} additional portraits, {len(CROPS)} reviewed crops.")
