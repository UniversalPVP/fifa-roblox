"""Build the 2.71 portrait gallery after squads271.py and the two Studio sweeps.

Run from the repository root. Studio sheets and their JSON reports belong in
build/QA271/{Base,Valides}. The portable index needs Planches/{Base,Valides}
next to it. No source photos, names or catalogue keys leave the local index.
"""

import json
from pathlib import Path
from urllib.parse import quote

from squads271 import CLUBS, ROOT, read


def panels(folder, ids):
    """Pair sheets via the Studio report, never via a name or the sort order."""
    seen = {}
    for report in sorted(folder.glob("[0-9][0-9][0-9].json")):
        page = read(report)
        if not 1 <= len(page) <= 15:
            raise ValueError(f"{report} has {len(page)} portraits")
        image = report.with_suffix(".jpg")
        with image.open("rb") as stream:
            start = stream.read(2)
            stream.seek(-2, 2)
            if start != b"\xff\xd8" or stream.read(2) != b"\xff\xd9":
                raise ValueError(f"Truncated sheet {image}")
        for i, row in enumerate(page):
            uid = row[0]
            if uid in seen:
                raise ValueError(f"Duplicate {uid} in {folder}")
            seen[uid] = [report.stem, i]
    if seen.keys() != set(ids):
        raise ValueError(f"{folder} has {len(seen)} subjects. Check the Studio reports.")
    return seen


def subjects(series, inventory, before, after, private):
    ids = series["all"]
    missing, original = set(series["missing"]), set(series["original"])
    previous = set(series["previous"])
    by_id = {uid: i for i, uid in enumerate(ids)}
    if (len(by_id), len(missing), len(original), len(previous)) != (1116, 38, 9, 88):
        raise ValueError("Unexpected portrait census")
    if missing & original or not (missing | original | previous) <= by_id.keys():
        raise ValueError("Inconsistent source statuses")
    rows = []
    for uid in ids:
        kind = "missing" if uid in missing else "fiction" if uid in original else "photo"
        row = dict(kind=kind, first=uid in previous, before=before[uid], after=after[uid])
        if private:
            person = inventory[uid]
            row.update(name=person["name"], uid=uid, full=person["fullName"])
            if bool(person["best"]) != (kind == "photo"):
                raise ValueError(f"Incorrect photo status for {uid}")
            if kind == "photo":
                ref = Path(person["best"]).resolve()
                if not ref.is_file():
                    raise FileNotFoundError(ref)
                row["photo"] = ref.as_uri()
        rows.append(row)
    teams = {}
    for nation, pair in CLUBS.items():
        for code in (nation, *pair):
            members = series["picks"][code]
            if len(members) != 26 or len(set(members)) != 26:
                raise ValueError(f"Roster mismatch for {code}")
            team = dict(title=series["teams"][code], country=nation, ids=[by_id[k] for k in members])
            if private and code != nation:
                # The club in the reference folder can differ from its in-game name.
                refs = {t["reference"] for uid in members for t in inventory[uid]["referenceTeams"]
                        if t["code"] == code}
                if len(refs) == 1:
                    team["reference"] = refs.pop()
            teams[code] = team
    if {i for team in teams.values() for i in team["ids"]} != set(range(len(ids))):
        raise ValueError("At least one portrait has no team")
    return dict(local=private, rows=rows, teams=teams)


