-- Studio Client. Exercise both profile formats, shared templates and the actual club roster.
local S = game.ReplicatedStorage.PleinAxe
local E, I = require(S.PlayerEquipment), require(S.PlayerIdentity)
local F, D, C = require(S.FootballerModel), require(S.PlayerDesign), require(S.Config)
local draft = I.defaults(1)
draft.name = "Noé Lavène"
draft.design = D.encode(D.defaults())
local count = 0
for fit = 1, 3 do
	for collar = 1, 4 do
		for sleeve = 1, 3 do
			for shorts = 1, 3 do
				for socks = 1, 3 do
					local gear = E.decode("53425")
					gear.fit, gear.collar, gear.sleeve, gear.shorts, gear.socks =
						fit, collar, sleeve, shorts, socks
					draft.equipment = E.encode(gear)
					local clean = assert(I.validate(draft))
					local received = assert(E.decode(clean.equipment))
					for key, n in gear do
						assert(n == received[key], key)
					end
					count += 1
				end
			end
		end
	end
end
assert(E.encode(E.decode("53425")) == "53425", "Ancienne fiche")
for _, bad in
	{
		"1111",
		"111111",
		"1111101111",
		"1111141111",
		"1111115111",
		"1111111411",
		"1111111141",
		"1111111114",
		"11111aaaaa",
		"11111111111",
	}
do
	draft.equipment = bad
	assert(not I.validate(draft), bad)
end
local seen = {}
for i, suffix in { "11111", "22222", "33333", "24332", "31223", "11111" } do
	draft.equipment = "21111" .. suffix
	local actor = I.actor(assert(I.validate(draft)))
	local team = C.newTeam("H", 1, 1, "4-3-3")
	local player = assert(C.customizeCareerPlayer(team, {}, actor))
	local server = F.new(player, true)
	local received = F.appearance(server.model)
	server.model:Destroy()
	assert(received.equipment == draft.equipment, "Transmission de la tenue")
	local rig = F.new(received)
	F.prepareDisplay(rig)
	local model = rig.model
	local start = os.clock()
	repeat
		task.wait()
	until (model:GetAttribute("SculptPending") or 0) == 0 or os.clock() - start > 6
	assert(not model:FindFirstChild("Volume de secours", true), "Maillage absent")
	local shirt = model["Maillot sculpté"]
	local short = model["Short à empiècements"]
	local sock = model["Chaussette côtelée"]
	assert(shirt:GetAttribute("Tailoring") == suffix, "Mauvaise variante")
	assert(shirt.TextureContent ~= Content.none and shirt.TextureContent == short.TextureContent, "Atlas du short")
	seen[i] = { shirt.Size.Y, short.Size.Y, sock.Size.Y }
	model:Destroy()
end
for j = 1, 3 do
	assert(seen[1][j] == seen[6][j], "Reprise de la tenue")
	if j > 1 then
		assert(seen[2][j] < seen[1][j] and seen[1][j] < seen[3][j], "Longueurs")
	end
end
return { combinations = count, invalid = 10, rigs = #seen, sizes = seen }
