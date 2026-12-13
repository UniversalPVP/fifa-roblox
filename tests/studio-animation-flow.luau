-- Run in Studio. Sample actual rig targets before network encoding, with the
-- same deterministic paths, poses and contact times at each visual cadence.
local Server = game.ServerScriptService.PleinAxeServer
local Shared = game.ReplicatedStorage.PleinAxe
local Config = require(Shared.Config)
local Constants = require(Shared.Constants)
local Arena = require(Server.Arena)
local React = require(Server.RefereeReactions)
local Footballers = require(Server.Footballers)
local dt = Constants.Match.Step
local folder = Instance.new("Folder")
local actors = Config.newTeam("H", 1, 1, "4-3-3")
local runner, keeper = actors[11], actors[1]
local field = Arena.spawnFootballer({ footballers = folder }, runner)
local gloves = Arena.spawnFootballer({ footballers = folder }, keeper)
local zero, X, Z = Vector3.zero, Vector3.xAxis, Vector3.zAxis
local R = Constants.Ball.Radius
local stats = {}
local function peak(s, k, x)
	assert(x == x and x < 1e5, k)
	s[k] = math.max(s[k] or 0, math.round(x * 10000) / 10000)
end
local function run(name, interval, goalie, phase, ticks, pose)
	local rig = if goalie then gloves else field
	local actor = if goalie then keeper else runner
	local s = stats[name] or { pins = 0, samples = 0 }
	stats[name] = s
	rig.gait, rig.lastPosition, rig.lastTime, rig.locomotion = phase, nil, nil, nil
	actor.pos, actor.face, actor.vel, actor.stamina = zero, X, zero, 1
	actor.intent, actor.jockey, actor.sprint, actor.matchPace = zero, false, false, Constants.Player.MatchPace
	local prev, anchors, previousPos = {}, {}, zero
	for i = 0, ticks do
		local time = i * dt
		local action, age, m = pose(actor, i, time)
		if i % interval ~= 0 then
			continue
		end
		m.velocity = actor.vel
		m.stream = true
		Arena.pose(rig, actor.pos, actor.face, actor.vel.Magnitude, time, action, age, m)
		local f = rig.frames
		local root = f[1]
		s.samples += 1
		local transport = actor.pos - previousPos
		if prev[1] then
			local _, r = prev[1]:ToObjectSpace(root):ToAxisAngle()
			peak(s, "torsoTurn", math.deg(math.abs(r)))
			peak(s, "body", (root.Position - prev[1].Position - transport).Magnitude)
			for _, j in { 13, 14 } do
				peak(s, "hand", (f[j].Position - prev[j].Position - transport).Magnitude)
			end
		end
		for j = 1, 2 do
			local boot = f[8 + j]
			local foot = rig.feet[j]
			local last = prev[8 + j]
			local a = anchors[j]
			if last then
				local delta = boot.Position - last.Position
				peak(s, "step", (delta - transport).Magnitude)
				if
					foot.anchor
					and a
					and (foot.anchor - a).Magnitude < 1e-4
					and not action
					and not m.reaction
					and not m.touchTime
					and not m.receiveTime
					and not m.approach
				then
					peak(s, "slip", Vector3.new(delta.X, 0, delta.Z).Magnitude)
					s.pins += 1
				end
			end
			anchors[j] = foot.anchor
			for _, z in { -0.235, 0.197 } do
				peak(s, "below", -(boot * Vector3.new(0, -0.129, z) * rig.scale).Y)
			end
		end
		if age and m.contactTime and math.abs(age - m.contactTime) < 1e-5 and m.ballPosition then
			local index = if m.actionFoot < 0 then 9 else 10
			local toe = f[index] * Vector3.new(0, 0, -0.285 * rig.scale)
			peak(s, "miss", math.abs((m.ballPosition - toe).Magnitude - R))
		end
		if not action and not m.reaction then
			peak(s, "cross", -(f[10].Position - f[9].Position):Dot(rig.locomotion.basis.RightVector))
		end
		previousPos = actor.pos
		for j = 1, 15 do
			prev[j] = f[j]
		end
	end
