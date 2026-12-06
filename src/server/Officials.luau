local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.PleinAxe
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)
local Arena = require(script.Parent.Arena)

local Field = Constants.Field
local SIDE_LINE = Field.HalfWidth + 2.0
local TRACK_INTERVAL = 0.125

local SHIRT = Color3.fromRGB(28, 207, 212)
local TRIM = Color3.fromRGB(18, 30, 43)
local WHITE = Color3.fromRGB(243, 244, 237)
local FLAG_YELLOW = Color3.fromRGB(255, 222, 42)
local FLAG_ORANGE = Color3.fromRGB(246, 94, 40)
local RED = Color3.fromRGB(239, 51, 56)

local Officials = {}
Officials.__index = Officials

local function accessory(
	parent: Instance,
	anchor: BasePart,
	name: string,
	size: Vector3,
	offset: CFrame,
	color: Color3
)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = anchor.CFrame * offset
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

local function putFlag(model: Model, arm: BasePart)
	accessory(model, arm, "Hampe", Vector3.new(0.085, 1.22, 0.085), CFrame.new(0, -1.32, -0.07), TRIM)
	for x = 0, 1 do
		for y = 0, 1 do
			accessory(
				model,
				arm,
				"Drapeau",
				Vector3.new(0.47, 0.30, 0.065),
				CFrame.new(0.25 + 0.47 * x, -1.88 + 0.30 * y, -0.07),
				if (x + y) % 2 == 0 then FLAG_YELLOW else FLAG_ORANGE
			)
		end
	end
end

local function makeOfficial(folder: Folder, name: string, index: number, flank: number, skin: Color3, hair: Color3)
	local visual = Arena.spawnFootballer({ footballers = folder }, {
		id = name,
		name = name,
		number = index,
		keeper = false,
		color = SHIRT,
		accent = TRIM,
		skin = skin,
		hair = hair,
	})
	local model, torso = visual.model, visual.root
	model:SetAttribute("Official", if flank == 0 then "Referee" else "Assistant")

	for _, item in torso:GetChildren() do
		if item:IsA("SurfaceGui") then
			item:Destroy()
		end
	end
	accessory(model, torso, "Écusson", Vector3.new(0.26, 0.24, 0.052), CFrame.new(-0.31, 0.24, -0.375), WHITE)
	accessory(model, torso, "Poche", Vector3.new(0.27, 0.25, 0.054), CFrame.new(0.30, 0.23, -0.378), TRIM)
	accessory(
		model,
		torso,
		"Poche – rabat",
		Vector3.new(0.27, 0.053, 0.063),
		CFrame.new(0.30, 0.32, -0.378),
		WHITE
	)

	local card
	if flank == 0 then
		accessory(model, torso, "Sifflet", Vector3.new(0.14, 0.19, 0.17), CFrame.new(0, 0.27, -0.44), TRIM)
		card = accessory(
			model,
			visual.arms[2],
			"Carton",
			Vector3.new(0.47, 0.65, 0.055),
			CFrame.new(0.04, -1.005, -0.08) * CFrame.Angles(0, 0, -0.14),
			FLAG_YELLOW
		)
		card.Transparency = 1
	else
		putFlag(model, visual.arms[2])
	end

	return {
		visual = visual,
		flank = flank,
		pos = Vector3.zero,
		vel = Vector3.zero,
		face = Vector3.xAxis,
		target = Vector3.zero,
		aim = Vector3.xAxis,
		gesture = nil,
		gestureBlend = 0,
		card = card,
		cardColor = nil,
		arms = { visual.arms[2] },
		armFrames = table.create(1),
	}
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

function Officials:targets(match)
	local center = self.center
	local ball = Math.planar(match.ball.pos)
	local restart = match.restart
	local attack = if restart then match.attackDir(restart.side) else match.attackDir("H")
	center.gesture, center.cardColor = nil, nil
	if match.phase == "Playing" then
		center.target = playingCenterTarget(match)
	elseif restart then
		local spot = restart.point
		local offset = if spot.Z < -20 then 11 else -11
		center.target = Math.point(
			math.clamp(spot.X - attack * 8, -Field.HalfLength + 6, Field.HalfLength - 6),
			math.clamp(spot.Z + offset, -Field.HalfWidth + 6, Field.HalfWidth - 6)
		)
		if restart.kind == "FreeKick" or restart.kind == "Penalty" then
			center.cardColor = cardColor(match)
		end
		center.gesture = if center.cardColor
			then "Card"
			elseif restart.kind == "Kickoff" then "Whistle"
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

	for _, assistant in { self.near, self.far } do
		local flank = assistant.flank
		local progress = offsideLine(match, flank)
		assistant.gesture = nil
		assistant.aim = -flank * Vector3.zAxis
		if restart and (restart.kind == "Touch" or restart.kind == "Corner") then
			local point = restart.point
			if math.sign(point.Z) == flank and point.X * flank >= -0.35 then
				progress = point.X * flank
				assistant.gesture = if restart.kind == "Corner" then "FlagLow" else "FlagSide"
				assistant.aim = Math.unit(Vector3.xAxis * attack - Vector3.zAxis * flank * 0.34)
			end
		elseif restart and restart.kind == "Offside" and restart.point.X * flank > 0 then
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
		official.visual.gait, official.visual.lastTime = 0, nil
	end
	self.nextUpdate = 0
	self:render(match)
end

function Officials:step(match, dt: number)
	if self.phase ~= match.phase or self.event ~= match.event or match.time >= self.nextUpdate then
		self.phase, self.event = match.phase, match.event
		self.nextUpdate = match.time + TRACK_INTERVAL
		self:targets(match)
	end
	for _, official in self.all do
		local offset = official.target - official.pos
		local speed = if official.flank == 0 then 20 else 22
		if official.gesture then
			speed = 8
		end
		local desired = Math.limit(offset * 2.35, speed)
		official.vel = official.vel:Lerp(desired, 1 - math.exp(-7 * dt))
		official.pos += official.vel * dt
		local facing = if official.vel.Magnitude > 9 and not official.gesture
			then official.vel.Unit
			else official.aim
		official.face = Math.unit(official.face:Lerp(facing, 1 - math.exp(-8 * dt)), facing)
		local targetBlend = if official.gesture then 1 else 0
		official.gestureBlend += (targetBlend - official.gestureBlend) * (1 - math.exp(-11 * dt))
		if official.gesture then
			official.lastGesture = official.gesture
		end
	end
end

local gestureAngles = {
	Point = 1.49,
	Whistle = 2.36,
	Card = 3.03,
	FlagUp = 3.10,
	FlagSide = 2.15,
	FlagLow = 0.82,
}

function Officials:render(match)
	for _, official in self.all do
		local visual = official.visual
		Arena.pose(visual, official.pos, official.face, official.vel.Magnitude, match.time, nil, nil, false)
		if official.gestureBlend > 0.02 and official.lastGesture then
			local reach = visual.frames[1]
				* CFrame.new(0.82, 0.31, 0)
				* CFrame.Angles(gestureAngles[official.lastGesture], 0, 0.16)
			official.armFrames[1] = visual.frames[3]:Lerp(reach, official.gestureBlend)
			Workspace:BulkMoveTo(official.arms, official.armFrames, Enum.BulkMoveMode.FireCFrameChanged)
		end
		local card = official.card
		if card then
			local color = official.cardColor
			local visible = color ~= nil and official.gestureBlend > 0.44
			if color and card.Color ~= color then
				card.Color = color
			end
			local transparency = if visible then 0 else 1
			if card.Transparency ~= transparency then
				card.Transparency = transparency
			end
		end
	end
end

return Officials
