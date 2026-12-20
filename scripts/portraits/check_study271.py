"""Re-run from project root, using the existing 3.12 portrait environment.
Private QA files only. Read actual captured JPEGs. Never change a photo,
game asset, generated data or a sheet; a retake invalidates only its cache.
"""
import argparse
import csv
import hashlib
import json
from pathlib import Path

import numpy as np
from PIL import Image
from analyse import face, read
from skin_review import patches, compare, load
from study271 import image_for

root = Path("build/QA271")
out = root / "controle"
cache = out / "cache"
cache.mkdir(exist_ok=True, parents=True)
db = load(root.parent / "QA269" / "Inventaire.json")
palette = load(root / "study/palette.json")
targets = load(root / "fit/target.json")
fitted = set(palette)
assert fitted == set(targets) and len(fitted) == 981
order = load(root / "all.json")
assert len(order) == len(set(order)) == 1116
script = b"RGB-v2"


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def save(path, data):
    temp = path.with_suffix(".tmp")
    temp.write_text(json.dumps(data, ensure_ascii=False, indent=1, allow_nan=False), encoding="utf-8")
    temp.replace(path)


def scan_refs():
    points = load(root / "study/points.json")
    key = hashlib.sha256(script + digest(root / "study/points.json").encode()).hexdigest()
    memo = cache / "refs.json"
    if memo.exists():
        old = load(memo)
        if old.get("key") == key:
            return old["refs"]
    refs = {}
    for uid in sorted(fitted):
        if uid not in points or uid == "J983022":
            # Two near-profiles without reliable landmarks, one monochrome image.
            continue
        item = points[uid]
        path = Path(next(r["path"] for r in db[uid]["photoDetails"] if r["sha256"] == item["sha"]))
        assert digest(path) == item["sha"], path
        im = image_for(path, item.get("box"), item.get("pad"), item.get("scale"))
        patch = patches(np.ascontiguousarray(im))
        if patch:
            refs[uid] = dict(ref=patch, photo=path.name)
    save(memo, dict(key=key, refs=refs))
    return refs


def eyes(im):
    """Local iris-to-sclera contrast, per eye. Low values prompt inspection."""
    detections = face.detect(read(im)).face_landmarks
    if len(detections) != 1:
        return []
    h, w = im.shape[:2]
    points = np.array([[p.x*w, p.y*h] for p in detections[0]])
    result = []
    for a, b, j, k in [(33, 133, 159, 145), (362, 263, 386, 374)]:
        left, right = sorted([points[a][0], points[b][0]])
        x, y = (points[j] + points[k]) * .5
        top = round(y - max(2, (right-left)*.165))
        bottom = round(y + max(2, (right-left)*.165)) + 1
        crop = im[max(0, top):bottom, max(0, round(left)):round(right)+1]
        if crop.size < 12:
            return []
        luma = crop.mean(axis=2)
        dark, light = np.percentile(luma, (8, 92))
        result.append(round(float(light-dark), 2))
    return result


