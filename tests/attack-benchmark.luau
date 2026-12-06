-- Crossed fixtures for comparing difficulty with identical opposition and starting conditions.
local fixtures = {
	{ seed = 127, home = 1, away = 2, formation = "4-3-3", policy = "Press", tactic = "Balanced" },
	{ seed = 241, home = 2, away = 1, formation = "4-4-2", policy = "Block", tactic = "Defend" },
	{ seed = 367, home = 3, away = 4, formation = "4-2-3-1", policy = "Press", tactic = "Balanced" },
	{ seed = 521, home = 4, away = 3, formation = "5-3-2", policy = "Block", tactic = "Defend" },
	{ seed = 653, home = 1, away = 3, formation = "3-5-2", policy = "Press", tactic = "Attack" },
	{ seed = 809, home = 2, away = 4, formation = "4-3-3", policy = "Block", tactic = "Balanced" },
}
local difficulties = { "Initiation", "Club", "Elite" }
local seedRange = 2147483646

local function aimTowards(point, position)
	local delta = Vector3.new(point.X - position.X, 0, point.Z - position.Z)
	return if delta.Magnitude > 0.001 then delta.Unit else Vector3.zero
end

local function pilot(match, field, policy, nextCommand)
	local selected = match.selected
	local ball, restart = match.ball, match.restart
	if restart and restart.side == "H" and match.time >= restart.readyAt then
		local direction = restart.taker.face
		if restart.kind == "Penalty" then
			match:action(
				"shoot",
				0.69,
				aimTowards(Vector3.new(field.HalfLength * match.attackDir("H"), 0, 5), selected.pos),
				2
			)
		elseif restart.kind == "Corner" then
			match:action("cross", 0.61, direction, 2)
		elseif restart.kind == "GoalKick" then
			match:action("clear", 0.58, direction, 2)
		else
			match:action("pass", 0.36, direction, 2)
		end
		return nextCommand
	end
	if match.phase ~= "Playing" then
		return nextCommand
	end

	local sign = match.attackDir("H")
	local carrying = ball.owner == selected
	local defending = ball.owner and ball.owner.side == "A"
	local target = ball.pos
	local gap = (ball.pos - selected.pos).Magnitude
	if carrying then
		target = Vector3.new(sign * field.HalfLength, 0, math.clamp(selected.pos.Z * 0.16, -7, 7))
	elseif defending and policy == "Block" and gap > 5 then
		target = ball.owner.pos - Vector3.xAxis * sign * math.min(8, gap * 0.32)
	elseif not ball.owner then
		target = ball.pos + ball.vel * 0.19
	end
	local direction = aimTowards(target, selected.pos)
	match.input, match.inputAt = direction, match.time
	match.sprint = policy == "Press" or gap > 12
	match.protect = policy == "Block" and defending == true and gap < 6
	if match.time < nextCommand then
		return nextCommand
	end

	if carrying then
		local depth = selected.pos.X * sign
		if depth > 57 and math.abs(selected.pos.Z) < 33 then
			match:action("shoot", 0.76, direction, 2)
		elseif policy == "Block" then
			for _, defender in match.away do
				if not defender.sentOff and (defender.pos - selected.pos).Magnitude < 6.5 then
					match:action("pass", 0.35, direction, 2)
					break
				end
			end
		end
	elseif defending then
		if (ball.owner.pos - selected.pos).Magnitude < 4.65 then
			match:action("tackle", 0, aimTowards(ball.owner.pos, selected.pos), 2)
		elseif gap > 30 then
			match:action("switch", 0, Vector3.zero, 2)
		end
	elseif not ball.owner and gap > 28 and ball.vel.Magnitude < 25 then
		match:action("switch", 0, Vector3.zero, 2)
	end
	return match.time + (if policy == "Press" then 0.18 else 0.24)
end

local metrics = {
	"goals",
	"goalsAgainst",
	"shots",
	"openPlayShots",
	"setPieceShots",
	"boxShots",
	"passes",
	"possession",
	"thirdSeconds",
	"through",
	"throughCompleted",
	"cross",
	"crossCompleted",
	"switch",
	"switchCompleted",
}

