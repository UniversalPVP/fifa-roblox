-- Client. Run for ten seconds in live play, outside the replay.
local run = game:GetService("RunService")
local arena = workspace.PleinAxeArena
local checks = {}
local result = { actors = 0, frames = 0, neck = 0, skull = 0, hair = 0, wrong = 0, broken = 0, calc = 0 }
for _, m in arena.Footballers:GetChildren() do
	local root, h = m.PrimaryPart, m:FindFirstChild("Tête")
	local s = m:GetAttribute("RigScale") or 1
	if not h or not h:FindFirstChild("Coiffure") then
		continue
	end
	local f = h["Visage sculpté"]
	local w = h["Visage distant"]
	local c = h.Coiffure
	local d = h["Coupe distante"]
	table.insert(checks, { root, h, s, f, w, c, d, m["Maillot sculpté"] })
	result.actors += 1
end
local start = os.clock()
local phase = "?"
local t = game.ReplicatedStorage.PleinAxe.Net.State.OnClientEvent:Connect(function(s)
	phase = s.phase
end)
local prior = {}
result.bad = {}
result.seen = {}
result.first = {}
repeat
	run.RenderStepped:Wait()
	result.frames += 1
	for _, o in checks do
		local root, h, s, f, w, c, d, shirt = table.unpack(o)
		if not h.Parent then
			continue
		end
		local neck = h.CFrame:PointToWorldSpace(Vector3.new(0, -0.269, 0.065) * s)
		local neckGap = (neck - root.CFrame:PointToWorldSpace(Vector3.new(0, 0.64, 0) * s)).Magnitude
		result.neck = math.max(result.neck, neckGap)
		if neckGap > 0.15 then
			result.broken += 1
			local _, inView = workspace.CurrentCamera:WorldToViewportPoint(h.Position)
			local mode = (inView and "IN" or "OUT") .. phase .. (if h.Anchored then "+A" else "+M")
			result.bad[mode] = (result.bad[mode] or 0) + 1
			if #result.first < 3 then
				table.insert(result.first, {
					h.Parent.Name,
					result.frames,
					math.round(neckGap * 1000),
					mode,
					math.round((root.Position - (prior[h] or root.Position)).Magnitude * 1000),
					tostring(h.Cou.Enabled),
					math.round((root.Position - shirt.Position).Magnitude * 1000),
				})
			end
		end
		prior[h] = root.Position
		result.seen[phase] = (result.seen[phase] or 0) + 1
		local head = if f.Transparency == 0 then f else w
		local crop = if f.Transparency == 0 then c else d
		local dist = (head.Position - h.Position).Magnitude
		result.skull = math.max(result.skull, dist)
		result.hair = math.max(result.hair, (crop.Position - h.Position).Magnitude)
		if shirt.LocalTransparencyModifier ~= head.LocalTransparencyModifier then
			result.wrong += 1
		end
		result.calc += 1
	end

until os.clock() - start > 10
t:Disconnect()
assert(
	result.actors == 22 and result.seen.Playing and result.calc == result.actors * result.frames,
	"Match incomplet " .. game.HttpService:JSONEncode(result)
)
assert(result.broken == 0, game.HttpService:JSONEncode(result))
return result
