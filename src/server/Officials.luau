local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.PleinAxe
local AthletePose = require(Shared.AthletePose)
local SoccerPack = require(Shared.SoccerPack)
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)
local FootballerModel = require(Shared.FootballerModel)
local Arena = require(script.Parent.Arena)
local RefereeReactions = require(script.Parent.RefereeReactions)

local Field, Tune = Constants.Field, Constants.Match
local SIDE_LINE = Field.HalfWidth + 2.0
local TRACK_INTERVAL = 0.125

local CENTER_SHIRT = Color3.fromRGB(46, 226, 205)
local ASSISTANT_SHIRT = Color3.fromRGB(98, 204, 183)
local TRIM = Color3.fromRGB(18, 30, 43)
local WHITE = Color3.fromRGB(243, 244, 237)
local STEEL = Color3.fromRGB(141, 160, 164)
local FLAG_YELLOW = Color3.fromRGB(255, 222, 42)
local FLAG_ORANGE = Color3.fromRGB(246, 94, 40)
local RED = Color3.fromRGB(239, 51, 56)

local Officials = {}
Officials.__index = Officials

local gesturePoses = {
	Point = { swing = 1.52, spread = 0.18, flex = 0.10 },
	Whistle = { swing = 1.17, spread = -1.23, flex = 1.10 },
	-- The capture ends with the hand down. Blend the next signal from there.
	Card = { swing = 0.06, spread = 0.11, flex = 0.19 },
	Warn = { swing = 0.62, spread = -0.07, flex = 0.98 },
	Calm = { swing = 1.08, spread = 0.64, flex = 0.43 },
	Advantage = { swing = 1.42, spread = 0.31, flex = 0.15 },
	FlagUp = { swing = 2.89, spread = 0.21, flex = 0.17 },
	FlagSide = { swing = 1.45, spread = 0.16, flex = 0.15 },
	FlagLow = { swing = 0.65, spread = 0.23, flex = 0.12 },
}
local gestureHold = {
	Whistle = 0.64,
	Card = 2.15,
	Point = 2.4,
	Warn = 1.2,
	Calm = 1.2,
	Advantage = 1.2,
	FlagUp = 2.4,
	FlagSide = 2.4,
	FlagLow = 2.4,
}

local function accessory(
	parent: Instance,
	anchor: BasePart,
	name: string,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	scale: number
)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size * scale
	part.CFrame = anchor.CFrame * (CFrame.new(offset.Position * scale) * offset.Rotation)
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Massless = true
	part.Parent = parent

	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = anchor, part
	weld.Parent = part
	return part
end

local function putFlag(add, side: number)
	local grip = CFrame.new(-side * 0.024, 0.018, -0.094) * CFrame.Angles(-0.09, 0, -side * 0.12)
	add("Hampe du drapeau", Vector3.new(0.061, 0.99, 0.061), grip * CFrame.new(0, -0.38, 0), STEEL)
	add("Poignée du drapeau", Vector3.new(0.10, 0.245, 0.095), grip, TRIM)
	for x = 0, 1 do
		for y = 0, 1 do
			add(
				"Drapeau",
				Vector3.new(0.34, 0.27, 0.037),
				grip * CFrame.new(side * (0.17 + 0.34 * x), -0.73 + 0.27 * y, (x + y) * 0.008),
				if (x + y) % 2 == 0 then FLAG_YELLOW else FLAG_ORANGE
			)
		end
	end
end

local function adjustArm(visual, index, pose, blend)
	if blend <= 0.002 or not pose then
		return
	end
	local torso = visual.frames[1]
	local side = if index == 1 then -1 else 1
	local upper = visual.frames[index + 1]
	local forearm = visual.frames[index + 10]
	local swing, _, roll = torso:ToObjectSpace(upper):ToEulerAnglesXYZ()
	local flex = upper:ToObjectSpace(forearm):ToEulerAnglesXYZ()
	-- Interpolate angles before solving so the elbow and wrist remain connected.
	visual.frames[index + 1], visual.frames[index + 10], visual.frames[index + 12] = AthletePose.arm(
		torso,
		side,
		swing + (pose.swing - swing) * blend,
		roll * side + (pose.spread - roll * side) * blend,
		flex + (pose.flex - flex) * blend
	)
