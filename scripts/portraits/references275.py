from pathlib import Path
import json, csv, hashlib, collections
from PIL import Image
q=Path('build/QA275')
old=json.loads(Path('build/QA269/Inventaire.json').read_bytes())
ids=json.loads((q/'ids.json').read_text())
missing=json.loads((q/'absents.json').read_text())
# Keep original roster IDs, including homonyms. A name match alone is insufficient.
new={}
attempts={}
for group in ('SEN','MAR','AUT','Annexes'):
 p=q/group
 if not (p/'index.json').exists():continue
 data=json.loads((p/'index.json').read_bytes())
 assert not new.keys()&data.keys()
 new.update(data)
 if (p/'tentatives.json').exists():attempts.update(json.loads((p/'tentatives.json').read_bytes()))
assert set(missing)=={k for k in old if not old[k]["best"]}
assert set(new)<=set(attempts)=={k for k in missing if k.startswith('J')}
known={p['sha256']:k for k,v in old.items() for p in v['photoDetails']}
for k in attempts:
 if k not in new:
  for code,v in old.items():
   if v['best'] and (v['fullName']==old[k]['fullName'] or v['name']==old[k]['name']):print('même nom',k,code,v['name'])
out=q/'References'
out.mkdir(exist_ok=True)
colors={'J1370739','J1059538','J1334368','J1592831','J1146982'}
distant=set("J1477909 J1496181 J1459497 J1516391 J1496534 J1615162 J1626074 J1433086 J1206870 J1478488 J1302563 J1615889 J1496456 J1496455 J1631940 J1294215 J738411 J1548158 J1303540 J1144824 J1303085 J1021171 J1362526 J1584195".split())
with (q/'Sources.csv').open('w',newline='',encoding='utf-8-sig') as file:
 w=csv.writer(file,delimiter=';')
 w.writerow(['Identifiant','Nom','Club de référence','Statut','Fichier','Source','URL photo','Vérification','Largeur','Hauteur','SHA256'])
 for k in missing:
  v=old[k]
  club=v["referenceTeams"][0]["reference"] if v["referenceTeams"] else v["team"]
  if k not in new:
   w.writerow([k,v['name'],club,'Fictif' if k.startswith('R') else 'Non confirmé','',v.get('sourcePage',''),'','','','',''])
   continue
  img=new[k];src=Path(img['path'])
  b=src.read_bytes()
  h=hashlib.sha256(b).hexdigest()
  if h in known:print("doublon",k,known[h])
  known[h]=k
  with Image.open(src) as im:
   im.load()
   ext={'JPEG':'jpg','PNG':'png','WEBP':'webp','AVIF':'avif'}[im.format];width,height=im.size
  dest=out/(k+'.'+ext)
  if not dest.exists():dest.write_bytes(b)
  assert dest.read_bytes()==b and img["reason"] and img["url"] and img["source"]
  quality='Couleur non fiable' if k in colors else 'Cadrage éloigné' if k in distant else 'Détail limité' if img.get('quality')=='limited' or min(width,height)<100 else 'Référence'
  img.update(path=str(dest.resolve()),sha256=h,width=width,height=height,quality=quality)
  v["best"]=str(dest.resolve())
  v["reference275"]=dict(img)
  v['photos']=list(v['photos'])+[v["best"]]
  v['visual']='Nouvelle référence · adaptation non vérifiée'
  v['photoDetails']=list(v['photoDetails'])+[dict(id=k,path=v['best'],sha256=h,source=img['source'],
     url=img['url'],quality=None,tag=quality,size=[width,height],origin="Recherche 2.75",fitted=False,
     reason=img['reason'],contrast=None)]
  w.writerow([k,v['name'],club,quality,dest.as_posix(),img['source'],img['url'],img['reason'],width,height,h])
for file,obj in [('Inventaire',old),('references275',new),('recherches',attempts)]:
 (q/(file+'.json')).write_text(json.dumps(obj,ensure_ascii=False),encoding='utf8')
print(collections.Counter(v['quality'] for v in new.values()),len(old),sum(bool(v['best']) for v in old.values()))
