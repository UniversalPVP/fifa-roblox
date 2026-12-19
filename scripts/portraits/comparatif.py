"""Build the offline Studio portrait viewer. The shareable page never embeds photo records.

Run with --private for the local edition, after preparing the same set of sheets.
The input is a JSON list of objects with id, name, club, code, role, source, face,
profile, near, changed, also and photos. Each crop is [path,x,y,w,h,sheetW,sheetH].
All crop paths are relative to the shareable HTML. Only local photo files are allowed.
"""

import argparse
import json
import math
import os
import re
from pathlib import Path, PurePosixPath
from urllib.parse import quote

WORK = Path(os.environ.get("PA_WORK", "build/QA260"))
SOURCES = {"A", "S", "O", "pilot"}


def crop(fields, uid):
    """Keep clip boundaries in native Studio pixels, independently of display size."""
    file, x, y, w, h, width, height = fields
    path = PurePosixPath(file.replace("\\", "/"))
    if (
        path.is_absolute()
        or ".." in path.parts
        or ":" in file
        or path.suffix.lower() not in {".jpg", ".jpeg", ".png", ".webp"}
    ):
        raise ValueError(f"{uid} · Chemin de planche invalide {file}")
    if not (
        all(math.isfinite(v) for v in (x, y, w, h, width, height))
        and min(x, y) >= 0
        and min(w, h) > 0
        and x + w <= width
        and y + h <= height
    ):
        raise ValueError(f"{uid} · Découpe hors planche {fields}")
    return [quote(path.as_posix()), x, y, w, h, width, height]


def picture(raw):
    if isinstance(raw, str):
        raw = {"path": raw}
    file = raw["path"]
    if file.startswith(("//", "\\\\")) or "://" in file:
        raise ValueError("Seuls les fichiers photo locaux sont acceptés")
    path = Path(file)
    if path.parts and path.parts[0] == "Images":
        default = Path.home() / "Downloads/PLEIN-AXE-Photos-Joueurs-3D/PLEIN-AXE"
        path = Path(os.environ.get("PA_SOURCE", default)) / path
    title = str(raw.get("view") or raw.get("angle") or "").strip()
    return [path.resolve().as_uri(), title[:1].upper() + title[1:]]


def prepare(data, private):
    """Whitelist the fields, so no raw photo metadata reaches the sendable version."""
    out = []
    ids = set()
    for item in data:
        row = {
            k: item.get(k) or ""
            for k in ("id", "name", "club", "code", "role", "also", "source", "groom")
        }
        uid = row["id"]
        if not re.fullmatch(r"[a-zA-Z0-9_-]+", uid) or uid in ids:
            raise ValueError(f"Identifiant manquant ou en double {uid}")
        if row["source"] not in SOURCES:
            raise ValueError(f"{uid} · Origine inconnue {row['source']}")
        ids.add(uid)
        for key in ("face", "profile"):
            row[key] = crop(item[key], uid)
        for key in ("beforeFace", "beforeProfile"):
            if key in item:
                row[key] = crop(item[key], uid)
        row["changed"] = bool(item.get("changed"))
        row["closestBefore"] = item.get("closestBefore") or ""
        row["near"] = list(
            dict.fromkeys(
                n if isinstance(n, str) else n["id"] for n in item.get("near", [])
            )
        )
        if private:
            row["photos"] = [picture(p) for p in item.get("photos", [])]
            row["reference"] = item.get("reference") or ""
            row["metrics"] = item.get("metrics") or []
        out.append(row)
    for row in out:
        if (
            set(row["near"]) - ids
            or row["id"] in row["near"]
            or (row["closestBefore"] and row["closestBefore"] not in ids)
        ):
            raise ValueError(f"{row['id']} · Liste de voisins incohérente")
    if not out:
        raise ValueError("Catalogue vide")
    return out


