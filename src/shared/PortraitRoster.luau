-- Cosmetic lookups only. Preserve the 2.70 hero studies and keep edits out
-- of team selection, player IDs, saved careers and packet data.
local hero = require(script.Parent.PortraitStudy)
local finish = require(script.Parent.PortraitFinish)
local squads = require(script.Parent.PortraitStudyClubs)
local shapes = require(script.Parent.PortraitFinishClubs)
local originals = require(script.Parent.PortraitOriginals)

local roster = {}

function roster.study(id)
	return hero[id] or squads[id] or originals[id]
end

function roster.shape(id)
	return finish[id] or shapes[id] or (originals[id] and originals[id].shape)
end

return table.freeze(roster)
