local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Catalog = require(Shared.AcademyCatalog)
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)
local Footballers = require(script.Parent.Footballers)
local Rules = require(script.Parent.Rules)

local Field = Constants.Field
local ControlHeight = Constants.Ball.ControlHeight
local Tune = Constants.Academy
local Academy = {}
Academy.__index = Academy

local warm = Color3.fromRGB(253, 166, 65)
local mint = Color3.fromRGB(72, 246, 199)
local snow = Color3.fromRGB(244, 249, 246)
local courses = {
	movement = { { -48, -19 }, { -34, -9 }, { -30, 8 }, { -13, 14 } },
	sprint = { { -49, -30 }, { -21, -28 }, { -9, -9 }, { 20, 2 } },
	carry = { { -47, 22 }, { -35, 18 }, { -25, 30 }, { -12, 35 } },
	slalom = { { -45, -1 }, { -30, -10 }, { -16, 1 }, { -2, -10 }, { 12, 1 } },
}
local receives = { short_pass = true, through = true, throw_in = true, goal_kick = true }
local lofted = { long_pass = true, cross = true, corner = true }
local finishers = {
	power_shot = true,
	precision = true,
	finesse = true,
	chip = true,
	one_on_one = true,
	free_kick = true,
	penalty = true,
	free = true,
}
local defenders = { standing = true, sliding = true, jockey = true, shield = true, intercept = true }
local shotKinds = { shoot = true, finesse = true, lob = true }
local expected = {
	short_pass = { pass = true },
	through = { through = true },
	long_pass = { clear = true, cross = true, lob = true },
	cross = { cross = true },
	power_shot = { shoot = true },
	precision = { shoot = true },
	finesse = { finesse = true },
	chip = { lob = true },
	one_on_one = shotKinds,
	free = shotKinds,
	free_kick = shotKinds,
	penalty = shotKinds,
	throw_in = { throw = true },
	goal_kick = { pass = true, clear = true, cross = true },
	corner = { cross = true },
}
local medalRank = { bronze = 1, silver = 2, gold = 3 }

local function xz(x, z)
	return Math.point(x, z)
end

local function distance(a, b)
	return Math.planar(a - b).Magnitude
end

local function piece(parent, label, size, cf, color, shape)
	local part = Instance.new("Part")
	part.Name, part.Size, part.CFrame, part.Color = label, size, cf, color
	part.Shape = shape or Enum.PartType.Block
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow =
		true, false, false, false, false
	part.Parent = parent
	return part
end

local function cone(parent, at)
	piece(parent, "Base du plot", Vector3.new(0.81, 0.1, 0.81), CFrame.new(at + Vector3.yAxis * 0.054), warm)
	for bevel = 0, 3 do
		local width = 0.62 - bevel * 0.12
		piece(
			parent,
			"Plot",
			Vector3.new(width, 0.25, width),
			CFrame.new(at + Vector3.yAxis * (0.18 + bevel * 0.25)),
			if bevel == 1 then snow else warm
		)
	end
end

local function disk(parent, at, radius)
	local marker = piece(
		parent,
		"Zone d’exercice",
		Vector3.new(0.055, radius * 2, radius * 2),
		CFrame.new(at + Vector3.yAxis * 0.04) * CFrame.Angles(0, 0, math.pi / 2),
		mint,
		Enum.PartType.Cylinder
	)
	marker.Transparency = 0.72
	return marker
end

local function position(actor, point, toward)
	actor.pos, actor.base = point, point
	actor.face = Math.unit(toward and toward - point or Vector3.xAxis, Vector3.xAxis)
	actor.vel, actor.intent = Vector3.zero, Vector3.zero
	actor.lookAt = nil
	actor.sprint, actor.protect, actor.jockey, actor.stamina = false, false, false, 1
	actor.kickAt, actor.tackleAt, actor.saveAt, actor.stunUntil, actor.slideUntil = nil, nil, nil, nil, nil
	actor.actionEnd, actor.action = nil, nil
end

local function keepRoster(match, home, away)
	local active = table.clone(home)
	for _, actor in away do
		table.insert(active, actor)
	end
	for _, actor in match.actors do
		if not table.find(active, actor) and actor.visual then
			actor.visual.model:Destroy()
		end
	end
	match.home, match.away, match.actors = home, away, active
end

