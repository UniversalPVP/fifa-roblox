local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")

local Travel = require(script.Parent.MenuCameraTravel)
local Cast = require(script.Parent.MenuClubCast)
local Cameras = require(script.Parent.MenuClubCameras)
local Gallery = require(script.Parent.MenuClubGallery)
local Rooms = require(script.Parent.MenuClubRooms)
local MenuPlayer = require(script.Parent.MenuPlayer)
local lineup = require(script.Parent.MenuLineup)
local Venue = require(script.Parent.MenuVenue)

local MenuScene = {}
MenuScene.__index = MenuScene

local Palette = require(script.Parent.MenuPalette)
local sceneInk = Palette.pine
local ground = Venue.origin + Venue.playerPosition
local playerOrientation = CFrame.lookAt(ground, ground + Vector3.new(0.45, 0, -1))
local dusk = {
	ClockTime = 17.85,
	Brightness = 2.35,
	ExposureCompensation = -0.09,
	Ambient = Color3.fromRGB(101, 109, 125),
	OutdoorAmbient = Color3.fromRGB(114, 132, 150),
	EnvironmentDiffuseScale = 0.46,
	EnvironmentSpecularScale = 0.22,
}

local function trainingRoute(time: number): CFrame
	local angle = time * 0.59
	local position = Venue.origin + Vector3.new(-1.6 + math.cos(angle) * 3.35, 0.015, 21 + math.sin(angle) * 3.1)
	local direction = Vector3.new(-math.sin(angle) * 3.35, 0, math.cos(angle) * 3.1)
	return CFrame.lookAt(position, position + direction)
end

local function layer(parent, name, transparency)
	local result = Instance.new("Frame")
	result.Name = name
	result.Size = UDim2.fromScale(1, 1)
	result.BackgroundColor3 = sceneInk
	result.BackgroundTransparency = transparency
	result.BorderSizePixel = 0
	result.Interactable = false
	result.Parent = parent
	return result
end

local function shade(frame, rotation, points)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = rotation
	gradient.Transparency = NumberSequence.new(points)
	gradient.Parent = frame
end

