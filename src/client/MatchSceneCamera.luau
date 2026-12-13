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
	if scene.kind == "Goal" or scene.kind == "Miss" then
		local farSide = if at.X >= 0 then -1 else 1
		local fieldSide = if at.Z > Constants.Field.HalfWidth * 0.46 then -1 else 1
		local t = math.clamp(age / scene.duration, 0, 1)
		if scene.kind == "Goal" then
			local turn = 0.36 + t * 0.52
			local distance = (12.9 - 3.1 * t) * fit
			at = pointWithHeight(actor or location, 2.43 + 0.45 * t)
			local eye = at
				+ Vector3.new(
					farSide * math.cos(turn) * distance,
					1.2 - 0.64 * t,
					fieldSide * math.sin(turn) * distance
				)
			return eye, at, 39 - t * 3, id
		end
		return at + Vector3.new(farSide * 8.6 * fit, 1.75, fieldSide * (10 - t * 1.7) * fit), at, 39, id
	elseif scene.kind == "Halftime" then
		local tunnel = Vector3.new(0, 2.3, -64)
		at = at:Lerp(tunnel, if actor then 0.17 else math.clamp(age / 7, 0, 0.5))
		return at + Vector3.new((-12 + age * 2.7) * fit, 4.1, -15 * fit), at, 42, id
	elseif scene.kind == "Fulltime" then
		local rival = scene.side and age >= Tune.FulltimeTime * 0.55 and actorPosition(camera, scene.otherId)
		if rival then
			at = pointWithHeight(rival, 2.1)
			local behind = if at.X >= 0 then -1 else 1
			local flank = if at.Z > Constants.Field.HalfWidth * 0.46 then -1 else 1
			return at + Vector3.new(behind * 7 * fit, 1.3, flank * (9 - age * 0.53) * fit),
				at,
				37,
				id .. "/Réaction"
		end
		local towardStand = if at.Z > -Constants.Field.HalfWidth + 18 then -1 else 1
		local drift = math.sin(math.min(age, 2) * 0.76)
		local eye = at + Vector3.new((7 - drift * 3) * fit, 1.7, towardStand * 11.6 * fit)
		return eye, at, 39, id
	end
	return nil
end

return MatchSceneCamera
