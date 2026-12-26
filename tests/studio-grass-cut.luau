-- Studio Play Solo client at the menu, outside captures or timing passes.
-- Isolated actors and attributes, no remotes. Count real calls to Emit and
-- record requests to the mixer without playing a sound over the live game.
assert(game:GetService("RunService"):IsStudio())
local scripts = game.Players.LocalPlayer.PlayerScripts.PleinAxeClient
local PitchEffects = require(scripts.PitchEffects)
local C = require(game.ReplicatedStorage.PleinAxe.Constants)
local reduced = game:GetService("GuiService").ReducedMotionEnabled
local result = { checks = 0, cycles = 0, stopCalls = 0, steps = 0, contacts = {}, bursts = {}, reduced = reduced }
local fixture = Instance.new("Folder")
local actors, ball = Instance.new("Folder"), Instance.new("Part")
actors.Parent, ball.Parent = fixture, fixture
ball:SetAttribute("ContactSequence", 0)
ball:SetAttribute("BallReset", 1)
local state = { phase = "Playing", selected = "H9", launchId = 1, motionEpoch = 1 }
local camera = { replaying = false }
function camera:getFootballers()
	return actors
end
function camera:getBall()
	return ball
end
function camera:getModel(id)
	return actors:FindFirstChild(id)
end
local steps = {}
for i = 1, 2 do
	steps[i] = { Stop = function()
		result.stopCalls += 1
	end }
end
local audio = { steps = steps }
function audio:step(weight, side, strength)
	result.steps += 1
	result.side, result.strength, result.weight = side, strength, weight
end
function audio:contact(kind)
	result.contacts[kind] = (result.contacts[kind] or 0) + 1
end
local options = { quality = 3 }
local effects = PitchEffects.new(audio, options, C)
effects.grass[1].part.Parent.Parent = fixture
-- Fabric is a separate system with shared stadium flags.
effects.fabric = { shirts = {}, reset = function() end, step = function() end }
local emit = effects.emitGrass
function effects:emitGrass(position, direction, selected, slide, model)
	local count = emit(self, position, direction, selected, slide, model)
	if count then
		table.insert(result.bursts, { owner = model.Name, slide = slide, phase = state.phase,
			particles = count, slot = self.grassSlot, x = position.X, y = position.Y, z = position.Z })
	end
	return count
end
local function actor(name)
	local model = Instance.new("Model")
	model.Name = name
	local function driver(label, x, y)
		local part = Instance.new("Part")
		part.Name, part.Anchored, part.Position = label, true, Vector3.new(x, y, 4)
		part.Parent = model
		return part
	end
	model.PrimaryPart = driver("Root", 12, 2.58)
	local foot = driver("Crampon droit", 12.35, 0.134)
	driver("Crampon gauche", 11.65, 0.134)
	model:SetAttribute("RigScale", 1)
	model:SetAttribute("SlideOrigin", foot.Position)
	model:SetAttribute("SlideDirection", Vector3.xAxis)
	model:SetAttribute("SlideSequence", 3)
	model:SetAttribute("FootfallSequence", 10)
	model:SetAttribute("FootfallStrength", 0.7)
	model:SetAttribute("FootfallSide", 1)
	model.Parent = actors
	return model, foot
end
local model, shoe = actor("H9")
local function check(ok, label)
	assert(ok, label)
	result.checks += 1
end
local function update()
	effects:update(state, camera, 1 / 60)
end
local function trigger(who, key)
	who:SetAttribute(key, who:GetAttribute(key) + 1)
	task.wait()
end
local function cleared()
	check(not next(effects.pendingSteps) and not next(effects.pendingSlides), "residual step/slide")
	check(effects.grassSlot == 0 and effects.nextBurst == 0, "residual slot")
	for _, slot in effects.grass do
		check(slot.busyUntil == 0, "residual emitter")
	end
