-- Play Solo, server. Sample the live movement and pose solvers before network
-- encoding. No teleports between cycles, no new actors or inputs in the match.
local shared = game.ReplicatedStorage.PleinAxe
local server = game.ServerScriptService.PleinAxeServer
local Config = require(shared.Config)
local Constants = require(shared.Constants)
local Pose = require(shared.AthletePose)
local Model = require(shared.FootballerModel)
local Arena = require(server.Arena)
local Footballers = require(server.Footballers)
local dt = Constants.Match.Step
local folder = Instance.new("Folder")
local team = Config.newTeam("H", 1, 1, "4-3-3")
local zero = Vector3.zero
local wristError = 0
local function makeRig(actor)
	local rig = Model.new(actor, true)
	rig.model.Parent = folder
	return rig
end
local function sample(rig, actor, time)
	Arena.pose(rig, actor.pos, actor.face, actor.vel.Magnitude, time, nil, nil, {
		velocity = actor.vel,
		sprint = actor.sprint,
		stream = true,
	})
	local f = rig.frames
	for i = 1, 2 do
		local joint = f[10 + i] * Vector3.new(0, -Pose.LowerArm * rig.scale * 0.5, 0)
		local grip = f[12 + i] * (Pose.Wrist * rig.scale)
		local gap = (joint - grip).Magnitude
		assert(gap == gap, "Poignet invalide")
		wristError = math.max(wristError, gap)
	end
	return f
end

local function cycles()
	local runner = team[11]
	local rig = makeRig(runner)
	local forward, elapsed = Vector3.xAxis, 0
	runner.pos, runner.vel, runner.face, runner.intent = zero, zero, forward, zero
	runner.sprint, runner.stamina, runner.matchPace = false, 1, Constants.Player.MatchPace
	local lastY = sample(rig, runner, 0)[1].Y
	local angles = { 90, 180, -90, 180, 90, 180, -90, 180, 90, 180 }
	local soles = { Vector3.new(0, -0.129, -0.235), Vector3.new(0, -0.129, 0.197) }
	local previous, rows = {}, {}
	for index, angle in angles do
		local nextAxis = CFrame.Angles(0, math.rad(angle), 0):VectorToWorldSpace(forward)
		local sprint, brake, response, exit = 0, 0, 0, 0
		local drift, clearance, bounce, held, pinned = 0, 0, 0, 0, 0
		for tick = 1, 234 do
			elapsed += dt
			runner.intent = if tick <= 72
				then forward
				elseif tick <= 84 then zero
				elseif tick <= 144 then nextAxis
				else zero
			runner.sprint = tick <= 72 or (tick >= 85 and tick <= 144)
			local before = runner.vel
			Footballers.move(runner, dt, elapsed)
			if tick == 72 then
				sprint = runner.vel.Magnitude
			elseif tick == 84 then
				brake = runner.vel.Magnitude
			elseif tick == 85 then
				response = (runner.vel - before):Dot(nextAxis)
			elseif tick == 144 then
				exit = runner.vel:Dot(nextAxis)
			end
			if tick % 2 ~= 0 then
				continue
			end
			local f = sample(rig, runner, elapsed)
			assert(not rig.locomotion.reset, "Rupture du suivi de foulée")
			if tick >= 72 and tick <= 112 then
				bounce = math.max(bounce, math.abs(f[1].Y - lastY))
				if rig.locomotion.pivotFoot then
					pinned += 1
				end
			end
			lastY = f[1].Y
			for i, foot in rig.feet do
				local anchor = if foot.planted then foot.anchor else nil
				local last = previous[i]
				local boot = f[i + 8]
				if
					tick > 72
					and tick <= 108
					and anchor
					and last
					and last.anchor
					and (anchor - last.anchor).Magnitude < 0.0001
				then
					held += 1
					for _, offset in soles do
						local localPoint = offset * rig.scale
						local position = boot * localPoint
						local movement = position - last.boot * localPoint
						drift = math.max(drift, Vector3.new(movement.X, 0, movement.Z).Magnitude)
						clearance = math.max(clearance, math.abs(position.Y))
					end
				end
				previous[i] = { anchor = anchor, boot = boot }
			end
		end
		local state = rig.locomotion
		local neutral = runner.vel.Magnitude < 0.01
			and state.move < 0.001
			and state.sprint < 0.001
			and not state.pivotFoot
			and rig.feet[1].planted
			and rig.feet[2].planted
			and rig.frames[13].Y < rig.frames[1].Y
			and rig.frames[14].Y < rig.frames[1].Y
			and rig.expression == "focus"
		assert(neutral, string.format("Cycle %d, retour au repos incomplet", index))
		assert(
			sprint > 15 and brake < sprint - 4 and response > 0 and exit > 12 and runner.face:Dot(nextAxis) > 0.98,
			string.format(
				"Cycle %d, sprint %.3f, frein %.3f, réponse %.3f, sortie %.3f",
				index,
				sprint,
				brake,
				response,
				exit
			)
		)
		assert(
			held > 0 and drift < 0.025 and clearance < 0.03 and bounce < 0.30,
			string.format(
				"Cycle %d, appuis %d, dérive %.4f, hauteur %.4f, bassin %.4f",
				index,
				held,
				drift,
				clearance,
				bounce
			)
		)
		table.insert(
			rows,
			{
				angle = angle,
				held = held,
				pivot = pinned,
				drift = drift,
				clearance = clearance,
				pelvis = bounce,
				response = response,
				exit = exit,
				neutral = neutral,
			}
		)
		forward = nextAxis
	end
	return rows
