"""Fit per-player corrections to the last measured neutral faces, without embedding references."""

import json
import sys
from pathlib import Path

import numpy as np
from calibrate import measurements, pilots, scale, separation, target

folder = Path("build/QA261")


def encode():
    source = Path("build/QA260")
    ids, b = measurements("final", source)
    data = json.loads((source / "photo_audit.json").read_text("utf-8-sig"))
    valid, raw, goal = target(ids, b, data)
    # The reference includes skin only, while our bottom rings also include the
    # throat. Keep the two contours separate near the mandibular angle.
    fit = np.zeros((len(ids), 7))
    median = np.nanmedian(raw, axis=0)
    # Transfer the proportions within each face, not the scale of its crop.
    confidence = np.array([0.60 + 0.38 * data[i]["quality"] for i in ids])
    for j, k, mean, span in (
        (0, 0, 0.745, 0.123),
        (1, 7, 0.931, 0.116),
        (2, 8, 0.843, 0.130),
        (3, 9, 0.702, 0.125),
        (4, 10, 0.61, 0.110),
        (5, 6, 0.45, 0.069),
        (6, 1, 0.426, 0.043),
    ):
        dev = np.nan_to_num(raw[:, k] - median[k])
        desired = mean + confidence * (
            0.68 * dev + 0.32 * (goal[:, k] - np.median(goal[:, k]))
        )
        fit[:, j] = (desired - b[:, k]) / span
    fit[~valid] = (0.69, 0.44, 0.44, 0.20, -0.16, 0.60, 0.1)
    # Recheck the new silhouette in Studio before deciding which pairs
    # actually need more separation. A neutral pass is reproducible with
    # --neutral. The second pass alters only a few independent landmarks.
    details = np.zeros((len(ids), 4))
    if "--neutral" not in sys.argv:
        rows = (folder / "stage1.csv").read_text("utf-8-sig").splitlines()
        assert ids == [row.split(",")[0] for row in rows]
        x = np.array([list(map(float, row.split(",")[1:14])) for row in rows]) / 1e4
        d = separation(x)
        # Work in units of natural variability. Preserve the direction of
        # the reference differences and avoid over-moving any one feature.
        for i, j in zip(*np.where(np.triu(d < 0.235, 1)), strict=True):
            keys = [1, 2, 3, 4]
            prior = (x[i] - x[j]) / scale
            target_difference = (goal[i] - goal[j]) / scale
            direction = prior[keys] + np.where(
                prior[keys] * target_difference[keys] > 0,
                0.45 * target_difference[keys],
                0,
            )
            direction /= max(np.linalg.norm(direction), 0.001)
            delta = direction * (0.355 - d[i, j]) * 3.5
            details[i] += delta
            details[j] -= delta
    q = np.column_stack((fit, details))
    packed = np.clip(np.rint(q * 23), -23, 23).astype(int)
    if "--refine" in sys.argv:
        rows = (folder / "stage2.csv").read_text("utf-8-sig").splitlines()
        assert ids == [row.split(",")[0] for row in rows]
        x = np.array([list(map(float, row.split(",")[1:14])) for row in rows]) / 1e4
        refine(ids, packed, x, valid, raw, goal)
    return dict(zip(ids, packed))


def refine(ids, packed, x, valid, raw, goal):
    # Profiles inspected in pairs on the second Studio pass. Only change
    # players for whom the reference can guide the choice of landmarks.
    adjust = {
        "J249303",
        "J93081",
        "J741963",
        "J1377781",
        "J335721",
        "J597727",
        "J145400",
        "J665048",
        "J379879",
        "J857713",
        "J391766",
        "J60410",
        "J696116",
        "J727077",
        "J661154",
        "J712473",
    }
    # Estimate the effect of one step on four frontal distances. Choose a
    # small offset that preserves the individual measurements as closely
    # as possible while increasing separation from ALL nearby players.
    grid = np.stack(np.meshgrid(*([np.arange(-20, 21, 5)] * 4)), axis=-1).reshape(-1, 4)
    for uid in sorted(adjust):
        i = ids.index(uid)
        assert valid[i]
        diff = (x - x[i]) / scale
        near = np.linalg.norm(diff, axis=1) < 2.9
        near[i] = False
        if not near.any():
            continue
        base = packed[i, 7:]
        moves = grid[(np.abs(grid + base) <= 23).all(axis=1)]
        step = moves * np.array([0.0208, 0.0124, 0.024, 0.038]) / 23
        ref = raw[i, 1:5] * 0.55 + goal[i, 1:5] * 0.45
        cost = (((x[i, 1:5] + step - ref) / scale[1:5]) ** 2).sum(axis=1) + 0.00085 * (
            moves**2
        ).sum(axis=1)
        for other in diff[near]:
            delta = step / scale[1:5]
            dist = np.sqrt(
                np.maximum(
                    0,
                    (other @ other + (delta**2).sum(axis=1) - 2 * (delta @ other[1:5]))
                    / 13,
                )
            )
            cost += 6000 * np.maximum(0.245 - dist, 0) ** 2
        n = cost.argmin()
        packed[i, 7:] += moves[n]
        x[i, 1:5] += step[n]


def generate(cuts, hairs):
    fits = encode()
    assert not (set(cuts) | set(hairs)) - set(fits)
    lines = [
        "-- Generated by scripts/portraits/fit261.py. Cut, upper lip, chin, hair tint, eleven signed offsets.",
        "-- stylua: ignore",
        "return table.freeze({",
    ]
    for uid, q in fits.items():
        style = cuts.get(uid, {})
        beard = hairs.get(uid, {})
        if uid in pilots:
            continue
        stache = beard.get("stache") or 0
        fuzz = beard.get("beard") or 0
        cut = style.get("cut") or 0
        color = (style.get("hair") or "000000").lstrip("#").lower()
        assert (
            0 <= stache <= 3 and 0 <= fuzz <= 4 and 0 <= cut <= 120 and len(color) == 6
        )
        int(color, 16)
        # Keep the exported string free of control characters.
        chars = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijk"
        code = f"{cut:02x}{stache}{fuzz}{color}" + "".join(chars[x + 23] for x in q)
        lines.append(f'\t["{uid}"] = "{code}",')
    lines.append("})")
    Path("src/shared/PortraitFit.luau").write_text(
        "\n".join(lines) + "\n", encoding="utf-8"
    )
    print(len(fits), "identities including", len(pilots), "signature sculpts")


if __name__ == "__main__":
    generate(
        *(
            json.loads((folder / n).read_text("utf-8-sig"))
            for n in ("cuts.json", "facial_hair.json")
        )
    )
