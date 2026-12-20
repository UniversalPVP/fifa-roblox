"""Reconcile each UID with the actual traces, photos, captures and review notes.

Run from the root after trace272, review272 and haircheck272. Supports
partially captured batches. All private working data stays in build/QA272.
"""
import argparse
import base64
import binascii
from collections import Counter, defaultdict
import csv
import hashlib
import json
from pathlib import Path
import statistics
import struct

ROOT=Path("build/QA272")
DEST=ROOT/"Suivi"
ZOOMS=("Reference","Relecture","Finition","Final")
TAKES={"Avant":24,"Apres":24,**dict.fromkeys(ZOOMS,3)}
PLACES={"Avant272":["Avant"],"Lumiere272":["Reference"],"Revision272":["Relecture"],
        "Peigne272":["Peigne"],"Brossage272":["Finition","TournagePriorites","Match/Premiere"],
        "MatchAvant272":["Match/Avant"],"GalerieFinal272":["Final","Apres"],
        "Seconde272":["Apres"],"StudioKits272":["Final","Match/Portraits"],"MatchRevu272":["Match/Final"],
        "Salon272":["Apres"],"Effectifs272":["Apres"],"Boucles272":["Apres"],
        "CopieBoucles272":["Apres"],"Attaches272":["Apres"],"AttachesBis272":["Apres"],
        "Teinte272":["Apres"],"TeinteBis272":["Apres"],"TeinteTer272":["Apres"]}
MEASURED={"variation_faible","gain_mesure","recul_mesure"}


def load(f,default=None):
    if default is not None and not f.is_file():
        return default
    return json.loads(f.read_text(encoding="utf-8-sig"))


def write(f,obj):
    tmp=f.with_suffix(".tmp")
    tmp.write_text(json.dumps(obj,ensure_ascii=False,indent=1,allow_nan=False),encoding="utf-8")
    tmp.replace(f)


def sha(b):
    return hashlib.sha256(b).hexdigest()


def dimensions(raw):
    if raw[:2]!=b"\xff\xd8" or raw[-2:]!=b"\xff\xd9":
        raise ValueError("JPEG incomplet")
    i=2
    while raw[i:i+1]==b"\xff":
        marker=raw[i+1]
        if marker in (192,193,194):
            return struct.unpack_from(">HH",raw,i+5)
        i+=2+struct.unpack_from(">H",raw,i+2)[0]
    raise ValueError("JPEG non identifiable")


def sheets(folder,limit,allids,warnings):
    roster={}
    assets={}
    for path in sorted((ROOT/folder).glob("???.json")):
        src=path.with_suffix(".b64")
        jpg=path.with_suffix(".jpg")
        try:
            data=load(path)
            if not jpg.exists() and not src.exists():
                warnings.append(str(path)+ " en attente")
                continue
            packed=base64.b64decode(src.read_text(encoding="utf-8-sig")) if src.exists() else None
            raw=jpg.read_bytes() if jpg.exists() else packed
            if packed and packed!=raw:
                warnings.append(str(path)+" : les versions JPG et base64 diffèrent")
                continue
            h,w=dimensions(raw)
            if w<1200 or abs(w/h-2)>.03:
                raise ValueError("dimensions")
        except (ValueError,binascii.Error,OSError,struct.error,IndexError) as error:
            warnings.append(str(path)+" "+str(error))
            continue
        assert 1<=len(data)<=limit,path
        ids=[r[0] for r in data]
        asset=dict(sha=sha(raw),manifest=sha(path.read_bytes()),uids=ids,dimensions=[w,h])
        assets[path.stem]=asset
        for i,uid in enumerate(ids,1):
            assert uid in allids and uid not in roster,(uid,path)
            roster[uid]=dict(page=path.stem,slot=i,sha=asset["sha"])
    return roster,assets


def notes(inventory):
    records=defaultdict(list)
    frozen=sorted((ROOT/"Peau").glob("physionomies*.json"))
    pending=[ROOT/(name+".json") for name in ("Retours","RetoursPeau","LectureA","LectureB","LectureC","Complement")]
    for f in frozen+[p for p in pending if p.exists()]:
        for uid,v in load(f).items():
            assert uid in inventory,(uid,f)
            refs={k["sha256"] for k in inventory[uid]["photoDetails"]}
            observed=set(v.get("photos",[]))
            assert observed<=refs,(uid,f,"photo")
            # A groom decision by itself is not a full face review. The
            # separate hair pass is logged by its operator per observed UID.
            records[uid].append(dict(file=f.name,photos=sorted(observed),
                note=v.get("note",""),status=v.get("statut",v.get("etat","")),
                hair="Coiffure" in f.name or f in pending,
                late=f in pending,
                preserve=bool(v.get("preserve"))))
    return records


