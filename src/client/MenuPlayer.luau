local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("PleinAxe")
local AthletePose = require(Shared.AthletePose)
local Face = require(Shared.FootballerFace)
local Skeleton = require(Shared.FootballerSkeleton)
local Mesh = require(Shared.CharacterMesh)

type Scene = {
	parent: Instance,
	transform: CFrame,
	ball: BasePart?,
	sourceName: string?,
	name: string?,
	route: ((number) -> CFrame)?,
}

local MenuPlayer = {}
MenuPlayer.__index = MenuPlayer

local KIT_SHADE = Color3.fromRGB(20, 34, 41)
local POSE_INTERVAL = 1 / 30
local SIDES = {
	{ sign = -1, suffix = " gauche", bootZ = 0.13 },
	{ sign = 1, suffix = " droit", bootZ = -0.22 },
}

local function part(model, name)
	local child = model:FindFirstChild(name)
	return if child and child:IsA("BasePart") then child else nil
end

local function sourcePlayer(sourceName: string?)
	local stadium = Workspace:FindFirstChild("PleinAxeArena")
	local footballers = stadium and stadium:FindFirstChild("Footballers")
	if not footballers then
		return nil
	end
	local striker = footballers:FindFirstChild(sourceName or "H11")
	if striker and striker:IsA("Model") then
		return striker
	end
	local fallback, number = nil, 1
	for _, model in footballers:GetChildren() do
		if model:IsA("Model") and model.Name:sub(1, 1) == "H" and model:GetAttribute("Keeper") == false then
			local candidate = model:GetAttribute("Number") or 0
			if candidate > number then
				fallback, number = model, candidate
			end
		end
	end
	return fallback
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
		limbs = {},
		details = {},
		transform = transform,
		scale = model:GetAttribute("RigScale") or 1,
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
		table.insert(rig.limbs, {
			arm = arm,
			forearm = forearm,
			hand = hand,
			thigh = thigh,
			shin = shin,
			boot = boot,
			side = side.sign,
			bootZ = side.bootZ,
		})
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
			if worldSpace and detail.Name == "Numéro poitrine" then
				-- The presentation camera reads the physical shirt number from the front.
				local x, y, z = offset:ToOrientation()
				local position = offset.Position
				offset = CFrame.new(-position.X, position.Y, position.Z) * CFrame.fromOrientation(x, -y, -z)
			end
			if detail ~= head then
				table.insert(rig.details, { driver = driver, part = detail, offset = offset })
			end
			item:Destroy()
		elseif item:IsA("BasePart") then
			local silhouette = item.Anchored
			item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery = true, false, false, false
			item.LocalTransparencyModifier = 0
			if worldSpace then
				item.CastShadow = item.CastShadow or (silhouette and item.Transparency < 1)
				local kitTint = item:GetAttribute("KitTint")
				if kitTint and kitTint ~= "accent" and item.Material == Enum.Material.Plastic then
					item.Material = Enum.Material.Fabric
				end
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

local function beat(time: number, beginning: number, ending: number): number
	local t = math.clamp((time - beginning) / (ending - beginning), 0, 1)
	return math.sin(t * math.pi) ^ 2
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

local function pose(rig, time, dt, ball, still, route)
	local breath = math.sin(time * 1.52)
	local shift = math.sin(time * 0.53 + 0.6) * 0.78 + math.sin(time * 0.93) * 0.22
	local cycle = time % 12.6
	local glance = beat(cycle, 4.1, 6.7)
	local adjust = beat(cycle, 9.0, 11.6)
	local look = math.sin(time * 0.47)
	local torso = CFrame.new(
		0.048 + 0.085 * shift - adjust * 0.028,
		AthletePose.Height + 0.020 * breath - adjust * 0.027,
		0.014 - 0.032 * shift
	) * CFrame.Angles(0.028 + breath * 0.017 - glance * 0.046, 0.08 + 0.08 * shift, -0.033 + 0.036 * shift)
	local jog = route and not still
	local stride = if jog then time / stridePeriod * math.pi * 2 else 0
	if route then
		rig.transform = route(time)
	end
	if jog then
		torso = CFrame.new(0, AthletePose.Height - 0.16 + math.cos(stride * 2) * 0.06, 0)
			* CFrame.Angles(-0.15, math.sin(stride) * 0.095, math.cos(stride) * 0.045)
	end
	local function world(frame)
		return rig.transform * AthletePose.scaleFrame(frame, Vector3.zero, rig.scale)
	end
	rig.root.CFrame = world(torso)
	rig.head.CFrame = world(
		torso
			* CFrame.new(0, 0.64, 0)
			* CFrame.Angles(
				0.017 + breath * 0.019 - glance * 0.29,
				-0.24 + 0.09 * look + 0.023 * shift + glance * 0.34,
				-0.046 * shift
			)
			* CFrame.new(0, 0.38, 0)
	)
	for _, limb in ipairs(rig.limbs) do
		local side = limb.side
		local swing = side * (0.12 + 0.105 * shift) + 0.037 * breath + adjust * 0.06
		local arm, forearm, hand = AthletePose.arm(
			torso,
			side,
			if jog then math.cos(stride) * side * 0.46 else swing,
			if jog then 0.16 else 0.22 + side * 0.054 + breath * 0.019,
			if jog then 0.98 else 0.31 + side * 0.12 + 0.083 * shift
		)
		limb.arm.CFrame, limb.forearm.CFrame, limb.hand.CFrame = world(arm), world(forearm), world(hand)
		local heel = if side == 1 then adjust else 0
		local shoe = if jog
			then runningFoot(route, time, side, rig.transform, rig.scale)
			else Vector3.new(side * 0.36, AthletePose.BootHeight, limb.bootZ + heel * 0.026)
		local thigh, shin, boot =
			AthletePose.leg(torso, CFrame.identity, side, shoe, if jog then 0 else heel * 0.085, -0.15)
		limb.thigh.CFrame, limb.shin.CFrame, limb.boot.CFrame = world(thigh), world(shin), world(boot)
	end
	for _, link in ipairs(rig.details) do
		if link.part.Parent then
			link.part.CFrame = link.driver.CFrame * link.offset
		end
	end
	Skeleton.update(rig.model)
	Face.step(rig.head, time, dt, if ball and glance > 0.15 then ball.Position else nil, still)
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
		visible = false,
		time = 0,
		elapsed = 0,
		retry = 0,
	}, MenuPlayer)
	view.Destroying:Once(function()
		self:clearRig()
	end)
	return self
