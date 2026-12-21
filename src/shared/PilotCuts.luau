-- Art direction overrides. "previous" is the original game's slot, style the pack key.
local recipes = require(script.Parent.PilotRecipes)
local corrections = {
	J411975 = {
		style = "d",
		front = 98,
		opening = 66,
		length = 100,
		volume = 100,
		width = 102,
		density = 100,
		sweep = -12,
		color = "181718",
	},
	J1193405 = { style = "p", rows = 8, length = 0, width = 105, volume = 93, color = "171617", density = 94 },
	J648779 = {
		style = "t",
		front = 109,
		length = 88,
		width = 113,
		volume = 104,
		opening = 12,
		density = 107,
		color = "151517",
	},
	J1390649 = {
		style = "t",
		front = 102,
		length = 122,
		width = 92,
		volume = 98,
		opening = 78,
		density = 107,
		color = "19181C",
		tips = "BD8A52",
	},
	J1004725 = { density = 98 },
	J315253 = { style = "7", sweep = -65, density = 96 },
	J127189 = { density = 96 },
	J182893 = { density = 32 },
}
local cached = {}
for uid, edit in corrections do
	local item = table.clone(recipes[uid])
	for key, value in edit do
		item[key] = value
	end
	item.uid = uid
	item.long = item.style == "t" and item.length > 100
	item.short = item.style == "5" or item.style == "7" or item.style == "b"
	cached[uid] = table.freeze(item)
end
return table.freeze(cached)
