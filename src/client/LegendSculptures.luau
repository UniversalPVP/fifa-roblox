-- Client-only, still studies. Pre-set views move the camera, never the subject.
-- The gallery has no roster bindings. The choices below describe proportions
-- and pigments in the project's sculpting space, not measured biometric data.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local sculpt = require(shared.PortraitSculpt)
local geometry = require(shared.FootballerModel)
local tailor = require(shared.FootballerSkeleton)
local hair = require(script.Parent.LegendHair)
local museum = {}

-- Small distances in head space. Tune the outline and feature positions
-- together. The skin, eyelids, pupil geometry and lips see the same surface.
-- Columns: eyes, separation, aperture, slope, brow, nasal tip, nasal width,
-- lip width, lip height, corner raise, jaw, chin, cheek, mid-face length.
-- stylua: ignore start
local landmarks = {
	[2005] = { .109,.119,1.02, .005,.002,.93,1.20,.269,1.45,.020,-.006,-.003,.009,.029 },
	[2000] = { .107,.120,1.05,-.001,.005,1.19,.87,.203,.96,.004,.008,.011,-.003,.035 },
	[1970] = { .117,.114,1.12, .002,.005,.90,1.24,.249,1.52,.013,-.003,.001,.005,.012 },
	[1986] = { .106,.110,1.18, .001,.000,1.06,1.06,.223,1.21,.002,.009,.004,.011,-.008 },
	[1997] = { .116,.116,1.14, .005,.004,.92,1.13,.247,1.40,.015,.003,.000,.010,.001 },
	[2004] = { .113,.108,0.98, .003,.006,.93,1.10,.236,1.36,.008,-.005,.003,.002,.046 },
	[1974] = { .104,.110,1.04,-.003,.005,1.18,.88,.211,.92,.003,-.008,-.003,-.006,.040 },
	[1999] = { .110,.115,1.01, .005,.003,1.00,.92,.221,1.10,.007,.009,.008,.003,.019 },
	[1994] = { .109,.123,1.00, .006,-.003,1.13,.91,.221,1.01,.003,.005,.008,.006,.027 },
	[1992] = { .107,.116,1.06,-.002,.007,.97,1.01,.202,1.00,.004,.010,.011,.008,.002 },
}
-- stylua: ignore end

local function finish(year, t)
	local a, p = landmarks[year], t.contour
	t.eye, t.span, t.open, t.tilt, t.browLevel = a[1], a[2], a[3], a[4], a[5]
	t.projection, t.ala, t.mouth, t.full = a[6], t.ala * a[7], a[8], a[9]
	p.lipTilt, p.frontJaw, p.frontChin, p.frontCheek, p.stretch = a[10], a[11], a[12], a[13], a[14]
	t.lip += if year == 1986 then 0.008 elseif year == 2005 or year == 2004 then -0.006 else 0
	t.irisScale *= 0.94
	t.portraitSmile = ({ [2005] = 0.014, [1970] = 0.004, [1997] = 0.008 })[year]
	t.warp.x += ({ [2005] = -0.014, [1986] = 0.027, [1997] = 0.016, [1974] = -0.022, [2004] = -0.016 })[year] or 0
	if year == 2005 or year == 1970 then
		t.weight *= 0.89
	end
	t.y += 0.008
	if year == 2005 then
		t.earTilt, t.ear, t.cheek = 0.021, 1.14, 1.074
	elseif year == 1986 then
		t.ear, t.weight = 0.95, 1.22
	elseif year == 2000 then
		t.tonsure = true
	end
