local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local Controls = require(Shared.Controls)
local Math = require(Shared.FieldMath)
local Theme = require(script.Parent.Theme)
local UIIcons = require(script.Parent.UIIcons)

local SetPieceHUD = {}
SetPieceHUD.__index = SetPieceHUD

local function frame(parent, name, size, color, transparency)
	local result = Instance.new("Frame")
	result.Name, result.Size = name, size
	result.BackgroundColor3, result.BackgroundTransparency = color, transparency or 0
	result.BorderSizePixel, result.Interactable = 0, false
	result.Parent = parent
	return result
end

local function corner(obj, radius)
	local curve = Instance.new("UICorner")
	curve.CornerRadius, curve.Parent = UDim.new(0, radius), obj
end

local function label(parent, name, height, size, color)
	local obj = Instance.new("TextLabel")
	obj.Name, obj.TextSize, obj.Font = name, size, Enum.Font.GothamMedium
	obj.Size = UDim2.new(1, -60, 0, height)
	obj.BackgroundTransparency, obj.Interactable = 1, false
	obj.TextColor3, obj.TextXAlignment = color, Enum.TextXAlignment.Left
	obj.Parent = parent
	return obj
end

function SetPieceHUD.new(parent, settings)
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.DisplayOrder, gui.IgnoreGuiInset = "PleinAxeCoupsDePiedArretes", 22, true
	gui.ResetOnSpawn, gui.Enabled, gui.Parent = false, false, parent
	local panel = frame(gui, "Aide", UDim2.fromOffset(408, 76), Theme.panel, 0.1)
	panel.AnchorPoint = Vector2.new(0.5, 1)
	corner(panel, 7)
	local badge = frame(panel, "Signal", UDim2.fromOffset(35, 38), Theme.mint)
	badge.Position = UDim2.fromOffset(9, 10)
	corner(badge, 4)
	UIIcons.mount(badge, "Target", 7, 9, 20, Theme.ink)
	local title = label(panel, "Action", 23, 18, Theme.ice)
	title.Position, title.FontFace = UDim2.fromOffset(54, 6), Theme.display
	local caption = label(panel, "Commandes", 35, 12, Theme.gray)
	caption.Position, caption.TextWrapped = UDim2.fromOffset(54, 27), true
	local power = frame(panel, "Puissance", UDim2.new(1, -20, 0, 3), Theme.line, 0.33)
	power.Position = UDim2.new(0, 10, 1, -11)
	corner(power, 2)
	local fill = frame(power, "Charge", UDim2.fromScale(0, 1), Theme.mint, 0)
	corner(fill, 2)

	local ballRing = frame(gui, "Timing", UDim2.fromOffset(60, 60), Theme.ink, 1)
	ballRing.AnchorPoint = Vector2.new(0.5, 0.5)
	local circle = Instance.new("UICorner")
	circle.CornerRadius, circle.Parent = UDim.new(0.5, 0), ballRing
	local stroke = Instance.new("UIStroke")
	stroke.Color, stroke.Thickness, stroke.Parent = Theme.mint, 2, ballRing
	local marks = {}
	for index = 1, 7 do
		local marker = frame(gui, "Visée", UDim2.fromOffset(5, 5), Theme.mint, index * 0.055)
		marker.AnchorPoint = Vector2.new(0.5, 0.5)
		local rounded = Instance.new("UICorner")
		rounded.CornerRadius, rounded.Parent = UDim.new(0.5, 0), marker
		marks[index] = marker
	end
	return setmetatable({
		gui = gui,
		panel = panel,
		title = title,
		caption = caption,
		ring = ballRing,
		stroke = stroke,
		marks = marks,
		settings = settings,
		power = fill,
	}, SetPieceHUD)
end

