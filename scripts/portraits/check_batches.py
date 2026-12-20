"""Read the Studio queue in resumable blocks. No raw image data enters Git.
Front hair overlap measures shape only, never identity or subjective resemblance.
Use --watch to keep measuring as Studio outputs more pages.
"""
from pathlib import Path
import base64, csv, hashlib, time, sys, json, statistics, math
from collections import Counter
import cv2 as cv
import numpy as np
from check_scalps import silhouette, compare, MASK
from inventory269 import publish, read

root=Path("build/QA269")
base=read(root/"Inventaire-base.json")
pool=base["rows"]
catalogue=sorted(pool)
lots=root/"Lots"
audit=root/"Analyse"
audit.mkdir(exist_ok=True)
watch="--watch" in sys.argv
focus="--selection" in sys.argv
if focus:
    selected={uid for squad in read(Path(__file__).with_name("selection269.json")).values() for uid in squad}
    assert len(selected)==88 and selected<=pool.keys() and not watch
count=math.ceil(len(pool)/15)
cv.setNumThreads(1)

def write(file,data):
    name=file.with_suffix(".tmp")
    name.write_text(json.dumps(data,ensure_ascii=False,indent=1),encoding="utf-8")
    name.replace(file)

def inspect(frame,slot,row):
    uid,skin,lips,expression,groom,fibres,wide,chart,beard,style=row
    assert uid in pool and 0<skin<=20000 and 0<lips<=20000 and 0<expression<=20000
    assert 0<groom<=20000 and 0<=fibres<=20000 and 0<wide<skin+groom
    y,x=divmod(slot,3)
    h,w=frame.shape[:2]
    items=[]
    for a in range(4):
        mini=frame[round(y*h/5):round((y+1)*h/5),round((4*x+a)*w/12):round((4*x+a+1)*w/12)]
        items.append(np.ascontiguousarray(mini))
    # Report blank or clipped tiles for manual inspection instead of hiding them.
    flags=[]
    for i,mini in enumerate(items):
        if float(np.mean(mini.std(axis=(0,1))))<12: flags.append("vide-"+str(i))
    score=None
    path=MASK/(uid+".png")
    if path.exists() and pool[uid]["measured"]:
        target=cv.imread(str(path),cv.IMREAD_GRAYSCALE)[:151]==1
        if target.sum()>=120:
            score=compare(silhouette(items[0]),target)
            if score is not None and score<.42: flags.append("silhouette")
    if groom+fibres>19750: flags.append("budget")
    return dict(id=uid,chart=chart,style=style,near=sum(row[1:6]),wide=wide,hair=groom+fibres,facialHair=beard,
                faceHash=hashlib.sha256(items[0].tobytes()).hexdigest(),overlap=score,flags=flags)

def page(i):
    f=lots/f"{i:03}"
    manifest=f.with_suffix(".json")
    photo=f.with_suffix(".jpg")
    incoming=f.with_suffix(".b64")
    if not manifest.exists() or not (photo.exists() or incoming.exists()): return
    if incoming.exists() and (not photo.exists() or incoming.stat().st_mtime_ns>photo.stat().st_mtime_ns):
        raw=base64.b64decode(incoming.read_text(encoding="utf-8-sig"))
        if raw[-2:]!=b"\xff\xd9": return
        photo.write_bytes(raw)
    output=audit/manifest.name
    if output.exists() and output.stat().st_mtime_ns>=max(manifest.stat().st_mtime_ns,photo.stat().st_mtime_ns):
        return read(output)
    rows=read(manifest)
    assert [r[0] for r in rows]==catalogue[(i-1)*15:i*15],i
    im=cv.imread(str(photo))
    assert im is not None and im.shape[1]>=1200 and abs(im.shape[1]/im.shape[0]-2)<.02,(i,im.shape)
    frame=cv.cvtColor(im,cv.COLOR_BGR2RGB)
    results=[inspect(frame,slot,r) for slot,r in enumerate(rows)]
    record=dict(batch=i,sha256=hashlib.sha256(photo.read_bytes()).hexdigest(),records=results)
    write(output,record)
    return record

