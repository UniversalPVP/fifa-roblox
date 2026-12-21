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
		target = Vector3.new(0.25, 1.87, 44.0),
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
	Legends = "Tunnel",
	Career = "Tactics",
	PlayerCareer = "Locker",
	Tactics = "Gallery",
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

-- Aim the world camera through the transparent portrait area of the actual page.
-- Off-axis framing keeps the horizon level even in the stacked mobile layout.
function Cameras.closeup(ground, scale)
	local focus = ground + Vector3.yAxis * (2.98 * scale)
	local eye = focus + Vector3.new(0.25, 0.06, -1).Unit * 4.65
	return CFrame.lookAt(eye, focus), 39, focus
end

function Cameras.portrait(ground, scale, aperture, screen, isTeam, drift, lateral, view)
	local viewport = screen.Max - screen.Min
	local center = aperture.AbsolutePosition - screen.Min + aperture.AbsoluteSize * 0.5
	local height = math.clamp(aperture.AbsoluteSize.Y / math.max(1, viewport.Y), 0.06, 0.8)
	-- The stacked career page has room for a bust; its arrival shot still shows the whole player.
	local bust = isTeam or height < 0.24
	-- Reserve headroom for the tallest hairstyle and for breathing. The
	-- team photo is shorter than the locker aperture in portrait mode.
	local focusHeight = if not bust then 2.07 elseif isTeam then 3.425 else 3.49
	if view then
		focusHeight = 2.12 + 1.38 * view.distance
	end
	local subject = ground + Vector3.yAxis * (focusHeight * scale)
	local narrow = bust and viewport.X < viewport.Y
	local distance = if narrow then 11.6 elseif isTeam then 8.5 else 8.8
	local span = if bust then 1.69 else 4.56
	if view then
		distance = if bust then 11.45 - 4.85 * view.distance else 6.9 - 3.3 * view.distance
		local full = if bust then 5.12 else 4.86
		span = (full - (full - 1.01) * view.distance)
			* math.max(1, 0.57 * aperture.AbsoluteSize.Y / math.max(1, aperture.AbsoluteSize.X))
	end
	local fov = math.clamp(
		math.deg(2 * math.atan(span * scale / (2 * distance * height))),
		if view then 10 else 36,
		-- Short portrait cards need a wider lens, moving the camera back would cross the corridor wall.
		if view then 114 elseif narrow and isTeam then 104 elseif narrow then 82 else 67
	)
	local tangent = math.tan(math.rad(fov * 0.5))
	local x = (2 * center.X - viewport.X) / math.max(1, viewport.Y) * tangent
	local y = (1 - 2 * center.Y / math.max(1, viewport.Y)) * tangent
	local axis = CFrame.lookAt(Vector3.zero, Vector3.new(-0.10 + drift * 0.007, -0.035, 1))
	local track = axis:VectorToWorldSpace(Vector3.new(-x, -y, 1) * distance)
	local eye = subject
		+ Vector3.new(
			-- A wide off-axis crop can otherwise see the back of a speaker's head.
			if isTeam then lateral + drift * 0.045 elseif bust then -0.5 else math.clamp(track.X, -5, 5),
			if bust then 0.04 else math.clamp(subject.Y + track.Y, 1.40, 5.55) - subject.Y,
			math.clamp(track.Z, if narrow then -12.0 else -10.0, -6.7)
		)
	if view then
		eye = subject + Vector3.new(0, math.sin(view.pitch), -math.cos(view.pitch)) * distance
	end
	local d = (subject - eye).Unit
	local pitch = math.asin(math.clamp(d.Y * math.sqrt((1 + x * x + y * y) / (1 + y * y)), -1, 1)) - math.atan(y)
	local yaw = math.atan2(-d.X, -d.Z) - math.atan2(-x, math.cos(pitch) - y * math.sin(pitch))
	return CFrame.new(eye) * CFrame.fromOrientation(pitch, yaw, 0), fov, subject
end

-- In portrait, the bottom half is occupied by the fixture. Aim the lens at
-- the free band rather than putting the header across the player's eyes.
function Cameras.cover(ground, opening, aspect, scale, drift)
	local height = math.clamp(opening.Y - opening.X, 0.11, 0.5)
	local center = math.clamp(opening.X + height * 0.45, 0.13, 0.62)
	local target = ground + Vector3.yAxis * (3.40 * scale)
	local span = math.max(1.91 / height, 2.45 / math.max(aspect, 0.1))
	local distance = math.max(7.7, span * 0.89)
	local tangent = span / (2 * distance)
	local eye = target + Vector3.new(0.236 + drift * 0.013, 0.012, -1).Unit * distance * scale
	local pitch = -math.atan((1 - 2 * center) * tangent)
	local frame = CFrame.lookAt(eye, target) * CFrame.Angles(pitch, 0, 0)
	return frame, math.deg(2 * math.atan(tangent)), target
end

function Cameras.frame(shot, origin, ground, aspect, drift, breath, pointer, fieldBottom, playerScale)
	local compact = math.clamp((1.07 - aspect) / 0.28, 0, 1)
	compact = compact * compact * (3 - 2 * compact)
	if shot == "Pitch" then
		-- A longer lens avoids looking up the nose or enlarging the boots.
		-- Preserve the portrait crop on narrow layouts and leave the touch rail clear.
		local size = math.clamp(playerScale or 1, 0.89, 1.12)
		local fov = 29 + compact * 16
		local distance = 11.13 * size + math.clamp((1.59 - aspect) * 4.4, 0, 1.9)
		distance += (12.92 - distance) * compact
		-- Keep the boots and the ball above the touch rail. Moving back alone
		-- would put the head too low, so reframe around the free vertical span.
		local crop = math.clamp(0.864 - (fieldBottom or 1), 0, 0.22)
		distance *= 1 + 0.99 * crop
		local wideOffset = math.clamp(0.104 + aspect * 0.011, 0.113, 0.133)
		local offset = wideOffset + (0.225 - wideOffset) * compact
		local span = math.tan(math.rad(fov / 2)) * distance * math.min(aspect, 3.2) * 2
		local x = ground.X + span * offset + drift * 0.066
		local eyeHeight = 2.45 * size + compact * (2.02 - 2.45 * size)
		local eye =
			Vector3.new(x + pointer.X * 0.15, eyeHeight + breath * 0.054, ground.Z - distance - drift * 0.085)
		local target = Vector3.new(
			x + drift * 0.035 - pointer.X * 0.09,
			2.09 * size * (1 - compact) - compact * 0.14 + pointer.Y * 0.09 - crop * 4.55,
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
