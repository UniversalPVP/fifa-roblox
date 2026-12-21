"""Private local review. Run at the root of the untouched production checkout.

Outputs stay under build/QA277/Audit; no network, Git operation or game writes.
This audit describes source photographs and the unmodified roster only.
The checks never treat a matching family or a low review score as visual approval.
"""

import csv
import hashlib
import html
import json
import re
import sys
import tempfile
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from copy import deepcopy
from pathlib import Path

from PIL import Image

ROOT = Path.cwd()
WORK = ROOT / "build/QA277"
OUT = WORK / "Audit"
PACK = WORK / "Pack"
sys.path.insert(0, str(ROOT / "scripts/portraits"))
import inventory269
import trace272

# Source review only. The first file in each tuple is the silhouette reference.
# No source photo is copied or sent elsewhere.
PILOTS = {
    "J411975": (
        "d",
        "J411975_01.jpg",
        "Vanilles libres noir brun. Deux brins décalés vers la gauche de l’image, le plus épais atteint le sourcil. Front ouvert au centre. Les mèches latérales contournent les oreilles et se terminent en courbes irrégulières.",
        "Torsion bien visible. Le nombre de brins, les attaches et la longueur derrière la nuque restent estimés.",
    ),
    "J1193405": (
        "p",
        "J1193405_01.jpg",
        "Tresses plaquées à faible relief. Bord frontal légèrement arrondi, golfes nets, dégradé haut au-dessus des oreilles. La vue de face plus rapprochée donne le relief et la vue en maillot confirme le faible volume.",
        "Impossible de compter les rangées avec certitude. La trajectoire au sommet, la sortie à la nuque et la longueur libre sont estimées.",
    ),
    "J648779": (
        "t",
        "J648779_01.png",
        "Locks noires courtes épaisses, front entrevu par intervalles. Deux mèches presque verticales sont groupées à droite du centre de l’image. À gauche, des mèches plus obliques. Les extrémités divergent vers les tempes.",
        "Extrémités latérales partiellement coupées. Dessous des attaches et longueur exacte derrière les oreilles estimés.",
    ),
    "J1390649": (
        "t",
        "J1390649_01.jpg",
        "Locks plus longues, front ouvert, départ médian irrégulier. Un brin fin longe l’œil à gauche de l’image. Les autres encadrent les joues et arrivent jusqu’au menton. Miel sur des hauteurs variées, avec des brins restés foncés.",
        "Certaines pointes latérales sont hors cadre. Le nombre de brins clairs, les attaches et la nuque sont estimés. Les reflets froids ne sont pas repris en teinture.",
    ),
    "J1004725": (
        "5",
        "J1004725_01.jpg",
        "Crop sombre court et texturé. Le volume se concentre sur le dessus et la courte frange en biais. Fondu régulier sur la tempe visible et oreille découverte.",
        "Vue oblique. La tempe opposée et le dégradé de nuque sont estimés. Le cadrage rend le volume supérieur incertain.",
    ),
    "J315253": (
        "7",
        "J315253_01.jpg",
        "Raie latérale à droite de l’image, côté gauche du joueur. Les mèches courtes, brun cendré, sont peignées vers la gauche de l’image. Dégradé visible au-dessus des oreilles. La seconde vue confirme ce sens et ces contours.",
        "Hauteur arrière et nuque estimées. Teinte de la première photo, la seconde est plus lumineuse. Le code l du pack contredisait les deux photos.",
    ),
    "J127189": (
        "b",
        "J127189_01.jpg",
        "Crépu très court dense, sombre jusque sur le sommet. Ligne légèrement arrondie, tempe dégradée. La seconde vue confirme la texture mais montre une coupe un peu plus courte.",
        "Densité choisie sur la vue frontale. Nuque estimée et longueur exacte variable selon la date.",
    ),
    "J182893": (
        "b",
        "J182893_01.jpg",
        "Rasage de très près. Des follicules séparés restent visibles sur le sommet et se raréfient sur les côtés. Quasiment aucun volume supplémentaire. Laisser voir la teinte naturelle du crâne.",
        "La longueur est inférieure à la précision du portrait. L’arrière est estimé. Ne pas supprimer la ponctuation du sommet.",
    ),
}


def write_json(name, data):
    (OUT / name).write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")


def write_csv(name, rows):
    with (OUT / name).open("w", encoding="utf-8-sig", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=list(rows[0]), delimiter=";")
        writer.writeheader()
        writer.writerows(rows)


