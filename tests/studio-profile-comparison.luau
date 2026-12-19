-- Client Studio de comparaison. PleinAxe 2.58 à gauche et copie locale des modules 2.59 dans Essai à droite.
local rs, run = game.ReplicatedStorage, game:GetService("RunService")
local gui = game.Players.LocalPlayer.PlayerGui
if workspace:FindFirstChild("Etude") then
	run:UnbindFromRenderStep("EtudePortraits")
	workspace.Etude:Destroy()
end
local scene = Instance.new("Folder")
scene.Parent = workspace
scene.Name = "Etude"
local panel = gui:FindFirstChild("PleinAxe")
if panel then
	panel.Enabled = false
end
local v = Vector3.new
local function scenery(p)
	local a = Instance.new("Part")
	a.Anchored = true
	a.CanCollide = false
	a.CanQuery = false
	a.CastShadow = false
	a.Position = p
	a.Parent = scene
	a.Color = Color3.fromRGB(34, 56, 66)
	return a
end
local wall = scenery(v(0, 200, 2.1))
wall.Size = v(70, 50, 0.2)
wall.Material = Enum.Material.SmoothPlastic
for _, l in
	{
		{ -0.1, 2.1, -3.3, 1.22, Color3.fromRGB(255, 235, 215) },
		{ 0, 1.7, 1.45, 1.82, Color3.fromRGB(164, 224, 255) },
	}
do
	local p = scenery(v(l[1], 204 + l[2], l[3]))
	p.Transparency = 1
	local b = Instance.new("PointLight")
	b.Parent = p
	b.Brightness = l[4]
	b.Color = l[5]
	b.Range = 8
end
local high = scenery(v(0, 209.4, -3.2))
high.Transparency = 1
local fill = Instance.new("PointLight")
fill.Brightness = 1.7
fill.Range = 8
fill.Color = Color3.fromRGB(255, 244, 227)
fill.Parent = high
local label = Instance.new("ScreenGui")
label.Parent = gui
label.IgnoreGuiInset = true
label.DisplayOrder = 100
local cam = workspace.CurrentCamera
label.Name = "Comparaison259"
local floor = scenery(v(0, 203.96, 0))
floor.TopSurface = Enum.SurfaceType.Smooth
floor.Size = v(70, 0.08, 18)
floor.Color = Color3.fromRGB(28, 48, 53)
local last, actors = 0, {}
local versions = {
	rs.PleinAxe,
	rs:WaitForChild("Essai"),
}
local revisions = { "AVANT    /    2.58", "APRÈS    /    2.59" }
local labels, comparisons = {}, {}
for k, str in revisions do
	local l = Instance.new("TextLabel")
	labels[k] = l
	l.Parent = label
	l.Text = str
	l.BackgroundTransparency = 0.24
	l.BackgroundColor3 = Color3.fromRGB(7, 22, 27)
	l.Font = Enum.Font.GothamBold
	l.TextColor3 = if k == 1 then Color3.fromRGB(234, 236, 237) else Color3.fromRGB(125, 255, 194)
	l.Size = UDim2.fromScale(0.14, 0.049)
	l.Position = UDim2.fromScale(if k == 1 then 0.019 else 0.841, 0.92)
	l.TextScaled = true
	local p = Instance.new("UIPadding")
	p.Parent = l
	p.PaddingTop = UDim.new(0.22, 0)
	p.PaddingBottom = p.PaddingTop
