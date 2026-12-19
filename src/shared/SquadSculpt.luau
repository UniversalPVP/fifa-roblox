-- Each club identity has its own surface. The two mesh resolutions and
-- facial animation layers sample the same local field at construction.
local Squad = {}
local abs, clamp = math.abs, math.clamp
local function unit(x)
	return clamp((x - 11) / 10, -1, 1)
end

-- Encoded page layout: art source, stature source, cm, mass estimate,
-- four cut offsets, thirteen transverse stations, 15 x 8 relief.
function Squad.contour(key, d)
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
	return {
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
		flare = 0.008 + 0.005 * nose,
		mouth = 0.219 + 0.029 * unit(d.mouth),
		lips = 1.14 + 0.31 * lips,
		mouthY = -0.229 + 0.011 * unit(d.mouthLevel) - 0.005 * long,
		lipTilt = 0.003 + 0.003 * unit(d.bow),
		lipArch = 0.82 + 0.17 * lips,
		upperLip = 0.98 + 0.11 * lips,
		darkEdge = 0.045,
		projectionLip = 0.005 + 0.005 * lips,
	}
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
