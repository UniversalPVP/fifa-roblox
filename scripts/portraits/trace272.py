"""Reproduce the 2.71 field collisions and test overrides in the live Luau code.

Run from the root with Python 3 and the Luau CLI:
    python scripts/portraits/trace272.py --control <private JSON path>

The local JSONL journals and CSV under build/QA272/Trace contain no photos.
This tests the inputs of the renderer, not the appearance in Studio.
"""
import argparse
import csv
import io
import json
import os
from pathlib import Path
import re
import subprocess
import zipfile
from collections import Counter


ROOT = Path("build/QA272/Trace")
MODULES = """
PlayerDesign PortraitReview PortraitStudy PortraitFinish PortraitFit PortraitEdits
PortraitFeatures PortraitFront HairMeasures HairClubs HairProfiles
PortraitStudyClubs PortraitFinishClubs PortraitOriginals PortraitRoster
MbappeSculpt SquadSculpt ClubPortraits PortraitContours FootballerFaceGeometry
""".split()
FIELDS = "skin hair cut category grade beard stache".split()


def pigment_alerts(rows):
    """Keep dyed hair possible. Flag cold casts for photo review, never recolour in a shader."""
    out = {}
    for record in rows:
        uid = record["uid"]
        final = record["final"]
        fit = final.get("fitHair") or {}
        for field, value in (("hair", final.get("hair")), ("tint", fit.get("tint")), ("lights", fit.get("lights"))):
            if not value:
                continue
            red, green, blue = bytes.fromhex(value)
            if blue > red + 4 or (blue > green + 5 and red > green + 6) or green > red + 7:
                out.setdefault(uid, {})[field] = value
    return out
BASE = "520c97c70ed493239a58e72d74b23896b0f95183"


def sources(revision):
    if revision:
        archive = subprocess.check_output(["git", "archive", "--format=zip", revision, "src/shared"])
        with zipfile.ZipFile(io.BytesIO(archive)) as files:
            return {key[11:-5]: files.read(key).decode("utf-8-sig").replace("\r\n", "\n")
                    for key in files.namelist() if key.endswith(".luau")}
    here = Path("src/shared")
    return {f.relative_to(here).as_posix()[:-5]: f.read_text(encoding="utf-8-sig")
            for f in here.rglob("*.luau")}


# Luau CLI has vector math but not Roblox Color3 or the Studio data model.
PRELUDE = r"""
local Vector2={new=function(a,b)return vector.create(a,b,0) end}
local Vector3={new=vector.create,zero=vector.create(0,0,0)}
local Color3={}
function Color3.new(r,g,b) return setmetatable({R=r,G=g,B=b},{__index=Color3}) end
function Color3.fromRGB(r,g,b) return Color3.new(r/255,g/255,b/255) end
function Color3.fromHex(h)
    assert(type(h)=="string" and string.match(h,"^%x%x%x%x%x%x$"), tostring(h))
    return Color3.fromRGB(tonumber(h:sub(1,2),16),tonumber(h:sub(3,4),16),tonumber(h:sub(5,6),16))
end
function Color3:ToHex() return string.format("%02X%02X%02X",math.round(self.R*255),math.round(self.G*255),math.round(self.B*255)) end
function Color3:Lerp(c,t) return Color3.new(self.R*(1-t)+c.R*t,self.G*(1-t)+c.G*t,self.B*(1-t)+c.B*t) end
local script={Parent={RosterData={},PortraitData={}}}
local function require(v) return assert(v) end
local trace={}
function trace.reset() trace.steps={} end
function trace.step(label,skin,hair,cut,d)
    trace.steps[label]={skin=skin,hair=hair,cut=cut,beard=d.beard,stache=d.stache}
    if label=="raw" then trace.steps.raw.morph=table.clone(d) end
end
local function quote(v)
    return '"'..string.gsub(tostring(v), '[%c"\\]', function(c)
        return string.format("\\u%04x", string.byte(c))
    end)..'"'
end
local function serialize(v)
    if type(v)=="string" then return quote(v) end
    if type(v)=="vector" then return "["..v.X..","..v.Y..","..v.Z.."]" end
    if type(v)~="table" then return tostring(v) end
    if v.ToHex then return quote(v:ToHex()) end
    local data={}
    -- Sparse numeric channel maps must stay maps. The Luau length operator
    -- can stop at an early hole, silently dropping later face corrections.
    local dense = #v > 0
    local count = 0
    for k in v do
        count += 1
        if type(k) ~= "number" or k < 1 or k > #v or k % 1 ~= 0 then dense = false break end
    end
    if dense and count == #v then
        for i=1,#v do data[i]=serialize(v[i]) end
        return "["..table.concat(data,",").."]"
    end
    for k,item in v do table.insert(data,quote(k)..":"..serialize(item)) end
    return "{"..table.concat(data,",").."}"
end
local function emit(row) print(serialize(row)) end
"""


