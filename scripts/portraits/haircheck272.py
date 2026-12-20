"""Compare five-angle Studio sheets and private hair reference masks.

Use the local Atelier250/deps environment as for skin272. No photographs,
face embeddings or reconstructed likenesses are produced. Match by UID in
the Studio manifests only. These are inspection priorities, not approvals.
"""
import argparse
import base64
import binascii
from collections import Counter
import csv
import hashlib
import json
import os
from pathlib import Path
from statistics import median
import time

import cv2 as cv
import numpy as np
from analyse import face, mask_data, read, extract, people

ROOT = Path("build/QA272")
WORK = ROOT / "Volumes"
MASK = Path("build/QA263/audit/mask")
VERSION = 1
SILHOUETTE = 2
ANGLES = ("front","threeQuarter","right","left","back")
cv.setNumThreads(1)


def load(f):
    return json.loads(f.read_text(encoding="utf-8-sig"))


def save(path,data):
    temp = path.with_suffix(f".{os.getpid()}.tmp")
    temp.write_text(json.dumps(data,ensure_ascii=False,allow_nan=False),encoding="utf-8")
    # A Windows reader can briefly block replacement of the prior report.
    for attempt in range(10):
        try:
            temp.replace(path)
            break
        except PermissionError:
            if attempt==9:
                raise
            time.sleep(.1)


def measure(mask):
    # One unit is the distance between the cheek landmarks. The bridge
    # of the nose is at x=128, y=140. Both sides are in image coordinates.
    h=mask[:151]
    y,x=np.nonzero(h)
    if len(x)<120:
        return dict(error="littleOrNoHair",pixels=int(len(x)))
    hi,lo=np.percentile(y,[1,99])
    left,right=np.percentile(x,[1,99])
    a,b=h[:,:128],h[:,128:]
    l,r=np.count_nonzero(a),np.count_nonzero(b)
    def edge(c0,c1):
        zone=h[:,c0:c1]
        # Median lowest follicle per column rejects isolated noise.
        used=zone[:,zone.sum(0)>=4]
        if used.shape[1] < (c1-c0)*.35:
            return None
        return round(float(np.median(150-np.argmax(used[::-1],axis=0))-140)/128,4)
    flags=[]
    if hi <= 1 or left <= 1 or right>=254:
        flags.append("boundary")
    if len(x)<1050:
        flags.append("sparse")
    if right-left<53 or hi>95:
        flags.append("fragment")
    if len(x)>23800 or np.mean(h[139:,100:156])>.35:
        flags.append("spill")
    return dict(pixels=int(len(x)),flags=flags,volume=round(len(x)/16384,4),
                height=round(float(140-hi)/128,4),width=round(float(right-left)/128,4),
                asym=round((r-l)/(r+l),4),central=edge(98,158),
                templeL=edge(64,92),templeR=edge(164,192),
                sideL=round(float(h[82:145,48:90].mean()),4),
                sideR=round(float(h[82:145,166:208].mean()),4))


def canvas(points,rgb):
    h,w=rgb.shape[:2]
    a=np.float32([[p.x*w,p.y*h] for p in points])
    axis=a[263]-a[33]
    axis/=max(1.0,np.linalg.norm(axis))
    span=float((a[454]-a[234])@axis)
    if not .19*w<span<.67*w or abs(float(axis[1]))>.23:
        return None,dict(error="landmarks")
    down=np.float32([-axis[1],axis[0]])
    box=np.float32([a[168]+span*(i*axis+j*down) for i,j in [(-1,-1.1),(1,-1.1),(-1,1.25)]])
    warp=cv.getAffineTransform(box,np.float32([[0,0],[256,0],[0,300]]))
    aligned=cv.warpAffine(rgb,warp,(256,300),borderValue=(232,232,232))
    m=mask_data(aligned)[:151]==1
    return m,measure(m)


