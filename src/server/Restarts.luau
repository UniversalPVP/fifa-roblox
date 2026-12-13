local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)
local Penalty = require(script.Parent.Penalty)

local Field, Tune, Prep = Constants.Field, Constants.Match, Constants.RestartPreparation
local FreeKick = Constants.SetPiece.FreeKick
local BallRadius = Constants.Ball.Radius
local Restarts = {}

local supported = { Corner = true, Touch = true, GoalKick = true, FreeKick = true, Offside = true }

Restarts.Phases = table.freeze({
	Kickoff = "Kickoff",
	GoalKick = "GoalKick",
	Touch = "ThrowIn",
	Corner = "Corner",
	FreeKick = "FreeKick",
	Offside = "FreeKick",
	Penalty = "Penalty",
})

local kicks = {
	Kickoff = { pass = true, through = true, clear = true },
	GoalKick = { pass = true, through = true, cross = true, clear = true },
	Touch = { pass = true, through = true, cross = true, clear = true, throw = true },
	Corner = { pass = true, through = true, cross = true, shoot = true, finesse = true, lob = true, clear = true },
	FreeKick = {
		pass = true,
		through = true,
		cross = true,
		shoot = true,
		finesse = true,
		lob = true,
		clear = true,
	},
	Offside = { pass = true, through = true, cross = true, clear = true },
	Penalty = { shoot = true, finesse = true, lob = true },
}

local perimeter = {
	Vector3.xAxis,
	-Vector3.xAxis,
	Vector3.zAxis,
	-Vector3.zAxis,
	Vector3.new(1, 0, 1).Unit,
	Vector3.new(1, 0, -1).Unit,
	Vector3.new(-1, 0, 1).Unit,
	Vector3.new(-1, 0, -1).Unit,
}

local function fieldPoint(point: Vector3)
	return Math.point(
		math.clamp(point.X, -Field.HalfLength + 0.3, Field.HalfLength - 0.3),
		math.clamp(point.Z, -Field.HalfWidth + 0.3, Field.HalfWidth - 0.3)
	)
end

local function restartFacing(kind, point, attack)
	local forward = Vector3.xAxis * attack
	local inward = -Vector3.zAxis * math.sign(point.Z)
	if kind == "FreeKick" then
		return Math.unit(Math.point(Field.HalfLength * attack, 0) - point, forward)
	end
	return if kind == "Touch" or kind == "Corner"
		then Math.unit(forward * (if kind == "Corner" then -0.22 else 0.35) + inward * 0.92)
		else forward
end

local function takerSpot(kind, point, direction, prepared, actor)
	if kind == "FreeKick" and prepared then
		local side = if actor.foot == "G" or actor.foot == "Left" then -1 else 1
		local lateral = Math.point(-direction.Z, direction.X)
		return fieldPoint(point - direction * FreeKick.RunStart + lateral * FreeKick.RunWidth * side)
	end
	return point - direction * (if kind == "Touch" then (if prepared then 0.84 else 1.05) else 1.15)
end

function Restarts.recoveryTarget(restart, previousBall: Vector3): Vector3
	local recoverable = restart.kind == "Touch" or restart.kind == "Corner"
	local ball = Math.planar(previousBall)
	return if recoverable and (ball - restart.point).Magnitude <= Prep.RecoveryRange then ball else restart.point
end

local cornerAttack = { { 94, 8 }, { 93, -13 }, { 84, -3 }, { 101, 19 }, { 73, 4 } }
local cornerDefense = { { 98, 13 }, { 97, -14 }, { 92, 3 }, { 87, -5 }, { 80, 14 } }

