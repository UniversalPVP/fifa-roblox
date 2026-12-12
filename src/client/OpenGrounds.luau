local Shared = game:GetService("ReplicatedStorage").PleinAxe
local Constants = require(Shared.Constants)
local Plan = require(Shared.StadiumPlan)
local Mesh = require(script.Parent.VenueMesh)
local District = require(script.Parent.StadiumDistrict)
local V, C, R = Vector3.new, CFrame.new, Color3.fromRGB
local white, wire, teal = R(237, 235, 215), R(51, 76, 69), R(24, 78, 78)
local Campus = require(script.Parent.TrainingCampus)
local concrete = R(161, 155, 146)
local orange, gold = R(244, 87, 18), R(255, 209, 64)
local metal = Enum.Material.Metal
local function fence(g)
	for j = -2, 2 do
		g:box(V(j * 6, 4, 0), 0.14, 8, 0.14, wire)
	end
	for j = 0, 12 do
		g:box(V(0, j * 0.65, 0), 24, if j % 6 == 0 then 0.1 else 0.029, 0.051, wire)
	end
	for j = -19, 19 do
		g:box(V(0.6 * j, 3.9, 0), 0.031, 7.8, 0.038, wire)
	end
end
-- The perimeter closes on the two corner posts. A braced pair of gates
-- connects each end of the service road to the maintenance apron.
local function gates(g)
	for _, x in { -12, -5.7, 5.7, 12 } do
		g:bar(V(x, 0, 0), V(x, 8.35, 0), 0.21, wire)
	end
	for _, s in { -1, 1 } do
		for _, y in { 0.38, 3.8, 7.77 } do
			g:bar(V(s * 0.13, y, 0), V(s * 5.64, y, 0), 0.145, wire)
			g:bar(V(s * 5.71, y, 0), V(s * 12, y, 0), 0.1, wire)
		end
		g:bar(V(0.16 * s, 0.38, 0), V(0.16 * s, 7.77, 0), 0.14, wire)
		g:bar(V(s * 5.58, 0.42, 0), V(s * 0.16, 7.76, 0), 0.113, wire)
		for j = 1, 20 do
			local x = j * 0.57 * s
			g:bar(V(x, 0.38, 0), V(x, 7.77, 0), 0.065, wire)
		end
		for _, y in { 1.38, 6.53 } do
			g:box(V(s * 5.66, y, 0), 0.73, 0.27, 0.25, white)
		end
	end
	g:box(V(0, 3.54, 0), 1.08, 0.41, 0.32, wire)
end
local function equipment(g)
	for j = -3, 3 do
		local p = C(j * 2.7, 0, 0)
		g:box(p, 0.73, 0.11, 0.73, orange)
		g:loft(p, 9, {
			{ 0.05, 0.34, 0.34, orange },
			{ 0.62, 0.17, 0.17, white },
			{ 0.79, 0.124, 0.124, orange },
			{
				1.07,
				0.06,
				0.06,
				orange,
			},
		})
	end
	for j = 0, 9 do
		g:box(V(-8.1 + 1.8 * j, 0.03, 3), 0.12, 0.06, 2.1, gold)
	end
	for _, i in { -1, 1 } do
		g:box(V(0, 0.03, 3 + i), 16.7, 0.06, 0.08, wire)
	end
end
local function miniature(g)
	for _, i in { -1, 1 } do
		local x = i * 3.1
		g:box(V(x, 1.52, 0), 0.14, 3.04, 0.14, white)
		g:bar(V(x, 3, 0), V(x, 0, 2.45), 0.09, white)
		g:box(V(x, 0.06, 1.2), 0.12, 0.12, 2.47, white)
		for j = 1, 5 do
			g:bar(V(x, 3 - j * 0.5, 0), V(x, 3 - j * 0.5, j * 0.4), 0.026, white)
		end
	end
	g:box(V(0, 3, 0), 6.32, 0.16, 0.16, white)
	for j = 1, 6 do
		g:box(V(0, 3 - j * 0.49, j * 0.4), 6.2, 0.035, 0.035, white)
	end
	for j = -7, 7 do
		g:bar(V(j * 0.394, 3, 0), V(j * 0.394, 0.03, 2.45), 0.024, white)
	end
