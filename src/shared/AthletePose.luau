--!native
local AthletePose = {}

local UP = Vector3.yAxis
local HIP_X, HIP_Y = 0.202, -0.65
local SHOULDER_X, SHOULDER_Y = 0.411, 0.459
local UPPER_ARM, LOWER_ARM = 0.644, 0.551
local UPPER_LEG, LOWER_LEG = 0.82, 0.94
local WRIST = Vector3.new(0, 0.08, 0.012)
local LEG_REACH = UPPER_LEG + LOWER_LEG - 0.009
local BOOT_HEIGHT = 0.134
local ANKLE = Vector3.new(0, 0.13, 0.14)

AthletePose.HipX, AthletePose.HipY = HIP_X, HIP_Y
AthletePose.ShoulderX, AthletePose.ShoulderY = SHOULDER_X, SHOULDER_Y
AthletePose.Height = 2.58
AthletePose.HeadOffset = CFrame.new(0, 0.269, -0.065)
AthletePose.UpperArm = UPPER_ARM
AthletePose.LowerArm = LOWER_ARM
AthletePose.Wrist = WRIST
AthletePose.UpperLeg = UPPER_LEG
AthletePose.LowerLeg = LOWER_LEG
AthletePose.BootHeight = BOOT_HEIGHT

function AthletePose.scaleFrame(frame: CFrame, ground: Vector3, factor: number): CFrame
	return frame + (frame.Position - ground) * (factor - 1)
end

local function segment(first, last, side)
	local up = (first - last).Unit
	local right = side - up * side:Dot(up)
	if right.Magnitude < 0.001 then
		right = UP:Cross(up)
	end
	return CFrame.fromMatrix((first + last) / 2, right.Unit, up)
end

function AthletePose.arm(torso: CFrame, side: number, swing: number, spread: number, flex: number)
	-- The collarbone rises during reach and follows the arm forward.
	local lift = math.max(0, 1 - math.cos(spread) * math.cos(swing)) * 0.039
	local shoulder = torso
		* CFrame.new(side * (SHOULDER_X - lift * 0.27), SHOULDER_Y + lift, -0.015 - 0.034 * math.sin(swing))
		* CFrame.Angles(swing, -side * 0.07, side * spread)
	local elbow = shoulder * CFrame.new(0, -UPPER_ARM, 0) * CFrame.Angles(flex, side * 0.10, side * -0.045)
	local wrist = elbow * CFrame.new(0, -LOWER_ARM, 0)
	return shoulder * CFrame.new(0, -UPPER_ARM / 2, 0),
		elbow * CFrame.new(0, -LOWER_ARM / 2, 0),
		wrist
			* CFrame.Angles(
				-0.058 - flex * 0.082 + 0.045 * math.sin(swing),
				side * (0.12 + 0.095 * math.sin(swing)),
				-side * (0.044 + 0.038 * math.cos(swing))
			)
			* CFrame.new(-WRIST)
end

-- Reach a point on the body while keeping both arm lengths and the wrist continuous.
function AthletePose.fitArm(body, torso, side, upper, lower, palm)
	if not body then
		return upper, lower, palm
	end
	-- Keep the measured shoulder socket. Move elbow and wrist together
	-- along the humerus, without scaling the hand or the elbow pivot.
	local shift = torso.RightVector * (side * body.shoulder)
	local extension = shift - upper.UpVector * body.arm
	return upper + shift, lower + extension, palm + extension
end

function AthletePose.reachHand(torso, side, grip, weight, upper, lower, hand)
	local shoulder = upper * Vector3.new(0, UPPER_ARM / 2, 0)
	local elbow = upper * Vector3.new(0, -UPPER_ARM / 2, 0)
	local wrist = lower * Vector3.new(0, -LOWER_ARM / 2, 0)
	local offset = wrist:Lerp(grip + lower.UpVector * 0.08, weight) - shoulder
	local axis = offset.Unit
	local distance = math.clamp(offset.Magnitude, 0.12, UPPER_ARM + LOWER_ARM - 0.006)
	local across = torso.RightVector
	local pole = (elbow - shoulder):Lerp(
		across * side * 0.62 - torso.LookVector * 0.12 - torso.UpVector * 0.45,
		weight
	)
	local bend = pole - axis * pole:Dot(axis)
	if bend.Magnitude < 0.001 then
		bend = torso.LookVector - axis * torso.LookVector:Dot(axis)
	end
	local along = (UPPER_ARM ^ 2 - LOWER_ARM ^ 2 + distance ^ 2) / (2 * distance)
	local joint = shoulder + axis * along + bend.Unit * math.sqrt(math.max(0, UPPER_ARM ^ 2 - along ^ 2))
	local tip = shoulder + axis * distance
	local a = segment(shoulder, joint, upper.RightVector:Lerp(across, weight))
	local b = segment(joint, tip, lower.RightVector:Lerp(across, weight))
	return a, b, b * lower:ToObjectSpace(hand)
