-- A single academy possession, driven by the normal ball and footballer solvers.
-- Only this module advances checkpoints. A command alone never completes a pass or shot.
local Shared = game.ReplicatedStorage.PleinAxe
local Catalog = require(Shared.AcademyCatalog)
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)
local Footballers = require(script.Parent.Footballers)
local Rules = require(script.Parent.Rules)
local T = Constants.Academy.FirstMatch
local goal = Constants.Field.HalfLength
local point = Math.point
local X = Vector3.xAxis
local zero = Vector3.zero
local First = {}
First.__index = First
local commands = {
	short_pass = "pass",
	through = "through",
	shoot = "shoot",
	switch = "switch",
	press = "press",
	standing = "tackle",
}
local function gap(a, b)
	return Math.planar(a - b).Magnitude
end
local function steer(actor, where, rate)
	local offset = Math.planar(where - actor.pos)
	actor.intent = Math.limit(offset * 0.24, rate)
	actor.sprint = false
end
local function serve(m, player)
	m.ball:reset(player.pos + player.face * 0.8)
	m.ball:take(player, m.time)
end

function First.new(m, position, keepRoster)
	local step = m.options.introProgress or 0
	local self = setmetatable({
		match = m,
		id = Catalog.IntroId,
		intro = true,
		phase = "Active",
		mandatory = m.options.mandatory == true,
		progress = step,
		saved = step,
		faults = 0,
		tries = 0,
		position = position,
		lead = m.home[11],
		wide = m.home[8],
		runner = m.home[5],
		keeper = m.home[1],
		guard = m.away[1],
		rival = m.away[5],
		cover = m.away[8],
		wing = m.away[11],
	}, First)
	keepRoster(
		m,
		{ self.keeper, self.runner, self.wide, self.lead },
		{ self.guard, self.rival, self.cover, self.wing }
	)
	self:prepare(m, true)
	return self
end

function First:isActive()
	return not self.nextAt and not self.done
end
function First:canSwitch()
	return self:isActive() and (self.lesson == "switch" or self.freePlay)
end
function First:allows(name)
	return self.freePlay or name == commands[self.lesson]
end
function First:destroy()
	self.match = nil
end
function First:onFeint() end
function First:tempo(m)
	local phase = math.clamp((m.time - self.start) / T.Recovery, 0, 1)
	if self.freePlay or self.lesson == "movement" or self.lesson == "sprint" then
		return 1
	end
	-- Ease into the slow section as well. No instantaneous velocity change at a hand-off.
	local ramp = math.min(phase / 0.19, (1 - phase) / 0.81)
	return 1 - (1 - T.Slow) * ramp * ramp * (3 - 2 * ramp)
end

