"""Package only the public Studio captures from the fixed portrait review.

Run from the repo root with Python 3. No network or third party dependency.
    python scripts/portraits/livraison272.py --partial --name EnvoiTest
    python scripts/portraits/livraison272.py

Outputs must be new. A partial build can never occupy the delivery paths.
"""
import argparse
import base64
import hashlib
import json
from pathlib import Path
import re
import struct
import zipfile


ROOT = Path("build/QA272")
ORDER_SHA = "3fa6f3e9051e1463b0daf903ff21d6e72db2245d887eda6e68df2e2bbd3e210b"
PICTURES = {
    "FinalMatch": "Vue du terrain",
    "FinalH01": "En match · H01",
    "FinalH06": "En match · H06",
    "PortraitsFace1": "De face",
    "PortraitsTroisQuarts1": "De trois quarts",
    "PortraitsProfil1": "De profil",
    "PortraitsNuque1": "De dos",
    "Dessus": "Implantation vue du dessus",
    "Rasante": "Lumière latérale",
    "Rotation": "Coiffures sous lumière mobile",
}
FILMS = {"Coiffures": "Coiffures · tour complet", "Priorites": "Les cas prioritaires",
         "Mouvement": "En mouvement", "Match": "En match"}


def check(condition, message):
    if not condition:
        raise ValueError(message)


def digest(raw):
    return hashlib.sha256(raw).digest()


def boxes(data, start, end):
    """Read MP4 boxes in a bounded container, never scan encoded frames for tags."""
    i = start
    while i < end:
        check(end - i >= 8, "Boîte MP4 incomplète")
        n, kind = struct.unpack_from(">I4s", data, i)
        head = 8
        if n == 1:
            n = struct.unpack_from(">Q", data, i + 8)[0]
            head = 16
        elif n == 0:
            n = end - i
        check(head <= n <= end - i, "Taille de boîte MP4 invalide")
        yield i, i + head, i + n, kind
        i += n


def safe_video(raw):
    # Studio includes hardware details under moov/udta. Replace that box
    # with equal-length blank padding so every sample offset remains valid.
    data = bytearray(raw)
    check(data[4:8] == b"ftyp", "MP4 attendu")
    streams = []
    tracks = []
    duration = 0

    def clean(start, end):
        nonlocal duration
        for offset, body, stop, kind in boxes(data, start, end):
            if kind in (b"udta", b"meta", b"uuid", b"free", b"skip"):
                data[offset+4:offset+8] = b"free"
                data[body:stop] = bytes(stop-body)
            elif kind in (b"moov", b"trak", b"mdia", b"minf", b"stbl"):
                clean(body, stop)
            elif kind == b"mdat":
                streams.append((body, stop))
            elif kind == b"hdlr":
                tracks.append(bytes(data[body+8:body+12]))
            elif kind in (b"mvhd", b"tkhd", b"mdhd"):
                width = 8 if data[body] == 1 else 4
                first = body + 4
                check(first + width*2 + 4 + width <= stop, "En-tête MP4 incomplet")
                data[first:first+width*2] = bytes(width*2)
                if kind == b"mvhd":
                    scale, ticks = struct.unpack_from(">IQ" if width == 8 else ">II", data, first+width*2)
                    check(scale and ticks, "Durée MP4 invalide")
                    duration = ticks / scale

    clean(0, len(raw))
    check(duration > 0 and b"vide" in tracks and streams, "Flux vidéo absent")
    check(len(raw) == len(data), "Décalage des données vidéo")
    for start, stop in streams:
        check(stop > start and memoryview(data)[start:stop] == memoryview(raw)[start:stop],
              "Les flux vidéo et audio doivent rester intacts")
    check(not any(k in data for k in (b"DeviceManufacturer", b"DeviceOs", b"DeviceSku",
                                     b"RobloxVersion", b"MBSysRAM", b"DeviceSocModel")),
          "Informations techniques non retirées")
    return data, max(1, round(duration))


