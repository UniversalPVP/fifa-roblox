-- Local mesh recipes. The game never requests a photograph or a name from the web.
local Design = require(script.Parent.PlayerDesign)
local data = script.Parent.PortraitData
local fields = require(data.Fields)
local slots = require(data.Bindings)
local owners = require(data.Owner)
local edits = require(script.Parent.PortraitEdits)
local api = {}
local cache = setmetatable({}, { __mode = "v" })

function api.key(id)
	return if type(id) == "number" then slots[id] else id
end

function api.get(id)
	local uid = api.key(id)
	local page = owners[uid]
	if not page then
		return nil
	end
	if cache[uid] then
		return cache[uid]
	end
	local raw = require(data[tostring(page)])[uid]
	assert(raw and #raw == 17 + #fields * 2, "Portrait incomplet " .. uid)
	local d = Design.defaults()
	d.photo = true
	for i, key in fields do
		d[key] = tonumber(raw:sub(16 + i * 2, 17 + i * 2), 16) / 10
	end
	d.beard, d.stache, d.iris = tonumber(raw:sub(15, 15)), tonumber(raw:sub(16, 16)), tonumber(raw:sub(17, 17))
	local skin, hair = Color3.fromHex(raw:sub(1, 6)), Color3.fromHex(raw:sub(7, 12))
	local cut = tonumber(raw:sub(13, 14), 16)
	d.browColor = if hair.R > 0.54 then 4 elseif hair.R > 0.28 then 3 else 2
	local patch = edits[uid]
	if patch then
		for k, v in patch do
			if k == "cut" then
				cut = math.clamp(math.round(v), 1, 120)
			elseif k == "skin" then
				skin = Color3.fromHex(v)
			elseif k == "hair" then
				hair = Color3.fromHex(v)
			elseif type(d[k]) == "number" then
				local n = ({ beard = 4, stache = 3, iris = 6, browColor = 6, marks = 5 })[k]
				d[k] = if n then math.clamp(math.round(v), 1, n) else math.clamp(v, 1, 21)
			end
		end
	end
	local look = table.freeze({
		uid = uid,
		skin = skin,
		hair = hair,
		cut = cut,
		beard = hair:Lerp(Color3.fromRGB(28, 21, 21), 0.34),
		morph = table.freeze(d),
	})
	cache[uid] = look
	return look
end

return table.freeze(api)
