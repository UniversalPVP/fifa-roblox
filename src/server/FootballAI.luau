local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local pitch, ballTune, matchTune = Constants.Field, Constants.Ball, Constants.Match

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
	},
	{
		reaction = 0.21,
		decision = 0.34,
		accuracy = 0.075,
		reads = 0.88,
		tackle = 4.5,
		sprint = 0.46,
		keeperAccuracy = 0.89,
	},
	{
		reaction = 0.13,
		decision = 0.24,
		accuracy = 0.032,
		reads = 1.05,
		tackle = 4.9,
		sprint = 0.31,
		keeperAccuracy = 0.99,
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

local function laneClearance(from, to, opponents)
	local displacement = flat(to - from)
	local lengthSquared = displacement:Dot(displacement)
	local clearance = 15
	if lengthSquared < 1 then
		return 0
	end
	for _, opponent in ipairs(opponents) do
		if active(opponent) then
			local offset = flat(opponent.pos + opponent.vel * 0.18 - from)
			local fraction = offset:Dot(displacement) / lengthSquared
			if fraction > 0.08 and fraction < 1.08 then
				clearance = math.min(clearance, (offset - fraction * displacement).Magnitude)
			end
		end
	end
	return clearance
end

local function projectBall(ball, time)
	if ball.owner then
		return ball.owner.pos + ball.owner.vel * time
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
		passCall = id == "H" and (ctx.callUntil or 0) > ctx.time,
		marked = {},
	}
end

local function travelTime(actor, target: Vector3): number
	local offset = flat(target - actor.pos)
	local speed = (13.6 + actor.stats.speed * 7.8) * (0.78 + actor.stamina * 0.48)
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
	local effectivePress = side.tactic.press + side.press + side.temp * 8 + (side.pressCall and 22 or 0)
	local humanClosing = side.selected and flat(side.selected.pos - side.chase).Magnitude < 10
	side.doublePress = ball.owner
		and not possession
		and second < effectivePress
		and (side.pressCall or (side.tactic.press + side.press > 25 and not humanClosing))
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

local function pickPass(actor, side)
	local best
	for _, mate in ipairs(side.team) do
		if mate ~= actor and active(mate) then
			local delta = flat(mate.pos - actor.pos)
			local distance = delta.Magnitude
			if distance >= 7 and distance <= 72 then
				local advance = delta.X * side.dir
				local ahead = mate.pos.X * side.dir
				local open = nearestDistance(mate.pos, side.opponents)
				local lane = laneClearance(actor.pos, mate.pos + mate.vel * 0.22, side.opponents)
				local cross = math.abs(actor.pos.Z) > 31
					and actor.pos.X * side.dir > 62
					and math.abs(mate.pos.Z) < 27
					and ahead > 64
				local through = not cross
					and advance > 13
					and advance < 39
					and ahead < side.offsideLine - 6
					and mate.vel.X * side.dir > 5
					and lane > 4
				local score = math.clamp(advance, -35, 38) * 0.035 * side.tactic.support
				score += math.min(18, open) * 0.072 + math.min(11, lane) * 0.097
				score -= math.abs(distance - 25) * 0.034
				score += mate == side.selected and side.passCall and 1.9 or 0
				score += cross and 0.42 or through and 0.30 or 0
				if lane < 2.8 and not cross then
					score -= 1.15
				end
				if mate.keeper or (ahead > side.offsideLine + 0.5 and advance > 0) then
					score -= mate.keeper and 1.6 or 2.3
				end
				if not best or score > best.score then
					best = {
						player = mate,
						score = score,
						kind = cross and "cross" or through and "through" or distance > 51 and "lob" or "pass",
						distance = distance,
						advance = advance,
					}
				end
			end
		end
	end
	return best
end

local function shotUtility(actor, side)
	local keep = side.opponents[1]
	local distance = pitch.HalfLength - actor.pos.X * side.dir
	local farPost = if math.abs(keep.pos.Z) > 1.5
		then -math.sign(keep.pos.Z)
		elseif math.abs(actor.pos.Z) > 1.5 then -math.sign(actor.pos.Z)
		else (actor.foot == "G" and -1 or 1)
	local target = Vector3.new(side.dir * (pitch.HalfLength + 1), 0, farPost * 7.7)
	local lane = laneClearance(actor.pos, target, side.opponents)
	local score = 4.2 - distance * 0.050 - math.abs(actor.pos.Z) * 0.033
	score += (actor.stats.shooting - 0.65) * 1.8
	score += math.clamp((lane - 4) * 0.15, -0.75, 0.82)
	return score, target, distance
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

