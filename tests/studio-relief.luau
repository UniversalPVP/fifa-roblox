-- Client. Inspect the actual vertices before upload, including the animated
-- eyelids/iris. A different cache key alone does not count as a visible edit.
local S = game.ReplicatedStorage.PleinAxe
local D, G, W = require(S.PlayerDesign), require(S.FootballerFaceGeometry), require(S.GarmentMesh)
local P = require(S.ClubPortraits)
local sample = D.defaults()
local results = { steps = 0, pairs = 0, rejected = 0, recipes = 0, minDelta = math.huge }
local function build(d)
	local traits = G.traits(1, d)
	traits.sculpt, traits.fuzz, traits.stache = true, 1, 1
	traits.complexion = Color3.fromRGB(193, 140, 110)
	local points = {}
	for _, draw in { G.build, G.relief, G.features } do
		local item = W.new()
		draw(item, traits, 0.638)
		for _, point in item.points do
			local p = point.p
			if point.axis then
				assert(
					item.axes[point.axis] and point.weight >= 0 and point.weight <= 1,
					"Influence invalide sur " .. point.axis .. " : " .. tostring(point.weight)
				)
			end
			assert(p.Magnitude < 0.54, "Sommet non fini ou hors de la tête")
			table.insert(points, p)
		end
	end
	return points, traits
end
local v1 = D.encode(sample)
local p, s = D.trade(sample, 1)
for _, f in D.relief do
	local key = f[1]
	for i = 1, 21 do
		sample[key] = i
		local code = D.encode(sample)
		local copy = assert(D.decode(code))
		local a, b = D.trade(copy, 1)
		assert(copy[key] == i and D.encode(copy) == code and p == a and b == s, key)
		assert(if i == 11 then code == v1 else code:sub(1, 1) == "4", key)
		results.steps += 1
	end
	local code = D.encode(sample)
	for _, bad in
		{ code .. "K", code:sub(1, -2), code:sub(1, -2) .. "V", code:sub(1, -2) .. "@", "3" .. code:sub(2) }
	do
		assert(not D.decode(bad), key)
		results.rejected += 1
	end
	for _, bad in { 0, 22, 3.2, false, "a" } do
		sample[key] = bad
		assert(not D.encode(sample), key)
		results.rejected += 1
	end
	sample[key] = 1
	local low, left = build(sample)
	sample[key] = 21
	local high, right = build(sample)
	assert(#low == #high and left.lineKey ~= right.lineKey, key)
	local delta = 0
	for j, v in low do
		delta = math.max(delta, (v - high[j]).Magnitude)
	end
	assert(delta > 0.0004, key .. " sans effet")
	results.minDelta = math.min(results.minDelta, delta)
	results.pairs += 1
	sample[key] = 11
	task.wait()
end
for _, n in { 1, 21 } do
	for _, field in D.relief do
		sample[field[1]] = n
	end
	for _, group in D.groups do
		for _, field in group[2] do
			if not field.external and not field[3] then
				sample[field[1]] = n
			end
		end
	end
	build(sample)
end
local catalogue = P.catalogue()
for id in catalogue do
	local recipe = P.get(id)
	local traits = G.traits(1, recipe.morph)
	G.portrait(traits, recipe.morph, recipe)
	assert(traits.lineKey and traits.surfaceKey and traits.hairKey, id)
	results.recipes += 1
	if results.recipes % 96 == 0 then
		task.wait()
	end
end
return results