local function matchResult(dependencies, fixture, difficulty, seed)
	local field = dependencies.Constants.Field
	local tune = dependencies.Constants.Match
	local match = dependencies.Match.new(dependencies.arena)
	match:start({
		home = fixture.home,
		away = fixture.away,
		homeKit = 1,
		awayKit = 2,
		difficulty = difficulty,
		duration = 2,
		formation = fixture.formation,
		tactic = fixture.tactic,
		width = 2,
		depth = 2,
		press = if fixture.policy == "Press" then 3 else 1,
		mode = "Match",
	})
	match.random = Random.new(seed)
	match.ai = dependencies.FootballAI.new(seed)

	local openPlayShots, boxShots = 0, 0
	local passTypes =
		{ through = 0, throughCompleted = 0, cross = 0, crossCompleted = 0, switch = 0, switchCompleted = 0 }
	local function countShot(openPlay, origin, previous)
		local shotsTaken = match.stats.shots[2] - previous
		if openPlay and shotsTaken > 0 then
			openPlayShots += shotsTaken
			if
				origin.X * match.attackDir("A") >= field.HalfLength - field.PenaltyDepth
				and math.abs(origin.Z) <= field.PenaltyHalfWidth
			then
				boxShots += shotsTaken
			end
		end
	end
	if match.releaseKick then
		local releaseKick = match.releaseKick
		local collected = match.collected
		local trackedReception, passType
		function match:releaseKick(kick)
			local previous, origin = self.stats.shots[2], kick.actor.pos
			local result = releaseKick(self, kick)
			countShot(kick.restart == nil, origin, previous)
			if result and self.reception and kick.restart == nil and kick.actor.side == "A" then
				if kick.kind == "through" or kick.kind == "cross" then
					passType = kick.kind
				elseif
					kick.kind == "lob"
					and kick.target
					and origin.Z * kick.target.pos.Z < 0
					and math.abs(origin.Z - kick.target.pos.Z) >= 41
				then
					passType = "switch"
				else
					passType = nil
				end
				if passType then
					passTypes[passType] += 1
					trackedReception = self.reception
				end
			end
			return result
		end
		function match:collected(actor)
			local track = passType and self.reception == trackedReception
			local previous = self.stats.passes[2]
			local result = collected(self, actor)
			if track then
				passTypes[passType .. "Completed"] += self.stats.passes[2] - previous
				trackedReception, passType = nil, nil
			end
			return result
		end
	else
		-- Reference builds may release the ball during performKick.
		local performKick = match.performKick
		function match:performKick(actor, ...)
			local openPlay = self.phase == "Playing" and self.restart == nil
			local previous, origin = self.stats.shots[2], actor.pos
			local result = performKick(self, actor, ...)
			countShot(openPlay, origin, previous)
			return result
		end
	end

	local nextCommand, thirdSeconds, sawHalftime = 0, 0, false
	for tick = 1, 12000 do
		nextCommand = pilot(match, field, fixture.policy, nextCommand)
		match:step(tune.Step)
		if dependencies.betweenSteps and tick % 300 == 0 then
			dependencies.betweenSteps()
		end
		if match.phase == "Halftime" then
			sawHalftime = true
		elseif match.phase == "Fulltime" then
			break
		elseif match.phase == "Playing" and match.ball.owner and match.ball.owner.side == "A" then
			if match.ball.pos.X * match.attackDir("A") >= field.HalfLength / 3 then
				thirdSeconds += tune.Step
			end
		end
	end
	local result = match:snapshot()
	assert(
		sawHalftime and result.phase == "Fulltime" and result.half == 2,
		string.format(
			"Fixture %d / level %d must reach the final whistle (phase %s, half %d, clock %d)",
			seed,
			difficulty,
			result.phase,
			result.half,
			result.clock
		)
	)
	assert(result.clock == 5400 + result.addedTime, "Fixture must play through regulation and added time")
	return {
		goals = result.score[2],
		goalsAgainst = result.score[1],
		shots = result.stats.shots[2],
		openPlayShots = openPlayShots,
		setPieceShots = result.stats.shots[2] - openPlayShots,
		boxShots = boxShots,
		passes = result.stats.passes[2],
		possession = result.stats.possession[2],
		thirdSeconds = thirdSeconds,
		through = passTypes.through,
		throughCompleted = passTypes.throughCompleted,
		cross = passTypes.cross,
		crossCompleted = passTypes.crossCompleted,
		switch = passTypes.switch,
		switchCompleted = passTypes.switchCompleted,
	}
