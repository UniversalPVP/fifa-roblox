# Architecture

## Sources et instances

| Emplacement | Rôle |
|---|---|
| `src/shared` → `ReplicatedStorage.PleinAxe` | `Constants` configure le terrain et la simulation, `Config` décrit les clubs et formations, `FieldMath` rassemble les calculs du terrain |
| `src/server` → `ServerScriptService.PleinAxeServer` | `Match` gère les phases, les actions et les statistiques. `Rules` détecte les sorties, le hors-jeu et les reprises. `Ball` calcule le déplacement et les collisions. `Footballers` gère le mouvement et les états des joueurs. `FootballAI` calcule les comportements collectifs et les décisions des gardiens |
| `src/client` → `StarterPlayerScripts.PleinAxeClient` | `Input` convertit les commandes en intentions, `Camera` suit le ballon et le joueur sélectionné, `Interface` construit les menus et le HUD |
| `Workspace.PleinAxeArena` | `Arena` génère le Stade du Méridien, le modèle visible du ballon et les personnages. Le dossier `Spectators` regroupe le public optionnel et `Footballers` expose les joueurs par identifiant |

`default.project.json` décrit la synchronisation Rojo entre ces chemins. Il déclare les `RemoteEvent` `Command`, `State` et `Profile` sous `ReplicatedStorage.PleinAxe.Net`. Le projet conserve les instances inconnues dans les services hôtes. Le contenu visible du stade est construit pendant le jeu à partir de `Arena`. Une modification durable de ce contenu s’applique dans les sources, puis se vérifie dans Studio.

La construction de livraison passe par `rojo build`. Le script `scripts/sync-studio.luau` applique à une place locale, via MCP, les sources servies par l’API Rojo sur le port 34873. Il parcourt uniquement les trois conteneurs du projet et conserve les autres instances. Le plugin Rojo reste l’option pour la synchronisation continue.

## Simulation

Le terrain utilise X pour la longueur et Z pour la largeur. L’axe Y représente la hauteur. Le sol de référence vaut 0. Le terrain mesure 210 × 136 studs et la surface de réparation emploie les mêmes dimensions dans les tracés et la logique des fautes.

Le serveur intègre à pas fixe de 1/60 s et recalcule les décisions collectives de l’IA à environ 8 Hz. Les gardiens évaluent l’interception à chaque pas fixe. `Ball` conserve une position, une vitesse et une rotation indépendantes. La conduite transmet des impulsions successives. Le solveur segmente chaque pas à la première collision ou au premier franchissement et poursuit avec le temps restant lorsque le ballon demeure en jeu. La gravité et les frottements modifient la vitesse. L’effet oriente la trajectoire dans les airs, puis décroît au roulement et aux impacts.

`FootballAI` ferme l’angle du gardien depuis les montants et échantillonne la trajectoire du ballon. `Goalkeeper` prépare l’appui, fixe la direction et décrit le point de contact et le déplacement du gardien. Le serveur compare le ballon réel au geste en cours avant de le capter ou de le dévier. En cas de prise, le ballon suit les mains vers le buste. La distribution libère le ballon au cours du geste de lancer ou de frappe. Le rendu utilise le même point pour placer les gants ou le pied.

Le chronomètre compte les interruptions à l’intérieur d’une période et annonce la compensation à sa limite nominale. `Substitutions` réserve et applique les changements au premier arrêt de jeu autorisé, en conservant la place et le rôle du titulaire sorti. `Shootout` gère les tentatives de départage avec un score séparé. `Officials` pose l’arbitre et les assistants d’après l’état du match.

`Restarts` définit les phases de remise en jeu et leurs règles de placement. Le serveur immobilise le ballon, désigne le tireur et suspend la simulation de jeu jusqu’une frappe ou un lancer autorisé. `Academy` réutilise la simulation avec un effectif réduit, des objectifs espacés et un temps de référence par exercice. `Lineup` valide le onze et les consignes transmis par l’interface.