local function carrier(self, ctx, side, actor, memory, level)
	local pressure = nearestDistance(actor.pos, side.opponents)
	local depth = actor.pos.X * side.dir
	local lane = actor.pos.Z * 0.56
	local target = field(actor.pos.X + side.dir * 20, lane, 4)
	local blockerDistance = nearestDistance(target, side.opponents)
	if blockerDistance < 12 then
		local left = field(target.X, lane - 13, 3)
		local right = field(target.X, lane + 13, 3)
		target = nearestDistance(left, side.opponents) > nearestDistance(right, side.opponents) and left or right
	end
	moveTo(actor, target, actor.stamina > level.sprint and pressure > 4)
	if not memory.possessionSince then
		memory.possessionSince = ctx.time
	end
	local dwell = ctx.time - memory.possessionSince
	if dwell < level.reaction * (1.18 - actor.stats.reactions * 0.33) or ctx.time < memory.nextAction then
		return
	end
	memory.nextAction = ctx.time + level.decision * self.random:NextNumber(0.82, 1.22)
	local chance, shot, distance = shotUtility(actor, side)
	chance += math.max(0, side.temp) * 0.34 + (level.reads - 0.85) * 0.58
	local pass = pickPass(actor, side)
	local requested = pass and side.passCall and pass.player == side.selected
	local inRange = distance < 58 and math.abs(actor.pos.Z) < 33
	local cleanLook = distance < 25 and math.abs(actor.pos.Z) < 23
	local shotBetter = chance > math.max(1.48, (pass and pass.score or 0) * 0.86 + 0.08)
	if inRange and ((shotBetter and not requested) or cleanLook) then
		local accuracy = level.accuracy * (1.28 - actor.stats.shooting * 0.55)
		local direction = aim(actor.pos, shot, self.random, accuracy)
		ctx.kick(
			actor,
			distance < 24 and "finesse" or "shoot",
			math.clamp(0.46 + distance / 105, 0.55, 0.95),
			direction
		)
	elseif
		pass
		and (
			requested
			or (pressure < 8 and pass.score > 0.34)
			or (dwell > 0.45 and pass.advance > 7 and pass.score > 1.55)
			or (dwell > 1.8 and pass.score > 0.83)
		)
	then
		local targetPos = pass.player.pos + pass.player.vel * 0.29
		local accuracy = level.accuracy * (1.15 - actor.stats.passing * 0.65)
		local direction = aim(actor.pos, targetPos, self.random, accuracy)
		local power = math.clamp(0.31 + pass.distance / 103, 0.36, 0.93)
		ctx.kick(actor, pass.kind, power, direction, pass.player)
	elseif depth < -72 and pressure < 6.5 then
		ctx.kick(actor, "clear", 0.84, unit(Vector3.new(side.dir, 0, -actor.pos.Z * 0.013)))
	end
end

local function keeper(ctx, side, actor, memory, level)
	local ball = ctx.ball
	local goalX = -pitch.HalfLength * side.dir
	local depth = ball.pos.X * side.dir
	local keeperDepth = actor.pos.X * side.dir
	local incoming = ball.vel.X * side.dir < -4 and ball.owner == nil
	local trajectory = incoming and projectPlane(ball, goalX)
	local shot = trajectory
		and math.abs(trajectory.Z) < pitch.GoalHalfWidth + 3.6
		and trajectory.Y < pitch.GoalHeight + 2.5
	local z = math.clamp(ball.pos.Z * 0.22, -9.5, 9.5)
	local x = -pitch.HalfLength + math.clamp(7.5 + (depth + 57) * -0.10, 4, 17)
	local unguarded = not ball.owner or ball.owner.side ~= side.id
	local projected = projectBall(ball, 0.29 * level.reads)
	local sweeping = unguarded
		and (
			side.keepCall
			or (
				depth < -79
				and math.abs(ball.pos.Z) < 28
				and (not ball.owner or depth < -92)
				and ball.lastTouch ~= actor
			)
		)
	if shot then
		x = -pitch.HalfLength + 3.2
		local interception = projectPlane(ball, x * side.dir)
		z = math.clamp((interception or trajectory).Z * level.reads, -11.2, 11.2)
	elseif sweeping then
		x = math.clamp(projected.X * side.dir, -103, side.keepCall and -62 or -78) - 0.8
		z = math.clamp(projected.Z, -31, 31)
	end
	moveTo(actor, field(x * side.dir, z, 1), (shot or sweeping) and actor.stamina > 0.2)
	if ball.owner == actor then
		memory.possessionSince = memory.possessionSince or ctx.time
		if ctx.time - memory.possessionSince > 0.62 and ctx.time >= memory.nextAction then
			memory.nextAction = ctx.time + 0.45
			local pass = pickPass(actor, side)
			if pass and pass.distance < 41 and pass.score > 0.75 then
				ctx.kick(
					actor,
					"throw",
					0.33 + pass.distance / 105,
					unit(flat(pass.player.pos - actor.pos)),
					pass.player
				)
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
	if sweeping and ball.owner and gap < level.tackle and keeperDepth < -86 then
		memory.nextAction = ctx.time + 0.40
		ctx.tackle(actor, false)
	end
