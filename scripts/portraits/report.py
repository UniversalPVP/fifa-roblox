"""Assemble the LOCAL production ledger. Its personal names and photo links are never published."""

import collections
import csv
import json
import os
import re
from pathlib import Path

import numpy as np

base = Path(
    os.environ.get(
        "PA_SOURCE", Path.home() / "Downloads/PLEIN-AXE-Photos-Joueurs-3D/PLEIN-AXE"
    )
).resolve()
dest = Path("build/Atelier250")
here = Path(__file__).parent
db = Path("src/shared/PortraitData")


def read(p, optional=False):
    if optional and not p.exists():
        return {}
    return json.loads(p.read_text(encoding="utf-8-sig"))


def write(name, items):
    with (dest / name).open("w", encoding="utf-8-sig", newline="") as f:
        out = csv.DictWriter(f, fieldnames=items[0], delimiter=";")
        out.writeheader()
        for row in items:
            out.writerow(
                {
                    k: (
                        "'" + v
                        if isinstance(v, str) and v.startswith(("=", "+", "@", "-"))
                        else v
                    )
                    for k, v in row.items()
                }
            )


source = read(base / "Joueurs.json")
patches = read(here / "edits.json", True)
heights = read(here / "stature.json")
wiki = read(dest / "exact-wiki.json", True)
club_pages = read(dest / "clubs.json", True)
audit = read(dest / "audit.json")
teams = {t[0]: t for t in read(here / "teams.json")}
links = collections.defaultdict(dict)
queries = collections.defaultdict(list)
for path in [
    "websources.json",
    "extra.json",
    "imageQueries.json",
    "byPlayer.json",
    "additional.json",
]:
    for b in read(dest / path, True):
        for g in b["group"]:
            for key in [g["id"]] if "id" in g else [p[0] for p in g["names"]]:
                queries[key].append(g["q"])
        for r in b["refs"]:
            if r["url"].startswith(("https://", "http://")) and not re.search(
                "temporariamente|access denied|robot verification|captcha|page not found|blocked",
                r["title"],
                re.IGNORECASE,
            ):
                for key in r["hit"]:
                    links[key][r["url"]] = r["title"]
for key, refs in wiki.items():
    for item in refs:
        links[key][item["person"]] = "Wikidata P2446"
        if item.get("photo"):
            links[key][item["photo"]] = "Photo P18 à confirmer"
fields = re.findall(r'"([A-Za-z]+)"', (db / "Fields.luau").read_text())
profiles = {}
for path in db.glob("[0-9]*.luau"):
    for uid, val in re.findall(
        r'\["([JS0-9-]+)"\] = "([0-9a-fA-F]+)"', path.read_text()
    ):
        assert uid not in profiles
        profile = {
            field: int(val[17 + i * 2 : 19 + i * 2], 16) / 10
            for i, field in enumerate(fields)
        }
        profile.update(cut=int(val[12:14], 16), skin=val[:6], hair=val[6:12])
        profile.update(patches.get(uid, {}))
        profiles[uid] = profile
assert set(profiles) == {i for i in source if source[i]["photos"]}
# Compare continuous controls for unadorned heads, ignoring colour, build, club and hair.
controls = [
    "skull",
    "heightHead",
    "forehead",
    "browHeight",
    "spacing",
    "nose",
    "bridge",
    "tip",
    "ear",
    "earTilt",
    "jaw",
    "chin",
    "cheek",
    "slope",
    "temple",
    "asym",
    "orbit",
    "jawline",
]
names = list(profiles)
x = np.array([[p[f] for f in controls] for p in profiles.values()], dtype=float)
scores = np.sum(x * x, axis=1)
near = {}
for off in range(0, len(x), 128):
    distances = np.maximum(
        0,
        (scores[None, :] + scores[off : off + 128, None] - 2 * x[off : off + 128] @ x.T)
        / len(controls),
    )
    for j, row in enumerate(distances):
        row[j + off] = 1e6
        m = np.argmin(row)
        near[names[off + j]] = (names[m], round(float(np.sqrt(row[m])), 4))