end
scene.Destroying:Connect(function()
	label:Destroy()
	for _, pair in actors do
		for _, r in pair do
			r.model:Destroy()
		end
	end
end)
local function pose(dt)
	local idx = scene:GetAttribute("Index") or 1
	local bust = scene:GetAttribute("Bust") or 1
	fill.Enabled = bust >= 3
	floor.Transparency = if bust >= 3 then 0 else 1
	local angle = scene:GetAttribute("Angle") or 0
	local live = scene:GetAttribute("Live")
	local clock = if live then time() else 0
	if not actors[idx] then
		return
	end
	if idx ~= last then
		for i, l in labels do
			l.Text = (comparisons[idx] or revisions)[i]
		end
		if actors[last] then
			for _, r in actors[last] do
				r.model.Parent = nil
			end
		end
		for _, r in actors[idx] do
			r.model.Parent = scene
		end
		last = idx
	end
	local dist = 4.06 * bust
	for k, r in actors[idx] do
		local s = 3 - k * 2
		local x = dist
			* math.tan(math.rad(7.5))
			* (if bust >= 3 then 0.335 else 0.5)
			* cam.ViewportSize.X
			/ cam.ViewportSize.Y
			* s
		local rot = CFrame.Angles(0, angle + math.atan(x / dist) + 0.041 * r.preferredLeg, 0)
		local off = if bust >= 3 then Vector3.zero else rot:VectorToWorldSpace(r.zero)
		r.M.stand(r, CFrame.new(x - off.X, 204 - off.Y, -off.Z) * rot, clock)
		local turn = scene:GetAttribute("Turn") or 0
		local tilt = scene:GetAttribute("Tilt") or 0
		if turn ~= 0 or tilt ~= 0 then
			r.head.CFrame = r.head.CFrame
				* CFrame.new(-r.pivot)
				* CFrame.Angles(tilt, turn, 0)
				* CFrame.new(r.pivot)
			for _, link in r.displayDetails do
				if link.driver == r.head then
					link.part.CFrame = r.head.CFrame * link.offset
				end
			end
			r.K.update(r.model)
		end
		r.F.expression(r.head, scene:GetAttribute("Mood") or "focus")
		r.F.step(r.head, clock, dt, nil, not live)
	end
	cam.FieldOfView = 15
	local target =
		v(0, if bust >= 3 then 206.0 else 204 - 0.025 - (bust - 1) * (if comparisons[idx] then 0.1 else 0.49), 0)
	cam.CFrame = CFrame.lookAt(target + v(0, 0.01, -dist), target)
end
run:BindToRenderStep("EtudePortraits", Enum.RenderPriority.Last.Value + 41, pose)
task.spawn(function()
	for i, rec in
		{
			{ "VES", 5 },
			{ "VES", 1 },
			{ "VES", 8 },
			{ "DET", 11 },
			{ "SUR", 3 },
			{ "ITA", 8 },
			{ "OAX", 15 },
			{ "NAT", 9 },
			{ "WES", 11 },
			{ "RIV", 10 },
			{ "TUR", 1 },
			{ "ADA", 5 },
		}
	do
		local pair = {}
		for _, S in versions do
			local M, F, C = require(S.FootballerModel), require(S.FootballerFace), require(S.Config)
			local tid = rec[1]
			for idx, cl in C.Clubs do
				if cl.code == rec[1] then
					tid = idx
				end
			end
			local actor = if rec[2] <= 11
				then C.newTeam("H", tid, 1, "4-3-3")[rec[2]]
				else C.newBench("H", tid, 1)[rec[2] - 11]
			local r = M.new(actor)
			local deadline = os.clock() + 6
			while (r.model:GetAttribute("SculptPending") or 0) > 0 and os.clock() < deadline do
				task.wait()
			end
			assert(
				(r.model:GetAttribute("SculptPending") or 0) == 0
					and not r.model:FindFirstChild("Volume de secours", true),
				"Portrait " .. i
			)
			for _, key in { "Visage sculpté", "Expression", "Paupières et lèvres", "Coiffure" } do
				local part = r.head:FindFirstChild(key)
				assert(part and part.MeshContent ~= Content.none, key .. " " .. i)
			end
			M.prepareDisplay(r)
			M.stand(r, CFrame.new(0, 200, 0), 0)
			r.zero = r.head.Position - v(0, 200, 0)
			r.M, r.F = M, F
			r.K = require(S.FootballerSkeleton)
			r.pivot = require(S.AthletePose).HeadOffset.Position * r.scale
			table.insert(pair, r)
		end
		actors[i] = pair
		scene:SetAttribute("Count", i)
		task.wait(0.25)
	end
	-- Compare different players from the *same* revision at one scale.
	-- Re-use the exact rigs in the A/B pairs without rebuilding the faces.
	for i, pair in { { 2, 3 }, { 1, 6 }, { 8, 4 }, { 7, 11 }, { 5, 10 }, { 9, 12 } } do
		local left, right = actors[pair[1]][2], actors[pair[2]][2]
		actors[12 + i] = { left, right }
		comparisons[12 + i] = { left.model:GetAttribute("DisplayName"), right.model:GetAttribute("DisplayName") }
	end
end)
return "OK"
