-- Run in Studio's Server DataModel. The live game, DataStores, input and
-- characters stay untouched. Each fixture starts a new isolated 11v11 game.
-- The flight/line crossing, event, posing, replay window and restart run on
-- the real server. Shots are scripted; this is not a test of AI intentions.
local server = game.ServerScriptService.PleinAxeServer
local Match = require(server.Match)
local MatchScenes = require(server.MatchScenes)
local Footballers = require(server.Footballers)
local C = require(game.ReplicatedStorage.PleinAxe.Constants)
local renderRigs = true
local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
local dt, field = C.Match.Step, C.Field
local last = math.floor((C.Celebration.SceneDuration - C.Celebration.MinimumRemaining) / dt + 1e-5)
local before = math.floor(0.24 / dt)
local root = Instance.new("Folder")
local pitch, ballPart = Instance.new("Folder"), Instance.new("Part")
pitch.Parent, ballPart.Parent = root, root
local match = Match.new({ model = if renderRigs then root else nil, footballers = pitch, ball = ballPart })
local result = {
	cases = {}, failures = {}, crossings = 0, sampled = 0, handoffs = 0, choices = 0, maxRootStep = 0,
	maxHandStep = 0, minSpacing = 100, maxBlendStep = 0, checks = 0, restart = 0,
}
local function check(ok, label)
	assert(ok, label)
	result.checks += 1
end

local function flight(c)
	match:start({
		home = 1, away = 2, homeKit = 2, awayKit = 1,
		formation = "4-4-2", tactic = "Balanced", mode = "Match",
		width = 2, depth = 2, press = 2, duration = 4, difficulty = 2,
		presentation = not c.noReplay,
	})
	match:clearScene()
	match.phase, match.restart, match.periodStarted = "Playing", nil, true
	match.aiTime, match.selectionLock = match.time + 12, match.time + 12
	match.half = c.half or 1
	if c.ending then
		match.clock, match.addedTime = match:nominalLimit() - 3.6, 0
	elseif c.winner then
		match.clock = match:nominalLimit() - 180
	end
	local side, other = if c.away then "A" else "H", if c.away then "H" else "A"
	local idx = if c.away then 2 else 1
	local team, rivals = match:team(side), match:team(other)
	match.score[3 - idx] = c.behind or 0
	local axis = X * match.attackDir(side)
	for i, a in match.actors do
		a.pos = X * (-38 + i % 11 * 7.1) + Z * (if a.side == "H" then 35 else -34)
		a.face = if a.side == side then axis else -axis
		a.vel, a.intent = Vector3.zero, Vector3.zero
	end
	local striker, marker = team[10], rivals[3]
	local d = c.distance or 7
	local z = if c.post then field.GoalHalfWidth - 0.78 else 2
	local start = axis * (field.HalfLength - d) + Z * z
	striker.pos = start - axis * 0.97
	if side == "H" then
		match:select(striker, 1)
	end
	if c.pair then
		team[7].pos = striker.pos - axis * 5 + Z * (7 * c.pair)
		team[9].pos = striker.pos - axis * 8 - Z * (8 * c.pair)
	end
	marker.pos = striker.pos - Z * 6
	rivals[4].pos = striker.pos - Z * 11
	if c.keeper then
		rivals[1].pos, rivals[1].saveAt = start + axis * 2 - Z * 8, match.time + 2
		Footballers.action(rivals[1], "diveLeft", match.time - 0.27, 1.21)
	end
	if c.moving then
		striker.vel = axis * 10 + Z * 1.8
	end
	local ball = match.ball
	ball:reset(start)
	if c.header then
		-- Incoming cross at the receiver. The final header is initiated via
		-- the match API, including its windup and contact authorization.
		ball.pos = start + Y * 3.45 - Z * 0.9
		ball:release(team[6], Z * 15 + Y * 1.2, match.time)
		ball:recordContact("pass", team[6])
		check(match:performKick(striker, "shoot", 0.42, axis, nil, 2, c.away), "header input")
		check(match.pendingKick.heading, "heading not selected")
	elseif c.strike then
		ball:take(striker, match.time)
		check(match:performKick(striker, "shoot", 0.42, axis, nil, 2, c.away), "shoot input")
	else
		local toucher = if c.own then marker else striker
		if c.own then
			marker.pos, striker.pos = start - axis, start - axis * 4 + Z * 6
		end
		if c.bounce then
			ball.pos = start + Y * 1.3
		end
		ball:release(toucher, axis * 83 + Y * (if c.bounce then -12 else 4.5), match.time)
		ball.touchTime = match.time
		ball:recordContact("shoot", toucher)
	end
	local priorContact = ball.contactSequence
	local bounced, headed = false, false
	for _ = 1, 80 do
		local down = ball.vel.Y < 0
		match:step(dt)
		bounced = bounced or (down and ball.vel.Y > 0)
		-- Match:releaseKick uses "header" for the movement and impulse but
		-- reports a shot on the ball. Verify the actual new aerial contact.
		if c.header and not headed and ball.contactSequence > priorContact then
			local height = ball.contactPosition.Y - striker.pos.Y
			check(striker.action == "header" and ball.contactKind == "shoot"
				and ball.contactActor == striker.id and ball.lastTouch == striker, "wrong header contact")
			check(height >= 2.65 and height <= 4.23 and ball.vel:Dot(axis) > 0, "invalid header trajectory")
			result.headerHeight = height
			headed = true
		end
		if match.phase ~= "Playing" then
			break
		end
	end
	check(match.phase == "Goal" and match.score[idx] == 1, "line crossing " .. match.phase)
	check(not c.header or headed, "no header contact")
	check(not c.bounce or bounced, "missing turf contact")
	check(math.abs(ball.pos.X - axis.X * (field.HalfLength + C.Ball.Radius)) < 0.01, "wrong goal line")
	result.crossings += 1
	return striker, marker, other, idx
