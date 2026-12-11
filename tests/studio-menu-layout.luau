-- Run in the Client DataModel of a PLEIN AXE playtest, with the menu open.
-- Run once per Studio device or resolution. Ends on the quick match page.
local player = game:GetService("Players").LocalPlayer
local input = game:GetService("UserInputService")
local guiService = game:GetService("GuiService")
local virtual = assert(input:CreateVirtualInput(), "Entrées virtuelles indisponibles")
local menu = player.PlayerGui.PleinAxe.Menu
local base = menu.Ecran
local rail, pages = base.Navigation, base.Contenu
local viewport = workspace.CurrentCamera.ViewportSize
local tolerance = 1.05
local checks, issues = {}, {}
local section = "Menu"

local function check(condition: boolean, message: string)
	checks[section] = (checks[section] or 0) + 1
	if not condition then
		table.insert(issues, section .. " · " .. message)
	end
end

local function bottom(object: GuiObject): number
	return object.AbsolutePosition.Y + object.AbsoluteSize.Y
end

local function right(object: GuiObject): number
	return object.AbsolutePosition.X + object.AbsoluteSize.X
end

local function center(object: GuiObject): Vector2
	return object.AbsolutePosition + object.AbsoluteSize / 2
end

local function close(first: number, second: number): boolean
	return math.abs(first - second) <= tolerance
end

local function inside(object: GuiObject, parent: GuiObject)
	check(
		object.AbsolutePosition.X >= parent.AbsolutePosition.X - tolerance
			and object.AbsolutePosition.Y >= parent.AbsolutePosition.Y - tolerance
			and right(object) <= right(parent) + tolerance
			and bottom(object) <= bottom(parent) + tolerance,
		object.Name .. " dépasse de " .. parent.Name
	)
end

local function separated(first: GuiObject, second: GuiObject, axis: string)
	local gap = if axis == "X"
		then second.AbsolutePosition.X - right(first)
		else second.AbsolutePosition.Y - bottom(first)
	check(gap >= -tolerance, first.Name .. " chevauche " .. second.Name)
end

local function sameCenter(first: GuiObject, second: GuiObject, axis: string)
	local a, b = center(first), center(second)
	local difference = if axis == "X" then a.X - b.X else a.Y - b.Y
	check(
		math.abs(difference) <= tolerance,
		string.format("Axe %s de %s et %s décalé de %.2f px", axis, first.Name, second.Name, difference)
	)
end

local function fits(object: GuiObject)
	if object:IsA("TextLabel") or object:IsA("TextButton") then
		check(object.TextFits, "Texte hors de son cadre " .. object.Name)
	end
end

local function iconFor(parent: GuiObject): ImageLabel?
	for _, child in parent:GetChildren() do
		if child:IsA("ImageLabel") and child:GetAttribute("PleinAxeIcon") and child.Visible then
			return child
		end
	end
	return nil
end

local function action(button: GuiObject)
	inside(button, menu)
	local icon = iconFor(button)
	if icon then
		inside(icon, button)
		sameCenter(icon, button, "Y")
	end
	local caption = button:FindFirstChild("Libelle")
	if caption then
		inside(caption, button)
		sameCenter(caption, button, "Y")
		if icon then
			separated(icon, caption, "X")
		end
		fits(caption)
	else
		fits(button)
	end
end

local function open(button: GuiButton, page: GuiObject)
	if input.TouchEnabled then
		-- VirtualInput does not synthesize touch. Set focus and confirm with the keyboard on mobile presets.
		virtual:SendKey(true, Enum.KeyCode.Left, false)
		task.wait(0.03)
		virtual:SendKey(false, Enum.KeyCode.Left, false)
		task.wait(0.04)
		guiService.SelectedObject = button
		task.wait(0.05)
		virtual:SendKey(true, Enum.KeyCode.Return, false)
		task.wait(0.03)
		virtual:SendKey(false, Enum.KeyCode.Return, false)
	else
		local inset = guiService:GetGuiInset()
		local position = center(button) + inset
		virtual:SendMousePosition(position)
		task.wait()
		virtual:SendMouseButton(position, Enum.UserInputType.MouseButton1, true, 0)
		task.wait()
		virtual:SendMouseButton(position, Enum.UserInputType.MouseButton1, false, 0)
	end
	task.wait(0.30)
	check(page.Visible, "Ouverture de " .. page.Name)
end

local function usePage(page: GuiObject)
	section = page.Name
	check(page.Visible, "Page invisible")
	inside(pages, menu)
	if viewport.X >= viewport.Y and page ~= pages.Match then
		separated(pages, rail, "X")
	end
end

assert(menu.Visible, "Démarrer sur le menu de PLEIN AXE")
open(rail.Match, pages.Match)
local masthead, footer = base.Entete, base.Pied
inside(masthead, menu)
inside(footer, menu)
inside(masthead.Embleme, masthead)
inside(masthead.Marque, masthead)
sameCenter(masthead.Embleme, masthead.Marque, "Y")
separated(masthead.Embleme, masthead.Marque, "X")
local brandIcon = iconFor(masthead.Embleme)
if brandIcon then
	sameCenter(brandIcon, masthead.Embleme, "X")
	sameCenter(brandIcon, masthead.Embleme, "Y")