def inspect(rec):
    uid, meta = rec
    p = Path(meta["path"]).resolve()
    assert p.stem.split("_")[0] == uid and meta["id"] == uid, p
    digest = hashlib.sha256(p.read_bytes()).hexdigest()
    assert digest == meta["sha256"], p
    with Image.open(p) as im:
        im.load()
        assert tuple(meta["size"]) == im.size, p
    return {
        "uid": uid,
        "fichier": p.name,
        "origine": meta["origin"],
        "page": meta["source"],
        "chemin": str(p),
        "dimensions": " × ".join(map(str, meta["size"])),
        "sha256": digest,
    }


def measured_looks():
    # Use the existing Luau observer without running its historical Git comparison.
    with tempfile.TemporaryDirectory(dir=OUT) as tmp:
        trace272.ROOT = Path(tmp)
        file = trace272.evaluate(
            str(ROOT / ".tools/luau/luau.exe"), trace272.sources(None), "Production"
        )
        rows = [json.loads(line) for line in file.read_bytes().splitlines()]
        looks = {r["uid"]: r["final"] for r in rows}
        assert len(looks) == len(rows)
        return looks


def main():
    OUT.mkdir(exist_ok=True, parents=True)
    pack = json.loads((PACK / "Affectations.json").read_bytes())
    inventory = json.loads((ROOT / "build/QA275/Inventaire.json").read_bytes())
    cards, stats = inventory269.collect()
    looks = measured_looks()
    assert len(cards) == len(pack["players"]) == 3967
    assert {r["uid"] for r in pack["players"]} == cards.keys() == looks.keys() == inventory.keys()
    styles = pack["styles"]
    # Preserve the three numbering schemes independently.
    src = (ROOT / "src/shared/HairProfiles.luau").read_text(encoding="utf-8")
    keys = src.split("local cuts = {")[1].split("}")[0]
    codes = {code: int(num) for code, num in re.findall(r'(?:\[")?(\w)(?:"\])? = (\d+)', keys)}
    assert styles.keys() - codes.keys() == {"q", "r"}
    mapping = []
    for code, (title, _, base) in sorted(styles.items(), key=lambda entry: entry[1][2]):
        mapping.append(
            {
                "style": code,
                "base": base,
                "libelle": title,
                "coupe_repli_HairProfiles": codes.get(code, "Sans équivalent direct"),
            }
        )
    write_csv("Codes.csv", mapping)
    roots = [
        Path.home() / "Downloads/PLEIN-AXE-Photos-Joueurs-3D/PLEIN-AXE/Images",
        Path.home() / "Downloads/PLEIN-AXE-References-3D-V3/portraits",
        ROOT / "build/QA275/References",
    ]
    paths = {p.resolve() for d in roots for p in d.rglob("*") if p.is_file()}
    linked = {Path(p).resolve() for row in inventory.values() for p in row["photos"]}
    assert linked <= paths
    candidates = sorted(paths - linked)
    write_json(
        "Sans-declaration.json",
        [
            {
                "fichier": p.name,
                "candidat": p.stem.split("_")[0],
                "statut": "Hors inventaire. Ne pas affecter sur la seule foi du nom de fichier.",
            }
            for p in candidates
        ],
    )
    with ThreadPoolExecutor(max_workers=4) as pool:
        photos = list(
            pool.map(inspect, [(u, d) for u, i in inventory.items() for d in i["photoDetails"]])
        )
    assert len({d["sha256"] for d in photos}) == len(linked) == len(photos)
    write_csv("Sources.csv", photos)
    write_json("photos.json", {uid: inventory[uid]["photos"] for uid in PILOTS})
    choices = deepcopy(pack)
    fix = next(row for row in choices["players"] if row["uid"] == "J315253")
    assert fix["config"]["style"] == "l" and fix["previous"] == 34
    fix["config"].update(style="7", sweep=-65)
    write_json("Affectations.json", choices)
    write_json("Reglages-raie.json", {"version": 1, "players": {"J315253": fix["config"]}})
    assert sum(a != b for a, b in zip(pack["players"], choices["players"])) == 1
    rows = []
    teams = []
    pilot_rows = {}
    variants = Counter()
    for rec in pack["players"]:
        uid = rec["uid"]
        given = inventory[uid]
        current = looks[uid]
        refs = given["referenceTeams"]
        assert rec["name"] == given["name"] and rec["alias"] == given["alias"]
        assert sorted(rec["references"]) == sorted(Path(p).name for p in given["photos"])
        assert sorted(rec["clubs"]) == sorted(e["reference"] for e in refs)
        assert cards[uid] == given["teams"]
        assert rec["previous"] == current["cut"]
        assert bool(rec["references"]) == (rec["review"] != 3)
        registered = sum(bool(t["slot"]) for t in cards[uid])
        expected = sorted(t["name"] for t in cards[uid])
        if sorted(rec["teams"]) != expected:
            assert uid.startswith("R") and not rec["teams"]
            variants["equipes_omises_par_le_pack"] += 1
        if bool(registered) != rec["active"]:
            variants["champ_active_different_des_places_en_match"] += 1
        for t in cards[uid]:
            origin = next((x for x in refs if x["code"] == t["code"]), None)
            assert origin or uid.startswith("R")
            teams.append(
                {
                    "uid": uid,
                    "alias": given["alias"],
                    "equipe": t["name"],
                    "code": t["code"],
                    "nature": origin["type"] if origin else "Club original",
                    "reference": origin["reference"] if origin else "",
                    "place": t["slot"],
                    "role": t["role"],
                    "poste": t["position"],
                }
            )
        code = rec["config"]["style"]
        assert code in styles
        current_family = current.get("category")
        difference = current_family and code != current_family
        conflict = []
        if difference:
            variants["famille_differente"] += 1
            conflict.append("Famille du pack différente du jeu")
        if "Photos différentes" in rec["reason"]:
            variants["photos_differentes"] += 1
            conflict.append("Références divergentes signalées par le pack")
        if not current_family and rec["references"]:
            variants["photos_sans_famille_mesuree"] += 1
        if uid in PILOTS:
            group = "Photos examinées"
        elif not rec["references"]:
            group = "Sans photo"
        elif conflict:
            group = "Conflit à examiner"
        else:
            group = "Proposition automatique"
        review = PILOTS.get(uid)
        selection = review[0] if review else ""
        rows.append(
            {
                "uid": uid,
                "alias": given["alias"],
                "nom_prive": given["name"],
                "groupe": group,
                "validation_visuelle": "En attente" if review else "Non examinée",
                "places_en_match": registered,
                "equipes": " | ".join(expected),
                "affiliations_reference": " | ".join(rec["clubs"]),
                "photos": len(rec["references"]),
                "review": rec["review"],
                "reserves": " | ".join(rec["reason"]),
                "conflit": " | ".join(conflict),
                "famille_jeu": current_family or "Non renseignée",
                "previous": rec["previous"],
                "style_pack": code,
                "base_pack": styles[code][2],
                "style_pilote": selection,
                "decision": styles[selection][0] if review else "Conserver la coupe du jeu",
            }
        )
        if review:
            assert review[1] in rec["references"]
            pilot_rows[uid] = {
                "uid": uid,
                "alias": given["alias"],
                "selection": styles[selection][2],
                "style": selection,
                "previous": rec["previous"],
                "pack": styles[code][2],
                "reference_principale": review[1],
                "toutes_les_vues": " | ".join(rec["references"]),
                "observations": review[2],
                "incertitudes": review[3],
                "accord_visuel": "En attente",
            }
    write_csv("Effectif.csv", rows)
    write_csv("Affectations-clubs-selections.csv", teams)
    write_csv("Pilotes.csv", [pilot_rows[u] for u in PILOTS])
    statuses = Counter(r["groupe"] for r in rows)
    stats.update(
        groupes=statuses,
        ecarts=variants,
        priorites=Counter(r["review"] for r in rows),
        fichiers_distincts=len(photos),
        fichiers_non_declares=len(candidates),
        vues_examinees=sum(len(inventory[u]["photos"]) for u in PILOTS),
        confirmations_utilisateur=0,
    )
    write_json("Synthese.json", stats)
    gallery(inventory, pilot_rows, stats)
    print(json.dumps(stats, ensure_ascii=False))


