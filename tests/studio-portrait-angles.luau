-- Set Portrait265 to the UID and Pair265 to 1..5. Run on the local gallery client.
-- Client Play, on the private Studio gallery only. The stand uses the game's own face constructor.
-- Local gallery in Studio Play. Two copies of each actual head in identical
-- light. No photo, UI overlay or generated image is used to draw the model.
local S = game.ReplicatedStorage.PleinAxe
local Face, P = require(S.FootballerFace), require(S.ClubPortraits)

if workspace:FindFirstChild("Pilot265") then
	workspace.Pilot265:Destroy()
end
local l = game:GetService("Lighting")
local gui = game.Players.LocalPlayer.PlayerGui.Galerie
gui.Enabled = false
game.Players.LocalPlayer.PlayerScripts.Galerie.Enabled = false
local cam = workspace.CurrentCamera
local v = Vector3.new

local folder = Instance.new("Folder")
folder.Name = "Pilot265"
local id = workspace:GetAttribute("Portrait265") or "J1004725"
l.GlobalShadows = true
l.EnvironmentSpecularScale = 0.1
l.ExposureCompensation = 0.34
l.Brightness = 1.03
l.ClockTime = 13.8
l.Ambient = Color3.fromRGB(160, 165, 171)
l.OutdoorAmbient = Color3.fromRGB(168, 172, 181)
cam.CameraType = Enum.CameraType.Scriptable

local function block(cf, size)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.Size = size
	p.CFrame = cf
	p.Color = Color3.fromRGB(49, 75, 82)
	p.Material = Enum.Material.SmoothPlastic
	p.CastShadow = false
	p.Parent = folder
	return p
end
local origin = v(0, 65, 0)
local wide, high = 10, 7
block(CFrame.new(origin + v(0, 0, 1.3)), v(wide * 1.35, high * 1.35, 0.2))
local function lamp(pos, intensity, color)
	local p = block(CFrame.new(origin + pos), v(0.01, 0.01, 0.01))
	p.Transparency = 1
	local a = Instance.new("PointLight")
	a.Brightness = intensity
	a.Color = color
	a.Range = 18
	a.Parent = p
end
lamp(v(2, 4, -6), 0.65, Color3.fromRGB(255, 244, 234))
lamp(v(-2, 4, 1), 1.55, Color3.fromRGB(185, 221, 255))
do
	local p = P.get(id)
	local m = Instance.new("Model")
	local torso = Instance.new("Part")
	torso.Name = "Root"
	torso.Anchored = true
	torso.Transparency = 1
	torso.CanCollide = false
	torso.Parent = m
	m.Name = id
	local skin = p.skin
	local hot = math.clamp((skin.R - 0.48) / 0.45, 0, 1)
	skin = Color3.new(skin.R * (1 - 0.10 * hot), skin.G * (1 - 0.151 * hot), skin.B * (1 - 0.168 * hot))
	local h = Face.make(m, torso, { skin = skin, hair = p.hair, morph = p.morph }, false, p)
	m.PrimaryPart = h
	local limit = time() + 12
	while (m:GetAttribute("SculptPending") or 0) > 0 and time() < limit do
		task.wait()
	end
	assert((m:GetAttribute("SculptPending") or 0) == 0 and not m:FindFirstChild("Volume de secours", true), m.Name)
	for _, name in { "Visage sculpté", "Paupières et lèvres", "Expression", "Coiffure" } do
		local part = m.PrimaryPart[name]
		assert(
			part:IsA("MeshPart") and part.MeshContent ~= Content.none and part.Transparency == 0,
			m.Name .. name
		)
		part.CastShadow = false
	end
	-- Like FootballerModel.prepareDisplay, carry each baked surface in
	-- model space. Physics offsets on a welded display assembly can
	-- swallow the eyelids and lip seam even with an exact rig pose.
	for _, layer in m.PrimaryPart:GetChildren() do
		if layer:IsA("MeshPart") then
			layer.Anchored = true
			local link = layer:FindFirstChildOfClass("WeldConstraint")
			if link then
				link:Destroy()
			end
		end
	end

	m.Name = "A"
	m.Parent = folder
	local deadline = os.clock() + 8
	local function ready()
		local head = m.PrimaryPart
		if id == "J1004725" then
			local fibres = head:FindFirstChild("Fibres")
			if
				not fibres
				or fibres.LocalTransparencyModifier > 0
				or not head.Coiffure:GetAttribute("HairFibers")
				or not head["Paupières et lèvres"]:GetAttribute("MicroNormal")
			then
				return false
			end
		end
		return head["Visage sculpté"]:GetAttribute("SkinRelief") ~= nil
	end
	while not ready() and os.clock() < deadline do
		task.wait()
	end
	assert(id ~= "J1004725" or ready(), "Pilot materials failed to load")
	local copy = m:Clone()
	copy.Name = "B"
	copy.Parent = folder
end
folder.Parent = workspace

local f = workspace.Pilot265

local index = workspace:GetAttribute("Pair265") or 1
local poses = {
	{ { 0, 0, 0, 0 }, { -34, 2, 0, 0 } },
	{ { 90, 0, -0.05, 0 }, { -90, 0, 0.05, 0 } },
	{ { 180, 0, 0, 0 }, { -21, -34, 0, 0 } },
	{ { -72, 0, -0.045, -0.062 }, { -13, 1, -0.025, 0.121 } },
	{},
}
local pair = poses[index] or poses[1]
local tight = index == 4 or index == 5
local height = if tight then 0.344 else 0.754
local width = height * cam.ViewportSize.X / cam.ViewportSize.Y

local d = height * 6.2
cam.CameraType = Enum.CameraType.Scriptable
cam.FieldOfView = math.deg(2 * math.atan(height / (2 * d)))
cam.CFrame = CFrame.lookAt(origin + Vector3.new(0, 0, -d), origin)
cam.Focus = CFrame.new(origin)
for i, m in { f.A, f.B } do
	local p = if tight then poses[4][index - 3] else pair[i]
	local pos = origin + Vector3.new((1.5 - i) * width / 2 + p[3], p[4] - 0.025, 0)
	if tight then
		pos = origin
			+ Vector3.new(
				if i == 1 then (if index == 4 then -0.02 else 0.044) else 5,
				if index == 4 then -0.094 else 0.126,
				0
			)
	end
	local cf = CFrame.lookAt(pos, cam.CFrame.Position)
	m:PivotTo(cf * CFrame.Angles(math.rad(p[2]), math.rad(p[1]), 0))
end
task.wait(0.13)
return tostring(f.A.PrimaryPart["Visage sculpté"]:GetAttribute("SkinRelief"))
