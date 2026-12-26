# PLEIN AXE

**Entrée des équipes et célébrations · 2.91 en validation** — [Place local](build/PleinAxe-v2.91.0.rbxl) · [Comparatif Studio 2.90 / 2.91 B](build/QA291/Envoi/A-LIRE.html) · [Vidéos et captures intermédiaires](build/QA291/PLEIN-AXE-Captures.zip) · [Rapport](TEST_REPORT.md) · [Relevés](tests/results/studio-2.91.0.json)

- Match rapide → Lancer le match. La caméra montre les tribunes pendant la préparation des tenues. Le serveur lance l’entrée lorsque l’hôte a vu la fin du fondu et les deux équipes équipées. **Entrée**, **B / Rond** ou **Passer** permettent de rejoindre l’engagement. Avec les mouvements réduits, trois vues fixes précèdent la caméra de match.
- Après un but de ton équipe, choisis **1** bras ouverts, **2** glissade ou poing levé selon le score, **3** saut, **4** salut. La croix directionnelle utilise gauche, haut, droite, bas dans cet ordre. Sur écran tactile, touche le geste. Le choix reste ouvert pendant les 1,40 premières secondes. La remise en jeu dépend du serveur.
- La séquence enregistrée dans Studio correspond à la révision intermédiaire B. La nouvelle construction inclut des correctifs supplémentaires à valider dans Studio. Le dossier d’envoi principal reste sur la 2.90. Aucun changement de sauvegarde.
- Pour reconstruire, utiliser `rojo build default.project.json -o build/PleinAxe-v2.91.0.rbxl`. Relancer `./tests/launch-ready.ps1`, `./tests/match-smoke.ps1`, puis le protocole Studio du rapport. Retour possible à la 2.90 avec le place ci-dessous ou le commit `1564cb8`.

**Clubs et composition libre · 2.90** — [Jouer en local](build/PleinAxe-v2.90.0.rbxl) · [Galerie Studio](build/PLEIN-AXE-Captures/A-LIRE.html) · [Captures et vidéos](build/PLEIN-AXE-Captures.zip) · [Rapport](TEST_REPORT.md) · [Contrôles](tests/results/studio-2.90.0.json)

- **Trouver Cristiano.** Dans Match rapide → Configurer, une pression sur la flèche gauche depuis Olympique Massilia sélectionne Al Nassr Riyad. Cristiano Ronaldu porte le 7 en club et avec le Portugal. Le filtre Pays donne accès à l’Arabie saoudite depuis les autres clubs.
- **Composer son équipe.** Dans Mon équipe → Créer mon équipe, sélectionner la place à modifier, chercher un joueur ou un club, puis choisir le remplaçant. Taper « Ronaldo » dans Actuels donne l’avant-centre d’Al Nassr. Utiliser Légendes pour recruter un ancien. Les trois emplacements de gardien restent réservés aux gardiens. Valider avec Utiliser en match rapide, puis Match rapide → Lancer le match.
- **Retrouver le club d’origine.** Dans Configurer, revenir à Équipe A ou changer de club. La composition personnalisée garde son propre plan de jeu et peut être resélectionnée. Les numéros de l’équipe libre correspondent aux emplacements. Le sigle et le maillot restent ceux du club choisi.
- **Couverture.** 218 clubs, 16 sélections et 6 410 fiches dont 33 anciens. Les 90 nouveaux clubs participent au match rapide et au Trophée interclubs. Les carrières conservent leurs 128 clubs et leurs calendriers. La composition libre est réservée au match rapide hors coupe. Aucun droit de déblocage multijoueur n’en découle.
- **Reprise.** [Affectations](docs/AFFECTATIONS_290.csv) · [Sources des effectifs](docs/EFFECTIFS_290.csv) · [Ressources](ASSET_LICENSES.md). Construire avec `rojo build default.project.json -o build/PleinAxe-v2.90.0.rbxl`. Point de retour 2.89 au commit `f1ef9c0`.

**Le geste en match · 2.89** — [Jouer en local](build/PleinAxe-v2.89.0.rbxl) · [Résumé du 11 contre 11](build/QA290/Archive-precedente/PLEIN-AXE-Captures/01-Match.mp4) · [Galerie](build/QA290/Archive-precedente/PLEIN-AXE-Captures/A-LIRE.html) · [4 vidéos et 18 photos](build/QA290/Archive-precedente/PLEIN-AXE-Captures.zip) · [Rapport](TEST_REPORT.md) · [Mesures](tests/results/studio-2.89.0.json)

- Lancer Match rapide → Configurer → Club → 2 min pour reproduire le format filmé. [Vue au bord du terrain](build/QA290/Archive-precedente/PLEIN-AXE-Captures/04-Bord-terrain.mp4).
- [De la marche au sprint](build/QA290/Archive-precedente/PLEIN-AXE-Captures/02-Course.mp4). L’appui arrière se libère plus tôt à grande vitesse. Les raccords du modèle partagent les calculs des articulations qui ont le même pivot.
- [Coup franc, penalties et tir dans la course](build/QA290/Archive-precedente/PLEIN-AXE-Captures/03-Frappes.mp4). L’armé du tir rapide conserve le contact de la prise 09. La première pose affichée montre le ballon au pied avant son départ. Les ralentis techniques viennent des simulations de contrôle.
- Reconstruction avec `rojo build default.project.json -o build/PleinAxe-v2.89.0.rbxl`. [Protocole](docs/SOCCER_05.md). Point de retour 2.88 au commit `3f24e1f`. Aucune migration des sauvegardes.

**Appuis et frappes · 2.88** — [Jouer en local](build/PleinAxe-v2.88.0.rbxl) · [Comparer les gestes dans Studio](build/QA288/Envoi/A-LIRE.html) · [11 vidéos et 23 images](build/QA288/PLEIN-AXE-Captures.zip) · [Essais](TEST_REPORT.md) · [Mesures](tests/results/studio-2.88.0.json).

- **Marcher au clavier.** Maintenir **W sur AZERTY** ou **Z sur QWERTY** avec une direction. Relâcher pour courir. Maj donne la priorité au sprint. La commande « Marcher » se réattribue dans les déplacements. Au stick, utiliser une légère inclinaison.
- **Essayer les frappes.** Depuis Entraînement → Reprises, sélectionner Coup franc direct ou Penalty. [Quatre coups francs](build/QA288/Envoi/CoupsFrancs.mp4) · [Trois penalties](build/QA288/Envoi/Penalties.mp4) · [Tir en course en fin de séquence](build/QA288/Envoi/Frappes.mp4).
- **Corps et accueil.** Le bassin s’articule par rapport au torse. Le short suit le bassin et les cuisses. Les jongles passent plus près du corps, avec le regard orienté vers le ballon. Les morphologies, les équipes et les sauvegardes sont conservées.
- **Reprise technique.** [Cycles de locomotion et prises Soccer 05](docs/SOCCER_05.md) · [Provenance](ASSET_LICENSES.md). Construire avec `rojo build default.project.json -o build/PleinAxe-v2.88.0.rbxl`. Les données de mouvement sont déjà intégrées aux sources. Retour à la 2.87 au commit `0bd5095`.

**Face au défenseur · 2.87** — [Jouer en local](build/PleinAxe-v2.87.0.rbxl) · [Comparer les deux versions dans Studio](build/QA287/Envoi/A-LIRE.html) · [Huit films et onze photos](build/QA287/PLEIN-AXE-Captures.zip) · [Essais](TEST_REPORT.md) · [Mesures](tests/results/studio-2.87.0.json).

- **Recul avec ballon.** Face à l’adversaire, maintenir la protection (F, LT ou L2 par défaut) et reculer. Les deux pieds ramènent le ballon à tour de rôle. Relâcher la protection pour repartir librement. Sur tactile, le geste associé à la protection est le glissement vers le bas sur Sprint.
- **Soccer 05.** Les 21 prises d’Anderson Rohr alimentent la course, les conduites, le repli, les jongles du menu, les passes, les tirs, les penalties, les touches, les arrêts, les célébrations et les cartons. Le serveur fixe les déplacements et les contacts. [Voir les séquences utilisées et leurs limites](docs/SOCCER_05.md).
- **Comparer dans Studio.** Lancer un match rapide local en solo puis ouvrir la pause après le coup d’envoi. Sur le serveur, exécuter [le duel](tests/studio-stride-samples.luau) ou [une prise intégrale](tests/studio-full-take.luau). Lancer ensuite [la caméra de contrôle](tests/studio-motion-camera.luau) côté client et attendre le retour à la pause. La prise intégrale montre le mouvement du corps seul. Les outils de contrôle restent dans les sources de test.
- **Reconstruction.** `rojo build default.project.json -o build/PleinAxe-v2.87.0.rbxl` utilise les courbes déjà converties. [Provenance](ASSET_LICENSES.md). Le point de retour 2.86 est le commit `23cc43c`.

**Soccer 05 · 2.86** — [Jouer en local](build/PleinAxe-v2.86.0.rbxl) · [Comparer les gestes et voir les deux films](build/QA286/Envoi/A-LIRE.html) · [Télécharger le dossier d’envoi](build/QA286/PLEIN-AXE-Captures.zip) · [Mesures](tests/results/studio-2.86.0.json).

- **En match.** Les prises 07 à 11 du pack Soccer d’Anderson Rohr animent la touche, la passe de l’intérieur, la frappe standard et les penalties en force ou placés. Le pied d’appui et le contact avec le ballon restent pilotés par le jeu.
- **Revoir les gestes dans Studio.** Démarrer Match rapide, attendre le coup d’envoi, mettre en pause. Dans la barre de commande, exécuter [la séquence serveur](tests/studio-motion-samples.luau), puis [la caméra client](tests/studio-motion-camera.luau). Attendre le retour de la pause au bout d’environ 26 s. Ces outils restent hors du jeu livré.
- **Reprendre le travail.** [Conversion et repères des FBX](docs/SOCCER_05.md) · [Droits](ASSET_LICENSES.md) · [Rapport](TEST_REPORT.md). Le jeu fonctionne directement avec les courbes adaptées. Pour reconstruire, utiliser `rojo build default.project.json -o build/PleinAxe-v2.86.0.rbxl`. Les prises 01 à 06 et 12 à 19 ne sont pas encore reliées aux actions du jeu.

