"""Reconcile private references, game registrations and individual Studio results.

Run from the root with Pillow. No network access, no changes to source photos.
python scripts/portraits/inventory269.py          # full census and image check
python scripts/portraits/inventory269.py --resume # merge current Studio checkpoints

Inventaire-etapes.json contains a mapping from portrait ID to any subset of
model, hair, textures, integration, visual. Each value is a human-readable
status. Never mark a face verified based on the presence of its source recipe.
"""

import argparse
import csv
import hashlib
import io
import json
import os
import re
from collections import Counter, defaultdict
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

BASE = Path(__file__).parent
SHARED = Path("src/shared")
ROOT = Path(os.environ.get("PA_WORK", "build/QA269")).resolve()
SOURCE = Path(os.environ.get(
    "PA_SOURCE", Path.home() / "Downloads/PLEIN-AXE-Photos-Joueurs-3D/PLEIN-AXE"
)).resolve()
V3 = SOURCE.parent.parent / "PLEIN-AXE-References-3D-V3"
STATUSES = ("model", "hair", "textures", "integration", "visual")
STATUS_FR = ("Modélisation", "Cheveux", "Textures", "Intégration", "Validation visuelle")
REASON = {"back": "Dos", "multiple": "Plusieurs visages",
          "unresolved": "Sans détection", "angle_or_size": "Angle ou taille",
          "geometry": "Géométrie insuffisante"}


def load(path):
    return Path(path).read_text(encoding="utf-8-sig")


def read(path):
    return json.loads(load(path))


def write(name, obj):
    dst = ROOT / ("Inventaire" + name)
    tmp = dst.with_suffix(dst.suffix + ".tmp")
    if dst.suffix == ".csv":
        with tmp.open("w", encoding="utf-8-sig", newline="") as stream:
            csv.writer(stream, delimiter=";").writerows(obj)
    else:
        tmp.write_text(json.dumps(obj, ensure_ascii=False, allow_nan=False, indent=2), encoding="utf-8")
    tmp.replace(dst)


def mapping(items, label):
    rows = list(items)
    out = dict(rows)
    if len(rows) != len(out):
        raise ValueError(f"{label} contient des clés dupliquées")
    return out


def checks(test, message):
    if not test:
        raise ValueError(message)


def luau_map(path):
    return re.findall(r'\["([^"]+)"\] = "(.+?)",?$', load(path), re.M)


