-- Studio client. Use roster IDs, not hairstyle selectors. Ratios are
-- regression measurements of these meshes, not a population-wide ideal.
local S = game.ReplicatedStorage.PleinAxe
local C, F = require(S.Config), require(S.FootballerModel)
local G, W, P = require(S.FootballerFaceGeometry), require(S.GarmentMesh), require(S.ClubPortraits)
local Face = require(S.FootballerFace)
local out = {}
-- Intersect the longitudinal edges with fixed head-space planes. The
-- rows turn upward at the ear, so taking the widest vertex in one row
-- would compare different heights. Exclude ears and separate detail.
local function section(g, n, level, id)
	local lo, hi = math.huge, -math.huge
	local front, back = math.huge, -math.huge
	local count = 0
	for j = 1, n do
		for k = j, #g.points - n, n do
			local a, b = g.points[k].p, g.points[k + n].p
			if a.Y <= level and b.Y > level then
				local p = a:Lerp(b, (level - a.Y) / (b.Y - a.Y))
				lo, hi = math.min(lo, p.X), math.max(hi, p.X)
				front, back = math.min(front, p.Z), math.max(back, p.Z)
				count += 1
				break
			end
		end
	end
	assert(count == n and hi > lo and back > front, id .. " incomplete section at " .. level)
	return { width = hi - lo, depth = back - front, front = front }
end
-- Compare the chin with the throat in the sagittal plane, independently
-- of jaw breadth. The posterior skull must not affect these measures.
local function profile(g, n, bands, id)
	-- Fixed depths under the chin expose a filled-in throat even when
	-- the most prominent point of the jaw hasn't moved.
	local function underside(z)
		for i = 1, n * 12, n do
			local p, q = g.points[i].p, g.points[i + n].p
			if p.Z >= z and q.Z < z then
				return p:Lerp(q, (z - p.Z) / (q.Z - p.Z)).Y
			end
		end
		error(id .. " missing chin at " .. z)
	end
	local throat = section(g, n, -0.256, id)
	local pad = section(g, n, -0.20, id)
	local reach = throat.front - pad.front
	assert(reach > 0, id .. " chin behind throat")
	return {
		reach = reach,
		underChinY = underside(-0.100),
		slope = (underside(-0.16) - underside(-0.10)) / 0.06,
		breadth = bands.jaw.width / bands.cheekbone.width,
		taper = bands.chin.width / bands.jaw.width,
	}
end
local function silhouette(g, n, id)
	local bands = {}
	for label, y in { cheekbone = -0.043, cheek = -0.088, jaw = -0.132, chin = -0.174, neck = -0.245 } do
		bands[label] = section(g, n, y, id)
	end
	return bands
end
-- Cross the two extremes of the cheek, jaw and neck controls. A smaller
-- neck must not taper the cheek, and jaw edits must still move the mesh.
local function variations(p, id, factor)
	local reference = table.clone(p)
	reference.baseMorph = p.morph
	local shapes = {}
	local maxDrift = 0
	for index = 0, 7 do
		local d = table.clone(p.morph)
		d.cheek = if bit32.btest(index, 1) then 21 else 1
		d.jaw = if bit32.btest(index, 2) then 21 else 1
		d.neck = if bit32.btest(index, 4) then 21 else 1
		local t = G.traits(1, d)
		G.portrait(t, d, reference)
		local near, wide = W.new(), W.new()
		G.build(near, t, factor, false)
		G.build(wide, t, factor, true)
		local a, b = silhouette(near, 52, id), silhouette(wide, 18, id)
		for name, band in a do
			maxDrift = math.max(maxDrift, math.abs(1 - b[name].width / band.width))
		end
		shapes[index] = a
		if index >= 4 then
			local slim = shapes[index - 4]
			assert(slim.neck.width < a.neck.width, id .. " neck control")
			assert(math.abs(slim.cheek.width - a.cheek.width) < 0.001, id .. " cheek follows neck")
		end
		if bit32.btest(index, 2) then
			assert(shapes[index - 2].jaw.width < a.jaw.width, id .. " jaw control")
		end
		if bit32.btest(index, 1) then
			assert(shapes[index - 1].cheek.width < a.cheek.width, id .. " cheek control")
		end
	end
	assert(maxDrift < 0.05, id .. " silhouette pop " .. maxDrift)
	return { cases = 8, maxWidthDrift = maxDrift }
end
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
	local wide = W.new()
	G.build(wide, t, factor, true)
	summary.close = silhouette(g, 52, id)
	summary.far = silhouette(wide, 18, id)
	summary.profile = profile(g, 52, summary.close, id)
	summary.farProfile = profile(wide, 18, summary.far, id)
	assert(math.abs(summary.profile.reach - summary.farProfile.reach) < 0.012, id .. " profile pop")
	assert(math.abs(summary.profile.underChinY - summary.farProfile.underChinY) < 0.010, id .. " throat pop")
	summary.variations = variations(p, id, factor)
	local skin = W.new()
	G.relief(skin, t, factor)
	local details = W.new()
	G.features(details, t, factor)
	local colors = 0
	for _, layer in { g, wide, skin, details } do
		for i, point in layer.points do
			local c = point.shade
			if typeof(c) == "Color3" then
				assert(math.min(c.R, c.G, c.B) >= 0 and math.max(c.R, c.G, c.B) <= 1, id .. " colour " .. i)
				colors += 1
			end
		end
	end
	summary.colors = colors
	local lips = {}
	for _, point in skin.points do
		if point.axis == "Levre" or point.axis == "Sourire" then
			assert(point.weight >= 0 and point.weight <= 1, id .. " lip weight")
			table.insert(lips, point)
		end
	end
	local cols = 53
	local rows = #lips / cols
	assert(rows == 20, id .. " lip grid changed")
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
		local gap = sample(11, 27) - sample(10, 27)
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
-- Authored contrasts, not a standard applied to the rest of the roster.
-- Uniform scaling of one head could pass all absolute size checks.
local a, b, c, d = out[1], out[2], out[3], out[4]
for _, r in out do
	assert(r.profile.slope > 0 and r.profile.slope < 0.21, r.id .. " chin / throat arc")
end
assert(b.profile.breadth > d.profile.breadth + 0.02, "ENC10 jaw lost its width relative to the cheekbones")
assert(d.eyeToChin > b.eyeToChin + 0.022, "WES10 lower face is too short relative to ENC10")
assert(c.profile.breadth > a.profile.breadth + 0.045, "POR09 and ENC11 jaw contours converged")
assert(c.profile.reach > a.profile.reach + 0.004, "POR09 and ENC11 chin profiles converged")
return out
