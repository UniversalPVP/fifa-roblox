local AssetService = game:GetService("AssetService")
local RunService = game:GetService("RunService")

local CharacterMesh = {}
local templates, queues = {}, {}
local jobs = {}
local running, unavailable = false, false
local cacheName = "CharacterMeshCache"
local weaveTag = "PleinAxeWovenMesh"

function CharacterMesh.surface(mesh, rows: number, slices: number, point, tint, bind, map)
	local vertices, colors, normals, uv, seam = {}, {}, {}, {}, {}
	local function triangle(a, b, c, wrap)
		local face = mesh:AddTriangle(vertices[a], vertices[b], vertices[c])
		mesh:SetFaceNormals(face, { normals[a], normals[b], normals[c] })
		if map then
			mesh:SetFaceUVs(face, {
				if wrap then seam[a] or uv[a] else uv[a],
				if wrap then seam[b] or uv[b] else uv[b],
				if wrap then seam[c] or uv[c] else uv[c],
			})
		end
		if tint then
			mesh:SetFaceColors(face, { colors[a], colors[b], colors[c] })
		end
	end
	for row = 1, rows do
		for column = 1, slices do
			local step = 2 * math.pi / slices
			local angle = (column - 1) * step
			local vertex = mesh:AddVertex(point(row, angle, column))
			table.insert(vertices, vertex)
			local preceding = (column - 2) % slices + 1
			local following = column % slices + 1
			local around = point(row, (following - 1) * step, following)
				- point(row, (preceding - 1) * step, preceding)
			local up = point(math.min(rows, row + 1), angle, column) - point(math.max(1, row - 1), angle, column)
			local normal = up:Cross(around)
			table.insert(
				normals,
				mesh:AddNormal(
					if normal.Magnitude > 0.00001
						then normal.Unit
						else (if row <= 1 then -Vector3.yAxis else Vector3.yAxis)
				)
			)
			if bind then
				bind(vertex, row, angle)
			end
			if map then
				local v = 1 - (row - 1) / (rows - 1)
				local index = #vertices
				uv[index] = mesh:AddUV(Vector2.new((column - 1) / slices, v))
				if column == 1 then
					seam[index] = mesh:AddUV(Vector2.new(1, v))
				end
			end
			if tint then
				table.insert(colors, mesh:AddColor(tint(row, angle, column), 1))
			end
		end
	end
	for row = 1, rows - 1 do
		local first, nextRing = (row - 1) * slices, row * slices
		for column = 1, slices do
			local nextColumn = column % slices + 1
			triangle(first + column, nextRing + column, first + nextColumn, column == slices)
			triangle(first + nextColumn, nextRing + column, nextRing + nextColumn, column == slices)
		end
	end
	local top = (rows - 1) * slices
	for column = 2, slices - 1 do
		triangle(1, column, column + 1)
		triangle(top + 1, top + column + 1, top + column)
	end
end

local function textile(color)
	local dimension = 128
	local size = Vector2.new(dimension, dimension)
	local image = AssetService:CreateEditableImage({ Size = size })
	if not image then
		return nil
	end
	local pixels = buffer.create(dimension * dimension * 4)
	-- Both weave waves repeat every eight texels. Tile the original 128² image
	-- without evaluating trig or quantizing the same colour 256 times per texel.
	local period = 8
	for y = 0, period - 1 do
		for x = 0, period - 1 do
			local stitch = math.sin((x + y * 0.5) * (math.pi * 0.5)) * math.sin(y * math.pi * 0.5)
			local rib = math.cos((x - y) * math.pi * 0.25)
			local shade = (250 + stitch * 4 + rib * 3) / 255
			local offset = (y * dimension + x) * 4
			buffer.writeu8(pixels, offset, math.clamp(math.round(color.R * shade * 255), 0, 255))
			buffer.writeu8(pixels, offset + 1, math.clamp(math.round(color.G * shade * 255), 0, 255))
			buffer.writeu8(pixels, offset + 2, math.clamp(math.round(color.B * shade * 255), 0, 255))
			buffer.writeu8(pixels, offset + 3, 255)
		end
		local row = y * dimension * 4
		for x = period, dimension - 1, period do
			buffer.copy(pixels, row + x * 4, pixels, row, period * 4)
		end
	end
	local block = dimension * period * 4
	for offset = block, buffer.len(pixels) - block, block do
		buffer.copy(pixels, offset, pixels, 0, block)
	end
	image:WritePixelsBuffer(Vector2.zero, size, pixels)
	-- Shared by the menu, match and replays on this client.
	local holder = Instance.new("MeshPart")
	holder.TextureContent = Content.fromObject(image)
	return holder
end

local function bake(build)
	local editable = AssetService:CreateEditableMesh()
	if not editable then
		return nil
	end
	local ok, template = pcall(function()
		build(editable)
		local result, data = AssetService:CreateDataModelContentAsync(Content.fromObject(editable))
		if result == Enum.CreateContentResult.Success then
			return AssetService:CreateMeshPartAsync(data, {
				CollisionFidelity = Enum.CollisionFidelity.Box,
				RenderFidelity = Enum.RenderFidelity.Precise,
			})
		end
		return nil
	end)
	editable:Destroy()
	if not ok then
		warn("PLEIN AXE · géométrie des personnages indisponible", template)
		return nil
	end
	return template
