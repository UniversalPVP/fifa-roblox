-- Execute in the Edit DataModel of a local PLEIN AXE place while Rojo serves port 34873.
assert(game.PlaceId == 0, "Synchronisation réservée à une place locale")
local HttpService = game:GetService("HttpService")
local ScriptEditorService = game:GetService("ScriptEditorService")
local base = "http://127.0.0.1:34873/api/"

local function read(path: string)
	return HttpService:JSONDecode(HttpService:GetAsync(base .. path))
end

local manifest = read("rojo")
assert(manifest.projectName == "PLEIN AXE", "Ce serveur Rojo ne contient pas PLEIN AXE")
local instances = read("read/" .. manifest.rootInstanceId).instances
local root = instances[manifest.rootInstanceId]
local changed, visited = 0, 0

local function childOf(node, name: string)
	for _, id in node.Children do
		if instances[id].Name == name then
			return instances[id]
		end
	end
	error("Instance Rojo introuvable : " .. name)
end

local function apply(node, parent: Instance)
	local child = parent:FindFirstChild(node.Name)
	if not child then
		child = Instance.new(node.ClassName)
		child.Name = node.Name
		child.Parent = parent
	end
	assert(child.ClassName == node.ClassName, "Instance existante d’un autre type : " .. child:GetFullName())
	if child:IsA("LuaSourceContainer") then
		local source = node.Properties.Source.String
		visited += 1
		if child.Source ~= source then
			ScriptEditorService:UpdateSourceAsync(child, function()
				return source
			end)
			changed += 1
		end
	end
	for _, id in node.Children do
		apply(instances[id], child)
	end
end

local shared = childOf(root, "ReplicatedStorage")
local server = childOf(root, "ServerScriptService")
local starter = childOf(childOf(root, "StarterPlayer"), "StarterPlayerScripts")
apply(childOf(shared, "PleinAxe"), game:GetService("ReplicatedStorage"))
apply(childOf(server, "PleinAxeServer"), game:GetService("ServerScriptService"))
apply(childOf(starter, "PleinAxeClient"), game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"))
workspace.StreamingEnabled = false
local playerOptions = game:GetService("StarterPlayer")
playerOptions.DevComputerMovementMode = Enum.DevComputerMovementMode.Scriptable
playerOptions.DevTouchMovementMode = Enum.DevTouchMovementMode.Scriptable

return { scripts = visited, changed = changed, rojo = manifest.serverVersion }
