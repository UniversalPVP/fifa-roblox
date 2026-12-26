# Rapport de tests

## Entrée et vie du match · 2.91.0 en validation

[Avant, 2.90](build/QA291/Envoi/01-Avant-290.mp4) · [Entrée complète, 2.91 B](build/QA291/Envoi/02-Entree-291B.mp4) · [Extrait à mi-vitesse](build/QA291/Envoi/03-Ralenti-291B.mp4) · [11 captures](build/QA291/Envoi/A-LIRE.html) · [Mesures](tests/results/studio-2.91.0.json)

**État de validation.** Les mesures et les films Roblox Studio concernent la 2.90 et la révision intermédiaire 2.91 B. Après la mise à jour de Studio, l’éditeur demande une reconnexion et aucune session de jeu n’est accessible. Les changements postérieurs à B ont été contrôlés en local. Leur validation visuelle reste ouverte. La précédente galerie officielle reste disponible tant que la nouvelle prise n’est pas validée.

### Du clic à la première action

Studio sur PC, Play Solo, Match rapide, Olympique Massilia – Racing Lensois, Club, 4 min, fenêtre 2 531 × 1 172. Le compte de test de la copie locale avait déjà terminé l’initiation. Aucune modification du profil utilisateur. Départ des mesures au clic pour les deux premiers essais, au début de la transition pour B. Les temps de sonde diffèrent légèrement du minutage des vidéos.

| Essai | Confirmation | Fin du fondu | Début de la présentation | Engagement autorisé | Entrée visible |
|---|---:|---:|---:|---:|---:|
| 2.90, sans film | 2,844 s | 12,099 s | 2,844 s | 7,609 s | 0 s |
| 2.90, filmé | 2,954 s | 13,291 s | 2,954 s | 7,905 s | 0 s |
| 2.91 B, filmé | 0,283 s | 6,930 s | 11,731 s | 27,184 s | 15,453 s |

Sur la prise 2.90, la reprise était déjà disponible depuis 5,386 s quand l’écran a disparu. À cet instant 21 joueurs étaient équipés. Le 22e a suivi à 13,389 s. Sur B, le serveur a fini de préparer les deux équipes à 2,701 s. Le premier plan animé montre les tribunes. La présentation des joueurs commence une fois les tenues montées. **Regarder toute l’entrée allonge le délai jusqu’à l’engagement.** Le temps entre entrée passée et première commande doit encore être chronométré à l’écran.

### Corrections et points de contrôle

| Priorité | Situation à reproduire | Cause et intervention | Vérification |
|---|---|---|---|
| P0 | Lancer un match sur un stade non chargé | Le serveur lançait le protocole et le délai de reprise avant le premier affichage. Phase de préparation, un joueur par cycle serveur, identification de la partie, validation des tenues et du fondu côté hôte. Délai de secours de 20 s à compter du dernier joueur serveur. | 2 échecs en 2.90, entrée visible sur B. Limite de secours et ancien signal couverts localement. Un client très lent peut encore manquer le début. |
| P0 | Retirer un élément pendant le fondu, mettre en pause dans le tunnel, reprendre | Le contrôle gardait une validation périmée ou la perdait en pause. Nouvelle vérification avant le signal unique, conservation du plan en pause et de la validation de la même partie. | 118 contrôles locaux sur la préparation. Nouvelle prise à faire. |
| P1 | Sortie du tunnel, passage aux deux alignements puis retour à la caméra TV | Départ progressif des deux files, quatre variations, regard et gestes courts, 7 plans, position de l’arbitre dégagée, nouvelle pose transmise au changement de plan. Trois plans fixes avec mouvements réduits. | Film B antérieur au déplacement de la ligne. Sur les dernières sources, 81 400 poses par mode, 10 644 cadrages animés et 9 720 fixes en 16/9, 4/3 et 9/16. Minimum de 2,075 studs entre centres et 8,008 au point arbitre du test. Aucun test matériel mobile. |
| P1 | Passer l’entrée pendant chacun des plans | Le passage est identifié par la scène et peut suivre directement un choix. Le tireur, le ballon, l’horloge et la durée disponible restent sous contrôle serveur. | 8 instants de passage, fin normale et branche désactivée sur banc local. Une première frappe met la balle en jeu dans chaque cas. |
| P1 | Inscrire un but, changer le geste au dernier moment | Le mouvement gardait la distance du premier geste. Le freinage, le déplacement et le partenaire suivent le geste retenu. La deuxième commande annonce la glissade, ou le poing levé pour une égalisation ou un but décisif. Fenêtre de 1,40 s au début des 3,08 s de célébration. | 8 cas locaux de trajectoire, 29 situations de but rejouées sur les dernières sources. Gros plan du geste et contact des mains à refilmer. |
| P1 | Changer de caméra, interrompre les poses ou le replay | Le tri des joueurs hors champ précédait la caméra finale. Les joueurs redevenus visibles sont replacés avant les tenues, les portraits et les chaussures. Les enregistrements incomplets ou séparés par un changement de ballon, de partie ou de période sont refusés. Un but exige le passage enregistré dans la bonne cage. | B vérifie les poses et la mémoire de replay, détails ci-dessous. Le retour plein écran et la première action au direct restent à filmer. |
| P2 | Enchaîner deux entrées, une passe, un appui puis un arrêt de jeu | Réaction du public au débouché du tunnel ou au saut de la scène, sans répétition. Regard vers le ballon, appel du bras sur une course de soutien existante. Les sons de pas et brins d’herbe sont rattachés au crampon en appui. Nettoyage des événements à la coupure. | 14 contrôles de présentation et 920 assertions sur 40 cycles avec services simulés. Rendu des particules, écoute des sons et jeu sans ballon à vérifier. |

### Mesures de fluidité et de charge

Temps par image en millisecondes. Les fenêtres ont des durées et des actions différentes. Le plus long échantillon ne doit pas être comparé directement au plus court pour chiffrer un gain ou garantir 60 images/s.

| Série Studio | Images | Médiane | P95 | P99 | Max. | Plus de 33 ms |
|---|---:|---:|---:|---:|---:|---:|
| 2.90, transition | 320 | 18,05 | 149,53 | 183,29 | 200,80 | 106 |
| 2.90, jeu actif, 38,61 s cumulées | 4 493 | 8,00 | 11,50 | 20,52 | 51,70 | 13 |
| 2.90, buts | 1 002 | 8,00 | 26,50 | 42,09 | 55,90 | 31 |
| 2.90, replays | 681 | 13,20 | 23,40 | 32,36 | 45,10 | 7 |
| 2.91 B, jeu actif, 10,001 s | 1 278 | 7,63 | 9,50 | 12,02 | 20,12 | 0 |
| 2.91 B, autre prise client de 360 images | 360 | 10,46 | 17,84 | 25,89 | 31,79 | 0 |

- Sur la fenêtre en jeu actif sans enregistrement, 127,78 images/s, rendu CPU P95 de 6,34 ms et GPU de 5,81 ms. Mémoire rapportée par Studio de 8 023,81 à 8 010,25 Mo. La durée ne permet pas de conclure sur les fuites mémoire. Relevé ponctuel de 514 500 triangles, dont 356 944 opaques, 655 maillages de public sans ombre propre.
- Sur 390 répétitions de pose de 22 joueurs isolés côté serveur, médiane de 1,06 ms et P95 de 1,39 ms. Sur la courte fenêtre de MicroProfiler client, le mouvement reste le principal poste script mesuré, 36 passages sur 18 images, 0,665 ms par passage en moyenne et 2,438 ms au pic. Les temps inclusifs des scripts imbriqués ne se cumulent pas.
- Depuis la prise B, le stade initial est choisi selon le club par défaut pour éviter une construction jetée au premier match. Les actualisations de tenues et de visages attendent la fin de la vue des tribunes. Il manque des relevés comparables après correction sur le chargement, les buts, la sortie du replay, les reprises et les rematches.

### Vérifications distinctes

**Dans Studio sur B.** Les 11 joueurs de chaque club ont été identifiés. Sur 25 acteurs équipés, 496 MeshParts et 406 liaisons ont été contrôlés. Les essais de tenue incluent 10 281 mesures de manche, 6 912 de taille et 1 440 de short. La sonde de changement de plan a contrôlé 75 ancrages et 65 articulations. Dans le test de perte de poses pendant 440 ms, 22 joueurs pilotés sont passés à 0 puis à 22 sur la même génération. La coupure a été simulée sur la lecture des poses, sans dégrader le canal de commandes.

Les 29 buts de test dans Studio sont des situations provoquées sur le serveur, avec 23 802 assertions, 1 381 échantillons de rendu, 28 passages à l’état de replay disponible, 27 reprises et deux fins de période. Les 322 contrôles généraux, les cartes, les quatre gestes et les rencontres entre partenaires ont aussi été exécutés. La première vérification de tête attendait le mauvais nom d’événement. Elle a été corrigée pour vérifier l’action aérienne et l’impulsion réelle du tir. Les essais de coupure et d’enregistrement ont été relancés en jeu actif avec un ballon en mouvement. Pour une distance de 20,404 studs, 52 échantillons et 2 416 comparaisons de poses, l’erreur maximale de position mesurée est nulle et celle de l’ourlet de 0,000377 stud. Cela valide les données échantillonnées. Le ralenti fourni est un extrait vidéo à 50 % et ne démontre pas la lecture du replay plein écran.

**Sur les dernières sources, hors Studio.** Luau avec services simulés. Trois matchs jusqu’au résultat, un par difficulté, 344 scénarios, 29 franchissements avec 15 450 contrôles sans rendu, 26 contrôles du tampon de 194 images et 1 949 312 octets hors tables et copies 3D. Le pilote de test a terminé 23 exercices et 11 étapes du tutoriel avec le club 1, en direction libre puis en huit directions. 27 situations d’IA et 17 de gardiens passent. Le lanceur retrouve les modules de données actuels. La touche courte de test utilise 14 % de puissance. À 16 %, le club 9 peut encore manquer le contrôle. Au clavier simulé les clubs 3 et 9 restent à 22/23, le coup franc échoue avec la même visée et sept essais sur les deux versions. Le test ciblé avec `-Reference 1564cb8` le confirme. La physique de ces exercices n’a pas été modifiée.

### Reprise de la validation

1. Reconnecter Studio et ouvrir une copie de `build/PleinAxe-v2.91.0.rbxl` en Play Solo. Conserver les essais séparés des sauvegardes réelles. Au menu Match rapide, exécuter `tests/studio-match-launch.luau` côté client. Le relevé va dans l’attribut `LaunchReport`. Répéter avec `SkipShot` réglé sur le nom de chaque séquence, puis sans l’attribut. Vérifier la première passe, les deux modes carrière, l’initiation, le centre et le retour au menu.
2. Relancer `studio-intro-choreography`, `studio-smoke`, `studio-goal-audit`, `studio-match-events` et `studio-soccer-scenes` côté serveur. Exécuter séparément `studio-grass-cut`, `studio-motion-cut`, `studio-replay-fidelity` et la sonde `studio-diagnostic-ring` côté client. Consulter la console après chaque série.
3. Refaire cinq départs à froid et cinq à chaud sur plusieurs enceintes, dont Al Nassr et une équipe libre. Relever le premier match et les matchs successifs, 30/60 images/s, réseau dégradé, manette et tactile. Mesurer sans enregistrement et filmer séparément entrée complète, passage, but individuel et collectif, changement de geste, replay complet, interrompu ou indisponible, première action et retour au menu. Vérifier la mémoire après plusieurs cycles.
4. Le ZIP intermédiaire contient deux prises originales avec son, un extrait muet, 11 images, cette galerie et les données de mesure. Les trois vidéos ont été décodées en entier, les références et le contenu du ZIP vérifiés. Remplacer le dossier d’envoi principal et son ZIP uniquement après contrôle des prises de la dernière révision.


## Clubs et équipe libre · 2.90

[Galerie](build/PLEIN-AXE-Captures/A-LIRE.html) · [Al Nassr](build/PLEIN-AXE-Captures/01-Al-Nassr.mp4) · [Éditeur](build/PLEIN-AXE-Captures/02-Composition.mp4) · [Match personnalisé](build/PLEIN-AXE-Captures/03-Match.mp4) · [Mesures](tests/results/studio-2.90.0.json)

### Deux matchs complets dans Studio

Play Solo PC, interface française, difficulté Club, match rapide d’une minute de jeu actif, sans modification de l’horloge. Les deux parties ont atteint la pause et le résultat final, suivis du retour au menu. Les clics, la saisie et quelques passes ont été pilotés par les outils de Studio. Le reste des séquences est laissé au jeu. Ces essais vérifient la composition et la présentation. Ils ne mesurent pas la difficulté de l’IA.

- La copie de test G et le fichier de livraison `build/PleinAxe-v2.90.0.rbxl` avaient la même empreinte SHA-256 `9b77dfb017a906cddb9f1704e54ce7d85be20aca55bc190aaa1a61f1d4f6d9ff`. Sur la copie seulement, le profil local démarre avec l’introduction déjà accomplie. Mesures par lecture des objets et événements du client et du serveur. Aucun score forcé.
- **Composition libre, 0–2 contre le Racing Lensois.** Dans Mon équipe, sélection de la place d’avant-centre, recherche « Ronaldo » dans Actuels, recrutement de Cristiano Ronaldu et choix de Zinédine Zydane dans Légendes. En match, le serveur a chargé `S137-07` au poste 10 et `VLG-06` au poste 7. Le HUD et les impressions de maillots reprennent ces numéros de composition. Trois passes de l’équipe personnalisée. Retour depuis la feuille de match puis réouverture de la composition. Les deux joueurs sont restés présents.
- **Al Nassr Riyad, 0–3 contre le Racing Lensois.** Passage en Équipe A, resélection de Mon équipe sur le nouveau club pour contrôler le onze sauvegardé, retour à l’effectif du club puis lancement. Le n° 7 est à la pointe, avec notamment les n° 10, 11 et 79. Quatre passes de l’équipe saoudienne. Retour au menu vérifié.
- **Contrôle graphique.** Pour chaque partie, 22 joueurs dont deux gardiens, plus trois arbitres. Tests `studio-match-identities` et `studio-match-kits` pour les noms, numéros, tenues, liaisons et maillages. Le test exigeant une scène sans ralenti a été lancé une fois pendant un replay d’Al Nassr. Il a signalé le replay actif, puis réussi après sa fermeture. Respectivement 495 et 508 maillages, 406 et 415 liaisons, 25 tenues et aucune forme de secours sur les joueurs. Les 22 textures de joueurs sont de type Opaque dans chaque partie. Aucun message d’erreur du jeu sur ces deux parties.
- **Chargement.** Avant correction, l’écran de transition a disparu à 5,041 s sans aucune tenue prête lors d’un lancement d’Al Nassr. Les 22 tenues sont arrivées à 18,918 s. Un essai avec six constructions simultanées a épuisé la mémoire de certaines textures. Un essai suivant avec quatre constructions a mis en évidence des formes de secours malgré des tenues déclarées prêtes. D’où la vérification explicite de la géométrie, le plafonnement à quatre constructions de maillage, la libération anticipée des objets temporaires et la conversion des images de match en textures fixes, deux à la fois. Sur la version G, les 22 tenues de l’équipe libre étaient prêtes à 11,301 s, le terrain visible à 11,593 s. Lors du changement de club, les anciennes instances étaient encore présentes au début de la mesure. Seul le délai jusqu’à l’affichage est retenu pour cette transition, 8,561 s. Après arrêt et redémarrage de Play Solo, Al Nassr a retrouvé ses 22 tenues à 11,350 s et le terrain a été dévoilé à 11,643 s, avec le n° 7 prêt à engager. Ce troisième essai a servi à la mesure initiale et aux contrôles de maillots. Les conditions de charge de Studio ont varié. Ces valeurs ne garantissent pas une durée identique sur un autre PC. Un délai de secours évite de verrouiller les commandes en cas d’échec et le client ne bloque jamais la simulation du serveur.

### Couverture des effectifs et des sauvegardes

- 218 clubs répartis sur 24 pays et 16 sélections. Sur les 206 profils de sélection à traiter, 204 sont reliés aux nouveaux clubs, un à la réserve de Côme, un ancien gardien est classé parmi les anciens. Six autres profils qui ne figuraient qu’en sélection sont associés aux réserves de leur club. Les 3 967 portraits historiques sont accessibles, dont 3 966 rattachés à des clubs. Le catalogue de 6 410 fiches comprend aussi 2 383 compléments avec apparence générée, 28 jeunes fictifs pour compléter les postes et 32 joueurs des équipes rétro et légendes. Les 33 anciens incluent le gardien retiré. Un titulaire et sa sélection partagent la même fiche.
- Les [affectations](docs/AFFECTATIONS_290.csv) et [sources des clubs](docs/EFFECTIFS_290.csv) servent de base de travail 2026/27. Les identifiants historiques et les groupes de carrière sont conservés. Les calendriers, les divisions et les transferts de l’ensemble des clubs historiques ne sont pas une reproduction exhaustive d’une saison réelle. Les 90 nouveaux clubs sont disponibles en match rapide et au Trophée interclubs. Ils ne sont pas intégrés à la carrière.
- Compilation Luau et Selene sur 38 fichiers Luau modifiés ou créés, aucune erreur ni avertissement. Studio a contrôlé les 6 084 places des 234 équipes, 881 éditions, 715 réservistes accessibles, 10 légendes sur 6 dispositifs, 234 écussons, 7 254 exemples de libellés, 588 impressions et 33 222 échantillons UV. 3 948 associations de modèles vérifiées. En simulation de données, 362 tirages, 1 320 tours, 128 saisons manager, 128 saisons joueur et deux transferts.
- `studio-quick-squad` contrôle les fiches par identifiant, les places de gardien, les doublons, les six entrées invalides et le cloisonnement des plans. Écriture, sérialisation et nouvelle ouverture dans deux instances de Profiles avec stockage local de test. Aucune écriture dans un compte réel.
- 12 photos et 3 extraits issus de la version G, 2 528 × 1 168, sans son. Décodage des 1 577 images vidéo, contrôle des liens locaux et comparaison des fichiers de l’archive avec les médias livrés.

**Reste à vérifier.** Reconnexion avec un DataStore en ligne, manette et écran tactile physiques, appareils à faible mémoire. Aucun match manuel pour chacun des 218 clubs. Aucun système de déblocage multijoueur ni achat. Pas de publication Roblox.

## Foulée et contact en match · 2.89

[Match en vidéo](build/QA290/Archive-precedente/PLEIN-AXE-Captures/01-Match.mp4) · [Galerie](build/QA290/Archive-precedente/PLEIN-AXE-Captures/A-LIRE.html) · [Résultats détaillés](tests/results/studio-2.89.0.json) · [Protocole](docs/SOCCER_05.md)

### Protocole

PC, Play Solo dans Roblox Studio, via Match rapide → Configurer → Club → deux minutes. Olympique Massilia contre Racing Lensois. La copie de test saute l’introduction dans le profil temporaire. Un pilote Studio envoie des pressions et relâchements de touches pour jouer le côté domicile. L’IA du jeu pilote l’autre équipe. Aucune téléportation, écriture de score ou accélération de simulation par le pilote. Le temps de jeu officiel atteint 90:00 avec la vitesse du mode court. Les reprises et scènes allongent la durée réelle.

| Étape | Score | Durée réelle | Instantanés de jeu avec 22 joueurs | Tirs |
| --- | --- | ---: | ---: | ---: |
| 2.88 avant modification | 0–3 | 161,09 s | 1 477 | 4 |
| B avec prises vidéo | 0–2 | 156,53 s | 1 487 | 4 |
| B sans capture ni profileur | 0–4 | 153,87 s | 1 492 | 4 |
| D filmé, version livrée | 0–3 | 155,39 s | 1 489 | 6 |
| D sans enregistrement | 0–1 | 146,19 s | 1500 | 3 |

Tous les matchs ci-dessus ont atteint la mi-temps puis la fin de match avec exactement 22 joueurs sur chaque instantané de jeu actif. Retour au menu vérifié. La partie D filmée emploie les seuils de tir à 33 et de passe en profondeur à −17 studs au lieu de 56 et −4 dans le pilote de test. Ses six tirs sont ceux du Racing. Un arrêt du gardien a été comptabilisé. L’équipe humaine a également tiré dans la partie B filmée. La console de la version D est restée sans erreur à la relecture.

### Foulée et gestes

- L’appui arrière se libère plus tôt au sprint. Le pic vertical du buste par pas de simulation dans la série de sprint passe de 0,1302 à 0,0911 stud. Le déplacement maximal d’une chaussure passe de 0,6997 à 0,6662 stud. La série d’accélération mixte passe de 0,6830 à 0,6569 stud pour le pied, avec un pic vertical légèrement supérieur, de 0,0922 à 0,0962. Les sollicitations au freinage restent pilotées par les appuis du jeu. Les trois cycles de locomotion viennent de Quaternius et les gestes de football du pack Soccer 05.
- Tir en course, prise 09. La dernière distance avant le contact descend de 0,6991 à 0,5067 stud. Sur la première passe A, le pic de déplacement du pied s’est déplacé après l’impact et atteignait 0,7373 stud. La reprise progressive du pas le ramène à 0,7004. Le test inclut maintenant le tout premier pas entre la course et le début du geste.
- Le ralenti B a révélé une avance du ballon affiché sur son point de contact de 0,704 à 1,829 stud, dont 1,738 sur la frappe en course, malgré un bon repère physique. La passe C traitait le ballon mais la compensation de pose entre deux images ignorait sept libellés de coups de pied arrêtés. La passe D associe le geste à l’auteur et à l’instant de début d’action.
- Quatre techniques de coup franc, trois penalties et un tir en course, à 60 Hz puis sur les deux décalages du flux de poses à 30 Hz. Les 24 cas D vérifient la prise, le repère, le départ, l’écart à la chaussure et l’alignement du ballon affiché au point de contact. Avance résiduelle nulle à cette étape du rendu, distance absolue estimée à la pointe inférieure à 0,015 stud sur 36 points. La balle physique et son intégration restent inchangées. Ce contrôle géométrique côté serveur ne mesure pas l’intégralité des pixels affichés en réseau dégradé.

### Coût du squelette et limites

- Même session D, ancien module et nouveau module lancés dans les mêmes conditions sur huit poses identiques et 22 modèles déjà habillés. Six paires alternées, chacune avec 12 passages de chauffe et 240 passages mesurés. La médiane des médianes de mise à jour des os passe de 0,429 à 0,269 ms pour les 22 joueurs, soit environ 37 % de moins sur cette opération. La médiane des 95es centiles passe de 0,661 à 0,427 ms. La comparaison de 9 336 transformations ne dépasse jamais la tolérance de 0,0005. Le gain concerne le calcul des os, sans décodage réseau, IA, rendu GPU ou changement de niveau de détail.
- Les séries exécutées dans des sessions différentes sont plus variables. Quatre essais de 390 poses collectives côté serveur et quatre séries de 240 mises à jour collectives côté client par version. Les médianes de séries passent de 1,176 à 1,204 ms côté serveur et de 0,271 à 0,278 ms côté client de 2.88 à D. Ni la génération complète des poses ni la fluidité globale ne montrent un gain établi entre les sessions.
- Pendant le jeu actif, hors captures et profilage, les temps par image de référence atteignent 7,34 ms en médiane, 10,44 ms au 95e centile, 21,87 ms au 99e et 283,78 ms au pire. La partie B sans enregistrement donne 8,50 / 11,16 / 21,59 / 164,44 ms sur 13 321 images. Dix des 17 images au-dessus de 40 ms se trouvent dans les deux premières secondes du jeu actif. Sur le match B filmé, le pic hors enregistrement atteint 87,19 ms après une touche. Ces observations situent les pics sans en attribuer la cause au squelette. Les actions diffèrent entre les rencontres.
- MicroProfiler local sur des fenêtres courtes. Le temps par image dans « PleinAxe Skin » varie avec les joueurs visibles et la caméra. « PleinAxe Motion » regroupe des appels client et serveur. Les périodes filmées ne constituent pas une mesure de FPS. Aucun essai sur téléphone, réseau distant ou partie à 22 clients. Les pics de lancement et de reprise restent à étudier.
- D sans enregistrement, 15934 images de jeu actif. Médiane 7,23 ms, 95e centile 8,89 ms, 99e centile 15,78 ms, maximum 61,06 ms. Les fenêtres Studio vides des précédents essais étaient fermées pour ce dernier passage. Le résultat ne permet pas à lui seul d’isoler un changement de FPS imputable au nouveau squelette.

Le passage D sans enregistrement montre sept pics au-dessus de 40 ms, dont le maximum 67 ms après le début du jeu actif et un pic de 50,43 ms après une touche. La feuille de match donne trois tirs. L’écouteur client des changements d’attribut de contact en voit deux de type « shoot » et un poteau. La cause de la différence n’a pas été établie. Les comptes de tirs du tableau proviennent des statistiques de match. Le repère de la première frappe côté domicile n’est donc pas vérifié individuellement par cet écouteur.

### Vérifications complémentaires

- D, les 15 cas de synchronisation ont le même pas de pose et de départ. Le tir en première intention, l’engagement court et quatre annulations sont testés séparément. 21 prises Soccer 05 parcourues, 10 370 images de source et 1 066 contrôles en miroir. Les 25 acteurs habillés comprennent les officiels. Sur trois secondes de jeu filmé, 16 des 22 bassins dépassent 1° de changement mesuré. Les joueurs hors champ ou immobiles ne sont pas tous sollicités sur cet intervalle.
- D, la comparaison des échantillons de replay sur H11 et le ballon a porté sur 52 échantillons et 2 416 comparaisons. Erreur maximale de position aux instants enregistrés nulle. L’orientation conserve une petite erreur numérique. Le test du transport de poses a parcouru 960 poses. B, les contrôles complémentaires ont porté sur les gestes à 20, 30 et 60 Hz, les pivots, la couverture des tenues, les poignets et les gardiens. Les frappes de contrôle et le match ont été rejoués après la correction de présentation du ballon.
- Les premiers essais A du banc client ont été refusés parce que des tenues manquaient encore. Ils sont exclus. Les bancs attendent les 22 rigs complets. Un essai de reprise de vue a demandé de reconstituer les échantillons de course consommés à la fin de la lecture précédente. La capture définitive a été contrôlée après cette reprise.
- Construction D identique au fichier livré avant adaptation de l’introduction dans la copie locale. SHA-256 `c9752a1c4e8260b4f2c8a9b7f4833c2a73685eff33840b32191d5f4f10260cd6`. Les 14 sources Luau modifiées ou créées compilent. Selene termine sans erreur ni avertissement. Aucun nouvel actif externe, aucun changement de protocole ou de sauvegarde.
- Livraison, uniquement des images D. Le résumé de 52,8 s et le plan bord de terrain sont des extraits de la rencontre filmée. La caméra de diagnostic se substitue à la caméra TV sur quelques plans. La course et les frappes sont des lectures de poses en environnement de test, avec seconde lecture des frappes à 26,5 %. Le test de course masque temporairement les acteurs en pause pour ne pas obstruer le cadre. Les quatre vidéos sont muettes, à 30 images/s en 1 920 × 1 008. Les 2 958 images vidéo ont été décodées et les 18 photos contrôlées. Les 23 fichiers de la galerie ont été comparés au ZIP.

## Appuis et frappes · 2.88

[Galerie Studio](build/QA288/Envoi/A-LIRE.html) · [Dossier d’envoi](build/QA288/PLEIN-AXE-Captures.zip) · [Données brutes](tests/results/studio-2.88.0.json) · [Reproduire les essais](docs/SOCCER_05.md)

### Périmètre et méthode

Studio Play Solo local sur PC. Comparaison avec 2.87, commit `0bd5095`. Première passe A puis correction et nouvelle passe B. Le fichier livré, la copie B avant les essais et la reconstruction finale par Rojo ont la même empreinte SHA-256 `87079f4df75404c4679ec04f8e8aaf7119ca472ca45b8fae4b29e0c31ea47f80`. L’introduction a été passée dans la copie d’essai. Aucune modification du profil de production. Les 25 fichiers Luau modifiés ou créés ont compilé. Selene termine sans erreur ni avertissement. La reconversion des trois cycles donne exactement le module intégré.

Deux types d’images sont identifiés dans la galerie. Les séquences d’accueil, de match rapide et des deux exercices proviennent de l’écran du jeu pendant les commandes. Les vues rapprochées utilisent les positions et poses enregistrées par les tests serveur dans une autre simulation locale, relues avec le modèle du jeu dans le stade en pause. Le ralenti de frappe utilise 26,5 % de la vitesse normale. L’avant du menu vient du dossier 2.87. Les deux séries d’accueil diffèrent. Onze vidéos, 4 245 images décodées, 23 photos et une galerie ont été contrôlées. L’export des extraits coupés a été refait à 30 images/s pour corriger une différence de comptage due aux horodatages. Les 35 fichiers du ZIP ont été comparés octet par octet au dossier livré.

### Corps, appuis et commandes

- **Construction.** Les hanches peuvent tourner indépendamment du torse. Le haut du short et l’entrejambe suivent le bassin. Les zones de flexion et les attaches de manche suivent leurs articulations. Les modèles et proportions modifiables sont conservés. Le jeu évalue des courbes et des articulations directement. Un compteur de pistes Animator à zéro est donc attendu. Le contrôle final a vérifié la présence des 22 os de bassin et leur animation dans le client. Sur 353 images de jeu, 18 ont tourné de plus d’un degré par rapport à la première pose.
- **Foulées.** Scénario de 511 poses à 60 Hz, en ligne droite, avec paliers à 3,2, 12 et 19,5 studs/s, puis freinage. En sprint, l’amplitude maximale de rotation des hanches par rapport au torse passe de 0,03° à 21,18°, la flexion maximale du genou de 90,3° à 130,5°. L’écart maximal au raccord du genou est de 0,000016 stud. Le déplacement maximal entre deux images d’un même appui atteint 0,0028 stud en marche et en course, 0,000051 en sprint. En transition, le maximum passe de 0,0028 à 0,0083 stud. Ces valeurs mesurent les repères, sans garantie sur chaque sommet du vêtement.
- **Saisie.** Touches virtuelles envoyées à Studio au cours d’un match rapide. Un observateur temporaire côté serveur a reçu 14 commandes de marche d’amplitude 0,235, 12 de course à 1, 15 de sprint et un arrêt. Simulation complémentaire des correspondances AZERTY et QWERTY, diagonale, réaffectation, priorité de Maj, conservation de la visée et amplitude analogique. Les tests de commandes PC et des appuis clavier, souris et manette ont aussi été exécutés.
- **Raccords.** Le test d’interruption de frappe a échoué en A avec une rotation de 29,80° sur une image à 60 Hz. Le fichier diagnostic A relève ce dépassement sans l’arrêter. En B, la rotation est limitée pendant le retour et le maximum descend à 17,25°. La suite complète d’animation passe avec ses seuils à 20, 30 et 60 Hz, dont course, défense, chutes, passes, tirs et gardiens. Les 16 cas de gardien couvrent 710 poses.
- **Tenues.** Le premier contrôle a interrogé H06 avant la fin du chargement. Après montage, 25 acteurs, 496 maillages et 406 liaisons validés. Contrôle géométrique de 10 281 échantillons de manches, 6 912 de taille et 1 440 de short, sans échec. Contrôles complémentaires des poignets, du vent, de l’équilibre et du visage.

### Ballon et prises Soccer 05

- **Fichiers.** 21 prises, 10 370 poses et 1 066 contrôles en miroir vérifiés. Ce contrôle porte sur les données. Il ne prouve pas une exécution de chaque prise en match libre. La marche et la course libre emploient trois boucles Quaternius complémentaires. Les conduites conservent le travail du haut du corps des prises 01 et 03 et le recul protégé la prise 02.
- **Jongles.** Neuf séries à 30 Hz avec un pied fort, puis à 60 Hz avec l’autre, 142 contacts. En 2.87 la sonde a relevé les écarts sans bloquer sur les nouveaux seuils. En 2.88, l’écart angulaire maximal entre l’axe de tête et le ballon passe de 53,39° à 26,92°. L’écart latéral maximal à l’axe de la série passe de 0,461 à 0,191 stud. Dans le menu affiché, le déport mesuré pendant 555 images de ballon levé culmine à 0,282 diamètre. La sonde de repos initiale pouvait prendre comme origine un ballon encore roulant. Après correction elle attend à la fois le point de stationnement et les pieds au sol. Le retour sous la semelle a été observé à 1,48 s après le retour au sol. Passage dans les rubriques équipe et carrière, puis retour au match rapide.
- **Frappes.** Le test 2.87 ne détectait aucune des trois prises de frappe sur les quatre coups francs. En B, les quatre coups francs avec mur de quatre joueurs, les penalties fort, placé et piqué, et le tir en pleine course ont tous atteint le bon repère source, puis libéré le ballon. Dans les huit cas, l’écart estimé entre l’avant du crampon et le ballon à l’impact reste sous 0,015 stud en valeur absolue. La sonde utilise trois anneaux de points du crampon. Elle ne mesure pas tous les triangles. Le déplacement maximal du crampon entre deux pas de simulation sur le penalty en force passe de 0,776 à 0,405 stud. Le test séparé des gestes compte 15 actions, dont des passes et une touche, sans décalage d’un pas entre le marqueur et le contact. Une frappe annulée ne part pas en retard.
- **Jeu direct.** Lancement depuis Match rapide, coup d’envoi, commandes, interruption, reprise, retour au menu. Depuis Entraînement → Reprises, réalisation au clavier d’un coup franc et d’un penalty avec l’interface normale. Les huit variantes sont vérifiées dans les scénarios contrôlés. Le test de placement couvre 124 reprises, puis deux matrices de 780 et 1 600 placements sans superposition signalée. Les cinq essais de relance sur six mètres ont trouvé un coéquipier.
- **Relecture.** Première tentative avec ballon immobile, écartée. Après une remise en jeu, 52 échantillons, 2 416 repères comparés et 54,08 studs entre les positions de ballon. Erreur maximale de position des repères nulle et écart d’axe inférieur à 0,000087. Test du transport des poses sur 960 poses. Deux sondes client lancées par erreur côté serveur ont été rejouées côté client. Les messages relevés dans la console provenaient des commandes de contrôle.

### Coût et limites

| Mesure locale | Médiane | 95e centile |
|---|---:|---:|
| 2.87, serveur, 22 poses, un passage de 390 mesures | 0,99 ms | 1,32 ms |
| 2.88, serveur, 22 poses, quatre passages de 390 mesures | 1,22 à 1,36 ms | 1,53 à 2,03 ms |
| 2.88, client, trois séries de 360 intervalles en match | 6,27 à 6,95 ms | 7,70 à 18,46 ms |

Le calcul des corps est plus coûteux sur cette machine. Le pic client relevé est de 27,36 ms. Les séries courtes et l’activité de la machine ne permettent pas de garantir 60 images/s. Le mouvement des jambes et des bras reste contraint par les appuis et la durée des actions. Les prises sont découpées, adaptées et parfois inversées. Les coups francs réemploient des gestes enregistrés de tir et de penalty.

Il reste à tester un match complet, les performances sur téléphone et PC moins puissant, une manette physique, les connexions distantes et la couverture de toutes les morphologies. Les gros plans ne remplacent pas cette validation.

## Face au défenseur · 2.87

[Comparaison et vidéos](build/QA287/Envoi/A-LIRE.html) · [Dossier d’envoi](build/QA287/PLEIN-AXE-Captures.zip) · [Résultats bruts](tests/results/studio-2.87.0.json) · [Correspondance des 21 mouvements](docs/SOCCER_05.md). Essais locaux Windows dans Roblox Studio, Play Solo. Base désigne 2.86. A, B et C correspondent aux trois passages de 2.87. La copie C et le fichier de jeu livré avaient la même empreinte SHA-256 avant les essais, `80ca56ea9ffe227dd35e72fdfa3569e21f10cc9b5ab9d754742bd7a28ebbcec4`. La copie de test a servi à passer l’introduction du premier lancement.

### Changements et observations

- **Recul en protection.** L’orientation du joueur et la conduite du ballon suivaient le sens de course. En reculant, le porteur tournait donc le dos au défenseur. Désormais, la protection distingue le regard du déplacement. Le serveur cherche un adversaire dans le champ avant et conserve l’orientation si personne ne se présente. Il borne le recul et applique des impulsions alternées. Les pieds utilisent la prise 02 et la position effective de la balle.
- **Course et défense.** Les cycles 01 et 03 suivent la distance parcourue. Le repli et les pas latéraux utilisent 18 et 19. Les contraintes du squelette existant conservent les appuis et les contacts. Le pack ne contient pas de cycle de sprint pur. À grande vitesse, la conduite 01 contribue à la foulée libre.
- **Couverture.** Les 21 prises ont été reconverties à l’identique lors du second export local. Le contrôle dans Studio a lu 10 370 poses et vérifié 1 066 symétries, écart maximal nul. Le jeu sélectionne les intervalles utiles, afin d’éviter les pauses et les retours du comédien. La vidéo de la prise 02 complète montre les 542 poses sources sur le joueur, sans piste de ballon. L’autre film présente le recul jouable, ralenti puis relance.
- **Corrections successives.** Au premier passage, un raccord de célébration à deux dépassait la tolérance de 0,26 stud entre les mains. Le contact avec le partenaire prend désormais le dessus en fin de geste. Sur la célébration Fist, la rotation maximale d’un segment du bras en un pas de 1/60 s est passée de 45,22° à 42,16° puis 17,19°. La caméra de vérification tient aussi compte des officiels pour éviter un arbitre au premier plan.

### Mesures et portée des essais

| Essai | Résultat observé |
|---|---|
| Duel reproduit à 60 Hz | Même consigne de recul sur 163 pas, adversaire initial à 4,9 studs. Entre les pas 40 et 186, projection minimale du regard sur la direction initiale de −1 à +1, projection minimale du ballon de −0,920 à +0,655 stud. Aucune perte en C. Sept ramenés alternés aux pas 33, 56, 79, 102, 125, 148, 171. Recul total avec freinage de 22,69 à 9,86 studs. Course avant inchangée à 36,01 studs. Les prises 01, 02, 03, 18 et 19 ont été activées. |
| Équilibre et changements de direction | 10 cycles avec une dérive d’appui maximale de 0,00325 stud. 18 contrôles conservés sur 18 à chacun des quatre angles. Cinq joueurs au repos sur 60 s simulées. 18 situations d’animation à chacune des trois cadences de calcul (20, 30 et 60 Hz). Contrôles de continuité du visage et des poignets. |
| Passes, tirs et remise en jeu | Cinq frappes par côté, quatre passes dont deux en profondeur et une touche. Aucun pas d’écart entre le repère du geste et la mise en mouvement du ballon. Tir annulé lors du retrait du ballon. Deux penalties testés séparément. |
| Gardiens et arbitrage | 16 cas et 710 poses d’arrêt, écart nul sur le repère de contact. Jaune simple, deuxième jaune suivi du rouge et rouge direct. 164 vérifications et 600 échantillons de scènes de match, dont huit célébrations à deux et contrôle de la reprise après passage de la scène. |
| Jongles | Neuf séries issues de 04–06, 142 contacts aux cadences simulées de 30 et 60 Hz. Écart maximal de 0,00182 stud sur le contrôle géométrique du crampon. Dans le menu affiché, sept sommets de trajectoire et dérive du pied d’appui de 0,0183 stud. Navigation par l’effectif et le vestiaire, retour au menu. |
| Relecture et transmission | 2 416 comparaisons de transformations, écart maximal de position nul pour les poses de replay. Encodage sur 960 poses, erreur maximale de 0,00614 stud, paquet mesuré à 947 octets. |
| Construction | 44 fichiers Luau modifiés ou créés compilés et analysés, aucune erreur ni alerte Selene. 8 vidéos décodées, 11 captures distinctes vérifiées. Liens de la galerie contrôlés et 20 fichiers du ZIP comparés au dossier livré. |

### Coût local

Pour 22 joueurs en mouvement, 390 mesures après échauffement, la médiane de calcul des poses serveur est passée de 1,19 à 1,02 ms et le 95e centile de 2,33 à 1,75 ms. Ces mesures isolées excluent le calcul de l’IA et l’affichage. Elles ne suffisent pas à établir un gain global de performances.

Sur deux séries consécutives de 360 images en match rapide, sans enregistrement, les médianes client étaient de 6,17 et 6,18 ms, les 95es centiles de 7,77 et 8,80 ms, les maxima de 10,64 et 51,06 ms. Pendant la capture vidéo, une autre série atteint 33,71 ms au 95e centile et 146,49 ms au maximum. Le pic isolé de 51 ms reste à attribuer. Aucune piste Animator concurrente sur les 22 corps pilotés directement par le jeu.

### Ce qui reste à vérifier

Le menu, le lancement OM – RCL, le match en cours, la pause, la reprise et le retour au menu ont été observés directement. Les gros plans de gestes utilisent des situations isolées dans Studio et les poses du serveur. L’essai clavier seul de clic droit au coup d’envoi n’a pas lancé la passe. Le clic souris de Studio a permis de démarrer la séquence. Le test du recul précis reste celui à entrées contrôlées. La console a enregistré deux refus de lancer une caméra de diagnostic pendant une autre lecture. Les reprises de vue ont été espacées jusqu’à la fin effective de chaque film. Aucune autre erreur de jeu dans la console finale.

Aucun match intégral chronométré sur cette passe, aucun essai sur deux clients avec latence, aucune mesure du délai distant ni validation sur manette physique ou appareil tactile. Le scénario complet avec plusieurs réapparitions en cours d’action n’a pas été rejoué. Les cadences imposées dans les tests sont celles des calculs. Le retour à la base précédente reste possible au commit `23cc43c`.

## Soccer 05 · 2.86

[Comparatifs et films](build/QA286/Envoi/A-LIRE.html) · [Données de Studio](tests/results/studio-2.86.0.json) · [Adaptation et repères](docs/SOCCER_05.md). Essais en Play Solo sous Windows. La copie EssaiD testée et le fichier local 2.86.0 ont la même empreinte SHA-256 avant la simulation.

### Ce qui a changé

Le squelette en match reçoit 15 transformations calculées par le jeu. Sur les 22 modèles inspectés, aucun Animator ni piste Roblox active. Les extraits 07 à 11 du pack Soccer 05 guident maintenant les directions du haut du corps et de la jambe de frappe avant application des contraintes de contact. L’archive locale a passé le contrôle CRC. Une deuxième conversion donne un fichier de 224 échantillons identique octet par octet. Les sept fichiers Luau modifiés ou créés ont compilé et Selene ne signale aucune erreur ni alerte.

- Sur la première adaptation de la touche, le coude changeait de plan pendant le lancer. La direction de flexion suit maintenant la tangente et la rotation précédente est conservée. Le pic sur les articulations surveillées pendant l’extrait est passé d’environ 108° à 33,8° entre deux pas à 60 Hz. Sur la frappe en course, la limite de rotation des bras ramène le pic à 33,3°.
- Le pied arrivait trop tôt sur la passe et les penalties. Le dernier ajustement maintient une marge jusqu’au départ. Le test estime la distance entre le ballon et 36 points de l’avant du crampon sur trois images consécutives. Il ne couvre pas la totalité du maillage.

| Geste isolé | Dernier pas avant contact, en studs | Au contact, en studs | Image source au départ |
|---|---:|---:|---:|
| Tir en course | 0,4031 | 0,0081 | 155 |
| Passe | 0,0772 | 0,0041 | 83 |
| Penalty en force | 0,1285 | 0,0075 | 393 |
| Penalty placé | 0,0994 | 0,0004 | 294 |

### Essais réalisés

- Menu → Match rapide, jeu avec les deux équipes, pause, reprise et retour à l’accueil par le bouton de pause. Aucune erreur rapportée par la console de la dernière session. [Extrait normal](build/QA286/Envoi/Match286.mp4) de 30 s. Le match n’a pas été joué jusqu’au terme.
- [Caméra de contrôle](build/QA286/Envoi/Soccer05.mp4) de 26 s. Les poses et la balle viennent d’un match isolé calculé à 60 Hz dans Studio. Le joueur habillé est replacé sur le terrain de la partie en pause. Six paires de vues 2.85 et 2.86 à la même image du geste. Tir à l’image 131 dans les deux versions, vitesse initiale 104,057 studs/s. Quatre pas plus tard, le centre du crampon est à 1,296 stud devant le torse, contre 1,059 auparavant. Touche au pas 10, prise 07 à l’image 394. Les deux penalties partent au pas 33.
- [Synchronisation](tests/studio-action-timing.luau) sur 15 cas, dont dix tirs des deux pieds, deux passes, deux passes en profondeur conservant le geste précédent et une touche. Aucun décalage d’un pas entre la pose et le départ du ballon. Écart absolu maximal du crampon de 0,0098 stud. Annulation vérifiée.
- Autres essais isolés dans Studio avec 18 situations à chacune des cadences simulées de 20, 30 et 60 Hz, tests des poignets et des prises de balle, dix pivots et cinq joueurs en attente pendant une minute simulée.
- [Replay](tests/studio-replay-fidelity.luau) sur 52 échantillons en mouvement. Les 2 416 comparaisons du ballon et des articulations d’un joueur donnent un écart maximal de position nul et de direction de 0,000082. L’ourlet présente un écart maximal de 0,000373 stud. Ce relevé est limité à la séquence enregistrée.
- Vérification des films par décodage de 779 et 904 images. Contrôle des 17 fichiers JPEG, des liens et des 20 fichiers du ZIP avant remplacement du dossier d’envoi.

### Coût et limites

Calcul de pose de 22 joueurs en course simple sur 390 mesures après échauffement, hors rendu. Médiane / p95 / p99 en ms de 0,722 / 0,968 / 1,168 en 2.85 et 0,667 / 0,875 / 1,226 en 2.86. Le p99 augmente légèrement. Ce test ne mesure pas le surcoût des cinq gestes actifs. En match avec 22 joueurs, sur 360 intervalles de rendu du client en 2.86, médiane 7,34 ms, p95 9,04 ms, p99 21,35 ms et pic 27,57 ms. Cette fenêtre courte ne permet pas de garantir 60 FPS.

Restent à vérifier sur appareil mobile, avec une manette physique, à deux clients et sous latence. Les prises 01 à 06 et 12 à 19 ne pilotent pas encore le jeu. Le repérage des contacts dans les FBX est une estimation, car les prises ne fournissent pas la balle. Aucune publication Roblox.

## Du contrôle à la frappe · 2.85

[Place locale](build/PleinAxe-v2.85.0.rbxl) · [Comparaisons Studio](build/QA285/Envoi/A-LIRE.html) · [Dossier d’envoi](build/QA285/PLEIN-AXE-Captures.zip) · [Mesures](tests/results/studio-2.85.0.json) · [Sources et accès](docs/ANIMATION_SOURCES_285.md)

Construction Rojo locale, SHA-256 `92EE2C7500685E1D8F3E58E6C1C05A01539EC75AD1EBFEC0D3B4C18441F7D197`. Tests Play Solo sur des copies de travail, avec une introduction déjà validée sur le profil d’essai. Aucun outil de prise de vue inclus dans la place. Aucun achat ou déploiement public. Les commandes, décisions de possession, vitesses du jeu, collisions et instants de validation du serveur sont conservés.

### Causes et corrections observées

- **Poignets et gants.** L’articulation mécanique, la pose calculée et le maillage n’avaient pas le même pivot. Le défaut montait à 0,0454 stud sur la prise du gardien. Un pivot commun dans `AthletePose`, `FootballerSkeleton`, `FootballerModel` et `FootballerKit` ramène cet écart à moins de 0,000001 stud sur le contrôle isolé. Les attaches des doigts, les courbures, le pouce et les gants suivent la main. Le squelette utilise 15 repères, dont 13 liaisons Motor6D, et la déformation du maillage. Pas de piste Animator concurrente ni de contrôle de chaque phalange.
- **Touche.** [Avant](build/QA285/Envoi/Studio/BaseCollision.jpg) et [après](build/QA285/Envoi/Studio/LCollision.jpg) au quatrième pas. Le trajet traversait le visage et les bras ne rejoignaient pas le ballon. `Restarts`, `FootballGesture` et `Arena` coordonnent le ramassage, l’arc du lancer, les appuis, les coudes et les paumes. Sur trois gabarits à 30 et 60 Hz simulés, les minima entre le centre du ballon et le repère de tête passent de 0,192–0,213 à 0,617–0,688 stud pour un rayon de 0,26. Ces distances entre repères ne mesurent pas la surface de chaque triangle. La première correction manquait la balle au sol. Après reprise de la flexion, les mains l’atteignent au [ramassage](build/QA285/Envoi/Studio/LRamasse.jpg).
- **Course, contrôle et frappe.** Dans `Arena` et `FootballerLocomotion`, regard avant réception, équilibre du haut du corps, appuis et sortie de geste. Le pied revenait vers le torse juste après la frappe en course. Sur l’essai rejoué, son avance relative progresse de 0,696 à 0,731, 0,852, 0,985 et 1,059 stud. Départ au pas 131 à 104,06 studs/s. L’appel et l’attente du penalty prennent leur contexte de `Match:render`.
- **Visage.** `MatchFaces`, `FootballerFace` et `ReplayRig` utilisent le visage sculpté existant et ses sept canaux Arc, Interne, Levre, Sourire, Haut, Bas et Regard. Le regard quitte la balle, la bouche suit l’effort et la récupération, et le replay sait relire l’armé. Tests isolés à 30, 60 et 144 Hz simulés, 253, 257 et 256 mises à jour. Clignement, concentration, effort, déception, satisfaction, changement de distance et retour au repos contrôlés. Les réactions à un but ou à un raté ont été injectées pour le test isolé. Une réaction après but a aussi été vue en match.
- **Accueil.** `MenuIdle`, `MenuKeepUps` et `MenuPlayer` font varier la posture et alternent jongles des deux pieds, double touche et cuisse. Ces routines restent au menu. Les trois variantes ont été exercées à 30 et 60 Hz, avec interruptions, contrôle du repos et des contacts. Dans la scène d’accueil réelle, quatre sommets et trois touches droite, droite, gauche. Écart maximal à la boîte du crampon de 0,027 stud. Le contrôle historique imposait à tort une alternance stricte sur toutes les séries.

### Exécution et non-régression

- **Parcours joué.** Match rapide depuis l’accueil, coup d’envoi, clavier et souris simulés dans Studio, changements de direction et de sélection, séquence de but, pause, reprise puis retour au menu. Console Studio interrogée pendant le jeu et au retour, sans erreur remontée. Les tests lancés séparément renvoient leurs propres assertions. Les deux premiers essais de lecture sur balle immobile ou sans rendu exploitable ne constituent pas une validation. Après correction du banc de replay et nouvel essai sur balle en déplacement, 52 échantillons, 2 416 comparaisons, erreur de position maximale nulle sur les repères vérifiés et 0,000339 stud sur le bas du maillot.
- **Bancs serveur dans Studio.** [Synchronisation](tests/studio-action-timing.luau) sur effectifs complets à 60 Hz. Cinq tirs de chaque pied, deux passes simples, deux en profondeur et une touche. Aucun décalage entre le pas du geste et le départ physique, respectivement aux pas 5, 3 et 10. Écart estimé du bout du pied à la sphère au plus 0,0098 stud. Interruption avant impact sans départ tardif. Ce test ne mesure ni le délai réseau ni le délai entre deux images affichées.
- **Appuis.** Dix cycles de freinage et pivot à 90° et 180°, dérive maximale de l’appui de 0,00325 stud, retour au neutre. Cinq joueurs au repos sur 60 secondes simulées, 1 801 positions chacun, mouvements distincts. Les 18 scénarios de locomotion et de gestes, dont contrôles, tacles, chutes, gardiens et interruptions, ont produit 2 367, 3 534 et 7 021 échantillons à 20, 30 et 60 Hz simulés.
- **Gardien.** Le contrôle de rebond échouait aussi en 2.84. Il exigeait une prise sur un tir lancé à 57 alors que la règle existante fixe une limite à 56. Le test vérifie maintenant le renvoi à 57 et la prise à 51, en plus de la série de 63 tirs et des situations de sortie. L’IA du gardien est inchangée.
- **Fichiers.** Compilation Luau et Selene sur 26 fichiers, aucune erreur ou alerte. 22 images dont dix de comparaison, trois clips Studio décodés intégralement, 446, 345 et 219 images vidéo. Galerie et ZIP contrôlés octet par octet. Ancien envoi archivé dans `build/QA285/Archive-precedente`.

### Mesures et limites

[Banc reproductible](tests/studio-motion-cost.luau) à 22 joueurs. Temps en millisecondes. Les poses sont chronométrées hors rendu sur 390 itérations après 30 de chauffe. Les intervalles client portent sur 360 images par série en match. La caméra et l’action varient entre les prises.

| Mesure | 2.84 | 2.85, essai 1 | 2.85, essai 2 |
|---|---:|---:|---:|
| Poses des 22 joueurs, médiane | 0,655 | 0,675 | 0,644 |
| Poses des 22 joueurs, 95e centile | 0,927 | 1,083 | 0,756 |
| Intervalle client, médiane | 9,98 | 6,92 | 5,91 |
| Intervalle client, 95e centile | 12,45 | 8,09 | 7,57 |
| Intervalle client, maximum | 35,59 | 8,97 | 9,52 |

Le coût des poses varie entre les mesures. Le premier essai est un peu plus coûteux au 95e centile. Ces échantillons locaux ne démontrent pas un gain général. Les 22 joueurs du terrain ont zéro Animator et zéro piste active pendant les deux relevés, les poses sont procédurales.

- **Reste à contrôler.** Teinte bleutée intermittente sur [certaines recréations du visage de test](build/QA285/LEffort.jpg). Les mêmes couleurs, matériaux et couches sont présents. Le problème ne s’est pas reproduit sur les quatre poses et la [lecture continue du même modèle](build/QA285/Envoi/Visage.mp4). Cause non isolée. L’ensemble des coiffures, tenues et textures reste à parcourir. Les appels, les penalties et toutes les branches de réactions n’ont pas été isolés visuellement en partie. Pas de match complet dans cette passe, de série de réapparitions en continu ou d’essai matériel mobile.
- **À mesurer à distance.** Une seule session Play Solo. Ouvrir la place dans Studio, lancer Serveur et clients avec deux clients, reproduire la même action à latence nulle puis avec délai réseau simulé. Filmer les deux vues à 60 Hz et comparer le départ du ballon et le contact à action égale. Répéter après changement de joueur, perte du ballon et plusieurs réapparitions. Le délai distant est inconnu.
- **Sources externes.** [Vérifications et conditions](docs/ANIMATION_SOURCES_285.md). Les courbes intégrées sont originales. Les prises Anderson Rohr 05 et 06 nécessitent un accès aux fichiers via Gumroad. Les obtenir depuis les pages de l’auteur et déposer les archives et leur licence dans le dossier local de références pour tester leur transfert. Les mouvements Quaternius examinés n’incluent pas les gestes de football recherchés. Aucune piste externe n’est annoncée comme intégrée.
- **Reproduction et retour arrière.** Dans Match rapide en pause, exécuter [les échantillons](tests/studio-motion-samples.luau) côté serveur, puis [la caméra](tests/studio-motion-camera.luau) côté client. Attendre la restitution de la vue de pause après le gros plan. Pour comparer immédiatement, rouvrir [2.84](build/PleinAxe-v2.84.0.rbxl). Pour reconstruire l’état précédent sans écraser ses travaux, extraire le commit `4dd960c470822520900e2670f87cf17afecc2bef` dans un second dossier Git et y exécuter `rojo build default.project.json -o PleinAxe-v2.84.0.rbxl`.

## Les joueurs à l’affiche · 2.84

- **Construction et périmètre.** [Place locale](build/PleinAxe-v2.84.0.rbxl) · SHA-256 `6C588ED1143430BE658D1F7D5FA8911679DA9CAE72A4BFE562D9F5D6AAE47B45`. Point de restauration `41d2617`. Les copies d’essai Studio utilisent un profil temporaire avec introduction déjà effectuée. Modèles et tenues existants, choix de l’athlète et mise en scène dans le menu. Aucun changement de sauvegarde ou de simulation de match.
- **Passes visuelles.** [Avant](build/QA284/Avant.jpg) · [Après](build/QA284/Envoi/Studio/HomeC.jpg). Comparaison des titulaires en éclairage de menu. Sur le premier essai, le filet horizontal traversait la chevelure et le dégradé cachait le coude. Recul, hauteur, éclairage, pose, appui et lisibilité des yeux repris. Vérification finale en jeu pour Marseille, Paris, Manchester, Madrid et Barcelone, les deux pieds forts, le gardien dans Mon équipe et le vestiaire de carrière. Le test ne constitue pas un examen manuel de chaque joueur.
- **Composition.** [Sélection en tête d’affiche](tests/studio-menu-lineup.luau) exécutée sur le client dans Studio. 144 équipes, 144 changements de titulaire et 534 variantes d’effectif. Contrôles de stabilité, de présence parmi les titulaires et de trois joueurs de champ distincts. Aucune construction de onze avatars pour le choix.
- **Mouvements.** [Scène de vie](tests/studio-menu-life.luau) réussie. Quatre sommets de trajectoire, trois contacts alternés gauche, droite, gauche, écart maximal mesuré de 0,027 stud entre la boîte du crampon et le ballon lors de ces touches. Dérive maximale de l’appui de 0,019 stud. Retour du ballon, conversation et extension du maillot vérifiés. Le premier contrôle du coureur avait échoué au retour sur son point de départ. Après observation du déplacement, mesure du maximum pendant toute la boucle, 6,31 studs.
- **Cadrage.** [Parcours caméra](tests/studio-menu-camera.luau) réussi, 16 contrôles incluant la galerie, un remplaçant, le vestiaire, une transition interrompue, la salle tactique, la coursive, le terrain et le retour. Écran PC 1 920 × 1 015. Les essais verticaux ont révélé un chevauchement avec le nom du profil. Cadrage en buste entre en-tête et affiche vérifié dans le simulateur Studio sur iPhone 17 Pro et iPad de 9e génération dans les deux orientations. Simulateur remis à son état initial.
- **Livraison.** [13 captures et annuaire](build/QA284/Envoi/A-LIRE.html) · [clip Studio](build/QA284/Envoi/Presentation.mp4) · [archive](build/QA284/PLEIN-AXE-Captures.zip). 589 images décodées, durée 19,575 s. Navigation de la galerie à 375 et 1 250 px, 18 fichiers identiques au ZIP. Compilation et Selene sur 13 fichiers Luau sans erreur ni avertissement. Aucune erreur relevée dans la console consultée. Aucun test sur appareil physique, de partie complète ou de mesure de performance sur cette passe.

## Noms, écussons et tenues · 2.83

- **Construction locale.** [Place 2.83](build/PleinAxe-v2.83.0.rbxl), SHA-256 `A50CBE9A15BCAAA274F678593006CB7116D61013A0C139C246868C8B43EC610B`. Les copies d’essai Studio ont un profil temporaire avec l’introduction déjà effectuée. La construction livrée garde le parcours normal. La sauvegarde antérieure reste disponible au commit `4e52c04`.
- **Match rapide dans Studio.** Deux matchs courts complets, Olympique Massilia 0–1 Paris Saint-Gervais et Real Madrid Norte 0–1 Barcelona Blau. Configuration, lancement, fin et retour au menu vérifiés. [Contrôle sur le terrain](tests/studio-match-identities.luau) des deux groupes de onze, dont les deux gardiens. Vérification du nom, numéro, modèle, variante et chargement de la texture du maillot et du short, répétée pour Marseille et Paris après le replay. Les gros plans utilisent une caméra de contrôle dans la session locale. Aucune erreur liée aux modifications relevée dans la console consultée.
- **Corrections en cours d’essai.** Les écritures automatiques de TextWrapped désactivaient TextScaled. Le nom Alexander-Arnolt était coupé sur la composition madrilène. Ajustement rétabli et fiche revue après reconstruction. [Test de débordement](tests/studio-team-labels.luau) sur des copies hors écran des libellés, 4 464 mesures réussies par format, PC 1 920 × 1 015 et iPhone 17 Pro simulé 750 × 381. Le test vérifie que le texte tient dans son cadre. La lisibilité des plus petits noms sur téléphone physique reste à apprécier.
- **Effectifs.** Les [contrôles des noms](tests/studio-local-names.luau) recensent 3 744 places, dont 3 328 en club et 416 en sélection. Avec les doubles inscriptions déduites et les 433 réservistes supplémentaires, l’index contient 3 967 personnes, dont 3 899 avec alias et 68 créations sans référence. Les dix légendes ont chacune un alias en plus. Les [tests du onze](tests/studio-legends-team.luau) couvrent les 144 hôtes et 210 statistiques. Ouverture des dix fiches dans Studio. Deux générateurs de noms et réserves revérifiés avec `--check`.
- **Tenues.** [Tests des textures](tests/studio-jersey-charts.luau) sur les 144 équipes, 33 222 échantillons UV, 49 échantillons de couleurs et 48 impressions complètes. Contrôles visuels sur quatre clubs en match, les trois variantes de Paris dans le menu, les tenues des deux gardiens français et les planches des écussons. Chaque combinaison n’a pas été jouée en match.
- **Non-régression.** [Tests de simulation](tests/studio-world.luau) sur 128 saisons manager, 128 saisons joueur, deux transferts et relecture des données sérialisées. Vérifications des équipes B et rétro. Compilation Luau et analyse Selene de 42 fichiers sans erreur ni avertissement. Pas de test de reconnexion sur serveur publié, de manette physique ou de mobile réel pendant cette passe.
- **Livraison locale.** [Annuaire et captures](build/QA283/Envoi/A-LIRE.html) · [Vidéo Marseille – Paris](build/QA283/Envoi/Paris-Marseille.mp4) · [Archive](build/QA283/PLEIN-AXE-Captures.zip). Ouverture de la page à 375 et 1 250 px, recherche par alias et ancien nom, contrôle des images et comparaison des 46 fichiers à l’archive. Les [vues précédentes](build/QA283/OldLobby.jpg) restent hors du dossier d’envoi.

## Les dix légendes en match rapide · 2.82

- **Parcours.** Match rapide → Configurer → Légendes → sélectionner une fiche → Jouer avec le onze. Les dix invités jouent ensemble et le club fournit le gardien, le banc et les tenues. Le joueur choisi engage. Les changements de joueur et les remises en jeu suivantes obéissent aux règles habituelles. L’équipe est réservée aux amicaux. Sa composition est temporaire.
- **Parties dans Studio.** Trois constructions locales, sur copies avec introduction marquée comme terminée pour les tests. Deux matchs courts menés au coup de sifflet final, avec retours au menu. Ronaldinho sur la première copie ([0–3](build/QA282/FinA.jpg)), puis [Maradona au coup d’envoi](build/QA282/Envoi/Studio/CoupEnvoi.jpg) sur la deuxième ([0–4](build/QA282/Envoi/Studio/Score.jpg)). Une partie du temps de jeu était consacrée aux contrôles de rendu. Ces scores ne mesurent pas l’équilibrage. Sur la dernière copie, nouvel engagement avec Pelé, pause, changement de mentalité, reprise, déplacement, ouverture du panneau de remplacements et sortie avant la fin. Pas d’erreur dans les sorties de console consultées.
- **Corrections vérifiées.** Le bouton de lancement ne recouvre plus le nom à 750 × 381 dans l’émulateur iPhone 17 Pro en paysage. Navigation de Ronaldinho à Maradona, passage de trois quarts à face et retour à 1 920 × 1 015. Le lancement des légendes attend le chargement des tenues dans une limite de 4,5 secondes après confirmation. Les 22 tenues étaient prêtes sur les deux derniers engagements testés avec les légendes. En carrière manager, qui garde son chargement ordinaire, 20 sur 22 lors d’un relevé intermédiaire puis 22 sur 22 en pause.
- **Séparation des équipes.** Un 4‑4‑2 temporaire choisi pour les légendes pouvait remplacer le 4‑3‑3 de carrière en changeant la mentalité. Contrôle avant et après sur la copie C avec relevés serveur ajoutés uniquement pour ce test. En carrière, demande en 4‑4‑2, mentalité offensive appliquée et 4‑3‑3 conservé. En amical avec Pelé, mentalité défensive appliquée et 2‑4‑1‑3 conservé. [Retour au club ordinaire](build/QA282/Envoi/Studio/ClubFinal.jpg) en 4‑3‑3.
- **Présence et mouvement.** 40 vues de la galerie, quatre angles par joueur. [Dix contrôles de fiche](build/QA282/NoteEtRendu.json), 16 maillages par modèle, aucun débordement signalé. Gros plans en match des dix invités par caméra temporaire. [Contrôle client](tests/studio-legends-motion.luau) sur les dix modèles avec 15 pièces articulées et deux niveaux de détail du visage. Déplacements sur le terrain et mouvements du pied par rapport au corps mesurés pour les dix dans [le match de Maradona](build/QA282/Broles.json) et [celui de Pelé](build/QA282/Croles.json). Les animations sont celles du jeu. Les ressemblances sont stylisées.
- **Vérifications serveur.** [Tests des légendes](tests/studio-legends-team.luau) réussis sur les copies B et C. [144 clubs hôtes, six formations, dix choix de tireur, permutation et expulsion](build/QA282/TestClegends-team.json). Les moyennes des 210 caractéristiques de champ donnent le même arrondi que le résumé des fiches. [Effectifs ordinaires et rétro](build/QA282/TestCexhibition.json) avec 3 744 places ordinaires, 433 réservistes répartis sur 102 équipes et 22 joueurs rétro fictifs. [Contrôle de 550 attributs rétro](build/QA282/TestCretro-skills.json) dont 470 utilisés dans les notes. Compilation et Selene sur 17 fichiers Luau sans erreur ni avertissement.
- **Livraison locale.** [Galerie](build/QA282/Envoi/A-LIRE.html) ouverte à 1 250 et 375 pixels, 66 images chargées et dix liens de référence. Deux clips Studio vérifiés à 1 920 × 1 008, [match en vue normale](build/QA282/Envoi/Match-Legendes.mp4) de 11 s et [plans rapprochés](build/QA282/Envoi/Plans-rapproches.mp4) de 10 s, respectivement 331 et 304 images décodées. 69 fichiers contrôlés à l’identique dans le [ZIP](build/QA282/PLEIN-AXE-Captures.zip). [Construction livrée](build/PleinAxe-v2.82.0.rbxl) avec introduction normale, sans les relevés de test, SHA-256 `F427E47A1BCADA35EC3344F1F003B428054085BDB181141E38345FAC53C1ECD8`.
- **Limites.** Trois choix d’engagement testés par le menu, les dix dans les tests serveur. Aucun essai sur appareil mobile physique, à la manette physique ou dans une expérience publiée. Aucun relevé de performances sur téléphone. Aucune publication Roblox.

## Légendes en 3D et moyennes sur 100 · 2.81

- **Galerie 3D.** Match rapide → Configurer → Légendes. Dix modèles fixes avec tenues, cheveux et morphologies inspirés d’une année de carrière. Les dix photos intégrées dans la version 2.80 ont été retirées. Les [références d’époque](ASSET_LICENSES.md) sont externes. La ressemblance reste une interprétation stylisée. Les dix personnes ne sont pas animées et ne font pas partie des équipes jouables.
- **Rendu.** Cinq constructions locales successives. Correction des volumes provisoires visibles lors du premier chargement, de l’implantation et des boucles, puis de l’ajustement des shorts. Sur la dernière copie, ouverture par les boutons du jeu, sélection des dix fiches, quatre cadrages par modèle, contrôle visuel des 40 vues et [contrôle client](tests/studio-legend.luau) de la présence d’un seul modèle terminé par fiche. [Dix résultats](build/QA281/NoteEtRendu.json), chacun avec 16 MeshParts, sans texte tronqué détecté. Test de quatre sélections rapides consécutives, la dernière a conservé le bon modèle et sa note. Émulateur iPhone 17 Pro en paysage à 750 × 381, passage de Maradona à Ronaldo et de la vue de trois quarts à la vue en pied. Retour au format PC 1 920 × 1 015.
- **Calcul.** Chaque fiche additionne ses six estimations sur 100, divise par six et arrondit à l’entier le plus proche. Ronaldinho obtient 84 avec 505 points et Zidane 90 avec 540 points. Dans Mon équipe, vérification à l’écran de René Vallois (1 895 ÷ 25, soit 76) et d’Ama Diallo (1 801 ÷ 21, soit 86), avec passage à la page Technique. Les 22 joueurs fictifs des deux onze rétro conservent leurs attributs de jeu. Les quatre attributs propres aux gardiens comptent uniquement pour les deux gardiens.
- **Serveur dans Studio.** [Compositions](build/QA281/Test5exhibition.json) avec 3 744 places ordinaires, 433 réservistes sur 102 équipes et 22 rétro. [Caractéristiques](build/QA281/Test5retro-skills.json) avec 550 valeurs contrôlées et 470 entrant dans les moyennes. Les deux onze affichent des moyennes de 87,09 et 88,91. Meilleure note de 91 dans chacun. Aucune erreur ni alerte de compilation ou de Selene sur 18 fichiers Luau.
- **Match rapide complet en durée courte.** Sur une copie de la construction locale avec introduction déjà validée pour le test, sélection de Vesper Rive 90 et Forge d’Onyx 00, durée d’une minute. Coup d’envoi, deuxième période, [score final 0–2](build/QA281/Envoi/Studio/Fin.jpg), [retour au menu](build/QA281/Envoi/Studio/Retour.jpg). Aucune erreur signalée dans la console consultée. Équipes A et durée de quatre minutes rétablies après l’essai. Un match ne suffit pas pour conclure sur l’équilibrage. Aucun essai sur téléphone physique, à la manette physique ou dans une expérience publiée.
- **Livraison.** [Galerie locale](build/QA281/Envoi/A-LIRE.html) ouverte à 1 250 et 375 pixels, 50 images chargées et 10 liens de référence. [Extrait des onze fictifs](build/QA281/Envoi/Match-retro.mp4) de 11 secondes, 342 images décodées. 52 fichiers vérifiés à l’identique dans le dossier et le [ZIP](build/QA281/PLEIN-AXE-Captures.zip). [Construction locale](build/PleinAxe-v2.81.0.rbxl) avec l’introduction normale, SHA-256 `27E2765D5C43399BA16AD7EE26D11320E37868630447547BDFCB4A276457D8FB`. Aucune publication Roblox.

## Légendes et onze rétro · 2.80

- **Galerie.** Dix fiches photo consultables dans Match rapide → Configurer → Légendes. Sources et licences dans [ASSET_LICENSES.md](ASSET_LICENSES.md). Notes propres au projet. Certaines images sont postérieures à la carrière sportive. Les personnes photographiées restent des sujets d’archives fixes. Il n’y a pas de nouveaux modèles 3D de ces dix personnes.
- **Studio sur PC.** Essais sur deux copies locales avec l’introduction marquée comme faite uniquement pour les essais. L’introduction reste active dans le fichier livré. Après ouverture par les boutons du jeu, contrôle des dix fiches, du changement de photo et des textes. Navigation revue sur petit écran après le premier essai. Dans l’émulateur iPhone 17 Pro en paysage, parcours des dix fiches avec les boutons, retour en arrière et bouclage de la liste. [Contrôles de rendu et identifiants en match](build/QA280/TestRendu.json).
- **Serveur.** Les tests [des compositions](tests/studio-exhibition.luau) et [des caractéristiques rétro](tests/studio-retro-skills.luau) ont tourné en mode Play. [3 744 places ordinaires, 433 réservistes répartis sur 102 équipes et 22 rétro](build/QA280/Test2exhibition.json). [550 attributs vérifiés](build/QA280/Test2retro-skills.json), dont les compétences spécifiques des gardiens. Les notes des onze restent indépendantes du club hôte. Moyennes de 110,27 et 110,45 sur 115. Un joueur à 115 dans chaque onze.
- **Match rapide.** Lancement depuis Configurer en durée courte, avec Vesper Rive 90 et Forge d’Onyx 00. Les 22 identifiants attendus correspondaient aux joueurs présents. [Fin du match à 0–4](build/QA280/Envoi/Studio/Fin.jpg), puis [retour au menu](build/QA280/Envoi/Studio/Retour.jpg). Aucune erreur relevée dans la console en fin de test. Durée ensuite rétablie à quatre minutes.
- **Livraison.** Compilation Luau et Selene sur 18 fichiers, sans erreur ni avertissement. [Galerie locale](build/QA280/Envoi/A-LIRE.html) ouverte à 1 250 et 375 pixels, 18 images chargées et deux liens de fin de match. [Extrait en jeu](build/QA280/Envoi/Match-retro.mp4) de 399 images décodées. 22 fichiers comparés octet par octet entre le dossier et le ZIP. Les captures et la construction restent locales.
- **Limites.** Un match court ne valide pas l’équilibrage. Pas de test sur téléphone physique, avec une manette physique ou dans une expérience publiée. Aucun changement de la progression en carrière. Aucune publication Roblox.

## Effectifs et portraits · 2.79

- **Périmètre.** Les huit clubs correspondant au PSG, à Marseille, à Manchester City, à Liverpool, au Real Madrid, à Barcelone, à la Juventus et à l’AC Milan occupent 208 places en équipe A. Retouches individuelles sur 204 portraits avec photo, soit respectivement 25, 26, 24, 26, 25, 26, 26 et 26. Les quatre joueurs fictifs sans photo gardent leur apparence. En tout, 442 réglages individuels distincts, dont 436 sur les 1 116 identifiants prioritaires et six en dehors. Les retouches portent selon le portrait sur le relief, les proportions du visage, les teintes, la pilosité et les paramètres des mèches. Les retouches ne sont pas toutes de même ampleur. Les huit coiffures pilotes restent prioritaires.
- **Affectations.** Les 433 fiches qui n’avaient aucune place dans les 26 ont été rapprochées des données locales. 427 sont rattachées à 101 clubs et six à la sélection italienne. Pas de vérification des transferts en temps réel. Le contrôle `generate.py --check` reconstruit les mêmes données. 25 réservistes n’ont pas de photo. Les équipes B conservent les titulaires du club aux postes non pourvus. L’âge, la nationalité et les statistiques des réservistes restent ceux de la place occupée. Les 22 joueurs rétro ont une identité et une nationalité originales, avec les statistiques du club hôte. Ces créations n’incarnent pas les anciennes stars demandées pour lesquelles les références n’ont pas été fournies. Aucun changement de progression ou de système de packs.
- **Studio, serveur.** [Contrôle des effectifs](tests/studio-exhibition.luau) rejoué après correction des zones cliquables. 3 744 places des 144 équipes A vérifiées, y compris le chemin de composition avec transferts. Les 433 nouveaux joueurs ont chacun été titularisés par le système de composition. 383 sont dans le onze par défaut et 50 parmi les autres places. Pour 23 de ceux-ci, la place dépasse les cinq remplaçants de match, il faut passer par Mon équipe. 62 gardiens restent gardiens. 22 portraits rétro chargés dans les deux onze. L’export des compositions depuis le serveur donne 4 177 affectations, 3 967 portraits distincts hors rétro et aucune fiche du catalogue sans équipe. [Annuaire privé avec les noms du jeu](build/QA279/Prive/Joueurs.csv) · [Origines et postes](build/QA279/Reserve/Origines.csv).
- **Studio, géométrie.** Le premier lot a révélé un paramètre de raie absent sur les deux onze rétro. Après correction, les 22 fiches ont été retestées puis incluses dans un [contrôle final](build/QA279/Final.json) à deux distances sur 1 573 identifiants uniques. Le test studio-hair-roster a été ciblé sur l’union des priorités, des retouches, des réservistes et des créations rétro. 3 146 constructions numériques de coiffure sans erreur en 126,6 s. Maximum 19 750 triangles proches et 1 818 lointains. Ces mesures concernent les cheveux et ne mesurent ni la fréquence d’affichage ni la qualité de la ressemblance.
- **Essais joués.** Dans des copies locales avec l’introduction déjà validée, passage par les boutons de Match rapide, Configurer, Mon équipe, lancement, pause et retour au menu. La version distribuée garde l’introduction. Vérification des noms et identifiants affichés sur les acteurs. Vesper Rive rétro 90 contre Forge d’Onyx B avec trois nouveaux joueurs, AS Lormontel B avec les deux réservistes choisis face au onze 00, puis les équipes A de Vesper Rive et d’Aube Solaire. En changeant de club, retour à l’effectif A. Après correction, le bouton d’effectif et la flèche sont séparés. Aucune erreur rapportée dans les relevés de console de fin d’essais. Compilation et Selene sur 17 fichiers Luau sans erreur ni avertissement.
- **Captures.** [28 avant/après](build/QA279/Envoi/Comparatifs.html), [22 créations rétro](build/QA279/Envoi/Retro.html) et [photos privées](build/QA279/Prive/Comparatifs.html) sous cinq angles de vue du modèle. Galeries ouvertes dans Chrome, chargement des images, changements d’angle et largeur à 375 px contrôlés. Les [clubs](build/QA279/Envoi/Clubs.mp4), [années 90](build/QA279/Envoi/Suivi.mp4) et [années 2000](build/QA279/Envoi/SecondeEquipe.mp4) sont filmés en jeu avec caméra de diagnostic et HUD masqué. 537, 410 et 510 images décodées. Sur une première prise du onze 00, une transition après but a interrompu deux gros plans. La prise a été refaite en jeu actif. Aucun masquage de la couche de coiffure observé par le contrôle de transparence sur les 21 suivis livrés. Des coéquipiers peuvent passer devant la caméra. Le test ne permet pas d’exclure des coupures d’une image.
- **Limites.** La ressemblance n’est pas validée individuellement sur les 442 retouches. Certaines pointes restent très lumineuses et les profils sans photo latérale restent estimés. Pas de match complet, de test sur téléphone physique, de validation du multijoueur ou de reconnexion en carrière. Aucune publication Roblox. Les médias et la revue privée restent sur le poste de travail.

## Coiffures des effectifs · 2.78

- L’accord sur les huit essais permet leur intégration à la branche du jeu. La nouvelle table regroupe les 3 726 autres portraits documentés. Les 233 sans photo conservent leur ancienne coupe. Le [tableau privé](build/QA278/Audit/Effectif.csv) distingue le groupe initial, la revue sur photo, le choix et la présence sur une planche de Studio. Les 4 263 références ont servi à la revue par lots. Les 1 664 changements de famille sont comptés par rapport aux suggestions du pack, hors pilotes. Les vues de nuque absentes restent des estimations.
- Contrôle dans Studio de 3 967 identifiants, dont 3 534 distincts dans les 3 744 places des effectifs et 433 au catalogue. 3 536 places liées aux nouvelles coupes. Protection contre l'application à une autre coupe de l'éditeur vérifiée sur les 3 967 fiches. Pas de modification des profils sauvegardés.
- Rojo, compilation Luau et Selene. Dans la copie de contrôle, le premier essai a révélé une raie non définie pour des attaches. Correction et reprise du lot. Les deux niveaux des 3 967 portraits ont ensuite produit 7 934 constructions numériques sans échec en 398 s. Maximum relevé de 19 750 triangles proches, fibres incluses, et 2 258 à distance. Les 18 dernières retouches ont été retestées séparément sur les deux niveaux, sans erreur. 16 variantes de longueur et de détail pour les tresses et vanilles. Racines fixes et parties libres de longueur variable. Repli provoqué dans la galerie avec l’avertissement attendu, 16 949 triangles.
- [Comparaisons Studio](build/QA278/Envoi/Comparatifs.html) avec 32 paires à cinq angles et comptes de triangles des couches du visage inchangés. [Les deux onze](build/QA278/Envoi/Equipes.html) ont été revus sous cinq angles après une seconde passe sur 12 joueurs. Deux contrôles ciblés supplémentaires. 54 portraits distincts avec vues de contrôle en tenant compte des doublons. Galeries privée et partageable ouvertes en local, boutons d’angles et largeur mobile vérifiés. Ce sont des contrôles de galerie et non une validation de la ressemblance de chaque fiche dans le jeu.
- Match rapide lancé avec les boutons du jeu, Vesper Rive et Forge d’Onyx, sur copies avec introduction déjà passée. 22 correspondances sur 22 en match dont deux pilotes. Détail et fibres à 5 et 22 studs, géométrie légère à 47, 85, 130 et 45, puis retour des deux couches proches à 19 et 4. Pause et retour au menu vérifiés. Aucune erreur dans les consoles finales de match.
- [Mesures](build/QA278/Envoi/Mesures.txt) et [détail](build/QA278/Envoi/Mesures.csv) sur 14 fenêtres de quatre secondes, caméra à 53 degrés. Médiane des trois fenêtres en jeu de 133,5 à 126,6 images/s. Le 95e centile du temps d’image passe de 10,46 à 14,72 ms. Les triangles de coiffure à distance passent de 10 327 à 9 346. La mémoire totale du client Studio passe de 7 782,6 à 7 012,6 Mo. Les actions et les caches diffèrent, ces chiffres ne permettent pas d’attribuer un gain ou une perte aux coiffures seules. La pause garde le niveau du dernier plan. Après des gros plans forcés, quatre têtes restaient détaillées. La comparaison en pause a donc été refaite depuis une vue large sur une seconde partie.
- Limites visuelles. En déplaçant artificiellement la caméra autour des acteurs en pleine course, certaines prises montrent des disparitions très brèves du torse ou de mèches. Les attributs de visibilité de la coiffure restent normaux sur le premier suivi des huit joueurs. L’origine exacte reste à déterminer. Le phénomène n’a pas été retrouvé sur le [tour en pause](build/QA278/Envoi/Rotation.mp4). Les reflets de certaines pointes claires restent marqués. Pas de test sur téléphone physique, de partie intégrale, de vérification exhaustive en replay ou de reconnexion carrière. La version distribuée conserve l’introduction normale.
- Le [suivi du gardien](build/QA278/Envoi/Suivi.mp4) commence 1,4 seconde après le début de la [prise intégrale conservée localement](build/QA278/Solo.mp4). Dans l’original, le corps disparaît sur l’image d’index 35, vers 1,17 seconde. Les 1 711 relevés de visibilité du maillage de cheveux ne détectent aucune coupure sur cette même prise. Autre exemple dans [la rotation sur joueur en mouvement](build/QA278/Rotation.mp4) aux images 139 et 140. Phénomène distinct du masquage de l’équipe en jeu pendant une transition de replay. Ces plans de diagnostic emploient une caméra de contrôle externe au jeu.

## Coiffures · Huit pilotes · Étude initiale approuvée

- Base Git 20cc25f. Rojo sur default.project.json pour le jeu et tests/portraits.project.json pour la galerie. Modules et sondes Luau compilés et contrôlés avec Selene. Aucun avertissement ni erreur à la fin.
- Dans Essai.rbxl ouvert en Play, arrivée à l’écran de préférences, test des 3 967 UID et refus d’un style incompatible. Huit activations et 3 959 fiches intactes. Les effectifs normaux conservent leurs clés. Dans OnzePilote.rbxl uniquement, les huit portraits sont regroupées chez Vesper Rive et le profil de test passe l’introduction. Match rapide lancé par les boutons habituels, puis pause et retour au menu vérifiés avant et après. Pas de partie entière ni de test mobile.
- Inspection de 11 références originales, cinq vues fixes, rotation et séquences en match. Plusieurs itérations avec reprise des UV sur les mèches grises, des racines, des pointes, du passage devant la joue et du fondu de la nuque. Identité des comptes de triangles des couches du visage avant et après. Correspondance des huit coiffures entre galerie et terrain. Aucune erreur de génération observée dans la console du match. La sonde de secours déclenche volontairement une exception dans le générateur et retrouve un maillage de 16 949 triangles.
- Mesure de 14 fenêtres de quatre secondes environ avec les 22 têtes projetées dans le cadre. [Résultats et limites](build/QA277/Envoi/Mesures.txt) et [échantillons](build/QA277/Envoi/Mesures.csv). Caméra à 53 degrés. 14 488 puis 12 729 triangles de cheveux à distance. En pause, débit médian 138,22 puis 137,24 images/s. Le jeu actif ne suit pas exactement les mêmes actions. Aucune conclusion de gain de débit ou de mémoire.
- Test de distance sur le quatrième pilote à 36 degrés. Détail et fibres à 5 et 22 studs, géométrie légère à 47, 85, 130 et 45, puis retour des deux couches proches à 19 et 4. Une prise forcée a montré brièvement un visage simplifié de près lors d’un changement de scène. La cause précise dans cette prise reste incertaine. La caméra de contrôle observe les joueurs réels même quand le jeu peut afficher un autre plan. Seconde prise avec les huit portraits détaillés sur 1 615 relevés. Replays et animations inchangés.
- Seize contrôles géométriques des modèles 16, 17 et 18 aux deux distances. Déplacement maximal nul des points fixes pour les longueurs testées. La longueur libre de 152 % peut masquer un œil selon la perspective. La rangée de nuque et le nombre de tresses restent des estimations. Les vues partielles et les tests effectués ne garantissent pas toutes les poses.
- Comparatifs privés et sans photos testés dans Chrome à 390 et 1 440 px de large. Ce contrôle concerne les pages de revue. Les deux vidéos ont été décodées entièrement. [Procédure](scripts/portraits/coiffures277/README.md). Aucun changement appliqué au projet principal.

## AXE-01 · Prototype de laboratoire

Copie de test construite avec Rojo depuis le projet de jeu. Tutoriel d’entrée déjà validé uniquement dans la copie de contrôle, puis ouverture du menu et du match rapide en mode Play. Aucun achat ni envoi Roblox. Le projet de jeu ne charge pas le laboratoire.

- Blender 4.5, 27 fichiers sources vérifiés, 17 clés de forme de déplacement non nul. Contrôle du format, des indices et de l’aire de chaque triangle après quantification. Neuf maillages sans triangle d’aire nulle. Studio vérifie les comptes après création. Tête avec yeux et sourcils 9 552, coupe 5 742. Ensembles 15 294, 5 482 et 1 618 triangles.
- Comparatif en match à 1 920 × 960 sur A08. Face, trois quarts des deux côtés, profil et nuque. Passage 0 → 1 → 2 → 1 → 0 à 1,7 / 10 / 33 / 10 / 1,7 studs de la tête, champ de 38°. Les trois pièces ont changé ensemble. Les portraits d’origine sont restés attachés aux 22 rigs après retour au plan large. Le bouton de pause faussait les premiers essais. Les mesures correspondantes ont été écartées.
- Corrections apportées au laboratoire au fil des passes. Couverture de la carte des mèches, texture de la nuque, globe oculaire sous la paupière, racines, ordre de la caméra avant MatchKits, déplacement groupé des pièces. Aucun forçage du niveau graphique de la version de jeu.

### Mesure du client Studio, dernière construction

Alternance au clavier 9 entre A (portraits du jeu) et B (prototype partagé), sans enregistrer. Échantillons de cinq secondes sur des actions différentes avec les deux équipes. La dernière colonne additionne les distances entre position initiale et finale des 22 têtes pour contrôler que le jeu est en mouvement. Chaque relevé mémoire correspond à la fin de la fenêtre. La mémoire totale Studio inclut le moteur et ses caches.

| Série | Images | i/s | Médiane (ms) | P95 (ms) | Pic (ms) | Mémoire (Mo) | Maillages (Mo) | Textures (Mo) | Déplacements (studs) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| B7 | 544 | 108,6 | 9,1 | 10,9 | 24,0 | 3656,4 | 39,5 | 29,7 | 416,3 |
| A7 | 492 | 98,3 | 7,8 | 20,8 | 33,7 | 3694,6 | 65,0 | 29,8 | 656,6 |
| A8 | 709 | 141,8 | 6,9 | 8,8 | 14,2 | 3664,3 | 40,4 | 29,8 | 0,7 |
| B8 | 562 | 112,4 | 8,4 | 11,3 | 48,9 | 3658,7 | 41,6 | 29,7 | 165,5 |
| A9 | 527 | 105,4 | 9,2 | 11,8 | 26,7 | 3626,1 | 39,5 | 29,7 | 419,9 |
| B9 | 544 | 108,8 | 8,8 | 11,2 | 39,7 | 3534,7 | 39,6 | 29,7 | 500,7 |
| B10 | 371 | 74,1 | 11,8 | 27,1 | 47,0 | 3412,8 | 44,9 | 29,7 | 27,9 |
| A10 | 674 | 134,7 | 7,2 | 9,7 | 15,7 | 3124,7 | 41,4 | 29,8 | 0,7 |
| A11 | 563 | 112,6 | 8,8 | 10,7 | 25,2 | 2772,2 | 41,6 | 29,7 | 433,2 |
| B11 | 547 | 109,2 | 8,9 | 11,1 | 33,6 | 2547,3 | 39,3 | 29,7 | 469,8 |
| B12 | 510 | 101,9 | 8,4 | 17,8 | 48,9 | 2465,4 | 59,0 | 29,8 | 355,7 |
| A12 | 689 | 137,7 | 7,1 | 9,6 | 16,0 | 2362,4 | 41,9 | 29,8 | 0,7 |

Sur 6732 images, le débit agrégé est de 121,7 i/s en A et 102,5 en B. La moyenne des relevés de mémoire s’établit à 3207,4 Mo et 3212,6 Mo. Les têtes d’origine restent chargées dans les deux cas, de même que les textures du prototype une fois celui-ci préparé. La différence de mémoire totale n’isole donc pas le poids du visage. Les cartes du prototype comptent 6,19 Mio bruts.

Les séries TV incluent des arrêts. Le déplacement cumulé dans A8, A10 et A12 reste sous un stud. En B10, le compteur à la fin de la fenêtre a relevé 16 têtes distantes et une intermédiaire, cinq maillots étant masqués. Les 22 acteurs sont présents. Les échantillons de caméra TV ne constituent donc pas une mesure isolée du coût des cheveux. Une alternance plus rapide, sur douze fenêtres de 1,35 s, donne 101,8 contre 83,0 i/s. La moins fluide des fenêtres prototype tombe à 57 i/s. Sur cet essai, la mémoire Studio varie de plusieurs Go pour les deux versions. La prise de mesure ne permet pas de déterminer une consommation supplémentaire fiable par joueur.

### Contrôle à caméra fixe

Le banc cadre tout le terrain avec un champ de 53°. Les 22 repères sont dans le champ à chaque fin de mesure. Huit fenêtres de trois secondes donnent 129,5 i/s en A et 107,1 i/s en B, arrêts compris. B2 se termine avec 15 têtes de test affichées. Les paires 1 et 4 sont les seules avec mouvement cumulé supérieur à 100 studs des deux côtés et les 22 têtes de test éloignées affichées. Sur ces deux paires, 111,2 i/s en A et 103,6 en B. La mémoire totale relevée en fin de fenêtre vaut en moyenne 1 107 et 1 138 Mo. Le faible nombre de fenêtres, les mouvements différents et la variation des caches empêchent d’attribuer l’écart à la sculpture seule. [Mesures des trois essais](scripts/portraits/prototype276/mesures.csv).

Vidéo finale de 578 images enregistrées dans Studio et contrôlées au décodage. La copie de test et le montage de contrôle partagent les mêmes sources de portraits. L’état d’entrée modifié pour les essais a été rétabli. Aucun message d’erreur lié au laboratoire dans la sortie consultée.

Ces mesures concernent un seul PC, une copie de Studio, une seule coiffure et un seul visage partagé. Les séquences, les célébrations et la visibilité des joueurs diffèrent. Aucune extrapolation à 22 portraits uniques ou au mobile. La coupe reste assez compacte sur les côtés. Les expressions, le raccord de tous les tons de peau, la personnalisation en jeu et le remplacement des acteurs de replay restent à valider ou à développer. La vidéo montre le match actif et la caméra du laboratoire.

## Portraits · 2.75.0

- Sur les 98 cas repérés à la passe précédente, les ajustements portent sur la coupe, le volume, la frange, la teinte ou la pilosité. Le contrôle des tables d’exécution a comparé 3 967 entrées. Seuls ces 98 portraits changent. J1004725 sert de témoin. Aucune modification du multijoueur, des sauvegardes ou de la physique.
- Compilation Luau et Selene sur PortraitReview, puis 196 constructions des deux niveaux de détail. Vérification des captures dans Studio par séries de trois. 33 planches avant et 33 après présentent les mêmes emplacements sous cinq angles, dont un témoin. Deux rotations filmées complètent les vues fixes.
- Sur 97 masques frontaux exploitables, le recouvrement médian des silhouettes capillaires passe de 58,19 à 61,16 %. 25 gains, 69 variations faibles et 3 reculs au seuil de 3,5 points. Les trois reculs sont J282349, J197880 et J743122. J920470 reste incertain. Un masque ne permet pas de conclure à la ressemblance du visage entier.
- Recherche des 401 entrées sans image initiale. 168 portraits de référence supplémentaires ont été vérifiés et classés localement. 165 recherches restent sans preuve suffisante. 68 entrées correspondent aux créations originales sans modèle réel. Le total est de 3 734 références sur 3 967. Les prises éloignées, colorées ou peu définies restent signalées dans le dossier privé. Ces nouvelles photos ne sont pas mises en jeu.
- La galerie locale `build/QA275/Comparatifs.html` permet d’inspecter les 98 retouches et les 401 recherches. L’envoi utilise des numéros et omet les noms et photos de référence. Les vues des recherches sont documentaires, sans retouche proclamée sur les 401.

## Version 2.74.0 · Boucles, implantation et cheveux longs

### Couverture

Les 3 967 identifiants sont présents dans les deux galeries. Les 4 095 photos locales se répartissent sur 3 566 joueurs. Les 401 autres restent visibles dans les comparatifs, sans photo inventée. Contrôle informatique des références et des cinq vues pour l’ensemble du catalogue. Inspection visuelle ciblée, sans validation humaine exhaustive de chaque ressemblance. Les visages, la barbe et la morphologie ne font pas l’objet d’une nouvelle sculpture dans cette passe.

- Le classement initial traite 2 337 silhouettes de face exploitables. Les 54 gros plans couvrent 27 priorités dont le témoin J1004725, 12 portraits tirés au sort avec la graine 274 hors des 27 premiers et 15 cas ciblés. Les photos de face ne renseignent pas la profondeur de la coupe ni la nuque. Les profils et le dos servent à examiner la continuité du modèle.
- Les corrections de volume, largeur et ligne d’implantation tiennent compte des six mesures retenues. Sur 2 482 propositions, 291 utilisent un gain réduit pour tenir compte d’une mesure moins sûre. Les profils sculptés, tressés ou particulièrement incertains suivent leurs règles propres. Les décisions manuelles priment. Les valeurs réellement résolues dans le jeu changent sur 2 329 fiches de coiffure. Certaines autres coupes profitent uniquement des modifications communes du maillage ou des fibres.
- 141 changements de dégradé, 12 de pigment capillaire et deux de famille de coupe. Sur huit profils, la teinte de la pilosité faciale suit les cheveux. Correction individuelle de la teinte trop claire de J1390649 à partir de sa photo, en écartant les reflets frontaux. Comparaison des données Luau résolues sur les 3 967 identifiants. Le crâne, la bouche, le type de barbe et le bas du visage restent inchangés. Le témoin reste identique.

### Retouches après inspection

- Les boucles se regroupent par zones du crâne. Sens, rayon, étirement et retombée varient. Les mèches latérales des coupes bouclées reviennent au-dessus de l’oreille. Sur J1058514, la première version créait une bande blonde sur le front. Les mèches portent désormais la couleur sur leurs pointes, avec des racines sombres.
- Sur les cinq profils à longueurs libres, des courbes continues remplacent les chutes verticales. La première raie formait deux sommets trop hauts et les mèches de devant couvraient trop les tempes. Corrections successives du sommet, de la largeur, du mouvement de retour et du décalage entre pointes. Traitement séparé du bandeau de J184892, des tresses près du visage de J530851 et des longueurs de J474249. Les vues des joueurs retouchés ont été reprises.
- Il reste des écarts. Certains contours de tresses manquent encore de densité, les pointes longues ont parfois une silhouette anguleuse et plusieurs coupes claires ou très courtes restent difficiles à distinguer. L’onglet « À revoir » classe les reculs de la mesure de face, y compris les détections discutables.

### Validation Studio et limites

- Compilation des six modules et analyse Selene sans erreur ni avertissement. Construction du jeu et de la galerie par Rojo. Les essais de géométrie hors Studio couvrent les 3 967 identifiants à deux distances, soit 7 934 résultats consolidés après les reprises ciblées. Contrôles de validité des coordonnées, des indices, des UV et des budgets.
- 166 nouvelles planches de 1 920 × 960 dans la galerie Studio. Face, trois quarts, deux profils et dos, soit 19 835 vues. Ordre, effectif, intégrité des JPEG, absence de doublons de planches et présence dans les cases contrôlés. Les vues de dos J393321 et J849428, initialement signalées à cause du faible contraste, ont été vérifiées à l’œil et par un test de chromaticité distinct. Les mesures initiales restent dans le rapport.
- Sur les 2 321 paires exploitables dans les deux versions, le recouvrement médian de la silhouette capillaire de face avec la photo passe de 58,41 % à 59,56 %. À un seuil de 3,5 points, 216 gains, 98 reculs et 2 007 variations faibles. Il reste 1 139 paires incertaines et 507 sans référence exploitable, dont les 401 absentes. Les 54 variations de masque avec contour très stable sont signalées séparément dans `Volumes/controle.json`. Le recouvrement ne mesure ni la ressemblance du visage ni le réalisme des mèches.
- Dans Studio, cheveux et fibres de près passent de 69 186 979 à 69 254 388 triangles cumulés sur l’inventaire (+0,097 %). Maximum inchangé à 19 750. Visage et cheveux distants, variation de −0,054 % et maximum inchangé à 3 022 triangles.
- Sur 57 portraits en mode Play hors terrain, le test impose déplacement, virage et freinage à 30 et 60 Hz simulés. Les 5 244 étapes conservent les racines fixes et les fibres solidaires. 56 coiffures bougent. J569385 ne possède pas d’ossature secondaire mobile.
- Les trois rotations de six portraits dans Studio durent environ 13,4 secondes chacune. Vérification visuelle de trois instants par clip et décodage de 1 213 images. Ce sont des rotations de galerie avec variation d’éclairage. Les deux galeries HTML ont été testées dans Chrome à 1 440 × 940 et 390 × 844, avec parcours des 54 gros plans, recherche, filtres, cinq angles et vue d’effectif. L’archive vérifiée contient 368 JPEG de Studio, trois vidéos et une galerie anonyme. Les photos de référence restent privées.
- Match rapide lancé depuis le menu de la copie locale de test, avec introduction déjà validée temporairement. Réglage initial rétabli après le test. Trois fenêtres de huit secondes sur 22 acteurs. Textures et cartes de matériaux présentes sur les 22 joueurs, deux transitions de niveau de détail et aucune transition partielle sur 3 581 images. Fréquences de 133,9, 145,5 et 167,9 images/s sur ce poste Studio. Temps au 95e centile de 11,45, 8,02 et 7,22 ms. Aucune erreur rapportée par la console du match. Ce test ponctuel ne mesure pas un gain de FPS par rapport à la version précédente. Match non joué en entier, aucun test sur téléphone physique.
- `tests/studio-portrait-links.luau` a vérifié la correspondance des 3 744 postes de 144 équipes et les identifiants reconstruits à partir des modèles allégés. 3 534 portraits distincts affectés et 433 au catalogue sans affectation. Aucun changement de composition. Sur les 57 portraits de la série de mouvements, 51 ont une affectation. Les 51 ont chargé leur maillage en tenue hors terrain sans modèle de secours, avec le bon identifiant et la bonne coupe. Les six autres restent des tests de galerie.
- Comparatifs locaux dans `build/QA274/Comparatifs.html`, dossier d’envoi dans `build/PLEIN-AXE-Captures`. Les clichés avant sont ceux de 2.73, y compris les planches héritées de 2.72 pour les joueurs alors inchangés. Les 54 gros plans avant ont été repris depuis la version 2.73. Les gros plans après et les 166 planches après proviennent des lectures Studio de cette passe.

## Version 2.73.0 · Implantation et volume des cheveux

### Choix des portraits

Les seize premiers cas de `build/QA272/Volumes/priorites.csv` ont été repris dans leur ordre d’origine, puis J351749 pour son attache. Le classement mesure le recul de la silhouette capillaire de face entre les versions précédentes. Il ne permet pas de classer la ressemblance générale des visages. Le témoin J1004725 reste inchangé. Les photos de référence restent sur le poste de travail.

### Corrections et contrôles

- Les boucles ne suivent plus une frange unique sur les profils concernés. La hauteur, la raie, les retours sur le front, la direction et les pointes dépendent du portrait. La teinte des racines est distincte des reflets. La nuque des cheveux longs et l’attache ont une surface intérieure. Les mèches à côté des oreilles de J999127 avaient des faces invisibles en vue rasante. Le second contrôle de face et de trois quarts montre une ligne continue après fermeture des brins exposés.
- L’essai du maillage distant a révélé une référence à des coordonnées de texture absentes sur la nuque et l’attache. Le niveau distant utilise désormais la couleur des sommets sur ces surfaces. Le test hors Studio vérifie également les coordonnées des surfaces texturées. Les 18 portraits ont passé le contrôle des deux niveaux, soit 36 maillages capillaires.
- Comparaison des valeurs résolues des 3 967 identifiants avant et après. Les 3 950 autres fiches restent identiques. Les 17 retouches conservent les traits du visage. La couleur de la pilosité faciale suit celle des cheveux sur 13 profils. Le dégradé de J1005835 utilise désormais la carte de cuir chevelu adaptée. Aucun changement de sauvegarde, de composition ou de simulation.
- Compilation Luau et analyse Selene des trois modules et des trois scripts Studio modifiés ou créés. Constructions Rojo du jeu et de la galerie. Captures Studio de face, trois quarts, deux profils et dos des 18 portraits dans les deux versions, à cadrage constant. Inspection des trois enregistrements à plusieurs instants. Les vidéos sont des rotations de galerie avec variation d’éclairage.
- Sur les 17 coiffures dans Studio, la médiane des triangles de près, fibres comprises, passe de 19 452 à 19 417 avec un maximum de 19 750. De loin, le total médian visage et cheveux passe de 1 872 à 1 624. Ce sont des comptes de triangles et non un gain de fréquence d’affichage mesuré.
- Dans Studio, `tests/studio-portrait-sections.luau` a chargé les 17 coiffures et le témoin depuis leurs fiches réelles. Deux séquences hors terrain à pas simulés de 30 puis 60 Hz ont imposé accélération, rotation et freinage à chaque tête. Les 18 coiffures ont bougé. Sur 1 656 étapes, aucune racine mobile, aucune divergence des transformations des fibres et aucun dépassement des bornes de déplacement et de rotation.
- 16 des 166 planches d’effectifs ont été recapturées dans Studio, soit 384 portraits. Contrôle automatique de présence dans leurs 1 920 cases. Les 150 autres planches reprennent les images de 2.72. Le dossier et le ZIP ont été remplacés après vérification des 182 fichiers et du décodage des trois vidéos. La galerie privée charge les 18 références locales et change d’angle. Le dossier d’envoi exclut les photographies et les identités de référence.
- Match rapide lancé depuis le menu d’une copie locale avec introduction déjà validée pour ce profil de test. Rétablissement du réglage initial après le test. L’affiche par défaut ne contient aucun des 17 portraits. Trois fenêtres de huit secondes sur 22 acteurs ont donné 107,1, 137,4 et 106,2 images/s sur ce poste Studio. Temps de rendu au 95e centile de 18,03, 8,74 et 20,92 ms. Aucun basculement partiel des niveaux de détail sur 2 809 images, 18 changements observés. Pas de comparaison de performance directe avant et après sur les mêmes équipes retouchées.
- Une tentative supplémentaire a été interrompue par l’assertion « Fibres non chargées » du contrôle local. Lors de la répétition instrumentée, sur 19 acteurs dotés de fibres, jusqu’à huit étaient masqués localement en même temps que leur coiffure et leur visage. Tous sont redevenus visibles. Ce comportement est compatible avec le masquage du replay. La cause exacte au premier instant n’a pas été enregistrée. Aucun autre message d’erreur dans la console du match.
- Vérification distincte des titulaires et remplaçants après le test en match. Création hors terrain avec `FootballerModel.new` à partir des données réelles. 16 des 17 portraits ont une affectation et ont chargé le bon identifiant sans modèle de secours. J1346738 est présent au catalogue sans affectation. Aucune équipe n’a été modifiée pour ce test.

### Limites et reprise

Le volume de J351749 reste plus compact que sur la photo. Les mèches latérales de J999127 sont encore épaisses, la boucle devant le front de J1346738 paraît trop régulière et certains blonds restent trop dorés. Les photos de face ne permettent pas de vérifier exactement le dos des coupes. Pas de nouvelle validation sur mobile ni de match intégral. Les tests de mouvement ne démontrent pas l’absence de tout chevauchement en cinématique. La prochaine entrée de la liste de priorités initiale est J372267.

## Version 2.72.0 · Portraits et coiffures · 20 et 21 décembre 2026

**Version de travail.** Cette passe couvre les 3 967 identifiants du catalogue. Les 3 744 affectations actives ne sont pas toutes uniques. Sur les 3 566 joueurs associés à une ou plusieurs photographies, les 4 095 fichiers ont une empreinte et une note de lecture. Les 401 autres restent sans référence. Le témoin J1004725 a conservé ses réglages. Les données de carrière et les commandes ne changent pas.

### Modèles et contrôles

- Les corrections par identifiant s'appliquent après les choix génériques. La fiche de club et la sélection partagent les mêmes paramètres. Les contrôles comparent les valeurs effectives aux valeurs de 2.71, vérifient les 633 conflits signalés et suivent aussi le cas de J182893. Un conflit revu peut conserver sa valeur après lecture de la photo.
- Les racines, les tempes, la nuque et le dégradé suivent le crâne. Les mèches ondulées et leur volume intérieur utilisent la même courbe. Les réglages distinguent les tresses dans le dos, les longueurs ramenées derrière les oreilles, les cheveux attachés et les boucles volumineuses. Les bandeaux ajustés ont une hauteur et une largeur propres. Ajustements ciblés de barbe, moustache, pigmentation et proportions du visage.
- La comparaison locale utilise le même ordre de joueurs et le même angle des deux côtés. Le panneau privé de comparaison contient des références photographiques. L'archive d'envoi ne les inclut pas. Les 24 cas prioritaires sont complétés par 24 cas tirés avant les retouches avec la graine 271272. Le dossier local garde aussi les observations défavorables. Les scores de contour sont sensibles au cadrage, aux ombres et aux cheveux très courts ou clairs.
- Le banc hors Studio exécute la génération Luau avec des substituts pour les types moteur. Il contrôle tailles, UV et indices des coiffures proches et lointaines. Il ne valide ni le rendu, ni les intersections, ni le temps GPU.

### Implantation et teintes

Sur les 3 967 profils, 3 460 ont des paramètres effectifs modifiés depuis 2.71, dont 3 427 ajustements de coiffure, 1 168 changements de pigment de base, 735 changements de famille, 923 de dégradé et 222 de barbe. Ces groupes se recouvrent. Le banc de géométrie a vérifié 7 934 constructions, sans alerte sur les critères mesurés. La médiane passe de 18 336 triangles pour la coiffure proche à 908 au loin. Compilation Luau et analyse Selene des fichiers modifiés sans erreur ni avertissement.

Le relevé des pigments de base et des reflets a signalé 47 dominantes froides sur 2.71 et 41 sur la première passe 2.72. Les 41 cas ont été confrontés à 49 photos. Les racines, côtés et zones à l'ombre ont servi à distinguer la couleur propre du cheveu de la lumière. Une seconde passe sur six cas a réduit le doré excessif et limité une décoloration au sommet et à la frange. Le contrôle automatique des paramètres ne signale plus de dominante. Une lumière froide peut toujours teinter les mèches en jeu. Le contrôle ne force aucune désaturation sur les avatars personnalisés. Les réglages de la carrière restent indépendants.

Les rotations de huit portraits ont été filmées dans Studio avec une source mobile. Les 395 images de la vidéo de 1 920 × 960 pixels sont décodables. Cette prise est un contrôle des modèles dans la galerie. Elle ne constitue pas un essai d'animation de ces huit joueurs dans le match.

### Cas à reprendre et résultats observés

Les plus grands écarts défavorables de contour commencent par S044-13, J764859 et J540182. Sur les deux premiers, la frange et les boucles restent trop compactes. Sur le troisième, le sommet est trop vertical. Sur J351749, la teinte brune se voit bien mais l’attache et les boucles arrière manquent de volume. Sur J367149, la couleur de base passe de `#1D3469` à `#483B38`. La raie reste trop régulière. Plusieurs visages clairs manquent de contraste. À la prochaine passe de sculpture, reprendre S044-13 en premier.

Sur 2 321 comparaisons de silhouette jugées mesurables, 511 sont en progrès, 375 en recul et 1 435 varient peu. Les 1 139 mesures incertaines et les 507 références insuffisantes restent à part. Ce contrôle compare des contours frontaux. Une coiffure courte, un cadrage différent ou des cheveux clairs peuvent dégrader le score indépendamment de la ressemblance. Il ne valide pas les visages.

Les deux séries de 19 835 vues ont été contrôlées par lots de cinq angles, avec reprise de la planche 024 incomplète. Aucun manque détecté sur les séries finales. Les 3 967 identifiants disposent chacun d’une paire et d’une observation, dont 433 sans affectation active. Les 401 sans photo ne permettent pas de conclure sur la ressemblance. Les relevés du sommet du crâne sur quatre angles ont signalé 15 reflets froids dans les rendus finaux. À l’examen de face, ces mèches paraissent noires ou brun foncé. Pas de recoloration systématique des tons sombres. Les gros plans couvrent 48 cas prioritaires ou tirés au sort et 18 contrôles de couleur supplémentaires. Les rotations sous lumière mobile et les essais en match portent sur des sous-ensembles.

Dans le dossier privé `build/QA272`, consulter `Pires1.png`, `Pires2.png`, `Aleatoire1.png` à `Aleatoire6.png`, `Teintes.png`, `VerificationBleu.png` et `Comparatifs.html`. Le suivi par identifiant se trouve dans `Suivi/suivi.csv`, les valeurs successives dans `Trace/avant.jsonl` et `Trace/apres.jsonl`, les changements dans `Trace/comparaison.csv` et le classement dans `Volumes/priorites.csv`. Le dossier d’envoi et le ZIP ont été vérifiés après remplacement. Ils contiennent 225 fichiers dont quatre vidéos, sans les photos de référence. Dans Chrome, les quatre vidéos ont démarré depuis le dossier final. Les recherches des rangs 1, 571 et 3 967 ont chargé les bonnes planches.

### Essais Studio sur PC

Lancement de copies locales de test avec le seul tutoriel initial déjà validé temporairement. Ouverture de Match rapide par le menu, lancement, observation du jeu avec les deux équipes et seconde série dans une nouvelle session. Les profils de test ont été remis en état. Les essais ne couvrent pas un match entier. Les gros plans au stade utilisent une caméra de contrôle. Les rotations en tenue utilisent la galerie et sont distinctes de la vidéo de match.

| Série de huit secondes | Images/s | 95e centile | Pic | Mémoire totale Studio | Maillages graphiques |
| --- | ---: | ---: | ---: | ---: | ---: |
| 2.71 A | 61,16 | 32,59 ms | 110,35 ms | 2 136 Mo | 37,92 Mo |
| 2.71 B | 88,06 | 17,35 ms | 34,65 ms | 2 013 Mo | 40,43 Mo |
| 2.72 A | 91,75 | 20,43 ms | 44,05 ms | 3 462 Mo | 37,74 Mo |
| 2.72 B | 76,65 | 27,13 ms | 60,56 ms | 3 170 Mo | 38,02 Mo |
| 2.72 finale, galerie fermée A | 125,62 | 10,09 ms | 23,26 ms | 3 444 Mo | 39,21 Mo |
| 2.72 finale, galerie fermée B | 118,72 | 11,16 ms | 223,73 ms | 3 461 Mo | 38,69 Mo |
| 2.72 finale, répétition C | 130,03 | 9,34 ms | 23,84 ms | 3 461 Mo | 38,07 Mo |
| 2.72 finale, répétition D | 109,07 | 20,64 ms | 36,93 ms | 3 490 Mo | 64,67 Mo |

Les 22 joueurs des deux séries disposent des textures détectées. Une observation initiale pendant le chargement signalait les fibres indisponibles. Après stabilisation, le contrôle ne relève aucune image partielle sur les 1 349 images mesurées de la version 2.72 malgré 17 changements de niveau de détail. Les coiffures de ce onze contre onze totalisent 363 730 triangles au niveau proche et 9 919 au niveau éloigné, contre 350 807 et 10 522. Les deux niveaux ne s'affichent pas ensemble. La mémoire totale mesurée est plus élevée pendant la seconde série. La charge du poste a varié pendant les tests, notamment avec les galeries ouvertes. Ces chiffres ne suffisent pas à établir un gain de performances ou la cause de la hausse mémoire. Aucun essai sur téléphone physique.

Dans la session finale, le premier relevé lancé trop tôt a échoué pendant la construction de la tête H09, à la lecture de « Visage sculpté » dans la commande de contrôle. Une fois les 22 têtes disponibles, quatre séries de huit secondes ont enregistré 3 892 images et dix changements de niveau de détail, sans désaccord détecté de visibilité entre visage et coiffure. Le pic isolé de 223,73 ms reste inexpliqué. Aucun changement de niveau de détail dans cette série. Ces mesures ne couvrent pas les images précédant le chargement complet. Le tutoriel a été rétabli dans la copie d’essai avant fermeture.

## Version 2.71.0 · Portraits des effectifs · 20 décembre 2026

**Version de travail.** La ressemblance reste insuffisante sur plusieurs gros plans. Les captures de contrôle sont livrées pour revue. Les deux clubs retenus par pays et les seize sélections représentent 1 248 emplacements et 1 116 portraits distincts. Les 88 premiers réglages individuels sont conservés. Sur les 1 028 autres portraits, 981 sont associés à des photos locales, 38 restent provisoires faute de référence et 9 sont des créations du centre de formation. Sur les 981, 979 ont reçu un ajustement capillaire et deux gardent leur sculpture dédiée. Les bandes de cheveux, les sourcils, le contraste de la barbe, le teint et les proportions de la bouche, du regard et du bas du visage ont été repris. Le gameplay, les sauvegardes et l’éditeur ne changent pas.

**Vérifications hors Studio.** Compilation Luau, Selene et reconstruction des tables depuis les données locales réussies. Les contrôles de génération et la comparaison de 3 967 profils donnent 1 028 profils modifiés et 2 939 inchangés sur les valeurs comparées. Construction Rojo standard et copie locale avec les pseudonymes privés. Les 3 744 affectations des 144 équipes ont été vérifiées dans Studio. Le décompte de 3 534 identités distinctes pour ces places exclut 433 portraits de galerie.

**Comparaison.** Deux séries de 75 captures Studio de 1 920 × 960 pixels, 4 angles pour chacun des 1 116 portraits par version. Le contrôle automatique des fichiers et des identifiants a été répété après remplacement des prises où les textures tardaient à s’afficher. Les écarts médians de proportions sur 981 paires, en pourcentage de la largeur des joues, passent de 3,826 à 1,985 pour la largeur de bouche, de 2,004 à 0,929 pour les yeux, de 3,399 à 1,561 pour la distance yeux-menton et de 5,945 à 4,952 pour la mâchoire. La largeur de bouche s’écarte davantage de la référence sur 279 portraits et la mâchoire sur 246. L’écart de couleur moyen mesuré sur 978 paires passe de 15,54 à 13,15 sur 255. La lumière et l’exposition diffèrent entre les sources. Neuf alertes de couleur et une alerte sur les yeux en miniature restent à revoir. Le recouvrement médian des silhouettes de cheveux évolue peu sur 967 paires, de 0,521 à 0,526. L’indice s’améliore sur 355 cas et régresse sur 324. Ces mesures ne valident ni la reconnaissance ni la fidélité des profils et des nuques. Les références sont principalement frontales.

**Studio local.** Match rapide VES–ONY lancé depuis l’accueil après validation temporaire de l’introduction sur une copie de test. Vérification des couches et matériaux des 22 joueurs. Un premier contrôle trop précoce a été relancé après construction de toute l’équipe. Mesure ponctuelle de 751 images en 8 secondes au niveau graphique 18, soit 93,7 images/s avec une médiane de 10,18 ms, un 95e centile de 14,76 ms et un maximum de 28,08 ms. Aucun changement de niveau de détail durant cet échantillon. Maximum mesuré de 19 750 triangles pour la coiffure la plus dense. Contrôle séparé des copies de replay en deux niveaux de détail pour 22 joueurs, de 22 clignements et de 110 expressions. Trois groupes de quatre portraits au repos testés à 30 et 60 Hz. Pas de match complet, de replay intégral, de test sur téléphone ni de comparaison de performances avant et après sur matériel identique.

**Revue en images.** Deux autres matchs rapides locaux ENC–NIE et SOL–WES lancés par la commande de match du client pour les prises de vue. Contrôle de l’identifiant et du niveau de détail rapproché sur les 22 gros plans supplémentaires. Les 24 prises en match utilisent une caméra de contrôle, avec l’interface masquée. Les 32 portraits en tenue sous quatre angles sont des captures distinctes de la galerie. La vue de face, les textures, le dessin des cheveux et de la barbe, la finesse des lèvres et les écarts de teint restent à retravailler, en particulier sur les exemples de Kondogbia et Yamal. Aucune retouche du modèle après la demande de comparatifs. Les photos et les rapprochements nominatifs restent dans le dossier privé local. Les deux index de revue ont été contrôlés dans Chrome entre 320 et 1 920 pixels de large, sur les 48 équipes, sans fichier manquant. Les quatre clips ont été décodés et l’archive de diffusion contrôlée séparément.

**Dossier privé de comparaison.** Ouvrir `build/QA271/Photos-joueurs-271/Ouvrir.html` ou extraire `build/QA271/Photos-joueurs-271.zip`. Les 14 planches regroupent 41 joueurs distincts. Contrôle du chargement des 14 images et des liens de navigation à 390 et 1 440 pixels. Le décalage entre la référence et le rendu de Camavinga sur la planche Terrain-03 est particulièrement marqué. Des teintes gris-bleu sont réapparues en galerie après plusieurs reconstructions successives, même après attente. La reprise en conservant les mêmes modèles pour les quatre poses a permis d’obtenir des captures stables. La cause de ce défaut en cas de reconstructions répétées reste à isoler. L’archive séparée sans références contient 198 fichiers contrôlés, dont 150 planches de groupe, 43 captures complémentaires et 4 vidéos.

## Version 2.70.0 · Portraits en tenue · 20 décembre 2026

Compilation Luau des treize fichiers modifiés et analyse Selene sans erreur ni avertissement. Construction Rojo standard vérifiée. Le jeu lancé et le fichier local du dossier d’envoi utilisent aussi le module privé LocalNames de la version précédente. Ce module de pseudonymes ne fait pas partie du dépôt. L’index portable ne contient aucune photographie source. Les deux index ont été contrôlés par simulation des boutons et vérification des chemins locaux, sans test de mise en page dans un navigateur. Les trois vidéos ont été décodées et les 39 fichiers de l’archive contrôlés.

**Périmètre.** Les 88 dossiers prioritaires de la sélection 2.69 ont été comparés aux photographies locales. Les réglages de 87 portraits de club ont changé. J1004725 reste le modèle témoin. Aucune modification du système de sauvegarde, des effectifs, des règles de match ou des commandes. Les vues hors de face sont des reconstructions. Les références ne montrent pas toutes le profil ou la nuque.

**Corrections.** Les coupes rasées utilisent une densité et une longueur distinctes du crâne nu. Les mèches claires suivent les boucles et le bandeau comprime les cheveux. La deuxième revue a écarté deux franges trop hautes. Les réglages de pilosité séparent joues, moustache, bouc, mouche et raccords. Après les premiers rendus, 51 réglages de pilosité ont été repris. Le tracé, la couleur et l’épaisseur des sourcils sont séparés de la barbe. Les deux lèvres, les commissures, les paupières, les iris et le teint sont réglés par portrait. Les indices du visage en vue lointaine réutilisent les sommets de la tête.

**Contrôles effectués dans Studio.**

- Trois séries de captures des 88 visages de face, de profil, de trois quarts et de dos. Les 352 vues finales sont réparties sur six planches. Vérification des maillages, cartes de peau et cheveux et absence de volume de secours. Onze planches supplémentaires présentent les 88 joueurs en tenue, titulaires et réservistes, sans légende. La scène de contrôle en tenue masquait les yeux en superposant les deux niveaux de détail. Une fois la couche distante masquée, les yeux et sourcils réapparaissent.
- Le premier contrôle de proportions a détecté un écart de projection du menton de 0,0159 stud entre les deux résolutions de J342229. Le réglage vertical corrigé ramène l’écart à 0,0050. Le contrôle final passe sans assouplir les seuils sur quatre têtes, huit variantes de proportions et cinq expressions par tête. La vérification des liens couvre 144 équipes, 3 744 places, 3 534 identités distinctes affectées et 433 supplémentaires. Ce contrôle ne juge pas les autres portraits.
- Deux lancements de match rapide local par le menu, introduction déjà considérée comme faite dans la copie de test uniquement. Contrôle en match de 22 modèles, 22 visages distincts, 286 os du visage et des textures des 22 joueurs. Cinq joueurs de la sélection ont été observés en gros plan avec une caméra de contrôle temporaire. Le test de reconstruction de replay passe pour 22 vues réduites, 22 plein écran, 110 expressions et 22 clignements. Il ne couvre pas un replay complet déclenché par un but.
- Première session, après les mesures, le rétablissement forcé de tous les écrans par l’outil de capture a réactivé SceneMatch sans scène et produit une erreur dans MatchSceneView. Seconde session sans cette manipulation, avec masquage limité aux seuls repères et au tableau de jeu. Aucun avertissement ou erreur dans les journaux client et serveur consultés. La vue normale du jeu et les écrans de présentation restent inchangés.
- Sur huit secondes de jeu hors enregistrement, 1 184 images, médiane 6,58 ms, 95e centile 8,57 ms, maximum 14,75 ms. Aucune superposition des deux résolutions pendant cet échantillon, aucun changement de niveau de détail observé. Ces valeurs ne mesurent pas la transition elle-même et ne prédisent pas les performances sur mobile.

**Comparaison avec 2.69.** Sur 87 visages retouchés, l’écart médian de largeur de bouche passe de 4,59 à 1,80 % de la largeur du visage, avec 78 cas plus proches. Pour les yeux, de 1,77 à 1,05 %, avec 69 cas plus proches. Sur 88 paires incluant le témoin, l’écart moyen de teinte sur les échantillons de peau passe de 15,31 à 10,33 niveaux RVB sur 255. Il diminue sur 65 portraits, augmente sur 22 et reste identique sur un. L’éclairage et l’expression des sources influencent ces mesures. Le contraste relatif au niveau de la mâchoire se dégrade légèrement en moyenne, de 0,125 à 0,126. Les mesures de moustache et de menton varient peu. Aucun taux de reconnaissance humaine ne peut en être déduit.

**Limites visibles.** Les petites vues de Foden et Neuer perdent encore du détail aux sourcils. Les volumes de certaines franges, les barbes de profil et les commissures ne suivent pas exactement les photos. À distance de retransmission, le visage seul occupe trop peu de pixels pour qualifier une identification immédiate. Pas de test humain à l’aveugle, de téléphone physique, de partie intégrale ou de contrôle du chargement d’une sauvegarde dans cette passe.

## Version 2.69.0 · Portraits prioritaires, teints et pilosité · 20 décembre 2026

**Périmètre.** Cette première revue a porté sur 88 joueurs de référence, issus de 30 clubs dans quinze pays et de plusieurs sélections dont le Sénégal. Ces 88 identités sont affectées à 132 emplacements en jeu. Le premier inventaire et les changements communs aux têtes restent en place. La passe individuelle de cette version concerne uniquement ces 88 portraits. Aucun ajout au gameplay, aux sauvegardes ou à la boutique.

**Modèles.** Relief et expression des yeux et des lèvres, implantation, dégradés, mèches et matériaux partagés. Le contrôle géométrique retrouve les positions, normales et pigments du pilote William Gomes. Les poids d’animation labiale peuvent différer. Les 87 autres visages ont des ajustements individualisés des proportions frontales et du teint. Pour 59 joueurs, teinte des poils, densité, longueur et liaison barbe-moustache sont dissociées. Les racines suivent les deux méridiens de peau voisins. La hauteur de la moustache dépend de l’espace entre les narines et la lèvre, son bord de la largeur de la bouche.

**Contrôle visuel.** Photos locales du propriétaire et prises de vue de Studio. Six planches finales (048 à 053), quatre vues par joueur, aucun portrait vide ou doublon frontal strict. La planche 047 avait capturé un visage en cours de chargement. Elle est remplacée par la 053. Le test de galerie laisse désormais les maillages et matériaux apparaître avant de demander la suite. Cette attente ne concerne pas le jeu.

- Teint sur 88 paires, même lumière dans la galerie. L’écart absolu moyen par composante RVB passe de 29,34 à 15,31 sur 255. Il baisse pour 85 portraits, reste stable pour Gomes et Doué et monte légèrement pour Palhinha (8,7 à 9,3). Les expositions des photos varient. Il s’agit d’un contrôle du rendu.
- Écart de contraste local rapporté au teint sur les 88 portraits. Au-dessus des lèvres, 0,2135 à 0,1468. Au menton, 0,1639 à 0,1483. À la mâchoire, 0,1253 à 0,1248, pratiquement inchangé. Le sourire et l’orientation déplacent les repères. Ce contrôle ne valide pas individuellement chaque barbe.
- Onze proportions frontales par portrait. Écart moyen des rapports normalisés de 0,0362 à 0,0293 par rapport à la première passe des 88, réduit sur 82 joueurs. Les comparaisons de silhouette capillaire au premier lot donnent 34 hausses et 30 baisses. Le comparateur signale 33 portraits dont 32 pour la chevelure. Les crânes rasés, mèches très claires et fonds complexes perturbent cette mesure. Ni le profil ni la nuque ne sont des relevés 3D de la personne.

**Vérifications.** Luau, Selene et StyLua sur les sources modifiées. Dans Studio, 144 équipes et 3 744 emplacements dont 432 rôles de gardien, 3 534 identités affectées et 433 supplémentaires en galerie. Quatre profils ont été éprouvés avec huit variantes chacun et cinq expressions. Sur les essais préalables, 120 coupes chargées et 20 variantes de l’atelier. Lors du traitement massif initial, Studio a signalé un dépassement du budget EditableMesh. Ce problème n’a pas été relevé sur les six dernières planches de la sélection.

**Essais en match.** Match rapide Vesper Rive contre Forge d’Onyx lancé depuis le menu local. L’introduction a été marquée comme faite dans la copie temporaire de test. La version livrée garde l’introduction normale. Vingt-deux têtes et vingt-deux textures présentes, matériaux partagés. Sur H10, 2 195 comparaisons des surfaces au repère de la tête pendant 439 images en mouvement, dérive de position mesurée nulle. Le test de clonage des replays valide 22 copies en vignette et 22 plein écran, dont 110 expressions. Il ne valide pas la lecture complète d’un replay.

**Mesures sur ce PC.** Galerie de 22 têtes à 1 251 × 623, trois séries de 240 images. Le 95ᵉ percentile des temps d’image passe de 5,14–5,21 ms à 5,17–5,59 ms. Aucun gain global de performances revendiqué. En match, sur trois fenêtres distinctes de huit secondes sans enregistrement vidéo, les temps au 95ᵉ percentile sont de 16,12 ms sur PC, 20,35 ms pendant les zooms forcés et 16,71 ms au format iPhone 13 simulé dans Studio (749 × 388). Les 59 bascules de détail lors du zoom n’ont pas produit de désynchronisation des valeurs de transparence contrôlées.

**Anomalie ouverte.** Des sauts artificiels de caméra entre cinq joueurs à 0,85 s d’intervalle peuvent laisser apparaître une tête absente ou incomplète sur quelques images. La vidéo TestAngles et la capture DetailB le montrent malgré des valeurs de visibilité et de position cohérentes sur 1 222 images. Reproduire sur un match chargé avec `tests/studio-portrait-cuts.luau` côté client. Les essais de décalage d’affichage, de maintien simultané des deux maillages et d’actualisation périodique des surfaces cachées ne corrigent pas ce défaut de façon fiable. Aucun de ces essais ne fait partie de la livraison. Les tests de mouvement et les séquences visuelles complètent les assertions. Aucun test sur un téléphone physique, aucune certification de ressemblance, aucune publication Roblox.

**Livraison.** Le dossier d’envoi comprend les gros plans avant et après, les planches sans photos, les clips muets de Studio, les mesures et les deux places locales. L’index avec les références reste uniquement sur le poste du propriétaire.

## Version 2.68.0 · Portrait pilote J1004725 · 20 décembre 2026

**Périmètre.** Les essais artistiques concernent William Gomes. La vue de trois quarts fournie guide les volumes du front, des cheveux, du nez, des lèvres et du menton. Les profils et la nuque sont interprétés. Les quatre captures du jeu de référence montrent d’autres joueurs et servent à comparer le détail des mèches et le comportement de la peau à la lumière. La ressemblance et la qualité photoréaliste restent à valider avant généralisation.

### Construction et corrections

- Au-dessus de l’oreille, la 2.67 présentait une bande sombre régulière. La coupe proche suit les triangles du crâne. Elle combine une base moins brillante, 113 groupes de mèches, des fibres fines ajourées et 142 petites implantations sur la bordure. Le dégradé reprend la même ligne sur la peau. La nuque utilise une continuité de la texture au passage de la couture.
- Les essais successifs dans Studio ont révélé un grain trop fort, une tache sous la nuque et des stries parallèles au sommet. Correction des coordonnées du col et des tempes, réduction du contraste des pores et séparation des reflets des mèches et de la couche inférieure. Les fibres ajourées restent masquées tant que la texture se prépare.
- La tête proche utilise une carte de couleur à couverture partielle, des normales et une rugosité locales. La couche mobile des paupières et des lèvres partage les trois cartes de peau de 896 × 480. Les deux couches de cheveux partagent trois cartes de 1 024 × 448. Les six cartes occupent environ 10,17 Mio en RGBA brut, hors copies, mémoire de travail et filtrage. Leur calcul initial est fractionné et mutualisé par client.
- Nouvelles sections du nez et du contour des yeux, lobe mieux ancré, atténuation des ombres de joue, paupières articulées, iris, cils, moustache, bouc, sillons des lèvres et sourcils repris. La tête proche passe de 32 070 à 36 350 triangles. La coupe seule passe à 18 947, dont 4 348 pour les fibres.
- Le passage par la recherche de l’Atelier révélait une régression invisible sur le banc. Une fiche intacte y activait le modèle paramétrique à 6 608 triangles de peau. Correction de la distinction entre portrait d’origine, essai d’une autre coupe et édition de la morphologie. Une modification réelle des traits continue d’utiliser la base éditable.

### Vérifications visuelles et en mouvement

- Dans la galerie lancée en Play, recherche J1004725 par clic et clavier, face, profil, dos, suppression puis rétablissement de la pilosité, coupe suivante, comparaison et annulation. La peau reste à 7 356 triangles et conserve son relief. La coupe opaque passe de 14 599 à 7 720 triangles puis revient à 14 599.
- Quatorze comparaisons 2.67 et 2.68 au même cadrage, dont soleil, ombre et projecteurs. Trois prises de la vue frontale après reconstruction, changement de lumière et retour au cadrage donnent des fichiers identiques. Une rotation de dix secondes couvre quatre expressions et quatre clignements sur 2 402 images de simulation. Écart maximal des attaches de 0,000008 stud.
- Relecture des modèles du client dans Blender. Dix angles par version. Le premier export révélait 30 triangles de texture aplatis aux commissures. Après correction, aucun triangle géométrique dégénéré ni aucune coordonnée de texture aplatie sur les quatre couches texturées. La couche Expression utilise des couleurs de sommet. Les fichiers Blender sont des relevés statiques avec des normales recalculées et une approximation des matériaux du jeu.
- Compilation Luau, Selene et vérification du format réussies. Les trois portraits J1004725, J1390649 et J1002127 passent le contrôle des rendus et du mouvement des cheveux. Banc de 22 têtes avec un seul pilote, trois séries de 240 images en qualité 13 sur ce PC. Le 95e centile du temps d’image passe de 4,94–5,19 ms à 4,93–5,32 ms. Les résultats se recouvrent. La médiane du calcul des expressions des 22 joueurs se situe entre 0,136 et 0,144 ms sur la nouvelle version. Ce banc exclut l’IA, le stade et le premier chargement.

### Match rapide local dans Studio

Le test utilise une copie de la construction locale avec l’introduction terminée et le portrait de J1004725 affecté à H03, pour le retrouver à coup sûr sur le terrain. Lancement par le menu. Le nom, le numéro et l’équipe affichés restent ceux du match d’essai. La copie de test et sa caméra de contrôle ne sont pas livrées. Les mesures de rendu sont prises hors enregistrement, après chargement, en qualité 13 sur ce PC. Chaque ligne représente huit secondes de jeu dans des situations différentes.

| Cadrage | Images | Im./s moyennes | Temps sous lequel passent 95 % des images | Pic | Changements de détail | Couches partielles |
|---|---:|---:|---:|---:|---:|---:|
| Caméra TV | 861 | 107,5 | 12,37 ms | 31,21 ms | 0 | 0 |
| Gros plan suivi | 1 331 | 166,2 | 7,75 ms | 27,68 ms | 3 | 0 |
| iPhone 13 simulé sur PC | 1 217 | 151,9 | 7,49 ms | 17,92 ms | 0 | 0 |
| Zoom forcé, essai 1 | 1 080 | 134,7 | 17,97 ms | 52,44 ms | 59 | 0 |
| Zoom forcé, essai 2 | 1 285 | 160,5 | 9,29 ms | 33,21 ms | 45 | 0 |

- 22 coiffures chargées, 22 visages avec rugosité, un seul avec la nouvelle peau. Contrôle de la taille et du partage des cartes au sein des deux paires de couches. Le portrait distant du pilote garde 1 372 triangles. Le passage entre les deux représentations fait varier le total visible des maillages des joueurs de 201 422 à 236 400 triangles lorsqu’un seul portrait est rapproché.
- 2 020 contrôles des cinq couches du pilote sur 404 images dont 403 en mouvement. Aucun écart de position mesuré, écart angulaire maximal de 0,000977 radian. Le contrôle des 286 articulations des joueurs passe de près et de loin. Le test de matériaux distingue la nouvelle couleur en superposition des teintes de sommet des autres joueurs.
- Pour les ralentis, le test reconstruit hors scène 22 copies en incrustation et 22 en plein écran. Vérification de 106 attaches, de 22 clignements et de 110 expressions. Exercice des douze paramètres capillaires, 147 valeurs et quatre anciens formats d’apparence. Aucune erreur ni alerte dans les historiques client et serveur consultés à la fin du test de match.

### Limites et contrôle visuel restant

Le dessus est encore trop régulier sous une lumière rasante et certaines pointes se détachent en gros plan. La moustache est plus fine que sur la photo, le bouc plus étroit, le haut de la lèvre manque de volume et le regard paraît encore fixe par moments. La peau utilise une approximation de la diffusion. Les captures ne permettent pas d’exclure tout scintillement des fibres ou toute intersection dans toutes les poses.

Le pic de 52,44 ms au zoom reste à étudier. Ces mesures n’isolent pas une cause et ne démontrent aucun gain de fréquence en match. Pas de mesure sur téléphone physique ni de test de 22 nouvelles têtes simultanées. Ce contrôle ciblé ne couvre ni un match entier, ni la persistance de la carrière après reconnexion, ni toutes les cinématiques. Aucun déploiement public.

Le comparateur local propose quatorze paires de vues. Les films Studio montrent une rotation, puis un suivi avec caméra rapprochée sur le terrain et interface masquée pour le contrôle. Les scènes Blender sont destinées à l’inspection. Les places locales contiennent les noms de l’étude. Les photos et captures de référence externes sont absentes du dossier d’envoi.

## Version 2.67.0 · Étude de la tête J1004725 · 20 décembre 2026

**Décision artistique en attente.** Le pilote est visible dans la galerie et en match. Sa coupe, sa peau et sa nouvelle anatomie restent réservées à ce portrait. Le visage est encore stylisé. Le mouvement des cheveux au-dessus des tempes, la régularité des sourcils, le bord des paupières et le fondu du bouc restent à travailler en très gros plan. La photo du joueur ne montre qu’un angle. On ne peut pas valider la fidélité des deux profils et de la nuque à partir de cette seule vue.

### Diagnostic et corrections

- Au début de la reconstruction du pilote, des rubans réfléchissants ressortaient sur un volume trop uniforme. La coupe suit à présent les triangles du crâne déformé, avec une vague latérale, des mèches courbes, un épi décentré, une implantation teintée dans la peau et des fibres ajourées. Les contours des tempes et de la nuque ont été revus après les essais A à E.
- Remplacement des sections et du relief génériques sur la tête pilote. Reprise des orbites, des pommettes, de la mandibule, du cou, du nez, du cartilage des oreilles, des sourcils, des lèvres, de la moustache et du bouc. La première correction des paupières laissait passer le bord des iris vers le bas. Les poids du clignement tiennent désormais compte de la déformation verticale. Vérification du regard baissé et de la fermeture des yeux.
- Une projection miroir inversait le sens des textures sur le nez. La tête proche utilise une projection non symétrique, avec des reliefs et rugosités de 512 × 448. La teinte reste portée par les sommets. La peau mate prend le relais quand les images ne sont pas disponibles. La saturation mémoire n’a pas été provoquée.
- La première partie en Studio réutilisait parfois la peau sans ses points d’implantation. Après correction et relance du match, 13 194 triangles de coiffure et 4 336 triangles de fibres dans les deux scènes, contre 12 656 et 4 336 dans le premier match. La coupe distante compte 608 triangles. Le pilote complet compte 32 070 triangles de près et 1 372 en plan large. Le cadrage frontal en galerie est identique octet pour octet après correction du cache.

### Vérifications réellement effectuées

- Contrôle dans Blender 4.5.9 avec Cycles sur les cinq pièces extraites du client. Dix cadrages de référence avant et après. Le contrôle final ne trouve aucun triangle d’aire nulle. Le visage passe de 85 triangles à coordonnées de texture écrasées à zéro. La fermeture du sommet de la coiffure lors du dernier essai passe de 72 à zéro. Paupières, lèvres et expressions utilisent uniquement la couleur des sommets. Les normales et la lumière sont recalculées dans Blender. Les fichiers de contrôle sont des maillages statiques, sans le squelette animé de Roblox.
- Studio en mode Play, 1 251 × 623, qualité 13. Face, trois quarts, deux profils, arrière, dessus, implantation, tempes, nuque, yeux et lèvres. Comparaison avec la photo J1004725 et les captures de référence. Trois éclairages supplémentaires. Le rendu de Studio conserve moins de séparation entre les mèches que celui de Blender.
- Rotation de dix secondes. Quatre expressions, quatre clignements, 2 400 poses échantillonnées. Écart maximal des attaches de 0,000008 stud. La vidéo est encodée à 30 images par seconde. Le relevé ne prouve pas l’absence de toute intersection locale entre fibres et peau.
- Deux lancements depuis le menu Match rapide sur copie de test. L’introduction est déjà validée et le modèle J1004725 est affecté à H03 pour l’essai. Le nom et le maillot restent ceux de l’équipe test. Aucun changement de composition dans le jeu livré. Caméra rapprochée de contrôle. Une tentative pendant l’arrêt n’a pas fourni assez de mouvement. Nouvel essai de 458 images, dont 421 en mouvement. Aucune dérive de position mesurée sur 2 290 attaches. Écart angulaire maximal de 0,00085 radian.
- Les 22 joueurs ont leur tête et leur tenue. Test de clonage des 22 portraits dans chaque format de replay et de 110 expressions sur les copies hors scène. Quatre anciens formats de personnalisation et 147 variations de commandes vérifiés. Aucune erreur ni alerte dans les journaux client et serveur consultés après la reprise. Un match complet et un replay de but déclenché en direct n’ont pas été testés dans cette passe.
- Avant la nouvelle consigne de tête unique, le contrôle numérique des coiffures communes a parcouru les 3 967 identités à deux niveaux de détail, soit 7 934 constructions sans échec, et le contrôle de l’atelier a chargé 120 coupes. Les trois recettes modifiées après le premier contrôle ont été rejouées aux deux niveaux. Ces tests vérifient des maillages, sans valider la ressemblance de l’effectif. Seul J1004725 a fait l’objet de cette reconstruction anatomique et du contrôle Blender.
- Compilation Luau, Selene et vérification de mise en forme sur les fichiers concernés. Construction des deux places locales avec Rojo. Aucune publication Roblox.

### Mesures

Banc de 22 portraits, trois séries de 240 images par configuration. La médiane des trois temps médians de mise à jour des visages est de 0,146 ms en 2.66 et 0,148 ms après la correction du cache. L’écart ne permet pas de conclure à un gain. Un seul portrait porte la nouvelle anatomie.

| Studio, fenêtres distinctes de huit secondes | Images | Moyen. images/s | 95 % des images sous | Pic |
|---|---:|---:|---:|---:|
| PC, lancement du match et coup d’envoi | 1 009 | 126,0 | 9,51 ms | 21,73 ms |
| PC, reprise suivante | 1 411 | 176,1 | 7,71 ms | 30,87 ms |
| PC, autre reprise | 1 450 | 181,2 | 9,21 ms | 15,41 ms |
| PC, caméra de contrôle avec changements de distance | 1 107 | 138,2 | 11,81 ms | 28,44 ms |
| Simulateur iPhone 13 en paysage, 749 × 388 | 1 124 | 140,4 | 8,73 ms | 21,23 ms |

Les 41 changements de niveau de détail observés pendant les zooms n’ont laissé aucune couche du visage affichée au mauvais niveau. Ces fenêtres ne couvrent pas le chargement à froid. Les fréquences dépendent du PC. Aucune mesure sur téléphone physique ni avec 22 exemplaires de l’anatomie pilote. Les pics dépassent encore ponctuellement 16,7 ms.

[Relevés détaillés, contrôles et empreintes des fichiers](tests/results/studio-2.67.0.json)

## Version 2.66.0 · Coiffures · 19 décembre 2026

### Ce qui change

- Les longueurs suivent des courbes et des mèches superposées. Les pointes se séparent progressivement sur les raies, les mèches rabattues, les boucles et les tresses. Les cheveux fins sont intégrés au même maillage. Le rendu associe occlusion des racines, pigments par sommet et trois textures de fibres partagées. Les essais de cartes de normales et de rugosité sur les mèches accentuaient trop les reflets. La version retenue utilise un matériau mat et des textures opaques pour ces zones.
- Les dégradés utilisent la surface du visage. Les petites mèches s’ancrent sur les triangles disponibles aux tempes et à la nuque. Si le visage est repris du cache sans ces triangles, la nuque basse conserve le dégradé peint. Les profils avec photo comprennent désormais 333 dégradés hauts. Le catalogue garde les identifiants des 120 coupes. La 24 porte des ondulations concentriques, la 56 a des longueurs étagées à la nuque.
- L’atelier propose les teintes des racines, pointes et mèches, la densité, le bouclage, les longueurs du dessus et des côtés, le type et la hauteur du dégradé, l’implantation et le volume. Les choix de teinte utilisent une palette. L’ancien atlas du visage de carrière masquait le dégradé. La teinte de peau est maintenant intégrée aux sommets et les marques restent dans la texture du visage.
- Les cheveux proches ont jusqu’à deux articulations de flexion. Le mouvement est amorti selon la vitesse et la rotation réelles de la tête. Les cheveux rasés restent fixes. La vue éloignée omet ces articulations et les brins additionnels. Pas de simulation de collision individuelle des cheveux.

### Vérifications réalisées

- Roblox Studio, copies locales en Play. Rojo a construit le projet de référence, la galerie et la copie privée du jeu. StyLua, Selene et compilation Luau sur les fichiers modifiés. Le profil temporaire du match avait déjà terminé l’introduction. Ouverture via l’écran de lancement, Carrière joueur, Apparence, essais de teintes et de dégradé, annulation puis Match rapide. Aucune publication.
- Le contrôle numérique dans Studio a construit les deux géométries de 3 967 profils, soit 7 934 jeux de sommets et de triangles. Aucun dépassement des bornes testées ni poids invalide. Maximum de 19 749 triangles de près et 2 258 de loin. Après les dernières retouches, les 11 profils concernés ont été contrôlés à nouveau. Ce relevé ne mesure pas la ressemblance. 3 562 profils disposent de données de coiffure issues des références, quatre ont un traitement individuel et 401 restent sans photo exploitable.
- Les 120 coupes ont été chargées dans le moteur, avec contrôle du maillage proche et éloigné et de la liaison de texture. En atelier, 20 créations sur cinq coupes et des crânes contrastés ont donné 40 maillages, 251 387 sommets relus sur les coupes proches et 640 mesures d’implantation. Retour exact au réglage initial dans les cinq cas. Tests de 12 commandes, 147 valeurs, rejet de 104 entrées invalides, lecture de quatre formats antérieurs et transmission du profil de carrière. Vérification des 3 744 places des équipes.
- Essais de mouvement à 30 et 60 Hz, freinage, saut, changement de direction, retour en gros plan, rupture de trajectoire et mouvements réduits. Contrôle du repos sur quatre portraits et du visage sans cheveux. Sur le joueur A02 en match, les deux articulations ont effectivement bougé sur un relevé de 321 images en gros plan. Déplacement maximal mesuré des longueurs de 0,0128 stud. Les clones de replay ont été testés sur les 22 joueurs dans les deux formats, avec 110 changements d’expression. Ce contrôle ne couvre pas tous les événements d’un replay complet.
- 20 paires de vues avant/après sur 15 identités, au même format 1 920 × 852 dans la galerie. Pose et lumière fixes, cadrage de contrôle, éclairage de peau ajusté identiquement dans les deux versions. Contrôles supplémentaires au soleil, dans l’ombre, de nuit et en match. Vidéos locales de la rotation et d’une caméra de contrôle rapprochée pendant le jeu. Les vues de la galerie isolent les têtes pour voir la nuque.

### Mesures et limites

| Essai | Images | Temps médian | 95e centile | Maximum |
|---|---:|---:|---:|---:|
| Match PC en Studio, 2 531 × 1 124 | 936 | 7,23 ms | 16,01 ms | 41,39 ms |
| Même match, iPhone 13 simulé | 1 435 | 4,99 ms | 11,20 ms | 25,82 ms |

Studio a indiqué 749 × 388 au changement d’appareil. La capture mobile produite mesure 605 × 279.

Deux fenêtres d’environ huit secondes dans des phases de jeu différentes. Le simulateur utilise le PC. Les six changements de détail observés sur PC et les trois en simulation mobile ont gardé les couches visage et cheveux synchronisées. Les coiffures des deux équipes totalisaient 217 571 triangles en détail et 10 206 en plan large. Le temps médian de mise à jour des 22 visages sur le banc de portraits était de 0,238 ms en 2.65 et 0,236 ms en 2.66, en prenant la médiane de trois séries de 240 images. L’écart est trop faible pour conclure à un gain.

Le parcours des 120 coupes a dépassé le délai de six secondes sous charge concurrente pendant la génération de milliers de modèles. Il a réussi isolément puis dans le jeu. Les contrôles lancés pendant l’entrée sur le terrain ont trouvé des têtes encore en chargement. Après chargement, les contrôles des 22 joueurs et des clones ont réussi. L’essai des visages au repos a été relancé sur la planche complète avant que la rotation ne retire les doubles. Le test de nuque utilise la bande propre à chaque dégradé.

Restent à vérifier sur appareil physique la mémoire, les performances mobiles et les préférences après reconnexion à un serveur publié. Les clips ne couvrent pas chaque tacle, chute ou célébration. Certaines masses restent stylisées à très courte distance, notamment les dessus denses et les tresses. Les zones cachées sur les photos frontales sont estimées. Les 3 967 ressemblances n’ont pas été validées visuellement une par une.

[Relevés de Studio et empreintes des fichiers 2.66](tests/results/studio-2.66.0.json)

## Version 2.65.0 · Implantations, pilosité et traits du visage · 19 décembre 2026

[Relevés et empreintes des fichiers](tests/results/studio-2.65.0.json) · référence 2.64.0, commit 3dc6610.

### Périmètre et corrections

La nouvelle base sert aux 3 967 portraits. Les surfaces de peau, la pilosité, les cheveux, le nez et la bouche ont été repris. Le gameplay, les menus du jeu, le stade et les sauvegardes restent inchangés.

- La même ligne d’implantation pilote la pigmentation du crâne et l’émergence des mèches. Les tempes gauche et droite, le dessus des oreilles et la nuque sont traités séparément. Trois hauteurs de taper, quatre profils de fade et un dégradé classique couvrent 3 099 modèles. Les autres gardent une coupe ou une implantation spécifique.
- 178 dessus ondulés courts emploient des couches de mèches courbes. Les dégradés mêlent densité et fibres courtes. La première passe laissait des points en ligne sur certains fronts rasés et relevait trop les franges. Les reprises corrigent ces deux familles, des raies et des teintes individuelles. Pour 17 portraits tressés, les longueurs libres quittent le crâne au-dessus de l’oreille. La version distante simplifie chaque tresse.
- Les poils de barbe et de moustache suivent la surface du visage. Les teintes des racines et de la barbe peuvent différer. Le nez a une arête, une pointe, des ailes, une columelle et des narines en relief. Les deux lèvres, leur arc central, les commissures et le philtrum ont des volumes distincts.
- Une carte de rugosité partagée de 224 × 224 pixels module la lumière sur le nez, le front, les joues et le menton. La carte de normales essayée sur les UV symétriques laissait une couture visible. Elle a été retirée. Le matériau mat sert de repli quand la création d’image n’est pas disponible.

### Comparaisons dans Studio

- William Gomes a servi au réglage des cinq paires de captures en éclairage fixe. Elles couvrent huit vues, dont les deux profils, le dos, la plongée, les tempes et le bas du visage. Les clichés fournis ne documentent pas chaque angle. Le profil opposé et l’arrière restent des interprétations.
- 199 planches de base, 19 de reprises couvrant 378 fiches et 6 de gros plans couvrant 24 joueurs. Le contrôle final des deux index retrouve 7 934 vues distinctes du modèle, 3 967 de face et 3 967 de profil, et vérifie les chemins des 4 056 photos privées. Le fichier Controle.csv indique le cliché à consulter pour chaque joueur. Ouvrir le comparatif pour voir directement la version corrigée de chaque fiche.
- 3 566 identités ont au moins une photo. 3 491 profils capillaires ont des mesures exploitables, 71 reposent sur une lecture visuelle et 4 ont une coupe dédiée. Pour les 401 identités restantes, le rendu commun évolue mais l’implantation existante reste faute de photo vérifiée. Aucune nouvelle photo web n’a été retenue.
- Les 3 508 identités mesurables ont été comparées à 13 repères. L’écart absolu moyen en fraction de largeur des joues passe de 0,021964 à 0,021443. Il baisse pour 3 310 joueurs, augmente pour 197 et reste identique pour un. Sur les dix repères frontaux seuls, il passe de 0,012223 à 0,012098. L’estimation de profondeur du nez se rapproche de la cible, celle du menton s’en éloigne légèrement. Une paire sur 7 866 561 reste sous 0,20 de distance morphologique. Leurs coiffures diffèrent. Les valeurs de profondeur déduites d’une photo de face restent peu fiables.
- Sur 3 360 paires frontales exploitables, l’intersection sur union moyenne des masques de cheveux passe de 51,88 % à 52,35 % entre les deux versions. Elle augmente pour 1 791 fiches, diminue pour 1 562 et reste stable pour 7. Sensible à la pose, aux fonds, aux cheveux clairs et à la segmentation, ce score renseigne sur la silhouette de face. Il ne valide ni la texture, ni la ressemblance individuelle. Inspection visuelle ciblée, sans validation artistique manuelle des 3 967 joueurs.

### Animation, coût et limites

- Contrôle Studio des 3 967 fiches, des 1 902 coiffures directionnelles avec deux niveaux de détail et des limites de géométrie. Maximum observé pour ce groupe de 19 260 triangles en gros plan et 1 350 à distance. Contrôle de pilosité sur 18 géométries dont 13 essais de moustache. Animation de repos à 30 et 60 Hz sur quatre portraits, 2 880 échantillons, plus 480 sur un aperçu sans cheveux. Rotation filmée de quatre portraits.
- Banc isolé sur 22 têtes animées, trois séries de 240 images après échauffement, fenêtre de 2 531 × 1 124 et qualité Studio 13. Le temps médian de mise à jour des expressions des 22 têtes va de 0,135 à 0,148 ms en 2.64 et de 0,121 à 0,133 ms en 2.65. Les deux essais atteignent environ 240 images/s. Le banc isole les expressions et ne mesure pas le chargement.
- Match rapide local Vesper Rive contre Forge d’Onyx lancé depuis le menu sur une copie de contrôle dont le tutoriel était déjà validé. 22 peaux avec la même carte de rugosité, 22 textures de cheveux, 44 ancrages et 286 os faciaux. Les cheveux des deux équipes passent de 187 501 triangles cumulés en haute définition à 10 206 en vue large. Sur huit secondes de jeu sans enregistrement, 1 056 images, moyenne de 131,9 images/s et 95e centile de 9,17 ms. Second essai avec rapprochements de caméra de contrôle, 1 037 images, 40 bascules sans mélange de couches, 95e centile de 15,92 ms et maximum de 32,12 ms. Ces mesures concernent ce PC.
- Contrôle des copies de replay sur les 22 joueurs dans les deux formats, avec les expressions et les attaches, et vérification des 3 744 places des effectifs, du changement de coupe et de l’annulation dans la création. Consoles client et serveur sans avertissement ni erreur aux relevés finaux. Compilation Luau, analyse Selene, formatage, contrôle Python et constructions Rojo effectués.
- Le clip Terrain utilise une caméra de contrôle temporaire. Le clip Match montre la caméra de jeu. Aucun changement de caméra n’est livré avec le jeu. Pas de match complet chronométré, de mesure sur mobile réel, de test en ligne ni de publication Roblox. Les silhouettes, les reflets ponctuels et les implantations cachées par la perspective méritent encore une vérification individuelle.

## Version 2.64.0 · Visages au repos et coiffures · 19 décembre 2026

[Relevés Studio et empreintes des fichiers](tests/results/studio-2.64.0.json) · référence 2.63.0, commit d40f3ec.

### Contrôle des portraits

- Les captures proviennent de la galerie Studio construite avec les modules de jeu. Six groupes montrent 24 joueurs avant et après. Les 199 planches finales couvrent les 3 967 identités du catalogue. Les vérifications automatiques comparent chaque découpe, son orientation et les fichiers associés. L’inspection visuelle porte sur une sélection, les exemples fournis et les alertes. Le dernier passage a signalé 74 iris peu contrastés en vignette et deux marges proches du cadre. Les yeux restent présents et aucun modèle contrôlé n’est tronqué.
- 3 508 identités ont des mesures photo utilisables. Les 58 autres identités illustrées et les 401 sans photo ne reçoivent pas de coefficients frontaux déduits d’une autre personne. Les familles de coiffures ont leur propre couverture. On compte 3 491 coupes avec mesures, 71 avec classification visuelle seule et quatre conceptions dédiées. Les 401 autres gardent leur choix de coupe.
- Sur dix mesures de face, l’écart absolu moyen en fractions de largeur de pommettes passe de 0,026646 à 0,012223. Il baisse pour les 3 508 moyennes individuelles. Il reste des écarts, notamment entre les yeux et le menton. La mesure à 90 % de hauteur, exclue des dix car elle inclut le cou, se dégrade de 0,112812 à 0,125127. Le bilan étendu sur treize mesures passe de 0,032275 à 0,021964. La profondeur reste une interprétation pour les références de face.
- La première passe a dégradé deux moyennes individuelles. Un plafonnement de la correction par l’écart observé a rétabli les deux portraits. La passe suivante a repéré 20 paires devenues très proches et recentré le travail sur leurs différences photographiées. Sur les 7 866 561 paires finales, aucune distance ne passe sous 0,20 avec l’échelle historique. 232 restent sous 0,25 contre 216 auparavant. Ces distances géométriques ne garantissent pas la reconnaissance humaine.
- Relecture côte à côte des 40 références des 20 paires et de leurs rendus. Retouches individuelles sur 33 joueurs, dont 28 coiffures et 18 barbes ou moustaches. Les 31 planches concernées ont été reprises dans la dernière construction de la galerie, puis les 3 967 mesures et le contrôle des coiffures ont été rejoués. La première mesure incluait le relief d’une barbe incorrecte sur J903693. La mesure finale l’exclut.
- Contrôle des deux géométries pour les 1 901 coiffures directionnelles. Maximum observé de 17 854 triangles de près et 1 350 à distance. Le coût des mèches proches a augmenté. Le test ne mesure pas les performances sur mobile.

### Contrôle en mouvement dans Studio

- La galerie montre désormais les fixations, les clignements et la respiration. Le test de pose au repos échantillonne huit copies de quatre têtes à 30 et 60 Hz sur huit secondes, soit 2 880 poses. Il vérifie la cohérence des deux couches, le suivi de cibles, le mouvement des lèvres et sourcils, le passage à l’effort et le retour à une pose fixe. L’essai initial visait une planche déjà détruite. Le test utilise désormais la planche active.
- « Visage nu » quittait la création du personnage avant l’initialisation de l’animation. Essai du même chemin de construction de la tête avec les cheveux masqués et la barbe désactivée. 480 poses à 60 Hz en huit secondes, deux clignements complets, suivi de deux cibles et aucune pose résiduelle au repos. Le test construit directement l’aperçu sans parcourir le menu complet.
- Match rapide lancé par les boutons du jeu, sur une copie de contrôle où le tutoriel était déjà validé. 22 joueurs, 22 formes de visage, neuf coupes, 44 racines de cheveux sur les deux niveaux de détail. Après un premier échantillon limité à un but puis à un engagement, le test a repris en jeu actif. Sur dix secondes et 900 images, 19 800 vérifications, aucune rupture du cou ni désaccord de visibilité. Le plus grand écart à la jonction du cou est de 0,000114 stud environ.
- Replays testés sur les 22 copies en vignette et en plein écran, 88 attaches, 22 clignements et 110 poses d’expression. Un tir préparé côté serveur a déclenché un vrai but puis un ralenti de 179 images contrôlées. Aucune couche résiduelle et aucune couche visible à tort. Les deux consoles du match étaient sans erreur ni avertissement. La session de match et les vidéos précèdent les dernières retouches individuelles et la correction de l’aperçu sans cheveux. Ces retouches ont été vérifiées dans la galerie de Studio.
- Vérification des 3 744 places des 144 équipes et du retour des paramètres de personnage après modification, annulation et rétablissement dans le test local. Aucune écriture de sauvegarde distante. Aucun match entier ni essai sur appareil mobile pour cette passe.
- Les trois clips muets montrent la rotation des quatre exemples, le numéro 8 suivi de près et la séquence de but préparée. La rotation et la caméra de suivi servent au contrôle. Les outils de déclenchement et ces caméras sont exclus des fichiers de jeu livrés.

## Version 2.63.0 · Coiffures des effectifs · 19 décembre 2026

[Mesures Studio et empreintes des fichiers](tests/results/studio-2.63.0.json) · référence 2.62.0, commit 3adbff6.

### Étendue du travail

- 4 056 photos locales correspondent à 3 566 identités. Revue des vignettes de référence par identité, complétée par des gros plans ciblés. Pour 3 491 joueurs, la meilleure vue retenue donne douze mesures de l’implantation, du volume et de la direction. Les 71 références trop petites, obliques ou sans masse de cheveux mesurable gardent un choix visuel de famille. Les quatre sculptures antérieures restent dédiées. Les 401 autres fiches n’ont pas de photo associée.
- Les quatre exemples signalés ont des guides spécifiques pour la raie centrale, les mèches ondulées, le balayage court et la raie avec du volume. La revue rapprochée a entraîné treize autres ajustements de couleur, de longueur, de famille ou de direction. Les doublons club et sélection utilisent la même fiche.
- Le test de géométrie a retrouvé les 3 967 identités et 3 508 codes distincts parmi les 3 562 profils retravaillés. Une famille et des mesures identiques restent possibles, surtout pour les coupes rases. Les 1 901 profils à mèches directionnelles ont été construits aux deux niveaux de détail. Maximum de 11 794 triangles de près et 1 350 de loin sur ces coupes. Aucun sommet hors limites ni normale non finie.

### Ce qui a été testé

- Compilation Luau, Selene, StyLua et Ruff sans erreur. Constructions Rojo locales du jeu et de la galerie. Aucun changement de schéma de sauvegarde. Test de l’identité, des deux sens de modification et du retour aux données du joueur personnel sur la copie de match. Vérification des 3 744 affectations.
- Match rapide lancé depuis le menu de Studio, avec l’introduction marquée comme faite sur les copies de test. Vérification des 44 surfaces de cheveux des 22 joueurs. Pendant dix secondes, 18 458 échantillons de joueurs, aucune rupture du cou détectée. Sur le numéro 8, 277 images de mouvement et 1 108 contrôles des quatre surfaces du portrait sans décalage de position mesuré.
- Un ralenti de but montrait les cheveux devant la tête malgré des positions correctes dans le moteur. Reproduction sur des copies en mouvement rapide. Ajout d’une racine de déformation unique aux cheveux de match. Vérification visuelle sur les copies et en jeu. Sur un but préparé avec le test de tir Studio, 146 images du ralenti plein écran, 3 704 contrôles de couches sans dérive mesurée, aucune couche du match visible à travers la doublure ou restée masquée après la reprise. Test distinct de 22 copies en vignette et 22 copies plein écran.
- Le contrôle final en galerie comprend les treize ajustements postérieurs au test en match. Ces joueurs ne figuraient pas dans les deux onze filmés. Les quatre exemples ont également été filmés en rotation sur le banc de contrôle.
- 199 planches de Studio, 3 967 paires de face et de profil, 7 934 vues distinctes, 20 comparatifs rapprochés et 4 056 liens photo contrôlés localement. Les 65 alertes de faible contraste des iris et les deux alertes de marge ont été revues sur planche. Aucun portrait absent. Sur 3 553 des 3 562 paires retravaillées, au moins 100 pixels du haut de la tête diffèrent de plus de 15 niveaux sur un canal. Les petites différences concernent notamment des coupes rases. Ce comptage ne mesure pas la ressemblance.

### Limites

Les côtés et la nuque sont estimés lorsque seule une vue de face existe. Les contrôles automatiques ne remplacent pas une validation visuelle individuelle en haute définition. Les treize repères du visage du comparatif reprennent les mesures 2.62 inchangées. Les fichiers d’envoi excluent les photos et restent destinés au contrôle privé. Aucun test sur téléphone, aucune mesure de fluidité sur appareil mobile, aucune publication. Les chaussures peuvent encore se décaler lors du test artificiel d’oscillation rapide des doublures.

## Version 2.62.0 · Raccords, équipement et portraits · 19 décembre 2026

[Mesures et empreintes des fichiers](tests/results/studio-2.62.0.json) · référence 2.61.0, commit 7af8824.

### Ce qui change

- Les dégradés suivent la surface du crâne. Les mèches s'affinent aux extrémités. Les oreilles prennent appui sur cinq sections du visage déformé et utilisent une zone de peau dédiée. Les paupières, les lèvres, la moustache, le nez et le menton tiennent compte de mesures supplémentaires. Onze fiches ont reçu une retouche individuelle, notamment pour la coupe, la barbe et une ombre confondue avec la carnation.
- Dans Studio, les yeux et la bouche de deux portraits pilotes pouvaient disparaître en mouvement. Remplacer la soudure seule reproduisait le défaut. Les quatre couches des gros plans suivent désormais ensemble la pose du visage, y compris au retour de pause. Les modèles lointains gardent leurs attaches légères. Les copies de replay utilisent la pose de référence de chaque couche.
- Les manches, le short et la taille suivent les volumes des bras, des cuisses et du bassin. Les ourlets ont une épaisseur et le corps sous le tissu est ajusté à la coupe.

### Catalogue et comparaison

- 3 967 portraits ont changé. Parmi les 4 056 photos locales, 3 944 ont fourni des mesures pour 3 508 identités. Les 58 fiches partielles et les 401 autres sans référence exploitable bénéficient des corrections communes. Les captures Studio couvrent 199 planches et 7 934 vues distinctes de face et de profil. Le contrôle automatique des découpes a relevé 64 cas de faible contraste aux yeux, examinés sur une mosaïque. Les gros plans détaillent 40 joueurs, dont 20 comparables à la version précédente.
- Les 13 mesures normalisées se rapprochent de la photo pour 2 617 visages, s'en éloignent pour 886 et restent stables pour 5. Erreur moyenne de 0,032664 à 0,032275. La largeur de la bouche s'améliore de 0,012834 à 0,009607, la profondeur du nez se dégrade de 0,024438 à 0,025060. Sur 7 866 561 paires, 216 restent sous la distance 0,25 contre 250 auparavant. Aucune sous 0,20. Ces écarts mesurent des proportions. La reconnaissance des personnes n'a pas été validée individuellement sur tout l'effectif.
- Studio a vérifié 11 321 818 sommets, 79 340 points d'attache sur 15 868 oreilles à deux niveaux de détail et 7 934 pupilles en pose neutre. Aucune erreur rapportée. Le contrôle des sections s'arrête à la vraie limite du crâne pour éviter de mesurer le début de l'oreille comme une déformation. Les retouches finales ont été réévaluées sur les fiches concernées. Les 4 dernières ont été reprises en galerie après le test du match.

### Essais Studio sur PC

- Sur une copie locale, l'introduction était déjà marquée comme terminée pour accéder au menu. Lancement de Match rapide à la souris, déplacement, sprint, clic droit, but observé, pause et retour au menu. Journaux du jeu client et serveur sans erreur sur le parcours final. Les essais de diagnostic intermédiaires ont été corrigés et relancés. La version livrée conserve l'introduction.
- Les 22 joueurs utilisent les nouveaux maillots et visages, avec 15 coiffures sur le terrain. En 10 secondes, 24 882 observations sur 1 131 images, sans rupture de cou ni erreur de visibilité. Sur un joueur suivi, 1 568 vérifications des couches du visage sur 392 images, dont 71 en mouvement, sans écart de position. Aucun décalage sur les huit couches visibles en pause. Les quatre pilotes passent 976 contrôles de raccord. Ces contrôles ne constituent pas une mesure de fréquence d'images sur mobile.
- Sur 72 variantes de tenue, aucune traversée mesurée aux 10 281 points de manches, 6 912 points de taille et 1 440 points du short. Contrôle en mouvement sur 1 960 mesures de tenue. Cela ne couvre pas toutes les poses possibles.
- Contrôle isolé de 22 copies de replay plein écran et 22 en incrustation, 88 attaches, 110 expressions et 22 clignements. Vérification des identités, annulation et rétablissement dans l'éditeur, rejet de 25 valeurs invalides. Pas de relecture complète du match, de reconnexion ni d'essai sur téléphone.
- Sur les deux fichiers Studio privés, 3 899 pseudonymes distincts et 68 noms d'origine conservés. Les 3 744 places des clubs et sélections utilisent 3 534 identités, 433 autres sont visibles dans la galerie. 3 676 places utilisent les pseudonymes. Essai sans module local, zéro substitution. Le projet standard conserve les noms originaux. Les variantes orthographiques ne constituent pas une autorisation de diffusion.
- Deux extraits muets de Studio de 11,27 s et 7,10 s, décodés et examinés. Les modules modifiés ont été compilés, analysés et vérifiés au format du projet. Les photos sources restent sur le poste.

## Version 2.61.0 · Cheveux, pilosité et formes du visage · 19 décembre 2026

Les [mesures de Studio](tests/results/studio-2.61.0.json) portent sur la galerie et le jeu local sous Windows. La comparaison part de la 2.60.0, commit `4ebdba7`. Les fichiers de jeu et de galerie livrés sont les constructions Rojo. Les essais utilisent des copies locales.

### Ce qui change

- 2 743 changements de coupe, 36 changements de teinte de cheveux et 1 373 changements de pilosité. Sur 1 002 modifications de moustache, 543 ajoutent une moustache auparavant absente. La barbe change sur 856 portraits. Ces catégories se recoupent. 27 fiches ont reçu une retouche individuelle explicite.
- L’implantation suit le crâne. Le volume et les mèches sont différenciés sur le front, les côtés et la nuque. La moustache bouge avec la lèvre. Les pigments de barbe sont intégrés aux sommets pour éviter qu’une couche de couleur les recouvre ou noircisse le visage. Le relief des oreilles, les joues et le passage du menton à la gorge ont été repris.
- 3 963 fiches passent par les nouveaux réglages de contour. Les quatre sculptures dédiées gardent leurs proportions personnelles. Les 3 744 places des 144 équipes utilisent 3 534 identités, avec 433 autres modèles accessibles dans la galerie. Aucun changement de format de sauvegarde.

### Contrôles effectués

1. Studio, galerie locale. 3 967 géométries proches et lointaines contrôlées, zéro doublon des sommets échantillonnés et zéro échec de raccord ou de normale dans les sections mesurées. L’écart maximal de largeur entre les deux niveaux est de 4,74 %. Les rayons passant par les 7 934 pupilles de face au repos ne rencontrent aucune surface de peau devant elles. Les combinaisons de coupe et de pilosité sont vérifiées sur les 3 967 fiches. Le contrôle détaillé porte sur 18 maillages dont 13 moustaches.
2. Captures Studio de face et de profil. 199 planches, 7 934 vues distinctes, 20 joueurs en gros plan avant et après à cadrage comparable. Les 15 planches concernées par les dernières retouches ont été reprises. Aucun recadrage vide, dupliqué ou avec la surface noire détectée sur les essais intermédiaires. Les 77 alertes de faible visibilité des yeux ou des lèvres et le profil sombre J916708 ont été regardés en vignette. Les traits fins restent peu lisibles dans certaines vues. Les identifiants sont dans le relevé de mesures.
3. Match rapide lancé depuis le menu de la copie de contrôle, avec l’introduction marquée comme déjà jouée pour cette session de test. Sur dix secondes de jeu, 29 656 observations des 22 joueurs sur 1 348 images, sans rupture du cou détectée. Vérification des 418 maillages, 22 visages pigmentés et 22 coiffures texturées. L’ancien test supposait à tort que toute pièce pigmentée avait une texture de cheveux. Il contrôle maintenant séparément le matériau du visage, la cohérence avec la barbe et la texture de la coupe. Le contrôle des manches et shorts en course passe sur 524 images du joueur H11.
4. Les deux présentations du replay ont été testées sur des copies des 22 joueurs, avec 110 expressions et 22 clignements. Vidéo muette de 11,27 s sur H05, H08 et H01, avec une caméra de contrôle rapprochée dans le match. Pause puis retour au menu vérifiés. Pas d’erreur ni d’avertissement dans les journaux client et serveur consultés à la fin.
5. Après le retour au menu, 36 personnages complets supplémentaires chargés et contrôlés, zéro échec. Contrôles de personnalisation, d’annulation et de rétablissement, de la séparation entre carrière et effectifs, de 1 920 variantes de données et de 976 échantillons de raccord sur les quatre témoins. Compilation Luau, Selene, StyLua et Ruff sur les fichiers concernés.

### Interprétation et limites

Les 4 056 photos locales restent hors de l’archive. 3 944 ont alimenté les mesures de 3 508 joueurs dont les quatre sculptures. Pour 3 504 fiches ajustées, l’écart moyen absolu sur 13 proportions passe de 0,050306 à 0,032664 en unités de largeur de visage. L’espacement des yeux, la hauteur de bouche et les largeurs de mâchoire progressent. L’écart augmente légèrement pour la largeur des yeux et pour trois mesures du nez. Les profils calculés à partir d’une seule vue de face restent estimés.

Sur 7 866 561 paires, aucune sous le seuil de proximité standardisée de 0,20, comme en 2.60. Au seuil de 0,25, 250 paires sont proches contre 223 auparavant. La distance entre repères ne garantit pas la ressemblance ni la distinction visuelle. Les 3 967 identités n’ont pas été comparées une par une à l’œil. 58 études sont partielles et 401 créations n’ont pas de photo exploitable. Des implantations encore franches, des reflets et des estimations de densité de barbe restent à peaufiner.

Pas de mesure sur mobile, de match entier, de replay automatique après but ni de test de reconnexion sur cette passe. Les mesures de raccord ne constituent pas un benchmark de performances.

## Version 2.60.0 · Portraits sur l’ensemble de la liste · 19 décembre 2026

### Périmètre du contrôle

Le point de départ est la 2.59, commit 49f0313. Le catalogue garde les 3 967 identifiants. Les 3 744 places des 144 équipes utilisent 3 534 identités, avec 210 inscriptions communes et 433 portraits supplémentaires dans la galerie. Les 3 899 fiches du fichier de référence local sont incluses. Il reste 68 créations sans fiche dans ce fichier.

Les empreintes et les références des 4 056 photos ont été vérifiées localement. Le contrôle automatique a retenu 3 944 clichés. Il en a écarté 112, dont 61 sans repères utilisables, 28 avec plusieurs visages, 19 trop petits ou trop obliques et 4 de dos.

| Disponibilité | Joueurs | Traitement |
|---|---:|---|
| Au moins une vue de face lisible | 3 360 | Mesures normalisées et comparaison des proportions |
| Autres vues mesurables | 148 | Mesures pondérées selon la qualité de la prise de vue |
| Référence inexploitable pour le relevé | 58 | Photo consultable, diversification de la forme existante |
| Aucune photo | 401 | Travail à partir des modèles du jeu, dont 333 fiches sans image et 68 créations supplémentaires |

### Ce qui change

La forme de la mâchoire et le menton se règlent directement sur les contours qui rejoignent le cou. Le nez et les oreilles ont des paramètres séparés. Les yeux, les lèvres et les contours changent en fonction du portrait. Les deux niveaux de détail partagent les mêmes repères. 168 coupes ont changé, dont 164 décisions groupées et quatre reprises sur les premiers duos. Les 3 963 corrections individuelles sont compactées dans les données des équipes. Les quatre sculptures dédiées conservent leurs proportions. Une reconstruction isolée retrouve à l’identique les 19 fichiers RosterData, y compris les corrections. Pas de modification des profils sauvegardés, de la simulation ou du protocole.

### Résultats géométriques

Mesures dans Studio des maillages neutres avant et après correction. Pour chaque joueur, treize repères décrivent les distances entre les yeux et le menton, l’écartement et la largeur des yeux, la largeur et la position du nez et de la bouche, quatre largeurs du bas du visage et deux profondeurs. L’écart moyen absolu aux références mesurables passe de 0,061113 à 0,050306 largeur de visage. L’écart baisse sur 3 504 modèles et reste stable sur les quatre témoins. Le relevé a servi au réglage et au contrôle sur les mêmes photos. Il ne s’agit pas d’une validation indépendante de la ressemblance.

Sur les 7 866 561 paires, la distance quadratique moyenne des écarts normalisés est calculée selon les échelles fixes de `calibrate.py`. Avec un seuil de 0,20, 775 paires impliquaient 900 joueurs avant correction et aucune après. Au seuil plus large de 0,25, on compte 223 paires voisines après correction contre 3 428 avant. Un autre seuil donnerait d’autres résultats. Une personne peut encore juger deux modèles proches.

### Rendu et limites

Le contrôle des deux niveaux de détail couvre les 3 967 modèles et 10 630 588 sommets. Aucune erreur sur les sections testées, avec un écart maximal de largeur de 3,63 % entre les deux niveaux. Le contrôle au repos par projection trouve 7 934 centres de pupille dégagés. Un essai en déplaçant la scène a fait apparaître un problème supplémentaire après rendu. Sur certaines têtes, le relief des petits anneaux de l’iris les faisait passer derrière le blanc de l’œil. La courbure dépend désormais du rayon réel. Les vues de contrôle avant et après montrent le même cadrage décalé dans Studio. Les mesures de contour restent valides, le réglage de la cornée ne déplace aucun des treize repères.

Les angles 3D de face et de profil sont disponibles pour tous. Les photos ne fournissent pas de couples face et profil stricts pour confirmer les volumes de côté. Le relief du nez et du menton est estimé. La base du cou peut entrer dans les dernières largeurs du menton, ce qui explique une partie de l’écart. Les coupes et les textures restent stylisées. L’inspection visuelle humaine porte sur des témoins et des cas signalés, sans validation artistique manuelle des 3 967 identités.

### Essais Studio sur PC

- Match rapide lancé depuis l’accueil, clic sur Continuer puis Lancer le match et passe de mise en jeu. La copie de test marque uniquement le tutoriel comme déjà parcouru. Vue large, plan rapproché, pause et retour au menu vérifiés. Les sources livrées conservent le tutoriel.
- Deux équipes présentes, 22 formes de visage et 17 coiffures. Le test de proximité trouve un portrait détaillé et 21 modèles distants, sans volume de secours. Le test en mouvement couvre 1 032 images en dix secondes et 22 704 contrôles de raccord, y compris du jeu actif et une phase de but. Zéro rupture détectée. Un premier intervalle ne contenait que but et coup d’envoi. Le relevé retenu a été relancé dès la remise en jeu.
- Les 976 contrôles des raccords sur les quatre témoins et les 44 copies de personnages pour les deux formats de ralenti passent. Les 110 poses d’expression et les 22 clignements des copies ont été sollicités. Cela ne couvre pas la lecture complète d’un replay.
- Atelier et identité testés sur les 3 744 affectations. Aucun visage de secours, 210 inscriptions communes reconnues. Les 25 entrées volontairement invalides ont été rejetées. Annulation, rétablissement et isolation des retouches contrôlés en mémoire.
- Un premier outil de capture réactivait un panneau de cinématique déjà terminé. Il a provoqué une erreur dans MatchSceneView. L’essai a été refait sur une session propre, avec la caméra d’inspection et sans réactiver ce panneau. Console finale sans erreur ni avertissement client ou serveur. La vidéo de 13,47 secondes est un extrait de ce match filmé sous trois angles rapprochés.
- Pas de match complet chronométré, d’essai mobile, de mesure représentative des performances, de reconnexion ou d’examen en mouvement de chaque modèle dans cette passe.

### Comparatifs

La galerie d’envoi contient les vues Studio de face et de profil des 3 967 personnes. La galerie privée donne accès aux 4 056 photos et aux mesures lorsqu’elles sont disponibles. Le tableau de contrôle associe chaque identifiant à sa planche et aux modèles les plus proches avant et après correction. Le lecteur permet de figer un joueur pour comparer les deux vues à celles d’un autre. L’accueil propose en plus 12 témoins avant et après.

Les 199 planches ont fait l’objet d’un contrôle automatique de contenu, de cadrage et de contraste. 37 visages ont été signalés et revus individuellement. La projection supposée de profil en case 6 de la planche 190 correspond à une mèche sur une vue de face. Les autres alertes concernent essentiellement le contraste des petits yeux, les reflets ou les teints peu éclairés. Des prises de vue supplémentaires sous une lumière plus diffuse couvrent les 37 signalements et les témoins. Les fichiers d’origine conservent les reflets de Studio.

Vérification finale des deux galeries sur les fichiers livrés. Les 7 934 cadrages ont un contenu distinct, dont 96 paires en gros plan. Les 4 056 liens photo locaux sont accessibles. Dans Chrome hors ligne, essais en 1 366 × 768 et en 390 × 844 du changement de joueur et de photo, des filtres, du rapprochement de deux modèles et du zoom. Le filtre des visages auparavant proches renvoie bien 900 fiches. Le tableau de 13 mesures est réservé à la version privée. Aucun test sur un téléphone physique.

Compilation Luau, Selene, StyLua, Ruff et reconstruction Rojo réussies. Les deux fichiers Studio reconstruits ont les mêmes empreintes que les versions livrées.

[Résultats détaillés](tests/results/studio-2.60.0.json)

## Version 2.59.0 · Modèles des 144 équipes · 19 décembre 2026

### Ce que l’on voit

Le menton, l’angle de la mâchoire, les pommettes, le relief des yeux et la base du nez changent par identité. Le cou descend de la tête jusqu’au maillot. Le raccord de la nuque suit le mouvement du buste. Une première inspection a révélé une barbe qui s’étendait sous la mâchoire sur la peau du cou. Le pigment a été corrigé avant les comparaisons. Les épaules, manches, bras, cuisses et mollets suivent des coupes individuelles. Les quatre joueurs de référence gardent leurs sculptures dédiées.

La galerie affichait des numéros et des postes issus des documents de référence. Sur les 3 676 inscriptions rapprochées, 3 385 numéros et 676 postes différaient de ceux du jeu. La fiche et le maillot de chaque joueur affecté utilisent maintenant les données de l’effectif. Vérification dans la galerie reconstruite, dont Pedro Valença, ailier gauche numéro 9, vu de dos puis comparé au match.

### Couverture et limites documentaires

| Population | Total | Relevés sur photo et quatre références | Études partielles | Créations originales |
|---|---:|---:|---:|---:|
| Catalogue, personnes distinctes | 3 967 | 3 508 | 58 | 401 |
| Personnes distinctes des 144 équipes | 3 534 | 3 173 | 52 | 309 |
| Places des effectifs, doubles inscriptions incluses | 3 744 | 3 382 | 53 | 309 |

Sur 4 056 images locales examinées par le programme, 3 944 participent aux relevés. Les 112 autres vues ont été écartées du calcul de relief. Les 3 967 modèles utilisent une topologie commune avec des surfaces et des proportions propres. Ils sont construits dans Roblox. Les 433 personnes hors des 26 restent en galerie. Les 4 183 fiches de la galerie incluent les doubles inscriptions. Les photos et données sources privées restent locales.

La taille est documentée pour 1 116 personnes et estimée pour 2 851. La masse est estimée pour tous sauf les quatre références. Les valeurs de composition prennent comme repères les [moyennes par poste du Mondial 2018](https://www.topendsports.com/sport/soccer/anthropometry-worldcup.htm). Les noms et les identités de jeu demeurent fictifs.

### Essais dans Roblox Studio sur PC

- Le contrôle des deux résolutions a examiné 10 630 588 points sur 3 967 identités. Aucune signature géométrique identique dans l’échantillonnage des sommets. Aucune inversion hors tolérance détectée sur les anneaux contrôlés. L’écart maximal entre les deux maillages sur cinq largeurs du bas du visage atteint 3,51 % pour une limite de 5 %.
- Studio a construit et contrôlé les 3 967 modèles en cinq files, en 1158 s. Chaque modèle a été monté dans la scène de test, puis détruit. Les contrôles portaient sur l’identité, la présence du gabarit et de la nuque intégrée, le chargement du visage et des cheveux, la coiffure et la barbe attendues, le nombre de triangles, les collisions et l’absence de volume de secours. Aucun échec. 3 967 signatures de visage et 119 coupes de cheveux. La galerie de ce test précède uniquement la correction des libellés de poste et du numéro. Les modules des personnages sont identiques.
- Les 3 744 places comprennent 2 160 remplaçants et 432 gardiens. Aucune place sans portrait. Les 210 inscriptions répétées conservent les mêmes dimensions. On compte 1 920 combinaisons de buste, bras, cuisse et mollet à deux décimales. Les quatre références ont passé les tests de profil, d’affectation, de gabarit et de raccord sur 976 mesures.
- Deux matchs rapides ont été lancés par les boutons Continuer et Jouer sur une copie de contrôle du jeu. L’introduction avait été marquée comme faite sur la copie uniquement. Le second essai a utilisé des indices de clubs différents dans les préférences de test. L’accueil normal est revenu après Pause et Retour dans les deux cas. Aucun changement de sauvegarde publique.
- VES contre ONY, 1 218 images en dix secondes et 26 796 observations. SUR contre NAT, 1 303 images et 28 666 observations incluant une séquence de but. Aucune rupture détectée entre le cou et la tête ni désaccord de visibilité du maillot sur les 55 462 observations. Les deux équipes complètes avaient leurs identifiants. Le premier match comptait 22 nuques intégrées, 22 formes faciales, 16 coupes, quatre gants et 44 surfaces texturées de visage et de cheveux. Les deux niveaux de détail ont été observés. Cinq gros plans confirment l’activation du visage détaillé et le masquage de la version distante.
- Sur Tolmar en mouvement, 435 images dont 407 en déplacement. Pour les quatre pivots des manches et du short, 95 % des écarts angulaires sont inférieurs à 0,040°. Test de clonage du replay sur 22 joueurs dans chacun des deux formats, avec 110 essais d’expression et 22 clignements. Le test utilise les copies hors scène.
- Fiche personnalisée, maintien des formats existants, 105 valeurs anatomiques, 25 saisies invalides rejetées et conservation du joueur personnel en carrière. Galerie, recherche de six identités incluant un gardien hors effectif. Changement de coupe 104 vers 105, annuler, rétablir, effacer, profil, en pied, dos. Trois retouches enregistrées dans une copie isolée et deux entrées invalides rejetées.
- Aucune erreur ni alerte relevée dans les historiques clients consultés à la fin de ces essais.

### Coût du rendu

| Rencontre | Triangles du plan large 2.58 → 2.59 | Tous niveaux réunis 2.58 → 2.59 | Maillages 2.58 → 2.59 |
|---|---:|---:|---:|
| VES contre ONY | 201 294 → 195 046 | 457 391 → 494 405 | 440 → 418 |
| ENC contre WES | 202 556 → 197 160 | 481 185 → 512 217 | 438 → 419 |

Les deux versions ont été comparées dans une même session, en construisant 22 personnages successifs par groupe. Les triangles du plan large diminuent de 3,1 % et de 2,7 %. En comptant tous les détails disponibles, le coût géométrique total augmente de 8,1 % et de 6,4 %. Les deux niveaux ne s’affichent pas ensemble. La préparation en série a pris 7,40 à 7,86 s et 7,81 à 8,12 s sur ces essais, avec un autre contrôle Studio simultané. Ce protocole ne mesure ni les FPS sur téléphone ni le délai normal d’entrée en match.

### Pièces de contrôle et réserves

Consulter `tests/results/studio-2.59.0.json` et `build/PLEIN-AXE-Captures/A-LIRE.html`. Le lot contient 50 captures de 1 920 × 852 et deux clips muets. Comparaison avant et après sur douze joueurs, rotations et expressions sur six en studio de comparaison, suivi de trois joueurs en match avec une caméra rapprochée de contrôle. Les clips durent environ 26 et 8 secondes. Un passage masqué par un autre joueur a été coupé au montage. Les vêtements, coiffures et visages sont stylisés. Certaines coupes se répètent. Le contrôle automatique des maillages ne valide pas la ressemblance individuelle. Les 3 967 joueurs n’ont pas tous fait l’objet d’une revue artistique manuelle. Ni match entier, ni parcours complet de replay, ni essai sur téléphone physique, ni reconnexion en ligne dans cette passe.

Compilation Luau, Selene et StyLua sur les fichiers concernés. Ruff sur les trois scripts Python. Deuxième génération identique pour les 19 modules de données. Les deux constructions Rojo ont été reproduites à l’identique. Aucune publication Roblox.

## Version 2.58.0 · Bras, carrures et raccord du menton · 19 décembre 2026

### Ce qui change

Le volume du haut du corps variait encore avec le nom et le numéro des joueurs. Toriyama et Torreira avaient la même échelle de 182 cm. Les quatre portraits reçoivent désormais des références fixes de taille et de masse. Les manches suivent la carrure et le relief des avant-bras décroît plus tôt vers le poignet. Les autres joueurs de champ gardent des gabarits variés avec moins d'extrêmes. Les poids sont des références visuelles, sans effet sur la simulation.

| Joueur de PLEIN AXE | Référence | Taille avant et après | Masse retenue | Largeur du bras ou de la manche | Largeur du maillot | Pente sous le menton |
|---|---|---|---|---|---|---|
| Kaito Toriyama | Nkunku | 182 → 178 cm | 68 kg | −29,6 % | −20,3 % | 0,338 → 0,168 |
| Mario Montel | Mbappé | 178 → 178 cm | 75 kg | −14,6 % | −15,8 % | 0,314 → 0,110 |
| Vasco Torreira | Ronaldo | 182 → 185 cm | 80 kg | −22,4 % | −10,3 % | 0,290 → 0,123 |
| Joe Barlow | Haaland | 195 → 195 cm | 94 kg | −15,4 % | −6,2 % | 0,268 → 0,139 |

Les mesures proviennent des modèles de match montés dans Studio. On lit la largeur locale X du maillage entier, mise à l'échelle comprise. Pour Toriyama, la mesure porte sur la manche longue. Les autres portent sur le bras continu. Le maillot inclut les manches courtes. Ces valeurs décrivent les maillages, sans prétendre mesurer les tours de bras réels. Les sources des tailles et poids sont dans `ASSET_LICENSES.md`. Pour Haaland, la fiche de la Bundesliga date de sa période à Dortmund.

Le profil suit des coupes indépendantes sous le menton. La pente est mesurée sur la ligne médiane entre les profondeurs −0,10 et −0,16 dans le repère de la tête. Une pente plus faible indique un dessous de menton plus horizontal. La largeur relative de la mâchoire de Montel reste à 84,4 % de la largeur aux pommettes. Son visage bénéficie en plus d'une sculpture directe avec 26 coupes de profondeur indépendantes des curseurs de carrière.

### Vérifications locales

- Banc Studio avec la 2.57.0 (`f08876e`) à gauche et copie des sept modules de la 2.58.0 à droite. Captures face, profil, trois quarts, nuque et buste. Les vues en pied alignent le sol. Les autres comparaisons alignent les têtes.
- Quatre correspondances d'effectif et quatre échelles identiques entre modèle visible et squelette simplifié. Montel conserve exactement les 2 600 positions testées du maillage de tête quand on change les paramètres génériques. La création personnelle conserve son propre chemin.
- 32 variations de joues, mâchoire et cou. L'écart maximal de largeur entre les modèles proche et lointain est de 2,90 %. Cinq expressions par portrait. Aucun raccord rompu sur 976 contrôles du banc. Le test d'anatomie a parcouru 3 744 entrées, réserves comprises, 105 valeurs de réglage et 25 codes invalides.
- Deux onze ENC et WES construits successivement pour comparer les maillages. Chaque version totalise 438 maillages et 481 185 triangles, dont 202 556 pour le plan large. Aucun chargement de secours. Ce comptage ne mesure ni les FPS ni la mémoire.
- Deux extraits en match rapide dans Studio sur PC, ENC–WES et ENC–POR. Les copies locales ont l'introduction déjà terminée et les équipes présélectionnées. Navigation par Continuer, Jouer et engagement avec la souris. Les sept modules modifiés ont été comparés aux sources dans le client du jeu assemblé par Rojo.
- Sur ENC–WES, les 22 joueurs et les trois officiels ont 495 maillages chargés, 25 éléments textiles et 523 liaisons contrôlées. Le contrôle du cou sur dix secondes inclut une phase de but. Il totalise 27 566 observations individuelles. Le deuxième match en ajoute 23 298 sur dix secondes. Aucun écart au-delà du seuil de 0,15 stud ni incohérence de visibilité tête et maillot.
- Caméra de contrôle sur chaque joueur pendant 3,2 secondes en mouvement. L'écart angulaire des attaches des manches et du short reste sous 0,08° sur les quatre essais. L'ourlet libre suit aussi les mouvements du tissu, avec un écart maximal de 3,73°. Les clones de replay passent 22 contrôles en incrustation, 22 en plein écran, 22 clignements et 110 changements d'expression. Ces tests de clones s'exécutent hors de la scène de jeu.
- Les proportions et mesures de gabarit ont été reproduites à l'identique sur la construction finale. Le test d'identité couvre la priorité de l'éditeur, l'annulation, le rétablissement et la conservation des données après encodage. Retour au menu par Pause puis Retour après chaque essai. Les journaux du client ne présentent ni erreur ni avertissement. StyLua, Selene et compilation Luau passés sur les sources modifiées.

### Portée et limites

31 captures et deux clips muets de 22 et 11 secondes dans `build/PLEIN-AXE-Captures`. Les cadrages de contrôle utilisés pour les gros plans restent dans les tests. Les résultats détaillés sont dans `tests/results/studio-2.58.0.json`.

Quatre gabarits documentés. Seul le visage de Montel a reçu la nouvelle surface sculptée directement. Le rendu reste stylisé et l'appréciation de la ressemblance reste visuelle. Les mesures de raccord portent sur les attaches du modèle et ne garantissent pas l'absence de toute intersection de tissu dans toutes les poses. Pas de rencontre entière, de test sur téléphone, de reconnexion au service de sauvegarde ou de validation de chaque joueur en gros plan.

## Version 2.57.0 · Profils individualisés · 19 décembre 2026

### Diagnostic et changements

Au même niveau de coupe, Montel et Barlow avaient en 2.56 une largeur de mâchoire presque identique en proportion de leurs pommettes. La réduction générale du volume des joues et du cou rendait cette similarité plus visible. La 2.57 sépare la largeur de face, le relief sous l'oreille, la pente vers le menton et le creux de la gorge. Plusieurs essais ont servi à corriger un angle trop carré chez Montel, la projection du menton et du nez, la jonction des lèvres et les contours des paupières. Les quatre joueurs gardent leurs propres fiches et coiffures.

| Joueur | Mâchoire / pommettes en 2.56 | En 2.57 | Variation de largeur des joues | Variation de largeur de la mâchoire |
|---|---:|---:|---:|---:|
| Mario Montel | 80,7 % | 84,4 % | +8,6 % | +10,8 % |
| Joe Barlow | 80,6 % | 81,7 % | +4,2 % | +4,6 % |
| Kaito Toriyama | 78,7 % | 80,3 % | +6,4 % | +6,1 % |
| Vasco Torreira | 85,6 % | 88,7 % | +3,4 % | +6,1 % |

Sections mesurées au repos sur le maillage proche sans oreilles ni coiffure. Les variations comparent chaque joueur à sa propre version 2.56. Les joues reviennent à moins de 3 % des largeurs de la version 2.55. Les rapports décrivent les maillages du jeu, sans quantifier la ressemblance avec les photos.

### Essais dans Roblox Studio sur PC

- Dans le banc de comparaison, 16 vues avant et après et quatre vues rapprochées par paires, au même grossissement. Rotation et expressions filmées pendant 22 secondes. Le contrôle de contraste entre les portraits échoue comme prévu sur le témoin 31febed et passe sur la 2.57. Les mesures de la version compilée correspondent à celles du banc.
- Quatre titulaires détaillés sans maillage de secours. Cinq expressions par joueur et 17 816 couleurs vérifiées. 976 contrôles du raccord du cou sur modèles et copies sans rupture détectée. 32 combinaisons extrêmes des commandes de joue, mâchoire et cou. Écart de largeur maximal de 2,96 % ou moins entre les deux niveaux de détail mesurés. Vérification du profil de face et de la saillie du menton par rapport à la gorge.
- Construction successive de deux onze ENC et WES, en 4-3-3. 438 éléments de maillage dans les deux versions. 202 556 triangles hors couches de portrait dans les deux cas. Toutes couches comptées, 481 277 puis 481 185 sur ces deux essais. Aucun échec de construction. Cette mesure ne permet pas de conclure à un gain de FPS.
- Dans une copie locale du jeu compilé avec le tutoriel terminé et les équipes présélectionnées, lancement par Continuer puis Jouer, coup d'envoi à la souris, retour par Pause puis Retour. Deux extraits ENC–WES et ENC–POR. Trois fenêtres de dix secondes pour les 22 joueurs, dont la première surtout à l'engagement, la deuxième en jeu et en corner et la troisième en jeu. 4 063 images, 89 386 vérifications au total, aucune rupture au seuil du test et aucun désaccord de visibilité du maillot et de la tête. Les quatre modèles passent bien de la version distante à la version détaillée sur les plans de contrôle.
- Journaux clients des deux rencontres sans erreur ni avertissement. Pendant la préparation séparée du banc, une requête de diagnostic a cherché la scène Etude avant sa création. Elle a été relancée après chargement. Les plans rapprochés sont filmés avec une caméra d'inspection temporaire. Une première prise avec un autre joueur devant Montel a été remplacée.
- Contrôles de compatibilité des données et de la personnalisation, 3 566 recettes et 3 744 emplacements parcourus. Copies de replay hors scène, 22 rapprochées, 22 vignettes, 22 clignements et 110 poses. Deux constructions Rojo. Compilation Luau, Selene et StyLua. Voir `tests/results/studio-2.57.0.json` pour les résultats détaillés.

### Limites

Comparaison visuelle limitée à ces quatre portraits stylisés. La ressemblance exacte reste à apprécier, particulièrement les yeux et la bouche en gros plan. Aucun changement de gabarit pour les autres joueurs. Pas de match intégral, de lecture complète d'un replay, de test sur téléphone ou de reconnexion en ligne. Les deux clips sont muets. Le jeu reste local.

## Version 2.56.0 · Joues, mâchoire et cou · 19 décembre 2026

### Changements et mesures

La surface qui reliait la tempe à la mâchoire remplissait le creux de la joue. La nouvelle géométrie sépare pommette, creux de joue, angle mandibulaire, menton et cou. Chaque portrait a ses propres réglages pour le relief latéral, les paupières, les sourcils, le nez et la bouche. Le premier essai créait des ombres trop creusées. Les déplacements ont été adoucis après examen de trois quarts. La texture de peau porte une légère barbe naissante sur trois des visages. Le grain disparaît avant la zone comprimée sous le menton. Le coin supérieur de l'œil produisait 16 avertissements de couleur. Le calcul du cumul des ombres a été corrigé puis testé à nouveau.

| Largeur face à la version 2.55 | Pommettes | Joues | Mâchoire | Menton | Cou |
|---|---:|---:|---:|---:|---:|
| Kaito Toriyama | −3,8 % | −5,8 % | −5,7 % | −8,7 % | −13,5 % |
| Mario Montel | −3,8 % | −6,0 % | −5,7 % | −8,9 % | −14,0 % |
| Vasco Torreira | −3,9 % | −6,1 % | −4,3 % | −8,1 % | −15,6 % |
| Joe Barlow | −4,7 % | −6,8 % | −7,4 % | −9,6 % | −14,4 % |

Mesures de la surface au repos dans son repère local, en excluant les oreilles et les cheveux. Les cinq plans de coupe sont identiques entre les deux versions. Ces chiffres décrivent le modèle, sans mesurer la ressemblance avec une personne.

### Contrôles dans Studio sur PC

- Capture de chaque portrait de face, de trois quarts, de profil et de dos en comparaison avec eb96c2d. Film de 22 secondes, rotation et expressions. Rendu de près encore stylisé, surtout les yeux et les contours des lèvres. Les identités restent fictives.
- Quatre bons titulaires chargés sans modèle de secours. Cinq expressions vérifiées pour chacun. Les 17 816 couleurs de sommet examinées sont dans la plage attendue. Aucune dérive d'orientation sur les 976 mesures du cou sur modèles et clones.
- Trente-deux combinaisons extrêmes des commandes de joue, de mâchoire et de cou contrôlées sur le maillage. Écart maximal de largeur de 2,35 % ou moins entre les deux niveaux de détail dans ces essais. Le changement de largeur du cou reste indépendant du volume des joues.
- Deux onze ENC et WES construits successivement dans chaque version. 438 éléments de maillage dans les deux cas. Total hors détails des portraits inchangé à 202 556 triangles. Toutes couches comptées, 481 277 contre 481 269. Ces chiffres ne mesurent pas les performances sur mobile.
- Deux extraits lancés par Continuer puis Jouer, coup d'envoi à la souris puis retour par Pause et Retour. Seuls les choix initiaux des équipes et le statut du tutoriel étaient préparés dans la copie locale. Les quatre joueurs ont été vus dans la caméra de télévision puis avec une caméra de contrôle rapprochée. Les modèles détaillés ont pris le relais. Les mesures de largeur prises sur la construction finale correspondent aux comparatifs.
- Le premier relevé ENC–WES ne contenait que les phases de but et d'engagement. Il a été exclu des tests en jeu actif. Deux fenêtres valides de dix secondes ont ensuite été relevées, une par rencontre (ENC–WES et ENC–POR), avec jeu actif et interruptions. 2 553 images sur 22 joueurs, soit 56 166 contrôles sans rupture au seuil du test ni désaccord de visibilité du maillot et de la tête. Les journaux clients des deux essais finaux sont exempts d'erreur et d'avertissement.
- Vérification des copies de replay hors scène (22 rapprochées, 22 vignettes, 22 clignements et 110 poses), de l'éditeur et des contrôles de compatibilité des données. 3 566 recettes lues, 3 744 emplacements vérifiés. Compilation Luau, Selene, StyLua et deux constructions Rojo. Résultats détaillés dans `tests/results/studio-2.56.0.json`.

### Limites

Seuls les quatre portraits pilotes ont fait l'objet d'une comparaison visuelle. Les tests de données ne valident pas la ressemblance du catalogue. Extraits de matchs sur PC, sans test de match intégral, de lecture complète d'un replay, de téléphone physique ou de reconnexion à un serveur publié. Les clips sont muets. Les angles rapprochés de contrôle ne changent pas la caméra de jeu.

## Version 2.55.0 · Portraits de face · 19 décembre 2026

### Ce qui change

Les quatre joueurs pilotes gardent leur coiffure et leur identité. Le point bas du menton et l'angle sous l'oreille remontent séparément. La joue conserve du volume. Les normales sont recalculées sur une surface lissée. La réduction du grain dans la partie comprimée de la texture évite des stries le long du cou. Les premiers essais ont montré un bord de pigment rectangulaire, un lobe pointu, une marque à l'intérieur de la paupière et une bouche qui se pliait au milieu. Le dégradé, le relief de l'oreille, les paupières et l'ouverture des lèvres ont été repris avant la dernière série de captures.

| Joueur | Distance verticale yeux–menton par rapport à 2.54 | Largeur mesurée près des pommettes |
|---|---:|---:|
| Kaito Toriyama | −9,5 % | +0,3 % |
| Mario Montel | −8,2 % | +0,9 % |
| Vasco Torreira | −9,9 % | +3,0 % |
| Joe Barlow | −9,1 % | +1,4 % |

Le calcul compare les mêmes repères géométriques sur la tête au repos. Il utilise l'axe des yeux et le centre du neuvième anneau de la surface. Les chiffres mesurent le changement, sans établir de norme esthétique.

### Contrôles dans Roblox Studio sur PC

- Chargement des quatre titulaires dans le comparateur local. Version b55a350 à gauche, sources 2.55 à droite. Inspection de 16 paires de vues sous le même éclairage, puis rotation et expressions sur 22 secondes. Le modèle garde un aspect stylisé, surtout autour de la bouche et des yeux en très gros plan.
- `studio-portrait-proportions` passe les cinq expressions sur les quatre visages. Vérification du sens des rangées de lèvres sur 29 colonnes internes, de l'ouverture centrale et de l'accord des os entre peau et intérieur de la bouche. Les calculs contrôlent la déformation verticale. Ils ne prouvent pas l'absence de toute intersection en 3D.
- `studio-profile-seams` passe aux deux niveaux de détail. Aucun décalage d'orientation détecté sur les 976 mesures des joueurs et des clones. Le joueur témoin conserve son cou habituel. Dans `studio-portrait-replay`, 22 vignettes, 22 copies de premier plan, 22 clignements et 110 poses ont été vérifiés hors scène.
- Deux extraits lancés depuis Continuer puis Jouer. Les copies locales de contrôle avaient une introduction déjà validée et les équipes présélectionnées. Real Encinar contre Westmere City puis contre POR, coup d'envoi à la souris. Les quatre identités ont été retrouvées sur le terrain. Le passage entre le modèle distant et détaillé a été contrôlé par rapprochement de la caméra d'inspection. Retour au menu par Pause puis Retour après les deux essais.
- `studio-neck-live` a validé trois fenêtres de dix secondes à 22 joueurs, dont une passant du coup d'envoi au jeu actif. 1 162, 1 123 puis 1 303 images, soit 78 936 contrôles individuels sans rupture au seuil du test ni divergence de visibilité entre tête et maillot. Le premier relevé ENC–POR a échoué avec « Match incomplet ». Le motif exact n'était pas enregistré. Ce relevé est exclu. Les deux reprises du test ont réussi et le message d'échec indique maintenant les phases et compteurs. Aucune erreur ni alerte relevée dans les historiques clients finaux.
- Pour ENC–WES, construction successive des mêmes 22 joueurs dans les deux versions sans volume de secours. La somme des triangles hors couches de portrait reste à 202 556. Toutes couches comptées, elle passe de 476 525 à 481 269. Ces comptes ne mesurent ni le nombre d'images par seconde ni la consommation sur téléphone.
- Contrôles de compatibilité de l'éditeur et des données réussis. 420 pas sur 20 paires de formes, 200 entrées rejetées, 3 566 recettes lues, contrôle des correspondances sur 3 744 emplacements dont 309 génériques, annulation et rétablissement vérifiés. Compilation Luau, Selene, StyLua et deux constructions Rojo. Mesures dans `tests/results/studio-2.55.0.json`.

### Portée

Les deux rencontres sont des extraits. Aucun match entier ni ralenti complet, appareil mobile physique, reconnexion à un serveur publié ou examen visuel exhaustif du catalogue lors de cette passe. Les caméras comparatives et de contrôle ne font pas partie du jeu livré. Les deux vidéos sont muettes.

## Version 2.54.0 · Profils, nuques et dégradés · 19 décembre 2026

### Observations et corrections

Le premier essai amincissait excessivement le menton. La tête et le cou continuaient à se couper sous l'oreille. Cet essai a été rejeté. Une surface unique descend maintenant jusqu'au col. Les essais suivants ont révélé un pli horizontal, des tempes en relief et une démarcation dans les cheveux courts. Les côtés de la mâchoire et l'arrière du crâne suivent maintenant des courbes distinctes. Le dégradé est dessiné sur la peau. Les petites boucles en volume de Montel sont limitées au sommet. Le mode Visage nu masque aussi le dégradé.

### Vérifications locales dans Roblox Studio sur PC

- Témoin c5f4a02 et nouveaux modèles côte à côte dans les mêmes poses. Inspection des quatre profils de face, de côté et de trois quarts arrière. Clip en rotation avec inclinaison de la tête, posture d'attente et expression d'effort. Les vues rapprochées de contrôle utilisent une caméra temporaire. Une première caméra d'essai placée après le choix du niveau de détail montrait la tête distante. L'ordre a été corrigé pour les prises livrées.
- `studio-profile-seams` vérifie les arêtes des anneaux du col au crâne, les normales et l'ordre des sections. Pour chaque joueur, 61 poses avec rotation et inclinaison, deux niveaux de détail, modèle et copie. Aucun écart supérieur à 0,001 radian sur les 976 contrôles d'orientation du raccord. Le joueur témoin hors sélection conserve son cou habituel.
- Galerie séparée, recherche des quatre fiches, visage nu, restauration, coupe suivante, modification de la mâchoire et réinitialisation. Les quatre joueurs retrouvent leur état initial. Au minimum, au réglage de départ et au maximum, la largeur mesurée sur les sommets de chaque mâchoire augmente dans cet ordre. Après correction de l'éditeur, comparaison des 36 496 sommets des surfaces peau et cheveux par défaut entre les deux constructions d'essai, sur les deux niveaux de détail. Positions, normales, couleurs, articulations et poids identiques.
- `studio-portrait-bindings` retrouve les quatre titulaires attendus. `studio-relief` contrôle 420 pas sur 20 paires et rejette 200 entrées incorrectes. Les clefs de 3 566 fiches se construisent. Le test de construction des deux onze par défaut relève 440 maillages sans secours. Les nombres de triangles des cheveux détaillés vont de 2 340 à 17 058 sur les quatre cas. La coupe torsadée est la plus coûteuse, avec 1 342 triangles en plan large.
- Match rapide dans deux copies locales avec introduction déjà validée et équipes présélectionnées. Continuer, lancement, engagement, suivi des joueurs, pause et retour au menu. Les trois profils de Real Encinar contre Westmere City, puis celui de Torreira contre Encinar, ont été observés en match. Sur 8 secondes de suivi de Montel, 820 images sur 820 utilisent le visage détaillé. Un adversaire passe brièvement au premier plan.
- `studio-neck-live`, deux périodes de 10 secondes. ENC–WES, 995 images et 21 890 contrôles, dont une phase de but. ENC–POR, 504 images et 11 088 contrôles, dont une remise en jeu. Aucune séparation au-delà du seuil de 0,15 stud entre les attaches de tête et de torse. Maximum mesuré inférieur à 0,000117 stud. Aucun décalage entre les états de visibilité de la tête et du maillot. Aucun avertissement ou erreur dans les relevés client finaux. Données dans `tests/results/studio-2.54.0.json`.

### Limites

Ces relevés portent sur des séquences de jeu et des poses préparées, sans match entier, validation sur téléphone, partie publiée ou essai de toutes les retouches combinées. Le contrôle de l'attache ne mesure pas tous les contacts entre la peau et les vêtements. Les tresses présentent encore des reflets marqués en gros plan. Les quatre visages restent des interprétations stylisées avec leurs noms fictifs. Aucun déploiement sur les autres fiches.

## Version 2.53.0 · Portraits et maillots · 19 décembre 2026

### Contrôles dans Roblox Studio sur PC

- Les cinq modules visuels de la copie de comparaison correspondent aux sources de la construction. Le témoin local provient de la révision `a32c3e6`. Les données brutes sont dans `tests/results/studio-2.53.0.json`. Le jeu livré ne contient ni le témoin ni la caméra de contrôle.
- Comparaison côte à côte de quatre titulaires, de joueurs supplémentaires, d’un gardien et d’une fiche personnalisée. Les deux côtés utilisent la même pose. Vérification du regard, de l’ouverture des lèvres, des boucles, des mèches, du col, des épaules, des bandes, du flocage et de la manche par-dessus la couche longue. Les animations du comparatif utilisent la posture d’attente et les expressions du jeu.
- Corrections après observation des premiers essais. Une influence de paupière pouvait dépasser 1 et empêcher la création du visage. Le calcul est borné et `studio-relief` contrôle les influences des sommets. Le motif d’épaule crénelé et les bandes sur les écussons ont été retirés. Une sous-manche ressortait sur le gardien. Le patron tient désormais compte de la couche longue. Une caméra de contrôle placée après le choix du niveau de détail montrait le visage distant en gros plan. La prise a été refaite avant ce choix, sans changer la caméra du jeu.
- `studio-portrait-bindings` retrouve les quatre titulaires et leurs coupes dans les compositions. `studio-relief` vérifie 420 valeurs, 20 paires de géométries, 200 entrées rejetées et la lecture de 3 566 fiches. `studio-hair-coverage` a construit les 120 coiffures avec leur variante lointaine et leur matériau, sans modèle de secours. Maximum de 10 958 triangles en gros plan et de 2 278 à distance pour la coiffure seule.
- `studio-design` a vérifié 12 profils, 12 tenues, 600 poses et 3 600 raccords, y compris les morphologies extrêmes. `studio-jersey-charts` a contrôlé 33 222 positions de texture et 35 zones unies sur sept motifs. `studio-kit-wind` a testé le mouvement de l’ourlet et son retour au repos.
- Copie de match séparée avec introduction déjà validée pour le profil de test. Continuer, Carrière joueur, personnalisation, génération aléatoire, modification du regard, rotation, étirement et annulation. Puis Match rapide, lancement, engagement, suivi en direct, pause et retour au menu. Les 22 joueurs et trois arbitres portaient leur tenue, avec 497 maillages et 25 impressions chargés. Aucun avertissement ou erreur dans les relevés de la console client du parcours final.
- Sur 10 secondes de match, 878 images et 19 316 contrôles des 22 joueurs. Aucun décrochage au-delà du seuil de 0,15 stud ni différence de visibilité entre tête et maillot. Écart maximal du cou de 0,000113 stud arrondi vers le haut. En suivant H11 avec une caméra de contrôle, 409 images en mouvement sur 414, décalage d’orientation des quatre attaches de manches et de short au 95e centile de 0,040°. Sur les copies de replay hors scène, 22 modèles plein écran, 22 incrustés, 110 expressions et 22 clignements contrôlés.

### Coût et limites

Les deux onze fixes de `studio-squad-cost` totalisent 457 391 triangles toutes couches comprises contre 491 720 auparavant, soit environ 7 % de moins. En vue large les deux versions restent à 201 294. Le premier essai séquentiel avec témoin a pris 7,04 s pour la 2.52 et 8,78 s pour la 2.53. Ces durées incluent les attentes de création de chaque joueur. Le test neuf sans témoin a pris 7,09 s pour la 2.53. Sur trois passages avec caches chauds et ordre alterné par joueur, les cumuls avec attentes vont de 3,24 à 3,92 s pour la 2.52 et de 3,30 à 3,55 s pour la 2.53. Ce banc ne mesure pas la durée de lancement d’un match et ne prouve aucun gain au chargement.

En jeu réel, échantillon de six secondes en caméra normale sans enregistrement, 113,5 images/s en moyenne et temps d’image de 11,0 ms au 95e centile, 20,7 ms au 99e. Pas de comparaison FPS à matériel constant avec une autre version. Pas d’essai sur téléphone physique, de partie entière, de reconnexion ni de lecture complète d’un replay dans cette passe. Les contrôles de géométrie ne certifient pas chaque pixel de chaque combinaison. Les portraits restent stylisés. Certaines mèches, les contours de barbe et les expressions restent perfectibles de très près.

Le dossier local `build/PLEIN-AXE-Captures` contient 17 images et trois vidéos muettes de Studio. Ouvrir `A-LIRE.html` après extraction. La galerie indépendante est une construction de consultation.

## Version 2.52.0 · Continuité des joueurs, portraits et commandes · 18 décembre 2026

### Ce que j’ai testé dans Roblox Studio

Essais locaux de Match rapide dans des copies Rojo. Profil de test déjà initié, entrée par Continuer puis Lancer le match. La copie de contrôle utilise `studio-replay-shot` pour reproduire des tirs sur le poteau et dans le but. Le moteur traite les contacts et les décisions. La trajectoire est imposée après la frappe, les buts ne sont donc pas des buts obtenus en jouant librement. Le jeu et la galerie livrés sont reconstruits sans ce dispositif.

- **Tête isolée.** Sur le témoin 5120af3, 715 observations sur 2 159 dans le champ avaient une couche de tête active sur un acteur masqué. Après correction, quatre ralentis complets totalisent 1 663 images, dont un essai au format iPhone. Sur 9 607 observations dans le champ, aucune fuite de couche et aucun masque résiduel. Une observation correspond à un personnage sur une image, arbitres inclus. Le test vérifie les transparences et la projection, sans reconnaissance d’image.
- **Raccords.** Avant correction, 89 écarts supérieurs à 0,15 stud entre la nuque et le torse, tous hors champ, maximum 0,958. Après correction, deux fenêtres de dix secondes à 22 joueurs donnent 27 412 et 40 920 observations, dont des phases de jeu, de but et de six mètres. Aucun écart au-dessus du seuil, maximum 0,000113 stud. Sur un autre ralenti, 407 raccords contrôlés sur 310 images, dérive maximale 0,000070 stud. Le ballon est dans le champ sur les 310 images. 163 os ont changé de pose, dont neuf ourlets.
- **Lecture et retour.** Ralenti plein écran de but, incrustation après poteau, passage de célébration et passage du ralenti en cliquant sur Passer. Dans ce dernier cas, après 420 ms, plein écran fermé, pause disponible et zéro pièce des footballeurs masquée localement. Retour par Pause puis Retour au menu. Le test de l’accueil a d’abord accepté une page dont le parent était masqué. Il exige désormais le menu visible. Essai négatif volontaire en match avec le message « Accueil requis », puis réussite après retour.
- **Portraits.** Les quatre modèles se chargent par la composition ordinaire en 4-3-3 sans surcharge d’aperçu. Vérification des codes ENC 11 et 10, POR 9 et WES 10, des identifiants et des coupes 99, 57, 34 et 106. Vues de contrôle de face et de trois quarts, caméra et éclairage temporaires, mêmes réglages pour le témoin et le comparatif. Le contrôle numérique des 120 coupes vérifie la génération des deux résolutions et la liaison des matériaux. Il ne valide pas visuellement chaque coupe. Test de 22 doublures de chaque type, 110 expressions et 22 clignements. Sur une copie de travail, la réédition de la mâchoire a conservé les teintes hexadécimales.
- **Atelier.** 20 paramètres de relief, 420 valeurs, 200 entrées incorrectes refusées, 3 566 fiches parcourues. 12 configurations avec tenue, 600 poses et 3 600 raccords de coudes, genoux et chevilles, erreur maximale inférieure à 0,000001 stud. En interface, modification de la forme du visage, vue de profil et application au brouillon de carrière.
- **Navigation.** Souris, flèches, Entrée et retour au clavier. Au basculement clavier vers tactile, un ancien focus recréait l’avertissement de sélection invalide. Après correction, répétition sur deux téléphones simulés puis retour au PC sans cet avertissement. Accueil testé à 2 531 × 1 124, 749 × 388, 388 × 762, 705 × 338 et 359 × 718. Six rubriques, une seule sélection, libellés ajustés, aucun chevauchement détecté entre rubriques, lancement et configuration. Clics de contrôle sur les six rubriques en simulation, changement d’orientation dans l’atelier, reprise, passe et pause.

### Performances mesurées

Mesures client sans enregistrement vidéo pendant les chronométrages. Les séries « retouch » et « finalB » ont le même code de match, avec des retouches de cadrage et de focus du menu. Les scènes du match continuent à évoluer après la reprise. Ces mesures locales ne sont pas un benchmark reproductible sur d’autres PC.

| Mesure | 2.51 | 2.52 |
|---|---:|---:|
| Triangles visibles en plan large, deux onze fixes | 214 242 | 201 294 (−6,0 %) |
| Triangles des deux niveaux de détail réunis | 501 155 | 491 720 |
| Médiane des triangles d’ombres en match, première série comparable | 1 041 549 | 817 169 |
| CPU / GPU médians, même série (ms) | 4,75 / 5,44 | 4,86 / 5,06 |
| Images/s sur six secondes en jeu actif | 132,7 | 133,2 puis 154,5 |
| Temps d’image au 95e centile en jeu actif (ms) | 8,99 | 8,76 puis 7,91 |
| But, 95e centile en plan large (ms) | 15,18 et 14,91 | 14,88, 15,71, 12,98 et 13,93 |
| But, maximum des dix premières images de retour (ms) | 19,10 et 22,80 | 18,26, 20,32, 17,47 et 20,19 |

Les quatre mesures finales de lecture de but n’ont aucune image au-dessus de 33 ms. Poteau en incrustation, 158 images, 95e centile de 21,28 ms. Les essais intermédiaires en charge ont atteint 72,3 ms pendant la lecture et 52,4 ms au retour. La fermeture d’instances de Studio et les variations de mémoire influencent les comparaisons. Les échantillons MicroProfiler sont courts et le coût cumulé des marqueurs de mouvement client et serveur est passé de 1,38 à 1,65 ms par image sur la première comparaison. Pas de conclusion de gain CPU général, de baisse garantie de mémoire ou de stabilité permanente à 60 images/s. La dernière mesure « finalB » inclut un six mètres.

### Limites

Les portraits restent stylisés. Seules quatre fiches ont reçu une direction individuelle sur cette passe. Les autres profitent de la géométrie commune. Les mèches, les expressions et les marquages des tenues gardent des limites de détail en très gros plan. Les contrôles géométriques ne prouvent pas l’absence de toute intersection. Aucun téléphone physique, manette réelle, match entier, test de persistance en ligne ou parcours multijoueur pendant cette passe. Les simulateurs tournent sur le PC. Pas d’ouverture de packs ni de publication publique.

Les quatre clips muets et les captures de contrôle sont dans le dossier local d’envoi. Mesures complètes dans `tests/results/studio-2.52.0.json`. Les scripts `studio-neck-live`, `studio-replay-layers`, `studio-portrait-bindings` et `studio-menu-dock` sont destinés au client de Studio. Compilation Luau, Selene et formatage contrôlés sur les fichiers Luau modifiés.

## Version 2.51.0 · Relief des visages, silhouettes et tenues · 18 décembre 2026

### Ce qui change

- Les pommettes, les tempes, l’angle de la mâchoire et le menton se règlent séparément. Les paupières suivent le relief du visage et recouvrent l’iris au clignement. La ligne des lèvres, les commissures, les sourcils et le nez ont été remodelés. Les coiffures ont des mèches en relief, deux matières partagées et un raccord de nuque revu.
- Carrière joueur → Personnaliser le joueur → Visage, Regard, Profil ou Contours → Détails du visage. Ces quatre pages ajoutent vingt réglages. Le bouton reste accessible au-dessus du défilement sur petit écran. Anatomie et Tenue proposent chacune cinq réglages supplémentaires. Les nouveaux réglages visuels ne confèrent pas de bonus sportif.
- Les portraits existants fournissent les paramètres initiaux. Les traits manquants sont déduits des réglages existants. Cette version ne repose sur aucune nouvelle numérisation de visages.

### Parcours observé dans Roblox Studio sur PC

- Parcours local avec l’introduction déjà validée dans la copie de contrôle, comme pour un joueur de retour. Création de Malo Arven, n° 18, depuis le menu. Modification des quatre pages de détails, de l’anatomie et de la tenue, puis de la largeur de l’arête du nez dans la vue iPhone. Les copies distribuées conservent l’introduction normale.
- Match de carrière suivi du début à la fin, avec des phases jouées et d’autres observées. Défaite 0–3, gain de 105 XP, reprise en journée 2. Le réglage à 70 est revenu dans l’atelier. Les dimensions contrôlées du visage, de la couche d’expression, de la coiffure, du cou et du maillot sont restées identiques entre fiche, match et retour.
- Sur le joueur H07, 720 mesures de raccords sur 120 images en déplacement, écart maximal de 0,000064 stud. Sur 501 images, 95 % des écarts aux pivots des manches et du short restent sous 0,049°. Les ourlets ont un mouvement propre. Une mesure de pivot ne permet pas de déceler toutes les traversées de tissu.
- Retour au menu, puis lancement du match rapide et premières actions. Les 22 joueurs ont chargé avec 22 formes de visage, 16 coupes, 44 textures de tête et de cheveux, 22 maillots imprimés et quatre gants. Test séparé de l’engagement court, de deux frappes en première intention et de quatre annulations. Le match rapide n’a pas été joué intégralement.
- Captures de plusieurs joueurs, de face, de profil et de dos. Les vues sur fond uni et les caméras rapprochées de suivi servent au contrôle. Les clips de match en plan large conservent la caméra du jeu. Contrôle du replay sur 22 copies en plein écran et 22 en incrustation, 110 états d’expression et 22 clignements.

### Essais reproductibles

- `studio-relief` a comparé les sommets aux extrêmes de chacun des vingt réglages. Les 420 valeurs ont passé l’aller-retour de sauvegarde. 200 chaînes invalides ont été rejetées. Les 3 566 fiches de portrait ont été parcourues. `studio-portraits` a construit les 144 premières en galerie sans échec, avec 144 géométries et 33 coupes. Retouche du dessin de la lèvre exportée sur une copie de contrôle.
- `studio-hair-coverage` a construit les 120 coupes aux deux niveaux de détail et vérifié les textures de couleur et de rugosité. 27 utilisent la matière bouclée. Maximum de 11 166 triangles de cheveux de près et 3 318 en plan large.
- `studio-anatomy`, `studio-tailoring` et `studio-design` ont couvert 3 744 places d’effectif dont 309 sans portrait attribué, 105 valeurs anatomiques, 324 combinaisons de tenue encodées, six vérifications de taille et 3 600 raccords sur 600 poses de douze modèles.
- Annuler, rétablir et réinitialiser une zone vérifiés. `studio-profiles` a restauré en mémoire une fiche de format 4, sa tenue, ses réglages et sa progression sur un profil local distinct. Lecture des formats précédents et protection des conflits contrôlées. La persistance sur un serveur Roblox après déconnexion réelle reste à vérifier.
- Compilation Luau, Selene et vérification StyLua des sources Luau modifiées réussies. Les essais ponctuels de coordonnées du simulateur ont nécessité de tenir compte des marges de l’écran dans le pilote de test. L’accès refusé à une API de diagnostic concernait ce pilote. Aucun contournement ajouté au jeu.

### Charge et limites

Deux onze fixes en 4-3-3, même tenue, même test `studio-squad-cost`, 440 pièces maillées et aucun volume de secours. La référence 2.50 est la révision `021f664`.

| Géométrie des joueurs | 2.50 | 2.51 | Variation |
|---|---:|---:|---:|
| Triangles des deux niveaux réunis | 574 602 | 501 155 | −12,8 % |
| Triangles des couches actives en plan large | 263 418 | 214 242 | −18,7 % |

Deux échantillons de six secondes en carrière sur PC à 2 531 × 1 124 avec 22 joueurs ont donné 128,7 et 125,3 images/s. Le 95e centile du temps entre images est de 9,79 et 9,63 ms. Les pics atteignent 28,14 et 30,10 ms. Ces mesures brèves ne démontrent ni un gain de fréquence par rapport à la 2.50 ni une stabilité sur toute la rencontre.

Les vues iPhone 13 (749 × 388) et Galaxy A06 (705 × 338) ont tourné dans le simulateur de Studio sur le même PC. Leurs temps au 95e centile de 14,72 et 7,53 ms correspondent à des scènes différentes, dont une séquence de but. L’ergonomie et la lisibilité ont été contrôlées à ces dimensions. Les performances thermiques, la mémoire et la fluidité sur téléphone physique restent à mesurer.

La vérification visuelle porte sur un échantillon. Certaines racines, boucles et limites de barbe gardent des arêtes nettes en très gros plan. Les yeux et la bouche restent stylisés. Aucune validation individuelle des 3 566 portraits ni de toutes les associations de réglages.

Résultats détaillés dans [les mesures Studio](tests/results/studio-2.51.0.json).

## Version 2.50.0 · Portraits et atelier · 18 décembre 2026

### Couverture

Le lot local le plus récent contient 4 056 images distinctes. Les 3 899 identifiants sont conservés tels quels pour 144 équipes et 4 115 inscriptions, dont 216 doubles. Joueurs.json fait foi pour les images disponibles. J1281422 dispose désormais de deux fichiers. J370846 conserve son apparence en club et en sélection. J707447 et S047-23 restent deux personnes distinctes.

| État exclusif des identités | Nombre |
|---|---:|
| Modèle issu des repères, en effectif | 3 173 |
| Modèle issu des repères, uniquement en galerie | 335 |
| Études provisoires, dont 52 en effectif et 6 en galerie seule | 58 |
| Sans image locale, aucune reconstruction attribuée | 333 |
| **Total** | **3 899** |

Les 3 566 modèles sont des maillages générés dans Roblox à partir de paramètres individuels, avec une topologie commune. Cela représente 3 225 joueurs présents dans un effectif et 341 consultables uniquement dans la galerie. L’effectif jouable reste plafonné à 26 par équipe pour conserver les compositions et les sauvegardes. Une inscription du tableau est une correspondance proposée, sans renommer le joueur fictif. **3 435** inscriptions reçoivent le portrait, **241** correspondent à un joueur standard et **439** restent hors des 26. Total de 4 115. Les 3 744 emplacements du jeu comprennent aussi 68 places sans inscription correspondante, soit 309 apparences standard au total.

### Sources et qualité visuelle

- Contrôle par fichier de la somme SHA-256, du décodage, des dimensions et de l’identifiant. 3 963 images avec repères, dont 3 779 angles estimés de face, 181 trois-quarts et seulement 3 profils. Les 93 autres restent signalées. La détection ne garantit ni l’identité ni la précision anatomique. 3 132 joueurs ont une seule photo. Les hauteurs tirées de 1 115 correspondances univoques de Wikidata sont limitées à la plage du modèle. La collecte complémentaire a été interrompue par des réponses HTTP 429. Les autres hauteurs restent neutres ou artistiques, sans mensurations supposées exactes.
- Inspection visuelle individuelle des 19 photos des six témoins et des 58 études difficiles. Les autres images ont été analysées par traitement automatisé. Les vues manquantes, les peaux, les coupes, les corps et les profils demandent encore un contrôle artistique par personne. Aucun total de ressemblances certifiées.
- Recherche des 333 identifiants de Sans-photo.csv par correspondance Wikidata, puis par noms et clubs, d’abord par groupes, avec relances sur les absences. 23 entités Wikidata, une image P18 à vérifier. Au total, 314 fiches ont des liens candidats, 19 restent sans lien individuel. Aucune nouvelle photo validée ou intégrée. Pas de vidéo externe visionnée pour authentifier une personne. Les données privées restent dans build/Atelier250/Suivi.html, Suivi.csv, Manquants.csv, Images.csv et Affectations.csv.
- 120 entrées de coiffure dont 80 utilisées par les profils. Contrôle des 15 planches de huit coupes de face, de profil et de dos dans Studio. Variantes proches, notamment les contours courts. Les 120 entrées ne valent pas 120 silhouettes démontrées différentes. La hauteur est réglable. Les racines, pointes et longueurs ne sont pas toutes réglables indépendamment.
- Comparaison des mêmes trois coéquipiers dans deux constructions locales à cadrage et éclairage fixes. Tests supplémentaires avec le marquage retiré et les cheveux et la barbe masqués dans une scène de contrôle. Teintes trop saturées atténuées, volumes des études retravaillés et sept retouches individuelles conservées. Environnements de contrôle et caméra rapprochée réservés aux essais.

### Contrôles dans Roblox Studio sur PC

1. Première construction exhaustive de 3 566 modèles sans échec, mais deux paires partageaient leur forme principale. Après correction, seconde construction de 3 566 modèles en 747,6 s, sans échec, 3 566 clés de forme. Les 1 168 profils touchés par les dernières corrections et tailles ont été reconstruits à part, sans échec. Pas de volume de secours. Plafond observé de 33 662 triangles par modèle de galerie. Le contrôle automatique de proximité exclut pilosité et couleurs. Les différences de paramètres ne démontrent pas la qualité de chaque ressemblance.
2. Galerie en mode Play, recherche par nom fictif, identifiant et équipe, double inscription, entrée sans modèle, réserve, rotation, masquage, correction, annulation et rétablissement. Code de retouche exporté. Écriture locale par le script de retouche, rejet d’une coupe 121. L’export demande encore un copier-coller local.
3. En Carrière joueur, le bas des boutons était coupé. Espacements corrigés et nouveau test de la page Coupes réussi à 2 531 × 1 124. Cinq miniatures 3D visibles, filtres, masquage, face, profil, dos et comparaison. Nez, mâchoire, épaules et hauteur modifiés. Annulation de la dernière modification seule puis rétablissement. Test d’isolation sur deux personnages partageant la coupe 120. Le premier passe de 0,400 à 0,430 unité de hauteur de cheveux, sans modification du second.
4. Création de Malo Arven et début de sa première journée. Mesures identiques dans le vestiaire et sur H07 pour la tête et la coiffure 71. Tests du serveur sur stockage en mémoire pour anciens profils, nouveau format, 154 XP, équipement, conflits et bornes. Aucun essai de reconnexion sur serveur publié, aucun test sur téléphone ou console.
5. Match rapide lancé depuis le menu local avec tutoriel déjà validé uniquement dans la copie de test. 22 joueurs, 22 formes, 16 coupes, 440 MeshParts, 286 moteurs, 242 os faciaux, 44 textures de tête, 22 maillots, quatre gants. Écart maximal mesuré aux articulations de 0,023 unité. Le contrôle des raccords de H11 exige un gros plan, il a été repris avec une caméra de suivi temporaire. 413 images, 2 065 mesures, erreur au 95e centile de 0,028° sur les pivots des manches et du short. Vérification des copies de replay sur les 22 joueurs dans les deux formats et de 110 expressions. Aucun match entier ni toutes les interactions pied-ballon rejoués pour cette livraison.
6. Compilation Luau et analyse Selene des modules modifiés et des tables générées. Consultation de la console. Trois vidéos locales contrôlées par échantillonnage, archives contrôlées avant remplacement.

### Performances

Ryzen 5 5500, RTX 5050, 16 Go, Roblox Studio local, Vesper Rive contre Forge d’Onyx. Temps entre la validation et les 22 tenues prêtes, puis six secondes d’attente et six secondes mesurées, sans capture vidéo pendant la mesure. Mémoire totale retournée par Studio en fin d’échantillon. Les répétitions ne sont pas isolées des autres activités de Studio.

| Version | Chargement | Images/s | Médiane | 95e centile | Mémoire totale |
|---|---:|---:|---:|---:|---:|
| 2.49 essai 1 | 4,53 s | 141,5 | 7,06 ms | 8,36 ms | 8 031 Mo |
| 2.50 essai 1 | 5,55 s | 140,1 | 6,91 ms | 8,95 ms | 9 842 Mo |
| 2.49 essai 2 | 6,06 s | 100,5 | 9,48 ms | 13,37 ms | 2 788 Mo |
| 2.50 essai 2 | 5,76 s | 113,6 | 8,13 ms | 15,03 ms | 5 067 Mo |

Le premier chargement a pris environ une seconde de plus sur le premier essai. Les écarts de mémoire et du 95e centile justifient un profilage isolé. Ces essais ne démontrent aucun gain de performance. Mesures brutes dans [le relevé Studio](tests/results/studio-2.50.0.json).

## Version 2.49.0 · Portraits des effectifs · 18 décembre 2026

**Périmètre** — 128 références documentaires et autant de combinaisons originales de paramètres anatomiques. Les 125 joueurs en effectif se répartissent entre Vesper Rive (26), Forge d’Onyx (26), Marée Boréale (26), Aube Solaire (25), AS Lormontel (12), Élan de Brivey (2) et Union Salines (8). Les trois études supplémentaires de la deuxième série sont consultables en galerie. Les noms de jeu et les effectifs restent inchangés.

**Construction** — Rojo a produit les deux places locales. Compilation et analyse Selene des onze fichiers Luau modifiés ou ajoutés sans erreur ni avertissement. Les empreintes SHA-256 et relevés Studio sont dans `tests/results/studio-2.49.0.json`.

**Observations et corrections**

- Le cadrage identique de Sami Kerval, Aymen Rocherac et Ilan Dumes avant et après montre les changements de proportions, d’implantation, de mâchoire et de pilosité. Le col a reçu un revers intérieur. La barbe suit maintenant le dessous du menton. La coupe courte est travaillée en mèches.
- Un premier essai de matériau masquait les couleurs des yeux. Le matériau mat est maintenant réservé à la peau et aux cheveux. La finition du cou et des membres est appliquée pendant leur construction pour éviter les erreurs de comparaison de couleur. Contrôle du visage, du profil, de plusieurs groupes et de la tenue du gardien dans Studio.

**Essais dans Studio**

- Galerie en Play, deux parcours automatisés des 128 modèles. Vérifications du chargement des maillages, de la présence des textures et des cartes de rugosité du cou, du visage et des cheveux, des variantes de barbe et de coiffure et de l’absence de volumes de secours. 128 combinaisons distinctes, 16 coupes, au maximum 29 921 triangles par joueur en galerie, aucun maillage au-delà de 20 000 triangles. Essais de rotation à la souris, zoom, navigation rapide et boucle du premier au dernier portrait.
- Contrôle en mémoire d’un transfert du joueur 203 au club 1 et du remplacement d’un attaquant par une fiche personnalisée de carrière. Le premier conserve son portrait. La seconde garde son code de création et sa coiffure sans reprendre le portrait du titulaire.
- Match rapide dans Studio via le menu, sur une copie de test où le tutoriel était marqué terminé. Le jeu livré conserve son introduction. Entrée, coup d’envoi, jeu courant puis présentation d’un but. Identifiants 101 à 111 et 201 à 211 reçus, bonnes coiffures et tenues chargées. Le contrôle des deux images compte 22 joueurs, 443 MeshParts, 286 articulations motorisées, 242 os du visage, 22 maillots imprimés, 44 textures de tête, quatre gants et zéro volume de secours. En plan large, 22 têtes simplifiées. Au but, cinq détaillées et 17 simplifiées. Écart maximal mesuré de 0,0323 stud en arrondissant au supérieur, sous le seuil du test de 0,15. Aucune erreur remontée par la console lors des contrôles.

**Limites** — Le contrôle des 128 chargements est automatisé. Inspection visuelle d’un échantillon, sans comparaison manuelle de chaque angle pour chaque joueur. Pas de mesure comparative des FPS, de test sur téléphone ou de reconnexion aux sauvegardes publiées. Le match a servi à vérifier le rendu, sans validation d’une rencontre complète. Les modèles restent stylisés. Les captures, la comparaison et les deux extraits Studio sont dans `build/PLEIN-AXE-Captures`.

## Version 2.48.0 · Clubs et bureau du manager · 13 décembre 2026

**Version locale**. Place Rojo construite depuis default.project.json. Empreinte SHA-256 EE75745603A6E2BAD817DAC41C30C4ECE5AF20F1F0AC31AC15B0B88037A070FB. Relevés dans tests/results/studio-2.48.0.json. Galerie, images et clips dans build/PLEIN-AXE-Captures.

**Parcours en mode Play de Studio**

- Après l’introduction obligatoire, ouverture de Match rapide et de la Coupe des nations. Le passage de France vers les États-Unis par la flèche précédente reste dans les sélections. Trois pas vers la gauche donnent Sénégal – Japon en huitième de finale. La carrière joueur montre le club, la tenue et le blason après changement de pays. Aucune carrière joueur réelle n’a été écrasée.
- Sélection d’un autre pays, passage entre les deux divisions puis choix de Saint-Louis Pont au Sénégal. Ouverture des filtres de recrutement, annulation d’une première offre, comparaison et validation du jeune Felix Freimann contre Lamine Diop. Le budget passe de 29,0 M€ à 5,7 M€ après un coût total de 23,3 M€. L’écran montre le gain d’accélération de 58 à 83 et la perte en puissance de frappe de 83 à 79. Le titulaire n° 10 est présent en composition. Les deux Gassama et les deux Thioune se distinguent par leurs initiales.
- Simulation iPhone 13 en paysage, zone de jeu de 749 × 388. Ouverture avec clic virtuel, contrôle de 20 textes visibles dans le marché. Quatre étaient tronqués avant correction, aucun dans le cas revérifié. La taille physique et la prise en main au doigt restent à confirmer.
- Deux journées simulées dans le bureau, consultation du calendrier, du classement et du conseil contre Ziguinchor Forêt. Lancement de la troisième journée en Play. Le serveur relève 22 joueurs et identifie Felix Freimann, n° 10, club 115. La capture montre sa sélection pendant le jeu. Contrôle du kit de 25 acteurs avec les arbitres, 500 maillages et 25 éléments texturés. Retour au bureau via la pause, journée 3 toujours disponible. Pas de match complet manuel. Aucune erreur affichée dans la console MCP. Sur 240 images en match hors enregistrement, 55,2 images/s en moyenne, médiane 16,82 ms, 95e centile 28,05 ms et pointe à 38,22 ms avec plusieurs fenêtres de Studio. Cette mesure ponctuelle ne démontre aucun gain de performance.

**Vérifications automatisées**

- Studio, côté serveur. Les 128 clubs ont parcouru six journées manager simulées et six résultats de carrière joueur injectés. 272 tirages de coupe, 960 passages de tours avec victoire imposée, défaites et doubles résultats vérifiés. Les 3 328 joueurs de club alimentent 416 places en sélection. Le contrôle du marché à budget fixe accepte 1 382 échanges et refuse 1 920 demandes trop coûteuses. Relecture du profil de test, des échanges, du onze avec un jeune et du changement de saison. 319 contrôles de régression du moteur.
- Studio, côté client. Les 144 blasons sont distincts et décodés pour les menus et le marquage textile. Les 128 rapports et 9 984 combinaisons de club, numéro et filtre sont exercés. 9 981 ont une offre admissible, trois n’en ont pas. Comparaison au poste de buteur vérifiée sur l’échange réel et sur un cas construit pour écarter un gain de tacle hors sujet.
- Hors Studio. Compilation Luau, analyse Selene et vérification des différences Git. Trois simulations de match à trois difficultés, 319 situations ciblées, 16 contrôles de replay et six de présentation des tirs au but. Les simulations n’équivalent pas à des matchs joués à la main.

**Limites**. Test solo dans Studio avec périphériques simulés. Pas de test sur téléphone ou manette physiques, de reconnexion aux services publiés ni de test multijoueur. La relecture des sauvegardes est locale. Pas de promotion automatique entre divisions. Les échanges restent limités au même numéro et au même poste. Les profils et clubs sont originaux, sans données officielles. La planche des blasons est issue du générateur du jeu, les autres images et les vidéos viennent de Studio.

## Version 2.47.0 · Clubs et sélections · 13 décembre 2026

### Parcours observés dans Roblox Studio

- Place construit par Rojo et ouvert sans contournement de l’introduction. Tutoriel d’entrée terminé avec les commandes virtuelles PC, puis retour au menu. Fenêtre de jeu mesurée à 1919 × 1079 dans le simulateur 1080p. Captures encodées en 1920 × 1079. Treize images et trois extraits vidéo de Studio.
- Carrière manager en Angleterre. Création de Westmere City, échange au poste de milieu avec Vesper Rive. Aymen Rocherac remplace Ben Elford pour 23,2 M€. Fiche vérifiée dans Composition, première journée simulée, classement contrôlé, lancement de la deuxième journée à Vale Road. Le modèle H07 porte le nom de la recrue et les couleurs du club 9. Engagement joué, puis interruption volontaire et retour au menu. L’effectif de match rapide conserve Ben Elford.
- Match rapide. Consultation des jeunes, des notes de technique et du tirage de la Coupe des Comtés, puis du Trophée interclubs. Navigation jusqu’aux sélections. Quart de finale France – Japon joué en format une minute du coup d’envoi à la fin, commandes virtuelles ponctuelles, deux périodes, six mètres et reprises. Score final 0–2, élimination et retour au menu vérifiés. Ce résultat ne mesure pas l’équilibrage entre les équipes.
- En cours de développement sur la copie locale, quart interclubs Redmill Town – Minato Waves terminé 0–3, retour et élimination vérifiés. Inspection dans le simulateur iPhone 13 du choix des nations, de la carrière et du passage en composition à l’aide de la souris virtuelle. Aucun essai tactile sur téléphone physique ni à la manette. Le décalage d’entrée du simulateur a été mesuré dans l’outil de test, sans décalage ajouté au jeu.
- Sur la version finale, le contrôle des maillots en match a trouvé 22 joueurs et trois officiels, 499 maillages, 25 éléments textiles texturés et 527 liaisons. Une fenêtre de 240 images après l’enregistrement a donné 56,8 i/s en moyenne, médiane 16,74 ms, 95e centile 24,28 ms, maximum 33,82 ms. Cette mesure ponctuelle ne démontre ni gain de performance ni stabilité à 60 i/s sur d’autres machines.

### Tests des modules de production

- Studio, côté serveur. Les 319 contrôles de gameplay passent. Un tir rasant était capté au lieu d’être repoussé après introduction de la note de prise de balle. Trace sur 26 pas, plafonnement du seuil de prise sur les frappes rapides puis réussite du test d’origine. Les tests existants des deux carrières passent.
- studio-world vérifie les 1 040 fiches uniques, les 208 places en sélection, les 200 jeunes du centre de formation, les compositions avec gardien et jeune appelés, les prix et les notes. Les notes moyennes des titulaires varient de 65,5 à 88. Les profils extrêmes testés en conduite à pleine course parcourent 11,67 et 14,37 studs en une seconde. À puissance commandée de 82 %, la vitesse de sortie mesurée varie de 96,27 à 108,36 studs/s entre les deux profils de frappe extrêmes.
- Pour chaque club, six journées simulées en manager et six résultats injectés en carrière joueur, classement, adversaires et rechargement. Les 88 tableaux possibles ont été parcourus avec résultats imposés sur les tours du joueur, soit 240 transitions gagnantes et une élimination contrôlée par tableau. Ces tests de logique ne correspondent pas à 240 rencontres jouées.
- studio-market vérifie 1 014 propositions au FC Valmontis, dont 318 finançables et 696 refusées. Transfert retrouvé en saison 2, résultat final protégé contre une seconde validation sur les 48 équipes. studio-profiles vérifie le transfert, le budget, un jeune titulaire du club 39, l’équipement, les réglages, les XP et la gestion du conflit de sauvegarde sur un adaptateur local. Un échec initial venait du partage accidentel de la table des plans par le test. Après séparation des données de test, le rechargement passe. Aucune erreur de jeu observée ensuite dans la console.
- Hors Studio, Luau et Selene sur les fichiers modifiés, zéro erreur ou avertissement. Trois matchs de simulation complets avec le banc en ligne de commande. Les 319 scénarios, 27 situations d’IA, 17 de gardiens, 16 contrôles du tampon de replay et six de présentation des tirs au but passent.

### Limites

Les coupes rapides sont liées à la session. Les sélections sont constituées à partir des profils de base. Les divisions ne pratiquent pas de montée automatique. Le marché se limite à des échanges au même numéro et poste, avec indemnité et enveloppe de carrière. Les profils hors carrière ne vieillissent pas et leur forme est fixée au chargement du catalogue. Les 40 noms de stade s’appuient sur les quatre architectures de match. La reconnexion au service de données publié, un parcours intégral de coupe victorieuse à la manette et la revue visuelle de chaque combinaison de tenues restent à vérifier.

## Version 2.46.0 · Tenues et équipements · 13 décembre 2026

**Parcours vérifiés dans Studio**

- Introduction terminée par les commandes du jeu, puis menu, atelier et création d’une carrière. Essai des cinq rubriques d’équipement et des cinq tenues d’aperçu. Vérification des deux rangées d’onglets dans le simulateur iPhone 13. Match de carrière avec le joueur personnalisé, numéro 18. Contrôle du flocage, des deux gardiens, de 44 chaussures et des 22 ourlets. En match rapide, choix de la tenue alternative et vérification de la transmission du choix aux onze joueurs à domicile.
- 12 combinaisons de gabarits et d’accessoires, dont les bornes du créateur, cinq poses animées par combinaison, 600 poses et 3 600 mesures de raccords. Écart maximal de 0,00000072 stud aux pivots. En carrière, course commandée sur 38,22 studs et 720 contrôles sur 120 images, écart maximal de 0,000090 stud. Le premier relevé des manches et du short au coup d’envoi ne contenait pas assez de mouvement. Repris pendant le jeu, il mesure 183 images en mouvement avec un écart angulaire p95 de 0,040° aux quatre pivots. Les mesures portent sur les pivots squelettiques. Les images du tissu ont aussi été inspectées en gros plan.
- Contrôle isolé de l’ourlet sur un support de test dans Studio, avec vent imposé puis restauré, course, freinage, déplacement vertical, rotation et repositionnement. Le mouvement longitudinal passe de 0,0133 à 0,0062 stud lors du freinage. Aucun changement de météo du jeu.
- But à trajectoire préparée dans une copie locale du match rapide, célébration et vrai replay plein écran. 143 images, 409 liaisons, 20 maillots de joueurs et 8 ourlets animés mesurés. Dérive maximale des attaches de 0,0000822 stud. Après le ralenti, 25 modèles habillés et aucune copie persistante. Un second tir sert à comparer 52 échantillons, 2 416 transformations et l’interpolation du tissu. Écart maximal de l’ourlet de 0,00036 stud. Tampon de 1 949 312 octets, dont 39 576 pour les ourlets. Les contrôles de but utilisent une copie de travail avec le déclencheur de tests/studio-replay-shot.luau. La construction livrée ne le contient pas.
- 319 vérifications du banc serveur, 16 du tampon, profils historiques, rejet des valeurs invalides, restauration des accessoires, de la troisième tenue et de la progression. Ce dernier parcours utilise un stockage de test en mémoire. Compilation Luau, analyse Selene et vérification des différences Git.

**Corrections après observation**

Sur la copie qui passe l’introduction, la vérification d’un profil neuf a logiquement échoué. Elle a été relancée avec succès dans le jeu reconstruit sans cette dérogation. Un contrôle de nettoyage lancé pendant un ralenti a détecté ses doublures. Relancé après le retour au jeu, il a validé leur suppression. Retour au menu confirmé et console propre en fin de parcours.

Les premières captures révélaient des manches de compression et chaussettes marbrées par une texture de tissu sur les parties sans UV. Les surfaces correspondantes ont désormais un relief et des teintes par sommet. Le liseré contrasté d’une manche passait sous le bras. Les deux bandes suivent maintenant la face extérieure. Le maintien de tibia s’adapte à la longueur du mollet. Le code de sauvegarde du visage est inchangé.

**Mesures et limites**

Plan TV en carrière, 22 joueurs, 240 images hors enregistrement par mesure. Référence 2.45.1 à 59,50 i/s et p95 de 18,27 ms. Version livrée à 59,53 et 59,51 i/s, p95 de 18,28 et 18,54 ms. Pour les deux effectifs, 486120 puis 502080 triangles chargés, niveaux de détail inclus. Pics de 21,78 ms sur le témoin puis 29,14 et 22,57 ms sur les deux nouvelles prises. Le déroulement des actions diffère. Ces relevés courts sur un seul PC ne suffisent pas à établir les performances sur d’autres matériels. Voir tests/results/studio-2.46.0.json.

Les gros plans de match utilisent une caméra locale de contrôle. Les essais couvrent des séquences de jeu, sans match entier ni reconnexion à un serveur publié. Une vérification sur téléphone physique et sur des poses extrêmes supplémentaires reste utile. Les mesures des articulations ne garantissent pas l’absence d’intersection sur chaque triangle à chaque image.

## Version 2.45.1 · Commandes de l’atelier · 13 décembre 2026

**Livraison.** Construction Rojo CEA3BFC9B3BD9373BE5E53249E66CC8900A6E476CBE27748EF4BC82B3C0785F3. Six images et une vidéo de 15 secondes prises dans cette construction. Accès par Carrière joueur puis Personnaliser le joueur après le parcours d’introduction. Vérifications sur une copie de travail, puis sur la version livrée. [Relevés locaux](tests/results/studio-2.45.1.json).

**Vérifications Studio.** Écran PC simulé 1919 × 1079 et iPhone 13 en paysage 749 × 388. Les tests studio-workshop et studio-menu-icons ont vérifié le chargement des 36 pictogrammes à quatre tailles, les limites des sept commandes de prévisualisation, leurs huit icônes et les espacements. Aucune superposition des cibles mesurées. Huit catégories parcourues sur PC, sans libellé tronqué sur les valeurs observées. Rotation par pas et glissement, deux loupes, changement de cadrage, tenues, gestes, application à la fiche, réouverture, flèches du clavier, validation et retour arrière essayés. Contrôle du recadrage sur le maillot après changement de tenue en portrait. Pointeur virtuel dans le simulateur. Pas de test sur téléphone ou manette physiques.

**Réactivité.** Sur chaque version, le pointeur a traversé chaque curseur de 10 à 90 % en 16 déplacements espacés d’environ 37 ms. Nombre de modèles montés sur la fenêtre du geste et les 1,2 s suivantes, puis délai du relâchement au dernier montage, borné à zéro si déjà visible.

| Réglage | 2.45.0 | 2.45.1 | Délai avant | Délai après |
|---|---:|---:|---:|---:|
| Largeur du crâne | 1 | 7 | 226 ms | 210 ms |
| Taille | 8 | 14 | 6 ms | 5 ms |
| Taille des yeux | 7 | 10 | 39 ms | 44 ms |

Aucune image sans joueur pendant ces essais. Le gain porte sur le nombre de mises à jour visibles pendant le glissement. La dernière sculpture du visage peut encore prendre du temps. Au deuxième passage, les délais ont été 111, 0 et 93 ms, avec un pic de trame de 72 ms sur le crâne. Ces essais locaux courts ne prouvent pas de gain global de FPS.

**Console.** Deux erreurs de la procédure de test ont été provoquées en sollicitant l’atelier avant la sortie de l’introduction. Tests relancés une fois le menu réellement présent. Aucun nouveau message d’erreur lors du parcours de l’atelier. Compilation Luau et Selene sans diagnostic. Les systèmes de match et de sauvegarde sont inchangés et n’ont pas été réaudités ici.

## Version 2.45.0 · Atelier du joueur · 13 décembre 2026

**Construction.** Rojo depuis default.project.json. SHA-256 2DCF16034B0A828C3B96D1E76E70EBA05B6AE3FE1F3577089131E70B28EBB2B0. Compilation Luau des sources touchées et des tests, Selene sans diagnostic, vérification des différences Git. Relevés et résultats de session dans [studio-2.45.0.json](tests/results/studio-2.45.0.json). La galerie locale comprend 14 captures et trois extraits vidéo de cette construction.

**Parcours vérifié dans Roblox Studio.** Après une passe de mise au point sur une copie avec introduction déjà validée, la construction finale a démarré avec le vrai parcours initial. Déplacement, accélération, conduite, passes, tir, changement de joueur, pressing, récupération et jeu libre ont conduit au menu. Essais de carrière avec clavier et souris virtuels sur écran simulé 1919 × 1079. Le nom Noé Riva a été injecté dans le champ en cours de saisie par le test, la frappe des caractères n’a pas été validée. Poste d’ailier gauche, pied gauche et numéro 19 choisis sur la fiche. Création, modification, sauvegarde dans la session, annulation au clavier et au bouton, retour au parcours et réouverture de la fiche vérifiés.

- Les 40 curseurs ont été parcourus dans la copie de mise au point. Sur la construction livrée, les 8 catégories, les 4 préréglages, le hasard, la réinitialisation, la rotation, les cadrages, les 3 tenues et les 5 gestes ont été exercés. La vue en pied rognait le joueur sur téléphone. Correction de la position de l’aperçu et du champ de vision, contrôle en pied et de près sur iPhone 13 simulé en paysage. Modification du profil et rotation avec pointeur simulé. Le cadrage compact reste petit.
- studio-design sur le client a construit 12 morphologies dont deux extrêmes, vérifié l’aller-retour par le modèle répliqué et l’équilibre des points, rejeté 7 codes invalides et contrôlé 600 poses, soit 3 600 écarts aux coudes, genoux et chevilles. Maximum 0,000000716 stud. Aucun volume de secours. La construction la plus longue de cette série a pris 325 ms.
- studio-smoke et studio-profiles sur le serveur ont passé les 319 contrôles de régression et le scénario de persistance. Conversion d’une ancienne fiche, résultat de match, modification du portrait, sérialisation, réouverture dans une autre instance de Profiles et écriture concurrente. Le portrait, la coupe, le pied, le poste, la journée 2 et les 154 XP ont été retrouvés. Le test utilise un magasin en mémoire. Les parties locales de Studio ne testent pas une reconnexion au DataStore Roblox publié.
- En carrière, même code de portrait sur le serveur et le client pour le numéro 19. Les tests studio-characters et studio-match-kits ont inspecté les 22 joueurs avec 286 moteurs, 44 textures de tenue et 4 gants, puis 25 acteurs avec les officiels et 479 maillages. Écart maximal des raccords moteur relevé sur l’ensemble de l’effectif de 0,02956 stud pour un seuil de 0,15. Console Studio sans erreur relevée.
- studio-design-match côté client a suivi six raccords du personnage personnalisé sur 120 images par sprint. Résultats ci-dessous. Le contrôle mesure les pivots, sans garantir l’absence de toute intersection de tissus. Vérification visuelle complémentaire du visage, des épaules, des bras, du maillot, du short et des jambes sur le terrain et dans le vestiaire. L’ourlet s’adapte désormais au bassin. Les gros plans en jeu utilisent une caméra de contrôle temporaire uniquement en Play.

| Taille et poids | Bras et jambes | Déplacement du torse | Écart maximal en sprint |
|---|---|---:|---:|
| 176 cm, 70 kg | Bras 60, rapport cuisse/mollet 80 | 39,67 studs | 0,000116 stud |
| 202 cm, 118 kg | Bras 100, rapport 0, épaules 0 | 40,03 studs | 0,000106 stud |
| 162 cm, 50 kg | Bras 0, rapport 100, épaules 100 | 39,63 studs | 0,000103 stud |

**Temps de réponse.** Huit clics de taille ont produit le nouveau modèle en 34 à 51 ms. Huit changements de préréglage ont demandé de 14 à 236 ms. Mesure entre le relâchement simulé et la première image où le nouvel acteur est monté sans volume de secours. Le précédent joueur reste visible pendant le calcul. Sur les préréglages, le 95e centile du temps par image était de 16,87 ms, avec un pic à 58,45 ms. Ces échantillons locaux courts ne préjugent pas des performances sur d’autres appareils.

**Restent à vérifier.** Téléphone et manette physiques, reconnecter un compte sur deux serveurs publiés, tester les profils entre plusieurs clients, les replays et les poses non couvertes. Les séances de carrière ont été interrompues après les contrôles de mouvement par le retour au menu. Aucun match complet de 90 minutes ni test multijoueur dans cette passe.

## Version 2.44.0 · Portraits, morphologies et raccords · 13 décembre 2026

**Périmètre.** Construction Rojo locale, Play Solo dans Roblox Studio, vue 1 919 × 1 079. Les [mesures brutes](tests/results/studio-2.44.0.json) comprennent l’empreinte de la construction, les phases observées et les statistiques par série. Le point de comparaison est le commit 5a806b0. Aucun changement de sauvegarde, de règle du match ou de protocole réseau.

### Contrôles effectués

- Comparaison du numéro 11 de face, de profil et en pied avec la version 2.43. Contrôle du dos, d’un deuxième joueur, du gardien, des deux tenues et du flocage en mouvement. Les gros plans utilisent une caméra temporaire dans Studio. Le menu et la caméra de diffusion sont également montrés dans leur cadrage normal.
- Après les premières captures, correction du menton, de la projection de la barbe, de la texture des cheveux, d’une écriture de matériau interdite en LocalScript et des cuisses qui traversaient le short. Le premier essai du maillage distant a échoué sur un calcul de teinte. Conversion corrigée et nouvelle vérification des 25 tenues.
- Construction finale lancée depuis l’accueil. Première connexion jouée jusqu’au retour au menu. Dans Carrière joueur, sélection des huit coiffures, passage par les trois gabarits et modification du teint sur l’aperçu. Vérification des dimensions et des maillages chargés. Essai local de sérialisation des deux carrières et des préférences réussi. Aucune écriture de profil réel.
- Trois lancements de match rapide depuis le menu final avec retour anticipé. 22 joueurs, 3 officiels, 25 flocages. Sur les 22 joueurs contrôlés, 286 moteurs, 370 liaisons de déformation du corps dont 88 correctrices, 22 ourlets, 242 os faciaux hors bases, 44 cartes de couleur appliquées, 4 gants, 8 morphologies du visage et 8 coiffures. Aucune géométrie de secours sur ces essais.
- Contrôle dans le moteur de 18 scénarios de mouvement à 20, 30 et 60 Hz dont frappe, contrôle, course, chute, tacle, plongeons et relances. 319 contrôles de non-régression du serveur. Ces scénarios instrumentés ne constituent pas une inspection vidéo de chaque animation.
- But préparé avec le banc d’essai local studio-replay-shot, absent de la construction livrée. Sur 382 images du ralenti plein écran, 399 liaisons contrôlées, 154 os en mouvement, dérive maximale des attaches de 0,000075 stud. Après le ralenti, contrôle des 25 modèles réels et de leurs attaches. Sur la construction finale, essai distinct de clonage hors scène des 22 joueurs dans les deux formats de ralenti, 22 clignements et 110 réponses aux cinq expressions. La vignette a été testée par clonage, sans inspection d’une séquence complète en incrustation.

### Raccords

Sur une première version du nouveau rig, le short et les manches restaient en retard quand les poses progressaient plus vite que leur rafraîchissement. Suivi rapproché de H11 pendant 3,2 secondes, avec mesure de la rotation des deux manches, des deux hanches et de l’ourlet. Le 95e centile de l’écart passe de 22,82° sur la version intermédiaire à 1,72° sur la construction finale, ourlet libre compris. Pour les quatre coutures ajustées seules, 0,0485° au 95e centile et 0,0792° au maximum sur 177 images en mouvement. Les courses ne sont pas strictement identiques.

La sonde initiale a signalé un cou détaché. Une mesure complémentaire a relevé jusqu’à 1,72 stud pendant la réception réseau et moins de 0,001 stud au rendu pour le cou. Le test studio-characters vérifie maintenant les 13 moteurs de chacun après l’application de la pose affichée, avec le même seuil de 0,15 stud. Maximum relevé sur les quatre contrôles finaux inférieur à 0,031 stud. La caméra temporaire Atelier a également produit des messages pendant la création du décor d’accueil. Elle a été retirée. Le lancement suivant et le retour au menu n’ont ajouté aucune erreur à la console.

### Mesures de rendu

Échantillons de 10 secondes sans enregistrement vidéo. Les phases varient. Les valeurs d’un même groupe sont comparables à titre indicatif. Les deux groupes ne doivent pas être mélangés.

| Session Studio | Images/s moyennes | Temps entre images au 95e centile | Pic |
|---|---:|---:|---:|
| 2.43 · témoin 1 | 57,92 | 24,28 ms | 34,07 ms |
| 2.43 · témoin 2 | 58,26 | 21,15 ms | 28,42 ms |
| 2.44 · jeu et but | 57,91 | 21,71 ms | 32,35 ms |
| 2.44 · engagement et jeu | 59,77 | 17,71 ms | 29,02 ms |
| 2.44 · deuxième lancement, jeu et but | 57,63 | 24,49 ms | 32,90 ms |
| 2.44 · but et engagement | 59,19 | 19,28 ms | 30,48 ms |

Sur le deuxième groupe, même copie de travail avec profil d’introduction déjà terminé et cadence Studio supérieure, les deux fenêtres du témoin ont donné 156,5 et 126,8 images/s et celles de la nouvelle version 173,6 et 162,3. L’ordre des essais, le cache et le cadrage changent. Ces relevés ne démontrent pas un gain universel de FPS. Les compteurs GPU sont parfois nuls sur la session à 60 Hz.

Pour les 22 joueurs, 752 pièces contre 1 170. Le nombre d’os augmente de 634 à 876. La somme théorique des triangles de MeshPart passe de 355 738 à 482 424 sur la première composition, en comptant les deux variantes de tête. En plan large, seuls 245 276 triangles de ces personnages sont activés, contre 264 012 dans l’échantillon à deux portraits proches. Ce compteur exclut le stade, les anciennes primitives et les maillages masqués. Il ne mesure pas toute la charge GPU. La mémoire des deux variantes reste un coût.

### Limites et livraison

Direction stylisée et procédurale. Les mèches, mains et plis n’ont pas la finesse d’un scan. Aucune garantie d’absence d’intersection sur toutes les combinaisons de poses. Pas de test sur téléphone physique, sous forte pression mémoire, en partie publique ni de reconnexion à un DataStore de production. Pas de match complet chronométré sur cette passe. À recontrôler avec les API de maillages et d’images autorisées dans l’expérience publiée.

Le dossier de livraison regroupe seize images dont quatre témoins explicitement identifiés, trois montages vidéo de Studio, la construction, ce rapport et les relevés. Compilation Luau, analyse Selene et contrôle du diff effectués.

## Version 2.43.0 · Avant le coup d’envoi · 13 décembre 2026

**Version testée** — PleinAxe-v2.43.0.rbxl, SHA-256 FF80F6D453FA57F1DB360401106D62F17DEEAEB4994B9366A0916275D42E0E69. Les états relevés dans Studio sont dans tests/results/studio-2.43.0.json. Galerie locale dans build/PLEIN-AXE-Captures/A-LIRE.html.

### Constats et corrections

La première partie pouvait démarrer sous le conseil de commandes. Le serveur attend désormais la confirmation de l’hôte et le profil. Le client conserve la recommandation jusqu’à la validation si elle n’est pas masquée. Les portes et les flèches remplacent les cercles pointillés du parcours initial. Le repère du partenaire suit son modèle rendu. Les joueurs finissent leur mouvement pendant les intervalles, l’élan est freiné avant la remise et la caméra est réinitialisée lors des replacements. Les ralentis sont progressifs.

Le premier essai sur petit écran a montré une cible au bord de la touche de profondeur et un but tronqué en portrait. Le second cadrage prend en compte le bouton, la largeur réelle de l’image, le joueur et les quatre extrémités des poteaux. Le partenaire qui vient de presser se décale pendant le duel.

### Vérifications effectuées dans Roblox Studio

- Trois lancements ordinaires de la construction finale ont donné 3,281 s, 3,161 s et 3,238 s de l’initialisation de l’affiche à la recommandation. Les 12 jalons ont été résolus à chaque essai, aucun repli signalé. Ce temps inclut la durée minimale d’affichage, il exclut le démarrage de Studio et la lecture du conseil.
- Sur la copie persistante, tests/studio-arrival.luau a piloté la croix directionnelle et le bouton A virtuels, Entrée et Espace. Contrôle du blocage du menu, de la barre, des textes, de la transition et de l’arrivée à la première porte. Après la première étape et un arrêt de Play, le stockage local contenait introStep 1 et hideControllerTip vrai. Au redémarrage, reprise automatique au sprint, puis réception sans faute avec une direction maintenue. Le service local de test a été arrêté.
- Premier parcours au clavier et à la souris terminé sur la copie d’essai. Sur la construction finale, clavier et souris virtuels jusqu’au but avec une passe volontairement ratée, retour à la même étape puis réussite. Les entrées de manette injectées dans le contrôleur pour le changement, le pressing et le tacle ont débouché sur le quatre contre quatre. Une passe validée puis retour au menu. Rejouer l’intro depuis Entraînement, sortie par la pause, match rapide à 22 joueurs au coup d’envoi, retour au menu.
- Parcours tactile de la construction finale de 0 à 10, dont la remise de l’IA, les deux passes, le tir, la défense et une contribution en jeu libre. Joystick et sprint pilotés par les gestionnaires du jeu, actions par pressions simulées sur les boutons de Studio. Retour au menu actif, aucun jalon 3D ni bandeau résiduel. Relecture de la console des parties finales sans erreur affichée.
- Contrôle visuel et mesure des projections du but sur les vues 666 × 374, 374 × 666 et 1179 × 819. Les quatre extrémités sont à l’écran et les consignes de tir tiennent dans leur cadre. Bureau simulé en 1919 × 1079. Le portrait est forcé pour ce contrôle, le jeu privilégie le paysage.
- Compilation Luau et Selene sur les fichiers Luau modifiés. 142 assertions du parcours serveur, dont plusieurs échantillons de la même course, 62 vérifications des consignes, 8 311 assertions de disposition sur 360 configurations et 319 contrôles généraux. Tests des profils réussis. Ces vérifications comprennent des cas automatisés, elles ne représentent pas autant de parties manuelles.

### Médias et limites

Douze images et trois clips à vitesse normale. Pour enregistrer le tout début visible avant que la commande Play rende la main, les deux scripts locaux ont été activés après l’armement de l’enregistreur dans une copie de travail. Cette manipulation a produit un avis de l’outil Studio sur le rétablissement du type de caméra. Les durées ci-dessus ont été mesurées sur la construction ordinaire. Les séquences PC et tactiles de jeu proviennent du fichier livré.

Restent à vérifier sur manette et téléphones physiques, en connexion dégradée, avec l’option système de réduction des animations et avec le stockage Roblox en production. Pas de mesure de FPS, de match à onze complet ni de publication publique pour cette passe.

## Version 2.42.0 · Première partie et lisibilité des menus · 13 décembre 2026

**Construction testée** — PleinAxe-v2.42.0.rbxl, SHA-256 A62F04EB4F2CAA47EF706EEF32CA4786280ED8D3BB4D52E3CB4F2B0819143595. Les relevés du client, du serveur et des essais préparatoires sont dans tests/results/studio-2.42.0.json. Galerie locale dans build/PLEIN-AXE-Captures/A-LIRE.html.

### Parcours observé dans Studio

- Démarrage normal par Play Solo, profil vierge. Entrée directe sur le terrain, pause et reprise. Les demandes Menu, RetryDrill, Start et Resume avec un index fourni par le client laissent l’étape 1 obligatoire. Le serveur pilote le déblocage.
- Construction finale, clavier et souris virtuels. D pour rejoindre la cible, Maj + D pour la franchir au sprint, réception de la passe IA puis conduite jusqu’au cercle, clic droit vers le joueur, E vers l’espace libre, clic gauche dosé vers le but. Passage en défense après le but. Les coordonnées relevées dans le JSON sont des échantillons, pas une trace par image.
- Bascule en cours de jeu sur le simulateur iPhone 13. Appuis sur Changer, Pressing et Tacle. Début du 4 contre 4 avec les cinq boutons du match, passe et tir, contribution validée avec six secondes encore à jouer, retour automatique au menu. Les trois clips montrent des extraits de cette partie. Les 14 images incluent une pause et une vue portrait forcée dans le simulateur.
- Rejouer l’intro depuis Entraînement lance une séance facultative avec retour au menu. L’ancien Tutoriel guidé démarre encore à son premier atelier. Lancement par Match rapide puis Configurer puis Jouer, effectif de 22, engagement, commande de passe et retour au menu via la pause. La console du client est restée sans erreur lors du parcours final. Aucun match complet de championnat joué pour cette mise à jour.

### Réessais et sauvegarde

- Copie Essai242. Une passe à rebours laisse la progression à 3. Le ballon est replacé pour la passe et la bonne réception ouvre la profondeur. Un tacle lancé de trop loin n’a pas validé la récupération. Le serveur attend le contact réussi. La première passe mobile et le tir ont aussi été joués sur cette copie.
- Copie Profil242.rbxlx générée par tests/build-profile-studio.ps1 et stockage local de tests/profile-studio-store.py, sans toucher aux données Roblox. Trois sessions Play. Arrêt après le troisième geste, lecture de la valeur 3 sur disque, nouvelle session à la passe courte. Deuxième arrêt après le mini-match, valeur 10 sur disque. Troisième session au menu avec la recommandation de manette habituelle, sans répétition du parcours. Les contrôles de défense de cet essai ont utilisé des événements manette simulés dans Input.beginInput et Input.endInput. L1 a changé de joueur, A a lancé le pressing et B a servi à la récupération au deuxième essai.
- Le stockage de la construction normale est temporaire en Studio. Le DataStore de production, la déconnexion brutale pendant une écriture et la récupération après une panne réelle du service restent à confirmer en environnement privé autorisé. Une lecture indisponible peut temporairement présenter le parcours à un ancien joueur. Aucun déploiement public.

### Contrôles de régression

- Serveur Studio. studio-first-match a passé 67 contrôles sur dix points de reprise, dont ralenti, refus d’un geste hors contexte, attente sans progression, passe ratée, pression effective, jeu libre et restauration des équipes. studio-smoke a rendu 319 résultats positifs, dont engagements et reprises. studio-profiles vérifie aussi la migration, les préférences et la fusion de sauvegardes concurrentes. studio-pc-controls a été exécuté côté serveur.
- Client Studio. studio-first-hints a passé 62 contrôles de libellés, dont Xbox, PlayStation et réattribution du tir. studio-menu-buttons a vérifié 150 points de navigation et de focus. studio-menu-layout a passé 1 577 contrôles cumulés en 1919 × 1079, 749 × 388, 374 × 666 et 1179 × 819. studio-mobile a rendu 8 311 contrôles sur 360 configurations. studio-input-edges a aussi passé les cas de relâchement et de changement de joueur.
- Corrections après observation. Séparation de l’ancien bandeau chronométré qui interrompait le radar, activation des déplacements du nouveau scénario, placement de la consigne à distance de Pause en portrait, réduction de la largeur du titre Entraînement, pressing du mini-match déclenché après une première intention. Le test de navigation identifie maintenant le titre Préparation comme un intertitre non sélectionnable. La commande virtuelle brute ButtonL1 ne reproduit pas une manette connectée. Les tests de correspondance et d’événements simulés ne valident pas la détection sur matériel.
- Compilation Luau, formatage StyLua, analyse Selene et vérification Git. Pas d’essai sur smartphone ou manette physique, pas de mesure de performance sur matériel mobile et pas de test utilisateur auprès de débutants. Le parcours concerne le joueur hôte, comme le reste de la simulation solo.

## Version 2.41.0 · Commandes interactives · 13 décembre 2026

**Parcours vérifié dans Roblox Studio.** Plusieurs sessions Play Solo locales. Dans la construction Rojo finale, ouverture de Paramètres depuis le menu, 192 sélections sur les quatre schémas dans les deux contextes, contrôle de la place des textes, illumination puis extinction de E, réaffectation E vers U, permutation clic droit et molette, réglages indépendants et retour aux valeurs initiales. Le sélecteur d’une touche libre a également été essayé avec U en développement. Les captures montrent la touche personnalisée avant la remise à zéro.

**Manette et écrans.** Les tests de navigation et de géométrie n’ont remonté aucun défaut sur les trois profils Studio de 1919 × 1079, 1179 × 819 et 749 × 388. Le portrait 388 × 762 a été examiné séparément. Réglages tactiles manipulés avec le simulateur. Test de finitions du menu passé sur PC, dont 270 contrôles sur la rubrique Commandes. Entrées Gamepad1 injectées dans le gestionnaire actif pour changer de schéma avec les gâchettes hautes, échanger A et X et permuter les sticks. À 14 % d’inclinaison, le seuil de course à 19 % a renvoyé zéro et celui de visée à 9 % a renvoyé une valeur positive. Les aides choisies ont donné 3 pour la passe et 1 pour la frappe. Tests des transitions de boutons et de l’annulation de la passe au changement de joueur réussis.

**Intégration au match.** Permutation des boutons 1 et 2 dans l’éditeur tactile, deux lancements de match rapide à 22. Le premier relevé était encore en phase d’engagement. Sur le second, Passe au nouvel emplacement a lancé le jeu et H07 a reçu le ballon. Pause et retour au menu vérifiés. Le banc tactile a validé 8 311 assertions sur 360 configurations et cas d’actions. Vérifications serveur des commandes PC et de la visée réussies.

**Parcours au centre des Rives.** Accès par Commandes pendant la mise au point et par Entraînement dans la construction finale. Les onze étapes ont été jouées dans la même session finale. Joystick, sprint, protection et tacle par injection dans les gestionnaires tactiles locaux. Appuis et glissements du simulateur pour passe, tir, feinte, changement de joueur, profondeur et centre. Visée par souris virtuelle. Un but du mauvais côté a laissé l’exercice à 10/11 et le tir ciblé suivant a validé 11/11. Recommencer a ramené le parcours à 1/11. Retour au centre réussi. Aucun score ni progression forcés. La console de la session finale est restée sans erreur.

**Corrections issues des essais.** Le style général réécrivait les arrondis des sticks. Les touches du schéma gèrent désormais leur propre état. L’échange tactile tentait d’appeler le contrôleur sur le cadre graphique. Le recalcul passe par le redimensionnement normal du HUD. L’appel en profondeur partait avant la lecture de la consigne puis la réception pouvait avoir lieu trop tôt. Le départ et la cible du tutoriel ont été ajustés, y compris sans mouvement manuel du receveur. Une assertion de couleur après interpolation utilise une tolérance. Le test de sauvegarde crée une copie indépendante du profil afin de reproduire la séparation client et serveur.

**Régressions et sauvegarde.** Deux passages hors Studio des 23 exercices avec médailles, relance et retour au centre, en directions analogiques puis en directions clavier. Huit parcours du tutoriel terminés à 11/11 sur les quatre clubs. Profil historique chargé dans un stockage de test en mémoire, puis modification, écriture, fermeture et rechargement via une nouvelle instance de Profiles. Aides, zones mortes, sensibilité, permutation tactile, raccourcis clavier, souris et manette, progression des carrières et protection contre un conflit vérifiés. Compilation Luau, Selene et vérification Git réussies.

**Reconnexion locale sur disque.** Copie jetable Profil241 construite avec tests/build-profile-studio.ps1 et tests/profile-studio-store.py. Modification dans le menu, arrêt de Play, arrêt et relance du stockage local, puis nouvelle session Play. Les onze valeurs ont été relues à l’identique. U lance la profondeur, les aides sont forte et faible, le mode est Souris, la sensibilité est vive, les zones mortes sont à 9 % et 19 %, les deux premiers boutons ont été échangés avec une petite taille, en position haute à 78 % d’opacité. Après confirmation de Par défaut et arrêt, le fichier sur disque contient de nouveau les valeurs initiales. L’adaptateur de test reste hors de la version livrée.

**Limites.** L’éclairage des boutons sur entrée physique et la détection automatique des symboles restent à vérifier avec de vraies manettes Xbox et PlayStation. Les téléphones et la tablette sont émulés. Aucun match complet ni test de reconnexion sur DataStore en production. La version locale de Studio conserve les préférences dans la session. Aucune publication effectuée.

[Données des essais](tests/results/studio-2.41.0.json)

## Version 2.40.0 · Commandes tactiles · 13 décembre 2026

**Parcours vérifié dans Studio.** Plusieurs sessions Play Solo locales. Accueil, modification des réglages tactiles, lancement direct et via Configurer, entrée des équipes, engagement manuel par Passe, jeu courant à 22, pause, reprise et retour au menu. Retour vérifié après une reprise suivant un but. Une tentative pendant le changement de phase ne s’est pas ouverte, le bouton a fonctionné une fois la reprise disponible. Console finale sans erreur. Pas de match complet sur appareil physique.

**Interaction.** La copie de contrôle utilise les mêmes modules de jeu avec des positions préparées et une trace serveur temporaire. Les événements Touch simulés ont transmis passe, tir, centre, profondeur, changement de joueur, tacle debout, glissé, pressing, sortie du gardien, placé, dégagement, appel et feinte. Le piqué a aussi été vérifié séparément. Les sept types de frappe et passe observés dans la trace de sortie ont bien libéré le ballon. Les actions défensives ne garantissent pas la récupération. Le joystick a atteint sa course maximale puis retrouvé le neutre. Maintien et relâchement du sprint vérifiés.

Trois identifiants simultanés ont été injectés dans les gestionnaires du client actif. Le serveur a reçu la course avec sprint, puis la passe. Les entrées sont revenues au repos. Deux charges concurrentes ne partent pas ensemble. Une perte de balle, une perte suivie d’une récupération immédiate, une annulation tactile et une rotation pendant la charge n’ont envoyé aucune action au relâchement. Le glissement vers le bas depuis Sprint a activé puis libéré la protection. Les essais physiques à plusieurs doigts restent à faire.

**Défauts corrigés pendant les essais.** Le ballon écarté de l’exercice faussait les commandes et la caméra au début du tutoriel. La première cible était hors champ. Le cadrage suit maintenant la leçon, la cible et la place prise par le guide. Les commandes de la première étape et le bouton Pause ne se recouvrent plus en portrait. Huit étapes réussies dans la même session, en pilotant le joystick et les appuis simultanés côté client et les gestes simples via le simulateur. Plusieurs tacles mal alignés ont échoué avant la récupération valable. Le test du coup franc en position haute et grande taille a révélé un chevauchement avec Prof. de deux pixels. Nouvelle réserve et second passage réussis. L’aide en portrait laisse le but visible. Touche, corner, penalty et coup franc inspectés sur une copie préparée.

**Mesures.** 360 combinaisons de format, taille, position et opacité contrôlées par calcul dans Studio. 8 308 assertions au total pour le test tactile. 28 relevés des blocs visibles du HUD sans dépassement, collision ni texte tronqué signalé dans les cas retenus. Les profils iPhone 7, iPhone 13, Galaxy A06, iPad 10 et PC ont servi aux essais. Les fenêtres utiles vont de 359 × 718 en portrait et 705 × 338 en paysage à 1919 × 1079 sur PC. Voir les dimensions exactes dans les relevés. Deux échantillons sans marqueur contrôlé visible lors de transitions ont été isolés puis rejoués. Sur 19 séries exploitables, 2 147 positions de repères visibles, écart horizontal maximal inférieur à 0,001 pixel logique avant rastérisation. Comparaison entre centre du cadre affiché et projection indépendante de la tête. Le grand décalage d’origine n’a pas été reproduit systématiquement. Aucune nouvelle capture mobile n’accompagnait la demande. La variante BillboardGui n’était pas visible en capture et a été écartée.

| Jeu courant, 240 images par série | Images/s dans Studio | Temps médian | 95e centile |
|---|---:|---:|---:|
| iPhone 13 simulé | 57,2 | 16,8 ms | 28,5 ms |
| Galaxy A06 simulé | 57,5 | 16,8 ms | 28,2 ms |
| iPad 10 simulé | 55,7 | 16,7 ms | 29,3 ms |

Les essais sont exécutés sur PC. Les pics jusqu’à 35 ms en jeu et 54 ms sur une séquence de reprise restent visibles dans les relevés. Les mesures d’un engagement au repos ne sont pas comparables à celles du jeu actif. Aucun gain de FPS sur téléphone n’est revendiqué. Le sous-arbre tactile est passé de 49 à 41 descendants.

**Régressions.** Compilation Luau, Rojo, Selene et vérification Git. Le test général renvoie 319 contrôles. Tests des passes, commandes PC, 16 charges courtes et longues sur entrées clavier, souris et manette injectées, changement de joueur et profil réussi. Stockage simulé avec restitution des trois réglages et des anciennes affectations après reconnexion, progression des carrières et protection contre les conflits.

**Limites.** Ni appareil mobile ni manette physiques, ni reconnexion à un DataStore publié. La carrière a été couverte par les règles de commandes et le profil, sans saison jouée. Les 23 exercices, toutes les fenêtres de gestion, chaque ralenti et toutes les variantes de caméra n’ont pas été reparcourus. Les médias proviennent des sessions Studio de cette mise à jour. Les clips 02 et 03 et les images 05 à 12 montrent des situations préparées. Les contrôles temporaires sont absents du fichier livré.

[Données détaillées](tests/results/studio-2.40.0.json)

## Version 2.39.0 · Commandes PC · 13 décembre 2026

[Relevés de Studio](tests/results/studio-2.39.0.json) · [Contrôles serveur](tests/studio-pc-controls.luau) · [Projection client](tests/studio-pc-projection.luau)

### Modifications

- Clavier autour de ZQSD ou WASD, boutons contextuels et touches personnalisables. L’ancienne configuration associait plusieurs lettres aux déplacements et la passe au clic droit au pressing. Les commandes PC prennent désormais en compte les lettres imprimées avant de choisir le geste. Les combinaisons manette et tactiles restent distinctes.
- Trois modes, dosage progressif et visée indépendante. Le serveur détermine le destinataire à proximité du point demandé, conserve l’espace libre quand personne ne convient et vérifie le contexte de possession. Une perte de balle annule une charge, même si le même joueur reprend aussitôt la balle. F utilise la conduite protégée du jeu en attaque et le cadrage en défense.
- Une première mesure au tacle glissé donnait une composante Z de −0,255 alors que l’adversaire se situait vers +0,275. Le curseur sur le torse projetait le point derrière le joueur. Après prise en compte de la hauteur du modèle, +0,277 pour le tacle glissé et +0,280 pour le tacle debout. La correction d’assistance ne choisit plus un joueur situé à la limite de portée quand on vise un espace nettement au-delà.

### Vérifications effectuées dans Roblox Studio

1. Ouverture locale depuis le menu, paramètres, raccourcis et match rapide dans la construction Rojo. Match complet de 22 joueurs avec la durée réglée sur une minute, entrées virtuelles et IA habituelle. Deux corners, un six mètres, mi-temps, but adverse à la seconde 4 984, nouvel engagement, fin à 5 400, défaite 0–1, retour au menu vérifié et durée rétablie à quatre minutes. Un autre départ de match a validé le déplacement puis la pause et la reprise, 286 articulations rendues puis reprises, zéro paquet de mouvement pendant la fenêtre en pause. Les délais de cet essai local ne constituent pas une mesure du réseau en ligne.
2. En 1440p, au coup d’envoi, le joueur H07 pointé a reçu la passe du clic droit. En mode Clavier, le clic droit a laissé le coup d’envoi en attente, sans viseur, puis C a remis la balle en jeu. Textes d’aide testés dans les trois modes. Les préférences ont été rétablies en Hybride, disposition automatique, assistance standard.
3. Dans une copie locale instrumentée, placements imposés et décisions IA suspendues pendant les essais courts. Entrées par le client et observation du geste et de la sortie du ballon côté serveur. Les séquences ont servi à tester la visée, les commandes et les contacts. Lors de la passe filmée, vitesse X du porteur +11,75 studs/s, vitesse X du ballon −56,31 studs/s, cible H07. Sur une même passe sans course, appuis d’environ 105, 360 et 740 ms, vitesses 48,70, 54,46 et 59,21 studs/s. Centre sur H07 et profondeur sans destinataire imposé. Tir normal au clic gauche dans le haut du but suivi d’un but.
4. Appel, sortie du gardien, pressing, tacles, interception, déplacement dans les quatre directions, sprint, conduite protégée et cadrage observés par les entrées reçues et les états de jeu. Espace sélectionne H09 depuis H10 en défense et ne déclenche rien avec la balle au pied. Deux pertes de possession pendant une passe chargée, dont une immédiatement suivie d’une récupération, ont masqué l’indicateur et donné zéro commande au relâchement. En mode Souris, X du joueur de 9 à 14,24, retour à 11,37 avec la touche gauche, puis 12,75 au relâchement. Réaffectation de Z vers U depuis l’écran des commandes, vérification en match que U avance et que Z n’agit plus, puis restauration de Z.
5. Contrôle géométrique de 1 535 points au sol et 196 dans les cages. Caméras Télévision, Tactique et Tribune avec trois combinaisons de recul et de zoom, toutes en 720p et 1080p. Mesures complémentaires en Télévision sur l’autre cage, en 2560 × 1440 et en 1600 × 1200. Les tailles effectives des vues Studio figurent dans les relevés. Après arrondi au pixel entier et projection inverse, écart maximal de 0,362 stud avec la cible d’origine et moins de 0,001 pixel au retour à l’écran. Ce résultat mesure les coordonnées, pas la probabilité de réussite du geste.
6. Sur un match isolé côté serveur, assistance faible, standard et forte, destinataires alignés, espace libre, portée limitée, permutation des raccourcis clavier et souris et restauration des profils. Le défenseur se déplace de 1,93 stud et coupe la passe en 20 pas de simulation. Sans commande, pas de récupération pendant les 44 pas observés. Huit trajectoires de tir normal dans les deux buts à hauteur basse et haute ont conservé la vitesse initiale, avec moins de 0,002 stud d’écart vertical à la ligne, sans opposition ni dispersion de match.
7. Suites Studio sur la version livrée, 319 contrôles de régression, 33 résultats du banc de passes, profils, 16 pressions de passe et changement de joueur, commandes PC et projection. Compilation Luau et analyse Selene des fichiers modifiés sans erreur ni avertissement. Aucune erreur du jeu relevée en console. Une requête de diagnostic appelait une méthode inexistante du simulateur de Studio. Requête corrigée et mesures relancées. La construction de livraison ne contient pas l’instrumentation de préparation des scènes.

### Portée et limites

Les entrées proviennent de Roblox Studio sur un poste configuré en AZERTY. Le profil QWERTY a été contrôlé par correspondance des touches physiques dans les tests. Pas de second clavier physique, de partie en ligne avec latence réelle ni de nouvelle campagne complète à la manette, sur mobile ou dans chaque exercice. Les sauvegardes sont testées par sérialisation et restauration locale, sans reconnexion aux services de production. Les tirs piqués, placés et les phases arrêtées gardent leurs propres règles de hauteur. L’effort d’interception ne garantit pas la récupération.

La galerie distingue les captures de la construction livrée des exercices filmés dans la copie instrumentée. Les dernières retouches des légendes et du choix du receveur à l’engagement ont été vérifiées sur la construction livrée. Les scènes préparées en jeu ouvert ont été enregistrées avant ces retouches.

## Version 2.38.0 · Habillage de match · 13 décembre 2026

**Fichier livré.** `build/PleinAxe-v2.38.0.rbxl` construit par Rojo avec `default.project.json`. SHA-256 `217E3ED9D2E2C48E9FBFE7AF922B1E5803047B1A37D2089EF5E4E68507026EC9`. [Relevés Studio et déroulé du match](tests/results/studio-2.38.0.json).

**Comparaison et corrections.** Le témoin 2.37.0 dans Studio séparait le score et le temps en deux étages, avec une annonce centrale et une grande fiche de sélection. Le passage du profil PC au simulateur iPhone ne créait pas le pavé tactile. La première passe 2.38 a révélé une indication de manette persistante, un panneau de penalty devant les actions et une collision en portrait entre les actions et le nom. Le deuxième contrôle a montré que l’aide masquait encore la trajectoire sur le petit écran. D’où la réduction de l’aide, le regroupement des frappes à droite, l’écartement vertical des contrôles et la réservation d’un emplacement pour le ralenti. Sur iPhone 13 simulé en paysage, le score occupe x 10–281 et y 59–91, la décision x 10–352 et y 94–160, le ralenti x 483–685 et y 59–208. Le bouton de pause commence à x 695.

**Parcours sur la construction livrée.** Match rapide depuis le menu par entrées virtuelles, 22 joueurs, pause par clic et reprise, retour au menu. Autre match en réglage 1 minute, présentation, engagements, buts de Forge d’Onyx à 796 et 2 173 secondes de jeu, mi-temps à 2 700, seconde période, résultat 0–2 à 5 400, feuille de match puis retour au menu. Durée remise à 4 minutes et stade automatique conservé. Le script de parcours a effectué 69 cycles de commandes en jeu. Console Studio sans erreur relevée. Le contrôle `studio-motion-live` relève 286 articulations avant et après pause. Les 319 contrôles de `studio-smoke` côté serveur sont passés. Aucun changement de simulation.

**Scénarios préparés.** Copie locale distincte, déclencheur de test dans le serveur de la copie uniquement. Empreintes du code des dix modules clients identiques à celles du fichier livré. Contrôle du bandeau de but après une frappe, de la minute, du but contre son camp, des cartons jaune et rouge, du coup franc, du penalty, du temps additionnel et des deux formes de ralenti. Le déclencheur prépare la situation, il ne valide pas les décisions de l’arbitre. La vidéo 01 et les captures 01–03 et 10–12 proviennent de la construction livrée. Les vidéos 02–03 et les captures 04–09 montrent des scènes préparées. La vidéo mobile est mise au format 16:9 avec conservation des proportions.

**Lisibilité.** 23 relevés ponctuels, 341 vérifications de texte, aucune sortie de zone, collision entre blocs mesurés ou valeur TextFits négative relevée. Profils PC HD 720 et 1080, iPhone 7, iPhone 13 paysage et portrait, Galaxy A06 et iPad 10e génération simulés. Le relevé inclut les boutons directs et la fenêtre de ralenti dans la dernière passe. Les écrans de pause ont aussi été ouverts sur la construction livrée en paysage et portrait. En complément, test de rendu isolé `studio-habillage-events` sur PC et iPhone 13 dans les deux orientations, avec score à deux chiffres, 120:01, +4, tirs au but, deux changements, but, occasion et résultat. 32 vérifications de texte par profil, sans dépassement détecté. Compilation Luau, formatage et Selene sur les modules et tests modifiés.

**Limites.** Les mesures portent sur les instants et rectangles décrits dans le JSON. Les cas synthétiques de prolongations, de séance et de remplacement ne constituent pas des parcours complets de coupe. Les deux carrières, toutes les aides d’entraînement, les textes de personnalisation extrêmes, la manette physique, les gestes multitactiles et les performances sur un téléphone réel restent à contrôler. Aucune publication Roblox.

## Version 2.37.0 · Placement et reprises · 13 décembre 2026

### Match rapide dans Roblox Studio

Fichier Rojo local PleinAxe-v2.37.0.rbxl, session Play Solo, simulateur HD 1080. Lancement par le menu, Match rapide, durée 1 min, stade automatique. Clavier et souris virtuels. Au Méridien, score 0–3 à 90 minutes. Le flux client a montré la sortie du tunnel, les deux onze, les trois engagements après but, l’inversion des camps à la pause, un corner, un six mètres après une occasion ratée et une touche. Retour à Playing à chaque reprise, puis Fulltime et retour au menu vérifié. Réglage initial de 4 min et stade automatique restaurés. Console vide aux relevés finaux.

### Contrôles sur le serveur de Studio

Exécuter séparément les quatre scripts tests/studio-placement-*.luau sur le serveur en mode Play. Ils utilisent des matchs isolés et les modules du place. Les positions préparées ne sont pas des parties jouées à la main. Le fichier tests/results/studio-2.37.0.json contient les résultats et le relevé des phases du match.

| Scénarios présentant le défaut | 2.36.0 | 2.37.0 |
|---|---:|---:|
| Deux centres de joueurs à moins de 1,95 stud | 480 | 0 |
| Au moins un non-tireur tourné à l’opposé du ballon | 750 | 0 |
| Couloir entre tireur et ballon occupé à moins de 1,95 stud | 362 | 0 |
| Une contrainte de zone ou de distance testée enfreinte | 80 | 0 |
| Engagement sans avant-centre sur les 20 engagements | 4 | 0 |
| Commande acceptée après avoir décalé le tireur de 8 studs | Oui | Non |

- **Matrix.** 780 configurations identiques sur les deux versions. Cinq formations du club local, deux périodes, les deux équipes à la remise en jeu et les deux flancs. Les 760 cas hors engagement sont répartis à égalité entre le placement de base et un regroupement volontaire autour du ballon. Les lignes du tableau peuvent se recouper. Elles ne mesurent pas la fréquence de ces défauts en partie. En complément, 1 600 configurations sur la nouvelle version, avec les 25 couples de formations, quatre périodes, des points variables et jusqu’à trois exclusions simulées par camp. Aucun écart sur les critères mesurés. Les joueurs expulsés ne sont plus comptés parmi les actifs.
- **Flow.** 124 reprises menées au contact, dont 40 préparations passées. 1 232 comparaisons entre trajets vus et passés, 2 920 positions de rendu contrôlées par la projection au sol avant la reprise. Huit perturbations injectées, toutes corrigées avant remise en jeu. Le test déplace notamment le gardien, le tireur, le ballon, le mur ou un joueur dans une zone interdite. Essai distinct du mur déplacé juste avant le contact, pause en course d’élan, changement de formation pendant l’entrée, remplacement du tireur, expulsion et suppléant sur la ligne du penalty. 13 823 assertions au total.
- **Travel.** 31 instants échantillonnés pour chacune des cinq préparations avec trajet. La plus petite distance entre centres sur le corner passe de 0,66 à 2,44 studs et sur le coup franc de 0,76 à 2,00. Les coupes et la vitesse des poses sont distinctes. Les interactions de la scène arbitrale sont hors de ce relevé.
- **Outlets.** Même relance au sol, même pressing et même commande cinq fois sur chaque version. L’avant-centre adverse touchait le ballon en premier après le gardien dans les cinq essais témoins. Le milieu local le reçoit dans les cinq essais corrigés. Cela ne garantit pas la réussite de chaque passe.
- **Régressions.** 319 contrôles de gameplay et 164 contrôles des scènes dans Studio. Lors d’un autre départ, 22 joueurs, pause et reprise, 286 articulations actives à la reprise. Contrôle des tenues sur 25 personnages. Premier essai de replay inexploitable sur balle immobile. Nouvel essai en mouvement sur 6,39 studs, 2 416 comparaisons, erreur de position maximale nulle et erreur d’axe inférieure à 0,0001.
- **Hors Studio.** Luau CLI a joué trois matchs complets, scores 0–0, 0–2 et 0–2. Les séries de 319 scénarios, 14 contrôles de replay, 6 de tirs au but, 17 de gardiens et 27 d’IA passent. Une première version déplaçait la cible des exercices de corner et de six mètres. Les positions d’exercice ont été rétablies, puis les 23 exercices et les huit étapes du tutoriel ont abouti dans les deux configurations automatisées. Compilation et Selene sans erreur ni avertissement.

### Médias et limites

Dans build/PLEIN-AXE-Captures, la première vidéo et les images 01 à 04 et 12 sont issues du match rapide complet. Les autres séquences ont été déclenchées dans une copie locale distincte. Les vues 05, 07 et 11 utilisent une caméra de contrôle. Les empreintes de Match, Restarts, RestartLayout et Constants concordent entre les deux places. Le déclencheur des scènes préparées est absent du fichier livré.

Les mesures contrôlent les centres des joueurs et des échantillons de poses. Elles ne garantissent pas l’absence de contacts entre membres à chaque image, notamment pendant les gestes d’arbitrage. Aucune validation sur serveur public, connexion dégradée ou manette physique. Pas de mesure comparative de FPS pour cette livraison.

## Version 2.36.0 · Les temps forts · 13 décembre 2026

**Partie complète jouée dans Studio.** Version locale issue de Rojo, menu, match rapide d’une minute au Stade du Méridien. Vesper Rive 0–2 Forge d’Onyx. Le client a enregistré l’entrée des joueurs, les compositions, le passage à l’angle de jeu, les deux buts suivis des engagements, une occasion en jeu, un corner, la pause à 45:00 et la fin à 90:00. La partie a utilisé 68 cycles de commandes virtuelles en jeu. Retour au menu et rétablissement de la durée initiale de quatre minutes. Les durées des scènes sont inchangées.

| Scène | Durée | Observation |
|---|---:|---|
| Entrée et coup d’envoi | 4,65 s | Deux files, applaudissements, saluts, changements de posture, angle de jeu avant le coup de sifflet |
| But | 2,48 s avant le replay éventuel | Choix individuel et arrivée du partenaire selon la distance |
| Occasion | 1,14 s au maximum | Aucun changement de caméra imposé en jeu actif |
| Mi-temps | 2,65 s | Échange entre partenaires ou marche décalée vers le tunnel |
| Fin du match | 2,98 s | Victoire, déception ou salut entre adversaires à égalité |

**Deuxième lancement.** À La Couronne, entrée passée, engagement, déplacement, pause et reprise. Les 286 articulations suivies ont repris sans paquet de mouvement pendant la fenêtre de pause. Les 25 modèles habillés incluent les 22 joueurs et les trois officiels. Replay de 52 échantillons, 2 416 comparaisons, erreur de position maximale nulle et erreur d’axe inférieure à 0,000072. Console sans erreur sur les parcours vérifiés. Retour au menu et rétablissement du stade automatique.

**Tests isolés sur le serveur de la version livrée.** [164 contrôles des événements](tests/studio-match-events.luau) réussis. Huit configurations de but, quatre célébrations avec un partenaire de chaque côté, 600 échantillons des poses en groupe. Pour chaque configuration, comparaison de la séquence avec passage de la scène et de la séquence avec passage du replay après la célébration complète. Le score, l’équipe, le tireur et l’immobilité du ballon à la reprise concordent. Vérification du choix tardif, de l’exclusion, de la fin de réaction après passage, des gestes après tir à côté, poteau ou arrêt, de l’interruption par une reprise de possession, de l’apaisement après un carton et des trois résultats de match. Les 319 contrôles généraux et les 18 situations de pose à 20, 30 et 60 Hz sont également passés sur le serveur Studio. Voir [les relevés](tests/results/studio-2.36.0.json) ou Mesures.json dans la galerie.

**Corrections après observation.** Le cadrage d’une faute pouvait rester sur une zone de pelouse lorsque l’arbitre était loin. Il suit désormais le contact avant d’inclure l’arbitre. Le perdant était parfois vu de dos et se penchait dans le mauvais sens. L’angle et la flexion ont été corrigés. Le premier essai de salut laissait environ 0,39 stud entre les centres des mains. Le réglage final donne 0,165 à 0,183 stud au rapprochement maximal des huit configurations testées. Le geste de fin de match donne 0,178 à 0,225 stud. Les mesures portent sur les centres des repères des mains et ne constituent pas une simulation de collision des doigts.

**Médias.** Vidéo 1 et images 1, 2 et 12 issues de la partie complète. Vidéos 2 et 3 et images 3 à 11 issues d’une copie locale avec placement, score ou trajectoire de départ préparés. Le gros plan de l’arrêt utilise une caméra de contrôle pour rendre visibles les réactions pendant le jeu actif. Les autres plans utilisent les caméras du jeu. Les empreintes des sept modules de la mise à jour concordent entre les deux constructions. Les commandes de préparation sont absentes du place livré.

**Autres essais et limites.** Compilation Luau, formatage StyLua et analyse Selene des fichiers modifiés sans erreur ni avertissement. En ligne de commande, trois matchs complets simulés (0–1, 0–2 et 1–1), 319 cas de jeu, 14 de replay, six de présentation de séance de tirs au but, 17 de gardiens, 27 d’IA et 23 exercices terminés. Les tests de cette mise à jour n’incluent ni manette physique, ni jeu en ligne, ni comparaison de FPS. Les situations préparées ne couvrent pas toutes les superpositions possibles dans une surface encombrée. Les variantes de carrière, d’accessibilité et de format d’écran n’ont pas fait l’objet d’un parcours visuel complet.

## Version 2.35.0 · Appuis, contacts et transitions · 13 décembre 2026

**Parties jouées dans Studio.** Sur la construction Rojo locale, menu, configuration, La Couronne, engagement, déplacement avec clavier virtuel, pause, reprise et retour au menu. Autre lancement en match simple, stade automatique, durée totale 1 min. Match joué jusqu’à 90:00 avec 69 cycles de commandes virtuelles en jeu, Vesper Rive 0–2 Forge d’Onyx. Deux buts suivis de deux réengagements, mi-temps à 45:00, deuxième période, feuille de match et retour au menu. Durée remise à 4 min et stade sur Automatique. Console sans erreur lors des parties sur la construction corrigée. Le journal des phases figure dans shortMatch du fichier [de mesures](tests/results/studio-2.35.0.json) ou Mesures.json dans la galerie.

**Défaut rencontré et corrigé.** Lors d’un premier essai prolongé, un début de touche pouvait libérer l’ancre d’un pied encore choisi comme pivot. Le calcul du pied recevait alors une position absente et interrompait le rendu. Le conflit a été reproduit séparément dans Studio. La nouvelle construction libère le pivot correspondant avant de calculer la trajectoire de la chaussure. Le test couvre désormais les deux pieds avec une touche ou un début de frappe. Le premier essai du test de replay n’avait pas assez de déplacement du ballon. Il a été rejoué sur une action en mouvement.

**Mesures de pose.** [Même parcours](tests/studio-animation-flow.luau) sur la 2.34.0 (c00f52d, édition) et la 2.35.0 (serveur Play Solo). Deux modèles réels isolés, 18 cas, plusieurs phases de foulée, simulation à 60 Hz. Les positions des ballons de ce parcours sont prescrites. Les 12 922 poses par version sont échantillonnées à 60, 30 et 20 Hz. Ces fréquences sont celles du banc de test. Elles ne mesurent pas les FPS du client.

| Maximum observé entre deux poses à 60 Hz, sauf mention | 2.34.0 | 2.35.0 |
|---|---:|---:|
| Déplacement de chaussure en contrôle et dribble, translation déduite, studs | 2,2129 | 0,4916 |
| Même séquence à 30 Hz, studs | 2,1168 | 0,6882 |
| Déplacement de chaussure en frappe, translation déduite, studs | 1,2175 | 0,4136 |
| Rotation du buste en interruption de tir | 24,17° | 11,16° |
| Rotation du buste en plongeon haut à droite | 16,88° | 10,43° |
| Croisement latéral des chaussures en défense, studs | 0,2708 | 0 |
| Croisement latéral des chaussures du gardien, studs | 0,6877 | 0 |

Les appuis ne se croisent plus dans les parcours latéraux testés aux trois cadences. À 60 Hz, l’écart maximal entre le repère du pied et la surface du ballon aux contacts prescrits est de 0,0408 stud. Certains maxima restent proches ou augmentent légèrement, par exemple la course (0,6099 à 0,6122 stud par pose) et la glissade (0,5951 à 0,6007). Une interruption de frappe à 20 Hz peut encore produire une rotation de 21,56° entre deux poses.

**Contrôles supplémentaires dans Studio.** 48 demi-tours après sprint, dérive maximale de 0,0032 stud, au moins quatre images d’appui contre trois avant, réponse minimale de 1,06 stud/s au premier pas serveur dans les deux versions. Ballon conservé dans 72 essais de changement de direction en terrain libre. 319 contrôles de jeu, engagement court, deux frappes en première intention et quatre annulations. 33 situations de passe, 30 situations de gardien et 63 tirs au sol. Sur le client, 25 modèles habillés dont 22 joueurs, 286 articulations suivies avant et après pause et aucun paquet de mouvement pendant la fenêtre de pause. Une commande de déplacement a donné 39 ms jusqu’à l’accusé de réception et 90 ms jusqu’au seuil visible. Il s’agit d’un relevé ponctuel. Replay sur 52 échantillons et 16,74 studs de déplacement du ballon, 2 416 comparaisons, erreur de position maximale nulle et erreur d’axe maximale de 0,000078 au plus.

**Vérification en mouvement.** Les deux premiers clips utilisent une copie avec une caméra rapprochée, des positions de départ, des commandes et des trajectoires initiales préparées. Les sept modules modifiés ont été comparés entre les deux constructions. La copie seule contient les commandes de mise en scène. Le premier échange provoquait un hors-jeu et le premier tacle glissé était empêché par une prise de balle anticipée. Les positions initiales ont été corrigées pour filmer la passe du 11 au 7, le retour au 11, le tacle debout tenté, la glissade avec récupération, puis une faute avec chute et relevé. Le second clip montre un plongeon bas, un centre disputé, une prise haute et relance à la main, puis une sortie au sol et un dégagement. La troisième vidéo réunit deux séquences en caméra de jeu de la version livrée. La capture 10 montre la fin du match court.

**Hors Studio et limites.** Trois autres matchs complets simulés en Luau (0–1, 0–2, 1–1), 319 scénarios de jeu, 17 de gardiens, 27 d’IA, 14 de replay et six de séance de tirs au but. Les 23 exercices aboutissent dans les deux configurations simulées. Compilation Luau, StyLua et Selene sur les sources modifiées. Aucun test de cette version sur manette physique, en ligne, sur d’autres machines ou sous forte latence. Les mesures de pose ne garantissent pas l’absence de tout glissement en duel. Toutes les variantes de frappes et toutes les chutes n’ont pas été filmées individuellement.

## Version 2.34.0 · Gardiens · 13 décembre 2026

**Comparaison dans Studio.** Le même protocole [studio-keeper-reading](tests/studio-keeper-reading.luau) tourne sur la 2.33.0 (c92310f, édition) et sur la 2.34.0 (serveur Play Solo). Il utilise un match indépendant, à 60 pas par seconde, avec les joueurs de champ maintenus en place entre les décisions de l’IA. Trente situations, puis trois séries de 21 tirs au sol, dans chaque version. Les distances sont en studs, les temps en secondes de simulation. Voir [les mesures](tests/results/studio-2.34.0.json) ou Mesures.json dans la galerie.

| Situation | 2.33.0 | 2.34.0 |
|---|---:|---:|
| Face-à-face, distance à la ligne après 1,20 s | 4,26 | 9,27 |
| Même attaque avec couverture | 4,26 | 4,26 |
| Aile, position latérale sans / avec appel opposé | 9,87 / 9,87 | 7,87 / 6,03 |
| Amplitude latérale sur cinq secondes loin du ballon | 0 | 0,99 |
| Écart au porteur au dégagement après duel | 2,50 | 5,10 |
| Temps avant ce dégagement | 2,38 | 2,25 |
| Frappe avec rebond devant le gardien | Geste sans arrêt | Prise à 0,28 s |
| Retour volontaire avec rebond | Prise des mains | Dégagement au pied |
| Renvoi avec attaquant côté Z positif, vitesse latérale | +21,33 | −21,42 |

**Parades.** Départ des deux plongeons bas à 0,12 s, un arrêt par tir et fin du geste dans les deux cas. Centre libre capté, centre trop profond laissé, centre sous pression repoussé. Sur le centre dévié par H08, le gardien déjà engagé ne récupère pas artificiellement le ballon et encaisse. Le ballon haut accessible est dévié alors que la frappe haute excentrée entre. Les 21 tirs par niveau partent à 24 studs, à trois vitesses et sur sept axes. La version livrée en arrête 7, 11 et 11 et encaisse 14, 10 et 10 buts. Ce sont des cas fixes, sans écran mobile. Les deux niveaux supérieurs font jeu égal sur cette grille. Ces chiffres ne prédisent pas un taux d’arrêt en partie libre.

**Corrections pendant les essais.** Un dégagement vers la touche a conduit à borner l’angle du dégagement par la largeur disponible. La sortie au sol filmée a montré que le gardien repartait vers l’attaquant. Il s’écarte à présent pour dégager. Sur une version intermédiaire, deux relances à la main percutaient A02 à 1,51 et 2,01 studs. Les tests après saut et après centre ont été rejoués après correction de la trajectoire depuis la main. Le ballon rebondit puis A02 contrôle dans les deux cas, comme le confirment les traces vidéo d4 et d7.

**Partie jouée.** Menu, configuration de La Couronne, lancement du match rapide, engagement, déplacement avec entrées virtuelles, pause, reprise et retour au menu. Retour du stade sur Automatique. Sur le client, 22 joueurs et trois officiels, 25 modèles habillés, aucun paquet de mouvement pendant la pause. Sur 52 échantillons de replay, 2 416 comparaisons, erreur de position maximale nulle. Aucune erreur affichée dans la console contrôlée. Sur le serveur Studio, 319 contrôles de jeu, engagement court, deux frappes en première intention, quatre annulations et réexécution des essais de passes.

**Essais hors rendu.** En ligne de commande Luau, trois matchs complets simulés (0–1, 0–2 et 1–1), 319 scénarios de jeu, 17 de gardiens, 27 d’IA, 14 contrôles de tampon de replay, six de présentation de séance de tirs au but. Les 23 exercices sont terminés sur chacune des deux configurations simulées. Compilation Luau, formatage StyLua et analyse Selene des fichiers modifiés sans erreur ni avertissement.

**Médias et limites.** Le troisième extrait de la galerie provient du match rapide lancé sur la construction livrée, avec une caméra de contrôle. Les deux premiers montages utilisent une copie de prise de vue avec les mêmes huit modules de jeu modifiés, des positions et impulsions initiales imposées et une caméra dédiée. Le gardien décide à vitesse normale. La copie de test et ses commandes sont exclues de la livraison. Le match visible dans Studio est une séquence, les trois matchs complets sont des simulations Luau. Aucun test avec manette physique, en ligne ou sur différentes machines, ni mesure comparative de FPS. L’équilibrage sur des centres en mouvement et des séries de secondes frappes reste à apprécier en parties libres.

## Version 2.33.0 · Passes et réceptions · 13 décembre 2026

**Protocole.** Dans Roblox Studio, exécution de tests/studio-passing.luau sur la 2.32.0 (c008ff8) en édition puis sur le serveur Play Solo de la 2.33.0. Match indépendant à 60 pas par seconde, même joueur H11 du club 1, même position et même graine dans chaque paire d’essais. La prise de balle est déterminée par les collisions du match. Les temps commencent après la frappe. Voir [les relevés](tests/results/studio-2.33.0.json), aussi fournis sous Mesures.json dans la galerie.

| Situation | 2.32.0 | 2.33.0 |
|---|---:|---:|
| Même direction, appui à 16 % puis 84 %, deux solutions | H10 puis H10 | H10 puis H09 |
| Temps de passe à 21 studs, appui à 16 % | 0,72 s | 0,57 s |
| Vitesse initiale à 36 studs, appuis à 16 % puis 86 %, studs/s | 50,09 puis 50,09 | 53,71 puis 68,33 |
| Temps à 36 studs, mêmes appuis | 1,27 s puis 1,27 s | 0,97 s puis 0,65 s |
| Passe à 49 studs, appui à 86 % | Trop courte | Contrôle en 1,07 s |
| Ballon dans l’espace, seul partenaire très décalé | Correction de 70,98° | Écart de 0,19° |
| Remise rapide vers le troisième joueur | Ordre expiré | Passe réussie |

**Portée.** 81 situations sans opposition croisent trois commandes, neuf distances de 10 à 70 studs et trois charges. Sur la 2.32.0, 51 passes avaient un destinataire et 30 restaient à ce joueur huit pas après le contrôle. Sur la 2.33.0, 59 avaient un destinataire et les 59 lui restaient. Les 22 autres frappes ne trouvaient personne à portée du dosage choisi. Ce chiffre ne représente pas un taux de réussite en match. Les tests ciblés couvrent aussi deux joueurs alignés, une ligne masquée, une solution hors-jeu, les trois niveaux d’assistance, des courses latérales et des appels symétriques, une balle piquée et un centre.

**Opposition.** Un seul défenseur actif dans 65 positions de départ face à la même passe au sol de 32 studs. L’IA a intercepté 41 ballons contre 46 auparavant. La passe accélérée réduit aussi son temps d’intervention. Le défenseur placé à 16 studs du passeur et 3 de la ligne coupe la trajectoire, celui à 11 de la ligne arrive trop tard. Dans un autre essai, une interception annule bien la remise anticipée. Ces résultats ne démontrent pas à eux seuls une hausse du nombre d’interceptions en match. Dans un essai séparé, le receveur s’est déporté de 9,33 studs à la commande. Sur 52 pas, écart maximal nul entre la balle et un témoin lancé avec la même vitesse sans aucun joueur.

**Corrections pendant les essais.** La première préparation des centres survolait la cible proche et certains appels en diagonale sortaient de la trajectoire. Correction de l’angle de la balle piquée et du point de chute. L’exercice de profondeur au clavier du club 3 a révélé une dérive latérale lorsque le receveur était déjà lancé. Sa course prime désormais davantage sur la diagonale du clavier. Aucun agrandissement du rayon de contrôle ni de la zone d’exercice.

**Play Solo.** Depuis le menu, match rapide à La Couronne avec 22 joueurs, engagement, passes en chaîne, passe dans la course, centre, tacle, interception, pause, reprise et retour au menu. Trois extraits distincts enregistrés au clavier virtuel. Une autre séquence, avec 115/90 ms de délai, 35/25 ms de variation et 0,5 % de pertes simulées par sens, a donné six passes reçues, engagement compris. Ping observé de 232 ms. Le rythme des commandes a été espacé pour ce test. Il ne prouve pas une absence de latence. Contrôle de 25 modèles et de 2 416 comparaisons de replay. Flux de mouvement interrompu en pause et 286 articulations retrouvées à la reprise. Réseau réinitialisé à zéro, stade automatique rétabli, aucun message à la dernière lecture de console.

**Régression.** Dans Studio, 319 contrôles de jeu, engagement court, deux reprises en première intention et quatre annulations. Tests isolés du module Input avec 16 pressions simulées clavier, souris et manette, plus l’annulation sur changement de joueur. Aucune manette physique testée. En dehors de Studio, tests/match-smoke.ps1 a terminé trois matchs simulés, 319 scénarios, 14 contrôles de replay, 6 de présentation des tirs au but, 27 scénarios IA et 17 gardiens. Les 23 exercices et les 8 étapes du tutoriel passent en visée continue avec le club par défaut et au clavier avec chacun des quatre clubs. Compilation Luau et analyse Selene sans erreur. Les extraits dans Studio ne couvrent pas un match intégral joué à la main.

## Version 2.32.0 · Conserver l’élan en conduite · 13 décembre 2026

**Comparaison.** Même H11 du premier club, 4-3-3, à pleine endurance au départ. Le serveur du place local 2.32.0 en Play Solo est comparé aux modules du place 2.31.0 (b697927) en mode édition. Pas de simulation de 1/60 s, sans opposition. Utiliser tests/studio-pace.luau et tests/studio-stride.luau. [Données et scénarios](tests/results/studio-2.32.0.json) également fournis sous Mesures.json dans le ZIP.

| Mesure | 2.31.0 | 2.32.0 |
|---|---:|---:|
| Course sans ballon, studs/s | 15,03 | 14,23 |
| Course avec ballon, studs/s | 13,67 | 12,94 |
| Sprint sans ballon, studs/s | 20,50 | 20,45 |
| Sprint avec ballon, studs/s | 17,86 | 17,47 |
| Temps pour atteindre 90 % de la pointe sans ballon | 467 ms | 517 ms |
| Retour du sprint à la course, direction maintenue | 150 ms | 283 ms |
| Même retour avec ballon | 117 ms | 250 ms |
| Distance de freinage sans ballon, direction relâchée | 2,93 studs | 2,99 studs |
| Correction de 5° en course, angle atteint au premier pas | 4,71° | 1,51° |
| Vitesse moyenne en alternant axe et diagonale avec ballon | 15,19 | 16,28 |
| Avance du ballon en course, dernière demi-seconde | 1,45 stud | 1,34 stud |

La sortie du sprint correspond au retour à moins de 0,15 stud/s de la course, fatigue incluse. En 100 ms le joueur effectue 4,42° du virage de 5°. La vitesse change dès le premier pas. Sur une inversion sans ballon, le freinage initial enlève 1,11 stud/s. Le marquage défensif donne 9,53 studs/s vers l’avant, 8,67 des deux côtés et 7,82 vers l’arrière. La première itération cassait l’élan à chaque changement de diagonale et ratait le portique de sprint du club 3. La correction réoriente une partie de l’élan sur les courbes sans modifier le seuil de l’exercice.

**Conduite et appuis.** Aucune perte en terrain libre sur 2 016 changements de cap en relâchant le sprint, 3 456 en le gardant et 512 slaloms. Les 96 contrôles isolés gardent le ballon 36 pas après contact. Le nombre cumulé de pas où la balle passe à plus de 0,15 stud derrière le joueur baisse de 308 à 272 sur les réceptions, mais passe de 556 à 561 en slalom. Un passage bref derrière le pied reste donc possible. Les 48 demi-tours de tests/pivot-studio.luau donnent une dérive maximale d’appui de 0,0032 stud sur les poses mesurées. Aucun de ces tests ne garantit le contrôle sous pression adverse.

**Parcours Play Solo.** Depuis le menu, arène libre au clavier virtuel, accélération, freinage, redémarrage, angle droit et inversion. Le joueur reste propriétaire sur les 72 relevés disponibles, avec 33 contacts de conduite. Deuxième séquence en caméra rapprochée temporaire de contrôle, 36 contacts et H11 toujours en possession à la fin. Séquence de match rapide à La Couronne avec 22 joueurs, 4 passes, 5 réceptions, 2 tacles et 17 contacts de conduite relevés à l’écran. Pause, reprise et retour au menu vérifiés. Les caméras normales restent celles du jeu en dehors du deuxième parcours d’arène.

**Réactivité en match.** Pression virtuelle sur D après engagement. Mesure sur le porteur au franchissement de 0,08 stud en vue client. Les résultats dépendent du débit d’images, du réseau et du moment d’arrivée de la commande.

| Essai | Ping observé | Première confirmation observée | Premier déplacement visible |
|---|---:|---:|---:|
| Local | 1,94 ms | 16 ms | 84 ms |
| Réseau dégradé A | 232,42 ms | 392 ms | 485 ms |
| Réseau dégradé B | 232,21 ms | 270 ms | 310 ms |

Retard simulé de 115/90 ms, variation de 35/25 ms et pertes de 0,5 % dans chaque sens. Les trois parcours ont retrouvé les 286 articulations après la pause, sans paquet Motion sur la fenêtre d’arrêt de 0,4 s. Les contrôles de tenue sur les 25 modèles et les 2 416 comparaisons du replay ont réussi sur le premier essai dégradé. Tous les réglages réseau sont revenus à zéro et le stade à son choix automatique. Console Studio vide au dernier relevé. **La latence du porteur reste sensible sous forte dégradation.** Ce test court ne mesure ni une amélioration réseau ni le délai d’une manette physique.

**Autres contrôles.** Dans Studio, 319 contrôles de jeu, engagement court, reprises de volée et annulations. Hors Studio, tests/match-smoke.ps1 a terminé trois matchs simulés avec mi-temps, buts, reprises, arrêts, pause et replay, les 319 scénarios, 14 contrôles du tampon de replay et 6 de présentation des tirs au but. Les séries Academy et Academy au clavier avec le club 3 ont chacune terminé 23 exercices et les 8 étapes du tutoriel. Les 27 scénarios IA et les 17 scénarios gardiens passent. Compilation Luau et Selene réussis. Aucun match complet au clavier dans Studio ni essai à la manette physique pour cette mise à jour.

## Version 2.31.0 · Appuis, élan et conduite · 13 décembre 2026

**Parcours.** Comparaison avec e54e9b2 (2.30.0). Même attaquant H11 du premier club, 4-3-3, endurance au maximum au départ. Mesures de simulation à 60 pas par seconde avec les vrais modules dans Studio, sans opposition, puis vérification des commandes par Play Solo. [Résultats complets](tests/results/studio-2.31.0.json) et copie Mesures.json dans le ZIP.

| Mesure sur la ligne droite | 2.30.0 | 2.31.0 |
|---|---:|---:|
| Course sans ballon, pic en studs/s | 17,23 | 15,03 |
| Course avec ballon, pic en studs/s | 17,23 | 13,67 |
| Sprint sans ballon, pic en studs/s | 22,20 | 20,50 |
| Sprint avec ballon, pic en studs/s | 22,20 | 17,86 |
| Temps pour atteindre 90 % du pic de sprint sans ballon | 383 ms | 467 ms |
| Freinage sans ballon après 1,5 s de sprint | 233 ms | 333 ms |
| Distance de freinage sans ballon | 2,19 studs | 2,93 studs |
| Avance moyenne du ballon en course sur la dernière demi-seconde | 1,82 stud | 1,45 stud |

**Démarrage et virages.** Le premier pas de simulation ajoute 0,86 stud/s sans ballon et 0,80 avec ballon en départ lancé au sprint depuis le repos. Après inversion, le premier pas enlève 1,12 stud/s dans l’ancien sens de course. L’inversion sans ballon demande environ 317 ms pour effacer la vitesse initiale et atteint 12,22 studs/s dans le nouveau sens au bout de 600 ms. Correction en seconde passe d’un très léger départ à contresens sur une coupe à 135 degrés. L’avance moyenne du ballon passe de 0,95 stud à la marche à 1,45 en course puis 1,86 en sprint. Ces valeurs sont des mesures sur ce joueur et ne remplacent pas une appréciation manette en main.

**Conduite isolée dans Studio.** tests/studio-pace.luau fait varier le moment du changement de direction sur 18 pas, quatre profils par club et quatre clubs. Les deux séries ont été rejouées sur les mêmes configurations. Quand le sprint est relâché, les pertes en terrain libre passent de 32 sur 2 016 à zéro. En gardant le sprint pendant la coupe, elles passent de 347 sur 3 456 à zéro. Écart horizontal maximal de 2,22 studs sur ces séries finales. Les pertes initiales se produisaient notamment quand la balle partait latéralement avant la touche suivante. La portée maximale d’intervention du pied n’a pas été augmentée. En opposition, les tacles et interceptions restent actifs.

**Appuis.** tests/pivot-studio.luau utilise désormais la vitesse de match et, quand le banc change la taille d’un modèle déjà assemblé, actualise ses références d’articulation pour reproduire le montage du jeu. Même procédure sur les deux versions. Les 48 cas à trois échelles et quatre phases de foulée passent. Dérive horizontale maximale de 0,0033 stud, écart vertical maximal de 0,0125 stud et au moins trois images d’appui mesurées sur la nouvelle version. Ce contrôle porte sur les périodes d’ancrage détectées. Les 72 coupes de tests/studio-turn-control.luau passent aussi.

**Arène libre dans Studio.** Ouverture par Continuer, Entraînement, Arène libre et Entrer. tests/studio-pace-input.luau utilise le clavier virtuel pour courir, accélérer, relâcher, repartir, tourner et inverser. Avant, perte au freinage, possession sur 27 des 73 états reçus. Après, possession sur 72 des 72 états, y compris au second passage filmé. Ce décompte porte sur les états reçus. La distance parcourue pendant les 1,2 s de sprint passe de 30,48 à 21,00 studs. L’ancienne arène libre n’utilisait pas la même allure que le match. Le clip rapproché utilise uniquement une caméra temporaire de contrôle, retirée après l’enregistrement. Les deux autres clips montrent les caméras normales.

**Match dans Studio.** Match rapide à La Couronne avec 22 joueurs et trois officiels. Engagement, déplacements, sprint, changement de joueur et opposition. Le clip comporte 18 touches de dribble, 5 passes, 4 réceptions et un tacle, toutes équipes confondues. Contrôle des 25 tenues, de 429 maillages et de 982 liaisons. Au ralenti, 2 416 comparaisons de poses, erreur de position maximale nulle et écart d’axe inférieur à 0,000085. Les 319 contrôles de jeu et le scénario de frappes en première intention passent côté serveur. Pause, reprise et retour au menu vérifiés. Rétablissement du stade automatique, du périphérique par défaut et des six valeurs de réseau initiales. Console finale sans message d’erreur du jeu.

**Réactivité et réserve.** Un contrôle initial des 286 articulations a échoué une fois sous latence puis réussi deux fois dans les mêmes conditions. Origine non établie. La durée de pression de la sonde dépendait de la cadence de rendu. Elle est désormais fixée à 640 ms au lieu de 38 images. Lors des deux essais à durée fixe, 286 articulations actives en jeu, rendues au moteur en pause et récupérées en reprise. Au passage en possession, premier déplacement de la racine supérieur à 0,08 stud observé après 80 ms en local et 308 ms à 229,5 ms de ping simulé. Délai entrant / sortant de 115 / 90 ms, gigue de 35 / 25 ms et pertes de 0,5 % par sens. Une seule mesure par profil à durée fixe. Ce délai inclut la réplication et le rendu. La commande physique et le délai d’un écran réel ne sont pas mesurés. Les cadences de Studio différaient entre les versions, donc aucune conclusion de gain de FPS.

**Hors Studio.** Compilation Luau, Selene et vérification Git. Trois matchs complets simulés en ligne de commande. Les 319 scénarios de jeu, 27 cas d’IA, 17 cas de gardien, 14 tests de ralenti et 6 de présentation des tirs au but passent. Deux parcours automatisés des 23 exercices et des 8 étapes du tutoriel réussis, dont un en mode clavier avec le troisième club. En cours de réglage, l’exercice de sprint bloquait au dernier portique à cause d’un seuil fixe. Le seuil est maintenant lié à la vitesse de course du joueur et exige toujours le sprint. Pas de match complet manuel dans Studio, de manette physique ni d’essai sur serveur distant pour cette passe.

## Version 2.30.0 · Réseau et fluidité du match · 13 décembre 2026

**Ce qui a changé.** Les mouvements fréquents n’ont plus à attendre la livraison fiable de toutes les poses précédentes. Les décisions, les contacts, le score, les intentions et les profils conservent leur chemin serveur. Le client reconstruit les mouvements articulés, absorbe les écarts entre arrivées et rapproche progressivement les changements de direction hors possession de la confirmation serveur. Le radar et l’enregistreur lisent les poses sans anticipation locale.

**Comparaison.** Roblox Studio Play Solo, place local, vue 1919 × 1079. Référence b45e993 puis reconstruction Rojo 2.30.0. Continuer, Match rapide, Configurer, La Couronne, Jouer, entrée passée, 22 joueurs et trois officiels. Réglages appliqués avant l’engagement, stabilisation 2,35 s puis tests/studio-network.luau sur le client. Passe E puis alternance D et A toutes les 0,85 s. Sept secondes par échantillon, sans vidéo. Les relevés incluent tout le trafic vu par le client. Les actions de l’IA et les occasions de jeu ne sont pas strictement identiques. Une paire par profil et un contrôle de répétabilité sur la connexion instable. [Données brutes et profils de scripts](tests/results/studio-2.30.0.json), également dans Mesures.json dans le ZIP.

| Profil entrant / sortant | Ping moyen en ms | Réception en Ko/s | Envoi en Ko/s | FPS | Temps d’image p95 en ms | Intervalle ballon p95 en ms |
|---|---:|---:|---:|---:|---:|---:|
| Aucun délai ajouté | 1,9 → 1,5 | 231,3 → 152,0 | 20,7 → 6,0 | 58,46 → 58,58 | 21,03 → 18,49 | 31,72 → 19,99 |
| 75 / 75 ms | 153,3 → 153,7 | 219,8 → 166,1 | 22,0 → 5,8 | 58,66 → 58,33 | 20,53 → 18,83 | 25,71 → 23,49 |
| 115 / 90 ms, gigue 35 / 25 ms et pertes 0,5 % par sens | 226,5 → 231,2 | 244,8 → 163,1 | 25,8 → 5,8 | 59,00 → 58,10 | 19,59 → 22,63 | 36,99 → 24,01 |

**Interprétation.** Le p95 est le seuil sous lequel se situent 95 % des observations. L’intervalle ballon mesure l’écart entre changements de position dépassant 0,001 stud, hors déplacements de 4 studs ou plus et pauses de 240 ms ou plus. En connexion instable, 216 images sur 413 montraient un déplacement, contre 370 sur 407 après. Les positions identiques successives de la racine du joueur sélectionné passent de 149 à 11. Ces compteurs incluent les arrêts naturels et ne mesurent pas la latence des commandes. L’âge apparent moyen du message State passe de 181 à 148 ms, avec encore un maximum de 389 ms. Il dépend des horloges de Studio.

**Coût et limites.** Sur des profils Luau distincts d’environ trois secondes, la préparation des poses serveur passe de 226,6 à 116,3 ms cumulées, encodage inclus. La simulation reste voisine de 33 ms cumulées. Les relevés inclusifs ne s’additionnent pas. La lecture locale a un coût mesuré de 246,6 ms en trois secondes, contre 450,3 ms avec C0, 716,3 ms avec Transform et 312,9 ms avec les déplacements groupés sans réduction hors champ lors des prototypes. Sur le premier essai instable, le p95 rendu CPU passe de 5,05 à 13,96 ms, le p95 GPU de 10,74 à 10,43 ms. Le pic d’image local augmente de 30,10 à 37,68 ms. La baisse de trafic ne se traduit donc pas par une hausse des FPS. Les mesures globales de mémoire Studio varient fortement entre sessions et ne permettent pas d’isoler la mémoire des pistes.

**Essais supplémentaires dans Studio.**

- Deuxième passage instable à 231 ms, 58,16 FPS, 165,8 Ko/s reçus, p95 ballon 24,36 ms et p95 image 23,69 ms. Un essai plus sévère à 301 ms de ping, réglages 145 / 125 ms et gigue 45 / 38 ms, atteint 58,21 FPS et un p95 ballon de 24,61 ms. La valeur de pertes relue est de 0,5 % par sens, plafond du simulateur. Aucun test de réseau complet à 2 %.
- tests/studio-motion-outage.luau, LocalScript temporaire pendant le jeu après la première passe, sous le profil instable. En plus du simulateur, 12 paquets de poses sur 598 ignorés à la réception et 65 écartés durant une coupure de 440 ms. Les 22 pistes ont rendu la main au moteur, puis les 22 ont repris dans la même période. Cette injection ne coupe pas les commandes ni l’état fiable. Un premier lancement de la sonde avant la passe n’avait aucune trame et a été recommencé en jeu actif.
- tests/studio-motion-live.luau depuis le coup d’envoi. Avec délai fixe puis instable, confirmation de la commande observée après 179 et 274 ms. Les 286 articulations sont pilotées en jeu, rendues à Roblox en pause et à nouveau pilotées après Continuer. Zéro trame de mouvement pendant les 400 ms de pause mesurées. Retour au menu par le bouton du jeu. tests/studio-motion-resume.luau a confirmé le rejet d’une ancienne période, d’un numéro non entier et d’une direction non finie, puis la prise en compte du numéro 1001 sans retour à 1000.
- tests/studio-preview-observer.luau, sonde locale temporaire. 36 images avec anticipation avant confirmation, maximum de 0,3464 stud. Aucun décalage mesuré sur le porteur. Les délais de cette sonde correspondent à des appels internes, sans chronométrage physique de la touche jusqu’à l’écran.
- tests/studio-motion-codec.luau, 960 repères synthétiques, erreur maximale de 0,00614 stud et 0,000977 radian, paquet maximal de 947 octets. Vérifications de l’ordre, des doublons, du placement instantané en reprise, de l’interpolation, du maintien et de la sortie de phase.
- Contrôles Studio du ralenti sur 2 416 comparaisons de poses, écart de position nul et écart d’axe maximal de 0,000081. Vérifications du HUD en pause et après reprise, des articulations et de la caméra. Entraînement lancé depuis l’accueil, arène libre en jeu et aucun paquet Motion. Retour au menu, stade automatique et six paramètres de simulation réseau rétablis. Scénarios de profils, engagement et 319 cas de jeu exécutés aussi dans Studio.
- **Réserve visuelle.** Le contrôle des maillots a échoué une fois sur A07 après des lancements répétés. La console signale un budget EditableImage épuisé. Quatre nouveaux lancements et le contrôle après coupure retrouvent 25 tenues texturées, 429 maillages et 982 liaisons. L’incident mémoire reste à reproduire sur une session longue. Il n’est pas considéré comme corrigé.

**Hors Studio.** Compilation Luau, Selene et vérification Git. Trois matchs complets simulés en ligne de commande et 319 scénarios de jeu, 27 cas d’IA, 14 contrôles de ralenti et 6 de tirs au but. Les essais interactifs dans Studio sont des séquences courtes. Aucun match entier sous latence, serveur public, test simultané à plusieurs clients ou essai de connexion internet réelle sur des machines distantes. Les clips de jeu avec son ont été enregistrés séparément. La cible de 60 FPS constants n’est pas démontrée.

## Version 2.29.0 · Finitions et contrôle qualité · 13 décembre 2026

**Parcours réel dans Studio.** Play Solo local lancé depuis la recommandation de démarrage, navigation par les boutons du jeu puis configuration d’un match rapide à La Couronne. Vesper Rive 0–3 Forge d’Onyx. Durée active réglée sur une minute, avec deux mi-temps, temps additionnel, trois buts et deux passages par la pause. La première pause a interrompu la séquence après un but. La seconde a été déclenchée en jeu actif. Le test ouvre les remplacements, revient à la pause et reprend sans effectuer de changement. À la fin, clic sur Retour au menu et rétablissement du stade automatique et des quatre minutes. Les commandes ont été envoyées par les entrées virtuelles de Studio, avec des intervalles sans intervention. Le score ne mesure donc pas l’équilibrage.

### Défauts observés et retestés

| Observation initiale | Modification | Vérification |
|---|---|---|
| Le panneau du tunnel coupait le texte derrière Retour. Un maillot et un badge apparaissaient derrière le joueur du vestiaire. | Axe du tunnel abaissé, casier derrière le joueur dégagé, code du club placé sous le numéro. | Comparaison des captures avant et après sur les deux pages. |
| Nom tronqué sur téléphone, décor visible dans les marges, visage décentré, légende sur la tête à l’accueil vertical. | Taille du nom adaptable, marge du portrait étendue à la surface physique, cadrage adapté à la hauteur disponible, lieu retiré sur l’accueil vertical. | Premier contrôle de hauteur insuffisant. Ajout du test horizontal sur cinq poses. Après un premier échec en portrait, focale élargie pour la petite photo de l’équipe, puis nouvelle passe réussie. |
| Le clavier n’avait qu’un pixel de marge. | Contour SVG resserré, touches recentrées et seuil harmonisé avec le test Studio. | Atlas réel de 30 pictogrammes, quatre tailles par pictogramme, minimum mesuré de 3 px dans les cellules de 64 px. |
| Temps d’attente avant le contenu du vestiaire et de l’équipe. | Durées de déplacement raccourcies, approche finale et fondu synchronisés. | 26 états de navigation, 16 contrôles de mouvement, 16 contrôles caméra sur 68 images en mouvement. Contrôle du flou et de la couche de sortie après interruptions. |
| Score et radar visibles derrière la feuille de match et les remplacements. | Même règle de visibilité à la réception des états et au rendu. | Sur 8 431 images suivies, aucun affichage simultané des deux couches. 95 images contrôlées dans le scénario ciblé avec retour effectif du HUD. |

### Mesures et portée

Données brutes dans [le relevé de la session](tests/results/studio-2.29.0.json). Même parcours par clics, de Match rapide à Carrière manager, Carrière joueur puis Mon équipe. Délai en ms jusqu’à la page interactive sous 25 % de transparence puis jusqu’à la fin du fondu. Un passage par version, sans enregistrement.

| Arrivée | 2.28.0, lisible / fin | 2.29.0, lisible / fin |
|---|---:|---:|
| Manager | 1 223 / 1 306 | 1 052 / 1 134 |
| Joueur | 1 443 / 1 525 | 1 113 / 1 196 |
| Équipe | 1 555 / 1 622 | 1 089 / 1 172 |

Trois départs de match par série, sept secondes chacun, sans vidéo. Un Studio, vue 1 919 × 1 079, La Couronne, 22 joueurs et trois officiels. FPS calculés sur la durée totale, P95 moyen des trois fenêtres. Les actions et l’état des caches changent selon les parties.

| Série | FPS | P95 moyen en ms | Maximum en ms | Images au-delà de 33 ms |
|---|---:|---:|---:|---:|
| Témoin 2.28.0 | 57,14 | 22,79 | 231,87 | 3 |
| Passe intermédiaire | 57,26 | 23,43 | 137,57 | 3 |
| Construction livrée | 58,45 | 20,66 | 30,70 | 0 |

Les trois dernières fenêtres ne prouvent ni un gain durable ni la disparition des pics. Il reste à isoler les valeurs extrêmes sur une longue session en client autonome. Les vidéos sont encodées autour de 30 images/s et ne servent pas à mesurer le moteur.

### Contrôles complémentaires

- Écrans de la livraison dans le simulateur de Studio. Les surfaces utiles exactes sont 1 919 × 1 079 et 2 559 × 1 440 pour les préréglages HD et QHD, 750 × 381 et 401 × 778 pour le téléphone, 1 179 × 819 pour la tablette. 3 296 assertions de présentation sur ces cinq parcours, dont plusieurs vérifications du même élément. Contrôles par souris virtuelle ou focus clavier sur mobile. Les captures montrent les douze vues de menu, les deux orientations du téléphone et la tablette.
- 150 vérifications des boutons et sons, 71 de navigation à la manette par injection dans le gestionnaire du client. Changement de joueur, tacle et lob vérifiés par événements simulés. Aucune manette physique ni entrée tactile réelle.
- Projection statique de la caméra sur 7 020 cas sans sortie du cadre testé. Tenues chargées sur les 25 acteurs, 429 maillages et 982 liens. 282 articulations comparées sur 22 joueurs. Erreur angulaire maximale de 0,00070 rad environ. Sur le dernier contrôle, sept joueurs en ombres complètes et quinze en ombres principales.
- Ralenti sur mouvement réel de balle. 52 échantillons, 2 416 comparaisons de poses, écart de position nul et écart d’axe maximal inférieur à 0,00008. Le clip du but montre le début du ralenti. Un test des tenues lancé trop tôt a signalé un replay en cours, puis a réussi après libération des doublures.
- Studio serveur, 319 scénarios ciblés, engagement court, reprises de volée et annulations. Profils sur stockage de test, raccourcis restaurés, progression joueur et manager au tour 2 et refus de conflit. Hors Studio, trois simulations complètes sur les trois niveaux, 319 scénarios, 14 contrôles de mémoire du replay, six de présentation des tirs au but et 27 situations d’IA.
- Console relue. Les échecs de contrôle de l’icône et de présence du replay ont été retestés. Une commande d’inspection visait un enfant Duree inexistant. Le contrôle a ensuite utilisé DureeValue et DureeNext. Aucune erreur du jeu relevée sur la construction livrée.
- Limites de cette passe. Pas de reconnexion sur serveur publié, de saison entière, de validation manuelle des 23 exercices, de couverture exhaustive des gestes, contacts, pénalties, animations ou angles des quatre stades. L’absence de défaut sur les séquences observées ne vaut pas validation de ces autres parcours. Aucun achat ni changement de mode de jeu.

## Version 2.28.0 · Audit de fluidité · 13 décembre 2026

**Résultat mitigé.** Le temps de script des tribunes, des articulations et de la présentation baisse, mais les séries de référence et de livraison ne démontrent aucun gain de FPS global. La machine a fini par avoir cinq instances de Studio ouvertes et environ 1 Go de RAM disponible. Une session concurrente a également fonctionné en Play. Ces facteurs rendent une comparaison stricte du débit d'images impossible. Le jeu reste à tester sur un client indépendant.

### Environnement et protocole

Ryzen 5 5500, 16 Go, GeForce RTX 5050, Studio Play Solo, HD 1080 (1 919 × 1 079), La Couronne, 22 joueurs et trois arbitres, niveau 2. Trois départs de 7 s après la première passe, sans enregistrement. Le deuxième essai de référence inclut neuf états de but en fin de fenêtre. FPS cumulés sur les trois fenêtres et moyenne de leurs percentiles. Les profils et les mesures Windows sont pris à part. Les premiers relevés exploratoires ont alterné entre environ 53 et 136 FPS. Ils restent consultables dans [les données de l’audit](tests/results/studio-2.28.0.json).

| Trois engagements de 7 s | 2.27.0 | Première passe | 2.28.0 |
|---|---:|---:|---:|
| FPS cumulés | 59,05 | 56,80 | 53,50 |
| Temps d’image P95 moyen (ms) | 19,21 | 23,06 | 31,05 |
| P99 moyen (ms) | 24,61 | 27,77 | 37,85 |
| Pire image (ms) | 41,70 | 69,44 | 60,40 |
| Images au-delà de 20 ms | 33 | 103 | 182 |
| Images au-delà de 33,33 ms | 3 | 8 | 49 |
| Rendu CPU moyen (ms) | 5,60 | 6,42 | 7,69 |
| Rendu GPU déclaré (ms) | 0,346 | 0,235 | 0,537 |
| Heartbeat (ms) | 0,168 | 0,193 | 0,216 |
| Pas physique (ms) | 0,050 | 0,055 | 0,067 |
| Appels de dessin de scène | 140,4 | 141,1 | 140,4 |
| Triangles de scène | 493051 | 499626 | 512764 |
| Triangles de la passe des ombres | 1132392 | 1117732 | 993047 |
| Réception (Ko/s) | 351,53 | 335,25 | 332,26 |
| Envoi (Ko/s) | 25,83 | 24,11 | 23,61 |
| Mémoire Stats en fin de fenêtre (Mo) | 2172,6 | 1925,2 | 3087,4 |
| Textures (Mo) | 45,4 | 39,0 | 38,7 |
| Maillages (Mo) | 8,2 | 9,8 | 8,2 |
| CPU du processus Studio (%) | 13,74 | 13,03 | 12,98 |
| Moteur 3D GPU du processus Studio (%) | 15,00 | 16,45 | 16,18 |

| Coût inclusif Script Profiler sur 3 s (ms) | 2.27.0 | Première passe | 2.28.0 |
|---|---:|---:|---:|
| Animation des tribunes | 77,95 | 13,37 | 15,19 |
| Déformation locale des tenues | 58,42 | 48,69 | 50,93 |
| Enregistrement du replay | 36,01 | 26,99 | 29,19 |
| Présentation serveur | 360,81 | 273,86 | 320,25 |
| Écriture des articulations | 223,81 | 165,44 | 189,27 |
| Simulation serveur | 32,15 | 29,85 | 37,49 |

| Ouvertures individuelles · FPS / P95 / maximum (ms) | Essai 1 | Essai 2 | Essai 3 |
|---|---:|---:|---:|
| Référence | 59,58 / 19,02 / 26,98 | 58,17 / 19,77 / 41,70 | 59,39 / 18,84 / 22,56 |
| Intermédiaire | 58,52 / 18,92 / 69,44 | 59,18 / 19,15 / 27,13 | 52,70 / 31,10 / 37,26 |
| Livraison | 56,82 / 27,68 / 36,24 | 56,31 / 28,51 / 49,94 | 47,37 / 36,96 / 60,40 |

### Interprétation et vérifications

- Script Profiler Studio à 4 kHz sur le client et le serveur, via ScriptProfilerService. Les valeurs sont inclusives. La fenêtre Script Performance n’a pas été utilisée séparément. MicroProfiler via LibMP sur une copie de 2.27.0 instrumentée et sur les constructions suivantes. En 2.28.0, l’IA prend en moyenne 132 µs par appel sur quatre appels et le ballon 15 µs sur 31 segments. Échantillon court. Sur une fenêtre distincte de la version intermédiaire, le plus gros intervalle a atteint 62,93 ms et Present a atteint 19,85 ms. Les maxima peuvent concerner des images différentes.
- Au menu, 36 instantanés en 3 s avant, 4 après. La simulation reste à 60 Hz en jeu. Les mesures de la carte 3D Windows et les temps GPU de Studio sont indépendants. La médiane GPU de Studio est souvent nulle. Aucune conclusion de saturation du GPU.
- Scene Analysis a recensé 920 groupes de public et 980 pièces sans contacts dans les tribunes. Les 23 lumières de l’arène sont sans ombres locales. Retirer provisoirement la projection des corps dans une copie ramène la passe des ombres vers 235 423 triangles contre 1 011 268 initialement. Seuls les petits détails ou les silhouettes très lointaines perdent leurs ombres dynamiques dans le réglage équilibré. Le tas Luau attribué aux scripts du jeu passe de 10 676 134 à 10 864 563 octets. La mémoire totale Studio inclut bien plus que ce tas.
- Contrôles effectués hors mesure avec les maillages chargés. Mesure des 282 liaisons de déformation, écart maximal de 0,00070 radian. Chargement d’un ancien profil et sauvegarde du niveau élevé dans un stockage simulé. La vérification Luau hors Studio couvre trois matchs, 319 situations, 14 contrôles de tampon de replay, six scénarios de séance de tirs et 27 cas d’IA. Les séances chronométrées de Studio n’étaient pas des matchs complets.

## Version 2.27.0 · Avant le coup d’envoi · 13 décembre 2026

**Place livré** — `build/PleinAxe-v2.27.0.rbxl` par Rojo, SHA-256 `50E1E2C320286AECCF13F3199E745418807EE2A63D950A5146B4BDBEE278511C`. Point de départ 1e3008a. Le place distribué est la construction normale, sans service HTTP de test ni attente de capture.

### Mesures et contrôles dans Roblox Studio

- Deux démarrages Play Solo sans attente ajoutée ont résolu les 12 étapes sans repli. Temps entre le montage de la fenêtre et la recommandation de 3,20 s et 3,42 s. Mesures locales avec plusieurs fenêtres de Studio, incluant la réplication. Ce ne sont pas des mesures de connexion sur Internet.
- Pour filmer la première seconde avec l’outil de Studio, une copie de travail a attendu le début de l’enregistrement avant d’exécuter Boot. Le client ordinaire a démarré 280 ms après, avec une demande de profil retardée de 3,55 s. Compteur observé à 3, 8, 10, 11 puis 12. Il a attendu à 11/12 de 0,93 s à 4,16 s, puis le conseil manette est apparu à 4,24 s. Deux conseils de jeu distincts. Aucune valeur de progression injectée. La console de l’outil a signalé sa réinitialisation de caméra après cette mesure. Les préfixes de test ont été retirés avant les essais et prises ordinaires.
- Le texte de la recommandation tient dans son cadre. Les boutons ne se chevauchent pas. Essais de clic, validation, désactivation et réactivation de la case, flèches, Entrée, Espace, DPadRight et ButtonA virtuels. Le menu est resté bloqué pendant le message et la validation n’a pas lancé de match. Contrôle visuel sur fenêtre 2531 × 1124, simulateur HD 1080 (vue 1919 × 1079), iPhone 13 et iPad en paysage. Correction d’une coupure de dégradé en grand écran et agrandissement du panneau sur écran court.
- Match rapide au Méridien par Configurer puis Jouer, entrée des équipes, engagement et retour. Départ des premiers appuis au centre des Rives, tutoriel guidé et arène libre, pause et retour depuis ces modes. Création des carrières joueur et manager, arrivée dans chaque espace, puis lancement de leur journée aux Saules. Les transitions ont déclenché leur fondu environ 0,45 à 0,82 s après le clic dans les séquences filmées. Un premier clic automatisé lors du déplacement vers le vestiaire a précédé l’activation du bouton. La tentative de retour a donc échoué dans le script de test. Nouvelle validation après présentation du vestiaire, match et retour réussis. Pas d’erreur du jeu dans la console des dernières sessions.
- 319 scénarios serveur dans Studio. Le test studio-profiles vérifie le booléen absent d’un ancien profil, son enregistrement et sa relecture, les réglages existants et la conservation des deux carrières. Compilation Luau et analyse Selene des fichiers changés, y compris les trois modules de données. Aucune erreur ni alerte.

### Reconnexion locale reproductible

Créer une copie avec `tests/build-profile-studio.ps1`. Lancer `python tests/profile-studio-store.py --file build/lancement227/profil-vierge.json` avec un chemin de test neuf. Ouvrir la copie locale et exécuter `tests/studio-arrival.luau` côté client au premier message. Le test coche la case et valide. Fermer Play, puis le relancer sur la même copie avec le service local toujours ouvert. Ne pas publier cette copie.

Résultat mesuré sur la copie Profil227, stockage persistant limité à la boucle locale. Première arrivée en 3,11 s, 12/12, conseil visible. Écriture vérifiée de hideControllerTip à true. Deuxième arrivée en 3,00 s, 12/12, fenêtre masquée, menu actif, commandes disponibles. Console sans erreur. Service de test arrêté après contrôle.

**Limites** — aucune lecture ou écriture sur un DataStore de production. Pas de test sur une manette physique, un téléphone réel ou un compte avec les API Mesh / Image désactivées. Les profils Studio ordinaires restent temporaires. Cette vérification cible les lancements et les retours, pas des saisons ou des matchs entiers.

## Version 2.26.0 · Caméras et reprises · 13 décembre 2026

**Version de référence** — commit 2db2837. Place local Rojo `build/PleinAxe-v2.26.0.rbxl` (SHA-256 `4F697ED00E00FA78DFCB65627A1E768A07F1585EA2F125332DFA8170E5516C67`). Match rapide, stade Méridien, Play Solo, simulateur HD 1080, fenêtre 1919 × 1079. Le dossier contient les prises de cette construction. Les situations préparées utilisent une copie du serveur avec un BindableEvent local exclu du place livré. Le banc replace les joueurs et le ballon, règle la période ou déclenche l’action, puis laisse le moteur de match et la caméra du jeu faire le reste.

### Lecture de l’action

- **Même point au milieu** — segment vertical de 5,3 studs projeté à la position du joueur sélectionné, vue Télévision standard. Médiane de 39,30 px sur 36 images avant et 86,28 px sur 35 images après. Le champ passe de 46 à 38 degrés. L’écart de taille varie avec le côté du terrain et la vitesse.
- **Bords et corners** — inspection des quatre coins, des deux corners à droite et du six mètres. Pas de vide aperçu sur ces plans. Joueur et ballon cadrés dans les quatre prélèvements en bord de terrain. Le bandeau de reprise a été décalé sous le score pour libérer le tireur. Un poteau sortait du cadre dans un cas portrait serré, corrigé pendant les essais.
- **Projections mathématiques côté client** — 7 020 configurations (13 situations, 3 vues, 3 hauteurs, 3 reculs, 5 zooms, formats 16/9, 4/3, 21/9 et 9/16). Aucun ballon ni poteau testé hors cadre. Réponse au déplacement testée à 30, 60 et 120 Hz. Ces projections ne simulent ni les obstacles ni toutes les trajectoires. Validation du format de profil historique et du réglage de focale.
- **Plans** — entrée 4,65 s, mi-temps 2,65 s et fin 2,98 s. L’habillage de jeu est effacé pour les plans rapprochés, en conservant les commandes de scène et le résultat.

### But, ralentis et interruptions

- **But filmé** — départ préparé avec conduite au clavier virtuel et tir via performKick. Sur les mises à jour reçues, entre la confirmation et la disponibilité du coup d’envoi, 7,85 s avant et 5,54 s après, célébration et replay inclus. Lors d’un autre essai, Entrée pendant le replay a donné la phase d’engagement en 70 ms et une reprise prête en 579 ms, score inchangé, adversaire au centre. Sur une construction intermédiaire avec replays désactivés dans les paramètres, reprise prête en 3,02 s. Valeurs locales, pas des garanties de latence réseau.
- **Fidélité** — mouvement de l’acteur H11 et du ballon sur 52 échantillons, 2 416 comparaisons de poses à une interpolation des trames sources. Erreur maximale de position mesurée nulle et écart maximal sur les composantes d’orientation de 0,000078. Autre but, contrôle des doublures sur 129 images de replay, ballon cadré 129 fois, 821 liaisons, 24 os de vêtement animés, dérive inférieure à 0,000075 stud. Ces mesures concernent les poses échantillonnées. Au raccord du but filmé, le relevé de la scène réelle compte deux images avec la balle hors champ et trois avec le sélectionné hors champ sur 110 hors scène déclarée. Les événements répliqués et l’image rendue peuvent arriver sur des images différentes. La visibilité des copies pendant le ralenti est contrôlée séparément.
- **Horloge** — touche tenue 10,006 s au chronomètre réel dans Studio, progression affichée de 1 à 11 s, même identifiant de reprise. Après la relance par E, jeu actif et horloge accélérée à 36 s à la fin du prélèvement. Banc serveur sur la construction finale, cinq types de reprises (touche, corner, six mètres, coup franc et hors-jeu), avec et sans passage. Dix réussites sur dix, +10 s en 600 pas de simulation hors pause, pause neutre, même tireur au contact et accélération rétablie. Test du passage de but avec identifiant périmé, anticipé ou répété. Aucun rattrapage artificiel de la durée passée.
- **Mi-temps** — six mètres suivi de l’engagement adverse. Le gardien restait sélectionné à 97 studs du centre et sortait du cadre sur 172/172 images. Après correction, le joueur de champ et le ballon sont dans le cadre sur 171/171 images de la reprise, horloge à 45:00 jusqu’au départ. Le test de non-régression couvre aussi le maintien du joueur verrouillé en carrière.
- **Fin et fautes** — score 2–1 et dernière seconde préparés, plan sur les deux réactions, écran de résultat et retour au menu. Lors d’un enchaînement forcé mi-temps puis fin, l’arbitre a brièvement traversé le premier plan. Ce passage n’a pas été reproduit lors du second essai isolé. Un montage de tacle différé de 2,1 s a manqué sa cible dans une copie intermédiaire. L’extrait du coup franc part donc d’une décision de faute préparée et valide le cadrage et la remise en jeu, pas le diagnostic du contact.

### Match lancé sans banc de test

Trois passages après retrait de PitchSample (absence contrôlée dans ServerStorage). Paramètres → Caméra et stade, Haute / Proche / Serré, puis rétablissement des trois valeurs Standard. Match rapide → Configurer → Jouer. Entrée complète et passage de l’entrée. Engagement, déplacements, changement de direction, passes, dribbles et tacle visibles dans les événements de contact. Pause → Caméra → Continuer, trois fois, champs mesurés à 44° en Tactique, 40° en Tribune et 38° en Télévision. Retour par Pause → Retour. Console sans message lors des dernières sessions.

Temps par image relevés via RenderStepped, sans enregistrement vidéo pendant les mesures. Les séquences sans banc ont inclus deux tirs au filet avec replays automatiques.

| Essai | Images | Médiane | 95e centile | Maximum |
|---|---:|---:|---:|---:|
| Direct, premier passage | 378 | 17,06 ms | 32,75 ms | 60,00 ms |
| Replay, premier passage | 123 | 20,73 ms | 26,47 ms | 31,50 ms |
| Direct, après changement des vues | 620 | 16,82 ms | 20,32 ms | 230,78 ms |
| Direct, dernier passage | 847 | 16,70 ms | 19,04 ms | 33,52 ms |
| Replay, dernier passage | 123 | 19,97 ms | 28,14 ms | 33,44 ms |

Un pic de 231 ms est resté isolé en jeu direct, sans preuve de son origine. Sur les 1 030 dernières images (dont 60 autour du contact filet), aucune au-delà de 45 ms. La lecture du replay reste plus coûteuse que le jeu courant. Plusieurs fenêtres de projet Studio étaient ouvertes, une seule en Play. Ces mesures locales ne garantissent pas une cadence fixe.

**Contrôles automatisés.** StyLua, Selene sans avertissement, compilation Luau et construction Rojo. 319 contrôles côté serveur Studio. Avec tests/match-smoke.ps1, trois matchs complets simulés en ligne de commande, 319 scénarios, 14 tests du tampon de 194 images (1 909 736 octets) et 6 de présentation des tirs au but. Trois seuils de mi-temps du test historique dérivent maintenant de la durée configurée.

**Limites.** Séquences ciblées dans Studio et entrées virtuelles. Aucun match entier joué manuellement dans Studio, aucune manette physique, aucune vérification sur téléphone réel ou en session publiée. La couverture visuelle porte sur Méridien. Les autres enceintes, les changements extrêmes de direction sur petit écran et une reconnexion réelle avec le nouveau réglage restent à contrôler. Aucun média externe ajouté.

## Version 2.25.0 · Appuis et enchaînements · 13 décembre 2026

**Construction vérifiée** — `build/PleinAxe-v2.25.0.rbxl` par Rojo, `default.project.json`. SHA-256 `D852DA51D7BEC1D9722A7FA5CA164749CDB8366BC4F3BF2E341C375097784127`. La comparaison part du commit 73e4885. Essais locaux dans Studio en HD 1080, vue mesurée à 1919 × 1079, match rapide au stade Méridien. Les essais préparés utilisent une copie avec un BindableEvent dans ServerStorage, jamais intégré au place livré. Deux départs en match normal après retrait du banc, vérification de son absence, arrêt et relance du Play.

### Diagnostic et résultats comparés

| Mesure locale | 2.24.0 | 2.25.0 |
|---|---:|---:|
| Positions distinctes du joueur contrôlé par seconde en course | 30,3 | 56,8 |
| Positions distinctes du ballon par seconde | 30,0 | 56,4 |
| Pression de D au premier mouvement visible, moyenne | 59,9 ms | 42,1 ms |
| Inversion après sprint, commande à la première position en sens inverse | 391 ms | 300 ms |
| Distance de freinage après relâchement en retour de course | 2,21 studs | 1,93 stud |
| Confirmation à l’écran de l’état du nouveau joueur, sans latence ajoutée | 73,2 ms | 21,7 ms |
| Même changement avec 35 ms par sens | 148,1 ms | 90,8 ms |
| Dérive maximale de l’appui en pivot à 60 Hz | 0,0067 stud | 0,0033 stud |
| Hauteur maximale mesurée en appui à 60 Hz | 0,0296 stud | 0,0183 stud |

Le compteur de positions utilise l’ancrage du joueur (PoseIndex 6) et le centre du ballon à chaque RenderStepped. Deux essais avant, quatre après, environ 1,58 s de course chacun. Séquence D, ajout de Maj, inversion vers A puis relâchement. Cette fréquence mesure les changements de transformée visibles dans Studio. Le rendu tournait déjà autour de 60 images/s. Le mouvement était auparavant publié une image sur deux. Les nouvelles séries vont de 54,1 à 59,9 mises à jour/s pour le joueur. Sur certaines images, le déplacement peut encore atteindre deux pas de simulation (0,74 stud à pleine vitesse). Les joueurs éloignés sans action alternent entre deux groupes.

Le changement se mesure entre la pression de Tab et le premier état serveur reçu côté client avec un autre joueur sélectionné. Dix changements par version et par réglage. Sur la version finale, le joueur annoncé correspond 20 fois sur 20. Maximum 29 ms en local et 104 ms sous latence. Ping simulé mesuré à 73,6 ms, paramètres réseau rétablis à zéro. Un essai Tab puis V dès l’image suivante a déclenché le tacle de H10, suivi de sa récupération. LB en défense, tacle, combinaison de lob et changement court en attaque testés par injection des événements de boutons dans Input. Aucun test sur manette physique.

### Physique et animation

- Lors du réglage, les 18 freinages en sprint perdaient le ballon en terrain libre. Après correction, 18 arrêts, 18 virages à 90°, 18 à 135° et 18 à 180° conservent le ballon sur les parcours isolés. Écart maximal centre du joueur / ballon de 2,41 studs. Un adversaire peut toujours intercepter.
- Le test de pivot Studio à allure de match a été joué pour 48 combinaisons à 30 Hz puis les mêmes 48 à 60 Hz. Les 96 passent. À 30 Hz, dérive maximale 0,0033 et hauteur 0,0126 stud. À 60 Hz, l’ancienne version dépassait 0,025 stud de hauteur sur certains cas. Les mesures couvrent les phases verrouillées du pied d’appui.
- En réception, commande relâchée à 5,52 studs, passe à +204 ms ou tir à +230 ms. Au contrôle précédant ces gestes, distance du centre du crampon le plus proche au point de contact de 0,90 et 0,69 stud. Au départ du ballon, 0,62 et 0,55 stud. À 7,57 studs sur la même trajectoire, l’ordre trop précoce a expiré et le joueur a contrôlé sans frapper. Les 180 ms s’appliquent au début du geste, avant sa phase d’armé.
- Le premier match ordinaire a montré un partenaire à 28,8 studs et une passe courte qui s’épuisait avant lui. Après correction, un soutien à dix studs reçoit la passe H10 vers H07. Vérifié ensuite sans banc, avec prise de balle, conduite et passe vers H06 sous pression.
- Gardien A01 filmé sur trois trajectoires imposées au départ. Deux plongeons opposés avec déviation puis rebond et une prise basse. Le déplacement, la décision de parade et la résolution du contact sont ceux du jeu. Les trois tirs produisent chacun un événement d’arrêt.
- En Studio, 22 joueurs, 286 moteurs et 22 maillots animés détectés. Pause, retour au menu et relance depuis Match rapide validés, console sans erreur relevée.

### Temps de rendu hors enregistrement

| Échantillon du client Studio, 22 joueurs | Images | Médiane | 95e centile | Pic |
|---|---:|---:|---:|---:|
| Séquence avec frappe et arrêt | 240 | 17,15 ms | 31,73 ms | 42,18 ms |
| Jeu hors replay et fenêtre du filet, premier relevé | 601 | 16,77 ms | 20,08 ms | 31,97 ms |
| 1,08 s après le filet hors replay | 59 | 17,02 ms | 35,48 ms | 37,44 ms |
| Replay, premier relevé | 170 | 17,45 ms | 29,53 ms | 33,29 ms |
| Deuxième engagement et échanges | 240 | 16,75 ms | 19,05 ms | 23,15 ms |
| Jeu hors replay, deuxième relevé | 520 | 16,79 ms | 19,75 ms | 29,42 ms |
| Replay, deuxième relevé | 160 | 20,11 ms | 26,92 ms | 34,81 ms |

Un relevé MicroProfiler court sur 24 images en match ordinaire donne 0,49 ms par image en moyenne pour PleinAxe Active poses, maximum 2,53 ms. Ce relevé ne localise pas la cause du pic de 42 ms. Les transitions du but et le replay restent plus coûteux. L’essai local comporte plusieurs fenêtres Studio ouvertes. La régularité à 60 images/s, le comportement en ligne et les machines modestes restent à vérifier.

### Contrôles de régression et preuves

- Studio, 319 contrôles de studio-smoke et tests de trajectoires réussis. Les tests studio-quick-play vérifient l’engagement court, la passe et le tir anticipés, puis l’expiration, le changement de joueur, la remise à zéro et l’interception. Les autres scripts ajoutés couvrent le freinage, les entrées de manette simulées et les relevés de position.
- Hors Studio, tests/match-smoke.ps1 a terminé trois matchs simulés, 319 cas ciblés, 14 tests du tampon de replay, six tests de séance de tirs au but, 17 cas de gardien, 27 situations IA, 23 exercices et huit étapes de tutoriel. Compilation Luau des fichiers touchés, StyLua, Selene et vérification Git sans anomalie.
- Quatre vidéos Studio et douze captures dans `build/PLEIN-AXE-Captures`. La première vidéo vient du match normal. Les trois gros plans utilisent une caméra de contrôle et des situations reproductibles dans le même moteur de match. Les clips encodés autour de 30 images/s servent à observer les gestes. Les mesures de cadence viennent directement du client.
- Aucun match entier joué manuellement dans Studio pendant cette passe. Les matchs complets sont des simulations automatisées. Les tests ne valident pas chaque morphologie, les échanges sur serveur publié ni le ressenti d’une manette physique. Pas de publication Roblox.

## Version 2.24.0 · Filets, ballon et appuis · 13 décembre 2026

**Version contrôlée.** Place local `build/PleinAxe-v2.24.0.rbxl` construit depuis `default.project.json`. SHA-256 `935FF5127A6F3C7C7E8ADB1B79B29AF80BAA8DDF6285C3171B951CCD4665C350`. Copies de travail distinctes pour le réglage et les tests. Studio en simulation HD 1080, vue mesurée à 1919 × 1079. Le fichier livré a été conservé avant l’ajout du banc de tir dans la copie de travail.

### Match rapide et arène libre dans Studio

- Deux passes de correction ont suivi l’inspection des premiers clips. L’ourlet, initialement hors distance de la caméra TV, reste actif jusqu’à 155 studs. Le tacle libère le pied d’appui pendant la glissade, étend la jambe après le contact et soulève des particules plus fines. Le fanion n’a plus la texture grossie de la matière Fabric. Le ballon reste plus près du creux du filet à la première ondulation.
- Après retrait du banc de tir et redémarrage de Play, ouverture depuis le menu, Match rapide, Configurer, Méridien et Jouer. Commandes clavier virtuelles, dont D et E. En jeu ordinaire, observation de réceptions, dribbles, passes, tacle, tir sur montant, déviation, but et rebonds. Le clip 05 montre l’action collective avec la caméra et l’interface du jeu. Pause puis retour au menu effectués. Pas de rencontre entière chronométrée dans Studio.
- Entraînement, arène libre, D et Espace. Deux buts avec réinitialisation de la balle et alternance du côté de départ. Pics de déformation de 0,81 et 0,91 stud. Un troisième tir avec une vue de contrôle orientée vers le terrain est sorti sans actionner le filet. Le clip 06 conserve la vue latérale de contrôle. Retour à l’arène depuis la pause, puis nouveau lancement en match rapide. Aucun message d’erreur dans les relevés de console.
- Séance de tirs au but testée séparément côté serveur de Studio avec un match isolé. Après l’élan et le départ du tir, entrée imposée dans la cage en X = 104, Z = −7. Impact à X = 111,25, score 1 puis prochain tireur adverse prêt, sans seconde attribution du point. Présentation de la séance entière à vérifier avec un joueur.

### Impacts reproductibles dans Studio

Dans une copie réservée aux tests, `tests/studio-pitch-sample.luau` place les acteurs et impose les conditions initiales des tirs après l’élan. Les décisions de but, collisions, sons et déformations proviennent des modules du jeu. Le maximum mesuré est le déplacement d’un point de contrôle mobile du maillage sur 2,27 s, en studs. Les vitesses sont les composantes longitudinales de départ. Les deux premiers essais ont des hauteurs d’impact voisines de 3,12 et 3,71 studs.

| Situation | Vitesse en studs/s | Déplacement maximal | Son déclenché |
|---|---:|---:|---|
| Fond, frappe dosée | 47 | 0,715 | Filet |
| Fond, frappe appuyée | 99 | 1,505 | Filet |
| Cage opposée, frappe oblique | 88 | 1,358 | Filet |
| Filet latéral | 77 | 0,491 | Filet |
| Tir rasant | 83 | 0,590 | Filet |
| Toit | 85 | 0,467 | Filet |
| Poteau | 93 | 0 | Métal |
| Barre | 92 | 0 | Métal |

Les huit mesures se terminent avec les contrôles au repos. Vérification du déclenchement audio par `Playing` et `PlaybackLoudness` non nul sur les canaux attendus. Les MP4 contiennent une piste audio mesurée. Le mixage au casque et sur console reste à apprécier. Une autre frappe depuis une position préparée, sans substitution de trajectoire, a rejoué l’impact en plein écran sur la chronologie enregistrée. Déformation détectée en direct et en replay, puis retour au repos. Les plans rapprochés des clips 01 à 03 utilisent des caméras d’inspection et des remises en place entre essais. Le clip 01 est ralenti de moitié au montage. Le clip 04 utilise les caméras du jeu.

### Appuis, vêtement et ballon

- 22 joueurs et 22 ourlets articulés, 282 flexions et 286 moteurs détectés. Dans une course de 2,6 s avec D et Maj depuis une situation préparée, parcours de 51,99 studs, 10 notifications de dribble, 77 changements d’orientation du ballon, écart horizontal maximal de 1,92 stud au joueur. Les centres des chaussures les plus proches sont à 0,43–0,55 stud du point de touche, mesure distincte de l’espace entre les surfaces. Déplacement maximal observé de l’ourlet du porteur de 0,038 stud. Extrémités des quatre fanions mobiles, de 0,38 à 0,40 stud sur 115 images. Images du tacle et de la passe revues au ralenti.
- `tests/studio-net-physics.luau` et `tests/ball-trajectories.luau` réussis dans Studio côté serveur. Les contrôles portent notamment sur les deux cages, le fond incliné, les deux côtés, le toit, l’amortissement, le rebond, le sens de l’effet et la perte d’une balle hors de portée. Les 319 contrôles de `studio-smoke` passent.
- Hors Studio, `tests/match-smoke.ps1` a été adapté pour charger le nouveau module et calculer le produit vectoriel. Trois simulations complètes Luau, 319 contrôles ciblés, 14 contrôles de mémoire tampon, 6 de présentation des tirs au but, 17 situations de gardien, 23 exercices sur 23 avec le pilote clavier et 8 étapes de tutoriel sur 8. Ces simulations emploient des substituts pour le rendu.

### Temps d’image et limites

Échantillons locaux de `RenderStepped` en ms, avec quatre places de travail ouvertes, une seule en Play. Mesures du rendu complet. Elles n’isolent pas le coût de chaque module.

| Série | Images | Médiane | 95e centile | Pic |
|---|---:|---:|---:|---:|
| Match sans banc de tir, première série | 240 | 16,70 | 17,94 | 21,39 |
| Match pendant l’enregistrement du clip 05 | 240 | 20,43 | 48,48 | 103,16 |
| Dernière série, hors filet et replay | 901 | 16,95 | 23,74 | 42,13 |
| Dernière série, première seconde après le contact filet | 64 | 16,63 | 21,05 | 29,51 |
| Dernière série, replay plein écran | 135 | 21,89 | 35,40 | 61,73 |

Deux autres séries sans enregistrement, de 1 060 et 1 120 images, ont présenté des pics ponctuels à 60,70 et 87,31 ms hors replay plein écran. Une autre lecture de replay a atteint 64,02 ms. La fluidité constante à 60 images/s reste à vérifier et les pointes doivent être profilées. Les mesures ne démontrent pas un lien causal avec le filet. Aucun test matériel sur téléphone ou console, ni sous latence réseau réelle ou sur un serveur publié. Les effets de tissu sont procéduraux. Le contrôle visuel des exercices, de toutes les tenues et de chaque stade n’a pas été répété. Aucun changement de sauvegarde ou de contenu publié.

## Version 2.23.0 · Quatre stades et le centre des Rives · 12 décembre 2026

### Ce qui change

- Les Saules conservent leur tribune bleue. Une buvette en bois avec comptoirs et mange-debout donne sur la promenade sud, à proximité du tableau municipal.
- Au Méridien, cinq cabines de presse à baies en retrait occupent la tribune basse. Aux Docks, les poutres ajourées, le bassin des grues et une tonte en damier signalent le port. La Couronne reçoit un bandeau de toit bleu et or et deux grands tifos plissés aux devises des clubs.
- Les écrans reprennent le score de la partie. Les drapeaux et les tifos suivent les équipes. La réaction du public se propage avec un léger décalage entre les rangées. Le quartier existant se prolonge par des lisières et des immeubles lointains. Les variantes partagent les mêmes 20 parcelles de premier plan.
- Les bancs ont des abris cintrés et des bidons. Les tunnels reprennent les couleurs du lieu. Les filets sont bordés et tendus vers des piquets arrière. La surface de jeu, les limites, la physique et les règles restent identiques.
- Les Rives accueillent l’entraînement de nuit. Les bornes guident vers une double entrée, les sous-faces diffusent une lumière chaude et quatre mâts éclairent les terrains annexes. Les ateliers comprennent deux chariots à ballons. Les annexes restent des décors.
- Les deux premières saisons sont conservées. En saison 3, La Couronne accueille les deux dernières journées. Dès la saison 4, elle accueille les trois dernières. La coupe automatique y reste programmée. Aucun champ de profil ajouté.

### Parcours réellement effectués

- Rojo, construction locale depuis `default.project.json`. Mise en forme StyLua, analyse Selene et compilation Luau des fichiers touchés. Pas d’erreur ni d’avertissement Selene.
- Roblox Studio, Play Solo, simulateur HD 1080, vue mesurée à 1 919 × 1 079. Inspection de la base 2.22.0 et de deux constructions intermédiaires. Deux sessions sur la construction livrée, démarrées depuis le menu. Match rapide automatique au Méridien, choix explicites via Configurer, pause et retour, Entraînement puis Arène libre aux Rives.
- Les captures ont conduit à élargir les marges du score, à relever et à retendre le tifo, à prolonger les bandeaux dans les virages, à rapprocher la lisière et à ajuster les quais, l’allée et les lumières des Rives. Le relief et les immeubles distants sont masqués au retour dans le décor du menu.
- `studio-envelope` a contrôlé les 20 parcelles et les accès de chacun des cinq sites. Les trois stades fermés ont quatre raccords de gradins et 68 pièces de toit, sans mât dans les tribunes. Les deux sites ouverts gardent quatre portails de service chacun.
- `studio-grounds` contrôle les structures distinctives, les abris, la visibilité du relief, les tableaux, la tonte et l’absence de collision des éléments décoratifs. La première assertion des Docks cherchait le nom du gabarit avant son renommage en « Suspension ». Test corrigé pour dénombrer les maillages effectivement suspendus, puis rejoué sur les cinq sites. L’aire de remplacement vaut 28 560 studs² aux Docks, à La Couronne et aux Rives. Les bandes d’origine sont rétablies au retour sur les autres terrains.
- Sur un but de Forge d’Onyx, les deux tableaux de La Couronne ont affiché 0–1. Voir les images 18 et 28. En déplaçant la caméra au-dessus du but est puis au niveau de la pelouse, les suspensions et le texte du score se sont masqués puis rétablis.
- Côté serveur, `studio-smoke` a renvoyé 319 contrôles réussis. `studio-venues` a simulé 24 journées par carrière, avec sérialisation puis rechargement en mémoire à chaque journée. Séquences communes aux deux carrières, 112234, 223334, 233344 puis 333444 (1 Saules, 2 Méridien, 3 Docks, 4 Couronne). Rotation, choix explicite, valeurs invalides, coupe et entraînement contrôlés.

### Mesures de rendu

Même plongée de contrôle dans Studio, sans enregistrement vidéo, sur 210 intervalles RenderStepped par site après l’entrée. Temps en millisecondes. Une image plus longue correspond à un ralentissement.

| Site | Spectateurs | Médiane | 95e centile | Maximum |
|---|---:|---:|---:|---:|
| Saules | 177 | 16,79 | 20,17 | 28,96 |
| Méridien | 5 917 | 17,14 | 22,43 | 28,63 |
| Docks | 7 297 | 17,02 | 21,35 | 78,98 |
| Couronne | 10 398 | 17,35 | 21,13 | 24,72 |
| Rives | 0 | 16,70 | 18,25 | 85,64 |

Sur 420 images supplémentaires, le maximum est revenu à 34,09 ms aux Docks et 18,92 ms aux Rives. La même plongée à La Couronne sur la base 2.22.0 donnait 16,81 ms de médiane et 19,37 ms au 95e centile. La nouvelle version est légèrement plus coûteuse sur cet échantillon.

La seconde session propre a confirmé les cinq sites, le masquage de 7, 8 et 31 éléments suspendus côté est respectivement au Méridien, aux Docks et à La Couronne et le retour au menu sans erreur console. Sur 360 images par site, maxima de 36,52 ms aux Docks, 74,22 ms à La Couronne et 20,91 ms aux Rives.

Au premier changement vers La Couronne, le rideau pouvait se lever après 0,9 s alors que la construction prenait encore du temps. Le fondu se déclenche dès le remplacement de l’enceinte, avec un garde-fou de 2,4 s. Au chronométrage depuis le clic Jouer, le nouveau stade est apparu dans l’arborescence à 1,40 puis 1,35 s et le fondu a commencé à 1,49 puis 1,42 s. Aux Docks, mêmes contrôles à 1,09 / 1,19 puis 1,23 / 1,30 s. Aux Saules, 0,79 / 0,84 puis 0,82 / 0,86 s.

### Limites et médias

- `studio-match-launch`, deux départs automatiques de sept secondes au Méridien. Les 22 joueurs sont équipés en 673 et 679 ms. Les maxima de 105,82 et 91,38 ms se situent dans les 650 premières millisecondes. Les pics de lancement et quelques pointes isolées en jeu subsistent. Ces observations ne suffisent pas à les attribuer à un élément précis.
- Essais locaux sur un PC. Aucun bord du monde visible sur les vues inspectées. Les caméras de visite ont été pilotées pour ces vérifications. Tous les angles de replay, appareils mobiles et niveaux de qualité ne sont pas couverts. Pas de match complet sur chaque site ni de reconnexion aux sauvegardes en ligne pendant cette passe.
- `build/PLEIN-AXE-Captures/A-LIRE.html` rassemble 28 images de la construction livrée, cinq visites MP4 avec son du jeu (environ 11 s par site), le place local et ce rapport. L’image 06 utilise l’interface de jeu. Les autres vues sont cadrées pour inspecter les décors. Les visites ne sont pas des animations ajoutées au jeu.

## Version 2.22.0 · Bâtiments et jonctions des tribunes · 12 décembre 2026

**Fichier de jeu** `build/PleinAxe-v2.22.0.rbxl`, produit avec Rojo. Empreinte SHA-256 `0ed832ae34dff9fb6567daba5843882d0071ee83deee7dd2f774d8531105d437`. Les contrôles et les prises de vue utilisent la copie de cette construction nommée `Final222.rbxl`.

### Diagnostic et travail de modélisation

Dans la version 2.21.0, les angles couverts enchaînaient des sièges sans accès à la piste. Les gradins des Saules empiétaient sur leurs marches extérieures. Les ailes du centre des Rives se terminaient par des faces pleines portant des rectangles bleus. Le quartier comptait 76 immeubles, dont certains étirés verticalement. Le relevé des emprises englobantes arrondies au stud a signalé 52 paires susceptibles de se chevaucher.

Les nouvelles baies possèdent des tableaux, des appuis et des feuillures en profondeur. Les maillages de façade s’arrêtent aux ouvertures. Les quatre ateliers, quatre immeubles de bureaux et douze immeubles de logements occupent maintenant vingt parcelles disjointes. La galerie montre séparément chaque façade principale dans l’ordre des rues sud, est, nord puis ouest. Six logements en terre cuite ont des balcons latéraux. Les six résidences plus hautes ont un dernier étage en retrait.

En tribune, les réservations des circulations se répercutent dans le nombre de sièges. Le premier essai révélait des marches arrivant contre des spectateurs. Les escaliers montent maintenant jusqu’au palier. Le premier porche des Rives était masqué par les mannequins et une menuiserie traversait un vitrage en bout de courbe. Raccord repris par un trumeau plein et porte décalée vers l’extérieur de chaque aile.

### Inspection visuelle de la construction livrée

Chaque cellule correspond à une capture depuis la pelouse. Les douze virages des sites fermés ont aussi leur propre vue depuis la rue. Les portes extérieures sont repérées 2 au nord-est, 3 au nord-ouest, 4 au sud-ouest et 1 au sud-est.

| Site | Nord-est | Nord-ouest | Sud-ouest | Sud-est |
|---|---|---|---|---|
| Parc des Saules | Escalier latéral à l’extérieur des sièges | Volée opposée et rail bleu continu | Portail et raccord oblique de main courante | Retour de barrière avant le mât |
| Méridien | Portique sous les rangées | Escalier jusqu’aux portes du palier | Passage au pied de la verrière en pente | Palier du côté bas |
| Docks | Dégagement du couloir | Marches et garde-corps | Portique et tablier | Escalier sous la coursive |
| La Couronne | Passage sous les trois niveaux | Arrivée au palier | Couloir et rambardes | Volée sous les balcons |
| Les Rives | Trumeau et accès à droite des mannequins | Raccord arrondi et accès à gauche | Liaison entre allée et portail | Portail à côté du mât |

Les 20 captures des bâtiments du quartier montrent les quatre types de façade. Elles ont été examinées séparément, ainsi que les 32 vues des coins et des parvis. Les deux clips présentent le quartier et les virages des Docks. Les caméras de visite et le masquage de l’interface sont temporaires et réservés aux contrôles.

### Tests réels et limites

- Dans Studio Play Solo, quatre lancements depuis Match rapide et un passage par Entraînement → Arène libre, avec retour au menu entre les sites. Console finale sans erreur.
- `tests/studio-envelope.luau` sur les cinq sites. Les vingt adresses sont uniques, les 190 paires d’emprises projetées sont disjointes avec les dimensions des maillages sans arrondi. Chaque enceinte fermée conserve ses quatre raccords, ses accès attendus et ses 68 pièces de couverture. Les deux sites ouverts ont chacun quatre portails de service. Les maillages de décor contrôlés sous Enceinte sont exclus des collisions, contacts et requêtes.
- Capacité visuelle résultante, de 708 places aux Saules à 6 364 au Méridien, 7 588 aux Docks et 10 588 à la Couronne. Le nombre de places diminue dans les trois enceintes pour réserver les circulations.
- Échantillon de 210 images à la Couronne, vue fixe de contrôle en 1919 × 1079 hors vidéo. Médiane 16,81 ms, 95e percentile 19,37 ms, maximum 22,11 ms. Cet échantillon court ne permet pas de conclure sur un match entier.
- Construction Rojo, compilation Luau et analyse Selene réussies. Les ouvertures et les circulations sont des décors. Les portes ne sont pas interactives et les immeubles ne possèdent pas d’intérieurs visitables. Les quatre types de bâtiments sont réutilisés. Aucun test de match complet, de console ou de mobile pour cette passe architecturale. Aucune publication.

## Version 2.21.0 · Architecture des stades · 12 décembre 2026

**Fichier livré** `build/PleinAxe-v2.21.0.rbxl` construit depuis `default.project.json`. SHA-256 `d755c228d68657a78fdf9f4bf31c8b8ec8e2bf19e14010505c6552ffcc8a36b1`. Les contrôles ont été menés dans la copie locale identique `Final221.rbxl` avant tout enregistrement de Studio. Les sondes restent hors du jeu.

### Étude photographique effectuée avant la modélisation

| Site photographié | Lecture de la photo | Travail original dans PLEIN AXE |
|---|---|---|
| [AlbinoLeffe Stadium, Archistadia](https://archistadia.it/albinoleffe-nuovo-stadio/) | La peau de la couverture se replie sur les côtés. Une galerie en retrait sépare les gradins bleus. | Les Saules ont un balcon de presse, une rive pliée en zinc, des châssis fins, des ailes découvertes et une charpente en porte-à-faux. |
| [Gtech Community Stadium, Brentford FC](https://www.brentfordfc.com/en/filming-and-stadium-hire) | Les pentes de toiture rattrapent la différence de hauteur entre tribunes, au-dessus d’une mosaïque de sièges chauds. | La tribune sud du Méridien reste basse. Les deux virages voisins raccordent ses deux rives à celles des tribunes latérales. |
| [Europa-Park-Stadion, HPP sur Archello](https://archello.com/project/europa-park-stadium-freiburg) | Des fermes fines, un bord de verrière, des marches grises et des gradins rouges structurent la vue du terrain. | Les Docks ont une rive claire, une charpente triangulée, des modules de couverture quadrillés, des contreventements blancs et un bardage nervuré. |
| [Tottenham Hotspur Stadium, Football Ground Guide](https://footballgroundguide.com/news/why-the-emirates-cant-keep-up-with-tottenham-hotspur-stadium-despite-arsenals-on-pitch-success.html) | Les balcons suivent le bol continu sous une ouverture lumineuse à nervures radiales. | Trois niveaux à la Couronne, des rangées en éventail, des lames horizontales, une couverture bombée et une ceinture de câbles. |
| [Manchester City Football Academy, Will Pryce](https://www.willpryce.com/manchester-city-football-academynew-gallery-48) | Les volumes bas, les retours courbes et les baies filantes cadrent le terrain. | Aux Rives, le bâtiment se recourbe aux deux extrémités, avec bandeaux clairs, verrières en toiture et accès aux terrains. |

Les maillages sont générés en Luau et réutilisés par travée. Les photos ont servi à l’étude visuelle uniquement. Aucun fichier de modèle tiers, nom de club réel ou logo de référence n’a été importé. Le terrain, les collisions de jeu, les règles et les sauvegardes gardent leur fonctionnement.

### Corrections vérifiées

- Les anciens pavillons coupaient les virages. Le test client vérifie les deux raccords géométriques de chaque rangée construite dans chaque angle, à moins de 0,001 stud. Les trois stades couverts possèdent chacun quatre virages et 68 pièces de toiture et verrière.
- Les mâts traversaient les supporters. Les 164 éléments visibles des quatre mâts sont maintenant présents uniquement aux Saules et aux Rives. Les rampes intégrées en bord de toiture prennent le relais visuel dans les stades couverts.
- La première galerie des Saules bouchait le tunnel. Sa dalle passe maintenant au-dessus du passage. Une erreur de construction de la galerie des Rives a été reproduite et corrigée. Le contrôle final retrouve les deux galeries.
- Les vues extérieures à hauteur intermédiaire masquaient le toit proche de la caméra. Le masquage tient maintenant compte de la cible. La même vue des Docks depuis la rue montre le toit entier après correction. Aux Docks, depuis (0, 83, 104), le contrôle de transparence relève 20 pièces masquées sur 68 en regardant le centre du terrain et 0 sur 68 en visant la façade. Au sol, le total masqué est également nul.
- Les rangées hautes utilisent des coques et silhouettes allégées. Le petit ralenti dispose d’un fond simplifié avec les virages. Sa lecture en situation de replay complet reste à vérifier.

### Essais sur le fichier livré

Dans Studio Play Solo avec le profil HD 1080 (vue 1919 × 1079), démarrage via Match rapide, choix manuel des autres stades depuis Configurer, Arène libre depuis Entraînement, puis retour au menu entre les essais. Lancement de cinq matchs courts interrompus depuis la pause, dont deux passages aux Docks. Les captures de visite utilisent une caméra de contrôle temporaire. La capture 08 est la vue normale du coup d’envoi.

- `tests/studio-envelope.luau` exécuté sur les cinq sites. Les cinq constructions se terminent sans erreur et tous les MeshParts contrôlés sous Enceinte sont exclus des collisions, contacts et requêtes.
- `tests/studio-match-kits.luau` retrouve 25 acteurs habillés, 429 maillages et 982 liaisons au Méridien. Console finale sans message d’erreur.
- `tests/studio-venues.luau` retrouve 1, 1, 2, 2, 3, 4 puis 2, 2, 3, 3, 3, 4 sur deux saisons simulées. Les 319 contrôles de `tests/studio-smoke.luau` côté serveur ont abouti. Aucun changement de sauvegarde demandé.
- StyLua, Selene et luau-compile sur les neuf fichiers Luau modifiés ou créés. Aucun avertissement ou erreur final. Construction Rojo réussie.

### Durée des images dans Studio

Séries de 210 images RenderStepped, caméra fixe de contrôle (0, 48, 61) vers (0, 6, −17), champ de 60°, hors enregistrement. Chaque série couvre environ 3,5 secondes d’une simulation active. Plusieurs fenêtres locales de Studio étaient ouvertes. Les maxima sont les valeurs relevées dans ces échantillons.

| Site | Supporters | Médiane en ms | 95e percentile en ms | Maximum en ms |
|---|---:|---:|---:|---:|
| Parc des Saules | 177 | 16,72 | 18,80 | 22,85 |
| Méridien | 6241 | 16,72 | 20,11 | 22,53 |
| Docks | 7598 | 16,78 | 18,42 | 22,42 |
| Couronne | 10702 | 16,75 | 20,39 | 22,25 |
| Rives | 0 | 16,69 | 18,16 | 18,84 |
| Méridien, répétition | 6241 | 16,77 | 28,51 | 46,08 |
| Couronne, répétition | 10702 | 16,83 | 18,94 | 47,69 |

Le premier lancement automatique du Méridien mesuré avec `tests/studio-match-launch.luau` a rendu 392 images en sept secondes, avec un 95e percentile de 20,35 ms et un maximum de 94,14 ms. Les pics de 124,6 et 218,6 ms pendant les essais préliminaires des Docks et de la Couronne n’ont pas été reproduits dans les courtes séries finales. Leur disparition définitive n’est pas établie.

### Livraison et limites

Le dossier local contient 19 captures du jeu et cinq vidéos de visite d’environ 11 secondes en H.264 et AAC. Les mouvements de caméra de visite servent à l’inspection. Le test ne couvre pas un match entier, une reconnexion, toutes les cinématiques, les appareils mobiles, les consoles ou la session publiée. La lecture en production des maillages dynamiques dépend des autorisations Roblox du propriétaire. Aucune publication effectuée.

## Version 2.20.0 · Quatre stades et le centre des Rives · 12 décembre 2026

**Place local** `build/PleinAxe-v2.20.0.rbxl` produit avec Rojo. SHA-256 `565e7992b11c69acf39c4b0371858765422682b4c7eafcda4cde705346139e9d`. Les scripts de test restent hors du place livré. Aucun import, téléversement ou changement de profil en production.

### Parcours réellement ouverts dans Studio

Essais Play Solo sur ce PC avec le simulateur HD 1080. Les clics passent par les boutons de l'interface via les entrées virtuelles. Les nombres viennent des attributs de l'enceinte montée et du nombre de sièges et de silhouettes produits par les maillages de rangée.

| Lieu | Accès vérifié | Horaire local du décor | Places | Spectateurs représentés |
|---|---|---|---:|---:|
| Parc des Saules | Configurer, première journée manager et joueur | Matin | 468 | 117 |
| Stade du Méridien | Premier match rapide automatique, manager J3 | Après-midi | 5 028 | 4 460 |
| Aréna des Docks | Configurer, manager J5 | Fin de journée | 5 676 | 5 216 |
| La Couronne | Configurer, manager J6 | Nuit | 7 476 | 7 165 |
| Centre des Rives | Arène libre, Les premiers appuis et tutoriel guidé | Soirée | 0 | 0 |

- J'ai lancé les rencontres manager aux journées indiquées, avec retour par Pause et simulation des résultats intermédiaires via le menu. J'ai créé un joueur local, lancé sa première rencontre et vérifié le retour au menu. Les cinq lieux sont apparus avec l'heure attendue. Aucune erreur affichée dans les consoles des deux dernières sessions.
- `tests/studio-venues.luau` a exercé deux saisons avec les vrais modules de carrière et des résultats injectés. Après chaque journée, sérialisation puis rechargement en mémoire des deux carrières. Séries obtenues 1, 1, 2, 2, 3, 4 puis 2, 2, 3, 3, 3, 4. Rotation automatique 2, 3, 1, 4, 2. Coupe automatique au stade 4. Les quatre choix explicites, les modes d'entraînement et huit entrées invalides ont également été contrôlés. L'identité de test initiale n'avait pas de nom et a été refusée à la relecture. Le scénario final utilise une identité valide.
- `tests/studio-smoke.luau` a renvoyé 319 contrôles côté serveur. `studio-characters` a trouvé les 22 joueurs, 286 moteurs et 378 maillages de joueur. `studio-match-kits` a contrôlé les 25 acteurs avec les officiels, 429 maillages et 982 liaisons, aussi après le ralenti.
- Les plans d'inspection utilisent une caméra de contrôle temporaire. J'ai examiné les buts, le banc, les coins, les tribunes, le tunnel, l'extérieur et les annexes. Pas de vide sous l'horizon sur ces plans, les cadrages de jeu et les ralentis vus. Les reliefs, façades et silhouettes restent simplifiés au loin. Les petites cages et le matériel hors terrain sont décoratifs.
- Au premier passage, les toits masquaient le bas de la vue TV, les éclairages laissaient des bandes noires et l'ancien lieu persistait brièvement. Nouvelle vérification après masquage par côté, ajout de lumière diffuse et attente bornée sous le fondu. Un débordement de l'anneau devant le but a été identifié sur un poteau, puis rejoué après correction. Les 64 sections de rive étaient masquées dans le plan haut et l'anneau était visible dans la vue intérieure.
- L'inspection agrandie des entrées a révélé un décalage entre maillages souples et accessoires rigides malgré des moteurs corrects. Deux essais sans Humanoid local sur le terrain ont isolé le problème. Après correction, nouvelles captures aux Saules et aux Docks et contrôle en vidéo. Le composant reste réservé aux copies locales plein écran.
- Dans une copie de contrôle du place, `studio-replay-shot` a préparé un poteau et des buts à La Couronne. Le petit ralenti du poteau contenait le fond du stade 4 dans son WorldModel. Sur le but, `studio-replay-joints` a suivi 153 images du ralenti plein écran, 811 liaisons, 121 articulations animées et 49 panneaux de ballon. Dérive maximale 0,000069 stud. Ballon dans le cadre sur les 153 images puis reprise avec les tenues présentes. Le public a réagi devant la caméra fixe du virage. Sur deux fenêtres de 0,38 s, 36 puis 64 rangées en mouvement, 18 puis 26 os de bras et 8 segments de drapeau. Variation verticale maximale observée de 0,032 puis 0,427 stud après le but.
- Les cinq enregistrements Studio ont une piste audio mesurable. Niveau moyen du clip de l'arène libre −63,1 dB contre −27,1 dB pour le virage après un but. Ces niveaux décrivent des scènes différentes. Aucun nouveau chant importé.

### Mesures et contrôles hors Studio

En vue large fixe du terrain, sans enregistrement vidéo, 210 images par lieu et 22 joueurs. Temps entre images en ms.

| Lieu | Médiane | 95e centile | Maximum |
|---|---:|---:|---:|
| Méridien, témoin 2.19.0 | 16,62 | 19,07 | 20,43 |
| Méridien, 2.20.0 | 16,60 | 19,59 | 20,76 |
| La Couronne, 2.20.0 | 16,79 | 21,25 | 31,73 |

Le dernier lancement automatique du Méridien a donné 394 images dont 95 % à 21,18 ms ou moins, avec un pic à **91,75 ms**. Le témoin avait culminé à 68,26 ms. Le premier chargement reste à optimiser. Le groupe de 22 était équipé après 532 ms. Ces mesures en Studio dépendent du poste et de la charge.

StyLua, Selene et luau-compile sur les modules et tests Luau modifiés. Zéro erreur ou avertissement Selene. `pwsh -NoProfile -File tests/match-smoke.ps1` est passé avec trois matchs simulés complets, 319 scénarios ciblés, 14 contrôles de tampon de replay et 6 de présentation des tirs au but. Les trois matchs complets ont tourné hors Studio.

### Limites et reprise

Aucun match complet chronométré dans Studio pour cette passe. Pas de test mobile physique, de validation manette physique, de reconnexion au DataStore publié, de mesure GPU bas de gamme ni de balayage exhaustif de toutes les trajectoires possibles de caméra. Le rendu détaillé dépend du budget et de l'accès Mesh / Image. La galerie contient 26 vues de cette version, deux témoins 2.19 repris pour comparaison et cinq vidéos 1080p. Les visites du quartier et du centre ainsi que le gros plan du virage utilisent la caméra de contrôle. Les boutons, l'entrée et le ralenti utilisent le cadrage du jeu.

## Version 2.19.0 · Personnages et tenues articulées · 12 décembre 2026

**Construction locale** — `build/PleinAxe-v2.19.0.rbxl` par Rojo, empreinte SHA-256 `deb4072802b304fe44931f9d3d2bd521dffa05bfb5fb902c7acd1da6bd1ca684`. Aucun import tiers. Le dossier de livraison contient la galerie, le place, ce rapport et quatre clips Studio.

### Contrôles effectués

- Référence 27 isolée dans Studio. Examen frontal, latéral et dorsal, gros plan du visage, flexion en course. Après le premier essai, reprise de la forme du menton et des raccords du vêtement, puis nouvelle passe sur les poignets. La main du joueur de champ prolonge le bras. Le gant du gardien garde sa manchette. Les vues de référence sont des poses de contrôle hors match. Le clip de terrain suit les acteurs en Play.
- Accueil ouvert normalement, test `studio-menu-life` dans une session neuve. Quatre sommets de jongles, dérive maximale de l’appui de 0,0071 stud. Échange de regards, gestes et retour du maillot après un étirement de 0,0457 stud. `studio-menu-details` a parcouru 16 fiches de joueurs et 23 fiches d’entraînement sans anomalie signalée. Il ne valide pas le contenu des exercices.
- Carrière locale, huit coiffures parcourues, changement de numéro 18 vers 19, de carrure, de teint et de couleur de cheveux. Un maillot noir restait possible en réutilisant l’image d’un aperçu détruit, y compris avec des pixels lisibles côté script. Désormais chaque nouveau maillot reçoit sa propre image à partir du patron partagé. Parcours refait deux fois après correction et contrôle visuel. Le n° 19 du vestiaire et le H07 du match partagent gabarit, taille, coiffure, forme de visage, numéro et clé d’impression. Contrôle du sens des chiffres devant et derrière. Cinématique d’entrée, accélération, changement de direction et arrêt avec entrées clavier simulées, retour au menu depuis la pause.
- Deux lancements de match rapide sur le fichier livré et un troisième dans une copie avec le scénario de tir. `studio-characters` a trouvé 22 joueurs, 286 moteurs, 282 os mobiles de corps, 88 os de sourcils, six formes de visage, huit coiffures, quatre gants et 22 textures de maillot. Aucun volume de secours. 355 738 triangles déclarés pour les maillages générés des deux équipes en match rapide, 359 090 en carrière. `studio-match-kits` a trouvé 25 tenues, 429 MeshParts et 982 liaisons avec les officiels, y compris après le ralenti.
- La copie de test ajoute uniquement `studio-replay-shot` au script serveur. Les 94 autres sources comparées dans Studio sont identiques. Tirs préparés, but, célébration, ralenti plein écran et retour au jeu. `studio-replay-joints` a contrôlé 811 attaches pendant 162 puis 171 images. Dérive maximale inférieure à 0,00007 stud. Sur le second passage, le contrôle étendu a détecté 20 maillots numérotés et 121 os dont la transformation a varié dans les doublures retenues par le replay. Ballon dans le champ à chaque mesure, retrait des copies vérifié. Aucun déclencheur de tir dans la livraison.
- `studio-smoke` côté serveur a renvoyé 319 contrôles. Une erreur de capture `MatchSceneView:261` est apparue en réactivant de force une interface de scène terminée. La sonde de prise de vues ne touche désormais plus cette interface. Nouvelle session, tirs, ralentis et parcours carrière sans erreur console relevée. Les gros plans sur le terrain utilisent une caméra d’inspection temporaire et masquent les repères. Les vues de jeu ordinaires gardent la caméra du match.
- Compilation Luau, vérification StyLua, Selene et construction Rojo réussies. Les scripts de test restent hors du place livré.

### Mesures et limites

Studio local, fenêtre de rendu 1 919 × 1 079, séries de 300 images sans enregistrement, 22 joueurs. Temps entre images en millisecondes avec `studio-character-profile`. Les scènes ne sont pas strictement identiques.

| Version et série | Médiane | P95 | Maximum | Images au-delà de 33,33 ms |
|---|---:|---:|---:|---:|
| 2.18.0 · A | 16,71 | 18,53 | 30,90 | 0 |
| 2.18.0 · B | 16,69 | 17,90 | 18,80 | 0 |
| 2.19.0 · A1 | 16,75 | 18,76 | 70,89 | 2 |
| 2.19.0 · A2 | 16,65 | 18,41 | 22,86 | 0 |
| 2.19.0 · A3 | 17,16 | 22,10 | 24,85 | 0 |
| 2.19.0 · B | 16,71 | 19,03 | 20,75 | 0 |
| 2.19.0 · copie C1 | 16,69 | 18,24 | 19,91 | 0 |
| 2.19.0 · copie C2 | 16,77 | 19,43 | 24,94 | 0 |

Pour les 22 joueurs, le nombre de BaseParts passe de 2 532 à 1 170, dont 812 puis 378 MeshParts. Le nombre d’os passe de 440 à 612. La médiane reste proche de 16,7 ms. Deux images lentes sur 1 800 et une dispersion supérieure sur certaines séries empêchent de conclure à un gain général de fréquence.

Au clic de lancement, `studio-match-launch` relève les 22 tenues à 537 puis 480 ms dans la livraison, et 479 ms dans la copie. Les maxima respectifs sont de 94,4, 81,6 et 73,3 ms contre 77,7 ms sur une mesure en 2.18.0. Il reste des à-coups à froid.

Contrôles locaux sur PC, sans publication. Restent à qualifier le matériel mobile, la mémoire sur les appareils limités, les API Mesh / Image sur le serveur de production, la reconnexion avec les données distantes, les poses extrêmes, les remplacements, tous les clubs et les scènes de match non parcourues. Les rencontres de cette passe ont été interrompues depuis la pause. Aucun changement de format de sauvegarde.

## Version 2.18.0 · Fluidité et stabilité de la navigation · 12 décembre 2026

Construction locale Rojo `build/PleinAxe-v2.18.0.rbxl` · SHA-256 `3A29E722931D2A95363FB9082ADFDA8725766A21D12384B4E99FCAC7D69DB6AE`. Retouches limitées au menu. Aucun nouveau mode, aucune modification du serveur, des réglages sauvegardés, du match ou du moteur de replay. Aucune publication Roblox.

### Diagnostic et changements

- **Fiches d’entraînement.** Un profil sans record déclenchait une reconstruction à chaque arrivée d’un état du serveur. L’affichage est maintenant recalculé seulement quand un record est ajouté, modifié ou retiré. Le test local de présentation a fourni 120 listes vides puis 120 listes identiques contenant un résultat. Aucune actualisation superflue. L’ajout, la modification du temps, le changement de médaille et la suppression du dernier résultat ont provoqué exactement quatre mises à jour. Restauration de l’affichage initial sans écriture sur le serveur.
- **Navigation.** Les liaisons directionnelles sont calculées quand la fiche est interactive, avec une actualisation si le clavier ou la manette reprend la main en route. La règle de choix des voisins reste la même. Les projections sur les deux axes utilisent les coordonnées directement. L’accueil passe à sa taille finale sans demander d’abord un panneau plus grand.
- **Portraits.** Avant ajustement, une séquence de préparation de trois joueurs de la galerie se terminait à 51, 64 et 68 ms après le déplacement du pointeur, avant une image observée à 72 ms. Le premier correctif a limité la préparation à un personnage entre deux rendus, mais deux parcours ont encore atteint 46,11 et 112,99 ms en galerie. La version livrée prépare aussi les modèles hors scène quand l’accueil est stable. Elle attend que le terrain et les acteurs extérieurs soient chargés et espace les préparations de 0,45 s de temps disponible. L’ouverture immédiate reste possible. L’identité et l’effectif invalident leur préparation respective.
- **Mesures à interpréter avec précaution.** Sur la 2.17, une première trace a atteint 136,14 ms sur l’accueil et la répétition 26,26 ms au maximum. Un autre premier tour a été perturbé par le chargement de LibMP pendant la mesure, avec une image à 579 ms. Ce tour est exclu de la comparaison. Les trois essais de première ouverture avec MicroProfiler sur une version intermédiaire ont mesuré de 24,74 à 25,97 ms. La cause exacte des pics isolés de 78 et 136 ms n’a pas été démontrée.

### Parcours de navigation en 1920 × 1080

`studio-menu-trace` simule 42 changements de rubrique par clics, avec des intervalles de 2,10, 0,65 et 0,16 s. Le temps par image vient de `RenderStepped`. Les mesures de chaque fonction utilisent `os.clock` et peuvent s’imbriquer. La comparaison porte sur les mêmes parcours, hors vidéo, avec un profil Studio local sans records. Les deux séries finales démarrent dans deux sessions Play distinctes d’une copie instrumentée. La sonde de démarrage et le scénario de tirs ne figurent pas dans le fichier livré.

| Indicateur | 2.17, témoin répété | 2.18, essai 1 | 2.18, essai 2 |
|---|---:|---:|---:|
| Actualisations de la liste d’entraînement | 449 | 0 | 0 |
| Recalculs des liens de navigation | 103 | 27 | 27 |
| Temps cumulé de ces recalculs | 43,02 ms | 28,24 ms | 26,66 ms |
| Temps maximum en galerie | 26,26 ms | 25,35 ms | 28,21 ms |
| Maximum toutes rubriques | 26,26 ms | 28,94 ms | 29,87 ms |
| Images au-dessus de 33,33 ms | 0 / 2 239 | 0 / 2 235 | 0 / 2 234 |

La baisse du nombre de recalculs est reproductible. Les maxima varient selon les passages, et le témoin répété est lui-même resté sous 30 ms. Les résultats ne démontrent donc pas une baisse systématique du temps par image. Le contrôle n’a repéré aucune préparation groupée de personnages pendant les parcours. La préparation des portraits hors scène avant la première interaction n’entre pas dans cette fenêtre de mesure.

Sur un démarrage instrumenté, le menu est apparu 2,02 s après le démarrage de la sonde, avec une première image de 128,04 ms. Sur les cinq secondes suivantes, P95 de 18,11 ms et maximum de 60,19 ms. Le joueur principal est apparu à 2,31 s et les deux joueurs du terrain avant 2,39 s. **Le démarrage reste perfectible.** Les mesures de la navigation ne comprennent pas ce chargement initial.

### Fichier livré dans Studio

Ouverture du fichier local dans Studio et démarrage par Match rapide. Sur un profil local, hors enregistrement, les maxima par rubrique du premier tour puis du second sont arrondis à la milliseconde.

| Rubrique | Premier tour | Retour |
|---|---:|---:|
| Carrière manager | 25 | 26 |
| Carrière joueur | 22 | 20 |
| Mon équipe | 25 | 26 |
| Entraînement | 21 | 20 |
| Paramètres | 29 | 19 |
| Match rapide | 25 | 24 |

Sur un autre enchaînement de six changements espacés de 0,65 s, médiane de 16,72 ms, P95 de 17,80 ms et maximum de 25,36 ms sur 386 images. Au repos, P95 de 17,75 ms et maximum de 18,25 ms sur 300 images. La sortie du menu pour lancer un match est une opération distincte. Sur un lancement enregistré, le maximum atteint 63,00 ms et les 22 tenues sont prêtes à 496 ms. Aucune modification du chargement du match dans cette version.

150 contrôles de boutons réussis, avec reprise à la souris, validation, retour et déclenchement audio. Planche de 29 icônes à quatre tailles, soit 116 rendus chargés.

L’émulateur de commandes de Studio a enchaîné 14 changements rapides entre rubriques, sans survol ni focus résiduel au moment des contrôles. Après stabilisation, seule la page Match rapide était affichée, sans flou ni couche de sortie. Lancement de match, ouverture de la pause et du panneau de remplacements, reprise et retour au menu vérifiés.

| Surface de jeu | Mise en page | Finitions | Échecs |
|---|---:|---:|---:|
| 1920 × 1080 | 459 | 634 | 0 |
| 2560 × 1440 | 459 | 634 | 0 |
| 1366 × 768 | 461 | 634 | 0 |
| 896 × 414 | 432 | 639 | 0 |
| 414 × 896 | 442 | 656 | 0 |
| 390 × 844 | 442 | 656 | 0 |

6 548 assertions sur six formats de Studio, avec répétition des contrôles de géométrie, de débordement de texte, de cadrage et de fin de fondu.

### Vérifications et limites

- **Navigation et mouvement.** 26 états de navigation et 16 contrôles de transition réussis sur la copie instrumentée. 81 vérifications de la commande manette injectée, avec validation dès le départ vers la salle tactique. Arrivée en 1,08 s. Après changement de focus, contenu de la Carrière joueur lisible en 135 ms environ. Ces mesures dépendent du nombre d’images rendues. Les tests de boutons et le trajet avec l’émulateur de contrôleur ont été rejoués dans le fichier livré.
- **Contenu.** Parcours des 16 portraits et 23 fiches en 1080p sur profil local, 570 vérifications sans anomalie. La lecture des fiches n’inclut pas l’exécution des 23 exercices. Le test des records est local au client et ne valide pas la persistance du profil.
- **Médias.** 34 captures et cinq clips du mode Play dans `build/PLEIN-AXE-Captures`. Les vues de menu, la pause et le lancement utilisent le fichier livré. La planche des icônes est temporaire. Les buts et tirs sur le poteau utilisent une copie de test avec préparation côté serveur. Les replays proviennent du jeu. Les vidéos contiennent une piste audio et sont limitées à environ 30 images/s. Le 1440p est contrôlé à sa taille simulée, puis exporté en 1080p par Studio.
- **Périmètre.** L’émulateur de Studio ne valide pas une manette physique, un écran tactile réel ou une console. Sur les formats verticaux, le test dirige le focus avec une validation au clavier. Pas d’essai exhaustif des saisons, du jeu en ligne ou de toutes les cartes graphiques. Selene, StyLua, compilation Luau et vérification Git sur les fichiers concernés. Aucune intervention sur les données du joueur.

## Version 2.17.0 · Finitions des menus · 12 décembre 2026

Construction locale Rojo `build/PleinAxe-v2.17.0.rbxl` · SHA-256 `51EDA168E1729C2C0306C129B7152521F77B2D0AE967602A178211D088977881`. Les changements portent sur l’affichage du menu. Les modes, la simulation, les sauvegardes, les commandes et les ressources externes restent inchangés. Aucune publication Roblox.

### Revue visuelle

- **Accueil et réglages.** Le texte est un peu plus éloigné des pictogrammes. Les titres partagent une hauteur et une marge de référence. Les légendes de commandes et le statut du profil ont été revus sur petits écrans. Les dessins des icônes sont conservés.
- **Carrières et entraînement.** Les listes de clubs, les fiches de saison et d’exercice utilisent un fond vert sombre avec un texte clair. Le club choisi, l’adversaire et les actions principales se distinguent davantage. Les titres de l’arène et des statistiques suivent la même grille.
- **Scènes 3D.** L’exposition, les projecteurs, la profondeur de champ et le contraste de la salle tactique ont été ajustés. Dans la galerie, le joueur reste plus de trois quarts quand il échange avec ses coéquipiers. Le tissu, les coiffures et les emblèmes ont été contrôlés dans la scène. Les maillages et les textures n’ont pas été remplacés.
- **Portraits.** En 414 × 896, le point de contrôle au sommet du crâne dépassait de 4,4 px dans un cas de référence. Après recadrage des deux aperçus, une deuxième inspection a révélé que le joueur pouvait encore apparaître de profil et ses jambes dépasser sous la fiche. La passe suivante adapte l’axe à sa place dans le groupe et atténue le décor autour du portrait. Le fondu suit la caméra sans retarder la prise de focus.

- **Petits écrans.** Sur la capture en 896 × 414, l’inscription du vestiaire se superposait au logo. Le haut du décor est maintenant masqué à l’arrivée sur la fiche compacte. Dans l’accueil vertical, le joueur a été reculé et le dégradé déplacé pour dégager le ballon et le titre du match.

### Contrôles dans Studio

- **Méthode.** Mode Play Solo dans une copie Rojo instrumentée pour la première image, puis dans le fichier de livraison ouvert séparément. Le client de test utilise les interactions de l’interface et la caméra réelle. Les scripts temporaires restent hors de la construction de livraison.
- **Personnages et fiches.** `studio-menu-details` a parcouru les 16 cartes de Vesper Rive et 23 fiches dans cinq catégories, en 1920 × 1080 puis en 414 × 896. Pour chaque joueur, il a comparé le nom, le numéro, la présence du maillot texturé et le point projeté au sommet du crâne. Chaque carte a été désélectionnée avant d’en ouvrir une autre. 570 contrôles par format, aucune anomalie détectée. Les exercices eux-mêmes n’ont pas été joués.
- **Caméra et animation.** 16 contrôles de caméra, dont le passage par le tunnel, le changement de joueur et l’interruption d’un trajet. Les 16 contrôles de fondu et de mouvement et les 26 états de navigation ont réussi. En entrée manette injectée, 82 contrôles réussis sur la première passe et 81 sur la dernière, le nombre dépendant des images du trajet. La salle tactique apparaît après 1,08 à 1,10 s de trajet, la validation reçue pendant le trajet est conservée. Le contenu Carrière joueur est lisible de 132 à 133 ms après la prise de focus. Aucun flou résiduel au retour.
- **Mouvements.** Lors du premier enchaînement de tests, la galerie était déjà animée au démarrage du test de dialogue et l’essai caméra suivant a commencé dans la mauvaise rubrique. Reprise dans une nouvelle session depuis Match rapide selon les prérequis. Les jongles gauche, droite, gauche, l’appui, la réponse d’un coéquipier, les regards, le geste au maillot et le retour du tissu ont été mesurés. Dérive du pied d’appui de 0,0074 stud, réponse en 3,39 s et extension du maillot de 0,042 stud. La caméra a ensuite validé son parcours complet.

- **Boutons, icônes et sons.** 150 contrôles de souris, de focus, de pression, de retour et de déclenchement audio ont réussi. L’essai des sons surveille leur chargement et leur lecture, sans validation auditive sur chaque périphérique. Les 29 symboles ont été contrôlés à 16, 21, 31 et 42 pixels, soit 116 rendus chargés. La planche d’inspection et les captures de commandes clavier, souris, Xbox et PlayStation ont été relues.
- **Manette émulée.** Navigation avec les boutons LB et RB, validation et retour dans l’émulateur de commandes de Studio. Pendant une autre séquence de 14 changements rapides, le test relève le focus, le survol et l’échelle des boutons quittés. Aucune anomalie de focus, de survol ou d’échelle détectée. Après stabilisation, une seule page visible (`Match`), transparence du contenu à 0, flou à 0,00. La rubrique multijoueur reste désactivée.
- **Parcours.** Les captures couvrent les deux carrières sur profil local, la création du joueur, la progression, le classement, la configuration, les commandes, l’affectation puis son annulation, l’équipe, l’académie, l’arène et les statistiques. Lancement de Match rapide, pause, ouverture des remplacements, reprise et retour au menu.

### Résolutions du fichier livré

`studio-menu-layout` vérifie les limites, les alignements, les espacements et les zones d’action. `studio-menu-finish` vérifie les libellés, les fondus, le cadre des portraits en mouvement et la disparition des masques. Les totaux incluent des assertions répétées à des tailles et sur des images différentes. 6 548 contrôles cumulés.

| Surface de jeu | Mise en page | Finitions | Échecs |
|---|---:|---:|---:|
| 1920 × 1080 | 459 | 634 | 0 |
| 2560 × 1440 | 459 | 634 | 0 |
| 1366 × 768 | 461 | 634 | 0 |
| 896 × 414 | 432 | 639 | 0 |
| 414 × 896 | 442 | 656 | 0 |
| 390 × 844 | 442 | 656 | 0 |

### Fluidité du menu

Mesures `RenderStepped` en 1920 × 1080 sans enregistrement. Chaque passage comporte cinq secondes au repos puis six changements de rubrique avec 0,65 s d’intervalle et un retour à l’accueil. Les valeurs sont des millisecondes par image. Le P95 correspond au temps sous lequel sont rendues 95 % des images.

| Passage | Accueil, P95 | Accueil, maximum | En mouvement, P95 | En mouvement, maximum | Images > 33,33 ms en mouvement |
|---|---:|---:|---:|---:|---:|
| A | 17,76 | 18,19 | 17,90 | 24,89 | 0 / 386 |
| B | 17,64 | 19,13 | 18,04 | 77,97 | 3 / 378 |
| C | 17,66 | 18,53 | 17,91 | 25,85 | 0 / 386 |
| D | 17,37 | 17,89 | 17,71 | 24,82 | 0 / 388 |
| E | 17,71 | 18,18 | 17,76 | 25,76 | 0 / 387 |
| F | 17,53 | 18,20 | 17,96 | 34,12 | 1 / 383 |

La série A et les séries B à E proviennent de deux sessions de la copie instrumentée. La série F provient du fichier local sans sonde. Ces six passages ont précédé le dernier ajustement des formats compacts. Sur les 2 308 images de transition, quatre ont dépassé 33,33 ms. Le pic de 77,97 ms du passage B n’a pas pu être attribué à une rubrique. Les trois parcours suivants ont été instrumentés avec le nom de la page et l’instant du dépassement. Aucun n’a reproduit ce pic. **Un ralentissement ponctuel reste possible.** Le témoin 2.16 affichait un P95 de 18,02 ms et un maximum de 34,15 ms sur un seul passage. Ces résultats ne prouvent pas de gain de performances durable.

Premier tour de `studio-menu-cold` dans la copie instrumentée, avec des maxima arrondis de 33 ms pour Mon équipe, 25 ms pour la Carrière joueur, 30 ms pour les Paramètres, 22 ms pour la Carrière manager, 20 ms pour l’Entraînement et 24 ms pour Match rapide. Sur le deuxième tour, le maximum toutes rubriques confondues est de 25 ms.

Le chargement d’un match a été mesuré séparément pendant cette même passe. Maximum de 68,6 ms dans la copie locale de test, puis de 57,1 ms dans le fichier local avec enregistrement en cours. Ces valeurs ne sont pas directement comparables. L’initialisation des joueurs et le moteur de match ne font pas partie de cette retouche du menu.

**Après le dernier ajustement mobile.** Deux parcours supplémentaires de six transitions ont été réalisés hors enregistrement. Dans la copie instrumentée, P95 de 17,87 ms, maximum de 32,94 ms en mouvement et un pic de 48,20 ms au repos. Dans le fichier livré, médiane de 16,65 ms, P95 de 18,02 ms et maximum de 32,66 ms en mouvement, maximum de 31,41 ms au repos. Aucune des 768 images en mouvement de ces deux parcours n’a dépassé 33,33 ms. Lors du lancement d’une rencontre sur le fichier livré, le maximum atteint 57,60 ms avec la vidéo active.

### Preuves et limites

- **Compilation et analyse.** Sources Luau modifiées et deux tests compilés avec `luau-compile`. Selene, StyLua et contrôle des différences Git. La version Rojo livrée a été ouverte séparément dans Studio, avec vérification de l’absence de la sonde de démarrage et du dispositif de tir de test.
- **Dossier d’envoi.** `build/PLEIN-AXE-Captures/A-LIRE.html` réunit 34 captures et cinq vidéos du mode Play. Les deux vidéos de navigation et les prises de lancement proviennent du fichier livré. Les tirs de but et de poteau sont préparés côté serveur dans une copie locale de même source. L’affichage, la lecture et l’interruption proviennent du jeu. La planche des pictogrammes est un écran temporaire de contrôle.
- **Limites.** La manette a été émulée dans Studio. Le téléphone et la console physiques, le tactile au doigt, le rendu sur GPU mobile et les autres niveaux de qualité restent à vérifier. Les préréglages verticaux utilisent le focus et la validation clavier. Les vidéos sont limitées à environ 30 images/s. La capture du format 2560 × 1440 est ramenée à 1920 × 1080 par Studio. Aucun essai exhaustif des combinaisons de tenues, des sauvegardes, des matchs entiers, des saisons ou du multijoueur pendant cette revue du menu.

## Version 2.16.0 · Lecture des replays et interruption en plan large · 12 décembre 2026

Construction locale Rojo `build/PleinAxe-v2.16.0.rbxl` · SHA-256 `B18CBC43E308CBAB830375C49F054DA5784A9891D16A1D87DB15B3E2CE624CEE`. La simulation, les décisions de match, les données sauvegardées, le cadrage et la durée du ralenti restent inchangés. Aucune publication Roblox.

### Résultats

- **Interruption pendant le plan large**. Le maximum des dix premières images de retour passe de 38,8–47,5 ms sur trois prises témoins à **22,3–24,8 ms** sur six essais après correction. La médiane passe de 41,5 à 24,7 ms, soit 40,5 % de moins. Après les dix premières images, aucun intervalle supérieur à 22,8 ms pendant le reste de la première seconde sur ces six essais.
- **Lecture intégrale d’un but**. La médiane des P95 par prise passe de **28,8 à 22,5 ms**. Sur les 1,5 premières secondes elle descend de 28,9 à 23,0 ms. Le pic le plus élevé des quatre lectures finales complètes est de 25,9 ms. À la fin automatique, le pic médian sur dix images descend de 33,5 à 21,0 ms.
- **Les 60 images/s constantes ne sont pas garanties.** Les 14 prises finales sans vidéo ne dépassent pas 33,33 ms pendant le ralenti ou la première seconde du retour, mais plusieurs intervalles dépassent 16,67 ms. Le pire intervalle de lecture des 14 prises est de 31,6 ms pendant le test du passage tardif. Hors replay, le lancement du premier match reste plus lourd, avec des pointes de 56,4 et 54,7 ms sur les deux sessions.
- Les deux versions ont été rejouées sur ce PC en Play Solo à 1920 × 1080 simulé, avec une seule fenêtre Studio et une cadence du direct voisine de 60 images/s. La charge varie. Dans une série antérieure à fréquence plus élevée sur la même machine, la 2.15 atteignait 32,5 à 34,9 ms en sortie anticipée. Les prises de cadences différentes et les prototypes sont traités séparément. Ces essais ne mesurent pas les performances sur un téléphone, une console ou un serveur public.

### Corrections retenues

- `MatchKits` isole le rendu des personnages au moyen d’un `Humanoid` local sans machine à états, sans pilotage des articulations ni affichage du nom ou de la vie. Dans une expérience sur la version témoin déjà chargée, l’ajout de ce composant seul a donné 25,2 et 24,9 ms en sortie anticipée. Les modèles du match et leurs copies gardent les mêmes vêtements.
- `ReplayRig` conserve les soudures des détails sur les quinze pièces de pose de chaque joueur en plein écran. Le ballon garde sa coque soudée et son décalage d’origine. La lecture n’interpole pas séparément chaque panneau, lacet ou flocage. Le rendu de l’incrustation conserve ses décalages explicites et sa cadence de 24 Hz.
- `Replay:draw` range les personnages sortant du champ dans le même `BulkMoveTo` que la balle et les poses visibles. La fermeture restaure immédiatement les joueurs réels. Les copies n’interagissent pas avec le terrain et leur destruction reste échelonnée. Dans une prise MicroProfiler, le retrait groupé a pris jusqu’à 1,82 ms et la restauration des masques jusqu’à 2,57 ms. Le pic de `updateInvalidatedFastClusters` était de 7,77 ms. Les maxima des tâches CPU ne s’additionnent pas.
- Les essais avec moteurs sur les copies, changement de hauteur de caméra et retour progressif des joueurs hors champ ont été écartés. Le dernier atteignait encore 42,0 ms. Les séries ci-dessous utilisent les angles d’origine et la même touche de passage.

### Protocole et relevés Studio

Ouverture de **Match rapide** et clic sur **Lancer le match** via les entrées virtuelles. Une construction locale de diagnostic emploie `studio-replay-shot.luau` pour préparer les placements et la trajectoire initiale du tir. Le jeu traite la frappe, le but ou la collision sur le poteau et déclenche lui-même le replay. Le client presse **Entrée** environ 0,64 s après l’apparition pour une interruption précoce ou 2,55 s pour le gros plan. Deux sessions F5 indépendantes A et B pour la version 2.16. Les tests de visibilité, les contrôles d’attaches, le profilage et les vidéos ont leurs propres prises.

`studio-replay-sample.luau` mesure les intervalles réels entre images (`RenderStepped`). Durées en ms, sauf la durée de lecture en secondes. « Début » désigne le P95 sur les premières 1,5 s ou jusqu’à l’interruption. « Lecture » couvre tout le ralenti visible, « >33 » compte ses intervalles au-delà de 33,33 ms. « 1re » désigne le premier intervalle après la fermeture, « Sortie » le plus long des dix premiers et « Suite » le plus long après ces dix jusqu’à une seconde. « P95 1 s » inclut la seconde entière. Calculs sur les valeurs non arrondies.

| Version | Situation | Durée (s) | Début P95 | Lecture P95 | Pic lecture | >33 | 1re | Sortie | Suite | P95 1 s |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 2.15 | But passé en plan large | 0,7 | 27,8 | 27,8 | 35,4 | 1 | 47,5 | 47,5 | 19,0 | 21,8 |
| 2.15 | But complet | 3,2 | 29,3 | 28,6 | 33,9 | 1 | 28,4 | 28,4 | 21,8 | 21,9 |
| 2.15 | But passé en plan large | 0,7 | 28,7 | 28,7 | 35,5 | 1 | 38,8 | 38,8 | 20,8 | 22,9 |
| 2.15 | But complet | 3,2 | 28,4 | 28,9 | 83,2 | 2 | 38,7 | 38,7 | 23,8 | 23,8 |
| 2.15 | But passé en plan large | 0,7 | 32,2 | 32,2 | 36,4 | 1 | 41,5 | 41,5 | 22,8 | 22,8 |
| 2.15 | Poteau | 2,3 | 33,2 | 33,0 | 33,6 | 2 | 21,6 | 21,6 | 21,7 | 21,3 |
| 2.16 A | But passé en plan large | 0,7 | 25,4 | 25,4 | 25,5 | 0 | 24,4 | 24,4 | 22,8 | 20,1 |
| 2.16 A | But complet | 3,2 | 23,3 | 22,6 | 24,0 | 0 | 17,2 | 22,5 | 19,3 | 20,9 |
| 2.16 A | But passé en plan large | 0,7 | 23,6 | 23,6 | 23,9 | 0 | 24,6 | 24,6 | 19,6 | 21,9 |
| 2.16 A | But complet | 3,2 | 23,3 | 23,0 | 25,1 | 0 | 19,4 | 21,2 | 18,5 | 19,4 |
| 2.16 A | But passé en plan large | 0,7 | 22,8 | 22,8 | 24,0 | 0 | 24,8 | 24,8 | 20,9 | 20,9 |
| 2.16 A | Poteau | 2,3 | 21,5 | 21,4 | 22,8 | 0 | 20,2 | 20,2 | 19,4 | 19,1 |
| 2.16 B | But complet | 3,2 | 22,8 | 22,2 | 25,9 | 0 | 19,3 | 20,5 | 18,6 | 20,2 |
| 2.16 B | But passé en plan large | 0,7 | 23,8 | 23,8 | 24,4 | 0 | 24,7 | 24,7 | 20,5 | 21,4 |
| 2.16 B | But complet | 3,2 | 22,6 | 22,5 | 24,0 | 0 | 20,2 | 20,9 | 18,6 | 19,0 |
| 2.16 B | But passé en plan large | 0,7 | 23,4 | 23,4 | 24,5 | 0 | 22,6 | 24,8 | 21,1 | 22,4 |
| 2.16 B | But passé en plan large | 0,7 | 23,2 | 23,2 | 23,4 | 0 | 22,3 | 22,3 | 20,6 | 21,3 |
| 2.16 B | Poteau | 2,3 | 22,1 | 22,0 | 28,1 | 0 | 17,8 | 17,8 | 18,5 | 18,0 |
| 2.16 B | Poteau passé | 0,7 | 22,3 | 22,3 | 22,4 | 0 | 19,1 | 21,0 | 21,1 | 19,7 |
| 2.16 B | But passé en gros plan | 2,6 | 26,3 | 25,3 | 31,6 | 0 | 19,8 | 25,4 | 18,8 | 23,3 |

### Contrôles distincts

- `studio-replay-visibility.luau` a contrôlé 1 211 présences dans le champ sur 166 images d’un but complet et 372 sur 31 images avant interruption. Aucun maillot réel visible en double, aucun masque résiduel au retour. Copie par copie, les dossiers ont disparu après 377 et 374 ms respectivement. Le direct avait déjà repris.
- `studio-replay-joints.luau` a mesuré 302 pièces ancrées et 2 048 soudures actives dont 49 panneaux de ballon. Sur 150 images de lecture complète et 29 images avant interruption, la balle était dans le cadre à chaque mesure. Dérive maximale de position des attaches inférieure à 0,00008 stud, rayon des panneaux de 0,2525 stud. Aucun élément libre, détectable ou en collision, ni équipement de copie sur la pelouse au retour.
- `studio-match-kits.luau` a retrouvé les 22 joueurs et trois officiels, 923 maillages, 331 éléments tissés, 2 485 soudures et treize moteurs par personnage. Les sondes de visibilité et de raccords sont absentes du place livré.
- Les six fichiers Luau modifiés ou ajoutés compilent. StyLua et Selene ne signalent aucune anomalie. La suite locale `tests/match-smoke.ps1` réussit trois matchs complets, 319 scénarios de jeu, 14 contrôles de l’historique des replays (194 images, 1 909 736 octets) et six contrôles de la présentation des tirs au but. Ces trois matchs sont des simulations hors Studio.

### Vérification du fichier de livraison et médias

Le place de livraison a été rouvert en mode Play, sans préparation de tir dans `Server` ni script dans `ReplicatedFirst`. Lancement depuis le menu, entrée sur le terrain et contrôle des tenues dans le match. Les tests de menu ont validé 150 contrôles de boutons et 29 icônes. Les 2 695 vérifications de disposition se répartissent sur six résolutions simulées (1920 × 1080, 2560 × 1440, 1366 × 768, 896 × 414, 414 × 896 et 390 × 844). Ces contrôles de disposition concernent les interfaces, pas les performances des replays sur chaque appareil.

Les commandes virtuelles à la souris et l’émulateur de manette ont permis de parcourir les menus sur un profil Studio local. Les pages de carrière, la pause, les remplacements, la reprise et le retour au menu ont été ouverts. En match, les 292 textures tissées des 22 joueurs étaient appliquées, sans maillage vide ni masqué. Aucune erreur relevée dans les sorties de console consultées. La commande de passage des replays a été testée au clavier. Le passage sur manette physique et par écran tactile, les ralentis de faute et d’arrêt et un match humain complet en Studio restent à vérifier.

La galerie de cette version contient 34 captures et cinq vidéos. Les deux clips de replay et les captures 32 à 34 viennent de la copie de test des mêmes sources. Les autres prises viennent du fichier de livraison. Les clips montrent le déroulement à environ 30 images/s avec son. Les temps d’image du tableau proviennent des mesures en jeu hors enregistrement.

## Version 2.15.0 · Retour au match après ralenti · 12 décembre 2026

Construction locale Rojo `build/PleinAxe-v2.15.0.rbxl` · SHA-256 `0E6305E50B8FFCD08D86F007FFC1E6B7C545B629597982183D81072E15B2EBA3`. Les changements concernent la présentation locale des replays et la caméra. Aucune modification du serveur, de la physique, des commandes ou des sauvegardes. Aucune publication Roblox.

### Résultat sur les buts

Le pic médian des dix premières images après un but revu jusqu’au bout est passé de **51,0 à 29,1 ms** sur ce poste, soit environ 43 % de moins. Plage mesurée de **28,4 à 33,2 ms** sur cinq sorties automatiques, contre 48,9 à 52,2 ms sur trois sorties avant correction. Après ces dix images, le pire intervalle dans le reste de la première seconde a été de 20,9 ms sur ces cinq sorties.

**La fluidité parfaite à 60 images/s reste hors d’atteinte sur certaines images.** Une interruption au clavier pendant le plan large atteint encore 45,6 et 46,1 ms. Les deux équipes sont alors largement cadrées. Avec une interruption plus tardive en gros plan, le pic est de 25,4 ms. Le temps de lecture avant la sortie varie aussi. Le P95 des buts complets monte à 28,8–29,7 ms sur la série finale, contre 24,6–25,4 ms sur la série témoin. Une entrée en incrustation sur poteau a atteint 53,8 ms. Le gain mesuré concerne principalement le retour du plein écran.

### Diagnostic et changements

- La version précédente retirait les vingt copies du monde 3D et réaffichait les joueurs réels ensemble. Dans une trace MicroProfiler du retour, le rappel de rendu a pris jusqu’à 20,9 ms et la préparation de la scène jusqu’à 15,8 ms. Dans une trace finale du même tir, ces maxima ont été de 2,0 et 9,8 ms. Ces durées CPU proviennent d’échantillons séparés et ne s’additionnent pas.
- Masquage des acteurs réels selon la caméra de replay, marge pour les membres hors axe, conservation puis restauration des transparences initiales. Le ballon et les annotations restent masqués sur toute la lecture plein écran.
- À la fermeture, retrait immédiat du ballon de replay et déplacement groupé des seules copies encore visibles. Les autres sont déjà réparties sous la pelouse. La destruction se poursuit à raison d’un joueur par image rendue, même si plusieurs mises à jour moteur surviennent dans l’intervalle. La version d’essai qui rendait les copies transparentes a été écartée après un pic de 41,3 ms sur une sortie automatique.
- La caméra quitte le gros plan avec une accélération progressive sur 180 ms. La télémétrie de deux sorties a montré un premier déplacement vertical d’environ 2 unités au lieu de 11 lors de l’essai intermédiaire. Les entrées et le retour au jeu n’attendent pas la destruction des copies.

### Mesures dans Studio

Play Solo, écran simulé 1920 × 1080, même PC, clic virtuel sur **Lancer le match**. Témoin 2.14.0 puis deux sessions F5 indépendantes de la 2.15.0. Dans des copies de diagnostic construites depuis les mêmes sources, `studio-replay-shot.luau` prépare les positions et la vitesse initiale d’un tir. La rencontre, le but ou le choc sur le montant et la lecture utilisent le code du jeu. Ni enregistrement vidéo ni profilage actif pendant ces mesures. Le test `studio-replay-sample.luau` échantillonne les intervalles réels de rendu. Durées en ms, P95 au 95e centile.

« Lecture » désigne la période où l’interface de replay est visible. « Première » est le premier intervalle suivant la fermeture. « Sortie » est le maximum des dix premiers intervalles. « P95 1 s » inclut toutes les images de la première seconde. « Suite » est le maximum après les dix premières images jusqu’à une seconde. L’interruption utilise Entrée environ 0,64 s après l’apparition du ralenti, sauf pour la prise tardive vers 2,55 s.

| Essai | Action | Images lues | P95 lecture | Pic lecture | Première | Sortie | P95 1 s | Suite |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 2.14 A.1 | But | 178 | 25,4 | 35,3 | 48,9 | 48,9 | 21,3 | 21,3 |
| 2.14 A.2 | But | 181 | 24,6 | 33,8 | 52,2 | 52,2 | 24,2 | 18,6 |
| 2.14 A.3 | But | 177 | 25,3 | 37,1 | 51,0 | 51,0 | 21,5 | 21,6 |
| 2.14 A.4 | But passé | 37 | 33,6 | 36,0 | 51,8 | 51,8 | 18,9 | 18,9 |
| 2.14 A.5 | Poteau | 111 | 32,1 | 46,0 | 20,4 | 20,4 | 18,0 | 18,6 |
| 2.15 A.1 | But | 170 | 28,8 | 34,0 | 29,5 | 29,5 | 19,3 | 20,9 |
| 2.15 A.2 | But | 160 | 28,8 | 37,8 | 28,5 | 28,5 | 20,7 | 19,4 |
| 2.15 A.3 | But | 161 | 28,8 | 37,2 | 33,2 | 33,2 | 18,3 | 17,8 |
| 2.15 A.4 | But passé | 27 | 33,3 | 34,1 | 45,6 | 45,6 | 18,4 | 18,4 |
| 2.15 A.5 | Poteau | 106 | 32,8 | 33,9 | 21,4 | 21,4 | 21,7 | 23,6 |
| 2.15 B.1 | But | 162 | 29,7 | 42,2 | 28,4 | 28,4 | 19,1 | 19,6 |
| 2.15 B.2 | But passé | 27 | 32,5 | 33,3 | 46,1 | 46,1 | 20,5 | 19,0 |
| 2.15 B.3 | But | 159 | 29,7 | 38,1 | 29,1 | 29,1 | 17,9 | 17,9 |
| 2.15 B.4 | Poteau | 110 | 32,3 | 36,8 | 27,6 | 27,6 | 21,0 | 21,0 |
| 2.15 B.5 | Poteau passé | 23 | 44,1 | 53,8 | 20,7 | 22,3 | 20,7 | 21,5 |
| 2.15 B.6 | But passé en fin de plan | 126 | 29,0 | 33,9 | 25,4 | 25,4 | 18,5 | 18,6 |

### Contrôles distincts des mesures

- Trois vérifications avec `studio-replay-visibility.luau`, dont une interruption anticipée. Sur 348 images au total, les 2 570 observations de joueurs réels dont le repère central était cadré ont toutes trouvé le maillot masqué. Jusqu’à 14 copies présentes à l’image. À la sortie, les maillots ont été restaurés immédiatement et les copies hors champ ont été libérées en 359 à 364 ms. Aucun retrait groupé détecté.
- `studio-match-kits.luau` a retrouvé 25 personnages, 923 maillages, 331 textiles et 2 485 soudures actives après les séries de tests, sans dossier de replay résiduel.
- Compilation Luau, Selene et vérification de format StyLua sans erreur sur les six fichiers de code modifiés ou créés. `tests/match-smoke.ps1` a joué trois matchs complets hors Studio (1–0, 0–0 et 0–2). Les 319 situations de jeu, les 14 contrôles du tampon de replay et les 6 contrôles de présentation des tirs au but ont réussi.
- Le place de livraison a été lancé depuis Match rapide. Test de pause, ouverture du panneau de remplacements, reprise et retour au menu. Les 150 contrôles des boutons ont réussi. L’inspection de la disposition sur six vues simulées (1920 × 1080, 2560 × 1440, 1366 × 768, 896 × 414, 414 × 896, 390 × 844) n’a signalé aucune anomalie. La console de la dernière session était vide.

### Livraison et limites

Les tests de replays dans Studio sont des séquences de match rapide avec tirs préparés. Le fichier livré a été ouvert séparément et vérifié sans sonde dans ReplicatedFirst ni déclencheur de tir dans le serveur. Les trois matchs complets de la suite Luau ne sont pas des parties jouées en entier dans Studio. Le débit réel sur mobile, console et serveur distant ainsi que les effets du trafic réseau restent à vérifier. Les contrôles à la manette ont utilisé l’émulateur de Studio.

Le dossier `build/PLEIN-AXE-Captures` propose une galerie, le place local, le rapport, 34 captures et 5 vidéos sonorisées. Les images 32 à 34 et les clips 03 et 05 montrent les situations préparées sur la copie de test. Les autres prises proviennent du fichier livré. La vidéo est conservée à vitesse réelle. Sa cadence de capture ne mesure pas la fluidité de chaque image du moteur.

## Version 2.14.0 · Lancement de match et ralentis · 12 décembre 2026

Construction locale Rojo `build/PleinAxe-v2.14.0.rbxl` · SHA-256 `30E44E19883B7A02719992A4B9138EA72E7CFB6BE98AD23A1B23A54465432534`. Les sondes et la commande de tir de test sont absentes du place livré. Aucun changement de sauvegarde. Aucune publication Roblox.

### Premier match depuis le menu

Play Solo, écran Studio 1920 × 1080, session F5 neuve à chaque ligne, même poste, sans capture vidéo. Les caches de Studio et du système peuvent rester chauds. Le débit de rendu de Studio varie entre les essais, particulièrement sur B et C. Les valeurs sont des mesures locales, sans limite d’images imposée par le test. Le pic historique de 219 ms n’a pas été reproduit pendant les deux nouveaux essais de la version précédente.

`tests/studio-match-launch.luau` simule le clic sur **Lancer le match** et suit les intervalles de rendu dans les sept premières secondes. Durées en millisecondes. P95 indique que 95 % des images sont rendues en ce temps ou moins. Les trois dernières colonnes donnent les délais depuis le clic jusqu’aux 22 modèles, à la fermeture du menu et aux 22 maillots sculptés chargés. Ces délais ne mesurent ni le démarrage de Studio ni la durée de l’introduction.

| Version | Images | P95 | Pic | Images > 50 ms | 22 modèles | Sortie menu | 22 maillots |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 2.13 A | 356 | 38,2 | 115,6 | 7 | 501 | 501 | 1898 |
| 2.13 B | 332 | 47,5 | 139,4 | 14 | 541 | 541 | 2197 |
| 2.14 A | 401 | 21,2 | 54,3 | 1 | 296 | 296 | 575 |
| 2.14 B | 677 | 19,3 | 48,1 | 0 | 293 | 293 | 568 |
| 2.14 C | 1077 | 11,3 | 40,9 | 0 | 402 | 473 | 1000 |
| 2.14 D | 401 | 20,3 | 61,0 | 2 | 246 | 283 | 582 |

Le serveur crée toujours un squelette par battement. Les deux files entrent maintenant par rang, gardiens en tête. L’ordre de simulation reste identique. Le client réutilise les maillages du menu et monte les détails sur les repères animés. Le fondu du tunnel garde sa durée de 340 ms et s’éclaircit plus progressivement. Aucun délai supplémentaire n’est imposé aux boutons. La relecture de la première vidéo d’essai a montré un gardien apparaissant derrière les premiers joueurs. Sur la prise retenue, les deux gardiens sont visibles en tête dès la sortie du tunnel.

Le comptage des descendants de Footballers et Officiels passe de 6 876 à 806 sur le serveur, soit 88 % d’objets en moins dans ces deux groupes. Il s’agit d’un nombre d’instances, pas d’une mesure en octets réseau. Le client conserve 6 876 descendants. `tests/studio-match-kits.luau` a retrouvé 25 personnages, 13 articulations par personnage, 923 maillages, 331 textures appliquées et 2 485 soudures actives, sans masque de replay résiduel. Les 22 footballeurs totalisent 812 maillages et 292 textiles.

### Replays de tirs reproductibles

Dans la copie de mesure, `tests/studio-replay-shot.luau` prépare les positions et la vitesse du tir côté serveur. Les collisions, le but ou le poteau déclenchent le vrai replay. `tests/studio-replay-sample.luau` relève les intervalles de rendu pendant la lecture. Entrée = maximum des 450 premières ms visibles. Sortie = maximum des dix images qui suivent la fermeture. Chaque ligne associe un but en plein écran et un poteau en incrustation, sans enregistrement vidéo. La quatrième session a servi à la vidéo des tirs et aux interruptions.

| Version | But images | Entrée | P95 | Pic | Sortie | Poteau images | Entrée | P95 | Pic | Sortie |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 2.13 A | 148 | 41,5 | 26,4 | 41,5 | 52,1 | 63 | 53,7 | 56,9 | 67,0 | 42,1 |
| 2.13 B | 151 | 45,0 | 26,4 | 45,0 | 51,3 | 83 | 42,5 | 39,7 | 42,5 | 27,5 |
| 2.14 A | 178 | 42,0 | 25,7 | 50,8 | 51,4 | 106 | 34,2 | 33,1 | 34,2 | 19,4 |
| 2.14 B | 334 | 38,9 | 14,1 | 38,9 | 55,0 | 220 | 30,3 | 24,2 | 30,3 | 13,7 |
| 2.14 C | 181 | 37,6 | 26,8 | 37,6 | 51,1 | 104 | 34,9 | 33,8 | 35,2 | 23,1 |

Les deux caméras utilisent la pose finale de l’image pour écarter les copies hors champ avant de calculer les accessoires. La balle et tous les acteurs visibles sont déplacés en un seul lot. Les angles peuvent changer sans perdre l’historique des autres joueurs. L’incrustation à 24 Hz simplifie les très petits éléments du visage, des numéros et des chaussures. Le plein écran garde les détails. Le dossier de replay est détaché en une fois, puis les copies sont détruites par groupes de deux hors scène. Un essai intermédiaire de déplacement sous le stade a entraîné un pic de 98 ms en sortie et a été abandonné.

- Lecture complète des trois paires, 55 à 57 échantillons par séquence, environ 49 unités de déplacement de balle sur but et 42 sur poteau. Les six lectures sont arrivées à leur terme.
- Entrée clavier pour interrompre le but puis le poteau après environ 0,7 s. Aucun dossier résiduel, aucune pièce du match restée masquée. Pause, retour au menu et deuxième lancement réussis. Pic de 65,8 ms sur cette relance, exclue des premiers lancements car l’ancien effectif est encore présent au clic.
- La fenêtre sur poteau progresse sur les trois essais. Pour le plein écran, la sortie à 51–55 ms reste perceptible et le pic de lecture atteint encore 50,8 ms sur un essai. Les mesures ne permettent pas de conclure à une amélioration systématique du plein écran.

### Vérifications complémentaires

- Ouverture de la construction destinée à l’envoi dans Studio, sans commande de tir de test ni script ajouté dans ReplicatedFirst. Un dernier lancement sans vidéo sur ce fichier (399 images) a donné un pic de 51,4 ms, un P95 de 22,4 ms, une sortie du menu à 304 ms et les 22 maillots à 574 ms. La prise de lancement 1080p a mesuré un pic de 54,4 ms avec vidéo activée. Une tentative de capture précédente visait le bouton d’une page inactive alors que la carrière manager était ouverte. Elle a été écartée. La sonde vérifie maintenant que Match rapide est affiché avant d’envoyer le clic.
- 150 contrôles des boutons réussis avec la souris virtuelle et les événements de focus. La planche des 29 icônes a chargé 116 échantillons. Les contrôles de disposition n’ont signalé aucun défaut sur les vues simulées 1920 × 1080, 2560 × 1440, 1366 × 768, 896 × 414, 414 × 896 et 390 × 844. Les films de navigation utilisent l’entrée virtuelle et l’émulateur de manette de Studio.
- Compilation Luau, Selene, StyLua et contrôle des différences Git sur les fichiers modifiés sans erreur. `tests/match-smoke.ps1` a joué trois matchs complets hors Studio sur les modules serveur (1–0, 0–0 et 0–2). Les 319 situations de jeu, les 14 contrôles de mémoire du replay et les 6 contrôles de présentation des tirs au but ont réussi.
- Les séquences dans Studio couvrent les démarrages, les tirs préparés, les ralentis, la pause, l’ouverture du panneau de remplacements, la reprise et le retour au menu. Les dernières sessions de validation n’ont affiché aucune erreur dans la console. Aucun match entier chronométré dans Studio, aucune mesure sur appareil physique mobile, manette physique, appareil sans accès aux API Mesh / Image ou serveur public en réseau. Il reste à mesurer la fermeture du plein écran sur ces configurations. Aucun test de persistance sur un compte distant pendant cette passe.

### Dossier d’envoi

`build/PLEIN-AXE-Captures` contient le place local, le rapport, une galerie, 33 captures et quatre vidéos avec audio. Les deux captures de replay et le clip but/poteau proviennent de la copie de test aux trajectoires préparées. Les autres prises viennent du place livré. Les vidéos sont encodées à partir de la capture Studio, à vitesse réelle. Leur cadence d’enregistrement ne mesure pas celle du jeu.

## Version 2.13.0 · Premier affichage, transitions et ralentis · 12 décembre 2026

Construction locale Rojo `build/PleinAxe-v2.13.0.rbxl`. SHA-256 `90A7AF4A917131D5813248989F727E6798D82CAFE51B5FEE85C7922D765BCEEB`. Aucun changement de sauvegarde. Aucune publication Roblox.

### Chargement et commandes

Play Solo sur le même poste, fenêtre 2531 × 1124, sans vidéo pendant la mesure. Chaque essai repart de F5 avec une nouvelle session. Les caches de Studio et du système peuvent rester chauds. `studio-menu-startup.client.luau` est ajouté à ReplicatedFirst dans une copie locale de diagnostic. Les délais partent de la sonde. La première image désigne l’intervalle de rendu où les commandes deviennent visibles. Les colonnes suivantes couvrent les cinq secondes qui suivent. Toutes les durées sont en ms.

| Version et essai | Boutons visibles | Joueur visible | Première image | Images suivantes | P95 | Maximum | Plus de 33,33 ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 2.12.0 · 1 | 2107 | 2797 | 141,0 | 294 | 18,41 | 73,9 | 1 |
| 2.12.0 · 2 | 2179 | 2955 | 120,3 | 276 | 18,93 | 264,5 | 2 |
| 2.13.0 · 1 | 2098 | 2391 | 143,3 | 295 | 17,79 | 77,5 | 1 |
| 2.13.0 · 2 | 1972 | 2245 | 120,2 | 294 | 18,22 | 67,6 | 2 |
| 2.13.0 · 3 | 2006 | 2295 | 128,1 | 297 | 17,85 | 60,4 | 1 |
| 2.13.0 · 4 | 2033 | 2309 | 125,2 | 296 | 17,93 | 67,9 | 1 |

La médiane d’apparition des commandes passe de 2143 à 2019,5 ms sur ces essais. Le pic après affichage de 264,5 ms a été reproduit sur l’ancienne version. Une version intermédiaire a aussi eu une première image à 255,7 ms. La version retenue lance la préparation du joueur dès que l’effectif local est prêt, y compris pendant la résolution de la taille initiale de l’écran. Elle ne bloque pas la navigation sur la fabrication des personnages. Ces séries courtes ne garantissent pas la disparition de tout pic.

Essai séparé avec `studio-menu-early.client.luau`. Clic souris dès la première image de Match rapide, puis Carrière manager, Carrière joueur, Mon équipe, Paramètres, Entraînement et retour. Six destinations atteintes, déplacement de la cible 0 px. Sur 300 images, médiane 16,64 ms, P95 19,97 ms et maximum 55,08 ms. Le joueur extérieur n’apparaît alors qu’au retour sur le terrain.

### Premières transitions et passage au match

Maximum par trajet en ms à 1920 × 1080. Deux sessions Play Solo du fichier livré. `studio-menu-cold.luau` clique sur les mêmes rubriques dans le même ordre dès le premier parcours puis les revisite.

| Parcours | Manager | Joueur | Équipe | Entraînement | Paramètres | Match rapide |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| A · premier | 25 | 28 | 35 | 21 | 35 | 25 |
| A · suivant | 25 | 25 | 28 | 21 | 18 | 25 |
| B · premier | 25 | 25 | 39 | 22 | 29 | 25 |
| B · suivant | 22 | 30 | 25 | 20 | 18 | 24 |

P95 entre 17 et 19 ms. Le retour sur la page Match rapide et la validation de Lancer le match sont mesurés séparément. Après validation, les 22 modèles sont présents à 604 et 680 ms, la caméra sort du menu à 674 et 769 ms et la sculpture des maillages se termine à 2694 et 2224 ms. Les pics sur les sept secondes du lancement atteignent encore 150 et 219 ms. Sur la copie de test des ralentis à 2531 × 1124, la caméra a quitté le menu à 616 ms, le pic était de 189 ms et les maillages ont fini de charger à 4880 ms. Le chargement du stade et des effectifs reste variable. La répartition des créations sur plusieurs battements serveur peut prolonger le passage au terrain.

### Navigation, caméra et personnages dans le fichier livré

À 1920 × 1080, `studio-menu-frame-times` a compté 300 images à l’accueil (médiane 16,58 ms, P95 17,83 ms, maximum 18,44 ms). Six changements de rubrique rapprochés ont produit 383 images (médiane 16,61 ms, P95 17,98 ms, maximum 33,84 ms, une au-delà de 33,33 ms). Les trajets lissent les virages, gardent le flou lors d’une inversion et limitent le rattrapage de la caméra après une image longue. Le personnage principal suit le rendu et les portraits se mettent à jour jusqu’à 60 Hz.

- 16 contrôles caméra réussis, avec 89 images en mouvement et 3,19 studs de dégagement minimal sur la boucle d’échauffement. 16 contrôles d’apparition et d’interruption à la souris. 82 contrôles du gestionnaire manette, dont le trajet vers le manager en 1,10 s et la visibilité du contenu après focus en 132 ms. 26 états de navigation, 150 contrôles des boutons et sons, 116 mesures sur 29 icônes. L’émulateur de manette de Studio a aussi servi au clip LB/RB, validation, retour et focus sur Configurer.
- `studio-menu-layout` sur les dix pages et la navigation. Aucune anomalie signalée à 1920 × 1080 (459 contrôles), 2560 × 1440 (459), 1366 × 768 (461), 896 × 414 (432), 414 × 896 (442) et 390 × 844 (442). Simulateur de Studio, commandes clavier et souris virtuelles. Aucune manette physique ni téléphone réel testés.
- La première mesure des jongles a échoué sur l’appui. La sonde pouvait mémoriser le pied déjà engagé sous le ballon encore au sol. Elle exige maintenant que les deux pieds soient à moins de 0,02 stud de la pose de repos pour établir sa référence, sans changer les seuils de contrôle. Nouvelle session, quatre trajectoires, touches gauche, droite, gauche. Dérive maximale 0,017 stud, centre du pied d’appui au plus à 0,146 stud, écart maximal au ballon sur les trois contacts 0,027 stud. Sur une deuxième session, dérive de 0,007 stud et écart maximal au ballon de 0,030 stud. Échange dans la galerie, regards au vestiaire et retour du maillot à sa longueur initiale vérifiés.
- Lancement depuis Match rapide, 22 joueurs et rappel de l’arbitre chargé. Pause, écran de remplacements, reprise, nouvelle pause et retour à Match rapide. Aperçus des deux carrières en profil de session locale. Aucun test de conservation après reconnexion pour cette modification.

### Entrée, lecture et fermeture du replay

Dans une copie Studio des mêmes sources, départ par Match rapide. Les tirs de `tests/studio-replay-shot.luau` imposent les placements, la reprise de l’horloge et la vitesse initiale pour répéter un but et un montant. Le moteur gère le contact, l’incident et les caméras. Aucune commande de diagnostic dans le fichier livré. `tests/studio-replay-sample.luau` observe la fenêtre réellement affichée, la position du ballon et sa fermeture. Comparaison à 2531 × 1124 sans enregistrement vidéo. Entrée = maximum pendant les premières 450 ms, sortie = maximum des dix images suivantes. Les mesures portent sur les intervalles entre images du client, toutes tâches confondues.

| Incident | Entrée (ms) | P95 lecture (ms) | Sortie (ms) | Images pendant le replay |
| --- | ---: | ---: | ---: | ---: |
| But 2.12.0 · 1 | 129,2 | 25,3 | 55,3 | 155 |
| But 2.12.0 · 2 | 127,6 | 25,6 | 56,1 | 151 |
| But 2.13.0 · 1 | 45,9 | 26,6 | 58,6 | 145 |
| But 2.13.0 · 2 | 43,1 | 27,4 | 52,9 | 149 |
| Poteau 2.12.0 | 66,9 | 49,9 | 31,8 | 57 |
| Poteau 2.13.0 · 1 | 48,0 | 42,8 | 23,9 | 81 |
| Poteau 2.13.0 · 2 | 49,0 | 45,1 | 25,7 | 81 |

Le but démarre plus régulièrement. Son P95 pendant la lecture reste légèrement supérieur à celui de 2.12.0 et sa sortie peut encore dépasser 50 ms. Les deux incrustations affichent 81 images du client sur environ 2,33 s. La scène secondaire est rééchantillonnée à 24 Hz, la vue principale reste indépendante. Le plein écran conserve 20 personnages, la fenêtre jusqu’à 9. Les tirages complets de cette série ont relu 57 échantillons et le ballon a parcouru plus de 41 studs dans les deux cas.

Deux essais supplémentaires avec Entrée ont fermé la vue au bout de 0,69 et 0,72 s. Après fermeture, aucune copie dans le WorldModel ni dans la scène de replay et aucun élément masqué sur les 22 joueurs. Vérification de 812 MeshParts renseignés et de 292 textures présentes sur les 292 éléments tissés. Nouvelle paire de tirs enregistrée à 1920 × 1080 pour la vidéo, avec 3,26 s de replay après but et 2,35 s en incrustation. Les arrêts, occasions manquées et fautes importantes empruntent cette préparation commune et restent à rejouer individuellement dans Studio.

### Vérifications techniques et dossier d’envoi

- Selene sur les fichiers Luau modifiés ou créés, aucun diagnostic. Compilation Luau, contrôle StyLua, `git diff --check` et construction Rojo réussis. La console Studio n’a signalé aucune erreur de jeu lors des dernières sessions de validation.
- `tests/match-smoke.ps1` exécute les modules Luau hors Studio. Trois matchs complets, 319 contrôles ciblés, 14 contrôles du tampon de replay et 6 de présentation des tirs au but. Une première exécution a détecté que le retour de l’arène libre ne reconstruisait plus les 22 joueurs. Le retour à l’effectif complet est rétabli. Quatre nouveaux cas contrôlent notamment l’annulation de la préparation et l’absence de temps débité. Dans Studio, les tests ont porté sur les lancements, les actions préparées, la pause, la reprise et le retour. Aucun match complet joué manuellement dans cette série.
- `build/PLEIN-AXE-Captures/A-LIRE.html` réunit 29 captures, deux parcours du menu et un clip des deux replays. Vidéos Studio à vitesse réelle avec audio, encodées en H.264 et AAC. Les vidéos illustrent les actions. Les mesures de fluidité proviennent des lectures du client hors enregistrement.

## Version 2.12.0 · Menu vert du Méridien · 12 décembre 2026

Construction locale Rojo `build/PleinAxe-v2.12.0.rbxl`. SHA-256 `EF3F423712993EC5D8FBA0D5CF17D0096580D876F79B609DBE3BF8277313610F`. Aucun changement de format de profil. Aucune publication Roblox.

### Démarrage et premières transitions

Trois sessions Play Solo par version, d’abord sur l’ancienne construction puis sur la nouvelle dans la même fenêtre à 2531 × 1124, une seule place ouverte, sans vidéo. Les copies de diagnostic embarquent `studio-menu-startup.client.luau`. Le temps se compte en millisecondes depuis le départ du script client dans ReplicatedFirst. Le repère joueur mesure l’arrivée du modèle au premier plan dans la scène. La durée de la première image est isolée des cinq secondes suivantes. Les caches de Studio et du système ne sont pas vidés.

| Version · essai | Menu | Joueur | Première image | Images suivantes | P95 en ms | Pic en ms | Plus de 33,33 ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 2.11.1 · 1 | 2180 | 3174 | 16,7 | 278 | 20,64 | 135,4 | 3 |
| 2.11.1 · 2 | 2196 | 3404 | 16,7 | 280 | 19,33 | 134,1 | 4 |
| 2.11.1 · 3 | 2138 | 3429 | 16,7 | 274 | 20,39 | 136,5 | 4 |
| 2.12.0 · 1 | 2288 | 2910 | 143,3 | 287 | 18,58 | 117,3 | 2 |
| 2.12.0 · 2 | 2270 | 3349 | 149,3 | 266 | 19,38 | 250,5 | 4 |
| 2.12.0 · 3 | 2322 | 3000 | 137,6 | 287 | 18,77 | 73,8 | 3 |

- Le joueur arrive en médiane à 3 000 ms contre 3 404 ms. Le menu exploitable apparaît à 2 288 ms contre 2 180 ms. La caméra signale parfois 1 × 1 au départ. Attendre la première mise en page dans ce cas décale une partie du coût avant les premières interactions. Le P95 médian des cinq secondes suivantes descend de 20,39 à 18,77 ms. Le pic le plus long de la nouvelle série atteint 250,5 ms. La disparition des saccades au démarrage n’est donc pas acquise.
- Sur une étape intermédiaire, un clic sur Carrière manager partait à des coordonnées provisoires puis le bouton se déplaçait de 1 450 pixels. Les deux parcours de `studio-menu-early.client.luau` avec le code livré ont validé les six destinations dès la première image, à 0,82 s d’intervalle, avec un déplacement de 0 pixel. Sur ces essais avec une autre place ouverte, le P95 du parcours atteint 25,47 et 24,96 ms. Des pics de 249 et 373 ms subsistent. La valeur de 637 ms de la première exploration en 1990 × 1124 n’a pas été utilisée comme point de comparaison.
- `studio-menu-cold.luau` a rejoué le même trajet deux fois sur la première session de chaque version. Les clics commencent après la mesure du chargement. Chaque case ci-dessous indique le maximum observé en ms. La première visite du vestiaire reste irrégulière sur cet essai. Les six rubriques de la nouvelle version ont un P95 de 18 ms à l’arrondi, sur les deux passages.

| Parcours | Manager | Joueur | Équipe | Entraînement | Paramètres | Match rapide |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 2.11.1 · premier | 30 | 25 | 46 | 24 | 18 | 25 |
| 2.11.1 · suivant | 25 | 20 | 22 | 22 | 19 | 24 |
| 2.12.0 · premier | 24 | 67 | 33 | 20 | 30 | 25 |
| 2.12.0 · suivant | 22 | 21 | 26 | 21 | 18 | 25 |

Les changements portent sur le rendu anticipé de la scène, le calcul des pages visibles, la préparation des raccourcis en lots de cinq, la priorité du joueur au premier plan et le chargement des portraits en dehors de la mise à jour de la caméra. Le tissu des aperçus locaux réutilise directement son image. La voix de l’arbitre est demandée au lancement du match. Un essai avec deux files de création de maillages a dégradé la fluidité et a été écarté.

Dans le fichier de livraison ouvert directement en 1920 × 1080, deux nouveaux lancements sans sondes de démarrage ont donné 1483 images sur les douze premières ouvertures cumulées, dont deux au-dessus de 33,33 ms. Le maximum par premier parcours était de 33 et 35 ms à l’arrondi. Le vestiaire a culminé à 24 et 21 ms. Les retours sur les mêmes pages ont donné un maximum de 25 puis 79 ms, le dernier en passant vers la carrière manager. Ces mesures excluent l’enregistrement vidéo.

### Vérifications dans le fichier livré

- **Présentation.** Le vert vif sert aux actions prioritaires, à l’emblème, aux repères et aux états actifs. Le vert sombre protège les textes de part et d’autre de la pelouse. Les tenues et blasons conservent leurs couleurs. Le menu comptait 1 603 descendants avant les premières visites sur le profil local contrôlé, contre 1 982 relevés sur l’ancienne construction. Ce comptage varie avec la page et les raccourcis chargés.
- **Animation et caméra.** Quatre sommets de jongles et trois contacts gauche, droite, gauche. Dérive maximale du pied d’appui de 0,0073 stud. Les regards, le geste au maillot et le dialogue entre partenaires ont satisfait `studio-menu-life`. Les 16 contrôles de caméra et les 16 contrôles de transition ont réussi, y compris les inversions sans résidu de flou. Après chargement en 1920 × 1080, 300 images à l’accueil et 386 en déplacement, avec des maxima de 18,54 et 27,16 ms. Aucune image au-dessus de 33,33 ms sur ces deux fenêtres.
- **Navigation.** Les tests de boutons ont réussi 150 contrôles, y compris les retours sonores, et le parcours souris et clavier a validé 26 états. Les 81 contrôles de `studio-menu-motion-gamepad` appellent le gestionnaire de navigation. La salle tactique est restée masquée pendant les 66 échantillons du trajet de 1,08 s. La validation anticipée a bien transféré le focus. Quatre passages rapides depuis les paramètres vers les commandes ont conservé les 29 éléments de la liste clavier. Une autre passe avec l’émulateur officiel de Studio a reçu les événements Gamepad1 pour LB, RB, A, B et la croix directionnelle. Le bouton Configurer a reçu le focus depuis Jouer. Aucune manette physique utilisée.
- **Tailles et icônes.** Les 3 136 contrôles de `studio-menu-layout` ont réussi. Les vues utiles étaient de 1920 × 1080 (459), 2560 × 1440 (459), 1366 × 768 (461), 896 × 414 (432), 414 × 896 (442), 390 × 844 (442) et 414 × 815 sur le profil iPhone 11 (441). Les tests en portrait utilisent le clavier et le focus dans le simulateur. Les 29 icônes de l’atlas ont été contrôlées sur 116 échantillons. Les quatre captures portrait couvrent 414 × 916 pixels, dont 414 × 896 de jeu. L’export des vues 1440p par Studio est limité à 1920 × 1080.
- **Retour au menu.** Création des carrières joueur et manager en session locale, ouverture des pages avant-match, progression et classement. Le bouton de match rapide a lancé les deux équipes, soit 22 footballeurs. L’avertissement vocal de l’arbitre était absent en menu avant le match, chargé en match et présent en un seul exemplaire au retour. Pause, ouverture des remplacements, reprise, déplacement du ballon puis retour au menu interactif avec le joueur et le ballon. Pas de faute provoquée pour écouter cet avertissement, de match complet dans Studio ou de reconnexion sur cette passe.
- **Contrôles complémentaires.** Compilation Luau, Selene, StyLua, Rojo et contrôle des différences Git. Hors Studio, `tests/match-smoke.ps1` a exécuté trois simulations complètes, 315 scénarios, 14 contrôles de replay et 6 de présentation des tirs au but. Aucun message dans la console MCP relue après les parcours sur la version livrée.
- **Dossier d’envoi.** 29 images JPEG et deux enregistrements à vitesse réelle dans Studio, dont 16,37 s de navigation à la manette émulée et 15,20 s à la souris. Les vidéos conservent la sortie de Studio en 1920 × 1072 avec piste AAC. Les captures du dossier ne proviennent pas des constructions de diagnostic.

## Version 2.11.1 · Accueil et déplacements de caméra · 12 décembre 2026

Construction locale Rojo `build/PleinAxe-v2.11.1.rbxl`. SHA-256 `C0A6DDB01091A73DFB2649D8337C1356452E3E22241CA7BD18085926BABCF356`. Play Solo dans Studio, profil de session locale. Aucune publication Roblox.

### Changements et problèmes reproduits

- **Accueil.** L’ancien écran créait les modèles de 22 joueurs dès l’ouverture puis les recréait au lancement du match. Les deux effectifs restent disponibles dans les données. Le premier affichage ne prépare que les trois joueurs de la scène. Les intérieurs et les doubles de présentation sont répartis sur plusieurs images. La construction de l’interface se fait par lots hors de `PlayerGui`. La texture du tissu réutilise le motif périodique de 8 × 8 pixels à sa résolution d’origine.
- **Match rapide.** Suppression de la grande feuille inclinée. Les clubs, les écussons, les conditions et les deux actions occupent environ 31 % de la largeur en 16:9. Le panneau de configuration passe de 1116 × 536 à 976 × 424 unités en paysage. En portrait, le contenu descend sous le personnage. Le premier essai laissait le format d’équipe sur ses jambes.
- **Carrière manager.** Le panneau est invisible et inactif pendant le trajet. Le bandeau de navigation reste disponible. La validation anticipée est reportée à l’arrivée et annulée en cas de changement de destination. L’entrée du contenu dure 160 ms.
- **Caméra.** Chaque déplacement élémentaire prend 0,27 à 1,10 s au lieu de 0,70 à 3,25 s. Les pauses de cadrage passent de 520 à 150 ms. Les portraits peuvent enchaîner plusieurs trajets. Le flou de vitesse utilise un `BlurEffect` sur le décor et une ouverture transitoire du champ de 4 degrés au maximum. Ce flou est uniforme, sans calcul de vecteurs de mouvement par pixel. Le texte reste net. Le visionnage de la première vidéo a révélé une trajectoire qui pouvait croiser la course d’échauffement. Le détour ajouté dans la version livrée laisse au moins 3,12 studs de marge sur le trajet mesuré vers la galerie.
- **Ressource 203785492.** Même avertissement dans une place témoin vide. Rojo 7.6.1 passait son son de notification au préchargement des images. Sur ce poste uniquement, `RojoManagedPlugin.rbxm` ignore désormais la branche `Assets.Sounds` dans ce préchargement. Le son reste référencé pour les notifications. Le témoin relancé a conservé l’interface de Rojo et le message a disparu. Le fichier du plugin ne fait partie ni du jeu ni de l’archive. Voir `BUGS.md` pour la sauvegarde et la restauration.

### Mesures du premier affichage

La sonde `tests/studio-menu-startup.client.luau` est montée dans `ReplicatedFirst` de constructions locales distinctes. Les colonnes de temps partent du démarrage du script client, et non du clic sur F5. Les images sont échantillonnées sur les cinq premières secondes qui suivent l’apparition du menu, sans enregistrement vidéo, à 1990 × 1124. « Joueur » correspond à la présence du modèle principal dans la scène. La sonde de finitions a été exécutée avant le dernier détour de caméra, inactif à l’accueil. Les captures livrées sont prises sur la construction finale sans sonde.

| Construction | Menu | Joueur | Images | 95e centile | Maximum | Images > 33,33 ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 2.10.1 | 3,066 s | 5,889 s | 217 | 43,62 ms | 275,92 ms | 17 |
| Après optimisation, premier Play | 2,174 s | 3,840 s | 219 | 43,40 ms | 304,95 ms | 11 |
| Deuxième Play | 2,179 s | 3,338 s | 265 | 18,98 ms | 132,71 ms | 6 |
| Troisième Play | 2,147 s | 3,419 s | 260 | 19,96 ms | 261,82 ms | 5 |

Le menu s’affiche environ 0,9 s plus tôt sur cette série. Le joueur principal apparaît au moins deux secondes plus tôt. Les pointes n’ont pas disparu. La charge de Studio, la mémoire libre, les caches et le nombre de fenêtres ouvertes varient entre les passages. On ne peut pas attribuer chaque pic à un composant précis avec ces mesures.

### Contrôles dans la construction livrée

- `studio-menu-motion-gamepad` a mesuré 1,068 s entre le départ et l’arrivée en salle tactique. Le contenu était invisible et inactif pendant les 65 échantillons du trajet. Le flou a atteint 12 puis est revenu à zéro. La validation anticipée a bien transféré le focus sur la commande du club. Ce test appelle le gestionnaire de navigation du jeu. L’émulateur officiel a été utilisé en complément pour vérifier la distribution des entrées par Roblox.
- `studio-menu-camera` a validé 16 contrôles, dont le passage près du filet, le tunnel, le plan de groupe, le portrait, l’interruption et le retour. `studio-menu-motion` a validé les 16 contrôles de disparition de l’ancien panneau, de transition, de netteté et d’interruption.
- 26 états souris et clavier vérifiés, 150 contrôles des boutons validés, y compris les signaux de lecture sonore. Les 29 icônes ont été contrôlées à quatre tailles. Une rafale de clics virtuels à un intervalle d’une seule image entre les événements n’a pas activé chaque commande lors de la première passe. Le parcours de configuration a été repris avec 85 ms entre déplacement et appui, puis entre appui et relâchement. Cette rafale extrême reste une limite de l’essai.
- Mesures `RenderStepped` en 1920 × 1080 sans enregistrement. Chaque série comprend cinq secondes au repos puis six changements et la stabilisation de la caméra.

| Parcours | Images | Médiane | 95e centile | Maximum | Images > 33,33 ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| Accueil, premier passage | 299 | 16,74 ms | 17,55 ms | 50,36 ms | 1 |
| Navigation, premier passage | 356 | 16,77 ms | 20,05 ms | 220,36 ms | 3 |
| Accueil, deuxième passage | 300 | 16,69 ms | 17,74 ms | 20,94 ms | 0 |
| Navigation, deuxième passage | 385 | 16,70 ms | 17,81 ms | 25,62 ms | 0 |

La mémoire libre mesurée sur le poste est passée d’environ 1 Go à 4 Go après fermeture des constructions de contrôle. Les deux séries ne sont donc pas strictement comparables. Le pic du premier parcours n’a pas été reproduit au deuxième.

### Parcours, médias et limites

- **Présentation.** `studio-menu-layout` a validé 2 653 contrôles sur six vues simulées, soit 459 en 2560 × 1440, 459 en 1920 × 1080, 461 en 1366 × 768, 432 en 896 × 414, 421 en 414 × 896 et 421 en 390 × 844. Les 23 fiches d’exercice ont été ouvertes. Les contrôles visibles au clavier, à la souris et avec les symboles Xbox et PlayStation ont été parcourus. Le contrôle automatique n’a relevé aucun libellé coupé ni pictogramme manquant dans ces listes.
- **Commandes.** Émulateur officiel de Studio détecté comme `Gamepad1`. Essais de LB/RB, de changements rapides de rubrique, de A, B et de la croix directionnelle, y compris le passage de Jouer à Configurer et le retour. Lors d’un appui sur A juste après RB, le focus est resté sur Carrière manager pendant le trajet puis a rejoint `CarriereAction` à l’arrivée. Les commandes de ces essais sont émulées. Aucune manette physique ni dalle tactile n’a été testée.
- **Match rapide.** Changement des deux clubs, du maillot, du niveau, de la durée et du format sur le profil Studio. Vérification du récapitulatif Marée Boréale contre Aube Solaire, Élite, 6 min, Coupe, puis du retour à Vesper Rive contre Forge d’Onyx, Club, 4 min, Match simple. Départ par le bouton Jouer. Trois modèles à l’ouverture, onze par camp après lancement, aucun maillage en attente au contrôle, décor et flou d’accueil retirés. Pause, écran des remplacements, reprise, coup d’envoi au clic droit, chronomètre observé à 01:09 puis retour au menu. Le joueur de présentation et la caméra sont revenus sans flou résiduel.
- **Animations.** Sur une session déjà parcourue, le test initial attendait dans les huit secondes un dialogue entre les joueurs de gauche et du centre. Il a échoué. Repris au premier passage sur une session neuve, il valide les quatre sommets des jongles, les trois touches gauche-droite-gauche, les regards, la réponse et le geste sur le maillot. Le second contrôle `studio-menu-gallery` observe les trois joueurs pendant un retour dans la galerie. Il a détecté le joueur du centre puis celui de droite en 12,00 s, avec une réponse après 2,33 s. La sélection des interlocuteurs varie. Aucun changement de comportement des joueurs n’a été nécessaire.
- **Portée du test.** Pas de match complet dans Studio sur cette passe, ni de test de reconnexion. `tests/match-smoke.ps1` a exécuté séparément trois matchs déterministes avec les modules de simulation Luau, 315 scénarios, 14 vérifications du tampon de replay et six de la séance de tirs au but. Les visuels y sont remplacés par des doublures.
- **Compilation et console.** Compilation Luau, analyse Selene, contrôle StyLua, `git diff --check` et construction Rojo réussis. Aucun avertissement ou erreur dans la console MCP relevée en fin de parcours. L’identifiant 203785492 ne réapparaît pas sur le poste corrigé. Une réinstallation du plugin pourrait rétablir son comportement initial.
- **Livraison.** 29 JPEG dont une planche de contrôle des icônes et deux MP4 H.264 avec piste AAC mesurable, 16,50 s à la manette émulée et 14,37 s à la souris. Captures issues de la version 2.11.1. La simulation 1440p est contrôlée dans Studio à sa résolution cible, mais les captures sont limitées à 1080p par l’outil. Les deux vidéos ont été visionnées par échantillonnage et contrôlées par décodage. Aucun réglage d’API Studio ni import manuel n’est requis pour les changements de menu sur cette installation.

## Version 2.10.1 · Finitions du menu · 11 décembre 2026

Parcours en Play Solo dans la construction locale Rojo `build/PleinAxe-v2.10.1.rbxl` (SHA-256 `8DDFD130CF488D029D394842337969AE7163C4C03437BD4714A67ACDBB30C37B`). Les essais utilisent le profil local de Studio. Les captures de la première session de référence, où la vue 3D était noire, ont été écartées. La comparaison a été reprise dans une session où le centre, les personnages et les éclairages étaient visibles.

### Défauts reproduits et corrections

- En 414 × 896, le groupe de contenu découpait la partie inférieure de l’affiche de match, y compris les deux boutons et leurs zones cliquables. La hauteur inclut désormais l’échelle réelle de l’affiche. Un clic sur Configurer ouvre la préparation du match. Le test de mise en page contrôle aussi les limites du groupe.
- En portrait, la composition et le banc occupent la largeur disponible. La fiche et les réglages collectifs passent dessous. Les cadres du portrait, du banc et des attributs protègent les textes du décor. Le gradient suit la navigation et libère les aperçus en petit format.
- Les lumières de la coursive et les silhouettes du vestiaire gênaient la lecture. Les fonds des formulaires, la hiérarchie des titres, l’accent des onglets et le contraste des indications ont été repris. À l’accueil, la caméra, l’enseigne, les joueurs au second plan et les lampes ont été ajustés. Le matériau des tenues ne produit plus les taches observées sur les épaules et les maillots suspendus.
- Le mode Auto indiquait Xbox mais montrait R2 et L2 sur la manette générique. Dans le menu, les pictogrammes utilisent les variantes haute définition de la famille annoncée. Les captures montrent RT/LT et A sur Xbox, R2/L2 et Croix sur PlayStation.
- Dans la galerie, la préparation des modèles est répartie entre les mises à jour de pose. Le joueur de la fiche passe en premier. La présentation immédiate reste disponible avec les animations réduites.

### Contrôles sur la construction livrée

| Parcours | Résultat observé |
|---|---|
| Mise en page | `studio-menu-layout.luau` a validé 3 487 assertions sur huit tailles simulées. 448 chacune en 2560 × 1440, 1920 × 1080 et 1280 × 720, 450 chacune en 1366 × 768 et 1024 × 768, 421 en 896 × 414, 411 chacune en 414 × 896 et 390 × 844. Les huit parcours ont ouvert la configuration. |
| Vérification visuelle | Accueil, configuration, choix du club, saison, création de joueur, avant-match, progression, équipe, entraînement, arène, statistiques, paramètres, trois types de commandes, choix des symboles et affectation. Les deux premières prises des onglets de carrière montraient encore l’éditeur. Elles ont été refaites après l’arrivée de la caméra et contrôlées visuellement. |
| Icônes, fiches et boutons | 29 pictogrammes de l’atlas chargés en 116 exemplaires à 16, 21, 31 et 42 px. Aucun texte débordant détecté sur les 23 fiches de l’académie. Défilement des 24 entrées clavier, 20 souris et 25 manette en Auto, Xbox et PlayStation. Toutes les images contrôlées ont chargé une fois visibles. Annulation de la saisie et retour à Auto. |
| Souris et clavier | 26 états de navigation et 150 contrôles des boutons validés, dont le survol, la pression, la désactivation du multijoueur et les événements de lecture sonore. Le premier lancement des tests en série a trouvé le pointeur sur Match rapide. Le test replace maintenant le pointeur sur l’en-tête avant de vérifier l’état sélectionné au repos. |
| Manette | L’émulateur générique de Studio a envoyé 38 entrées Gamepad1 observées dans le client, dont les quatre directions, A, B, LB et RB. Le focus est revenu sur Configurer après B, puis sur Jouer et sur la liste. Une série de 16 pressions avec 55 ms de pause demandée entre les touches finit sur Match rapide, un seul repère actif, opacité complète, couche sortante masquée. Les 10 contrôles complémentaires du gestionnaire simulé passent aussi. |
| Transitions et caméra | 15 contrôles de fondus, retours et interruptions, dont 13 images d’entrée en mouvement de caméra. 15 contrôles de caméra dont 221 images en déplacement vers la galerie, portrait du gardien, sélection du n° 14, passage au vestiaire et retour au terrain. |
| Personnages | Quatre sommets de jongle et trois contacts alternés gauche, droite, gauche. Dérive du pied d’appui mesurée à 0,0074 stud. Échange de regards, réponse gestuelle et ajustement du maillot avec retour à la longueur initiale vérifiés sur les objets 3D animés. |
| Menu en match | Match rapide lancé depuis l’accueil, pause au clavier avec P, ouverture de Remplacements, retour à la pause et retour au menu. Les cinq boutons de la pause et les 14 du panneau des remplacements étaient présents. Aucun changement de joueur programmé. |

### Durée des images à 1920 × 1080

`studio-menu-frame-times.luau` relève RenderStepped sans vidéo. Après 5 s au repos, six clics espacés de 650 ms ouvrent équipe, joueur, paramètres, manager, entraînement et accueil. Les relevés incluent la fin du trajet. Les valeurs sont exprimées en millisecondes.

| Session | Accueil médiane / P95 / max. | Navigation médiane / P95 / max. | Images > 33,33 ms au repos puis en navigation |
|---|---|---|---|
| Référence 2.10.0 | 16,69 / 17,91 / 18,58 | 16,78 / 17,84 / 163,52 | 0 sur 300 puis 3 sur 374 |
| 2.10.1 premier parcours | 16,93 / 23,76 / 46,79 | 16,74 / 17,89 / 29,70 | 2 sur 280 puis 0 sur 388 |
| 2.10.1 répétition 1 | 16,71 / 17,80 / 18,62 | 16,79 / 17,76 / 24,92 | 0 sur 300 puis 0 sur 388 |
| 2.10.1 répétition 2 | 16,78 / 17,81 / 21,12 | 16,81 / 18,34 / 28,89 | 0 sur 300 puis 0 sur 382 |

Le pic de navigation initial ne s’est pas reproduit. Les durées typiques restent proches et deux images lentes subsistent sur le premier accueil. Ces mesures dépendent de la charge de la machine et de Studio.

### Livraison et limites

Compilation Luau, Selene et StyLua sur les fichiers concernés. Dossier `build/PLEIN-AXE-Captures` avec galerie locale, 29 captures dont une planche de contrôle, deux clips Studio sonorisés à vitesse réelle, place et rapport. Les clips montrent le parcours à la manette émulée (23,9 s) et à la souris (21,6 s).

La simulation et les contrôles géométriques des vues 19 et 20 ont eu lieu en 2560 × 1440. L’outil de capture de Studio a livré ces deux JPEG en 1920 × 1080. Les deux clips ont une définition de 1920 × 1072. À la manette, les fiches apparaissent pendant le trajet. Le portrait 3D se place à l’arrivée de la caméra.

La console signale toujours le type incompatible de la ressource `203785492`, absente des références directes des sources. Un avertissement concerne le retrait du LocalScript temporaire `ControleMenu` de la sonde de test. Cette sonde est exclue de la construction. Aucune erreur d’exécution du menu relevée. Les profils, le rendu et les commandes ont été vérifiés en local. Restent à essayer une manette physique, le tactile sur appareil réel, les performances sur matériel modeste et le réglage système de réduction des animations. Le parcours des menus ne couvre ni une rencontre complète ni la persistance en ligne.

## Version 2.10.0 · Transitions des interfaces du menu · 11 décembre 2026

La page sortante s’efface en 100 ms et libère immédiatement ses commandes. Le panneau entrant se décale de sept unités de mise en page au maximum. Le libellé du lieu et le papier de l’accueil ont leur propre fondu. Le déplacement de la caméra donne le rythme des apparitions. À la manette et au clavier, le contenu arrive en 160 ms, y compris au début d’un long trajet. À la souris, la galerie présente le groupe puis le portrait avant de faire apparaître la fiche. Une seconde validation de la rubrique l’ouvre pendant le trajet.

| Parcours sur la construction locale livrée | Observation dans Studio |
|---|---|
| Transitions à 1 920 × 1 080 | Les 15 vérifications de `studio-menu-motion.luau` passent. Pendant le départ vers Paramètres, 5 images intermédiaires ont été relevées pour le panneau sortant, 14 pour l’entrant, 10 pour le nom du lieu et 9 pour le papier. Sur 13 images, le panneau entrait pendant que la caméra se déplaçait. |
| Interruptions et retours | Galerie → salle tactique → entraînement → salle tactique → accueil, avec validations espacées de quelques images. Après la dernière validation, une seule page est restée visible et interactive. Contrôle répété après 3,5 s. Sur un essai isolé de retour en plein fondu, la transparence mesurée avant et après inversion était de 0,32346. |
| Souris et clavier | Les 26 états du parcours de navigation passent, dont la sélection des six rubriques, les entrées dans les sous-pages et la restitution du focus au retour. |
| Commandes de manette simulées | Les 10 vérifications de `studio-menu-motion-gamepad.luau` passent. Des intentions LB/RB et B ont été envoyées au gestionnaire du menu en Play Solo. Le test a aussi activé le bouton focalisé. Le panneau du vestiaire est devenu entièrement opaque 121 ms après le relevé du focus, pendant le trajet. L’émulateur de contrôleur était accessible mais ses entrées natives n’ont pas pu être confirmées. La chaîne matérielle, y compris A/Croix, reste à essayer avec une manette physique. |
| Caméra et portraits | Les 15 contrôles de `studio-menu-camera.luau` passent, avec 219 images de déplacement comptées sur le parcours vers la galerie. Une seconde validation de Mon équipe à la souris a rendu la fiche visible et interactive pendant le trajet. |
| Lisibilité et retour du match | À 2 560 × 1 440, les 465 contrôles de géométrie des dix pages et du menu commun sont passés. Match rapide lancé depuis l’accueil, pause ouverte, puis retour au menu vérifié. La feuille était opaque, le panneau revenu à sa position finale et la couche de sortie masquée. |
| Réduction des animations | La voie d’affichage immédiat du module a été exécutée dans Studio pendant une inversion. Le titre et la page ont atteint leur état final sans couche résiduelle. L’activation du réglage d’accessibilité à l’échelle de Roblox reste à tester. |

Compilation Luau, Selene et StyLua vérifiés. La console du client a signalé l’avertissement antérieur concernant la ressource `203785492`. Le lot contient deux captures directes et deux images extraites de la vidéo de 14,8 s. La capture de l’essai en 1 440p a été exportée par Studio en 1 920 × 1 080. Le projet utilise `LandscapeSensor` et `DeviceSafeInsets`.

## Version 2.9.0 · Joueurs au repos dans le centre · 11 décembre 2026

Dans Studio, quatre contacts de jongle ont été observés. Le pied d’appui a dérivé de 0,0063 stud. La réponse du partenaire dans la galerie a suivi le premier geste de 3,41 s. L’ajustement du maillot a déplacé son bord de 0,0419 stud, puis le tissu a repris sa pose de repos. Les 15 contrôles de caméra du menu sont passés.

## Version 2.8.0 · Caméras du menu · 11 décembre 2026

Les validations du rail pilotent une caméra Scriptable dans le centre du Méridien. Un tween de distance suit un parcours qui contourne le but et traverse le tunnel, la coursive et les portes des salles. Chaque nouvelle destination repart de la pose affichée. Dans Mon équipe, le plan de groupe laisse place à un portrait du joueur de la fiche. Le vestiaire présente le personnage de carrière construit avec ses données de personnalisation. Les fenêtres des deux fiches donnent sur la scène 3D.

| Essai dans le place local | Résultat observé |
|---|---|
| Six rubriques, souris, 1 920 × 1 080 | Les 15 contrôles de `tests/studio-menu-camera.luau` passent. La sonde a relevé 222 images avec déplacement sur l’aller du terrain à la galerie, le passage à l’extérieur du filet et à l’intérieur du tunnel, le plan de groupe et le gros plan. Le survol a conservé la page et la caméra de départ. |
| Interruptions et retours | Une validation vers la salle tactique pendant le départ vers l’entraînement a redirigé la caméra. Le flou de la coursive a atteint 4,5 dans Paramètres puis a disparu au retour sur le terrain. Les 26 vérifications de navigation souris/clavier passent, y compris les retours des sous-pages. |
| Joueurs réellement cadrés | Le gardien et le remplaçant n° 14 correspondent au nom de la fiche. La sélection du n° 15 est visible dans la vidéo. Dans le vestiaire, les boutons de personnalisation ont changé le dossard du modèle de 18 à 19 puis de 19 à 18. Le test s’est limité au brouillon de carrière. |
| Écrans | À 2 560 × 1 440, les 439 vérifications de mise en page passent. À 750 × 1 334, la tête du personnage de carrière se projette dans la fenêtre en buste et celle du gardien dans sa fiche d’équipe. Le premier essai vertical plaçait le visage derrière le titre de carrière. Le cadrage a été corrigé puis contrôlé par projection et capture. |
| Menu → match → menu | Match rapide lancé pendant le retour à l’accueil. Le décor et le flou du menu quittent la scène, la caméra reprend le match, puis le bouton de retour en pause rétablit le centre et le joueur au ballon. |
| Livraison | Neuf images et un clip de 22,6 secondes de la construction livrée. Sept captures directes, deux photogrammes du clip. Les panneaux et le rail sont ceux du jeu. Compilation Luau, Selene et vérification de formatage réussies. |

Les entrées et les résolutions ont été simulées dans Studio. Le réglage système de réduction des animations était désactivé et sa propriété est en lecture seule dans la session de test. Le parcours avec ce réglage activé et l’essai sur manette physique restent à vérifier. La console signale l’avertissement antérieur sur la ressource `203785492`.

## Version 2.7.0 · Centre du Méridien · 11 décembre 2026

Le terrain éclairé avec son atelier de conduite débouche sur le tunnel et la coursive du pavillon. La coursive dessert le vestiaire, la salle tactique et la galerie, qui expose la tenue de Vesper Rive et accueille le joueur de présentation sur un podium. Un second joueur suit une boucle d’échauffement sur la pelouse avec des appuis animés. Le décor utilise des matériaux et lumières Roblox. Les cadrages sont définis dans `MenuClubCameras.luau` avec un fondu court entre les espaces. Le menu charge le centre côté client et le retire du monde pendant le match.

| Vérification dans Roblox Studio | Résultat |
|---|---|
| Parcours **1 920 × 1 080** | **32 contrôles** depuis l’accueil. Les cadrages du terrain, du tunnel, de la salle tactique, de la galerie, du vestiaire et de la coursive sont atteints par les boutons du jeu. Le joueur se déplace sur la pelouse, le ballon suit la présentation jusqu’au podium et l’échauffement est suspendu dans les pièces. |
| Passage menu–match–menu | Match rapide lancé depuis l’accueil, puis retour via le menu de pause. Le centre et son étalonnage sont retirés en match, l’éclairage du stade reprend et le même centre réapparaît au retour. |
| Lisibilité | **439 contrôles** de mise en page à **2 560 × 1 440**, aucun écart signalé par la sonde. L’accueil paysage **750 × 382** et son intitulé ont aussi été contrôlés visuellement. Les **26 contrôles** de navigation à la souris et au clavier passent en 1080p. |
| Mesures à **1 920 × 1 080** | Sept cadrages échantillonnés. Le poste de test approche **60 i/s** dans six cadrages. Le terrain est passé de **50,6 i/s** sur le premier échantillon à **60 i/s** sur 120 images après stabilisation, avec un 95e centile à **18,1 ms**. L’analyse de scène a relevé jusqu’à **63 031 triangles et 194 appels de rendu**, passe d’ombres exclue, pour l’accueil avec interface et deux joueurs. |
| Captures | Neuf captures et un clip de 17 secondes pris sur le place local v2.7.0. Les vues des espaces masquent temporairement l’interface dans Studio. Le clip montre les cadrages tels qu’ils changent en naviguant dans le jeu. |

La compilation Luau, Selene et StyLua passent. La console signale toujours l’avertissement antérieur sur la ressource `203785492`. Les mesures de rendu concernent la machine de test et la simulation d’écran de Studio. Il reste à mesurer les performances sur un téléphone physique.

## Version 2.6.3 · Boutons et navigation · 11 décembre 2026

La navigation distingue le survol clair de la souris, le focus avec contour corail et la section ouverte avec son repère persistant. Le texte du rail s’agrandit de 4 % à partir du bord gauche en 150 ms. Les actions principales, les boutons de retour, les sélecteurs, les onglets et les lignes utilisent des traitements adaptés à leur rôle. La pression donne un retour bref. Un bouton désactivé est atténué et ignoré par la navigation. Les quatre sons de survol, de focus, de validation et de retour utilisent le volume des effets et une seule voix d’interface.

| Vérification dans Roblox Studio | Résultat |
|---|---|
| Navigation à la souris et au clavier | **26 contrôles** depuis l’accueil, avec ouverture des six sections disponibles, validation, retour de la configuration, des commandes et des sous-pages de l’entraînement. |
| Survol résiduel et états des boutons | **150 contrôles** sur l’interface en Play Solo. La souris reste au-dessus de Carrière joueur pendant que le focus change. Les anciens boutons retrouvent leur taille et perdent leur repère. La section ouverte garde sa marque. Le test vérifie aussi le maintien du clic sur Configurer, son activation au relâchement, le retour et l’entrée Multijoueur désactivée. Le mode manette est déclenché dans le client et le focus est piloté via GuiService. |
| Sons | Les quatre ressources sont chargées et chaque son a émis un événement de lecture. Un survol immobile ne relance pas le son. Le clip exporté contient une piste AAC stéréo. |
| Mise en page | **465 contrôles par résolution** à **1 920 × 1 080** et **2 560 × 1 440**, sans écart signalé par la sonde. |
| Pause en match rapide | Match lancé depuis son bouton, pause ouverte par le HUD, consultation des remplacements, reprise, seconde pause et retour au menu réussis. |
| Captures | Onze captures et une vidéo prises dans le place local v2.6.3. La capture de focus et la séquence correspondante dans la vidéo utilisent la simulation de l’état manette dans le client Studio. |

La validation des entrées natives **D-pad, A et B** et du maintien de **A** reste à faire sur une manette physique ou depuis le panneau interactif de l’émulateur. Studio a reconnu la manette émulée, mais le panneau n’a pas pu être piloté dans cette session. Les vérifications ciblées se rejouent avec `tests/studio-menu-navigation.luau`, `tests/studio-menu-buttons.luau` et `tests/studio-menu-layout.luau`. La compilation Luau, Selene et StyLua passent. La console signale toujours l’avertissement antérieur sur la ressource `203785492`.

## Version 2.6.2 · Alignements du menu · 11 décembre 2026

La grille dans `MenuGrid.luau` fixe le pas, les marges, les gouttières et les dimensions de référence des panneaux. L’accueil aligne les filets sur la feuille de match, recentre les emblèmes et donne un axe commun aux libellés de clubs. Les chevrons encadrent leurs valeurs, les icônes et les textes utilisent le milieu des boutons, les commandes séparent les descriptions des raccourcis et les carrières et l’entraînement ont des zones distinctes pour les titres, tableaux et actions.

| Vérification dans Studio | Résultat |
|---|---|
| 1 920 × 1 080 et 2 560 × 1 440, à résolution simulée réelle | **439 contrôles par résolution** sur dix pages et les repères communs. Aucune anomalie signalée par la sonde. L’emblème d’accueil mesure **53,33 × 53,33** puis **71,11 × 71,11 px**, soit une hausse de **33,3 %** pour les deux axes. |
| Comparaison avec la v2.6.1 à 2 560 × 1 440 | La sonde relevait cinq écarts sur l’affiche, dont les emblèmes décentrés verticalement de **1,63 px**, les axes distincts des noms et statuts et le chevauchement des boîtes du titre et du format. La suppression du plafond rétablit la mise à l’échelle proportionnelle en QHD. |
| Mobile simulé | **437 contrôles** à **750 × 382** en paysage et **421** à **402 × 778** en portrait forcé. La sonde place le focus puis valide au clavier sur les préréglages tactiles. Le jeu reste en paysage en utilisation mobile normale. |
| Carrières et navigation | Une saison manager locale affiche le classement et le calendrier. Une carrière joueur locale affiche les capacités et le bilan de progression. Les **26 contrôles** de navigation souris et clavier passent aussi dans le volet **710 × 623**. |
| Captures | Quatorze captures de la v2.6.2, dont les deux accueils sur les préréglages 1080p et 1440p, et un clip de navigation. L’export des captures QHD est ramené à 1 920 × 1 080 par Studio. Les mesures de la sonde sont prises sur le client en résolution native simulée. |

Compiler, analyser et vérifier le format des sources passent. La sonde se rejoue dans le client avec `tests/studio-menu-layout.luau`. L’avertissement antérieur sur la ressource `203785492` reste visible dans Studio.

## Version 2.6.1 · Pictogrammes du menu · 11 décembre 2026

L’atlas du menu regroupe **29 images à partir de SVG**, avec une cellule de **64 × 64 px** par pictogramme. Les vingt dessins Lucide conservent leurs tracés. Les variantes de souris distinguent le bouton gauche, le bouton droit, l’appui sur la molette et le défilement. Le terrain est centré, sans diagonale sur le dessin, et les quatre écussons reprennent les motifs des clubs. Les notices et la procédure de génération se trouvent dans [assets/menu-icons](assets/menu-icons).

| Vérification | Résultat dans Roblox Studio |
|---|---|
| Pixels de l’atlas | Les 29 cellules ont été relues depuis l’image affichée dans le menu. Le terrain et le joueur ont une boîte opaque exactement centrée. Chaque silhouette garde au moins trois pixels de marge, mesurés au seuil de 50 % d’opacité. |
| Planche de contrôle | **116 affichages** inspectés sur deux fonds, aux tailles **16, 21, 31 et 42 px**, dans le volet Full HD. Exécuter `tests/studio-menu-icons.luau` dans le client pour la reproduire. |
| Placements dans les menus | Les six lignes actives de navigation sont alignées sur leur libellé et gardent un espace visible à **1 919 × 1 079** et à **750 × 381** sur iPhone simulé en paysage. Des captures couvrent l’accueil, la configuration, les carrières, l’équipe, l’entraînement, les paramètres, les commandes et la pause. |
| Raccourcis et navigation | Trois clics souris affichés depuis l’atlas. Quinze symboles natifs de manette chargés en parcourant leur liste. L’icône de fermeture est visible dans la fenêtre d’affectation. Les 26 états du test souris et clavier passent et le parcours de la vidéo passe par le menu de pause et le retour à l’accueil. |

Compilation Luau, Selene et vérification Git passent. Studio a affiché les avertissements déjà rencontrés sur l’image `203785492` et sur des objets de focus. La validation porte sur le place local. Pour un place publié, l’atlas utilise le réglage **Autoriser les API Mesh / Image**, déjà utilisé pour les personnages. Le simulateur a été remis sur son réglage par défaut après les essais. [Documentation Roblox](https://create.roblox.com/docs/reference/engine/classes/EditableImage)

## Version 2.6.0 · Identité visuelle du menu · 11 décembre 2026

L’accueil s’organise autour d’une feuille de match ivoire avec les blasons des clubs, un terrain en vert pin où se tient le joueur et une colonne de modes à droite sur les écrans larges. Un accent corail relie l’emblème, la diagonale et le repère actif. Builder Extended donne la hiérarchie des titres. Builder Sans sert aux commandes et Builder Mono aux libellés de match. Les deux carrières, l’équipe, l’entraînement et les réglages reprennent ces repères selon leur contenu.

| Référence | Observations de composition et de typographie |
|---|---|
| FIFA 23 | Une figure sportive domine l’écran. Le titre et la destination principale sont lus avant le reste des modes. La largeur des titres annonce le niveau de hiérarchie. [Capture du mode Coup d’envoi](https://www.fifplay.com/fifa-23-world-cup-kick-off/) · [Parcours des menus sur PS5](https://www.youtube.com/watch?v=sASI22iNCzs) |
| EA Sports FC 26 | Une colonne de mots discrets et une action contextuelle unique laissent de l’espace au décor de vestiaire. Le poids typographique différencie l’action des rubriques. [Capture et vidéo PS5](https://m.ruliweb.com/news/read/216002) · [Vidéo 4K](https://www.youtube.com/watch?v=uNSEJCH8YKA) |
| eFootball | Une couleur de marque marquée, des catégories courtes et des commandes ancrées en pied d’écran rendent le menu identifiable dans ses différentes rubriques. [Capture du menu Match](https://multiplayer.it/recensioni/efootball-2025-recensione.html) · [Vidéo du menu principal](https://www.youtube.com/watch?v=-iWRudrTHCk) |

Les captures publiées ont servi à l’analyse visuelle. Les vidéos ont été identifiées et leur contenu annoncé a été vérifié. La lecture intégrale des vidéos de référence était indisponible.

| Vérification | Résultat dans Roblox Studio |
|---|---|
| Navigation du menu | Les 26 états du test souris et clavier passent dans le volet **710 × 623**. En plein écran, la flèche gauche depuis la colonne va à l’affiche et Retour arrière ramène à la colonne. |
| Composition | Accueil et sept sections capturés en **1 919 × 1 079**. Le cadrage du ballon et le dégradé derrière les modes ont été ajustés après la revue du petit volet. |
| Formats compacts | Accueil vérifié sur l’iPhone 17 Pro simulé en paysage **750 × 381** et en portrait forcé **401 × 778**. Les intitulés de la colonne, les noms de clubs et les deux actions principales tiennent dans le cadre. Ces contrôles utilisent le simulateur. |
| Livraison | Onze captures et une vidéo de navigation prises dans le place livré. Compilation Luau, Selene et vérification Git passent. |

Studio signale toujours l’avertissement antérieur sur la ressource `203785492`.

## Version 2.5.0 · Direction artistique du menu · 11 décembre 2026

L’affiche oppose deux clubs avec leurs couleurs, les paramètres du match et une action principale. Le nouvel emblème combine une ligne oblique au tracé d’un terrain. Les rubriques ont des repères communs, des titres condensés et des surfaces plus légères. Le centre du Méridien est une scène 3D originale avec un joueur, un ballon, un but, un pavillon, des tribunes et des projecteurs.

La revue des captures a guidé le cadrage d’un joueur en pied et la place de l’affiche, la stabilité des repères de navigation et l’adaptation du décor au format d’écran. [FC 26 · Coup d’envoi](https://m.ruliweb.com/news/read/216002) · [FIFA 23 · accueil](https://espndeportes.espn.com/gaming/nota/_/id/10980635/esports-las-primeras-impresiones-del-nuevo-fifa-23) · [eFootball · étude de l’interface](https://www.tamabi.ac.jp/closeup/7684/) · [F1 25 · menu des modes](https://www.smartworld.it/recensioni/f1-25) · [Rematch · formats d’écran](https://www.wsgf.org/dr/rematch).

| Périmètre | Contrôles dans Roblox Studio |
|---|---|
| Menus et transitions | Les **26 contrôles** de navigation souris et clavier passent sur le volet **710 × 623**. Les six rubriques, la configuration, les commandes, les retours arrière et la séparation entre survol, focus et onglet actif ont été rejoués. La première vidéo montre les transitions et le retour à l’accueil. |
| Cadrage et tailles | L’accueil et ses sections ont été capturés en **1 919 × 1 079**. Le contrôle des limites des boutons passe en **1 365 × 768** et sur l’iPhone 17 Pro simulé en paysage, avec une zone de jeu de **750 × 381**. Le raccourci de configuration des commandes reste visible dans les paramètres compacts. |
| Format portrait | Orientation forcée dans la session d’essai, **401 × 778**. L’affiche reste dans le cadre. Le clavier permet d’ouvrir la configuration, où les deux clubs sont empilés et le lancement reste accessible. En utilisation mobile normale, le jeu emploie `LandscapeSensor` et le menu respecte les marges de sécurité de l’appareil. |
| Passage au match et retour | Match rapide lancé depuis l’accueil. Le décor de présentation se retire en match. Pause, reprise et retour réaffichent correctement la scène et le joueur. Le parcours de retour figure dans la seconde vidéo. |
| Analyse et simulation | Compilation Luau, Selene et vérification Git passent. Le banc de simulation termine trois matchs complets, **315** situations de gameplay, **14** contrôles du tampon de replays et **6** vérifications de présentation en séance. |

Les contrôles mobiles portent sur le simulateur. La manette matérielle et le tactile sur un téléphone physique restent à essayer. L’avertissement antérieur sur la ressource `203785492` est toujours présent. Le simulateur a été remis sur le volet par défaut après les essais.

## Version 2.4.2 · Navigation des menus · 11 décembre 2026

| Parcours | Résultat dans Roblox Studio |
|---|---|
| Menus à la souris et au clavier | **26 états vérifiés** avec les entrées virtuelles Roblox à **710 × 623**. Les six sections s’ouvrent à la souris, puis avec les flèches et Entrée. Les vérifications couvrent le marqueur de page, le focus unique, l’échelle de survol, le pointeur immobile et le retour depuis la configuration du match, les commandes, l’arène libre et les statistiques. Un second parcours confirme l’ouverture de la saisie du nom en Carrière joueur et le changement de catégorie d’exercice. |
| Cas du pointeur garé pendant la navigation à la manette | Une sonde locale dans Studio active le mode manette, déplace le focus Roblox sur six onglets, contrôle la remise à l’échelle de chaque onglet quitté et valide Paramètres par le gestionnaire du bouton. Un mouvement de souris rend ensuite le survol au pointeur et garde Paramètres comme rubrique ouverte. La sonde pilote le focus et l’activation. Les entrées natives **A / Croix**, **B / Rond**, croix et stick restent à confirmer avec une manette ou dans son widget Studio. |
| Menus pendant le match | Lancement du match rapide, pause avec **P**, ouverture des remplacements à la souris, retour à la pause avec **Retour arrière** et restauration du focus sur Remplacements. Reprise au clavier puis à la souris, et retour à l’accueil depuis la pause. |
| Vérifications statiques et simulation | Compilation Luau, analyse Selene et vérification Git passent. Les trois matchs du banc, les **315** situations de gameplay, les **14** contrôles du tampon de replays et les **6** vérifications de présentation en séance passent. |

Le parcours souris et clavier se rejoue avec `tests/studio-menu-navigation.luau` dans le client d’une session Play démarrée sur Match rapide. Studio affiche encore l’avertissement déjà connu sur le type de ressource `203785492`.

## Version 2.4.1 · Audit transversal · 11 décembre 2026

L’audit couvre les fonctions exposées par la version 2.4.0 et les correctifs de la 2.4.1. Un essai **Studio interactif** passe par l’interface et les entrées du client. Une **situation dirigée** place les acteurs ou avance le contexte dans une copie locale, puis utilise les systèmes de jeu. Un **test Luau** contrôle les modules de simulation avec un pilote automatisé. Les copies de recette sont exclues de la construction livrée.

### 1 · Fonctionnalités implémentées et testées avec succès

| Périmètre | Vérification réalisée |
|---|---|
| Match rapide 11 contre 11 et Coupe | Deux matchs complets depuis l’accueil dans Studio. Le match de référence v2.4.0 finit à 90+2 sur **0–6**. Le match court v2.4.1 finit à 90:00 sur **0–2**. Mi-temps, buts, remises et retour au menu vérifiés. Trois matchs complets et le cycle prolongation/séance passent en Luau. Une séance est également lancée en situation dirigée dans Studio. |
| Déplacements, gestes et ballon | La souris a chargé un tir et marqué dans une situation préparée. Le moteur a confirmé la rotation du ballon, le contact avec le filet et les sons distincts. Dans une séquence dirigée de 17 poses, le client a relevé des transformations des articulations pendant l’attente, la marche, la course, le sprint, le freinage, le déplacement latéral, le recul, le demi-tour, le dribble, la passe, la réception, le tir et les deux tacles avec relevé. Le serveur a compté deux contacts de tacle et aucune faute sur ces deux gestes réguliers. |
| IA de terrain et gardiens | 27 situations Luau couvrent les appels, passes en profondeur, centres, renversements, contre-attaques, interceptions et marquage. Les 17 cas du gardien passent en Luau et dans le moteur Studio avec un pilote. Ils couvrent les arrêts au sol et en hauteur, les plongeons, la sortie, les relances et deux reprises après pause. |
| Arbitrage, reprises et chronomètre | En Studio, faute avec carton, hors-jeu signalé et remplacement observés. Sur un corner, le chrono passe de **600 à 610** pour **10,003 secondes** réelles. Un seul ballon et un seul tireur, récupération, approche, pose, placement, reprise disponible, puis retour au jeu avec **E**. Une frappe enroulée a été chargée au clavier devant un mur de cinq joueurs. Un penalty a accepté la charge et enclenché sa course d’élan. Le banc Luau couvre les contacts réguliers, l’avantage et la reprise après passage des présentations. |
| Entraînement et arène libre | Exercice « Les premiers appuis », tutoriel et arène libre ouverts depuis le menu Studio. Déplacement, pause et retour depuis l’arène vérifiés dans la construction v2.4.1. Le pilote a terminé **23/23 exercices et 8/8 étapes** avec les modules de jeu dans Studio. Le banc Luau donne le même résultat avec les pilotes clavier et analogique. Les gestes automatisés utilisent la simulation du serveur, avec des entrées de direction et d’action. |
| Carrière manager | Saison créée depuis l’interface, journée simulée, puis lancement de la deuxième journée et résultat enregistré après une fin dirigée. Après redémarrage du stockage local, le serveur a retrouvé la **saison 1, journée 3**. Les tests Luau couvrent les six journées, le calendrier, le classement, le changement de saison et le rechargement. |
| Carrière joueur et réglages | Création avec le numéro **19**, coiffure modifiée et pied gauche, puis journée avec le même joueur contrôlé. En situations dirigées, la profondeur, le centre et la demande de tir ont été acceptés, et un appel hors-jeu a été refusé. Après fermeture du serveur et du client Studio, redémarrage du stockage sur disque et reconnexion, le profil a restauré la **journée 2**, les **130 XP**, le point dépensé en **Passe**, l’apparence, la formation **4-4-2** et le volume de stade. |
| Interfaces et commandes | Ouverture des modes au clavier, tir à la souris, pause et retour vérifiés. L’émulateur Xbox a envoyé de vrais événements Roblox `Gamepad1` pour la navigation, le stick gauche et une passe. Les 33 chargements de pictogrammes Auto/Xbox/PlayStation ont réussi. Sur iPhone 17 Pro simulé en paysage, le tactile a changé de page d’actions. Un penalty adverse a ramené les commandes à la page 1 et affiché **Plonger** lorsque le gardien local était placé. |
| Géométrie, stade et son | 22 joueurs avec **812 maillages**, **292 éléments textiles**, **286 moteurs**, **220 flexions**, huit coiffures et six formes de visage. Aucun volume de secours. Ballon de **0,52 stud** avec 48 panneaux. Les 23 pistes du mixeur ont chargé dans Studio. Les pistes de tir, filet et clameur ont joué une fois sur le même but. Les chants et le réglage de détail des tribunes ont également été vérifiés en v2.4.0. |
| Ralentis et cinématiques | Les cinq types de ralentis ont affiché leurs copies animées dans Studio. Le but montre le changement de cadrage et conserve le score pendant la lecture. Arrêt, poteau, occasion et faute importante s’affichent en fenêtre. Les **14 contrôles** du tampon couvrent l’interpolation, le nettoyage et les limites de mémoire. Le tampon testé retient **194 images** pour environ **1,91 Mo**. |
| Fluidité | À **710 × 623** dans Studio, la v2.4.0 atteint **16,75 ms** en médiane et **22,06 ms** au 95e centile sur **2 400 images** de jeu actif. La v2.4.1 avec une seule session Play atteint **18,81 ms** et **24,59 ms** sur **505 images**. Avec deux sessions Play ouvertes en parallèle, l’échantillon atteint **22,28 ms** et **33,83 ms**. Ces mesures décrivent la machine et la charge d’essai. |

#### Régressions corrigées

- En chargeant d’anciennes sauvegardes, les deux carrières pouvaient perdre leur mise à jour suivante. La comparaison de concurrence se fait maintenant avec la valeur d’origine lue dans le stockage. La sonde Studio échoue avant le correctif et passe après, avec ouverture de la deuxième journée, **154 XP** et protection contre un autre serveur détenant une copie ancienne.
- Mettre en pause au milieu d’un plongeon invalidait un arrêt pourtant engagé. Les deux tests ciblés passent après correction, en match et aux tirs au but, avec temps et ballon figés et un seul arrêt au retour.
- La foule est de nouveau déclenchée pour les buts et arrêts aux tirs au but. Dans une séance dirigée en Studio, un but puis un arrêt ont déclenché une fois chacun la clameur, le bruit d’arrêt et les applaudissements. Le camp vainqueur de la séance est utilisé dans la réaction de fin de Coupe. Six contrôles ciblés passent.
- Le bouton **Menu/Options** ouvre l’interface système Roblox, qui ne transmet pas cette touche au jeu. La pause manette utilise désormais **Affichage Xbox / pavé tactile PlayStation**. Un profil ancien assignant la touche réservée revient au raccourci valide, sans perdre les autres affectations. Le nouveau routage passe en injection de commandes.
- Un penalty replace les options tactiles sur la page qui contient le geste utile. Les libellés en défense correspondent aux actions réellement envoyées. Une remise à zéro désarme le joystick tactile précédent, et la flèche Haut reste affichée si le déplacement clavier utilise cet alias.
- La construction Rojo renseigne la technologie historique d’éclairage et les deux propriétés actuelles. La propriété **Realistic** est lue en match sur la v2.4.1, et le fichier contient les trois réglages qui évitent la migration de valeurs absentes.

### 2 · Fonctionnalités implémentées qui demandent encore un essai

- La pause corrigée, les combinaisons de frappe, les gestes au stick droit et les raccourcis personnalisés restent à passer sur des manettes **Xbox et PlayStation physiques**. Les phases tactiles restantes, dont le plongeon au contact, restent à essayer sur téléphone réel.
- Le chargement de toutes les ressources et la sauvegarde via le **DataStore Roblox réel**, sur une expérience publiée, restent à vérifier. Le profil de recette sur disque exerce le jeu et la reconnexion avec un adaptateur local.
- Les performances sur appareils peu puissants, l’équilibre sonore au casque et sur haut-parleurs et le passage systématique de toutes les caméras restent à mesurer. La lecture audio a été mesurée dans le moteur Studio.
- Les variantes individuelles de célébrations, réactions de fin, expressions, dégagements et rappels arbitraux n’ont pas toutes été rejouées une par une pendant cet audit.

### 3 · Fonctionnalités partiellement terminées

- Les deux carrières permettent actuellement de jouer, progresser ou simuler suivant le mode. La gestion sportive s’arrête au calendrier, au classement, à la composition et aux consignes. Le joueur reste dans le club de sa carrière.
- Les ralentis couvrent **but, arrêt, occasion franche, poteau et faute importante**. La décision de hors-jeu dispose d’un signal de l’assistant et d’un bandeau. Le ralenti explicatif de la ligne est absent, et le tampon restitue les poses et positions sans la bande-son originale.
- Les trois difficultés se distinguent sur les résultats du lot de **36 matchs simulés**. L’IA marque en moyenne **0,67**, **1,00** puis **1,17** but par match. Ses tirs par match varient de façon non monotone (**0,92**, **1,75**, **1,42**). La variété offensive reste à affiner sur des affiches supplémentaires.

### 4 · Fonctionnalités non implémentées

- Multijoueur compétitif, salons, matchmaking et reprise après déconnexion. L’option **À venir** à l’accueil est inactive.
- Budgets, contrats et transferts en Carrière manager, changement de club en Carrière joueur, clubs personnalisés et compétitions de clubs au-delà du format Coupe du match rapide.
- Commentaires sportifs vocaux. Ils ont été retirés sur demande avant cet audit. Les chants, le sifflet et le rappel verbal court de l’arbitre sont des sons distincts. Les statistiques générales du match rapide sont limitées à la session.

### 5 · Interventions manuelles nécessaires dans Roblox Studio

1. Sur une expérience privée de recette autorisée, ouvrir **Fichier → Paramètres de l’expérience → Sécurité** et activer **Autoriser les API Mesh / Image**. Rejouer [la sonde client des personnages](tests/studio-characters.luau) et inspecter quelques tenues et articulations à la caméra rapprochée. [Documentation Roblox](https://create.roblox.com/docs/reference/engine/classes/EditableMesh)
2. Sur cette même expérience de recette, lancer le jeu depuis le client Roblox, gagner de l’XP, modifier l’équipe et les réglages, quitter puis reconnecter. Vérifier également l’affichage des noms filtrés. La configuration standard de Studio garde les données en mémoire. [Documentation Roblox](https://create.roblox.com/docs/cloud-services/data-stores)
3. Brancher une manette de chaque famille, contrôler la pause et la reprise avec le bouton affiché et rejouer les gestes de priorité attaque/défense. Vérifier les touches remappées et leurs pictogrammes. [Commandes Roblox](https://create.roblox.com/docs/input)
4. Rejouer sur téléphone réel et sur un appareil moins puissant avec les deux niveaux de détail. Vérifier le confort audio sur casque et haut-parleurs et le chargement des pistes en expérience privée. [Tests matériels Roblox](https://create.roblox.com/docs/performance-optimization/test-on-hardware)

Les contrôles de compilation Luau, Selene, StyLua et Rojo passent. La suite principale contient **315 scénarios ciblés**. Les avertissements de l’éditeur pour `203785492` apparaissent aussi hors mode Play. Cet identifiant est absent des sources de PLEIN AXE. Studio a aussi signalé un avertissement de sélection de bouton pendant des essais de focus. La navigation testée est restée utilisable.

## Version 2.4.0 · Stade du Méridien · 7 décembre 2026

### Pelouse, éclairage et tribunes

- Dans Roblox Studio, lancement d’un match rapide depuis l’accueil, coup d’envoi au clavier et inspection à 22 joueurs avec les arbitres. Comparaison avec la construction v2.3.0. Les tracés, le ballon et les deux tenues restent lisibles au milieu et en surface. Le premier essai révélait une ombre de toit qui couvrait une moitié du terrain. Les ombres des toitures ont été retirées et les appoints équilibrés. Les ombres des joueurs restent actives.
- La construction locale finale présente **14 bandes de tonte**, **4 pylônes LED**, **2 sources d’appoint** et **5 tribunes**. La vue rapprochée a permis de corriger les raccords du toit et de rendre les drapeaux lisibles. Elle a aussi confirmé le mouvement de cinq drapeaux et de sept écharpes en jeu. Captures locales `build/PleinAxe-v2.4.0-Match.jpg` et `build/PleinAxe-v2.4.0-Tribune.jpg`.

### Chants, réactions et bruits du terrain

- Dans une copie locale de recette, un vrai tir sur **Espace** marque un but et déclenche une fois le bruit du filet et la clameur. Le jeu présente le ralenti puis rend le coup d’envoi à l’adversaire. Des mises en situation distinctes ont confirmé la réaction à une occasion manquée, le son métallique et la réaction sur le poteau, puis le bruit d’arrêt et les applaudissements sur un plongeon du gardien. Le moteur Studio a mesuré un niveau de lecture non nul sur ces pistes, sur les chants, sur une passe et sur les deux appuis.
- Depuis les paramètres, le réglage **Ambiance du stade** sur **Muet** ramène son groupe à zéro et laisse les effets à leur volume précédent. Retour à l’accueil vérifié depuis la pause, puis lancement d’un nouveau match. L’équilibre final au casque et sur haut-parleurs externes reste à vérifier.

### Performances et non-régression

- Sur un échantillon Studio de 100 images, en définition simulée de 1 364 × 727, le temps médian est de **16,7 ms** et le 95e percentile de **20,2 ms** en détails complets. Le test vise un ordre de grandeur local. Les mesures comparatives sur appareils physiques restent à faire.
- En détails réduits, les **1 054 pièces de la foule de fond** restent visibles et les **306 pièces de détail** sont masquées. Le client anime au maximum **20 groupes visibles à 15 Hz** en détails complets. Les réglages de la recette ont été appliqués au profil local Studio.
- Compilation Luau, Selene, StyLua et Rojo réussies. Les trois matchs simulés complets, **315 scénarios ciblés**, **14 contrôles de replay** et **15 situations de gardien** passent. La console Studio conserve l’avertissement historique de type d’asset sur `203785492`. Aucun nouvel échec de chargement sur les pistes du stade.

## Version 2.3.0 · Carrière joueur · 7 décembre 2026

### Demandes aux coéquipiers

- Dans Roblox Studio, lancement d’une journée depuis la Carrière joueur et essais dirigés au clavier avec **E**, **R**, **F** et **Espace**. Le même joueur reste sélectionné. Les quatre demandes passent par **Appel en cours** puis sont acceptées au contact effectif qui lance la passe courte, la passe en profondeur, le centre ou le tir.
- Dans quatre situations distinctes, l’IA refuse une passe vers un joueur marqué, un appel hors-jeu, un centre sans configuration favorable et un tir mal placé. Le panneau affiche le motif. Lors du refus du tir, le porteur joue une passe en profondeur vers un autre coéquipier. Les tests Luau couvrent aussi le contrôle du hors-jeu au moment du contact, la perte de possession, la relance du gardien et les demandes répétées.
- Dans la copie Studio de recette, les commandes Xbox et PlayStation ont été injectées dans le répartiteur de commandes de jeu. Les quatre boutons ont envoyé les actions attendues et les huit textures de boutons des deux profils ont chargé. Les essais sur manette physique restent à faire.

### Interface, profil et fin de journée

- Parcours normal dans une copie de la construction locale. Création du joueur, aperçu 3D, ouverture du tableau de bord, modification de la coiffure et lancement d’une journée avec **22 joueurs**. Inspection du rendu à **710 × 635** et à **1 365 × 748**, avec vérification du numéro **18** sur le maillot dans l’aperçu final.
- Dans une copie dirigée, fin d’une journée sur **1–1** et retour à l’onglet **Progression**. Le profil de la session affiche **117 XP**, le **niveau 2** et la **deuxième journée**. Le point obtenu est dépensé sur **Passe**. Le chargement des profils existants est couvert par la suite Luau. Une reconnexion avec stockage persistant reste à vérifier dans Studio.
- Les trois matchs complets, **315 scénarios ciblés**, **14 contrôles de replay**, **27 situations d’IA**, **15 situations de gardien**, **23 exercices** et **huit étapes du tutoriel** au clavier passent. Compilation Luau, Selene, StyLua et Rojo réussies. L’avertissement Roblox connu pour l’asset `203785492` demeure dans la console.

## Version 2.2.1 · Retrait des commentaires de match · 7 décembre 2026

- Dans la construction livrée, la page **Audio** affiche **Musique**, **Effets sonores** et **Ambiance du stade**. Dans la copie de recette, le menu de pause et le client ne contiennent plus de commande ou de piste de commentaires.
- Un but marqué au clavier dans Studio a déclenché la réaction sonore des tribunes, détectée sur la piste du but, puis le replay. Un second essai a rendu le coup d’envoi à l’équipe adverse avec le score **1–0**. Le retour depuis la pause a ouvert le menu.
- L’ancienne préférence de commentaires est ignorée à la lecture. Un profil de test a conservé ses réglages de musique, d’effets, d’ambiance et de replay, ainsi que ses deux clubs sélectionnés.
- Compilation Luau, Selene, StyLua et Rojo réussies. Les trois matchs automatisés, **289 scénarios de match**, **14 contrôles du tampon de replay**, **15 situations de gardien**, **23 exercices** et **huit étapes du tutoriel** passent. La console Studio affiche l’avertissement Roblox connu pour l’asset `203785492`.

## Version 2.2.0 · Commentaires audio · 7 décembre 2026

### Voix et événements de match

- Depuis **Match rapide → Jouer**, l’engagement au clavier déclenche une annonce dans la construction livrée. Une passe en profondeur réceptionnée, un dribble, une contre-attaque, un tir, un arrêt spectaculaire, un poteau, un tir de peu à côté, un coup franc, des cartons et un remplacement ont également produit un signal vocal en jeu dans les séances Studio.
- Deux buts au clavier ont produit des annonces différentes pour l’ouverture du score et un avantage porté à deux buts. Une réplique complémentaire a annoncé **1–0** dans une séance et une autre a signalé le retour à égalité. Lorsqu’un but a précédé immédiatement le coup de sifflet final, le résultat a pris la priorité sur les annonces encore en attente. Le retour depuis la feuille de match a fonctionné.
- Les sorties des deux voix **401 et 402** ont été mesurées après le réglage de volume avec `AudioAnalyzer`. En mode **Réduit**, les crêtes des voix observées étaient d’environ **0,26 à 0,34**. La voix du but utilise un débit plus vif que les répliques d’analyse. Montage avec la piste audio de Studio dans `build/PleinAxe-v2.2.0-Commentaires.mp4`.

### Volume, arbitrage des annonces et régressions

- Dans la pause, les trois niveaux ont donné un gain de **0**, **0,65** et **1,05** sur la piste de commentaires. La musique, les effets et l’ambiance ont conservé leurs niveaux. Un but marqué après passage en mode **Muet** a produit ses événements serveur sans lecture vocale. Après réactivation, les interventions du gardien et de l’arbitre ont de nouveau été annoncées.
- Enchaîner rapidement des actions peut épuiser le quota de génération des voix Roblox. Le lecteur réutilise les répliques chargées, écarte les annonces devenues périmées et réserve une demande pour le résultat. La piste vocale se coupe à la pause et au retour au menu.
- La suite Luau a terminé trois matchs complets, **316 scénarios de match**, **31 vérifications de répliques françaises** et **14 vérifications du tampon de replay**. Les **15 situations de gardien**, les **23 exercices** et les **huit étapes du tutoriel** au clavier passent aussi. Compilation Luau, Selene, StyLua et Rojo réussies.
- Les vérifications audio sont locales dans Studio. Le service vocal n’a pas été mesuré dans une expérience publiée. La console du client ne remonte aucune erreur Luau du jeu et affiche toujours l’avertissement Roblox connu pour l’asset `203785492`.

## Version 2.1.0 · Replays de match · 7 décembre 2026

### But, lecture et passage

- Dans Roblox Studio, lancement d’un match rapide depuis le menu, puis tir au clavier après placement du ballon sur une copie de recette. Le tir franchit la ligne et porte le score à **1–0**. Après la célébration, le replay plein écran montre la préparation et la frappe en vue latérale, puis la trajectoire à hauteur du but. Le coup d’envoi revient à l’adversaire.
- Deuxième essai avec **Entrée** pendant le replay. Le ballon enregistré se trouvait encore devant le tireur pendant que le ballon réel était déjà dans le filet. Le passage restaure immédiatement la caméra et la visibilité du ballon réel. Il ne transmet aucune commande au serveur et conserve le score, la position du ballon réel et l’équipe qui reprend au terme de la présentation.
- La construction `.rbxl` livrée a également été ouverte dans Studio. Le match rapide et le coup d’envoi se lancent depuis le menu, avec 22 joueurs et sans les commandes de recette.

### Arrêt, poteau, occasion et faute

- Les quatre situations ont déclenché leur replay en incrustation dans Studio. Le gardien a réalisé un plongeon haut à droite, le ballon a rebondi sur le montant, un tir est passé juste à côté et un tacle a entraîné un carton jaune. Les ralentis ont affiché leurs angles dédiés.
- Pendant le replay du poteau, le joueur contrôlé s’est déplacé d’environ **5 studs** à la commande et le ballon réel a continué sa course. **Entrée** a fermé le replay. Le bouton **Passer** a aussi fermé le replay de l’occasion franche, en conservant le six mètres adverse. Le retour depuis la pause a supprimé la fenêtre et vidé la sélection de replay côté serveur.

### Mémoire et régressions

- L’historique circulaire vise **24 échantillons par seconde** sur huit secondes, pour un maximum de **194 échantillons** et **1 909 736 octets** de données d’enregistrement par client. Les copies visuelles n’existent que pendant la lecture. Cette mesure couvre le tampon compact des poses et du ballon.
- Les trois matchs complets, **289 scénarios de match** et **14 vérifications du tampon** passent en Luau. Les **15 situations de gardien**, les **23 exercices** et les **huit étapes du tutoriel** au clavier passent aussi. Compilation Luau, Selene, StyLua et Rojo réussies.
- Les essais Studio au clavier et à la souris n’ont signalé aucune erreur Luau du jeu. L’avertissement Roblox connu pour l’asset `203785492` est toujours présent. La commande de passage sur manette physique reste à essayer.
- Montage des cinq situations enregistré dans Studio sous `build/PleinAxe-v2.1.0-Replays.mp4`.

## Version 2.0.0 · Cinématiques de match · 7 décembre 2026

### Entrée, mi-temps et fin du match

- Depuis **Match rapide → Jouer** dans Roblox Studio, les deux équipes sortent du tunnel, se présentent puis prennent position pour le coup d’envoi. En passant l’entrée avec **Entrée**, la même remise en jeu devient disponible à **00:00**, score **0–0**.
- À la mi-temps, les joueurs prennent la direction du tunnel. Le passage au clavier conserve le score **2–1**, laisse le chronomètre à **45:00** et rend le coup d’envoi à l’équipe attendue.
- La scène de fin de match présente la victoire et la réaction adverse. En regardant la scène ou en la passant, la feuille de match conserve le résultat **2–1**. Le bouton **Retour** affiche le menu et désactive la présentation.

### Remplacements, célébrations et occasion manquée

- Une touche sert à vérifier l’entrée de **Tiago Renac** et la sortie de **Yanis Tolmar**. La reprise reste indisponible pendant le remplacement puis revient au même tireur, avec le même identifiant et la même équipe.
- Un tir dirigé franchit la ligne en Studio et fait passer le score à **1–0**. Les touches **3** et **4** ont déclenché les gestes **Saut** et **Salut** sur deux essais. Le jeu reprend au coup d’envoi adverse. Les tests Luau couvrent les quatre gestes, leur délai de sélection, les commandes en double et les demandes liées à une ancienne scène.
- Un tir qui passe à l’extérieur du montant déclenche la réaction du tireur et laisse le six mètres à l’adversaire. Les tests Luau couvrent également les réactions après un montant et un arrêt.

### Arbitrage

- Un tacle mis en situation dans Studio déclenche une contestation où l’arbitre sépare les joueurs. Une lecture complète et un passage au clavier aboutissent à la même reprise, avec un seul sifflet dans les deux cas. Un second avertissement montre le carton rouge avant la sortie du joueur.
- L’assistant lève le drapeau sur un hors-jeu préparé et la reprise est un coup franc. Les situations d’avantage et de contact régulier ont été testées en simulation Luau.

### Contrôles de régression

- La suite Luau a terminé trois matchs complets et **272 scénarios ciblés**. Les **15 situations de gardien**, les **23 exercices** et les **huit étapes du tutoriel** au clavier passent également. Compilation Luau, Selene, StyLua et construction Rojo réussies.
- L’entrée depuis le menu a également été relancée dans la construction livrée. Les scènes ciblées ont été contrôlées dans une copie locale de recette. La console des deux constructions ne remonte aucune erreur Luau du jeu. L’avertissement Roblox connu pour l’asset `203785492` est toujours présent. Les raccourcis de célébration restent à essayer sur une manette physique.
- Captures et clips enregistrés dans Studio sous `build/PleinAxe-v2.0.0-*`, avec un montage dans `build/PleinAxe-v2.0.0-Cinematiques.mp4`.

## Version 1.9.0 · Coups francs et penalties

### Coups francs

- Depuis un match rapide lancé dans Roblox Studio, placement d’un coup franc à 30 studs du but et décalé à droite. La caméra spécifique, les cinq joueurs du mur, la courbe de visée et les barres d’effet et de puissance ont été observés en jeu. Les entrées clavier ont sélectionné l’enroulée, décalé la visée et réglé l’effet opposé à **−68 %**, à **60 %** de puissance. Le serveur a enregistré une seule frappe. Le ballon est resté immobile pendant l’élan, puis le jeu a repris au contact.
- Depuis **Entraînement → Reprises → Coup franc direct**, deux changements de technique au clavier ont sélectionné la frappe rasante. La console et l’affichage ont confirmé le lancement. Les tests de simulation comparent les quatre techniques, l’espace devant le mur et sa collision quand il saute.

### Penalties et gardiens

- Deux penalties réglementaires dans Studio, avec visée latérale et puissance chargée au clavier. Le serveur a confirmé **Perfect** pour un cercle à **0,035** et **Off** pour un cercle à **0,993**. La note est figée pendant l’élan. La simulation compare la dispersion à puissance et direction égales.
- Le même timing a été confirmé en séance de tirs au but et depuis l’exercice **Penalty** de l’Académie. La séance dirigée s’est achevée et le retour à l’accueil a fonctionné.
- Sur un penalty adverse dans Studio, le gardien a été sélectionné et déplacé de **5 studs** sans quitter sa ligne, depuis la caméra défensive. Sur un deuxième tir, la commande au clavier à droite après le contact a déclenché `diveHighRight` en jeu. Les **15 situations de gardien** passent en Luau, dont les plongeons manuels des deux côtés en séance. La sensation de jeu sur manette physique reste à vérifier.

### Contrôles de régression

- Les trois matchs de fumée et **235 scénarios ciblés** passent. Les **23 exercices** et les **huit étapes du tutoriel** passent également avec le pilote clavier. Compilation Luau, Selene et StyLua réussis. Les situations dirigées utilisent une copie Studio locale. La construction livrée utilise les entrées normales du projet.
- Aucune erreur Luau du jeu pendant les essais. L’avertissement Roblox connu pour l’asset `203785492` reste présent.
- Clips locaux `build/PleinAxe-v1.9.0-Coup-franc.mp4`, `build/PleinAxe-v1.9.0-Penalty.mp4` et `build/PleinAxe-v1.9.0-Gardien.mp4`.

## Version 1.8.0 · Commandes et tutoriel

### Commandes, pictogrammes et personnalisation

- Dans Roblox Studio, sélection des pages Clavier, Souris et Manette depuis les paramètres. Le mode **Auto** a détecté le profil PlayStation et chargé la véritable icône Croix. En mode Xbox, vérification des pictogrammes chargés pour **A**, **RB + B** et **LB + B**. Chaque action affiche son usage et les actions dérivées montrent la commande dont elles dépendent.
- Sur la place de test avec stockage local sur disque, affectation de l’arrêt semelle à **N** à la place de **J**. Arrêt puis relance de Play. La page Commandes affiche toujours **N** après chargement du profil.
- La sonde Luau du répartiteur vérifie le changement neutre, les tirs placé et piqué, l’arrêt semelle, l’impulsion unique, la visée pendant la charge, le modificateur facultatif, la sélection directionnelle, les commandes défensives, le clic molette et la priorité des anciennes touches personnalisées. La vérification complète sur une manette physique reste à faire.

### Tutoriel et changement de joueur

- Dans le client Studio, le bouton **Tutoriel guidé** du centre lance le parcours. Des entrées clavier injectées par le moteur ont validé les huit étapes par les mêmes commandes que le joueur. Déplacement, sprint, conduite serrée, passe, tir, feinte, changement de joueur puis tacle. L’écran de résultat indique **8/8** et **Recommencer** ramène à la première étape. L’horloge de match est restée à zéro.
- En match rapide dans Studio, le triangle lime et le losange blanc ont été observés au-dessus des joueurs. **Tab** a sélectionné le joueur précédemment annoncé, de H07 à H08. Les deux repères disparaissent en pause et au retour au menu. La version projetée par la caméra corrige un premier essai dont les repères étaient invisibles à l’écran. Capture dans `build/PleinAxe-v1.8.0-Reperes.png`.
- En Luau autonome, les **23 exercices** et les **huit étapes du tutoriel** passent avec les pilotes clavier et analogique. Les trois matchs de fumée et **220 scénarios** passent aussi, dont les cas de prédiction du ballon, de sélection défensive et de cohérence entre repère et changement.
- Compilation Luau, Selene, StyLua et construction Rojo réussies. L’avertissement Roblox déjà connu pour l’asset `203785492` reste présent.

## Version 1.7.0 · Direction artistique des interfaces · 6 décembre 2026

### Accueil, paramètres et commandes

- Dans le client Roblox Studio, survol de deux rubriques successives à la souris. Le texte en survol passe de 1 à **1,04**, revient à 1 en quittant la zone et conserve les dimensions du bouton. Les états de survol, de sélection, de validation et de retour déclenchent les sons attendus.
- Navigation vers Paramètres puis Commandes, retour sur « Configurer les commandes » et changement de rubrique par le raccourci d’épaule. Studio transmet les touches MCP d’épaule avec le type clavier. L’émulateur de contrôleur a séparément transmis des entrées directionnelles réelles `Gamepad1` et `Gamepad2`. La croix et le stick ont déplacé la sélection, qui est restée dans les commandes disponibles. Le parcours exhaustif des boutons sur une manette physique reste à vérifier.
- Sur grand écran puis dans le simulateur **iPhone 17 Pro en paysage** (**750 × 381**), contrôle du cadrage et du défilement. En version compacte, la feuille de paramètres apparaît dans les limites de l’écran. Accéder à la dernière option déplace le canevas de **430 px** et garde la sélection visible. Ouverture puis retour de Commandes confirmés au clavier. Le jeu reste configuré en paysage. Le simulateur a été remis au format par défaut.

### Match rapide, pause, résultat et HUD

- Match rapide dans Studio, du coup d’envoi à la fin de partie à **91:00**, **Vesper Rive 0–9 Forge d’Onyx**. Ouverture de la pause, accès aux remplacements, fermeture avec retour du focus, changement de caméra, reprise puis retour au menu depuis le résultat. Le serveur a reçu une seule commande par action parmi `Start`, `Pause`, `Resume` et `Menu`.
- Sur iPhone simulé, le score, le chronomètre, le coach et le radar ont été observés pendant le jeu actif, puis lors d’une touche et d’un six mètres. Le radar a affiché les 22 joueurs et le ballon. Les contrôles dirigés dans Studio ont aussi couvert le panneau de penalty, le hors-jeu, l’avantage et la présentation de corner avec passage unique.
- Console Studio sans erreur Luau du jeu. L’avertissement Roblox déjà connu pour l’asset `203785492` est toujours présent.

### Contrôles de régression

- Construction Rojo, compilation des modules modifiés, Selene et StyLua réussis. En Luau autonome, les trois matchs de fumée et 214 scénarios généraux passent.
- Captures locales dans `build` de l’accueil, des paramètres sur ordinateur et mobile, de la pause et du HUD. Courte vidéo des transitions entre l’accueil, les paramètres et les commandes.

## Version 1.6.4 · 6 décembre 2026

### Modèle 3D et personnalisation dans Roblox Studio

- Ismaël Dorviel a servi de modèle de référence. L’ancien et le nouveau modèle ont été comparés de face, de profil, de dos et en portrait, sous le même éclairage. Le premier essai a montré des traits masqués par le crâne et des tenues blanchies par la texture. Le placement des traits, la génération des textures teintées et la mise en cache ont été corrigés. Le comparatif final est dans `build/PleinAxe-v164-comparatif.png`.
- Sur le client du place final, les **22 joueurs** chargent **812 MeshParts détaillés**, dont **292 texturés**, avec **286 Motor6D**, **220 raccords animés** et **quatre gants**. Aucun volume de secours. Les **six morphologies faciales et les huit coiffures** sont présentes dans les deux onze. La lecture native d’un raccord de genou retrouve deux os et 80 sommets avec un poids partagé.
- Huit portraits d’essai chargent chacun leur visage et leur coiffure et réagissent au passage de l’effort au sourire. Dans l’écran normal de création de carrière, les commandes changent la coiffure et la carrure. L’aperçu conserve ses 37 maillages et ses 13 textures entre les deux choix. Le format de sauvegarde reste celui des profils existants.

### Animations et match

- En match dirigé dans Studio, marche, course, sprint, demi-tour, conduite, passement de jambe, frappe et plongeon ont effectivement animé les nouveaux modèles. Les deux repères de chaque articulation contrôlée sont restés à moins de 0,00001 stud l’un de l’autre sur ces séquences. La vidéo est dans `build/PleinAxe-v164-animations.mp4`.
- Le lecteur de ralenti a capturé des images de match, animé 14 copies avec leurs raccords, puis rendu l’affichage aux joueurs du match. Quarante-huit demi-tours de 165° et 180° ont également été vérifiés dans le module de locomotion natif sur trois tailles.
- Match rapide dans le place final, du coup d’envoi à **90:00**, **Vesper Rive 0–3 Forge d’Onyx**, avec 22 joueurs et trois arbitres. Reprise après une touche et les buts, seconde période et retour au menu vérifiés. Sur 3 187 images en phase active, médiane de **16,9 ms** et 95e centile de **24,8 ms** sur ce poste. Les appareils d’entrée de gamme et la configuration publiée restent à vérifier.
- Les trois matchs de fumée, 214 scénarios généraux, 27 situations d’IA, 15 situations de gardien et 23 exercices de l’Académie passent en Luau autonome. Compilation, Selene et StyLua réussis. Aucune erreur Luau relevée dans Studio. L’avertissement de type d’asset Roblox `203785492` est toujours présent.

## Version 1.6.3 · 6 décembre 2026

### Situations de gardien dans Roblox Studio

- **15 situations dirigées réussies** dans le serveur Studio et en Luau autonome. Prises au sol, à hauteur du corps, bras levés et en saut. Les quatre plongeons bas et hauts, à gauche et à droite, dévient le ballon une seule fois. La sortie dans les pieds récupère le ballon porté par l’attaquant. Un tir hors de portée marque. Les deux plongeons commandés aux tirs au but empêchent le but.
- Les animations ont aussi été jouées dans le match avec les modèles 3D actifs. Sur les neuf interceptions observées, la distance minimale entre le centre d’un gant et le centre du ballon dans les 45 ms suivant le contact est de **0,17 à 0,23 stud**, pour un ballon de **0,26 stud de rayon**. Après chaque intervention observée, la pose revient à la locomotion. La prise sautée a eu lieu à **4,37 studs** du sol.
- Relance à la main avec **E** et dégagement de volée avec **F**. Dégagement au sol par la commande réseau habituelle. Le premier essai de relance à la main laissait le gant à 0,96 stud du ballon. Après correction, le gant passe à 0,18 stud du centre autour du lâcher à **3,20 studs** de hauteur. Les frappes de volée et au sol libèrent le ballon respectivement à **0,46** et **0,26 stud**.
- Avec le ballon porté tour à tour à gauche et à droite, le gardien s’oriente et se décale du côté menacé. Il reste face au terrain quand le ballon se retrouve derrière sa ligne d’appui.

### Match complet et régressions

- Match rapide Élite lancé normalement dans Studio avec 22 joueurs. **Vesper Rive 0–3 Forge d’Onyx** à **90:00**, cinq tirs adverses et un arrêt enregistré. Les engagements après but et la seconde période ont repris. Le bouton **Retour au menu** a rouvert le match rapide.
- Trois matchs de fumée, 214 scénarios généraux, 27 situations d’IA et 23 exercices au clavier réussis en Luau autonome. Compilation, Selene et StyLua réussis. Aucune erreur Luau relevée dans Studio. L’avertissement de type d’asset Roblox `203785492` déjà présent en 1.6.2 reste dans la console.

## Version 1.6.2 · 6 décembre 2026

### Match rapide en Élite dans Roblox Studio

- Match ouvert depuis **Configurer → Lancer le match** avec 22 joueurs. **Vesper Rive 0–4 Forge d’Onyx** à **90:00**. L’IA adverse a terminé 27 passes et pris 6 tirs. Le client a également relevé 3 départs en profondeur et 10 changements d’aile. Les engagements après but et la seconde période ont repris. **Retour au menu** a rouvert le match rapide.
- Aucune erreur Luau relevée. Studio signale la même incompatibilité de type d’asset Roblox `203785492` qu’en 1.6.1.

### Situations d’IA dans Roblox Studio

- **27 vérifications réussies** dans le serveur Studio avec les modules de match, puis en Luau autonome. Le buteur reçoit la profondeur dans la course, un couloir fermé fait choisir une autre passe et le lanceur écarte une cible hors-jeu. La profondeur est vérifiée dans les deux sens du terrain.
- Le buteur réceptionne un centre dans la surface. L’ailier opposé contrôle le renversement. Dans une variante où un défenseur peut couper le départ du ballon, le porteur attend que le couloir se libère et l’ailier reçoit effectivement la passe.
- À la récupération, le milieu trouve le buteur dans la profondeur, tandis qu’un défenseur conserve la couverture. Dans le bloc défensif, le premier joueur presse, le second ferme une ligne et deux défenseurs suivent deux menaces distinctes. Un joueur placé plus loin du ballon au départ coupe sa trajectoire. En fin de match, l’équipe menée joue plus haut. La même différence de score ne modifie pas le placement en début de première période.

### Comparaison sur matchs complets

Banc Luau autonome de **36 matchs par version**, mêmes équipes, formations, adversaires et graines, douze matchs par difficulté. La référence est le commit `3b9be25`. Les valeurs indiquent les passes réussies sur les tentatives en jeu ouvert.

| Action de l’IA adverse | Référence | 1.6.2 |
|---|---:|---:|
| Passes en profondeur | 221/297 | 315/354 |
| Centres | 2/3 | 5/8 |
| Renversements | 393/610 | 338/442 |

Les profondeurs tentées passent de 0 à 103 en Initiation, de 156 à 116 en Club et de 141 à 135 en Élite. La réussite globale passe de 74,4 % à 89,0 %. Les centres restent peu fréquents sur ces affiches. Les renversements sont moins nombreux et passent de 64,4 % à 76,5 % de réussite.

Les trois matchs de fumée, les 214 scénarios généraux et les 23 exercices au clavier se terminent aussi dans le banc autonome. Compilation Luau, Selene et StyLua réussis.

## Version 1.6.1 · 6 décembre 2026

### Match rapide dans Roblox Studio

- Match local standard lancé depuis **Configurer → Lancer le match**, avec la durée d’une minute réelle, deux équipes de onze et trois arbitres. Première et seconde périodes jouées jusqu’à **90:00**, **Vesper Rive 0–1 Forge d’Onyx**. Coup franc, penalty et engagements observés jusqu’à la reprise. Le bouton **Retour au menu** a rouvert le match rapide.
- Le client a relevé 126 touches de conduite, 39 réceptions, 34 départs de passe, 10 contacts de tacle, 9 rebonds, 6 déviations, 2 tirs, 1 arrêt et 1 impact de filet, toutes équipes confondues. Un seul objet ballon a été conservé. Sur 3 873 images en jeu actif, médiane de 16,4 ms et 95e centile de 18,0 ms sur le poste de test.

### Situations de gameplay dirigées dans Roblox Studio

- Tacle **V** devant le porteur, ballon récupéré et jeu maintenu. Tacle glissé **B** sur le ballon, contact détecté sans faute. À côté du porteur, aucun contact ni perte de possession. Par derrière dans les jambes, un seul coup franc et un jaune. Le test serveur couvre aussi le glissé frontal rapide qui touche la jambe avant le ballon et le glissé qui dévie un ballon libre.
- Les cinq gestes ont été exécutés dans une rencontre, avec **Y** pour la semelle et la commande réseau du match pour fixer précisément les quatre autres directions. Les impulsions ont été relevées au contact. L’annulation lors d’une perte de contrôle est couverte par le test serveur.
- Passe courte et passe en profondeur reçues par le partenaire dans la scène placée, puis signalées hors-jeu parce que le receveur était au-delà du dernier défenseur. Des réceptions régulières ont été relevées dans le match complet. Tir tendu, ballon piqué et enroulé déclenchés dans la scène placée, tous suivis jusqu’au filet. Le ballon piqué est monté à 6,75 studs. Deux rebonds successifs d’une balle descendante ont réduit la vitesse observée de 22,4 à 16,8 studs/s. Un corner rejoué avec **F** a rétabli le jeu actif.
- Dans le moteur Studio, les tests ciblés couvrent aussi les deux montants, la barre, les deux filets, les effets symétriques, la déviation précédant un corner et le cas où rebond et but se succèdent dans le même pas. En course, sprint et demi-tour commandés au clavier. Au pas fixe, la vitesse mesurée après une seconde de sprint est passée de 21,83 à 21,01 studs/s et la distance de freinage de 2,85 à 2,66 studs.

### Tests automatisés et limites

- **214 scénarios ciblés** passent dans le serveur Studio et en Luau autonome. Le banc autonome termine **trois matchs** (1–0, 0–0 et 0–0) et les **23 exercices** au clavier, dont la remise en touche qui échouait dans le premier essai. Compilation Luau, Selene et StyLua réussis.
- La manette et le tactile restent à rejouer sur des appareils physiques. Studio signale un type de ressource incompatible pour l’identifiant Roblox `203785492`, absent des sources du projet. Aucune erreur Luau relevée lors du match complet.

## Version 1.6.0 · 6 décembre 2026

### Match et arbitrage

- Dans Studio, un match lancé depuis la configuration a atteint 90:00 avec deux équipes de onze et trois arbitres (Vesper Rive 0–2 Forge d’Onyx). L’observation a relevé 130 contacts de dribble, 37 départs de passe, 40 réceptions, trois tirs, douze tacles et deux impacts de filet, toutes équipes confondues. Sur 3 519 images en phase active, médiane 16,7 ms et 95e centile 19,3 ms à 1 990 × 1 113 sur le poste de test.
- 200 scénarios ciblés réussis dans le serveur Studio et en Luau autonome. Ils couvrent notamment les contacts par le côté, le ballon touché en premier, les trois feintes, la réception, le point de rebond, le gardien orienté vers le terrain et les plongeons des deux côtés. Les trois matchs du banc de fumée et les 23 exercices au clavier se terminent aussi en Luau autonome.
- Le banc des difficultés a terminé 18 matchs. Moyennes Initiation, Club et Élite de 0,50, 0,83 et 2,50 tirs IA, 28,67, 33,67 et 47,00 passes, et 2,65, 4,59 et 9,17 s passées dans le dernier tiers. Le volume de tirs a reculé par rapport au banc de la v1.5.1. Sur ce lot, l’Élite tire davantage que Club dans cinq matchs sur six.

### Coups de pied arrêtés et ralenti dans Studio

- Situations placées par un module temporaire dans la copie d’essai Studio. L’interface de coup franc affiche les commandes et les sept repères de visée. Passe courte puis tir avec effet exécutés au clavier. Le ballon est resté visible au cadrage dédié. Le penalty a affiché son cercle, accepté la charge et la direction, puis validé un but. Le banc serveur vérifie la fenêtre verte à l’instant d’acceptation.
- Le premier essai a révélé une erreur de restitution de l’angle du ralenti. Après correction, le but rejoué a affiché le bandeau et la copie locale du ballon. Entrée a libéré le ralenti, et la console du nouvel essai de jeu ne signale plus cette erreur. Le retour depuis un écran de résultat a été vérifié sur la séquence dirigée.

### Modèles, commandes et son

- Contrôle visuel dans Studio du terrain d’accueil, du gardien en match et de trois gabarits dans l’éditeur de carrière. Le banc de géométrie couvre 366 poses d’aperçu et 2 340 poses de match, soit 27 060 contrôles de raccord, ainsi que 2 400 échantillons de regard et de clignement. Les cas de sauvegarde hors Studio couvrent un profil antérieur et le chargement du nouveau gabarit en match.
- Dans Studio, ouverture de la page Commandes, choix de l’onglet Manette et changement de Xbox vers PlayStation. L’indicateur de l’onglet actif reste distinct du focus. Les tests isolés couvrent le changement et la restauration des raccourcis clavier, souris et manette ainsi que les quatre demandes de carrière.
- La voix française a chargé en match dans Studio, et les effets audio des contacts du ballon et des appuis ont joué. Les deux clips Studio ont une piste audio. La capture des reprises a signalé des images d’acquisition manquées.
- La compilation des 68 fichiers, Selene et StyLua passent. La manette physique, la persistance dans une expérience publiée et les connexions à plusieurs joueurs restent à vérifier. Les ralentis d’actions hors but sont planifiés à un arrêt approprié du jeu.

## Version 1.5.1 · Validation intégrée avant le multijoueur · 6 décembre 2026

### Match rapide en conditions de jeu dans Studio

- Depuis l’accueil, navigation vers Mon équipe, retour au match rapide et lancement d’un match d’une minute via la configuration. Vesper Rive et Forge d’Onyx ont joué jusqu’à 91:00 (0–4). Le retour depuis l’écran de résultat réaffiche l’accueil et son terrain annexe. Les commandes de déplacement, sprint, changement d’appui et d’action ont été envoyées au clavier. Le joueur contrôlé a atteint 27,4 studs/s lors de l’échantillon local.
- Le client a relevé 130 contacts de dribble, 32 de passe, 38 de réception, six de tir et cinq de tacle, toutes équipes confondues. Le ballon est resté le même objet. Les sons de passe, des deux pieds, du tir et du tacle ont joué pendant ce match. Les sons de proximité et les contacts rapprochés passent par le filtrage audio du jeu. Les expressions relevées incluent concentration, effort, satisfaction et déception.
- Caméra télévisée avec 22 joueurs et trois arbitres. Sur 3 530 images pendant le jeu à 1 990 × 1 153, le temps médian est de 16,7 ms et le 95e centile de 20,9 ms sur le poste de test. Captures du joueur en pleine partie, de face et de profil. Les essais de rapprochement n’utilisent pas la caméra habituelle du match.

### Personnages et appuis

- Le banc de poses dans Studio couvre 244 poses d’aperçu et 1 560 poses de dix gestes. Les 18 040 contrôles ciblés portent sur les raccords du torse, des membres et des vêtements. Les 1 934 liens de détail observés sur les modèles présents dans le stade sont restés solidaires. La vérification géométrique porte sur les points mesurés. Les intersections de vêtements peuvent encore dépendre de l’angle, du gabarit et de la pose.
- Les 48 demi-tours en moteur ont conservé l’appui, avec une dérive horizontale inférieure à 0,001 stud et un écart vertical maximal de 0,0053 stud. La vitesse a réagi à l’inversion dès le premier pas serveur dans les 48 cas.

### Arbitrage et chronomètre dans Studio

- Six cas préparés, dont le contact régulier, l’avantage maintenu, l’avantage rappelé, le carton jaune et le hors-jeu après une passe. L’arbitre a calmé la contestation, montré le carton jaune et indiqué la reprise. L’assistant a levé puis orienté le drapeau. Selon le cas, le sifflet a été enregistré entre 267 et 300 ms après la décision, avec le geste visible.
- Deux corners, dont un passé, deux touches, un coup franc, une relance de gardien et une remise après hors-jeu ont atteint le jeu actif. Le même objet ballon a donné un seul contact de départ pour chaque reprise. Une prise de balle régulière a continué le jeu. L’avantage rappelé a rendu le coup franc au point prévu.
- Corner mesuré à 10,001 s réelles pour +10,000 s à l’horloge et touche à 10,002 s réelles pour +10,000 s à l’horloge. Lors du contact, le dernier pas a ajouté 0,0167 s. Le premier pas de jeu actif suivant a ajouté 0,375 s à la cadence ×22,5 de ce match préparé. La capture des reprises a signalé des images d’acquisition manquées. L’écart maximal entre deux images d’origine de la vidéo est de 90 ms. Le script de mesure a aussi signalé une erreur de télémétrie après avoir enregistré la remise en jeu. Le match rapide a ensuite tourné avec les scripts standards.

### Carrière joueur et reconnexion

- Un changement de nom laissait parfois la silhouette du nom précédent dans l’aperçu. Le modèle d’aperçu est maintenant actualisé à la fin de la saisie et utilise le nom normalisé. La correction a été reproduite et vérifiée en test isolé puis dans Studio. Le n° 19 gaucher, le teint mat et la houppette blonde concordent entre l’aperçu et le match. Les dimensions et couleurs de 59 pièces distinguées par leur nom ont également concordé.
- Première journée de Mathis Nérac, avant-centre de Vesper Rive, contre Aube Solaire. Score 0–0 à 90:00, une passe réussie, note de 6,0/10 et 122 XP. La sélection est restée sur le même joueur à la mi-temps et lors des demandes de changement. Le point gagné a été investi en vitesse.
- Après arrêt de Play et redémarrage du serveur de stockage local sur disque, un nouveau serveur et client Studio ont retrouvé quatorze champs d’identité, d’apparence et de progression. La deuxième journée a démarré face à Marée Boréale avec le bon joueur et le point de vitesse. Ce parcours utilise un profil de test isolé. Le DataStore d’une expérience publiée et le filtrage des noms en ligne restent à vérifier.

### Régressions automatisées

- Les 181 scénarios ciblés passent dans le serveur Studio, dont la concordance entre la pose, le son et le contact de passe. Ils passent aussi en Luau autonome, avec trois matchs complets, 23 entraînements au clavier et 18 matchs du banc tactique. Les 61 fichiers Luau compilent et les vérifications Selene et StyLua réussissent. La console Studio a signalé des avertissements d’authentification de ressources et l’avertissement historique sur `203785492`. Les sons de jeu contrôlés ont été observés en lecture.

## Version 1.5.0 · 6 décembre 2026

### Accueil et commandes dans Studio

- Capture et vidéo de l’accueil en grand format. La référence a servi à placer la colonne à gauche, l’affiche entre les deux et le footballeur à droite. Après la première capture, l’éclairage a été relevé, le projecteur derrière le visage déplacé et l’affiche remontée.
- Les six entrées disponibles ouvrent leur écran depuis le menu. Le multijoueur est signalé « À venir ». Le survol a mesuré 1,04 puis 1,00 au départ du pointeur, avec des dimensions et une position identiques pour le bouton et son voisin. Les flèches et Entrée, le changement de section par RB simulé et le retour depuis la configuration ont été vérifiés.
- Un match rapide d’une minute a été lancé depuis la configuration et engagé avec une passe au clavier. L’écran de résultat s’est affiché à 90:00, sur le score de 0–4. Le bouton **Retour au menu** a réaffiché l’accueil et son décor 3D. Le retour depuis la pause a également été essayé.
- Contrôle de la disposition dans le client Studio à 1 920 × 1 080, 1 280 × 720, 1 024 × 768, 844 × 390, 710 × 675 et 390 × 844. Les libellés de la colonne, les deux actions de l’accueil et les points d’entrée de huit sous-écrans restent dans le cadre. Le bouton de lancement mesure au moins 30 px de haut sur ces tailles. Les contrôles compacts sont simulés dans Studio. Le jeu oriente les appareils mobiles en paysage.

### Son et régressions

- Le client a chargé la musique, l’ambiance et les sons de navigation. Un seul son de navigation était actif à la fois pendant les essais, avec des profils distincts pour le survol, la validation et le retour. La vidéo de 11,35 s inclut la piste audio du jeu. Les trois réglages de volume et le fondu entre l’accueil et le match ont été vérifiés.
- Trois matchs complets, 181 scénarios ciblés et les 23 entraînements au clavier passent en Luau autonome. Compilation des 61 fichiers Luau, vérification StyLua et Selene. La console Studio reproduit l’avertissement historique sur l’identifiant `203785492`, absent des sources.

## Version 1.4.0 · 6 décembre 2026

### Chronomètre et remise en jeu

| Reprise mesurée dans Studio | Temps réel | Temps au chrono |
|---|---:|---:|
| Corner | 10,003 s | 10,000 s |
| Touche | 10,000 s | 10,000 s |

- Les deux mesures ont été faites en match rapide avec 22 joueurs. Le chronomètre est passé de 10:00 à 10:10 pendant que la reprise et le ballon restaient en attente. Le contact autorisé conserve le dernier pas à vitesse réelle. Le premier pas de jeu suivant retrouve la cadence accélérée. La pause et le coup d’envoi d’ouverture sont testés séparément.
- Deux corners avec le ballon loin ont mené au même placement et au même tireur H11. La version regardée était disponible après 1,48 s et la version passée par Entrée après 0,82 s. Le temps ajouté à l’horloge correspondait uniquement au temps écoulé. Les deux reprises ont produit un seul contact de départ. Le ballon restait le même objet du stade et sa position réglementaire était stable jusqu’à la remise en jeu.

### Préparations et régressions

- Reprise manuelle vérifiée en match sur un corner proche, une touche, un coup de pied de but, un coup franc et un hors-jeu préparé. Une touche jouée sans commande s’est déclenchée automatiquement, avec un seul contact de départ enregistré. La caméra rend la vue habituelle avant que la commande soit disponible. La vidéo de 14,4 s montre le corner, le chrono et la touche.
- Les tests couvrent trois matchs complets, 181 scénarios ciblés et les 23 entraînements au clavier. Un essai de géométrie couvre 80 variantes de préparation, dont les deux côtés du terrain, les deux équipes, les ballons proches ou lointains et le passage de la scène. Compilation des 61 fichiers Luau, vérification StyLua et Selene.

## Version 1.3.0 · 6 décembre 2026

### Présentation en match dans Roblox Studio

- Match rapide lancé depuis le menu avec les deux équipes. Les situations placées pour l’essai ont couvert une faute debout et un avertissement, une contestation interrompue par l’arbitre, un tacle glissé avec carton jaune, un penalty, un contact régulier et un hors-jeu après une passe réellement jouée. Sur les trois décisions filmées avec arrêt du jeu, le sifflet était visible à la bouche de l’arbitre au premier rendu après le signal à 0,267 s. Le client a joué un sifflet par décision. Le carton est apparu pendant la levée du bras, et l’assistant a levé le drapeau puis indiqué la reprise.
- Le rappel « Attention. » a été chargé et joué sur le client. Le réglage des effets contrôle son volume. La séquence filmée dure 9,3 s et inclut le son.
- L’avantage a gardé le ballon et le chronomètre actifs sans sifflet. Un essai serveur dans Studio a vérifié le retour au point initial après perte de possession, une seule faute enregistrée et un seul sifflet. Le contact régulier a changé le porteur sans présentation.
- Trois coups francs identiques ont été lancés en regardant la scène, en appuyant sur Entrée et en cliquant sur Passer. Dans les deux essais où elle a été passée, la carte a disparu localement. Le serveur a gardé un délai de 1,55 s et la même échéance de reprise. Après la passe jouée au clavier, les trois cas ont donné le même hors-jeu suivant. Le libellé et l’entrée manette ont été vérifiés au niveau du code et du test client isolé.

### Régressions

- Trois matchs automatisés, 154 scénarios ciblés et les 23 entraînements au clavier. Compilation de 61 fichiers Luau, StyLua et Selene. Les tests de pose ont parcouru 6 984 images, sur trois gabarits, pour les réactions, les chutes et les retours au repos.

## Version 1.2.1 · 6 décembre 2026

### Appui après sprint et réponse des commandes

- `tests/pivot-studio.luau` a exécuté 48 demi-tours de 165° et 180°, avec ou sans 200 ms de freinage préalable, sur trois tailles et quatre phases de foulée. Le déplacement horizontal des points de la semelle est inférieur à 0,001 stud pendant les appuis mesurés. L’écart vertical maximal dû à la position du point de mesure est de 0,0053 stud. La vitesse a réagi à l’inversion dès le premier pas serveur de 16,7 ms, avec une variation d’au moins 0,89 stud/s dans la nouvelle direction.
- Le match rapide Studio a été lancé par le menu avec les 22 joueurs. Le joueur contrôlé a atteint 23,8 studs/s avant le freinage et le demi-tour au clavier. Le même appui a été suivi pendant quatre images serveur consécutives, avec une dérive de semelle inférieure à 0,001 stud. Une caméra rapprochée et un repère fixe sur la pelouse permettent de voir l’appui dans l’enregistrement de 6,3 s. Retour au menu vérifié. Les consoles client et serveur de cette session étaient sans erreur.

### Régressions

- Compilation des 59 fichiers Luau, StyLua et Selene. Les trois matchs automatisés, les 142 scénarios ciblés et les 23 entraînements au clavier passent.

## Version 1.2.0 · 6 décembre 2026

### Déplacements et appuis

- Séquence Studio enregistrée en 17,2 s avec attente, marche, course, sprint, freinage, déplacement latéral, recul défensif et demi-tour. Le joueur a atteint 5,0 studs/s en marche, 12,4 en course et 25,8 en sprint, puis s’est arrêté. La première cadence observée était trop rapide. La version finale fait environ 1,6 foulée complète par seconde à 5,5 studs/s et 3,1 à 26 studs/s.
- Les mesures Luau couvrent 27 combinaisons à 30 et 120 Hz sur trois gabarits. À 30 Hz, le gabarit de référence a présenté un déplacement maximal par image du pied posé de 0,018 stud en marche, 0,055 en course et 0,070 en sprint. Le pic sur un freinage suivi d’un demi-tour a atteint 0,157 stud tous gabarits confondus. La marche et les déplacements défensifs gardent un pied au sol.
- Match rapide lancé par l’interface de la version locale 1.2.0 avec 22 joueurs et trois arbitres. Vesper Rive et Forge d’Onyx ont joué jusqu’à 96:00 (0–2). Sprint et changement de direction au clavier, pause, reprise après un but, mi-temps et retour au menu vérifiés. Aucune erreur des scripts de jeu. L’échantillon local de 361 images a donné une médiane de 16,8 ms et un 95e centile de 17,8 ms.

### Gestes, expressions et sons

- Dans la séquence dirigée en Studio, le serveur a relevé les touches de dribble, le départ de la passe et sa réception par le joueur visé, un tir et deux prises de balle sur tacle, une debout et l’autre glissée. La séquence suit les contacts de la simulation et son enregistrement contient l’audio. Le client a joué les sons des deux pieds, du dribble, de la réception, de la passe, du tir et du tacle.
- Les contrôles ciblés valident le départ de la passe au moment de contact annoncé, le côté du pied à la réception, le tacle manqué sans faute à distance et la récupération après un tacle réussi. Les tacles debout et glissés résolvent le contact après quatre et sept pas serveur respectivement.
- Le test Luau des visages a couvert 2 400 images, les clignements, les changements de regard et les transitions d’expression. Les tests audio ont vérifié le son unique de la reprise, la réception, l’atténuation selon la distance et la coupure des pas pendant la pause.

### Régressions

- Les 58 fichiers Luau compilent. StyLua et Selene passent. Trois matchs complets, 142 scénarios ciblés et les 23 entraînements au clavier et avec des commandes analogiques simulées ont été exécutés. Un banc tactique supplémentaire a terminé 18 matchs répartis sur les trois niveaux.

## Version 1.1.0 · 6 décembre 2026

### Modèle et animations dans Roblox Studio

- Maël Arven, n° 27 de Forge d’Onyx, photographié de face, de profil et de dos au Stade du Méridien. Les premières vues ont révélé un torse rectangulaire, des genoux trop pliés au repos et des coiffures trop brillantes. Les vues finales montrent le torse resserré à la taille, les raccords du vêtement, les nouveaux crampons et le visage retouché.
- Enregistrement Studio de 12,4 s avec repos, course, changement de direction, geste de dribble, frappe et expression de satisfaction. Sur 1 303 échantillons de la pose de référence, l’écart maximal aux centres des coudes et des genoux est resté inférieur à 0,00001 stud. Les 88 soudures du modèle de référence, dont les cheveux, ont conservé leurs positions relatives à la même précision. Ces mesures testent les raccords et ne constituent pas une mesure de toutes les intersections possibles.
- Match rapide lancé depuis l’accueil et capturé à la caméra normale. Vesper Rive contre Forge d’Onyx a atteint la mi-temps puis le coup de sifflet final à 93:00 (0–0). Retour au menu vérifié. Les deux gardiens portent leurs gants et les trois arbitres utilisent la silhouette commune avec leurs accessoires. Le premier lancement de carrière a révélé une référence de vitesse manquante pour les arbitres. Après correction, le redémarrage, la course, le changement de direction et le retour au menu ont fonctionné. Les journaux du client et du serveur étaient sans erreur sur les nouveaux essais.

### Carrière joueur et sauvegarde

- La version de test avec stockage local sur disque a rechargé une copie du profil de la v1.0.0. Après arrêt et relance de Play, le menu a retrouvé la deuxième journée, le n° 27 gaucher, les boucles blondes, le teint mat, les 172 XP et le point investi en vitesse. La coupe et le teint ont été changés dans l’aperçu puis annulés. Le modèle du joueur en match reprend les dimensions, le teint, le numéro et le pied de l’aperçu. Le fichier du profil d’origine a été conservé.
- Durant le test au clavier en carrière, le joueur a parcouru 34 studs en sprintant et en changeant de direction. Sur 357 images locales avec 22 joueurs, la médiane mesurée est de 16,7 ms et le 95e centile de 19,3 ms. Cette mesure décrit une session Studio sur le PC de test. L’enregistrement DataStore d’une expérience publiée reste à vérifier.

### Tests automatisés

- StyLua, Selene et compilation Luau. Trois matchs complets, 139 scénarios de jeu ciblés et les 23 exercices d’académie au clavier. Contrôles de six coiffures générées, cinq expressions, stabilité de l’apparence de carrière et soudures des accessoires d’arbitrage.

## Version 1.0.0 · 6 décembre 2026

### Carrière joueur dans Roblox Studio

- Création de Maël Arven à Forge d’Onyx, avant-centre gaucher, numéro 27, teint mat et boucles blondes. Les boutons de création ont été utilisés depuis le menu. Le nom et le numéro ont été saisis dans les champs par l’outil Studio. L’aperçu et le modèle en match ont affiché le même dossard, la même coiffure et la même tenue.
- Premier match de la saison contre Marée Boréale, joué du coup d’envoi à la fin sur la durée courte. Le clavier et des commandes simulées ont transmis les intentions normales de déplacement et d’action. Le contrôle est resté sur le n° 27, y compris à la mi-temps et après les tentatives de changement de joueur. Les coéquipiers ont pris les remises qui leur étaient attribuées. Pause et reprise vérifiées.
- Score **0–0**. Deux tirs, quatre passes réussies, deux tacles et 95 minutes au compteur. L’objectif de tenter un tir était atteint. Le jeu a crédité **172 XP**, une note de **6,7/10** et un point de capacité, investi en vitesse depuis le parcours.
- Après arrêt de Play et redémarrage du stockage local de test, une nouvelle session a restauré l’identité complète, les 172 XP, le niveau 2, le point de vitesse dépensé et la deuxième journée. La rencontre suivante s’est ouverte face à Aube Solaire avec le même avatar. Le service DataStore d’une expérience publiée et le filtrage Roblox en ligne restent à vérifier.

### Raccords, ballon et fluidité

- Les contrôles géométriques ont couvert 726 poses d’aperçu et 429 poses de match. Les raccords ont été contrôlés aux épaules, hanches, genoux et poignets en course, dans les virages et sur dix gestes. La première capture a montré un numéro absent de l’aperçu. Le marquage frontal a été converti en géométrie, puis sa lecture corrigée et revérifiée dans l’éditeur et sur le terrain.
- La sphère de jeu garde un diamètre de 0,52 stud. Le contrôle numérique place les sommets des panneaux dans le rayon de jeu. Le gros plan Studio en match a permis de revoir la coque et les panneaux au niveau des pieds. Le premier match a enregistré des dribbles, des passes, des tirs, quatre rebonds, deux déviations et des rotations du ballon en déplacement.
- Sur la deuxième rencontre avec 22 joueurs, l’échantillon local de 1 458 images de jeu a donné une médiane de 6,4 ms et un 95e centile de 8,5 ms à 1 990 × 1 153. Les deux consoles Studio étaient sans erreur.
- Trois matchs complets, 139 scénarios ciblés, les 23 exercices d’académie au clavier et les tests de progression, de rechargement et de changement de saison ont été exécutés.

## Version 0.9.0 · 6 décembre 2026

### Accueil, personnages et audio

- La page 2 du catalogue et les deux captures jointes ont guidé la colonne de navigation, la typographie condensée et la place du personnage. Le premier rendu Studio était trop sombre. Le crépuscule a été avancé et le premier projecteur abaissé pour garder la pelouse, le personnage et les sources de lumière dans le cadre. Le décor et le ballon sont rendus dans Roblox.
- La capture de contrôle a montré une bande de maillot cachée par le volume du torse. Le marquage frontal a été déplacé sur un support qui suit le maillot, avec un numéro recentré. La capture finale confirme que le numéro et les motifs sont lisibles sur la tenue de l’accueil.
- Le survol a atteint une échelle de 1,04 sans déplacer la ligne adjacente. La souris, le clavier et une commande d’épaule simulée ont été vérifiés. Les statistiques restent accessibles depuis Entraînement. Carrière joueur et Multijoueur sont signalés comme à venir.
- Dans Studio, la musique et la foule ont chargé et démarré à l’accueil. Les coupures des trois volumes ont été vérifiées séparément. La musique a cessé pendant le match puis a repris au retour, et le son de retour a été déclenché. Les préférences reprennent l’ancien niveau des signaux lorsque les nouveaux champs sont absents.

### Match rapide complet dans Studio

- Version locale 0.9.0, Vesper Rive contre Forge d’Onyx, niveau Initiation, durée réglée sur une minute réelle. La première mise en jeu a été jouée au clavier. Les commandes de déplacement et les intentions de test ont emprunté le protocole normal. Les deux périodes et le temps additionnel ont été joués jusqu’au score final de 0–2.
- Course, sprint, changements de direction, conduite, passes, tirs, déviations, rebonds, sorties de but et coups d’envoi observés. Le test a enregistré cinq tirs, six rebonds, deux déviations et deux arrêts. Les sons de frappe, de passe, d’appui, de sifflet et de but ont été déclenchés. La pause, la reprise, le ralenti et le retour à l’accueil ont été contrôlés. Les consoles client et serveur du jeu étaient sans erreur.
- Les vues R086, R088 et R122 des pages 18 à 20 du PDF ont servi à contrôler le cadrage Télévision, le score, le radar et les proportions. Le ballon mesure 0,52 stud de diamètre, pour un joueur d’environ 4 studs. Le cadrage montre les deux lignes de touche et les tenues restent identifiables pendant le jeu.
- Sur un second passage avec 22 joueurs dans le viewport Studio de 1 990 × 1 153, 442 images de jeu ont été échantillonnées. Le temps par image médian était de 16,5 ms et le 95e centile de 19,6 ms. Ces mesures décrivent cette machine et ce passage.

### Animation et régressions

- Les essais de pose ont vérifié les extrémités articulées sur 601 phases, l’alternance sur 37 appuis et dix gestes. Les gestes de frappe mettent à jour le ballon au contact serveur, après trois à cinq pas à 60 Hz. Les scénarios ciblés vérifient le maintien du ballon avant le contact, l’annulation du geste interrompu, les remises en jeu et les tirs au but.
- Compilation de 46 fichiers Luau, StyLua, Selene, trois matchs complets, 123 scénarios ciblés et les 23 exercices avec commandes directionnelles et clavier validés. Sur six matchs par difficulté, Élite marque le plus sur cet échantillon. Le nombre de tirs en jeu ouvert varie avec les nouvelles trajectoires et le nouveau moment de contact.

## Version 0.8.0 · 6 décembre 2026

### Accueil et équipe dans Roblox Studio

- La page 2 du catalogue a servi à placer la colonne à gauche, le contexte du match au centre et le joueur à droite. Après la première capture Studio, la colonne a été rapprochée du bord, les options remontées et la caméra réorientée pour cadrer le joueur et le ballon jusqu’au sol. La pelouse, la tribune, les cages et le joueur ressortent du rendu 3D Roblox.
- La référence de composition de la page 4 a guidé le terrain en perspective, le banc sous les titulaires et la fiche de droite. L’échange du remplaçant n° 13 avec un titulaire a été sauvegardé puis restauré. Les cinq formations ont été contrôlées pour éviter le chevauchement des onze cartes.
- La souris a permis de sélectionner les sections, modifier l’équipe et lancer un match. Les flèches et Entrée ont ouvert la carrière dans la construction locale.

### Gameplay et interface de match

- Les références R086 et R088 en page 18, et R122 en page 20 ont servi au cadrage Télévision, à la lisibilité des équipes et à la position du score et du radar. La capture Studio en cours de jeu montre les deux lignes de touche au milieu du terrain. Le repère du joueur sélectionné a été agrandi.
- Mise en jeu avec la touche de passe, déplacement, pause et reprise contrôlés dans Studio. Le match de carrière a atteint la fin avec un score de 0–0. Le retour depuis l’écran de résultat a ouvert le calendrier de la carrière.
- Trois matchs complets, 112 scénarios ciblés et les 23 exercices au clavier repassent dans le banc Luau. Les tests de commandes analogiques utilisent des entrées simulées.

### Première carrière manager et reconnexion

- Création de la carrière depuis l’accueil, première journée simulée, deuxième jouée, puis arrêt de Studio et redémarrage du service de stockage de test. La nouvelle session a restauré les deux scores, le classement, le titulaire modifié et le réglage de durée. Les quatre rencontres restantes ont été simulées. L’action **Saison suivante** a ouvert un nouveau calendrier.
- Les tests de carrière contrôlent les douze rencontres du championnat, le classement, le rejet des scores incohérents et des doubles validations, et la reprise de la saison. Le stockage utilisé pour la reconnexion était la copie locale sur disque.

## Version 0.7.0 · 6 décembre 2026

### Sauvegarde des réglages et de l’équipe

- Dans Studio, les écrans du jeu ont enregistré une caméra tactique haute et éloignée, le volume réduit, le clavier AZERTY et la protection sur **J**. L’entraîneur visuel et les ralentis ont été désactivés. Le raccourci manette a été envoyé par le même protocole de sauvegarde avec une entrée simulée.
- Le match rapide a enregistré Marée Boréale contre Forge d’Onyx, les tenues 02, la difficulté Élite, deux minutes et le format Coupe. Les choix collectifs étaient 4-4-2, largeur large, bloc bas, pressing intense et mentalité offensive. Le n° 14 de Marée Boréale et le n° 13 de Vesper Rive ont été titularisés avec la consigne « Rester en place ».
- Un test serveur a conservé une médaille de l’ancien profil et les métadonnées du stockage. Il a fusionné deux écritures provenant de sessions distinctes sur deux clubs, écrit les changements au départ et refusé toute écriture après un échec de lecture.

### Reconnexion et reprise du match

- Après arrêt de Play et redémarrage du service local de test, une nouvelle session a restauré les réglages, les raccourcis et les deux compositions depuis le fichier. Les valeurs ont été vérifiées dans les menus Paramètres, Commandes, Équipe et Configurer.
- Un match lancé depuis la configuration restaurée a utilisé les clubs et tenues attendus. La mise en jeu, la pause, la reprise et le retour au menu ont été vérifiés. Aucune erreur client ou serveur du jeu dans les consoles de l’essai.
- Le stockage de test sur disque a été utilisé dans une place Studio locale. La construction publiée devra encore être vérifiée avec le service DataStore Roblox. [Documentation Roblox DataStore](https://create.roblox.com/docs/cloud-services/data-stores)
- Compilation Luau, StyLua, Selene, trois matchs complets, 112 scénarios ciblés et les 23 exercices au clavier validés.

## Version 0.6.0 · 6 décembre 2026

### Comparaison visuelle des captures

La composition a été confrontée à la capture FC 27 jointe et à l’écran « Kick Off » fourni précédemment. La capture Studio a été contrôlée à 710 × 675. Les positions sont rapportées à la hauteur de chaque image afin de tenir compte des formats différents.

| Repère | PLEIN AXE v0.5.0 | PLEIN AXE v0.6.0 |
|---|---:|---:|
| Centre du nom du jeu | 30 % | 7 % |
| Centre de la première option | 39 % | 20 % |
| Centre du titre du match rapide | 54 % | 22 % |

Après la première capture v0.6.0, le titre a été remonté, la colonne légèrement décalée et le cadrage d’Ismaël Dorviel resserré autour d’une silhouette plus droite. Sa hauteur à l’écran est passée d’environ 65 % à 60 %. Le fond, les tenues, le joueur et les couleurs gardent l’identité de PLEIN AXE.

### Interactions et parcours

- Survol mesuré dans Studio à 1,00 puis 1,04, avec un retour à 1,00. L’interpolation est réglée à 150 ms. Le bord gauche du texte, la zone de clic et la position de la ligne suivante restent fixes. La pression donne un éclair de couleur. Le clavier et les boutons de manette simulés produisent le même état de focus.
- Le joueur est une copie locale du modèle original. La pose change au repos pendant que le modèle du terrain conserve sa position. La tenue sélectionnée change sur le joueur d’accueil. Le panorama bouge pendant la navigation. L’essai du mode mouvement réduit confirme que le fond et la pose restent statiques et que le voile change immédiatement.
- Les six entrées ouvrent leurs écrans. **Les premiers appuis** a été lancé au clavier depuis l’accueil. Le match rapide d’une minute a utilisé la tenue choisie, atteint le résultat, puis rendu le menu et son joueur animé. Les essais sur manette physique et tactile restent à faire.
- Les 112 vérifications ciblées et les 23 entraînements passent en Luau autonome. La console Studio reproduit l’avertissement historique sur l’identifiant `203785492`.

## Version 0.5.0 · 6 décembre 2026

### Navigation de l’accueil dans Roblox Studio

- Les six sections s’ouvrent à la souris. L’illustration embarquée s’affiche en panoramique. Le parcours au clavier a lancé **Les premiers appuis** à partir de la colonne latérale, puis le retour a réaffiché **Entraînement**.
- Les boutons d’épaule simulés dans Studio parcourent la colonne. Depuis **Commandes**, le défilement reprend à partir de **Paramètres**. Une saisie rejetée pendant la réaffectation conserve l’écran ouvert. La touche de passe a ensuite été changée de **E** à **J** et le focus est revenu sur la ligne de passe.
- Une succession rapide de changements laisse un seul écran visible. Les panneaux reviennent à leur position de repos et le fondu se masque. Un test du fond dans Studio vérifie que la réduction des mouvements applique l’état final et annule les interpolations en cours.
- La manette physique et le tactile restent à essayer sur leurs appareils.

### Configuration et lancement

- La configuration permet de choisir Marée Boréale, sa deuxième tenue, Élite et une minute. L’accueil reprend l’affiche et les réglages. Le serveur reçoit le club et la tenue choisis au lancement direct.
- Le match rapide a été lancé, engagé au clavier et joué jusqu’au résultat. Après **Retour au menu**, l’accueil reprend les choix de la session.
- StyLua, Selene et la compilation Luau passent. Les 112 vérifications ciblées et les 23 entraînements du banc d’essai terminent en Luau autonome. La console Studio reproduit l’avertissement historique sur l’identifiant `203785492`.

## Version 0.4.2 · 6 décembre 2026

### Les 23 exercices jusqu’au résultat

Deux séries ont exécuté les 23 exercices dans le moteur Roblox Studio, avec sélection, déplacement et gestes pilotés par script. Les modules serveur, les instances et le ballon sont ceux du jeu. Le pilote applique des intentions de déplacement et appelle `Match:action`. La simulation décide seule des réceptions, des buts, des fautes et du résultat. Chaque résultat a été suivi d’une relance avec progression à zéro et record conservé, puis d’un retour hors exercice.

| Exercice | Objectif atteint | Directions clavier, clubs 1–2 | Visée analogique, clubs 3–4 |
|---|---:|---|---|
| Les premiers appuis | 4/4 | Or | Or |
| Accélérer et tourner | 4/4 | Or | Or |
| Conduite rapprochée | 4/4 | Or | Or |
| Slalom avec ballon | 5/5 | Argent | Argent |
| Protection de balle | 3/3 s | Or | Or |
| Passes courtes | 3/3 | Or | Or |
| Dans la course | 2/2 | Or | Or |
| Renversement de jeu | 2/2 | Or | Or |
| Centre dans la surface | 2/2 | Or | Or |
| Dosage du tir | 2/2 | Or | Or |
| Tir placé | 2/2 | Or | Or |
| Au-dessus du gardien | 1/1 | Or | Or |
| Face au gardien | 2/2 | Or | Or |
| Tacle debout | 2/2 | Or | Or |
| Tacle glissé | 2/2 | Or | Or |
| Défense rapprochée | 3/3 s | Or | Or |
| Couper la ligne de passe | 2/2 | Or | Or |
| Trouver le bon joueur | 3/3 | Or | Or |
| Coup franc direct | 1/1 | Argent | Or |
| Corner travaillé | 1/1 | Or | Or |
| Penalty | 2/2 | Or | Or |
| Touche à un partenaire | 2/2 | Or | Or |
| Relance sur six mètres | 2/2 | Or | Or |

Les huit séries en Luau autonome couvrent les quatre clubs, avec les deux types de commande pour chaque club. Les 184 parcours se terminent avec une médaille, une relance et un retour au centre.

```powershell
pwsh -NoProfile -File tests/match-smoke.ps1 -Academy
pwsh -NoProfile -File tests/match-smoke.ps1 -Academy -Keyboard -AcademyClub 3 -AcademySeed 4317
pwsh -NoProfile -File tests/match-smoke.ps1 -Academy -Drill penalty -Keyboard
```

### Correctifs et contrôles ciblés

- Dans le slalom, toucher un plot du portique compte comme faute et le passage exige que le joueur et le ballon passent entre les plots. Un ballon détaché déclenche une consigne de récupération. S’il reste loin et s’immobilise, l’exercice repart du dernier portique validé.
- Le changement de joueur vers le repère exige une direction. Le temps limite s’applique aussi lorsqu’une remise en jeu attend encore le signal.
- Le penalty et le face-à-face indiquent la visée en diagonale au clavier. Les deux angles sont matérialisés avec le gardien. La passe en profondeur explique comment poursuivre la course après le changement de joueur. La touche conseille un appui bref.
- Sur un cadrage de 740 × 360, 18 projections dans Studio vérifient que le ballon et le repère restent entre le bandeau et les commandes du bas sur les six exercices de passe ou de finition essayés avec les trois caméras. Les essais sur appareil mobile physique restent à faire.
- En mode manette simulé dans Studio, le résultat sélectionne **Recommencer** et rend la sélection quand l’écran se ferme.
- Le penalty a aussi été lancé depuis **Entraînement**, réussi au clavier avec les deux frappes, puis quitté via **Retour au centre**. Un match rapide a ensuite été lancé et engagé. Les 112 contrôles ciblés passent dans Studio et en Luau autonome.
- Les trois matchs de contrôle et les 18 matchs du banc d’essai de l’IA se terminent en Luau autonome. StyLua, Selene et la compilation Luau passent. Studio reproduit l’avertissement historique sur l’identifiant `203785492`.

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
