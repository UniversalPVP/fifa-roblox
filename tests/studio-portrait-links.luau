-- Run from the local game in Play. Check every slot and the actor
-- reconstructed from its attributes, without creating 6,084 sets of kit.
local S = game.ReplicatedStorage.PleinAxe
local Config = require(S.Config)
local Portraits = require(S.ClubPortraits)
local Model = require(S.FootballerModel)
local owners, slots = Portraits.catalogue()
local bound, distinct, played, extra, teams, keepers = {}, 0, 0, 0, 0, 0
local generic = 0
local function check(id, actor)
	local slot = id * 100 + actor.index
	local uid = slots[slot] or Config.Clubs[id].players[actor.index].uid
	if not owners[uid] then
		assert(id >= 145 and uid == actor.portraitId and not Portraits.get(uid), uid)
		generic += 1
		return
	end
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
assert(teams == 234 and played == 3948 and generic == 2136 and distinct == 3540 and extra == 427, "Effectif modifié")
return { slots = played, generated = generic, distinct = distinct, gallery = extra, teams = teams, keeperRoles = keepers }
