-- Match-specific dressing. The public signs share the live score, never a timer of their own.
local Shared = game:GetService("ReplicatedStorage").PleinAxe
local Plan = require(Shared.StadiumPlan)
local clubs = require(Shared.Config).Clubs
local Mesh = require(script.Parent.VenueMesh)
local Bay = require(script.Parent.ArchitecturalBay)
local V, C, A, R = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local slate, ash, bone, gold = R(29, 40, 52), R(101, 116, 124), R(244, 239, 222), R(216, 166, 83)
local navy, wood, brick = R(20, 37, 67), R(164, 105, 66), R(178, 58, 39)
local metal = Enum.Material.Metal
local Identity = {}
local fixtures = setmetatable({}, { __mode = "k" })
local function scoreboard(root, frame, width, drop, make, text, tone)
	local add = make(root, frame)
	local name = if drop then "Suspension" else "Tableau municipal"
	local h = width * 0.275
	local panel = add(name, 0, 0, 0, width, h, 0.87, slate, metal)
	local label = text(panel, Enum.NormalId.Front, "", bone, Enum.Font.GothamBlack)
	label.Size = UDim2.fromScale(0.82, 0.72)
	label.Position = UDim2.fromScale(0.09, 0.14)
	label.Name = "Tableau des buts"
	label.Parent.LightInfluence = 0.1
	label.Parent.MaxDistance = 420
	table.insert(fixtures[root].scores, label)
	for _, s in { -1, 1 } do
		add(name, 0, s * (h / 2 + 0.12), 0, width + 0.5, 0.24, 1.08, tone, metal)
		if drop then
			add(name, s * width * 0.39, (drop + h / 2) * 0.5, 0, 0.24, drop - h / 2, 0.36, ash, metal)
		else
			add(name, s * width * 0.41, -5, 0.8, 0.57, 10.6, 0.6, slate, metal)
		end
		local strip = add(name, s * (width / 2 - 0.7), 0, -0.47, 1.05, h - 0.5, 0.08, bone)
		table.insert(fixtures[root].colors, { strip, if s == 1 then 1 else 2 })
	end
end

-- Open serving hatch on the south promenade, with a folded standing-seam roof.
local function pavilion(g)
	local board = R(194, 143, 92)
	g:box(V(0, 0, 0), 34, 0.6, 14, ash)
	g:box(V(0, 4.2, 5.2), 32, 8, 0.56, slate)
	for _, s in { -1, 1 } do
		g:box(V(s * 15.78, 4.15, 0), 0.44, 7.9, 10.34, wood)
		for j = -7, 7 do
			g:box(V(s * 16.06, 4.15, j * 0.68), 0.15, 7.94, 0.14, board)
		end
		g:box(V(s * 7, 3.8, -7.2), 0.31, 7.6, 0.32, slate)
		g:bar(V(s * 7, 5.8, -7.2), V(s * 7, 7.72, -4.64), 0.18, slate)
		g:box(V(s * 7, 1.7, -3.8), 8, 2.85, 1.82, wood)
		g:box(V(s * 7, 3.14, -3.8), 8.6, 0.18, 2.18, bone)
		for j = 0, 3 do
			g:box(V(s * 7, j * 1.51 + 2, 4.12), 8.3, 0.12, 1.1, ash)
			for k = -4, 4 do
				g:box(
					V(s * 7 + k * 0.8, j * 1.51 + 2.38, 4.14),
					0.56,
					0.64,
					0.6,
					if (j + k) % 3 == 0 then gold else brick
				)
			end
		end
		local function at(x, y, d)
			return V(if s == 1 then 11 + x else -16 + x, y + 0.28, -4.76 + d)
		end
		Bay.opening(g, at, 5, 7.36, "Porte", wood, 0.81, 1)
	end
	g:box(V(0, 4.14, 0), 0.63, 7.8, 10, wood)
	local roof = C(0, 8.35, -1.7) * A(-0.085, 0, 0)
	g:box(roof, 35, 0.46, 15, slate)
	for i = -11, 11 do
		g:box(roof * C(i * 1.52, 0.28, 0), 0.09, 0.13, 15, ash)
	end
	g:box(V(0, 7.5, -9.2), 35, 1.44, 0.25, board)
	for i = -2, 2 do
		local x = i * 7
		g:bar(V(x, 0, -13), V(x, 2.94, -13), 0.23, slate)
		g:loft(C(x, 0, -13), 12, { { 0, 0.85, 0.85, slate }, { 0.12, 0.7, 0.7, ash }, { 0.19, 0.2, 0.2, slate } })
		g:loft(C(x, 0, -13), 12, { { 2.87, 1.54, 1.54, wood }, { 3.04, 1.57, 1.57, board } })
	end
