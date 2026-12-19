-- Authored against the supplied portraits, in the viewer's orientation.
-- 1 parted waves, 2 loose curl, 3 combed across, 4 lifted parting.
local measured = require(script.Parent.HairMeasures)
local custom = table.freeze({
	J1002283 = { kind = 1, tint = "241813", nape = 1, volume = 1, part = 0.025 },
	J1002127 = { kind = 2, nape = 0.93, volume = 1, part = 0.074 },
	J100148 = { kind = 3, tint = "211F21", nape = 0.14, volume = 0.78, part = 0.157 },
	J1000777 = { kind = 4, tint = "391C19", nape = 0.30, volume = 1.12, part = -0.024 },
})

-- Family from a review of the reference. The numeric cut remains a
-- compatible editor fallback. Mirroring follows the observed part.
local cuts = {
	["0"] = 13,
	b = 13,
	["1"] = 19,
	["2"] = 57,
	["3"] = 65,
	["4"] = 74,
	["5"] = 43,
	["6"] = 35,
	["7"] = 34,
	["8"] = 73,
	["9"] = 52,
	m = 49,
	f = 46,
	w = 72,
	d = 84,
	t = 99,
	p = 90,
	k = 107,
	l = 103,
}
local styles = { m = 1, ["8"] = 2, ["7"] = 3, ["9"] = 4, w = 2, f = 5, ["5"] = 5, ["6"] = 6 }
-- Additional corrections from the face/profile pass. Keep the measured
-- roots and handedness when correcting a fringe, a dye or a cropped photo.
local tailoring = {
	-- Length below the bend, opening at the forehead and strand radius.
	J1186789 = { braids = Vector3.new(0.54, 1.14, 0.015), tint = "141118" },
	J1227109 = { braids = Vector3.new(0.41, 1.27, 0.018) },
	J411975 = { braids = Vector3.new(0.34, 0.59, 0.024), tint = "1C1719" },
	J479999 = { braids = Vector3.new(0.56, 1.74, 0.018) },
	J491280 = { braids = Vector3.new(0.59, 1.77, 0.020) },
	J566723 = { braids = Vector3.new(0.62, 1.54, 0.016) },
	J659516 = { braids = Vector3.new(0.56, 1.71, 0.016) },
	J680806 = { braids = Vector3.new(0.47, 0.99, 0.014), tint = "171419" },
	J741501 = { braids = Vector3.new(0.47, 1.76, 0.019) },
	J903666 = { braids = Vector3.new(0.52, 1.66, 0.018) },
	J923831 = { braids = Vector3.new(0.46, 1.26, 0.017) },
	["S138-05"] = { braids = Vector3.new(0.57, 1.58, 0.018), tint = "32221E" },
	J527276 = { braids = Vector3.new(0.29, 0.77, 0.024) },
	J962149 = { braids = Vector3.new(0.28, 1.75, 0.013) },
	["S044-28"] = { braids = Vector3.new(0.58, 2.49, 0.021) },
	J1078163 = { braids = Vector3.new(0.36, 1.10, 0.016) },
	J401922 = { braids = Vector3.new(0.40, 0.76, 0.016), tint = "181516" },
	J400548 = { volume = 0.93, part = 0.077, nape = 0.13, tint = "725441", mirror = false },
	J435338 = { tint = "161419", side = -0.68 },
	J225639 = { tint = "16131A", side = -0.35 },
	J1275274 = { volume = 0.76, nape = 0.1, tint = "2A1D18" },
	-- Backlit stubble, bleached brush, fine down and swept partings.
	-- Separate the tint of a dyed crown from the facial hair.
	J397458 = { tint = "241B1B", side = -0.22 },
	J182893 = { tint = "342420", side = -0.18 },
	J348778 = { tint = "786854", side = -0.34 },
	J1193579 = { tint = "725037", volume = 0.79, tip = 0.078, comb = 0.83, nape = 0.14 },
	J1191562 = { part = 0.004, nape = 0.09, volume = 0.74, tint = "261A1B" },
	J309397 = { tint = "372119", volume = 0.69, nape = 0.09, side = 0.21, mirror = true },
	J1053009 = { volume = 0.75, nape = 0.15, side = -0.22, part = 0.078, tint = "B18754" },
	J227078 = { volume = 0.73, nape = 0.11, side = -0.16, tint = "977144", comb = -0.6 },
	J487505 = { tint = "271513", volume = 0.79, width = 0.76, side = 0.26, comb = 0.39 },
	J277469 = { volume = 0.66, nape = 0.08, tint = "121316", side = -0.34 },
	-- The medial part and overhanging fringe are distinct from a short
	-- forward crop, despite a similar overall length at the temples.
	J1443006 = {
		kind = 1,
		part = 0.018,
		nape = 0.14,
		volume = 0.92,
		temple = 0.017,
		side = 0.82,
		tint = "211B1A",
		edge = Vector3.new(-0.31, 0.27, -0.61),
	},
	J1257109 = { comb = -0.67, volume = 0.84, tint = "2E211B" },
	J1254493 = { comb = 0.105, volume = 0.72, tint = "171615" },
	J1010296 = { comb = 0.072, volume = 0.76, nape = 0.091, tint = "141317" },
	-- Low, brushed crowns. The ripple direction around the back is inferred
	-- from the visible crest, with a different whirl for each head.
	J1046963 = { tint = "120E0F", waves = true },
	J710292 = { waves = true },
	J1220141 = { tint = "302725" },
	-- Individual part, temple and nape corrections after comparing similar faces.
	J282429 = {
		volume = 0.76,
		nape = 0.06,
		temple = 0.086,
		comb = 0.44,
		edge = Vector3.new(0.52, 0.12, 0.55),
		width = -0.45,
	},
	J1087243 = { volume = 0.66, nape = 0.06, temple = 0.073, tint = "211B1B", part = 0.133 },
	J683324 = {
		volume = 0.96,
		nape = 0.18,
		kind = 4,
		part = 0.002,
		side = 0.68,
		edge = Vector3.new(-0.49, 0.12, -0.46),
		tint = "171417",
	},
	J367149 = { volume = 0.97, nape = 0.12, tint = "2A3F72", part = -0.079, temple = 0.024 },
	J548028 = { nape = 0.09, temple = 0.08, volume = 1.09, part = 0.151, tint = "161317" },
	J623325 = { volume = 0.92, nape = 0.074, comb = 0.59, temple = 0.091, edge = Vector3.new(0.37, 0.11, 0.38) },
	J719456 = { volume = 0.72, nape = 0.058, comb = -0.26, temple = 0.10, width = -0.43 },
	J927821 = {
		volume = 1.04,
		nape = 0.074,
		tip = 0.095,
		comb = -0.44,
		temple = 0.084,
		edge = Vector3.new(0.36, -0.04, 0.35),
	},
	J318077 = { volume = 0.74, nape = 0.092, temple = 0.092, comb = 0.78, edge = Vector3.new(0.27, 0.15, 0.47) },
	["S141-16"] = { volume = 0.74, nape = 0.073, temple = 0.115, tint = "191518", part = 0.16 },
	["S143-19"] = {
		volume = 0.74,
		nape = 0.056,
		temple = 0.082,
		comb = 0.13,
		edge = Vector3.new(0.26, -0.31, 0.21),
		tint = "131114",
	},
	J385105 = { nape = 0.06, volume = 0.91, temple = 0.11, tip = 0.071, comb = 0.31, tint = "181418" },
	J1213079 = { nape = 0.09, volume = 0.73, tip = 0.039, comb = -0.22, temple = 0.044 },
	J886503 = {
		volume = 0.79,
		nape = 0.072,
		temple = 0.074,
		tint = "251A16",
		curl = 0.95,
		edge = Vector3.new(0.43, 0.25, 0.41),
	},
	J667616 = {
		volume = 0.95,
		temple = 0.105,
		comb = -1.24,
		nape = 0.08,
		edge = Vector3.new(0.57, -0.05, 0.12),
		tint = "7C6955",
	},
	J697740 = { volume = 1.16, nape = 0.19, tint = "302421", side = 0.37, part = 0.088 },
	J249303 = { volume = 0.86, nape = 0.072, comb = 1.13, temple = 0.085, edge = Vector3.new(-0.32, 0.21, 0.49) },
	J299717 = {
		volume = 1.13,
		nape = 1.34,
		width = 0.91,
		side = 0.88,
		temple = -0.041,
		part = 0.042,
		tint = "111014",
	},
	J946855 = {
		kind = 1,
		part = 0.055,
		volume = 1.07,
		nape = 0.25,
		temple = 0.012,
		tint = "6E5139",
		edge = Vector3.new(-0.17, 0.19, -0.32),
	},
	J126664 = { volume = 0.90, nape = 0.07, temple = 0.13, tint = "583C26", part = 0.165 },
	J265726 = { volume = 0.84, nape = 0.074, temple = 0.115, part = 0.124, edge = Vector3.new(-0.67, -0.21, 0.19) },
	J1006054 = { volume = 0.72, nape = 0.063, temple = 0.087, edge = Vector3.new(-0.44, -0.21, -0.22) },
	J1063811 = {
		volume = 0.90,
		nape = 0.072,
		comb = -1.07,
		temple = 0.094,
		tint = "121116",
		edge = Vector3.new(0.20, -0.12, 0.31),
	},
	J242359 = {
		volume = 0.69,
		nape = 0.056,
		comb = 0.89,
		temple = 0.112,
		edge = Vector3.new(0.33, 0.015, 0.40),
		tint = "251F21",
	},
	J487469 = { volume = 1.20, nape = 0.20, temple = 0.04, part = -0.064, edge = Vector3.new(-0.24, 0.17, -0.47) },
	J618869 = { volume = 1.15, nape = 0.083, temple = 0.10, tint = "9F7249", part = 0.135 },
	J308651 = {
		volume = 1.09,
		nape = 0.184,
		tip = 0.046,
		comb = -1.14,
		edge = Vector3.new(0.23, -0.11, -0.43),
		side = 0.72,
	},
	J432399 = {
		part = -0.014,
		nape = 0.16,
		volume = 0.95,
		side = 0.52,
		tint = "181517",
		edge = Vector3.new(-0.57, 0.15, -0.54),
	},
	J1000674 = { tint = "79624A", volume = 0.73, nape = 0.10 },
	J1000671 = { tint = "211419", volume = 0.66, nape = 0.06, tip = 0.011, comb = -0.21, temple = 0.080 },
	J1000669 = { tint = "191413" },
	J1000688 = {
		tint = "171619",
		volume = 0.91,
		nape = 0.11,
		tip = 0.033,
		comb = 0.94,
		temple = 0.068,
		edge = Vector3.new(0.14, 0.19, 0.72),
	},
	J1002520 = { tint = "201815" },
	J1004036 = { tint = "191514", volume = 0.66, nape = 0.08, edge = Vector3.new(0.10, -0.19, 0.08) },
	J1004301 = { tint = "171315" },
	J1004385 = { tint = "39221A", width = 0.83, side = 0.82, tail = 0.55 },
	J1004725 = {
		pilot = true,
		grade = "midFade",
		tint = "211B19",
		volume = 0.79,
		nape = 0.08,
		tip = 0.041,
		comb = 0.86,
		temple = 0.084,
		edge = Vector3.new(0.34, 0.09, 0.64),
	},
	J1004608 = { tint = "191513", waves = true },
	J711374 = {
		tint = "231914",
		kind = 6,
		volume = 0.86,
		nape = 0.09,
		comb = -0.39,
		temple = 0.063,
		edge = Vector3.new(0.13, -0.52, 0.11),
	},
	J1130054 = { tint = "1B1513" },
	J936271 = { tint = "211718", volume = 1.14, nape = 0.25, tip = 0.093, comb = 0.33, temple = 0.012 },
}
-- Estimate only what is visible. A dark upper bridge with a cut-out at
-- eye level keeps more weight behind the ear than a continuous fade.
local function finish(p)
	local class = p.category
	if p.pilot then
		p.crop = true
		return
	end
	if p.direct or class == "0" or p.tail > 0.14 or (p.nape or 0) > 0.58 then
		return
	end
	local bridge = (p.bridge.X + p.bridge.Y) * 0.5
	local temple = (p.temples.X + p.temples.Y) * 0.5
	local cover = 0.46 * p.side + 0.36 * temple + 0.18 * bridge
	local isCurl = class == "2" or class == "3" or class == "4"
	local wide = p.width > 0.4 and cover > 0.36
	if (class == "m" or class == "w" or class == "l" or class == "d" or class == "9") and wide then
		return
	end
	if cover > 0.43 or (wide and not isCurl) then
		p.grade = "classic"
	elseif isCurl and p.tail > -0.31 and p.side < -0.09 and p.width > -0.16 then
		p.grade = "burstFade"
	elseif bridge > 0.23 or (bridge > 0.04 and p.side > -0.14) then
		p.grade = if cover < -0.16 then "highTaper" elseif cover < 0.17 then "midTaper" else "lowTaper"
	else
		p.grade = if cover < -0.405
			then "skinFade"
			elseif cover < -0.186 then "highFade"
			elseif cover < 0.043 then "midFade"
			else "lowFade"
	end
	p.crop = p.kind == 5 and class == "5" and (p.nape or 0) < 0.43 and p.edge.Y > -0.62 and not p.tip
