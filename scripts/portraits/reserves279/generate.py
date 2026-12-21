"""Reconcile local roster evidence with the playable 4-3-3. Needs Python 3.10+."""

import argparse
import csv
import hashlib
import json
import re
import unicodedata
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
SHARED = ROOT / "src/shared"
BUILD = ROOT / "build"
OUT = SHARED / "ReserveData.luau"
REPORT = BUILD / "QA279/Reserve"
DEFAULT = Path.home() / "Downloads/PLEIN-AXE-Photos-Joueurs-3D/PLEIN-AXE/Joueurs.json"

# Indexed in the same order as Config's 4-3-3 and bench. Wider positions can
# deputise on the opposite flank. A keeper can only ever be a keeper.
COVER = {
    "GB": ("GB",),
    "DG": ("DG", "DD", "DC"),
    "DD": ("DD", "DG", "DC"),
    "DC": ("DC", "MDC", "DG", "DD"),
    "MDC": ("MDC", "MC", "DC"),
    "MC": ("MC", "MDC", "AG", "AD"),
    "MOC": ("MC", "AG", "AD", "BU"),
    "AG": ("AG", "AD", "BU"),
    "AD": ("AD", "AG", "BU"),
    "BU": ("BU", "AD", "AG"),
}
POSITIONS = {
    "Gardien": "GB", "Défenseur central": "DC", "Défenseur": "DC",
    "Latéral droit": "DD", "Latéral gauche": "DG", "Milieu défensif": "MDC",
    "Milieu gauche": "AG", "Milieu central": "MC", "Milieu": "MC",
    "Milieu offensif": "MOC", "Ailier gauche": "AG", "Ailier droit": "AD",
    "Avant-centre": "BU", "Attaquant": "BU",
}


def text(path):
    return path.read_text(encoding="utf-8-sig")


def rows(path):
    with path.open(encoding="utf-8-sig", newline="") as stream:
        return list(csv.DictReader(stream, delimiter=";"))


def public_name_key(value):
    return "".join(c for c in unicodedata.normalize("NFKD", value.casefold()) if c.isalnum())


def roster():
    extra = text(SHARED / "RosterData/Extra.luau")
    owner = text(SHARED / "PortraitData/Owner.luau") + extra
    places = text(SHARED / "PortraitData/Bindings.luau") + extra
    ids = {u: int(t) for u, t in re.findall(r'\["([A-Z0-9-]+)"\]\s*=\s*(\d+)', owner)}
    active = {int(i): u for i, u in re.findall(r'\[(\d+)\]\s*=\s*"([A-Z0-9-]+)"', places)}
    assert len(ids) == 3967 and len(active) == 3744 and len(set(active.values())) == 3534
    assert set(active.values()) <= ids.keys()
    return ids, active


def dictionaries():
    catalog = text(SHARED / "WorldCatalog.luau")
    leagues = catalog.split("local leagues = {")[1].split("local clubs = {")[0]
    nation = {}
    for country, first in re.findall(r'{\s*(\d+),\s*"[^"]+",\s*\d+,\s*(\d+)\s*}', leagues):
        for team in range(int(first), int(first) + 4):
            nation[team] = int(country)
    names = re.findall(r'"([^"]+)"', catalog.split("local names = {")[1])
    assert len(names) == 32 and len(nation) == 128
    pools = {}
    for i in range(1, 17):
        nation[40 + i if i <= 8 else 128 + i] = i
        given, last = names[2 * i - 2 : 2 * i]
        pools[i] = [f"{a} {b}" for a in given.split() for b in last.split()]
    return nation, pools


def pseudonym(uid, pool, used, surnames):
    # A stable shuffle of original project vocabulary. Never derive a name
    # from a private alias or reference. Prefer distinct squad surnames.
    def order(name):
        return hashlib.sha256((uid + "/" + name).encode()).digest()

    choices = (n for n in pool if public_name_key(n) not in used)
    name = min(choices, key=lambda n: (n.split()[-1] in surnames, order(n)))
    used.add(public_name_key(name))
    surnames.add(name.split()[-1])
    return name


def assignment(cost):
    """Rectangular minimum-cost matching, one unique slot per reserve."""
    m, n = len(cost), len(cost[0])
    assert 0 < m <= n
    u, v = [0] * (m + 1), [0] * (n + 1)
    match, prev = [0] * (n + 1), [0] * (n + 1)
    for i in range(1, m + 1):
        match[0] = i
        j = 0
        dist = [float("inf")] * (n + 1)
        seen = set()
        while match[j]:
            seen.add(j)
            row = match[j]
            free = [k for k in range(1, n + 1) if k not in seen]
            for k in free:
                delta = cost[row - 1][k - 1] - u[row] - v[k]
                if delta < dist[k]:
                    dist[k], prev[k] = delta, j
            k = min(free, key=dist.__getitem__)
            step = dist[k]
            for h in seen:
                u[match[h]] += step
                v[h] -= step
            for h in free:
                dist[h] -= step
            j = k
        while j:
            match[j] = match[prev[j]]
            j = prev[j]
    return {match[j] - 1: j for j in range(1, n + 1) if match[j]}


