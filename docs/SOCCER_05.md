# Soccer 05 · Du FBX à la pose en match

## Version 2.89

### Appuis et frappe en course

Le pas reste calculé à partir du déplacement réel. À grande vitesse, la jambe arrière se libère plus tôt si la hanche dépasse le pied. Le pivot en freinage et les appuis forcés conservent leurs propres règles. Le torse se penche moins au sprint. Les rotations des bras et les repères de chaussure sont préparés à la lecture des clefs. Sans conduite, le cycle libre fournit directement les bras. Les conduites gardent les prises 01 et 03.

Pour une frappe rapide de plein jeu avec la prise 09, la courbe de temps comprime davantage l’armé que le passage au contact. La vitesse de lecture rejoint celle de la source au repère 155. Au retour, le pied libre suit une limite de vitesse pendant 135 ms. Les ballons arrêtés gardent leurs propres temps d’élan. La simulation, les vitesses de déplacement, la commande et la date de départ de la balle restent inchangées.

### Voir le contact, y compris à 30 Hz

La simulation physique intègre déjà la première fraction du vol au moment de dessiner la pose de frappe. Le point d’impact mémorisé par le serveur restait juste, mais le ballon affiché avait déjà quitté la chaussure. Sur le tir en pleine course, cet écart atteignait 1,738 stud.

`Match:render` conserve le point exact de départ pour le premier échantillon de tir. Lorsque le flux de poses à 30 Hz tombe entre deux pas de la simulation à 60 Hz, il associe ce point au même geste du même tireur. La correction visuelle s’estompe en 120 ms le long du trajet. Un nouveau contact, une possession, une remise en jeu ou une remise à zéro l’annule. Si la première pose arrive avec plus d’un pas de retard, le rendu rejoint directement la trajectoire courante. Aucun paquet supplémentaire, aucune écriture de la position physique du ballon.

Pour reproduire, exécuter `tests/studio-setplay-samples.luau` avec `parity` à 0, puis 1 et enfin nil. Les deux premières valeurs mesurent l’échantillonnage à 30 Hz sur les deux pas possibles. Seul nil exporte la séquence à 60 Hz pour `studio-setplay-camera`. À l’impact, comparer aussi `advance` (distance du ballon présenté au point de contact) et `displayGap` (distance signée estimée de la pointe au ballon présenté). La géométrie de test échantillonne 36 points de la chaussure. Un test limité à `toeGap` manquerait un défaut du rendu.

### Refaire le contrôle avec les deux équipes

1. Construire une copie locale avec Rojo. Ouvrir dans Studio, jouer en solo et passer par Match rapide → Configurer. Choisir Olympique Massilia et Racing Lensois, Club et deux minutes.
2. Sur le client, exécuter `tests/studio-match-run.luau` avant de cliquer sur Lancer le match. Le pilote presse et relâche les touches par l’entrée virtuelle de Studio. Il ne modifie ni les arbitres, ni le temps, ni la position des joueurs. Le laisser aller jusqu’à la fin. Lire `workspace.MatchQA289:GetAttribute("Result")` et vérifier la phase finale, le temps, les contacts, les effectifs et les statistiques. L’observateur débranche ses événements et libère les touches. Après le retour au menu, retirer ce dossier de mesure avant de relancer.
3. Pour filmer séparément, mettre l’attribut `Recording` du dossier à vrai pendant la capture. L’attribut `Probe` exclut les prises MicroProfiler du relevé de temps entre images. Pour le plan de touche facultatif, lancer `tests/studio-match-lens.luau` côté client. Remettre `Lens` à faux à la fin de la prise. La caméra de diagnostic suit le porteur et laisse les acteurs et le ballon intacts. Refaire une partie sans aucun de ces outils avec le seul pilote.
4. Pour mesurer le coût isolé en pause, attendre les 22 attributs `KitReady` et les os `Bassin`. Exécuter `studio-gait-samples` puis `studio-motion-cost` côté serveur et `studio-skin-cost` côté client. Le test client parcourt huit poses différentes sur les 22 modèles déjà habillés. Seule la mise à jour des os est chronométrée. Pour comparer à poses identiques, encadrer les sources de `FootballerSkeleton` aux versions `3f24e1f` et courante dans deux fonctions locales `version288(script)` et `version289(script)` en tête du test. Initialiser `previous` et `S` avec ces fonctions appliquées à `module`. Les six paires alternent l’ordre des versions. Vérifier `err == 0` sur les transformations finales à la tolérance 0,0005. Ces copies ne sont jamais intégrées au jeu.

## Version 2.88

