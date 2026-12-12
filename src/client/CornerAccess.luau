-- The central third of the lower fan is reserved in the structural mesh
-- AND the seating chart. Draw the exposed returns as part of the cut.
local Shared = game.ReplicatedStorage.PleinAxe
local Plan = require(Shared.StadiumPlan)
local S = require(Shared.Constants).Stadium
local V, R = Vector3.new, Color3.fromRGB
local rail, metal, shade, slab, light =
	R(194, 199, 192), R(70, 79, 85), R(26, 32, 36), R(160, 157, 144), R(249, 231, 173)
local cf = CFrame.Angles(0, math.pi / 4, 0)
local sin, cos = math.sin(math.pi / 12), math.cos(math.pi / 12)
local function point(x, y, d)
	return cf * V(x, y, d)
end
local function access(g, mode, tone)
	local stairs = mode == "Escalier"
	local start = Plan.radius
	local count = Plan.cutRows(mode)
	local finish = start + S.Tread * count
	local top = Plan.row(count)
	local function edge(dir, y, d)
		return point(dir * d * sin, y, d * cos)
	end
	for row = 1, count do
		local h, z = Plan.row(row)
		local a = start + z - S.Tread / 2
		local b = a + S.Tread
		for _, s in { -1, 1 } do
			local u, v = if s == -1 then a else b, if s == -1 then b else a
			g:face(edge(s, -0.4, u), edge(s, h, u), edge(s, h, v), edge(s, -0.4, v), slab)
			if not stairs then
				g:bar(edge(s, h - 0.32, a), edge(s, h - 0.32, b), 0.16, tone, 0.59)
			end
		end
		if stairs then
			-- Two half rises per tread with a high-contrast nosing.
			for j = 0, 1 do
				local u, v = a + j * S.Tread * 0.5, a + (j + 1) * S.Tread * 0.5
				local y = h - (1 - j) * S.Rise * 0.5
				local prev = if row == 1 and j == 0 then -0.24 else y - S.Rise * 0.5
				g:face(edge(-1, prev, u), edge(-1, y, u), edge(1, y, u), edge(1, prev, u), metal)
				g:face(edge(-1, y, u), edge(-1, y, v), edge(1, y, v), edge(1, y, u), slab)
				g:bar(edge(-1, y + 0.017, u), edge(1, y + 0.017, u), 0.12, light, 0.053)
			end
			g:bar(point(0, h - 0.3, a * cos), point(0, h + 1.94, a * cos), 0.13, metal)
		end
	end
	if stairs then
		g:bar(point(0, 2.38, start * cos), point(0, top + 2.18, finish * cos), 0.14, rail)
		g:bar(point(0, top, finish * cos), point(0, top + 2.18, finish * cos), 0.13, metal)
	else
		local depth = finish * cos
		local w = finish * sin
		-- A flared apron, a recessed service gate, then a short roofed passage
		-- beneath the first continuous row. The lintel never covers the pitch.
		local mouth = depth - 6.42
		local endWall = depth + 8.65
		local height = top - 1.11
		g:face(edge(-1, 0, start), edge(-1, 0, finish), edge(1, 0, finish), edge(1, 0, start), slab)
		g:face(
			point(-w, 0.022, mouth),
			point(-w, 0.022, endWall),
			point(w, 0.022, endWall),
			point(w, 0.022, mouth),
			metal
		)
		for _, s in { -1, 1 } do
			local left, right =
				if s == 1 then 5.26 else -mouth * math.tan(math.pi / 12),
				if s == 1 then mouth * math.tan(math.pi / 12) else -5.26
			g:face(
				point(left, 0, mouth),
				point(left, top, mouth),
				point(right, top, mouth),
				point(right, 0, mouth),
				slab
			)
			g:bar(point(s * 5.42, 0, mouth), point(s * 5.42, height, mouth), 0.46, tone)
			local a, b = if s == 1 then endWall else mouth, if s == 1 then mouth else endWall
			g:face(
				point(s * 5.26, 0, a),
				point(s * 5.26, height, a),
				point(s * 5.26, height, b),
				point(s * 5.26, 0, b),
				shade
			)
			g:bar(point(s * 5, 2.55, mouth), point(s * 5, 2.55, endWall), 0.12, rail)
			g:bar(point(s * 4.65, 0.054, mouth), point(s * 4.65, 0.054, endWall), 0.11, light, 0.05)
		end
		for _, s in { -1, 1 } do
			local x = mouth * math.tan(math.pi / 12) * s
			g:bar(point(x, 0, mouth), point(x, top, mouth), 0.32, metal)
			g:bar(point(5.25 * s, top, mouth), edge(s, top, finish), 0.23, metal)
		end
		g:bar(point(-7.12, top - 0.52, mouth), point(7.12, top - 0.52, mouth), 0.98, tone, 1.31)
		g:face(
			point(-w, height, endWall),
			point(-w, height, mouth),
			point(w, height, mouth),
			point(w, height, endWall),
			shade
		)
		g:face(
			point(-w, 0, endWall),
			point(-w, height, endWall),
			point(w, height, endWall),
			point(w, 0, endWall),
			shade
		)
		for k = 1, 3 do
			local d = mouth + 4 * k - 2
			g:bar(point(-2.87, height - 0.12, d), point(2.87, height - 0.12, d), 0.38, light, 0.11)
		end
		for j = 1, 9 do
			g:bar(point(-4.3, 0.73 * j, endWall - 0.14), point(4.3, 0.73 * j, endWall - 0.14), 0.19, metal, 0.65)
		end
		for k = -3, 3 do
			g:bar(point(k * 2.15, top, mouth), point(k * 2.15, top + 2.13, mouth), 0.097, metal)
		end
		for j = 0, 2 do
			g:bar(point(-7, top + 0.51 + j * 0.8, mouth), point(7, top + 0.51 + j * 0.8, mouth), 0.117, rail)
		end
	end
	-- Bridge the first uncut tread over the flat landing.
	for j = 4, 7 do
		local u, v = j / 12, (j + 1) / 12
		local function at(t)
			local pt = Plan.arc(t, top, finish - start)
			return point(
				(cf:VectorToObjectSpace(pt)).X,
				top,
				if stairs then finish * cos - 0.025 else finish * cos - 6.42
			)
		end
		g:face(at(u), Plan.arc(u, top, finish - start), Plan.arc(v, top, finish - start), at(v), slab)
	end
end
return access
