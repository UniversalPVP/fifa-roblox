# Reprendre le contrôle des portraits

Les scripts partent de la racine du dépôt. Le jeu est autonome une fois construit par Rojo. Les outils de revue utilisent en plus le répertoire privé de photographies, les résultats des analyses précédentes et les dépendances Python de l’atelier. Ne publier ni les fichiers de travail ni la page de comparaison privée.

## Rejouer les contrôles

1. Conserver le point de départ Git `520c97c`. `cohort272.py` relit les contrôles 2.71 et vérifie que le tirage initial n’a pas changé. Les 24 priorités incluent les quatre cas imposés et le témoin. Le tirage 271272 couvre 8 titulaires, 5 remplaçants, 4 réservistes, 4 jeunes et 3 joueurs hors des 26.
2. Le contenu de `build/QA269/Inventaire.json` fait foi pour le lien UID, photo, empreinte et affectations. Conserver les audits QA262 et QA263, les lectures et la version de `build/QA272/Peau` utilisée. `skin272.py` et `shapecheck272.py` dépendent des références locales. Ne jamais substituer le portrait d’un coéquipier à une image manquante.
3. Pour une reprise de la génération, exécuter `trace272.py --baseline-only` avant les mesures. Conserver les retouches de `retouches272.json`, les décisions finales de `finitions272.json` et les huit sculptures de tête du module. `review272.py` remplace la partie générée sous le marqueur. Un changement de famille nécessite un bloc groom complet et compatible, en particulier le triplet braids pour les longueurs libres. Vérifier la photo principale quand les photos datent de périodes différentes.
4. Relancer `trace272.py --compatibility --control "../FIFA prompte/PLEIN-AXE-271-controles.json"`. Le journal dans `build/QA272/Trace` compare les champs avant et après le chargement effectif des modules. Dans le bilan, les compteurs par champ concernent uniquement les conflits déjà identifiés en 2.71. Les autres modifications figurent dans `comparaison.csv`.
5. Pour contrôler le budget, exécuter `python scripts/portraits/bench272/full.py 4 3967 salon` puis `python scripts/portraits/bench272/compte.py salon`. Les fichiers temporaires appartiennent à `build/QA272/cheveux`. Les contrôles Luau hors Studio utilisent des substituts pour les types Roblox. Ils testent la géométrie, les indices et les UV. Ils ne mesurent pas les performances en match.

## Captures dans Studio

Construire séparément le jeu avec `default.project.json` et la galerie locale avec `build/QA269/Gallery.project.json`. La galerie ne doit jamais être publique. En mode Play client à 1 920 × 960, utiliser `tests/studio-portrait-batches.luau`, Neutral272 activé, SheetWorkers à 5. Fournir l’ordre des UID dans Pick260. Pour les gros plans, régler Close272 sur vrai, Columns260 à 1 et Rows260 à 3. Pour les effectifs, régler Close272 sur faux, Columns260 à 3 et Rows260 à 8. Attendre Active260 et l’affichage des textures avant chaque capture. Garder la correspondance entre le numéro de feuille et le rapport JSON. Vérifier les cinq angles, les fonds gris et l’ordre des identifiants. Refaire les prises dont la lumière diffère.

Le test en match utilise le jeu ordinaire. Contrôler les UID effectivement sélectionnés, puis exécuter `tests/studio-portrait-materials.luau` sans enregistrer de vidéo durant la mesure. Les vues rapprochées du stade emploient une caméra de contrôle client. Les vues en tenue sur fond uni et les rotations sont des poses de galerie. Toute modification d’un UID nécessite la reprise des captures qui le contiennent.

## Suivi et livraison

Pour les couleurs, vérifier dans `Trace/teintes.json` les dominantes de la base, de la teinte ajustée et des pointes. Les seuils de `trace272.py` signalent une couleur à examiner. La décision appartient à la lecture des photos du joueur, en particulier aux racines et aux tempes à l’ombre. Conserver les décolorations volontaires, les cheveux gris et le témoin. Enregistrer les valeurs retenues dans `finitions272.json`, puis relancer la génération. Seules les données des effectifs sont concernées.

Après capture, `teintes272.py` recherche les vues où le visage n’a pas fini de se charger et relève la médiane des couleurs au sommet du crâne sur quatre vues. Décoder les JPG avant de l’exécuter. Son CSV local permet de repérer une dominante sans attribuer automatiquement la couleur des pixels au joueur. Les 18 agrandissements supplémentaires de `selection_teintes.json` utilisent le même ordre dans `TeintesAvant` et `TeintesApres`, trois joueurs par planche et cinq vues par ligne sur fond gris. Pour filmer la rotation, activer `Turntable272` dans le banc de captures avec quatre colonnes et deux rangées, puis le désactiver pour les planches fixes.

Relancer `suivi272.py --verify-photos --measure` et `preuves272.py --close Final --count 3967`. Les captures de la galerie d’effectifs sont dans Avant et Apres. Les gros plans sont dans Reference et Final. Conserver les rapports antérieurs pour vérifier les régressions. Vérifier en priorité les photos incertaines, les régressions de silhouette et les fiches sans observation. Aucun classement automatique ne vaut une validation artistique.

Le script `livraison272.py` assemble un dossier neuf et son archive sans photos. Il vérifie la présence des médias avant de produire l’envoi complet. Les contrôles intermédiaires avec `--partial --name Essai` ne remplacent pas le dossier d’envoi.
