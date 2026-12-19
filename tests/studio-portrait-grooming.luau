-- Client or server, Studio Play. Check the actual geometry and the saved
-- overrides on representative crops and on the complete avatar catalogue.
local S = game.ReplicatedStorage.PleinAxe
local P = require(S.ClubPortraits)
local G = require(S.FootballerFaceGeometry)
local Mesh = require(S.GarmentMesh)
local fit = require(S.PortraitFit)
local edits = require(S.PortraitEdits)
local stats = {
	identities = 0,
	haircuts = {},
	moustaches = {},
	beards = {},
	sampled = 0,
	lipTests = 0,
	minEarProjection = 1,
	maxEarProjection = 0,
	maxFeatures = 0,
	maxRelief = 0,
	minChinTone = 1,
}
local function increment(t, k)
	t[k] = (t[k] or 0) + 1
end
local seen = {}
local function inspect(p)
	if seen[p.uid] then
		return
	end
	seen[p.uid] = true
	local t = G.clubHead(1, p.morph, p)
	t.complexion = p.skin
	assert(t.sections and t.fuzz == p.morph.beard and t.stache == p.morph.stache, p.uid)
	local shell = Mesh.new()
	G.build(shell, t, 0.638, false)
	local edge = 0
	local chin = 1
	for i = 1, shell.earStart - 1 do
		local pt = shell.points[i]
		local c = pt.shade
		if pt.p.Y < -0.175 and pt.p.Z < -0.135 and math.abs(pt.p.X) < 0.025 then
			chin = math.min(chin, if type(c) == "number" then c else c.R)
		end
		if pt.p.Y > -0.085 and pt.p.Y < 0.034 then
			edge = math.max(edge, math.abs(pt.p.X))
		end
	end
	if t.fuzz >= 3 then
		-- A light beard cannot be held to a dark beard's red channel.
		-- Compare with the clean-shaven surface of this exact player.
		local shaved = table.clone(t)
		shaved.fuzz = 1
		local control = Mesh.new()
		G.build(control, shaved, 0.638, false)
		local painted = 0
		for i = 1, shell.earStart - 1 do
			local p1 = shell.points[i]
			if p1.p.Y < -0.175 and p1.p.Z < -0.135 and math.abs(p1.p.X) < 0.025 then
				local unshaded = control.points[i].shade
				local old = if type(unshaded) == "number" then unshaded else unshaded.R
				local color = if type(p1.shade) == "number" then p1.shade else p1.shade.R
				if old - color > 0.28 * math.max(0.10, old - t.whisker.R) then
					painted += 1
				end
			end
		end
		assert(painted >= 3, p.uid .. " beard pigment " .. painted)
		stats.minChinTone = math.min(stats.minChinTone, chin)
	end
	local relief = Mesh.new()
	G.relief(relief, t, 0.638)
	local low, high = 0, 0
	for i = shell.earStart, #shell.points do
		local pt = shell.points[i]
		low, high = math.min(low, pt.p.X), math.max(high, pt.p.X)
	end
	local out = math.min(-low, high) - edge
	stats.minEarProjection = math.min(stats.minEarProjection, out)
	stats.maxEarProjection = math.max(stats.maxEarProjection, math.max(high, -low) - edge)
	assert(out > 0 and out < 0.068, p.uid .. " ear " .. out)
	local features = Mesh.new()
	G.features(features, t, 0.638)
	if t.stache > 1 then
		local original = table.clone(t)
		original.stache = 1
		local control = Mesh.new()
		G.features(control, original, 0.638)
		local margin = #features.points - #control.points
		assert(margin > 0, p.uid .. " upper lip")
		local lip = features.warp(Vector3.new(0, t.lip, 0) * 0.638).Y
		local ink = 0
		for i = 1, margin do
			local pt = features.points[i]
			if pt.p.Y > lip and pt.shade.R < t.complexion.R * 0.65 then
				ink += 1
			end
		end
		assert(ink > 8, p.uid .. " invisible pigment " .. ink)
		stats.lipTests += 1
	end
	stats.maxFeatures = math.max(stats.maxFeatures, #features.faces)
	stats.maxRelief = math.max(stats.maxRelief, #relief.faces)
	assert(#features.faces < 20000 and #relief.faces < 20000, p.uid)
	stats.sampled += 1
end
for _, id in { "J1004725", "J581669", "J766583", "J912110", "J1108696", "J107574" } do
	inspect(assert(P.get(id), id))
end
local all = P.catalogue()
local combos = {}
for uid in all do
	local p = P.get(uid)
	local d = p.morph
	assert(p.cut >= 1 and p.cut <= 120 and d.stache >= 1 and d.stache <= 3 and d.beard >= 1 and d.beard <= 4, uid)
	increment(stats.haircuts, tostring(p.cut))
	increment(stats.beards, d.beard)
	increment(stats.moustaches, d.stache)
	stats.identities += 1
	local packed = fit[uid]
	if packed then
		local patch = edits[uid] or {}
		local cut = tonumber(packed:sub(1, 2), 16)
		local stache, beard = packed:byte(3) - 48, packed:byte(4) - 48
		local expected = if p.fitHair then p.fitHair.cut else patch.cut or cut
		assert(#packed == 21 and (expected == 0 or p.cut == expected), uid)
		assert(stache == 0 or d.stache == (patch.stache or stache), uid)
		assert(beard == 0 or d.beard == (patch.beard or beard), uid)
		local class = d.beard * 10 + d.stache
		if not combos[class] then
			inspect(p)
			combos[class] = true
		end
	end
	if stats.identities % 400 == 0 then
		task.wait()
	end
end
local x = P.get("J1004725")
assert(x.morph.beard == 4 and x.morph.stache == 3, "J1004725")
assert(stats.identities == 3967 and stats.lipTests > 0, "coverage")
return stats