end
local studies = {
	[2005] = { -- Ronaldinho. Wide smile line, high cheekbones and pulled-back curls.
		cm = 181,
		kg = 79,
		shirt = "902547",
		trim = "213577",
		number = 10,
		skin = "A86443",
		hair = "1D1514",
		iris = 1,
		cut = { "k", 144, 116, -8, "classic" },
		marks = { 2, 2, 3, 15, 11, 12, 16, 11, 13, 16, 20, 17 },
		face = { ear = 17, opening = 9, bridge = 9, lowerFace = 14, neck = 10 },
		groom = { band = true, width = 110, front = 87, opening = 60 },
	},
	[2000] = { -- Zidane. Receding temples, longer nose, square chin.
		cm = 185,
		kg = 80,
		shirt = "204EA7",
		trim = "F0ECD9",
		number = 10,
		skin = "D69972",
		hair = "35231B",
		iris = 4,
		cut = { "b", 65, 75, 4, "classic" },
		marks = { 2, 2, 5, 17, 15, 15, 12, 9, 10, 10, 12, 8 },
		face = { bridge = 17, browHeight = 8, chinWidth = 16, forehead = 15, lowerFace = 15 },
		groom = { opening = 95, front = 69, density = 64 },
	},
	[1970] = { -- Pelé. Close coiled hair, distinct sideburns, broad nose and lips.
		cm = 173,
		kg = 72,
		shirt = "F4C52F",
		trim = "166343",
		number = 10,
		skin = "8C5033",
		hair = "191414",
		iris = 1,
		cut = { "2", 86, 91, -15, "classic" },
		marks = { 1, 1, 3, 13, 13, 13, 15, 12, 12, 19, 17, 18 },
		face = { ear = 13, chinWidth = 13, lowerFace = 11, browHeight = 10, neck = 10 },
		groom = { opening = 81, front = 88, width = 102 },
	},
	[1986] = { -- Maradona. Deep curl mass at the temples and full cheeks.
		cm = 165,
		kg = 70,
		shirt = "75B9DD",
		trim = "F8F9F4",
		number = 10,
		skin = "C6835B",
		hair = "231714",
		iris = 2,
		cut = { "4", 150, 145, -28, "classic" },
		marks = { 1, 1, 6, 8, 15, 10, 17, 11, 11, 14, 14, 13 },
		face = { brows = 19, bridge = 14, chinWidth = 15, lowerFace = 7, neck = 14, girth = 15 },
		groom = { opening = 14, front = 124, width = 133 },
	},
	[1997] = { -- Ronaldo. Uniform cropped hair, rounded temples, young full face.
		cm = 183,
		kg = 77,
		shirt = "2249A2",
		trim = "131623",
		number = 10,
		skin = "BE8058",
		hair = "261B17",
		iris = 1,
		cut = { "b", 41, 65, 2, "classic" },
		marks = { 1, 1, 4, 10, 13, 9, 17, 13, 14, 17, 17, 15 },
		face = { ear = 15, lowerFace = 10, bridge = 8, brows = 14, neck = 13 },
		groom = { opening = 41, front = 89, density = 54 },
	},
	[2004] = { -- Henry. Long jaw, fine stubble and a very short shadow.
		cm = 188,
		kg = 82,
		shirt = "AD243B",
		trim = "F4F2ED",
		number = 14,
		skin = "94593D",
		hair = "271D19",
		iris = 2,
		cut = { "b", 36, 58, 1, "classic" },
		marks = { 4, 2, 4, 18, 12, 15, 11, 9, 13, 15, 15, 16 },
		face = { ear = 10, chinWidth = 10, opening = 8, lowerFace = 17, girth = 7 },
		groom = { opening = 74, front = 80, density = 42 },
	},
	[1974] = { -- Cruyff. Narrow cheeks and loose, swept-back lengths.
		cm = 178,
		kg = 68,
		shirt = "E86828",
		trim = "242733",
		number = 14,
		skin = "D39C7D",
		hair = "5B3926",
		iris = 3,
		cut = { "l", 124, 101, -54, "classic" },
		marks = { 1, 1, 3, 15, 7, 14, 9, 10, 10, 9, 12, 7 },
		face = { bridge = 18, lowerFace = 15, neck = 7, girth = 6, chinWidth = 9 },
		groom = { width = 106, front = 87, tips = "946741" },
	},
	[1999] = { -- Beckham. Loose highlights on a darker parted base.
		cm = 183,
		kg = 75,
		shirt = "BE2933",
		trim = "F9F5E9",
		number = 7,
		skin = "DFA17D",
		hair = "92603B",
		iris = 3,
		cut = { "m", 112, 121, -17, "classic" },
		marks = { 1, 1, 5, 13, 16, 14, 14, 10, 12, 9, 13, 12 },
		face = { bridge = 13, chinWidth = 14, browHeight = 8, neck = 10 },
		groom = { tips = "E3B875", width = 105, front = 104 },
	},
	[1994] = { -- Maldini. Strong brows, narrower orbits and wavy nape.
		cm = 186,
		kg = 81,
		shirt = "2355B6",
		trim = "F9F3DD",
		number = 5,
		skin = "C68764",
		hair = "34241E",
		iris = 5,
		cut = { "l", 145, 117, -28, "classic" },
		marks = { 2, 1, 6, 15, 17, 14, 15, 10, 11, 10, 12, 9 },
		face = { bridge = 16, chinWidth = 16, browHeight = 6, brows = 17, lowerFace = 14 },
		groom = { width = 110, front = 92, tips = "634233" },
	},
	[1992] = { -- Koeman. Wide brow, broad chin and short golden brush.
		cm = 181,
		kg = 82,
		shirt = "F07526",
		trim = "244584",
		number = 4,
		skin = "E0A583",
		hair = "C89A59",
		iris = 6,
		cut = { "7", 90, 119, 43, "classic" },
		marks = { 1, 1, 2, 10, 18, 12, 17, 9, 12, 13, 12, 8 },
		face = { ear = 10, lowerFace = 10, chinWidth = 18, girth = 15, neck = 15 },
		groom = { width = 110, front = 95, tips = "E6C586" },
	},
}

