-- Studio Client. Start a career fixture after confirming an edited athlete.
local S = game.ReplicatedStorage.PleinAxe
local D = require(S.PlayerDesign)
local squad = workspace.PleinAxeArena.Footballers:GetChildren()
assert(#squad == 22, "Deux équipes attendues")
local target
for _, m in squad do
	if m:GetAttribute("Look_design") then
		assert(not target, "Profil dupliqué")
		target = m
	end
end
assert(target, "Aucun joueur personnalisé")
local style = D.decode(target:GetAttribute("Look_design"))
local body = D.body(style, target:GetAttribute("Look_bodyBuild"))
assert(
	math.abs(body.scale - target:GetAttribute("RigScale")) < 0.00001,
	"La taille appliquée diffère de la fiche"
)
local part = {}
local components = 0
for _, obj in target:GetDescendants() do
	if obj:GetAttribute("PoseIndex") then
		part[obj:GetAttribute("PoseIndex")] = obj
	end
	if obj:IsA("MeshPart") then
		components += 1
	end
end
assert(not target:FindFirstChild("Volume de secours", true) and components >= 15, "Maillage absent")
local function at(i, y)
	return part[i].CFrame * Vector3.new(0, y * body.scale, 0)
end
local peak, contacts, travel = 0, 0, 0
local function measure(p, q)
	peak = math.max(peak, (p - q).Magnitude)
	contacts += 1
end
local prior = part[1].Position
for _ = 1, 120 do
	game:GetService("RunService").RenderStepped:Wait()
	for s = 1, 2 do
		measure(at(s + 1, -0.322 - body.arm), at(s + 10, 0.2755))
		measure(at(s + 3, -0.41 - body.leg), at(s + 6, 0.47))
		measure(at(s + 6, -0.47 + body.leg), part[s + 8].CFrame * (Vector3.new(0, 0.13, 0.14) * body.scale))
	end
	travel += (part[1].Position - prior).Magnitude
	prior = part[1].Position
end
assert(peak < 0.002, "Décalage des pivots en mouvement")
return {
	id = target.Name,
	design = style,
	height = D.cm(style),
	weight = D.kg(style),
	count = #squad,
	frames = 120,
	contacts = contacts,
	meshes = components,
	peak = peak,
	travel = travel,
}
