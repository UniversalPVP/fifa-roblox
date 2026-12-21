"""Assemble the Studio captures. No edits to the portraits, only CSS framing."""

import csv
import html
import json
import os
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

from PIL import Image

B = Path(__file__).resolve().parents[3] / "build/QA279"
SEND = B / "Envoi"
PRIVATE = B / "Prive"
PICS = SEND / "Studio"
PICS.mkdir(parents=True, exist_ok=True)
PRIVATE.mkdir(exist_ok=True)


def rows(f):
    with f.open(encoding="utf-8-sig") as stream:
        return list(csv.DictReader(stream, delimiter=";"))


def read(f):
    return json.loads((B / f).read_text(encoding="utf-8-sig"))


def write(f, s):
    f.write_text(s, encoding="utf-8")


uids = read("Temoins.json")
players = {r["uid"]: r for r in rows(B.parent / "QA278/Audit/Effectif.csv")}
refs = {}
for row in rows(B.parent / "QA277/Audit/Sources.csv"):
    refs.setdefault(row["uid"], []).append(Path(row["chemin"]).as_uri())
assert len(uids) == len(set(uids)) == 50
# Exported from the Studio server, including all 26 places in normal
# squads and only the extra members for the exhibition rosters.
slots = read("Annuaire.json")
assert len(slots) == 4177 and {s[0] for s in slots} == set(players)
members = {}
changes = set()
for file in (B.parents[1] / "src/shared").glob("StarFinish*.luau"):
    changes.update(re.findall(r'(?:J\d+|S\d+-\d+|R\d+)', file.read_text(encoding="utf-8")))
assert len(changes) == 442 and changes <= set(refs)
with (PRIVATE / "Joueurs.csv").open("w", encoding="utf-8-sig", newline="") as out:
    table = csv.writer(out, delimiter=";")
    table.writerow(["Référence locale", "Nom dans le jeu", "Équipe", "Effectif", "Place", "Poste",
                    "Titulaire par défaut", "Retouché en 2.79", "Photos", "Identifiant"])
    for uid, team, num, player, edition, role in slots:
        members.setdefault(uid, []).append(f"{team} {edition} · {player} · nº {num}")
        table.writerow([players[uid]["nom_prive"], player, team, edition, num, role,
                        "oui" if num<=11 else "non", "oui" if uid in changes else "non",
                        len(refs.get(uid, [])), uid])
reports = read("Report.json")
retro_source = B.parents[1] / "src/shared/RetroPortraits.luau"
names = dict(re.findall(r'player\("([^"]+)","([^"]+)"', retro_source.read_text(encoding="utf-8")))
assert set(names) == set(uids[28:])
for i, uid in enumerate(uids):
    prefix = "Autres" if 20 <= i < 28 else ""
    n = i if i < 20 else (i-20 if i < 28 else i-28)
    for series in (["Avant", "Apres"] if i < 28 else ["Retro"]):
        f = f"{prefix}{series}{n//2+1}"
        record = reports[f][i % 2]
        assert record[0] == uid and 0 < record[4]+record[5] <= 20000 and record[6] > 0
        if not i % 2:
            file = B / (f+".jpg")
            with Image.open(file) as im:
                assert im.size == (1920,1015)
                im.verify()
            shutil.copyfile(file, PICS / file.name)
for f in ["ConfigFinale","ConfigB","Villet","Terrain","Retour","Match2","ConfigClassique2","ApresClassique"]:
    shutil.copyfile(B / (f+".jpg"), PICS / (f+".jpg"))