-- Seed just the current situation on reconnect or retry. Live attacking play keeps
-- the positions and possession from the previous successful reception.
function First:prepare(m, reset)
	local index = self.progress + 1
	local id = Catalog.Intro[index]
	self.inNet = nil
	self.index, self.lesson, self.start = index, id, m.time
	self.nextAt, self.focus, self.zone, self.flight, self.feedback = nil, nil, nil, nil, ""
	self.pressAt, self.lostAt, self.received, self.kicked, self.expectedReceiver = nil, nil, false, false, nil
	self.freePlay = id == "freedom"
	self.helped = self.tries > 0
	self.radius = T.Radius + math.min(2, self.tries) * 0.75
	m.phase, m.message = "Playing", ""
	m:cancelKick()
	m.restart, m.offside, m.reception, m.shotSide, m.nextKick = nil, nil, nil, nil, nil
	m.pressUntil, m.keeperUntil = 0, 0
	local a, b, c, d = self.lead, self.wide, self.runner, self.rival
	local selected, owner = a, b
	local first = T.Start
	local gate = first + T.Walk
	local take = gate + T.Sprint
	local pass = take + T.Carry
	local split = pass + T.Pass
	local strike = split + T.Break + T.Lead
	local pos = self.position
	if reset or id == "switch" or self.freePlay then
		self.cut = (self.cut or 0) + 1
		self.refresh = true
		m:clearInput()
		for _, actor in m.actors do
			actor.pendingTackle, actor.keeperPlay, actor.keeperHoldPoint = nil, nil, nil
			actor.launch, actor.brakeTarget, actor.deceleration, actor.feint = nil, nil, nil, nil
			actor.actionBall, actor.actionContact, actor.actionFoot = nil, nil, nil
		end
		pos(self.guard, point(goal - 1.6, 0), zero)
		pos(self.keeper, point(-goal + 3, 0), zero)
		if self.freePlay then
			local x = goal - T.FreeStart
			pos(a, point(x, 0))
			pos(b, point(x + 10, -10))
			pos(c, point(x - 4, 9))
			pos(d, point(x + 13, 5), a.pos)
			pos(self.cover, point(x + 18, -6), b.pos)
			pos(self.wing, point(x - 8, -10), a.pos)
			owner = a
			self.aiAt = m.time + 1.25
			self.inPlay = self.contribution == true
			self.lastPlay = nil
		elseif index >= 7 then
			local x = split
			pos(a, point(x - 10, -9))
			pos(b, point(x - 11, 7))
			pos(c, point(x - (if id == "standing" then T.Duel else 7), 0))
			pos(d, point(x, 0), c.pos)
			pos(self.cover, point(x + 8, -10), c.pos)
			pos(self.wing, point(x - 2, 14), a.pos)
			owner = d
			if id ~= "switch" then
				selected = c
			end
		else
			local x = if index == 1 then first elseif index == 2 then gate elseif index == 3 then take else pass
			pos(a, point(x, 0))
			pos(b, point(if index < 4 then take + 6 else split, -7), a.pos)
			pos(c, point(if index >= 6 then strike else split + T.Break, 2))
			pos(d, point(if index >= 5 then strike - 6 else split, -16), a.pos)
			pos(self.cover, point(strike, 14), c.pos)
			pos(self.wing, point(x - 5, 10), b.pos)
			if index >= 4 then
				selected = if index == 4 then a elseif index == 5 then b else c
				owner = selected
				selected.face = X
			end
		end
		serve(m, owner)
	elseif id == "through" then
		selected = b
	elseif id == "shoot" or id == "press" or id == "standing" then
		selected = c
	end
	m:select(selected, 1)
	if id == "movement" then
		self.zone = point(gate, 0)
	elseif id == "sprint" then
		self.zone = point(take, 0)
	elseif id == "receive" then
		self.zone = point(pass, 0)
		self.release = m.time + 0.32
	elseif id == "short_pass" then
		self.focus, self.expectedReceiver = b, b
		self.lane = point(split, -7)
	elseif id == "through" then
		self.focus, self.expectedReceiver = c, c
		self.lane = point(strike, 2)
	elseif id == "shoot" then
		self.zone = point(goal - 0.1, if self.helped then -5 else 4.7)
	elseif id == "switch" then
		self.focus = c
	elseif id == "standing" or id == "press" then
		self.focus = d
	else
		self.played = self.played or 0
		self.contribution = self.contribution or false
	end
	if id == "through" then
		self.zone = self.lane
	elseif self.focus then
		self.zone = self.focus.pos
	end
end

function First:finish(ok, message)
	if not self:isActive() then
		return
	end
	if ok then
		self.progress += 1
		self.tries = 0
	else
		self.faults += 1
		self.tries += 1
	end
	if ok and self.lesson == "movement" then
		self:prepare(self.match, false)
		return
	end
	self.feedback, self.retry = message, not ok
	self.nextAt = self.match.time
		+ (
			if self.progress == #Catalog.Intro
				then 1.65
				elseif not ok then T.RepeatDelay
				elseif self.lesson == "shoot" then 0.84
				elseif self.lesson == "sprint" then 0.17
				elseif self.lesson == "standing" then 0.62
				else 0.26
		)
