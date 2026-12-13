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
	Opening:reveal(function()
		self:lock(false)
	end)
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
		self:reveal()
	end
end

function Launch.new(ui, input, audio)
	local self = setmetatable({ interface = ui, input = input, audio = audio }, Launch)
	self:lock(true)
	Opening:buildTip(Icons, function(remember)
		if remember then
			self.remember = true
			if self.hasProfile then
				self:loaded(true)
			end
		end
		self:reveal()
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
	self.begin = os.clock()
	self.origin = state.phase
	self.deadline = self.begin + (if verb == "PlayerNew" then 9 else 3.25)
	local icon, group, title, detail, angle = describe(verb, data, self.interface)
	Icons.set(Opening.badge, icon, Opening.badge.ImageColor3)
	Opening:transition(group, title, detail, angle)
	return true
end

function Launch:state(state)
	Opening:mark("team")
	if self.pending == "PlayerNew" or self.pending == "CareerNew" then
		if
			(self.pending == "PlayerNew" and state.playerCareer) or (self.pending == "CareerNew" and state.career)
		then
			self.confirmed = true
		end
	elseif self.pending and state.phase ~= "Menu" and state.phase ~= self.origin and not self.confirmed then
		self.confirmed = true
		self.venue = state.venue
		self.deadline = os.clock() + (if state.academy then 0.22 else 1.65)
	end
end

function Launch:update(state)
	if not self.locked then
		return
	end
	local now = os.clock()
	if Opening.stage == "Load" then
		if state.phase == "Menu" and state.introPending then
			return
		end
		local scene = self.interface.menuScene
		if scene.lastFrame and scene.venue.Parent then
			Opening:mark("scene")
		end
		if scene.player.rig then
			Opening:mark("rig")
		end
		if
			now < self.deadline
			and state.phase == "Menu"
			and (not Opening:ready() or (not GuiService.ReducedMotionEnabled and now - Opening.started < 0.46))
		then
			return
		end
		if state.phase == "Menu" and not self.interface.settings.hideControllerTip then
			Opening:prompt()
		else
			self:reveal()
		end
		self.audio:preparePitch()
	elseif Opening.stage == "Tip" and state.phase ~= "Menu" then
		self:reveal()
	elseif Opening.stage == "Transition" then
		local ready = self.confirmed
		if ready and self.venue then
			local arena = workspace:FindFirstChild("PleinAxeArena")
			local ground = arena and arena:FindFirstChild("Enceinte")
			ready = ground and ground:GetAttribute("Id") == self.venue
		end
		if now >= self.deadline or (ready and (GuiService.ReducedMotionEnabled or now - self.begin >= 0.43)) then
			self:reveal()
		end
	end
end

return Launch
