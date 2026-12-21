-- Local gallery only. One model per ID, then three copies of its rendered
-- layers. Clone workers only for independent mesh build queues. Wait for
-- the recorded page before replacing it. The caller saves each result.
local S = game.ReplicatedStorage.PleinAxe
local neutral = true
local closeUp = true
local turntable = workspace:GetAttribute("Turntable272") == true
local angles = if turntable then { 0 } elseif neutral then { 0, 38, 90, -90, 180 } else { 0, 90, 38, 180 }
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
for _, old in workspace:GetChildren() do
	if old.Name:match("^Planche%d+$") then
		old:Destroy()
	end
end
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
		p.Color = if neutral then Color3.fromRGB(112, 112, 112) else Color3.fromRGB(49, 75, 82)
		p.Material = Enum.Material.SmoothPlastic
		p.CastShadow = false
		p.Parent = folder
		return p
	end
	local origin = v(offset, 65, 0)
	local pitch = 0.966
	local rowsData = {}
	local high = pitch * rows
	local wide = high * cam.ViewportSize.X / cam.ViewportSize.Y
	local d = high * (if neutral then 6 elseif cols == 2 then 2.65 else 4.2)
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
	if neutral then
		lamp(v(0, 3, -8), if closeUp then 0.38 else 1.35, Color3.new(1, 1, 1))
	else
		lamp(v(2, 4, -6), 0.65, Color3.fromRGB(255, 244, 234))
		lamp(v(-2, 4, 1), 1.55, Color3.fromRGB(185, 221, 255))
	end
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
		local tone = (p.morph.tone - 11) / 10
		local skin = p.skin:Lerp(
			if tone < 0 then Color3.fromRGB(54, 24, 17) else Color3.fromRGB(255, 230, 204),
			math.abs(tone) * 0.23
		)
		local hot = math.clamp((skin.R - 0.48) / 0.45, 0, 1)
		skin = Color3.new(skin.R * (1 - 0.10 * hot), skin.G * (1 - 0.151 * hot), skin.B * (1 - 0.168 * hot))
		local h = renderers[1 + (index - 1) % #renderers].make(
			m,
			torso,
			{ skin = skin, hair = p.hair, morph = p.morph, matchKit = true },
			false,
			p
		)
		m.PrimaryPart = h
		table.insert(pending, m)
		if index % 3 == 0 then
			task.wait()
		end
	end
	local limit = time() + 32
	for index, m in pending do
		local h = m.PrimaryPart
		local skin = h["Visage sculpté"]
		local lids = h["Paupières et lèvres"]
		while
			(
				(m:GetAttribute("SculptPending") or 0) > 0
				or not skin:GetAttribute("MicroNormal")
				or not lids:GetAttribute("MicroNormal")
				or not h.Coiffure:GetAttribute("HairFibers")
			) and time() < limit
		do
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
		local function check(part)
			assert(
				part.MeshContent ~= Content.none
					and part:GetAttribute("Triangles") > 0
					and part:GetAttribute("Triangles") <= 20000,
				m.Name .. " " .. part.Name
			)
			return part:GetAttribute("Triangles")
		end
		local function pbr(part, alpha, sz)
			local mat = assert(part:FindFirstChildOfClass("SurfaceAppearance"), m.Name .. " " .. part.Name)
			assert(mat.AlphaMode == alpha and mat.Color == part.Color, m.Name .. " " .. part.Name .. " pigment")
			for _, key in { "NormalMapContent", "RoughnessMapContent", "ColorMapContent" } do
				local map = mat[key].Object
				assert(map and map.Size == sz, m.Name .. " " .. key)
			end
			return mat
		end
		local function skinMap(part)
			return pbr(part, Enum.AlphaMode.Overlay, Vector2.new(896, 480)).NormalMapContent
		end
		assert(skinMap(skin) == skinMap(lids), m.Name)
		local mat = pbr(h.Coiffure, Enum.AlphaMode.Overlay, Vector2.new(1024, 448))
		local strips = h:FindFirstChild("Fibres")
		if strips then
			local fine = pbr(strips, Enum.AlphaMode.Transparency, Vector2.new(1024, 448))
			assert(fine.ColorMapContent == mat.ColorMapContent and strips.LocalTransparencyModifier == 0, m.Name)
		end
		local lod = check(h["Visage distant"]) + check(h["Coupe distante"])
		h["Visage distant"].Transparency = 1
		h["Coupe distante"].Transparency = 1
		local item = {
			m.Name,
			check(skin),
			check(lids),
			check(h.Expression),
			check(h.Coiffure),
			if strips then check(strips) else 0,
			lod,
			skin:GetAttribute("SkinChart"),
			m:GetAttribute("BeardStyle"),
			m:GetAttribute("HairStyle"),
		}
		table.insert(rowsData, item)
		for a = 0, #angles - 1 do
			local actor = if a == 0 then m else m:Clone()
			local x = (0.5 - (((index - 1) % cols) * #angles + a + 0.5) / (#angles * cols)) * wide
			local y = (0.5 - (math.floor((index - 1) / cols) + 0.5) / rows) * high - 0.052
			local offsetX = if neutral
				then 0.045 * math.sin(math.rad(angles[a + 1]))
				elseif a == 1 then 0.053
				elseif a == 2 then 0.032
				else 0
			local point = origin + v(x - offsetX, y, 0)
			local toward = CFrame.lookAt(point, origin + v(0, 0, -d))
			actor:PivotTo(toward * CFrame.Angles(0, math.rad(angles[a + 1]), 0))
			actor.Parent = folder
		end
	end
	folder:SetAttribute("Report", game.HttpService:JSONEncode(rowsData))
	folder:SetAttribute("Count", #pending)
	folder:SetAttribute("View", CFrame.lookAt(origin + v(0, 0, -d), origin))
	folder:SetAttribute("Fov", math.deg(math.atan(0.5 * high / d)) * 2)
	folder:SetAttribute("Target", CFrame.new(origin))
	if turntable then
		local bases = {}
		for _, model in folder:GetChildren() do
			if model:IsA("Model") then
				bases[model] = model:GetPivot()
			end
		end
		local key = folder:FindFirstChildWhichIsA("PointLight", true)
		local start = time()
		local renderStep = game:GetService("RunService").RenderStepped
		local connection
		connection = renderStep:Connect(function()
			if not folder.Parent or not workspace:GetAttribute("Turntable272") then
				connection:Disconnect()
				return
			end
			local a = (time() - start) * math.pi / 6
			local pose = CFrame.Angles(0, a - 0.22 * math.sin(2 * a), 0)
			for model, base in bases do
				model:PivotTo(base * pose)
			end
			if key then
				key.Parent.Position = origin + v(4.5 * math.sin(a), 3 + math.cos(a), -7)
			end
		end)
	end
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
if neutral then
	l.Ambient = if closeUp then Color3.fromRGB(175, 175, 175) else Color3.fromRGB(196, 196, 196)
	l.OutdoorAmbient = l.Ambient
	l.EnvironmentDiffuseScale = 0
	l.EnvironmentSpecularScale = 0.04
	l.ExposureCompensation = if closeUp then 0.26 else 0.36
	l.Brightness = 1.04
	l.GlobalShadows = closeUp
end
cam.CameraType = Enum.CameraType.Scriptable
local function show(page)
	local f = workspace:FindFirstChild("Planche" .. page)
	assert(f and f:GetAttribute("Count"), "not ready")
	cam.FieldOfView = f:GetAttribute("Fov")
	cam.CFrame = f:GetAttribute("View")
	cam.Focus = f:GetAttribute("Target")
	game:GetService("RunService").RenderStepped:Wait()
	game:GetService("RunService").RenderStepped:Wait()
	workspace:SetAttribute("Active260", page)
end
local cols, rows = 1, 2
local first = workspace:GetAttribute("From260") or 1
local total = 16
local picks =
	"J730581,J649022,J575693,J710671,J354361,J961937,J1112952,J1063340,J377725,J509390,J156990,J661145,J357119,J290249,J699797,J1335512,J631112,S044-01,S044-09,J383109,S139-09,J501877,J916708,J1135426,J411975,J1193405,J648779,J1390649,J1004725,J315253,J127189,J182893"
if picks then
	ids = string.split(picks, ",")
end
task.spawn(function()
	local ok, err = pcall(function()
		for page = first, total do
			if workspace:GetAttribute("Ticket260") ~= ticket then
				return
			end
			local list = {}
			for j = (page - 1) * cols * rows + 1, math.min(page * cols * rows, #ids) do
				table.insert(list, ids[j])
			end
			render(page, list, cols, rows, (page % 3) * 44)
			if page == first then
				show(page)
				-- Mesh creation can finish before Studio displays the first
				-- skin and fibre maps. Keep the capture harness on this sheet
				-- before starting a second batch of conversions. QA only.
				task.wait(if neutral then 0.8 else 5.3)
				if workspace:GetAttribute("Ticket260") ~= ticket then
					return
				end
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
