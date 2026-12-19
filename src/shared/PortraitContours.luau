-- Local art direction on four club identities. A hairstyle alone must never
-- select a face or change a saved career. Widths are skull-local. Hinge
-- height, muscle relief and throat setback use the finished neck space.
-- Rake is the change in height per stud from the hinge toward the chin.
local Contours = {}
local yNodes = { -0.422, -0.408, -0.386, -0.356, -0.309, -0.258, -0.202, -0.159, -0.110, -0.063, 0.011, 0.094 }
-- Half widths from the keel of the chin to the temples. The angle of
-- the mandible, chin pad and cheek are independently drawn in each row.
local rows = {
	J1390649 = {
		cut = 99,
		rootCurve = -0.001,
		lipArch = 0.72,
		tipRound = 0.0056,
		tipBreadth = 1.16,
		septum = 0.017,
		hinge = -0.124,
		rake = 0.488,
		definition = 0.0036,
		throatSet = 0.006,
		noseRoot = 1.025,
		jawEdge = 0.001,
		eyeCurve = 0.0012,
		irisSize = 1.037,
		browBlend = 0.08,
		archCurve = 0.0031,
		projectionLip = 0.011,
		darkEdge = 0.04,
		eyeSink = 0.0015,
		cheekIn = 0.002,
		sideIn = 0.003,
		angleIn = 0.004,
		chinIn = 0.003,
		throatIn = 0.045,
		cheekPeak = 0.043,
		upperLip = 0.95,
		archScale = 0.9,
		alaScale = 1.06,
		flare = 0.007,
		liftJaw = 0.021,
		lipTilt = 0.005,
		masseter = 0.003,
		gonion = -0.002,
		corner = 0.008,
		sweep = 1.75,
		padY = 0.003,
		padZ = -0.004,
		flat = 0.21,
		widths = { 0.056, 0.092, 0.125, 0.153, 0.176, 0.195, 0.212, 0.233, 0.259, 0.268, 0.263, 0.260 },
		lift = 0.036,
		back = 0.026,
		retract = 0.019,
		length = -0.012,
		angle = 0.085,
		chin = 0.66,
		neck = 0.985,
		eye = 0.106,
		span = 0.106,
		tilt = 0.0016,
		aperture = 0.926,
		brow = 0.001,
		mouth = 0.233,
		lips = 1.36,
		nose = 0.915,
		bridge = 0.867,
		cheek = 1.04,
		mouthY = -0.219,
	},
	J342229 = {
		cut = 57,
		rootCurve = 0.004,
		lipArch = 0.85,
		tipRound = 0.0075,
		tipBreadth = 1.16,
		septum = 0.016,
		hinge = -0.13,
		rake = 0.412,
		definition = 0.00565,
		throatSet = 0.012,
		noseRoot = 0.952,
		jawEdge = 0.001,
		eyeCurve = 0.0013,
		irisSize = 1.128,
		browBlend = 0.298,
		archCurve = 0.0041,
		projectionLip = 0.0108,
		darkEdge = 0.04,
		eyeSink = 0.003,
		cheekIn = 0.0019,
		sideIn = 0.0009,
		angleIn = 0.0001,
		chinIn = 0.001,
		throatIn = 0.033,
		cheekPeak = 0.048,
		upperLip = 1.03,
		archScale = 0.765,
		alaScale = 1.024,
		flare = 0.012,
		liftJaw = 0.019,
		lipTilt = 0.002,
		masseter = 0.006,
		gonion = 0.006,
		corner = 0.002,
		sweep = 1.63,
		padY = 0.002,
		padZ = -0.005,
		flat = 0.251,
		widths = { 0.059, 0.103, 0.136, 0.169, 0.196, 0.211, 0.228, 0.249, 0.271, 0.272, 0.262, 0.256 },
		lift = 0.030,
		back = 0.032,
		retract = 0.019,
		length = -0.040,
		angle = 0.064,
		chin = 0.72,
		neck = 1.035,
		eye = 0.107,
		span = 0.113,
		tilt = -0.0005,
		aperture = 0.954,
		brow = 0.0058,
		mouth = 0.238,
		lips = 1.5,
		nose = 0.848,
		bridge = 0.892,
		cheek = 1.1,
		mouthY = -0.227,
	},
	["S137-07"] = {
		cut = 34,
		rootCurve = 0.008,
		lipArch = 0.56,
		tipRound = 0.006,
		tipBreadth = 0.97,
		septum = 0.021,
		hinge = -0.144,
		rake = 0.376,
		definition = 0.0059,
		throatSet = 0.012,
		noseRoot = 0.896,
		jawEdge = 0.0012,
		eyeCurve = 0.002,
		irisSize = 1.066,
		browBlend = 0.06,
		archCurve = 0.0045,
		projectionLip = 0.005,
		darkEdge = 0.055,
		eyeSink = 0.003,
		cheekIn = 0.0041,
		sideIn = 0.006,
		angleIn = 0.001,
		chinIn = 0,
		throatIn = 0.052,
		cheekPeak = 0.041,
		upperLip = 0.94,
		archScale = 1,
		alaScale = 0.939,
		flare = 0.011,
		liftJaw = 0.017,
		lipTilt = -0.0009,
		masseter = 0.007,
		gonion = 0.004,
		corner = -0.005,
		sweep = 1.5,
		padY = -0.004,
		padZ = -0.009,
		flat = 0.412,
		widths = { 0.076, 0.126, 0.155, 0.181, 0.211, 0.220, 0.226, 0.237, 0.248, 0.256, 0.256, 0.260 },
		lift = 0.040,
		back = 0.025,
		retract = 0.016,
		length = 0.009,
		angle = 0.047,
		chin = 0.86,
		neck = 1.049,
		eye = 0.097,
		span = 0.1,
		tilt = -0.0002,
		aperture = 1.02,
		brow = 0.004,
		mouth = 0.235,
		lips = 1.155,
		nose = 0.928,
		bridge = 1.027,
		cheek = 1.16,
		mouthY = -0.221,
	},
	J418560 = {
		cut = 106,
		rootCurve = 0.002,
		lipArch = 1.18,
		tipRound = 0.012,
		tipBreadth = 1.055,
		septum = 0.016,
		hinge = -0.142,
		rake = 0.431,
		definition = 0.00415,
		throatSet = 0.006,
		noseRoot = 1.015,
		jawEdge = 0.0006,
		eyeCurve = 0.0007,
		irisSize = 1.065,
		browBlend = 0.233,
		archCurve = 0.0022,
		projectionLip = 0.008,
		darkEdge = 0.021,
		eyeSink = 0.0033,
		cheekIn = 0.001,
		sideIn = 0.002,
		angleIn = 0.0054,
		chinIn = -0.003,
		throatIn = 0.035,
		cheekPeak = 0.04,
		upperLip = 1.065,
		archScale = 0.82,
		alaScale = 1.02,
		flare = 0.018,
		liftJaw = 0.012,
		lipTilt = -0.0032,
		masseter = 0.005,
		gonion = 0.006,
		corner = 0.004,
		sweep = 1.24,
		padY = -0.008,
		padZ = -0.011,
		flat = 0.43,
		widths = { 0.084, 0.123, 0.151, 0.183, 0.212, 0.230, 0.235, 0.245, 0.262, 0.267, 0.270, 0.273 },
		lift = 0.043,
		back = 0.029,
		retract = 0.014,
		length = 0.014,
		angle = 0.043,
		chin = 0.75,
		neck = 1.067,
		eye = 0.101,
		span = 0.099,
		tilt = -0.0033,
		aperture = 0.829,
		brow = -0.002,
		mouth = 0.21,
		lips = 1.495,
		nose = 0.91,
		bridge = 0.992,
		cheek = 1.058,
		mouthY = -0.233,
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
	t.curve = (t.curve or 0) + p.rootCurve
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
