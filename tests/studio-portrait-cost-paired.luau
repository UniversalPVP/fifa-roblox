-- Client. Same local witness as studio-portrait-duo, after warming both
-- variants. Element 1 is synchronous creation, element 2 includes waits.
local function take(S)
	local M, C = require(S.FootballerModel), require(S.Config)
	local t = {}
	for i = 1, 2 do
		for _, a in C.newTeam(if i == 1 then "H" else "A", i, 1, "4-3-3") do
			a.matchKit = true
			table.insert(t, a)
		end
	end
	return function(i)
		local start = os.clock()
		local m = M.new(t[i]).model
		local sync = os.clock() - start
		repeat
			task.wait()
		until (m:GetAttribute("SculptPending") or 0) == 0 or os.clock() - start > 6
		assert(
			not m:FindFirstChild("Volume de secours", true) and (m:GetAttribute("SculptPending") or 0) == 0,
			"Géométrie incomplète"
		)
		m:Destroy()
		return { sync, os.clock() - start }
	end
end
local old, new = take(game.ReplicatedStorage.Temoin252), take(game.ReplicatedStorage.PleinAxe)
local t = { old = { 0, 0 }, new = { 0, 0 } }
for i = 1, 22 do
	for _, k in (if i % 2 == 0 then { "new", "old" } else { "old", "new" }) do
		local time = if k == "old" then old(i) else new(i)
		for j = 1, 2 do
			t[k][j] += time[j]
		end
	end
end
return t
