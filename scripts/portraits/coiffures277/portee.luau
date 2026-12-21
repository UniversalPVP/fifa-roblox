local S = game.ReplicatedStorage.PleinAxe
local P = require(S.ClubPortraits)
local H = require(S.FootballerHair)
local C = require(S.PilotCuts)
local G = require(S.FootballerFaceGeometry)
local n, pass, refused = 0, 0, 0
for id in P.catalogue() do
	n += 1
	if not C[id] then
		local t = {}
		H.pilot(t, id, 90)
		assert(next(t) == nil, id)
		refused += 1
	else
		local p = P.get(id)
		local t = G.clubHead(0, p.morph, p)
		H.pilot(t, id, p.cut)
		assert(t.pilotHair and t.pilotHair.uid == id and t.pilotLine, id)
		local other = {}
		H.pilot(other, id, 120)
		assert(next(other) == nil, id)
		pass += 1
	end
end
assert(n == 3967 and pass == 8 and refused == 3959, "Portée")
return game.HttpService:JSONEncode({ catalogue = n, applied = pass, untouched = refused })
