-- Run in Studio Play, server. No profile writes.
local shared = game.ReplicatedStorage.PleinAxe
local C = require(shared.Config)
local Q = require(shared.QuickSquad)
local P = require(shared.Preferences)
local names = require(shared.RosterNames)
local Lineup = require(game.ServerScriptService.PleinAxeServer.Lineup)
local function check(value, label)
	assert(value, label or "Contrôle de la composition libre")
	return value
end
local t = os.clock()
local all = Q.catalog(C)
local ms = 1000 * (os.clock() - t)
local unique, retired, old, guest, portraits = {}, 0, 0, 0, 0
for _, p in all do
	check(not unique[p.id] and p.rating and p.name and p.clubName and p.role, p.id)
	unique[p.id] = true
	if p.legend then
		old += 1
	end
	if p.profile and p.profile.retired then
		retired += 1
	end
end
for uid, name in names do
	local p = check(Q.lookup(C, uid), uid)
	check(p.name == name and (not C.Clubs[p.club].national or p.profile.retired), uid)
	portraits += 1
end
check(portraits == 3899)
for _, entry in all do
	if entry.id:sub(1, 1) == "R" then
		check(entry.profile and not C.Clubs[entry.club].national)
		portraits += 1
	end
end
check(#all == 6410 and portraits == 3967 and old == 33 and retired == 1)
for _, id in C.TeamIds do
	local ids = Q.default(C, id)
	check(Q.validate(C, ids), tostring(id))
	local club = C.Clubs[id]
	if club.exhibitionOnly then
		guest += 1
		check(not C.isClub(id) and club.leagueName and club.sourceId, club.name)
		local numbers = {}
		for _, p in club.players do
			check(p.shirtNumber and not numbers[p.shirtNumber], p.name)
			numbers[p.shirtNumber] = true
		end
	end
	local starters = C.newTeam("H", id, 1, "4-3-3", nil, "QS", ids)
	local bench = C.newBench("H", id, 1, nil, "QS", ids)
	for slot, uid in ids do
		local player = if slot <= 11 then starters[slot] else bench[slot - 11]
		local profile = Q.lookup(C, uid)
		check(player.portraitId == uid and player.name == profile.name and player.rating == profile.rating, uid)
		check(
			player.keeper == (profile.role == "GB")
				and player.number == slot
				and player.stats ~= profile.profile.stats,
			uid
		)
	end
end
check(guest == 90 and C.cycleTeam(1, -1, true, true) == 145)
local cr = Q.lookup(C, "S137-07")
check(cr.club == 145 and cr.role == "BU" and C.Clubs[137].players[9] == cr.profile)
local forward = C.newTeam("H", 145, 1, "4-3-3")[10]
check(forward.shirtNumber == 7 and forward.name == cr.name and forward.role == "BU")
check(Q.lookup(C, "S044-15").club == 56)
check(C.newTeam("H",137,1,"4-3-3")[9].shirtNumber == 7)
local ids = Q.default(C, 1)
ids[10], ids[8], ids[16], ids[12] = cr.id, "VLG-06", "VLG-07", "V90-01"
check(Q.validate(C, ids))
local function invalid(slot, value)
	local fake = table.clone(ids)
	fake[slot] = value
	check(not Q.validate(C, fake) and not P.patch({ team = { quickSquad = fake } }).team.quickSquad)
end
invalid(9, cr.id)
invalid(10, "NO-PLAYER")
invalid(8, {})
invalid(1, "VLG-11")
invalid(11, "S143-13")
invalid(26, nil)
local raw = P.defaults()
raw.team.quickSquad, raw.team.quickActive = ids, true
raw.team.quickPlan =
	{ formation = "4-4-2", lineup = { 1, 2, 3, 4, 5, 6, 7, 8, 16, 10, 11 }, instructions = { ["10"] = "Run" } }
local restored = P.sanitize(game.HttpService:JSONDecode(game.HttpService:JSONEncode(P.sanitize(raw)))).team
check(restored.quickActive and restored.quickPlan.formation == "4-4-2" and restored.lineup[9] == 9)
for i, uid in ids do
	check(restored.quickSquad[i] == uid)
end
local mix = C.newTeam("H", 1, 2, "4-4-2", nil, "QS", restored.quickSquad)
local bench = C.newBench("H", 1, 2, nil, "QS", restored.quickSquad)
local xi = Lineup.apply(mix, bench, restored.quickPlan.lineup, restored.quickPlan.instructions, "4-4-2")
check(xi[9].portraitId == "VLG-07" and xi[8].legendYear == 2000 and xi[10].instruction == "Run")
check(xi[10].name == cr.name and xi[10].clubIndex == 1 and xi[10].kit == 2 and bench[1].keeper)
check(C.newTeam("H", 1, 1, "4-3-3", {}, "QS", ids)[10].name == C.Clubs[1].players[10].name)
-- Store boundary exercised across fresh Profiles instances; never use a real account.
local Profiles = require(game.ServerScriptService.PleinAxeServer.Profiles)
local stored = { settings = { assist = 1 }, untouched = 87 }
local store = {
	GetAsync = function()
		return stored
	end,
	UpdateAsync = function(_, _, update)
		stored = game.HttpService:JSONDecode(game.HttpService:JSONEncode(update(stored)))
		return stored
	end,
}
local function open()
	local profiles = Profiles.new(store)
	local profile = profiles.join(2934)
	for _ = 1, 60 do
		if profile.preferenceStatus ~= "loading" then
			break
		end
		task.wait()
	end
	check(profile.preferenceStatus == "ready")
	return profiles, profile.preferences
end
local profiles, first = open()
check(first.team.quickSquad == nil)
check(profiles.updatePreferences(2934, { team = restored }))
check(profiles.save(2934))
profiles.release(2934)
local nextProfiles, again = open()
check(again.team.quickActive and again.team.quickPlan.lineup[9] == 16)
check(again.settings.assist == 1 and stored.untouched == 87)
for i, uid in ids do
	check(again.team.quickSquad[i] == uid, uid)
end
nextProfiles.release(2934)
return game.HttpService:JSONEncode({
	localReload = true,
	entries = #all,
	former = old,
	retired = retired,
	portraits = portraits,
	teams = #C.TeamIds,
	guestClubs = guest,
	checkedSlots = #C.TeamIds * 26,
	invalidRejected = 6,
	buildIndexMs = ms,
	ronaldo = forward.name,
})
