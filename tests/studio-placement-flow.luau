-- Execute in the Server DataModel of a PLEIN AXE playtest.
local Server = game:GetService("ServerScriptService"):WaitForChild("PleinAxeServer")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local Match = require(Server.Match)
local Restarts = require(Server.Restarts)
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

local result = { checks = 0, restarts = 0, frames = 0, shortened = 0, examined = 0, repairs = 0 }
local function verify(c, n)
	assert(c, n)
	result.checks += 1
end
local function tick()
	match:step(dt)
end
local function ready()
	local r = match.restart
	for _ = 1, 320 do
		if match:restartReady() then
			break
		end
		verify(not match.pendingKick and match.restart == r, "premature release")
		tick()
	end
	verify(match:restartReady(), "timeout " .. r.kind)
	match:render(1, true)
	for _, actor in match.actors do
		if not actor.sentOff then
			local p = actor.visual.frames[6].Position
			verify((Vector3.new(p.X, 0, p.Z) - actor.pos).Magnitude < 0.01, "render " .. actor.id .. " " .. r.kind)
			result.frames += 1
		end
	end
end
local function release()
	local r = match.restart
	local move, power = Restarts.defaultKick(r)
	if r.side == "H" then
		match:action(if move == "throw" then "pass" else move, power, r.taker.face, 2)
	end
	for _ = 1, 220 do
		if not match.restart then
			break
		end
		verify(match.restart == r and match.ball.vel.Magnitude == 0, "early movement")
		tick()
	end
	verify(match.phase == "Playing" and not match.restart and not match.pendingKick, "release " .. r.kind)
	verify(match.ball.lastTouch == r.taker, "touch " .. r.kind)
	result.restarts += 1
end
match:start(options)
local first = match.restart
verify(first.taker.role == "BU", "striker starts")
local firstDeadline = first.readyAt
first.readyAt = match.time
verify(not match:restartReady(), "timer cannot bypass walkout")
first.readyAt = firstDeadline
verify(not match:restartReady(), "intro lock")
match:pause()
match:applyTactics({ tactic = "Attack", formation = "4-2-3-1", width = 3, depth = 2, press = 1 })
match:resume()
verify(first.taker.role == "BU" and first.taker == match.selected, "tactical update")
verify(match:skipScene(match.scene.id), "skip")
ready()
release()
match.aiTime = match.time + 500
local function prepare(kind, side, p)
	match:resetPositions()
	match.ball:reset(p)
	match:queueRestart(kind, side, p, 0.46, kind == "Kickoff")
end
local cases = {
	Kickoff = zero,
	Corner = X * 104 + Z * 67.1,
	FreeKick = X * 70,
	Touch = X * 31 + Z * 68,
	GoalKick = -X * 95 + Z * 7,
	Offside = -X * 88 + Z * 18,
	Penalty = X * 83,
}
for half = 1, 4 do
	if half > 1 then
		match:nextPeriod()
	end
	match.clock = (if half == 1 then 0 elseif half == 2 then 2700 elseif half == 3 then 5400 else 6300)
	verify(match.restart == nil or match.restart.side == (if half % 2 == 1 then "H" else "A"), "restart period")
	for _, side in { "H", "A" } do
		for kind, p in cases do
			local point = p * match.attackDir(side)
			local reference = {}
			for _, skip in { false, true } do
				prepare(kind, side, point)
				local r = match.restart
				local move, power = Restarts.defaultKick(r)
				if r.preparation then
					local deadline = r.readyAt
					r.readyAt = match.time
					verify(not match:restartReady(), "timer cannot bypass preparation")
					r.readyAt = deadline
				end
				if kind == "GoalKick" then
					local pivot = match:getTarget(r.taker, "pass", r.taker.face)
					verify(
						pivot ~= nil
							and (pivot.role == "MC" or pivot.role == "MDC")
							and (pivot.pos - r.point).Magnitude < 17,
						"short outlet"
					)
				elseif kind == "Kickoff" then
					verify(r.taker.role == "BU", "striker before kickoff")
					for _, a in match.actors do
						if a.keeper or a.role == "DC" or a.role == "DG" or a.role == "DD" then
							verify(a.pos == a.base, "shifted defensive line")
						end
					end
				end
				verify(not match:performKick(r.taker, move, power, r.taker.face), "early kick")
				if skip and r.preparation then
					for _ = 1, 15 do
						tick()
					end
					verify(match:skipPreparation(r.id), "skip " .. kind)
					verify(not match:skipPreparation(r.id), "duplicate skip")
					result.shortened += 1
				end
				ready()
				for _, a in match.actors do
					if skip then
						verify((reference[a] - a.pos).Magnitude < 0.001, "divergence " .. kind)
						result.examined += 1
					else
						reference[a] = a.pos
					end
				end
				release()
			end
		end
		task.wait()
	end
end
match.half = 1
match.clock = 45
local function disrupt(kind, name)
	prepare(kind, "H", cases[kind])
	ready()
	local r = match.restart
	local move, power = Restarts.defaultKick(r)
	local actor = r.taker
	if name == "wall" then
		r.wall[1].pos = zero
	elseif name == "circle" then
		match.away[10].pos = zero
	elseif name == "keeper" then
		r.penaltyKeeper.pos -= X * 5
	elseif name == "box" then
		match.away[7].pos = r.point
	elseif name == "facing" then
		actor.face = -actor.face
	elseif name == "ball" then
		match.ball.pos += Z * 2
	elseif name == "sentOff" then
		actor.sentOff = true
	else
		actor.pos += X * 5
	end
	r.autoAt = match.time
	verify(not match:snapshot().restart.ready, name .. " signal")
	verify(not match:performKick(actor, move, power, actor.face), name .. " command")
	tick()
	verify(not match.pendingKick and match.restart == r, name .. " automatic")
	if name == "sentOff" then
		verify(actor ~= r.taker and match.selected == r.taker, "new taker")
	end
	ready()
	release()
	result.repairs += 1
end
disrupt("Corner", "ball")
disrupt("Kickoff", "circle")
disrupt("Touch", "taker")
disrupt("Penalty", "keeper")
disrupt("Offside", "box")
disrupt("FreeKick", "wall")
disrupt("GoalKick", "facing")
disrupt("Kickoff", "sentOff")
prepare("FreeKick", "H", cases.FreeKick)
ready()
match:action("shoot", 0.7, X, 2)
verify(match.pendingKick ~= nil, "windup")
match:pause()
match:resume()
verify(not match.pendingKick and match:restartReady(), "pause/return")
match:action("shoot", 0.7, X, 2)
local intent = match.pendingKick
local r = match.restart
while match.time + dt + 0.00001 < intent.at do
	tick()
end
r.wall[2].pos = r.point
tick()
verify(not match.pendingKick and match.restart == r and match.ball.vel == zero, "late drift")
ready()
release()
prepare("Corner", "H", cases.Corner)
local outgoing = match.restart.taker
match:pause()
local incoming = match:snapshot().substitutions.bench[2]
verify(match.substitutions:request(match, outgoing.id, incoming.id), "request change")
match:resume()
verify(match.restart.taker.id == incoming.id and not match:restartReady(), "new taker substitution")
ready()
release()
match.away[1].sentOff = true
prepare("Penalty", "H", cases.Penalty)
verify(match.restart.penaltyKeeper ~= match.away[1], "emergency cover")
ready()
release()
match:menu()
verify(match.phase == "Menu" and not match.restart, "end")
footballers:Destroy()
ballPart:Destroy()
return result