end

return function(dependencies)
	local results, totals = {}, { {}, {}, {} }
	local seedOffset = dependencies.seedOffset or 0
	assert(seedOffset == math.floor(seedOffset), "Seed offset must be an integer")
	local fixtureCount = 0
	local header =
		"Fixture | Policy | Seed | Level | Score H-A | AI shots (total/open play/set piece/open play in box) | AI passes | AI possession | AI final-third seconds | Through, cross, switch (completed/attempted)"
	print(header)
	for id, fixture in fixtures do
		if dependencies.fixture and dependencies.fixture ~= id then
			continue
		end
		fixtureCount += 1
		results[id] = {}
		local seed = (fixture.seed + seedOffset - 1) % seedRange + 1
		for difficulty, name in difficulties do
			local result = matchResult(dependencies, fixture, difficulty, seed)
			results[id][difficulty] = result
			for _, metric in metrics do
				totals[difficulty][metric] = (totals[difficulty][metric] or 0) + result[metric]
			end
			print(
				string.format(
					"%d (%d-%d, %s) | %s | %d | %s | %d-%d | %d/%d/%d/%d | %d | %d%% | %.1f | %d/%d, %d/%d, %d/%d",
					id,
					fixture.home,
					fixture.away,
					fixture.formation,
					fixture.policy,
					seed,
					name,
					result.goalsAgainst,
					result.goals,
					result.shots,
					result.openPlayShots,
					result.setPieceShots,
					result.boxShots,
					result.passes,
					result.possession,
					result.thirdSeconds,
					result.throughCompleted,
					result.through,
					result.crossCompleted,
					result.cross,
					result.switchCompleted,
					result.switch
				)
			)
			if dependencies.betweenMatches then
				dependencies.betweenMatches()
			end
		end
	end
	assert(fixtureCount > 0, "Select a valid fixture")
	print(string.format("Means over %d fixtures per level", fixtureCount))
	for difficulty, name in difficulties do
		local row = totals[difficulty]
		for _, metric in metrics do
			row[metric] /= fixtureCount
		end
		print(
			string.format(
				"%s | AI goals %.2f | H goals %.2f | shots %.2f | open play %.2f | set pieces %.2f | box %.2f | passes %.2f | possession %.2f%% | final-third %.2fs | through %.2f/%.2f | cross %.2f/%.2f | switch %.2f/%.2f",
				name,
				row.goals,
				row.goalsAgainst,
				row.shots,
				row.openPlayShots,
				row.setPieceShots,
				row.boxShots,
				row.passes,
				row.possession,
				row.thirdSeconds,
				row.throughCompleted,
				row.through,
				row.crossCompleted,
				row.cross,
				row.switchCompleted,
				row.switch
			)
		)
	end
	for difficulty = 2, #difficulties do
		for _, metric in { "shots", "openPlayShots", "boxShots", "goals" } do
			local more, equal, fewer = 0, 0, 0
			for _, row in results do
				local difference = row[difficulty][metric] - row[difficulty - 1][metric]
				if difference > 0 then
					more += 1
				elseif difference < 0 then
					fewer += 1
				else
					equal += 1
				end
			end
			print(
				string.format(
					"%s vs %s | %s | more %d, equal %d, fewer %d",
					difficulties[difficulty],
					difficulties[difficulty - 1],
					metric,
					more,
					equal,
					fewer
				)
			)
		end
	end
	print(string.format("%d complete matched games", fixtureCount * #difficulties))
	return { totals = totals, fixtures = results }
end
