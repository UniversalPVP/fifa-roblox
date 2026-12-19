-- Local art direction on four club identities. A hairstyle alone must never
-- select a face or change a saved career. Units here are unscaled head space.
local Contours = {}
local yNodes = { -0.422, -0.408, -0.386, -0.356, -0.309, -0.258, -0.202, -0.159, -0.110, -0.063, 0.011, 0.094 }
-- Half widths from the keel of the chin to the temples. The angle of
-- the mandible, chin pad and cheek are independently drawn in each row.
local rows = {
	J1390649 = {
		cut = 99,
		noseRoot = 1.025,
		jawEdge = 0.002,
		eyeCurve = 0.002,
		irisSize = 1.037,
		browBlend = 0.08,
		archCurve = 0.003,
		projectionLip = 0.002,
		darkEdge = 0.04,
		eyeSink = 0.0015,
		cheekIn = 0.004,
		sideIn = 0.013,
		angleIn = 0.008,
		chinIn = 0.009,
		throatIn = 0.136,
		cheekPeak = 0.048,
		upperLip = 1.06,
		archScale = 0.9,
		alaScale = 1.012,
		flare = 0.003,
		liftJaw = 0.021,
		lipTilt = -0.0024,
		masseter = 0.003,
		gonion = -0.004,
		corner = 0.008,
		sweep = 1.50,
		padY = 0.002,
		padZ = 0.001,
		flat = 0.315,
		widths = { 0.056, 0.092, 0.125, 0.153, 0.176, 0.195, 0.212, 0.233, 0.259, 0.268, 0.263, 0.260 },
		lift = 0.036,
		back = 0.026,
		retract = 0.025,
		length = -0.012,
		angle = 0.085,
		chin = 0.66,
		neck = 0.981,
		eye = 0.105,
		span = 0.107,
		tilt = -0.001,
		aperture = 0.945,
		brow = 0.001,
		mouth = 0.217,
		lips = 1.36,
		nose = 0.915,
		bridge = 0.94,
		cheek = 1.04,
		mouthY = -0.224,
	},
	J342229 = {
		cut = 57,
		noseRoot = 0.952,
		jawEdge = 0.003,
		eyeCurve = 0.0016,
		irisSize = 1.02,
		browBlend = 0.208,
		archCurve = 0.002,
		projectionLip = 0.006,
		darkEdge = 0.04,
		eyeSink = 0.0035,
		cheekIn = 0.0038,
		sideIn = 0.0145,
		angleIn = 0.007,
		chinIn = 0.008,
		throatIn = 0.14,
		cheekPeak = 0.05,
		upperLip = 1.044,
		archScale = 0.813,
		alaScale = 0.98,
		flare = 0.005,
		liftJaw = 0.015,
		lipTilt = -0.0022,
		masseter = 0.006,
		gonion = 0.004,
		corner = 0.006,
		sweep = 1.60,
		padY = 0.004,
		padZ = 0.002,
		flat = 0.25,
		widths = { 0.059, 0.103, 0.136, 0.169, 0.196, 0.211, 0.228, 0.249, 0.271, 0.272, 0.262, 0.256 },
		lift = 0.030,
		back = 0.032,
		retract = 0.028,
		length = -0.040,
		angle = 0.064,
		chin = 0.72,
		neck = 1.027,
		eye = 0.107,
		span = 0.11,
		tilt = -0.0015,
		aperture = 0.84,
		brow = 0.005,
		mouth = 0.219,
		lips = 1.42,
		nose = 0.935,
		bridge = 0.94,
		cheek = 1.17,
		mouthY = -0.231,
	},
	["S137-07"] = {
		cut = 34,
		noseRoot = 0.896,
		jawEdge = 0.004,
		eyeCurve = 0.0023,
		irisSize = 1.02,
		browBlend = 0.06,
		archCurve = 0.001,
		projectionLip = 0.0005,
		darkEdge = 0.055,
		eyeSink = 0.003,
		cheekIn = 0.0065,
		sideIn = 0.015,
		angleIn = 0.004,
		chinIn = 0.006,
		throatIn = 0.154,
		cheekPeak = 0.043,
		upperLip = 0.95,
		archScale = 1.05,
		alaScale = 0.939,
		flare = 0.005,
		liftJaw = 0.016,
		lipTilt = 0.0027,
		masseter = 0.008,
		gonion = 0.004,
		corner = -0.003,
		sweep = 1.38,
		padY = -0.003,
		padZ = -0.006,
		flat = 0.386,
		widths = { 0.076, 0.126, 0.155, 0.181, 0.211, 0.220, 0.226, 0.237, 0.248, 0.256, 0.256, 0.260 },
		lift = 0.040,
		back = 0.025,
		retract = 0.018,
		length = 0.009,
		angle = 0.047,
		chin = 0.86,
		neck = 1.049,
		eye = 0.101,
		span = 0.099,
		tilt = -0.002,
		aperture = 0.945,
		brow = 0.001,
		mouth = 0.219,
		lips = 1.15,
		nose = 1.02,
		bridge = 1.04,
		cheek = 1.07,
		mouthY = -0.227,
	},
	J418560 = {
		cut = 106,
		noseRoot = 1.015,
		jawEdge = 0.002,
		eyeCurve = 0.001,
		irisSize = 0.996,
		browBlend = 0.29,
		archCurve = -0.002,
		projectionLip = 0.001,
		darkEdge = 0.021,
		eyeSink = 0.0015,
		cheekIn = 0.005,
		sideIn = 0.017,
		angleIn = 0.009,
		chinIn = 0.007,
		throatIn = 0.143,
		cheekPeak = 0.054,
		upperLip = 1.03,
		archScale = 0.82,
		alaScale = 0.99,
		flare = 0.006,
		liftJaw = 0.016,
		lipTilt = -0.0031,
		masseter = 0.006,
		gonion = 0.010,
		corner = 0.001,
		sweep = 1.18,
		padY = -0.005,
		padZ = 0.002,
		flat = 0.334,
		widths = { 0.084, 0.123, 0.151, 0.183, 0.212, 0.230, 0.235, 0.245, 0.262, 0.267, 0.270, 0.273 },
		lift = 0.043,
		back = 0.029,
		retract = 0.023,
		length = 0.014,
		angle = 0.043,
		chin = 0.75,
		neck = 1.073,
		eye = 0.109,
		span = 0.098,
		tilt = 0.0008,
		aperture = 0.738,
		brow = -0.001,
		mouth = 0.216,
		lips = 1.29,
		nose = 0.985,
		bridge = 1.01,
		cheek = 0.97,
		mouthY = -0.24,
	},
}
function Contours.get(key)
	return rows[key]
