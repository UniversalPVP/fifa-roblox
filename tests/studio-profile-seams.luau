-- Studio Client. Probe the actual four roster rigs, the integrated cervical
-- surface in both LODs, the replay clone and a control outside the study.
local S = game.ReplicatedStorage.PleinAxe
local M, C, K = require(S.FootballerModel), require(S.Config), require(S.FootballerSkeleton)
local G, W, P = require(S.FootballerFaceGeometry), require(S.GarmentMesh), require(S.ClubPortraits)
local report = { samples = 0, broken = 0, players = {}, maximumAngleError = 0 }
local function meshCheck(key, far)
	local p = P.get(key)
	local t = G.traits(1, p.morph)
	G.portrait(t, p.morph, p)
	local g = W.new()
	G.build(g, t, 0.638, far)
	local n = if far then 18 else 52
	local edges = {}
	local function edge(a, b)
		local id = math.min(a, b) * 10000 + math.max(a, b)
		edges[id] = (edges[id] or 0) + 1
	end
	local rings = 0
	for i = 1, #g.points, n do
		rings += 1
		if g.points[i].p.Y > 0.25 then
			break
		end
	end
	local stop = (rings - 1) * n
	assert(rings > 10, key .. " sampled rings")
	for _, face in g.faces do
		if face[1] <= stop + n then
			edge(face[1], face[2])
			edge(face[2], face[3])
			edge(face[3], face[1])
		end
	end
	local checked = 0
	for i = 1, stop do
		local a = g.points[i]
		local b = g.points[i + n]
		local m = (i - 1) % n
		local nextIndex = if m == n - 1 then i - n + 1 else i + 1
		local function closed(u, v)
			local count = edges[math.min(u, v) * 10000 + math.max(u, v)]
			assert(count == 2, key .. " seam " .. i .. " " .. tostring(count))
		end
		if i > n then
			closed(i, nextIndex)
		end
		closed(i, i + n)
		assert(a.p.Y < b.p.Y + 0.001, key .. " folded ring " .. i .. " " .. a.p.Y .. " " .. b.p.Y)
		assert(a.normal.Magnitude > 0.01, key .. " normal " .. i)
		checked += 1
	end
	return checked
end
for i, key in { "J1390649", "J342229", "S137-07", "J418560" } do
	local club = ({ "ENC", "ENC", "POR", "WES" })[i]
	local tid
	for index, cl in C.Clubs do
		if cl.code == club then
			tid = index
		end
	end
	local team = C.newTeam("H", tid, 1, "4-3-3")
	local actor = team[({ 11, 10, 9, 10 })[i]]
	actor.matchKit = true
	local r = M.new(actor)
	local deadline = os.clock() + 6
	repeat
		task.wait()
	until (r.model:GetAttribute("SculptPending") or 0) == 0 or os.clock() > deadline
	assert(not r.model:FindFirstChild("Volume de secours", true), key .. " fallback")
	assert(
		not r.model:FindFirstChild("Cou sculpté") and r.model:GetAttribute("PortraitKey") == key,
		key .. " binding"
	)
	local record = {
		key = key,
		player = actor.name,
		near = meshCheck(key, false),
		far = meshCheck(key, true),
		hair = r.head.Coiffure:GetAttribute("Triangles"),
	}
	table.insert(report.players, record)
	M.prepareDisplay(r)
	M.stand(r, CFrame.identity, 0)
	local poses = {}
	for j, part in r.parts do
		poses[j] = part.CFrame
	end
	local clone = r.model:Clone()
	for _, model in { r.model, clone } do
		for frame = 0, 60 do
			local angle = math.pi * frame / 30
			local turn =
				CFrame.Angles(0.315 * math.cos(angle), 0.87 * math.sin(angle), 0.085 * math.sin(2 * angle))
			poses[15] = poses[1] * CFrame.new(0, 0.64, 0) * turn * require(S.AthletePose).HeadOffset
			K.update(model, poses)
			for _, name in { "Visage sculpté", "Visage distant" } do
				local face = model["Tête"][name]
				local bone = face.Base.BaseCou
				local _, err = (turn * bone.Transform):ToAxisAngle()
				report.maximumAngleError = math.max(report.maximumAngleError, math.abs(err))
				if math.abs(err) > 0.001 then
					report.broken += 1
				end
				report.samples += 1
			end
		end
	end
	clone:Destroy()
	r.model:Destroy()
	if i == 1 then
		local unbound = table.clone(team[1])
		unbound.portraitId = nil
		local control = M.new(unbound).model
		assert(
			control:FindFirstChild("Cou sculpté")
				and not control["Tête"]["Visage sculpté"]:FindFirstChild("BaseCou", true),
			"Control neck changed"
		)
		report.control = team[1].name
		control:Destroy()
	end
end
assert(report.broken == 0, "neck drift")
return report