def studio(tile):
    # The frontal cells have a cheek width of about 40 pixels. Enlarging
    # the detector input doesn't magically restore photographic details.
    rgb=cv.resize(tile,None,fx=2,fy=2,interpolation=cv.INTER_CUBIC)
    faces=face.detect(read(rgb)).face_landmarks
    if len(faces)!=1:
        return None,dict(error="detection")
    return canvas(faces[0],rgb)


def silhouette(tile):
    # Fixed-light neutral plates: estimate the achromatic background
    # from both edges, interpolating the falloff over each scanline.
    h,w=tile.shape[:2]
    val=tile.astype(np.float32)
    lo=np.median(val[:,:5,:],axis=1,keepdims=True)
    hi=np.median(val[:,-5:,:],axis=1,keepdims=True)
    bg=lo+(hi-lo)*np.linspace(0,1,w,dtype=np.float32)[None,:,None]
    area=(np.abs(val-bg).max(axis=2)>28)[:round(.58*h)]
    # A neck from the previous row can colour the first JPEG block in
    # this cell. Keep the connected silhouette, not that detached strip.
    n,labels,stats,_=cv.connectedComponentsWithStats(area.astype(np.uint8))
    if n<=1:
        return dict(error="missing")
    y,x=np.nonzero(labels==1+np.argmax(stats[1:,cv.CC_STAT_AREA]))
    if len(x)<.012*w*h:
        return dict(error="missing")
    top=round(float(np.percentile(y,1))/h,4)
    width=round(float(np.percentile(x,99)-np.percentile(x,1))/w,4)
    result=dict(top=top,width=width)
    if top<.022 or width>.93:
        result["error"]="clipped"
    elif top>.43 or width<.17:
        result["error"]="outlier"
    return result


def signature(uid):
    return (WORK/"masks"/(uid+".bin"))


def reference(uid,entry,photo,legacy):
    sha=photo["sha"]
    status=dict(sha=sha,primary=photo["primary"],yaw=photo.get("yaw"),pitch=photo.get("pitch"),
                widthPx=photo.get("width"),checks=photo.get("checks",[]))
    blocked=set(status["checks"]) & {"ambiguous","duplicate","secondary","multiple","small","undetected"}
    if blocked or not status["widthPx"]:
        return None,dict(status,error="unreliablePhoto")
    if status["yaw"]>36 or status["pitch"]>32:
        return None,dict(status,error="notFrontal")
    best=next((x for x in legacy["photos"] if x["path"]==legacy["best"]),None)
    src=next(x for x in entry["photoDetails"] if x["sha256"]==sha and x["id"]==uid)
    path=Path(src["path"])
    assert path.name.startswith(uid+"_") and hashlib.sha256(path.read_bytes()).hexdigest()==sha
    # The legacy masks were made with the best QA262 path, not necessarily
    # the 272 selection. Their source digest must match this specific photo.
    if best and best["sha256"]==sha and (MASK/(uid+".png")).exists():
        mask=cv.imread(str(MASK/(uid+".png")),cv.IMREAD_GRAYSCALE)
    else:
        item=next(f for f in people[uid]["photos"] if f["sha256"]==sha)
        mask=extract(uid,item,hair_mask=True)
    if not isinstance(mask,np.ndarray) or mask.shape!=(300,256):
        return None,dict(status,error="noMask")
    m=mask[:151]==1
    return m,dict(status,**measure(m))


def references(order):
    (WORK/"masks").mkdir(parents=True,exist_ok=True)
    inventory=load(Path("build/QA269/Inventaire.json"))
    photos=load(ROOT/"Peau/portraits.json")
    audit=load(Path("build/QA262/photo_audit.json"))
    cache=WORK/"references.json"
    valid=hashlib.sha256((ROOT/"Peau/portraits.json").read_bytes()+str(VERSION).encode()).hexdigest()
    existing=load(cache) if cache.exists() else {}
    data=existing.get("rows",{}) if existing.get("key")==valid else {}
    for n,uid in enumerate(order):
        if uid in data and signature(uid).exists():
            continue
        masks=[]
        entries=[]
        for it in photos[uid]["photos"]:
            m,row=reference(uid,inventory[uid],it,audit[uid])
            if m is not None:
                row["index"]=len(masks)
                masks.append(np.packbits(m).tobytes())
            entries.append(row)
        signature(uid).write_bytes(b"".join(masks))
        data[uid]=entries
        if n%500==499:
            save(cache,dict(key=valid,rows=data))
            print("références",len(data),flush=True)
    save(cache,dict(key=valid,rows=data))
    return data