TEMPLATE = r"""<!doctype html>
<html lang="fr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>PLEIN AXE · Les visages des équipes</title>
<style>
:root{color-scheme:dark;--green:#99ffb6;--label:#b0c9c4;--line:#35524c;--shade:#112d28}
*{box-sizing:border-box}
[hidden]{display:none!important}
body{margin:0;min-height:100vh;color:#f5fbf7;background:radial-gradient(ellipse at 86% 0%,#163e36,transparent 58%),#081915;
 font:15px/1.45 system-ui,sans-serif}
main{width:min(1360px,93%);margin:auto;padding:20px 0 34px}
header,.tools,.heading,nav,footer,.steps,.controls,.angles{display:flex;align-items:center;gap:12px;flex-wrap:wrap}
header,.heading,footer{justify-content:space-between}
header{border-bottom:1px solid var(--line);padding-bottom:16px}
.logo{font-style:italic;letter-spacing:-.05em;font-weight:950;font-size:26px;line-height:1}
.logo span,em{color:var(--green)}
header small,.label,figcaption,.eyebrow{font-size:12px;letter-spacing:.09em;font-weight:700;text-transform:uppercase}
header small,footer,p,.label,figcaption{color:var(--label)}
.tools{gap:16px;margin:18px 0 25px;align-items:flex-end}
.tools label{display:grid;min-width:0;gap:6px;flex:1}
.tools label:first-child{flex:1.35}
input,button,select{min-width:0;max-width:100%;border:1px solid var(--line);border-radius:7px;
 color:inherit;background:var(--shade);padding:10px 13px;font:inherit;line-height:1.35;height:44px}
select,input{width:100%}
input::placeholder{color:#aac1ba;opacity:1}
button,select{cursor:pointer}
button{font-weight:620;white-space:nowrap;transition:background .15s,border-color .15s}
button:enabled:hover,select:hover{border-color:var(--green)}
button:enabled:active{transform:translateY(1px)}
button:disabled{opacity:.42;cursor:default}
:focus-visible{outline:2px solid #d5ffdf;outline-offset:3px}
.primary,button[aria-pressed=true]{background:var(--green);border-color:var(--green);color:#08241b}
.primary:enabled:hover{background:#cbffda}
.heading{align-items:flex-end;margin-bottom:16px}
.heading>div:first-child{min-width:0;overflow-wrap:anywhere}
.eyebrow{color:var(--green);display:block}
h1{font-size:clamp(28px,3.7vw,50px);line-height:1.1;letter-spacing:-.044em;margin:4px 0 6px}
p{margin:0;font-size:14px}
.controls,.steps{gap:8px}
.counter{font-variant-numeric:tabular-nums;min-width:7.5em;text-align:center}
.controls button{font-size:21px;padding:4px 13px}
.rail{display:flex;flex-wrap:wrap;gap:12px;align-items:center;justify-content:space-between;border-top:1px solid var(--line);padding-top:14px}
.angles{gap:5px}
.angles button{height:39px;padding:6px 12px;transition:border-color .15s}
.angles button:not([aria-pressed=true]){background:transparent}
section{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:15px;margin:17px auto 16px}
section.compare{grid-template-columns:repeat(2,minmax(0,1fr));max-width:min(100%,82vh);min-width:min(100%,600px)}
section.withphoto{grid-template-columns:repeat(3,minmax(0,1fr));max-width:min(100%,123vh);min-width:min(100%,890px)}
figure{margin:0}
figcaption{display:flex;justify-content:space-between;align-items:center;gap:5px;margin-bottom:6px}
figcaption em{font-size:13px;font-style:normal;letter-spacing:.03em}
.view{display:grid;overflow:hidden;place-items:center;aspect-ratio:5/6;border-radius:6px;
 background:#16342f;color:#c5ded5;text-align:center;position:relative}
.view img{position:absolute;width:1200%;height:500%;max-width:none;display:block}
.view img.photo{background:#e2e8e7;width:100%;height:100%;object-fit:contain}
.problem{padding:1em}
footer{font-size:13px;border-top:1px solid var(--line);padding-top:14px}
#clips{margin-top:20px;gap:14px}
#clips a{color:var(--green);font-weight:620;text-underline-offset:4px}
.none{padding:45px 0}
.none button{margin-top:16px}
@media(min-width:851px) and (max-height:850px){
 main{padding-block:12px}
 header{padding-bottom:10px}
 .tools{margin:11px 0 15px}
 .heading{margin-bottom:10px}
 .rail{padding-top:10px}
 section{margin:11px auto}
 h1{font-size:37px}
 footer{padding-top:8px}
}
@media(max-width:850px){
 .tools{gap:10px}.tools label,.tools label:first-child{flex:1 1 43%}
 section{grid-template-columns:repeat(2,minmax(0,1fr));max-width:560px}
 .heading{gap:14px}.controls{gap:5px}.counter{min-width:6.7em}
}
@media(max-width:640px){
 main{padding:14px 0}header{gap:5px;padding-bottom:11px}.logo{font-size:22px}
 .label,figcaption,header small{font-size:10px;letter-spacing:.06em}
 .tools{margin:12px 0 19px}.tools label{gap:3px}
 input,select{padding:9px 5px;font-size:14px}
 .controls,.angles,.steps{width:100%;justify-content:space-between}
 .controls button{padding:4px 18px}.angles button{padding:5px 8px;flex:auto;font-size:13px}
 .primary{flex:1}button{font-size:14px;padding:8px 11px}
 section,section.withphoto{grid-template-columns:repeat(2,minmax(0,1fr));gap:10px}
 .withphoto figure:first-child{grid-column:span 2;width:50%;justify-self:center}
 footer span:last-child{display:none}
}
@media(prefers-reduced-motion:reduce){button{transition:none}}
</style>
</head>
<body>
<main>
<header>
 <div class="logo">PLEIN <span>AXE</span></div>
 <small>Studio · 2.71 &nbsp; / &nbsp; 32 clubs · 16 sélections</small>
</header>
<div class="tools">
 <label><span class="label">Équipe</span><select id="team"><option value="">Toutes les équipes</option></select></label>
 <label><span class="label">Portraits</span><select id="filter">
  <option value="all">Tous les joueurs · 1 116</option>
  <option value="new">Retouches 2.71 · 1 028</option>
  <option value="previous">Sélection initiale · 88</option>
  <option value="photo">Avec référence · 1 069</option>
  <option value="missing">Sans photo · 38</option>
  <option value="fiction">Créations du jeu · 9</option>
 </select></label>
 <label><span class="label">Recherche</span><input id="search" type="search" autocomplete="off"></label>
 <button id="reset">Effacer</button>
</div>
<div class="heading" aria-live="polite">
 <div>
  <span id="category" class="eyebrow"></span>
  <h1 id="title"></h1>
  <p id="subtitle"></p>
 </div>
 <div class="controls" role="group" aria-label="Parcourir les joueurs">
  <button id="prev" aria-label="Joueur précédent">←</button>
  <span id="counter" class="counter"></span>
  <button id="next" aria-label="Joueur suivant">→</button>
 </div>
</div>
<div id="empty" class="none" hidden><p>Essaie un autre nom, une autre équipe ou une autre catégorie.</p>
 <button id="clear" class="primary">Voir tous les joueurs</button>
</div>
<div id="display">
 <nav class="rail" aria-label="Lecture des portraits">
  <div class="steps">
   <button id="mode" class="primary"></button>
   <button id="mix">Mélanger</button>
  </div>
  <div id="angles" class="angles" role="group" aria-label="Angle de vue"></div>
  <p id="tip"></p>
 </nav>
 <section id="pics" aria-label="Vues du joueur"></section>
</div>
<footer><span id="notice"></span><span>← → Défiler &nbsp; · &nbsp; C Comparer &nbsp; · &nbsp; 1–4 Angle</span></footer>
<nav id="clips" aria-label="Vidéos de la version" hidden><span class="label">En mouvement</span></nav>
</main>
<script>
"use strict";
const {rows,teams,local,videos,stills}=__DATA__;
const el=id=>document.getElementById(id);
const team=el("team"),filter=el("filter"),search=el("search"),pics=el("pics");
const angles=[["Face",0],["Trois quarts",2],["Profil",1],["Dos",3]];
const members=rows.map(()=>[]);
const label=i=>"Portrait "+String(i+1).padStart(4,"0");
const format=n=>n.toLocaleString("fr-FR");
const titles={"01-Gardien":"Gardien en match","02-Milieu":"Milieu en match","03-Rotation":"Rotation des visages",
 "04-Coupes":"Cheveux en mouvement","QuatreProfils":"Barbes et tresses","YeuxEnDetail":"Regards",
 "Coupes":"Coupes et bandeaux","GardienGrosPlan":"Gardien","EnMouvement":"Milieu de terrain"};
function addMedia(url){
 const a=document.createElement("a");
 const key=decodeURIComponent(url.split("/").pop()).replace(/\.[^.]+$/,"");
 a.textContent=(titles[key]||key)+" ↗";a.href=url;a.target="_blank";a.rel="noopener";
 el("clips").hidden=false;el("clips").append(a);
}
videos.forEach(addMedia);
if(stills.length){
 const tag=document.createElement("span");tag.className="label";tag.textContent="Gros plans";
 tag.style.flexBasis="100%";el("clips").append(tag);stills.forEach(addMedia);
}
const pagePath=(folder,slot)=>(local?"":"Planches/")+folder+"/"+slot[0]+".jpg";
const normal=s=>s.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g,"").trim();
const all=rows.map((r,i)=>i);
const index=rows.map((r,i)=>normal([label(i),r.name,r.full,r.uid].join(" ")));
const groups={};
for (const [code,t] of Object.entries(teams)){
 const country=teams[t.country].title;
 if(!groups[t.country]){
  const opt=document.createElement("optgroup");opt.label=country;
  groups[t.country]=opt;team.append(opt);
 }
 groups[t.country].append(new Option(code===t.country?"Sélection · "+country:
    t.title+(t.reference?" / "+t.reference:""),code));
 t.ids.forEach(i=>members[i].push(t.title));
}
search.placeholder=local?"Nom ou identifiant":"N° de portrait";
const predicates={all:()=>true,new:r=>!r.first,previous:r=>r.first,photo:r=>r.kind==="photo",
                  missing:r=>r.kind==="missing",fiction:r=>r.kind==="fiction"};
let list=all.slice(),pos=0,blind=true,angle=0;
function frame(caption,note,src,slot,view){
 const fig=document.createElement("figure"),cap=document.createElement("figcaption"),
       info=document.createElement("em"),box=document.createElement("div"),img=document.createElement("img");
 cap.textContent=caption;info.textContent=note;cap.append(info);
 box.className="view";img.alt=[caption,note].join(" ");
 if(slot){
  img.style.left=-(slot[1]%3*4+view)*100+"%";
  img.style.top=-Math.floor(slot[1]/3)*100+"%";
 }else img.className="photo";
 img.onerror=()=>{
  box.classList.add("problem");
  box.textContent=slot?"Planche introuvable. Extrais le dossier complet.":"Photo locale indisponible.";
 };
 img.src=src;box.append(img);fig.append(cap,box);pics.append(fig);
}
function show(){
 pics.replaceChildren();
 el("display").hidden=!list.length;el("empty").hidden=!!list.length;
 el("prev").disabled=el("next").disabled=el("mix").disabled=list.length<2;
 el("counter").textContent=format(list.length?pos+1:0)+" / "+format(list.length);
 el("notice").textContent=local?"Revue locale · Photos conservées sur cet ordinateur.":
  "Galerie à partager · Les photos et les noms sont exclus.";
 if(!list.length){
  el("title").textContent="Aucun résultat";
  el("category").textContent="Recherche";el("subtitle").textContent="";return;
 }
 const i=list[pos],r=rows[i],hasPhoto=local&&r.photo;
 const status=r.kind==="missing"?"Sans photo · Apparence provisoire":
  r.kind==="fiction"?"Création du jeu":(r.first?"Sélection initiale":"Retouche 2.71")+" · Avec référence";
 el("category").textContent=blind?"Quatre angles · 2.71":status;
 el("title").textContent=blind?"Qui reconnais-tu ?":(local?r.name:label(i));
 el("subtitle").textContent=blind?"Observe la coupe, le regard et le contour de la mâchoire.":
  members[i].join(" · ")+(local?"  /  "+r.uid:"");
 el("mode").textContent=blind?(local?"Révéler et comparer":"Comparer les versions"):"Masquer les indices";
 el("angles").hidden=blind;
 el("tip").hidden=!blind;
 el("tip").textContent=local?"Compare les deux versions à la photo lorsqu’elle est disponible.":"Les quatre vues proviennent du jeu.";
 [...el("angles").children].forEach((b,k)=>b.setAttribute("aria-pressed",k===angle));
 pics.className=blind?"":(hasPhoto?"withphoto":"compare");
 if(blind){
  for(const [name,v] of angles)frame(name,"",pagePath("Valides",r.after),r.after,v);
 }else{
  const [name,v]=angles[angle];
  if(hasPhoto)frame("Référence","Photo locale",r.photo);
  frame("Avant · "+name,"2.70",pagePath("Base",r.before),r.before,v);
  frame("Après · "+name,"2.71",pagePath("Valides",r.after),r.after,v);
 }
}
function applyFilters(){
 const term=normal(search.value),group=teams[team.value],predicate=predicates[filter.value];
 list=(group?group.ids:all).filter(i=>predicate(rows[i])&&index[i].includes(term));
 if(term)blind=false;
 pos=0;show();
}
function clearAll(){
 team.value="";filter.value="all";search.value="";angle=0;blind=true;applyFilters();
}
function move(by){
 if(list.length>1){pos=(pos+by+list.length)%list.length;show()}
}
function choose(k){angle=k;show()}
angles.forEach(([name],k)=>{
 const b=document.createElement("button");b.textContent=name;b.onclick=()=>choose(k);el("angles").append(b);
});
el("prev").onclick=()=>move(-1);
el("next").onclick=()=>move(1);
el("mode").onclick=()=>{
 // Remove a name typed into the search box when going back to blind mode.
 if(!blind&&search.value){
  const current=list[pos];search.value="";blind=true;applyFilters();
  pos=Math.max(0,list.indexOf(current));
 }else blind=!blind;
 show();
};
el("mix").onclick=()=>{
 for(let i=list.length-1;i>0;i--){
  const j=Math.floor(Math.random()*(i+1));[list[i],list[j]]=[list[j],list[i]];
 }
 pos=0;blind=!search.value;show();
};
el("clear").onclick=el("reset").onclick=clearAll;
filter.onchange=team.onchange=applyFilters;
search.oninput=applyFilters;
document.onkeydown=e=>{
 if(e.altKey||e.ctrlKey||e.metaKey||e.target.matches("input,select")||!list.length)return;
 if(e.key==="ArrowLeft")move(-1);
 else if(e.key==="ArrowRight")move(1);
 else if(e.key.toLowerCase()==="c"||(e.key===" "&&!e.target.matches("button"))){
  e.preventDefault();if(!e.repeat)el("mode").click();
 }else if(!blind&&["1","2","3","4"].includes(e.key))choose(Number(e.key)-1);
};
clearAll();
</script>
</body>
</html>"""


