"""Compile only the hair recipe. The photographer's files, labels and review notes stay local."""

import argparse
import csv
import json
import re
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
AUDIT = ROOT / "build/QA277/Audit"
LOCAL = ROOT / "build/QA278"
STYLES = "0b1567f9mwlk2348pqdtr"
FADES = [
    "classic",
    "skinFade",
    "lowFade",
    "midFade",
    "highFade",
    "lowTaper",
    "midTaper",
    "highTaper",
    "burstFade",
]
KEYS = ["length", "front", "opening", "volume", "width", "sweep", "rows", "density"]
PILOTS = set(
    re.findall(
        r"^\s+(\w+) = \{",
        (ROOT / "src/shared/PilotRecipes.luau").read_text(encoding="utf-8"),
        re.MULTILINE,
    )
)
assert len(PILOTS) == 8


def read(path):
    return json.loads(path.read_text(encoding="utf-8-sig"))


def csvrows(name):
    with (AUDIT / name).open(encoding="utf-8-sig") as file:
        return list(csv.DictReader(file, delimiter=";"))


def compile_one(item, review):
    c = item["config"].copy()
    s = review.get("style", c["style"])
    if s != c["style"]:
        # A cropped portrait mislabelled as braids must not inherit the length of a tail.
        c.update(
            style=s,
            front=100,
            opening=42,
            length=95,
            volume=100,
            width=100,
            fade="classic" if s in "wm9klftqrd8" else "midFade",
            tips="",
        )
    c.update({k: v for k, v in review.items() if k in c or k == "density"})
    if s == "0":
        c.update(length=0, density=0)
    if s == "b":
        c.setdefault("density", round(min(99, max(20, 1.29 * c["length"] - 23))))
    c.setdefault("density", 100)
    assert s in STYLES and c["fade"] in FADES, (item["uid"], s, c)
    assert all(0 <= c[k] + (100 if k == "sweep" else 0) <= 255 for k in KEYS), c
    assert c["length"] <= 180 and abs(c["sweep"]) <= 100 and 2 <= c["rows"] <= 20, c
    for k in ("color", "tips"):
        if k == "tips" and not c[k]:
            continue
        rgb = c[k].lstrip("#").upper()
        assert re.fullmatch("[0-9A-F]{6}", rgb), c
        # Reject a strongly blue/lilac cast on neutral fibres.
        r, g, b = bytes.fromhex(rgb)
        if b > min(r, g) + 12 and b > g + 9:
            b = min(r, g) + 4
            r = min(r, g + 10)
        c[k] = bytes((r, g, b)).hex().upper()
    data = (
        s
        + str(FADES.index(c["fade"]))
        + bytes(
            [item["previous"]]
            + [round(c[k]) + (100 if k == "sweep" else 0) for k in KEYS]
        ).hex()
    )
    return c, data + c["color"] + c["tips"]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--draft", action="store_true")
    args = parser.parse_args()
    src = {p["uid"]: p for p in read(AUDIT / "Affectations.json")["players"]}
    names = {r["style"]: r["libelle"] for r in csvrows("Codes.csv")}
    assert len(src) == 3967
    check = {}
    for stem in ("conflits", "long", "tresses", "courts", "textures", "raies"):
        path = LOCAL / (stem + ".json")
        if args.draft and not path.exists():
            continue
        part = read(path)
        assert not check.keys() & part.keys(), sorted(check.keys() & part.keys())[:5]
        check.update(part)
    tweaks = (
        read(LOCAL / "Finitions.json") if (LOCAL / "Finitions.json").exists() else {}
    )
    baseline = {row["uid"]: row for row in csvrows("Reglages.csv")}
    assert set(baseline) == PILOTS
    output, audit = {}, []
    for row in csvrows("Effectif.csv"):
        uid = row["uid"]
        p = src[uid]
        assert int(row["previous"]) == p["previous"]
        assert re.fullmatch(r"[A-Z][0-9-]+", uid), uid
        if not p["references"]:
            assert uid not in check
            row.update(
                decision="Coupe actuelle conservée", validation_visuelle="Sans photo"
            )
        elif uid in PILOTS:
            pilot = baseline[uid]
            row.update(
                validation_visuelle="Pilote approuvé",
                decision=names[row["style_pilote"]],
                observation=pilot["observations"],
                limites=pilot["incertitudes"],
            )
            row.update({k: pilot[k] for k in KEYS + ["fade", "style", "color", "tips"]})
        else:
            assert uid in check or args.draft, uid
            change = {**check.get(uid, {}), **tweaks.get(uid, {})}
            c, output[uid] = compile_one(p, change)
            row.update(
                decision=names[c["style"]],
                validation_visuelle="Photos examinées"
                if uid in check
                else "Proposition automatique",
            )
            row.update(c)
            row["observation"] = (
                change.get("note") or "Silhouette compatible avec la famille proposée"
                if uid in check
                else "À contrôler"
            )
            row["limites"] = (
                "Nuque, arrière et côtés non visibles estimés. Contrôle du portrait distinct du test de rendu."
            )
        audit.append(row)
    assert (
        len(output) == 3726
        and len(audit) == 3967
        and set(src) == {r["uid"] for r in audit}
    )
    if not args.draft:
        assert len(check) == len(output) and check.keys() == output.keys()
    # La sélection des témoins ne prouve pas qu’une capture a été faite.
    captures = {}
    for series, count, label in [
        ("Apres", 16, "Avant/après"),
        ("Terrain", 11, "Onze contre onze"),
        ("Verif", 1, "Contrôle ciblé"),
    ]:
        for index in range(1, count + 1):
            stem = LOCAL / f"{series}{index}"
            if not (stem.with_suffix(".json").exists() and stem.with_suffix(".jpg").exists()):
                continue
            for record in read(stem.with_suffix(".json")):
                captures.setdefault(record[0], []).append(f"{label} · {stem.name}")
    for r in audit:
        r["controle_Studio"] = " / ".join(captures.get(r["uid"], [])) or "Hors échantillon multi-angle"
    assert check.keys() <= output.keys() and tweaks.keys() <= output.keys()
    base = LOCAL / "Audit"
    base.mkdir(exist_ok=True)
    with (base / "Effectif.csv").open("w", encoding="utf-8-sig", newline="") as f:
        writer = csv.DictWriter(
            f,
            fieldnames=list(dict.fromkeys(k for row in audit for k in row)),
            delimiter=";",
        )
        writer.writeheader()
        writer.writerows(audit)
    out = ROOT / "src/shared/RosterHairData.luau"
    data = "-- Generated by scripts/portraits/coiffures278/generate.py. No faces or source files.\n-- stylua: ignore\nreturn table.freeze({\n"
    data += "".join(
        f'\t["{uid}"]="{value}",\n' for uid, value in sorted(output.items())
    )
    data += "})\n"
    assert len(data) < 190000
    if not out.exists() or out.read_text(encoding="utf-8") != data:
        out.write_text(data, encoding="utf-8", newline="\n")
    print(len(check), len(output), len(data), Counter(x[0] for x in output.values()))
    print(
        "Écarts à la proposition",
        sum(src[k]["config"]["style"] != v[0] for k, v in output.items()),
    )


if __name__ == "__main__":
    main()