def compare(uid,refs,mask,obs):
    if mask is None or obs.get("error"):
        return []
    data=signature(uid).read_bytes()
    comparisons=[]
    for row in refs[uid]:
        if row.get("error"):
            continue
        start=row["index"]*4832
        ref=np.unpackbits(np.frombuffer(data[start:start+4832],np.uint8)).reshape(151,256).astype(bool)
        iou=float((ref & mask).sum()/(ref | mask).sum())
        diff={k:round(obs[k]-row[k],4) for k in ("height","width","volume","asym","central",
              "templeL","templeR","sideL","sideR") if obs.get(k) is not None and row.get(k) is not None}
        reasons=set(row["flags"]+obs["flags"])
        if row["yaw"]>19 or row["pitch"]>17 or row["widthPx"]<70:
            reasons.add("angleOrSize")
        if "templeL" not in diff or "templeR" not in diff:
            reasons.add("templeUnclear")
        comparisons.append(dict(sha=row["sha"],primary=row["primary"],iou=round(iou,5),
                         diff=diff,flags=sorted(reasons)))
    return comparisons


def sheets(folder,refs,limit=None,closeup=False,cached=False,keep=None):
    cache=WORK/folder.name
    cache.mkdir(exist_ok=True)
    found={}
    for meta in sorted(folder.glob("???.json"))[:limit]:
        image=meta.with_suffix(".jpg")
        source=meta.with_suffix(".b64")
        try:
            stamp=tuple((f.stat().st_size,f.stat().st_mtime_ns) if f.is_file() else None for f in (meta,image,source))
            if keep is not None and keep.get(meta,(None,))[0]==stamp:
                batch=keep[meta][1]
                assert not (found.keys() & batch.keys()),meta
                found.update(batch)
                continue
            if source.exists() and (not image.exists() or source.stat().st_mtime_ns>image.stat().st_mtime_ns):
                raw=base64.b64decode(source.read_text(encoding="utf-8-sig"))
            elif image.exists():
                raw=image.read_bytes()
            else:
                continue
            if not raw.endswith(b"\xff\xd9"):
                continue
            ids=load(meta)
        except (ValueError,binascii.Error,OSError):
            continue
        cols,rows=(1,3) if closeup else (3,8)
        assert 1<=len(ids)<=cols*rows
        assert len(set(r[0] for r in ids))==len(ids)
        token=str(VERSION)+("-close" if closeup else "")
        key=hashlib.sha256(raw+meta.read_bytes()+token.encode()+json.dumps([refs[r[0]] for r in ids]).encode()).hexdigest()
        dest=cache/meta.name
        existing=load(dest) if dest.exists() else {}
        reuse=key==existing.get("key")
        if reuse and existing.get("silhouette")==SILHOUETTE:
            batch=existing["rows"]
        elif cached and not reuse:
            continue
        else:
            frame=cv.cvtColor(cv.imdecode(np.frombuffer(raw,np.uint8),cv.IMREAD_COLOR),cv.COLOR_BGR2RGB)
            h,w=frame.shape[:2]
            assert abs(2-w/h)<.03 and w>=1200
            batch={}
            for idx,row in enumerate(ids):
                uid=row[0]
                y,x=divmod(idx,cols)
                tiles=[frame[round(y*h/rows):round((y+1)*h/rows),
                             round((x*5+j)*w/(5*cols)):round((x*5+j+1)*w/(5*cols))] for j in range(5)]
                silhouettes={name:silhouette(im) for name,im in zip(ANGLES,tiles)}
                if reuse:
                    batch[uid]=dict(existing["rows"][uid],views=silhouettes)
                    continue
                mask,obs=studio(tiles[0])
                comparisons=compare(uid,refs,mask,obs)
                batch[uid]=dict(page=meta.stem,slot=idx,cut=row[-1],triangles=row[4]+row[5],
                                views=silhouettes,front=obs,comparisons=comparisons)
            save(dest,dict(key=key,rows=batch,silhouette=SILHOUETTE))
            if int(meta.stem)%10==0 or meta.stem=="001":
                print(folder.name,meta.stem,flush=True)
        assert not (found.keys() & batch.keys()),meta
        if keep is not None:
            keep[meta]=(stamp,batch)
        found.update(batch)
    return found


