local GuiService = game:GetService("GuiService")

local CrowdMotion = {}
CrowdMotion.__index = CrowdMotion

local SAMPLE_INTERVAL = 1 / 15
-- Each entry animates a row mesh, never its individual spectators.
local budgets = {
	{ normal = 22, cheer = 58, reach = 205, refresh = 0.36, near = 105 },
	{ normal = 58, cheer = 150, reach = 275, refresh = 0.26, near = 145 },
	{ normal = 72, cheer = 245, reach = 315, refresh = 0.20, near = 195 },
}
local REACTIONS = {
	Arrival = { duration = 3.65, energy = 0.59 },
	Goal = { duration = 4.1, energy = 0.96 },
	Save = { duration = 1.65, energy = 0.64 },
	Post = { duration = 1.55, energy = 0.56 },
	Chance = { duration = 1.45, energy = 0.48 },
	Fulltime = { duration = 3.8, energy = 0.77 },
}

local function closer(a, b)
	return a.distance < b.distance
end

function CrowdMotion.new(settings)
	return setmetatable({
		settings = settings,
		time = 0,
		carry = 0,
		groups = {},
		active = {},
		candidates = {},
		parts = {},
		poses = {},
		connections = {},
	}, CrowdMotion)
end

function CrowdMotion:queue(part, pose)
	table.insert(self.parts, part)
	table.insert(self.poses, pose)
end

