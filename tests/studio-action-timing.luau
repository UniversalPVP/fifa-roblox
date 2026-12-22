-- Play, server. Isolated 22-player match. One streamed pose evaluation per
-- fixed simulation step. This does not measure rendered pixels or network lag.
local Server = game.ServerScriptService.PleinAxeServer
local Match = require(Server.Match)
local Gesture = require(Server.FootballGesture)
local Restarts = require(Server.Restarts)
local C = require(game.ReplicatedStorage.PleinAxe.Constants)
local dt = C.Match.Step
assert(math.abs(dt - 1 / 60) < 1e-8, "Ce test suppose un pas de 60 Hz")
local folder, part = Instance.new("Folder"), Instance.new("Part")
local v = Vector3.new
local function round(x)
	return math.round(x * 10000) / 10000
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
	local results = { hz = 60, maxStepDelta = 0, cases = {}, cancelled = false }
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

	local function field(side, leg, kind, power, angle)
		setup()
		local team = match:team(side)
		local actor = team[11]
		local aim = v(match.attackDir(side), 0, angle).Unit
		actor.pos, actor.face = Vector3.zero, aim
		team[10].pos = aim * 17
		ball:reset(aim * 0.94 + v(-aim.Z, 0, aim.X) * (leg * 0.34))
		ball:take(actor, match.time)
		if side == "H" then
			match:select(actor)
			match:action(kind, power, aim, 2)
		else
			assert(match:performKick(actor, kind, power, aim, nil, 2), "Frappe visiteur refusée")
		end
		assert(actor.actionFoot == leg, "Mauvais pied pour " .. kind)
	end

	local function sample(label)
		local kick = assert(match.pendingKick, "Pas de préparation " .. label)
		local actor = kick.actor
		local foot = actor.actionFoot or actor.visual.preferredLeg
		local throwing = kick.kind == "throw"
		local event = match.event
		local physics, gesture, gap, brace, release, marker, count = nil, nil, nil, -math.huge, nil, nil, 0
		local wound = false
		local sourceId = if throwing
			then 7
			elseif kick.kind == "shoot" then 9
			elseif kick.kind == "pass" then 8
			else nil
		local mocapFrame, mirrored
		local expected = if kick.kind == "shoot" then "shoot" else "pass"
		for tick = 1, math.ceil((kick.at - kick.start) / dt) + 4 do
			if throwing and match.pendingKick then
				release = Restarts.displayBall(match.restart, match.time + dt, kick)
			end
			local seq = ball.contactSequence
			match:step(dt)
			match:render(nil, true)
			local pose, weight = Gesture.sample(
				actor.kickStyle or actor.action,
				match.time - actor.actionStart,
				actor.actionEnd - actor.actionStart,
				actor.actionContact,
				foot,
				actor.kickPower
			)
			if throwing then
				-- The hands reach their highest point on the backswing. The
				-- peak bracing pose, not maximum height, marks the release.
				if pose.brace > brace then
					brace, gesture = pose.brace, tick
				end
			elseif not gesture and weight > 0.999 then
				gesture = tick
			end
			wound = wound or actor.visual.head:GetAttribute("FaceExpression") == "windup"
			if ball.contactSequence ~= seq and ball.contactActor == actor.id and ball.contactKind == expected then
				count += 1
				assert(
					not ball.owner and ball.lastTouch == actor and ball.vel.Magnitude > 1,
					label .. " sans départ"
				)
				assert((ball.pos - ball.contactPosition).Magnitude > 0.001, label .. " sans déplacement")
				assert(match.cue == expected and match.event == event + 1, label .. " signal incohérent")
				assert((actor.actionBall - ball.contactPosition).Magnitude < 0.0001, label .. " cible du geste")
				assert(part:GetAttribute("ContactSequence") == ball.contactSequence, label .. " signal absent")
				physics = tick
				local clip = actor.visual.soccerCapture
				if sourceId then
					assert(clip and clip.id == sourceId and clip.weight > 0.99, label .. " capture inactive")
					local expectedFrame = if throwing then 394 elseif sourceId == 9 then 155 else 83
					mocapFrame, mirrored = clip.frame, clip.sign == -1
					assert(math.abs(mocapFrame - expectedFrame) < 0.001, label .. " mauvaise image du pack")
					assert(throwing or mirrored == (foot ~= (if sourceId == 9 then -1 else 1)), "Mauvais côté")
				else
					assert(not clip or clip.weight == 0, label .. " prise inappropriée")
				end
				marker = math.abs(ball.touchTime - (actor.actionStart + actor.actionContact))
				gap = if throwing
					then (release - ball.contactPosition).Magnitude
					else clearance(actor, foot, ball.contactPosition)
			elseif not physics then
				assert(
					match.pendingKick == kick and (throwing or ball.owner == actor),
					label .. " départ précoce"
				)
			end
		end
		assert(
			physics and gesture and count == 1 and match.event == event + 1,
			label .. " contact absent ou doublé"
		)
		assert(throwing or wound, label .. " armé facial absent")
		assert(marker <= dt + 1e-6 and math.abs(physics - gesture) <= 1, label .. " décalage > un pas")
		assert(not throwing or (brace > 0 and gap < 0.001 and match.restart == nil), "Raccord du lancer incorrect")
		assert(throwing or math.abs(gap) <= 0.03, label .. " écart du crampon " .. gap)
		results.maxStepDelta = math.max(results.maxStepDelta, math.abs(physics - gesture))
		table.insert(results.cases, {
			action = label,
			soccerClip = sourceId,
			mocapFrame = mocapFrame,
			mirrored = mirrored,
			foot = if throwing then 0 else foot,
			physics = physics,
			pose = gesture,
			markerMs = round(marker * 1000),
			toeGapStuds = if not throwing then round(gap) else nil,
			throwGapStuds = if throwing then round(gap) else nil,
		})
	end
	for _, side in { "H", "A" } do
		local leg = if side == "H" then -1 else 1
		for i = 1, 5 do
			field(side, leg, "shoot", 0.18 * i, (i - 3) * 0.075)
			sample(side .. "-tir-" .. i)
		end
		for _, kind in { "pass", "through" } do
			field(side, -leg, kind, 0.42, 0.07)
			sample(side .. "-" .. kind)
		end
	end
	field("H", 1, "shoot", 0.6, 0)
	match:step(dt)
	local event = match.event
	ball:reset(v(-30, 0, 0))
	for _ = 1, 12 do
		match:step(dt)
	end
	assert(not match.pendingKick and match.event == event and ball.vel.Magnitude == 0, "Frappe tardive")
	results.cancelled = true
	setup()
	match:queueRestart("Touch", "H", v(19, 0, C.Field.HalfWidth), 1.1)
	for _ = 1, 720 do
		if match:restartReady() then
			break
		end
		match:step(dt)
	end
	assert(match:restartReady() and match.restart.preparation, "Touche indisponible")
	match:action("pass", 0.35, match.restart.taker.face, 2)
	sample("H-touche")
	return results
end

local ok, result = pcall(exercise)
folder:Destroy()
part:Destroy()
assert(ok, tostring(result))
return result
