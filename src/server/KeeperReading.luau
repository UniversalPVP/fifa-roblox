-- Keeper coordinates are measured from the keeper's own goal line.
-- Only visible positions, movement and previous touches enter this model.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)
local Goalkeeper = require(script.Parent.Goalkeeper)
local Field, Tune = Constants.Field, Constants.Keeper
local flat, unit = Math.planar, Math.unit
local KeeperReading = {}

local function lanes(side, ball)
	local depth = Field.HalfLength + ball.pos.X * side.dir
	local line = side.goal - flat(ball.pos)
	local length = math.max(0.01, line:Dot(line))
	local cover, threat, runner = 0, 0, 0
	if depth > Tune.BreakDistance + 12 or (ball.owner and ball.owner.side == side.id) then
		return 0, 0, 0
	end
	for _, a in side.team do
		if a.keeper or a.sentOff then
			continue
		end
		local away = a.pos - flat(ball.pos)
		local along = away:Dot(line) / length
		if along > 0.025 and along < 0.77 then
			local lateral = (away - line * along).Magnitude
			cover = math.max(cover, math.clamp(1 - lateral / Tune.ScreenWidth, 0, 1))
		end
	end
	for _, a in side.opponents do
		if a.keeper or a.sentOff or a == ball.owner then
			continue
		end
		local future = a.pos + a.vel * 0.21
		local distance = Field.HalfLength + future.X * side.dir
		if distance < 1 or distance > 24 or math.abs(future.Z) > 18 then
			continue
		end
		local danger = math.clamp((26 - distance) / 18, 0, 1) * (1 - math.abs(future.Z) / 37)
		if danger > threat then
			threat, runner = danger, future.Z
		end
	end
	return cover, threat, runner
end

local function crossing(ctx, side, actor, level, project, travel)
	local ball = ctx.ball
	local start = flat(ball.pos)
	local high = ball.pos.Y > 1.3 or ball.vel.Y > 5
	local best, margin, arrival
	local back = Goalkeeper.backpass(actor, ball)
	for i = 1, 10 do
		local t = Tune.CrossHorizon * i / 10
		local p = project(ball, t)
		if
			not Goalkeeper.inArea(p, side.dir)
			or p.Y > (if back then Constants.Ball.ControlHeight else Tune.MaximumBallHeight)
		then
			continue
		end
		if p.Y > 1.4 and ball.vel.Y > Constants.Ball.Gravity * t + 1 then
			continue
		end
		local point = flat(p)
		local depth = Field.HalfLength + point.X * side.dir
		if depth < 0.6 or depth > Field.PenaltyDepth - 1 or math.abs(point.Z) > 22 then
			continue
		end
		local eta = travel(actor, point)
		if eta > t + 0.035 or (high and (eta > t - 0.035 or depth > 16)) then
			continue
		end
		local rival = math.huge
		for _, attacker in side.opponents do
			if not attacker.sentOff and (attacker.pos - point).Magnitude < 33 then
				rival = math.min(rival, travel(attacker, point))
			end
		end
		local spare = rival - math.max(t, eta)
		local consent = if side.keepCall
			then -0.28
			elseif high then -0.10
			else Tune.ClaimLead + (1 - level.reads) * 0.12
		if spare >= consent then
			local risk = (point - actor.pos).Magnitude * 0.023
				+ math.max(0, depth - 10) * 0.06
				+ math.abs(p.Z) * 0.036
			local cost = t + risk + math.max(0, 0.35 - spare)
			if not margin or cost < margin then
				best, margin, arrival = point, cost, t
			end
		end
		if not high and (point - start).Magnitude < 0.25 then
			break
		end
	end
	return best, arrival
end