end

local function cached(key)
	local saved = templates[key]
	if saved then
		return saved
	end
	local cache = script.Parent:FindFirstChild(cacheName)
	return cache and cache:FindFirstChild(key)
end

local function work()
	local server = RunService:IsServer()
	local cache = if server then script.Parent:FindFirstChild(cacheName) else nil
	if server and not cache then
		cache = Instance.new("Folder")
		cache.Name, cache.Parent = cacheName, script.Parent
	end
	local head = 1
	while head <= #jobs do
		local job = jobs[head]
		local key, build = job[1], job[2]
		local template = cached(key)
		if not template and not unavailable then
			local ok, result = pcall(build)
			if ok then
				template = result
				if template and cache then
					template.Name, template.Parent = key, cache
				end
			else
				unavailable = true
				warn("PLEIN AXE · utiliser Autoriser les API Mesh / Image pour les maillages détaillés", result)
			end
		end
		templates[key] = template or false
		for _, receive in queues[key] do
			receive(template)
		end
		queues[key] = nil
		head += 1
	end
	table.clear(jobs)
	running = false
end

local function whenReady(key, build, receive)
	local template = cached(key)
	if template or unavailable or templates[key] == false then
		receive(template)
	elseif queues[key] then
		table.insert(queues[key], receive)
	else
		queues[key] = { receive }
		table.insert(jobs, { key, build })
		if not running then
			running = true
			task.defer(work)
		end
	end
end

function CharacterMesh.recolor(part: BasePart, color: Color3)
	part.Color = color
	if part:IsA("MeshPart") and part:GetAttribute("WovenDetail") then
		-- Publish the finished fabric's colour, not an uploaded image for
		-- every dye. ApplyMesh must finish before the client binds its weave.
		if RunService:IsServer() then
			part:AddTag(weaveTag)
			return
		end
		local assigned = part.Color
		whenReady("textile/" .. assigned:ToHex(), function()
			return textile(assigned)
		end, function(template)
			if template and part.Parent and part.Color == assigned then
				part.TextureContent = template.TextureContent
			end
		end)
	end
end

function CharacterMesh.bindTextiles()
	local collection = game:GetService("CollectionService")
	local function weave(part)
		if part:IsA("MeshPart") and part:IsDescendantOf(workspace) then
			CharacterMesh.recolor(part, part.Color)
		end
	end
	collection:GetInstanceAddedSignal(weaveTag):Connect(weave)
	for _, part in collection:GetTagged(weaveTag) do
		weave(part)
	end
end

function CharacterMesh.create(
	key: string,
	parent: Instance,
	name: string,
	size: Vector3,
	transform: CFrame,
	color: Color3,
	material: Enum.Material,
	build,
	fallbackShape: Enum.PartType?,
	cloth: boolean?
): BasePart
	local positive = cached(key)
	local part = Instance.new("MeshPart")
	part.Name, part.Size, part.CFrame, part.Color, part.Material = name, size, transform, color, material
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
	part.CastShadow = true
	if cloth then
		part:SetAttribute("WovenDetail", true)
	end
	part.Parent = parent
	if positive then
		part:ApplyMesh(positive)
		part.Size, part.Color, part.Material = size, color, material
		if cloth then
			CharacterMesh.recolor(part, color)
		end
		return part
	end
	part.Transparency = 1
	local fallback = Instance.new("Part")
	fallback.Name = "Volume de secours"
	fallback.Size, fallback.CFrame, fallback.Color, fallback.Material = size, transform, color, material
	fallback.Shape = fallbackShape or Enum.PartType.Ball
	fallback.CanCollide, fallback.CanTouch, fallback.CanQuery, fallback.Massless = false, false, false, true
	fallback.Parent = part
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1, weld.Parent = part, fallback, fallback
	if not unavailable and templates[key] ~= false then
		local model = if parent:IsA("Model") then parent else parent:FindFirstAncestorOfClass("Model")
		if model then
			model:SetAttribute("SculptPending", (model:GetAttribute("SculptPending") or 0) + 1)
		end
		whenReady(key, function()
			return bake(build)
		end, function(template)
			if part.Parent and template then
				local appliedSize, appliedColor, appliedMaterial = part.Size, part.Color, part.Material
				part:ApplyMesh(template)
				part.Size, part.Color, part.Material = appliedSize, appliedColor, appliedMaterial
				part.Transparency = 0
				fallback:Destroy()
				if cloth then
					CharacterMesh.recolor(part, appliedColor)
				end
			end
			if model then
				model:SetAttribute("SculptPending", math.max(0, (model:GetAttribute("SculptPending") or 1) - 1))
			end
		end)
	end
	return part
end

return table.freeze(CharacterMesh)
