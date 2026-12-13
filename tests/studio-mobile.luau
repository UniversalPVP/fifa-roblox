-- Studio Play Solo client. Deterministic complement to the touch event and projection tests.
local client = game.Players.LocalPlayer.PlayerScripts.PleinAxeClient
local layout = require(client.TouchLayout)
local actions = require(client.TouchActions)
local prefs = require(game.ReplicatedStorage.PleinAxe.Preferences)
local count, checks = 0, 0
local function check(ok, msg)
	assert(ok, msg)
	checks += 1
end
for _, v in
	{
		Vector2.new(320, 568),
		Vector2.new(568, 320),
		Vector2.new(388, 762),
		Vector2.new(749, 388),
		Vector2.new(705, 338),
		Vector2.new(666, 374),
		Vector2.new(1179, 819),
		Vector2.new(819, 1179),
	}
do
	for size = 1, 3 do
		for preset = 1, 5 do
			for opacity = 1, 3 do
				local p = prefs.sanitize({
					settings = { touchSize = size, touchPosition = preset, touchOpacity = opacity },
				}).settings
				check(
					p.touchSize == size and p.touchPosition == preset and p.touchOpacity == opacity,
					"preference"
				)
				local m = layout.compute(v, p)
				local x, y = v.X - m.right - m.width, v.Y - m.bottom - m.height
				check(
					m.left + m.stick + 6 <= x and y >= game.GuiService:GetGuiInset().Y,
					"padding " .. tostring(v)
				)
				check(m.stickBottom + m.stick < v.Y - 48 and m.stickBottom >= 36, "stick")
				for i, a in layout.slots do
					local r = a[3] * 0.5
					check(a[3] * m.scale >= 44, "target size")
					check(x + (a[1] + r) * m.scale <= v.X and y + (a[2] + r) * m.scale <= v.Y, "cutout")
					for j, b in layout.slots do
						if j < i then
							check(
								math.abs(a[1] - b[1]) >= r + b[3] * 0.5 or math.abs(a[2] - b[2]) >= r + b[3] * 0.5,
								"overlapping taps"
							)
						end
					end
				end
				count += 1
			end
		end
	end
end
local s = { phase = "Playing", possession = "H", ownerId = "H03", selected = "H03" }
check(table.concat(actions.resolve(s, 3), "/") == "pass/shoot/cross/through/sprint", "attack")
s.possession, s.ownerId = "A", "A07"
check(table.concat(actions.resolve(s, 3), "/") == "switch/tackle/slide/press/sprint", "defence")
s.ownerId = nil
check(actions.resolve(s, 2)[2] == "intercept" and actions.resolve(s, 99)[2] == "tackle", "distance")
s.isPlayerCareer = true
check(actions.resolve(s, 3)[1] == "protect", "career defence")
s.possession, s.playerCareerRequestCanAsk = "H", true
check(actions.resolve(s, 3)[1] == "call", "career request")
for _, pair in
	{
		{ "Kickoff", "clear" },
		{ "Touch", nil },
		{ "GoalKick", "clear" },
		{ "Offside", "clear" },
		{ "Corner", "shoot" },
		{ "FreeKick", "shoot" },
		{ "Penalty", "shoot" },
	}
do
	s.restart = { kind = pair[1], canTake = true }
	check(actions.resolve(s, 5)[2] == pair[2], pair[1])
end
for _, pair in
	{
		{ "sprint", 0, 30, "protect" },
		{ "sprint", -30, 0, "feint" },
		{ "shoot", 0, -36, "lob" },
		{ "shoot", 0, 38, "finesse" },
		{ "through", 0, -36, "call" },
		{ "cross", 0, 40, "clear" },
		{ "press", 0, -40, "keeper" },
	}
do
	check(actions.swipe(pair[1], Vector2.new(pair[2], pair[3]), true) == pair[4], "swipe")
end
local tutorial = require(game.ReplicatedStorage.PleinAxe.AcademyCatalog).Tutorial
local taught =
	{ "move", "sprint", "sprint", "pass", "shoot", "sprint", "switch", "tackle", "through", "cross", "shoot" }
for i, lesson in tutorial.steps do
	local set =
		actions.resolve({ phase = "Playing", possession = "A", academy = { tutorial = true, lessonIndex = i } }, 4)
	check(
		if i == 1
			then next(set) == nil
			else (
				set[1] == taught[i]
				or set[2] == taught[i]
				or set[5] == taught[i]
				or set[3] == taught[i]
				or set[4] == taught[i]
			),
		lesson.id
	)
end
local safe = prefs.sanitize({ settings = { touchSize = 999, touchOpacity = 0, touchPosition = -1 } }).settings
check(safe.touchSize == 2 and safe.touchOpacity == 2 and safe.touchPosition == 2, "corrupt settings")
return game.HttpService:JSONEncode({ layouts = count, checks = checks })
