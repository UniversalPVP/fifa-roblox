-- Client. Check all profile keys and the compatibility guard for the editor.
local S = game.ReplicatedStorage.PleinAxe
local P = require(S.ClubPortraits)
local Geo = require(S.FootballerFaceGeometry)
local Hair = require(S.FootballerHair)
local data = require(S.RosterHairData)
local pilots = require(S.PilotCuts)
local all, slots = P.catalogue()
local count = { roster = 0, pilots = 0, missing = 0, protected = 0, slots = 0, unique = 0, active = 0, reused = 0 }
local keys = {}
for uid in all do
	local p = P.get(uid)
	local t = Geo.clubHead(0, p.morph, p)
	t.complexion = p.skin
	local original, key = t.fitHair, t.hairKey
	Hair.pilot(t, uid, p.cut % 120 + 1)
	assert(t.fitHair == original and t.hairKey == key and t.pilotHair == nil, uid)
	count.protected += 1
	Hair.pilot(t, uid, p.cut)
	if pilots[uid] then
		assert(t.pilotHair == pilots[uid], uid)
		count.pilots += 1
	elseif data[uid] then
		assert(t.pilotHair and t.pilotHair.uid == uid and t.pilotHair.roster and t.pilotLine, uid)
		assert(t.hairKey ~= key and t.fitHair ~= original, uid)
		for j = 0, 15 do
			local y, width = t.pilotLine(j * math.pi / 8)
			assert(y == y and y > -0.5 and y < 0.41 and width > 0 and width < 0.55, uid)
		end
		count.roster += 1
	else
		assert(not t.pilotHair and t.hairKey == key and t.fitHair == original, uid)
		count.missing += 1
	end
	keys[uid] = t.pilotHair and t.pilotHair.style or false
	if count.protected % 128 == 0 then
		task.wait()
	end
end
local seen = {}
for slot, uid in slots do
	assert(P.key(slot) == uid and keys[uid] ~= nil, tostring(uid))
	if seen[uid] then
		count.reused += 1
	else
		seen[uid] = true
		count.unique += 1
	end
	count.active += if keys[uid] then 1 else 0
	count.slots += 1
end
assert(count.roster == 3726 and count.missing == 233 and count.pilots == 8, "Effectif incomplet")
return game.HttpService:JSONEncode(count)
