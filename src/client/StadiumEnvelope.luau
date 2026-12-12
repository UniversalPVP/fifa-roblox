-- Shared section through the straight bays and the four turns.
-- Parameter t runs from the left joint to the right joint, z starts at the front barrier.
local Shared = game:GetService("ReplicatedStorage").PleinAxe
local S = require(Shared.Constants).Stadium
local Plan = require(Shared.StadiumPlan)
local Mesh = require(script.Parent.VenueMesh)
local V, R = Vector3.new, Color3.fromRGB
local zinc, white, steel, ink = R(167, 176, 179), R(228, 232, 224), R(76, 88, 102), R(25, 36, 49)
local stone, seatwall, glass = R(142, 142, 133), R(81, 87, 89), R(51, 78, 97)
local fascia = { R(29, 79, 156), R(122, 38, 34), R(168, 44, 32), R(26, 42, 68) }
local function straight(t, y, z)
	return V((t - 0.5) * S.Bay, y, z)
end
-- A course in section travels up on its inner face, outwards across its top.
local function strip(g, p, a, b, y, z, h, d, color)
	g:face(p(a, y, z), p(a, h, d), p(b, h, d), p(b, y, z), color)
end
local function section(g, p, a, b, path)
	for j = 2, #path do
		local u, v = path[j - 1], path[j]
		strip(g, p, a, b, u[1], u[2], v[1], v[2], v[3])
	end
end

local access = require(script.Parent.CornerAccess)
local Bay = require(script.Parent.ArchitecturalBay)
local function turn(g, id, rows, mode)
	access(g, mode, fascia[id])
	local p = Plan.arc
	local step = S.Tread
	local top = select(1, Plan.row(rows))
	local short = rows == S.Rows
	local wall = if id == 4 then 58.75 else 45
	for i = 1, 12 do
		local a, b = (i - 1) / 12, i / 12
		local function line(y, z, h, d, color)
			strip(g, p, a, b, y, z, h, d, color)
		end
		local cut = i >= 5 and i <= 8
		local y0, z0 = -0.5, 0
		for r = 1, rows do
			local y, z = Plan.row(r)
			local front = z - step / 2
			if cut and r <= Plan.cutRows(mode) then
				y0, z0 = y, z + step / 2
				continue
			end
			if r == S.Rows + 1 then
				line(y0, z0, y0, front, stone)
				local function concourse(x, yOffset, d)
					return p(a + (b - a) * x / 5.8, yOffset + y0, front - 0.73 + d)
				end
				if cut and mode == "Escalier" and (i == 6 or i == 7) then
					-- Access to the balcony lobby below the first row of the next tier.
					Bay.opening(g, concourse, 5.8, 17.92 - y0, "Porte", stone, 1.82, i)
					g:bar(p(a, 17.62, front - 0.84), p(b, 17.62, front - 0.84), 0.32, white, 0.16)
				else
					Bay.opening(g, concourse, 5.8, 17.92 - y0, "Bureau", seatwall, 0.53, i)
				end
				section(g, p, a, b, {
					{ 17.92, front },
					{ 17.92, 24.7, steel },
					{ 19.04, 24.7, fascia[id] },
					{ 19.04, 25.15, zinc },
					{ y, 25.15, ink },
					{ y, front, stone },
				})
				g:bar(p(a, y0, 27.28), p(a, 17.92, 27.28), 0.16, zinc)
			elseif r == S.Rows + S.Upper + 1 then
				line(y0, z0, y0, front, stone)
				line(y0, front, y, front, glass)
				line(28.8, 43.25, 29.4, 43.25, white)
				line(29.4, 43.25, 29.4, front, zinc)
			else
				line(y0, front, y, front, if r == 1 then zinc else seatwall)
			end
			line(y, front, y, z + step / 2, stone)
			local count = Plan.turnBays(r)
			if i == 1 then
				for aisle = 1, count - 1 do
					local t = aisle / count
					g:bar(p(t, y, z), p(t, y + 2.35, z), 0.084, zinc)
					g:bar(
						p(t, y + 2.35 - S.Rise * 0.5, front),
						p(t, y + 2.35 + S.Rise * 0.5, z + step / 2),
						0.093,
						white
					)
				end
			end
			y0, z0 = y, z + step / 2
		end
		line(top, z0, top, wall, steel)
		line(top, wall, -0.5, wall, steel)
		if not cut then
			line(0.35, -0.2, 2.1, -0.2, fascia[id])
			g:bar(p(a, 2.23, -0.27), p(b, 2.23, -0.27), 0.13, zinc)
			g:bar(p(a, 0, -0.27), p(a, 2.23, -0.27), 0.12, zinc)
		end
		if short and cut then
			-- Separate the landing from the service walkway behind the south bank.
			for j = 0, 2 do
				g:bar(p(a, top + 0.51 + j * 0.8, 29), p(b, top + 0.51 + j * 0.8, 29), 0.105, zinc)
			end
			g:bar(p(a, top, 29), p(a, top + 2.18, 29), 0.116, steel)
		end
		if short then
			-- The upper end stands terminate against a solid stepped cheek.
			for r = S.Rows + 1, S.Rows + S.Upper do
				local h, d = Plan.row(r)
				for _, k in { a == 0 and 0 or -1, b == 1 and 1 or -1 } do
					if k >= 0 then
						local l = if k == 0 then -1 else 1
						g:face(
							p(k, top, d - l * step / 2),
							p(k, h, d - l * step / 2),
							p(k, h, d + l * step / 2),
							p(k, top, d + l * step / 2),
							stone
						)
					end
				end
			end
		end
	end