function KeeperReading.position(ctx, side, actor, memory, level, project, plane, travel)
	local ball = ctx.ball
	local dir = side.dir
	local depth = math.max(0.1, Field.HalfLength + ball.pos.X * dir)
	local mine = ball.owner and ball.owner.side == side.id
	local speed = flat(ball.vel).Magnitude
	local age = ctx.time - ball.touchTime
	local delayed = not ball.owner and speed > 30 and age < Goalkeeper.reaction(actor, level)
	local cover, runnerRisk, runner = lanes(side, ball)
	local lateral = math.abs(ball.pos.Z)
	local wide = math.clamp((lateral - 10) / 14, 0, 1)
	local angle = math.clamp(1 - lateral / 24, 0, 1)
	local near = math.clamp((42 - depth) / 29, 0, 1)
	local alert = if mine then 0.15 else math.clamp(0.12 + 0.75 * near + runnerRisk * 0.21 + 0.10 * angle, 0, 1)
	local phase = (ctx.time / Tune.ScanPeriod + (if dir > 0 then 0.2 else 0.65)) * 2 * math.pi
	local scan = math.sin(phase)
	local glance = scan ^ 5 * (1 - alert)
	actor.keeperAlert = alert
	actor.keeperScan = if not mine and depth < 31
		then math.clamp((runner - ball.pos.Z) * runnerRisk * 0.016, -0.3, 0.3) * wide
		else glance * 0.34
	local standing = math.clamp(depth * 0.119 + 1.65, Tune.ReadyDepth, Tune.MaximumDepth)
	standing -= wide * near * 1.52
	local read = if ball.owner then ball.owner.vel.Z else if delayed then 0 else ball.vel.Z
	local sight = ball.pos.Z + math.clamp(read * Tune.ReadAhead * level.reads, -1.7, 1.7)
	local a = math.atan2(Field.GoalHalfWidth - sight, depth)
	local b = math.atan2(-Field.GoalHalfWidth - sight, depth)
	local z = sight + (depth - math.min(standing, depth)) * math.tan((a + b) * 0.5)
	z = math.clamp(z, -Field.GoalHalfWidth + 1, Field.GoalHalfWidth - 1)
	-- Protect the near post without ignoring the unmarked cutback.
	z += math.clamp(runner - z, -12, 12) * runnerRisk * wide * 0.20
	local deep = math.clamp((depth - 46) / 45, 0, 1)
	z += scan * Tune.ScanWidth * deep
	standing += deep * math.sin(phase * 0.56) * 0.39
	if memory.reset ~= ball.resetCount then
		memory.reset, memory.closeUntil, memory.setPoint = ball.resetCount, nil, nil
	end
	local shot, flight
	if not ball.owner and not delayed and depth < 57 and ball.vel.X * dir < -Tune.GoalwardSpeed then
		local trajectory, t = plane(ball, side.goal.X)
		if
			trajectory
			and math.abs(trajectory.Z) < Field.GoalHalfWidth + 1.15
			and trajectory.Y < Field.GoalHeight + Constants.Ball.Radius
		then
			shot, flight = trajectory, t
		end
	end
	local rushing = false
	if shot then
		local current = Field.HalfLength + actor.pos.X * dir
		standing = math.clamp(current - 0.35, 1.6, math.max(standing, current))
		local at = plane(ball, (standing - Field.HalfLength) * dir)
		z = math.clamp(
			z + ((at or shot).Z - z) * level.keeperAccuracy,
			-Field.GoalHalfWidth + 0.4,
			Field.GoalHalfWidth - 0.4
		)
	elseif delayed then
		-- No lateral read of the new shot until the reaction delay has elapsed.
		local last = memory.setPoint or actor.pos
		standing, z = Field.HalfLength + last.X * dir, last.Z
	elseif ball.owner and not mine then
		local forward = -ball.owner.vel.X * dir
		local open = (1 - cover) * angle * (1 - 0.39 * runnerRisk)
		local close = depth < Tune.BreakDistance and open > 0.37 and forward > -3
		if close then
			memory.closeUntil = ctx.time + Tune.CommitTime
		end
		if side.keepCall or close or ((memory.closeUntil or 0) > ctx.time and angle > 0.28 and cover < 0.55) then
			local separation = math.max(1.25, depth - 1.6)
			local limit = math.min(Tune.ClosingDepth, depth * 0.64)
			local reduce = math.clamp((Tune.BreakDistance - depth) / 10, 0, 1)
			local confidence = math.clamp(open * (0.72 + level.reads * 0.26) + forward * 0.014, 0, 1)
			local depthAim = standing + math.max(0, limit - standing) * confidence * reduce
			if side.keepCall or (depth < 12 and open > 0.58 and forward >= 0) then
				depthAim = math.min(depth - 0.8, Field.PenaltyDepth - 1)
			end
			standing = math.clamp(depthAim, 1.2, separation)
			local ratio = math.clamp(standing / depth, 0, 1)
			z = z + (sight * ratio - z) * math.max(reduce, if side.keepCall then 1 else 0)
			rushing = standing > Field.HalfLength + actor.pos.X * dir + 1.1
		end
	elseif not ball.owner and ball.lastTouch ~= actor and depth < 50 and lateral < 46 then
		local point, t = crossing(ctx, side, actor, level, project, travel)
		if point then
			standing = math.clamp(Field.HalfLength + point.X * dir - 0.52, 1.35, Field.PenaltyDepth - 1)
			z = point.Z
			rushing = true
			flight = t
		end
	end
	local target = Math.point(
		(standing - Field.HalfLength) * dir,
		math.clamp(z, -Field.PenaltyHalfWidth + 1, Field.PenaltyHalfWidth - 1)
	)
	if not rushing and not shot and memory.setPoint then
		local blend = if (target - memory.setPoint).Magnitude > 7 then 0.87 else 0.59
		target = memory.setPoint:Lerp(target, blend)
	end
	memory.setPoint = target
	local delta = target - actor.pos
	local dist = delta.Magnitude
	local line = unit(delta)
	local braking = math.max(0, actor.vel:Dot(line)) ^ 2 / 130
	local radius = if rushing or shot then 0.09 else Tune.SettleRadius - deep * 0.13
	local ramp = if flight then math.clamp(flight * 7, 1.65, 4) elseif rushing then 3.2 else Tune.ShuffleRange
	actor.intent = line * math.clamp((dist - radius - braking * (if shot then 0.13 else 0.51)) / ramp, 0, 1)
	actor.sprint = actor.stamina > 0.20 and (rushing and dist > 3.1 or dist > 9 and not shot)
