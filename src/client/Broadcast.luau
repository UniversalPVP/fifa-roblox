-- Match cameras share a measured framing envelope. No world objects are moved.
local Constants = require(game.ReplicatedStorage.PleinAxe.Constants)
local Field, Tune = Constants.Field, Constants.Broadcast
local Broadcast = {}

local function space(frame, slope, aspect, point)
	local p = frame:PointToObjectSpace(point)
	local vertical = if p.Y > 0 then 0.79 else 0.68
	return math.max(math.abs(p.X) / (aspect * 0.83), math.abs(p.Y) / vertical) / slope + p.Z
end

function Broadcast.frame(camera, ball, player, offset, spread, aspect, academy, career, restart)
	local view = Tune.Views[camera.view] or Tune.Views[1]
	local velocity = camera.velocity
	local speed = math.sqrt(velocity.X ^ 2 + velocity.Z ^ 2)
	local flank = math.clamp(ball.Z / Field.HalfWidth, -1, 1)
	local attack = math.clamp((math.abs(ball.X) - Field.HalfLength + 40) / 29, 0, 1)
	local anchor = ball + offset
	local leadX = math.clamp(velocity.X * 0.205, -12, 12)
	local leadZ = math.clamp(velocity.Z * 0.156, -8, 8)
	local scale = math.clamp(1.38 / math.max(0.55, aspect), 1, 1.56)
	local height = view.height + camera.height
	local distance = view.distance + camera.setback
	local zoom = camera.lens
	local x = anchor.X + leadX
	local z = anchor.Z * 0.87 + leadZ
	if career and player then
		local delta = Vector3.new(ball.X - player.X, 0, ball.Z - player.Z)
		local focus = player + delta * math.min(0.42, 14 / math.max(1, delta.Magnitude))
		x, z = focus.X + leadX * 0.34, focus.Z + leadZ * 0.28
		scale *= 0.83
	elseif academy then
		scale *= 0.82
	elseif restart and restart.kind == "Corner" then
		-- Look into the box, with the corner arc and both posts in the same picture.
		x, z =
			math.sign(ball.X) * (Field.HalfLength - 14),
			math.sign(ball.Z) * (Field.HalfWidth - Field.GoalHalfWidth) * 0.5 + 11
	elseif restart and restart.kind == "GoalKick" then
		x -= math.sign(ball.X) * 12
	else
		-- Near the byline pivot a little towards goal instead of travelling behind it.
		x += math.sign(ball.X) * attack * 2.7
		z -= flank * attack * 3.1
	end
	local target = Vector3.new(
		math.clamp(x, 12 - Field.HalfLength, Field.HalfLength - 12),
		1.42 + math.clamp((ball.Y - 1) * 0.20, 0, 3.8),
		math.clamp(z, 11 - Field.HalfWidth, Field.HalfWidth - 11)
	)
	local room = math.clamp((spread - 15) * 0.095, 0, 4.6)
	local pan = if academy or career then 0 else math.clamp(target.X / Field.HalfLength, -1, 1) * 9
	local eye = target
		+ Vector3.new((view.offset - pan) * math.clamp(aspect / 1.28, 0.34, 1), height + room, distance + room)
			* scale
	local fov = view.field + zoom + math.clamp((speed - 23) * 0.046, 0, 2.7)
	local slope = math.tan(math.rad(fov) * 0.5)
	local frame = CFrame.lookAt(eye, target)
	local width = math.max(aspect, 0.44)
	local extra = space(frame, slope, width, ball)
	-- Do not zoom out to the previous receiver when a pass or restart switches selection.
	local separation = if player then (player - ball).Magnitude else math.huge
	if player and (career or separation < Tune.SubjectRange) then
		local need = math.max(
			space(frame, slope, width, player + Vector3.yAxis * 3),
			space(frame, slope, width, player - Vector3.yAxis * 2.6)
		)
		local fade = if career then 1 else math.clamp((Tune.SubjectRange - separation) / 13, 0, 1)
		extra = if career then math.max(need, math.min(extra, 14)) else math.max(extra, math.min(need * fade, 31))
	end
	if restart and restart.kind == "Corner" then
		local goal = Vector3.xAxis * math.sign(ball.X) * Field.HalfLength
		local far = goal - Vector3.zAxis * math.sign(ball.Z) * Field.GoalHalfWidth
		extra = math.max(
			extra,
			space(frame, slope, width, far),
			space(frame, slope, width, far + Vector3.yAxis * Field.GoalHeight)
		)
	end
	return eye - frame.LookVector * math.clamp(extra, 0, 62), target, fov
end

-- Exact critically damped response, independent of the client's frame rate.
function Broadcast.pan(position, velocity, destination, dt)
	local omega = Tune.PanResponse
	local delta = position - destination
	local initial = velocity + delta * omega
	local decay = math.exp(-dt * omega)
	local nextPosition = destination + (delta + initial * dt) * decay
	local nextVelocity = (velocity - initial * (omega * dt)) * decay
	local step = nextPosition - position
	local limit = Tune.PanSpeed * dt
	if step.Magnitude > limit then
		return position + step.Unit * limit, step.Unit * Tune.PanSpeed
	end
	return nextPosition, nextVelocity
end

return Broadcast