end

local function elevation(id, kind, t)
	if id == 4 then
		return 47.8
	end
	if id == 3 then
		return 36
	end
	if kind == "Sud" then
		return 24
	end
	if kind == "Est" or kind == "Ouest" then
		local u = if kind == "Est" then t else 1 - t
		return 24 + 13 * math.min(1, u * 1.35)
	end
	return 37
end

local function roof(g, id, kind, curved, glazing)
	local crown = id == 4
	local dock = id == 3
	local n = if not curved then 4 elseif dock then 4 else 12
	local p = if curved then Plan.arc else straight
	local last = if crown then 63 else 49
	local tip = if crown then -6 elseif dock then -3 else -1
	local lip = if crown then 10 elseif dock then 6 else 3.8
	local function y(t, z)
		local u = (z - tip) / (last - tip)
		local camber = if crown then 5.2 * math.sin(math.pi * u) else 0
		return elevation(id, kind, t) + camber - u * (if crown then 2.8 else 1.8)
	end
	local function point(t, z, h)
		return p(t, y(t, z) + h, z)
	end
	local function bottom(t, z)
		return point(
			t,
			z,
			-1.15 - (if crown then 3.75 * math.sin(math.pi * (z - tip) / (last - tip)) else (z - tip) * 0.062)
		)
	end
	local tone = if crown then steel elseif dock then white else zinc
	local bays = if crown then 9 else 7
	for i = 1, n do
		local a, b = (i - 1) / n, i / n
		if glazing then
			local u, v, w, x =
				point(a, tip, -0.14), point(a, lip, -0.14), point(b, lip, -0.14), point(b, tip, -0.14)
			g:face(u, v, w, x, white)
			g:face(x, w, v, u, white)
			continue
		end
		if crown then
			g:bar(point(a, tip, -2.62), point(b, tip, -2.62), 0.325, steel)
			g:bar(point(a, tip, -2.62), point(b, tip, -0.85), 0.11, zinc)
			g:bar(point(a, tip, -2.62), point(a, lip, -0.31), 0.125, white)
		elseif dock then
			-- Transverse underslung triangulation below the photovoltaic roof.
			for j = 1, 3 do
				local depth = lip + j * 11
				g:bar(bottom(a, depth), bottom(b, depth), 0.18, white)
				g:bar(point(a, depth, -0.37), bottom(b, depth), 0.14, steel)
			end
		end
		-- Lapped standing seams, soffit, drainage upstand and an independent inner ring.
		for j = 1, bays do
			local z = lip + (last - lip) * (j - 1) / bays
			local d = lip + (last - lip) * j / bays
			local color = if dock then R(61, 76, 92) elseif (i + j) % 3 == 0 then tone:Lerp(ink, 0.055) else tone
			g:face(point(a, z, 0), point(a, d, 0), point(b, d, 0), point(b, z, 0), color)
			g:face(
				point(a, d, -0.29),
				point(a, z, -0.29),
				point(b, z, -0.29),
				point(b, d, -0.29),
				if crown then R(101, 114, 128) else zinc
			)
			g:bar(point(a, z, 0.05), point(a, d, 0.05), 0.11, if dock then zinc else tone)
			if dock or j % 2 == 1 then
				g:bar(point(a, z, 0.055), point(b, z, 0.055), 0.105, zinc)
			end
			if j % 2 == 1 then
				g:bar(point(a, d, -0.45), point(b, d, -0.45), 0.23, steel)
			end
		end
		for _, z in { tip, lip, last } do
			g:bar(point(a, z, -0.29), point(b, z, -0.29), 0.39, if z == tip then white else zinc, 0.68)
		end
		g:bar(point(a, tip, -0.91), point(b, tip, -0.91), 0.22, ink, 0.44)
		g:bar(point(a, last, -1.36), point(b, last, -1.36), 0.31, steel, 1.97)
		-- A porous daylight strip, with a folded aluminium nosing in front of it.
		for j = 0, 2 do
			local t = a + (b - a) * j / 3
			g:bar(point(t, tip, -0.11), point(t, lip, -0.11), 0.18, white, 0.28)
		end
		if i % 2 == 1 or curved and n == 4 then
			local segments = if crown then 10 else 8
			for j = 1, segments do
				local z = tip + (last - tip) * (j - 1) / segments
				local d = tip + (last - tip) * j / segments
				local u, v = point(a, z, -0.32), point(a, d, -0.32)
				local f, h = bottom(a, z), bottom(a, d)
				g:bar(f, h, if crown then 0.21 else 0.31, white)
				g:bar(
					if j % 2 == 1 then u else f,
					if j % 2 == 1 then h else v,
					0.155,
					if dock then white else zinc
				)
				if crown then
					g:bar(u, v, 0.31, white)
				end
			end
		end
	end
	if not curved and not glazing then
		for _, t in { 0.3, 0.7 } do
			g:bar(bottom(t, tip), point(t, tip, -2.16), 0.14, steel)
		end
		g:bar(point(0.24, tip, -1.96), point(0.76, tip, -1.96), 0.54, ink, 1.12)
		for j = 0, 11 do
			local t = 0.264 + j * 0.043
			g:bar(point(t - 0.017, tip - 0.3, -1.95), point(t + 0.017, tip - 0.3, -1.95), 0.12, white, 0.71)
		end
	end