end
local function saules(root, make, text)
	local frame = C(-62, -0.22, 99.5)
	Mesh.put(Mesh:bake("Buvette des Saules", pavilion), root, frame).CastShadow = true
	local sign = make(root, frame)("Enseigne du club", 0, 7.37, -9.39, 25, 1.91, 0.15, navy)
	text(sign, Enum.NormalId.Front, "LA BUVETTE   /   LES SAULES", bone)
	scoreboard(root, Plan.stands[3].frame * C(38, 10, 3.5), 23, nil, make, text, ash)
end
local function press(g)
	g:box(V(0, 0.21, 6), 24, 0.42, 12, slate)
	g:box(V(0, 3.51, 11.86), 24, 6.6, 0.28, ash)
	for i = 0, 2 do
		local function at(x, y, d)
			return V(i * 8 - 12 + x, y + 0.42, 0.69 + d)
		end
		Bay.opening(g, at, 8, 5.95, "Bureau", slate, 1.03, i)
		g:box(at(4, 1.43, 1.63), 7.4, 0.12, 1.2, wood)
		for k = 0, 2 do
			g:box(at(k * 2.6, 3, -0.73), 0.17, 6.1, 0.78, gold)
		end
	end
	for _, s in { -1, 1 } do
		g:box(V(s * 11.88, 3.39, 6.25), 0.22, 6, 11.2, slate)
		for k = 1, 7 do
			g:box(V(s * 12, 3.48, k * 1.54), 0.12, 6.25, 0.56, wood)
		end
	end
	g:box(V(0, 6.45, 5), 24, 0.29, 14, slate)
	g:box(V(0, 6.49, -2), 24, 0.38, 0.18, gold)
end
local function meridian(root, make, text)
	local frame = Plan.stands[4].frame
	local gallery = Mesh:bake("Cabine de presse", press)
	for j = -2, 2 do
		Mesh.put(gallery, root, frame * C(j * 24, 13.28, 26.8)).CastShadow = true
	end
	local plate = make(root, frame)("Galerie", 0, 14.74, 26.44, 119.9, 2.34, 0.4, R(93, 39, 34))
	text(plate, Enum.NormalId.Front, "M É R I D I E N      /      T R I B U N E    D E    P R E S S E", bone)
	scoreboard(root, Plan.stands[3].frame * C(0, 29.3, -1), 27, 7.7, make, text, brick)
end
-- Port cranes and the roof share the same oxide-painted open web structure.
local function truss(g)
	local function joint(k, y, z)
		return V(k * 5.75 - 69, y + 6.6 * math.cos(math.pi * (k - 12) / 24), z)
	end
	for _, z in { -1.34, 1.34 } do
		for i = 0, 23 do
			for _, y in { 0, 4.2 } do
				g:bar(joint(i, y, z), joint(i + 1, y, z), 0.52, brick)
				if z > 0 then
					g:bar(joint(i, y, z), joint(i, y, -z), 0.23, brick)
				end
			end
			g:bar(joint(i, 0, z), joint(i, 4.2, z), 0.28, brick)
			g:bar(joint(i, 0, z), joint(i + 1, 4.2, z), 0.24, brick)
			if i % 4 == 0 then
				g:bar(joint(i, 0, z), V(i * 5.75 - 69, -0.55, z), 0.45, ash)
				g:bar(joint(i, 4.2, z), V(i * 5.75 - 69, -1.25, 35), 0.19, bone)
			end
		end
		g:bar(joint(24, 0, z), joint(24, 4.2, z), 0.28, brick)
	end
	for _, s in { -1, 1 } do
		for j = 0, 12 do
			local x = j * 5.75
			if j < 12 then
				g:bar(V(s * x, -4.1, -3.05), V(s * (x + 5.75), -4.1, -3.05), 0.48, brick)
				g:bar(V(s * x, -4.1, -3.05), V(s * (x + 5.75), -1.09, -3.05), 0.21, brick)
			end
			g:bar(V(s * x, -4.1, -3.05), V(s * x, -1.09, -3.05), 0.19, brick)
		end
	end
end
local function docks(root, make, text)
	local lattice = Mesh:bake("Poutre du port", truss)
	for i = 2, 3 do
		local frame = Plan.stands[i].frame
		Mesh.put(lattice, root, frame * C(0, 36, 0)).Name = "Suspension"
		scoreboard(root, frame * C(0, 27, -3.1), 29, 5.1, make, text, brick)
	end
	local quays = make(root, C(0, -0.89, -277))
	quays("Bassin du port", -55, 0, -13, 365, 0.21, 88, R(49, 92, 111), Enum.Material.Glass)
	for _, z in { -57, 31 } do
		quays("Quai", -55, 0.16, z, 366, 0.52, 7, ash, Enum.Material.Concrete)
		for j = -5, 5 do
			quays("Défense du quai", -55 + j * 31, 0.43, z - math.sign(z) * 3.42, 3, 0.96, 1.23, slate)
		end
	end
	for n = 1, 3 do
		quays("Môle", 125 - n * 94, 0.18, 2, 55, 0.65, 56, ash, Enum.Material.Concrete)
	end
