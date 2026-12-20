"""Reproducible, offline review of the local photo inventory.

Run from the root with build/Atelier250/deps on PYTHONPATH. The cache and
diagnostic files belong in ignored build/QA272/Peau. A proposed swatch is
for review, never a proof of resemblance. No photo is edited or uploaded,
no face embedding, image or raw landmark array is stored by this tool.
"""
import argparse
import csv
import hashlib
import json
import math
from collections import Counter, defaultdict
from pathlib import Path

import cv2 as cv
import numpy as np
from PIL import Image, ImageOps

OUT = Path("build/QA272/Peau")
ROSTER = Path("build/QA269/Inventaire.json")
BASE = OUT.parent/"Trace/avant.jsonl"
FIRST = ("J127189", "J315253", "J182893", "J917911", "J459466", "J640428")
VERSION = 1
# Screen left/right, symmetric MediaPipe regions. Stay high on the cheek,
# above the beard, below the lower lid. Temples are secondary checks, not
# the source of the base colour when obscured by hair or directional light.
PATCHES = {
    "forehead": (151, 108, 337, 109, 338),
    "leftCheek": (118, 101, 50, 117),
    "rightCheek": (347, 330, 280, 346),
    "leftTemple": (103, 104, 124),
    "rightTemple": (332, 333, 353),
}
LUMA = np.array([.213, .715, .072])


def load(p):
    return p.read_text(encoding="utf-8-sig")


def save(path, data):
    temp = path.with_suffix(".partial")
    temp.write_text(json.dumps(data, ensure_ascii=False, allow_nan=False), encoding="utf-8")
    temp.replace(path)


def swatch(a):
    return "".join("%02X" % z for z in np.rint(a).clip(0, 255).astype(int))


def sample(rgb, points, width):
    """Reject specular peaks, hair shadows and isolated noisy pixels."""
    h, w = rgb.shape[:2]
    r = max(2, round(width * .031))
    blocks, count, peaks = {}, 0, 0
    dy, dx = np.ogrid[-r:r+1, -r:r+1]
    circle = dy*dy + dx*dx <= r*r
    for zone, refs in PATCHES.items():
        good = []
        for i in refs:
            x, y = np.rint(points[i, :2]).astype(int)
            if x < r or x+r >= w or y < r or y+r >= h:
                continue
            block = rgb[y-r:y+r+1, x-r:x+r+1][circle].astype(float)
            count += len(block)
            valid = (block.max(axis=1) < 251) & (block.min(axis=1) > 8)
            peaks += len(block) - int(valid.sum())
            pixels = block[valid]
            if len(pixels) < .55*len(block):
                continue
            lum = pixels @ LUMA
            med = np.median(lum)
            trimmed = pixels[np.abs(lum - med) <= max(7, med * .12)]
            if len(trimmed) < .48*len(pixels):
                continue
            good.append(np.median(trimmed, axis=0))
        if len(good) >= 2:
            blocks[zone] = np.median(good, axis=0)
    colors = {k: swatch(v) for k, v in blocks.items()}
    light = round(peaks / max(1, count), 3)
    keys = list(PATCHES)[:3]
    if not all(k in blocks for k in keys):
        return dict(patches=colors, clipped=light)
    core = np.stack([blocks[k] for k in keys])
    lv = core @ LUMA
    neutral = np.median(core, axis=0)
    # Robustly blend equally weighted cheeks and forehead. Give the
    # temples a small role only if their reflectance agrees with the core.
    usable = [v for k, v in blocks.items() if k.endswith("Temple")
              and np.max(np.abs(v-neutral)) < 22]
    diffuse = .65*neutral + .35*core.mean(axis=0)
    if usable:
        diffuse = .88*diffuse + .12*np.mean(usable, axis=0)
    return dict(patches=colors, clipped=light, rgb=swatch(diffuse),
                spread=round(float(np.ptp(lv)), 2),
                sideLight=round(float(abs(lv[1]-lv[2])), 2))


