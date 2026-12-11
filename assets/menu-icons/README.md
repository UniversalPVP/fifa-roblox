# Pictogrammes du menu

Les SVG du sous-dossier `lucide/` proviennent du paquet [lucide-static 0.468.0](https://www.npmjs.com/package/lucide-static/v/0.468.0). Les notices [ISC](lucide/LICENSE) et [Feather MIT](lucide/LICENSE-FEATHER) accompagnent les fichiers. Les quatre variantes de souris réutilisent le contour Lucide, avec un détail distinct pour chaque commande.

Le terrain suit les principaux repères de la [loi 1 de l’IFAB](https://www.theifab.com/laws/latest/the-field-of-play/#field-markings). Les quatre emblèmes reprennent les formes de PLEIN AXE sur un cadre carré centré.

Pour refaire la texture et la planche de contrôle depuis les SVG, exécuter depuis la racine du dépôt sous Windows.

```powershell
npm.cmd install --prefix .tools/menu-icons --no-audit --no-fund --save-exact @resvg/resvg-js@2.6.2
node scripts/bake-menu-icons.mjs --preview
```

Le script écrit les données Luau dans `src/client/MenuIconData.luau`. L’option `--preview` produit une planche `contact.png` aux tailles 16, 21, 31 et 42 pixels, ainsi qu’un relevé des contours opaques dans `build/menu-icons-audit/`. Le menu affiche les glyphes à partir de la texture intégrée au place.
