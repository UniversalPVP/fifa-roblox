"""Calibrate neutral heads against the local photos and measured Studio geometry.
Run with the original 2.59 metrics in build/QA260/before.csv. No photo export."""

import argparse
import json
import os
import re
from pathlib import Path

import numpy as np

work = Path(os.environ.get("PA_WORK", "build/QA260"))
data = Path("src/shared/RosterData")
names = [
    "eyeToChin",
    "eyeSpacing",
    "eyeWidth",
    "noseWidth",
    "mouthWidth",
    "noseY",
    "mouthY",
    "jaw45",
    "jaw65",
    "jaw80",
    "jaw90",
    "noseDepth",
    "chinDepth",
]
scale = np.array(
    [
        0.04,
        0.02,
        0.012,
        0.025,
        0.038,
        0.023,
        0.028,
        0.04,
        0.05,
        0.04,
        0.035,
        0.02,
        0.016,
    ]
)
pilots = {"J1390649", "J342229", "S137-07", "J418560"}


def read(k):
    return json.loads((work / k).read_text("utf-8-sig"))


def measurements(name, root=work):
    lines = (root / f"{name}.csv").read_text("utf-8-sig").splitlines()
    ids = [r.split(",")[0] for r in lines]
    assert len(set(ids)) == len(ids) == 3967
    a = np.array([list(map(float, r.split(",")[1:])) for r in lines]) / 1e4
    assert a.shape == (3967, 20) and np.isfinite(a).all()
    return ids, a[:, :13]


def separation(x):
    # Dimensionless RMS on the same anatomical scales for each revision.
    z = x / scale
    z -= z.mean(axis=0)
    v = (z * z).sum(1)
    d2 = np.maximum((v[:, None] + v[None, :] - 2 * (z @ z.T)) / len(scale), 0)
    np.fill_diagonal(d2, 999)
    return np.sqrt(d2)


def target(ids, b, d):
    valid = np.array([bool(d[i]["metrics"]) for i in ids])
    a = np.array(
        [
            [d[i]["metrics"][k] for k in names] if d[i]["metrics"] else [np.nan] * 13
            for i in ids
        ]
    )
    # Preserve the art direction at the base of the chin (the model
    # includes the neck there). Transfer differences between references,
    # not a literal nose length or jaw cut from a foreshortened photograph.
    mu = np.nanmedian(a, axis=0)
    spread = np.nanmedian(np.abs(a - mu), axis=0) * 1.4826
    m = np.median(b, axis=0)
    sd = np.median(np.abs(b - m), axis=0) * 1.4826
    neutral = np.array(
        [
            0.655,
            0.421,
            0.193,
            0.244,
            0.391,
            0.219,
            0.400,
            0.869,
            0.785,
            0.665,
            0.636,
            0.169,
            0.026,
        ]
    )
    style = np.array(
        [
            0.038,
            0.021,
            0.011,
            0.025,
            0.034,
            0.023,
            0.026,
            0.032,
            0.043,
            0.039,
            0.037,
            0.018,
            0.016,
        ]
    )
    reliability = np.array(
        [
            min(0.91, 0.42 + 0.60 * d[k]["quality"]) if d[k]["metrics"] else 0
            for k in ids
        ]
    )
    weights = reliability[:, None] * np.array(
        [0.94, 1, 1, 1, 0.92, 0.62, 0.85, 0.85, 0.94, 0.87, 0.70, 0.68, 0.60]
    )
    z = np.clip(np.nan_to_num((a - mu) / spread), -2.25, 2.25)
    estimated = np.clip((b - m) / sd, -2.30, 2.30)
    goal = neutral + style * (z * weights + (1 - weights) * estimated)
    return valid, a, goal


def difference(b, goal):
    q = np.zeros_like(b)
    e = goal - b
    q[:, 0] = e[:, 0] / 0.051
    q[:, 1] = e[:, 1] / 0.045
    q[:, 2] = e[:, 2] / 0.025
    q[:, 3] = e[:, 3] / 0.027
    q[:, 4] = e[:, 4] / 0.059
    q[:, 5] = (q[:, 0] * 0.022 - e[:, 5]) / 0.041
    q[:, 6] = (e[:, 6] - q[:, 0] * 0.022) / 0.031
    q[:, 7] = e[:, 7] / 0.068
    q[:, 8] = e[:, 8] / 0.076
    q[:, 9] = (e[:, 9] * 0.71 + e[:, 10] * 0.29) / 0.065
    q[:, 10] = (e[:, 10] * 0.75 + e[:, 9] * 0.25) / 0.061
    q[:, 11] = e[:, 11] / 0.031
    q[:, 12] = e[:, 12] / 0.026
    return q


