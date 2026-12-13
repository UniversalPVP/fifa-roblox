-- Local Studio only. Start on the default desktop menu with a disposable profile.
local player = game.Players.LocalPlayer
local menu = player.PlayerGui.PleinAxe.Menu.Ecran
local virtual = game:GetService("UserInputService"):CreateVirtualInput()
local render = game:GetService("RunService").RenderStepped
local function click(button)
	local point = game.GuiService:GetGuiInset() + button.AbsolutePosition + button.AbsoluteSize / 2
	virtual:SendMousePosition(point)
	render:Wait()
	virtual:SendMouseButton(point, Enum.UserInputType.MouseButton1, true, 1)
	render:Wait()
	virtual:SendMouseButton(point, Enum.UserInputType.MouseButton1, false, 1)
end
local pages = menu.Contenu
local function key(n, d)
	virtual:SendKey(true, Enum.KeyCode[n], false)
	task.wait(d or 0.078)
	virtual:SendKey(false, Enum.KeyCode[n], false)
end
local function hit(b, d)
	click(b)
	task.wait(d or 0.17)
end
hit(menu.Navigation.Settings, 0.72)
hit(pages.Settings.Panneau.Modifier, 0.55)
local b = pages.Controls.Panneau
local k, a, o = b.Schema.Touches, b.Fiche.Action, b.Fiche.Options
assert(b.Visible and not menu.Navigation.Visible, "Page dédiée")
local count = 0
for _, d in { b.keyboard, b.Xbox, b.PlayStation, b.touch } do
	hit(d)
	assert(b.Schema.Silhouette.Visible, "Silhouette " .. d.Name)
	for _, mode in { b.Contexte.Attaque, b.Contexte.Defense } do
		hit(mode)
		for _, item in k:GetChildren() do
			if item:IsA("TextButton") then
				click(item)
				render:Wait()
				count += 1
				for _, field in { item, a.Touche, a.Titre, a.Utilite, a.Autre, a.Modifier } do
					assert(
						field.TextFits,
						d.Name .. " / " .. item.Name .. " / " .. field.Name .. " / " .. field.Text
					)
				end
			end
		end
	end
end
hit(b.Contexte.Attaque)
hit(k["1"])
local origin = k["1"].Position
hit(a.Modifier)
hit(k["2"])
assert(k["2"].Position == origin and k["1"].Position ~= origin, "Échange des boutons")
hit(b.Contexte.Defense)
assert(a.Titre.Text == "Changement" and k["2"].Position == origin, "Défense tactile")
hit(b.Xbox)
hit(k.ButtonB)
assert(a.Titre.Text == "Tacle debout", "Tacle contextuel")
hit(b.Reglages)
hit(o.shotAssist.Moins)
hit(o.assist.Plus)
hit(o.moveDeadzone.Moins)
hit(o.aimDeadzone.Plus)
assert(o.shotAssist.Value.Text == "Faible" and o.assist.Value.Text == "Forte", "Aides séparées")
assert(o.moveDeadzone.Value.Text == "9 %" and o.aimDeadzone.Value.Text == "19 %", "Réglages indépendants")
hit(b.keyboard)
hit(k.E)
assert(a.Titre.Text == "Pressing", "Défense PC")
hit(b.Contexte.Attaque)
assert(a.Titre.Text == "Profondeur", "Attaque PC")
task.wait(0.25)
local idle = k.E.BackgroundColor3
virtual:SendKey(true, Enum.KeyCode.E, false)
task.wait(0.14)
assert(k.E.BackgroundColor3.G > idle.G + 0.5, "Allumage")
virtual:SendKey(false, Enum.KeyCode.E, false)
task.wait(0.32)
assert(math.abs(k.E.BackgroundColor3.G - idle.G) < 0.005, "Fin de l’éclairage")
hit(a.Modifier)
key("U")
task.wait(0.24)
assert(a.Touche.Text:find("U") and not b.Saisie.Visible, "Réaffectation E vers U")
hit(k.U)
assert(a.Titre.Text == "Profondeur", "Nouvelle touche")
hit(k.MouseButton2)
hit(a.Modifier)
local point = k.E.AbsolutePosition + game.GuiService:GetGuiInset()
virtual:SendMouseButton(point, Enum.UserInputType.MouseButton3, true, 1)
task.wait(0.095)
virtual:SendMouseButton(point, Enum.UserInputType.MouseButton3, false, 1)
task.wait(0.25)
assert(a.Touche.Text:find("molette"), "Permutation souris")
hit(b.Reset)
hit(b.Reset)
hit(k.E)
assert(a.Titre.Text == "Profondeur" and o.shotAssist.Value.Text == "Standard", "Restauration")
hit(b.touch)
assert(k["1"].Position == origin, "Positions par défaut")
hit(b.Retour, 0.55)
assert(pages.Settings.Visible and menu.Navigation.Visible, "Retour paramètres")
return { keys = count, light = true, bindings = true, defaults = true, context = true }
