# Travailler sur PLEIN AXE

## Mémoire Chatroblocks

Avant chaque tâche ou reprise, lire en UTF-8 dans le coffre Obsidian `$HOME/Documents/second cerveau/second cerveau/Chatroblocks`, dans l’ordre, `Résumé essentiel.md`, `Index des connaissances.md`, puis `État actuel du projet.md`. Chercher les décisions, essais et problèmes pertinents dans les seules notes indiquées. Vérifier ensuite les sources concernées avec Git et rg. Le code actuel fait foi. Limiter les sorties, sans charger le coffre entier ni les conversations. Archives en dernier recours. Si le coffre manque, le signaler et utiliser README.md et la section utile de TEST_REPORT.md.

Pour **chaque mise à jour demandée à Codex**, même mineure, partielle ou bloquée, consigner le travail dans Obsidian sans attendre de rappel. Avant la réponse finale ou une interruption, ajouter une entrée datée à `Journal des mises à jour.md` sans effacer l’historique. Résumer la demande, les changements et fichiers, décisions, tests réellement exécutés et résultats, limites et suite. Inclure les liens vers preuves et commit s’ils existent. Actualiser `État actuel du projet.md` et les notes concernées. Relire les ajouts pour vérifier l’enregistrement. Si l’écriture échoue, signaler ce qui reste à reporter et le rattraper dès que le coffre redevient accessible. Préserver les notes d’autrui et exclure les secrets.

PLEIN AXE est une simulation de football Roblox originale. Le cœur du jeu est le contrôle d’une équipe de onze face à une équipe pilotée par l’IA, depuis une caméra de télévision. Le match rapide prime sur l’ajout de nouveaux modes.

## Code et édition

- Utiliser Luau et conserver les modules dans `src/shared`, `src/server` et `src/client` selon leur responsabilité.
- Conserver `default.project.json` comme configuration de référence Rojo. Les scripts et modules sont gérés par Git et Rojo. Le stade, les joueurs et les interfaces sont construits au lancement à partir des sources.
- Utiliser Studio et MCP pour inspecter les objets, jouer, simuler les commandes et lire la console. Travailler dans le place local du projet. Les modifications du mode Play disparaissent à l’arrêt.
- Centraliser les dimensions et paramètres de simulation dans `Constants.luau` et les clubs, données, compositions et statistiques dans `Config.luau`. Un changement de géométrie doit garder les marques peintes, les remises en jeu et la physique cohérentes.
- Conserver l’autorité du serveur sur le chrono, la balle, les déplacements, les gestes et le score. Les remotes transmettent des intentions validées. Vérifier les bornes, la fréquence, l’équipe, la phase et l’état du ballon.
- Garder la simulation et les décisions de l’IA découplées de la fréquence de rendu. Préserver la vision collective, le changement de joueur et la distinction visuelle des maillots.

## Validation et historique

Compiler et analyser les nouveaux modules. Ouvrir une construction locale dans Studio, effectuer l’action depuis le point d’entrée normal, puis relire la console. Quand un correctif a une incidence sur le protocole ou l’état du match, rejouer aussi la reprise de jeu et le retour au menu. Consigner les résultats et les cas encore à vérifier dans `TEST_REPORT.md`.

Après chaque mise à jour, prendre dans Studio des captures de la version livrée qui montrent le changement en jeu. Ajouter un clip court pour les animations, les transitions et les autres comportements à vérifier en mouvement. Mettre à jour `build/PLEIN-AXE-Captures` et son ZIP. Vérifier les nouveaux fichiers avant de remplacer les médias de la version précédente dans le dossier d’envoi.

Garder Roblox Studio ouvert pendant les travaux en cours. Fermer tous ses onglets et fenêtres une fois l’ensemble des travaux et des vérifications terminés et les changements sauvegardés.

Créer des commits locaux cohérents. Conserver une copie du place local ou un point de restauration Git avant les changements majeurs. Mettre à jour la documentation de reprise avec les changements fonctionnels. Les exécutables d’outillage et les constructions générées restent dans les répertoires locaux ignorés par Git.

Après chaque mise à jour validée, enregistrer les changements dans un commit Git local et les synchroniser sur `main` dans le dépôt privé `UniversalPVP/fifa-roblox`. Vérifier que la version attendue est accessible sur GitHub. Si `main` a avancé, intégrer les changements des collaborateurs avant de mettre à jour la branche. Signaler toute sauvegarde distante restée en attente.

## Identité et autorisations

Créer des clubs, joueurs, emblèmes, tenues, sons et décors propres au projet. Utiliser les captures du cahier des charges pour le cadrage et la lisibilité. Inscrire la provenance et les droits des médias ajoutés dans `ASSET_LICENSES.md`. L’expérience reste gratuite et exclut le pay-to-win et les achats aléatoires. Toute publication publique et tout achat exigent une autorisation du propriétaire.