function Academy.new(match, id: string, records)
	if id == Catalog.IntroId then
		return require(script.Parent.FirstMatch).new(match, position, keepRoster)
	end
	local tutorial = id == Catalog.TutorialId
	local definition = if tutorial
		then Catalog.Tutorial
		elseif id == Catalog.FreeId then Catalog.Free
		else Catalog.ById[id]
	if not definition then
		return nil
	end

	local self = setmetatable({
		match = match,
		definition = definition,
		id = id,
		tutorial = tutorial,
		free = id == Catalog.FreeId,
		lead = match.home[11],
		partner = match.home[8],
		alternate = match.home[5],
		homeKeeper = match.home[1],
		guard = match.away[1],
		rival = match.away[5],
		spare = match.away[8],
		records = records or {},
		progress = 0,
		faults = 0,
		phase = "Active",
		feedback = "",
		beganAt = match.time,
		setupAt = match.time,
		held = 0,
		obstacles = {},
	}, Academy)
	local home = { self.lead }
	local away = {}
	if tutorial then
		table.insert(home, self.partner)
		table.insert(away, self.rival)
	elseif id == "goal_kick" then
		home = { self.homeKeeper, self.partner }
		self.lead = self.homeKeeper
	elseif receives[id] or lofted[id] or id == "switch" then
		table.insert(home, self.partner)
		if id == "switch" then
			table.insert(home, self.alternate)
		end
	end
	if id == "chip" or id == "one_on_one" or id == "free_kick" or id == "penalty" or self.free then
		table.insert(away, self.guard)
	else
		self.guard = nil
	end
	if defenders[id] or id == "free_kick" then
		table.insert(away, self.rival)
		if id == "intercept" or id == "free_kick" then
			table.insert(away, self.spare)
		end
	end
	keepRoster(match, home, away)
	if match.arena.model then
		local folder = Instance.new("Folder")
		folder.Name = "Academy"
		folder.Parent = match.arena.model
		self.folder = folder
	end
	self:prepare(match)
	return self
end

function Academy:isActive()
	return self.phase == "Active" and self.nextAt == nil
end

function Academy:canSwitch()
	return not self.tutorial or (self.lesson.id == "switch" and self:isActive())
end

function Academy:destroy()
	if self.folder then
		self.folder:Destroy()
	end
end

function Academy:drawTarget(at, radius)
	self.zone, self.zoneRadius = at, radius
	if self.marker then
		self.marker:Destroy()
	end
	if self.folder then
		self.marker = disk(self.folder, at, radius)
		if not courses[self.id] then
			for _, sign in { -1, 1 } do
				local offset = xz(0, radius * sign)
				piece(
					self.marker,
					"Repère",
					Vector3.new(1.38, 0.12, 0.28),
					CFrame.new(at + offset + Vector3.yAxis * 0.09),
					mint
				)
			end
		end
	end
end

function Academy:prepareCourse(match, course)
	local previous = course[self.progress]
	local start = if previous then xz(previous[1], previous[2]) else xz(course[1][1] - 11, course[1][2])
	position(self.lead, start)
	self.obstacles = {}
	for index, point in course do
		local center = xz(point[1], point[2])
		for _, sign in { -1, 1 } do
			local post = center + xz(0, sign * Tune.GatePost)
			if self.folder then
				cone(self.folder, post)
			end
			if self.id == "slalom" then
				table.insert(self.obstacles, post)
			end
		end
		if self.id == "slalom" and index < #course then
			local nextPoint = course[index + 1]
			local barrier = xz((point[1] + nextPoint[1]) * 0.5 + 2.4, nextPoint[2] * 0.58 - point[2] * 0.42)
			table.insert(self.obstacles, barrier)
			if self.folder then
				cone(self.folder, barrier)
			end
		end
	end
	local nextPoint = course[self.progress + 1]
	self:drawTarget(xz(nextPoint[1], nextPoint[2]), Tune.GateDepth)
	local ballStart = if self.id == "carry" or self.id == "slalom" then start + xz(0.7, 0) else start - xz(9, 0)
	match.ball:reset(ballStart)
	if self.id == "carry" or self.id == "slalom" then
		match.ball:take(self.lead, match.time)
	end
end

function Academy:preparePass(match, variation)
	local id = if self.lesson then self.lesson.id else self.id
	local start, target
	if id == "short_pass" then
		start = xz(-33, -8 * variation)
		target = start + xz(15 + self.progress * 2, 8 * variation)
	elseif id == "through" then
		start = xz(-12, -9 * variation)
		target = xz(2, 2 * variation)
		if self.tutorial then
			start = xz(-12, 2 * variation)
			self.runLimit = target + xz(10, 0)
		else
			self.runLimit = target + xz(24, 2 * variation)
		end
	elseif id == "long_pass" then
		start, target = xz(-35, -24 * variation), xz(2, -2 * variation)
	elseif id == "cross" then
		start, target = xz(80, 38 * variation), xz(91, 4 * variation)
	elseif id == "corner" then
		start, target = xz(Field.HalfLength - 1, Field.HalfWidth - 0.9), xz(92, 22)
	elseif id == "throw_in" then
		start, target = xz(-8, -Field.HalfWidth + 0.3), xz(6.5, -Field.HalfWidth + 15.0)
	else
		start, target = xz(-Field.HalfLength + 10, 7), xz(-Field.HalfLength + 33, 17 * variation)
	end
	position(self.lead, start, target)
	position(self.partner, target, start)
	local zone = if id == "through" then target + xz(if self.tutorial then 6 else 10, 0) else target
	self:drawTarget(zone, if lofted[id] then 7 else 4.65)
	self.expectedReceiver = self.partner
	if id == "corner" or id == "throw_in" or id == "goal_kick" then
		local restartKind = if id == "corner" then "Corner" elseif id == "throw_in" then "Touch" else "GoalKick"
		match:queueRestart(restartKind, "H", start, 0.8, false)
	else
		match.ball:reset(start + self.lead.face * 0.7)
		match.ball:take(self.lead, match.time)
	end