end

local function facade(g, id, kind, curved)
	local p = if curved then Plan.arc else straight
	local crown = id == 4
	local n = if curved then 12 else 4
	local z = if crown then 59 else 45.1
	local low = if kind == "Sud" or kind == "Est" or kind == "Ouest" then 13.25 elseif crown then 34.12 else 24.9
	for i = 1, n do
		local a, b = (i - 1) / n, i / n
		local function at(t, offset, depth)
			return p(t, elevation(id, kind, t) - offset, z + depth)
		end
		local function beam(off, depth, w, col, h)
			g:bar(at(a, off, depth), at(b, off, depth), w, col, h)
		end
		-- At the low end, tall glazing is divided by a structural transom at storey height.
		local width = (p(a, 0, z) - p(b, 0, z)).Magnitude
		local function upper(x, y, d)
			local t = a + x / width * (b - a)
			return p(t, low + y * (elevation(id, kind, t) - low - 6.52), z - 1.42 + d)
		end
		-- Use the actual height of each end of the bay rather than stretching one blue strip.
		local height = elevation(id, kind, a) - low - 6.52
		local courses = if height > 10 then 2 else 1
		for storey = 1, courses do
			local function inner(x, y, d)
				return upper(x, (storey - 1 + y / (height / courses)) / courses, d)
			end
			Bay.opening(g, inner, width, height / courses, "Bureau", steel, 0.46, i + storey)
		end
		beam(6.52, -1.23, 0.6, zinc, 0.49)
		-- Outside the stand, the wall is cut through to the recessed doors.
		local function front(x, y, d)
			local t = b - x / width * (b - a)
			return p(t, y - 0.46, z + 1.23 - d)
		end
		local gate = if curved then i >= 5 and i <= 8 else i == 2 or i == 3
		if gate then
			Bay.opening(g, front, width, 8.48, "Porte", zinc, 1.04, i)
			g:bar(p(a, 7.63, z + 2.2), p(b, 7.63, z + 2.2), 3.7, steel, 0.31)
			g:bar(p(a, 7.56, z + 4.02), p(b, 7.56, z + 4.02), 0.17, white, 0.43)
		else
			Bay.opening(g, front, width, 8.48, "Bureau", seatwall, 0.63, i)
		end
		local base = if crown then 12 elseif id == 3 then 8 else 8.1
		if id == 3 then
			for k = 1, 5 do
				local t = a + (b - a) * k / 6
				g:bar(
					p(t, 8.2, z + 1.18),
					at(t, 3, 2.77),
					0.15,
					if k % 2 == 0 then R(161, 70, 48) else R(184, 87, 62)
				)
			end
		elseif id == 2 then
			g:bar(p(a, 8.44, z + 1), at(a, 3, 2.66), 0.26, zinc)
		end

		local function plinth(t)
			return p(t, base, z + 0.76)
		end
		g:face(
			at(a, 3, 2.38),
			plinth(a),
			plinth(b),
			at(b, 3, 2.38),
			if crown then R(57, 73, 91) elseif id == 3 then R(147, 50, 37) else R(121, 87, 71)
		)
		g:bar(plinth(a), plinth(b), 0.52, white)
		for j = 0, if crown then 6 else 3 do
			local r = j / (if crown then 7 else 4)
			local function rail(t)
				local delta = if crown then 0.76 * math.sin(3.14 * r) else 0.1
				return (plinth(t) + p(t, 0, delta) - p(t, 0, 0)):Lerp(at(t, 3, 2.38 + delta), r)
			end
			g:bar(rail(a), rail(b), 0.5, if crown then zinc else steel, if crown then 1.19 else 0.29)
		end
		if crown then
			g:face(plinth(a), p(a, 8, z + 0.4), p(b, 8, z + 0.4), plinth(b), glass)
		end
		if i % 2 == 1 then
			local mid = b
			local joint = p(mid, if crown then 16 else 7, z + 3.46)
			g:bar(p(mid, -0.5, z + 2.04), joint, 0.88, white)
			for _, t in { a, b + (b - a) } do
				g:bar(joint, at(t, 3, 3.8), 0.54, if id == 2 then steel else white)
				g:bar(at(t, 3, 3.8), at(t, 3, -0.25), 0.57, zinc)
			end
		end
	end
