-- Each club identity has its own surface. The two mesh resolutions and
-- facial animation layers sample the same local field at construction.
local Squad = {}
local abs, clamp = math.abs, math.clamp
local fits = require(script.Parent.PortraitFit)
local function adjust(p, code)
	local function delta(i)
		local c = code:byte(10 + i)
		return ((if c >= 97 then c - 61 elseif c >= 65 then c - 55 else c - 48) - 23) / 23
	end
	local length, cheek, jaw, chin, base = delta(1), delta(2), delta(3), delta(4), delta(5)
	p.stretch = clamp(0.012 + 0.031 * length, -0.006, 0.042)
	p.sideCheek = 0.58 * (p.sideCheek or 0) + 0.014 * cheek
	p.sideJaw = 0.64 * (p.sideJaw or 0) + 0.018 * jaw
	p.sideChin = 0.62 * (p.sideChin or 0) + 0.013 * chin
	p.gonion += 0.004 * jaw + 0.004 * chin
	p.flat = clamp(p.flat + 0.077 * base, 0.115, 0.42)
	p.sweep = clamp(p.sweep + 0.15 * base - 0.055 * length, 1.18, 2.2)
	p.definition *= 0.92 + 0.16 * jaw
	p.cheekIn *= 0.56
	p.throatIn += 0.023
	p.padZ += 0.002 - 0.002 * chin
	p.mouthY = clamp(p.mouthY + 0.009 * length - 0.015 * delta(6), -0.254, -0.207)
	p.eye = clamp(p.eye + 0.0038 + 0.0085 * delta(7) + 0.0058 * delta(8), 0.093, 0.132)
	p.span = clamp(p.span * 1.024 + 0.0076 * delta(9), 0.090, 0.142)
	p.alaScale *= 1.021 + 0.144 * delta(10)
	p.mouth = clamp(p.mouth + 0.022 * delta(11), 0.161, 0.275)
	-- Stretching the midface lowers the nasal tip as well as the lips.
	p.nasalShift = (p.nasalShift or 0) + 0.0105
	p.brow -= 0.004
	p.browBlend *= 0.65
	p.nose = 1.025 + 0.95 * (p.nose - 1)
end
local function unit(x)
	return clamp((x - 11) / 10, -1, 1)
end