end

function First:checkTime(m, dt)
	if not self.nextAt then
		return false
	end
	if m.time >= self.nextAt then
		if self.progress == #Catalog.Intro then
			self.done = true
		else
			self:prepare(m, self.retry)
		end
	else
		-- Let the skeleton complete its stride, reception or follow-through while
		-- the next instruction is pending. Nothing here can earn another step.
		for _, player in m.actors do
			player.intent, player.sprint = zero, false
			Footballers.move(player, dt, m.time, player == m.ball.owner)
		end
		Footballers.separate(m.actors)
		if self.inNet then
			m.ball:stepGoal(self.inNet, m.time, dt)
		elseif m.ball.owner then
			m.ball:step(m.actors, m.time, dt, Rules.boundary, "H")
		end
	end
	return true
end

function First:onSwitch(_, old, new)
	if self.lesson == "switch" and old ~= new and new == self.runner then
		self:finish(true, "Défenseur sélectionné")
	end
end
function First:onTackle(m, actor, slide, success)
	local won = success and m.ball.owner == actor and actor.side == "H"
	if self.lesson == "standing" and not slide and won then
		self:finish(true, "Ballon récupéré")
	elseif self.lesson == "standing" then
		self.helped = true
	elseif self.freePlay and won then
		self.contribution = true
	end
end
function First:onKick(m, actor, kind, power, _, _, automatic)
	if actor.side ~= "H" or automatic then
		return
	end
	if self.freePlay then
		self.inPlay = true
		self.lastPlay = { actor = actor, kind = kind, time = m.time }
	elseif kind == commands[self.lesson] then
		self.flight = m.time
		self.passFrom = actor.pos -- A through ball must travel forward.
		self.power = power
	end
end

local function defendGoal(m, guard, easy)
	local ball = m.ball
	local sign = if guard.side == "A" then 1 else -1
	local goalZ = if easy then 3 else math.clamp(ball.pos.Z * 0.34, -6, 6)
	steer(guard, point((goal - 1.6) * sign, goalZ), 0.4)
	guard.lookAt = Math.unit(Math.planar(ball.pos - guard.pos), -X * sign)
	local speed, delta = ball.vel.X * sign, (guard.pos.X - ball.pos.X) * sign
	if
		not ball.owner
		and speed > 9
		and delta > 0
		and delta < 5
		and ball.pos.Y < 3.6
		and math.abs(ball.pos.Z + ball.vel.Z * delta / speed - guard.pos.Z) < (if easy then 0.95 else 1.7)
	then
		m:performSave(guard, true)
	end
