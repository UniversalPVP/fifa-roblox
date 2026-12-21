"""Add unmodified Studio shots and video to an existing verified portrait gallery."""

import sys
from pathlib import Path
from zipfile import ZIP_STORED, ZipFile

import cv2
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from livraison272 import safe_video

q = Path("build/QA276")
base = Path("build/QA275")
dest = base / "Envoi" / "Prototype"
dest.mkdir(exist_ok=True)
views = {
    "Face": "Face",
    "TroisQuarts": "Trois quarts",
    "Profil": "Profil",
    "Dos": "Nuque",
    "Inverse": "Angle opposé",
    "Match": "Match",
}
html = (
    """<!doctype html><html lang="fr"><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>AXE-01 · Comparaison dans Studio</title>
<style>
*{box-sizing:border-box}body{margin:auto;max-width:1280px;padding:3vw;background:#091617;color:#eef6f1;font:16px/1.5 system-ui}
header,a{color:#74f6a4}header,figcaption{font-size:13px;font-weight:750;letter-spacing:.07em}
h1{font-size:clamp(28px,5vw,58px);letter-spacing:-.05em;line-height:1.04;margin:.4em 0}p{max-width:72ch;color:#b9ccc6}
nav{display:flex;flex-wrap:wrap;gap:.45em 1em}nav a{padding:.3em 0}section{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:1vw}
h2{border-top:1px solid #264039;padding-top:.7em;margin:1.5em 0 .4em}
figure{margin:0}figcaption{margin-bottom:.4em}img,video{display:block;width:100%;height:auto}
.close img{aspect-ratio:1/1;object-fit:cover}img{border-radius:4px}video{margin:1em auto 2em}a:focus-visible{outline:2px solid white}
@media(max-width:680px){section:not(.close){grid-template-columns:1fr}figcaption{font-size:11px}}
</style><header>PLEIN AXE　/　LABORATOIRE</header><h1>Un nouveau visage</h1>
<p>À gauche, le joueur du match rapide. À droite, AXE-01 sur le même corps. Ces prises de Studio suivent le joueur en direct. La lumière et l’action changent entre deux prises. Ouvrir une image pour voir le cadre complet en 1 920 × 960.</p>
<nav>"""
    + "".join(f'<a href="#{key}">{label}</a>' for key, label in views.items())
    + """
<a href="#clip">Vidéo</a><a href="../A-LIRE.html">Revue des portraits</a></nav>"""
)
for key, label in views.items():
    html += f'<h2 id="{key}">{label}</h2><section class="{"close" if key != "Match" else "wide"}">'
    for suffix, title in [("Avant", "JEU ACTUEL"), ("Apres", "AXE-01")]:
        fn = key + suffix + ".jpg"
        src = q / ("V4" + fn)
        with Image.open(src) as im:
            assert im.size == (1920, 960)
            im.verify()
        (dest / fn).write_bytes(src.read_bytes())
        html += f'<figure><figcaption>{title}</figcaption><a href="{fn}"><img src="{fn}" alt="{title} · {label}"></a></figure>'
    html += "</section>"
data, duration = safe_video((q / "Portrait.mp4").read_bytes())
clip = dest / "Portrait.mp4"
clip.write_bytes(data)
video = cv2.VideoCapture(str(clip))
count = 0
while video.grab():
    ok, frame = video.retrieve()
    assert ok
    count += 1
fps = video.get(cv2.CAP_PROP_FPS)
assert fps > 0 and abs(count / fps - duration) < 1.5 and count > 100
video.release()
print(count, "images", round(count / fps, 2), "s")
html += '<h2 id="clip">En mouvement</h2><video controls preload="metadata" playsinline src="Portrait.mp4"></video></html>'
(dest / "Comparaison.html").write_text(html, encoding="utf-8")
index = dest.parent / "A-LIRE.html"
s = index.read_text(encoding="utf-8")
if "Prototype/Comparaison.html" not in s:
    index.write_text(
        s.replace(
            "</header>",
            '</header><p><a style="color:#75fdaf" href="Prototype/Comparaison.html">Voir AXE-01 en match et en gros plan →</a></p>',
            1,
        ),
        encoding="utf-8",
    )
files = {p.relative_to(dest.parent).as_posix(): p for p in dest.parent.rglob("*") if p.is_file()}
assert len(files) == 100 and not any("References" in p for p in files)
with ZipFile(base / "Envoi.zip", "w", ZIP_STORED) as z:
    for name, p in sorted(files.items()):
        z.write(p, name)
with ZipFile(base / "Envoi.zip") as z:
    assert z.testzip() is None and set(z.namelist()) == set(files)
    print(len(files), "fichiers validés")
