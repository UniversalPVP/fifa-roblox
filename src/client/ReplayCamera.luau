local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Field = require(ReplicatedStorage.PleinAxe.Constants).Field
local ReplayCamera = {}

local function aimInsideField(point: Vector3): Vector3
	return Vector3.new(math.clamp(point.X, -Field.HalfLength - 1.5, Field.HalfLength + 1.5), point.Y, point.Z)
end

function ReplayCamera.frame(playback, aspect: number)
	local ball, event = playback.ball, playback.action or playback.ball
	local primary = playback.actor or playback.focus or ball
	local side = if event.Z >= Field.HalfWidth * 0.44 then -1 else 1
	local goalSide = if event.X >= 0 then 1 else -1
	local fit = math.clamp(1.47 / math.max(aspect, 0.65), 1, 1.55)
	local close = playback.progress >= (if playback.kind == "Foul" then 0.46 else 0.53)
		and not GuiService.ReducedMotionEnabled
	if playback.kind == "Foul" then
		local group = primary:Lerp(playback.target or event, 0.48)
		local at = Vector3.new(group.X, if close then 2.45 else 1.7, group.Z)
			:Lerp(event, if close then 0.18 else 0.33)
		local offset = if close then Vector3.new(10.5, 4.1, side * 11) else Vector3.new(-18, 12, side * 23)
		local angle = if close then "Au contact" else "Vue latérale"
		return at + Vector3.new(offset.X * fit, offset.Y, offset.Z * fit), at, if close then 36 else 44, angle
	end
	if close then
		-- The ball remains the reference after contact, even if the scorer stays outside the goalmouth.
		local subject = if playback.kind == "Save" then primary else event
		local tracked = ball:Lerp(subject, if playback.kind == "Save" then 0.40 else 0.21)
		local at = aimInsideField(tracked) + Vector3.yAxis * 0.9
		local distance = if playback.fullScreen then 1 else 0.82
		local eye = at + Vector3.new(-goalSide * 14 * fit, 5.3, side * 19.5 * fit) * distance
		local angle = if playback.kind == "Save" then "Sur le gardien" else "À hauteur du but"
		return eye, at, if playback.kind == "Save" then 39 else 36, angle
	end
	local subject = primary
	if (ball - subject).Magnitude > 23 then
		subject = ball + (subject - ball).Unit * 23
	end
	local at = aimInsideField(ball:Lerp(subject, 0.26)) + Vector3.yAxis * 0.9
	local sweep = math.sin(playback.progress * math.pi) * 2.2
	local eye = at + Vector3.new(-goalSide * (18 + sweep) * fit, 15, side * 29 * fit)
	return eye, at, 40, "Vue latérale"
end

return ReplayCamera
