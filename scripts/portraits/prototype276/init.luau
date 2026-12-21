-- AXE-01. Isolated test bench. Only the local client sees these meshes.
local assets = game:GetService("AssetService")
local encoding = game:GetService("EncodingService")
local run = game:GetService("RunService")
local stats = game:GetService("Stats")
local lab = { ready = false, on = false, index = 0, counts = {}, images = {}, players = {} }
local templates = {}
local function decode(name)
	return encoding:Base64Decode(buffer.fromstring(require(script.Data[name])))
end

local function material(w, h, rgb, rough, relief)
	local function map(data)
		local size = Vector2.new(w, h)
		local im = assert(assets:CreateEditableImage({ Size = size }), "Budget image épuisé")
		im:WritePixelsBuffer(Vector2.zero, size, data)
		table.insert(lab.images, im)
		return Content.fromObject(im)
	end
	local m = assets:CreateSurfaceAppearanceAsync({
		ColorMap = map(rgb),
		RoughnessMap = map(rough),
		NormalMap = map(relief),
	})
	m.AlphaMode = Enum.AlphaMode.Overlay
	return m
end

local function rgba(r, g, b)
	return 0xff000000
		+ math.round(math.clamp(r, 0, 255))
		+ 256 * math.round(math.clamp(g, 0, 255))
		+ 65536 * math.round(math.clamp(b, 0, 255))
end
local function skin()
	local w, h = 512, 1024
	local n = w * h * 4
	local rgb, rough, relief = buffer.create(n), buffer.create(n), buffer.create(n)
	local rng = Random.new(2459)
	for j = 1, 16 do
		local b = decode(string.format("Tex%02d", j))
		for i = 0, 32767 do
			local p = i * 3
			local k = ((j - 1) * 32768 + i) * 4
			local v = buffer.readu8(b, p + 1)
			local pore = rng:NextNumber(-2, 2)
			buffer.writeu32(rgb, k, rgba(buffer.readu8(b, p) + pore, v + pore, buffer.readu8(b, p + 2) + pore))
			local r = 202 - 0.10 * v + 4 * pore
			buffer.writeu32(rough, k, rgba(r, r, r))
		end
		task.wait()
	end
	for i = 0, h - 1 do
		local offset = w * 4
		for x = 0, w - 1 do
			local k = (i * w + x) * 4
			local dx = buffer.readu8(rgb, math.max(0, k - 4) + 1) - buffer.readu8(rgb, math.min(n - 4, k + 4) + 1)
			local dy = buffer.readu8(rgb, math.min(n - 4, k + offset) + 1)
				- buffer.readu8(rgb, math.max(0, k - offset) + 1)
			buffer.writeu32(relief, k, rgba(128 + dx * 0.84, 128 + dy * 0.84, 255))
		end
		if i % 64 == 0 then
			task.wait()
		end
	end
	return material(w, h, rgb, rough, relief)
end

local function strands()
	local n = 128 * 128 * 4
	local rgb, rough, relief = buffer.create(n), buffer.create(n), buffer.create(n)
	for y = 0, 127 do
		for x = 0, 127 do
			local k = (x + y * 128) * 4
			local a = y + 1.5 * math.sin(x * 0.049 + y * 0.024)
			local wave = math.sin(1.7 * a) + math.noise(0.031 * x, a * 0.53) * 1.5
			local c = 39 + 15 * wave
			buffer.writeu32(rgb, k, rgba(c, c * 0.69, c * 0.54) - 0xad000000)
			local r = 167 - 15 * wave
			buffer.writeu32(rough, k, rgba(r, r, r))
			buffer.writeu32(relief, k, rgba(128, 128 + 16 * math.cos(1.7 * a), 253))
		end
	end
	return material(128, 128, rgb, rough, relief)
end

