-- Anatomical sections, in local head space. A section is height, half width,
-- facial plane, occipital depth and centre. The mandible climbs towards the ear.
local Design = require(script.Parent.PlayerDesign)
local Contours = require(script.Parent.PortraitContours)
local Sculpt = require(script.Parent.MbappeSculpt)
local Squad = require(script.Parent.SquadSculpt)
local G = {}
local v = Vector3.new
local sin, cos, abs, exp = math.sin, math.cos, math.abs, math.exp
local function bell(a)
	return exp(-a * a)
end
local function smooth(x)
	local t = math.clamp(x, 0, 1)
	return t * t * (3 - 2 * t)
end
local profiles = {
	-- jaw, cheek, arch, bridge, nose, eye axis, orbit breadth, mouth, chin
	{ 0.94, 1, 0.95, 1.04, 0.92, 0.109, 0.100, 0.172, 1.02 },
	{ 1.10, 1.00, 1.08, 0.94, 1.14, 0.114, 0.104, 0.182, 1.01 },
	{ 1.03, 0.96, 1.1, 1.14, 0.9, 0.103, 0.097, 0.171, 1.06 },
	{ 0.96, 1.02, 0.92, 0.87, 1.12, 0.117, 0.106, 0.194, 0.94 },
	{ 1.09, 1.03, 0.97, 1, 1.03, 0.111, 0.098, 0.18, 0.98 },
	{ 0.91, 0.982, 1, 0.98, 1.03, 0.107, 0.109, 0.174, 1.04 },
	{ 1.04, 1.015, 1.16, 1.08, 0.93, 0.113, 0.097, 0.185, 1.04 },
	{ 1, 0.96, 0.96, 0.95, 1.13, 0.108, 0.107, 0.175, 0.99 },
}
local rgb = Color3.fromRGB
local irisPalette = {
	rgb(46, 31, 20),
	rgb(102, 61, 30),
	rgb(139, 101, 43),
	rgb(71, 119, 79),
	rgb(60, 112, 159),
	rgb(126, 149, 154),
}
local browPalette =
	{ rgb(54, 37, 29), rgb(30, 23, 26), rgb(72, 40, 26), rgb(110, 69, 39), rgb(162, 116, 64), rgb(141, 65, 41) }

-- Move the chin, lips, eyelids and ears in one coordinate system. The
-- collar and the cap remain anchored. Applied once after fairing the throat.
local function lengthen(p, amount)
	local y = p.Y
	if not amount or y >= 0.023 or y < -0.40 then
		return p
	end
	local u = math.clamp((0.023 - y) / 0.25, 0, 1)
	local shift = u * (1 + 0.28 * u * (1 - u)) * smooth((y + 0.40) / 0.17)
	return v(p.X, y - amount * shift, p.Z)
end

function G.custom(g, t, f)
	if not t or not t.warp then
		return
	end
	local origin = if t.offset then t.offset * f else Vector3.zero
	local stretch = t.contour and t.contour.stretch
	g.warp = function(point, neutral)
		local y = point.Y / f
		local upper = smooth((y - 0.045) / 0.17)
		local width = 1 + t.warp.x + t.warp.front * bell((y - 0.166) / 0.099)
		local side = point.X / f
		local tilt = (t.asym or 0) * side * bell((y + 0.20) / 0.18)
		local mandible = (t.lowerFace or 0) * smooth((-y - 0.14) / 0.28)
		local p = origin
			+ v(
				point.X * width * (1 + (t.temple or 0) * bell((y - 0.06) / 0.12)),
				point.Y + math.max(0, y - 0.045) * t.warp.height * f + (t.warp.lift * upper + tilt - mandible) * f,
				point.Z + (t.slope or 0) * f * upper * math.max(0, y - 0.06)
			)
		return if neutral then p else lengthen(p, stretch)
	end
end

function G.traits(identity, d)
	local variant = if d then d.base else identity % #profiles + 1
	local a = profiles[variant]
	if d and d.photo then
		a = { 1, 1, 1, 1, 1, 0.111, 0.106, 0.183, 1 }
	end
	local t = {
		variant = variant,
		jaw = a[1],
		cheek = a[2],
		brow = a[3],
		bridge = a[4],
		ala = a[5],
		eye = a[6],
		span = a[7],
		mouth = a[8],
		chin = a[9],
		y = -0.022 + (variant % 3 - 1) * 0.005,
		lip = -0.242 + (variant % 4 - 2) * 0.004,
	}
	if d then
		local function offset(name)
			return ((d[name] or 11) - 11) / 10
		end
		t.hairKey = "@"
			.. Design.key(
				d,
				{ "skull", "heightHead", "forehead", "browHeight", "slope", "temple", "asym", "lowerFace" }
			)
		t.key = t.hairKey .. Design.key(d, { "base", "jaw", "chin", "cheek", "bridge", "nose", "tip", "spacing" })
		t.key ..= Design.key(d, {
			"jawline",
			"orbit",
			"eyeLevel",
			"browLevel",
			"nasalRoot",
			"noseLength",
			"projection",
			"flare",
			"convexity",
			"chinWidth",
			"cheekLevel",
			"hollow",
			"mouthLevel",
		})
		t.surfaceKey = t.key .. Design.key(d, { "ear", "earTilt" })
		t.lidKey = t.key .. Design.key(d, { "eyeSize", "tilt", "opening", "mouth", "lips", "lidFold", "bow" })
		t.lineKey = t.lidKey .. Design.key(d, { "iris", "brows", "arch", "browColor", "irisSize" })
		t.slope = 0.16 * offset("slope")
		t.temple = 0.057 * offset("temple")
		t.asym = 0.042 * offset("asym")
		t.lowerFace = 0.036 * offset("lowerFace")
		t.jawline = 0.064 * offset("jawline")
		t.orbit = 0.016 * offset("orbit")
		t.y += 0.015 * offset("eyeLevel")
		t.fold = offset("lidFold")
		t.irisScale = 1 + 0.13 * offset("irisSize")
		t.browLevel = 0.0105 * offset("browLevel")
		t.rootWidth = 0.037 + 0.012 * offset("nasalRoot")
		t.length = 0.019 * offset("noseLength")
		t.projection = 1 + 0.37 * offset("projection")
		t.flare = 1 + 0.24 * offset("flare")
		t.curve = 0.018 * offset("convexity")
		t.chinWidth = 0.115 * offset("chinWidth")
		t.cheekLevel = 0.026 * offset("cheekLevel")
		t.hollow = 0.015 * offset("hollow")
		t.lip += 0.016 * offset("mouthLevel") - t.length * 0.24
		t.bow = 0.0043 * offset("bow")
		t.warp = {
			x = 0.067 * offset("skull"),
			front = 0.060 * offset("forehead"),
			height = 0.115 * offset("heightHead"),
			lift = 0.034 * offset("browHeight"),
		}
		t.jaw = math.clamp(t.jaw + 0.101 * offset("jaw"), 0.86, 1.15)
		t.cheek = math.clamp(t.cheek + 0.061 * offset("cheek"), 0.934, 1.072)
		t.chin += 0.69 * offset("chin")
		t.bridge += 0.23 * offset("bridge")
		t.ala += 0.18 * offset("nose")
		t.tip = 0.014 * offset("tip")
		t.eye = math.clamp(t.eye * 0.963 + 0.016 * offset("spacing"), 0.09, 0.128)
		t.span *= 0.935 + 0.15 * offset("eyeSize")
		t.open = 0.91 + 0.166 * offset("opening") + 0.043 * offset("eyeSize")
		t.tilt = 0.008 * offset("tilt")
		t.iris = irisPalette[d.iris]
		t.browColor = browPalette[d.browColor]
		t.arch = 0.014 * offset("arch")
		t.weight = 1 + 0.48 * offset("brows")
		t.ear = 1 + 0.156 * offset("ear")
		t.earTilt = 0.022 * offset("earTilt")
		t.mouth *= 0.987 + 0.16 * offset("mouth")
		t.full = 1 + 0.39 * offset("lips")
	end
	return t
end
-- Authored models are keyed by identity, not by kit or hairstyle. A
-- player-created likeness still goes through the independent editor.
function G.clubHead(identity, d, portrait)
	local t = if portrait and portrait.uid == Sculpt.id then {} else G.traits(identity, d)
	if portrait then
		G.portrait(t, d, portrait)
		if portrait.uid == "J1004725" and not portrait.baseMorph and t.sections then
			-- The edited copy of this player must keep its own chart and cache.
			t.pilot267 = true
			for _, key in { "hairKey", "key", "surfaceKey", "lidKey", "lineKey" } do
				t[key] ..= "/pilot267"
			end
			t.eye, t.span, t.open, t.y = 0.111, 0.107, 0.96, -0.018
			t.length, t.lip, t.mouth = -0.021, -0.214, 0.203
			t.ala, t.flare = 1.08, 1.02
			t.warp = { x = 0.024, front = 0.009, height = -0.024, lift = -0.007 }
			t.temple, t.slope, t.lowerFace = 0.006, 0.034, -0.019
			-- The generic photographic width compensation was fitted to the
			-- stock cranium. Keep the final jaw pass in the pilot's own frame.
			local c = t.contour
			c.stretch, c.angle, c.liftJaw = 0.043, 0.049, 0.020
			c.sideCheek, c.sideJaw, c.sideChin = 0.006, 0.003, 0.002
			c.frontCheek, c.frontJaw, c.frontChin = 0.003, 0.002, 0.003
			c.definition, c.masseter, c.gonion = 0.0039, 0.0043, 0.0004
			c.throatIn, c.throatSet, c.neck = 0.031, 0.007, 1.011
			c.padZ, c.tipRound, c.flat = 0.0025, 0.0036, 0.294
			c.submental = {
				{ 8, 2 },
				{ 15, 3 },
				{ 15, 2 },
				{ 11, 2 },
				{ 6, 3 },
				{ 4, 5 },
				{ 4, 5 },
				{ 3, 3 },
			}
			t.ear, t.earTilt = 0.898, 0.0045
			local n = t.nasolabial
			n.wing, n.wingRadius, n.tipRadius = 0.055, 0.021, 0.033
			n.nostrilX, n.nostrilY, n.nostrilRadius = 0.038, -0.161, 0.015
		end
	end
	return t
end

-- Dimensions in the unwarped chart. The outer mesh, alar recesses,
-- vermilion and oral cavity must all use these same landmarks.
local function nasolabial(t, pilot)
	local c = t.contour
	local flare = math.clamp(t.flare or 1, 0.80, 1.21)
	local breadth = math.clamp(t.ala, 0.74, 1.4)
	local wing = 0.047 * breadth
	local fullness = 0.6 + 0.4 * t.full
	local width = if pilot then 0.057 else 0.049 * (0.62 * c.tipBreadth + 0.38 * breadth)
	local top = if pilot then 0.021 else 0.0170 * fullness * c.upperLip
	-- Frontal fits constrain the tip, not the underside of the nose.
	-- Let the ala sweep down independently on long philtra.
	local slope = math.clamp((-t.lip - t.length - 0.221) * 0.29, -0.003, 0.015)
	return {
		tipRadius = math.clamp(width, 0.039, 0.066),
		tipHeight = 0.128 + (t.tip or 0) * 0.68 + slope * 0.41,
		tipDepth = math.clamp(0.056 * t.projection * t.bridge, 0.036, if pilot then 0.056 else 0.072),
		wing = wing,
		wingRadius = 0.021 * flare + 0.003 * breadth,
		slope = slope,
		nostrilX = wing * 0.71,
		nostrilY = -0.159 - slope + 0.12 * (c.septum - 0.019),
		nostrilRadius = math.min(wing * 0.45, 0.016 * flare),
		upper = math.clamp(top, 0.011, 0.025),
		lower = if pilot then 0.030 else math.clamp(0.0215 * fullness * (c.lowerLip or 1), 0.014, 0.029),
		bow = math.clamp(0.0025 * c.lipArch + 0.35 * (t.bow or 0), 0.0015, 0.005),
		roll = math.clamp(0.0026 + c.projectionLip * 0.13, 0.0026, 0.0048),
	}
end
function G.portrait(t, d, portrait)
	-- Anchor the pigment to the portrait, even when it changes squad,
	-- shirt or playback instance. Keep the artist's base skin colour.
	local seed = 0
	for i = 1, #portrait.uid do
		seed = (seed * 31 + portrait.uid:byte(i)) % 4093
	end
	t.skinPhase = seed / 29.7
	t.olive = portrait.uid == "J1004725"
	if portrait.fitHair and portrait.fitHair.cut == portrait.cut then
		t.fitHair = portrait.fitHair
		if t.fitHair.kind then
			t.flow = t.fitHair
		end
	end
	if portrait.uid == Sculpt.id then
		Sculpt.bind(t)
		t.whisker = portrait.beard
		t.fade = portrait.beard:Lerp(portrait.skin, 0.39)
		Contours.apply(t, portrait.uid, d, portrait.baseMorph)
		t.nasolabial = nasolabial(t, false)
		return
	end
	if d.photo then
		t.brow = 1 + (d.brows - 11) * 0.031
		t.profileLift = (d.hairLift - 11) * 0.008
		t.profilePart = (d.hairPart - 11) * 0.012
		t.hairKey ..= Design.key(d, { "hairLift", "hairPart" })
		local key = Design.key(d, { "brows" })
		t.key ..= key
		t.surfaceKey ..= key
		t.lidKey ..= key
		t.lineKey ..= key
	end
	t.sculpt = true
	t.fuzz, t.stache = d.beard, d.stache
	t.whisker = portrait.beard
	t.fade = portrait.beard:Lerp(portrait.skin, 0.39)
	t.surfaceKey ..= "/club/" .. d.beard
	t.key ..= "/club"
	t.lidKey ..= "/club"
	t.lineKey ..= "/club" .. d.beard .. d.stache .. portrait.beard:ToHex() .. portrait.skin:ToHex()
	t.y += 0.003 * (d.browHeight - 11) / 5
	t.lip += 0.005 * (d.chin - 11) / 6
	t.eye *= 0.991
	t.mouth *= 1.032
	t.span *= 1.01
	t.brow *= 0.93
	Contours.apply(t, portrait.uid, d, portrait.baseMorph, portrait.section)
	if t.contour then
		t.nasolabial = nasolabial(t, portrait.uid == "J1004725" and not portrait.baseMorph)
	end
	if t.fitHair then
		-- Returning to a preset with the same cut number must not reuse
		-- the stock editor mesh or its painted roots.
		t.hairKey ..= "/groom"
		t.surfaceKey ..= "/groom"
	end
