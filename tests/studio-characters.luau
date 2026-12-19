-- Run in the Client DataModel of a PLEIN AXE playtest after the character meshes have loaded.
local stadium = workspace:WaitForChild("PleinAxeArena")
local players = stadium:WaitForChild("Footballers"):GetChildren()
assert(#players == 22, "Deux équipes complètes")

-- A remote root can arrive on Heartbeat while the other fourteen parts
-- still hold the previous display pose. Sample after MotionPlayback and
-- the late wardrobe pass, before yielding to the next network update.
local service = game:GetService("RunService")
local ready = Instance.new("BindableEvent")
local tickName = "PleinAxeInspectKits"
service:BindToRenderStep(tickName, Enum.RenderPriority.Last.Value + 55, function()
	service:UnbindFromRenderStep(tickName)
	ready:Fire()
end)
ready.Event:Wait()
ready:Destroy()

local report = {
	maxJointGap = 0,
	players = 0,
	meshParts = 0,
	fabric = 0,
	motors = 0,
	flexions = 0,
	faceBones = 0,
	triangles = 0,
	visibleTriangles = 0,
	correctives = 0,
	integrated = 0,
	portraits = 0,
	wide = 0,
	textures = 0,
	pigmentedFaces = 0,
	handwear = 0,
	hairRoots = 0,
	hairBones = 0,
}
local faces, hairstyles = {}, {}
for _, actor in players do
	assert(actor:IsA("Model") and actor.PrimaryPart, actor.Name .. " sans racine")
	assert((actor:GetAttribute("SculptPending") or 0) == 0, actor.Name .. " en chargement")
	faces[actor:GetAttribute("FaceShape")] = true
	hairstyles[actor:GetAttribute("HairStyle")] = true
	local motors, joints, close, wide = 0, 0, 0, 0
	local head = actor["Tête"]
	for _, hair in { head.Coiffure, head["Coupe distante"] } do
		assert(hair.Base:IsA("Bone") and not hair:FindFirstChild("Volume de secours"), actor.Name)
		assert(hair:GetAttribute("HairFlow") == head.Coiffure:GetAttribute("HairFlow"), actor.Name)
		assert(
			#hair.Base:GetChildren() <= (if hair == head.Coiffure then 2 else 0),
			"Animation de la coupe distante"
		)
		report.hairRoots += 1
	end
	if head:GetAttribute("IntegratedNeck") then
		assert(
			not actor:FindFirstChild("Cou sculpté")
				and head["Visage sculpté"].Base.BaseCou
				and head["Visage sculpté"].Base.BaseCouFlex
				and head["Visage distant"].Base.BaseCou,
			"Raccord des deux têtes"
		)
		report.integrated += 1
	end
	local portrait = actor["Tête"]["Visage sculpté"].Transparency == 0
	if portrait then
		report.portraits += 1
	else
		report.wide += 1
	end
	for _, part in actor:GetDescendants() do
		if part:IsA("MeshPart") then
			assert(part.MeshContent ~= Content.none, part.Name .. " sans maillage local")
			report.triangles += assert(part:GetAttribute("Triangles"), part.Name)
			report.meshParts += 1
			if part.Transparency == 0 then
				report.visibleTriangles += part:GetAttribute("Triangles")
			end
			if part:GetAttribute("PortraitLayer") then
				assert((part.Transparency == 0) == portrait, "Portrait partiel")
				close += 1
			elseif part:GetAttribute("BroadcastLayer") then
				assert((part.Transparency == 0) ~= portrait, "Têtes superposées")
				wide += 1
			end
			if part.Name == "Visage sculpté" or part.Name == "Coiffure" then
				local pilot = head:GetAttribute("SculptId") == "J1004725"
				if part:GetAttribute("CareerScalp") then
					assert(
						part.TextureContent ~= Content.none and not part:FindFirstChildOfClass("SurfaceAppearance"),
						"Cuir chevelu masqué"
					)
				elseif part.Name == "Visage sculpté" and part:GetAttribute("VertexPigment") then
					-- The pilot overlays sparse freckles on the vertex tint. Legacy faces have no colour map.
					local mat = assert(part:FindFirstChildOfClass("SurfaceAppearance"), actor.Name)
					assert(
						part.TextureContent == Content.none
							and (if pilot
								then mat.ColorMapContent ~= Content.none
									and mat.AlphaMode == Enum.AlphaMode.Overlay
									and mat.NormalMapContent ~= Content.none
									and mat.RoughnessMapContent ~= Content.none
									and part:GetAttribute("MicroNormal")
								else mat.ColorMapContent == Content.none)
							and mat.Color == part.Color
							and part:GetAttribute("Complexion") == -9 - actor:GetAttribute("BeardStyle"),
						actor.Name .. " pigment masqué ou teinte incohérente"
					)
					report.pigmentedFaces += 1
				elseif part.Name == "Coiffure" then
					local combs = head:FindFirstChild("Fibres")
					local mat = part:FindFirstChildOfClass("SurfaceAppearance")
					local color = part.TextureContent
					if pilot then
						assert(
							combs
								and mat
								and color == Content.none
								and mat.AlphaMode == Enum.AlphaMode.Overlay
								and mat.ColorMapContent ~= Content.none
								and mat.NormalMapContent ~= Content.none
								and mat.RoughnessMapContent ~= Content.none,
							"Base de cheveux du portrait incomplète"
						)
						color = mat.ColorMapContent
					else
						assert(color ~= Content.none and not mat, "Base opaque absente")
					end
					if combs then
						local surface = assert(combs:FindFirstChildOfClass("SurfaceAppearance"), actor.Name)
						assert(
							surface.AlphaMode == Enum.AlphaMode.Transparency
								and surface.ColorMapContent == color
								and (not pilot or (surface.NormalMapContent == mat.NormalMapContent and surface.RoughnessMapContent == mat.RoughnessMapContent))
								and surface.RoughnessMapContent ~= Content.none
								and surface.Color == combs.Color
								and combs.Transparency == part.Transparency,
							"Découpe absente ou désynchronisée"
						)
						report.combs = (report.combs or 0) + 1
					end
				else
					local mat = assert(part:FindFirstChildOfClass("SurfaceAppearance"), part.Name)
					assert(mat.ColorMapContent ~= Content.none, "Texture absente")
				end
				if part.Name == "Coiffure" or not part:GetAttribute("VertexPigment") then
					report.textures += 1
				end
			end
			if part:GetAttribute("WovenDetail") then
				assert(
					part.TextureContent ~= Content.none
						and part:GetAttribute("PrintNumber") == actor:GetAttribute("Number")
						and part:GetAttribute("PrintKey") ~= nil,
					part.Name .. " sans texture"
				)
				report.fabric += 1
			end
			if part.Name == "Gant de gardien sculpté" then
				report.handwear += 1
			end
		elseif part:IsA("Motor6D") then
			motors += 1
			assert(part.Part0 and part.Part1, part.Name .. " sans membre")
			local first, second = part.Part0.CFrame * part.C0, part.Part1.CFrame * part.C1
			local gap = (first.Position - second.Position).Magnitude
			report.maxJointGap = math.max(report.maxJointGap, gap)
			assert(gap < 0.15, actor.Name .. " / " .. part.Name .. " désolidarisé, " .. gap)
		elseif part:IsA("Bone") and part.Name ~= "Base" then
			assert(part.Parent.Name == "Base", "Raccord sans os parent")
			if part.Parent.Parent == head.Coiffure or part.Parent.Parent.Name == "Fibres" then
				assert(
					(part.Name == "Pointes" or part.Name == "Longueurs")
						and part:GetAttribute("RelativeLimb") == head.Name,
					"Ancrage de la coiffure"
				)
				report.hairBones += 1
			elseif part.Parent.Parent:GetAttribute("PortraitLayer") then
				report.faceBones += 1
			elseif part.Name == "Ourlet" then
				assert(part.Parent.Parent.Name == "Maillot sculpté", "Ourlet absent du maillot")
				report.hems = (report.hems or 0) + 1
			else
				if part:GetAttribute("HalfRotation") then
					report.correctives += 1
				end
				joints += 1
				assert(actor:FindFirstChild(part:GetAttribute("RelativeLimb")), "Segment manquant")
			end
		end
		assert(part.Name ~= "Volume de secours", actor.Name .. " utilise le volume de secours")
	end
	assert(
		close == (if head:FindFirstChild("Fibres") then 5 else 4)
			and wide == 2
			and motors == 13
			and joints == (if actor:GetAttribute("Keeper") then 15 else 17),
		actor.Name .. " incomplet"
	)
	report.players += 1
	report.motors += motors
	report.flexions += joints
end
assert(
	report.hems == 22
		and report.faceBones == 242 + 2 * report.integrated
		and report.textures + report.pigmentedFaces == 44
		and report.correctives == 88
		and report.fabric == 22,
	"Visages ou maillots incomplets"
)
assert(report.handwear == 4, "Deux gants par gardien")
local function count(keys)
	local result = 0
	for _ in keys do
		result += 1
	end
	return result
end
report.faceShapes, report.hairStyles = count(faces), count(hairstyles)
assert(report.faceShapes >= 4 and report.hairStyles >= 5, "L’effectif manque de variété")
return report
