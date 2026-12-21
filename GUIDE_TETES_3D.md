# PLEIN AXE · Choisir des têtes 3D pour le match et les gros plans

## Échantillon à vérifier avant toute commande

**Commencer par un seul visage d’essai, deux coupes radicalement différentes et leurs versions légères.** Demander un extrait importable avant de payer. Le meilleur test est une tête sans cheveux, vue de face et de profil, puis la même avec une coupe très courte et des boucles. Si la mâchoire, les paupières ou la jonction du cou dépendent des ombres d’une image promotionnelle, le défaut reviendra sous les projecteurs du stade.

Une bonne base générique accélère la production de visages distincts. Pour reproduire une personne précise, il faut aussi des vues de cette personne ou sa sculpture autorisée. Une photo frontale seule laisse notamment inconnus la projection du menton, le profil nasal, la nuque et le volume arrière de la coiffure. Aucune base ne garantit le rendu d’un autre moteur.

## Fichiers à demander à un artiste ou à un vendeur

| Priorité | À obtenir | Pourquoi |
|---|---|---|
| 1 | Fichier Blender modifiable avec tête, oreilles, raccord du cou, yeux séparés, paupières, intérieur de la bouche et dents. Visage neutre, bouche fermée, sans cheveux. Export FBX ou GLB prêt à tester. | Contrôler la silhouette et les expressions indépendamment de la coiffure. |
| 2 | Pour un lot, 6 à 12 visages réellement distincts avec les mêmes sommets dans le même ordre, la même découpe de texture (UV) et le même anneau à la base du cou par niveau de détail. | Partager textures, raccords et déformations. Une variante doit rester reconnaissable sans sa barbe ni sa coupe. |
| 3 | Cuir chevelu séparé, masques de densité, mèches texturées sur fines bandes 3D (« hair cards »), atlas de mèches avec transparence, racines et pointes. Coiffures adaptables au même crâne. | Faire les dégradés sur la peau, réserver les mèches au contour et éviter une double coque aux tempes. |
| 4 | Cartes de couleur diffuse sans ombre ni reflet peints, normales, rugosité, pigmentation, barbe et sourcils séparés. PNG sources en 2 048 px. | Pouvoir éclairer le visage de jour comme de nuit. |
| 5 | Squelette et poids modifiables, boucles de géométrie autour des yeux et des lèvres, exemples de clignement, rotation du regard, ouverture de bouche et rotation du cou. | Vérifier les articulations et adapter le modèle aux animations de PLEIN AXE. |
| 6 | Trois versions optimisées, même origine, échelle et orientation. Demander le nombre de triangles, de matériaux et de textures pour chaque version. | Éviter qu’un changement de détail déplace la tête ou fasse apparaître une démarcation dans la nuque. |

Les formes de visage modifiables dans Blender sont utiles pour préparer les variantes hors jeu. Il faudra adapter les déformations au système de PLEIN AXE. Un lot de formes Blender ne prouve pas que le visage s’animera tel quel dans Studio.

