"""Create original, editable avatar proportions and an auditable private ledger.

Use --pilot for a small test before releasing a collection. This writes data only,
never the corrections or the source pictures. Team slots are exported from Studio.
"""

import collections
import json
import os
import re
import sys
from pathlib import Path

root = Path(
    os.environ.get(
        "PA_SOURCE", Path.home() / "Downloads/PLEIN-AXE-Photos-Joueurs-3D/PLEIN-AXE"
    )
)
dest = Path("build/Atelier250")
here = Path(__file__).parent
players = json.loads((root / "Joueurs.json").read_text(encoding="utf-8-sig"))
teams = json.loads((here / "teams.json").read_text(encoding="utf-8"))
clubs = {code: i for i, code, name, roster, nat in teams}
legacy = {int(k): v for k, v in json.loads((here / "legacy.json").read_text()).items()}
assert len(players) == 3899 and len(clubs) == 144
assert all(re.fullmatch(r"[JS][0-9-]+", k) for k in players)
assert sum(len(v["equipes"]) for v in players.values()) == 4115
groups = collections.defaultdict(list)
for key, entry in players.items():
    for t in entry["equipes"]:
        groups[clubs[t["code"]]].append((key, t))
assert len(groups) == len(teams)
# The team, role and jersey are attributes of an assignment only.
roles = {
    "Gardien": "GB",
    "Défenseur central": "DC",
    "Défenseur": "DC",
    "Latéral droit": "DD",
    "Latéral gauche": "DG",
    "Milieu": "MC",
    "Milieu central": "MC",
    "Milieu défensif": "MDC",
    "Milieu offensif": "MOC",
    "Milieu gauche": "AG",
    "Milieu droit": "AD",
    "Attaquant": "BU",
    "Avant-centre": "BU",
    "Second attaquant": "BU",
    "Ailier droit": "AD",
    "Ailier gauche": "AG",
}
pilot = ["J17965", "J342229", "J1281422", "J370846", "J707447", "S047-23"]
reserved = {legacy[k] for k in legacy if k < 0}
slots, assigned, spares = {}, {}, {}
for i, code, name, roster, national in teams:
    pool = {k: roles[t["poste"]] for k, t in groups[i] if k not in reserved}
    for j in range(1, 27):
        if i * 100 + j in legacy:
            key = legacy[i * 100 + j]
            assert key in pool
            slots[i * 100 + j] = key
            del pool[key]
    # Prefer illustrations to empty records, honour keeper and outfield roles.
    for step in (0, 1, 2, 3):
        for j, (_, role, _) in enumerate(roster, 1):
            if i * 100 + j in slots:
                continue

            def fits(r, role=role, step=step):
                if (r == "GB") != (role == "GB"):
                    return False
                if step == 0:
                    return r == role
                if step == 1:
                    return r[:1] == role[:1]
                return True

            options = [
                k
                for k, r in pool.items()
                if fits(r) and (step == 3 or players[k]["photos"])
            ]
            if not options:
                continue
            key = min(options, key=lambda k: (k not in pilot, pool[k] != role))
            slots[i * 100 + j] = key
            del pool[key]
    for j in range(1, 27):
        key = slots.get(i * 100 + j)
        if key:
            assigned[(i, key)] = j
    spares[i] = [k for k, t in groups[i] if (i, k) not in assigned]
assert len(assigned) == len(slots)
if "--pilot" in sys.argv:
    print(
        "Test",
        [(k, [(i, j) for (i, key), j in assigned.items() if key == k]) for k in pilot],
    )