function MenuScene.new(parent)
	local canvas = layer(parent, "ArrierePlan", 1)
	local surround = layer(canvas, "OmbreNavigation", 0)
	shade(surround, 0, {
		NumberSequenceKeypoint.new(0, 0.12),
		NumberSequenceKeypoint.new(0.32, 0.13),
		NumberSequenceKeypoint.new(0.51, 0.84),
		NumberSequenceKeypoint.new(0.66, 1),
		NumberSequenceKeypoint.new(0.723, 0.92),
		NumberSequenceKeypoint.new(0.77, 0.065),
		NumberSequenceKeypoint.new(1, 0.06),
	})
	-- Keep the grass and the kit neutral in the open centre of the composition.
	surround.BackgroundColor3 = Color3.new(1, 1, 1)
	surround.UIGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Palette.pine),
		ColorSequenceKeypoint.new(0.48, Palette.turf),
		ColorSequenceKeypoint.new(0.78, Palette.pine),
		ColorSequenceKeypoint.new(1, Palette.pine:Lerp(Palette.turf, 0.38)),
	})
	local edges = layer(canvas, "OmbreVerticale", 0)
	shade(edges, 90, {
		NumberSequenceKeypoint.new(0, 0.54),
		NumberSequenceKeypoint.new(0.18, 0.98),
		NumberSequenceKeypoint.new(0.67, 1),
		NumberSequenceKeypoint.new(0.87, 0.62),
		NumberSequenceKeypoint.new(1, 0.23),
	})
	local venue, flags = Venue.new()
	local ball = venue:FindFirstChild("Ballon de présentation")
	local player = MenuPlayer.new(canvas, { parent = venue, transform = playerOrientation, ball = ball })
	local academyPlayer = MenuPlayer.new(canvas, {
		parent = venue,
		transform = trainingRoute(0),
		name = "Joueur à l’échauffement",
		route = trainingRoute,
	})
	academyPlayer:setKit(Color3.fromRGB(42, 115, 111), Color3.fromRGB(213, 230, 211))
	local warmupSpot = Venue.origin + Vector3.new(1.45, 0.015, 14.4)
	local warmup = MenuPlayer.new(canvas, {
		parent = venue,
		transform = CFrame.lookAt(warmupSpot, warmupSpot + Vector3.new(-0.49, 0, -1)),
		name = "Joueur aux étirements",
		role = "Warmup",
		seed = 41,
	})
	warmup:setKit(Color3.fromRGB(42, 115, 111), Color3.fromRGB(213, 230, 211))
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Name = "AtmosphereAccueil"
	atmosphere.Color = Color3.fromRGB(175, 198, 208)
	atmosphere.Decay = Color3.fromRGB(175, 146, 122)
	atmosphere.Density, atmosphere.Offset, atmosphere.Haze, atmosphere.Glare = 0.26, 0.10, 1.06, 0.065
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "ÉtalonnageAccueil"
	grade.Saturation, grade.Contrast = -0.05, 0.07
	grade.TintColor = Color3.fromRGB(250, 254, 250)
	local bloom = Instance.new("BloomEffect")
	bloom.Name = "HalosAccueil"
	bloom.Intensity, bloom.Threshold, bloom.Size = 0.14, 1.75, 20
	local focus = Instance.new("DepthOfFieldEffect")
	focus.Name = "ProfondeurAccueil"
	focus.FocusDistance, focus.InFocusRadius, focus.FarIntensity = 9.0, 9.5, 0.19
	local lower = layer(canvas, "ContrasteAffiche", 1)
	shade(lower, 90, {
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.405, 1),
		NumberSequenceKeypoint.new(0.51, 0.07),
		NumberSequenceKeypoint.new(1, 0.06),
	})
	local interiorShade = layer(canvas, "ContrasteDesRubriques", 1)
	shade(interiorShade, 0, {
		NumberSequenceKeypoint.new(0, 0.10),
		NumberSequenceKeypoint.new(0.54, 0.55),
		NumberSequenceKeypoint.new(0.74, 0.92),
		NumberSequenceKeypoint.new(1, 0.46),
	})
	-- Shade the overscan of the live squad and compact locker portraits. The world camera
	-- still renders beyond the page, including in the space under the bench.
	local matte = {}
	for i, edge in { "Haut", "Bas", "Gauche", "Droite" } do
		matte[i] = layer(canvas, "MargePortrait" .. edge, 1)
		matte[i].Visible = false
	end
	local blur = Instance.new("BlurEffect")
	blur.Name, blur.Size = "CalmeCoursive", 0
	local self = setmetatable({
		venue = venue,
		flags = flags,
		player = player,
		academyPlayer = academyPlayer,
		warmup = warmup,
		ball = ball,
		atmosphere = atmosphere,
		grade = grade,
		bloom = bloom,
		focus = focus,
		stadiumEffects = {},
		surround = surround.UIGradient,
		buildRoom = 1,
		wideShade = surround.UIGradient.Transparency,
		stackedShade = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.06),
			NumberSequenceKeypoint.new(0.28, 0.8),
			NumberSequenceKeypoint.new(0.48, 1),
			NumberSequenceKeypoint.new(0.76, 1),
			NumberSequenceKeypoint.new(1, 0.55),
		}),
		lower = lower,
		interiorShade = interiorShade,
		matte = matte,
		matteWeight = 0,
		canvas = canvas,
		blur = blur,
		travel = Travel.new(Venue.origin),
		cast = Cast.new(venue),
		time = 0,
		ambientSample = 0,
		pointer = Vector2.zero,
		shot = "Pitch",
	}, MenuScene)
	local stadiumConnection = Lighting.ChildAdded:Connect(function(effect)
		if self.visible then
			self:suspendStadiumEffect(effect)
		end
	end)
	local staging = RunService.Heartbeat:Connect(function(dt)
		if self.visible then
			self:prepare(dt)
		end
	end)
	canvas.Destroying:Once(function()
		staging:Disconnect()
		stadiumConnection:Disconnect()
		self:setVisible(false)
		if self.ball and not self.ball.Parent then
			self.ball:Destroy()
		end
		venue:Destroy()
		atmosphere:Destroy()
		grade:Destroy()
		bloom:Destroy()
		focus:Destroy()
		blur:Destroy()
		self.travel.progress:Destroy()
		self.cast:destroy()
	end)
	return self
end

function MenuScene:setSquad(roster, order, number, aperture)
	local previous = self.cast.selected and self.cast.selected.actor
	self.cast:lineup(roster, order, number)
	self.galleryReady = false
	local hero, runner, partner = lineup(roster, order)
	self.player:setActor(hero)
	self.academyPlayer:setActor(runner)
	self.warmup:setActor(partner)
	self.teamAperture = aperture
	if self.shot == "Gallery" and self.detail and self.cast.selected.actor ~= previous then
		self.pendingMove = not self.reducedMotion
	end
