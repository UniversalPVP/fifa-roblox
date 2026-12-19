-- Local art direction on four club identities. A hairstyle alone must never
-- select a face or change a saved career. Units here are unscaled head space.
local Contours = {}
local yNodes = { -0.422, -0.408, -0.386, -0.356, -0.309, -0.258, -0.202, -0.159, -0.110, -0.063, 0.011, 0.094 }
-- Half widths from the keel of the chin to the temples. The angle of
-- the mandible, chin pad and cheek are independently drawn in each row.
local rows = {
	J1390649 = {
		cut = 99,
		flare = 0.007,
		liftJaw = 0.023,
		lipTilt = -0.001,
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
		eye = 0.103,
		span = 0.109,
		tilt = 0.004,
		aperture = 0.87,
		brow = 0.003,
		mouth = 0.195,
		lips = 1.15,
		nose = 0.93,
		bridge = 0.92,
		cheek = 0.94,
		mouthY = -0.226,
	},
	J342229 = {
		cut = 57,
		flare = 0.010,
		liftJaw = 0.019,
		lipTilt = 0.0023,
		masseter = 0.006,
		gonion = 0.004,
		corner = 0.006,
		sweep = 1.60,
		padY = 0.004,
		padZ = 0.0040,
		flat = 0.25,
		widths = { 0.059, 0.103, 0.136, 0.169, 0.196, 0.211, 0.228, 0.249, 0.271, 0.272, 0.262, 0.256 },
		lift = 0.030,
		back = 0.032,
		retract = 0.028,
		length = -0.040,
		angle = 0.064,
		chin = 0.72,
		neck = 1.027,
		eye = 0.109,
		span = 0.113,
		tilt = 0.002,
		aperture = 0.96,
		brow = -0.001,
		mouth = 0.203,
		lips = 1.28,
		nose = 0.88,
		bridge = 0.90,
		cheek = 1.11,
		mouthY = -0.230,
	},
	["S137-07"] = {
		cut = 34,
		flare = 0.006,
		liftJaw = 0.024,
		lipTilt = 0.0004,
		masseter = 0.008,
		gonion = 0.004,
		corner = -0.003,
		sweep = 1.38,
		padY = -0.003,
		padZ = -0.004,
		flat = 0.386,
		widths = { 0.076, 0.126, 0.155, 0.181, 0.211, 0.220, 0.226, 0.237, 0.248, 0.256, 0.256, 0.260 },
		lift = 0.040,
		back = 0.025,
		retract = 0.018,
		length = 0.009,
		angle = 0.047,
		chin = 0.86,
		neck = 1.049,
		eye = 0.100,
		span = 0.100,
		tilt = -0.001,
		aperture = 0.91,
		brow = 0.003,
		mouth = 0.184,
		lips = 0.97,
		nose = 1.01,
		bridge = 1.02,
		cheek = 0.92,
		mouthY = -0.230,
	},
	J418560 = {
		cut = 106,
		flare = 0.009,
		liftJaw = 0.022,
		lipTilt = -0.0028,
		masseter = 0.006,
		gonion = 0.010,
		corner = 0.001,
		sweep = 1.18,
		padY = -0.005,
		padZ = 0.001,
		flat = 0.334,
		widths = { 0.084, 0.123, 0.151, 0.183, 0.212, 0.230, 0.235, 0.245, 0.262, 0.267, 0.270, 0.273 },
		lift = 0.043,
		back = 0.029,
		retract = 0.023,
		length = 0.014,
		angle = 0.043,
		chin = 0.75,
		neck = 1.073,
		eye = 0.115,
		span = 0.101,
		tilt = 0.003,
		aperture = 0.78,
		brow = 0.006,
		mouth = 0.185,
		lips = 1.09,
		nose = 0.98,
		bridge = 1.01,
		cheek = 0.88,
		mouthY = -0.237,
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