**Du contrôle à la frappe · 2.85** — [Jouer en local](build/PleinAxe-v2.85.0.rbxl) · [Comparatifs et films Studio](build/QA285/Envoi/A-LIRE.html) · [Tests](TEST_REPORT.md) · [Références](docs/ANIMATION_SOURCES_285.md).

- **Rejouer les gestes.** Lancer Match rapide, attendre le coup d’envoi puis mettre en pause. Dans la barre de commande de Studio, exécuter [la séquence](tests/studio-motion-samples.luau) côté serveur, puis [la caméra](tests/studio-motion-camera.luau) côté client. Le banc affiche les poses d’un match local isolé à vitesse normale et au quart de la vitesse. Laisser la scène se refermer avant de reprendre. Les scripts de test restent hors du projet Rojo.
- **Reprise du développement.** `AthletePose` fixe le pivot commun du poignet. `Restarts` fournit la position visuelle du ballon sur la touche. `Arena` anime le corps, `MatchFaces` et `FootballerFace` le regard et le souffle. `ReplayRig` relit les expressions enregistrées. Les jongles de `MenuKeepUps` sont réservés à l’accueil. Reconstruire avec `rojo build default.project.json -o build/PleinAxe-v2.85.0.rbxl`.

**Les joueurs à l’affiche · 2.84** — [Jouer en local](build/PleinAxe-v2.84.0.rbxl) · [Voir la galerie et les effectifs](build/QA284/Envoi/A-LIRE.html) · [Vidéo du menu](build/QA284/Envoi/Presentation.mp4) · [Rapport](TEST_REPORT.md).

- **Voir le joueur du club.** Aller dans **Match rapide → Configurer**, changer le club à domicile, puis revenir à l’accueil. La présentation respecte les onze titulaires. Remplacer le joueur mis en avant dans **Mon équipe** fait apparaître un autre titulaire sur le terrain d’entraînement.
- **Reprise.** `MenuLineup` choisit les trois personnages par identifiant de portrait, qualité de la fiche et note. `MenuIdle` raccorde l’appui à la séquence de jongles. `MenuFooting` gère les ombres locales. `MenuClubCameras` cadre le joueur de pied en cap ou en buste selon la place disponible. Construire avec `rojo build default.project.json -o build/PleinAxe-v2.84.0.rbxl`.

**Les couleurs du club · 2.83** — [Jouer en local](build/PleinAxe-v2.83.0.rbxl) · [Chercher un joueur ou un club et voir les captures](build/QA283/Envoi/A-LIRE.html) · [Marseille – Paris](build/QA283/Envoi/Paris-Marseille.mp4) · [Rapport](TEST_REPORT.md).

- **Choisir son club.** Ouvrir **Match rapide → Configurer**. Les 128 clubs ont des noms rattachés à leur ville, par exemple Olympique Massilia (OM), Racing Lensois (RCL) et Paris Saint-Gervais (PSG). Les 16 sélections gardent leur nom de pays. L’annuaire local accepte aussi les anciens noms.
- **Conserver les identifiants.** Les liens entre clubs, saisons et portraits utilisent les identifiants du catalogue. Modifier les libellés dans `WorldCatalog.luau`, les tenues dans `KitLivery.luau` et les écussons dans `scripts/bake-club-crests.mjs`. Les alias de l’index privé sont produits par `scripts/portraits/roster_names.py`. Les légendes ont leurs propres libellés dans `LegendYears.luau`. Conserver les clés historiques des fichiers de correspondance.
- **Reconstruction.** Lancer `rojo build default.project.json -o build/PleinAxe-v2.83.0.rbxl`. Les données nécessaires au jeu sont dans le dépôt. Consulter le [registre des ressources](ASSET_LICENSES.md) avant toute diffusion.

**Le onze des légendes · 2.82** — [Jouer en local](build/PleinAxe-v2.82.0.rbxl) · [Voir les captures Studio](build/QA282/Envoi/A-LIRE.html) · [Extrait de match](build/QA282/Envoi/Match-Legendes.mp4) · [Rapport](TEST_REPORT.md).

- **Jouer directement.** Dans **Match rapide → Configurer → Légendes**, sélectionner une fiche puis **Jouer avec le onze**. Cette action lance un match amical avec les dix légendes titulaires. La légende choisie engage, puis les commandes habituelles de changement de joueur s’appliquent.
- **Composer son équipe.** Dans **Configurer**, faire défiler l’effectif du club jusqu’à **Légendes**. Le gardien, les remplaçants, le stade et les tenues proviennent du club hôte. Les dix invités ont des numéros distincts en match. Modifier cette équipe dans **Mon équipe**, puis lancer depuis **Match rapide** pour garder les changements. Le raccourci de la galerie rétablit le onze des légendes au complet. La formation de départ est un 2-4-1-3. Le même onze peut affronter le joueur si on le sélectionne pour le club adverse.
- **Notes.** La note est la moyenne des 21 caractéristiques de champ, arrondie sur 100. Les six valeurs résumées dans la galerie font partie de ces 21. Les estimations de cette édition représentent la saison choisie. Les dix invités sont réservés au match rapide hors coupes. Le plan du club et la carrière sont distincts.
- **Reconstruction.** Lancer `rojo build default.project.json -o build/PleinAxe-v2.82.0.rbxl`. Les données de saison, mensurations, silhouettes et notes sont dans `src/shared/LegendYears.luau`, `LegendProfiles.luau`, `LegendHair.luau` et `LegendSkills.luau`. La sélection passe par `Config.exhibition`. Le serveur valide le joueur d’engagement et l’effectif.

**Légendes en 3D · 2.81** — [Ouvrir le jeu local](build/PleinAxe-v2.81.0.rbxl) · [Voir les 40 vues et les références d’époque](build/QA281/Envoi/A-LIRE.html) · [Rapport](TEST_REPORT.md).

- **Examiner les modèles.** Ouvrir **Match rapide → Configurer → Légendes**. Sélectionner une époque et choisir Face, 3/4, Profil ou En pied. Une seule sculpture reste visible. La galerie affiche des modèles fixes, distincts des effectifs jouables. Les six valeurs sont des estimations pour l’année présentée. Leur somme divisée par six donne la note arrondie sur 100.
- **Vérifier les titulaires rétro.** Dans **Configurer**, faire défiler **Équipe A** jusqu’à **Onze rétro 90** ou **Onze rétro 00**. Ouvrir **Mon équipe** et feuilleter les pages d’attributs. Les 22 joueurs fictifs ont une moyenne calculée sur leurs 21 caractéristiques de champ, complétées par quatre compétences spécifiques pour les gardiens.
- **Reconstruction.** Lancer `rojo build default.project.json -o build/PleinAxe-v2.81.0.rbxl`. Les maillages sont construits localement. Les dix photos de la version 2.80 ont été retirées. Consulter les [références historiques](ASSET_LICENSES.md).

**Légendes et onze rétro · 2.80** — [Ouvrir la version locale](build/PleinAxe-v2.80.0.rbxl) · [Voir la galerie et les références](build/QA280/Envoi/A-LIRE.html) · [Extrait du match](build/QA280/Envoi/Match-retro.mp4) · [Résultats et limites](TEST_REPORT.md).

- **Consulter les légendes.** Dans **Match rapide → Configurer → Légendes**, sélectionner une des dix fiches, ou utiliser Précédent et Suivant sur petit écran. Chaque photo reste fixe. Les notes sur 115 et les six attributs sur 100 sont des estimations propres à PLEIN AXE. Ces joueurs réels restent hors des compositions jouables.
- **Jouer avec les effectifs rétro.** Dans **Configurer**, faire défiler **Équipe A** de chaque côté jusqu’à **Onze rétro 90** ou **Onze rétro 00**. Ouvrir **Mon équipe** pour examiner les notes des titulaires. Les 22 joueurs fictifs ont désormais leurs propres qualités. Le club choisi fournit le maillot et les remplaçants.
- **Reconstruction.** Utiliser `rojo build default.project.json -o build/PleinAxe-v2.80.0.rbxl`. Les modules photo sont inclus dans le commit historique `25e10b0`. Pour les régénérer, placer les dix fichiers du [manifeste](scripts/portraits/archives280/sources.json) dans `build/QA280/Sources` en conservant leurs noms et lancer `node scripts/portraits/archives280/import.cjs` avec Sharp et une version de Node qui prend en charge Zstandard. Voir les [attributions](ASSET_LICENSES.md).

**Effectifs et portraits · 2.79** — [Ouvrir la version locale](build/PleinAxe-v2.79.0.rbxl) · [Comparer 28 portraits](build/QA279/Envoi/Comparatifs.html) · [Voir les 22 créations rétro](build/QA279/Envoi/Retro.html) · [Annuaire privé](build/QA279/Prive/Joueurs.csv) · [Photos locales et rendus](build/QA279/Prive/Comparatifs.html).

Dans **Match rapide → Configurer**, appuyer sur **Équipe A** au-dessus du nom du club de chaque côté. Le sélecteur propose l’équipe B si le club a des joueurs supplémentaires, puis les onze rétro des années 90 et 2000. Le chiffre de l’équipe B indique le nombre de nouveaux joueurs. Les autres places restent occupées par leurs coéquipiers du club. Pour choisir les titulaires de ton équipe, ouvrir **Mon équipe** avant le match. Changer de club rétablit l’équipe A. Les variantes sont réservées au match simple.

442 retouches individuelles dont 204 sur les huit clubs prioritaires. Les 433 joueurs précédemment hors des 26 sont affectés à 102 équipes selon les fichiers locaux. Les onze rétro sont des créations originales. [Validation et limites](TEST_REPORT.md) · [Origines des réservistes](build/QA279/Reserve/Origines.csv). Reconstruction locale avec `rojo build default.project.json -o build/PleinAxe-v2.79.0.rbxl`.

**Coiffures des effectifs · 2.78** — [Ouvrir la version locale](build/PleinAxe-v2.78.0.rbxl) et lancer Play. [Comparatifs Studio](build/QA278/Envoi/Comparatifs.html) · [Revue privée avec les photos](build/QA278/Prive/Comparatifs.html) · [Décisions par fiche](build/QA278/Audit/Effectif.csv) · [Procédure et limites](scripts/portraits/coiffures278/README.md).

Les huit coiffures pilotes restent prioritaires. Les 3 726 autres fiches documentées utilisent les réglages par portrait. Les 233 sans photo conservent leur ancienne coupe. Pour reconstruire le jeu, utiliser `rojo build default.project.json -o build/PleinAxe-v2.78.0.rbxl`. [Étude d’origine des huit pilotes](build/QA277/Prive/Comparatifs.html).

