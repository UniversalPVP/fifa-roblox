-- Client Play. Measure only a stand of 22 actual portrait rigs. No AI or stadium.
local folder = assert(workspace:FindFirstChild("Planche1"))
local service = game:GetService("RunService")
local Face = require(game.ReplicatedStorage.PleinAxe.FootballerFace)
local roots, added = {}, {}
for _, model in folder:GetChildren() do
	if model:IsA("Model") then
		if added[model.Name] then
			model:Destroy()
		else
			added[model.Name] = true
			table.insert(roots, model.PrimaryPart)
		end
	end
end
assert(#roots == 22, "Manque un joueur")
local target = workspace.CurrentCamera.CFrame.Position
local r = { actors = #roots, viewport = tostring(workspace.CurrentCamera.ViewportSize), runs = {} }
task.spawn(function()
	local start = time()
	for j = 0, 3 do
		local total = 0
		local data = {}
		local cost = {}
		for i = 1, if j == 0 then 100 else 240 do
			local dt = service.RenderStepped:Wait()
			local now = os.clock()
			for _, head in roots do
				Face.step(head, time() - start, dt, target, false)
			end
			cost[i] = (os.clock() - now) * 1000
			data[i] = dt * 1000
			total += dt
		end
		if j > 0 then
			table.sort(data)
			table.sort(cost)
			r.runs[j] = {
				frames = #data,
				fps = #data / total,
				medianMs = data[120],
				p95Ms = data[228],
				p99Ms = data[238],
				facesMedianMs = cost[120],
				facesP95Ms = cost[228],
			}
		end
	end
	workspace:SetAttribute("Perf265", game.HttpService:JSONEncode(r))
end)
return "started"
