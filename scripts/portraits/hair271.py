"""Individual fibre, curl, pigment and volume fit for the 2.71 club selection.

Run with --check to reproduce the module from the private, pose-normalised
QA263 hair crops. hair271.json is the visual pass on each supplied image,
including manual labels on difficult profiles, headbands and dyed tips.
The 47 slots with no photo do not participate. Two pre-existing custom
sculpts retain their dedicated geometry and do not receive a stock cut.
"""
import argparse
import json
import re
from collections import Counter
from pathlib import Path

import numpy as np
from PIL import Image

AUDIT = Path("build/QA263/audit")
SHARED = Path("src/shared")
OUTPUT = SHARED / "HairClubs.luau"
CLASSES = "0b123456789mfwdptkl"
# Hanging length, clearance angle around the face and braid diameter.
# Keep the hand-painted partings already present on returning portraits.
BRAIDS = {
    "S138-10": (.105, 1.99, .012),
    "J674241": (.24, 1.26, .011), "S142-20": (.13, 1.95, .009),
    "S139-24": (.22, 1.75, .012), "J548254": (.24, 1.38, .013),
    "J1397296": (.285, 1.23, .014),
    "J411975": (.42, .96, .018), "J401922": (.54, .72, .014),
    "J1193405": (.16, 1.80, .010), "J517712": (.23, 1.41, .015),
    "J994254": (.21, .91, .017), "S144-12": (.30, 1.59, .014),
    "J479999": (.49, 1.14, .013), "S138-05": (.44, 1.53, .012),
    "S141-25": (.19, 1.40, .012), "S142-06": (.18, 1.78, .010),
}