def inspect(filename, model, input_image):
    with Image.open(filename) as im:
        p = ImageOps.exif_transpose(im)
        p.thumbnail((1300, 1300))
        rgb = np.asarray(p.convert("RGB"))
    h, w = rgb.shape[:2]
    # Full-photo checksums: detect reuse including horizontal reversal.
    pix = hashlib.sha256(rgb.tobytes()).hexdigest()
    mirror = hashlib.sha256(rgb[:, ::-1].tobytes()).hexdigest()
    row = dict(pixels=pix, mirror=mirror)
    subjects = model.detect(input_image(rgb)).face_landmarks
    if not subjects and min(h, w) < 220:
        subjects = model.detect(input_image(cv.resize(
            rgb, None, fx=2, fy=2, interpolation=cv.INTER_CUBIC))).face_landmarks
    if len(subjects) != 1:
        return dict(row, error="multiple" if subjects else "undetected")
    pts = np.array([[a.x*w, a.y*h, a.z*w] for a in subjects[0]])

    def norm(a):
        return a/max(1e-6, np.linalg.norm(a))

    x = norm(pts[263]-pts[33])
    z = norm(np.cross(x, pts[152]-pts[10]))
    y = norm(np.cross(z, x))
    projected = (pts-pts[168]) @ np.stack([x,y,z], axis=1)
    width = projected[454,0] - projected[234,0]
    if width < 40:
        return dict(row, error="small")
    p = projected / width
    yaw, pitch = [round(math.degrees(math.asin(min(abs(v[2]), 1))), 2) for v in (x,y)]
    row.update(width=round(float(width),1), yaw=yaw, pitch=pitch,
               **sample(rgb, pts, width))
    if yaw < 30 and pitch < 24 and width >= 60:
        # Unit = percentage of cheek width. Don't infer nose depth from a
        # single front view. Exclude lip span when the lips are parted.
        open_lips = bool(p[14,1]-p[13,1] > .02)
        traits = dict(eyeSpacing=(p[362,0]+p[263,0]-p[33,0]-p[133,0])/2,
                      noseWidth=p[327,0]-p[98,0],
                      eyeToChin=p[152,1]-p[[33,133,362,263],1].mean(),
                      jawWidth=p[365,0]-p[136,0],
                      eyeWidth=(p[133,0]-p[33,0]+p[263,0]-p[362,0])/2)
        if not open_lips:
            traits["mouthWidth"] = p[291,0]-p[61,0]
        row.update(traits={k:round(float(v)*100,2) for k,v in traits.items()},
                   openLips=open_lips)
    return row


def acquire(roster, limit):
    from analyse import base, face, inventory, people, read
    csv_signatures = {(x["Identifiant"], path, x["SHA-256"]) for path,x in inventory.items()}
    json_signatures = {(uid, f["fichier"], f["sha256"])
                       for uid,a in people.items() for f in a["photos"]}
    cache = OUT/"cache"
    cache.mkdir(parents=True, exist_ok=True)
    count = 0
    catalog = {}
    for uid in dict.fromkeys([*FIRST, *roster]):
        for meta in roster[uid]["photoDetails"]:
            p = Path(meta["path"])
            if meta["id"] != uid or not p.name.startswith(uid + "_"):
                raise ValueError(f"{uid}: contradictory file identifier {p.name}")
            sha = hashlib.sha256(p.read_bytes()).hexdigest()
            if sha != meta["sha256"]:
                raise ValueError(f"{uid}: checksum changed {p.name}")
            if meta["origin"] == "Joueurs.json":
                rel = p.relative_to(base).as_posix()
                if (uid, rel, sha) not in json_signatures or (uid, rel, sha) not in csv_signatures:
                    raise ValueError(f"{uid}: disagrees with Joueurs.json/Inventaire.csv {rel}")
            out = cache/(sha+".json")
            if not out.exists() or json.loads(load(out)).get("version") != VERSION:
                item = inspect(p, face, read)
                save(out, dict(version=VERSION, **item))
            catalog[sha] = json.loads(load(out))
            count += 1
            if count % 250 == 0:
                print("photos", count, flush=True)
            if limit and count >= limit:
                return
    print("photos",count,flush=True)
    save(OUT/"cache.json", catalog)


def decode(s):
    return np.array(list(bytes.fromhex(s)), dtype=float)


def alerts(row):
    if "error" in row:
        return [row["error"]]
    if "rgb" not in row:
        return ["incomplete"]
    r,g,b = decode(row["rgb"])
    flags = []
    if row["width"] < 95:
        flags.append("resolution")
    if row["yaw"] >= 22 or row["pitch"] >= 17:
        flags.append("angle")
    if row["sideLight"] >= 33 or row["spread"] >= 39:
        flags.append("contrast")
    if row["clipped"] >= .06 or not (40 <= g < 208 and 55 <= r < 237 and b > 21):
        flags.append("exposure")
    if not (9 <= r-g < 89 and -2 <= g-b < 50):
        flags.append("cast")
    return flags


