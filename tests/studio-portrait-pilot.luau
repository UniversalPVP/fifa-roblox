-- Gallery client, after studio-portrait-angles. Watch the production eyelid,
-- gaze, mouth and hair paths in a turn with fixed head-relative anchors.
local run = game:GetService("RunService")
local Face = require(game.ReplicatedStorage.PleinAxe.FootballerFace)
local cam = workspace.CurrentCamera
local folder = assert(workspace:FindFirstChild("Pilot265"))
local m = folder.A
if folder:FindFirstChild("B") then
	folder.B:Destroy()
end
local head = m.PrimaryPart
assert(head["Visage sculpté"]:GetAttribute("MicroNormal"))
local anchor = CFrame.lookAt(Vector3.new(0, 65, 0), cam.CFrame.Position)
local layers = {}
for _, p in head:GetChildren() do
	if p:IsA("MeshPart") then
		assert(p.Anchored and p.Transparency == 0 and p.MeshContent ~= Content.none, p.Name)
		layers[p] = head.CFrame:ToObjectSpace(p.CFrame)
	end
end
local s = { frames = 0, maxSlip = 0, blinks = 0, poses = {}, peak = 0 }
local lastBlink = false
local ticket = "PortraitTour267"
run:UnbindFromRenderStep(ticket)
workspace:SetAttribute(ticket, nil)
workspace:SetAttribute("Tour267", false)
local start
run:BindToRenderStep(ticket, Enum.RenderPriority.Camera.Value + 5, function(dt)
	if not m.Parent then
		run:UnbindFromRenderStep(ticket)
		return
	end
	if not workspace:GetAttribute("Tour267") then
		return
	end
	start = start or time()
	local t = time() - start
	local u = math.clamp((t - 1.6) / 7.6, 0, 1)
	local angle = math.pi * 2 * (u - math.sin(math.pi * 2 * u) * 0.107)
		- 0.42 * math.sin(1.48 * t) * math.exp(-0.15 * t)
	m:PivotTo(anchor * CFrame.Angles(math.sin(t * 1.6) * 0.051, angle, 0))
	local mood = if t < 1
		then "focus"
		elseif t < 2.8 then "effort"
		elseif t < 7 then "disappointed"
		elseif t < 9.2 then "satisfied"
		else "focus"
	s.poses[mood] = true
	Face.expression(head, mood)
	Face.step(head, t, dt, cam.CFrame.Position + Vector3.xAxis * math.sin(t * 2) * 0.74, false)
	for p, localPose in layers do
		s.maxSlip = math.max(s.maxSlip, ((head.CFrame * localPose).Position - p.Position).Magnitude)
	end
	local blink = false
	for _, b in head["Paupières et lèvres"].Base:GetChildren() do
		local q = b.Transform.Position.Magnitude
		s.peak = math.max(s.peak, q)
		if b.Name == "Haut" and q > 0.009 then
			blink = true
		end
	end
	if blink and not lastBlink then
		s.blinks += 1
	end
	lastBlink = blink
	s.frames += 1
	if t >= 10 then
		run:UnbindFromRenderStep(ticket)
		workspace:SetAttribute(ticket, game.HttpService:JSONEncode(s))
	end
end)
return "ready"
