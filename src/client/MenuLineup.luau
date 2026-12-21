-- The menu borrows the starting XI. Never edit its actors, order or outfits.
local Shared = game:GetService("ReplicatedStorage").PleinAxe
local Portraits = require(Shared.ClubPortraits)
local Roster = require(Shared.PortraitRoster)

-- Portraits chosen at full height in the centre's lighting. Keys follow a
-- transfer or a national selection without giving a substitute the same face.
local cover = table.freeze({
	J392770 = true, -- Marseille
	J344600 = true, -- Lens
	J502670 = true, -- Paris
	J1390649 = true, -- Madrid
	J411295 = true, -- Barcelone
})

local function priority(actor)
	local key = Portraits.key(actor.portraitId)
	local grade = actor.rating or 0
	if actor.legendYear then
		return 300 + grade
	end
	if cover[key] then
		return 200 + grade
	end
	-- Prefer individually studied portraits. Only read their metadata, never
	-- construct the other eight models or load their mesh recipes here.
	local studied = key and Roster.study(key)
	return grade + (if studied then 12 else 0) + (if actor.number >= 9 and actor.number <= 11 then 2 else 0)
end

return function(roster, order)
	local hero, runner, partner
	local first, second, third = -math.huge, -math.huge, -math.huge
	for slot = 1, 11 do
		local player = roster[order[slot]]
		if player and not player.keeper then
			local score = priority(player)
			if score > first then
				hero, runner, partner = player, hero, runner
				first, second, third = score, first, second
			elseif score > second then
				runner, partner = player, runner
				second, third = score, second
			elseif score > third then
				partner, third = player, score
			end
		end
	end
	return hero, runner, partner
end
