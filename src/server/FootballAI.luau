local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local pitch, ballTune, matchTune = Constants.Field, Constants.Ball, Constants.Match
local aiTune, keeperTune = Constants.AI, Constants.Keeper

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
		local bouncing = math.min(remainder, math.max(0, bounceVelocity * 2 / gravity))
		local rolled = remainder - bouncing
		local afterImpact = airRetention * (if bounceVelocity > 0.52 then ballTune.PitchImpactGrip else 1)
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

local function shape(actor, match, side)
	local ball = match.ball
	local attacking = ball.owner and ball.owner.side == side.id
	local depth = ball.pos.X * side.dir
	local tempo = side.temp
	local nativeX = actor.base.X * side.dir
	local travel = math.clamp(depth * (attacking and 0.33 or 0.46), -34, 33)
	local x = nativeX + travel + (attacking and 12 or -4) + side.tactic.height + side.height + tempo * 7
	local z = actor.base.Z * (side.tactic.width + side.width)
		+ math.clamp(ball.pos.Z * (attacking and 0.16 or 0.24), -13, 13)
	if attacking and wideRoles[actor.role] and actor.base.Z * ball.pos.Z < 0 then
		z += math.sign(actor.base.Z) * math.min(13, math.abs(ball.pos.Z) * 0.34)
	end
	if attacking and actor.instruction == "Stay" then
		x = math.min(x, nativeX + math.max(0, travel) * 0.55 + 3, depth - 13)
	elseif attacking and actor.instruction == "Run" then
		x += defensiveRoles[actor.role] and 7 or 13
	elseif not attacking and actor.instruction == "Run" and not defensiveRoles[actor.role] then
		x += 7
	end
	if defensiveRoles[actor.role] and actor.instruction ~= "Run" then
		x = math.min(x, depth + (attacking and -15 or -10))
		x = math.max(x, -91)
	elseif attacking then
		x = math.min(x, side.offsideLine - 3.5)
	end
	return field(x * side.dir, z, 4)
end

local function markingTarget(actor, target, match, side)
	if match.ball.owner and match.ball.owner.side == side.id then
		return target
	end
	local explicit = actor.instruction == "Mark"
	local reach = if explicit then 34 else 22
	local best, priority = nil, 0
	for _, rival in ipairs(side.opponents) do
		local gap = flat(target - rival.pos).Magnitude
		local ownDepth = rival.pos.X * side.dir
		if
			not rival.keeper
			and active(rival)
			and not side.marked[rival]
			and rival ~= match.ball.owner
			and gap < reach
			and ownDepth < 14
		then
			local threat = reach + 4 - gap - math.max(ownDepth + 30, 0) * 0.22
			threat -= math.abs(rival.pos.Z - match.ball.pos.Z) * 0.095
			threat += math.max(0, -rival.vel.X * side.dir) * 0.17
			if threat > priority then
				best, priority = rival, threat
			end
		end
	end
	if best then
		side.marked[best] = true
		local goal = Vector3.new(-pitch.HalfLength * side.dir, 0, 0)
		local covering = best.pos + best.vel * 0.18 + unit(flat(goal - best.pos)) * (explicit and 3.2 or 5.7)
		return target:Lerp(covering, math.clamp(priority / (reach + 4), 0.16, explicit and 0.81 or 0.56))
	end
	return target
end

local function createSide(ctx, id, team, opponents, selected)
	local dir = ctx.attackDir and ctx.attackDir(id) or (id == "H" and 1 or -1)
	local score = ctx.score
	local differential = id == "H" and score[1] - score[2] or score[2] - score[1]
	local urgency = math.clamp((ctx.clock - 2700) / 2300, 0, 1)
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
		temp = math.clamp(-differential, -1, 1) * urgency,
		offsideLine = math.max(0, second, ctx.ball.pos.X * dir),
		pressCall = id == "H" and (ctx.pressUntil or 0) > ctx.time,
		keepCall = id == "H" and (ctx.keeperUntil or 0) > ctx.time,
		passCall = id == "H" and not ctx.playerCareerActor and (ctx.callUntil or 0) > ctx.time,
		request = if id == "H"
				and ctx.careerRequest
				and ctx.careerRequest.untilTime > ctx.time
			then ctx.careerRequest
			else nil,
		careerPlayer = if id == "H" then ctx.playerCareerActor else nil,
		marked = {},
		time = ctx.time,
	}
end