def scan(folder, number):
    jpg = root / folder / f"{number:03d}.jpg"
    report = jpg.with_suffix(".json")
    if not (jpg.is_file() and report.is_file()):
        return None
    records = load(report)
    ids = [row[0] for row in records]
    assert ids == order[(number-1)*15:number*15], report
    key = hashlib.sha256(script+(digest(jpg)+digest(report)).encode()).hexdigest()
    memo = cache / f"{folder}-{number:03d}.json"
    if memo.exists():
        saved = load(memo)
        if saved.get("key") == key:
            return saved
    with Image.open(jpg) as img:
        rgb = np.asarray(img.convert("RGB"))
    h, w = rgb.shape[:2]
    assert abs(w/h-2) < .02, jpg
    bg = np.median(rgb[10:22, 10:22], axis=(0, 1)).astype(int).tolist()
    # Catch late geometry, including cases with a valid mesh report but
    # only floating eyelids and lips in the rendered image.
    for i, record in enumerate(records):
        row, col = divmod(i, 3)
        for angle in range(4):
            start = (4*col + angle)*w//12
            tile = rgb[row*h//5:(row+1)*h//5, start:start+w//12].astype(np.float32)
            core = tile[round(h/5*.31):round(h/5*.75), round(w/12*.35):round(w/12*.65)]
            bg_fraction = np.mean(np.linalg.norm(core-tile[1, 2], axis=2) < 18)
            if bg_fraction > .15 or tile.std(axis=(0, 1)).max() < 10:
                raise ValueError(f"{jpg}, {record[0]}, view {angle}: check mesh visibility")
    rows = {}
    for n, record in enumerate(records):
        uid = record[0]
        r, c = divmod(n, 3)
        pic = np.ascontiguousarray(rgb[round(r*h/5):round((r+1)*h/5), round(c*w/3):round((c*4+1)*w/12)])
        rows[uid] = dict(shot=patches(pic), eyes=eyes(pic), beard=record[8], slot=n+1)
    data = dict(key=key, rows=rows, background=bg)
    save(memo, data)
    return data


def ratios(shot):
    return {k: sum(shot[k])/max(1, sum(shot["skin"])) for k in ("moustache","chin","jaw")}


def error(ref, shot):
    a, b = ratios(ref), ratios(shot)
    return dict(skin=sum(abs(x-y) for x,y in zip(ref["skin"], shot["skin"]))/3,
                **{k: abs(a[k]-b[k]) for k in a})


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--strict", action="store_true", help="Require 75 complete pairs of sheets")
    args = parser.parse_args()
    refs = scan_refs()
    print("Références avec mesures de couleur", len(refs), "sur", len(fitted), flush=True)
    batches = {name: {n: scan(name, n) for n in range(1,76)} for name in ("Base","Valides")}
    missing = {name: [n for n, sheet in items.items() if not sheet] for name, items in batches.items()}
    flags = {k: [] for k in ["undetected","dim_eyes","beard_mismatch","check_beard","check_moustache","strong_color_cast"]}
    uneven, details = {}, []
    before, after = {}, {}
    stable_before, stable_after = {}, {}
    total = test_count = 0
    for n, sheet in batches["Valides"].items():
        if not sheet:
            continue
        old = batches["Base"][n]
        total += len(sheet["rows"])
        if old and max(abs(x-y) for x,y in zip(old["background"],sheet["background"])) > 8:
            uneven[n] = [old["background"],sheet["background"]]
        for uid, new in sheet["rows"].items():
            earlier = old and old["rows"][uid]
            here = f"{n:03d}/{new['slot']:02d} {uid}"
            if not new["shot"] or not new["eyes"]:
                flags["undetected"].append(here)
                continue
            test_count += 1
            left, right = new["eyes"]
            low, high = sorted([left, right])
            if low <= 25 or low < .32*high or (earlier and earlier["eyes"] and low < .39*min(earlier["eyes"])):
                flags["dim_eyes"].append((here, left, right))
            if uid not in fitted:
                continue
            p = palette[uid]
            if new["beard"] != p["beard"] - 1:
                flags["beard_mismatch"].append((here,new["beard"],p["beard"]))
            ratio = ratios(new["shot"])
            if p["beard"] == 3 and ratio["chin"] > .72 and ratio["jaw"] > .72:
                flags["check_beard"].append((here,round(ratio["chin"],3),round(ratio["jaw"],3)))
            if p["stache"] == 3 and ratio["moustache"] > .85:
                flags["check_moustache"].append((here,round(ratio["moustache"],3)))
            if uid not in refs or not earlier or not earlier["shot"] or n in uneven:
                continue
            ref = refs[uid]
            before[uid] = {**ref, "shot":earlier["shot"]}
            after[uid] = {**ref, "shot":new["shot"]}
            a, b = error(ref["ref"], earlier["shot"]), error(ref["ref"], new["shot"])
            t = targets[uid]
            stable = t["yaw"] <= .42 and t["pitch"] <= .36 and t["width"] >= 65 and t["gap"] < .12
            if stable:
                stable_before[uid], stable_after[uid] = before[uid], after[uid]
            if b["skin"] > 40 and b["skin"] > a["skin"] + 15:
                flags["strong_color_cast"].append((here,round(a["skin"],1),round(b["skin"],1)))
            details.append(dict(uid=uid, page=n, slot=new["slot"], name=db[uid]["name"],
                                stable=stable, yaw=round(t["yaw"],3), width=round(t["width"],2),
                                **{f"{k}_before":round(x,4) for k,x in a.items()},
                                **{f"{k}_now":round(x,4) for k,x in b.items()},
                                **{f"{k}_change":round(b[k]-a[k],4) for k in a},
                                rgb_reference=ref["ref"]["skin"],rgb_now=new["shot"]["skin"],
                                eyes_left=left, eyes_right=right))
    report = dict(paired=compare(before,after) if before else None,
                  near_front=compare(stable_before,stable_after) if stable_before else None,
                  measured_references=len(refs),excluded_photos=sorted(fitted-refs.keys()),
                  final_total=total, final_eyes_measured=test_count, missing=missing,
                  unequal_light=uneven, flags=flags)
    print(json.dumps({k:v for k,v in report.items() if k not in ("missing","flags")},ensure_ascii=False))
    print("Planches manquantes", {k:len(v) for k,v in missing.items()})
    for name, items in flags.items():
        print(name,len(items),items[:4])
    if details:
        csvfile = out / "ecarts.csv"
        with csvfile.open("w",encoding="utf-8-sig",newline="") as stream:
            w = csv.DictWriter(stream, fieldnames=details[0].keys(),delimiter=";")
            w.writeheader()
            w.writerows(details)
        report["check"] = {}
        for k in ("skin","chin","moustache","jaw"):
            worst = sorted(details,key=lambda row:row[k+"_change"],reverse=True)[:10]
            report["check"][k] = [(d["uid"],d["page"],d["slot"],d[k+"_before"],d[k+"_now"]) for d in worst]
            print(k,report["check"][k][:3])
    save(out/"bilan.json", report)
    print("RGB sous l’éclairage capturé, contrastes relatifs. Ces indices ne mesurent ni une identité, ni une reconnaissance, ni une teinte absolue.")
    if args.strict:
        assert not any(missing.values()), "Missing sheets."
        assert not uneven, "Lighting changed between captures."
        assert not flags["beard_mismatch"], "Rendered facial hair differs from the roster."


if __name__ == "__main__":
    main()