end
local skull = {
	{ -0.422, 0.062, 0.079, 0.077, -0.192 },
	{ -0.408, 0.101, 0.118, 0.128, -0.178 },
	{ -0.386, 0.137, 0.164, 0.176, -0.143 },
	{ -0.356, 0.173, 0.221, 0.206, -0.090 },
	{ -0.309, 0.211, 0.268, 0.202, -0.041 },
	{ -0.258, 0.232, 0.297, 0.233, -0.012 },
	{ -0.202, 0.245, 0.309, 0.248, 0.007 },
	{ -0.159, 0.255, 0.313, 0.266, 0.012 },
	{ -0.110, 0.267, 0.312, 0.300, 0.019 },
	{ -0.083, 0.277, 0.311, 0.329, 0.024 },
	{ -0.051, 0.279, 0.306, 0.351, 0.026 },
	{ -0.019, 0.275, 0.293, 0.365, 0.026 },
	{ 0.011, 0.272, 0.300, 0.377, 0.024 },
	{ 0.05, 0.271, 0.316, 0.38, 0.023 },
	{ 0.094, 0.268, 0.312, 0.38, 0.028 },
	{ 0.165, 0.269, 0.304, 0.372, 0.03 },
	{ 0.234, 0.252, 0.281, 0.347, 0.036 },
	{ 0.302, 0.22, 0.238, 0.297, 0.045 },
	{ 0.350, 0.175, 0.179, 0.233, 0.051 },
	{ 0.389, 0.106, 0.116, 0.143, 0.05 },
	{ 0.407, 0.044, 0.061, 0.058, 0.049 },
	{ 0.410, 0.003, 0.004, 0.004, 0.049 },
}
-- The pilot has an independent sagittal outline. Front and back are
-- distances from the head origin, so moving a temple does not displace
-- the bridge. The last column is the depth of the lateral extremum.
local pilotSections = {
	{ -0.422, 0.065, 0.269, -0.114, -0.192 },
	{ -0.373, 0.153, 0.306, 0.045, -0.119 },
	{ -0.330, 0.186, 0.306, 0.125, -0.060 },
	{ -0.288, 0.211, 0.296, 0.181, -0.029 },
	{ -0.230, 0.228, 0.298, 0.231, -0.003 },
	{ -0.175, 0.242, 0.299, 0.271, 0.011 },
	{ -0.116, 0.257, 0.294, 0.322, 0.018 },
	{ -0.071, 0.267, 0.286, 0.362, 0.022 },
	{ -0.016, 0.265, 0.279, 0.391, 0.024 },
	{ 0.048, 0.261, 0.285, 0.405, 0.025 },
	{ 0.110, 0.263, 0.281, 0.409, 0.028 },
	{ 0.166, 0.266, 0.273, 0.401, 0.035 },
	{ 0.226, 0.257, 0.252, 0.382, 0.041 },
	{ 0.278, 0.238, 0.217, 0.354, 0.049 },
	{ 0.325, 0.207, 0.170, 0.306, 0.059 },
	{ 0.368, 0.158, 0.107, 0.238, 0.067 },
	{ 0.396, 0.096, 0.031, 0.167, 0.070 },
	{ 0.407, 0.046, -0.022, 0.116, 0.071 },
	{ 0.410, 0.009, -0.062, 0.080, 0.071 },
}
local function pilotSection(y)
	local i = 2
	while i < #pilotSections and y > pilotSections[i][1] do
		i += 1
	end
	local l, r = pilotSections[i - 1], pilotSections[i]
	local p, q = pilotSections[i - 2] or l, pilotSections[i + 1] or r
	local dy = r[1] - l[1]
	local u = math.clamp((y - l[1]) / dy, 0, 1)
	local h = u * u * (3 - 2 * u)
	local lead = dy * u * (1 - u) ^ 2 / (r[1] - p[1])
	local trail = dy * u * u * (1 - u) / (q[1] - l[1])
	local function sample(k)
		return l[k] + h * (r[k] - l[k]) + lead * (r[k] - p[k]) - trail * (q[k] - l[k])
	end
	local center = sample(5)
	return sample(2), sample(3) + center, sample(4) - center, center
