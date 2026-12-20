"""Local read-only portrait light table. No photography ships with the game."""
import argparse
import csv
import json
import math
import sys
from pathlib import Path
import cv2 as cv
import numpy as np
from PIL import Image, ImageOps
from analyse import face, read

ROOT = Path("build/QA272")
def load(path):
    return json.loads(Path(path).read_bytes())

def anchor(p):
    h,w = p.shape[:2]
    faces = face.detect(read(p)).face_landmarks
    if len(faces) != 1:
        return None
    xy = np.array([(a.x*w, a.y*h) for a in faces[0]])
    a,b = xy[468], xy[473]
    d = b-a
    if d[0]<8 or abs(d[1])>d[0]*.45:
        return None
    x,y = (a+b)/2
    return [round(float(z),4) for z in [x/w,y/h,np.linalg.norm(d)/w,math.atan2(d[1],d[0])]]

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--close",default="Final")
    parser.add_argument("--count",type=int,default=3967)
    parser.add_argument("--refresh",action="store_true")
    args=parser.parse_args()
    base=load("build/QA269/Inventaire.json")
    order=load(ROOT/"cohorte.json")["order"]
    cache=ROOT/"alignements.json"
    eyes=load(cache) if cache.exists() else {}
    names=["Reference",args.close,"Avant","Apres"]
    stock={}
    extra=["TeintesAvant","TeintesApres"]
    selected=load(ROOT/"selection_teintes.json") if (ROOT/"selection_teintes.json").is_file() else []
    assert len(set(selected))==len(selected) and set(selected)<=set(order)
    for group in names+(extra if selected else []):
        for path in sorted((ROOT/group).glob("*.jpg")):
            manifest=path.with_suffix(".json")
            if not manifest.exists():
                continue
            items=load(manifest)
            n=int(path.stem)
            small=group in ["Avant","Apres"]
            rows,cols=(8,3) if small else (3,1)
            expected=selected if group in extra else order
            assert [v[0] for v in items]==expected[(n-1)*rows*cols:(n-1)*rows*cols+len(items)]
            rgb=None
            for i, item in enumerate(items):
                uid=item[0]
                key=group+uid+str(path.stat().st_mtime_ns)
                if (not small or (n-1)*rows*cols+i<args.count) and (key not in eyes or args.refresh):
                    if rgb is None:
                        with Image.open(path) as im: rgb=np.asarray(im.convert("RGB"))
                    h,w=rgb.shape[:2]
                    x=(i%cols)*5
                    tile=rgb[h*(i//cols)//rows:h*((i//cols)+1)//rows,
                             w*x//(cols*5):w*(x+1)//(cols*5)]
                    eyes[key]=anchor(cv.resize(tile,None,fx=2,fy=2,interpolation=cv.INTER_CUBIC) if small else tile)
                stock.setdefault(uid,{})[group]=[group+"/"+path.name,i,rows,cols,eyes.get(key)]
    result=[]
    for i,uid in enumerate(order):
        ref=base[uid]
        file=Path(ref["best"]) if ref["best"] else None
        r=stock.get(uid,{})
        near=r.get("Reference") and r.get(args.close)
        pair=[r.get(x) for x in (names[:2] if near else names[2:])]
        if all(g in r for g in extra):
            near=True
            pair=[r[g] for g in extra]
        if file and i<args.count and uid not in eyes:
            with Image.open(file) as im:
                shot=ImageOps.exif_transpose(im)
                shot.thumbnail((1024,1024))
                eyes[uid]=anchor(np.asarray(shot.convert("RGB")))
        result.append(dict(id=uid,nom=ref["name"],ref=file.as_uri() if file else "",eye=eyes.get(uid),items=pair,near=bool(near)))
    cache.write_text(json.dumps(eyes),"utf8")
    page=Path("scripts/portraits/preuves272.html").read_text("utf8")
    scores=ROOT/"Volumes/priorites.csv"
    if scores.is_file():
        with scores.open(encoding="utf-8-sig",newline="") as stream:
            ranking=[row["uid"] for row in csv.DictReader(stream,delimiter=";")
                     if row["etat"]=="recul_mesure"]
        page=page.replace("/*RISKS*/[]",json.dumps([order.index(uid) for uid in ranking]))
    (ROOT/"Comparatifs.html").write_text(page.replace("/*DATA*/[]",json.dumps(result,ensure_ascii=False).replace("</","<\\/")),"utf8")
    print("Pairs",sum(all(v["items"]) for v in result),"close",sum(v['near'] for v in result), "anchors", len(eyes))

if __name__=="__main__":
    main()
