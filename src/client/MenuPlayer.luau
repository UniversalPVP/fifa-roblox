local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PleinAxe")
local Idle = require(script.Parent.MenuIdle)
local Footing = require(script.Parent.MenuFooting)
local AthletePose = require(Shared.AthletePose)
local Face = require(Shared.FootballerFace)
local Skeleton = require(Shared.FootballerSkeleton)
local Print = require(Shared.ShirtPrint)
local FootballerModel = require(Shared.FootballerModel)

type Scene = {
	parent: Instance,
	transform: CFrame,
	ball: BasePart?,
	role: string?,
	seed: number?,
	name: string?,
	route: ((number) -> CFrame)?,
}

local MenuPlayer = {}
MenuPlayer.__index = MenuPlayer

local KIT_SHADE = Color3.fromRGB(20, 34, 41)
local POSE_INTERVAL = 1 / 30
local SIDES = {
	{ sign = -1, suffix = " gauche" },
	{ sign = 1, suffix = " droit" },
}

local function part(model, name)
	local child = model:FindFirstChild(name)
	return if child and child:IsA("BasePart") then child else nil
end

local function prepareRig(model, transform, worldSpace)
	Skeleton.detach(model)
	local root, head = part(model, "Root"), part(model, "Tête")
	if not root or not head then
		return nil
	end
	local rig = {
		model = model,
		root = root,
		head = head,
		arms = {},
		forearms = {},
		hands = {},
		legs = {},
		shins = {},
		boots = {},
		displayDetails = {},
		preferredLeg = if model:GetAttribute("PreferredFoot") == "G"
				or model:GetAttribute("PreferredFoot") == "Left"
			then -1
			else 1,
		transform = transform,
		scale = model:GetAttribute("RigScale") or 1,
		breadth = model:GetAttribute("RigBreadth") or 1,
	}
	for _, side in ipairs(SIDES) do
		local arm = part(model, "Bras" .. side.suffix)
		local forearm = part(model, "Avant-bras" .. side.suffix)
		local hand = part(model, "Main" .. side.suffix)
		local thigh = part(model, "Cuisse" .. side.suffix)
		local shin = part(model, "Mollet" .. side.suffix)
		local boot = part(model, "Crampon" .. side.suffix)
		if not arm or not forearm or not hand or not thigh or not shin or not boot then
			return nil
		end
		local i = if side.sign == -1 then 1 else 2
		rig.arms[i], rig.forearms[i], rig.hands[i] = arm, forearm, hand
		rig.legs[i], rig.shins[i], rig.boots[i] = thigh, shin, boot
	end

	for _, item in model:GetDescendants() do
		if item:IsA("WeldConstraint") then
			local driver, detail = item.Part0, item.Part1
			if not driver or not detail then
				return nil
			end
			local offset = driver.CFrame:ToObjectSpace(detail.CFrame)
			if offset.Position.Magnitude > 2.2 then
				return nil
			end
			if detail ~= head then
				table.insert(rig.displayDetails, { driver = driver, part = detail, offset = offset })
			end
			item:Destroy()
		elseif item:IsA("BasePart") then
			local silhouette = item.Anchored
			item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery = true, false, false, false
			-- Keep the fibre strips hidden until their alpha mask has loaded.
			if item.Name ~= "Fibres" then
				item.LocalTransparencyModifier = 0
			end
			if worldSpace then
				item.CastShadow = item.CastShadow or (silhouette and item.Transparency < 1)
			end
		elseif item:IsA("BillboardGui") or item:IsA("BaseScript") then
			item:Destroy()
		end
	end

	local shadow = part(model, "Ombre de contact")
	if shadow then
		if worldSpace then
			shadow:Destroy()
		else
			shadow.CFrame = CFrame.new(0, 0.014, 0) * CFrame.Angles(0, 0, math.pi / 2)
			shadow.Color = Color3.fromRGB(6, 14, 18)
			shadow.Transparency = 0.81
		end
	end
	return rig
end

local stridePeriod = 0.64
local supportFraction = 0.56

local function runningFoot(route, time, side, transform, scale)
	local phase = (time / stridePeriod + (if side == 1 then 0.5 else 0)) % 1
	local contact = time + (supportFraction / 2 - phase) * stridePeriod
	local toe = Vector3.new(side * 0.28 * scale, AthletePose.BootHeight * scale, 0)
	local worldFoot = route(contact) * toe
	if phase > supportFraction then
		local swing = (phase - supportFraction) / (1 - supportFraction)
		local travel = swing * swing * (3 - 2 * swing)
		worldFoot = worldFoot:Lerp(route(contact + stridePeriod) * toe, travel)
			+ Vector3.yAxis * (math.sin(swing * math.pi) * 0.36 * scale)
	end
	return transform:PointToObjectSpace(worldFoot) / scale
