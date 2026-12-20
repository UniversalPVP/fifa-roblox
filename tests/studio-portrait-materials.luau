-- Client. Loaded quick match, at normal speed and without recording.
-- Take frame times separately from the isolated portrait timing test.
local service = game:GetService("RunService")
local models = workspace.PleinAxeArena.Footballers:GetChildren()
assert(#models == 22, "Deux équipes complètes requises")
local r = {
	actors = #models,
	frames = 0,
	rough = 0,
	referenceSkin = 0,
	shared = true,
	texture = 0,
	hairNear = 0,
	hairFar = 0,
	worstHair = 0,
	swaps = 0,
	partial = 0,
}
local reference
local function inspectPortrait(head, a, b, mode, size)
	local x, y =
		head[a]:FindFirstChildOfClass("SurfaceAppearance"), head[b]:FindFirstChildOfClass("SurfaceAppearance")
	assert(x and y and x.AlphaMode == Enum.AlphaMode.Overlay and y.AlphaMode == mode, a)
	for _, map in { "NormalMapContent", "RoughnessMapContent", "ColorMapContent" } do
		local content = x[map]
		assert(content.Object and content.Object.Size == size and content == y[map], map)
	end
end
local layers = {}
for _, actor in models do
	local h = actor["Tête"]
	local skin, hair, far, remote = h["Visage sculpté"], h.Coiffure, h["Coupe distante"], h["Visage distant"]
	local mat = skin:FindFirstChildOfClass("SurfaceAppearance")
	if mat and mat.RoughnessMapContent ~= Content.none and skin:GetAttribute("SkinRelief") then
		r.rough += 1
		if skin:GetAttribute("MicroNormal") then
			assert(
				mat.NormalMapContent ~= Content.none
					and (
						skin:GetAttribute("SkinChart") ~= "reference"
						or actor:GetAttribute("PortraitKey") == "J1004725"
					),
				"Implantation du pilote réutilisée"
			)
			inspectPortrait(
				h,
				"Visage sculpté",
				"Paupières et lèvres",
				Enum.AlphaMode.Overlay,
				Vector2.new(896, 480)
			)
			if h:FindFirstChild("Fibres") then
				inspectPortrait(h, "Coiffure", "Fibres", Enum.AlphaMode.Transparency, Vector2.new(1024, 448))
				assert(h.Fibres.LocalTransparencyModifier == 0, "Fibres non chargées")
			end
			r.referenceSkin += 1
		end
		reference = reference or mat.RoughnessMapContent
		if mat.RoughnessMapContent ~= reference then
			r.shared = false
		end
	end
	local fiber = hair:FindFirstChildOfClass("SurfaceAppearance")
	if
		fiber
		and fiber.ColorMapContent ~= Content.none
		and fiber.NormalMapContent ~= Content.none
		and fiber.AlphaMode == Enum.AlphaMode.Overlay
	then
		r.texture += 1
	end
	local combs = h:FindFirstChild("Fibres")
	local nearCount, farCount =
		hair:GetAttribute("Triangles") + (if combs then combs:GetAttribute("Triangles") else 0),
		far:GetAttribute("Triangles")
	assert(nearCount and farCount and nearCount > 0 and farCount > 0, actor.Name)
	r.hairNear += nearCount
	r.hairFar += farCount
	r.worstHair = math.max(r.worstHair, nearCount)
	table.insert(layers, { skin, hair, far, remote, hair.Transparency == 0, combs })
end
assert(
	r.shared and r.rough == 22 and r.texture == 22 and r.referenceSkin == 22,
	"Cartes manquantes ou dupliquées"
)
assert(r.worstHair < 20000 and r.hairNear > r.hairFar, "Coût du niveau de détail capillaire")
task.spawn(function()
	local start = time()
	local frames = {}
	local total = 0
	repeat
		local dt = service.RenderStepped:Wait()
		for _, layer in layers do
			local near = layer[2].Transparency == 0
			if
				(layer[6] and layer[6].Transparency ~= layer[2].Transparency)
				or near ~= (layer[1].Transparency == 0)
				or near == (layer[3].Transparency == 0)
				or near == (layer[4].Transparency == 0)
			then
				r.partial += 1
			end
			if near ~= layer[5] then
				r.swaps += 1
				layer[5] = near
			end
		end
		total += dt
		table.insert(frames, dt * 1000)
	until time() - start >= 8
	table.sort(frames)
	r.frames = #frames
	r.fps = #frames / total
	r.medianMs = frames[math.ceil(#frames * 0.5)]
	r.p95Ms = frames[math.ceil(#frames * 0.95)]
	r.p99Ms = frames[math.ceil(#frames * 0.99)]
	r.maxMs = frames[#frames]
	workspace:SetAttribute("MatchFrames265", game.HttpService:JSONEncode(r))
end)
return r
