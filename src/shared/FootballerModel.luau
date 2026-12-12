local AthletePose = require(script.Parent.AthletePose)
local FootballerFace = require(script.Parent.FootballerFace)
local Kit = require(script.Parent.FootballerKit)
local Skeleton = require(script.Parent.FootballerSkeleton)

local FootballerModel = {}
local INK = Color3.fromRGB(20, 34, 41)
local UP = Vector3.yAxis
local roleHeight = { GB = 0.045, DC = 0.026, BU = 0.014, AG = -0.023, AD = -0.023 }
local roleBreadth = { GB = 0.040, DC = 0.054, BU = 0.012, AG = -0.038, AD = -0.038 }
local buildHeight = { [2] = 0.032, [3] = -0.017 }
local buildBreadth = { [2] = -0.088, [3] = 0.108 }

local function anchor(model, name, size, transform)
	local part = Instance.new("Part")
	part.Name, part.Size, part.CFrame = name, size, transform
	part.Transparency = 1
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow =
		true, false, false, false, false
	part.Parent = model
	return part
end

local function proportions(actor)
	local role = actor.bodyRole or (if actor.hairStyle then nil else actor.preferredRole or actor.role)
	local seed = actor.number * 11
	local identity = actor.name or ""
	for index = 1, #identity do
		seed = (seed * 31 + string.byte(identity, index)) % 65521
	end
	local height = 1
		+ ((seed % 89) / 88 - 0.5) * 0.091
		+ (roleHeight[role] or 0)
		+ (buildHeight[actor.bodyBuild] or 0)
	local breadth = 1
		+ ((math.floor(seed / 101) % 31) / 30 - 0.5) * 0.134
		+ (roleBreadth[role] or 0)
		+ (buildBreadth[actor.bodyBuild] or 0)
	return height, breadth, seed
end

FootballerModel.chestFrame = Kit.chestFrame

-- The simulation replicates the same 15 drivers and 13 joints as before.
-- All appearance inputs are server-authored, including the seed inputs used
-- by customised career players. No gameplay data is accepted from clients.
local appearance = {
	"color",
	"accent",
	"skin",
	"hair",
	"hairStyle",
	"index",
	"clubIndex",
	"role",
	"preferredRole",
	"bodyRole",
	"bodyBuild",
	"official",
}

function FootballerModel.appearance(model)
	local actor = {
		id = model.Name,
		name = model:GetAttribute("DisplayName"),
		number = model:GetAttribute("Number"),
		keeper = model:GetAttribute("Keeper"),
		foot = model:GetAttribute("PreferredFoot"),
	}
	for _, field in appearance do
		actor[field] = model:GetAttribute("Look_" .. field)
	end
	return actor
end

function FootballerModel.new(actor, driversOnly: boolean?)
	local model = Instance.new("Model")
	model.Name = actor.id or "Joueur"
	model:SetAttribute("DisplayName", actor.name)
	model:SetAttribute("Number", actor.number)
	model:SetAttribute("Keeper", actor.keeper == true)
	model:SetAttribute("PreferredFoot", actor.foot)
	model:SetAttribute("FootfallSequence", 0)
	local scale, breadth, seed = proportions(actor)
	model:SetAttribute("RigScale", scale)
	model:SetAttribute("RigBreadth", breadth)

	local rest = CFrame.new(UP * AthletePose.Height)
	local shorts = actor.color:Lerp(INK, 0.72)
	local torso = anchor(model, "Root", Vector3.new(1.13 * breadth, 1.16, 0.56), rest)
	if not driversOnly then
		Kit.torso(model, torso, actor, shorts, breadth)
	end
	local head = FootballerFace.make(model, torso, actor, driversOnly)
	local arms, forearms, hands, legs, shins, boots = {}, {}, {}, {}, {}, {}
	for index, side in { -1, 1 } do
		local suffix = if side < 0 then " gauche" else " droit"
		local arm, forearm, hand = AthletePose.arm(rest, side, 0.01, 0.18, 0.34)
		local thigh, shin, boot = AthletePose.leg(
			rest,
			CFrame.identity,
			side,
			Vector3.new(side * 0.34, AthletePose.BootHeight, -0.02),
			0,
			-0.08
		)
		arms[index] = anchor(model, "Bras" .. suffix, Vector3.new(0.31, 0.55, 0.31), arm)
		forearms[index] = anchor(model, "Avant-bras" .. suffix, Vector3.new(0.21, 0.52, 0.23), forearm)
		hands[index] = anchor(model, "Main" .. suffix, Vector3.new(0.20, 0.27, 0.14), hand)
		legs[index] = anchor(model, "Cuisse" .. suffix, Vector3.new(0.40, 0.91, 0.42), thigh)
		shins[index] = anchor(model, "Mollet" .. suffix, Vector3.new(0.28, 0.97, 0.29), shin)
		boots[index] = anchor(model, "Crampon" .. suffix, Vector3.new(0.30, 0.24, 0.61), boot)
		if driversOnly then
			continue
		end
		Kit.arm(model, arms[index], forearms[index], hands[index], actor, side, breadth, seed)
		Kit.leg(model, legs[index], shins[index], boots[index], actor, shorts, side, breadth, seed)
		local cloth, skin = Enum.Material.Plastic, Enum.Material.SmoothPlastic
		local armMaterial = if actor.keeper then cloth else skin
		local armTint = if actor.keeper then actor.color else actor.skin
		local sleeveTag = if actor.keeper then "shirt" else nil
		Skeleton.join(
			model,
			torso,
			arms[index],
			"Épaulette souple" .. suffix,
			"shoulder",
			arm * CFrame.new(0, AthletePose.UpperArm * 0.5, 0),
			breadth,
			cloth,
			actor.color,
			"shirt"
		)
		Skeleton.join(
			model,
			arms[index],
			forearms[index],
			"Coude souple" .. suffix,
			"elbow",
			arm * CFrame.new(0, -AthletePose.UpperArm * 0.5, 0),
			breadth,
			armMaterial,
			armTint,
			sleeveTag
		)
		Skeleton.join(
			model,
			torso,
			legs[index],
			"Pli de hanche" .. suffix,
			"hip",
			thigh * CFrame.new(0, AthletePose.UpperLeg * 0.5, 0),
			breadth,
			cloth,
			shorts,
			"shorts"
		)
		Skeleton.join(
			model,
			legs[index],
			shins[index],
			"Genou souple" .. suffix,
			"knee",
			thigh * CFrame.new(0, -AthletePose.UpperLeg * 0.5, 0),
			breadth,
			skin,
			actor.skin
		)
		Skeleton.join(
			model,
			shins[index],
			boots[index],
			"Cheville souple" .. suffix,
			"ankle",
			shin * CFrame.new(0, -AthletePose.LowerLeg * 0.5, 0),
			breadth,
			cloth,
			actor.color,
			"shirt"
		)
	end

	local shadow = anchor(
		model,
		"Ombre de contact",
		Vector3.new(0.025, 1.47, 1.86),
		CFrame.new(0, 0.021, 0) * CFrame.Angles(0, 0, math.pi / 2)
	)
	shadow.Shape, shadow.Color, shadow.Transparency = Enum.PartType.Cylinder, Color3.fromRGB(23, 54, 43), 0.60
	model.WorldPivot = CFrame.identity
	model:ScaleTo(scale)
	model.PrimaryPart = torso
	local rig = {
		model = model,
		root = torso,
		arms = arms,
		forearms = forearms,
		hands = hands,
		legs = legs,
		shins = shins,
		boots = boots,
		head = head,
		scale = scale,
		parts = {
			torso,
			arms[1],
			arms[2],
			legs[1],
			legs[2],
			shadow,
			shins[1],
			shins[2],
			boots[1],
			boots[2],
			forearms[1],
			forearms[2],
			hands[1],
			hands[2],
			head,
		},
		frames = table.create(15),
		preferredLeg = if actor.foot == "G" or actor.foot == "Left" then -1 else 1,
		gait = (actor.number * 0.37) % 1,
		idleOffset = actor.number * 1.37 + (if actor.side == "A" then 0.88 else 0),
		footfall = 0,
	}
	Skeleton.rig(rig)
	if driversOnly then
		for _, field in appearance do
			model:SetAttribute("Look_" .. field, actor[field])
		end
		model:AddTag("PleinAxeMatchRig")
	end
	return rig
