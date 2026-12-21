-- Client Studio only. Frame timings of the current view, tagged geometry only.
local squad = workspace.PleinAxeArena.Footballers:GetChildren()
assert(#squad == 22, "22")
local st = game:GetService("Stats")
local t = {}
local elapsed = 0
local r =
	{ visible = 0, all = 0, near = 0, heads = 0, hair = 0, mem1 = st:GetTotalMemoryUsageMb(), actors = #squad }
local seen = {}
for _, m in squad do
	local h = m["Tête"]
	assert(h:FindFirstChild("Coiffure"), m.Name)
	seen[h] = h.Position
end
repeat
	local dt = game.RunService.RenderStepped:Wait()
	elapsed += dt
	table.insert(t, dt * 1000)
until elapsed >= 4
r.move = 0
for h, pos in seen do
	r.move += (h.Position - pos).Magnitude
	local _, visible = workspace.CurrentCamera:WorldToViewportPoint(h.Position)
	if visible then
		r.visible += 1
	end
	r.near += if h.Coiffure.Transparency == 0 then 1 else 0
	for _, p in h.Parent:GetDescendants() do
		if p:IsA("MeshPart") and p.Transparency < 1 and p.LocalTransparencyModifier < 1 then
			local n = p:GetAttribute("Triangles") or 0
			r.all += n
			if p:IsDescendantOf(h) then
				r.heads += n
				if p.Name == "Coiffure" or p.Name == "Fibres" or p.Name == "Coupe distante" then
					r.hair += n
				end
			end
		end
	end
end
table.sort(t)
r.n = #t
r.s = elapsed
r.fps = #t / elapsed
r.p50 = t[math.ceil(#t * 0.5)]
r.p95 = t[math.ceil(#t * 0.95)]
r.max = t[#t]
r.mem = st:GetTotalMemoryUsageMb()
r.mesh = st:GetMemoryUsageMbForTag(Enum.DeveloperMemoryTag.GraphicsMeshParts)
r.tex = st:GetMemoryUsageMbForTag(Enum.DeveloperMemoryTag.GraphicsTexture)
return game.HttpService:JSONEncode(r)
