local Identity = require(script.Parent.VenueIdentity)
local snapshot
local Shared = game:GetService("ReplicatedStorage").PleinAxe
local f = require(Shared.Constants).Field
local Mesh = require(script.Parent.VenueMesh)
local Grandstand = require(script.Parent.Grandstand)
local District = require(script.Parent.StadiumDistrict)
local V, C, R = Vector3.new, CFrame.new, Color3.fromRGB
local StadiumScenery = {}
local Weave = require(script.Parent.GoalWeave)
local Fabric = require(script.Parent.PitchFabric)
local function kit(g)
	for j = -4, 4 do
		local seat = C(j * 1.78, 0, 0)
		local fabric = R(37, 54, 60)
		local rim = R(139, 152, 145)
		g:box(seat * C(0, 0.62, 0), 0.9, 1.15, 0.85, rim)
		g:loft(seat, 8, { { 0.97, 0.78, 0.85, fabric }, { 1.31, 0.84, 0.83, fabric } })
		g:loft(seat * C(0, 0, 0.53), 8, {
			{ 1.11, 0.76, 0.35, fabric },
			{ 2.5, 0.87, 0.36, fabric, 0.17 },
			{ 2.83, 0.56, 0.27, rim, 0.24 },
			{
				3.29,
				0.55,
				0.29,
				fabric,
				0.27,
			},
		})
		for _, i in { -1, 1 } do
			g:box(seat * C(i * 0.71, 1.5, -0.06), 0.14, 0.36, 1.24, rim)
		end
	end
end
local function fixtures(arena, scenery)
	for _, goal in arena:WaitForChild("Cages"):GetChildren() do
		local side = if goal.Name == "Ouest" then -1 else 1
		Weave.mount(goal, side)
		for _, p in goal:GetChildren() do
			if p.Name == "Filet de secours" then
				p:Destroy()
			end
		end
	end
	Fabric.install(arena)
	local seats = Mesh:bake("Fauteuils du banc", kit)
	for _, side in { -1, 1 } do
		Mesh.put(seats, scenery, C(side * 20.85, 0, -80.2) * CFrame.Angles(0, math.pi, 0))
	end
end

local Lighting = game:GetService("Lighting")
local Venues = require(Shared.Venues)
local Bowl = require(script.Parent.StadiumBowl)
local Inset = require(script.Parent.StadiumInset)
local wanted, active, playing, building, architecture = 2, nil, nil, false, nil
local function report(message)
	warn("Enceinte", message)
	architecture:SetAttribute("Erreur", tostring(message))
end
-- Only the canopy on the camera side can cut into the high broadcast shot.
-- Build this list once per venue, never traverse the crowd on a render step.
-- The menu campus is staged in the same world, beyond the stadium.
-- Keep the distant scenery out of that set even when a build finishes in the menu.
local horizon = {}
local function showDistance(visible)
	for _, item in horizon do
		item.LocalTransparencyModifier = if visible then 0 else 1
	end
end
local roofs = {}
local exteriorCasters = {}
local streetShadows = true
local roofNames = { Toiture = true, Suspension = true }
local function indexRoof(root)
	roofs = {}
	table.clear(horizon)
	table.clear(exteriorCasters)
	streetShadows = true
	local district = architecture:FindFirstChild("Quartier du stade")
	for _, v in (if district then district:GetChildren() else {}) do
		if v:IsA("BasePart") and (v.CastShadow or v:GetAttribute("StreetShadow")) then
			v:SetAttribute("StreetShadow", true)
			v.CastShadow = true
			table.insert(exteriorCasters, v)
		end
		if v.Name == "Collines" or v.Name == "Lisière" then
			table.insert(horizon, v)
		end
	end
	for _, v in root:GetDescendants() do
		if v.Name == "Horizon urbain" or v.Name == "Baies lointaines" then
			table.insert(horizon, v)
		elseif v:IsA("BasePart") and roofNames[v.Name] then
			local p = v.Position
			local side = if math.abs(p.X) / 125 > math.abs(p.Z) / 86
				then (if p.X > 0 then 1 else 2)
				elseif p.Z > 0 then 3
				else 4
			roofs[side] = roofs[side] or { parts = {}, hidden = false }
			table.insert(roofs[side].parts, v)
		end
	end
end
function StadiumScenery.update(cam)
	if not cam or not playing then
		return
	end
	local p, target = cam.CFrame.Position, cam.Focus.Position
	-- The street and the forecourt must show a complete roof, even at TV elevation.
	local pitchView = math.abs(target.X) <= f.HalfLength + 7 and math.abs(target.Z) <= f.HalfWidth + 8
	-- Facades beyond the outer road cannot cast onto the pitch. Preserve
	-- them in the skyline and restore all shadows approaching the stands.
	local showStreet = not pitchView or math.abs(p.X) > 128 or math.abs(p.Z) > 108 or p.Y > 110
	if showStreet ~= streetShadows then
		streetShadows = showStreet
		for _, part in exteriorCasters do
			part.CastShadow = showStreet
		end
	end
	for i, list in roofs do
		local d = if i == 1 then p.X elseif i == 2 then -p.X elseif i == 3 then p.Z else -p.Z
		local nearSide = d > (if i < 3 then 112 else 73)
		local hidden = pitchView and p.Y > 22 and p.Y < 117 and nearSide
		if list.hidden ~= hidden then
			list.hidden = hidden
			for _, part in list.parts do
				part.LocalTransparencyModifier = if hidden then 1 else 0
				local label = part:FindFirstChildOfClass("SurfaceGui")
				if label then
					label.Enabled = not hidden
				end
			end
		end
	end