# Hand-cropped reference studies where the initial scalp mask was missing.
FRAMED = {
    "J1046966": dict(clip=2.05, density=.98, tint='"171315"', grade='"lowFade"'),
    "J182893": dict(clip=.87, density=.62, tint='"201920"', grade='"lowTaper"'),
    "J1293975": dict(clip=2.08, density=.95, tint='"261D1A"', grade='"highFade"'),
    "J401356": dict(volume=1.03, nape=.071, sweep="v(-0.43,0.84,0.31)", grade='"lowTaper"'),
    "J401572": dict(volume=.66, nape=.068, sweep="v(0.33,0.65,0.16)", grade='"lowFade"'),
    "J917911": dict(volume=.8, nape=.91, tint='"251E1A"', drape="v(0.249,0.021,0.051)",
                     part=.015, sweep="v(0.04,0.28,0.14)"),
    "J423436": dict(volume=.88, nape=.37, part=.097, tint='"826348"', sweep="v(-0.22,0.39,0.18)"),
    "S138-10": dict(band="4"),
    "S138-18": dict(clip=.76, density=.58, tint='"211B19"', grade='"lowTaper"'),
    "S140-15": dict(coil="v(0.087,1.94,0.047)", width=.55, grade='"classic"', tint='"35241D"'),
    "S143-12": dict(drape="v(0.323,0.015,0.046)", nape=.98, volume=.96,
                     sweep="v(0.11,0.32,0.28)", tint='"211919"', band="3", mantle=.054),
    "S143-13": dict(coil="v(0.135,1.82,0.021)", width=.98, nape=.92,
                     grade='"classic"', tint='"35241F"', band="3"),
    "S139-03": dict(edge="v(0.92,0.97,0.91)", temple=.12, drape="v(0.19,0.04,0.047)",
                     volume=.73, nape=.7, curl=.91, mantle=.047, recede=.055, tint='"362720"'),
    "J437993": dict(drape="v(0.448,0.039,0.031)", nape=1.02, volume=1.09,
                    curl=.98, mantle=.058, recede=.03, tint='"2C1E19"'),
    "S138-12": dict(curl=.94, volume=1.07, nape=.26, tint='"5F3927"',
                    lights="Color3.fromRGB(178,124,80)", scatter=.58, glaze=.7),
    "S144-16": dict(coil="v(0.113,1.88,0.023)", width=.9, grade='"midTaper"'),
    "S144-07": dict(volume=1.16, curl=.78, nape=.48, tint='"211919"'),
    "S138-24": dict(clip=1.78, density=.96, grade='"midFade"'),
    "J339332": dict(tint='"8B6947"', lights="Color3.fromRGB(215,195,139)", scatter=.57, glaze=.72),
    "J1046464": dict(drape="v(0.193,0.038,0.013)", nape=.72, volume=1.07, curl=.78, part=.018),
    "J740574": dict(drape="v(0.18,0.018,0.048)", nape=.7, volume=.93,
                     sweep="v(0.15,0.39,0.30)"),
    "J661269": dict(drape="v(0.175,0.021,0.049)", nape=.83, volume=.99),
    "J661126": dict(drape="v(0.142,0.009,0.041)", nape=.74, volume=.88),
    "J724443": dict(grade='"classic"', volume=1.05, nape=.50, sweep="v(-0.15,0.71,0.14)"),
    "J42205": dict(drape="v(0.328,0.013,0.058)", nape=.86, volume=.78, part=.012, tint='"432E20"'),
    "J571149": dict(drape="v(0.285,0.032,0.029)", nape=.93, volume=1.05, curl=.83),
    "J1232103": dict(coil="v(0.123,1.67,0.046)", width=.94, grade='"classic"'),
    "J1233996": dict(coil="v(0.116,1.83,0.023)", width=.88, grade='"lowTaper"'),
    "J486051": dict(coil="v(0.095,1.53,0.011)", width=.67, grade='"lowTaper"'),
    "S047-03": dict(grade='"midFade"', volume=.86, nape=.08, sweep="v(0.39,0.84,0.19)"),
    "J315253": dict(tint='"493828"', grade='"midFade"', volume=.63, nape=.11,
                    sweep="v(-0.15,0.68,0.08)"),
    "J193004": dict(tint='"30211D"', clip=1.48, density=.84, grade='"midFade"'),
    "J463600": dict(tint='"271C18"', clip=1.63, density=.81, grade='"midFade"'),
    "J1187640": dict(coil="v(0.125,1.63,0.021)", width=.55, grade='"lowTaper"'),
    "S044-16": dict(coil="v(0.114,1.41,0.041)", width=.91, grade='"lowTaper"'),
    "J476344": dict(coil="v(0.129,1.58,0.035)", width=.78, grade='"midFade"'),
    "J1075577": dict(coil="v(0.108,1.76,0.025)", width=.74, tint='"32201B"', grade='"midTaper"'),
    "J1070018": dict(fringe="v(-0.15,0.24,0.021)", tip=.057, volume=.93,
                     tint='"49271B"', comb=.16),
    "J284732": dict(volume=.91, nape=.26, tint='"1B1413"', sweep="v(0.14,0.58,0.05)"),
    "J215616": dict(tint='"544939"', lights="Color3.fromRGB(205,195,181)", glaze=.86,
                    scatter=.62, volume=.85, sweep="v(0.33,0.69,0.39)"),
    "J1183715": dict(tint='"201B1A"', coil="v(0.103,1.81,0.024)", crown="v(0.35,0.74,0.50)", width=.55),
    "J1235899": dict(tint='"351F14"', volume=1.09, nape=.19, grade='"midTaper"', part=-.045,
                     edge="v(-0.15,0.24,0.33)", crown="v(0.53,0.68,0.55)"),
    "J1464908": dict(tint='"191111"', grade='"lowTaper"', side=.22,
                     edge="v(-0.02,0.01,0.17)", crown="v(-0.34,-0.36,-0.39)"),
    "J1476009": dict(tint='"201B1A"', grade='"midFade"', coil="v(0.027,1.24,0.006)", side=-.45),
    "J1496850": dict(tint='"1A1819"', grade='"midTaper"', side=-.21,
                     edge="v(0.15,0.20,0.09)", crown="v(0.08,0.12,0.07)"),
    "J1615993": dict(tint='"16141A"', grade='"lowTaper"', side=.07,
                     coil="v(0.071,1.66,0.019)", crown="v(0.19,0.10,0.02)"),
    "J286047": dict(tint='"201916"', grade='"highFade"', side=-.36, volume=.68, nape=.10,
                    tip=.018, comb=.36, fringe="v(-0.08,0.10,0.007)"),
    "J983022": dict(tint='"181515"', grade='"midFade"', side=-.42, volume=.72, nape=.17,
                    tip=.029, comb=-.59, fringe="v(0.07,0.09,0.012)"),
    "S044-15": dict(tint='"3F2D19"', grade='"midFade"', tip=.079, volume=1.09,
                    comb=.16, nape=.17, fringe="v(-0.04,0.12,0.019)",
                    lights="Color3.fromRGB(199,154,103)", scatter=.59, glaze=.54),
    "S046-25": dict(tint='"231C18"', clip=.75, density=.57, grade='"classic"', side=-.17),
}


