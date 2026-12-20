# PLEIN AXE · Atelier des effectifs

## Comparaison 2.71

1. Partir de l’inventaire 2.69 et des fichiers locaux de l’atelier. Lancer `squads271.py` depuis la racine pour obtenir les 48 équipes, leur ordre de capture, les identifiants du premier groupe et les exceptions. Les 32 clubs sont dans `CLUBS`. La clé du portrait fait le lien entre le club et la sélection. Les 38 références absentes et les 9 créations de l’académie sont isolées dans `PortraitOriginals`. Avant de remplacer une création provisoire par une étude photo, mettre à jour l’inventaire local, les listes de revue et les décomptes de contrôle.
2. Utiliser Python 3.12 avec les bibliothèques de l’atelier dans `build/Atelier250/deps` et les sources de `scripts/portraits` dans le chemin de recherche. Les masques de cheveux de QA263, les photographies et les relevés restent locaux. Pour relire une série figée, exécuter `study271.py --check`, `fit271.py --cached --check` et `hair271.py --check`. Pour recalculer les repères, utiliser `study271.py --measure` et `fit271.py` avec les planches de départ. Le classement visuel des coupes est dans `hair271.json`. Les ajustements locaux de volume, de bandeau ou de tombé sont dans `hair271.py`. Relancer ce script sans option pour régénérer le module. Aucun de ces outils ne tourne pendant une partie.
3. En mode Play dans la galerie, alimenter `Pick260` avec les clés de `build/QA271/all.json` séparées par une virgule. Utiliser `studio-portrait-batches.luau` avec trois colonnes et cinq lignes, à 1 920 × 960 et sous un éclairage constant. Attendre la fin du chargement des visages, puis enregistrer les vues et les rapports dans `build/QA271/Base` pour 2.70 et dans `Valides` pour 2.71. Chaque répertoire doit réunir 75 paires, de `001.jpg` et `001.json` à `075.jpg` et `075.json`. Une reprise de planche doit reproduire les mêmes 15 identifiants, ou les 6 derniers sur la planche 75. Pour le contrôle des expressions à deux fréquences, utiliser la variante `studio-portrait-sheets.luau` en 2 × 2, qui génère deux exemplaires par tête.
4. Lancer `check_study271.py --strict` pour vérifier l’ordre, la présence du rendu dans les quatre angles, les types de barbe et la cohérence de l’éclairage. Examiner les alertes sur les photos sources. Une photo très contrastée ou de groupe peut fausser les relevés. `fit271.py --compare` mesure les écarts de proportions en vue de face. `check_hair271.py` compare le contour des cheveux aux masques exploitables. Aucun de ces indicateurs ne suffit à établir la ressemblance.
5. Copier seulement les JPEG des deux versions dans `Envoi/Planches/Base` et `Envoi/Planches/Valides`, puis les extraits Studio dans `Envoi/Videos`. Lancer `review271.py` pour obtenir le comparateur local et l’index de partage sans noms ni photos de référence. Le dossier privé et les sources locales ne doivent pas être ajoutés au ZIP.

## Comparaison 2.70

1. Conserver les photos locales et les références figées de 2.69, dont les planches 015 à 020 et 048 à 053 avec leurs relevés. `fit_clubs.py --check` vérifie les 16 colonnes de PortraitFinish. `fit_selection.py` produit désormais exclusivement une archive locale de l’ancien format. Les choix artistiques de pilosité, de teint et de sourcils sont dans PortraitStudy. Le pilote J1004725 reste indépendant.
2. Dans la galerie en mode Play, passer les 88 identifiants de `selection269.json` dans l’ordre des groupes, séparés par des virgules. Le test `studio-portrait-batches.luau` lit Pick260, avec trois colonnes et cinq lignes par planche. Conserver les captures et rapports 001 à 006 dans `build/QA270/Valides`. Dans une session neuve, `studio-portrait-kits.luau` lit Pick270. Attendre Stage270.Page, prendre la capture et renseigner Stage270.Next avec le numéro de page. Garder les vues 01 à 11 dans `build/QA270/Maillots`. Utiliser une fenêtre au format 2 pour 1.
3. Exécuter `scripts/portraits/check_clubs.py` dans l’environnement local de mesure, puis `scripts/portraits/review270.py`. Le premier compare les mêmes références et angles. Le second crée la revue privée et une version sans noms ni photos dans Envoi. Cette dernière attend les 6 planches dans Planches/Finitions et les 11 planches en tenue dans Planches/Maillots. Ne pas envoyer les photos sources.

