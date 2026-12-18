-- Run in the Server DataModel of a PLEIN AXE playtest.
local server = game:GetService("ServerScriptService").PleinAxeServer
local shared = game:GetService("ReplicatedStorage").PleinAxe
local Profiles = require(server.Profiles)
local ManagerCareer = require(server.ManagerCareer)
local PlayerCareer = require(server.PlayerCareer)
local Identity = require(shared.PlayerIdentity)
local Controls = require(shared.Controls)

local playerId = 1782
local draft = Identity.defaults(2)
draft.name = "Maël Arven"
local identity = assert(Identity.validate(draft))
local rawPlayer = PlayerCareer.serialize(PlayerCareer.new(identity))
rawPlayer.identity = table.clone(rawPlayer.identity)
rawPlayer.identity.bodyBuild = nil
local rawManager = ManagerCareer.serialize(ManagerCareer.new(2, 54321))
rawManager.deals = nil
rawManager.oldDisplayLabel = "Club"

local stored = {
	manager = rawManager,
	playerCareer = rawPlayer,
	settings = {
		layout = "AZERTY",
		assist = 1,
		touchOrder = "12245",
		moveDeadzone = 99,
		bindings = { keyboard = { pause = "Z" }, gamepad = { pause = "ButtonStart", call = "DPadLeft" } },
	},
}
local store = {
	GetAsync = function()
		return stored
	end,
	UpdateAsync = function(_, _, transform)
		stored = transform(stored)
		return stored
	end,
}

local function join(profiles)
	local profile = profiles.join(playerId)
	for _ = 1, 60 do
		if profile.preferenceStatus ~= "loading" then
			break
		end
		task.wait()
	end
	assert(profile.preferenceStatus == "ready", "Le profil doit être chargé")
	return profile
end

local last = #require(shared.AcademyCatalog).Intro
local legacy = stored
stored = nil
local trial = Profiles.new(store)
local parallel = Profiles.new(store)
assert(join(trial).introStep == 0 and join(parallel).introStep == 0, "Nouveau joueur")
trial.checkpoint(playerId, 4)
trial.checkpoint(playerId, 1)
assert(trial.release(playerId) and stored.introStep == 4, "La progression résiste aux étapes en retard")
local resume = Profiles.new(store)
assert(join(resume).introStep == 4, "Reprise de la passe en profondeur")
resume.checkpoint(playerId, last)
assert(resume.release(playerId))
parallel.checkpoint(playerId, 3)
assert(parallel.release(playerId))
assert(join(Profiles.new(store)).introStep == last, "Une écriture concurrente ne réactive pas le tutoriel")
stored = legacy

local firstServer = Profiles.new(store)
local otherServer = Profiles.new(store)
local first = join(firstServer)
local stale = join(otherServer)
assert(first.introStep == last, "Anciennes sauvegardes dispensées")
assert(first.playerCareer.identity.bodyBuild == 1, "La carrure par défaut complète l'ancien profil")
local settings = first.preferences.settings
assert(Controls.resolve(settings, "gamepad", "ButtonSelect") == "pause", "La pause doit rester accessible")
assert(not Controls.resolve(settings, "gamepad", "ButtonStart"), "Le bouton Roblox est réservé")
assert(
	Controls.resolve(settings, "gamepad", "DPadLeft") == "call",
	"Les autres raccourcis doivent être conservés"
)
assert(Controls.resolve(settings, "keyboard", "Z") == "pause", "La touche personnalisée doit rester prioritaire")
assert(Controls.glyphs(settings, "keyboard", "moveUp") == "Up", "L’alias actif doit rester affiché")
assert(settings.hideControllerTip == false, "Premier accueil sur un profil existant")
assert(
	settings.shotAssist == 1 and settings.touchOrder == "12345" and settings.moveDeadzone == 3,
	"Migration et rejet des valeurs invalides"
)
local preferences = require(shared.Preferences).sanitize({ settings = settings }).settings
preferences.shotAssist, preferences.moveDeadzone, preferences.aimDeadzone, preferences.sensitivity = 3, 1, 5, 4
preferences.touchOrder = "52341"
assert(Controls.assign(preferences, "keyboard", "pass", "U"))
assert(Controls.assign(preferences, "mouse", "cross", "MouseButton2"))
assert(Controls.assign(preferences, "gamepad", "moveStick", "Thumbstick2"))
assert(settings.quality == 2, "Qualité équilibrée sur les profils historiques")
assert(
	settings.touchSize == 2 and settings.touchOpacity == 2 and settings.touchPosition == 2,
	"Ancien profil tactile"
)
preferences.touchSize, preferences.touchOpacity, preferences.touchPosition = 3, 1, 4
preferences.quality = 3
preferences.hideControllerTip = true
local team = table.clone(first.preferences.team)
team.homeKit, team.awayKit = 3, 2
team.plans = table.clone(team.plans)
team.plans["39"] = { lineup = { 22, 2, 3, 4, 5, 6, 7, 8, 9, 26, 11 }, instructions = { ["26"] = "Run" } }
assert(firstServer.updatePreferences(playerId, { settings = preferences, team = team }))
local fixture = assert(PlayerCareer.nextFixture(first.playerCareer))
local progressed =
	assert(PlayerCareer.finish(first.playerCareer, fixture.id, { 2, 1 }, { goals = 1, minutes = 90 }))
local market = assert(ManagerCareer.trade(first.career, 8, 10, 0), "Échange du buteur")
assert(firstServer.updateCareer(playerId, ManagerCareer.advance(market)))
assert(not first.playerCareer.identity.design, "Ancienne identité modifiée")
local Design = require(shared.PlayerDesign)
local edited = table.clone(identity)
local appearance = Design.roll(Random.new(245))
for _, field in Design.relief do
	appearance[field[1]] = 11
