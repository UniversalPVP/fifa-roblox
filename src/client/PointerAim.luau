-- Resolve the surface under the pointer in the same safe viewport used by the match camera.
-- Only a point leaves this module. The server never trusts a client player ID as a pass target.
local Shared = game:GetService("ReplicatedStorage").PleinAxe
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)
local Field, PC = Constants.Field, Constants.Desktop
local Pointer = {}
local passes = { pass = true, through = true, cross = true }
local shots = { shoot = true, finesse = true, lob = true }
local ids, rivals = {}, {}
for i = 1, 11 do
	ids[i] = string.format("H%02d", i)
	rivals[i] = string.format("A%02d", i)
end

function Pointer.project(camera, screen, goalSide)
	local size = camera.ViewportSize
	if screen.X < 0 or screen.Y < 0 or screen.X >= size.X or screen.Y >= size.Y then
		return nil
	end
	local ray = camera:ViewportPointToRay(screen.X, screen.Y)
	local p, d = ray.Origin, ray.Direction
	if goalSide and math.abs(d.X) > 0.0001 then
		local t = (goalSide * Field.HalfLength - p.X) / d.X
		local goal = p + d * t
		if t > 0 and goal.Y >= 0 and goal.Y <= Field.GoalHeight and math.abs(goal.Z) <= Field.GoalHalfWidth then
			return goal, true
		end
	end
	if d.Y >= -0.001 then
		return nil
	end
	local t = -p.Y / d.Y
	if t <= 0 then
		return nil
	end
	local point = p + d * t
	return Math.point(
		math.clamp(point.X, -Field.HalfLength, Field.HalfLength),
		math.clamp(point.Z, -Field.HalfWidth, Field.HalfWidth)
	),
		false
end

function Pointer.move(point, origin)
	local delta = Math.planar(point - origin)
	local weight = math.clamp((delta.Magnitude - PC.StopRadius) / (PC.RunRadius - PC.StopRadius), 0, 1)
	return Math.unit(delta) * weight
end

-- A player can be clicked anywhere from the feet to the shoulders. Project a vertical
-- segment instead of raycasting against stadium geometry or hand-built character parts.
local padding = { 2, 4, 7 }
local function pickPlayer(world, camera, screen, state, assist, candidates)
	local best, hit
	local extra = padding[assist] or 4
	for _, id in candidates do
		if id == state.selected then
			continue
		end
		local model = world:getModel(id)
		local root = model and model.PrimaryPart
		if not root then
			continue
		end
		local foot = Math.planar(root.Position)
		local a, shown = camera:WorldToViewportPoint(foot)
		if not shown then
			continue
		end
		local b = camera:WorldToViewportPoint(foot + Vector3.yAxis * 4.4)
		local axis = Vector2.new(b.X - a.X, b.Y - a.Y)
		local offset = screen - Vector2.new(a.X, a.Y)
		local distance = (offset - axis * math.clamp(offset:Dot(axis) / math.max(1, axis:Dot(axis)), 0, 1)).Magnitude
		if distance < math.clamp(axis.Magnitude * 0.2 + extra, 4, 18) and (not best or distance < best) then
			best, hit = distance, foot
		end
	end
	return hit
end

function Pointer.resolve(world, state, screen, action, assist)
	local camera = workspace.CurrentCamera
	local model = world:getModel(state.selected)
	local root = model and model.PrimaryPart
	if not camera or not root or world.replaying then
		return nil
	end
	local origin = Math.planar(root.Position)
	local side = if (state.half or 1) % 2 == 1 then 1 else -1
	local point, goal = Pointer.project(camera, screen, if shots[action] then side else nil)
	if not point then
		return nil
	end
	local candidates = if passes[action]
		then ids
		elseif action == "tackle" or action == "slide" then rivals
		else nil
	local hit = candidates and pickPlayer(world, camera, screen, state, assist, candidates)
	point = hit or point
	local offset = Math.planar(point - origin)
	if offset.Magnitude < 0.18 then
		return nil
	end
	return point,
		offset.Unit,
		if hit and candidates == ids then "mate" elseif goal then "goal" else "space",
		origin
end

function Pointer.piece(piece, ball, screen)
	local camera = workspace.CurrentCamera
	if not camera then
		return nil
	end
	local side = if piece.facing.X >= 0 then 1 else -1
	local point = Pointer.project(camera, screen, side)
	if not point then
		return nil
	end
	if piece.phase == "Penalty" then
		return math.clamp(point.Z * side / (Field.GoalHalfWidth - Constants.SetPiece.PenaltyAimInset), -1, 1)
	end
	return Math.freeKickLateral(piece.facing, Math.planar(point - ball.Position))
end

return Pointer
