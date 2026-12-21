"""Package original Studio stills, a public board, and a private reference page.

Run at the root of the main checkout. QA277 is a private working directory.
Python/Pillow plus Node, Playwright and a local Chrome installation are needed.
--controle exercises the layouts under a temporary directory, using only
the original 'Avant' stills twice. This path cannot publish its test output.
"""

import argparse
import csv
import hashlib
import html
import json
import os
import shutil
import subprocess
import tempfile
from pathlib import Path

from PIL import Image

ROOT = Path.cwd() / "build/QA277"
UIDS = ("J411975", "J1193405", "J648779", "J1390649", "J1004725", "J315253", "J127189", "J182893")
CUTS = (
    "Torsades libres",
    "Tresses plaquées",
    "Locks courtes",
    "Locks et pointes miel",
    "Crop texturé",
    "Raie latérale",
    "Ras dense",
    "Rasage de près",
)
PAIRS = ("Avant", "Apres")
LABELS = ("Avant", "Après")
ANGLES = ("Face", "Trois quarts", "Profil →", "Profil ←", "Dos", "Au stade")
NAMES = tuple(
    f"{p}{s}.jpg" for p in PAIRS for s in (*range(1, 5), *(f"Match{n}" for n in range(8)), "Stade")
)
STYLE = """
*{box-sizing:border-box}
:root{color-scheme:dark;--accent:#8cfab5;--dim:#b3cbc2;--ink:#f2f7f4;--line:#30524a;--bg:#081a18}
body{margin:0 auto;background:var(--bg);color:var(--ink);font:16px/1.5 "Segoe UI",Arial,sans-serif;max-width:1184px;padding:24px clamp(12px,3vw,48px) 48px}
a{color:var(--accent);text-decoration-thickness:1px;text-underline-offset:.2em}
a:focus-visible,button:focus-visible{outline:3px solid white;outline-offset:3px}
header,figcaption,.tag,footer{font-weight:700;font-size:12px;letter-spacing:.09em;text-transform:uppercase}
header,figcaption{display:flex;align-items:center;justify-content:space-between;gap:8px}
header{border-top:3px solid var(--accent);padding-top:16px;color:var(--accent)}
header span:last-child{text-align:right}
h1,h2,p{margin:0}
h1{font-size:clamp(34px,5.1vw,66px);letter-spacing:-.043em;font-weight:720;line-height:1.04;margin:26px 0 12px}
p{max-width:73ch;color:var(--dim)}
nav{display:flex;gap:16px;flex-wrap:wrap;margin:15px 0 0}
nav a{font-weight:600}
.bar{margin:22px 0 0;background:#081a18fa;position:sticky;z-index:5;top:0;padding:10px 0 12px;display:grid;grid-template-columns:repeat(6,1fr);gap:4px;border-bottom:1px solid var(--line)}
button{border:0;background:#19342f;color:#deeee8;font:inherit;font-weight:650;cursor:pointer;min-height:44px;padding:6px;border-radius:4px;line-height:1.1}
button:hover{background:#285048}
button[aria-pressed=true]{color:#052d20;background:var(--accent)}
section{padding:25px 0 30px;border-bottom:1px solid var(--line);scroll-margin-top:82px}
h2{font-size:clamp(22px,3.8vw,33px);letter-spacing:-.027em;line-height:1.14;display:flex;align-items:baseline;gap:12px}
h2 b{color:var(--accent);font-size:.77em;font-weight:600;font-variant-numeric:tabular-nums}
.descr{margin:7px 0 0;font-size:15px}
.pair{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:10px;max-width:878px;margin:17px auto 0}
.private .pair:not(.wide){grid-template-columns:repeat(3,minmax(0,1fr));max-width:100%}
figure{margin:0;min-width:0}
figcaption{color:var(--dim);padding:0 0 8px;line-height:1.4}
figcaption strong{font-weight:650;color:var(--accent)}
figcaption span{font-size:11px;letter-spacing:.02em;font-weight:500;white-space:nowrap}
a.frame{display:block;position:relative;overflow:hidden;aspect-ratio:384/410;background:#293f3c}
.frame img{width:500%;max-width:none;position:absolute;top:var(--top);left:var(--left,0%);height:auto;display:block}
.stadium .frame img{width:400%;top:-2%;left:-150%}
.wide{max-width:100%;margin-bottom:20px}
.wide img{width:100%;display:block}
.refs .frame img{width:100%;height:100%;object-fit:contain;inset:0}
.refs .frame{background:#152c28}
.refgroup{display:flex;flex-flow:row wrap;gap:6px;justify-content:flex-start;align-items:center;margin-top:8px}
.refgroup a{font-size:13px;font-weight:600}
.refgroup span{color:var(--dim);font-size:13px}
.refgroup button{min-height:34px;font-size:14px;padding:5px 10px}
details{margin-top:12px;font-size:15px}
summary{cursor:pointer;color:var(--accent);font-weight:550}
details p{padding:8px 0 0}
footer{padding-top:22px;display:flex;justify-content:space-between;gap:10px;color:var(--dim)}
#stade{padding-bottom:0}
@media(min-width:925px){body:not(.private) .grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:0 30px}}
@media(max-width:770px){
body{font-size:15px;padding-top:14px}
header,figcaption,.tag,footer{font-size:11px;letter-spacing:.045em}
nav{gap:10px}
section{padding:20px 0;scroll-margin-top:122px}
.bar{grid-template-columns:repeat(3,1fr);margin-top:15px}
.pair{gap:6px;margin-top:13px}
.private .pair:not(.wide){grid-template-columns:repeat(2,minmax(0,1fr))}
.refs{grid-column:span 2;display:grid;grid-template-columns:42% 1fr;gap:4px 14px;align-items:center;margin:0 0 12px}
.refs figcaption{grid-column:2;align-self:end;padding:0}
.refs a.frame{grid-column:1;grid-row:1/3;max-height:225px;width:100%;aspect-ratio:1}
.refs .refgroup{grid-column:2;align-self:start;margin-top:2px}
.wide{grid-template-columns:1fr}
figcaption span{font-size:10px}
}
@media(max-width:355px){figcaption span{display:none}button{font-size:13px}h2{font-size:20px}}
"""
JS = """
const views = [...document.querySelectorAll('.bar button')];
const fig = [...document.querySelectorAll('.shot')];
function change(i) {
    const stadium = i===5;
    document.documentElement.style.setProperty('--left', (-100*i)+'%');
    document.body.classList.toggle('stadium',stadium);
    for(const f of fig){
        const src = stadium ? f.dataset.stade : f.dataset.planche;
        const link = f.querySelector('a');
        const img = f.querySelector('img');
        link.href = src;
        if(img.getAttribute('src')!==src)img.src = src;
        const label=views[i].textContent;
        img.alt=f.dataset.title+' · '+label;
        f.querySelector('span').textContent=label;
    }
    views.forEach((v,n)=>v.setAttribute('aria-pressed',String(n===i)));
}
views.forEach((b,i)=>b.addEventListener('click',()=>change(i)));
document.querySelectorAll('.refs button').forEach(b=>b.onclick=()=>{
    const f=b.closest('.refs');
    const a=f.querySelector('a.frame');
    const img=f.querySelector('img');
    a.href=b.dataset.src;
    img.src=b.dataset.src;
    img.alt=b.dataset.title;
    f.querySelectorAll('button').forEach(t=>t.setAttribute('aria-pressed',String(t===b)));
    f.querySelector('.original').href=b.dataset.src;
});
document.addEventListener('keydown',e=>{
    if(e.ctrlKey||e.altKey||e.metaKey||!['ArrowLeft','ArrowRight'].includes(e.key))return;
    if(e.target.closest('.refs'))return;
    e.preventDefault();
    let i=views.findIndex(v=>v.getAttribute('aria-pressed')==='true');
    i=(i+(e.key==='ArrowRight'?1:-1)+views.length)%views.length;
    change(i);
    if(e.target.closest('.bar'))views[i].focus({preventScroll:true});
});
"""


