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
	J1000674 = { tint = "79624A", volume = 0.73, nape = 0.10 },
	J1000671 = { tint = "211419", volume = 0.66, nape = 0.06, tip = 0.011, comb = -0.21, temple = 0.080 },
	J1000669 = { tint = "191413" },
	J1000688 = { tint = "171619", volume = 0.77, nape = 0.13, tip = 0.026, comb = 0.44, temple = 0.055 },
	J1002520 = { tint = "201815" },
	J1004036 = { tint = "191514", volume = 0.66, nape = 0.08, edge = Vector3.new(0.10, -0.19, 0.08) },
	J1004301 = { tint = "171315" },
	J1004385 = { tint = "39221A", width = 0.83, side = 0.82, tail = 0.55 },
	J1004725 = { volume = 0.93, nape = 0.08, tip = 0.029, comb = 0.52, temple = 0.079 },
	J1004608 = { tint = "191513" },
	J711374 = { tint = "231914", volume = 0.68, nape = 0.09, tip = 0.021, comb = -0.30, temple = 0.072 },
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
