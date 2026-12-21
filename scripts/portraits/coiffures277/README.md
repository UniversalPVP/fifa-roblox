# PLEIN AXE · Atelier de coiffures, huit pilotes

Archive de la phase de validation des huit pilotes, révision 07d158d. Depuis l’accord du propriétaire, voir [la palette des effectifs](../coiffures278/README.md). Les commandes de reproduction qui suivent s’exécutent depuis la copie pilote d’origine dans `build/QA277/Atelier`. Les liens pointent sur les résultats archivés depuis le dépôt principal.

## Voir et essayer

1. [Revue privée avec les originaux](../../../build/QA277/Prive/Comparatifs.html). Ouvrir les autres photos lorsqu’elles sont disponibles. [Audit par fiche](../../../build/QA277/Audit/Revue.html), [paramètres retenus](../../../build/QA277/Audit/Reglages.csv), [inventaire complet](../../../build/QA277/Audit/Effectif.csv) et [correspondances clubs et sélections](../../../build/QA277/Audit/Affectations-clubs-selections.csv). Ces fichiers restent locaux.
2. [OnzePilote.rbxl](../../../build/QA277/OnzePilote.rbxl) dans Studio. Lancer Play, Continuer, Match rapide, Lancer le match. Les huit premiers emplacements de Vesper Rive utilisent les portraits de contrôle. Ce regroupement et le contournement du tutoriel concernent uniquement cette place de test. L’ordre des joueurs sur les planches correspond aux numéros 2, 3, 4, 5, 7, 1, 6, 8 dans ce match.
3. [Essai.rbxl](../../../build/QA277/Essai.rbxl) pour le parcours normal avec les effectifs du jeu. Le modèle d’un joueur personnalisé n’est pas remplacé. Les alias et les données de carrière restent intacts.
4. [Planches et vidéos sans les références privées](../../../build/QA277/Envoi/Comparatifs.html). Le bouton du stade montre des actions différentes avec une caméra de contrôle liée à la tête. Les cinq angles sur fond neutre conservent la pose et la lumière. La rotation collective est un essai d’éclairage et d’angles en galerie. La vidéo au stade est un suivi du match en cours.

## Construction

La copie de travail est un worktree de la révision 20cc25f. Les commandes de construction partent de la racine de cette copie. L’outillage de revue lit les ressources privées depuis la racine d’origine, dans build/QA277. Le contenu de ce dossier est exclu des commits.

- `rojo build default.project.json -o ../Essai.rbxl` produit le jeu sans regroupement. Pour le match de démonstration, créer un deuxième fichier de sortie et exécuter `onze.luau` une seule fois dans Studio en mode édition avant Play. N’utiliser cette sonde que sur une place de test locale neuve.
- `rojo build tests/portraits.project.json -o ../Galerie6.rbxl` produit la galerie. `python scripts/portraits/coiffures277/galerie.py` prépare deux sondes dans build/coiffures277. Exécuter pilotes.luau côté client en Play sur une galerie neuve. Attendre Ready260, prendre la vue 1, puis régler Advance260 sur 2, 3 et 4 après préparation de chaque planche. Attendre Active260 avant chaque capture.
- Pour le triptyque, dans une copie temporaire de la galerie uniquement, changer la dernière ligne de PilotCuts en `return cached` avant Play. Lancer longueurs.luau côté client. Les sous-tables de réglages restent gelées et sont clonées pour la comparaison. Jeter la copie temporaire à la fin. Les places livrées conservent la table gelée.
- `portee.luau` contrôle les UID. `racines.luau` contrôle les sommets stationnaires de chaque version et simule un échec du générateur. L’avertissement de secours est volontaire. `terrain.luau` installe la caméra de mesure, `mesure.luau` relève les données pendant quatre secondes. Retirer FullPitch et restaurer le champ de vision avant la sonde de distance ou le retour au menu. `distance.luau` sert uniquement en jeu actif.
- Les relevés incluent les maillages visibles porteurs de l’attribut Triangles. La mémoire est celle que Studio expose via Stats. La scène de match varie. Une fenêtre hors pause peut contenir un arrêt de jeu.
- `audit.py` contrôle les photos et produit les rapprochements par UID. `inspect_pack.py` produit une [inspection technique hors Studio](../../../build/QA277/PackQA/Inspection.html). `planches.py` assemble et teste les planches issues des captures Studio. Les photos, les modèles du pack et les références nominatives ne doivent pas être intégrés à la place ou au ZIP.

## Palette

PilotRecipes extrait huit fiches sans noms. PilotCuts applique des modifications réversibles par UID. Pour revenir au rendu du jeu sur une fiche, retirer son entrée de la table corrections et reconstruire la place. Le numéro de fichier, la clé de famille du pack et le numéro de coupe du jeu sont indépendants. Le champ previous est utilisé comme garde pour ne pas imposer une coupe sur un autre choix.

| UID | Base du pack retenue | Clé | previous | Décision |
|---|---|---|---|---|
| J411975 | 18 | d | 90 | Vanilles à deux brins, deux mèches décalées. La base 17 de clé q reste un test de longueur. |
| J1193405 | 16 | p | 90 | Faible relief, huit rangées estimées, aucune queue libre. |
| J648779 | 19 | t | 99 | Locks courtes et denses, deux mèches plus proches au front. |
| J1390649 | 19 | t | 99 | Longueurs irrégulières et pointes miel. La courbe contourne le volume de la joue. |
| J1004725 | 03 | 5 | 43 | Conserver la base approuvée. Frange, dessus asymétrique et fondu réajustés. |
| J315253 | 05 | 7 | 34 | Remplace localement la proposition 10 de clé l. Raie à droite de l’image, poussée vers la gauche. |
| J127189 | 01 | b | 13 | Fibre courte et dense, limite temporale adoucie. |
| J182893 | 01 | b | 13 | Coupe au ras du cuir chevelu, grain fin et peau visible. |

Les valeurs de length, front, density, volume et width pilotent respectivement la longueur, les mèches de devant, le nombre ou la couverture, la hauteur et le diamètre selon la famille. opening déplace le départ des mèches, sweep règle la direction, rows intervient sur les plaquées et tips désigne la couleur des pointes. Les curseurs ne sont pas universels. Les coupes courtes conservent la teinte du portrait avec un mélange spécifique sur la raie. Les familles longues utilisent leur propre teinte par sommet.

PilotShort et PilotStrands modélisent la chevelure sur la tête du jeu, avant la déformation commune. Les formes GLB du pack sont des guides pour une autre enveloppe. Les importer telles quelles risquerait de décaler les tempes et la nuque. Les réglages alimentent le générateur du jeu, le dégradé peint sur la tête, les matériaux et les os existants. La géométrie des tresses est coupée en distance curviligne. Les stations attachées gardent leur repère, le rythme et le rayon à la base. Les longueurs libres utilisent les poids de HairMotion. À distance, les torsades partagent une section simplifiée et la couche de fibres disparaît.

## Revue restante

3 967 UID répartis entre 8 pilotes examinés, 3 588 propositions automatiques, 138 conflits à revoir et 233 sans photo. Les 3 534 identités placées en match occupent 3 744 emplacements, avec 210 doubles inscriptions et 433 entrées de galerie uniquement. Aucun accord visuel n’est enregistré. Les 3 959 autres fiches n’ont pas été retouchées.
