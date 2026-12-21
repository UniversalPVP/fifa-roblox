"""Assemble the Studio captures. No edits to the portraits, only CSS framing."""

import csv
import html
import json
import os
import shutil
import subprocess
import tempfile
from pathlib import Path

from PIL import Image

B = Path(__file__).resolve().parents[3] / "build/QA278"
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
players = {r["uid"]: r for r in rows(B / "Audit/Effectif.csv")}
refs = {}
for row in rows(B.parent / "QA277/Audit/Sources.csv"):
    refs.setdefault(row["uid"], []).append(Path(row["chemin"]).as_uri())
assert len(uids) == len(set(uids)) == 32 and len(refs) == 3734
measurements = []
for n in range(1, 17):
    for series in ["Avant", "Apres"]:
        f = series + str(n)
        with Image.open(B / (f + ".jpg")) as im:
            assert im.size == (1920, 1015), f
            im.verify()
        report = read(f + ".json")
        assert [x[0] for x in report] == uids[2 * n - 2 : 2 * n]
        for j, r in enumerate(report):
            assert 0 < r[4] + r[5] <= 20000 and r[6] > 0
            measurements.append([2 * n - 1 + j, series, r[4], r[5], r[6]])
        shutil.copyfile(B / (f + ".jpg"), PICS / (f + ".jpg"))
