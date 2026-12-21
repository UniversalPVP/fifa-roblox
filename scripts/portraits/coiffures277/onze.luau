-- Only for a new local copy built for this QA. Run once in Studio Edit.
assert(
	game:GetService("RunService"):IsStudio() and not game:GetService("RunService"):IsRunning(),
	"Studio Edit uniquement"
)
assert(game.PlaceId == 0, "Copie locale uniquement")
local p = game.ServerScriptService.PleinAxeServer.Profiles
local s, n = p.Source:gsub("introStep = 0,", "introStep = #Catalog.Intro,")
assert(n == 1, "Profil de test déjà configuré ou introuvable")
p.Source = s
local c = game.ReplicatedStorage.PleinAxe.ClubPortraits
local t, k = c.Source:gsub(
	"local uid = api.key%(id%)",
	[[local map={[101]="J315253",[102]="J411975",[103]="J1193405",[104]="J648779",[105]="J1390649",[106]="J127189",[107]="J1004725",[108]="J182893"} local uid = map[id] or api.key(id)]]
)
assert(k == 1, "Effectif de test déjà configuré ou introuvable")
c.Source = t
return k