end
fits(masthead.Marque)
fits(masthead.Lieu)
separated(masthead.Marque, masthead.Lieu, "X")
if viewport.X >= viewport.Y then
	separated(footer.NavigationClavier, footer.Etat, "X")
else
	separated(footer.Profil, footer.NavigationClavier, "Y")
end
local navRows = {}
for _, row in rail:GetChildren() do
	if row:IsA("GuiButton") or row.Name:match("^Indisponible") then
		table.insert(navRows, row)
	end
end
table.sort(navRows, function(a, b)
	return a.AbsolutePosition.Y < b.AbsolutePosition.Y
end)
check(#navRows == 7, "La colonne doit comporter sept entrées")
local firstIcon = iconFor(navRows[1])
local pitch = navRows[2].AbsolutePosition.Y - navRows[1].AbsolutePosition.Y
for index, row in navRows do
	inside(row, menu)
	local icon, caption = iconFor(row), row:FindFirstChild("Libelle")
	if icon then
		inside(icon, row)
		sameCenter(icon, row, "Y")
		check(firstIcon ~= nil and close(center(icon).X, center(firstIcon).X), "Axe d’icône dans " .. row.Name)
		if caption then
			sameCenter(icon, caption, "Y")
			separated(icon, caption, "X")
			fits(caption)
		end
	end
	if index > 1 then
		separated(navRows[index - 1], row, "Y")
		check(
			close(row.AbsolutePosition.Y - navRows[index - 1].AbsolutePosition.Y, pitch),
			"Pas vertical irrégulier dans " .. row.Name
		)
	end
end
separated(navRows[#navRows], footer, "Y")

local fixture = pages.Match.AvantMatch
usePage(pages.Match)
inside(fixture, menu)
separated(fixture, footer, "Y")
if viewport.X >= viewport.Y then
	separated(fixture, rail, "X")
end
local home, away = fixture.ClubDomicile, fixture.ClubVisiteur
fits(home)
fits(away)
check(close(home.AbsolutePosition.X, away.AbsolutePosition.X), "Les deux clubs ne partagent pas le même axe")
for index, name in { home, away } do
	local badge = fixture["Blason" .. index]
	local role = fixture[name.Name .. "Role"]
	separated(badge, name, "X")
	sameCenter(badge.Signe, badge, "X")
	sameCenter(badge.Signe, badge, "Y")
	check(close(role.AbsolutePosition.X, name.AbsolutePosition.X), "Le statut du club et le nom sont décalés")
	fits(role)
end
if viewport.X > viewport.Y then
	check(fixture.AbsoluteSize.X < viewport.X * 0.34, "Affiche trop large")
end
for i = 1, 3 do
	fits(fixture["Titre" .. i])
	fits(fixture["Valeur" .. i])
end
fits(fixture.FormatEquipe)
fits(fixture.Affiche)
separated(fixture.Affiche, fixture.FormatEquipe, "X")
action(fixture.Jouer)
action(fixture.Configurer)
sameCenter(fixture.Jouer, fixture.Configurer, "Y")
separated(fixture.Jouer, fixture.Configurer, "X")
inside(fixture.Jouer, fixture)
inside(fixture.Configurer, fixture)
inside(fixture.Configurer, pages)
inside(fixture.Jouer, pages)

open(fixture.Configurer, pages.MatchSetup)
usePage(pages.MatchSetup)
local setup = pages.MatchSetup.Configuration
inside(setup, menu)
fits(setup.Intitule)
separated(setup.Intitule, setup.Retour, "X")
action(setup.Retour)
action(setup.Jouer)
for _, slot in { setup.HomeClub, setup.AwayClub } do
	fits(slot.Nom)
	separated(slot.Nom, slot.Suivant, "X")
end
inside(setup.HomeClub, setup)
inside(setup.AwayClub, setup)
if close(setup.HomeClub.AbsolutePosition.X, setup.AwayClub.AbsolutePosition.X) then
	separated(setup.HomeClub, setup.AwayClub, "Y")
else
	sameCenter(setup.HomeClub, setup.AwayClub, "Y")
	separated(setup.HomeClub, setup.AwayClub, "X")
end
separated(setup.IconePitch, setup.Stade, "X")
sameCenter(setup.IconePitch, setup.Stade, "Y")
for _, key in { "Difficulte", "Duree" } do
	local previous, value, following = setup[key .. "Previous"], setup[key .. "Value"], setup[key .. "Next"]
	action(previous)
	action(following)
	sameCenter(value, previous, "Y")
	sameCenter(value, following, "Y")
	separated(previous, value, "X")
	separated(value, following, "X")
	check(
		close(center(value).X, (center(previous).X + center(following).X) / 2),
		"Valeur décentrée entre ses chevrons " .. key
	)
end

for _, spec in
	{
		{ "Career", "CarriereManager", "Titre" },
		{ "PlayerCareer", nil, "Titre" },
		{ "Tactics", "Composition", "Club" },
		{ "Academy", nil, "Titre" },
	}
do
	local page = pages[spec[1]]
	open(rail[spec[1]], page)
	usePage(page)
	local parent = if spec[2] then page[spec[2]] else page
	local title = parent[spec[3]]
	inside(title, menu)
	fits(title)
	if page == pages.Tactics then
		for _, part in { page.Composition, page.Banc, page.Profil, page.TactiqueCollective } do
			inside(part, pages)
		end
		local stacked = viewport.X < viewport.Y
		separated(page.Composition, page.Banc, "Y")
		separated(if stacked then page.Banc else page.Composition, page.Profil, if stacked then "Y" else "X")
		separated(page.Profil, page.TactiqueCollective, if stacked then "X" else "Y")
	end
end

local academy = pages.Academy
local academyTop = { academy.TutorielGuide, academy.FreeArena, academy.Stats }
for index, item in academyTop do
	action(item)
	if index > 1 then
		sameCenter(academyTop[index - 1], item, "Y")
		separated(academyTop[index - 1], item, "X")
	end
end
if close(academy.Titre.AbsolutePosition.Y, academyTop[1].AbsolutePosition.Y) then
	separated(academy.Titre, academyTop[1], "X")
end
for _, name in { "Disciplines", "Exercices", "Fiche" } do
	local panel = academy:FindFirstChild(name, true)
	if panel and panel.Parent == academy then
		inside(panel, menu)
		separated(academyTop[1], panel, "Y")
	end
end
open(academy.FreeArena, pages.FreeArena)
usePage(pages.FreeArena)
inside(pages.FreeArena.Espace, menu)
action(pages.FreeArena.RetourAcademie)
action(pages.FreeArena.Espace.Entrer)
open(pages.FreeArena.RetourAcademie, academy)
open(academy.Stats, pages.Stats)
usePage(pages.Stats)
fits(pages.Stats.Titre)
inside(pages.Stats.Matchs, menu)
inside(pages.Stats.Medailles, menu)
action(pages.Stats.RetourAcademie)

open(rail.Settings, pages.Settings)
usePage(pages.Settings)
local settings = pages.Settings.Panneau
inside(settings, menu)
fits(settings.T)
action(settings.Modifier)
separated(settings.Modifier, settings.Categories, "Y")
for _, name in { "Sound", "Camera", "Gamepad" } do
	local group = settings.Categories[name]
	local icon = iconFor(group)
	if icon then
		sameCenter(icon, group.Categorie, "Y")
		separated(icon, group.Categorie, "X")
	end
	for _, row in group:GetChildren() do
		if row:IsA("Frame") and row.Name:match("Choix$") then
			local key = row.Name:gsub("Choix$", "")
			local previous, value, following = row[key .. "Previous"], row[key .. "Value"], row[key .. "Next"]
			check(
				close(center(value).X, (center(previous).X + center(following).X) / 2),
				"Valeur décentrée entre ses chevrons " .. key
			)
			separated(previous, value, "X")
			separated(value, following, "X")
		end
	end
end

open(settings.Modifier, pages.Controls)
usePage(pages.Controls)
local controls = pages.Controls.Panneau
inside(controls, menu)
fits(controls.T)
action(controls.Tutoriel)
action(controls.Retour)
sameCenter(controls.Tutoriel, controls.Retour, "Y")
separated(controls.Tutoriel, controls.Retour, "X")
separated(controls.keyboard, controls.mouse, "X")
separated(controls.mouse, controls.gamepad, "X")
separated(controls.Reset, controls.Actions, "Y")
separated(controls.Actions, controls.Message, "Y")
separated(controls.Message, controls.Indication, "Y")
local cells = {}
for _, cell in controls.Actions:GetChildren() do
	if cell:IsA("Frame") and cell:FindFirstChild("Raccourci") then
		table.insert(cells, cell)
		local cellTitle, shortcut, description = cell.Action, cell.Raccourci, cell.Utilite
		inside(cellTitle, cell)
		inside(shortcut, cell)
		inside(description, cell)
		separated(cellTitle, shortcut, "X")
		separated(shortcut, description, "Y")
		if
			cell.AbsolutePosition.Y >= controls.Actions.AbsolutePosition.Y
			and bottom(cell) <= bottom(controls.Actions)
		then
			fits(description)
		end
	end
end
for index, first in cells do
	for following = index + 1, #cells do
		local second = cells[following]
		if close(first.AbsolutePosition.Y, second.AbsolutePosition.Y) then
			separated(first, second, "X")
			check(
				close(first.AbsoluteSize.X, second.AbsoluteSize.X),
				"Largeurs différentes sur une même ligne de commandes"
			)
		end
	end
end

open(rail.Match, pages.Match)
return { viewport = tostring(viewport), checks = checks, issues = issues, passed = #issues == 0 }
