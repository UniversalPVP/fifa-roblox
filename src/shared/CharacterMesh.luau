local AssetService = game:GetService("AssetService")

local CharacterMesh = {}
local templates, queues = {}, {}
local jobs = {}
local head, workers = 1, 0
local unavailable = false

function CharacterMesh.surface(mesh, rows: number, slices: number, point, tint)
	local vertices, colors, normals = {}, {}, {}
	local function triangle(a, b, c)
		local face = mesh:AddTriangle(vertices[a], vertices[b], vertices[c])
		mesh:SetFaceNormals(face, { normals[a], normals[b], normals[c] })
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
			if tint then
				table.insert(colors, mesh:AddColor(tint(row, angle, column), 1))
			end
		end
	end
	for row = 1, rows - 1 do
		local first, nextRing = (row - 1) * slices, row * slices
		for column = 1, slices do
			local nextColumn = column % slices + 1
			triangle(first + column, nextRing + column, first + nextColumn)
			triangle(first + nextColumn, nextRing + column, nextRing + nextColumn)
		end
	end
	local top = (rows - 1) * slices
	for column = 2, slices - 1 do
		triangle(1, column, column + 1)
		triangle(top + 1, top + column + 1, top + column)
	end
end

local function bake(build)
	local editable = AssetService:CreateEditableMesh()
	if not editable then
		-- An in-flight shirt or stadium bake may have borrowed the last
		-- allocation. Don't poison the entire queue on that single frame.
		for _, delay in { 0.06, 0.15, 0.3 } do
			task.wait(delay)
			editable = AssetService:CreateEditableMesh()
			if editable then
				break
			end
		end
		if not editable then
			return nil
		end
	end
	local ok, result, data = pcall(function()
		build(editable)
		return AssetService:CreateDataModelContentAsync(Content.fromObject(editable))
	end)
	-- The immutable content now owns its data. Release the editable copy
	-- before the next yield, sharing the budget with shirt and stadium jobs.
	editable:Destroy()
	if not ok then
		warn("PLEIN AXE · géométrie des personnages indisponible", result)
		return nil
	end
	if result ~= Enum.CreateContentResult.Success then
		return nil
	end
	local created, template = pcall(AssetService.CreateMeshPartAsync, AssetService, data, {
		CollisionFidelity = Enum.CollisionFidelity.Box,
		RenderFidelity = Enum.RenderFidelity.Precise,
	})
	if not created then
		warn("PLEIN AXE · assemblage du personnage indisponible", template)
		return nil
	end
	return template
end

-- Local templates are shared across menu portraits, lineups, substitutes
-- and replays. Only the server-authoritative pose drivers replicate.
local function work()
	while head <= #jobs do
		local job = jobs[head]
		-- Claim before either AssetService call yields. Repeated keys still
		-- attach to a single in-flight template through queues[key].
		head += 1
		local key, build = job[1], job[2]
		local template = templates[key]
		if not template and not unavailable then
			local ok, result = pcall(build)
			if ok then
				template = result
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
	end
	workers -= 1
	if workers == 0 then
		table.clear(jobs)
		head = 1
	end
end

function CharacterMesh.release(key, companion)
	if queues[key] or (companion and queues[companion]) then
		return false
	end
	-- Applied parts own their mesh data. Drop only the local baking template.
	local part = templates[key]
	if part then
		part:Destroy()
	end
	templates[key] = nil
	if companion then
		CharacterMesh.release(companion)
	end
	return true
end

local function whenReady(key, build, receive)
	local template = templates[key]
	if template or unavailable or templates[key] == false then
		receive(template)
	elseif queues[key] then
		table.insert(queues[key], receive)
	else
		queues[key] = { receive }
		table.insert(jobs, { key, build })
		-- Keep small portrait edits serial. During a team build overlap the
		-- asynchronous waits, with a fixed cap on live editable meshes.
		local backlog = #jobs - head + 1
		if workers < math.min(4, 1 + math.floor(backlog / 6)) then
			workers += 1
			task.defer(work)
		end
	end
end

-- Matte skin without tiled material normals on facial features. Studio
-- clones this local surface along with the mesh for close replay shots.
function CharacterMesh.matte(part)
	local surface = Instance.new("SurfaceAppearance")
	surface.Color = part.Color
	surface.Parent = part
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
	fallbackShape: Enum.PartType?
): BasePart
	local positive = templates[key]
	local part = Instance.new("MeshPart")
	part.Name, part.Size, part.CFrame, part.Color, part.Material = name, size, transform, color, material
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
	part.CastShadow = true
	part.Parent = parent
	if positive then
		part:ApplyMesh(positive)
		part.Size, part.Color, part.Material = size, color, material
		return part
	end
	part.Transparency = 1
	local fallback = Instance.new("Part")
	fallback.Name = "Volume de secours"
	if name == "Fibres" then
		fallback.Transparency = 1
	end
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
				local texture = part.TextureContent
				part:ApplyMesh(template)
				part.Size, part.Color, part.Material = appliedSize, appliedColor, appliedMaterial
				if texture ~= Content.none then
					part.TextureContent = texture
				end
				part.Transparency = 0
				fallback:Destroy()
			end
			if model then
				model:SetAttribute("SculptPending", math.max(0, (model:GetAttribute("SculptPending") or 1) - 1))
			end
		end)
	end
	return part
end

return table.freeze(CharacterMesh)