def collect():
    indices = [load(SHARED / name) for name in ("PortraitData/Owner.luau",
                                                "RosterData/Extra.luau",
                                                "PortraitData/Bindings.luau")]
    owners = mapping(((k, int(i)) for txt in indices for k, i in
                      re.findall(r'\["([^"]+)"\] = (\d+)', txt)), "Répertoire")
    slots = mapping(((int(slot), k) for txt in indices for slot, k in
                     re.findall(r'\[(\d+)\] = "([^"]+)"', txt)), "Affectations")
    recipes = mapping(((k, (int(p.stem), v)) for p in (SHARED / "RosterData").glob("[0-9]*.luau")
                       for k, v in luau_map(p)), "Recettes")
    anchors = mapping(((k, (int(p.stem), v)) for p in (SHARED / "PortraitData").glob("[0-9]*.luau")
                       for k, v in luau_map(p)), "Portraits")
    checks(recipes.keys() == owners.keys(), "Recettes ou champs du catalogue manquants")
    for k, owner in owners.items():
        checks(recipes[k][0] == (owner+7)//8, "Page de recette erronée " + k)
        if k in anchors:
            checks(anchors[k][0] == owner, "Page de référence erronée " + k)
    teams = {i: (code, name, roster) for i, code, name, roster, _ in read(BASE / "teams.json")}
    fields = mapping((((int(i), k), (int(slot), pos, number)) for k, i, slot, pos, number, _ in
                      (s.split("|") for s in load("tests/Directory.luau").splitlines()
                       if s.count("|") == 5)), "Répertoire de la galerie")
    cards = defaultdict(list)
    roles = Counter()
    for i, (code, name, roster) in teams.items():
        for n, (player, position, game_name) in enumerate(roster, 1):
            k = slots[i*100+n]
            loc, ref, number = fields.get((i, k), (n, "", ""))
            checks(loc == n, "Numéro d'affectation incohérent " + k)
            role = ("Titulaire" if n <= 11 else "Remplaçant" if n <= 16 else
                    "Réserve" if n <= 21 else "Jeune")
            roles[role] += 1
            cards[k].append(dict(index=i, code=code, name=name, slot=n, role=role, position=position,
                                 referencePosition=ref, number=number, gameId=player, gameName=game_name))
    for (i, k), (slot, ref, number) in fields.items():
        if slot:
            checks(slots[i*100+slot] == k, "Affectation absente " + k)
        else:
            code, name, _ = teams[i]
            cards[k].append(dict(index=i, code=code, name=name, slot=0, role="Hors des 26",
                                 position=ref, referencePosition=ref, number=number))
    checks(len(slots) == sum(roles.values()), "Places hors des effectifs")
    checks(cards.keys() == owners.keys(), "Une fiche n’a pas d’équipe")
    active = Counter(slots.values())
    stats = dict(catalogue=len(cards), teams=len(teams), slots=len(slots), positions=roles,
                 assigned=len(active), galleryOnly=len(cards)-len(active),
                 goalkeeperSlots=sum(t["position"]=="GB" for row in cards.values() for t in row if t["slot"]),
                 goalkeeperIds=sum(any(t["position"]=="GB" and t["slot"] for t in row) for row in cards.values()),
                 doubleRegistration=sum(n>1 for n in active.values()), uniqueRecipes=len({v for _, v in recipes.values()}))
    return cards, stats


def inspect(source):
    from PIL import Image, ImageStat
    raw = Path(source["path"]).read_bytes()
    digest = hashlib.sha256(raw).hexdigest()
    checks(digest == source.get("sha256", digest), "Empreinte invalide " + source["path"])
    with Image.open(io.BytesIO(raw)) as im:
        im.load()
        checks(tuple(source.get("size", im.size)) == im.size, "Dimensions inattendues " + source["path"])
        # A document usable for orientation or hairstyle can be unsuitable
        # for face fitting. Audit it without pretending its pose is frontal.
        thumb = im.convert("RGBA" if "transparency" in im.info else "RGB")
        thumb.thumbnail((96, 96))
        st = ImageStat.Stat(thumb.convert("L"))
        source.update(sha256=digest, size=list(im.size), contrast=round(st.stddev[0], 2))
    return source


def images(players, audit, v3):
    catalogue = mapping(((row["Chemin local"], row) for row in
                         csv.DictReader(io.StringIO(load(SOURCE / "Inventaire.csv")), delimiter=";")),
                        "Fichiers déclarés")
    files = []
    for key, row in players.items():
        scan = {p["path"]: p for p in audit[key]["photos"]}
        for p in row["photos"]:
            name, digest = p["fichier"], p["sha256"]
            rec = catalogue.pop(name)
            a = scan.pop(name)
            checks(rec["Identifiant"] == key and digest == rec["SHA-256"] == a["sha256"],
                   "Référence incohérente " + key)
            path = (SOURCE / name).resolve()
            checks(path.is_relative_to(SOURCE / "Images"), "Chemin extérieur " + key)
            files.append(dict(id=key, path=str(path), sha256=digest, size=[p["largeur"], p["hauteur"]],
                              tag=p["vue"], origin="Joueurs.json", fitted=a["used"],
                              reason=REASON.get(a.get("reason"), ""), quality=a["quality"],
                              source=rec["Page de provenance"]))
        checks(not scan, "Anciennes références à reclasser " + key)
        for ref in v3.get(key, {}).get("exemples", []):
            name = ref.get("image", "")
            if not name.startswith("portraits/"):
                continue
            path = (V3 / name).resolve()
            checks(path.is_relative_to(V3 / "portraits") and path.name.startswith(key+"_"),
                   "Photo secondaire incohérente " + key)
            files.append(dict(id=key, path=str(path), tag=ref["angle"], origin="V3", fitted=False,
                              reason="Vue complémentaire", source=ref.get("source", "")))
    checks(not catalogue, "Fichiers sans fiche")
    known = {f["path"] for f in files}
    checks({str(f.resolve()) for f in (SOURCE / "Images").rglob("*") if f.is_file()} <= known,
           "Vérifier les images hors index")
    # Two files in the secondary local collection carry an ID in the filename
    # but lack a source declaration. Do not silently link them to a player.
    unlinked = [dict(path=str(path), origin="V3", candidate=path.stem.split("_")[0])
                for path in (V3 / "portraits").glob("*") if path.is_file() and str(path) not in known]
    write("-a-confirmer.json", [inspect(item) for item in unlinked])
    result = defaultdict(list)
    with ThreadPoolExecutor(max_workers=4) as pool:
        for img in pool.map(inspect, files):
            result[img["id"]].append(img)
    return result


def refit():
    """Re-check all registered image measurements in restartable batches.

    Reuse the fitting criteria of photo_audit.py. Check every source against
    the original manifest instead of trusting a cached measurement by ID.
    """
    from photo_audit import entry, people

    dst = ROOT / "Inventaire-mesures.json"
    out = read(dst) if dst.exists() else {}
    pending = []
    for uid, player in people.items():
        old = out.get(uid, {}).get("photos", [])
        if uid not in out or [(p["path"], p["sha256"]) for p in old] != [
            (p["fichier"], p["sha256"]) for p in player["photos"]
        ]:
            pending.append(uid)
    for n, uid in enumerate(pending, 1):
        out[uid] = entry(uid, people[uid]["photos"])
        if n % 200 == 0 or n == len(pending):
            write("-mesures.json", out)
            print(f"{n} / {len(pending)}", flush=True)
    return out


def census(remeasure=False):
    cards, stats = collect()
    players = read(SOURCE / "Joueurs.json")
    audit = read("build/QA265/photo_audit.json")
    if remeasure:
        audit.update(refit())
    alias = read("build/QA265/aliases.json")
    v3 = read(V3 / "joueurs_avec_photos.json") if (V3 / "joueurs_avec_photos.json").exists() else []
    more = mapping(((s["id"], s) for s in v3), "Compléments")
    absent = {r["Identifiant"] for r in csv.DictReader(io.StringIO(load(SOURCE / "Sans-photo.csv")), delimiter=";")}
    checks(players.keys() <= cards.keys() and set(audit) == set(cards), "Périmètre modifié")
    checks(absent == {k for k, v in players.items() if not v["photos"]}, "Registre Sans-photo à revoir")
    checks(all(more[k]["nom"] == players[k]["nom"] for k in more), "Identités V3 mal appariées")
    photos = images(players, audit, more)
    names = defaultdict(list)
    full = defaultdict(list)
    for uid, rec in players.items():
        names[rec["nom"]].append(uid)
        full[rec["nom_complet"]].append(uid)
    records = {}
    for uid in sorted(cards):
        team = cards[uid]
        ref = players.get(uid, {})
        name = ref.get("nom") or team[0]["gameName"]
        details = photos[uid]
        main = audit[uid]["best"]
        paths = [d["path"] for d in details]
        best = str((SOURCE / main).resolve()) if main else (paths[0] if paths else None)
        checks(not best or best in paths, "Photo principale absente " + uid)
        records[uid] = dict(
            name=name, fullName=ref.get("nom_complet", name), alias=alias.get(uid, name),
            team=team[0]["name"], teams=team, source="Joueurs.json" if ref else "Création du jeu",
            referenceTeams=ref.get("equipes", []), sourcePage=more.get(uid, {}).get("source", ""),
            best=best, photos=paths, photoDetails=details, measured=audit[uid]["used"],
            homonyms=[k for k in names.get(name, []) if k != uid] if ref else [],
            sameFullName=[k for k in full.get(ref.get("nom_complet"), []) if k != uid],
            slots=sum(bool(t["slot"]) for t in team),
        )
    all_files = [f for row in records.values() for f in row["photoDetails"]]
    stats.update(
        sourceIdentities=len(players), originalGameIds=len(cards)-len(players), missingReferencePhotos=len(absent),
        doubleReferenceRegistration=sum(len(p["equipes"]) > 1 for p in players.values()),
        sameSportNameGroups=sum(len(v)>1 for v in names.values()),
        sameFullNameGroups=sum(len(v)>1 for v in full.values()),
        photoFiles=Counter(img["origin"] for img in all_files),
        uniquePhotoFiles=len({img["sha256"] for img in all_files}),
        illustrated=sum(bool(x["photos"]) for x in records.values()),
        measuredPhotos=sum(x["measured"] for x in records.values()),
        measuredIdentities=sum(x["measured"] > 0 for x in records.values()),
        otherViews=Counter(img["reason"] for img in all_files if not img["fitted"]),
        activeWithoutPhoto=sum(x["slots"]>0 and not x["photos"] for x in records.values()),
    )
    write("-base.json", dict(rows=records, totals=stats))
    return records, stats


def publish(rows, totals):
    progress = ROOT / "Inventaire-etapes.json"
    updates = read(progress) if progress.exists() else {}
    checks(updates.keys() <= rows.keys(), "Résultats sans ID du catalogue")
    header = ["Identifiant", "Nom", "Nom complet", "Nom local", "Équipe", "Poste", "Rôle",
              "Référence", "Photos locales", "Photos mesurées", *STATUS_FR, "Photo principale",
              "Toutes les photos", "Inscriptions dans le jeu", "Homonymes", "Nom complet identique",
              "Page de référence"]
    table = [header]
    for k, r in rows.items():
        status = updates.get(k, {})
        for field in STATUSES:
            r[field] = status.get(field) or "À vérifier en 2.69"
        def join(field):
            return " / ".join(t[field] for t in r["teams"])
        table.append([k, r["name"], r["fullName"], r["alias"], join("name"), join("position"), join("role"),
                      r["source"], len(r["photos"]), r["measured"], *(r[x] for x in STATUSES), r["best"],
                      " | ".join(r["photos"]), r["slots"], " ".join(r["homonyms"]),
                      " ".join(r["sameFullName"]), r["sourcePage"]])
    totals["status"] = {field: Counter(r[field] for r in rows.values()) for field in STATUSES}
    write(".json", rows)
    write(".csv", table)
    write("-sans-photo.csv", [header] + [r for r in table[1:] if not r[8]])
    write("-synthese.json", totals)
    print(json.dumps(totals, ensure_ascii=False))


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    mode = cli.add_mutually_exclusive_group()
    mode.add_argument("--resume", action="store_true", help="Réutiliser le dernier recensement de fichiers")
    mode.add_argument("--measure", action="store_true", help="Recalculer les repères avec les outils de photo_audit")
    args = cli.parse_args()
    ROOT.mkdir(parents=True, exist_ok=True)
    if args.resume:
        base = read(ROOT / "Inventaire-base.json")
        publish(base["rows"], base["totals"])
    else:
        publish(*census(args.measure))


if __name__ == "__main__":
    main()
