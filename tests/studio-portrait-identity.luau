-- Client. Run on a local game build. Compare both geometry and round-trip data.
local shared = game.ReplicatedStorage.PleinAxe
local Studio = require(game.Players.LocalPlayer.PlayerScripts.PleinAxeClient.PlayerStudio)
local Design = require(shared.PlayerDesign)
local I = require(shared.PlayerIdentity)
local M = require(shared.FootballerModel)
local Config = require(shared.Config)
local Portraits = require(shared.ClubPortraits)
local p = I.defaults()
p.name = "Malo Arven"
p.hairStyle = 120
p.design = Design.encode(Design.defaults())
p.equipment = "11111"
local original = table.clone(p)
local ui = {
	draft = p,
	active = true,
	canAct = function()
		return true
	end,
	renderPreview = function() end,
}
local s = setmetatable({
	open = true,
	ui = ui,
	gear = require(shared.PlayerEquipment).decode(p.equipment),
	values = Design.decode(p.design),
	panel = {},
	undo = {},
	redo = {},
	refresh = function() end,
	releasePointer = function() end,
}, Studio)
s.previous = s:snapshot()
s.initial = s.previous
local function move(tab, row, amount)
	s.group = tab
	s:change(row, amount)
end
move(3, 1, 5)
move(4, 1, -3)
move(8, 1, 4)
local oldShape = ui.draft.design
move(10, 1, 8)
local target = ui.draft.design
assert(target ~= oldShape, "Effet de la coupe")
s:restore(true)
assert(
	ui.draft.design == oldShape and s.values.jaw == 8 and s.values.shoulder == 15 and s.values.bridge == 16,
	"Annulation isolée"
)
s:restore(false)
assert(ui.draft.design == target and s.values.hairLift == 19, "Rétablissement")
s:zone()
assert(ui.draft.design == oldShape, "Zone seule")
s:restore(true)
assert(ui.draft.design == target, "Annulation de la zone")
s.detail = true
move(2, 1, 5)
local eyes = ui.draft.design
move(4, 5, -4)
local sculpted = ui.draft.design
assert(sculpted:sub(1, 1) == "4" and s.values.bow == 7 and s.values.orbit == 16, "Superposition des réglages")
s:zone()
assert(ui.draft.design == eyes, "Réinitialiser la bouche a modifié les yeux")
s:restore(true)
assert(ui.draft.design == sculpted, "Rétablissement du relief")
target = sculpted
local draft = assert(I.validate(ui.draft), "Identité valide")
local team = Config.newTeam("H", 1, 1, "4-3-3")
local actor = Config.customizeCareerPlayer(team, Config.newBench("H", 1, 1), I.actor(draft))
assert(actor.design == target and not actor.portraitId and actor.hairStyle == 120, "Joueur de carrière")
local second = I.actor(original)
local function build(a)
	local r = M.new(a)
	M.prepareDisplay(r)
	r.model.Parent = workspace
	M.stand(r, CFrame.new(0, 200, 0), 0)
	local start = os.clock()
	repeat
		task.wait()
	until (r.model:GetAttribute("SculptPending") or 0) == 0 or os.clock() - start > 8
	assert((r.model:GetAttribute("SculptPending") or 0) == 0, "Chargement des maillages")
	return r
end
local before = build(second)
local a = before.head.Coiffure.Size
local edited = build(actor)
local b = edited.head.Coiffure.Size
assert(b.Y > a.Y and before.head.Coiffure.Size == a, "Hauteur ou isolation")
local preview = build(I.actor(draft))
assert((preview.head.Coiffure.Size - b).Magnitude < 0.0001, "Concordance des coiffures")
local total, hidden = 0, 0
for _, r in { before, edited, preview } do
	for _, part in r.model:GetDescendants() do
		if part:IsA("BasePart") then
			assert(not part.CanCollide, "Collision sur le modèle visuel")
		end
	end
	r.model:Destroy()
end
for n = 1, #Config.Clubs do
	for _, group in { Config.newTeam("H", n, 1, "4-3-3"), Config.newBench("H", n, 1) } do
		for _, who in group do
			total += 1
			local look = Portraits.get(who.portraitId)
			if not look then
				hidden += 1
				continue
			end
			assert(look.uid == Portraits.key(n * 100 + who.index), "Liaison de la fiche")
			assert(look.morph.height >= 1 and look.morph.height <= 21, "Plage de taille")
		end
	end
end
assert(total == 3744 and hidden == 309, "Couverture des effectifs")
return {
	slots = total,
	generic = hidden,
	undo = true,
	redo = true,
	zone = true,
	hair1 = a.Y,
	hair2 = b.Y,
	isolated = true,
	appearance = true,
}
