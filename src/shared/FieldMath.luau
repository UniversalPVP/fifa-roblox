local Constants = require(script.Parent.Constants)

local FieldMath = {}
local FreeKick = Constants.SetPiece.FreeKick

function FieldMath.planar(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

function FieldMath.unit(vector: Vector3, fallback: Vector3?): Vector3
	if vector.Magnitude > 0.0001 then
		return vector.Unit
	end
	return fallback or Vector3.zero
end

function FieldMath.limit(vector: Vector3, maximum: number): Vector3
	if vector.Magnitude > maximum then
		return vector.Unit * maximum
	end
	return vector
end

function FieldMath.point(x: number, z: number): Vector3
	return Vector3.new(x, 0, z)
end

function FieldMath.finite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

function FieldMath.penaltyPulse(age: number, period: number): number
	return 0.5 + 0.5 * math.cos(2 * math.pi * math.max(age, 0) / period)
end

function FieldMath.penaltyAim(direction: Vector3, attack: number): number
	return math.clamp(direction.Z * attack, -1, 1)
end

function FieldMath.penaltyDirection(origin: Vector3, attack: number, aim: number): Vector3
	local field = Constants.Field
	local z = aim * (field.GoalHalfWidth - Constants.SetPiece.PenaltyAimInset) * attack
	return FieldMath.unit(
		FieldMath.point(attack * field.HalfLength, z) - FieldMath.planar(origin),
		Vector3.xAxis * attack
	)
end

function FieldMath.penaltyGrade(pulse: number): string
	local piece = Constants.SetPiece
	return if pulse <= piece.PenaltyPerfectRadius
		then "Perfect"
		elseif pulse <= piece.PenaltyAcceptableRadius then "Good"
		else "Off"
end

function FieldMath.freeKickAim(facing: Vector3, lateral: number): Vector3
	local forward = FieldMath.unit(FieldMath.planar(facing), Vector3.xAxis)
	local angle = FreeKick.AimAngle * math.clamp(lateral, -1, 1)
	return forward * math.cos(angle) + Vector3.new(-forward.Z, 0, forward.X) * math.sin(angle)
end

function FieldMath.freeKickLateral(facing: Vector3, wanted: Vector3): number
	local forward = FieldMath.unit(FieldMath.planar(facing), Vector3.xAxis)
	local direction = FieldMath.unit(FieldMath.planar(wanted), forward)
	local side = direction:Dot(Vector3.new(-forward.Z, 0, forward.X))
	return math.clamp(math.atan2(side, direction:Dot(forward)) / FreeKick.AimAngle, -1, 1)
end

function FieldMath.freeKickWallLift(jumpAt: number?, time: number): number
	if not jumpAt then
		return 0
	end
	local phase = math.clamp((time - jumpAt) / FreeKick.WallJumpTime, 0, 1)
	return FreeKick.WallJumpHeight * 4 * phase * (1 - phase)
end

return FieldMath