def bound(x, lo, hi):
    return min(hi, max(lo, x))


def pixel(x):
    return tuple(bound(round(float(i)), 10, 238) for i in x)


def samples(uid, tags):
    # Reject the backcloth, skin at the temples and specular highlights.
    # Load the same classifier mask as the head-space hairline fitter.
    rgb = np.array([34, 26, 23], dtype=float)
    tip = rgb + 58
    path = AUDIT / "crop" / (uid + ".jpg")
    if path.exists():
        a = np.asarray(Image.open(path).convert("RGB"))[8:118, 56:200]
        m = np.asarray(Image.open(AUDIT / "mask" / (uid + ".png")))[8:118, 56:200] == 1
        if m.sum() > 105:
            hair = a[m]
            low, mid, tip = np.percentile(hair, [18, 49, 88], axis=0)
            rgb = 0.60 * low + 0.40 * mid
    target = np.array([25, 20, 19] if "dark" in tags else [66, 45, 33])
    for shade, swatch in [
        ("copper", [119, 57, 30]), ("grey", [91, 83, 80]),
        ("blond", [147, 112, 75]), ("platinum", [208, 192, 162])
    ]:
        if shade in tags:
            target = np.array(swatch)
    if "dark" in tags or tags[0] in ("b", "0"):
        if tags[0] in ("b", "0") and not set(tags).intersection(("grey","platinum","blond","brown")):
            target = np.array([25, 20, 19])
        rgb = target + np.clip(rgb - target, -17, 15) * 0.49
    else:
        rgb = target + np.clip(rgb - target, -50, 39) * 0.65
    tip = np.maximum(0.55 * tip + [91, 69, 46], rgb + 40)
    return pixel(rgb), pixel(tip)


