local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)
local Penalty = require(script.Parent.Penalty)
local RestartLayout = require(script.Parent.RestartLayout)
local Footballers = require(script.Parent.Footballers)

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

local fieldPoint = RestartLayout.fieldPoint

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
		-- As on penalties, approach from the support side so the ball is
		-- outside the striking hip without crossing the planted shin.
		return fieldPoint(point - direction * FreeKick.RunStart - lateral * FreeKick.RunWidth * side)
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
	local function assign(side, position, roles)
		local best, distance, priority = nil, math.huge, math.huge
		for _, actor in match:team(side) do
			if actor ~= taker and not actor.sentOff and not actor.keeper and not targets[actor] then
				local source = restart.preparation and restart.preparation.origins[actor.side][actor.index]
				local delta = (
					if kind == "Kickoff" or kind == "GoalKick"
						then actor.base
						elseif source then source.pos
						else actor.pos
				) - position
				local gap = delta:Dot(delta)
				local rank = if roles then roles[actor.role] or 3 else 1
				if rank < priority or (rank == priority and gap < distance) then
					best, distance, priority = actor, gap, rank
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
		local flank = if taker.base.Z * attack < 0 then 1 else -1
		assign(
			restart.side,
			Math.point(-attack * Tune.KickoffSupportDepth, flank * attack * Tune.KickoffSupportWidth),
			{ BU = 1, MOC = 2, MC = 2 }
		)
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
		-- Offer two wide centre-backs and a short pivot on the ball side,
		-- rather than aiming the default ground pass through the first presser.
		local backs = { DC = 1, DG = 2, DD = 2 }
		local side = if point.Z < 0 then -1 else 1
		assign(restart.side, Math.point(-attack * (Field.HalfLength - 21), 20 * side), backs)
		assign(restart.side, Math.point(-attack * (Field.HalfLength - 23), -20 * side), backs)
		assign(restart.side, Math.point(-attack * (Field.HalfLength - 24), 5 * side), { MDC = 1, MC = 2 })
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

function Restarts.assignTaker(match, r, target)
	local squad = match:team(r.side)
	local taker
	if r.kind == "GoalKick" and not squad[1].sentOff then
		taker = squad[1]
	elseif r.kind == "Kickoff" then
		-- The gallery choice is only a preference for the opening touch.
		-- Resolve it against actual starters, never a client-supplied actor.
		if r.side == "H" and match.half == 1 and not match.periodStarted
			and match.options and match.options.homeEdition == "LG" and match.options.openingLegend then
			for _, actor in squad do
				if actor.number == match.options.openingLegend and actor.retro == "LG"
					and not actor.sentOff and not actor.keeper then
					taker = actor
					break
				end
			end
		end
		taker = taker or RestartLayout.kickoffTaker(squad)
	end
	r.taker = taker
		or Footballers.nearest(squad, target, nil, false)
		or Footballers.nearest(squad, target, nil, true)
	return r.taker
end

function Restarts.arrange(match, restart)
	local kind, taker, point = restart.kind, restart.taker, restart.point
	local attack = match.attackDir(restart.side)
	local direction = restartFacing(kind, point, attack)
	local support = if restart.preparation or kind == "Kickoff" then placeSupport(match, restart, attack) else {}
	taker.pos, taker.face = takerSpot(kind, point, direction, restart.preparation ~= nil, taker), direction
	if kind == "Penalty" then
		taker.pos = Penalty.takerSpot(taker, point, attack)
		taker.face = Math.unit(point - taker.pos, direction)
		-- An expelled goalkeeper cannot be presented again on the line.
		local defenders = match:team(if restart.side == "H" then "A" else "H")
		restart.penaltyKeeper = nil
		for _, actor in defenders do
			if not actor.sentOff then
				restart.penaltyKeeper = actor
				break
			end
		end
	end
	for _, actor in match.actors do
		if actor.sentOff then
			continue
		end
		actor.vel, actor.intent, actor.sprint, actor.protect, actor.jockey =
			Vector3.zero, Vector3.zero, false, false, false
		actor.wallJumpAt, actor.lookAt = nil, nil
		actor.pendingTackle, actor.slideUntil, actor.pendingFeint, actor.stunUntil = nil, nil, nil, nil
		actor.actionEnd, actor.actionContact, actor.actionBall = nil, nil, nil
	end
	RestartLayout.place(match, restart, support)
	restart.refresh = true
	if restart.preparation then
		RestartLayout.approaches(match, restart)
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
	local maxTravel = if recovery then Prep.MaxTravelTime else 0.98
	-- Keep both legs of a pickup inside the available walking/running window.
	local budget = math.min(Prep.TravelRange, maxTravel * Prep.TravelSpeed)
	local distant = (recovery and (ball - point).Magnitude > Prep.RecoveryRange)
		or (final - entry).Magnitude > Prep.TravelRange
		or (if recovery then toBall + toMark else (point - entry).Magnitude + 1.3) > budget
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
	local grab = walkStart + math.max(0.14, toBall / Prep.TravelSpeed)
	local carry = grab + (if recovery then Prep.PickupTime else 0)
	local place = carry + math.max(0.14, toMark / Prep.TravelSpeed)
	local settle = place + Prep.PlaceTime
	local settleTime = math.max(Prep.SettleTime, (drop - final).Magnitude / Prep.TravelSpeed)
	local start = match.time
	local duration = math.max(restart.readyAt - start, settle + settleTime)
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
		settleTime = settleTime,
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
	if time >= plan.start + plan.duration then
		return math.huge
	end
	if plan.skipAt then
		return if elapsed < plan.skipCut then plan.skipAt else math.huge
	end
	return elapsed