local function travelTime(actor, target: Vector3): number
	local offset = flat(target - actor.pos)
	local speed = (13.6 + actor.stats.speed * 7.8) * (actor.matchPace or 1) * (0.78 + actor.stamina * 0.48)
	local aligned = actor.vel:Dot(unit(offset))
	local turn = math.max(0, 5 - aligned) * (0.008 + 0.009 * (1 - actor.stats.agility))
	return math.max(0, offset.Magnitude - ballTune.ControlRadius) / speed + turn
end

local function chooseRunners(ctx, side, level)
	local ball = ctx.ball
	local possession = ball.owner and ball.owner.side == side.id
	local first, second = math.huge, math.huge
	local sample = projectBall(ball, ball.owner and 0.23 or 0.28 * level.reads)
	side.chase = field(sample.X, sample.Z, 0.8)
	local lead = not ball.owner and ball.vel.Magnitude > 10
	local candidates = table.create(5)
	local reception = ctx.reception
	local intended = if lead
			and reception
			and reception.side == side.id
			and reception.untilTime > ctx.time
		then reception.target
		else nil
	if lead then
		for i = 1, 5 do
			local horizon = i * (0.10 + level.reads * 0.10)
			local point = projectBall(ball, horizon)
			if
				point.Y <= ballTune.ControlHeight
				and math.abs(point.X) < pitch.HalfLength
				and math.abs(point.Z) < pitch.HalfWidth
			then
				table.insert(candidates, { time = horizon, point = flat(point) })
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
			if lead then
				local bestCatch = math.huge
				for _, candidate in candidates do
					local time = travelTime(actor, candidate.point)
					local delay = level.reaction * (1 - actor.stats.reactions * 0.46)
					local late = math.max(0, time + delay - candidate.time)
					local score = candidate.time * 0.65 + late * 2.8
					if score < bestCatch then
						bestCatch, pursuit = score, candidate.point
					end
				end
				if bestCatch < math.huge then
					ranking = bestCatch * 20 + (1 - energy) * 7
					if actor == intended then
						ranking -= 12 + level.forwardPlay * 4
					end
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
end

local function pickPass(actor, side, level, ball, pressure)
	local best
	local carrierDepth = actor.pos.X * side.dir
	local request = side.request
	for _, mate in ipairs(side.team) do
		if mate ~= actor and active(mate) then
			local delta = flat(mate.pos - actor.pos)
			local distance = delta.Magnitude
			local ahead = mate.pos.X * side.dir
			local switch = math.abs(delta.Z) >= aiTune.SwitchWidth
				and math.abs(actor.pos.Z) > 15
				and actor.pos.Z * mate.pos.Z < 0
				and ahead > carrierDepth - 18
			if
				distance >= 5.5
				and distance <= (if switch then aiTune.SwitchDistance else 64)
				and ahead <= side.offsideLine + 0.35
			then
				local advance = delta.X * side.dir
				local arrival = math.clamp(distance / 61, 0.23, 0.72)
				local target = mate.pos + mate.vel * (arrival * 0.71)
				local cross = math.abs(actor.pos.Z) > 25
					and carrierDepth > 58
					and math.abs(target.Z) < 22
					and target.X * side.dir > pitch.HalfLength - pitch.PenaltyDepth - 4
					and distance > 22
				local through = not cross
					and advance > 7.5
					and advance < 45
					and mate.vel.X * side.dir > 3.8
					and level.forwardPlay >= 1
				if through then
					target += Vector3.xAxis * side.dir * (2.4 + 2 * level.reads)
				end
				target = field(target.X, target.Z, 3.2)
				local open = nearestDistance(target, side.opponents)
				local lane = laneClearance(ball.pos, target, side.opponents, false, arrival)
				local kind = if cross
					then "cross"
					elseif through and lane > 3.35 then "through"
					elseif switch or distance > 49 then "lob"
					else "pass"
				local score = math.clamp(advance, -31, 39) * 0.050 * level.forwardPlay * side.tactic.support
				score += math.min(14, open) * 0.105 + math.min(12, lane) * 0.14 - math.abs(distance - 22) * 0.036
				if advance > 4 and ahead > pitch.HalfLength - pitch.PenaltyDepth and math.abs(target.Z) < 19 then
					score += 1.4 * level.patience
				end
				if mate == side.selected and side.passCall then
					score += 1.9
				end
				local requested = request ~= nil
					and mate == side.careerPlayer
					and request.kind == kind
					and open > 2.8
					and (kind == "cross" or lane > 2.9)
				if requested then
					score += 2.4
				end
				if lane < 3.25 and kind ~= "cross" and not switch then
					score -= (3.25 - lane) * 0.72
				end
				if kind == "cross" then
					score += 0.82
				elseif kind == "through" then
					score += 0.58
				elseif switch then
					score += math.clamp((open - 6) * 0.18, -0.75, 1.5)
					score += if pressure < 9 then 1.1 else 0
				end
				if mate.keeper then
					score -= 2.05
				end
				if pressure < 7 and distance < 20 and lane > 3.7 then
					score += 0.37
				end
				local previous = side.lastPass
				if
					previous
					and previous.from == mate
					and previous.target == actor
					and side.time - previous.time < 2
				then
					score -= 0.9
				end
				if not best or score > best.score then
					best = {
						player = mate,
						point = target,
						score = score,
						kind = kind,
						lane = lane,
						distance = distance,
						advance = advance,
						switch = switch,
						requested = requested,
					}
				end
			end
		end
	end
	return best
