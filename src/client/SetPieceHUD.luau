local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local Controls = require(Shared.Controls)
local Math = require(Shared.FieldMath)
local Theme = require(script.Parent.Theme)

local SetPieceHUD = {}
SetPieceHUD.__index = SetPieceHUD

local function frame(parent, name, size, color, transparency)
	local result = Instance.new("Frame")
	result.Name, result.Size = name, size
	result.BackgroundColor3, result.BackgroundTransparency = color, transparency
	result.BorderSizePixel, result.Interactable = 0, false
	result.Parent = parent
	return result
end

function SetPieceHUD.new(parent, settings)
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.DisplayOrder, gui.IgnoreGuiInset = "PleinAxeCoupsDePiedArretes", 22, true
	gui.ResetOnSpawn, gui.Enabled, gui.Parent = false, false, parent
	local panel = frame(gui, "Aide", UDim2.fromOffset(490, 73), Theme.ink, 0.19)
	panel.AnchorPoint, panel.Position = Vector2.new(0.5, 1), UDim2.fromScale(0.5, 0.86)
	local corners = Instance.new("UICorner")
	corners.CornerRadius, corners.Parent = UDim.new(0, 6), panel
	local caption = Instance.new("TextLabel")
	caption.Name, caption.TextSize, caption.Font = "Commandes", 15, Enum.Font.GothamMedium
	caption.Size, caption.Position = UDim2.new(1, -24, 1, -13), UDim2.fromOffset(12, 0)
	caption.BackgroundTransparency, caption.TextWrapped, caption.TextColor3 = 1, true, Theme.ice
	caption.Parent = panel
	local power = frame(panel, "Puissance", UDim2.new(1, -20, 0, 3), Theme.line, 0.33)
	power.Position = UDim2.new(0, 10, 1, -10)
	local fill = frame(power, "Charge", UDim2.fromScale(0, 1), Theme.mint, 0)

	local ballRing = frame(gui, "Timing", UDim2.fromOffset(60, 60), Theme.ink, 1)
	ballRing.AnchorPoint = Vector2.new(0.5, 0.5)
	local circle = Instance.new("UICorner")
	circle.CornerRadius, circle.Parent = UDim.new(0.5, 0), ballRing
	local stroke = Instance.new("UIStroke")
	stroke.Color, stroke.Thickness, stroke.Parent = Theme.mint, 3, ballRing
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
		caption = caption,
		ring = ballRing,
		stroke = stroke,
		marks = marks,
		settings = settings,
		power = fill,
	}, SetPieceHUD)
end

function SetPieceHUD:onState(state)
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
	local width = math.min(camera.ViewportSize.X * 0.52, 490)
	self.panel.Size = UDim2.fromOffset(width, if width < 330 then 92 else 73)
	self.power.Size = UDim2.fromScale(input:power(), 1)
	local preferred = UserInputService.PreferredInput
	local device = if preferred == Enum.PreferredInput.Gamepad
		then "gamepad"
		elseif preferred == Enum.PreferredInput.Touch then "touch"
		else "keyboard"
	local shoot = Controls.label(self.settings, device, "shoot")
	if self.penalty then
		self.caption.Text = "PENALTY\nVise et relâche " .. shoot .. " quand le cercle est vert"
	else
		local pass = Controls.label(self.settings, device, "pass")
		local cross = Controls.label(self.settings, device, "cross")
		local effect = if device == "touch" then "Tir placé" else Controls.label(self.settings, device, "finesse")
		self.caption.Text = "COUP FRANC\n"
			.. shoot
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
