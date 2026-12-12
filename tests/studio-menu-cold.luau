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
-- Start on Match in a fresh Play session. Sample identical routes twice.
local function tour()
	local result = {}
	for _, name in { "Career", "PlayerCareer", "Tactics", "Academy", "Settings", "Match" } do
		local stats = measure(function()
			click(rail[name])
			task.wait(if name == "PlayerCareer" or name == "Tactics" then 2.85 else 1.65)
		end)
		assert(menu.Contenu[name].Visible and menu.Contenu.GroupTransparency < 0.02, name .. " non affiché")
		result[name] = { math.round(stats.p95), math.round(stats.max), stats.over33, stats.frames }
	end
	return result
end
local cold = tour()
return { viewport = tostring(camera.ViewportSize), first = cold, second = tour() }
