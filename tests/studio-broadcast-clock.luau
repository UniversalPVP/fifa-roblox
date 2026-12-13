-- Run in Studio's Server DataModel. No changes to the live match or profile.
local Server = game.ServerScriptService.PleinAxeServer
local Match = require(Server.Match)
local step = require(game.ReplicatedStorage.PleinAxe.Constants).Match.Step
local folder = Instance.new("Folder")
local ballPart = Instance.new("Part")
local match = Match.new({ footballers = folder, ball = ballPart })
local function advance(frames)
	for _ = 1, frames do
		match:step(step)
	end
end
match:start({
	home = 1,
	away = 2,
	homeKit = 2,
	awayKit = 1,
	formation = "4-3-3",
	tactic = "Attack",
	mode = "Match",
	width = 3,
	depth = 2,
	press = 1,
	duration = 1,
	difficulty = 2,
	presentation = true,
})
local ball = match.ball
local function start()
	match:clearScene()
	match:cancelKick()
	match:finishDecision()
	match.phase, match.restart, match.periodStarted = "Playing", nil, true
	match.clock, match.half, match.addedTime = 25, 1, nil
	match.aiTime = match.time + 10
	match.replayIncident = nil
	ball:reset(Vector3.zero)
	ball:take(match.home[11], match.time)
end
local times = {}
for _, skip in { false, true } do
	start()
	local scored = match.score[1]
	match:goal("H", Vector3.xAxis * 105)
	local id = match.replayIncident.id
	assert(not match:skipReplay(id), "No early skip")
	local initial = match.time
	while match.scene do
		advance(1)
	end
	assert(not match:skipReplay(id + 1), "Ignore stale replay command")
	if skip then
		assert(match:skipReplay(id) and not match:skipReplay(id), "Only one replay skip")
	end
	while match.phase == "Goal" and match.time - initial < 8 do
		advance(1)
	end
	assert(
		match.restart and match.restart.side == "A" and match.score[1] == scored + 1,
		"One goal and correct kickoff"
	)
	local elapsed = match.time - initial
	assert(math.abs(match.clock - 25 - elapsed) < 0.001, "No clock catch-up")
	table.insert(times, elapsed)
end
assert(times[1] - times[2] > 2, "Skip did not shorten replay")
local cases = 0
for _, kind in { "FreeKick", "Offside", "Touch", "GoalKick", "Corner" } do
	for _, skip in { false, true } do
		start()
		match:resetPositions()
		local point = if kind == "Corner"
			then Vector3.new(104, 0, 67)
			elseif kind == "Touch" then Vector3.new(12, 0, -68)
			elseif kind == "GoalKick" then Vector3.new(-94, 0, 0)
			else Vector3.new(13, 0, 0)
		ball:reset(point - Vector3.xAxis)
		if kind == "FreeKick" or kind == "Offside" then
			local victim, other = match.home[10], match.away[10]
			victim.pos, other.pos = point, point + Vector3.xAxis
			match:stopForDecision(match:newDecision(kind, "H", point, other, victim, nil, false, 1.55))
		else
			match:queueRestart(kind, "H", point, 0.46)
		end
		local restart = match.restart
		advance(25)
		if skip then
			if match.decision then
				assert(match:skipDecision(match.decision.id), "Decision skip")
			else
				assert(match:skipPreparation(restart.id), "Preparation skip")
			end
		end
		local before = match.clock
		match:pause()
		advance(30)
		assert(match.clock == before, "Pause")
		match:resume()
		advance(575)
		assert(
			match.restart == restart and math.abs(match.clock - 35) < 0.0001 and match:snapshot().restart.ready,
			"Real-time stop " .. kind
		)
		local taker = restart.taker
		local nextAction = if kind == "Touch" then "throw" else "pass"
		assert(match:performKick(taker, nextAction, 0.4, taker.face, nil, 2), "Kick " .. kind)
		for _ = 1, 80 do
			if match.phase == "Playing" then
				break
			end
			advance(1)
		end
		assert(match.phase == "Playing" and not match.restart and ball.lastTouch == taker, "Correct taker")
		local active = match.clock
		advance(1)
		assert(match.clock - active > step * 2, "Acceleration restored")
		cases += 1
	end
end
start()
match:select(match.home[1])
match:queueRestart("Kickoff", "A", Vector3.zero, 0.46, true)
assert(not match.selected.keeper and match.selected.pos.Magnitude < 35, "Opponent kickoff focus")
local locked = match.home[3]
match:select(locked)
match.playerCareerActor = locked
match:queueRestart("Kickoff", "A", Vector3.zero, 0.46, true)
assert(match.selected == locked, "Career focus")
folder:Destroy()
ballPart:Destroy()
return { goalTimes = times, restarts = cases }
