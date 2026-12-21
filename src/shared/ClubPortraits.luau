-- Local mesh recipes. The game never requests a photograph or a name from the web.
local Design = require(script.Parent.PlayerDesign)
local data = script.Parent.PortraitData
local pages = script.Parent.RosterData
local extra = require(pages.Extra)
local fields = require(data.Fields)
local slots = require(data.Bindings)
local owners = require(data.Owner)
local roster = require(script.Parent.PortraitRoster)
local edits = require(script.Parent.PortraitEdits)
local fits = require(script.Parent.PortraitFit)
local profiles = require(script.Parent.HairProfiles)
local reviews = require(script.Parent.PortraitPass)
local vintage = require(script.Parent.RetroPortraits)
local legends = require(script.Parent.LegendProfiles).looks
local api = {}
local cache = setmetatable({}, { __mode = "v" })

function api.key(id)
	return if type(id) == "number" then slots[id] or extra[id] else id
end

-- Used only for local gallery and QA enumeration. Don't load all pages
-- to build a single XI or duplicate dual registrations.
function api.catalogue()
	local all, assignments = table.clone(owners), table.clone(slots)
	for id, value in extra do
		if type(id) == "number" then
			assignments[id] = value
		else
			all[id] = value
		end
	end
	return all, assignments
end

function api.get(id)
	local uid = api.key(id)
	if legends[uid] or vintage[uid] then
		return legends[uid] or vintage[uid]
	end
	local page = owners[uid] or extra[uid]
	if not page then
		return nil
	end
	if cache[uid] then
		return cache[uid]
	end
	local baked = require(pages[tostring(math.ceil(page / 8))])[uid]
	local raw = if owners[uid] then require(data[tostring(page)])[uid] else baked:sub(145, 227)
	assert(raw and #raw == 17 + #fields * 2, "Portrait incomplet " .. uid)
	local d = Design.defaults()
	d.photo = true
	for i, key in fields do
		d[key] = tonumber(raw:sub(16 + i * 2, 17 + i * 2), 16) / 10
	end
	-- Infer conservative starting points from the existing recipe only.
	-- These are art controls, not additional measurements from photographs.
	local function related(a, gain, b, weight)
		return math.clamp(math.round(11 + (a - 11) * gain + (b - 11) * weight), 3, 19)
	end
	d.lowerFace = related(d.heightHead, 0.53, d.chin, 0.32)
	d.eyeLevel = related(d.browHeight, -0.42, d.heightHead, 0.18)
	d.browLevel = related(d.arch, 0.47, d.opening, 0.24)
	d.irisSize = related(d.eyeSize, 0.45, d.opening, 0.15)
	d.lidFold = related(d.orbit, 0.55, d.opening, -0.34)
	d.nasalRoot = related(d.nose, 0.53, d.spacing, 0.24)
	d.noseLength = related(d.heightHead, 0.4, d.tip, 0.36)
	d.projection = related(d.bridge, 0.24, d.tip, -0.41)
	d.flare = related(d.nose, 0.54, d.bridge, -0.25)
	d.convexity = related(d.bridge, 0.46, d.tip, 0.17)
	d.chinWidth = related(d.jaw, 0.46, d.chin, 0.36)
	d.cheekLevel = related(d.cheek, 0.48, d.heightHead, 0.26)
	d.hollow = related(d.cheek, 0.42, d.girth, -0.54)
	d.mouthLevel = related(d.chin, 0.36, d.tip, -0.16)
	d.bow = related(d.lips, 0.54, d.mouth, -0.22)
	d.beard, d.stache, d.iris = tonumber(raw:sub(15, 15)), tonumber(raw:sub(16, 16)), tonumber(raw:sub(17, 17))
	local skin, hair = Color3.fromHex(raw:sub(1, 6)), Color3.fromHex(raw:sub(7, 12))
	local cut = tonumber(raw:sub(13, 14), 16)
	local fit = fits[uid]
	if fit then
		local style = tonumber(fit:sub(1, 2), 16)
		if style > 0 then
			cut = style
		end
		if fit:byte(3) > 48 then
			d.stache = fit:byte(3) - 48
		end
		if fit:byte(4) > 48 then
			d.beard = fit:byte(4) - 48
		end
		local tint = fit:sub(5, 10)
		if tint ~= "000000" then
			hair = Color3.fromHex(tint)
		end
	end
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
	local study = roster.study(uid)
	if study then
		cut = study.cut or cut
		d.beard, d.stache = study.beard, study.stache
		skin = Color3.fromHex(study.skin)
		if study.hair then
			hair = Color3.fromHex(study.hair)
		end
	end
	local fitHair = profiles.get(uid)
	if fitHair then
		cut = fitHair.cut
		if fitHair.tint then
			hair = Color3.fromHex(fitHair.tint)
		end
	end
	-- Review is keyed by the canonical UID, never by a team slot. A
	-- verified colour also applies to heads without a measured scalp.
	local review = reviews[uid]
	if review then
		if review.skin and not study then
			skin = Color3.fromHex(review.skin)
		end
		if review.hair and not fitHair then
			hair = Color3.fromHex(review.hair)
		end
		cut = review.cut or cut
		if review.form then
			for key, value in review.form do
				if type(d[key]) == "number" then
					d[key] = value
				end
			end
		end
	end
	local look = table.freeze({
		uid = uid,
		section = baked,
		source = baked:sub(1, 1),
		skin = skin,
		hair = hair,
		cut = cut,
		fitHair = fitHair,
		beard = hair:Lerp(Color3.fromRGB(28, 21, 21), 0.34),
		morph = table.freeze(d),
	})
	cache[uid] = look
	return look
end

return table.freeze(api)
