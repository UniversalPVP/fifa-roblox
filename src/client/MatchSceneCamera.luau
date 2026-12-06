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
	if scene.kind == "Intro" then
		if stage == "Walkout" then
			local t = math.clamp(age / Tune.WalkoutTime, 0, 1)
			local at = Vector3.new(0, 2.45, -82 + t * 31)
			return at + Vector3.new((-15 + t * 6) * fit, 5 + t * 2, 20 * fit), at, 48, id
		elseif stage == "Lineup" then
			local at = pointWithHeight(location, 2.0)
			local drift = math.clamp(age - Tune.WalkoutTime, 0, Tune.LineupTime - Tune.WalkoutTime)
			return at + Vector3.new(-8 + drift * 8, 13 * fit, -49 * fit), at, 53, id
		else
			return Vector3.new(-16 * fit, 36 * fit, 48 * fit), Vector3.new(0, 0.9, 0), 52, id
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
		local pan = math.sin(math.min(age, 3.5) * 0.48)
		local eye = at + Vector3.new(farSide * (12.7 + pan * 1.6) * fit, 4.1 + pan * 0.7, fieldSide * 10.1 * fit)
		return eye, at, if scene.kind == "Goal" then 41 else 44, id
	elseif scene.kind == "Halftime" then
		local tunnel = Vector3.new(0, 2.3, -64)
		at = at:Lerp(tunnel, if actor then 0.17 else math.clamp(age / 7, 0, 0.5))
		return at + Vector3.new(-16 * fit, 10, -13 * fit), at, 49, id
	elseif scene.kind == "Fulltime" then
		local rival = scene.side and age >= Tune.FulltimeTime * 0.55 and actorPosition(camera, scene.otherId)
		if rival then
			at = pointWithHeight(rival, 2.1)
			local behind = if at.X >= 0 then -1 else 1
			local flank = if at.Z > Constants.Field.HalfWidth * 0.46 then -1 else 1
			return at + Vector3.new(behind * 10 * fit, 4.4, flank * 12 * fit), at, 40, id .. "/Réaction"
		end
		local towardStand = if at.Z > -Constants.Field.HalfWidth + 18 then -1 else 1
		local drift = math.sin(math.min(age, 2) * 0.76)
		local eye = at + Vector3.new((10 + drift * 3) * fit, 5.2, towardStand * 15 * fit)
		return eye, at, 44, id
	end
	return nil
end

return MatchSceneCamera