end

function Academy:prepareShot(match, variation)
	local id = self.id
	local x = if id == "free_kick"
		then 75
		elseif id == "penalty" then Field.HalfLength - Field.PenaltyDistance
		elseif id == "one_on_one" or self.free then 64
		else 82
	local z = if id == "penalty"
		then 0
		elseif id == "finesse" or id == "free_kick" then 11 * variation
		else 6 * variation
	local start = xz(x, z)
	local aimZ = if id == "power_shot" then 5.3 * variation elseif id == "finesse" then -5 * variation else 0
	local target = xz(Field.HalfLength, aimZ)
	local sideWindows = id == "penalty" or id == "one_on_one" or id == "free_kick"
	if sideWindows then
		self.zone, self.zoneRadius = target - xz(2, 0), Field.GoalHalfWidth
		if self.folder then
			for _, sign in { -1, 1 } do
				local window = self.zone + xz(0, sign * Field.GoalHalfWidth * 0.60)
				disk(self.folder, window, Tune.GoalWindow).Name = "Angle du but"
			end
		end
	else
		self:drawTarget(target - xz(2, 0), if aimZ == 0 then 6.5 else 4.5)
	end
	self.goalZ = aimZ
	position(self.lead, start, target)
	if self.guard then
		local guardX = if id == "chip"
			then Field.HalfLength - 11
			elseif id == "one_on_one" or self.free then Field.HalfLength - 4.5
			else Field.HalfLength - 0.9
		position(self.guard, xz(guardX, 0), start)
	end
	if id == "free_kick" then
		local mid = start:Lerp(target, 0.66)
		position(self.rival, mid + xz(0, 1.4), start)
		position(self.spare, mid - xz(0, 1.4), start)
		match:queueRestart("FreeKick", "H", start, 0.8, false)
	elseif id == "penalty" then
		match:queueRestart("Penalty", "H", start, 0.8, false)
	else
		match.ball:reset(start + self.lead.face * 0.75)
		match.ball:take(self.lead, match.time)
	end
end

function Academy:prepareDefense(match, variation)
	local id = self.id
	local start, other, ballOwner
	if id == "intercept" then
		start, other = xz(-20, -8 * variation), xz(0, 9 * variation)
		position(self.spare, xz(-39, 9 * variation), other)
		self:drawTarget(xz(-21, 9 * variation), 3.2)
		self.releaseAt = match.time + 1.72
		ballOwner = self.rival
	elseif id == "shield" then
		start, other = xz(-7, 5 * variation), xz(-19, 9 * variation)
		self:drawTarget(start, 5.1)
		ballOwner = self.lead
	else
		start = xz(-18, 5 * variation)
		other = if id == "sliding" then xz(-10, 9 * variation) else xz(-11.5, 6 * variation)
		self:drawTarget(other, 3.4)
		ballOwner = self.rival
	end
	position(self.lead, start, if id == "shield" then start + Vector3.xAxis else other)
	position(self.rival, other, start)
	match.ball:reset(ballOwner.pos + ballOwner.face * 0.7)
	match.ball:take(ballOwner, match.time)
end

function Academy:prepareSwitch(match, variation)
	local start = xz(-23, 0)
	position(self.lead, start)
	position(self.partner, xz(-9, -13), start)
	position(self.alternate, xz(-9, 13), start)
	self.switchTarget = if variation > 0 then self.partner else self.alternate
	self:drawTarget(self.switchTarget.pos, 3.2)
	match.ball:reset(xz(20, self.switchTarget.pos.Z))
end

