-- Author one immutable, coloured module per pattern. Vertices are local to the
-- module's installation point, not the bounding-box centre chosen by Roblox.
local assets = game:GetService("AssetService")
local run = game:GetService("RunService")
local V = Vector3.new
local G = {}
G.__index = G
local cache = {}
local function budget(g)
	if g.count % 128 == 0 and os.clock() - g.started > 0.0025 then
		run.Heartbeat:Wait()
		g.started = os.clock()
	end
end
function G:vertex(point)
	self.lo = self.lo:Min(point)
	self.hi = self.hi:Max(point)
	local id = self.mesh:AddVertex(point)
	if self.arm then
		self.joint[id] = self.arm
	end
	return id
end
function G:tri(a, b, c, tint, normal)
	local m = self.mesh
	local face = m:AddTriangle(a, b, c)
	local color = self.colors[tint]
	if not color then
		color = m:AddColor(tint, 1)
		self.colors[tint] = color
	end
	m:SetFaceColors(face, { color, color, color })
	if normal then
		local n = self.normals[normal]
		if not n then
			n = m:AddNormal(normal)
			self.normals[normal] = n
		end
		m:SetFaceNormals(face, { n, n, n })
	end
	self.count += 1
	budget(self)
end
function G:face(a, b, c, d, tint)
	local normal = (b - a):Cross(c - a).Unit
	local i, j, k, l = self:vertex(a), self:vertex(b), self:vertex(c), self:vertex(d)
	self:tri(i, j, k, tint, normal)
	self:tri(i, k, l, tint, normal)
end
local faces = { { 1, 4, 3, 2 }, { 5, 6, 7, 8 }, { 1, 5, 8, 4 }, { 2, 3, 7, 6 }, { 4, 8, 7, 3 }, { 1, 2, 6, 5 } }
function G:box(cf, w, h, d, color)
	if typeof(cf) == "Vector3" then
		cf = CFrame.new(cf)
	end
	local x, y, z = cf.XVector * (w * 0.5), cf.YVector * (h * 0.5), cf.ZVector * (d * 0.5)
	local p = cf.Position
	local corners = {
		p - x - y - z,
		p + x - y - z,
		p + x + y - z,
		p - x + y - z,
		p - x - y + z,
		p + x - y + z,
		p + x + y + z,
		p - x + y + z,
	}
	local ids = {}
	for i, v in corners do
		ids[i] = self:vertex(v)
	end
	for _, f in faces do
		local a, b, c, d0 = f[1], f[2], f[3], f[4]
		local normal = (corners[b] - corners[a]):Cross(corners[c] - corners[a]).Unit
		self:tri(ids[a], ids[b], ids[c], color, normal)
		self:tri(ids[a], ids[c], ids[d0], color, normal)
	end
end
function G:bar(a, b, w, color, h)
	local dir = b - a
	self:box(
		CFrame.lookAt((a + b) * 0.5, b, if math.abs(dir.Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis),
		w,
		h or w,
		dir.Magnitude,
		color
	)
end
-- Consecutive elliptical rings, with an independent section, offset and tint.
function G:loft(cf, n, profile)
	local prev
	for i, r in profile do
		local row = {}
		for j = 1, n do
			local a = (j - 0.5) * math.pi * 2 / n
			row[j] = self:vertex(cf * V(math.sin(a) * r[2], r[1], -math.cos(a) * r[3] + (r[5] or 0)))
		end
		if prev then
			for j = 1, n do
				local k = j % n + 1
				self:tri(prev[j], row[j], prev[k], r[4])
				self:tri(prev[k], row[j], row[k], r[4])
			end
		end
		if i == 1 or i == #profile then
			for j = 2, n - 1 do
				if i == 1 then
					self:tri(row[1], row[j], row[j + 1], r[4])
				else
					self:tri(row[1], row[j + 1], row[j], r[4])
				end
			end
		end
		prev = row
	end
end
function G:bake(key, author)
	local stored = cache[key]
	if stored then
		return stored
	end
	local mesh = assert(assets:CreateEditableMesh(), "Budget de maillage du stade épuisé")
	local g = setmetatable({
		mesh = mesh,
		colors = {},
		normals = {},
		count = 0,
		lo = V(1, 1, 1) * 1e5,
		hi = V(-1, -1, -1) * 1e5,
		started = os.clock(),
	}, G)
	g.joint = {}
	local ok, part = pcall(function()
		author(g)
		-- A baked EditableMesh retains the original vertex coordinates. Centre the mesh once so the renderer and bounds agree.
		local center = (g.hi + g.lo) * 0.5
		local fixed, bones = nil, {}
		if next(g.joint) then
			fixed = mesh:AddBone({ Name = "Fixe", CFrame = CFrame.identity, Virtual = false })
			for name, pivot in g.axes do
				bones[name] = mesh:AddBone({
					Name = name,
					ParentId = fixed,
					CFrame = CFrame.new(pivot - center),
					Virtual = false,
				})
			end
		end
		for i, id in mesh:GetVertices() do
			if fixed then
				local bind = g.joint[id]
				if type(bind) == "table" then
					local indices = {}
					for j, name in bind.keys do
						indices[j] = bones[name] or fixed
					end
					mesh:SetVertexBones(id, indices)
					mesh:SetVertexBoneWeights(id, bind.weights)
				else
					mesh:SetVertexBones(id, { bones[bind] or fixed })
					mesh:SetVertexBoneWeights(id, { 1 })
				end
			end
			mesh:SetPosition(id, mesh:GetPosition(id) - center)
			if i % 256 == 0 and os.clock() - g.started > 0.0025 then
				run.Heartbeat:Wait()
				g.started = os.clock()
			end
		end
		local status, data = assets:CreateDataModelContentAsync(Content.fromObject(mesh))
		assert(status == Enum.CreateContentResult.Success, tostring(status))
		return assets:CreateMeshPartAsync(
			data,
			{ CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise }
		)
	end)
	mesh:Destroy()
	if not ok then
		error(part)
	end
	part.Name = key
	part.Color = Color3.new(1, 1, 1)
	part.Material = Enum.Material.SmoothPlastic
	part.Size = g.hi - g.lo
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow =
		true, false, false, false, false
	part:SetAttribute("Triangles", g.count)
	local template = { axes = g.axes, people = g.people, part = part, center = (g.hi + g.lo) * 0.5 }
	cache[key] = template
	return template
end
function G.put(t, parent, frame, stretch)
	local item = t.part:Clone()
	local offset = t.center
	if stretch then
		item.Size *= stretch
		offset *= stretch
	end
	item.CFrame = frame * CFrame.new(offset)
	if t.axes then
		local root = Instance.new("Bone")
		root.Name, root.Parent = "Fixe", item
		for name, pivot in t.axes do
			local joint = Instance.new("Bone")
			joint.Name = name
			joint.CFrame = CFrame.new((pivot - t.center) * (stretch or Vector3.one))
			joint.Parent = root
		end
	end
	item.Parent = parent
	return item
end
return G
