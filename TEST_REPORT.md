# Rapport de tests

## État des sources avant partage GitHub · 6 décembre 2026

- Rojo a construit `build/PleinAxe-partage.rbxl`. Le compilateur Luau a contrôlé 28 fichiers. Selene a terminé avec zéro erreur et zéro avertissement.
- `tests/match-smoke.ps1` a validé trois matchs complets et 94 scénarios ciblés, dont les remises en jeu, la pause et la relance.
- Sur la place locale `PleinAxe-v030-essai.rbxl`, `tests/studio-smoke.luau` a validé 95 assertions dans le DataModel `Server`. La construction de partage reste à ouvrir pour vérifier ses réglages d’entrée.
- StyLua signale un écart de mise en forme dans `tests/studio-smoke.luau`.

## Version 0.2.0

Version `0.2.0`, vérifiée le 6 décembre 2026.

## Infrastructure et contrôle statique

- Roblox Studio sur Windows, Rojo 7.6.1 et connexion MCP. Une copie locale de contrôle a été ouverte, synchronisée, lancée, arrêtée et sauvegardée. La synchronisation vérifie les 17 scripts du jeu.
- `rojo build` a produit `build/PleinAxe-v0.2.0.rbxl`. Le compilateur Luau a contrôlé 19 fichiers. StyLua et Selene ont passé leurs contrôles sans erreur ni avertissement.

## Simulation complète

`powershell -NoProfile -File tests/match-smoke.ps1` exécute les modules de production avec des valeurs et des modèles Roblox substitués. Trois matchs de deux minutes ont atteint le résultat. Les assertions vérifient les 22 titulaires, les deux mi-temps, les buts, les arrêts, les remises, la pause et la relance.

| Difficulté | Score domicile–extérieur | Tirs de l’IA | Passes réussies de l’IA | Arrêts de l’IA |
|---|---:|---:|---:|---:|
| 1 | 2–1 | 3 | 12 | 2 |
| 2 | 4–1 | 2 | 24 | 9 |
| 3 | 2–0 | 5 | 15 | 5 |

Les scores correspondent à un pilote déterministe. Ils ne mesurent pas la difficulté pour un joueur humain.

## Vérification dans Roblox Studio

- Dans le menu **Pause → Remplacements**, une demande pour faire entrer Tiago Renac à la place de Nils Ravelin a été programmée à la souris. Le titulaire jouait toujours à la reprise de la pause. Renac est entré au coup d’envoi suivant, après un but. Le terrain comptait toujours 22 footballeurs.
- Le format **Coupe** a été sélectionné à la souris. Une préparation de test sur la copie locale a placé le match à la fin de chaque période avec une égalité. Le client a affiché `+2 min`, puis enchaîné deux périodes de prolongation et une séance de tirs au but. Un tir réussi a été déclenché au clavier. Le résultat a affiché la victoire de Forge d’Onyx 3–1 aux tirs au but sur un score de match de 0–0. Entrée a relancé une partie avec 22 joueurs et un chronomètre de première mi-temps. La préparation temporaire a ensuite été retirée de la copie Studio.
- L’arbitre central et les deux assistants sont présents dans Studio. Les captures montrent l’arbitre au centre de l’action et un assistant le long de la touche.
- `tests/studio-smoke.luau`, exécuté dans le DataModel `Server`, a validé 38 assertions. Aux contrôles des règles et des commandes s’ajoutent le banc, la réservation et l’annulation de changements, leur application à l’arrêt de jeu et le refus d’une rentrée. Les cas Coupe couvrent les deux prolongations, le tir physique, le score séparé et la mort subite.
- Captures locales dans `build`. `PleinAxe-v020-remplacements.jpg`, `PleinAxe-v020-additionnel.jpg` et `PleinAxe-v020-tirs-au-but.jpg`.

## Points à vérifier avant diffusion

- Commandes sur manette et sur appareil tactile, fluidité sur des appareils modestes et tenue du jeu sur les différentes résolutions. Les contrôles sont implémentés. Les essais physiques concernent le clavier et la souris sous Windows.
- La console Studio a signalé au démarrage un appel `Player:Move` sans personnage et le chargement d’un identifiant de ressource absent des sources du projet. Les sessions ont atteint leur écran de résultat. L’origine exacte de ces messages reste à vérifier.
