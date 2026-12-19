-- Studio Play. Return one character per sorted catalogue UID for the
-- private and shareable comparison reports. Uppercase denotes the
-- close-cropped wave mesh. 'x' keeps the long cut, 'o' has no estimate.
local S = game.ReplicatedStorage.PleinAxe
local P = require(S.ClubPortraits)
local G = require(S.FootballerFaceGeometry)
local keys = {}
for k in P.catalogue() do
	table.insert(keys, k)
end
table.sort(keys)
local codes = {
	lowTaper = "a",
	midTaper = "b",
	highTaper = "c",
	lowFade = "d",
	midFade = "e",
	skinFade = "f",
	burstFade = "g",
	classic = "h",
}
local chars = {}
for _, uid in keys do
	local p = P.get(uid)
	local t = G.clubHead(0, p.morph, p)
	assert(t.nasolabial, uid)
	local f = t.fitHair
	local letter = if f then codes[f.grade] or "x" else "o"
	if f and f.crop then
		letter = string.upper(letter)
	end
	table.insert(chars, letter)
end
return table.concat(chars)
