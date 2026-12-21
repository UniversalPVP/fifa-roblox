local Geometry = require(script.Parent.FootballerFaceGeometry)
local Tailor = require(script.Parent.GarmentMesh)
local Hair = require(script.Parent.FootballerHair)
local Motion = require(game:GetService("ReplicatedStorage").PleinAxe.HairMotion)
local Face = {}
local factor = 0.638
local v = Vector3.new
local poses = {
	-- lid, arch, brow head, jaw, smile
	focus = { 0, 0, -0.002, 0, 0 },
	portrait = { 0.085, 0.001, -0.001, -0.001, 0.008 },
	windup = { 0.105, -0.004, -0.009, -0.001, -0.004 },
	effort = { 0.145, -0.003, -0.007, -0.023, -0.002 },
	disappointed = { 0.16, 0.002, 0.013, -0.004, -0.009 },
	satisfied = { 0.115, 0.003, 0.001, -0.018, 0.014 },
	protest = { -0.06, 0.015, 0.011, -0.029, -0.003 },
}

local shared = game:GetService("ReplicatedStorage").PleinAxe
local dress = require(shared.PortraitFibreMaterial)
local portraitSkin = require(shared.PortraitSkin)

function Face.finishSkin(part)
	dress(part, false)
end

local faces = setmetatable({}, { __mode = "k" })
local function data(head)
	local value = faces[head]
	if value and value.detail.Parent == head and value.relief.Parent == head then
		return value
	end
	local seed = head:GetAttribute("FaceSeed")
	local expression = head:FindFirstChild("Expression")
	local lines = head:FindFirstChild("Paupières et lèvres")
	if not (seed and expression and lines) then
		return nil
	end
	local model = head:FindFirstAncestorOfClass("Model")
	local scale = factor * (if model then model:GetScale() else 1)
	local bones = {}
	for _, part in { expression, lines } do
		for _, bone in part.Base:GetChildren() do
			local name = bone.Name
			bones[name] = bones[name] or {}
			table.insert(bones[name], bone)
		end
	end
	value = {
		bones = bones,
		seed = seed,
		scale = scale,
		opening = head:GetAttribute("Opening") or 1,
		pose = table.clone(poses.focus),
		gaze = Vector3.zero,
		detail = expression,
		relief = lines,
	}
	faces[head] = value
	return value
end

local function move(face, name, offset)
	if face[name] == offset then
		return
	end
	face[name] = offset
	local frame = CFrame.new(offset * face.scale)
	for _, bone in face.bones[name] do
		bone.Transform = frame
	end
end
local function smooth(value: number): number
	local t = math.clamp(value, 0, 1)
	return t * t * (3 - 2 * t)
end

local function blink(clock: number, seed: number): number
	local period = 2.8 + (seed % 17) * 0.105
	local offset = clock + (seed % 37) * 0.17
	local cycle = math.floor(offset / period)
	local t = offset % period - 0.62 - 0.31 * math.sin(cycle * 1.7)
	return if t < 0.059 then smooth(t / 0.059) else 1 - smooth((t - 0.059) / 0.108)
end

function Face.expression(head: BasePart, mood: string?)
	local valid = if mood and poses[mood] then mood else "focus"
	if head:GetAttribute("FaceExpression") ~= valid then
		head:SetAttribute("FaceExpression", valid)
	end
end

