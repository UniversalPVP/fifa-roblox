-- Client during live play, once all 10 guest kits are visible.
local shared = game.ReplicatedStorage.PleinAxe
local records = require(shared.LegendYears).bySlot
local seen, result = {}, {}
local rigs = game.CollectionService:GetTagged("PleinAxeMatchRig")
for _, m in rigs do
	local uid = m:GetAttribute("Look_portraitId")
	if m:IsDescendantOf(workspace) and type(uid) == "string" and string.match(uid, "^VLG%-") then
		local n = m:GetAttribute("Number")
		local rec = assert(records[n], uid)
		assert(uid == rec.uid and not seen[uid] and rec.name == m:GetAttribute("DisplayName"), uid)
		assert(m:GetAttribute("KitReady") and m:GetAttribute("PortraitKey") == uid, uid)
		local near, far, visible = 0, 0, 0
		local pos = {}
		for _, p in m:GetDescendants() do
			assert(p.Name ~= "Volume de secours", uid)
			if p:GetAttribute("PortraitLayer") then
				near += 1
			elseif p:GetAttribute("BroadcastLayer") then
				far += 1
			end
			if (p:GetAttribute("PortraitLayer") or p:GetAttribute("BroadcastLayer")) and p.Transparency < 1 then
				visible += 1
			end
			local i = p:GetAttribute("PoseIndex")
			if i then
				pos[i] = p
			end
		end
		assert(#pos == 15 and near == 4 and far == 2, uid)
		local out =
			{ id = uid, name = rec.name, near = near, far = far, visible = visible, stride = 0, distance = 0 }
		table.insert(result, out)
		seen[uid] = {
			parts = pos,
			origin = pos[1].Position,
			left = pos[1].CFrame:PointToObjectSpace(pos[10].Position),
			out = out,
		}
	end
end
assert(#result == 10, tostring(#result))
for _ = 1, 45 do
	task.wait(0.08)
	for _, item in seen do
		local p, out = item.parts, item.out
		local foot = p[1].CFrame:PointToObjectSpace(p[10].Position)
		out.stride = math.max(out.stride, (foot - item.left).Magnitude)
		out.distance = math.max(out.distance, (p[1].Position - item.origin).Magnitude)
	end
end
table.sort(result, function(a, b)
	return a.id < b.id
end)
return game.HttpService:JSONEncode(result)