css = """
*{box-sizing:border-box}html{background:#071917;color:#f2f6f1;font:16px/1.5 'Segoe UI',sans-serif}
body{max-width:1380px;padding:24px;margin:auto}a{color:#93fac0}header{font-weight:700;letter-spacing:.14em;color:#95ffbc;border-top:3px solid;padding-top:12px;display:flex;justify-content:space-between;font-size:13px}
h1{font-size:clamp(28px,4vw,47px);letter-spacing:-.04em;line-height:1.04;margin:19px 0}
p,small{color:#c3d6cd}p{max-width:82ch}nav{background:#071917fa;padding:14px 0;position:sticky;top:0;z-index:2;display:flex;gap:8px;flex-wrap:wrap}
button,input{cursor:pointer;background:#183830;color:white;font:600 16px 'Segoe UI';border:none;padding:10px 17px;border-radius:4px}button[aria-pressed=true]{background:#98ffbb;color:#0c1e19}
main{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:22px 26px}
article{min-width:0;border-top:1px solid #406456;break-inside:avoid}
h2{font-size:19px;font-weight:600;letter-spacing:-.01em;margin:12px 0 9px}b{color:#97ffbe;margin-right:13px;font-size:14px}
.pair{display:flex;gap:5px}.one{flex:1;min-width:0}figure{margin:0}figcaption{text-transform:uppercase;letter-spacing:.12em;font-size:12px;font-weight:650;margin-bottom:6px;color:#c3d6cd}.new{color:#95ffbd}
.frame{display:block;position:relative;overflow:hidden;background:#192321;aspect-ratio:384/417}
.frame img{width:500%;position:absolute;top:var(--y);left:var(--x,0%)}
.frame.ref img{width:100%;height:100%;top:0;left:0;object-fit:contain}
footer{padding:20px 0;font-size:14px;color:#a6c4b8}video{display:block;width:100%;max-width:900px;margin-top:12px}
body>a,article>a{display:inline-block;margin:3px 16px 3px 0}body,article{overflow-wrap:anywhere}
a:focus-visible,button:focus-visible{outline:2px solid #f5ffe8;outline-offset:3px}
@media(max-width:850px){main{grid-template-columns:1fr}body{padding:13px}nav{gap:4px}button{padding:10px;font-size:14px}header{font-size:10px}}
"""
angles = ["Face", "Trois quarts", "Profil droit", "Profil gauche", "Dos"]



def page(private=False, subset=None, angle=0, title="Les portraits en match rapide", retro=False):
    path = "../Envoi/Studio/" if private else "Studio/"
    kind = "REVUE PRIVÉE" if private else "ROBLOX STUDIO"
    out = [f"""<!doctype html><html lang="fr"><meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>{title} · PLEIN AXE</title><style>{css}</style><body style="--x:{-100*angle}%">
    <header><span>PLEIN AXE　/　02.79</span><span>{kind}</span></header><h1>{title}</h1>"""]
    if subset is None:
        if retro:
            out.append('<p>Deux onze originaux inspirés des années 90 et 2000. Pour les jouer, ouvre Match rapide, puis Configurer et fais défiler « Équipe A ».</p><a href="Comparatifs.html">Retour aux comparatifs</a>')
        else:
            out.append('<p>28 portraits du jeu. Compare la version 2.78 à la version 2.79 dans les mêmes conditions. Choisis un angle ou ouvre la planche complète en cliquant sur un portrait.</p>')
            prefix = "../Envoi/" if private else ""
            for file, text in [("Clubs.mp4","Les clubs en match"),("Retro.html","Les 22 joueurs rétro"),("Suivi.mp4","Onze 90 en match"),("SecondeEquipe.mp4","Onze 00 en match"),("Studio/ConfigFinale.jpg","Choix de l’effectif"),("Studio/Villet.jpg","Mon équipe"),("Studio/Match2.jpg","Coup d’envoi")]:
                out.append(f'<a href="{prefix}{file}">{text}</a>')
            if private:
                out.append('<a href="Joueurs.csv">Rechercher parmi les 3 967 portraits</a><a href="../Reserve/Origines.csv">433 affectations</a>')
        out.append('<nav aria-label="Angle de vue">' + "".join(
            f'<button aria-pressed="{str(i == 0).lower()}" data-i="{i}">{s}</button>'
            for i, s in enumerate(angles))+"</nav>")
    out.append("<main>")
    for i in subset if subset is not None else (range(28,50) if retro else range(28)):
        uid = uids[i]
        title = (("90" if i < 39 else "00") + "　·　" + names[uid]) if retro else (
            players[uid]["nom_prive"] if private else members[uid][0].split(" · ")[0])
        out.append(f'<article><h2><b>{(i-27 if retro else i+1):02d}</b>{html.escape(title)}</h2><div class="pair">')
        if private:
            url = refs[uid][0]
            out.append(f'<figure class="one"><figcaption>Photo</figcaption><a class="frame ref" href="{url}" target="_blank"><img src="{url}" alt="Photo de référence"></a></figure>')
        views = [(0,"Retro"), (1,"Retro"), (2,"Retro")] if retro else [(angle,"Avant"),(angle,"Apres")]
        for j,(view,series) in enumerate(views):
            n = i if i<20 else (i-20 if i<28 else i-28)
            prefix = "Autres" if 20 <= i < 28 else ""
            file = f"{path}{prefix}{series}{n//2+1}.jpg"
            top = -(56 + 508 * (i % 2)) / 417 * 100
            text = angles[(view+angle)%5] if retro else ("Avant", "Après")[j]
            out.append(f'<figure class="one"><figcaption class="{("new" if j else "")}">{text}</figcaption><a class="frame" href="{file}" style="--y:{top}%" target="_blank"><img data-offset="{view}" src="{file}" style="left:{-100*((view+angle)%5)}%" alt="{text} · portrait {i+1}"></a></figure>' if retro else
                       f'<figure class="one"><figcaption class="{("new" if j else "")}">{text}</figcaption><a class="frame" href="{file}" style="--y:{top}%" target="_blank"><img src="{file}" alt="{text} · portrait {i+1}"></a></figure>')
        out.append('</div>')
        if private:
            out.append("<p>" + "<br>".join(map(html.escape, members[uid])) + "</p>")
            out.append(" ".join(f'<a href="{u}" target="_blank">Photo {j+1}</a>' for j,u in enumerate(refs[uid])))
        out.append("</article>")
    out.append("</main>")
    if subset is None:
        out.append("""<script>const buttons=[...document.querySelectorAll('button')];
        buttons.forEach(button=>button.onclick=()=>{
          document.body.style.setProperty('--x',(-100*button.dataset.i)+'%');
          document.querySelectorAll('[data-offset]').forEach(img=>{
            const i=(Number(img.dataset.offset)+Number(button.dataset.i))%5;
            img.style.left=(-100*i)+'%';
            img.closest('figure').querySelector('figcaption').textContent=buttons[i].textContent;
            img.alt=buttons[i].textContent;
          });
          buttons.forEach(b=>b.setAttribute('aria-pressed',String(b===button)))})</script>""")
    out.append(f"<footer>{'Photos privées · conserver sur ce poste' if private else 'Captures Studio · portraits et géométries PLEIN AXE'}　/　{angles[angle] if subset else '5 angles'}</footer></body></html>")
    return "".join(out)