function SetPieceHUD:onState(state)
	if state.phase == "Paused" or state.phase == "Menu" or state.phase == "Fulltime" then
		self.aim = nil
		return
	end
	local restart = state.restart
	local shootout = state.shootout
	self.aim = if restart
			and restart.ready
			and restart.canTake
		then restart.aim
		elseif shootout and shootout.side == "H" and shootout.stage == "Aim" and shootout.age then {
			facing = Vector3.xAxis,
			age = shootout.age,
		}
		else nil
	self.penalty = state.phase == "Penalty" or state.phase == "Shootout"
	self.receivedAt = os.clock()
end

function SetPieceHUD:update(ball, input, hidden)
	local camera = workspace.CurrentCamera
	local active = self.aim and ball and camera and not hidden
	self.gui.Enabled = active == true
	if not active then
		return
	end
	local viewport = camera.ViewportSize
	local width = math.clamp(viewport.X * 0.65, 245, 408)
	local offset = if viewport.X < 438 then 111 else 126
	self.panel.Position = UDim2.new(0.5, 0, 1, -offset)
	self.panel.Size = UDim2.fromOffset(width, if width < 315 then 86 else 76)
	self.caption.Size = UDim2.new(1, -65, 1, -43)
	self.power.Size = UDim2.fromScale(input:power(), 1)
	local preferred = UserInputService.PreferredInput
	local device = if preferred == Enum.PreferredInput.Gamepad
		then "gamepad"
		elseif preferred == Enum.PreferredInput.Touch then "touch"
		else "keyboard"
	local shoot = Controls.label(self.settings, device, "shoot")
	if self.penalty then
		self.title.Text = "PENALTY"
		self.caption.Text = "Vise puis relâche " .. shoot .. " quand le cercle est vert."
	else
		local pass = Controls.label(self.settings, device, "pass")
		local cross = Controls.label(self.settings, device, "cross")
		local effect = if device == "touch" then "Tir placé" else Controls.label(self.settings, device, "finesse")
		self.title.Text = "COUP FRANC"
		self.caption.Text = shoot
			.. " Tir   ·   "
			.. effect
			.. " Effet   ·   "
			.. cross
			.. " Centre   ·   "
			.. pass
			.. " Passe"
	end
	local age = self.aim.age + math.clamp(os.clock() - self.receivedAt, 0, 0.22)
	local pulse = Math.penaltyPulse(age, Constants.SetPiece.PenaltyPeriod)
	local point, visible = camera:WorldToViewportPoint(ball.Position)
	self.ring.Visible = visible and self.penalty
	self.ring.Position = UDim2.fromOffset(point.X, point.Y)
	local diameter = (32 + 73 * pulse) * math.clamp(camera.ViewportSize.Y / 800, 0.63, 1.24)
	self.ring.Size = UDim2.fromOffset(diameter, diameter)
	self.stroke.Color = if pulse <= Constants.SetPiece.PenaltyPerfectRadius
		then Theme.mint
		elseif pulse <= Constants.SetPiece.PenaltyAcceptableRadius then Theme.gold
		else Color3.fromRGB(245, 120, 115)
	local direction =
		Math.unit(Math.planar(if input.rawAim then input:rawAim() else input:visualAim()), self.aim.facing)
	local side = Vector3.new(-self.aim.facing.Z, 0, self.aim.facing.X)
	if self.penalty then
		local angle = math.clamp(direction.Z / math.max(0.55, math.abs(direction.X)), -1, 1)
		direction = Math.unit(self.aim.facing + Vector3.zAxis * angle * 0.44, self.aim.facing)
	else
		direction = Math.unit(self.aim.facing + side * direction:Dot(side) * 0.42, self.aim.facing)
	end
	for index, mark in self.marks do
		local progress = index / #self.marks
		local aim = ball.Position + direction * (progress * Constants.SetPiece.AimDistance)
		local image, onScreen = camera:WorldToViewportPoint(aim + Vector3.yAxis * progress * 0.20)
		mark.Position = UDim2.fromOffset(image.X, image.Y)
		mark.Visible = onScreen and (not self.penalty or index >= 3)
	end
end

return SetPieceHUD
