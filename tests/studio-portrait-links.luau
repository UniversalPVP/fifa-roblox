-- Run from the local game in Play. Check every slot and the actor
-- reconstructed from its attributes, without creating 3,744 sets of kit.
local S = game.ReplicatedStorage.PleinAxe
local Config = require(S.Config)
local Portraits = require(S.ClubPortraits)
local Model = require(S.FootballerModel)
local owners, slots = Portraits.catalogue()
local bound, distinct, played, extra, teams, keepers = {}, 0, 0, 0, 0, 0
local function check(id, actor)
	local slot = id * 100 + actor.index
	local uid = assert(slots[slot], "Affectation absente " .. slot)
	local face = assert(Portraits.get(actor.portraitId), "Fiche absente " .. slot)
	assert(owners[uid] and face.uid == uid, "Portrait incorrect " .. slot)
	assert(not actor.hairStyle and not actor.design, "Surcharge involontaire " .. slot)
	if not bound[uid] then
		distinct += 1
		bound[uid] = true
	end
	local rig = Model.new(actor, true)
	local recovered = Model.appearance(rig.model)
	local key = rig.model:GetAttribute("PortraitKey")
	rig.model:Destroy()
	assert(key == uid and Portraits.key(recovered.portraitId) == key, "Identité perdue " .. slot)
	if actor.keeper then
		keepers += 1
	end
	played += 1
end
for _, id in Config.TeamIds do
	local team = Config.newTeam("H", id, 1, "4-3-3")
	local bench = Config.newBench("H", id, 1)
	assert(#team == 11 and #team + #bench == Config.SquadSize, "Effectif " .. id)
	for _, list in { team, bench } do
		for _, actor in list do
			check(id, actor)
		end
	end
	teams += 1
	workspace:SetAttribute("RosterProgress269", played)
	task.wait()
end
for uid in owners do
	if not bound[uid] then
		assert(Portraits.get(uid).uid == uid, uid)
		extra += 1
	end
end
assert(teams == 144 and played == 3744 and distinct == 3534 and extra == 433, "Effectif modifié")
return { slots = played, distinct = distinct, gallery = extra, teams = teams, keeperRoles = keepers }
