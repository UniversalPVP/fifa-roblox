local Shared = game:GetService("ReplicatedStorage").PleinAxe
local Constants = require(Shared.Constants)
local Plan = require(Shared.StadiumPlan)
local Mesh = require(script.Parent.VenueMesh)
local District = require(script.Parent.StadiumDistrict)
local V, C, R = Vector3.new, CFrame.new, Color3.fromRGB
local white, wire, teal = R(237, 235, 215), R(51, 76, 69), R(24, 78, 78)
local glass, brick, concrete = R(48, 72, 86), R(149, 90, 57), R(155, 146, 131)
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
				local x = side * (61 + j * 0.68)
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
local function clubhouse(make, text, training)
	local ext = if training then 74 else 39
	local h = if training then 20 else 10
	make(
		"Maison du club",
		0,
		h * 0.5,
		-121,
		ext * 2,
		h + 1,
		22,
		if training then white else brick,
		if training then Enum.Material.Concrete else Enum.Material.Brick
	)
	for floor = 0, if training then 1 else 0 do
		for j = -1, 1 do
			local x = j * ext * 0.63
			make("Baies", x, 5 + floor * 10, -109.87, ext * 0.55, 6, 0.37, glass, metal)
			for k = -3, 3 do
				make("Châssis", x + k * ext * 0.078, 5 + floor * 10, -109.58, 0.2, 6, 0.3, white, metal)
			end
		end
		make("Balcon", 0, 9.3 + floor * 10, -109, 2 * ext + 1, 0.63, 7.1, teal, metal).CastShadow = true
	end
	if training then
		for j = -6, 6 do
			make("Brise-soleil", j * 11.85, 10, -106, 0.73, 20, 1.4, white, metal)
		end
		local plate = make("Enseigne", 0, 15, -105, 43, 5, 0.44, teal)
		text(plate, Enum.NormalId.Back, "LES RIVES   /   ACADÉMIE", white)
	else
		for _, i in { -1, 1 } do
			make("Pente", 0, 11.9, -121 + i * 6, 83, 0.62, 12.85, wire, metal, i * 0.24)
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
			if i ~= 1 or x ~= 0 then
				Mesh.put(mesh, root, st.frame * C(x, -0.29, d))
			end
			if
				j % 2 == 0
				and (not training or n == 11 or math.abs(x) > 60)
				and (i ~= 1 or math.abs(x) > (if training then 88 else 58))
			then
				Mesh.put(tree, root, st.frame * C(x, -0.44, d + 15), V(1.05, if training then 1.2 else 1.58, 1.1)).CastShadow =
					true
			end
			if not training and (i ~= 1 or math.abs(x) > 24) then
				line("Main courante", x, 1.92, -3, 24, 0.13, 0.14, white, metal)
				for k = -1, 1 do
					line("Potelet", x + k * 8, 0.86, -3, 0.12, 2.24, 0.12, white, metal)
				end
				if j % 2 == 0 then
					local board = line("Partenaire", x, 0.89, -3.18, 19, 1.87, 0.18, wire)
					text(board, Enum.NormalId.Front, if i % 2 == 0 then "LES SAULES" else "FOOTBALL  LOCAL", white)
				end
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
			if i == 1 and rows > 0 then
				bay("Toit de tôle", 0, 13, 6.4, 24, 0.32, 15.2, wire, metal, 0.11).CastShadow = true
				bay("Fond de tribune", 0, 5.86, 12.7, 24, 12.56, 0.84, brick, Enum.Material.Brick)
				bay("Poteau", 11.4, 6.7, -0.32, 0.18, 14.2, 0.2, white, metal)
			end
		end
	end
	clubhouse(make, text, training)
	if training then
		practice(root, make)
		annex(root, make)
	end
end
return table.freeze({ build = build })
