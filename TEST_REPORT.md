# Rapport de tests

## Version 0.4.1 · 6 décembre 2026

### Consignes et commandes de l’académie

- **Roblox Studio.** Protection de balle lancée depuis l’onglet **Entraînement**. L’écran affiche **Ctrl gauche**, la consigne de placement et les secondes validées. Le maintien de la touche mène à la médaille. La pause garde l’écran de résultat ouvert, **Recommencer** remet la progression à zéro et **Retour au centre** ramène à l’entraînement. Un match rapide a ensuite été lancé et engagé au clavier.
- **Passes courtes.** Les trois passes ont été réussies au clavier avec la touche **E** affichée dans le bandeau. Le retour « Passe reçue dans la zone » apparaît sous la consigne, puis l’écran affiche la médaille d’or.
- **23 exercices initialisés.** 126 pastilles de commande ont été vérifiées dans Studio sur les profils clavier, manette et tactile. La protection affiche **J** après réassignation, **LT / L2** sur le profil manette et **Protéger** sur le profil tactile. Le contrôle vérifie aussi la combinaison du tir piqué, la page tactile à ouvrir et le signal d’une reprise. Les profils manette et tactile ont été testés par le code de l’interface dans Studio. Le matériel physique reste à vérifier.

### Comportement des exercices

- Le défenseur a récupéré un ballon placé de l’autre côté du porteur. Deux tacles glissés fautifs laissent l’élève sur le terrain et le tacle suivant peut valider l’essai. L’interception a été validée sur une passe réellement jouée et refusée quand le ballon a été pris avant la passe.
- Les deux passes en profondeur ont été réussies en orientant le receveur vers le cercle. Le contrôle couvre aussi la réception trop tôt et le centre qui survole la zone sans y retomber. Des réglages valides ont été trouvés depuis la position de départ pour les 12 exercices de passe, de frappe et de remise en jeu essayés avec une commande dosée.
- Les 106 contrôles ciblés passent dans Studio et en Luau autonome. Les trois matchs de contrôle en Luau autonome se terminent. StyLua, Selene et la compilation Luau passent. Studio reproduit l’avertissement historique sur l’identifiant `203785492`, absent des sources.

## Version 0.4.0 · 6 décembre 2026

### Menu et parcours du match dans Roblox Studio

- L’illustration embarquée s’affiche dans la place locale. Les six onglets et la page de configuration des commandes s’ouvrent à la souris. Les boutons d’épaule simulés dans Studio font avancer et reculer d’un onglet.
- Un match Élite d’une minute a été lancé depuis **Jouer** après avoir choisi Marée Boréale et sa deuxième tenue. Le client a reçu le club et la tenue sélectionnés. Le match a atteint sa mi-temps puis son résultat à 96 minutes. **Retour au menu** a réaffiché l’accueil et la relance a présenté un nouvel engagement à 0–0.
- Le coup d’envoi au clavier, la pause et la reprise ont été rejoués. Le serveur a reçu le déplacement avec sprint puis la consigne neutre au relâchement. Le tableau de score s’efface pendant l’entrée et revient au coup d’envoi. Les deux raccourcis du coach restent lisibles sur deux lignes à 710 × 675.

### Caméra, animations et simulation

- Le fondu d’ouverture donne sur le tunnel, puis la caméra monte vers la retransmission avant l’engagement. Un contrôle Luau de la caméra à 30, 60 et 144 images/s couvre le suivi, la transition et la réinitialisation de l’anticipation après une remise en jeu.
- Dans Studio, 341 poses couvrent la course, les touches en conduite, les passes, frappes, tacles, plongeons et célébrations. Les transformations restent finies et le raccord entre chaque cheville et son crampon reste dans la tolérance de 0,001 stud du test.
- Sur 180 images de jeu dans Studio à 710 × 675, la moyenne est de 60 images/s et le 95e centile du temps par image de 18,6 ms. La mesure concerne ce poste et cette fenêtre. Les essais physiques sur manette, écran tactile et appareils moins puissants restent à faire.
- StyLua, Selene et la compilation Luau passent. Les 95 cas ciblés passent dans Studio et en Luau autonome. Trois matchs de contrôle et les 18 confrontations appariées du banc d’essai terminent en Luau autonome. Les résultats des 18 confrontations sont identiques à ceux de la v0.3.1 avec les mêmes graines.
- La console reproduit l’avertissement historique sur l’identifiant `203785492`, absent des sources.