**Prototype AXE-01** — Dans [la copie de test Studio](build/QA276/Test.rbxl), lancer un match rapide. Les touches de la rangée supérieure **9** (ancien ou nouveau) et **0** (cadrage) sont réservées au laboratoire. Le [dossier technique](scripts/portraits/prototype276/README.md) décrit les sources, les réglages Blender, les budgets et les limites. Aucun remplacement permanent des portraits par AXE-01 dans `default.project.json`.

**Reprise des portraits 2.75** — La [galerie locale](build/QA275/Comparatifs.html) recense les 98 silhouettes retravaillées et les 401 recherches de référence. Elle contient des liens locaux à conserver sur le poste de travail. Utiliser uniquement le [dossier d’envoi](build/PLEIN-AXE-Captures/A-LIRE.html) pour partager les captures Studio sans les photos de tiers. Le rapport détaille les trois reculs et le cas incertain.

Simulation de football 11 contre 11 pour Roblox. Vous dirigez tout un onze en passant d’un footballeur à l’autre depuis une caméra télévisée. L’ordinateur anime les autres joueurs. Les 128 clubs fictifs et 16 sélections partagent quatre architectures de stade. Le centre des Rives accueille les entraînements.

## Portraits · 2.74.0

Pour examiner un joueur, ouvrir `build/QA274/Comparatifs.html` sur le poste qui contient les photos. La recherche accepte un nom, un identifiant ou un numéro de portrait. Le sélecteur d’angle synchronise les deux versions Studio. « Par écart » classe les silhouettes les plus éloignées de la référence avant les retouches. « À revoir » montre d’abord les plus fortes baisses mesurées après les retouches. Vérifier ces cas à l’œil, en particulier les cheveux blonds et roux. La mesure porte uniquement sur la surface occupée par les cheveux vus de face.

Pour envoyer les rendus sans les photos, décompresser `build/PLEIN-AXE-Captures.zip` et ouvrir `A-LIRE.html` en conservant les sous-dossiers. Les 166 planches de chaque version suivent le même ordre. Les 54 gros plans comprennent 12 portraits tirés au sort et un témoin.

### Reprendre les retouches

- Garder l’inventaire et les photos hors du dépôt. Les dossiers locaux `QA269`, `QA272` et `QA273` contiennent les sources des comparaisons. Depuis la racine, `scripts/portraits/photo274.py` contrôle les références et reconstitue la base 2.73. `scripts/portraits/coiffures274.py` régénère les six corrections de silhouette dans `HairProfiles.luau` et vérifie les valeurs résolues dans Luau. Les choix artistiques par portrait restent dans `PortraitReview.luau`.
- `HairSections.luau` et `HairFlow.luau` traitent les boucles, les retours des tempes et la teinte des pointes. Les ondulations longues de `FootballerHair.luau` suivent la raie et les courbes des tempes. Les profils de type `l` avec `waveFrame` utilisent des mèches de devant distinctes. Vérifier séparément le bandeau et les contours d’oreille. Le personnage personnalisable et les sauvegardes ne sont pas modifiés.
- Dans la galerie locale en mode Play, utiliser `tests/studio-portrait-batches.luau` à 1 920 × 960 avec éclairage neutre. Conserver les couples JPEG et JSON dans `build/QA274`. Pour les effectifs, trois colonnes et huit lignes suivent `build/QA272/cohorte.json`. Pour les gros plans, une colonne et trois lignes suivent `extrait.json`. Le script de capture applique cinq angles par portrait. Les essais de mouvement passent par `tests/studio-portrait-sections.luau`.
- Avant de remplacer les médias, préparer les références avec `livraison274.baseline()`, lancer `scripts/portraits/bilan274.py` puis `scripts/portraits/livraison274.py` après les trois rotations. Le rapport partiel accepte `--partial`. Les rapports, identifiants et photographies restent locaux.

## Coiffures · 2.73.0

Pour examiner les portraits, ouvrir `build/QA273/Comparatifs.html` sur le poste qui contient les photos. Le sélecteur change l’angle des deux rendus Studio ensemble. L’ordre reprend les seize premiers reculs de silhouette de `build/QA272/Volumes/priorites.csv`, puis J351749 et le témoin J1004725. Pour partager les captures seules, décompresser `build/PLEIN-AXE-Captures.zip` et ouvrir `A-LIRE.html`.

Les réglages par portrait se trouvent dans `PortraitReview.luau`. `HairSections.luau` guide les mèches sur le cuir chevelu, avec un tracé commun aux deux niveaux de détail. Vérifier les changements dans la galerie avec `tests/studio-portrait-batches.luau` et la tenue des racines avec `tests/studio-portrait-sections.luau`. Après export local des planches et des rotations dans `build/QA273`, `scripts/portraits/coiffures273.py` produit le comparatif et une archive séparée sans les photos.

Pour reprendre, vérifier les volumes de face et les reflets des nouvelles mèches en lumière de stade, puis poursuivre la liste de la version 2.72 à partir de J372267. Le classement initial ne tient pas compte des retouches de cette version.

## Portraits et coiffures · 2.72.0

Le jeu charge les retouches par identifiant depuis `src/shared/PortraitReview.luau`. Un joueur convoqué en sélection retrouve ses réglages de club. Le créateur de carrière reste indépendant. William Gomes, J1004725, conserve les valeurs de la version 2.71. Les photographies et les noms de référence restent sur le poste de travail.

Pour la revue locale, ouvrir `build/QA272/Comparatifs.html`. La navigation permet de confronter la photographie principale à deux captures Studio et de parcourir cinq angles. Le curseur de superposition fonctionne de face quand les yeux ont été repérés. Le bouton de contrôle des écarts parcourt les reculs de silhouette mesurés. Un score de silhouette ne mesure ni la coiffure entière ni la ressemblance du visage.

Le fichier `build/QA272/Suivi/suivi.csv` distingue les photographies relues, les modifications des paramètres effectifs, les planches capturées, les observations et les contrôles en match. Les observations concernent la passe indiquée au moment du contrôle. Voir [le protocole de reprise](scripts/portraits/REPRISE-272.md) avant de produire un autre lot.

## Visages des effectifs · 2.71.0

Les deux clubs retenus dans chacun des 16 pays et les 16 sélections disposent de portraits individuels pour leurs 26 places, réservistes compris. Les joueurs présents à la fois en club et en sélection conservent le même visage. Les 1 248 places correspondent à 1 116 joueurs distincts. Les 88 premiers réglages restent en place. Parmi les 1 028 autres joueurs, 981 ont une référence photo, 38 une apparence provisoire faute de photo et 9 une création originale du centre de formation.

Ouvrir `build/QA271/Selection.html` pour tester la reconnaissance sans nom, filtrer par équipe et choisir **Révéler et comparer**. La vue privée associe la photo locale aux deux versions Studio et permet de changer d’angle. Seul le dossier `build/PLEIN-AXE-Captures` et son ZIP sont destinés au partage. L’index `A-LIRE.html` fonctionne hors ligne avec ses planches et vidéos. Extraire l’archive avant de l’ouvrir.

Le jeu local se trouve dans `build/PleinAxe-v2.71.0.rbxl` et les portraits dans `build/Galerie.rbxl`. Les fichiers publiables restent soumis à la vérification des droits par le propriétaire.

## Visages des effectifs · historique 2.70.0

La sélection prioritaire comprend 88 joueurs, dont le témoin J1004725. Les 87 autres portraits disposent de réglages individuels de pilosité, sourcils, iris, teinte et proportions. Le comparateur privé `build/QA270/Selection.html` commence par les vues en tenue sans nom. Il permet ensuite de révéler la référence locale, l’ancien rendu et les vues Studio de la nouvelle version. Les réservistes apparaissent aussi dans les planches en tenue.

Le jeu local se trouve dans `build/PleinAxe-v2.70.0.rbxl` et la galerie dans `build/Galerie.rbxl`. L’index `build/PLEIN-AXE-Captures/A-LIRE.html` réunit les captures, les vidéos et une revue sans les photos sources. Les mesures, leurs limites et la méthode de reprise figurent dans `TEST_REPORT.md` et `scripts/portraits/README.md`.

## Tête pilote · historique 2.68.0

Ouvrez `build/Galerie.rbxl` dans Studio, lancez la partie et cherchez `J1004725` (William Gomes). Vérifiez la ligne frontale, le fondu autour de l’oreille, les paupières et la moustache en tournant le modèle. Ce portrait utilise deux jeux de textures partagées entre le visage et ses parties mobiles, puis entre la coupe et ses fibres. La carrière personnalisée conserve son propre modèle. Le match local se trouve dans `build/PleinAxe-v2.68.0.rbxl`.

La page privée `build/Etude-pilote-268.html` met le modèle de référence en regard des photographies locales. Les images sources restent hors de l’archive.

## Coiffures · historique 2.66.0

Lancez `build/PleinAxe-v2.66.0.rbxl` dans Roblox Studio. Dans Carrière joueur, ouvrez Apparence. La page Cheveux permet de modifier la couleur principale. « Teintes et texture » règle les racines, les pointes, les mèches, la densité et le bouclage. La rubrique Coupes donne accès au catalogue et à « Coupe et dégradé » pour les longueurs, la ligne frontale et le type de dégradé. Les profils enregistrés en versions 1 à 4 sont relus avec les réglages supplémentaires au neutre. Seule la validation de la fiche enregistre le nouveau choix dans le parcours habituel.

La [galerie de contrôle](scripts/portraits/README.md) et les scènes de match partagent la construction des cheveux. Les 3 744 places des 144 équipes correspondent à 3 534 identités, avec 433 autres portraits de travail. Un même joueur en sélection et en club garde sa coupe. Le catalogue des 120 coupes de carrière reste indépendant des profils des clubs.

Les 20 paires entre 2.65 et 2.66 sont archivées dans `build/QA267/Ancien266`. Le comparatif photo privé `build/Comparatif-local.html` présente l’archive 2.65. Conservez `build/QA266/Ancien265` et `build/QA265/Ancien264` pour ses planches historiques.

Les deux places de contrôle utilisent un dictionnaire de noms local exclu du projet Rojo de référence. Ces variantes orthographiques ne constituent pas une autorisation de diffusion. Les formes peu visibles sur les photographies sont estimées, notamment à l’arrière du crâne.

