-- Studio client. Use roster IDs, not hairstyle selectors. Ratios are
-- regression measurements of these meshes, not a population-wide ideal.
local S = game.ReplicatedStorage.PleinAxe
local C, F = require(S.Config), require(S.FootballerModel)
local G, W, P = require(S.FootballerFaceGeometry), require(S.GarmentMesh), require(S.ClubPortraits)
local Face = require(S.FootballerFace)
local out = {}
local function inspect(r, id)
	local p = P.get(id)
	local t = G.traits(1, p.morph)
	G.portrait(t, p.morph, p)
	t.complexion = p.skin
	local g = W.new()
	local factor = 0.638
	G.build(g, t, factor, false)
	local chin = g.points[52 * 8 + 1].p
	local eye = g.warp(Vector3.new(0, t.y, 0) * factor).Y
	local mouth = g.warp(Vector3.new(0, t.lip, 0) * factor).Y
	local width = 0
	for i, pt in g.points do
		if i > 52 * 42 then
			break
		end
		if math.abs(pt.p.Y - eye) < 0.05 then
			width = math.max(width, 2 * math.abs(pt.p.X))
		end
	end
	assert(width > 0 and eye > mouth and mouth > chin.Y, id .. " landmarks")
	local summary = {
		id = id,
		chinY = chin.Y,
		faceWidth = width,
		eyeToChin = (eye - chin.Y) / width,
		mouthToChin = (mouth - chin.Y) / width,
		expressions = {},
	}
	local skin = W.new()
	G.relief(skin, t, factor)
	local lips = {}
	for _, point in skin.points do
		if point.axis == "Levre" or point.axis == "Sourire" then
			assert(point.weight >= 0 and point.weight <= 1, id .. " lip weight")
			table.insert(lips, point)
		end
	end
	local cols = 31
	local rows = #lips / cols
	assert(rows == 18, id .. " lip grid changed")
	F.prepareDisplay(r)
	F.stand(r, CFrame.identity, 0)
	local layer = r.head["Paupières et lèvres"]
	local detail = r.head.Expression
	local invScale = 1 / r.model:GetScale()
	for _, m in { "focus", "effort", "protest", "satisfied", "disappointed" } do
		Face.expression(r.head, m)
		Face.step(r.head, 1, 1 / 60, nil, true)
		local dy = {}
		for _, axis in { "Levre", "Sourire" } do
			local offset = layer.Base[axis].Transform.Position.Y
			assert(math.abs(offset - detail.Base[axis].Transform.Position.Y) < 0.00001, id .. " split expression")
			dy[axis] = offset * invScale
		end
		local function sample(row, j)
			local pt = lips[(row - 1) * cols + j]
			return pt.p.Y + dy[pt.axis] * pt.weight
		end
		local checks = 0
		for j = 2, cols - 1 do
			for i = 2, rows do
				assert(
					sample(i, j) > sample(i - 1, j) - 0.00001,
					id .. " inverted lip " .. m .. " " .. j .. "/" .. i
				)
				checks += 1
			end
		end
		local gap = sample(10, 16) - sample(9, 16)
		if m ~= "focus" then
			assert(gap > summary.expressions.focus.gap, id .. " frozen " .. m)
		end
		summary.expressions[m] = { gap = gap, checks = checks }
	end
	return summary
end
for i, id in { "J1390649", "J342229", "S137-07", "J418560" } do
	local club = ({ "ENC", "ENC", "POR", "WES" })[i]
	local tid
	for idx, cl in C.Clubs do
		if cl.code == club then
			tid = idx
		end
	end
	assert(tid, "Équipe manquante")
	local actor = C.newTeam("H", tid, 1, "4-3-3")[({ 11, 10, 9, 10 })[i]]
	actor.matchKit = true
	local r = F.new(actor)
	local model = r.model
	local start = os.clock()
	repeat
		task.wait()
	until (model:GetAttribute("SculptPending") or 0) == 0 or os.clock() - start > 4
	local uid = model:GetAttribute("PortraitKey")
	assert(
		uid == id
			and (model:GetAttribute("SculptPending") or 0) == 0
			and not model:FindFirstChild("Volume de secours", true),
		id
	)
	out[i] = inspect(r, id)
	model:Destroy()
end
return out
