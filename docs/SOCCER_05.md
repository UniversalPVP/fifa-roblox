# Soccer 05 · Du FBX à la pose en match

En 2.86, cinq gestes utilisent des extraits de capture. Les numéros 01 à 06 dans la seconde partie sont des repères de travail pour la suite. Ils ne sont pas actifs en match.

| Prise | Fenêtre conservée à 60 Hz | Repère choisi | Utilisation réelle |
|---|---|---|---|
| 09 | 144–184 | 155, gauche | Frappe standard en jeu |
| 08 | 74–106 | 83, droite | Passe de l’intérieur |
| 07 | 371–415 | 394, deux mains | Touche, du recul à l’accompagnement |
| 10 | 369–421 | 393, droite | Penalty en force |
| 11 | 270–321 | 294, droite | Penalty placé |

## Reproduire la conversion

Obtenir le [ZIP d’Anderson Rohr](https://andersonrohr.gumroad.com/l/mocap_pack5). Avec Python 3.12, depuis la racine du dépôt, dans un environnement local disposant de NumPy et de `ufbx==0.0.5`, exécuter sous PowerShell

```powershell
python scripts/mocap/rohr_soccer.py "$env:USERPROFILE\Downloads\Mocap_Pack_05_Soccer.zip" --out build/Verification.luau
Get-FileHash src/server/SoccerKeys.luau,build/Verification.luau
```

Le convertisseur vérifie l’empreinte de l’archive. Les 224 échantillons conservés décrivent dix vecteurs locaux chacun. Les entiers représentent des dix-millièmes. Écarter les différences de fins de ligne en comparant sur deux machines. Le dépôt ne contient ni le squelette source ni les fichiers FBX.

## Adaptation sur le terrain

Le serveur de PLEIN AXE calcule les poses sur son propre squelette articulé. Importer une animation R15 en parallèle créerait deux pilotes pour les mêmes membres. `SoccerMotion` décode les courbes une fois et interpole les échantillons proches du contact. Le poids croît et décroît progressivement. Le sens du geste et les canaux des bras sont inversés ensemble pour changer de pied.

`Arena.pose` applique ces directions au buste, à la tête, aux bras et à la jambe de frappe. Le déplacement global de la capture est écarté. La simulation garde la position du joueur, le ballon, l’appui et la date de départ. Le dernier mouvement des mains ou du crampon reste contraint par la vraie position du ballon. La passe ordinaire a 50 ms de préparation et le tir 83 ms. Seule la fin de l’armé est reprise à cette cadence. Les doigts et l’expression du visage ne proviennent pas des FBX.

Le client et le replay utilisent la pose résultante via le flux existant. Aucun identifiant d’animation Roblox ni envoi de FBX n’est nécessaire. Les passes en profondeur, les autres frappes spéciales, la conduite, les jongles, les célébrations, les gardiens et la défense conservent leurs gestes précédents. Les deux prises d’arbitrage sont exclues par le cahier des charges.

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
