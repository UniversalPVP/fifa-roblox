"""Recheck local reference files and sample model-comparable facial dimensions.

Run from the root with the local dependencies of analyse.py. Output stays under
build/QA260. Nothing is downloaded or uploaded. No raw landmarks are persisted.
The measurements are proportions for art direction, not identity scores.
"""

import json
import re
import time
from pathlib import Path

import numpy as np
from analyse import extract, inventory, people
from sample_surface import measure

WORK = Path("build/QA260")
OUTLINE = (
    (127, 356),
    (234, 454),
    (93, 323),
    (132, 361),
    (58, 288),
    (172, 397),
    (136, 365),
    (150, 379),
    (149, 378),
    (176, 400),
    (148, 377),
    (152, 152),
)


def ratios(p):
    """Local frame in cheek widths, +Y down, +Z away from camera.

    The centre of each eye uses its canthi, so looking to one side does not
    change spacing. The lip gap is measured separately to downweight open mouths.
    """
    left = (p[33] + p[133]) * 0.5
    right = (p[362] + p[263]) * 0.5
    line = (left[1] + right[1]) * 0.5
    span = p[152, 1] - line
    vals = {
        "eyeToChin": span,
        "eyeSpacing": right[0] - left[0],
        "eyeWidth": (p[133, 0] - p[33, 0] + p[263, 0] - p[362, 0]) * 0.5,
        "noseWidth": p[327, 0] - p[98, 0],
        "mouthWidth": p[291, 0] - p[61, 0],
        "noseY": p[4, 1] - line,
        "mouthY": (p[13, 1] + p[14, 1]) * 0.5 - line,
        "noseDepth": p[168, 2] - p[4, 2],
        # Use the pad (pogonion), not the lowermost point under the chin.
        "chinDepth": p[168, 2] - min(p[i, 2] for i in [18, 200, 199, 175]),
    }
    # Intersect the actual outline at a common fraction of the facial height
    # rather than treating a given vertex as the same height on all faces.
    stations = np.array(
        [((p[i, 1] + p[j, 1]) * 0.5, p[j, 0] - p[i, 0]) for i, j in OUTLINE]
    )
    y, width = stations[stations[:, 0].argsort()].T
    for level in (45, 65, 80, 90):
        vals[f"jaw{level}"] = np.interp(line + span * level / 100, y, width)
    return vals


def inspect(uid, ref):
    # analyse.extract verifies actual bytes, relative path, uid and the SHA-256
    # in BOTH Joueurs.json and Inventaire.csv before decoding and measuring.
    r = extract(uid, ref, surface=True)
    rec = {
        "path": r["path"],
        "sha256": ref["sha256"],
        "tag": r["tag"],
        "faces": r["faces"],
        "yaw": r.get("yaw"),
        "pitch": r.get("pitch"),
        "angle": r.get("angle"),
        "width": r.get("width"),
        "dimensions": r["dimensions"],
        "quality": 0.0,
        "used": False,
    }
    if "dos" in r["tag"].lower():
        rec["reason"] = "back"
    elif "surface" not in r:
        rec["reason"] = "multiple" if r["faces"] > 1 else "unresolved"
    else:
        p = r["surface"]
        q = (
            min(1.0, r["width"] / 128)
            * max(0.05, 1 - r["yaw"] / 68)
            * max(0.15, 1 - r["pitch"] / 65)
        )
        rec["quality"] = round(q, 6)
        if r["width"] <= 27 or r["yaw"] >= 51 or q <= 0.095:
            rec["reason"] = "angle_or_size"
        else:
            grid = measure(p)
            values = ratios(p)
            if (
                grid is None
                or not np.isfinite(grid).all()
                or not all(np.isfinite(v) for v in values.values())
            ):
                rec["reason"] = "geometry"
            else:
                # Reduced confidence in a smiling, shouting or speaking pose.
                opening = max(0.0, p[14, 1] - p[13, 1])
                rec["quality"] = round(float(q * np.clip(1 - opening * 3, 0.45, 1)), 6)
                rec["used"] = True
                return rec, values
    return rec, None


def entry(uid, refs):
    results = [inspect(uid, f) for f in refs]
    photos = [r for r, _ in results]
    usable = [(r, vals) for r, vals in results if vals is not None]
    best = max(
        photos,
        key=lambda r: (r["used"], r["quality"], r.get("reason") != "back"),
        default=None,
    )
    metrics = None
    if usable:
        weights = np.array([r["quality"] ** 2 for r, _ in usable])
        metrics = {
            k: round(float(np.average([m[k] for _, m in usable], weights=weights)), 6)
            for k in usable[0][1]
        }
    return {
        "best": best["path"] if best else None,
        "photos": photos,
        "used": len(usable),
        "quality": best["quality"] if usable else 0.0,
        "metrics": metrics,
    }


def save(name, value):
    out = WORK / name
    tmp = out.with_suffix(".tmp")
    tmp.write_text(
        json.dumps(value, ensure_ascii=False, allow_nan=False), encoding="utf-8"
    )
    tmp.replace(out)


def main():
    if not __debug__:
        raise RuntimeError("Enable Python assertions for the source checks.")
    start = time.monotonic()
    WORK.mkdir(exist_ok=True, parents=True)
    extra = Path("src/shared/RosterData/Extra.luau").read_text(encoding="utf-8")
    originals = sorted(set(re.findall(r'\["(R\d+)"\]', extra)))
    assert len(originals) == 68 and not set(originals) & people.keys()
    output = {u: entry(u, []) for u in originals}
    priority = [
        "J370846",
        "J315253",
        "J392770",
        "J1390649",
        "J342229",
        "S137-07",
        "J418560",
    ]
    order = priority + [k for k in people if k not in priority]
    for n, uid in enumerate(order, 1):
        output[uid] = entry(uid, people[uid]["photos"])
        if n == 64 or n % 500 == 0:
            save("photo_sample.json", output)
            print(n, round(time.monotonic() - start, 1), flush=True)
    photos = [p for row in output.values() for p in row["photos"]]
    assert len(photos) == 4056 and len(output) == 3967
    assert (
        len(inventory) == len(photos)
        and {p["path"] for p in photos} == inventory.keys()
    )
    save("photo_audit.json", output)
    print(
        len(output),
        len(photos),
        sum(p["used"] for p in photos),
        sum(bool(r["metrics"]) for r in output.values()),
        round(time.monotonic() - start, 1),
        flush=True,
    )


if __name__ == "__main__":
    main()