## Gabarits et portraits · 2.58.0

Ouvrez `build/PLEIN-AXE-Captures/A-LIRE.html` pour voir les quatre joueurs en pied, les bras avant et après correction et la courbe sous le menton. Toriyama et Montel mesurent tous les deux 1,78 m, avec des carrures différentes. Torreira passe à 1,85 m et Barlow conserve ses 1,95 m. Les noms et les identifiants de club restent inchangés. Montel utilise une surface de visage dessinée directement pour lui. Les créations de carrière conservent leurs propres réglages.

Dans Studio, ouvrez `build/PleinAxe-v2.58.0.rbxl` pour jouer ou `build/Galerie.rbxl` pour examiner un portrait. Les comparatifs utilisent le même cadrage pour les deux versions. La paire en pied partage aussi le même sol pour montrer la différence de taille.

## Quatre profils individualisés · 2.57.0

Ouvrez `build/PLEIN-AXE-Captures/A-LIRE.html` pour voir Montel et Barlow, puis Toriyama et Torreira à la même échelle, de face et de profil. Chaque joueur a aussi son propre comparatif avec la 2.56. Les joues ont repris du volume et le bord de la mâchoire suit désormais une pente propre au portrait. Dans Studio, lancez `build/Galerie.rbxl` pour examiner une fiche ou `build/PleinAxe-v2.57.0.rbxl` pour jouer. Les autres titulaires et les créations de carrière gardent leurs réglages précédents.

## Quatre portraits en mouvement · 2.56.0

Dans `build/PLEIN-AXE-Captures/A-LIRE.html`, la version 2.55 reste à gauche et la nouvelle à droite. Les quatre portraits sont ceux de Mario Montel, Kaito Toriyama, Vasco Torreira et Joe Barlow. Le fichier `Galerie.rbxl` permet de les revoir individuellement dans Studio. Le menton, l'angle de la mâchoire, le creux des joues et le cou ont été ajustés par joueur. Le reste de l'effectif conserve ses proportions.

## Quatre portraits de face · 2.55.0

Ouvrez `build/PLEIN-AXE-Captures/A-LIRE.html` pour voir les versions 2.54 et 2.55 côte à côte, en lumière fixe puis en mouvement. Dans `Galerie.rbxl`, comparez la ligne du menton, l'oreille et le cou des quatre joueurs ci-dessous. Le nouveau contrôle `tests/studio-portrait-proportions.luau` relève les proportions et vérifie cinq expressions dans Studio. Les autres portraits et la création de carrière conservent leur construction habituelle.

## Étude des profils · 2.54.0

Cette passe concerne quatre joueurs. Pour comparer le contour du menton et la nuque, ouvrez `build/PLEIN-AXE-Captures/A-LIRE.html`. Dans `Galerie.rbxl`, lancez la lecture puis cherchez Kaito Toriyama, Mario Montel, Vasco Torreira ou Joe Barlow. Le dégradé très court est celui de Mario. En match rapide, Real Encinar contre Westmere City réunit trois de ces profils dans les titulaires du 4-3-3. Vasco joue pour POR.

## Visages et tenues · 2.53.0

Les joueurs des clubs et de l’atelier partagent les mêmes paupières, les mêmes expressions et les mêmes familles de coiffures. Les cheveux, les traits et la morphologie de chaque fiche restent indépendants. Les maillots sont plus ajustés au buste. Les manches tiennent compte de la présence du sous-maillot.

Sur PC, utilisez les rubriques à droite. Sur un petit écran tactile, les six raccourcis se trouvent en bas. **Joueur** ouvre la carrière individuelle. Dans l’atelier, **Défaire** annule un réglage et **Retour** quitte l’atelier sans l’appliquer. **Appliquer à ma fiche** revient au formulaire de carrière. Pensez à confirmer la fiche.

Dans le onze de départ par défaut, retrouvez Kaito Toriyama et Mario Montel (ENC, 11 et 10), Vasco Torreira (POR, 9) et Joe Barlow (WES, 10). Le comparatif local `build/PLEIN-AXE-Captures/A-LIRE.html` regroupe les vues de face et de trois quarts, les clips et les résultats des essais. Les noms et les effectifs du jeu restent fictifs.

Dans **Carrière joueur → Personnaliser le joueur**, ouvrez **Visage**, **Regard**, **Profil** ou **Contours**. Le bouton **Détails du visage** reste à côté du titre, même sur téléphone. Il donne accès à cinq réglages supplémentaires par rubrique. **Réglages de base** revient aux premiers curseurs. **Zone ↺** rétablit uniquement les réglages de la page visible. Pour comparer deux visages sans l’influence des cheveux et de la barbe, choisissez **Visage nu**.

Ouvrez `build/PleinAxe-v2.53.0.rbxl` dans Roblox Studio et lancez **Play**. Après le parcours d’introduction d’un nouveau profil, **Match rapide → Lancer le match** affiche les deux onze. La commande de construction est `rojo build -o build/PleinAxe-v2.53.0.rbxl`.

Dans **Carrière joueur → Personnaliser le joueur**, choisissez **Anatomie**. Les cinq curseurs changent séparément le cou, le torse, les bras, les cuisses et les mollets. Utilisez **Face**, **Profil** et **Dos** pour juger la silhouette, puis **Appliquer à ma fiche**. Sur une carrière existante, passez par **Modifier le joueur** et enregistrez la fiche. Ces cinq réglages sont purement visuels. **Corps** et **Allure** conservent leurs effets habituels. **Tenue** règle la coupe, le col, les manches et les longueurs du short et des chaussettes. Les couleurs viennent du club.

Les titulaires, remplaçants, gardiens et personnages sans portrait utilisent la même construction anatomique. La fiche du joueur et ses paramètres déterminent la silhouette sans travail manuel par club. Les mains et chaussures du match ont moins de subdivisions. L’atelier et la galerie gardent les détails des doigts, lacets et crampons.

Ouvrez `build/PLEIN-AXE-Captures/A-LIRE.html` pour comparer les versions et lire les clips. `rojo build tests/portraits.project.json -o build/Galerie.rbxl` produit le banc de contrôle local.

## Portraits individuels

La bibliothèque contient 3 566 apparences individuelles. Les équipes disposent de 26 places chacune. 3 225 identités sont utilisées dans au moins un effectif et 341 restent consultables en galerie. Les noms fictifs et la progression des carrières sont conservés.

Dans **Carrière joueur → Personnaliser le joueur → Coupes**, choisissez une famille et une miniature puis ajustez la hauteur. **Visage nu** masque temporairement la pilosité. **Avant** montre la fiche d’origine. Appliquez les réglages puis sauvegardez le joueur dans la carrière.

L’[atelier interne](scripts/portraits/README.md) explique comment retrouver un identifiant, conserver les retouches et produire les fichiers de contrôle sans publier les références privées.

## Clubs, sélections et compétitions · 2.48.0

- Dans **Match rapide → Configurer**, utilisez **Pays** pour parcourir les 16 pays. **D1 / D2** change de division. Les flèches changent d’équipe. **Nations** ouvre la sélection du pays et **Clubs** ramène à sa première division. La barre sous le blason montre la couleur de la tenue.
- **Format** propose le match simple, l’élimination directe et les coupes. La coupe nationale réunit huit clubs. Le Trophée interclubs et la Coupe des nations réunissent chacun seize équipes. Les autres rencontres sont simulées. L’hôte garde un tableau pendant la session. Une autre coupe remplace ce tableau.
- Dans **Carrière manager**, choisissez le pays, la division puis le club dans la liste. Comparez les styles, les niveaux et les budgets avant de créer votre carrière. Les deux divisions de chaque pays comptent chacune quatre clubs. Une saison se joue en six journées aller-retour, sans promotion automatique.
- Dans le **Bureau du manager**, le calendrier présente vos scores en premier, y compris à l’extérieur. **Préparer le match** met en avant un joueur de champ adverse et une consigne adaptée au style collectif. Vous pouvez ajuster votre onze, jouer ou simuler la rencontre.
- Dans **Transferts**, changez de poste avec les flèches de gauche et de club avec celles de droite. Le recrutement propose le meilleur niveau accessible, le plus gros potentiel jusqu’à 23 ans ou le meilleur niveau pour au plus 15 % du budget restant. L’échange concerne deux joueurs au même numéro d’effectif et au même poste. Vérifiez qui part, qui arrive et la somme restante avant de confirmer. Le coût inclut les frais et la différence positive de valeur. Une recrue moins chère ne crée aucune rentrée d’argent. Le budget couvre toute la carrière.
- **Composition** permet de vérifier les recrues, de modifier le onze et de consulter les caractéristiques. Les plans de numéros restent associés aux clubs. Seule la carrière manager utilise les transferts de sa sauvegarde. Sélectionnez deux cartes pour permuter deux joueurs de champ ou deux gardiens. Les cinq premiers remplaçants sont sur le banc de match.
- Dans **Carrière joueur**, **Pays suivant** accélère la recherche du club de départ. Le vestiaire présente son maillot et son blason. Les 128 clubs sont disponibles. Les coupes se jouent dans Match rapide.

## Équipement des joueurs · 2.46.0

Dans **Carrière joueur → Personnaliser le joueur → Équipement**, choisissez les chaussures, la protection des tibias, le sous-maillot, le bandeau et les bandes de poignet. Utilisez le sélecteur de tenue sous l’aperçu pour essayer les couleurs du club ou les gants du gardien. Validez la fiche, puis créez ou sauvegardez le joueur. Les accessoires sont personnels. Le choix du maillot dépend du match.

Dans **Match rapide → Configurer**, appuyez sur la tenue sous le nom du club pour passer de Domicile à Extérieur puis Alternative. Le gardien reçoit ses propres couleurs et ses gants. Les réglages d’équipement ne changent aucune statistique sportive.

## Commandes de l’atelier · 2.45.1

Dans **Carrière joueur → Personnaliser le joueur**, les deux flèches font pivoter le joueur de 45°. Les loupes ajustent le zoom. Entre elles, appuyez sur le cadrage pour alterner entre visage, vue en pied et buste. Les deux commandes du dessous changent la tenue et la pose. Changer de tenue depuis un gros plan recadre le joueur sur le maillot.

## Atelier du joueur · 2.45.0

