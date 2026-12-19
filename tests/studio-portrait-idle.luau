-- Play client, after studio-portrait-sheets.luau has rendered four portraits.
-- Exercise real bones on detached clones. No render waits or changes to the gallery.
local Face = require(game.ReplicatedStorage.PleinAxe.FootballerFace)
local page = workspace:GetAttribute("Active260")
local sheet = page and workspace:FindFirstChild("Planche" .. page)
assert(sheet and sheet:GetAttribute("Count") == 4, "Attendre la planche de quatre portraits")
local duration = 8
local results = { seconds = duration, sources = 0, samples = 0, portraits = {} }
local originals = {}
local function measure(head, hz)
	local dt = 1 / hz
	local bones = head.Expression.Base
	local relief = head["Paupières et lèvres"].Base:GetChildren()
	local function checkLayers()
		for _, bone in relief do
			assert(bone.Transform == bones[bone.Name].Transform, "Décalage entre couches " .. bone.Name)
		end
	end
	Face.expression(head, "focus")
	Face.step(head, 0, dt, nil, true)
	local fixed = {}
	for _, bone in bones:GetChildren() do
		fixed[bone] = bone.Transform
	end
	local ranges = {}
	local function sample(name, value)
		local r = ranges[name]
		if not r then
			ranges[name] = { value, value }
		else
			r[1], r[2] = math.min(value, r[1]), math.max(value, r[2])
		end
	end
	local closed, blinks, peak, openTime = false, 0, 0, nil
	for i = 1, duration * hz do
		Face.step(head, i * dt, dt, nil, false)
		checkLayers()
		results.samples += 1
		local lid = -bones.Haut.Transform.Y / head:GetAttribute("Opening")
		local eye = bones.Regard.Transform.Position
		peak = math.max(peak, lid)
		if lid > 0.009 then
			closed = true
			assert(eye.Z > 0.006 and bones.Bas.Transform.Y > 0.004, "Clignement incomplet")
		elseif lid < 0.001 then
			if closed then
				blinks += 1
				closed = false
			end
			openTime = i * dt
			sample("gazeX", eye.X)
			sample("gazeY", eye.Y)
		end
		sample("brow", bones.Arc.Transform.Y)
		sample("lip", bones.Levre.Transform.Y)
		sample("corner", bones.Sourire.Transform.Y)
	end
	assert(blinks > 0 and openTime, "Absence de clignement complet")
	local metrics = { blinks = blinks, lidPeak = peak }
	for name, range in ranges do
		local span = range[2] - range[1]
		assert(span > 0.00005 and span < 0.01, "Amplitude anormale " .. name)
		metrics[name] = math.round(span * 1e6) / 1e6
	end
	-- Freeze the blink clock at an open frame so both profile and frontal
	-- views must follow the same left/right world targets in head space.
	for _, side in { -1, 1 } do
		local target = head.CFrame:PointToWorldSpace(Vector3.new(side, 0, -1))
		for _ = 1, math.ceil(0.2 * hz) do
			Face.step(head, openTime, dt, target, false)
		end
		assert(side * bones.Regard.Transform.X > 0.006, "Regard mal orienté")
	end
	Face.expression(head, "effort")
	Face.step(head, duration, dt, nil, false)
	assert(bones.Levre.Transform.Y < -0.002, "Expression d'effort figée")
	Face.expression(head, "focus")
	for _, t in { duration, duration + 2 } do
		Face.step(head, t, dt, nil, true)
		checkLayers()
		for bone, pose in fixed do
			assert((bone.Transform.Position - pose.Position).Magnitude < 1e-7, "Pose résiduelle " .. bone.Name)
		end
	end
	metrics.targetChecks, metrics.stillChecks = 2, 2
	return metrics
end
for _, actor in sheet:GetChildren() do
	if actor:IsA("Model") then
		local source = actor.PrimaryPart
		originals[source] = { pose = source:GetAttribute("FaceExpression"), frame = source.CFrame, bones = {} }
		for _, bone in source:GetDescendants() do
			if bone:IsA("Bone") then
				originals[source].bones[bone] = bone.Transform
			end
		end
	end
end
for source, original in originals do
	local actor = source.Parent
	local row = results.portraits[actor.Name] or {}
	results.portraits[actor.Name] = row
	local hz = if row.hz60 then 30 else 60
	local key = "hz" .. hz
	assert(not row[key], "Plus de deux vues du même portrait")
	local clone = actor:Clone()
	local ok, values = pcall(measure, clone.PrimaryPart, hz)
	clone:Destroy()
	assert(ok, actor.Name .. " " .. key .. " " .. tostring(values))
	row[key] = values
	assert(source:GetAttribute("FaceExpression") == original.pose and source.CFrame == original.frame, actor.Name)
	for bone, pose in original.bones do
		assert(bone.Transform == pose, "Original modifié " .. actor.Name .. " " .. bone.Name)
	end
	results.sources += 1
end
for id, row in results.portraits do
	assert(row.hz60 and row.hz30, "Vue manquante " .. id)
	for _, field in { "brow", "lip", "corner" } do
		assert(math.abs(row.hz60[field] - row.hz30[field]) < 0.00005, "Dérive " .. id .. " " .. field)
	end
end
assert(results.sources == 8 and results.samples == 2880, "Planche incomplète")
-- Editor regression. Rebuild the preview without hair as PlayerStudio does,
-- independently of the eight reference clones and without an active save.
local model = Instance.new("Model")
local function barePreview()
	local torso = Instance.new("Part")
	torso.Name = "Root"
	torso.Transparency = 1
	torso.Anchored = true
	torso.Parent = model
	local actor = {
		number = 8,
		name = "Atelier",
		skin = Color3.fromRGB(182, 136, 99),
		hair = Color3.fromRGB(35, 29, 22),
		hairStyle = 34,
		hideHair = true,
	}
	local design = Face.startingDesign(actor)
	design.beard, design.stache = 1, 1
	actor.morph = design
	local head = Face.make(model, torso, actor, false)
	local limit = os.clock() + 10
	while (model:GetAttribute("SculptPending") or 0) > 0 and os.clock() < limit do
		task.wait()
	end
	assert(
		(model:GetAttribute("SculptPending") or 0) == 0 and not model:FindFirstChild("Volume de secours", true),
		"Maillage de l’atelier indisponible"
	)
	assert(head:GetAttribute("FaceSeed") and not head:FindFirstChild("Coiffure"), "Visage nu indisponible")
	return measure(head, 60)
end
local beforeBare = results.samples
local ok, bare = pcall(barePreview)
model:Destroy()
assert(ok, tostring(bare))
results.bare = bare
results.bareSamples = results.samples - beforeBare
results.samples = beforeBare
return results
