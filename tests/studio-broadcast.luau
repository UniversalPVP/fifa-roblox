-- Studio Client. Static projection sweep, without changing the player's camera.
local shared = game.ReplicatedStorage.PleinAxe
local preferences = require(shared.Preferences)
local data = require(shared.Constants)
local tune, field = data.Broadcast, data.Field
local broadcast = require(game.Players.LocalPlayer.PlayerScripts.PleinAxeClient.Broadcast)
local saved = preferences.sanitize({ settings = { view = 3, zoom = 1, height = 3, lens = 5 } })
assert(saved.settings.lens == 5 and saved.settings.zoom == 1 and saved.settings.height == 3, "Camera preference")
assert(preferences.sanitize({ settings = { zoom = 1 } }).settings.lens == 3, "Legacy zoom")
local views, misses, maxX, maxY = 0, 0, 0, 0
for _, aspect in { 16 / 9, 4 / 3, 21 / 9, 9 / 16 } do
	for view in tune.Views do
		for _, height in tune.Height do
			for _, setback in tune.Setback do
				for _, lens in tune.Lens do
					local camera =
						{ height = height, setback = setback, lens = lens, view = view, velocity = Vector3.zero }
					for _, x in { 0, -field.HalfLength, field.HalfLength } do
						for _, z in { 0, -field.HalfWidth, field.HalfWidth } do
							local ball = Vector3.new(x, data.Ball.Radius, z)
							for i = 1, if x * z ~= 0 then 2 else 1 do
								local corner = if i == 2 then { kind = "Corner" } else nil
								local eye, target, fov = broadcast.frame(
									camera,
									ball,
									ball + Vector3.yAxis * 2,
									Vector3.zero,
									0,
									aspect,
									false,
									false,
									corner
								)
								local frame = CFrame.lookAt(eye, target)
								local slope = math.tan(math.rad(fov) * 0.5)
								local function project(point)
									local p = frame:PointToObjectSpace(point)
									local a, b =
										math.abs(p.X) / (-p.Z * slope * aspect), math.abs(p.Y) / (-p.Z * slope)
									maxX, maxY = math.max(maxX, a), math.max(maxY, b)
									if p.Z >= 0 or a >= 1 or b >= 1 then
										misses += 1
									end
								end
								project(ball)
								if corner then
									for _, side in { -1, 1 } do
										project(Vector3.new(x, field.GoalHeight, side * field.GoalHalfWidth))
										project(Vector3.new(x, 0, side * field.GoalHalfWidth))
									end
								end
								views += 1
							end
						end
					end
				end
			end
		end
	end
end
local reference
for _, rate in { 30, 60, 120 } do
	local p, v = Vector3.zero, Vector3.zero
	for _ = 1, rate / 2 do
		p, v = broadcast.pan(p, v, Vector3.new(10, 0, 8), 1 / rate)
	end
	assert(not reference or (p - reference).Magnitude < 0.001, "Frame-dependent pan")
	reference = p
end
assert(misses == 0, string.format("%d/%d out of frame, max %.3f %.3f", misses, views, maxX, maxY))
return { frames = views, misses = misses, x = maxX, y = maxY }