local function placeSupport(match, restart, attack)
	local kind, point, taker = restart.kind, restart.point, restart.taker
	local targets = {}
	local defenders = if restart.side == "H" then "A" else "H"
	local defendingKeeper = match:team(defenders)[1]
	local function assign(side, position)
		local best, distance = nil, math.huge
		for _, actor in match:team(side) do
			if actor ~= taker and not actor.sentOff and not actor.keeper and not targets[actor] then
				local delta = actor.pos - position
				local gap = delta:Dot(delta)
				if gap < distance then
					best, distance = actor, gap
				end
			end
		end
		if best then
			targets[best] = fieldPoint(position)
		end
		return best
	end
	if kind == "Kickoff" then
		-- Leave an outlet behind the spot within a short, uncharged pass.
		assign(restart.side, Math.point(-attack * Tune.KickoffSupportDepth, -attack * Tune.KickoffSupportWidth))
	elseif kind == "Corner" then
		local lateral = math.sign(point.Z)
		for _, slot in cornerAttack do
			assign(restart.side, Math.point(attack * slot[1], lateral * slot[2]))
		end
		for _, slot in cornerDefense do
			assign(defenders, Math.point(attack * slot[1], lateral * slot[2]))
		end
		if defendingKeeper and not defendingKeeper.sentOff then
			targets[defendingKeeper] = Math.point(attack * (Field.HalfLength - 5.2), lateral * 3.4)
		end
	elseif kind == "Touch" then
		local forward, inward = Vector3.xAxis * attack, -Vector3.zAxis * math.sign(point.Z)
		assign(restart.side, point + forward * 5 + inward * 6.5)
		assign(restart.side, point - forward * 6 + inward * 9)
		assign(restart.side, point + forward * 12 + inward * 12.5)
	elseif kind == "GoalKick" then
		assign(restart.side, Math.point(-attack * (Field.HalfLength - 23), -22))
		assign(restart.side, Math.point(-attack * (Field.HalfLength - 24), 24))
	elseif kind == "FreeKick" then
		local goal = Math.point(Field.HalfLength * attack, 0)
		local directDistance = (goal - point).Magnitude
		local near = if point.Z < 0 then -1 else 1
		local blockedPost = goal + Vector3.zAxis * (near * Field.GoalHalfWidth * 0.60)
		local towardGoal = Math.unit(blockedPost - point, Vector3.xAxis * attack)
		restart.freeKickDistance = directDistance
		restart.wall = {}
		if directDistance > FreeKick.WallRange or towardGoal.X * attack < 0.34 then
			return targets
		end
		local across = Math.point(towardGoal.Z, -towardGoal.X)
		local distance = Field.CenterCircleRadius + FreeKick.WallBuffer
		local frontal = towardGoal.X * attack
		local count = if directDistance < 37 and frontal > 0.85
			then 5
			elseif directDistance < 47 and frontal > 0.74 then 4
			elseif directDistance < 55 and frontal > 0.57 then 3
			else 2
		for i = 1, count do
			local angle = (i - (count + 1) / 2) * FreeKick.WallGap / distance
			local line = towardGoal * math.cos(angle) + across * math.sin(angle)
			local spot = point + line * distance
			if
				(goal - point):Dot(line) > distance + 1
				and math.abs(spot.X) < Field.HalfLength - 1
				and math.abs(spot.Z) < Field.HalfWidth - 1
			then
				local blocker = assign(defenders, spot)
				if blocker then
					table.insert(restart.wall, blocker)
				end
			end
		end
		assign(restart.side, Math.point(attack * (Field.HalfLength - 11.5), near * 10.5))
		assign(restart.side, Math.point(attack * (Field.HalfLength - 18), -near * 12))
		assign(defenders, Math.point(attack * (Field.HalfLength - 7.5), -near * 10))
		if defendingKeeper and not defendingKeeper.sentOff then
			local keeperDepth = math.clamp(directDistance * 0.082, 2.5, 5.3)
			local keeperWidth = if #restart.wall >= 2 then math.clamp(#restart.wall * 0.66, 1.5, 3.5) else 0
			targets[defendingKeeper] = Math.point(attack * (Field.HalfLength - keeperDepth), -near * keeperWidth)
		end
	end
	return targets
end

local function clearSpace(point: Vector3, ball: Vector3, distance: number, attack: number?)
	local offset = point - ball
	if offset.Magnitude >= distance then
		return point
	end
	local nearest, gap = point, math.huge
	local function candidate(direction: Vector3)
		local place = fieldPoint(ball + direction * (distance + 0.16))
		local displacement = (place - point).Magnitude
		if
			(place - ball).Magnitude >= distance
			and (not attack or place.X * attack <= 0)
			and displacement < gap
		then
			nearest, gap = place, displacement
		end
	end
	candidate(Math.unit(offset, Vector3.zAxis))
	for _, direction in perimeter do
		candidate(direction)
	end
	return nearest
end

