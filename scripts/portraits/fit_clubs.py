"""Portrait fitting from the frozen 2.69 Studio review (sheets 48–53).
Run from the repository root with the portrait-analysis Python environment.
Use --check to verify that the derived module matches the committed one.
Uses local reference images only. Never feed new renders back into the fit.
"""

import argparse
import json
from pathlib import Path

import numpy as np
from analyse import face
from analyse import read as decode
from photo_audit import ratios
from PIL import Image, ImageOps

base = Path("build/QA269")


def load(p):
    return json.loads(p.read_text(encoding="utf-8-sig"))


def marks(im):
    pts = face.detect(decode(im)).face_landmarks
    if len(pts) != 1:
        return None
    h, w = im.shape[:2]
    p = np.asarray([[a.x * w, a.y * h, a.z * w] for a in pts[0]])

    def unit(v):
        return v / max(1e-6, np.linalg.norm(v))

    x = unit(p[263] - p[33])
    z = unit(np.cross(x, p[152] - p[10]))
    y = unit(np.cross(z, x))
    front = (p - p[168]) @ np.stack([x, y, z], axis=1)
    f = front / (front[454, 0] - front[234, 0])

    def span(pairs):
        return float(np.mean([f[b, 1] - f[a, 1] for a, b in pairs]))

    # Three corresponding samples per lip, excluding the gap. Keep gap and
    # corner metrics separate for visual review of smiles and open mouths.
    return {
        **ratios(f),
        "upper": span([(0, 13), (37, 82), (267, 312)]),
        "lower": span([(14, 17), (87, 84), (317, 314)]),
        "gap": span([(13, 14), (82, 87), (312, 317)]),
        "opening": span([(159, 145), (386, 374)]),
        "slope": span([(33, 133), (263, 362)]),
        "lipSlope": span([(61, 13), (291, 13), (61, 14), (291, 14)]),
        "yaw": float(abs(x[2])),
    }


def measure():
    roster = load(base / "Inventaire.json")
    out = {}
    for i in range(48, 54):
        sheet = base / "Finitions" / f"{i:03}.jpg"
        im = np.asarray(Image.open(sheet).convert("RGB"))
        h, w = im.shape[:2]
        for j, (uid, *_) in enumerate(load(sheet.with_suffix(".json"))):
            row, col = divmod(j, 3)
            mini = im[
                round(row * h / 5) : round((row + 1) * h / 5),
                round(4 * col * w / 12) : round((4 * col + 1) * w / 12),
            ]
            model = marks(np.ascontiguousarray(mini))
            person = roster[uid]
            for image in dict.fromkeys([person["best"]] + person["photos"]):
                with Image.open(image) as raw:
                    picture = ImageOps.exif_transpose(raw).convert("RGB")
                    picture.thumbnail((1300, 1300))
                    target = marks(np.asarray(picture))
                if target:
                    break
            assert model and target, uid
            out[uid] = {"target": target, "model": model}
    return out


