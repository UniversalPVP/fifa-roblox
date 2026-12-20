"""Private viewer with source links or portable viewer with IDs only."""
from pathlib import Path
from collections import Counter
import json
import sys
import csv
from urllib.parse import urlparse

BASE=Path("build/QA269")
def read(file):
    return json.loads(file.read_text(encoding="utf-8-sig"))
def js(obj):
    return json.dumps(obj,ensure_ascii=False,separators=(",",":")).replace("<","\\u003c")

def sources():
    # External leads are research notes only. No fetching or automatic attribution.
    links={}
    previous=BASE.parent/"Atelier250/Manquants.csv"
    if previous.exists():
        with previous.open(encoding="utf-8-sig",newline="") as stream:
            for entry in csv.DictReader(stream,delimiter=";"):
                links[entry["Identifiant"]]=[entry.get(f"Lien_{k}","") for k in range(1,7)]
    extra=BASE/"Pistes.json"
    if extra.exists():
        for uid,url in read(extra).items(): links.setdefault(uid,[]).insert(0,url)
    return {uid:list(dict.fromkeys(url for url in urls if url and url.startswith("https://") and urlparse(url).hostname))
            for uid,urls in links.items()}

def build(portable=False, focus=False):
    catalog=read(BASE/"Inventaire.json")
    leads={} if portable else sources()
    status=read(BASE/"Inventaire-etapes.json") if (BASE/"Inventaire-etapes.json").exists() else {}
    pages={}
    revised=read(BASE/"Corrections.json") if (BASE/"Corrections.json").exists() else {}
    dst=BASE/"Envoi/Planches/index.html" if portable else BASE/"Comparatif.html"
    if focus:
        selected=read(Path(__file__).with_name("selection269.json"))
        roster={u:c for c,ids in selected.items() for u in ids}
        assert len(roster)==88
        revised=read(BASE/"Corrections88.json")
        status=read(BASE/"Etapes88.json")
        assert revised.keys()==roster.keys()==status.keys()
        if not portable:
            dst=BASE/"Selection.html"
    dst.parent.mkdir(exist_ok=True,parents=True)
    for page in sorted((BASE/"Lots").glob("???.json")):
        filename=page.stem
        jpeg=page.with_suffix(".jpg")
        if not jpeg.exists(): continue
        if portable and not focus and not (dst.parent/"Lots"/jpeg.name).exists(): continue
        entries=[]
        for i,row in enumerate(read(page)):
            uid=row[0]
            if focus and uid not in roster: continue
            job=catalog[uid]
            record=dict(id=uid,order=i,page=filename,cut=row[-1],tris=sum(row[1:6]),lod=row[6])
            if uid in revised:
                v=revised[uid]
                record.update(folder=v["folder"],page=v["page"],order=v["slot"],cut=v["style"],tris=v["near"],lod=v["wide"])
                if portable: assert (dst.parent/v["folder"]/(v["page"]+".jpg")).exists()
            if not portable:
                record["slots"]=job["slots"]
                if not job["photos"]:record["leads"]=leads.get(uid,[])
                paths=list(dict.fromkeys([job["best"], *job["photos"]]))
                record.update(name=job["name"],team=" / ".join(t["name"] for t in job["teams"]),roles=" · ".join(t["role"] for t in job["teams"]),photos=[Path(p).as_uri() for p in paths if p],status=status.get(uid,{}).get("visual",job["visual"]))
            if focus:
                code=roster[uid]
                slot=next(t for t in job["teams"] if t["code"]==code and t["slot"])
                record["group"]=slot["name"]
                if not portable:
                    record["before"]=[filename,i]
                    record["ref"]=next(t["reference"] for t in job["referenceTeams"] if t["code"]==code)
                    record["team"]=" / ".join(t["name"] for t in job["teams"] if t["slot"])
                    record["roles"]=" · ".join(t["role"] for t in job["teams"] if t["slot"])
            entries.append(record)
        pages[filename]=entries
    assert pages,"Aucun lot complet"
    if focus:
        by_id={p["id"]:p for items in pages.values() for p in items}
        assert by_id.keys()==roster.keys()
        pages={f"{i:02}":[by_id[u] for u in ids] for i,ids in enumerate(selected.values(),1)}
    ids=[v["id"] for entries in pages.values() for v in entries]
    assert len(set(ids))==len(ids) and set(ids)<=catalog.keys()
    html=(Path(__file__).parent/"batches.html").read_text(encoding="utf-8").replace("__LOTS__",js(pages)).replace("__PRIVATE__",js(not portable))
    if focus:
        html=html.replace("Revue des effectifs","Les visages du football").replace("Nouvelle capture","Sélection en jeu")
        html=html.replace("Nom, équipe ou identifiant","Nom, club ou identifiant").replace("'Identifiant du portrait'","'Équipe ou identifiant'")
        html=html.replace("Chaque ligne réunit les références locales et quatre angles du modèle.","88 joueurs · 16 pays. Utilise le bouton Comparer pour revoir la première version de cette passe.")
        html=html.replace("el('kind').add(new Option('Sans photo locale','missing'));","").replace("el('kind').add(new Option('Photo non mesurable','unusable'));","").replace("el('kind').add(new Option('Effectifs actifs','club'));","").replace("el('kind').add(new Option('Galerie uniquement','extra'));","")
        html=html.replace('<option value="again">Sélection en jeu</option>','')
    if portable: assert "file:///" not in html and "C:\\" not in html
    dst.write_text(html,encoding="utf8")
    print(dst,len(pages),len(ids))
if __name__=="__main__":
    build("--portable" in sys.argv,"--selection" in sys.argv)
