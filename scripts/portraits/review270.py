"""Build the local blind review and a portable viewer without any source data."""

import json
from pathlib import Path

root = Path("build/QA270")
previous = root.parent / "QA269"


def read(path):
    return json.loads(path.read_text(encoding="utf-8-sig"))


def views(folder, start):
    result = {}
    for page in sorted(folder.glob("???.json")):
        if int(page.stem) < start:
            continue
        assert page.with_suffix(".jpg").is_file()
        for i, row in enumerate(read(page)):
            assert row[0] not in result, row[0]
            result[row[0]] = [page.stem, i]
    return result


template = """<!doctype html>
<html lang="fr"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>PLEIN AXE · Les visages</title>
<style>
*{box-sizing:border-box}body{margin:0;color:#ebf5f0;background:#081713;font:16px/1.45 system-ui,sans-serif}
main{width:min(1360px,95vw);margin:auto}header,nav,footer{display:flex;align-items:center;gap:12px;flex-wrap:wrap}
header{margin:28px 0 36px}b{color:#92ffb9;font-size:23px;font-style:italic;letter-spacing:-.7px}small,footer,figcaption{color:#b4ccc3}
header span{flex:1}h1{font-size:clamp(23px,3vw,44px);margin:0 0 14px;letter-spacing:-.03em}
nav{margin:14px 0}button,input{color:inherit;background:#18312a;border:1px solid #335747;border-radius:6px;padding:10px 15px;font:inherit;max-width:100%}
button{cursor:pointer}button:hover,button:focus-visible{border-color:#a6f2b9}button[aria-pressed=true],#next{background:#98ffbd;color:#072016;font-weight:650}
section{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(240px,100%),1fr));gap:15px;margin-top:22px}
figure{margin:0}figcaption{margin-bottom:7px}.view{aspect-ratio:5/6;background-size:1200% 500%;border-radius:8px}
img{width:100%;height:auto;object-fit:contain;display:block;background:#d3d8d6}
footer{justify-content:space-between;margin:20px 0 35px}#search{width:245px}#search:disabled{display:none}
@media(max-width:620px){header{margin:15px 0}button,input{padding:8px 10px}nav{gap:5px}section{grid-template-columns:1fr 1fr;gap:9px}figure:first-child:nth-last-child(3){grid-column:span 2;width:60%;margin:auto}}
</style>
<main><header><b>PLEIN AXE</b><span> / &nbsp; PORTRAITS &nbsp; 2.70</span><small>ROBLOX STUDIO · 88 JOUEURS</small></header>
<h1 id="title" aria-live="polite"></h1>
<nav id="angles"></nav><nav><button id="mode"></button><input id="search" type="search" list="choices" aria-label="Rechercher un joueur" placeholder="Rechercher un joueur"><datalist id="choices"></datalist><button id="mix">Mélanger</button></nav>
<section id="pics"></section>
<footer><button id="prev">← Précédent</button><span id="counter"></span><button id="next">Suivant →</button></footer>
<small>Captures du moteur 3D. Les vues rapprochées agrandissent les pixels de la planche originale. Flèches gauche et droite pour défiler, espace pour révéler ou masquer.</small></main>
<script>
const data=__DATA__,local=!!data[0].ref,el=id=>document.getElementById(id);
let angle=0,ix=0,blind=true;
function card(label,src,slot,kit=false){
 const fig=document.createElement("figure"),caption=document.createElement("figcaption");caption.textContent=label;
 const view=document.createElement(slot==null?"img":"div");view.className="view";
 if(slot==null){view.alt="Portrait fourni";view.src=src}
 else {view.style.backgroundImage="url("+src+")";if(kit){view.style.aspectRatio="1";view.style.backgroundSize="400% 200%";view.style.backgroundPosition=((slot%4)*100/3)+"% "+Math.floor(slot/4)*100+"%"}else view.style.backgroundPosition=((slot%3*4+angle)*100/11)+"% "+(Math.floor(slot/3)*25)+"%"}
 fig.append(caption,view);el("pics").append(fig)
}
function show(){
 const row=data[ix],pics=el("pics");pics.replaceChildren();
 el("title").textContent=blind?"Qui reconnais-tu ?":row.name;
 el("mode").textContent=blind?(local?"Révéler la photo et le nom":"Révéler l’identifiant"):"Masquer les indices";
 el("counter").textContent=(ix+1)+" / "+data.length;
 el("search").disabled=blind;el("search").value="";
 if(blind){
  card("En tenue","Maillots/"+row.kit[0]+".jpg",row.kit[1],true);
  card("Face","Finitions/"+row.now[0]+".jpg",row.now[1]);
  angle=2;card("Trois quarts","Finitions/"+row.now[0]+".jpg",row.now[1]);
  angle=1;card("Profil","Finitions/"+row.now[0]+".jpg",row.now[1]);angle=0;
 }else{
  if(local){card("Photo de référence",row.ref);card("2.69 · Avant","../QA269/Finitions/"+row.old[0]+".jpg",row.old[1])}
  card("2.70 · Studio","Finitions/"+row.now[0]+".jpg",row.now[1]);
  if(angle===0)card("En tenue","Maillots/"+row.kit[0]+".jpg",row.kit[1],true)
 }
 el("angles").style.display=blind?"none":"flex";
 [...el("angles").children].forEach((b,k)=>b.setAttribute("aria-pressed",k===angle))
}
["Face","Profil","Trois quarts","Dos"].forEach((name,k)=>{let b=document.createElement("button");b.textContent=name;b.onclick=()=>{angle=k;show()};el("angles").append(b)});
data.forEach(r=>{let opt=document.createElement("option");opt.value=r.name;el("choices").append(opt)});
el("search").onchange=e=>{let i=data.findIndex(r=>r.name.toLowerCase().includes(e.target.value.toLowerCase()));if(i>=0){ix=i;show()}};
function step(k){ix=(ix+k+data.length)%data.length;show()}
el("prev").onclick=()=>step(-1);el("next").onclick=()=>step(1);
el("mode").onclick=()=>{blind=!blind;show()};
el("mix").onclick=()=>{for(let i=data.length-1;i>0;i--){let j=Math.floor(Math.random()*(i+1));[data[i],data[j]]=[data[j],data[i]]}ix=0;blind=true;show()};
document.onkeydown=e=>{if(e.target.tagName==="INPUT")return;if(e.key==="ArrowRight")step(1);if(e.key==="ArrowLeft")step(-1);if(e.key===" "){e.preventDefault();el("mode").click()}};
show()
</script></html>"""


def build():
    inventory = read(previous / "Inventaire.json")
    old = views(previous / "Finitions", 48)
    now = views(root / "Valides", 1)
    groups = read(Path(__file__).with_name("selection269.json"))
    ids = [uid for group in groups.values() for uid in group]
    assert len(set(ids)) == 88 and set(ids) == old.keys() == now.keys()
    for private in (True, False):
        rows = []
        for i, uid in enumerate(ids):
            row = {"name": uid, "now": now[uid], "kit": [f"{1 + i // 8:02}", i % 8]}
            if private:
                photo = Path(inventory[uid]["best"]).resolve()
                assert photo.is_file()
                row.update(
                    name=inventory[uid]["name"], old=old[uid], ref=photo.as_uri()
                )
            rows.append(row)
        target = root / ("Selection.html" if private else "Envoi/Planches/index.html")
        target.parent.mkdir(parents=True, exist_ok=True)
        data = json.dumps(rows, ensure_ascii=False).replace("<", "\\u003c")
        html = template.replace("__DATA__", data)
        if private:
            html = html.replace('"Finitions/"', '"Valides/"')
        assert private or "file:///" not in html
        target.write_text(html, encoding="utf-8")


if __name__ == "__main__":
    build()
