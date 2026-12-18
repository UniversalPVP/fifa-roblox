-- Offline art review. Uses exactly the same mesh factory and team selection as the game.
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local root = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Config = require(root.Config)
local Portraits = require(root.ClubPortraits)
local Design = require(root.PlayerDesign)
local Model = require(root.FootballerModel)

local actors = {}
for club = 1, #Config.Clubs do
	if Portraits.get(100 * club + 1) then
		for _, group in { Config.newTeam("H", club, 1, "4-3-3"), Config.newBench("H", club, 1) } do
			for _, actor in group do
				if Portraits.get(actor.portraitId) then
					table.insert(actors, actor)
				end
			end
		end
	end
end
local extras = Config.newTeam("H", 2, 1, "4-3-3")
for k, slot in { 1, 3, 4 } do
	local actor = extras[slot]
	actor.name, actor.portraitId, actor.number = "Étude 0" .. k, -k, 26 + k
	table.insert(actors, actor)
end

local rgb, v = Color3.fromRGB, Vector3.new
local scene = Instance.new("Folder")
scene.Parent = workspace
scene.Name = "Collection"
local function surface(position, size, color)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide = true, false
	p.Material, p.Color = Enum.Material.SmoothPlastic, color
	p.Size, p.Position = size, position
	p.Parent = scene
	return p
end
local function lamp(position, power, color)
	local p = surface(position, v(0.1, 0.1, 0.1), color)
	p.Transparency = 1
	local l = Instance.new("PointLight")
	l.Brightness, l.Color, l.Range = power, color, 11
	l.Parent = p
end
Lighting.GlobalShadows = true
Lighting.ClockTime, Lighting.Brightness = 13.8, 1.35
Lighting.Ambient, Lighting.OutdoorAmbient = rgb(120, 127, 144), rgb(137, 146, 157)
surface(v(0, 40, 6), v(100, 50, 0.2), rgb(31, 71, 78))
surface(v(0, 39.9, 0), v(75, 0.2, 48), rgb(35, 59, 61))
lamp(v(2.4, 45.1, -3.3), 0.75, rgb(255, 244, 234))
lamp(v(-2, 44.9, 1.9), 1.85, rgb(181, 228, 255))
local camera = workspace.CurrentCamera
camera.CameraType = Enum.CameraType.Scriptable
camera.FieldOfView = 22

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset = "Galerie", false, true
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
local fade = Instance.new("Frame")
fade.BackgroundColor3, fade.BorderSizePixel = rgb(4, 17, 20), 0
fade.Size = UDim2.fromScale(1, 1)
fade.Parent = gui
local grad = Instance.new("UIGradient")
grad.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.29, 0.085),
	NumberSequenceKeypoint.new(0.61, 1),
	NumberSequenceKeypoint.new(1, 1),
})
grad.Parent = fade

local mint, white, muted = rgb(102, 248, 161), rgb(248, 251, 249), rgb(186, 212, 208)
local function textRow(caption, x, y, width, h, color, callback)
	local row = Instance.new(if callback then "TextButton" else "TextLabel")
	row.Position, row.Size = UDim2.fromScale(x, y), UDim2.fromScale(width, h)
	row.BackgroundColor3, row.BackgroundTransparency = rgb(16, 54, 55), if callback then 0.14 else 1
	row.BorderSizePixel = 0
	row.Text, row.TextColor3, row.TextScaled = caption, color, true
	row.Font = if h > 0.05 then Enum.Font.GothamBlack else Enum.Font.GothamMedium
	row.TextXAlignment = if callback then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
	row.Parent = gui
	if callback then
		local pad = Instance.new("UIPadding")
		pad.Parent = row
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0.28, 0), UDim.new(0.28, 0)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 6)
		corner.Parent = row
		row.Activated:Connect(callback)
	end
	return row
end
textRow("PLEIN AXE", 0.062, 0.137, 0.24, 0.046, white)
local count = textRow("", 0.062, 0.315, 0.35, 0.025, mint)
local name = textRow("", 0.060, 0.369, 0.41, 0.084, white)
local club = textRow("", 0.062, 0.487, 0.38, 0.038, white)
local detail = textRow("", 0.062, 0.551, 0.36, 0.029, muted)