def jpeg(source):
    raw = source.read_bytes()
    b64 = source.with_suffix(".b64")
    if b64.exists():
        check(raw == base64.b64decode(b64.read_bytes()), f"Capture incohérente {source}")
    check(raw.startswith(b"\xff\xd8") and raw.endswith(b"\xff\xd9"), f"JPEG incomplet {source}")
    i, size = 2, None
    while i + 4 <= len(raw):
        prefix, tag, length = struct.unpack_from(">BBH", raw, i)
        check(prefix == 255 and length >= 2 and i+2+length <= len(raw), f"JPEG illisible {source}")
        if tag in (192, 193, 194):
            size = struct.unpack_from(">HH", raw, i+5)
        if tag == 218:
            break
        check(tag != 254 and not 225 <= tag <= 239, f"Métadonnées inattendues {source}")
        i += 2+length
    check(size == (960, 1920), f"Dimensions inattendues {source}")
    return raw


def inventory(partial):
    cohort = json.loads((ROOT/"cohorte.json").read_bytes())
    order = cohort["order"]
    check(len(set(order)) == len(order) == 3967 and
          hashlib.sha256("\n".join(order).encode()).hexdigest() == ORDER_SHA and
          order[:24] == cohort["priority"] and order[24:48] == cohort["sample"] and
          cohort["seed"] == 271272, "Ordre de contrôle modifié")
    pairs, pages, files = [], [], {}
    missing = []

    def sheet(group, n, k, sequence=order):
        src = ROOT/group/f"{n:03}.jpg"
        manifest = src.with_suffix(".json")
        if not (src.is_file() and manifest.is_file()):
            missing.append(src)
            return None
        rows = json.loads(manifest.read_bytes())
        check([r[0] for r in rows] == sequence[(n-1)*k:n*k], f"Rangs différents sur {src}")
        return src

    for n in range(1, 17):
        old, new = sheet("Reference", n, 3), sheet("Final", n, 3)
        if old and new:
            pairs.append(n)
            files[f"Comparaison/Avant-{n:02}.jpg"] = old
            files[f"Comparaison/Apres-{n:02}.jpg"] = new
    for n in range(1, 167):
        shot = sheet("Apres", n, 24)
        if shot:
            pages.append(n)
            files[f"Effectifs/{n:03}.jpg"] = shot
    selected = json.loads((ROOT / "selection_teintes.json").read_bytes())
    check(len(selected) == len(set(selected)) == 18 and set(selected) <= set(order),
          "Sélection des coiffures incorrecte")
    for n in range(1, 7):
        for stage in ("Avant", "Apres"):
            shot = sheet("Teintes"+stage, n, 3, selected)
            if shot:
                files[f"Teintes/{stage}-{n:02}.jpg"] = shot
    for key in PICTURES:
        path = ROOT/"Match"/(key+".jpg")
        if path.is_file():
            files[f"Match/{key}.jpg"] = path
        else:
            missing.append(path)
    for key in FILMS:
        path = ROOT/"Videos"/(key+".mp4")
        if path.is_file():
            files[f"Videos/{key}.mp4"] = path
        else:
            missing.append(path)
    if missing:
        check(partial, f"{len(missing)} médias manquants dont {missing[0]}")
        print(f"Aperçu partiel · {len(missing)} médias absents")
    check(pairs and pages, "Il faut une paire de gros plans et une planche d’effectifs")
    return pairs, pages, files