Dans **Carrière joueur**, choisissez **Personnaliser le joueur**. Si votre carrière existe déjà, ouvrez d’abord **Modifier le joueur**. Le nom, le numéro, le poste et le pied préféré restent sur la fiche. L’atelier propose huit catégories de cinq réglages, quatre points de départ, un tirage aléatoire et un retour aux valeurs par défaut.

Faites glisser les curseurs ou utilisez les chevrons. Sur le personnage, un glissement horizontal le fait tourner et un glissement vertical incline la caméra. Les commandes sous l’aperçu changent le zoom, la tenue et le geste. Les écrans compacts permettent de faire défiler les réglages. La taille va de 162 à 202 cm. La plage de poids suit la taille. Les écarts sportifs affichés sont des transferts théoriques avant plafonnement des notes.

**Appliquer à ma fiche** conserve le brouillon. Revenez sur la fiche et choisissez **Créer ma carrière** ou **Sauvegarder le joueur** pour confirmer l’enregistrement côté serveur. **Annuler** restaure le brouillon d’entrée. La tenue de prévisualisation et la caméra sont temporaires. [Galerie locale et vidéos](build/PLEIN-AXE-Captures/A-LIRE.html).


## Portraits et tenues · 2.44.0

Pour examiner les nouveaux joueurs, ouvrez la [galerie locale](build/PLEIN-AXE-Captures/A-LIRE.html) ou lancez la construction Rojo dans Studio. Le numéro 11 de l’accueil permet de comparer le visage et les épaules. **Carrière joueur** conserve les huit coupes et les trois gabarits. En match, plus le visage occupe de pixels, plus le moteur restitue les détails du regard, de la peau et des cheveux.

Vérifiez que les API de maillages et d’images sont autorisées pour votre expérience. Les maillages et les cartes de couleur sont produits sur le client. Les fichiers de personnage et les textures ne nécessitent aucun téléchargement externe.

## Avant le coup d’envoi · 2.43.0

L’accueil affiche les étapes du chargement, puis la recommandation de commandes. Choisis **Continuer** avec la souris, le tactile, Entrée ou le bouton sud de la manette. Les flèches et la croix directionnelle permettent de cocher **Ne plus afficher ce message**. Ce choix masque le conseil aux prochaines connexions. Il conserve la première partie et sa progression.

Franchis la porte entre les deux jalons, accélère puis attends la remise. Le repère **Passe** suit le partenaire. Sur l’appel suivant, vise les chevrons devant lui. Les quatre angles verts indiquent une zone à viser dans le but. Après le changement de plan, repère le défenseur puis le porteur adverse. Un essai manqué reprend au même exercice.

## Première partie · 2.42.0

Un nouveau profil commence sur le terrain. Suis le repère vert, accélère puis attends la passe de ton partenaire. Sur PC, le curseur permet de viser indépendamment de la course en modes hybride et souris. En défense, la commande de tir sert à tacler. La pause rappelle la commande et le geste en cours. Les premières situations sont guidées. La dernière laisse jouer quatre contre quatre pendant au moins 14 secondes de simulation. Il faut réussir une passe, cadrer ou gagner un duel pour conclure.

Après cette introduction, le menu sépare les matchs et carrières de la préparation. Un repère dans l’en-tête explique la rubrique pointée ou sélectionnée. Sous Entraînement, **Rejouer l’intro** permet de refaire le parcours et de le quitter depuis la pause. **Tutoriel guidé** lance les onze exercices par commande. Les vingt-trois ateliers et l’arène restent accessibles.

Les anciens profils gardent leur accès direct au menu. Avec le stockage Roblox actif, une interruption de la première partie conserve la dernière étape enregistrée. Un nouveau Play dans Studio utilise par défaut un profil local temporaire, il relance donc l’introduction. Pour tester plusieurs sessions avec les mêmes données, utiliser la construction jetable et le stockage local décrits dans TEST_REPORT.md.

## Commandes interactives · 2.41.0

Dans **Paramètres → Configurer les commandes**, choisis **Clavier + souris**, **Xbox**, **PlayStation** ou **Tactile**. Bascule entre **Attaque** et **Défense**. Appuie sur une touche pour la repérer, puis sélectionne-la sur le schéma pour consulter son rôle. Sur PC, les trois clics figurent à côté du clavier. Les gâchettes hautes LB/RB ou L1/R1 changent de schéma.

- **Réattribuer** écoute la prochaine entrée du périphérique choisi. Les flèches de la fiche parcourent également les actions sans touche. Changer une commande contextuelle modifie les deux rôles de la même touche. Xbox et PlayStation partagent le même profil de jeu.
- **Réglages** sépare les aides aux passes et aux tirs. La sensibilité modifie la réponse des sticks et la course au curseur. La visée à la souris reste directe. Sur manette, règle chaque zone morte séparément. Sur mobile, sélectionne un bouton, puis **Échanger la position** et le deuxième bouton. Le joystick reste à gauche.
- **Par défaut** demande confirmation avant de restaurer les commandes des quatre vues. Les équipes, la progression, le son et la caméra sont conservés.
- **Tutoriel** démarre directement le parcours facultatif. Il reste accessible depuis **Entraînement → Tutoriel guidé**. Le dernier exercice demande de marquer du côté du cercle. Sur PC en mode hybride, vise dans le but avec la souris.

[Tests et limites](TEST_REPORT.md) · [Mesures](tests/results/studio-2.41.0.json)

## Commandes tactiles · 2.40.0

Déplace ton pouce gauche sur le joystick pour courir et viser. À droite, appuie brièvement pour une passe légère ou maintiens pour charger le geste. Relâche pour le jouer. Les emplacements restent fixes quand le ballon change de camp.

| Avec le ballon | En défense | Glissement depuis le bouton |
|---|---|---|
| Passe | Changer | Le nouveau joueur est indiqué par le losange. |
| Tir | Tacle debout ou Couper sur un ballon libre proche | En attaque, vers le haut pour piquer ou vers le bas pour placer. |
| Centre | Glissé | Vers le bas pour dégager en attaque. |
| Prof. (passe en profondeur) | Pressing du coéquipier | Vers le haut pour appeler un partenaire ou demander la sortie du gardien en défense. |
| Sprint | Sprint | Maintiens vers le bas pour protéger ou contenir. Avec le ballon, glisse latéralement pour feinter. |

Une passe commencée avant une perte de possession est annulée. Relève le doigt pour choisir une nouvelle action. Les coups de pied arrêtés et le tutoriel proposent les gestes adaptés. En Carrière joueur, sollicite une passe, une profondeur, un centre ou un tir quand un partenaire a le ballon. En défense, **Contenir** remplace le changement de joueur dans ce mode.

Dans **Paramètres → Commandes tactiles**, ajuste la taille, la position et l’opacité. Fais défiler la page pour consulter les gestes. **Entraînement → Tutoriel guidé** enseigne les commandes en onze étapes. [Essais dans Studio](TEST_REPORT.md) · [Données](tests/results/studio-2.40.0.json).

## Commandes PC · 2.39.0

Dans **Paramètres → Confort de jeu → Commandes PC**, choisis **Hybride** pour courir au clavier et viser à la souris. C’est le réglage par défaut. Par exemple, maintiens **D** pour courir à droite, pointe un partenaire à gauche et relâche le clic droit pour lui passer le ballon. Le mode **Souris** ajoute la course vers le pointeur. Rapproche le curseur du joueur pour ralentir ou immobilise-le à ses pieds. Les touches de déplacement ont la priorité. En mode **Clavier**, les touches de direction orientent aussi le geste. Utilise **C** pour passer et **X** pour tirer.

Maintiens puis relâche au dosage souhaité. Pendant la charge, le cercle est vert sur un partenaire, blanc sur la pelouse et doré dans le but. Une cible verte indique le joueur pointé. La portée, les déplacements et les interceptions peuvent empêcher la passe d’arriver. En jeu ouvert, vise directement une hauteur dans la cage avec le tir normal. Les penalties et les coups francs gardent leur réglage spécifique de puissance et d’effet. L’assistance faible, standard ou forte règle la tolérance autour des partenaires. Personnalise chaque raccourci dans **Paramètres → Configurer les commandes**. Les profils antérieurs gardent leurs affectations personnalisées. [Essais dans Studio](TEST_REPORT.md) · [Relevés](tests/results/studio-2.39.0.json).

## Habillage de match · 2.38.0

Le temps, les clubs et le score se lisent sur une seule ligne. Chaque liseré reprend la tenue du match. Le trait court sous un club indique la possession. La dernière case donne la période, avec P1 et P2 en prolongations et TÀB pour la séance. Le temps additionnel apparaît à droite. En bas, le trait sous le nom du joueur indique son endurance. La flèche pleine marque le joueur contrôlé, le losange son prochain partenaire sélectionnable.

Les décisions se lisent sous le score. Les célébrations, présentations et fins de période utilisent un bandeau en bas à gauche. Sur téléphone, les penalties donnent accès directement à Tir, Placé et Piqué, ou à Plonger en défense. Le radar s’efface si la largeur libre manque. [Contrôles dans Studio](TEST_REPORT.md) · [Mesures](tests/results/studio-2.38.0.json).

## Placement et reprises · 2.37.0

Un avant-centre disponible engage avec un soutien en retrait. Au six mètres, deux défenseurs s’écartent et un milieu décroche pour offrir une passe courte. Les partenaires de touche et les lignes du corner se placent avant le départ du ballon. Le serveur vérifie les positions à la commande et au contact, même si la préparation est passée.

Voir [le bilan Studio](TEST_REPORT.md), [les mesures comparées](tests/results/studio-2.37.0.json) et la galerie locale build/PLEIN-AXE-Captures/A-LIRE.html.

## Les temps forts · 2.36.0

Dans le tunnel, les gardiens applaudissent et les joueurs saluent la tribune. Après un but, le buteur peut lever les bras, serrer le poing, sauter ou saluer. Un partenaire à portée le rejoint pour lui taper dans la main. Regardez aussi le défenseur après un arrêt et les échanges entre joueurs à la pause. La caméra de jeu reste en place lorsqu’une frappe est repoussée et que le ballon est encore jouable.

Voir [le bilan Studio](TEST_REPORT.md), [les contrôles des scènes](tests/studio-match-events.luau), [les mesures](tests/results/studio-2.36.0.json) et la galerie locale build/PLEIN-AXE-Captures/A-LIRE.html.

## Les appuis et les gestes · 2.35.0

