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
	if not scene or state.phase == "Paused" then
		return nil
	end
	if GuiService.ReducedMotionEnabled then
		-- The two files are still inside the tunnel. A broadcast camera on
		-- the ball would show an empty pitch. Use locked cameras instead.
		if scene.kind ~= "Intro" then
			return nil
		end
		local prefix = tostring(scene.id) .. "/Static/"
		local narrow = math.clamp((1.5 - aspect) / 0.94, 0, 1)
		if scene.stage == "Stadium" or scene.stage == "Tunnel" then
			local z = Tune.TunnelStart
			return Vector3.new(0, 3.64, z + 15.5 + 3 * narrow), Vector3.new(0, 2.85, z), 37 + 15 * narrow, prefix .. "Tunnel"
		elseif scene.stage == "Walkout" then
			local z = -Constants.Field.HalfWidth
			return Vector3.new(0, 6.4, z + 34 + 8 * narrow), Vector3.new(0, 2.7, z), 34 + 17 * narrow, prefix .. "Exit"
		elseif scene.stage == "Lineup" or scene.stage == "Break" then
			local z = Tune.LineupZ
			return Vector3.new(0, 14, z - 58), Vector3.new(0, 2.5, z), 51 + 12 * narrow, prefix .. "Teams"
		end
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
		local variant = scene.variant or 1
		local lead = if variant % 2 == 1 then -1 else 1
		if stage == "Stadium" then
			local t = math.clamp(age / Tune.StadiumTime, 0, 1)
			local eye = Vector3.new(lead * (73 - 9 * t), 34 - 4.5 * t, 47 + t * 5)
			local at = Vector3.new(-lead * 8, 4, -26 - t * 7)
			return eye, at, 50 - t * 2.6, id
		elseif stage == "Tunnel" then
			-- Look past the first pair to keep the second man visible. The
			-- lens stays inside the open central aisle, below the lintel.
			local t = math.clamp((age - Tune.StadiumTime) / (Tune.TunnelTime - Tune.StadiumTime), 0, 1)
			local at = Vector3.new(lead * (1.72 - t), 3.49 - 0.64 * t, location.Z - 0.70)
			local eye = Vector3.new(-lead * 0.38, 4.04 - 0.6 * t, location.Z + (5.5 + 2.58 * t) * fit)
			return eye, at, 35 + 5 * t, id
		elseif stage == "Walkout" then
			local t = math.clamp((age - Tune.TunnelTime) / (Tune.WalkoutTime - Tune.TunnelTime), 0, 1)
			local at = Vector3.new(lead * (1 - t), 2.27, location.Z - 2.34)
			local eye = at + Vector3.new(lead * (5.9 - 10.1 * t), 0.6 + 3.2 * t * t, (14 + 4 * t) * fit)
			return eye, at, 40 + 3 * t, id
		elseif stage == "Lineup" then
			-- Alternate the order of the touchline dolly and the reverse
			-- angle. Each lens has its own cut key, never a cross-field lerp.
			local t = math.clamp((age - Tune.WalkoutTime) / (Tune.LineupTime - Tune.WalkoutTime), 0, 1)
			local shot = if t < 0.5 then t * 2 else t * 2 - 1
			local defense = (t < 0.5) == (variant <= 2)
			local x = if defense then lead * (34.3 - shot * 5.2) else -lead * (9.1 - shot * 3.6)
			local at = Vector3.new(x, 3.02, Tune.LineupZ)
			local eye = at + Vector3.new(lead * (if defense then -2.15 else 2.7), 0.40, -8.7 * fit)
			return eye, at, 32, id .. (if defense then "/Backs" else "/Attack")
		elseif stage == "Break" then
			local t = math.clamp((age - Tune.LineupTime) / (Tune.BreakTime - Tune.LineupTime), 0, 1)
			local eye = Vector3.new(lead * (8 - 13 * t), 14.5 + 12 * t, Tune.LineupZ + 49 + 18 * t)
			return eye, Vector3.new(0, 1.7, Tune.LineupZ + t * 2.5), 49 + 3 * t, id
		elseif stage == "Kickoff" and age < Tune.IntroTime - Tune.IntroTVLead then
			-- Show the actual pair around the spot, then allow the standard
			-- broadcast lens to settle before the server releases the restart.
			local t = math.clamp((age - Tune.BreakTime) / (Tune.IntroTime - Tune.IntroTVLead - Tune.BreakTime), 0, 1)
			-- A replicated root may still be on its previous mark on the
			-- first frame of the cut. Use the actual restart lane throughout.
			local side = if (scene.partnerZ or 0) > 0 then -1 else 1
			local eye = Vector3.new(6 - 1.1 * t, 3.52 + 0.78 * t, side * (8.5 + t) * fit)
			local at = Vector3.new(-1.85, 2.14 - 0.34 * t, -side * 0.95)
			return eye, at, 34, id
		end
		return nil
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
			-- Lock the two axes to the scoring instant. Following a moving
			-- Z threshold used to reverse the orbit mid-celebration.
			farSide = if location.X >= 0 then -1 else 1
			fieldSide = if location.Z > Constants.Field.HalfWidth * 0.46 then -1 else 1
			local arc = t * t * (3 - 2 * t)
			local turn = 0.27 + arc * 0.63
			local join = together * together * (3 - 2 * together) * math.clamp((age - 0.95) / 0.78, 0, 1)
			local distance = (11.65 - 2.8 * arc + 1.52 * join) * fit
			at = pointWithHeight(if mate then at:Lerp(mate, join * 0.44) else at, 2.30 + 0.35 * arc)
			local eye = at
				+ Vector3.new(
					farSide * math.cos(turn) * distance,
					1.14 - 0.65 * t,
					fieldSide * math.sin(turn) * distance
				)
			return eye, at, 39 - 3 * arc + 2 * join, id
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