# Neutral targets after individual review. Large smiles stretch the lip corners
# and compress the eyelids. A parted mouth shows teeth that should not be
# counted toward vermilion thickness. Keep only a trace of the expression.
# id, mouth width (%), upper lip, lower lip, lid gap (per mille of face width),
# resting corner lift (0.0006 units).
NEUTRAL = """
J181767 38 46 65 54 7
J288230 39 76 96 81 -5
J398073 43 48 69 49 12
J487469 38 38 58 61 10
J502670 35 46 68 65 2
J914562 42 73 91 70 3
J167799 36 51 71 60 0
J361914 40 43 62 64 10
J370846 40 69 87 76 5
J418659 32 57 77 68 1
J653610 42 53 73 54 11
J315858 35 45 62 68 5
J406635 34 46 58 58 -3
J418560 41 59 75 55 6
J607223 33 55 67 66 0
J105470 34 41 55 52 3
J139208 39 51 70 57 10
J108390 38 35 52 64 -3
J342229 40 62 76 69 7
J371998 43 66 89 60 7
J581678 41 60 79 60 4
J411295 36 52 69 65 2
J683840 33 49 67 61 2
J937958 39 61 87 80 -2
J265088 35 44 55 58 -3
J845654 40 49 68 64 6
J182906 41 80 96 66 -4
J315779 37 37 50 62 2
J132098 33 50 58 64 -3
J17259 33 42 53 59 1
J580195 43 48 62 58 12
J257814 35 60 69 60 -3
J270541 41 51 71 55 4
J388198 38 38 45 68 -1
J102017 39 48 64 54 -4
J444523 34 74 92 50 -2
J215390 38 65 82 66 2
J943837 36 83 98 70 0
J166237 32 59 78 76 -2
J481367 34 51 65 60 2
J402733 38 55 65 60 1
J54781 30 48 61 53 -4
J129693 38 66 77 63 3
J188915 34 44 55 57 1
J108650 38 66 78 64 1
J230541 40 56 74 75 4
J257455 37 37 46 75 -4
J324503 36 62 77 66 -2
J1004725 34 72 89 61 2
J357153 33 56 67 70 -2
J12282 38 40 59 50 -2
J129554 37 34 44 64 -3
J593519 40 48 53 53 9
J997903 36 67 91 54 -1
J154351 34 44 55 48 0
J588866 38 79 96 63 -2
J137576 34 46 61 57 4
J236168 38 40 56 60 10
J192565 39 73 82 66 -2
J401923 37 75 89 63 0
J148455 38 51 77 65 0
J234509 44 88 102 63 1
J255749 36 45 67 61 1
J240707 33 65 87 68 -1
J238997 35 61 82 66 0
J507374 34 52 72 80 2
S142-03 42 92 103 58 0
S142-10 41 78 99 54 1
S142-16 38 86 103 66 3
S142-11 43 57 81 58 12
J286339 40 47 62 54 11
J423619 39 51 65 51 6
J353583 36 42 56 70 3
J532938 36 59 78 73 -1
J28003 34 43 60 55 -4
J44352 39 50 77 54 -4
J17965 34 33 42 80 0
J91845 38 39 59 54 11
S137-07 36 42 56 58 -3
J314678 34 48 64 59 -1
J88755 35 56 69 55 2
J405398 32 53 73 56 0
J68290 39 50 71 50 10
J861410 39 49 68 66 8
J552955 36 37 63 54 6
J255942 34 51 64 60 -2
J332697 36 66 81 62 -2
J598577 40 38 44 59 10
"""
review = {}
for row in NEUTRAL.strip().splitlines():
    uid, *fields = row.split()
    assert uid not in review and len(fields) == 5
    review[uid] = tuple(map(int, fields))

# Reconstruct the calibration of the meshes that were actually photographed.
selection = load(Path(__file__).with_name("selection269.json"))
subjects = [uid for ids in selection.values() for uid in ids]
assert len(subjects) == len(set(subjects)) == 88
source = load(base.parent / "QA265/photo_audit.json")
first = {}
for i in range(15, 21):
    first.update(load(base / "Reperes" / f"Finitions{i:03}.json")["metrics"])
assert set(first) == set(subjects)


# The photograph does not establish profile depth. Avoid moving the jaw in Z,
# turning a smile into lip volume, or baking yaw into the eye corners.
def previous(uid):
    target = source[uid]["metrics"]
    shot = first[uid]

    def correct(k, gain, bound, bias=0):
        amount = (target[k] - shot[k] - bias) * gain
        return round(max(-bound, min(bound, amount)))

    # Unit steps decoded by PortraitContours. Dampen the lower edge when
    # a beard or the raised cheek of a smile distorts the observed width.
    h = correct("eyeToChin", 230, 17, 0.008)
    eye = correct("eyeSpacing", 190, 7)
    span = correct("eyeWidth", 435, 14)
    ala = correct("noseWidth", 380, 15)
    lip = correct("mouthWidth", 285, 22)
    tip = correct("noseY", 110, 6)
    mouth = correct("mouthY", 170, 8) - round(0.35 * h)
    cheek = correct("jaw45", 80, 6, -0.015)
    jaw = correct("jaw65", 117, 10, -0.026)
    chin = correct("jaw80", 108, 13, -0.028)
    point = correct("jaw90", 64, 7, -0.022)
    if uid == "J418560":
        h, jaw, chin, point, lip = 20, -7, -6, -4, 17
    if uid == "J342229":
        h, jaw, chin, point, lip = 3, -2, -7, -6, 14
    if uid == "S137-07":
        h, jaw, chin, point = 10, -5, -12, -6
    return h, eye, span, ala, lip, tip, mouth, cheek, jaw, chin, point


latest = {}
for i in range(48, 54):
    latest.update(load(base / "Reperes" / f"Finitions{i:03}.json")["metrics"])