end
-- Gallery edits are relative to the authored player, never to the last
-- preview. Leave the shared portrait and the player's saved recipe intact.
local function adjust(base, d, source)
	local p = table.clone(base)
	local function delta(field)
		return math.clamp((d[field] - source[field]) * 0.1, -1, 1)
	end
	p.widths = table.clone(base.widths)
	for i, y in yNodes do
		p.widths[i] += 0.017 * delta("cheek") * math.exp(-((y + 0.10) / 0.087) ^ 2) + 0.017 * delta("jaw") * math.exp(
			-((y + 0.24) / 0.11) ^ 2
		)
	end
	p.gonion += 0.009 * delta("jaw") + 0.005 * delta("jawline")
	p.padZ -= 0.009 * delta("chin")
	p.flat += 0.068 * delta("chinWidth")
	p.padY -= 0.008 * delta("lowerFace")
	p.length += 0.011 * delta("lowerFace")
	p.neck += 0.074 * delta("neck")
	p.eye += 0.014 * delta("spacing")
	p.span += 0.015 * delta("eyeSize")
	p.aperture += 0.143 * delta("opening")
	p.tilt += 0.008 * delta("tilt")
	p.brow += 0.011 * delta("browLevel")
	p.nose += 0.26 * delta("projection")
	p.bridge += 0.19 * delta("bridge")
	p.mouth += 0.026 * delta("mouth")
	p.mouthY += 0.011 * delta("mouthLevel")
	p.lips += 0.32 * delta("lips")
	p.crest = 0.034 * delta("hairLift")
	p.part = 0.024 * delta("hairPart")
	return p
end
function Contours.apply(t, id, d, reference)
	local p = rows[id]
	if not p then
		return
	end
	if reference then
		p = adjust(p, d, reference)
	end
	t.contour = p
	t.weight *= p.archScale
	t.ala *= p.alaScale
	t.rootWidth *= p.noseRoot
	t.arch += p.archCurve
	t.irisScale *= p.irisSize
	t.orbit += p.eyeSink
	t.offset = Vector3.new(0, p.lift, p.back)
	t.lowerFace = p.length
	t.chin = p.chin
	t.eye, t.span, t.tilt, t.open, t.browLevel = p.eye, p.span, p.tilt, p.aperture, p.brow
	t.mouth, t.full, t.lip = p.mouth, p.lips, p.mouthY
	t.projection, t.bridge, t.cheek = p.nose, p.bridge, p.cheek
	local suffix = "/sculpt/" .. id .. "/neck/" .. d.neck
	if p.cut == 57 then
		suffix ..= "/crop/" .. d.hairLift
	end
	for _, key in { "hairKey", "key", "surfaceKey", "lidKey", "lineKey" } do
		t[key] ..= suffix
	end
end
function Contours.width(p, y)
	local w = p.widths
	for i = 2, #yNodes do
		if y <= yNodes[i] then
			local u = math.clamp((y - yNodes[i - 1]) / (yNodes[i] - yNodes[i - 1]), 0, 1)
			return w[i - 1] + (w[i] - w[i - 1]) * u
		end
	end
	return w[#w]
end
return table.freeze(Contours)