end

-- Continuous pleats draped over the middle gallery. White cord and chevrons
-- are in a second colour pass so only the cloth changes with the two clubs.
local function cloth(g, pattern)
	local function point(x, y)
		return V(x, y, 0.21 * math.sin(0.94 * x + 0.14 * y) + 0.08 * math.cos(2 * x - y * 0.4))
	end
	for i = -24, 23 do
		local x = i * 0.9
		local function patch(a, b, c, d, tint)
			g:face(point(x, a), point(x + 0.9, b), point(x + 0.9, c), point(x, d), tint)
		end
		local h, k = math.abs(x) * 0.36, math.abs(x + 0.9) * 0.36
		local lastA, lastB = 0, 0
		for _, y in { 2, 6, 10, 20 } do
			local a, b = if y == 20 then 20 else y + h, if y == 20 then 20 else y + k
			local trim = math.abs(x + 0.45) > 19
			if trim == pattern then
				patch(lastA, lastB, b, a, if trim then gold else Color3.new(1, 1, 1))
			end
			if y < 20 and pattern then
				patch(a, b, b + 1.85, a + 1.85, if trim or y == 6 then gold else bone)
			end
			lastA, lastB = a + 1.85, b + 1.85
		end
	end
end
local function cornice(g)
	for i = 0, 11 do
		local function point(k, h)
			local t = k * math.pi / 24
			return V(math.sin(t) * 11, h, math.cos(t) * 11)
		end
		g:bar(point(i, 44.9), point(i + 1, 44.9), 1.08, navy, 1.3)
		g:bar(point(i, 44.17), point(i + 1, 44.17), 1.21, gold, 0.21)
		g:bar(point(i, 45.46), point(i, 46.6), 0.29, ash)
	end
end
local function crown(root, make, text)
	local corner = Mesh:bake("Retombée d’angle", cornice)
	for _, origin in Plan.corners do
		Mesh.put(corner, root, origin).Name = "Suspension"
	end
	local base = Mesh:bake("Voile des supporters", function(g)
		cloth(g, false)
	end)
	local emblem = Mesh:bake("Chevrons du virage", function(g)
		cloth(g, true)
	end)
	for i, stand in Plan.stands do
		local frame = stand.frame
		local add = make(root, frame)
		-- Lit edge of the canopy, broken down by bay, with recessed light trays.
		for bay = 1, stand.count do
			local x = (bay - (stand.count + 1) / 2) * stand.width
			add("Suspension", x, 44.9, -5.69, stand.width, 1.3, 1.07, navy, metal)
			add("Suspension", x, 44.17, -5.71, stand.width, 0.21, 1.21, gold, metal)
			add(
				"Suspension",
				x,
				44.98,
				-6.25,
				stand.width - 1.11,
				0.22,
				0.08,
				R(241, 210, 149),
				Enum.Material.Neon
			)
			add("Suspension", x, 45.95, -5.61, 0.37, 1.35, 0.43, ash, metal)
		end
		if i == 2 or i == 3 then
			scoreboard(root, frame * C(0, 37.9, -5.82), 38, 6.6, make, text, gold)
			local rig = frame * C(0, 16.65, 17.02) * A(0.9, 0, 0)
			local banner = Mesh.put(base, root, rig)
			banner.DoubleSided = true
			banner.Material = Enum.Material.Fabric
			table.insert(fixtures[root].colors, { banner, i - 1 })
			Mesh.put(emblem, root, rig).DoubleSided = true
			local label = add("Calicot", 0, 15.4, 16.81, 43.2, 2.4, 0.29, navy, Enum.Material.Fabric)
			local slogan = text(label, Enum.NormalId.Front, "", bone, Enum.Font.GothamBlack)
			table.insert(fixtures[root].mottos, slogan)
		end
	end