# Central value and usable half-span calibrated on the local, front-facing pilot.
stats = {
    "skull": (0.852, 0.073),
    "heightHead": (1.165, 0.094),
    "forehead": (0.711, 0.049),
    "browHeight": (0.182, 0.032),
    "eyeSize": (0.385, 0.042),
    "spacing": (0.449, 0.048),
    "opening": (0.121, 0.042),
    "tilt": (0.015, 0.028),
    "nose": (0.249, 0.052),
    "bridge": (0.188, 0.017),
    "tip": (0.202, 0.026),
    "ear": (1.007, 0.016),
    "earTilt": (0.986, 0.015),
    "jaw": (0.81, 0.039),
    "chin": (0.215, 0.058),
    "cheek": (0.7, 0.049),
    "mouth": (0.405, 0.11),
    "lips": (0.105, 0.055),
    "arch": (0.259, 0.093),
    "brows": (0.069, 0.014),
    "orbit": (0.16, 0.015),
    "slope": (0.066, 0.012),
    "asym": (0, 0.026),
    "jawline": (0.713, 0.038),
    "temple": (0.991, 0.026),
}


def bound(n, a, b):
    return max(a, min(b, n))


def colour(rgb):
    return "".join(f"{int(bound(round(v), 0, 255)):02x}" for v in rgb)


# Hand modelled choices. Stature and build are design settings, not measured heights.
art = {
    "J17965": ("dba98d", "302722", 50, 3, 3, 5, 16, 10, 14, 13),
    "J342229": ("af7151", "211c1e", 17, 1, 1, 1, 10, 13, 16, 14),
    "J1281422": ("efb38c", "975530", 18, 1, 1, 3, 13, 8, 9, 10),
    "J370846": ("78493a", "221b1d", 19, 2, 2, 1, 13, 10, 12, 11),
    "J707447": ("d79978", "846b57", 2, 1, 1, 2, 9, 12, 13, 12),
    "S047-23": ("d9a080", "352626", 6, 2, 1, 2, 18, 14, 16, 15),
}


def cut_of(q):
    h = q["coverage"]
    m = q["crown"][1]
    side = q["side"]
    asym = abs(q["part"])
    if h < 620:
        return 13
    wav = q["crown"][2] - q["crown"][0]
    border = (
        4
        if q["part"] > 0.19
        else 6
        if q["part"] < -0.19
        else 7
        if wav > 55
        else 5
        if wav > 40
        else 1
        if wav > 33
        else 2
        if wav > 28
        else 3
        if wav > 22
        else 0
    )
    if side > 1500:
        return (97 if q["texture"] > 22 else 113) + border
    if side > 960:
        return (81 if q["texture"] >= 26 else 105 if q["wide"] < 162 else 41) + border
    if m > 47:
        return (17 if h < 5500 else 25) + border
    if h > 10900:
        return (73 if q["texture"] > 15 else 33) + border
    if m > 36:
        return (17 if q["texture"] >= 22 else 25) + border
    if q["texture"] > 41:
        return (65 if h > 7200 else 57) + border
    if h > 8600:
        return (57 if asym < 0.095 else 41) + border
    if asym > 0.135:
        return 49 + border
    if m < 13:
        return 33 + border
    return (65 if q["texture"] > 24 else 25) + border


studies = json.loads((here / "studies.json").read_text())
statures = json.loads((here / "stature.json").read_text())


def height_for(uid, default):
    # 0.1 workshop steps map to 2 mm. Never extrapolate a head shot into a height.
    return bound((statures[uid][1] - 160) / 2, 1, 21) if uid in statures else default


