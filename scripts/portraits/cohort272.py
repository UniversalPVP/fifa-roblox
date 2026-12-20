"""Figer le contrôle avant toute modification des portraits. Aucune photo distribuée."""
from pathlib import Path
import json, csv, random, hashlib
from collections import Counter
ROOT = Path('build/QA272')
REFERENCE = Path('../FIFA prompte/PLEIN-AXE-271-controles.json')
def read(p):
    return Path(p).read_text(encoding="utf-8-sig")
def load(p):
    return json.loads(read(p))
def make():
    refs=load('build/QA269/Inventaire.json')
    flags=load(REFERENCE)['profils']
    assert len(flags)==634 and not set(flags)-set(refs)
    assert Counter(k for v in flags.values() for k in v)==dict(categorie=605,skin=77,beard=37,stache=30,capture=4)
    previous=list(csv.DictReader(read('build/QA271/controle/ecarts.csv').splitlines(), delimiter=';'))
    priority=['J127189','J315253','J182893','J917911','J640428','J459466','J1004725']
    # Previous match or review failures, then largest 2.71 cheek errors under fixed lighting.
    for r in sorted(previous,key=lambda r:-float(r['skin_now'] or -1)):
        if r['stable']=='True' and r['uid'] not in priority:
            priority.append(r['uid'])
        if len(priority)==24:break
    roles=['Titulaire','Remplaçant','Réserve','Jeune','Hors des 26']
    rng=random.Random(271272)
    sample=[]
    for role,n in zip(roles,[8,5,4,4,3]):
        candidates=[u for u in sorted(refs) if refs[u]['best'] and u not in priority+sample
                    and any(t['role']==role for t in refs[u]['teams'])]
        sample+=rng.sample(candidates,n)
    ids=priority+sample
    ids+=sorted(set(refs)-set(ids),key=lambda u:(not refs[u]['best'], -len(flags.get(u,{})),u))
    assert len(ids)==len(set(ids))==3967
    return dict(order=ids,priority=priority,sample=sample,seed=271272,
                controls=hashlib.sha256(REFERENCE.read_bytes()).hexdigest(),
                baseline='520c97c70ed493239a58e72d74b23896b0f95183')
if __name__=='__main__':
    dest=ROOT/'cohorte.json'
    c=make()
    ROOT.mkdir(exist_ok=True,parents=True)
    if dest.exists(): assert load(dest)==c, "Échantillon déjà fixé"
    else: dest.write_text(json.dumps(c,ensure_ascii=False),encoding='utf-8')
    print(c['priority'],c['sample'])
