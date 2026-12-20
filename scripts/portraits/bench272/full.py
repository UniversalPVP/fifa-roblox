"""Batch geometry check from the repository root, after trace272.py.

Run full.py 3 3967 finale then compte.py finale. The Luau CLI harness
substitutes vector, RNG and color operations and cannot test Studio rendering.
"""
from pathlib import Path
import subprocess as sp,re,time,sys,hashlib
out=Path('build/QA272/cheveux')
out.mkdir(parents=True,exist_ok=True)
fixtures=Path(__file__).parent
root=Path('src/shared')
pre=(fixtures/'start.luau').read_text(encoding='utf-8-sig')
trace=(out.parent/'Trace/apres.luau').read_text(encoding='utf-8-sig')
pre+='\n'+trace[trace.index('function Color3.fromHex'):trace.index('function Color3:Lerp')]
pre+='\nP.AthletePose={HeadOffset={Position=v.new(0,.269,-.065)}}\nP.PortraitData={} P.RosterData={}\n'
modules=re.findall('^script.Parent(.+?)=\\(function\\(\\)',trace,re.M)
modules+=['["'+m+'"]' for m in 'GarmentMesh ScalpBlend HairFibres CroppedWaves HairSections HairFlow PortraitHair HairMotion FootballerHair'.split()]
digests={}
for m in modules:
    key='/'.join(re.findall('"([^"]+)"',m))
    path=root/(key+'.luau')
    data=path.read_text(encoding='utf-8-sig')
    digests[key]=hashlib.sha256(data.encode()).hexdigest()
    pre+='\nP'+m+'=(function()\n'+data+'\nend)()\n'
pre+='\n'+trace[trace.index('local function colour(look)'):trace.index('local run=(function()')]
pre+='\n'+(fixtures/'fulltail.luau').read_text(encoding='utf-8-sig')
n=int(sys.argv[1]) if len(sys.argv)>1 else 1
batch=int(sys.argv[2]) if len(sys.argv)>2 else 16
tag=sys.argv[3] if len(sys.argv)>3 else 'smoke'
assert 1<=n<=10 and batch>0 and re.fullmatch('[a-zA-Z0-9_-]+',tag)
assert all(re.fullmatch(r'[JS]\d+(-\d+)?',uid) for uid in sys.argv[4:])
if len(sys.argv)>4:
    pre=pre.replace('local all,assignments=P.ClubPortraits.catalogue()','local all,assignments=P.ClubPortraits.catalogue() all={} for _,uid in {"'+'","'.join(sys.argv[4:])+'"} do all[uid]=true end')
bench=out/(tag+'.luau')
bench.write_text(pre,encoding='utf-8')
(out/(tag+'.sha256')).write_text('\n'.join(k+' '+v for k,v in digests.items()))
start=time.monotonic()
procs=[]
failed=False
for i in range(n):
    dest=out/(tag+str(i)+'.tsv')
    f=dest.open('w')
    proc=sp.Popen(['.tools/luau/luau.exe','-O2','--codegen',str(bench),'-a',str(i),str(n),str(batch)],stdout=f,stderr=sp.STDOUT,creationflags=sp.CREATE_NO_WINDOW|sp.IDLE_PRIORITY_CLASS)
    procs.append((proc,f,dest))
for p,f,dest in procs:
    code=p.wait()
    f.close()
    lines=dest.read_text(encoding='utf-8',errors='replace').splitlines()
    failed |= code != 0 or any(s.startswith("FAIL") for s in lines)
    print(dest,code,len(lines),len([s for s in lines if s.startswith('FAIL')]),round(time.monotonic()-start,1),str(lines[:2])[:320])
sys.exit(int(failed))
