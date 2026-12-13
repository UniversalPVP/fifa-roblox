local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)
local Penalty = require(script.Parent.Penalty)

local Field, Tune, Prep = Constants.Field, Constants.Match, Constants.RestartPreparation
local FreeKick = Constants.SetPiece.FreeKick
local RestartLayout = {}
local front = Field.HalfLength - Field.PenaltyDepth
local radius = Field.CenterCircleRadius
local margin = Prep.AreaMargin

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

RestartLayout.fieldPoint = fieldPoint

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

local function inArea(p, sign)
	return p.X * sign >= front and math.abs(p.Z) <= Field.PenaltyHalfWidth
end

local function distanceToLane(p, a, b)
	local v = b - a
	local t = math.clamp((p - a):Dot(v) / math.max(0.0001, v:Dot(v)), 0, 1)
	return (p - a - v * t).Magnitude
end

function RestartLayout.kickoffTaker(team)
	local striker
	for _, actor in team do
		if not actor.sentOff and not actor.keeper and actor.role == "BU" then
			if not striker or actor.base.Magnitude < striker.base.Magnitude then
				striker = actor
			end
		end
	end
	return striker
end

-- Preserve the width of each slot. Only the front line folds back across halfway.
local function kickoffSlot(actor, dir)
	local depth = Prep.KickoffDepth
	if actor.role == "MOC" then
		depth += 7
	end
	return Math.point(dir * math.min(actor.base.X * dir, -depth), actor.base.Z)
end

-- A settled set piece has a back line and outlets, even after a scramble in the six-yard box.
-- For quick restarts keep the actual runs wherever possible.
local function anchor(actor, r, attack)
	local original = r.preparation and r.preparation.origins[actor.side][actor.index]
	local p, base = if original then original.pos else actor.pos, actor.base
	local opponent = actor.side ~= r.side
	local dir = if opponent then -attack else attack
	local kind = r.kind
	if kind == "Kickoff" then
		return kickoffSlot(actor, dir)
	end
	if actor.keeper then
		local depth = math.clamp(Field.HalfLength + r.point.X * dir, 0, Field.HalfLength * 2)
		local x = -Field.HalfLength + Prep.KeeperDepth + math.max(0, depth - Field.HalfLength) * 0.13
		local z = math.clamp(r.point.Z * 0.12, -4, 4)
		return Math.point(dir * x, z)
	end
	if kind == "Penalty" then
		local x = base.X * dir
		local edge = front - margin - math.max(0, 18 - math.abs(base.Z)) * 0.54
		local progress = if opponent then math.min(edge, 54 - x * 0.36) else math.min(edge - 1.6, 66 + x * 0.68)
		return Math.point(attack * progress, base.Z * 0.78)
	elseif kind == "Corner" then
		local x = if opponent
			then math.clamp(76 + base.X * attack * 0.4, 38, 96)
			else math.clamp(57 + base.X * attack * 0.76, 3, 68)
		return Math.point(attack * x, base.Z * 0.72 + r.point.Z * 0.10)
	elseif kind == "GoalKick" then
		local x = base.X * attack + (if opponent then -36 else 8)
		return Math.point(attack * x, base.Z * 0.94):Lerp(p, 0.24)
	elseif kind == "FreeKick" and r.wall and #r.wall > 0 then
		local x = math.clamp(base.X * attack + (if opponent then 39 else 46), -20, Field.HalfLength - 14)
		return Math.point(x * attack, base.Z * 0.76):Lerp(p, 0.40)
	end
	-- Recover width following a crowded clearance, without recalling distant runners.
	if (p - r.point).Magnitude < 9 and (kind == "Offside" or kind == "Touch" or kind == "FreeKick") then
		local outlet = Math.point(
			math.clamp(r.point.X * attack + base.X * attack * 0.52, -89, 89) * attack,
			math.clamp(r.point.Z * 0.44 + base.Z * 0.78, -58, 58)
		)
		return p:Lerp(outlet, 0.61)
	end
	return p
end

