-- Cosmetic lookups only. Preserve the 2.70 hero studies and keep edits out
-- of team selection, player IDs, saved careers and packet data.
local hero = require(script.Parent.PortraitStudy)
local finish = require(script.Parent.PortraitFinish)
local squads = require(script.Parent.PortraitStudyClubs)
local shapes = require(script.Parent.PortraitFinishClubs)
local originals = require(script.Parent.PortraitOriginals)
local reviews = require(script.Parent.PortraitPass)
local retro = require(script.Parent.RetroPortraits)

local roster = {}
-- Weak values keep the second lookup in PortraitContours cheap without
-- allocating a permanent second copy of every team's study at startup.
local studies = setmetatable({}, { __mode = "v" })
local contours = setmetatable({}, { __mode = "v" })

local channels = {}
for index, name in
	{
		"stretch",
		"eye",
		"span",
		"ala",
		"mouth",
		"noseY",
		"mouthY",
		"cheek",
		"jaw",
		"chin",
		"tip",
		"upperLip",
		"lowerLip",
		"aperture",
		"tilt",
		"lipTilt",
	}
do
	channels[name] = index
end

function roster.study(id)
	if retro[id] then
		return retro[id].study
	end
	local source = hero[id] or squads[id] or originals[id]
	local review = reviews[id]
	if not review or not (source or review.study) then
		return source
	end
	if studies[id] then
		return studies[id]
	end
	-- A photographic correction should reach the bristles and eyelids,
	-- not just the head recipe. Never mutate a shared preset.
	local row = if source then table.clone(source) else {}
	if review.study then
		for key, value in review.study do
			row[key] = value
		end
	end
	row.skin = review.skin or row.skin
	if not row.skin then
		return nil
	end
	row.hair = review.hair or row.hair
	row.cut = review.cut or row.cut
	if review.form then
		row.beard = review.form.beard or row.beard
		row.stache = review.form.stache or row.stache
	end
	studies[id] = table.freeze(row)
	return row
end

function roster.shape(id)
	if retro[id] then
		return retro[id].shape
	end
	local source = finish[id] or shapes[id] or (originals[id] and originals[id].shape)
	local patch = reviews[id] and reviews[id].shape
	if not patch then
		return source
	end
	if contours[id] then
		return contours[id]
	end
	-- Absolute channel values in PortraitFinish units. A sparse correction
	-- replaces only the observed landmarks and leaves other offsets intact.
	local result = if source then table.clone(source) else table.create(16, 0)
	for key, value in patch do
		result[channels[key] or key] = value
	end
	contours[id] = table.freeze(result)
	return result
end

return table.freeze(roster)
