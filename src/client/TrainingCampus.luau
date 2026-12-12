local Shared = game:GetService("ReplicatedStorage").PleinAxe
local Plan = require(Shared.StadiumPlan)
local Mesh = require(script.Parent.VenueMesh)
local V, C, R = Vector3.new, CFrame.new, Color3.fromRGB
local pearl, zinc, steel, ink = R(240, 239, 229), R(179, 185, 188), R(89, 99, 111), R(31, 42, 55)
local concrete, cobalt, glass = R(158, 157, 150), R(29, 91, 177), R(53, 83, 104)

local Bay = require(script.Parent.ArchitecturalBay)
local function stand(g)
	-- Two viewing levels with the press boxes recessed under the balcony.
	g:box(V(0, 10.83, 19.36), 24, 4.8, 11.92, steel)
	g:box(V(0, 4.14, 24.21), 24, 8.7, 2.1, steel)
	for i = 0, 3 do
		local function at(u, y, d)
			return V(-12 + 6 * i + u, 7.92 + y, 12.39 + d)
		end
		Bay.opening(g, at, 6, 4.46, "Bureau", steel, 0.79, i)
	end
	g:box(V(0, 12.67, 11.06), 24, 0.68, 3.8, zinc)
	g:box(V(0, 12.29, 9.23), 24, 0.37, 0.45, ink)
	g:box(V(0, 13.17, 9.22), 24, 1.39, 0.42, pearl)
	for j = 0, 3 do
		local h, d = Plan.gallery(j)
		g:box(V(0, (h + 12.9) / 2, d), 24, h - 12.9, 2.51, concrete)
		g:bar(V(11, h, d), V(11, h + 2.55, d), 0.092, cobalt)
		g:bar(V(11, h + 1.93, d - 1.255), V(11, h + 3.16, d + 1.255), 0.11, cobalt)
	end
	for j = -4, 4 do
		g:box(V(j * 3, 14.4, 9.44), 0.074, 2.52, 0.076, cobalt)
	end
	for j = 1, 3 do
		g:box(V(0, 13.68 + j * 0.66, 9.44), 24, 0.089, 0.092, cobalt)
	end
	g:box(V(0, 18.54, 23.51), 24, 10.83, 3.76, ink)
	for i = 0, 3 do
		local function at(u, y, d)
			return V(-12 + 6 * i + u, 16.56 + y, 20.56 + d)
		end
		Bay.opening(g, at, 6, 5.25, "Bureau", ink, 0.88, i)
	end
	for j = -7, 7 do
		g:box(V(j * 1.6, 11.72, 25.39), 1.56, 24.38, 0.26, zinc)
	end
end
local function wing(g)
	-- Fold the roof back into the side panel, projecting around the press gallery.
	local yz =
		{ { 26.4, -5.7 }, { 23.98, 25.6 }, { 10.81, 25.6 }, { 12.34, 8.95 }, { 17.3, 15.2 }, { 26.4, -5.7 } }
	for j = 1, #yz - 1 do
		local a, b = yz[j], yz[j + 1]
		local u, v = V(0, a[1], a[2]), V(0, b[1], b[2])
		local c = V(0, 18.1, 19.9)
		for _, side in { -1, 1 } do
			local delta = V(side * 0.35, 0, 0)
			local x, y = if side > 0 then u else v, if side > 0 then v else u
			g:tri(
				g:vertex(c + delta),
				g:vertex(x + delta),
				g:vertex(y + delta),
				if side == 1 then zinc else steel,
				V(side, 0, 0)
			)
		end
		g:bar(u, v, 0.79, pearl, 0.36)
	end
	for j = 9, 23 do
		local z = 9 + j * 0.694
		local y = if z < 15.2 then 12.34 + (z - 8.95) * 4.96 / 6.25 else 10.81 + (25.6 - z) * 1.53 / 16.65
		local top = 26.4 - (z + 5.7) * 2.42 / 31.3
		for _, s in { -1, 1 } do
			g:bar(V(s * 0.361, y, z), V(s * 0.361, top, z), 0.066, zinc)
		end
	end
