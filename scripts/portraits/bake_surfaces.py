"""Bake original depth displacements, outlines and body cuts. Run after produce.py and sample_surface.py."""

import collections
import hashlib
import json
import random
import re
from pathlib import Path

import numpy as np

work = Path("build/Atelier250")
here = Path(__file__).parent
out = Path("src/shared/RosterData")
out.mkdir(exist_ok=True)
data = out.parent / "PortraitData"


def read(file):
    return json.loads(file.read_text(encoding="utf-8-sig"))


teams = read(here / "teams.json")
statures = read(here / "stature.json")
audit = {p["id"]: p for p in read(work / "audit.json")}
bindings = {int(k): v for k, v in read(work / "slots.json").items()}
old = {
    int(k): v
    for k, v in re.findall(r'\[(\d+)\] = "(.+?)"', (data / "Bindings.luau").read_text())
}
fields = re.findall(r'"(\w+)"', (data / "Fields.luau").read_text())
recipes = {}
for path in data.glob("[0-9]*.luau"):
    recipes.update(re.findall(r'\["([^"]+)"\] = "(\w+)"', path.read_text()))
assert (
    len(recipes) == 3566
    and len(fields) == 33
    and all(bindings[k] == v for k, v in old.items())
)
controls = {"J1390649", "J342229", "S137-07", "J418560"}


# No photo or uncertain body measurement is presented as an official figure.
# World Cup 2018 role averages, see ASSET_LICENSES.md. Mild position-specific
# variation for the fictional roster. Never estimate mass from facial shape.
def build(rng, role, uid, d):
    if role in ("GB", "Gardien"):
        h, w, bias = 188.8, 83.4, 0
    elif role.startswith(("D", "L")):
        h, w, bias = 183.2, 78, 2 if role in ("DC", "Défenseur central") else -2
    elif role.startswith("M"):
        h, w, bias = 179.7, 74, 1 if role in ("MDC", "Milieu défensif") else 0
    else:
        h, w, bias = 181.4, 76.8, 2 if role in ("BU", "Avant-centre") else -2
    cm = int(np.clip(round(rng.gauss(h + bias, 5.1)), 165, 200))
    if uid in statures:
        cm = int(statures[uid][1])
    weight = int(np.clip(round(w * (cm / h) ** 2 + rng.gauss(0, 2.4)), 54, 99))

    def field(name):
        return (d[name] - 11) / 10

    fit = [
        field("shoulder") * 0.62 + rng.gauss(0, 0.29),
        field("muscle") * 0.69 + rng.gauss(0, 0.32),
        rng.gauss(0, 0.44),
        rng.gauss(0, 0.42),
    ]
    return (
        ("H" if uid in statures else "P")
        + f"{cm:03}{weight:02}"
        + pack(np.array(fit) * 21)
    )


def pack(values):
    return "".join(
        map(chr, (np.clip(np.rint(values), -23, 23).astype(int) + 65).ravel())
    )


def original(rng):
    # Independent designs. Neither nationality nor surname drives appearance.
    tone = rng.choice(
        [
            "70402d",
            "9c5438",
            "af6a46",
            "c1835f",
            "d69a72",
            "deaa82",
            "e2ae90",
            "854832",
            "b97853",
            "ce8f68",
        ]
    )
    hair = rng.choice(
        ["251a19", "271e1d", "36241b", "503629", "836548", "452b1d", "b29061", "35251f"]
    )
    cut = rng.randint(1, 120)
    beard = rng.choice([1, 1, 1, 2, 2, 3, 4])
    code = (
        tone
        + hair
        + f"{cut:02x}"
        + str(beard)
        + str(1 if beard == 1 else rng.randint(1, 3))
        + str(rng.choice([1, 1, 2, 2, 3, 4, 5]))
    )
    return code + "".join(
        f"{int(np.clip(round(rng.gauss(110, 36)), 30, 190)):02x}" for _ in fields
    )


