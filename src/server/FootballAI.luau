local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local Ball = require(script.Parent.Ball)
local Footballers = require(script.Parent.Footballers)
local Goalkeeper = require(script.Parent.Goalkeeper)
local pitch, ballTune, matchTune = Constants.Field, Constants.Ball, Constants.Match
local aiTune, keeperTune = Constants.AI, Constants.Keeper
local shapeTune = aiTune.Shape
local requestTune = Constants.PlayerCareerRequest

local AI = {}
AI.__index = AI

local levels = {
	{
		reaction = 0.30,
		decision = 0.47,
		accuracy = 0.14,
		reads = 0.68,
		tackle = 4.0,
		sprint = 0.66,
		keeperAccuracy = 0.73,
		pressBonus = 0,
		forwardPlay = 0.75,
		patience = 0,
		release = 0.44,
		shield = 4.5,
		run = 9,
		shotRange = 40,
		shotThreshold = 2.0,
	},
	{
		reaction = 0.21,
		decision = 0.34,
		accuracy = 0.075,
		reads = 0.88,
		tackle = 4.5,
		sprint = 0.46,
		keeperAccuracy = 0.89,
		pressBonus = 6,
		forwardPlay = 1,
		patience = 0.35,
		release = 0.24,
		shield = 6,
		run = 16,
		shotRange = 45,
		shotThreshold = 1.68,
	},
	{
		reaction = 0.13,
		decision = 0.24,
		accuracy = 0.032,
		reads = 1.05,
		tackle = 4.9,
		sprint = 0.31,
		keeperAccuracy = 0.99,
		pressBonus = 15,
		forwardPlay = 1.28,
		patience = 1,
		release = 0.09,
		shield = 7.3,
		run = 26,
		shotRange = 47,
		shotThreshold = 1.54,
	},
}
local tactical = {
	Defend = { height = -10, width = 0.86, press = 16, support = 0.73 },
	Balanced = { height = 0, width = 1, press = 23, support = 1 },
	Attack = { height = 9, width = 1.12, press = 31, support = 1.27 },
}
local defensiveRoles = { DC = true, DG = true, DD = true, MDC = true }
local wideRoles = { AG = true, AD = true, MG = true, MD = true }
local ZERO = Vector3.zero

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

local function unit(vector: Vector3): Vector3
	if vector.Magnitude > 0.001 then
		return vector.Unit
	end
	return ZERO
end

local function field(x: number, z: number, margin: number): Vector3
	return Vector3.new(
		math.clamp(x, -pitch.HalfLength + margin, pitch.HalfLength - margin),
		0,
		math.clamp(z, -pitch.HalfWidth + margin, pitch.HalfWidth - margin)
	)
end

local function moveTo(actor, target, sprint)
	local delta = flat(target - actor.pos)
	local distance = delta.Magnitude
	actor.intent = unit(delta) * math.clamp((distance - 0.45) / 6, 0, 1)
	actor.sprint = sprint and distance > 7
end

local function active(actor)
	return not actor.sentOff
end

local function nearestDistance(position, actors)
	local distance = math.huge
	for _, actor in ipairs(actors) do
		if active(actor) then
			distance = math.min(distance, flat(position - actor.pos).Magnitude)
		end
	end
	return distance
end

local function laneClearance(from, to, opponents, ignoreKeeper: boolean?, arrivalTime: number?)
	local displacement = flat(to - from)
	local lengthSquared = displacement:Dot(displacement)
	local clearance = 15
	if lengthSquared < 1 then
		return 0
	end
	for _, opponent in ipairs(opponents) do
		if active(opponent) and not (ignoreKeeper and opponent.keeper) then
			local offset = flat(opponent.pos - from)
			local lead = if arrivalTime
				then math.clamp(offset:Dot(displacement) / lengthSquared * arrivalTime, 0.12, 0.64)
				else 0.18
			offset += flat(opponent.vel) * lead
			local fraction = offset:Dot(displacement) / lengthSquared
			if fraction > 0.08 and fraction < 1.08 then
				clearance = math.min(clearance, (offset - fraction * displacement).Magnitude)
			end
		end
	end
	return clearance
end

local function inOwnArea(point: Vector3, dir: number): boolean
	return point.X * dir <= -pitch.HalfLength + pitch.PenaltyDepth and math.abs(point.Z) <= pitch.PenaltyHalfWidth
end

local function projectBall(ball, time)
	if ball.owner then
		return ball.pos + ball.owner.vel * time
	end
	local rise = math.max(0, ball.pos.Y - ballTune.Radius)
	local gravity = ballTune.Gravity
	local landing = (ball.vel.Y + math.sqrt(ball.vel.Y ^ 2 + 2 * gravity * rise)) / gravity
	local airborne = math.min(time, landing)
	local airRetention = math.exp(-airborne * ballTune.Drag)
	local travel = (1 - airRetention) / ballTune.Drag
	local y = ball.pos.Y + ball.vel.Y * airborne - 0.5 * gravity * airborne * airborne
	if time > landing then
		local remainder = time - airborne
		local bounceVelocity = (gravity * landing - ball.vel.Y) * ballTune.Bounce
		local rebound = gravity * landing - ball.vel.Y >= ballTune.MinimumBounceSpeed
		local bouncing = if rebound then math.min(remainder, math.max(0, bounceVelocity * 2 / gravity)) else 0
		local rolled = remainder - bouncing
		local afterImpact = airRetention * (if rebound then ballTune.PitchImpactGrip else 1)
		local bounceRetention = math.exp(-bouncing * ballTune.Drag)
		travel += afterImpact * ((1 - bounceRetention) / ballTune.Drag + bounceRetention * (1 - math.exp(
			-rolled * ballTune.Friction
		)) / ballTune.Friction)
		y = ballTune.Radius + bounceVelocity * bouncing - 0.5 * gravity * bouncing * bouncing
	end
	local bend = unit(Vector3.new(-ball.vel.Z, 0, ball.vel.X))
		* ((ball.spin or 0) * airborne ^ 2 * math.exp(-airborne * 0.48) * 0.5)
	return Vector3.new(
		ball.pos.X + ball.vel.X * travel,
		math.max(y, ballTune.Radius),
		ball.pos.Z + ball.vel.Z * travel
	) + bend
end

local function projectPlane(ball, x: number)
	if math.abs(ball.vel.X) < 0.1 or (x - ball.pos.X) * ball.vel.X <= 0 then
		return nil, nil
	end
	local previous, previousTime = ball.pos, 0
	for index = 1, 12 do
		local time = index * 0.14
		local sample = projectBall(ball, time)
		if (sample.X - x) * ball.vel.X >= 0 then
			local blend = math.clamp((x - previous.X) / (sample.X - previous.X), 0, 1)
			return previous:Lerp(sample, blend), previousTime + (time - previousTime) * blend
		end
		previous, previousTime = sample, time
	end
	return nil, nil
end

local function separation(actor, team, target)
	local offset = ZERO
	for _, teammate in ipairs(team) do
		if teammate ~= actor and active(teammate) then
			local away = flat(target - teammate.pos)
			local distance = away.Magnitude
			if distance < 8 and distance > 0.01 then
				offset += away.Unit * (8 - distance) * 0.60
			end
		end
	end
	return field(target.X + math.clamp(offset.X, -6, 6), target.Z + math.clamp(offset.Z, -6, 6), 2)
end

