local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("PleinAxe")
local FootballerModel = require(Shared.FootballerModel)

local PlayerPreview = {}
PlayerPreview.__index = PlayerPreview

local appearanceFields = {
	"id",
	"name",
	"number",
	"skin",
	"hair",
	"hairStyle",
	"hideHair",
	"equipment",
	"portraitId",
	"shirtNumber",
	"bodyBuild",
	"design",
	"foot",
	"color",
	"accent",
	"keeper",
}
local POSE_INTERVAL = 1 / 30

local function sameAppearance(previous, current)
	if not previous then
		return false
	end
	for _, field in ipairs(appearanceFields) do
		if previous[field] ~= current[field] then
			return false
		end
	end
	return true
end

function PlayerPreview.new(parent: GuiObject)
	local view = Instance.new("ViewportFrame")
	view.Name = "ApercuJoueur"
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundTransparency = 1
	view.Interactable, view.Visible = false, false
	view.Ambient = Color3.fromRGB(143, 156, 153)
	view.LightColor = Color3.fromRGB(255, 235, 206)
	view.LightDirection = Vector3.new(-0.88, -1.25, -0.75).Unit
	view.Parent = parent

	local actorWorld = Instance.new("WorldModel")
	actorWorld.Name = "JoueurLocal"
	actorWorld.Parent = view
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.Parent = view
	view.CurrentCamera = camera
	local function framePlayer()
		local size = view.AbsoluteSize
		local aspect = if size.Y > 0 then size.X / size.Y else 1
		local distance = math.max(8.7, 5.0 / math.max(aspect, 0.35))
		local focus = Vector3.new(0, 2.03, 0)
		local direction = Vector3.new(0.31, 0.055, -1).Unit
		camera.CFrame = CFrame.lookAt(focus + direction * distance, focus)
	end
	view:GetPropertyChangedSignal("AbsoluteSize"):Connect(framePlayer)
	framePlayer()

	local self = setmetatable({
		view = view,
		world = actorWorld,
		age = 0,
		elapsed = 0,
		active = false,
	}, PlayerPreview)
	view.Destroying:Once(function()
		self:setActive(false)
	end)
	return self
end

function PlayerPreview:show(actor)
	if self.rig and sameAppearance(self.appearance, actor) then
		return
	end
	if self.rig then
		self.rig.model:Destroy()
	end
	self.appearance = table.clone(actor)
	self.rig = FootballerModel.new(actor)
	FootballerModel.prepareDisplay(self.rig)
	FootballerModel.stand(self.rig, nil, if GuiService.ReducedMotionEnabled then 0 else self.age)
	self.ready = (self.rig.model:GetAttribute("SculptPending") or 0) == 0
	if self.ready then
		self.rig.model.Parent = self.world
	end
	self.view.Visible = self.active and self.ready
end

function PlayerPreview:setActive(visible: boolean)
	self.active = visible
	self.view.Visible = visible and self.ready == true
	if not visible then
		if self.renderConnection then
			self.renderConnection:Disconnect()
			self.renderConnection = nil
		end
	elseif not self.renderConnection then
		self.renderConnection = RunService.PreRender:Connect(function(dt)
			if not self.rig then
				return
			end
			if not self.ready then
				if (self.rig.model:GetAttribute("SculptPending") or 0) > 0 then
					return
				end
				self.ready = true
				self.rig.model.Parent = self.world
				self.view.Visible = true
			end
			local reduceMotion = GuiService.ReducedMotionEnabled
			if reduceMotion then
				if not self.previousReducedMotion then
					FootballerModel.stand(self.rig)
				end
			else
				self.age += math.min(0.1, dt)
				self.elapsed += dt
				if self.elapsed >= POSE_INTERVAL then
					self.elapsed %= POSE_INTERVAL
					FootballerModel.stand(self.rig, nil, self.age)
				end
			end
			self.previousReducedMotion = reduceMotion
		end)
	end
end

return PlayerPreview