end

-- After smothering at an attacker's feet, make space for the throwing arm
-- or the punt. Commit to one lane until the ball leaves the keeper's hands.
function KeeperReading.exitPoint(actor, side)
	local f = Vector3.xAxis * side.dir
	local depth = Field.HalfLength + actor.pos.X * side.dir
	local best, target = -math.huge, nil
	for _, wing in { -1, 1 } do
		local flank = math.clamp(
			actor.pos.Z + wing * Tune.StepAside,
			-Field.PenaltyHalfWidth + 2,
			Field.PenaltyHalfWidth - 2
		)
		local pos = Math.point(
			(math.clamp(depth - 0.65, 1.9, Field.PenaltyDepth - 2) - Field.HalfLength) * side.dir,
			flank
		)
		local gap = 14
		for _, other in side.opponents do
			if not other.sentOff then
				local delta = other.pos + Math.limit(other.vel * 0.18, 2) - pos
				local path = delta - f * math.clamp(delta:Dot(f), 0, 6)
				gap = math.min(gap, path.Magnitude)
			end
		end
		local score = gap - math.abs(flank) * 0.07
		if score > best then
			best, target = score, pos
		end
	end
	return target
end

-- Prefer a touchline and avoid putting a strong rebound at an attacker's feet.
function KeeperReading.away(actor, point, dir, opponents, outlets)
	local side = if math.abs(point.Z) > 0.45 then math.sign(point.Z) else if actor.foot == "G" then -1 else 1
	local best, choice = -math.huge, nil
	for _, wing in { side, -side } do
		local angle = unit(Vector3.new(dir * (if math.abs(point.Z) > 6 then 0.37 else 0.60), 0, wing))
		local length = 14
		local support = 0
		if outlets then
			-- A punt rolls well beyond the first bounce. Keep its entire path
			-- inside the touchline and prefer a reachable, supported channel.
			length = Tune.PuntRange
			local room = math.max(0, Field.HalfWidth - wing * point.Z - 6)
			local lateral = math.min(0.35, room / (length * 1.55))
			angle = unit(Vector3.new(dir, 0, wing * lateral))
			for _, mate in outlets do
				if mate ~= actor and not mate.sentOff then
					local offset = mate.pos + mate.vel * 0.42 - actor.pos
					local along = offset:Dot(angle)
					if along > 36 and along < length + 25 then
						support = math.max(support, math.max(0, 4 - (offset - angle * along).Magnitude * 0.21))
					end
				end
			end
		end
		local score = if wing == side
			then (if outlets then 0.65 else math.min(8, math.abs(point.Z) * 0.75 + 0.3))
			else 0
		for _, rival in opponents do
			local offset = rival.pos - flat(point)
			local along = offset:Dot(angle)
			if not rival.sentOff and along > 0 and along < length + 4 then
				score -= math.max(0, 6 - (offset - angle * along).Magnitude)
			end
		end
		score += support
		if score > best then
			best, choice = score, angle
		end
	end
	return choice
end

return table.freeze(KeeperReading)