end
-- Small-sided live phase. The clock only starts on participation. Teammates
-- offer width, press on request and run onto loose passes. Opponents can win,
-- combine and shoot. A goal or a meaningful contribution is required.
function First:play(m, dt)
	local ball, user = m.ball, m.selected
	local owner = ball.owner
	local target = Math.planar(ball.pos)
	if user.intent.Magnitude > 0.15 or owner ~= user then
		self.inPlay = true
	end
	if not self.inPlay then
		-- Let a beginner read the prompt and choose a first pass before the press.
		for _, player in m.actors do
			if player ~= user and not player.keeper then
				steer(
					player,
					player.base + point(0.85 * math.sin(m.time + player.base.Z), 0.38 * math.cos(m.time)),
					0.18
				)
				player.lookAt = Math.unit(target - player.pos)
			end
		end
		self.aiAt = m.time + 1.25
		return
	end
	if self.played < T.PlayTime then
		self.played += dt
	end
	local closeHome, closeAway
	for _, actor in m.actors do
		if actor.keeper or actor == user then
			continue
		end
		if actor.side == "A" then
			if not closeAway or gap(actor.pos, target) < gap(closeAway.pos, target) then
				closeAway = actor
			end
		elseif not closeHome or gap(actor.pos, target) < gap(closeHome.pos, target) then
			closeHome = actor
		end
	end
	for _, actor in m.actors do
		if actor.keeper or actor == user then
			continue
		end
		local home = actor.side == "H"
		local sign = if home then 1 else -1
		local chase = if home then closeHome else closeAway
		local lane = if actor == self.wide or actor == self.cover
			then -11
			elseif actor == self.lead or actor == self.wing then 10
			else -4
		local ownBall = owner and owner.side == actor.side
		if owner == actor and home then
			m:select(actor, 0.5)
		elseif owner == actor then
			steer(actor, point(sign * goal, 0), 0.79)
			if m.time > self.aiAt then
				local mate = if actor == self.rival then self.wing else self.rival
				if sign * actor.pos.X > goal - 30 then
					m:performKick(actor, "shoot", 0.45, sign * X, nil, 2, true)
				elseif gap(mate.pos, actor.pos) < 32 and mate.pos.X < actor.pos.X then
					m:performKick(actor, "pass", 0.37, mate.pos - actor.pos, mate, 3, true)
				end
				self.aiAt = m.time + 2.2
			end
		elseif actor == chase and not ownBall and (not home or not owner or m.pressUntil > m.time) then
			local pace = if home then 0.82 elseif self.helped then 0.27 else 0.48
			steer(actor, target + Math.limit(Math.planar(ball.vel) * 0.2, 4), pace)
			if owner and m.time > self.aiAt and gap(actor.pos, target) < 2.6 then
				m:performTackle(actor, false)
				self.aiAt = m.time + 1.5
			end
		else
			local depth = if ownBall then (if lane == 10 then -6 else 11) else -13
			steer(
				actor,
				point(math.clamp(target.X + sign * depth, 7 - goal, goal - 6), lane + target.Z * 0.54),
				0.63
			)
		end
	end
	if not owner and m.reception and m.reception.target == user and user.intent.Magnitude < 0.06 then
		steer(user, target + Math.limit(Math.planar(ball.vel) * 0.22, 5), 0.72)
	end
end

function First:direct(m)
	local a, b, c, d = self.lead, self.wide, self.runner, self.rival
	local id, now, ball = self.lesson, m.time, m.ball
	local age = now - self.start
	local sway = math.sin(now * 1.52)
	if self.index < 7 then
		local x = m.selected.pos.X
		steer(self.wing, point(x - 4, 10 + 2 * sway), 0.56)
		steer(d, point(math.min(x + 15, goal - 12), -15 + sway), 0.53)
		steer(self.cover, point(math.min(x + 18, goal - 10), 13 - sway), 0.48)
		d.lookAt = Math.unit(Math.planar(ball.pos - d.pos))
		if self.index < 4 then
			steer(c, point(x + 20, 7 + sway), 0.62)
			if id == "receive" and not self.received then
				-- Let momentum dissipate instead of running past the feed on a held stick.
				a.intent, a.sprint = zero, false
				a.lookAt = Math.unit(Math.planar(ball.pos - a.pos), X)
			end
			if id == "receive" and not self.kicked and now >= self.release then
				self.kicked = m:performKick(b, "pass", 0.22, a.pos - b.pos, a, 3, true)
			end
		elseif id == "short_pass" then
			steer(c, point(T.Start + T.Walk + T.Sprint + T.Carry + T.Pass + T.Break, 2), 0.91)
			steer(b, self.lane, 0.72)
			self.zone = b.pos
		elseif id == "through" then
			steer(a, point(x - 7, 7), 0.58)
			local go = self.flight or m.pendingKick
			steer(
				c,
				if go then self.lane else self.lane - X * (T.Lead + 1.15 * math.cos(age * 2)),
				if go then 0.82 else 0.65
			)
			self.zone = self.lane
		elseif id == "shoot" then
			steer(b, point(goal - 16, -11), 0.46)
			steer(a, point(goal - 23, 9), 0.61)
		end
		if self.expectedReceiver and self.flight and not ball.owner then
			local projected = Math.planar(ball.pos + ball.vel * 0.19)
			if gap(projected, self.expectedReceiver.pos) < (if self.helped then 11 else 7) then
				steer(self.expectedReceiver, projected, 0.76)
			end
		end
	else
		steer(self.cover, point(d.pos.X + 8, -10 + sway), 0.45)
		steer(self.wing, point(d.pos.X - 6, 13 - 2 * sway), 0.5)
		d.lookAt = Math.unit(c.pos - d.pos, -X)
		if id == "standing" then
			steer(b, c.pos + point(-5, 6), 0.58)
			steer(d, c.pos + X * (if self.helped then 2.45 else 2.78), 0.27)
			if c.intent.Magnitude < 0.05 then
				c.lookAt = Math.unit(d.pos - c.pos, X)
			end
		else
			steer(d, point(d.base.X - 1.6, d.base.Z + 1.1 * sway), 0.22)
		end
		if id == "press" and m.pressUntil > now then
			self.pressAt = self.pressAt or now
			steer(b, d.pos + point(-1.5, 2.7), 0.94)
		end
		self.zone = self.focus.pos
	end
