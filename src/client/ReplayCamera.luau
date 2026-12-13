local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Field = require(ReplicatedStorage.PleinAxe.Constants).Field
local ReplayCamera = {}

local function aimInsideField(point: Vector3): Vector3
	return Vector3.new(math.clamp(point.X, -Field.HalfLength - 1.5, Field.HalfLength + 1.5), point.Y, point.Z)
end

-- Evaluate the corridor from either low camera to the recorded ball, using
-- samples already in the buffer. Pick one side for the whole replay.
function ReplayCamera.chooseSide(history, event, tracks, at)
	local side = if event.point.Z >= 0 then -1 else 1
	local attack = math.sign(event.point.X)
	local balance = 0
	for sample = 0, 5 do
		local index = history:bracket(at - 0.64 + sample * 0.125)
		if not index then
			continue
		end
		local ball = history:readPosition(index, 0, 0)
		for slot, track in tracks do
			if
				track.name == event.actorId
				or track.name == event.otherId
				or history:rigState(index, slot) == 0
			then
				continue
			end
			local player = history:readPosition(index, slot, 1)
			local z = math.abs(player.Z - ball.Z)
			if z < 4 or z > 24 then
				continue
			end
			local cross = math.abs(player.X - ball.X + attack * z * 0.40)
			if cross < 4.5 then
				balance += math.sign(player.Z - ball.Z) * (4.5 - cross) * z
			end
		end
	end
	return if math.abs(balance) > 1 then -math.sign(balance) else side
end

function ReplayCamera.frame(playback, aspect: number)
	local ball, event = playback.ball, playback.action or playback.ball
	local primary = playback.actor or playback.focus or ball
	local side = playback.side or (if event.Z >= Field.HalfWidth * 0.44 then -1 else 1)
	local goalSide = if event.X >= 0 then 1 else -1
	local fit = math.clamp(1.47 / math.max(aspect, 0.65), 1, 1.55)
	-- Cut on recorded action time, before contact. A short clip still gets an establishing shot.
	local cutTime = if playback.kind == "Foul" then 0.51 else 0.68
	local close = playback.progress >= 0.33
		and ((playback.toImpact or math.huge) <= cutTime or playback.progress >= 0.62)
		and not GuiService.ReducedMotionEnabled
	if playback.kind == "Foul" then
		local group = primary:Lerp(playback.target or event, 0.48)
		local at = Vector3.new(group.X, if close then 2.45 else 1.7, group.Z)
			:Lerp(event, if close then 0.18 else 0.33)
		local offset = if close then Vector3.new(8.6, 2.4, side * 10) else Vector3.new(-16, 8, side * 21)
		local angle = if close then "Au contact" else "Vue latérale"
		return at + Vector3.new(offset.X * fit, offset.Y, offset.Z * fit), at, if close then 36 else 44, angle
	end
	if close then
		-- The ball remains the reference after contact, even if the scorer stays outside the goalmouth.
		local subject = if playback.kind == "Save" then primary else event
		local towards = math.clamp(1 - (playback.toImpact or 0) / cutTime, 0, 1)
		local tracking = if playback.kind == "Save" then 0.27 else 0.14
		local shift = subject - ball
		local focus = ball + shift * math.min(tracking, 3.8 / math.max(1, shift.Magnitude))
		local at = aimInsideField(focus) + Vector3.yAxis * (0.68 + 0.28 * towards)
		local distance = if playback.fullScreen then 1 else 0.93
		local eye = at
			+ Vector3.new(
					-goalSide * (9.6 - 3.5 * towards) * fit,
					3.8 - 1.6 * towards,
					side * (21.6 - towards * 2) * fit
				)
				* distance
		local angle = if playback.kind == "Save" then "Sur le gardien" else "Au ras du but"
		return eye, at, if playback.kind == "Save" then 38 else 34.5, angle
	end
	local subject = primary
	if (ball - subject).Magnitude > 23 then
		subject = ball + (subject - ball).Unit * 23
	end
	local at = aimInsideField(ball:Lerp(subject, 0.26)) + Vector3.yAxis * 0.9
	local sweep = math.sin(playback.progress * math.pi) * 2.2
	local eye = at + Vector3.new(-goalSide * (16 + sweep) * fit, 10.4, side * 25 * fit)
	return eye, at, 40, "Vue latérale"
end

return ReplayCamera