end

local function adjustArms(official, visual)
	if official.cardTake then
		local basis = CFrame.lookAt(official.pos, official.pos + official.face)
		local f = visual.frames
		for i = 1, 2 do
			f[i + 1], f[i + 10], f[i + 12] = SoccerPack.upper(
				official.cardTake,
				basis,
				f[1],
				2 * i - 3,
				f[i + 1],
				f[i + 10],
				f[i + 12],
				official.cardWeight
			)
		end
	else
		adjustArm(visual, official.handIndex, official.armPose, official.gestureBlend)
		adjustArm(visual, 3 - official.handIndex, official.supportPose, official.supportBlend)
	end
	local lookAt = official.lookAt
	if lookAt then
		local head = visual.frames[15]
		local toward = head:VectorToObjectSpace(Math.planar(lookAt - head.Position))
		if toward.Magnitude > 0.1 then
			local yaw = math.atan2(-toward.X, -toward.Z)
			visual.frames[15] = head * CFrame.Angles(0, math.clamp(yaw, -0.31, 0.31), 0)
		end
	end
end

local function makeOfficial(folder: Folder, name: string, index: number, flank: number, skin: Color3, hair: Color3)
	local handIndex = if flank < 0 then 1 else 2
	local byline = flank ~= 0
	local visual = Arena.spawnFootballer({ footballers = folder }, {
		id = name,
		name = name,
		number = index,
		keeper = false,
		official = true,
		color = if byline then ASSISTANT_SHIRT else CENTER_SHIRT,
		accent = TRIM,
		skin = skin,
		hair = hair,
		foot = if handIndex == 1 then "G" else "D",
		hairStyle = if flank == 0 then 1 elseif flank > 0 then 3 else 2,
	})
	local model, torso = visual.model, visual.root
	local size = visual.scale or 1
	model:SetAttribute("Official", if flank == 0 then "Referee" else "Assistant")

	for _, item in torso:GetChildren() do
		if item:IsA("SurfaceGui") then
			item:Destroy()
		end
	end
	local breadth = model:GetAttribute("RigBreadth") or 1
	local function chest(label, dimensions, x, y, depth, color)
		local surface = FootballerModel.chestFrame(breadth, x, y)
		return accessory(model, torso, label, dimensions, surface * CFrame.new(0, 0, depth), color, size)
	end
	local palm = visual.hands[handIndex]
	local function held(label, dimensions, offset, color)
		return accessory(model, palm, label, dimensions, offset, color, size)
	end
	chest("Écusson arbitral", Vector3.new(0.147, 0.134, 0.026), -0.19, 0.27, 0.005, TRIM)
	chest("Bandeau arbitral", Vector3.new(0.119, 0.028, 0.021), -0.19, 0.29, -0.012, WHITE)
	chest("Poche intérieure", Vector3.new(0.179, 0.125, 0.032), 0.191, 0.20, 0.009, TRIM)
	chest("Rabat", Vector3.new(0.179, 0.028, 0.028), 0.191, 0.262, -0.008, WHITE)

	local card, whistle
	if not byline then
		chest("Cordelettes", Vector3.new(0.037, 0.21, 0.032), 0, 0.33, 0.005, TRIM)
		accessory(
			model,
			visual.forearms[1],
			"Montre de l’arbitre",
			Vector3.new(0.28, 0.10, 0.298),
			CFrame.new(0, -0.184, 0),
			TRIM,
			size
		)
		card = held(
			"Carton disciplinaire",
			Vector3.new(0.38, 0.51, 0.042),
			CFrame.new(0.028, -0.30, -0.082) * CFrame.Angles(0.05, 0, -0.13),
			FLAG_YELLOW
		)
		card.Transparency = 1
		whistle = held("Sifflet", Vector3.new(0.13, 0.18, 0.10), CFrame.new(0, -0.08, -0.095), TRIM)
		whistle.Transparency = 1
	else
		putFlag(held, if handIndex == 1 then -1 else 1)
	end

	local official = {
		visual = visual,
		flank = flank,
		pos = Vector3.zero,
		vel = Vector3.zero,
		face = Vector3.xAxis,
		target = Vector3.zero,
		aim = Vector3.xAxis,
		gesture = nil,
		gestureBlend = 0,
		supportBlend = 0,
		card = card,
		whistle = whistle,
		cardColor = nil,
		handIndex = handIndex,
		armPose = { swing = 0, spread = 0, flex = 0 },
	}
	official.motion = {
		adjustArms = function(rig)
			adjustArms(official, rig)
		end,
	}
	return official