end

function FootballerModel.prepareDisplay(rig)
	Skeleton.detach(rig.model)
	local details = {}
	for _, item in rig.model:GetDescendants() do
		if item:IsA("WeldConstraint") then
			local driver, detail = item.Part0, item.Part1
			if driver and detail then
				local offset = driver.CFrame:ToObjectSpace(detail.CFrame)
				if detail.Name == "Numéro poitrine" then
					local pitch, yaw, roll = offset:ToOrientation()
					offset = CFrame.new(-offset.X, offset.Y, offset.Z) * CFrame.fromOrientation(pitch, -yaw, -roll)
				end
				table.insert(details, { driver = driver, part = detail, offset = offset })
				detail.Anchored = true
			end
			item:Destroy()
		end
	end
	rig.displayDetails = details
end

function FootballerModel.stand(rig, facing: CFrame?, time: number?)
	local basis, elapsed = facing or CFrame.identity, time or 0
	local breath = math.sin(elapsed * 1.8)
	local shift = math.sin(elapsed * 0.83)
	local root = CFrame.new(0.055 + shift * 0.057, AthletePose.Height + breath * 0.021, 0)
		* CFrame.Angles(0.04 + breath * 0.022, 0.10 + 0.10 * shift, -0.024 + 0.033 * shift)
	local function world(frame)
		return basis * AthletePose.scaleFrame(frame, Vector3.zero, rig.scale)
	end
	rig.root.CFrame = world(root)
	rig.head.CFrame = world(
		root
			* CFrame.new(0, 0.64, 0)
			* CFrame.Angles(breath * 0.031, -0.14 + math.sin(elapsed * 0.66) * 0.095, -shift * 0.032)
			* CFrame.new(0, 0.38, 0)
	)
	for index, side in { -1, 1 } do
		local arm, forearm, hand = AthletePose.arm(
			root,
			side,
			side * (0.12 + shift * 0.062) + breath * 0.03,
			0.19 + side * 0.035,
			0.42 + side * 0.10 + breath * 0.03
		)
		rig.arms[index].CFrame, rig.forearms[index].CFrame, rig.hands[index].CFrame =
			world(arm), world(forearm), world(hand)
		local shoe = Vector3.new(0.35 * side, AthletePose.BootHeight, -0.16 * side)
		local thigh, shin, boot = AthletePose.leg(root, CFrame.identity, side, shoe, 0, -0.15)
		rig.legs[index].CFrame, rig.shins[index].CFrame, rig.boots[index].CFrame =
			world(thigh), world(shin), world(boot)
	end
	for _, link in ipairs(rig.displayDetails) do
		if link.part.Parent then
			link.part.CFrame = link.driver.CFrame * link.offset
		end
	end
	Skeleton.update(rig.model)
end

return table.freeze(FootballerModel)