function Face.step(head, clock, dt, worldTarget, still, play)
	local face = data(head)
	if not face or face.detail.Transparency == 1 then
		return
	end
	local reset = play and (play.reset or still)
	Motion.step(face, head, clock, dt, still or reset)
	local target = poses[if play then play.mood else head:GetAttribute("FaceExpression")] or poses.focus
	local p = face.pose
	if reset then
		-- Never carry a smile, closed eye or gaze through a cut or a LOD switch.
		for i, value in poses.focus do
			p[i] = value
		end
		face.last, face.gaze, face.relax = nil, Vector3.zero, 0
		if still then
			target = poses.focus
		end
	end
	if target ~= face.last or face.changed or still ~= face.still then
		face.last, face.changed, face.still = target, false, still
		local weight = if still then 1 else 1 - math.exp(-dt * (if target == poses.windup then 26 else 16))
		local jawWeight = if play and play.running and not still then 1 - math.exp(-5 * dt) else weight
		for i, y in target do
			p[i] += (y - p[i]) * (if i == 4 then jawWeight else weight)
			if math.abs(p[i] - y) > 0.0001 then
				face.changed = true
			end
		end
	end
	local shut = if still then 0 else blink(clock, face.seed)
	-- The idle breath remains available for menus and scrubbable replays.
	-- In a match the chest drives the mouth on the way out of a sprint.
	local seed = face.seed
	local phase = clock + (seed % 89) * 0.141
	local relax = if still
		then 0
		else (face.relax or 0) + ((if target == poses.focus or target == poses.portrait then 1 else 0) - (face.relax or 0)) * (1 - math.exp(
			-11 * dt
		))
	face.relax = relax
	local breath = smooth(0.42 + 0.55 * math.sin(phase * (1.42 + 0.034 * (seed % 9)))) * relax
	local lift = smooth(0.5 + 0.51 * math.sin(phase * 0.86) + 0.22 * math.sin(phase * 2.13)) * relax
	move(face, "Arc", v(0, p[2] + lift * 0.0026, 0))
	move(face, "Interne", v(0, p[3] + lift * 0.0014 - shut * 0.0007, 0))
	local jaw = p[4] - breath * 0.00235
	if play and not still then
		if target == poses.focus then
			local air = play.exhale
			jaw = math.min(jaw, -play.load * (0.010 + 0.012 * air) - 0.0018 * air)
		elseif target == poses.effort and play.running then
			jaw *= 0.91 + 0.09 * math.sin(phase * 3.78)
		elseif target == poses.disappointed then
			-- A short exhale before the lips tighten. Stay inside the rig's range.
			local sigh = smooth(play.moodAge / 0.11) * smooth(1 - (play.moodAge - 0.11) / 0.37)
			jaw = math.min(jaw, -0.014 * sigh)
		end
		jaw = math.clamp(jaw, -0.029, 0)
	end
	move(face, "Levre", v(0, jaw, 0))
	move(face, "Sourire", v(0, p[5] + lift * 0.0022, 0))

	-- Irregular fixation holds, seeded in absolute time for scrubbing.
	local gaze = Vector3.zero
	if not still then
		local beat = math.floor(phase * (0.62 + 0.041 * (seed % 10)) + 0.185 * math.sin(phase * 1.94))
		local fixation = beat * 2.399 + seed % 53
		gaze = v(0.0061 * math.sin(fixation) * math.cos(beat * 0.83), 0.0025 * math.sin(fixation * 1.38), 0)
	end
	if worldTarget and not still then
		local q = head.CFrame:PointToObjectSpace(worldTarget)
		if q.Magnitude > 0.1 and -q.Z > 0.15 * q.Magnitude then
			local unit = q.Unit
			local aim = v(math.clamp(unit.X * 0.021, -0.013, 0.013), math.clamp(unit.Y * 0.012, -0.005, 0.005), 0)
			gaze = if play then gaze:Lerp(aim, play.watch) else aim
		end
	end
	if play and not still then
		if target == poses.satisfied then
			gaze = gaze:Lerp(v(0, 0.0047, 0), 0.81)
		elseif target == poses.disappointed then
			gaze = gaze:Lerp(v(0, -0.005, 0), 0.86)
		end
	end
	face.gaze = if still or (face.gaze - gaze).Magnitude < 0.00002
		then gaze
		else face.gaze:Lerp(gaze, 1 - math.exp(-32 * dt))
	local aperture = p[1] - face.gaze.Y * 4.5
	local lid = aperture + (1 - aperture) * shut
	if face.lid ~= lid then
		move(face, "Haut", v(0, -lid * 0.0195 * face.opening, 0))
		move(face, "Bas", v(0, lid * 0.0135 * face.opening, 0))
		face.lid = lid
	end
	-- Put the catchlight behind both lids for the closed part of a blink.
	local closed = smooth((shut - 0.32) / 0.50)
	move(face, "Regard", face.gaze * (1 - closed) + v(0, 0, 0.016 * closed))
