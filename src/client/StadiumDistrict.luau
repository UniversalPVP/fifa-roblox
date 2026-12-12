local Shared = game:GetService("ReplicatedStorage").PleinAxe
local S = require(Shared.Constants).Stadium
local Mesh = require(script.Parent.VenueMesh)
local District = {}
local V, C, R = Vector3.new, CFrame.new, Color3.fromRGB
local r = Random.new(572)
local white, concrete, ash, iron = R(224, 221, 202), R(171, 166, 153), R(70, 73, 71), R(53, 61, 64)
local glass, glass2 = R(66, 83, 91), R(108, 126, 133)
local bark = R(88, 69, 55)
local function ridge(g)
	local rings = {}
	for i, dist in { 600, 668, 749, S.Horizon - 18 } do
		local row = {}
		local height = ({ -8, 24, 58, 97 })[i]
		for j = 1, 104 do
			local a = j * 2 * math.pi / 104
			local y = height
				* (
					1
					+ 0.18 * math.sin(5 * a + i)
					+ 0.1 * math.sin(11 * a + i)
					+ 0.045 * math.sin(22 * a)
					+ r:NextNumber(-0.056, 0.056)
				)
			row[j] = V(math.sin(a) * dist, y, math.cos(a) * dist)
		end
		rings[i] = row
	end
	local tones = { R(75, 101, 63), R(82, 104, 75), R(87, 109, 96), R(102, 123, 128) }
	for i = 1, 3 do
		local a, b = rings[i], rings[i + 1]
		for j = 1, #a do
			local k = j % #a + 1
			local near, far = tones[i], tones[i + 1]
			local function gradient(p, q, u, col1, col2, col3)
				local m = g.mesh
				local function color(c)
					if not g.colors[c] then
						g.colors[c] = m:AddColor(c, 1)
					end
					return g.colors[c]
				end
				local face = m:AddTriangle(g:vertex(p), g:vertex(q), g:vertex(u))
				m:SetFaceColors(face, { color(col1), color(col2), color(col3) })
			end
			gradient(a[j], b[j], b[k], near, far, far)
			gradient(a[j], b[k], a[k], near, far, near)
		end
	end
end

local function grove(g)
	for j = -2, 2 do
		local p = C(j * 9 + r:NextNumber(-1.6, 1.6), 0, r:NextNumber(-1.8, 1.8))
		local h = r:NextNumber(9.8, 17.4)
		local base = R(50, 85, 58):Lerp(R(113, 131, 56), r:NextNumber())
		local dark = base:Lerp(R(16, 54, 41), 0.45)
		g:loft(p, 6, { { 0, 0.49, 0.5, bark }, { h * 0.7, 0.22, 0.21, bark } })
		for b = 1, 3 do
			local off = if b == 1 then V(0, 0, 0) else V((b * 2 - 5) * 2.55, -h * 0.225, b - 2.5)
			local w = if b == 1 then h * 0.31 else h * 0.21
			g:loft(p * C(off) * CFrame.Angles(0, b * 0.7, b * 0.078 - 0.12), 7, {
				{ h * 0.56, w * 0.49, w * 0.43, dark },
				{ h * 0.74, w, w, dark, 0.31 },
				{ h * 0.93, w * 0.84, w * 0.77, base, -0.12 },
				{ h * 1.07, w * 0.29, w * 0.27, base:Lerp(R(152, 165, 86), 0.24), 0.32 },
			})
		end
	end
end

function District.grove()
	return Mesh:bake("Platanes", grove)
end
local function car(g)
	g:box(V(0, 1.02, 0), 3.7, 1.22, 8.3, white)
	g:loft(
		C(0, 0, 0.32),
		8,
		{ { 1.56, 2, 3.8, glass }, { 2.69, 1.72, 2.52, glass, 0.18 }, { 2.81, 1.7, 2.48, white, 0.18 } }
	)
	g:box(V(0, 1, -4.18), 2.04, 0.46, 0.13, iron)
	for _, i in { -1, 1 } do
		g:box(V(i * 1.39, 1.24, -4.18), 0.69, 0.36, 0.13, white)
		g:box(V(i * 1.31, 1.25, 4.18), 0.81, 0.38, 0.13, R(179, 65, 41))
		for _, j in { -1, 1 } do
			g:loft(
				C(i * 1.7, 0.58, 2.47 * j) * CFrame.Angles(0, 0, math.pi / 2),
				8,
				{ { -0.24, 0.62, 0.62, iron }, { 0.24, 0.62, 0.62, iron } }
			)
		end
	end
end

local function building(g, index)
	local stucco = ({ R(193, 170, 141), R(172, 110, 79), R(185, 184, 171), R(218, 203, 177) })[index]
	local roof = R(103, 98, 87)
	local floors = ({ 4, 6, 9, 5 })[index]
	local h = 6.4 * floors + 1.6
	g:box(V(0, h / 2, 0), 40, h, 28, stucco)
	g:box(V(0, h + 0.25, 0), 40.87, 0.74, 28.8, concrete)
	g:box(V(0, h + 0.68, 0), 39, 0.23, 27, roof)
	g:box(V(-7, h + 2.35, 1), 12, 3.7, 9, concrete)
	g:box(V(7, h + 1.53, 4), 5, 1.68, 5, glass2)
	for j = 1, floors do
		local y = (j - 0.5) * 6.4
		for _, i in { -1, 1 } do
			local sign = i
			for k = -2, 2 do
				local tint = if r:NextNumber() < 0.27 then glass2 else glass
				g:box(V(k * 7.5, y, sign * 14), 4.4, 3.48, 0.29, tint)
				if j > 1 and i == -1 and (k == 1 or k == -2) then
					g:box(V(k * 7.5, y - 2.16, -15.27), 6.5, 0.4, 3, concrete)
					g:box(V(k * 7.5, y - 1.11, -16.72), 6.5, 1.86, 0.19, iron)
				end
			end
			if j % 2 == 1 or index == 3 then
				g:box(V(i * 20, y, 0), 0.24, 2.7, 23, glass)
			end
		end
	end
	g:box(V(0, 2.77, -14.26), 4.88, 5.64, 0.55, iron)
	g:box(V(0, 5.78, -15.28), 7, 0.31, 3, concrete)
