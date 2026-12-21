# PLEIN AXE · Sources d’animation 2.85

Cette vérification distingue les prises accessibles localement, les démonstrations et les tests dans le jeu. Les résultats d’exécution du projet sont consignés dans [TEST_REPORT.md](../TEST_REPORT.md).

## Quaternius · mouvements mesurés

L’[éditeur](https://quaternius.com/packs/universalanimationlibrary.html) propose sur [itch.io](https://quaternius.itch.io/universal-animation-library) une édition Standard gratuite. L’archive a été téléchargée sans compte ni paiement dans `build/QA285/References/Quaternius-Standard.zip`. Son contrôle d’intégrité a réussi. Le fichier `License.txt` confirme la [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Le dossier reste local.

Les deux FBX du répertoire Unity figurent dans l’archive. Les mesures portent sur les deux GLB de `Unreal-Godot`, qui contiennent **43 animations chacun**, sur le même squelette de 65 os. Aucun des clips ne représente une frappe de football, une touche ou un jongle. Les versions avec et sans déplacement de racine correspondent aux mêmes gestes.

| Boucle | Durée mesurée | Déplacement de la racine en version standard | Déplacement avec `_RM` sur Z |
| --- | ---: | ---: | ---: |
| `Idle_Loop` | 2,500 s | 0 | 0 |
| `Walk_Loop` | 1,333 s | 0 | 1,3 |
| `Jog_Fwd_Loop` | 0,933 s | 0 | 5,0 |
| `Sprint_Loop` | 0,667 s | 0 | 5,5 |

Les durées viennent des clés temporelles. Les distances sont exprimées en unités du fichier, entre la première et la dernière clé du nœud `root`. Pour garder les déplacements du serveur, retenir uniquement les rotations et les oscillations locales du bassin de `UAL1_Standard.glb`. La variante `_RM` risquerait de doubler le mouvement.

Sur la version standard, j’ai reconstruit les positions en parcourant la hiérarchie. À 30 échantillons/s, l’avant-pied gauche reste sous 0,04 unité de hauteur pendant 21 échantillons de marche, 5 de course et 4 de sprint. À droite, le sprint présente seulement 3 échantillons sous ce seuil. Ce repère de proximité du sol aide à régler la durée des appuis. Il ne mesure ni les collisions ni le glissement des crampons dans Studio.

## Anderson Rohr · prises à vérifier

Le créateur annonce pour [Soccer, pack 05](https://andersonrohr.gumroad.com/l/mocap_pack5) et [Fitness and Workout, pack 06](https://andersonrohr.gumroad.com/l/mocap_pack6) un usage personnel et commercial gratuit, crédit facultatif, sans revente ni redistribution des packs seuls. Les fiches annoncent respectivement 21 et 22 prises FBX à 60 images/s pour Rokoko Default, iClone et Manny UE5. Le téléchargement à prix libre passe par le panier Gumroad et demande [une adresse électronique](https://gumroad.com/help/article/282-how-do-purchases-work-for-my-customers). Aucun achat ni validation de commande n’a eu lieu. Les fichiers sources n’ont pas été trouvés dans Téléchargements. La licence interne, les axes, l’échelle et les clés de ces FBX restent à vérifier à réception.

| Priorité | Prises à obtenir | Vérification à effectuer sur le personnage de match |
| --- | --- | --- |
| 1 | Soccer `09_Power_Kick`, puis `08_Side_Foot_Kick` | Caler la traversée du pied sur le départ réel du ballon. Examiner aussi le coude opposé et l’appui. |
| 2 | Soccer `07_Throw_In` | Suivre les deux poignets simultanément derrière la tête et jusqu’au lâcher. |
| 3 | Soccer 01 à 03, puis 04 à 06 | Repérer chaque touche de conduite et de jongle sur les courbes avant de les comparer aux contacts du jeu. |
| 4 | Soccer 10 à 19 | Comparer les penalties, célébrations, arrêts et gestes défensifs. L’arbitrage est hors périmètre. |
| 5 | Fitness `05_Forward_Backward_Run`, 08 à 11 | Isoler le recul et comparer les quatre étirements à l’échauffement existant. |

Les numéros indiquent l’ordre des prises dans le catalogue. Aucun ne constitue un identifiant Roblox.

## Démonstrations sans fichiers importés

Dans l’[aperçu vidéo de Rohr](https://www.youtube.com/watch?v=Vrt9I59NUmM&t=24s), entre 24 et 27 s, les mains montent au-dessus du front, les coudes s’ouvrent et les jambes fléchissent avant l’extension des bras. Vers 30 à 34 s, le mannequin alterne genou levé et retour au sol. Le montage ne permet pas de confirmer l’instant exact du contact de la prise 09.

J’ai également examiné plusieurs images des cinq aperçus vidéo d’Animations.games. La [licence des fichiers vendus](https://animations.games/licensing) exclut la redistribution isolée et l’extraction des animations par les tiers. Aucun achat ni import de ces fichiers.

| Démonstration | Repère visuel observé |
| --- | --- |
| [Attente défensive](https://animations.games/moves/sc_idle_ready_stance) | Genoux fléchis, mains basses, léger transfert du poids entre les appuis. |
| [Avant le penalty](https://animations.games/moves/sc_penalty_waiting_stance) | Mains près des hanches, tête qui s’abaisse vers le ballon puis se redresse. |
| [Semelle](https://animations.games/moves/sc_sole_roll_r) | Regard vers le ballon, pied libre soulevé, retour sur deux appuis. |
| [Jongles du pied](https://animations.games/moves/sc_keepie_uppie_r) | Genou qui monte pendant que les bras stabilisent le buste. |
| [Jongles de tête](https://animations.games/moves/sc_header_juggle) | Menton levé sous le ballon, flexion des jambes et retour du regard vers le sol. |

## Adaptation au squelette du jeu

[FootballerModel](../src/shared/FootballerModel.luau) génère les segments. [FootballerSkeleton](../src/shared/FootballerSkeleton.luau) définit 13 articulations `Motor6D` et pilote aussi les os des surfaces déformables. [AthletePose](../src/shared/AthletePose.luau) fixe les longueurs et calcule les poses. La variante de portrait peut être ancrée et dépourvue de moteurs. Pour un essai d’import, sélectionner une copie du joueur de match comportant les moteurs et la tenue.

- **Orientation et taille.** Dans `A_TPose`, les épaules et poignets sont à 1,441 unité du sol. Le bras gauche pointe vers +X, l’avant du pied vers +Z. Conserver Y vertical et effectuer un demi-tour autour de Y pour la comparaison avec le repère du jeu. La jambe gauche mesure environ 0,829 unité de la hanche à la cheville, contre 1,76 stud pour le modèle nominal. Recaler les rotations locales sur la pose de repos propre à chaque squelette et garder les longueurs de la cible.
- **Correspondances.** Regrouper bassin et colonne sur le torse `Root`, cou et tête sur `Cou`. Reporter bras, avant-bras et main sur épaule, coude et poignet du même côté. Reporter cuisse, mollet et pied sur hanche, genou et cheville. Les nœuds `ball_l` et `ball_r` concernent les avant-pieds. Les doigts et les orteils n’ont pas de moteurs indépendants dans cette chaîne.
- **Essai isolé.** Comparer d’abord le FBX 09 adapté dans [Avatar → Animation Editor](https://create.roblox.com/docs/animation/editor), avec la pose procédurale suspendue sur la copie. Pour un squelette externe, Roblox décrit le chemin [Home → Import → Rig General → Rig Type → Custom](https://create.roblox.com/docs/characters/adaptive-animation). Vérifier chaque axe et le maintien des poignets avant de tester le 07. Utiliser les [marqueurs de contact](https://create.roblox.com/docs/animation/events) uniquement pour la comparaison visuelle avec l’événement serveur.
- **Limite d’intégration.** Il n’existe pas de champ d’identifiant pour importer ces mouvements dans ce système de pose. Une adaptation nécessiterait de convertir les courbes vers les articulations ci-dessus ou de prévoir un lecteur de pistes exclusif. Aucun FBX externe n’a été publié sur Roblox.
