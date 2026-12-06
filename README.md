# PLEIN AXE

Simulation de football 11 contre 11 pour Roblox. Vous dirigez tout un onze en passant d’un footballeur à l’autre depuis une caméra télévisée. L’ordinateur anime les autres joueurs. Le Stade du Méridien accueille quatre clubs fictifs, avec deux tenues par club.

## Jouer dans Studio

Ouvrir [`build/PleinAxe-v0.1.0.rbxl`](build/PleinAxe-v0.1.0.rbxl), appuyer sur **F5**, choisir les clubs et lancer **Jouer**. Le match rapide se joue face à l’ordinateur, en deux mi-temps. Il propose trois difficultés et des durées totales de 1, 2, 4 ou 6 minutes. Le mode **Entraînement** ouvre le même terrain face à l’ordinateur sans limite de temps.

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

## Développer

```powershell
rojo build -o build/PleinAxe-v0.1.0.rbxl
rojo serve default.project.json --port 34873
powershell -NoProfile -File tests/match-smoke.ps1
```

Les outils et leurs versions sont définis dans `rokit.toml`. Le compilateur Luau autonome sert aux tests. Les trois dossiers `src/shared`, `src/server` et `src/client` alimentent les conteneurs déclarés dans `default.project.json`. Le stade se construit au démarrage de la partie. Le plugin Rojo peut se connecter au port 34873. Pour synchroniser ponctuellement depuis MCP, exécuter [`scripts/sync-studio.luau`](scripts/sync-studio.luau) dans le DataModel `Edit` de la place locale.

- [Architecture](ARCHITECTURE.md)
- [Rapport de tests](TEST_REPORT.md)
- [Feuille de route](ROADMAP.md)
- [Registre des ressources](ASSET_LICENSES.md)

Cette version correspond au premier jalon jouable local. Le match en ligne à deux utilisateurs, la carrière, la progression persistante et les formats de coupe sont planifiés.
