local AthletePose = {}

local UP = Vector3.yAxis
local HIP_X, HIP_Y = 0.202, -0.65
local SHOULDER_X, SHOULDER_Y = 0.411, 0.459
local UPPER_ARM, LOWER_ARM = 0.644, 0.551
local UPPER_LEG, LOWER_LEG = 0.82, 0.94
local LEG_REACH = UPPER_LEG + LOWER_LEG - 0.009
local BOOT_HEIGHT = 0.134
local ANKLE = Vector3.new(0, 0.13, 0.14)

AthletePose.HipX, AthletePose.HipY = HIP_X, HIP_Y
AthletePose.ShoulderX, AthletePose.ShoulderY = SHOULDER_X, SHOULDER_Y
AthletePose.Height = 2.58
AthletePose.HeadOffset = CFrame.new(0, 0.325, -0.044)
AthletePose.UpperArm = UPPER_ARM
AthletePose.LowerArm = LOWER_ARM
AthletePose.UpperLeg = UPPER_LEG
AthletePose.LowerLeg = LOWER_LEG
AthletePose.BootHeight = BOOT_HEIGHT

function AthletePose.scaleFrame(frame: CFrame, ground: Vector3, factor: number): CFrame
	return CFrame.new(ground + (frame.Position - ground) * factor) * frame.Rotation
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
			* CFrame.Angles(-0.096 - flex * 0.12, side * (0.18 + 0.09 * math.sin(swing)), side * -0.064)
			* CFrame.new(0, -0.08, -0.012)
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

function AthletePose.holdBall(
	torso: CFrame,
	side: number,
	ball: Vector3,
	across: Vector3,
	radius: number,
	weight: number,
	lower: CFrame,
	hand: CFrame
)
	local shoulder = torso * Vector3.new(side * SHOULDER_X, SHOULDER_Y, -0.015)
	local previousWrist = lower * Vector3.new(0, -LOWER_ARM / 2, 0)
	local grip = ball + across * (side * (radius + 0.017)) - torso.LookVector * 0.034
	local reach = grip + lower.UpVector * 0.085 - shoulder
	local offset = previousWrist:Lerp(shoulder + reach, weight) - shoulder
	local distance = math.clamp(offset.Magnitude, 0.19, UPPER_ARM + LOWER_ARM - 0.008)
	local axis = if offset.Magnitude > 0.001 then offset.Unit else -torso.UpVector
	local elbowOut = across * side - torso.LookVector * 0.26 - torso.UpVector * 0.36
	local bend = elbowOut - axis * elbowOut:Dot(axis)
	if bend.Magnitude < 0.001 then
		bend = torso.LookVector - axis * torso.LookVector:Dot(axis)
	end
	local along = (UPPER_ARM ^ 2 - LOWER_ARM ^ 2 + distance ^ 2) / (2 * distance)
	local elbow = shoulder + axis * along + bend.Unit * math.sqrt(math.max(0, UPPER_ARM ^ 2 - along ^ 2))
	local wrist = shoulder + axis * distance
	local upperFrame, lowerFrame = segment(shoulder, elbow, across), segment(elbow, wrist, across)
	local wristFrame = CFrame.new(wrist - lowerFrame.UpVector * 0.085) * lowerFrame.Rotation
	return upperFrame,
		lowerFrame,
		CFrame.new(wristFrame.Position) * hand.Rotation:Lerp(wristFrame.Rotation, weight)
end

function AthletePose.supportDrop(torso: CFrame, facing: CFrame, side: number, shoe: Vector3)
	local hip = torso * Vector3.new(side * HIP_X, HIP_Y, 0)
	local rotation = facing.Rotation * CFrame.Angles(0, side * -0.09, 0)
	local ankle = shoe + rotation:VectorToWorldSpace(ANKLE)
	local offset = ankle - hip
	local vertical = math.sqrt(math.max(0, LEG_REACH ^ 2 - offset.X ^ 2 - offset.Z ^ 2))
	return math.max(0, -offset.Y - vertical)
end

function AthletePose.supportShift(torso: CFrame, facing: CFrame, side: number, shoe: Vector3): Vector3
	local hip = torso * Vector3.new(side * HIP_X, HIP_Y, 0)
	local ankle = shoe + (facing.Rotation * CFrame.Angles(0, side * -0.09, 0)):VectorToWorldSpace(ANKLE)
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
	body: any?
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