with (SEND / "Triangles.csv").open("w", encoding="utf-8-sig", newline="") as f:
    w = csv.writer(f, delimiter=";")
    w.writerow(
        [
            "Témoin",
            "Version",
            "Cheveux proches",
            "Fibres proches",
            "Visage et coupe distants",
        ]
    )
    w.writerows(measurements)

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
a:focus-visible,button:focus-visible{outline:2px solid #f5ffe8;outline-offset:3px}
@media(max-width:850px){main{grid-template-columns:1fr}body{padding:13px}nav{gap:4px}button{padding:10px;font-size:14px}header{font-size:10px}}
"""
angles = ["Face", "Trois quarts", "Profil droit", "Profil gauche", "Dos"]


def page(private=False, subset=None, angle=0, title="Les coiffures de l’effectif"):
    path = "../Envoi/Studio/" if private else "Studio/"
    body = [
        f'<!doctype html><html lang="fr"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>PLEIN AXE · {title}</title><style>{css}</style><body><header><span>PLEIN AXE　/　02.78</span><span>ROBLOX STUDIO　·　{("REVUE PRIVÉE" if private else "GALERIE")}</span></header><h1>{title}</h1>'
    ]
    if subset is None:
        body.append(
            "<p>24 joueurs choisis avant les corrections, puis les huit pilotes déjà approuvés. Chaque paire conserve le cadrage et la lumière. Sélectionne un angle ou ouvre une image pour examiner la planche entière.</p>"
        )
        if private:
            body.append(
                '<a href="Equipes.html">Les deux équipes et leurs photos</a>　 <a href="../Audit/Effectif.csv">Tableau des 3 967 fiches</a>'
            )
        else:
            body.append(
                '<a href="Equipes.html">Les deux équipes</a>　 <a href="Suivi.mp4">En match</a>　 <a href="Rotation.mp4">Tour à 360° en pause</a>　 <a href="Mesures.txt">Mesures sur 22 joueurs</a>　 <a href="Triangles.csv">Géométrie</a>'
            )
        body.append(
            '<nav aria-label="Angle de vue">'
            + "".join(
                f'<button aria-pressed="{str(i == 0).lower()}" data-i="{i}">{s}</button>'
                for i, s in enumerate(angles)
            )
            + "</nav>"
        )
    body.append("<main>")
    for i in subset if subset is not None else range(len(uids)):
        uid = uids[i]
        p = players[uid]
        note = f" · {p['nom_prive']} · {uid}" if private else ""
        body.append(
            f'<article><h2><b>{i + 1:02d}</b>{html.escape(p["decision"] + note)}</h2><div class="pair">'
        )
        if private:
            url = refs[uid][0]
            body.append(
                f'<figure class="one"><figcaption>Photo</figcaption><a class="frame ref" href="{url}" target="_blank"><img src="{url}" alt="Portrait de référence"></a></figure>'
            )
        for side, series in enumerate(["Avant", "Apres"]):
            file = f"{path}{series}{i // 2 + 1}.jpg"
            top = -(56 + 508 * (i % 2)) / 417 * 100
            text = ("Avant", "Après")[side]
            body.append(
                f'<figure class="one"><figcaption class="{("new" if side else "")}">{text}</figcaption><a class="frame" href="{file}" style="--y:{top}%" target="_blank"><img src="{file}" alt="{text} · portrait {i + 1}"></a></figure>'
            )
        body.append("</div>")
        if private:
            body.append(
                "　".join(
                    f'<a href="{u}" target="_blank">Photo {j + 1}</a>'
                    for j, u in enumerate(refs[uid])
                )
            )
            body.append("<p>" + html.escape(p["observation"]) + "</p>")
        body.append("</article>")
    body.append("</main>")
    if subset is None:
        body.append("""<script>document.querySelectorAll('button').forEach(button=>button.onclick=()=>{
        document.body.style.setProperty('--x',(-100*button.dataset.i)+'%');
        document.querySelectorAll('button').forEach(b=>b.setAttribute('aria-pressed',String(b===button)))})</script>""")
    body.append(
        f"<footer>{'Photos privées · conserver sur ce poste' if private else 'Captures Studio · portraits et géométries PLEIN AXE'}　/　{angles[angle] if subset else '5 angles'}</footer></body></html>"
    )
    return "".join(body).replace("<body>", f'<body style="--x:{-100 * angle}%">')


def teams(private):
    folder = PRIVATE if private else SEND
    prefix = "../Envoi/Studio/" if private else "Studio/"
    body = [
        f'<!doctype html><html lang="fr"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>Les deux équipes · PLEIN AXE</title><style>{css}article img{{max-width:100%}}.sources{{display:flex;gap:12px;flex-wrap:wrap}}.sources img{{height:118px;max-width:135px;object-fit:contain}}</style><body><header>PLEIN AXE　/　02.78</header><h1>Les deux équipes</h1>',
        '<p><a href="Comparatifs.html">Retour aux comparatifs</a>　·　Les titulaires de Vesper Rive en haut et ceux de Forge d’Onyx en bas. Les portraits sont cadrés en galerie Studio.</p>',
    ]
    actors = [x[1] for x in read("Equipes.json")]
    for i in range(1, 12):
        name = f"Terrain{i}"
        pair = [x[0] for x in read(name + ".json")]
        assert pair == actors[(i - 1) * 2 : i * 2]
        shutil.copyfile(B / (name + ".jpg"), PICS / (name + ".jpg"))
        src = prefix + name + ".jpg"
        body.append(
            f"<article><h2><b>{i:02}</b> {html.escape(players[pair[0]]['decision'])}　/　{html.escape(players[pair[1]]['decision'])}</h2>"
        )
        if private:
            for uid in pair:
                body.append(
                    '<div class="sources">'
                    + html.escape(players[uid]["nom_prive"])
                    + "　"
                    + "".join(
                        f'<a href="{url}"><img src="{url}" alt="Photo"></a>'
                        for url in refs[uid]
                    )
                    + "</div>"
                )
        body.append(
            f'<a href="{src}" target="_blank"><img src="{src}" alt="Deux portraits, cinq angles"></a></article>'
        )
    write(folder / "Equipes.html", "".join(body) + "</body></html>")


teams(True)
teams(False)
write(SEND / "Comparatifs.html", page())
write(PRIVATE / "Comparatifs.html", page(True))
write(
    SEND / "A-LIRE.html",
    '<meta charset=utf-8><meta http-equiv="refresh" content="0;url=Comparatifs.html"><a href="Comparatifs.html">Voir les comparatifs</a>',
)
shots = {
    "Synthese": ([0, 2, 4, 22], 1, "Les coiffures de trois quarts"),
    "Dos": ([0, 2, 4, 23], 4, "Les attaches et les longueurs"),
    "Coupes": ([5, 6, 9, 20], 2, "Les coupes courtes de profil"),
    "Ondulations": ([8, 11, 16, 17], 0, "Les ondulations et les franges"),
}
for name, (group, angle, title) in shots.items():
    write(SEND / (name + ".html"), page(False, group, angle, title))
js = """
const {chromium}=require('playwright'),{pathToFileURL}=require('url'),path=require('path');
(async()=>{let b=await chromium.launch({channel:'chrome',headless:true});
try{let p=await b.newPage({viewport:{width:1250,height:780}});
for (let name of process.argv.slice(2)){
await p.goto(pathToFileURL(path.resolve(name+'.html')).href);
if(await p.evaluate(()=>Array.from(document.images).some(x=>!x.complete||!x.naturalWidth)))throw Error(name);
if(name==='Comparatifs'||name.includes('Prive')){
for(let i=0;i<5;i++){await p.locator('button').nth(i).click(); if((await p.locator('[aria-pressed=true]').count())!==1)throw Error('angle');}
await p.setViewportSize({width:375,height:720});
if(await p.evaluate(()=>document.documentElement.scrollWidth>375))throw Error('viewport');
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
        ["node", str(check), *shots, "Comparatifs", "../Prive/Comparatifs"],
        cwd=SEND,
        env=env,
        check=True,
    )
print("32 paires et deux galeries vérifiées")
