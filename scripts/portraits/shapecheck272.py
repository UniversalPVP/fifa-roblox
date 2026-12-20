"""Predict and trial small UID-specific corrections outside Studio.

Run ratios272.py first, then this script (standard Python). Nothing is
written into src. This checks frontal geometry, not perceived resemblance.
"""
import argparse
from collections import Counter
import csv
import json
import math
from pathlib import Path
import re
import statistics as stat
from zlib import crc32

from project272 import OUT, run, read
from trace272 import BASE

PINNED = {"J1004725", "J1390649", "J342229", "J418560", "S137-07",
          "J127189","J315253","J182893","J917911","J459466","J640428"}
NAMES = ("stretch eye span ala mouth noseY mouthY cheek jaw chin tip "
         "upperLip lowerLip aperture tilt lipTilt").split()
# Landmark, gain in PortraitFinish units, per-pass bound, absolute bound.
# Never fit nose depth or move a lip corner based on a single frontal photo.
LIMITS = {
    "stretch": ("eyeToChin", 306, 12, 26),
    "eye": ("eyeSpacing", 249, 6, 12),
    "span": ("eyeWidth", 577, 10, 30),
    "ala": ("noseWidth", 412, 14, 30),
    "mouth": ("mouthWidth", 465, 14, 48),
    "noseY": ("noseY", 163, 5, 11),
    "mouthY": ("mouthY", 262, 8, 16),
    "cheek": ("jaw45", 110, 4, 9),
    "jaw": ("jaw65", 154, 8, 17),
    "chin": ("jaw80", 145, 8, 20),
    "upperLip": ("upper", 691, 15, 36),
    "lowerLip": ("lower", 660, 15, 39),
    "aperture": ("opening", 517, 8, 20),
}
KEYS = [a[0] for a in LIMITS.values()]


def load(p):
    return json.loads(p.read_text(encoding="utf-8-sig"))


def save(name, value):
    (OUT/name).write_text(json.dumps(value, ensure_ascii=False, allow_nan=False, indent=1), encoding="utf-8")


def calibrate(old):
    # Use held-out UIDs, never using a player's reference photo in the
    # calibration. Anchors are historical image measurements, not new shots.
    measured = {}
    for path in sorted(Path("build/QA271/fit/sheets").glob("Valides-*.json")):
        measured.update(load(path)["measures"])
    valid = [u for u in measured if u in old and measured[u] and crc32(u.encode())%5 == 0]
    train = sorted((old.keys() & measured.keys())-set(valid))
    assert len(valid) >= 150 and len(train) >= 700
    fits = {}
    for k in KEYS:
        x = [old[u]["measures"][k] for u in train]
        y = [measured[u][k] for u in train]
        a,b = stat.linear_regression(x,y)
        assert 0 < a < 2
        err = sorted(abs(old[u]["measures"][k]*a + b - measured[u][k]) for u in valid)
        fits[k] = dict(a=a,b=b,mdAE=stat.median(err),p90=err[int(.90*len(err))],
                       r=stat.correlation([old[u]["measures"][k] for u in valid],
                                          [measured[u][k] for u in valid]))
    save("etalonnage.json",dict(train=len(train),test=len(valid),metrics=fits))
    return fits, measured


def predict(old, new, fits, measured):
    forecast = {}
    for uid,current in new.items():
        prediction = {}
        for k, fit in fits.items():
            # Keep each historical Studio error where available. Estimate
            # only the change in perception from the geometric difference.
            x = old[uid]["measures"][k]
            start = measured.get(uid,{}).get(k,x*fit["a"]+fit["b"])
            prediction[k] = start+(current["measures"][k]-x)*fit["a"]
        forecast[uid]=prediction
    return forecast


def goals(ref):
    p = ref["ratios"]
    # Exclude mouth, jaw, vertical length and lid height from smiling or
    # open-mouth references; do not make expressions permanent.
    mouth = p["gap"] < .02 and p["lipSlope"] < .014
    keys = ["eyeSpacing","eyeWidth","noseWidth"]
    if p["pitch"] < .26 and p["yaw"] < .29:
        keys.append("noseY")
        if mouth:
            keys.extend(["mouthY","eyeToChin","jaw45","jaw65","jaw80"])
    if mouth and p["width"] >= 96:
        keys.extend(["upper","lower","mouthWidth"])
        if p["lidDiff"] < .013:
            keys.append("opening")
    return {k:p[k] for k in keys}


def clamp(x,lim):
    return max(-lim,min(lim,x))