## Version 0.3.1 · 6 décembre 2026

### Attaque de l’IA sur des matchs complets

Chaque série compare les trois niveaux sur six confrontations identiques par niveau. Les quatre clubs, cinq formations à domicile et deux pilotes couvrent le pressing et le bloc bas. Pour une même confrontation, la graine, les équipes et les réglages du pilote restent fixes. Chaque match couvre deux mi-temps, le temps additionnel et le coup de sifflet final, avec un réglage de deux minutes réelles pour le temps réglementaire. Les tirs de la surface du tableau sont des tirs dans le jeu.

**Roblox Studio, 18 matchs complets.** Le banc d’essai exécute les modules serveur avec les instances, vecteurs et générateurs aléatoires de Studio. Il utilise un terrain de test et des entrées scriptées.

| Niveau | Tirs dans le jeu par match | Dont depuis la surface | Buts par match | Passes réussies par match |
|---|---:|---:|---:|---:|
| Initiation | 0,67 | 0,50 | 0,50 | 28,33 |
| Club | 1,83 | 1,00 | 0,83 | 35,00 |
| Élite | 3,00 | 1,67 | 1,67 | 38,83 |

Club tire davantage dans le jeu qu’Initiation sur trois confrontations et autant sur trois. Élite tire davantage que Club sur quatre et autant sur deux. Les trois niveaux restent sans tir dans le jeu sur une confrontation avec le pilote qui presse.

**Luau autonome, deux séries de 18 matchs après la refonte et une série de référence.** Les substituts de Studio dans ce banc d’essai produisent des trajectoires et des tirages différents. Les chiffres ci-dessous comparent les versions dans ce même environnement.

| Série | Mesure par match | Initiation | Club | Élite |
|---|---|---:|---:|---:|
| Référence v0.3.0 | Tirs dans le jeu | 1,17 | 1,33 | 1,17 |
| v0.3.1, mêmes graines | Tirs dans le jeu | 1,17 | 1,50 | 2,67 |
| v0.3.1, mêmes graines | Tirs dans le jeu depuis la surface | 0,83 | 0,33 | 1,50 |
| v0.3.1, graines décalées | Tirs dans le jeu | 1,33 | 1,83 | 2,67 |
| v0.3.1, graines décalées | Tirs dans le jeu depuis la surface | 0,83 | 0,83 | 1,00 |

La fréquence moyenne des tirs dans le jeu progresse avec la difficulté dans les trois séries de la v0.3.1. Sur les graines décalées, Élite dépasse Club sur deux confrontations, l’égale sur deux et produit moins de tirs sur deux. Le nombre de tirs de la surface varie aussi selon le pilote. Ces essais mesurent l’attaque face à des pilotes scriptés.

```powershell
pwsh -NoProfile -File tests/match-smoke.ps1 -AttackBenchmark -Reference v0.3.0
pwsh -NoProfile -File tests/match-smoke.ps1 -AttackBenchmark
pwsh -NoProfile -File tests/match-smoke.ps1 -AttackBenchmark -SeedOffset 10000
```

### Régressions du cycle de match

StyLua, Selene et la compilation Luau passent. Les 95 cas ciblés passent en Luau autonome et dans Studio. Le cas de mi-temps couvre une touche en attente au coup de sifflet, puis le passage à l’engagement de la seconde période. Les trois matchs de contrôle en ligne de commande couvrent aussi les remises en jeu, la pause, la fin de match et la relance depuis le menu.