def escape(value):
    return html.escape(str(value), quote=True)


def frame(n, side, prefix):
    original = prefix + f"{PAIRS[side]}{n // 2 + 1}.jpg"
    match = prefix + f"{PAIRS[side]}Match{n}.jpg"
    top = -(64 + 508 * (n % 2)) / 410 * 100
    label = LABELS[side]
    title = f"{n + 1:02} · {CUTS[n]} · {label}"
    caption = f"<strong>{label}</strong>" if side else label
    return f"""<figure class="shot" data-planche="{original}" data-stade="{match}" data-title="{title}">
<figcaption>{caption}<span>Face</span></figcaption>
<a class="frame" href="{original}" target="_blank" rel="noopener" style="--top:{top:.9f}%"><img src="{original}" alt="{title} · Face"></a>
</figure>"""


def references(uid, record, sources):
    files = sorted(sources, key=lambda p: p.name != record["reference_principale"])
    assert (
        files
        and all(p.is_file() for p in files)
        and files[0].name == record["reference_principale"]
    )
    urls = [escape(p.as_uri()) for p in files]
    buttons = []
    if len(files) > 1:
        for index, url in enumerate(urls):
            label = "Principale" if index == 0 else f"Vue {index + 1}"
            buttons.append(
                f'<button type="button" aria-pressed="{str(index == 0).lower()}" data-src="{url}" data-title="{uid} · {label}">{label}</button>'
            )
    return f"""<figure class="refs"><figcaption>Référence privée</figcaption>
<a href="{urls[0]}" class="frame" target="_blank" rel="noopener"><img src="{urls[0]}" alt="{uid} · Référence principale"></a>
<div class="refgroup">{"".join(buttons)}<a class="original" target="_blank" rel="noopener" href="{urls[0]}">Ouvrir l’original ↗</a></div>
</figure>"""