write(SEND / "Comparatifs.html", page())
write(SEND / "Retro.html", page(retro=True,title="Les onze rétro"))
write(PRIVATE / "Comparatifs.html", page(True))
write(SEND / "A-LIRE.html",'<meta charset=utf-8><meta http-equiv="refresh" content="0;url=Comparatifs.html"><a href="Comparatifs.html">Voir les comparatifs</a>')
shots = {
    "Synthese": ([1,9,12,24], 1, "Les portraits de trois quarts"),
    "Face": ([0,2,6,15], 0, "Les visages de face"),
    "Retro90-00": ([28,37,43,47], 0, "Deux générations de football"),
}
for name, (group, angle, title) in shots.items():
    write(SEND / (name + ".html"), page(False, group, angle, title, min(group) >= 28))
js = """
const {chromium}=require('playwright'),{pathToFileURL}=require('url'),path=require('path');
(async()=>{let b=await chromium.launch({channel:'chrome',headless:true});
try{let p=await b.newPage({viewport:{width:1250,height:780}});
for (let name of process.argv.slice(2)){
await p.goto(pathToFileURL(path.resolve(name+'.html')).href);
if(await p.evaluate(()=>Array.from(document.images).some(x=>!x.complete||!x.naturalWidth)))throw Error(name);
if(name==='Retro'||name==='Comparatifs'||name.includes('Prive')){
for(let i=0;i<5;i++){await p.locator('button').nth(i).click(); if((await p.locator('[aria-pressed=true]').count())!==1)throw Error('angle');}
await p.setViewportSize({width:375,height:720});
if(await p.evaluate(()=>document.documentElement.scrollWidth>375))throw Error(name+' viewport '+await p.evaluate(()=>document.documentElement.scrollWidth));
await p.setViewportSize({width:1250,height:780});
}else{await p.screenshot({path:name+'.png',fullPage:true})}
}}finally{await b.close()}})().catch(e=>{console.error(e);process.exit(1)})
"""
env = os.environ.copy()
env["NODE_PATH"] = str(
    Path.home()
    / ".cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules"
)
with tempfile.TemporaryDirectory() as temp:
    check = Path(temp) / "check.js"
    write(check, js)
    subprocess.run(
        ["node", str(check), *shots, "Retro", "Comparatifs", "../Prive/Comparatifs"],
        cwd=SEND,
        env=env,
        check=True,
    )
print("28 paires et trois galeries vérifiées")
