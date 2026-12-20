-- Local Studio only. Eight actual club kits per sheet, without player labels.
-- Pick270 contains a comma-separated list of IDs, including substitutes.
local S = game.ReplicatedStorage.PleinAxe
local C, M = require(S.Config), require(S.FootballerModel)
local P = require(S.ClubPortraits)
local ids = string.split(workspace:GetAttribute("Pick270"), ",")
local service = game:GetService("RunService")
local cam = workspace.CurrentCamera
local player = game.Players.LocalPlayer
player.PlayerGui.Galerie.Enabled = false
player.PlayerScripts.Galerie.Enabled = false
local selected, actors = {}, {}
for _, id in ids do
	selected[id] = true
end
for _, tid in C.TeamIds do
	for _, list in { C.newTeam("H", tid, 1, "4-3-3"), C.newBench("H", tid, 1) } do
		for _, actor in list do
			local id = P.key(actor.portraitId)
			if id and selected[id] and not actors[id] then
				actors[id] = actor
			end
		end
	end
end
local v = Vector3.new
local world = Instance.new("Folder")
world.Name = "Stage270"
world.Parent = workspace
local function wall(center, size)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CastShadow = true, false, false, false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = Color3.fromRGB(28, 57, 59)
	p.Size, p.Position, p.Parent = size, center, world
	return p
end
wall(v(0, 65, 3), v(16, 8, 0.1))
wall(v(0, 63, -0.75), v(16, 4, 0.03))
local light = game:GetService("Lighting")
light.Brightness = 1.12
light.EnvironmentSpecularScale = 0.12
light.ClockTime = 14
light.ExposureCompensation = 0.23
light.OutdoorAmbient = Color3.fromRGB(165, 169, 178)
for _, lamp in
	{ { -1.5, 68, -5, 0.73, Color3.fromRGB(254, 239, 231) }, { 1.5, 66, 1.15, 1.35, Color3.fromRGB(184, 229, 255) } }
do
	local p = wall(v(lamp[1], lamp[2], lamp[3]), v(0.01, 0.01, 0.01))
	p.Transparency = 1
	local l = Instance.new("PointLight")
	l.Brightness, l.Range, l.Color, l.Parent = lamp[4], 13, lamp[5], p
end
local origin = v(0, 65, -10)
cam.CameraType = Enum.CameraType.Scriptable
cam.CFrame = CFrame.lookAt(origin, v(0, 65, 0))
cam.Focus = CFrame.new(0, 65, 0)
cam.FieldOfView = math.deg(2 * math.atan(1.09 / 10))
task.spawn(function()
	local ok, err = pcall(function()
		for page = 1, math.ceil(#ids / 8) do
			local group = {}
			local folder = Instance.new("Folder")
			folder.Parent = world
			for i = 1, 8 do
				local id = ids[(page - 1) * 8 + i]
				if not id then
					break
				end
				local a = table.clone(assert(actors[id], id))
				a.matchKit = true
				local r = M.new(a)
				assert(r.model:GetAttribute("PortraitKey") == id, id)
				table.insert(group, r)
				task.wait()
			end
			local untilReady = time() + 40
			for i, rig in group do
				local m = rig.model
				repeat
					task.wait()
				until (m:GetAttribute("SculptPending") or 0) == 0 or time() > untilReady
				assert(
					(m:GetAttribute("SculptPending") or 0) == 0 and not m:FindFirstChild("Volume de secours", true),
					m.Name
				)
				-- Outside a match there is no LOD controller. Never draw the wide
				-- mesh over the detailed layers of a close-up.
				rig.head["Visage distant"].Transparency = 1
				rig.head["Coupe distante"].Transparency = 1
				M.prepareDisplay(rig)
				local depth = if i <= 4 then 10 else 8.6
				local x = (1.5 - ((i - 1) % 4)) * 1.09 * depth / 10
				local y = (if i <= 4 then 0.647 else -0.458) * depth / 10
				local pose = CFrame.Angles(0, math.atan(x / depth) + 0.044 * rig.preferredLeg, 0)
				M.stand(rig, pose, 0)
				M.stand(rig, CFrame.new(origin + v(x, y, depth) - rig.head.Position) * pose, 0)
				m.Parent = folder
				for _, name in { "Visage sculpté", "Expression", "Paupières et lèvres", "Coiffure" } do
					local layer = rig.head[name]
					assert(
						layer:IsA("MeshPart") and layer.MeshContent ~= Content.none and layer.Transparency == 0,
						m.Name .. name
					)
				end
			end
			for _ = 1, 6 do
				service.RenderStepped:Wait()
			end
			world:SetAttribute("Page", page)
			repeat
				task.wait()
			until world:GetAttribute("Next") == page or not world.Parent
			folder:Destroy()
		end
	end)
	if not ok then
		world:SetAttribute("Failure", tostring(err))
	end
end)
return "ready"
