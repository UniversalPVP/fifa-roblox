local AssetService = game:GetService("AssetService")
local Pose = require(game:GetService("ReplicatedStorage").PleinAxe.AthletePose)

local Footing = {}
Footing.__index = Footing

-- One small alpha mask shared by both soles, the ball and subsequent lineups.
local function makeMask()
	local n = 48
	local size = Vector2.new(n, n)
	local image = AssetService:CreateEditableImage({ Size = size })
	if not image then
		return nil
	end
	local pixels = buffer.create(n * n * 4)
	for y = 0, n - 1 do
		local v = (2 * y + 1) / n - 1
		for x = 0, n - 1 do
			local u = (2 * x + 1) / n - 1
			local falloff = math.max(0, 1 - u * u - v * v)
			local alpha = math.round(193 * falloff ^ 3)
			buffer.writeu32(pixels, 4 * (y * n + x), 0x090D04 + alpha * 0x1000000)
		end
	end
	image:WritePixelsBuffer(Vector2.zero, size, pixels)
	return Content.fromObject(image)
end

local mask: Content?
local function patch(parent, name, size, elevation)
	local plane = Instance.new("Part")
	plane.Name, plane.Size = name, size
	plane.Anchored, plane.Transparency, plane.CastShadow = true, 1, false
	plane.CanCollide, plane.CanTouch, plane.CanQuery = false, false, false
	local decal = Instance.new("Decal")
	decal.Face, decal.ColorMapContent = Enum.NormalId.Top, mask
	decal.Parent = plane
	plane.Parent = parent
	return { plane = plane, decal = decal, y = elevation - plane.Size.Y / 2 }
end

function Footing.new(parent: Model, ground: Vector3)
	local self = setmetatable({ ground = ground.Y }, Footing)
	if not mask then
		local ok, content = pcall(makeMask)
		if not ok or not content then
			-- The normal venue lighting still works if the device's image budget is exhausted.
			return self
		end
		mask = content
	end
	local scale = parent:GetAttribute("RigScale") or 1
	local size = Vector3.new(0.65 * scale, 0.05, 1.14 * scale)
	-- Stagger the top faces within the gap between grass and soles.
	self.left = patch(parent, "Appui gauche", size, ground.Y - 0.006)
	self.right = patch(parent, "Appui droit", size, ground.Y - 0.003)
	self.ball = patch(parent, "Contact ballon", Vector3.new(0.94, 0.05, 0.94), ground.Y)
	self.sole = Pose.BootHeight * scale
	return self
end

local function project(mark, part, rest, fade, boot)
	local frame = part.CFrame
	local p = frame.Position
	local lift = math.clamp((p.Y - rest) / fade, 0, 1)
	local opacity = (1 - lift) ^ 2
	if mark.opacity ~= opacity then
		mark.decal.Transparency = 1 - opacity
		mark.opacity = opacity
	end
	if opacity == 0 then
		return
	end
	local center = Vector3.new(p.X, mark.y, p.Z)
	local projected
	if boot then
		local forward = frame.LookVector
		local along = Vector3.new(forward.X, 0, forward.Z)
		projected = CFrame.lookAlong(center, if along.Magnitude > 0.01 then along else -Vector3.zAxis)
			* CFrame.new(0, 0, -0.035)
	else
		projected = CFrame.new(center)
	end
	if not mark.last or not mark.last:FuzzyEq(projected, 0.0005) then
		mark.plane.CFrame, mark.last = projected, projected
	end
end

function Footing:update(rig, ball: BasePart)
	if self.ball then
		project(self.left, rig.boots[1], self.ground + self.sole, 0.45, true)
		project(self.right, rig.boots[2], self.ground + self.sole, 0.45, true)
		project(self.ball, ball, self.ground + ball.Size.Y * 0.5, 0.72, false)
	end
end

return Footing