## Contrôle des lots 2.69

Depuis la racine du dépôt, `python scripts/portraits/inventory269.py` croise le catalogue, les effectifs et les relevés de référence. Le dossier local `build/QA269` contient le manifeste par identifiant, les inscriptions multiples, les homonymes, les photos indisponibles et les états de traitement. Conserver les clés du catalogue quand un joueur change de club. L’option `--measure` recalcule les repères source sur le poste équipé des données et des modèles locaux.

Dans la galerie locale lancée en mode Play, `tests/studio-portrait-batches.luau` attend la construction de chaque tête avant de placer ses quatre vues sur une planche de 15. Régler `From260` et `To260` pour reprendre un intervalle, `SheetWorkers` à 3 pour la file de création et `Pick260` à une liste d’identifiants séparés par des virgules pour les reprises. Attendre `Active260`, enregistrer la capture Studio en 2:1 et la valeur de `PlancheN.Report` dans `Lots/001.jpg` et `Lots/001.json` pour le premier lot. Utiliser trois chiffres pour tous les noms de fichier. Demander la page suivante avec `Advance260` seulement après avoir enregistré les deux fichiers. Contrôler `Fail260` en cas d’arrêt. Les lots de correction utilisent les sous-dossiers `Retouches`, puis `Finitions`. Une nouvelle prise remplace uniquement les portraits du lot concerné dans l’index.

1. Avec les dépendances de `analyse.py`, lancer `python scripts/portraits/check_batches.py --watch` pendant la première série. La reprise utilise les captures déjà présentes et vérifie les identifiants dans l’ordre du catalogue.
2. Après les corrections, lancer `python scripts/portraits/check_landmarks.py`, puis `python scripts/portraits/check_batches.py` sans option. Le premier compare onze mesures de face aux repères des clichés exploitables. Le second contrôle les vues et signale les recouvrements de silhouette capillaire inférieurs à 0,42, les écarts de proportions atypiques, les doublons stricts et les anomalies de rendu. Le seuil des proportions est fixé à quatre fois la dispersion robuste des écarts. Une expression, un cadrage différent ou une photographie de profil peuvent fausser ces mesures.
3. Régénérer la revue locale avec `python scripts/portraits/sheets269.py`. L’option `--portable` utilise les planches copiées dans `Envoi/Planches` et exclut les noms, photos, chemins privés et liens de recherche.
4. En Play dans le jeu, `tests/studio-portrait-links.luau` vérifie les identifiants de tous les acteurs reconstruits depuis leurs attributs. Les essais de matériaux dans un match réel et les essais de rotation dans la galerie restent distincts de ce contrôle.

Les retouches spécifiques de coupe sont dans `src/shared/HairProfiles.luau`. Un changement de famille précède le calcul des paramètres de volume et de raie. Les corrections faciales restent synchronisées entre `edits.json` et `PortraitEdits.luau`. Ne pas versionner le contenu de `build`.

### Sélection des clubs et des internationaux

`selection269.json` organise les 88 identifiants par équipe de référence. Un joueur inscrit en club et en sélection conserve un seul modèle. Le lot complet sert d’historique. Les dernières retouches individuelles se limitent à cette sélection.

1. Les planches initiales de la sélection sont les pages 015 à 020 de `Finitions`. Seules ces pages alimentent `fit_selection.py` et les petits écarts de proportions versionnés dans `PortraitFinish.luau`. Ne jamais réinjecter les portraits corrigés. Le profil de William Gomes reste témoin.
2. À partir de la page 021, refaire les planches dans la galerie avec la même lumière et les mêmes angles. Chaque page contient les vues de quinze joueurs au maximum. Chaque rapport JSON doit rester associé à sa capture. Le fichier le plus récent par numéro de planche et par joueur fait foi.
3. Relancer `check_landmarks.py`, `check_batches.py --selection` puis `sheets269.py --selection` depuis la racine en préfixant les noms par `python scripts/portraits/`. L’option `--portable` de la dernière commande prépare l’index sans photos.
4. `skin_review.py` compare le rendu frontal et la première référence exploitable par joueur. Conserver une copie du premier `Skin88.json` avant de relancer le contrôle. Le front et les joues dépendent de la lumière. Une mesure de contraste près de la bouche varie aussi selon le sourire et le placement de la moustache. Vérifier les vues de profil, la pilosité et les raccords en gros plan dans Studio avant de retoucher les valeurs de `PortraitContours`.