def fit(uid, raw, tags):
    k = tags[0]
    assert k in CLASSES
    vals = [(ord(v) - 77) / 12 for v in raw[1:]]
    x, y, z, left, mid, right, width, side, tail, part, lean, curl, lt, rt, lb, rb = vals
    full = "full" in tags
    short = "short" in tags
    skin = "skin" in tags
    rgb, light = samples(uid, tags)
    params = {"category": f'"{k}"', "tint": '"%02X%02X%02X"' % rgb}
    cover = 0.46 * side + 0.18 * (lt + rt) + 0.09 * (lb + rb)
    if skin:
        grade = "highFade" if cover < -0.5 else "midFade" if cover < -0.13 else "lowFade"
    elif cover >= 0.27 or full or k in "mdkl":
        grade = "classic"
    elif lb + rb > 0.08:
        grade = "midTaper" if cover < -0.08 else "lowTaper"
    else:
        grade = "midFade" if cover < -0.29 else "lowFade"
    if k not in "0dl" and not (k in "mw8f9" and grade == "classic"):
        params["grade"] = f'"{grade}"'
    if k == "b":
        close = "tight" in tags
        params["clip"] = bound((1.02 if close else 1.99) + 0.40 * mid + 0.17 * side, 0.71, 2.45)
        params["density"] = bound((0.63 if close else 0.92) + 0.08 * cover + 0.04 * width, 0.55, 0.99)
        if "waves" in tags:
            params["waves"] = "true"
    elif k in "234":
        # Match the apex and the volume around it independently. Do not lift
        # the faded sides with the top, even on a tall rounded crown.
        ref = {"2": 0.031, "3": 0.064, "4": 0.111}[k]
        top = ref * bound(1 + 0.32 * mid + 0.13 * width + 0.18 * full - 0.19 * short, 0.68, 1.41)
        hooks = bound(1.33 + 0.32 * curl + 0.15 * full + 0.08 * (left + right), 0.95, 1.96)
        reach = bound(ref * (0.25 - 0.33 * y + 0.13 * curl), 0.002, 0.043)
        params["coil"] = f"v({top:.3f},{hooks:.2f},{reach:.3f})"
        params["width"] = bound(width * 0.81 + 0.26 * full - 0.12 * skin, -0.81, 1)
    elif k in "56789fmw":
        low = 0.78 if k in "67" else 0.89
        bulk = 0.21 * mid + 0.085 * width + 0.04 * side + 0.16 * full - 0.12 * short
        params["volume"] = bound(low + bulk, 0.59, 1.21)
        params["nape"] = bound(0.32 + 0.44 * tail + 0.18 * side + 0.13 * full, 0.06, 0.22 if skin else 0.89)
        if k in "5f6":
            params["comb"] = bound(-0.74 * part + 0.36 * lean + 0.26 * (x-z), -1.03, 1.03)
            if k != "6":
                params["tip"] = bound((0.071 if k == "f" else 0.036) - 0.026 * y + 0.017 * full, 0.012, 0.087)
                split = 0.43 * part
                bend = 0.11 + 0.049 * curl
                crest = bound(0.013 + 0.009 * mid + 0.006 * full - 0.004 * short, 0.005, 0.029)
                params["fringe"] = f"v({split:.2f},{bend:.2f},{crest:.3f})"
        if k == "7":
            params["part"] = bound((0.16 if "side" in tags else 0.13) + 0.025 * abs(part), 0.12, 0.186)
            # The crown narrows around the marked part; either side may
            # be higher. A tight brushed cut mustn't turn into a quiff.
            crest = bound(0.47 * (left - right) + 0.22 * lean, -0.7, 0.7)
            opening = 0.77 if "side" in tags else 0.38
            params["sweep"] = f"v({crest:.2f},{opening:.2f},{bound(0.43 * curl + 0.21 * mid,-0.5,0.5):.2f})"
        if k in "8w":
            params["curl"] = bound(0.35 + curl * 0.52 - 0.21 * short, -0.32, 1.0)
    elif k in "ldtp":
        params["tail"] = bound(0.58 * tail + (0.43 if full else -0.13), -0.74, 0.98)
        if uid in BRAIDS:
            params["braids"] = "v(%.2f,%.2f,%.3f)" % BRAIDS[uid]
    if "band" in tags:
        params["band"] = "true"
    if "lights" in tags and k in "23456789fmw":
        params["lights"] = "Color3.fromRGB(%d,%d,%d)" % light
        params["scatter"] = bound(0.39 + 0.08 * curl + 0.12 * mid, 0.21, 0.63)
        params["glaze"] = bound(0.36 + 0.10 * width + 0.13 * full, 0.24, 0.55)
    params.update(FRAMED.get(uid, {}))
    return params


def generate():
    labels = json.loads(Path(__file__).with_name("hair271.json").read_text())
    old = json.loads(Path(__file__).with_name("selection269.json").read_text())
    assert not set(labels).intersection(sum(old.values(), []))
    raw = dict(re.findall(r'\["([^"]+)"\] = "(\w+)"', (SHARED / "HairMeasures.luau").read_text()))
    out = ["-- Local crop fits. Generated by scripts/portraits/hair271.py.",
           "local v = Vector3.new", "-- stylua: ignore", "return table.freeze({"]
    kinds = Counter()
    for uid, entry in sorted(labels.items()):
        if entry == "sculpt":
            assert uid in ("J1390649", "J1000777")
            continue
        row = fit(uid, raw[uid], entry.split())
        kinds[row["category"]] += 1
        def value(x):
            return str(round(x, 3)) if isinstance(x, float) else x
        out.append(f'\t["{uid}"] = {{' + ", ".join(f"{k}={value(v)}" for k,v in row.items()) + "},")
    print(sum(kinds.values()), kinds)
    return "\n".join(out + ["})", ""])


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    expected = generate()
    if args.check:
        assert OUTPUT.read_text() == expected
    else:
        OUTPUT.write_text(expected, encoding="utf-8")