def suggest(src, ref, target, actual, fits, direct):
    p = ref["ratios"]
    if p["yaw"] > .36 or p["pitch"] > .32 or p["width"] < 88:
        return {}
    confidence = min(1,p["width"]/145)*(1-.8*p["yaw"])*(1-.52*p["pitch"])
    # PortraitContours adds a fixed amount the first time a row enters
    # PortraitFinish. Cancel it in unaffected channels within integer precision.
    prior = dict(zip(NAMES,src.get("shape", [0]*16)))
    base = {} if src.get("shape") else dict(upperLip=-7,lowerLip=-8,aperture=-3)
    prior.update(base)
    steps = {}
    for key,(feature,gain,cap,limit) in LIMITS.items():
        if feature not in target:
            continue
        residual = target[feature]-actual[feature]
        uncertainty = fits[feature]["mdAE"]*(.59 if direct else 1.36)
        if abs(residual) < max(.005,uncertainty):
            continue
        if key == "mouthY":
            residual -= steps.get("stretch",0)*.00165
        raw = round(clamp(residual*gain*confidence,cap))
        value = clamp(prior[key]+raw,max(abs(prior[key]),limit))
        if value!=prior[key]:
            steps[key]=value-prior[key]
    if not steps:
        return {}
    return {**base, **{k:prior[k]+n for k,n in steps.items()}}


def error(pred,target):
    return stat.mean(abs(pred[k]-v) for k,v in target.items()) if target else None