end

function MenuScene:setCareer(actor, aperture)
	self.cast:identity(actor)
	self.lockerReady = false
	self.careerAperture = aperture
end

-- Keep the dark end of the gradient behind the rail, clear of the 3D preview.
function MenuScene:layout(portrait, home, compactCareer, contentTop, fieldBottom, opening)
	self.opening = opening
	self.compactCareer = compactCareer
	self.fieldBottom = fieldBottom
	self.lower.BackgroundTransparency = if home and portrait then 0 else 1
	local gradient = self.surround
	gradient.Rotation = 0
	if portrait and not home then
		local edge = math.clamp(contentTop, 0.1, 0.76)
		gradient.Rotation = 90
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.16),
			NumberSequenceKeypoint.new(edge, 0.035),
			NumberSequenceKeypoint.new(edge + 0.08, 1),
			NumberSequenceKeypoint.new(0.90, 1),
			NumberSequenceKeypoint.new(1, 0.17),
		})
	elseif opening then
		gradient.Transparency = self.stackedShade
		local edge = math.clamp(opening.Y, 0.1, 0.88)
		self.lower.UIGradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(edge - 0.07, 1),
			NumberSequenceKeypoint.new(edge + 0.027, 0.095),
			NumberSequenceKeypoint.new(1, 0.06),
		})
	elseif compactCareer then
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.46),
			NumberSequenceKeypoint.new(0.09, 1),
			NumberSequenceKeypoint.new(0.26, 1),
			NumberSequenceKeypoint.new(0.58, 0.64),
			NumberSequenceKeypoint.new(0.77, 0.065),
			NumberSequenceKeypoint.new(1, 0.06),
		})
	else
		gradient.Transparency = self.wideShade
	end
end

function MenuScene:show(pageKey: string, reducedMotion: boolean): string
	local shot = Cameras.shotFor(pageKey)
	if shot ~= self.shot or reducedMotion ~= self.reducedMotion then
		local changed = shot ~= self.shot
		self.travel:cancel()
		self.rushAtCut = self.rush or 0
		self.pendingMove = changed and self.visible and self.lastFrame ~= nil and not reducedMotion
		self.showcase = self.pendingMove
		self.idleBudget = 0
		self.castSlot = not self.pendingMove
		self.hold, self.closeup = nil, false
		self.shot, self.reducedMotion = shot, reducedMotion
		self.detail = not self.pendingMove
	end
	return Cameras.label(shot)
end

function MenuScene:waitingForTactics(): boolean
	return self.shot == "Tactics" and self.showcase == true
end

-- Camera projection uses the full surface, even on a device with a notch.
-- Gui controls and WorldToViewportPoint are relative to the safe viewport.
function MenuScene:screenBounds()
	local origin, extent = self.canvas.AbsolutePosition, self.canvas.AbsoluteSize
	if origin ~= self.screenOrigin or extent ~= self.screenExtent then
		self.screenOrigin, self.screenExtent = origin, extent
		self.screenRect = GuiService:GetInsetArea(Enum.ScreenInsets.None)
	end
	return self.screenRect
end

function MenuScene:frame(viewport, drift, breath)
	local aspect = viewport.X / math.max(viewport.Y, 1)
	local team = self.shot == "Gallery"
	local marking = if team then self.cast.selected else self.cast.career
	local aperture = if team then self.teamAperture else self.careerAperture
	local scale = if marking and marking.rig then marking.rig.scale else 1
	local view = not team and marking and marking.actor and marking.actor.fitting
	if view and self.shot == "Locker" and aperture and aperture.AbsoluteSize.Y > 0 then
		local speed = if self.reducedMotion
			then 1
			else 1 - math.exp(-math.min(os.clock() - (view.last or os.clock()), 0.08) * 19)
		view.last = os.clock()
		view.distance += (view.zoom - view.distance) * speed
		view.rotation += (view.angle - view.rotation) * speed
		view.pitch += (view.elevation - view.pitch) * speed
		return Cameras.portrait(marking.position, scale, aperture, self:screenBounds(), false, 0, 0, view)
	end
	if self.closeup and team and marking then
		return Cameras.closeup(marking.position, scale)
	end
	if
		self.detail
		and (team or self.shot == "Locker")
		and marking
		and aperture
		and aperture.AbsoluteSize.Y > 0
	then
		return Cameras.portrait(
			marking.position,
			scale,
			aperture,
			self:screenBounds(),
			team,
			drift,
			if team then (2 - (table.find(self.cast.group, marking) or 2)) * 2.08 else 0
		)
	end
	local hero = self.player.rig
	local size = if hero then hero.scale else 1
	if self.shot == "Pitch" and self.opening then
		return Cameras.cover(ground, self.opening, aspect, size, drift)
	end
	return Cameras.frame(self.shot, Venue.origin, ground, aspect, drift, breath, self.pointer, self.fieldBottom, size)