end

function MenuPlayer:pose(dt)
	local rig, scene = self.rig, self.scene
	local route = scene and scene.route
	if not route or self.reducedMotion then
		if route then
			rig.transform = route(0)
		end
		self.idle:pose(rig, rig.transform, dt, self.reducedMotion, scene and scene.ball)
		if rig.footing then
			rig.footing:update(rig, scene.ball)
		end
		return
	end
	local time = self.time
	local stride = time / stridePeriod * math.pi * 2
	rig.transform = route(time)
	local torso = CFrame.new(0, AthletePose.Height - 0.16 + math.cos(stride * 2) * 0.06, 0)
		* CFrame.Angles(-0.15, math.sin(stride) * 0.095, math.cos(stride) * 0.045)
	local function world(frame)
		return rig.transform * AthletePose.scaleFrame(frame, Vector3.zero, rig.scale)
	end
	rig.root.CFrame = world(torso)
	rig.head.CFrame = world(
		torso
			* CFrame.new(0, 0.64, 0)
			* CFrame.Angles(0.10, 0.10 * math.sin(time * 0.55), 0)
			* AthletePose.HeadOffset
	)
	for i, side in { -1, 1 } do
		local arm, forearm, hand = AthletePose.arm(torso, side, math.cos(stride) * side * 0.46, 0.16, 0.98)
		arm, forearm, hand = AthletePose.fitArm(rig.body, torso, side, arm, forearm, hand)
		rig.arms[i].CFrame, rig.forearms[i].CFrame, rig.hands[i].CFrame = world(arm), world(forearm), world(hand)
		local shoe = runningFoot(route, time, side, rig.transform, rig.scale)
		local thigh, shin, boot = AthletePose.leg(torso, CFrame.identity, side, shoe, 0, -0.15, nil, rig.body)
		rig.legs[i].CFrame, rig.shins[i].CFrame, rig.boots[i].CFrame = world(thigh), world(shin), world(boot)
	end
	for _, link in rig.displayDetails do
		if link.part.Parent then
			link.part.CFrame = link.driver.CFrame * link.offset
		end
	end
	Skeleton.update(rig.model)
	Face.step(rig.head, time, dt)
end

local function fit(view, camera)
	local size = view.AbsoluteSize
	local aspect = if size.Y > 0 then size.X / size.Y else 1
	local distance = math.max(8.7, 5.0 / math.max(aspect, 0.38))
	local target = Vector3.new(0, 1.92, 0)
	local direction = Vector3.new(0.36, 0.08, -1).Unit
	camera.CFrame = CFrame.lookAt(target + direction * distance, target)
end

function MenuPlayer.new(parent: GuiObject, scene: Scene?)
	local view = if scene then Instance.new("Frame") else Instance.new("ViewportFrame")
	view.Name = "Joueur"
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundTransparency = 1
	view.BorderSizePixel = 0
	view.Interactable, view.Visible = false, false
	view.Parent = parent

	local world
	if scene then
		world = scene.parent
	else
		local viewport = view :: ViewportFrame
		viewport.Ambient = Color3.fromRGB(161, 176, 179)
		viewport.LightColor = Color3.fromRGB(252, 227, 185)
		viewport.LightDirection = Vector3.new(-0.9, -1.2, -0.75).Unit
		local camera = Instance.new("Camera")
		camera.FieldOfView = 30
		camera.Parent = viewport
		viewport.CurrentCamera = camera
		fit(viewport, camera)
		viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			fit(viewport, camera)
		end)
		world = Instance.new("WorldModel")
		world.Name = "Presentation"
		world.Parent = viewport
	end
	local self = setmetatable({
		view = view,
		world = world,
		scene = scene,
		idle = Idle.new(
			if scene and scene.role then scene.role elseif scene and scene.ball then "Pitch" else "Locker",
			if scene and scene.seed then scene.seed else 117
		),
		lastPose = 0,
		visible = false,
		time = 0,
		elapsed = 0,
		interval = if scene and scene.ball then 0 else POSE_INTERVAL,
	}, MenuPlayer)
	view.Destroying:Once(function()
		self:clearRig()
	end)
	return self
end

function MenuPlayer:clearRig()
	if self.pending then
		self.pending:Destroy()
		self.pending = nil
	end
	if self.rig then
		self.rig.model:Destroy()
		self.rig = nil
	end