-- A mark is committed only after all simultaneous constraints hold. Moving a player
-- away from a team-mate must never push them back into the circle, box or wall.
function RestartLayout.place(match, r, support)
	local kind, ball, taker = r.kind, r.point, r.taker
	local attack = match.attackDir(r.side)
	local box = kind == "GoalKick" or ((kind == "FreeKick" or kind == "Offside") and inArea(ball, -attack))
	local distance = if kind == "Touch" then Tune.ThrowInDistance elseif kind == "GoalKick" then 0 else radius
	local wall = r.wall or {}
	local order, queued, marks = {}, {}, {}
	local function reserve(actor)
		if actor and not actor.sentOff and not queued[actor] and actor ~= taker then
			queued[actor] = true
			table.insert(order, actor)
		end
	end
	for _, a in wall do
		reserve(a)
	end
	local blockers = #order
	for _, a in match.actors do
		if a.keeper or a == r.penaltyKeeper then
			reserve(a)
		end
	end
	for _, a in match.actors do
		if support[a] then
			reserve(a)
		end
	end
	for _, a in match.actors do
		reserve(a)
	end
	marks[taker] = { pos = taker.pos, face = taker.face }
	for i, a in order do
		local opponent = a.side ~= r.side
		local dir = if opponent then -attack else attack
		local penaltyKeeper = kind == "Penalty" and a == r.penaltyKeeper
		local spot = if penaltyKeeper
			then Penalty.keeperSpot(attack)
			elseif support[a] then support[a]
			elseif match.mode == "Academy" then a.base
			else fieldPoint(anchor(a, r, attack))
		if kind == "Penalty" and not penaltyKeeper then
			spot = Math.point(attack * math.min(spot.X * attack, front - margin), spot.Z)
			spot = clearSpace(spot, ball, radius + 0.6)
			if spot.X * attack >= front then
				spot = ball - Vector3.xAxis * attack * (radius + margin)
			end
		elseif opponent then
			if box then
				spot = outsideArea(spot, -attack, margin)
			end
			if distance > 0 and i > blockers then
				spot = clearSpace(spot, ball, distance + 0.5, if kind == "Kickoff" then dir else nil)
			end
		end
		local function fits(candidate)
			if math.abs(candidate.X) >= Field.HalfLength or math.abs(candidate.Z) >= Field.HalfWidth then
				return false
			end
			if kind == "Kickoff" and candidate.X * dir > -Tune.RestartClearance then
				return false
			end
			if kind == "Penalty" then
				if penaltyKeeper then
					-- Reserved first, on the line. All other marks exclude the entire box.
					return true
				end
				if
					candidate.X * attack >= front - Tune.RestartClearance
					or (candidate - ball).Magnitude < radius + 0.1
				then
					return false
				end
			elseif opponent then
				if box and inArea(candidate, -attack) then
					return false
				end
				if (candidate - ball).Magnitude < distance + 0.1 then
					return false
				end
			elseif
				blockers >= 3
				and distanceToLane(candidate, wall[1].pos, wall[blockers].pos) < FreeKick.WallAttackerClearance
			then
				return false
			end
			if distanceToLane(candidate, ball, taker.pos) < Prep.LaneWidth then
				return false
			end
			local spacing = if i <= blockers then FreeKick.WallGap - 0.01 else Prep.Spacing
			for j = 1, i - 1 do
				if (candidate - order[j].pos).Magnitude < spacing then
					return false
				end
			end
			return true
		end
		if not fits(spot) then
			-- Deterministic local search, biased towards the player's own channel.
			local toward = Math.unit(a.base - spot, -Vector3.xAxis * dir)
			local across = Math.point(-toward.Z, toward.X)
			local found
			for ring = 1, 12 do
				local span = ring * (Prep.Spacing + 0.19)
				for _, axis in perimeter do
					local candidate = spot + (toward * axis.X + across * axis.Z) * span
					if fits(candidate) then
						found = candidate
						break
					end
				end
				if found then
					break
				end
			end
			-- At a corner of the field several constraints can meet. The central
			-- strip has more disjoint fallback slots than active players.
			if not found then
				for z = -54, 54, 6 do
					for depth = 10, 58, 8 do
						local candidate = Math.point(-dir * depth, z)
						if fits(candidate) then
							found = candidate
							break
						end
					end
					if found then
						break
					end
				end
			end
			spot = assert(found, "No legal restart slot")
		end
		a.pos = spot
		a.face = if penaltyKeeper then -Vector3.xAxis * attack else Math.unit(ball - spot, Vector3.xAxis * dir)
		marks[a] = { pos = spot, face = a.face }
	end
	r.marks = marks
