-- Only close grooms have moving tips. Skin weights belong to the shared
-- mesh, while a face owns the motion history of its own two bones.
local Motion = {}
local v, zero = Vector3.new, Vector3.zero
local clamp = math.clamp

function Motion.targets(head)
	return { Pointes = head, Longueurs = head }
end

function Motion.bind(g, scale, style, traits)
	g.bindRoot = true
	local fit = traits and traits.fitHair
	-- Stubble and tight cornrows follow the skull, including in the editor.
	if style == 13 or style == 7 or (style >= 89 and style <= 96 and not (fit and fit.braids)) then
		return
	end
	local short = style == 1 or style == 5 or (style >= 17 and style <= 32) or (fit and (fit.crop or fit.waves))
	local tied = style == 8 or (style >= 105 and style <= 112)
	local crown = if short then 0.24 elseif tied then 0.32 else 1
	local offset = (traits and traits.offset) or zero
	for _, pt in g.points do
		local guide = pt.hairWeight
		if guide == 0 then
			continue
		end
		local p = pt.p / scale - offset
		local x, y, z = math.abs(p.X), p.Y, p.Z
		-- The forehead, close sideburns and the area around the ears stay
		-- attached. A free tail can extend behind the skull or below the ear.
		local overhang = math.max(z - 0.43, math.min(x - 0.28, 0.05 - y))
		local fall = math.min(-y - 0.025, math.max(x - 0.255, z - 0.33) * 4)
		local length = clamp(math.max(overhang * 8, fall * 4), 0, 1)
		local axis, weight
		if not short and length > 0 then
			axis = "Longueurs"
			weight = length * (guide or length) * (if tied then 0.28 else 1)
		else
			-- Continuous surfaces have no strand parameter. Only the raised
			-- crown flexes there, with a much smaller excursion than free tips.
			local lift = clamp((y - 0.33) * 7, 0, 1)
			axis = "Pointes"
			local taper = clamp(math.min(y - 0.11, 0.43 - z) * 5, 0, 1)
			weight = crown * taper * (guide or 0.55 * lift * lift)
		end
		if weight > 0.005 then
			if not g.axes[axis] then
				g:axis(axis, (offset + v(0, 0.03, 0.04)) * scale)
			end
			pt.axis, pt.weight = axis, clamp(weight, 0, 1)
		end
	end
end

local function sync(state)
	if state.tipComb and state.tips then
		state.tipComb.Transform = state.tips.Transform
	end
	if state.lengthComb and state.lengths then
		state.lengthComb.Transform = state.lengths.Transform
	end
end
local function reset(state)
	state.velocity, state.deflection, state.rate = zero, zero, zero
	state.asleep = true
	if state.tips then
		state.tips.Transform = CFrame.identity
	end
	if state.lengths then
		state.lengths.Transform = CFrame.identity
	end
	sync(state)
end

function Motion.step(face, head, clock, dt, still)
	local state = face.hairMotion
	if state == nil then
		local hair = head:FindFirstChild("Coiffure")
		local base = hair and hair:FindFirstChild("Base")
		local tips = base and base:FindFirstChild("Pointes")
		local lengths = base and base:FindFirstChild("Longueurs")
		state = if tips or lengths then { tips = tips, lengths = lengths } else false
		local combs = head:FindFirstChild("Fibres")
		if state and combs then
			state.tipComb = combs.Base:FindFirstChild("Pointes")
			state.lengthComb = combs.Base:FindFirstChild("Longueurs")
		end
		face.hairMotion = state
	end
	if not state then
		return
	end

	local frame, previous, last = head.CFrame, state.frame, state.clock
	state.frame, state.clock = frame, clock
	-- Drop history on LOD re-entry, replay seeks, cuts and reduced motion.
	if still or not previous or dt <= 0 or dt > 0.14 or clock <= last or clock - last > dt + 0.018 then
		if not state.asleep then
			reset(state)
		end
		return
	end
	if frame == previous then
		if state.asleep then
			return
		end
		if
			state.velocity.Magnitude < 0.002
			and state.deflection.Magnitude < 0.0005
			and state.rate.Magnitude < 0.01
		then
			reset(state)
			return
		end
	end
	state.asleep = false
	local velocity = (frame.Position - previous.Position) / dt
	if velocity.Magnitude > 52 or frame.LookVector:Dot(previous.LookVector) < 0.25 then
		reset(state)
		return
	end

	-- Separate steady drag from the brief impulse of starting, braking or
	-- jumping. Head orientation supplies turns, nods and lateral rolls too.
	local previousVelocity = state.velocity
	state.velocity = previousVelocity:Lerp(velocity, 1 - math.exp(-12 * dt))
	local lag = frame:VectorToObjectSpace((previousVelocity - velocity) / 18 - state.velocity / 34)
	local look = frame:VectorToObjectSpace(previous.LookVector)
	local up = frame:VectorToObjectSpace(previous.UpVector)
	local drive = lag * v(1, 1.65, 1) + v(up.X - look.X, -look.Y, up.Z) / (dt * 9)
	if drive.Magnitude > 1 then
		drive = drive.Unit
	end

	-- Exact critical damping for a constant target over the sample. No
	-- per-frame stiffness, random flutter or overshoot on a slow client.
	local frequency = if state.lengths then 22 else 34
	local decay = math.exp(-frequency * dt)
	local error = state.deflection - drive
	local slope = state.rate + error * frequency
	state.rate = (state.rate - slope * (frequency * dt)) * decay
	local d = drive + (error + slope * dt) * decay
	state.deflection = d
	if state.tips then
		-- Tilt around the skull instead of driving a fringe through the brow.
		state.tips.Transform = CFrame.new(0, d.Y * 0.005 * face.scale, 0)
			* CFrame.Angles(d.Z * 0.027, 0, -d.X * 0.03)
	end
	if state.lengths then
		-- Yaw slides the lengths tangentially past the ears. Limit travel
		-- toward the nape more tightly than travel away from it.
		local travel = v(0, d.Y * 0.021, math.max(-0.006, d.Z * 0.042))
		state.lengths.Transform = CFrame.new(travel * face.scale) * CFrame.Angles(0, d.X * 0.095, 0)
	end
	sync(state)
end

return table.freeze(Motion)