local function shape(actor, side)
	local ball = side.focus
	local depth = ball.X * side.dir
	local width = side.tactic.width + side.width
	local nativeX, nativeZ = actor.base.X * side.dir, actor.base.Z
	local flank = math.sign(nativeZ)
	local ballSide = flank * ball.Z
	local role = actor.role
	local fullback = role == "DG" or role == "DD"
	local attacking = side.building
	local travel = math.clamp(depth * (attacking and 0.32 or 0.45), -33, 39)
	local x = nativeX + travel + side.tactic.height + side.height + side.temp * shapeTune.ScoreShift
	local z = nativeZ * width
	local nearGoal = math.clamp((-depth - 19) / 57, 0, 1)

	if attacking then
		x += 12
		z += math.clamp(ball.Z * 0.15, -9, 9)
		if wideRoles[role] and ballSide < -8 then
			-- A player on the weak side stays available for a switch.
			z = flank * math.max(math.abs(z), 43 + math.min(8, -ballSide * 0.18))
		end
		if role == "DC" then
			x = math.min(x, depth - 21)
		elseif role == "MDC" then
			x = math.min(x, depth - 9)
		elseif fullback then
			-- Only the ball-side fullback steps up in support of the attack.
			local overlap = ballSide > 7 and depth > -22 and not side.leading
			x = if overlap then math.min(x + 13, depth - 5) else math.min(x, depth - 18)
			if not overlap then
				z *= 0.80
			end
		end
		if actor.instruction == "Stay" then
			x = math.min(x, nativeX + math.max(0, travel) * 0.55 + 3, depth - 13)
		elseif actor.instruction == "Run" then
			x += defensiveRoles[role] and 5 or 12
		end
		x = math.min(x, side.offsideLine - shapeTune.OffsideBuffer)
	else
		local compact = 1 - nearGoal * 0.20 + math.min(0, side.temp) * 0.12
		z = nativeZ * width * compact + math.clamp(ball.Z * (role == "DC" and 0.19 or 0.31), -16, 16)
		x -= 3
		if role == "DC" or fullback then
			local lineGap = shapeTune.DefensiveLineGap + math.max(0, -side.temp) * 4
			x = math.min(x, depth - lineGap + (fullback and 2 or 0))
			if fullback then
				z -= flank * (if ballSide < -9 then 5 + nearGoal * 7 else 0)
			end
		elseif role == "MDC" then
			x = math.min(x, depth - 7)
			z += math.clamp((ball.Z * 0.44 - z) * (0.25 + 0.30 * nearGoal), -12, 12)
		elseif role == "BU" then
			-- The striker is an outlet after recovery, even when the block drops.
			x = math.max(x, depth + 12)
		elseif actor.instruction == "Run" then
			x += 6
		end
	end
	return field(math.max(x, -pitch.HalfLength + 10) * side.dir, z, 4)
end

local function assignMarks(self, side, owner, level)
	if side.building then
		return {}
	end
	local ball = side.focus
	local threats = {}
	for _, rival in ipairs(side.opponents) do
		if rival ~= owner and active(rival) and not rival.keeper then
			local position = flat(rival.pos + rival.vel * (0.19 + level.reads * 0.14))
			local depth = position.X * side.dir
			if depth < 17 then
				local danger = math.clamp((21 - depth) * 0.19, 0, 16)
					+ math.max(0, -rival.vel.X * side.dir) * 0.23
					- math.abs(position.Z) * 0.08
					- math.min(38, math.abs(position.Z - ball.Z)) * 0.055
				if rival == side.receivingThreat then
					danger += 5.5
				end
				table.insert(threats, { rival = rival, point = position, danger = danger })
			end
		end
	end
	local candidates = {}
	for _, actor in ipairs(side.team) do
		local explicit = actor.instruction == "Mark"
		local pressing = actor == side.first or (actor == side.second and side.doublePress)
		if
			(not explicit and not defensiveRoles[actor.role] and actor.role ~= "MC")
			or not active(actor)
			or actor == side.selected
			or actor.keeper
			or pressing
		then
			continue
		end
		local target = shape(actor, side)
		local reach = if explicit
			then shapeTune.AssignedMarkReach
			elseif actor.role == "MC" then shapeTune.MidfieldMarkReach
			else shapeTune.MarkReach
		local memory = self.memory[actor]
		for _, threat in ipairs(threats) do
			local gap = flat(threat.point - target).Magnitude
			if gap > reach then
				continue
			end
			local goalSide = unit(side.goal - threat.point)
			local inside = unit(Vector3.new(0, 0, ball.Z - threat.point.Z))
			local weight = if explicit then 0.84 else 0.54 + 0.15 * actor.stats.positioning
			local covering = threat.point + goalSide * (if explicit then 2.6 else 4.6) + inside * 1.15
			local continuity = if memory and memory.mark == threat.rival then shapeTune.MarkContinuity else 0
			local priority = threat.danger - gap * 0.72 + continuity + (if explicit then 8 else 0)
			if priority > -2 then
				table.insert(candidates, {
					actor = actor,
					rival = threat.rival,
					point = target:Lerp(covering, weight),
					priority = priority,
					order = #candidates,
				})
			end
		end
	end
	table.sort(candidates, function(one, two)
		if one.priority == two.priority then
			return one.order < two.order
		end
		return one.priority > two.priority
	end)
	local marked, assignments = {}, {}
	for _, candidate in ipairs(candidates) do
		if not marked[candidate.rival] and not assignments[candidate.actor] then
			marked[candidate.rival] = true
			assignments[candidate.actor] = candidate
		end
	end
	return assignments
end

local function coverPass(side, owner, target)
	local ball = side.focus
	local receiver, risk = nil, 0
	for _, rival in ipairs(side.opponents) do
		if rival ~= owner and active(rival) and not rival.keeper then
			local point = flat(rival.pos + rival.vel * 0.28)
			local distance = flat(point - ball).Magnitude
			local forward = (ball.X - point.X) * side.dir
			if forward > 5 and distance < 35 then
				local value = forward * 0.6 - math.abs(point.Z) * 0.11 - distance * 0.17
				if value > risk then
					receiver, risk = point, value
				end
			end
		end
	end
	if receiver then
		return field((ball.X + receiver.X) * 0.5 - side.dir * 3, (ball.Z + receiver.Z) * 0.5, 2)
	end
	local inside = if math.abs(ball.Z) > 2 then -math.sign(ball.Z) else math.sign(target.Z)
	return field(ball.X - side.dir * 8, ball.Z + inside * 6, 2)
end

local function createSide(ctx, id, team, opponents, selected)
	local dir = ctx.attackDir and ctx.attackDir(id) or (id == "H" and 1 or -1)
	local score = ctx.score
	local differential = id == "H" and score[1] - score[2] or score[2] - score[1]
	local urgency = math.clamp(
		(ctx.clock - matchTune.HalfSeconds) / (matchTune.HalfSeconds * shapeTune.ScoreUrgencyPeriod),
		0,
		1
	)
	local ball = ctx.ball
	local reception = ctx.reception
	local building = if ball.owner
		then ball.owner.side == id
		else reception ~= nil
			and reception.side == id
			and reception.untilTime > ctx.time
			and ball.lastTouch ~= nil
			and ball.lastTouch.side == id
	local predicted = projectBall(ball, if ball.owner then shapeTune.OwnedBallLead else shapeTune.LooseBallLead)
	local first, second = -math.huge, -math.huge
	for _, opponent in ipairs(opponents) do
		if active(opponent) then
			local depth = opponent.pos.X * dir
			if depth >= first then
				first, second = depth, first
			elseif depth > second then
				second = depth
			end
		end
	end
	return {
		id = id,
		dir = dir,
		team = team,
		opponents = opponents,
		selected = selected,
		tactic = tactical[id == "H" and ctx.homeTactic or ctx.awayTactic] or tactical.Balanced,
		width = id == "H" and ((ctx.width or 2) - 2) * 0.17 or 0,
		height = id == "H" and ((ctx.depth or 2) - 2) * 9 or 0,
		press = id == "H" and ((ctx.press or 2) - 2) * 8 or 0,
		temp = math.clamp(-differential * 0.87, -1, 1) * urgency,
		leading = differential > 0 and urgency >= shapeTune.LateScoreUrgency,
		trailing = differential < 0 and urgency >= shapeTune.LateScoreUrgency,
		building = building,
		receivingThreat = if not ball.owner
				and reception
				and reception.side ~= id
				and reception.untilTime > ctx.time
				and ball.lastTouch
				and ball.lastTouch.side == reception.side
			then reception.target
			else nil,
		focus = field(predicted.X, predicted.Z, 3),
		goal = Vector3.xAxis * (-pitch.HalfLength * dir),
		offsideLine = math.max(0, second, ctx.ball.pos.X * dir),
		pressCall = id == "H" and (ctx.pressUntil or 0) > ctx.time,
		keepCall = id == "H" and (ctx.keeperUntil or 0) > ctx.time,
		passCall = id == "H" and not ctx.playerCareerActor and (ctx.callUntil or 0) > ctx.time,
		request = if id == "H"
				and ctx.careerRequest
				and ctx.careerRequest.status == "Pending"
				and ctx.careerRequest.carrier == ball.owner
				and ctx.careerRequest.untilTime > ctx.time
			then ctx.careerRequest
			else nil,
		careerPlayer = if id == "H" then ctx.playerCareerActor else nil,
		time = ctx.time,
	}
end

local function travelTime(actor, target: Vector3): number
	local offset = flat(target - actor.pos)
	local speed = Footballers.runSpeed(actor)
		* (1 + Constants.Player.MatchSprintBoost * math.clamp((actor.stamina - 0.06) / 0.17, 0, 1))
	local aligned = actor.vel:Dot(unit(offset))
	local turn = math.max(0, 5 - aligned) * (0.012 + 0.011 * (1 - actor.stats.agility))
	return math.max(0, offset.Magnitude - ballTune.ControlRadius) / speed + turn
