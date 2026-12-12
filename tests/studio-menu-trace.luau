-- Client LocalScript in PlayerScripts, after opening Match rapide on a local profile.
-- Observe real clicks. Time menu callbacks separately from the whole rendered frame.
local player = game.Players.LocalPlayer
local client = player.PlayerScripts.PleinAxeClient
local menu = player.PlayerGui.PleinAxe.Menu.Ecran
local rail = menu.Navigation
local virtual = assert(game.UserInputService:CreateVirtualInput())
local render = game:GetService("RunService").RenderStepped
local ui = require(client.Interface)
local rows, hooks, work = {}, {}, {}
local current, began = "Match", os.clock()
local page
local renderIndex, preparedAt, repeated = 0, nil, 0
local function round(n)
	return math.round(n * 100) / 100
end
local function track(module, name)
	local original = module[name]
	local stats = { calls = 0, total = 0, peak = 0, stage = "" }
	work[name] = stats
	table.insert(hooks, function()
		module[name] = original
	end)
	module[name] = function(...)
		local start = os.clock()
		local a, b, c = original(...)
		local cost = (os.clock() - start) * 1000
		if name == "prepareNext" and a == true then
			if renderIndex == preparedAt then
				repeated += 1
			end
			preparedAt = renderIndex
		end
		stats.calls += 1
		stats.total += cost
		if cost > stats.peak then
			stats.peak = cost
			stats.stage = current
		end
		return a, b, c
	end
end
local function click(button)
	local pos = game.GuiService:GetGuiInset() + button.AbsolutePosition + button.AbsoluteSize / 2
	virtual:SendMousePosition(pos)
	render:Wait()
	virtual:SendMouseButton(pos, Enum.UserInputType.MouseButton1, true, 1)
	render:Wait()
	virtual:SendMouseButton(pos, Enum.UserInputType.MouseButton1, false, 1)
end
local function visit(name, duration)
	current, began = name, os.clock()
	page = rows[name] or { times = {}, over = 0, max = 0, at = 0 }
	rows[name] = page
	click(rail[name])
	task.wait(duration)
end
local function run()
	assert(menu.Contenu.Match.Visible, "Revenir à Match rapide")
	track(ui, "layoutMenu")
	track(require(client.AcademyUI), "refresh")
	track(require(client.MenuPageMotion), "clearExit")
	track(ui, "selectPage")
	track(require(client.MenuScene), "update")
	track(require(client.MenuNavigation), "linkContent")
	track(require(client.MenuClubCast), "prepareNext")
	track(require(client.MenuPageMotion), "present")
	local connection = render:Connect(function(dt)
		renderIndex += 1
		if page then
			local ms = dt * 1000
			table.insert(page.times, ms)
			if ms > page.max then
				page.max = round(ms)
				page.at = math.round((os.clock() - began) * 1000)
			end
			if ms > 1000 / 30 then
				page.over += 1
			end
		end
	end)
	table.insert(hooks, function()
		connection:Disconnect()
	end)
	for _, delay in { 2.1, 0.65, 0.16, 0.16, 0.65, 0.16, 0.65 } do
		for _, name in { "Tactics", "PlayerCareer", "Settings", "Career", "Academy", "Match" } do
			visit(name, delay)
		end
		task.wait(1.3)
	end
	assert(
		menu.Contenu.Match.Visible and not menu.SortieRubrique.Visible and menu.Contenu.GroupTransparency == 0,
		"Sortie incomplète"
	)
	for _, row in rows do
		table.sort(row.times)
		row.frames = #row.times
		row.p95 = round(row.times[math.ceil(#row.times * 0.95)])
		row.times = nil
	end
	for _, stats in work do
		stats.peak = round(stats.peak)
		stats.total = round(stats.total)
	end
	if not game.GuiService.ReducedMotionEnabled then
		assert(repeated == 0, "Plusieurs joueurs assemblés entre deux images")
	end
	return { pages = rows, callbacks = work, duplicateBuilds = repeated }
end
local ok, result = xpcall(run, debug.traceback)
for _, restore in hooks do
	restore()
end
assert(ok, result)
return result