end

function AI.new(seed)
	return setmetatable({
		random = Random.new(seed or 9107),
		memory = setmetatable({}, { __mode = "k" }),
	}, AI)
end

function AI:reactKeepers(ctx)
	local ball = ctx.ball
	if ball.owner or ball.pos.Y > 4.65 or math.abs(ball.pos.X) < 70 then
		return
	end
	local goalSide = math.sign(ball.pos.X)
	local teamSide = if ctx.attackDir("H") == -goalSide then "H" else "A"
	local team = if teamSide == "H" then ctx.home else ctx.away
	local actor = team[1]
	if not actor or actor.sentOff or (ball.lastTouch and ball.lastTouch.side == teamSide) then
		return
	end
	local handling = actor.stats.keeping
	local gap = (ball.pos - actor.pos).Magnitude
	local reach = (if ball.pos.Y > 1.7 then matchTune.KeeperDiveReach else matchTune.KeeperSaveReach)
		+ handling * 0.7
	if teamSide == "A" then
		reach *= ({ 0.72, 0.88, 1 })[ctx.difficulty] or 0.88
	end
	if gap > reach then
		return
	end
	local shot = ball.vel.X * goalSide > 7 and math.abs(ball.pos.Z) < pitch.GoalHalfWidth + 4
	local movingCloser = (actor.pos - ball.pos):Dot(ball.vel) > 0
	if not shot and not movingCloser and gap > 2 then
		return
	end
	local catch = ball.vel.Magnitude < 46 + handling * 24 and ball.pos.Y < 3.25 and gap <= reach * 0.81
	local lateral = if ball.pos.Z > actor.pos.Z then 1 else -1
	ctx.save(actor, catch, unit(Vector3.new(-goalSide * 0.78, 0, lateral)))
end

function AI:think(ctx, _dt)
	local ball = ctx.ball
	for _, side in ipairs({
		createSide(ctx, "H", ctx.home, ctx.away, ctx.selected),
		createSide(ctx, "A", ctx.away, ctx.home, nil),
	}) do
		local level = levels[side.id == "H" and 2 or ctx.difficulty] or levels[2]
		chooseRunners(ctx, side, level)
		for _, actor in ipairs(side.team) do
			local memory = self.memory[actor]
			if not memory then
				memory = { nextAction = 0 }
				self.memory[actor] = memory
			end
			if ball.owner ~= actor then
				memory.possessionSince = nil
			end
			if actor ~= side.selected and active(actor) then
				if actor.keeper then
					keeper(ctx, side, actor, memory, level)
				elseif ball.owner == actor then
					carrier(self, ctx, side, actor, memory, level)
				else
					local target = shape(actor, ctx, side)
					local pressing = actor == side.first or (actor == side.second and side.doublePress)
					local attacking = ball.owner and ball.owner.side == side.id
					if attacking and actor == side.first then
						local support = ball.owner.pos
							+ Vector3.new(
								side.dir * (actor.stats.passing > 0.73 and 8 or -5),
								0,
								math.clamp(target.Z - ball.owner.pos.Z, -22, 22)
							)
						target = target:Lerp(support, 0.73)
					elseif attacking and actor == side.second and not defensiveRoles[actor.role] then
						local run = target.X * side.dir
							+ (wideRoles[actor.role] and 15 or 10) * side.tactic.support
						target = field(math.min(run, side.offsideLine - 3) * side.dir, target.Z, 3)
					elseif not attacking and pressing then
						target = side.chase
						if actor == side.second then
							local flank = actor.pos.Z >= target.Z and 1 or -1
							target = field(target.X - side.dir * 6, target.Z + flank * 9, 2)
						end
						if
							ball.owner
							and flat(ball.owner.pos - actor.pos).Magnitude < level.tackle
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
					local sprint = actor.stamina > level.sprint
						and (pressing or (target - actor.pos).Magnitude > 23 + actor.stats.positioning * 5)
					moveTo(actor, target, sprint)
				end
			end
		end
	end
end

return AI
