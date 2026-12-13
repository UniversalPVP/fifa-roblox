-- Execute in the Server DataModel of a PLEIN AXE playtest.
local Server = game:GetService("ServerScriptService"):WaitForChild("PleinAxeServer")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Arena = require(Server.Arena)
local Footballers = require(Server.Footballers)
local Config = require(Shared.Config)
local step = require(Shared.Constants).Match.Step

local footballers = Instance.new("Folder")
footballers.Name = "PivotTestActors"
footballers.Parent = workspace

local sprintTicks = 72
local frameTicks = 2
local solePoints = {
	Vector3.new(0, -0.129, -0.019),
	Vector3.new(0, -0.129, -0.235),
	Vector3.new(0, -0.129, 0.197),
}

local function measure(actor, visual, initialGait, brakeTicks, angle)
	local start = Vector3.new(0, 0, 45)
	local forward = Vector3.xAxis
	local direction = CFrame.Angles(0, angle, 0):VectorToWorldSpace(forward)
	local turnTick = sprintTicks + brakeTicks + 1
	local scale = visual.scale
	actor.pos, actor.face, actor.vel = start, forward, Vector3.zero
	actor.stamina = 1
	actor.matchPace = require(Shared.Constants).Player.MatchPace
	visual.gait, visual.lastPosition, visual.lastTime, visual.locomotion = initialGait, nil, nil, nil
	Arena.pose(visual, start, forward, 0, 0)

	local previous = {}
	local drift, clearance, heldFrames = 0, 0, 0
	local sprintSpeed, firstResponse, alignment, facingAlignment = 0, 0, 0, 0
	for tick = 1, turnTick + 36 do
		actor.sprint = tick <= sprintTicks
		actor.intent = if actor.sprint then forward elseif tick < turnTick then Vector3.zero else direction
		local before = actor.vel
		Footballers.move(actor, step, tick * step)
		if tick == sprintTicks then
			sprintSpeed = actor.vel.Magnitude
		elseif tick == turnTick then
			firstResponse = (actor.vel - before):Dot(direction)
		elseif tick == turnTick + 12 then
			facingAlignment = actor.face:Dot(direction)
		elseif tick == turnTick + 36 then
			alignment = actor.vel:Dot(direction)
		end

		if tick % frameTicks == 0 then
			Arena.pose(visual, actor.pos, actor.face, actor.vel.Magnitude, tick * step, nil, nil, {
				velocity = actor.vel,
				sprint = actor.sprint,
			})
			for index, foot in ipairs(visual.feet) do
				local boot = visual.boots[index].CFrame
				local last = previous[index]
				local anchor = if foot.planted then foot.anchor else nil
				if
					tick > sprintTicks
					and tick <= turnTick + 18
					and anchor
					and last
					and last.anchor
					and (anchor - last.anchor).Magnitude < 0.0001
				then
					heldFrames += 1
					for _, point in ipairs(solePoints) do
						local position = boot * (point * scale)
						local movement = position - last.boot * (point * scale)
						drift = math.max(drift, Vector3.new(movement.X, 0, movement.Z).Magnitude)
						clearance = math.max(clearance, math.abs(position.Y - start.Y))
					end
				end
				previous[index] = { anchor = anchor, boot = boot }
			end
		end
	end
	return drift, clearance, heldFrames, sprintSpeed, firstResponse, alignment, facingAlignment
end

local ok, result = pcall(function()
	local cases, worstDrift, worstClearance, leastHeld = 0, 0, 0, math.huge
	local slowestResponse = math.huge
	local failures = {}
	for _, scale in { 0.96, 1, 1.055 } do
		local actor = Config.newTeam("H", 1, 1, "4-3-3")[11]
		local rig = Arena.spawnFootballer({ footballers = footballers }, actor)
		rig.model:ScaleTo(scale)
		rig.scale = scale
		-- The fixture rescales a finished rig. Production scales it before binding C1.
		for _, link in rig.motors do
			link[4], link[5] = link[3].C1, link[3].C0
		end
		for _, gait in { 0.02, 0.27, 0.52, 0.77 } do
			for _, brakeTicks in { 0, 12 } do
				for _, angle in { math.pi, math.rad(-165) } do
					local drift, clearance, held, speed, response, alignment, facing =
						measure(actor, rig, gait, brakeTicks, angle)
					cases += 1
					worstDrift = math.max(worstDrift, drift)
					worstClearance = math.max(worstClearance, clearance)
					leastHeld = math.min(leastHeld, held)
					slowestResponse = math.min(slowestResponse, response)
					local minimumHeld = if brakeTicks > 0 then 3 else 1
					if
						drift > 0.02
						or clearance > 0.025
						or held < minimumHeld
						or speed < 20
						or response < 0.45
						or alignment < 2
						or facing < 0.7
					then
						table.insert(
							failures,
							string.format(
								"Échelle %.3f, phase %.2f, frein %d, angle %.0f : dérive %.4f, hauteur %.4f, appuis %d, sprint %.2f, réponse %.2f, vitesse retour %.2f, orientation %.2f",
								scale,
								gait,
								brakeTicks,
								math.deg(angle),
								drift,
								clearance,
								held,
								speed,
								response,
								alignment,
								facing
							)
						)
					end
				end
			end
		end
	end
	local summary = string.format(
		"%d demi-tours. Dérive maximale %.4f stud, hauteur maximale %.4f stud, au moins %d images d’appui par essai, réponse minimale %.2f studs/s dès le premier pas serveur.",
		cases,
		worstDrift,
		worstClearance,
		leastHeld,
		slowestResponse
	)
	assert(#failures == 0, summary .. "\n" .. table.concat(failures, "\n"))
	return summary
end)
footballers:Destroy()
assert(ok, result)
return result
