-- Client in Studio, no writes to the player's saved profile.
local S = game.ReplicatedStorage.PleinAxe
local D, I, M, C, P =
	require(S.PlayerDesign),
	require(S.PlayerIdentity),
	require(S.FootballerModel),
	require(S.Config),
	require(S.ClubPortraits)
local draft = I.defaults(1)
draft.name = I.FallbackName
local d = D.defaults()
local v1 = D.encode(d)
assert(v1:sub(1, 1) == "1" and D.encode(D.decode(v1)) == v1, "Régression v1")
d.hairLift = 18
local v2 = D.encode(d)
assert(v2:sub(1, 1) == "2" and D.encode(D.decode(v2)) == v2, "Régression v2")
local power, stride = D.trade(d, 1)
local out = { settings = 0, invalid = 0, actors = 0, roster = 0, keepers = 0, reserves = 0, generic = 0 }
for _, f in D.anatomy do
	local key = f[1]
	for n = 1, 21 do
		d[key] = n
		draft.design = D.encode(d)
		assert(I.validate(draft), "Fiche refusée")
		local copy = D.decode(draft.design)
		assert(copy[key] == n and copy.hairLift == 18 and D.encode(copy) == draft.design, "Décodage")
		local a, b = D.trade(copy, 1)
		assert(power == a and stride == b, "Bonus indu")
		out.settings += 1
	end
	local code = draft.design
	for _, bad in
		{ code:sub(1, -2), code .. "A", code:sub(1, -2) .. "V", code:sub(1, -2) .. "@", "4" .. code:sub(2) }
	do
		draft.design = bad
		assert(not I.validate(draft), "Code invalide accepté")
		out.invalid += 1
	end
	d[key] = 11
end
local seen = {}
for i, n in { 1, 21, 11 } do
	for _, f in D.anatomy do
		d[f[1]] = n
	end
	draft.design = D.encode(d)
	draft.equipment = "11111"
	local actor = I.actor(assert(I.validate(draft)))
	local server = M.new(actor, true)
	local a = M.appearance(server.model)
	assert(a.design == draft.design, "Réplication")
	local rig = M.new(a)
	assert(server.scale == rig.scale, "Échelle")
	server.model:Destroy()
	M.prepareDisplay(rig)
	local m = rig.model
	local start = os.clock()
	repeat
		task.wait()
	until (m:GetAttribute("SculptPending") or 0) == 0 or os.clock() - start > 6
	assert(
		(m:GetAttribute("SculptPending") or 0) == 0 and not m:FindFirstChild("Volume de secours", true),
		"Maillage absent"
	)
	M.stand(rig, CFrame.identity, 0.6)
	seen[i] = {}
	for _, part in { "Cou sculpté", "Maillot sculpté", "Bras continu", "Jambe continue", "Chaussette côtelée" } do
		seen[i][part] = m[part].Size.X
	end
	m:Destroy()
	out.actors += 1
end
for part, value in seen[3] do
	assert(seen[1][part] < value and seen[2][part] > value, part)
end
-- The gallery sweep covers individual portraits separately. Also bake
-- every slot that uses the default head, including the distant layers.
local function checkStandard(actor)
	actor.matchKit = true
	local player = M.new(actor)
	M.prepareDisplay(player)
	M.stand(player, CFrame.identity, 0.6)
	local m = player.model
	local start = os.clock()
	repeat
		task.wait()
	until (m:GetAttribute("SculptPending") or 0) == 0 or os.clock() - start > 6
	assert(
		(m:GetAttribute("SculptPending") or 0) == 0 and not m:FindFirstChild("Volume de secours", true),
		actor.name
	)
	for _, part in
		{
			"Cou sculpté",
			"Jambe continue",
			"Chaussette côtelée",
			"Chaussure à crampons",
			"Maillot sculpté",
			"Short à empiècements",
			"Visage sculpté",
			"Visage distant",
			"Coiffure",
			"Coupe distante",
			if actor.keeper then "Gant de gardien sculpté" else "Bras continu",
		}
	do
		local mesh = m:FindFirstChild(part, true)
		if part == "Bras continu" and not mesh then
			mesh = m:FindFirstChild("Manche longue", true)
		end
		assert(
			mesh and mesh:IsA("MeshPart") and mesh.MeshContent ~= Content.none and not mesh.CanCollide,
			actor.name .. " / " .. part
		)
	end
	m:Destroy()
end
local variants, identities = {}, {}
out.repeated = 0
for i = 1, #C.Clubs do
	if i % 3 == 0 then
		task.wait()
	end
	for j, team in { C.newTeam("H", i, 1, "4-3-3"), C.newBench("H", i, 1) } do
		for _, a in team do
			local p = P.get(a.portraitId)
			a.morph = if p then p.morph else nil
			local body = if p then D.body(a.morph, 1) else nil
			if p then
				require(S.ClubBuilds).fit(p, body)
			end
			local rig = M.new(a, true)
			local seed = rig.model:GetAttribute("BuildSeed")
			local base = rig.model:GetAttribute("RigBreadth")
			if p then
				assert(rig.model:GetAttribute("PortraitKey") == p.uid, "Identité perdue")
				assert(math.abs(rig.scale - body.scale) < 0.00001, "Échelle du squelette")
				local previous = identities[p.uid]
				if previous then
					out.repeated += 1
					assert(
						previous.scale == rig.scale and previous.breadth == base,
						"Double inscription " .. p.uid
					)
					for k, value in body.physique do
						assert(previous.dimensions[k] == value, "Morphologie différente " .. p.uid .. " " .. k)
					end
				else
					identities[p.uid] = { scale = rig.scale, breadth = base, dimensions = body.physique }
				end
			end
			rig.model:Destroy()
			local b = M.anatomy(a, seed, base, body)
			local copy = M.anatomy(a, seed, base, body)
			for k, x in b do
				assert(x == copy[k] and x >= 0.84 and x <= 1.21, "Dimension instable ou hors plage")
			end
			variants[string.format("%.2f/%.2f/%.2f/%.2f", b.trunk, b.upper, b.thigh, b.calf)] = true
			out.roster += 1
			if not p then
				checkStandard(a)
				out.generic += 1
			end
			if j == 2 then
				out.reserves += 1
			end
			if a.keeper then
				out.keepers += 1
			end
		end
	end
end
out.variants = 0
for _ in variants do
	out.variants += 1
end
assert(out.roster == 3744 and out.generic == 0 and out.variants > 100, "Couverture des effectifs")
assert(out.repeated == 210, "Inscriptions communes aux équipes")
return game.HttpService:JSONEncode(out)
