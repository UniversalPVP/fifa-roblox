local StadiumCrowd = {}

local COLOURS = {
	H = {
		Color3.fromRGB(57, 175, 149),
		Color3.fromRGB(133, 220, 189),
		Color3.fromRGB(35, 101, 100),
	},
	A = {
		Color3.fromRGB(123, 108, 198),
		Color3.fromRGB(177, 154, 224),
		Color3.fromRGB(71, 66, 122),
	},
}
local NEUTRALS = {
	Color3.fromRGB(46, 68, 78),
	Color3.fromRGB(187, 199, 186),
	Color3.fromRGB(78, 89, 107),
	Color3.fromRGB(133, 123, 109),
}
local SKIN = {
	Color3.fromRGB(218, 172, 125),
	Color3.fromRGB(161, 106, 77),
	Color3.fromRGB(102, 71, 61),
	Color3.fromRGB(237, 199, 157),
}
local SEAT_BASE = Color3.fromRGB(28, 54, 60)
local STAIR = Color3.fromRGB(80, 104, 105)
local RAIL = Color3.fromRGB(95, 119, 124)
local CLOTH = Enum.Material.Fabric

local function folder(parent, name)
	local group = Instance.new("Folder")
	group.Name = name
	group.Parent = parent
	return group
end

local function movingGroup(parent, family, origin, phase, side)
	local group = folder(parent, family)
	group:SetAttribute("Motion", family)
	group:SetAttribute("Origin", origin)
	group:SetAttribute("Phase", phase)
	group:SetAttribute("Side", side)
	return group
end

local function supporter(block, parent, pivot, scale, jacket, skin, material)
	block(
		parent,
		"Manteau",
		Vector3.new(0.7, 0.96, 0.48) * scale,
		pivot * CFrame.new(0, 0.48 * scale, 0),
		jacket,
		material
	)
	local head = block(
		parent,
		"Visage",
		Vector3.new(0.42, 0.47, 0.44) * scale,
		pivot * CFrame.new(0, 1.12 * scale, -0.029 * scale),
		skin
	)
	head.Shape = Enum.PartType.Ball
end

