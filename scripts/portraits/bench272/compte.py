from pathlib import Path
import collections, json, statistics, sys, hashlib
base=Path("build/QA272/cheveux")
rows={}
errors=[]
tags=sys.argv[1:] or ['integral']
for tag in tags:
 for path in base.glob(tag+'[0-9].tsv'):
    for line in path.read_text().splitlines():
        c=line.split('\t')
        if c[0]=='FAIL':
            errors.append(line)
            continue
        if len(c)!=17: continue
        uid,cat,style,cut,mode=c[:5]
        try: q=dict(zip(('verts','hair','head','uv','headms','hairms','minY','maxY','radius','minZ','maxZ','long'), map(float,c[5:])))
        except ValueError: continue
        q.update(uid=uid,cat=cat,style=style,cut=cut,mode=mode)
        rows[(uid,mode)]=q
duos=[]
anomalies=[]
for uid,mode in rows:
    if mode=='near' and (uid,'far') in rows:
        a,b=rows[uid,'near'],rows[uid,'far']
        x=dict(uid=uid,cat=a['cat'],style=a['style'],cut=a['cut'],near=int(a['hair']),far=int(b['hair']))
        x['uv']=int(a['uv'])
        for key in ('minY','maxY','radius','minZ','maxZ'):
            x[key]=a[key]
            x['delta'+key]=round(a[key]-b[key],4)
        duos.append(x)
        if not (a['hair']<=19750 and b['hair']<=19750 and a['hair']>0 and b['hair']>0):
            anomalies.append(('triangles',x))
        if a['uv'] and a['uv']!=3*a['hair']: anomalies.append(('uv',x))
summary={'methods':'Luau CLI -O2 --codegen, isolated simulated require/Color3/Vector/Random/AthletePose, actual club heads, GarmentMesh and hair.build. Hair/Head counts without separate face features/skin or additional accessories. Slow mock tables. Not Studio, no GPU timings and no FPS.','tags':tags,'tests':len(rows),'both':len(duos),'errors':errors,'alerts':anomalies}
def stats(values):
    values=sorted(values)
    return dict(min=values[0],median=statistics.median(values),p95=values[round((len(values)-1)*.95)],max=values[-1])
for mode in ('near','far'):
    r=[a for (u,m),a in rows.items() if m==mode]
    summary[mode]={field:stats([x[field] for x in r]) for field in ('verts','hair','head','uv','headms','hairms')}
    summary[mode]['uv_sum']=sum(int(x['uv']) for x in r)
    summary[mode]['tri_sum']=sum(int(x['hair']) for x in r)
summary['by_family']={cat:{'count':len(d:= [x for x in duos if x['cat']==cat]), 'close':stats([x['near'] for x in d]), 'distant':stats([x['far'] for x in d]),'peakHeightChange':max(abs(x['deltamaxY']) for x in d)} for cat in sorted(set(r['cat'] for r in duos))}
summary['largest_lod_changes']={key:sorted(duos,key=lambda x:abs(x[key]),reverse=True)[:12] for key in ('deltamaxY','deltaminY','deltaradius','deltaminZ','deltamaxZ')}
summary['largest_hair_budgets']=sorted(duos,key=lambda x:x['far'],reverse=True)[:10]
summary['changed']=[f for row in (base/(tags[-1]+'.sha256')).read_text().splitlines() if row for f,sha in [row.split(' ')] if hashlib.sha256(Path('src/shared/'+f+'.luau').read_text(encoding='utf-8-sig').encode()).hexdigest()!=sha]
(base/'controleGeometries.json').write_text(json.dumps(summary,ensure_ascii=False,indent=2),encoding='utf-8')
(base/'dimensions.json').write_text(json.dumps(sorted(duos,key=lambda x:x['uid']),ensure_ascii=False),encoding='utf-8')
print('pairs',len(duos),'errors',len(errors),'alerts',len(anomalies),'changed',summary['changed'])
for mode in ('near','far'):print(mode,summary[mode]['hair'],summary[mode]['uv_sum'])
for k,li in summary['largest_lod_changes'].items():print(k,[(x['uid'],x['cat'],x[k]) for x in li[:3]])
print('most distant',[(x['uid'],x['cat'],x['far']) for x in summary['largest_hair_budgets'][:3]])
if anomalies or errors or summary['changed'] or 2*len(duos)!=len(rows):
    raise SystemExit(1)
