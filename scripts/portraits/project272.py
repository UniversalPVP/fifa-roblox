"""Orthographic probes of portrait surfaces using the real Luau geometry code."""
import json
import os
from pathlib import Path
import re
import subprocess
import trace272

OUT = Path("build/QA272/Formes")
CLI = ".tools/luau/luau.exe" if os.name == "nt" else "luau"


def geometry(src):
    def replace(old, new):
        nonlocal src
        assert src.count(old) == 1, old
        src = src.replace(old,new)
    replace("local pivot = -require(script.Parent.AthletePose).HeadOffset.Position","local pivot = Vector3.zero")
    # Keep the 52-meridian angles of the real mesh. The vertical fairing
    # depends on neighbours in the same column only. No texture sampling.
    replace("local function fair(g, rows, n, distant)",
            "local probeColumns = {0,6,8,9,10,11,12,13,14,15,16,17,18,19}\nlocal function fair(g, rows, n, distant)")
    replace("for j = 1, n do\n\t\tlocal a = 2 * math.pi * (j - 1) / n",
            "for j, sample in probeColumns do\n\t\tlocal a = 2 * math.pi * sample / n")
    replace("(p - l).Magnitude, (r - p).Magnitude","vector.magnitude(p-l),vector.magnitude(r-p)")
    replace("l:Lerp(r, d1 / (d1 + d2))","l+(r-l)*(d1/(d1+d2))")
    replace("p:Lerp(mid, weight * (if distant then 0.29 else 0.66))","p+(mid-p)*(weight*(if distant then 0.29 else 0.66))")
    replace("edge:Lerp(cheek, h)", "edge+(cheek-edge)*h")
    replace("q:Lerp(raw, blend)", "q+(raw-q)*blend")
    replace("local tone = skin(t, p)\n\t\t\tif distant", "local tone = 1\n\t\t\tif distant")
    replace("return pt, hairline(t, a, y, Color3.new(0.94, 0.93, 0.93):Lerp(tone, blend))", "return pt, tone")
    replace("return table.freeze(G)",Path(__file__).with_suffix(".luau").read_text(encoding="utf-8")+"\nreturn table.freeze(G)")
    return src


def run(label,rev=None,proposal=None,limit=0):
    OUT.mkdir(exist_ok=True,parents=True)
    modules=trace272.sources(rev)
    modules["FootballerFaceGeometry"]=geometry(modules["FootballerFaceGeometry"])
    if proposal:
        # Reproduce the original trial even once the approved proposals have
        # been packed into PortraitReview. Leave bespoke entries untouched.
        if "-- BEGIN PHOTO FITS" in modules["PortraitReview"]:
            modules["PortraitReview"]=modules["PortraitReview"].split("-- BEGIN PHOTO FITS")[0]+"\nreturn table.freeze(corrections)"
        rows = ["["+json.dumps(uid)+"]={"+",".join(k+"="+str(v) for k,v in patch.items())+"}" for uid,patch in proposal.items()]
        modules["PortraitReview"]=("local raw=(function()\n"+modules["PortraitReview"]+"\nend)()\n"
            "local all=table.clone(raw)\nlocal changes={"+",\n".join(rows)+"}\n"
            "for uid,row in changes do local entry=table.clone(all[uid] or {}) "
            "assert(not entry.shape,uid) entry.shape=row all[uid]=entry end return table.freeze(all)")
    factor=re.search(r"local factor = ([0-9.]+)",modules["FootballerFace"])[1]
    script=trace272.bridge(modules).split("local run=(function()")[0]
    script += f"\nlocal factor = {factor}\nlocal limit = {limit}\n"
    script += """
local s = script.Parent
local ids = {}
for uid in s.ClubPortraits.catalogue() do table.insert(ids,uid) end
table.sort(ids)
for i,uid in ids do
    if limit>0 and i>limit then break end
    trace.reset()
    local look = s.ClubPortraits.get(uid)
    local t = s.FootballerFaceGeometry.clubHead(0,look.morph,look)
    emit({uid=uid, shape=s.PortraitRoster.shape(uid), manual=s.PortraitReview and s.PortraitReview[uid] and true,
        measures=s.FootballerFaceGeometry.project272(t,factor)})
end
"""
    out = OUT/(label+".jsonl")
    code = out.with_suffix(".luau")
    code.write_text(script,encoding="utf-8")
    with out.with_suffix(".tmp").open("wb") as stream:
        subprocess.run([CLI,str(code)],stdout=stream,check=True)
    out.with_suffix(".tmp").replace(out)
    return read(label)


def read(label):
    with (OUT/(label+".jsonl")).open(encoding="utf-8") as f:
        return {r['uid']:r for r in map(json.loads,f)}


if __name__=="__main__":
    print(len(run("original",trace272.BASE)))
