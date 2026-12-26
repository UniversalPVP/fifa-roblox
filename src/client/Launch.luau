-- Startup gates are independent from match simulation. No timers advance the resource counter.
local GuiService = game:GetService("GuiService")
local UIS = game:GetService("UserInputService")
local Opening = require(game:GetService("ReplicatedFirst"):WaitForChild("PleinAxe"):WaitForChild("Opening"))
local Catalog = require(game.ReplicatedStorage.PleinAxe.AcademyCatalog)
local Icons = require(script.Parent.MenuIcons)
local Launch = {}
Launch.__index = Launch

local starts = { Start = true, CareerPlay = true, PlayerPlay = true, PlayerNew = true, CareerNew = true }
local function describe(verb, data, ui)
	local clubs = ui.clubs
	local function fixture(match)
		return clubs[match.home].name .. "   /   " .. clubs[match.away].name
	end
	if verb == "Start" then
		if data.mode == "Match" then
			if data.homeEdition == "LG" or data.awayEdition == "LG" then
				local title = if data.homeEdition == "LG" then "ONZE DES LÉGENDES" else "FACE AUX LÉGENDES"
				return "Pitch", "MATCH RAPIDE", title, fixture(data), 3
			end
			return "Pitch", "MATCH RAPIDE", "COUP D’ENVOI", fixture(data), 3
		end
		if data.mode == "FirstMatch" then
			return "Target", "CENTRE DES RIVES", "PREMIÈRE PARTIE", "Rejoue les dix temps forts", 43
		end
		local item = if data.mode == "Tutorial" then Catalog.Tutorial else Catalog.ById[data.drill] or Catalog.Free
		return "Target", "CENTRE DES RIVES", "ENTRAÎNEMENT", item.title, 43
	end
	local pro = verb == "PlayerNew" or verb == "PlayerPlay"
	local creating = verb == "PlayerNew" or verb == "CareerNew"
	local calendar = if pro then ui.playerCareerSnapshot and ui.playerCareerSnapshot.schedule else ui.career
	return if pro then "Player" else "Briefcase",
		if pro then "CARRIÈRE JOUEUR" else "CARRIÈRE MANAGER",
		if creating then "SAISON 01" else "JOUR DE MATCH",
		if creating
			then (if pro then data.name else clubs[data.club].name)
			elseif calendar and calendar.next then fixture(calendar.next)
			else "Championnat",
		if pro then -29 else 74
end

function Launch:lock(value)
	local ui = self.interface
	self.locked = value
	ui.launchLocked = value
	ui.menu.Interactable = not value
	if self.input then
		self.input.launchLocked = value
		self.input:clear()
	end
	if value then
		GuiService.SelectedObject = nil
	elseif ui.menu.Visible then
		ui:queueMenuNavigation()
	end
end

function Launch:reveal()
	if Opening.stage == "Fade" or Opening.stage == "Hidden" then
		return
	end
	self.pending, self.venue, self.confirmed = nil, nil, nil
	self.waitForKits = nil
	Opening:reveal(function()
		self:lock(false)
	end)
end

-- Never start the live exercise underneath the welcome prompt. A separate
-- server acknowledgement is needed when a new host takes over in the menu.
function Launch:enter()
	if self.pending == "IntroReady" then
		return
	end
	local state = self.current
	if not (state and state.isHost and state.phase == "Menu" and state.introPending) then
		self:reveal()
		return
	end
	self:lock(true)
	self.pending, self.origin, self.begin = "IntroReady", "Menu", os.clock()
	self.confirmed = false
	self.deadline = self.begin + 5
	self.nextRequest = self.begin + 1.5
	Icons.set(Opening.badge, "Target", Opening.badge.ImageColor3)
	Opening:transition("CENTRE DES RIVES", "PREMIÈRE PARTIE", "Sur le terrain avec tes coéquipiers", 32)
	self.audio:preparePitch()
	self.interface.send("IntroReady")
end

function Launch:loaded(hasProfile)
	self.hasProfile = hasProfile
	if hasProfile and self.remember then
		self.remember = false
		self.interface.settings.hideControllerTip = true
		self.interface.savePreferences({ settings = self.interface.settings })
	end
	Opening:mark("profile", hasProfile)
	if
		hasProfile
		and self.interface.settings.hideControllerTip
		and Opening.stage == "Tip"
		and not Opening.leaving
	then
		self:enter()
	end
end