def gap(skin, source):
    # Screen swatches are not albedo. In the well-lit middle group of the
    # inventory, the source exceeds the old input by about 10/10/10. Fade
    # this offset to zero on the darkest swatches. Use only to flag outliers,
    # never as a replacement recipe for every player.
    rgb = decode(source)
    delta = rgb - np.clip((rgb[1]-68)/60, 0, 1)*np.array([9,10,10]) - decode(skin)
    return round(float(np.mean(abs(delta))), 2), round(float(np.ptp(delta)), 2)


# Primary photos actually opened in the local QA review. These swatches
# are explicit artistic choices after inspecting the full-frame highlights,
# secondary photos when available, and 2.71 data. Retain the old values for
# directionally lit or tinted portraits that have no defensible alternative.
# No public names, image paths or photo data enter the game through this file.
REVIEWED = set("""
J907359 J288230 J205550 J1004726 S142-21 J491280 J401923 J346314 J559321
S138-05 J559327 J536477 J420210 J713787 S138-18 J890721 S143-13 J829968
J653610 J552472 J16306 S142-18 J981196 J930390 J412365 J342229 J970209
J314862 J479999 J766583 J349599 J339337 J182906 J1075577 S137-07 J980242
J79960 J503991 J413565 J411295 J917911 J883007 J225693 J1016015 J1004301
J974042 J825592 J1233996 J763165 J631927 J939765 J571271 J420243 J1057563
S144-16 J423436 J817521 J744936 S142-06 J585769 J197981 J1221317 J708454
J500067 J124419 J1070983 S044-30 J923205 J792345 J562494 J367436 J347900
J318904 J240773 J221624 J125004 J838829 J634692 J580747 J1249896 S142-04
J478940 J430280 J342024 J1261753 J1105542 J1028782 J72768 J719694 J863506 J580657
""".split()).union(FIRST)

# Only provisional. Pilot choices are kept separate from any large-gap
# suggestion so an independent reviewer can reject a single field.
PILOTS = dict(J127189="80594C", J315253="B88D82", J182893="69483D",
              J917911="BD8E75", J459466="B37A5C", J640428="6B4735")
PROPOSE = {
    "J205550":"A76E57", "J1004726":"BD876D", "J346314":"7C594B",
    "J890721":"956043", "S143-13":"BB886B", "J829968":"BC845F",
    "J552472":"DCB49D", "J16306":"976C59", "J342229":"B98069",
    "J339337":"B88263", "J1075577":"71483B", "S137-07":"C99177",
    "J980242":"875039", "J413565":"68483D", "J411295":"925F3F",
    "J1233996":"774C39", "J763165":"784B40", "J631927":"694030",
    "J939765":"BA8269", "J571271":"D3987A", "J1057563":"86533A",
    "J423436":"D89F7D", "J817521":"E4B59A", "J124419":"B08B6C",
    "J1070983":"B98A65", "J347900":"E2C2AE", "S142-04":"50372C",
    "J430280":"D6B097", "J72768":"C58B72",
}