Les joueurs occupent des positions adaptées à leur poste, à la phase de jeu, à la position probable du ballon et au score en fin de match. Le premier défenseur presse. Lorsqu’un deuxième intervient, il coupe une ligne de passe. Les autres défenseurs se répartissent les menaces et peuvent conserver un marquage d’un calcul de l’IA au suivant.

En attaque, `FootballAI` prépare un soutien et des appels espacés en tenant compte de la ligne du hors-jeu et de l’espace derrière elle. Le porteur compare le temps d’arrivée du ballon, du receveur et des adversaires. Pour doser un centre ou un renversement, l’IA simule le départ sur un ballon de calcul et utilise la physique habituelle pour la passe réelle. Une récupération récente peut favoriser un départ rapide en contre-attaque. Le joueur humain envoie l’intention du footballeur choisi. Les autres poursuivent leur comportement tactique.

## Profil du joueur

`Preferences` définit les réglages et la configuration autorisés. Le serveur borne la fréquence des changements reçus via `Profile` et les associe au `UserId` de la connexion. Le profil est envoyé uniquement à son propriétaire. Les menus appliquent les réglages avant d’autoriser leur modification.

Dans une place publiée, `Profiles` charge les préférences et les records dans le DataStore existant `PleinAxeAcademy1`. Il regroupe les modifications, fusionne les records et les champs modifiés via `UpdateAsync`, et tente de terminer les écritures au départ du joueur et à la fermeture du serveur. Un échec de lecture suspend les écritures de préférences jusqu’au rétablissement du chargement. Les plans sont enregistrés par club. [Documentation Roblox DataStore](https://create.roblox.com/docs/cloud-services/data-stores)

`ManagerCareer` génère un calendrier aller-retour, calcule le classement et conserve les résultats des clubs pour chaque journée. Le serveur fixe l’adversaire et la composition au lancement. Seul un score pris au coup de sifflet final ou une simulation serveur valide une journée. Le profil conserve la carrière dans son propre champ et préserve la progression déjà enregistrée si deux serveurs tentent une mise à jour concurrente.

`PlayerCareer` réutilise le calendrier dans un champ de sauvegarde distinct. Le serveur valide l’identité et filtre le nom affiché. Il conserve le contrôle sur le même acteur et enregistre ses actions jusqu’à la fin du match. `PlayerCareerRules` définit les objectifs, l’expérience et les améliorations. Une rencontre abandonnée reste disponible dans le calendrier. [Filtrage du texte Roblox](https://create.roblox.com/docs/ui/text-filtering)

## Entrées et rendu

Le client convertit sa direction à l’écran en mouvement sur X/Z selon l’angle de caméra. Il transmet ses intentions et la durée de charge normalisée. L’état serveur sert au score, au chronomètre, aux statistiques, au radar, à la sélection et aux écrans de phase. La caméra suit le ballon répliqué et le joueur sélectionné avec anticipation et lissage.

Les modèles 3D suivent les poses calculées côté serveur. Le squelette `FootballerSkeleton` relie le torse, le cou et les membres par treize articulations Roblox `Motor6D`. Il applique les repères calculés et fléchit les raccords pondérés entre deux os. Le ralenti capture l’historique des repères, réapplique la flexion sur les clones locaux et restaure les joueurs à la fin de la séquence. Les paramètres et rebonds physiques restent sous l’autorité du serveur.

`CharacterMesh` transforme les profils de `FootballerKit` et de `FootballerFaceGeometry` en maillages triangulés. Il génère une texture tissée par couleur et conserve les géométries partagées dans un cache créé pour la durée de la session. La génération se fait en série pour limiter la mémoire temporaire côté client. Les contenus opaques du serveur se répliquent et sont réutilisés par l’aperçu de carrière. Le réglage Roblox des API Mesh / Image contrôle la disponibilité des maillages détaillés dans une expérience publiée.

`AthletePose` résout les angles des bras et des jambes à partir des cibles d’appui. `FootballerModel` fournit les mêmes proportions, tenues et raccords articulés au match et à l’aperçu de création. La taille et la carrure proviennent de l’identité existante et du poste. Les poses sont calculées dans un gabarit commun, puis mises à l’échelle autour du sol pour le rendu. Les cibles de contact s’appuient sur le ballon et les positions de la simulation. Les accessoires suivent l’articulation qui les porte. `FootballerFace` reconstruit l’apparence à partir du teint, de la coupe et de la couleur existants et met à jour l’expression lorsque le contexte de jeu change.

`FootballerLocomotion` règle la cadence à partir de la vitesse et conserve la position des pieds d’appui dans l’espace du terrain. Le bassin s’ajuste à leur portée. `FootballGesture` compose la préparation, le contact et l’accompagnement avec les appuis en cours. `FootballModel` habille la sphère dont le serveur calcule la rotation et les collisions. Le match résout les frappes et les tacles à un instant de contact défini à pas fixe. Le ballon publie le type et le point des contacts. Le client en déduit les sons, ainsi que l’intensité des pas à partir des appuis répliqués. `MatchFaces` anime les clignements, le regard et le passage d’une expression à l’autre sur le client.

En demi-tour après un freinage, le crampon conserve sa position et son orientation pendant la rotation du bassin. L’ajustement du bassin appartient au rendu. La simulation répond à l’entrée dans le sens opposé dès le pas suivant et fait progresser l’orientation même sur un demi-tour exact.

Une décision d’arbitrage datée partage le point du contact, les participants et la reprise avec le rendu. Le serveur fixe l’instant du sifflet et le moment de la remise en jeu. Les transformations posées le temps de la décision sont visuelles. Passer la présentation côté client rend la caméra habituelle et conserve les mêmes données de reprise. La ligne de hors-jeu est mémorisée à la libération de la passe. Un avantage perdu reprend au point de la faute initiale, comptée une seule fois.

`Restarts` conserve la position réglementaire du ballon et le tireur pendant la préparation. La trajectoire de récupération utilise le même objet visible, piloté pour le rendu. Les cibles des joueurs sont fixées avant que la reprise soit autorisée. Une demande `SkipPrep` valide fait avancer la préparation jusqu’à ces mêmes cibles après une courte transition. Le chrono compte chaque intervalle selon la phase qui l’a occupé. Il reste à vitesse réelle jusqu’au contact autorisé, puis accélère au pas suivant. Le temps de la simulation reste commun aux déplacements, à la physique et aux animations.

Les objectifs de caméra du menu sont définis dans `MenuClubCameras`. À la validation d’une rubrique, `MenuCameraTravel` relie la dernière pose affichée à la destination en passant par les ouvertures du pavillon. Un seul tween pilote la distance sur le trajet. `MenuScene` assure la présentation du groupe, le portrait et le transfert de caméra au match. Les fenêtres transparentes des fiches Équipe et Carrière joueur servent de repères de projection pour le même personnage 3D qui apparaît dans la pièce. `MenuClubCast` lit l’effectif courant ou l’identité de carrière et anime ces acteurs à proximité de la caméra.

`MenuIdle` alterne les gestes selon le rôle et la phase propre à chaque personnage. Il résout les appuis et les prises de main sur le squelette du jeu. `MenuKeepUps` calcule les trajectoires des chaussures et du ballon de présentation sur les mêmes instants de contact. `MenuClubCast` donne une horloge commune aux deux partenaires d’un échange. Les horloges de pose avancent quand les acteurs sont visibles. La réduction des animations repose le ballon et conserve une pose fixe.

Le serveur appelle `Match.new(arena, true)` au démarrage. Il prépare les 22 fiches et seulement les modèles H11, H08 et H04 empruntés par l’accueil. Les autres acteurs peuvent donc ne pas avoir de `visual` dans la phase `Menu`. `Match:start` reconstruit toujours les modèles des deux équipes d’après les options validées. Les textures de tissu de 128 × 128 répètent la maille périodique de 8 × 8.

L’interface est assemblée hors de `PlayerGui` par lots. `MenuScene` prend la caméra à l’accueil. Les intérieurs sont construits dans l’ordre du trajet, au plus un par image disponible, sauf si un changement de vue immédiat les exige. Le terrain charge les doubles de joueurs sur des images distinctes. `MenuVenue` construit le centre d’entraînement côté client et `MenuPlayer` y anime un double du footballeur tiré de l’équipe à domicile. Au départ du match, `MenuScene` retire le décor et restaure les réglages d’éclairage du match. `MenuTextOption` anime le libellé à l’intérieur de sa zone interactive fixe. `MenuNavigation` gère les cibles au clavier et à la manette.

`MenuPageMotion` met à jour les deux panneaux et le libellé du lieu après la mise à jour de la caméra. Le panneau sortant conserve temporairement son échelle dans un CanvasGroup inerte. La validation suivante reprend l’opacité affichée si le joueur revient sur ses pas. Le cliché de groupe et le portrait de présentation restent dégagés jusqu’au mouvement de cadrage final, sauf si l’utilisateur demande directement le contenu.

`MenuCameraTravel` calcule la durée de chaque trajet selon la distance, entre 0,27 et 1,10 s. Sur le terrain, le trajet contourne la boucle du coureur dans les deux sens. Le flou de la scène et l’ouverture temporaire du champ suivent le même échantillon de progression. Le passage par la galerie et le vestiaire peut enchaîner plusieurs trajets. La salle tactique attend la fin du mouvement avant de révéler le panneau et d’accepter ses commandes. Un changement de rubrique annule la demande de focus en attente.

`Interface:layoutMenu` limite le `CanvasGroup` de l’accueil à l’affiche de 416 × 364 unités et ménage six unités autour pour les contours du focus. La configuration dispose de sa propre grille de 976 × 424 unités, empilée sur les écrans verticaux. `TeamManagement:layout` réutilise les mêmes commandes en portrait et place les réglages collectifs en colonne à côté de la fiche. `MenuScene:layout` oriente le dégradé selon la position de la navigation et des aperçus. À l’entrée dans une salle, `MenuClubCast` prépare un modèle par mise à jour de pose en donnant priorité au joueur sélectionné. En mode de réduction des animations, il prépare le groupe immédiatement.

`MatchAudio` fond l’ambiance entre le centre et les tribunes. Une voix active à la fois joue les sons de navigation. Les réglages de musique, d’effets et d’ambiance sont ceux des préférences du profil.

Le rythme du onze contre onze est défini dans `Constants.Player` et appliqué aux titulaires et remplaçants. Les exercices gardent leur cadence de référence. `Rules.tackleContact` balaie la trajectoire du pied et compare le moment du contact avec les jambes et avec le ballon. Le sens de l’intervention, sa vitesse et la protection du porteur entrent dans la décision. Les feintes appliquent leur impulsion au contact tant que le joueur garde le ballon à portée.

`SetPieceHUD` projette un guide depuis le ballon. Le serveur fixe le début du cycle de timing et évalue la précision au moment où il accepte le tir. L’interface extrapole la phase reçue entre deux instantanés. `Replay` garde un historique local borné, restitue les transforms sur des copies et libère la vue lorsque la reprise devient disponible ou que le joueur passe le ralenti.

`MatchCommentary` lit les événements de la simulation, choisit une réplique dans ses variantes et limite les prises de parole concurrentes. `CrowdMotion` anime un sous-ensemble des spectateurs et des drapeaux côté client à cadence réduite. Les réactions audio et visuelles du public suivent le contexte du match.
