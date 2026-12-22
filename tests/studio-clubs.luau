-- Play Solo, client. Rebuild the crests in both sizes and test the scouting filters.
local client = game.Players.LocalPlayer.PlayerScripts.PleinAxeClient
local Desk = require(client.ManagerDesk)
local Icons = require(client.MenuIcons)
local shared = game.ReplicatedStorage.PleinAxe
local C = require(shared.Config)
local Crest = require(shared.ClubCrest)
local unique, mark = {}, Instance.new("ImageLabel")
local offers, reports = 0, 0
local s = buffer.create(25 * 25 * 4)
for i, id in C.TeamIds do
	local club = C.Clubs[id]
	Icons.club(mark, club)
	assert(mark.Visible and mark.ImageContent.Object.Size == Vector2.new(96, 96), club.name)
	local bytes = Crest.pixels(id)
	local key = buffer.tostring(bytes)
	assert(
		not unique[key] and buffer.readu8(bytes, 3) == 0 and buffer.readu8(bytes, 4 * (48 * 96 + 48) + 3) > 0,
		club.name
	)
	unique[key] = true
	buffer.fill(s, 0, 0)
	Crest.draw(s, 25, 0, 0, 25, id)
	assert(buffer.readu8(s, 4 * (12 * 25 + 12) + 3) == 255, club.name)
	local nextId = C.cycleTeam(id, 1)
	assert(C.cycleTeam(nextId, -1) == id, club.name)
	local nextCountry = C.Clubs[C.browseLeague(id, 1, false, true)]
	assert(nextCountry.nation == club.nation % #C.QuickCountries + 1 and not nextCountry.national, club.name)
	if C.isClub(id) then
		local opposite = C.Clubs[C.browseLeague(id, 0, true)]
		assert(opposite.country == club.country and opposite.league ~= club.league, club.name)
		local career = { club = id, budget = club.budget * 10, moves = {} }
		local star, tip = Desk.report(C, id, {})
		assert(#star > 10 and #tip > 10, club.name)
		reports += 1
		for slot = 1, C.SquadSize do
			local a = C.player(id, slot)
			for mode = 1, 3 do
				local other = Desk.recruit(C, career, slot, mode)
				if not other then
					continue
				end
				local b = C.player(other, slot)
				local fee = C.fee(a, b)
				assert(
					other ~= id and not C.Clubs[other].national and a.role == b.role and fee <= career.budget,
					club.name
				)
				assert(mode ~= 2 or b.age <= 23, club.name)
				assert(mode ~= 3 or fee <= career.budget * 0.15, club.name)
				assert(#Desk.compare(a, b) > 2, club.name)
				offers += 1
			end
		end
	end
	if i % 4 == 0 then
		task.wait()
	end
end
local striker = C.player(115, 10)
local target = C.player(25, 10)
local description = Desk.compare(striker, target)
assert(
	description:find("Accélération  58 → 83", 1, true) and description:find("Frappe  83 → 79", 1, true),
	"Gains et pertes réels"
)
local fixture = table.clone(striker)
fixture.stats = table.clone(striker.stats)
fixture.stats.shooting, fixture.stats.tackle = 0.88, 1
local football = Desk.compare(striker, fixture)
assert(football == "Finition  67 → 88", "Le tacle ne doit pas masquer la finition d’un buteur")
mark:Destroy()
assert(not Desk.recruit(C, { club = 1, budget = 0, moves = {} }, 10, 1), "Budget nul")
return {
	striker = description,
	crests = #C.TeamIds,
	reports = reports,
	offers = offers,
	checks = #C.ClubIds * C.SquadSize * 3,
}
