local AthletePose = require(script.Parent.AthletePose)
local FootballerFace = require(script.Parent.FootballerFace)
local Equipment = require(script.Parent.PlayerEquipment)
local Design = require(script.Parent.PlayerDesign)
local Portraits = require(script.Parent.ClubPortraits)
local Builds = require(script.Parent.ClubBuilds)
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
		+ ((seed % 89) / 88 - 0.5) * 0.109
		+ (roleHeight[role] or 0)
		+ (buildHeight[actor.bodyBuild] or 0)
	local breadth = 1
		+ ((math.floor(seed / 101) % 31) / 30 - 0.5) * 0.134
		+ (roleBreadth[role] or 0)
		+ (buildBreadth[actor.bodyBuild] or 0)
	-- A narrow winger, a long-limbed striker and a stockier defender need
	-- different cut, limb girth and depth even at the same stature.
	return height, math.clamp(1 + (breadth - 1) * 0.86, 0.865, 1.14), seed
end

-- Initialise old saves at the nearest key on the editable anatomical ranges.
-- Opening and closing the workshop alone does not migrate the saved identity.
function FootballerModel.startingDesign(profile)
	if not profile.name or profile.name == "" then
		return Design.defaults()
	end
	local height, breadth = proportions(profile)
	local d = FootballerFace.startingDesign(profile)
	d.height = math.clamp(math.round((height * 182 - 160) / 2), 1, 21)
	local delta = breadth - Design.body(d, profile.bodyBuild).breadth
	d.girth = math.clamp(11 + math.round(delta / 0.0098), 1, 21)
	d.mass = d.girth
	return d
end

-- Cosmetic dimensions only. A fixed sequence from the appearance seed gives even
-- reserves without a portrait their own build. Career sliders replace that sequence.
function FootballerModel.anatomy(actor, seed, breadth, body)
	if body and body.physique then
		return body.physique
	end
	local d = actor.morph
	local custom = actor.design ~= nil and d ~= nil
	local rng = Random.new(seed)
	local function shape(key)
		if custom then
			return ((d[key] or 11) - 11) / 10
		end
		return rng:NextNumber(-0.88, 0.88)
	end
	local strength = if d then (d.muscle - 11) / 10 else math.clamp((breadth - 1) * 7, -1, 1)
	local core = if body then body.width else breadth
	local frame = if body then body.chest else breadth
	local neck = if d and d.neck then (d.neck - 11) / 10 else 0
	local neckSize = shape("neckSize")
	local rib = shape("ribcage")
	local arm = shape("upper")
	local thigh = shape("quads")
	local calf = shape("calves")
	local trunk = math.clamp(frame + 0.094 * rib + 0.041 * strength, 0.865, 1.205)
	local upper = math.clamp(core + 0.134 * arm + 0.032 * strength, 0.85, 1.2)
	-- Preserve career sliders, officials and keeper equipment. Suppress
	-- extreme random arm/shoulder combinations on stock outfield kits.
	if not custom and not actor.keeper and not actor.official then
		trunk = math.clamp(frame + 0.043 * rib + 0.018 * strength, 0.89, 1.07)
		upper = math.clamp(0.916 + (core - 1) * 0.47 + 0.056 * arm + 0.021 * strength, 0.85, math.min(1.02, trunk))
	end
	local quad = math.clamp(
		1.02 + 0.71 * (core - 1) + 0.128 * thigh + 0.041 * strength,
		0.89,
		math.min(1.2, breadth * 1.14)
	)
	return {
		neck = math.clamp(1.01 + 0.082 * neck + 0.113 * neckSize + 0.042 * strength, 0.86, 1.17),
		trunk = trunk,
		upper = upper,
		thigh = quad,
		calf = math.clamp(0.99 + 0.59 * (core - 1) + 0.128 * calf + 0.037 * strength, 0.85, 1.18),
		foot = math.clamp(1 + 0.24 * (breadth - 1) + 0.032 * calf, 0.94, 1.065),
	}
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
	"portraitId",
	"shirtNumber",
	"bodyBuild",
	"design",
	"equipment",
	"kit",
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

