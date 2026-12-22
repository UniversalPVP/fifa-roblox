-- Run in Studio Play (server). Checks shared and authoritative lineup paths.
local shared = game.ReplicatedStorage.PleinAxe
local Config = require(shared.Config)
local Portraits = require(shared.ClubPortraits)
local names = require(shared.RosterNames)
local legacy = require(shared.RetroPortraits)
local skills = require(shared.RetroSkills)
local lineup = require(game.ServerScriptService:FindFirstChild("Lineup", true))
local result = { regular = 0, teams = 0, reserve = 0, starting = 0, later = 0, vintage = 0, eligible = 0 }
local seen = {}
local function team(id, edition, moves)
	local starters = Config.newTeam("H", id, 1, "4-3-3", moves, edition)
	local bench = Config.newBench("H", id, 1, moves, edition)
	assert(#starters == 11 and #bench == 15, "Échec de validation de la composition")
	return starters, bench
end
local function list(a, b)
	local all = table.clone(a)
	for _, p in b do
		table.insert(all, p)
	end
	return all
end
for _, id in Config.TeamIds do
	local club = Config.Clubs[id]
	local originals = list(team(id))
	local regular = list(team(id, "invalid"))
	local career = list(team(id, "B", {}))
	local variant = list(team(id, "B"))
	local available = Config.reserveCount(id)
	if available > 0 then
		result.teams += 1
	end
	local hits = 0
	for i, p in originals do
		assert(
			p.name == regular[i].name and p.name == career[i].name and p.portraitId == regular[i].portraitId,
			"Échec de validation de la composition"
		)
		assert(
			p.portraitId == career[i].portraitId and Portraits.key(p.portraitId) == club.players[i].uid,
			"Échec de validation de la composition"
		)
		result.regular += 1
		local q = variant[i]
		assert(q.number == i and q.keeper == p.keeper, "Poste incompatible")
		if Portraits.key(q.portraitId) ~= Portraits.key(p.portraitId) then
			local uid = q.portraitId
			local correct = false
			for _, reserve in club.reserves do
				local candidate = reserve.profile
				if candidate.uid == uid then
					correct = candidate.name == q.name and reserve.slot == i and candidate.rating == q.rating
					break
				end
			end
			assert(correct and not seen[uid], uid)
			if names[uid] then
				assert(Portraits.get(uid) and names[uid] == q.name, uid)
			end
			seen[uid] = true
			hits += 1
			result.reserve += 1
			if i <= 11 then
				result.starting += 1
			else
				result.later += 1
			end
			local field, bench = team(id, "B")
			local slots = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11 }
			local pick = if i <= 11 then i elseif p.keeper then 1 else 7
			slots[pick] = i
			local onPitch = lineup.apply(field, bench, slots, {}, "4-3-3")
			assert(onPitch[pick].portraitId == uid, "Échec de validation de la composition")
			result.eligible += 1
		else
			assert(
				q.name == p.name and Portraits.key(q.portraitId) == Portraits.key(p.portraitId),
				"Échec de validation de la composition"
			)
		end
	end
	assert(available == hits, "Échec de validation de la composition")
	assert(
		Config.nextExhibition(id, "00", nil) == nil and Config.exhibition(id, {}) == nil,
		"Échec de validation de la composition"
	)
	assert(Config.nextExhibition(id, "B", "90") == "00", "Échec de validation de la composition")
end
for _, edition in { "90", "00" } do
	local starters, bench = team(1, edition)
	for i, p in starters do
		local uid = p.portraitId
		assert(
			legacy[uid] and not seen[uid] and p.name == legacy[uid].name,
			"Échec de validation de la composition"
		)
		assert(uid == string.format("V%s-%02d", edition, i) and p.retro == edition, "Mauvaise époque")
		assert(p.rating == skills[uid].rating and p.stats ~= skills[uid].stats, "Mauvais profil sportif")
		assert(Portraits.get(uid) == legacy[uid], "Échec de validation de la composition")
		seen[uid] = true
		result.vintage += 1
	end
	for _, p in bench do
		assert(type(p.portraitId) == "number", "Échec de validation de la composition")
	end
end
assert(
	result.reserve == 715 and result.eligible == result.reserve and result.vintage == 22 and result.regular == 6084,
	"Échec de validation de la composition"
)
return game.HttpService:JSONEncode(result)