local rig, visible, angle, wanted, full = nil, 0, 0, 1, false
local function change(step)
	wanted = (wanted - 1 + step) % #actors + 1
	gui:SetAttribute("Index", wanted)
end
local zoom
local function toggle()
	full = not full
	zoom.Text = if full then "Visage" else "En pied"
end
textRow("Précédent", 0.062, 0.705, 0.109, 0.063, white, function()
	change(-1)
end)
textRow("Suivant", 0.178, 0.705, 0.10, 0.063, mint, function()
	change(1)
end)
zoom = textRow("En pied", 0.285, 0.705, 0.095, 0.063, white, toggle)
textRow("Glisse pour tourner le joueur", 0.062, 0.821, 0.33, 0.026, muted)
local pointer, lastX
Input.InputBegan:Connect(function(i, used)
	if used then
		return
	end
	if i.KeyCode == Enum.KeyCode.Right then
		change(1)
	elseif i.KeyCode == Enum.KeyCode.Left then
		change(-1)
	elseif i.KeyCode == Enum.KeyCode.Space then
		toggle()
	elseif i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		pointer, lastX = i, i.Position.X
	end
end)
Input.InputChanged:Connect(function(i)
	if pointer and (pointer == i or i.UserInputType == Enum.UserInputType.MouseMovement) then
		angle += (i.Position.X - lastX) * 0.009
		lastX = i.Position.X
	end
end)
Input.InputEnded:Connect(function(i)
	if pointer == i then
		pointer = nil
	end
end)
local base = CFrame.new(0, 40, 0)
local distance, low = 3.8, 0.22
Run.RenderStepped:Connect(function(dt)
	if not rig then
		return
	end
	local alpha = 1 - math.exp(-dt * 13)
	local ratio = camera.ViewportSize.X / math.max(1, camera.ViewportSize.Y)
	local height = rig.head.Position.Y - 40
	local d = if full then (height + 0.42) * 2.93 else 3.8
	distance += (d * math.max(1, 1.38 / math.max(0.1, ratio)) - distance) * alpha
	low += ((if full then (height - 0.32) * 0.5 else 0.22) - low) * alpha
	Model.stand(rig, base * CFrame.Angles(0, angle, 0), time())
	local target = v(0.080 * ratio * distance, 40 + height - low, 0)
	camera.CFrame = CFrame.lookAt(target - v(0, -0.17, distance), target)
	camera.Focus = CFrame.new(target)
end)
-- Finish one bake at a time. Never expose a partly loaded portrait on rapid navigation.
change(0)
while gui.Parent do
	if visible == wanted then
		gui:GetAttributeChangedSignal("Index"):Wait()
	end
	local index = wanted
	local actor = actors[index]
	local nextRig = Model.new(actor)
	Model.prepareDisplay(nextRig)
	Model.stand(nextRig, CFrame.new(0, 140, 0), 0)
	nextRig.model.Parent = scene
	local untilTime = time() + 8
	repeat
		task.wait()
	until (
			(nextRig.model:GetAttribute("SculptPending") or 0) == 0
			and nextRig.head["Coiffure"]:GetAttribute("HairFibers")
		) or time() > untilTime
	if wanted ~= index then
		nextRig.model:Destroy()
	else
		if rig then
			rig.model:Destroy()
		end
		rig, visible = nextRig, index
		Model.stand(rig, base * CFrame.Angles(0, angle, 0), time())
		count.Text = string.format("PORTRAITS    /    %03d   —   %03d", index, #actors)
		name.Text = actor.name
		club.Text = if actor.portraitId > 0 then Config.Clubs[actor.clubIndex].name else "Hors effectif"
		detail.Text = string.format(
			"N° %d     ·     %s     ·     %d cm",
			actor.number,
			actor.role,
			Design.cm(Portraits.get(actor.portraitId).morph)
		)
		gui:SetAttribute("Ready", index)
	end
end