def gallery(inventory, pilots, stats):
    intro = """<!doctype html><html lang="fr"><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>PLEIN AXE · Audit privé des coiffures</title>
<style>
*{box-sizing:border-box}body{margin:auto;padding:3vw;max-width:1180px;background:#0c1919;color:#edf4f0;font:16px/1.53 system-ui}
strong,a{color:#92fdb7}header,figcaption{font-size:13px;font-weight:650}h1{font-size:clamp(25px,4vw,47px);line-height:1.04}
h2{font-size:clamp(20px,3vw,26px);border-top:1px solid #345447;padding-top:1rem}
p{max-width:85ch}nav{display:flex;flex-wrap:wrap;gap:8px 20px}
section{display:flex;flex-wrap:wrap;gap:12px}figure{margin:0}img{background:#e2ebea;max-width:90vw;width:320px;height:340px;object-fit:contain}
small{color:#b4cac1}li{margin-bottom:6px}
</style><header>PLEIN AXE　/　DOCUMENT DE TRAVAIL PRIVÉ</header>
<h1>Revue des huit pilotes</h1>
<p>Les photos restent sur ce poste. Ouvrir une image pour consulter l’original.
Cette revue sert à choisir les volumes à sculpter. Les huit coiffures restent soumises à l’accord visuel du propriétaire.</p>
<nav>"""
    links = {
        "Effectif.csv": "Les 3 967 fiches",
        "Pilotes.csv": "Décisions pilotes",
        "Affectations-clubs-selections.csv": "Clubs et sélections",
        "Sources.csv": "Sources",
        "Codes.csv": "Codes de coupe",
        "Synthese.json": "Décompte",
        "Sans-declaration.json": "Fichiers sans déclaration",
    }
    sections = [intro] + [f'<a href="{name}">{label}</a>' for name, label in links.items()]
    sections.append("</nav><h2>Couverture de la passe</h2><ul>")
    sections.extend(f"<li>{k} · {v}</li>" for k, v in stats["groupes"].items())
    sections.append(f"""</ul><p>Le contrôle des fichiers couvre {stats["fichiers_distincts"]} images distinctes.
L’examen visuel concerne les {stats["vues_examinees"]} photos des pilotes.
Un conflit regroupe les écarts entre famille mesurée et suggestion, ou les divergences entre photos signalées par le pack.
Les pilotes et les fiches sans photo priment dans le classement. Les conflits restent visibles dans la colonne dédiée.
Sans famille mesurée, aucune différence de style n’est déduite du seul numéro de coupe.</p>
<p>Les {stats["teams"]} équipes regroupent {stats["slots"]} places pour {stats["assigned"]} joueurs différents.
{stats["doubleRegistration"]} joueurs ont deux places. {stats["galleryOnly"]} autres sont disponibles exclusivement en galerie.
La colonne <em>active</em> du pack inclut également ces derniers. Les équipes absentes des fiches des 68 créations
sont reprises des affectations réelles. Deux fichiers V3 sans déclaration sont conservés à part.</p>
<p>La colonne <em>style</em> indique la famille du pack. Le numéro en tête de fichier identifie le modèle.
La colonne <em>previous</em> garde le numéro historique du jeu. Le modèle 05 porte par exemple le code 7,
et le numéro 34 dans le jeu. Le code 0 et le code b partagent le numéro de repli 13.
Les codes q et r ne disposent pas de correspondance directe dans HairProfiles.
La priorité <em>review</em> ordonne le travail et ne dit rien du niveau de ressemblance.</p>
<p>Le <a href="Affectations.json">catalogue corrigé</a> diffère du fichier de départ uniquement pour J315253.
Dans l’atelier du pack, charger le <a href="Reglages-raie.json">réglage de raie</a> pour tester le sens du peigne.
Les autres volumes proposés ci-dessous restent des choix d’étude séparés des réglages du pack.</p>""")
    for uid, r in pilots.items():
        rec = inventory[uid]
        sections.append(
            f"<h2>{html.escape(rec['name'])} · {uid}</h2><p><strong>{r['selection']} · {r['style']}</strong> · {html.escape(rec['team'])}</p><section>"
        )
        for src in rec["photos"]:
            path = Path(src)
            url = html.escape(path.as_uri())
            title = html.escape(path.name)
            note = (
                "Vue principale" if path.name == r["reference_principale"] else "Vue complémentaire"
            )
            sections.append(
                f'<figure><a href="{url}"><img alt="{title}" src="{url}"></a><figcaption>{title} · {note}</figcaption></figure>'
            )
        sections.append(
            f"</section><p>{r['observations']}</p><p><small>{r['incertitudes']}</small></p>"
        )
    sections.append("</html>")
    (OUT / "Revue.html").write_text("".join(sections), encoding="utf-8")


if __name__ == "__main__":
    main()
