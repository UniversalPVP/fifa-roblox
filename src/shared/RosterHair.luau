-- One immutable code per photographed portrait. Decode only when an actor is built.
-- The old haircut is still the editor's slot, and guards against applying this
-- recipe to an unrelated custom haircut. All coordinates here are in head space.
local Data = require(script.Parent.RosterHairData)
local reviews = require(script.Parent.PortraitPass)
local vintage = require(script.Parent.RetroPortraits)
local Blend = require(script.Parent.ScalpBlend)
local Short = require(script.Parent.PilotShort)
local Strands = require(script.Parent.PilotStrands)
local Roster = {}
local grades =
	{ "classic", "skinFade", "lowFade", "midFade", "highFade", "lowTaper", "midTaper", "highTaper", "burstFade" }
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
	q = 90,
	r = 107,
	k = 107,
	l = 103,
}
local styles = { m = 1, ["8"] = 2, ["7"] = 3, ["9"] = 4, w = 2, f = 5, ["5"] = 5, ["6"] = 6 }
local function read(uid, slot)
	local authored = vintage[uid]
	if authored and slot == authored.cut then
		return table.clone(authored.recipe)
	end
	local raw = Data[uid]
	if not raw then
		return
	end
	local function byte(i)
		return tonumber(raw:sub(i, i + 1), 16)
	end
	if byte(3) ~= slot then
		return
	end
	local s = raw:sub(1, 1)
	local length = byte(5)
	local r = {
		uid = uid,
		style = s,
		previous = slot,
		target = cuts[s],
		fade = grades[tonumber(raw:sub(2, 2)) + 1],
		length = length,
		front = byte(7),
		opening = byte(9),
		volume = byte(11),
		width = byte(13),
		sweep = byte(15) - 100,
		rows = byte(17),
		density = byte(19),
		color = raw:sub(21, 26),
		tips = raw:sub(27),
		long = (s == "t" or s == "q" or s == "d") and length > 100,
		close = s == "b" and length <= 62,
		roster = true,
	}
	local review = reviews[uid]
	if review and review.recipe then
		for k, value in review.recipe do
			if r[k] ~= nil and k ~= "target" and k ~= "uid" and k ~= "previous" then
				r[k] = value
			end
		end
		r.target = cuts[r.style]
		r.long = (r.style == "t" or r.style == "q" or r.style == "d") and r.length > 100
		r.close = r.style == "b" and r.length <= 62
	end
	return r
end

