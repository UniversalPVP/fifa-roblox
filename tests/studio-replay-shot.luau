-- Studio ONLY. Append the body of this fixture to Server in a local test copy.
-- Fire ServerStorage.ReplayShot with "Goal" or "Post" after launching a quick match.
-- The ball still has to cross the line or collide with the post in the game engine.
local function installReplayTest(match, Constants)
	local test = Instance.new("BindableEvent")
	test.Name = "ReplayShot"
	test.Parent = game:GetService("ServerStorage")
	test.Event:Connect(function(kind)
		assert(
			match.mode == "Match" and match.phase ~= "Menu" and (kind == "Post" or kind == "Goal"),
			"Match rapide requis"
		)
		match:clearScene()
		match:cancelKick()
		match:finishDecision()
		match.phase, match.restart, match.periodStarted = "Playing", nil, true
		match.half, match.clock, match.addedTime = 1, 0, nil
		match.aiTime, match.selectionLock = match.time + 4, match.time + 4
		match.replayIncident, match.advantage, match.offside = nil, nil, nil
		local z = if kind == "Goal" then 3.5 else Constants.Field.GoalHalfWidth
		local shooter = match.home[11]
		for index, actor in match.actors do
			local depth = (index - 1) % 11
			actor.pos = Vector3.new(
				10 + depth * 7,
				0,
				if actor.side == "H" then 20 + (index % 3) * 7 else -13 - (index % 3) * 8
			)
			actor.vel, actor.intent = Vector3.zero, Vector3.zero
			actor.face = Vector3.xAxis * match.attackDir(actor.side)
		end
		local ball = match.ball
		shooter.pos = Vector3.new(62, 0, z)
		match.away[1].pos = Vector3.new(98, 0, -8)
		match.away[3].pos = Vector3.new(73, 0, -3)
		match.away[5].pos = Vector3.new(75, 0, 17)
		match.home[9].pos = Vector3.new(79, 0, -9)
		match.selected = shooter
		ball:reset(shooter.pos)
		ball:take(shooter, match.time)
		task.wait(1.35)
		assert(match:performKick(shooter, "shoot", 0.76, Vector3.xAxis, nil, 0, false), "Tir refusé")
		-- Use a repeatable trajectory, independently of the randomized shot dispersion.
		repeat
			task.wait()
		until not match.pendingKick
		if ball.owner then
			return
		end
		ball.pos = Vector3.new(ball.pos.X, ball.pos.Y, z)
		ball.vel, ball.spin = Vector3.new(76, 8, 0), 0
	end)
end
return installReplayTest
