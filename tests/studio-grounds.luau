-- Client Play Solo. Run after entering each site through the menu.
local arena = workspace.PleinAxeArena
local venue = arena.Enceinte
local id = venue:GetAttribute("Id")
local field = require(game.ReplicatedStorage.PleinAxe.Constants).Field
local counts, score, area = {}, nil, 0
local overhead = 0
local function count(name)
	return counts[name] or 0
end
for _, child in venue:GetDescendants() do
	counts[child.Name] = count(child.Name) + 1
	if child.Name == "Suspension" and child:IsA("MeshPart") then
		overhead += 1
	end
	if child:IsA("BasePart") then
		assert(
			child.Anchored and not child.CanCollide and not child.CanTouch and not child.CanQuery,
			child:GetFullName()
		)
	end
	if child.Name == "Tableau des buts" then
		assert(child.Text:match("%d+  –  %d+") and (not score or score == child.Text), "Panneaux incohérents")
		score = child.Text
	elseif child.Name == "Coupe" then
		assert(math.abs(child.Position.Y + child.Size.Y / 2) < 0.001, "Hauteur de pelouse")
		area += child.Size.X * child.Size.Z
	elseif child.Name == "Horizon urbain" then
		assert(child.LocalTransparencyModifier == 0, "Silhouette cachée")
	end
end
local perimeter = arena.Architecture["Quartier du stade"]
assert(perimeter.Collines.LocalTransparencyModifier == 0, "Relief absent")
local old = 0
for _, blade in arena.Pelouse:GetChildren() do
	if blade.Name == "Bande de tonte" or blade.Name == "Raccord de tonte" then
		assert(blade.LocalTransparencyModifier == (if id < 3 then 0 else 1), "Double surface")
		old += 1
	end
end
assert(
	old > 0 and math.abs(area - (if id < 3 then 0 else field.HalfLength * field.HalfWidth * 4)) < 0.01,
	"Surface de tonte"
)
assert(count("Polycarbonate cintré") == 2 and count("Arceaux et bidons") == 2, "Abri incomplet")
assert(count("Tableau des buts") == ({ 1, 1, 2, 2, 0 })[id], "Nombre de panneaux")
assert(count("Buvette des Saules") == (if id == 1 then 1 else 0), "Pavillon")
assert(count("Cabine de presse") == (if id == 2 then 5 else 0), "Presse")
assert(overhead == (if id == 4 then 4 elseif id == 3 then 2 else 0), "Charpente")
assert(count("Voile des supporters") == (if id == 4 then 2 else 0), "Tifo")
assert(count("Mât des annexes") == (if id == 5 then 4 else 0), "Éclairage")
if id == 5 then
	assert(
		count("SpotLight") >= 4 and count("Chariot à ballons") == 2 and not venue:FindFirstChild("Spectators"),
		"Centre incomplet"
	)
else
	assert(venue.Spectators:GetAttribute("Supporters") > 0, "Public absent")
end
return {
	site = id,
	signs = count("Tableau des buts"),
	score = score,
	grass = area,
	skyline = count("Horizon urbain"),
	shelters = count("Polycarbonate cintré"),
}
