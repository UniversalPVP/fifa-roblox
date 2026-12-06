local FootballModel = {}

local shellSize = 0.968
local panelReach = 0.27
local panelDepth = 0.042
local cloth = Color3.fromRGB(239, 238, 221)
local midnight = Color3.fromRGB(22, 43, 52)
local pine = Color3.fromRGB(41, 96, 91)
local seam = Color3.fromRGB(83, 141, 130)

local function noContact(part: BasePart)
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
end

local function attach(root: Part, skin: Folder, part: BasePart, transform: CFrame)
	noContact(part)
	part.CFrame = root.CFrame * transform
	part.Massless = true
	part.Parent = skin
	local joint = Instance.new("WeldConstraint")
	joint.Part0, joint.Part1 = root, part
	joint.Parent = part
end

local function wedge(root, skin, right, up, back, center, width, height, depth, color)
	local part = Instance.new("WedgePart")
	part.Name = "Panneau cousu"
	part.Size = Vector3.new(depth, height, width)
	part.Material, part.Color = Enum.Material.SmoothPlastic, color
	part.CastShadow = false
	attach(root, skin, part, CFrame.fromMatrix(center, right, up, back))
end

local function face(root, skin, peak, left, right, depth, color)
	-- The narrow edge is a chord of the outer sphere. Both wedges extrude inward into the leather.
	local base = right - left
	local back = base.Unit
	local midpoint = (left + right) * 0.5
	local height = peak - midpoint
	local up = height.Unit
	local normal = up:Cross(back)
	local interior = normal * (math.sign(peak:Dot(normal)) * depth / 2)
	local width = base.Magnitude / 2
	wedge(root, skin, normal, up, back, (peak + left) * 0.5 - interior, width, height.Magnitude, depth, color)
	wedge(root, skin, -normal, up, -back, (peak + right) * 0.5 - interior, width, height.Magnitude, depth, color)
end

function FootballModel.make(parent: Instance, name: string, transform: CFrame, radius: number): Part
	local root = Instance.new("Part")
	root.Name, root.Size, root.CFrame = name, Vector3.one * (radius * 2), transform
	root.Shape = Enum.PartType.Ball
	root.Transparency, root.Anchored, root.CastShadow = 1, true, false
	noContact(root)
	local skin = Instance.new("Folder")
	skin.Name, skin.Parent = "Habillage", root
	local shell = Instance.new("Part")
	shell.Name, shell.Shape = "Cuir ivoire", Enum.PartType.Ball
	shell.Size = root.Size * shellSize
	shell.Material, shell.Color = Enum.Material.SmoothPlastic, cloth
	shell.Reflectance = 0.035
	attach(root, skin, shell, CFrame.identity)

	local outer = radius * 0.999
	local depth = radius * panelDepth
	for _, x in { -1, 1 } do
		for _, y in { -1, 1 } do
			for _, z in { -1, 1 } do
				local center = Vector3.new(x, y, z).Unit
				local vertices = {
					center:Lerp(Vector3.xAxis * x, panelReach).Unit * outer,
					center:Lerp(Vector3.yAxis * y, panelReach).Unit * outer,
					center:Lerp(Vector3.zAxis * z, panelReach).Unit * outer,
				}
				local peak = center * outer
				for index, vertex in vertices do
					local nextVertex = vertices[index % #vertices + 1]
					local color = if index == 2 and x == z then seam elseif x * y * z > 0 then midnight else pine
					face(root, skin, peak, vertex, nextVertex, depth, color)
				end
			end
		end
	end
	root.Parent = parent
	return root
end

return table.freeze(FootballModel)
