-- Client Play, active quick match. Record 10 seconds and inspect the
-- first frames after each cut. Logical visibility alone cannot catch
-- render interpolation from the previous world position.
local rs = game:GetService("RunService")
local w = workspace
local models = w.PleinAxeArena.Footballers
local cam = w.CurrentCamera
local base = cam.FieldOfView
local start = time()
local frames, missing, late, near = 0, 0, 0, 0
w:SetAttribute("Integrity269", nil)
local names = { "H10", "H07", "H09", "H05", "H04", "H10", "H05", "H07", "H10", "H09" }
rs:BindToRenderStep("TestPlayer265", Enum.RenderPriority.Last.Value + 9, function()
	local t = time() - start
	local m = models[names[(math.floor(t / 0.85) % 10) + 1]]
	local cf = m["Tête"].CFrame
	local target = cf.Position - Vector3.yAxis * 0.15
	local ray = cf.LookVector * Vector3.new(1, 0, 1)
	cam.FieldOfView = 29
	cam.CFrame = CFrame.lookAt(target + ray.Unit * 2.35 + Vector3.yAxis * 0.10, target)
end)
rs:BindToRenderStep("Integrity269", Enum.RenderPriority.Last.Value + 56, function()
	frames += 1
	for _, m in models:GetChildren() do
		local h = m["Tête"]
		local v = h["Visage distant"]
		local n = h["Visage sculpté"]
		local close = n.Transparency < 1
		local a = if close then n else v
		if close then
			near += 1
		end
		if
			(v.Transparency < 1) == close
			or (a.LocalTransparencyModifier > 0 and m.PrimaryPart.LocalTransparencyModifier == 0)
		then
			missing += 1
		end
		if (a.Position - h.Position).Magnitude > 0.55 then
			late += 1
		end
	end
	if time() - start > 10 then
		rs:UnbindFromRenderStep("Integrity269")
		rs:UnbindFromRenderStep("TestPlayer265")
		cam.FieldOfView = base
		w:SetAttribute(
			"Integrity269",
			game.HttpService:JSONEncode({ frames = frames, near = near, missing = missing, late = late })
		)
	end
end)
return base