### Du pas au sprint

Le pack Soccer 05 propose des conduites et des gestes de football. Les boucles en place de Quaternius complètent la locomotion libre. `RunningCycle` échantillonne les trois allures d’après la vitesse au sol, la phase du pas et la durée de l’appui. Il divise la vitesse par l’échelle du corps et mélange la marche et la course entre 3,9 et 8,2 studs/s, puis la course et le sprint entre 8,6 et 16,7 studs/s. Le pied posé conserve son ancre. La jambe libre reçoit la trajectoire, l’orientation du genou et la bascule de chaussure. La vitesse de simulation reste celle du match.

En conduite, les prises 01 et 03 participent au buste et aux bras. Le recul avec protection utilise la 02. Les déplacements défensifs gardent les prises 18 et 19. Les neuf séries de jongles suivent les repères des prises 04 à 06. La tête et le buste accompagnent la trajectoire du ballon.

La source de locomotion peut être reconvertie avec Python et NumPy via `python scripts/mocap/locomotion.py build/QA285/References/Quaternius-Standard.zip`. Les 41, 29 et 21 clefs à 30 Hz comprennent une dernière clef de fermeture. Les 17 vecteurs locaux par clef sont stockés sur 16 bits signés, divisés par 16 384 à la lecture. [Origine et empreinte](../ASSET_LICENSES.md).

### Corps et vêtements

`Arena.pose` calcule un repère de bassin indépendant du sternum, partagé par les deux jambes et la correction des appuis. `FootballerSkeleton` retrouve l’axe grâce aux centres des hanches ou aux articulations locales. Le nouveau lien du short et les zones intermédiaires suivent le mouvement sans agrandir les paquets de 15 repères ni ajouter un second moteur d’animation. Les réglages de morphologie et les profils enregistrés restent inchangés.

### Frappes

| Geste | Prise Soccer 05 | Image de contact à 60 Hz |
|---|---:|---:|
| Tir en mouvement et coup franc direct | 09 | 155 |
| Coup franc puissant et penalty en force | 10 | 393 |
| Coup franc enroulé ou lobé, penalty placé ou piqué | 11 | 294 |

Les quatre coups francs sont des adaptations des gestes du pack. Le côté est inversé selon le pied du tireur. Le point de départ et la fin d’élan se trouvent du côté de l’appui. La pose d’impact suit l’instant de libération fixé par le serveur. Dans le jeu courant, douze images d’armé sont ramenées à la durée déjà disponible avant le contact. Le retour de la jambe conserve la cadence source. Une interruption amortit la rotation restante du buste.

### Reproduire les essais

En Play Solo, démarrer un match rapide, attendre le chargement des tenues et mettre en pause. Lancer `tests/studio-gait-samples.luau` côté serveur, puis `tests/studio-motion-camera.luau` côté client. Pour les frappes, exécuter `tests/studio-setplay-samples.luau` sur le serveur et `tests/studio-setplay-camera.luau` côté client. Dans ce dernier, choisir `only = "FreeKicks"` ou `only = "Penalties"` pour les séries complètes. Laisser `baseline = false` dans le test serveur pour exiger le bon geste et le bon contact. Le mode historique sert uniquement aux comparaisons avec 2.87.

Les scripts de contrôle utilisent un match distinct et des repères enregistrés. Pour le jeu en direct, sélectionner **Entraînement → Reprises → Coup franc direct** ou **Penalty**. Vérifier le mouvement des os du bassin en lançant `tests/studio-live-pelvis.luau` côté client pendant une séquence de jeu actif. [Mesures et limites](../TEST_REPORT.md).

Les sections suivantes décrivent les versions antérieures.

## Version 2.87

