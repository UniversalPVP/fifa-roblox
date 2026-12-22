-- Match presentation only. The server still owns the scorer, event, camera
-- window, partner's hand target, card decision, and all restart positions.
local Shared = game:GetService("ReplicatedStorage").PleinAxe
local Pose = require(Shared.AthletePose)
local Pack = require(Shared.SoccerPack)
local Scene = {}
local UP = Vector3.yAxis
local ANKLE = Vector3.new(0, 0.13, 0.14)
local KNEEL = CFrame.Angles(0, math.pi, 0)
local shots = { fistPump = 12, victoryArms = 13, celebrationJump = 14 }

local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- Keep the capture envelope bound to the selected emote, even if the player
-- changes the emote after the scorer has started moving. Give control back
-- before the two palms meet. A salute remains the game's own salute.
function Scene.goal(scene, actor, time, pose)
	local shot = shots[actor.action]
	local start = actor.actionStart
	if not start or start < scene.at then
		return
	end
	local paired = scene.pair and not scene.lateChoice
	local fade = 1
	-- A manual choice can interrupt the knee slide while the hips are low.
	-- Release the existing take before the new gesture takes over. The first
	-- pose after the choice then continues from the same body orientation.
	if start > scene.at and shots[scene.openingAction] then
		if actor.action == scene.openingAction then
			start = scene.at
		else
			local release = math.min(0.20, start - scene.at)
			if time < start + release then
				fade = 1 - smooth((time - start) / release)
				shot, start, paired = shots[scene.openingAction], scene.at, scene.pair ~= nil
			else
				start += release
			end
		end
	end
	if not shot then
		return
	end
	local duration = scene.at + (if paired then 1.68 else scene.duration) - start
	local t = (time - start) / duration
	if t <= 0 or t >= 1 then
		return
	end
	pose.soccerScene = shot
	pose.soccerTime = t
	pose.soccerAt = time
	pose.soccerBlend = fade * smooth(t / 0.125) * smooth((1 - t) / (if shot == 12 then 0.31 else 0.23))
end

-- Compress the held poses most, retaining the take-off and landing beats.
local function phase(id, t)
	if id == 12 then
		if t < 0.36 then
			return t * (0.25 / 0.36)
		elseif t < 0.64 then
			return 0.25 + (t - 0.36) * (0.49 / 0.28)
		end
		return 0.74 + (t - 0.64) * (0.26 / 0.36)
	end
	return t
end

local function limb(frame, up, across, weight)
	local lateral = across - up * up:Dot(across)
	if lateral.Magnitude < 0.01 then
		lateral = frame.LookVector:Cross(up)
	end
	local target = CFrame.fromMatrix(Vector3.zero, lateral.Unit, up)
	return frame.Rotation:Lerp(target, weight)
end

-- Work from hip, knee and toe directions rather than importing body lengths.
-- The knee slide uses both knees as possible support points. The jump only
-- unlocks the floor between the captured takeoff and landing.
local function leg(f, side, index, s, basis, body, w)
	local hip = f[1] * Vector3.new(side * Pose.HipX, Pose.HipY, 0)
	local thigh = basis:VectorToWorldSpace(if side < 0 then s.leftKnee else s.rightKnee).Unit
	local shin = basis:VectorToWorldSpace(if side < 0 then s.leftShin else s.rightShin).Unit
	local toe = basis:VectorToWorldSpace(if side < 0 then s.leftToe else s.rightToe).Unit
	local across = (basis.Rotation * s.torso).RightVector
	local top = limb(f[index + 3], -thigh, across, w)
	local low = limb(f[index + 6], -shin, across, w)
	-- On the knee slide both toes point straight down before sweeping
	-- behind the ankles. Projecting on the pitch would flip the boots.
	local shoeRight = (across - toe * toe:Dot(across)).Unit
	local shoeTarget = CFrame.fromMatrix(Vector3.zero, shoeRight, shoeRight:Cross(toe), -toe)
		* CFrame.Angles(0.39, 0, 0)
	local shoe = f[index + 8].Rotation:Lerp(shoeTarget, w)
	local variation = if body then body.leg else 0
	local knee = hip - top.UpVector * (Pose.UpperLeg + variation)
	local ankle = knee - low.UpVector * (Pose.LowerLeg - variation)
	f[index + 3] = top + hip - top.UpVector * (Pose.UpperLeg * 0.5)
	f[index + 6] = low + knee - low.UpVector * (Pose.LowerLeg * 0.5)
	local boot = ankle - shoe:VectorToWorldSpace(ANKLE)
	f[index + 8] = shoe + boot
	local sole = boot.Y
		- Pose.BootHeight * math.abs(shoe.UpVector.Y)
		- math.abs(shoe.LookVector.Y) * 0.33
		- math.abs(shoe.RightVector.Y) * 0.11
	return math.min(sole, knee.Y - 0.145)
