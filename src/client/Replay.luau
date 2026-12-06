local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local Skeleton = require(Shared.FootballerSkeleton)
local Replay = {}
Replay.__index = Replay

local SAMPLE_INTERVAL = 1 / 18
local HISTORY_SECONDS = 1.80
local START_DELAY = 0.20
local PLAYBACK_SECONDS = 2.10
local PLAYER_LIMIT = 14

local function rigParts(model: Model)
	local parts = {}
	for _, item in model:GetChildren() do
		if item:IsA("BasePart") and (item.Anchored or item:GetAttribute("PoseIndex")) then
			table.insert(parts, item)
		end
	end
	return parts
end

local function prepareClone(clone: Instance)
	for _, item in clone:GetDescendants() do
		if item:IsA("BasePart") then
			item.CanCollide = false
			item.CanTouch = false
			item.CanQuery = false
			item.LocalTransparencyModifier = 0
		elseif item:IsA("BillboardGui") or item:IsA("BaseScript") then
			item:Destroy()
		end
	end
end

function Replay.new()
	return setmetatable({
		time = 0,
		frames = {},
		phase = "Menu",
		partsByModel = setmetatable({}, { __mode = "k" }),
	}, Replay)
end

function Replay:record(ball: BasePart, players: Instance, forced: boolean?)
	local frames = self.frames
	local previous = frames[#frames]
	if previous and self.time - previous.time < (if forced then 0.0001 else SAMPLE_INTERVAL) then
		return
	end
	local transforms, models = {}, {}
	for _, item in players:GetChildren() do
		if item:IsA("Model") and item.PrimaryPart then
			local parts = self.partsByModel[item]
			if not parts then
				parts = rigParts(item)
				self.partsByModel[item] = parts
			end
			models[item] = item.PrimaryPart.Position
			for _, part in parts do
				transforms[part] = part.CFrame
			end
		end
	end
	table.insert(frames, { time = self.time, ball = ball.CFrame, transforms = transforms, models = models })
	while #frames > 2 and frames[2].time < self.time - HISTORY_SECONDS do
		table.remove(frames, 1)
	end
end

function Replay:hide(subject: Instance, anchor: BasePart)
	local function hideItem(item)
		if item:IsA("BasePart") then
			self.hiddenParts[item] = item.LocalTransparencyModifier
			item.LocalTransparencyModifier = 1
		elseif item:IsA("BillboardGui") or item:IsA("SurfaceGui") then
			self.hiddenGui[item] = { adornee = item.Adornee }
			item.Adornee = anchor
		end
	end
	hideItem(subject)
	for _, item in subject:GetDescendants() do
		hideItem(item)
	end
end

function Replay:release()
	if not self.scene then
		return
	end
	for part, modifier in self.hiddenParts do
		if part.Parent then
			part.LocalTransparencyModifier = modifier
		end
	end
	for gui, previous in self.hiddenGui do
		if gui.Parent then
			gui.Adornee = previous.adornee
		end
	end
	self.scene:Destroy()
	self.scene, self.hiddenParts, self.hiddenGui = nil, nil, nil
	self.destinations, self.sources, self.transforms, self.rigs = nil, nil, nil, nil
end

function Replay:skip(): boolean
	if not self.startAt and not self.scene then
		return false
	end
	self.startAt = nil
	self:release()
	return true
end

function Replay:begin(ball: BasePart, players: Instance, duration: number?, history: number?)
	local first, last = self.frames[1], self.frames[#self.frames]
	if not first or last.time - first.time < 0.18 then
		return
	end
	local clone = ball:Clone()
	if not clone then
		return
	end
	local scene = Instance.new("Folder")
	scene.Name = "PleinAxeReplay"
	prepareClone(clone)
	clone.CanCollide, clone.CanTouch, clone.CanQuery = false, false, false
	clone.LocalTransparencyModifier = 0
	clone.CFrame, clone.Parent = first.ball, scene
	local destinations, sources, rigs = { clone }, {}, {}
	local shortlist = {}
	for model, position in last.models do
		if model.Parent == players then
			local final = (position - last.ball.Position).Magnitude
			local initial = ((first.models[model] or position) - first.ball.Position).Magnitude
			table.insert(shortlist, { model = model, distance = math.min(initial, final) })
		end
	end
	table.sort(shortlist, function(a, b)
		return a.distance < b.distance
	end)
	for i = 1, math.min(PLAYER_LIMIT, #shortlist) do
		local source = shortlist[i].model
		local copy = source:Clone()
		if copy then
			Skeleton.detach(copy)
			prepareClone(copy)
			local byName, visited = {}, {}
			for _, target in rigParts(copy) do
				local named = byName[target.Name] or {}
				byName[target.Name] = named
				table.insert(named, target)
			end
			for _, part in self.partsByModel[source] do
				local name = part.Name
				local index = (visited[name] or 0) + 1
				visited[name] = index
				local target = byName[name] and byName[name][index]
				if target then
					table.insert(destinations, target)
					sources[#destinations] = part
				end
			end
			copy.Parent = scene
			table.insert(rigs, copy)
		end
	end
	local anchor = Instance.new("Part")
	anchor.Name = "Masque local"
	anchor.Anchored = true
	anchor.CanCollide, anchor.CanTouch, anchor.CanQuery = false, false, false
	anchor.Transparency = 1
	anchor.Position = Vector3.new(0, -2000, 0)
	anchor.Parent = scene
	self.scene, self.hiddenParts, self.hiddenGui = scene, {}, {}
	self:hide(ball, anchor)
	self:hide(players, anchor)
	self.destinations, self.sources, self.transforms = destinations, sources, table.create(#destinations)
	self.rigs = rigs
	self.startedAt, self.cursor = self.time, 1
	self.playbackDuration = duration or PLAYBACK_SECONDS
	self.playbackFrom = if history then math.max(first.time, last.time - history) else first.time
	self.goalSide = if last.ball.Position.X >= 0 then 1 else -1
	self.cameraSide = if first.ball.Position.Z >= 40 then -1 else 1
	scene.Parent = workspace
end

function Replay:play()
	local elapsed = self.time - self.startedAt
	if elapsed >= self.playbackDuration then
		self:release()
		return nil
	end
	local frames = self.frames
	local last = frames[#frames]
	local timestamp = self.playbackFrom + (last.time - self.playbackFrom) * (elapsed / self.playbackDuration)
	local cursor = self.cursor
	while cursor < #frames - 1 and frames[cursor + 1].time < timestamp do
		cursor += 1
	end
	self.cursor = cursor
	local left, right = frames[cursor], frames[cursor + 1]
	local factor = math.clamp((timestamp - left.time) / (right.time - left.time), 0, 1)
	local ball = left.ball:Lerp(right.ball, factor)
	self.transforms[1] = ball
	for i = 2, #self.destinations do
		local source = self.sources[i]
		local before, after = left.transforms[source], right.transforms[source]
		self.transforms[i] = if before and after
			then before:Lerp(after, factor)
			else before or after or source.CFrame
	end
	workspace:BulkMoveTo(self.destinations, self.transforms, Enum.BulkMoveMode.FireCFrameChanged)
	for _, rig in self.rigs do
		Skeleton.update(rig)
	end
	return ball.Position, self.goalSide, self.cameraSide
end

function Replay:update(dt: number, phase: string, ball: BasePart?, players: Instance?, enabled: boolean, state)
	self.time += dt
	if not enabled or not ball or not players then
		self:release()
		table.clear(self.frames)
		self.startAt, self.phase, self.highlightAt, self.chanceAt, self.goalWaiting = nil, phase, nil, nil, nil
		return nil
	end
	local previousPhase = self.phase
	self.phase = phase
	local goalScene = phase == "Goal" and state and state.scene and state.scene.kind == "Goal"
	if goalScene then
		if previousPhase == "Playing" then
			self:record(ball, players, true)
		end
		self.goalWaiting, self.angle, self.startAt = true, "goal", nil
		return nil
	elseif self.goalWaiting then
		self.goalWaiting = nil
		if phase == "Goal" then
			-- Use only the frames recorded during the play that produced the goal.
			local duration = Constants.Celebration.ReplayDuration - 0.14
			self:begin(ball, players, duration, duration * 0.82)
		end
	end
	if phase == "Playing" then
		if previousPhase ~= phase then
			self:release()
			table.clear(self.frames)
			table.clear(self.partsByModel)
		end
		self:record(ball, players)
		if state and state.event ~= self.lastEvent then
			self.lastEvent = state.event
			if state.cue == "save" or state.cue == "skill" then
				self.highlightAt = self.time
			end
			if state.cue == "shoot" and math.abs(ball.Position.X) >= 70 then
				self.chanceAt = self.time
			end
		end
		local contact = ball:GetAttribute("ContactSequence")
		if contact ~= self.lastContact then
			self.lastContact = contact
			if ball:GetAttribute("ContactKind") == "post" then
				self.highlightAt = self.time
			end
		end
	elseif
		phase == "Goal" or (state and state.restart and not state.restart.ready and not state.restart.opening)
	then
		if previousPhase == "Playing" then
			local decision = state and state.decision
			local blocked = (decision and decision.kind ~= "Advantage")
				or (state and state.scene and state.scene.kind == "Miss")
			local important = phase == "Goal"
				or (not blocked and self.highlightAt and self.time - self.highlightAt < 1.4)
				or (
					not blocked
					and state
					and state.restart
					and state.restart.kind == "GoalKick"
					and self.chanceAt
					and self.time - self.chanceAt < 1.0
				)
			self.highlightAt = nil
			self.chanceAt = nil
			if important then
				self.startAt = self.time + (if phase == "Goal" then START_DELAY else 0)
				self.angle = if phase == "Goal" then "goal" else "touchline"
			end
		end
		if self.startAt and self.time >= self.startAt then
			self.startAt = nil
			self:record(ball, players, true)
			self:begin(ball, players)
		end
		if self.scene then
			return self:play()
		end
		return nil
	else
		self:release()
		table.clear(self.frames)
	end
	self.startAt = nil
	return nil
end

return Replay