assert all(d > 0 for _, d in near.values())
rows = []
missing = []
assets = []
contexts = []
index = []
for person in audit:
    uid = person["id"]
    info = source[uid]
    snaps = read(dest / "readings" / (uid + ".json"))
    assert len(snaps) == len(info["photos"])
    views = []
    refs = []
    for r, photo in zip(snaps, info["photos"]):
        assert r["path"] == photo["fichier"] and r["dimensions"]
        angle = r.get("angle", "à examiner")
        tag = r["tag"]
        if angle != "à examiner":
            views.append(angle)
        refs.append([(base / r["path"]).as_uri(), angle, tag, r["size"], r["source"]])
        assets.append(
            {
                "Identifiant": uid,
                "Fichier": r["path"],
                "SHA256": photo["sha256"],
                "Lien": r["source"],
                "Date": r["date"] or "inconnue",
                "Largeur": r["size"][0],
                "Hauteur": r["size"][1],
                "Indication": tag,
                "Détection": r["faces"],
                "Angle_estimé": angle,
                "Largeur_visage_px": r.get("width", ""),
                "Qualité": r.get("quality", ""),
                "Géométrie": "oui" if "geo" in r else "non",
                "Principale": r["path"] == person["selected"],
            }
        )
    clubnames = []
    actors = []
    where = []
    for t in person["contexts"]:
        team = teams[t["club"]]
        name = team[3][t["slot"] - 1][2] if t["slot"] else ""
        where.append(
            "Actif"
            if t["slot"] and snaps
            else "Hors des 26"
            if not t["slot"]
            else "Standard"
        )
        if name:
            actors.append(name)
        clubnames.append(t["code"] + " " + t["equipe"])
        contexts.append(
            {
                "Identifiant": uid,
                "Nom": person["nom"],
                "Club": t["code"],
                "Équipe": t["equipe"],
                "Référence": t["reference"],
                "Poste": t["poste"],
                "Numéro": t["numero"],
                "Emplacement": t["slot"] or "",
                "Nom_jeu": name,
                "État": where[-1],
            }
        )
    state = (
        "Sans photo"
        if not snaps
        else "Étude provisoire"
        if person["review"] == "étude provisoire"
        else "Effectif"
        if "Actif" in where
        else "Galerie seule"
    )
    query = list(links[uid]) if not snaps else []
    if not snaps:
        missing.append(
            dict(
                Identifiant=uid,
                Nom=person["nom"],
                Nom_complet=info["nom_complet"],
                Équipe=person["contexts"][0]["reference"],
                État="Piste à confirmer" if query else "À chercher",
                P2446=bool(wiki.get(uid)),
                P18=any("photo" in q for q in wiki.get(uid, [])),
                Recherches=" | ".join(queries[uid]),
                **{
                    f"Lien_{i + 1}": query[i] if len(query) > i else ""
                    for i in range(6)
                },
                Contexte_collectif_non_identifié=club_pages.get(
                    person["contexts"][0]["reference"], ""
                )
                if not query
                else "",
            )
        )
    miss = " · ".join(
        [
            v
            for v in [
                "face",
                "trois-quarts",
                "profil",
                "dos à confirmer",
                "en pied à confirmer",
            ]
            if v not in views
        ]
    )
    other, score = near.get(uid, ("", ""))
    rows.append(
        {
            "Identifiant": uid,
            "Nom": person["nom"],
            "Équipes": ", ".join(clubnames),
            "Nom_jeu": ", ".join(actors),
            "État": state,
            "Images": len(snaps),
            "En_jeu": where.count("Actif"),
            "Étude_visuelle": person["review"],
            "Angles_restants": miss,
            "Coupe": profiles.get(uid, {}).get("cut", ""),
            "Géométrie": person["path"],
            "Retouché": uid in patches,
            "Voisin": other,
            "Distance": score,
            "Source_taille": heights.get(uid, ["", ""])[0],
            "Taille_référence_cm": heights.get(uid, ["", ""])[1],
        }
    )
    index.append(
        [
            uid,
            person["nom"],
            " / ".join(clubnames),
            " / ".join(actors),
            state,
            refs,
            query,
            miss,
            person["path"],
            profiles.get(uid, {}).get("cut", ""),
            other,
            score,
            where,
        ]
    )
assert (
    len(rows) == 3899
    and len(missing) == 333
    and len(assets) == 4056
    and len(contexts) == 4115
)
write("Suivi.csv", rows)
write("Manquants.csv", missing)
write("Images.csv", assets)
write("Affectations.csv", contexts)
shortlist = sorted(
    [(k, v[0], v[1]) for k, v in near.items() if k < v[0]], key=lambda t: t[2]
)
print("Neighbours", shortlist[:7])
print(
    "States",
    collections.Counter(r["État"] for r in rows),
    collections.Counter(r["État"] for r in contexts),
)
print(
    "Leads",
    sum(bool(r["Lien_1"]) for r in missing),
    sum(bool(r["Recherches"]) for r in missing),
    len(profiles),
    len(assets),
)
template = (here / "index.html").read_text(encoding="utf8")
(dest / "Suivi.html").write_text(
    template.replace(
        "/*DATA*/", json.dumps(index, ensure_ascii=False).replace("<", "\\u003c")
    ),
    encoding="utf8",
)
