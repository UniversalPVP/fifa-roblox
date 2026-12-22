-- Studio Play client, once all 22 player rigs are visible in a quick match.
local shared = game.ReplicatedStorage.PleinAxe
local config = require(shared.Config)
local printKit = require(shared.ShirtPrint)
local result = { clubs = {}, players = 0, keepers = 0, surnames = {} }
for _, rig in workspace.PleinAxeArena.Footballers:GetChildren() do
	local team = config.Clubs[rig:GetAttribute("Look_clubIndex")]
	local name = rig:GetAttribute("DisplayName")
	local shirt = rig:FindFirstChild("Maillot sculpté")
	local shorts = rig:FindFirstChild("Short à empiècements")
	local isKeeper = rig:GetAttribute("Keeper")
	local number = rig:GetAttribute("Look_shirtNumber") or rig:GetAttribute("Number")
	local kit = rig:GetAttribute("Look_kit") or 1
	assert(team and shirt and shorts and rig:GetAttribute("KitReady"), rig.Name)
	assert(not rig:FindFirstChild("Volume de secours", true), name .. " • géométrie de secours")
	assert(shirt:GetAttribute("PrintDesign") == printKit.design(team.id, isKeeper), name)
	assert(shirt:GetAttribute("PrintKit") == kit and shirt:GetAttribute("PrintNumber") == number, name)
	local mark = printKit.surname(name)
	assert(mark ~= "" and shirt:GetAttribute("PrintName") == mark, name)
	assert(shirt:GetAttribute("PrintKey") and shirt.TextureContent ~= Content.none, name)
	assert(shorts.TextureContent == shirt.TextureContent, name .. " • short")
	result.surnames[team.code .. "-" .. number] = mark
	result.clubs[team.code] = (result.clubs[team.code] or 0) + 1
	result.keepers += if isKeeper then 1 else 0
	result.players += 1
end
assert(result.players == 22 and result.keepers == 2, "Effectif")
for code, count in result.clubs do
	assert(count == 11, code)
end
return game.HttpService:JSONEncode(result)