local function mesh(name, mat)
	local b = decode(name)
	local nv, nt = buffer.readu16(b, 0), buffer.readu16(b, 2)
	assert(buffer.len(b) == 4 + 19 * nv + 6 * nt, "Maillage tronqué")
	local edit = assert(assets:CreateEditableMesh(), "Budget maillage épuisé")
	local p, n, v, norm, uv, col = {}, {}, {}, {}, {}, {}
	local lo, hi = Vector3.one * 10, -Vector3.one * 10
	local function xyz(j)
		return Vector3.new(-buffer.readi16(b, j), buffer.readi16(b, j + 2), -buffer.readi16(b, j + 4)) / 16000
	end
	for i = 1, nv do
		local j = 4 + 19 * (i - 1)
		p[i] = (xyz(j) + Vector3.new(0, 0.03, 0.02)) * 0.224
		n[i] = xyz(j + 6)
		lo = lo:Min(p[i])
		hi = hi:Max(p[i])
		norm[i] = edit:AddNormal(n[i])
		uv[i] = edit:AddUV(Vector2.new(buffer.readu16(b, j + 12), buffer.readu16(b, j + 14)) / 65535)
		col[i] = edit:AddColor(
			Color3.fromRGB(buffer.readu8(b, j + 16), buffer.readu8(b, j + 17), buffer.readu8(b, j + 18)),
			1
		)
	end
	local center = (lo + hi) * 0.5
	for i = 1, nv do
		v[i] = edit:AddVertex(p[i] - center)
	end
	for i = 0, nt - 1 do
		local j = 4 + 19 * nv + 6 * i
		local a, d, c = buffer.readu16(b, j) + 1, buffer.readu16(b, j + 2) + 1, buffer.readu16(b, j + 4) + 1
		if (p[d] - p[a]):Cross(p[c] - p[a]):Dot(n[a] + n[d] + n[c]) < 0 then
			d, c = c, d
		end
		local f = edit:AddTriangle(v[a], v[d], v[c])
		edit:SetFaceNormals(f, { norm[a], norm[d], norm[c] })
		edit:SetFaceUVs(f, { uv[a], uv[d], uv[c] })
		edit:SetFaceColors(f, { col[a], col[d], col[c] })
		if i % 1100 == 0 then
			task.wait()
		end
	end
	lab.counts[name] = #edit:GetFaces()
	assert(lab.counts[name] == nt, "Triangulation incohérente")
	local ok, content = assets:CreateDataModelContentAsync(Content.fromObject(edit))
	assert(ok == Enum.CreateContentResult.Success, tostring(ok))
	local part = assets:CreateMeshPartAsync(
		content,
		{ CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise }
	)
	edit:Destroy()
	part.Name = name
	part:SetAttribute("Triangles", nt)
	part.Anchored = true
	part.CanQuery = false
	part.CanTouch = false
	part.CanCollide = false
	part.Color = Color3.new(1, 1, 1)
	if mat then
		mat:Clone().Parent = part
	end
	return { part = part, center = center }
end
function lab.prepare()
	if templates[0] then
		return
	end
	local s, h = skin(), strands()
	for i = 2, 0, -1 do
		templates[i] = { mesh("Skin" .. i, s), mesh("Hair" .. i, h), mesh("Details" .. i, nil) }
	end
end

local function switch(person, lod)
	if person.lod == lod then
		return
	end
	if person.active then
		for _, item in person.active do
			item.part.Parent = nil
		end
	end
	person.lod = lod
	if lod == nil then
		person.active = nil
		return
	end
	if not person.cache[lod] then
		local layer = {}
		for _, base in templates[lod] do
			local part = base.part:Clone()
			part.Size *= person.scale
			table.insert(layer, { part = part, offset = CFrame.new(base.center * person.scale) })
		end
		person.cache[lod] = layer
	end
	person.active = person.cache[lod]
	for _, item in person.active do
		item.part.Parent = lab.folder
	end
end
local angles = { 0, 38, 90, 180, -45 }
-- MatchKits reads the camera at Last+15. Leave the live portrait layers
-- to their owner, even on a frame where a replay changes the camera.
local function render()
	if not lab.ready then
		return
	end
	local cam = workspace.CurrentCamera
	if lab.index ~= 0 then
		local head = lab.subject.head
		local cf = head.CFrame
		local target = cf * CFrame.new(0, -0.038 * lab.subject.scale, 0)
		local pos = target
			* CFrame.Angles(0, math.rad(angles[lab.index]), 0)
			* CFrame.new(0, 0.01, -1.72 * lab.subject.scale)
		cam.FieldOfView = 25
		cam.CFrame = CFrame.lookAt(pos.Position, target.Position, cf.UpVector)
		cam.Focus = target
	end
