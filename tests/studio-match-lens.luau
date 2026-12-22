-- Client. Optional pitch-side shot during an instrumented match.
-- Stop via MatchQA289.Lens = false (attribute). Do not touch the live actors.
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsClient(), "Client Play Solo")
local marker = workspace.MatchQA289
local group = workspace.PleinAxeArena.Footballers
local tag = "BordTerrainQA289"
local last, held, center
local clock = os.clock
marker:SetAttribute("Lens", true)
run:BindToRenderStep(tag, Enum.RenderPriority.Camera.Value + 3, function(dt)
	if not marker.Parent or not marker:GetAttribute("Lens") or marker:GetAttribute("Result") then
		run:UnbindFromRenderStep(tag)
		return
	end
	if marker:GetAttribute("Phase") ~= "Playing" then
		last, center = nil, nil
		return
	end
	local owner = marker:GetAttribute("Owner")
	if owner and owner ~= "-" then
		last = owner
		held = clock()
	elseif not held or clock() - held > 0.62 then
		last = marker:GetAttribute("Selected")
	end
	local p = last and group:FindFirstChild(last)
	if not p or not p.PrimaryPart then
		return
	end
	local pos = p.PrimaryPart.Position
	local target = Vector3.new(pos.X, 2.25, pos.Z)
	if not center or (center - target).Magnitude > 7 then
		center = target
	else
		center = center:Lerp(target, 1 - math.exp(-dt * 12))
	end
	local cam = workspace.CurrentCamera
	cam.FieldOfView = 27
	cam.CFrame = CFrame.lookAt(center + Vector3.new(-4, 2.25, 17.4), center)
end)
return "Bord terrain"