def summarize(roster, base):
    photos = json.loads(load(OUT/"cache.json"))
    swatches = {}
    with base.open(encoding="utf-8-sig") as src:
        for line in src:
            row = json.loads(line)
            swatches[row["uid"]] = row["final"]["skin"]
    if set(roster) != set(swatches):
        raise ValueError("Material trace does not cover the inventory")
    used = defaultdict(list)
    allrefs = defaultdict(list)
    for uid, record in roster.items():
        for ref in record["photoDetails"]:
            sha = ref["sha256"]
            used[sha].append(uid)
            if photos[sha]["version"] != VERSION:
                raise ValueError("Outdated cache, run again without --cached")
            allrefs[photos[sha]["pixels"]].append([uid,sha])
    if set(photos) != set(used):
        raise ValueError("Outdated file inventory")
    repeated = {sha:v for sha,v in used.items() if len(v)>1}
    equivalent = [v for v in allrefs.values() if len(v)>1]
    reversed_images = [[v,allrefs[photos[v[0][1]]["mirror"]]]
                       for key,v in allrefs.items() if key < photos[v[0][1]]["mirror"]
                       and photos[v[0][1]]["mirror"] in allrefs]
    save(OUT/"doublons.json", dict(sameFile=repeated,samePixels=equivalent,
                                   horizontalMirrors=reversed_images))
    result, changes = {}, {}
    alert_counts, orig_counts = Counter(), Counter()
    for uid, rec in roster.items():
        targets = []
        for ref in rec["photoDetails"]:
            sha = ref["sha256"]
            row = photos[sha]
            flags = alerts(row)
            if ref.get("reason"):
                flags.append("secondary" if ref["origin"]=="V3" else "ambiguous")
            if sha in repeated or len(allrefs[row["pixels"]])>1 or row["mirror"] in allrefs:
                flags.append("duplicate")
            alert_counts.update(flags)
            orig_counts.update([ref["origin"]])
            fields = {k:v for k,v in row.items() if k not in ("version","pixels","mirror")}
            targets.append(dict(sha=sha, primary=rec["best"]==ref["path"],
                                angle=ref["tag"], checks=flags, **fields))
        targets.sort(key=lambda t:(not t["primary"],bool(t["checks"]),t["sha"]))
        # Never substitute a second face silently. Keep the measurement's
        # source digest, and never rely on a crop with multiple faces.
        traits = next((t for t in targets if t.get("traits") and
                       not set(t["checks"]).intersection({"ambiguous","duplicate","secondary"})), None)
        eligible = [t for t in targets if not t["checks"]]
        reason = "noPhoto" if not targets else "needsReview"
        row = dict(input=swatches[uid], photos=targets, visual=uid in REVIEWED)
        if traits:
            row["traits"] = traits["traits"]
            row["traitPhoto"] = traits["sha"]
        if eligible and eligible[0]["primary"]:
            colors = np.array([decode(t["rgb"]) for t in eligible])
            d, shift = gap(row["input"],eligible[0]["rgb"])
            row.update(estimate=eligible[0]["rgb"], deviation=d, cast=shift)
            reason = "largeGap" if d>22 or shift>36 else "smallGap"
            if np.ptp(colors,axis=0).max()>38:
                reason="conflictingPhotos"
            if reason=="largeGap" and uid in PROPOSE:
                changes[uid] = PROPOSE[uid]
                row["proposal"] = changes[uid]
        if uid in PILOTS:
            row["pilot"] = PILOTS[uid]
        row["status"] = reason
        result[uid] = row
    save(OUT/"portraits.json", result)
    save(OUT/"propositions.json", changes)
    save(OUT/"temoins.json", PILOTS)
    with (OUT/"suivi.csv").open("w",encoding="utf-8-sig",newline="") as stream:
        writer = csv.writer(stream,delimiter=";")
        dims = ("eyeSpacing","noseWidth","eyeToChin","jawWidth","eyeWidth","mouthWidth")
        writer.writerow(["uid","photos","reviewedPhoto","status","input","estimateRGB",
                         "meanGap","channelRange","proposed","pilot",*dims])
        for uid,row in result.items():
            writer.writerow([uid,len(row["photos"]),int(row["visual"]),row["status"],
                             row["input"],*[row.get(k,"") for k in ("estimate","deviation",
                             "cast","proposal","pilot")],
                             *[row.get("traits",{}).get(k,"") for k in dims]])
    report = dict(identities=len(result),files=sum(orig_counts.values()),origins=orig_counts,
                  repeated=len(repeated),samePixels=len(equivalent),mirrored=len(reversed_images),
                  status=Counter(r["status"] for r in result.values()), alerts=alert_counts,
                  primaryInspected=sum(r["visual"] for r in result.values()),
                  proposed=len(changes), shape=sum("traits" in r for r in result.values()),
                  photoWithSkin=sum("rgb" in r for r in photos.values()),
                  uidWithSkin=sum(any("rgb" in p for p in r["photos"]) for r in result.values()))
    save(OUT/"bilan.json",report)
    print(json.dumps(report,ensure_ascii=False))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--limit", type=int)
    parser.add_argument("--cached", action="store_true",
                        help="Summarize previously checked files without re-reading images")
    parser.add_argument("--base", type=Path, default=BASE)
    args = parser.parse_args()
    roster = json.loads(load(ROSTER))
    if not args.cached:
        acquire(roster,args.limit)
    if not args.limit:
        summarize(roster,args.base)


if __name__ == "__main__":
    main()