end

function MenuPlayer:clearRig()
	if self.sourceConnection then
		self.sourceConnection:Disconnect()
		self.sourceConnection = nil
	end
	if self.rig then
		self.rig.model:Destroy()
	end
	self.rig, self.source, self.retry = nil, nil, 0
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
		panel = shirt:Lerp(KIT_SHADE, 0.20),
	}
	for _, item in ipairs(self.rig.model:GetDescendants()) do
		if item:IsA("BasePart") then
			local color = palette[item:GetAttribute("KitTint")]
			if color then
				Mesh.recolor(item, color)
			end
		elseif item:IsA("TextLabel") then
			item.TextColor3 = accent
			item.TextStrokeColor3 = shirt:Lerp(KIT_SHADE, 0.37)
		end
	end
end

function MenuPlayer:setKit(shirt: Color3, accent: Color3)
	if self.shirt ~= shirt or self.accent ~= accent then
		self.shirt, self.accent = shirt, accent
		self:applyKit()
	end
end

function MenuPlayer:loadRig()
	local scene = self.scene
	local source = sourcePlayer(scene and scene.sourceName)
	if not source or not source.Archivable or (source:GetAttribute("SculptPending") or 0) > 0 then
		return
	end
	local model = source:Clone()
	if scene then
		model.Name = scene.name or "Joueur de présentation"
	end
	local rig = prepareRig(model, if scene then scene.transform else CFrame.identity, scene ~= nil)
	if not rig then
		model:Destroy()
		return
	end
	self.rig, self.source = rig, source
	self:applyKit()
	Face.expression(rig.head, "focus")
	pose(
		rig,
		if self.reducedMotion then 0 else self.time,
		POSE_INTERVAL,
		scene and scene.ball,
		self.reducedMotion,
		scene and scene.route
	)
	if self.visible or not scene then
		model.Parent = self.world
	end
	self.sourceConnection = source.AncestryChanged:Connect(function()
		if not source:IsDescendantOf(Workspace) then
			self:clearRig()
		end
	end)
end

function MenuPlayer:place(transform: CFrame)
	self.scene.transform = transform
	if self.rig then
		self.rig.transform = transform
		pose(
			self.rig,
			if self.reducedMotion then 0 else self.time,
			POSE_INTERVAL,
			self.scene.ball,
			self.reducedMotion
		)
	end
end

function MenuPlayer:setVisible(visible: boolean, reducedMotion: boolean)
	local becameVisible = visible and not self.visible
	local motionChanged = reducedMotion ~= self.reducedMotion
	self.visible, self.reducedMotion = visible, reducedMotion
	self.view.Visible = visible and not self.scene
	if visible and not self.rig then
		if becameVisible then
			self:loadRig()
		end
	elseif self.rig then
		if visible and reducedMotion and motionChanged then
			pose(self.rig, 0, POSE_INTERVAL, self.scene and self.scene.ball, true, self.scene and self.scene.route)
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
	if not self.visible then
		return
	end
	if not self.rig then
		self.retry -= dt
		if self.retry <= 0 then
			self.retry = 0.25
			self:loadRig()
		end
	elseif not self.reducedMotion then
		self.time += math.min(dt, 0.1)
		self.elapsed += dt
		if self.elapsed >= POSE_INTERVAL then
			pose(
				self.rig,
				self.time,
				self.elapsed,
				self.scene and self.scene.ball,
				false,
				self.scene and self.scene.route
			)
			self.elapsed %= POSE_INTERVAL
		end
	end
end

return MenuPlayer