# Keep the signed, neutralised deviation from the cohort. Broad unsupported
# regions in a one-view estimate should not produce spikes in the skull.
def displacement(grid, mid, span, d, rng):
    if grid.get("used"):
        v = np.array(grid["grid"])
        trust = min(1, 0.52 + grid["score"] * 0.76)
        depth = (v[:120] - mid[:120]).reshape(15, 8)
        depth -= np.mean(depth[4:6, :3])
        depth = np.tanh(depth * 34) * trust * 22
        z = (v[120:133] - mid[120:133]) / span[120:133]
        widths = np.tanh(z * 0.74) * trust * 22
    else:
        # Draw continuous local forms for unmeasured fronts. Features such
        # as cheek and nasal breadth come from the original study.
        x, y = np.meshgrid(np.linspace(0, 1, 8), np.linspace(0, 1, 15))
        depth = np.zeros((15, 8))
        for a, b, key in [
            (0, 0.45, "bridge"),
            (0.32, 0.33, "orbit"),
            (0.66, 0.53, "cheek"),
            (0.18, 0.75, "mouth"),
            (0.12, 0.95, "chin"),
            (0.7, 0.82, "jaw"),
        ]:
            depth += np.exp(-(((x - a) / 0.33) ** 2) - ((y - b) / 0.165) ** 2) * (
                (11 - d[key]) * 1.9 + rng.uniform(-6, 6)
            )
        widths = np.interp(
            np.arange(13),
            [0, 3, 6, 9, 12],
            [
                (d[key] - 11) * 2 + rng.uniform(-4, 4)
                for key in ["forehead", "temple", "cheek", "jaw", "chin"]
            ],
        )
    # Keep the seam at the temple and blend out toward the scalp and throat.
    depth[:, 7] = 0
    depth[:, 6] *= 0.66
    depth[0, :] = 0
    depth[-1, :] = 0
    return pack(widths) + pack(depth)


samples = {uid: read(work / "sections" / (uid + ".json")) for uid in audit}
assert all(len(samples[uid]["hashes"]) == p["images"] for uid, p in audit.items())
population = np.array(
    [v["grid"] for v in samples.values() if v["used"] and v["score"] > 0.42]
)
mid = np.median(population, axis=0)
span = np.maximum(0.008, np.median(abs(population - mid), axis=0) * 1.4826)
roles = {
    uid: (r["contexts"][0]["club"], r["contexts"][0]["poste"])
    for uid, r in audit.items()
}
for club, code, title, roster, nation in teams:
    for n, (_, role, _) in enumerate(roster, 1):
        slot = club * 100 + n
        if slot not in bindings:
            uid = f"R{slot}"
            bindings[slot] = uid
            roles[uid] = (club, role)
assert len(bindings) == 3744 and len(roles) == 3967
pages = collections.defaultdict(dict)
extras = {}
status = {}
for uid, (club, role) in sorted(roles.items()):
    sample = samples.get(uid, {})
    rng = random.Random("PLEIN AXE / proportions / " + uid)
    raw = recipes.get(uid) or original(rng)
    d = {k: int(raw[17 + 2 * i : 19 + 2 * i], 16) / 10 for i, k in enumerate(fields)}
    mode = "A" if sample.get("used") else ("S" if uid in recipes else "O")
    head = displacement(sample, mid, span, d, rng)
    body = build(rng, role, uid, d)
    key = mode + body + head
    assert len(key) == 144
    if uid not in recipes:
        extras[uid] = club
        key += raw
    pages[(club - 1) // 8 + 1][uid] = key
    status[uid] = (
        "pilot" if uid in controls else mode,
        "pilot" if uid in controls else body[0],
        hashlib.sha256(head.encode()).hexdigest(),
    )


def write(name, lines):
    (out / (str(name) + ".luau")).write_text(
        "-- Generated by scripts/portraits/bake_surfaces.py\n-- stylua: ignore\nreturn {\n"
        + "".join(lines)
        + "}\n",
        encoding="utf-8",
        newline="\n",
    )


# A bake refreshes the raw mesh. Keep the 2.60 calibration only on the
# same identity and source. Abort before writing if a recalibration is due.
for page, rows in pages.items():
    path = out / f"{page}.luau"
    if path.exists():
        existing = re.findall(
            r'\["([^"]+)"\] = "([^"]+)"', path.read_text(encoding="utf-8")
        )
        for uid, value in existing:
            if len(value) in (157, 240):
                if rows.get(uid) != value[:-13]:
                    raise ValueError(
                        f"{uid} · forme de base modifiée, recalibrage nécessaire"
                    )
                rows[uid] = value
for page, rows in pages.items():
    write(page, [f'\t["{uid}"] = "{key}",\n' for uid, key in rows.items()])
write(
    "Extra",
    [f'\t["{uid}"] = {club},\n' for uid, club in extras.items()]
    + [f'\t[{i}] = "{uid}",\n' for i, uid in sorted(bindings.items()) if i not in old],
)


def stats(keys):
    return {
        "count": len(keys),
        "distinct": len(set(keys)),
        "source": dict(collections.Counter(status[i][0] for i in keys)),
        "height": dict(collections.Counter(status[i][1] for i in keys)),
        "surfaces": len({status[i][2] for i in keys}),
    }


stats_all = stats(list(roles))
report = {
    "all": stats_all,
    "slots": stats(list(bindings.values())),
    "unique": stats(sorted(set(bindings.values()))),
    "images": sum(len(s["hashes"]) for s in samples.values()),
    "used": sum(s["used"] for s in samples.values()),
    "measured": sum(bool(s["used"]) for s in samples.values()),
}
print(report)
(work / "surface-report.json").write_text(json.dumps(report, indent=2))
assert stats_all["surfaces"] == stats_all["count"]
