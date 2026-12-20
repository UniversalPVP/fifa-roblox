"""Fit cranial contours and fibre direction from the private, registered photo set.

Run after trace272, skin272 and shapecheck272. The checked-in Luau file works
offline. Only scalars and artistic decisions belong in the game project.
"""
from pathlib import Path
import hashlib
import json
import re
from collections import Counter

import cv2 as cv
import numpy as np

W = Path("build/QA272")
SOURCE = Path("src/shared/PortraitReview.luau")
MANUAL = Path("scripts/portraits/retouches272.json")
MARK = "-- BEGIN PHOTO FITS"
CHANNELS = "stretch eye span ala mouth noseY mouthY cheek jaw chin tip upperLip lowerLip aperture tilt lipTilt".split()
KEEP = {"category", "cut", "hair", "grade", "groom", "study", "form", "skin"}
PILOT = "J1004725"


def read(path):
    return json.loads(Path(path).read_bytes())


def medium(x):
    return float(np.clip(x, -1, 1))


def contour(uid, record, audit):
    if not record["best"]:
        return "absent"
    # The normalized crop is only valid for the exact source portrait.
    best = next((p for p in audit["photos"] if p["path"] == audit["best"]), None)
    if not best or not any(p["sha256"] == best["sha256"] and p["path"] == record["best"]
                           for p in record["photoDetails"]):
        return "source"
    if hashlib.sha256(Path(record["best"]).read_bytes()).hexdigest() != best["sha256"]:
        return "changed"
    if not best.get("width") or best.get("yaw") is None:
        return "pose"
    q = min(1., best["width"] / 108., (32 - abs(best["yaw"])) / 20.)
    if q < .26:
        return "pose"
    base = Path("build/QA263/audit")
    old = read_original.get(uid)
    if not old or not any(p.get("sha256") == best["sha256"] and p["path"] == old["best"] for p in old["photos"]):
        return "crop"
    if not (base/"mask"/(uid+".png")).is_file() or not (base/"crop"/(uid+".jpg")).is_file():
        return "crop"
    m = cv.imread(str(base/"mask"/(uid+".png")), 0)
    gray = cv.imread(str(base/"crop"/(uid+".jpg")), 0)
    assert m.shape == gray.shape == (300, 256)
    _, labels, stats, _ = cv.connectedComponentsWithStats(np.uint8(m == 1), 8)
    ids = np.unique(labels[27:111, 54:202])
    hair = np.isin(labels, ids[(ids > 0) & (stats[ids, 4] > 45)])
    if hair[:125].sum() < 260:
        return "sparse"
    # Lower border of the foreground, in five bands. Reject clipped edges
    # and empty columns instead of mistaking them for an elevated temple.
    root = hair[25:121, 72:184]
    tips = 120 - root[::-1].argmax(0)
    valid = (tips > 45) & (tips < 120) & (root.sum(0) >= 5)
    if valid.sum() < 32:
        return "line"
    v = np.interp(np.arange(112), np.where(valid)[0], tips[valid])
    sm = cv.GaussianBlur(v[None], (13, 1), 2.4)[0]
    rough = medium((np.percentile(abs(sm[valid] - v[valid]), 83) - 1.05) / 1.55)
    bend = []
    for left, right in ((2, 26), (42, 70), (86, 110)):
        visible = valid[left:right]
        y = sm[left:right][visible]
        bend.append(medium((84 - np.median(y)) / 22) if len(y) >= 10 else 0.)
    # Fade bandwidth is read from the side silhouette, not the skin tone.
    def flank(region):
        band = region[78:151, 34:81].sum(1).astype(float)
        width = np.percentile(band[:39], 80)
        if width < 7:
            return 0.
        band = cv.GaussianBlur(band[None], (9, 1), 1.75)[0] / width
        return medium((np.count_nonzero((band > .11) & (band < .84)) - 14) / 15)
    fade = .5 * (flank(hair) + flank(hair[:, ::-1]))
    # Structure tensor on eroded interior. Remove shadows and highlights at
    # the silhouette. Off-diagonal energy estimates the horizontal sweep.
    interior = cv.erode(hair.astype("uint8"), np.ones((7, 7), np.uint8))[:106, 59:197] > 0
    patch = gray[:106, 59:197].astype("float32")
    patch -= cv.GaussianBlur(patch, (15, 15), 3)
    dx, dy = [cv.Sobel(patch, cv.CV_32F, i, 1-i, ksize=3)[interior] for i in [1, 0]]
    flow = 0.
    if len(dx) > 85:
        energy = dx*dx + dy*dy
        use = (energy > 80) & (energy < np.percentile(energy, 96))
        if use.sum() > 57:
            flow = medium(-3.8 * (dx[use] * dy[use]).sum() / energy[use].sum())
    # Forehead-to-crown height measured independently of the fringe.
    core = hair[:104, 93:163]
    top = core.argmax(0)
    visible = top[(top > 5) & (top < 76)]
    height = medium((38 - np.median(visible)) / 21) if len(visible) > 34 else 0.
    return [int(round(float(q*x)*50)) for x in [rough, flow, fade, *bend, height]]


def lua(v, key=""):
    if isinstance(v, dict):
        return "{" + ",".join(k+"="+lua(x, k) for k,x in sorted(v.items())) + "}"
    if isinstance(v, list):
        assert len(v) in (2, 3) and all(type(x) in (int, float) for x in v)
        return "Vector%d.new(%s)" % (len(v), ",".join(map(str, v)))
    if key == "lights":
        return 'Color3.fromHex("'+v+'")'
    if isinstance(v, str):
        assert re.fullmatch(r"[a-zA-Z0-9]+", v), v
    return json.dumps(v, allow_nan=False)