end

-- A grip solves to the *inside* of the hand. The wrist stays pinned to C1
-- through the blend. The arm is fitted to the costume once, by fitArm below.
function AthletePose.holdBall(
	torso: CFrame,
	side: number,
	ball: Vector3,
	across: Vector3,
	radius: number,
	weight: number,
	upper: CFrame,
	lower: CFrame,
	hand: CFrame,
	body,
	pad: number,
	overhead: boolean?
)
	if weight <= 0 then
		return upper, lower, hand
	end
	local sleeve = if body then body.arm else 0
	local shift = if body then torso.RightVector * (side * body.shoulder) else Vector3.zero
	local correction = shift - upper.UpVector * sleeve
	local shoulder = upper * Vector3.new(0, UPPER_ARM / 2, 0) + shift
	local previous = lower * Vector3.new(0, -LOWER_ARM / 2, 0) + correction
	local length = UPPER_ARM + sleeve
	local outward = across * side
	local grip = ball + outward * (radius + pad)
	local pole = (-upper.UpVector * length):Lerp(
		outward * 0.265 - torso.LookVector * 0.49 - torso.UpVector * 0.54, weight
	)
	local tangent = grip - shoulder
	tangent -= across * tangent:Dot(across)
	tangent = if tangent.Magnitude > 0.03 then tangent.Unit else torso.LookVector
	-- The old fixed pole became parallel to the raised arm just before
	-- release. Keep a consistent forward bend throughout the overhead arc.
	if overhead then
		local guide = tangent:Cross(across) + outward * 0.40
		pole = (-upper.UpVector):Lerp(guide, weight)
	end
	local elbow, wrist, palm
	-- A second solve lets the fingers follow the forearm along the tangent,
	-- even when the ball moves from the chest over the player's forehead.
	for pass = 1, 2 do
		local aim = CFrame.fromMatrix(Vector3.zero, across, -tangent)
		palm = hand.Rotation:Lerp(aim, weight)
		local offset = previous:Lerp(grip + aim:VectorToWorldSpace(WRIST), weight) - shoulder
		local dist = math.clamp(offset.Magnitude, 0.13, length + LOWER_ARM - 0.002)
		local axis = if offset.Magnitude > 0.001 then offset.Unit else -torso.UpVector
		local bend = pole - axis * pole:Dot(axis)
		if bend.Magnitude < 0.001 then
			bend = if math.abs(axis:Dot(across)) < 0.9 then axis:Cross(across) else axis:Cross(torso.UpVector)
		end
		local along = (length ^ 2 - LOWER_ARM ^ 2 + dist ^ 2) / (2 * dist)
		elbow = shoulder + axis * along + bend.Unit * math.sqrt(math.max(0, length ^ 2 - along ^ 2))
		wrist = shoulder + axis * dist
		if pass == 1 then
			local line = wrist - elbow
			line -= across * line:Dot(across)
			if line.Magnitude > 0.04 then
				tangent = line.Unit
			end
		end
	end
	local a = segment(shoulder, elbow, upper.RightVector:Lerp(across, weight))
	local b = segment(elbow, wrist, lower.RightVector:Lerp(across, weight))
	local extension = shift - a.UpVector * sleeve
	return a - shift + a.UpVector * (sleeve / 2),
		b - extension,
		CFrame.new(wrist - extension) * palm * CFrame.new(-WRIST)
end

local plantedAnkle = {
	[-1] = CFrame.Angles(0, 0.09, 0):VectorToWorldSpace(ANKLE),
	[1] = CFrame.Angles(0, -0.09, 0):VectorToWorldSpace(ANKLE),
}

function AthletePose.supportDrop(torso: CFrame, facing: CFrame, side: number, shoe: Vector3)
	local hip = torso * Vector3.new(side * HIP_X, HIP_Y, 0)
	local ankle = shoe + facing:VectorToWorldSpace(plantedAnkle[side])
	local offset = ankle - hip
	local vertical = math.sqrt(math.max(0, LEG_REACH ^ 2 - offset.X ^ 2 - offset.Z ^ 2))
	return math.max(0, -offset.Y - vertical)
