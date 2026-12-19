local Config = require(script.Parent.Config)

local Equipment = require(script.Parent.PlayerEquipment)
local Design = require(script.Parent.PlayerDesign)
local Identity = {}
local rgb = Color3.fromRGB

Identity.Roles = table.freeze({
	{ "DC", "Défenseur central" },
	{ "MC", "Milieu axial" },
	{ "AG", "Ailier gauche" },
	{ "AD", "Ailier droit" },
	{ "BU", "Avant-centre" },
})
Identity.Skins = table.freeze({
	{ "Clair", rgb(235, 190, 160) },
	{ "Doré", rgb(211, 157, 115) },
	{ "Mat", rgb(182, 121, 78) },
	{ "Brun", rgb(143, 91, 62) },
	{ "Foncé", rgb(104, 64, 46) },
	{ "Ivoire", rgb(247, 214, 189) },
	{ "Cuivré", rgb(165, 104, 68) },
})
Identity.Hairs = table.freeze({
	{ "Noir", rgb(31, 26, 34) },
	{ "Brun", rgb(63, 40, 35) },
	{ "Châtain", rgb(109, 66, 39) },
	{ "Blond", rgb(222, 169, 84) },
	{ "Auburn", rgb(141, 63, 42) },
	{ "Roux", rgb(180, 95, 55) },
	{ "Gris", rgb(106, 104, 108) },
})
local platinum = rgb(238, 224, 195)
function Identity.hairTint(index)
	if index == 9 then
		return platinum
	end
	local choice = index and Identity.Hairs[index - 1]
	return if choice then choice[2] else nil
end

Identity.Hairstyles = require(script.Parent.HairCatalogue)
Identity.Builds = table.freeze({ "Équilibré", "Élancé", "Robuste" })
Identity.Feet = table.freeze({ { "D", "Droit" }, { "G", "Gauche" } })
Identity.FallbackName = "Joueur du Méridien"

local function integer(value, maximum)
	return type(value) == "number" and value >= 1 and value <= maximum and value % 1 == 0
end

function Identity.cleanName(value)
	if type(value) ~= "string" or #value > 104 then
		return nil
	end
	local name = string.gsub(string.gsub(value, "^ +", ""), " +$", ""):gsub(" +", " ")
	local length = utf8.len(name)
	if not length or length < 2 or length > 26 then
		return nil
	end
	local letters = 0
	for _, code in utf8.codes(name) do
		if
			(code >= 65 and code <= 90)
			or (code >= 97 and code <= 122)
			or (code >= 0xC0 and code <= 0x24F and code ~= 0xD7 and code ~= 0xF7)
		then
			letters += 1
		elseif code ~= 32 and code ~= 45 and code ~= 39 and code ~= 0x2019 then
			return nil
		end
	end
	return if letters >= 2 then name else nil
end

function Identity.roleLabel(position)
	for _, role in Identity.Roles do
		if role[1] == position then
			return role[2]
		end
	end
	return nil
end

function Identity.validate(raw)
	if type(raw) ~= "table" then
		return nil
	end
	local name = Identity.cleanName(raw.name)
	if not name then
		return nil
	end
	if
		not Identity.roleLabel(raw.position)
		or (raw.foot ~= "D" and raw.foot ~= "G")
		or not Config.isClub(raw.club)
		or not integer(raw.number, 99)
		or not integer(raw.skin, #Identity.Skins)
		or not integer(raw.hair, #Identity.Hairs)
		or not integer(raw.hairStyle, #Identity.Hairstyles)
		or (raw.equipment ~= nil and not Equipment.decode(raw.equipment))
		or (raw.design ~= nil and not Design.decode(raw.design))
		or (raw.bodyBuild ~= nil and not integer(raw.bodyBuild, #Identity.Builds))
	then
		return nil
	end
	return {
		name = name,
		position = raw.position,
		foot = raw.foot,
		club = raw.club,
		number = raw.number,
		skin = raw.skin,
		hair = raw.hair,
		hairStyle = raw.hairStyle,
		bodyBuild = raw.bodyBuild or 1,
		design = raw.design,
		equipment = raw.equipment,
	}
end

function Identity.defaults(club: number?)
	return {
		name = "",
		position = "MC",
		foot = "D",
		club = if Config.isClub(club) then club else 1,
		number = 18,
		skin = 2,
		hair = 2,
		hairStyle = 1,
		bodyBuild = 1,
	}
end

function Identity.actor(profile)
	local club = Config.Clubs[profile.club]
	return {
		id = "Carriere",
		name = profile.name,
		number = profile.number,
		clubIndex = profile.club,
		position = profile.position,
		foot = profile.foot,
		color = club.color,
		accent = club.accent,
		skin = Identity.Skins[profile.skin][2],
		hair = Identity.Hairs[profile.hair][2],
		hairStyle = profile.hairStyle,
		bodyBuild = profile.bodyBuild,
		design = profile.design,
		equipment = profile.equipment,
	}
end

return table.freeze(Identity)