end

local function opponentArrival(opponents, target)
	local first = math.huge
	for _, actor in ipairs(opponents) do
		local offset = target - actor.pos
		if active(actor) and math.abs(offset.X) < 23 and math.abs(offset.Z) < 23 then
			first = math.min(first, travelTime(actor, target))
		end
	end
	return first
end

local function groundArrival(distance, arrivalSpeed)
	return math.log(1 + ballTune.Friction * distance / arrivalSpeed) / ballTune.Friction
end

-- A defender must get a foot to the lane, not run the length of the
-- remaining pass. Account for momentum and accelerate only as fast as the match allows.
local function cutLane(actor, candidates, level)
	local best, meet = math.huge, nil
	local acceleration = (26 + 36 * actor.stats.acceleration) * Constants.Player.MatchAcceleration
	local top = Footballers.runSpeed(actor)
		* (1 + Constants.Player.MatchSprintBoost * math.clamp((actor.stamina - 0.06) / 0.17, 0, 1))
	local delay = level.reaction * (1 - actor.stats.reactions * 0.5) * 0.45
	for _, sample in candidates do
		local offset = sample.point - actor.pos
		local dir = unit(offset)
		local speed = math.clamp(actor.vel:Dot(dir), -top, top)
		local moving = math.max(0, sample.time - delay)
		local push = math.min(moving, (top - speed) / acceleration)
		local gain = speed * push + 0.5 * acceleration * push * push + top * (moving - push)
		local need = offset.Magnitude - ballTune.ControlRadius - gain
		local score = sample.time + math.max(0, need) * 0.23
		if score < best then
			best, meet = score, sample.point
		end
	end
	return best, meet
end

local function chooseRunners(ctx, side, level)
	local ball = ctx.ball
	local possession = ball.owner and ball.owner.side == side.id
	local first, second = math.huge, math.huge
	local sample = projectBall(ball, ball.owner and 0.23 or 0.28 * level.reads)
	side.chase = field(sample.X, sample.Z, 0.8)
	local lead = not ball.owner and ball.vel.Magnitude > 10
	local candidates = table.create(7)
	local reception = ctx.reception
	local flight = lead
		and reception
		and reception.untilTime > ctx.time
		and ball.lastTouch == reception.from
		and ball.passFrom == reception.from
	local defending = flight and reception.side ~= side.id
	local intended = if lead
			and reception
			and reception.side == side.id
			and reception.untilTime > ctx.time
			and ball.lastTouch == reception.from
		then reception.target
		else nil
	local previous = side.lastPass
	local passPoint = if intended
			and previous
			and previous.target == intended
			and (previous.untilTime or previous.time + 2.2) > ctx.time
		then previous.point
		else nil
	if lead then
		for i = 1, if defending then 10 else 7 do
			local horizon = if defending
				then Constants.Passing.InterceptStep * i + math.max(0, i - 6) * 0.072
				else i * (0.10 + level.reads * 0.10)
			if
				defending
				and reception.arrive
				and horizon > reception.arrive - ctx.time + 0.09
				and #candidates > 0
			then
				break
			end
			local point = projectBall(ball, horizon)
			if
				point.Y <= ballTune.ControlHeight + ballTune.ThighReceptionMargin * 0.6
				and math.abs(point.X) < pitch.HalfLength
				and math.abs(point.Z) < pitch.HalfWidth
			then
				table.insert(candidates, { time = horizon, point = flat(point), height = point.Y })
			end
		end
	end
	for _, actor in ipairs(side.team) do
		if not actor.keeper and actor ~= side.selected and active(actor) and actor ~= ball.owner then
			local away = flat(actor.pos - side.chase)
			local distance, pursuit = away.Magnitude, side.chase
			local energy = actor.stamina
			local ranking = distance * (1.19 - actor.stats.acceleration * 0.25)
			ranking += (1 - energy) * 13 + math.max(0, (ball.pos.X - actor.pos.X) * side.dir) * 0.028
			if defending and #candidates > 0 and distance < 32 then
				local score, point = cutLane(actor, candidates, level)
				if point then
					pursuit, ranking = point, score * 17 + (1 - energy) * 4
				end
			elseif lead then
				local bestCatch = math.huge
				for _, candidate in candidates do
					local time = travelTime(actor, candidate.point)
					local delay = level.reaction * (1 - actor.stats.reactions * 0.46)
					local late = math.max(0, time + delay - candidate.time)
					local score = candidate.time * 0.65 + late * 2.8
					if candidate.height > ballTune.ControlHeight then
						local incoming = unit(flat(ball.pos - candidate.point))
						score += (1 - math.max(0, incoming:Dot(actor.face))) * 0.22
					end
					if score < bestCatch then
						bestCatch, pursuit = score, candidate.point
					end
				end
				if bestCatch < math.huge then
					ranking = bestCatch * 20 + (1 - energy) * 7
					if actor == intended then
						ranking -= 9 + level.forwardPlay * 3
					end
				elseif passPoint and actor == intended then
					pursuit, ranking = passPoint, travelTime(actor, passPoint) * 11 - 12
				end
			end
			if possession then
				ranking += if defensiveRoles[actor.role] then 5 else 0
				ranking += math.abs(away.Z) * 0.095
			end
			if actor.instruction == "Stay" then
				ranking += if possession then 16 else 7
			elseif actor.instruction == "Mark" and not possession then
				ranking += 6
			end
			if ranking < first then
				first, second = ranking, first
				side.first, side.second = actor, side.first
				side.firstTarget = pursuit
			elseif ranking < second then
				second = ranking
				side.second = actor
			end
		end
	end
	local pressDepth = side.tactic.press + side.press + level.pressBonus
	local effectivePress = pressDepth + side.temp * 8 + (side.pressCall and 22 or 0)
	local humanClosing = side.selected and flat(side.selected.pos - side.chase).Magnitude < 10
	side.doublePress = ball.owner
		and not possession
		and second < effectivePress
		and (side.pressCall or (pressDepth > 27 and not humanClosing))
	if ball.owner and not possession and first > effectivePress + 30 and ball.pos.X * side.dir > 10 then
		side.first = nil
	end
	if
		humanClosing
		and not side.pressCall
		and ball.owner
		and not possession
		and side.selected.vel.Magnitude > 2.4
	then
		side.first = nil
	end
	if
		intended
		and flight
		and reception.point
		and ctx.time <= reception.arrive
		and active(intended)
		and not intended.keeper
	then
		if intended == side.selected then
			if not reception.override then
				side.first = nil
			end
		else
			side.first, side.firstTarget = intended, reception.point
		end
	elseif intended == side.selected and intended and #candidates > 0 then
		local firstTouch = candidates[1]
		if travelTime(intended, firstTouch.point) <= firstTouch.time + 0.30 then
			side.first = nil
		end
	elseif intended and intended == side.selected and passPoint then
		side.first = nil
	end
end

