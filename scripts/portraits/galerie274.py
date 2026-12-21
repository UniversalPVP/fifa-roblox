"""Private and anonymous 2.73–2.74 Studio contact-sheet viewers.

Call gallery(True) for build/QA274/Comparatifs.html and gallery(False)
for A-LIRE.html at the archive root. The anonymous build never opens
the photo inventory. Its only portrait identifiers are sheet ordinals.
"""
import csv
import json
from pathlib import Path

ROOT = Path("build/QA274")
GROUPS = ("2348w", "dtlpkm9f", "01567b", "")


def gallery(private: bool) -> str:
    order = json.loads(Path("build/QA272/cohorte.json").read_bytes())["order"]
    selected = json.loads((ROOT / "extrait.json").read_bytes())
    with (ROOT / "Photos/audit.csv").open("r", encoding="utf-8-sig", newline="") as src:
        audit = {row["uid"]: row for row in csv.DictReader(src, delimiter=";")}
    if len(set(order)) != len(order) or len(order) != 3967 or set(order) != set(audit):
        raise ValueError("Ordre des effectifs incohérent")
    if len(selected) != 54 or len(set(selected)) != 54 or not set(selected) <= audit.keys():
        raise ValueError("Sélection de gros plans incohérente")
    # Keep only ordinal priorities. A silhouette score does not describe
    # an entire hairstyle, nor does it quantify the change in version 2.74.
    ranked = sorted((uid for uid in order if audit[uid]["rank"]),
                    key=lambda uid: (-float(audit[uid]["rank"]), uid))
    priority = {uid: idx + 1 for idx, uid in enumerate(ranked)}
    regressions = {}
    report = ROOT / "Volumes/priorites.csv"
    if report.is_file():
        with report.open(encoding="utf-8-sig", newline="") as src:
            losses = [r for r in csv.DictReader(src, delimiter=";") if r["etat"] == "recul_mesure"]
        regressions = {r["uid"]: idx+1 for idx, r in enumerate(sorted(losses, key=lambda x: float(x["delta"])))}
    close = {uid: idx + 1 for idx, uid in enumerate(selected)}
    if private:
        inventory = json.loads(Path("build/QA269/Inventaire.json").read_bytes())
    rows = []
    for idx, uid in enumerate(order):
        info = audit[uid]
        code = info["category"]
        family = next((i for i, types in enumerate(GROUPS) if code and code in types), 3)
        if int(info["sheet"]) != idx // 24 + 1 or int(info["index"]) != idx % 24:
            raise ValueError("Position incohérente dans la galerie")
        row = [close.get(uid, 0), priority.get(uid, 0), family, bool(int(info["validFiles"])),
               regressions.get(uid, 0)]
        if private:
            ref = inventory[uid]
            best = Path(ref["best"]) if ref.get("best") else None
            uri = best.resolve().as_uri() if best and best.is_file() else ""
            row += [uid, ref["name"], uri]
        rows.append(row)
    data = json.dumps(rows, ensure_ascii=False, separators=(",", ":")).replace("<", r"\u003c")
    videos = "" if private else """
<details id="videos"><summary>Rotations dans Studio <span>03</span></summary>
<div class="films">""" + "".join(
        f'<video aria-label="Rotation {i}" controls preload="none" playsinline src="Videos/Rotation{i}.mp4"></video>'
        for i in range(1, 4)
    ) + "</div></details>"
    return (_HTML.replace("__FILMS__", videos)
            .replace("__SEARCH__", "Nom, UID ou numéro" if private else "Numéro du portrait")
            .replace("__PRIVATE__", "true" if private else "false")
            .replace("__ROWS__", data))