end

local function animated(head, t, label, key, draw, tint)
	local targets = setmetatable({}, {
		__index = function()
			return head
		end,
	})
	local part = Tailor.fit(
		head,
		head,
		"portrait/" .. key .. (if key == "skin" then t.lidKey or t.variant else t.lineKey or t.variant),
		label,
		function(g)
			draw(g, t, factor)
			if key == "skin" then
				portraitSkin.unwrap(g, t, factor)
			end
		end,
		tint,
		Enum.Material.SmoothPlastic,
		1,
		nil,
		targets
	)
	part.CastShadow = false
	-- Keep the vertex palette (pupils, brows, whiskers and lip contours).
	-- A colour map here would replace those colours with a flat material.
	if key == "skin" then
		portraitSkin.apply(part, t)
	elseif t.contour then
		require(script.Parent.CharacterMesh).matte(part)
	elseif t.sculpt then
		part.Material = Enum.Material.Plastic
	end
	part:SetAttribute("PortraitLayer", true)
	return part
end
local function faceSeed(number, name)
	local identity = number
	for i = 1, #name do
		identity = (identity * 33 + string.byte(name, i)) % 65521
	end
	return identity
end

local function facialHair(identity, variant)
	return if variant == 2 or variant == 7
		then 2
		elseif identity % 5 == 1 then 3
		elseif variant == 1 or identity % 3 == 0 then 1
		else 0
end

function Face.startingDesign(profile)
	local hash = faceSeed(profile.number, profile.name)
	local d = require(script.Parent.PlayerDesign).defaults(hash)
	d.beard = 1 + facialHair(hash, d.base)
	d.stache = if d.beard > 1 then 3 else 1
	d.iris = ({ 1, 2, 4, 5 })[(d.base - 1) % 4 + 1]
	return d
end
-- The studio and match variants share the same face but have different
-- hair rigs. Keep the reference scalp rows if the head is reused before
-- the second hair rig is built. No mesh or actor is retained here.
local scalpCache, scalpOrder = {}, {}
local function saveScalp(t)
	local key = t.surfaceKey
	if not key or not t.scalpShell then
		return
	end
	if not scalpCache[key] then
		table.insert(scalpOrder, key)
		if #scalpOrder > 32 then
			scalpCache[table.remove(scalpOrder, 1)] = nil
		end
	end
	scalpCache[key] = t.scalpShell