end
local moving, poses = {}, {}
local function placeHeads()
	if not lab.ready then
		return
	end
	local cam = workspace.CurrentCamera
	if not lab.on then
		return
	end
	local ref = cam.ViewportSize.Y * 0.265 / math.tan(math.rad(cam.FieldOfView * 0.5))
	for _, p in lab.players do
		if not p.head:IsDescendantOf(lab.squad) or p.jersey.LocalTransparencyModifier == 1 then
			switch(p, nil)
			continue
		end
		local cf = p.head.CFrame
		local pixels = ref * p.scale / math.max(0.01, (cf.Position - cam.CFrame.Position).Magnitude)
		local level = if pixels > (if p.lod == 0 then 108 else 128)
			then 0
			elseif pixels > (if p.lod == 1 then 37 else 46) then 1
			else 2
		switch(p, lab.force or level)
		for _, item in p.active do
			local i = #moving + 1
			moving[i] = item.part
			poses[i] = cf * item.offset
		end
	end
	if #moving > 0 then
		workspace:BulkMoveTo(moving, poses, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(moving)
		table.clear(poses)
	end
end
function lab.attach()
	if lab.ready then
		return
	end
	lab.prepare()
	local squad = workspace.PleinAxeArena.Footballers
	local actors = squad:GetChildren()
	assert(#actors == 22, "Match à onze requis")
	table.sort(actors, function(a, b)
		return a.Name < b.Name
	end)
	lab.squad = squad
	lab.folder = Instance.new("Folder")
	lab.folder.Name = "AXE-01"
	lab.folder.Parent = workspace
	for _, actor in actors do
		local head = actor["Tête"]
		local p = { head = head, cache = {}, old = {}, scale = head.Size.Y / (0.638 * 0.83) }
		p.jersey = actor:FindFirstChild("Maillot sculpté") or head
		for _, part in actor:GetDescendants() do
			if
				part:IsA("BasePart")
				and (
					part:IsDescendantOf(head)
					or part:GetAttribute("PortraitLayer")
					or part:GetAttribute("BroadcastLayer")
					or part.Name == "Cou sculpté"
				)
			then
				p.old[part] = part.LocalTransparencyModifier
			end
		end
		table.insert(lab.players, p)
	end
	lab.subject = lab.players[8]
	lab.ready = true
	run:BindToRenderStep("PortraitCamera", Enum.RenderPriority.Last.Value + 14, render)
	run:BindToRenderStep("PortraitLab", Enum.RenderPriority.Last.Value + 20, placeHeads)
end
function lab.enable(on)
	assert(lab.ready, "Attendre le chargement des effectifs")
	if on and not lab.on then
		for _, p in lab.players do
			if p.jersey.LocalTransparencyModifier == 1 then
				return
			end
		end
	end
	lab.on = on
	for _, p in lab.players do
		for part, t in p.old do
			part.LocalTransparencyModifier = if on then 1 else t
		end
		if not on then
			switch(p, nil)
		end
	end
	render()
end
function lab.view(index, player)
	assert(index >= 0 and index <= #angles, "Vue inconnue")
	if player then
		lab.subject = assert(lab.players[player], "Joueur absent")
	end
	if lab.index == 0 and index ~= 0 then
		lab.fov = workspace.CurrentCamera.FieldOfView
		lab.guis = {}
		local playerGui = game:GetService("Players").LocalPlayer.PlayerGui
		for _, name in { "PleinAxe", "RepèresJoueurs" } do
			local gui = playerGui:FindFirstChild(name)
			if gui then
				lab.guis[gui] = gui.Enabled
				gui.Enabled = false
			end
		end
	end
	if lab.index ~= 0 and index == 0 then
		workspace.CurrentCamera.FieldOfView = lab.fov
		for gui, state in lab.guis do
			gui.Enabled = state
		end
		lab.guis = nil
	end
	lab.index = index
	render()
end
function lab.detach()
	run:UnbindFromRenderStep("PortraitCamera")
	run:UnbindFromRenderStep("PortraitLab")
	lab.view(0)
	lab.enable(false)
	lab.folder:Destroy()
	for _, p in lab.players do
		for _, layer in p.cache do
			for _, item in layer do
				item.part:Destroy()
			end
		end
	end
	lab.players = {}
	lab.ready = false
	lab.subject = nil
	lab.squad = nil
end
function lab.measure(seconds)
	local frames = {}
	local elapsed = 0
	local data = {
		actors = #workspace.PleinAxeArena.Footballers:GetChildren(),
		memBefore = stats:GetTotalMemoryUsageMb(),
		proto = lab.on,
	}
	assert(data.actors == 22, "Match à onze requis")
	repeat
		local dt = run.RenderStepped:Wait()
		elapsed += dt
		table.insert(frames, dt * 1000)
	until elapsed >= seconds
	table.sort(frames)
	data.frames = #frames
	data.duration = elapsed
	data.fps = #frames / elapsed
	data.p50 = frames[math.ceil(#frames * 0.5)]
	data.p95 = frames[math.ceil(#frames * 0.95)]
	data.p99 = frames[math.ceil(#frames * 0.99)]
	data.max = frames[#frames]
	data.mem = stats:GetTotalMemoryUsageMb()
	data.mesh = stats:GetMemoryUsageMbForTag(Enum.DeveloperMemoryTag.GraphicsMeshParts)
	data.tex = stats:GetMemoryUsageMbForTag(Enum.DeveloperMemoryTag.GraphicsTexture)
	data.levels = { 0, 0, 0 }
	local folder = workspace:FindFirstChild("AXE-01")
	if folder then
		data.proto = #folder:GetChildren() > 0
		for _, part in folder:GetChildren() do
			if part.Name:sub(1, 4) == "Skin" then
				local level = tonumber(part.Name:sub(-1)) + 1
				data.levels[level] += 1
			end
		end
	end
	return game:GetService("HttpService"):JSONEncode(data)
end
return lab
