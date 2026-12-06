local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)

local Field, Tune = Constants.Field, Constants.Match
local Restarts = {}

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
		autoAt = readyAt + (if side == "H" then Tune.RestartWait else Tune.AIRestartWait),
	}
end

function Restarts.arrange(match, restart)
	local kind = restart.kind
	local taker, point = restart.taker, restart.point
	local attack = match.attackDir(restart.side)
	local forward = Vector3.xAxis * attack
	local inward = -Vector3.zAxis * math.sign(point.Z)
	local direction = if kind == "Touch" or kind == "Corner"
		then Math.unit(forward * (if kind == "Corner" then -0.22 else 0.35) + inward * 0.92)
		else forward
	taker.pos, taker.face = point - direction * (if kind == "Touch" then 1.05 else 1.15), direction
	for _, actor in match.actors do
		if actor.sentOff then
			continue
		end
		actor.vel, actor.intent, actor.sprint, actor.protect, actor.jockey =
			Vector3.zero, Vector3.zero, false, false, false
		if actor == taker then
			continue
		end
		local opponent = actor.side ~= restart.side
		local spot = fieldPoint(actor.pos)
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
				spot = Math.point(attack * (Field.HalfLength - 0.4), 0)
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
	end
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
	return "pass", 0.31
end

return Restarts
