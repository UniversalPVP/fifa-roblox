local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MatchSceneCamera = {}
local Constants = require(ReplicatedStorage.PleinAxe.Constants)
local Tune = Constants.Cinematics

local function actorPosition(camera, id)
	local actor = id and camera:getModel(id)
	local root = actor and actor.PrimaryPart
	return root and root.Position
end

local function pointWithHeight(point: Vector3, height: number): Vector3
	return Vector3.new(point.X, height, point.Z)
end

function MatchSceneCamera.frame(camera, state, aspect: number)
	local scene = state and state.scene
	if not scene or state.phase == "Paused" or GuiService.ReducedMotionEnabled then
		return nil
	end
	if scene.kind == "Miss" and state.phase == "Playing" then
		return nil
	end
	local fit = math.clamp(1.48 / math.max(aspect, 0.6), 1, 1.65)
	local stage = scene.stage
	local latency = if type(state.sentAt) == "number"
		then math.clamp(workspace:GetServerTimeNow() - state.sentAt, 0, 0.16)
		else 0
	local age = (scene.age or 0) + latency
	local id = tostring(scene.id) .. "/" .. (if scene.kind == "Intro" then tostring(stage) else scene.kind)
	local location = scene.point or Vector3.zero
	if scene.kind == "Goal" and age < 0.24 then
		return nil
	end
	if scene.kind == "Intro" then
		if stage == "Walkout" then
			local t = math.clamp(age / Tune.WalkoutTime, 0, 1)
			-- A tracking shot retreats with the captains, keeping the tunnel behind them.
			local lead = Tune.TunnelStart + age * Tune.WalkoutSpeed
			local at = Vector3.new(0, 2.38, lead - 1.6)
			return at + Vector3.new((3.1 - 5.3 * t) * fit, 1.05 + 1.6 * t * t, (16.6 + 3 * t) * fit), at, 45, id
		elseif stage == "Lineup" then
			local t = math.clamp((age - Tune.WalkoutTime) / (Tune.LineupTime - Tune.WalkoutTime), 0, 1)
			local at = pointWithHeight(location, 1.95)
			local distance = (47 + 4 * t) * math.max(1, 1.75 / aspect)
			return at + Vector3.new(-5 + 10 * t, 6.6 + 3 * t, -distance), at, 50, id
		else
			-- Reveal the actual gameplay angle before the whistle.
			return nil
		end
	end

	if scene.kind == "Substitution" then
		local entrant, outgoing = actorPosition(camera, scene.actorId), actorPosition(camera, scene.otherId)
		if entrant and outgoing and (entrant - outgoing).Magnitude < 19 then
			location = entrant:Lerp(outgoing, 0.52)
		elseif entrant and (entrant - location).Magnitude < 11 then
			location = location:Lerp(entrant, 0.30)
		end
		local at = pointWithHeight(location, 2.3)
		return at + Vector3.new(-15 * fit, 6, 12 * fit), at, 43, id
	end

	local actor = actorPosition(camera, scene.actorId)
	local at = pointWithHeight(actor or location, 2.25)
	-- The primary and secondary players are rendered from the same feed.
	-- Keep the camera close until a teammate actually enters the shot.
	local mate = actorPosition(camera, scene.partnerId)
	local together = if actor and mate then math.clamp((6.3 - (actor - mate).Magnitude) / 3.7, 0, 1) else 0
	local focus = if mate then at:Lerp(pointWithHeight(mate, 2.25), 0.46 * together) else at
	if scene.kind == "Goal" or scene.kind == "Miss" then
		local farSide = if at.X >= 0 then -1 else 1
		local fieldSide = if at.Z > Constants.Field.HalfWidth * 0.46 then -1 else 1
		local t = math.clamp(age / scene.duration, 0, 1)
		if scene.kind == "Goal" then
			local turn = 0.27 + t * 0.68
			local distance = (11.7 - 3.1 * t + 1.6 * together) * fit
			at = pointWithHeight(focus, 2.32 + 0.38 * t)
			local eye = at
				+ Vector3.new(
					farSide * math.cos(turn) * distance,
					1.14 - 0.65 * t,
					fieldSide * math.sin(turn) * distance
				)
			return eye, at, 39 - 3 * t + 2 * together, id
		end
		local forward = scene.facing or Vector3.xAxis * -farSide
		local lateral = Vector3.new(-forward.Z, 0, forward.X)
		local sign = if lateral.Z * fieldSide > 0 then 1 else -1
		-- Stay out of the side netting on a close miss.
		local room = math.max(0, Constants.Field.HalfLength - math.abs(at.X) - 1.4)
		local depth = math.min(8.7, room)
		local side = math.sqrt(math.max(0, (12 - t * 1.35) ^ 2 - depth ^ 2))
		return at + (forward * depth + lateral * side * sign) * fit + Vector3.yAxis * 1.63, at, 39, id
	elseif scene.kind == "Halftime" then
		local facing = scene.facing or -Vector3.zAxis
		local lateral = Vector3.new(-facing.Z, 0, facing.X)
		local t = math.clamp(age / scene.duration, 0, 1)
		local distance = 12.8 - 2.2 * t + 1.4 * together
		local eye = focus + (facing * distance + lateral * (4.4 - t * 5)) * fit + Vector3.yAxis * (1.85 - t * 0.9)
		return eye, focus, 40, id
	elseif scene.kind == "Fulltime" then
		local rival = scene.side and age >= Tune.FulltimeTime * 0.61 and actorPosition(camera, scene.otherId)
		if rival then
			at = pointWithHeight(rival, 2.1)
			local facing = scene.otherFacing or Vector3.zAxis
			local lateral = Vector3.new(-facing.Z, 0, facing.X)
			local offset = facing * (10.3 - age * 0.65) + lateral * 3.2
			return at + offset * fit + Vector3.yAxis * 1.1, at, 37, id .. "/Réaction"
		end
		local facing = scene.facing or -Vector3.zAxis
		local lateral = Vector3.new(-facing.Z, 0, facing.X)
		local drift = math.sin(math.min(age, 2) * 0.76)
		local eye = focus
			+ (facing * (11.7 - 2.5 * drift + 1.5 * together) + lateral * (4.4 - drift * 4.6)) * fit
			+ Vector3.yAxis * 1.14
		return eye, focus, 39, id
	end
	return nil
end

return MatchSceneCamera
