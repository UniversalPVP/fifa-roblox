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
-- Source FBX, signed frames. The source boot on the first frame maps to the
-- player's preferred foot. Independent events, never read from the playback cursor.
local contacts = {
	{ -87, -130, -165, -212, -252, 279, 325, 371, 410 },
	{ 512, 555, 600, 645, 684, -711, -756, -796 },
	{ -150, -198, -245, 278, 319, 356, 402 },
	{ -499, -542, -587, -631, -679, -725, 752, 789, 824, 857 },
	{ -10, -60, -110, -163, 198, 241, 276, 312, -342, -377, -419 },
	{ -562, -600, -644, -685, 720, 758, 796 },
	{ -980, -1018, -1058, -1103, -1138, 1165, 1203, 1243, 1280 },
	{ 926, 960, 1004 },
	{ -965, -1001, -1048, -1081, 1115, 1148, 1188 },
}

-- The boot driver encloses empty space. Compare the ball to the curved
-- instep, using the upper edge of the mesh rings from FootballerKit.
local function shoeDistance(boot, scale, radius)
	local p = boot.CFrame:PointToObjectSpace(ball.Position) / scale
	local best = math.huge
	for _, row in { { -0.299, 0.033 }, { -0.245, 0.052 }, { -0.176, 0.066 }, { -0.12, 0.078 }, { -0.046, 0.111 } } do
		best = math.min(best, (p - Vector3.new(0, row[2], row[1])).Magnitude)
	end
	return best - radius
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
		for i = 1, #contacts do
			cue(i, 0)
			local parked = ball.Position
			local fps = if lead == 1 then 30 else 60
			local span = KeepUps.durationFor(i) + 2 * KeepUps.settleTime
			local speed, height, drift, turns = 0, 0, 0, 0
			local worstLook, lane, offset, headStep = 1, 0, 0, 0
			local startTap = KeepUps.settleTime + 1.12
			local lastTap = startTap + (math.abs(contacts[i][#contacts[i]]) - math.abs(contacts[i][1])) / 60
			local previousHead = rig.head.CFrame
			local shoulderStep, bootStep, footSpeed = 0, 0, 0
			local arms = { rig.arms[1].CFrame, rig.arms[2].CFrame }
			local feet = { rig.boots[1].CFrame, rig.boots[2].CFrame }
			local previous, direction = localPoint(ball), 0
			for j = 1, math.ceil(fps * span) + 1 do
				actor:update(1 / fps)
				for k = 1, 2 do
					local arm, foot = rig.arms[k].CFrame, rig.boots[k].CFrame
					local _, a = arms[k]:ToObjectSpace(arm):ToAxisAngle()
					local _, b = feet[k]:ToObjectSpace(foot):ToAxisAngle()
					shoulderStep = math.max(shoulderStep, math.deg(math.abs(a)))
					bootStep = math.max(bootStep, math.deg(math.abs(b)))
					footSpeed = math.max(footSpeed, (foot.Position - feet[k].Position).Magnitude * fps / rig.scale)
					arms[k], feet[k] = arm, foot
				end
				local p = localPoint(ball)
				local face = rig.head.CFrame
				local _, change = previousHead:ToObjectSpace(face):ToAxisAngle()
				headStep = math.max(headStep, math.deg(math.abs(change)))
				previousHead = face
				-- Track the whole airborne arc, including foot changes. Looking
				-- toward the camera while the ball climbs used to pass this test.
				if j / fps >= startTap and j / fps <= lastTap then
					worstLook = math.min(worstLook, face.LookVector:Dot((ball.Position - face.Position).Unit))
					lane = math.max(lane, math.abs(p.X))
					offset = math.max(offset, math.abs(p.X - localPoint(rig.root).X))
				end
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
				if j % 120 == 0 then
					task.wait()
				end
			end
			assert(
				turns == #contacts[i] - 1 and speed < 9 and drift < 0.015,
				string.format("Série %d, pics %d, vitesse %.3f, appui %.3f", i, turns, speed, drift)
			)
			assert(not actor.idle.action and (ball.Position - parked).Magnitude < 0.002, "Récupération")
			assert(
				worstLook > 0.84 and lane < 0.24 and offset < 0.48 and headStep < 9,
				string.format("Série %d, regard %.3f, axe %.3f, buste %.3f, nuque %.2f°", i, worstLook, lane, offset, headStep)
			)
			assert(
				math.max(shoulderStep, bootStep) < 20,
				string.format("Série %d, épaule %.2f°, pied %.2f°", i, shoulderStep, bootStep)
			)
			local shoeGap, armError = 0, 0
			local first = contacts[i][1]
			local source = 4 + (i - 1) % 3
			for _, mark in contacts[i] do
				cue(i, KeepUps.settleTime + 1.12 + (math.abs(mark) - math.abs(first)) / 60)
				local sample = actor.idle.juggling
				assert(
					sample and sample.id == source and math.abs(sample.frame - math.abs(mark)) < 0.0001,
					"Prise décalée"
				)
				assert(sample.mirror == (first * lead < 0), "Mauvais côté")
				local boot = rig.boots[if mark * lead * first > 0 then 2 else 1]
				shoeGap = math.max(shoeGap, math.abs(shoeDistance(boot, rig.scale, radius)))
				local gaze = rig.head.CFrame.LookVector:Dot((ball.Position - rig.head.Position).Unit)
				assert(gaze > 0.84, "Tête détournée au contact")
				armError = math.max(
					armError,
					(rig.arms[1].CFrame.UpVector - origin:VectorToWorldSpace(sample.lArm)).Magnitude,
					(rig.arms[2].CFrame.UpVector - origin:VectorToWorldSpace(sample.rArm)).Magnitude
				)
			end
			assert(armError < 0.002, string.format("Bras hors capture %.4f", armError))
			assert(shoeGap < 0.03, string.format("Écart au crampon %.3f", shoeGap))
			cue(i, KeepUps.settleTime + 1.12 + (math.abs(contacts[i][2]) - math.abs(first)) / 120)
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
				headToBallMaxDegrees = math.deg(math.acos(math.clamp(worstLook, -1, 1))),
				headStepDegrees = headStep,
				maxLane = lane,
				maxFromTorso = offset,
				height = height,
				drift = drift,
				boot = shoeGap,
				armError = armError,
				shoulderStep = shoulderStep,
				bootStep = bootStep,
				footSpeed = footSpeed,
				count = #contacts[i],
				clip = source,
			})
		end
	end
	local pitch, warmup = Idle.new("Pitch", 117), Idle.new("Warmup", 41)
	local order, bounced = {}, false
	for _ = 1, 550 * 30 do
		pitch:advance(1 / 30)
		warmup:advance(1 / 30)
		if pitch.action == "KeepUps" and pitch.elapsed == 0 then
			table.insert(order, pitch.routine)
		end
		bounced = bounced or warmup.action == "Bounce"
	end
	assert(order[1] == 1 and #order >= #contacts and bounced, "Variations absentes")
	for i = 2, #order do
		assert(order[i] ~= order[i - 1], "Répétition")
	end
	local seen = {}
	for i = 1, #contacts do
		assert(not seen[order[i]], "Série absente")
		seen[order[i]] = true
	end
	return game:GetService("HttpService"):JSONEncode({ samples = rows, order = order, warmup = bounced })
end
local ok, result = xpcall(test, debug.traceback)
actor:clearRig()
canvas:Destroy()
folder:Destroy()
assert(ok, result)
return result
