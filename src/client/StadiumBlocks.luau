-- Perimeter plots have their own frontage, entrances and level heights.
local Mesh = require(script.Parent.VenueMesh)
local Bay = require(script.Parent.ArchitecturalBay)
local V, C, R = Vector3.new, CFrame.new, Color3.fromRGB
local pearl, clay, sand, concrete = R(218, 215, 198), R(165, 94, 64), R(189, 164, 128), R(158, 157, 150)
local iron, slate, bronze = R(47, 58, 66), R(77, 94, 102), R(141, 113, 77)
local types = {
	{ "Résidence en terre cuite", 4, clay },
	{ "Bureaux du parc", 5, pearl },
	{ "Logements en attique", 6, sand },
	{ "Atelier de maintenance", 1, slate },
}
local function balcony(g, p, w)
	g:bar(p(0, 0.1, -1.47), p(w, 0.1, -1.47), 2.96, concrete, 0.31)
	for i = 0, 8 do
		local x = w * i / 8
		g:bar(p(x, 0.15, -2.81), p(x, 2.52, -2.81), 0.092, iron)
	end
	for _, y in { 0.44, 2.5 } do
		g:bar(p(0, y, -2.81), p(w, y, -2.81), 0.12, iron)
		for _, x in { 0, w } do
			g:bar(p(x, y, -2.81), p(x, y, 0), 0.11, iron)
		end
	end
end
local function deck(g, h, w, d)
	g:box(V(0, h + 0.1, 0), w + 0.44, 0.32, d + 0.44, slate)
	for _, s in { -1, 1 } do
		g:box(V(0, h + 0.52, s * d / 2), w + 0.36, 0.87, 0.36, pearl)
		g:box(V(s * w / 2, h + 0.52, 0), 0.36, 0.87, d, pearl)
	end
end
local function plant(g, h)
	g:box(V(-6, h + 1.82, 2), 9, 3.54, 8, iron)
	for i = 1, 6 do
		g:box(V(-6, h + i * 0.55, 2), 9.38, 0.26, 8.34, concrete)
	end
	g:box(V(-6, h + 3.72, 2), 9.49, 0.29, 8.44, slate)
	for x = 4, 10, 6 do
		g:box(V(x, h + 0.94, -1), 4.6, 1.56, 6, iron)
		for j = -2, 2 do
			g:box(V(x, h + 1.8, j - 1), 4.28, 0.19, 0.52, slate)
		end
	end
end
local function workshop(g)
	-- Two northlight ridges. Each sawtooth has its own triangular end returns.
	local y = 10
	for i = 0, 1 do
		local z = -14 + i * 14
		local a, b, c, d = V(-21, y, z), V(-21, y + 4.4, z + 12), V(21, y + 4.4, z + 12), V(21, y, z)
		g:face(a, b, c, d, slate)
		local e, f = V(-21, y, z + 14), V(21, y, z + 14)
		g:face(b, e, f, c, R(100, 136, 153))
		for x = -21, 21, 3 do
			g:bar(V(x, y, z), V(x, y + 4.4, z + 12), 0.112, concrete)
			g:bar(V(x, y + 4.4, z + 12), V(x, y, z + 14), 0.125, pearl)
		end
		for _, s in { -1, 1 } do
			local p, q, r = V(s * 21, y, z), V(s * 21, y + 4.4, z + 12), V(s * 21, y, z + 14)
			g:tri(
				g:vertex(p),
				g:vertex(if s == 1 then q else r),
				g:vertex(if s == 1 then r else q),
				slate,
				V(s, 0, 0)
			)
		end
	end
