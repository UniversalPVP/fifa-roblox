-- Studio, server, one paused quick match. This fixture drives a separate Match
-- through real restart placement, input, release and recovery, at simulation rate.
-- Run studio-setplay-camera on the client to inspect the resulting world poses.
-- Set extended to true to measure and record all four free kick techniques.
local extended = true
-- Leave nil for native 60 Hz. At 30 Hz, 0 samples on the impact step
-- and 1 on the step immediately after. Never export sparse footage.
local parity = nil
local baseline = false -- Only set true for historical records before 2.88.
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and #game.Players:GetPlayers() == 1, "Play Solo, serveur")
local codec = game:GetService("EncodingService")
local Match = require(game.ServerScriptService.PleinAxeServer.Match)
local C = require(game.ReplicatedStorage.PleinAxe.Constants)
local dt, v = C.Match.Step, Vector3.new
local shelf = Instance.new("Folder")
shelf.Name = "SetPlayQA288"
local folder, part = Instance.new("Folder"), Instance.new("Part")
local match = Match.new({ footballers = folder, ball = part }, true)
local function pose(cf)
	return string.pack("<ffffffffffff", cf:GetComponents())
end

-- Sample the front three 12-point rings from FootballerKit.bootShape.
-- This is a geometric estimate at the impact point, not an ankle distance
-- and not a test of the final triangles rasterized by the client.
local toe =
	{ { -0.321, 0.029, -0.043, 0.029 }, { -0.299, 0.094, -0.032, 0.059 }, { -0.245, 0.125, -0.023, 0.074 } }
local function signed(x, p)
	return math.sign(x) * math.abs(x) ^ p
end
local function clearance(actor, foot, point)
	local rig = actor.visual
	local shoe = rig.frames[if foot < 0 then 9 else 10]
	local width = if actor.shape then actor.shape.foot or 1 else 1
	local scale = v(width, 1, 1 + (width - 1) * 0.79) * rig.scale
	local localBall = shoe:PointToObjectSpace(point)
	local minimum = math.huge
	for _, row in toe do
		local tip = math.clamp((-row[1] - 0.19) / 0.131, 0, 1)
		for i = 0, 11 do
			local a = i * math.pi / 6
			local p = v(
				signed(math.cos(a), 0.85) * row[2] * 0.91 - 0.023 * foot * tip,
				row[3] - signed(math.sin(a), 0.77) * row[4] + 0.008 * tip ^ 2,
				row[1]
			)
			minimum = math.min(minimum, (p * scale - localBall).Magnitude)
		end
	end
	return minimum - C.Ball.Radius
end

