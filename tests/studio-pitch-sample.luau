-- Append this local fixture to a Studio test copy of Server only. No RemoteEvent.
local function installDetails(match, constants)
	assert(game:GetService("RunService"):IsStudio())
	local drive = Instance.new("BindableEvent")
	drive.Name = "PitchSample"
	drive.Parent = game.ServerStorage
	drive.Event:Connect(function(style, side, speed, y, z, tangent, waitTime)
		assert(match.mode == "Match" and match.phase ~= "Menu", "Choisir un match rapide")
		match:clearScene()
		match:cancelKick()
		match:finishDecision()
		match.phase, match.restart, match.periodStarted = "Playing", nil, true
		match.half, match.clock, match.addedTime = 1, 0, nil
		match.aiTime, match.selectionLock = match.time + 6, match.time + 6
		match.replayIncident, match.advantage, match.offside = nil, nil, nil
		match.goalCelebration, match.shotReaction, match.missReaction = nil, nil, nil
		match:clearInput()
		local actor = match.home[11]
		local ball = match.ball
		local dir = Vector3.new(side, 0, 0)
		for index, other in match.actors do
			local depth = (index - 1) % 11
			other.pos = Vector3.new(
				10 + depth * 4,
				0,
				if other.side == "H" then 30 + index % 3 * 6 else -35 - index % 3 * 6
			)
			other.vel, other.intent = Vector3.zero, Vector3.zero
			other.face = Vector3.xAxis * match.attackDir(other.side)
			other.keeperPlay, other.pendingTackle, other.actionEnd = nil, nil, nil
		end
		match.reception = nil
		actor.kickAt, actor.tackleAt = 0, 0
		if style == "Gloves" then
			local keeper = match.away[1]
			keeper.pos = Vector3.new(100, 0, 0)
			keeper.face = -dir
			keeper.saveAt, keeper.stunUntil = 0, 0
			actor.pos = Vector3.new(77, 0, z)
			ball:reset(actor.pos + dir * 0.88)
			ball:take(actor, match.time)
			match.selected = actor
			task.wait(waitTime)
			ball.pos = Vector3.new(80, y, z)
			ball:release(actor, Vector3.new(speed, tangent, 0), match.time, 0)
			ball:footContact(actor, "shoot", match.time, ball.pos)
			return
		elseif style == "Relay" then
			local mate = match.home[10]
			mate.pos, mate.face = Vector3.new(17, 0, 0), -dir
			actor.pos, actor.face = Vector3.zero, dir
			match.selected = actor
			ball:reset(mate.pos - dir * 0.9)
			ball:take(mate, match.time)
			task.wait(waitTime)
			ball:release(mate, -dir * speed, match.time, 0)
			ball:footContact(mate, "pass", match.time, ball.pos)
			match.reception = { from = mate, target = actor, side = "H", untilTime = match.time + 4 }
			return
		elseif style == "Defend" then
			local mate, rival = match.home[10], match.away[9]
			actor.pos, mate.pos, rival.pos = Vector3.new(-10, 0, 0), Vector3.zero, Vector3.new(3, 0, 0)
			match.selected = actor
			mate.face, rival.face = dir, -dir
			mate.stunUntil, mate.tackleAt, mate.slideUntil = 0, 0, 0
			ball:reset(rival.pos - dir * 0.88)
			ball:take(rival, match.time)
			return
		end
		match.selected = actor
		local out = style == "Run" or style == "Slide" or style == "Pass"
		actor.pos = Vector3.new(if out then 0 else side * 77, 0, z)
		actor.face = dir
		ball:reset(actor.pos + dir * 0.94)
		if style == "Slide" then
			local rival = match.away[7]
			rival.pos = actor.pos + dir * 4.05
			rival.face = -dir
			ball:reset(rival.pos - dir * 0.63)
			ball:take(rival, match.time)
		else
			ball:take(actor, match.time)
		end
		task.wait(waitTime or 0.6)
		if style == "Slide" then
			actor.vel = dir * 12
			match:performTackle(actor, true, true, dir)
		elseif style == "Run" then
			return
		elseif style == "Pass" then
			match:performKick(actor, "pass", 0.48, dir, nil, 0, false)
		else
			assert(match:performKick(actor, "shoot", 0.76, dir, nil, 0, false), "Frappe")
			repeat
				task.wait()
			until not match.pendingKick
			if style == "Shot" then
				return
			end
			-- Set only the initial conditions. Boundary, frame, net, replays and all
			-- audio/visual reactions use the production match path.
			local spot = Vector3.new(side * 93, math.max(constants.Ball.Radius, y), z)
			ball.pos = spot
			ball:release(
				actor,
				Vector3.new(side * speed, if style == "Roof" then 16 elseif y < 0.5 then 0 else 4, tangent),
				match.time,
				0
			)
		end
	end)
end
return installDetails
