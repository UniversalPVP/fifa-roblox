# Anomalies et suivi

Consigner une anomalie avec la construction testée, une procédure de reproduction, le résultat observé et le résultat attendu. Le statut des essais figure dans [TEST_REPORT.md](TEST_REPORT.md).

## Correctifs intégrés

- La surface de réparation partage désormais ses dimensions entre les marques peintes et la logique des fautes. Un contrôle aux coins de la surface fait partie du test des penalties.
- L’assistance des passes oriente désormais le ballon depuis sa position réelle vers le point de réception. Une passe au clavier est comptée dans les statistiques après sa réception.
- Les joueurs restent aux placements réglementaires jusqu’à une remise en jeu valide. Le client et le serveur utilisent les commandes de PLEIN AXE pour le déplacement. Le message `Player:Move` a disparu lors du dernier essai sous Studio.

## Environnement Studio

- Le son de notification de Rojo 7.6.1, `203785492`, figurait dans le préchargement d’images du plugin. Reproduit dans une place vide. Sur la machine de contrôle, le parcours récursif de `preloadAssets` ignore maintenant `Assets.Sounds`. La lecture normale des notifications est conservée. Ce changement local au plugin est commun aux projets Studio de cette machine. Une réinstallation peut rétablir l’avertissement. La copie d’origine se trouve dans `build/inspection-211/RojoManagedPlugin-7.6.1.original.rbxm`. Pour revenir à l’original, fermer Studio et recopier ce fichier sous `%LOCALAPPDATA%/Roblox/Plugins/RojoManagedPlugin.rbxm` uniquement si la version est toujours la même.

## Priorités de vérification

- Sur les remises et après un but, confirmer les placements du tireur et des défenseurs, puis le passage au jeu actif.
- Sur un ballon rapide, vérifier les chocs du poteau et de la barre, les sorties proches des angles et la distinction entre ballon repoussé et ballon capté.
- Répéter une mi-temps, la reprise et la relance d’un nouveau match. Vérifier la réinitialisation des statistiques, de la possession et de la sélection.
- Essayer les trois vues, le changement manuel et directionnel, l’orientation du radar et les commandes de charge sur clavier, manette et tactile.
- Mesurer le débit d’images et la réplication avec les tribunes visibles, puis avec les spectateurs masqués. Les objectifs de performance demandent des mesures sur les appareils cibles.

Les fonctionnalités des phases ultérieures sont suivies dans [ROADMAP.md](ROADMAP.md).