function CrowdMotion:flush()
	if #self.parts > 0 then
		workspace:BulkMoveTo(self.parts, self.poses, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(self.parts)
		table.clear(self.poses)
	end
end

function CrowdMotion:resetGroup(group)
	for _, entry in group.parts do
		if entry.part.Parent then
			if entry.arms then
				entry.arms.Levee.Transform = CFrame.identity
				entry.arms.Chant.Transform = CFrame.identity
			end
			self:queue(entry.part, entry.base)
		end
	end
	group.active = false
end

function CrowdMotion:track(section)
	if self.section and self.section:IsDescendantOf(workspace) then
		for _, group in self.groups do
			if group.active then
				self:resetGroup(group)
			end
		end
		self:flush()
	end
	for _, connection in self.connections do
		connection:Disconnect()
	end
	self.section, self.dirty = section, false
	table.clear(self.connections)
	table.clear(self.groups)
	table.clear(self.active)
	table.clear(self.candidates)
	self.view = nil
	if not section then
		return
	end

	local function changed()
		self.dirty = true
	end
	table.insert(self.connections, section.DescendantAdded:Connect(changed))
	table.insert(self.connections, section.DescendantRemoving:Connect(changed))
	for _, stand in section:GetChildren() do
		local detail = stand:FindFirstChild("Detail")
		if not detail then
			continue
		end
		for _, rig in detail:GetChildren() do
			local origin = rig:GetAttribute("Origin")
			if not origin then
				continue
			end
			local group = {
				origin = origin,
				point = origin.Position,
				index = #self.groups + 1,
				family = rig:GetAttribute("Motion"),
				side = rig:GetAttribute("Side"),
				phase = rig:GetAttribute("Phase") or 0,
				parts = {},
				segments = {},
			}
			for _, part in rig:GetChildren() do
				if not part:IsA("BasePart") then
					continue
				end
				if not part:GetAttribute("Stationary") then
					local entry = {
						part = part,
						arms = part:FindFirstChild("Fixe"),
						base = part.CFrame,
						offset = origin:ToObjectSpace(part.CFrame),
					}
					table.insert(group.parts, entry)
					local segment = part:GetAttribute("Segment")
					if segment then
						group.segments[segment] = entry
					end
				end
			end
			table.insert(self.groups, group)
		end
	end
end

function CrowdMotion:react(state)
	if state.phase == "Menu" or state.phase == "Preparing" then
		self.arriving = state.phase == "Preparing"
		self.event, self.replay, self.miss, self.reaction = nil, nil, nil, nil
		self.reactionKind = nil
		self.homeScore, self.awayScore = nil, nil
		return
	end

	local replay, miss = state.replay, state.missReaction
	local newEvent = self.event ~= state.event
	local newReplay = replay and self.replay ~= replay.id
	local newMiss = miss and self.miss ~= miss.id
	local score = state.score
	local home, away = if score then score[1] else 0, if score then score[2] else 0
	local kind, side
	if self.arriving and state.phase == "Kickoff" and (not state.scene or state.scene.stage == "Walkout") then
		kind, self.arriving = "Arrival", false
	elseif newEvent and state.phase == "Goal" then
		kind = "Goal"
		side = (state.goalCelebration and state.goalCelebration.side) or (state.scene and state.scene.side)
		if not side and self.homeScore then
			side = if home > self.homeScore then "H" elseif away > self.awayScore then "A" else nil
		end
	elseif newEvent and state.phase == "Shootout" and state.shootout and state.shootout.stage == "Result" then
		local takerSide = state.shootout.side
		if state.cue == "goal" then
			kind, side = "Goal", takerSide
		elseif state.cue == "save" then
			kind, side = "Save", if takerSide == "H" then "A" else "H"
		end
	elseif newEvent and state.phase == "Fulltime" then
		kind = "Fulltime"
		side = (state.shootout and state.shootout.winner)
			or (if home == away then nil elseif home > away then "H" else "A")
	elseif newReplay and REACTIONS[replay.kind] then
		kind, side = replay.kind, replay.side
	elseif newEvent and state.cue == "save" then
		kind = "Save"
	elseif newMiss then
		kind = "Chance"
	end

	self.event = state.event
	if state.phase == "Playing" then
		self.arriving = false
	end
	self.homeScore, self.awayScore = home, away
	if replay then
		self.replay = replay.id
	end
	if miss then
		self.miss = miss.id
	end
	local reaction = kind and REACTIONS[kind]
	if
		reaction
		and (
			self.reactionKind ~= "Goal"
			or self.time - self.reactAt >= 4.1
			or kind == "Goal"
			or kind == "Fulltime"
			or state.phase == "Shootout"
		)
	then
		self.reaction, self.reactAt = reaction, self.time
		self.reactionKind, self.reactSide = kind, side
		self.reactPressure = if math.abs(home - away) <= 1 then 1 else 0.85
	end
end

function CrowdMotion:energy(group)
	local reaction = self.reaction
	if not reaction then
		return 0
	end
	local elapsed = self.time - self.reactAt
	if elapsed >= reaction.duration then
		self.reaction = nil
		self.reactionKind = nil
		return 0
	end
	-- Cheering reaches the back rows a fraction later.
	local delay = math.min(0.32, group.origin.Position.Y * 0.006 + group.phase % 1 * 0.1)
	local damping = math.clamp((elapsed - delay) * 6, 0, 1) * (1 - (elapsed / reaction.duration) ^ 1.8)
	local supports = not self.reactSide or group.side == self.reactSide
	local response = if supports
		then self.reactPressure
		elseif self.reactionKind == "Goal" or self.reactionKind == "Fulltime" then 0.18
		else 0.48
	return reaction.energy * damping * response
end

function CrowdMotion:animateFan(group, energy)
	local phase = group.phase
	local kop = group.family == "Kop"
	local jump = math.max(
		0,
		math.sin(self.time * 8 + phase * (if kop then 0.29 else 0.75) - group.origin.Position.Y * 0.09)
	)
	local wave = math.sin(self.time * 2.05 + phase)
	local intensity = if kop then 1 else 0.34
	local pose = group.origin
		* CFrame.new(0, (energy * jump * 0.39 + wave * 0.022) * intensity, 0)
		* CFrame.Angles((0.011 * wave + 0.069 * energy * math.sin(phase + self.time * 5)) * intensity, 0, 0)
	for _, entry in group.parts do
		if entry.arms then
			local left = math.sin(self.time * 2.7 + phase)
			local right = math.sin(self.time * 3.1 - phase * 0.71)
			local lift = 1 - energy
			entry.arms.Levee.Transform = CFrame.Angles(-(0.56 + 0.36 * left) * lift, 0, 0)
			entry.arms.Chant.Transform = CFrame.Angles(-(0.86 + 0.48 * right) * lift, 0, 0)
		end
		self:queue(entry.part, pose * entry.offset)
	end
end

function CrowdMotion:animateFlag(group, energy)
	local joint = group.origin
	for index = 1, 4 do
		local entry = group.segments[index]
		if not entry then
			break
		end
		local wave = math.sin(self.time * 3.4 + group.phase - index * 0.98)
		local wing = joint * CFrame.Angles(wave * 0.04, wave * (0.25 + energy * 0.23), wave * 0.07)
		local width = entry.part.Size.X - 0.035
		self:queue(entry.part, wing * CFrame.new(width * 0.5, 0, 0))
		joint = wing * CFrame.new(width, 0, 0)
	end
end

-- Only rebuild the visibility list when it can matter. A world-space margin
-- covers the row width and modest camera movement between two scans.
function CrowdMotion:selectRows(frame, size, fov, budget)
	self.view, self.fov, self.size, self.budget = frame, fov, size, budget
	self.lastReaction, self.scanAt = self.reaction, self.time + budget.refresh
	local vertical = math.tan(math.rad(fov) * 0.5)
	local horizontal = vertical * size.X / math.max(1, size.Y)
	local eye = frame.Position
	table.clear(self.candidates)
	for _, group in self.groups do
		local pos = frame:PointToObjectSpace(group.point)
		local depth = -pos.Z
		if depth > 0 and math.abs(pos.Y) < depth * vertical + 12 and math.abs(pos.X) < depth * horizontal + 18 then
			local distance = (group.point - eye).Magnitude
			if distance < budget.reach then
				local flag = group.family == "Drapeau"
				local kop = group.family == "Kop"
				group.distance = distance - (if flag then 190 elseif kop then 72 else 0)
				group.fast = flag or distance < budget.near or (kop and self.reaction ~= nil)
				table.insert(self.candidates, group)
			end
		end
	end
	table.sort(self.candidates, closer)
	local n = math.min(#self.candidates, if self.reaction then budget.cheer else budget.normal)
	self.scan = (self.scan or 0) + 1
	for i = 1, n do
		self.candidates[i].visited = self.scan
	end
	for _, group in self.active do
		if group.visited ~= self.scan then
			self:resetGroup(group)
		end
	end
	table.clear(self.active)
	table.move(self.candidates, 1, n, 1, self.active)
end

function CrowdMotion:update(state, dt)
	self.time += dt
	if self.state ~= state then
		self.state = state
		self:react(state)
	end
	self.carry += dt
	if self.carry < SAMPLE_INTERVAL then
		return
	end
	self.carry %= SAMPLE_INTERVAL

	local arena = workspace:FindFirstChild("PleinAxeArena")
	local ground = arena and arena:FindFirstChild("Enceinte")
	local section = ground and ground:FindFirstChild("Spectators")
	if self.dirty or section ~= self.section then
		self:track(section)
	end
	local camera = workspace.CurrentCamera
	if state.phase == "Paused" then
		return
	end
	if not camera or state.phase == "Menu" or GuiService.ReducedMotionEnabled then
		if self.view then
			for _, group in self.active do
				self:resetGroup(group)
			end
			table.clear(self.active)
			self.view = nil
			self:flush()
		end
		return
	end
	if self.reaction and self.time - self.reactAt >= self.reaction.duration then
		self.reaction, self.reactionKind = nil, nil
	end
	local budget = budgets[self.settings.quality] or budgets[2]
	local frame = camera.CFrame
	local size = camera.ViewportSize
	local cut = not self.view
		or (frame.Position - self.view.Position).Magnitude > 9
		or frame.LookVector:Dot(self.view.LookVector) < 0.975
	if
		cut
		or self.time >= self.scanAt
		or self.budget ~= budget
		or self.lastReaction ~= self.reaction
		or math.abs(self.fov - camera.FieldOfView) > 4
		or self.size ~= size
	then
		self:selectRows(frame, size, camera.FieldOfView, budget)
	end
	self.frame = (self.frame or 0) + 1
	for _, group in self.active do
		-- Distant spectators keep a lower refresh rate. Flags and waves at
		-- the instant of a goal remain legible even in a wide shot.
		if
			not group.active
			or group.fast
			or (group.index + self.frame) % (if self.reaction then 2 else 3) == 0
		then
			group.active = true
			local energy = self:energy(group) * (state.venueEnergy or 1)
			if group.family == "Drapeau" then
				self:animateFlag(group, energy)
			else
				self:animateFan(group, energy)
			end
		end
	end
	self:flush()
end

return CrowdMotion