def instrument(src):
    """Insert observers in a throwaway CLI copy. Stop if source anchors move."""
    for label, anchor in (("raw", "local fit = fits[uid]"), ("fit", "local patch = edits[uid]"),
                          ("edits", "local study = roster.study(uid)"),
                          ("study", "local fitHair = profiles.get(uid)")):
        if src.count(anchor) != 1:
            raise ValueError(f"Update ClubPortraits probe at {anchor}")
        src = src.replace(anchor, f'trace.step("{label}",skin,hair,cut,d)\n\t' + anchor)
    return src


def bridge(modules):
    """Run the actual morph, contour, fitted groom and colour pipeline."""
    blocks = [PRELUDE]
    pages = sorted(k for k in modules if k.startswith(("RosterData/", "PortraitData/")))
    for key in pages + MODULES:
        if key == "PortraitReview" and key not in modules:
            continue
        src = modules[key]
        if key == "ClubPortraits":
            src = instrument(src)
        if key == "HairProfiles":
            src = src.replace("return table.freeze(Profiles)",
                              "trace.tailoring,trace.custom=tailoring,custom\nreturn table.freeze(Profiles)")
        target = "script.Parent" + "".join(f'["{part}"]' for part in key.split("/"))
        blocks.extend([f"{target}=(function()", src, "end)()"])
    # Match the material input of FootballerModel.new for a regular club
    # portrait, before any lighting, shader or texture sampling.
    model = modules["FootballerModel"]
    tint = re.search(r"local t = \(morph\.tone.*?\n\tend", model, re.S)
    finish = re.search(r"local tone = actor\.skin.*?\n\tend", model, re.S)
    if not tint or not finish:
        raise ValueError("Check skin processing in FootballerModel")
    blocks.extend(["local function colour(look)", "local morph,actor=look.morph,{skin=look.skin}",
                   "do", tint[0], "do", finish[0], "return actor.skin end",
                   "local run=(function()", Path(__file__).with_suffix(".luau").read_text(encoding="utf-8"),
                   "end)()", "run(script.Parent, trace, colour, emit)"])
    return "\n".join(blocks)


def evaluate(lua, modules, label):
    code = ROOT / f"{label}.luau"
    code.write_text(bridge(modules), encoding="utf-8")
    result = ROOT / f"{label}.jsonl"
    tmp = result.with_suffix(".tmp")
    with tmp.open("wb") as stream:
        subprocess.run([lua, str(code)], stdout=stream, check=True)
    os.replace(tmp, result)
    return result


def differences(item):
    fields = {}
    source, club = item.get("hairMeasures"), item.get("hairClubs")
    if source and club and source[0] != club["category"]:
        fields["categorie"] = [source[0], club["category"]]
    for key in ("skin", "beard", "stache"):
        a = item.get("edits", {}).get(key)
        b = item.get("studyClubs", {}).get(key)
        if a is not None and b is not None and a != b:
            fields[key] = [a, b]
    return fields


def verify(control, diffs, counts):
    doc = json.loads(control.read_text(encoding="utf-8-sig"))
    expected = {uid: {k: v for k, v in row.items() if k != "capture"} for uid, row in doc["profils"].items()}
    extra = {uid: expected.get(uid) for uid in expected.keys() | diffs.keys() if expected.get(uid, {}) != diffs.get(uid, {})}
    if extra:
        raise ValueError(f"{len(extra)} controls disagree, e.g. {list(extra.items())[:5]}")
    assert counts["hairMeasures"] == doc["comptage"]["fiches_HairMeasures"]
    assert counts["hairCommon"] == doc["comptage"]["fiches_HairClubs_comparees"]
    return len(expected)


