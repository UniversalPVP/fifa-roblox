-- Client. Open the career workshop before running. Run in compact and desktop layouts.
local page = game.Players.LocalPlayer.PlayerGui.PleinAxe.Menu.Ecran.Contenu.PlayerCareer
local editor = page.Atelier
local bar = page.Joueur.Cadrage
assert(editor.Visible and bar.Visible, "Ouvrir l’atelier")
local function bounds(a)
	local p, s = a.AbsolutePosition, a.AbsoluteSize
	return p.X, p.Y, p.X + s.X, p.Y + s.Y
end
local function separate(a, b)
	local x1, y1, x2, y2 = bounds(a)
	local u1, v1, u2, v2 = bounds(b)
	assert(x1 >= u2 or y1 >= v2 or x2 <= u1 or y2 <= v1, a.Name .. " touche " .. b.Name)
end
local function inside(a, b)
	local x1, y1, x2, y2 = bounds(a)
	local u1, v1, u2, v2 = bounds(b)
	assert(x1 >= u1 - 1 and y1 >= v1 - 1 and x2 <= u2 + 1 and y2 <= v2 + 1, a.Name .. " hors de " .. b.Name)
end
local keys = { bar.Gauche, bar.ZoomMoins, bar.Zoom, bar.ZoomPlus, bar.Droite, bar.Tenue, bar.Geste }
local checked = 0
assert(bar.BackgroundTransparency == 1 and bar.Optique.Visible, "Panneau opaque")
separate(page.Joueur.Apercu, bar)
inside(bar, page.Joueur)
for i, b in keys do
	inside(b, bar)
	assert(b.Selectable and b.Interactable and b.Visible and b.TextFits, b.Name .. " indisponible")
	assert(b:FindFirstChildOfClass("UICorner").CornerRadius.Offset >= 16, "Retour du style carré")
	for j = i + 1, #keys do
		separate(b, keys[j])
	end
	for _, img in b:GetChildren() do
		if img:IsA("ImageLabel") then
			assert(img.ImageContent.Object and img.IsLoaded, img.Name .. " manquant")
			inside(img, b)
			checked += 1
		end
	end
end
assert(checked == 8, "Vérifier les icônes de l’aperçu")
local chosen = 0
for i = 1, 12 do
	local tab = editor["Categorie" .. i]
	assert(tab.TextFits, "Intitulé tronqué")
	if tab:GetAttribute("MenuButtonSelected") then
		chosen += 1
	end
end
assert(chosen == 1, "Sélection de rubrique ambiguë")
if page.Relief.Visible then
	assert(page.Relief.TextFits and page.Relief.Selectable, "Accès au relief")
	assert(
		page.Titre.AbsolutePosition.X + page.Titre.TextBounds.X < page.Relief.AbsolutePosition.X,
		"Titre trop large"
	)
	separate(page.Relief, editor)
end
if editor.Size.Y.Offset >= 488 then
	inside(editor.Appliquer, editor)
	inside(editor.Annuler, editor)
end
if editor.Categorie10:GetAttribute("MenuButtonSelected") then
	for i = 1, 5 do
		local b = editor["Exemple" .. i]
		assert(
			b.Visible and b:FindFirstChildOfClass("ViewportFrame"):FindFirstChildOfClass("Model"),
			"Coupe absente"
		)
		separate(b, editor.Outil1)
		inside(b, editor)
	end
end
for i = 1, 5 do
	local row = editor.Reglages
	local title, value = row["Nom" .. i], row["Valeur" .. i]
	if not title.Visible then
		continue
	end
	assert(title.TextFits and value.TextFits, title.Text .. " tronqué")
	separate(row["Moins" .. i], row["Curseur" .. i])
	separate(row["Plus" .. i], row["Curseur" .. i])
end
return {
	viewport = tostring(workspace.CurrentCamera.ViewportSize),
	controls = #keys,
	icons = checked,
	pose = bar.Geste.Text,
	outfit = bar.Tenue.Text,
	framing = bar.Zoom.Text,
	category = editor.Reglages.Nom1.Text,
}
