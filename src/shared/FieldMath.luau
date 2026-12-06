local FieldMath = {}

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

return FieldMath
