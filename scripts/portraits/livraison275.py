"""Validate and package the Studio 2.75 portrait review, without reference photos in the ZIP."""
import csv
import json
from pathlib import Path
from statistics import median
from zipfile import ZipFile, ZIP_STORED
from collections import Counter
import hashlib

from coiffures273 import sheet
from livraison272 import check, safe_video
from livraison274 import verify_motion

ROOT = Path('build/QA275')


def load(name):
    return json.loads((ROOT / name).read_bytes())


def gallery(private, rows):
    content = json.dumps(rows, ensure_ascii=False, separators=(',', ':')).replace('<', r'\u003c')
    title = 'Comparaison privée' if private else 'Captures de Studio'
    return """<!doctype html><html lang="fr"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>PLEIN AXE · Portraits 2.75</title>
<style>
*{box-sizing:border-box}body{margin:0 auto;padding:24px clamp(12px,4vw,60px);max-width:1550px;color:#eff7f0;background:#0a1817;font:16px/1.5 system-ui}
h1{font-size:clamp(22px,4vw,40px);margin:8px 0;letter-spacing:-.04em}header{color:#66efac;letter-spacing:.13em;font-weight:800;font-size:13px}
button,input,select{background:#142c28;border:1px solid #39524c;color:white;border-radius:6px;padding:10px;font:inherit;min-width:0;max-width:100%}button{cursor:pointer}button:disabled{opacity:.42}
button:hover,button[aria-pressed=true]{background:#98ffc3;color:#0b241e}button:focus-visible,a:focus-visible,select:focus-visible,input:focus-visible{outline:3px solid #99ffcc}
nav,section{display:flex;gap:7px;align-items:center;flex-wrap:wrap;margin:15px 0}main{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(290px,100%),1fr));gap:10px}
figure{margin:0}figcaption{font-size:14px;color:#abe0ca;padding:6px 0}article{aspect-ratio:1.2;background:#213632 no-repeat;border-radius:6px}img{width:100%;height:100%;object-fit:contain}
a{color:#97f8bd;text-decoration-thickness:1px;text-underline-offset:4px}small,p{color:#becec7}video{display:block;width:100%;max-width:880px;margin:12px auto}summary{cursor:pointer;padding:12px 0}span{font-variant-numeric:tabular-nums}#id{color:#86eab5}#num{margin-left:auto}#angle{flex-wrap:wrap}
@media(max-width:680px){body{padding:10px}button,input,select{padding:7px;font-size:14px}#num{margin-left:0}main{grid-template-columns:1fr 1fr}figure:first-child:nth-last-child(3){grid-column:span 2;max-width:60%;width:100%;margin:auto}figure:only-child{grid-column:span 2}}
</style>
<header>PLEIN AXE　 /　 2.75</header>
<h1>""" + title + """</h1>
<nav><select id="group" aria-label="Groupe"></select><input id="query" type="search" placeholder="Rechercher" aria-label="Chercher">
<button id="prev" aria-label="Précédent">←</button><button id="next" aria-label="Suivant">→</button><span id="num"></span></nav>
<select id="pick" aria-label="Portrait"></select>
<section id="angle"></section><main></main>
<p id="info"></p><small id="source"></small>
<details><summary>Voir les rotations dans Studio</summary>
<video controls preload="metadata" playsinline src="Rotation1.mp4"></video>
<video controls preload="metadata" playsinline src="Rotation2.mp4"></video></details>
<p>Les 98 portraits sont classés selon le recul initial de la silhouette capillaire. Les gros plans comparent le même emplacement et la même lumière. Chaque vue ouvre la planche originale. Les vues des autres fiches sont prises à plus petite échelle.</p>
<small>La mesure compare la surface commune des cheveux de face à leur surface totale sur la photo et la capture alignées. Un éclairage différent, une coupe rase ou une tresse fine peuvent tromper la détection. Cette valeur ne mesure ni la ressemblance du visage ni l’identité de la personne.</small>
<script>
const data=""" + content + """;
const $=s=>document.querySelector(s), group=$('#group'),pick=$('#pick'),query=$('#query'), main=$('main');
const opts=['98 corrections','Recul en gros plan','Mesure incertaine','Nouvelles références','Photos à retrouver','Joueurs fictifs','Toutes les fiches'];
for(const [i,t] of opts.entries())group.add(new Option(t,i));
let rows=[],n=0,a=0;
function draw(){
 main.replaceChildren();
 const r=rows[n];
 $('#info').textContent='';$('#source').replaceChildren();$('#num').textContent=r?(n+1)+' / '+rows.length:'Aucun résultat';
 $('#prev').disabled=$('#next').disabled=rows.length<2;pick.disabled=!r;pick.selectedIndex=r?n:-1;
 if(!r)return;
 function figure(label,url,photo=false){
 let f=document.createElement('figure'),l=document.createElement('figcaption'),link=document.createElement('a'),box=document.createElement('article');
 l.textContent=label;link.href=url;link.target='_blank';link.rel='noopener';link.setAttribute('aria-label',label);
 if(photo){let im=document.createElement('img');im.alt=label;im.src=url;box.append(im)}
 else {let cols=r.detail?5:15,h=r.detail?3:8;
 box.style.backgroundImage='url("'+url+'")';box.style.backgroundSize=cols*100+'% '+h*100+'%';box.style.backgroundPosition=((r.detail?0:r.slot%3*5)+a)*100/(cols-1)+'% '+Math.floor(r.slot/(r.detail?1:3))*100/(h-1)+'%';box.style.aspectRatio=r.detail?'1.2':'1.06667'}
 link.append(box);f.append(l,link);main.append(f)
 }
 if(r.photo)figure('Photo de référence',r.photo,true);
 if(r.detail)figure('Avant · 2.74','DetailsAvant/'+r.page);
 figure(r.detail?'Après · 2.75':'Studio · 2.75',(r.detail?'Final/':'Recherche/')+r.page);
 $('#info').textContent=r.info;
 if(r.source){let l=document.createElement('a');l.href=r.source;l.textContent='Source';l.target='_blank';l.rel='noreferrer';$('#source').append(l,'　',r.comment||'')}
}
function filter(){let t=query.value.trim().toLocaleLowerCase('fr');let i=+group.value;
 rows=data.filter(r=>(i===6||i===0&&r.detail||r.group===i)&&r.name.toLocaleLowerCase('fr').includes(t));n=0;pick.replaceChildren();
 for(const r of rows)pick.add(new Option(r.name));draw()}
function step(d){if(rows.length){n=(n+d+rows.length)%rows.length;draw()}}
for(const [i,s] of ['Face','Trois quarts','Profil droit','Profil gauche','Dos'].entries()){
 let b=document.createElement('button');b.textContent=s;b.setAttribute('aria-pressed',String(i===0));b.onclick=()=>{a=i;for(let t of $('#angle').children)t.setAttribute('aria-pressed',String(t===b));draw()};$('#angle').append(b)}
$('#prev').onclick=()=>step(-1);$('#next').onclick=()=>step(1);
query.oninput=group.onchange=filter;pick.onchange=()=>{n=pick.selectedIndex;draw()};
document.onkeydown=e=>{if(/INPUT|SELECT/.test(e.target.tagName))return;if(e.key==='ArrowRight')step(1);if(e.key==='ArrowLeft')step(-1)};
filter();
</script></html>"""