def gallery(pairs, pages, files, durations, partial):
    total = sum(7 if n == 166 else 24 for n in pages)
    photos, movies = [], []
    for n in range(1, 7):
        for stage, label in (("Avant", "Avant"), ("Apres", "Après")):
            path = f"Teintes/{stage}-{n:02}.jpg"
            if path in files:
                photos.append(f'<figure><a href="{path}" target="_blank" rel="noopener">'
                              f'<img src="{path}" width="1920" height="960" loading="lazy" alt="{label}">'
                              f'</a><figcaption>Coiffures {n:02} · {label}</figcaption></figure>')
    for key, label in PICTURES.items():
        path = f"Match/{key}.jpg"
        if path in files:
            photos.append(f'<figure><a href="{path}" target="_blank" rel="noopener">'
                          f'<img src="{path}" width="1920" height="960" loading="lazy" alt="{label}">'
                          f'</a><figcaption>{label}</figcaption></figure>')
    for key, label in FILMS.items():
        path = f"Videos/{key}.mp4"
        if path in files:
            movies.append(f'<figure><video src="{path}" controls playsinline preload="metadata" '
                          f'aria-label="{label}"></video><figcaption>{label} · {durations[path]} s '
                          f'<a href="{path}">Ouvrir ↗</a></figcaption></figure>')
    nav = ('<a href="#videos">Vidéos</a>' if movies else '') + ('<a href="#match">Match</a>' if photos else '')
    media = ('<section id="videos"><h2>En mouvement</h2><div class="grid">' +
             ''.join(movies) + '</div></section>' if movies else '')
    if photos:
        media += ('<section id="match"><h2>Coiffures et vues au stade</h2><div class="shots">' +
                  ''.join(photos) + '</div></section>')
    html = HTML.replace("@NAV@", nav).replace("@MEDIA@", media)
    html = html.replace("@PAIRS@", json.dumps(pairs)).replace("@PAGES@", json.dumps(pages))
    html = html.replace("@TOTAL@", f"{total:,}".replace(",", " ")).replace("@COUNT@", str(3*len(pairs)))
    html = html.replace("@MODE@", "APERÇU PARTIEL" if partial else "REVUE DES PORTRAITS")
    check(not re.search(r'(?:J\d{4,}|S\d{3}-\d{2}|https?://|@[A-Z]+@)', html),
          "Identifiant privé, lien distant ou paramètre manquant")
    for link in re.findall(r'(?:src|href)="([^"]+)"', html):
        check(link in files or link.startswith("#"), f"Lien local manquant {link}")
    return html.encode("utf-8")


def deliver(partial, name):
    check(re.fullmatch(r"Envoi[a-zA-Z0-9_-]*", name) and not (partial and name == "Envoi"),
          "Utiliser un nouveau nom commençant par Envoi pour les essais")
    folder = ROOT/name
    archive = folder.with_suffix(".zip")
    check(not folder.exists() and not archive.exists(), "Le dossier ou le ZIP existe déjà")
    pairs, pages, files = inventory(partial)
    hashes, durations = {}, {}

    def emit(target, raw):
        check(not any(key in raw for key in (b"file://", b":\\Users\\", b":/Users/", b"/home/")),
              f"Chemin local dans {target}")
        destination = folder/target
        destination.parent.mkdir(exist_ok=True, parents=True)
        with destination.open("xb") as stream:
            stream.write(raw)
        hashes[target] = digest(raw)

    for target, source in files.items():
        if source.suffix == ".mp4":
            raw, durations[target] = safe_video(source.read_bytes())
        else:
            raw = jpeg(source)
        emit(target, raw)
    emit("A-LIRE.html", gallery(pairs, pages, files, durations, partial))
    check(len(set(hashes.values())) == len(hashes), "Deux médias identiques, vérifier la capture")
    with zipfile.ZipFile(archive, "x") as z:
        for target in sorted(hashes):
            raw = (folder/target).read_bytes()
            check(hashes[target] == digest(raw), f"Fichier modifié pendant la copie {target}")
            # Avoid leaking source filesystem dates or absolute paths.
            z.writestr(zipfile.ZipInfo(target), raw)
    with zipfile.ZipFile(archive) as z:
        check(z.namelist() == sorted(hashes), "Contenu du ZIP inattendu")
        for file in z.namelist():
            check(digest(z.read(file)) == hashes[file], f"Copie ZIP invalide {file}")
    print(f"{archive.name} · {len(hashes)} fichiers vérifiés · {len(pairs)*3} comparaisons · "
          f"{len(pages)} planches · {len(durations)} vidéos")


