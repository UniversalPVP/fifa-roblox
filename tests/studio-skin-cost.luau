-- Client, paused match after studio-gait-samples on the server. Alternate real frames,
-- independent of pose culling. Never show the benchmark poses to the player.
-- For paired trials, add the two module sources as local functions above this
-- file, then pass both the same script reference. See docs/SOCCER_05.md.
local module = game.ReplicatedStorage.PleinAxe.FootballerSkeleton
local previous = nil
local S = require(module)
local field = workspace.PleinAxeArena.Footballers
local rigs = field:GetChildren()
local keys = {}
for _, n in { 108, 121, 233, 251, 335, 342, 373, 398 } do
	local raw = game.ReplicatedStorage.StrideQA287:WaitForChild("gait" .. n, 3).Value
	local str = raw:gsub("..", function(d)
		return string.char(tonumber(d, 16))
	end)
	local f = {}
	for j = 1, 15 do
		local x, y, z, a, b, c, d, e, g, h, k, l = string.unpack("<ffffffffffff", str, (j - 1) * 48 + 1)
		f[j] = CFrame.new(x, y, z, a, b, c, d, e, g, h, k, l)
	end
	table.insert(keys, f)
end
assert(#rigs == 22, "Équipe incomplète")
for _, m in rigs do
	assert(m:GetAttribute("KitReady") and m:FindFirstChild("Bassin", true), m.Name)
end
local function test(solver)
	local times = {}
	for i = 1, 252 do
		local f = keys[1 + (i - 1) % #keys]
		local t = os.clock()
		for _, m in rigs do
			solver.update(m, f)
		end
		if i > 12 then
			table.insert(times, 1000 * (os.clock() - t))
		end
	end
	table.sort(times)
	return { median = times[120], p95 = times[228], p99 = times[238] }
end

local function measure()
	if not previous then
		local result = test(S)
		result.n, result.players = 240, #rigs
		return result
	end
	local r = { before = {}, after = {}, bones = 0, err = 0 }
	for i = 1, 6 do
		if i % 2 == 1 then
			r.before[i] = test(previous)
			r.after[i] = test(S)
		else
			r.after[i] = test(S)
			r.before[i] = test(previous)
		end
	end
	for _, model in rigs do
		local list = {}
		for _, bone in model:GetDescendants() do
			if bone:IsA("Bone") then
				table.insert(list, bone)
			end
		end
		local expected = {}
		for i, f in keys do
			previous.update(model, f)
			local transforms = {}
			for _, bone in list do
				transforms[bone] = bone.Transform
			end
			expected[i] = transforms
		end
		for i, f in keys do
			local transforms = expected[i]
			S.update(model, f)
			for _, bone in list do
				r.bones += 1
				if not transforms[bone]:FuzzyEq(bone.Transform, 0.0005) then
					r.err += 1
				end
			end
		end
	end

	return r
end
local ok, result = pcall(measure)
for _, model in rigs do
	S.update(model)
end
assert(ok, tostring(result))
return result