end

local function shotUtility(actor, side, ball)
	local keep = side.opponents[1]
	local base = 4.25 + (actor.stats.shooting - 0.65) * 1.8
	local best, target, clear = -math.huge, nil, 0
	for _, z in { -8, -4.1, 0, 4.1, 8 } do
		local aimPoint = Vector3.new(side.dir * (pitch.HalfLength + 0.8), 0, z)
		local lane = laneClearance(ball.pos, aimPoint, side.opponents, true)
		local projectedKeeper = keep.pos.Z + keep.vel.Z * 0.21
		local gap = if active(keep) then math.min(math.abs(z - projectedKeeper), 13) else 13
		local distance = flat(aimPoint - ball.pos).Magnitude
		local chance = base - distance * 0.056 - math.abs(ball.pos.Z) * 0.043
		chance += math.clamp((lane - 4) * 0.20, -1.15, 0.64) + gap * 0.063
		chance -= math.abs(z) * 0.024
		if chance > best then
			best, target, clear = chance, aimPoint, lane
		end
	end
	return best, target, clear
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
	local advance = if pressure < 7 then 8 else 13 + level.forwardPlay * 3
	local best, bestLane, score = actor.pos, 0, -math.huge
	for _, shift in { 0, -13, 13 } do
		local width = if depth > 62 then actor.pos.Z * 0.82 else actor.pos.Z * 0.97
		local point = field(actor.pos.X + side.dir * advance, width + shift, 3.2)
		local lane = laneClearance(actor.pos, point, side.opponents)
		local room = nearestDistance(point, side.opponents)
		local alignment = unit(flat(point - actor.pos)):Dot(actor.face)
		local value = math.min(lane, 10) + math.min(room, 15) * 0.54 + alignment * 1.9 - math.abs(shift) * 0.08
		if depth > pitch.HalfLength - pitch.PenaltyDepth - 14 then
			value -= math.abs(point.Z) * level.patience * 0.075
		end
		if value > score then
			best, bestLane, score = point, lane, value
		end
	end
	return best, bestLane
end

local function releasePass(self, ctx, side, actor, level, pass)
	local ball = ctx.ball
	local arrival = if pass.kind == "through" then 23 else 17 + level.reads * 2
	local power = if pass.kind == "pass" or pass.kind == "through"
		then ball:groundPassCharge(actor, pass.kind, pass.point, arrival)
		else math.clamp(0.13 + pass.distance / 83, 0.34, 0.83)
	local accuracy = level.accuracy * 0.48 * (1.13 - actor.stats.passing * 0.63)
	local direction = aim(ball.pos, pass.point, self.random, accuracy)
	if ctx.kick(actor, pass.kind, power, direction, pass.player, nil, nil, pass.point) then
		self.lastPass[side.id] = { from = actor, target = pass.player, time = ctx.time }
		if pass.requested then
			ctx.careerRequest = nil
		end
	end
end

