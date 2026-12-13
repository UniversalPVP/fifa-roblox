-- Play Solo client. Sample independent visible HUD blocks in device-safe coordinates.
local gui = game.Players.LocalPlayer.PlayerGui
local screen = gui.PleinAxe
local hud = screen.Match
local view = workspace.CurrentCamera.ViewportSize
local inset = game.GuiService:GetGuiInset()
local touch = hud.Tactile
local blocks = {}
local issues = {}
local checks = 0
local function visible(o)
	while o and o ~= gui do
		if o:IsA("GuiObject") and not o.Visible or o:IsA("ScreenGui") and not o.Enabled then
			return false
		end
		o = o.Parent
	end
	return true
end
local function include(o)
	if not visible(o) then
		return
	end
	local p = o.AbsolutePosition + inset
	local e = p + o.AbsoluteSize
	if p.X < -1 or p.Y < -1 or e.X > view.X + 1 or e.Y > view.Y + 1 then
		table.insert(issues, "bounds/" .. o.Name)
	end
	for _, b in blocks do
		if p.X < b[4] - 1 and p.Y < b[5] - 1 and e.X > b[2] + 1 and e.Y > b[3] + 1 then
			table.insert(issues, "overlap/" .. o.Name .. "/" .. b[1])
		end
	end
	table.insert(blocks, { o.Name, math.round(p.X), math.round(p.Y), math.round(e.X), math.round(e.Y) })
	local function checkText(item)
		if (item:IsA("TextLabel") or item:IsA("TextButton")) and visible(item) and item.Text ~= "" then
			checks += 1
			if not item.TextFits then
				table.insert(issues, "text/" .. o.Name .. "/" .. item.Name)
			end
		end
	end
	checkText(o)
	for _, item in o:GetDescendants() do
		checkText(item)
	end
end
for _, o in
	{
		hud.Scoreboard,
		hud.Pause,
		hud.Annonce,
		hud.Radar,
		hud.Selection,
		hud.Coach,
		hud.ConsignesAcademie,
		hud.DecisionArbitrale,
		hud.Puissance,
		hud.AppelsCarriere,
		touch.Joystick,
		gui.PleinAxeCoupsDePiedArretes.Aide,
		gui.SceneMatch["Présentation"],
		gui.SceneMatch.Passer,
		gui.PleinAxeReplayUI.Fenetre,
		gui.PleinAxeReplayUI.PleinEcran,
		screen.Interruption.Carte,
	}
do
	include(o)
end
for _, o in touch.Actions:GetChildren() do
	if o:IsA("TextButton") then
		include(o)
	end
end
return game.HttpService:JSONEncode({
	device = game.UserInputService.PreferredInput.Name,
	viewport = tostring(view),
	blocks = blocks,
	checks = checks,
	issues = issues,
})