def gallery(private):
    pref = "../Envoi/" if private else ""
    src = pref + "Studio/"
    tagline = "Références privées" if private else "Captures Roblox Studio"
    subtitle = (
        "Les photos restent sur ce poste. Ouvre les originaux pour voir les détails et les autres vues."
        if private
        else "Le même joueur dans cinq vues de studio et sous les projecteurs du stade."
    )
    css = "private" if private else "public"
    blocks = [
        f"""<!doctype html><html lang="fr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>PLEIN AXE · Les huit coiffures</title><style>{STYLE}</style></head>
<body class="{css}"><header><span>PLEIN AXE　/　08</span><span>{tagline}</span></header>
<h1>Les huit coiffures</h1>
<p>{subtitle} Choisis un angle pour les huit joueurs. Ouvre une vue pour voir la capture entière. Au stade, les postures dépendent du match en cours.</p>
<nav><a href="{pref}Synthese.png">Planche de face ↗</a><a href="#stade">Vue du terrain</a><a href="{pref}Match.png">Planche au stade ↗</a><a href="{pref}Longueurs.jpg">Tresses à 38, 100 et 152 % ↗</a><a href="{pref}RotationFinale.mp4">Rotation 360° ↗</a><a href="{pref}Mouvement.mp4">En match ↗</a><a href="{pref}Mesures.txt">Mesures ↗</a>"""
    ]
    if private:
        blocks.append(
            '<a href="../Audit/Revue.html">Revue des photos</a><a href="../Audit/Reglages.csv">Tableau des pilotes</a><a href="../Envoi/Comparatifs.html">Version partageable</a>'
        )
        inv = json.loads((ROOT.parent / "QA275/Inventaire.json").read_bytes())
        sources = json.loads((ROOT / "Audit/photos.json").read_bytes())
        with (ROOT / "Audit/Pilotes.csv").open("r", encoding="utf-8-sig", newline="") as stream:
            pilots = {r["uid"]: r for r in csv.DictReader(stream, delimiter=";")}
    blocks.append('</nav><div role="group" aria-label="Angle commun aux huit joueurs" class="bar">')
    for i, angle in enumerate(ANGLES):
        blocks.append(
            f'<button type="button" aria-pressed="{str(i == 0).lower()}">{angle}</button>'
        )
    blocks.append('</div><main><div class="grid">')
    for n, uid in enumerate(UIDS):
        title = escape(inv[uid]["name"]) if private else CUTS[n]
        blocks.append(f"<section><h2><b>{n + 1:02}</b>{title}</h2>")
        if private:
            detail = pilots[uid]
            blocks.append(f'<p class="descr">{uid}　/　{CUTS[n]}　/　Accord visuel en attente</p>')
        blocks.append('<div class="pair">')
        if private:
            blocks.append(references(uid, detail, [Path(f) for f in sources[uid]]))
        blocks.extend(frame(n, i, src) for i in range(2))
        blocks.append("</div>")
        if private:
            blocks.append(
                f"<details><summary>Repères sur les photos et zones estimées</summary><p>{escape(detail['observations'])}</p><p>{escape(detail['incertitudes'])}</p></details>"
            )
        blocks.append("</section>")
    blocks.append('</div><section id="stade"><h2>Vue du terrain</h2><div class="pair wide">')
    for i, side in enumerate(PAIRS):
        url = src + side + "Stade.jpg"
        blocks.append(
            f'<figure><figcaption>{LABELS[i]}</figcaption><a href="{url}" target="_blank" rel="noopener"><img src="{url}" alt="Plan large · {LABELS[i]}"></a></figure>'
        )
    blocks.append(
        f'</div></section></main><footer><span>PLEIN AXE　/　ROBLOX STUDIO</span><a href="#">Retour en haut ↑</a></footer><script>{JS}</script></body></html>'
    )
    return "".join(blocks)