def checked_assessments(stage,assets,materials):
    """Ignore volume scores for older versions of a recaptured sheet."""
    valid=set()
    for page,meta in assets.items():
        cache=load(ROOT/"Volumes"/stage/(page+".json"),{})
        if not cache:
            continue
        samples=ROOT/stage/(page+".json")
        pic=samples.with_suffix(".jpg")
        raw=pic.read_bytes() if pic.exists() else base64.b64decode(samples.with_suffix(".b64").read_text(encoding="utf-8-sig"))
        version=b"1-close" if stage in ZOOMS else b"1"
        fingerprint=sha(raw+samples.read_bytes()+version+json.dumps([materials[uid] for uid in meta["uids"]]).encode())
        if cache["key"]==fingerprint and set(cache["rows"])==set(meta["uids"]) and cache.get("silhouette")==2:
            valid.update(meta["uids"])
    return valid


def fixtures():
    """Track test place files independently from Studio capture evidence.

    An edited or re-saved place must never be treated as the historical binary
    used to produce an older screenshot. Names are associations from the
    operator, not proof that a particular scene was seen in a match.
    """
    results={}
    for stem in sorted(PLACES.keys()|{p.stem for p in ROOT.glob("*.rbxl")}):
        path=ROOT/(stem+".rbxl")
        entry=results[path.name]=dict(groupes=PLACES.get(stem,[]),disponible=path.is_file())
        if not path.is_file():
            continue
        data=path.read_bytes()
        entry.update(octets=len(data),sha=sha(data),
                     format=bool(data.startswith(b"<roblox!") and data.endswith(b"</roblox>")))
        newer=[]
        for group in entry["groupes"]:
            shots=(ROOT/group).glob("???.json") if "/" not in group else (ROOT/"Match").glob(group[6:]+"*.jpg")
            if any(path.stat().st_mtime>f.stat().st_mtime for f in shots):
                newer.append(group)
        entry["fichier_plus_recent_que_les_captures"]=newer
    media={}
    for path in [*sorted((ROOT/"Match").glob("*.jpg")),*sorted((ROOT/"Videos").glob("*.mp4"))]:
        data=path.read_bytes()
        item=media[path.relative_to(ROOT).as_posix()]=dict(octets=len(data),sha=sha(data))
        if path.suffix==".jpg":
            pack=path.with_suffix(".b64")
            try:
                item["dimensions"]=list(reversed(dimensions(data)))
                if pack.is_file():
                    item["correspondance_b64"]=data==base64.b64decode(pack.read_text(encoding="utf-8-sig"))
            except (ValueError,binascii.Error,OSError,struct.error,IndexError):
                item["incomplet"]=True
    write(DEST/"places.json",dict(places=results,medias=media))
    return results


def refresh(order,include_all):
    """Optional heavier recomputation. Requires the fit271 Python environment."""
    from haircheck272 import WORK, references, sheets as scan, report
    from shapecheck272 import closeups
    refs=references(order)
    if include_all:
        report(order,refs,scan(ROOT/"Avant",refs),scan(ROOT/"Apres",refs))
    before=scan(ROOT/"Reference",refs,closeup=True)
    for stage in ZOOMS[1:]:
        newer=scan(ROOT/stage,refs,closeup=True)
        if newer and before:
            report(order,refs,before,newer,WORK/("Reference-"+stage))
            closeups("Reference",stage)