Dans la copie locale de la v0.3.1, un match Élite d’une minute a été lancé depuis **Jouer** et engagé au clavier. L’interface a affiché la mi-temps puis le résultat à 90 minutes. Le bouton **Retour au menu** a réaffiché le menu. La relance est revenue à 0–0 en première mi-temps et la passe au clavier a remis le ballon en jeu. La console a seulement reproduit le message déjà relevé sur l’identifiant `203785492`.

## Version 0.3.0 · Historique

Version `0.3.0`, vérifiée le 6 décembre 2026.

### Contrôle statique et matchs complets

La construction Rojo `build/PleinAxe-v0.3.0.rbxl` est vérifiée avec StyLua, Selene et le compilateur Luau. `pwsh -NoProfile -File tests/match-smoke.ps1` fait tourner les modules de production en Luau avec des substituts pour la géométrie Roblox. Les trois matchs atteignent leur résultat et le pilote vérifie ensuite la relance. Les 95 cas ciblés sont aussi exécutés dans le DataModel `Server` de Studio avec ses instances réelles.

| Difficulté | Score domicile–extérieur | Tirs domicile–extérieur | Passes réussies de l’IA |
|---|---:|---:|---:|
| Initiation | 2–1 | 13–1 | 8 |
| Club | 2–0 | 13–1 | 13 |
| Élite | 2–1 | 15–2 | 14 |

Le pilote domine au nombre de tirs sur ces trois matchs. Ces résultats justifient un travail d’équilibrage avec des joueurs humains et sur d’autres configurations.

### Essais interactifs dans Roblox Studio

- **Remises en jeu.** L’engagement est resté hors jeu après l’autorisation. Le ballon est resté au point de départ sans propriétaire malgré le déplacement, le changement de joueur et le tacle. L’adversaire le plus proche était à 18,46 studs du point. Une passe au clavier a remis le ballon en jeu. Les cas serveur couvrent aussi le six mètres, la touche, le corner, le coup franc, le hors-jeu, le penalty et le délai automatique.
- **Ballon et gestes.** Le ballon visible mesure 0,52 stud. Les cas ciblés valident le dosage, la friction, le rebond, le poteau, le filet, la conduite par touches et une tête. L’entrée depuis le tunnel a affiché les deux équipes et leurs tenues.
- **Commandes et équipe.** La passe a été réassignée de `E` à `J` dans les paramètres. Seule la nouvelle touche a ensuite remis le ballon en jeu. Le glisser-déposer de Tiago Renac au poste de Sami Kerval a modifié le onze visible au coup d’envoi.
- **Académie.** Les 23 exercices ont été initialisés dans Studio. Le parcours de déplacement, lancé depuis le menu et piloté via les commandes serveur de déplacement, a donné une médaille d’or après quatre portiques. Recommencer a remis le compteur à zéro. L’arène libre lancée depuis le menu a affiché un joueur et un gardien. Le test ciblé couvre aussi les passes courtes et les tirs dosés.
- **Ralentis et son.** Un tir préparé sur la copie de test a franchi la ligne dans la simulation. Le ralenti a affiché les copies locales et s’est nettoyé à la reprise. La boucle des tribunes tournait et le sifflet était chargé. La préparation temporaire est retirée de la place sauvegardée.
- **Rendu.** Un échantillon de 132 images en match à 710 × 675 sous Studio donne 60 images par seconde en moyenne. Le 95e centile du temps par image est de 18,3 ms. Cette mesure concerne le poste et la fenêtre de test.

### Vérifications restantes

- Parcourir les 23 exercices manuellement du début à la médaille. Tester clavier, manette et tactile sur les appareils cibles.
- Tester l’équilibrage de l’attaque avec des joueurs humains et mesurer la fluidité sur des appareils modestes.
- Vérifier la sauvegarde des records entre sessions sur une place de test publiée. Studio utilise les profils en mémoire pour ces essais. [Documentation Roblox DataStore](https://create.roblox.com/docs/cloud-services/data-stores)
- La console signale au démarrage une incompatibilité de type sur l’identifiant `203785492`, absent des sources. Le message `Player:Move` a disparu avec les commandes de plateforme réglées sur `Scriptable`.