## Voir et retoucher un joueur

Ouvrir `build/Galerie.rbxl` dans Roblox Studio et lancer **Play**. Le jeu est dans `build/PleinAxe-v2.67.0.rbxl`. Les deux constructions emploient FootballerModel, FootballerFace, FootballerHair et FootballerKit. Le code de la galerie ne fait pas partie du jeu.

### Contrôle du pilote 2.67

1. En client galerie, choisir J1004725 dans l'attribut Portrait265 de Workspace et exécuter `tests/studio-portrait-angles.luau`. Attendre la présence des cinq surfaces et des textures. Préserver la distinction entre la coiffure opaque et les fibres ajourées.
2. Pour l'inspection statique, exécuter `tests/studio-portrait-export.luau` dans le même client. Concaténer par ordre numérique les valeurs de `workspace.QA267Dump` sans séparateur dans un fichier local ignoré `reference.zst64`. Détruire le dossier temporaire après lecture. La conversion change le repère et inverse les triangles une seule fois.
3. Depuis la racine du projet, exécuter `python scripts/portraits/check_mesh.py build/QA267/reference.zst64` dans un environnement isolé avec Python 3.11, bpy 4.5.9, NumPy 1.26 et zstandard. Le rendu CPU et le fichier de travail Blender sont écrits à côté des données. Utiliser un nom distinct par passe. Les normales sont recalculées dans Blender et les couleurs approchées. Le relief des paupières et les expressions utilisent des couleurs par sommet sans texture UV. Contrôler les déformations et l'éclairage final dans Studio.
4. Pour la rotation, exécuter `tests/studio-portrait-pilot.luau` après le cadrage. Passer l'attribut Tour267 à vrai et lire PortraitTour267 dix secondes plus tard. Le test suppose un cadrage frontal centré. Les mesures d'attache portent sur les pièces visibles et ne mesurent pas la pénétration de chaque fibre.

### Contrôle des visages 2.65

1. Repartir des masques locaux 2.63 avec `scripts/portraits/coiffures.py`. Le premier caractère désigne la famille. Seize mesures suivent, dont la hauteur de chaque patte et la densité de chaque tempe. Une lecture impossible laisse les coefficients neutres. Les données de réglage restent dans `HairProfiles`.
2. Dans Studio, exécuter `tests/studio-portrait-angles.luau` sur le client de la galerie avec l’attribut de Workspace `Portrait265` et un `Pair265` de 1 à 5. Les cadrages présentent la face et le trois-quarts, les deux profils, la nuque et la plongée, la tempe puis le bas du visage. Pour la rotation, utiliser une planche de quatre joueurs puis `tests/studio-portrait-turntable.luau` et passer `Turn265` à vrai.
3. Le serveur de la galerie renvoie dans `tests/studio-portrait-grades.luau` les codes des 3 967 fiches triées. Conserver cette chaîne dans `grades.txt` à côté des relevés de géométrie, des 24 identifiants rapprochés et de l’audit photo. Fixer `PA_WORK` à `build/QA265`.
4. Générer les 199 planches puis reprendre les identifiants de `corrections.json` par groupes de 20 dans `Envoi/Captures/Reprise001.jpg` et les suivants. Comparer avec `check_scalps.py --retakes --previous build/QA265/Ancien264` avant de déplacer le dossier Envoi. Le score d’intersection sur union porte sur la zone capillaire frontalement visible. Les reprises et les gros plans priment sur la première passe. Consulter les photos en cas de doute sur la pose ou l’occlusion. Les mesures de profondeur sont des estimations monoculaires.
5. Régénérer l’index avec `compare_catalogue.py`, puis les deux vues avec `comparatif.py` et `comparatif.py --private --previous build/QA265/Ancien264`. Le jeu d’images précédent exige le même ordre de joueurs et le même cadrage. La version partageable ne contient aucun chemin vers les originaux.
6. Pour l’essai sur 22 têtes, utiliser les 22 premières entrées de `closeups.json` sur une planche de six colonnes et quatre lignes, puis `tests/studio-portrait-benchmark.luau`. Lire `Perf265` dans Workspace après trois séries de 240 images. Ce test isole les visages. Le test du match doit se faire dans la construction complète.

