# PLEIN AXE

Simulation de football 11 contre 11 pour Roblox. Vous dirigez tout un onze en passant d’un footballeur à l’autre depuis une caméra télévisée. L’ordinateur anime les autres joueurs. Le Stade du Méridien accueille quatre clubs fictifs, avec deux tenues par club.

## Jouer dans Studio

Depuis la racine du dépôt, exécuter `rojo build -o build/PleinAxe.rbxl`. Ouvrir `build/PleinAxe.rbxl` dans Roblox Studio, appuyer sur **F5**, choisir les clubs et lancer **Jouer**. Le match rapide se joue face à l’ordinateur, en deux mi-temps avec temps additionnel. Il propose trois difficultés et des durées de 1, 2, 4 ou 6 minutes pour le temps réglementaire. Le format **Coupe** départage les égalités en prolongation, puis aux tirs au but. Le mode **Entraînement** ouvre le même terrain face à l’ordinateur sans limite de temps.

| Action | Clavier et souris | Manette |
|---|---|---|
| Déplacer, orienter | ZQSD ou WASD, flèches | Stick gauche, visée au stick droit |
| Sprinter, protéger | Maj, Ctrl | Gâchette droite, gâchette gauche |
| Passe, profondeur, centre | E, R, F | X / Carré, Y / Triangle, A / Croix |
| Tir, tir placé, ballon piqué | Espace, X, C | B / Rond, LB + B / L1 + Rond, LB + A / L1 + Croix |
| Viser et frapper à la souris | Clic gauche pour tirer, clic droit pour passer | — |
| Tacle debout, tacle glissé | V, B | Clic stick gauche, clic stick droit |
| Changer de footballeur | Tab ou L | RB / R1 |
| Pressing, appel, sortie du gardien, feinte | H, G, T, Y | Croix directionnelle |
| Pause, reprise | P, ou Entrée sur l’écran de pause | Menu / Options |

Maintenir une commande de passe ou de tir pour doser la puissance. En mode tactile, utiliser le joystick et les pages d’actions. Les réglages couvrent la caméra, le zoom, l’assistance, la densité du public, les sons et la disposition du clavier. Le tableau tactique couvre cinq formations, la largeur, la profondeur, le pressing et la mentalité.

Dans **Pause → Remplacements**, choisir un titulaire et un remplaçant, puis confirmer. Le banc compte quatre joueurs de champ et un gardien. Les changements s’appliquent à l’arrêt de jeu suivant. En séance de tirs au but, viser avec la direction de déplacement ou le stick droit, puis utiliser une commande de tir. Lors des tentatives adverses, utiliser la direction latérale pour déplacer le gardien.

## Développer

```powershell
rojo build -o build/PleinAxe.rbxl
rojo serve default.project.json --port 34873
powershell -NoProfile -File tests/match-smoke.ps1
```

Les outils et leurs versions sont définis dans `rokit.toml`. Le compilateur Luau autonome sert aux tests. Les trois dossiers `src/shared`, `src/server` et `src/client` alimentent les conteneurs déclarés dans `default.project.json`. Le stade se construit au démarrage de la partie. Le plugin Rojo peut se connecter au port 34873. Pour synchroniser ponctuellement depuis MCP, exécuter [`scripts/sync-studio.luau`](scripts/sync-studio.luau) dans le DataModel `Edit` de la place locale.

- [Architecture](ARCHITECTURE.md)
- [Rapport de tests](TEST_REPORT.md)
- [Feuille de route](ROADMAP.md)
- [Registre des ressources](ASSET_LICENSES.md)

Cette version complète le match rapide local avec le banc, les arbitres et le format Coupe. Le match en ligne à deux utilisateurs, la carrière et la progression persistante restent planifiés.