end

local function takerPath(plan, original, final, facing, elapsed)
	if plan.cutAt and elapsed < plan.cutAt then
		return original.pos, original.face, Vector3.zero
	end
	if elapsed >= plan.settle + plan.settleTime then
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
	local pos, vel = step(plan.drop, final, elapsed, plan.settle, plan.settle + plan.settleTime)
	return pos, facing, vel
end

-- Overlap the crouch with the final approach step and finish standing
-- while walking to the mark. This does not lengthen the restart.
local function throwPickup(plan, elapsed)
	local grip = plan.grab + Prep.PickupTime * 0.33
	local ready = math.min(plan.carry + 0.10, plan.place)
	local dip = smooth((elapsed - grip + 0.218) / 0.218)
	local rise = smooth((elapsed - grip) / (ready - grip))
	return dip * (1 - rise), rise, smooth((elapsed - grip + 0.112) / 0.112)
end

local function pickupPose(bend, carrying, throwing)
	return {
		pitch = (if throwing then -0.93 else -0.57) * bend,
		rise = (if throwing then -1.42 else -0.76) * bend,
		roll = 0,
		advance = 0.09 * bend,
		brace = 0.9 * bend,
		headPitch = (if throwing then 0.12 else -0.19) * bend,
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
	if kind == "Touch" then
		local dip, lift = throwPickup(plan, elapsed)
		return dip, lift
	end
	local pickup = if elapsed >= plan.grab and elapsed < plan.carry
		then math.sin(math.pi * math.clamp((elapsed - plan.grab) / Prep.PickupTime, 0, 1))
		else 0
	local place = if elapsed >= plan.place
			and elapsed < plan.settle
		then math.sin(math.pi * math.clamp((elapsed - plan.place) / Prep.PlaceTime, 0, 1))
		else 0
	local hold = smooth((elapsed - plan.grab - Prep.PickupTime * 0.4) / (Prep.PickupTime * 0.6))
	hold *= 1 - smooth((elapsed - plan.place) / Prep.PlaceTime)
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
		if restart.kind == "Touch" and pendingKick and pendingKick.actor == actor then
			-- The target changes the outgoing velocity. The taker stays behind
			-- the mark with both feet planted until the ball has left the hands.
			return pos, Math.unit(restart.point - pos, face), vel
		end
		local bend, carrying = gatherShape(restart.kind, plan, elapsed)
		if pendingKick and pendingKick.actor == actor then
			return pos, face, vel
		end
		local reaction = if bend > 0.002 or carrying > 0.002 then pickupPose(bend, carrying, restart.kind == "Touch") else nil
		return pos, face, vel, reaction
	end
	if elapsed >= plan.naturalDuration then
		return nil
	end
	local route = plan.routes[actor]
	if not route then
		return actor.pos, turn(original.face, actor.face, smooth(elapsed / 0.32)), Vector3.zero
	end
	if route.trimmed and elapsed < plan.cutAt then
		return original.pos, original.face, Vector3.zero
	end
	local begin = route.begin
	local finish = plan.naturalDuration - Prep.ApproachSettle
	local travel = Math.unit(actor.pos - route.start, actor.face)
	local pos, vel = step(route.start, actor.pos, elapsed, begin, finish)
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
	local scale = actor.visual and actor.visual.scale or 1
	local hand = pos + (face * 0.76 + Vector3.yAxis * 2.12) * scale
	local picked = plan.grab + Prep.PickupTime * 0.48
	local placed = plan.place + Prep.PlaceTime * 0.58
	if kind == "Touch" and elapsed < plan.place then
		local _, lift, reach = throwPickup(plan, elapsed)
		if reach > 0 then
			return plan.pickupBall:Lerp(hand, lift), actor, reach
		end
	end
	if elapsed < picked then
		local roll = smooth((elapsed - (plan.cutAt or 0)) / 0.18)
		return if plan.cutAt then plan.pickupBall else plan.oldBall:Lerp(plan.pickupBall, roll)
	end
	if kind == "Touch" then
		-- Raise the ball in front of the face during the existing settle time.
		-- This is the presentation path only. The server still releases at
		-- the restart mark, at exactly the scheduled simulation tick.
		local up = Vector3.yAxis
		local height = Prep.ThrowBackswingHeight + BallRadius * 0.88 / scale
		local throwing = if pendingKick and pendingKick.actor == actor then Math.unit(restart.point - pos, face) else face
		local ready = pos + (up * (height - 0.09) + throwing * 0.51) * scale
		if not pendingKick or pendingKick.actor ~= actor then
			local raise = smooth((elapsed - plan.place) / (plan.settle + plan.settleTime - plan.place))
			return hand:Lerp(ready, raise) + face * (0.32 * scale * math.sin(math.pi * raise)), actor, 1
		end
		local alpha = (time - pendingKick.start) / math.max(Tune.Step, pendingKick.at - pendingKick.start)
		local back = pos + (up * height - throwing * 0.23) * scale
		local peak = 0.42
		if alpha < peak then
			local draw = smooth(alpha / peak)
			return ready:Lerp(back, draw) + up * (0.088 * math.sin(math.pi * draw)), actor, 1
		end
		local release = restart.point + up * (BallRadius + Prep.ThrowReleaseHeight)
		local u = smooth((alpha - peak) / (1 - peak))
		local arc = (back.Y - release.Y) * (u - u ^ 3)
		return back:Lerp(release, u) + up * arc, actor, 1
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
			restart.point - direction * FreeKick.PlantDistance - across * side * FreeKick.SidePlant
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