end
local function run()
	update()
	check(#result.bursts == 0 and result.steps == 0, "played historical attributes")
	local ground = shoe.Position
	shoe.Position = ground + Vector3.yAxis
	trigger(model, "FootfallSequence")
	update()
	check(result.steps == 0 and effects.pendingSteps[model], "airborne step")
	shoe.Position = ground
	update()
	update()
	check(result.steps == 1 and result.side == 1 and result.weight == 1
		and math.abs(result.strength - 0.7) < 0.001, "step timing / strength")
	if not reduced then
		check(#result.bursts == 1 and result.bursts[1].particles == 3, "missing step spray")
	end
	trigger(model, "FootfallSequence")
	trigger(model, "SlideSequence")
	update()
	check(result.steps == 1, "duplicate step on slide")
	if not reduced then
		local spray = result.bursts[2]
		check(spray and spray.owner == "H9" and spray.slide and spray.particles == 6, "missing tackle spray")
		check((effects.grass[spray.slot].part.Position - Vector3.new(ground.X, 0.045, ground.Z)).Magnitude < 0.001,
			"spray not at rendered boot")
	end
	local afterSlide = #result.bursts
	state.phase = "Goal"
	ball:SetAttribute("NetHit", Vector3.new(0, 3, 0))
	ball:SetAttribute("NetIncoming", Vector3.xAxis * 62)
	ball:SetAttribute("NetNormal", -Vector3.xAxis)
	ball:SetAttribute("NetSequence", 1)
	ball:SetAttribute("FrameSequence", 1)
	ball:SetAttribute("ContactSequence", 1)
	ball:SetAttribute("ContactKind", "net")
	update()
	update()
	cleared()
	check(result.stopCalls == 2, "step channel survived cut")
	check(result.contacts.net == 1 and result.contacts.post == 1 and effects.impact, "net/post not preserved")
	for i = 1, 5 do
		state.phase = "Goal"
		update()
		trigger(model, "SlideSequence")
		trigger(model, "FootfallSequence")
		update()
		camera.replaying = true
		camera.playback = { fullScreen = true, sampleTime = workspace:GetServerTimeNow() }
		ball:SetAttribute("NetSequence", 1 + i)
		ball:SetAttribute("FrameSequence", 1 + i)
		ball:SetAttribute("ContactSequence", 1 + i)
		ball:SetAttribute("ContactKind", "shoot")
		trigger(model, "SlideSequence")
		update()
		camera.replaying, camera.playback = false, nil
		state.phase = "Kickoff"
		ball:SetAttribute("BallReset", 1 + i)
		update()
		state.phase = "Playing"
		update()
		cleared()
		check(result.steps == 1 and #result.bursts == afterSlide, "repeated grass or step")
		check(not result.contacts.shoot and result.contacts.net == 1 and result.contacts.post == 1, "repeated impact")
		check(not effects.impact, "net hit survived reset")
		result.cycles += 1
	end
	for _, phase in { "Paused", "Halftime", "Fulltime", "Preparing", "Menu", "Kickoff" } do
		trigger(model, "SlideSequence")
		state.phase = phase
		update()
		cleared()
		trigger(model, "FootfallSequence")
		state.phase = "Playing"
		update()
		check(#result.bursts == afterSlide and result.steps == 1, phase .. " leakage")
	end
	state.scene = { kind = "Miss" }
	update()
	trigger(model, "SlideSequence")
	state.scene = nil
	update()
	state.academy = { phase = "Active", resetIn = 1 }
	update()
	trigger(model, "SlideSequence")
	state.academy = nil
	update()
	trigger(model, "SlideSequence")
	state.motionEpoch += 1
	update()
	trigger(model, "SlideSequence")
	state.launchId += 1
	update()
	check(#result.bursts == afterSlide and result.steps == 1, "hidden scene leakage")
	model:SetAttribute("SlideOrigin", Vector3.new(-40, 0.14, 16))
	trigger(model, "SlideSequence")
	update()
	check(#result.bursts == afterSlide, "stale slide position")
	effects.pendingSlides[model] = os.clock() - 0.25
	model:SetAttribute("SlideOrigin", ground)
	update()
	check(not effects.pendingSlides[model] and #result.bursts == afterSlide, "stale slide deadline")
	local substitute = actor("H8")
	task.wait()
	update()
	check(effects.steps[substitute] and #result.bursts == afterSlide, "substitution replayed history")
	trigger(substitute, "FootfallSequence")
	substitute.Parent = nil
	task.wait()
	update()
	check(not effects.steps[substitute] and result.steps == 1, "substitute retained")
	substitute:Destroy()
	options.quality = 1
	state.motionEpoch += 1
	update()
	trigger(model, "FootfallSequence")
	ball:SetAttribute("ContactSequence", 7)
	ball:SetAttribute("ContactKind", "shoot")
	update()
	check(result.steps == 2 and result.contacts.shoot == 1 and #result.bursts == afterSlide, "low quality audio")
	options.quality = 3
	if not reduced then
		for i = 1, 4 do
			local p = ground + Vector3.xAxis * (0.03 * i)
			check(effects:emitGrass(p, Vector3.xAxis, true, true, model) == 6, "pool " .. i)
		end
		local before = effects.grass[1].part.CFrame
		check(not effects:emitGrass(ground, -Vector3.xAxis, true, true, model)
			and effects.grass[1].part.CFrame == before, "active emitter reused")
	end
	state.phase = "Menu"
	update()
	cleared()
end
local ok, err = pcall(run)
effects:watchFootballers(nil)
fixture:Destroy()
assert(ok, tostring(err))
return result