end
local function cart(g)
	local r = Constants.Ball.Radius
	for row = 1, 4 do
		for i = -3, 3 do
			for side = -1, 1 do
				local center = C(i * 2 * r, 0.62 + (2 * row - 1) * r, side * 0.57)
					* CFrame.Angles(i * 0.47, row * 0.74, 0.4 * side)
				g:loft(center, 7, {
					{ -r, r * 0.17, r * 0.17, teal },
					{ -0.64 * r, r * 0.77, r * 0.77, white },
					{ -0.18 * r, r, r, white },
					{ 0.18 * r, r, r, teal },
					{ 0.64 * r, r * 0.77, r * 0.77, white },
					{ r, r * 0.17, r * 0.17, white },
				})
			end
		end
	end
	g:box(V(0, 0.52, 0), 4.4, 0.19, 2.24, wire)
	for _, s in { -1, 1 } do
		for _, k in { -1, 1 } do
			g:loft(
				C(s * 1.87, 0.23, k * 0.92) * CFrame.Angles(0, 0, math.pi / 2),
				10,
				{ { -0.09, 0.23, 0.23, wire }, { 0.09, 0.23, 0.23, wire } }
			)
		end
		for i = -5, 5 do
			g:box(V(i * 0.43, 1.54, s * 1.08), 0.048, 1.97, 0.048, wire)
		end
		for i = -2, 2 do
			g:box(V(s * 2.14, 1.54, i * 0.42), 0.048, 1.97, 0.048, wire)
		end
		g:bar(V(2.13, 2.49, s * 1.07), V(2.78, 2.94, s * 1.07), 0.095, wire)
		for j = 1, 3 do
			local y = 0.52 + j * 0.67
			g:box(V(0, y, s * 1.07), 4.4, 0.1, 0.1, teal)
			g:box(V(s * 2.14, y, 0), 0.1, 0.1, 2.16, teal)
		end
	end
	g:box(V(2.78, 2.94, 0), 0.15, 0.15, 2.26, wire)
end
local function practice(root, make)
	local mini = Mesh:bake("Mini-but", miniature)
	local drill = Mesh:bake("Plots et échelle", equipment)
	local r = Constants.Ball.Radius
	for _, sign in { -1, 1 } do
		for _, side in { -1, 1 } do
			local p = C(0, -0.135, sign * 74) * CFrame.Angles(0, if sign == 1 then 0 else math.pi, 0)
			Mesh.put(drill, root, p * C(side * 46, 0, 0))
			Mesh.put(mini, root, p * C(side * 76, 0, 2.3))
			for j = 1, 4 do
				local x = side * (59.5 + j * (2 * r + 0.12))
				local ball = make(
					"Ballon de réserve",
					x,
					r - 0.135,
					sign * (75 + j % 2 * 0.18),
					2 * r,
					2 * r,
					2 * r,
					white
				)
				ball.Shape = Enum.PartType.Ball
				make("Marquage", x, r - 0.135, sign * (75 + j % 2 * 0.18), 0.11, r * 2.02, r * 2.02, teal).Shape =
					Enum.PartType.Cylinder
			end
		end
		Mesh.put(Mesh:bake("Chariot à ballons", cart), root, C(sign * 31, -0.04, 73))
		for j = 1, 4 do
			local x = sign * (81 + j * 2)
			make("Socle lesté", x, 0.015, -79, 1.4, 0.34, 0.85, wire)
			make("Mannequin", x, 2.73, -79, 1.14, 2, 0.19, gold)
			make("Tête", x, 3.98, -79, 0.73, 0.78, 0.26, gold).Shape = Enum.PartType.Ball
			for _, i in { -1, 1 } do
				make("Montant", x + 0.39 * i, 1, -79, 0.09, 1.96, 0.14, gold)
			end
		end
	end
end
local function annex(root, make)
	local mini = Mesh:bake("Mini-but", miniature)
	for _, sign in { -1, 1 } do
		local x = sign * 155
		make("Plateau cinq contre cinq", x, -0.29, 0, 35, 0.54, 83, R(58, 118, 81), Enum.Material.Grass)
		for _, side in { -1, 1 } do
			make("Ligne de touche", x + side * 15, 0.01, 0, 0.14, 0.035, 72, white)
			make("Ligne de but", x, 0.01, side * 36, 30, 0.035, 0.14, white)
			Mesh.put(mini, root, C(x, 0, 36 * side) * CFrame.Angles(0, if side == 1 then 0 else math.pi, 0))
		end
		make("Médiane annexe", x, 0.01, 0, 30, 0.035, 0.14, white)
		for j = -2, 2 do
			local frame = C(x + sign * 17.4, 0, j * 18) * CFrame.Angles(0, math.pi / 2, 0)
			Mesh.put(Mesh:bake("Grillage", fence), root, frame, V(0.75, 1, 1))
		end
	end
