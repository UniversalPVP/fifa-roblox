# Rapport de tests

Version `0.3.0`, vérifiée le 6 décembre 2026.

## Contrôle statique et matchs complets

La construction Rojo `build/PleinAxe-v0.3.0.rbxl` est vérifiée avec StyLua, Selene et le compilateur Luau. `pwsh -NoProfile -File tests/match-smoke.ps1` fait tourner les modules de production en Luau avec des substituts pour la géométrie Roblox. Les trois matchs atteignent leur résultat et le pilote vérifie ensuite la relance. Les 95 cas ciblés sont aussi exécutés dans le DataModel `Server` de Studio avec ses instances réelles.

| Difficulté | Score domicile–extérieur | Tirs domicile–extérieur | Passes réussies de l’IA |
|---|---:|---:|---:|
| Initiation | 2–1 | 13–1 | 8 |
| Club | 2–0 | 13–1 | 13 |
| Élite | 2–1 | 15–2 | 14 |

Le pilote domine au nombre de tirs sur ces trois matchs. Ces résultats justifient un travail d’équilibrage avec des joueurs humains et sur d’autres configurations.

## Essais interactifs dans Roblox Studio

- **Remises en jeu.** L’engagement est resté hors jeu après l’autorisation. Le ballon est resté au point de départ sans propriétaire malgré le déplacement, le changement de joueur et le tacle. L’adversaire le plus proche était à 18,46 studs du point. Une passe au clavier a remis le ballon en jeu. Les cas serveur couvrent aussi le six mètres, la touche, le corner, le coup franc, le hors-jeu, le penalty et le délai automatique.
- **Ballon et gestes.** Le ballon visible mesure 0,52 stud. Les cas ciblés valident le dosage, la friction, le rebond, le poteau, le filet, la conduite par touches et une tête. L’entrée depuis le tunnel a affiché les deux équipes et leurs tenues.
- **Commandes et équipe.** La passe a été réassignée de `E` à `J` dans les paramètres. Seule la nouvelle touche a ensuite remis le ballon en jeu. Le glisser-déposer de Tiago Renac au poste de Sami Kerval a modifié le onze visible au coup d’envoi.
- **Académie.** Les 23 exercices ont été initialisés dans Studio. Le parcours de déplacement, lancé depuis le menu et piloté via les commandes serveur de déplacement, a donné une médaille d’or après quatre portiques. Recommencer a remis le compteur à zéro. L’arène libre lancée depuis le menu a affiché un joueur et un gardien. Le test ciblé couvre aussi les passes courtes et les tirs dosés.
- **Ralentis et son.** Un tir préparé sur la copie de test a franchi la ligne dans la simulation. Le ralenti a affiché les copies locales et s’est nettoyé à la reprise. La boucle des tribunes tournait et le sifflet était chargé. La préparation temporaire est retirée de la place sauvegardée.
- **Rendu.** Un échantillon de 132 images en match à 710 × 675 sous Studio donne 60 images par seconde en moyenne. Le 95e centile du temps par image est de 18,3 ms. Cette mesure concerne le poste et la fenêtre de test.

## Vérifications restantes

- Parcourir les 23 exercices manuellement du début à la médaille. Tester clavier, manette et tactile sur les appareils cibles.
- Reprendre l’équilibrage de l’attaque de l’IA et mesurer la fluidité sur des appareils modestes.
- Vérifier la sauvegarde des records entre sessions sur une place de test publiée. Studio utilise les profils en mémoire pour ces essais. [Documentation Roblox DataStore](https://create.roblox.com/docs/cloud-services/data-stores)
- La console signale au démarrage une incompatibilité de type sur l’identifiant `203785492`, absent des sources. Le message `Player:Move` a disparu avec les commandes de plateforme réglées sur `Scriptable`.