end

function MenuScene:suspendStadiumEffect(effect: Instance)
	if effect:GetAttribute("StadiumEffect") == true then
		table.insert(self.stadiumEffects, effect)
		effect.Parent = nil
	end
end

function MenuScene:setVisible(visible: boolean)
	if self.visible == visible then
		return
	end
	self.visible = visible
	self.venue.Parent = if visible then workspace else nil
	if visible then
		for _, effect in Lighting:GetChildren() do
			self:suspendStadiumEffect(effect)
		end
	end
	self.atmosphere.Parent = if visible then Lighting else nil
	self.grade.Parent = if visible then Lighting else nil
	self.bloom.Parent = if visible then Lighting else nil
	self.focus.Parent = if visible then Lighting else nil
	self.blur.Enabled, self.blur.Size, self.ambientBlur = false, 0, 0
	self.blur.Parent = if visible then Lighting else nil
	if visible then
		self.matchLighting = {}
		for property, value in dusk do
			self.matchLighting[property] = Lighting[property]
			Lighting[property] = value
		end
	elseif self.matchLighting then
		for property, value in self.matchLighting do
			Lighting[property] = value
		end
		self.matchLighting = nil
	end
	if not visible then
		for _, effect in self.stadiumEffects do
			effect.Parent = Lighting
		end
		table.clear(self.stadiumEffects)
	end
	self.travel:cancel()
	self.rush, self.rushAtCut = 0, 0
	self.lastFrame, self.pendingMove, self.hold, self.showcase = nil, false, nil, false
	self.detail, self.closeup = true, false
	self.player:setVisible(visible, self.reducedMotion == true)
	self.academyPlayer:setVisible(visible, self.reducedMotion == true)
	self.warmup:setVisible(visible, self.reducedMotion == true)
end

local interiors =
	{ Gallery.tunnel, Gallery.concourse, Gallery.reception, Rooms.tactics, Rooms.locker, Gallery.exhibition }

function MenuScene:buildNextRoom()
	local build = interiors[self.buildRoom]
	if not build then
		return false
	end
	self.buildRoom += 1
	build(self.venue)
	return true
end

function MenuScene:prepare(dt)
	local travellingInside = self.shot ~= "Pitch" and self.shot ~= "Overview"
	if not self.lastFrame then
		return
	end
	-- Use any heartbeats before Studio resolves the viewport. The buttons
	-- never wait for geometry. Defer the rest until the GUI has a size.
	if not self.canvas.Parent.Visible then
		self.player:tryLoad()
		return
	end
	if travellingInside then
		if self:buildNextRoom() then
			return
		end
		-- Studio can run several heartbeats between two displayed frames.
		-- Spend a single slot on the requested cast, outside the page switch.
		if not self.castSlot and not self.reducedMotion then
			return
		end
		if self.shot == "Gallery" and not self.galleryReady then
			self.castSlot = false
			self.galleryReady = not self.cast:prepareNext(self.shot)
		elseif self.shot == "Locker" and not self.lockerReady then
			self.castSlot = false
			self.lockerReady = not self.cast:prepareNext(self.shot)
		end
		return
	end
	-- Do not add a room on top of a long startup frame or a new player.
	if self.player:tryLoad() then
		return
	end
	self.spareTime = (self.spareTime or 0) + dt
	if dt > 1 / 30 and self.spareTime < 0.12 then
		return
	end
	self.spareTime = 0
	if self.academyPlayer:tryLoad() or self.warmup:tryLoad() then
		return
	end
	if self:buildNextRoom() then
		return
	end
	-- Only warm the squad after the pitch, hero, training partners and
	-- rooms are ready. Keep the models unparented until the gallery opens.
	if self.shot ~= "Pitch" or self.showcase or self.galleryReady or not self.castSlot then
		self.idleBudget = 0
		return
	end
	if dt > 1 / 45 then
		return
	end
	self.idleBudget = (self.idleBudget or 0) + dt
	if self.idleBudget >= 0.45 then
		self.idleBudget = 0
		self.castSlot = false
		self.galleryReady = not self.cast:prepareNext("Gallery")
	end
