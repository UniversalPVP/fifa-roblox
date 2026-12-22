-- QA only. Run on the Studio server in a paused local quick match, then run
-- studio-motion-camera.luau on the client. Never part of the Rojo place.
local Server = game.ServerScriptService.PleinAxeServer
local Match = require(Server.Match)
local C = require(game.ReplicatedStorage.PleinAxe.Constants)
local dt = C.Match.Step
local folder, part = Instance.new("Folder"), Instance.new("Part")
local v = Vector3.new
local shelf = Instance.new("Folder")
shelf.Name = "PoseQA285"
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

local function exercise()
	local match = Match.new({ footballers = folder, ball = part })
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
	match.random = Random.new(285)
	local ball = match.ball
	local results = { follow = {} }
	local function setup()
		match:clearInput()
		match:cancelKick()
		match.phase, match.scene, match.restart = "Playing", nil, nil
		match.reception, match.offside, match.shotReaction = nil, nil, nil
		match.clock, match.aiTime = 120, match.time + 30
		for i, a in match.actors do
			a.pos, a.face, a.vel, a.intent = v(-78 + 5 * i, 0, 48), Vector3.xAxis, Vector3.zero, Vector3.zero
			a.kickAt, a.stunUntil, a.sprint, a.jockey, a.protect = 0, 0, false, false, false
			a.actionStart, a.actionContact, a.actionEnd, a.lookAt, a.pendingTackle = nil, nil, nil, nil, nil
		end
		match.home[1].pos, match.away[1].pos = v(-99, 0, 0), v(99, 0, 0)
	end

	local function diagnostics(actor)
		local rig = actor.visual
		local c = rig.soccerCapture
		if not c or c.weight <= 0 then
			return
		end
		local d = results[tostring(c.id)]
		if not d then
			d = { samples = 0, peak = 0, delta = 0, torso = 0, maxWeight = 0 }
			results[tostring(c.id)] = d
		end
		if d.old then
			for _, i in { 1, 2, 3, 11, 12, 13, 14, 15 } do
				local from, to = d.old[i], rig.frames[i]
				local _, r = from:ToObjectSpace(to):ToAxisAngle()
				local deg = math.deg(math.abs(r))
				if deg > d.peak then
					d.peak = deg
					d.worst = i
					d.at = c.frame
				end
				if i == 1 then
					d.torso = math.max(d.torso, deg)
				end
				d.delta = math.max(d.delta, (from.Position - to.Position).Magnitude)
			end
		end
		d.old = table.clone(rig.frames)
		d.samples += 1
		d.maxWeight = math.max(d.maxWeight, c.weight)
	end
	local function checkContact(id, player, tick, impact)
		if tick >= impact - 2 and tick <= impact then
			local foot = player.actionFoot or player.visual.preferredLeg
			local gap = clearance(player, foot, if tick == impact then ball.contactPosition else ball.pos)
			results[tostring(id)].gaps = results[tostring(id)].gaps or {}
			table.insert(results[tostring(id)].gaps, gap)
			if tick == impact then
				assert(math.abs(gap) < 0.03, "Écart du crampon sur la prise " .. id .. " = " .. gap)
			else
				assert(gap > 0, "Contact anticipé sur la prise " .. id .. " = " .. gap)
			end
		end
	end
	local function capture(label, actor, frame, reference)
		diagnostics(actor)
		local rig = actor.visual
		local item = Instance.new("StringValue")
		item.Name = label .. frame
		item:SetAttribute("Index", actor.index)
		item:SetAttribute("Expression", rig.expression)
		local chunks = {}
		local function pack(cf)
			table.insert(chunks, string.pack("<ffffffffffff", reference:ToObjectSpace(cf):GetComponents()))
		end
		for _, cf in rig.frames do
			pack(cf)
		end
		pack(match.displayBall)
		-- Server to local Studio preview only, no live remotes.
		item.Value = string.gsub(table.concat(chunks), ".", function(x)
			return string.format("%02x", string.byte(x))
		end)
		item.Parent = shelf
	end
	setup()
	local actor = match.home[8]
	local aim = Vector3.xAxis
	actor.pos, actor.face = v(20, 0, 0), aim
	match:select(actor)
	ball:reset(actor.pos + aim * 0.94 + v(0, 0, 0.27))
	ball:take(actor, match.time)
	local ref = CFrame.lookAt(actor.pos, actor.pos + aim)
	for i = 0, 189 do
		match.input, match.inputAt, match.sprint = if i >= 30 then aim else Vector3.zero, match.time, i >= 55
		if i == 127 then
			match:action("shoot", 0.86, aim, 2)
			assert(match.pendingKick, "Pas de tir")
		end
		match:step(dt)
		match:render(nil, true)
		capture("run", actor, i, ref)
		checkContact(9, actor, i, 131)
		if i >= 131 and i <= 135 then
			local f = actor.visual.frames
			local boot = f[if (actor.actionFoot or actor.visual.preferredLeg) == 1 then 10 else 9]
			table.insert(results.follow, (boot.Position - f[1].Position):Dot(aim))
		end
		if i == 131 then
			local sample = actor.visual.soccerCapture
			assert(sample.id == 9 and math.abs(sample.frame - 155) < 0.001 and sample.weight == 1, "Power Kick")
			results["9"].impact, results["9"].tick = sample.frame, i
			results.shot = {
				contact = ball.contactKind,
				speed = ball.vel.Magnitude,
				foot = actor.actionFoot or actor.visual.preferredLeg,
				frame = i,
			}
			assert(ball.contactKind == "shoot" and not ball.owner, "Frappe absente")
		end
	end
	-- Pulling the striking foot towards the old ball position made it recoil
	-- relative to the hips while the runner continued forward.
	assert(
		results.follow[3] > results.follow[1] and results.follow[5] > results.follow[3],
		"Pied freiné après le tir"
	)
	setup()
	match:queueRestart("Touch", "H", v(19, 0, C.Field.HalfWidth), 1.1)
	local restart = match.restart
	local thrower = restart.taker
	local basis = CFrame.lookAt(thrower.pos, thrower.pos + thrower.face)
	local ticks = 0
	while not match:restartReady() and ticks < 720 do
		match:step(dt)
		match:render(nil, true)
		ticks += 1
		if restart.readyAt - match.time <= 1.05 then
			capture("throw", thrower, math.round((match.time - restart.readyAt) / dt), basis)
		end
	end
	assert(match:restartReady(), "Remise indisponible")
	match:action("pass", 0.35, thrower.face, 2)
	assert(match.pendingKick.kind == "throw", "Pas de touche")
	for i = 1, 47 do
		match:step(dt)
		match:render(nil, true)
		capture("throw", thrower, i, basis)
		if i == 10 then
			local sample = thrower.visual.soccerCapture
			assert(sample.id == 7 and math.abs(sample.frame - 394) < 0.001 and sample.weight == 1, "Throw In")
			results["7"].impact, results["7"].tick = sample.frame, i
			results.throw =
				{ contact = ball.contactKind, speed = ball.vel.Magnitude, id = thrower.index, frame = i }
		end
	end
	for _, kind in { "pass", "shoot", "finesse" } do
		setup()
		local player
		if kind == "pass" then
			player = match.home[8]
			player.pos, player.face = v(20, 0, 0), aim
			match.home[10].pos = player.pos + aim * 18
			match:select(player)
			ball:reset(player.pos + aim * 0.94 + v(0, 0, -0.27))
			ball:take(player, match.time)
			for _ = 1, 16 do
				match:step(dt)
				match:render(nil, true)
			end
		else
			match:queueRestart("Penalty", "H", v(C.Field.HalfLength - C.Field.PenaltyDistance, 0, 0), 0.15)
			player = match.restart.taker
			for _ = 1, 720 do
				if match:restartReady() then
					break
				end
				match:step(dt)
				match:render(nil, true)
			end
			assert(match:restartReady(), "penalty not ready")
		end
		local ref2 = CFrame.lookAt(player.pos, player.pos + aim)
		match:action(kind, 0.65, aim, 2)
		assert(match.pendingKick, kind .. " refusé")
		local contactTick = math.round((match.pendingKick.at - match.time) / dt)
		local key = if kind == "pass" then 8 elseif kind == "shoot" then 10 else 11
		local target = if key == 8 then 83 elseif key == 10 then 393 else 294
		for i = 1, contactTick + 18 do
			match:step(dt)
			match:render(nil, true)
			capture("p" .. key .. "_", player, i, ref2)
			checkContact(key, player, i, contactTick)
			if i == contactTick then
				local sample = player.visual.soccerCapture
				assert(
					sample
						and sample.id == key
						and math.abs(sample.frame - target) < 0.001
						and sample.weight > 0.9
						and not ball.owner
						and ball.vel.Magnitude > 1,
					kind .. " prise absente " .. tostring(player.action)
				)
				results[tostring(key)].impact = sample.frame
				results[tostring(key)].tick = i
			end
		end
	end
	for _, id in { 7, 8, 9, 10, 11 } do
		local info = assert(results[tostring(id)], "prise " .. id)
		assert(info.peak < 50 and info.torso < 23, "saut de rotation " .. id .. " " .. info.peak)
		info.old = nil
	end
	return results
end
local ok, result = pcall(exercise)
folder:Destroy()
part:Destroy()
assert(ok, tostring(result))
local old = game.ReplicatedStorage:FindFirstChild(shelf.Name)
if old then
	old:Destroy()
end
shelf.Parent = game.ReplicatedStorage
return result
