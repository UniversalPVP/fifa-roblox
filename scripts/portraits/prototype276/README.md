# AXE-01 · Tête masculine pour le banc d’essai Studio

**Choix retenu** — Une tête CC0 de MakeHuman retravaillée dans Blender. Un seul portrait original, avec un cuir chevelu, des yeux, des sourcils et une coupe créés pour ce test. Le projet Rojo courant reste indépendant du laboratoire. Aucun achat.

## Les sept ressources examinées

Les nombres de cette section viennent des fiches des auteurs. Les comptes réellement relevés dans Blender et Studio sont séparés ci-dessous.

| Ressource | Ce qu’elle apporte | Décision |
|---|---|---|
| [Perfect Head](https://www.cgtrader.com/free-3d-models/character/man/male-head-realistic-perfect-head-1aa54e1d-7edc-4321-a3a3-85d1cb73510d) | Gratuit, cartes PBR 4K. L’auteur mentionne à la fois 7 000 et 14 000, la fiche affiche 7 000 polygones. | Le budget après triangulation reste à vérifier. Aucun import. |
| [Male Head Textured de Daniel](https://sketchfab.com/3d-models/male-head-textured-57058a999dee423899cc712099e328de) | [Fiche technique](https://api.sketchfab.com/v3/models/57058a999dee423899cc712099e328de) sous [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). 10 372 faces déclarées, cheveux peints sur le crâne. | Meilleur candidat gratuit pour une seconde étude de matière. Il faudrait neutraliser les cheveux peints, refaire les déformations et créditer l’auteur ainsi que les changements. |
| [Asian Male Head](https://www.cgtrader.com/3d-models/character/man/asian-male-head-4ea0dabf-58bf-4660-98ec-3d011dda112d) | Payant. 8 192 triangles annoncés avant subdivision et 23 092 après. | Le plus proche du budget parmi les deux têtes payantes, avant yeux et accessoires. Aucun achat. |
| [Male Head 02](https://www.cgtrader.com/3d-models/character/man/male-head-02-ef8323fb-1ed0-4e2f-a2db-436a0b95777f) | Payant. La version légère atteint déjà 10 118 triangles. | À simplifier avant de pouvoir ajouter le regard. Aucun achat. |
| [Free real-time hairstyles](https://www.cgtrader.com/free-3d-models/character/man/free-real-time-hairstyles-for-man) | 12 coupes, 114 906 triangles déclarés au total, soit environ 9 576 par coupe en moyenne. Autres chiffres contradictoires dans la fiche. | Étude de direction des mèches. Chaque chevelure aurait besoin de sa propre mesure. Pas de ressource intégrée. |
| [Haircut Blender de TurboSquid](https://www.turbosquid.com/3d-models/real-time-hair-haircut-3d-blend/1684293) | Cinq niveaux, de 85 624 à 4 390 triangles. | Le dernier niveau entre dans notre budget de gros plan. La progression entre distances sert de référence. Aucun achat. |
| [Humans](https://github.com/danielgruginski/Humans) | Dépôt CC0, génération paramétrique et niveaux de détail pour Unity. | L’idée de produire plusieurs distances à partir des mêmes paramètres convient à PLEIN AXE. Le style et le moteur diffèrent. On réutilise directement les données libres en amont. |

Les fiches CGTrader examinées indiquent « Royalty Free License (no AI) ». Aucun fichier CGTrader, Sketchfab, TurboSquid ou Humans n’a été incorporé. Les seules données externes du prototype proviennent des [ressources de base de MPFB](https://github.com/makehumancommunity/mpfb2/blob/master/LICENSE.md) et du [pack de textures système CC0](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html).

## Voir et reproduire le test

Ouvrir `build/QA276/Test.rbxl` dans Roblox Studio, lancer Play et commencer un match rapide. Attendre les deux équipes. **9** alterne entre les portraits du jeu et le même prototype sur les 22 corps. **0** passe de la caméra du match à la face, au trois quarts, au profil, à la nuque puis au trois quarts opposé. Une pression de plus revient au match. Les touches sont réservées à la copie Studio.

Pour reconstruire depuis la racine du dépôt avec Python, Pillow, NumPy, Blender 4.5 et Rojo disponibles dans le terminal, utiliser les commandes suivantes.

```powershell
python scripts/portraits/prototype276/fetch.py
blender -b --factory-startup --python-exit-code 1 --python scripts/portraits/prototype276/sculpt.py
blender -b --factory-startup --python-exit-code 1 --python scripts/portraits/prototype276/verify.py
python scripts/portraits/prototype276/assemble.py
```

On peut remplacer la deuxième commande par l’exécution du même fichier dans un environnement Python doté de bpy 4.5. Le téléchargement est limité à la base, aux cibles et à la texture répertoriées dans `sources.json`. Le script refuse les empreintes différentes. Les fichiers générés, la texture source et le fichier de travail Blender restent locaux. Le décodeur de laboratoire n’est pas chargé par le projet de jeu. Il conserve les têtes d’origine en mémoire pour que le retour soit immédiat.

## Ce qui est mesuré

Les sommes concernent la tête complète avec cou, yeux, sourcils et cheveux. Les corps, l’équipement et les tribunes sont inchangés. Le compteur sur chaque pièce provient des faces du maillage Roblox après création. Chaque face est un triangle. Les géométries proches emploient 209 mèches effilées réparties sur une surface ajustée au crâne. La coupe intermédiaire en conserve 45.

| Distance | Peau et cou | Regard et sourcils | Cheveux | Ensemble |
|---|---:|---:|---:|---:|
| Très près | 8 456 | 1 096 | 5 742 | **15 294** |
| Intermédiaire | 3 957 | 334 | 1 191 | **5 482** |
| Caméra TV | 1 166 | 140 | 312 | **1 618** |

Le laboratoire mesure la hauteur apparente de la tête avec la distance, le champ de vision et la hauteur d’écran. Le niveau proche s’active au-dessus de 128 pixels et se désactive en dessous de 108. La seconde transition utilise 46 et 37 pixels. Avec les 22 joueurs au loin, on obtient 35 596 triangles de tête répartis sur 66 pièces. Toutes réutilisent les mêmes sources. Ces comptes décrivent la géométrie disponible, sans préjuger des triangles effectivement dessinés après occultation.

Le groupe de trois textures de peau de 512 × 1 024 et celui des fibres de 128 × 128 représentent ensemble 6,19 Mio en pixels RGBA bruts. Le relief et la rugosité sont dérivés de la couleur et de bruit contrôlé. Ce sont des approximations, avec une texture de peau issue de MakeHuman. Cette estimation exclut les caches et les copies du moteur. Pour une mesure en jeu sans capture, exécuter côté client pendant le match `return require(game.ReplicatedStorage.PortraitLab).measure(6)`. Alterner avec **9** et contrôler les nombres de joueurs à chaque distance.

## Personnalisation et limites

Dans `AXE-01.blend`, sélectionner « AXE • Base » et ouvrir les clés de forme du maillage. Les 17 réglages sculptent le crâne, la longueur et la largeur du visage, les joues, la mâchoire, le menton, le nez, les lèvres, les oreilles et les yeux. Les coordonnées sont calculées sur la topologie commune avant réduction. Dans cette version l’export reconstruit la forme de base du script. Il ne relit pas une édition manuelle du fichier Blender.

La coupe est une pièce séparée. Les sourcils et les racines sont projetés sur le visage de référence. Pour généraliser, il faudra réévaluer les ancrages des yeux et du cuir chevelu après chaque combinaison de formes, puis reconstruire les trois distances et valider les extrêmes. La couleur de peau, la barbe et la coiffure ont un seul réglage de démonstration. La simulation affiche la pose du cou en temps réel. Les paupières, les lèvres et les expressions ne sont pas encore animées sur AXE-01. Prévoir des déformations dédiées pour le clignement et la mâchoire et réserver les détails fins aux grandes tailles apparentes. Le prototype ne permet pas de déduire le coût de 22 apparences uniques ni celui d’un téléphone.