local function valuePass(actor, mate, side, level, ball, pressure, target, kind, switch)
	local distance = flat(target - ball.pos).Magnitude
	local advance = (target.X - actor.pos.X) * side.dir
	local airborne = kind == "cross" or kind == "lob"
	local arrivalSpeed = if kind == "through" then aiTune.ThroughReceiveSpeed else 17 + level.reads * 2
	local arrival = if airborne
		then distance / (if kind == "cross" then 48 else 55)
		else groundArrival(distance, arrivalSpeed)
	local react = level.reaction * (1 - 0.46 * mate.stats.reactions)
	local receiverTime = travelTime(mate, target)
	local opponentTime = opponentArrival(side.opponents, target)
	local open = nearestDistance(target, side.opponents)
	local lane = laneClearance(ball.pos, target, side.opponents, false, arrival)
	local race = opponentTime - math.max(arrival, receiverTime)
	local counter = side.counter or 0
	local score = math.clamp(advance, -31, 39) * 0.049 * level.forwardPlay * side.tactic.support
	score += math.min(14, open) * 0.105 + math.min(12, lane) * (if airborne then 0.065 else 0.14)
	score -= math.abs(distance - 22) * (if airborne then 0.018 else 0.035)
	if kind == "through" then
		local errorMargin = (1 - actor.stats.passing) * 0.55 + level.accuracy * 3.3
		if
			lane < aiTune.ThroughLane + errorMargin
			or receiverTime + react > arrival + 0.35
			or race < (if counter > 0.3 then -0.13 else -0.05)
		then
			return nil
		end
		local breakingLine = math.clamp((target.X * side.dir - side.offsideLine + 7) * 0.10, 0, 0.75)
		score += 0.74 + breakingLine + math.min(0.55, race * 0.70) + counter * 0.70
		score += (level.forwardPlay - 0.75) * 1.15
	elseif airborne then
		local takeoff = ball.pos + unit(flat(target - ball.pos)) * math.min(distance, aiTune.AerialLaunchLength)
		if
			laneClearance(ball.pos, takeoff, side.opponents, false, 0.19) < aiTune.AerialLaunchClearance
			or receiverTime + react > arrival + 0.51
			or race < (if kind == "cross" then -0.39 else -0.29)
		then
			return nil
		end
		score += math.clamp(race * 1.15, -0.7, 0.75)
		if kind == "cross" then
			score += 1.17 + math.max(0, side.temp) * 0.35
		elseif switch then
			score += math.clamp((open - 6) * 0.20, -0.9, 1.4) + (if pressure < 10 then 0.65 else 0)
		end
	elseif lane < 3.5 then
		score -= (3.5 - lane) * 0.87
	end
	if advance > 4 and target.X * side.dir > pitch.HalfLength - pitch.PenaltyDepth and math.abs(target.Z) < 19 then
		score += 1.05 * level.patience
	end
	if pressure < 8 and distance < 22 and lane > 3.7 then
		score += 0.37
	end
	if mate == side.selected and side.passCall then
		score += 1.9
	end
	if mate.keeper then
		score -= 2.05
	end
	local previous = side.lastPass
	if previous and previous.from == mate and previous.target == actor and side.time - previous.time < 2 then
		score -= 0.9
	end
	return {
		player = mate,
		point = target,
		score = score,
		kind = kind,
		lane = lane,
		distance = distance,
		advance = advance,
		switch = switch,
		race = if side.request then race else nil,
		arrivalSpeed = arrivalSpeed,
	}
end

local function pickPass(actor, side, level, ball, pressure)
	local best, alternative
	local request = side.request
	local carrierDepth = actor.pos.X * side.dir
	local function consider(mate, point, kind, switch)
		local option = valuePass(actor, mate, side, level, ball, pressure, point, kind, switch)
		if option then
			if not best or option.score > best.score then
				best = option
			end
			if
				request
				and (mate ~= side.careerPlayer or kind ~= request.kind)
				and (not alternative or option.score > alternative.score)
			then
				alternative = option
			end
		end
	end
	for _, mate in ipairs(side.team) do
		if mate == actor or not active(mate) then
			continue
		end
		local delta = flat(mate.pos - actor.pos)
		local distance = delta.Magnitude
		local advance = delta.X * side.dir
		local ahead = mate.pos.X * side.dir
		local mateSpeed = mate.vel.X * side.dir
		local switch = math.abs(delta.Z) >= aiTune.SwitchWidth
			and math.abs(actor.pos.Z) > 15
			and actor.pos.Z * mate.pos.Z < 0
			and advance > -18
		if
			distance < 5.5
			or distance > (if switch then aiTune.SwitchDistance else 64)
			or ahead + math.max(0, mateSpeed) * matchTune.Step * matchTune.PassWindupTicks
				> side.offsideLine + 0.35
		then
			continue
		end
		local run = side.runs and side.runs[mate]
		local lead = math.clamp(distance / 66, 0.15, 0.67)
		local feet = mate.pos + mate.vel * lead * 0.72
		local cross = math.abs(actor.pos.Z) > 25
			and carrierDepth > 58
			and math.abs(feet.Z) < 28
			and feet.X * side.dir > pitch.HalfLength - pitch.PenaltyDepth - 5
			and distance > 22
		feet = field(feet.X, feet.Z, 3.2)
		if distance < 51 then
			consider(mate, feet, "pass", false)
		end
		if cross or switch or distance > 49 then
			local aerial = if cross and run and run.kind == "box" then feet:Lerp(run.lead, 0.45) else feet
			consider(mate, aerial, if cross then "cross" else "lob", switch)
		end
		local through = not mate.keeper
			and not switch
			and not cross
			and advance > (if run then 1.8 else 4.5)
			and advance < 46
			and (mateSpeed > 3.4 or (run and run.kind ~= "box" and mateSpeed > 1.1))
		if through then
			local currentHeading = unit(flat(mate.vel))
			local runDirection = if run then unit(flat(run.lead - mate.pos)) else currentHeading
			local intendedLead = math.clamp(mateSpeed * (lead + 0.16) + 1.5, 3.6, aiTune.ThroughLead)
			local direct = mate.pos + runDirection * intendedLead
			direct = field(direct.X, direct.Z, 5)
			if (direct.X - feet.X) * side.dir > 1.1 then
				consider(mate, direct, "through", false)
			end
			-- If the run bends around a marker, the player's current lane may still admit a shorter pass.
			if run and mateSpeed > 3.4 and currentHeading:Dot(runDirection) < 0.95 then
				local alternate = mate.pos + currentHeading * math.max(3.2, intendedLead * 0.88)
				alternate = field(alternate.X, alternate.Z, 5)
				if (alternate.X - feet.X) * side.dir > 1.1 then
					consider(mate, alternate, "through", false)
				end
			end
		end
	end
	return best, alternative
end

local function shotUtility(actor, side, ball)
	local keep = side.opponents[1]
	local base = 4.25 + (actor.stats.shooting - 0.65) * 1.8
	local best, target, clear = -math.huge, nil, 0
	local edge = pitch.GoalHalfWidth - 1.8
	for _, z in { -edge, -edge * 0.55, 0, edge * 0.55, edge } do
		local aimPoint = Vector3.new(side.dir * (pitch.HalfLength + 0.8), 0, z)
		local distance = flat(aimPoint - ball.pos).Magnitude
		local lane = laneClearance(ball.pos, aimPoint, side.opponents, true, distance / 84)
		local span = (aimPoint.X - ball.pos.X) * side.dir
		local keeperLine = if keep and span > 1
			then math.clamp((keep.pos.X - ball.pos.X) * side.dir / span, 0, 1)
			else 1
		local keeperLead = math.clamp(distance / 84 * keeperLine, 0, 0.33)
		local projectedKeeper = keep and keep.pos.Z + keep.vel.Z * keeperLead or 0
		local shotAtKeeper = ball.pos.Z + (z - ball.pos.Z) * keeperLine
		local gap = if keep and active(keep) then math.min(math.abs(shotAtKeeper - projectedKeeper), 13) else 13
		local chance = base - distance * 0.056 - math.abs(ball.pos.Z) * 0.043
		chance += math.clamp((lane - 4) * 0.25, -1.55, 0.64) + gap * 0.096
		chance -= math.abs(z) * 0.025
		if chance > best then
			best, target, clear = chance, aimPoint, lane
		end
	end
	return best, target, clear
end

local function requestedPass(actor, side, level, ball, pressure)
	local player, kind = side.careerPlayer, side.request.kind
	local depth, speed = player.pos.X * side.dir, player.vel.X * side.dir
	local delta = flat(player.pos - actor.pos)
	local distance, advance = delta.Magnitude, delta.X * side.dir
	local passSpec, throughSpec, crossSpec = requestTune.Pass, requestTune.Through, requestTune.Cross
	if
		depth + math.max(0, speed) * matchTune.Step * matchTune.PassWindupTicks
		> side.offsideLine + requestTune.OffsideMargin
	then
		return nil, "Offside"
	end
	local maximum = if kind == "cross" then crossSpec.MaximumDistance else passSpec.MaximumDistance
	if distance < passSpec.MinimumDistance or distance > maximum then
		return nil, "TooFar"
	end
	local lead = math.clamp(distance / 66, 0.15, 0.67)
	local target = player.pos + player.vel * lead * 0.72
	local room, race = passSpec.Open, passSpec.Race
	if kind == "through" then
		if
			speed < throughSpec.Speed
			or advance < throughSpec.MinimumAdvance
			or advance > throughSpec.MaximumAdvance
		then
			return nil, "NoRun"
		end
		local stride = math.clamp(speed * (lead + 0.16) + 1.5, 3.6, aiTune.ThroughLead)
		target = player.pos + unit(flat(player.vel)) * stride
		room, race = throughSpec.Open, throughSpec.Race
	elseif kind == "cross" then
		if
			actor.pos.X * side.dir < crossSpec.Depth
			or math.abs(actor.pos.Z) < crossSpec.Width
			or math.abs(target.Z) > crossSpec.BoxWidth
			or target.X * side.dir < pitch.HalfLength - pitch.PenaltyDepth - 5
			or distance < crossSpec.MinimumDistance
		then
			return nil, "NoCross"
		end
		room, race = crossSpec.Open, crossSpec.Race
	end
	target = field(target.X, target.Z, 3.2)
	if nearestDistance(target, side.opponents) < room then
		return nil, "Marked"
	end
	local candidate = valuePass(actor, player, side, level, ball, pressure, target, kind, false)
	if not candidate or (kind ~= "cross" and candidate.lane < passSpec.Lane) then
		return nil, "LaneBlocked"
	end
	if candidate.race < race then
		return nil, "Marked"
	end
	return candidate, nil