local function carrier(self, ctx, side, actor, memory, level)
	local pressure = nearestDistance(actor.pos, side.opponents)
	local depth = actor.pos.X * side.dir
	actor.protect = pressure < level.shield
	local carryPoint, carryClearance = carryLane(actor, side, pressure, level)
	moveTo(actor, carryPoint, not actor.protect and actor.stamina > level.sprint)
	if not memory.possessionSince then
		memory.possessionSince = ctx.time
		memory.nextAction = math.min(memory.nextAction, ctx.time + level.release)
	end
	local dwell = ctx.time - memory.possessionSince
	if dwell + 0.001 < level.release * (if pressure < 7 then 0.67 else 1) or ctx.time < memory.nextAction then
		return
	end
	memory.nextAction = ctx.time + level.decision
	local distance = pitch.HalfLength - depth
	local pass = pickPass(actor, side, level, ctx.ball, pressure)
	local requested = pass and (pass.requested or side.passCall and pass.player == side.selected)
	local shootingRequest = side.request and side.request.kind == "shoot"
	local canAdvance = pressure > 7.5 and carryClearance > 4.5
	local attackSpace = (canAdvance and level.patience or 0) * math.clamp((distance - 25) / 9, 0, 2.2)
	if distance < level.shotRange and math.abs(actor.pos.Z) < 29 then
		local chance, target, clear = shotUtility(actor, side, ctx.ball)
		chance += math.max(0, side.temp) * 0.28
		local clearLook = distance < 28 and math.abs(actor.pos.Z) < 18 and clear > 3.1
		local shotBetter = chance - attackSpace > math.max(level.shotThreshold, (pass and pass.score or 0) * 0.62)
		local requestedShot = shootingRequest and chance > level.shotThreshold - 0.32 and clear > 2.5
		if clearLook or requestedShot or (shotBetter and not requested) then
			local accuracy = level.accuracy * (1.13 - actor.stats.shooting * 0.58)
			local direction = aim(ctx.ball.pos, target, self.random, accuracy)
			local kind = if distance < 24
					and math.abs(actor.pos.Z) > 8
					and pressure > 6
				then "finesse"
				else "shoot"
			if
				ctx.kick(actor, kind, math.clamp(0.43 + distance / 85, 0.54, 0.93), direction) and shootingRequest
			then
				ctx.careerRequest = nil
			end
			return
		end
	end
	if
		pass
		and (
			requested
			or (pressure < 8.3 and pass.score > 0.52)
			or (pass.advance > 4.5 and pass.score > 1.40 and pass.lane > 3.5)
			or (pass.kind == "cross" and pass.score > 1.45)
			or (pass.switch and dwell > 0.5 and pass.score > 1.65)
			or (dwell > 1.15 and pass.score > 1.13 + attackSpace and pass.lane > 3.2)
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
		local x = math.min(depth + (if depth < 57 then 10 else -5) * level.forwardPlay, side.offsideLine - 3.2)
		local z = owner.pos.Z + wing * (12 + 3 * level.forwardPlay)
		local point = field(side.dir * x, z, 5)
		local clearance = laneClearance(owner.pos, point, side.opponents)
		local value = math.min(clearance, 13) * 0.9
			+ math.min(nearestDistance(point, side.opponents), 12) * 0.5
			- (point - actor.pos).Magnitude * 0.49
			- (if defensiveRoles[actor.role] then 4.2 else 0)
			+ (if actor == retained then 2.5 else 0)
		if value > best then
			closest, spot, best = actor, point, value
		end
	end
	return closest, spot
end

local function offerRun(side, owner, outlet, level, retained)
	local depth = owner.pos.X * side.dir
	if depth < (if level.forwardPlay < 1 then 19 else -38) then
		return nil, nil
	end
	local runner, destination, best = nil, nil, -math.huge
	local ceiling = math.min(side.offsideLine - 3.1, pitch.HalfLength - 7, depth + 42)
	if ceiling - depth < 5 then
		return nil, nil
	end
	for _, actor in side.team do
		if
			actor == owner
			or actor == outlet
			or actor == side.selected
			or actor.keeper
			or not active(actor)
			or actor.instruction == "Stay"
			or (defensiveRoles[actor.role] and actor.instruction ~= "Run")
		then
			continue
		end
		local runnerDepth = actor.pos.X * side.dir
		local start = math.min(ceiling, math.max(depth + level.run, runnerDepth + 6 + 4 * level.reads))
		if start < runnerDepth + 1 and actor ~= retained then
			continue
		end
		local flank = if actor.base.Z < 0 then -1 else 1
		local width = if depth > 61 then 15 elseif wideRoles[actor.role] then 39 else 20
		if math.abs(owner.pos.Z) > 24 and depth > 57 then
			width = if owner.pos.Z * flank > 0 then 8 else 16
		end
		local point = field(start * side.dir, flank * width, 5)
		local clear = laneClearance(owner.pos, point, side.opponents)
		local value = math.min(clear, 13) * 0.67
			+ math.min(nearestDistance(point, side.opponents), 16) * 0.48
			- (point - actor.pos).Magnitude * 0.18
			+ (if actor.role == "BU" then 3.6 else 0)
			+ (if actor.instruction == "Run" then 6 else 0)
			+ (if actor == retained then 3.2 else 0)
		if value > best then
			runner, destination, best = actor, point, value
		end
	end
	return runner, destination
end

local function keeper(ctx, side, actor, memory, level)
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
	local stepOut = math.clamp(depthFromLine * 0.13 + 1.3, keeperTune.ReadyDepth, keeperTune.MaximumDepth)
	local x = -pitch.HalfLength + stepOut
	local z = math.clamp(ball.pos.Z * stepOut / math.max(stepOut + 2, depthFromLine), -10.3, 10.3)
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
	local closeCarrier = ball.owner and claimArea and depthFromLine < 15 and math.abs(ball.pos.Z) < 15
	local sweeping = unguarded and ball.lastTouch ~= actor and (side.keepCall or loose or closeCarrier)
	if shot then
		x = -pitch.HalfLength + (if flight < 0.48 then 3.8 else stepOut)
		local interception = projectPlane(ball, x * side.dir)
		z = math.clamp(z + ((interception or trajectory).Z - z) * level.keeperAccuracy, -11.1, 11.1)
	elseif sweeping then
		x = math.clamp(
			projected.X * side.dir - 0.8,
			-pitch.HalfLength + 1.4,
			-pitch.HalfLength + pitch.PenaltyDepth - 1
		)
		z = math.clamp(projected.Z, -33, 33)
	end
	moveTo(actor, field(x * side.dir, z, 1), (shot or sweeping) and actor.stamina > 0.2)
	if ball.owner == actor then
		memory.possessionSince = memory.possessionSince or ctx.time
		if ctx.time - memory.possessionSince > 0.62 and ctx.time >= memory.nextAction then
			memory.nextAction = ctx.time + 0.45
			local pass = pickPass(actor, side, level, ball, nearestDistance(actor.pos, side.opponents))
			if pass and pass.distance < 41 and pass.score > 0.75 then
				local kind = if pass.distance < 30
						and pass.lane > 4
						and ball.catchUntil <= ctx.time
					then "pass"
					else "throw"
				local power = if kind == "pass"
					then ball:groundPassCharge(actor, kind, pass.point, 18)
					else 0.25 + pass.distance / 111
				local kicked = ctx.kick(
					actor,
					kind,
					power,
					unit(flat(pass.point - ball.pos)),
					pass.player,
					nil,
					nil,
					pass.point
				)
				if kicked and pass.requested and pass.kind == "pass" then
					ctx.careerRequest = nil
				end
			else
				ctx.kick(actor, "clear", 0.81, unit(Vector3.new(side.dir, 0, -actor.pos.Z * 0.021)))
			end
		end
		return
	end
	memory.possessionSince = nil
	if not unguarded or ctx.time < memory.nextAction then
		return
	end
	local gap = flat(ball.pos - actor.pos).Magnitude
	if
		not shot
		and sweeping
		and ball.owner
		and gap < 2.3 + level.reads * 0.4
		and actor.pos.X * side.dir < -pitch.HalfLength + 20
		and actor.face:Dot(unit(flat(ball.pos - actor.pos))) > 0.3
	then
		memory.nextAction = ctx.time + 0.40
		ctx.tackle(actor, false)
	end
end

function AI.new(seed)
	return setmetatable({
		random = Random.new(seed or 9107),
		memory = setmetatable({}, { __mode = "k" }),
		lastPass = {},
		support = {},
	}, AI)
end

function AI:faceKeeper(ctx, actor)
	local forward = Vector3.xAxis * ctx.attackDir(actor.side)
	local relative = flat(ctx.ball.pos - actor.pos)
	local view = unit(relative)
	if view:Dot(forward) < 0.22 or relative.Magnitude < 0.55 then
		view = unit(view + forward * 1.32)
	end
	actor.lookAt = view
end

function AI:reactKeepers(ctx)
	local ball = ctx.ball
	if
		ball.owner
		or ball.pos.Y > keeperTune.MaximumBallHeight
		or math.abs(ball.pos.X) < pitch.HalfLength - pitch.PenaltyDepth
		or math.abs(ball.pos.Z) > pitch.PenaltyHalfWidth
	then
		return
	end
	local goalSide = math.sign(ball.pos.X)
	local teamSide = if ctx.attackDir("H") == -goalSide then "H" else "A"
	local team = if teamSide == "H" then ctx.home else ctx.away
	local actor = team[1]
	local backpass = ball.lastTouch
		and ball.lastTouch.side == teamSide
		and ball.contactKind == "pass"
		and ball.lastTouch.action ~= "header"
	if not actor or actor.sentOff or (actor.saveAt or 0) > ctx.time or backpass then
		return
	end
	local level = levels[teamSide == "H" and 2 or ctx.difficulty] or levels[2]
	local handling = actor.stats.keeping
	local offset = ball.pos - actor.pos
	local gap = offset.Magnitude
	local reach = (if ball.pos.Y > 1.7 then matchTune.KeeperDiveReach else matchTune.KeeperSaveReach)
		+ handling * 0.7
	reach *= level.keeperAccuracy
	if gap > reach then
		return
	end
	local speed = ball.vel.Magnitude
	local shot = ball.vel.X * goalSide > keeperTune.GoalwardSpeed
		and math.abs(ball.pos.Z) < pitch.GoalHalfWidth + 5.2
	local reaction = level.reaction * (1.04 - actor.stats.reactions * 0.64)
	if speed > 30 and ctx.time - ball.touchTime < reaction then
		return
	end
	local movingCloser = (actor.pos - ball.pos):Dot(ball.vel) > 0
	if not shot and not movingCloser and gap > 1.95 then
		return
	end
	local contactHeight = ball.pos.Y
	local facing = if actor.face.X * -goalSide > 0.15 then actor.face else Vector3.xAxis * -goalSide
	local lateral = offset:Dot(Vector3.new(-facing.Z, 0, facing.X))
	local catch = speed < 40 + handling * 22
		and contactHeight < 3.9
		and math.abs(lateral) < 2.0 + handling * 0.44
		and gap <= reach * 0.91
	local direction = math.sign(ball.pos.Z - actor.pos.Z)
	if direction == 0 then
		direction = if ball.vel.Z < 0 then -1 else 1
	end
	ctx.save(actor, catch, unit(Vector3.new(-goalSide * 0.82, 0, direction)))
end

function AI:think(ctx, _dt)
	local ball = ctx.ball
	for _, side in ipairs({
		createSide(ctx, "H", ctx.home, ctx.away, ctx.selected),
		createSide(ctx, "A", ctx.away, ctx.home, nil),
	}) do
		local level = levels[side.id == "H" and 2 or ctx.difficulty] or levels[2]
		side.lastPass = self.lastPass[side.id]
		chooseRunners(ctx, side, level)
		local attacking = ball.owner and ball.owner.side == side.id
		local outlet, outletPoint, runner, runPoint
		if attacking then
			local previous = self.support[side.id]
			local retain = previous and previous.owner == ball.owner and previous.untilTime > ctx.time
			outlet, outletPoint = offerOutlet(side, ball.owner, level, if retain then previous.outlet else nil)
			runner, runPoint = offerRun(side, ball.owner, outlet, level, if retain then previous.runner else nil)
			if not retain or outlet ~= previous.outlet or runner ~= previous.runner then
				self.support[side.id] = {
					owner = ball.owner,
					outlet = outlet,
					runner = runner,
					untilTime = ctx.time + aiTune.SupportHold,
				}
			end
		else
			self.support[side.id] = nil
		end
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
			if actor ~= side.selected and active(actor) then
				if actor.keeper then
					keeper(ctx, side, actor, memory, level)
				elseif ball.owner == actor then
					carrier(self, ctx, side, actor, memory, level)
				else
					local target = shape(actor, ctx, side)
					local pressing = actor == side.first or (actor == side.second and side.doublePress)
					if actor == outlet then
						target = outletPoint
					elseif actor == runner then
						target = runPoint
					elseif not attacking and pressing then
						target = if actor == side.first then side.firstTarget or side.chase else side.chase
						if actor == side.second then
							local flank = actor.pos.Z >= target.Z and 1 or -1
							target = field(target.X - side.dir * 6, target.Z + flank * 9, 2)
						end
						if
							ball.owner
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
					elseif not attacking and (defensiveRoles[actor.role] or actor.instruction == "Mark") then
						target = markingTarget(actor, target, ctx, side)
					end
					if not pressing or attacking then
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
							or actor == runner
							or (target - actor.pos).Magnitude > 23 + actor.stats.positioning * 5
						)
					moveTo(actor, target, sprint)
				end
			end
		end
	end
end

return AI