end
local function floodlight(root, id)
	if id < 3 then
		return
	end
	-- Smooth indirect spill between the four existing spot banks. No shadow maps.
	for _, x in { -78, -39, 0, 39, 78 } do
		for _, z in { -46, 0, 46 } do
			local p = Instance.new("Part")
			p.Name = "Lumière diffuse"
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
			p.Size, p.Position, p.Transparency = Vector3.one, V(x, 33, z), 1
			local light = Instance.new("PointLight")
			light.Range, light.Brightness = 60, if id == 5 then 0.76 else 0.91
			light.Color = if id == 3 then R(255, 244, 227) else R(239, 247, 255)
			light.Parent = p
			p.Parent = root
		end
	end
end
-- The four field emitters still light the pitch. Enclosed grounds carry
-- their visible projectors on the inner ring instead of freestanding towers.
local function setTowers(arena, id)
	local stadium = arena:FindFirstChild("Stade")
	local towers = stadium and stadium:FindFirstChild("Projecteurs")
	if not towers then
		return
	end
	for _, part in towers:GetDescendants() do
		if part:IsA("BasePart") and part.Parent.Name == "Pylône d’angle" then
			part.LocalTransparencyModifier = if id == 1 or id == 5 then 0 else 1
		end
	end
end
local function applyCut(arena, id)
	local replaced = id == 3 or id == 4 or id == 5
	for _, part in arena.Pelouse:GetChildren() do
		if part.Name == "Bande de tonte" or part.Name == "Raccord de tonte" then
			part.LocalTransparencyModifier = if replaced then 1 else 0
		end
	end
end
local function assemble()
	if building or not architecture or active and active:GetAttribute("Id") == wanted then
		return
	end
	building = true
	architecture:SetAttribute("Ready", false)
	architecture:SetAttribute("Erreur", nil)
	task.defer(function()
		while true do
			local id = wanted
			local root = Instance.new("Folder")
			root.Name = "Enceinte"
			root:SetAttribute("Id", id)
			root:SetAttribute("Lieu", Venues.list[id].title)
			local ok, err = pcall(function()
				Bowl.build(root, id)
				floodlight(root, id)
				if id == wanted then
					Grandstand.build(root, root, id)
				end
			end)
			if not ok then
				report(err)
			end
			if wanted == id then
				local previous = active
				if previous then
					previous.Parent = nil
				end
				active = root
				indexRoof(root)
				showDistance(playing ~= nil)
				applyCut(architecture.Parent, if ok then id else 2)
				Identity.refresh(root, snapshot)
				setTowers(architecture.Parent, id)
				root.Parent = architecture.Parent
				architecture:SetAttribute("Ready", ok)
				if ok then
					local success, e = pcall(Inset.prepare, id)
					if not success then
						report(e)
					end
				end
				if previous then
					task.defer(function()
						previous:Destroy()
					end)
				end
				if id ~= wanted then
					continue
				end
				break
			end
			root:Destroy()
		end
		building = false
	end)
end
function StadiumScenery.select(id, state)
	snapshot = state
	if id and active then
		Identity.refresh(active, state)
	end
	if playing == id then
		return
	end
	playing = id
	showDistance(id ~= nil)
	if not id then
		return
	end
	local def = Venues.list[id]
	wanted = id
	local night = id == 4 or id == 5
	Lighting.ClockTime = def.time
	Lighting.Brightness = def.brightness
	Lighting.ExposureCompensation = def.exposure
	Lighting.Ambient = if night then R(157, 171, 184) else R(133, 139, 151)
	Lighting.OutdoorAmbient = if night then R(168, 181, 196) else R(164, 170, 179)
	local grade = Lighting:FindFirstChild("PleinAxeGrade")
	if grade then
		grade.TintColor = if id == 3
			then R(255, 244, 227)
			elseif id == 1 then R(234, 244, 255)
			else R(248, 252, 255)
	end
	assemble()
end
function StadiumScenery.start(initial)
	wanted = initial or wanted
	task.defer(function()
		local arena = workspace:WaitForChild("PleinAxeArena")
		local scenery = Instance.new("Folder")
		scenery.Name = "Architecture"
		scenery.Parent = arena
		for _, job in { fixtures, District.build } do
			local ok, message = pcall(job, arena, scenery)
			if not ok then
				warn("Quartier", message)
				scenery:SetAttribute("Erreur", tostring(message))
			end
		end
		architecture = scenery
		assemble()
	end)
end
return StadiumScenery
