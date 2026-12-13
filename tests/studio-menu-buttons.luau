-- Play Solo, as a temporary LocalScript in PlayerScripts so it shares the UI's ModuleScripts.
-- Uses real client mouse events. Injects the gamepad modality and drives Roblox GUI focus
-- directly to isolate the hover/focus regression from the device emulator.
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local menu = player.PlayerGui.PleinAxe.Menu
local client = player.PlayerScripts.PleinAxeClient
local Interaction = require(client.MenuInteraction)
local Navigation = require(client.MenuNavigation)
local rail = menu.Ecran.Navigation
local pages = menu.Ecran.Contenu
local quickMatch = rail.Match
local captain = rail.PlayerCareer
local manager = rail.Career
local configure = pages.Match:FindFirstChild("Configurer", true)
local names = { "Match", "Career", "PlayerCareer", "Tactics", "Academy", "Settings" }
local mouse = Enum.UserInputType.MouseButton1
local gamepad = { UserInputType = Enum.UserInputType.Gamepad1 }
local virtual = assert(UserInputService:CreateVirtualInput())
local cues = { "hover", "focus", "confirm", "back" }
local counts = {}
local sounds = SoundService:WaitForChild("PleinAxeAudio")
local connections = {}
for _, cue in cues do
	counts[cue] = 0
	local sound = sounds:FindFirstChild(cue)
	if sound and sound:IsA("Sound") then
		table.insert(
			connections,
			sound.Played:Connect(function()
				counts[cue] += 1
			end)
		)
	end
end
local checks = 0

local function check(condition, message: string)
	assert(condition, message)
	checks += 1
end

local function state(button: GuiObject, value: string)
	local actual = button:GetAttribute("PleinAxeButtonState")
	check(actual == value, button.Name .. ", attendu " .. value .. ", obtenu " .. tostring(actual))
end

local function point(button: GuiObject): Vector2
	return GuiService:GetGuiInset() + button.AbsolutePosition + button.AbsoluteSize / 2
end

local function move(button: GuiObject)
	local position = point(button)
	virtual:SendMousePosition(position)
	return position
end

local function click(button: GuiButton)
	local position = move(button)
	task.wait()
	virtual:SendMouseButton(position, mouse, true, 0)
	task.wait()
	virtual:SendMouseButton(position, mouse, false, 0)
	task.wait(0.30)
end

local function singleFocus(focused: GuiButton)
	for _, name in names do
		local tab = rail[name]
		local current = tab:GetAttribute("PleinAxeButtonState")
		check(tab.Focus.Visible == (tab == focused), "Repère résiduel sur " .. name)
		check(current ~= "hover" and (current == "focus") == (tab == focused), "Focus résiduel sur " .. name)
		if tab ~= focused then
			check(tab.Libelle.UIScale.Scale == 1, "Échelle résiduelle sur " .. name)
		end
	end
end

local function run()
	check(menu.Visible and pages.Match.Visible, "Lancer le test sur Match rapide")
	-- A preceding navigation pass may have left the pointer on the active tab.
	move(menu.Ecran.Entete)
	task.wait(0.18)
	local heading = rail:FindFirstChild("SecondeRubrique")
	check(
		heading and heading:IsA("TextLabel") and not heading.Interactable and not heading.Selectable,
		"L’intertitre ne prend pas le focus"
	)
	check(not rail:FindFirstChild("Indisponible4"), "Aucun faux bouton multijoueur")
	state(quickMatch, "selected")
	state(manager, "normal")

	local parked = move(manager)
	task.wait(0.18)
	state(manager, "hover")
	local pivot = manager.Libelle.AbsolutePosition.X
	move(captain)
	task.wait(0.06)
	state(manager, "normal")
	check(math.abs(manager.Libelle.AbsolutePosition.X - pivot) < 1.1, "Le survol déplace le bord gauche du texte")
	task.wait(0.18)
	state(captain, "hover")
	local cueCount = counts.hover
	task.wait(0.26)
	check(counts.hover == cueCount, "Un survol immobile ne doit pas rejouer le son")

	Interaction.useInput(gamepad)
	check(Navigation.focus(quickMatch, menu), "Focus du match rapide")
	task.wait()
	task.wait()
	singleFocus(quickMatch)
	for _, name in names do
		check(Navigation.focus(rail[name], menu), "Focus de " .. name)
		task.wait()
		task.wait()
		singleFocus(rail[name])
	end
	check(UserInputService:GetMouseLocation() == point(captain), "Le pointeur doit rester sur Carrière joueur")

	Navigation.activate(rail.Settings)
	state(rail.Settings, "pressed")
	task.wait(0.28)
	check(
		pages.Settings.Visible and rail.Settings.OngletActif.Visible,
		"Ouverture de Paramètres et sélection persistante"
	)
	check(not manager.Focus.Visible and not captain.Focus.Visible, "Absence de survol fantôme après validation")

	virtual:SendMousePosition(parked)
	task.wait(0.20)
	click(quickMatch)
	check(Interaction.getDevice() == "mouse", "Reprise du contrôle à la souris")
	state(quickMatch, "hover")
	local position = move(configure)
	task.wait(0.18)
	state(configure, "hover")
	virtual:SendMouseButton(position, mouse, true, 0)
	task.wait(0.19)
	state(configure, "pressed")
	virtual:SendMouseButton(position, mouse, false, 0)
	task.wait(0.30)
	check(pages.MatchSetup.Visible, "La pression confirme la configuration une seule fois")
	local back = pages.MatchSetup:FindFirstChild("Retour", true)
	click(back)
	check(pages.Match.Visible, "Retour de la configuration")
	for _, name in cues do
		local sound = sounds:FindFirstChild(name)
		check(sound and sound.IsLoaded and sound.Volume > 0 and counts[name] > 0, "Lecture du son · " .. name)
	end
end

local ok, failure = pcall(run)
for _, connection in connections do
	connection:Disconnect()
end
script:SetAttribute("Checks", checks)
script:SetAttribute("Result", if ok then "Pass" else tostring(failure))
