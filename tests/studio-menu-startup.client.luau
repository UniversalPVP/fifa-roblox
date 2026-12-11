-- Mount in ReplicatedFirst in a local test build only, before pressing Play.
local run = game:GetService("RunService")
local player = game:GetService("Players").LocalPlayer
local start = os.clock()
local first, ready
local frames, slow, markers = {}, {}, {}
local function mark(key, visible)
	if visible and not markers[key] then
		markers[key] = math.round((os.clock() - start) * 1000)
	end
end

repeat
	local dt = run.RenderStepped:Wait() * 1000
	local gui = player:FindFirstChild("PlayerGui")
	local app = gui and gui:FindFirstChild("PleinAxe")
	local menu = app and app:FindFirstChild("Menu")
	local scene = workspace:FindFirstChild("PleinAxeAccueil")
	local base = menu and menu:FindFirstChild("Ecran")
	local content = base and base:FindFirstChild("Contenu")
	local visible = content
		and content:FindFirstChild("Match")
		and menu.Visible
		and content.Match.Visible
		and content.GroupTransparency < 0.99
	mark("scene", scene)
	mark("striker", scene and scene:FindFirstChild("Joueur de présentation"))
	mark("stretch", scene and scene:FindFirstChild("Joueur aux étirements"))
	mark("runner", scene and scene:FindFirstChild("Joueur à l’échauffement"))
	mark("menu", visible)
	if first then
		table.insert(frames, dt)
		if dt > 1000 / 30 then
			table.insert(slow, { math.round((os.clock() - first) * 1000), math.round(dt) })
		end
	elseif visible then
		first = os.clock()
		ready = dt
	end
until (first and os.clock() - first >= 5) or os.clock() - start > 25
table.sort(frames)
workspace:SetAttribute(
	"MenuStartup",
	game.HttpService:JSONEncode({
		viewport = tostring(workspace.CurrentCamera.ViewportSize),
		markers = markers,
		initialFrame = ready,
		n = #frames,
		long = slow,
		p95 = frames[math.ceil(#frames * 0.95)],
		max = frames[#frames],
	})
)
