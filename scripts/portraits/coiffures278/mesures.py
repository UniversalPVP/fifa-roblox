"""Compare equal camera windows without inferring a gain from different actions."""

import csv
import json
import statistics
from pathlib import Path

B = Path(__file__).resolve().parents[3] / "build/QA278"
dest = B / "Envoi"
dest.mkdir(exist_ok=True)
windows = ["Fixe", "Jeu1", "Jeu2", "Jeu3", "Repos1", "Repos2", "Repos3"]
all_data = []
for label, prefix in [("Avant", "OrigMatch"), ("Après", "Final")]:
    for k in windows:
        # A pause freezes the LOD of the previous shot. Only compare like-for-like.
        source = "Large" if label == "Après" and k.startswith("Repos") else prefix
        rec = json.loads((B / (source + k + ".json")).read_text(encoding="utf-8-sig"))
        assert rec["near"] == 0
        assert rec["actors"] == rec["visible"] == 22 and rec["s"] >= 4 and rec["n"] > 0
        all_data.append(dict(version=label, fenetre=k, **rec))
with (dest / "Mesures.csv").open("w", encoding="utf-8-sig", newline="") as stream:
    writer = csv.DictWriter(stream, fieldnames=all_data[0].keys(), delimiter=";")
    writer.writeheader()
    writer.writerows(all_data)
notes = [
    "PLEIN AXE · Coiffures des effectifs",
    "",
    "Roblox Studio, match rapide entre Vesper Rive et Forge d’Onyx. Effectifs du jeu.",
    "Caméra de mesure fixe à 53 degrés. 22 têtes dans le cadre. Fenêtres de quatre secondes.",
    "Une première fenêtre, trois en partie et trois en pause par version.",
    "La pose des joueurs et les actions peuvent varier. Consulter move dans le CSV pour la somme",
    "des déplacements de tête en studs. Une pause est plus comparable qu’une action de jeu.",
    "La fenêtre Fixe correspond au démarrage et le changement de plan peut encore être en cours.",
    "Après les gros plans, une pause immédiate conservait quatre têtes détaillées malgré la caméra",
    "de contrôle en hauteur. Les trois pauses finales viennent d’une seconde partie mise en pause",
    "depuis le plan large. Le critère de comparaison est zéro tête en haute définition.",
    "",
]
for stage in ("Jeu", "Repos"):
    for label in ("Avant", "Après"):
        data = [
            r
            for r in all_data
            if r["version"] == label and r["fenetre"].startswith(stage)
        ]

        def med(key, records=data):
            return statistics.median(r[key] for r in records)

        notes.append(f"{stage} · {label} · médianes de trois fenêtres")
        notes.append(
            f"{med('fps'):.1f} images/s · médiane {med('p50'):.2f} ms · 95e centile {med('p95'):.2f} ms"
        )
        notes.append(
            f"Cheveux visibles {med('hair')} triangles · têtes complètes {med('heads')} · corps et têtes {med('all')}"
        )
        notes.append(
            f"Mémoire du client Studio {med('mem'):.1f} Mo · maillages {med('mesh'):.1f} Mo · textures {med('tex'):.1f} Mo"
        )
        notes.append("")
notes.extend(
    [
        "Les compteurs de mémoire couvrent le client simulé dans Studio, y compris les ressources de la scène.",
        "Les compteurs de triangles proviennent des attributs de maillages visibles des joueurs.",
        "Ces chiffres ne sont ni une mesure isolée du coût des cheveux, ni un test sur téléphone.",
    ]
)
report = "\n".join(notes) + "\n"
print(report)
(dest / "Mesures.txt").write_text(report, encoding="utf-8-sig")