def generate():
    prior = SOURCE.read_text("utf8").split(MARK)[0].split("return table.freeze(corrections)")[0].rstrip()
    sculptures = prior.partition("local sections = {")[0]
    # Hair sections layer onto measured faces. Only the original full
    # sculptures skip automatic contour measurements.
    authored = set(re.findall(r'(?:^|\n)\s*(?:\["|)([SJ]\d+(?:-\d+)?)(?:"\]|)\s*=\s*\{', sculptures))
    assert len(authored) >= 8 and PILOT not in authored
    inventory = read("build/QA269/Inventaire.json")
    audit = read("build/QA263/photo_audit.json")
    trace = {r["uid"]: r["final"] for r in map(json.loads,(W/"Trace/avant.jsonl").open(encoding="utf8"))}
    assert set(inventory) == set(trace) and len(trace) == 3967
    fitting = read(W/"Formes/propositions.json")
    hand = read(MANUAL) if MANUAL.exists() else {}
    for uid, skin in read(W/"Peau/propositions.json").items():
        hand.setdefault(uid, {})["skin"] = skin
    for f in sorted((W/"Peau").glob("physionomies*.json")):
        for uid, entry in read(f).items():
            if uid in authored or uid == PILOT or entry.get("preserve"):
                continue
            patch = {k:v for k,v in entry.items() if k in KEEP}
            if patch:
                hand.setdefault(uid, {}).update(patch)
    for uid, patch in read("scripts/portraits/finitions272.json").items():
        row = hand.setdefault(uid, {})
        for key, value in patch.items():
            if key in {"study", "form"}:
                row.setdefault(key, {}).update(value)
            else:
                row[key] = value
        if "study" in row:
            row["study"].update(row.get("form", {}))
    assert not set(hand).intersection(authored | {PILOT})
    for uid, entry in hand.items():
        base = trace[uid]
        assert inventory[uid]["best"], uid
        if "study" in entry:
            study = entry["study"]
            if "skin" in entry:
                study["skin"] = entry["skin"]
            if not base.get("study"):
                for key in ["skin", "iris", "ink", "whisker", "beard", "stache"]:
                    study.setdefault(key, base.get(key))
                for k,v in dict(weight=95, arch=2, level=0, rouge=0).items():
                    study.setdefault(k,v)
                assert None not in study.values(), (uid, study)
    MANUAL.write_text(json.dumps(hand,sort_keys=True,indent=2)+"\n","utf8")
    lines = [prior, MARK, "-- Generated by scripts/portraits/review272.py. Do not edit below this line.",
             "-- stylua: ignore", "local hand = {"]
    for uid, row in sorted(hand.items()):
        lines.append('\t["'+uid+'"]='+lua(row)+',')
    lines += ["}", "-- stylua: ignore", "local packed = {"]
    statuses, report = Counter(), {}
    for uid, r in sorted(inventory.items()):
        if uid == PILOT or uid in authored:
            report[uid] = "control" if uid == PILOT else "sculpt"
            continue
        if not r["best"]:
            report[uid] = "absent"
            continue
        current = trace[uid].get("fitHair") or {}
        edit = hand.get(uid,{})
        family = edit.get("category", current.get("category"))
        fit = "manual" if not family or family=="0" or current.get("direct") or edit.get("groom",{}).get("growth") else contour(uid,r,audit[uid])
        state = "measured" if isinstance(fit, list) else fit
        report[uid] = state
        shape = fitting.get(uid, {})
        if not shape and state!="measured":
            continue
        assert set(shape) <= set(CHANNELS)
        coords = [shape.get(k) for k in CHANNELS]
        if state=="measured":
            coords += fit
        assert all(x is None or type(x) is int and -126<=x<=126 for x in coords)
        code = "".join("ff" if x is None else "%02x"%(x+127) for x in coords)
        lines.append('\t["'+uid+'"]="'+code+'",')
        statuses["face"] += bool(shape)
    lines += ["}", RUNTIME]
    SOURCE.write_text("\n".join(lines), "utf8")
    (W/"fit272.json").write_text(json.dumps(report,indent=2),"utf8")
    print("Sculpt",len(authored),"Additional decisions",len(hand),"Shapes",statuses["face"],Counter(report.values()))


RUNTIME = '''-- Only decode a portrait when requested. A slot in a second team uses the
-- same immutable review. 16 optional contour channels and 7 scalp readings.
local cache = {}
local function unpackReview(_, uid)
	local data = packed[uid]
	if not data then
		return comb(hand[uid], uid)
	end
	if cache[uid] then
		return cache[uid]
	end
	local row = hand[uid] or {}
	local function read(i)
		return tonumber(string.sub(data, 2 * i - 1, 2 * i), 16) - 127
	end
	local shape
	for i = 1, 16 do
		local value = read(i)
		if value ~= 128 then
			shape = shape or {}
			shape[i] = value
		end
	end
	row.shape = shape
	if #data == 46 then
		local g = row.groom or {}
		g.fibre = Vector3.new(read(17), read(18), read(19)) / 50
		g.forehead = Vector3.new(read(20), read(21), read(22)) / 50
		g.loft = read(23) / 50
		row.groom = g
	end
	cache[uid] = table.freeze(comb(row, uid))
	return row
end
return table.freeze(setmetatable(corrections, { __index = unpackReview }))
'''


if __name__ == "__main__":
    cv.setNumThreads(1)
    read_original = read("build/QA262/photo_audit.json")
    generate()
