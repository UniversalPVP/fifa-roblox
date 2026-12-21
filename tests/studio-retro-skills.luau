-- Studio Play, server. Check roster integrity, ratings and match-ready copies.
local shared = game.ReplicatedStorage.PleinAxe
local profiles = require(shared.RetroSkills)
local portraits = require(shared.RetroPortraits)
local config = require(shared.Config)

local expected = {
	"speed",
	"acceleration",
	"agility",
	"balance",
	"stamina",
	"strength",
	"jump",
	"passing",
	"shortPass",
	"longPass",
	"crossing",
	"control",
	"dribble",
	"shooting",
	"power",
	"defense",
	"tackle",
	"interception",
	"anticipation",
	"positioning",
	"reactions",
	"keeping",
	"diving",
	"handling",
	"distribution",
}
local function count(t)
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

local function validate()
	assert(table.isfrozen(profiles) and count(profiles) == 22, "retro roster")
	local summary = { checked = 0, attributes = 0, counted = 0, best = {} }
	local signatures = {}
	for _, edition in { "90", "00" } do
		local total, best = 0, 0
		for slot = 1, 11 do
			local uid = string.format("V%s-%02d", edition, slot)
			local p = profiles[uid]
			assert(p and table.isfrozen(p) and table.isfrozen(p.stats), uid)
			assert(p.age >= 18 and p.age <= 36 and p.form >= 56 and p.form <= 96, uid)
			assert((p.foot == "G" or p.foot == "D") and #p.archetype > 0, uid)
			assert(p.rating >= 0 and p.rating <= 100 and p.rating % 1 == 0, uid)
			assert(count(p.stats) == #expected and #expected == 25, uid)
			local values = {}
			local sum, marks = 0, 0
			for index, key in expected do
				local x = p.stats[key]
				assert(type(x) == "number" and x >= 0 and x <= 1, uid .. " " .. key)
				if slot == 1 or index <= 21 then
					sum += math.round(x * 100)
					marks += 1
				end
				table.insert(values, tostring(x))
				summary.attributes += 1
			end
			assert(p.ratingTotal == sum and p.ratingCount == marks, "rating breakdown " .. uid)
			assert(p.rating == math.round(sum / marks), "mean " .. uid)
			summary.counted += marks
			local signature = table.concat(values, "/")
			assert(not signatures[signature], "duplicate skills " .. uid)
			signatures[signature] = true
			assert((p.stats.keeping > 0.9) == (slot == 1), "goalkeeping " .. uid)
			total += p.rating
			best = math.max(best, p.rating)
			summary.checked += 1
		end
		summary.best[edition] = best
		summary[edition] = total / 11
	end
	assert(summary.counted == 20 * 21 + 2 * 25, "missing or repeated marks")
	assert(math.abs(summary["90"] - summary["00"]) < 2, "unbalanced teams")
	return summary
end

local summary = validate()
for _, edition in { "90", "00" } do
	local home = config.newTeam("H", 1, 1, "4-3-3", nil, edition)
	local away = config.newTeam("A", 2, 2, "4-3-3", nil, edition)
	for slot, actor in home do
		local uid = string.format("V%s-%02d", edition, slot)
		local p = profiles[uid]
		assert(actor.portraitId == uid and actor.name == portraits[uid].name, uid)
		assert(actor.stats ~= p.stats and actor.stats ~= away[slot].stats, "shared stats " .. uid)
		for _, k in { "age", "foot", "archetype", "form", "rating", "ratingTotal", "ratingCount" } do
			assert(actor[k] == p[k] and away[slot][k] == p[k], uid .. " " .. k)
		end
		for k, value in p.stats do
			assert(actor.stats[k] == value and away[slot].stats[k] == value, uid .. " " .. k)
		end
	end
end
return game.HttpService:JSONEncode(summary)