end

local function build(root, id)
	local function install(cf, kind, curved, scale)
		local key = tostring(id) .. kind .. (if curved then " virage" else " travée")
		local t = Mesh:bake("Couvert " .. key, function(g)
			roof(g, id, kind, curved)
		end)
		local skin = Mesh.put(t, root, cf, scale)
		skin.Name = "Toiture"
		skin.CastShadow = true
		local glassPanel = Mesh:bake("Verrière " .. key, function(g)
			roof(g, id, kind, curved, true)
		end)
		local skylight = Mesh.put(glassPanel, root, cf, scale)
		skylight.Name = "Toiture"
		skylight.Transparency = if id == 4 then 0.36 else 0.6
		skylight.Color = R(181, 205, 221)
		local wall = Mesh:bake("Parvis " .. key, function(g)
			facade(g, id, kind, curved)
		end)
		Mesh.put(wall, root, cf, scale)
	end
	for i, st in Plan.stands do
		for j = 1, st.count do
			install(
				Plan.place(st, j),
				if id == 2 and i == 4 then "Sud" else "Nord",
				false,
				V(st.width / S.Bay, 1, 1)
			)
		end
	end
	for j, cf in Plan.corners do
		local rows = Plan.cornerRows(id, j)
		local mode = Plan.access(j)
		local t = Mesh:bake("Gradins en éventail " .. id .. " " .. rows .. " " .. mode, function(g)
			turn(g, id, rows, mode)
		end)
		local arc = Mesh.put(t, root, cf)
		arc:SetAttribute("Access", mode)
		arc:SetAttribute("Corner", j)
		local kind = if id == 2 and j == 1 then "Est" elseif id == 2 and j == 4 then "Ouest" else "Nord"
		install(cf, kind, true)
	end
end
return table.freeze({ build = build, fascia = table.freeze(fascia) })