end
local function section(t, y)
	if t.pilot267 then
		return pilotSection(y)
	end
	local l, r = skull[1], skull[#skull]
	for i = 2, #skull do
		if y <= skull[i][1] then
			l, r = skull[i - 1], skull[i]
			break
		end
	end
	local a = math.clamp((y - l[1]) / (r[1] - l[1]), 0, 1)
	local jaw = smooth((-y - 0.095) * 5.2)
	local width = (l[2] + a * (r[2] - l[2]))
		* (1 + (t.jaw - 1) * jaw + (t.cheek - 1) * bell((y + 0.095 - (t.cheekLevel or 0)) / 0.11))
	-- Separate the mandibular angle and the chin even on narrow faces.
	width *= 1 + 0.016 * bell((y + 0.317) / 0.074)
	local depth = l[3] + a * (r[3] - l[3]) + 0.009 * bell((y + 0.354) / 0.044)
	if t.contour then
		-- Control the actual outline, not only the relief at the front. Pull
		-- the lower incisors back gradually without moving the nasal bridge.
		local profile = t.contour
		local blend = 1 - smooth((y - 0.06) / 0.10)
		width += (Contours.width(profile, y) - width) * blend
		depth += 0.004 * bell((y + 0.165) / 0.101) - profile.retract * smooth((-y - 0.143) / 0.227)
	elseif t.sculpt then
		width *= 1 + (t.jawline or 0) * bell((y + 0.246) / 0.102) + (0.05 + (t.chinWidth or 0)) * smooth(
			(-y - 0.294) / 0.119
		)
		-- Never let a wide mandible create a second cheek below a narrow
		-- cheekbone. Blend the constraint in before the angle of the jaw.
		local limit = 0.269 * t.cheek - 0.122 * math.max(0, -y - 0.11)
		local excess = width - limit
		width -= (excess + math.sqrt(excess * excess + 0.00029)) * 0.5 * smooth((-y - 0.112) / 0.102)
		depth += 0.008 * bell((y + 0.18) / 0.115)
	end
	return width, depth, l[4] + a * (r[4] - l[4]), l[5] + a * (r[5] - l[5])
end
-- The tip is carried by two gently joined domes. The alae turn back
-- towards the cheek independently from the tapering bridge. Carve a
-- depression in the base surface under each visible nostril.
local function nasalSurface(t, n, a, ny, ridge)
	local bridge = ridge * t.bridge * (1.24 - 0.23 * smooth((-ny - 0.092) / 0.083))
	if ny < -0.252 or a > 0.156 or ny > 0.008 then
		return bridge
	end
	local u = a / n.tipRadius
	local vTip = (ny + n.tipHeight) / 0.043
	local tip = n.tipDepth * exp(-u * u * (0.59 + 0.52 * u * u) - vTip * vTip * (0.92 + 0.16 * vTip * vTip))
	local alar = (a - n.wing) / n.wingRadius
	local base = ny + n.slope
	local returnEdge = bell((alar - 1.06) / 0.59) * bell((base + 0.151) / 0.022)
	local wing = 0.036 * bell(alar) * bell((base + 0.143 + 0.003 * alar) / 0.024)
	local septum = t.contour.septum * bell(a / 0.017) * bell((base + 0.160) / 0.022)
	local normal = (a - n.nostrilX) / n.nostrilRadius
	local hollow = bell(normal * 0.88) * bell((ny - n.nostrilY - 0.003 * normal) / 0.0105)
	local plane = bridge + tip + wing - 0.0068 * returnEdge + septum - 0.009 * hollow
	-- Preserve the measured sagittal landmark. Flattening the whole dorsum
	-- moved the apex one or two mesh rings, particularly on shorter noses.
	-- Give the apex some breadth by distributing the projection over
	-- the supratip and both alar planes rather than a single vertex.
	local center = (1 - smooth(a / (n.tipRadius * 0.76)))
		* smooth((-ny - 0.050) / 0.040)
		* (1 - smooth((-ny - 0.153) / 0.038))
	if center <= 0 then
		return plane
	end
	local apex = 0.051
		* t.projection
		* bell((ny + 0.131 + (t.tip or 0)) / 0.042)
		* bell(a / (0.045 * t.ala * t.contour.tipBreadth))
	local pad = 0.032 * bell((a - n.wing) / (0.026 * (t.flare or 1))) * bell((ny + 0.145) / 0.024)
	local mid = (ridge * 1.24 + apex * 1.16) * t.bridge
		+ 1.17 * pad
		+ t.contour.septum * bell(a / 0.018) * bell((ny + 0.162) / 0.023)
		+ 0.0036 * bell((ny + 0.125) / 0.093)
	return plane + center * (mid - plane)
end
local function relief(t, x, y)
	local a = abs(x)
	local ny = y + (t.length or 0)
	local ridge = (0.041 * bell((y + 0.052) / 0.111) + (t.curve or 0) * bell((ny + 0.082) / 0.038))
		* bell(a / (t.rootWidth or 0.040))
	local nose
	if t.nasolabial then
		nose = nasalSurface(t, t.nasolabial, a, ny, ridge)
	else
		local tip = 0.051
			* (t.projection or 1)
			* bell((ny + 0.131 + (t.tip or 0)) / 0.042)
			* bell(a / (0.045 * t.ala * (if t.contour then t.contour.tipBreadth else 1)))
		local wing = 0.032 * bell((a - 0.047 * t.ala) / (0.026 * (t.flare or 1))) * bell((ny + 0.145) / 0.024)
		local columella = (if t.contour then t.contour.septum else 0.024)
			* bell(a / 0.018)
			* bell((ny + 0.162) / 0.023)
		if t.sculpt then
			local alarFold = bell((a - 0.071 * t.ala) / 0.012) * bell((ny + 0.151) / 0.023)
			nose = (ridge * 1.24 + tip * 1.16) * t.bridge + wing * 1.17 - alarFold * 0.008 + columella
		else
			nose = (ridge + tip) * t.bridge + wing + columella
		end
	end
	local orbit = bell((a - t.eye) / 0.069)
	local socket = (0.021 + (t.orbit or 0)) * orbit * bell((y - t.y) / 0.046)
	local arch = 0.021
		* t.brow
		* bell((a - 0.107) / 0.086)
		* bell((y - t.y - 0.052 - (t.browLevel or 0) + 0.11 * (a - 0.107)) / 0.029)
	local zygoma = (if t.sections then 0.020 else 0.029)
		* t.cheek
		* bell((a - 0.164) / 0.073)
		* bell((y + 0.092 - (t.cheekLevel or 0)) / 0.057)
	local hollow = (0.013 + (t.hollow or 0)) * bell((a - 0.177) / 0.058) * bell((y + 0.203) / 0.076)
	-- A shallow dental arch supports both lips. Lip fullness belongs to the
	-- vermilion, not to the entire cylinder of skin below the nose.
	local muzzle = (
		if t.contour then 0.018 + t.contour.projectionLip * 0.34 + 0.003 * smooth((t.chin - 1) * 5) else 0.021
	)
		* bell(a / 0.136)
		* bell((y - t.lip - 0.007) / 0.073)
	local sulcus = 0.009 * bell((a - 0.022) / 0.012) * bell((y - t.lip - 0.036) / 0.029)
	local chin = 0.026 * t.chin * bell(a / (0.085 + 0.16 * (t.chinWidth or 0))) * bell((y + 0.358) / 0.048)
	if t.sculpt then
		local fold = bell((a - 0.066 - 0.45 * (-y - 0.16)) / 0.019) * bell((y + 0.202) / 0.049)
		local lower = bell((y - t.lip + 0.049) / 0.020) * bell(a / 0.066)
		local canthus = bell((a - 0.078) / 0.045) * bell((y - t.y + 0.031) / 0.026)
		local plane = bell((a - 0.178) / 0.049) * bell((y + 0.246) / 0.057)
		if t.nasolabial and a < 0.176 and y < -0.085 then
			local height = y - t.lip
			local columns = 0.023 - 0.008 * smooth((height - 0.014) / 0.053)
			local philtrum = bell((a - columns) / 0.013) - 0.48 * bell(a / 0.011)
			sulcus = 0.013 * philtrum * bell((height - 0.037) / 0.026)
			muzzle -= 0.0040 * bell(a / 0.09) * bell(height / 0.042)
		end
		return nose
			+ arch * (if t.contour then 0.76 else 1)
			+ zygoma * (if t.contour then 0.66 else 0.76)
			+ plane * (0.008 + 0.038 * (t.jaw - 1))
			+ muzzle
			+ chin
			+ sulcus * (if t.contour then 0.31 else 0.53)
			- socket * (if t.sections then 0.53 else 0.79)
			- hollow * (if t.contour then (if t.sections then 0.28 else 0.53) else 0.63)
			- (if t.contour then 0.0016 else 0.006) * fold
			- (if t.contour then 0.003 else 0.005) * lower
			- (if t.contour then 0.002 else 0.004) * canthus
	end
	return nose + arch + zygoma + muzzle + chin + sulcus - socket - hollow
end
-- One surface for the visible skin and the moving margins. The orbital rim
-- runs obliquely into the cheek. The bridge widens towards the nasal bones,
-- then gives way to the two tip cartilages and the recessed alar base.
local function pilotFront(t, x, y, cs, depth, center)
	local a = abs(x)
	local curve = 0.756 + 0.185 * smooth((y - 0.068) / 0.215)
	local plane = center - depth * cs ^ curve
	if y > 0.280 or cs <= 0 then
		return plane
	end
	local lateral = a - t.eye
	local orbitY = y - t.y - lateral * 0.048 + x * 0.009
	local browY = orbitY - 0.050 + lateral * 0.082 + lateral * lateral * 1.7
	local canthus = lateral + 0.041
	local infraorbital = orbitY + 0.035 - 0.12 * lateral - 2.7 * lateral * lateral
	local reliefZ = 0.006 * bell((a - 0.096) / 0.105) * bell((y - 0.121) / 0.074)
		- 0.011 * bell((a - 0.223) / 0.044) * bell((y - 0.064) / 0.095)
		+ 0.024 * bell((lateral + 0.009) / 0.089) * bell(browY / 0.037)
		+ 0.004 * bell((a - 0.038) / 0.038) * bell((y - 0.036) / 0.046)
		- 0.018 * bell((lateral + 0.015) / 0.067) * bell((orbitY - 0.006) / 0.037)
		- 0.005 * bell(canthus / 0.031) * bell((orbitY + 0.012) / 0.029)
		+ 0.006 * bell(lateral / 0.060) * bell(infraorbital / 0.022)
		- 0.003 * bell(canthus / 0.034) * bell((infraorbital + 0.009 + 0.31 * canthus) / 0.016)
	local malarY = y + 0.097 - 0.24 * (a - 0.142) + 0.015 * x
	local malar = (0.018 + 0.007 * x) * bell((a - 0.158) / 0.076) * bell(malarY / 0.073)
		+ 0.013 * bell((a - 0.122) / 0.079) * bell((y + 0.151) / 0.083)
		- 0.0032 * bell((a - 0.182) / 0.055) * bell((malarY + 0.115) / 0.085)
	reliefZ += malar
	if a < 0.165 and y < 0.16 then
		local n = t.nasolabial
		local ny = y + t.length
		local u = smooth((-ny - 0.022) / 0.120)
		local dorsum = 0.015 + 0.024 * u + 0.009 * bell((ny + 0.083) / 0.045)
		local spine = dorsum * bell((x + 0.002 * u) / (0.034 + 0.007 * u))
		spine *= smooth((0.105 - ny) / 0.083) * (1 - smooth((-ny - 0.115) / 0.068))
		local tip = 0.024 * bell((x - 0.017) / n.tipRadius) + 0.023 * bell((x + 0.019) / n.tipRadius)
		local ala = (a - n.wing - 0.015 * x) / n.wingRadius
		local naris = (a - n.nostrilX) / n.nostrilRadius
		local alarY = ny + 0.149 + 0.003 * ala - 0.013 * x
		local alarBase = 0.034 * bell(ala) * bell(alarY / 0.022)
			- 0.008 * bell((ala - 1.08 + 4.1 * abs(alarY)) / 0.62) * bell(alarY / 0.026)
			+ 0.014 * bell(x / 0.016) * bell((ny + 0.164) / 0.020)
			- 0.005 * bell(naris) * bell((ny - n.nostrilY - 0.003 * naris) / 0.012)
		reliefZ += spine + tip * bell((ny + 0.138) / 0.035) + alarBase
	end
	local lipY = y - t.lip
	local column = 0.024 - 0.011 * smooth((lipY - 0.013) / 0.058)
	local muzzle = 0.036 * bell(x / 0.111) * bell((lipY - 0.009) / 0.072)
		+ 0.007 * (bell((a - column) / 0.013) - 0.49 * bell(x / 0.014)) * bell((lipY - 0.038) / 0.025)
		- 0.004 * bell((a - 0.074 + 0.52 * (y + 0.145)) / 0.017) * bell((y + 0.186) / 0.055)
		+ 0.005 * bell((a - 0.108) / 0.038) * bell((lipY + 0.010) / 0.043)
		- 0.004 * bell(x / 0.069) * bell((lipY + 0.062) / 0.024)
		+ 0.017 * bell((x - 0.002) / 0.092) * bell((y + 0.332) / 0.054)
	return plane - (reliefZ + muzzle) * smooth(cs / 0.55) * (1 - smooth((y - 0.197) / 0.083))
end
function G.front(t, x, y)
	local width, depth, _, center = section(t, y)
	local theta = math.clamp(x / width, -1, 1)
	if t.pilot267 then
		return pilotFront(t, x, y, math.sqrt(math.max(0, 1 - theta * theta)), depth, center)
	end
	local z = center - depth * math.max(0, 1 - theta * theta) ^ 0.345 - relief(t, x, y)
	if t.sections then
		return z + Squad.depth(t.sections, x, y)
	end
	return if t.sculptId then Sculpt.surface(x, y, z) else z
end
function G.skull(t, y, a)
	local width, depth, rear, center = section(t, y)
	local sn, cs = sin(a), cos(a)
	local x = width * sn
	local z
	if t.pilot267 then
		z = if cs > 0 then pilotFront(t, x, y, cs, depth, center) else center + rear * (-cs) ^ 0.96
	elseif cs <= 0 then
		z = center + rear * (-cs) ^ 0.92
	else
		z = center - depth * cs ^ 0.69 - relief(t, x, y)
	end
	if t.sculptId and cs > 0 then
		z = Sculpt.surface(x, y, z)
	elseif t.sections and cs > 0 and not t.pilot267 then
		z += Squad.depth(t.sections, x, y)
	end
	if t.contour and not t.bare and t.contour.cut == 57 then
		-- The short crop grows out of the scalp. Its silhouette belongs
		-- to the same skin, including the first millimetres above the fade.
		local rise = smooth((y - 0.185) / 0.172)
		local tuft = math.noise(x * 66, y * 77, z * 66)
		local lift = rise * (0.018 + 0.006 * tuft + (t.contour.crest or 0) * 0.30)
		x += lift * sn * 0.49
		z -= lift * cs * 0.49
		y += lift
	end
	if t.contour and cs < 0 then
		-- Occipital arc: carry the nape up behind the ear, then ease it
		-- into the vault. The groom samples this same meridian.
		local extension = 0.018 * smooth((0.011 - y) / 0.13)
		z += extension * (-cs) ^ 1.55
	end
	local rise = smooth((-y - 0.13) * 3.45) * ((1 - cs) * 0.057) * smooth((y + 0.45) * 9)
	if t.contour then
		-- Ascending ramus behind the mouth. The chin stays level at the
		-- front, while the sides roll into the upper neck below the ear.
		local side = smooth((abs(x) - 0.042) / 0.188)
		rise += t.contour.angle * side * smooth((-y - 0.132) / 0.21) * 0.66
		rise += 0.029 * smooth((z + 0.226) / 0.143) * smooth((-y - 0.323) / 0.094)
	end
	return v(x, y + rise, z)
end

local heights = {
	-0.422,
	-0.407,
	-0.387,
	-0.36,
	-0.337,
	-0.315,
	-0.294,
	-0.273,
	-0.255,
	-0.242,
	-0.229,
	-0.212,
	-0.196,
	-0.177,
	-0.16,
	-0.15,
	-0.139,
	-0.128,
	-0.115,
	-0.095,
	-0.081,
	-0.064,
	-0.048,
	-0.035,
	-0.021,
	-0.006,
	0.010,
	0.025,
	0.039,
	0.055,
	0.077,
	0.11,
	0.15,
	0.197,
	0.235,
	0.273,
	0.303,
	0.329,
	0.35,
	0.374,
	0.39,
	0.402,
	0.41,
}

-- Sample the pilot's unwarped chart for both fixed skin and animated
-- margins. Pores belong to the material. Vertex colours only carry broad
-- pigment, vascular zones and the innermost contact of the folds.
function G.pigment(t, x, y)
	local a = abs(x)
	local eye = a - t.eye
	local dy = y - t.y
	local ny = y + t.length
	local lip = y - t.lip
	local phase = t.skinPhase
	local cloud = math.noise(15 * x, 12 * y, phase)
	local mottling = math.noise(37 * x, 32 * y, phase + 1.53)
	local orbital = bell(eye / 0.071) * bell((dy - 0.007) / 0.046)
	local trough = bell((eye + 0.012) / 0.057) * bell((dy + 0.036 + 0.14 * eye) / 0.018)
	local inner = bell((eye + 0.049) / 0.022) * bell((dy - 0.003) / 0.031)
	local cheek = bell((a - 0.156) / 0.068) * bell((y + 0.119 - 0.19 * (a - 0.135)) / 0.069)
	local alar = bell((a - 0.046) / 0.049) * bell((ny + 0.135) / 0.044)
	local nostril = bell((a - 0.038) / 0.032) * bell((ny + 0.160) / 0.013)
	local sulcus = bell((a - 0.078 + 0.46 * (y + 0.145)) / 0.014) * bell((ny + 0.173) / 0.033)
	local chin = bell(x / 0.075) * bell((lip + 0.047) / 0.022)
	local corner = bell((a - 0.097) / 0.017) * bell((lip + 0.005) / 0.015)
	local beard = smooth((-y - 0.151) / 0.108) * smooth((a - 0.087) / 0.081)
	local freckle = math.max(0, -mottling + 0.27 * cloud - 0.215) * cheek
	local tint = 0.030 * cloud + 0.025 * mottling - 0.20 * freckle
	local blood = (0.43 * cheek + 0.88 * alar + 0.47 * inner) * (1 + 0.28 * cloud)
	local contact = 0.116 * orbital
		+ 0.090 * trough
		+ 0.056 * inner
		+ 0.196 * nostril
		+ 0.089 * sulcus
		+ 0.10 * chin
		+ 0.092 * corner
	local base = 0.978 + tint - contact - 0.038 * beard - 0.053 * smooth((-y - 0.168) / 0.168)
	local rim = orbital + 0.48 * trough
	return Color3.new(
		math.clamp(base - 0.106 + 0.069 * blood - 0.014 * rim - 0.017 * beard, 0, 1),
		math.clamp(base - 0.048 * blood - 0.058 * rim + 0.012 * mottling, 0, 1),
		math.clamp(base - 0.072 * blood - 0.045 * rim - 0.018 * cloud + 0.023 * beard, 0, 1)
	)
end

local function skin(t, p)
	local x, y = abs(p.X), p.Y
	local front = smooth((0.015 - p.Z) * 7)
	if t.pilot267 then
		local side = Color3.new(0.935, 0.96, 0.947)
		return if front == 0 then side else side:Lerp(G.pigment(t, p.X, y), front)
	end
	local hollow = bell((x - t.eye) / 0.078) * bell((y - t.y) / 0.049)
	local lower = bell((x - 0.125) / 0.065) * bell((y - t.y + 0.038) / 0.016)
	local warm = bell((x - 0.165) / 0.075) * bell((y + 0.108) / 0.065)
		+ 0.53 * bell(x / 0.075) * bell((y + 0.135) / 0.032)
	local ny = y + (t.length or 0)
	local side = bell((x - 0.049 * t.ala) / 0.016) * bell((ny + 0.079) / 0.083)
	local nose = bell(x / 0.068) * bell((ny + 0.165) / 0.013)
	local fold = bell((x - 0.071 * t.ala - 0.44 * (-ny - 0.166)) / 0.013) * bell((ny + 0.178) / 0.041)
	local glabella = bell((x - 0.078) / 0.065) * bell((y - t.y - 0.023) / 0.022)
	local jaw = smooth((-y - 0.10) * 3)
	local lip = bell(x / 0.09) * bell((y - t.lip + 0.049) / 0.019)
	local cheek = bell((x - 0.185) / 0.064) * bell((y + 0.189) / 0.066)
	-- The sculpt already casts a shadow. Bake only contact occlusion and
	-- colour variation, in a single pass so the folds never stack.
	local value
	if t.contour then
		local commissure = bell((x - t.mouth * 0.48) / 0.018) * bell((y - t.lip) / 0.013)
		local occlusion = 0.125 * hollow
			+ 0.058 * lower
			+ 0.075 * side
			+ 0.246 * nose
			+ 0.103 * lip
			+ 0.040 * cheek
			+ 0.041 * fold
			+ 0.067 * glabella
			+ 0.055 * commissure
		value = 0.987 - front * occlusion - 0.092 * jaw - 0.066 * smooth((x - 0.205) * 14)
		if t.sections and front > 0 then
			-- Low-frequency variations belong to the skin underneath the
			-- hair and beard. Signed local coordinates break mirror symmetry.
			local phase = t.skinPhase or 0
			local cloud = math.noise(21 * p.X, 19 * y, phase)
			local grain = math.noise(51 * p.X, 44 * y, phase + 1.53)
			local spot = math.max(0, grain - 0.39) * (warm + cheek)
			local blush = (0.68 + 0.34 * cloud) * warm
			local orbital = hollow * 0.53 + lower
			local tint = (0.018 * cloud + 0.012 * grain - 0.074 * spot) * front
			local base = value + tint
			local olive = if t.olive then 0.087 else 0
			return Color3.new(
				math.clamp(base - front * (0.028 * orbital + olive), 0, 1),
				math.clamp(base - front * (0.068 * blush + 0.036 * orbital - 0.012 * cloud), 0, 1),
				math.clamp(base - front * (0.082 * blush + 0.024 * orbital + 0.015 * cloud - 0.24 * olive), 0, 1)
			)
		end
	else
		value = 0.985
			- front * (0.185 * hollow + 0.101 * lower + 0.094 * side + 0.30 * nose + 0.17 * lip + 0.091 * cheek + 0.091 * fold + 0.114 * glabella)
			- 0.12 * jaw
			- 0.08 * smooth((x - 0.205) * 14)
	end
	return Color3.new(
		value,
		value - 0.078 * warm * front - 0.027 * lower,
		value - 0.091 * warm * front - 0.024 * hollow
	)
end
-- Ears are built after the final cheek, jaw and neck pass. Measure five
-- points along each temple on the actual mesh, including on the TV LOD.
-- The old analytic width could be far outside the reshaped lower jaw.
local function pinna(g, s, t, f, distant, warp)
	local height = math.clamp(t.ear or 1, 0.87, 1.13)
	local spread = math.clamp(t.earTilt or 0, -0.02, 0.02)
	local flare = if t.contour then t.contour.flare else 0.008
	local width = 1 + spread * 4 + 0.24 * (height - 1)
	local tip = 0.92 + spread * 8 + 4 * (flare - 0.008)
	local n = if distant then 18 else 52
	local earY = if t.pilot267 then -0.077 + s * 0.002 else -0.066 + 0.30 * ((t.y or -0.022) + 0.022)
	local function position(h)
		local point = v(s * 0.26, earY + 0.095 * height * h, 0.004) * f
		return if warp then warp(point) else point
	end
	local base, top = position(-1), position(1)
	local span = top.Y - base.Y
	local front = if distant then 6 else 17
	local column = 1 + (if s < 0 then n - front else front)
	local index = column
	local roots = table.create(5)
	for k = 1, 5 do
		local y = base.Y + (k - 1) * span * 0.25
		while index + n < g.earStart and g.points[index + n].p.Y < y do
			index += n
		end
		-- Use the side meridian nearest the canal. Tangents on either
		-- side of it point towards the cheek and the occiput.
		local a, b = g.points[index].p, g.points[index + n].p
		local u = math.clamp((y - a.Y) / math.max(b.Y - a.Y, 0.00001), 0, 1)
		roots[k] = s * (a.X + (b.X - a.X) * u)
	end
	local function temple(h)
		local r = math.clamp(2 + 2 * h, 0, 4)
		local i = math.min(math.floor(r) + 1, 4)
		return roots[i] + (roots[i + 1] - roots[i]) * (r + 1 - i)
	end
	local rings = if distant
		then { { 0.16, 0 }, { 0.92, 0 }, { 0.79, 0.031 }, { 0.24, 0.068 } }
		else {
			{ 0.06, 0 },
			{ 0.195, 0 },
			{ 0.335, 0 },
			{ 0.46, 0 },
			{ 0.58, 0 },
			{ 0.68, 0 },
			{ 0.765, 0 },
			{ 0.85, 0 },
			{ 0.918, 0 },
			{ 0.977, 0 },
			{ 1, 0.006 },
			{ 0.945, 0.016 },
			{ 0.77, 0.034 },
			{ 0.48, 0.056 },
			{ 0.16, 0.072 },
		}
	local prev
	for _, row in rings do
		local radius, back = row[1], row[2]
		local ring = g:ring(if distant then 8 else 24, function(a)
			local h, b = cos(a) * radius, s * sin(a) * radius
			local lobe = smooth((-h - 0.46) * 2.45)
			local upper = smooth((h - 0.08) * 1.55)
			-- The helix leans backwards above the canal. The lobule is
			-- shorter, rounder and closer to the skin than the upper rim.
			local u = b * (0.98 + h * 0.074 + 0.045 * lobe) + 0.18 * h * tip - 0.09 * (1 - radius)
			local rise = h + 0.07 * b + 0.048 * upper * b - 0.11 * (1 - radius) - 0.018 * lobe
			if t.pilot267 then
				-- Rotate the upper ear backwards independently of the lobule.
				-- The lower rim blends into the cheek just ahead of the canal.
				u = b * (1 + 0.09 * upper - 0.092 * lobe) + 0.176 * h - 0.065 * (1 - radius)
				rise = h + 0.063 * b * (1 - lobe) - 0.086 * (1 - radius) + 0.049 * lobe
			end
			local y = base.Y + (rise + 1) * span * 0.5
			local z = base.Z + f * height * (0.061 * width * u + 0.005 * h - 0.004 * lobe)
			local medial = smooth((0.075 - u) / 0.63)
			local attachment = medial * smooth((radius - 0.61) / 0.37)
			local tilt = 0.025 + spread * 0.34 + 0.31 * (flare - 0.008)
			local x = 0.014 + 0.005 * h + tilt * u - 0.0025 * h * h
			x += 0.32 * (flare - 0.008) + spread * (0.22 + 0.115 * h)
			x += 0.0045 * lobe - 0.012 * attachment
			local value = 0.88
			if t.pilot267 then
				local cartilage = 1 - smooth(back / 0.016)
				local concha = bell((u + 0.044) / 0.32) * bell((h + 0.119) / 0.30)
				local helix = bell((radius - 0.892) / 0.112) * (1 - lobe) * smooth((u + 0.87) / 0.50)
				local groove = bell((radius - 0.718) / 0.123) * (1 - lobe)
				local antihelix = bell((u - 0.384 + 0.88 * (h + 0.06) ^ 2) / 0.163) * bell(h / 0.551)
				local crus = bell((h - 0.248 + 0.41 * u) / 0.118) * bell((u - 0.06) / 0.37)
				local root = bell((h - 0.040 + 0.29 * u) / 0.125) * bell((u + 0.363) / 0.295)
				local tragus = bell((u + 0.487) / 0.161) * bell((h + 0.174) / 0.159)
				local antitragus = bell((u - 0.040) / 0.21) * bell((h + 0.435) / 0.145)
				local canal = bell((u + 0.260) / 0.15) * bell((h + 0.158) / 0.135)
				local fold = 0.011 * helix
					- 0.004 * groove
					- 0.009 * concha
					- 0.004 * canal
					+ 0.012 * antihelix
					+ 0.010 * crus
					+ 0.009 * root
					+ 0.018 * tragus
					+ 0.009 * antitragus
				local insertion = smooth((-u - 0.09) / 0.48) * smooth((-h - 0.12) / 0.47)
				x += 0.002 + cartilage * fold + lobe * (0.001 - 0.009 * u) - 0.004 * insertion
				z += f * (0.010 + 0.009 * u + 0.002 * upper - 0.003 * lobe - 0.44 * cartilage * fold)
				local rim = 0.070 * helix - 0.160 * groove - 0.16 * concha - 0.31 * canal
				value += rim + 0.059 * (antihelix + crus + root + tragus + antitragus)
				local warmth = 0.52 * concha + 0.30 * groove + 0.19 * lobe + 0.17 * helix
				local shade = math.clamp(value + (0.84 - value) * smooth(back / 0.016) - back * 1.5, 0.36, 1)
				local tint = Color3.new(shade, shade * (0.945 - 0.10 * warmth), shade * (0.914 - 0.080 * warmth))
				local blended = tint:Lerp(Color3.new(0.916, 0.919, 0.916), 0.62 * insertion)
				return v(s * (temple(rise) + f * (x - back)), y, z), blended
			elseif not distant then
				local rim = bell((radius - 0.914) / 0.095) * (1 - lobe) * smooth((u + 0.78) * 4)
				local scapha = bell((radius - 0.743) / 0.114) * (1 - lobe)
				local arch = bell((u - 0.37 + 0.61 * h * h) / 0.164) * bell(h / 0.54)
				local fork = bell((h - 0.265 + 0.46 * u) / 0.142) * bell((u - 0.04) / 0.41)
				local canal = bell((u + 0.235) / 0.19) * bell((h + 0.13) / 0.182)
				local tragus = bell((u + 0.557) / 0.192) * bell((h + 0.147) / 0.20)
				local roll = 0.007 * rim
					- 0.003 * scapha
					+ 0.010 * arch
					+ 0.007 * fork
					+ 0.014 * tragus
					- 0.005 * canal
				x += roll * (1 - smooth(back / 0.016))
				value += 0.11 * rim - 0.18 * scapha + 0.084 * arch + 0.065 * fork - 0.35 * canal + 0.084 * tragus
				value -= 0.109 * bell((u - 0.04) / 0.32) * bell((h + 0.18) / 0.33)
			else
				x += 0.005 * radius
			end
			local shade = math.clamp(value + (0.86 - value) * smooth(back / 0.016) - back * 1.5, 0.38, 1)
			return v(s * (temple(rise) + f * (x - back)), y, z), Color3.new(shade, shade * 0.96, shade * 0.933)
		end)
		if prev then
			g:sew(prev, ring, "pinna")
		else
			g:cap(ring, false, "pinna")
		end
		prev = ring
	end
	g:cap(prev, true, "pinna")
end

function G.fadeUV(p)
	return Vector2.new(
		math.clamp(math.atan2(abs(p.X), 0.019 - p.Z) / math.pi, 0.002, 0.998),
		math.clamp(0.5 - p.Y / 0.86, 0.003, 0.997)
	)
end
local cropped =
	{ -0.41, -0.36, -0.31, -0.235, -0.162, -0.129, -0.084, -0.024, 0.038, 0.12, 0.21, 0.31, 0.378, 0.405 }
-- One skin, from the shirt opening through the floor of the mouth and
-- the angle below each ear. All landmarks in head-local studs. The three
-- meridians do not rise at the same rate under the chin.
-- throat Y/Z, side Y/X/Z, nape Y/Z, torso influence, occlusion
local throat = {
	{ -0.461, -0.072, -0.461, 0.168, 0.061, -0.461, 0.194, 1, 0.97 },
	{ -0.404, -0.058, -0.404, 0.155, 0.065, -0.404, 0.190, 1, 0.98 },
	{ -0.345, -0.062, -0.345, 0.139, 0.064, -0.345, 0.200, 0.99, 0.96 },
	{ -0.305, -0.060, -0.302, 0.126, 0.063, -0.301, 0.200, 0.93, 0.95 },
	{ -0.278, -0.060, -0.265, 0.117, 0.061, -0.260, 0.199, 0.79, 0.93 },
	{ -0.258, -0.067, -0.236, 0.112, 0.057, -0.224, 0.199, 0.60, 0.90 },
	{ -0.245, -0.080, -0.216, 0.110, 0.052, -0.198, 0.200, 0.40, 0.86 },
	{ -0.236, -0.108, -0.202, 0.111, 0.045, -0.178, 0.201, 0.24, 0.82 },
	{ -0.231, -0.139, -0.188, 0.114, 0.038, -0.159, 0.202, 0.13, 0.84 },
	{ -0.225, -0.16, -0.174, 0.118, 0.031, -0.145, 0.204, 0.06, 0.91 },
	{ -0.215, -0.176, -0.157, 0.125, 0.025, -0.132, 0.206, 0.02, 0.95 },
	{ -0.201, -0.183, -0.143, 0.129, 0.022, -0.121, 0.208, 0, 0.96 },
	{ -0.185, -0.184, -0.133, 0.131, 0.020, -0.112, 0.210, 0, 0.96 },
}
-- Fair the underside before computing normals. The profile, collar and
-- moving lip margins are constrained. A wide kernel on the cheek avoids
-- a crease at the boundary between the two meridians.
local function fair(g, rows, n, distant)
	local points = g.points
	local cache = table.create(#rows)
	for j = 1, n do
		local a = 2 * math.pi * (j - 1) / n
		a -= 0.61 * sin(a)
		local cheek = 1 - smooth((cos(a) - 0.43) / 0.48)
		for _ = 1, (if distant then 1 else 5) do
			for i = 2, #rows - 1 do
				local p = points[rows[i][j]].p
				local l = points[rows[i - 1][j]].p
				local r = points[rows[i + 1][j]].p
				local side = smooth((abs(p.X) - 0.039) / 0.058) * smooth((-p.Y - 0.063) / 0.074)
				local weight = math.max(side, cheek, smooth((-p.Y - 0.171) / 0.040) * 0.65)
				local d1, d2 = (p - l).Magnitude, (r - p).Magnitude
				local mid = l:Lerp(r, d1 / (d1 + d2))
				cache[i] = p:Lerp(mid, weight * (if distant then 0.29 else 0.66))
			end
			for i = 2, #rows - 1 do
				points[rows[i][j]].p = cache[i]
			end
		end
	end
end
-- Work in the final, scaled head space. A loft from the jaw to the
-- temple alone fills the buccal hollow, even with a narrow skull chart.
-- Separate the zygoma, cheek plane and jaw angle on the same skin in
-- both LODs. Keep eyelids, oral seam and the rim inside the shirt fixed.
local function planes(g, rows, c, t)
	-- Keep only the actual near-surface roots. These points already include
	-- the player's jaw, throat and asymmetry, unlike the unwarped chart.
	local pins = if t.sections and t.fuzz > 1 and #rows[1] > 18 then {} else nil
	if pins then
		t.whiskerRoots = pins
	end
	local seed = c.liftJaw * 473 + t.mouth * 167 + t.chin * 24
	for _, row in rows do
		for _, index in row do
			local point = g.points[index]
			local p = point.p
			local a, y, z = abs(p.X), p.Y, p.Z
			local base = smooth((y + 0.40) / 0.138)
			local neckMask = base * (1 - smooth((y + 0.242) / 0.136)) * (1 - smooth((-0.056 - z) / 0.083))
			local front = 1 - smooth((z - 0.002) / 0.104)
			local side = smooth((a - 0.055) / 0.092) * front
			local cheek = bell((y + 0.093 - 0.36 * (a - 0.109)) / 0.055)
			local ridge = bell((y + c.cheekPeak - 0.14 * (a - 0.115)) / 0.033)
			if t.pilot267 then
				ridge *= 0.22
				cheek *= 0.51
			end
			local angle = bell((y + 0.132 - 0.22 * (a - 0.109)) / 0.044)
			local chin = bell((y + 0.184 - 0.38 * (a - 0.076)) / 0.047)
			local border = smooth((y + 0.220) / 0.087) * (1 - smooth((y + 0.036) / 0.074))
			local pad = smooth((a - 0.022) / 0.064) * (1 - smooth((z + 0.067) / 0.079))
			local width = (c.angleIn + cheek * (c.sideIn - c.angleIn) - 0.0024 * ridge - c.jawEdge * angle)
				* border
				* side
			width += c.chinIn * chin * pad * (1 - side * 0.55)
			local anterior = smooth((-z - 0.004) / 0.095) * smooth((a - 0.069) / 0.056)
			local plane = anterior * (c.cheekIn * cheek - 0.0025 * ridge - 0.0015 * angle)
			local contour = 1 - c.throatIn * neckMask
			local depth = (z - 0.064) * (1 - 0.078 * neckMask) + 0.064
			-- A sloping mandibular border runs from just in front of the ear
			-- to the chin. Keep it independent of the frontal cheek width.
			-- The same continuous field is sampled on the two tessellations.
			local jawX = a * contour - width
			local jawZ = depth + plane
			-- The lower face is a bridge from cheek to throat. Correct its
			-- final silhouette here, beyond the moving corners of the lips.
			if c.sideCheek and a > 0.082 and y < 0.022 and y > -0.224 then
				local gate = smooth((a - 0.082) / 0.048)
					* smooth((y + 0.224) / 0.043)
					* smooth((0.022 - y) / 0.056)
				local mid = smooth((-0.081 - y) / 0.061)
				local lower = smooth((-0.138 - y) / 0.05)
				local sideOffset = c.sideCheek * (1 - mid) + c.sideJaw * mid
				jawX += gate * (sideOffset * (1 - lower) + c.sideChin * lower)
				if c.frontCheek then
					local add = c.frontCheek * (1 - mid) + c.frontJaw * mid
					jawX += gate * smooth((-0.052 - y) / 0.045) * (add * (1 - lower) + c.frontChin * lower)
				end
			end
			if y < -0.058 and y > -0.338 and z < 0.091 then
				local path = c.hinge + c.rake * (z - 0.024)
				local h = y - path
				local gate = smooth((0.091 - z) / 0.071)
					* smooth((-y - 0.058) / 0.058)
					* smooth((y + 0.338) / 0.073)
				local jaw = gate * smooth((a - 0.031) / 0.063) * smooth((z + 0.170) / 0.046)
				local crest = bell((h - 0.014) / 0.028)
				local under = bell((h + 0.027) / 0.035)
				local projection = jaw * c.definition * (crest - 1.31 * under)
				if t.pilot267 then
					-- The masseter bulges above the angle, then tucks into
					-- the neck. Its anterior edge stops short of the lips.
					local muscle = bell((z + 0.034 - 0.32 * (y + 0.116)) / 0.056)
					local anglePad = (0.0040 + 0.008 * p.X) * bell((h - 0.021) / 0.038)
					local undercut = 0.0026 * bell((h + 0.023) / 0.025)
					projection += jaw * muscle * (anglePad - undercut)
				end
				jawX += projection
				jawZ -= projection * 0.47 * smooth((0.021 - z) / 0.122)
				-- Occlusion follows the underside, not a band of fixed height
				-- across the neck. Preserve the existing skin colour ramp.
				local occlusion = jaw * c.definition * 14 * under
				local tone = point.shade
				point.shade = if type(tone) == "number"
					then tone * (1 - occlusion)
					else tone:Lerp(Color3.new(), occlusion)
				-- Shape the throat behind the chin, leaving both the lip
				-- surface and the back of the neck untouched.
				jawZ += gate * c.throatSet * smooth((-z - 0.011) / 0.052) * bell((y + 0.246) / 0.042) * (1 - smooth(
					(a - 0.04) / 0.064
				))
			end
			if t.sections and t.fuzz > 1 and y < 0.010 and y > -0.265 and z < 0.052 then
				local patch = sin(153 * p.X + 73 * y + 94 * z + seed)
				local center = 1 - smooth((a - 0.023 + 0.003 * patch) / 0.031)
				local edge = -0.164
					+ 0.068 * smooth((a - 0.046) / 0.095)
					+ 0.045 * smooth((z + 0.070) / 0.076)
					+ 0.006 * patch
					+ 0.052 * bell((z + 0.045) / 0.026)
				local root = c.hinge + c.rake * (z - 0.024)
				local jawMask = smooth((edge - y) / 0.039) * smooth((y - root + 0.03) / 0.035)
				local chinMask = smooth((-0.143 - y) / 0.030) * smooth((-z - 0.121) / 0.044) * center
				local tuft = bell((y + 0.155) / 0.012) * bell(a / 0.016)
				if t.pilot267 then
					-- The goatee follows the pad of the chin and narrows
					-- again as it rounds the underside towards the throat.
					local h = (y + 0.184 + 0.0016 * patch) / 0.042
					local w = (p.X - 0.0017 * patch) / (0.042 + 0.003 * math.clamp(h, -1, 1))
					chinMask = (1 - smooth((w * w + h * h - 0.13) / 1.17)) * smooth((-z - 0.124) / 0.04)
					tuft *= 0.63
				end
				local density = if t.fuzz == 4 or t.tuft
					then math.max(chinMask, tuft * 0.45)
					else math.max(jawMask, chinMask, tuft * 0.64)
				density *= (1 - smooth((z + 0.020) / 0.036)) * (1 - smooth((y + 0.025) / 0.035))
				local fibre = 0.89 + 0.055 * patch + 0.055 * sin(3771 * p.X + 315 * y + 774 * z)
				local strength = t.shadow or (if t.fuzz == 2 then 0.20 elseif t.fuzz == 4 then 0.62 else 0.68)
				local tone = point.shade
				point.shade = (if type(tone) == "number" then Color3.new(tone, tone, tone) else tone):Lerp(
					t.whisker,
					strength * density * fibre
				)
				local pile = density * (if t.fuzz == 2 then 0 else 0.0045)
				jawZ -= pile * smooth((-z - 0.024) / 0.098)
				jawX += pile * smooth(a / 0.11)
				if pins and density > 0.24 and y > -0.218 and (y < -0.159 or a > 0.075) then
					table.insert(pins, { point, density, patch, g.points[index - #row] })
				end
			end
			point.p = lengthen(v(math.sign(p.X) * jawX, y, jawZ), c.stretch)
		end
	end
end
-- The first strip of a taper has zero geometric thickness. Keep both
-- resolutions on the same anatomical meridian, before head warping.
local function hairline(t, a, y, tone)
	if not t.hairRoots or y < -0.216 then
		return tone
	end
	local line, width = t.hairRoots(a)
	local u = (y - line) / math.max(width, 0.016)
	if u <= 0 then
		return tone
	end
	-- The fringe starts near two thirds of the fade. Build most of its
	-- pigment into the skin by then, including on the broadcast head.
	-- Keep the first clipped hairs translucent in colour along the neck.
	local fit = t.fitHair or t.trim
	local seed = (fit and fit.phase) or t.skinPhase or 0
	local density = if fit and fit.tune then fit.tune.density or 0 else 0
	local s, c = sin(a), cos(a)
	local cloud = math.noise(6 * s + seed, 6 * c, seed * 0.74)
	local drift = math.noise(10 * s + seed, 10 * c, y * 21 + seed)
	local brow = smooth((c - 0.32) / 0.39)
	local shade = smooth((u - 0.052 * (1 - brow)) / (0.84 + 0.029 * (1 - brow)))
	local cover = shade + shade * (1 - shade) * (0.37 * cloud + 0.19 * drift + 0.54 * density)
	local root = t.rootStrength * (1 + 0.034 * drift + 0.06 * math.min(0, density))
	return tone:Lerp(t.rootTone, math.clamp(cover * root, 0, 1))
end

-- Preserve the actual triangles for follicle placement. Only the near
-- hair builder needs this short-lived map of the shaped jaw and crown.
local function saveScalpRow(shell, g, row, y, f)
	if shell and y >= -0.196 and y <= 0.39 then
		local contour = table.create(#row)
		contour[0] = y
		for i, index in row do
			contour[i] = g.points[index].p / f
		end
		table.insert(shell, contour)
	end
end

local function mandible(g, t, f, distant)
	local warp = g.warp
	g.warp = nil
	local pivot = -require(script.Parent.AthletePose).HeadOffset.Position
	g:axis("BaseCou", pivot)
	if not distant then
		g:axis("BaseCouFlex", pivot)
	end
	local rows = {}
	local function sew(row, last)
		if last then
			g:sew(last, row, if distant then nil else "skin")
		else
			g:cap(row, false)
		end
	end
	local function join(row)
		table.insert(rows, row)
	end
	local profile = t.contour
	local n = if distant then 18 else 52
	local function lower(i, a)
		local r = throat[i]
		local s, c = sin(a), cos(a)
		local front = math.max(c, 0)
		local jaw = smooth((i - 6) / 5)
		local rear = math.max(-c, 0)
		local side = abs(s)
		local tendon = 0.0018 * bell((side - (0.29 + (i - 3) * 0.10)) / 0.17) * front * (1 - jaw)
		local width = r[4] * (1 + (profile.neck - 1) * (1 - jaw)) + profile.gonion * jaw
		local x = (width + tendon - 0.002 * bell((i - 8.6) / 2.7)) * s
		local sidePlane = smooth((side - 0.35) / 0.60) * smooth((c + 0.48) / 0.58)
		x += s * sidePlane * profile.masseter * bell((i - 11.6) / 2.85)
		local level = smooth((i - 3) / 6)
		local y = r[3]
			+ profile.corner * jaw
			+ sidePlane * 0.004 * bell((i - 9.5) / 3)
			+ 0.59 * profile.liftJaw * level
		local pad = smooth((i - 5) / 4)
		local tipY = r[1]
			+ profile.padY * pad
			- 0.010 * pad
			+ profile.liftJaw * level * (1 - 0.70 * smooth((i - 10) / 3))
		local tipZ = r[2] + profile.padZ * pad - profile.tipRound * bell((i - 12.45) / 1.58)
		-- The sagittal curve is hand drawn between the throat and the
		-- chin. Carry it around the front, tapering to zero under the ear.
		-- Offset the neck rings before fairing so all skin normals follow.
		local arc = profile.submental[i - 4]
		if arc then
			tipY += arc[1] * 0.001
			tipZ += arc[2] * 0.001
		end
		if c > 0 then
			local sweep = c ^ (1.12 + (profile.sweep - 1.12) * pad)
			sweep += 0.055 * bell((i - 9) / 2.8) * front * side * side * pad
			y += (tipY - y) * sweep
		else
			y += (r[6] - y) * rear ^ 1.2
		end
		local z = r[5] + (tipZ - r[5]) * front ^ (1 - profile.flat * pad) + (r[7] - r[5]) * rear - tendon
		z += 0.012 * side ^ 1.4 * front * pad
		local shade = r[9] + (1 - r[9]) * 0.5 * rear - 0.028 * side ^ 4
		if t.pilot267 then
			-- The sternocleidomastoid approaches the mastoid behind the
			-- mandibular angle. Its two lower heads separate above the collar.
			local h = smooth((i - 1) / 10)
			local band = math.acos(c) - (0.32 + 1.38 * h + s * 0.024)
			local scm = bell(band / 0.218) + 0.48 * bell((band - 0.34 * (1 - h)) / 0.28)
			local base = smooth((i - 1) / 2) * (1 - smooth((i - 9) / 4))
			local larynx = bell((i - 4.65) / 1.13) * bell(side / 0.247) * front
			local nape = bell((side - 0.39) / 0.28) * rear * bell((i - 7) / 3.9)
			local reliefNeck = base * (0.0086 * scm + 0.006 * larynx + 0.004 * nape)
			x += reliefNeck * s
			z -= reliefNeck * c
			shade -= 0.025 * base * bell((band + 0.273) / 0.19)
		end
		local w = r[8] * (1 - smooth((i - 4) / 5) * front ^ 2)
		return v(x, y, z), shade, "BaseCou", w
	end
	for i in throat do
		if distant and i % 2 == 0 then
			continue
		end
		join(g:ring(n, function(a)
			return lower(i, a - 0.61 * sin(a))
		end))
	end
	-- Retain the exact mouth surface for the animated lip margins while
	-- letting the ramus and the occiput continue above and behind them.
	local upperSeam, lowerSeam = {}, {}
	local levels = (
		if distant
			then { -0.24, -0.16, -0.109, -0.061, -0.024, 0.028 }
			else {
				-0.315,
				-0.294,
				-0.273,
				-0.255,
				-0.242,
				-0.229,
				-0.212,
				-0.196,
				-0.177,
				-0.16,
				-0.15,
				-0.139,
				-0.128,
				-0.115,
				-0.095,
				-0.081,
				-0.064,
				-0.048,
				-0.033,
				-0.017,
				0,
				0.017,
				0.036,
			}
	)
	if t.pilot267 and not distant then
		-- Closely sample the nostril rim, eyelid transition and brow only
		-- on the portrait mesh. The follicle meridians stay in register.
		for _, y in { -0.145, -0.134, -0.105, -0.056, -0.025, -0.009, 0.008 } do
			table.insert(levels, y)
		end
		table.sort(levels)
	end
	if t.pilot267 and not distant then
		-- The nape lies higher than the chin in object space. Its UVs
		-- must still progress monotonically from the collar to the crown.
		g.latitudes = {}
		for i = 1, #throat do
			table.insert(g.latitudes, -0.60 + 0.265 * (i - 1) / (#throat - 1))
		end
		for _, y in levels do
			table.insert(g.latitudes, y)
		end
	end
	for _, y in levels do
		join(g:ring(n, function(a)
			a -= 0.61 * sin(a)
			local p = G.skull(t, y, a)
			local raw = warp(p * f, true)
			local cheek = upperSeam[a]
			local edge = lowerSeam[a]
			if not cheek then
				cheek = warp(G.skull(t, 0.055, a) * f, true)
				edge = lower(#throat, a)
				upperSeam[a], lowerSeam[a] = cheek, edge
			end
			local u = (y + 0.335) / 0.390
			local mix = smooth((cos(a) - 0.34) / 0.44) * (0.63 + 0.37 * smooth((y + 0.315) / 0.055))
			-- Match the skull tangents rather than averaging coincident
			-- surfaces at the base of the ear (visible as a horizontal ridge).
			local h = u * u * (3 - 2 * u)
			local q = edge:Lerp(cheek, h)
			local d = cheek - edge
			local lead = v(d.X * 1.35, d.Y, d.Z * 0.85)
			local trail = v(0, d.Y, d.Z * 0.21)
			q += (lead * (1 - u) - trail * u) * (u * (1 - u))
			local tone = skin(t, p)
			if distant and t.sections and p.Z < -0.15 then
				local shadow = bell((abs(p.X) - t.eye) / 0.064) * bell((p.Y - t.y) / 0.036)
				local mouth = bell(p.X / (0.38 * t.mouth)) * bell((p.Y - t.lip) / 0.035)
				tone = tone:Lerp(Color3.new(), 0.40 * shadow + 0.25 * mouth)
			end
			local blend = mix + (1 - mix) * smooth((y + 0.03) / 0.085)
			local pt = q:Lerp(raw, blend)
			pt += v(
				0,
				0,
				-0.013
					* bell((abs(pt.X) - 0.093) / 0.045)
					* bell((y + 0.302) / 0.051)
					* smooth((cos(a) - 0.17) / 0.50)
			)
			local rim = smooth((abs(sin(a)) - 0.38) / 0.51)
				* smooth((y + 0.34) / 0.17)
				* (1 - smooth((y + 0.12) / 0.18))
			local accent = if t.pilot267 then 0.42 else 1
			pt += v((0.005 + profile.masseter * 0.54) * sin(a) * rim, 0, -0.006 * rim * math.max(cos(a), 0)) * accent
			return pt, hairline(t, a, y, Color3.new(0.94, 0.93, 0.93):Lerp(tone, blend))
		end))
	end
	fair(g, rows, n, distant)
	planes(g, rows, profile, t)
	if not distant and t.scalpShell then
		for i, y in levels do
			saveScalpRow(t.scalpShell, g, rows[#throat + i], y, f)
		end
	end
	for i, row in rows do
		sew(row, rows[i - 1])
	end
	g.warp = warp
	return rows[#rows]
end

-- The strips around the nose and the orbit have unequal widths. Estimate
-- tangents along the two anatomical directions, weighting the shorter
-- segment more heavily, to remove the diagonal bias of the triangle fan.
local function facialNormals(points, last, n)
	local function tangent(a, b)
		local l, r = a.Magnitude, b.Magnitude
		return a * (r / l) + b * (l / r)
	end
	for i = n + 1, last - n do
		local point = points[i]
		local p = point.p
		if p.Z > -0.07 or p.Y < -0.22 or p.Y > 0.125 then
			continue
		end
		local left = if i % n == 1 then i + n - 1 else i - 1
		local right = if i % n == 0 then i - n + 1 else i + 1
		local across = tangent(p - points[left].p, points[right].p - p)
		local rise = tangent(p - points[i - n].p, points[i + n].p - p)
		local normal = rise:Cross(across)
		local weight = smooth((-p.Z - 0.07) / 0.054) * smooth((p.Y + 0.22) / 0.046)
		weight *= 1 - smooth((p.Y - 0.06) / 0.065)
		if normal.Magnitude > 0.0000001 then
			point.normal = point.normal.Unit:Lerp(normal.Unit, 0.78 * weight)
		end
	end
end

function G.build(g, t, f, distant)
	G.custom(g, t, f)
	-- Continue the chart in depth along the jaw. A flat projection
	-- stretched a single column of stubble over the entire sideburn.
	g.project = function(p, chart)
		local q = p / f - (t.offset or Vector3.zero)
		if chart == "pinna" then
			-- A missing UV samples the dark hair corner of the head atlas.
			-- Reserve a patch of uninterrupted cheek, well below the hairline.
			local x = math.clamp(q.Z * 0.21, -0.024, 0.024)
			local y = math.clamp((q.Y + 0.066) * 0.27, -0.035, 0.035)
			return Vector2.new(if t.contour and not t.bare then 0.29 + x else 0.71 + x, 0.627 - y)
		end
		if t.contour and not t.bare then
			local uv = G.fadeUV(q)
			if q.Y < -0.28 then
				return Vector2.new(uv.X, 0.826 + 0.166 * (1 - math.exp((q.Y + 0.28) * 5)))
			end
			return uv
		end
		if t.contour and q.Y < -0.30 then
			-- Keep the shirt opening and the entire throat inside the chart.
			-- Avoid extruding the texture's last row over the neck.
			local n = smooth((-q.Y - 0.30) * 5)
			local u = 0.5 + 0.83 * q.X
			local uv = math.clamp(0.50 + q.X / 0.8, 0.01, 0.99)
			return Vector2.new(uv + (u - uv) * n, 0.849 + 0.142 * (1 - math.exp((q.Y + 0.30) * 4)))
		end
		local side = smooth((q.Z + 0.29) * 4.3)
		local arc = math.abs(q.X) + side * math.max(0, q.Z + 0.20) * 0.54
		if q.Z > 0.08 then
			arc = 0.45
		end
		return Vector2.new(
			math.clamp(0.5 + math.sign(q.X) * arc / 0.80, 0.004, 0.996),
			math.clamp(0.5 - (if q.Z > 0.08 then math.max(q.Y, -0.05) else q.Y) / 0.86, 0.003, 0.997)
		)
	end
	if not distant and t.hairRoots then
		t.scalpShell = {}
	end
	local last = if t.contour then mandible(g, t, f, distant) else nil
	for _, y in (if distant then cropped else heights) do
		if t.contour and y < 0.055 then
			continue
		end
		if g.latitudes then
			table.insert(g.latitudes, y)
		end
		local ring = g:ring(if distant then 18 else 52, function(a)
			a -= 0.61 * sin(a)
			local p = G.skull(t, y, a)
			local c = hairline(t, a, y, skin(t, p))
			if distant and p.Z < -0.15 then
				local shadow = bell((abs(p.X) - t.eye) / 0.064) * bell((p.Y - t.y) / 0.036)
				local mouth = bell(p.X / 0.082) * bell((p.Y - t.lip) / 0.035)
				c = c:Lerp(Color3.new(), 0.44 * shadow + 0.28 * mouth)
			end
			return p * f, c
		end)
		if not distant then
			saveScalpRow(t.scalpShell, g, ring, y, f)
		end
		if last then
			g:sew(last, ring, if distant then nil else "skin")
		else
			g:cap(ring, false)
		end
		last = ring
	end
	if t.pilot267 and not distant then
		facialNormals(g.points, #g.points, #last)
		-- Start the fan at the wider posterior intervals. Around the
		-- forehead the densest triangles fall below the mesh area cutoff.
		local ordered = table.create(#last)
		for i = 1, #last do
			ordered[i] = last[(i - 1 + #last / 2) % #last + 1]
		end
		last = ordered
	end
	g:cap(last, true)
	-- The ear frame already includes the final warp. Applying it again
	-- separates the lobe from the jaw on narrow or asymmetric heads.
	local warp = g.warp
	g.warp = nil
	g.earStart = #g.points + 1
	for _, s in { -1, 1 } do
		pinna(g, s, t, f, distant, warp)
	end
	g.earStride = (#g.points + 1 - g.earStart) / 2
	g.warp = warp
end

-- Curved ribbons are sampled on the same anatomical surface as the head.
-- Their order is always inside -> outside and bottom -> top.
local function grid(g, n, rows, fn)
	local prev
	for k, row in rows do
		local strip = {}
		for j = 0, n do
			local p, shade, axis, w = fn(j / n, row, k)
			local id = g:point(p, shade, axis, w)
			strip[j + 1] = id
			if prev and j > 0 then
				g:face(prev[j], strip[j], prev[j + 1])
				g:face(prev[j + 1], strip[j], id)
			end
		end
		prev = strip
	end
end

local function eye(t, s, u)
	local x = s * t.eye + u * t.span * (if t.contour then 0.455 else 0.534)
	local side = s * u
	local y = t.y + side * (0.003 + (t.tilt or 0)) + 0.0012 * (1 - u * u) * (1 - 1.16 * side)
	-- The medial corner follows the bridge, the outer corner recedes into
	-- the temple. Keep the eyelid and the whites on the same curved surface.
	if t.contour then
		y += t.contour.eyeCurve * (1 - u * u) - 0.001 * bell((side + 0.88) / 0.17) + 0.0026 * side ^ 2
	end
	local center = G.front(t, s * t.eye, t.y) - (if t.contour then 0.010 else 0.013)
	local z = center + 0.011 * u * u + 0.006 * side
	if t.contour then
		z = math.min(z, G.front(t, x, y) - 0.0055)
	end
	z += (G.front(t, x, y) - 0.004 - z) * u ^ 4
	return x, y, z
end
-- The openings of the lids and lips are shared by the skin and the
-- moving interior. Keep the medial canthus lower and the commissures fixed.
local function aperture(u, side)
	return math.min(1, math.max(0, 1 - u * u) ^ 0.68 * (1 - 0.125 * side * u))
end
local function lipHeight(t, u, upper)
	local n = t.nasolabial
	local x = abs(u)
	local weight = math.max(0, 1 - u * u)
	if t.pilot267 then
		local shoulder = smooth((x - 0.43) / 0.57)
		if upper then
			local bow = 0.0035 * bell((x - 0.245 - 0.018 * u) / 0.17) - 0.0014 * bell((u - 0.025) / 0.15)
			return (n.upper * 1.22 + bow) * weight ^ 0.58 * (1 - 0.31 * shoulder)
		end
		return n.lower * 1.15 * weight ^ 0.72 * (1 - 0.40 * shoulder + 0.03 * u)
	end
	if upper then
		local bow = n.bow * (bell((x - 0.245) / 0.165) - 0.49 * bell(x / 0.147))
		return (n.upper + bow) * weight ^ 0.86 * (1 - 0.13 * smooth((x - 0.38) / 0.58))
	end
	return n.lower * weight ^ 0.96 * (1 - 0.24 * x * x)
end
local function lips(t, u)
	if t.contour then
		local x = u * t.mouth * (0.50 + (t.contour.cornerWidth or 0))
		local corner = smooth((abs(u) - 0.50) / 0.50)
		if t.pilot267 then
			-- The medial tubercle sits just below the paired peaks. The
			-- rounded lateral pads narrow independently at the commissure.
			local line = t.lip
				+ 0.0019 * bell((abs(u) - 0.36) / 0.32)
				- 0.0015 * bell((u - 0.015) / 0.21)
				- 0.0025 * corner
				+ 0.0019 * u
				+ 0.0014 * smooth((abs(u) - 0.86) / 0.14)
			local pad = math.max(0, 1 - u * u) ^ 0.57 * (1 - 0.18 * corner)
			return x, line, G.front(t, x, line) - 0.0013 - 0.0033 * pad, corner, pad
		end
		local line = t.lip
			+ t.contour.lipArch * (0.0016 * bell((abs(u) - 0.31) / 0.24) - 0.0022 * bell(u / 0.21))
			+ 0.0016 * u ^ 2
			+ 0.0008 * u
			+ corner * t.contour.lipTilt
		local body = math.max(0, 1 - u * u) ^ 0.70 * (1 - 0.24 * corner)
		if t.nasolabial then
			-- A shallow central dip, short flat shoulders and a slight
			-- downturn toward each closed corner of the mouth.
			line += 0.0026 * bell(u / 0.32) + 0.0004 * body - 0.0043 * corner - 0.0007 * u
			return x, line, G.front(t, x, line) - 0.0031 - t.nasolabial.roll * body, corner, body
		end
		return x,
			line,
			G.front(t, x, line) - 0.0038 - (0.00195 + t.contour.projectionLip * 0.155) * body,
			corner,
			body
	end
	local x = u * t.mouth * 0.532
	local y = t.lip
		- 0.0024 * bell(u / 0.21)
		+ 0.0018 * bell((abs(u) - 0.30) / 0.28)
		+ 0.0007 * u
		- 0.0040 * u * u
		+ 0.0048 * u ^ 6
	local z = G.front(t, x, y) - 0.004 - 0.012 * (1 - u * u)
	local corner = math.clamp((abs(u) - 0.43) / 0.57, 0, 1)
	return x, y, z, corner, math.max(0, 1 - u * u) ^ 0.85
end
local function mouthWeight(corner, full, opening, u)
	-- Each vertex has one moving bone. Fade to the skull through a neutral
	-- strip where the lower lip meets the corner, including the oral cavity.
	if u then
		local d = abs(u)
		if d >= 0.775 then
			return "Sourire", 0.50 * smooth((d - 0.775) / 0.225)
		end
		return "Levre", 0.58 * opening * math.max(0, 1 - (d / 0.775) ^ 2) ^ 1.55
	end
	if corner > 0.42 then
		return "Sourire", corner
	end
	return "Levre", full * opening * (1 - corner)
end

-- This arc is shared by the white, both lids and the lash roots. Express
-- its height in units of blink travel (FootballerFace.step), so the lids
-- close onto one curve even at the tear duct and lateral canthus.
local function palpebralArc(t, s, u)
	local side = s * u
	local x = s * t.eye + u * t.span * 0.446
	local tear = bell((side + 0.835) / 0.178)
	local y = t.y
		+ 0.0011
		+ 0.0015 * side
		+ 0.00054 * s
		- 0.0028 * tear
		- 0.0027 * bell((side - 0.88) / 0.38)
		- 0.0011 * bell((side - 0.21) / 0.43)
	local width = math.max(0, 1 - u * u)
	local top = 0.752 * width ^ 1.03 * (1 - 0.22 * side - s * 0.022 - 0.19 * tear)
	local bottom = 0.779 * width ^ 0.96 * (1 + 0.22 * side + 0.014 * s)
	-- The corneal pole is slightly nasal to the centre of the opening.
	local pole = G.front(t, s * t.eye, t.y) - 0.0071
	local z = pole + 0.013 * u * u + 0.009 * side
	local rim = G.front(t, x, y) - 0.0038
	z = math.min(z, rim) + math.max(0, rim - z) * u ^ 6
	return x, y, z, top, bottom
end

-- Bone travel is measured after the portrait's vertical stretch. Measure
-- that same distance on the finished head so the blink does not leave a
-- sliver of sclera between the margins. Only the skin overlaps the seam.
local function blinkWeight(g, t, f, x, y, dy, upper, overlap)
	local origin = g.warp(v(x, y, 0) * f).Y
	local edge = g.warp(v(x, y + dy, 0) * f).Y
	local travel = f * t.open * (if upper then 0.0195 else 0.0135)
	return math.min(1, abs(edge - origin) / travel + overlap)
end

-- Capture the edge slope on the same anatomical chart as the cheek.
-- Taking differences after the vertical stretch put the sample below
-- the moving margin and formed a bright outline at grazing angles.
local function marginGrid(g, t, f, n, rows, upper, falloff, pointAt)
	local columns = n + 1
	local start = #g.points
	local guides = table.create(columns)
	grid(g, n, rows, function(a, r)
		local u, w = 2 * a - 1, if upper then r else 1 - r
		local p, tone, bone, weight = pointAt(u, w)
		if w == 1 then
			local x, y = p.X, p.Y
			local dx = G.front(t, x + 0.002, y) - G.front(t, x - 0.002, y)
			local dy = G.front(t, x, y + 0.002) - G.front(t, x, y - 0.002)
			table.insert(guides, v(dx, dy, -0.004).Unit)
		end
		local mix = math.max(smooth((w - falloff) / (0.87 - falloff)), smooth((abs(u) - 0.76) / 0.24))
		if mix > 0 then
			tone = tone:Lerp(G.pigment(t, p.X, p.Y), mix)
		end
		return p * f, tone, bone, weight
	end)
	for col = 1, columns do
		local u = 2 * (col - 1) / n - 1
		for row, r in rows do
			local point = g.points[start + col + (row - 1) * columns]
			local w = if upper then r else 1 - r
			if g.lipBorders then
				-- At each corner the lip margin turns into the mouth.
				-- Keep the rows apart in UV space as the height reaches zero.
				g.lipBorders[point.p] = (if upper then w else -w) * 0.0058 * u ^ 8
			end
			local amount = math.max(smooth((w - 0.033) / (0.27 + 0.93 * falloff)), u ^ 6)
			if point.normal.Magnitude > 0.00001 then
				point.normal = point.normal.Unit:Lerp(guides[col], amount)
			end
		end
	end
end

local function portraitLids(g, t, f, s)
	local rows = { 0, 0.045, 0.135, 0.266, 0.42, 0.55, 0.70, 0.85, 1 }
	local arc = {}
	for _, k in { -1, 1 } do
		local upper = k == 1
		local closure = {}
		marginGrid(g, t, f, 26, rows, upper, if upper then 0.45 else 0.12, function(u, w)
			arc[u] = arc[u] or { palpebralArc(t, s, u) }
			local x, y, z, top, bottom = table.unpack(arc[u])
			local weight = if upper then top else bottom
			local span = (if upper then 0.0195 else 0.0135) * t.open * weight
			local pad = 1 - u * u
			closure[u] = closure[u] or blinkWeight(g, t, f, x, y, k * span, upper, 0.035 * pad)
			local side = s * u
			x += (if upper then 0.012 else 0.008) * w * u
			local thickness = if upper then 0.009 + 0.022 * pad else 0.0038 + 0.0143 * pad
			y += k * (span + w * thickness)
			local skinZ = G.front(t, x, y)
			local fold = if upper then bell((w - 0.421 - 0.063 * side) / 0.108) else 0
			local roll = bell((w - 0.147) / 0.188)
			local depth = z - 0.0024 - 0.0061 * pad + pad * (0.0029 * fold - 0.0014 * roll)
			local eased = smooth((w - 0.18) / 0.77)
			local blend = eased + (1 - eased) * u ^ 4
			depth += (skinZ - 0.0014 - depth) * blend + 0.0062 * w ^ 4
			local rim = if upper then 0.343 else 0.14
			local c = 0.742 + pad * (0.065 * roll - 0.183 * fold - rim * bell(w / 0.088))
			local wet = if upper then 0 else bell((w - 0.055) / 0.052) * pad * (0.58 + 0.24 * sin(11 * u + s))
			local shade = Color3.new(0.965 * c, c, 0.99 * c):Lerp(Color3.new(0.98, 0.96, 0.96), wet)
			if not upper then
				local trough = bell((w - 0.50) / 0.29) * pad ^ 0.46
				shade = shade:Lerp(Color3.new(0.555, 0.536, 0.544), 0.62 * trough)
			end
			return v(x, y, depth), shade, if upper then "Haut" else "Bas", closure[u] * (1 - smooth(w))
		end)
	end
end

local function portraitLips(g, t, f)
	g.lipBorders = {}
	local rows = { 0, 0.059, 0.131, 0.257, 0.398, 0.505, 0.653, 0.774, 0.902, 1 }
	local contour = {}
	for _, s in { -1, 1 } do
		local upper = s == 1
		marginGrid(g, t, f, 52, rows, upper, if upper then 0.53 else 0.59, function(u, w)
			contour[u] = contour[u] or { lips(t, u) }
			local x, y, z, corner, pad = table.unpack(contour[u])
			local bone, weight = mouthWeight(corner, pad, if upper then 0 else 1, u)
			local middle = bell((u - 0.012) / 0.24)
			local lobes = bell((abs(u) - 0.32) / 0.265)
			local height = lipHeight(t, u, upper)
			y += s * (0.00048 * pad + height * w)
			local volume = if upper then 0.0036 + 0.0018 * middle else 0.0059 + 0.0018 * lobes
			-- Short vertical furrows radiate across each pad. Their ends
			-- soften before the border where the skin takes over.
			local q = u * (1 - w * 0.048) + 0.006 * sin(5.3 * w + u * 6)
			local grain = math.noise(18.9 * q, 0.72 * w, s + 0.2)
			local furrow = math.max(0, grain + 0.24 * sin(71 * q + 1.63 * sin(15 * q))) * bell((w - 0.35) / 0.31)
			local depth = z + (G.front(t, x, y) - z) * smooth(w) + 0.0016 * w ^ 5
			depth -= sin(math.pi * w) * pad * (volume - 0.00125 * furrow)
			local tone = if upper then Color3.new(0.683, 0.613, 0.746) else Color3.new(0.974, 0.913, 0.997)
			local pigment = tone:Lerp(
				Color3.new(0.42, 0.317, 0.36),
				math.clamp(0.46 * bell(w / 0.146) + 0.105 * corner + 0.235 * furrow - 0.038 * lobes, 0, 1)
			)
			return v(x, y, depth), pigment, bone, weight * (1 - 0.84 * smooth(w))
		end)
	end
end

function G.relief(g, t, f)
	G.custom(g, t, f)
	for _, bone in { "Haut", "Bas", "Levre", "Sourire" } do
		g:axis(bone, Vector3.zero)
	end
	if t.pilot267 then
		portraitLids(g, t, f, -1)
		portraitLids(g, t, f, 1)
		portraitLips(g, t, f)
		return
	end
	for _, s in { -1, 1 } do
		for _, k in { -1, 1 } do
			grid(g, 14, { 0, 0.1, 0.36, 0.66, 1 }, function(a, r)
				local u = a * 2 - 1
				local x, y, z = eye(t, s, u)
				local bellows = aperture(u, s)
				local w = if k == 1 then r else 1 - r
				y += k * bellows * ((if k == 1 then 0.0185 else 0.0125) * (t.open or 1) + w * 0.030)
				x += (if t.contour then 0.010 else 0.013) * w * u
				local crease = if k == 1 then 0.0035 + 0.0024 * (t.fold or 0) else 0
				local depth = z - 0.0065 - 0.002 * bellows + crease * bell((w - 0.66) / 0.19) * bellows
				local outer = G.front(t, x, y) + 0.004
				local c = if w < 0.02
					then (if k == 1 then 0.26 else 0.67)
					elseif w < 0.2 then 0.72
					elseif w < 0.56 then 0.93
					elseif k == 1 then 0.53 - 0.09 * (t.fold or 0)
					else 0.76
				if t.contour then
					c = 0.951 + (c - 0.951) * (if k == 1 then 0.78 else 0.30) * (1 - 0.77 * w * abs(u) ^ 4)
					if k == -1 then
						-- Blend the lower lid into the cheek instead of a
						-- projecting crescent that casts a second eye bag.
						depth += 0.006 * smooth(w * 1.83)
						outer += 0.002
					end
					depth += 0.007 * abs(u) ^ 3
				end
				return v(x, y, depth + (outer - depth) * w ^ 1.22) * f,
					Color3.new(c, c * 0.966, c * 0.954),
					if k == 1 then "Haut" else "Bas",
					bellows * (1 - w)
			end)
		end
	end
	for _, s in { -1, 1 } do
		grid(
			g,
			if t.contour then 30 else 18,
			if t.contour then { 0, 0.074, 0.21, 0.38, 0.55, 0.72, 0.83, 0.94, 1 } else { 0, 0.13, 0.37, 0.65, 1 },
			function(a, r)
				local u = 2 * a - 1
				local x, y, z, corner, full = lips(t, u)
				local w = if s == 1 then r else 1 - r
				local bone, weight =
					mouthWeight(corner, full, if s < 0 then 1 else 0, if t.contour then u else nil)
				if t.nasolabial then
					local upper = s == 1
					local height = lipHeight(t, u, upper)
					local arc = 0.00039 * full + w * height
					y += s * arc
					local middle = bell(u / 0.235)
					local paired = bell((abs(u) - 0.28) / 0.225)
					local lobe = if upper then 0.0028 + 0.0013 * middle else 0.0038 + 0.0012 * paired
					local undulation = 0.6 * sin(27 * u + w) + 0.4 * sin(41 * u - 1.7 * w)
					local bulge = sin(math.pi * w) * full * (lobe + 0.00028 * undulation)
					local margin = 0.0031 + t.nasolabial.roll * full
					local depth = G.front(t, x, y) - margin * (1 - smooth((w - 0.19) / 0.81)) - bulge
					-- The outer edge rolls back under the skin. Fade the
					-- lip pigment there instead of outlining the silhouette.
					depth += 0.0015 * w ^ 5
					local tone = if upper then Color3.new(0.72, 0.642, 0.727) else Color3.new(0.973, 0.839, 0.968)
					local shade = tone:Lerp(
						Color3.new(0.47, 0.358, 0.39),
						math.clamp(0.28 * bell(w / 0.13) + 0.09 * corner + 0.038 * undulation, 0, 1)
					)
					local feather = math.max(smooth((w - 0.42) / 0.51), 0.74 * corner)
					shade = shade:Lerp(Color3.new(0.907, 0.872, 0.891), feather)
					return v(x, y, depth) * f, shade, bone, weight * (1 - 0.68 * smooth(w))
				end
				if t.contour then
					local peak = bell((abs(u) - 0.25) / 0.188)
					local bow = if s == 1
						then 0.0162 * t.contour.upperLip + t.contour.lipArch * (0.0031 * peak - 0.0015 * bell(
							u / 0.185
						)) + (t.bow or 0) * peak
						else (0.0207 - 0.0053 * u * u) * (t.contour.lowerLip or 1)
					local arc = 0.00048 + bow * w * (0.6 + 0.40 * t.full)
					y += s * arc * full
					local skinZ = G.front(t, x, y)
					local broad = (if s == 1 then 0.0021 else 0.0030) * full
					local curl = sin(math.pi * w) * broad
					local margin = 0.0038 + (0.00195 + t.contour.projectionLip * 0.155) * full
					local depth = skinZ - margin * (1 - w ^ 1.6) - curl + 0.00045 * w
					local tone = if s == 1
						then Color3.new(0.782, 0.566, 0.575)
						else Color3.new(0.946, 0.699, 0.700)
					local center = tone:Lerp(
						Color3.new(0.36, 0.20, 0.205),
						(0.38 + t.contour.darkEdge) * bell(w / 0.165) + 0.05 * corner
					)
					local shade = center:Lerp(
						Color3.new(0.948, 0.887, 0.876),
						math.max(smooth((w - 0.52) / 0.47), 0.7 * corner)
					)
					if s == 1 then
						shade = shade:Lerp(Color3.new(0.54, 0.417, 0.45), 0.58 * bell(u / 0.29) * sin(math.pi * w))
					end
					return v(x, y, depth) * f, shade, bone, weight * (1 - 0.43 * w)
				end
				local bow = if s == 1
					then 0.017 + (0.0032 + (t.bow or 0)) * bell((abs(u) - 0.225) / 0.232) - 0.0022 * bell(u / 0.14)
					else 0.023 - 0.004 * u ^ 2
				y += s * (0.00085 + bow * w * (t.full or 1)) * full
				local shade = if s == 1 then Color3.new(0.80, 0.63, 0.66) else Color3.new(0.99, 0.82, 0.84)
				shade = shade:Lerp(Color3.new(0.36, 0.22, 0.22), 0.41 * (1 - w) ^ 6 + 0.13 * corner)
				if w > 0.45 then
					shade = shade:Lerp(Color3.new(0.98, 0.92, 0.89), w ^ 3)
				end
				local depth = z
					+ (G.front(t, x, y) + 0.004 - z) * w ^ 1.24
					- (if s == 1 then 0.003 else 0.004) * sin(w * math.pi) * full
				return v(x, y, depth) * f, shade, bone, weight * (1 - w ^ 1.8)
			end
		)
	end
end

local eyes = {
	Color3.fromRGB(71, 46, 29),
	Color3.fromRGB(90, 64, 43),
	Color3.fromRGB(65, 78, 66),
	Color3.fromRGB(66, 86, 99),
}
-- Beard edge follows the mandible in angle space, including the sideburns.
-- Reuse the expression mesh so far views still replace exactly four layers.
local function wisp(g, root, bend, tip, half, tint, weight, joint, normal)
	local axis = joint or (if weight then "Sourire" else nil)
	local a = g:point(root - half, tint, axis, weight)
	local b = g:point(root + half, tint, axis, weight)
	local c = g:point(bend - half * 0.63, tint, axis, weight)
	local d = g:point(bend + half * 0.63, tint, axis, weight)
	local e = g:point(tip, tint, axis, weight)
	g:face(a, b, c)
	g:face(c, b, d)
	g:face(c, d, e)
	if normal then
		-- Share the direction of the underlying tuft. Isolated narrow
		-- triangles with opposing normals produced single-pixel glints.
		for i = a, e do
			g.points[i].normal = normal
		end
	end
end

-- The expression layer is white. Convert the neighbouring skin tint
-- once at the roots so the ends of the follicle beds melt into the cheek.
local function hairBase(t, x, y)
	local p = G.pigment(t, x, y)
	local c = t.complexion
	return Color3.new(c.R * p.R, c.G * p.G, c.B * p.B)
end

local function portraitBrow(g, t, f, s)
	local ink = t.whisker:Lerp(rgb(26, 22, 21), 0.53)
	local function sample(u, h)
		-- The medial hairs rise from the bridge. The lateral hairs turn
		-- almost horizontal, then point down around the orbital rim.
		local x = s * (t.eye - 0.078 + 0.154 * u)
		local tail = smooth((u - 0.56) / 0.49)
		local head = 1 - smooth(u / 0.22)
		local y = t.y
			+ 0.0441
			+ 0.35 * t.browLevel
			+ 0.0017 * s
			+ 0.0040 * sin(3.2 * u - 0.21)
			+ 0.0019 * bell((u - 0.57 - 0.06 * s) / 0.27)
			- (0.0125 + 0.0013 * s) * tail
			+ 0.0150 * h * (1 - 0.36 * head - 0.62 * tail)
		local cover = smooth(u / 0.18) * (1 - smooth((u - 0.68) / 0.33))
		local layer = cover * math.max(0, 1 - h * h)
		local depth = 0.0007 + 0.0026 * layer - 0.0019 * (1 - cover) ^ 3
		return v(x, y, G.front(t, x, y) - depth) * f, layer, x, y
	end
	grid(g, 28, { -1, -0.76, -0.41, 0.15, 0.58, 0.82, 1 }, function(a, h)
		local u = if s > 0 then a else 1 - a
		local broken = math.noise(10 * u, 1.15 * h, 0.61 * s)
		local p, layer, x, y = sample(u, h + 0.14 * broken)
		local density = (0.824 + 0.094 * broken) * layer ^ 0.79
		return p, hairBase(t, x, y):Lerp(ink, density), if u < 0.51 then "Interne" else "Arc", 0.78
	end)
	-- Stagger the short line of roots below the longer guard hairs.
	-- Interlocking directions break up the underside of the brow.
	for i = 1, 124 do
		local phase = i * 2.399 + 0.64 * s
		local wave = sin(phase)
		local u = 0.015 + (i - 0.4 + 0.34 * wave) / 137
		local turn = smooth(u / 0.48)
		local guard = i % 3 == 0 and u > 0.21
		local rootH = (if guard then 0.38 else -0.45) + 0.39 * sin(phase * 2.33)
		local run = (0.019 + 0.055 * turn) * (1 + 0.26 * wave)
		local rise = (if guard then -0.44 else 1.07 - 0.61 * turn) * (1 + 0.24 * cos(phase))
		local root = sample(u, rootH)
		local bend = sample(u + run * 0.39, rootH + 0.68 * rise + 0.05 * wave)
		local tip = sample(u + run, rootH + rise)
		local weight = 0.721 + 0.091 * wave - 0.29 * u ^ 6 - 0.21 * (1 - u) ^ 9
		local width = v(-rise, run * 10 * s, 0).Unit * f * (0.00058 + 0.00015 * wave)
		local edge = v(0, 0, (0.00124 + 0.00031 * wave) * f)
		wisp(
			g,
			root,
			bend - edge,
			tip - edge * 0.74,
			width,
			t.complexion:Lerp(ink, weight),
			0.78,
			if u < 0.51 then "Interne" else "Arc",
			v(s * (0.21 + 0.53 * u), -0.082 + 0.093 * wave, -1).Unit
		)
	end
end

local function portraitEye(g, t, f, s)
	-- The white is covered by the same upper and lower arc as the skin.
	-- Warming the medial recess locally leaves the exposed sclera neutral.
	local arc = {}
	local function column(u)
		arc[u] = arc[u] or { palpebralArc(t, s, u) }
		return table.unpack(arc[u])
	end
	grid(g, 26, { -1, -0.76, -0.42, 0, 0.42, 0.78, 1 }, function(a, h)
		local u = 2 * a - 1
		local x, y, z, top, bottom = column(u)
		local weight = if h > 0 then top else bottom
		local dy = h * weight * (if h > 0 then 0.0195 else 0.0135) * t.open
		local side = u * s
		local duct = smooth((-side - 0.63 + 0.043 * h) / 0.29)
		local caruncle = bell((side + 0.824) / 0.094) * bell((h + 0.14) / 0.54)
		local occlusion = 0.178 * math.max(h + 0.18, 0) + 0.065 * h * h + 0.197 * u * u
		local shade = math.max(0.082, 0.441 - occlusion + 0.019 * sin(9.0 * side - 2 * h))
		local warm = 0.017 * abs(u) + 0.033 * bell((side - 0.78) / 0.19)
		local sclera = Color3.new(shade + warm, 0.973 * shade, 0.956 * shade)
			:Lerp(rgb(115, 64, 56), duct * 0.92)
			:Lerp(rgb(153, 94, 77), 0.72 * caruncle)
		return v(x, y + dy, z + 6.72 * dy * dy - 0.0005 * duct - 0.0024 * caruncle) * f,
			sclera,
			if h > 0 then "Haut" else "Bas",
			blinkWeight(g, t, f, x, y, dy, h > 0, 0)
	end)
	local x, y, z = column(0)
	x -= 0.0032 * s
	y += 0.00275
	local function cornea(dx, dy)
		return v(x + dx, y + dy, z - 0.0053 + 0.188 * s * dx + 8.3 * dx * dx + 19.1 * dy * dy)
	end
	local previous
	for _, spec in
		{
			{ 0.0016, 0 },
			{ 0.0086, 0 },
			{ 0.0094, 0.53 },
			{ 0.0111, 1 },
			{ 0.0127, 0.76 },
			{ 0.0168, 0.89 },
			{ 0.0194, 0.60 },
			{ 0.0206, 0.15 },
			{ 0.0216, 0.09 },
		}
	do
		local ring = g:ring(40, function(a)
			-- The pupillary border is circular. The collarette has
			-- unequal projections and dark grooves in the radial fibres.
			local fluting = sin(13 * a + s) + 0.62 * sin(7 * a + 0.7 * s)
			local radius = spec[1] + 0.00049 * fluting * bell((spec[1] - 0.0113) / 0.0019)
			local spoke = 0.101 * fluting + 0.101 * sin(19 * a + 126 * radius + s)
			local pigment = spec[2] * (0.62 - 0.239 * sin(a) + spoke)
			local tint = rgb(11, 12, 14):Lerp(rgb(68, 42, 27), math.clamp(pigment, 0, 1))
			-- Roll the limbus under the lids as the pupil follows the gaze.
			-- The iris centre and catchlight keep the full displacement.
			local travel = 1 - 0.45 * smooth((radius - 0.003) / 0.018)
			return cornea(radius * cos(a), radius * sin(a)) * f, tint, "Regard", travel
		end)
		if previous then
			g:sew(ring, previous)
		else
			g:cap(ring, true)
		end
		previous = ring
	end
	-- Broad soft reflection of the sky above the bright corneal point.
	for _, spec in { { 0.0045, 0.0052, 0.0026, 0.00187, 0.9 }, { -0.0033, 0.0069, 0.0036, 0.0012, 0.32 } } do
		grid(g, 5, { -1, -0.53, 0, 0.53, 1 }, function(a, r)
			local u = 2 * a - 1
			local p = cornea(spec[1] + spec[3] * u * (1 - 0.53 * r * r), spec[2] + spec[4] * (r + 0.26 * u))
			local light = spec[5] * (1 - 0.72 * math.min(1, u * u + r * r))
			return (p - v(0, 0, 0.00097)) * f, Color3.new(0.95 * light, light, light), "Regard", 1
		end)
	end
	local function lash(u)
		local px, py, pz, weight = column(u)
		local pad = 1 - u * u
		local depth = pz - 0.0031 - 0.0075 * pad
		local dy = 0.0195 * t.open * weight
		return v(px, py + dy, depth), blinkWeight(g, t, f, px, py, dy, true, 0.035 * pad)
	end
	grid(g, 26, { -0.0008, 0.0018 }, function(a, h)
		local u = 2 * a - 1
		local p, weight = lash(u)
		return (p + v(0, h * weight, 0)) * f, rgb(41, 28, 24):Lerp(t.complexion, 0.66 * u ^ 4), "Haut", weight
	end)
	for i = 1, 22 do
		local wave = sin(i * 5.29 + s)
		local side = -0.67 + 1.59 * (i + 0.39 * wave) / 22
		local p, weight = lash(s * side)
		local length = 0.0051 + 0.0013 * wave + 0.0015 * side
		local out = v(s * (0.29 + 0.42 * side + 0.16 * wave), 0.13, -1) * length
		wisp(
			g,
			p * f,
			(p + out * 0.53) * f,
			(p + out + v(0, 0.0014 + 0.0004 * wave, 0)) * f,
			v(-0.00054 * f, 0, 0),
			rgb(57, 39, 32),
			weight,
			"Haut"
		)
	end
	portraitBrow(g, t, f, s)
end

local function jawFibres(g, t, f)
	if not t.whiskerRoots then
		-- An editor change may reuse the baked skull while rebuilding only
		-- its expression layer. Re-sample the identical surface in that case.
		local shell = require(script.Parent.GarmentMesh).new()
		G.custom(shell, t, f)
		mandible(shell, t, f, false)
	end
	local warp = g.warp
	g.warp = nil
	local crop = t.fuzz == 2
	local tuft = t.fuzz == 4 or t.tuft
	for i, pin in t.whiskerRoots do
		local p, density, patch = pin[1].p, pin[2], pin[3]
		local direction = math.atan2(p.X, 0.01 - p.Z)
		local edge = v(cos(direction), 0, sin(direction))
		local normal = v(edge.Z, 0, -edge.X)
		local length = if crop then 0.0039 elseif tuft then 0.016 else 0.010
		local count = if crop then 1 elseif tuft then 5 else 2
		if t.pilot267 then
			local tuftMask = bell(p.X / (0.060 * f)) * smooth((-p.Y - 0.162) / 0.045)
			length = 0.0039 + 0.0105 * tuftMask
			count = 3 + math.floor(5 * density)
		end
		for j = 1, count do
			local phase = 157.24 * i + 4.65 * j + patch
			local tilt = sin(phase * 2.3)
			local reach = length * (0.82 + 0.32 * cos(phase) + 0.15 * patch) * (0.5 + 0.5 * density)
			-- Scatter roots along each real meridian rather than aligning
			-- them on the horizontal rings of the mandible.
			local anchor = p:Lerp(pin[4].p, (j - 0.5 + 0.45 * tilt) / count)
			local root = anchor + edge * (0.0040 * sin(phase)) - normal * 0.0007
			local down = v(0, -reach, 0)
			local sway = edge * (reach * (0.41 * tilt - 0.21 * math.sign(p.X)))
			local bend = root + down * 0.43 + normal * (reach * 0.38) + sway * 0.19
			local tip = root + down + normal * (reach * (0.43 + 0.18 * patch)) + sway
			local half = edge * ((if crop then 0.00043 else 0.00073) * (1 + 0.27 * tilt))
			local amount = (0.84 + 0.09 * density + 0.06 * sin(phase)) * (if crop then 0.68 else 1)
			if t.pilot267 then
				-- Short perimeter stubble gives way to small inward-curling
				-- groups under the centre of the chin.
				local curl = edge * (reach * (0.33 * cos(phase) + 0.07 * math.sign(p.X)))
				bend += curl * 0.39 + normal * (reach * 0.14)
				tip += curl - normal * (reach * 0.11)
				half *= 0.65 + 0.13 * sin(phase * 2.45)
				amount *= 0.52 + 0.37 * density
			end
			local guide = if t.pilot267 then (normal - v(0, 0.30 + 0.08 * tilt, 0)).Unit else nil
			wisp(g, root, bend, tip, half, t.complexion:Lerp(t.whisker, amount), nil, nil, guide)
		end
	end
	g.warp = warp
end

-- The upper edge follows the base of the nasal wings. The lower edge
-- turns around the corners of the mouth independently of Cupid's bow.
local function portraitMoustache(g, t, f)
	local ink = t.whisker:Lerp(rgb(26, 22, 21), 0.27)
	local function sample(u, r)
		local a = abs(u)
		local x = u * t.mouth * 0.587 * (1 - 0.083 * r)
		local cleft = bell((u + 0.018 - 0.052 * r) / 0.133)
		local corner = smooth((a - 0.60) / 0.36)
		local arch = smooth((a - 0.085) / 0.92)
		local low = 0.0231 * (1 - arch) - 0.0078 * corner + 0.0021 * u
		local high = 0.0465
			- 0.0340 * smooth((a - 0.127) / 0.872)
			+ 0.0024 * bell((u - 0.315) / 0.19)
			- 0.0021 * cleft
			+ 0.0014 * u
		local roots = math.noise(13.2 * u, 1.73 * r, 1.248)
		local y = t.lip + low + r * (high - low) + 0.0021 * roots
		local cover = (1 - smooth((a - 0.68) / 0.32)) * (1 - 0.23 * cleft)
		local core = smooth(r / 0.31) * (1 - smooth((r - 0.64) / 0.36)) * cover
		local depth = 0.0014 + 0.0015 * core - 0.0028 * (1 - cover) ^ 4
		local p = v(x, y, G.front(t, x, y) - depth) * f
		local density = (0.782 + 0.13 * roots) * core ^ 0.69
		return p, density, 0.45 * corner * (1 - r), x, y
	end
	grid(g, 44, { 0, 0.13, 0.32, 0.56, 0.73, 0.89, 1 }, function(a, r)
		local p, density, weight, x, y = sample(a * 2 - 1, r)
		return p, hairBase(t, x, y):Lerp(ink, density), "Sourire", weight
	end)
	-- Interleave short roots with longer outward-swept fibres. An
	-- individual tip can cross the soft border of the underlying bed.
	for i = 1, 150 do
		local phase = 2.399 * i + 0.41
		local wave = sin(phase)
		local u = 1.70 * ((i - 0.46 + 0.38 * wave) / 150 - 0.5)
		local flow = math.sign(u) * smooth(abs(u) / 0.27)
		local sweep = flow * (0.049 + 0.016 * wave) + 0.008 * cos(phase * 1.77)
		local start = 0.686 + 0.211 * sin(1.47 * phase)
		local finish = math.max(0.032, start - 0.40 - 0.15 * wave)
		local root = sample(u - sweep * 0.36, start)
		local bend, _, weight = sample(u + 0.17 * sweep, 0.58 * finish + 0.42 * start)
		local tip = sample(u + sweep, finish)
		local guide = v(0.51 * u, 0.086 + 0.076 * wave, -1).Unit
		local width = f * (0.00057 + 0.00016 * wave)
		local tint = t.complexion:Lerp(ink, 0.60 + 0.093 * wave - 0.43 * u ^ 4)
		local lift = v(0, 0, f * (0.0015 + 0.00047 * wave))
		wisp(g, root, bend - lift, tip - lift * 0.73, v(width, width * flow * 0.43, 0), tint, weight, nil, guide)
	end
end

local function upperWhiskers(g, t, f)
	if t.pilot267 then
		portraitMoustache(g, t, f)
		return
	end
	local dense = t.stache == 3
	local pigment = t.whisker:Lerp(rgb(39, 27, 21), 0.08)
	local phase = t.mouth * 167 + t.chin * 24
	local opacity = t.softStache or 1
	-- The roots sit close to the nose. Each wing fans outward as it
	-- approaches the mouth. The natural cleft remains slightly sparser.
	local function sample(u, r)
		local w = abs(u)
		local x = u * t.mouth * (if dense then 0.593 else 0.555) * (1 - 0.135 * r)
		local q = math.clamp(x / (t.mouth * (0.50 + (t.contour.cornerWidth or 0))), -1, 1)
		local _, lip = lips(t, q)
		local upper = if t.nasolabial then lipHeight(t, q, true) else 0.016 * t.contour.upperLip * (1 - q * q)
		local cleft = bell((u + 0.018) / 0.11)
		local strand = cos(107 * u + 2.9 * r + sin(51 * u + phase))
		local base = lip + upper + 0.0025 - 0.004 * smooth((w - 0.75) / 0.25)
		local taper = 1 - 0.49 * w ^ 2
		local arch = (if dense then 0.033 else 0.021) * (1 - 0.095 * cleft) * taper
		local height = arch + 0.0035 * cleft
		local y = base + r * height + 0.0011 * strand + 0.0012 * sin(18 * u + phase)
		local depth = 0.0020
			+ (if dense then 0.005 else 0.003) * taper * sin(2.87 * r + 0.38)
			- 0.007 * smooth((w - 0.83) / 0.17)
			- 0.003 * r ^ 5
		local point = v(x, y, G.front(t, x, y) - depth) * f
		local edge = 1 - 0.74 * r ^ 4 - 0.27 * (1 - r) ^ 4
		local density = (if dense then 0.82 else 0.59) + 0.11 * strand + 0.045 * sin(24 * u + phase)
		local fade = (1 - smooth((w - 0.74) / 0.265)) * (1 - 0.28 * cleft)
		local ink = t.complexion:Lerp(pigment, (0.12 + 0.88 * density * edge * fade) * opacity)
		return point, ink, "Sourire", smooth((w - 0.56) / 0.34) * (1 - r) * 0.48
	end
	grid(g, 50, { 0, 0.18, 0.53, 0.82, 1 }, function(a, r)
		return sample(a * 2 - 1, r)
	end)
	local count = if dense then 62 else 38
	for i = 1, count do
		local wave = sin(7.43 * i + phase)
		local u = 1.76 * ((i - 0.50 + 0.33 * wave) / count - 0.50)
		local sweep = (0.059 + 0.024 * sin(4.6 * i)) * math.sign(u)
		local root = sample(u - sweep, 0.78 + 0.16 * wave)
		local bend, _, _, weight = sample(u, 0.47)
		local tip = sample(u + sweep, 0.12 + 0.13 * sin(5.4 * i))
		local shade = t.complexion:Lerp(pigment, opacity * ((if dense then 0.88 else 0.71) + 0.11 * wave))
		local width = f * (0.00111 + 0.00037 * wave)
		wisp(g, root, bend - v(0, 0, 0.0016), tip - v(0, 0, 0.0007), v(width, 0, 0), shade, weight)
	end
end

local function whiskers(g, t, f)
	local ink = t.whisker
	if not t.sections and (t.fuzz == 3 or t.fuzz == 4) then
		local full = t.fuzz == 3
		grid(g, 64, { 0, 0.12, 0.37, 0.64, 0.83, 0.96, 1 }, function(a, r)
			local q = (a * 2 - 1) * (if full then 1.42 else 0.43)
			local w = abs(q)
			local top = -0.321 + 0.030 * bell(w / 0.17) + 0.052 * bell((w - 0.48) / 0.25)
			if full then
				top += 0.187 * smooth((w - 0.42) / 0.93) + 0.14 * smooth((w - 1.18) / 0.25)
			end
			local edge = math.min(1, (1 - abs(a * 2 - 1)) * 10)
			-- Wrap the beard under the jaw rather than painting a band across it.
			local bottom = -0.421 + (if full then 0.104 * (w / 1.42) ^ 3.2 else 0.046 * (w / 0.43) ^ 2)
			local y = bottom + (top - bottom + 0.0025 * sin(q * 43)) * r
			local p = G.skull(t, y, q * (if full then 1 + 0.20 * (1 - r) ^ 2 else 1))
			local drape = (0.004 + 0.011 * sin(math.pi * r) + 0.0015 * cos(q * 47 + r)) * edge
			p += v(sin(q) * drape, -0.009 * sin(r * math.pi) * edge, -cos(q) * drape)
			local fiber = ink:Lerp(Color3.fromRGB(126, 100, 79), 0.09 + 0.07 * cos(q * 58 + r))
			local gradient = fiber:Lerp(t.fade, math.max(1 - edge, r ^ 2.2, 0.32 * (1 - r) ^ 8))
			return p * f, gradient:Lerp(t.complexion, 0.66 * r ^ 9)
		end)
	end
	if t.stache >= 2 and t.sections then
		upperWhiskers(g, t, f)
	elseif t.stache >= 2 then
		grid(g, 32, { 0, 0.36, 0.72, 1 }, function(a, r)
			local u = a * 2 - 1
			local x = u * t.mouth * 0.55
			local endFade = math.max(0, 1 - u * u) ^ 0.58
			local h = (if t.stache == 3 then 0.026 else 0.015) * endFade * (0.6 + 0.58 * sin(abs(u) * 3.1))
			local y = t.lip + 0.026 - 0.022 * u ^ 2 + h * r - 0.002 * bell(u / 0.18)
			local density = math.clamp(0.68 + 0.11 * cos(62 * u + r) - 0.25 * bell(u / 0.14), 0, 1) * endFade
			local edge = math.max((1 - r) ^ 4 * 0.48, r ^ 4 * 0.68)
			return v(x, y, G.front(t, x, y) - 0.004 - 0.005 * endFade * sin(r * math.pi)) * f,
				t.complexion:Lerp(ink, density * (1 - edge)),
				"Sourire",
				abs(u) ^ 3 * (1 - r) * 0.67
		end)
	end
	if t.sections and t.fuzz > 1 then
		jawFibres(g, t, f)
	end
end

function G.features(g, t, f)
	G.custom(g, t, f)
	if t.sculpt then
		whiskers(g, t, f)
	end
	for _, bone in { "Haut", "Bas", "Regard", "Arc", "Interne", "Levre", "Sourire" } do
		g:axis(bone, Vector3.zero)
	end
	local dark = Color3.fromRGB(37, 25, 24)
	local iris = t.iris or eyes[(t.variant - 1) % 4 + 1]
	local function drawEye(s)
		if t.pilot267 then
			portraitEye(g, t, f, s)
			return
		end
		grid(g, 14, { -1, -0.63, 0, 0.64, 1 }, function(a, h)
			local u = a * 2 - 1
			local x, y, z = eye(t, s, u)
			local b = aperture(u, s)
			local c = (if t.contour then 0.822 else 0.88)
				- 0.30 * abs(u) ^ 2
				- 0.37 * math.max(h, 0)
				- 0.06 * h ^ 2
			-- The upper lid and corner occlusion overlap at both ends.
			-- Limit their combined shadow before building the colour key.
			c = math.max(0, c)
			local corner = math.max(0, -s * u) ^ 6
			return v(x, y + b * h * (if h > 0 then 0.0195 else 0.0135) * (t.open or 1), z + 0.003 * h * h) * f,
				Color3.new(0.80 * c, (0.784 - 0.25 * corner) * c, (0.764 - 0.23 * corner) * c),
				if h > 0 then "Haut" else "Bas",
				math.abs(h) * b
		end)
		local x, y, z = eye(t, s, 0)
		if t.contour then
			x -= 0.0028 * s
		end
		-- Limbal ring, radial iris, pupil and a corneal catch light.
		local prev
		for _, spec in { { 0.001, 0 }, { 0.007, 0 }, { 0.008, 1 }, { 0.014, 2 }, { 0.016, 0 } } do
			local ring = g:ring(16, function(a)
				local r = (if t.sections then 1.095 else 1.055)
					* spec[1]
					* (t.irisScale or 1)
					* (if t.open then math.clamp(1.13 + 0.42 * (t.open - 1), 1.04, 1.22) else 1.08)
				local c = if spec[2] == 0
					then Color3.fromRGB(18, 19, 21)
					else iris:Lerp(Color3.fromRGB(162, 124, 80), if spec[2] == 1 then 0.16 else 0.06)
						:Lerp(dark, 0.25 + 0.27 * sin(a) + 0.078 * cos(7 * a))
				-- The pupil and limbal ring share a single convex cornea.
				-- A constant angular wave folded even the innermost rings
				-- into the sclera after skinning, especially away from origin.
				local dx, dy = r * cos(a), r * sin(a)
				local depth = if t.contour
					then -0.011 + 9 * dx * dx + 0.008 * math.min(1.45, (dy / 0.016) ^ 2)
					else -0.005 + 0.005 * sin(a) ^ 2
				return v(x + dx, y + (if t.sections then 0.0034 else 0.002) + dy, z + 0.17 * s * dx + depth) * f,
					c,
					"Regard",
					1
			end)
			if prev then
				g:sew(ring, prev)
			else
				g:cap(ring, true)
			end
			prev = ring
		end
		grid(g, 3, { -1, 0, 1 }, function(a, r)
			return v(
				x + 0.005 + 0.0056 * (a - 0.5) * (if r == 0 then 1 else 0.53),
				y + (if t.sections then 0.008 else 0.005) + 0.00245 * r,
				z - (if t.contour then 0.013 else 0.007)
			) * f,
				Color3.new(0.88, 0.9, 0.86),
				"Regard",
				1
		end)
		grid(g, 14, { -0.0009, 0.0025 }, function(a, h)
			local u = a * 2 - 1
			local px, py, pz = eye(t, s, u)
			local b = aperture(u, s)
			if t.contour then
				return v(px, py + (0.018 * t.open + h) * b, pz - 0.0065) * f,
					dark:Lerp(t.complexion, 0.22 + 0.55 * abs(u) ^ 4),
					"Haut",
					b
			end
			return v(px, py + (0.018 * (t.open or 1) + h) * b, pz - 0.010) * f, dark, "Haut", b
		end)
		grid(g, 19, { -0.5, 0, 0.5 }, function(a, h)
			local u = if s == 1 then a else 1 - a
			local px = s * (t.eye - 0.071 + 0.156 * u)
			local py = t.y
				+ (if t.sculpt then 0.045 else 0.046)
				+ (t.browLevel or 0)
				+ (0.015 + (t.arch or 0)) * sin(math.pi * u * 0.82)
				- (0.016 - (if t.contour then t.contour.tail or 0 else 0)) * u ^ 3
				+ h * (t.weight or 1) * (0.002 + (if t.sections then 0.024 elseif t.contour then 0.018 else 0.016) * (1 - u ^ 2.4)) * math.min(
					1,
					0.39 + u * 5
				)
				+ 0.00055 * cos(29 * u + s)
				+ 0.0011 * h * sin(79 * u)
			return v(px, py, G.front(t, px, py) - 0.008) * f,
				if t.browColor
					then t.browColor:Lerp(
						t.complexion or rgb(181, 122, 89),
						if t.contour
							then math.min(
								0.9,
								t.contour.browBlend
									+ (if t.sections then 0.44 else 0.64) * abs(h)
									+ 0.046 * (1 + sin(93 * u))
									+ 0.27 * (1 - u) ^ 8
									+ 0.22 * u ^ 5
							)
							else 0.52 * abs(h) + 0.073 * (1 + sin(93 * u)) + 0.37 * (1 - u) ^ 8
					)
					elseif h == 0.5 then Color3.fromRGB(98, 76, 57)
					else Color3.fromRGB(52, 37, 30),
				if u < 0.54 then "Interne" else "Arc",
				1
		end)
	end
	for _, s in { -1, 1 } do
		drawEye(s)
		if t.nasolabial then
			local n = t.nasolabial
			local complexion = t.complexion or rgb(181, 122, 89)
			local recess = complexion:Lerp(rgb(51, 27, 24), 0.72)
			grid(g, 14, { -1, -0.75, -0.47, 0, 0.46, 0.74, 1 }, function(a, h)
				local u = 2 * a - 1
				local px = s * n.nostrilX + n.nostrilRadius * u
				local q = math.sqrt(math.max(0, 1 - u * u))
				local py = n.nostrilY - (t.length or 0) + 0.0038 * s * u + 0.0058 * h * q * (1 + 0.21 * s * u)
				local well = q * q * (1 - h * h)
				local lift = 0.0031 + 0.0011 * sin(math.pi * well) - 0.004 * (1 - q)
				local shade = complexion:Lerp(recess, 0.20 + 0.80 * smooth(well / 0.86))
				return v(px, py, G.front(t, px, py) - lift) * f, shade
			end)
			continue
		end
		grid(g, 8, { -1, 0, 1 }, function(a, h)
			local u = a * 2 - 1
			local px = s * 0.037 * t.ala + 0.013 * u * (t.flare or 1)
			local py = -0.159
				- (t.length or 0)
				+ 0.004 * h * math.sqrt(math.max(0, 1 - u * u))
				+ 0.005 * s * u
				+ 0.002 * (1 - u * u)
			return v(px, py, G.front(t, px, py) - 0.003) * f,
				(t.complexion or rgb(181, 122, 89)):Lerp(rgb(44, 23, 22), 0.84 - 0.36 * abs(u) ^ 2 - 0.26 * abs(h))
		end)
	end
	-- The muted dental edge emerges as the jaw opens. At rest it tucks
	-- behind the lip instead of drawing a white line over the mouth.
	local cavity = if t.nasolabial
		then (t.complexion or rgb(181, 122, 89)):Lerp(rgb(58, 26, 34), 0.78)
		else rgb(49, 24, 28)
	grid(g, if t.contour then 30 else 18, { 0, 0.44, 0.63, 0.69, 0.88, 1 }, function(a, h)
		local u = 2 * a - 1
		local x, y, z, corner, full = lips(t, u)
		local bone, weight = mouthWeight(corner, full, 1 - h, if t.contour then u else nil)
		local shade = cavity:Lerp(rgb(107, 51, 48), 0.38 * (1 - h))
		if h > 0.65 and h < 0.92 and t.contour then
			shade = shade:Lerp(rgb(193, 170, 155), 0.19 * math.max(0, 1 - (u / 0.56) ^ 4))
		elseif h > 0.65 and h < 0.92 then
			shade = shade:Lerp(rgb(217, 200, 177), 0.60 * math.max(0, 1 - (u / 0.76) ^ 4))
		end
		if t.contour then
			-- Overlap the inside of both lip margins even at rest. The
			-- cavity shares the exact moving edge weights of the outer skin.
			return v(x, y + (h * 2 - 1) * 0.00165 * full, z + 0.0006 + 0.0012 * full * sin(h * math.pi)) * f,
				shade,
				bone,
				weight
		end
		return v(x, y + (h * 2 - 1) * 0.0012 * full, z + 0.0006 + 0.0028 * full * sin(h * math.pi)) * f,
			shade,
			bone,
			weight
	end)
end
return table.freeze(G)