end
local function check(interval)
	for _, phase in { 0.08, 0.36, 0.59, 0.87 } do
		for _, name in { "stride", "defense", "keeper" } do
			run(name, interval, name == "keeper", phase, 252, function(a, i)
				local defensive = name ~= "stride"
				a.intent = if defensive
					then (if i < 68 then Z elseif i < 119 then -X elseif i < 205 then -Z else zero)
					elseif i < 39 then X * 0.26
					elseif i < 119 then X
					elseif i < 156 then Z
					elseif i < 177 then zero
					elseif i < 219 then -X
					else zero
				a.sprint = i >= 78 and i < 148 and not defensive
				a.jockey = name == "defense"
				a.lookAt = if defensive then X else nil
				if i > 0 then
					Footballers.move(a, dt, i * dt)
				end
				return nil, nil, { keeperReady = name == "keeper", keeperAlert = 0.85, jockey = a.jockey }
			end)
		end
		for _, case in
			{
				{ "pass", 3, 0.31 },
				{ "shoot", 5, 0.42 },
				{ "slide", 7, 0.75 },
				{ "tackle", 4, 0.39 },
				{ "keeperPunt", 23, 0.74 },
				{ "keeperClear", 14, 0.74 },
			}
		do
			local name, lead, duration = case[1], case[2], case[3]
			local goalie = string.find(name, "keeper") == 1
			run(name, interval, goalie, phase, 108, function(a, i)
				local age = (i - 42) * dt
				a.vel = if goalie
					then zero
					else X * (if name == "slide" and age > 0 then math.max(0, 18 - 36 * age) else 9)
				if i > 0 then
					a.pos += a.vel * dt
				end
				if age < 0 or age >= duration then
					return nil, nil, {}
				end
				local m =
					{ contactTime = lead * dt, actionDuration = duration, actionFoot = 1, actionDirection = X }
				m.ballPosition = a.pos + Vector3.new(1.13 - math.max(0, age - m.contactTime) * a.vel.X, R, 0.24)
				return name, age, m
			end)
		end
		run("control", interval, false, phase, 122, function(a, i, t)
			a.vel = X * 11
			a.pos = a.vel * t
			local m = { carrying = i >= 36, ballVelocity = if i < 36 then -X * 22 else X * 12 }
			if i < 36 then
				m.approach = a.pos + Vector3.new(1.72 + (36 - i) * dt * 33, R, 0.28)
			else
				m.receiveTime, m.receiveBall, m.receiveFoot = 0.6, X * (0.6 * 11) + Vector3.new(1.72, R, 0.28), 1
				local n = math.floor((i - 36) / 13)
				local side = if n % 2 == 0 then 1 else -1
				if n > 0 then
					m.touchTime = (36 + n * 13) * dt
					m.touchBall = X * (m.touchTime * 11) + Vector3.new(1.25, R, 0.24 * side)
					m.touchFoot = side
				end
				m.nextTouchTime = (49 + n * 13) * dt
				m.ballPosition = a.pos + Vector3.new(1.25, R, -side * 0.24)
				m.predictedFoot = -side
			end
			return nil, nil, m
		end)
	end
	local d = {
		victim = runner,
		point = zero,
		at = 0.25,
		duration = 1.8,
		kind = "Foul",
		style = 1,
		slide = true,
		positions = { [runner] = { pos = zero } },
	}
	run("fall", interval, false, 0, 122, function(a, _, t)
		return nil, nil, { reaction = React.sample(d, a, t, "FreeKick", nil) }
	end)
	run("interrupt", interval, false, 0.2, 75, function(_, i)
		local age = (i - 24) * dt
		if age >= 0 and age < 0.18 then
			return "shoot",
				age,
				{ actionFoot = 1, contactTime = 0.083, actionDuration = 0.42, actionDirection = X }
		end
		return nil, nil, {}
	end)
	for _, name in { "saveJump", "diveLeft", "diveHighRight", "saveLow", "smother", "keeperThrow" } do
		run(name, interval, true, 0, 112, function(_, _, t)
			local age = t - 0.5
			local length = if name == "keeperThrow" then 0.74 else 0.89
			if age < 0 or age >= length then
				return nil, nil, { keeperReady = true, keeperAlert = 1 }
			end
			local side = if name == "diveLeft" then -1 else 1
			local lead = if name == "keeperThrow" then 0.38 else 0.18
			return name,
				age,
				{ actionFoot = side, contactTime = lead, actionDuration = length, actionDirection = X }
		end)
	end
	return stats
end
local out = {}
for _, interval in { 1, 2, 3 } do
	stats = {}
	out[tostring(60 / interval)] = check(interval)
	task.wait()
end
folder:Destroy()
-- Keep the same measurements available on the pre-change place.
if Constants.Animation then
	local function checkContactPivot()
		local Locomotion = require(Server.FootballerLocomotion)
		for _, index in { 1, 2 } do
			local side = 2 * index - 3
			for _, kicking in { false, true } do
				local foot = { anchor = Z * side * 0.3, shoe = Z * side * 0.3, planted = true }
				local other = { anchor = -Z * side * 0.3, shoe = -Z * side * 0.3, planted = true }
				local rig = { feet = { other, other }, gait = if side == 1 then 0.63 else 0.13 }
				rig.feet[index] = foot
				local state = {
					basis = CFrame.lookAt(zero, X),
					position = zero,
					travel = X,
					scale = 1,
					elapsed = dt,
					time = 10,
					speed = 5,
					pace = 5,
					load = 0,
					move = 1,
					brake = 1,
					compression = 0,
					defense = 0,
					goalie = 0,
					shuffle = 0,
					backward = 0,
					sideways = 0,
					lateral = 0,
					support = 0.46,
					reach = 0.6,
					rate = 2,
					advancing = true,
					run = 0.5,
					sprint = 0,
					pivotFoot = index,
					pivotUntil = 10.14,
				}
				Locomotion.planFeet(
					rig,
					state,
					0,
					side,
					if kicking then 0 else 0.1,
					0,
					-side,
					0,
					side,
					if kicking then 0.1 else 0
				)
				assert(
					state.pivotFoot == nil and foot.target and not foot.anchor and not foot.planted,
					"contact during pivot"
				)
			end
		end
	end
	checkContactPivot()
	for _, row in out do
		assert(row.defense.cross < 0.02 and row.keeper.cross < 0.02, "shuffle crossed")
		assert(row.stride.slip < 0.025 and row.keeper.slip < 0.025, "support drift")
		assert(row.interrupt.torsoTurn < 23 and row.control.step < 1.3, "transition")
		for _, motion in row do
			assert(motion.below < 0.02 and (not motion.miss or motion.miss < 0.075), "boot contact")
		end
	end
end
return out
