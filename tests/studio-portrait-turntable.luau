-- Gallery client, after a 2 by 2 sheet. Render the four real heads
-- without duplicating the profile views. Run again to repeat the rotation.
local w = workspace
local sheet = assert(w:FindFirstChild("Planche" .. w:GetAttribute("Active260")))
assert(sheet:GetAttribute("Count") == 4, "Choisir une planche de quatre portraits")
local cam = w.CurrentCamera
local Face = require(game.ReplicatedStorage.PleinAxe.FootballerFace)
local list, seen = {}, {}
for _, m in sheet:GetChildren() do
	if m:IsA("Model") then
		if seen[m.Name] then
			m:Destroy()
		else
			seen[m.Name] = true
			table.insert(list, m)
		end
	end
end
assert(#list == 4, "Quatre identités différentes sont nécessaires")
local origin = sheet:GetAttribute("Target").Position
local d = 6.9
local height = 1.69
local width = height * cam.ViewportSize.X / cam.ViewportSize.Y
cam.CameraType = Enum.CameraType.Scriptable
cam.FieldOfView = math.deg(2 * math.atan(height / 2 / d))
cam.CFrame = CFrame.lookAt(origin - Vector3.zAxis * d, origin)
local pivots = {}
for i, m in list do
	local pos = origin
		+ Vector3.new(
			(if i % 2 == 1 then 1 else -1) * width * 0.203,
			(if i <= 2 then 1 else -1) * height * 0.249 - 0.033,
			0
		)
	pivots[i] = CFrame.lookAt(pos, cam.CFrame.Position)
	m:PivotTo(pivots[i])
end
local service = game:GetService("RunService")
local label = "PortraitTurn265"
service:UnbindFromRenderStep(label)
w:SetAttribute("Turn265", false)
local start
local frames = 0
service:BindToRenderStep(label, Enum.RenderPriority.Camera.Value + 2, function(dt)
	if not sheet.Parent then
		service:UnbindFromRenderStep(label)
		return
	end
	if not w:GetAttribute("Turn265") then
		return
	end
	start = start or time()
	local elapsed = time() - start
	local t = math.clamp(elapsed / 10, 0, 1)
	local angle = (t - math.sin(math.pi * 2 * t) / (2 * math.pi) * 0.68) * math.pi * 2
	for i, model in list do
		model:PivotTo(pivots[i] * CFrame.Angles(0, angle, 0))
		Face.step(model.PrimaryPart, elapsed, dt, cam.CFrame.Position, false)
	end
	frames += 1
	if t >= 1 then
		w:SetAttribute("TurnFrames265", frames)
		service:UnbindFromRenderStep(label)
	end
end)
return #list