def render(data):
    base = "Envoi/Videos/" if data["local"] else "Videos/"
    data = dict(data, videos=[base + quote(f.name) for f in sorted((ROOT / "Envoi/Videos").glob("*.mp4"))])
    stills = "Envoi/Match/" if data["local"] else "Match/"
    data["stills"] = [stills + quote(f.name) for f in sorted((ROOT / "Envoi/Match").glob("*.jpg"))]
    payload = json.dumps(data, ensure_ascii=False, separators=(",", ":")).replace("<", "\\u003c")
    return TEMPLATE.replace("__DATA__", payload)


def build():
    keys = ("all", "missing", "original", "previous", "picks", "teams")
    series = {key: read(ROOT / (key + ".json")) for key in keys}
    inventory = read(ROOT.parent / "QA269/Inventaire.json")
    before = panels(ROOT / "Base", series["all"])
    after = panels(ROOT / "Valides", series["all"])
    for private in (True, False):
        data = subjects(series, inventory, before, after, private)
        html = render(data)
        if not private and ("file:///" in html or any(uid in html for uid in series["all"])):
            raise ValueError("Private data in portable review")
        target = ROOT / ("Selection.html" if private else "Envoi/A-LIRE.html")
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(html, encoding="utf-8")
        print(target, len(data["rows"]), "portraits,", len(data["teams"]), "teams")


if __name__ == "__main__":
    build()