def board():
    # 384×410 Studio tiles at 1 CSS pixel per source pixel. No interpolation.
    chunks = [
        """<!doctype html><html lang="fr"><meta charset="utf-8"><title>PLEIN AXE · Coiffures</title>
<style>""",
        STYLE,
        """
body{margin:0;padding:40px;width:1664px;max-width:none}
header{margin-bottom:20px;font-size:17px}
main{display:grid;grid-template-columns:repeat(2,776px);gap:30px 32px}
.pair{gap:8px;margin:9px 0 0;grid-template-columns:384px 384px}
h2{font-size:29px;font-weight:650}
h2 b{font-size:22px}
figcaption{font-size:15px}
figcaption span{display:none}
footer{padding-top:27px;font-size:15px}
</style><header><span>PLEIN AXE　/　COIFFURES</span><span>FACE　·　ROBLOX STUDIO</span></header>
<main>""",
    ]
    for i, desc in enumerate(CUTS):
        chunks.append(f'<article><h2><b>{i + 1:02}</b>{desc}</h2><div class="pair">')
        chunks.extend(frame(i, side, "Studio/") for side in range(2))
        chunks.append("</div></article>")
    chunks.append(
        "</main><footer><span>Huit essais　/　comparaison visuelle</span><span>01 — 08</span></footer></html>"
    )
    return "".join(chunks)


# Check both page widths and actually use each direction control.
TEST = """
const {chromium}=require('playwright');
const {pathToFileURL} = require('url');
const path = require('path');
(async () => {
    const dir=process.argv[2];
    let browser=await chromium.launch({channel:'chrome',headless:true});
    const failures=[];
    try {
        for(const target of ['Envoi','Prive']) for(const width of [1440,390]){
            const page=await browser.newPage({viewport:{width,height:900},deviceScaleFactor:1});
            page.on('pageerror',err=>failures.push(String(err)));
            page.on('requestfailed',r=>failures.push(r.url()));
            await page.goto(pathToFileURL(path.join(dir,target,'Comparatifs.html')).href);
            for(const b of await page.locator('.bar button').all()){
                await b.click();
                const ok=await page.evaluate(async ()=>{
                    await Promise.all([...document.images].map(img=>img.decode()));
                    const imgs=[...document.querySelectorAll('.shot img')];
                    return imgs.length===16 && imgs.every(img=>img.naturalWidth===1920 && img.naturalHeight===1015)
                        &&document.documentElement.scrollWidth<=innerWidth
                        &&document.querySelectorAll('.bar [aria-pressed=true]').length===1;
                });
                if(!ok) throw Error(target+' '+width+' '+await b.innerText());
            }
            await page.keyboard.press('ArrowRight');
            if(await page.locator('.bar button').first().getAttribute('aria-pressed')!=='true') throw Error('Navigation');
            if(target==='Prive'){
                if(await page.locator('.refs img').count()!==8) throw Error('Références incomplètes');
                for(const b of await page.locator('.refs button').all()){
                    await b.click();
                    const ok=await b.evaluate(async b=>{
                        const img=b.closest('figure').querySelector('img');await img.decode();
                        return img.naturalWidth>0 && img.getAttribute('src')===b.dataset.src;
                    });
                    if(!ok)throw Error('Changement de référence');
                }
            } else if (await page.locator('.refs').count()) throw Error('Photo dans la galerie publique');
            await page.close();
        }
        if(failures.length)throw Error(failures.join(', '));
        const page=await browser.newPage({viewport:{width:1664,height:970},deviceScaleFactor:1});
        await page.goto(pathToFileURL(path.join(dir,'Envoi','_Planche.html')).href);
        const sizes=await page.evaluate(async ()=>{
            await Promise.all([...document.images].map(img=>img.decode()));
            await document.fonts.ready;
            return [...document.querySelectorAll('a.frame')].map(a=>{
                const r=a.getBoundingClientRect();return [Math.round(r.left),Math.round(r.top),r.width,r.height];
            });
        });
        if(sizes.length!==16 || sizes.some(r=>r[2]!==384 || r[3]!==410))throw Error('Dimensions de la planche');
        await page.screenshot({path:path.join(dir,'Envoi','Synthese.png'),fullPage:true});
        const extra=[['TroisQuarts','TROIS QUARTS'],['ProfilD','PROFIL →'],['ProfilG','PROFIL ←'],['Dos','DOS'],['Match','AU STADE']];
        for(let i=0;i<extra.length;i++){
            const [file,label]=extra[i];
            await page.evaluate(async({i,label})=>{
                document.querySelector('header span:last-child').textContent=label+'　·　ROBLOX STUDIO';
                document.documentElement.style.setProperty('--left',(-100*(1+i))+'%');
                if(i===4){
                    document.body.classList.add('stadium');
                    for(const f of document.querySelectorAll('figure.shot'))f.querySelector('img').src=f.dataset.stade;
                }
                await Promise.all([...document.images].map(img=>img.decode()));
            },{i,label});
            await page.screenshot({path:path.join(dir,'Envoi',file+'.png'),fullPage:true});
        }
        console.log(JSON.stringify(sizes));
    } finally {await browser.close()}
})().catch(err=>{console.error(err);process.exitCode=1;});
"""


