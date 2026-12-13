local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)

local Field, Radius = Constants.Field, Constants.Ball.Radius
local Rules = {}

function Rules.other(side: string): string
	return if side == "H" then "A" else "H"
end

function Rules.index(side: string): number
	return if side == "H" then 1 else 2
end

function Rules.boundary(previous: Vector3, current: Vector3, lastSide: string?, rightAttack: string)
	local crossedX = math.abs(current.X) > Field.HalfLength + Radius
	local crossedZ = math.abs(current.Z) > Field.HalfWidth + Radius
	if not crossedX and not crossedZ then
		return nil
	end
	local sx, sz = math.sign(current.X), math.sign(current.Z)
	local delta = current - previous
	local xLine = sx * (Field.HalfLength + Radius)
	local zLine = sz * (Field.HalfWidth + Radius)
	local xTime = if crossedX and math.abs(delta.X) > 0.0001 then (xLine - previous.X) / delta.X else math.huge
	local zTime = if crossedZ and math.abs(delta.Z) > 0.0001 then (zLine - previous.Z) / delta.Z else math.huge
	if crossedZ and (not crossedX or zTime <= xTime) then
		local edge = previous:Lerp(current, math.clamp(zTime, 0, 1))
		return "Touch",
			Rules.other(lastSide or "H"),
			Math.point(math.clamp(edge.X, -104, 104), sz * Field.HalfWidth)
	end
	local edge = previous:Lerp(current, math.clamp(xTime, 0, 1))
	local attack = if sx == 1 then rightAttack else Rules.other(rightAttack)
	if math.abs(edge.Z) + Radius < Field.GoalHalfWidth and edge.Y + Radius < Field.GoalHeight then
		return "Goal", attack, edge
	end
	if lastSide == Rules.other(attack) then
		return "Corner", attack, Math.point(sx * 104, sz * 67.1)
	end
	return "GoalKick", Rules.other(attack), Math.point(sx * 95, sz * 7)
end

function Rules.offsideList(actor, team, opponents, ballX: number, attack: number)
	local deepest, second = -math.huge, -math.huge
	for _, defender in opponents do
		if not defender.sentOff then
			local line = defender.pos.X * attack
			if line >= deepest then
				deepest, second = line, deepest
			elseif line > second then
				second = line
			end
		end
	end
	local line = math.max(0, second, ballX * attack)
	local limit = line + 0.65
	local marked = {}
	for _, teammate in team do
		if teammate ~= actor and not teammate.sentOff and teammate.pos.X * attack > limit then
			marked[teammate] = true
		end
	end
	return marked, line * attack
end

function Rules.foulRestart(point: Vector3, attack: number)
	if point.X * attack > Field.HalfLength - Field.PenaltyDepth and math.abs(point.Z) < Field.PenaltyHalfWidth then
		return "Penalty", Math.point(attack * (Field.HalfLength - Field.PenaltyDistance), 0)
	end
	return "FreeKick", point
end

local Player, Tackle = Constants.Player, Constants.Tackle

local function footEntry(direction, side, previous, current, reach, width)
	-- Sweep the boot against the target's motion in the tackler's frame.
	local first = direction * Tackle.FootStart + side - previous
	local last = direction * reach + side - current
	local offset = last - first
	local c = first:Dot(first) - width * width
	if c <= 0 then
		return if current:Dot(direction) >= -0.12 then Tackle.FootStart else nil
	end
	local a = offset:Dot(offset)
	local b = first:Dot(offset)
	local discriminant = b * b - a * c
	if a < 0.00001 or b >= 0 or discriminant < 0 then
		return nil
	end
	local t = (-b - math.sqrt(discriminant)) / a
	return if t <= 1 then Tackle.FootStart + (reach - Tackle.FootStart) * t else nil
end

local function previousOffset(current: Vector3, previous: Vector3?): Vector3
	return if previous and (previous - current).Magnitude <= Tackle.ApproachLimit then previous else current
end

function Rules.tackleContact(challenger, carrier, ball: Vector3, sliding: boolean, sweep)
	local direction = Math.unit(Math.planar(challenger.actionDirection or challenger.face), challenger.face)
	local side = Vector3.new(-direction.Z, 0, direction.X) * (challenger.actionFoot or 0) * Tackle.FootOffset
	local ballOffset = Math.planar(ball - challenger.pos)
	local ballReach = if sliding then Player.SlidingBallReach else Player.StandingBallReach
	local ballWidth = if sliding then Tackle.SlidingFootWidth else Tackle.StandingFootWidth
	local ballHeight = if sliding then Tackle.SlidingMaxHeight else Tackle.StandingMaxHeight
	local ballEntry
	if ball.Y <= ballHeight then
		ballEntry = footEntry(
			direction,
			side,
			previousOffset(ballOffset, sweep and sweep.ball),
			ballOffset,
			ballReach - ballWidth,
			ballWidth
		)
	end
	local playable = ballEntry ~= nil
	if not carrier then
		return if playable then "clean" else "miss", playable
	end

	local body = Math.planar(carrier.pos - challenger.pos)
	local distance = body.Magnitude
	local bodyReach = if sliding then Player.SlidingBodyReach else Tackle.StandingLegReach
	local bodyWidth = if sliding then Player.SlidingBodyWidth else Player.StandingBodyWidth
	local bodyEntry = footEntry(
		direction,
		side,
		previousOffset(body, if sweep and sweep.carrier == carrier then sweep.body else nil),
		body,
		bodyReach - bodyWidth,
		bodyWidth
	)
	local behind = Math.unit(-body):Dot(carrier.face) < -0.35
	local legsClearlyFirst = bodyEntry and ballEntry and bodyEntry + Player.BallFirstMargin < ballEntry
	local closing = bodyEntry and (challenger.vel - carrier.vel):Dot(direction) or 0
	local reckless = sliding and (behind or closing >= Tackle.RecklessSpeed)
	local contactNeedsCare = if sliding
		then reckless or not playable or legsClearlyFirst
		else behind and carrier.protect
	if bodyEntry and contactNeedsCare and (not ballEntry or ballEntry + Player.BallFirstMargin >= bodyEntry) then
		return "foul", playable, reckless
	end

	local reach = if sliding then Player.SlidingReach else Player.StandingReach
	local resistance = if carrier.protect then 1.8 + carrier.stats.strength * 1.5 else 0
	return if playable
			and distance + resistance
				<= reach + (challenger.stats.defense + (challenger.stats.tackle or challenger.stats.defense)) * 0.5
		then "clean"
		else "miss",
		playable
end

return Rules
