local options = {
	home = 1,
	away = 2,
	homeKit = 1,
	awayKit = 2,
	difficulty = 3,
	duration = 4,
	tactic = "Balanced",
	mode = "Match",
	width = 2,
	depth = 2,
	press = 2,
	formation = "4-3-3",
}

local situations = {
	low = { position = Vector3.new(12, 0.26, 0), velocity = Vector3.xAxis * -46, pose = "saveLow" },
	waist = { position = Vector3.new(11, 1.65, 0), velocity = Vector3.new(-48, 4, 0), pose = "save" },
	high = { position = Vector3.new(12, 2.99, 0), velocity = Vector3.new(-48, 5, 0), pose = "saveHigh" },
	jump = { position = Vector3.new(13.2, 3.18, 0), velocity = Vector3.new(-54, 11, 0), pose = "saveJump" },
	left = { position = Vector3.new(14.5, 0.26, -3.2), velocity = Vector3.xAxis * -56, pose = "diveLeft" },
	right = { position = Vector3.new(14.5, 0.26, 3.2), velocity = Vector3.xAxis * -56, pose = "diveRight" },
	highLeft = { position = Vector3.new(13, 2.4, -3.2), velocity = Vector3.new(-53, 12, 0), pose = "diveHighLeft" },
	highRight = {
		position = Vector3.new(13, 2.4, 3.2),
		velocity = Vector3.new(-53, 12, 0),
		pose = "diveHighRight",
	},
	wide = { position = Vector3.new(13, 0.26, 7.5), velocity = Vector3.xAxis * -57 },
	smother = { pose = "smother", carried = true },
}

local function arrange(match, scenario)
	match.phase, match.restart = "Playing", nil
	match.periodStarted, match.half = true, 1
	match.aiTime, match.selectionLock = match.time + 5, match.time + 5
	match:clearInput()
	for index, actor in match.actors do
		actor.pos, actor.vel = Vector3.new(index, 0, if actor.side == "H" then 34 else -34), Vector3.zero
		actor.intent, actor.lookAt = Vector3.zero, nil
		actor.keeperPlay, actor.actionEnd, actor.saveAt = nil, nil, nil
	end
	local keeper, shooter = match.home[1], match.away[11]
	keeper.pos, keeper.face = Vector3.new(-99, 0, 0), Vector3.xAxis
	if scenario.carried then
		shooter.face, shooter.pos = -Vector3.xAxis, keeper.pos + Vector3.xAxis * 3.24
		match.ball:reset(keeper.pos + Vector3.xAxis * 2.30)
		match.ball:take(shooter, match.time)
		match.ball.touchAt = match.time + 2
	else
		local point = keeper.pos + scenario.position
		match.ball:reset(point)
		match.ball.pos = point
		match.ball:release(shooter, scenario.velocity, match.time)
		match.ball.touchTime = match.time
		match.ball:recordContact("shoot", shooter)
		match.shotSide = "A"
	end
	return keeper
end

local function pauseDuringSave(match, step)
	local phase, time, clock = match.phase, match.time, match.clock
	local position, contactSequence = match.ball.pos, match.ball.contactSequence
	match:pause()
	for _ = 1, 60 do
		match:step(step)
	end
	assert(
		match.phase == "Paused"
			and match.time == time
			and match.clock == clock
			and match.ball.pos == position
			and match.ball.contactSequence == contactSequence,
		"Pause must freeze the play and the ball during a save"
	)
	match:resume()
	assert(match.phase == phase, "Resume must return to the same phase")
end

