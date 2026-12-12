-- Run in the Client DataModel of a PLEIN AXE playtest, with the menu open.
-- Run once per Studio device or resolution. Ends on the quick match page.
local localPlayer = game:GetService("Players").LocalPlayer
local input = game:GetService("UserInputService")
local guiService = game:GetService("GuiService")
local virtual = assert(input:CreateVirtualInput(), "Entrées virtuelles indisponibles")
local menu = localPlayer.PlayerGui.PleinAxe.Menu
local base = menu.Ecran
local rail, pages = base.Navigation, base.Contenu
local viewport = workspace.CurrentCamera.ViewportSize
local checks, issues = {}, {}
local section = "Menu"

local function check(condition: boolean, message: string)
	checks[section] = (checks[section] or 0) + 1
	if not condition then
		table.insert(issues, section .. " · " .. message)
	end
end

local function center(object: GuiObject): Vector2
	return object.AbsolutePosition + object.AbsoluteSize / 2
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
	task.wait(0.09)
	check(page.Visible, "Ouverture de " .. page.Name)
end

local function audit(page)
	for _, item in page:GetDescendants() do
		if not (item:IsA("TextLabel") or item:IsA("TextButton") or item:IsA("TextBox")) then
			continue
		end
		if item.Text == "" or item.TextTransparency >= 0.98 then
			continue
		end
		local parent = item
		while parent ~= page and parent.Visible do
			parent = parent.Parent
		end
		if parent == page then
			check(item.TextFits, item.Parent.Name .. "." .. item.Name .. " / " .. item.Text:sub(1, 38))
		end
	end
end

-- Local profile, freshly opened. Tap each card twice to clear selection
-- without ever swapping two players. Check the real, moving 3D portrait.
assert(base.Pied.Profil.Text:find("locale"), "Profil Studio local requis")
local team = pages.Tactics
section = "Tactics"
open(rail.Tactics, team)
task.wait(2.4)
local window = team:FindFirstChild("Portrait", true)
local card = team:FindFirstChild("CarteJoueur", true)
local players, drills, names = 0, 0, {}
for i = 1, 16 do
	local button = team:FindFirstChild("Joueur" .. i, true)
	open(button, team)
	task.wait(0.39)
	local name = card.Nom.Text
	local actor
	for _, player in workspace.PleinAxeAccueil:GetChildren() do
		if player:GetAttribute("DisplayName") == name then
			actor = player
			break
		end
	end
	check(not names[name], "Sélection inchangée " .. i)
	names[name] = true
	if actor then
		local head = actor["Tête"]
		local point = workspace.CurrentCamera:WorldToViewportPoint(head.Position + Vector3.yAxis * 0.42)
		local at = Vector2.new(point.X, point.Y) - window.AbsolutePosition + menu.ArrierePlan.AbsolutePosition
		check(
			at.Y > 0
				and at.Y < window.AbsoluteSize.Y * 0.68
				and math.abs(at.X / window.AbsoluteSize.X - 0.5) < 0.28,
			"Portrait hors champ " .. name
		)
		check(actor:GetAttribute("Number") == tonumber(button.Tenue.Numero.Text), "Numéro de " .. name)
		local jersey = actor:FindFirstChild("Maillot sculpté")
		check(jersey and jersey:IsA("MeshPart") and jersey.TextureContent ~= Content.none, "Texture de " .. name)
		players += 1
	else
		check(false, "Modèle absent " .. name)
	end
	audit(team.Profil)
	open(button, team)
end
section = "Academy"
local academy = pages.Academy
open(rail.Academy, academy)
task.wait(1.3)
local details = academy:FindFirstChild("Fiche", true)
for c = 1, 5 do
	open(academy:FindFirstChild("Categorie" .. c, true), academy)
	for n = 1, 6 do
		local row = academy:FindFirstChild("Exercice" .. n, true)
		if row and row.Visible then
			open(row, academy)
			audit(details)
			check(row.TextFits and details.Titre.Text == row.Text, "Libellé " .. row.Text)
			drills += 1
		end
	end
end
check(drills == 23, "Nombre de fiches inattendu")
open(rail.Match, pages.Match)
task.wait(1.3)
return {
	checks = checks,
	viewport = tostring(viewport),
	issues = issues,
	passed = #issues == 0,
	players = players,
	drills = drills,
}