HTML = r'''<!doctype html>
<html lang="fr"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="color-scheme" content="dark">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; img-src 'self' file:; media-src 'self' file:; script-src 'unsafe-inline'; style-src 'unsafe-inline'; base-uri 'none'">
<title>PLEIN AXE · Les portraits</title>
<style>
*{box-sizing:border-box}
:root{--ink:#f4faf5;--quiet:#b0c1ba;--green:#a6f580;--line:#30443e;--black:#0c1412}
body{margin:0;background:radial-gradient(ellipse at 68% 0,#173329,transparent 47rem),var(--black);
 color:var(--ink);font:16px/1.48 "Segoe UI",system-ui,sans-serif;font-variant-numeric:tabular-nums}
a{color:inherit;text-decoration:none}
a:hover,figcaption a{color:var(--green)}
header,main,footer{width:min(94%,1176px);margin:auto}
header,nav,.tools,.group,.top,figcaption{display:flex;align-items:center;gap:8px;flex-wrap:wrap}
header,.top,figcaption{justify-content:space-between}
header{padding:21px 0;border-bottom:1px solid var(--line)}
header strong{font:italic 950 23px/1 Arial,sans-serif;letter-spacing:-1px}
header strong:before{content:"";display:inline-block;width:6px;height:17px;background:var(--green);
 transform:skew(-21deg);margin:0 16px 0 3px;box-shadow:8px 0 var(--green)}
nav{gap:22px;font-weight:600;font-size:14px;color:var(--quiet)}
.top{padding:32px 0 18px}
.mark,figcaption,footer,.index{font-size:12px;letter-spacing:.1em;text-transform:uppercase;font-weight:700}
.mark,.index{color:var(--green)}
h1,h2{letter-spacing:-.043em;font-weight:760;line-height:1.04;margin:6px 0}
h1{font-size:clamp(34px,4.2vw,58px)}h2{font-size:clamp(27px,3vw,40px);margin-bottom:16px}
.top p{max-width:31ch;font-size:15px;margin:6px 0}
section{padding:32px 0 38px;border-bottom:1px solid var(--line);scroll-margin-top:12px}
section:first-child{padding-top:0}
p,footer,small{color:var(--quiet)}p{margin:6px 0 14px}
.tools{gap:12px 20px;justify-content:space-between;margin:10px 0}
button,select,input{font:inherit;font-weight:600;font-size:15px;color:var(--ink);background:#15251f;
 min-height:42px;border-radius:6px;border:1px solid #455950;padding:7px 12px;max-width:100%}
button,select{cursor:pointer}button:hover,select:hover{border-color:var(--green)}
button[aria-pressed=true]{color:#102015;background:var(--green);border-color:var(--green)}
button:disabled{opacity:.42;cursor:default}
button[aria-label]{min-width:44px;font-size:22px;line-height:1}
:focus-visible{outline:3px solid #fff;outline-offset:3px}
.index{min-width:94px;text-align:center}
.details{font-size:14px;min-height:1.5em}
.compare{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:18px}
.compare.wide{grid-template-columns:1fr;gap:12px}
.crop{overflow:hidden;position:relative;display:block;aspect-ratio:6;background:#18231f}
.crop img{display:block;width:100%;position:absolute}
.compare:not(.wide){max-width:830px;margin:auto}
.compare:not(.wide) .crop{aspect-ratio:1.2}
.compare:not(.wide) img{width:500%;max-width:none}
figure{margin:0;min-width:0}figcaption{padding:6px 0;color:var(--quiet)}
figcaption a{letter-spacing:.025em;text-transform:none;font-weight:600}
.compare figure:last-child figcaption{color:var(--green)}
.sheet{position:relative;overflow:hidden}.sheet img,.shots img,video{display:block;width:100%;height:auto}
#strip{display:block;position:relative;overflow:hidden;aspect-ratio:16/3;margin:10px auto;
 width:min(100%,760px)}#strip[hidden]{display:none}#strip img{position:absolute;width:300%;height:auto}
#focus{position:absolute;box-shadow:inset 0 0 0 2px var(--green);pointer-events:none}
#rank{width:92px}.grid,.shots{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:16px}
.shots{grid-template-columns:repeat(2,minmax(0,1fr))}.shots figure:first-child{grid-column:1/-1}
video{background:#040905;max-height:70vh}footer{padding:32px 0 52px}
@media(max-width:720px){
 header,main,footer{width:92%}header{gap:16px;padding:17px 0}nav{width:100%;gap:8px 14px;font-size:13px}
 .top{padding:21px 0 8px}.top p{max-width:100%;font-size:14px}
 .grid,.shots{grid-template-columns:1fr}.group{gap:5px}
 .compare{gap:7px}.tools{gap:10px}.compare figcaption{font-size:11px}
 .group button,select,input{font-size:14px;padding:7px 9px;min-height:44px}
 #picker{flex:1}.details{font-size:13px}
 #portraits .group:first-child{width:100%}#s0,#s1{flex:1}
 #angle{min-width:0;flex:1}#current{min-width:76px;font-size:11px}
 #effectifs .group{width:100%}#rank{flex:1}#picker{min-width:0}
}
</style></head>
<body>
<header><strong>PLEIN AXE</strong><nav><a href="#portraits">Comparaisons</a><a href="#effectifs">Effectifs</a>@NAV@</nav></header>
<main><section id="portraits">
<div class="top"><div><div class="mark">Roblox Studio &nbsp; / &nbsp; @MODE@</div>
<h1>Les visages du jeu</h1></div>
<p>@COUNT@ portraits avant et après retouche.<br>Chaque capture s’ouvre en grand.</p></div>
<noscript>Active JavaScript pour parcourir les planches ou ouvre les fichiers dans les dossiers Comparaison et Effectifs.</noscript>
<div class="tools"><div class="group"><button id="s0">Cas prioritaires</button>
<button id="s1">Tirage aléatoire</button></div>
<select id="angle" aria-label="Angle de vue"><option value="-1">Les cinq angles</option>
<option value="0">Face</option><option value="1">Trois quarts</option><option value="2">Profil →</option>
<option value="3">Profil ←</option><option value="4">Dos</option></select>
<div class="group"><button id="prev" aria-label="Portrait précédent">‹</button>
<span class="index" id="current" aria-live="polite"></span><button id="next" aria-label="Portrait suivant">›</button></div></div>
<p class="details" id="scope"></p>
<div id="compare" class="compare">
<figure><figcaption>Avant<a id="fullOld" target="_blank" rel="noopener">Planche ↗</a></figcaption>
<a class="crop" id="old" target="_blank" rel="noopener"><img id="oldImg" alt="Avant les retouches"></a></figure>
<figure><figcaption>Après<a id="fullNew" target="_blank" rel="noopener">Planche ↗</a></figcaption>
<a class="crop" id="new" target="_blank" rel="noopener"><img id="newImg" alt="Après les retouches"></a></figure>
</div></section>
<section id="effectifs"><div class="mark">@TOTAL@ portraits disponibles</div><h2>Les effectifs</h2>
<p>Choisissez un rang pour repérer les cinq vues du joueur sur sa planche. Le rang indique l’ordre de contrôle.</p>
<div class="tools"><form class="group" id="locate">
<label for="rank">Rang</label><input id="rank" type="number" inputmode="numeric" min="1" max="3967" required value="1">
<button>Repérer</button></form>
<div class="group"><button id="back" aria-label="Planche précédente">‹</button>
<select id="picker" aria-label="Choisir la planche"></select><button id="forward" aria-label="Planche suivante">›</button></div></div>
<figure><figcaption><span id="detail" aria-live="polite"></span><a id="openSheet" target="_blank" rel="noopener">Pleine résolution ↗</a></figcaption>
<a id="strip" hidden target="_blank" rel="noopener"><img id="selected" alt="Cinq vues du rang sélectionné"></a>
<div class="sheet"><a id="paper" target="_blank" rel="noopener"><img id="board" width="1920" height="960" alt="Planche des effectifs"></a><div id="focus"></div></div></figure>
</section>@MEDIA@
</main><footer>PLEIN AXE &nbsp; / &nbsp; Captures de contrôle &nbsp; · &nbsp; <a href="#portraits">Haut de page ↑</a></footer>
<script>
"use strict";
const pairs=@PAIRS@, pages=@PAGES@, el=id=>document.getElementById(id);
const ranks=pairs.flatMap(n=>[3*n-2,3*n-1,3*n]);
const pad=(n,k=2)=>String(n).padStart(k,'0');
const mobile=matchMedia('(max-width:720px)').matches;
if(mobile) el('angle').value='0';
let index=0;
function show(n){
 index=(n+ranks.length)%ranks.length;
 const r=ranks[index], sample=r>24, tab=sample?1:0;
 const sheet=pad(Math.ceil(r/3)), row=(r-1)%3, angle=Number(el('angle').value);
 el('compare').classList.toggle('wide',angle<0);
 for(let i=0;i<2;i++){
   const tabButton=el('s'+i);
   tabButton.setAttribute('aria-pressed',String(i===tab));
   tabButton.disabled=!ranks.some(k=>Number(k>24)===i);
   const side=i?'new':'old', src='Comparaison/'+(i?'Apres':'Avant')+'-'+sheet+'.jpg';
   el(side).href=el(i?'fullNew':'fullOld').href=src;
   const im=el(side+'Img');
   if(im.getAttribute('src')!==src) im.src=src;
   im.style.top=(-row*100)+'%';
   im.style.left=(-Math.max(angle,0)*100)+'%';
   im.alt=(i?'Après':'Avant')+' · rang '+r+' · '+el('angle').selectedOptions[0].textContent;
 }
 el('current').textContent='Rang '+pad(r);
 el('scope').textContent=sample?
 'Tirage fixé avant les corrections. 8 titulaires, 5 remplaçants, 4 réservistes, 4 jeunes et 3 hors effectif.':
 'Les cas signalés, un portrait témoin et les écarts de teint les plus marqués lors du contrôle initial.';
}
el('s0').onclick=()=>show(ranks.findIndex(r=>r<=24));
el('s1').onclick=()=>show(ranks.findIndex(r=>r>24));
el('angle').onchange=()=>show(index);
el('prev').onclick=()=>show(index-1);
el('next').onclick=()=>show(index+1);
show(0);
const picker=el('picker');
for(const p of pages){
 picker.add(new Option('Planche '+pad(p,3)+' · '+(24*p-23)+'–'+Math.min(24*p,3967),p));
}
function openPage(p,rank=0){
 if(!pages.includes(p)){
   el('detail').textContent='Planche absente de cet aperçu';
   el('focus').hidden=el('strip').hidden=true;
   return;
 }
 picker.value=String(p);
 const offset=rank?rank-(24*p-23):0;
 const line=Math.floor(offset/3),col=offset%3;
 el('rank').value=rank||24*p-23;
 const url='Effectifs/'+pad(p,3)+'.jpg';
 el('openSheet').href=el('paper').href=url;
 el('board').src=url;
 el('detail').textContent=rank?'Rang '+rank+' · ligne '+(line+1)+' · colonne '+(col+1):'Planche '+p+' / 166';
 el('focus').hidden=el('strip').hidden=!rank;
 if(rank){
   el('strip').href=el('selected').src=url;
   el('selected').alt='Rang '+rank+' · cinq angles';
   Object.assign(el('selected').style,{left:(-100*col)+'%',top:(-100*line)+'%'});
 }
 Object.assign(el('focus').style,{left:(100*col/3)+'%',top:(12.5*line)+'%',width:'33.3333%',height:'12.5%'});
 el('back').disabled=picker.selectedIndex===0;
 el('forward').disabled=picker.selectedIndex===pages.length-1;
}
el('locate').onsubmit=e=>{e.preventDefault();const n=Number(el('rank').value);openPage(Math.ceil(n/24),n)};
el('back').onclick=()=>openPage(pages[picker.selectedIndex-1]);
el('forward').onclick=()=>openPage(pages[picker.selectedIndex+1]);
picker.onchange=()=>openPage(Number(picker.value));
openPage(pages[0]);
document.addEventListener('keydown',e=>{
 if(!['ArrowLeft','ArrowRight'].includes(e.key)||e.target.closest('input,select,video')||e.ctrlKey||e.altKey||e.metaKey)return;
 const right=e.key==='ArrowRight',active=e.target.closest('section')||
  [...document.querySelectorAll('section')].find(s=>s.getBoundingClientRect().bottom>innerHeight*.35);
 if(active?.id==='effectifs')el(right?'forward':'back').click();
 if(active?.id==='portraits')show(index+(right?1:-1));
});
</script></body></html>'''


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--partial", action="store_true", help="Uniquement pour les essais hors diffusion")
    parser.add_argument("--name", help="Nouveau sous-dossier, par exemple EnvoiTest2")
    args = parser.parse_args()
    deliver(args.partial, args.name or ("EnvoiTest" if args.partial else "Envoi"))