### Ajustement frontal 2.64

Depuis la racine, définir `PA_WORK` à `build/QA264`. Garder dans ce répertoire privé les mesures Studio 2.63 de `tests/studio-portrait-metrics.luau` sous `before.csv`, les données de référence `photo_audit.json` et les identifiants de gros plan `closeups.json`.

1. Lancer `python scripts/portraits/frontal.py --write`, reconstruire la galerie et recueillir le relevé neutre sous `basefit.csv`.
2. Relancer avec `--write --refine`. La seconde passe cible les voisins proches sur treize dimensions et renforce les différences étayées par les photos. Garder les groupes de deux proches si les références se ressemblent. Le générateur écrit uniquement les coefficients de `PortraitFront.luau`.
3. Reconstruire la galerie, recueillir `final.csv` puis lancer `python scripts/portraits/frontal.py --compare final.csv`. Les dix erreurs frontales sont exprimées en fractions de largeur de pommettes. La vérification visuelle reste nécessaire.
4. Pour le contrôle des expressions, rendre une planche de quatre portraits avec `tests/studio-portrait-sheets.luau` puis exécuter `tests/studio-portrait-idle.luau` sur le client. Vérifier les proportions du viewport avant toute capture. Les planches finales doivent mesurer 1 920 × 852 pixels.

### Coiffures 2.63

Le dictionnaire `coiffures.json` consigne le choix visuel pour chaque identité documentée. La légende est dans `compare_catalogue.py`. Pour recalculer les mesures avec le lot privé, placer `photo_audit.json` dans `build/QA263` puis lancer `python scripts/portraits/coiffures.py` depuis la racine. Le cache privé `audit/mask` contient les segmentations de la meilleure référence de chaque joueur. Supprimer le masque concerné si cette référence change. Les masques incomplets conservent la famille choisie avec des dimensions neutres.

Le résultat versionné `HairMeasures.luau` suffit au jeu. Les guides particuliers se règlent dans `HairProfiles.luau`. Contrôler `tests/studio-hair-flow.luau` dans une tâche de Studio Play, puis les planches et les raccords en match. Pour réindexer les planches, définir `PA_WORK=build/QA263` pour les outils de comparaison.

La galerie propose les mêmes réglages fins que l’atelier de carrière. Les quinze nouveaux champs suivent la couleur de l’iris. Les cinq autres conservent leur place dans les données existantes. Depuis **Coupe**, la flèche précédente mène directement à **Arc des lèvres**.

1. Rechercher un nom fictif, un code d’équipe ou un identifiant dans la galerie. Valider par Entrée. Pour un nom civil, chercher dans `build/Atelier250/Suivi.html`, puis reporter l’identifiant. Les doubles inscriptions partagent une seule apparence.
2. Les flèches changent de fiche. Espace bascule entre visage et corps. Glisser sur le joueur pour pivoter. **Visage nu** masque les cheveux et la pilosité. Les boutons de zone amènent au premier réglage. Le libellé central fait avancer d’un champ. Les touches + et − ajustent le champ courant. La recherche `original` permet de retrouver les visages sans photo. Les fiches correspondantes portent la mention **Création originale**.
3. **Avant** et **Après** comparent la retouche au profil chargé. Les modifications restent locales à la séance. **Effacer** retire le brouillon. Une sortie sans export le perd.
4. **Exporter** sélectionne le code de la retouche. Le copier, exécuter `scripts/portraits/Enregistrer-retouche.ps1` dans PowerShell depuis le projet, puis coller le code et valider. Le script contrôle les bornes, met à jour `edits.json` et le module PortraitEdits, puis crée `build/Galerie-personnalisee.rbxl` et `build/PleinAxe-personnalise.rbxl` avec Rojo. Ouvrir ces nouveaux fichiers. Les données générées ne remplacent jamais PortraitEdits. Une retouche conserve l’identifiant et le statut documentaire de la fiche.