function Academy:prepareTutorial(match)
	self.lessonIndex = self.progress + 1
	local lesson = self.definition.steps[self.lessonIndex]
	self.lesson = lesson
	match:cancelKick()
	for _, actor in match.actors do
		actor.pendingTackle, actor.pendingFeint, actor.feintAt = nil, nil, nil
	end
	position(self.partner, xz(-Field.HalfLength + 6, Field.HalfWidth - 5))
	position(self.rival, xz(-Field.HalfLength + 6, -Field.HalfWidth + 5))
	local start = xz(-43, 0)
	local id = lesson.id
	if id == "through" or id == "cross" then
		self:preparePass(match, 1)
		return
	elseif id == "precision" then
		start = xz(Field.HalfLength - 10, 0)
		self.goalZ = 5.5
		position(self.lead, start, xz(Field.HalfLength, 0))
		self:drawTarget(xz(Field.HalfLength - 1.6, self.goalZ), 3.4)
	elseif id == "short_pass" then
		local target = start + xz(13, 0)
		position(self.lead, start, target)
		position(self.partner, target, start)
		self.expectedReceiver = self.partner
		self:drawTarget(target, 4.65)
	elseif id == "power_shot" then
		start = xz(Field.HalfLength - 18, 0)
		self.goalZ = 0
		position(self.lead, start, xz(Field.HalfLength, 0))
		self:drawTarget(xz(Field.HalfLength - 2, 0), 5)
	elseif id == "switch" or id == "standing" then
		local rivalSpot = start + xz(if id == "switch" then 17 else 5.2, 0)
		position(self.lead, start, rivalSpot)
		position(self.rival, rivalSpot, start)
		if id == "switch" then
			position(self.partner, start + xz(11, -3), rivalSpot)
		end
		self:drawTarget(if id == "switch" then self.partner.pos else rivalSpot, Tune.GateDepth)
	else
		local ahead = if id == "sprint" then 19 elseif id == "feint" then 0 else 11
		local target = start + xz(ahead, if id == "movement" then 4 else 0)
		position(self.lead, start, if ahead > 0 then target else start + Vector3.xAxis)
		self:drawTarget(target, Tune.GateDepth)
	end
	if id == "movement" or id == "sprint" then
		match.ball:reset(self.rival.pos)
	else
		local owner = if id == "switch" or id == "standing" then self.rival else self.lead
		match.ball:reset(owner.pos + owner.face * 0.7)
		match.ball:take(owner, match.time)
	end
end

function Academy:prepare(match)
	self.goalRoll = nil
	self.setupAt, self.flight, self.nextAt, self.releaseAt = match.time, nil, nil, nil
	self.lastObstacle, self.expectedReceiver, self.held = nil, nil, 0
	self.lostAt = nil
	self.feedback = ""
	match.phase, match.message = "Playing", ""
	match.restart, match.offside, match.reception, match.shotSide = nil, nil, nil, nil
	match:clearInput()
	if self.folder then
		self.folder:ClearAllChildren()
	end
	self.marker = nil
	local id = self.id
	local variation = if self.progress % 2 == 0 then 1 else -1
	if self.tutorial then
		self:prepareTutorial(match)
	elseif courses[id] then
		self:prepareCourse(match, courses[id])
	elseif receives[id] or lofted[id] then
		self:preparePass(match, variation)
	elseif finishers[id] then
		self:prepareShot(match, variation)
	elseif defenders[id] then
		self:prepareDefense(match, variation)
	else
		self:prepareSwitch(match, variation)
	end
	if not match.restart then
		match:select(self.lead, 1.4)
	end
end

function Academy:finish(match, completed)
	self.phase = if completed then "Completed" else "Failed"
	self.finishedAt = match.time
	match:clearInput()
	if not self.goalRoll then
		match.ball.vel = Vector3.zero
	end
	for _, actor in match.actors do
		actor.vel, actor.intent = Vector3.zero, Vector3.zero
	end
	if self.tutorial then
		self.feedback = "Parcours guidé terminé."
		return
	end
	if not completed then
		match.restart, match.phase = nil, "Playing"
		self.feedback = "Temps écoulé. Recommence pour améliorer ton résultat."
		return
	end
	local elapsed = math.round((match.time - self.beganAt) * 100) / 100
	local item = self.definition
	self.medal = if elapsed <= item.gold and self.faults == 0
		then "gold"
		elseif elapsed <= item.silver and self.faults <= 2 then "silver"
		else "bronze"
	self.feedback = "Objectif atteint."
	local old = self.records[self.id]
	if
		not old
		or medalRank[self.medal] > medalRank[old.medal]
		or (self.medal == old.medal and elapsed < old.time)
	then
		self.records[self.id] = { medal = self.medal, time = elapsed }
		self.feedback = "Nouveau record personnel."
	end
end