local function activeSupporter(block, detail, pivot, rng, palette, side, holdingScarf)
	local scale = rng:NextNumber(1.12, 1.26)
	local fan = movingGroup(detail, "Supporter", pivot, rng:NextNumber(0, math.pi * 2), side)
	local shoulder = Vector3.new(0, 0.75, -0.02) * scale
	local skin = SKIN[rng:NextInteger(1, #SKIN)]
	fan:SetAttribute("Shoulder", shoulder)
	supporter(block, fan, pivot, scale, palette[1], skin, CLOTH)
	for _, sign in { -1, 1 } do
		local start = shoulder + Vector3.new(sign * 0.31, 0, 0) * scale
		local hand = shoulder + Vector3.new(sign * 0.53, -0.36, -0.39) * scale
		local wrist = hand:Lerp(start, 0.16)
		local sleeve = block(
			fan,
			"Manche",
			Vector3.new(0.19 * scale, 0.19 * scale, (wrist - start).Magnitude + 0.05),
			pivot * CFrame.lookAt((wrist + start) / 2, wrist),
			palette[3],
			CLOTH
		)
		sleeve:SetAttribute("Lift", true)
		local palm = block(fan, "Main", Vector3.new(0.19, 0.22, 0.24) * scale, pivot * CFrame.new(hand), skin)
		palm.Shape = Enum.PartType.Ball
		palm:SetAttribute("Lift", true)
	end
	if holdingScarf then
		local scarf = block(
			fan,
			"Écharpe",
			Vector3.new(1.16, 0.15, 0.06) * scale,
			pivot * CFrame.new(shoulder + Vector3.new(0, -0.36, -0.46) * scale),
			palette[2],
			CLOTH
		)
		scarf:SetAttribute("Lift", true)
	end
end

local function flag(block, detail, pivot, rng, palette, side)
	local group = movingGroup(detail, "Drapeau", pivot, rng:NextNumber(0, math.pi * 2), side)
	local pole = block(
		group,
		"Mât",
		Vector3.new(0.10, 3.32, 0.10),
		pivot * CFrame.new(0, -1.02, 0),
		RAIL,
		Enum.Material.Metal
	)
	pole:SetAttribute("Stationary", true)
	local step = 0.98
	for index = 1, 4 do
		local cloth = block(
			group,
			"Étoffe",
			Vector3.new(step + 0.035, 1.50, 0.07),
			pivot * CFrame.new((index - 0.5) * step, 0, 0),
			palette[if index == 2 or index == 3 then 2 else 1]
		)
		cloth:SetAttribute("Segment", index)
	end
end

function StadiumCrowd.build(section, spectators, stand, block, panelText)
	local base = folder(spectators, "Base")
	local detail = folder(spectators, "Detail")
	local transform, side, roof = stand.transform, stand.side, stand.roof
	local length, rows, rise, rowDepth = stand.length, stand.rows, stand.rise, stand.rowDepth
	local rng = Random.new(stand.seed)
	local palette = COLOURS[side]
	local bays = math.max(3, math.floor(length / 27 + 0.5))
	local bayWidth = length / bays
	local pitch = if roof then 2.45 else 3.03
	local seats = math.floor((bayWidth - 2.8) / pitch)

	local function piece(parent, name, size, pos, color, material)
		return block(parent, name, size, transform * CFrame.new(pos), color, material)
	end

	for bay = 1, bays do
		local centre = (bay - 0.5) * bayWidth - length / 2
		local seatColor = SEAT_BASE:Lerp(palette[3], 0.45 + (bay % 2) * 0.23)
		for row = 1, rows do
			local y, z = row * rise, (row - 0.5) * rowDepth
			piece(
				section,
				"Bloc de sièges",
				Vector3.new(bayWidth - 2.3, 0.35, 0.92),
				Vector3.new(centre, y + 0.18, z + 0.74),
				seatColor
			)
			if row > 1 and bay < bays then
				piece(
					section,
					"Marche d’allée",
					Vector3.new(1.65, rise / 2, rowDepth * 0.44),
					Vector3.new(centre + bayWidth / 2, y - rise * 0.75, z - rowDepth * 0.71),
					STAIR,
					Enum.Material.Concrete
				)
			end
			local occupancy = if row == 1 then 0.68 elseif roof then 0.59 else 0.46
			for seat = 1, seats do
				local x = centre + (seat - 0.5 - seats / 2) * pitch + rng:NextNumber(-0.2, 0.2)
				local origin = transform
					* CFrame.new(x, y + 0.17, z + 0.36 + rng:NextNumber(-0.13, 0.15))
					* CFrame.Angles(0, rng:NextNumber(-0.35, 0.35), 0)
				if row == 1 and (seat == 2 or (seat == seats - 1 and bay % 2 == 0)) then
					activeSupporter(block, detail, origin, rng, palette, side, (bay + seat) % 3 ~= 0)
				elseif rng:NextNumber() < occupancy then
					local jacket = if rng:NextNumber() < 0.65
						then palette[rng:NextInteger(1, #palette)]
						else NEUTRALS[rng:NextInteger(1, #NEUTRALS)]
					supporter(
						block,
						base,
						origin,
						rng:NextNumber(0.88, 1.21),
						jacket,
						SKIN[rng:NextInteger(1, #SKIN)]
					)
				end
			end
		end
		if bay % 2 == 1 then
			local flagRow = if roof then 3 else 2
			flag(
				block,
				detail,
				transform * CFrame.new(centre - 3.1, flagRow * rise + 2.65, (flagRow - 0.5) * rowDepth),
				rng,
				palette,
				side
			)
		end
	end

	local bannerY, bannerZ = rows * rise + 0.58, rows * rowDepth + 2.76
	local sign = piece(
		section,
		"Tifo de tribune",
		Vector3.new(math.min(34, length * 0.31), 1.18, 0.08),
		Vector3.new(0, bannerY, bannerZ),
		SEAT_BASE:Lerp(palette[3], 0.65),
		CLOTH
	)
	panelText(sign, Enum.NormalId.Front, stand.banner, palette[2], Enum.Font.GothamBlack)
	piece(
		section,
		"Bordure du tifo",
		Vector3.new(sign.Size.X, 0.10, 0.09),
		Vector3.new(0, bannerY + 0.60, bannerZ),
		palette[1],
		CLOTH
	)
end

return StadiumCrowd
