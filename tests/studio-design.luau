-- Studio Client. Mesh and image APIs on. Does not edit a saved career.
local S = game.ReplicatedStorage.PleinAxe
local D = require(S.PlayerDesign)
local I = require(S.PlayerIdentity)
local F = require(S.FootballerModel)
local Idle = require(game.Players.LocalPlayer.PlayerScripts.PleinAxeClient.MenuIdle)
local C = require(S.Config)
local rng = Random.new(245)
local E = require(S.PlayerEquipment)
local Print = require(S.ShirtPrint)
assert(
	Print.surname("Noé Lavène") == "LAVENE" and Print.surname("Łukasz Śliwiński") == "SLIWINSKI",
	"Accents du flocage"
)
local result = { outfits = 0, actors = 0, poses = 0, joints = 0, maxError = 0, maxWait = 0, invalid = 0 }
local draft = I.defaults(1)
draft.name = I.FallbackName
local valid = D.encode(D.defaults())
for _, code in
	{
		false,
		42,
		{},
		valid .. "A",
		string.sub(valid, 1, -2),
		"0" .. string.sub(valid, 2),
		"1Z" .. string.sub(valid, 3),
	}
do
	draft.design = code
	assert(not I.validate(draft), "Profil mal formé accepté")
	result.invalid += 1
end
for i = 1, 12 do
	local d = D.roll(rng)
	if i <= 2 then
		for _, g in D.groups do
			for _, row in g[2] do
				if not row.external then
					d[row[1]] = if i == 1 then 1 else row.max
				end
			end
		end
	end
	draft.equipment = string.format("%d%d%d%d%d", 1 + i % 5, 1 + i % 3, 1 + i % 4, 1 + i % 4, 1 + i % 5)
	draft.design = D.encode(d)
	draft.bodyBuild = (i - 1) % 3 + 1
	draft.hairStyle = (i - 1) % 8 + 1
	local clean = assert(I.validate(draft), "Identité valide rejetée")
	assert(D.encode(D.decode(clean.design)) == draft.design, "Aller-retour")
	local actor = I.actor(clean)
	local team = C.newTeam("H", 1, 1 + i % 3, "4-3-3")
	local player = assert(C.customizeCareerPlayer(team, {}, actor), "Poste")
	local a = C.newTeam("H", 1, 1, "4-3-3")[player.index]
	local change = 0
	for _, key in { "strength", "agility", "speed", "acceleration" } do
		local delta = player.stats[key] - a.stats[key]
		assert(math.abs(delta) <= 0.02601, "Bonus excessif")
		change += delta
	end
	assert(math.abs(change) < 0.00001, "Bonus non compensé")
	local start = os.clock()
	local replica = F.new(player, true)
	local received = F.appearance(replica.model)
	assert(
		received.equipment == draft.equipment
			and received.kit == 1 + i % 3
			and received.design == draft.design
			and received.skin == actor.skin
			and received.hairStyle == draft.hairStyle,
		"Transmission du portrait"
	)
	local rig = F.new(received)
	assert(
		replica.scale == rig.scale and replica.body.arm == rig.body.arm and replica.body.leg == rig.body.leg,
		"Gabarit sur le client"
	)
	replica.model:Destroy()
	assert(rig.body and math.abs(rig.scale - D.cm(d) / 182) < 0.0001, "Gabarit absent")
	F.prepareDisplay(rig)
	repeat
		task.wait()
	until (rig.model:GetAttribute("SculptPending") or 0) == 0 or os.clock() - start > 4
	assert((rig.model:GetAttribute("SculptPending") or 0) == 0, "Maillage en attente")
	result.maxWait = math.max(result.maxWait, os.clock() - start)
	assert(not rig.model:FindFirstChild("Volume de secours", true), "Ressource absente")
	local gear = E.decode(draft.equipment)
	local top = rig.model["Maillot sculpté"]
	local short = rig.model["Short à empiècements"]
	assert(top.TextureContent ~= Content.none and top.TextureContent == short.TextureContent, "Atlas partagé")
	assert(
		top:GetAttribute("PrintName") == "MERIDIEN" and top:GetAttribute("PrintNumber") == player.number,
		"Flocage"
	)
	assert((rig.head:FindFirstChild("Bandeau") ~= nil) == (gear.band > 1), "Bandeau")
	assert((rig.model:FindFirstChild("Manche longue") ~= nil) == (gear.layer > 1), "Sous-maillot")
	assert((rig.model:FindFirstChild("Bracelet") ~= nil) == (gear.tape == 5), "Bracelet")
	assert(
		(rig.model:FindFirstChild("Bande de maintien") ~= nil) == (gear.tape >= 2 and gear.tape <= 4),
		"Maintien"
	)
	result.outfits += 1
	local idle = Idle.new("Locker", 73)
	for _, motion in { "Rest", "Stretch", "Shirt", "Look", "Settle" } do
		rig.previewMotion = motion
		for k = 1, 10 do
			idle.time = k * 0.36
			idle:pose(rig, CFrame.identity, 1 / 60, false, nil, nil, 0, 0, 0)
			for j = 1, 2 do
				local function gap(p, q)
					local error = (p - q).Magnitude
					assert(error < 0.002, "Membre désolidarisé " .. error)
					result.maxError = math.max(result.maxError, error)
					result.joints += 1
				end
				local function at(part, y)
					return part.CFrame * Vector3.new(0, y * rig.scale, 0)
				end
				gap(at(rig.arms[j], -0.322 - rig.body.arm), at(rig.forearms[j], 0.2755))
				gap(at(rig.legs[j], -0.41 - rig.body.leg), at(rig.shins[j], 0.47))
				gap(
					at(rig.shins[j], -0.47 + rig.body.leg),
					rig.boots[j].CFrame * (Vector3.new(0, 0.13, 0.14) * rig.scale)
				)
			end
			result.poses += 1
		end
	end
	rig.model:Destroy()
	result.actors += 1
end
return result
