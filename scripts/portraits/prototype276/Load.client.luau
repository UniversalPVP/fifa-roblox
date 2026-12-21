-- This LocalScript belongs only to the standalone test place.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() or workspace:GetAttribute("Manual276") then
	return
end
local lab = require(game:GetService("ReplicatedStorage"):WaitForChild("PortraitLab"))
game:GetService("UserInputService").InputBegan:Connect(function(input, used)
	if used or not lab.ready then
		return
	end
	if input.KeyCode == Enum.KeyCode.Nine then
		lab.enable(not lab.on)
	elseif input.KeyCode == Enum.KeyCode.Zero then
		lab.view((lab.index + 1) % 6)
	end
end)
while true do
	local arena = workspace:FindFirstChild("PleinAxeArena")
	local squad = arena and arena:FindFirstChild("Footballers")
	if lab.ready then
		for _, person in lab.players do
			if lab.squad ~= squad or #squad:GetChildren() ~= 22 or not person.head:IsDescendantOf(squad) then
				lab.detach()
				break
			end
		end
	end
	if not lab.ready and squad and #squad:GetChildren() == 22 then
		local built = true
		for _, player in squad:GetChildren() do
			local h = player:FindFirstChild("Tête")
			if not h or not h:FindFirstChild("Visage sculpté") then
				built = false
			end
		end
		if built then
			lab.prepare()
			if squad.Parent and #squad:GetChildren() == 22 then
				lab.attach()
				lab.enable(true)
			end
		end
	end
	task.wait(1)
end
