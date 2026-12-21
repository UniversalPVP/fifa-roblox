-- Local art direction on four club identities. A hairstyle alone must never
-- select a face or change a saved career. Widths are skull-local. Hinge
-- height, muscle relief and throat setback use the finished neck space.
-- Rake is the change in height per stud from the hinge toward the chin.
local Contours = {}
local Squad = require(script.Parent.SquadSculpt)
local features = require(script.Parent.PortraitFeatures)
local front = require(script.Parent.PortraitFront)
local roster = require(script.Parent.PortraitRoster)
local yNodes = { -0.422, -0.408, -0.386, -0.356, -0.309, -0.258, -0.202, -0.159, -0.110, -0.063, 0.011, 0.094 }
-- Half widths from the keel of the chin to the temples. The angle of
-- the mandible, chin pad and cheek are independently drawn in each row.
local rows = {
	J1390649 = {
		cut = 99,
		submental = { { 10, 2 }, { 21, 7 }, { 21, 10 }, { 15, 6 }, { 10, 1 }, { 6, 0 }, { 3, 0 }, { 1, 0 } },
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
	J342229 = require(script.Parent.MbappeSculpt).rig,
	["S137-07"] = {
		cut = 34,
		submental = { { 12, 6 }, { 23, 9 }, { 25, 13 }, { 19, 5 }, { 13, 0 }, { 9, -1 }, { 5, -2 }, { 2, -1 } },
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
		submental = { { 8, 2 }, { 16, 7 }, { 19, 9 }, { 15, 6 }, { 10, 2 }, { 6, 0 }, { 3, -1 }, { 1, 0 } },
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
-- Corrections after comparing the closest pairs front-on. Keep the nose
-- wings independent of the tip, and the chin independent of the throat.
-- No correction from a distant action shot without a usable face.
local refinements = {
	J225639 = { shadow = 0.92, whisker = "201820" },
	J401922 = { tuft = true, shadow = 0.93, whisker = "161311" },
	J435338 = { tuft = true, shadow = 0.97, soft = 0.57, whisker = "211817" },
	J527276 = { tuft = true, shadow = 0.91, whisker = "231D1A" },
	J1186789 = { tuft = true, shadow = 0.75, whisker = "211717" },
	J397458 = { shadow = 0.31, soft = 0.32, whisker = "241915" },
	J182893 = { shadow = 0.97, whisker = "191312" },
	J348778 = { shadow = 0.94, whisker = "2B1D16" },
	J309397 = { shadow = 0.42, soft = 0.36, whisker = "624331" },
	J227078 = { shadow = 0.34, soft = 0.34, whisker = "755033" },
	J487505 = { shadow = 0.34, soft = 0.55, whisker = "68422A" },
	J277469 = { shadow = 0.58, soft = 0.57, whisker = "201819" },
	-- Short beard, goatee and fine moustache do not require a wider chin.
	J1004725 = { shadow = 0.79, whisker = "251D19", soft = 0.89 },
	J875337 = { fuzz = 2, stache = 3, shadow = 0.49 },
	J367149 = { fuzz = 2, stache = 2, shadow = 0.65, tuft = true, whisker = "302426" },
	J548028 = { stache = 3, shadow = 0.74 },
	J927821 = { fuzz = 2, shadow = 0.25 },
	J318077 = { fuzz = 2, shadow = 0.18 },
	["S141-16"] = { shadow = 0.76 },
	J1020191 = { stache = 2, soft = 0.52 },
	J385105 = { shadow = 0.43 },
	J886503 = { shadow = 0.41, tuft = true, soft = 0.66 },
	J746837 = { fuzz = 2, stache = 2, shadow = 0.7, tuft = true, soft = 0.66 },
	J697740 = { fuzz = 2, stache = 1, shadow = 0.65, tuft = true },
	J620072 = { fuzz = 2, shadow = 0.40, soft = 0.74 },
	J299717 = { shadow = 0.46 },
	J946855 = { shadow = 0.42, soft = 0.66 },
	J242359 = { stache = 1, fuzz = 2, shadow = 0.14 },
	J903693 = { fuzz = 1, stache = 2, soft = 0.52 },
	J618869 = { fuzz = 2, stache = 2, shadow = 0.56, whisker = "AB6733", soft = 0.64 },
	-- Local landmarks the neutral fit cannot recover from widths.
	J100148 = { stache = 2, fuzz = 4, corner = 0.005, opening = 0.94 },
	J1002283 = { corner = 0.002, opening = 0.97 },
	J1002127 = { arch = -0.003, opening = 0.94, chin = -0.07 },
	J1000777 = { opening = 0.91, arch = -0.002, corner = 0.0015 },
	J302643 = { ala = 0.948, mouth = 0.958, length = 0.009 },
	J315666 = { ala = 1.064, eye = 0.0040, cheek = 1.025 },
	J370683 = { chin = 0.17, length = 0.013, corner = -0.003, span = 0.978, ala = 1.025 },
	J441216 = { cheek = 1.018, eye = 0.0015, length = 0.004 },
	J455661 = { chin = 0.09, eye = 0.0018, length = 0.014, curtains = true },
	J936271 = { ala = 1.074, mouth = 0.981, cheek = 1.022, fringe = true },
	J920013 = { chin = 0.12, mouth = 0.964, cheek = 1.018, length = 0.012 },
}

-- The offsets belong to a measured neutral head, including the four
-- hand-authored portraits. Decode once per head, never in the render loop.
local function frontal(p, code)
	local h, eye, span, nose, mouth, tip, lip, cheek, jaw, chin = code:byte(1, 10)
	p.stretch = math.clamp((p.stretch or 0) + (h - 63) * 0.001, -0.006, 0.057)
	p.eye = math.clamp(p.eye + (eye - 63) * 0.00032, 0.09, 0.136)
	p.span = math.clamp(p.span + (span - 63) * 0.00032, 0.089, 0.145)
	p.alaScale *= 1 + (nose - 63) * 0.005
	p.mouth = math.clamp(p.mouth + (mouth - 63) * 0.001, 0.158, 0.277)
	p.eyeLift = p.eyeLift or 0
	p.nasalShift = (p.nasalShift or 0) + (tip - 63) * 0.0006
	p.mouthY = math.clamp(p.mouthY + (lip - 63) * 0.00075, -0.26, -0.201)
	p.sideCheek, p.sideJaw, p.sideChin = p.sideCheek or 0, p.sideJaw or 0, p.sideChin or 0
	p.frontCheek = (cheek - 63) * 0.00043
	p.frontJaw = (jaw - 63) * 0.00038
	p.frontChin = (chin - 63) * 0.00032
end

function Contours.apply(t, id, d, reference, section, sculpture)
	local p = rows[id]
	if not p and section then
		p = Squad.contour(section, reference or d, id)
		t.sections = section
	end
	if not p then
		return
	end
	if reference then
		p = adjust(p, d, reference)
	end
	-- The four authored heads share static parameter tables. Never mutate
	-- those tables when fitting the features of the current identity.
	local fit = features[id]
	if fit then
		p = table.clone(p)
		local function sample(i)
			return (fit:byte(i) - 77) / 12
		end
		p.upperLip = math.clamp(1 + 0.25 * sample(1) + 0.25 * (p.upperLip - 1), 0.67, 1.32)
		p.lowerLip = 1 + 0.26 * sample(2)
		p.lipArch = 0.70 + 0.38 * sample(3) + 0.18 * sample(1)
		p.lipTilt = math.clamp(0.33 * p.lipTilt + 0.0044 * sample(4), -0.004, 0.005)
		p.projectionLip = 0.002 + 0.006 * sample(5)
		p.tilt = math.clamp(0.58 * p.tilt + 0.004 * sample(6), -0.006, 0.006)
		p.brow += 0.0075 * sample(7)
		p.tail = 0.008 * sample(8)
		p.aperture = math.clamp(0.74 * p.aperture + 0.27 + 0.085 * sample(9), 0.82, 1.21)
		p.archCurve += 0.004 * sample(10)
		p.cornerWidth = 0.017 * sample(11)
		p.septum += 0.0026 * sample(12)
		local refine = refinements[id]
		if refine then
			p.alaScale *= refine.ala or 1
			p.eye += refine.eye or 0
			p.span *= refine.span or 1
			p.mouth *= refine.mouth or 1
			p.cheek *= refine.cheek or 1
			p.chin += refine.chin or 0
			p.length += refine.length or 0
			p.lipTilt += refine.corner or 0
			p.curtains = refine.curtains
			p.fringe = refine.fringe
			p.aperture *= refine.opening or 1
			p.archCurve += refine.arch or 0
			if not reference then
				t.fuzz = refine.fuzz or t.fuzz
				t.stache = refine.stache or t.stache
				t.shadow = refine.shadow
				t.beardLength = refine.lengthBeard
				t.beardJoin = refine.join
				t.tuft = refine.tuft
				t.softStache = refine.soft
				if refine.whisker then
					t.whisker = Color3.fromHex(refine.whisker)
				end
			end
		end
	end
	local code = front[id]
	if code then
		if p == rows[id] then
			p = table.clone(p)
		end
		frontal(p, code)
	end
	-- The residuals refer to the neutral Studio render after the initial
	-- fit. Apply before building lids, lip margins and facial hair guides.
	local fit2 = if sculpture then sculpture.shape else roster.shape(id)
	if fit2 then
		if p == rows[id] then
			p = table.clone(p)
		end
		p.stretch = math.clamp((p.stretch or 0) + fit2[1] * 0.001, -0.010, 0.066)
		p.eye = math.clamp(p.eye + fit2[2] * 0.00072, 0.089, 0.135)
		p.span = math.clamp(p.span + fit2[3] * 0.00098, 0.090, 0.146)
		p.alaScale *= 1 + fit2[4] * 0.0065
		p.mouth = math.clamp(p.mouth + fit2[5] * 0.00105, 0.164, 0.276)
		p.nasalShift = (p.nasalShift or 0) - 0.0011 * fit2[6]
		p.mouthY = math.clamp(p.mouthY - 0.0012 * fit2[7], -0.261, -0.202)
		p.sideCheek, p.sideJaw, p.sideChin = p.sideCheek or 0, p.sideJaw or 0, p.sideChin or 0
		p.frontCheek = (p.frontCheek or 0) + fit2[8] * 0.0008
		p.frontJaw = (p.frontJaw or 0) + fit2[9] * 0.00085
		p.frontChin = (p.frontChin or 0) + fit2[10] * 0.00066 + fit2[11] * 0.00041
		p.irisSize *= 1 + math.clamp(fit2[3] * 0.003, -0.04, 0.04)
		p.aperture = math.clamp(p.aperture + 0.034 + fit2[14] * 0.01, 0.79, 1.30)
		p.tilt = math.clamp(p.tilt + fit2[15] * 0.0005, -0.009, 0.009)
		p.lipTilt = math.clamp(p.lipTilt + fit2[16] * 0.0006, -0.005, 0.007)
		if id == "S137-07" then
			-- Keep the high angle under the ear and narrow the chin alone.
			p.frontCheek -= 0.0052
			p.frontJaw += 0.01175
			p.frontChin -= 0.001
			p.masseter += 0.001
		elseif id == "J418560" then
			-- Distribute the vertical fit across the orbit and chin.
			p.eyeLift += 0.0147
			p.stretch -= 0.016
		end
		p.upperLip *= 1.07 * (1 + fit2[12] * 0.01)
		p.lowerLip = (p.lowerLip or 1) * 1.09 * (1 + fit2[13] * 0.01)
		t.studied = true
	end
	local study = if sculpture then sculpture.study elseif not reference then roster.study(id) else nil
	if study then
		t.study = study
		t.fuzz, t.stache = study.beard, study.stache
		t.tuft, t.beardJoin = study.tuft, study.join or 0
		t.shadow, t.softStache, t.beardLength = study.shadow or 0, study.soft or 0, study.lengthBeard or 0
		t.whisker = Color3.fromHex(study.whisker)
		t.browColor = Color3.fromHex(study.ink)
		t.iris = Color3.fromHex(study.iris)
	end
	t.contour = p
	if p.eyeLift then
		t.y += p.eyeLift
		t.length -= p.nasalShift
	end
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
	local direct = t.sculptId and not reference
	local suffix = "/sculpt/" .. id .. (if direct then "/direct" else "/neck/" .. d.neck)
	if p.cut == 57 and not direct then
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