def lineup(group, roles):
    def cost(role, slot, position):
        options = COVER[role]
        if position not in options:
            return 10**8
        # Cover the natural XI positions first. Then give similar positions
        # to excess players before going to the bench. No arbitrary fillers.
        rank = options.index(position)
        penalty = 0 if rank == 0 and slot <= 11 else 100000
        return penalty + (500 if slot > 11 else 0) + rank * 100 + slot

    result = assignment([
        [cost(r["poste"], j, role) for j, role in enumerate(roles, 1)] for r in group
    ])
    assert len(result) == len(group) == len(set(result.values()))
    starters = Counter(roles[:11])
    required = Counter(COVER[r["poste"]][0] for r in group)
    for i, slot in result.items():
        role = group[i]["poste"]
        primary = COVER[role][0]
        assert roles[slot - 1] in COVER[role], (group[i]["code"], role, slot)
        assert slot <= 11 or required[primary] > starters[primary]
    return sorted((slot, group[i]) for i, slot in result.items())


def build(source):
    owners, active = roster()
    omitted = owners.keys() - set(active.values())
    audit = rows(BUILD / "QA278/Audit/Effectif.csv")
    by_id = {r["uid"]: r for r in audit}
    assert owners.keys() == by_id.keys() and len(by_id) == len(audit)
    assert omitted == {r["uid"] for r in audit if r["places_en_match"] == "0"}
    all_slots = rows(BUILD / "QA277/Audit/Affectations-clubs-selections.csv")
    reserves = [r for r in all_slots if r["place"] == "0"]
    teams = [row[:4] for row in json.loads(text(ROOT / "scripts/portraits/teams.json"))]
    codes = {code: tid for tid, code, _, _ in teams}
    assert len(codes) == 144
    assert {100 * codes[r["code"]] + int(r["place"]): r["uid"]
            for r in all_slots if int(r["place"])} == active
    photos = json.loads(text(source))
    clubs = defaultdict(list)
    for r in reserves:
        uid = r["uid"]
        if uid not in omitted:
            continue  # Six other non-starters are already playing internationally.
        (origin,) = photos[uid]["equipes"]
        assert origin["code"] == r["code"] and origin["type"] == r["nature"]
        assert origin["equipe"] == r["equipe"] == by_id[uid]["equipes"]
        assert origin["reference"] == r["reference"] == by_id[uid]["affiliations_reference"]
        assert POSITIONS[origin["poste"]] == r["poste"]
        assert owners[uid] == codes[r["code"]]
        clubs[owners[uid]].append(r)
    assert {r["uid"] for group in clubs.values() for r in group} == omitted
    assert len(clubs) == 102 and sum(map(len, clubs.values())) == len(omitted) == 433

    country, names = dictionaries()
    used = {public_name_key(p[2]) for _, _, _, players in teams for p in players}
    for row in audit:
        used.update(public_name_key(row[k]) for k in ("nom_prive", "alias"))
    for row in photos.values():
        used.update(public_name_key(row[k]) for k in ("nom", "nom_complet"))
    code = [
        "-- Generated by scripts/portraits/reserves279/generate.py. UID lists are dense, slots need not be.",
        "local aliases = require(script.Parent.RosterNames)",
        "local byTeam, slot, role, name = {}, {}, {}, {}",
        "local function add(team, uid, position, sourceRole, label)",
        "\tlocal members = byTeam[team]",
        "\tif not members then",
        "\t\tmembers = {}",
        "\t\tbyTeam[team] = members",
        "\tend",
        "\ttable.insert(members, uid)",
        "\tslot[uid], role[uid], name[uid] = position, sourceRole, aliases[uid] or label",
        "end",
        "",
    ]
    report = []
    for tid, tag, team, players in teams:
        if tid not in clubs:
            continue
        roles = [p[1] for p in players]
        assert len(roles) == 26 and roles[:11] == "GB DG DC DC DD MDC MC MC AG BU AD".split()
        members = sorted(clubs[tid], key=lambda r: r["uid"])
        surnames = {p[2].split()[-1] for p in players}
        assert all(r["equipe"] == team for r in members)
        for slot, r in lineup(members, roles):
            uid, pos = r["uid"], r["poste"]
            label = pseudonym(uid, names[country[tid]], used, surnames)
            code.append(f'add({tid}, "{uid}", {slot}, "{pos}", "{label}")')
            report.append(dict(
                uid=uid, id=tid, code=tag, equipe=team, type=r["nature"],
                origine=r["reference"], fiche=by_id[uid]["nom_prive"], nom_en_jeu=label,
                photos=by_id[uid]["photos"], poste_source=pos, place=slot,
                poste_433=roles[slot - 1], titulaire="oui" if slot <= 11 else "non",
            ))
    code.extend([
        "",
        "for _, members in byTeam do",
        "\ttable.freeze(members)",
        "end",
        "return table.freeze({",
        "\tbyTeam = table.freeze(byTeam),",
        "\tslot = table.freeze(slot),",
        "\trole = table.freeze(role),",
        "\tname = table.freeze(name),",
        "})",
        "",
    ])
    return "\n".join(code), report


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=DEFAULT)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    output, report = build(args.source)
    if args.check:
        assert text(OUT) == output
    else:
        REPORT.mkdir(parents=True, exist_ok=True)
        with (REPORT / "Origines.csv").open("w", newline="", encoding="utf-8-sig") as file:
            writer = csv.DictWriter(file, fieldnames=report[0], delimiter=";")
            writer.writeheader()
            writer.writerows(report)
        OUT.write_text(output, encoding="utf-8", newline="\n")
    print("Réservistes", len(report), "équipes", len({r["id"] for r in report}))
    print(Counter(r["type"] for r in report), "Titulaires", sum(r["place"] <= 11 for r in report))
    print("Postes 4-3-3", Counter(r["poste_433"] for r in report))


if __name__ == "__main__":
    main()