def push_apart(x, goal, mutable, threshold):
    # Only neighbours closer than the same audit threshold. Prefer the
    # actual difference between the two references over arbitrary noise.
    dist = separation(x)
    out = np.zeros_like(x)
    for i, j in zip(*np.where(np.triu(dist < threshold, 1)), strict=True):
        direction = (x[i] - x[j]) / scale
        photo = (goal[i] - goal[j]) / scale
        gradient = direction + np.where(direction * photo > 0, 0.6 * photo, 0)
        gradient[[5, 10, 11, 12]] *= 0.34
        gradient /= max(np.sqrt(np.mean(gradient**2)), 0.01)
        step = scale * gradient * (threshold + 0.045 - dist[i, j]) * 0.65
        if mutable[i]:
            out[i] += step
        if mutable[j]:
            out[j] -= step
    return np.clip(out, -0.30 * scale, 0.30 * scale)


def save(ids, q):
    # 13 signed components per person. Keep legacy fields at the same
    # offsets. Updating this layer is idempotent and preserves local edits.
    packed = np.clip(np.rint(q * 23), -23, 23).astype(int)
    controls = dict(zip(ids, packed.tolist(), strict=True))
    (work / "controls.json").write_text(json.dumps(controls))
    found = set()

    def replace(m):
        uid, raw = m.groups()
        length = 227 if len(raw) >= 227 else 144
        assert len(raw) in (length, length + 13)
        suffix = "" if uid in pilots else "".join(chr(v + 65) for v in controls[uid])
        found.add(uid)
        return '["' + uid + '"] = "' + raw[:length] + suffix + '"'

    for i in range(1, 19):
        path = data / f"{i}.luau"
        s = re.sub(
            r'\["([^"]+)"\] = "([^"]+)"', replace, path.read_text(encoding="utf-8")
        )
        path.write_text(s, encoding="utf-8", newline="\n")
    assert found == set(ids)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--measured")
    parser.add_argument("--report", action="store_true")
    parser.add_argument("--local-fit", action="store_true")
    args = parser.parse_args()
    ids, b = measurements("before")
    d = read("photo_audit.json")
    mutable = np.array([i not in pilots for i in ids])
    valid, a, goal = target(ids, b, d)
    q = np.zeros_like(b)
    x = b
    if args.measured:
        other, x = measurements(args.measured)
        assert ids == other
        if not args.report:
            params = read("controls.json")
            q = np.array([params[i] for i in ids]) / 23
    dist = separation(x)
    print(
        "minimum",
        dist.min(),
        "pairs <.20",
        np.sum(dist < 0.20) // 2,
        "<.25",
        np.sum(dist < 0.25) // 2,
    )
    print("MAE", np.mean(np.abs(x[valid] - a[valid]), axis=0).round(4))
    print(
        "Pearson",
        np.array(
            [np.corrcoef(x[valid, j], a[valid, j])[0, 1] for j in range(len(names))]
        ).round(3),
    )
    if args.report:
        return
    if args.local_fit:
        # Restrict later passes to the remaining near matches. The four
        # dedicated sculptures must not be modified by a fit or by a neighbour.
        close = dist.min(axis=1) < 0.20
        delta = push_apart(x, goal, mutable, 0.245)
        q[close] += 1.45 * difference(x, x + delta)[close]
        # A low-res atypical face can be a poor fit to the population.
        # Check per-person residuals as well as overall means and favour
        # the directly measurable landmarks on clean frontal portraits.
        worse = np.mean(abs(a - x), axis=1) >= np.mean(abs(a - b), axis=1)
        for i in np.flatnonzero(valid & mutable & worse):
            if d[ids[i]]["quality"] > 0.7:
                q[i] += np.clip(difference(x, a)[i], -0.39, 0.39)
    elif args.measured:
        q += 0.28 * difference(x, goal)
        q += difference(x, x + push_apart(x, goal, mutable, 0.231))
    else:
        q = 0.88 * difference(x, goal)
        q += difference(x, x + push_apart(x, goal, mutable, 0.24))
    q[~mutable] = 0
    save(ids, q)


if __name__ == "__main__":
    main()