def translate(uid, records):
    good = [
        r
        for r in records
        if r.get("quality", 0) > 0.095
        and r["width"] > 27
        and r["yaw"] < 51
        and "dos" not in r["tag"].lower()
    ]
    if not good:
        if not records or uid not in studies:
            return None
        # Hand-directed silhouette studies from oblique views, action photos or
        # small thumbnails. Keep unknown measurements neutral and flag in ledger.
        vals = {k: 11 for k in stats}
        skin, hair, *params = studies[uid].split()
        (
            cut,
            beard,
            skull,
            jaw,
            nose,
            lips,
            shoulder,
            head,
            cheek,
            chin,
            bridge,
            eye,
            spacing,
            brows,
            ears,
            neck,
            muscle,
            girth,
        ) = map(int, params)
        vals.update(
            skull=skull,
            jaw=jaw,
            nose=nose,
            lips=lips,
            heightHead=head,
            cheek=cheek,
            chin=chin,
            bridge=bridge,
            eyeSize=eye,
            spacing=spacing,
            brows=brows,
            ear=ears,
            shoulder=shoulder,
            muscle=muscle,
            girth=girth,
            mass=round((11 + girth) * 0.5),
            height=height_for(uid, 11),
            neck=neck,
            hairLift=11,
            hairPart=11,
        )
        return (
            list(vals),
            skin
            + hair
            + f"{cut:02x}"
            + str(beard)
            + ("2" if beard > 1 else "1")
            + "2"
            + "".join(f"{round(v * 10):02x}" for v in vals.values()),
            records[0],
        )
    good.sort(
        key=lambda r: r["quality"] * (1.3 if "portrait" in r["tag"].lower() else 1),
        reverse=True,
    )
    ref = good[0]
    q = ref["look"]
    votes = good[:3]
    weights = [x["quality"] ** 3 for x in votes]
    confidence = 0.55 + 0.45 * min(ref["quality"] * 1.6, 1)

    def score(f):
        sample = sum(w * x["geo"][f] for x, w in zip(votes, weights)) / sum(weights)
        mid, rng = stats[f]
        return round(bound(11 + confidence * 8.15 * (sample - mid) / rng, 2, 20), 1)

    values = {k: score(k) for k in stats}
    # Limited lighting compensation. A headshot cannot give the athlete's height or weight.
    # Keep luminance from the source but limit chroma from strong coloured light.
    r, g, b = q["skin"]
    mid = 0.3 * r + 0.55 * g + 0.15 * b
    r = bound(r, mid + 11, mid + 35)
    g = bound(g, r - 49, r - 18)
    b = bound(b, g - 26, g - 8)
    skin = colour([r * 0.89 + 15, g * 0.91 + 6, b * 0.89 + 6])
    hair = colour(
        [
            bound(
                q["hair"][i] * (0.71 if max(q["hair"]) - min(q["hair"]) < 20 else 0.88)
                + [8, 4, 4][i],
                18,
                213 - 15 * i,
            )
            for i in range(3)
        ]
    )
    beard = 3 if q["beard"] > 0.59 else (2 if q["beard"] > 0.37 else 1)
    stache = (
        3
        if q["mustache"] > 0.58 and beard == 3
        else (2 if q["mustache"] > 0.42 and beard > 1 else 1)
    )
    iris = (
        5
        if q["eye"][2] > q["eye"][0] + 5
        else (3 if q["eye"][0] > 83 else (1 if q["eye"][0] < 40 else 2))
    )
    cut = cut_of(q)
    # Shoulder coverage is only a usable silhouette proxy if the trunk is visible.
    body = bound((q["shoulder"] - 153) / 25, -1, 1) if 80 < q["shoulder"] < 255 else 0
    neck = bound((q["neck"] - 55) / 26, -1, 1) if 22 < q["neck"] < 87 else 0
    girth = round(11 + body * 2.7 + neck * 1.1, 1)
    shoulder = round(11 + body * 3.4 + neck * 0.7, 1)
    muscle = round(11 + neck * 2.4 + body, 1)
    height = 11
    if uid in art:
        skin, hair, cut, beard, stache, iris, height, girth, shoulder, muscle = art[uid]
    values.update(
        shoulder=shoulder,
        muscle=muscle,
        girth=girth,
        mass=round((11 + girth) * 0.5, 1),
        height=height_for(uid, height),
        neck=round(11 + neck * 3.7, 1),
        hairLift=round(bound(11 + (28 - q["crown"][1]) * 0.145, 6, 16), 1),
        hairPart=round(bound(11 + q["part"] * 13, 5, 17), 1),
    )
    fields = list(values)
    recipe = (
        skin
        + hair
        + f"{cut:02x}"
        + str(beard)
        + str(stache)
        + str(iris)
        + "".join(f"{round(v * 10):02x}" for v in values.values())
    )
    return fields, recipe, ref


