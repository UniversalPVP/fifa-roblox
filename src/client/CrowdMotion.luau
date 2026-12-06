local GuiService = game:GetService("GuiService")

local CrowdMotion = {}
CrowdMotion.__index = CrowdMotion

function CrowdMotion.new(settings)
	return setmetatable(
		{ settings = settings, time = 0, sampled = 0, parts = {}, poses = {}, detail = {} },
		CrowdMotion
	)
end

function CrowdMotion:track(section)
	self.section = section
	table.clear(self.parts)
	table.clear(self.poses)
	table.clear(self.detail)
	if not section then
		return
	end
	for _, part in section:GetDescendants() do
		if part:IsA("BasePart") then
			local fan, flag = part:GetAttribute("FoulePhase"), part:GetAttribute("DrapeauPhase")
			if fan or flag then
				table.insert(self.parts, part)
				table.insert(self.poses, part.CFrame)
				table.insert(self.detail, {
					base = part.CFrame,
					phase = fan or flag,
					flagSection = part:GetAttribute("DrapeauSection"),
				})
			end
		end
	end
end

function CrowdMotion:update(state, dt)
	self.time += math.min(dt, 0.12)
	if
		state.phase == "Menu"
		or self.settings.quality == 1
		or GuiService.ReducedMotionEnabled
		or state.phase == "Paused"
	then
		return
	end
	if self.time - self.sampled < 0.1 then
		return
	end
	self.sampled = self.time
	local arena = workspace:FindFirstChild("PleinAxeArena")
	local section = arena and arena:FindFirstChild("Spectators")
	if section ~= self.section then
		self:track(section)
	end
	if #self.parts == 0 then
		return
	end
	local scale = if state.phase == "Goal" then 1 else 0.18
	for index, detail in self.detail do
		local sway = math.sin(self.time * 2.2 + detail.phase)
		local flag = detail.flagSection
		if flag then
			self.poses[index] = detail.base
				* CFrame.new(0, sway * 0.095 * flag, sway * 0.13 * flag)
				* CFrame.Angles(0, sway * 0.10 * flag, sway * 0.12)
		else
			local lift = math.max(0, math.sin(self.time * 4.1 + detail.phase)) * scale * 0.52
			self.poses[index] = detail.base + Vector3.new(sway * 0.08 * scale, lift, 0)
		end
	end
	workspace:BulkMoveTo(self.parts, self.poses, Enum.BulkMoveMode.FireCFrameChanged)
end

return CrowdMotion