end

local function aim(from, to, random, error)
	local delta = unit(flat(to - from))
	local angle = random:NextNumber(-error, error)
	return Vector3.new(
		delta.X * math.cos(angle) - delta.Z * math.sin(angle),
		0,
		delta.X * math.sin(angle) + delta.Z * math.cos(angle)
	)
end

local function carryLane(actor, side, pressure, level)
	local depth = actor.pos.X * side.dir
	local best, bestLane, score = actor.pos, 0, -math.huge
	local flank = math.sign(actor.pos.Z)
	local advance = if pressure < 7 then 8 else 13 + level.forwardPlay * 3 + side.counter * 4
	local width = if depth > 62 then actor.pos.Z * 0.87 else actor.pos.Z * 0.98
	for _, point in
		{
			field(actor.pos.X + side.dir * advance, width, 3.2),
			field(actor.pos.X + side.dir * (advance - 2), width - 14, 3.2),
			field(actor.pos.X + side.dir * (advance - 2), width + 14, 3.2),
			field(actor.pos.X + side.dir * (if pressure < 9 then 1 else advance - 5), width - flank * 21, 3.2),
		}
	do
		local lane = laneClearance(actor.pos, point, side.opponents, false, 0.65)
		local room = nearestDistance(point, side.opponents)
		local alignment = unit(flat(point - actor.pos)):Dot(actor.face)
		local forward = (point.X - actor.pos.X) * side.dir
		local value = math.min(lane, 10) + math.min(room, 15) * 0.54 + alignment * 1.6
		value += forward * (0.13 + side.counter * 0.13)
		value -= math.abs(point.Z - width) * 0.055
		if depth > pitch.HalfLength - pitch.PenaltyDepth - 14 then
			local wideApproach = math.abs(actor.pos.Z) > 31 and depth < 86 and wideRoles[actor.role]
			value -= math.abs(point.Z) * level.patience * (if wideApproach then 0.022 else 0.070)
		end
		if value > score then
			best, bestLane, score = point, lane, value
		end
	end
	return best, bestLane
end

local function aerialDelivery(probe, actor, ball, pass)
	local destination = flat(pass.point - ball.pos)
	local axis = unit(destination)
	local across = Vector3.new(-axis.Z, 0, axis.X)
	local targetDistance = destination.Magnitude
	local function delivery(power)
		probe.pos, probe.vel = ball.pos, ball.vel
		probe:kick(actor, pass.kind, power, axis, 0)
		local descending = if pass.kind == "lob" then ballTune.Radius else math.min(ballTune.ControlHeight, 0.78)
		local lift = probe.vel.Y
		local fall = math.sqrt(math.max(0, lift * lift + 2 * ballTune.Gravity * (probe.pos.Y - descending)))
		local time = (lift + fall) / ballTune.Gravity
		if pass.kind == "lob" then
			-- A long switch reaches its target after the first bounce takes pace off the ball.
			time += math.clamp(0.11 + (fall - 20) * 0.013, 0.12, 0.34)
		end
		return flat(projectBall(probe, time) - ball.pos), time
	end
	local low, high = 0.04, 0.99
	for _ = 1, 7 do
		local power = (low + high) * 0.5
		if delivery(power).Magnitude < targetDistance then
			low = power
		else
			high = power
		end
	end
	local power = (low + high) * 0.5
	local projected, flightTime = delivery(power)
	local curve = math.atan2(projected:Dot(across), projected:Dot(axis))
	return power, ball.pos + (axis * math.cos(curve) - across * math.sin(curve)) * targetDistance, flightTime
end

local function releasePass(self, ctx, side, actor, level, pass, request)
	local ball = ctx.ball
	local power, aimPoint
	if pass.kind == "pass" or pass.kind == "through" then
		local arrival = pass.arrivalSpeed or (if pass.kind == "through" then 22 else 17 + level.reads * 2)
		power, aimPoint = ball:groundPassCharge(actor, pass.kind, pass.point, arrival), pass.point
	else
		power, aimPoint = aerialDelivery(self.passProbe, actor, ball, pass)
	end
	local accuracy = level.accuracy * 0.48 * (1.13 - actor.stats.passing * 0.63)
	local direction = aim(ball.pos, aimPoint, self.random, accuracy)
	if ctx.kick(actor, pass.kind, power, direction, pass.player, nil, nil, pass.point) then
		self.lastPass[side.id] = {
			from = actor,
			target = pass.player,
			point = pass.point,
			time = ctx.time,
			untilTime = ctx.time + 2.2,
		}
		if request then
			ctx:markCareerKick(request)
		end
		return true
	end
	return false
end

local function releaseShot(self, ctx, actor, level, pressure, distance, target, request)
	local accuracy = level.accuracy * (1.13 - actor.stats.shooting * 0.58)
	local direction = aim(ctx.ball.pos, target, self.random, accuracy)
	local kind = if distance < 24 and math.abs(actor.pos.Z) > 8 and pressure > 6 then "finesse" else "shoot"
	local launched = ctx.kick(actor, kind, math.clamp(0.43 + distance / 85, 0.54, 0.93), direction)
	if launched and request then
		ctx:markCareerKick(request)
	end
	return launched
end

local function tryCareerRequest(self, ctx, side, actor, level, pressure, distance, bestPass)
	local request = side.request
	local ball = ctx.ball
	local shotSpec = requestTune.Shot
	local reason
	if request.kind == "shoot" then
		if distance <= shotSpec.Distance and math.abs(actor.pos.Z) < shotSpec.Width then
			local chance, aimPoint, lane = shotUtility(actor, side, ball)
			local facing = actor.face:Dot(unit(flat(aimPoint - ball.pos)))
			if lane >= shotSpec.Lane and chance >= level.shotThreshold and facing >= shotSpec.Facing then
				if not bestPass or bestPass.score <= chance + shotSpec.OpportunityMargin then
					return releaseShot(self, ctx, actor, level, pressure, distance, aimPoint, request)
				end
				reason = "BetterOption"
			end
		end
		reason = reason or "BadShot"
	else
		local requested, denied = requestedPass(actor, side, level, ball, pressure)
		if requested then
			local worthPassing = not bestPass or bestPass.score <= requested.score + requestTune.AlternativeMargin
			if
				worthPassing
				and distance < requestTune.CloseShotDistance
				and math.abs(actor.pos.Z) < requestTune.CloseShotWidth
			then
				local chance, _, lane = shotUtility(actor, side, ball)
				worthPassing = lane < requestTune.CloseShotLane
					or chance < requested.score + requestTune.CloseShotMargin
			end
			if worthPassing then
				return releasePass(self, ctx, side, actor, level, requested, request)
			end
			reason = "BetterOption"
		else
			reason = denied
		end
	end
	request.assessment = reason
	if
		ctx.time - request.at >= requestTune.AssessTime
		or pressure < requestTune.DecisionPressure
		or reason == "BetterOption"
	then
		ctx:resolveCareerRequest(request, "Declined", reason)
	end
	return false
end