assert set(latest) == set(subjects) == set(review)
marks_by_id = measure()
assert set(marks_by_id) == set(subjects)


# Second pass following individual review of the Studio trial. Corrections
# are residuals, not additional multipliers. Several of the thicker lips
# were hitting the old limits, yielding the same outline on different faces.
# Width, upper and lower thickness, lid gap and corner lift (module units).
RETOUCH = {
    "J102017": (1, 0, 0, 0, 0),
    "J108390": (0, 0, 0, -4, 0),
    "J108650": (0, -19, -10, 0, 0),
    "J12282": (0, 0, 0, -5, 0),
    "J129554": (0, 0, 0, -4, 0),
    "J129693": (-9, 0, 0, 0, 0),
    "J137576": (0, 0, 0, -4, 0),
    "J139208": (-18, 0, 0, 0, 0),
    "J148455": (7, 0, 0, 2, 0),
    "J154351": (-8, 0, 0, 0, 0),
    "J166237": (7, 0, -6, 0, 0),
    "J167799": (0, 0, -2, 0, 0),
    "J17259": (6, 0, 0, 0, 0),
    "J17965": (0, 0, 0, 3, 0),
    "J181767": (-10, 0, 0, 0, 0),
    "J182906": (0, -20, -23, 0, 0),
    "J192565": (8, -8, 0, 5, 5),
    "J215390": (0, 4, 0, 3, 4),
    "J234509": (0, -29, -31, -6, 4),
    "J238997": (-6, 0, -5, 3, 0),
    "J240707": (0, -12, -19, 0, 0),
    "J255749": (0, 0, 0, -6, 0),
    "J257814": (8, 0, 0, 0, 3),
    "J270541": (0, 0, -8, 0, 0),
    "J28003": (0, 0, 0, -3, 1),
    "J288230": (6, -23, -31, 0, 0),
    "J314678": (-5, 0, 0, 0, 0),
    "J315779": (0, 0, 0, 2, 2),
    "J315858": (-3, 0, 0, 0, 0),
    "J324503": (0, 0, -11, 0, 0),
    "J332697": (-6, -10, -6, 0, 6),
    "J342229": (0, -6, -10, 0, 2),
    "J353583": (0, 0, 0, -3, 0),
    "J357153": (-4, 0, 0, 0, 0),
    "J361914": (-7, 0, 0, -5, 0),
    "J370846": (4, -17, -15, -2, 3),
    "J371998": (8, 0, -6, -4, 3),
    "J388198": (6, 0, 0, 0, 0),
    "J401923": (1, -19, -20, 1, 5),
    "J402733": (7, 0, 0, 0, 0),
    "J405398": (0, 0, -8, 0, 0),
    "J406635": (0, 0, 0, -3, 3),
    "J411295": (-6, 0, 0, 0, 0),
    "J418560": (-7, -17, -3, -3, 1),
    "J418659": (0, 0, -11, 0, 0),
    "J423619": (-9, 0, 0, -7, 0),
    "J44352": (0, 0, 0, -4, 0),
    "J444523": (0, -8, -15, -5, 4),
    "J487469": (-5, 0, 0, 0, 0),
    "J502670": (0, 0, 0, 3, 0),
    "J532938": (0, 0, -7, 0, 0),
    "J54781": (5, 0, 0, 0, 0),
    "J552955": (-9, 0, 0, 0, 0),
    "J581678": (0, 0, -6, -6, 0),
    "J588866": (0, -8, -14, 0, 5),
    "J653610": (-5, 0, -6, -4, 0),
    "J68290": (-7, 0, 0, -4, 0),
    "J845654": (-6, 0, 0, 0, 0),
    "J914562": (5, -28, -24, 0, 0),
    "J91845": (-9, 0, 0, -7, 0),
    "J937958": (0, 0, -19, -4, 0),
    "J943837": (0, -25, -28, 4, 3),
    "J997903": (0, -10, -12, -4, 2),
    "S142-03": (0, -18, -20, 0, 0),
    "S142-10": (0, -18, -20, 0, 0),
    "S142-11": (0, 0, -2, -5, 0),
    "S142-16": (0, -22, -23, -4, 0),
}