function Academy:outcome(match, success, feedback)
	if not self:isActive() then
		return
	end
	self.feedback = feedback
	if success then
		self.progress += 1
	else
		self.faults += 1
	end
	if not self.free and self.progress >= self.definition.target then
		self:finish(match, true)
		return
	end
	self.nextAt = match.time + (if self.tutorial then Tune.TutorialCueTime else 0.8)
	self.flight = nil
	match:clearInput()
	if not self.goalRoll then
		match.ball.vel = Vector3.zero
	end
	for _, actor in match.actors do
		actor.vel, actor.intent = Vector3.zero, Vector3.zero
	end
end

function Academy:checkTime(match, dt)
	if self.goalRoll and dt then
		if self.goalRoll.reset == match.ball.resetCount and match.time < self.goalRoll.untilTime then
			match.ball:stepGoal(self.goalRoll.side, match.time, dt)
		else
			self.goalRoll = nil
		end
	end
	if self.phase == "Active" and self.definition.limit and match.time - self.beganAt >= self.definition.limit then
		self:finish(match, false)
	end
	return self.phase ~= "Active"
end

function Academy:onKick(match, actor, kind, power, _, restartKind, automatic)
	if actor.side ~= "H" or not self:isActive() then
		return
	end
	local id = if self.lesson then self.lesson.id else self.id
	local permitted = expected[id]
	if not permitted then
		return
	end
	if automatic then
		self:outcome(
			match,
			false,
			"Remise automatique. Joue la prochaine tentative avant la fin du compte à rebours."
		)
		return
	end
	if not permitted[kind] then
		self:outcome(match, false, "Utilise la commande indiquée pour cet exercice.")
		return
	end
	local wantedRestart = ({
		free_kick = "FreeKick",
		corner = "Corner",
		penalty = "Penalty",
		throw_in = "Touch",
		goal_kick = "GoalKick",
	})[id]
	if wantedRestart and wantedRestart ~= restartKind then
		return
	end
	if id == "power_shot" and not self.tutorial and (power < 0.31 or power > 0.79) then
		self:outcome(match, false, "Relâche le tir entre environ un tiers et trois quarts de la jauge.")
		return
	end
	if self.id == "one_on_one" and actor.pos.X < Field.HalfLength - 28 then
		self:outcome(match, false, "Avance balle au pied pour ouvrir l’angle avant de frapper.")
		return
	end
	self.flight = { from = actor, started = match.time, start = match.ball.pos, peak = match.ball.pos.Y }
end

function Academy:onTackle(match, actor, slide, successful)
	local id = if self.lesson then self.lesson.id else self.id
	if actor.side ~= "H" or not self:isActive() or (id ~= "standing" and id ~= "sliding") then
		return
	end
	if match.restart and match.restart.side == "A" then
		match.restart, match.phase = nil, "Playing"
		self:outcome(match, false, "Faute. Approche par le côté où se trouve le ballon.")
	elseif successful and match.ball.owner == actor then
		local correct = slide == (id == "sliding")
		self:outcome(
			match,
			correct,
			if correct then "Ballon récupéré." else "Essaie le type de tacle demandé."
		)
	end
end

function Academy:onFeint(match, actor)
	if self.lesson and self.lesson.id == "feint" and actor == self.lead and self:isActive() then
		self:outcome(match, true, "Geste technique réussi.")
	end
end

function Academy:onSwitch(match, old, selected, direction)
	if self.lesson and self.lesson.id == "switch" and selected == self.partner and self:isActive() then
		self:outcome(match, true, "Tu contrôles maintenant le coéquipier indiqué.")
		return
	end
	if self.id ~= "switch" or not self:isActive() or old == selected then
		return
	end
	local towardTarget = Math.unit(self.switchTarget.pos - old.pos)
	local correct = selected == self.switchTarget and Math.unit(direction):Dot(towardTarget) >= 0.62
	self:outcome(
		match,
		correct,
		if correct then "Bon joueur sélectionné." else "Oriente d’abord la sélection vers le repère."
	)
end

local function chaseLooseBall(rival, ball)
	local offset = Math.planar(ball.pos - rival.pos)
	local lead = math.clamp(offset.Magnitude / 56, 0.06, 0.31)
	local intercept = Math.planar(ball.pos + ball.vel * lead)
	rival.intent = Math.limit((intercept - rival.pos) * 0.23, 0.85)
	rival.lookAt = Math.unit(offset, rival.face)
end