local function carrier(self, ctx, side, actor, memory, level)
	local pressure = nearestDistance(actor.pos, side.opponents)
	local depth = actor.pos.X * side.dir
	local carryPoint, carryClearance = carryLane(actor, side, pressure, level)
	actor.protect = pressure < level.shield and carryClearance < 5
	moveTo(actor, carryPoint, not actor.protect and actor.stamina > level.sprint)
	local request = side.request
	local releaseDelay = level.release * (1 - side.counter * 0.38)
	if not memory.possessionSince then
		memory.possessionSince = ctx.time
		memory.nextAction = math.min(memory.nextAction, ctx.time + releaseDelay)
	end
	if request then
		local look = if request.kind == "shoot"
			then Vector3.xAxis * side.dir
			else unit(flat(side.careerPlayer.pos - actor.pos))
		actor.lookAt = look
		if memory.requestId ~= request.id then
			memory.requestId = request.id
			memory.nextAction = math.min(memory.nextAction, ctx.time + requestTune.MinimumSettle)
		end
		releaseDelay = math.min(releaseDelay, requestTune.MinimumSettle)
	end
	local dwell = ctx.time - memory.possessionSince
	if dwell + 0.001 < releaseDelay * (if pressure < 7 then 0.67 else 1) or ctx.time < memory.nextAction then
		return
	end
	memory.nextAction = ctx.time + level.decision
	local distance = pitch.HalfLength - depth
	local pass, alternative = pickPass(actor, side, level, ctx.ball, pressure)
	if request then
		if tryCareerRequest(self, ctx, side, actor, level, pressure, distance, alternative) then
			return
		end
		pass = alternative
	end
	local requested = pass and side.passCall and pass.player == side.selected
	local canAdvance = pressure > 7.5 and carryClearance > 4.5
	local attackSpace = (canAdvance and level.patience or 0) * math.clamp((distance - 25) / 9, 0, 2.2)
	if distance < level.shotRange and math.abs(actor.pos.Z) < 29 and not (request and request.kind == "shoot") then
		local chance, target, clear = shotUtility(actor, side, ctx.ball)
		chance += math.max(0, side.temp) * 0.28
		local clearLook = distance < 25
			and math.abs(actor.pos.Z) < 17
			and clear > 3.3
			and (not pass or pass.advance < 5 or pass.score < 3.45)
		local shotBetter = clear > 2.45
			and chance - attackSpace > math.max(level.shotThreshold, (pass and pass.score or 0) * 0.67)
		if clearLook or (shotBetter and not requested) then
			releaseShot(self, ctx, actor, level, pressure, distance, target)
			return
		end
	end
	if
		pass
		and not requested
		and canAdvance
		and carryClearance > 6.4
		and depth > -37
		and depth < 76
		and side.temp > -0.35
		and (pass.kind == "pass" or pass.switch)
		and pass.advance < 9 + level.patience * 5
		and dwell < 0.62 + level.patience * 0.60
	then
		return
	end
	local progressive = pass and pass.advance > 4.5 and pass.lane > 3.5
	if
		pass
		and (
			requested
			or (pressure < 8.3 and pass.score > 0.52)
			or (pass.kind == "through" and pass.score > 1.12)
			or (progressive and pass.score > 1.42 - side.counter * 0.48)
			or (pass.kind == "cross" and pass.score > 1.36)
			or (pass.switch and dwell > 0.32 and pass.score > 1.58)
			or (dwell > 1.15 and pass.score > 1.13 + attackSpace and pass.lane > 3.2)
			or (side.temp < -0.40 and dwell > 0.5 and pass.lane > 4.8 and pass.score > 0.85)
		)
	then
		releasePass(self, ctx, side, actor, level, pass)
	elseif depth < -72 and pressure < 6.5 then
		ctx.kick(actor, "clear", 0.84, unit(Vector3.new(side.dir, 0, -actor.pos.Z * 0.013)))
	end
end

local function offerOutlet(side, owner, level, retained)
	local depth = owner.pos.X * side.dir
	local closest, spot, best = nil, nil, -math.huge
	local guarded = nearestDistance(owner.pos, side.opponents) < 11
	for _, actor in side.team do
		if
			actor == owner
			or actor == side.selected
			or actor.keeper
			or not active(actor)
			or actor.instruction == "Stay"
		then
			continue
		end
		local separationFromBall = (actor.pos - owner.pos).Magnitude
		if separationFromBall > aiTune.OutletRadius then
			continue
		end
		local wing = math.sign(actor.pos.Z - owner.pos.Z)
		if wing == 0 then
			wing = if actor.base.Z < 0 then -1 else 1
		end
		local progress = (if depth < 57 then 10 else -5) * level.forwardPlay + side.counter * 5
		local targetDepth = math.min(depth + progress, side.offsideLine - 3.2)
		local z = owner.pos.Z + wing * (12 + 3 * level.forwardPlay)
		local positions = {
			field(side.dir * targetDepth, z, 5),
			field(side.dir * (depth - (if guarded then 9 else 13)), z, 5),
		}
		if owner == side.careerPlayer then
			local supportDepth =
				math.min(depth + requestTune.SupportDepth * (if guarded then -1 else 1), side.offsideLine - 2.5)
			table.insert(
				positions,
				field(side.dir * supportDepth, owner.pos.Z + wing * requestTune.SupportWidth, 5)
			)
		end
		for _, point in positions do
			local clearance = laneClearance(owner.pos, point, side.opponents, false, 0.44)
			local value = math.min(clearance, 13) * 0.85
				+ math.min(nearestDistance(point, side.opponents), 12) * 0.42
				- (point - actor.pos).Magnitude * 0.46
				- (if actor.role == "DC" or actor.role == "BU" then 4 else 0)
				+ (if actor == retained then 2.3 else 0)
			local ahead = (point.X - owner.pos.X) * side.dir
			value += ahead * (side.counter * 0.12 + math.min(0, side.temp) * 0.13)
			if guarded and ahead < -2 then
				value += 1.9
			end
			if value > best then
				closest, spot, best = actor, point, value
			end
		end
	end
	return closest, spot
end

local function planRuns(side, owner, outlet, level, retained)
	local depth = owner.pos.X * side.dir
	local counter = side.counter or 0
	local plans, options = {}, {}
	local wingerDelivering = depth > 57 and math.abs(owner.pos.Z) > 24
	if depth < -32 - level.run - counter * 14 then
		return plans
	end
	for _, actor in side.team do
		local isWide = wideRoles[actor.role]
		local isFullback = actor.role == "DG" or actor.role == "DD"
		local push = actor.instruction == "Run"
		local flank = if actor.base.Z < 0 then -1 else 1
		local overlapping = isFullback
			and owner.pos.Z * flank > 7
			and math.abs(owner.pos.Z) < 40
			and depth > 4
			and side.temp > -0.5
			and (side.tactic.support >= 1 or push)
		if
			actor == owner
			or actor == outlet
			or actor == side.selected
			or actor.keeper
			or not active(actor)
			or actor.instruction == "Stay"
			or (defensiveRoles[actor.role] and not push and not overlapping)
		then
			continue
		end
		local runnerDepth = actor.pos.X * side.dir
		local previous = retained and retained[actor]
		local buffer = aiTune.RunOnsideGap + math.max(0, actor.vel.X * side.dir) * 0.075
		local ceiling = math.min(side.offsideLine - buffer, pitch.HalfLength - 7, depth + 36 + counter * 9)
		if ceiling < runnerDepth - 2 or runnerDepth < depth - 26 then
			continue
		end
		local enteringBox = wingerDelivering and not defensiveRoles[actor.role]
		local kind = if enteringBox then "box" elseif overlapping then "overlap" else "behind"
		local boxDepth = if owner.pos.Z * flank > 0 then pitch.HalfLength - 17 else pitch.HalfLength - 22
		local runDepth = if enteringBox
			then boxDepth
			else math.max(
				depth + level.run * 0.72 + counter * 9,
				runnerDepth + (if overlapping then 13 else 9)
			)
		local start = math.min(ceiling, runDepth)
		local naturalWidth = if enteringBox
			then (if owner.pos.Z * flank > 0 then 10 else 16)
			elseif overlapping then math.max(43, math.abs(owner.pos.Z) + 10)
			elseif isWide then 41
			else math.clamp(math.abs(actor.base.Z), 7, 23)
		local firstWidth = flank * naturalWidth
		local otherWidth = if isWide or overlapping
			then flank * (naturalWidth - 10)
			else -flank * (naturalWidth + 3)
		local channels = if previous and previous.kind == kind
			then { firstWidth, otherWidth, previous.point.Z }
			else { firstWidth, otherWidth }
		local choice
		for _, z in channels do
			local limit = if enteringBox then 23 else 17 + counter * 7
			local point = field(start * side.dir, math.clamp(z, actor.pos.Z - limit, actor.pos.Z + limit), 5)
			local forward = (point.X - actor.pos.X) * side.dir
			if (point - actor.pos).Magnitude < 3 or (forward < 0.8 and not (enteringBox or previous)) then
				continue
			end
			local lead = field(
				point.X + side.dir * (if enteringBox then 4.5 else 7 + counter * 3),
				point.Z * (if enteringBox then 0.93 else 1),
				5
			)
			local clear = laneClearance(owner.pos, lead, side.opponents, enteringBox)
			local value = math.min(clear, 13) * 0.42
				+ math.min(nearestDistance(lead, side.opponents), 16) * 0.43
				- travelTime(actor, point) * 1.65
				+ math.min(16, forward) * 0.14
				+ actor.stamina * 1.3
			value += if actor.role == "BU"
				then 2.8
				elseif isWide then 1.8
				elseif actor.role == "MOC" then 1.05
				else 0
			value += if push then 3.6 elseif overlapping then 1.2 else 0
			if previous and previous.kind == kind then
				value += 2.25 - math.min(1.7, math.abs(point.Z - previous.point.Z) * 0.17)
			end
			if not choice or value > choice.value then
				choice = { actor = actor, kind = kind, point = point, lead = lead, value = value }
			end
		end
		if choice then
			table.insert(options, choice)
		end
	end
	table.sort(options, function(a, b)
		return a.value > b.value
	end)
	local first = options[1]
	if first and first.value > 1 then
		plans[first.actor] = first
		if
			wingerDelivering
			or side.temp > 0.25
			or counter > 0.32
			or level.forwardPlay >= 1 and side.temp > -0.5
		then
			for index = 2, #options do
				local candidate = options[index]
				if
					candidate.value > 1.85
					and (candidate.point - first.point).Magnitude >= aiTune.RunSpacing
					and math.abs(candidate.lead.Z - first.lead.Z) >= aiTune.RunSpacing * 0.7
				then
					plans[candidate.actor] = candidate
					break
				end
			end
		end
	end
	return plans