end
-- Set-back office blocks beyond the tree line. Each floor has its own recessed
-- curtain wall. The lit bays replace the glass in the mesh at night.
local function skyline(g, lights)
	local rng = Random.new(8708)
	local glass = { R(50, 74, 95), R(65, 87, 107), R(72, 88, 103) }
	for n, floors in { 7, 13, 9, 16, 6 } do
		local origin = C((n - 3) * 45, 0, rng:NextNumber(-23, 23)) * A(0, 0.12 * n, 0)
		local w, d = 15 + rng:NextNumber(1, 5), 13
		for floor = 0, floors - 1 do
			if floor == floors - 3 then
				w -= 3
				d -= 2
			end
			local h = floor * 5.4
			if not lights then
				g:box(origin * C(0, h + 0.93, 0), 2 * w, 1.86, 2 * d, if n % 2 == 1 then slate else ash)
			end
			for i = 0, 3 do
				local extent = if i % 2 == 0 then w else d
				local frame = origin * A(0, i * math.pi / 2, 0) * C(0, h, -(if i % 2 == 0 then d else w) + 0.48)
				for k = 1, 5 do
					local lit = rng:NextNumber() < 0.15
					if lit == lights then
						local team = if lights
							then (if (floor + k) % 3 == 0 then R(172, 199, 217) else R(236, 191, 133))
							else glass[(floor + n) % 3 + 1]
						local u = (extent - 0.48) * 0.4
						local x = (k - 3.5) * u
						g:face(
							frame * V(x, 1.86, 0),
							frame * V(x, 5.4, 0),
							frame * V(x + u, 5.4, 0),
							frame * V(x + u, 1.86, 0),
							team
						)
					end
				end
				if not lights then
					for j = -1, 1 do
						g:box(frame * C(j * (extent - 0.48), 3.62, -0.13), 0.38, 3.54, 0.63, slate)
					end
				end
			end
		end
		if not lights then
			g:box(origin * C(0, floors * 5.4 + 0.49, 0), w * 2, 0.98, d * 2, ash)
			g:box(origin * C(1, floors * 5.4 + 2.7, 0), w, 3.5, d, slate)
		end
	end
end
local function metropolis(root, id)
	if id == 1 then
		return
	end
	local structure = Mesh:bake("Horizon urbain", function(g)
		skyline(g, false)
	end)
	local lights = Mesh:bake("Baies lointaines", function(g)
		skyline(g, true)
	end)
	local count = ({ 0, 5, 4, 9, 3 })[id]
	for i = 1, count do
		local angle = i * math.pi * 2 / count + 0.23
		local frame = A(0, angle, 0)
			* C(0, -1.62, 508 + 25 * math.sin(3 * angle))
			* A(0, if i % 2 == 0 then math.pi else 0, 0)
		local scale = V(
			0.94 + 0.12 * math.sin(5 * angle),
			(if id == 4 then 1.21 elseif id == 5 then 0.73 else 0.92) + 0.39 * math.cos(4 * angle),
			1
		)
		Mesh.put(structure, root, frame, scale)
		local panes = Mesh.put(lights, root, frame, scale)
		if id >= 4 then
			panes.Material = Enum.Material.Neon
			panes.Color = R(144, 144, 153)
		else
			panes.Color = R(93, 143, 173)
		end
	end
end
local signs = setmetatable({}, { __mode = "k" })
function Identity.registerGround(root, label)
	signs[root] = signs[root] or {}
	table.insert(signs[root], { label, label.Text })
end
function Identity.build(root, id, make, text)
	metropolis(root, id)
	fixtures[root] = { scores = {}, colors = {}, mottos = {} }
	local dress = ({ saules, meridian, docks, crown })[id]
	if dress then
		dress(root, make, text)
	end
end
function Identity.registerFlag(root, strip, side)
	table.insert(fixtures[root].colors, { strip, if side == "H" then 1 else 2 })
end
function Identity.refresh(root, state)
	local d = fixtures[root]
	if not d or not state or not state.score or not state.home or not state.away then
		return
	end
	local a, b = state.score[1], state.score[2]
	local home, away = clubs[state.home], clubs[state.away]
	if not home or not away then
		return
	end
	if d.ground ~= state.groundClub then
		d.ground = state.groundClub
		local host = clubs[d.ground]
		for _, entry in signs[root] or {} do
			entry[1].Text = if host then host.stadium else entry[2]
		end
	end
	if d.home ~= home or d.away ~= away then
		d.home, d.away = home, away
		d.a = nil
		for _, entry in d.colors do
			local team = if entry[2] == 1 then home else away
			entry[1].Color = team.color:Lerp(team.accent, 0.15)
		end
		for i, label in d.mottos do
			local club = if i == 1 then home else away
			label.Text = club.code .. "    /    " .. club.motto
		end
	end
	if d.a ~= a or d.b ~= b then
		d.a, d.b = a, b
		local score = string.format("%s    %d  –  %d    %s", home.code, a, b, away.code)
		for _, label in d.scores do
			label.Text = score
		end
	end
end
return table.freeze(Identity)