_HTML = r"""<!doctype html>
<html lang="fr"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>PLEIN AXE · Les coiffures en détail</title>
<style>
:root{color-scheme:dark;--ink:#071411;--panel:#10231f;--line:#294039;--green:#99ffc2;--white:#f1faf6;--grey:#b0c9bf}
*{box-sizing:border-box}
body{margin:0;color:var(--white);background:var(--ink);font:15px/1.45 "Segoe UI",sans-serif;font-variant-numeric:tabular-nums}
main{width:min(1270px,93%);margin:0 auto 2rem}
header,.bar,.name,footer,.angles,.controls,.modes,.filter{display:flex;align-items:center;gap:8px;flex-wrap:wrap}
header{height:68px;border-bottom:1px solid var(--line);margin-bottom:20px;gap:20px}
.logo{font:italic 950 22px "Arial Black","Segoe UI",sans-serif;letter-spacing:-1.45px;display:inline-flex;align-items:center;white-space:nowrap}
.mark{display:inline-block;width:12px;height:20px;border-inline:5px solid var(--green);transform:skew(-22deg);margin-right:9px}
small,.stamp,label,figcaption,.eyebrow,header>span{font-size:11px;font-weight:700;letter-spacing:1.55px;color:var(--grey);text-transform:uppercase}
header>span:last-child,.filter,.angles,footer p{margin-left:auto}
.bar{margin-bottom:8px}
button,input,select{font:inherit;color:inherit;border:1px solid var(--line);background:transparent;padding:.56em .84em;cursor:pointer;border-radius:6px;min-height:40px}
button,select{font-size:14px;font-weight:600}
input,select{background:var(--panel);max-width:100%}
input{cursor:text;width:205px}
input::placeholder{color:var(--grey)}
button:focus-visible,input:focus-visible,select:focus-visible,a:focus-visible,summary:focus-visible{outline:2px solid white;outline-offset:3px}
button{transition:background .12s,border-color .12s}
button:hover:not(:disabled),button:focus-visible{background:var(--panel);border-color:#6eae9d}
button[aria-pressed=true],button[aria-pressed=true]:hover{background:var(--green);border-color:var(--green);color:#082218}
button:disabled{opacity:.42;cursor:default}
.eyebrow{color:var(--green)}
.hint,.criteria,footer,.note{color:var(--grey);font-size:13px}
.hint{margin:9px 0 16px}
.name{margin-bottom:15px;border-top:1px solid var(--line);padding-top:16px}
h1{font-size:clamp(23px,3vw,34px);line-height:1.2;letter-spacing:-.7px;margin:2px 0;overflow-wrap:anywhere}
.angles{gap:4px}
.angles button{min-height:37px;border-color:transparent;padding:5px 10px}
.angles button[aria-pressed=true]{color:var(--green);background:#193a2d}
.images{display:grid;grid-template-columns:repeat(2,1fr);gap:16px}
.images.catalog{max-width:980px;margin:auto}
.withRef{grid-template-columns:repeat(3,1fr)}
figure{margin:0;min-width:0}
figcaption{display:flex;justify-content:space-between;align-items:center;gap:4px;padding-block:0 8px}
figcaption a{color:var(--grey);font-size:11px;letter-spacing:.3px;text-transform:none;text-decoration:none}
a:hover{text-decoration:underline}
figure:last-child figcaption{color:var(--green)}
.frame{aspect-ratio:1.2;background:var(--panel);position:relative;overflow:hidden;border-radius:5px}
.frame img{width:100%;height:100%;position:absolute;object-fit:contain;display:block}
.raw{aspect-ratio:128/120}
.frame .shot{object-fit:fill;max-width:none;transform-origin:top left}
.frame em{position:absolute;inset:0;display:grid;place-items:center;font-style:normal;color:var(--grey);padding:10px;text-align:center}
.controls{margin:16px 0 12px}
.controls .criteria{margin-left:auto;display:flex;align-items:center;gap:12px;flex-wrap:wrap}
.controls button{font-size:21px;padding:0 14px}
.controls #switch{font-size:13px;font-weight:600;min-height:36px;padding:4px 10px}
#progress{min-width:105px;text-align:center;font-weight:600}
.rail{display:grid;grid-template-columns:repeat(9,minmax(0,1fr));gap:7px}
.rail button{padding:3px;border:2px solid transparent;position:relative;overflow:hidden;min-height:0}
.rail button[aria-pressed=true]{background:none;border-color:var(--green)}
.rail .frame{border-radius:1px}
.rail span{background:#071411df;display:block;position:absolute;bottom:3px;left:3px;font-size:11px;letter-spacing:.7px;padding:2px 5px;color:var(--white)}
.rail [aria-pressed=true] span{background:var(--green);color:var(--ink)}
footer,details{margin-top:22px;border-top:1px solid var(--line);padding-top:14px}
footer p{margin-top:0;margin-bottom:0}
summary{cursor:pointer;font-weight:600}
summary span{color:var(--green);margin-left:8px}
.films{margin:15px auto;display:grid;gap:12px;max-width:960px}
video{width:100%;background:#000}
[hidden]{display:none!important}
#empty{margin:24px 0}
@media(min-width:960px){.images:not(.withRef){max-width:1050px;margin:auto}}
@media(max-width:1050px){.filter{margin-left:0}.angles{margin-left:0}.name{justify-content:space-between}}
@media(max-width:760px){
main{width:94%}header{gap:5px;height:54px;margin-bottom:12px}header>span:nth-child(2){display:none}
header>span:last-child{font-size:10px;letter-spacing:.9px}
.bar,.modes{gap:5px}
.modes{display:grid;width:100%;grid-template-columns:repeat(6,1fr)}
.modes button{grid-column:span 2}
.modes button:nth-of-type(n+4){grid-column:span 3}
.modes button,select,input{font-size:13px;padding:6px 8px}
.modes button{padding:5px 2px}
.filter{width:100%}.filter>*{flex:1;min-width:0}
.angles{gap:0;justify-content:space-between;width:100%}
.angles button{padding:6px 4px;min-height:42px;font-size:13px}
.images{gap:12px}
.rail{grid-template-columns:repeat(5,minmax(0,1fr));gap:3px}
.rail button{padding:1px}
.rail span{font-size:9px;padding:1px 3px}
.withRef{grid-template-columns:1fr 1fr}
.withRef figure:first-child{grid-column:span 2;width:min(56%,230px);margin:auto}
.controls .criteria{width:100%}
.eyebrow,figcaption{font-size:10px;letter-spacing:.6px}
figcaption{display:grid;justify-items:start;gap:0}
footer p{margin-left:0}.note{font-size:12px}}
</style></head>
<body><main>
<header><div class="logo"><i class="mark"></i>PLEIN AXE</div><span>Galerie des coiffures</span><span>Studio　2.73　→　2.74</span></header>
<div class="bar">
<div id="modes" class="modes" role="group" aria-label="Sélection">
<button>Priorités</button><button>Tirage aléatoire</button><button>Cas ciblés</button><button>Tous</button><button>Par écart</button><button>À revoir</button>
</div>
<div class="filter"><select id="group" aria-label="Filtrer par type de cheveux">
<option value="all">Toutes les coiffures</option><option value="0">Boucles et ondulations</option>
<option value="1">Longueurs et mèches</option><option value="2">Coupes courtes</option>
<option value="3">Autres profils</option><option value="missing">Sans photo</option>
</select>
<input type="search" id="search" placeholder="__SEARCH__" aria-label="Rechercher par __SEARCH__"></div>
</div>
<p class="hint" id="hint"></p>
<section id="viewer">
<div class="name">
<div aria-live="polite"><div id="top" class="eyebrow"></div><h1 id="title"></h1></div>
<div class="angles" id="angles" role="group" aria-label="Angle de vue des deux rendus">
<button>Face</button><button>Trois quarts</button><button>Profil droit</button><button>Profil gauche</button><button>Dos</button>
</div></div>
<div id="images" class="images"></div>
<div class="controls">
<button aria-label="Portrait précédent" id="prev">←</button><div id="progress"></div>
<button aria-label="Portrait suivant" id="next">→</button>
<button aria-label="Série précédente" id="blockPrev">«</button><button aria-label="Série suivante" id="blockNext">»</button>
<span class="criteria"><button id="switch">Vue d’effectif</button><span id="size"></span></span></div>
<div class="rail" id="rail" role="group" aria-label="Portraits de cette série"></div>
</section>
<div id="empty" hidden><p>Aucun portrait ne correspond à ces critères.</p><button id="reset">Effacer les filtres</button></div>
__FILMS__
<footer><span>Les photos de face ne permettent pas de vérifier la nuque.</span><p>← → Portrait　·　↑ ↓ Angle　·　Début / Fin</p></footer>
</main>
<script>
"use strict";
const local=__PRIVATE__, data=__ROWS__;
const by=id=>document.getElementById(id);
const txt=(id,text)=>by(id).textContent=text;
const n=(x,len=4)=>String(x).padStart(len,"0");
const number=x=>x.toLocaleString("fr-FR");
const word=x=>String(x).normalize("NFD").replace(/[\u0300-\u036f]/g,"").toLowerCase();
const all=data.map(([close,rank,family,photo,loss,uid,name,uri],i)=>({id:i+1,close,rank,family,photo,loss,uid,name,uri}));
const groups=Array.from(by("group").options,o=>o.textContent);
const modes=Array.from(by("modes").children),angles=Array.from(by("angles").children);
const hints=[
 "Les 27 premiers gros plans réunissent les difficultés signalées et un témoin inchangé.",
 "12 gros plans tirés au sort avant la revue. Le même tirage revient à chaque ouverture.",
 "15 gros plans pour examiner les longueurs, les raies et les mèches autour des tempes.",
 "Les 3 967 portraits sont classés dans l’ordre des planches d’effectifs.",
 "Par ordre de priorité d’après les écarts de silhouette avec les photos en 2.73. Les références trop incertaines sont exclues.",
 "La silhouette détectée de face s’écarte davantage de la photo en 2.74. La lumière et les mèches claires peuvent fausser cette mesure. Vérifie les deux versions côte à côte."
];
const elem=(tag,s)=>{const a=document.createElement(tag);if(s)a.textContent=s;return a};
const label=r=>local?r.name:"Portrait "+n(r.id);
let mode=0,index=0,angle=0,items=[],blockStart=-1,preferLarge=true;
const narrow=matchMedia("(max-width:760px)");
const step=()=>narrow.matches?5:9;
function sheet(r,after,closeUp){
 const cols=closeUp?1:3,rows=closeUp?3:8;
 const slot=(closeUp?r.close:r.id)-1, page=Math.floor(slot/(rows*cols))+1;
 const dir=closeUp?(after?"Apres":"Avant"):(after?"Effectifs":"EffectifsAvant");
 return {url:dir+"/"+n(page,3)+".jpg",cols:cols*5,rows,x:slot%cols*5,y:Math.floor(slot/cols)%rows}
}
function frame(src,desc,cell,side=0){
 const box=elem("div");box.className="frame"+(cell&&cell.cols===15?" raw":"");
 if(!src){box.append(elem("em","Sans photo"));return box}
 const img=new Image();img.alt=desc;img.decoding="async";
 img.onerror=()=>box.replaceChildren(elem("em",cell?"Capture introuvable":"Photo indisponible"));
 if(cell){
  img.className="shot";
  img.style.width=(100*cell.cols)+"%";img.style.height=(100*cell.rows)+"%";
  img.style.left=(-100*(cell.x+side))+"%";img.style.top=(-100*cell.y)+"%";
 }
 img.src=src;box.append(img);return box
}
function panel(desc,url,cell){
 const fig=elem("figure"),cap=elem("figcaption",desc);
 if(url){const a=elem("a",cell?"Planche ↗":"Original ↗");a.href=url;a.target="_blank";a.rel="noopener noreferrer";cap.append(a)}
 fig.append(cap,frame(url,desc,cell,angle));return fig
}
function press(button,on){button.setAttribute("aria-pressed",String(on))}
function draw(){
 const r=items[index];by("empty").hidden=!!r;by("viewer").hidden=!r;
 if(!r)return;
 angles.forEach((b,i)=>press(b,angle===i));
 txt("top",(local?"N° "+n(r.id)+"　/　"+r.uid+"　/　":"")+groups[r.family+1]+(r.photo?"":"　·　Sans photo"));
 txt("title",label(r));
 const large=!!r.close&&preferLarge;
 const grid=by("images");grid.classList.toggle("withRef",local);grid.classList.toggle("catalog",!large);
 const frames=local?[panel("Photo fournie",r.uri,null)]:[];
 if(local&&!large)frames[0].querySelector(".frame").classList.add("raw");
 for(const after of [false,true]){
  const cell=sheet(r,after,large);
  frames.push(panel(after?"Après · 2.74":"Avant · 2.73",cell.url,cell))
 }
 grid.replaceChildren(...frames);
 txt("progress",number(index+1)+" / "+number(items.length));
 by("switch").hidden=!r.close;txt("switch",large?"Voir la vue d’effectif":"Voir le gros plan");
 txt("size",large?"Gros plan　·　Planche "+n(Math.ceil(r.close/3),3)+" / 18":"Effectif　·　Planche "+n(Math.ceil(r.id/24),3)+" / 166");
 by("prev").disabled=by("blockPrev").disabled=index===0;
 by("next").disabled=by("blockNext").disabled=index===items.length-1;
 const start=index-index%step();
 if(start!==blockStart){
  blockStart=start;
  by("rail").replaceChildren(...items.slice(start,start+step()).map((a,i)=>{
   const b=elem("button"),cell=sheet(a,true,false);
   b.setAttribute("aria-label",label(a));b.title=label(a);
   b.append(frame(cell.url,"",cell),elem("span",n(a.id)));
   b.onclick=()=>jump(start+i);return b
  }))
 }
 Array.from(by("rail").children).forEach((b,i)=>press(b,index===start+i))
}
function jump(i){index=Math.max(0,Math.min(i,items.length-1));draw()}
function look(i){angle=(i+5)%5;draw()}
function filter(){
 modes.forEach((b,i)=>press(b,i===mode));
 const query=word(by("search").value.trim()),g=by("group").value;
 items=all.filter(r=>{
  if(mode===0&&!(r.close>=1&&r.close<=27))return false;
  if(mode===1&&!(r.close>=28&&r.close<=39))return false;
  if(mode===2&&r.close<40)return false;
  if(mode===4&&!r.rank)return false;
  if(mode===5&&!r.loss)return false;
  if(g==="missing"?r.photo:g!=="all"&&r.family!==+g)return false;
  if(!query)return true;
  if(/^\d+$/.test(query))return +query===r.id;
  return local&&word(r.uid+" "+r.name).includes(query)
 });
 if(mode<3)items.sort((a,b)=>a.close-b.close);
 if(mode===4)items.sort((a,b)=>a.rank-b.rank);
 if(mode===5)items.sort((a,b)=>a.loss-b.loss);
 txt("hint",hints[mode]);blockStart=-1;jump(0)
}
function change(i){mode=i;by("search").value="";by("group").value="all";filter()}
modes.forEach((b,i)=>b.onclick=()=>change(i));
angles.forEach((b,i)=>b.onclick=()=>look(i));
by("prev").onclick=()=>jump(index-1);by("next").onclick=()=>jump(index+1);
by("blockPrev").onclick=()=>jump(index-step());by("blockNext").onclick=()=>jump(index+step());
by("reset").onclick=()=>change(3);
by("switch").onclick=()=>{preferLarge=!preferLarge;draw()};
by("search").oninput=()=>{mode=3;filter()};
by("group").onchange=()=>{if(mode<3)mode=3;filter()};
narrow.onchange=()=>{blockStart=-1;draw()};
document.addEventListener("keydown",event=>{
 if(event.altKey||event.metaKey||event.ctrlKey||!items.length||/INPUT|SELECT|VIDEO/.test(event.target.tagName))return;
 const f={ArrowRight:()=>jump(index+1),ArrowLeft:()=>jump(index-1),ArrowUp:()=>look(angle-1),ArrowDown:()=>look(angle+1),Home:()=>jump(0),End:()=>jump(items.length-1)}[event.key];
 if(f){event.preventDefault();f()}
});
filter();
</script></body></html>"""
