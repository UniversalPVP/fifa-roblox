-- Local gallery in Studio Play. Two copies of each actual head in identical
-- light. No photo, UI overlay or generated image is used to draw the model.
local S = game.ReplicatedStorage.PleinAxe
local Face, P = require(S.FootballerFace), require(S.ClubPortraits)
-- Keep multiple Studio asset conversions in flight only in the contact
-- sheet test. Each worker loads unmodified modules into an isolated cache.
local previous = S:FindFirstChild("GalleryJobs")
if previous then
	previous:Destroy()
end
local jobs = Instance.new("Folder")
jobs.Name = "GalleryJobs"
jobs.Parent = S
local renderers = { Face }
local workers = workspace:GetAttribute("SheetWorkers") or 1
for _ = 2, math.clamp(workers, 1, 6) do
	local bundle = Instance.new("Folder")
	bundle.Parent = jobs
	for _, module in
		{
			"FootballerFace",
			"FootballerHair",
			"HairFlow",
			"HairSections",
			"ScalpBlend",
			"CroppedWaves",
			"HairFibres",
			"FootballerFaceGeometry",
			"PortraitHair",
			"PortraitFeatures",
			"CharacterMesh",
			"GarmentMesh",
			"AthletePose",
			"PlayerDesign",
			"MbappeSculpt",
			"SquadSculpt",
			"PortraitFront",
			"PortraitFinish",
			"PortraitStudy",
			"PortraitRoster",
			"PortraitFinishClubs",
			"PortraitStudyClubs",
			"PortraitOriginals",
			"PortraitFit",
			"PortraitContours",
		}
	do
		S[module]:Clone().Parent = bundle
	end
	if S:FindFirstChild("PortraitReview") then
		S.PortraitReview:Clone().Parent = bundle
	end
	table.insert(renderers, require(bundle.FootballerFace))
end
local l = game:GetService("Lighting")
local gui = game.Players.LocalPlayer.PlayerGui.Galerie
gui.Enabled = false
game.Players.LocalPlayer.PlayerScripts.Galerie.Enabled = false
local cam = workspace.CurrentCamera
local v = Vector3.new
local function render(page, ids, cols, rows, offset)
	local folder = Instance.new("Folder")
	folder.Name = "Planche" .. page
	folder.Parent = workspace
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
	local origin = v(offset / 3, 65, 0)
	local pitch = if cols == 2 then 1.06 else 1.055
	local high = pitch * rows
	local wide = high * cam.ViewportSize.X / cam.ViewportSize.Y
	local d = high * (if cols == 2 then 2.65 else 4.2)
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
	local pending = {}
	for index, id in ids do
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
		local h = renderers[1 + (index - 1) % #renderers].make(
			m,
			torso,
			{ skin = skin, hair = p.hair, morph = p.morph },
			false,
			p
		)
		m.PrimaryPart = h
		table.insert(pending, m)
		if index % 3 == 0 then
			task.wait()
		end
	end
	local limit = time() + 12
	for index, m in pending do
		while (m:GetAttribute("SculptPending") or 0) > 0 and time() < limit do
			task.wait()
		end
		assert(
			(m:GetAttribute("SculptPending") or 0) == 0 and not m:FindFirstChild("Volume de secours", true),
			m.Name
		)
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
		for a = 0, 1 do
			local actor = if a == 0 then m else m:Clone()
			local x = (0.5 - (((index - 1) % cols) * 2 + a + 0.5) / (2 * cols)) * wide
			local y = (0.5 - (math.floor((index - 1) / cols) + 0.5) / rows) * high - 0.052
			local point = origin + v(x - 0.053 * a, y, 0)
			local toward = CFrame.lookAt(point, origin + v(0, 0, -d))
			actor:PivotTo(toward * CFrame.Angles(0, a * math.pi * 0.5, 0))
			actor.Parent = folder
		end
	end
	folder:SetAttribute("Count", #pending)
	folder:SetAttribute("View", CFrame.lookAt(origin + v(0, 0, -d), origin))
	folder:SetAttribute("Fov", math.deg(math.atan(0.5 * high / d)) * 2)
	folder:SetAttribute("Target", CFrame.new(origin))
end
local ticket = game.HttpService:GenerateGUID(false)
workspace:SetAttribute("Ticket260", ticket)
local all = P.catalogue()
local ids = {}
for id in all do
	table.insert(ids, id)
end
table.sort(ids)
l.GlobalShadows = true
l.EnvironmentSpecularScale = 0.1
l.ExposureCompensation = 0.34
l.Brightness = 1.03
l.ClockTime = 13.8
l.Ambient = Color3.fromRGB(160, 165, 171)
l.OutdoorAmbient = Color3.fromRGB(168, 172, 181)
cam.CameraType = Enum.CameraType.Scriptable
local function show(page)
	local f = workspace:FindFirstChild("Planche" .. page)
	assert(f and f:GetAttribute("Count"), "not ready")
	cam.FieldOfView = f:GetAttribute("Fov")
	cam.CFrame = f:GetAttribute("View")
	cam.Focus = f:GetAttribute("Target")
	workspace:SetAttribute("Active260", page)
end
local cols, rows = workspace:GetAttribute("Columns260") or 5, workspace:GetAttribute("Rows260") or 4
local first = workspace:GetAttribute("From260") or 1
local total = workspace:GetAttribute("To260") or math.ceil(#ids / (cols * rows))
local picks = workspace:GetAttribute("Pick260")
if picks then
	ids = string.split(picks, ",")
end
task.spawn(function()
	local ok, err = pcall(function()
		for page = first, total do
			local list = {}
			for j = (page - 1) * cols * rows + 1, math.min(page * cols * rows, #ids) do
				table.insert(list, ids[j])
			end
			render(page, list, cols, rows, (page % 3) * 44)
			if page == first then
				show(page)
			end
			workspace:SetAttribute("Ready260", page)
			if page > first then
				repeat
					task.wait()
				until workspace:GetAttribute("Advance260") == page or workspace:GetAttribute("Ticket260") ~= ticket
				if workspace:GetAttribute("Ticket260") ~= ticket then
					return
				end
				show(page)
				workspace["Planche" .. (page - 1)]:Destroy()
			end
		end
	end)
	if not ok then
		workspace:SetAttribute("Fail260", tostring(err))
	end
end)
return "ready"
