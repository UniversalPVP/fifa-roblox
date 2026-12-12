-- Client Play Solo, once per site after the intro, via Match rapide or Arène libre.
local arena = workspace.PleinAxeArena
local plan = require(game.ReplicatedStorage.PleinAxe.StadiumPlan)
local root = arena.Enceinte
local id = root:GetAttribute("Id")
assert(
	arena.Architecture:GetAttribute("Ready") and not arena.Architecture:GetAttribute("Erreur"),
	"Construction incomplète"
)
local houses, addresses = {}, {}
for _, v in arena.Architecture["Quartier du stade"]:GetChildren() do
	local plot = v:GetAttribute("Parcel")
	if plot then
		assert(not addresses[plot] and v:GetAttribute("Usage"), "Parcelle sans usage ou en double")
		addresses[plot] = true
		local cf = v.CFrame
		local extent = cf.RightVector:Abs() * v.Size.X + cf.ZVector:Abs() * v.Size.Z
		for _, other in houses do
			local delta = (v.Position - other.p):Abs()
			local limit = (other.extent + extent) * 0.5
			assert(delta.X > limit.X or delta.Z > limit.Z, "Bâtiments superposés")
		end
		table.insert(houses, { extent = extent, p = v.Position })
	end
end
assert(#houses == 20, "Quartier incomplet")
local visible = 0
for _, v in arena.Stade.Projecteurs:GetDescendants() do
	if
		v:IsA("BasePart")
		and v.Transparency < 1
		and v.Parent.Name == "Pylône d’angle"
		and v.LocalTransparencyModifier < 1
	then
		visible += 1
	end
end
local open = id == 1 or id == 5
assert((visible > 0) == open, "Pylônes dans les places assises ou manquants")
local access = {}
local gates = 0
local count, turns, roof = 0, 0, 0
for _, v in root:GetDescendants() do
	if v:IsA("MeshPart") then
		assert(not v.CanCollide and not v.CanTouch and not v.CanQuery, "Maillage de décor physique")
		if v.Name == "Toiture" then
			roof += 1
		end
		if string.find(v.Name, "Gradins en éventail", 1, true) then
			local j = v:GetAttribute("Corner")
			assert(j and not access[j] and v:GetAttribute("Access") == plan.access(j), "Mauvais accès de virage")
			access[j] = true
			turns += 1
		end
		if v.Name == "Portail de service" then
			gates += 1
		end
		count += 1
	end
end
if open then
	assert(gates == 4, "Portail manquant")
	assert(root:FindFirstChild(if id == 1 then "Galerie de presse" else "Galerie des Rives"))
	assert(roof == (if id == 1 then 5 else 0), "Couverture du site ouvert")
else
	assert(turns == 4 and roof == 68, "Enceinte interrompue")
	local connections = { { 4, 3 }, { 3, 1 }, { 1, 2 }, { 2, 4 } }
	for i, cf in plan.corners do
		local a, b = plan.stands[connections[i][1]], plan.stands[connections[i][2]]
		for row = 1, plan.cornerRows(id, i) do
			local y, z = plan.row(row)
			local left = a.frame * Vector3.new(a.length / 2, y, z)
			local right = b.frame * Vector3.new(-b.length / 2, y, z)
			assert((cf * plan.arc(0, y, z) - left).Magnitude < 0.001, "Joint de début de virage")
			assert((cf * plan.arc(1, y, z) - right).Magnitude < 0.001, "Joint de fin de virage")
		end
	end
end
return {
	houses = #houses,
	gates = gates,
	site = id,
	meshes = count,
	turns = turns,
	roof = roof,
	towerParts = visible,
}