end
for _, field in Design.anatomy do
	appearance[field[1]] = 11
end
local legacyCode = Design.encode(appearance)
assert(
	legacyCode:sub(1, 1) == "1" and Design.encode(Design.decode(legacyCode)) == legacyCode,
	"Validation du format de l’identité"
)
appearance.bridge, appearance.jaw, appearance.shoulder, appearance.hairLift = 16, 8, 15, 19
edited.design = Design.encode(appearance)
assert(
	edited.design:sub(1, 1) == "2" and not Design.decode(edited.design .. "a"),
	"Validation du format de l’identité"
)
assert(not Design.decode(edited.design:sub(1, -2) .. "V"), "Validation du format de l’identité")
appearance.neckSize, appearance.ribcage, appearance.upper, appearance.quads, appearance.calves = 15, 7, 21, 5, 12
edited.design = Design.encode(appearance)
assert(edited.design:sub(1, 1) == "3" and Design.decode(edited.design).hairLift == 19, "Anatomie et hauteur")
appearance.orbit, appearance.flare, appearance.bow, appearance.temple = 19, 3, 17, 7
edited.design = Design.encode(appearance)
assert(edited.design:sub(1, 1) == "4" and Design.decode(edited.design).bow == 17, "Relief du visage")
edited.equipment = "5342523222"
local invalid = table.clone(edited)
invalid.equipment = "93425"
assert(not Identity.validate(invalid), "Équipement hors catalogue accepté")
edited.hairStyle = 121
assert(not Identity.validate(edited), "Validation du format de l’identité")
edited.hairStyle = 120
edited.foot = "G"
edited.position = "BU"
progressed = assert(
	PlayerCareer.updateIdentity(progressed, assert(Identity.validate(edited), "Profil invalide")),
	"Identité refusée"
)
assert(firstServer.updatePlayerCareer(playerId, progressed, identity.name))
assert(firstServer.release(playerId), "La sauvegarde doit se terminer")

local restored = join(Profiles.new(store))
assert(
	restored.preferences.team.homeKit == 3 and restored.preferences.team.awayKit == 2,
	"Troisième tenue non restaurée"
)
local recovered = restored.playerCareer.identity
assert(
	recovered.design == edited.design
		and recovered.equipment == edited.equipment
		and recovered.hairStyle == 120
		and recovered.foot == "G"
		and recovered.position == "BU",
	"Restauration de l’apparence"
)
local mobile = restored.preferences.settings
assert(
	mobile.touchSize == 3 and mobile.touchOpacity == 1 and mobile.touchPosition == 4,
	"Commandes tactiles après reconnexion"
)
assert(
	mobile.assist == 1
		and mobile.shotAssist == 3
		and mobile.moveDeadzone == 1
		and mobile.aimDeadzone == 5
		and mobile.sensitivity == 4,
	"Réglages analogiques et aides après chargement"
)
assert(
	mobile.touchOrder == "52341" and Controls.resolve(mobile, "keyboard", "U") == "pass",
	"Permutation et touche après chargement"
)
assert(Controls.resolve(mobile, "mouse", "MouseButton3") == "pass", "Clic après chargement")
assert(Controls.resolve(mobile, "gamepad", "Thumbstick1") == "aimStick", "Stick après chargement")
assert(restored.preferences.settings.quality == 3, "Qualité élevée après reconnexion")
assert(restored.preferences.settings.hideControllerTip == true, "Conseil masqué après reconnexion")
assert(restored.preferences.settings.layout == "AZERTY", "Les réglages existants sont conservés")
assert(
	restored.career.budget == market.budget and restored.career.moves["210"] == 8,
	"Échange et budget restaurés"
)
assert(restored.preferences.team.plans["39"].lineup[10] == 26, "Jeune titulaire restauré")
assert(#restored.career.results == 1, "La saison issue d'une sauvegarde ancienne doit progresser")
assert(
	restored.playerCareer.matches == 1 and restored.playerCareer.xp > 0,
	"Les XP du profil ancien sont conservés"
)
assert(stored.playerCareer.identity.bodyBuild == 1, "La sauvegarde doit inclure la carrure normalisée")

local obsolete = assert(PlayerCareer.finish(stale.playerCareer, fixture.id, { 0, 3 }, { minutes = 90 }))
assert(otherServer.updatePlayerCareer(playerId, obsolete, identity.name))
assert(otherServer.release(playerId), "La résolution du conflit doit se terminer")
local afterConflict = join(Profiles.new(store))
assert(afterConflict.playerCareer.xp == progressed.xp, "Un serveur ancien ne doit pas écraser la progression")
assert(afterConflict.playerCareer.schedule.results[1].goals == 2, "Le premier résultat doit survivre au conflit")
assert(afterConflict.playerCareer.identity.design == edited.design, "Conflit de sauvegarde sur l’apparence")
return {
	designRestored = true,
	anatomy = Design.decode(recovered.design).upper,
	orbit = Design.decode(recovered.design).orbit,
	bow = Design.decode(recovered.design).bow,
	lift = Design.decode(recovered.design).hairLift,
	cut = recovered.hairStyle,
	equipmentRestored = true,
	managerRound = 2,
	transferRestored = true,
	youthXI = true,
	playerRound = 2,
	xp = progressed.xp,
	conflictProtected = true,
	bindingsRestored = true,
	touchRestored = true,
	controlsRestored = true,
}