end

function MenuPlayer:setActor(actor)
	if actor ~= self.actor then
		if self.rig and self.scene and self.scene.ball and self.idle.action == "KeepUps" then
			-- The stand-in ball belongs to the venue and outlives this rig.
			self.idle:rest()
			self:pose(0)
		end
		self:clearRig()
		-- A new player may lead with the other foot. Start in balance rather
		-- than inheriting the last player's airborne ball or wrist targets.
		if self.scene and self.scene.ball then
			self.idle = Idle.new("Pitch", self.scene.seed or 117)
			self.time, self.lastPose, self.elapsed = 0, 0, 0
		end
		self.actor = actor
	end
end

function MenuPlayer:applyKit()
	if not self.rig or not self.shirt then
		return
	end
	local shirt, accent = self.shirt, self.accent
	local shorts = shirt:Lerp(KIT_SHADE, 0.72)
	local palette = {
		shirt = shirt,
		shorts = shorts,
		accent = accent,
	}
	for _, item in ipairs(self.rig.model:GetDescendants()) do
		if item:IsA("BasePart") then
			local color = palette[item:GetAttribute("KitTint")]
			if item:GetAttribute("PrintDesign") then
				item:SetAttribute("PrintDesign", Print.design(self.clubIndex, self.actor.keeper))
				item:SetAttribute("PrintKit", self.kit or 1)
				Print.apply(item, shirt, accent)
			elseif color then
				item.Color = color
			end
		elseif item:IsA("TextLabel") then
			item.TextColor3 = accent
			item.TextStrokeColor3 = shirt:Lerp(KIT_SHADE, 0.37)
		end
	end
end

function MenuPlayer:setKit(shirt: Color3, accent: Color3, clubIndex: number?, kit: number?)
	if self.shirt ~= shirt or self.accent ~= accent or self.clubIndex ~= clubIndex or self.kit ~= kit then
		self.clubIndex, self.kit = clubIndex, kit
		self.shirt, self.accent = shirt, accent
		self:applyKit()
	end
end

-- Build off-stage, then pose the finished rig before the first visible frame.
function MenuPlayer:tryLoad(): boolean
	if not self.visible or self.rig or not self.actor then
		return false
	end
	if not self.pending then
		local built = FootballerModel.new(self.actor)
		self.pending = built.model
		self.pendingBody = built.body
		return true
	end
	local model = self.pending
	if (model:GetAttribute("SculptPending") or 0) > 0 then
		return false
	end
	self.pending = nil
	local scene = self.scene
	model.Name = if scene then scene.name or "Joueur de présentation" else model.Name
	local rig = prepareRig(model, if scene then scene.transform else CFrame.identity, scene ~= nil)
	if not rig then
		model:Destroy()
		return false
	end
	if scene and scene.ball then
		rig.footing = Footing.new(model, scene.transform.Position)
	end
	rig.body = self.pendingBody
	self.pendingBody = nil
	self.rig = rig
	self:applyKit()
	Face.expression(rig.head, "focus")
	self:pose(0)
	model.Parent = self.world
	return true
end

function MenuPlayer:place(transform: CFrame)
	self.scene.transform = transform
	if self.rig then
		self.rig.transform = transform
		self:pose(0)
	end
end

function MenuPlayer:setVisible(visible: boolean, reducedMotion: boolean)
	local becameVisible = visible and not self.visible
	local motionChanged = reducedMotion ~= self.reducedMotion
	local stopJuggling = self.visible and not visible and self.idle.action == "KeepUps"
	self.visible, self.reducedMotion = visible, reducedMotion
	if stopJuggling or (reducedMotion and motionChanged) then
		self.idle:rest()
	end
	self.view.Visible = visible and not self.scene
	if self.rig then
		if stopJuggling or (visible and reducedMotion and (motionChanged or becameVisible)) then
			self:pose(0)
		end
		if self.scene then
			local parent = if visible then self.world else nil
			if self.rig.model.Parent ~= parent then
				self.rig.model.Parent = parent
			end
		end
	end
end

function MenuPlayer:update(dt: number)
	if self.visible and self.rig and not self.reducedMotion then
		self.time += math.min(dt, 0.1)
		self.elapsed += dt
		if self.elapsed >= self.interval then
			self:pose(self.time - self.lastPose)
			self.lastPose = self.time
			self.elapsed = if self.interval == 0 then 0 else self.elapsed % self.interval
		end
	end
end

return MenuPlayer