end
local function folded(g)
	local function upper(x, z)
		return V(x, 26 - (z + 5.7) * 0.07732, z)
	end
	local function lower(x, z)
		return V(x, 25.17 - (z + 5.7) * 0.127, z)
	end
	g:box(C(0, 25.15, 9.95) * CFrame.Angles(0.0772, 0, 0), 24, 0.5, 31.42, zinc)
	g:box(V(0, 25.93, -5.62), 24, 1.08, 0.54, pearl)
	g:box(V(0, 25.21, -5.51), 24, 0.39, 0.61, steel)
	for i = -5, 6 do
		g:bar(upper(i * 2, -5.5) + V(0, 0.5, 0), upper(i * 2, 25.4) + V(0, 0.5, 0), 0.105, pearl)
	end
	for _, x in { -10, 0, 10 } do
		g:bar(lower(x, -5.5), lower(x, 24), 0.32, steel)
		for i = 0, 8 do
			local z = -5.5 + i * 3.2
			g:bar(upper(x, z), lower(x, z + 3.2), 0.132, steel)
			g:bar(lower(x, z), upper(x, z), 0.126, zinc)
		end
		g:bar(lower(x, 21), V(x, 16, 21), 0.34, zinc)
	end
	for j = 0, 6 do
		local z = 3.67 * j - 2
		g:bar(lower(-12, z), lower(12, z), 0.17, steel)
	end
	g:box(V(0, 24.71, -4.55), 8, 0.29, 0.88, ink)
	g:box(V(0, 24.51, -4.55), 7.83, 0.15, 0.65, pearl)
end
local function bleacherStairs(g)
	for j = 1, 11 do
		local y = 0.634 * j
		local x = 11.35 - j * 0.98
		g:box(V(x, y / 2 - 0.23, 0), 0.99, y + 0.44, 4.63, concrete)
		g:box(V(x + 0.41, y, 0), 0.16, 0.06, 4.58, pearl)
		if j % 2 == 1 then
			for _, k in { -1, 1 } do
				g:bar(V(x, y - 0.05, k * 2.2), V(x, y + 2.35, k * 2.2), 0.118, cobalt)
			end
		end
	end
	for _, k in { -1, 1 } do
		g:bar(V(0.42, 9.43, 2.2 * k), V(10.7, 2.8, 2.2 * k), 0.135, cobalt)
	end
end
local function saules(root, make, text)
	local module = Mesh:bake("Galerie de presse", stand)
	local edge = Mesh:bake("Joue pliée", wing)
	local zincRoof = Mesh:bake("Pli de zinc", folded)
	local frame = Plan.stands[1].frame
	for j = 3, 7 do
		local cf = Plan.place(Plan.stands[1], j)
		Mesh.put(module, root, cf)
		if j ~= 5 then
			make("Socle", (5 - j) * 24, 4.11, -103.7, 24, 8.7, 10.8, concrete, Enum.Material.Concrete)
		end
		local roof = Mesh.put(zincRoof, root, cf)
		roof.Name = "Toiture"
		roof.CastShadow = true
	end
	local plate = make("Club", 0, 13.2, -94.89, 37, 1.47, 0.24, cobalt)
	text(plate, Enum.NormalId.Back, "T R I B U N E    D ’ H O N N E U R", pearl, Enum.Font.GothamBlack)
	for _, s in { -1, 1 } do
		Mesh.put(edge, root, frame * C(60 * s, 0, 0))
		make("Acrotère latéral", s * 72, 3.48, -98.6, 24, 7.88, 0.7, concrete, Enum.Material.Concrete)
		for j = 0, 8 do
			make("Montant bleu", s * (60 + j * 3), 8.06, -98.66, 0.08, 2.45, 0.085, cobalt)
		end
		for j = 0, 2 do
			make("Lisse", s * 72, 7.59 + j * 0.81, -98.66, 24, 0.083, 0.086, cobalt)
		end
		local stair = Mesh:bake("Accès aile", bleacherStairs)
		Mesh.put(stair, root, C(s * 84, 0, -95.48) * CFrame.Angles(0, if s == 1 then 0 else math.pi, 0))
	end