def summarize(before, after, control):
    counts = Counter()
    tally = Counter()
    diff = {}
    changed = {}
    fields = ["uid", "affectations", "ecarts271", "revue", "changements"]
    fields += [f"{label}_{key}" for label in ("avant", "apres") for key in FIELDS + ["skinKit"]]
    with (ROOT / "comparaison.csv").open("w", encoding="utf-8-sig", newline="") as out, \
            before.open(encoding="utf-8") as file1, after.open(encoding="utf-8") as file2:
        writer = csv.DictWriter(out, fields, delimiter=";")
        writer.writeheader()
        for line1, line2 in zip(file1, file2, strict=True):
            old, new = json.loads(line1), json.loads(line2)
            uid = old["uid"]
            assert uid == new["uid"] and old.get("slots") == new.get("slots")
            counts["uids"] += 1
            counts["affectations"] += len(new.get("slots", []))
            counts["hairMeasures"] += int("hairMeasures" in old)
            counts["hairCommon"] += int("hairMeasures" in old and "hairClubs" in old)
            counts["review"] += int("review" in new)
            problems = differences(old)
            if problems:
                diff[uid] = problems
                tally.update(problems.keys())
            prev, curr = old["final"], new["final"]
            changes = sorted(k for k in prev.keys() | curr.keys() if prev.get(k) != curr.get(k))
            if changes:
                changed[uid] = changes
            for field in ("skin","hair","cut","category","grade","beard","stache","fitHair"):
                counts["total_"+field]+=int(field in changes)
            if uid == "J1004725":
                assert not changes, changes
            for field in problems:
                key = "category" if field == "categorie" else field
                counts[f"{key}_changed"] += int(key in changes)
            row = dict(uid=uid, affectations=len(new.get("slots", [])), ecarts271=" ".join(problems),
                       revue=int("review" in new), changements=" ".join(changes))
            for label, values in (("avant", prev), ("apres", curr)):
                for key in FIELDS + ["skinKit"]:
                    row[f"{label}_{key}"] = values.get(key)
            writer.writerow(row)
    assert counts["uids"] == 3967 and counts["affectations"] == 3744
    counts["changed"] = len(changed)
    counts["distinctConflicts"] = len(diff)
    if control:
        counts["matchedControl"] = verify(control, diff, counts)
    casts = {}
    for source, label in ((before, "avant"), (after, "apres")):
        with source.open(encoding="utf-8") as lines:
            casts[label] = pigment_alerts(map(json.loads, lines))
        counts["dominantes_" + label] = len(casts[label])
    for label, data in [("teintes", casts), ("ecarts", diff), ("modifications", changed), ("bilan", {**counts, **tally})]:
        (ROOT / f"{label}.json").write_text(json.dumps(data, indent=2, ensure_ascii=False), encoding="utf-8")
    print(json.dumps({**counts, **tally}, indent=2))


def compatibility(lua,before,after,modules):
    """Run a third time with an empty review in a throwaway copy of the modules."""
    clean=dict(modules)
    clean["PortraitReview"]="return table.freeze({})"
    fallback=evaluate(lua,clean,"heritage")
    counts=Counter()
    errors={}
    with before.open(encoding="utf-8") as a,fallback.open(encoding="utf-8") as b,after.open(encoding="utf-8") as c:
        for i,j,k in zip(map(json.loads,a),map(json.loads,b),map(json.loads,c),strict=True):
            uid=i["uid"]
            assert uid==j["uid"]==k["uid"] and i.get("slots")==j.get("slots")==k.get("slots")
            assert "review" not in j
            counts["uids"]+=1
            if "study" not in i:
                counts["sans_etude_271"]+=1
                counts["sans_etude_271_avec_retouches"]+=int("review" in k)
                counts["sans_etude_271_avec_nouvelle_etude"]+=int("study" in k)
            if "review" not in k:
                counts["sans_retouches"]+=1
                if j["final"]!=k["final"]:
                    errors.setdefault(uid,[]).append("fuite")
            if i["final"]!=j["final"] or i["stages"]!=j["stages"]:
                errors.setdefault(uid,[]).append("héritage")
            for kind in ("shape","study"):
                if kind not in k.get("review",{}) and (kind=="shape" or "review" not in k):
                    if j.get(kind)!=k.get(kind):
                        errors.setdefault(uid,[]).append(kind)
            study=k.get("study")
            # level and arch have explicit zero defaults in portraitBrow.
            if study and any(study.get(key) is None for key in
                             ("iris","ink","whisker","beard","stache","weight","rouge")):
                errors.setdefault(uid,[]).append("étude incomplète")
    detail={**counts,"erreurs":errors}
    (ROOT/"compatibilite.json").write_text(json.dumps(detail,ensure_ascii=False,indent=2),encoding="utf-8")
    print(dict(counts), "erreurs",len(errors))
    assert not errors, list(errors.items())[:5]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--control", type=Path, help="Local PLEIN-AXE-271-controles.json")
    parser.add_argument("--luau", default=".tools/luau/luau.exe" if os.name == "nt" else "luau")
    parser.add_argument("--baseline-only", action="store_true")
    parser.add_argument("--compatibility",action="store_true",help="Also run all UIDs without PortraitReview")
    args = parser.parse_args()
    ROOT.mkdir(exist_ok=True, parents=True)
    before = evaluate(args.luau, sources(BASE), "avant")
    active=sources(None)
    after = before if args.baseline_only else evaluate(args.luau, active, "apres")
    summarize(before, after, args.control)
    if args.compatibility and not args.baseline_only:
        compatibility(args.luau,before,after,active)
