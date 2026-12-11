-- Play Solo client. Sample the live viewport with real menu clicks and no recording.
local player = game.Players.LocalPlayer
local menu = player.PlayerGui.PleinAxe.Menu.Ecran
local rail = menu.Navigation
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
local function measure(action)
	local times, slow = {}, 0
	local connection = render:Connect(function(dt)
		table.insert(times, dt * 1000)
		if dt > 1 / 30 then
			slow += 1
		end
	end)
	action()
	connection:Disconnect()
	table.sort(times)
	return {
		frames = #times,
		median = times[math.ceil(#times * 0.5)],
		p95 = times[math.ceil(#times * 0.95)],
		over33 = slow,
		max = times[#times],
	}
end
click(rail.Match)
task.wait(4)
local rest = measure(function()
	task.wait(5)
end)
local travel = measure(function()
	for _, name in { "Tactics", "PlayerCareer", "Settings", "Career", "Academy", "Match" } do
		click(rail[name])
		task.wait(0.65)
	end
	task.wait(2.4)
end)
assert(menu.Contenu.Match.Visible and not menu.SortieRubrique.Visible, "Dernière rubrique incorrecte")
return { viewport = tostring(camera.ViewportSize), home = rest, travel = travel }