def deliver():
    ids = load('ids.json')
    inv = load('Inventaire.json')
    refs = load('references275.json')
    missing = sorted(load('absents.json'), key=lambda k:k[0]!='R')
    check(len(ids)==98 and len(set(ids+missing))==499, 'Effectifs incomplets')
    with (ROOT/'auditFinal/suivi.csv').open(encoding='utf-8-sig') as file:
        scores={r['uid']:r for r in csv.DictReader(file,delimiter=';')}
    check(set(scores)==set(ids),'Contrôles incomplets')
    payload, geometry, views = {}, {}, {}
    seen=set()
    for folder, sequence, step in [('DetailsAvant',ids+['J1004725'],3),('Final',ids+['J1004725'],3),('Recherche',missing,24)]:
        geometry[folder]={}
        for start in range(0,len(sequence),step):
            page = f"{start//step+1:03}.jpg"
            path = folder+'/'+page
            payload[path], batch = sheet(ROOT/path,sequence[start:start+step])
            signature=hashlib.sha256(payload[path]).hexdigest()
            check(signature not in seen, path)
            seen.add(signature)
            for i,row in enumerate(batch):
                views[row[0]]=dict(slot=i,page=page,detail=step==3)
                geometry[folder][row[0]]=[row[4]+row[5],row[6]]
    check(geometry['DetailsAvant']['J1004725']==geometry['Final']['J1004725'],'Témoin modifié')
    for f,group in geometry.items():
        print(f,len(group),[sum(b[i] for k,b in group.items() if k in ids) for i in [0,1]],max(b[0] for b in group.values()))
    for i in [1,2]:
        path=f"Rotation{i}.mp4"
        stream,duration=safe_video((ROOT/path).read_bytes())
        payload[path]=stream
        print(path,duration)
    exported=[]
    private=[]
    for i,uid in enumerate(ids+missing):
        row=inv[uid]
        ref=refs.get(uid)
        source=row.get('sourcePage') or ''
        comment=''
        if uid in scores:
            s=scores[uid]
            kind={'recul_mesure':1,'incertain':2}.get(s['etat'],0)
            if kind==2:
                info='Contour incertain. Vérifier la photo et les cinq angles.'
            else:
                info='Recouvrement capillaire de face en gros plan　'+ ' → '.join(f"{float(s[key])*100:.1f} %".replace('.',',') for key in ('avant','apres'))
            photo=next(p['path'] for p in row['photoDetails'] if p['sha256']==s['photo'])
        elif ref:
            kind=3
            info=ref['quality']+' · Photo retrouvée. Le modèle existant reste à comparer et à ajuster.'
            photo,source,comment=ref['path'],ref['source'],ref['reason']
        elif uid.startswith('R'):
            kind=5
            info='Personnage original de PLEIN AXE. Aucune personne réelle de référence.'
            photo=''
        else:
            kind=4
            info='Recherche encore ouverte. Aucune photo individuelle suffisamment vérifiée.'
            photo=''
        item=dict(name=f'Portrait {i+1:03}',group=kind,info=info,**views[uid])
        exported.append(item)
        if photo:
            check(Path(photo).is_file(),uid)
        private.append({**item,'name':item['name']+' · '+row['name']+' · '+uid+' · '+row['team'],
                        'photo':Path(photo).as_uri() if photo else '', 'source':source,'comment':comment})
    print('Groupes',Counter(r["group"] for r in private))
    (ROOT/'Comparatifs.html').write_text(gallery(True,private),encoding='utf8')
    viewer=gallery(False,exported)
    check('file:///' not in viewer and 'https://' not in viewer and not any(k in viewer for k in ids+missing),'Données privées')
    payload['A-LIRE.html']=viewer.encode('utf8')
    dst=ROOT/'Envoi'
    with ZipFile(ROOT/'Envoi.zip','w',ZIP_STORED) as archive:
        for name,value in payload.items():
            dest=dst/name
            dest.parent.mkdir(parents=True,exist_ok=True)
            dest.write_bytes(value)
            if name.endswith('.mp4'):
                verify_motion(dest)
            archive.writestr(name,value)
    with ZipFile(ROOT/'Envoi.zip') as archive:
        check(archive.testzip() is None and set(archive.namelist())==set(payload),'ZIP incomplet')
        check(set(p.relative_to(dst).as_posix() for p in dst.rglob('*') if p.is_file())==set(payload),'Fichiers résiduels')
    print(len(payload),'fichiers validés')


if __name__=='__main__':
    deliver()