end

function AthletePose.supportShift(torso: CFrame, facing: CFrame, side: number, shoe: Vector3): Vector3
	local hip = torso * Vector3.new(side * HIP_X, HIP_Y, 0)
	local ankle = shoe + facing:VectorToWorldSpace(plantedAnkle[side])
	local offset = ankle - hip
	local plane = Vector3.new(offset.X, 0, offset.Z)
	local distance = plane.Magnitude
	local vertical = math.max(0, -offset.Y - 0.29)
	local reach = math.sqrt(math.max(0, (LEG_REACH - 0.035) ^ 2 - vertical ^ 2))
	return if distance > reach then plane * (math.min(distance - reach, 0.42) / distance) else Vector3.zero
end

function AthletePose.leg(
	torso: CFrame,
	facing: CFrame,
	side: number,
	shoe: Vector3,
	tilt: number,
	inward: number,
	shoeFacing: CFrame?,
	body: any?,
	kneeGuide: Vector3?
)
	local across = facing.RightVector
	local forward = facing.LookVector
	local hip = torso * Vector3.new(side * HIP_X, HIP_Y, 0)
	local bootRotation = (shoeFacing or facing).Rotation * CFrame.Angles(tilt, side * inward, 0)
	local ankleOffset = bootRotation:VectorToWorldSpace(ANKLE)
	local soleReach = if tilt < 0 then 0.341 else 0.302
	local ground = facing.Position.Y + BOOT_HEIGHT * math.cos(tilt) + soleReach * math.abs(math.sin(tilt))
	shoe = Vector3.new(shoe.X, math.max(ground, shoe.Y), shoe.Z)
	local offset = shoe + ankleOffset - hip
	local length = offset.Magnitude
	if length > LEG_REACH then
		-- Preserve shoe height first so a long step shortens before the sole leaves the ground.
		local vertical = math.clamp(offset.Y, -LEG_REACH, LEG_REACH)
		local plane = Vector3.new(offset.X, 0, offset.Z)
		local available = math.sqrt(math.max(0, LEG_REACH ^ 2 - vertical ^ 2))
		offset = (if plane.Magnitude > 0.001 then plane.Unit * available else Vector3.zero) + UP * vertical
		length = offset.Magnitude
	end
	local axis = if length > 0.001 then offset / length else -UP
	local distance = math.max(length, 0.24)
	-- The knee follows the toe, with a small outward bias to avoid crossing on lateral steps.
	local kneeDirection = forward + across * side * 0.11
	local bend = kneeDirection - axis * kneeDirection:Dot(axis)
	-- The captured femur is a pole, never a second target for the foot.
	-- Project it onto the knee plane. Fade to the toe near extension, when
	-- the measured plane becomes ill-conditioned or points behind the knee.
	if kneeGuide then
		local pole = kneeGuide - axis * kneeGuide:Dot(axis)
		local size = pole.Magnitude
		if size > 0.001 and bend.Magnitude > 0.001 then
			local aligned = pole.Unit:Dot(bend.Unit)
			local lock = math.clamp((size - 0.035) * 5, 0, 1)
			local weight = math.min(1, kneeGuide.Magnitude) * lock * math.clamp(aligned * 2.5, 0, 1)
			bend = bend.Unit:Lerp(pole.Unit, weight)
		end
	end
	if bend.Magnitude < 0.001 then
		bend = across - axis * across:Dot(axis)
	end
	local offsetLength = if body then body.leg else 0
	local upper, lower = UPPER_LEG + offsetLength, LOWER_LEG - offsetLength
	local height = (upper ^ 2 - lower ^ 2 + distance ^ 2) / (2 * distance)
	local knee = hip + axis * height + bend.Unit * math.sqrt(math.max(0, upper ^ 2 - height ^ 2))
	local ankle = hip + axis * distance
	local boot = CFrame.new(ankle - ankleOffset) * bootRotation
	local thigh, shin = segment(hip, knee, across), segment(knee, ankle, across)
	-- The motor offsets are also used by network decoding and playback.
	-- Keep C1 fixed, move the driver origin to preserve that attachment.
	return thigh + thigh.UpVector * (offsetLength * 0.5), shin - shin.UpVector * (offsetLength * 0.5), boot
end

return table.freeze(AthletePose)