def closeups(before,after):
    """Measure actual 1 × 3 × 5 Studio shots. Requires the fit271 environment."""
    import base64
    import hashlib
    import io
    import numpy as np
    from PIL import Image
    from fit271 import marks

    def scan(folder):
        readings={}
        for manifest in sorted((OUT.parent/folder).glob("???.json")):
            image=manifest.with_suffix(".jpg")
            packed=manifest.with_suffix(".b64")
            if packed.exists() and (not image.exists() or packed.stat().st_mtime_ns>image.stat().st_mtime_ns):
                raw=base64.b64decode(packed.read_text(encoding="utf-8-sig"))
            elif image.exists():
                raw=image.read_bytes()
            else:
                continue
            fingerprint=hashlib.sha256(raw).hexdigest()
            with Image.open(io.BytesIO(raw)) as pic:
                rgb=np.asarray(pic.convert("RGB"))
            h,w=rgb.shape[:2]
            rows=load(manifest)
            assert 0<len(rows)<=3 and w>=1200 and abs(w/h-2)<.03,manifest
            for i,row in enumerate(rows):
                uid=row[0]
                assert uid not in readings,uid
                tile=np.ascontiguousarray(rgb[i*h//3:(i+1)*h//3,:w//5])
                m=marks(tile)
                if m:
                    readings[uid]=dict(m=m,page=manifest.name,index=i,sha=fingerprint)
        return readings

    old,new=scan(before),scan(after)
    photos=read("photos")
    items={}
    for uid in sorted(old.keys() & new.keys() & photos.keys()):
        targets=goals(photos[uid])
        a,b=old[uid],new[uid]
        if a["index"]!=b["index"]:
            continue
        x={k:abs(a["m"][k]-v) for k,v in targets.items()}
        y={k:abs(b["m"][k]-v) for k,v in targets.items()}
        e0,e1=stat.mean(x.values()),stat.mean(y.values())
        items[uid]=dict(target=targets,before=x,trial=y,e0=e0,e1=e1,delta=e1-e0,
                        photos=[a["sha"],b["sha"]],slot=a["index"]+1)
    assert items,"No usable paired shots"
    # Two pre-edit capture series on the same nine portraits varied by
    # up to 0.00443 cheek widths on this run. A conservative guard band
    # avoids labelling detector jitter as an artistic improvement.
    guard=.005
    change=Counter("gain" if v["delta"] < -guard else "recul" if v["delta"] > guard
                   else "variation_faible" for v in items.values())
    stats=dict(groups=[before,after],pairs=len(items),status=change,margin=guard,
               before=stat.mean(x["e0"] for x in items.values()),
               after=stat.mean(x["e1"] for x in items.values()),channels={})
    for key in KEYS:
        rows=[x for x in items.values() if key in x["target"]]
        if rows:
            stats["channels"][key]=dict(n=len(rows),before=stat.mean(x["before"][key] for x in rows),
                                       after=stat.mean(x["trial"][key] for x in rows))
    name="captures-"+before+"-"+after
    save(name+".json",items)
    save(name+"-bilan.json",stats)
    print(stats)


def main(args):
    if args.closeups:
        return closeups(*args.closeups)
    if args.reproject:
        old = run("original",BASE)
    else:
        old = read("original")
    assert len(old) == 3967
    fits, measured = calibrate(old)
    before = predict(old,old,fits,measured)
    refs=read("photos")
    selected=load(OUT.parent/"Peau/portraits.json")
    assert all(selected[u]["traitPhoto"]==r["sha"] for u,r in refs.items())
    target={u:goals(r) for u,r in refs.items()}
    # Freeze all art-directed portraits before trying additional offsets.
    pinned=PINNED | set(re.findall(r'^\s*(?:\[")?([JS][\d-]+)(?:"\])?\s*=\s*\{',
                   Path("src/shared/PortraitReview.luau").read_text(encoding="utf-8").split("-- BEGIN PHOTO FITS")[0],re.M))
    trial={}
    for u,r in refs.items():
        if u not in pinned:
            changes=suggest(old[u],r,target[u],before[u],fits,u in measured)
            if changes:
                trial[u]=changes
    print("photos",len(refs),"essais",len(trial),flush=True)
    if args.live:
        new=run("actuel")
    elif args.cached:
        new=read("essai")
        assert load(OUT/"essai.json")==trial
    else:
        save("essai.json",trial)
        new=run("essai",proposal=trial)
    assert old.keys()==new.keys()
    after=predict(old,new,fits,measured)
    accepted={}
    results={}
    for uid in old:
        goals_here=target.get(uid,{})
        a,b=before[uid],after[uid]
        e0=error(a,goals_here)
        e1=error(b,goals_here)
        for k in KEYS:
            assert math.isfinite(b[k]) and b[k]>0,(uid,k,b[k])
        if uid not in refs:
            status="sans_mesure_fiable"
        elif uid in pinned:
            status="reserve_artiste"
        elif args.live:
            status="mesure_actuelle"
        elif uid not in trial:
            status="aucun_essai"
        else:
            shape=dict(zip(NAMES,new[uid]["shape"]))
            assert all(shape[k]==v for k,v in trial[uid].items()),uid
            delta=max(abs(b[k]-v)-abs(a[k]-v) for k,v in goals_here.items())
            if e1<e0-.0001 and delta<.007:
                accepted[uid]=trial[uid]
                status="proposition"
            else:
                status="sans_gain_ou_degradation"
        results[uid] = dict(status=status, source=refs.get(uid,{}).get("sha"),
             historical=uid in measured, target=goals_here, before=a, projected=b,
             errorBefore=e0,errorTrial=e1)
    name = "actuel" if args.live else "projection"
    save(name+".json",results)
    if not args.live:
        save("propositions.json",accepted)
    with (OUT/(name+".csv")).open("w",encoding="utf-8-sig",newline="") as stream:
        f=csv.writer(stream,delimiter=";")
        f.writerow(["UID","statut","Studio271","erreur_depart","erreur_projection","mesures","sha256"])
        for uid,line in sorted(results.items(),key=lambda x:-(x[1]["errorBefore"] or 0)):
            f.writerow([uid,line["status"],line["historical"],line["errorBefore"],line["errorTrial"],
                        ",".join(line["target"]),line["source"]])
    summary=dict(geometries=len(old),photos=len(refs),historical=len(measured),
                 essais=len(trial),status=Counter(r["status"] for r in results.values()))
    ids=accepted if not args.live else target
    if ids:
        summary.update(before=stat.mean(results[u]["errorBefore"] for u in ids),
                       after=stat.mean(results[u]["errorTrial"] for u in ids))
    summary["channels"]={}
    for k in KEYS:
        subset=[u for u in ids if k in target[u]]
        if subset:
            summary["channels"][k]=dict(n=len(subset),
                before=stat.mean(abs(before[u][k]-target[u][k]) for u in subset),
                after=stat.mean(abs(after[u][k]-target[u][k]) for u in subset))
    save(name+"-bilan.json",summary)
    print(summary["status"])


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--reproject",action="store_true",help="Rebuild the 2.71 projections")
    parser.add_argument("--cached",action="store_true",help="Re-read unchanged trial output")
    parser.add_argument("--live",action="store_true",help="Measure the actual current sources without trial rows")
    parser.add_argument("--closeups",nargs=2,metavar=("BEFORE","AFTER"),help="Measure actual 3-subject Studio sheets")
    main(parser.parse_args())
