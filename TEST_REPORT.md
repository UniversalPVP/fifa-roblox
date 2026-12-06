# Rapport de tests

## Infrastructure et contrôle statique

- Roblox Studio sur Windows, Rojo 7.6.1 et connexion MCP. La place locale a été détectée, inspectée, modifiée, lancée, arrêtée et sauvegardée avec MCP. Les 14 sources servies par Rojo ont été vérifiées dans Studio. Une seconde synchronisation immédiate a donné zéro modification.
- `rojo build` a produit `build/PleinAxe-v0.1.0.rbxl`. Le compilateur Luau a contrôlé les 16 fichiers Luau. StyLua et Selene ont passé leurs contrôles sans erreur ni avertissement.

## Simulation complète

`powershell -NoProfile -File tests/match-smoke.ps1` exécute les modules de production avec des valeurs et des modèles Roblox substitués. Trois matchs de deux minutes ont atteint le résultat. Les assertions vérifient les 22 titulaires, les deux mi-temps, les buts, les arrêts, les remises, la pause et la relance.

| Difficulté | Score domicile–extérieur | Tirs de l’IA | Passes réussies de l’IA | Arrêts de l’IA |
|---|---:|---:|---:|---:|
| 1 | 2–1 | 4 | 16 | 2 |
| 2 | 4–1 | 4 | 20 | 11 |
| 3 | 2–1 | 4 | 16 | 5 |

Les scores correspondent à un pilote déterministe. Ils ne mesurent pas la difficulté pour un joueur humain.

## Vérification dans Roblox Studio

- Le client affiche le menu, 22 personnages, le ballon, la caméra télévisée, le radar et les informations du joueur sélectionné. Le clavier a déclenché un tir et une passe complète, tous deux comptés côté serveur. Les commandes de pause et de reprise ont répondu. Après le résultat, Entrée a relancé le coup d’envoi avec le chronomètre et les compteurs remis à zéro.
- Un match Bordaz–Solstice, configuré à une minute, a poursuivi le jeu après la mi-temps et affiché le résultat 0–2 avec les statistiques du match.
- `tests/studio-smoke.luau`, exécuté dans le DataModel `Server`, a validé 21 assertions avec les types et instances réels de Roblox. Les cas couvrent le coup d’envoi, le déplacement, l’endurance, la passe et sa réception, la sélection, le gardien, les buts, le hors-jeu, la touche, le corner, le six mètres, le penalty, le carton jaune, la mi-temps, la pause, la fin et la relance.
- Captures locales de contrôle dans `build` : `PleinAxe-menu.jpg`, `PleinAxe-match.jpg`, `PleinAxe-resultat.jpg`.

## Points à vérifier avant diffusion

- Commandes sur manette et sur appareil tactile, fluidité sur des appareils modestes et tenue du jeu sur les différentes résolutions. Les contrôles sont implémentés. Les essais physiques concernent le clavier et la souris sous Windows.
- La console Studio a signalé au démarrage un appel `Player:Move` sans personnage et le chargement d’un identifiant de ressource absent des sources du projet. Les sessions ont atteint leur écran de résultat. L’origine exacte de ces messages reste à vérifier.
