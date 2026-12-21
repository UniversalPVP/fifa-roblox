-- Studio Play, gallery or game. Read only. Never return names in a log or result.
local storage = game:GetService("ReplicatedStorage")
local root = storage.PleinAxe
local config = require(root.Config)
local portraits = require(root.ClubPortraits)
local owners, slots = portraits.catalogue()
local source = root:FindFirstChild("LocalNames")
local enabled = source ~= nil and game.GameId == 0 and game:GetService("RunService"):IsStudio()
local aliases = require(root.RosterNames)
local reserves = require(root.ReserveData)
if enabled then
	assert(config.LocalPortraitNames == aliases and aliases == require(source), "Dictionnaire local inactif")
else
	assert(config.LocalPortraitNames == nil, "Index privé actif hors galerie ou partie locale")
end
assert(table.isfrozen(aliases), "Dictionnaire modifiable")
local report = {
	enabled = enabled,
	aliases = 0,
	clubs = 0,
	selections = 0,
	slots = 0,
	assigned = 0,
	multiple = 0,
	unique = 0,
	outside = 0,
	total = 0,
	directory = 0,
	fictitious = 0,
	reserves = 0,
}
local index, used, known = {}, {}, {}
for uid, name in aliases do
	assert(owners[uid] and type(name) == "string" and utf8.len(name), "Entrée invalide " .. uid)
	local key = name:lower():gsub("[%s%p]", "")
	assert(key ~= "" and not index[key], "Alias vide ou dupliqué " .. uid)
	index[key] = uid
	report.aliases += 1
end
local directory = storage:FindFirstChild("Directory")
if directory then
	for line in require(directory):gmatch("[^\n\r]+") do
		local fields = line:split("|")
		local uid, team, slot = fields[1], tonumber(fields[2]), tonumber(fields[3])
		assert(owners[uid] and config.Clubs[team] and slot, "Fiche absente " .. uid)
		assert(slot == 0 or slots[team * 100 + slot] == uid, "Portrait de la galerie " .. uid)
		if not known[uid] then
			report.directory += 1
			known[uid] = true
		end
	end
end
local teams = {}
for _, id in config.TeamIds do
	local club = config.Clubs[id]
	assert(club.id == id and not teams[id], "Équipe " .. id)
	teams[id] = true
	if club.national then
		report.selections += 1
	else
		report.clubs += 1
	end
	local eleven = config.newTeam("H", id, 1, "4-3-3")
	local bench = config.newBench("H", id, 1)
	assert(#eleven == 11 and #eleven + #bench == config.SquadSize, "Effectif " .. id)
	for slot = 1, config.SquadSize do
		local ref = id * 100 + slot
		local uid = slots[ref]
		local p = config.player(id, slot)
		local actor = eleven[slot] or bench[slot - #eleven]
		assert(uid and owners[uid] and portraits.key(ref) == uid, "Affectation " .. ref)
		assert(actor.portraitId == ref and portraits.key(actor.portraitId) == uid, "Portrait " .. ref)
		assert(p.name ~= "" and club.roster[slot] == p.name and actor.name == p.name, "Nom " .. ref)
		local origin = config.Players[p.playerId]
		-- A national team keeps its own portrait key even if the club athlete shares the statistics.
		assert(origin and origin.stats == p.stats and actor.playerId == p.playerId, "Statistiques " .. ref)
		if not club.national then
			assert(origin == p and p.playerId == ref, "Joueur de club écrasé " .. ref)
		end
		if aliases[uid] then
			assert(p.name == aliases[uid], "Alias du mauvais portrait " .. ref)
			report.assigned += 1
		else
			assert(uid:sub(1, 1) == "R", "Nom non attribué " .. uid)
			report.fictitious += 1
		end
		if used[uid] then
			report.multiple += 1
		else
			report.unique += 1
			used[uid] = true
		end
		report.slots += 1
	end
end
for uid in owners do
	report.total += 1
	if not used[uid] then
		report.outside += 1
		assert(aliases[uid] and aliases[uid] == reserves.name[uid], "Nom en réserve " .. uid)
		report.reserves += 1
	end
	if enabled and directory then
		assert((aliases[uid] ~= nil) == (known[uid] == true), "Couverture des alias " .. uid)
	end
end
assert(report.clubs == 128 and report.selections == 16 and report.slots == 3744, "Équipes incomplètes")
assert(report.total == 3967 and report.unique == 3534 and report.outside == 433, "Catalogue incomplet")
assert(report.aliases == 3899 and report.assigned == 3676 and report.fictitious == 68, "Couverture incomplète")
assert(report.multiple == 210 and report.reserves == 433, "Doubles inscriptions ou réserves")
local moved = config.newTeam("H", 1, 1, "4-3-3", { ["103"] = 2 })[3]
assert(moved.portraitId == 203 and moved.name == config.player(2, 3).name, "Transfert de club")
return report