Les 21 prises d’[Anderson Rohr](https://andersonrohr.gumroad.com/l/mocap_pack5) ont été converties en courbes pour PLEIN AXE. La trame zéro de calibrage est exclue. Les données conservent 10 370 poses à 60 Hz. [Droits et provenance](../ASSET_LICENSES.md). Le squelette est celui de PLEIN AXE. Aucun identifiant d’animation externe.

| Prise | Contexte | Sélection temporelle et contraintes |
|---|---|---|
| 01 | Course et conduite rapide | Cycle de la foulée 243–277, orientation corrigée de 94°. Appui gauche, puis droit. Vitesse liée au terrain parcouru. |
| 02 | Protection et recul | Ramené droit à 240, relais gauche à 303, reprise de l’armé droit à partir de 205. Correction de 180°. La semelle suit la surface du ballon. |
| 03 | Trot et conduite à vitesse modérée | Cycle sur 53 images à partir de 90. L’appui droit est déphasé d’un demi-cycle. |
| 04–06 | Jongles à l’accueil | Neuf séries issues des trois prises. Chaque numéro de trame signé dans `MenuKeepUps` précise le pied et le moment de l’impulsion. Miroir selon le pied fort. |
| 07 | Touche | Les paumes rejoignent le ballon jusqu’à la trame 394. |
| 08 | Passe ordinaire | Intérieur du droit, trame 83. Les passes en profondeur gardent le geste spécialisé précédent. |
| 09 | Tir standard | Frappe du gauche, trame 155. Les coups francs conservent leurs gestes spécialisés. |
| 10–11 | Penalty fort et placé | Pied droit, trames 393 et 294. Le serveur fixe l’élan et le départ du ballon. |
| 12–14 | Célébrations | Glissade sur les genoux, bras levés et saut avec pivot. La pose cède la place au contact des mains si un partenaire vient féliciter le buteur. Le salut reste disponible. |
| 15–17 | Arrêts du gardien | Prise haute à deux mains au repère 316, déviation au repère 194, arrêt bas au repère 431. Miroir selon le côté et priorité au contact des gants. |
| 18–19 | Défense | Repli dans la fenêtre 22–267 et déplacements latéraux dans la fenêtre 44–411. Changement de côté par symétrie. |
| 20–21 | Cartons | Jaune simple, second jaune puis rouge, ou rouge direct à partir du second geste. Adaptation à la main portant le carton. La décision préexistante choisit l’action. |

### Construction

Obtenir le ZIP original auprès de l’auteur. À la racine du projet, avec Python 3.12, NumPy et `ufbx==0.0.5`, vérifier d’abord la conversion dans un répertoire local.

```powershell
python scripts/mocap/pack.py "$env:USERPROFILE\Downloads\Mocap_Pack_05_Soccer.zip" build/QA287/Rebake
```

Le script valide l’empreinte du ZIP, l’échelle, les axes et la cadence. Sans second argument il reconstruit les modules dans `src`. Chaque pose encode seize triplets d’entiers signés de 16 bits, soit 96 octets. Les directions sont au format Q14, le déplacement relatif du bassin au format Q10 en studs. Les buffers sont décodés à la demande. Seules les séries 04–06 vont au client. Les cycles courts de locomotion partagent un cache de trames orientées entre les deux équipes.

### Intégration

Le squelette de match reçoit ses quinze transformations de la simulation. Les actions de frappe, les gants, les scènes et les cartons ont priorité sur les cycles de course. Les mains, les appuis et les contacts avec la balle sont contraints sur le corps du jeu après lecture des directions de la prise. Le déplacement global reste celui du serveur. Aucun second pilote d’articulations. Aucun nouvel événement réseau. Les ralentis reçoivent les poses finales du flux existant.

Un FBX entier contient aussi des pauses, des retours de l’acteur et parfois des tentatives interrompues. En jeu, chaque action utilise sa fenêtre utile et rend le contrôle au mouvement suivant. Le pack ne contient pas de piste de balle ou de cycle autonome de sprint en ligne droite. Le choix de l’instant de contact s’appuie sur la vitesse des pieds et des mains, puis sur la géométrie des crampons ou des gants dans le jeu.

### Reproduire les essais dans Studio

Dans une copie locale en Play Solo, lancer Match rapide, attendre le coup d’envoi puis ouvrir la pause du jeu. Lancer l’un de ces scripts dans la barre de commande côté serveur, puis [la caméra](../tests/studio-motion-camera.luau) côté client. Attendre la fin de la lecture avant de lancer une autre séquence.

- [Duel et course](../tests/studio-stride-samples.luau) avec un adversaire placé devant le porteur. Les entrées sont appliquées à la simulation à 60 Hz.
- [Tir, touche, passe et penalties](../tests/studio-motion-samples.luau) en situation isolée.
- [Prise entière](../tests/studio-full-take.luau) en réglant `id` de 1 à 21. La valeur initiale 2 montre tout le mouvement de protection, sans ajouter de ballon fictif. Cette étude technique présente le mouvement du corps seul, sans la correction des contacts propre au match.

Les outils de contrôle dans `tests` ne sont pas inclus dans le jeu. Le retour à la version précédente peut se faire avec le fichier local 2.86.0 ou la construction Rojo du commit `23cc43c` dans un répertoire de travail distinct.

## Repères des prises 01 à 11

Source locale [Anderson Rohr, Free mocap pack 05](https://andersonrohr.gumroad.com/l/mocap_pack5), variante Rokoko Default. Mesures des FBX uniquement. L’ajustement au ballon et le contrôle en jeu restent distincts.

Les indices commencent à zéro à 60 images/s. La trame zéro est une pose de référence à écarter. La dernière trame numérotée est incluse. D signifie droite anatomique et G gauche. Les positions mondiales sont en centimètres. Y pointe vers le haut. En position de référence, +X va vers la gauche du sujet et +Z vers l’avant. Les prises en déplacement tournent dans ce repère.

| Prise et dernière trame | Entrée | Contacts estimés | Sortie |
|---|---|---|---|
| 01 Dribble 01 · 356 | 239–248 | D252 puis D284 pendant la relance vers −X. Autre poussée possible D42 dans le sens opposé. | 290–302, couper avant les passages sous zéro |
| 02 Dribble 02 · 542 | 18–30 | Ramené D37–40 vers +Z, possible poussée G173–176, puis accélération G472 vers +X et −Z. | Fin du ramené 51, premier appui G à 208, accélération poursuivie par D510–512 |
| 03 Dribble 03 · 204 | 115–125 | D129 G163 D186, d’abord vers +Z puis en diagonale vers −X et +Z. Prioritaire pour une courte conduite. | 193–203 |
| 04 Juggling 01 · 1383 | 63–78 | G87 G131 G166 G212 G252. Hauteurs de pointe approximatives 24, 20, 22, 28, 26 cm. | 264–270 ou relais D279 D325 D372 D410 jusqu’à 441 |
| 05 Juggling 02 · 1230 | 480–505 | D512 D555 D600 D646 D684. Premier coup de pied plus haut avec pointe à 36 cm et vitesse ascendante de 3,8 m/s. | 690–707 ou relais G711 G756 G796 G822 |
| 06 Juggling 03 · 1240 | 107–145 | G151 G198 G245 puis D278 D319 D356 D403. La levée initiale G131 à 16 cm peut servir à amorcer l’action. | 411–435, les deux pieds reviennent près du sol |
| 07 Throw In · 478 | Ramassage 35, maintien 125–354, recul 365–383, poussée 384–394 | Lâcher entre 394 et 395 vers +Z. Les poignets s’écartent de 24,5 à 32,9 cm entre 391 et 395. Les majeurs passent de 20,1 cm à 23,2 puis 27,0 aux trames 394, 395 et 396. | Accompagnement 396–410, retour 428–469 |
| 08 Side Foot Kick · 271 | 65–75, appui G stable 77–100 | D83, vitesse de pointe (0,2 / 0,9 / 5,2) m/s | Accompagnement 84–96, retour 119–124 |
| 09 Power Kick · 267 | 130–146, appui D 147–161 | G154–155. À 155, vitesse de pointe (−3,7 / 2,4 / 10,6) m/s. | Accompagnement 156–168, puis reprise d’appui en mouvement |
| 10 Penalty Kick 01 · 633 | 360–382, appui G 391–404 | D392–393. À 393, vitesse de pointe (−3,0 / 3,1 / 9,3) m/s. | Suivi 394–405, réception 429 |
| 11 Penalty Kick 02 · 525 | 264–284, appui G 288–302 | D293–294. À 293, vitesse de pointe (1,6 / 0,9 / 10,1) m/s. | Suivi 295–306, réception 331 |

## Méthode et limites

Le calcul reconstitue les positions mondiales par la hiérarchie des nœuds animés. Une vérification toutes les 100 trames contre la scène évaluée par ufbx a donné un écart inférieur à 0,001 cm. La vitesse est une différence centrée sur deux trames. La prise seule ne contient aucun nœud ballon pour confirmer l’instant exact. Les directions indiquées sont celles des extrémités, la simulation doit garder la maîtrise de la trajectoire.

Les conduites sont les moins certaines. Les candidats combinent un pied qui avance près du sol devant le bassin avec un appui opposé bas et presque immobile. Certaines accélérations peuvent correspondre à un simple pas ou à une feinte. Les jongles sont repérés pendant la montée rapide de la pointe avant le sommet du pied. Il faut ajuster la balle de présentation à la surface du crampon sur le personnage cible. Une transition de sortie courte est nécessaire pour les extraits coupés en milieu de série.

En touche, les mains passent à environ 40 cm du sol au ramassage et reviennent tout près du sommet du crâne avant le lâcher. Conserver une contrainte de tangence sur les paumes, vérifier la garde au front et garder les appuis jusqu’au départ. Les coordonnées du FBX ne doivent pas être appliquées directement aux longueurs de membres des joueurs.