## Reproduire les sources

Le répertoire de photos se définit avec PA_SOURCE. Par défaut, le programme cherche `Downloads/PLEIN-AXE-Photos-Joueurs-3D/PLEIN-AXE` dans le dossier utilisateur. Conserver les noms originaux de Joueurs.json, Inventaire.csv, Sans-photo.csv et Images. L’index et les photos ne sont pas inclus dans le dépôt. Les dossiers de travail sont sous `build/Atelier250`, ignoré par Git.

Les dépendances Python de la lecture locale sont MediaPipe 1.5.0, opencv-contrib-python 5.1.0.95, Pillow 13.0.0 et NumPy 2.5.5 dans l’environnement de cette machine. Les deux modèles d’analyse proviennent des dépôts de Google, [repères du visage](https://storage.googleapis.com/mediapipe-models/face_landmarker/face_landmarker/float16/1/face_landmarker.task) dans `face.task` et [segmentation](https://storage.googleapis.com/mediapipe-models/image_segmenter/selfie_multiclass_256x256/float32/1/selfie_multiclass_256x256.tflite) dans `segment.tflite`. Ils restent en local. Depuis la racine du dépôt, avec Python et Rojo disponibles, relancer les étapes utiles.

```powershell
$env:PYTHONPATH = (Resolve-Path build/Atelier250/deps).Path
python scripts/portraits/analyse.py
python scripts/portraits/produce.py --pilot
python scripts/portraits/produce.py
python scripts/portraits/report.py
python scripts/portraits/sample_surface.py
python scripts/portraits/bake_surfaces.py
rojo build tests/portraits.project.json -o build/Galerie.rbxl
rojo build -o build/Standard.rbxl
```

### Comparaison privée 2.62

Le module `PortraitFeatures` est déjà fourni. Pour le reconstruire, `python scripts/portraits/expression_fit.py` relit les photos dont l’empreinte est retenue dans `build/QA260/photo_audit.json`. L’option `--cached` reprend le relevé déjà calculé dans `build/QA262/ratios.json`. Ne pas réutiliser ce cache après un changement de référence.

Les copies de travail suivantes lisent les noms de l’index privé. Une variante diffère d’une lettre, sans doublon après normalisation dans cet index. La construction standard ci-dessus exclut le dictionnaire.

```powershell
python scripts/portraits/local_names.py
rojo build build/QA262/Gallery.project.json -o build/Galerie.rbxl
rojo build build/QA262/Game.project.json -o build/PleinAxe-v2.62.0.rbxl
```

Pour refaire la comparaison, prendre `final.csv` de la version 2.61 comme `before.csv`. Copier son audit photo dans `build/QA262`. Utiliser le protocole de mesure et de capture ci-dessous avec les nouveaux tests, le même ordre de vingt gros plans et `$env:PA_WORK = 'build/QA262'`. Terminer par `studio-local-names`, `studio-ear-fit`, `studio-kit-coverage` et les vérifications en match. Les planches doivent rester ancrées pendant la capture pour éviter une interpolation différente de la peau et de la bouche.

`analyse.py` conserve un relevé par identifiant. Les paramètres numériques de début et fin permettent de reprendre une tranche, par exemple `python scripts/portraits/analyse.py 0 6`. La fin est exclue. Les lectures anciennes sans empreinte sont recalculées au prochain passage. Pour une nouvelle photo, mettre à jour le manifeste, son inventaire et la liste des références manquantes dans une copie de travail. Ne pas modifier le lot d’origine. La collection est verrouillée à 3 899 identifiants et 4 115 inscriptions. Une évolution de ces totaux nécessite une nouvelle vérification des effectifs.

En 2.59, `sample_surface.py` conserve le relevé de chaque visage dans `build/Atelier250/sections`. Seules les photos de face ou suffisamment lisibles contribuent au relief. Les empreintes permettent de reprendre le calcul. En cas de changement de la méthode de mesure, repartir avec un dossier sections vide. Les relevés précédents restent privés.

## Reprendre les ajustements · 2.61

Pour construire la version testée, garder le module `PortraitFit.luau` versionné et construire les deux places avec Rojo. Les scripts suivants servent à refaire une étude avec les références locales. Les mesures intermédiaires dépendent de la géométrie utilisée à chaque passe. Les recréer avec la tête finale peut modifier les résultats.

1. Partir de la galerie 2.60 et conserver `build/QA260/photo_audit.json` et ses mesures Studio `final.csv`. Dans `build/QA261`, copier ces deux fichiers sous les noms `photo_audit.json` et `before.csv`. Les sources des photos doivent rester disponibles pour l’analyse de la pilosité.
2. Exécuter `python scripts/portraits/facial_hair.py`, éventuellement avec `--cached` si la même analyse existe déjà, puis `python scripts/portraits/hair_match.py`. Contrôler les cas douteux sur les photos. Les retouches individuelles de `edits.json` gardent la priorité sur la génération.
3. Générer la première passe avec `python scripts/portraits/fit261.py --neutral`. Reconstruire la galerie et mesurer via `tests/studio-portrait-metrics.luau` comme en 2.60. Enregistrer `build/QA261/stage1.csv`. Refaire la passe sans argument pour `stage2.csv`, puis avec `--refine` pour `final.csv`. Ce dernier passage reprend les paires inspectées en 2.61. Vérifier la liste dans `refine` si les données changent.
4. Capturer les planches suivant le protocole ci-dessous, dans `build/QA261/Envoi`. Reporter l’ordre des gros plans dans `build/QA261/closeups.json`. Définir `$env:PA_WORK = 'build/QA261'`, exécuter `compare_catalogue.py`, `comparatif.py`, `comparatif.py --private`, puis `check_gallery.py`. Après transfert du dossier vérifié, passer `build/PLEIN-AXE-Captures` en argument à ce dernier script. Conserver la page privée hors du dossier d’envoi.
5. Contrôler les barbes, les moustaches et le relief des oreilles côté serveur avec `tests/studio-portrait-grooming.luau`. Contrôler les deux niveaux de détail avec `tests/studio-roster-sections.luau`. Inspecter également les plans rapprochés dans le match. Les distances géométriques ne déterminent ni la coiffure juste ni la ressemblance perçue.

## Contrôle des visages · 2.60

Les corrections finales sont déjà dans les modules RosterData. Aucun traitement photo n’est nécessaire pour jouer. Une régénération par `bake_surfaces.py` préserve les corrections si la forme de base est identique et signale les fiches à recalibrer si elle a changé.

1. Dans l’environnement de l’atelier, `photo_audit.py` relit l’inventaire et calcule les proportions utilisables dans `build/QA260/photo_audit.json`. `hair_audit.py` vérifie les sources des 164 décisions groupées et restitue la table locale de coupes. Quatre autres corrections individuelles sont dans `edits.json`.
2. Sur le serveur Studio de la galerie 2.59 puis sur la version courante, exécuter `tests/studio-portrait-metrics.luau`. Assembler les attributs B1 à B50 de Sections260 dans l’ordre numérique avec des sauts de ligne. Conserver les deux CSV sans en-tête dans `build/QA260` sous les noms `before.csv` et `final.csv`.
3. Pour une nouvelle itération uniquement, `calibrate.py` initialise les coefficients depuis la référence 2.59. Après reconstruction et nouvelle mesure, `--measured nom` utilise le CSV de la passe et son `controls.json`. Avec `--local-fit`, la passe cible les voisins proches et les erreurs résiduelles. Les coefficients déjà validés sont versionnés avec les têtes. L’option `--report` seule ne réécrit rien.
4. Sur le client de la galerie, `tests/studio-portrait-sheets.luau` affiche les modèles en attente de capture. Utiliser From260 et To260 pour le lot, attendre Active260 et le rendu stabilisé, enregistrer en 1 920 × 852 puis régler Advance260 au numéro suivant. Conserver les 199 planches de 20 paires (7 sur la dernière) sous `build/QA260/Envoi/Planches/PA001.jpg` à `PA199.jpg`.
5. Exécuter `compare_catalogue.py`, puis `comparatif.py` et `comparatif.py --private`. La racine des images de référence se règle par PA_SOURCE. Seul Envoi va dans `build/PLEIN-AXE-Captures`. Le comparatif privé reste hors de l’archive. La comparaison 2.59–2.60 porte sur les dimensions et les témoins cadrés à l’identique. Les profils 3D sont des interprétations quand la référence est frontale.
6. Pour les gros plans facultatifs, inscrire les identifiants dans `build/QA260/closeups.json` dans l’ordre des captures. Les vues de détail utilisent deux colonnes et deux rangées de paires, avec les attributs Columns260 et Rows260 à 2, Pick260 contenant les identifiants séparés par des virgules. Enregistrer les fichiers dans `Envoi/Captures/Detail1.jpg`, puis Detail2, etc. Relancer la génération des deux pages. `check_gallery.py` vérifie les 7 934 vues, les références locales et la séparation privé / envoi. `tests/studio-portrait-eyes.luau` vérifie les pupilles au repos sur le serveur. Il faut aussi contrôler les images après rendu, en particulier les plans excentrés.

`bake_surfaces.py` part des 3 899 identifiants, conserve les affectations existantes et ajoute 68 créations aux places sans correspondance. On obtient 3 967 personnes pour 4 183 fiches en comptant les doubles inscriptions. La galerie montre aussi les réserves hors équipe. Les codes A, S et O séparent les reliefs mesurés, les études sur vues partielles et les créations originales. Les quatre sculptures dédiées priment sur leurs relevés. `surface-report.json` distingue tout le catalogue, les 3 744 places jouables et les personnes distinctes affectées à ces places. Les modules générés vont dans `src/shared/RosterData`. Ne pas les retoucher à la main.

`teams.json` contient les 144 effectifs fictifs de Config, exportés depuis Studio dans l’ordre des fiches de championnat. Chaque entrée donne le numéro du club, son code, son nom, ses 26 triples [identifiant, poste, nom] et l’indicateur de sélection. `legacy.json` préserve les anciens rapprochements. La répartition est une proposition artistique par club et poste, puis par ligne de jeu avec distinction gardien/champ. Les fiches hors des 26 restent en galerie. Les numéros documentaires figurent dans Affectations.csv. Le jeu conserve ses propres numéros et identités.

`studies.json` décrit les 58 études provisoires dans l’ordre suivant. Teint, cheveux, coupe, barbe, crâne, mâchoire, nez, lèvres, épaules, hauteur du crâne, joues, menton, arête, yeux, écartement, sourcils, oreilles, cou, musculature et corpulence. Les traits cachés sont interprétés. `stature.json` conserve les correspondances uniques de hauteur trouvées via Wikidata. Les hauteurs manquantes sont générées par poste entre 165 et 200 cm. La masse est estimée en fonction de la taille et du poste sauf pour les quatre fiches de référence. `height.py` complète le relevé privé en reprenant les lots non chargés quand le service répond. Vérifier `build/Atelier250/stature.json` avant de reporter les données dans `scripts/portraits/stature.json`.

`report.py` produit le suivi privé, les contrôles de proximité sur 18 paramètres hors accessoires, les affectations et les relevés d’images. Les résultats web locaux et exact-wiki.json sont facultatifs pour reconstruire les personnages. Le rapprochement de noms dans les résultats est indicatif. Pour reprendre la collecte, filtrer **Sans piste** dans Suivi.html, puis **Sans photo**. Vérifier manuellement les sources et les angles avant tout ajout. Les doublons de noms restent des fiches indépendantes.

## Vérification dans Studio

Dans le client de la galerie, exécuter `tests/studio-portraits.luau` avec les attributs numériques facultatifs PortraitStart et PortraitEnd de Workspace pour choisir une tranche de l’ordre alphabétique des identifiants. PortraitProgress indique le nombre traité. Utiliser une seule file pour reprendre après une interruption. Avec plusieurs files, recommencer la tranche. Les contrôles portent sur la présence réelle des maillages, matériaux, textures, coupes et corrélations entre clubs. Ils ne mesurent pas la ressemblance.

Dans le jeu en mode Play, exécuter `tests/studio-portrait-identity.luau` côté client et `tests/studio-profiles.luau` côté serveur. Le second utilise un stockage de test en mémoire. Après l’ouverture d’un match à 22, lancer `tests/studio-characters.luau`, `tests/studio-portrait-fit.luau` et `tests/studio-portrait-replay.luau` côté client. Les écarts, limitations et mesures de la livraison figurent dans TEST_REPORT.md.