end

-- Use screen pixels to follow the aperture even during page easing.
-- Avoid writing to four GUI elements on every frame at rest.
function MenuScene:shadePortrait(alpha)
	local strength = math.round(alpha * 100) / 100
	local window = self.matteWindow
	if not window or strength == 0 then
		if self.matteStrength then
			for _, edge in self.matte do
				edge.Visible = false
			end
			self.matteStrength = nil
		end
		return
	end
	local corner = window.AbsolutePosition - self.canvas.AbsolutePosition
	local size = window.AbsoluteSize
	local extent = self.canvas.AbsoluteSize
	local origin = self.canvas.AbsolutePosition
	if
		corner ~= self.matteCorner
		or size ~= self.matteSize
		or extent ~= self.matteExtent
		or self.matteOrigin ~= origin
	then
		-- Keep the controls within the safe area, but cover the world up to the physical edges.
		local screen = self:screenBounds()
		local before = origin - screen.Min
		local after = screen.Max - origin - extent
		self.matteOrigin = origin
		self.matteCorner, self.matteSize, self.matteExtent = corner, size, extent
		local x, y = math.round(corner.X), math.round(corner.Y)
		local right, bottom = math.round(corner.X + size.X), math.round(corner.Y + size.Y)
		local top, base, left, side = table.unpack(self.matte)
		top.Position = UDim2.fromOffset(-before.X, -before.Y)
		top.Size = UDim2.new(1, before.X + after.X, 0, y + before.Y)
		base.Position = UDim2.fromOffset(-before.X, bottom)
		base.Size = UDim2.new(1, before.X + after.X, 1, after.Y - bottom)
		left.Position = UDim2.fromOffset(-before.X, y)
		left.Size = UDim2.fromOffset(x + before.X, bottom - y)
		side.Position = UDim2.fromOffset(right, y)
		side.Size = UDim2.new(1, after.X - right, 0, bottom - y)
	end
	if strength ~= self.matteStrength then
		self.matteStrength = strength
		for i, edge in self.matte do
			-- The locker sign crosses the logo on shallow screens.
			local cover = if i == 1 and self.matteWindow == self.careerAperture
				then math.min(1, strength / 0.90)
				else strength
			edge.BackgroundTransparency = 1 - cover
			edge.Visible = true
		end
	end
end