end

local function scenario(c)
	local striker, marker, other, idx = flight(c)
	local scene, start, event, deadline = match.scene, match.time, match.event, match.phaseAt
	local lead = scene.leader
	local expected = if c.own then "OwnGoal" elseif c.behind == 1 then "Equalizer"
		elseif c.behind then "Chasing" elseif c.winner or (c.ending and c.half == 2) then "Winner" else "Goal"
	check(scene.variant == expected and scene.actorId == striker.id, "hero or variant " .. scene.variant)
	local replay = match:snapshot().replay
	check(if c.noReplay then replay == nil else replay and not replay.ready and replay.kind == "Goal", "replay onset")
	if c.own or c.away then
		check(not match:chooseCelebration(scene.id, "Jump"), "unauthorized choice")
	end
	if c.own then
		check(not match.goalScorer and scene.unlucky == marker and scene.actorId ~= marker.id, "own-goal credit")
	end
	if c.pair then
		check(scene.pair and scene.partnerId == match:team(lead.side)[7].id, "missing partner")
	else
		check(not scene.pair, "unexpected partner")
	end
	local _, _, initial = MatchScenes.goalPose(scene, lead, start)
	check((initial - lead.vel).Magnitude < 0.001, "lost momentum")
	check(not c.moving or initial.Magnitude > 1, "stationary fixture")
	local origin = lead.pos
	local previous, previousWeight, peak, hand, contact = nil, 0, 0, 0, false
	local shot, salute, fist, clap, down, flightPeak = nil, false, false, false, false, false
	local tick = 0
	while match.scene == scene and tick < 240 do
		if c.choice and tick == (c.tick or 0) then
			local old, oldTime = scene.action, lead.actionStart
			check(not match:chooseCelebration(scene.id - 1, c.choice), "stale choice")
			local accepted = match:chooseCelebration(scene.id, c.choice)
			check(accepted ~= (c.expired == true), "choice at " .. tick)
			if accepted then
				result.choices += 1
				check(scene.lateChoice == (tick * dt > 0.24), "late boundary")
				check(scene.action == C.Celebration.Poses[c.choice].action, "wrong emote")
				if c.same then
					check(scene.action == old and lead.actionStart == oldTime and not scene.previous, "gesture restarted")
				end
				check(not match:chooseCelebration(scene.id, "Salute"), "duplicate gesture")
			end
		end
		local pos, face, _, p = MatchScenes.goalPose(scene, lead, match.time)
		check(pos and math.abs(face.Magnitude - 1) < 0.001 and lead.pos == origin, "invalid root or tactical movement")
		local w = p.soccerBlend or 0
		result.maxBlendStep = math.max(result.maxBlendStep, math.abs(w - previousWeight))
		check(math.abs(w - previousWeight) < 0.22, "abrupt gesture blend")
		previousWeight = w
		if w > 0.92 then
			shot = p.soccerScene
		end
		salute = salute or (p.brow or 0) > 0.97
		fist = fist or (p.chest or 0) > 0.70
		clap = clap or (p.clap or 0) > 0.97
		if tick == 70 then
			local _, _, _, q = MatchScenes.goalPose(scene, marker, match.time)
			check(q and q.mood == "disappointed", "defensive reaction")
			check(not c.own or (q.temples or 0) > 0.75, "own-goal reaction")
		end
		if scene.pair then
			local partner = scene.pair.partner
			local mate, _, _, q = MatchScenes.goalPose(scene, partner, match.time)
			local gap = (mate - pos).Magnitude
			check(gap > 1.1, "partner overlap")
			result.minSpacing = math.min(result.minSpacing, gap)
			contact = contact or ((p.reach or 0) > 0.97 and q.reach > 0.97)
			check((p.reach or 0) <= 0.01 or w < 0.01, "contact during gesture")
		end
		-- Sample every simulation step for interrupted gestures. Other cases
		-- also run the real 22-rig path, at key points to bound test duration.
		if renderRigs and (c.detail or tick % 10 == 0) then
			match:render(nil, true)
			local f = lead.visual.frames
			result.sampled += 1
			local height = f[1].Y / (lead.visual.scale or 1)
			down = down or height < 1.88
			flightPeak = flightPeak or height > 2.76
			if previous and c.detail then
				peak = math.max(peak, (f[1].Position - previous[1].Position).Magnitude)
				for _, j in { 13, 14 } do
					hand = math.max(hand, (f[j].Position - previous[j].Position).Magnitude)
				end
			end
			for _, j in { 1, 9, 10, 13, 14, 15 } do
				check(f[j].Position.Magnitude < 180, "invalid pose")
			end
			previous = table.clone(f)
		end
		match:step(dt)
		tick += 1
	end
	result.maxRootStep = math.max(result.maxRootStep, peak)
	result.maxHandStep = math.max(result.maxHandStep, hand)
	if renderRigs then
		check(peak < 0.42 and hand < 0.66, string.format("pose jump %.3f / %.3f", peak, hand))
	end
	check(tick < 240 and not match.goalCelebration, "scene exit")
	if not c.noReplay then
		check(match.event == event and match.phaseAt == deadline, "event duplicated or restart rescheduled")
	end
	check(not c.pair or contact == (not scene.noContact), "partner handshake")
	if c.choice and not c.expired then
		if c.choice == "Salute" then
			check(salute, "salute")
		elseif c.choice == "Fist" and (c.winner or c.behind == 1) then
			check(fist, "upright fist")
		else
			local takes = { Arms = 13, Fist = 12, Jump = 14 }
			check(shot == takes[c.choice], "capture " .. tostring(shot))
			if renderRigs then
				check(c.choice ~= "Jump" or flightPeak, "jump height")
			end
		end
	end
	if renderRigs then
		check(not c.slide or down, "slide did not lower hips")
	end
	check(not c.own or clap, "own-goal team acknowledgement")
	local playback = match:snapshot().replay
	if not c.noReplay then
		check(playback and playback.ready and playback.id == replay.id, "replay handoff")
		result.handoffs += 1
	end
	for _ = 1, 170 do
		if match.phase ~= "Goal" then
			break
		end
		match:step(dt)
	end
	check(match.score[idx] == 1 and match.score[3 - idx] == (c.behind or 0), "score duplicated")
	check(not match:snapshot().replay and not match:snapshot().goalCelebration, "residual event")
	if c.ending then
		check(match.phase == (if c.half == 2 then "Fulltime" else "Halftime"), "period exit " .. match.phase)
	else
		check(match.phase == "Kickoff" and match.restart.side == other and not match.ball.owner, "restart " .. match.phase)
		result.restart += 1
	end
