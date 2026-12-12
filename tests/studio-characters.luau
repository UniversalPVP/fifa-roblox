-- Run in the Client DataModel of a PLEIN AXE playtest after the character meshes have loaded.
local stadium = workspace:WaitForChild("PleinAxeArena")
local players = stadium:WaitForChild("Footballers"):GetChildren()
assert(#players == 22, "Deux équipes complètes")

local report = {
	players = 0,
	meshParts = 0,
	fabric = 0,
	motors = 0,
	flexions = 0,
	faceBones = 0,
	triangles = 0,
	handwear = 0,
}
local faces, hairstyles = {}, {}
for _, actor in players do
	assert(actor:IsA("Model") and actor.PrimaryPart, actor.Name .. " sans racine")
	assert((actor:GetAttribute("SculptPending") or 0) == 0, actor.Name .. " en chargement")
	faces[actor:GetAttribute("FaceShape")] = true
	hairstyles[actor:GetAttribute("HairStyle")] = true
	local motors, joints = 0, 0
	for _, part in actor:GetDescendants() do
		if part:IsA("MeshPart") then
			assert(part.MeshContent ~= Content.none, part.Name .. " sans maillage local")
			report.triangles += assert(part:GetAttribute("Triangles"), part.Name)
			report.meshParts += 1
			if part:GetAttribute("WovenDetail") then
				assert(
					part.TextureContent ~= Content.none
						and part:GetAttribute("PrintNumber") == actor:GetAttribute("Number")
						and part:GetAttribute("PrintKey") ~= nil,
					part.Name .. " sans texture"
				)
				report.fabric += 1
			end
			if part.Name == "Gant de gardien sculpté" then
				report.handwear += 1
			end
		elseif part:IsA("Motor6D") then
			motors += 1
			assert(part.Part0 and part.Part1, part.Name .. " sans membre")
			local first, second = part.Part0.CFrame * part.C0, part.Part1.CFrame * part.C1
			assert((first.Position - second.Position).Magnitude < 0.15, part.Name .. " désolidarisé")
		elseif part:IsA("Bone") and part.Name ~= "Base" then
			assert(part.Parent.Name == "Base", "Raccord sans os parent")
			if part.Parent.Parent.Name == "Sourcil" then
				report.faceBones += 1
			elseif part.Name == "Ourlet" then
				assert(part.Parent.Parent.Name == "Maillot sculpté", "Ourlet absent du maillot")
				report.hems = (report.hems or 0) + 1
			else
				joints += 1
				assert(actor:FindFirstChild(part:GetAttribute("RelativeLimb")), "Segment manquant")
			end
		end
		assert(part.Name ~= "Volume de secours", actor.Name .. " utilise le volume de secours")
	end
	assert(
		motors == 13 and joints == (if actor:GetAttribute("Keeper") then 11 else 13),
		actor.Name .. " incomplet"
	)
	report.players += 1
	report.motors += motors
	report.flexions += joints
end
assert(report.hems == 22 and report.faceBones == 88 and report.fabric == 22, "Visages ou maillots incomplets")
assert(report.handwear == 4, "Deux gants par gardien")
local function count(keys)
	local result = 0
	for _ in keys do
		result += 1
	end
	return result
end
report.faceShapes, report.hairStyles = count(faces), count(hairstyles)
assert(report.faceShapes >= 4 and report.hairStyles >= 5, "L’effectif manque de variété")
return report