end

local function keeper(self, ctx, side, actor, memory, level)
	if actor.keeperPlay then
		return
	end
	local ball = ctx.ball
	local goalX = -pitch.HalfLength * side.dir
	local depth = ball.pos.X * side.dir
	local incoming = ball.vel.X * side.dir < -keeperTune.GoalwardSpeed and ball.owner == nil
	local trajectory, flight
	if incoming then
		trajectory, flight = projectPlane(ball, goalX)
	end
	local shot = trajectory
		and math.abs(trajectory.Z) < pitch.GoalHalfWidth + 1.15
		and trajectory.Y < pitch.GoalHeight + ballTune.Radius
	local depthFromLine = math.max(0, pitch.HalfLength + depth)
	local near = math.clamp(1 - depthFromLine / 41, 0, 1)
	local stepOut = math.clamp(depthFromLine * 0.105 + 2.1, keeperTune.ReadyDepth, keeperTune.MaximumDepth)
	local x = -pitch.HalfLength + stepOut
	-- Watch the lane the carrier is opening. A loose shot uses its actual
	-- interception plane below, with no delay from the positioning filter.
	local read = if ball.owner then ball.owner.vel.Z else ball.vel.Z
	local sightZ = ball.pos.Z + math.clamp(read * keeperTune.ReadAhead * level.reads, -1.7, 1.7)
	local farPost = if sightZ >= 0 then -pitch.GoalHalfWidth else pitch.GoalHalfWidth
	local nearPost = -farPost
	local nearAngle = math.atan2(nearPost - sightZ, math.max(depthFromLine, 1))
	local farAngle = math.atan2(farPost - sightZ, math.max(depthFromLine, 1))
	local z = sightZ + (depthFromLine - math.min(depthFromLine, stepOut)) * math.tan((nearAngle + farAngle) * 0.5)
	z = math.clamp(z, -pitch.GoalHalfWidth + 1, pitch.GoalHalfWidth - 1)
	local unguarded = not ball.owner or ball.owner.side ~= side.id
	local horizon = keeperTune.SweepLead * level.reads
	local projected = projectBall(ball, horizon)
	local claimArea = inOwnArea(projected, side.dir) and math.abs(projected.Z) < 31
	local racer = nearestDistance(projected, side.opponents) / (19 * Constants.Player.MatchPace)
	local arrival = travelTime(actor, projected)
	local loose = not ball.owner
		and claimArea
		and projected.Y <= keeperTune.MaximumBallHeight
		and arrival < math.min(racer - keeperTune.SweepComfort, horizon + keeperTune.SweepComfort)
	local closeCarrier = ball.owner
		and claimArea
		and depthFromLine < 20
		and math.abs(ball.pos.Z) < 18
		and (side.keepCall or flat(ball.pos - actor.pos).Magnitude < 8 + near * 4)
	local sweeping = unguarded and ball.lastTouch ~= actor and (side.keepCall or loose or closeCarrier)
	if shot then
		x = -pitch.HalfLength + (if flight < 0.48 then math.min(stepOut, 4.2) else stepOut)
		local interception = projectPlane(ball, x * side.dir)
		z = math.clamp(z + ((interception or trajectory).Z - z) * level.keeperAccuracy, -10.5, 10.5)
	elseif sweeping then
		x = math.clamp(
			projected.X * side.dir - 0.8,
			-pitch.HalfLength + 1.4,
			-pitch.HalfLength + pitch.PenaltyDepth - 1
		)
		z = math.clamp(projected.Z, -33, 33)
	end
	if ball.owner == actor then
		moveTo(actor, field((actor.pos.X * side.dir + 2.5) * side.dir, actor.pos.Z * 0.69, 3), false)
		memory.possessionSince = memory.possessionSince or ctx.time
		if ctx.time - memory.possessionSince > 0.62 and ctx.time >= memory.nextAction then
			memory.nextAction = ctx.time + 0.45
			local pressure = nearestDistance(actor.pos, side.opponents)
			local pass, alternative = pickPass(actor, side, level, ball, pressure)
			local request = side.request
			if request then
				local outlet = alternative
					and alternative.distance < 35
					and alternative.score > 0.82
					and alternative.lane > 3.8
				if request.kind == "pass" then
					local option, reason = requestedPass(actor, side, level, ball, pressure)
					if
						option
						and (not outlet or alternative.score <= option.score + requestTune.AlternativeMargin)
					then
						if releasePass(self, ctx, side, actor, level, option, request) then
							return
						end
					else
						ctx:resolveCareerRequest(request, "Declined", reason or "BetterOption")
					end
				else
					ctx:resolveCareerRequest(request, "Declined", "BetterOption")
				end
				pass = alternative
			end
			if pass and pass.distance < 35 and pass.score > 0.82 and pass.lane > 3.8 then
				local kind = if pass.distance < 30
						and pass.lane > 4
						and ball.catchUntil <= ctx.time
					then "pass"
					else "throw"
				local power = if kind == "pass"
					then ball:groundPassCharge(actor, kind, pass.point, 18)
					else math.clamp((pass.distance - 11) / 81, 0.07, 0.58)
				ctx.kick(actor, kind, power, unit(flat(pass.point - ball.pos)), pass.player, nil, nil, pass.point)
			else
				ctx.kick(actor, "clear", 0.81, unit(Vector3.new(side.dir, 0, -actor.pos.Z * 0.021)))
			end
		end
		return
	end
	memory.possessionSince = nil
	local target = field(x * side.dir, z, 1)
	if sweeping or shot then
		memory.setPoint = nil
		moveTo(actor, target, sweeping and actor.stamina > 0.2)
		if shot then
			local delta = target - actor.pos
			actor.intent = unit(delta)
				* math.clamp((delta.Magnitude - 0.09) / math.max(1.9, math.min(4, flight * 11)), 0, 1)
		end
	else
		local last = memory.setPoint
		if last and (target - last).Magnitude < 6 then
			target = last:Lerp(target, 0.64)
		end
		memory.setPoint = target
		local delta = target - actor.pos
		local distance = delta.Magnitude
		-- Brake before reaching the bisector rather than oscillating across it.
		local line = unit(delta)
		local braking = math.max(0, actor.vel:Dot(line)) ^ 2 / 176
		actor.intent = line
			* math.clamp((distance - keeperTune.SettleRadius - braking * 0.52) / keeperTune.ShuffleRange, 0, 1)
		actor.sprint = false
	end
end

function AI.new(seed)
	return setmetatable({
		random = Random.new(seed or 9107),
		memory = setmetatable({}, { __mode = "k" }),
		lastPass = {},
		support = {},
		passProbe = Ball.new(),
	}, AI)
end

function AI:faceKeeper(ctx, actor)
	if actor.keeperPlay then
		actor.lookAt = actor.keeperPlay.face
		return
	end
	local forward = Vector3.xAxis * ctx.attackDir(actor.side)
	local relative = flat(ctx.ball.pos - actor.pos)
	local depth = relative:Dot(forward)
	local side = math.clamp(relative.Z / math.max(3, depth), -1.35, 1.35)
	actor.lookAt = if relative.Magnitude < 0.55 or depth < -0.5
		then forward
		else unit(forward + Vector3.zAxis * side)
end