def check_photos(src):
    # No capture can come from the reference inventory.
    digests = set()
    with (ROOT / "Audit/Sources.csv").open("r", encoding="utf-8-sig", newline="") as stream:
        blacklist = {r["sha256"] for r in csv.DictReader(stream, delimiter=";")}
    for file in src:
        content = file.read_bytes()
        digest = hashlib.sha256(content).hexdigest()
        assert digest not in blacklist and digest not in digests, file
        with Image.open(file) as im:
            im.load()
            assert im.format == "JPEG" and im.size == (1920, 1015), file
            assert not im.getexif() and "comment" not in im.info, file
        digests.add(digest)


def run(test):
    originals = {name: ROOT / (name.replace("Apres", "Avant") if test else name) for name in NAMES}
    check_photos(set(originals.values()))
    with tempfile.TemporaryDirectory(dir=ROOT, prefix="Galerie-") as temp:
        tmp = Path(temp)
        share = tmp / "Envoi"
        private = tmp / "Prive"
        media = share / "Studio"
        private.mkdir()
        media.mkdir(parents=True)
        for name, src in originals.items():
            shutil.copyfile(src, media / name)
        shareable = gallery(False)
        inv = json.loads((ROOT.parent / "QA275/Inventaire.json").read_bytes())
        forbidden = ["file://", "https://", "http://", "Utilisateur", "/Audit/", "/Prive/", *UIDS]
        forbidden.extend(inv[u][k] for u in UIDS for k in ("name", "alias"))
        assert not any(token in shareable for token in forbidden)
        (share / "Comparatifs.html").write_text(shareable, encoding="utf-8")
        (private / "Comparatifs.html").write_text(gallery(True), encoding="utf-8")
        (share / "_Planche.html").write_text(board(), encoding="utf-8")
        (tmp / "check.js").write_text(TEST, encoding="utf-8")
        env = dict(os.environ)
        node_modules = (
            Path.home()
            / ".cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules"
        )
        env["NODE_PATH"] = os.pathsep.join([str(node_modules), env.get("NODE_PATH", "")])
        result = subprocess.check_output(["node", str(tmp / "check.js"), str(tmp)], env=env)
        bounds = json.loads(result)
        # Compare actual pixels, including the second row, to the source JPEG.
        # Browsers and Pillow may round JPEG chroma reconstruction differently.
        with Image.open(share / "Synthese.png") as screen:
            assert screen.width == 1664
            for i, (x, y, w, h) in enumerate(bounds):
                src = originals[f"{PAIRS[i % 2]}{i // 4 + 1}.jpg"]
                with Image.open(src) as frame_img:
                    rowtop = 64 + 508 * ((i // 2) % 2)
                    errors = []
                    for dy in range(25, h, 49):
                        for dx in range(25, w, 49):
                            lhs = frame_img.getpixel((dx, dy + rowtop))
                            rhs = screen.getpixel((x + dx, y + dy))
                            errors.append(sum(abs(a - b) for a, b in zip(lhs, rhs)))
                    assert sum(errors) / len(errors) < 4, (src, i, sum(errors) / len(errors))
        if test:
            print("Contrôle provisoire sur les clichés Avant uniquement. Aucun média livré.")
            return
        files = [Path("Envoi/Studio") / p for p in NAMES] + [
            Path("Envoi/Comparatifs.html"),
            Path("Prive/Comparatifs.html"),
            Path("Envoi/Synthese.png"),
            *(Path(f"Envoi/{name}.png") for name in ("TroisQuarts","ProfilD","ProfilG","Dos","Match")),
        ]
        for rel in files:
            out = ROOT / rel
            assert out.resolve().is_relative_to(ROOT.resolve())
            out.parent.mkdir(parents=True, exist_ok=True)
            (tmp / rel).replace(out)
        print(
            f"{len(files)} fichiers contrôlés. Galeries 390 et 1440 px, 16 cadrages à l’échelle originale."
        )


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--controle",
        action="store_true",
        help="Essai transitoire, sans nouvelle capture ni export final",
    )
    run(parser.parse_args().controle)