end

function Scene.apply(visual, position, basis, reaction, body)
	local f = visual.frames
	local id, w = reaction.soccerScene, reaction.soccerBlend
	local t = phase(id, reaction.soccerTime)
	-- The knees in 12 travel along -Z in Rokoko coordinates.
	basis = if id == 12 then basis * KNEEL else basis
	local s = Pack.at(id, Pack.length(id) * t, false, visual.sceneBuffer)
	visual.sceneBuffer = s
	local torso = f[1]
	local hip = torso * Vector3.new(0, Pose.HipY, 0)
	local origin = hip:Lerp(position + UP * s.hip.Y, w)
	local rotation = torso.Rotation:Lerp(basis.Rotation * s.torso, w)
	f[1] = rotation + origin - rotation.UpVector * Pose.HipY
	local left = leg(f, -1, 1, s, basis, body, w)
	local right = leg(f, 1, 2, s, basis, body, w)
	local air = 0
	if id == 14 then
		local jump = math.clamp((s.frame - 64) / 32, 0, 1)
		air = 4 * jump * (1 - jump) * 0.40 * w
	end
	local height = position.Y + air - math.min(left, right)
	local lift = UP * (if height > 0 then height else height * w)
	for _, i in { 1, 4, 5, 7, 8, 9, 10 } do
		f[i] += lift
	end
	local delta = f[1] * torso:Inverse()
	local head = delta * f[15]
	local up = basis:VectorToWorldSpace(s.up).Unit
	local look = limb(head, up, (basis.Rotation * s.torso).RightVector, w)
	f[15] = CFrame.new((f[1] * CFrame.new(0, 0.64, 0)).Position) * look * Pose.HeadOffset
	local dt = reaction.soccerAt - (visual.palmTime or reaction.soccerAt)
	local palms = visual.scenePalms or {}
	visual.palmTime, visual.scenePalms = reaction.soccerAt, palms
	for i = 1, 2 do
		f[i + 1], f[i + 10], f[i + 12] = Pack.upper(
			s,
			basis,
			f[1],
			if i == 1 then -1 else 1,
			delta * f[i + 1],
			delta * f[i + 10],
			delta * f[i + 12],
			w
		)
		-- A nearly straight overhead reach makes the roll of the forearm
		-- unstable. Transport the wrist with the corrected elbow rotation.
		local fore = f[i + 10]
		local prev = palms[i + 2]
		if prev and dt > 0 and dt < 0.12 then
			local _, angle = prev:ToObjectSpace(fore.Rotation):ToAxisAngle()
			if angle > 18 * dt then
				local turn = prev:Lerp(fore.Rotation, 18 * dt / angle)
				local elbow = fore.Position + fore.UpVector * (Pose.LowerArm * 0.5)
				local fixed = CFrame.new(elbow - turn.UpVector * (Pose.LowerArm * 0.5)) * turn
				f[i + 12] = fixed * fore:ToObjectSpace(f[i + 12])
				f[i + 10] = fixed
			end
		end
		palms[i + 2] = f[i + 10].Rotation
		local hand = f[i + 12]
		if palms[i] and dt > 0 and dt < 0.12 then
			local _, angle = palms[i]:ToObjectSpace(hand.Rotation):ToAxisAngle()
			local step = 18 * dt
			if angle > step then
				local limited = palms[i]:Lerp(hand.Rotation, step / angle)
				f[i + 12] = CFrame.new(hand * Pose.Wrist) * limited * CFrame.new(-Pose.Wrist)
			end
		end
		palms[i] = f[i + 12].Rotation
	end
end

return table.freeze(Scene)