local function run(deps)
	local Match, step = deps.Match, deps.Constants.Match.Step
	local names = {
		"low",
		"waist",
		"high",
		"jump",
		"left",
		"right",
		"highLeft",
		"highRight",
		"wide",
		"smother",
		"pausedDive",
	}
	local results = {}
	for _, name in names do
		local scenario = if name == "pausedDive" then situations.highRight else situations[name]
		local match = Match.new(deps.arena)
		match:start(options)
		local keeper = arrange(match, scenario)
		local pose, point, starts, touches
		touches = 0
		local before = match.ball.contactSequence
		for i = 1, 50 do
			match:step(step)
			if keeper.keeperPlay and not pose then
				pose, starts = keeper.action, i
				if name == "pausedDive" then
					assert(not keeper.keeperPlay.attempted, "Pause must happen before glove contact")
					pauseDuringSave(match, step)
				end
			end
			if match.ball.contactSequence ~= before then
				before = match.ball.contactSequence
				if match.ball.contactKind == "save" then
					touches += 1
					point = match.ball.contactPosition
				end
			end
		end
		local row = {
			situation = name,
			expected = scenario.pose,
			pose = pose,
			touches = touches,
			point = point,
			starts = starts,
			phase = match.phase,
			owner = match.ball.owner and match.ball.owner.id,
		}
		table.insert(results, row)
		assert(not pose or (starts > 1 or name == "smother"), name .. " reacted before the strike")
		assert(pose == scenario.pose, name .. " played " .. tostring(pose))
		assert(touches == (if name == "wide" then 0 else 1), name .. " produced the wrong contact count")
		assert(name ~= "wide" or match.phase == "Goal", "Out-of-reach shot should score")
	end
	for _, action in { "keeperThrow", "keeperPunt", "keeperClear" } do
		local match = Match.new(deps.arena)
		match:start(options)
		local keeper = arrange(match, situations.smother)
		match.away[11].pos = Vector3.new(-72, 0, 38)
		local holding = action ~= "keeperClear"
		match.ball:reset(keeper.pos + Vector3.xAxis * 0.9)
		if holding then
			match.ball.pos = keeper.pos + Vector3.new(0.68, 2.56, 0)
		end
		match.ball:take(keeper, match.time, holding)
		match.home[3].pos = keeper.pos + Vector3.new(18, 0, 0)
		match:select(keeper, 4)
		local input = if action == "keeperThrow" then "pass" elseif action == "keeperPunt" then "cross" else "clear"
		match:action(input, 0.42, Vector3.xAxis, 2)
		assert(keeper.action == action and match.pendingKick and match.ball.owner == keeper, action)
		for _ = 1, math.ceil(match.pendingKick.at / step - match.time / step) + 1 do
			match:step(step)
		end
		assert(
			match.ball.owner == nil and match.ball.vel.X > 10,
			string.format(
				"%s must release forward (owner %s, velocity %.2f, contact %s)",
				action,
				match.ball.owner and match.ball.owner.id or "loose",
				match.ball.vel.X,
				tostring(match.ball.contactKind)
			)
		)
		assert(match.ball.contactActor == keeper.id and match.ball.contactKind == "pass", action .. " contact")
		if action == "keeperThrow" then
			assert(match.ball.contactPosition.Y > 3, "The throw leaves from shoulder height")
		else
			assert(match.ball.contactPosition.Y < 0.6, "The clearance leaves from the boot")
		end
		table.insert(results, { situation = action, pose = keeper.action })
	end
	if deps.Shootout then
		for _, variant in { { sign = -1 }, { sign = 1 }, { sign = 1, pause = true } } do
			local sign = variant.sign
			local match = Match.new(deps.arena)
			match:start(options)
			match.phase, match.restart = "Shootout", nil
			local shootout = deps.Shootout.new(match)
			match.shootout = shootout
			shootout.side = "A"
			shootout:prepare(match)
			assert(shootout:kick(match, "shoot", 0.65, 0))
			shootout:releaseStrike(match)
			match.ball.pos = shootout.keeper.pos
				- Vector3.xAxis * 14
				+ Vector3.zAxis * sign * 3.2
				+ Vector3.yAxis * deps.Constants.Ball.Radius
			match.ball.vel = Vector3.xAxis * 72
			match:action("keeper", 0, Vector3.zAxis * sign, 2)
			local pose = if sign < 0 then "diveRight" else "diveLeft"
			assert(shootout.keeper.action == pose, "Manual shootout dive")
			if variant.pause then
				assert(not shootout.keeper.keeperPlay.attempted, "Pause must happen before glove contact")
				pauseDuringSave(match, step)
			end
			for _ = 1, 27 do
				match:step(step)
			end
			assert(
				shootout.stage == "Result" and shootout.attempts[2][1] == false,
				string.format(
					"Saved shootout kick (%s, %s, %s, %.2f)",
					shootout.stage,
					tostring(shootout.attempts[2][1]),
					tostring(match.ball.contactKind),
					match.ball.pos.X
				)
			)
			assert(match.ball.contactKind == "save", "Shootout goalkeeper contact")
			table.insert(
				results,
				{ situation = if variant.pause then "pausedShootout" else "shootout", pose = pose }
			)
		end
	end
	return results
end

return { run = run, arrange = arrange, situations = situations }