# Keep the edge below the cheek continuous with the angle at the chin.
# In particular, S137-07 already has intrinsic masseter volume and a broad
# mandibular angle in PortraitContours. Do not double that relief.
# Angle, lower-jaw breadth, chin tip (absolute offsets).
LOWER_FACE = {
    "S137-07": (-5, -11, -5),
    "J342229": (-1, -2, -3),
    "J108650": (-8, -11, -7),
    "J418560": (-11, -9, -5),
    "J91845": (-9, -9, -4),
    "J371998": (-10, -12, -6),
    "J181767": (-8, -11, -5),
    "J943837": (-8, -8, -3),
    "J581678": (-10, -11, -6),
    "J255942": (-5, -4, -1),
    "J598577": (-7, -6, -2),
    "J257455": (-5, -3, -1),
    "S142-11": (-11, -11, -7),
}


def delta(uid):
    h, eye, span, ala, lip, tip, mouth, cheek, jaw, chin, point = previous(uid)
    target = source[uid]["metrics"]
    shot = latest[uid]
    photo, render = marks_by_id[uid]["target"], marks_by_id[uid]["model"]
    width, upper, lower, gap, lift = review[uid]
    trust = 1 - max(0, photo["yaw"] - 0.13) * 1.25

    def limit(v, a, b):
        return round(max(a, min(b, v)))

    def tune(key, gain, bound, bias=0):
        return limit((target[key] - shot[key] - bias) * gain * trust, -bound, bound)

    increase = tune("eyeToChin", 280, 17, 0.005)
    # Keep the authored vertical proportions of the two direct sculpts.
    # A perspective-biased frontal fit displaced the chin past the last
    # matching section of the distant mesh.
    if uid in {"J342229", "J418560"}:
        increase = 0
    h += increase
    eye += tune("eyeSpacing", 290, 7)
    span += tune("eyeWidth", 530, 14)
    ala += tune("noseWidth", 315, 14, 0.002)
    lip += limit((width / 100 - shot["mouthWidth"]) * 495, -20, 34)
    tip += tune("noseY", 140, 5)
    mouth += tune("mouthY", 230, 7) - round(0.33 * increase)
    cheek += tune("jaw45", 115, 5, -0.017)
    jaw += tune("jaw65", 148, 7, -0.032)
    chin += tune("jaw80", 154, 8, -0.034)
    point += tune("jaw90", 94, 6, -0.030)
    jaw, chin, point = LOWER_FACE.get(uid, (jaw, chin, point))

    # Lid aperture and lip heights have already been adjusted for expression.
    # Dampen the remaining automatic correction of canthal tilt at high yaw.
    top = limit(
        (upper * 0.001 - render["upper"]) * 900 + (upper - 47) * 0.44 + 12, -12, 54
    )
    bottom = limit(
        (lower * 0.001 - render["lower"]) * 740 + (lower - 65) * 0.4 + 6, -10, 52
    )
    opening = limit(
        (gap * 0.001 - render["opening"]) * 820 + 0.17 * (gap - 61), -12, 20
    )
    slope = limit((photo["slope"] - render["slope"]) * 690 * trust, -7, 7)
    if uid in RETOUCH:
        dw, dt, db, dg, dc = RETOUCH[uid]
        lip += dw
        top += dt
        bottom += db
        opening += dg
        lift += dc
    return (
        h,
        eye,
        span,
        ala,
        lip,
        tip,
        mouth,
        cheek,
        jaw,
        chin,
        point,
        top,
        bottom,
        opening,
        slope,
        lift,
    )


def generate():
    assert (RETOUCH.keys() | LOWER_FACE.keys()) <= set(subjects) - {"J1004725"}
    lines = [
        "-- Studio comparison offsets from fit_clubs.py. Units and limits in PortraitContours.",
        "-- Height, eye separation, lid span, nostrils, lips, nose and lip height,",
        "-- cheek, mandibular angle, lower jaw, chin, upper and lower lip thickness,",
        "-- lid opening, canthal tilt, resting lip corners. Pilot excluded.",
        "return table.freeze({",
    ]
    for uid in sorted(subjects):
        if uid != "J1004725":
            values = ", ".join(map(str, delta(uid)))
            lines.append(f'\t["{uid}"] = {{ {values} }},')
    lines.append("})")
    return "\n".join(lines) + "\n"


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    path = Path("src/shared/PortraitFinish.luau")
    output = generate()
    if args.check:
        if path.read_text(encoding="utf-8") != output:
            raise SystemExit(f"{path} differs from the frozen review")
        print(f"{len(subjects) - 1} records reproduced. Pilot excluded.")
    else:
        path.write_text(output, encoding="utf-8", newline="\n")