function museum.build(model, record)
	local a = studies[record.year]
	local year = record.year
	local exhibit = {
		finishFeatures = function(t)
			finish(year, t)
		end,
	}
	if year ~= 1997 and year ~= 2004 then
		exhibit.roots = function(angle)
			return hair.roots(year, angle)
		end
		if year ~= 2000 then
			exhibit.hairSurface = function(head, t, f, base)
				hair.finish(head, t, f, year, base)
			end
		end
	end
	local cut = a.cut
	local m = a.marks
	local look = sculpt(
		"Exhibit" .. record.year,
		record.name,
		record.country,
		a.cm,
		a.kg,
		a.skin,
		a.hair,
		a.iris,
		cut[1],
		cut[2],
		cut[3],
		cut[4],
		cut[5],
		m[1],
		m[2],
		m[3],
		m[4],
		m[5],
		m[6],
		m[7],
		m[8],
		m[9],
		m[10],
		m[11],
		m[12],
		{ face = a.face, hair = a.groom, sculpture = exhibit }
	)
	geometry.sculpture({
		id = "Millésime" .. record.year,
		name = record.name,
		number = a.number,
		color = Color3.fromHex(a.shirt),
		accent = Color3.fromHex(a.trim),
		kit = 1,
		foot = "D",
		previewLook = look,
	}, model)
end

function museum.fit(model)
	-- Apply the initial clothing fit after asynchronous mesh assignment.
	tailor.update(model)
end

function museum.frame(camera, model, view)
	local head = model:FindFirstChild("Tête")
	if not head then
		return
	end
	local scale = model:GetScale()
	local target = head.Position - Vector3.yAxis * (0.095 * scale)
	local height = (if view == 3 then 1.36 elseif view == 2 then 1.18 else 1.04) * scale
	local angle = if view == 2 then 40 elseif view == 3 then 87 else 0
	if view == 4 then
		target = Vector3.yAxis * (head.Position.Y + 0.39 * scale) * 0.5
		height = (target.Y + 0.12 * scale) * 2
		angle = 12
	end
	if view == 3 then
		target += Vector3.new(0, 0, if model.Name == "Millésime2005" then 0.092 else 0.036) * scale
	end
	local distance = 0.5 * height / math.tan(math.rad(camera.FieldOfView / 2))
	local facing = Vector3.new(math.sin(math.rad(angle)), 0.02, -math.cos(math.rad(angle))).Unit
	camera.CFrame = CFrame.lookAt(target + facing * distance, target)
end

return table.freeze(museum)
