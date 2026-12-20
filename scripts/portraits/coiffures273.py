"""Prepare the 2.73 private comparisons and the separate screenshot pack.
Run from the root after the Studio batches. No source photo is copied.
"""
import html
import json
from pathlib import Path
import zipfile

from livraison272 import check, jpeg, safe_video

ROOT = Path("build/QA273")
IDS = "S044-13 J764859 J540182 J674369 J1197308 J203357 J1193579 J542858 J1005835 J570597 J1346738 J390379 J999127 J1063787 J324851 J661154 J351749 J1004725".split()
OLD = Path("build/QA272")
ORDER = json.loads((OLD/"cohorte.json").read_bytes())["order"]
PAGES = sorted({ORDER.index(uid)//24+1 for uid in IDS[:-1]})


def sheet(path, uids):
    rows = json.loads(path.with_suffix(".json").read_bytes())
    check([r[0] for r in rows] == uids, str(path))
    check(all(0 < r[4]+r[5] < 20000 and r[6] > 0 for r in rows), "Géométrie " + str(path))
    return jpeg(path), rows


def gallery(private):
    players = []
    if private:
        refs = json.loads(Path("build/QA269/Inventaire.json").read_bytes())
    for i, uid in enumerate(IDS):
        number = i//3+1
        ref = ""
        name = f"Portrait {i+1:02}"
        if private:
            name = html.escape(refs[uid]["name"])
            path = Path(refs[uid]["best"])
            check(path.is_file(), uid)
            ref = f'<figure><figcaption>Photo fournie</figcaption><img src="{path.as_uri()}" alt="Photo de référence"></figure>'
        if i == 17:
            name += " · témoin inchangé"
        cells = [f'<article><h2>{name}</h2><section>{ref}']
        for folder, label in (("Avant", "Avant · 2.72"), ("Livraison", "Après · 2.73")):
            url = f"{folder}/{number:03}.jpg"
            cells.append(f'<figure><figcaption>{label}</figcaption><a href="{url}" title="Planche originale"><div style="background-image:url({url});background-position:var(--x) {i%3*50}%"></div></a></figure>')
        players.append("".join(cells)+"</section></article>")
    heading = "Photos et captures Studio" if private else "Captures Roblox Studio"
    footer = "" if private else '<h2>Rotations en lumière mobile</h2>'+ "".join(
        f'<p>Portraits {n*6+1} à {n*6+6}</p><video controls preload="metadata" src="Videos/Rotation{n+1}.mp4"></video>' for n in range(3))
    if not private:
        footer += f'<h2>Effectifs · 3 967 portraits</h2><p>Les {len(PAGES)} planches concernées ont été reprises. Les autres conservent les captures de 2.72.</p>' + " ".join(
          f'<a href="Effectifs/{n:03}.jpg">{n:03}</a>' for n in range(1,167))
    return """<!doctype html><html lang="fr"><meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>PLEIN AXE · Coiffures 2.73</title>
<style>
body{--x:0%;background:#0b1413;color:#f2faf8;font:16px/1.5 system-ui;margin:0 auto 5em;max-width:980px;padding:0 12px}
h1{font-weight:850;font-style:italic;letter-spacing:-.04em;margin-bottom:0}h2{font-size:1.04em;margin:12px 0}
a,figcaption{color:#86eabe;text-decoration:none}a{padding:3px}figure a{display:block;padding:0}
nav{display:flex;position:sticky;top:0;background:#0b1413;padding:10px 0 14px;gap:4px;flex-wrap:wrap}
button{color:#f8fffb;background:#20332e;border:0;border-radius:4px;padding:9px 13px;font:inherit;cursor:pointer}
button[aria-pressed=true]{color:#10231b;background:#94f9c2}
section{display:flex;gap:6px;justify-content:center}figure{flex:1;margin:0;min-width:0}
figcaption{font-size:clamp(.65rem,2.4vw,.9rem);margin-bottom:5px}
img,figure div{display:block;width:100%;aspect-ratio:1.2;object-fit:contain;background:#202927}
figure div{background-size:500% 300%;background-repeat:no-repeat}
article{border-top:1px solid #2c443b;padding-bottom:24px}video{width:100%}
</style><h1>PLEIN AXE　/　2.73</h1><p>""" + heading + """ · 17 coiffures et un témoin. Cliquer sur un rendu pour voir les cinq angles.</p>
<nav>""" + "".join(f'<button aria-pressed="{str(i==0).lower()}">{label}</button>' for i,label in enumerate(
        ["Face","Trois quarts","Profil droit","Profil gauche","Dos"])) + "</nav>"+"".join(players)+footer+"""
<script>const tabs=[...document.querySelectorAll('button')];tabs.forEach((b,i)=>b.onclick=()=>{
tabs.forEach(el=>el.setAttribute('aria-pressed',el===b));document.body.style.setProperty('--x',i*25+'%')})</script></html>"""

def build():
    dest = ROOT/"Envoi"
    archive = dest.with_suffix(".zip")
    check(not archive.exists() and not dest.exists(), "Le dossier de livraison doit être neuf")
    payload = {}
    check(len(set(ORDER)) == 3967 and set(IDS) <= set(ORDER), "Ordre des effectifs")
    for group in range(6):
        players = IDS[group*3:group*3+3]
        img = f"{group+1:03}.jpg"
        old, before = sheet(ROOT/"Avant"/img,players)
        new, after = sheet(ROOT/"Livraison"/img,players)
        for a,b in zip(before,after):
            # The low fade for this portrait moves its scalp shading onto
            # the taper atlas. Face geometry, beard and style ID stay fixed.
            chart = "taper" if a[0] == "J1005835" else a[7]
            check(a[:4] == b[:4] and b[7] == chart and a[8:] == b[8:], f"Changement étranger à la coupe {a[0]}")
            if a[0] == IDS[-1]:
                check(a == b, "Témoin modifié")
        payload["Avant/"+img] = old
        payload["Livraison/"+img] = new
    for index in range(1,167):
        path = (ROOT/"Lots"/f"{PAGES.index(index)+1:03}.jpg" if index in PAGES
                else OLD/"Apres"/f"{index:03}.jpg")
        image,_ = sheet(path, ORDER[(index-1)*24:index*24])
        payload[f"Effectifs/{index:03}.jpg"] = image
    for i in range(3):
        label=f"Rotation{i+1}"
        sheet(ROOT/label/"001.jpg", IDS[6*i:6*i+6])
        film, seconds=safe_video((ROOT/(label+".mp4")).read_bytes())
        check(seconds>=12,"Rotation incomplète")
        payload[f"Videos/{label}.mp4"]=film
    payload["A-LIRE.html"]=gallery(False).encode("utf-8")
    (ROOT/"Comparatifs.html").write_text(gallery(True),"utf-8")
    check(len(payload)==182,"Nombre de médias incorrect")
    with zipfile.ZipFile(archive,"x",compression=zipfile.ZIP_STORED) as z:
        for name,data in payload.items():
            src=dest/name
            src.parent.mkdir(exist_ok=True,parents=True)
            src.write_bytes(data)
            z.write(src,name)
    with zipfile.ZipFile(archive) as z:
        check(z.testzip() is None and set(z.namelist()) == set(payload), "Archive")
        for path in payload:
            check(z.read(path)==(dest/path).read_bytes(),"Fichier différent " + path)
    print("Archive vérifiée",len(payload),"fichiers",len(PAGES),"planches remplacées")


if __name__ == "__main__":
    build()