function MenuScene:update(dt: number)
	local camera = workspace.CurrentCamera
	if not self.visible or not camera then
		return
	end
	local frameTime = math.min(dt, 0.1)
	local viewport = camera.ViewportSize
	local pointer = Vector2.zero
	if not self.reducedMotion and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		local mouse = UserInputService:GetMouseLocation()
		if mouse.X >= 0 and mouse.Y >= 0 and mouse.X <= viewport.X and mouse.Y <= viewport.Y then
			pointer = Vector2.new(mouse.X / math.max(viewport.X, 1) - 0.5, mouse.Y / math.max(viewport.Y, 1) - 0.5)
		end
	end
	local blend = 1 - math.exp(-frameTime * 3.2)
	self.pointer = if self.reducedMotion then Vector2.zero else self.pointer:Lerp(pointer, blend)
	if not self.reducedMotion then
		self.time += frameTime
		if self.shot == "Pitch" or self.shot == "Overview" or self.shot == "Tunnel" then
			self.ambientSample += dt
			if self.ambientSample >= 1 / 20 then
				self.ambientSample %= 1 / 20
				Venue.animate(self.flags, self.time)
			end
		end
	end
	local angle = if self.reducedMotion then 0 else self.time * math.pi / 25
	local frame, fov, focusPoint = self:frame(viewport, math.sin(angle), math.sin(angle * 0.74))
	self.castSlot = not (self.pendingMove and self.showcase)
	if self.pendingMove and self.lastFrame then
		self.travel:start(self.lastFrame, self.lastFov, self.lastFocus, frame, self.closeup or self.detail)
		self.pendingMove = false
	end
	if self.travel.tween then
		frame, fov, focusPoint = self.travel:sample(frame, fov, focusPoint, dt)
	end
	local portrait = self.shot == "Gallery" or self.shot == "Locker"
	if not self.travel.tween and self.showcase then
		if portrait and not self.detail then
			self.hold = (self.hold or 0) + dt
			if self.hold >= 0.08 then
				if self.shot == "Gallery" and not self.closeup then
					self.closeup = true
				else
					self.closeup, self.detail = false, true
				end
				self.pendingMove, self.hold = true, nil
			end
		else
			self.showcase = false
		end
	end
	-- Keyboard and controller users can already edit the page while the
	-- camera is travelling. Keep the 3D cutout covered until its subject
	-- is framed. The camera sample owns the fade, including reversals.
	local target = 0
	if portrait then
		local window = if self.shot == "Gallery" then self.teamAperture else self.careerAperture
		if window then
			local progress = if not self.showcase
				then 1
				elseif not self.detail or self.pendingMove then 0
				elseif self.travel.tween then math.clamp((self.travel.fraction - 0.62) / 0.38, 0, 1)
				else 1
			local alpha = progress * progress * (3 - 2 * progress)
			if self.shot == "Gallery" or self.compactCareer then
				self.matteWindow = window
				local opacity = if self.shot == "Locker" then 0.9 elseif viewport.X < viewport.Y then 0.95 else 0.84
				target = alpha * opacity
			end
			if window.BackgroundTransparency ~= alpha then
				window.BackgroundTransparency = alpha
			end
		end
	end
	local matteRate = if self.reducedMotion then 1 else 1 - math.exp(-frameTime * 28)
	if target > 0 or self.matteWeight > 0 then
		self.matteWeight += (target - self.matteWeight) * matteRate
		if math.abs(target - self.matteWeight) < 0.001 then
			self.matteWeight = target
		end
		self:shadePortrait(self.matteWeight)
	end
	local position = frame.Position - Venue.origin
	local outdoors = position.Z < 49
	self.player:setVisible(outdoors, self.reducedMotion == true)
	self.academyPlayer:setVisible(outdoors, self.reducedMotion == true)
	self.player:update(dt)
	self.academyPlayer:update(dt)
	self.warmup:setVisible(outdoors, self.reducedMotion == true)
	self.warmup:update(dt)
	-- A direct cut (reduced motion) must never expose an unfinished room.
	if self.shot ~= "Pitch" and self.shot ~= "Overview" and (not self.travel.tween or position.Z > 28) then
		while self.buildRoom <= #interiors do
			self:buildNextRoom()
		end
	end
	self.cast:update(dt, position, self.reducedMotion, self.shot)
	local shadeTarget = if self.shot == "Pitch" or self.showcase
		then 1
		elseif self.shot == "Tactics" then 0.37
		else 0.68
	local rate = if self.reducedMotion then 1 else 1 - math.exp(-dt * 9)
	self.interiorShade.BackgroundTransparency += (shadeTarget - self.interiorShade.BackgroundTransparency) * rate
	self.focus.Enabled = outdoors
	local focusHome = self.shot == "Pitch" and not self.travel.tween
	local wanted = if focusHome then (frame.Position - focusPoint).Magnitude else 9
	if self.focusHome ~= focusHome then
		self.focusHome = focusHome
		self.focus.InFocusRadius = if focusHome then 1.75 else 9.5
		self.focus.FarIntensity = if focusHome then 0.28 else 0.19
		self.focus.NearIntensity = 0
	end
	if math.abs(self.focus.FocusDistance - wanted) > 0.1 then
		self.focus.FocusDistance = wanted
	end
	local blur = if self.shot == "Concourse" then 4.5 else 0
	self.ambientBlur = (self.ambientBlur or 0) + (blur - (self.ambientBlur or 0)) * rate
	if math.abs(self.ambientBlur - blur) < 0.05 then
		self.ambientBlur = blur
	end
	-- Only blur the 3D world. Use the same eased travel sample as the camera:
	-- no delayed effect survives a route change or a reduced-motion request.
	local rush = 0
	if self.travel.tween and not self.reducedMotion then
		rush = math.sin(math.pi * self.travel.fraction) ^ 2 * math.clamp((self.travel.length - 8) / 55, 0, 1)
	end
	if self.travel.tween then
		rush += (self.rushAtCut or 0) * math.max(0, 1 - self.travel.elapsed / 0.11) ^ 2
	end
	self.rush = math.min(1, rush)
	self.blur.Size = if self.reducedMotion then 0 else self.ambientBlur + 12 * self.rush
	self.blur.Enabled = self.blur.Size > 0.05
	self.lastFrame, self.lastFov, self.lastFocus = frame, fov, focusPoint
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = frame
	camera.Focus = CFrame.new(focusPoint)
	camera.FieldOfView = fov + 4 * self.rush
end

return MenuScene