def zooms(captures,measurements):
    """Only compare the same subjects and masks on verified versions.

    The face error, as a fraction of cheek width, should go down. Hair-mask
    overlap should go up. Neither one determines perceived resemblance.
    """
    series={}
    summary={}
    for stage in ZOOMS[1:]:
        folder="Reference-"+stage
        metric=load(ROOT/"Volumes"/folder/"comparaison.json",{})
        face=load(ROOT/"Formes"/("captures-"+folder+".json"),{})
        valid=measurements[stage]&measurements["Reference"]
        rows=series[stage]={}
        for uid in captures[stage].keys() & captures["Reference"].keys():
            a,b=captures["Reference"][uid],captures[stage][uid]
            row=rows[uid]={}
            f=face.get(uid,{})
            if f.get("photos")==[a["sha"],b["sha"]] and f["slot"]==a["slot"]==b["slot"]:
                row.update(e0=f["e0"],e1=f["e1"])
            hair=metric.get(uid,{})
            if uid in valid and (hair.get("plancheAvant"),hair.get("plancheApres"))==(a["page"],b["page"]):
                row["etat"]=hair["etat"]
                if hair["etat"] in MEASURED:
                    row.update(i0=hair["avant"],i1=hair["apres"])
    for before,after in [("Reference",s) for s in ZOOMS[1:]]+[("Relecture","Finition"),("Finition","Final")]:
        if not series[after]:
            continue
        result=summary[before+"-"+after]={}
        for name,channel,aggregate,guard,sign in [("reperes","e",statistics.mean,.005,-1),
                                                  ("cheveux","i",statistics.median,.035,1)]:
            pairs=[]
            for uid,v in sorted(series[after].items()):
                start=v if before=="Reference" else series[before].get(uid,{})
                first=channel+("0" if before=="Reference" else "1")
                if first in start and channel+"1" in v:
                    pairs.append((uid,start[first],v[channel+"1"]))
            if pairs:
                gains=[u for u,x,y in pairs if sign*(y-x)>guard+1e-10]
                losses=[u for u,x,y in pairs if sign*(y-x)<-guard-1e-10]
                result[name]=dict(effectif=len(pairs),marge=guard,statistique=aggregate.__name__,
                    debut=aggregate(v[1] for v in pairs),fin=aggregate(v[2] for v in pairs),
                    gains=gains,reculs=losses,faibles=len(pairs)-len(gains)-len(losses))
    write(DEST/"gros_plans.json",dict(mesures=summary,detail=series))
    return series


def compare(inventory):
    results={}
    before=ROOT/"Trace/avant.jsonl"
    after=ROOT/"Trace/apres.jsonl"
    with before.open(encoding="utf-8") as a,after.open(encoding="utf-8") as b:
        for line0,line1 in zip(a,b,strict=True):
            old,new=json.loads(line0),json.loads(line1)
            uid=new["uid"]
            assert uid==old["uid"] and uid not in results,uid
            slots=sorted(new.get("slots",[]))
            assert slots==sorted(old.get("slots",[]))
            # The gallery indexes club index and squad slot. gameId can be
            # inherited from the original club for national-team callups.
            assert slots==sorted(t["index"]*100+t["slot"] for t in inventory[uid]["teams"] if t["slot"]),uid
            x,y=old["final"],new["final"]
            changed=sorted(k for k in x.keys()|y.keys() if x.get(k)!=y.get(k))
            if uid=="J1004725":
                assert not changed,"profil témoin"
            results[uid]=dict(slots=slots,changes=changed,review="review" in new,
                              category=y.get("category"),shape="shape" in new.get("review",{}))
    assert len(results)==3967
    assert Counter(z for r in results.values() for z in r["slots"])==Counter(
        i*100+j for i in range(1,145) for j in range(1,27))
    return results