-- The camera can show the stands before the kit queue drains. Never count
-- a returning XI, an official, or a duplicate actor from another generation.
local function complete(rig)
	if not (rig:GetAttribute("KitReady") and rig.PrimaryPart and rig:FindFirstChild("Tête")
		and rig:FindFirstChild("Maillot sculpté") and rig:FindFirstChild("Short à empiècements")
		and rig:FindFirstChild("Crampon gauche") and rig:FindFirstChild("Crampon droit")) then
		return false
	end
	local mask = 0
	for _, part in rig:GetChildren() do
		local index = part:GetAttribute("PoseIndex")
		if index and part:IsA("BasePart") then
			mask = bit32.bor(mask, bit32.lshift(1, index - 1))
		elseif part:GetAttribute("WovenDetail") and part:IsA("MeshPart") and part.TextureContent == Content.none then
			return false
		end
	end
	return bit32.band(mask, 32767) == 32767
end

local function coverage()
	local screen = Instance.new("ScreenGui")
	screen.Name = "PleinAxeAvantMatch"
	screen.DisplayOrder = 8
	screen.ResetOnSpawn = false
	screen.Enabled = false
	local label = Instance.new("TextLabel")
	label.Name = "Effectif"
	label.AnchorPoint = Vector2.new(0, 1)
	label.Position = UDim2.fromScale(0.046, 0.94)
	label.Size = UDim2.fromOffset(240, 32)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 13
	label.BackgroundColor3 = Color3.fromRGB(6, 25, 22)
	label.BackgroundTransparency = 0.16
	label.TextColor3 = Color3.fromRGB(233, 255, 242)
	label.Text = "PRÉPARATION DU TERRAIN"
	label.BorderSizePixel = 0
	label.Parent = screen
	local accent = Instance.new("Frame")
	accent.Size = UDim2.new(0, 3, 1, 0)
	accent.BackgroundColor3 = Color3.fromRGB(64, 250, 140)
	accent.BorderSizePixel = 0
	accent.Parent = label
	screen.Parent = game.Players.LocalPlayer.PlayerGui
	return screen
end

local function readyCount(gate, venue)
	local arena = workspace:FindFirstChild("PleinAxeArena")
	local ground = arena and arena:FindFirstChild("Enceinte")
	local players = arena and arena:FindFirstChild("Footballers")
	if not players or not ground or ground:GetAttribute("Id") ~= venue then
		return 0
	end
	local seen, count = {}, 0
	for _, model in players:GetChildren() do
		local key = model:GetAttribute("MotionId")
		if model:GetAttribute("LaunchId") == gate.id and key and not seen[key] then
			if gate.checked[model] or complete(model) then
				gate.checked[model] = true
				count += 1
				seen[key] = true
			end
		end
	end
	return count
end

function Launch:ready(state, now)
	local gate = self.gate
	if not gate or gate.sent or not state.squadStaged and not state.coverLate then
		return
	end
	-- A model can disappear or lose a component between the last mount
	-- and the end of the fade. Revalidate once, not on every covered frame.
	local final = gate.ready
	if final then
		if Opening.stage ~= "Hidden" or not workspace.CurrentCamera then
			return
		end
		table.clear(gate.checked)
	elseif now < gate.poll then
		return
	end
	gate.poll = now + 0.06
	local count = readyCount(gate, state.venue)
	self.cover.Effectif.Text = string.format("PRÉPARATION DES ÉQUIPES    %02d / 22", count)
	gate.ready = count == 22
	if not final or not gate.ready then
		return
	end
	gate.sent = true
	gate.checked = nil
	self.cover.Enabled = false
	state.coverLate = nil
	if state.phase == "Preparing" and state.isHost then
		self.interface.send("LineupReady", { id = gate.id })
	end
end

function Launch.new(ui, input, audio)
	local self = setmetatable({ interface = ui, input = input, audio = audio }, Launch)
	self.cover = coverage()
	self:lock(true)
	Opening:buildTip(Icons, function(remember)
		if remember then
			self.remember = true
			if self.hasProfile then
				self:loaded(true)
			end
		end
		self:enter()
	end, function(cue)
		audio:ui(cue)
	end)
	UIS.InputBegan:Connect(function(control)
		if Opening.stage ~= "Tip" or GuiService.MenuIsOpen then
			return
		end
		local key = control.KeyCode
		if
			key == Enum.KeyCode.Return
			or key == Enum.KeyCode.KeypadEnter
			or key == Enum.KeyCode.Space
			or key == Enum.KeyCode.ButtonA
		then
			Opening.press(Opening.focus)
		elseif
			key == Enum.KeyCode.Left
			or key == Enum.KeyCode.Up
			or key == Enum.KeyCode.DPadLeft
			or key == Enum.KeyCode.DPadUp
		then
			Opening.choose(1)
		elseif
			key == Enum.KeyCode.Right
			or key == Enum.KeyCode.Down
			or key == Enum.KeyCode.DPadRight
			or key == Enum.KeyCode.DPadDown
		then
			Opening.choose(2)
		elseif key == Enum.KeyCode.Tab then
			Opening.choose(3 - Opening.focus)
		end
	end)
	UIS.InputChanged:Connect(function(control)
		if Opening.stage ~= "Tip" or GuiService.MenuIsOpen or control.KeyCode ~= Enum.KeyCode.Thumbstick1 then
			return
		end
		local p = control.Position
		local axis = if math.abs(p.X) > math.abs(p.Y) then p.X else -p.Y
		if math.abs(axis) > 0.62 then
			Opening.choose(if axis > 0 then 2 else 1)
		end
	end)
	Opening:mark("interface")
	self.deadline = os.clock() + 4.5
	return self
