"""Index raw, unmodified contact sheets in the order of the Studio gallery."""

import csv
import json
import os
import re
from collections import Counter, defaultdict
from pathlib import Path

import numpy as np
from calibrate import measurements, names, pilots, read, separation, target, work


def directory():
    root = Path("src/shared")
    binding = {}
    for file in ("PortraitData/Bindings.luau", "RosterData/Extra.luau"):
        for slot, uid in re.findall(
            r'\[(\d+)\] = "(.+?)"', (root / file).read_text(encoding="utf-8")
        ):
            binding[int(slot)] = uid
    teams = json.loads(
        Path(__file__).with_name("teams.json").read_text(encoding="utf-8")
    )
    cards = defaultdict(list)
    for i, code, title, roster, _ in teams:
        # A national team's base player ID may point back to a club.
        # Its portrait key is always the team/position pair.
        for pos, (_, role, name) in enumerate(roster, 1):
            cards[binding[100 * i + pos]].append((name, code, title, role))
    assert len(binding) == 3744 and len(cards) == 3534
    for ln in Path("tests/Directory.luau").read_text(encoding="utf8").splitlines():
        if ln.count("|") != 5:
            continue
        uid, num, slot, role, number, _ = ln.split("|")
        if slot == "0" and not cards[uid]:
            _, code, title, *_ = teams[int(num) - 1]
            cards[uid].append((f"Réserve {code} · {number} · {uid}", code, title, role))
    alias_file = work / "aliases.json"
    if alias_file.exists():
        aliases = json.loads(alias_file.read_text("utf8"))
        for uid, name in aliases.items():
            cards[uid] = [(name, *card[1:]) for card in cards[uid]]
    return cards


