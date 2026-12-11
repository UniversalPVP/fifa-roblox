-- Run in the Client DataModel of a PLEIN AXE playtest, starting at Match rapide.
local player = game:GetService("Players").LocalPlayer
local input = game:GetService("UserInputService")
local guiService = game:GetService("GuiService")
local virtual = assert(input:CreateVirtualInput())
local ui = player.PlayerGui.PleinAxe
local client = player.PlayerScripts.PleinAxeClient
local interaction = require(client.MenuInteraction)
local navigation = require(client.MenuNavigation)
local rail = ui.Menu.Ecran.Navigation
local pages = ui.Menu.Ecran.Contenu
local order = { "Match", "Career", "PlayerCareer", "Tactics", "Academy", "Settings" }
local checks = 0

local function key(code: Enum.KeyCode)
	virtual:SendKey(true, code, false)
	task.wait()
	virtual:SendKey(false, code, false)
	task.wait(0.28)
end

local function position(button: GuiButton): Vector2
	local inset = guiService:GetGuiInset()
	return inset + button.AbsolutePosition + button.AbsoluteSize / 2
end

local function click(button: GuiButton)
	assert(navigation.isAvailable(button), button:GetFullName())
	local point = position(button)
	virtual:SendMousePosition(point)
	task.wait()
	virtual:SendMouseButton(point, Enum.UserInputType.MouseButton1, true, 0)
	task.wait()
	virtual:SendMouseButton(point, Enum.UserInputType.MouseButton1, false, 0)
	task.wait(0.32)
end

local function expect(page: string, active: string, highlight: string?, device: string)
	assert(pages[page].Visible, "Page attendue : " .. page)
	assert(
		interaction.getDevice() == device,
		string.format(
			"Vérification %d, page %s, périphérique %s au lieu de %s",
			checks + 1,
			page,
			interaction.getDevice(),
			device
		)
	)
	for _, name in order do
		local tab = rail[name]
		assert(tab.OngletActif.Visible == (name == active), "Onglet actif incorrect : " .. name)
		assert(tab.Focus.Visible == (name == highlight), "Surbrillance incorrecte : " .. name)
		local expected = if name == highlight and not guiService.ReducedMotionEnabled then 1.04 else 1
		assert(math.abs(tab.Libelle.UIScale.Scale - expected) < 0.006, "Animation résiduelle : " .. name)
	end
	if device == "mouse" then
		assert(not guiService.SelectedObject, "Focus clavier/manette conservé à la souris : " .. page)
	end
	checks += 1
end

assert(ui.Menu.Visible and pages.Match.Visible, "Lancer ce test depuis l’accueil du match rapide.")
for _, name in order do
	click(rail[name])
	expect(name, name, name, "mouse")
end

-- A pointer parked on the previous tab must not follow keyboard focus.
click(rail.Match)
local cursor = input:GetMouseLocation()
local previous = "Match"
for index = 2, #order do
	local name = order[index]
	key(Enum.KeyCode.Down)
	expect(previous, previous, name, "keyboard")
	assert(guiService.SelectedObject == rail[name], "Focus clavier : " .. name)
	key(Enum.KeyCode.Return)
	expect(name, name, name, "keyboard")
	previous = name
end
assert(input:GetMouseLocation() == cursor, "Le pointeur doit rester immobile pendant le parcours clavier")
key(Enum.KeyCode.Right)
assert(navigation.inScope(guiService.SelectedObject, pages.Settings), "Entrée dans les paramètres")
key(Enum.KeyCode.Return)
expect("Controls", "Settings", nil, "keyboard")
assert(navigation.inScope(guiService.SelectedObject, pages.Controls), "Focus dans les commandes")
key(Enum.KeyCode.Backspace)
expect("Settings", "Settings", nil, "keyboard")
assert(
	guiService.SelectedObject == pages.Settings:FindFirstChild("Modifier", true),
	"Focus au retour des commandes"
)
key(Enum.KeyCode.Backspace)
expect("Settings", "Settings", "Settings", "keyboard")

click(rail.Match)
click(pages.Match:FindFirstChild("Configurer", true))
expect("MatchSetup", "Match", nil, "mouse")
key(Enum.KeyCode.Backspace)
expect("Match", "Match", nil, "keyboard")
assert(
	guiService.SelectedObject == pages.Match:FindFirstChild("Configurer", true),
	"Focus au retour de la configuration"
)
click(rail.Academy)
click(pages.Academy.FreeArena)
expect("FreeArena", "Academy", nil, "mouse")
click(pages.FreeArena.RetourAcademie)
expect("Academy", "Academy", nil, "mouse")
click(pages.Academy.Stats)
expect("Stats", "Academy", nil, "mouse")
key(Enum.KeyCode.Backspace)
expect("Academy", "Academy", nil, "keyboard")
assert(guiService.SelectedObject == pages.Academy.Stats, "Focus au retour des statistiques")

click(rail.Match)
expect("Match", "Match", "Match", "mouse")
return { checkedStates = checks }