end

local function minute()
	local players = {}
	for i, slot in { 2, 4, 6, 8, 10 } do
		local actor = team[slot]
		actor.pos, actor.face, actor.vel, actor.sprint = Vector3.new(0, 0, 3 * i), Vector3.xAxis, zero, false
		players[i] = {
			actor = actor,
			rig = makeRig(actor),
			min = math.huge,
			max = -math.huge,
			foot = {},
			distance = {},
			trace = Vector3.zero,
		}
	end
	local drift, fastest, samples = 0, 0, math.round(60 / (2 * dt))
	for tick = 0, samples do
		for i, row in players do
			local rig = row.rig
			local f = sample(rig, row.actor, tick * 2 * dt)
			local left = f[1]:PointToObjectSpace(f[13].Position) / rig.scale
			local right = f[1]:PointToObjectSpace(f[14].Position) / rig.scale
			local lean = rig.locomotion.basis:PointToObjectSpace(f[1].Position).X / rig.scale
			assert(left.X < 0 and right.X > 0 and left.Y < 0 and right.Y < 0, "Main sortie de la pose neutre")
			row.min, row.max = math.min(row.min, left.Z, right.Z), math.max(row.max, left.Z, right.Z)
			for k = 1, 2 do
				local p = f[k + 8].Position
				row.foot[k] = row.foot[k] or p
				drift = math.max(drift, (p - row.foot[k]).Magnitude)
			end
			-- Compare motion relative to each player's own starting pose, so
			-- different builds alone cannot pass the dephasing check.
			local current = Vector3.new(left.Z, right.Z, lean)
			row.first = row.first or current
			if row.last then
				fastest = math.max(fastest, (current - row.last).Magnitude)
			end
			row.last, row.trace = current, current - row.first
			for j = 1, i - 1 do
				local diff = row.trace - players[j].trace
				row.distance[j] = (row.distance[j] or 0) + diff:Dot(diff)
			end
		end
		if tick % 120 == 0 then
			task.wait()
		end
	end
	local smallest, separation = math.huge, math.huge
	for _, row in players do
		smallest = math.min(smallest, row.max - row.min)
		for _, energy in row.distance do
			separation = math.min(separation, math.sqrt(energy / samples))
		end
	end
	assert(
		smallest > 0.03 and separation > 0.005 and fastest < 0.06 and drift < 0.01,
		string.format(
			"Repos, amplitude %.4f, écart %.4f, mouvement %.4f, dérive %.4f",
			smallest,
			separation,
			fastest,
			drift
		)
	)
	return {
		seconds = 60,
		players = #players,
		samples = samples + 1,
		minHandRange = smallest,
		minPairRms = separation,
		peakStep = fastest,
		footDrift = drift,
	}
end

local ok, result = xpcall(function()
	local sprint = cycles()
	local rest = minute()
	assert(wristError < 0.001, string.format("Raccord des poignets %.5f", wristError))
	return game:GetService("HttpService"):JSONEncode({ cycles = sprint, idle = rest, wristGap = wristError })
end, debug.traceback)
folder:Destroy()
assert(ok, result)
return result