def revisions(entries):
    """Keep initial pages immutable and re-score each new capture in order."""
    updates={}
    original={r["id"]:r for r in entries}
    for folder in ("Retouches","Finitions"):
        for manifest in sorted((root/folder).glob("???.json")):
            if focus and (folder!="Finitions" or int(manifest.stem)<21):
                continue
            photo=manifest.with_suffix(".jpg")
            if not photo.exists():continue
            image=cv.imread(str(photo))
            assert image is not None and image.shape[1]>=1200 and abs(image.shape[1]/image.shape[0]-2)<.02,manifest
            frame=cv.cvtColor(image,cv.COLOR_BGR2RGB)
            for slot,row in enumerate(read(manifest)):
                uid=row[0]
                if uid not in original:continue
                e=inspect(frame,slot,row)
                e.update(folder=folder,page=manifest.stem,slot=slot,initial=original[uid]["overlap"])
                updates[uid]=e
    if focus:
        assert set(updates)==selected
    write(root/("Corrections88.json" if focus else "Corrections.json"),updates)
    return [updates.get(e["id"],e) for e in entries]

def save(entries):
    hashes=Counter(e["faceHash"] for e in entries)
    updates={}
    report=root/"Ecarts-visage.csv"
    outliers={}
    if report.exists() and not watch:
        with report.open(encoding="utf-8-sig",newline="") as stream:
            for row in list(csv.reader(stream,delimiter=";"))[1:]:
                if len(row)>2 and float(row[2])>4:
                    outliers[row[0]]=row[1]
    priorities=Counter()
    for e in entries:
        uid=e["id"]
        flags=e["flags"][:]
        if hashes[e["faceHash"]]>1:flags.append("doublon exact")
        r=pool[uid]
        if uid in outliers: flags.append("proportions du visage")
        if flags: priorities["signales"]+=1
        if flags or not r["measured"]: priorities["aVerifierOuDocumenter"]+=1
        note="Sans photo" if not r["photos"] else "Quatre vues contrôlées par programme"
        if r["photos"] and not r["measured"]:note="Référence non mesurable"
        if e["overlap"] is not None: note="Silhouette comparée par programme"
        if flags: note+=" · à revoir ("+", ".join(flags)+")"
        if e.get("folder"):note+=" · nouvelle capture"
        updates[uid]=dict(model="Studio · "+str(e["near"])+" triangles de près",hair="Coupe "+str(e["style"])+" · "+str(e["hair"])+" triangles",
            textures="Peau, lèvres et cheveux contrôlés · "+e["chart"],integration="Généré en galerie et relié aux effectifs" if r["slots"] else "Généré en galerie uniquement",visual=note)
    write(root/("Etapes88.json" if focus else "Inventaire-etapes.json"), updates)
    scores=[r["overlap"] for r in entries if r["overlap"]!=None]
    progress=dict(rendered=len(entries),assigned=sum(pool[r["id"]]["slots"]>0 for r in entries),slots=sum(pool[r["id"]]["slots"] for r in entries),
                  flagged=sum(bool(e["flags"]) for e in entries), compared=len(scores),median=statistics.median(scores) if scores else None,
                  frontDuplicates=sum(n-1 for n in hashes.values()),noPhoto=sum(not pool[e["id"]]["photos"] for e in entries))
    changed=[e for e in entries if e.get("folder")]
    paired=[e["overlap"]-e["initial"] for e in changed if e["overlap"] is not None and e["initial"] is not None]
    progress.update(priorities=dict(priorities),retakes=len(changed),paired=len(paired),improved=sum(1 for v in paired if v>0.01),
                    declined=sum(1 for v in paired if v<-.01),empty=sum(any(k.startswith("vide-") for k in e["flags"]) for e in entries),
                    budget=sum("budget" in e["flags"] for e in entries))
    for level in ("near","wide"):
        size=[e[level] for e in entries]
        progress[level]=dict(min=min(size),median=statistics.median(size),max=max(size))
    write(root/("Bilan88.json" if focus else "Bilan-auto.json"),progress)
    print(progress,flush=True)

deadline=time.monotonic()+5400
prior=0
while True:
    seen=[p for i in range(1,count+1) if (p:=page(i))]
    if seen and len(seen)!=prior:
        assert len({p["sha256"] for p in seen})==len(seen),"Planche répétée"
        prior=len(seen)
        entries=[r for p in seen for r in p["records"]]
        if focus:
            entries=[r for r in entries if r["id"] in selected]
        if not watch or prior==count: entries=revisions(entries)
        save(entries)
        if not focus and (prior==count or prior%10==0 or not watch): publish(pool,base["totals"])
    if not watch or len(seen)==count or time.monotonic()>deadline or (root/"fin.txt").exists():break
    time.sleep(4)
