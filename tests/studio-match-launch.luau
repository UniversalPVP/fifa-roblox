-- Play Solo client. Sample the live viewport with real menu clicks and no recording.
local player = game.Players.LocalPlayer
local menu = player.PlayerGui.PleinAxe.Menu.Ecran
local camera = workspace.CurrentCamera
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
-- Start on Match rapide in a new Play Solo session with an idle menu.
assert(menu.Parent.Visible and menu.Contenu.Match.Visible, "Ouvrir Match rapide avant la mesure")
local times, long, marks = {}, {}, {}
local start = os.clock()
local footballers = workspace.PleinAxeArena.Footballers
local function marker(key)
	if not marks[key] then
		marks[key] = math.round((os.clock() - start) * 1000)
	end
end
click(menu.Contenu.Match.AvantMatch.Jouer)
repeat
	local dt = render:Wait() * 1000
	table.insert(times, dt)
	if not menu.Parent.Visible then
		marker("exit")
	end
	local roster = footballers:GetChildren()
	if #roster == 22 then
		marker("squad")
		if not marks.dressed then
			local dressed = 0
			for _, actor in roster do
				if
					actor:FindFirstChild("Maillot sculpté")
					and (actor:GetAttribute("SculptPending") or 0) == 0
				then
					dressed += 1
				end
			end
			if dressed == 22 then
				marker("dressed")
			end
		end
	end
	if dt > 50 then
		table.insert(long, { math.round((os.clock() - start) * 1000), math.round(dt), #roster })
	end
until os.clock() - start >= 7
assert(marks.exit and marks.squad and marks.dressed, "Départ incomplet")
table.sort(times)
return {
	marks = marks,
	max = times[#times],
	p95 = times[math.ceil(#times * 0.95)],
	frames = #times,
	peaks = long,
	viewport = tostring(camera.ViewportSize),
}
