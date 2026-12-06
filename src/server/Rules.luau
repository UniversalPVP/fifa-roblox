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

return Rules