def report(order,refs,before,after,folder=WORK):
    folder.mkdir(exist_ok=True,parents=True)
    rows=[]
    counts=Counter()
    errors=Counter()
    for uid in order:
        old,new=before.get(uid),after.get(uid)
        views=new or old
        x={r["sha"]:r for r in old["comparisons"]} if old else {}
        y={r["sha"]:r for r in new["comparisons"]} if new else {}
        # Fix the reference independently of the measured match. No cherry-
        # picking the mask with the highest score. Store every other comparison.
        eligible=[r for r in refs[uid] if not r.get("error")]
        eligible.sort(key=lambda t:(not t["primary"],bool(t["flags"]),t["yaw"]+t["pitch"],t["sha"]))
        sha=eligible[0]["sha"] if eligible else None
        a,b=x.get(sha),y.get(sha)
        case=b if new else a
        flags=set()
        extremes=set()
        for stage,group in (("avant",old),("apres",new)):
            if not group:
                continue
            for name,v in group["views"].items():
                if "error" in v:
                    flags.add(stage+"_"+name+"_"+v["error"])
            if group["front"].get("error"):
                flags.add(stage+"_"+group["front"]["error"])
            tests=group["comparisons"]
            if tests:
                spread=max(r["iou"] for r in tests)-min(r["iou"] for r in tests)
                if spread>.17:
                    flags.add("divergentReferences")
        if not eligible:
            flags.add("unusablePhoto" if refs[uid] else "noPhoto")
        else:
            target=eligible[0]
            # A clipped source, a bald region between the temples or a
            # turned portrait must not be interpreted as a parting.
            if target["central"] is None:
                flags.add("crownUnclear")
            if abs(target["asym"])>.35 and target["yaw"]>8:
                flags.add("poseAsymmetry")
            if "resolution" in target["checks"] and target["widthPx"]<90:
                flags.add("lowResolution")
            for block in (old,new):
                if block and block["front"].get("central") is None:
                    flags.add("crownUnclear")
        if a:
            flags.update(a["flags"])
        if b:
            flags.update(b["flags"])
        delta=round(b["iou"]-a["iou"],5) if a and b else None
        if old and new and old["slot"]!=new["slot"]:
            flags.add("changedSlot")
        if case:
            diff=case["diff"]
            for trait,lim in (("height",.145),("width",.195),("volume",.215),("asym",.125),
                              ("central",.115),("templeL",.17),("templeR",.17),("sideL",.24),("sideR",.24)):
                if abs(diff.get(trait,0))>lim:
                    extremes.add(trait+("+" if diff[trait]>0 else "-"))
            if case["iou"]<.4:
                extremes.add("lowOverlap")
        profile={}
        if old and new:
            for angle in ANGLES:
                av,bv=old["views"][angle],new["views"][angle]
                if not av.get("error") and not bv.get("error"):
                    profile[angle]=dict(top=round(bv["top"]-av["top"],4),width=round(bv["width"]-av["width"],4))
                    if abs(profile[angle]["top"])>.085 or abs(profile[angle]["width"])>.13:
                        extremes.add("moved_"+angle)
        hardFlags=flags-{"templeUnclear"}
        if not views:
            status="attente"
        elif not eligible:
            status="reference_insuffisante"
        elif hardFlags or not case:
            status="incertain"
        elif not old:
            status="sans_avant"
        elif not new:
            status="avant_seul"
        elif delta is None:
            status="incertain"
        elif delta<-.035:
            status="recul_mesure"
        elif delta>.035:
            status="gain_mesure"
        else:
            status="variation_faible"
        counts[status]+=1
        if views:
            errors.update(flags)
        rows.append(dict(uid=uid,etat=status,avant=a["iou"] if a else None,apres=b["iou"] if b else None,
                         delta=delta,photo=sha,incertitudes=sorted(flags),extremes=sorted(extremes),
                         differences=case["diff"] if case else {},variationAngles=profile,
                         plancheAvant=old["page"] if old else None,plancheApres=new["page"] if new else None,
                         place=views["slot"] if views else None))
    comparable=[r for r in rows if r["etat"] in {"gain_mesure","recul_mesure","variation_faible"}]
    stats=dict(inventaire=len(order),photos=sum(map(len,refs.values())),
               masquesMesurables=sum(not r.get("error") for items in refs.values() for r in items),
               joueursAvecMasque=sum(any(not r.get("error") for r in items) for items in refs.values()),
               avant=len(before),apres=len(after),paires=len(comparable),etats=counts,incertitudes=errors)
    if comparable:
        stats.update(medianeAvant=median(r["avant"] for r in comparable),
                     medianeApres=median(r["apres"] for r in comparable))
    columns=["uid","etat","plancheAvant","plancheApres","place","avant","apres","delta","extremes",
             "incertitudes","height","width","volume","central","asym","templeL","templeR","sideL","sideR","photo"]
    def write(path,records):
        with (folder/path).open("w",encoding="utf-8-sig",newline="") as stream:
            out=csv.DictWriter(stream,delimiter=";",fieldnames=columns,extrasaction="ignore")
            out.writeheader()
            for r in records:
                out.writerow(dict(r,**r["differences"],extremes=" ".join(r["extremes"]),
                                  incertitudes=" ".join(r["incertitudes"])))
    def ranking(row):
        return (0 if row["etat"]=="recul_mesure" else 1,
                row["delta"] if row["etat"]=="recul_mesure" else 0,
                next((row[k] for k in ("apres","avant") if row[k] is not None),2),row["uid"])
    write("suivi.csv",rows)
    write("priorites.csv",sorted((r for r in rows if r["etat"] not in
        {"attente","incertain","reference_insuffisante"}),key=ranking))
    write("incertains.csv",[r for r in rows if r["etat"] in {"incertain","reference_insuffisante"}])
    save(folder/"comparaison.json",{r["uid"]:r for r in rows})
    save(folder/"bilan.json",stats)
    print(stats)
    return stats


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--before",default="Avant")
    parser.add_argument("--after",default="Apres")
    parser.add_argument("--limit",type=int)
    parser.add_argument("--closeup",action="store_true",help="1 column, 3 rows, 5 angles")
    parser.add_argument("--cached",action="store_true",help="Summarize existing measurements only")
    parser.add_argument("--watch-seconds",type=int,default=0,help="Also ingest sheets arriving for this many seconds")
    args=parser.parse_args()
    order=load(ROOT/"cohorte.json")["order"]
    assert len(set(order))==len(order)==3967
    refs=references(order)
    folder=WORK if (args.before,args.after)==("Avant","Apres") else WORK/(args.before+"-"+args.after)
    end=time.monotonic()+max(0,args.watch_seconds)
    previous=None
    kept={}
    while True:
        old=sheets(ROOT/args.before,refs,args.limit,args.closeup,args.cached,kept)
        new=sheets(ROOT/args.after,refs,args.limit,args.closeup,args.cached,kept)
        state={k:v[0] for k,v in kept.items()}
        if state!=previous:
            report(order,refs,old,new,folder)
            previous=state
        if time.monotonic()>=end or len(new)==len(old)==len(order):
            break
        time.sleep(8)


if __name__=="__main__":
    main()