-- Encoded page layout: art source, stature source, cm, mass estimate,
-- four cut offsets, thirteen transverse stations, 15 x 8 relief, optional
-- original appearance, and 13 offsets from the neutral mesh audit.
function Squad.contour(key, d, id)
	local function edge(n)
		return (key:byte(11 + n) - 65) / 23
	end
	local angle = 0.42 * edge(9) + 0.32 * edge(10) + 0.26 * unit(d.jaw)
	local jaw = 0.46 * edge(10) + 0.28 * edge(11) + 0.26 * unit(d.jawline)
	local chin = 0.38 * edge(12) + 0.33 * edge(13) + 0.29 * unit(d.chinWidth)
	local cheek = 0.38 * edge(6) + 0.28 * edge(7) + 0.34 * unit(d.cheek)
	local long = 0.62 * unit(d.heightHead) + 0.38 * unit(d.lowerFace)
	local tip, nose = unit(d.tip), unit(d.nose)
	local lips = unit(d.lips)
	local pad = unit(d.chin)
	local arch = unit(d.arch)
	local spacing = unit(d.spacing)
	local eye = unit(d.eyeSize)
	local neck = unit(d.neck) * 0.58 + angle * 0.24 - long * 0.18
	local y = 2 * long - 2 * pad
	local p = {
		cut = 0, -- use this player's ordinary hair asset, not a pilot's groom
		submental = {
			{ 11, 4 },
			{ 23 - y, 8 },
			{ 23 - y, 10 },
			{ 15 - y, 6 },
			{ 10, 0 },
			{ 6, -1 },
			{ 3, -1 },
			{
				1,
				0,
			},
		},
		widths = {
			0.060 + 0.007 * chin,
			0.101 + 0.012 * chin,
			0.135 + 0.015 * chin,
			0.164 + 0.015 * chin + 0.007 * jaw,
			0.193 + 0.014 * jaw + 0.006 * chin,
			0.212 + 0.021 * jaw,
			0.229 + 0.018 * angle + 0.004 * jaw,
			0.246 + 0.014 * angle + 0.005 * cheek,
			0.262 + 0.012 * cheek + 0.003 * angle,
			0.273 + 0.009 * cheek,
			0.268 + 0.006 * edge(4),
			0.266 + 0.004 * edge(3),
		},
		hinge = -0.126 - 0.012 * long - 0.005 * angle,
		rake = 0.452 - 0.055 * angle + 0.027 * long,
		definition = 0.0046 + 0.00145 * angle + 0.0007 * jaw,
		throatSet = 0.009 + 0.003 * pad,
		tipRound = 0.0068 + 0.0015 * pad,
		tipBreadth = 1 + 0.17 * nose,
		throatIn = 0.043 - 0.016 * neck,
		liftJaw = 0.021 - 0.004 * long,
		rootCurve = 0.003 + 0.005 * tip,
		noseRoot = 1 + 0.09 * nose,
		septum = 0.019 + 0.003 * tip,
		jawEdge = 0.0018 + 0.0014 * jaw,
		masseter = 0.004 + 0.003 * angle,
		gonion = 0.0007 + 0.008 * angle + 0.003 * jaw,
		corner = 0.005 - 0.005 * long,
		sweep = 1.69 + 0.14 * jaw,
		flat = 0.228 + 0.053 * chin,
		padY = 0.001 - 0.003 * long,
		padZ = -0.003 - 0.005 * pad,
		lift = 0.032 - 0.004 * long,
		back = 0.030 + 0.004 * tip,
		retract = 0.018 - 0.004 * pad,
		length = -0.023 + 0.026 * long,
		angle = 0.077 - 0.014 * angle,
		chin = 0.76 + 0.24 * pad,
		neck = 0.99 + 0.061 * neck,
		cheekPeak = 0.044 - 0.005 * unit(d.cheekLevel),
		cheek = 1.035 + 0.063 * cheek,
		cheekIn = 0.0037 + 0.0017 * unit(d.hollow),
		sideIn = 0.0022 - 0.0015 * cheek,
		angleIn = 0.0018 - 0.0013 * angle,
		chinIn = 0.0016 - 0.0012 * chin,
		eye = 0.108 + 0.012 * spacing,
		span = 0.112 + 0.013 * eye,
		aperture = 0.923 + 0.125 * unit(d.opening),
		irisSize = 1.061 + 0.017 * eye,
		eyeSink = 0.002 + 0.001 * unit(d.orbit),
		eyeCurve = 0.0015 + 0.001 * eye,
		tilt = 0.006 * unit(d.tilt),
		brow = 0.002 + 0.008 * unit(d.browLevel),
		browBlend = 0.15 + 0.11 * arch,
		archCurve = 0.002 + 0.003 * arch,
		archScale = 0.89 - 0.07 * arch,
		nose = 0.974 + 0.20 * unit(d.projection),
		bridge = 0.985 + 0.17 * unit(d.bridge),
		alaScale = 1 + 0.046 * nose,
		flare = 0.008 + 0.004 * unit(d.earTilt) + 0.002 * unit(d.ear),
		mouth = 0.219 + 0.029 * unit(d.mouth),
		lips = 1.14 + 0.31 * lips,
		mouthY = -0.229 + 0.011 * unit(d.mouthLevel) - 0.005 * long,
		lipTilt = 0.003 + 0.003 * unit(d.bow),
		lipArch = 0.82 + 0.17 * lips,
		upperLip = 0.98 + 0.11 * lips,
		darkEdge = 0.045,
		projectionLip = 0.005 + 0.005 * lips,
	}
	if #key == 157 or #key == 240 then
		local function offset(n)
			return (key:byte(#key - 13 + n) - 65) / 23
		end
		-- Small corrections in face space. The eyes and lips are attached
		-- using the same parameters as the orbital and muzzle surfaces.
		local height = offset(1)
		p.eyeLift = 0.012 * height + 0.003
		p.padY -= 0.0055 * height
		p.eye = clamp(p.eye + 0.012 * offset(2), 0.091, 0.131)
		p.span = clamp(p.span + 0.014 * offset(3), 0.094, 0.134)
		p.aperture = clamp(p.aperture + 0.074 + 0.060 * offset(3), 0.82, 1.21)
		p.alaScale *= 1 + 0.15 * offset(4)
		p.tipBreadth *= 1 + 0.09 * offset(4)
		p.mouth = clamp(p.mouth + 0.032 * offset(5), 0.17, 0.268)
		p.nasalShift = 0.018 * offset(6) + 0.005
		p.mouthY = clamp(p.mouthY - 0.016 * offset(7), -0.254, -0.209)
		p.sideCheek = 0.012 * offset(8)
		p.sideJaw = 0.013 * offset(9)
		p.sideChin = 0.011 * offset(10)
		p.flat = clamp(p.flat + 0.098 * offset(11), 0.105, 0.42)
		p.sweep += 0.25 * offset(11)
		p.nose = clamp(p.nose + 0.16 * offset(12), 0.70, 1.30)
		p.padZ -= 0.008 * offset(13)
		p.tipRound += 0.0015 * offset(13)
	end
	if fits[id] then
		adjust(p, fits[id])
	end
	return p
end

-- Nonuniform stations in the neutral skull frame. Interpolate at the
-- actual vertices so the eyelids and lip margins stay on the skin.
local xs = { 0, 0.027, 0.0513, 0.0783, 0.11178, 0.15336, 0.19926, 0.23652 }
local ys =
	{ -0.17, -0.11, -0.0625, -0.0325, 0, 0.034, 0.07, 0.105, 0.145, 0.1775, 0.2125, 0.25, 0.295, 0.345, 0.385 }
local function interval(axis, x)
	local hi = 2
	while axis[hi] < x do
		hi += 1
	end
	return hi - 1, (x - axis[hi - 1]) / (axis[hi] - axis[hi - 1])
end
function Squad.depth(key, x, y)
	x = abs(x)
	y = -y
	if y <= ys[1] or y >= ys[15] or x >= xs[8] then
		return 0
	end
	local j, u = interval(xs, x)
	local i, v = interval(ys, y)
	local k = 24 + (i - 1) * 8 + j
	local a, b = key:byte(k, k + 1)
	local c, d = key:byte(k + 8, k + 9)
	local top = a + u * (b - a)
	return (top + v * (c + u * (d - c) - top) - 65) * 0.00072
end
return table.freeze(Squad)