profiles = {}
audit = []
private = []
faceprints = collections.defaultdict(list)
only = "--pilot" in sys.argv
for uid, player in players.items():
    path = dest / "readings" / (uid + ".json")
    if only and uid not in pilot:
        continue
    records = json.loads(path.read_text(encoding="utf-8"))
    assert [r["path"] for r in records] == [r["fichier"] for r in player["photos"]]
    result = translate(uid, records)
    if result:
        fields, s, ref = result
        profiles[uid] = s
        faceprints[s[17 : 17 + 2 * len(stats)]].append(uid)
    contexts = []
    for t in player["equipes"]:
        i = clubs[t["code"]]
        slot = assigned.get((i, uid))
        contexts.append(dict(t, slot=slot, club=i))
    audit.append(
        {
            "id": uid,
            "nom": player["nom"],
            "images": len(records),
            "contexts": contexts,
            "path": "src/shared/PortraitData/"
            + str(clubs[player["equipes"][0]["code"]])
            + ".luau"
            if result
            else "",
            "selected": ref["path"] if result else "",
            "hair": int(s[12:14], 16) if result else None,
            "angleEstimates": [r.get("angle", "inconnu") for r in records],
            "review": "lot témoin"
            if uid in pilot
            else "étude provisoire"
            if uid in studies
            else "à revoir",
            "status": "produit"
            if result
            else ("photo inexploitable" if records else "sans photo"),
        }
    )
if not only:
    assert len(audit) == 3899 and sum(len(r["contexts"]) for r in audit) == 4115
if not only:
    assert len(profiles) == sum(bool(p["photos"]) for p in players.values())
out = dest / "PilotData" if only else Path("src/shared/PortraitData")
out.mkdir(parents=True, exist_ok=True)
buckets = collections.defaultdict(dict)
for uid, r in profiles.items():
    buckets[clubs[players[uid]["equipes"][0]["code"]]][uid] = r


def write(name, s):
    (out / (name + ".luau")).write_text(
        "-- Generated with scripts/portraits/produce.py. Individual edits live outside this folder.\n"
        + s
        + "\n",
        encoding="utf-8",
    )


for k, rows in buckets.items():
    write(
        str(k),
        "return {\n"
        + "".join('\t["' + i + '"] = "' + r + '",\n' for i, r in rows.items())
        + "}",
    )
# Store the assignments separately. A dual registration resolves to one and the same recipe.
write("Fields", "return {" + ",".join('"' + f + '"' for f in fields) + "}")
write(
    "Bindings",
    "return {\n"
    + "".join(
        f'\t[{i}] = "{uid}",\n' for i, uid in sorted(slots.items()) if uid in profiles
    )
    + "}",
)
write(
    "Owner",
    "return {\n"
    + "".join(f'\t["{key}"] = {k},\n' for k, rows in buckets.items() for key in rows)
    + "}",
)
if not only:
    (dest / "audit.json").write_text(
        json.dumps(audit, ensure_ascii=False), encoding="utf-8"
    )
    (dest / "slots.json").write_text(json.dumps(slots), encoding="utf-8")
print(
    "written",
    len(profiles),
    "unique",
    len(faceprints),
    "duplicated",
    [g for g in faceprints.values() if len(g) > 1][:5],
    "slots",
    len(slots),
    "mapped",
    sum(i in profiles for i in slots.values()),
)
if not only:
    ordered = sorted(
        audit, key=lambda r: (r["id"] not in pilot, r["contexts"][0]["club"])
    )
    lines = [
        f"{r['id']}|{t['club']}|{t['slot'] or 0}|{roles[t['poste']]}|{t['numero'] or '-'}|{int(bool(r['images']))}"
        for r in ordered
        for t in r["contexts"]
    ]
    assert all(re.fullmatch(r"[A-Z0-9| -]+", line) for line in lines)
    Path("tests/Directory.luau").write_text(
        "-- Private studio only. IDs, team, slot, position, number, availability.\nreturn [[\n"
        + "\n".join(lines)
        + "\n]]\n",
        encoding="utf-8",
    )
