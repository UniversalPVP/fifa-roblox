"""Audit local photo hashes and the 2.73 Studio baseline against the corresponding 2.72 reference masks.

Run from repository root with Atelier250/deps and scripts/portraits on PYTHONPATH.
The generated files and the photo locations are private and stay under build/.
"""
import csv
import hashlib
import json
from collections import Counter, defaultdict
from concurrent.futures import ThreadPoolExecutor
from io import BytesIO
from pathlib import Path

from PIL import Image


OUT = Path("build/QA274/Photos")
BASE = Path("build/QA272/Volumes")
PRIOR = Path("build/QA273")


def load(path):
    return json.loads(path.read_bytes())


def check_photo(item):
    uid, photo, main = item
    path = Path(photo["path"])
    digest = photo["sha256"]
    warnings = []
    actual = ""
    if not path.is_file():
        warnings.append("missing")
    else:
        raw = path.read_bytes()
        actual = hashlib.sha256(raw).hexdigest()
        if actual != digest:
            warnings.append("changed")
        # Decode by signature, including AVIF references labelled .jpg.
        try:
            with Image.open(BytesIO(raw)) as image:
                image.load()
                if list(image.size) != photo["size"]:
                    warnings.append("dimensions")
        except OSError:
            warnings.append("unreadable")
    return dict(uid=uid, primary=main, expected=digest, actual=actual, issue=" ".join(warnings))


def write(name, rows):
    with (OUT/name).open("w", encoding="utf-8-sig", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=list(rows[0]), delimiter=";")
        writer.writeheader()
        writer.writerows(rows)


def audit_photos(inventory):
    jobs = []
    by_uid = defaultdict(list)
    by_hash = defaultdict(set)
    for uid, entry in inventory.items():
        assert sorted(entry["photos"]) == sorted(p["path"] for p in entry["photoDetails"]), uid
        if entry["photos"]:
            assert entry["best"] in entry["photos"], uid
        for p in entry["photoDetails"]:
            jobs.append((uid, p, p["path"] == entry["best"]))
    with ThreadPoolExecutor(5) as pool:
        photos = list(pool.map(check_photo, jobs))
    for p in photos:
        by_uid[p["uid"]].append(p)
        if p["actual"]:
            by_hash[p["actual"]].add(p["uid"])
    for p in photos:
        p["uids_for_hash"] = len(by_hash[p["actual"]])
    write("photos.csv", photos)
    print(len(photos), "photos", Counter(p["issue"] for p in photos), flush=True)
    return by_uid


def compare(inventory):
    import haircheck272 as check
    refs = load(BASE/"references.json")["rows"]
    order = load(BASE.parent/"cohorte.json")["order"]
    before = {}
    for path in sorted((BASE/"Apres").glob("???.json")):
        before.update(load(path)["rows"])
    assert set(inventory) == set(order) == set(before) == set(refs)
    # Keep the original signature reader when directing the cache elsewhere.
    check.WORK = OUT
    check.signature = lambda uid: BASE/"masks"/(uid+".bin")
    refreshed = check.sheets(PRIOR/"Lots", refs)
    assert len(refreshed) == 384
    after = before.copy()
    for uid, row in refreshed.items():
        assert row["slot"] == before[uid]["slot"]
        after[uid] = dict(row, page=before[uid]["page"])
    check.report(order, refs, before, after, folder=OUT)
    return load(OUT/"comparaison.json")


def main():
    OUT.mkdir(exist_ok=True, parents=True)
    inventory = load(Path("build/QA269/Inventaire.json"))
    with (PRIOR/"apresTrace.jsonl").open(encoding="utf-8") as f:
        profiles = {r["uid"]: r["final"] for r in map(json.loads, f)}
    assert len(inventory) == 3967 and profiles.keys() == inventory.keys()
    photos = audit_photos(inventory)
    differences = compare(inventory)
    rows = []
    for uid, case in differences.items():
        files = photos[uid]
        ref = next((p for p in files if p["expected"] == case["photo"]), None)
        issues = set(case["incertitudes"])
        if not files:
            issues.add("noPhoto")
        elif not ref or ref["issue"]:
            issues.add("unusablePhoto")
        elif ref["uids_for_hash"] > 1:
            issues.add("sharedPhoto")
        delta = case["differences"]
        ok = not (issues - {"templeUnclear"}) and case["apres"] is not None
        cat = profiles[uid].get("category", "")
        family = ("boucles" if cat and cat in "2348w" else "longueurs" if cat and cat in "dtlpkm9f" else "autres")
        rank = ""
        if ok and delta:
            # Positive values mean more volume in Studio. Rank silhouettes
            # with wide and high crowns ahead of a simple centre offset.
            h, w, v = delta["height"], delta["width"], delta["volume"]
            excess = .45*h + .5*w + .8*v
            gap = .35*abs(h) + .4*abs(w) + .7*abs(v)
            rank = round((excess if family == "longueurs" else gap) + .6*(1-case["apres"]), 5)
        rows.append(dict(uid=uid, family=family, category=cat, photos=len(files),
                         validFiles=sum(not p["issue"] for p in files), confidence="mesurable" if ok else "incertain",
                         flags=" ".join(sorted(issues)), rank=rank, overlap=case["apres"], sheet=case["plancheApres"],
                         index=case["place"], ref=case["photo"], **{k: delta.get(k) for k in (
                          "height","width","volume","asym","central","sideL","sideR","templeL","templeR")}))
    write("audit.csv", rows)
    selection = [r for r in rows if r["rank"] != "" and r["family"] != "autres"]
    write("ordre.csv", sorted(selection, key=lambda r: (-r["rank"], r["uid"])))
    print("Cohort", len(rows), "photos", sum(r["photos"] for r in rows),
          "no photo", sum(not r["photos"] for r in rows),
          "frontal review", Counter(r["confidence"] for r in rows),
          "priority", Counter(r["family"] for r in selection))


if __name__ == "__main__":
    main()