local function assemble(actor, driversOnly: boolean?, exhibit: Model?)
	local model = exhibit or Instance.new("Model")
	model.Name = actor.id or "Joueur"
	model:SetAttribute("DisplayName", actor.name)
	model:SetAttribute("Number", actor.number)
	model:SetAttribute("Keeper", actor.keeper == true)
	model:SetAttribute("PreferredFoot", actor.foot)
	model:SetAttribute("FootfallSequence", 0)
	local portrait = actor.previewLook
		or (if not actor.design and not actor.hairStyle then Portraits.get(actor.portraitId) else nil)
	if portrait then
		actor = table.clone(actor)
		actor.skin = portrait.skin
		actor.hair = portrait.hair
		model:SetAttribute("PortraitKey", portrait.uid)
	end
	local scale, breadth, seed = proportions(actor)
	local rawSkin = actor.skin
	local morph = if portrait then portrait.morph else Design.decode(actor.design)
	local body = if morph then Design.body(morph, if portrait then 1 else actor.bodyBuild) else nil
	if portrait then
		local reference = Builds.fit(portrait, body)
		if reference then
			model:SetAttribute(if reference.estimatedHeight then "DesignCm" else "ReferenceCm", reference.cm)
			model:SetAttribute(if reference.estimatedMass then "DesignKg" else "ReferenceKg", reference.kg)
			model:SetAttribute("SurfaceSource", portrait.source)
		end
	end
	if body then
		actor = table.clone(actor)
		actor.morph, actor.body = morph, body
		scale, breadth = body.scale, body.breadth
		local t = (morph.tone - 11) / 10
		actor.skin = actor.skin:Lerp(
			if t < 0 then Color3.fromRGB(54, 24, 17) else Color3.fromRGB(255, 230, 204),
			math.abs(t) * 0.23
		)
	end
	model:SetAttribute("RigScale", scale)
	model:SetAttribute("RigBreadth", breadth)
	model:SetAttribute("BuildSeed", seed)

	-- Leave the saved identity and the server's colour attributes untouched.
	-- Reserve highlight detail on skin under the stadium spotlights.
	local anatomy = FootballerModel.anatomy(actor, seed, breadth, body)
	if not driversOnly then
		actor = table.clone(actor)
		actor.shape = anatomy
		actor.gear = Equipment.forPlayer(actor, seed)
		if portrait and not actor.equipment then
			actor.gear.band = 1
		end
		actor.finishSkin = if morph then FootballerFace.finishSkin else nil
		local tone = actor.skin
		local hot = math.clamp((tone.R - 0.48) / 0.45, 0, 1)
		actor.skin = Color3.new(tone.R * (1 - 0.10 * hot), tone.G * (1 - 0.151 * hot), tone.B * (1 - 0.168 * hot))
	end
	local rest = CFrame.new(UP * AthletePose.Height)
	local shorts = actor.color:Lerp(INK, 0.72)
	local torso = anchor(model, "Root", Vector3.new(1.13 * breadth, 1.16, 0.56), rest)
	local head = FootballerFace.make(model, torso, actor, driversOnly, portrait)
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
		arms[index] = anchor(model, "Bras" .. suffix, Vector3.new(0.26, AthletePose.UpperArm, 0.26), arm)
		forearms[index] =
			anchor(model, "Avant-bras" .. suffix, Vector3.new(0.19, AthletePose.LowerArm, 0.21), forearm)
		hands[index] = anchor(model, "Main" .. suffix, Vector3.new(0.20, 0.27, 0.14), hand)
		legs[index] = anchor(model, "Cuisse" .. suffix, Vector3.new(0.40, 0.91, 0.42), thigh)
		shins[index] = anchor(model, "Mollet" .. suffix, Vector3.new(0.28, 0.97, 0.29), shin)
		boots[index] = anchor(model, "Crampon" .. suffix, Vector3.new(0.30, 0.24, 0.61), boot)
		if driversOnly then
			continue
		end
		Kit.arm(model, arms[index], forearms[index], hands[index], actor, side, actor.shape.upper)
		Kit.leg(model, legs[index], shins[index], boots[index], actor, side, actor.shape.thigh)
	end
	if not driversOnly then
		Kit.torso(model, torso, actor, shorts, breadth, arms, legs, head)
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
	if exhibit then
		-- A museum piece is built once in its neutral position and never rigged.
		-- Fit the garment once to the static shoulders and thighs. Without
		-- this step the pattern stays straight while the limbs are angled.
		for i, driver in {
			torso, arms[1], arms[2], legs[1], legs[2], shadow, shins[1], shins[2],
			boots[1], boots[2], forearms[1], forearms[2], hands[1], hands[2], head,
		} do
			driver:SetAttribute("PoseIndex", i)
		end
		for _, item in model:GetDescendants() do
			if item:IsA("BasePart") then
				item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery = true, false, false, false
			elseif item:IsA("WeldConstraint") or item:IsA("JointInstance") then
				item:Destroy()
			end
		end
		return model
	end
	model.PrimaryPart = torso
	local rig = {
		model = model,
		driversOnly = driversOnly,
		root = torso,
		arms = arms,
		forearms = forearms,
		hands = hands,
		legs = legs,
		shins = shins,
		boots = boots,
		head = head,
		scale = scale,
		body = body,
		-- Match the inside surface of the palm, scaled like Kit.arm.
		palmPad = anatomy.upper * (if actor.keeper then 0.055 else 0.047),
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
			model:SetAttribute("Look_" .. field, if field == "skin" then rawSkin else actor[field])
		end
		model:AddTag("PleinAxeMatchRig")
	end
	return rig
end

function FootballerModel.new(actor, driversOnly: boolean?)
	return assemble(actor, driversOnly, nil)
end

function FootballerModel.sculpture(actor, exhibit: Model)
	assert(exhibit and actor.previewLook.sculpture, "Sculpture manquante")
	return assemble(actor, false, exhibit)
end

function FootballerModel.prepareDisplay(rig)
	Skeleton.detach(rig.model)
	local details = {}
	for _, item in rig.model:GetDescendants() do
		if item:IsA("WeldConstraint") then
			local driver, detail = item.Part0, item.Part1
			if driver and detail then
				local offset = driver.CFrame:ToObjectSpace(detail.CFrame)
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
	local sideBias = rig.preferredLeg
	local body = rig.body
	local lean = if body then body.lean else 0
	local root = CFrame.new(sideBias * 0.047 + shift * 0.058, AthletePose.Height + 0.068 + breath * 0.008, 0.021)
		* CFrame.Angles(
			-0.039 + lean + breath * 0.013,
			0.055 * sideBias + 0.053 * shift,
			-0.015 * sideBias - 0.017 * shift
		)
	local function bootAt(side)
		return Vector3.new(0.335 * side, AthletePose.BootHeight, -0.085 - 0.086 * side * sideBias)
	end
	root -= UP * math.max(
		AthletePose.supportDrop(root, CFrame.identity, -1, bootAt(-1)),
		AthletePose.supportDrop(root, CFrame.identity, 1, bootAt(1))
	)
	local function world(frame)
		return basis * AthletePose.scaleFrame(frame, Vector3.zero, rig.scale)
	end
	rig.root.CFrame = world(root)
	rig.head.CFrame = world(
		root
			* CFrame.new(0, 0.64, 0)
			* CFrame.Angles(
				0.034 - lean * 0.61 + breath * 0.009,
				-0.096 * sideBias + math.sin(elapsed * 0.66) * 0.064,
				shift * 0.021
			)
			* AthletePose.HeadOffset
	)
	for index, side in { -1, 1 } do
		local arm, forearm, hand = AthletePose.arm(
			root,
			side,
			-0.067 + side * sideBias * 0.046 + shift * 0.017,
			(if rig.model:GetAttribute("Keeper") then 0.205 else 0.161)
				+ (if body then body.stance else 0)
				+ side * shift * 0.016,
			0.327 + side * 0.038 + breath * 0.017
		)
		arm, forearm, hand = AthletePose.fitArm(rig.body, root, side, arm, forearm, hand)
		rig.arms[index].CFrame, rig.forearms[index].CFrame, rig.hands[index].CFrame =
			world(arm), world(forearm), world(hand)
		local shoe = bootAt(side)
		local thigh, shin, boot = AthletePose.leg(root, CFrame.identity, side, shoe, 0, -0.15, nil, rig.body)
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