end
local Profiles = {}
function Profiles.get(id)
	local raw = measured[id]
	if not raw then
		return nil
	end
	local category = raw:sub(1, 1)
	local function read(i)
		return (raw:byte(i + 1) - 77) / 12
	end
	local x, y, z = read(1), read(2), read(3)
	local left, mid, right = read(4), read(5), read(6)
	local width, side, length = read(7), read(8), read(9)
	local part, lean, curl = read(10), read(11), read(12)
	local kind = styles[category]
	local p = {
		category = category,
		temples = Vector2.new(read(13), read(14)),
		bridge = Vector2.new(read(15), read(16)),
		cut = cuts[category],
		kind = kind,
		edge = Vector3.new(x, y, z),
		crown = Vector3.new(left, mid, right),
		width = width,
		side = side,
		tail = length,
		split = part,
		lean = lean,
		curl = curl,
		phase = 2.1 * part + 2.7 * lean + 3.1 * curl + 1.6 * mid + 0.9 * side,
	}
	if kind then
		local brushed = kind == 3
		local parted = kind == 1
		p.volume =
			math.clamp((if brushed then 0.83 else 0.96) + 0.19 * mid + 0.14 * width + 0.09 * side, 0.64, 1.24)
		p.nape = math.clamp(0.52 + 0.51 * length + 0.10 * side, 0.055, if brushed then 0.54 else 1.03)
		p.mirror = if brushed then part < 0 elseif kind == 2 then x < z else left > right
		p.part = if brushed
			then 0.145 + 0.025 * math.abs(part)
			elseif parted then 0.045 * part * (if p.mirror then -1 else 1)
			elseif kind == 2 then 0.058 + 0.045 * part
			else -0.035 - 0.037 * math.abs(part)
	end
	local direct = custom[id]
	if direct then
		for field, value in direct do
			p[field] = value
		end
		p.mirror = false
		p.phase = p.kind
		p.direct = true
	end
	local trim = tailoring[id]
	if trim then
		for field, value in trim do
			p[field] = value
		end
	end
	finish(p)
	return table.freeze(p)
end
return table.freeze(Profiles)
