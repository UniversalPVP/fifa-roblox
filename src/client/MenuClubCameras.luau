local Cameras = {}

-- Each eye and target is local to the same building, in studs.
-- The offsets give the scenery a reading area beside the menu content.
local shots = {
	Overview = {
		label = "TERRAIN D’ENTRAÎNEMENT",
		eye = Vector3.new(11, 8.0, -20.5),
		target = Vector3.new(5, 2.0, 23.5),
		fov = 51,
		offset = 0.08,
	},
	Tunnel = {
		label = "TUNNEL",
		eye = Vector3.new(-0.25, 3.55, 63.65),
		target = Vector3.new(0.25, 3.4, 44.0),
		fov = 50,
		offset = 0.09,
	},
	Tactics = {
		label = "SALLE TACTIQUE",
		eye = Vector3.new(-42.6, 4.0, 76.1),
		target = Vector3.new(-33.8, 3.8, 89.7),
		fov = 52,
		offset = -0.02,
	},
	Locker = {
		label = "VESTIAIRE",
		eye = Vector3.new(26.8, 3.8, 75.2),
		target = Vector3.new(35.2, 3.6, 89.7),
		fov = 53,
		offset = 0.07,
	},
	Gallery = {
		label = "GALERIE DES JOUEURS",
		eye = Vector3.new(2.2, 3.8, 75.4),
		target = Vector3.new(-1.85, 2.65, 86.2),
		fov = 49,
		offset = 0.085,
	},
	Concourse = {
		label = "COURSIVE DU CLUB",
		eye = Vector3.new(-12.0, 3.35, 67.23),
		target = Vector3.new(5.4, 3.25, 70.40),
		fov = 54,
		offset = 0.022,
	},
}

local pages = {
	Match = "Pitch",
	MatchSetup = "Tunnel",
	Career = "Tactics",
	PlayerCareer = "Gallery",
	Tactics = "Locker",
	Academy = "Overview",
	FreeArena = "Overview",
	Stats = "Overview",
	Settings = "Concourse",
	Controls = "Concourse",
}

function Cameras.shotFor(page: string): string
	return pages[page] or "Pitch"
end

function Cameras.label(shot: string): string
	return if shot == "Pitch" then "CENTRE DU MÉRIDIEN" else shots[shot].label
end

function Cameras.frame(shot, origin, ground, aspect, drift, breath, pointer)
	local compact = math.clamp((1.07 - aspect) / 0.28, 0, 1)
	compact = compact * compact * (3 - 2 * compact)
	if shot == "Pitch" then
		local fov = 42 + compact * 3
		local distance = 7.7 + math.clamp((1.55 - aspect) * 3.2, 0, 1.42) + compact * 2.52
		local wideOffset = math.clamp(0.149 + aspect * 0.017, 0.168, 0.187)
		local offset = wideOffset + (0.225 - wideOffset) * compact
		local span = math.tan(math.rad(fov / 2)) * distance * math.min(aspect, 3.2) * 2
		local x = ground.X + span * offset + drift * 0.12
		local eye = Vector3.new(x + pointer.X * 0.21, 2.02 + breath * 0.072, ground.Z - distance - drift * 0.16)
		local target = Vector3.new(
			x + drift * 0.065 - pointer.X * 0.22,
			1.76 - compact * 1.44 + pointer.Y * 0.18,
			ground.Z + 0.45
		)
		return CFrame.lookAt(eye, target), fov, ground + Vector3.yAxis * 2.10
	end

	local composition = shots[shot]
	local eye, target = composition.eye + origin, composition.target + origin
	local camera = CFrame.lookAt(eye, target)
	local fov = composition.fov + compact * 10
	local distance = (target - eye).Magnitude
	local span = math.min(math.tan(math.rad(fov / 2)) * distance * math.min(aspect, 2.24) * 2, 28)
	local pan = span * composition.offset * (1 - 0.85 * compact)
	local sway = camera.RightVector * (drift * 0.19 + pointer.X * 0.13 - pan)
	local bob = Vector3.yAxis * breath * 0.055
	return CFrame.lookAt(eye + sway + bob, target + sway * 0.91 + Vector3.yAxis * pointer.Y * 0.12), fov, target
end

return table.freeze(Cameras)
