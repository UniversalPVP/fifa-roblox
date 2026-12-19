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
		volume = 0.79,
		nape = 0.08,
		tip = 0.041,
		comb = 0.86,
		temple = 0.084,
		edge = Vector3.new(0.34, 0.09, 0.64),
	},
	J1004608 = { tint = "191513" },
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
	return table.freeze(p)
end
return table.freeze(Profiles)