En match rapide, accélérez avec le ballon, freinez puis repartez en sens inverse. La foulée suit la vitesse réellement atteinte. Le pied de pivot reste au sol jusqu’à la reprise d’appui ou la touche suivante. En défense et dans les buts, les pas sont plus courts sur les côtés. Les frappes, les tacles et les parades se terminent par une reprise d’équilibre qui peut s’interrompre à la commande suivante.

Voir [le bilan Studio](TEST_REPORT.md), [les mesures comparées](tests/results/studio-2.35.0.json) et la galerie locale build/PLEIN-AXE-Captures/A-LIRE.html.

## Les gardiens · 2.34.0

En face-à-face, observez la distance entre le gardien et sa ligne. Il ferme l’angle plus vite si personne ne couvre l’axe. Sur une aile, un appel vers le second poteau peut le retenir. Une trajectoire accessible se joue à deux mains ou au poing selon la pression. Après une prise au sol, le gardien peut se décaler pour dégager sans heurter l’attaquant. Sur une passe en retrait volontaire au pied, il joue au pied même après un rebond.

Voir [le bilan Studio](TEST_REPORT.md), [les résultats comparés](tests/results/studio-2.34.0.json) et la galerie locale build/PLEIN-AXE-Captures/A-LIRE.html.

## Le jeu de passes · 2.33.0

Visez un partenaire. Un appui court privilégie le soutien proche, un appui plus long cherche le joueur suivant et accélère la passe. Avec la disposition par défaut, utilisez E ou A sur manette Xbox pour jouer au sol, R ou Y pour servir un appel et F ou X pour lever le ballon. Le clic droit joue au sol et le clic molette centre. Les commandes personnalisées restent disponibles.

Pendant le trajet, le receveur se déplace vers le point de rencontre. Orientez-le dans une nouvelle direction pour reprendre la main. Pour une remise en une touche, relâchez la passe suivante juste avant la réception. Une interception annule la remise. Les trois niveaux d’assistance ajustent la tolérance de visée.

Voir [le bilan Studio](TEST_REPORT.md), [les résultats comparés](tests/results/studio-2.33.0.json) et la galerie locale build/PLEIN-AXE-Captures/A-LIRE.html.

## En pleine course · 2.32.0

Pour garder le ballon près du pied, courez sans sprint. Accélérez en sortie de virage quand vous avez de l’espace. Relâchez le sprint en gardant la direction pour ralentir sans casser la course. Pour freiner franchement, relâchez la direction. Les premières touches orientées tiennent compte de la course du receveur. En défense, le pas latéral reste plus rapide que la course à reculons.

Pour comparer avec la version précédente, voir [les mesures](tests/results/studio-2.32.0.json) et [le protocole dans Studio](TEST_REPORT.md). La page locale build/PLEIN-AXE-Captures/A-LIRE.html regroupe les trois vidéos et les neuf images.

## Déplacements et conduite · 2.31.0

En match et à l’entraînement, une légère inclinaison du stick sert à marcher. La course sans sprint privilégie les changements de direction et les touches de balle courtes. Relâcher seulement le sprint permet de garder de l’élan. Relâcher la direction fait freiner le joueur. Une inversion franche commence dès le premier pas par un appui de freinage avant la relance. Avec le ballon, le sprint donne des touches plus longues et la qualité de dribble influe sur la vitesse.

Le [rapport Studio](TEST_REPORT.md) décrit le parcours de comparaison et ses limites. Consulter les [relevés du mouvement](tests/results/studio-2.31.0.json) ou ouvrir build/PLEIN-AXE-Captures/A-LIRE.html pour les vidéos locales.

## Réseau et fluidité du match · 2.30.0

Construire le place complet via default.project.json pour inclure le nouvel événement Motion. Pendant le jeu actif, le serveur envoie les poses du onze, de son adversaire et du ballon à 30 Hz. Le client lisse les trajectoires et anticipe légèrement les changements de course sans ballon. La simulation, les contacts, les décisions et le score restent sur le serveur. Aucune migration des profils.

Pour reproduire les essais, ouvrir le [rapport Studio](TEST_REPORT.md) et les [relevés avant et après](tests/results/studio-2.30.0.json). Les séquences filmées sont dans build/PLEIN-AXE-Captures/A-LIRE.html. La baisse de trafic est mesurée sur des séquences courtes. Le temps par image reste irrégulier selon la connexion et la charge du client.

## Finitions et contrôles · 2.29.0

Les portraits du vestiaire et de Mon équipe tiennent compte de la surface physique de l’écran. Le score, le radar et la fiche individuelle s’effacent pendant la pause et les remplacements. Pour reproduire les contrôles, consulter [le bilan Studio](TEST_REPORT.md) et [les mesures de cette livraison](tests/results/studio-2.29.0.json). Les captures et les clips de jeu locaux sont accessibles dans `build/PLEIN-AXE-Captures/A-LIRE.html`.

## Fluidité et qualité graphique · 2.28.0

Dans **Paramètres → Caméra et stade → Qualité graphique**, choisir **Performance** pour alléger les plans larges et les tribunes, **Équilibrée** pour le réglage par défaut ou **Élevée** pour conserver les ombres détaillées et davantage de mouvement dans le public. Le ballon, les contacts, les décisions de l’IA et le chronomètre gardent les mêmes règles.

Les [relevés Studio](tests/results/studio-2.28.0.json) accompagnent le [protocole et le bilan](TEST_REPORT.md). Les médias de la dernière livraison se trouvent dans le dossier local `build/PLEIN-AXE-Captures`.

## Avant le coup d’envoi · 2.27.0

À l’ouverture, le ballon, le logo animé et une barre de douze étapes accompagnent la préparation du menu. Sur un profil qui n’a pas masqué le conseil, choisir **Continuer** ou cocher **Ne plus afficher ce message** avant de continuer. Utiliser la souris, le tactile, les flèches ou la croix directionnelle, puis Entrée ou le bouton sud de la manette. Les réglages de réduction des animations de Roblox sont respectés.

Le choix suit le profil. Le place local sans stockage distant affiche « Profil Studio · session locale » et recommence avec un profil vierge quand on arrête Play. Le test de reconnexion sur deux sessions avec stockage de test se trouve dans TEST_REPORT.md. Les écrans de départ reprennent le club, l’affiche ou l’exercice sélectionné.

## Caméras et reprises · 2.26.0

Dans **Paramètres → Caméra et stade**, commencer avec **Télévision** et les trois réglages standard. Pour voir davantage de solutions de passe, choisir **Tactique** ou élargir le zoom optique. **Tribune** présente l’action en oblique. La hauteur et le recul déplacent la caméra, le zoom modifie l’angle de champ. Pour les anciens profils, le recul reste celui enregistré et le zoom optique démarre sur Standard.

En match rapide, laisser jouer la célébration pour accéder au ralenti. Appuyer sur **Entrée** pendant le replay plein écran pour revenir directement au coup d’envoi. Désactiver les replays dans les paramètres évite également cette attente. Une reprise n’accélère l’horloge qu’au départ du ballon.

## Appuis et enchaînements · 2.25.0

Dans **Match rapide**, une passe courte sans direction trouve désormais un partenaire en retrait dans le rond central. Pour enchaîner sur un ballon adressé au joueur contrôlé, relâcher la passe ou la frappe juste avant la réception. La commande expire au bout de 180 ms si le geste ne peut pas commencer. Un changement de joueur ou une interception l’annule.

Pour juger le freinage, sprinter avec le ballon, lâcher les commandes ou repartir dans l’autre sens. Le porteur peut retenir le ballon à portée du pied. Une balle déjà trop longue reste libre. En défense à la manette, la touche de changement de joueur agit dès la pression lorsque l’adversaire possède la balle. En attaque, elle conserve sa fonction de modificateur de lob.

## Au contact du ballon · 2.24.0

En match rapide, une frappe dans le côté du but tend les mailles latérales. Une frappe axiale plus puissante creuse le fond. Le bruit du filet intervient au contact, après le franchissement de la ligne. Le poteau et la barre ont leur propre son. Le ralenti plein écran rejoue le mouvement du filet.

Pour observer les appuis, accélérer balle au pied puis freiner ou bifurquer. Le ballon garde son élan entre deux touches et peut échapper au porteur. Les ourlets, les fanions et les brins de gazon sont des effets locaux. La qualité minimale et la réduction des mouvements limitent ces détails.

## Choisir un stade · 2.23.0

Dans **Match rapide → Configurer**, utiliser la commande à côté du pictogramme de terrain. Le réglage automatique alterne le Méridien, les Docks, les Saules et La Couronne pendant la session. En coupe automatique, La Couronne accueille le match. Un choix manuel reste actif pour les matchs rapides de la session jusqu'au prochain changement.

Les deux carrières utilisent la saison et la journée du calendrier sauvegardé. Une partie existante suit cette progression sans conversion.

| Saison | J1 | J2 | J3 | J4 | J5 | J6 |
|---|---|---|---|---|---|---|
| 1 | Saules | Saules | Méridien | Méridien | Docks | Couronne |
| 2 | Méridien | Méridien | Docks | Docks | Docks | Couronne |
| 3 | Méridien | Docks | Docks | Docks | Couronne | Couronne |
| 4 et suivantes | Docks | Docks | Docks | Couronne | Couronne | Couronne |

Le parc des Saules associe une tribune sous couverture pliée à une buvette en bois. Au Méridien, la galerie de presse occupe la tribune basse au sud. Aux Docks, on reconnaît les grues au-delà du toit, les poutres rouges et la pelouse en damier. La Couronne réunit trois balcons sous un anneau vitré, deux écrans suspendus et des tifos aux couleurs des clubs. Le score affiché provient du match.

Pour voir les Rives, ouvrir **Entraînement → Arène libre**. Le tutoriel et les exercices utilisent aussi le centre de nuit, son allée éclairée et ses terrains annexes.

Les virages nord-est et sud-ouest des trois enceintes fermées abritent des passages techniques. Ceux du nord-ouest et du sud-est rejoignent les paliers par un escalier. Les portes numérotées regardent le parvis extérieur. Aux Saules et aux Rives, les portails de maintenance terminent les clôtures. Ces aménagements font partie du décor.

Dans Studio, une fois le stade chargé, exécuter `tests/studio-envelope.luau` sur le client pour contrôler les raccords du plan, les accès, les couvertures, les 20 parcelles du quartier et la visibilité des mâts. Exécuter aussi `tests/studio-grounds.luau` côté client sur chaque site et `tests/studio-venues.luau` côté serveur pour les calendriers. Les visites filmées et les captures de cette version se trouvent dans `build/PLEIN-AXE-Captures/A-LIRE.html`.

