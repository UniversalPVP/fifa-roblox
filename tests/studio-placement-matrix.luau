-- Execute in the Server DataModel of a PLEIN AXE playtest.
local Server = game:GetService("ServerScriptService"):WaitForChild("PleinAxeServer")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local Match = require(Server.Match)
local Config = require(Shared.Config)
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

local X, Z = Vector3.xAxis, Vector3.zAxis
local zero = Vector3.zero

-- Same matrix on the old and new builds. Count scenarios, not pairs.
local result = { total = 0, overlaps = 0, backwards = 0, wrongRole = 0, illegal = 0, blockedLane = 0, byKind = {} }
local field = Constants.Field
local stress = false
local function sample(kind, side, point, cluster)
	local dir = match.attackDir(side)
	match:resetPositions()
	for i, a in match.actors do
		if a.sentOff then
			continue
		end
		if cluster then
			a.pos = point + X * ((i % 3) - 1) * 0.45 + Z * (i % 7 - 3) * 0.42
			a.face = X
		end
	end
	match.ball:reset(point)
	match:queueRestart(kind, side, point, 0.46, kind == "Kickoff")
	local r = match.restart
	local crossed, wrong, illegal, blocked = false, false, false, false
	local defenders = if side == "H" then match.away else match.home
	local function inside(p)
		return p.X * dir <= -(field.HalfLength - field.PenaltyDepth) and math.abs(p.Z) <= field.PenaltyHalfWidth
	end
	for i, a in match.actors do
		if a.sentOff then
			continue
		end
		local d = (point - a.pos).Magnitude
		for j = 1, i - 1 do
			if not match.actors[j].sentOff and (a.pos - match.actors[j].pos).Magnitude < 1.95 then
				crossed = true
			end
		end
		if a == r.taker then
			continue
		end
		if (point - a.pos):Dot(a.face) < -0.01 then
			wrong = true
		end
		if kind == "Kickoff" and a.pos.X * match.attackDir(a.side) > 0 then
			illegal = true
		end
		if kind == "Penalty" then
			if a == defenders[1] then
				if
					math.abs(a.pos.X * dir - field.HalfLength) > 0.5
					or math.abs(a.pos.Z) >= field.GoalHalfWidth
				then
					illegal = true
				end
			elseif d < field.CenterCircleRadius or a.pos.X * dir >= field.HalfLength - field.PenaltyDepth then
				illegal = true
			end
		elseif a.side ~= side then
			if kind == "GoalKick" then
				if inside(a.pos) then
					illegal = true
				end
			else
				if d < (if kind == "Touch" then Constants.Match.ThrowInDistance else field.CenterCircleRadius) then
					illegal = true
				end
				if (kind == "Offside" or kind == "FreeKick") and inside(point) and inside(a.pos) then
					illegal = true
				end
			end
		end
		local lane = r.taker.pos - point
		local near = point + lane * math.clamp((a.pos - point):Dot(lane) / lane:Dot(lane), 0, 1)
		if (a.pos - near).Magnitude < 1.95 then
			blocked = true
		end
	end
	local tally = result.byKind[kind] or { cases = 0, overlaps = 0 }
	result.byKind[kind] = tally
	tally.cases += 1
	result.total += 1
	if crossed then
		result.overlaps += 1
		tally.overlaps += 1
	end
	if wrong then
		result.backwards += 1
	end
	if illegal then
		result.illegal += 1
	end
	if blocked then
		result.blockedLane += 1
	end
	if kind == "Kickoff" and r.taker.role ~= "BU" then
		result.wrongRole += 1
	end
	match.time = r.readyAt
	if stress then
		assert(match:restartReady(), "not ready " .. kind)
	end
end
match:start(options)
match:clearScene()
for _, formation in Config.FormationOrder do
	for half = 1, 2 do
		match.half = half
		Config.applyFormation(match.home, formation, match.attackDir("H"))
		Config.applyFormation(match.away, "4-3-3", match.attackDir("A"))
		for _, side in { "H", "A" } do
			local d = match.attackDir(side)
			sample("Kickoff", side, zero, false)
			for _, cluster in { false, true } do
				sample("Penalty", side, X * 83 * d, cluster)
				for _, z in { -1, 1 } do
					sample("Touch", side, X * 104 * d + Z * 68 * z, cluster)
					sample("Touch", side, X * -11 * d + Z * 68 * z, cluster)
					sample("Corner", side, X * 104 * d + Z * 67.1 * z, cluster)
					sample("GoalKick", side, X * -95 * d + Z * 7 * z, cluster)
					sample("FreeKick", side, X * 72 * d + Z * 2 * z, cluster)
					sample("FreeKick", side, X * 102 * d + Z * 42 * z, cluster)
					sample("FreeKick", side, X * -98 * d + Z * 3 * z, cluster)
					sample("Offside", side, X * -92 * d + Z * 10 * z, cluster)
					sample("Offside", side, X * -23 * d + Z * 32 * z, cluster)
				end
			end
			task.wait()
		end
	end
end
match:queueRestart("Kickoff", "H", zero, 0, true)
local restart = match.restart
restart.taker.pos += X * 8
result.readyMisplaced = match:snapshot().restart.ready
result.acceptedMisplaced = match:performKick(restart.taker, "pass", 0.5, -X, nil, 2)

-- Extra permutations for builds with placement validation. Dismissed players
-- retain an old pose in the roster but no longer occupy a spot on the field.
if Server:FindFirstChild("RestartLayout") then
	match:cancelKick()
	local baseline = result
	result = { total = 0, overlaps = 0, backwards = 0, wrongRole = 0, illegal = 0, blockedLane = 0, byKind = {} }
	stress = true
	local random = Random.new(237)
	for _, home in Config.FormationOrder do
		for _, away in Config.FormationOrder do
			for half = 1, 4 do
				match.half = half
				Config.applyFormation(match.home, home, match.attackDir("H"))
				Config.applyFormation(match.away, away, match.attackDir("A"))
				for _, a in match.actors do
					a.sentOff = false
				end
				if half > 1 then
					for _ = 1, half - 1 do
						match.home[random:NextInteger(2, 9)].sentOff = true
						match.away[random:NextInteger(2, 9)].sentOff = true
					end
				end
				for _, side in { "H", "A" } do
					local d = match.attackDir(side)
					local sign = if random:NextNumber() < 0.5 then -1 else 1
					local line = random:NextNumber(-104, 104)
					local flank = random:NextNumber(-67, 67)
					sample("Kickoff", side, zero, false)
					sample("GoalKick", side, X * -95 * d + Z * 7 * sign, true)
					sample("Penalty", side, X * 83 * d, true)
					sample("Touch", side, X * line + Z * 68 * sign, true)
					sample("Corner", side, X * 104 * d + Z * 67.1 * sign, true)
					sample("Offside", side, X * line + Z * flank, true)
					sample("FreeKick", side, X * math.min(72, line) * d + Z * flank, true)
					sample(
						"FreeKick",
						side,
						X * random:NextNumber(42, 72.9) * d + Z * random:NextNumber(-34, 34),
						false
					)
				end
				task.wait()
			end
		end
	end

	baseline.stress = result
	result = baseline
end
footballers:Destroy()
ballPart:Destroy()
return result
