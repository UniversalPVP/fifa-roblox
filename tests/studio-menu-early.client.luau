-- Test build only. Install in ReplicatedFirst beside the startup probe.
-- Click on the very first visible frame, before waiting for the player models.
local u = game.Players.LocalPlayer
	:WaitForChild("PlayerGui")
	:WaitForChild("PleinAxe")
	:WaitForChild("Menu")
	:WaitForChild("Ecran")
local r = game.RunService.RenderStepped
repeat
	r:Wait()
until u.Contenu.Match.Visible and u.Contenu.GroupTransparency < 0.99
local a, b = xpcall(function()
	local player = game.Players.LocalPlayer
	local menu = player.PlayerGui.PleinAxe.Menu.Ecran
	local rail = menu.Navigation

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
	local list = {}
	local firstPosition = rail.Career.AbsolutePosition
	local visit = measure(function()
		for _, key in { "Career", "PlayerCareer", "Tactics", "Settings", "Academy", "Match" } do
			click(rail[key])
			task.wait(0.82)
			table.insert(list, { key, u.Contenu[key].Visible })
		end
	end)
	for _, result in list do
		assert(result[2], "Premier clic perdu sur " .. result[1])
	end
	local drift = (firstPosition - rail.Career.AbsolutePosition).Magnitude
	assert(drift <= 1, "Déplacement du bouton à l’ouverture")
	return {
		visit = visit,
		list = list,
		origin = tostring(firstPosition),
		drift = drift,
	}
end, debug.traceback)
workspace:SetAttribute("EarlyMenu", if a then game.HttpService:JSONEncode(b) else tostring(b))
