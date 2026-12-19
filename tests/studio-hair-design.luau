-- Client, any page. No career save or change to the active editor.
local shared = game.ReplicatedStorage.PleinAxe
local D, I = require(shared.PlayerDesign), require(shared.PlayerIdentity)
local C, Model = require(shared.Config), require(shared.FootballerModel)
local Studio = require(game.Players.LocalPlayer.PlayerScripts.PleinAxeClient.PlayerStudio)
local results = { legacy = 0, steps = 0, rejected = 0, controls = 0 }

-- Fixtures from pre-hair saves. Never derive the expected wire format from
-- the current encoder, or a reordered field could silently change a face.
local legacy = {
	"1AKKKKKKKKBKKKKKKKKKKKAKKAAAMKKKKKKKK",
	"2AKKKKKKKKBKKKKKKKKKKKAKKAAAMKKKKKKKKM",
	"3AKKKKKKKKBKKKKKKKKKKKAKKAAAMKKKKKKKKMKMKKK",
	"4AKKKKKKKKBKKKKKKKKKKKAKKAAAMKKKKKKKKMKMKKKKKMKKKKKKKKKKKKKKKKK",
}
local limits = {
	{ "hairRoot", 9, 1 },
	{ "hairTip", 9, 1 },
	{ "hairStreak", 9, 1 },
	{ "hairTop", 21, 11 },
	{ "hairSides", 21, 11 },
	{ "hairFade", 21, 11 },
	{ "hairDensity", 21, 11 },
	{ "hairCurl", 21, 11 },
	{ "hairLine", 5, 1 },
	{ "hairGrade", 10, 1 },
}
for version, code in legacy do
	local d = assert(D.decode(code))
	assert(d.height == 13 and d.hairLift == (if version > 1 then 13 else 11), "Taille ou volume")
	assert(
		d.ribcage == (if version > 2 then 13 else 11) and d.jawline == (if version > 3 then 13 else 11),
		"Anatomie et relief"
	)
	for _, spec in limits do
		assert(d[spec[1]] == spec[3], spec[1])
		d[spec[1]] = nil
	end
	assert(D.encode(d) == code, "Migration inutile")
	results.legacy += 1
end
assert(I.hairTint(1) == nil and I.hairTint(9) == Color3.fromRGB(238, 224, 195), "Naturel et platine")
for index, option in I.Hairs do
	assert(I.hairTint(index + 1) == option[2], option[1])
end

local draft = I.defaults()
draft.name, draft.hairStyle, draft.equipment = "Malo Arven", 24, "11111"
local function reject(code)
	draft.design = code
	assert(not D.decode(code) and not I.validate(draft), "Code invalide accepté")
	results.rejected += 1
end
local base = legacy[4]
local d = D.decode(base)
local power, stride = D.trade(d, 1)
for i, spec in limits do
	local key, maximum, neutral = table.unpack(spec)
	for n = 1, maximum do
		d[key] = n
		local code = assert(D.encode(d), key)
		local copy = assert(D.decode(code))
		assert(copy[key] == n and D.encode(copy) == code, key)
		local a, b = D.trade(copy, 1)
		assert(a == power and b == stride, key)
		if n == neutral then
			assert(code == base, key)
		else
			assert(code:sub(1, #base) == "5" .. base:sub(2) and #code == #base + #limits, key)
			assert(code:byte(#base + i) == 64 + n, key)
		end
		results.steps += 1
	end
	local full = D.encode(d)
	local pos = #base + i
	for _, byte in { 64, 65 + maximum, 255 } do
		reject(full:sub(1, pos - 1) .. string.char(byte) .. full:sub(pos + 1))
	end
	for _, bad in { 0, maximum + 1, 1.5, false, "1", math.huge, 0 / 0 } do
		d[key] = bad
		assert(not D.encode(d), key)
		results.rejected += 1
	end
	d[key] = neutral
end

-- Exercise real field routing, including the second slider on the cuts
-- subpage. A gallery filter must never constrain side length.
draft.design = base
local ui = {
	draft = draft,
	active = true,
	canAct = function()
		return true
	end,
	renderPreview = function() end,
}
local s = setmetatable({
	open = true,
	ui = ui,
	gear = require(shared.PlayerEquipment).decode(draft.equipment),
	values = D.decode(base),
	undo = {},
	redo = {},
	refresh = function() end,
	releasePointer = function() end,
}, Studio)
s.previous = s:snapshot()
s.initial = s.previous
s:filterCuts(5)
local function edit(group, detail, row, step, key, expected)
	s.group, s.detail, s.rendered = group, detail, -1
	s:change(row, step)
	local state = D.decode(ui.draft.design)
	assert((state[key] or ui.draft[key]) == expected, key)
	results.controls += 1
end
edit(6, false, 2, 1, "hair", 3)
edit(10, false, 1, 1, "hairLift", 14)
edit(6, true, 1, 1, "hairRoot", 2)
edit(6, true, 2, -1, "hairTip", 9)
edit(6, true, 3, 4, "hairStreak", 5)
edit(6, true, 4, 2, "hairDensity", 13)
edit(6, true, 5, 3, "hairCurl", 14)
local colours = ui.draft.design
edit(10, true, 1, 5, "hairTop", 16)
edit(10, true, 2, -7, "hairSides", 4)
edit(10, true, 3, 8, "hairGrade", 9)
edit(10, true, 4, -2, "hairFade", 9)
edit(10, true, 5, 2, "hairLine", 3)
local full = ui.draft.design
s:zone()
assert(ui.draft.design == colours, "Réinitialisation de la coupe")
s:restore(true)
assert(ui.draft.design == full, "Annuler")
s:restore(false)
assert(ui.draft.design == colours, "Rétablir")
s:restore(true)
local clean = assert(I.validate(ui.draft))
local team = C.newTeam("H", 1, 1, "4-3-3")
local actor = assert(C.customizeCareerPlayer(team, {}, I.actor(clean)))
local proxy = Model.new(actor, true)
local received = Model.appearance(proxy.model)
proxy.model:Destroy()
assert(
	received.design == full and received.hair == I.Hairs[3][2] and received.hairStyle == 24,
	"Transmission du style"
)
assert(not received.portraitId and D.decode(received.design).hairGrade == 9, "Conservation du dégradé")
results.replica = true
for _, bad in { full .. "A", full:sub(1, -2), "4" .. full:sub(2), "6" .. full:sub(2) } do
	reject(bad)
end
return results