function Academy:moveOpponent(match, dt)
	local id = if self.lesson then self.lesson.id else self.id
	local selected, ball = match.selected, match.ball
	if self.guard then
		local drift = if id == "chip" or id == "penalty" then 0 else math.clamp(ball.pos.Z * 0.44, -7, 7)
		self.guard.intent = xz(0, math.clamp((drift - self.guard.pos.Z) * 0.20, -0.5, 0.5))
		self.guard.lookAt = Math.unit(Math.planar(ball.pos - self.guard.pos), -Vector3.xAxis)
		local toward = ball.vel.X
		local gap = self.guard.pos.X - ball.pos.X
		if self.flight and not ball.owner and gap > -0.15 and gap < 4.2 and toward > 9 and ball.pos.Y < 3.45 then
			local at = ball.pos.Z + ball.vel.Z * math.max(0, gap / toward)
			if math.abs(at - self.guard.pos.Z) < (if id == "chip" then 1.25 else 1.75) then
				match:performSave(self.guard, true)
			end
		end
	end
	if id == "through" and self.tutorial and not self.flight and not match.pendingKick then
		-- Wait for the learner. A run must not finish while the instructions are being read.
		self.partner.intent = Vector3.zero
	elseif
		id == "through" and (match.selected ~= self.partner or (self.tutorial and match.input.Magnitude < 0.05))
	then
		self.partner.intent = Math.unit(self.runLimit - self.partner.pos)
			* math.clamp(distance(self.runLimit, self.partner.pos) * 0.20, 0, 0.62)
	elseif id == "intercept" and self.releaseAt and match.time >= self.releaseAt then
		self.releaseAt = nil
		match:performKick(self.rival, "pass", 0.49, self.spare.pos - self.rival.pos, self.spare, 3)
	elseif defenders[id] and id ~= "intercept" and not ball.owner then
		chaseLooseBall(self.rival, ball)
	elseif id == "jockey" then
		local oscillation = math.sin((match.time - self.setupAt) * 1.4)
		self.rival.intent = xz(-0.15, 0.50 * oscillation)
		self.rival.lookAt = Math.unit(selected.pos - self.rival.pos)
	elseif id == "standing" or id == "sliding" then
		self.rival.intent = if match.time - self.setupAt < 1.5
			then xz(-0.24, 0)
			else xz(0, 0.28 * math.sin(match.time * 2))
		self.rival.lookAt = -Vector3.xAxis
	elseif id == "shield" then
		local rival = self.rival
		local offset = selected.pos - rival.pos
		local gap = offset.Magnitude
		local toBall = Math.planar(ball.pos - rival.pos)
		local direction = Math.unit(offset, rival.face)
		rival.lookAt = direction
		rival.intent = Math.unit(offset:Lerp(toBall, 0.3), direction) * math.clamp((gap - 2.45) * 0.26, 0, 0.68)
		local shieldedFromBehind = selected.protect and selected.face:Dot(direction) > 0.35
		if ball.owner == selected and gap < 3.3 and not shieldedFromBehind then
			match:performTackle(rival, false)
		end
	end
	for _, actor in match.actors do
		Footballers.move(actor, dt, match.time, ball.owner == actor)
	end
	Footballers.separate(match.actors)
end

function Academy:courseProgress(match)
	local course = courses[self.id]
	local actor, ball = self.lead, match.ball
	local controlled = self.id == "carry" or self.id == "slalom"
	if controlled then
		if ball.owner ~= actor then
			self.lostAt = self.lostAt or match.time
			if
				match.time - self.lostAt >= Tune.LooseRecoveryTime
				and distance(actor.pos, ball.pos) > Tune.LooseRecoveryDistance
				and ball.vel.Magnitude < 4
			then
				self:outcome(match, false, "Ballon perdu. Reprends au dernier portique franchi.")
			else
				self.feedback = "Récupère le ballon avant de passer au portique suivant."
			end
			return
		elseif self.lostAt then
			self.lostAt = nil
			self.feedback = ""
		end
	end
	local nearbyObstacle
	for _, point in self.obstacles do
		if distance(actor.pos, point) < 1.04 or distance(ball.pos, point) < 0.74 then
			nearbyObstacle = point
			break
		end
	end
	if nearbyObstacle and nearbyObstacle ~= self.lastObstacle then
		self.faults += 1
		self.feedback = "Plot touché. Reprends le portique en le contournant."
	end
	self.lastObstacle = nearbyObstacle
	if distance(actor.pos, self.zone) > self.zoneRadius or nearbyObstacle then
		return
	end
	if math.abs(actor.pos.Z - self.zone.Z) > Tune.GateOpening then
		self.feedback = "Passe entre les deux plots du portique."
		return
	end
	if
		self.id == "sprint"
		and (not actor.sprint or actor.vel.Magnitude < Footballers.runSpeed(actor) * Tune.SprintGateFactor)
	then
		self.feedback = "Franchis ce portique en sprintant."
		return
	end
	if
		controlled
		and (
			ball.owner ~= actor
			or distance(ball.pos, self.zone) > 4.4
			or math.abs(ball.pos.Z - self.zone.Z) > Tune.GatePost
		)
	then
		self.feedback = "Amène aussi le ballon dans le portique."
		return
	end
	self.progress += 1
	if self.progress >= self.definition.target then
		self:finish(match, true)
	else
		self.feedback = "Portique franchi."
		local nextPoint = course[self.progress + 1]
		self:drawTarget(xz(nextPoint[1], nextPoint[2]), self.zoneRadius)
	end