-- Only the taker, goalkeeper and actual wall are reproduced. Each stream has
-- exactly one character's world-space transforms or one ball, not a live rig.
local function stage(name, expectedId, expectedFrame, power, direction)
	match:start({
		home = 1,
		away = 2,
		homeKit = 2,
		awayKit = 1,
		formation = "4-3-3",
		tactic = "Balanced",
		mode = "Match",
		width = 2,
		depth = 2,
		press = 2,
		duration = 1,
		difficulty = 2,
	})
	assert(#folder:GetChildren() == 22, "Effectif incomplet")
	match.random = Random.new(288)
	match.clock, match.aiTime = 120, match.time + 30
	local ball = match.ball
	local moving = name == "Run"
	local free = name == "Curl" or name == "Straight" or name == "Driven" or name == "Chip"
	local actor, wall
	if moving then
		match.phase, match.scene, match.restart = "Playing", nil, nil
		for i, a in match.actors do
			a.pos, a.face, a.vel, a.intent = v(-78 + 5 * i, 0, 48), Vector3.xAxis, Vector3.zero, Vector3.zero
		end
		match.home[1].pos, match.away[1].pos = v(-99, 0, 0), v(99, 0, 0)
		actor = match.home[8]
		actor.pos = v(20, 0, 0)
		match:select(actor)
		ball:reset(actor.pos + v(0.94, 0, 0.27))
		ball:take(actor, match.time)
	else
		local spot = if free then v(64, 0, -9) else v(C.Field.HalfLength - C.Field.PenaltyDistance, 0, 0)
		match:queueRestart(if free then "FreeKick" else "Penalty", "H", spot, 0.5)
		actor, wall = match.restart.taker, match.restart.wall
		for i = 1, 720 do
			if match:restartReady() then
				break
			end
			match:step(dt)
			match:render(nil, true)
			if i % 45 == 0 then
				task.wait()
			end
		end
		assert(match:restartReady() and match.selected == actor, "Reprise indisponible " .. name)
		assert(not free or #wall >= 3, "Mur manquant")
	end

	local tracks = { actor, match.away[1] }
	for _, defender in wall or {} do
		table.insert(tracks, defender)
	end
	local data = Instance.new("Folder")
	data.Name, data.Parent = name, shelf
	local frames = { ball = {} }
	local expressions = {}
	for _, player in tracks do
		frames[player.id] = {}
	end
	local function advance(skip)
		match:step(dt)
		if skip then
			return
		end
		match:render(nil, true)
		for _, player in tracks do
			local chunks = {}
			for i, cf in player.visual.frames do
				chunks[i] = pose(cf)
			end
			table.insert(frames[player.id], table.concat(chunks))
		end
		table.insert(frames.ball, pose(match.displayBall))
		table.insert(expressions, actor.visual.expression or "focus")
		if #frames.ball % 45 == 0 then
			task.wait()
		end
	end

	-- The two penalties use the same point in the timing ring, opposite targets.
	local warmup = if moving then 127 else math.round(C.SetPiece.PenaltyPeriod / (2 * dt))
	for i = 0, warmup - 1 do
		if moving then
			match.input, match.inputAt, match.sprint =
				if i >= 30 then direction else Vector3.zero, match.time, i >= 55
		end
		advance()
	end
	local kind = if name == "Chip" or name == "Panenka"
		then "lob"
		elseif name == "Curl" or name == "Placed" then "finesse"
		else "shoot"
	local technique = if name == "Driven" then "Drive" else nil
	match:action(kind, power, direction, 2, if name == "Curl" then 0.31 else nil, technique)
	local kick = assert(match.pendingKick, "Tir refusé " .. name)
	local windup = math.round((kick.at - match.time) / dt)
	local impact = warmup + windup
	local result = {
		player = actor.id,
		action = actor.action,
		expected = expectedId,
		windup = windup,
		wall = if wall then #wall else 0,
		contact = impact,
		activeSamples = 0,
		verified = false,
	}
	local foot = actor.actionFoot or actor.visual.preferredLeg
	local maxToeStep = 0
	local oldBoot = actor.visual.frames[if foot < 0 then 9 else 10].Position
	for i = 1, windup + 43 do
		if moving then
			match.input, match.inputAt, match.sprint = direction, match.time, true
		end
		local skip = parity ~= nil and (i - windup) % 2 ~= parity
		advance(skip)
		if skip then
			continue
		end
		local boot = actor.visual.frames[if foot < 0 then 9 else 10]
		if oldBoot then
			local delta = (boot.Position - oldBoot).Magnitude
			if delta > maxToeStep then
				maxToeStep, result.peakAt = delta, i - windup
			end
		end
		oldBoot = boot.Position
		local cursor = actor.visual.soccerCapture
		if cursor and cursor.weight > 0 then
			result.activeSamples += 1
		end
		if i == windup - (if parity == 0 then 2 else 1) then
			result.gapBefore = clearance(actor, foot, ball.pos)
		elseif i == windup + (parity or 0) then
			assert(not ball.owner and not match.pendingKick and not match.restart, "Ballon retenu " .. name)
			assert(ball.contactKind == "shoot" and ball.vel.Magnitude > 1, "Impact absent " .. name)
			result.speed, result.foot = ball.vel.Magnitude, foot
			result.toeGap = clearance(actor, foot, ball.contactPosition)
			result.displayGap = clearance(actor, foot, match.displayBall.Position)
			result.advance = (match.displayBall.Position - ball.contactPosition).Magnitude
			if not baseline then
				assert(result.advance < 0.001 and math.abs(result.displayGap) < 0.06, "Décalage visible " .. name)
			end
			result.clip = if cursor and cursor.weight > 0 then cursor.id else 0
			result.sourceFrame = if result.clip > 0 then cursor.frame else 0
			result.weight = if result.clip > 0 then cursor.weight else 0
			-- 2.87 did not sample a capture on a free kick. Keep that baseline
			-- recordable and explicitly mark missing or mistimed takes.
			result.verified = result.clip == expectedId
				and math.abs(result.sourceFrame - expectedFrame) < 0.01
				and result.weight > 0.9
				and math.abs(result.toeGap) < 0.04
				and result.gapBefore > 0
		end
	end
	result.maxBootStep = maxToeStep
	result.endPhase = match.phase
	data:SetAttribute("Taker", actor.id)
	data:SetAttribute("Impact", impact)
	data:SetAttribute("Foot", foot)
	data:SetAttribute("Frames", #frames.ball)
	data:SetAttribute("Tracks", #tracks + 1)
	data:SetAttribute("Expressions", table.concat(expressions, ","))
	for id, stream in frames do
		local item = Instance.new("StringValue")
		item.Name = id
		item.Value = buffer.tostring(codec:Base64Encode(buffer.fromstring(table.concat(stream))))
		item.Parent = data
	end
	return result
end

local function check()
	local results = {}
	results.Curl = stage("Curl", 11, 294, 0.79, v(41, 0, 14).Unit)
	results.Drive = stage("Drive", 10, 393, 0.76, v(0.66, 0, 0.75).Unit)
	results.Placed = stage("Placed", 11, 294, 0.58, v(0.66, 0, -0.75).Unit)
	results.Run = stage("Run", 9, 155, 0.86, Vector3.xAxis)
	if extended then
		results.Straight = stage("Straight", 9, 155, 0.74, v(41, 0, 15).Unit)
		results.Driven = stage("Driven", 10, 393, 0.70, v(41, 0, 17).Unit)
		results.Chip = stage("Chip", 11, 294, 0.53, v(41, 0, 12).Unit)
		results.Panenka = stage("Panenka", 11, 294, 0.47, Vector3.xAxis)
	end
	if not baseline then
		for name, outcome in results do
			assert(outcome.verified, "Prise ou impact incorrect " .. name)
		end
	end
	return results
end
local ok, result = xpcall(check, debug.traceback)
folder:Destroy()
part:Destroy()
if not ok then
	shelf:Destroy()
	error(result)
end
if parity ~= nil then
	shelf:Destroy()
	return result
end
local prior = game.ReplicatedStorage:FindFirstChild(shelf.Name)
if prior then
	prior:Destroy()
end
shelf.Parent = game.ReplicatedStorage
return result