function AI:reactKeepers(ctx)
	local ball = ctx.ball
	if
		math.abs(ball.pos.X) < pitch.HalfLength - pitch.PenaltyDepth - 6
		or math.abs(ball.pos.Z) > pitch.PenaltyHalfWidth + 3
	then
		return
	end
	local goalSide = math.sign(ball.pos.X)
	local teamSide = if ctx.attackDir("H") == -goalSide then "H" else "A"
	local team = if teamSide == "H" then ctx.home else ctx.away
	local actor = team[1]
	local backpass = not ball.owner
		and ball.lastTouch
		and ball.lastTouch.side == teamSide
		and ball.contactKind == "pass"
		and ball.lastTouch.action ~= "header"
	if
		not actor
		or actor.sentOff
		or actor.keeperPlay
		or (actor.saveAt or 0) > ctx.time
		or backpass
		or (ball.owner and ball.owner.side == teamSide)
		or (actor == ball.blockedActor and ball.freeUntil > ctx.time)
		or flat(ball.pos - actor.pos).Magnitude > 23
	then
		return
	end
	local level = levels[teamSide == "H" and 2 or ctx.difficulty] or levels[2]
	local speed = ball.vel.Magnitude
	local reaction = level.reaction * (1.04 - actor.stats.reactions * 0.64)
	if speed > 30 and ctx.time - ball.touchTime < reaction then
		return
	end
	local facing = Goalkeeper.facing(actor, -goalSide)
	local across = Vector3.new(-facing.Z, 0, facing.X)
	local goalward = ball.vel.X * goalSide
	local claim = speed < 37 and ball.pos.Y > 0.85 and ball.vel.Y < 8
	local smother = ball.pos.Y < 0.95
		and (
			ball.owner ~= nil
			or (speed < 14 and nearestDistance(ball.pos, if teamSide == "H" then ctx.away else ctx.home) < 6)
		)
	if not smother and not claim and goalward <= keeperTune.GoalwardSpeed then
		return
	end
	if ball.owner and not smother then
		return
	end
	local lead = keeperTune.MinimumLead + (1 - level.keeperAccuracy) * 0.035
	local point, selectedTime, best = nil, nil, math.huge
	local modifier = 0.81 + level.keeperAccuracy * 0.19
	for index = 0, 9 do
		local time = lead + index * 0.021
		local sample = projectBall(ball, time)
		local approach = (sample - actor.pos):Dot(facing)
		local lateral = (sample - actor.pos):Dot(across)
		local targetDepth = if smother then 1.65 else 1.64
		local delay = if math.abs(lateral) > 2.7 then 0.15 elseif math.abs(lateral) > 1.5 then 0.105 else 0
		if time >= delay and Goalkeeper.plan(actor, sample, -goalSide, smother, modifier) then
			local cost = math.abs(approach - targetDepth) + time * 0.7
			if cost < best then
				point, selectedTime, best = sample, time, cost
			end
		end
	end
	if not point then
		return
	end
	local lateral = (point - actor.pos):Dot(across)
	local catch = smother or claim or (speed < 43 + actor.stats.keeping * 17 and math.abs(lateral) < 2.45)
	local wing = if math.abs(point.Z) > 0.45 then math.sign(point.Z) else math.sign(ball.vel.Z + 0.05)
	local parry = unit(Vector3.new(-goalSide * (if math.abs(point.Z) > 6 then 0.40 else 0.65), 0, wing))
	ctx.save(actor, catch, parry, point, selectedTime, smother, modifier)
end

local function updateTransition(self, ctx)
	local ball, time = ctx.ball, ctx.time
	if self.ballReset ~= ball.resetCount then
		self.ballReset = ball.resetCount
		self.controlSide, self.counterSide, self.controlAt = nil, nil, nil
	end
	local owner = ball.owner
	if not owner then
		return
	end
	if owner.side ~= self.controlSide then
		local recovered = self.controlAt and time - self.controlAt <= aiTune.CounterRecoveryWindow
		local depth = owner.pos.X * ctx.attackDir(owner.side)
		if recovered and not owner.keeper and depth < aiTune.CounterDepth then
			self.counterSide, self.counterUntil = owner.side, time + aiTune.CounterWindow
		else
			self.counterSide = nil
		end
		self.controlSide = owner.side
	end
	self.controlAt = time
end

function AI:think(ctx, _dt)
	local ball = ctx.ball
	updateTransition(self, ctx)
	for _, side in ipairs({
		createSide(ctx, "H", ctx.home, ctx.away, ctx.selected),
		createSide(ctx, "A", ctx.away, ctx.home, nil),
	}) do
		local level = levels[side.id == "H" and 2 or ctx.difficulty] or levels[2]
		side.lastPass = self.lastPass[side.id]
		side.counter = if self.counterSide == side.id
			then math.clamp((self.counterUntil - ctx.time) / aiTune.CounterWindow, 0, 1)
			else 0
		chooseRunners(ctx, side, level)
		local attacking = ball.owner and ball.owner.side == side.id
		local outlet, outletPoint
		if attacking then
			local previous = self.support[side.id]
			local retain = previous and previous.owner == ball.owner and previous.untilTime > ctx.time
			outlet, outletPoint = offerOutlet(side, ball.owner, level, if retain then previous.outlet else nil)
			side.runs = planRuns(side, ball.owner, outlet, level, if retain then previous.runs else nil)
			self.support[side.id] = {
				owner = ball.owner,
				outlet = outlet,
				runs = side.runs,
				untilTime = if retain then previous.untilTime else ctx.time + aiTune.SupportHold,
			}
		else
			self.support[side.id] = nil
		end
		local assignments = assignMarks(self, side, ball.owner, level)
		for _, actor in ipairs(side.team) do
			local memory = self.memory[actor]
			if not memory then
				memory = { nextAction = 0 }
				self.memory[actor] = memory
			end
			if ball.owner ~= actor then
				memory.possessionSince = nil
				if actor ~= side.selected then
					actor.protect = false
				end
			end
			local mark = assignments[actor]
			memory.mark = if mark then mark.rival else nil
			if actor ~= side.selected and active(actor) then
				if actor.keeper then
					keeper(self, ctx, side, actor, memory, level)
				elseif ball.owner == actor then
					carrier(self, ctx, side, actor, memory, level)
				else
					local target = shape(actor, side)
					local run = side.runs and side.runs[actor]
					local pressing = actor == side.first or (actor == side.second and side.doublePress)
					if actor == outlet then
						target = outletPoint
					elseif run then
						target = run.point
					elseif not attacking and pressing then
						target = if actor == side.first then side.firstTarget or side.chase else side.chase
						if actor == side.second then
							target = coverPass(side, ball.owner, target)
						elseif
							ball.owner
							and ball.owner.side ~= side.id
							and flat(ball.pos - actor.pos).Magnitude < math.min(
								level.tackle,
								Constants.Player.StandingBallReach + 0.6
							)
							and actor.face:Dot(unit(flat(ball.pos - actor.pos))) > 0.31
							and ctx.time >= memory.nextAction
						then
							memory.nextAction = ctx.time + level.decision + 0.17
							ctx.tackle(actor, false)
						end
					elseif mark then
						target = mark.point
					end
					if not run and (not pressing or attacking) then
						target = separation(actor, side.team, target)
					end
					if
						attacking
						and not defensiveRoles[actor.role]
						and target.X * side.dir > side.offsideLine - 1.8
					then
						target = field((side.offsideLine - 1.8) * side.dir, target.Z, 3)
					end
					local sprint = actor.stamina > level.sprint
						and (
							pressing
							or run ~= nil
							or (target - actor.pos).Magnitude > 23 + actor.stats.positioning * 5
						)
					moveTo(actor, target, sprint)
					local flight = ctx.reception
					if
						not ball.owner
						and actor == side.first
						and flight
						and ball.passFrom == flight.from
						and ball.lastTouch == flight.from
					then
						local delta = flat(target - actor.pos)
						if flight.side ~= side.id then
							-- Do not slow to a walk as a fast pass is about to cross the lane.
							actor.intent = unit(delta) * math.clamp((delta.Magnitude - 0.2) / 1.5, 0, 1)
							actor.sprint = sprint and delta.Magnitude > 2
							actor.lookAt = unit(flat(ball.pos - actor.pos))
						elseif flight.target == actor and flight.arrive then
							local urgency = math.clamp(
								(delta.Magnitude - 0.35) / math.max(1.6, (flight.arrive - ctx.time) * 12),
								0,
								1
							)
							actor.intent = unit(delta) * urgency
							actor.sprint = sprint and urgency > 0.86 and delta.Magnitude > 3
						end
					end
					if mark and (target - actor.pos).Magnitude < 8 then
						local toward = unit(flat(side.focus - actor.pos))
						if toward.Magnitude > 0 then
							actor.lookAt = toward
						end
					end
				end
			end
		end
	end
end

AI.aerialDelivery = aerialDelivery
AI.projectBall = projectBall
AI.travelTime = travelTime

return AI