end

local cases = {
	{ name = "Arms", choice = "Arms", pair = 1 },
	{ name = "Fist", choice = "Fist", pair = -1, slide = true },
	{ name = "Jump", choice = "Jump", pair = 1 },
	{ name = "Salute", choice = "Salute", pair = -1 },
	{ name = "auto-home", moving = true },
	{ name = "auto-away", away = true, half = 2, pair = 1 },
	{ name = "before", choice = "Jump", tick = before, pair = 1 },
	{ name = "after", choice = "Salute", tick = before + 1, pair = -1 },
	{ name = "same-low", choice = "Fist", tick = 60, same = true, slide = true, pair = 1, detail = true },
	{ name = "low-jump", choice = "Jump", tick = 65, slide = true, pair = -1, detail = true },
	{ name = "low-salute", choice = "Salute", tick = 66, slide = true, detail = true },
	{ name = "last-jump", choice = "Jump", tick = last, slide = true, detail = true },
	{ name = "last-salute", choice = "Salute", tick = last, slide = true, detail = true },
	{ name = "expired", choice = "Arms", tick = last + 1, expired = true },
	{ name = "long", distance = 46, half = 2 },
	{ name = "cross-header", header = true, away = true, distance = 9 },
	{ name = "rebound", bounce = true, distance = 20 },
	{ name = "own-home", own = true },
	{ name = "own-away", own = true, away = true },
	{ name = "keeper-down", keeper = true },
	{ name = "near-post", post = true, away = true },
	{ name = "before-half", ending = true, distance = 4 },
	{ name = "before-full", ending = true, half = 2, distance = 4 },
	{ name = "winner", half = 2, winner = true, choice = "Fist", pair = 1 },
	{ name = "level", behind = 1, choice = "Fist", pair = -1 },
	{ name = "chasing", behind = 2 },
	{ name = "no-replay", noReplay = true },
	{ name = "player-strike", strike = true, choice = "Arms" },
	{ name = "auto-strike", strike = true, away = true, half = 2 },
}
for _, c in cases do
	local ok, err = pcall(scenario, c)
	if ok then
		table.insert(result.cases, c.name)
	else
		table.insert(result.failures, c.name .. " · " .. tostring(err))
	end
	if renderRigs then
		task.wait()
	end
end
root:Destroy()
assert(#result.failures == 0, table.concat(result.failures, "\n"))
return result