def previous_tiles(folder, rows):
    """Resolve the actual delivered retakes, even if the new order changed."""
    if not folder or not (folder / "Comparatif.html").is_file():
        return {}
    source = (folder / "Comparatif.html").read_text(encoding="utf-8-sig")
    marker = '<script type="application/json" id="data">'
    if source.count(marker) != 1:
        raise ValueError("Index précédent illisible")
    earlier = json.loads(source.split(marker, 1)[1].split("</script>", 1)[0])["rows"]
    if [p["id"] for p in earlier] != [p["id"] for p in rows]:
        raise ValueError("Ordre des fiches différent dans la version précédente")
    return {
        old["id"]: {
            side: crop(old[side], old["id"]) for side in ("face", "profile")
        }
        for old, new in zip(earlier, rows, strict=True)
        if old["face"] != new.get("beforeFace", new["face"])
        or old["profile"] != new.get("beforeProfile", new["profile"])
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("-i", "--input", type=Path, default=WORK / "compare.json")
    parser.add_argument("-o", "--output", type=Path)
    parser.add_argument(
        "--private", action="store_true", help="Activer les photos locales"
    )
    parser.add_argument(
        "--root",
        type=Path,
        default=Path("build/PLEIN-AXE-Captures"),
        help="Dossier contenant les planches, pour la version privée",
    )
    parser.add_argument(
        "--previous",
        type=Path,
        help="Dossier privé des captures précédentes de même cadrage",
    )
    args = parser.parse_args()
    if args.previous and not args.private:
        parser.error("--previous nécessite --private")
    output = args.output or WORK / (
        "Comparatif-local.html" if args.private else "Envoi/Comparatif.html"
    )
    rows = prepare(json.loads(args.input.read_text(encoding="utf-8-sig")), args.private)
    root = args.root.resolve().as_uri() + "/" if args.private else ""
    payload = json.dumps(
        {
            "root": root,
            "rows": rows,
            "previous": args.previous.resolve().as_uri() + "/" if args.previous else "",
            "previousTiles": previous_tiles(args.previous, rows),
        },
        ensure_ascii=False,
        separators=(",", ":"),
        allow_nan=False,
    ).replace("<", "\\u003c")
    before, after = {
        "QA261": ("2.60", "2.61"),
        "QA262": ("2.61", "2.62"),
        "QA263": ("2.62", "2.63"),
        "QA264": ("2.63", "2.64"),
        "QA265": ("2.64", "2.65"),
        "QA266": ("2.65", "2.66"),
    }.get(WORK.name, ("2.59", "2.60"))
    html = (
        TEMPLATE.replace("__BEFORE__", before)
        .replace("__AFTER__", after)
        .replace("__PAYLOAD__", payload)
    )
    output.parent.mkdir(exist_ok=True, parents=True)
    output.write_text(html, encoding="utf-8")
    print(f"{output} · {len(rows)} joueurs · {len(rows) * 2} vues")


TEMPLATE = r"""<!doctype html>
<html lang="fr"><head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; img-src 'self' file:; base-uri 'none'">
<title>PLEIN AXE · Les visages</title>
<style>
:root{color-scheme:dark;--base:#091412;--sub:#11231f;--lime:#b4fa7d;--ink:#f4f8ef;--soft:#a9bdb3;--line:#ffffff20}
*{box-sizing:border-box}
body{margin:0 auto;max-width:1760px;background:radial-gradient(ellipse at 68% -12%,#1a362b80,transparent 58%),var(--base);
 color:var(--ink);font:16px/1.45 "Segoe UI",sans-serif;font-variant-numeric:tabular-nums}
[hidden]{display:none!important}
button,input,select{font:inherit;color:inherit;padding:0;background:none;border:0;border-radius:4px;min-width:0}
button,select{cursor:pointer}button{transition:background .13s,color .13s}button:disabled{opacity:.42;cursor:default}
button:hover:enabled{color:var(--lime)}button:active:enabled{background-color:#b4fa7d20}
:focus-visible{outline:2px solid var(--lime);outline-offset:3px}
svg{display:block;width:1.2em;height:1.2em;stroke:currentColor;stroke-width:1.75;stroke-linecap:round;stroke-linejoin:round;fill:none;flex:none}
small,.eyebrow{font-weight:680;letter-spacing:.11em;text-transform:uppercase;font-size:.7rem}
small,p,.muted{color:var(--soft)}h1,h2,h3,p,figure{margin:0}strong,h1,h2,h3{line-height:1.08}
.row,header,.bar{display:flex;align-items:center;gap:12px}.bar,header{justify-content:space-between}
header{height:74px;padding:0 3vw;border-bottom:1px solid var(--line);font-size:.87rem}
.brand{font:italic 1000 1.53rem Arial,sans-serif;letter-spacing:-.08em}
.brand:before{content:"";display:inline-block;width:5px;height:.86em;margin-inline:4px 11px;transform:skewX(-23deg);border-inline:8px solid var(--lime);border-right-width:4px}
.brand+span{border-left:1px solid var(--line);padding-left:16px}
#edition{color:var(--lime)}#edition:before{content:"";display:inline-block;background:currentColor;border-radius:50%;width:7px;height:7px;margin-right:.65rem}
main{display:grid;grid-template-columns:clamp(265px,23vw,358px) minmax(0,1fr)}
aside{border-right:1px solid var(--line);display:flex;flex-direction:column;position:sticky;top:0;padding:24px clamp(16px,1.9vw,36px) 15px;height:calc(100dvh - 74px);min-height:475px}
#search{display:flex;align-items:center;gap:9px;padding:0 10px;height:42px;border:1px solid #51685e;background:#11201e;border-radius:5px;color:var(--soft);min-width:0}
#search:focus-within{border-color:var(--lime)}#q{outline:none;width:100%;color:var(--ink)}#q::placeholder{color:var(--soft)}
#filters{margin:10px 0 16px;flex-wrap:wrap;gap:8px;font-size:.84rem}
select{appearance:auto;background:var(--sub);padding:7px 4px;flex:1}
#clear{font-size:.8rem;text-decoration:underline;text-underline-offset:3px;color:var(--soft)}
#count{letter-spacing:.04em}
#names{list-style:none;padding:0;margin:10px -8px;overflow:auto;scrollbar-color:#466455 transparent;scrollbar-width:thin;flex:1}
#names button{display:flex;gap:.65rem;align-items:center;text-align:left;width:100%;padding:11px 8px;line-height:1.3}
#names button:hover{background:#ffffff08}
#names span:first-child{width:3.1ch;flex:none;font-size:.72rem;color:var(--soft);font-weight:700}
#names span:last-child{overflow-wrap:anywhere;font-weight:580;font-size:.92rem}
#names [aria-current=true]{background:#b4fa7d18;color:var(--lime);box-shadow:inset 3px 0 var(--lime)}
#names [aria-current=true] span:first-child{color:inherit}
#names button:focus-visible{outline-offset:-2px}
#pagination{border-top:1px solid var(--line);padding-top:12px;font-size:.8rem;color:var(--soft)}
.icon,.tab{border:1px solid #3b5148;display:inline-flex;align-items:center;justify-content:center;min-height:38px;gap:8px;font-size:.86rem;font-weight:600}
.tab{padding:7px 12px}.icon{width:39px;height:39px;flex:none}
button[aria-pressed=true]{color:var(--lime);background:#b4fa7d0f;border-color:#95d8649c}
#content{padding:clamp(22px,2.4vw,46px) clamp(22px,3vw,60px)}
#heading{min-height:5.7rem;align-items:flex-start}
h1{font-size:clamp(1.95rem,3.8vw,4.2rem);letter-spacing:-.055em;font-weight:740;overflow-wrap:anywhere}
#identity{color:var(--lime);margin-bottom:7px}#club{margin-top:7px;font-size:.94rem}
#controls{flex:none;padding-top:8px;gap:6px}#position{margin-right:8px;font-size:.86rem}
#views{display:grid;gap:clamp(11px,1.2vw,24px);grid-template-columns:repeat(2,minmax(0,1fr));margin-top:24px}
#views.reference{grid-template-columns:repeat(3,minmax(0,1fr))}
#views.comparison{grid-template-columns:repeat(4,minmax(0,1fr))}
.tile{display:grid;grid-template-rows:auto 1fr auto;min-width:0;gap:8px}
.tile figcaption{font-size:.92rem;font-weight:640;line-height:1.27;overflow-wrap:anywhere}
.tile .viewname{font-size:.72rem;text-transform:uppercase;font-weight:650;letter-spacing:.12em;color:var(--soft)}
.art{position:relative;display:grid;align-items:center;justify-items:center;overflow:hidden;background:#142421;width:100%;height:100%;cursor:zoom-in}
.art:hover:enabled{outline:1px solid var(--lime)}
.art svg{position:absolute;right:9px;bottom:9px;width:28px;height:28px;padding:5px;color:white;background:#051110a6;border-radius:3px}
.art:hover svg{color:var(--lime)}
.clip{display:block;position:relative;overflow:hidden;width:100%;align-self:center}
.clip img{position:absolute;max-width:none;display:block}
.raw{object-fit:contain;position:absolute;inset:0;width:100%;height:100%}
.missing{display:block;font-size:.87rem;text-align:center;padding:1.2rem;color:#ffc8b6}
#details{margin-top:16px;flex-wrap:wrap;gap:13px;font-size:.85rem}
#origin{display:flex;align-items:center;gap:7px;flex-wrap:wrap}
#origin span{color:var(--lime)}
#audit{margin-top:18px;border-top:1px solid var(--line);font-size:.92rem;padding:13px 0}
#audit summary{cursor:pointer;color:var(--lime);padding:4px 0}
#audit table{width:100%;border-collapse:collapse;font-variant-numeric:tabular-nums;font-size:clamp(.76rem,1.3vw,.93rem)}
#audit th,#audit td{padding:.37em .29em;border-bottom:1px solid var(--line);text-align:right}
#audit th:first-child{text-align:left;font-weight:500}#audit td:last-child{color:var(--lime)}
#audit p{font-size:.87rem;max-width:83ch;color:var(--soft);margin:10px 0}
#photos{gap:7px}#photos button{min-height:30px;width:33px;height:30px}
#compare{border-top:1px solid var(--line);margin-top:24px;padding-top:22px}
h2{font-size:1.16rem;font-weight:630;letter-spacing:-.02em}
#near{display:flex;gap:8px;flex-wrap:wrap;margin:15px 0}
#help{font-size:.84rem;max-width:69ch}
#empty{padding:10vh 0}#empty p{margin:1rem 0}
dialog{background:var(--base);color:var(--ink);padding:16px 22px 22px;width:min(1280px,96vw);max-width:96vw;
 border:1px solid var(--line);border-radius:8px;max-height:96dvh}
dialog::backdrop{background:#000c}
#zoomStage{display:grid;grid-auto-flow:column;grid-auto-columns:minmax(0,1fr);gap:12px;margin-top:12px}
#zoomStage .art{height:min(73dvh,64vw);cursor:zoom-in}
#zoomStage .art .clip{max-width:calc(min(73dvh,64vw) * var(--ratio))}
#zoomStage .art img{pointer-events:none}
#zoomStage .art.large{cursor:zoom-out;touch-action:none}
#zoomStage .art.large .clip,#zoomStage .art.large .raw{transform:scale(2);transform-origin:var(--mx,50%) var(--my,50%)}
#zoomStage .art.large .clip{clip-path:inset(0)}
#zoomStage figcaption{font-size:1.05rem}
#zoomTools{gap:6px}
#listToggle{display:none}
@media(min-width:1001px){
 #views:not(.comparison) .clip{max-width:calc(max(280px,49dvh) * var(--ratio))}
}
@media(max-width:1100px){
 #views.comparison{grid-template-columns:repeat(2,minmax(0,1fr))}
 #views.comparison .clip{max-width:calc(32dvh * var(--ratio))}
 #heading{flex-wrap:wrap;gap:4px}
}
@media(max-width:860px){
 header{height:58px}.brand{font-size:1.22rem}
 main{display:block}aside{height:auto;min-height:0;position:static;border-right:none;border-bottom:1px solid var(--line);padding:12px 4vw}
 #listToggle{display:inline-flex}#filters{margin:8px 0 0}#catalogue{display:none}
 aside.expanded #catalogue{display:flex;flex-direction:column;max-height:44dvh;margin-top:14px;min-height:0}
 #content{padding:20px 4vw}#heading{min-height:0}
 #views{margin-top:18px}#controls{padding-top:5px}
 #edition{font-size:.72rem}.brand+span{display:none}#zoomTools{flex-wrap:wrap}
}
@media(min-width:861px){#catalogue{display:flex;flex:1;min-height:0;flex-direction:column}}
@media(min-width:861px) and (max-height:850px){
 header{height:56px}aside{height:calc(100dvh - 56px);padding-top:18px}
 #content{padding-block:18px}#heading{min-height:0}h1{font-size:clamp(2rem,3vw,2.7rem)}
 #club,#controls{margin-top:3px}#identity{margin-bottom:4px}#views{margin-top:14px}
 #views:not(.comparison) .clip{max-width:calc(max(235px,44dvh) * var(--ratio))}
 #views.comparison .clip{max-width:calc(max(205px,38dvh) * var(--ratio))}
 #details{margin-top:10px}#compare{margin-top:12px;padding-top:12px}#near{margin:8px 0}
}
@media(max-width:560px){
 #views.reference{grid-template-columns:repeat(2,minmax(0,1fr))}
 #views.reference .tile:first-child{grid-column:span 2}
 #views.reference .tile:first-child .art{height:30dvh}
 .tab{font-size:.8rem;padding:6px 9px}#edition{letter-spacing:.02em;text-align:right;font-size:.64rem}.brand{white-space:nowrap;font-size:1.04rem}
 #comparisonTitle,.bar.wrap{flex-wrap:wrap}
 #club,#help{font-size:.82rem}dialog{padding:10px}
 #zoomStage{gap:6px}#zoomStage figcaption{font-size:.83rem}
}
@media(prefers-reduced-motion:reduce){*{transition:none!important}}
</style></head>
<body>
<svg style="position:absolute;width:0;height:0" aria-hidden="true">
 <symbol id="left" viewBox="0 0 24 24"><path d="M15 5l-7 7 7 7"/></symbol>
 <symbol id="right" viewBox="0 0 24 24"><path d="M9 5l7 7-7 7"/></symbol>
 <symbol id="magnify" viewBox="0 0 24 24"><circle cx="10" cy="10" r="6.8"/><path d="M15 15l6 6M7 10h6m-3-3v6"/></symbol>
 <symbol id="close" viewBox="0 0 24 24"><path d="M6 6l12 12M6 18L18 6"/></symbol>
</svg>
<header>
 <div class="row"><strong class="brand">PLEIN AXE</strong><span>Visages des équipes</span></div>
 <span class="eyebrow" id="edition"></span>
</header>
<main>
 <aside>
  <div class="row">
   <label id="search" style="flex:1">
    <svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="10" cy="10" r="6.8"/><path d="M15 15l6 6"/></svg>
    <input id="q" type="search" aria-label="Rechercher par nom, club, coupe ou identifiant" placeholder="Nom, club, coupe, ID…" autocomplete="off">
   </label>
   <button id="listToggle" class="tab" aria-expanded="false" aria-controls="catalogue">Liste</button>
  </div>
  <div id="filters" class="row">
   <select id="source" aria-label="Type de référence">
    <option value="">Tous les visages</option>
    <option value="A">Reliefs sur photo</option>
    <option value="S">Études partielles</option>
    <option value="O">Créations originales</option>
    <option value="pilot">Sculptures dédiées</option>
    <option value="close">Visages proches en __BEFORE__</option>
   </select>
   <button id="edits" class="tab" aria-pressed="false">Retouchés</button>
  </div>
  <div id="catalogue">
   <div class="bar"><small id="count" aria-live="polite"></small><button id="clear">Tout afficher</button></div>
   <ul id="names" aria-label="Liste des joueurs"></ul>
   <div id="pagination" class="bar">
    <button class="icon" id="prevPage" aria-label="Page précédente"><svg><use href="#left"/></svg></button>
    <span id="page"></span>
    <button class="icon" id="nextPage" aria-label="Page suivante"><svg><use href="#right"/></svg></button>
   </div>
  </div>
 </aside>
 <section id="content">
  <div id="empty" hidden><h2>Aucun joueur trouvé</h2><p>Essaie un autre nom ou élargis ta recherche.</p>
   <button id="restart" class="tab">Voir tout l’effectif</button>
  </div>
  <article>
   <div class="bar" id="heading">
    <div>
     <div id="identity" class="eyebrow"></div>
     <h1 id="name" aria-live="polite"></h1>
     <p id="club"></p>
    </div>
    <div class="row" id="controls">
     <button id="swap" class="tab" hidden aria-pressed="false">Voir la version __BEFORE__</button>
     <span id="position" class="muted"></span>
     <button id="prev" class="icon" aria-label="Joueur précédent" title="Joueur précédent (←)"><svg><use href="#left"/></svg></button>
     <button id="next" class="icon" aria-label="Joueur suivant" title="Joueur suivant (→)"><svg><use href="#right"/></svg></button>
    </div>
   </div>
   <div id="views"></div>
   <div class="bar" id="details">
    <p id="origin"></p>
    <div id="photos" class="row" hidden>
     <button class="icon" id="prevPhoto" aria-label="Photo précédente"><svg><use href="#left"/></svg></button>
     <span id="photoNo"></span>
     <button class="icon" id="nextPhoto" aria-label="Photo suivante"><svg><use href="#right"/></svg></button>
    </div>
    <button id="solo" class="tab" hidden>Revenir à la fiche</button>
   </div>
   <section id="compare">
    <div class="bar" id="comparisonTitle">
     <h2>Visages proches</h2>
     <button id="pin" class="tab" aria-pressed="false">Garder pour comparer</button>
    </div>
    <div id="near"></div>
    <p id="help"></p>
   </section>
   <details id="audit" hidden>
    <summary>Comparer les proportions avec la référence</summary>
    <p>Les mesures donnent des proportions pour une largeur de visage de 100. Quand plusieurs photos sont lisibles, la colonne « Photo » les combine. Les profondeurs sont estimées. Une vue de face ne suffit pas à valider le profil.</p>
    <table><thead><tr><th>Repère</th><th>Photo</th><th>__BEFORE__</th><th>__AFTER__</th></tr></thead><tbody id="ratios"></tbody></table>
    <p>Les largeurs sont mesurées à différentes hauteurs entre les yeux et le bas du menton. La dernière mesure peut inclure une partie du cou sur le modèle. La pose, l’expression et la stylisation du jeu expliquent une partie des écarts.</p>
   </details>
  </article>
 </section>
</main>
<dialog id="zoom" aria-labelledby="zoomTitle">
 <div class="bar wrap">
  <h2 id="zoomTitle">Agrandissement</h2>
  <div class="row" id="zoomTools">
   <button id="front" class="tab">Face</button>
   <button id="side" class="tab">Profil</button>
   <button id="dismiss" class="icon" aria-label="Fermer"><svg><use href="#close"/></svg></button>
  </div>
 </div>
 <div id="zoomStage"></div>
 <p style="font-size:.83rem;margin-top:8px">Clique sur une vue pour la grossir ou revenir au cadrage initial.</p>
</dialog>
<script type="application/json" id="data">__PAYLOAD__</script>
<script>
"use strict";
const $=id=>document.getElementById(id);
const {root,rows,previous,previousTiles}=JSON.parse($("data").textContent);
let earlier=false;
$("swap").hidden=!previous;
$("swap").onclick=()=>{
 earlier=!earlier;
 $("swap").textContent=earlier?"Revenir à la version __AFTER__":"Voir la version __BEFORE__";
 $("swap").setAttribute("aria-pressed",String(earlier));
 views();
};
if(!rows.some(p=>p.closestBefore))document.querySelector('option[value="close"]').remove();
$("data").remove();
const byId=new Map(rows.map(p=>[p.id,p]));
const types={A:"Relief sur photo",S:"Étude partielle",O:"Création originale",pilot:"Sculpture dédiée"};
const number=n=>n.toLocaleString("fr-FR");
const fold=s=>s.toLowerCase().normalize("NFD").replace(/\p{M}/gu,"").replace(/œ/g,"oe").replace(/[^a-z0-9\p{Letter}]+/gu," ").trim();
for(const p of rows){
 p.label=p.reference||p.name||p.id;
 p.query=fold([p.label,p.name,p.id,p.code,p.club,p.role,p.also,p.groom].join(" "));
}
$("edition").textContent=(root?"Photos locales":"Vues 3D")+"  ·  "+number(rows.length)+" joueurs";
const pageSize=48;
let choices=rows, selected=byId.get(location.hash.slice(1))||rows[0],pageNo=0;
let editsOnly=false,pinned=null,other=null,photoNo=0;
const compact=matchMedia("(max-width:860px)");

function el(parent,tag,text,cls){
 const node=document.createElement(tag);
 if(cls)node.className=cls;
 if(text)node.textContent=text;
 parent.append(node);return node;
}
function pressed(id,yes){$(id).setAttribute("aria-pressed",yes)}
function expanded(yes){
 document.querySelector("aside").classList.toggle("expanded",yes);
 $("listToggle").setAttribute("aria-expanded",yes);
}
function list(){
 const list=$("names"), start=pageNo*pageSize,pages=Math.ceil(choices.length/pageSize);
 $("count").textContent=number(choices.length)+(choices.length===1?" joueur":" joueurs");
 $("pagination").hidden=pages<=1;
 $("page").textContent="Page "+(pageNo+1)+" / "+pages;
 $("prevPage").disabled=pageNo===0;
 $("nextPage").disabled=pageNo+1>=pages;
 list.replaceChildren();
 for(const p of choices.slice(start,start+pageSize)){
  const b=el(el(list,"li"),"button");
  el(b,"span",p.code||"—");el(b,"span",p.label);
  b.title=[p.club,p.role,p.id].filter(Boolean).join(" · ");
  b.dataset.id=p.id;
  b.setAttribute("aria-current",p===selected);
  b.onclick=()=>{expanded(false);select(p)};
 }
 list.scrollTop=0;
}
function reveal(){
 const listBox=$("names"), active=listBox.querySelector('[aria-current=true]');
 if(!active)return;
 const a=active.getBoundingClientRect(),b=listBox.getBoundingClientRect();
 if(a.bottom>b.bottom)listBox.scrollTop+=a.bottom-b.bottom;
 if(a.top<b.top)listBox.scrollTop-=b.top-a.top;
}
function select(p,refresh=false){
 selected=p;
 $("empty").hidden=!!p;
 document.querySelector("article").hidden=!p;
 photoNo=0;other=pinned===p?null:pinned;
 const i=choices.indexOf(p);
 if(refresh||pageNo!==Math.floor(i/pageSize)||!p){
  pageNo=Math.max(0,Math.floor(i/pageSize));list();
 }else for(const b of $("names").querySelectorAll("button"))b.setAttribute("aria-current",b.dataset.id===p.id);
 if(!p)return;
 reveal();
 $("name").textContent=p.label;
 $("identity").textContent=[p.id,p.role,p.groom||(p.changed?"Retouché":"")].filter(Boolean).join("   /   ");
 $("club").textContent=[p.reference&&p.name,p.club,p.also].filter(Boolean).join("   ·   ");
 $("position").textContent=number(i+1)+" / "+number(choices.length);
 $("prev").disabled=$("next").disabled=choices.length<2;
 if(location.hash!=="#"+p.id)history.replaceState(null,"","#"+p.id);
 render();
}
function filter(){
 const q=fold($("q").value).split(" "),source=$("source").value;
 choices=rows.filter(p=>(!source||p.source===source||(source==="close"&&p.closestBefore))&&(!editsOnly||p.changed)&&q.every(t=>p.query.includes(t)));
 select(choices.includes(selected)?selected:choices[0],true);
}
function clear(){
 $("q").value=$("source").value="";
 editsOnly=false;pressed("edits",false);filter();
}
$("q").oninput=filter;
compact.onchange=()=>expanded(false);
$("q").onfocus=()=>{if(compact.matches)expanded(true)};
$("q").onkeydown=e=>{if(e.key==="Enter"&&choices.length){select(choices[0]);expanded(false);$("q").blur()}};
$("source").onchange=filter;
$("edits").onclick=()=>{editsOnly=!editsOnly;pressed("edits",editsOnly);filter()};
$("clear").onclick=$("restart").onclick=clear;
$("prevPage").onclick=()=>{pageNo--;list()};
$("nextPage").onclick=()=>{pageNo++;list()};
$("listToggle").onclick=()=>{expanded($("listToggle").getAttribute("aria-expanded")!=="true");reveal()};
function step(n){
 if(choices.length)select(choices[(choices.indexOf(selected)+n+choices.length)%choices.length]);
}
$("prev").onclick=()=>step(-1);$("next").onclick=()=>step(1);
window.onkeydown=e=>{
 if(e.ctrlKey||e.altKey||e.metaKey||e.shiftKey||e.target.matches("input,select"))return;
 const delta=e.key==="ArrowLeft"?-1:e.key==="ArrowRight"?1:0;
 if(delta){e.preventDefault();if($("zoom").open)detail(delta>0?"profile":"face");else step(delta)}
};
window.onhashchange=()=>{
 const p=byId.get(location.hash.slice(1));if(!p)return;
 if(!choices.includes(p))clear();select(p);
};

function tile(parent,p,kind){
 const ref=kind==="photo", enlarged=parent===$("zoomStage");
 const fig=el(parent,"figure","","tile");
 const caption=ref?"Référence":(kind==="face"?"Face":"Profil")+(previous?(earlier?" · __BEFORE__":" · __AFTER__"):"");
 el(fig,"div",caption,"viewname");
 const frame=el(fig,"button","","art");
 const oldKey=kind==="face"?"beforeFace":"beforeProfile";
 const prior=earlier&&(previousTiles[p.id]?.[kind]||p[oldKey]);
 const [file,x,y,w,h,W,H]=ref?p.photos[photoNo]:(prior||p[kind]);
 const title=ref?(x||"Photo locale"):p.label;
 const alt=p.label+" · "+caption;
 frame.setAttribute("aria-label",(enlarged?"Zoom · ":"Agrandir · ")+alt);
 let clip=frame;
 if(!ref){
  clip=el(frame,"span","","clip");
  clip.style.aspectRatio=w+" / "+h;
  clip.style.setProperty("--ratio",w/h);
 }
 const im=el(clip,"img","",ref?"raw":"");
 im.alt=alt;im.draggable=false;
 if(!ref){
  im.style.width=100*W/w+"%";im.style.height=100*H/h+"%";
  im.style.left=-100*x/w+"%";im.style.top=-100*y/h+"%";
 }
 function missing(){
  frame.disabled=true;frame.replaceChildren();
  el(frame,"span",ref?"Photo locale introuvable":"Planche introuvable ou dimensions incorrectes","missing");
 }
 im.onerror=missing;
 im.onload=()=>{if(!ref&&(im.naturalWidth!==W||im.naturalHeight!==H))missing()};
 im.src=ref?file:(earlier?previous:root)+file;
 if(!enlarged){
  frame.insertAdjacentHTML("beforeend",'<svg aria-hidden="true"><use href="#magnify"/></svg>');
  frame.onclick=()=>{detail(ref?"face":kind);$("zoom").showModal()};
 }else{
  frame.onclick=()=>frame.classList.toggle("large");
  frame.onpointermove=e=>{
   const rect=frame.getBoundingClientRect();
   frame.style.setProperty("--mx",(e.clientX-rect.left)*100/rect.width+"%");
   frame.style.setProperty("--my",(e.clientY-rect.top)*100/rect.height+"%");
  };
 }
 el(fig,"figcaption",title);
}
function hasPhoto(){return !other&&selected.photos?.length>0}
function detail(view){
 $("zoomStage").replaceChildren();
 $("zoomTitle").textContent=view==="face"?"Vue de face":"Vue de profil";
 pressed("front",view==="face");pressed("side",view==="profile");
 if(hasPhoto())tile($("zoomStage"),selected,"photo");
 tile($("zoomStage"),selected,view);
 if(other)tile($("zoomStage"),other,view);
}
$("front").onclick=()=>detail("face");$("side").onclick=()=>detail("profile");
$("dismiss").onclick=()=>$("zoom").close();

function views(){
 const panel=$("views");
 panel.replaceChildren();
 panel.className=other?"comparison":hasPhoto()?"reference":"";
 if(hasPhoto())tile(panel,selected,"photo");
 for(const p of [selected,other].filter(Boolean)){
  tile(panel,p,"face");tile(panel,p,"profile");
 }
 $("photos").hidden=!hasPhoto()||selected.photos.length<2;
 if(hasPhoto())$("photoNo").textContent=(photoNo+1)+" / "+selected.photos.length;
 $("origin").textContent=types[selected.source];
 if(other)$("origin").textContent+="   ·   "+other.label+" — "+types[other.source];
 else if(selected.source==="O"||root&&!hasPhoto())el($("origin"),"span","Sans photo exploitable");
 $("solo").hidden=!other;
 $("audit").hidden=!!other||!selected.metrics?.length;
 const ratios=$("ratios");
 ratios.replaceChildren();
 if(!$("audit").hidden){
  const labels=["Yeux au menton","Écart des yeux","Largeur d’un œil","Largeur du nez","Largeur de la bouche","Yeux au nez","Yeux à la bouche","Largeur à 45 %","Largeur à 65 %","Largeur à 80 %","Largeur à 90 %","Relief du nez","Relief du menton"];
  selected.metrics.forEach((v,i)=>{
   const tr=el(ratios,"tr","");
   el(tr,"th",labels[i]).scope="row";
   for(const n of v)el(tr,"td",n.toFixed(1).replace(".",","));
  });
 }
}
function changePhoto(n){photoNo=(photoNo+n+selected.photos.length)%selected.photos.length;views()}
$("prevPhoto").onclick=()=>changePhoto(-1);$("nextPhoto").onclick=()=>changePhoto(1);
function render(){
 views();
 const near=$("near");
 near.replaceChildren();
 $("pin").textContent=pinned?"Libérer "+pinned.label:"Garder pour comparer";
 pressed("pin",!!pinned);
 $("help").textContent=pinned?"Choisis un autre joueur dans la liste pour comparer ses deux vues à celles de "+pinned.label+".":
  "Sélectionne un visage proche pour comparer les deux modèles. Les rapprochements portent sur la géométrie des visages. Clique sur une vue pour l’agrandir.";
 for(const uid of new Set([selected.closestBefore,...selected.near].filter(Boolean))){
  const p=byId.get(uid);
  const b=el(near,"button",(uid===selected.closestBefore?"Proche en __BEFORE__ · ":"")+p.label,"tab");
  b.title=p.id+" · "+p.club;
  b.setAttribute("aria-pressed",other===p);
  b.onclick=()=>{pinned=null;other=other===p?null:p;render()};
 }
 if(!selected.near.length)el(near,"span","Aucun voisin indiqué pour cette fiche.","muted");
}
$("pin").onclick=()=>{pinned=pinned?null:selected;other=null;render()};
$("solo").onclick=()=>{pinned=other=null;render()};
select(selected,true);
</script>
</body></html>
"""


if __name__ == "__main__":
    main()
