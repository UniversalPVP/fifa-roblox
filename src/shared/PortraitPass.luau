-- Sparse, photo-specific edits shared by a club and its national selection.
-- Keep the measured source tables and the player's editor presets immutable.
local base = require(script.Parent.PortraitReview)
local west = require(script.Parent.StarFinishWest)
local south = require(script.Parent.StarFinishSouth)
local world = require(script.Parent.StarFinishWorld)
local focus = require(script.Parent.StarFinishFocus)
local cache = {}
local channels = {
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
local function lookup(_, id)
	local change = focus[id] or west[id] or south[id] or world[id]
	local source = base[id]
	if not change then
		return source
	end
	local entry = table.clone(source or {})
	for key, value in change do
		if type(value) == "table" then
			local merged = table.clone(entry[key] or {})
			for channel, setting in value do
				if key == "shape" then
					local n = table.find(channels, channel) or channel
					if channels[n] then
						merged[channels[n]] = nil
					end
					merged[n] = setting
				else
					merged[channel] = setting
				end
			end
			entry[key] = table.freeze(merged)
		else
			entry[key] = value
		end
	end
	cache[id] = table.freeze(entry)
	return entry
end
return setmetatable(cache, { __index = lookup, __metatable = "PortraitPass" })
