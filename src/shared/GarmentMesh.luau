-- Patterns use driver-local coordinates. Only the baked, centred template
-- is shared. Each occurrence gets its own pose bones and palette.
local Mesh = require(script.Parent.CharacterMesh)
local Garment = {}
Garment.__index = Garment
local cache = {}
local edits = {}
local portraits = {}
local function trim(key)
	if not string.find(key, "@", 1, true) then
		return
	end
	-- Four unique facial meshes per player, shared hair and garments.
	-- Cycling the editor must not invalidate both starting elevens.
	local squad = string.find(key, "/club", 1, true) ~= nil
	local pool = if squad then portraits else edits
	table.insert(pool, key)
	while #pool > (if squad then 104 else 40) do
		local oldest = pool[1]
		if
			not Mesh.release(
				"tailor/" .. oldest,
				if cache[oldest].combs then "tailor/" .. oldest .. "/combs" else nil
			)
		then
			break
		end
		cache[oldest] = nil
		table.remove(pool, 1)
	end
end
local v = Vector3.new

function Garment.new()
	return setmetatable(
		{ points = {}, faces = {}, axes = {}, lower = Vector3.one * math.huge, upper = -Vector3.one * math.huge },
		Garment
	)
end

function Garment:axis(name, pivot)
	self.axes[name] = pivot
end

function Garment:point(p, shade, axis, weight)
	if self.warp then
		p = self.warp(p)
	end
	local i = #self.points + 1
	self.lower = self.lower:Min(p)
	self.upper = self.upper:Max(p)
	self.points[i] = { p = p, shade = shade or 1, axis = axis, weight = weight, normal = Vector3.zero }
	return i
end

function Garment:ring(count, at)
	local ring = table.create(count)
	for j = 0, count - 1 do
		ring[j + 1] = self:point(at(2 * math.pi * j / count, j))
	end
	return ring
end

function Garment:face(i, j, k, map)
	local a, b, c = self.points[i], self.points[j], self.points[k]
	local n = (b.p - a.p):Cross(c.p - a.p)
	if n.Magnitude < 0.0000001 then
		return
	end
	n = n.Unit
	a.normal += n
	b.normal += n
	c.normal += n
	table.insert(self.faces, { i, j, k, map })
end

function Garment:sew(lower, upper, map, skip)
	for j = 1, #lower do
		if skip and skip(j - 1) then
			continue
		end
		local nextJ = j % #lower + 1
		self:face(lower[j], upper[j], lower[nextJ], map)
		self:face(lower[nextJ], upper[j], upper[nextJ], map)
	end
end

function Garment:cap(ring, top, map)
	for j = 2, #ring - 1 do
		self:face(ring[1], ring[if top then j + 1 else j], ring[if top then j else j + 1], map)
	end
end

-- Sweep an anatomical section from its distal end to its proximal end.
function Garment:loft(count, rows, point, open, previous)
	for i, row in rows do
		local ring = self:ring(count, function(a, j)
			return point(row, a, j, i)
		end)
		if previous then
			self:sew(previous, ring)
		elseif open ~= true then
			self:cap(ring, false)
		end
		previous = ring
	end
	if not open then
		self:cap(previous, true)
	end
	return previous
end

local function bake(self, mesh)
	local base, bones, colors = nil, {}, {}
	if self.bindRoot or next(self.axes) then
		base = mesh:AddBone({ Name = "Base", CFrame = CFrame.identity, Virtual = false })
		for name, offset in self.axes do
			bones[name] = mesh:AddBone({
				Name = name,
				ParentId = base,
				CFrame = CFrame.new(offset - self.center),
				Virtual = false,
			})
		end
	end
	for _, pt in self.points do
		local vertex = mesh:AddVertex(pt.p - self.center)
		pt.id = vertex
		pt.n = mesh:AddNormal(if pt.normal.Magnitude < 1e-5 then Vector3.yAxis else pt.normal.Unit)
		local shade = pt.shade
		local gray = type(shade) == "number"
		local key = if gray then math.clamp(math.round(shade * 255), 0, 255) else shade:ToHex()
		if not colors[key] then
			colors[key] = mesh:AddColor(if gray then Color3.fromRGB(key, key, key) else shade, 1)
		end
		pt.c = colors[key]
		if base then
			if pt.axis and bones[pt.axis .. "Flex"] and pt.weight > 0 and pt.weight < 1 then
				-- Distribute volume over a half-angle corrective bone instead of
				-- collapsing the limb to the chord between its two end rotations.
				local flex = math.min(pt.weight, 1 - pt.weight) * 1.62
				mesh:SetVertexBones(vertex, { base, bones[pt.axis .. "Flex"], bones[pt.axis] })
				mesh:SetVertexBoneWeights(vertex, { 1 - pt.weight - flex * 0.5, flex, pt.weight - flex * 0.5 })
			elseif pt.axis and pt.weight > 0 then
				mesh:SetVertexBones(vertex, { base, bones[pt.axis] })
				mesh:SetVertexBoneWeights(vertex, { 1 - pt.weight, pt.weight })
			else
				mesh:SetVertexBones(vertex, { base })
				mesh:SetVertexBoneWeights(vertex, { 1 })
			end
		end
	end
	local function uv(pt, chart)
		if not pt[chart] then
			pt[chart] = mesh:AddUV(self.project(pt.p, chart))
		end
		return pt[chart]
	end
	for _, tri in self.faces do
		local a, b, c, map = self.points[tri[1]], self.points[tri[2]], self.points[tri[3]], tri[4]
		local face = mesh:AddTriangle(a.id, b.id, c.id)
		mesh:SetFaceNormals(face, { a.n, b.n, c.n })
		mesh:SetFaceColors(face, { a.c, b.c, c.c })
		if map then
			if map == "body" then
				map = if a.p.Z + b.p.Z + c.p.Z < 0 then "front" else "back"
			end
			mesh:SetFaceUVs(face, { uv(a, map), uv(b, map), uv(c, map) })
		end
	end