end

-- Bound the approach by the perpendicular bisectors of the occupied marks.
-- Even with staggered starts, two incoming runs cannot cross the same boundary.
-- Any excess travel is elided by the existing camera cut, never by speeding up.
function RestartLayout.approaches(match, r)
	local plan = r.preparation
	local stopped = r.kind == "FreeKick" or r.kind == "Offside"
	local cut = if stopped then 0.62 else Prep.CutTime / 2
	local finish = plan.naturalDuration - Prep.ApproachSettle
	plan.routes = {}
	for _, a in match.actors do
		if a.sentOff or a == r.taker then
			continue
		end
		local original = plan.origins[a.side][a.index]
		if not original then
			continue
		end
		local offset = original.pos - a.pos
		if offset.Magnitude < 0.12 then
			continue
		end
		local back = offset.Unit
		local begin = math.min(plan.walkStart, 0.36) + (a.index % 4) * Prep.ApproachStagger
		if stopped and (original.pos - r.point).Magnitude < 11 then
			begin = math.max(begin, 0.64)
		end
		local span = math.min(offset.Magnitude, Prep.TravelRange, (finish - begin) * Prep.TravelSpeed)
		for _, other in match.actors do
			if other == a or other.sentOff then
				continue
			end
			local delta = other.pos - a.pos
			local projection = back:Dot(delta.Unit)
			if projection > 0.001 then
				local allowance = (delta.Magnitude - Prep.ApproachGap) * (if other == r.taker then 1 else 0.5)
				span = math.min(span, math.max(0, allowance) / projection)
			end
		end
		local trimmed = span < offset.Magnitude - 0.01
		if trimmed then
			plan.cutAt = plan.cutAt or cut
			begin = math.max(begin, plan.cutAt)
			span = math.min(span, (finish - begin) * Prep.TravelSpeed)
		end
		plan.routes[a] = {
			start = if trimmed then a.pos + back * span else original.pos,
			begin = math.max(begin, finish - math.max(0.42, span / 8.5)),
			trimmed = trimmed,
		}
	end
end

function RestartLayout.ballSet(ball, r)
	return not ball.owner
		and ball.vel.Magnitude < 0.001
		and (ball.pos - r.point - Vector3.yAxis * Constants.Ball.Radius).Magnitude < 0.01
end

-- List membership and assigned slots are checked at command time AND on contact.
-- The two moving exceptions are the prescribed run-up and lateral keeper steps.
function RestartLayout.aligned(match, r, runPosition)
	local marks = r.marks
	local kick = match.pendingKick
	local plan = r.preparation
	if plan and match.time + 0.00001 < plan.start + plan.duration then
		return false
	end
	if
		not marks
		or not marks[r.taker]
		or r.taker.sentOff
		or r.taker.side ~= r.side
		or (r.kind == "Penalty" and (not r.penaltyKeeper or r.penaltyKeeper.sentOff))
		or not RestartLayout.ballSet(match.ball, r)
	then
		return false
	end
	for _, a in match.actors do
		if a.sentOff then
			if marks[a] then
				return false
			end
			continue
		end
		local mark = marks[a]
		if not mark then
			return false
		end
		local offset = a.pos - mark.pos
		local winding = kick and kick.actor == a and kick.restart == r
		if winding and runPosition then
			offset = a.pos - runPosition
		elseif a == r.penaltyKeeper then
			if math.abs(a.pos.Z) >= Field.GoalHalfWidth - 0.5 then
				return false
			end
			offset = offset - Vector3.zAxis * offset.Z
		end
		if
			offset.Magnitude > Prep.PositionTolerance or (not winding and a.face:Dot(mark.face) < Prep.HeadingDot)
		then
			return false
		end
	end
	return true
end

return RestartLayout