local function outsideArea(point: Vector3, goalSide: number, clearance: number)
	local front = Field.HalfLength - Field.PenaltyDepth
	if point.X * goalSide < front or math.abs(point.Z) > Field.PenaltyHalfWidth then
		return point
	end
	local spaceX = point.X * goalSide - front
	local spaceZ = Field.PenaltyHalfWidth - math.abs(point.Z)
	if spaceX <= spaceZ then
		return Math.point(goalSide * (front - clearance), point.Z)
	end
	return Math.point(point.X, (if point.Z < 0 then -1 else 1) * (Field.PenaltyHalfWidth + clearance))
end

function Restarts.new(kind: string, side: string, point: Vector3, time: number, delay: number)
	local readyAt = time + delay
	return {
		kind = kind,
		side = side,
		point = point,
		readyAt = readyAt,
		autoAt = readyAt + (if kind == "Penalty"
			then (if side == "H" then Tune.PenaltySetupLimit else Constants.SetPiece.PenaltyComputerWait)
			elseif side == "H" then Tune.RestartWait
			else Tune.AIRestartWait),
	}
end

local function clearAttackingWall(match, restart)
	local wall = restart.wall
	if not wall or #wall < 3 then
		return
	end
	local start = wall[1].pos
	local segment = wall[#wall].pos - start
	local lengthSquared = segment:Dot(segment)
	local inward = Math.unit(Math.point(-segment.Z, segment.X))
	if inward:Dot(restart.point - start) < 0 then
		inward = -inward
	end
	local clearance = FreeKick.WallAttackerClearance
	local function closest(point)
		return start + segment * math.clamp((point - start):Dot(segment) / lengthSquared, 0, 1)
	end
	for _, actor in match:team(restart.side) do
		if not actor.sentOff and actor ~= restart.taker then
			local nearest = closest(actor.pos)
			local offset = actor.pos - nearest
			if offset.Magnitude < clearance then
				local direction = Math.unit(offset, inward)
				local spot = fieldPoint(nearest + direction * (clearance + 0.1))
				if (spot - closest(spot)).Magnitude < clearance then
					spot = fieldPoint(nearest + inward * (clearance + 0.1))
				end
				actor.pos = spot
			end
		end
	end
end

function Restarts.arrange(match, restart)
	local kind = restart.kind
	local taker, point = restart.taker, restart.point
	local attack = match.attackDir(restart.side)
	local forward = Vector3.xAxis * attack
	local direction = restartFacing(kind, point, attack)
	local support = (restart.preparation or kind == "Kickoff") and placeSupport(match, restart, attack)
	taker.pos, taker.face = takerSpot(kind, point, direction, restart.preparation ~= nil, taker), direction
	if kind == "Penalty" then
		taker.pos = Penalty.takerSpot(taker, point, attack)
		taker.face = Math.unit(point - taker.pos, direction)
	end
	for _, actor in match.actors do
		if actor.sentOff then
			continue
		end
		actor.vel, actor.intent, actor.sprint, actor.protect, actor.jockey =
			Vector3.zero, Vector3.zero, false, false, false
		actor.wallJumpAt = nil
		if actor == taker then
			continue
		end
		local opponent = actor.side ~= restart.side
		local supportPoint = support and support[actor]
		local spot = supportPoint or fieldPoint(actor.pos)
		if kind == "Kickoff" then
			local actorAttack = match.attackDir(actor.side)
			spot = Math.point(actorAttack * math.min(spot.X * actorAttack, -0.16), spot.Z)
			if opponent then
				spot = clearSpace(spot, point, Field.CenterCircleRadius, actorAttack)
			end
		elseif kind == "GoalKick" and opponent then
			spot = outsideArea(spot, -attack, Tune.RestartClearance)
		elseif kind == "Penalty" then
			if opponent and actor.keeper then
				spot = Penalty.keeperSpot(attack)
				actor.face = -forward
			else
				local x = math.min(spot.X * attack, Field.HalfLength - Field.PenaltyDepth - Tune.RestartClearance)
				spot = clearSpace(Math.point(attack * x, spot.Z), point, Field.CenterCircleRadius)
				if spot.X * attack >= Field.HalfLength - Field.PenaltyDepth then
					spot = Math.point(
						attack * (point.X * attack - Field.CenterCircleRadius - Tune.RestartClearance),
						spot.Z
					)
				end
			end
		elseif opponent then
			spot =
				clearSpace(spot, point, if kind == "Touch" then Tune.ThrowInDistance else Field.CenterCircleRadius)
		end
		actor.pos = spot
		if supportPoint then
			actor.face = Math.unit(point - spot, forward)
		end
	end
	clearAttackingWall(match, restart)
	local plan = restart.preparation
	if plan then
		for _, actor in match.actors do
			local original = plan.origins[actor.side][actor.index]
			if
				original
				and actor ~= taker
				and not actor.sentOff
				and (actor.pos - original.pos).Magnitude > Prep.TravelRange
			then
				plan.cutAt = plan.cutAt
					or (if kind == "FreeKick" or kind == "Offside" then 0.62 else Prep.CutTime / 2)
				break
			end
		end
	end
end

local function smooth(alpha: number): number
	alpha = math.clamp(alpha, 0, 1)
	return alpha * alpha * (3 - 2 * alpha)
end

local function step(beginning, finish, time, a, b)
	local alpha = math.clamp((time - a) / (b - a), 0, 1)
	local offset = finish - beginning
	return beginning:Lerp(finish, smooth(alpha)), offset * (6 * alpha * (1 - alpha) / (b - a))
end

local function turn(from, toward, weight)
	local dot = math.clamp(from:Dot(toward), -1, 1)
	local cross = from.X * toward.Z - from.Z * toward.X
	local angle = math.atan2(cross, dot) * weight
	local cosine, sine = math.cos(angle), math.sin(angle)
	return Math.point(from.X * cosine - from.Z * sine, from.X * sine + from.Z * cosine)
end

function Restarts.prepare(match, restart, previousBall: Vector3)
	if match.mode ~= "Match" or not supported[restart.kind] then
		return
	end
	local kind, point, taker = restart.kind, restart.point, restart.taker
	local facing = restartFacing(kind, point, match.attackDir(restart.side))
	local final = takerSpot(kind, point, facing, true, taker)
	local ball = Math.planar(previousBall)
	local entry = taker.pos
	-- When a contested ball goes far out, cut to the same ball near its restart mark.
	local recovery = kind == "Corner" or kind == "Touch" or kind == "GoalKick"
	local drop = if kind == "Touch" then final else point - facing * 0.64
	local pickupFacing = Math.unit(ball - entry, facing)
	local pickup = ball - pickupFacing * 0.65
	local toBall = (pickup - entry).Magnitude
	local toMark = (drop - pickup).Magnitude
	local distant = (recovery and (ball - point).Magnitude > Prep.RecoveryRange)
		or (final - entry).Magnitude > Prep.TravelRange
		or (recovery and toBall + toMark > Prep.TravelRange)
	if not recovery or distant then
		ball = if kind == "Touch" then final + facing * 0.48 else point - facing * 1.85
		if not recovery then
			ball = point
		end
		pickupFacing = if distant then facing else Math.unit(ball - entry, facing)
		pickup = ball - pickupFacing * 0.65
		if distant and (pickup - entry).Magnitude > 6 then
			entry = pickup - pickupFacing * 1.6
		end
		toBall = (pickup - entry).Magnitude
		toMark = (drop - pickup).Magnitude
	end
	local decisionHold = if kind == "FreeKick" or kind == "Offside" then 0.37 else 0
	local cut = if distant then decisionHold + Prep.CutTime / 2 else nil
	local walkStart = math.max(Prep.InitialBeat, decisionHold, (cut or 0) + (if distant then 0.10 else 0))
	local maxTravel = if recovery then Prep.MaxTravelTime else 0.98
	local travel = math.clamp((toBall + toMark) / Prep.TravelSpeed, 0.28, maxTravel)
	local split = math.clamp(toBall / math.max(0.1, toBall + toMark), 0.18, 0.82)
	local grab = walkStart + travel * split
	local carry = grab + (if recovery then Prep.PickupTime else 0)
	local place = carry + travel * (1 - split)
	local settle = place + Prep.PlaceTime
	local start = match.time
	local duration = math.max(restart.readyAt - start, settle + Prep.SettleTime)
	local origins = { H = {}, A = {} }
	for _, actor in match.actors do
		if not actor.sentOff then
			origins[actor.side][actor.index] = { pos = actor.pos, face = actor.face }
		end
	end
	restart.preparation = {
		start = start,
		duration = duration,
		naturalDuration = duration,
		cutAt = cut,
		cutDuration = Prep.CutTime,
		origins = origins,
		oldBall = previousBall,
		pickupBall = ball + Vector3.yAxis * BallRadius,
		entry = entry,
		facing = facing,
		pickup = pickup,
		pickupFacing = pickupFacing,
		drop = drop,
		walkStart = walkStart,
		grab = grab,
		carry = carry,
		place = place,
		settle = settle,
	}
	local wait = restart.autoAt - restart.readyAt
	restart.readyAt = start + duration
	restart.autoAt = restart.readyAt + wait
end

function Restarts.skipPreparation(restart, time: number): boolean
	local plan = restart.preparation
	if
		not plan
		or plan.skipAt
		or time - plan.start < Prep.SkipAfter
		or restart.readyAt <= time + Prep.SkipTransition
	then
		return false
	end
	local elapsed = time - plan.start
	plan.skipAt, plan.skipCut = elapsed, elapsed + Prep.SkipTransition / 2
	plan.duration = elapsed + Prep.SkipTransition
	local wait = restart.autoAt - restart.readyAt
	restart.readyAt = time + Prep.SkipTransition
	restart.autoAt = restart.readyAt + wait
	return true
end

local function sampleTime(plan, time): number
	local elapsed = time - plan.start
	if plan.skipAt then
		return if elapsed < plan.skipCut then plan.skipAt else math.huge
	end
	return elapsed
end

local function takerPath(plan, original, final, facing, elapsed)
	if plan.cutAt and elapsed < plan.cutAt then
		return original.pos, original.face, Vector3.zero
	end
	if elapsed >= plan.settle + Prep.SettleTime then
		return final, facing, Vector3.zero
	end
	local approach = Math.unit(plan.drop - plan.pickup, facing)
	if elapsed < plan.grab then
		local pos, vel = step(plan.entry, plan.pickup, elapsed, plan.walkStart, plan.grab)
		local face = turn(
			original.face,
			plan.pickupFacing,
			smooth((elapsed - plan.walkStart) / math.min(0.23, plan.grab - plan.walkStart))
		)
		return pos, face, vel
	elseif elapsed < plan.carry then
		return plan.pickup, plan.pickupFacing, Vector3.zero
	elseif elapsed < plan.place then
		local pos, vel = step(plan.pickup, plan.drop, elapsed, plan.carry, plan.place)
		local face = turn(
			plan.pickupFacing,
			approach,
			smooth((elapsed - plan.carry) / math.min(0.31, plan.place - plan.carry))
		)
		return pos, face, vel
	elseif elapsed < plan.settle then
		return plan.drop, turn(approach, facing, smooth((elapsed - plan.place) / Prep.PlaceTime)), Vector3.zero
	end
	local pos, vel = step(plan.drop, final, elapsed, plan.settle, plan.settle + Prep.SettleTime)
	return pos, facing, vel
end

local function pickupPose(bend, carrying)
	return {
		pitch = -0.57 * bend,
		rise = -0.76 * bend,
		roll = 0,
		advance = 0.09 * bend,
		brace = 0.9 * bend,
		headPitch = -0.19 * bend,
		headYaw = 0,
		headRoll = 0,
		spread = -0.02 * carrying,
		flex = 0.38 * carrying,
		arm = 0.53 * carrying + 0.49 * bend,
		counterArm = 0.53 * carrying + 0.49 * bend,
		mirror = 1,
	}
end

local function gatherShape(kind, plan, elapsed)
	local pickup = if elapsed >= plan.grab and elapsed < plan.carry
		then math.sin(math.pi * math.clamp((elapsed - plan.grab) / Prep.PickupTime, 0, 1))
		else 0
	local place = if kind ~= "Touch"
			and elapsed >= plan.place
			and elapsed < plan.settle
		then math.sin(math.pi * math.clamp((elapsed - plan.place) / Prep.PlaceTime, 0, 1))
		else 0
	local hold = smooth((elapsed - plan.grab - Prep.PickupTime * 0.4) / (Prep.PickupTime * 0.6))
	if kind ~= "Touch" then
		hold *= 1 - smooth((elapsed - plan.place) / Prep.PlaceTime)
	end
	return math.max(pickup, place), hold
end

function Restarts.actorPose(restart, actor, time: number, pendingKick)
	local plan = restart.preparation
	if not plan then
		return nil
	end
	local elapsed = sampleTime(plan, time)
	local original = plan.origins[actor.side][actor.index]
	if not original then
		return nil
	end
	if actor == restart.taker then
		local pos, face, vel = takerPath(plan, original, actor.pos, actor.face, elapsed)
		local bend, carrying = gatherShape(restart.kind, plan, elapsed)
		if pendingKick and pendingKick.actor == actor then
			return pos, face, vel
		end
		local reaction = if bend > 0.002 or carrying > 0.002 then pickupPose(bend, carrying) else nil
		return pos, face, vel, reaction
	end
	if elapsed >= plan.naturalDuration then
		return nil
	end
	local offset = actor.pos - original.pos
	if offset.Magnitude < 0.12 then
		return nil
	end
	local begin = math.min(plan.walkStart, 0.36) + ((actor.index or 0) % 4) * 0.065
	local finish = plan.naturalDuration - 0.13
	if
		(restart.kind == "FreeKick" or restart.kind == "Offside")
		and (original.pos - restart.point).Magnitude < 11
	then
		begin = math.max(begin, 0.64)
	end
	local travel = Math.unit(offset, actor.face)
	local start = original.pos
	if plan.cutAt and offset.Magnitude > Prep.TravelRange then
		if elapsed < plan.cutAt then
			return start, original.face, Vector3.zero
		end
		begin = math.max(begin, plan.cutAt)
		start = actor.pos - travel * math.min(offset.Magnitude, (finish - begin) * Prep.TravelSpeed)
	end
	local pos, vel = step(start, actor.pos, elapsed, begin, finish)
	local toward = turn(original.face, travel, smooth((elapsed - begin) / 0.22))
	local face = turn(toward, actor.face, smooth((elapsed - finish + 0.34) / 0.34))
	return pos, face, Math.limit(vel, 23)
end

function Restarts.releaseHeight(): number
	return Prep.ThrowReleaseHeight
end

function Restarts.displayBall(restart, time: number, pendingKick)
	local plan = restart.preparation
	if not plan then
		return nil
	end
	local elapsed = sampleTime(plan, time)
	local kind, actor = restart.kind, restart.taker
	local original = plan.origins[actor.side][actor.index]
	if not original then
		return nil
	end
	local pos, face = takerPath(plan, original, actor.pos, actor.face, elapsed)
	if plan.cutAt and elapsed < plan.cutAt then
		return plan.oldBall
	end
	if elapsed < plan.grab + Prep.PickupTime * 0.48 then
		local roll = smooth((elapsed - (plan.cutAt or 0)) / 0.18)
		return if plan.cutAt then plan.pickupBall else plan.oldBall:Lerp(plan.pickupBall, roll)
	end
	local picked = plan.grab + Prep.PickupTime * 0.48
	local placed = plan.place + Prep.PlaceTime * 0.58
	local scale = actor.visual and actor.visual.scale or 1
	local hand = pos + (face * 0.76 + Vector3.yAxis * 2.12) * scale
	if kind == "Touch" and pendingKick and pendingKick.actor == actor then
		local alpha = (time - pendingKick.start) / math.max(Tune.Step, pendingKick.at - pendingKick.start)
		local backswing = pos + (Vector3.yAxis * Prep.ThrowBackswingHeight - face * 0.28) * scale
		local release = restart.point + Vector3.yAxis * (BallRadius + Prep.ThrowReleaseHeight)
		local peak = 0.54
		local path = if alpha < peak
			then hand:Lerp(backswing, smooth(alpha / peak))
			else backswing:Lerp(release, smooth((alpha - peak) / (1 - peak)))
		return path, actor, 1
	end
	if elapsed <= plan.carry then
		local alpha = smooth((elapsed - picked) / (plan.carry - picked))
		return plan.pickupBall:Lerp(hand, alpha), actor, smooth(alpha * 2 + 0.12)
	end
	if kind ~= "Touch" and elapsed >= plan.place then
		local ground = restart.point + Vector3.yAxis * BallRadius
		local transition = smooth((elapsed - plan.place) / (placed - plan.place))
		if transition >= 1 then
			return ground
		end
		return hand:Lerp(ground, transition), actor, 1 - transition
	end
	return hand, actor, 1
end

function Restarts.presentation(restart, time: number)
	local plan = restart.preparation
	if not plan then
		return nil
	end
	local elapsed = math.max(0, time - plan.start)
	local sampled = sampleTime(plan, time)
	local stage = if elapsed >= plan.duration
		then "Ready"
		elseif sampled < plan.carry then "Recover"
		elseif sampled < plan.place then "Approach"
		elseif sampled < plan.settle then "Place"
		else "Settle"
	return {
		elapsed = elapsed,
		duration = plan.duration,
		stage = stage,
		distant = plan.cutAt ~= nil,
		point = restart.point,
		cutAt = plan.skipCut or plan.cutAt,
		cutDuration = if plan.skipAt then Prep.SkipTransition else plan.cutDuration,
		skipped = plan.skipAt ~= nil,
	}
end

function Restarts.authorize(restart, actor, kind: string, time: number): string?
	if actor ~= restart.taker or actor.sentOff or time < restart.readyAt or not kicks[restart.kind][kind] then
		return nil
	end
	return if restart.kind == "Touch" then "throw" else kind
end

function Restarts.direction(restart, wanted: Vector3): Vector3
	local facing = restart.taker.face
	if restart.kind == "Touch" then
		local inward = -Vector3.zAxis * math.sign(restart.point.Z)
		-- The release must carry the ball onto the pitch.
		return Math.unit(wanted + inward * math.max(0, 0.28 - wanted:Dot(inward)), facing)
	end
	return Math.unit(wanted, facing)
end

function Restarts.freeKickRunUp(restart, direction)
	local actor = restart.taker
	local side = if actor.foot == "G" or actor.foot == "Left" then -1 else 1
	local across = Math.point(-direction.Z, direction.X)
	return {
		start = actor.pos,
		finish = fieldPoint(
			restart.point - direction * FreeKick.PlantDistance + across * side * FreeKick.SidePlant
		),
	}
end

function Restarts.freeKickRunUpPose(kick, time: number)
	local runUp = kick.freeKickRunUp
	local length = kick.at - kick.start
	local phase = math.clamp((time - kick.start) / length, 0, 1)
	local offset = runUp.finish - runUp.start
	local distance = phase * phase * (2.5 - 1.5 * phase)
	local speed = phase * (5 - 4.5 * phase) / length
	return runUp.start + offset * distance, offset * speed
end

function Restarts.jumpWall(restart, time: number)
	for index, blocker in restart.wall or {} do
		blocker.wallJumpAt = time + FreeKick.WallJumpStagger * (index - 1)
	end
end

function Restarts.wallPose(restart, actor, time: number)
	local jumping = actor.wallJumpAt and time < actor.wallJumpAt + FreeKick.WallJumpTime
	if
		not jumping
		and not (restart and restart.wall and time >= restart.readyAt and table.find(restart.wall, actor))
	then
		return nil
	end
	local extension = Math.freeKickWallLift(actor.wallJumpAt, time) / FreeKick.WallJumpHeight
	return {
		pitch = -0.07 + 0.14 * extension,
		rise = -0.18 + 0.10 * extension,
		roll = 0,
		advance = 0,
		brace = 0.94,
		headPitch = 0.04 * extension,
		headYaw = 0,
		headRoll = 0,
		spread = -0.05 + 0.08 * extension,
		flex = 0.74 - 0.14 * extension,
		arm = 0.31 + 0.30 * extension,
		counterArm = 0.31 + 0.30 * extension,
		mirror = 1,
	}
end

function Restarts.defaultKick(restart): (string, number)
	if restart.kind == "Penalty" then
		return "shoot", 0.68
	end
	if restart.kind == "Corner" then
		return "cross", 0.58
	end
	if restart.kind == "GoalKick" then
		return "clear", 0.53
	end
	if restart.kind == "Touch" then
		return "throw", 0.34
	end
	if restart.kind == "FreeKick" and restart.side == "A" and (restart.freeKickDistance or math.huge) <= 48 then
		return "finesse", 0.58
	end
	return "pass", 0.31
end

return Restarts
