-- Execute in the Server DataModel of a PLEIN AXE playtest.
local Server = game:GetService("ServerScriptService"):WaitForChild("PleinAxeServer")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local Match = require(Server.Match)
local MatchScenes = require(Server.MatchScenes)
local RefereeReactions = require(Server.RefereeReactions)
local footballers = Instance.new("Folder")
local ballPart = Instance.new("Part")
local match = Match.new({ footballers = footballers, ball = ballPart })
local options = {
	home = 1,
	away = 2,
	homeKit = 2,
	awayKit = 1,
	formation = "4-4-2",
	tactic = "Attack",
	mode = "Match",
	width = 3,
	depth = 2,
	press = 1,
	duration = 1,
	presentation = true,
	difficulty = 2,
}

local dt = Constants.Match.Step
local X, Z = Vector3.xAxis, Vector3.zAxis
local zero = Vector3.zero
local result = { contacts = {}, samples = 0, checks = 0 }
local function check(condition, name)
	assert(condition, name)
	result.checks += 1
end
local function reset()
	match:start(options)
	match:clearScene()
	match.phase, match.restart, match.periodStarted = "Playing", nil, true
	match.aiTime = match.time + 12
	local scorer = match.home[11]
	for i, a in match.actors do
		a.pos = Vector3.new(-42 + i, 0, -36 + i * 3)
		a.face = if a.side == "H" then X else -X
	end
	scorer.pos = X * 80
	return scorer, match.home[7], match.away[3]
end
local function advance(ticks)
	for _ = 1, ticks do
		match:step(dt)
	end
end
local function goalFixture(direction, emote, skip)
	local lead, mate = reset()
	mate.pos = lead.pos - X * 5 + Z * direction * 7
	match.home[9].pos = lead.pos - X * 8 - Z * direction * 8
	match.ball.lastTouch = lead
	match:goal("H", X * 105)
	local scene = match.scene
	local pair = scene.pair
	check(pair and scene.partnerId == mate.id and pair.partner == mate, "partner not selected")
	check(match:chooseCelebration(scene.id, emote), "choice")
	check(not match:chooseCelebration(scene.id, emote), "duplicate")
	local a, b = lead.pos, mate.pos
	if skip then
		check(match:skipScene(scene.id), "skip goal")
		check(not match:skipScene(scene.id), "double skip")
	else
		local minimum = math.huge
		local hands = math.huge
		for i = 0, math.floor(scene.duration / dt) do
			local time = match.time
			local pos, _, _, p = MatchScenes.goalPose(scene, lead, time)
			local target, _, _, q = MatchScenes.goalPose(scene, mate, time)
			minimum = math.min(minimum, (pos - target).Magnitude)
			if i % 2 == 0 then
				match:render(nil, true)
				result.samples += 1
				if p.reach > 0.97 then
					local first = lead.visual.frames[if p.mirror == 1 then 14 else 13]
					local second = mate.visual.frames[if q.mirror == 1 then 14 else 13]
					hands = math.min(hands, (first.Position - second.Position).Magnitude)
				end
			end
			advance(1)
		end
		check(lead.pos == a and mate.pos == b, "staging moved a player")
		check(minimum > 1.10, "overlap")
		check(hands < 0.26, "contact " .. tostring(hands))
		table.insert(result.contacts, { hand = hands, spacing = minimum, emote = emote, direction = direction })
		local rep = match:snapshot().replay
		check(not match.scene and not match.goalCelebration and rep and rep.ready, "handoff")
		check(match:skipReplay(rep.id), "skip replay")
	end
	advance(1)
	check(
		match.phase == "Kickoff" and match.score[1] == 1 and match.restart.side == "A" and match.ball.vel == zero,
		"restart"
	)
	return match.restart.taker.id
end
for _, name in { "Arms", "Fist", "Jump", "Salute" } do
	for _, side in { -1, 1 } do
		local shown = goalFixture(side, name, false)
		check(shown == goalFixture(side, name, true), "different taker")
		task.wait()
	end
end

