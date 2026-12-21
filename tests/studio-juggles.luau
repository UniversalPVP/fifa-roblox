-- Play Solo, client. Use the actual menu rig and its single ball off stage,
-- leaving the live menu, camera, inputs and simulation clocks untouched.
local shared = game.ReplicatedStorage.PleinAxe
local client = game.Players.LocalPlayer.PlayerScripts.PleinAxeClient
local Config = require(shared.Config)
local constants = require(shared.Constants)
local FootballModel = require(shared.FootballModel)
local KeepUps = require(client.MenuKeepUps)
local MenuPlayer = require(client.MenuPlayer)
local Idle = require(client.MenuIdle)
local folder, canvas = Instance.new("Folder"), Instance.new("Frame")
local origin = CFrame.new(7, 0.015, -11) * CFrame.Angles(0, -0.46, 0)
local ball = FootballModel.make(folder, "Ballon de présentation", origin, constants.Ball.Radius)
local actor = MenuPlayer.new(canvas, { parent = folder, transform = origin, ball = ball })
local rows = {}
-- Independently specify the expected contact order and times after stepping
-- off the ball. Negative times denote the other boot, 0 denotes the thigh.
local contacts = {
	{ 1.12, -1.83, 2.64, -3.33, 4.09 },
	{ 1.12, 1.61, 2.18, -2.96, 3.58 },
	{ 1.12, -1.80, 0, -3.59, 4.27 },
}

local function shoeDistance(boot)
	local p = boot.CFrame:PointToObjectSpace(ball.Position)
	local half = boot.Size * 0.5
	local nearest = Vector3.new(
		math.clamp(p.X, -half.X, half.X),
		math.clamp(p.Y, -half.Y, half.Y),
		math.clamp(p.Z, -half.Z, half.Z)
	)
	return (p - nearest).Magnitude - ball.Size.Y * 0.5
end

local function test()
	local team = Config.newTeam("H", 1, 1, "4-3-3")
	actor:setActor(team[8])
	actor:setVisible(true, false)
	local start = os.clock()
	while not actor.rig do
		assert(os.clock() - start < 7, "Modèle indisponible")
		actor:tryLoad()
		if not actor.rig then
			task.wait()
		end
	end
	local rig = actor.rig
	local function localPoint(part)
		return origin:PointToObjectSpace(part.Position) / rig.scale
	end
	local radius = ball.Size.Y * 0.5 / rig.scale
	local function cue(id, elapsed)
		local idle = actor.idle
		idle.routine, idle.nextAction, idle.action = id, nil, "KeepUps"
		idle.elapsed, idle.tempo = elapsed, 1
		actor:pose(0)
	end
	for _, lead in { 1, -1 } do
		rig.preferredLeg = lead
		for i = 1, 3 do
			cue(i, 0)
			local parked = ball.Position
			local fps = if lead == 1 then 30 else 60
			local span = KeepUps.durationFor(i) + 2 * KeepUps.settleTime
			local speed, height, drift, turns = 0, 0, 0, 0
			local previous, direction = localPoint(ball), 0
			for j = 1, math.ceil(fps * span) + 1 do
				actor:update(1 / fps)
				local p = localPoint(ball)
				local dy = p.Y - previous.Y
				if dy < -0.0002 and direction == 1 then
					turns += 1
				end
				if math.abs(dy) > 0.0002 then
					direction = math.sign(dy)
				end
				speed = math.max(speed, (p - previous).Magnitude * fps)
				height = math.max(height, p.Y)
				drift = math.max(
					drift,
					math.min(
						(localPoint(rig.boots[1]) - KeepUps.stance(-1)).Magnitude,
						(localPoint(rig.boots[2]) - KeepUps.stance(1)).Magnitude
					)
				)
				assert(p.Y >= radius - 0.002, "Ballon sous la pelouse")
				previous = p
				if j % 60 == 0 then
					task.wait()
				end
			end
			assert(
				turns == 4 and speed < 9 and drift < 0.015,
				string.format("Série %d, pics %d, vitesse %.3f, appui %.3f", i, turns, speed, drift)
			)
			assert(not actor.idle.action and (ball.Position - parked).Magnitude < 0.002, "Récupération")
			local thighGap, shoeGap = nil, 0
			for _, mark in contacts[i] do
				if mark == 0 then
					cue(i, KeepUps.settleTime + 2.72)
					local leg = rig.legs[if lead == 1 then 2 else 1]
					local touch = leg.CFrame * Vector3.new(0, -0.30 * rig.scale, 0)
					thighGap = (ball.Position - touch).Magnitude / rig.scale - radius
					assert(thighGap > 0.08 and thighGap < 0.27, string.format("Cuisse %.3f", thighGap))
				else
					cue(i, KeepUps.settleTime + math.abs(mark))
					local boot = rig.boots[if mark * lead > 0 then 2 else 1]
					shoeGap = math.max(shoeGap, math.abs(shoeDistance(boot)))
				end
				local gaze = rig.head.CFrame.LookVector:Dot((ball.Position - rig.head.Position).Unit)
				assert(gaze > 0.30, "Tête détournée au contact")
			end
			assert(shoeGap < 0.08, string.format("Écart au crampon %.3f", shoeGap))
			cue(i, KeepUps.settleTime + ({ 1.46, 1.91, 2.44 })[i])
			assert(localPoint(ball).Y > radius + 0.55, "Interruption trop tardive")
			if i == 2 then
				actor:setVisible(true, true)
			else
				actor:setVisible(false, false)
			end
			actor:update(0.1)
			actor:setVisible(true, false)
			for _ = 1, 5 do
				actor:update(0.1)
			end
			assert(not actor.idle.action and (ball.Position - parked).Magnitude < 0.002, "Contact tardif")
			assert(ball.Parent == folder and #folder:GetChildren() == 2, "Ballon en double")
			table.insert(rows, {
				routine = i,
				lead = lead,
				fps = fps,
				peaks = turns,
				height = height,
				drift = drift,
				boot = shoeGap,
				thigh = thighGap,
			})
		end
	end
	local pitch, warmup = Idle.new("Pitch", 117), Idle.new("Warmup", 41)
	local order, bounced = {}, false
	for _ = 1, 300 * 30 do
		pitch:advance(1 / 30)
		warmup:advance(1 / 30)
		if pitch.action == "KeepUps" and pitch.elapsed == 0 then
			table.insert(order, pitch.routine)
		end
		bounced = bounced or warmup.action == "Bounce"
	end
	assert(order[1] == 1 and #order >= 3 and bounced, "Variations absentes")
	for i = 2, #order do
		assert(order[i] ~= order[i - 1], "Répétition")
	end
	assert(order[1] ~= order[3], "Série absente")
	return game:GetService("HttpService"):JSONEncode({ samples = rows, order = order, warmup = bounced })
end
local ok, result = xpcall(test, debug.traceback)
actor:clearRig()
canvas:Destroy()
folder:Destroy()
assert(ok, result)
return result
