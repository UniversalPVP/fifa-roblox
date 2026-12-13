-- Run while playing in the live PC viewport. Reproject rounded mouse pixels back onto
-- the pitch or the plane of the goal. The active gameplay camera is never modified.
local player = game.Players.LocalPlayer
local Pointer = require(player.PlayerScripts.PleinAxeClient.PointerAim)
local C = require(game.ReplicatedStorage.PleinAxe.Constants)
local view = workspace.CurrentCamera
local function sample(goal)
	local maxPixel, maxStud, count = 0, 0, 0
	local function test(p)
		local screen, shown = view:WorldToViewportPoint(p)
		if not shown then
			return
		end
		local pixel = Vector2.new(math.round(screen.X), math.round(screen.Y))
		local point, inGoal = Pointer.project(view, pixel, goal)
		assert(point and (not goal or inGoal), "Surface manquée")
		count += 1
		maxStud = math.max(maxStud, (point - p).Magnitude)
		local result = view:WorldToViewportPoint(point)
		maxPixel = math.max(maxPixel, (Vector2.new(result.X, result.Y) - pixel).Magnitude)
	end
	local field = C.Field
	if goal then
		for dz = -9, 9, 3 do
			for y = 1, 7, 2 do
				test(Vector3.new(goal * field.HalfLength, y, dz))
			end
		end
	else
		for x = -100, 100, 8 do
			for z = -66, 66, 8 do
				test(Vector3.new(x, 0, z))
			end
		end
	end
	assert(maxPixel < 0.1, "Erreur de reprojection")
	return { samples = count, pixelError = maxPixel, studError = maxStud }
end
local grass = sample(nil)
assert(grass.samples > 5 and grass.pixelError < 0.1, "Projection sur la pelouse")
return game.HttpService:JSONEncode({
	viewport = tostring(view.ViewportSize),
	fov = view.FieldOfView,
	eye = tostring(view.CFrame.Position),
	grass = grass,
	rightGoal = sample(1),
	leftGoal = sample(-1),
})
