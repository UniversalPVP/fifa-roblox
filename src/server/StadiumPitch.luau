local StadiumPitch = {}

local GRASS = Enum.Material.Grass
local LIGHT_CUT = Color3.fromRGB(73, 132, 72)
local DARK_CUT = Color3.fromRGB(61, 119, 65)
local INNER_MARGIN = Color3.fromRGB(55, 110, 63)
local OUTER_MARGIN = Color3.fromRGB(45, 93, 56)
local WEAR = Color3.fromRGB(132, 126, 82)
local BAND_COUNT = 14

local function grass(block, pitch, name, x, z, width, length, color)
	return block(pitch, name, Vector3.new(width, 0.12, length), Vector3.new(x, -0.06, z), color, GRASS)
end

local function wear(block, pitch, x, z, width, length, opacity)
	local patch = block(
		pitch,
		"Gazon patiné",
		Vector3.new(0.018, width, length),
		CFrame.new(x, -0.004, z) * CFrame.Angles(0, 0, math.pi / 2),
		WEAR,
		GRASS
	)
	patch.Shape = Enum.PartType.Cylinder
	patch.Transparency = 1 - opacity
end

function StadiumPitch.build(pitch, field, block)
	local halfLength = field.HalfLength
	local halfWidth = field.HalfWidth
	local turf = block(
		pitch,
		"Pelouse périphérique",
		Vector3.new((halfLength + 13) * 2, 1, (halfWidth + 9) * 2),
		Vector3.new(0, -0.54, 0),
		OUTER_MARGIN,
		GRASS
	)
	turf.CanCollide = true
	turf.CanQuery = true

	-- The painted markings and gameplay surface share Y=0 independently of the visible cut.
	local bandWidth = halfLength * 2 / BAND_COUNT
	for index = 0, BAND_COUNT - 1 do
		local lightCut = index % 2 == 0
		local color = if lightCut then LIGHT_CUT else DARK_CUT
		local adjacent = if lightCut then DARK_CUT else LIGHT_CUT
		local x = -halfLength + (index + 0.5) * bandWidth
		local edgeWidth = bandWidth * 0.18
		local bodyWidth = bandWidth - edgeWidth
		grass(block, pitch, "Bande de tonte", x - edgeWidth * 0.5, 0, bodyWidth, halfWidth * 2, color)
		grass(
			block,
			pitch,
			"Raccord de tonte",
			x + bodyWidth * 0.5,
			0,
			edgeWidth,
			halfWidth * 2,
			color:Lerp(adjacent, 0.23)
		)
	end

	for _, side in { -1, 1 } do
		grass(block, pitch, "Bord de touche", 0, side * (halfWidth + 2.7), halfLength * 2 + 12, 5.4, INNER_MARGIN)
		grass(block, pitch, "Bord de but", side * (halfLength + 3), 0, 6, halfWidth * 2, INNER_MARGIN)
		wear(block, pitch, side * (halfLength - 2.1), 0, 5.9, field.GoalHalfWidth * 1.48, 0.16)
		wear(block, pitch, side * (halfLength - 4.65), side * 3.2, 4.9, field.GoalHalfWidth * 0.83, 0.09)
		wear(block, pitch, side * (halfLength - field.PenaltyDistance), 0, 2.1, 1.8, 0.10)
	end
	wear(block, pitch, 0, 0, 2.6, 2.0, 0.10)
end

return StadiumPitch