end

function Academy:checkHold(match, dt, boundary)
	local id = self.id
	local actor, ball = self.lead, match.ball
	local direction = self.rival.pos - actor.pos
	local gap = direction.Magnitude
	local toward = Math.unit(direction)
	local failure, hint
	if id == "shield" then
		if ball.owner == self.rival then
			failure = "Ballon perdu. Place ton corps devant le défenseur."
		elseif boundary then
			failure = "Ballon sorti. Reprends dans le rond."
		elseif not ball.owner then
			hint = "Reprends le ballon avant le défenseur."
		elseif distance(actor.pos, self.zone) > self.zoneRadius then
			hint = "Reviens dans le rond avec le ballon."
		elseif gap >= 4.65 then
			hint = "Laisse le défenseur s’approcher."
		elseif not actor.protect then
			hint = "Maintiens Protection."
		elseif actor.face:Dot(toward) >= -0.10 or Math.planar(ball.pos - actor.pos):Dot(toward) > 0.18 then
			hint = "Garde le ballon du côté opposé au défenseur."
		end
	else
		if ball.owner == actor or boundary then
			failure = "Accompagne le porteur sans prendre le ballon."
		elseif not ball.owner then
			hint = "Replace-toi pendant que l’adversaire récupère le ballon."
		elseif not actor.jockey then
			hint = "Maintiens Défense rapprochée."
		elseif gap <= 2.3 then
			hint = "Laisse un peu plus d’espace au porteur."
		elseif gap >= 7.5 then
			hint = "Rapproche-toi du porteur."
		elseif actor.face:Dot(toward) <= 0.50 then
			hint = "Reste face au porteur."
		end
	end
	if failure then
		self.held, self.progress = 0, 0
		self:outcome(match, false, failure)
		return
	end
	self.feedback = hint or (if id == "shield" then "Protection maintenue." else "Distance maîtrisée.")
	self.held = math.clamp(self.held + (if hint then -dt * 0.5 else dt), 0, self.definition.target)
	self.progress = math.floor(self.held)
	if self.held + 0.00001 >= self.definition.target then
		self.held, self.progress = self.definition.target, self.definition.target
		self:finish(match, true)
	end
end

function Academy:checkFlight(match, previous, boundary, side, edge, collected)
	local flight, ball = self.flight, match.ball
	local id = if self.lesson then self.lesson.id else self.id
	if not flight then
		return
	end
	flight.peak = math.max(flight.peak, ball.pos.Y)
	local delayed = match.time - flight.started
	if receives[id] and collected and collected == self.expectedReceiver and delayed > 0.10 then
		local near = distance(ball.pos, self.zone) <= self.zoneRadius + 1.5
		self:outcome(
			match,
			near,
			if near then "Passe reçue dans la zone." else "Vise plus près de la zone de réception."
		)
		return
	end
	if lofted[id] then
		local landed = previous.Y > ControlHeight and ball.pos.Y <= ControlHeight
		if collected or landed then
			local target = if collected
				then ball.pos
				else previous:Lerp(ball.pos, (previous.Y - ControlHeight) / (previous.Y - ball.pos.Y))
			local reached = distance(target, self.zone) <= self.zoneRadius
				and distance(target, flight.start) >= 20
				and flight.peak > 2.5
			self:outcome(
				match,
				reached,
				if reached
					then "Ballon déposé dans la zone."
					else "Dose la passe pour que le ballon retombe dans le rond."
			)
			return
		end
	end
	if finishers[id] and boundary == "Goal" and side == "H" then
		local correct = self.goalZ == 0
			or math.abs(edge.Z - self.goalZ) <= (if id == "precision" then 3.4 else 5.0)
		self:outcome(
			match,
			correct,
			if correct then "But marqué." else "But marqué. Essaie maintenant la zone indiquée."
		)
		return
	end
	if boundary or (ball.owner and ball.owner.side == "A") or delayed > (if lofted[id] then 5.7 else 4.8) then
		self:outcome(
			match,
			false,
			if finishers[id]
				then "Reprends la frappe en visant la cible."
				else "Ajuste la direction et la puissance."
		)
	end
end