end

-- Plan of the concave gallery and the two curved wings.
local function path(j, y, d)
	local s = math.sign(j)
	local x = math.abs(j)
	if x <= 12 then
		return V(5 * j, y, -114 - d)
	end
	local a = (x - 12) * math.pi / 24
	return V(s * (60 + (24 + d) * math.sin(a)), y, -90 - (24 + d) * math.cos(a))
end
local function wingBand(g)
	local function edge(i, y, d)
		return path(i, y, d)
	end
	for i = -24, 23 do
		local function line(y, d, h, k, color)
			g:face(path(i, y, d), path(i + 1, y, d), path(i + 1, h, k), path(i, h, k), color)
		end
		-- Travel over each continuous change of section until the rear coping.
		local entrance = i == -1 or i == 0
		local sill = if entrance then 0 else 1.33
		line(-0.5, 0, sill, 0, steel)
		local width = (path(i, 0, 0) - path(i + 1, 0, 0)).Magnitude
		local function lower(x, y, d)
			return path(i + 1 - x / width, y + sill, d)
		end
		Bay.opening(
			g,
			lower,
			width,
			8.85 - sill,
			if entrance then "Porte" else "Bureau",
			ink,
			if entrance then 1.61 else 0.65,
			i
		)
		line(8.85, 0, 8.85, -3, ink)
		line(8.85, -3, 11.38, -3, pearl)
		line(11.38, -3, 11.38, 0, zinc)
		local function upper(x, y, d)
			return path(i + 1 - x / width, y + 11.38, d)
		end
		Bay.opening(g, upper, width, 5.88, "Bureau", zinc, 0.55, i + 1)
		line(17.26, 0, 17.26, -2.36, steel)
		line(17.26, -2.36, 20.44, -2.36, pearl)
		line(20.44, -2.36, 20.44, 21, zinc)
		line(20.44, 21, 0, 21, pearl)

		g:bar(path(i, 17.26, -2.4), path(i, 20.43, -2.4), 0.065, zinc)
		g:bar(path(i, 8.85, -3.04), path(i, 11.39, -3.04), 0.064, zinc)
		g:bar(path(i, 20.57, -2.37), path(i + 1, 20.57, -2.37), 0.31, pearl)
		g:bar(path(i, 20.57, 21), path(i + 1, 20.57, 21), 0.34, pearl)
		if i % 2 == 0 then
			if i ~= 0 then
				g:bar(path(i, -0.5, -2.01), path(i, 9, -2.01), 0.31, zinc)
			end
			g:bar(path(i, 11.36, -1), path(i, 17.39, -1), 0.29, pearl, 0.66)
		end
	end
	for _, s in { -24, 24 } do
		-- Each wing ends in a sheltered entrance and high windows.
		local width = 21 / 3
		-- Finish the end of the spandrel before cutting the windows. The last
		-- mullion of the curved facade terminates inside this solid pier.
		g:box(edge(s, 9.98, -1.47), 3.12, 20.91, 1.29, pearl)

		for k = 1, 3 do
			local function endPoint(x, y, d)
				local u = (k - 1) * width + x
				return edge(s, y, if s > 0 then 21 - u else u) - V(0, 0, d)
			end
			local function lower(x, y, d)
				return endPoint(x, y - 0.45, d)
			end
			local function upper(x, y, d)
				return endPoint(x, y + 10.24, d)
			end
			Bay.opening(
				g,
				lower,
				width,
				9.31,
				if k == (if s > 0 then 1 else 3) then "Porte" else "Bureau",
				pearl,
				if k == (if s > 0 then 1 else 3) then 1.94 else 0.92,
				k
			)
			Bay.plane(g, endPoint, 0, width, 8.86, 10.24, 0, zinc)
			Bay.opening(g, upper, width, 8.66, "Bureau", pearl, 0.98, k + 1)
			Bay.plane(g, endPoint, 0, width, 18.9, 20.44, 0, pearl)
			g:bar(endPoint(0, 8.87, -1.47), endPoint(width, 8.87, -1.47), 3.12, steel, 0.31)
			g:bar(endPoint(0, 8.99, -3), endPoint(width, 8.99, -3), 0.19, pearl, 0.52)
		end
	end
