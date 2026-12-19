-- Play, client. Exercise real portrait creation and Face.step away from the live roster.
local S = game:GetService("ReplicatedStorage").PleinAxe
local Face = require(S.FootballerFace)
local Motion = require(S.HairMotion)
local Mesh = require(S.GarmentMesh)
local v, zero = Vector3.new, Vector3.zero
local g = Mesh.new()
for _, amount in { 0, 0.25, 1 } do
	local i = g:point(v(0, 0.46, 0))
	g.points[i].hairWeight = amount
end
Motion.bind(g, 1, 120)
assert(not g.points[1].axis and g.points[2].weight < g.points[3].weight, "Racines ou gradient")

local group = Instance.new("Folder")
local function portrait(style)
	local model = Instance.new("Model")
	model.Parent = group
	local root = Instance.new("Part")
	root.Parent = model
	local head = Face.make(model, root, {
		name = "Malo Arven",
		number = 18,
		hairStyle = style,
		hair = Color3.fromRGB(39, 27, 21),
		skin = Color3.fromRGB(169, 110, 75),
		matchKit = true,
	})
	local start = os.clock()
	while (model:GetAttribute("SculptPending") or 0) > 0 and os.clock() - start < 8 do
		task.wait()
	end
	assert(not model:FindFirstChild("Volume de secours", true), "Maillage de secours")
	assert(#head["Coupe distante"].Base:GetChildren() == 0, "Os en vue large")
	return head
end

local function exercise()
	local head, copy = portrait(120), portrait(120)
	local base = head.Coiffure.Base
	local tail = base.Longueurs
	assert(copy.Coiffure.Base.Longueurs ~= tail, "Os partagé entre deux maillages")
	assert(#portrait(13).Coiffure.Base:GetChildren() == 0, "Crâne rasé déformé")
	local clock, dt = 0, 1 / 30
	local function step(velocity, yaw, still)
		clock += dt
		head.CFrame = CFrame.new(head.Position + velocity * dt) * CFrame.Angles(0, yaw or 0, 0)
		Face.step(head, clock, dt, nil, still)
		assert(base.Transform == CFrame.identity, "Racines déplacées")
		local pose = tail.Transform
		local strips = assert(head:FindFirstChild("Fibres"), "Longueurs de surface absentes")
		assert(
			strips.Base.Transform == CFrame.identity and strips.Base.Longueurs.Transform == pose,
			"Fibres désolidarisées"
		)
		if base:FindFirstChild("Pointes") then
			assert(strips.Base.Pointes.Transform == base.Pointes.Transform, "Pointes désolidarisées")
		end
		local _, angle = pose:ToAxisAngle()
		assert(pose.Position.Magnitude < 0.04 and math.abs(angle) < 0.10, "Amplitude excessive")
		return pose
	end
	local function run(speed, fps)
		dt = 1 / fps
		step(zero, 0, true)
		for _ = 1, fps do
			step(v(0, 0, -speed))
		end
		return tail.Transform.Z
	end
	local jog, sprint, fast = run(10, 30), run(24, 30), run(24, 60)
	assert(jog > 0.001 and sprint > 1.5 * jog and math.abs(sprint - fast) < 0.0002, "Allure ou cadence")
	assert(copy.Coiffure.Base.Longueurs.Transform == CFrame.identity, "Inertie partagée")
	dt = 1 / 30
	local brake = step(zero)
	assert(brake.Z < sprint, "Freinage")
	local jump = step(v(0, 10, 0), 0.42)
	assert(jump.Y < 0 and math.abs(jump.LookVector.X) > 0.001, "Saut ou rotation")
	assert(step(v(500, 0, 0)) == CFrame.identity, "Téléportation")
	step(v(0, 0, -22))
	clock += 2
	assert(step(zero) == CFrame.identity, "Retour de la vue large")
	step(v(0, 0, -22))
	clock = 0
	assert(step(zero) == CFrame.identity, "Saut temporel du ralenti")
	step(v(0, 0, -22))
	assert(step(zero, 0, true) == CFrame.identity, "Mouvements réduits")
	return { jog = jog, sprint = sprint, sprint60 = fast, brake = brake.Z, jump = jump.Y, turn = jump.LookVector.X }
end
local ok, result = pcall(exercise)
group:Destroy()
assert(ok, tostring(result))
return result