function Academy:checkTutorial(match, dt, previous, boundary, side, edge, collected)
	local id = self.lesson.id
	local actor, ball = self.lead, match.ball
	local inTarget = distance(actor.pos, self.zone) <= self.zoneRadius
	if id == "movement" or id == "sprint" then
		if inTarget then
			if
				id == "movement"
				or (actor.sprint and actor.vel.Magnitude >= Footballers.runSpeed(actor) * Tune.SprintGateFactor)
			then
				self:outcome(match, true, "Repère franchi.")
			else
				self.feedback = "Recule de quelques pas et franchis le cercle en courant."
			end
		end
	elseif receives[id] or lofted[id] or finishers[id] then
		self:checkFlight(match, previous, boundary, side, edge, collected)
	elseif id == "standing" and collected == actor then
		self:outcome(match, false, "Récupère le ballon avec un tacle debout pour valider cette étape.")
	elseif id == "carry" and self:isActive() then
		if ball.owner == actor and actor.protect and inTarget then
			self.held += dt
			if self.held >= Tune.TutorialProtectionTime then
				self:outcome(match, true, "Ballon protégé.")
			end
		else
			self.held = 0
		end
	end
	if not self:isActive() or id == "movement" or id == "sprint" or id == "switch" or self.flight then
		return
	end
	if boundary then
		self:outcome(match, false, "Nouveau ballon. Tu peux reprendre cette étape.")
	elseif ball.owner == (if id == "standing" then self.rival else actor) then
		self.lostAt = nil
	elseif not self.lostAt then
		self.lostAt = match.time
	elseif match.time - self.lostAt >= Tune.LooseRecoveryTime then
		self:outcome(match, false, "Ballon replacé. Réessaie le geste indiqué.")
	end
end

function Academy:step(match, dt)
	if self.nextAt then
		if match.time >= self.nextAt then
			self:prepare(match)
		end
		return
	end
	local selected = match.selected
	if not selected then
		return
	end
	self:moveOpponent(match, dt)
	local previous, collected, boundary, side, edge =
		match.ball:step(match.actors, match.time, dt, Rules.boundary, "H")
	if boundary == "Goal" then
		match.ball.owner = nil
		self.goalRoll =
			{ side = math.sign(match.ball.pos.X), reset = match.ball.resetCount, untilTime = match.time + 1.24 }
	end
	if self.tutorial then
		self:checkTutorial(match, dt, previous, boundary, side, edge, collected)
	elseif self.id == "intercept" then
		local awaitingPass = self.releaseAt ~= nil or (match.pendingKick and match.pendingKick.actor == self.rival)
		if awaitingPass and match.ball.owner ~= self.rival then
			self:outcome(match, false, "Laisse partir la passe avant de couper sa trajectoire.")
		elseif not awaitingPass and collected == self.lead then
			self:outcome(match, true, "Interception réussie.")
		elseif not awaitingPass and (match.ball.owner ~= nil or boundary or match.time - self.setupAt > 6.2) then
			self:outcome(match, false, "Coupe la trajectoire plus tôt.")
		end
	elseif self.id == "shield" or self.id == "jockey" then
		self:checkHold(match, dt, boundary)
	elseif self.id == "standing" or self.id == "sliding" then
		if boundary then
			self:outcome(match, false, "Ballon sorti. Replace-toi face au porteur.")
		elseif collected == self.lead then
			self:outcome(match, false, "Ballon récupéré. Utilise le tacle demandé pour valider l’exercice.")
		end
	elseif courses[self.id] then
		if boundary and (self.id == "carry" or self.id == "slalom") then
			self.faults += 1
			self.feedback, self.nextAt = "Ballon sorti. Reprends au repère suivant.", match.time + 0.45
		else
			self:courseProgress(match)
		end
	else
		self:checkFlight(match, previous, boundary, side, edge, collected)
	end
	if
		collected
		and self:isActive()
		and self.id ~= "switch"
		and not (self.lesson and self.lesson.id == "switch")
	then
		match:collected(collected)
	end
	if self.free and not self.flight and (boundary or match.ball.owner == self.guard) then
		self:outcome(match, false, "Nouveau ballon.")
	end
end

function Academy:snapshot()
	local item = self.definition
	local elapsed = math.max(0, (self.finishedAt or self.match.time) - self.beganAt)
	return {
		id = self.id,
		title = item.title,
		instructions = item.instructions,
		goal = item.goal,
		free = self.free,
		tutorial = self.tutorial,
		lesson = self.lesson and self.lesson.id,
		lessonIndex = self.lessonIndex,
		progress = self.progress,
		target = item.target,
		held = if self.id == "shield" or self.id == "jockey" then self.held else nil,
		resetIn = if self.nextAt then math.max(0, self.nextAt - self.match.time) else nil,
		phase = self.phase,
		feedback = self.feedback,
		elapsed = elapsed,
		remaining = item.limit and math.max(0, item.limit - elapsed),
		medal = self.medal,
		record = self.records[self.id],
		faults = self.faults,
		zone = self.zone,
	}
end

return Academy