def main(args):
    DEST.mkdir(parents=True,exist_ok=True)
    order=load(ROOT/"cohorte.json")
    allids=order["order"]
    inventory=load(Path("build/QA269/Inventaire.json"))
    assert len(allids)==len(inventory)==3967 and set(allids)==inventory.keys()
    controls=Path("../FIFA prompte/PLEIN-AXE-271-controles.json")
    assert sha(controls.read_bytes())==order["controls"]
    flags=load(controls)["profils"]
    if args.measure or args.measure_close:
        refresh(allids,args.measure)
    reviewed=notes(inventory)
    promoted=load(ROOT/"retours_appliques.json",{})
    lineup=load(ROOT/"EffectifFinal.json",{})
    tests=load(ROOT/"MesuresFinal.json",[])
    match_ok=bool(len(lineup)==22 and len(tests)>=2 and
                  all(row["texture"]==22 and row["partial"]==0 for row in tests))
    match_slots={uid:k for k,uid in lineup.items()}
    reports=load(ROOT/"observations.json",{})
    rechecked=load(ROOT/"revues_apres.json",{})
    for path in sorted(ROOT.glob("RevueCibles*.json")):
        revised=load(path)
        assert all(isinstance(s,str) and s.strip() for s in revised.values()),path
        rechecked.update(revised)
    assert rechecked.keys()<=inventory.keys()
    for path in sorted(ROOT.glob("Rendus*.json")):
        page_notes=load(path)
        assert not reports.keys()&page_notes.keys(),path
        assert all(isinstance(s,str) and s.strip() for s in page_notes.values()),path
        reports.update(page_notes)
    assert reports.keys()<=inventory.keys()
    traces=compare(inventory)
    hair=load(ROOT/"Volumes/comparaison.json",{})
    photos=load(ROOT/"Peau/portraits.json")
    fitting=load(ROOT/"fit272.json",{})
    forms=load(ROOT/"Formes/projection.json",{})
    materials=load(ROOT/"Volumes/references.json",{}).get("rows",{})
    warnings=[]
    captures={}
    sheets_info={}
    places=fixtures()
    for group,n in TAKES.items():
        captures[group],sheets_info[group]=sheets(group,n,inventory,warnings)
    measurements={stage:checked_assessments(stage,sheets_info[stage],materials) for stage in TAKES}
    series=zooms(captures,measurements)
    remaining={}
    for stage,page_size in TAKES.items():
        ids=allids if stage not in ZOOMS else allids[:48]
        missing=[uid for uid in ids if uid not in captures[stage]]
        remaining[stage]=dict(a_capturer=missing,
            a_mesurer=sorted(captures[stage].keys()-measurements[stage]),
            lots_incomplets=[i//page_size+1 for i in range(0,len(ids),page_size)
                             if any(u not in captures[stage] for u in ids[i:i+page_size])])
        for name,plate in sheets_info[stage].items():
            offset=(int(name)-1)*page_size
            if plate["uids"]!=allids[offset:offset+page_size]:
                warnings.append(f"{stage} {name} ordre modifié, correspondance uniquement par UID")
    write(DEST/"manquants.json",remaining)
    entries={}
    for n,uid in enumerate(allids):
        source=inventory[uid]
        trace=traces[uid]
        audit=photos[uid]
        metric=hair.get(uid,{})
        notes_here=reviewed[uid]
        digests={r["sha256"] for r in source["photoDetails"]}
        assert digests==set(p["sha"] for p in audit["photos"]),(uid,"photo")
        if args.verify_photos:
            for entry in source["photoDetails"]:
                path=Path(entry["path"])
                assert entry["id"]==uid and path.name.startswith(uid+"_"),uid
                assert sha(path.read_bytes())==entry["sha256"],uid
        digests_read={s for r in notes_here for s in r["photos"]}
        primary=next((r["sha256"] for r in source["photoDetails"] if r["path"]==source["best"]),None)
        hair_seen=bool(primary and any(x["hair"] and primary in x["photos"] for x in notes_here))
        info={g:rows.get(uid) for g,rows in captures.items()}
        note=reports.get(uid,"")
        paired=bool(info["Avant"] and info["Apres"])
        if any(info[group] and uid not in measurements[group] for group in ("Avant","Apres")):
            metric={"etat":"mesure_en_attente","incertitudes":["mesure_coiffure_en_attente"]}
        if paired and info["Avant"]["sha"]==info["Apres"]["sha"] and trace["changes"]:
            warnings.append(uid+" : planche identique avant et après sur un portrait modifié")
        issues=list(metric.get("incertitudes",[]))
        if not digests:
            issues.append("sans_photo")
        elif not audit.get("traits"):
            issues.append("repères_frontaux_insuffisants")
        if not trace["slots"]:
            issues.append("hors_effectifs_actifs")
        if not paired:
            issues.append("paire_incomplète")
        if paired and (metric.get("plancheAvant")!=info["Avant"]["page"] or
                       metric.get("plancheApres")!=info["Apres"]["page"]):
            issues.append("mesure_coiffure_en_attente")
        if not digest_notes_ok(notes_here):
            issues.append("référence_à_revoir")
        if not note:
            issues.append("sans_note_de_rendu")
        mask_count=sum(not r.get("error") for r in materials.get(uid,[]))
        records={g:(r["page"]+"-"+str(r["slot"]).zfill(2) if r else "") for g,r in info.items()}
        trial,finish,final=[series[s].get(uid,{}) for s in ZOOMS[1:]]
        entries[uid]=dict(uid=uid,lot=n//24+1,place=n%24+1,
            groupe="priorité" if uid in order["priority"] else "tirage" if uid in order["sample"] else "suite",
            equipes=" ".join(t["code"] for t in source["teams"]),affectations=len(trace["slots"]),
            controles=" ".join(flags.get(uid,{})),photos=len(source["photoDetails"]),masques=mask_count,
            mesures_frontales=int(bool(audit.get("traits"))),photos_relues_avec_empreinte=len(digests_read),
            photos_restantes=len(digests-digests_read),
            note_photo=int(any(not x["hair"] and x["note"] and x["photos"] for x in notes_here)),
            relecture_cheveux=int(hair_seen),photo_coiffure=primary if hair_seen else "",
            lecture_deuxieme_passe=int(any(x["late"] for x in notes_here)),
            retouche_deuxieme_passe=int(uid in promoted and not promoted[uid].startswith("Signalements") and bool(trace["changes"])),
            retouche_troisieme_passe=int(promoted.get(uid,"").startswith("Signalements") and bool(trace["changes"])),
            charge_en_match=int(match_ok and uid in match_slots),
            capture_match=next((k for k in ("H06","H01") if lineup.get(k)==uid and
                                (ROOT/"Match"/("Final"+k+".jpg")).exists()),""),
            correction_mesuree=int(bool(trace["changes"])),champs=" ".join(trace["changes"]),
            forme_appliquee=int(trace["shape"]),etat_forme=forms.get(uid,{}).get("status",""),
            categorie=trace["category"],implantation=fitting.get(uid,""),
            rendu_avant=records["Avant"],rendu_apres=records["Apres"],paire=int(paired),
            gros_plan_avant=records["Reference"],gros_plan_essai=records["Relecture"],
            controle_gros_plan=trial.get("etat",""),gros_plan_finition=records["Finition"],
            controle_finition=finish.get("etat",""),gros_plan_final=records["Final"],
            controle_final=final.get("etat",""),reperes_avant=(final or finish or trial).get("e0"),
            reperes_essai=trial.get("e1"),reperes_finition=finish.get("e1"),reperes_final=final.get("e1"),
            suivi_cheveux=metric.get("etat",""),couverture_avant=metric.get("avant"),
            couverture_apres=metric.get("apres"),variation=metric.get("delta"),
            note_rendu=int(bool(note)),observation=note,revue_apres_correction=rechecked.get(uid,""),
            controle_final_restant=int(uid not in rechecked and
                (not note or promoted.get(uid,"").startswith("Signalements"))),
            incertitudes=" ".join(sorted(set(issues))),
            empreintes=sorted(digests),relectures=notes_here,emplacements=trace["slots"])
    values=list(entries.values())
    with (DEST/"suivi.csv").open("w",encoding="utf-8-sig",newline="") as stream:
        columns=[k for k in values[0] if k not in {"empreintes","relectures","emplacements"}]
        out=csv.DictWriter(stream,fieldnames=columns,delimiter=";",extrasaction="ignore")
        out.writeheader()
        out.writerows(values)
    write(DEST/"suivi.json",entries)
    write(DEST/"preuves.json",sheets_info)
    summary={k:sum(r[k] for r in values) for k in ("affectations","photos","photos_restantes","masques","mesures_frontales",
             "photos_relues_avec_empreinte","note_photo","relecture_cheveux","correction_mesuree",
             "forme_appliquee","paire","note_rendu","lecture_deuxieme_passe","retouche_deuxieme_passe",
             "retouche_troisieme_passe","charge_en_match","controle_final_restant")}
    summary.update(uids=len(entries),photographies_verifiees_sur_disque=args.verify_photos,
        references_commentees=sum(bool(r["note_photo"] or r["relecture_cheveux"]) for r in values),
        uid_mesures_par_version={k:len(v) for k,v in measurements.items()},
        uid_reperes_de_face={k:sum("e1" in row for row in rows.values()) for k,rows in series.items()},
        lots_a_capturer={k:len(v["lots_incomplets"]) for k,v in remaining.items()},
        places_presentes=[k for k,v in places.items() if v["disponible"]],
        sans_affectation=sum(not r["affectations"] for r in values),sans_photo=sum(not r["photos"] for r in values),
        captures={k:len(v) for k,v in captures.items()},alertes=warnings,
        premier_sans_relecture_photo=next((r["uid"] for r in values if r["photos_restantes"]),None),
        premier_sans_paire=next((r["uid"] for r in values if not r["paire"]),None),
        premier_a_recontroler=next((r["uid"] for r in values if r["controle_final_restant"]),None),
        premier_sans_note_rendu=next((r["uid"] for r in values if not r["note_rendu"]),None))
    write(DEST/"bilan.json",summary)
    print({k:v if k!="alertes" else len(v) for k,v in summary.items()})


def digest_notes_ok(items):
    return not any(any(term in item["status"].lower() for term in
                       ("ambigu","diverg","insuffisan","faible résolution","éloignée")) for item in items)


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--verify-photos",action="store_true",help="Re-check each image checksum on disk")
    parser.add_argument("--measure",action="store_true",help="Refresh all sheet, hair and close-up checks first")
    parser.add_argument("--measure-close",action="store_true",help="Refresh close-ups only, leave Avant/Apres alone")
    main(parser.parse_args())
