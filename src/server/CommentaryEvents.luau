local CommentaryEvents = {}
CommentaryEvents.__index = CommentaryEvents

local recentLimit = 8
local recentLifetime = 6
local cooldowns = { Counter = 3.8, Dribble = 3.2, Shot = 0.65, Through = 1.15 }
local observeInterval = 0.12
local turnoverWindow = 5.2
local controlGap = 2.4
local counterProgress = 24
local duelRange = 4.8

function CommentaryEvents.new()
	return setmetatable({ serial = 0, items = {}, emittedAt = {} }, CommentaryEvents)
end

function CommentaryEvents:stopPlay()
	self.ownerSide, self.lastControl, self.counter, self.dribble, self.nextObservation = nil, nil, nil, nil, nil
end

function CommentaryEvents:reset()
	table.clear(self.items)
	table.clear(self.emittedAt)
	self:stopPlay()
end

function CommentaryEvents:emit(match, kind: string, intensity: number, details)
	if match.mode ~= "Match" then
		return
	end
	local at = match.time
	local cooldown = cooldowns[kind]
	if cooldown and at - (self.emittedAt[kind] or -math.huge) < cooldown then
		return
	end
	self.emittedAt[kind] = at
	self.serial += 1
	local event = details or {}
	event.id, event.kind, event.intensity = self.serial, kind, intensity
	event.at, event.clock = at, math.floor(match.clock + 0.000001)
	if #self.items >= recentLimit then
		table.remove(self.items, 1)
	end
	table.insert(self.items, event)
	if kind == "Dribble" then
		self.dribble = nil
	end
end

function CommentaryEvents:snapshot(match)
	if match.mode ~= "Match" or match.phase == "Menu" or #self.items == 0 then
		return nil
	end
	local recent = {}
	for _, event in self.items do
		local age = match.time - event.at
		if age <= recentLifetime then
			local copy = table.clone(event)
			copy.age = age
			table.insert(recent, copy)
		end
	end
	return if #recent > 0 then recent else nil
end

function CommentaryEvents:observe(match)
	if match.mode ~= "Match" or match.phase ~= "Playing" then
		return
	end
	local at = match.time
	local owner = match.ball.owner
	if not owner then
		if self.lastControl and at - self.lastControl > controlGap then
			self.ownerSide, self.counter, self.dribble = nil, nil, nil
		end
		return
	end
	local direction = match.attackDir(owner.side)
	local x = owner.pos.X * direction
	if owner.side ~= self.ownerSide then
		local regained = self.ownerSide and self.lastControl and at - self.lastControl <= controlGap
		self.counter = if regained and x <= -8 then { start = x, deadline = at + turnoverWindow } else nil
		self.ownerSide = owner.side
	end
	self.lastControl = at
	local counter = self.counter
	if counter then
		if at > counter.deadline then
			self.counter = nil
		elseif x >= 8 and x - counter.start >= counterProgress then
			self.counter = nil
			self:emit(match, "Counter", 2, { side = owner.side, player = owner.name })
		end
	end
	if owner.keeper or at < (self.nextObservation or 0) then
		return
	end
	self.nextObservation = at + observeInterval
	local duel = self.dribble
	if duel and duel.owner == owner and at <= duel.deadline and not duel.defender.sentOff then
		local moved = (owner.pos - duel.origin).Magnitude
		local lead = (owner.pos.X - duel.defender.pos.X) * direction
		if moved >= 4 and lead >= 3 and (owner.pos - duel.defender.pos).Magnitude >= duelRange + 0.3 then
			self:emit(match, "Dribble", 2, { side = owner.side, player = owner.name, other = duel.defender.name })
			self.dribble = nil
		end
		return
	end
	self.dribble = nil
	if owner.vel.Magnitude < 5 then
		return
	end
	for _, defender in match:team(if owner.side == "H" then "A" else "H") do
		local gap = defender.pos - owner.pos
		if
			not defender.sentOff
			and not defender.keeper
			and gap.X * direction >= -0.5
			and gap.Magnitude <= duelRange
		then
			self.dribble = { owner = owner, defender = defender, origin = owner.pos, deadline = at + 1.45 }
			return
		end
	end
end

return CommentaryEvents