-- Preserve the measured temples, asymmetric crown, chin-relative hairline
-- and hand-painted guide sections. A change of family discards old tail
-- controls, not the measurements of this skull.
local function fit(t, r)
	local src = t.fitHair or {}
	local s = r.style
	local same = src.category == s
	local p = if same then table.clone(src) else {}
	p.category, p.cut, p.kind = s, r.target, styles[s]
	p.phase = src.phase or t.skinPhase or 0
	p.edge = src.edge or Vector3.zero
	p.temples, p.bridge = src.temples or Vector2.zero, src.bridge or Vector2.zero
	p.crown = src.crown or Vector3.zero
	local sweep = r.sweep / 100
	local width = (r.width - 100) / 35
	local lift = (r.volume - 100) / 30
	local tail = (r.length - 100) / 50
	local opening = (r.opening - 42) / 58
	local bias = math.clamp(0.35 * width + 0.25 * tail, -0.5, 0.5)
	local function blend(prev, value, mix)
		return math.clamp(if prev then prev + (value - prev) * mix else value, -1, 1)
	end
	p.width = blend(src.width, width, 0.29)
	p.side = blend(src.side, bias, 0.14)
	p.tail = blend(p.tail, tail, if s == "l" then 0.63 else 0.37)
	p.lean = blend(p.lean, sweep, 0.27)
	p.split = blend(p.split, sweep, 0.34)
	p.curl = src.curl or 0
	p.grade = r.fade
	p.crown = p.crown:Lerp(Vector3.new(lift + 0.19 * sweep, lift, lift - 0.19 * sweep), 0.21)
	p.edge = p.edge + Vector3.new(0.09 * opening, (100 - r.front) / 110, 0.09 * opening)
	if s == "l" or s == "w" or s == "m" or s == "9" or s == "8" then
		if r.fade == "classic" and (src.grade == nil or r.length > 99) then
			p.grade = nil
		end
	end
	if s == "2" or s == "3" or s == "4" then
		local height = if s == "4" then 0.092 elseif s == "3" then 0.063 else 0.035
		local curl = math.clamp(0.52 + p.curl * 0.35, 0, 1)
		if not p.coil then
			p.coil = Vector3.new(
				height * (1 + 0.20 * lift + 0.19 * tail),
				1.16 + 0.45 * curl,
				0.008 + 0.023 * curl + 0.00028 * (r.front - 100)
			)
		end
	end
	if s == "l" then
		if r.uid == "S044-01" or r.uid == "J184892" or r.uid == "J27992" or r.band then
			p.band, p.bandLift, p.bandWidth = if r.uid == "S044-01" then 2 else 5, 0.029, 0.29
			p.buriedBand = true
		end
		p.tail = math.clamp(0.44 + 0.76 * tail, 0.1, 1)
		p.waveFrame = Vector3.new(0, 0, 0.06 * sweep)
	elseif s == "k" then
		p.growth = "tie"
		p.knotSize = math.clamp(0.86 + width * 0.19 + tail * 0.2, 0.61, 1.14)
		p.part = p.part or 0.045 * sweep
	elseif s == "0" then
		p.density = 0
	end
	if p.kind then
		local v = r.volume / 100
		p.volume = math.clamp(if p.volume then p.volume * 0.52 + v * 0.48 else v, 0.62, 1.34)
		p.nape = math.clamp((p.nape or 0.48) + 0.22 * tail, 0.055, if s == "7" then 0.57 else 1.04)
		p.mirror = if math.abs(sweep) > 0.26 then sweep < 0 else p.mirror or false
		p.part = (p.part or (if s == "7" then 0.15 elseif s == "8" then 0.06 else 0.01)) + 0.018 * opening
		if s == "m" or s == "9" then
			p.part = math.clamp(p.part + 0.11 * sweep, -0.13, 0.13)
			p.edge += Vector3.new(0, 0.23 * opening, 0)
		end
		if s == "5" or s == "6" then
			p.comb = if p.comb then 0.54 * p.comb + 0.46 * sweep else sweep
		end
	end
	if r.tips ~= "" then
		p.lights = Color3.fromHex(r.tips)
		p.scatter = 0.46
		p.crownTint = true
	end
	return p
end
function Roster.prepare(t, uid, slot, roots, sculpture)
	local r = if sculpture then table.clone(sculpture) else read(uid, slot)
	if not r then
		return
	end
	local p = fit(t, r)
	t.fitHair = p
	t.flow = if p.kind then p else nil
	t.fittedCut = r.target
	r.phase = p.phase
	local line
	local builder
	if r.style == "p" or r.style == "q" or r.style == "t" or r.style == "d" or r.style == "r" then
		builder = Strands
		line = Strands.roots(slot, t, r)
	elseif
		r.style == "b"
		or (r.style == "5" and not p.section and (p.nape < 0.44 or r.length < 99))
		or (r.style == "7" and not p.section and r.length <= 106 and r.volume < 110)
	then
		r.short = true
		builder = Short
		line = Short.roots(slot, t, r)
		if p.kind then
			t.flow = t.fitHair
			t.flow.crop = r.style == "5"
		end
	else
		local basis = roots(r.target, t) or Blend.roots(p)
		local front = (100 - r.front) * 0.00056
		local temple = (r.opening - 42) * 0.00019
		line = function(a)
			local y, span = basis(a)
			local c = math.max(0, math.cos(a))
			local edge = front * c * c + temple * 4 * c * (1 - c)
			y = math.clamp(y + edge, -0.214, 0.306)
			return y, math.clamp(span, 0.018, 0.382 - y)
		end
	end
	return r, builder, line
end

return table.freeze(Roster)