end

function First:step(m, dt)
	if self.nextAt then
		return
	end
	local ball, actor, id = m.ball, m.selected, self.lesson
	local age = m.time - self.start
	if age > T.Help and not self.helped then
		self.helped = true
		self.radius += 0.7
	end
	if self.freePlay then
		self:play(m, dt)
	else
		self:direct(m)
	end
	defendGoal(m, self.guard, id == "shoot" and self.helped)
	defendGoal(m, self.keeper, false)
	for _, player in m.actors do
		Footballers.move(player, dt, m.time, player == ball.owner)
	end
	Footballers.separate(m.actors)
	local _, caught, boundary, side = ball:step(m.actors, m.time, dt, Rules.boundary, "H")
	if boundary == "Goal" then
		self.inNet = math.sign(ball.pos.X)
	end
	if self.freePlay then
		if caught and caught.side == "H" then
			m:select(caught, 1)
			if
				self.lastPlay
				and ball.owner == caught
				and self.lastPlay.actor ~= caught
				and m.time - self.lastPlay.time < 3
			then
				self.contribution = true
			end
		end
		if
			self.lastPlay
			and self.lastPlay.kind == "shoot"
			and m.time - self.lastPlay.time < 3
			and (
				(boundary == "Goal" and side == "H")
				or ball.owner == self.guard
				or (
					ball.pos.X > goal - 3
					and ball.vel.X > 0
					and ball.pos.Y < Constants.Field.GoalHeight
					and math.abs(ball.pos.Z) < Constants.Field.GoalHalfWidth
				)
			)
		then
			self.contribution = true
		end
		if self.contribution and self.played >= T.PlayTime then
			self:finish(
				true,
				if self.mandatory
					then "Bien joué ! Découvre les modes de jeu."
					else "Bien joué ! Retour à l’entraînement."
			)
			m.cue = "whistle"
			m.event += 1
		elseif
			boundary
			or (ball.owner and ball.owner.keeper)
			or (ball.pos.X < 0 and self.played >= T.PlayTime and not self.contribution)
		then
			self.lastPlay = nil
			self:finish(
				false,
				if boundary == "Goal"
					then (if side == "H" then "But ! Nouvelle attaque" else "But adverse. À toi de relancer")
					else "Nouvelle attaque"
			)
		elseif not ball.owner and ball.vel.Magnitude < 1 and gap(actor.pos, ball.pos) > 16 then
			self.lostAt = self.lostAt or m.time
			if m.time - self.lostAt > 3 then
				self:finish(false, "Remise en jeu")
				self.lastPlay = nil
			end
		else
			self.lostAt = nil
		end
		return
	end
	if id == "movement" or id == "sprint" then
		if
			actor.sprint
			and actor.vel.Magnitude >= Footballers.runSpeed(actor) * Constants.Academy.SprintGateFactor
		then
			self.sprintAt = m.time
		end
		if
			math.abs(actor.pos.Z - self.zone.Z) < self.radius
			and math.abs(actor.pos.X - self.zone.X) < self.radius * 0.51
		then
			if
				id == "movement"
				or (self.sprintAt and self.sprintAt > self.start and m.time - self.sprintAt < 0.23)
			then
				self:finish(true, if id == "movement" then "Bien placé" else "Bonne accélération")
			elseif age > 0.65 then
				-- Someone walking through a sprint gate needs space to accelerate.
				self:finish(false, "Maintiens le sprint avant la porte")
			end
		end
	elseif id == "receive" then
		if caught == actor then
			self.received = true
			self.receivedAt = actor.pos
		end
		if
			self.received
			and ball.owner == actor
			and math.abs(actor.pos.Z - self.zone.Z) < self.radius
			and math.abs(actor.pos.X - self.zone.X) < self.radius * 0.51
			and gap(actor.pos, self.receivedAt) > 1.6
		then
			self:finish(true, "Bon contrôle")
		elseif (not self.received and age > 3.1) or (self.received and ball.owner ~= actor) then
			self:finish(false, "Attends le ballon avant de partir")
		end
	elseif self.flight then
		if
			self.expectedReceiver
			and caught == self.expectedReceiver
			and (id ~= "through" or caught.pos.X > self.passFrom.X + 3)
		then
			self:finish(true, if id == "through" then "L’appel est servi" else "Passe réussie")
		elseif id == "shoot" and boundary == "Goal" and side == "H" then
			self:finish(true, "But ! À toi de défendre")
		elseif boundary or ball.owner or m.time - self.flight > 3 then
			self:finish(
				false,
				if id == "shoot"
					then (if self.power > 0.78
						then "Relâche plus tôt pour cadrer"
						elseif self.power < 0.18 then "Maintiens le tir un peu plus longtemps"
						else "Vise le côté libre du but")
					else "Vise le repère vert"
			)
		end
	elseif
		id == "press"
		and self.pressAt
		and m.time - self.pressAt > 0.24
		and gap(self.wide.pos, self.rival.pos) < T.Pressure
	then
		self:finish(true, "Ton partenaire ferme le passage")
	elseif self.index >= 7 and ball.owner ~= self.rival then
		self:finish(false, "Reste face au porteur")
	elseif self.index >= 4 and self.index <= 6 and ball.owner ~= actor then
		self:finish(false, "Reprends le ballon")
	end
	if boundary or (self.zone and gap(actor.pos, self.zone) > 34) then
		self:finish(false, "Reprends ici")
	end
end

function First:snapshot()
	local m = self.match
	local id = self.lesson
	local target = self.zone
	if id == "receive" and not self.received then
		target = m.ball.pos
	end
	return {
		id = self.id,
		phase = "Active",
		intro = true,
		mandatory = self.mandatory,
		progress = self.progress,
		faults = self.faults,
		target = #Catalog.Intro,
		lesson = id,
		lessonIndex = self.index,
		zone = target,
		focusId = self.focus and self.focus.id,
		cut = self.cut,
		reframe = self.nextAt ~= nil and (self.retry or self.lesson == "shoot" or self.lesson == "standing"),
		inFlight = self.flight ~= nil,
		radius = self.radius,
		received = self.received,
		assist = self.helped,
		feedback = self.feedback,
		resetIn = if self.nextAt then math.max(0, self.nextAt - m.time) else nil,
		turnover = self.retry,
		slow = self:tempo(m) < 0.85,
		tempo = self:tempo(m),
		seconds = if self.freePlay then math.max(0, math.ceil(T.PlayTime - self.played)) else nil,
		contribution = self.contribution,
		origin = m.selected.pos,
		ball = m.ball.pos,
	}
end
return First