end

local function patternFor(shape)
	local center = (shape.lower + shape.upper) * 0.5
	shape.center = center
	return {
		axes = shape.axes,
		bindRoot = shape.bindRoot,
		center = center,
		size = shape.upper - shape.lower,
		triangles = #shape.faces,
		shape = shape,
	}
end
-- Hair needs depth writes on the opaque base. Move only the final combs
-- to the alpha-tested draw. No extra CPU shape is kept in the cache.
local function separate(shape)
	local split = shape.combStart
	if not split or split[2] >= #shape.faces then
		return nil
	end
	local combs = Garment.new()
	combs.project, combs.axes, combs.bindRoot = shape.project, shape.axes, true
	for i = split[1] + 1, #shape.points do
		local pt = shape.points[i]
		combs.lower, combs.upper = combs.lower:Min(pt.p), combs.upper:Max(pt.p)
		combs.points[i - split[1]] = pt
		shape.points[i] = nil
	end
	for i = split[2] + 1, #shape.faces do
		local f = shape.faces[i]
		for j = 1, 3 do
			f[j] -= split[1]
		end
		combs.faces[i - split[2]] = f
		shape.faces[i] = nil
	end
	shape.lower, shape.upper = split[3], split[4]
	return patternFor(combs)
end
local function mount(model, driver, key, label, pattern, color, material, width, tint, targets)
	local girth = width or 1
	local stretch = v(girth, 1, 1 + (girth - 1) * 0.79)
	local part = Mesh.create(
		"tailor/" .. key,
		model,
		label,
		pattern.size * stretch,
		driver.CFrame * CFrame.new(pattern.center * stretch),
		color,
		material,
		function(mesh)
			bake(pattern.shape, mesh)
			pattern.shape = nil
		end
	)
	part.Anchored, part.Massless = false, true
	part:SetAttribute("Triangles", pattern.triangles)
	if driver.Name == "Tête" and label == "Coiffure" then
		Mesh.matte(part)
	end
	if tint then
		part:SetAttribute("KitTint", tint)
	end
	if targets or pattern.bindRoot then
		local support = Instance.new("Bone")
		support.Name = "Base"
		support.Parent = part
	end
	if targets then
		local support = part.Base
		part:SetAttribute("RelativeSocket", driver.Name)
		for name, offset in pattern.axes do
			local joint = Instance.new("Bone")
			joint.Name = name
			joint.CFrame = CFrame.new((offset - pattern.center) * stretch)
			local primary = string.gsub(name, "Flex$", "")
			joint:SetAttribute("RelativeLimb", targets[primary].Name)
			if primary ~= name then
				joint:SetAttribute("HalfRotation", true)
			end
			if label == "Maillot sculpté" or label == "Short à empiècements" then
				joint:SetAttribute("FitPivot", offset * stretch)
			end
			joint.Parent = support
		end
	end
	local link = Instance.new("WeldConstraint")
	link.Part0, link.Part1, link.Parent = driver, part, part
	return part
end

function Garment.fit(model, driver, key, label, make, color, material, width, tint, targets)
	local pattern = cache[key]
	if not pattern then
		local shape = Garment.new()
		make(shape)
		local combs = separate(shape)
		pattern = patternFor(shape)
		pattern.combs = combs
		cache[key] = pattern
		trim(key)
	end
	local part = mount(model, driver, key, label, pattern, color, material, width, tint, targets)
	if pattern.combs then
		local outer =
			mount(model, driver, key .. "/combs", "Fibres", pattern.combs, color, material, width, nil, targets)
		outer.CastShadow = false
		return part, outer
	end
	return part
end
return table.freeze(Garment)
