-- Studio Client. Two fixed starting XIs. Sum active wide-view layers separately.
local S = game.ReplicatedStorage.PleinAxe
local M, C = require(S.FootballerModel), require(S.Config)
local out = { total = 0, wide = 0, hair = 0, boots = 0, arms = 0, failed = 0, n = 0 }
local start = os.clock()
for i = 1, 2 do
	for _, a in C.newTeam(if i == 1 then "H" else "A", i, 1, "4-3-3") do
		a.matchKit = true
		local m = M.new(a).model
		local t = os.clock()
		repeat
			task.wait()
		until (m:GetAttribute("SculptPending") or 0) == 0 or os.clock() - t > 5
		if (m:GetAttribute("SculptPending") or 0) > 0 or m:FindFirstChild("Volume de secours", true) then
			out.failed += 1
		end
		for _, p in m:GetDescendants() do
			if p:IsA("MeshPart") then
				local tri = p:GetAttribute("Triangles")
				out.total += tri
				if not p:GetAttribute("PortraitLayer") then
					out.wide += tri
				end
				if p.Name == "Chaussure à crampons" then
					out.boots += tri
				end
				if p.Name == "Coupe distante" then
					out.hair += tri
				end
				if p.Name == "Bras continu" or p.Name == "Main sous manche" then
					out.arms += tri
				end
				out.n += 1
			end
		end
		m:Destroy()
	end
end
out.elapsed = os.clock() - start
return game.HttpService:JSONEncode(out)