## Personnages de la version 2.19.0

Dans **Carrière joueur**, changer de coiffure puis de numéro et vérifier le flocage dans le vestiaire, au coup d’envoi et pendant les ralentis. La silhouette, le visage et la tenue sont fabriqués par le même modèle dans les trois vues.

Pour vérifier les joueurs au repos et en mouvement, exécuter `tests/studio-characters.luau` puis `tests/studio-character-profile.luau` sur le client en match. La seconde sonde mesure 300 images sans enregistrer de vidéo. Lancer `tests/studio-replay-joints.luau` avant un ralenti plein écran pour vérifier les numéros, les déformations et les liaisons. Les résultats et les limites des essais locaux figurent dans [le rapport](TEST_REPORT.md).

## Jouer dans Studio

Ouvrir `build/PleinAxe-v2.48.0.rbxl` dans Roblox Studio et appuyer sur **F5**. Le match rapide affiche les deux clubs, la difficulté, la durée et le format directement sur le terrain. Choisir **Configurer** pour changer les équipes et les règles, ou **Lancer le match** pour jouer. Le terrain, le tunnel, la coursive, le vestiaire, la salle tactique et la galerie partagent le même décor 3D. Valider une rubrique déplace la caméra dans le centre. Dans **Mon équipe**, un plan de groupe précède le portrait du joueur de la fiche. Dans **Carrière joueur**, le vestiaire présente le personnage en cours de personnalisation. Dans **Carrière manager**, les commandes apparaissent à l’arrivée en salle tactique. Une validation anticipée à la manette y transfère le focus à l’arrivée. On peut toujours rejoindre une autre rubrique en cours de trajet. Le réglage Roblox de réduction des animations affiche directement le cadrage d’arrivée.

En portrait, la composition et le banc précèdent la fiche du joueur et les réglages tactiques. Pour contrôler le cadrage après une modification, lancer `tests/studio-menu-layout.luau` côté client en paysage et en portrait. Vérifier aussi les deux actions de l’accueil et le visage dans chaque aperçu. Le test `tests/studio-menu-frame-times.luau` mesure les durées des images au repos puis pendant six changements de rubrique. Le lancer à l’accueil, sans enregistrement vidéo.

Pour une revue visuelle, exécuter `tests/studio-menu-finish.luau` à partir de Match rapide dans le client Studio. Vérifier les résultats après les fondus, puis comparer les captures du même format. Dans une nouvelle session locale, lancer `tests/studio-menu-details.luau` avant de modifier la composition. Le script sélectionne deux fois chaque carte pour libérer la sélection sans échanger les joueurs. Il parcourt aussi les cinq catégories d’entraînement et leurs 23 fiches. Ces contrôles se limitent à l’interface. Sur les formats téléphoniques, la validation passe par le clavier virtuel de test.

Pour diagnostiquer une saccade, lancer `tests/studio-menu-trace.luau` comme LocalScript temporaire dans `PlayerScripts` sur un profil Studio local, depuis Match rapide. Récupérer la table retournée avec le lanceur de tests ou l’afficher. Les 42 changements de page utilisent des clics réels simulés. Les maxima sont en millisecondes et le délai `at` part du déplacement du pointeur. Le coût d’une fonction peut inclure celui d’une autre, les totaux ne s’additionnent pas. Le script restaure les méthodes observées. `tests/studio-menu-records.luau` vérifie dans les mêmes conditions la stabilité des fiches et leur actualisation lors des changements de record, puis restaure les données locales de présentation.

Pour chronométrer le premier affichage, inclure `tests/studio-menu-startup.client.luau` dans `ReplicatedFirst` uniquement dans une construction de diagnostic. Après F5, lire l’attribut client `Workspace.MenuStartup` cinq secondes après l’apparition du menu. Les repères partent du démarrage de la sonde, en millisecondes. La construction livrée ne contient aucune sonde.

Pour mesurer le premier match, démarrer une session F5 neuve, attendre la stabilisation du menu sur **Match rapide**, puis exécuter `tests/studio-match-launch.luau` côté client sans vidéo. La sonde clique sur le vrai bouton et suit le rendu pendant sept secondes. Elle relève l’arrivée des 22 squelettes, la sortie du menu et la présence des 22 maillots. Après un ralenti ou un retour au jeu, exécuter `tests/studio-match-kits.luau` avec les API Mesh / Image disponibles pour contrôler les tenues, les soudures et le retrait des copies.

Pour reproduire les ralentis, lancer un match rapide avec les replays activés. Exécuter `tests/studio-replay-sample.luau` sur le client avant le tir. Pour comparer plusieurs prises identiques, travailler sur une copie de diagnostic et ajouter à la fin de `Server` le contenu de `tests/studio-replay-shot.luau` en remplaçant son dernier `return installReplayTest` par `installReplayTest(match, Constants)` avant F5. Une fois les 22 joueurs présents, déclencher côté serveur `game.ServerStorage.ReplayShot:Fire("Goal")` ou `game.ServerStorage.ReplayShot:Fire("Post")`. La préparation impose les placements et la vitesse initiale. La collision, la décision de match, le ralenti et sa fermeture passent par le jeu. Conserver cette procédure hors de la construction de livraison.

Pour analyser le retour au match, utiliser la même résolution et lancer plusieurs fois le test de tir sans enregistrement vidéo. La sonde `studio-replay-sample.luau` rapporte les durées des dix premières images dans `exitTrace`, leur maximum dans `exit` et le maximum des images suivantes jusqu’à une seconde dans `tail`. `post95` couvre la seconde entière. `wide95` couvre les 1,5 premières secondes de lecture ou la durée écoulée avant une interruption plus précoce. `p95` porte sur la lecture complète et `over33` compte les intervalles au-delà de 33,33 ms. Sur une prise distincte, lancer `tests/studio-replay-visibility.luau` avant un but pour contrôler les maillots dans le champ et le retrait des copies. Répéter en passant avec **Entrée** pendant le plan large. Sur un autre but, `tests/studio-replay-joints.luau` vérifie les attaches, la coque du ballon et le retrait des équipements dès la première image du direct. Garder ces deux contrôles hors des prises chronométrées.

Pour vérifier les commandes dès la première image, ajouter `tests/studio-menu-early.client.luau` à `ReplicatedFirst` dans une copie locale de diagnostic. Lire `Workspace.EarlyMenu` après six changements de rubrique et contrôler le déplacement en pixels du premier bouton. Pour comparer le premier passage au suivant, démarrer une partie neuve sans cette sonde et exécuter `tests/studio-menu-cold.luau` dans le client à l’accueil. Les quatre valeurs par rubrique indiquent le 95e centile et le maximum en millisecondes, le nombre d’images au-dessus de 33,33 ms et le total d’images.

Les panneaux et le nom du lieu apparaissent en fondu. À la manette ou au clavier, la validation donne accès à la fiche pendant le déplacement de caméra. À la souris, une seconde validation de la rubrique permet d’ouvrir la fiche pendant le plan de présentation.

Au bord du terrain, le joueur de présentation alterne les jongles, les étirements et les gestes de tenue pendant que deux coéquipiers s’échauffent. Dans la galerie et le vestiaire, les partenaires peuvent se regarder, se répondre d’un geste puis reprendre leur préparation. Le vestiaire utilise l’effectif du club choisi en carrière.

**Lancer le match** utilise les clubs et les réglages affichés. **Configurer** ouvre le choix des clubs, des tenues, de la difficulté, de la durée et du format. Le format **Coupe** départage les égalités en prolongation, puis aux tirs au but.

La colonne des modes, à droite sur les écrans larges, donne accès au match rapide, aux deux carrières, à l’équipe, à l’entraînement et aux paramètres. Le multijoueur est indiqué « À venir ». **Entraînement** donne aussi accès à l’arène libre et aux statistiques. Les flèches du clavier, la croix directionnelle et le stick gauche déplacent le focus. **Entrée** et **A / Croix** ouvrent l’onglet ciblé. Sur l’onglet ouvert, une nouvelle validation place le focus dans son contenu. Les boutons d’épaule changent de section ou de périphérique dans **Commandes**. **Retour arrière** ou **B / Rond** ramène à l’écran parent, ferme les remplacements ou reprend le match depuis la pause.

Dans **Carrière manager**, choisir un club et créer une saison. Le championnat comporte six journées. Chaque journée avance après le coup de sifflet final ou après une simulation. L’écran affiche le calendrier, le classement, le dernier résultat et l’objectif de fin de saison. Une nouvelle saison devient disponible après la dernière journée. Le budget, les transferts et les contrats restent à développer.

Dans **Carrière joueur**, crée ton footballeur avec l’aperçu 3D, puis retrouve le prochain adversaire et ton objectif dans **Avant-match**. L’onglet **Progression** affiche l’XP, le bilan de carrière et les cinq capacités à améliorer. Pendant les journées, tu contrôles ton joueur, les dix coéquipiers sont pilotés par l’IA. Joue jusqu’au coup de sifflet final pour gagner de l’XP. La durée et la difficulté viennent des réglages du match rapide. Les changements de club et le multijoueur restent à développer.

En match rapide, **Initiation** laisse plus de temps pour fermer les lignes de passe. **Club** déclenche ses appels plus tôt. **Élite** libère le ballon plus vite sous pression et cherche plus souvent à entrer dans la surface avant de frapper.

Le **Tutoriel guidé**, accessible depuis **Entraînement** et **Commandes**, valide onze étapes dans un parcours sans chronomètre de match. Le centre propose aussi 23 exercices avec médailles et meilleur temps, ainsi qu’une arène libre. Les consignes suivent le périphérique utilisé. Dans **Équipe**, glisser un joueur du banc vers un poste ou sélectionner deux cartes. Une consigne individuelle peut accompagner chaque joueur de champ.

Dans **Paramètres → Configurer les commandes**, chaque action montre son rôle et son raccourci. Choisir le schéma du périphérique et sélectionner le bouton à modifier. Le mode **Auto** utilise les symboles de la manette détectée. Les modèles Xbox et PlayStation peuvent aussi être sélectionnés manuellement.

