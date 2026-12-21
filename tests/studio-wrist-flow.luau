-- Studio Server. Replay the same arm solves on each side at both visual cadences.
local Server = game.ServerScriptService.PleinAxeServer
local Shared = game.ReplicatedStorage.PleinAxe
local Config = require(Shared.Config)
local Constants = require(Shared.Constants)
local Arena = require(Server.Arena)
local Restarts = require(Server.Restarts)
local Pose = require(Shared.AthletePose)
local dt = Constants.Match.Step
local folder = Instance.new("Folder")
local actors = Config.newTeam("H", 1, 1, "4-3-3")
local face = -Vector3.zAxis
local zero = Vector3.zero
local out = {}
local function sample(actor, step, mode)
	local visual = Arena.spawnFootballer({ footballers = folder }, actor)
	actor.visual, actor.pos, actor.face = visual, zero, face
	local plan = {
		start = 0,
		duration = 1,
		grab = 0,
		carry = 0.1,
		place = 0.3,
		settle = 0.5,
		settleTime = 0.25,
		origins = { H = { [actor.index] = actor } },
	}
	local restart = { preparation = plan, taker = actor, point = face * 0.84, kind = "Touch" }
	local windup = Constants.Match.ThrowWindupTicks * dt
	local kick = { actor = actor, start = 2, at = 2 + windup }
	local row = { wrist = 0, step = 0, flex = 0, reach = 0, skull = 10, seam = 0 }
	local last = {}
	local function high(k, v, tick)
		assert(v == v and v < 1e4, k)
		if v > row[k] then
			row[k], row[k .. "At"] = v, tick
		end
	end
	for tick = -60, 42, step do
		local age = tick * dt
		local t = 2 + age
		local action, ball
		local m = { stream = true, velocity = zero }
		if mode == "throw" then
			if tick <= Constants.Match.ThrowWindupTicks then
				local pending = if tick >= 0 then kick else nil
				local _, _, _, reaction = Restarts.actorPose(restart, actor, t, pending)
				m.reaction = reaction
				ball, _, m.holdWeight = Restarts.displayBall(restart, t, pending)
				m.heldBall = ball
			end
			if tick >= 0 and age < Constants.Match.StrikeDuration then
				action = "throw"
				m.contactTime, m.actionDuration = windup, Constants.Match.StrikeDuration
				m.ballPosition = restart.point + Vector3.yAxis * (Constants.Ball.Radius + Restarts.releaseHeight())
			end
		elseif mode == "gloves" then
			ball = face * 0.84 + Vector3.yAxis * 2.65
			m.heldBall, m.holdWeight = ball, math.clamp(1 - math.abs(tick / 18), 0, 1)
			m.keeperReady = true
		elseif mode == "take" then
			ball = Vector3.new(0.44, Constants.Ball.Radius, -1.7 + math.min(0, age) * 21)
			if tick < 0 then
				m.approach, m.ballVelocity = ball, face * -21
			else
				m.receiveTime, m.receiveBall, m.receiveFoot = 2, ball, 1
				m.carrying, m.ballPosition = true, ball
			end
		end
		Arena.pose(visual, zero, face, 0, t, action, if action then age else nil, m)
		local f = visual.frames
		if mode == "throw" and ball then
			local distance = (ball - f[15].Position).Magnitude
			if distance < row.skull then
				row.skull, row.skullAt = distance, tick
			end
		end
		for i = 1, 2 do
			local arm, fore, palm = f[i + 1], f[i + 10], f[i + 12]
			local scale = visual.scale
			local elbow = fore * Vector3.new(0, Pose.LowerArm * scale / 2, 0)
			local root = fore * Vector3.new(0, -Pose.LowerArm * scale / 2, 0)
			local pin = palm * (Pose.Wrist * scale)
			high("wrist", (root - pin).Magnitude, tick)
			high(
				"seam",
				(elbow - (arm * Vector3.new(
					0,
					(-Pose.UpperArm * 0.5 - (if visual.body then visual.body.arm else 0)) * scale,
					0
				))).Magnitude,
				tick
			)
			high("flex", math.deg(math.acos(math.clamp(palm.UpVector:Dot(fore.UpVector), -1, 1))), tick)
			if last[i] then
				high("step", (palm.Position - last[i]).Magnitude, tick)
			end
			if ball and m.holdWeight == 1 then
				local inside = palm * Vector3.new((if i == 1 then 1 else -1) * visual.palmPad * scale, 0, 0)
				high("reach", math.abs((ball - inside).Magnitude - Constants.Ball.Radius), tick)
			end
			last[i] = palm.Position
		end
	end
	visual.model:Destroy()
	assert(row.wrist < 0.001 and row.seam < 0.001, "Raccord du poignet ou du coude")
	assert(row.reach < 0.022, "Décalage main-ballon " .. row.reach)
	assert(row.skull > 0.55, "Touche à travers la tête")
	assert(row.flex < 56, "Angle du poignet " .. row.flex)
	out[mode .. step .. "_" .. actor.index] = row
end
for _, step in { 1, 2 } do
	for _, id in { 8, 11, 3 } do
		sample(actors[id], step, "throw")
	end
	sample(actors[1], step, "gloves")
	sample(actors[8], step, "take")
end
folder:Destroy()
return out