end
local function courtyard(root, make)
	-- Follow the curve of the cantilever. The warm wash sits below the drip edge.
	for j = -22, 22, 4 do
		local a, b = path(j - 2, 8.74, -2.62), path(j + 2, 8.74, -2.62)
		local center = (a + b) / 2
		local line = make(
			"Sous-face éclairée",
			0,
			0,
			0,
			0.27,
			0.17,
			(a - b).Magnitude - 0.65,
			R(255, 215, 156),
			Enum.Material.Neon
		)
		line.CFrame = CFrame.lookAt(center, b)
		if (j + 22) % 8 == 0 or j == 22 then
			local lamp = Instance.new("PointLight")
			lamp.Color = R(255, 209, 147)
			lamp.Brightness, lamp.Range = 1.65, 30
			lamp.Parent = line
		end
	end
	local tower = Mesh:bake("Mât des annexes", function(g)
		g:loft(CFrame.identity, 8, {
			{ 0, 0.61, 0.61, steel },
			{ 1.4, 0.61, 0.61, zinc },
			{ 1.6, 0.38, 0.38, steel },
			{
				27,
				0.17,
				0.17,
				steel,
			},
		})
		g:bar(V(-2.87, 26.5, 0), V(2.87, 26.5, 0), 0.23, zinc)
		for _, s in { -1, 1 } do
			g:bar(V(0, 24, 0), V(s * 2.35, 26.48, 0), 0.15, steel)
			g:box(C(s * 1.52, 27.15, 0) * CFrame.Angles(-0.74, 0, 0), 2.73, 1.66, 0.52, ink)
		end
	end)
	for _, s in { -1, 1 } do
		for _, z in { -24, 24 } do
			local cf = C(s * 174.6, -0.46, z) * CFrame.Angles(0, s * math.pi / 2, 0)
			Mesh.put(tower, root, cf)
			for _, k in { -1, 1 } do
				local bulb =
					make("Optique de l’annexe", 0, 0, 0, 2.52, 1.45, 0.11, R(213, 237, 255), Enum.Material.Neon)
				bulb.CFrame = cf * C(k * 1.52, 27.15, 0) * CFrame.Angles(-0.74, 0, 0) * C(0, 0, -0.29)
				if k == 1 then
					local lamp = Instance.new("SpotLight")
					lamp.Angle, lamp.Range, lamp.Brightness = 110, 60, 3.8
					lamp.Color = R(222, 239, 255)
					lamp.Parent = bulb
				end
			end
		end
	end
end
local function academy(root, make, text)
	courtyard(root, make)
	local shell = Mesh:bake("Galerie des Rives", wingBand)
	Mesh.put(shell, root, CFrame.identity).CastShadow = true
	local board = make("Enseigne", 0, 18.79, -111.5, 51, 2.95, 0.36, ink)
	text(board, Enum.NormalId.Back, "L E S   R I V E S     /     A C A D É M I E", pearl, Enum.Font.GothamBlack)
	for _, s in { -1, 1 } do
		for j = 1, 4 do
			local x = (j * 12 + 4) * s
			make("Lanterneau", x, 20.74, -126, 9, 0.72, 8, steel, Enum.Material.Metal)
			make("Verre", x, 21.13, -126, 8.66, 0.22, 7.63, glass, Enum.Material.Glass)
			for k = -2, 2 do
				make("Parclose", x + 1.6 * k, 21.29, -126, 0.1, 0.13, 7.9, zinc)
			end
		end
		make("Accès terrain", s * 99.87, 0.01, -85, 12.35, 0.11, 10, concrete, Enum.Material.Concrete)
		for _, k in { -1, 1 } do
			make(
				"Montant du porche",
				s * 100.97 + k * 3.64,
				4.35,
				-87.56,
				0.23,
				8.95,
				0.28,
				steel,
				Enum.Material.Metal
			)
		end
	end
end
return table.freeze({ saules = saules, academy = academy })