Pour les maillages de jeu ordinaires, Roblox documente une limite de **20 000 triangles par maillage** et **quatre influences d’os par sommet**. Les articles pour avatars ont des contraintes distinctes. [Spécifications de modélisation Roblox](https://create.roblox.com/docs/art/modeling/specifications)

Demander des normales OpenGL en espace tangent +Y, base MikkTSpace, et de la rugosité plutôt qu’une carte de brillance inversée. Peau et cheveux restent non métalliques. Tester la transparence des mèches dans Studio, surtout sur fond clair. [Guide Roblox des artistes](https://create.roblox.com/docs/onboarding/artists) et [textures PBR](https://create.roblox.com/docs/art/modeling/surface-appearance)

## Budget proposé pour le premier essai

Ces valeurs sont des cibles de travail pour la tête seule, avec le cou, les yeux et les cheveux. Elles excluent corps et tenues. Le choix du niveau se ferait selon la hauteur affichée de la tête, en pixels, en gardant une marge d’environ 15 % lors des changements pour éviter le scintillement.

| Usage | Tête à l’écran | Visage et cou | Cheveux | Textures visées |
|---|---:|---:|---:|---|
| Gros plan, éditeur, ralenti | Plus de 150 px | 7 000 à 10 000 triangles | 3 000 à 6 000 | 1 024 px par ensemble |
| Plan rapproché | 55 à 150 px | 3 000 à 5 000 | 1 000 à 2 000 | 512 à 1 024 px |
| Caméra TV | Moins de 55 px | 1 000 à 1 350 | 350 à 650 | Atlas partagé, cible 256 à 512 px |

En 2.74, la médiane mesurée est d’environ **18 500 triangles rien que pour les cheveux détaillés** et **1 670 pour l’ensemble tête et cheveux à distance**. L’intérêt est de réserver la géométrie aux volumes visibles, de porter les petits détails dans les textures et de conserver le coût actuel au loin. Remplacer des triangles par trop de couches transparentes peut coûter plus cher au téléphone.

- Première cible mobile, un seul gros plan à la fois, puis essai à deux. Sur PC, commencer à deux. Garder les autres têtes au niveau correspondant à leur taille à l’écran.
- Au loin, contour plein, teinte des racines et volumes principaux. De près, ajouter les mèches fines aux tempes et sur les bords. Limiter les couches de transparence superposées.
- Partager les textures par familles de peau et de cheveux. Charger les joueurs du match, puis le détail des gros plans utiles. Éviter les milliers de jeux de textures uniques en mémoire.
- Demander des mèches converties en maillage. Une coiffure uniquement fournie en particules de rendu, courbes Blender ou système de cheveux d’un autre moteur nécessitera une conversion.

## Références à réunir par personne

Idéalement sept photos de la même période et de la même coiffure. Face neutre, trois quarts gauche et droit, profils gauche et droit, arrière et dessus. Priorité à la face, au profil et aux trois quarts. Viser 1 000 pixels de hauteur pour le visage sur les vues principales. Inclure les oreilles, la racine des cheveux, le haut du crâne, la mâchoire et le cou. Préférer une lumière diffuse, un cadrage à hauteur des yeux, sans filtre, sans très grand-angle. Ajouter une photo avec sourire ou expression d’effort si disponible.

Ranger chaque dossier par identifiant de joueur. Conserver l’origine de chaque fichier et les usages autorisés. Pour une intégration, demander une licence écrite qui couvre la modification, l’optimisation et l’intégration dans un jeu Roblox distribué, ainsi que l’usage prévu de l’apparence de la personne. Écarter les extractions de jeux commerciaux et les lots dont la provenance est inconnue.

## Recherches à copier

- `realistic male head basemesh game ready shared topology same UV neck blendshapes Blender FBX LOD`
- `male scanned heads retopologized common topology neutral expression PBR game ready`
- `real time male hair cards curly afro locs fade scalp mask alpha atlas FBX LOD`

## Validation avant de généraliser

1. Importer l’échantillon localement et comparer les angles fixes avec les photos sous lumière neutre, au soleil et sous les projecteurs. Contrôler les oreilles, le profil du menton, la jonction du cou, les tempes, l’arrière du crâne et les mèches sur fond blanc puis sombre.
2. Tester clignement, regard, ouverture de bouche, sprint, changement de direction et ralenti. Filmer les passages d’un niveau de détail au suivant. Vérifier les ombres, le col, les dents et les bords transparents.
3. Rejouer la même séquence avec deux équipes de onze et les arbitres, avant et après. Trois essais d’une minute sur le PC et un téléphone réel, avec le même cadrage et les mêmes réglages. Relever le temps moyen et les 5 % et 1 % d’images les plus lentes, la mémoire, les pics de chargement, le temps CPU et le temps GPU. Viser 16,7 ms par image à 60 images/s ou 33,3 ms à 30 images/s. Vérifier aussi la chauffe après dix minutes.
4. Si les gros plans ralentissent, tester d’abord moins de mèches transparentes, puis un atlas plus léger, puis simplifier les zones invisibles. Décider sur les mesures. [Conseils de performance Roblox](https://create.roblox.com/docs/performance-optimization/design) et [essais sur appareil réel](https://create.roblox.com/docs/performance-optimization/test-on-hardware)

**Message au vendeur**

> Pouvez-vous fournir une tête masculine réaliste de démonstration en FBX ou GLB, le fichier Blender modifiable et deux coiffures séparées, dont une très courte et une bouclée ? J’ai besoin des vues de profil, de dos et en fil de fer, du nombre de triangles et de matériaux par niveau de détail, des textures PBR et d’un exemple de mouvement des paupières et de la mâchoire. Les autres têtes du lot partagent-elles les mêmes UV, l’ordre des sommets et le raccord du cou ? Pouvez-vous préciser par écrit les droits de modification et d’utilisation dans un jeu Roblox distribué ?