end

function Launch:request(verb, data, state)
	if not starts[verb] then
		return true
	end
	if self.locked or state.isHost == false then
		return false
	end
	self:lock(true)
	self.audio:preparePitch()
	self.pending = verb
	-- A mixed squad and an invited club also need uncached shirt templates.
	-- Use readiness rather than assuming a specific load time for a roster.
	self.waitForKits = (verb == "Start" and data.mode == "Match") or verb == "PlayerPlay" or verb == "CareerPlay"
	self.begin = os.clock()
	self.origin = state.phase
	self.deadline = self.begin + (if self.waitForKits then 10 elseif verb == "PlayerNew" then 9 else 3.25)
	local icon, group, title, detail, angle = describe(verb, data, self.interface)
	Icons.set(Opening.badge, icon, Opening.badge.ImageColor3)
	Opening:transition(group, title, detail, angle)
	return true
end

function Launch:state(state)
	self.current = state
	if state.phase == "Preparing" or (state.scene and state.scene.kind == "Intro") then
		if not self.gate or self.gate.id ~= state.launchId then
			self.gate = { id = state.launchId, poll = 0, checked = {} }
		end
		state.coverLate = not self.gate.sent and state.phase ~= "Preparing"
		self.cover.Enabled = not self.gate.sent
	else
		self.cover.Enabled = false
		state.coverLate = nil
		-- Paused snapshots omit the intro. A validated squad must not
		-- send the camera back to the stands for one frame on resume.
		if not (state.phase == "Paused" and self.gate and self.gate.sent and self.gate.id == state.launchId) then
			self.gate = nil
		end
	end
	Opening:mark("team")
	if not self.locked and state.phase == "Menu" and state.isHost and state.introPending then
		self:enter()
	end
	if self.pending == "PlayerNew" or self.pending == "CareerNew" then
		if
			(self.pending == "PlayerNew" and state.playerCareer) or (self.pending == "CareerNew" and state.career)
		then
			self.confirmed = true
		end
	elseif self.pending and state.phase ~= "Menu" and state.phase ~= self.origin and not self.confirmed then
		self.confirmed = true
		self.venue = state.venue
		self.deadline = os.clock()
			+ (if self.pending == "IntroReady" then 3 elseif state.academy then 0.65 elseif self.waitForKits then 10 else 1.65)
	end
end

function Launch:update(state)
	if self.gate then
		self:ready(state, os.clock())
	end
	if not self.locked then
		return
	end
	local now = os.clock()
	if Opening.stage == "Load" then
		if not self.current then
			return
		end
		local scene = self.interface.menuScene
		if scene.lastFrame and scene.venue.Parent then
			Opening:mark("scene")
		end
		if scene.player.rig then
			Opening:mark("rig")
		end
		local minimum = if GuiService.ReducedMotionEnabled then 0.72 else 3.15
		if now - Opening.started < minimum or (now < self.deadline and not Opening:ready()) then
			return
		end
		if state.phase == "Menu" and not self.interface.settings.hideControllerTip then
			Opening:prompt()
		else
			self:enter()
		end
		self.audio:preparePitch()
	elseif Opening.stage == "Tip" and state.phase ~= "Menu" then
		self:reveal()
	elseif Opening.stage == "Transition" then
		local first = self.pending == "IntroReady"
		if first and not self.confirmed then
			if not state.isHost or not state.introPending then
				self:reveal()
			elseif now > self.nextRequest then
				self.nextRequest = now + 1.5
				self.interface.send("IntroReady")
			end
			return
		end
		local ready = self.confirmed
		if ready and self.venue then
			local arena = workspace:FindFirstChild("PleinAxeArena")
			local ground = arena and arena:FindFirstChild("Enceinte")
			ready = ground and ground:GetAttribute("Id") == self.venue
		end
		-- The technical cover has its own moving stadium shot. Only the
		-- server releases the introduction, after the last local pose.
		local minimum = if first then 1.15 elseif state.academy then 0.64 else 0.43
		local live = self.waitForKits and state.phase == "Playing"
		if live or now >= self.deadline or (ready and (GuiService.ReducedMotionEnabled or now - self.begin >= minimum)) then
			self:reveal()
		end
	end
end

return Launch