end
local function road(g)
	g:box(V(0, 0.15, 0), 48, 0.35, 18, ash)
	for i = -2, 2 do
		g:box(V(i * 9.6, 0.34, 0), 4.2, 0.03, 0.17, white)
	end
	for _, s in { -1, 1 } do
		g:box(V(0, 0.33, s * 10.86), 48, 0.65, 3.75, concrete)
		g:box(V(0, 0.35, s * 8.46), 48, 0.032, 0.18, white)
	end
	g:bar(V(14, 0.6, 10), V(14, 13, 10), 0.28, iron)
	g:bar(V(14, 13, 10), V(14, 13.8, 6), 0.21, iron)
	g:box(V(14, 13.8, 5.33), 0.83, 0.32, 1.9, glass2)
end
local function parking(g)
	g:box(V(0, 0.15, -1.5), 48, 0.35, 35, R(98, 97, 90))
	for _, i in { -1, 1 } do
		for j = -4, 4 do
			g:box(V(j * 5.96, 0.34, 10 * i), 0.12, 0.03, 10.8, white)
		end
		g:box(V(0, 0.35, 15.4 * i), 48, 0.13, 0.42, concrete)
	end
end

function District.build(_arena, scenery)
	local root = Instance.new("Folder")
	root.Name, root.Parent = "Quartier du stade", scenery
	local hills = Mesh:bake("Collines", ridge)
	local avenue = Mesh:bake("Avenue", road)
	local lot = Mesh:bake("Parc de stationnement", parking)
	local woods = District.grove()
	local cross = Mesh:bake("Carrefour", function(g)
		g:box(V(0, 0.15, 0), 18.1, 0.35, 20, ash)
		for j = -4, 4 do
			g:box(V(j * 1.67, 0.35, 6.6), 0.89, 0.03, 3.8, white)
		end
	end)
	for _, i in { -1, 1 } do
		for _, j in { -1, 1 } do
			Mesh.put(cross, root, C(i * 192, -1.02, j * 154))
		end
	end
	local auto = Mesh:bake("Voiture", car)
	local buildings = {}
	local paint = { R(172, 77, 59), R(70, 102, 133), R(189, 188, 183), R(91, 97, 96), white, R(64, 68, 82) }
	for i = 1, 4 do
		buildings[i] = Mesh:bake("Résidence " .. i, function(g)
			building(g, i)
		end)
	end
	Mesh.put(hills, root, C(0, 0, 0)).DoubleSided = true
	for n = 1, 4 do
		local ns = n % 2 == 1
		local frame = CFrame.Angles(0, (n - 1) * math.pi * 0.5, 0) * C(0, -1.02, if ns then 154 else 192)
		local length = if ns then 8 else 6
		for j = 1, length do
			local p = frame * C((j - 0.5 - length * 0.5) * 48, 0, 0)
			Mesh.put(avenue, root, p)
			local align = p * C(0, 0, 31)
			if j > 1 and j < length and j % 3 ~= 1 then
				Mesh.put(lot, root, align)
				for _, sign in { -1, 1 } do
					for k = 1, 8 do
						if r:NextNumber() < 0.73 then
							local item = Mesh.put(
								auto,
								root,
								align
									* C((k - 4.5) * 5.96, 0.34, sign * 10)
									* CFrame.Angles(0, if sign == 1 then 0 else math.pi, 0)
							)
							item.Color = paint[r:NextInteger(1, #paint)]
						end
					end
				end
			else
				Mesh.put(woods, root, align)
			end
			Mesh.put(woods, root, p * C(0, 0.35, -14)).CastShadow = true
			Mesh.put(woods, root, p * C(0, 0.04, 52))
			if j % 4 ~= 1 then
				local pos = p * C(0, 0, 75 + r:NextNumber(-2, 6))
				Mesh.put(buildings[r:NextInteger(1, 4)], root, pos).CastShadow = true
			end
			for k = 1, 2 do
				local far = p * C(k * 23 - 35, -1, 125 + r:NextNumber(-5, 12))
				Mesh.put(buildings[r:NextInteger(1, 4)], root, far, V(0.68, r:NextNumber(0.74, 1.51), 0.83))
			end
		end
		for j = -6, 6 do
			local cf = frame * C(j * 63, -1, 169)
			Mesh.put(woods, root, cf, V(1.7, 1.6, 1.6))
		end
		task.wait()
	end
	for j = 0, 39 do
		local side = CFrame.Angles(0, j * math.pi / 20, 0) * C(0, -1.7, 407)
		Mesh.put(woods, root, side, V(1.71, 1.3 + math.sin(j) * 0.45, 1.6))
	end
	root:SetAttribute("Horizon", S.Horizon)
end
return District
