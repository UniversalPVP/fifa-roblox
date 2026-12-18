-- Client. Build the actual lineup, without a preview override or reference shirt numbers.
local S = game.ReplicatedStorage.PleinAxe
local C, F = require(S.Config), require(S.FootballerModel)
local out = {}
for i, id in { "J1390649", "J342229", "S137-07", "J418560" } do
	local club = ({ "ENC", "ENC", "POR", "WES" })[i]
	local tid
	for idx, cl in C.Clubs do
		if cl.code == club then
			tid = idx
		end
	end
	assert(tid, "Équipe manquante")
	local actor = C.newTeam("H", tid, 1, "4-3-3")[({ 11, 10, 9, 10 })[i]]
	actor.matchKit = true
	local r = F.new(actor)
	local model = r.model
	local start = os.clock()
	repeat
		task.wait()
	until (model:GetAttribute("SculptPending") or 0) == 0 or os.clock() - start > 4
	local uid = model:GetAttribute("PortraitKey")
	table.insert(out, {
		player = actor.name,
		slot = actor.index,
		number = actor.number,
		club = club,
		key = uid or "no",
		cut = model:GetAttribute("HairStyle"),
		match = uid == id,
		loaded = not model:FindFirstChild("Volume de secours", true),
	})
	model:Destroy()
	assert(out[i].match and out[i].loaded and out[i].cut == ({ 99, 57, 34, 106 })[i], id)
end
return out