end

function Officials.new(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Officiels"
	folder.Parent = parent

	local center = makeOfficial(folder, "Arbitre", 2, 0, Color3.fromRGB(124, 77, 52), Color3.fromRGB(28, 26, 27))
	local near =
		makeOfficial(folder, "Assistant bas", 3, 1, Color3.fromRGB(211, 155, 117), Color3.fromRGB(37, 26, 23))
	local far =
		makeOfficial(folder, "Assistant haut", 4, -1, Color3.fromRGB(237, 191, 157), Color3.fromRGB(154, 97, 45))
	return setmetatable(
		{ center = center, near = near, far = far, all = { center, near, far }, nextUpdate = 0 },
		Officials
	)
end

local function playingCenterTarget(match): Vector3
	local ball = Math.planar(match.ball.pos + Math.limit(Math.planar(match.ball.vel) * 0.18, 12))
	local direction = if match.ball.owner
		then match.attackDir(match.ball.owner.side)
		elseif math.abs(match.ball.vel.X) > 5 then math.sign(match.ball.vel.X)
		else match.attackDir("H")
	local offset = 14 * direction
	local x = math.clamp(ball.X - offset, -Field.HalfLength + 5, Field.HalfLength - 5)
	local z = ball.Z * 0.73 - ball.X * 0.19 - 8

	for _, actor in match.actors do
		if not actor.sentOff and math.abs(actor.pos.X - x) < 5.2 then
			local lateral = z - actor.pos.Z
			if math.abs(lateral) < 5.2 then
				z = actor.pos.Z + (if lateral < 0 then -5.2 else 5.2)
			end
		end
	end
	return Math.point(x, math.clamp(z, -Field.HalfWidth + 6, Field.HalfWidth - 6))
end

local function offsideLine(match, flank: number): number
	local defenders = if match.attackDir("H") == -flank then match.home else match.away
	local first, second = 0, 0
	for _, actor in defenders do
		if not actor.sentOff then
			local x = actor.pos.X * flank
			if x > first then
				second, first = first, x
			elseif x > second then
				second = x
			end
		end
	end
	return math.max(second, match.ball.pos.X * flank)
end

local function cardColor(match)
	local restart = match.restart
	if restart.card == "Red" or string.find(match.message or "", "Carton rouge", 1, true) then
		return RED
	elseif restart.card == "Yellow" or string.find(match.message or "", "Carton jaune", 1, true) then
		return FLAG_YELLOW
	end
	return nil
end

local function towardParticipants(center, decision)
	local victim = decision.victimPoint or decision.foulPoint or decision.point
	local offender = decision.offenderPoint or victim
	local meeting = victim:Lerp(offender, 0.5)
	local approach = Math.unit(center.pos - meeting, -Vector3.zAxis)
	local gathering = meeting + approach * (if decision.exchange then 2.65 else 4.2)
	if decision.kind == "Offside" then
		local direction = decision.direction
		gathering = meeting - Vector3.xAxis * direction * 5 + Vector3.zAxis * (if approach.Z < 0 then -5 else 5)
	elseif decision.exchange and (victim - offender).Magnitude > 0.1 then
		local across = Math.unit(Math.planar(victim - offender))
		local flank = Vector3.new(-across.Z, 0, across.X)
		gathering = meeting + flank * (if approach:Dot(flank) < 0 then -1.7 else 1.7)
	end
	return Math.point(
		math.clamp(gathering.X, -Field.HalfLength + 3, Field.HalfLength - 3),
		math.clamp(gathering.Z, -Field.HalfWidth + 3, Field.HalfWidth - 3)
	),
		offender,
		meeting
end

local function decisionTarget(center, decision, age)
	if decision.kind == "Advantage" then
		if age < decision.duration - 0.18 then
			center.gesture, center.supportGesture = "Advantage", "Advantage"
			center.aim = Math.unit(Vector3.xAxis * decision.direction, center.face)
			center.lookAt = decision.victim and decision.victim.pos or decision.victimPoint
		end
		return
	end

	local approach, offender, meeting = towardParticipants(center, decision)
	center.target = approach
	center.lookAt = meeting
	center.aim = Math.unit(meeting - center.pos, center.face)
	if age >= decision.duration - 0.12 then
		return
	end
	local stage = RefereeReactions.stage(decision, age)
	if age <= Tune.DecisionWhistleTime + 0.10 then
		center.gesture = "Whistle"
		center.lookAt = nil
	elseif stage == "Settle" then
		center.gesture, center.supportGesture = "Calm", "Calm"
	elseif stage == "Card" then
		center.gesture = "Card"
		center.cardColor = if decision.card == "Red" then RED else FLAG_YELLOW
		center.aim = Math.unit(offender - center.pos, center.face)
		center.lookAt = offender
	elseif stage == "Warning" then
		center.gesture = "Warn"
		center.aim = Math.unit(offender - center.pos, center.face)
		center.lookAt = offender
	elseif stage ~= "Appeal" or not decision.exchange then
		center.gesture = "Point"
		center.aim = if decision.kind == "Penalty"
			then Math.unit(decision.point - center.pos, center.aim)
			else Vector3.xAxis * decision.direction
	end
end

function Officials:targets(match, decision, age, handledRestart)
	local center = self.center
	local ball = Math.planar(match.ball.pos)
	local restart = match.restart
	local attack = if restart then match.attackDir(restart.side) else match.attackDir("H")
	center.gesture, center.supportGesture, center.cardColor, center.lookAt = nil, nil, nil, nil
	if match.phase == "Playing" then
		center.target = playingCenterTarget(match)
	elseif restart then
		local spot = restart.point
		local offset = if spot.Z < -20 then 11 else -11
		center.target = Math.point(
			math.clamp(spot.X - attack * 8, -Field.HalfLength + 6, Field.HalfLength - 6),
			math.clamp(spot.Z + offset, -Field.HalfWidth + 6, Field.HalfWidth - 6)
		)
		if not handledRestart and (restart.kind == "FreeKick" or restart.kind == "Penalty") then
			center.cardColor = cardColor(match)
		end
		center.gesture = if handledRestart
			then nil
			elseif center.cardColor then "Card"
			elseif restart.kind == "Kickoff" then (if match:sceneBlocksRestart() then nil else "Whistle")
			else "Point"
	elseif match.phase == "Goal" then
		center.target = Math.point(ball.X - math.sign(ball.X) * 21, math.clamp(ball.Z - 14, -52, 52))
		center.gesture = "Point"
	elseif match.phase == "Halftime" or match.phase == "Fulltime" then
		center.gesture = "Whistle"
	end

	if center.cardColor and restart and restart.offender then
		center.aim = Math.unit(restart.offender.pos - center.pos, center.face)
	elseif match.phase == "Goal" then
		center.aim = Math.unit(-center.pos, center.face)
	elseif restart and center.gesture == "Point" and restart.kind ~= "Penalty" then
		center.aim = Vector3.xAxis * attack
	else
		center.aim = Math.unit(ball - center.pos, center.face)
	end
	if decision then
		-- An expired decision still owns its restart so a gesture is never repeated.
		center.gesture, center.cardColor = nil, nil
		decisionTarget(center, decision, age)
	end

	for _, assistant in { self.near, self.far } do
		local flank = assistant.flank
		local progress = offsideLine(match, flank)
		assistant.gesture = nil
		assistant.aim = -flank * Vector3.zAxis
		if decision and decision.kind == "Offside" and decision.assistantSide == flank then
			progress = decision.point.X * flank
			assistant.aim = Math.unit(decision.point - assistant.pos, assistant.aim)
			if age < 0.64 then
				assistant.gesture = "FlagUp"
			elseif age < decision.duration - 0.16 then
				assistant.gesture = "FlagSide"
			end
		elseif restart and (restart.kind == "Touch" or restart.kind == "Corner") then
			local point = restart.point
			if math.sign(point.Z) == flank then
				progress = point.X * flank
				assistant.gesture = if restart.kind == "Corner" then "FlagLow" else "FlagSide"
				assistant.aim = Math.unit(Vector3.xAxis * attack - Vector3.zAxis * flank * 0.34)
			end
		elseif not handledRestart and restart and restart.kind == "Offside" and restart.point.X * flank > 0 then
			progress = restart.point.X * flank
			assistant.gesture = "FlagUp"
		end
		assistant.target = Math.point(flank * math.clamp(progress, 0.7, Field.HalfLength - 1.2), flank * SIDE_LINE)
	end
end

function Officials:reset(match)
	self.center.pos = Math.point(-10, -14)
	self.near.pos = Math.point(29, SIDE_LINE)
	self.far.pos = Math.point(-29, -SIDE_LINE)
	self.center.face = Math.unit(-self.center.pos)
	self.near.face, self.far.face = -Vector3.zAxis, Vector3.zAxis
	for _, official in self.all do
		official.target, official.aim = official.pos, official.face
		official.vel, official.gesture = Vector3.zero, nil
		official.gestureBlend, official.cardColor = 0, nil
		official.supportBlend, official.supportPose, official.supportGesture = 0, nil, nil
		official.gestureAt, official.lastGesture, official.signaling = nil, nil, false
		official.lookAt = nil
		official.visual.gait, official.visual.lastTime = 0, nil
	end
	self.nextUpdate, self.phase, self.event = 0, nil, nil
	self.handledRestart, self.lastDecision = nil, nil
	self:render(match)
end

function Officials:step(match, dt: number)
	local decision = match.decision
	local age = if decision then math.max(0, match.time - decision.at) else 0
	local activeDecision = decision ~= nil and age < decision.duration
	if activeDecision and self.lastDecision ~= decision.id then
		self.lastDecision = decision.id
		-- A new decision may reuse the previous signal, such as a foul just after kick-off.
		for _, official in self.all do
			official.lastGesture = nil
		end
	end
	if decision and decision.kind ~= "Advantage" then
		self.handledRestart = match.restart
	end
	local handledRestart = match.restart ~= nil and match.restart == self.handledRestart
	if
		self.phase ~= match.phase
		or self.event ~= match.event
		or match.time >= self.nextUpdate
		or activeDecision
	then
		self.phase, self.event = match.phase, match.event
		self.nextUpdate = match.time + TRACK_INTERVAL
		self:targets(match, if activeDecision then decision else nil, age, handledRestart)
	end
	for _, official in self.all do
		local gesture = official.gesture
		if gesture ~= official.lastGesture then
			official.gestureAt, official.lastGesture = match.time, gesture
			if gesture and official.gestureBlend < 0.02 then
				official.armPose = table.clone(gesturePoses[gesture])
			end
		end
		local signaling = gesture ~= nil and match.time - official.gestureAt < gestureHold[gesture]
		official.signaling = signaling
		local offset = official.target - official.pos
		local continuing = activeDecision and decision.kind == "Advantage"
		local gathering = activeDecision and decision.exchange and official.flank == 0
		local speed = if signaling
				and not continuing
				and not gathering
			then 8
			elseif official.flank == 0 then 20
			else 22
		local desired = Math.limit(offset * 2.35, speed)
		official.vel = official.vel:Lerp(desired, 1 - math.exp(-7 * dt))
		official.pos += official.vel * dt
		local facing = if official.vel.Magnitude > 9 and not signaling then official.vel.Unit else official.aim
		local dot = official.face:Dot(facing)
		local turn = math.atan2(official.face:Cross(facing).Y, dot) * (1 - math.exp(-8 * dt))
		official.face = CFrame.Angles(0, turn, 0):VectorToWorldSpace(official.face)
		local ease = 1 - math.exp(-(if gesture == "Whistle" then 17 else 11) * dt)
		official.gestureBlend += ((if signaling then 1 else 0) - official.gestureBlend) * ease
		if signaling then
			local target = gesturePoses[gesture]
			for angle, value in target do
				official.armPose[angle] += (value - official.armPose[angle]) * ease
			end
		end
		local support = official.supportGesture
		official.supportBlend += ((if support then 1 else 0) - official.supportBlend) * ease
		if support then
			official.supportPose = gesturePoses[support]
		end
	end
end

local function showProp(prop, visible)
	local transparency = if visible then 0 else 1
	if prop.Transparency ~= transparency then
		prop.Transparency = transparency
	end
end

-- The source presents the card in the left hand. Mirror the whole pose to
-- match the right-hand prop. The two signals in take 21 are separated by a
-- handoff at the waist. Only show both signals on an actual second yellow.
local function displayCard(official, match)
	local decision = match.decision
	local color = official.cardColor
	official.cardTake = nil
	if not color or official.gesture ~= "Card" or not official.signaling then
		return nil
	end
	local second = color == RED and decision and decision.offender and (decision.offender.cards or 0) >= 2
	local id = if color == RED then 21 else 20
	local age = match.time - official.gestureAt
	local duration = if decision
		then decision.at + decision.duration - 0.15 - official.gestureAt
		else gestureHold.Card
	if duration <= 0 or age >= duration then
		return nil
	end
	local t = math.clamp(age / duration, 0, 1)
	local frame, show
	if id == 20 then
		-- The held card lasts 80 frames. Keep the raise and release legible.
		frame = if t < 0.37
			then 1 + 40 * t / 0.37
			elseif t < 0.64 then 41 + 79 * (t - 0.37) / 0.27
			else 120 + 53 * (t - 0.64) / 0.36
		show = frame >= 15 and frame <= 145
	elseif second then
		frame = if t < 0.44
			then 1 + 129 * t / 0.44
			elseif t < 0.77 then 130 + 119 * (t - 0.44) / 0.33
			else 249 + 95 * (t - 0.77) / 0.23
		if frame <= 115 then
			color, show = FLAG_YELLOW, frame >= 24
		else
			show = frame >= 148 and frame <= 283
		end
	else
		-- A direct dismissal must never present the yellow first.
		frame = 129 + 215 * t
		show = frame >= 148 and frame <= 283
	end
	official.cardWeight = math.clamp(math.min(t / 0.11, (1 - t) / 0.12), 0, 1)
	official.cardTake = SoccerPack.at(id, (frame - 1) / 60, true, official.cardBuffer)
	official.cardBuffer = official.cardTake
	return if show then color else nil
end

function Officials:render(match)
	for _, official in self.all do
		local color = if official.card then displayCard(official, match) else nil
		official.motion.velocity = official.vel
		Arena.pose(
			official.visual,
			official.pos,
			official.face,
			official.vel.Magnitude,
			match.time,
			nil,
			nil,
			official.motion
		)
		local card = official.card
		if card then
			if color and card.Color ~= color then
				card.Color = color
			end
			showProp(card, color ~= nil)
			showProp(official.whistle, official.gesture == "Whistle" and official.gestureBlend > 0.40)
		end
	end
end

return Officials
