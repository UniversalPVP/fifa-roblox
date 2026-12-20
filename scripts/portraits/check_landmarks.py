"""Neutral Studio closeups vs stored photo ratios. Flags for visual inspection
only. A gap between 2-D landmarks is not a recognition or identity score.
Keep all intermediate data in the local, ignored QA directory.
"""
from pathlib import Path
import csv
import hashlib
import json

import cv2 as cv
import numpy as np
from analyse import face, read
from photo_audit import ratios

cv.setNumThreads(1)
BASE = Path("build/QA269")
CACHE = BASE / "Reperes"
CACHE.mkdir(exist_ok=True)
source = json.loads(Path("build/QA265/photo_audit.json").read_text(encoding="utf-8-sig"))
keys = ["eyeToChin", "eyeSpacing", "eyeWidth", "noseWidth", "mouthWidth",
        "noseY", "mouthY", "jaw45", "jaw65", "jaw80", "jaw90"]

def inspect(im):
    points = face.detect(read(im)).face_landmarks
    if len(points) != 1:
        return None
    h, w = im.shape[:2]
    p = np.array([[a.x*w, a.y*h, a.z*w] for a in points[0]])
    def unit(v):
        return v / max(1e-6, np.linalg.norm(v))
    x = unit(p[263]-p[33])
    z = unit(np.cross(x, p[152]-p[10]))
    y = unit(np.cross(z, x))
    rotated = (p-p[168]) @ np.stack([x,y,z], axis=1)
    width = rotated[454,0]-rotated[234,0]
    if width < 30:
        return None
    values = ratios(rotated / width)
    return {k:round(values[k],5) for k in keys}

def batch(f):
    manifest = f.with_suffix(".json")
    token = hashlib.sha256(f.read_bytes()+manifest.read_bytes()).hexdigest()
    dest = CACHE/(f.parent.name+f.stem+".json")
    if dest.exists():
        saved = json.loads(dest.read_text())
        if saved["token"] == token:
            return saved["metrics"]
    rows = json.loads(manifest.read_text(encoding="utf-8-sig"))
    im = cv.cvtColor(cv.imread(str(f)),cv.COLOR_BGR2RGB)
    h,w=im.shape[:2]
    out={}
    for i, (uid,*_) in enumerate(rows):
        y,x = divmod(i,3)
        mini = im[round(y*h/5):round((y+1)*h/5), round(4*x*w/12):round((4*x+1)*w/12)]
        out[uid]=inspect(np.ascontiguousarray(mini))
    dest.write_text(json.dumps(dict(token=token,metrics=out)))
    return out

def main():
    all_views={}
    for folder in ("Lots","Retouches","Finitions"):
        for f in sorted((BASE/folder).glob("???.jpg")):
            all_views.update(batch(f))
    reviewed=[u for u in all_views if all_views[u] and source[u]["metrics"]]
    measured=np.array([[all_views[u][k] for k in keys] for u in reviewed])
    target=np.array([[source[u]["metrics"][k] for k in keys] for u in reviewed])
    # Keep raw signed residuals. Exclude the monocular depth estimates.
    delta=measured-target
    # Account for the common camera, yaw and the lowered detail on a tile.
    # Flag unusually large residuals, not the stylisation shared by all faces.
    typical=np.median(delta,axis=0)
    spread=np.maximum(.015,1.4826*np.median(np.abs(delta-typical),axis=0))
    dev=np.abs(delta-typical)/spread
    details={}
    for u,row,errors in zip(reviewed,delta,dev):
        details[u]=[keys[int(np.argmax(errors))], round(float(errors.max()),3), *row.round(5)]
    with (BASE/"Ecarts-visage.csv").open("w",encoding="utf-8-sig",newline="") as stream:
        writer=csv.writer(stream,delimiter=";")
        writer.writerow(["Identifiant","Zone à contrôler","Écart maximal normalisé",*keys])
        for uid in sorted(all_views):
            writer.writerow([uid]+details.get(uid,["Détection impossible" if source[uid]["metrics"] else "Sans mesure de référence"]))
    result=dict(total=len(all_views),detected=sum(x is not None for x in all_views.values()),
        compared=len(reviewed),measurements=len(reviewed)*len(keys),outliers=int((dev.max(axis=1)>4).sum()))
    print(result)
    (BASE/"Bilan-reperes.json").write_text(json.dumps(result,indent=2))
if __name__=="__main__":
    main()
