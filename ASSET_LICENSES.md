# Registre des ressources

| Ressource | Provenance | Conditions et suivi |
|---|---|---|
| Nom PLEIN AXE, clubs, joueurs, sponsors, tenues et signes graphiques | Création originale du projet, déclarée dans Luau | Conserver les sources avec le projet |
| Stade du Méridien, terrain, cages, filets, ballon, personnages et foule | Primitives et assemblages originaux produits par `src/server/Arena.luau` | Les formes et les matériaux prédéfinis proviennent de Roblox Studio et servent au rendu dans Roblox |
| Animations du joueur | Poses et transitions générées par code dans `Arena.luau` | Aucun fichier d’animation externe pour ces mouvements |
| Menus, icônes et HUD | Assemblages originaux de composants Roblox dans `src/client` | Les polices et composants intégrés sont utilisés via le moteur Roblox |
| Signaux de passe, tir, arrêt, reprise et but | `rbxasset://sounds/action_jump_land.mp3` et `rbxasset://sounds/volume_slider.ogg`, référencés par `Main.client.luau` | Fichiers présents dans l’installation Windows consultée. Le jeu les lit depuis Roblox sans les inclure dans Git. Usage soumis aux conditions de Roblox. [Documentation des URI](https://create.roblox.com/docs/projects/assets#asset-uris), [conditions de Roblox](https://en.help.roblox.com/hc/en-us/articles/115004647846-Roblox-Terms-of-Use) |
| Captures fournies dans le cahier des charges | Références de cadrage, de densité d’information et d’ambiance | Hors du contenu de jeu. Aucun pixel, emblème ou fichier de ces captures n’entre dans les ressources du projet |

Pour les nouveaux médias, ajouter le fichier ou l’identifiant Roblox, l’auteur, la source, la licence ou l’autorisation, la date de vérification et l’attribution exigée. Les éventuels droits sur les ressources de plateforme et les médias tiers restent distincts de la provenance du code et des créations de ce projet.