end
local function block(g, index)
	local spec = types[index]
	local office, shop = index == 2, index == 4
	local h, w, d = 0, 42, 28
	for level = 1, spec[2] do
		local ground = level == 1
		local attic = level == spec[2] and not shop
		if attic then
			deck(g, h, w, d)
			w, d = 34, 20
			h += 0.24
		end
		local height = if shop then 10 elseif ground then 9.5 else 8.85
		for side = 0, 3 do
			local length = if side % 2 == 0 then w else d
			local span = if side % 2 == 0 then d else w
			local count = if side % 2 == 0 then (if attic then 4 else 5) else (if attic then 2 else 3)
			local bay = length / count
			local origin = CFrame.Angles(0, side * math.pi / 2, 0) * C(-length / 2, h, -span / 2)
			for k = 1, count do
				local x = (k - 1) * bay
				local function p(u, y, z)
					return origin * V(u + x, y, z)
				end
				local entrance = ground and k == (count + 1) / 2 and side % 2 == 0
				local loggia = not ground and not office and not attic and side % 2 == 0 and (k == 1 or k == count)
				local color = if ground
					then concrete
					elseif attic then slate
					elseif k == 2 and not office then pearl
					else spec[3]
				if shop and side == 0 and (k == 2 or k == 4) then
					for i = 0, 14 do
						Bay.plane(
							g,
							p,
							0,
							bay,
							i * 0.55,
							i * 0.55 + 0.55,
							0.52,
							if i % 2 == 0 then iron else slate
						)
					end
					g:bar(p(0, 8.26, 0.24), p(bay, 8.26, 0.24), 0.56, iron, 0.3)
					Bay.plane(g, p, 0, bay, 8.38, height, 0, color)
					for _, u in { 0, bay } do
						g:bar(p(u, 0, 0.24), p(u, 8.4, 0.24), 0.5, iron)
					end
				else
					local style = if entrance or loggia
						then "Porte"
						elseif office or ground then "Bureau"
						else "Logement"
					Bay.opening(
						g,
						p,
						bay,
						height,
						style,
						color,
						if entrance then 1.67 elseif office then 0.88 else 0.66,
						k + side + level
					)
				end
				if entrance then
					g:bar(p(-0.27, 8.21, -1.82), p(bay + 0.27, 8.21, -1.82), 3.8, iron, 0.37)
					for _, u in { 0.6, bay - 0.6 } do
						g:bar(p(u, 9.25, 0), p(u, 8.27, -3.23), 0.089, bronze)
					end
				elseif loggia then
					balcony(g, p, bay - 0.23)
				elseif office then
					g:bar(p(0.06, 0, -0.34), p(0.06, height, -0.34), 0.22, bronze, 0.82)
				end
			end
			if office or ground then
				g:bar(
					origin * V(-0.16, height - 0.18, -0.21),
					origin * V(length + 0.16, height - 0.18, -0.21),
					0.55,
					pearl,
					0.39
				)
			end
		end
		h += height
	end
	if shop then
		workshop(g)
	else
		deck(g, h, w, d)
		plant(g, h)
	end
end
local function build(root, frame, n, length)
	-- The service end of each street needs a delivery court. Other plots have
	-- a footway to the parking aisle and a setback for overhanging balconies.
	local plots = if length == 8 then { 1, 2, 3, 5, 7, 8 } else { 1, 2, 4, 6 }
	for k, j in plots do
		local kind = if k == 1 then 4 else (j + n) % 3 + 1
		local base = frame * C((j - 0.5 - length * 0.5) * 48, 0.28, 0)
		local plot = base * C(0, 0, if kind == 4 then 57 else 72)
		local spec = types[kind]
		local house = Mesh.put(
			Mesh:bake(spec[1], function(g)
				block(g, kind)
			end),
			root,
			plot
		)
		house.CastShadow = true
		house:SetAttribute("Usage", spec[1])
		house:SetAttribute("Parcel", n * 10 + j)
		house:SetAttribute("Front", plot)
		house:SetAttribute("Storeys", spec[2])
		local frontage = Mesh:bake(if kind == 4 then "Cour de livraison" else "Parvis des immeubles", function(g)
			local depth = if kind == 4 then 30.3 else 10.1
			g:box(V(0, -0.17, -14 - depth / 2), 44, 0.34, depth, concrete)
			for _, u in { -18, 18 } do
				g:box(V(u, 0.34, -15.6), 0.42, 1.34, 0.42, iron)
				g:box(V(u, 1.05, -15.6), 0.5, 0.15, 0.5, pearl)
			end
		end)
		Mesh.put(frontage, root, plot)
	end
end
return table.freeze({ build = build })