end
function Face.make(model, torso, actor, driversOnly, portrait)
	local skin, hair = actor.skin, actor.hair
	local plan = actor.hairStyle
	local number = if type(plan) == "number" then actor.number or 0 else actor.index or actor.number or 0
	local identity = faceSeed(number, actor.name or "")
	local style = if portrait
		then portrait.cut
		elseif type(plan) == "number" and plan >= 1 and plan <= 120 and plan % 1 == 0 then plan
		else (identity % 8) + 1
	model:SetAttribute("HairStyle", style)
	local d = actor.morph
	local traits = Geometry.clubHead(identity, d, portrait)
	if not portrait then
		-- Career players use the same jaw, eyelid and beard geometry as the roster.
		-- Include the palette in the key for vertex-coloured features only.
		traits.sculpt = true
		if d then
			traits.fuzz, traits.stache = d.beard, d.stache
		end
		traits.whisker = hair:Lerp(Color3.fromRGB(28, 21, 21), 0.34)
		traits.fade = traits.whisker:Lerp(skin, 0.42)
		traits.lineKey = (traits.lineKey or tostring(traits.variant))
			.. "/career/"
			.. (traits.fuzz or 1)
			.. (traits.stache or 1)
			.. hair:ToHex()
			.. skin:ToHex()
	end
	if not portrait and d and d.hairLift and d.hairLift ~= 11 then
		traits.profileLift = (d.hairLift - 11) * 0.006
		traits.hairKey ..= "/lift" .. d.hairLift
	end
	if not portrait and d then
		Hair.configure(style, traits, d)
	end
	traits.complexion = skin
	local exhibit = portrait and portrait.sculpture

	if portrait and not portrait.baseMorph and not actor.hideHair and not (exhibit and exhibit.hairSurface) then
		Hair.pilot(traits, portrait.uid, style, portrait.sculpture and portrait.recipe)
	end
	-- Changing just the haircut in the gallery must not replace the face
	-- or stamp this crop's shaved roots on a different hairstyle.
	traits.pilotCrop = traits.pilot267 and traits.flow and traits.flow.pilot
	if traits.sections then
		traits.key ..= "/beard/" .. traits.fuzz
	else
		traits.surfaceKey = (traits.surfaceKey or tostring(traits.variant))
			.. "/pigment/"
			.. (traits.whisker or hair):ToHex()
			.. "/"
			.. (traits.fuzz or 1)
			.. "/"
			.. (traits.stache or 1)
			.. "/"
			.. (traits.marks or 1)
	end
	traits.lineKey = (traits.lineKey or tostring(traits.variant)) .. "/@" .. skin:ToHex()
	local variant = traits.variant
	if portrait then
		model:SetAttribute("FaceShape", traits.surfaceKey)
	end

	local beard = if d then d.beard - 1 else facialHair(identity, variant)
	if not portrait then
		model:SetAttribute("FaceShape", variant)
	end
	model:SetAttribute("BeardStyle", beard)
	local head = Instance.new("Part")
	head.Name = "Tête"
	if traits.sculptId then
		head:SetAttribute("SculptId", traits.sculptId)
	elseif traits.sections then
		head:SetAttribute("SculptId", portrait.uid)
	end
	head:SetAttribute("IntegratedNeck", traits.contour ~= nil)
	head:SetAttribute("Opening", traits.open)
	head.Size = v(0.557 * traits.cheek, 0.83, 0.775) * factor
	head.Color = skin
	head.CFrame = torso.CFrame * CFrame.new(0, 0.64, 0) * require(script.Parent.AthletePose).HeadOffset
	head.Transparency, head.CastShadow = 1, false
	head.Anchored, head.CanQuery, head.CanTouch, head.CanCollide = true, false, false, false
	head.Parent = model
	Face.expression(head, "focus")
	if driversOnly then
		return head
	end
	if (traits.sections or traits.tune or traits.sculptId or traits.studied or traits.pilotHair) and not actor.hideHair then
		local roots = if exhibit and exhibit.roots then exhibit.roots else Hair.roots(style, traits)
		if roots then
			-- Hair and scalp now share a single hairline. Colour the shaved part of
			-- the actual head, including the distant mesh, before adding locks.
			traits.hairRoots = roots
			local shaved = traits.fitHair and traits.fitHair.category == "0"
			local clip = traits.fitHair and traits.fitHair.category == "b"
			traits.rootStrength = if shaved
				then 0.058
				elseif clip then (traits.fitHair.density or 0.94)
				elseif style == 13 then 0.68
				else 0.98
			local function channel(base, tint)
				return math.clamp(tint / math.max(base, 0.06), 0.025, 0.97)
			end
			local rootsColor = if traits.pilotHair and traits.pilotHair.roster
				then Color3.fromHex(traits.pilotHair.color)
				else (traits.tune and traits.tune.root) or hair
			-- The strand chart covers the fade only. A full clip has no
			-- opaque crown hiding its upper edge, so avoid a second dark band.
			traits.clipTexture = not traits.pilot267
				and traits.sections ~= nil
				and not shaved
				and not clip
				and not traits.sculptId
				and rootsColor.R < 0.53
				and rootsColor.G < 0.48
			traits.rootTone = Color3.new(
				channel(skin.R, rootsColor.R),
				channel(skin.G, rootsColor.G),
				channel(skin.B, rootsColor.B)
			)
			local suffix = "/roots/"
				.. style
				.. "/"
				.. hair:ToHex()
				.. skin:ToHex()
				.. "/"
				.. (traits.profileLift or 0)
			traits.surfaceKey ..= suffix
		end
	end
	if traits.contour and not traits.sections and (actor.hideHair or style ~= traits.contour.cut) then
		traits.bare = true
		traits.surfaceKey ..= "/bare"
		traits.key ..= "/bare"
	end
	local collar = if traits.contour then { BaseCou = torso } else nil
	local dye = traits.tune and traits.hairRoots
	local surface = Tailor.fit(
		head,
		head,
		"facial/" .. (traits.surfaceKey or variant) .. (if dye then "/salon/" .. skin:ToHex() else ""),
		"Visage sculpté",
		function(g)
			Geometry.build(g, traits, factor)
			saveScalp(traits)
			portraitSkin.unwrap(g, traits, factor)
		end,
		skin,
		Enum.Material.SmoothPlastic,
		1,
		nil,
		collar
	)
	surface:SetAttribute("PortraitLayer", true)
	surface:SetAttribute("VertexPigment", true)
	if dye then
		surface:SetAttribute("CareerScalp", true)
	end
	surface:SetAttribute("Complexion", -9 - beard)
	portraitSkin.apply(surface, traits)
	animated(head, traits, "Paupières et lèvres", "skin", Geometry.relief, skin)
	animated(head, traits, "Expression", "features", Geometry.features, Color3.new(1, 1, 1))
	-- The face animates even when the editor hides the haircut.
	head:SetAttribute("FaceSeed", identity)
	local hue = hair:Lerp(Color3.fromRGB(54, 39, 30), 0.08)
	if style == 57 or style == 34 or (style >= 17 and style <= 32) or style == 99 then
		hue = hair:Lerp(skin, if traits.sections then 0.038 elseif style == 57 then 0.245 else 0.123)
	elseif style == 106 then
		hue = hair:Lerp(Color3.fromRGB(105, 86, 71), 0.39)
	elseif portrait and style == 13 then
		hue = skin:Lerp(
			hair,
			if traits.fitHair and (traits.fitHair.category == "0" or traits.fitHair.category == "b")
				then 1
				elseif traits.sections then 0.86
				else 0.24
		)
	end
	local dir = if (if d then d.base else identity) % 2 == 0 then 1 else -1
	if actor.hideHair then
		return head
	end
	local custom = exhibit and exhibit.hairSurface
	if custom then
		custom(head, traits, factor, hair)
	else
		if actor.gear and actor.gear.band > 1 then
			Hair.band(head, style, factor, traits, actor.gear.band, actor.accent)
		elseif traits.fitHair and traits.fitHair.band and portrait and not portrait.baseMorph then
			Hair.band(head, style, factor, traits, 2, actor.accent)
		end
		local groom = traits.contour and traits.contour.cut == style
		if groom and style ~= 106 then
			hue = hair
		end
		traits.scalpShell = traits.scalpShell or scalpCache[traits.surfaceKey]
		local cut, combs = Hair.make(head, hue, style, dir, factor, false, traits, actor.matchKit)
		cut:SetAttribute("PortraitLayer", true)
		if groom then
			local mat = cut:FindFirstChildOfClass("SurfaceAppearance")
			if mat then
				mat:Destroy()
			end
			cut.Material = Enum.Material.Fabric
			cut:SetAttribute("VertexPigment", true)
		end
		dress(cut, true)
		if combs then
			combs.LocalTransparencyModifier = 1
			if traits.pilotCrop then
				combs.Color = hair:Lerp(Color3.fromRGB(62, 49, 42), 0.19)
			end
			dress(combs, true)
		end
	end
	if actor.matchKit then
		local remote = Tailor.fit(
			head,
			head,
			"distant/" .. (traits.surfaceKey or traits.key or variant),
			"Visage distant",
			function(g)
				Geometry.build(g, traits, factor, true)
			end,
			skin,
			Enum.Material.SmoothPlastic,
			1,
			nil,
			collar
		)
		local crop = if custom
			then exhibit.distant(head, traits, factor, hair)
			else Hair.make(head, hue:Lerp(Color3.new(), 0.14), style, dir, factor, true, traits, true)
		remote:SetAttribute("BroadcastLayer", true)
		crop:SetAttribute("BroadcastLayer", true)
	end
	return head
end
return table.freeze(Face)