| Action | Clavier et souris | Manette |
|---|---|---|
| Déplacer, orienter | ZQSD (AZERTY) ou WASD (QWERTY), flèches | Stick gauche, visée au stick droit |
| Sprinter, protéger et cadrer | Maj, F | RT / R2, LT / L2 |
| Passe, profondeur, centre | Clic droit ou C, E, A (Q en QWERTY) ou clic molette | A / Croix, Y / Triangle, X / Carré |
| Tir, tir placé, ballon piqué | Clic gauche ou X, G, V | B / Rond, RB + B / R1 + Rond, LB + B / L1 + Rond |
| Tacle debout, tacle glissé | Clic gauche ou X, A (Q en QWERTY) ou clic molette. Accès directs B et N | B / Rond et X / Carré en défense, ou clics des sticks |
| Interception | Clic droit, C ou Ctrl en défense | — |
| Prendre le joueur marqué d’un losange | Espace sans ballon, Tab ou L | Appui bref sur LB / L1 |
| Sélection directionnelle | — | Impulsion au stick droit sans ballon |
| Pressing, appel, sortie du gardien | E en défense, R en attaque, R en défense. Accès directs H et T | RB / R1 en défense, croix bas, Y / Triangle en défense |
| Feinte et arrêt semelle | Y + direction, J | Impulsion au stick droit avec ballon, clic du stick droit |
| Pause, reprise | P, ou Entrée sur l’écran de pause | Affichage Xbox / pavé tactile PlayStation |

Maintenir une commande de frappe pour doser la puissance. Le pied d’appui se place pendant la préparation de la frappe. Pour défendre, cadrer le porteur avec **F**, puis lancer le tacle à portée du ballon. La récupération se décide au moment du contact. Avec le gardien, après avoir sécurisé un ballon, le clic droit ou **C** relance à la main et le clic gauche ou **X** dégage de volée. Lors d’une reprise, le bandeau indique le moment où le tireur peut jouer et le délai avant la relance automatique. Sur écran tactile, le joystick et cinq boutons changent automatiquement de rôle selon le jeu. La visée à la souris, l’entraîneur visuel et les ralentis se règlent séparément. Trois angles, trois hauteurs et trois niveaux de zoom sont disponibles. La musique, les effets sonores et l’ambiance du stade ont chacun leur volume dans **Paramètres**.

### Coups francs et penalties

Sur coup franc, vise à la souris, au stick droit ou avec les touches latérales en mode Clavier. **R** ou **croix bas** fait défiler la frappe droite, l’enroulée, la frappe rasante et la frappe levée. Maintiens la commande de protection (**F** ou **LT / L2**) et oriente latéralement pour régler l’effet. Maintiens puis relâche la commande de tir pour doser la puissance. Passe et centre restent disponibles. Sur écran tactile, les boutons du panneau changent la technique et l’effet.

Au penalty et pendant une séance, place la cible, charge la frappe, puis relâche quand le cercle mobile entre dans la zone verte. Le timing optimal réduit la dispersion. La puissance, la direction et la technique restent actives après la validation, pendant la prise d’élan. Pour défendre, place le gardien sur sa ligne et déclenche son plongeon au départ du ballon. Les deux reprises se pratiquent aussi depuis **Entraînement → Reprises**.

En conduite, **J** ou le clic du stick droit arrête la balle sous la semelle. Oriente la feinte par rapport au joueur pour faire un râteau vers l’arrière, un roulement sur le côté, un passement de jambe en diagonale ou une feinte de corps vers l’avant. Une inclinaison progressive du stick droit ou son maintien pendant la charge d’une frappe conserve la visée. Le modificateur de gestes facultatif réserve toute la course du stick à la visée quand il est relâché. Après un but de ton équipe, l’arrêt semelle déclenche une célébration.

En Carrière joueur, les commandes de passe, profondeur, centre et tir deviennent des demandes quand un coéquipier contrôle le ballon. Par défaut, utilise **C**, **E**, **A** (Q en QWERTY) et **X**, ou **A**, **Y**, **X** et **B** sur Xbox. Sur PlayStation, utilise **Croix**, **Triangle**, **Carré** et **Rond**. Le panneau affiche les touches configurées et la réponse du coéquipier. Il peut te servir, temporiser ou choisir une autre action si ton appel est couvert, hors-jeu ou mal placé.

Dans **Pause → Remplacements**, choisir un titulaire et un remplaçant, puis confirmer. Le banc compte quatre joueurs de champ et un gardien. Les changements s’appliquent à l’arrêt de jeu suivant, avec le passage de relais au bord du terrain. En séance de tirs au but, viser avec la direction de déplacement ou le stick droit, puis utiliser une commande de tir. Lors des tentatives adverses, utiliser la direction latérale pour déplacer le gardien.

Le match présente l’entrée depuis le tunnel, l’alignement des équipes et le coup d’envoi. À la mi-temps les joueurs repartent vers le banc. La fin montre des réactions différentes selon le résultat. Pendant le panneau de but de ton équipe, choisis **Bras ouverts**, **Poing levé**, **Saut** ou **Salut** avec **1 à 4**, la croix directionnelle (**gauche**, **haut**, **droite**, **bas**) ou un clic. Le choix reste disponible jusqu’à la fin du délai indiqué par le panneau.

Le réglage **Replays de match** active le ralenti automatique, en plein écran après la célébration d’un but et dans une fenêtre pour les arrêts spectaculaires, occasions franches, montants et fautes importantes. Le ralenti restitue les mouvements enregistrés sous deux angles. **Entrée** ou **Passer** ferment le replay. À la manette, utilise **B / Rond** en plein écran et maintiens **RB / R1**, puis appuie sur **LB / L1** pour fermer la fenêtre pendant le jeu.

**Entrée**, **B / Rond** ou le bouton **Passer** écourtent une présentation interrompant le jeu. Une décision d’arbitrage peut d’abord jouer le signal du sifflet ou du drapeau. Le bandeau de reprise indique ensuite quand jouer. Le chrono avance en secondes réelles pendant l’arrêt, puis reprend sa vitesse habituelle au contact qui remet le ballon en jeu. Sur un avantage, le jeu continue et l’arbitre peut revenir à la faute initiale si l’équipe perd l’occasion.

## Développer

```powershell
rojo build -o build/PleinAxe-v2.48.0.rbxl
rojo serve default.project.json --port 34873
pwsh -NoProfile -File tests/match-smoke.ps1
pwsh -NoProfile -File tests/match-smoke.ps1 -AISituations
pwsh -NoProfile -File tests/match-smoke.ps1 -KeeperSituations
pwsh -NoProfile -File tests/match-smoke.ps1 -AttackBenchmark
pwsh -NoProfile -File tests/match-smoke.ps1 -Academy -Keyboard
```

Les outils et leurs versions sont définis dans `rokit.toml`. Le compilateur Luau autonome sert aux tests. Les trois dossiers `src/shared`, `src/server` et `src/client` alimentent les conteneurs déclarés dans `default.project.json`. Le stade se construit au démarrage de la partie. Le plugin Rojo peut se connecter au port 34873. Pour synchroniser ponctuellement depuis MCP, exécuter [`scripts/sync-studio.luau`](scripts/sync-studio.luau) dans le DataModel `Edit` de la place locale.

Les personnages et leurs textures originales sont générés au lancement de chaque session. Pour une expérience publiée, le propriétaire active **Fichier → Paramètres de l’expérience → Sécurité → Autoriser les API Mesh / Image** dans Roblox Studio. Dans le Creator Dashboard, le réglage équivalent se trouve dans **Configurer → Paramètres → Enable Mesh / Image APIs**. Ouvrir ensuite un nouveau test et exécuter [`tests/studio-characters.luau`](tests/studio-characters.luau) dans le client pour vérifier que les maillages détaillés arrivent sur les 22 joueurs. Sans cet accès, certains volumes de secours restent visibles et les maillages du stade peuvent manquer. Vérifier les attributs de `PleinAxeArena.Architecture` dans le client. [Documentation Roblox](https://create.roblox.com/docs/reference/engine/classes/EditableMesh)

Le centre d’entraînement de l’accueil, son éclairage, son footballeur et son ballon sont rendus en 3D par Roblox. La caméra suit légèrement les mouvements de la souris. L’option Roblox de réduction des animations neutralise ce mouvement et les principales animations d’interface. Les paramètres se déploient en colonnes sur grand écran et défilent sur les petits écrans. **Musique**, **Effets sonores** et **Ambiance du stade** se règlent séparément. [Registre des ressources](ASSET_LICENSES.md)

Le Stade du Méridien joue en fin d’après-midi sous six sources lumineuses. La pelouse présente 14 bandes de tonte et des zones d’usure. Les tribunes ont des gradins, des écharpes et des drapeaux aux couleurs locales. Le client anime jusqu’à 72 groupes visibles à 15 Hz et jusqu’à 245 pendant une réaction. Le réglage graphique réduit conserve la foule de fond. Les chants montent par séquences et le niveau des tribunes évolue en fonction du danger, du score et de la fin de match. Des enregistrements distincts accompagnent les buts, les arrêts, les occasions manquées, les pas sur le gazon et les impacts sur le poteau et le filet.

- [Architecture](ARCHITECTURE.md)
- [Rapport de tests](TEST_REPORT.md)
- [Feuille de route](ROADMAP.md)
- [Registre des ressources](ASSET_LICENSES.md)

Dans une place publiée, le profil Roblox conserve automatiquement les réglages, les raccourcis du clavier et de la manette, les choix du match rapide, le onze de chaque club modifié, les consignes individuelles, les records d’entraînement et les deux carrières. Les statistiques générales des matchs rapides restent liées à la session.

La construction locale standard utilise un profil en mémoire pour chaque session Studio. Pour vérifier une reconnexion sur disque, créer une copie de test avec `pwsh -NoProfile -File tests/build-profile-studio.ps1`, lancer `python tests/profile-studio-store.py` et ouvrir `build/PleinAxe-profile-test.rbxlx`. Modifier les réglages et l’équipe, arrêter Play puis relancer la même place et contrôler les choix dans les menus. Le processus de test écoute sur la boucle locale et sauvegarde dans `build/studio-profile-qa.json`.

La sonde [tests/studio-profiles.luau](tests/studio-profiles.luau), exécutée côté serveur en mode Play, contrôle la progression depuis des sauvegardes anciennes et la protection face à une écriture concurrente. La vérification du DataStore Roblox se fait depuis le client Roblox sur une expérience privée de recette. Le mode Play de Studio utilise le stockage local décrit ci-dessus.
