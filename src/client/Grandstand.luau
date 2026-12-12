local Identity = require(script.Parent.VenueIdentity)
local Shared = game:GetService("ReplicatedStorage").PleinAxe
local S = require(Shared.Constants).Stadium
local Plan = require(Shared.StadiumPlan)
local Mesh = require(script.Parent.VenueMesh)
local V, C, R = Vector3.new, CFrame.new, Color3.fromRGB
local coal, cream, ochre = R(42, 44, 52), R(241, 231, 211), R(218, 159, 68)
local rail, seat, steel = R(184, 183, 170), R(225, 227, 233), R(83, 89, 90)
local home = { R(24, 93, 76), R(25, 118, 92), R(30, 74, 71), cream, R(71, 130, 106), R(23, 58, 50) }
local away = { R(148, 52, 43), R(184, 62, 47), R(57, 62, 98), cream, R(196, 99, 51), R(112, 60, 55) }
local neutral = {
	R(52, 54, 67),
	R(62, 88, 116),
	R(137, 122, 98),
	R(50, 66, 74),
	R(140, 72, 65),
	R(110, 119, 124),
	ochre,
	cream,
}
local skin =
	{ R(165, 99, 67), R(233, 175, 134), R(107, 67, 48), R(216, 153, 106), R(191, 127, 81), R(237, 193, 158) }
local hair = { R(57, 36, 25), R(39, 33, 26), R(57, 51, 54), R(113, 81, 48), R(175, 133, 91) }
local Grandstand = {}
local function seats(g, places)
	places = places or S.Seats
	for j = 1, places do
		local p = C((j - (places + 1) * 0.5) * 1.68, 0, 0.2)
		local tone = if j % 3 == 0 then R(250, 248, 245) else seat
		g:box(p * C(0, 0.39, 0.2), 0.59, 0.78, 0.41, steel)
		g:box(p * C(0, 0.84, -0.09), 1.37, 0.17, 1.04, tone)
		g:loft(
			p * C(0, 0, 0.42),
			6,
			{ { 0.79, 0.74, 0.16, seat }, { 1.68, 0.78, 0.16, tone, 0.14 }, { 1.95, 0.64, 0.12, tone, 0.18 } }
		)
	end
end
-- The high tiers are permanently occupied. Retain the rolled top and
-- seat pan there, without hidden pedestals, side walls and undersides.
local function highSeats(g)
	for j = 1, S.Seats do
		local x = (j - 6.5) * 1.68
		local function at(w, h, z)
			return V(x + w, h, z)
		end
		g:face(at(-0.67, 0.88, -0.41), at(-0.67, 0.88, 0.61), at(0.67, 0.88, 0.61), at(0.67, 0.88, -0.41), seat)
		g:face(at(-0.67, 0.88, 0.61), at(-0.63, 1.96, 0.81), at(0.63, 1.96, 0.81), at(0.67, 0.88, 0.61), seat)
		g:bar(at(-0.63, 1.93, 0.81), at(0.63, 1.93, 0.81), 0.14, seat)
	end
end
local function stairs(g)
	local x = 11.7
	for step = 1, 2 do
		local z = (step - 1.5) * S.Tread * 0.5
		local y = (step - 1) * S.Rise * 0.5
		-- A half step on the preceding tread, flush with the next aisle.
		g:box(V(x, y - 0.05, z), 2.52, 0.11, S.Tread * 0.5, rail)
		g:box(V(x, y + 0.008, z - 0.25 * S.Tread), 2.5, 0.04, 0.16, ochre)
	end
	g:bar(V(x, 0, 0), V(x, 2.18, 0), 0.087, steel)
	g:bar(V(x, 2.18 - S.Rise * 0.5, -S.Tread * 0.5), V(x, 2.18 + S.Rise * 0.5, S.Tread * 0.5), 0.104, rail)
end
local palettes = {
	{ R(28, 114, 208), R(41, 147, 226), cream },
	{ R(204, 56, 36), R(240, 156, 47), R(151, 49, 41) },
	{ R(200, 43, 33), cream, R(144, 37, 29) },
	{ R(32, 58, 98), R(56, 83, 130), R(26, 46, 74) },
}
local function seatTone(id, row, j)
	local choice = if id == 3
		then (if row == 4 or row == 13 then 2 else 1)
		elseif id == 2 then 1 + ((row * 7 + j * j) % 11) % 3
		elseif id == 1 then (if row == 3 then 2 else 1)
		else 1 + (row + j) % 3
	return palettes[id][choice]