end
local function build(root, id, builder, block, text)
	local make = builder(root, CFrame.identity, block)
	local training = id == 5
	local mesh = Mesh:bake("Grillage", fence)
	local tree = District.grove()
	local gate = Mesh:bake("Portail de service", gates)
	for i, st in Plan.stands do
		local n = if st.count == 9 then 11 else 9
		local d = if n == 11 then 20 else 7
		local line = builder(root, st.frame, block)
		line(
			"Bande engazonnée",
			0,
			-0.39,
			d + 9,
			n * 24,
			0.28,
			32,
			if training then R(61, 106, 65) else R(87, 120, 59),
			Enum.Material.Grass
		)
		for j = 1, n do
			local x = (j - (n + 1) * 0.5) * 24
			if i ~= 1 or math.abs(x) > (if training then 108 else 60) then
				local edge = j == 1 or j == n
				if edge and n == 11 then
					Mesh.put(gate, root, st.frame * C(x, -0.29, d))
					line(
						"Accès entretien",
						x,
						-0.21,
						d - 2.85,
						11.24,
						0.13,
						12.85,
						concrete,
						Enum.Material.Concrete
					)
				elseif edge then
					Mesh.put(mesh, root, st.frame * C(math.sign(x) * 95, -0.29, d), V(22 / 24, 1, 1))
				else
					Mesh.put(mesh, root, st.frame * C(x, -0.29, d))
				end
			end
			if
				j % 2 == 0
				and (not training or n == 11 or math.abs(x) > 60)
				and (i ~= 1 or math.abs(x) > (if training then 111 else 67))
			then
				Mesh.put(tree, root, st.frame * C(x, -0.44, d + 15), V(1.05, if training then 1.2 else 1.58, 1.1)).CastShadow =
					true
			end
			if not training and (i ~= 1 or math.abs(x) > 24) and j > 1 and j < n then
				local trim = n == 9 and math.abs(x) == 72
				line(
					"Main courante",
					if trim then math.sign(x) * 66 else x,
					1.92,
					-3,
					if trim then 12 else 24,
					0.13,
					0.14,
					white,
					metal
				)
				for k = -1, 1 do
					if trim and math.abs(x + k * 8) > 72 then
						continue
					end
					line("Potelet", x + k * 8, 0.86, -3, 0.12, 2.24, 0.12, white, metal)
				end
				if not trim and j % 2 == 0 then
					local board = line("Partenaire", x, 0.89, -3.18, 19, 1.87, 0.18, wire)
					text(board, Enum.NormalId.Front, if i % 2 == 0 then "LES SAULES" else "FOOTBALL  LOCAL", white)
				end
			end
		end
		if not training and n == 11 then
			for _, s in { -1, 1 } do
				for _, y in { 1.92, 0.56 } do
					local a = st.frame * V(108 * s, y, -3)
					local b = st.frame * V(122 * s, y, -14)
					block(
						root,
						"Retour de main courante",
						V(0.14, 0.14, (b - a).Magnitude),
						CFrame.lookAt((a + b) * 0.5, b),
						white,
						metal
					)
				end
				line("Potelet de jonction", 115 * s, 0.88, -8.5, 0.14, 2.14, 0.14, white, metal)
				line("Potelet terminal", 108 * s, 0.88, -3, 0.14, 2.14, 0.14, white, metal)
				line("Potelet terminal", 122 * s, 0.88, -14, 0.14, 2.14, 0.14, white, metal)
			end
		end
		for j = 1, st.count do
			local bay = builder(root, Plan.place(st, j), block)
			local rows = Plan.rows(id, i, j)
			for row = 1, rows do
				local y, z = Plan.row(row)
				bay(
					"Gradin municipal",
					0,
					y / 2 - 0.2,
					z,
					24,
					y + 0.4,
					Constants.Stadium.Tread,
					concrete,
					Enum.Material.Concrete
				)
			end
		end
	end
	if training then
		Campus.academy(root, make, text)
		practice(root, make)
		annex(root, make)
	else
		Campus.saules(root, make, text)
	end
end
return table.freeze({ build = build })
