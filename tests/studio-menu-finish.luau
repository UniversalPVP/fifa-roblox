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
	task.wait(0.30)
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

local function portrait(page)
	local isTeam = page == pages.Tactics
	local window = page:FindFirstChild(if isTeam then "Portrait" else "Apercu", true)
	-- On keyboard the controls are available during the move. The cutout
	-- must fade up at the end of the move and never remain covered.
	local deadline = os.clock() + 3
	while window.BackgroundTransparency < 0.99 and os.clock() < deadline do
		task.wait()
	end
	check(window.BackgroundTransparency >= 0.99, "Portrait encore masqué")
	local venue = workspace.PleinAxeAccueil
	local actor
	if isTeam then
		local selected = page:FindFirstChild("CarteJoueur", true).Nom.Text
		for _, model in venue:GetChildren() do
			if model:GetAttribute("DisplayName") == selected then
				actor = model
				break
			end
		end
	else
		actor = venue:FindFirstChild("Joueur carrière")
	end
	assert(actor, "Personnage absent")
	local head = actor["Tête"]
	for _ = 1, 5 do
		local face = workspace.CurrentCamera:WorldToViewportPoint(head.Position)
		local projected = face.X + menu.ArrierePlan.AbsolutePosition.X
		check(math.abs(projected - center(window).X) <= window.AbsoluteSize.X * 0.12, "Visage décentré")
		local crown = workspace.CurrentCamera:WorldToViewportPoint(head.Position + Vector3.yAxis * 0.42)
		local point = Vector2.new(crown.X, crown.Y) - window.AbsolutePosition + menu.ArrierePlan.AbsolutePosition
		check(
			point.Y >= 1 and point.Y < window.AbsoluteSize.Y * 0.68,
			"Sommet du crâne hors cadre " .. math.round(point.Y)
		)
		check(math.abs(point.X / window.AbsoluteSize.X - 0.5) < 0.28, "Portrait décentré")
		task.wait(0.06)
	end
	if isTeam or viewport.Y < 525 or viewport.X < 980 or viewport.X < viewport.Y then
		local bg = menu.ArrierePlan
		local a, b = window.AbsolutePosition, window.AbsolutePosition + window.AbsoluteSize
		local left, right = bg.MargePortraitGauche, bg.MargePortraitDroite
		local top, bottom = bg.MargePortraitHaut, bg.MargePortraitBas
		local screen = guiService:GetInsetArea(Enum.ScreenInsets.None)
		check(
			not menu.Parent.ClipToDeviceSafeArea
				and left.AbsolutePosition.X <= screen.Min.X + 1
				and right.AbsolutePosition.X + right.AbsoluteSize.X >= screen.Max.X - 1
				and top.AbsolutePosition.Y <= screen.Min.Y + 1
				and bottom.AbsolutePosition.Y + bottom.AbsoluteSize.Y >= screen.Max.Y - 1,
			"Décor visible hors de la zone sûre"
		)
		for _, edge in { left, right, top, bottom } do
			check(edge.Visible and edge.BackgroundTransparency < 0.2 and not edge.Interactable, edge.Name)
		end
		check(
			math.abs(left.AbsolutePosition.X + left.AbsoluteSize.X - a.X) < 1
				and math.abs(right.AbsolutePosition.X - b.X) < 1,
			"Bords latéraux du portrait"
		)
		check(
			math.abs(top.AbsolutePosition.Y + top.AbsoluteSize.Y - a.Y) < 1
				and math.abs(bottom.AbsolutePosition.Y - b.Y) < 1,
			"Bords verticaux du portrait"
		)
	end
end

audit(base.Navigation)
audit(base.Entete)
audit(base.Pied)
local function visit(button, target)
	section = target.Name
	open(button, target)
	local deadline = os.clock() + 4
	while (pages.GroupTransparency > 0 or base.SortieRubrique.Visible) and os.clock() < deadline do
		task.wait()
	end
	check(pages.GroupTransparency == 0 and not base.SortieRubrique.Visible, "Fondu résiduel")
	task.wait(0.12)
	audit(target)
	if target == pages.PlayerCareer or target == pages.Tactics then
		portrait(target)
	end
end
visit(rail.Match, pages.Match)
visit(pages.Match.AvantMatch.Configurer, pages.MatchSetup)
for _, name in { "Career", "PlayerCareer", "Tactics", "Academy" } do
	visit(rail[name], pages[name])
end
visit(pages.Academy.FreeArena, pages.FreeArena)
visit(pages.FreeArena.RetourAcademie, pages.Academy)
visit(pages.Academy.Stats, pages.Stats)
visit(rail.Settings, pages.Settings)
visit(pages.Settings.Panneau.Modifier, pages.Controls)
for _, name in { "keyboard", "Xbox", "PlayStation", "touch" } do
	visit(pages.Controls.Panneau[name], pages.Controls)
end
visit(pages.Controls.Panneau.Retour, pages.Settings)
visit(rail.Match, pages.Match)
for _, edge in menu.ArrierePlan:GetChildren() do
	if edge.Name:match("^MargePortrait") then
		check(not edge.Visible, "Masque résiduel au retour")
	end
end
return { checks = checks, viewport = tostring(viewport), issues = issues, passed = #issues == 0 }