end
local function fan(g, rng, cf, palette, style)
	local function pick(t)
		return t[rng:NextInteger(1, #t)]
	end
	local tone = pick(skin)
	local jacket = if rng:NextNumber() < 0.55 then pick(palette) else pick(neutral)
	local cap = if rng:NextNumber() < 0.21 then pick(palette) else pick(hair)
	local pants = if rng:NextNumber() < 0.55 then coal else R(63, 77, 91)
	local standing = (style == 1 and rng:NextNumber() < 0.78) or (style == 2 and rng:NextNumber() < 0.4)
	local scarf = standing and rng:NextNumber() < 0.32
	local hip = if standing then 1.67 else 0.99
	local h = hip + (if style == 1 and standing then rng:NextNumber(0.98, 1.08) else rng:NextNumber(0.89, 1.23))
	local armGroup = if style == 1 and standing then (if rng:NextNumber() < 0.5 then "Levee" else "Chant") else nil
	local x = rng:NextNumber(0.83, 1.04)
	local base = cf * C(0, 0, if standing then -0.46 else 0.07) * CFrame.Angles(0, rng:NextNumber(-0.24, 0.24), 0)
	local function point(a, b, c)
		return base * V(a, b, c)
	end
	local shade = jacket:Lerp(coal, 0.32)
	g:loft(base, 5, {
		{ hip - 0.12, 0.45 * x, 0.31, shade },
		{ h - 0.12, 0.59 * x, 0.34, jacket, -0.06 },
		{
			h + 0.075,
			0.29,
			0.26,
			jacket,
			-0.085,
		},
	})
	local head = base
		* C(0, h + 0.075, -0.11)
		* CFrame.Angles(rng:NextNumber(-0.19, 0.1), rng:NextNumber(-0.37, 0.37), 0)
	g:loft(head, 6, {
		{ -0.023, 0.19, 0.19, tone },
		{ 0.29, 0.34, 0.33, tone },
		{ 0.49, 0.33, 0.32, tone, 0.014 },
		{
			0.67,
			0.24,
			0.25,
			cap,
			0.023,
		},
	})
	local function patch(dx, y, z, w, depth, color)
		local p = head * C(dx, y, z)
		g:face(p * V(-w, depth, 0), p * V(w, depth, 0), p * V(w, -depth, 0), p * V(-w, -depth, 0), color)
	end
	patch(-0.113, 0.351, -0.304, 0.039, 0.025, coal)
	patch(0.113, 0.351, -0.304, 0.039, 0.025, coal)
	patch(0, 0.154, -0.254, 0.075, 0.019, coal)
	if cap == palette[1] or cap == palette[2] then
		g:box(head * C(0, 0.503, -0.26), 0.64, 0.064, 0.47, cap)
	end
	for _, i in { -1, 1 } do
		local knee = point(i * 0.26, if standing then 0.79 else 0.91, if standing then -0.04 else -0.73)
		local foot = point(i * 0.29, 0.14, if standing then -0.06 else -0.8)
		if not standing then
			g:bar(point(i * 0.2, hip, 0), knee, 0.32, pants)
		end
		g:bar(if standing then point(i * 0.2, hip, 0) else knee, foot, 0.27, pants)
		g:bar(foot, foot + V(0, -0.045, -0.32), 0.275, coal, 0.19)
		g.arm = armGroup
		local elbow = if standing then point(i * 0.61, h + 0.39, -0.18) else point(i * 0.53, h - 0.52, -0.22)
		local fist = if standing
			then point(
				i * (if scarf then 0.57 else 0.64),
				h + (if scarf then 0.98 else rng:NextNumber(0.75, 1.04)),
				-0.33
			)
			else point(i * 0.28, h - 0.68, -0.68)
		g:bar(point(i * 0.365 * x, h - 0.106, -0.04), elbow, 0.24, jacket)
		g:bar(elbow, fist, 0.178, if standing or rng:NextNumber() > 0.45 then tone else jacket)
		g.arm = nil
	end
	if scarf then
		g.arm = armGroup
		g:box(base * C(0, h + 1.01, -0.36), 1.62, 0.29, 0.09, palette[1])
		g:box(base * C(0, h + 1.02, -0.414), 1.62, 0.08, 0.04, cream)
		g.arm = nil
	elseif rng:NextNumber() < 0.32 then
		g:box(base * C(0, h - 0.031, -0.292), 0.82, 0.13, 0.21, palette[2])
		g:box(base * C(-0.27, h - 0.29, -0.36), 0.17, 0.54, 0.12, cream)
	end
end

-- Short-range rows keep the animated rigs. Higher bends share a compact
-- seated profile with a tapered jacket and head, under a third of the faces.
local function seated(g, rng, cf, palette)
	local jacket = if rng:NextNumber() > 0.52
		then palette[rng:NextInteger(1, #palette)]
		else neutral[rng:NextInteger(1, #neutral)]
	local tone = skin[rng:NextInteger(1, #skin)]
	g:loft(cf, 5, {
		{ 0.91, 0.54, 0.39, coal },
		{ 1.31, 0.53, 0.42, coal, -0.25 },
		{ 2.1, 0.61, 0.38, jacket, -0.12 },
		{
			2.29,
			0.34,
			0.29,
			jacket,
			-0.14,
		},
	})
	local head = cf
		* C(rng:NextNumber(-0.056, 0.056), rng:NextNumber(2.16, 2.29), -0.16)
		* CFrame.Angles(0, rng:NextNumber(-0.24, 0.24), 0)
	g:loft(head, 5, {
		{ 0, 0.21, 0.23, tone },
		{ 0.29, 0.34, 0.34, tone },
		{ 0.52, 0.32, 0.32, tone },
		{
			0.68,
			0.22,
			0.21,
			hair[rng:NextInteger(1, #hair)],
		},
	})
	for _, s in { -1, 1 } do
		g:bar(cf * V(0.31 * s, 0.19, -0.71), cf * V(0.29 * s, 1.3, -0.56), 0.3, coal)
		g:bar(cf * V(0.55 * s, 1.89, -0.22), cf * V(0.38 * s, 1.35, -0.78), 0.22, tone)
	end
end
local function rowTemplate(side, index)
	local palette = if side == "H" then home else away
	local key = "Public " .. side .. " " .. index
	return Mesh:bake(key, function(g)
		local rng = Random.new(index * 1753 + (if side == "H" then 9 else 62))
		local count = 0
		local size = if index == 17 then 6 elseif index == 18 then 8 else S.Seats
		for j = 1, size do
			if rng:NextNumber() < (if index > 10 then 0 elseif index > 8 then 0.61 else 0.11) then
				continue
			end
			(if index >= 14 and index <= 16 then seated else fan)(
				g,
				rng,
				C((j - (size + 1) * 0.5) * 1.68, 0, rng:NextNumber(-0.07, 0.08)),
				palette,
				if index == 1 or index == 7 then 1 elseif index == 2 or index == 8 then 2 else 3
			)
			count += 1
		end
		if next(g.joint) then
			g.axes = { Levee = V(0, 2.60, -0.48), Chant = V(0, 2.6, -0.48) }
		end
		g.people = count
	end)
end

local function folders(parent, name)
	local f = Instance.new("Folder")
	f.Name, f.Parent = name, parent
	return f
end
local function flag(root, parent, origin, side, index)
	local rig = folders(parent, "Étendard")
	local phase = index * 2.7
	rig:SetAttribute("Motion", "Drapeau")
	rig:SetAttribute("Origin", origin)
	rig:SetAttribute("Phase", phase)
	rig:SetAttribute("Side", side)
	local function part(name, size, cf, color)
		local p = Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Color = name, size, cf, color
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.Fabric
		p.Parent = rig
		return p
	end
	local pole = part("Hampe", V(0.062, 5.28, 0.062), origin * C(0, -1.56, 0), rail)
	pole:SetAttribute("Stationary", true)
	for i = 1, 4 do
		local tone = if i == 2 then cream elseif side == "H" then home[2] else away[2]
		local strip = part("Lé", V(0.915, 2.1, 0.063), origin * C((i - 0.5) * 0.88, 0, 0), tone)
		strip:SetAttribute("Segment", i)
		if i ~= 2 then
			Identity.registerFlag(root, strip, side)
		end
	end
end

function Grandstand.build(arena, scenery, id)
	if id == 5 then
		return
	end
	local chair = Mesh:bake("Coques", seats)
	local high = if id >= 2 then Mesh:bake("Coques de balcon", highSeats) else chair
	local stairsMesh = Mesh:bake("Allée", stairs)

	local crowd = Instance.new("Folder")
	crowd.Name = "Spectators"
	local rng = Random.new(322)
	local total, places = 0, 0
	local grids = {}
	for i, st in Plan.stands do
		local detail = folders(folders(crowd, st.name), "Detail")
		local scale = V(st.width / S.Bay, 1, 1)
		for bay = 1, st.count do
			local tile = Plan.place(st, bay)
			local portal = Plan.isPortal(st, bay)
			for row = if portal then 8 else 1, Plan.rows(id, i, bay) do
				local y, z = Plan.row(row)
				local step = tile * C(0, y, z)
				Mesh.put(if row > S.Rows then high else chair, scenery, step, scale).Color = seatTone(id, row, bay)
				Mesh.put(stairsMesh, scenery, step, scale)
				places += S.Seats
				local style = if row == 1 or (i == 2 or i == 3) and row % 5 == 0
					then 1
					elseif row % 3 == 2 then 2
					else rng:NextInteger(3, 6)
				if style <= 2 and rng:NextNumber() < 0.55 then
					style += 6
				end
				if id == 1 then
					style = rng:NextInteger(9, 10)
				elseif row > S.Rows and style ~= 1 and style ~= 7 then
					style = rng:NextInteger(14, 16)
				elseif id >= 3 and style >= 3 and style <= 6 and (id == 4 or row % 2 == 0) then
					style = rng:NextInteger(11, 13)
				end
				table.insert(grids, { detail, step, st.side, style, scale, rng:NextNumber(0, math.pi * 2) })
			end
			if (id == 1 and i == 1 and bay == 3) or (id ~= 1 and bay % 2 == 1 and not portal) then
				local y, z = Plan.row(if i == 4 then 3 else 5)
				flag(arena, detail, tile * C(-5, y + 4.4, z - 0.96), st.side, bay + i)
			end
		end
		task.wait()
	end
	if id == 1 then
		for j = 3, 7 do
			local detail = folders(folders(crowd, "Presse " .. j), "Detail")
			for r = 0, 3 do
				local y, z = Plan.gallery(r)
				local step = Plan.place(Plan.stands[1], j) * C(0, y, z)
				Mesh.put(chair, scenery, step).Color = seatTone(1, r, j)
				places += S.Seats
				table.insert(
					grids,
					{ detail, step, "H", rng:NextInteger(9, 10), Vector3.one, rng:NextNumber(0, 6) }
				)
			end
		end
	elseif id >= 2 then
		local compact = Mesh:bake("Bloc de six places", function(g)
			seats(g, 6)
		end)
		local medium = Mesh:bake("Bloc de huit places", function(g)
			seats(g, 8)
		end)
		for i, origin in Plan.corners do
			local detail = folders(folders(crowd, "Quart de virage " .. i), "Detail")
			local team = if i < 3 then "A" else "H"
			for row = 1, Plan.cornerRows(id, i) do
				local y, z = Plan.row(row)
				local radius = Plan.radius + z
				local n = Plan.turnBays(row)
				local da = math.pi / (2 * n)
				-- Bring the centre of each chord inwards by half of the sagitta.
				local off = radius * (1 + math.cos(da / 2)) * 0.5
				local size = if row <= 3 then 6 elseif row <= S.AccessRows then 8 else S.Seats
				local span = 1.68 * size + 2.6
				local scale = V((2 * radius * math.sin(da / 2)) / span, 1, 1)
				local shell = if size == 6
					then compact
					elseif size == 8 then medium
					elseif row > S.Rows then high
					else chair
				for k = 1, n do
					if row <= Plan.cutRows(Plan.access(i)) and k == 2 then
						continue
					end
					local step = origin * CFrame.Angles(0, (k - 0.5) * da, 0) * C(0, y, off)
					Mesh.put(shell, scenery, step, scale).Color = seatTone(id, row, k)
					places += size
					local index = if size == 6
						then 17
						elseif size == 8 then 18
						elseif row % 4 == 0 and k == 1 then 1
						elseif row > 3 then rng:NextInteger(14, 16)
						else rng:NextInteger(3, 6)
					table.insert(grids, { detail, step, team, index, scale, rng:NextNumber(0, math.pi * 2) })
				end
			end
		end
	end
	-- Reuse a strip of spectators per draw, independently of the twelve moulded seats.
	local templates = { H = {}, A = {} }
	for i, entry in grids do
		local detail, cf, team, index, scale, phase = table.unpack(entry)
		local t = templates[team][index] or rowTemplate(team, index)
		templates[team][index] = t
		local group = folders(detail, "Rangée")
		local p = Mesh.put(t, group, cf, scale)
		p:SetAttribute("Fans", t.people)
		total += t.people
		group:SetAttribute("Origin", cf)
		group:SetAttribute("Phase", phase)
		group:SetAttribute("Motion", if index == 1 or index == 7 then "Kop" else "Tribune")
		group:SetAttribute("Side", team)
		if i % 80 == 0 then
			task.wait()
		end
	end
	crowd:SetAttribute("Supporters", total)
	crowd:SetAttribute("Places", places)
	crowd.Parent = arena
end
return Grandstand
