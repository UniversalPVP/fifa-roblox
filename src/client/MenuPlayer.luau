local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("PleinAxe")
local AthletePose = require(Shared.AthletePose)

type Scene = { parent: Instance, transform: CFrame }

local MenuPlayer = {}
MenuPlayer.__index = MenuPlayer

local KIT_SHADE = Color3.fromRGB(20, 34, 41)
local KIT_LIGHT = Color3.fromRGB(242, 245, 234)
local POSE_INTERVAL = 1 / 30
local SIDES = {
	{ sign = -1, suffix = " gauche", bootZ = 0.13 },
	{ sign = 1, suffix = " droit", bootZ = -0.22 },
}

local function part(model, name)
	local child = model:FindFirstChild(name)
	return if child and child:IsA("BasePart") then child else nil
end

local function sourcePlayer()
	local stadium = Workspace:FindFirstChild("PleinAxeArena")
	local footballers = stadium and stadium:FindFirstChild("Footballers")
	if not footballers then
		return nil
	end
	local striker = footballers:FindFirstChild("H11")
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
	local root, head = part(model, "Root"), part(model, "Tête")
	if not root or not head then
		return nil
	end
	local rig = { model = model, root = root, head = head, limbs = {}, details = {}, transform = transform }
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
			if detail ~= head then
				table.insert(rig.details, { driver = driver, part = detail, offset = offset })
			end
			item:Destroy()
		elseif item:IsA("BasePart") then
			local silhouette = item.Anchored
			item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery = true, false, false, false
			item.LocalTransparencyModifier = 0
			if item.Material == Enum.Material.Fabric then
				item.Material = Enum.Material.SmoothPlastic
			end
			if worldSpace then
				item.CastShadow = silhouette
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

local function pose(rig, time)
	local breath = math.sin(time * 1.72)
	local shift = math.sin(time * 0.77)
	local look = math.sin(time * 0.58)
	local torso = CFrame.new(0.075 + 0.065 * shift, AthletePose.Height + 0.024 * breath, 0.015 - 0.044 * shift)
		* CFrame.Angles(0.023 + breath * 0.026, 0.10 + 0.06 * shift, -0.043 + 0.029 * shift)
	local worldTorso = rig.transform * torso
	rig.root.CFrame = worldTorso
	rig.head.CFrame = worldTorso
		* CFrame.new(0, 0.64, 0)
		* CFrame.Angles(0.018 + breath * 0.04, -0.22 + 0.13 * look + 0.024 * shift, -0.05 * shift)
		* CFrame.new(0, 0.38, 0)
	for _, limb in ipairs(rig.limbs) do
		local side = limb.side
		limb.arm.CFrame, limb.forearm.CFrame, limb.hand.CFrame = AthletePose.arm(
			worldTorso,
			side,
			side * (0.13 + 0.12 * shift) + 0.058 * breath,
			0.27 + side * 0.046 + breath * 0.025,
			0.38 + side * 0.16 + 0.10 * shift
		)
		local shoe = Vector3.new(side * 0.365, AthletePose.BootHeight, limb.bootZ)
		local thigh, shin, boot = AthletePose.leg(torso, CFrame.identity, side, shoe, 0, -0.18)
		limb.thigh.CFrame, limb.shin.CFrame, limb.boot.CFrame =
			rig.transform * thigh, rig.transform * shin, rig.transform * boot
	end
	for _, link in ipairs(rig.details) do
		link.part.CFrame = link.driver.CFrame * link.offset
	end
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
	self.rig.root.Color = shirt
	for _, limb in ipairs(self.rig.limbs) do
		limb.arm.Color, limb.shin.Color, limb.thigh.Color = shirt, shirt, shorts
	end
	for _, link in ipairs(self.rig.details) do
		local item = link.part
		local name = item.Name
		if name == "Ceinture du short" then
			item.Color = shorts
		elseif name == "Taille du maillot" or name == "Cheville" then
			item.Color = shirt
		elseif name == "Empiècement latéral" then
			item.Color = shirt:Lerp(KIT_SHADE, 0.20)
		elseif name == "Empeigne" then
			item.Color = shirt:Lerp(KIT_LIGHT, 0.34)
		elseif
			name == "Col"
			or name == "Ourlet"
			or name == "Liseré du short"
			or name == "Bord de chaussette"
			or name == "Semelle"
		then
			item.Color = accent
		end
	end
	for _, gui in ipairs(self.rig.model:GetDescendants()) do
		if gui:IsA("TextLabel") then
			gui.TextColor3 = accent
			gui.TextStrokeColor3 = shirt:Lerp(KIT_SHADE, 0.37)
		elseif
			gui:IsA("Frame")
			and (gui.Name == "Écusson tissé" or gui.Name == "Galon haut" or gui.Name == "Galon bas")
		then
			gui.BackgroundColor3 = accent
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
	local source = sourcePlayer()
	if not source or not source.Archivable then
		return
	end
	local model = source:Clone()
	local scene = self.scene
	local rig = prepareRig(model, if scene then scene.transform else CFrame.identity, scene ~= nil)
	if not rig then
		model:Destroy()
		return
	end
	self.rig, self.source = rig, source
	self:applyKit()
	pose(rig, if self.reducedMotion then 0 else self.time)
	if self.visible or not scene then
		model.Parent = self.world
	end
	self.sourceConnection = source.AncestryChanged:Connect(function()
		if not source:IsDescendantOf(Workspace) then
			self:clearRig()
		end
	end)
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
			pose(self.rig, 0)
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
			self.elapsed %= POSE_INTERVAL
			pose(self.rig, self.time)
		end
	end
end

return MenuPlayer