def neighbours(x, count):
    # Store only neighbours and counts. Keep at most one pair matrix.
    d = separation(x)
    nearest = np.array([np.argsort(r, kind="stable")[:count] for r in d])
    stats = {
        "under_020": int((d < 0.20).sum() // 2),
        "under_025": int((d < 0.25).sum() // 2),
        "min": round(float(d.min()), 6),
        "involved": int((d.min(1) < 0.20).sum()),
    }
    return nearest, d.min(1), stats


def retakes(ids, details):
    file = work / "corrections.json"
    if not file.exists():
        return {}
    order = read(file.name)
    assert len(set(order)) == len(order) and set(order) <= set(ids) - set(details)
    return {uid: i for i, uid in enumerate(order)}


def crop(i, view, detail=None, retake=None):
    if detail is not None:
        return [
            f"Captures/Detail{detail // 4 + 1}.jpg",
            (2 * (detail % 2) + view) * 480,
            426 * ((detail % 4) // 2),
            480,
            426,
            1920,
            852,
        ]
    position = i if retake is None else retake
    path = "Planches/PA" if retake is None else "Captures/Reprise"
    cell = position % 20
    return [
        f"{path}{position // 20 + 1:03d}.jpg",
        (2 * (cell % 5) + view) * 192,
        213 * (cell // 5),
        192,
        213,
        1920,
        852,
    ]


def groom_labels(ids, audit):
    """Keep archived sheets on their own cuts, including the 2.65 grade codes."""
    grooms = {}
    if work.name in ("QA263", "QA264", "QA265", "QA266"):
        shapes = Path("src/shared/HairMeasures.luau").read_text(encoding="utf-8")
        codes = dict(
            re.findall(r'\["([^"]+)"\] = "([a-z0-9][A-Y]{12}(?:[A-Y]{4})?)"', shapes)
        )
        labels = {
            "0": "Crâne rasé",
            "b": "Très court",
            "1": "Brosse courte",
            "2": "Boucles serrées",
            "3": "Crépu court",
            "4": "Afro avec volume",
            "5": "Frange texturée",
            "6": "Volume relevé",
            "7": "Balayage latéral",
            "8": "Boucles libres",
            "9": "Raie avec volume",
            "m": "Raie centrale",
            "f": "Frange",
            "w": "Ondulations",
            "d": "Vanilles",
            "t": "Locks",
            "p": "Tresses",
            "k": "Chignon",
            "l": "Locks longues",
        }
        assert set(codes) == {
            uid for uid in ids if audit[uid]["best"] and uid not in pilots
        }
        for uid, code in codes.items():
            grooms[uid] = labels[code[0]] + (
                " · lecture visuelle seule" if set(code[1:]) == {"M"} else ""
            )
        if work.name != "QA263":
            grooms["J711374"] = labels["6"]
        if work.name == "QA266":
            # A wave groom still uses the short cut as its numerical fallback.
            profiles = Path("src/shared/HairProfiles.luau").read_text(encoding="utf-8")
            for uid in re.findall(
                r'^\s*(?:\[")?([JS][0-9-]+)(?:"\])?\s*=\s*\{[^{}]*\bwaves\s*=\s*true\b',
                profiles,
                re.MULTILINE,
            ):
                assert codes[uid][0] == "b", uid
                grooms[uid] = "Waves 360" + grooms[uid][len(labels["b"]) :]
        if work.name in ("QA265", "QA266"):
            grooms["J1443006"] = labels["m"]
            grades = (work / "grades.txt").read_text(encoding="utf-8-sig").strip()
            names_by_grade = {
                "a": "Low taper",
                "b": "Mid taper",
                "c": "High taper",
                "d": "Low fade",
                "e": "Mid fade",
                "f": "Skin fade",
                "g": "Burst fade",
                "h": "Dégradé classique",
                "i": "High fade",
            }
            for uid, key in zip(ids, grades, strict=True):
                assert key.lower() in names_by_grade or key in "xo"
                if key.lower() in names_by_grade:
                    if key.isupper():
                        grooms[uid] = (
                            "Ondulations courtes" + grooms[uid][len(labels["5"]) :]
                        )
                    grooms[uid] += " · " + names_by_grade[key.lower()]
    return grooms


def main():
    original, base = measurements("before")
    ids, x = measurements("final")
    cards = directory()
    details = read("closeups.json") if (work / "closeups.json").exists() else []
    assert len(details) == len(set(details)) and set(details) <= cards.keys()
    detail = {uid: i for i, uid in enumerate(details)}
    replacements = retakes(ids, details)
    audit = read("photo_audit.json")
    assert original == ids == sorted(audit) == sorted(cards)
    src = Path(
        os.environ.get(
            "PA_SOURCE", Path.home() / "Downloads/PLEIN-AXE-Photos-Joueurs-3D/PLEIN-AXE"
        )
    )
    people = json.loads((src / "Joueurs.json").read_text(encoding="utf-8-sig"))
    assert set(people).issubset(cards)
    valid, ref, _ = target(ids, base, audit)
    before, dist0, stats0 = neighbours(base, 1)
    after, dist1, stats1 = neighbours(x, 3)
    records = []
    grooms = groom_labels(ids, audit)
    (work / "Envoi").mkdir(exist_ok=True)
    with (work / "Envoi/Controle.csv").open(
        "w", encoding="utf-8-sig", newline=""
    ) as out:
        writer = csv.writer(out, delimiter=";")
        writer.writerow(
            [
                "Identifiant",
                "Nom en jeu",
                "Équipe",
                "Références",
                "Mesurables",
                "Type",
                "Planche",
                "Paire",
                "Plus proche avant",
                "Écart avant",
                "Plus proche après",
                "Écart après",
                "Écart moyen aux repères photo avant",
                "Écart moyen aux repères photo après",
                "Coiffure",
            ]
        )
        for i, k in enumerate(ids):
            raw = audit[k]
            name, code, club, role = cards[k][0]
            # A second registration can have its own in-game alias and role.
            also = " · ".join(
                f"{title} ({abbr}) · {alias} / {position}"
                for alias, abbr, title, position in cards[k][1:]
            )
            source = (
                "pilot"
                if k in pilots
                else "A"
                if valid[i]
                else "S"
                if raw["photos"]
                else "O"
            )
            photos = []
            for p in sorted(
                raw["photos"], key=lambda p: (p["path"] != raw["best"], -p["quality"])
            ):
                assert (src / p["path"]).is_file()
                angle = p["angle"] or "vue partielle"
                if angle == "profil":
                    angle = "oblique"
                photos.append(
                    {
                        "path": p["path"],
                        "view": angle + ("" if p["used"] else " · non mesurée"),
                    }
                )
            closest = ids[before[i, 0]]
            changed = k in grooms or bool((base[i] != x[i]).any())
            groom = (
                grooms.get(k, "Coupe dédiée" if k in pilots else "Sans référence")
                if grooms
                else ""
            )
            records.append(
                {
                    "id": k,
                    "name": name,
                    "code": code,
                    "club": club,
                    "role": role,
                    "also": also,
                    "source": source,
                    "reference": people.get(k, {}).get("nom", ""),
                    "photos": photos,
                    "changed": changed,
                    "groom": groom,
                    "closestBefore": closest if dist0[i] < 0.20 else "",
                    "near": [ids[j] for j in after[i]],
                    "face": crop(i, 0, detail.get(k), replacements.get(k)),
                    "profile": crop(i, 1, detail.get(k), replacements.get(k)),
                    **(
                        {"beforeFace": crop(i, 0), "beforeProfile": crop(i, 1)}
                        if k in replacements
                        else {}
                    ),
                    "metrics": [
                        [round(100 * float(v), 1) for v in group]
                        for group in zip(ref[i], base[i], x[i], strict=True)
                    ]
                    if valid[i]
                    else [],
                }
            )

            def fr(val):
                return f"{val:.6f}".replace(".", ",") if np.isfinite(val) else ""

            writer.writerow(
                [
                    k,
                    name,
                    code,
                    len(photos),
                    raw["used"],
                    {
                        "pilot": "Sculpture dédiée",
                        "A": "Mesure",
                        "S": "Vue partielle",
                        "O": "Sans photo",
                    }[source],
                    records[-1]["face"][0],
                    detail[k] % 4 + 1
                    if k in detail
                    else replacements.get(k, i) % 20 + 1,
                    closest,
                    fr(dist0[i]),
                    ids[after[i, 0]],
                    fr(dist1[i]),
                    fr(abs(base[i] - ref[i]).mean()),
                    fr(abs(x[i] - ref[i]).mean()),
                    groom,
                ]
            )
    assert sum(len(r["photos"]) for r in records) == 4056
    (work / "compare.json").write_text(
        json.dumps(records, ensure_ascii=False), encoding="utf-8"
    )
    metrics = {
        "models": len(ids),
        "pairs": len(ids) * (len(ids) - 1) // 2,
        "changed": sum(r["changed"] for r in records),
        "sources": Counter(r["source"] for r in records),
        "photos": sum(len(r["photos"]) for r in records),
        "photosUsed": sum(p["used"] for p in audit.values()),
        "usable": int(valid.sum()),
        "frontal": sum(
            any(p["angle"] == "face" and p["used"] for p in r["photos"])
            for r in audit.values()
        ),
        "baseline": stats0,
        "final": stats1,
    }
    diff0 = abs(base[valid] - ref[valid])
    diff1 = abs(x[valid] - ref[valid])
    metrics.update(
        lowerError=int((diff1.mean(1) < diff0.mean(1)).sum()),
        higherError=int((diff1.mean(1) > diff0.mean(1)).sum()),
        MAE=[round(float(t.mean()), 6) for t in (diff0, diff1)],
        perMetric={
            n: [round(float(t[:, j].mean()), 6) for t in (diff0, diff1)]
            for j, n in enumerate(names)
        },
    )
    (work / "summary.json").write_text(json.dumps(metrics, indent=2))
    print(metrics)


if __name__ == "__main__":
    main()