do
	local lead, mate, rival = reset()
	mate.sentOff = true
	mate.pos = lead.pos - X
	match.ball.lastTouch = lead
	match:goal("H", X * 105)
	check(not match.scene.partnerId, "sent off partner")
	mate.sentOff = false
	advance(40)
	check(match:chooseCelebration(match.scene.id, "Jump") and match.scene.lateChoice, "late emote")
	check(match:skipScene(match.scene.id) and not match.goalCelebration, "stale emote")
	advance(1)
	check(match.phase == "Kickoff" and match.restart.side == "A", "late restart")
	lead, mate, rival = reset()
	rival.pos = lead.pos - X * 4
	mate.pos = lead.pos + Z * 6
	match.away[1].pos = lead.pos + X * 16
	for _, cause in { "Wide", "Saved", "Post" } do
		match:presentMiss({ actor = lead, point = lead.pos + X * 17, cause = cause })
		local miss = match.missReaction
		local t = match.time + 0.52
		local p = MatchScenes.missPose(miss, lead, t, true, 2, nil, lead.pos + X * 8)
		check(p and p.mood == "disappointed", "shooter " .. cause)
		check(not MatchScenes.missPose(miss, lead, t, true, 1, nil, lead.pos + X), "loose ball")
		check(not MatchScenes.missPose(miss, lead, t, true, 1, lead, lead.pos + X * 7), "possession")
		check(not MatchScenes.missPose(miss, lead, t, true, 11, nil, lead.pos + X * 14), "sprint")
		if cause == "Saved" then
			local keeper = match.away[1]
			local defender = MatchScenes.missPose(miss, rival, t, true, 3, keeper, keeper.pos)
			check(defender and defender.mood == "satisfied", "defender")
			check(not MatchScenes.missPose(miss, rival, t, true, 3, nil, keeper.pos), "save is loose")
			check(MatchScenes.missPose(miss, keeper, t, true, 1, keeper, keeper.pos).mood == "satisfied", "keeper")
		end
		local before = match.clock
		check(
			match:skipScene(miss.id)
				and not match:snapshot().missReaction
				and not match.missReaction
				and match.clock == before,
			"skip miss"
		)
	end
	lead.pos = X * 4
	rival.pos = X * 2
	local calming = match.away[7]
	calming.pos = X * 2 + Z * 3
	local decision = match:newDecision("FreeKick", "H", lead.pos, rival, lead, "Yellow", false, 2)
	local response = RefereeReactions.sample(decision, calming, decision.at + 0.56, "FreeKick", nil)
	check(decision.calming == calming and response and response.arm > 0.8, "mediation")
	check(
		not RefereeReactions.sample(decision, calming, decision.at + decision.duration + 0.1, "FreeKick", nil),
		"expired"
	)
end
for _, outcome in { "H", "A", "Draw" } do
	local lead, mate, rival = reset()
	lead.pos = zero
	mate.pos = Z * 4
	rival.pos = -Z * 4
	match.away[7].pos = -Z * 8
	match.score = { if outcome == "H" then 2 else 1, if outcome == "A" then 2 else 1 }
	match.ball:reset(lead.pos + X)
	match:finish()
	local scene = match.scene
	check(scene and scene.partnerId and scene.kind == "Fulltime", "pair " .. outcome)
	local hero = scene.leader
	local mateRole = scene.pair.partner
	check((mateRole.side == hero.side) == (outcome ~= "Draw"), "role " .. outcome)
	local origin = hero.pos
	for i = 1, 82 do
		advance(2)
		match:render(nil, true)
		if i == 42 then
			local _, _, _, p = MatchScenes.pose(scene, hero, match.time)
			local _, _, _, q = MatchScenes.pose(scene, mateRole, match.time)
			local a = hero.visual.frames[if p.mirror == 1 then 14 else 13]
			local b = mateRole.visual.frames[if q.mirror == 1 then 14 else 13]
			result[outcome] = (a.Position - b.Position).Magnitude
			check(result[outcome] < 0.37, "final contact " .. tostring(result[outcome]))
		end
	end
	check(
		hero.pos == origin and match:skipScene(scene.id) and not match.scene and match.phase == "Fulltime",
		"end " .. outcome
	)
	task.wait()
end
match:clearScene()
footballers:Destroy()
ballPart:Destroy()
return result
