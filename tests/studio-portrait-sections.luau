-- Studio Play, client. Load the reviewed portraits from their actual club
-- recipes. Move their heads through a turn, sprint and stop off the field.
local S = game.ReplicatedStorage.PleinAxe
local Face, Portraits = require(S.FootballerFace), require(S.ClubPortraits)
local ids = {
	"S044-13", "J764859", "J540182", "J674369", "J1197308", "J203357",
	"J1193579", "J542858", "J1005835", "J570597", "J1346738", "J390379",
	"J999127", "J1063787", "J324851", "J661154", "J351749", "J1004725",
}
local report = { tested = 0, moving = {}, fixed = {}, steps = 0 }

local function exercise(model, id)
	local p = assert(Portraits.get(id), id)
	local root = Instance.new("Part")
	root.Anchored = true
	root.Parent = model
	local head = Face.make(model, root, { skin = p.skin, hair = p.hair, morph = p.morph, matchKit = true }, false, p)
	local limit = time() + 10
	repeat
		task.wait()
	until (model:GetAttribute("SculptPending") or 0) == 0 or time() > limit
	assert((model:GetAttribute("SculptPending") or 0) == 0 and not model:FindFirstChild("Volume de secours", true), id)
	local hair, fibres = head.Coiffure, head:FindFirstChild("Fibres")
	local base = hair.Base
	local moved = false
	assert(#head["Coupe distante"].Base:GetChildren() == 0, id)
	local elapsed = 0
	for _, fps in { 30, 60 } do
		local dt = 1 / fps
		local position = Vector3.zero
		for i = 0, fps do
			local t = i / fps
			elapsed += dt
			local turn = CFrame.Angles(0, math.min(1, t * 2) * 1.4, 0)
			position += turn.LookVector * dt * (if t < 0.62 then 23 else 0)
			head.CFrame = CFrame.new(position) * turn
			Face.step(head, elapsed, dt, nil, i == 0)
			assert(base.Transform == CFrame.identity, id .. " racines")
			for _, bone in base:GetChildren() do
				local pose = bone.Transform
				if fibres then
					assert(fibres.Base[bone.Name].Transform == pose, id .. " fibres")
				end
				local _, angle = pose:ToAxisAngle()
				assert(pose.Position.Magnitude < 0.05 and math.abs(angle) < 0.12, id .. " amplitude")
				moved = moved or pose ~= CFrame.identity
			end
			report.steps += 1
		end
	end
	assert(moved or #base:GetChildren() == 0, id .. " mouvement absent")
	table.insert(if moved then report.moving else report.fixed, id)
	report.tested += 1
end

for _, id in ids do
	local model = Instance.new("Model")
	local ok, err = pcall(exercise, model, id)
	model:Destroy()
	assert(ok, tostring(err))
end
return game.HttpService:JSONEncode(report)
